import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:dispensa_livre/core/db/database.dart';
import 'package:dispensa_livre/core/time/clock.dart';
import 'package:dispensa_livre/features/alerts/notifications/reminder_providers.dart';
import 'package:dispensa_livre/features/alerts/notifications/reminder_scheduler.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';
import 'package:dispensa_livre/features/settings/presentation/settings_screen.dart';

class ScheduledCall {
  final int id;
  final String? title;
  final String? body;
  final tz.TZDateTime date;

  ScheduledCall(this.id, this.title, this.body, this.date);
}

class FakeNotificationsPlugin implements FlutterLocalNotificationsPlugin {
  int initializeCount = 0;
  final cancelled = <int>[];
  final scheduled = <ScheduledCall>[];

  void clear() {
    cancelled.clear();
    scheduled.clear();
  }

  @override
  Future<bool?> initialize({
    required InitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
    DidReceiveBackgroundNotificationResponseCallback? onDidReceiveBackgroundNotificationResponse,
  }) async {
    initializeCount++;
    return true;
  }

  @override
  Future<void> cancel({required int id, String? tag}) async => cancelled.add(id);

  @override
  Future<void> zonedSchedule({
    required int id,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    required AndroidScheduleMode androidScheduleMode,
    String? title,
    String? body,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    scheduled.add(ScheduledCall(id, title, body, scheduledDate));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // 08:00 on 7 Oct 2026: today's 18:30 reminder is still ahead, 07:15 is not.
  final now = DateTime(2026, 10, 7, 8, 0);
  late FakeNotificationsPlugin plugin;
  late ProviderContainer container;

  setUp(() {
    SharedPreferences.setMockInitialValues({'reminder_hour': 18, 'reminder_minute': 30});
    plugin = FakeNotificationsPlugin();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWith((ref) {
          final db = AppDatabase(NativeDatabase.memory());
          ref.onDispose(db.close);
          return db;
        }),
        clockProvider.overrideWithValue(FixedClock(now)),
        reminderSchedulerProvider.overrideWithValue(ReminderScheduler(plugin: plugin)),
      ],
    );
    container.listen(reminderSyncProvider, (_, _) {});
  });

  tearDown(() => container.dispose());

  // Lets the drift stream, the prefs load and the queued reschedules finish.
  Future<void> settle() async {
    for (var i = 0; i < 10; i++) {
      await pumpEventQueue();
      await container.read(reminderSyncProvider).idle;
    }
  }

  List<int> scheduledIds() => plugin.scheduled.map((c) => c.id).toList()..sort();

  test('empty pantry schedules only the day-15 check-in at the saved time', () async {
    await settle();

    expect(plugin.initializeCount, 1);
    expect(scheduledIds(), [115]);
    final checkIn = plugin.scheduled.single;
    expect(checkIn.title, 'Dispensa Livre');
    expect(checkIn.body, 'Abra o Dispensa Livre para conferir a validade dos seus produtos.');
    expect((checkIn.date.year, checkIn.date.month, checkIn.date.day), (2026, 10, 22));
    expect((checkIn.date.hour, checkIn.date.minute), (18, 30));
  });

  test('adding a pantry item reschedules daily digests that name it', () async {
    await settle();
    plugin.clear();

    await container.read(pantryRepositoryProvider).addProductAndItem(
          name: 'Leite',
          quantity: 1,
          expirationDate: DateTime(2026, 10, 9),
        );
    await settle();

    expect(plugin.cancelled, containsAll([for (var id = 100; id <= 115; id++) id]));
    // Today (offset 0) through day 14, plus the check-in.
    expect(scheduledIds(), [for (var id = 100; id <= 115; id++) id]);
    final today = plugin.scheduled.firstWhere((c) => c.id == 100);
    expect(today.title, 'Aviso de validade');
    expect(today.body, '1 produto vence esta semana: Leite.');
    expect((today.date.month, today.date.day, today.date.hour, today.date.minute), (10, 7, 18, 30));
    final expiryDay = plugin.scheduled.firstWhere((c) => c.id == 102);
    expect(expiryDay.body, '1 produto vence hoje: Leite.');
  });

  test('items without an expiry date produce no digest', () async {
    await settle();
    plugin.clear();

    await container.read(pantryRepositoryProvider).addProductAndItem(name: 'Sal', quantity: 1);
    await settle();

    expect(scheduledIds(), [115]);
  });

  test('changing the reminder time in Settings reschedules at the new time', () async {
    await container.read(pantryRepositoryProvider).addProductAndItem(
          name: 'Iogurte',
          quantity: 1,
          expirationDate: DateTime(2026, 10, 8),
        );
    await settle();
    plugin.clear();

    await container
        .read(settingsControllerProvider.notifier)
        .setReminderTime(const TimeOfDay(hour: 7, minute: 15));
    await settle();

    expect(plugin.scheduled, isNotEmpty);
    expect(
      plugin.scheduled.every((c) => c.date.hour == 7 && c.date.minute == 15),
      isTrue,
    );
    // 07:15 today is already behind the injected clock's 08:00.
    expect(scheduledIds(), [for (var id = 101; id <= 115; id++) id]);
  });

  test('finishing the last expiring item cancels its digests', () async {
    final repo = container.read(pantryRepositoryProvider);
    final id = await repo.addProductAndItem(
      name: 'Queijo',
      quantity: 1,
      expirationDate: DateTime(2026, 10, 10),
    );
    await settle();
    expect(scheduledIds(), contains(100));
    plugin.clear();

    await repo.markFinished(id);
    await settle();

    expect(plugin.cancelled, contains(100));
    expect(scheduledIds(), [115]);
  });

  test('does nothing on platforms without reminder support', () async {
    final unsupportedPlugin = FakeNotificationsPlugin();
    final scheduler = ReminderScheduler(plugin: unsupportedPlugin, supported: false);

    expect(await scheduler.initialize(), isFalse);
    await scheduler.scheduleNext14Days(items: const [], startingFrom: now);

    expect(unsupportedPlugin.initializeCount, 0);
    expect(unsupportedPlugin.cancelled, isEmpty);
    expect(unsupportedPlugin.scheduled, isEmpty);
  });
}
