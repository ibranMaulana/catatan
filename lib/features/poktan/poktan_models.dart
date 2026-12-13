class Poktan {
  const Poktan({
    this.id,
    required this.name,
    this.hamlet = '',
    this.village = '',
    this.district = '',
    this.regency = '',
    this.contactName = '',
    this.phone = '',
    this.deliveryLocation = '',
    this.description = '',
    this.recordState = 'active',
    this.createdAt,
    this.updatedAt,
  });

  final int? id;
  final String name;
  final String hamlet;
  final String village;
  final String district;
  final String regency;
  final String contactName;
  final String phone;
  final String deliveryLocation;
  final String description;
  final String recordState;
  final String? createdAt;
  final String? updatedAt;

  factory Poktan.fromMap(Map<String, Object?> map) {
    return Poktan(
      id: map['id'] as int,
      name: map['name'] as String,
      hamlet: map['hamlet'] as String,
      village: map['village'] as String,
      district: map['district'] as String,
      regency: map['regency'] as String,
      contactName: map['contact_name'] as String,
      phone: map['phone'] as String,
      deliveryLocation: map['delivery_location'] as String,
      description: map['description'] as String,
      recordState: map['record_state'] as String,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
    );
  }
}

class PoktanReport {
  const PoktanReport({
    this.id,
    required this.poktanId,
    required this.reportDate,
    required this.quantity,
    required this.unit,
    required this.deliveryLocation,
    required this.additionalNote,
    required this.groupName,
    required this.hamlet,
    required this.village,
    required this.district,
    required this.regency,
    required this.contactName,
    required this.phone,
  });

  final int? id;
  final int? poktanId;
  final String reportDate;
  final int quantity;
  final String unit;
  final String deliveryLocation;
  final String additionalNote;
  final String groupName;
  final String hamlet;
  final String village;
  final String district;
  final String regency;
  final String contactName;
  final String phone;

  factory PoktanReport.fromMap(Map<String, Object?> map) {
    return PoktanReport(
      id: map['id'] as int,
      poktanId: map['poktan_id'] as int?,
      reportDate: map['report_date'] as String,
      quantity: map['quantity'] as int,
      unit: map['unit'] as String,
      deliveryLocation: map['delivery_location'] as String,
      additionalNote: map['additional_note'] as String,
      groupName: map['group_name_snapshot'] as String,
      hamlet: map['hamlet_snapshot'] as String,
      village: map['village_snapshot'] as String,
      district: map['district_snapshot'] as String,
      regency: map['regency_snapshot'] as String,
      contactName: map['contact_name_snapshot'] as String,
      phone: map['phone_snapshot'] as String,
    );
  }
}
