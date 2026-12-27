import 'package:flutter/widgets.dart';

/// Spacing scale (dp). Use these instead of raw numbers in layouts.
abstract final class Spacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  /// Horizontal page padding on phones.
  static const double page = lg;

  /// Minimum interactive size (Material and WCAG guidance).
  static const double minTouchTarget = 48;

  /// Largest text scale for bottom-navigation labels. Five labels share
  /// 72dp each on a 360dp phone, so any scaling breaks words mid-way.
  /// Icons and screen-reader labels are unaffected; wider screens use the
  /// navigation rail, which scales freely.
  static const double maxNavLabelScale = 1;

  /// Readable max width for single-column content on large screens.
  static const double maxContentWidth = 720;
}

abstract final class Radii {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 20;
  static const double pill = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
}

/// Layout breakpoints (logical width in dp).
abstract final class Breakpoints {
  /// From this width the shell switches to a navigation rail.
  static const double medium = 600;

  /// From this width the rail is extended with labels.
  static const double expanded = 1000;
}

/// Stroke and size tokens for small graphic elements.
abstract final class Strokes {
  static const double hairline = 1;
  static const double regular = 1.5;
  static const double bold = 2.5;
}

abstract final class IconSizes {
  static const double sm = 16;
  static const double md = 20;
  static const double lg = 24;
  static const double xl = 32;
  static const double hero = 64;
}
