import 'dart:io';

import 'package:flutter/services.dart';

/// Loads the bundled app fonts so layout tests measure real text instead
/// of the wide Ahem test font. Icons keep the test font (fixed size).
Future<void> loadAppFonts() async {
  for (final (family, files) in [
    ('Inter', ['Regular', 'Medium', 'SemiBold', 'Bold']),
    ('SourceSerif4', ['SemiBold', 'Bold']),
  ]) {
    final loader = FontLoader(family);
    for (final weight in files) {
      final bytes = File('assets/fonts/$family-$weight.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}
