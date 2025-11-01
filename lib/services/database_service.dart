import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseService {
  DatabaseService._();
  static final DatabaseService _instance = DatabaseService._();
  static DatabaseService get instance => _instance;

  static Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDatabase();
    await _enableForeignKeySupport(_db!);
    return _db!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'auto_announcements.db');
    return await openDatabase(path, version: 1, onCreate: _onCreate);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE tbl_announcement (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        audioPath TEXT,
        startTime INTEGER,
        endTime INTEGER,
        repeatDays TEXT
      )
    ''');
  }

  Future<void> _enableForeignKeySupport(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<int> insert(String tableName, Map<String, dynamic> values) async {
    final db = await database;
    return await db.insert(
      tableName,
      values,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> queryTable(String tableName,
      {String? where, List<dynamic>? whereArgs}) async {
    final db = await database;
    return await db.query(tableName, where: where, whereArgs: whereArgs);
  }

  Future<int> delete(String tableName,
      {String? where, List<dynamic>? whereArgs}) async {
    final db = await database;
    return await db.delete(tableName, where: where, whereArgs: whereArgs);
  }

  Future<int> deleteFromTable(String tableName,
      {String? where, List<dynamic>? whereArgs}) async {
    return await delete(tableName, where: where, whereArgs: whereArgs);
  }
}
