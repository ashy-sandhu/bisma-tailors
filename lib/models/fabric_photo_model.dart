class FabricPhotoModel {
  final int? id;
  final int? orderId;
  final String photoPath;
  final DateTime capturedAt;

  FabricPhotoModel({
    this.id,
    this.orderId,
    required this.photoPath,
    DateTime? capturedAt,
  }) : capturedAt = capturedAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'order_id': orderId,
      'photo_path': photoPath,
      'captured_at': capturedAt.toIso8601String(),
    };
  }

  factory FabricPhotoModel.fromMap(Map<String, dynamic> map) {
    return FabricPhotoModel(
      id: map['id'] as int?,
      orderId: map['order_id'] as int?,
      photoPath: map['photo_path'] as String,
      capturedAt: DateTime.parse(map['captured_at'] as String),
    );
  }
}

