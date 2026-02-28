import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/widgets/main_bottom_nav.dart';
import '../../contacts/data/contacts_repository.dart';
import '../../work_days/domain/work_day_model.dart';
import '../../contacts/presentation/pick_contact_page.dart';
import '../../settings/presentation/settings_page.dart';
import '../../work_days/data/work_days_repository.dart';
import '../../work_days/presentation/history_page.dart';
import '../../work_days/presentation/work_day_list_page.dart';

class StatisticsPage extends StatefulWidget {
  final int initialTabIndex;

  const StatisticsPage({super.key, this.initialTabIndex = 0});

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> with SingleTickerProviderStateMixin {
  final repo = WorkDaysRepositoryImpl();
  final _contactsRepo = ContactsRepositoryImpl();
  static const _lastTabKey = 'statistics_last_tab';

  List<WorkDayModel> _items = [];
  Map<String, String> _contactNames = {};
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this, initialIndex: widget.initialTabIndex);
    _tabController.addListener(_persistSelectedTab);
    _restoreLastTab();
    _load();
  }

  @override
  void dispose() {
    _tabController.removeListener(_persistSelectedTab);
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _restoreLastTab() async {
    if (widget.initialTabIndex != 0) return;
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt(_lastTabKey);
    if (saved == null || !mounted) return;
    if (saved < 0 || saved > 3) return;
    _tabController.index = saved;
  }

  Future<void> _persistSelectedTab() async {
    if (_tabController.indexIsChanging) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastTabKey, _tabController.index);
  }

  /// Carga jornadas y contactos para calcular agregados estadísticos.
  Future<void> _load() async {
    final res = await repo.getWorkDays();
    res.fold((l) => null, (r) => _items = r);

    final cres = await _contactsRepo.getContacts();
    cres.fold((l) => null, (r) {
      _contactNames = {for (final c in r) c.id: c.displayName};
    });
    if (mounted) setState(() {});
  }

  /// Controla la navegación inferior y mantiene Estadísticas como pestaña activa.
  void _onNavTap(int index) {
    switch (index) {
      case 0:
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const WorkDayListPage()));
        return;
      case 1:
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

  @override
  Widget build(BuildContext context) {
    final byClient = _byClientStats();
    final byMonth = _byMonthStats();
    final byYear = _byYearStats();
    final total = _items.fold<double>(0.0, (p, e) => p + e.amount);

    return Scaffold(
      backgroundColor: const Color(0xFF05071C),
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('statistics'),
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    onPressed: _load,
                    icon: const Icon(Icons.filter_alt_outlined, color: Colors.white, size: 34),
                  )
                ],
              ),
            ),
          ),
          const Divider(color: Color(0xFF262A4E), height: 1),
          TabBar(
            controller: _tabController,
            isScrollable: true,
            labelColor: Color(0xFF5AA8FF),
            unselectedLabelColor: Colors.white70,
            indicatorColor: Color(0xFF5AA8FF),
            tabs: [
              Tab(text: context.tr('byClient')),
              Tab(text: context.tr('byMonth')),
              Tab(text: context.tr('byYear')),
              Tab(text: context.tr('totalAccumulated')),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _StatList(items: byClient),
                _StatList(items: byMonth),
                _StatList(items: byYear),
                _TotalView(total: total),
              ],
            ),
          )
        ],
      ),
      bottomNavigationBar: MainBottomNav(currentIndex: 1, onTap: _onNavTap),
    );
  }

  /// Agrupa y suma montos por contacto para la pestaña "Por cliente".
  List<_StatItem> _byClientStats() {
    final map = <String, _StatItem>{};
    for (final day in _items) {
      final key = day.contactId ?? '__sin_contacto__';
      final label = day.contactId == null ? 'Sin contacto' : (_contactNames[day.contactId] ?? 'Contacto');
      map.putIfAbsent(
        key,
        () => _StatItem(title: label, subtitle: '0 días trabajados', value: 0, count: 0),
      );
      final old = map[key]!;
      map[key] = old.copyWith(value: old.value + day.amount, count: old.count + 1);
    }
    final list = map.values.map((e) => e.copyWith(subtitle: '${e.count} días trabajados')).toList();
    list.sort((a, b) => b.value.compareTo(a.value));
    return list;
  }

  /// Agrupa y suma montos por mes calendario.
  List<_StatItem> _byMonthStats() {
    const months = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
    final map = <String, _StatItem>{};
    for (final day in _items) {
      final key = '${day.date.year}-${day.date.month.toString().padLeft(2, '0')}';
      final label = '${months[day.date.month - 1]} ${day.date.year}';
      map.putIfAbsent(key, () => _StatItem(title: label, subtitle: '0 registros', value: 0, count: 0));
      final old = map[key]!;
      map[key] = old.copyWith(value: old.value + day.amount, count: old.count + 1);
    }
    final list = map.values.map((e) => e.copyWith(subtitle: '${e.count} registros')).toList();
    list.sort((a, b) => b.title.compareTo(a.title));
    return list;
  }

  /// Agrupa y suma montos por año.
  List<_StatItem> _byYearStats() {
    final map = <int, _StatItem>{};
    for (final day in _items) {
      final key = day.date.year;
      map.putIfAbsent(key, () => _StatItem(title: '$key', subtitle: '0 registros', value: 0, count: 0));
      final old = map[key]!;
      map[key] = old.copyWith(value: old.value + day.amount, count: old.count + 1);
    }
    final list = map.values.map((e) => e.copyWith(subtitle: '${e.count} registros')).toList();
    list.sort((a, b) => b.title.compareTo(a.title));
    return list;
  }
}

class _StatItem {
  final String title;
  final String subtitle;
  final double value;
  final int count;

  const _StatItem({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.count,
  });

  _StatItem copyWith({String? title, String? subtitle, double? value, int? count}) {
    return _StatItem(
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      value: value ?? this.value,
      count: count ?? this.count,
    );
  }
}

class _StatList extends StatelessWidget {
  final List<_StatItem> items;

  const _StatList({required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Center(
        child: Text(context.tr('noData'), style: const TextStyle(color: Colors.white70, fontSize: 18)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final item = items[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF171734),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: const Color(0xFF5AA8FF),
                child: Text(
                  item.title.isEmpty ? '?' : item.title[0].toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.title, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(item.subtitle, style: const TextStyle(color: Colors.white70, fontSize: 14)),
                  ],
                ),
              ),
              Text(
                '\$${item.value.toStringAsFixed(2)}',
                style: const TextStyle(color: Color(0xFF2ED66D), fontSize: 19, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TotalView extends StatelessWidget {
  final double total;

  const _TotalView({required this.total});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        decoration: BoxDecoration(
          color: const Color(0xFF171734),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(context.tr('totalAccumulatedLabel'), style: const TextStyle(color: Colors.white70, fontSize: 20)),
            const SizedBox(height: 8),
            Text(
              '\$${total.toStringAsFixed(2)}',
              style: const TextStyle(color: Color(0xFF2ED66D), fontSize: 32, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
