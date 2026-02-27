import 'package:flutter/material.dart';
import '../../../core/widgets/main_bottom_nav.dart';
import '../../statistics/presentation/statistics_page.dart';
import '../../work_days/presentation/history_page.dart';
import '../../work_days/presentation/work_day_list_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  void _onNavTap(BuildContext context, int index) {
    if (index == 3) return;
    if (index == 0) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const WorkDayListPage()));
      return;
    }
    if (index == 1) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const StatisticsPage()));
      return;
    }
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const WorkDayHistoryPage()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          ListTile(
            leading: Icon(Icons.palette_outlined),
            title: Text('Tema'),
            subtitle: Text('Próximamente'),
          ),
          Divider(height: 1),
          ListTile(
            leading: Icon(Icons.download_outlined),
            title: Text('Exportar datos'),
            subtitle: Text('Próximamente'),
          ),
          Divider(height: 1),
          ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Acerca de la app'),
            subtitle: Text('Control de Jornadas'),
          ),
        ],
      ),
      bottomNavigationBar: MainBottomNav(
        currentIndex: 3,
        onTap: (i) => _onNavTap(context, i),
      ),
    );
  }
}