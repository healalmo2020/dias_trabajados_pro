import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../../core/widgets/main_bottom_nav.dart';
import '../../work_days/data/work_days_repository.dart';
import '../../work_days/domain/work_day_model.dart';
import '../../contacts/presentation/pick_contact_page.dart';
import 'work_day_list_page.dart';
import 'history_page.dart';
import '../../statistics/presentation/statistics_page.dart';
import '../../settings/presentation/settings_page.dart';
import '../../contacts/data/contacts_repository.dart';
import '../../contacts/domain/contact_model.dart';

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
  bool _showAdvanced = false;
  bool _showWorkDayType = true;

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

  void _setBaseType(String type) {
    setState(() {
      _type = type;
      _half = false;
      _updateAmountForTypeAndHalf();
      _amountController.text = _amount.toStringAsFixed(0);
    });
  }

  void _onNavTap(int index) {
    if (index == 0) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const WorkDayListPage()),
        (route) => false,
      );
      return;
    }
    if (index == 1) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const StatisticsPage()));
      return;
    }
    if (index == 2) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const WorkDayHistoryPage()));
      return;
    }
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const SettingsPage()));
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _pickContact() async {
    final selected = await Navigator.of(context).push<ContactModel?>(
      MaterialPageRoute(builder: (_) => const PickContactPage()),
    );
    if (selected != null) {
      setState(() {
        _contactId = selected.id;
        _contactName = selected.displayName;
      });
    }
  }

  String _formatLongDate(DateTime date) {
    const months = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Future<void> _save() async {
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
    final exists = await repo.existsWorkDayOnDate(_date, excludeId: _id);
    if (exists) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ya existe un día registrado en esa fecha')),
      );
      return;
    }

    final res = widget.workDay == null ? await repo.addWorkDay(work) : await repo.updateWorkDay(work);
    if (!mounted) return;
    res.fold(
      (l) => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error guardando'))),
      (r) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const WorkDayListPage()),
          (route) => false,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF05071C),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
            children: [
              const Text(
                'Control de Jornadas',
                style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              const Divider(color: Color(0xFF262A4E), height: 1),
              const SizedBox(height: 18),
              _TopPickerTile(
                icon: Icons.person,
                title: 'Seleccionar Cliente',
                value: _contactName ?? 'Seleccionar Cliente',
                onTap: _pickContact,
              ),
              const SizedBox(height: 12),
              _TopPickerTile(
                icon: Icons.calendar_month,
                title: 'Fecha',
                value: _formatLongDate(_date.toLocal()),
                onTap: _pickDate,
              ),
              const SizedBox(height: 18),
              const Text(
                'Tipo de Trabajo',
                style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _WorkTypeCard(
                      icon: Icons.directions_car,
                      title: 'Con Carro',
                      amount: '\$350',
                      selected: _type == 'con_carro',
                      enabled: !_showAdvanced,
                      onTap: () => _setBaseType('con_carro'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _WorkTypeCard(
                      icon: Icons.directions_walk,
                      title: 'Sin Carro',
                      amount: '\$300',
                      selected: _type == 'sin_carro',
                      enabled: !_showAdvanced,
                      onTap: () => _setBaseType('sin_carro'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: () => setState(() => _showWorkDayType = !_showWorkDayType),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Tipo de Jornada',
                      style: TextStyle(color: Colors.white70, fontSize: 17, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      _showWorkDayType ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                      color: Colors.white70,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (_showWorkDayType)
                Row(
                  children: [
                    Expanded(
                      child: _HalfDayButton(
                        text: 'Día Completo',
                        selected: _type != 'produccion' && !_half,
                        onTap: () {
                          if (_type == 'produccion') return;
                          setState(() {
                            _half = false;
                            _updateAmountForTypeAndHalf();
                            _amountController.text = _amount.toStringAsFixed(0);
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _HalfDayButton(
                        text: 'Medio Día',
                        selected: _type != 'produccion' && _half,
                        onTap: () {
                          if (_type == 'produccion') return;
                          setState(() {
                            _half = true;
                            _updateAmountForTypeAndHalf();
                            _amountController.text = _amount.toStringAsFixed(0);
                          });
                        },
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 18),
              InkWell(
                onTap: () => setState(() => _showAdvanced = !_showAdvanced),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Editar Valor',
                      style: TextStyle(color: Colors.white70, fontSize: 17, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      _showAdvanced ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                      color: Colors.white70,
                    ),
                  ],
                ),
              ),
              if (_showAdvanced) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF171734),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          setState(() {
                            _type = 'produccion';
                            _half = false;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                          decoration: BoxDecoration(
                            color: _type == 'produccion' ? const Color(0xFF5AA8FF) : const Color(0xFF323463),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: const [
                              Icon(Icons.construction, color: Colors.white, size: 32),
                              SizedBox(width: 14),
                              Text('Editar', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w500)),
                            ],
                          ),
                        ),
                      ),
                      if (_type == 'produccion') ...[
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _amountController,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            labelText: 'Monto Producción',
                            labelStyle: const TextStyle(color: Colors.white70),
                            filled: true,
                            fillColor: const Color(0xFF10122A),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          keyboardType: TextInputType.number,
                          onSaved: (v) => _amount = double.tryParse(v ?? '') ?? _amount,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF323463),
                        foregroundColor: Colors.white70,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        padding: const EdgeInsets.symmetric(vertical: 22),
                      ),
                      onPressed: () {
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(builder: (_) => const WorkDayListPage()),
                          (route) => false,
                        );
                      },
                      child: const Text('Cancelar', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 9,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF37C85A),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        padding: const EdgeInsets.symmetric(vertical: 22),
                      ),
                      onPressed: _save,
                      icon: const Icon(Icons.check, size: 26),
                      label: const Text('Guardar', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              )
            ],
          ),
        ),
      ),
      bottomNavigationBar: MainBottomNav(currentIndex: 0, onTap: _onNavTap),
    );
  }
}

class _TopPickerTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;

  const _TopPickerTile({required this.icon, required this.title, required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF171734),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF5AA8FF), size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white70, fontSize: 18)),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white54, size: 34),
          ],
        ),
      ),
    );
  }
}

class _WorkTypeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String amount;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  const _WorkTypeCard({
    required this.icon,
    required this.title,
    required this.amount,
    required this.selected,
    this.enabled = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 8),
        decoration: BoxDecoration(
          color: !enabled
              ? const Color(0xFF121428)
              : (selected ? const Color(0xFF5AA8FF) : const Color(0xFF171734)),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 32),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(amount, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

class _HalfDayButton extends StatelessWidget {
  final String text;
  final bool selected;
  final VoidCallback onTap;

  const _HalfDayButton({required this.text, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF5AA8FF) : const Color(0xFF323463),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(
          child: Text(
            text,
            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}
