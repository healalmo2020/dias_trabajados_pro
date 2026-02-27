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
    _fetchContacts();
  }

  Future<void> _fetchContacts() async {
    final status = await Permission.contacts.request();
    _permissionGranted = status.isGranted;
    if (!_permissionGranted) {
      setState(() {
        _contacts = [];
        _loading = false;
      });
      return;
    }

    final iterable = await device_contacts.ContactsService.getContacts(withThumbnails: false);
    final list = iterable.toList();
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
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${context.tr('saved')}: $saved — ${context.tr('skipped')}: $skipped')),
    );
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const WorkDayListPage()));
  }

  List<device_contacts.Contact> get _filteredContacts {
    if (_search.isEmpty) return _contacts;
    return _contacts.where((contact) {
      final name = (contact.displayName ?? '').toLowerCase();
      final phone = (contact.phones != null && contact.phones!.isNotEmpty)
          ? (contact.phones!.first.value ?? '').toLowerCase()
          : '';
      return name.contains(_search) || phone.contains(_search);
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedCount = _selected.values.where((v) => v).length;
    final filtered = _filteredContacts;

    return Scaffold(
      backgroundColor: const Color(0xFF05071C),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white70, size: 20),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      context.tr('addPatterns'),
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    onPressed: _fetchContacts,
                    icon: const Icon(Icons.refresh_rounded, color: Color(0xFF5AA8FF)),
                  ),
                ],
              ),
            ),
            const Divider(color: Color(0xFF262A4E), height: 1),
            if (_loading)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: _InfoBadge(
                        label: context.tr('contactsCount'),
                        value: '${_contacts.length}',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _InfoBadge(
                        label: context.tr('selectedCount'),
                        value: '$selectedCount',
                      ),
                    ),
                  ],
                ),
              ),
              if (!_permissionGranted)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF171734),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('contactsPermissionDenied'),
                          style: const TextStyle(color: Colors.white70, fontSize: 14),
                        ),
                        const SizedBox(height: 10),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF5AA8FF),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: openAppSettings,
                          child: Text(context.tr('openSettings')),
                        )
                      ],
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search, color: Colors.white54),
                    hintText: context.tr('searchContact'),
                    hintStyle: const TextStyle(color: Colors.white54),
                    filled: true,
                    fillColor: const Color(0xFF171734),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (v) => setState(() => _search = v.toLowerCase()),
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          context.tr('noSavedContacts'),
                          style: const TextStyle(color: Colors.white70, fontSize: 15),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final contact = filtered[index];
                          final id = contact.identifier ?? (contact.hashCode.toString());
                          final name = contact.displayName?.trim().isNotEmpty == true
                              ? contact.displayName!.trim()
                              : context.tr('noName');
                          final phone = (contact.phones != null && contact.phones!.isNotEmpty)
                              ? (contact.phones!.first.value ?? '')
                              : '';
                          final checked = _selected[id] ?? false;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFF171734),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: const Color(0xFF5AA8FF),
                                  child: Text(
                                    name.isEmpty ? '?' : name[0].toUpperCase(),
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                                      ),
                                      if (phone.isNotEmpty)
                                        Text(
                                          phone,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(color: Colors.white70, fontSize: 13),
                                        ),
                                    ],
                                  ),
                                ),
                                Checkbox(
                                  value: checked,
                                  onChanged: (value) => setState(() => _selected[id] = value ?? false),
                                  activeColor: const Color(0xFF5AA8FF),
                                  checkColor: Colors.white,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF37C85A),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFF2A2C45),
                      disabledForegroundColor: Colors.white38,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: selectedCount == 0 ? null : _saveSelected,
                    child: Text(
                      context.tr('saveSelected'),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }
}

class _InfoBadge extends StatelessWidget {
  final String label;
  final String value;

  const _InfoBadge({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF171734),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
