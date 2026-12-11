import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pengingat_tugas_kuliah/database/app_database.dart';
import 'package:pengingat_tugas_kuliah/pages/task_form_page.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    await AppDatabase.resetForTest();
    await AppDatabase.open(path: inMemoryDatabasePath);
  });

  tearDown(() async {
    await AppDatabase.resetForTest();
  });

  test('batas waktu yang sudah lewat ditolak', () {
    expect(
      validateBatasWaktu(DateTime(2026, 12, 10), today: DateTime(2026, 12, 11)),
      'Batas waktu tidak boleh tanggal yang sudah lewat.',
    );
    expect(
      validateBatasWaktu(DateTime(2026, 12, 11), today: DateTime(2026, 12, 11)),
      isNull,
    );
    expect(validateJudul('  '), 'Judul wajib diisi.');
    expect(validateMataKuliah(null), 'Pilih mata kuliah.');
  });

  testWidgets('form kosong menampilkan pesan wajib', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: TaskFormPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Simpan tugas'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Judul wajib diisi.'), findsOneWidget);
    expect(find.text('Pilih batas waktu.'), findsOneWidget);
    expect(find.text('Tambah mata kuliah terlebih dahulu.'), findsOneWidget);
  });
}
