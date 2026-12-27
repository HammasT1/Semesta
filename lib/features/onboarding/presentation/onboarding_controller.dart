import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/core/clock.dart';
import 'package:taxila_one/core/database/database_providers.dart';
import 'package:taxila_one/core/demo/demo_seeder.dart';
import 'package:taxila_one/core/settings/app_settings.dart';
import 'package:taxila_one/core/settings/settings_providers.dart';
import 'package:taxila_one/features/profile/data/drift_profile_repository.dart';
import 'package:taxila_one/features/profile/domain/profile.dart';

part 'onboarding_controller.g.dart';

/// Chooses and switches between demo and personal data. Neither switch
/// ever writes to the other mode's database.
@riverpod
class OnboardingController extends _$OnboardingController {
  @override
  FutureOr<void> build() {}

  /// Seeds the demo database on first use, then switches to demo mode.
  Future<void> startDemo() => _run(() async {
    final db = ref.read(databaseProvider(DataMode.demo));
    final seeder = DemoSeeder(db, now: ref.read(clockProvider)());
    if (!await seeder.isSeeded()) await seeder.seed();
    await _setMode(DataMode.demo);
  });

  /// Replaces the demo data with a fresh copy dated from today.
  Future<void> resetDemo() => _run(() async {
    final db = ref.read(databaseProvider(DataMode.demo));
    await DemoSeeder(db, now: ref.read(clockProvider)()).seed();
  });

  /// Saves the profile into the personal database and switches to it.
  Future<void> startPersonal(Profile profile) => _run(() async {
    await _personalProfiles.save(profile);
    await _setMode(DataMode.personal);
  });

  /// Switches to personal mode if a personal profile exists. Returns
  /// `false` when the student must fill in the profile first.
  Future<bool> switchToPersonal() async {
    var switched = false;
    await _run(() async {
      if (await _personalProfiles.load() == null) return;
      await _setMode(DataMode.personal);
      switched = true;
    });
    return switched;
  }

  DriftProfileRepository get _personalProfiles =>
      DriftProfileRepository(ref.read(databaseProvider(DataMode.personal)));

  Future<void> _setMode(DataMode mode) =>
      ref.read(appSettingsControllerProvider.notifier).setDataMode(mode);

  Future<void> _run(Future<void> Function() body) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(body);
    if (state case AsyncError(:final error, :final stackTrace)) {
      Error.throwWithStackTrace(error, stackTrace);
    }
  }
}
