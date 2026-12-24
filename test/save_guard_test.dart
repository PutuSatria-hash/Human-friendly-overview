import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pengingat_tugas_kuliah/database/app_database.dart';
import 'package:pengingat_tugas_kuliah/models/mata_kuliah.dart';
import 'package:pengingat_tugas_kuliah/models/tugas.dart';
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

  testWidgets('form menahan Back dan pemilih tanggal selama menyimpan', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final db = await AppDatabase.open();
    final courseId = await db.insertMataKuliah(
      const MataKuliah(nama: 'Big Data'),
    );
    final taskId = await db.insertTugas(
      Tugas(
        mataKuliahId: courseId,
        judul: 'Laporan bab 2',
        batasWaktu: DateTime.now().add(const Duration(days: 3)),
        prioritas: Prioritas.sedang,
      ),
    );
    final task = (await db.getAllTugas()).single;

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: TaskFormPage(tugas: task)),
    );
    await tester.pumpAndSettle();

    final popScope = tester.widget<PopScope>(find.byType(PopScope));
    expect(popScope.canPop, isTrue);

    // Tekan Simpan tanpa menunggu selesai, lalu periksa keadaan saat menyimpan.
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan tugas'));
    await tester.pump();

    final savingScope = tester.widget<PopScope>(find.byType(PopScope));
    expect(
      savingScope.canPop,
      isFalse,
      reason: 'Back harus ditahan selama penyimpanan berjalan.',
    );
    expect(find.text('Menyimpan...'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsWidgets);

    // Pemilih tanggal tidak lagi menerima ketukan saat menyimpan.
    final tanggalField = find.descendant(
      of: find.widgetWithText(TextFormField, 'Pilih tanggal'),
      matching: find.byType(TextField),
    );
    expect(tester.widget<TextField>(tanggalField).onTap, isNull);

    // Mengetuk kolom tanggal tidak membuka kalender selama menyimpan.
    await tester.tap(tanggalField, warnIfMissed: false);
    await tester.pump();
    expect(find.byType(DatePickerDialog), findsNothing);

    // Seluruh kontrol form ikut terkunci, bukan hanya pemilih tanggal.
    final judulField = find.descendant(
      of: find.widgetWithText(TextFormField, 'Laporan bab 2'),
      matching: find.byType(TextField),
    );
    expect(
      tester.widget<TextField>(judulField).enabled,
      isFalse,
      reason: 'Judul tidak boleh bisa diubah saat menyimpan.',
    );
    expect(
      tester.widget<DropdownButton<int>>(find.byType(DropdownButton<int>))
          .onChanged,
      isNull,
      reason: 'Pilihan mata kuliah tidak boleh berubah saat menyimpan.',
    );
    for (final chip in tester.widgetList<ChoiceChip>(find.byType(ChoiceChip))) {
      expect(chip.onSelected, isNull);
    }
    // Tombol Batal pun tidak boleh menutup form di tengah penyimpanan.
    expect(
      tester
          .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Batal'))
          .onPressed,
      isNull,
    );

    await tester.pumpAndSettle();
    expect((await db.getAllTugas()).single.id, taskId);
  });
}
