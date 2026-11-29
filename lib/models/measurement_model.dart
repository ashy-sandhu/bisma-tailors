class MeasurementModel {
  final int? id;
  final String uuid;
  final int customerId;
  final String genderType; // 'Gents' or 'Ladies'
  
  // Traditional Tailor Measurements (in inches)
  final double? lambaai;        // Length
  final double? tera;           // Shoulder
  final double? chaati;         // Chest
  final double? kamar;          // Waist
  final double? ghaer;          // Daman
  final double? baazu;          // Sleeves
  final double? collarSize;     // Gala / Ban / Collar
  final double? cuffWidth;      // Cuff Width / Gol Cuff (2.5 or 3.0 or custom)
  final double? cuffLength;     // Cuff Length
  final double? shalwarLength;  // Shalwar / Trouser Length
  final double? shalwarWidth;   // Shalwar Width / Ghaer
  final double? paoncha;        // Bottom hem / Paoncha
  final double? asan;           // Crotch / Asan
  final String? banPatti;       // Ban Patti width / note
  final String? extraMeasurement; // Extra customizable field
  
  final String? customNotes;
  final int isSynced;
  final DateTime updatedAt;

  MeasurementModel({
    this.id,
    required this.uuid,
    required this.customerId,
    this.genderType = 'Gents',
    this.lambaai,
    this.tera,
    this.chaati,
    this.kamar,
    this.ghaer,
    this.baazu,
    this.collarSize,
    this.cuffWidth,
    this.cuffLength,
    this.shalwarLength,
    this.shalwarWidth,
    this.paoncha,
    this.asan,
    this.banPatti,
    this.extraMeasurement,
    this.customNotes,
    this.isSynced = 0,
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'uuid': uuid,
      'customer_id': customerId,
      'gender_type': genderType,
      'lambaai': lambaai,
      'tera': tera,
      'chaati': chaati,
      'kamar': kamar,
      'ghaer': ghaer,
      'baazu': baazu,
      'collar_size': collarSize,
      'cuff_width': cuffWidth,
      'cuff_length': cuffLength,
      'shalwar_length': shalwarLength,
      'shalwar_width': shalwarWidth,
      'paoncha': paoncha,
      'asan': asan,
      'ban_patti': banPatti,
      'extra_measurement': extraMeasurement,
      'custom_notes': customNotes,
      'is_synced': isSynced,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory MeasurementModel.fromMap(Map<String, dynamic> map) {
    return MeasurementModel(
      id: map['id'] as int?,
      uuid: map['uuid'] as String,
      customerId: map['customer_id'] as int,
      genderType: (map['gender_type'] as String?) ?? 'Gents',
      lambaai: (map['lambaai'] as num?)?.toDouble(),
      tera: (map['tera'] as num?)?.toDouble(),
      chaati: (map['chaati'] as num?)?.toDouble(),
      kamar: (map['kamar'] as num?)?.toDouble(),
      ghaer: (map['ghaer'] as num?)?.toDouble(),
      baazu: (map['baazu'] as num?)?.toDouble(),
      collarSize: (map['collar_size'] as num?)?.toDouble(),
      cuffWidth: (map['cuff_width'] as num?)?.toDouble(),
      cuffLength: (map['cuff_length'] as num?)?.toDouble(),
      shalwarLength: (map['shalwar_length'] as num?)?.toDouble(),
      shalwarWidth: (map['shalwar_width'] as num?)?.toDouble(),
      paoncha: (map['paoncha'] as num?)?.toDouble(),
      asan: (map['asan'] as num?)?.toDouble(),
      banPatti: map['ban_patti']?.toString(),
      extraMeasurement: map['extra_measurement']?.toString(),
      customNotes: map['custom_notes'] as String?,
      isSynced: (map['is_synced'] as int?) ?? 0,
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  MeasurementModel copyWith({
    int? id,
    String? uuid,
    int? customerId,
    String? genderType,
    double? lambaai,
    double? tera,
    double? chaati,
    double? kamar,
    double? ghaer,
    double? baazu,
    double? collarSize,
    double? cuffWidth,
    double? cuffLength,
    double? shalwarLength,
    double? shalwarWidth,
    double? paoncha,
    double? asan,
    String? banPatti,
    String? extraMeasurement,
    String? customNotes,
    int? isSynced,
    DateTime? updatedAt,
  }) {
    return MeasurementModel(
      id: id ?? this.id,
      uuid: uuid ?? this.uuid,
      customerId: customerId ?? this.customerId,
      genderType: genderType ?? this.genderType,
      lambaai: lambaai ?? this.lambaai,
      tera: tera ?? this.tera,
      chaati: chaati ?? this.chaati,
      kamar: kamar ?? this.kamar,
      ghaer: ghaer ?? this.ghaer,
      baazu: baazu ?? this.baazu,
      collarSize: collarSize ?? this.collarSize,
      cuffWidth: cuffWidth ?? this.cuffWidth,
      cuffLength: cuffLength ?? this.cuffLength,
      shalwarLength: shalwarLength ?? this.shalwarLength,
      shalwarWidth: shalwarWidth ?? this.shalwarWidth,
      paoncha: paoncha ?? this.paoncha,
      asan: asan ?? this.asan,
      banPatti: banPatti ?? this.banPatti,
      extraMeasurement: extraMeasurement ?? this.extraMeasurement,
      customNotes: customNotes ?? this.customNotes,
      isSynced: isSynced ?? this.isSynced,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

