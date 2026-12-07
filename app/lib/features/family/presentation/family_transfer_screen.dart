import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../pantry/data/pantry_repository.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../pantry/presentation/pantry_providers.dart';
import '../data/family_sync_service.dart';

class FamilyTransferScreen extends ConsumerStatefulWidget {
  final String? familyId;
  final List<int>? initialSelectedIds;

  const FamilyTransferScreen({
    super.key,
    this.familyId,
    this.initialSelectedIds,
  });

  @override
  ConsumerState<FamilyTransferScreen> createState() =>
      _FamilyTransferScreenState();
}

class _FamilyTransferScreenState extends ConsumerState<FamilyTransferScreen> {
  final Set<int> _selectedIds = {};
  bool _initializedSelection = false;
  bool _isTransferring = false;
  Stream<List<PantryItemWithProduct>>? _personalItemsStream;

  Future<void> _transfer({required bool removeFromPersonal}) async {
    final families = ref.read(familyPantriesStreamProvider).asData?.value ?? const [];
    final targetId = widget.familyId ?? ref.read(activePantryProvider);
    final family = families.where((f) => f.id == targetId).firstOrNull ??
        families.firstOrNull;
    if (family == null || _selectedIds.isEmpty) return;

    setState(() => _isTransferring = true);
    try {
      final repo = ref.read(pantryRepositoryProvider);
      await repo.transferItemsToFamily(
        familyId: family.id,
        itemIds: _selectedIds.toList(),
        removeFromPersonal: removeFromPersonal,
      );
      ref.read(familySyncServiceProvider).scheduleDebouncedSync();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            removeFromPersonal
                ? '${_selectedIds.length} item(ns) movido(s) para ${family.name}.'
                : '${_selectedIds.length} item(ns) copiado(s) para ${family.name}.',
          ),
        ),
      );
      context.pop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível enviar os itens. Tente novamente.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isTransferring = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(pantryRepositoryProvider);
    final familiesAsync = ref.watch(familyPantriesStreamProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackRoute: '/pantry'),
        title: const Text('Enviar itens para a Família'),
      ),
      body: familiesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erro: $e')),
        data: (families) {
          final targetId = widget.familyId ?? ref.watch(activePantryProvider);
          final family = families.where((f) => f.id == targetId).firstOrNull ??
              families.firstOrNull;
          if (family == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Você ainda não participa de uma Despensa em Família.'),
              ),
            );
          }

          _personalItemsStream ??= repo.watchActiveItems(pantryId: 'personal');

          return StreamBuilder<List<PantryItemWithProduct>>(
            stream: _personalItemsStream,
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final items = snapshot.data!;
              if (!_initializedSelection) {
                _initializedSelection = true;
                if (widget.initialSelectedIds != null &&
                    widget.initialSelectedIds!.isNotEmpty) {
                  _selectedIds.addAll(widget.initialSelectedIds!);
                } else {
                  _selectedIds.addAll(items.map((e) => e.item.id));
                }
              }

              if (items.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Sua Despensa Pessoal está vazia.'),
                  ),
                );
              }

              final allSelected = _selectedIds.length == items.length;

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${_selectedIds.length} de ${items.length} selecionados',
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              if (allSelected) {
                                _selectedIds.clear();
                              } else {
                                _selectedIds.addAll(items.map((e) => e.item.id));
                              }
                            });
                          },
                          child: Text(
                            allSelected ? 'Desmarcar todos' : 'Selecionar todos',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final entry = items[index];
                        final checked = _selectedIds.contains(entry.item.id);
                        return CheckboxListTile(
                          value: checked,
                          onChanged: (val) {
                            setState(() {
                              if (val == true) {
                                _selectedIds.add(entry.item.id);
                              } else {
                                _selectedIds.remove(entry.item.id);
                              }
                            });
                          },
                          title: Text(
                            entry.product.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text('Qtd: ${entry.item.quantity}'),
                          controlAffinity: ListTileControlAffinity.leading,
                        );
                      },
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: FilledButton.icon(
                              onPressed: _isTransferring || _selectedIds.isEmpty
                                  ? null
                                  : () => _transfer(removeFromPersonal: true),
                              icon: const Icon(Icons.drive_file_move_outline),
                              label: const Text(
                                'Tirar da minha e colocar na Família',
                                softWrap: true,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: OutlinedButton.icon(
                              onPressed: _isTransferring || _selectedIds.isEmpty
                                  ? null
                                  : () => _transfer(removeFromPersonal: false),
                              icon: const Icon(Icons.copy_all_outlined),
                              label: const Text(
                                'Criar cópia separada na Família',
                                softWrap: true,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
