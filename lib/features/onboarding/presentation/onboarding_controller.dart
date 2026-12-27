import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/core/clock.dart';
import 'package:taxila_one/core/database/database_providers.dart';
import 'package:taxila_one/core/demo/demo_seeder.dart';
import 'package:taxila_one/core/settings/app_settings.dart';
import 'package:taxila_one/core/settings/settings_providers.dart';

part 'onboarding_controller.g.dart';

@riverpod
class OnboardingController extends _$OnboardingController {
  @override
  FutureOr<void> build() {}

  /// Seeds the demo database on first use, then switches to demo mode.
  /// Personal data is never touched.
  Future<void> startDemo() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final db = ref.read(databaseProvider(DataMode.demo));
      final seeder = DemoSeeder(db, now: ref.read(clockProvider)());
      if (!await seeder.isSeeded()) await seeder.seed();
      await ref
          .read(appSettingsControllerProvider.notifier)
          .setDataMode(DataMode.demo);
    });
  }
}
