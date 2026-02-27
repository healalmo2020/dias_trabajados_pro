import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../work_days/data/work_days_repository.dart';
import '../../work_days/domain/work_day_model.dart';
import '../../contacts/presentation/pick_contact_page.dart';
import 'work_day_list_page.dart';
import '../../contacts/data/contacts_repository.dart';
import '../../contacts/domain/contact_model.dart';
import '../../../core/utils/date_utils.dart';

class AddWorkDayPage extends StatefulWidget {
  final WorkDayModel? workDay;
  const AddWorkDayPage({super.key, this.workDay});

  @override
  State<AddWorkDayPage> createState() => _AddWorkDayPageState();
}

class _AddWorkDayPageState extends State<AddWorkDayPage> {
  final _formKey = GlobalKey<FormState>();
  final _uuid = const Uuid();
  DateTime _date = DateTime.now();
  String _type = 'sin_carro';
  bool _half = false;
  double _amount = 300.0;
  String? _id;
  String? _contactId;
  String? _contactName;
  final repo = WorkDaysRepositoryImpl();
  final _contactsRepo = ContactsRepositoryImpl();
  late TextEditingController _amountController;

  @override
  void initState() {
    super.initState();
    final w = widget.workDay;
    if (w != null) {
      _id = w.id;
      _date = w.date;
      _type = w.type;
      _half = w.isHalfDay;
      _amount = w.amount;
      
      _contactId = w.contactId;
      if (_contactId != null) {
        _loadContactName(_contactId!);
      }
    } else {
      // new day: try to prefill from most recent work day contact
      _loadLastContact();
    }
    _amountController = TextEditingController(text: _amount.toStringAsFixed(0));
  }

  Future<void> _loadContactName(String id) async {
    final res = await _contactsRepo.getContacts();
    res.fold((l) => null, (list) {
      final found = list.where((c) => c.id == id).toList();
      if (found.isNotEmpty && mounted) {
        setState(() => _contactName = found.first.displayName);
      }
    });
  }

  Future<void> _loadLastContact() async {
    final res = await repo.getLatestWorkDay();
    res.fold((l) => null, (day) {
      if (day != null && day.contactId != null) {
        _contactId = day.contactId;
        _loadContactName(_contactId!);
      }
    });
  }

  void _updateAmountForTypeAndHalf() {
    // For production the amount stays editable and half-day is disabled
    if (_type == 'produccion') {
      _half = false;
      return;
    }
    if (_type == 'con_carro') {
      _amount = _half ? 200.0 : 350.0;
    } else if (_type == 'sin_carro') {
      _amount = _half ? 150.0 : 300.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.workDay == null ? 'Agregar Día' : 'Editar Día')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    children: [
                      ListTile(
                        title: const Text('Fecha'),
                        subtitle: Text(formatShortDate(_date.toLocal())),
                        onTap: () async {
                          final d = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2000), lastDate: DateTime(2100));
                          if (d != null) setState(() => _date = d);
                        },
                        leading: const Icon(Icons.calendar_today),
                      ),
                      const Divider(),
                      ListTile(
                        title: const Text('Contacto'),
                        subtitle: Text(_contactName ?? 'Ninguno'),
                        trailing: IconButton(
                          icon: const Icon(Icons.chevron_right),
                          onPressed: () async {
                            final selected = await Navigator.of(context).push<ContactModel?>(
                              MaterialPageRoute(builder: (_) => const PickContactPage()),
                            );
                            if (selected != null) {
                              setState(() {
                                _contactId = selected.id;
                                _contactName = selected.displayName;
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    children: [
                      DropdownButtonFormField<String>(
                        value: _type,
                        items: const [
                          DropdownMenuItem(value: 'con_carro', child: Text('Con carro (350)')),
                          DropdownMenuItem(value: 'sin_carro', child: Text('Dia Regular (300)')),
                          DropdownMenuItem(value: 'produccion', child: Text('Editar valor(editable)')),
                        ],
                        onChanged: (v) {
                          if (v == null) return;
                          setState(() {
                            _type = v;
                            // adjust amount based on new type and half-day state
                            _updateAmountForTypeAndHalf();
                            _amountController.text = _amount.toStringAsFixed(0);
                          });
                        },
                        decoration: const InputDecoration(labelText: 'Tipo de trabajo'),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _amountController,
                        decoration: const InputDecoration(labelText: 'Monto'),
                        keyboardType: TextInputType.number,
                        onTap: () {
                          _amountController.selection = TextSelection(baseOffset: 0, extentOffset: _amountController.text.length);
                        },
                        onSaved: (v) => _amount = double.tryParse(v ?? '') ?? _amount,
                      ),
                      SwitchListTile(
                        title: const Text('Medio día'),
                        subtitle: _type == 'produccion' ? const Text('No disponible para producción') : null,
                        value: _half,
                        onChanged: _type == 'produccion'
                            ? null
                            : (v) => setState(() {
                                  _half = v;
                                  _updateAmountForTypeAndHalf();
                                  _amountController.text = _amount.toStringAsFixed(0);
                                }),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    _formKey.currentState?.save();
                    final id = _id ?? _uuid.v4();
                    final work = WorkDayModel(
                      id: id,
                      contactId: _contactId,
                      date: _date,
                      type: _type,
                      amount: _amount,
                      isHalfDay: _half,
                      notes: null,
                    );
                      // prevent duplicate dates across contacts
                      final exists = await repo.existsWorkDayOnDate(_date, excludeId: _id);
                      if (exists) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ya existe un día registrado en esa fecha')));
                        return;
                      }

                      final res = widget.workDay == null ? await repo.addWorkDay(work) : await repo.updateWorkDay(work);
                      res.fold((l) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error guardando')));
                      }, (r) async {
                        if (!mounted) return;
                        // Replace entire navigation stack with the WorkDayListPage to avoid
                        // returning to onboarding/contacts prompt.
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(builder: (_) => const WorkDayListPage()),
                          (route) => false,
                        );
                      });
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12.0),
                    child: Text('Guardar', style: TextStyle(fontSize: 16)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.shade300,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const WorkDayListPage()),
                      (route) => false,
                    );
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12.0),
                    child: Text('Cancelar', style: TextStyle(fontSize: 16)),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
