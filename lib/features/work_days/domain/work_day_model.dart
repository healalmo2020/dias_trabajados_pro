class WorkDayModel {
  final String id;
  final String? contactId;
  final DateTime date;
  final String type; // 'con_carro', 'sin_carro', 'produccion'
  final double amount;
  final bool isHalfDay;
  final String? notes;

  WorkDayModel({
    required this.id,
    this.contactId,
    required this.date,
    required this.type,
    required this.amount,
    this.isHalfDay = false,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'contactId': contactId,
        'date': date.toIso8601String(),
        'type': type,
        'amount': amount,
        'isHalfDay': isHalfDay ? 1 : 0,
        'notes': notes,
      };

  factory WorkDayModel.fromMap(Map<String, dynamic> m) => WorkDayModel(
        id: m['id'] as String,
        contactId: m['contactId'] as String?,
        date: DateTime.parse(m['date'] as String),
        type: m['type'] as String,
        amount: (m['amount'] as num).toDouble(),
        isHalfDay: (m['isHalfDay'] as int) == 1,
        notes: m['notes'] as String?,
      );
}
