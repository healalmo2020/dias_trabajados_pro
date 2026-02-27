import 'package:flutter/material.dart';
import '../../work_days/data/work_days_repository.dart';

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
    );
  }
}
