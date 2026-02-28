import 'package:flutter/material.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/widgets/main_bottom_nav.dart';
import '../../../database/local_database.dart';
import '../../onboarding/contacts_prompt_page.dart';
import '../../contacts/data/contacts_repository.dart';
import '../../contacts/presentation/pick_contact_page.dart';
import '../../statistics/presentation/statistics_page.dart';
import '../../work_days/presentation/history_page.dart';
import '../../work_days/presentation/work_day_list_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _db = LocalDatabase();
  final _contactsRepo = ContactsRepositoryImpl();
  final _localeController = LocaleController.instance;

  int _contactsCount = 0;
  int _daysCount = 0;

  @override
  void initState() {
    super.initState();
    _loadCounts();
  }

  /// Carga los contadores de contactos y jornadas para la sección "About".
  Future<void> _loadCounts() async {
    final contacts = await _contactsRepo.getContacts();
    final days = await _db.getWorkDaysCount();
    if (!mounted) return;
    setState(() {
      _contactsCount = contacts.fold((l) => 0, (r) => r.length);
      _daysCount = days;
    });
  }

  /// Controla navegación inferior manteniendo Ajustes como tab activo.
  void _onNavTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const WorkDayListPage()));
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
        return;
      default:
        return;
    }
  }

  /// Muestra diálogo de limpieza de datos y ejecuta la acción elegida.
  Future<void> _clearAllData() async {
    final action = await showDialog<String>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(context.tr('clearAllDataTitle')),
            content: Text(context.tr('clearDataActionPrompt')),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, 'cancel'), child: Text(context.tr('cancel'))),
              TextButton(onPressed: () => Navigator.pop(ctx, 'days'), child: Text(context.tr('deleteOnlyDays'))),
              TextButton(onPressed: () => Navigator.pop(ctx, 'all'), child: Text(context.tr('deleteAll'))),
            ],
          ),
        );

    if (action == null || action == 'cancel') return;

    final db = await _db.database;
    if (action == 'days') {
      await db.delete('work_days');
      if (!mounted) return;
      await _loadCounts();
      return;
    }

    await db.delete('work_days');
    await db.delete('contacts');
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const ContactsPromptPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedCode = _localeController.locale.languageCode;
    return Scaffold(
      backgroundColor: const Color(0xFF05071C),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
          children: [
            Text(
              context.tr('settings'),
              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            const Divider(color: Color(0xFF262A4E), height: 1),
            const SizedBox(height: 14),
            _SettingsBlock(
              child: Column(
                children: [
                  _LanguageTile(
                    flag: '🇺🇸',
                    label: context.tr('english'),
                    selected: selectedCode == 'en',
                    onTap: () => _localeController.setLocale(const Locale('en')),
                  ),
                  _LanguageTile(
                    flag: '🇪🇸',
                    label: context.tr('spanish'),
                    selected: selectedCode == 'es',
                    onTap: () => _localeController.setLocale(const Locale('es')),
                  ),
                  _LanguageTile(
                    flag: '🇧🇷',
                    label: context.tr('portuguese'),
                    selected: selectedCode == 'pt',
                    onTap: () => _localeController.setLocale(const Locale('pt')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(context.tr('about'), style: const TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            _SettingsBlock(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.people, color: Color(0xFF5AA8FF), size: 34),
                    title: Text('$_contactsCount', style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w700)),
                    subtitle: Text(context.tr('frequentClients'), style: const TextStyle(color: Colors.white70, fontSize: 17)),
                  ),
                  const Divider(color: Color(0xFF2B2D50), height: 1),
                  ListTile(
                    leading: const Icon(Icons.calendar_month, color: Color(0xFF2ED66D), size: 34),
                    title: Text('$_daysCount', style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w700)),
                    subtitle: Text(context.tr('workedDays'), style: const TextStyle(color: Colors.white70, fontSize: 17)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _SettingsBlock(
              child: ListTile(
                leading: const Icon(Icons.info_outline, color: Colors.white70, size: 34),
                title: Text(context.tr('version'), style: const TextStyle(color: Colors.white70, fontSize: 16)),
                subtitle: const Text('1.0.0', style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 16),
            _SettingsBlock(
              child: ListTile(
                leading: const Icon(Icons.person_outline, color: Colors.white70, size: 34),
                title: Text(context.tr('creator'), style: const TextStyle(color: Colors.white70, fontSize: 16)),
                subtitle: const Text(
                  'Henry Alvarado Morales',
                  style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(context.tr('dangerZone'), style: const TextStyle(color: Color(0xFFFF4A4A), fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFFF4A4A),
                side: const BorderSide(color: Color(0xFFFF4A4A), width: 2),
                backgroundColor: const Color(0xFF2A0D1A),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                padding: const EdgeInsets.symmetric(vertical: 20),
              ),
              onPressed: _clearAllData,
              icon: const Icon(Icons.delete_outline, size: 30),
              label: Text(context.tr('clearAllData'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
            )
          ],
        ),
      ),
      bottomNavigationBar: MainBottomNav(
        currentIndex: 4,
        onTap: (i) => _onNavTap(context, i),
      ),
    );
  }
}

class _SettingsBlock extends StatelessWidget {
  final Widget child;

  const _SettingsBlock({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF171734),
        borderRadius: BorderRadius.circular(18),
      ),
      child: child,
    );
  }
}

class _LanguageTile extends StatelessWidget {
  final String flag;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LanguageTile({required this.flag, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF272A52) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Text(flag, style: const TextStyle(fontSize: 30)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: selected ? const Color(0xFF5AA8FF) : Colors.white,
                  fontSize: 20,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            if (selected) const Icon(Icons.check_circle, color: Color(0xFF5AA8FF), size: 34)
          ],
        ),
      ),
    );
  }
}