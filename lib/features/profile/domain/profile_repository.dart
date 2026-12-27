import 'package:taxila_one/features/profile/domain/profile.dart';

abstract interface class ProfileRepository {
  /// Emits `null` until a profile has been saved.
  Stream<Profile?> watch();
  Future<void> save(Profile profile);
}
