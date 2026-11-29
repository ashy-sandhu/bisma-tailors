class OrderExtraModel {
  final int? id;
  final int? orderId;
  final String itemName; // e.g. "Fancy Buttons", "Embroidery", "Urgent Stitching"
  final double price;

  OrderExtraModel({
    this.id,
    this.orderId,
    required this.itemName,
    required this.price,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'order_id': orderId,
      'item_name': itemName,
      'price': price,
    };
  }

  factory OrderExtraModel.fromMap(Map<String, dynamic> map) {
    return OrderExtraModel(
      id: map['id'] as int?,
      orderId: map['order_id'] as int?,
      itemName: map['item_name'] as String,
      price: (map['price'] as num).toDouble(),
    );
  }

  OrderExtraModel copyWith({
    int? id,
    int? orderId,
    String? itemName,
    double? price,
  }) {
    return OrderExtraModel(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      itemName: itemName ?? this.itemName,
      price: price ?? this.price,
    );
  }
}

