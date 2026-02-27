import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

class LocalDatabase {
  static final LocalDatabase _instance = LocalDatabase._internal();
  factory LocalDatabase() => _instance;
  LocalDatabase._internal();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB('dias_trabajados.db');
    return _db!;
  }

  Future<Database> _initDB(String filename) async {
    final docs = await getApplicationDocumentsDirectory();
    final path = join(docs.path, filename);
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE contacts(
            id TEXT PRIMARY KEY,
            displayName TEXT,
            phone TEXT,
            lastModality TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE work_days(
            id TEXT PRIMARY KEY,
            contactId TEXT,
            date TEXT,
            type TEXT,
            amount REAL,
            isHalfDay INTEGER,
            notes TEXT
          )
        ''');
      },
    );
  }

  Future<void> close() async {
    final db = _db;
    if (db != null) await db.close();
    _db = null;
  }

  Future<int> getContactsCount() async {
    final db = await database;
    final count = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM contacts'));
    return count ?? 0;
  }

  Future<int> getWorkDaysCount() async {
    final db = await database;
    final count = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM work_days'));
    return count ?? 0;
  }

  Future<void> insertContact(Map<String, Object?> contact) async {
    final db = await database;
    await db.insert('contacts', contact,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<bool> contactExists(String id) async {
    final db = await database;
    final res = await db
        .query('contacts', where: 'id = ?', whereArgs: [id], limit: 1);
    return res.isNotEmpty;
  }
}
