import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/core/widgets/app_back_button.dart';
import 'package:dispensa_livre/core/widgets/market_ui.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';

class SettingsController extends Notifier<TimeOfDay> {
  static const String _prefHourKey = 'reminder_hour';
  static const String _prefMinuteKey = 'reminder_minute';

  @override
  TimeOfDay build() {
    _loadSavedTime();
    return const TimeOfDay(hour: 9, minute: 0);
  }

  Future<void> _loadSavedTime() async {
    final prefs = await SharedPreferences.getInstance();
    final hour = prefs.getInt(_prefHourKey) ?? 9;
    final minute = prefs.getInt(_prefMinuteKey) ?? 0;
    state = TimeOfDay(hour: hour, minute: minute);
  }

  Future<void> setReminderTime(TimeOfDay newTime) async {
    state = newTime;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefHourKey, newTime.hour);
    await prefs.setInt(_prefMinuteKey, newTime.minute);
  }
}

final settingsControllerProvider = NotifierProvider<SettingsController, TimeOfDay>(SettingsController.new);

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  void _openSubmenu(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final reminderTime = ref.watch(settingsControllerProvider);
    final viewMode = ref.watch(pantryViewModeProvider);
    final families = ref.watch(familyPantriesStreamProvider).asData?.value ?? const [];
    final defaultPantry = ref.watch(defaultPantryProvider);
    final alertPantries = ref.watch(effectiveAlertPantriesProvider);

    final hourFormatted = reminderTime.hour.toString().padLeft(2, '0');
    final minuteFormatted = reminderTime.minute.toString().padLeft(2, '0');

    final defaultPantryLabel = defaultPantry == 'personal'
        ? l10n.navPantry
        : (families.where((f) => f.id == defaultPantry).firstOrNull?.name ?? l10n.navPantry);

    final alertsSummary = alertPantries.isEmpty
        ? 'Desativados'
        : (alertPantries.length == 1
            ? '1 despensa ativa'
            : '${alertPantries.length} despensas ativas');

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsTitle),
        leading: const AppBackButton(fallbackRoute: '/pantry'),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          0,
          8,
          0,
          MediaQuery.paddingOf(context).bottom + 32,
        ),
        children: [
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            leading: Icon(Icons.family_restroom_outlined, size: 34, color: theme.colorScheme.primary),
            title: Text('Despensa em Família', style: theme.textTheme.titleMedium),
            subtitle: Text(
              families.isEmpty
                  ? 'Compartilhe com até 5 moradores'
                  : (families.length == 1
                      ? '${families.first.name} • Gerenciar ou adicionar outra'
                      : '${families.length} famílias conectadas • Gerenciar'),
              style: const TextStyle(fontSize: 15),
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 18),
            onTap: () => context.push('/family/settings'),
          ),
          const Divider(height: 1),
          if (families.isNotEmpty) ...[
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              leading: Icon(Icons.home_outlined, size: 34, color: theme.colorScheme.primary),
              title: Text('Despensa padrão', style: theme.textTheme.titleMedium),
              subtitle: Text(defaultPantryLabel, style: const TextStyle(fontSize: 15)),
              trailing: const Icon(Icons.arrow_forward_ios, size: 18),
              onTap: () => _openSubmenu(context, const _DefaultPantrySettingsScreen()),
            ),
            const Divider(height: 1),
          ],
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            leading: Icon(Icons.notifications_active_outlined, size: 34, color: theme.colorScheme.primary),
            title: Text('Avisos e notificações', style: theme.textTheme.titleMedium),
            subtitle: Text(
              '$hourFormatted:$minuteFormatted • $alertsSummary',
              style: const TextStyle(fontSize: 15),
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 18),
            onTap: () => _openSubmenu(context, const _AlertsSettingsScreen()),
          ),
          const Divider(height: 1),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            leading: Icon(Icons.view_agenda_outlined, size: 34, color: theme.colorScheme.primary),
            title: Text('Aparência e exibição', style: theme.textTheme.titleMedium),
            subtitle: Text(
              viewMode == 'grid' ? l10n.settingsViewModeGrid : l10n.settingsViewModeList,
              style: const TextStyle(fontSize: 15),
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 18),
            onTap: () => _openSubmenu(context, const _AppearanceSettingsScreen()),
          ),
          const Divider(height: 1),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            leading: Icon(Icons.info_outline, size: 34, color: theme.colorScheme.primary),
            title: Text(l10n.settingsAbout, style: theme.textTheme.titleMedium),
            subtitle: const Text('Versão 0.2.1', style: TextStyle(fontSize: 15)),
            trailing: const Icon(Icons.arrow_forward_ios, size: 18),
            onTap: () => _openSubmenu(context, const _AboutSettingsScreen()),
          ),
        ],
      ),
    );
  }
}

class _DefaultPantrySettingsScreen extends ConsumerWidget {
  const _DefaultPantrySettingsScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final families = ref.watch(familyPantriesStreamProvider).asData?.value ?? const [];
    final defaultPantry = ref.watch(defaultPantryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Despensa padrão'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Voltar',
          style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.paddingOf(context).bottom + 32,
        ),
        children: [
          const Text(
            'Abre automaticamente e recebe seus novos itens por padrão.',
            style: TextStyle(fontSize: 16, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.grey.shade300),
            ),
            child: RadioGroup<String>(
              groupValue: defaultPantry,
              onChanged: (val) {
                if (val != null) {
                  ref.read(defaultPantryProvider.notifier).setDefaultPantry(val);
                }
              },
              child: Column(
                children: [
                  RadioListTile<String>(
                    title: Text(
                      l10n.navPantry,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                    ),
                    value: 'personal',
                  ),
                  for (final f in families) ...[
                    const Divider(height: 1),
                    RadioListTile<String>(
                      title: Text(
                        f.name,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                      ),
                      value: f.id,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertsSettingsScreen extends ConsumerWidget {
  const _AlertsSettingsScreen();

  static String _periodLabel(int hour, AppLocalizations l10n) {
    if (hour < 12) return l10n.settingsPeriodMorning;
    if (hour < 18) return l10n.settingsPeriodAfternoon;
    return l10n.settingsPeriodEvening;
  }

  Future<void> _checkAndRequestNotificationPermission(BuildContext context) async {
    final status = await Permission.notification.status;
    if (status.isDenied && context.mounted) {
      final l10n = AppLocalizations.of(context);
      final shouldRequest = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.settingsPermissionTitle),
          content: Text(l10n.settingsPermissionMessage, style: const TextStyle(fontSize: 18)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.settingsPermissionLater, style: const TextStyle(fontSize: 16)),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l10n.settingsPermissionAllow, style: const TextStyle(fontSize: 16)),
            ),
          ],
        ),
      );

      if (shouldRequest == true) {
        await Permission.notification.request();
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final reminderTime = ref.watch(settingsControllerProvider);
    final families = ref.watch(familyPantriesStreamProvider).asData?.value ?? const [];
    final defaultPantry = ref.watch(defaultPantryProvider);
    final alertPantries = ref.watch(effectiveAlertPantriesProvider);

    final hourFormatted = reminderTime.hour.toString().padLeft(2, '0');
    final minuteFormatted = reminderTime.minute.toString().padLeft(2, '0');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Avisos e notificações'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Voltar',
          style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          0,
          8,
          0,
          MediaQuery.paddingOf(context).bottom + 32,
        ),
        children: [
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            leading: Icon(Icons.notifications_active_outlined, size: 34, color: theme.colorScheme.primary),
            title: Text(l10n.settingsNotificationTime, style: theme.textTheme.titleMedium),
            subtitle: Text(
              '$hourFormatted:$minuteFormatted (${_periodLabel(reminderTime.hour, l10n)})',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 18),
            onTap: () async {
              await _checkAndRequestNotificationPermission(context);
              if (!context.mounted) return;

              final picked = await showTimePicker(
                context: context,
                initialTime: reminderTime,
                helpText: 'ESCOLHA O HORÁRIO DO AVISO',
                confirmText: 'CONFIRMAR',
                cancelText: 'CANCELAR',
              );

              if (picked != null) {
                await ref.read(settingsControllerProvider.notifier).setReminderTime(picked);
              }
            },
          ),
          const SizedBox(height: 8),
          const SectionBand(),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Avisos por despensa', style: theme.textTheme.titleLarge),
                const SizedBox(height: 6),
                const Text(
                  'Por padrão segue a despensa padrão. Ative ou desative avisos para cada despensa.',
                  style: TextStyle(fontSize: 15, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 12),
                Card(
                  margin: EdgeInsets.zero,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: Text(
                          l10n.navPantry,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                        ),
                        subtitle: defaultPantry == 'personal'
                            ? const Text('Despensa padrão', style: TextStyle(fontSize: 14))
                            : null,
                        value: alertPantries.contains('personal'),
                        onChanged: (val) =>
                            ref.read(alertPantriesProvider.notifier).togglePantry('personal', val),
                      ),
                      for (final f in families) ...[
                        const Divider(height: 1),
                        SwitchListTile(
                          title: Text(
                            f.name,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                          ),
                          subtitle: defaultPantry == f.id
                              ? const Text('Despensa padrão', style: TextStyle(fontSize: 14))
                              : null,
                          value: alertPantries.contains(f.id),
                          onChanged: (val) =>
                              ref.read(alertPantriesProvider.notifier).togglePantry(f.id, val),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppearanceSettingsScreen extends ConsumerWidget {
  const _AppearanceSettingsScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final viewMode = ref.watch(pantryViewModeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Aparência e exibição'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Voltar',
          style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.paddingOf(context).bottom + 32,
        ),
        children: [
          Text(l10n.settingsViewModeTitle, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(
            l10n.settingsViewModeSubtitle,
            style: const TextStyle(fontSize: 15, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.grey.shade300),
            ),
            child: RadioGroup<String>(
              groupValue: viewMode,
              onChanged: (val) {
                if (val != null) {
                  ref.read(pantryViewModeProvider.notifier).setViewMode(val);
                }
              },
              child: Column(
                children: [
                  RadioListTile<String>(
                    title: Text(
                      l10n.settingsViewModeList,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                    ),
                    subtitle: Text(l10n.settingsViewModeListDesc, style: const TextStyle(fontSize: 14)),
                    value: 'list',
                  ),
                  const Divider(height: 1),
                  RadioListTile<String>(
                    title: Text(
                      l10n.settingsViewModeGrid,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                    ),
                    subtitle: Text(l10n.settingsViewModeGridDesc, style: const TextStyle(fontSize: 14)),
                    value: 'grid',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutSettingsScreen extends StatelessWidget {
  const _AboutSettingsScreen();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsAbout),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Voltar',
          style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.paddingOf(context).bottom + 32,
        ),
        children: [
          const Text('Versão 0.2.1', style: TextStyle(fontSize: 16, color: AppTheme.textSecondary)),
          const SizedBox(height: 12),
          Text(l10n.settingsAboutDescription, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, size: 28, color: Colors.black87),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.settingsCredits,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
