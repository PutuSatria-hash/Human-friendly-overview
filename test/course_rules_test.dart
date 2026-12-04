import 'package:flutter_test/flutter_test.dart';
import 'package:pengingat_tugas_kuliah/database/app_database.dart';

void main() {
  test('nama kosong ditolak', () {
    expect(validateCourseName(null), 'Nama wajib diisi.');
    expect(validateCourseName('   '), 'Nama wajib diisi.');
    expect(validateCourseName('Basis Data'), isNull);
  });

  test('mata kuliah yang masih punya tugas tidak boleh dihapus', () {
    expect(courseDeleteBlockReason(0), isNull);
    expect(
      courseDeleteBlockReason(1),
      'Mata kuliah ini masih punya 1 tugas, jadi tidak bisa dihapus. Hapus tugasnya dulu.',
    );
    expect(courseDeleteBlockReason(3), contains('3 tugas'));
  });
}
