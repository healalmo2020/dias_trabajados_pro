import 'package:flutter/material.dart';
import '../../../core/widgets/main_bottom_nav.dart';
import '../../contacts/data/contacts_repository.dart';
import '../../statistics/presentation/statistics_page.dart';
import '../../work_days/data/work_days_repository.dart';
import '../../work_days/domain/work_day_model.dart';
import 'add_work_day_page.dart';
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
  final _searchController = TextEditingController();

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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Historial de Trabajo',
                  style: TextStyle(color: Colors.white, fontSize: 47, fontWeight: FontWeight.w700),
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
                  hintText: 'Buscar contactos...',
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
                  ? const Center(
                      child: Text('No hay resultados', style: TextStyle(color: Colors.white70, fontSize: 17)),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                      itemCount: entries.length,
                      itemBuilder: (context, i) {
                        final key = entries[i].key;
                        final list = [...entries[i].value]..sort((a, b) => b.date.compareTo(a.date));
                        final contactName = key == '__no_contact__' ? 'Sin contacto' : (_contactNames[key] ?? 'Contacto');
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
                                    style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w700),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    contactName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600),
                                  ),
                                ),
                                Text(
                                  '\$${total.toStringAsFixed(2)}',
                                  style: const TextStyle(color: Color(0xFF2ED66D), fontSize: 22, fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ...list.map((work) => _HistoryWorkCard(
                                  work: work,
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
                                            title: const Text('Eliminar registro'),
                                            content: const Text('¿Seguro que deseas eliminar este día?'),
                                            actions: [
                                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
                                              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Eliminar')),
                                            ],
                                          ),
                                        ) ??
                                        false;
                                    if (!ok) return;
                                    final res = await repo.deleteWorkDay(work.id);
                                    if (!mounted) return;
                                    res.fold(
                                      (l) => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo eliminar'))),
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

class _HistoryWorkCard extends StatelessWidget {
  final WorkDayModel work;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _HistoryWorkCard({required this.work, required this.onEdit, required this.onDelete});

  String _formatDate(DateTime date) {
    const months = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _workTypeLabel(String type) {
    switch (type) {
      case 'con_carro':
        return 'Con Carro';
      case 'sin_carro':
        return 'Sin Carro';
      case 'produccion':
        return 'Producción';
      default:
        return type;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 10),
      decoration: BoxDecoration(
        color: const Color(0xFF171734),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _formatDate(work.date),
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w500),
                ),
              ),
              Text(
                '\$${work.amount.toStringAsFixed(2)}',
                style: const TextStyle(color: Color(0xFF2ED66D), fontSize: 21, fontWeight: FontWeight.w700),
              )
            ],
          ),
          const SizedBox(height: 2),
          Text(
            _workTypeLabel(work.type),
            style: const TextStyle(color: Colors.white70, fontSize: 18),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                onPressed: onEdit,
                icon: const Icon(Icons.edit, color: Color(0xFF5AA8FF), size: 28),
              ),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline, color: Color(0xFFFF4A4A), size: 30),
              ),
            ],
          )
        ],
      ),
    );
  }
}