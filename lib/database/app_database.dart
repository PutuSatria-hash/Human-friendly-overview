import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/mata_kuliah.dart';
import '../models/tugas.dart';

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
  final _changes = ValueNotifier<int>(0);
  ValueListenable<int> get changes => _changes;

  void _notifyChanged() => _changes.value++;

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
      _notifyChanged();
      return;
    }
    await db.update(
      'mata_kuliah',
      data,
      where: 'id = ?',
      whereArgs: [course.id],
    );
    _notifyChanged();
  }

  Future<List<Tugas>> listTasks({int? courseId}) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT t.*, m.nama AS nama_mata_kuliah
      FROM tugas AS t
      JOIN mata_kuliah AS m ON t.mata_kuliah_id = m.id
      ${courseId == null ? '' : 'WHERE t.mata_kuliah_id = ?'}
      ORDER BY t.batas_waktu, t.id
    ''', courseId == null ? null : [courseId]);
    return rows.map(Tugas.fromMap).toList(growable: false);
  }

  Future<void> saveTask(Tugas task) async {
    final db = await database;
    final data = task.toMap();
    if (task.id == null) {
      await db.insert('tugas', data);
    } else {
      // Completion is updated separately by the task list checkbox.
      data.remove('selesai');
      final count = await db.update(
        'tugas',
        data,
        where: 'id = ?',
        whereArgs: [task.id],
      );
      _verifyTaskUpdated(count);
    }
    _notifyChanged();
  }

  Future<void> setTaskCompleted(int id, bool completed) async {
    final db = await database;
    final count = await db.update(
      'tugas',
      {'selesai': completed ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
    _verifyTaskUpdated(count);
    _notifyChanged();
  }

  void _verifyTaskUpdated(int count) {
    if (count == 0) throw StateError('Tugas tidak ditemukan.');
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
    _notifyChanged();
    return null;
  }
}
