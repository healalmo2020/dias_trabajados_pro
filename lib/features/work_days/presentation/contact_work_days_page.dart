import 'package:flutter/material.dart';
import '../../../core/localization/app_localizations.dart';
import '../../work_days/domain/work_day_model.dart';
import '../../work_days/data/work_days_repository.dart';
import 'add_work_day_page.dart';
import 'widgets/work_day_entry_card.dart';

class ContactWorkDaysPage extends StatefulWidget {
  final String? contactId;
  final String contactName;
  const ContactWorkDaysPage({super.key, required this.contactId, required this.contactName});

  @override
  State<ContactWorkDaysPage> createState() => _ContactWorkDaysPageState();
}

class _ContactWorkDaysPageState extends State<ContactWorkDaysPage> {
  final repo = WorkDaysRepositoryImpl();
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
    final total = items.fold<double>(0.0, (p, e) => p + e.amount);

    return Scaffold(
      backgroundColor: const Color(0xFF05071C),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BackButton(color: Colors.white),
                  const SizedBox(height: 10),
                  Text(
                    widget.contactName,
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '\$${total.toStringAsFixed(2)} • ${items.length} ${items.length == 1 ? context.tr('day') : context.tr('days')}',
                    style: const TextStyle(color: Color(0xFF2ED66D), fontSize: 16, fontWeight: FontWeight.w600),
                  )
                ],
              ),
            ),
            const Divider(color: Color(0xFF262A4E), height: 1),
            Expanded(
              child: items.isEmpty
                  ? const Center(
                      child: Text('No hay días para este contacto', style: TextStyle(color: Colors.white70)),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      itemCount: items.length,
                      itemBuilder: (context, i) {
                        final work = items[i];
                        return WorkDayEntryCard(
                          workDay: work,
                          onEdit: () async {
                            await Navigator.of(context).push(MaterialPageRoute(builder: (_) => AddWorkDayPage(workDay: work)));
                            await _load();
                          },
                          onDelete: () async {
                            final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: Text(context.tr('deleteRecord')),
                                    content: Text(context.tr('deleteWorkDayQuestion')),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(context.tr('cancel'))),
                                      TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(context.tr('delete'))),
                                    ],
                                  ),
                                ) ??
                                false;
                            if (!confirm) return;
                            final res = await repo.deleteWorkDay(work.id);
                            if (!mounted) return;
                            res.fold(
                              (l) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.tr('errorDeleting')))),
                              (r) => _load(),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF5AA8FF),
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => AddWorkDayPage(
                presetContactId: widget.contactId,
                presetContactName: widget.contactName,
                lockContactSelection: true,
              ),
            ),
          );
          await _load();
        },
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
