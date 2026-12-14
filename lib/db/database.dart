import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Single access point to the local SQLite database.
/// The complete schema for ALL modules is created in version 1 so later
/// stages only add screens, not migrations.
class AppDb {
  AppDb._();
  static final AppDb instance = AppDb._();

  static const String dbName = 'al_ihsan_madrasa.db';
  static const int dbVersion = 1;

  Database? _db;

  Future<String> get dbPath async => p.join(await getDatabasesPath(), dbName);

  Future<Database> get db async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = await dbPath;
    return openDatabase(
      path,
      version: dbVersion,
      onConfigure: (d) async {
        await d.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database d, int version) async {
    final batch = d.batch();
    for (final sql in _schema) {
      batch.execute(sql);
    }
    await batch.commit(noResult: true);
  }

  static const List<String> _schema = [
    // ---- Settings (key/value) ----
    '''CREATE TABLE settings (
      key TEXT PRIMARY KEY,
      value TEXT
    )''',

    // ---- Ustaz (teachers) ----
    '''CREATE TABLE teachers (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      full_name TEXT NOT NULL,
      phone TEXT,
      address TEXT,
      qualification TEXT,
      hire_date TEXT,
      notes TEXT,
      active INTEGER NOT NULL DEFAULT 1,
      created_at TEXT DEFAULT CURRENT_TIMESTAMP
    )''',

    // ---- Classes ----
    // level: qaida | nazra | tajweed | hifz | general
    '''CREATE TABLE classes (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      level TEXT NOT NULL DEFAULT 'general',
      teacher_id INTEGER,
      schedule TEXT,
      notes TEXT,
      active INTEGER NOT NULL DEFAULT 1,
      created_at TEXT DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY (teacher_id) REFERENCES teachers(id) ON DELETE SET NULL
    )''',

    // ---- Students ----
    // Dates are stored as Gregorian ISO text (YYYY-MM-DD).
    '''CREATE TABLE students (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      student_no TEXT,
      full_name TEXT NOT NULL,
      gender TEXT,
      birth_date TEXT,
      phone TEXT,
      guardian_name TEXT,
      guardian_phone TEXT,
      address TEXT,
      class_id INTEGER,
      registration_date TEXT,
      notes TEXT,
      active INTEGER NOT NULL DEFAULT 1,
      created_at TEXT DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY (class_id) REFERENCES classes(id) ON DELETE SET NULL
    )''',
    'CREATE INDEX idx_students_class ON students(class_id)',
    'CREATE INDEX idx_students_name ON students(full_name)',

    // ---- Class-specific assessment criteria ----
    // kind: nazra | tajweed | general. Each class defines its own criteria.
    '''CREATE TABLE criteria (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      class_id INTEGER NOT NULL,
      kind TEXT NOT NULL,
      name TEXT NOT NULL,
      name_ar TEXT,
      max_score REAL NOT NULL DEFAULT 10,
      sort_order INTEGER NOT NULL DEFAULT 0,
      active INTEGER NOT NULL DEFAULT 1,
      FOREIGN KEY (class_id) REFERENCES classes(id) ON DELETE CASCADE
    )''',
    'CREATE INDEX idx_criteria_class ON criteria(class_id, kind)',

    // ---- Assessments (Nazra / Tajweed) ----
    '''CREATE TABLE assessments (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      student_id INTEGER NOT NULL,
      class_id INTEGER,
      teacher_id INTEGER,
      kind TEXT NOT NULL,
      assessment_date TEXT NOT NULL,
      surah TEXT,
      from_ayah INTEGER,
      to_ayah INTEGER,
      total_score REAL,
      max_total REAL,
      notes TEXT,
      created_at TEXT DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE,
      FOREIGN KEY (class_id) REFERENCES classes(id) ON DELETE SET NULL,
      FOREIGN KEY (teacher_id) REFERENCES teachers(id) ON DELETE SET NULL
    )''',
    'CREATE INDEX idx_assess_student ON assessments(student_id, assessment_date)',

    '''CREATE TABLE assessment_scores (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      assessment_id INTEGER NOT NULL,
      criterion_id INTEGER,
      criterion_name TEXT NOT NULL,
      score REAL NOT NULL DEFAULT 0,
      max_score REAL NOT NULL DEFAULT 10,
      comment TEXT,
      FOREIGN KEY (assessment_id) REFERENCES assessments(id) ON DELETE CASCADE,
      FOREIGN KEY (criterion_id) REFERENCES criteria(id) ON DELETE SET NULL
    )''',

    // ---- Daily attendance ----
    // status: present | absent | late | excused
    '''CREATE TABLE attendance (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      student_id INTEGER NOT NULL,
      class_id INTEGER,
      date TEXT NOT NULL,
      status TEXT NOT NULL,
      note TEXT,
      UNIQUE (student_id, date),
      FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE,
      FOREIGN KEY (class_id) REFERENCES classes(id) ON DELETE SET NULL
    )''',
    'CREATE INDEX idx_attendance_date ON attendance(date, class_id)',

    // ---- Quran lessons / progress ----
    // type: new | revision | hifz | nazra
    '''CREATE TABLE quran_progress (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      student_id INTEGER NOT NULL,
      teacher_id INTEGER,
      date TEXT NOT NULL,
      type TEXT NOT NULL DEFAULT 'new',
      surah TEXT,
      from_ayah INTEGER,
      to_ayah INTEGER,
      pages REAL,
      status TEXT,
      notes TEXT,
      created_at TEXT DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE,
      FOREIGN KEY (teacher_id) REFERENCES teachers(id) ON DELETE SET NULL
    )''',
    'CREATE INDEX idx_quran_student ON quran_progress(student_id, date)',

    // ---- Homework ----
    '''CREATE TABLE homework (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      class_id INTEGER NOT NULL,
      teacher_id INTEGER,
      title TEXT NOT NULL,
      description TEXT,
      assigned_date TEXT NOT NULL,
      due_date TEXT,
      created_at TEXT DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY (class_id) REFERENCES classes(id) ON DELETE CASCADE,
      FOREIGN KEY (teacher_id) REFERENCES teachers(id) ON DELETE SET NULL
    )''',

    // status: pending | done | late | not_done
    '''CREATE TABLE homework_submissions (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      homework_id INTEGER NOT NULL,
      student_id INTEGER NOT NULL,
      status TEXT NOT NULL DEFAULT 'pending',
      score REAL,
      note TEXT,
      submitted_date TEXT,
      UNIQUE (homework_id, student_id),
      FOREIGN KEY (homework_id) REFERENCES homework(id) ON DELETE CASCADE,
      FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE
    )''',
  ];

  // ---------------------------------------------------------------- helpers
  Future<List<Map<String, Object?>>> query(
    String table, {
    String? where,
    List<Object?>? args,
    String? orderBy,
  }) async {
    final d = await db;
    return d.query(table, where: where, whereArgs: args, orderBy: orderBy);
  }

  Future<List<Map<String, Object?>>> raw(String sql,
      [List<Object?>? args]) async {
    final d = await db;
    return d.rawQuery(sql, args);
  }

  Future<int> count(String sql, [List<Object?>? args]) async {
    final r = await raw(sql, args);
    return Sqflite.firstIntValue(r) ?? 0;
  }

  Future<int> insert(String table, Map<String, Object?> values) async {
    final d = await db;
    return d.insert(table, values);
  }

  Future<int> update(String table, Map<String, Object?> values, int id) async {
    final d = await db;
    return d.update(table, values, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteRow(String table, int id) async {
    final d = await db;
    return d.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  // --------------------------------------------------------------- settings
  Future<String?> getSetting(String key) async {
    final r = await query('settings', where: 'key = ?', args: [key]);
    if (r.isEmpty) return null;
    return r.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    final d = await db;
    await d.insert('settings', {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ---------------------------------------------------------- backup/restore
  /// Copies the database file to [destPath]. The DB is closed during the copy
  /// so the file is complete and consistent, then re-opened.
  Future<void> backupTo(String destPath) async {
    final src = await dbPath;
    await _closeDb();
    try {
      await Directory(p.dirname(destPath)).create(recursive: true);
      await File(src).copy(destPath);
    } finally {
      await db; // re-open
    }
  }

  /// Checks that [path] is a real backup of this app (has the expected tables).
  Future<bool> isValidBackup(String path) async {
    Database? test;
    try {
      test = await openDatabase(path, readOnly: true);
      final r = await test.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='table' AND name IN "
          "('students','teachers','classes','attendance','settings')");
      final ver = await test.getVersion();
      return r.length == 5 && ver >= 1 && ver <= dbVersion;
    } catch (_) {
      return false;
    } finally {
      await test?.close();
    }
  }

  /// Replaces the current database with the backup at [path].
  /// A safety copy of the current data is kept first.
  /// Returns false (and changes nothing) if the file is not a valid backup.
  Future<bool> restoreFrom(String path) async {
    if (!await isValidBackup(path)) return false;
    final target = await dbPath;
    final safety = p.join(p.dirname(target), 'before_restore.db');
    await _closeDb();
    try {
      if (await File(target).exists()) {
        await File(target).copy(safety);
      }
      // Remove stale journal files that could corrupt the restored data.
      for (final suffix in ['-wal', '-shm', '-journal']) {
        final f = File('$target$suffix');
        if (await f.exists()) await f.delete();
      }
      await File(path).copy(target);
      return true;
    } catch (_) {
      // Try to put the original back.
      try {
        if (await File(safety).exists()) await File(safety).copy(target);
      } catch (_) {}
      return false;
    } finally {
      await db; // re-open
    }
  }

  Future<void> _closeDb() async {
    final d = _db;
    _db = null;
    if (d != null) await d.close();
  }
}
