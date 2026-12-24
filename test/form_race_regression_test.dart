import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pengingat_tugas_kuliah/database/app_database.dart';
import 'package:pengingat_tugas_kuliah/models/mata_kuliah.dart';
import 'package:pengingat_tugas_kuliah/models/tugas.dart';
import 'package:pengingat_tugas_kuliah/pages/course_form_page.dart';
import 'package:pengingat_tugas_kuliah/pages/task_form_page.dart';
import 'package:pengingat_tugas_kuliah/theme/app_theme.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Membuka kalender lalu memilih tanggal hari ini (tanggal awal dialog).
Future<void> pilihHariIni(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(TextFormField, 'Pilih tanggal'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

/// Membuka kalender lalu memilih tanggal 15 bulan depan.
///
/// Tanggal 15 ada di setiap bulan, dan navigasi bulan dipakai supaya tes tidak
/// bergantung pada tanggal hari ini (aman di akhir bulan seperti 27-31).
Future<void> pilihBulanDepan(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(TextFormField, 'Pilih tanggal'));
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.chevron_right));
  await tester.pumpAndSettle();
  await tester.tap(find.text('15').last);
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

/// Membuka kalender lalu kembali ke bulan berjalan dan memilih hari ini.
Future<void> pilihKembaliHariIni(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(TextFormField, 'Pilih tanggal'));
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.chevron_left));
  await tester.pumpAndSettle();
  await tester.tap(find.text('${DateTime.now().day}').last);
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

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

  testWidgets('kembali ke tanggal hari ini memakai 23.59 lagi, bukan 08.00', (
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

    String waktu() {
      return tester
          .widget<TextFormField>(
            find.widgetWithText(TextFormField, 'Pilih waktu'),
          )
          .controller!
          .text;
    }

    // Hari ini lebih dulu: bawaan akhir hari.
    await pilihHariIni(tester);
    expect(waktu(), '23:59');

    // Pindah ke tanggal lain: bawaan 08.00.
    await pilihBulanDepan(tester);
    expect(waktu(), '08:00');

    // Pastikan yang terpilih benar-benar 15 bulan depan, bukan tanggal 15 di
    // bulan berjalan. Asersi ini tidak bergantung tanggal hari ini, jadi tetap
    // sah pada 27-31 saat "hari ini + 4" sudah masuk bulan berikutnya.
    final teksTanggal = tester
        .widget<TextFormField>(
          find.widgetWithText(TextFormField, 'Pilih tanggal'),
        )
        .controller!
        .text;
    const namaBulan = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final sekarang = DateTime.now();
    final bulanDepan = DateTime(sekarang.year, sekarang.month + 1, 15);
    expect(
      teksTanggal,
      '15 ${namaBulan[bulanDepan.month - 1]} ${bulanDepan.year}',
      reason: 'Pemilihan tanggal harus lewat navigasi bulan, bukan nomor hari '
          'yang bisa menunjuk bulan yang salah.',
    );

    // Kembali ke hari ini tanpa pernah memilih jam: harus 23.59 lagi.
    await pilihKembaliHariIni(tester);

    expect(
      waktu(),
      '23:59',
      reason: 'Sisa 08.00 dari tanggal lain tidak boleh terbawa ke hari ini.',
    );
  });

  testWidgets('jam tugas lama tetap dipertahankan saat tanggal diganti', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final db = await AppDatabase.open();
    final courseId = await db.insertMataKuliah(
      const MataKuliah(nama: 'Big Data'),
    );
    await db.insertTugas(
      Tugas(
        mataKuliahId: courseId,
        judul: 'Laporan bab 2',
        // Jam yang sudah dipilih pengguna sebelumnya.
        batasWaktu: DateTime.now().add(const Duration(days: 2)).copyWith(
          hour: 14,
          minute: 30,
        ),
        prioritas: Prioritas.sedang,
      ),
    );
    final task = (await db.getAllTugas()).single;

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: TaskFormPage(tugas: task)),
    );
    await tester.pumpAndSettle();

    // Ganti tanggal ke tanggal lain: jam 14.30 harus bertahan.
    await pilihBulanDepan(tester);

    final waktu = tester
        .widget<TextFormField>(
          find.widgetWithText(TextFormField, 'Pilih waktu'),
        )
        .controller!
        .text;
    expect(
      waktu,
      '14:30',
      reason: 'Jam pilihan pengguna tidak boleh ditimpa bawaan tanggal.',
    );
  });

  testWidgets('form mata kuliah menahan Back selama menyimpan', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const CourseFormPage()),
    );
    await tester.pumpAndSettle();

    expect(tester.widget<PopScope>(find.byType(PopScope)).canPop, isTrue);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama'),
      'Jaringan Komputer',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pump();

    expect(
      tester.widget<PopScope>(find.byType(PopScope)).canPop,
      isFalse,
      reason: 'Back harus ditahan supaya daftar tidak ditinggal tanpa reload.',
    );

    await tester.pumpAndSettle();
    expect(
      (await (await AppDatabase.open()).getAllMataKuliah()).single.nama,
      'Jaringan Komputer',
    );
  });
}
