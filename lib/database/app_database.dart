import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/mata_kuliah.dart';
import '../models/tanggal.dart';
import '../models/tugas.dart';

class DuplicateCourseNameException implements Exception {
  const DuplicateCourseNameException();

  String get message => 'Nama mata kuliah sudah digunakan.';

  @override
  String toString() => message;
}

class CourseHasTasksException implements Exception {
  const CourseHasTasksException();

  String get message =>
      'Mata kuliah tidak bisa dihapus karena masih punya tugas.';

  @override
  String toString() => message;
}

class MissingCourseException implements Exception {
  const MissingCourseException();

  String get message => 'Mata kuliah tidak ditemukan.';

  @override
  String toString() => message;
}

class AppDatabase {
  AppDatabase._(this._db);

  final Database _db;

  static AppDatabase? _instance;
  static Future<AppDatabase>? _opening;

  static Future<AppDatabase> open({String? path}) {
    final existing = _instance;
    if (existing != null) {
      return Future.value(existing);
    }
    final pending = _opening;
    if (pending != null) {
      return pending;
    }
    final future = _open(path);
    _opening = future;
    return future;
  }

  static Future<AppDatabase> _open(String? path) async {
    try {
      final db = await openDatabase(
        path ?? p.join(await getDatabasesPath(), 'pengingat_tugas.db'),
        version: 2,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await _createSchema(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            final rows = await db.query('tugas', columns: ['id', 'batas_waktu']);
            for (final row in rows) {
              final value = row['batas_waktu'] as String;
              if (!value.contains(':')) {
                await db.update(
                  'tugas',
                  {'batas_waktu': '$value 08:00'},
                  where: 'id = ?',
                  whereArgs: [row['id']],
                );
              }
            }
          }
        },
      );
      final app = AppDatabase._(db);
      _instance = app;
      return app;
    } finally {
      _opening = null;
    }
  }

  static Future<void> resetForTest() async {
    final instance = _instance;
    _instance = null;
    _opening = null;
    if (instance != null) {
      await instance._db.close();
    }
  }

  Future<void> close() => resetForTest();

  Future<bool> foreignKeysEnabled() async {
    final rows = await _db.rawQuery('PRAGMA foreign_keys');
    return rows.single['foreign_keys'] == 1;
  }

  static Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE mata_kuliah (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        dosen TEXT NOT NULL DEFAULT '',
        hari_kuliah TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.execute('''
      CREATE UNIQUE INDEX idx_mata_kuliah_nama
      ON mata_kuliah(nama COLLATE NOCASE)
    ''');
    await db.execute('''
      CREATE TABLE tugas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        mata_kuliah_id INTEGER NOT NULL,
        judul TEXT NOT NULL,
        deskripsi TEXT NOT NULL DEFAULT '',
        batas_waktu TEXT NOT NULL,
        prioritas TEXT NOT NULL,
        selesai INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (mata_kuliah_id) REFERENCES mata_kuliah(id)
          ON DELETE RESTRICT,
        CHECK (prioritas IN ('Rendah', 'Sedang', 'Tinggi')),
        CHECK (selesai IN (0, 1))
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_tugas_mata_kuliah ON tugas(mata_kuliah_id)',
    );
  }

  Future<int> insertMataKuliah(MataKuliah course) async {
    final nama = course.nama.trim();
    if (nama.isEmpty) {
      throw ArgumentError('Nama mata kuliah wajib diisi.');
    }
    try {
      return await _db.insert('mata_kuliah', {
        'nama': nama,
        'dosen': course.dosen.trim(),
        'hari_kuliah': course.hariKuliah.trim(),
      });
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        throw const DuplicateCourseNameException();
      }
      rethrow;
    }
  }

  Future<List<MataKuliah>> getAllMataKuliah() async {
    final rows = await _db.query(
      'mata_kuliah',
      orderBy: 'nama COLLATE NOCASE ASC',
    );
    return rows.map(MataKuliah.fromMap).toList();
  }

  Future<void> updateMataKuliah(MataKuliah course) async {
    final id = course.id;
    if (id == null) {
      throw ArgumentError('Mata kuliah belum tersimpan.');
    }
    final nama = course.nama.trim();
    if (nama.isEmpty) {
      throw ArgumentError('Nama mata kuliah wajib diisi.');
    }
    try {
      final count = await _db.update(
        'mata_kuliah',
        {
          'nama': nama,
          'dosen': course.dosen.trim(),
          'hari_kuliah': course.hariKuliah.trim(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      if (count == 0) {
        throw StateError('Mata kuliah tidak ditemukan.');
      }
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        throw const DuplicateCourseNameException();
      }
      rethrow;
    }
  }

  Future<void> deleteMataKuliah(int id) async {
    final count = Sqflite.firstIntValue(
      await _db.rawQuery(
        'SELECT COUNT(*) FROM tugas WHERE mata_kuliah_id = ?',
        [id],
      ),
    );
    if (count != null && count > 0) {
      throw const CourseHasTasksException();
    }
    await _db.delete('mata_kuliah', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> insertTugas(Tugas tugas) async {
    _requireJudul(tugas.judul);
    try {
      return await _db.insert('tugas', tugas.toRow());
    } on DatabaseException catch (error) {
      if (_isForeignKeyError(error)) {
        throw const MissingCourseException();
      }
      rethrow;
    }
  }

  Future<List<Tugas>> getAllTugas() async {
    final rows = await _db.rawQuery('''
      $_selectTugas
      ORDER BY tugas.batas_waktu ASC, tugas.id ASC
    ''');
    return rows.map(Tugas.fromMap).toList();
  }

  Future<List<Tugas>> getTugasByMataKuliah(int mataKuliahId) async {
    final rows = await _db.rawQuery(
      '''
      $_selectTugas
      WHERE tugas.mata_kuliah_id = ?
      ORDER BY tugas.batas_waktu ASC, tugas.id ASC
      ''',
      [mataKuliahId],
    );
    return rows.map(Tugas.fromMap).toList();
  }

  Future<void> updateTugas(Tugas tugas) async {
    final id = tugas.id;
    if (id == null) {
      throw ArgumentError('Tugas belum tersimpan.');
    }
    _requireJudul(tugas.judul);
    try {
      final count = await _db.update(
        'tugas',
        tugas.toRow(),
        where: 'id = ?',
        whereArgs: [id],
      );
      if (count == 0) {
        throw StateError('Tugas tidak ditemukan.');
      }
    } on DatabaseException catch (error) {
      if (_isForeignKeyError(error)) {
        throw const MissingCourseException();
      }
      rethrow;
    }
  }

  Future<void> deleteTugas(int id) async {
    await _db.delete('tugas', where: 'id = ?', whereArgs: [id]);
  }

  static const _selectTugas = '''
    SELECT tugas.id, tugas.mata_kuliah_id, tugas.judul, tugas.deskripsi,
           tugas.batas_waktu, tugas.prioritas, tugas.selesai,
           mata_kuliah.nama AS nama_mata_kuliah
    FROM tugas
    JOIN mata_kuliah ON mata_kuliah.id = tugas.mata_kuliah_id
  ''';

  static void _requireJudul(String judul) {
    if (judul.trim().isEmpty) {
      throw ArgumentError('Judul wajib diisi.');
    }
  }

  Future<void> seedDemoIfEmpty() async {
    if ((await getAllMataKuliah()).isNotEmpty) {
      return;
    }
    final today = dateOnly(DateTime.now());
    final basis = await insertMataKuliah(
      const MataKuliah(nama: 'Basis Data', dosen: 'Bu Rina', hariKuliah: 'Senin'),
    );
    final desain = await insertMataKuliah(
      const MataKuliah(
        nama: 'Desain Aplikasi',
        dosen: 'Pak Andi',
        hariKuliah: 'Rabu',
      ),
    );
    Future<void> add({
      required int courseId,
      required String judul,
      required DateTime when,
      required Prioritas prioritas,
      bool selesai = false,
    }) {
      return insertTugas(
        Tugas(
          mataKuliahId: courseId,
          judul: judul,
          deskripsi: 'Siapkan materi dan catatan untuk kelas.',
          batasWaktu: when,
          prioritas: prioritas,
          selesai: selesai,
        ),
      );
    }

    await add(
      courseId: basis,
      judul: 'Diagram relasi',
      when: DateTime(today.year, today.month, today.day, 8),
      prioritas: Prioritas.tinggi,
    );
    await add(
      courseId: basis,
      judul: 'Ringkasan Bab 2',
      when: DateTime(today.year, today.month, today.day, 10, 30),
      prioritas: Prioritas.sedang,
      selesai: true,
    );
    await add(
      courseId: desain,
      judul: 'Prototipe navigasi',
      when: DateTime(today.year, today.month, today.day, 14),
      prioritas: Prioritas.sedang,
    );
    final later = today.add(const Duration(days: 2));
    await add(
      courseId: desain,
      judul: 'Observasi pengguna',
      when: DateTime(later.year, later.month, later.day, 9),
      prioritas: Prioritas.rendah,
    );
  }

  static bool _isForeignKeyError(DatabaseException error) {
    final message = error.toString();
    return message.contains('FOREIGN KEY') || message.contains('787');
  }
}
