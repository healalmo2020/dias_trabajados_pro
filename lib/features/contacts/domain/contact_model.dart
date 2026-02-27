class ContactModel {
  final String id;
  final String displayName;
  final String? phone;
  final String? lastModality;

  ContactModel({required this.id, required this.displayName, this.phone, this.lastModality});

  Map<String, dynamic> toMap() => {
        'id': id,
        'displayName': displayName,
        'phone': phone,
        'lastModality': lastModality,
      };

  factory ContactModel.fromMap(Map<String, dynamic> m) => ContactModel(
        id: m['id'] as String,
        displayName: m['displayName'] as String,
        phone: m['phone'] as String?,
        lastModality: m['lastModality'] as String?,
      );
}
