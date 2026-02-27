import 'package:contacts_service/contacts_service.dart' as cs;
import 'package:permission_handler/permission_handler.dart';

class ContactsHelper {
  static Future<bool> requestPermission() async {
    final status = await Permission.contacts.status;
    if (status.isGranted) return true;
    final res = await Permission.contacts.request();
    return res.isGranted;
  }

  static Future<List<cs.Contact>> fetchDeviceContacts() async {
    final ok = await requestPermission();
    if (!ok) return [];
    final list = await cs.ContactsService.getContacts(withThumbnails: false);
    return list.toList();
  }
}
