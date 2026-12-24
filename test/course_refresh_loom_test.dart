import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pengingat_tugas_kuliah/app_model.dart';
import 'package:pengingat_tugas_kuliah/database/app_database.dart';
import 'package:pengingat_tugas_kuliah/models/mata_kuliah.dart';
import 'package:pengingat_tugas_kuliah/pages/course_detail_page.dart';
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

  Future<void> openCoursesTab(WidgetTester tester) async {
    await tester.pumpWidget(
      AppModelScope(
        model: AppModel(),
        child: MaterialApp(theme: AppTheme.light(), home: const HomePage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mata Kuliah'));
    await tester.pumpAndSettle();
  }

  testWidgets('ubah mata kuliah dari detail ikut memperbarui daftar', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final db = await AppDatabase.open();
    final id = await db.insertMataKuliah(
      const MataKuliah(nama: 'Statistika', dosen: 'Dosen Lama'),
    );

    await openCoursesTab(tester);
    expect(find.text('Statistika'), findsOneWidget);

    await tester.tap(find.text('Statistika'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Dosen Lama'), findsWidgets);

    await tester.tap(find.byTooltip('Ubah'));
    await tester.pumpAndSettle();

    final namaField = find.widgetWithText(TextFormField, 'Statistika');
    await tester.enterText(namaField, 'Statistika Lanjut');
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Statistika Lanjut'), findsOneWidget);
    expect(find.text('Statistika'), findsNothing);
    expect((await db.getMataKuliah(id))!.nama, 'Statistika Lanjut');
  });

  testWidgets('hapus mata kuliah dari detail menghapusnya dari daftar', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final db = await AppDatabase.open();
    await db.insertMataKuliah(const MataKuliah(nama: 'Kalkulus'));

    await openCoursesTab(tester);
    await tester.tap(find.text('Kalkulus'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(find.byType(CourseDetailPage), findsNothing);
    expect(find.text('Kalkulus'), findsNothing);
    expect(
      find.text('Belum ada mata kuliah. Tekan tombol + untuk menambah.'),
      findsOneWidget,
    );
  });
}
