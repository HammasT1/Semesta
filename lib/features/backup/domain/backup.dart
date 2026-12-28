import 'dart:convert';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:taxila_one/core/errors/app_failure.dart';
import 'package:taxila_one/features/attendance/domain/attendance.dart';
import 'package:taxila_one/features/courses/domain/course.dart';
import 'package:taxila_one/features/deadlines/domain/deadline.dart';
import 'package:taxila_one/features/planner/domain/assessment.dart';
import 'package:taxila_one/features/planner/domain/planner_prefs.dart';
import 'package:taxila_one/features/policy/domain/academic_policy.dart';
import 'package:taxila_one/features/profile/domain/profile.dart';
import 'package:taxila_one/features/results/domain/semester_result.dart';
import 'package:taxila_one/features/timetable/domain/timetable_slot.dart';

part 'backup.freezed.dart';
part 'backup.g.dart';

/// Everything in one data mode, as a JSON file the student keeps.
///
/// Ids are kept so links between records (a slot's course, a record's
/// slot) survive the round trip.
@freezed
abstract class BackupData with _$BackupData {
  const factory BackupData({
    /// Always [appId]; tells a backup apart from any other JSON file.
    required String app,

    /// Shape of this file. Bump [currentFormat] and keep reading older
    /// formats whenever the shape changes.
    required int format,
    required DateTime exportedAt,
    Profile? profile,
    @Default(<Course>[]) List<Course> courses,
    @Default(<TimetableSlot>[]) List<TimetableSlot> slots,
    @Default(<AttendanceRecord>[]) List<AttendanceRecord> attendance,
    @Default(<Assessment>[]) List<Assessment> assessments,
    @Default(<SemesterResult>[]) List<SemesterResult> results,
    @Default(<Deadline>[]) List<Deadline> deadlines,

    /// Only present when the student edited the academic rules.
    AcademicPolicy? policy,
    PlannerPrefs? planner,
  }) = _BackupData;

  factory BackupData.fromJson(Map<String, dynamic> json) =>
      _$BackupDataFromJson(json);

  static const String appId = 'taxila_one';
  static const int currentFormat = 1;
}

abstract final class BackupCodec {
  static String encode(BackupData data) =>
      const JsonEncoder.withIndent('  ').convert(data.toJson());

  /// Throws [BackupFailure] for anything that is not a readable backup
  /// from this app, with `tooNew` set for a newer format.
  static BackupData decode(String text) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException catch (e) {
      throw BackupFailure('not JSON', cause: e);
    }
    if (json is! Map<String, dynamic> || json['app'] != BackupData.appId) {
      throw const BackupFailure('not a backup of this app');
    }
    final format = json['format'];
    if (format is! int || format < 1) {
      throw const BackupFailure('missing format');
    }
    if (format > BackupData.currentFormat) {
      throw BackupFailure('format $format', tooNew: true);
    }
    try {
      return BackupData.fromJson(json);
    } on Object catch (e) {
      // A malformed file surfaces as a TypeError or similar from the
      // generated parser; here that is bad input, not a bug.
      throw BackupFailure('malformed backup', cause: e);
    }
  }
}
