import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import '../models/product.dart';

class ProductService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  // Get all products
  Stream<List<Product>> getAllProducts() {
    return _firestore
        .collection('products')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Product.fromFirestore(doc))
            .toList());
  }

  // Get products by category
  Stream<List<Product>> getProductsByCategory(ProductCategory category) {
    return _firestore
        .collection('products')
        .where('category', isEqualTo: category.toString().split('.').last)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Product.fromFirestore(doc))
            .toList());
  }

  // Get product by ID
  Future<Product?> getProductById(String productId) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection('products')
          .doc(productId)
          .get();
      
      if (doc.exists) {
        return Product.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      print('Get product by ID error: $e');
      return null;
    }
  }

  // Search products
  Stream<List<Product>> searchProducts(String query) {
    return _firestore
        .collection('products')
        .where('name', isGreaterThanOrEqualTo: query)
        .where('name', isLessThanOrEqualTo: query + '\uf8ff')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Product.fromFirestore(doc))
            .toList());
  }

  // Filter products by price range
  Stream<List<Product>> getProductsByPriceRange(double minPrice, double maxPrice) {
    return _firestore
        .collection('products')
        .where('price', isGreaterThanOrEqualTo: minPrice)
        .where('price', isLessThanOrEqualTo: maxPrice)
        .orderBy('price')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Product.fromFirestore(doc))
            .toList());
  }

  // Filter products by brand
  Stream<List<Product>> getProductsByBrand(String brand) {
    return _firestore
        .collection('products')
        .where('brand', isEqualTo: brand)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Product.fromFirestore(doc))
            .toList());
  }

  // Filter products by condition
  Stream<List<Product>> getProductsByCondition(ProductCondition condition) {
    return _firestore
        .collection('products')
        .where('condition', isEqualTo: condition.toString().split('.').last)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Product.fromFirestore(doc))
            .toList());
  }

  // Get available products only
  Stream<List<Product>> getAvailableProducts() {
    return _firestore
        .collection('products')
        .where('isAvailable', isEqualTo: true)
        .where('stockQuantity', isGreaterThan: 0)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Product.fromFirestore(doc))
            .toList());
  }

  // Create new product
  Future<String> createProduct(Product product) async {
    try {
      final docRef = await _firestore.collection('products').add(
        product.toFirestore(),
      );
      return docRef.id;
    } catch (e) {
      print('Create product error: $e');
      rethrow;
    }
  }

  // Update product
  Future<void> updateProduct(String productId, Product product) async {
    try {
      await _firestore.collection('products').doc(productId).update(
        product.copyWith(
          updatedAt: DateTime.now(),
        ).toFirestore(),
      );
    } catch (e) {
      print('Update product error: $e');
      rethrow;
    }
  }

  // Delete product
  Future<void> deleteProduct(String productId) async {
    try {
      // Delete product images from storage
      await deleteProductImages(productId);
      
      // Delete product document
      await _firestore.collection('products').doc(productId).delete();
    } catch (e) {
      print('Delete product error: $e');
      rethrow;
    }
  }

  // Upload product images
  Future<List<String>> uploadProductImages({
    required List<XFile> images,
    required String productId,
  }) async {
    try {
      List<String> imageUrls = [];
      
      for (int i = 0; i < images.length; i++) {
        final fileName = 'product_${productId}_${i}_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final ref = _storage.ref().child('products/$productId/$fileName');
        
        // Upload file
        await ref.putFile(File(images[i].path));
        
        // Get download URL
        final url = await ref.getDownloadURL();
        imageUrls.add(url);
      }
      
      return imageUrls;
    } catch (e) {
      print('Upload product images error: $e');
      rethrow;
    }
  }

  // Delete product images from storage
  Future<void> deleteProductImages(String productId) async {
    try {
      final ref = _storage.ref().child('products/$productId');
      final listResult = await ref.listAll();
      
      for (var item in listResult.items) {
        await item.delete();
      }
    } catch (e) {
      print('Delete product images error: $e');
      // Continue even if image deletion fails
    }
  }

  // Update product stock
  Future<void> updateStock(String productId, int newStockQuantity) async {
    try {
      await _firestore.collection('products').doc(productId).update({
        'stockQuantity': newStockQuantity,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
        'isAvailable': newStockQuantity > 0,
      });
    } catch (e) {
      print('Update stock error: $e');
      rethrow;
    }
  }

  // Get popular products (top rated)
  Stream<List<Product>> getPopularProducts({int limit = 10}) {
    return _firestore
        .collection('products')
        .where('isAvailable', isEqualTo: true)
        .where('stockQuantity', isGreaterThan: 0)
        .orderBy('rating', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Product.fromFirestore(doc))
            .toList());
  }

  // Get recently added products
  Stream<List<Product>> getRecentProducts({int limit = 10}) {
    return _firestore
        .collection('products')
        .where('isAvailable', isEqualTo: true)
        .where('stockQuantity', isGreaterThan: 0)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Product.fromFirestore(doc))
            .toList());
  }

  // Get low stock products
  Stream<List<Product>> getLowStockProducts({int threshold = 5}) {
    return _firestore
        .collection('products')
        .where('stockQuantity', isLessThanOrEqualTo: threshold)
        .where('isAvailable', isEqualTo: true)
        .orderBy('stockQuantity')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Product.fromFirestore(doc))
            .toList());
  }

  // Get all brands
  Future<List<String>> getAllBrands() async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('products')
          .get();
      
      Set<String> brands = {};
      for (var doc in snapshot.docs) {
        String? brand = doc.get('brand') as String?;
        if (brand != null && brand.isNotEmpty) {
          brands.add(brand);
        }
      }
      
      return brands.toList()..sort();
    } catch (e) {
      print('Get all brands error: $e');
      return [];
    }
  }

  // Get price range
  Future<Map<String, double>> getPriceRange() async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('products')
          .get();
      
      if (snapshot.docs.isEmpty) {
        return {'min': 0.0, 'max': 0.0};
      }
      
      double minPrice = double.infinity;
      double maxPrice = 0.0;
      
      for (var doc in snapshot.docs) {
        double price = (doc.get('price') as num).toDouble();
        if (price < minPrice) minPrice = price;
        if (price > maxPrice) maxPrice = price;
      }
      
      return {'min': minPrice, 'max': maxPrice};
    } catch (e) {
      print('Get price range error: $e');
      return {'min': 0.0, 'max': 0.0};
    }
  }
}
