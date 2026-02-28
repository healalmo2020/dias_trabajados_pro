import 'package:dartz/dartz.dart';
import 'package:sqflite/sqflite.dart';
import '../../../database/local_database.dart';
import '../../work_days/domain/work_day_model.dart';

abstract class WorkDaysRepository {
  Future<Either<Exception, List<WorkDayModel>>> getWorkDays();
  Future<Either<Exception, Unit>> addWorkDay(WorkDayModel workDay);
  Future<Either<Exception, Unit>> updateWorkDay(WorkDayModel workDay);
  Future<Either<Exception, Unit>> deleteWorkDay(String id);
}

class WorkDaysRepositoryImpl implements WorkDaysRepository {
  final LocalDatabase _db = LocalDatabase();

  @override
  Future<Either<Exception, List<WorkDayModel>>> getWorkDays() async {
    try {
      final db = await _db.database;
      final rows = await db.query('work_days', orderBy: 'date DESC');
      final list = rows.map((r) => WorkDayModel.fromMap(r)).toList();
      return Right(list);
    } catch (e) {
      return Left(Exception('Failed to fetch work days'));
    }
  }

  @override
  Future<Either<Exception, Unit>> addWorkDay(WorkDayModel workDay) async {
    try {
      final db = await _db.database;
      await db.insert('work_days', workDay.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      if (workDay.contactId != null) {
        await db.update('contacts', {'lastModality': workDay.type}, where: 'id = ?', whereArgs: [workDay.contactId]);
      }
      return Right(unit);
    } catch (e) {
      return Left(Exception('Failed to add work day'));
    }
  }

  @override
  Future<Either<Exception, Unit>> updateWorkDay(WorkDayModel workDay) async {
    try {
      final db = await _db.database;
      await db.update('work_days', workDay.toMap(), where: 'id = ?', whereArgs: [workDay.id]);
      return Right(unit);
    } catch (e) {
      return Left(Exception('Failed to update work day'));
    }
  }

  @override
  Future<Either<Exception, Unit>> deleteWorkDay(String id) async {
    try {
      final db = await _db.database;
      await db.delete('work_days', where: 'id = ?', whereArgs: [id]);
      return Right(unit);
    } catch (e) {
      return Left(Exception('Failed to delete work day'));
    }
  }

  Future<Either<Exception, Unit>> deleteWorkDaysForContact(String contactId) async {
    try {
      final db = await _db.database;
      await db.delete('work_days', where: 'contactId = ?', whereArgs: [contactId]);
      return Right(unit);
    } catch (e) {
      return Left(Exception('Failed to delete work days for contact'));
    }
  }

  Future<double> totalEarned({String? contactId, DateTime? from, DateTime? to}) async {
    final db = await _db.database;
    final where = <String>[];
    final args = <dynamic>[];
    if (contactId != null) {
      where.add('contactId = ?');
      args.add(contactId);
    }
    if (from != null) {
      where.add('date >= ?');
      args.add(from.toIso8601String());
    }
    if (to != null) {
      where.add('date <= ?');
      args.add(to.toIso8601String());
    }
    final whereClause = where.isNotEmpty ? ' WHERE ${where.join(' AND ')}' : '';
    final rows = await db.rawQuery('SELECT SUM(amount) as total FROM work_days' + whereClause, args);
    final t = rows.first['total'] as num?;
    return t?.toDouble() ?? 0.0;
  }

  Future<bool> existsWorkDayOnDate(DateTime date, {String? excludeId}) async {
    final db = await _db.database;
    // Compare only the date part (YYYY-MM-DD) to avoid time portion mismatches
    final day = date.toIso8601String().split('T').first;
    final args = <dynamic>[day];
    var sql = 'SELECT 1 FROM work_days WHERE substr(date,1,10) = ?';
    if (excludeId != null) {
      sql += ' AND id != ?';
      args.add(excludeId);
    }
    final rows = await db.rawQuery(sql, args);
    return rows.isNotEmpty;
  }

  Future<Either<Exception, WorkDayModel?>> getLatestWorkDay() async {
    try {
      final db = await _db.database;
      final rows = await db.query('work_days', orderBy: 'rowid DESC', limit: 1);
      if (rows.isEmpty) return Right(null);
      return Right(WorkDayModel.fromMap(rows.first));
    } catch (e) {
      return Left(Exception('Failed to fetch latest work day'));
    }
  }
}
