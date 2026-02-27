import 'package:flutter/material.dart';
import '../../work_days/data/work_days_repository.dart';
import '../../work_days/domain/work_day_model.dart';
import '../../contacts/data/contacts_repository.dart';
import 'contact_work_days_page.dart';
import 'add_work_day_page.dart';

class WorkDayListPage extends StatefulWidget {
  const WorkDayListPage({super.key});

  @override
  State<WorkDayListPage> createState() => _WorkDayListPageState();
}

class _WorkDayListPageState extends State<WorkDayListPage> {
  final repo = WorkDaysRepositoryImpl();
  List<WorkDayModel> items = [];
  Map<String, String> _contactNames = {};
  final _contactsRepo = ContactsRepositoryImpl();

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Días Trabajados')),
      // group work days by contact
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
                        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ContactWorkDaysPage(contactId: key == '__no_contact__' ? null : key, contactName: contactName)));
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
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AddWorkDayPage()));
          await _load();
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
