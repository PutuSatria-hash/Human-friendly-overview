import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pengingat_tugas_kuliah/app_model.dart';
import 'package:pengingat_tugas_kuliah/database/app_database.dart';
import 'package:pengingat_tugas_kuliah/models/mata_kuliah.dart';
import 'package:pengingat_tugas_kuliah/models/tugas.dart';
import 'package:pengingat_tugas_kuliah/pages/task_form_page.dart';
import 'package:pengingat_tugas_kuliah/pages/today_page.dart';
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

  testWidgets('beranda membedakan belum ada tugas dan semua selesai', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    Widget beranda() => AppModelScope(
      model: AppModel(),
      child: MaterialApp(theme: AppTheme.light(), home: const TodayPage()),
    );

    await tester.pumpWidget(beranda());
    await tester.pumpAndSettle();
    expect(
      find.text('Belum ada tugas. Tekan tombol + untuk menambah.'),
      findsOneWidget,
    );

    final db = await AppDatabase.open();
    final courseId = await db.insertMataKuliah(
      const MataKuliah(nama: 'Statistika'),
    );
    await db.insertTugas(
      Tugas(
        mataKuliahId: courseId,
        judul: 'Kuis pekan 4',
        batasWaktu: DateTime.now().add(const Duration(days: 3)),
        prioritas: Prioritas.sedang,
        selesai: true,
      ),
    );

    // Widget baru supaya state halaman benar-benar dimuat ulang dari database.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.pumpWidget(beranda());
    await tester.pumpAndSettle();

    expect(find.text('Semua tugas sudah selesai. Kerja bagus.'), findsOneWidget);
    expect(
      find.text('Belum ada tugas. Tekan tombol + untuk menambah.'),
      findsNothing,
    );
  });

  testWidgets('memilih tanggal hari ini tidak memakai jam yang sudah lewat', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final db = await AppDatabase.open();
    await db.insertMataKuliah(const MataKuliah(nama: 'Big Data'));

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const TaskFormPage()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TextFormField, 'Pilih tanggal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    final waktuField = tester.widget<TextFormField>(
      find.widgetWithText(TextFormField, 'Pilih waktu'),
    );
    final teks = waktuField.controller!.text;
    // Hari ini harus bawaan akhir hari, bukan 08.00 yang bisa sudah lewat.
    expect(teks, '23:59');

    final parts = teks.split(':');
    final jam = int.parse(parts[0]);
    final menit = int.parse(parts[1]);
    final dipilih = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
      jam,
      menit,
    );
    expect(
      dipilih.isBefore(DateTime.now()),
      isFalse,
      reason: 'Jam bawaan tidak boleh sudah lewat supaya tugas baru tidak '
          'langsung berstatus terlambat.',
    );
  });

  testWidgets('memilih tanggal lain tetap memakai jam 08.00', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final db = await AppDatabase.open();
    await db.insertMataKuliah(const MataKuliah(nama: 'Big Data'));

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const TaskFormPage()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TextFormField, 'Pilih tanggal'));
    await tester.pumpAndSettle();

    // Pilih tanggal 3 hari lagi dari kalender.
    final target = DateTime.now().add(const Duration(days: 3));
    await tester.tap(find.text('${target.day}').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    final waktuField = tester.widget<TextFormField>(
      find.widgetWithText(TextFormField, 'Pilih waktu'),
    );
    expect(waktuField.controller!.text, '08:00');
  });
}
