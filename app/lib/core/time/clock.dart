import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract class Clock {
  DateTime now();
}

class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

class FixedClock implements Clock {
  final DateTime fixedTime;

  FixedClock(this.fixedTime);

  @override
  DateTime now() => fixedTime;
}

final clockProvider = Provider<Clock>((ref) {
  return const SystemClock();
});
