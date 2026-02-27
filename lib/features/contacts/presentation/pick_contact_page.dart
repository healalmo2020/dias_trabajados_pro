import 'package:flutter/material.dart';
import '../../../core/localization/app_localizations.dart';
import '../data/contacts_repository.dart';
import '../../work_days/data/work_days_repository.dart';
import '../domain/contact_model.dart';
import 'select_contacts_page.dart';

class PickContactPage extends StatefulWidget {
  const PickContactPage({super.key});

  @override
  State<PickContactPage> createState() => _PickContactPageState();
}

class _PickContactPageState extends State<PickContactPage> {
  final repo = ContactsRepositoryImpl();
  final _workRepo = WorkDaysRepositoryImpl();
  bool _loading = true;
  List<ContactModel> _contacts = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await repo.getContacts();
    res.fold((l) {
      if (!mounted) return;
      setState(() {
        _contacts = [];
        _loading = false;
      });
    }, (r) {
      if (!mounted) return;
      setState(() {
        _contacts = r;
        _loading = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('selectContact')),
        actions: [
          IconButton(
            tooltip: context.tr('addContactsFromDevice'),
            onPressed: () async {
              await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SelectContactsPage()));
              _load();
            },
            icon: const Icon(Icons.person_add_alt_1),
          )
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _contacts.isEmpty
            ? Center(child: Text(context.tr('noSavedContacts')))
              : ListView.builder(
                  itemCount: _contacts.length,
                  itemBuilder: (context, index) {
                    final c = _contacts[index];
                    return ListTile(
                      title: Text(c.displayName),
                      subtitle: Text(c.phone ?? ''),
                      onTap: () => Navigator.of(context).pop(c),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                        tooltip: context.tr('deleteContact'),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text(context.tr('deleteContact')),
                              content: Text(context.tr('deleteContactQuestion').replaceAll('{name}', c.displayName)),
                              actions: [
                                TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(context.tr('cancel'))),
                                TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(context.tr('delete'))),
                              ],
                            ),
                          );
                          if (confirm != true) return;
                          // delete related work days first
                          final delDays = await _workRepo.deleteWorkDaysForContact(c.id);
                          delDays.fold((l) => null, (r) => null);
                          final res = await repo.deleteContact(c.id);
                          res.fold((l) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.tr('errorDeletingContact'))));
                          }, (r) {
                            if (!mounted) return;
                            setState(() => _contacts.removeAt(index));
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.tr('contactAndDaysDeleted'))));
                          });
                        },
                      ),
                    );
                  },
                ),
    );
  }
}
