import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/widgets/step_scaffold.dart';
import 'package:dispensa_livre/features/add_product/presentation/add_product_controller.dart';
import 'package:dispensa_livre/features/scanner/presentation/scanner_view.dart';

class _DateInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (oldValue.text.length > newValue.text.length) {
      if (oldValue.text.endsWith('/') && newValue.text.length == oldValue.text.length - 1) {
        final stripped = newValue.text.replaceAll(RegExp(r'[^\d]'), '');
        final shortened = stripped.isNotEmpty ? stripped.substring(0, stripped.length - 1) : '';
        final buf = StringBuffer();
        for (int i = 0; i < shortened.length && i < 8; i++) {
          if (i == 2 || i == 4) buf.write('/');
          buf.write(shortened[i]);
        }
        final res = buf.toString();
        return TextEditingValue(
          text: res,
          selection: TextSelection.collapsed(offset: res.length),
        );
      }
    }

    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^\d]'), '');
    final buffer = StringBuffer();
    for (int i = 0; i < digitsOnly.length && i < 8; i++) {
      if (i == 2 || i == 4) {
        buffer.write('/');
      }
      buffer.write(digitsOnly[i]);
    }
    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class StepExpiryScreen extends ConsumerStatefulWidget {
  const StepExpiryScreen({super.key});

  @override
  ConsumerState<StepExpiryScreen> createState() => _StepExpiryScreenState();
}

class _StepExpiryScreenState extends ConsumerState<StepExpiryScreen> {
  DateTime? _selectedDate;
  bool _noExpiry = false;
  bool _isScanning = false;
  bool _isUnclear = false;
  late TextEditingController _dateController;

  @override
  void initState() {
    super.initState();
    _selectedDate = ref.read(addProductControllerProvider).expirationDate;
    _dateController = TextEditingController(
      text: _selectedDate != null ? DateFormat('dd/MM/yyyy').format(_selectedDate!) : '',
    );
  }

  @override
  void dispose() {
    _dateController.dispose();
    super.dispose();
  }

  DateTime? _parseDate(String text) {
    final digits = text.replaceAll(RegExp(r'[^\d]'), '');
    if (digits.length != 8) return null;
    final day = int.tryParse(digits.substring(0, 2));
    final month = int.tryParse(digits.substring(2, 4));
    final year = int.tryParse(digits.substring(4, 8));
    if (day == null || month == null || year == null) return null;
    if (month < 1 || month > 12) return null;
    if (day < 1 || day > 31) return null;
    if (year < 2000 || year > 2100) return null;
    try {
      final d = DateTime(year, month, day);
      if (d.year == year && d.month == month && d.day == day) {
        return d;
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  String _formatRelativeDays(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final days = target.difference(today).inDays;
    if (days < 0) return 'Vencido há ${-days} dias';
    if (days == 0) return 'Vence hoje!';
    if (days == 1) return 'Vence amanhã';
    if (days < 30) return 'Vence em $days dias';
    final months = (days / 30).round();
    if (months == 1) return 'Vence em cerca de 1 mês';
    if (months < 12) return 'Vence em cerca de $months meses';
    final years = (days / 365).round();
    return 'Vence em cerca de $years ${years > 1 ? 'anos' : 'ano'}';
  }

  void _applyPreset(Duration duration) {
    final target = DateTime.now().add(duration);
    setState(() {
      _selectedDate = target;
      _dateController.text = DateFormat('dd/MM/yyyy').format(target);
      _noExpiry = false;
      _isUnclear = false;
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now.add(const Duration(days: 30)),
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 3650)),
      helpText: 'SELECIONE A DATA DE VALIDADE',
      confirmText: 'CONFIRMAR',
      cancelText: 'CANCELAR',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.carbonBlack,
              onPrimary: Colors.white,
              onSurface: AppTheme.carbonBlack,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = DateFormat('dd/MM/yyyy').format(picked);
        _noExpiry = false;
        _isUnclear = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    // Reset date selection if batch was reset (e.g. from "Salvar e adicionar outra data")
    ref.listen(
      addProductControllerProvider.select((d) => d.expirationDate),
      (prev, next) {
        if (next == null && _selectedDate != null) {
          setState(() {
            _selectedDate = null;
            _dateController.clear();
            _noExpiry = false;
            _isUnclear = false;
          });
        }
      },
    );

    if (_isScanning) {
      return ScannerView(
        mode: ScannerMode.expiry,
        onExpiryScanned: (date, isHighConfidence) {
          setState(() {
            _selectedDate = date;
            _dateController.text = DateFormat('dd/MM/yyyy').format(date);
            _isUnclear = !isHighConfidence;
            _noExpiry = false;
            _isScanning = false;
          });
        },
        onManualFallback: () {
          setState(() => _isScanning = false);
        },
      );
    }

    return StepScaffold(
      title: 'Passo 2: Validade',
      subtitle: 'Quando este produto vence?',
      fallbackRoute: '/add/info',
      onClose: () {
        ref.read(addProductControllerProvider.notifier).reset();
        context.go('/pantry');
      },
      onBack: () {
        if (context.canPop()) {
          context.pop();
        } else {
          final draft = ref.read(addProductControllerProvider);
          if (draft.name.trim().isNotEmpty) {
            context.go('/add/info');
          } else {
            context.go('/add');
          }
        }
      },
      onPrimaryAction: (_selectedDate != null || _noExpiry)
          ? () {
              ref.read(addProductControllerProvider.notifier).setExpirationDate(
                    _noExpiry ? null : _selectedDate,
                  );
              context.push('/add/details');
            }
          : null,
      primaryActionLabel: l10n.btnContinue,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Unclear candidate alert banner (AC3.3)
          if (_isUnclear && _selectedDate != null)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.statusAttentionBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.statusAttention, width: 1.0),
              ),
              child: const Row(
                children: [
                  Icon(Icons.help_outline, color: AppTheme.statusAttention, size: 24),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Não temos certeza sobre a data lida pela câmera. Por favor, confira o valor abaixo:',
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.statusAttention,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Date Card with Auto-formatting input & Calendar trigger
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surfaceCard,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _selectedDate != null
                    ? AppTheme.carbonBlack
                    : (_noExpiry ? AppTheme.borderHairline : AppTheme.borderHairline),
                width: _selectedDate != null ? 1.5 : 1.0,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.calendar_today_rounded, size: 18, color: AppTheme.carbonBlack),
                        SizedBox(width: 8),
                        Text(
                          'DATA DE VALIDADE',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: AppTheme.carbonBlack,
                          ),
                        ),
                      ],
                    ),
                    if (_selectedDate != null && !_noExpiry)
                      IconButton(
                        icon: const Icon(Icons.edit_calendar, color: AppTheme.carbonBlack, size: 20),
                        tooltip: 'Abrir calendário',
                        onPressed: _pickDate,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _dateController,
                  keyboardType: TextInputType.number,
                  enabled: !_noExpiry,
                  inputFormatters: [_DateInputFormatter()],
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                    color: AppTheme.carbonBlack,
                  ),
                  decoration: InputDecoration(
                    hintText: 'DD/MM/AAAA',
                    hintStyle: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      color: AppTheme.textMuted,
                      letterSpacing: 2,
                      fontSize: 20,
                    ),
                    filled: true,
                    fillColor: _noExpiry ? const Color(0xFFF9FAFB) : AppTheme.surfaceCard,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: AppTheme.borderHairline, width: 1.0),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: _selectedDate != null ? AppTheme.carbonBlack : AppTheme.borderHairline,
                        width: _selectedDate != null ? 1.5 : 1.0,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: AppTheme.carbonBlack, width: 2.0),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_dateController.text.isNotEmpty && !_noExpiry)
                          IconButton(
                            icon: const Icon(Icons.clear, size: 20, color: AppTheme.textMuted),
                            onPressed: () {
                              setState(() {
                                _dateController.clear();
                                _selectedDate = null;
                                _isUnclear = false;
                              });
                            },
                          ),
                        IconButton(
                          icon: const Icon(Icons.calendar_month, color: AppTheme.carbonBlack, size: 22),
                          tooltip: 'Selecionar no calendário',
                          onPressed: _noExpiry ? null : _pickDate,
                        ),
                      ],
                    ),
                  ),
                  onChanged: (val) {
                    final parsed = _parseDate(val);
                    setState(() {
                      if (parsed != null) {
                        _selectedDate = parsed;
                        _noExpiry = false;
                        _isUnclear = false;
                      } else {
                        if (!_noExpiry) _selectedDate = null;
                      }
                    });
                  },
                ),
                if (_selectedDate != null && !_noExpiry) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceBackground,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppTheme.borderHairline, width: 1.0),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_circle_rounded, size: 16, color: AppTheme.statusOk),
                        const SizedBox(width: 8),
                        Text(
                          _formatRelativeDays(_selectedDate!),
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.carbonBlack,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Quick Presets
          const Text(
            'ATALHOS RÁPIDOS DE VALIDADE',
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: AppTheme.textMuted,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _presetChip('+7 dias', const Duration(days: 7)),
              _presetChip('+15 dias', const Duration(days: 15)),
              _presetChip('+1 mês', const Duration(days: 30)),
              _presetChip('+3 meses', const Duration(days: 90)),
              _presetChip('+6 meses', const Duration(days: 180)),
              _presetChip('+1 ano', const Duration(days: 365)),
            ],
          ),
          const SizedBox(height: 20),

          // Camera OCR button
          OutlinedButton.icon(
            onPressed: () => setState(() => _isScanning = true),
            icon: const Icon(Icons.camera_alt_outlined, size: 20),
            label: Text(
              l10n.btnScanExpiry,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              foregroundColor: AppTheme.carbonBlack,
              side: const BorderSide(color: AppTheme.carbonBlack, width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
          const SizedBox(height: 16),

          // No expiry checkbox
          Material(
            color: AppTheme.surfaceCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: const BorderSide(color: AppTheme.borderHairline, width: 1.0),
            ),
            child: CheckboxListTile(
              value: _noExpiry,
              activeColor: AppTheme.carbonBlack,
              title: const Text(
                'Este produto não tem data de validade',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.carbonBlack,
                ),
              ),
              controlAffinity: ListTileControlAffinity.leading,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
              onChanged: (val) {
                setState(() {
                  _noExpiry = val ?? false;
                  if (_noExpiry) {
                    _selectedDate = null;
                    _dateController.clear();
                    _isUnclear = false;
                  }
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _presetChip(String label, Duration duration) {
    return InkWell(
      onTap: () => _applyPreset(duration),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.surfaceCard,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppTheme.borderHairline, width: 1.0),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppTheme.carbonBlack,
          ),
        ),
      ),
    );
  }
}
