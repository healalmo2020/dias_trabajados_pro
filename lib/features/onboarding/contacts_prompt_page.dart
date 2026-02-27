import 'package:flutter/material.dart';
import '../../core/localization/app_localizations.dart';
import '../../database/local_database.dart';
import '../contacts/presentation/select_contacts_page.dart';
import '../work_days/presentation/add_work_day_page.dart';

class ContactsPromptPage extends StatefulWidget {
  const ContactsPromptPage({super.key});

  @override
  State<ContactsPromptPage> createState() => _ContactsPromptPageState();
}

class _ContactsPromptPageState extends State<ContactsPromptPage> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final count = await LocalDatabase().getContactsCount();
    if (!mounted) return;
    if (count == 0) {
      setState(() => _loading = false);
    } else {
      // if somehow this page is shown while contacts exist, redirect immediately
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AddWorkDayPage()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF05071C),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                children: [
                  Text(
                    context.tr('appTitle'),
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  const Divider(color: Color(0xFF262A4E), height: 1),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF171734),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      children: [
                        const CircleAvatar(
                          radius: 30,
                          backgroundColor: Color(0xFF5AA8FF),
                          child: Icon(Icons.person_search, color: Colors.white, size: 30),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          context.tr('welcome'),
                          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          context.tr('noContactsFound'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white70, fontSize: 15, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF5AA8FF),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      icon: const Icon(Icons.person_add),
                      label: Text(
                        context.tr('addContactsFromDevice'),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      onPressed: () async {
                        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SelectContactsPage()));
                        final count = await LocalDatabase().getContactsCount();
                        if (!mounted) return;
                        if (count > 0) {
                          Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AddWorkDayPage()));
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white70,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () {
                        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AddWorkDayPage()));
                      },
                      child: Text(context.tr('skipWithoutContacts')),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
