import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:taxila_one/features/profile/data/drift_profile_repository.dart';
import 'package:taxila_one/features/profile/domain/profile.dart';

part 'profile_providers.g.dart';

@riverpod
Stream<Profile?> profile(Ref ref) =>
    ref.watch(profileRepositoryProvider).watch();
