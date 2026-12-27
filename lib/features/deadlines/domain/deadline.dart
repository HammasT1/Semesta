import 'package:freezed_annotation/freezed_annotation.dart';

part 'deadline.freezed.dart';
part 'deadline.g.dart';

enum DeadlineKind { assignment, quiz, exam, project, other }

enum DeadlinePriority { low, normal, high }

@freezed
abstract class Deadline with _$Deadline {
  const factory Deadline({
    required int id,
    required DeadlineKind kind,
    required String title,
    required DateTime dueAt,
    required DeadlinePriority priority,
    int? courseId,

    /// Minutes before [dueAt] to remind, or `null` for no reminder.
    int? reminderMinutesBefore,
    DateTime? completedAt,
    String? notes,
  }) = _Deadline;

  const Deadline._();

  factory Deadline.fromJson(Map<String, dynamic> json) =>
      _$DeadlineFromJson(json);

  bool get isDone => completedAt != null;
}
