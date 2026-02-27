import 'package:dartz/dartz.dart';
import 'package:contacts_service/contacts_service.dart' as cs;
import 'package:uuid/uuid.dart';
import 'package:sqflite/sqflite.dart';
import '../domain/contact_model.dart';
import '../../../database/local_database.dart';

class ContactsRepositoryImpl {
  final LocalDatabase _db = LocalDatabase();
  final _uuid = const Uuid();

  Future<Either<Exception, List<ContactModel>>> getContacts() async {
    try {
      final db = await _db.database;
      final rows = await db.query('contacts', orderBy: 'displayName ASC');
      final contacts = rows.map((r) => ContactModel.fromMap(r)).toList();
      return Right(contacts);
    } catch (e) {
      return Left(Exception('Failed to fetch contacts'));
    }
  }

  Future<Either<Exception, Unit>> addContact(ContactModel contact) async {
    try {
      final db = await _db.database;
      await db.insert('contacts', contact.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      return Right(unit);
    } catch (e) {
      return Left(Exception('Failed to add contact'));
    }
  }

  Future<Either<Exception, Unit>> updateContact(ContactModel contact) async {
    return await addContact(contact);
  }

  Future<Either<Exception, Unit>> deleteContact(String id) async {
    try {
      final db = await _db.database;
      await db.delete('contacts', where: 'id = ?', whereArgs: [id]);
      return Right(unit);
    } catch (e) {
      return Left(Exception('Failed to delete contact'));
    }
  }

  Future<void> syncDeviceContacts() async {
    final deviceContacts = await cs.ContactsService.getContacts(withThumbnails: false);
    final db = await _db.database;
    for (final dc in deviceContacts) {
      final id = dc.identifier ?? _uuid.v4();
      final phone = dc.phones?.isNotEmpty == true ? dc.phones!.first.value : null;
      final model = ContactModel(id: id, displayName: dc.displayName ?? 'Unknown', phone: phone);
      await db.insert('contacts', model.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<List<ContactModel>> recentContacts({int limit = 20}) async {
    final db = await _db.database;
    final rows = await db.query('contacts', orderBy: 'rowid DESC', limit: limit);
    return rows.map((r) => ContactModel.fromMap(r)).toList();
  }
}
