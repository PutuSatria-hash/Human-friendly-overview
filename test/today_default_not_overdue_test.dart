import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pengingat_tugas_kuliah/database/app_database.dart';
import 'package:pengingat_tugas_kuliah/models/mata_kuliah.dart';
import 'package:pengingat_tugas_kuliah/models/tanda_tugas.dart';
import 'package:pengingat_tugas_kuliah/pages/task_form_page.dart';
import 'package:pengingat_tugas_kuliah/theme/app_theme.dart';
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

  testWidgets(
    'tugas baru dengan tanggal hari ini tidak langsung terlambat',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final db = await AppDatabase.open();
      await db.insertMataKuliah(const MataKuliah(nama: 'Big Data'));

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light(), home: const TaskFormPage()),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Apa yang perlu dikerjakan?'),
        'Laporan hari ini',
      );

      // Pilih tanggal hari ini tanpa menyentuh kolom jam.
      await tester.tap(find.widgetWithText(TextFormField, 'Pilih tanggal'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      // Pilih mata kuliah.
      await tester.tap(find.byType(DropdownButton<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Big Data').last);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Simpan tugas'));
      await tester.pumpAndSettle();

      final tersimpan = (await db.getAllTugas()).single;
      expect(tersimpan.judul, 'Laporan hari ini');

      // Inti keluhan audit: tugas yang baru dibuat hari ini tidak boleh merah.
      expect(
        tugasTerlambat(tersimpan, DateTime.now()),
        isFalse,
        reason: 'Bawaan jam untuk tanggal hari ini harus aman, bukan 08.00 '
            'yang bisa sudah lewat saat tugas dibuat.',
      );
      expect(tandaTugas(tersimpan, DateTime.now()), isNot(TandaTugas.terlambat));
    },
  );
}
