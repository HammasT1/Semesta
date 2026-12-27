import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/core/clock.dart';

part 'ticker.g.dart';

/// The current time, re-emitted at the start of every minute. Countdowns
/// and "next class" watch this instead of running their own timers.
@Riverpod(keepAlive: true)
Stream<DateTime> minuteTicker(Ref ref) async* {
  final clock = ref.watch(clockProvider);
  while (true) {
    final now = clock();
    yield now;
    await Future<void>.delayed(
      Duration(seconds: 60 - now.second) -
          Duration(milliseconds: now.millisecond),
    );
  }
}
