import 'package:flutter_test/flutter_test.dart';
import 'package:taxila_one/features/attendance/domain/attendance.dart';

void main() {
  AttendanceRecord record(AttendanceStatus status) => AttendanceRecord(
    id: 0,
    courseId: 1,
    date: DateTime(2026),
    status: status,
  );

  test('cancelled classes are counted separately and never held', () {
    final tally = AttendanceTally.fromRecords([
      record(AttendanceStatus.present),
      record(AttendanceStatus.present),
      record(AttendanceStatus.absent),
      record(AttendanceStatus.cancelled),
      record(AttendanceStatus.cancelled),
    ]);
    expect(tally.attended, 2);
    expect(tally.held, 3);
    expect(tally.cancelled, 2);
    expect(tally.missed, 1);
    expect(tally.percent, closeTo(66.67, 0.01));
  });

  test('percent is null when nothing was held', () {
    final tally = AttendanceTally.fromRecords([
      record(AttendanceStatus.cancelled),
    ]);
    expect(tally.held, 0);
    expect(tally.percent, isNull);
  });

  test('plus adds hypothetical classes', () {
    const tally = AttendanceTally(attended: 20, held: 30);
    expect(
      tally.plus(present: 10),
      const AttendanceTally(attended: 30, held: 40),
    );
    expect(
      tally.plus(absent: 2),
      const AttendanceTally(attended: 20, held: 32),
    );
  });
}
