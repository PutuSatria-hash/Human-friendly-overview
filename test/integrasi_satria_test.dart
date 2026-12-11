import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pengingat_tugas_kuliah/app_model.dart';
import 'package:pengingat_tugas_kuliah/database/app_database.dart';
import 'package:pengingat_tugas_kuliah/models/mata_kuliah.dart';
import 'package:pengingat_tugas_kuliah/models/tanda_tugas.dart';
import 'package:pengingat_tugas_kuliah/models/tugas.dart';
import 'package:pengingat_tugas_kuliah/pages/home_page.dart';
import 'package:pengingat_tugas_kuliah/pages/task_list_page.dart';
import 'package:pengingat_tugas_kuliah/pages/today_page.dart';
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

  test('tugas besok oranye dan yang lewat berwarna merah', () {
    final sekarang = DateTime(2026, 12, 11, 9);
    final besok = Tugas(
      mataKuliahId: 1,
      judul: 'Besok',
      batasWaktu: DateTime(2026, 12, 12, 8),
      prioritas: Prioritas.sedang,
    );
    final lewat = Tugas(
      mataKuliahId: 1,
      judul: 'Lewat',
      batasWaktu: DateTime(2026, 12, 10, 8),
      prioritas: Prioritas.tinggi,
    );
    final selesai = lewat.copyWith(selesai: true);

    expect(tandaTugas(besok, sekarang), TandaTugas.besok);
    expect(warnaTanda(TandaTugas.besok), Colors.orange);
    expect(tandaTugas(lewat, sekarang), TandaTugas.terlambat);
    expect(warnaTanda(TandaTugas.terlambat), Colors.red);
    expect(tandaTugas(selesai, sekarang), TandaTugas.biasa);
  });

  testWidgets('beranda menampilkan jumlah dan tiga tenggat terdekat', (
    tester,
  ) async {
    final db = await AppDatabase.open();
    final courseId = await db.insertMataKuliah(
      const MataKuliah(nama: 'Basis Data'),
    );
    final now = DateTime.now();
    for (final (judul, hari) in [
      ('Paling dekat', 1),
      ('Kedua', 2),
      ('Ketiga', 3),
      ('Keempat', 4),
      ('Sudah lewat', -2),
    ]) {
      await db.insertTugas(
        Tugas(
          mataKuliahId: courseId,
          judul: judul,
          batasWaktu: now.add(Duration(days: hari)),
          prioritas: Prioritas.rendah,
        ),
      );
    }

    await tester.pumpWidget(
      AppModelScope(
        model: AppModel(),
        child: const MaterialApp(home: TodayPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum selesai: 5'), findsOneWidget);
    expect(find.text('Terlambat: 1'), findsOneWidget);
    expect(find.text('Sudah lewat'), findsWidgets);
    expect(find.text('Paling dekat'), findsOneWidget);
    expect(find.text('Kedua'), findsOneWidget);
    expect(find.text('Ketiga'), findsNothing);
    expect(find.text('Keempat'), findsNothing);
  });

  testWidgets('filter terlambat dan pencarian judul', (tester) async {
    final db = await AppDatabase.open();
    final courseId = await db.insertMataKuliah(
      const MataKuliah(nama: 'Mobile'),
    );
    final now = DateTime.now();
    await db.insertTugas(
      Tugas(
        mataKuliahId: courseId,
        judul: 'Laporan lewat',
        batasWaktu: now.subtract(const Duration(days: 2)),
        prioritas: Prioritas.tinggi,
      ),
    );
    await db.insertTugas(
      Tugas(
        mataKuliahId: courseId,
        judul: 'Proposal depan',
        batasWaktu: now.add(const Duration(days: 3)),
        prioritas: Prioritas.sedang,
      ),
    );

    await tester.pumpWidget(const MaterialApp(home: TaskListPage()));
    await tester.pumpAndSettle();

    expect(find.text('Laporan lewat'), findsOneWidget);
    expect(find.text('Proposal depan'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Terlambat'));
    await tester.pumpAndSettle();
    expect(find.text('Laporan lewat'), findsOneWidget);
    expect(find.text('Proposal depan'), findsNothing);

    await tester.tap(find.widgetWithText(FilterChip, 'Semua'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'proposal');
    await tester.pumpAndSettle();
    expect(find.text('Proposal depan'), findsOneWidget);
    expect(find.text('Laporan lewat'), findsNothing);
  });

  testWidgets('mata kuliah bisa ditambah dan nama ganda ditolak', (
    tester,
  ) async {
    await tester.pumpWidget(
      AppModelScope(
        model: AppModel(),
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mata Kuliah'));
    await tester.pumpAndSettle();
    expect(
      find.text('Belum ada mata kuliah. Tekan tombol + untuk menambah.'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Tambah mata kuliah'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Nama'), 'Statistika');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Statistika'), findsOneWidget);

    await tester.tap(find.byTooltip('Tambah mata kuliah'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Nama'), 'statistika');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Nama mata kuliah sudah digunakan.'), findsOneWidget);
  });

  testWidgets('mata kuliah yang masih punya tugas tidak bisa dihapus', (
    tester,
  ) async {
    final db = await AppDatabase.open();
    final courseId = await db.insertMataKuliah(
      const MataKuliah(nama: 'Algoritma', dosen: 'Pak Made'),
    );
    await db.insertTugas(
      Tugas(
        mataKuliahId: courseId,
        judul: 'Studi kasus',
        batasWaktu: DateTime.now().add(const Duration(days: 2)),
        prioritas: Prioritas.sedang,
      ),
    );

    await tester.pumpWidget(
      AppModelScope(
        model: AppModel(),
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mata Kuliah'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Algoritma'));
    await tester.pumpAndSettle();

    expect(find.text('0 dari 1 tugas selesai'), findsOneWidget);
    await tester.tap(find.byTooltip('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(
      find.text('Mata kuliah tidak bisa dihapus karena masih punya tugas.'),
      findsOneWidget,
    );
    expect(await (await AppDatabase.open()).getAllMataKuliah(), isNotEmpty);
  });
}
