import 'order_extra_model.dart';
import 'fabric_photo_model.dart';
import 'measurement_model.dart';

class OrderStatus {
  static const String received = 'Received';
  static const String cutting = 'Cutting';
  static const String stitching = 'In Stitching';
  static const String ready = 'Ready for Pickup';
  static const String delivered = 'Delivered';

  static const List<String> all = [
    received,
    cutting,
    stitching,
    ready,
    delivered,
  ];
}

class OrderModel {
  final int? id;
  final String uuid;
  final String slipNumber; // e.g. "BT-1001"
  final int customerId;
  final String customerName;
  final String customerPhone;
  
  // Suit specifications
  final int suitQuantity;
  final double ratePerSuit;
  final String suitType; // Shalwar Kameez, Kurta, etc.
  final String collarStyle; // Ban, Half Ban, Shirt
  final String cuffStyle; // Single, Double, Cut
  final String pocketStyle; // Front, Side, Secret
  final String damanStyle; // Round, Square
  final String stitchType; // Single Silai, Double Silai, Tirpai, Gum Silai
  final String orderSource; // 'mall' or 'outside'
  final bool isUrgent;
  final String? specialInstructions;
  
  // Financial breakdown
  final double baseAmount; // suitQuantity * ratePerSuit
  final double extraAmount; // sum of extra add-ons
  final double totalAmount; // baseAmount + extraAmount
  final double advancePaid;
  final double balanceAmount; // totalAmount - advancePaid
  
  // Dates & Status
  final DateTime bookingDate;
  final DateTime deliveryDate;
  final String status;
  final DateTime? deliveredAt;
  final int isSynced;

  // Attached data (optional / loaded with ticket)
  final List<OrderExtraModel> extras;
  final List<FabricPhotoModel> photos;
  final MeasurementModel? measurementSnapshot;

  OrderModel({
    this.id,
    required this.uuid,
    required this.slipNumber,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    this.suitQuantity = 1,
    required this.ratePerSuit,
    this.suitType = 'Shalwar Kameez',
    this.collarStyle = 'Ban',
    this.cuffStyle = 'Cut Cuff',
    this.pocketStyle = '1 Front, 1 Side',
    this.damanStyle = 'Gol (Round)',
    this.stitchType = 'Single Silai',
    this.orderSource = 'mall',
    this.isUrgent = false,
    this.specialInstructions,
    double? baseAmount,
    double? extraAmount,
    double? totalAmount,
    this.advancePaid = 0.0,
    double? balanceAmount,
    DateTime? bookingDate,
    required this.deliveryDate,
    this.status = OrderStatus.received,
    this.deliveredAt,
    this.isSynced = 0,
    this.extras = const [],
    this.photos = const [],
    this.measurementSnapshot,
  })  : bookingDate = bookingDate ?? DateTime.now(),
        baseAmount = baseAmount ?? (suitQuantity * ratePerSuit),
        extraAmount = (extraAmount != null && extraAmount > 0)
            ? extraAmount
            : (extras.isNotEmpty ? extras.fold<double>(0.0, (s, e) => s + e.price) : (extraAmount ?? 0.0)),
        totalAmount = ((totalAmount != null &&
                    totalAmount >=
                        ((baseAmount ?? (suitQuantity * ratePerSuit)) +
                            ((extraAmount != null && extraAmount > 0)
                                ? extraAmount
                                : (extras.isNotEmpty ? extras.fold<double>(0.0, (s, e) => s + e.price) : (extraAmount ?? 0.0)))))
                ? totalAmount
                : ((baseAmount ?? (suitQuantity * ratePerSuit)) +
                    ((extraAmount != null && extraAmount > 0)
                        ? extraAmount
                        : (extras.isNotEmpty ? extras.fold<double>(0.0, (s, e) => s + e.price) : (extraAmount ?? 0.0))))),
        balanceAmount = (balanceAmount != null &&
                balanceAmount ==
                    (((totalAmount != null &&
                                    totalAmount >=
                                        ((baseAmount ?? (suitQuantity * ratePerSuit)) +
                                            ((extraAmount != null && extraAmount > 0)
                                                ? extraAmount
                                                : (extras.isNotEmpty ? extras.fold<double>(0.0, (s, e) => s + e.price) : (extraAmount ?? 0.0)))))
                            ? totalAmount
                            : ((baseAmount ?? (suitQuantity * ratePerSuit)) +
                                ((extraAmount != null && extraAmount > 0)
                                    ? extraAmount
                                    : (extras.isNotEmpty ? extras.fold<double>(0.0, (s, e) => s + e.price) : (extraAmount ?? 0.0))))) -
                        advancePaid))
            ? balanceAmount
            : ((((totalAmount != null &&
                                totalAmount >=
                                    ((baseAmount ?? (suitQuantity * ratePerSuit)) +
                                        ((extraAmount != null && extraAmount > 0)
                                            ? extraAmount
                                            : (extras.isNotEmpty ? extras.fold<double>(0.0, (s, e) => s + e.price) : (extraAmount ?? 0.0)))))
                        ? totalAmount
                        : ((baseAmount ?? (suitQuantity * ratePerSuit)) +
                            ((extraAmount != null && extraAmount > 0)
                                ? extraAmount
                                : (extras.isNotEmpty ? extras.fold<double>(0.0, (s, e) => s + e.price) : (extraAmount ?? 0.0))))) -
                    advancePaid));

  bool get isFullyPaid => balanceAmount <= 0.0;
  
  bool get isDueToday {
    final now = DateTime.now();
    return deliveryDate.year == now.year &&
        deliveryDate.month == now.month &&
        deliveryDate.day == now.day &&
        status != OrderStatus.delivered;
  }

  bool get isOverdue {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(deliveryDate.year, deliveryDate.month, deliveryDate.day);
    return due.isBefore(today) && status != OrderStatus.delivered;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'uuid': uuid,
      'slip_number': slipNumber,
      'customer_id': customerId,
      'customer_name': customerName,
      'customer_phone': customerPhone,
      'suit_quantity': suitQuantity,
      'rate_per_suit': ratePerSuit,
      'suit_type': suitType,
      'collar_style': collarStyle,
      'cuff_style': cuffStyle,
      'pocket_style': pocketStyle,
      'daman_style': damanStyle,
      'stitch_type': stitchType,
      'order_source': orderSource,
      'is_urgent': isUrgent ? 1 : 0,
      'special_instructions': specialInstructions,
      'base_amount': baseAmount,
      'extra_amount': extraAmount,
      'total_amount': totalAmount,
      'advance_paid': advancePaid,
      'balance_amount': balanceAmount,
      'booking_date': bookingDate.toIso8601String(),
      'delivery_date': deliveryDate.toIso8601String(),
      'status': status,
      'delivered_at': deliveredAt?.toIso8601String(),
      'is_synced': isSynced,
    };
  }

  factory OrderModel.fromMap(Map<String, dynamic> map, {
    List<OrderExtraModel> extras = const [],
    List<FabricPhotoModel> photos = const [],
    MeasurementModel? measurementSnapshot,
  }) {
    final qty = (map['suit_quantity'] as int?) ?? 1;
    final rate = (map['rate_per_suit'] as num).toDouble();
    final base = (map['base_amount'] as num?)?.toDouble() ?? (qty * rate);

    double extra = (map['extra_amount'] as num?)?.toDouble() ?? 0.0;
    if (extras.isNotEmpty) {
      final sumExtras = extras.fold<double>(0.0, (s, e) => s + e.price);
      if (sumExtras > 0) extra = sumExtras;
    }

    final totalFromMap = (map['total_amount'] as num?)?.toDouble();
    final calculatedTotal = base + extra;
    final total = (totalFromMap != null && totalFromMap >= calculatedTotal)
        ? totalFromMap
        : calculatedTotal;

    final advance = (map['advance_paid'] as num?)?.toDouble() ?? 0.0;
    final balance = (map['balance_amount'] as num?)?.toDouble() ?? (total - advance);

    return OrderModel(
      id: map['id'] as int?,
      uuid: map['uuid'] as String,
      slipNumber: map['slip_number'] as String,
      customerId: map['customer_id'] as int,
      customerName: (map['customer_name'] as String?) ?? '',
      customerPhone: (map['customer_phone'] as String?) ?? '',
      suitQuantity: qty,
      ratePerSuit: rate,
      suitType: (map['suit_type'] as String?) ?? 'Shalwar Kameez',
      collarStyle: (map['collar_style'] as String?) ?? 'Ban',
      cuffStyle: (map['cuff_style'] as String?) ?? 'Cut Cuff',
      pocketStyle: (map['pocket_style'] as String?) ?? '1 Front, 1 Side',
      damanStyle: (map['daman_style'] as String?) ?? 'Gol (Round)',
      stitchType: (map['stitch_type'] as String?) ?? 'Single Silai',
      orderSource: (map['order_source'] as String?) ?? 'mall',
      isUrgent: ((map['is_urgent'] is bool) ? (map['is_urgent'] as bool) : (map['is_urgent'] as int? ?? 0) == 1),
      specialInstructions: map['special_instructions'] as String?,
      baseAmount: base,
      extraAmount: extra,
      totalAmount: total,
      advancePaid: advance,
      balanceAmount: balance,
      bookingDate: DateTime.parse(map['booking_date'] as String),
      deliveryDate: DateTime.parse(map['delivery_date'] as String),
      status: (map['status'] as String?) ?? OrderStatus.received,
      deliveredAt: map['delivered_at'] != null ? DateTime.parse(map['delivered_at'] as String) : null,
      isSynced: (map['is_synced'] as int?) ?? 0,
      extras: extras,
      photos: photos,
      measurementSnapshot: measurementSnapshot,
    );
  }

  OrderModel copyWith({
    int? id,
    String? uuid,
    String? slipNumber,
    int? customerId,
    String? customerName,
    String? customerPhone,
    int? suitQuantity,
    double? ratePerSuit,
    String? suitType,
    String? collarStyle,
    String? cuffStyle,
    String? pocketStyle,
    String? damanStyle,
    String? stitchType,
    String? orderSource,
    bool? isUrgent,
    String? specialInstructions,
    double? baseAmount,
    double? extraAmount,
    double? totalAmount,
    double? advancePaid,
    double? balanceAmount,
    DateTime? bookingDate,
    DateTime? deliveryDate,
    String? status,
    DateTime? deliveredAt,
    int? isSynced,
    List<OrderExtraModel>? extras,
    List<FabricPhotoModel>? photos,
    MeasurementModel? measurementSnapshot,
  }) {
    return OrderModel(
      id: id ?? this.id,
      uuid: uuid ?? this.uuid,
      slipNumber: slipNumber ?? this.slipNumber,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      suitQuantity: suitQuantity ?? this.suitQuantity,
      ratePerSuit: ratePerSuit ?? this.ratePerSuit,
      suitType: suitType ?? this.suitType,
      collarStyle: collarStyle ?? this.collarStyle,
      cuffStyle: cuffStyle ?? this.cuffStyle,
      pocketStyle: pocketStyle ?? this.pocketStyle,
      damanStyle: damanStyle ?? this.damanStyle,
      stitchType: stitchType ?? this.stitchType,
      orderSource: orderSource ?? this.orderSource,
      isUrgent: isUrgent ?? this.isUrgent,
      specialInstructions: specialInstructions ?? this.specialInstructions,
      baseAmount: baseAmount ?? this.baseAmount,
      extraAmount: extraAmount ?? this.extraAmount,
      totalAmount: totalAmount ?? this.totalAmount,
      advancePaid: advancePaid ?? this.advancePaid,
      balanceAmount: balanceAmount ?? this.balanceAmount,
      bookingDate: bookingDate ?? this.bookingDate,
      deliveryDate: deliveryDate ?? this.deliveryDate,
      status: status ?? this.status,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      isSynced: isSynced ?? this.isSynced,
      extras: extras ?? this.extras,
      photos: photos ?? this.photos,
      measurementSnapshot: measurementSnapshot ?? this.measurementSnapshot,
    );
  }
}

