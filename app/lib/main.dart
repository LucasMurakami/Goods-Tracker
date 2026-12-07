import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dispensa_livre/app/app.dart';
import 'package:dispensa_livre/app/router.dart';
import 'package:dispensa_livre/dev/demo_seed.dart';
import 'package:dispensa_livre/features/alerts/notifications/reminder_providers.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  if (DemoSeed.enabled) {
    // Debug-only sample data (see DemoSeed); a no-op in normal runs.
    DemoSeed.seedIfEmpty(container.read(pantryRepositoryProvider));
  }
  // Never throws: resolves to false where reminders aren't supported.
  await container.read(reminderSchedulerProvider).initialize(
    onNotificationTap: (payload) {
      if (payload != null && payload.startsWith('/')) appRouter.go(payload);
    },
  );
  // Reschedules the daily reminders whenever the pantry or reminder time changes.
  container.listen(reminderSyncProvider, (_, _) {});
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const DispensaLivreApp(),
    ),
  );
}
