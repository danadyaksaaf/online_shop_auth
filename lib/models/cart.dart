import 'package:cloud_firestore/cloud_firestore.dart';
import 'product.dart';

class CartItem {
  final String id;
  final String productId;
  final String productName;
  final String productImageUrl;
  final double price;
  final int quantity;
  final String? selectedSize;
  final String? selectedColor;
  final String? brand;
  final DateTime addedAt;

  CartItem({
    required this.id,
    required this.productId,
    required this.productName,
    required this.productImageUrl,
    required this.price,
    required this.quantity,
    this.selectedSize,
    this.selectedColor,
    this.brand,
    required this.addedAt,
  });

  factory CartItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CartItem(
      id: doc.id,
      productId: data['productId'] ?? '',
      productName: data['productName'] ?? '',
      productImageUrl: data['productImageUrl'] ?? '',
      price: (data['price'] ?? 0).toDouble(),
      quantity: data['quantity'] ?? 1,
      selectedSize: data['selectedSize'],
      selectedColor: data['selectedColor'],
      brand: data['brand'],
      addedAt: (data['addedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'productId': productId,
      'productName': productName,
      'productImageUrl': productImageUrl,
      'price': price,
      'quantity': quantity,
      'selectedSize': selectedSize,
      'selectedColor': selectedColor,
      'brand': brand,
      'addedAt': Timestamp.fromDate(addedAt),
    };
  }

  CartItem copyWith({
    String? id,
    String? productId,
    String? productName,
    String? productImageUrl,
    double? price,
    int? quantity,
    String? selectedSize,
    String? selectedColor,
    String? brand,
    DateTime? addedAt,
  }) {
    return CartItem(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      productImageUrl: productImageUrl ?? this.productImageUrl,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      selectedSize: selectedSize ?? this.selectedSize,
      selectedColor: selectedColor ?? this.selectedColor,
      brand: brand ?? this.brand,
      addedAt: addedAt ?? this.addedAt,
    );
  }

  double get subtotal => price * quantity;
}

class Cart {
  final String id;
  final String userId;
  final List<CartItem> items;
  final DateTime createdAt;
  final DateTime updatedAt;

  Cart({
    required this.id,
    required this.userId,
    required this.items,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Cart.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final itemsData = data['items'] as List<dynamic>? ?? [];
    final items = itemsData.map((item) {
      return CartItem(
        id: item['productId'] ?? '',
        productId: item['productId'] ?? '',
        productName: item['productName'] ?? '',
        productImageUrl: item['productImageUrl'] ?? '',
        price: (item['price'] ?? 0).toDouble(),
        quantity: item['quantity'] ?? 1,
        selectedSize: item['selectedSize'],
        selectedColor: item['selectedColor'],
        brand: item['brand'],
        addedAt: item['addedAt'] != null ? 
            (item['addedAt'] as Timestamp).toDate() : DateTime.now(),
      );
    }).toList();

    return Cart(
      id: doc.id,
      userId: data['userId'] ?? '',
      items: items,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'items': items.map((item) => item.toFirestore()).toList(),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  Cart copyWith({
    String? id,
    String? userId,
    List<CartItem>? items,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Cart(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      items: items ?? this.items,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  double get subtotal => items.fold(0.0, (sum, item) => sum + item.subtotal);
  
  int get totalItems => items.fold(0, (sum, item) => sum + item.quantity);
  
  bool get isEmpty => items.isEmpty;
  
  bool get isNotEmpty => items.isNotEmpty;

  CartItem? getItemByProductId(String productId) {
    try {
      return items.firstWhere((item) => item.productId == productId);
    } catch (e) {
      return null;
    }
  }

  bool hasItem(String productId) {
    return items.any((item) => item.productId == productId);
  }

  void addItem(CartItem newItem) {
    final existingIndex = items.indexWhere((item) => 
        item.productId == newItem.productId &&
        item.selectedSize == newItem.selectedSize &&
        item.selectedColor == newItem.selectedColor);

    if (existingIndex != -1) {
      // Update existing item quantity
      items[existingIndex] = items[existingIndex].copyWith(
        quantity: items[existingIndex].quantity + newItem.quantity,
      );
    } else {
      // Add new item
      items.add(newItem);
    }
  }

  void removeItem(String productId, {String? size, String? color}) {
    items.removeWhere((item) => 
        item.productId == productId &&
        (size == null || item.selectedSize == size) &&
        (color == null || item.selectedColor == color));
  }

  void updateItemQuantity(String productId, int newQuantity, {String? size, String? color}) {
    if (newQuantity <= 0) {
      removeItem(productId, size: size, color: color);
      return;
    }

    final itemIndex = items.indexWhere((item) => 
        item.productId == productId &&
        (size == null || item.selectedSize == size) &&
        (color == null || item.selectedColor == color));

    if (itemIndex != -1) {
      items[itemIndex] = items[itemIndex].copyWith(quantity: newQuantity);
    }
  }

  void clear() {
    items.clear();
  }
}
