import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pengingat_tugas_kuliah/app_model.dart';
import 'package:pengingat_tugas_kuliah/database/app_database.dart';
import 'package:pengingat_tugas_kuliah/models/mata_kuliah.dart';
import 'package:pengingat_tugas_kuliah/models/tugas.dart';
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

  Widget beranda({Future<List<Tugas>> Function()? muatTugas}) {
    return AppModelScope(
      model: AppModel(),
      child: MaterialApp(
        theme: AppTheme.light(),
        home: TodayPage(muatTugas: muatTugas),
      ),
    );
  }

  testWidgets('beranda menampilkan pesan galat dan tombol coba lagi', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var gagal = false;
    final db = await AppDatabase.open();
    final courseId = await db.insertMataKuliah(
      const MataKuliah(nama: 'Big Data'),
    );
    final taskId = await db.insertTugas(
      Tugas(
        mataKuliahId: courseId,
        judul: 'Laporan bab 2',
        batasWaktu: DateTime.now().add(const Duration(days: 2)),
        prioritas: Prioritas.sedang,
      ),
    );

    Future<List<Tugas>> muat() async {
      if (gagal) {
        throw Exception('database tidak tersedia');
      }
      return (await AppDatabase.open()).getAllTugas();
    }

    await tester.pumpWidget(beranda(muatTugas: muat));
    await tester.pumpAndSettle();
    expect(find.text('Laporan bab 2'), findsOneWidget);
    expect(find.text('Ringkasan tugas gagal dimuat.'), findsNothing);

    // Rusakkan pembacaan, lalu minta beranda memuat ulang.
    gagal = true;
    final state = tester.state<TodayPageState>(find.byType(TodayPage));
    await state.reload();
    await tester.pumpAndSettle();

    expect(find.text('Ringkasan tugas gagal dimuat.'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Coba lagi'), findsOneWidget);

    // Setelah pulih, tombol Coba lagi mengembalikan daftar normal.
    gagal = false;
    await tester.tap(find.widgetWithText(OutlinedButton, 'Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Ringkasan tugas gagal dimuat.'), findsNothing);
    expect(find.text('Laporan bab 2'), findsOneWidget);
    expect((await db.getAllTugas()).single.id, taskId);
  });
}
