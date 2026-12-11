import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pengingat_tugas_kuliah/database/app_database.dart';
import 'package:pengingat_tugas_kuliah/models/mata_kuliah.dart';
import 'package:pengingat_tugas_kuliah/models/tugas.dart';
import 'package:pengingat_tugas_kuliah/pages/task_list_page.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    await AppDatabase.resetForTest();
    final db = await AppDatabase.open(path: inMemoryDatabasePath);
    final courseId = await db.insertMataKuliah(
      const MataKuliah(nama: 'Basis Data', dosen: 'Bu Rina', hariKuliah: 'Senin'),
    );
    await db.insertTugas(
      Tugas(
        mataKuliahId: courseId,
        judul: 'Diagram relasi',
        deskripsi: 'ERD',
        batasWaktu: DateTime.now().add(const Duration(days: 3)),
        prioritas: Prioritas.tinggi,
      ),
    );
  });

  tearDown(() async {
    await AppDatabase.resetForTest();
  });

  testWidgets('checkbox menandai tugas selesai', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TaskListPage()));
    await tester.pumpAndSettle();

    expect(find.text('Diagram relasi'), findsOneWidget);
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    final checkbox = tester.widget<Checkbox>(find.byType(Checkbox));
    expect(checkbox.value, isTrue);
    final tasks = await (await AppDatabase.open()).getAllTugas();
    expect(tasks.single.selesai, isTrue);
  });

  testWidgets('hapus tugas lewat dialog konfirmasi', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TaskListPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus tugas?'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Diagram relasi'), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada tugas. Tekan tombol + untuk menambah.'), findsOneWidget);
    expect(await (await AppDatabase.open()).getAllTugas(), isEmpty);
  });
}
