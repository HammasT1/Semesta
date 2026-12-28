/// Number text for academic values, shared so every screen agrees.
abstract final class NumberText {
  /// GPA with two decimals: "3.05".
  static String gpa(double value) => value.toStringAsFixed(2);

  /// Percent with at most one decimal: "75", "62.5".
  static String percent(double value) => _trim(value.toStringAsFixed(1));

  /// Marks with at most two decimals: "8", "7.5", "16.25".
  static String marks(double value) => _trim(value.toStringAsFixed(2));

  static String _trim(String fixed) =>
      fixed.contains('.') ? fixed.replaceFirst(RegExp(r'\.?0+$'), '') : fixed;
}
