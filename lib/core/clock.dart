import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'clock.g.dart';

/// Current time source. Override in tests instead of calling
/// `DateTime.now()` from logic or widgets.
typedef Clock = DateTime Function();

@Riverpod(keepAlive: true)
Clock clock(Ref ref) => DateTime.now;
