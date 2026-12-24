import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pengingat_tugas_kuliah/app_model.dart';
import 'package:pengingat_tugas_kuliah/database/app_database.dart';
import 'package:pengingat_tugas_kuliah/models/mata_kuliah.dart';
import 'package:pengingat_tugas_kuliah/models/tugas.dart';
import 'package:pengingat_tugas_kuliah/pages/home_page.dart';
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

  testWidgets('kontrol tugas punya label yang terbaca pembaca layar', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final db = await AppDatabase.open();
    final courseId = await db.insertMataKuliah(
      const MataKuliah(nama: 'Big Data'),
    );
    await db.insertTugas(
      Tugas(
        mataKuliahId: courseId,
        judul: 'Laporan bab 2',
        batasWaktu: DateTime.now().add(const Duration(hours: 3)),
        prioritas: Prioritas.sedang,
      ),
    );

    await tester.pumpWidget(
      AppModelScope(
        model: AppModel(),
        child: MaterialApp(theme: AppTheme.light(), home: const HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    // Beranda memakai ikon centang dengan tooltip bernama tugas.
    expect(
      find.byTooltip('Tandai selesai, Laporan bab 2'),
      findsOneWidget,
    );

    // Tab Tugas memakai Checkbox dengan label semantik yang sama.
    await tester.tap(find.text('Tugas'));
    await tester.pumpAndSettle();

    final checkbox = tester.widget<Checkbox>(find.byType(Checkbox).first);
    expect(checkbox.semanticLabel, 'Tandai selesai, Laporan bab 2');
  });
}
