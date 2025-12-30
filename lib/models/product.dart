import 'package:cloud_firestore/cloud_firestore.dart';

enum ProductCategory {
  bags,
  shoes,
  accessories
}

enum ProductCondition {
  brandNew,
  used,
  refurbished
}

class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final ProductCategory category;
  final ProductCondition condition;
  final List<String> imageUrls;
  final List<String> sizes;
  final List<String> colors;
  final String brand;
  final int stockQuantity;
  final double rating;
  final int reviewCount;
  final bool isAvailable;
  final DateTime createdAt;
  final DateTime updatedAt;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.category,
    required this.condition,
    required this.imageUrls,
    required this.sizes,
    required this.colors,
    required this.brand,
    required this.stockQuantity,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.isAvailable = true,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Product.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Product(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      price: (data['price'] ?? 0).toDouble(),
      category: ProductCategory.values.firstWhere(
        (e) => e.toString().split('.').last == data['category'],
        orElse: () => ProductCategory.bags,
      ),
      condition: ProductCondition.values.firstWhere(
        (e) => e.toString().split('.').last == data['condition'],
        orElse: () => ProductCondition.brandNew,
      ),
      imageUrls: List<String>.from(data['imageUrls'] ?? []),
      sizes: List<String>.from(data['sizes'] ?? []),
      colors: List<String>.from(data['colors'] ?? []),
      brand: data['brand'] ?? '',
      stockQuantity: data['stockQuantity'] ?? 0,
      rating: (data['rating'] ?? 0).toDouble(),
      reviewCount: data['reviewCount'] ?? 0,
      isAvailable: data['isAvailable'] ?? true,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'category': category.toString().split('.').last,
      'condition': condition.toString().split('.').last,
      'imageUrls': imageUrls,
      'sizes': sizes,
      'colors': colors,
      'brand': brand,
      'stockQuantity': stockQuantity,
      'rating': rating,
      'reviewCount': reviewCount,
      'isAvailable': isAvailable,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  Product copyWith({
    String? id,
    String? name,
    String? description,
    double? price,
    ProductCategory? category,
    ProductCondition? condition,
    List<String>? imageUrls,
    List<String>? sizes,
    List<String>? colors,
    String? brand,
    int? stockQuantity,
    double? rating,
    int? reviewCount,
    bool? isAvailable,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      category: category ?? this.category,
      condition: condition ?? this.condition,
      imageUrls: imageUrls ?? this.imageUrls,
      sizes: sizes ?? this.sizes,
      colors: colors ?? this.colors,
      brand: brand ?? this.brand,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      isAvailable: isAvailable ?? this.isAvailable,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  bool get isInStock => stockQuantity > 0;

  String get categoryDisplayName {
    switch (category) {
      case ProductCategory.bags:
        return 'Bags';
      case ProductCategory.shoes:
        return 'Shoes';
      case ProductCategory.accessories:
        return 'Accessories';
    }
  }

  String get conditionDisplayName {
    switch (condition) {
      case ProductCondition.brandNew:
        return 'New';
      case ProductCondition.used:
        return 'Used';
      case ProductCondition.refurbished:
        return 'Refurbished';
    }
  }
}
