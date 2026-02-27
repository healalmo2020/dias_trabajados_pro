import 'package:flutter/material.dart';
import '../../../core/localization/app_localizations.dart';
import '../data/contacts_repository.dart';
import '../domain/contact_model.dart';
import '../../../core/utils/contacts_helper.dart';

class ContactsPage extends StatefulWidget {
  const ContactsPage({super.key});

  @override
  State<ContactsPage> createState() => _ContactsPageState();
}

class _ContactsPageState extends State<ContactsPage> {
  final repo = ContactsRepositoryImpl();
  List<ContactModel> items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await repo.syncDeviceContacts();
    final list = await repo.getContacts();
    list.fold((l) => null, (r) => setState(() => items = r));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('contacts'))),
      body: ListView.builder(
        itemCount: items.length,
        itemBuilder: (context, i) {
          final c = items[i];
          return ListTile(
            title: Text(c.displayName),
            subtitle: Text(c.phone ?? ''),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final permitted = await ContactsHelper.requestPermission();
          if (!permitted) return;
          final device = await ContactsHelper.fetchDeviceContacts();
          if (device.isNotEmpty) await repo.syncDeviceContacts();
          await _load();
        },
        child: const Icon(Icons.sync),
      ),
    );
  }
}
