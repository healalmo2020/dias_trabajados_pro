import 'package:flutter/material.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/widgets/main_bottom_nav.dart';
import '../data/contacts_repository.dart';
import '../../work_days/data/work_days_repository.dart';
import '../domain/contact_model.dart';
import 'select_contacts_page.dart';
import '../../work_days/presentation/work_day_list_page.dart';
import '../../statistics/presentation/statistics_page.dart';
import '../../work_days/presentation/history_page.dart';
import '../../settings/presentation/settings_page.dart';

class PickContactPage extends StatefulWidget {
  final bool enableSelection;
  final bool asMainTab;

  const PickContactPage({super.key, this.enableSelection = true, this.asMainTab = false});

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

  /// Carga contactos persistidos para listarlos y habilitar acciones de gestión.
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

  /// Navegación inferior para usar Contactos como pestaña principal.
  void _onNavTap(int index) {
    switch (index) {
      case 0:
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const WorkDayListPage()));
        return;
      case 1:
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const StatisticsPage()));
        return;
      case 2:
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const WorkDayHistoryPage()));
        return;
      case 3:
        return;
      case 4:
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const SettingsPage()));
        return;
      default:
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF05071C),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Row(
                children: [
                  if (!widget.asMainTab) ...[
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white70, size: 20),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Expanded(
                    child: Text(
                      context.tr('selectContact'),
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('addContactsFromDevice'),
                    onPressed: () async {
                      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SelectContactsPage()));
                      _load();
                    },
                    icon: const Icon(Icons.person_add_alt_1, color: Color(0xFF5AA8FF), size: 30),
                  )
                ],
              ),
            ),
            const Divider(color: Color(0xFF262A4E), height: 1),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _contacts.isEmpty
                      ? Center(
                          child: Text(
                            context.tr('noSavedContacts'),
                            style: const TextStyle(color: Colors.white70, fontSize: 16),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                          itemCount: _contacts.length,
                          itemBuilder: (context, index) {
                            final contact = _contacts[index];
                            final initial = contact.displayName.isEmpty ? '?' : contact.displayName[0].toUpperCase();
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: widget.enableSelection ? () => Navigator.of(context).pop(contact) : null,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF171734),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 22,
                                        backgroundColor: const Color(0xFF5AA8FF),
                                        child: Text(
                                          initial,
                                          style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              contact.displayName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              contact.phone ?? '',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(color: Colors.white70, fontSize: 14),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline, color: Color(0xFFFF4A4A)),
                                        tooltip: context.tr('deleteContact'),
                                        onPressed: () async {
                                          final delDays = await _workRepo.deleteWorkDaysForContact(contact.id);
                                          delDays.fold((l) => null, (r) => null);
                                          final res = await repo.deleteContact(contact.id);
                                          res.fold((l) {
                                            if (!mounted) return;
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(content: Text(context.tr('errorDeletingContact'))),
                                            );
                                          }, (r) {
                                            if (!mounted) return;
                                            setState(() => _contacts.removeAt(index));
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(content: Text(context.tr('contactAndDaysDeleted'))),
                                            );
                                          });
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
            )
          ],
        ),
      ),
      bottomNavigationBar: widget.asMainTab ? MainBottomNav(currentIndex: 3, onTap: _onNavTap) : null,
    );
  }
}
