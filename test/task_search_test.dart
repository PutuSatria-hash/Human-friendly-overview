import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pengingat_tugas_kuliah/database/app_database.dart';
import 'package:pengingat_tugas_kuliah/pages/home_page.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    final folder = await Directory.systemTemp.createTemp('search_tasks_');
    await databaseFactory.setDatabasesPath(folder.path);
    final db = await AppDatabase.instance.database;
    addTearDown(() async {
      await db.close();
      await folder.delete(recursive: true);
    });
    final id = await db.insert('mata_kuliah', {'nama': 'Statistika'});
    for (final title in ['Laporan 10%', 'Kuis_Awal', 'Kuis Akhir']) {
      await db.insert('tugas', {
        'mata_kuliah_id': id,
        'judul': title,
        'deskripsi': 'data contoh',
        'batas_waktu': '2026-12-15',
        'prioritas': 'Sedang',
      });
    }
  });
  test(
    'mencari hanya judul, termasuk karakter khusus secara literal',
    () async {
      final search = AppDatabase.instance.searchTaskTitles;
      expect((await search('  KUis ')).map((r) => r.title), [
        'Kuis Akhir',
        'Kuis_Awal',
      ]);
      expect(await search('%'), [(title: 'Laporan 10%', course: 'Statistika')]);
      expect((await search('_')).single.title, 'Kuis_Awal');
      for (final term in ['  ', 'Statistika', 'contoh', "'"]) {
        expect(await search(term), isEmpty);
      }
    },
  );
  testWidgets('pencarian dapat dibuka dari daftar tugas dan dibersihkan', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HomePage()));
    await tester.tap(find.text('Tugas'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Cari judul tugas'));
    await tester.pumpAndSettle();
    expect(find.text('Ketik sebagian judul tugas.'), findsOneWidget);
    final input = find.byType(TextField);
    await tester.enterText(input, 'laporan');
    await tester.pumpAndSettle();
    expect(find.text('Laporan 10%'), findsOneWidget);
    expect(find.text('Statistika'), findsOneWidget);
    await tester.enterText(input, 'tidak cocok');
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada judul tugas yang cocok.'), findsOneWidget);
    expect(find.text('Laporan 10%'), findsNothing);
    await tester.enterText(input, '');
    await tester.pumpAndSettle();
    expect(find.text('Ketik sebagian judul tugas.'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Daftar Tugas'), findsOneWidget);
  });
}
