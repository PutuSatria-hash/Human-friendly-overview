import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pengingat_tugas_kuliah/database/app_database.dart';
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

  testWidgets('form tugas menawarkan jalan pintas menambah mata kuliah', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const TaskFormPage()),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Belum ada mata kuliah. Tambah dulu dari tab Mata Kuliah.'),
      findsOneWidget,
    );
    expect(find.widgetWithText(OutlinedButton, 'Tambah mata kuliah'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Tambah mata kuliah'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama'),
      'Jaringan Komputer',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();

    // Kembali ke formulir tugas dan mata kuliah baru langsung tersedia.
    expect(
      find.text('Belum ada mata kuliah. Tambah dulu dari tab Mata Kuliah.'),
      findsNothing,
    );
    expect(find.text('Pilih mata kuliah'), findsOneWidget);

    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pumpAndSettle();
    expect(find.text('Jaringan Komputer'), findsWidgets);

    expect(
      (await (await AppDatabase.open()).getAllMataKuliah()).single.nama,
      'Jaringan Komputer',
    );
  });
}
