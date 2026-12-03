import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pengingat_tugas_kuliah/database/app_database.dart';
import 'package:pengingat_tugas_kuliah/models/mata_kuliah.dart';
import 'package:pengingat_tugas_kuliah/pages/course_detail_page.dart';
import 'package:pengingat_tugas_kuliah/pages/home_page.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<void> pumpUntil(WidgetTester tester, Finder finder) async {
  final end = DateTime.now().add(const Duration(seconds: 5));
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isNotEmpty) return;
  }
  fail('Tidak menemukan widget yang ditunggu.');
}

Future<void> settle(WidgetTester tester, Finder finder) async {
  await pumpUntil(tester, finder);
  await tester.pumpAndSettle();
}

Finder onDetail(Finder finder) {
  return find.descendant(of: find.byType(CourseDetailPage), matching: finder);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    final folder = await Directory.systemTemp.createTemp('course_refresh_');
    await databaseFactory.setDatabasesPath(folder.path);
    addTearDown(() async {
      await AppDatabase.instance.database.then((db) => db.close());
      await folder.delete(recursive: true);
    });
  });

  setUp(() async {
    final db = await AppDatabase.instance.database;
    await db.delete('tugas');
    await db.delete('mata_kuliah');
  });

  Future<void> openCourses(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomePage()));
    await tester.tap(find.text('Mata Kuliah'));
    final end = DateTime.now().add(const Duration(seconds: 5));
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 50));
      final empty = find.text(
        'Belum ada mata kuliah. Tekan tombol + untuk menambah.',
      );
      if (empty.evaluate().isNotEmpty ||
          find.byType(ListTile).evaluate().isNotEmpty) {
        return;
      }
    }
    fail('Daftar mata kuliah tidak selesai dimuat.');
  }

  testWidgets('mata kuliah baru langsung muncul di daftar', (tester) async {
    await openCourses(tester);
    await tester.tap(find.byTooltip('Tambah mata kuliah'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Statistika');
    await tester.tap(find.text('Simpan'));
    await pumpUntil(tester, find.text('Statistika'));
    expect(
      find.text('Belum ada mata kuliah. Tekan tombol + untuk menambah.'),
      findsNothing,
    );
  });

  testWidgets('perubahan dosen langsung tampil di detail', (tester) async {
    await AppDatabase.instance.saveCourse(
      const MataKuliah(nama: 'Statistika', dosen: 'Lama'),
    );
    await openCourses(tester);
    await pumpUntil(tester, find.text('Statistika'));
    await tester.tap(find.text('Statistika'));
    await settle(tester, find.text('Dosen: Lama'));
    await tester.tap(onDetail(find.byTooltip('Ubah')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), 'Pak Baru');
    await tester.tap(find.text('Simpan'));
    await pumpUntil(tester, find.text('Dosen: Pak Baru'));
    expect(find.text('Dosen: Lama'), findsNothing);
  });

  testWidgets('kembali dari detail memuat ulang daftar', (tester) async {
    await AppDatabase.instance.saveCourse(const MataKuliah(nama: 'Statistika'));
    await openCourses(tester);
    await pumpUntil(tester, find.text('Statistika'));
    await tester.tap(find.text('Statistika'));
    await settle(tester, find.text('Detail mata kuliah'));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Detail mata kuliah'), findsNothing);
    expect(find.text('Statistika'), findsOneWidget);
  });

  testWidgets('hapus dari daftar menghilangkan item', (tester) async {
    await AppDatabase.instance.saveCourse(const MataKuliah(nama: 'Kalkulus'));
    await openCourses(tester);
    await pumpUntil(tester, find.text('Kalkulus'));
    await tester.tap(find.byTooltip('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Hapus'));
    await pumpUntil(
      tester,
      find.text('Belum ada mata kuliah. Tekan tombol + untuk menambah.'),
    );
    expect(find.text('Kalkulus'), findsNothing);
  });

  testWidgets('hapus dari detail menghilangkan item di daftar', (tester) async {
    await AppDatabase.instance.saveCourse(const MataKuliah(nama: 'Statistika'));
    await openCourses(tester);
    await pumpUntil(tester, find.text('Statistika'));
    await tester.tap(find.text('Statistika'));
    await settle(tester, find.text('Detail mata kuliah'));
    await tester.tap(onDetail(find.byTooltip('Hapus')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Hapus'));
    await pumpUntil(
      tester,
      find.text('Belum ada mata kuliah. Tekan tombol + untuk menambah.'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Detail mata kuliah'), findsNothing);
    expect(find.text('Statistika'), findsNothing);
  });
}
