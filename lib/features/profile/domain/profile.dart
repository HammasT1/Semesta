import 'package:freezed_annotation/freezed_annotation.dart';

part 'profile.freezed.dart';
part 'profile.g.dart';

@freezed
abstract class Profile with _$Profile {
  const factory Profile({
    required String name,
    required String department,

    /// Intake year, e.g. "2023".
    required String session,

    /// Current semester, 1-8 (up to 10 for long programmes).
    required int semester,
  }) = _Profile;

  factory Profile.fromJson(Map<String, dynamic> json) =>
      _$ProfileFromJson(json);
}
