import 'package:flutter/material.dart';

/// The three-level standing used across attendance, GPA and deadlines.
/// Always shown with an icon and text as well as color.
enum StatusLevel { safe, watch, risk, neutral }

@immutable
class StatusTone {
  const StatusTone({
    required this.foreground,
    required this.container,
    required this.onContainer,
  });

  factory StatusTone.lerp(StatusTone a, StatusTone b, double t) => StatusTone(
    foreground: Color.lerp(a.foreground, b.foreground, t)!,
    container: Color.lerp(a.container, b.container, t)!,
    onContainer: Color.lerp(a.onContainer, b.onContainer, t)!,
  );

  /// Marks and text drawn directly on the page surface.
  final Color foreground;

  /// Tinted background for chips and banners.
  final Color container;

  /// Text and icons on [container].
  final Color onContainer;
}

@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.safe,
    required this.watch,
    required this.risk,
    required this.neutral,
  });

  final StatusTone safe;
  final StatusTone watch;
  final StatusTone risk;
  final StatusTone neutral;

  static const StatusColors light = StatusColors(
    safe: StatusTone(
      foreground: Color(0xFF1E6B3A),
      container: Color(0xFFD7EFDD),
      onContainer: Color(0xFF0B3A1C),
    ),
    watch: StatusTone(
      foreground: Color(0xFF855600),
      container: Color(0xFFFBE7C0),
      onContainer: Color(0xFF3F2800),
    ),
    risk: StatusTone(
      foreground: Color(0xFFA8302A),
      container: Color(0xFFFBDAD6),
      onContainer: Color(0xFF4A0B07),
    ),
    neutral: StatusTone(
      foreground: Color(0xFF555B5A),
      container: Color(0xFFE9E6DD),
      onContainer: Color(0xFF1B1C1A),
    ),
  );

  static const StatusColors dark = StatusColors(
    safe: StatusTone(
      foreground: Color(0xFF8FD5A4),
      container: Color(0xFF1C3A26),
      onContainer: Color(0xFFC6F0D2),
    ),
    watch: StatusTone(
      foreground: Color(0xFFF0C068),
      container: Color(0xFF443000),
      onContainer: Color(0xFFFBE7C0),
    ),
    risk: StatusTone(
      foreground: Color(0xFFFFB4AB),
      container: Color(0xFF5C1A15),
      onContainer: Color(0xFFFBDAD6),
    ),
    neutral: StatusTone(
      foreground: Color(0xFFBFC8C7),
      container: Color(0xFF282D2C),
      onContainer: Color(0xFFE3E3DE),
    ),
  );

  StatusTone of(StatusLevel level) => switch (level) {
    StatusLevel.safe => safe,
    StatusLevel.watch => watch,
    StatusLevel.risk => risk,
    StatusLevel.neutral => neutral,
  };

  @override
  StatusColors copyWith({
    StatusTone? safe,
    StatusTone? watch,
    StatusTone? risk,
    StatusTone? neutral,
  }) => StatusColors(
    safe: safe ?? this.safe,
    watch: watch ?? this.watch,
    risk: risk ?? this.risk,
    neutral: neutral ?? this.neutral,
  );

  @override
  StatusColors lerp(StatusColors? other, double t) {
    if (other == null) return this;
    return StatusColors(
      safe: StatusTone.lerp(safe, other.safe, t),
      watch: StatusTone.lerp(watch, other.watch, t),
      risk: StatusTone.lerp(risk, other.risk, t),
      neutral: StatusTone.lerp(neutral, other.neutral, t),
    );
  }
}
