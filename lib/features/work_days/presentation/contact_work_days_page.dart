import 'package:flutter/material.dart';
import '../../work_days/domain/work_day_model.dart';
import '../../work_days/data/work_days_repository.dart';
import '../../contacts/data/contacts_repository.dart';
import 'add_work_day_page.dart';
import '../../../core/utils/date_utils.dart';

class ContactWorkDaysPage extends StatefulWidget {
  final String? contactId;
  final String contactName;
  const ContactWorkDaysPage({super.key, required this.contactId, required this.contactName});

  @override
  State<ContactWorkDaysPage> createState() => _ContactWorkDaysPageState();
}

class _ContactWorkDaysPageState extends State<ContactWorkDaysPage> {
  final repo = WorkDaysRepositoryImpl();
  final contactsRepo = ContactsRepositoryImpl();
  List<WorkDayModel> items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await repo.getWorkDays();
    res.fold((l) => null, (r) {
      final list = r.where((w) => (w.contactId ?? '') == (widget.contactId ?? '')).toList();
      if (mounted) setState(() => items = list);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.contactName)),
      body: items.isEmpty
          ? const Center(child: Text('No hay días para este contacto'))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final w = items[i];
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: ListTile(
                    title: Text(formatShortDate(w.date.toLocal())),
                    subtitle: Text('${w.type.replaceAll('_', ' ')} • ${w.amount.toStringAsFixed(0)}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(w.amount.toStringAsFixed(0)),
                        PopupMenuButton<String>(
                          onSelected: (v) async {
                            if (v == 'edit') {
                              await Navigator.of(context).push(MaterialPageRoute(builder: (_) => AddWorkDayPage(workDay: w)));
                              await _load();
                            } else if (v == 'delete') {
                              final confirm = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Confirmar eliminación'),
                                  content: const Text('¿Eliminar este día de trabajo?'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
                                    TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Eliminar')),
                                  ],
                                ),
                              );
                              if (confirm != true) return;
                              final res = await repo.deleteWorkDay(w.id);
                              res.fold((l) {
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error eliminando')));
                              }, (r) {
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Día eliminado')));
                                _load();
                              });
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Editar')),
                            PopupMenuItem(value: 'delete', child: Text('Eliminar')),
                          ],
                        )
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => AddWorkDayPage(workDay: null)));
          await _load();
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
