import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:contacts_service/contacts_service.dart' as device_contacts;
import '../../../core/localization/app_localizations.dart';
import '../../../database/local_database.dart';
import '../../work_days/presentation/work_day_list_page.dart';

class SelectContactsPage extends StatefulWidget {
  const SelectContactsPage({super.key});

  @override
  State<SelectContactsPage> createState() => _SelectContactsPageState();
}

class _SelectContactsPageState extends State<SelectContactsPage> {
  List<device_contacts.Contact> _contacts = [];
  final Map<String, bool> _selected = {};
  bool _loading = true;
  bool _permissionGranted = false;
  String _search = '';
  late TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchController = TextEditingController();
    _fetchContacts();
  }

  Future<void> _fetchContacts() async {
    final status = await Permission.contacts.request();
    _permissionGranted = status.isGranted;
    if (!_permissionGranted) {
      print('Contacts permission denied');
      setState(() {
        _contacts = [];
        _loading = false;
      });
      return;
    }

    print('Requesting device contacts...');
    final iterable = await device_contacts.ContactsService.getContacts(withThumbnails: false);
    final list = iterable.toList();
    print('Fetched ${list.length} contacts from device');
    setState(() {
      _contacts = list;
      _selected.clear();
      for (var c in list) {
        final id = c.identifier ?? (c.hashCode.toString());
        _selected[id] = _selected[id] ?? false;
      }
      _loading = false;
    });
  }

  Future<void> _saveSelected() async {
    final db = LocalDatabase();
    int saved = 0;
    int skipped = 0;
    for (var c in _contacts) {
      final id = c.identifier ?? (c.hashCode.toString());
      if (!(_selected[id] ?? false)) continue;
      final exists = await db.contactExists(id);
      if (exists) {
        skipped++;
        continue;
      }
      final phone = (c.phones != null && c.phones!.isNotEmpty) ? (c.phones!.first.value ?? '') : '';
      final contactMap = {
        'id': id,
        'displayName': c.displayName ?? '',
        'phone': phone,
        'lastModality': ''
      };
      await db.insertContact(contactMap);
      saved++;
    }
    print('Saved $saved contacts, skipped $skipped (already existing)');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${context.tr('saved')}: $saved — ${context.tr('skipped')}: $skipped')),
    );
    // small delay so user can read the snackbar, then navigate
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const WorkDayListPage()));
  }

  

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('addPatterns'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      Flexible(
                        flex: 1,
                        child: Text(
                          '${context.tr('contactsCount')}: ${_contacts.length}',
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                      const SizedBox(width: 20),
                      Flexible(
                        flex: 1,
                        child: Text(
                          '${context.tr('selectedCount')}: ${_selected.values.where((v) => v).length}',
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!_permissionGranted)
                  Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      children: [
                        Text(context.tr('contactsPermissionDenied')),
                        const SizedBox(height: 6),
                        ElevatedButton(
                          onPressed: () => openAppSettings(),
                          child: Text(context.tr('openSettings')),
                        )
                      ],
                    ),
                  ),
                // search bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: context.tr('searchContact')),
                    onChanged: (v) => setState(() => _search = v.toLowerCase()),
                  ),
                ),
                // If no contacts are found, user can refresh or grant permission.
                Expanded(
                  child: ListView.builder(
                    itemCount: (_search.isEmpty ? _contacts : _contacts.where((c) {
                      final name = (c.displayName ?? '').toLowerCase();
                      final phone = (c.phones != null && c.phones!.isNotEmpty)
                          ? (c.phones!.first.value ?? '').toLowerCase()
                          : '';
                      return name.contains(_search) || phone.contains(_search);
                    }).toList()).length,
                    itemBuilder: (context, index) {
                      final filtered = _search.isEmpty
                          ? _contacts
                          : _contacts.where((c) {
                              final name = (c.displayName ?? '').toLowerCase();
                              final phone = (c.phones != null && c.phones!.isNotEmpty)
                                  ? (c.phones!.first.value ?? '').toLowerCase()
                                  : '';
                              return name.contains(_search) || phone.contains(_search);
                            }).toList();
                      final c = filtered[index];
                      final id = c.identifier ?? (c.hashCode.toString());
                      final subtitle = (c.phones != null && c.phones!.isNotEmpty)
                          ? (c.phones!.first.value ?? '')
                          : '';
                      return CheckboxListTile(
                        title: Text(c.displayName ?? context.tr('noName')),
                        subtitle: Text(subtitle),
                        value: _selected[id] ?? false,
                        onChanged: (v) {
                          setState(() => _selected[id] = v ?? false);
                          // select search text when toggling
                          _searchController.selection = TextSelection(
                            baseOffset: 0,
                            extentOffset: _searchController.text.length,
                          );
                        },
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _selected.values.where((v) => v).isEmpty ? null : _saveSelected,
                          child: Text(context.tr('saveSelected')),
                        ),
                      )
                    ],
                  ),
                )
              ],
            ),
    );
  }
}
