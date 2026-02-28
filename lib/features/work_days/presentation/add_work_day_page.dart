import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../../core/localization/app_localizations.dart';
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
  final String? presetContactId;
  final String? presetContactName;
  final bool lockContactSelection;

  const AddWorkDayPage({
    super.key,
    this.workDay,
    this.presetContactId,
    this.presetContactName,
    this.lockContactSelection = false,
  });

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
  late TextEditingController _detailsController;
  late FocusNode _amountFocusNode;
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
    } else if (widget.lockContactSelection && widget.presetContactId != null) {
      _contactId = widget.presetContactId;
      _contactName = widget.presetContactName;
      if (_contactName == null) {
        _loadContactName(_contactId!);
      }
    } else {
      // new day: try to prefill from most recent work day contact
      _loadLastContact();
    }
    _amountController = TextEditingController(text: _amount.toStringAsFixed(0));
    _detailsController = TextEditingController(text: w?.notes ?? '');
    _amountFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _amountFocusNode.dispose();
    _amountController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  /// Carga el nombre visible del contacto a partir de su identificador.
  Future<void> _loadContactName(String id) async {
    final res = await _contactsRepo.getContacts();
    res.fold((l) => null, (list) {
      final found = list.where((c) => c.id == id).toList();
      if (found.isNotEmpty && mounted) {
        setState(() => _contactName = found.first.displayName);
      }
    });
  }

  /// Precarga el último contacto usado al crear una nueva jornada.
  Future<void> _loadLastContact() async {
    final res = await repo.getLatestWorkDay();
    res.fold((l) => null, (day) {
      if (day != null && day.contactId != null) {
        _contactId = day.contactId;
        _loadContactName(_contactId!);
      }
    });
  }

  /// Recalcula monto base según tipo y modalidad de jornada.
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

  /// Define tipo base (con/sin carro) y sincroniza monto editable.
  void _setBaseType(String type) {
    setState(() {
      _type = type;
      _half = false;
      _updateAmountForTypeAndHalf();
      _amountController.text = _amount.toStringAsFixed(0);
    });
  }

  /// Maneja la navegación inferior desde la pantalla de alta/edición.
  void _onNavTap(int index) {
    switch (index) {
      case 0:
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const WorkDayListPage()),
          (route) => false,
        );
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
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const SettingsPage()));
        return;
      default:
        return;
    }
  }

  /// Abre selector nativo de fecha y actualiza el valor del formulario.
  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => _date = d);
  }

  /// Abre selector de contactos en modo selección para devolver un resultado.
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

  /// Formatea fecha completa para mostrarla en tarjetas superiores.
  String _formatLongDate(DateTime date) {
    const months = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  /// Enfoca el campo de monto y selecciona todo el contenido.
  void _focusAndSelectAmount() {
    _amountFocusNode.requestFocus();
    _amountController.selection = TextSelection(baseOffset: 0, extentOffset: _amountController.text.length);
  }

  /// Construye y persiste la jornada validando fecha duplicada.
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
      notes: _detailsController.text.trim().isEmpty ? null : _detailsController.text.trim(),
    );
    final exists = await repo.existsWorkDayOnDate(_date, excludeId: _id);
    if (exists) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('duplicateDate'))),
      );
      return;
    }

    final res = widget.workDay == null ? await repo.addWorkDay(work) : await repo.updateWorkDay(work);
    if (!mounted) return;
    res.fold(
      (l) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.tr('errorSaving')))),
      (r) {
        if (widget.lockContactSelection) {
          Navigator.of(context).pop();
          return;
        }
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
                title: context.tr('selectContact'),
                value: _contactName ?? context.tr('selectContact'),
                onTap: widget.lockContactSelection ? null : _pickContact,
              ),
              const SizedBox(height: 12),
              _TopPickerTile(
                icon: Icons.calendar_month,
                title: context.tr('date'),
                value: _formatLongDate(_date.toLocal()),
                onTap: _pickDate,
              ),
              const SizedBox(height: 18),
              if (!_showAdvanced) ...[
                Text(
                  context.tr('workType'),
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _WorkTypeCard(
                        icon: Icons.directions_car,
                        title: context.tr('withCar'),
                        amount: '\$350',
                        selected: _type == 'con_carro',
                        onTap: () => _setBaseType('con_carro'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _WorkTypeCard(
                        icon: Icons.directions_walk,
                        title: context.tr('withoutCar'),
                        amount: '\$300',
                        selected: _type == 'sin_carro',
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
                          text: context.tr('fullDay'),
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
                          text: context.tr('halfDay'),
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
              ],
              InkWell(
                onTap: () {
                  setState(() {
                    _showAdvanced = !_showAdvanced;
                    if (_showAdvanced) {
                      _type = 'produccion';
                      _half = false;
                    }
                  });
                  if (_showAdvanced) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted) return;
                      _focusAndSelectAmount();
                    });
                  }
                },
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
                      TextFormField(
                        controller: _amountController,
                        focusNode: _amountFocusNode,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: context.tr('productionAmount'),
                          labelStyle: const TextStyle(color: Colors.white70),
                          filled: true,
                          fillColor: const Color(0xFF10122A),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        keyboardType: TextInputType.number,
                        onTap: _focusAndSelectAmount,
                        onSaved: (v) => _amount = double.tryParse(v ?? '') ?? _amount,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _detailsController,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: context.tr('editedValueDetails'),
                          hintText: context.tr('editedValueDetailsHint'),
                          hintStyle: const TextStyle(color: Colors.white54),
                          labelStyle: const TextStyle(color: Colors.white70),
                          filled: true,
                          fillColor: const Color(0xFF10122A),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        maxLines: 3,
                        minLines: 2,
                        textInputAction: TextInputAction.newline,
                      ),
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
                      child: Text(context.tr('cancel'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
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
                      label: Text(context.tr('save'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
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
  final VoidCallback? onTap;

  const _TopPickerTile({required this.icon, required this.title, required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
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
            Icon(Icons.chevron_right, color: enabled ? Colors.white54 : Colors.white24, size: 34),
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
  final VoidCallback onTap;

  const _WorkTypeCard({
    required this.icon,
    required this.title,
    required this.amount,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF5AA8FF) : const Color(0xFF171734),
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
