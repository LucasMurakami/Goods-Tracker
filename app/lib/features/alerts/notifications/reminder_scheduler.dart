import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';
import 'package:dispensa_livre/features/alerts/domain/digest_builder.dart';

class ReminderScheduler {
  final FlutterLocalNotificationsPlugin notificationsPlugin;
  final AppLocalizations _l10n;
  final bool _platformSupported;

  /// [supported] defaults to [platformSupportsReminders]; tests may force it.
  ReminderScheduler({
    FlutterLocalNotificationsPlugin? plugin,
    AppLocalizations? l10n,
    bool? supported,
  })  : notificationsPlugin = plugin ?? FlutterLocalNotificationsPlugin(),
        _l10n = l10n ?? defaultNotificationLocalizations(),
        _platformSupported = supported ?? platformSupportsReminders;

  /// Scheduled reminders are only wired up for Android: the plugin can't
  /// schedule on web (`zonedSchedule` throws UnsupportedError) and throws
  /// ArgumentError on any other platform without its own init settings.
  static bool get platformSupportsReminders =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static const String channelId = 'dispensa_digest';

  /// Digest for day offset N uses id [_firstDigestId] + N (offsets 0..14).
  static const int _firstDigestId = 100;
  static const int _checkInId = 115;

  Future<bool>? _initialization;

  /// Initializes time zones and the plugin once. Returns false (and never
  /// throws) when reminders can't be scheduled on this platform.
  Future<bool> initialize({void Function(String? payload)? onNotificationTap}) {
    return _initialization ??= _initialize(onNotificationTap);
  }

  Future<bool> _initialize(void Function(String? payload)? onNotificationTap) async {
    if (!_platformSupported) return false;

    tz_data.initializeTimeZones();
    try {
      final currentTimeZone = await FlutterTimezone.getLocalTimezone();
      final String tzName = currentTimeZone.identifier;
      tz.setLocalLocation(tz.getLocation(tzName));
    } catch (_) {
      // Fallback to America/Sao_Paulo if local lookup fails
      try {
        tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));
      } catch (_) {}
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    try {
      await notificationsPlugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) {
          onNotificationTap?.call(response.payload);
        },
      );
    } catch (e) {
      debugPrint('ReminderScheduler: notifications unavailable: $e');
      return false;
    }
    return true;
  }

  /// Precomputes and schedules the next 14 days of daily digests (AC6.2 / §9),
  /// plus today's when its reminder time is still ahead of [startingFrom].
  Future<void> scheduleNext14Days({
    required List<DigestItem> items,
    TimeOfDay reminderTime = const TimeOfDay(hour: 9, minute: 0),
    DateTime? startingFrom,
    bool includeCheckIn = true,
  }) async {
    if (!await initialize()) return;

    final now = startingFrom ?? DateTime.now();
    final nowTz = tz.TZDateTime.from(now, tz.local);

    // Cancel previously scheduled digests and the check-in
    for (var id = _firstDigestId; id <= _checkInId; id++) {
      await notificationsPlugin.cancel(id: id);
    }

    final notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        _l10n.reminderChannelName,
        channelDescription: _l10n.reminderChannelDescription,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    );

    tz.TZDateTime reminderOn(DateTime day) => tz.TZDateTime(
          tz.local,
          day.year,
          day.month,
          day.day,
          reminderTime.hour,
          reminderTime.minute,
        );

    // Schedule today (if still ahead) and the next 14 days
    for (var dayOffset = 0; dayOffset <= 14; dayOffset++) {
      final targetDate = now.add(Duration(days: dayOffset));
      final digest = DigestBuilder.buildDigest(
        targetDate: targetDate,
        items: items,
        l10n: _l10n,
      );

      // Only schedule when there are items to report (avoids fatigue)
      if (digest != null) {
        final scheduledDateTime = reminderOn(targetDate);

        if (scheduledDateTime.isAfter(nowTz)) {
          await notificationsPlugin.zonedSchedule(
            id: _firstDigestId + dayOffset,
            title: digest.title,
            body: digest.body,
            scheduledDate: scheduledDateTime,
            notificationDetails: notificationDetails,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            payload: '/alerts',
          );
        }
      }
    }

    // Day 15 gentle check-in fallback
    if (includeCheckIn) {
      final scheduledDay15 = reminderOn(now.add(const Duration(days: 15)));

      if (scheduledDay15.isAfter(nowTz)) {
        await notificationsPlugin.zonedSchedule(
          id: _checkInId,
          title: _l10n.appTitle,
          body: _l10n.reminderCheckInBody,
          scheduledDate: scheduledDay15,
          notificationDetails: notificationDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: '/alerts',
        );
      }
    }
  }
}
