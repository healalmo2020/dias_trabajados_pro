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
      appBar: AppBar(title: Text(context.tr('welcome'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.person_search, size: 72, color: Colors.blueAccent),
                  const SizedBox(height: 16),
                  Text(context.tr('addContacts'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(context.tr('noContactsFound'), textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.person_add),
                    label: Text(context.tr('addContactsFromDevice')),
                    onPressed: () async {
                      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SelectContactsPage()));
                      final count = await LocalDatabase().getContactsCount();
                      if (!mounted) return;
                      if (count > 0) {
                        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AddWorkDayPage()));
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AddWorkDayPage()));
                    },
                    child: Text(context.tr('skipWithoutContacts')),
                  )
                ],
              ),
            ),
    );
  }
}
