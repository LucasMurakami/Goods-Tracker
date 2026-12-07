import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dispensa_livre/core/time/clock.dart';
import 'package:dispensa_livre/features/alerts/domain/digest_builder.dart';
import 'package:dispensa_livre/features/alerts/notifications/reminder_scheduler.dart';
import 'package:dispensa_livre/features/pantry/presentation/pantry_providers.dart';
import 'package:dispensa_livre/features/settings/presentation/settings_screen.dart';

final reminderSchedulerProvider = Provider<ReminderScheduler>((ref) => ReminderScheduler());

/// Keeps the scheduled daily reminders in step with the pantry and the
/// reminder time chosen in Settings. Listen to it once at startup.
///
/// Uses the unfiltered item stream: reminders must not depend on the
/// search or location filter currently applied to the pantry list.
final reminderSyncProvider = Provider<ReminderSync>((ref) {
  final sync = ReminderSync(ref.watch(reminderSchedulerProvider), ref.watch(clockProvider));
  ref.listen(alertEligiblePantryItemsProvider, (_, next) {
    final items = next.asData?.value;
    if (items == null) return;
    sync.updateItems([
      for (final it in items)
        DigestItem(name: it.product.name, expirationDate: it.item.expirationDate),
    ]);
  }, fireImmediately: true);
  ref.listen(effectiveAlertPantriesProvider, (_, pantries) {
    sync.updateEnabled(pantries.isNotEmpty);
  }, fireImmediately: true);
  ref.listen(settingsControllerProvider, (_, time) => sync.updateTime(time),
      fireImmediately: true);
  return sync;
});

/// Reschedules reminders whenever its inputs change. Runs are serialized and
/// coalesced, so a burst of changes ends with one run on the latest values.
class ReminderSync {
  ReminderSync(this._scheduler, this._clock);

  final ReminderScheduler _scheduler;
  final Clock _clock;

  List<DigestItem>? _items;
  TimeOfDay? _time;
  bool _enabled = true;
  bool _dirty = false;
  Future<void>? _running;

  /// Completes once every requested reschedule has run.
  Future<void> get idle => _running ?? Future<void>.value();

  void updateItems(List<DigestItem> items) {
    _items = items;
    _request();
  }

  void updateTime(TimeOfDay time) {
    _time = time;
    _request();
  }

  void updateEnabled(bool enabled) {
    _enabled = enabled;
    _request();
  }

  void _request() {
    // Wait until both the pantry and the reminder time are known.
    if (_items == null || _time == null) return;
    _dirty = true;
    _running ??= _drain();
  }

  Future<void> _drain() async {
    try {
      while (_dirty) {
        _dirty = false;
        try {
          await _scheduler.scheduleNext14Days(
            items: _enabled ? _items! : const [],
            reminderTime: _time!,
            startingFrom: _clock.now(),
            includeCheckIn: _enabled,
          );
        } catch (e) {
          debugPrint('ReminderSync: scheduling failed: $e');
        }
      }
    } finally {
      _running = null;
    }
  }
}
