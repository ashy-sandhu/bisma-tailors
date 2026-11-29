class CustomerModel {
  final int? id;
  final String uuid;
  final String name;
  final String phone;
  final String? alternatePhone;
  final String? address;
  final int isSynced;
  final DateTime createdAt;

  CustomerModel({
    this.id,
    required this.uuid,
    required this.name,
    required this.phone,
    this.alternatePhone,
    this.address,
    this.isSynced = 0,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'uuid': uuid,
      'name': name,
      'phone': phone,
      'alternate_phone': alternatePhone,
      'address': address,
      'is_synced': isSynced,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory CustomerModel.fromMap(Map<String, dynamic> map) {
    return CustomerModel(
      id: map['id'] as int?,
      uuid: map['uuid'] as String,
      name: map['name'] as String,
      phone: map['phone'] as String,
      alternatePhone: map['alternate_phone'] as String?,
      address: map['address'] as String?,
      isSynced: (map['is_synced'] as int?) ?? 0,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  CustomerModel copyWith({
    int? id,
    String? uuid,
    String? name,
    String? phone,
    String? alternatePhone,
    String? address,
    int? isSynced,
    DateTime? createdAt,
  }) {
    return CustomerModel(
      id: id ?? this.id,
      uuid: uuid ?? this.uuid,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      alternatePhone: alternatePhone ?? this.alternatePhone,
      address: address ?? this.address,
      isSynced: isSynced ?? this.isSynced,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

