import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:meta/meta.dart';
import 'package:taxila_one/app/app.dart';
import 'package:taxila_one/core/clock.dart';
import 'package:taxila_one/core/database/app_database.dart';
import 'package:taxila_one/core/database/database_providers.dart';
import 'package:taxila_one/core/demo/demo_seeder.dart';
import 'package:taxila_one/core/notifications/notification_providers.dart';
import 'package:taxila_one/core/settings/app_settings.dart';
import 'package:taxila_one/core/settings/settings_providers.dart';
import 'package:taxila_one/core/settings/settings_store.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/time/ticker.dart';
import 'package:taxila_one/l10n/l10n.dart';

import 'fake_notifications.dart';
import 'test_database.dart';

/// Fixed "now" for widget tests: a Wednesday morning.
final testNow = DateTime(2026, 10, 14, 10, 30);

/// Small phone portrait, the narrowest layout we support.
const phoneSize = Size(360, 740);

/// Sets the test surface to [size] logical pixels at 1x and restores it
/// when the test ends.
void useSurface(WidgetTester tester, [Size size = phoneSize]) {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Pumps a single widget inside the app theme and localizations.
Future<void> pumpThemed(
  WidgetTester tester,
  Widget child, {
  double textScale = 1,
  Brightness brightness = Brightness.light,
}) => tester.pumpWidget(
  MaterialApp(
    theme: brightness == Brightness.light ? AppTheme.light : AppTheme.dark,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, app) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: app!,
    ),
    home: Scaffold(body: child),
  ),
);

/// The whole app with in-memory databases and settings.
class TestApp {
  TestApp({
    AppSettings settings = const AppSettings(),
    this.overrides = const [],
  }) : settingsStore = InMemorySettingsStore(settings);

  final InMemorySettingsStore settingsStore;
  final FakeNotificationGateway notifications = FakeNotificationGateway();
  final List<Override> overrides;
  final Map<DataMode, AppDatabase> databases = {
    for (final mode in DataMode.values) mode: memoryDatabase(),
  };

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsStoreProvider.overrideWithValue(settingsStore),
          clockProvider.overrideWithValue(() => testNow),
          minuteTickerProvider.overrideWith((ref) => Stream.value(testNow)),
          databaseProvider.overrideWith((ref, mode) => databases[mode]!),
          notificationGatewayProvider.overrideWithValue(notifications),
          ...overrides,
        ],
        child: const TaxilaOneApp(),
      ),
    );
  }

  /// Unmounts the app so Drift's stream-close timers fire inside the test
  /// body (tear-downs run too late), then closes the databases.
  Future<void> dispose(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    for (final db in databases.values) {
      await db.close();
    }
  }
}

/// `testWidgets` for the whole app: builds a [TestApp] at 360x740 and
/// disposes it at the end of the body.
@isTest
void testAppWidgets(
  String description,
  Future<void> Function(WidgetTester tester, TestApp app) body, {
  AppSettings settings = const AppSettings(),
  Size size = phoneSize,
  Future<void> Function(TestApp app)? seed,
  List<Override> overrides = const [],
}) {
  testWidgets(description, (tester) async {
    useSurface(tester, size);
    final app = TestApp(settings: settings, overrides: overrides);
    if (seed != null) await tester.runAsync(() => seed(app));
    await app.pump(tester);
    await tester.pumpAndSettle();
    await body(tester, app);
    await app.dispose(tester);
  });
}

/// Seeds the demo database, for tests that start in demo mode.
Future<void> seedDemo(TestApp app) =>
    DemoSeeder(app.databases[DataMode.demo]!, now: testNow).seed();

const demoSettings = AppSettings(dataMode: DataMode.demo);
const personalSettings = AppSettings(dataMode: DataMode.personal);

/// Rect of [finder]'s first widget, for "visible without scrolling" checks.
Rect rectOf(WidgetTester tester, Finder finder) => tester.getRect(finder.first);
