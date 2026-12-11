import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pengingat_tugas_kuliah/database/app_database.dart';
import 'package:pengingat_tugas_kuliah/models/mata_kuliah.dart';
import 'package:pengingat_tugas_kuliah/models/tugas.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    await AppDatabase.resetForTest();
  });

  tearDown(() async {
    await AppDatabase.resetForTest();
  });

  test('foreign key aktif dan tugas menempel ke mata kuliah', () async {
    final db = await AppDatabase.open(path: inMemoryDatabasePath);
    expect(await db.foreignKeysEnabled(), isTrue);

    final courseId = await db.insertMataKuliah(
      const MataKuliah(
        nama: 'Basis Data',
        dosen: 'Bu Rina',
        hariKuliah: 'Senin',
      ),
    );
    final taskId = await db.insertTugas(
      Tugas(
        mataKuliahId: courseId,
        judul: 'Diagram relasi',
        deskripsi: 'Gambar ERD',
        batasWaktu: DateTime(2026, 12, 20),
        prioritas: Prioritas.tinggi,
      ),
    );

    final tasks = await db.getAllTugas();
    expect(tasks, hasLength(1));
    expect(tasks.single.id, taskId);
    expect(tasks.single.judul, 'Diagram relasi');
    expect(tasks.single.deskripsi, 'Gambar ERD');
    expect(tasks.single.namaMataKuliah, 'Basis Data');
    expect(tasks.single.prioritas, Prioritas.tinggi);
    expect(tasks.single.selesai, isFalse);
    expect(tasks.single.batasWaktu, DateTime(2026, 12, 20));

    expect(
      () => db.insertTugas(
        Tugas(
          mataKuliahId: 999,
          judul: 'Tanpa mata kuliah',
          batasWaktu: DateTime(2026, 12, 21),
          prioritas: Prioritas.rendah,
        ),
      ),
      throwsA(isA<MissingCourseException>()),
    );
  });

  test('mata kuliah yang masih punya tugas tidak bisa dihapus', () async {
    final db = await AppDatabase.open(path: inMemoryDatabasePath);
    final courseId = await db.insertMataKuliah(
      const MataKuliah(nama: 'Aljabar'),
    );
    final taskId = await db.insertTugas(
      Tugas(
        mataKuliahId: courseId,
        judul: 'Latihan soal',
        batasWaktu: DateTime(2026, 12, 18),
        prioritas: Prioritas.sedang,
      ),
    );

    expect(
      () => db.deleteMataKuliah(courseId),
      throwsA(isA<CourseHasTasksException>()),
    );
    expect(await db.getAllMataKuliah(), hasLength(1));

    await db.deleteTugas(taskId);
    await db.deleteMataKuliah(courseId);
    expect(await db.getAllMataKuliah(), isEmpty);
    expect(await db.getAllTugas(), isEmpty);
  });

  test('nama mata kuliah unik tanpa memedulikan huruf besar', () async {
    final db = await AppDatabase.open(path: inMemoryDatabasePath);
    await db.insertMataKuliah(const MataKuliah(nama: 'Basis Data'));
    expect(
      () => db.insertMataKuliah(const MataKuliah(nama: 'basis data')),
      throwsA(isA<DuplicateCourseNameException>()),
    );
    expect(
      () => db.insertMataKuliah(const MataKuliah(nama: '   ')),
      throwsArgumentError,
    );
  });

  test('ubah tugas dan status selesai tersimpan', () async {
    final db = await AppDatabase.open(path: inMemoryDatabasePath);
    final courseId = await db.insertMataKuliah(
      const MataKuliah(nama: 'Mobile'),
    );
    final otherId = await db.insertMataKuliah(
      const MataKuliah(nama: 'Jaringan'),
    );
    final taskId = await db.insertTugas(
      Tugas(
        mataKuliahId: courseId,
        judul: 'Prototype',
        batasWaktu: DateTime(2026, 12, 22),
        prioritas: Prioritas.rendah,
      ),
    );

    await db.updateTugas(
      Tugas(
        id: taskId,
        mataKuliahId: otherId,
        judul: 'Prototype navigasi',
        deskripsi: 'Lima halaman',
        batasWaktu: DateTime(2026, 12, 23),
        prioritas: Prioritas.sedang,
        selesai: true,
      ),
    );

    final tasks = await db.getTugasByMataKuliah(otherId);
    expect(tasks, hasLength(1));
    expect(tasks.single.judul, 'Prototype navigasi');
    expect(tasks.single.deskripsi, 'Lima halaman');
    expect(tasks.single.selesai, isTrue);
    expect(tasks.single.namaMataKuliah, 'Jaringan');
    expect(await db.getTugasByMataKuliah(courseId), isEmpty);
  });

  test('data tetap ada setelah database ditutup dan dibuka lagi', () async {
    final directory = await Directory.systemTemp.createTemp('pengingat_tugas_');
    addTearDown(() async {
      await AppDatabase.resetForTest();
      if (directory.existsSync()) {
        await directory.delete(recursive: true);
      }
    });
    final path = p.join(directory.path, 'tugas.db');

    final created = await AppDatabase.open(path: path);
    final courseId = await created.insertMataKuliah(
      const MataKuliah(nama: 'Statistika', dosen: 'Pak Budi', hariKuliah: 'Rabu'),
    );
    await created.insertTugas(
      Tugas(
        mataKuliahId: courseId,
        judul: 'Uji hipotesis',
        batasWaktu: DateTime(2026, 12, 19),
        prioritas: Prioritas.tinggi,
      ),
    );
    await created.close();

    final reopened = await AppDatabase.open(path: path);
    final tasks = await reopened.getAllTugas();
    expect(tasks.single.judul, 'Uji hipotesis');
    expect(tasks.single.namaMataKuliah, 'Statistika');
    expect(await reopened.foreignKeysEnabled(), isTrue);
  });
}
