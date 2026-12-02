import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pengingat_tugas_kuliah/database/app_database.dart';
import 'package:pengingat_tugas_kuliah/main.dart';
import 'package:pengingat_tugas_kuliah/models/mata_kuliah.dart';
import 'package:pengingat_tugas_kuliah/models/tugas.dart';
import 'package:pengingat_tugas_kuliah/pages/home_page.dart';
import 'package:pengingat_tugas_kuliah/pages/task_card.dart';
import 'package:pengingat_tugas_kuliah/pages/task_form_page.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _courseName = 'Sistem Mobile';

Future<void> _show(WidgetTester tester, Finder target) async {
  final deadline = DateTime.now().add(const Duration(seconds: 10));
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 50));
    if (target.evaluate().isNotEmpty) {
      await tester.pumpAndSettle();
      return;
    }
  }
  fail('Widget tidak ditemukan: $target');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final database = AppDatabase.instance;
  late int courseId;
  late DateTime today;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    final directory = await Directory.systemTemp.createTemp('juli_frontend_');
    await databaseFactory.setDatabasesPath(directory.path);
    addTearDown(() async {
      await (await database.database).close();
      await directory.delete(recursive: true);
    });
  });

  setUp(() async {
    final db = await database.database;
    await db.delete('tugas');
    await db.delete('mata_kuliah');
    await database.saveCourse(const MataKuliah(nama: _courseName));
    courseId = (await database.listCourses()).single.id!;
    today = dateOnly(DateTime.now());
  });

  Future<void> task(String title, int days, {bool done = false}) async {
    await database.saveTask(
      Tugas(
        mataKuliahId: courseId,
        judul: title,
        batasWaktu: DateTime(today.year, today.month, today.day + days),
        prioritas: Prioritas.sedang,
        selesai: done,
      ),
    );
  }

  testWidgets('tema dapat diganti dari app shell', (tester) async {
    await tester.pumpWidget(const PengingatTugasApp());
    await _show(tester, find.text('Belum ada tugas mendatang.'));
    expect(find.byType(NavigationBar), findsOneWidget);
    final home = find.byType(HomePage);
    final before = Theme.of(tester.element(home)).brightness;
    final toggle = before == Brightness.light ? 'Tema gelap' : 'Tema terang';
    await tester.tap(find.byTooltip(toggle));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(home)).brightness, isNot(before));
  });

  testWidgets(
    'Beranda membatasi tenggat mendatang dan bereaksi saat dicentang',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await task('Mendatang keempat', 4);
      await task('Terlambat satu', -1);
      await task('Mendatang kedua', 2);
      await task('Mendatang ketiga', 3);
      await task('Mendatang pertama', 1);
      await task('Sudah selesai', 0, done: true);

      await tester.pumpWidget(const PengingatTugasApp());
      await _show(tester, find.text('1 dari 6 tugas selesai'));
      expect(find.text('Mendatang pertama'), findsOneWidget);
      expect(find.text('Mendatang kedua'), findsOneWidget);
      expect(find.text('Mendatang ketiga'), findsOneWidget);
      expect(find.text('Mendatang keempat'), findsNothing);
      expect(find.text('Terlambat satu'), findsNothing);

      final firstCard = find.widgetWithText(TaskCard, 'Mendatang pertama');
      await tester.tap(
        find.descendant(of: firstCard, matching: find.byType(Checkbox)),
      );
      await _show(tester, find.text('2 dari 6 tugas selesai'));
      expect(find.text('Mendatang pertama'), findsNothing);
      expect(find.text('Mendatang keempat'), findsOneWidget);
    },
  );

  testWidgets('Daftar Tugas mengurutkan tenggat dan menyaring empat status', (
    tester,
  ) async {
    await task('Belajar besok', 1);
    await task('Lewat tenggat', -2);
    await task('Sudah dikumpulkan', -1, done: true);

    await tester.pumpWidget(const PengingatTugasApp());
    await tester.tap(find.text('Tugas'));
    await _show(tester, find.text('Belajar besok'));
    expect(
      tester.getTopLeft(find.text('Lewat tenggat')).dy,
      lessThan(tester.getTopLeft(find.text('Sudah dikumpulkan')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Sudah dikumpulkan')).dy,
      lessThan(tester.getTopLeft(find.text('Belajar besok')).dy),
    );
    expect(find.widgetWithText(TaskCard, 'Besok'), findsOneWidget);
    expect(find.widgetWithText(TaskCard, 'Terlambat'), findsOneWidget);

    final expected = {
      'Belum Selesai': ['Lewat tenggat', 'Belajar besok'],
      'Selesai': ['Sudah dikumpulkan'],
      'Terlambat': ['Lewat tenggat'],
      'Semua': ['Lewat tenggat', 'Sudah dikumpulkan', 'Belajar besok'],
    };
    for (final entry in expected.entries) {
      await tester.tap(find.widgetWithText(ChoiceChip, entry.key));
      await tester.pumpAndSettle();
      for (final title in expected['Semua']!) {
        expect(
          find.text(title),
          entry.value.contains(title) ? findsOneWidget : findsNothing,
        );
      }
    }
  });

  testWidgets('detail mata kuliah membatasi tugas dan memvalidasi form tugas', (
    tester,
  ) async {
    await task('Laporan lama', 0, done: true);
    await database.saveCourse(const MataKuliah(nama: 'Jaringan'));
    final otherCourse = (await database.listCourses()).firstWhere(
      (course) => course.nama == 'Jaringan',
    );
    await database.saveTask(
      Tugas(
        mataKuliahId: otherCourse.id!,
        judul: 'Tugas kelas lain',
        batasWaktu: today,
        prioritas: Prioritas.rendah,
      ),
    );

    await tester.pumpWidget(const PengingatTugasApp());
    await tester.tap(find.text('Mata Kuliah'));
    await _show(tester, find.text(_courseName));
    await tester.tap(find.text(_courseName));
    await _show(tester, find.text('1 dari 1 tugas selesai'));
    expect(find.text('0 tugas belum selesai'), findsOneWidget);
    expect(find.text('Laporan lama'), findsOneWidget);
    expect(find.text('Tugas kelas lain'), findsNothing);
    await tester.tap(find.byTooltip('Tambah tugas'));
    await _show(tester, find.byType(Form));
    final form = find.byType(TaskFormPage);
    expect(
      find.descendant(of: form, matching: find.text(_courseName)),
      findsOneWidget,
    );
    final save = find.widgetWithText(FilledButton, 'Simpan');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await _show(tester, find.text('Judul wajib diisi.'));
    expect(find.text('Pilih batas waktu.'), findsOneWidget);

    final titleField = find.widgetWithText(TextFormField, 'Judul');
    await tester.ensureVisible(titleField);
    await tester.enterText(titleField, 'Tugas dari form');
    final deadlineField = find.widgetWithText(TextFormField, 'Batas waktu');
    await tester.ensureVisible(deadlineField);
    await tester.tap(deadlineField);
    await _show(tester, find.byType(DatePickerDialog));
    final picker = tester.widget<DatePickerDialog>(
      find.byType(DatePickerDialog),
    );
    expect(picker.firstDate, today);
    await tester.tap(find.text('Pilih'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(save);
    await tester.tap(save);
    await _show(tester, find.text('1 dari 2 tugas selesai'));
    expect(find.text('1 tugas belum selesai'), findsOneWidget);
    expect(find.text('Tugas dari form'), findsOneWidget);
  });
}
