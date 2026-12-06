import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    _database ??= await _initDB('smart_reports.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE classes(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        gender TEXT DEFAULT 'mixed'
      )''');
    await db.execute('''
      CREATE TABLE students(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        classId INTEGER NOT NULL,
        parentPhone TEXT DEFAULT '',
        gender TEXT DEFAULT 'male',
        FOREIGN KEY(classId) REFERENCES classes(id) ON DELETE CASCADE
      )''');
    await db.execute('''
      CREATE TABLE teachers(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT DEFAULT 'male'
      )''');
    await db.execute('''
      CREATE TABLE attendance(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        studentId INTEGER NOT NULL,
        date TEXT NOT NULL,
        period TEXT NOT NULL,
        status TEXT NOT NULL,
        note TEXT,
        FOREIGN KEY(studentId) REFERENCES students(id) ON DELETE CASCADE
      )''');
  }

  // ---------- الفصول ----------
  Future<List<ClassRoom>> getClasses() async {
    final db = await database;
    final rows = await db.query('classes', orderBy: 'name');
    return rows.map(ClassRoom.fromMap).toList();
  }

  Future<int> insertClass(ClassRoom c) async =>
      (await database).insert('classes', c.toMap()..remove('id'));

  Future<int> updateClass(ClassRoom c) async =>
      (await database).update('classes', c.toMap(),
          where: 'id = ?', whereArgs: [c.id]);

  Future<int> deleteClass(int id) async {
    final db = await database;
    await db.delete('students', where: 'classId = ?', whereArgs: [id]);
    return db.delete('classes', where: 'id = ?', whereArgs: [id]);
  }

  // ---------- الطلاب ----------
  Future<List<Student>> getStudents({int? classId, String? gender}) async {
    final db = await database;
    String? where;
    List<dynamic>? whereArgs;
    if (classId != null && gender != null) {
      where = 'classId = ? AND gender = ?';
      whereArgs = [classId, gender];
    } else if (classId != null) {
      where = 'classId = ?';
      whereArgs = [classId];
    } else if (gender != null) {
      where = 'gender = ?';
      whereArgs = [gender];
    }
    final rows = await db.query('students', where: where, whereArgs: whereArgs,
        orderBy: 'name');
    return rows.map(Student.fromMap).toList();
  }

  Future<int> insertStudent(Student s) async =>
      (await database).insert('students', s.toMap()..remove('id'));

  Future<int> updateStudent(Student s) async =>
      (await database).update('students', s.toMap(),
          where: 'id = ?', whereArgs: [s.id]);

  Future<int> deleteStudent(int id) async {
    final db = await database;
    await db.delete('attendance', where: 'studentId = ?', whereArgs: [id]);
    return db.delete('students', where: 'id = ?', whereArgs: [id]);
  }

  // ---------- المعلمون ----------
  Future<List<Teacher>> getTeachers() async {
    final rows = await (await database).query('teachers', orderBy: 'name');
    return rows.map(Teacher.fromMap).toList();
  }

  Future<int> insertTeacher(Teacher t) async =>
      (await database).insert('teachers', t.toMap()..remove('id'));

  Future<int> updateTeacher(Teacher t) async =>
      (await database).update('teachers', t.toMap(),
          where: 'id = ?', whereArgs: [t.id]);

  Future<int> deleteTeacher(int id) async =>
      (await database).delete('teachers', where: 'id = ?', whereArgs: [id]);

  // ---------- الحضور ----------
  Future<List<AttendanceRecord>> getAttendance({
    int? studentId,
    String? date,
    int? classId,
  }) async {
    final db = await database;
    String where = '1=1';
    final args = <dynamic>[];
    if (studentId != null) {
      where += ' AND a.studentId = ?';
      args.add(studentId);
    }
    if (date != null) {
      where += ' AND a.date = ?';
      args.add(date);
    }
    if (classId != null) {
      where += ' AND s.classId = ?';
      args.add(classId);
    }
    final rows = await db.rawQuery('''
      SELECT a.* FROM attendance a
      JOIN students s ON s.id = a.studentId
      WHERE $where ORDER BY a.date DESC, a.id DESC
    ''', args);
    return rows.map(AttendanceRecord.fromMap).toList();
  }

  Future<void> upsertAttendance(AttendanceRecord r) async {
    final db = await database;
    final existing = await db.query('attendance',
        where: 'studentId = ? AND date = ? AND period = ?',
        whereArgs: [r.studentId, r.date, r.period]);
    if (existing.isNotEmpty) {
      await db.update('attendance', r.toMap()..remove('id'),
          where: 'id = ?', whereArgs: [existing.first['id']]);
    } else {
      await db.insert('attendance', r.toMap()..remove('id'));
    }
  }

  Future<int> deleteAttendance(int id) async =>
      (await database).delete('attendance', where: 'id = ?', whereArgs: [id]);

  // ---------- الإحصائيات ----------
  Future<Map<String, int>> statsForClass(int classId, {String? from, String? to}) async {
    final db = await database;
    String dateFilter = '';
    final args = <dynamic>[classId];
    if (from != null && to != null) {
      dateFilter = "AND a.date BETWEEN ? AND ?";
      args.addAll([from, to]);
    }
    final rows = await db.rawQuery('''
      SELECT a.status, COUNT(*) c FROM attendance a
      JOIN students s ON s.id = a.studentId
      WHERE s.classId = ? $dateFilter
      GROUP BY a.status
    ''', args);
    final map = {'present': 0, 'absent': 0, 'late': 0};
    for (final r in rows) {
      map[r['status'] as String] = r['c'] as int;
    }
    return map;
  }

  Future<double> absenceRate(int studentId) async {
    final db = await database;
    final total = Sqflite.firstIntValue(await db.rawQuery(
            'SELECT COUNT(*) FROM attendance WHERE studentId = ?', [studentId])) ??
        0;
    if (total == 0) return 0;
    final abs = Sqflite.firstIntValue(await db.rawQuery(
            "SELECT COUNT(*) FROM attendance WHERE studentId = ? AND status = 'absent'",
            [studentId])) ??
        0;
    return (abs / total) * 100;
  }

  // ---------- الإعدادات ----------
  Future<SchoolSettings> getSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString('settings');
    if (json == null) return SchoolSettings();
    return SchoolSettings.fromMap(jsonDecode(json));
  }

  Future<void> saveSettings(SchoolSettings s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('settings', jsonEncode(s.toMap()));
  }

  Future<List<String>> getPeriods() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList('periods') ??
        ['الحصة الأولى', 'الحصة الثانية', 'الحصة الثالثة', 'الحصة الرابعة',
         'الحصة الخامسة', 'الحصة السادسة', 'الحصة السابعة'];
  }

  Future<void> savePeriods(List<String> periods) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('periods', periods);
  }

  // ---------- نسخة احتياطية ----------
  Future<String> exportBackup() async {
    final db = await database;
    final data = {
      'classes': await db.query('classes'),
      'students': await db.query('students'),
      'teachers': await db.query('teachers'),
      'attendance': await db.query('attendance'),
      'settings': (await getSettings()).toMap(),
      'periods': await getPeriods(),
    };
    return jsonEncode(data);
  }

  Future<void> importBackup(String json) async {
    final data = jsonDecode(json) as Map<String, dynamic>;
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('attendance');
      await txn.delete('students');
      await txn.delete('teachers');
      await txn.delete('classes');
      for (final m in (data['classes'] as List)) {
        await txn.insert('classes', Map<String, dynamic>.from(m));
      }
      for (final m in (data['students'] as List)) {
        await txn.insert('students', Map<String, dynamic>.from(m));
      }
      for (final m in (data['teachers'] as List)) {
        await txn.insert('teachers', Map<String, dynamic>.from(m));
      }
      for (final m in (data['attendance'] as List)) {
        await txn.insert('attendance', Map<String, dynamic>.from(m));
      }
    });
    await saveSettings(SchoolSettings.fromMap(data['settings']));
    await savePeriods(List<String>.from(data['periods'] ?? []));
  }
}
