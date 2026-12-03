import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/mata_kuliah.dart';

String? validateCourseName(String? value) {
  if (value == null || value.trim().isEmpty) return 'Nama wajib diisi.';
  return null;
}

int _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return 0;
}

String? courseDeleteBlockReason(int taskCount) {
  if (taskCount <= 0) return null;
  final tugas = taskCount == 1 ? '1 tugas' : '$taskCount tugas';
  return 'Mata kuliah ini masih punya $tugas, jadi tidak bisa dihapus. Hapus tugasnya dulu.';
}

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  Database? _db;

  Future<Database> get database async {
    final existing = _db;
    if (existing != null) return existing;
    final dir = await getDatabasesPath();
    final opened = await openDatabase(
      p.join(dir, 'pengingat_tugas.db'),
      version: 1,
      onConfigure: (db) async {
        // SQLite leaves foreign keys off until this pragma runs on the connection.
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE mata_kuliah (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            nama TEXT NOT NULL COLLATE NOCASE UNIQUE,
            dosen TEXT NOT NULL DEFAULT '',
            hari_kuliah TEXT NOT NULL DEFAULT ''
          )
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
          )
        ''');
      },
    );
    _db = opened;
    return opened;
  }

  Future<List<MataKuliah>> listCourses() async {
    final db = await database;
    final rows = await db.query('mata_kuliah', orderBy: 'nama COLLATE NOCASE');
    return rows.map(MataKuliah.fromMap).toList();
  }

  Future<MataKuliah?> courseById(int id) async {
    final db = await database;
    final rows = await db.query(
      'mata_kuliah',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return MataKuliah.fromMap(rows.first);
  }

  Future<bool> nameTaken(String nama, {int? exceptId}) async {
    final db = await database;
    final rows = await db.query(
      'mata_kuliah',
      columns: ['id'],
      where: exceptId == null
          ? 'nama = ? COLLATE NOCASE'
          : 'nama = ? COLLATE NOCASE AND id != ?',
      whereArgs: exceptId == null ? [nama.trim()] : [nama.trim(), exceptId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<void> saveCourse(MataKuliah course) async {
    final db = await database;
    final data = course.toMap();
    if (course.id == null) {
      await db.insert('mata_kuliah', data);
      return;
    }
    await db.update(
      'mata_kuliah',
      data,
      where: 'id = ?',
      whereArgs: [course.id],
    );
  }

  Future<int> taskCount(int courseId) async {
    final db = await database;
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM tugas WHERE mata_kuliah_id = ?', [
        courseId,
      ]),
    );
    return count ?? 0;
  }

  Future<List<({String title, String course})>> searchTaskTitles(
    String query,
  ) async {
    final term = query.trim();
    if (term.isEmpty) return [];
    final db = await database;
    final rows = await db.rawQuery(
      '''
      SELECT t.judul, m.nama
      FROM tugas AS t
      JOIN mata_kuliah AS m ON m.id = t.mata_kuliah_id
      WHERE instr(lower(t.judul), lower(?)) > 0
      ORDER BY t.judul COLLATE NOCASE, m.nama COLLATE NOCASE, t.id
    ''',
      [term],
    );
    return [
      for (final row in rows)
        (title: row['judul'] as String, course: row['nama'] as String),
    ];
  }

  Future<({int total, int selesai})> taskProgress(int courseId) async {
    final db = await database;
    final rows = await db.rawQuery(
      '''
      SELECT COUNT(*) AS total,
             COALESCE(SUM(CASE WHEN selesai = 1 THEN 1 ELSE 0 END), 0) AS selesai
      FROM tugas
      WHERE mata_kuliah_id = ?
      ''',
      [courseId],
    );
    final row = rows.first;
    return (total: _asInt(row['total']), selesai: _asInt(row['selesai']));
  }

  /// Returns a reason when the course still has tasks. Otherwise deletes it.
  Future<String?> deleteCourse(int id) async {
    final reason = courseDeleteBlockReason(await taskCount(id));
    if (reason != null) return reason;
    final db = await database;
    try {
      await db.delete('mata_kuliah', where: 'id = ?', whereArgs: [id]);
    } on DatabaseException {
      return courseDeleteBlockReason(await taskCount(id)) ??
          'Mata kuliah ini tidak bisa dihapus.';
    }
    return null;
  }
}
