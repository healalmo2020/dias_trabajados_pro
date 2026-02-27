import 'package:flutter/material.dart';
import '../../../core/widgets/main_bottom_nav.dart';
import '../../settings/presentation/settings_page.dart';
import '../../work_days/data/work_days_repository.dart';
import '../../work_days/presentation/history_page.dart';
import '../../work_days/presentation/work_day_list_page.dart';

class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key});

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> {
  final repo = WorkDaysRepositoryImpl();
  double total = 0.0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final t = await repo.totalEarned();
    setState(() => total = t);
  }

  void _onNavTap(int index) {
    if (index == 1) return;
    if (index == 0) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const WorkDayListPage()));
      return;
    }
    if (index == 2) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const WorkDayHistoryPage()));
      return;
    }
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const SettingsPage()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Estadísticas')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Total acumulado: ${total.toStringAsFixed(0)}'),
            const SizedBox(height: 8),
            ElevatedButton(onPressed: _load, child: const Text('Refrescar')),
          ],
        ),
      ),
      bottomNavigationBar: MainBottomNav(currentIndex: 1, onTap: _onNavTap),
    );
  }
}
