import 'package:flutter/material.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/widgets/main_bottom_nav.dart';
import '../../contacts/data/contacts_repository.dart';
import '../../statistics/presentation/statistics_page.dart';
import '../../contacts/presentation/pick_contact_page.dart';
import '../../work_days/data/work_days_repository.dart';
import '../../work_days/domain/work_day_model.dart';
import 'add_work_day_page.dart';
import 'work_day_list_page.dart';
import '../../settings/presentation/settings_page.dart';
import 'widgets/work_day_entry_card.dart';

class WorkDayHistoryPage extends StatefulWidget {
  const WorkDayHistoryPage({super.key});

  @override
  State<WorkDayHistoryPage> createState() => _WorkDayHistoryPageState();
}

class _WorkDayHistoryPageState extends State<WorkDayHistoryPage> {
  final repo = WorkDaysRepositoryImpl();
  final _contactsRepo = ContactsRepositoryImpl();
  final _searchController = TextEditingController();

  List<WorkDayModel> items = [];
  Map<String, String> _contactNames = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Carga jornadas y contactos para construir el historial agrupado por cliente.
  Future<void> _load() async {
    final res = await repo.getWorkDays();
    res.fold((l) => null, (r) => setState(() => items = r));

    final cres = await _contactsRepo.getContacts();
    cres.fold((l) => null, (r) {
      final map = <String, String>{};
      for (var c in r) {
        map[c.id] = c.displayName;
      }
      if (mounted) setState(() => _contactNames = map);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Maneja la navegación inferior conservando Historial como pestaña activa.
  void _onNavTap(int index) {
    switch (index) {
      case 0:
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const WorkDayListPage()));
        return;
      case 1:
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const StatisticsPage()));
        return;
      case 2:
        return;
      case 3:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const PickContactPage(enableSelection: false, asMainTab: true)),
        );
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
    final query = _searchController.text.trim().toLowerCase();
    final groups = <String, List<WorkDayModel>>{};
    for (final w in items) {
      final key = w.contactId ?? '__no_contact__';
      groups.putIfAbsent(key, () => []).add(w);
    }

    final entries = groups.entries.where((entry) {
      if (query.isEmpty) return true;
      final contactName = entry.key == '__no_contact__' ? 'Sin contacto' : (_contactNames[entry.key] ?? 'Contacto');
      return contactName.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFF05071C),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  context.tr('workHistoryTitle'),
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const Divider(color: Color(0xFF262A4E), height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: context.tr('searchContacts'),
                  hintStyle: const TextStyle(color: Colors.white54),
                  prefixIcon: const Icon(Icons.search, color: Colors.white54),
                  filled: true,
                  fillColor: const Color(0xFF171734),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Expanded(
              child: entries.isEmpty
                    ? Center(
                      child: Text(context.tr('noResults'), style: const TextStyle(color: Colors.white70, fontSize: 17)),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                      itemCount: entries.length,
                      itemBuilder: (context, i) {
                        final key = entries[i].key;
                        final list = [...entries[i].value]..sort((a, b) => b.date.compareTo(a.date));
                        final contactName = key == '__no_contact__' ? context.tr('withoutContact') : (_contactNames[key] ?? context.tr('contact'));
                        final total = list.fold<double>(0.0, (p, e) => p + e.amount);

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 28,
                                  backgroundColor: const Color(0xFF5AA8FF),
                                  child: Text(
                                    contactName.isEmpty ? '?' : contactName[0].toUpperCase(),
                                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    contactName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
                                  ),
                                ),
                                Text(
                                  '\$${total.toStringAsFixed(2)}',
                                  style: const TextStyle(color: Color(0xFF2ED66D), fontSize: 19, fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ...list.map((work) => WorkDayEntryCard(
                                  workDay: work,
                                  onEdit: () async {
                                    await Navigator.of(context).push(
                                      MaterialPageRoute(builder: (_) => AddWorkDayPage(workDay: work)),
                                    );
                                    await _load();
                                  },
                                  onDelete: () async {
                                    final ok = await showDialog<bool>(
                                          context: context,
                                          builder: (ctx) => AlertDialog(
                                            title: Text(context.tr('deleteRecord')),
                                            content: Text(context.tr('confirmDeleteDay')),
                                            actions: [
                                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.tr('cancel'))),
                                              TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(context.tr('delete'))),
                                            ],
                                          ),
                                        ) ??
                                        false;
                                    if (!ok) return;
                                    final res = await repo.deleteWorkDay(work.id);
                                    if (!mounted) return;
                                    res.fold(
                                      (l) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.tr('couldNotDelete')))),
                                      (r) => _load(),
                                    );
                                  },
                                )),
                            const SizedBox(height: 14),
                          ],
                        );
                      },
                    ),
            )
          ],
        ),
      ),
      bottomNavigationBar: MainBottomNav(currentIndex: 2, onTap: _onNavTap),
    );
  }
}