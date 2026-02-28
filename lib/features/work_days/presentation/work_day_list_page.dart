import 'package:flutter/material.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/widgets/main_bottom_nav.dart';
import '../../work_days/data/work_days_repository.dart';
import '../../work_days/domain/work_day_model.dart';
import '../../contacts/data/contacts_repository.dart';
import '../../statistics/presentation/statistics_page.dart';
import '../../settings/presentation/settings_page.dart';
import '../../contacts/presentation/pick_contact_page.dart';
import 'add_work_day_page.dart';
import 'contact_work_days_page.dart';
import 'history_page.dart';
import 'work_days_calendar_page.dart';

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

  static const _months = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Carga jornadas y contactos para construir el dashboard principal.
  ///
  /// Mantiene dos fuentes de datos separadas: lista de jornadas y mapa de
  /// nombres por `contactId`, para resolver títulos en actividad reciente.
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

  /// Navega entre pestañas del menú inferior respetando el índice activo.
  void _onNavTap(int index) {
    switch (index) {
      case 0:
        return;
      case 1:
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const StatisticsPage()));
        return;
      case 2:
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const WorkDayHistoryPage()));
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

  /// Formatea montos monetarios con dos decimales para tarjetas y listas.
  String _formatMoney(double value) => '\$${value.toStringAsFixed(2)}';

  /// Formatea fechas en versión corta `día mes año`.
  String _formatDate(DateTime date) {
    return '${date.day} ${_months[date.month - 1]} ${date.year}';
  }

  Future<void> _handleRecentDoubleTap(WorkDayModel work) async {
    final existsToday = await repo.existsWorkDayOnDate(DateTime.now());
    if (!mounted) return;
    if (existsToday) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El día de hoy ya lo asignaste')),
      );
      return;
    }

    if (work.contactId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Este registro no tiene contacto')),
      );
      return;
    }

    final selectedType = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Agregar día de hoy'),
        content: const Text('¿Es con carro o sin carro?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('sin_carro'),
            child: const Text('Sin carro'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop('con_carro'),
            child: const Text('Con carro'),
          ),
        ],
      ),
    );

    if (selectedType == null) return;

    final amount = selectedType == 'con_carro' ? 350.0 : 300.0;
    final quickWork = WorkDayModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      contactId: work.contactId,
      date: DateTime.now(),
      type: selectedType,
      amount: amount,
      isHalfDay: false,
      notes: 'Agregado rápido desde actividad reciente',
    );

    final res = await repo.addWorkDay(quickWork);
    if (!mounted) return;
    res.fold(
      (l) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('errorSaving'))),
      ),
      (r) async {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Día agregado correctamente')),
        );
        await _load();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final thisMonth = items
        .where((e) => e.date.year == now.year && e.date.month == now.month)
        .toList();
    final monthTotal = thisMonth.fold<double>(0.0, (p, e) => p + e.amount);
    final sortedRecent = [...items]..sort((a, b) => b.date.compareTo(a.date));
    final recentByContact = <WorkDayModel>[];
    final seenContacts = <String>{};
    final daysCountByContact = <String, int>{};
    for (final work in items) {
      final contactKey = work.contactId ?? '__no_contact__';
      daysCountByContact[contactKey] = (daysCountByContact[contactKey] ?? 0) + 1;
    }
    for (final work in sortedRecent) {
      final contactKey = work.contactId ?? '__no_contact__';
      if (seenContacts.contains(contactKey)) continue;
      seenContacts.add(contactKey);
      recentByContact.add(work);
    }

    return Scaffold(
      backgroundColor: const Color(0xFF05071C),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            children: [
              const Text(
                'Control de Jornadas',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              const Divider(color: Color(0xFF262A4E), height: 1),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _SummaryCard(
                      icon: Icons.wallet,
                      iconColor: const Color(0xFF5AA8FF),
                      value: _formatMoney(monthTotal),
                      label: context.tr('thisMonth'),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const StatisticsPage(initialTabIndex: 1),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SummaryCard(
                      icon: Icons.calendar_month,
                      iconColor: const Color(0xFF35D475),
                      value: '${thisMonth.length}',
                      label: context.tr('workedDays'),
                      onTap: () {
                        final workedDates = items
                            .map((e) => DateTime(e.date.year, e.date.month, e.date.day))
                            .toSet();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => WorkDaysCalendarPage(workedDates: workedDates),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () async {
                  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AddWorkDayPage()));
                  await _load();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
                  decoration: BoxDecoration(
                    color: const Color(0xFF5AA8FF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircleAvatar(
                        radius: 18,
                        backgroundColor: Colors.white,
                        child: Icon(Icons.add, color: Color(0xFF5AA8FF), size: 26),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        context.tr('addWorkDay'),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                context.tr('recentActivity'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              if (recentByContact.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    context.tr('noDaysYet'),
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                )
              else
                ...recentByContact.take(6).map((work) {
                  final contactKey = work.contactId ?? '__no_contact__';
                  final daysCount = daysCountByContact[contactKey] ?? 0;
                  final contactName = work.contactId == null
                      ? context.tr('withoutContact')
                      : (_contactNames[work.contactId] ?? context.tr('contact'));
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onDoubleTap: () => _handleRecentDoubleTap(work),
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ContactWorkDaysPage(
                              contactId: work.contactId,
                              contactName: contactName,
                            ),
                          ),
                        );
                        await _load();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF171734),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    contactName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${_formatDate(work.date)} • $daysCount ${daysCount == 1 ? context.tr('day') : context.tr('days')}',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              _formatMoney(work.amount),
                              style: const TextStyle(
                                color: Color(0xFF2ED66D),
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
      bottomNavigationBar: MainBottomNav(currentIndex: 0, onTap: _onNavTap),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;
  final VoidCallback? onTap;

  const _SummaryCard({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final card = Ink(
      decoration: BoxDecoration(
        color: const Color(0xFF171734),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Column(
          children: [
            Icon(icon, color: iconColor, size: 32),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );

    if (onTap == null) return card;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: card,
      ),
    );
  }
}
