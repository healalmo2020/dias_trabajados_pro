import 'package:flutter/material.dart';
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
      appBar: AppBar(title: const Text('Bienvenido')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.person_search, size: 72, color: Colors.blueAccent),
                  const SizedBox(height: 16),
                  const Text('Agregar contactos', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  const Text('No se han encontrado contactos guardados. Puedes agregarlos desde tu dispositivo para comenzar a registrar días asociados a personas.' , textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.person_add),
                    label: const Text('Agregar contactos desde dispositivo'),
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
                    child: const Text('Omitir y continuar sin contactos'),
                  )
                ],
              ),
            ),
    );
  }
}
