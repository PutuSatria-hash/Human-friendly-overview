import 'package:flutter_test/flutter_test.dart';
import 'package:pengingat_tugas_kuliah/services/task_reminder.dart';

void main() {
  test('pengingat jatuh pada pukul 08.00 sehari sebelum tenggat', () {
    final when = reminderInstant(
      DateTime(2026, 12, 12, 23, 30),
      DateTime(2026, 12, 10, 9),
    );

    expect(when, DateTime(2026, 12, 11, 8));
  });

  test('pengingat tidak dijadwalkan jika jam 08.00 itu sudah lewat', () {
    expect(
      reminderInstant(DateTime(2026, 12, 12), DateTime(2026, 12, 11, 8)),
      isNull,
    );
    expect(
      reminderInstant(DateTime(2026, 12, 12), DateTime(2026, 12, 11, 7, 59)),
      DateTime(2026, 12, 11, 8),
    );
  });
}
