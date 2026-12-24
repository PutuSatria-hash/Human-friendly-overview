import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pengingat_tugas_kuliah/database/app_database.dart';
import 'package:pengingat_tugas_kuliah/models/mata_kuliah.dart';
import 'package:pengingat_tugas_kuliah/models/tugas.dart';
import 'package:pengingat_tugas_kuliah/pages/course_detail_page.dart';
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

  test('tenggat lama yang sudah lewat boleh dipertahankan saat mengubah', () {
    final today = DateTime(2026, 12, 11);
    final deadline = DateTime(2026, 12, 5, 23, 59);

    expect(validateBatasWaktu(deadline, today: today), isNotNull);
    expect(
      validateBatasWaktu(deadline, today: today, existing: deadline),
      isNull,
    );
    // Mengganti ke tanggal lewat yang lain tetap ditolak.
    expect(
      validateBatasWaktu(
        DateTime(2026, 12, 4),
        today: today,
        existing: deadline,
      ),
      isNotNull,
    );
  });

  testWidgets('form ubah tugas bisa disimpan meski tenggatnya sudah lewat', (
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
        judul: 'Laporan lama',
        batasWaktu: DateTime.now().subtract(const Duration(days: 3)),
        prioritas: Prioritas.sedang,
      ),
    );
    final task = (await db.getAllTugas()).single;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: TaskFormPage(tugas: task),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Laporan lama'),
      'Laporan lama revisi',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan tugas'));
    await tester.pumpAndSettle();

    final saved = (await db.getAllTugas()).single;
    expect(saved.id, taskId);
    expect(saved.judul, 'Laporan lama revisi');
  });

  testWidgets('form tugas punya kotak centang status selesai', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final db = await AppDatabase.open();
    final courseId = await db.insertMataKuliah(
      const MataKuliah(nama: 'Statistika'),
    );
    final taskId = await db.insertTugas(
      Tugas(
        mataKuliahId: courseId,
        judul: 'Kuis pekan 4',
        batasWaktu: DateTime.now().add(const Duration(days: 2)),
        prioritas: Prioritas.sedang,
      ),
    );
    final task = (await db.getAllTugas()).single;

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: TaskFormPage(tugas: task)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tandai sudah selesai'), findsOneWidget);
    expect(find.byType(CheckboxListTile), findsOneWidget);

    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan tugas'));
    await tester.pumpAndSettle();

    final saved = (await db.getAllTugas()).single;
    expect(saved.id, taskId);
    expect(saved.selesai, isTrue);
  });

  testWidgets('detail mata kuliah bisa menambah tugas langsung', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final db = await AppDatabase.open();
    final courseId = await db.insertMataKuliah(
      const MataKuliah(nama: 'Pemrograman Mobile'),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: CourseDetailPage(courseId: courseId),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada tugas untuk mata kuliah ini.'), findsOneWidget);

    await tester.tap(find.byTooltip('Tambah tugas'));
    await tester.pumpAndSettle();

    final form = tester.widget<TaskFormPage>(find.byType(TaskFormPage));
    expect(form.mataKuliahAwal, courseId);
    expect(find.text('Pemrograman Mobile'), findsWidgets);
  });
}
