import 'package:flutter/material.dart';
import '../../../core/widgets/main_bottom_nav.dart';
import '../../contacts/data/contacts_repository.dart';
import '../../statistics/presentation/statistics_page.dart';
import '../../work_days/data/work_days_repository.dart';
import '../../work_days/domain/work_day_model.dart';
import 'contact_work_days_page.dart';
import 'work_day_list_page.dart';
import '../../settings/presentation/settings_page.dart';

class WorkDayHistoryPage extends StatefulWidget {
  const WorkDayHistoryPage({super.key});

  @override
  State<WorkDayHistoryPage> createState() => _WorkDayHistoryPageState();
}

class _WorkDayHistoryPageState extends State<WorkDayHistoryPage> {
  final repo = WorkDaysRepositoryImpl();
  final _contactsRepo = ContactsRepositoryImpl();

  List<WorkDayModel> items = [];
  Map<String, String> _contactNames = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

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

  void _onNavTap(int index) {
    if (index == 2) return;
    if (index == 0) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const WorkDayListPage()));
      return;
    }
    if (index == 1) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const StatisticsPage()));
      return;
    }
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const SettingsPage()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Historial')),
      body: items.isEmpty
          ? const Center(child: Text('Aún no hay días registrados'))
          : Builder(builder: (context) {
              final groups = <String, List<WorkDayModel>>{};
              for (var w in items) {
                final key = w.contactId ?? '__no_contact__';
                groups.putIfAbsent(key, () => []).add(w);
              }
              final entries = groups.entries.toList();
              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: entries.length,
                itemBuilder: (context, i) {
                  final key = entries[i].key;
                  final list = entries[i].value;
                  final contactName = key == '__no_contact__' ? 'Sin contacto' : (_contactNames[key] ?? 'Contacto');
                  final total = list.fold<double>(0.0, (p, e) => p + e.amount);
                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: ListTile(
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ContactWorkDaysPage(
                              contactId: key == '__no_contact__' ? null : key,
                              contactName: contactName,
                            ),
                          ),
                        );
                        await _load();
                      },
                      leading: CircleAvatar(child: Text(contactName.isNotEmpty ? contactName[0] : '-')),
                      title: Text(contactName, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${list.length} días • Total: ${total.toStringAsFixed(0)}'),
                      trailing: const Icon(Icons.chevron_right),
                    ),
                  );
                },
              );
            }),
      bottomNavigationBar: MainBottomNav(currentIndex: 2, onTap: _onNavTap),
    );
  }
}