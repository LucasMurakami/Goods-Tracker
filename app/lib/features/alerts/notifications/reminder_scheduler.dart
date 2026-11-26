import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:dispensa_livre/features/alerts/domain/digest_builder.dart';

class ReminderScheduler {
  final FlutterLocalNotificationsPlugin notificationsPlugin;

  ReminderScheduler({FlutterLocalNotificationsPlugin? plugin})
      : notificationsPlugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String channelId = 'dispensa_digest';
  static const String channelName = 'Lembretes de Validade';
  static const String channelDescription = 'Avisos diários sobre produtos perto de vencer';

  bool _initialized = false;

  Future<void> initialize({void Function(String? payload)? onNotificationTap}) async {
    if (_initialized) return;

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

    await notificationsPlugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (response) {
        onNotificationTap?.call(response.payload);
      },
    );

    _initialized = true;
  }

  /// Precomputes and schedules the next 14 days of daily digests (AC6.2 / §9)
  Future<void> scheduleNext14Days({
    required List<DigestItem> items,
    TimeOfDay reminderTime = const TimeOfDay(hour: 9, minute: 0),
    DateTime? startingFrom,
  }) async {
    final now = startingFrom ?? DateTime.now();

    // Cancel previously scheduled digests (IDs 101 to 116)
    for (var id = 101; id <= 116; id++) {
      await notificationsPlugin.cancel(id: id);
    }

    const notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    );

    // Schedule next 14 days
    for (var dayOffset = 1; dayOffset <= 14; dayOffset++) {
      final targetDate = now.add(Duration(days: dayOffset));
      final digest = DigestBuilder.buildDigest(
        targetDate: targetDate,
        items: items,
      );

      // Only schedule when there are items to report (avoids fatigue)
      if (digest != null) {
        final scheduledDateTime = tz.TZDateTime(
          tz.local,
          targetDate.year,
          targetDate.month,
          targetDate.day,
          reminderTime.hour,
          reminderTime.minute,
        );

        if (scheduledDateTime.isAfter(tz.TZDateTime.now(tz.local))) {
          await notificationsPlugin.zonedSchedule(
            id: 100 + dayOffset,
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
    final day15 = now.add(const Duration(days: 15));
    final scheduledDay15 = tz.TZDateTime(
      tz.local,
      day15.year,
      day15.month,
      day15.day,
      reminderTime.hour,
      reminderTime.minute,
    );

    if (scheduledDay15.isAfter(tz.TZDateTime.now(tz.local))) {
      await notificationsPlugin.zonedSchedule(
        id: 115,
        title: 'Dispensa Livre',
        body: 'Abra o Dispensa Livre para conferir a validade dos seus produtos.',
        scheduledDate: scheduledDay15,
        notificationDetails: notificationDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: '/alerts',
      );
    }
  }
}
