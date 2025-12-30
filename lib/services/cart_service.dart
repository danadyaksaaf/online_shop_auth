import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/cart.dart' as cart_model;
import '../models/product.dart';

class CartService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final SharedPreferences _prefs;
  
  // Key for storing cart data locally
  static const String _cartPrefsKey = 'cart_data';
  static const String _cartCountKey = 'cart_count';

  CartService(this._prefs);

  // Get user's cart from Firestore
  Stream<cart_model.Cart?> getUserCart(String userId) {
    return _firestore
        .collection('carts')
        .doc(userId)
        .snapshots()
        .map((doc) => doc.exists ? cart_model.Cart.fromFirestore(doc) : null);
  }

  // Create or update cart
  Future<void> saveCart(cart_model.Cart cart) async {
    try {
      await _firestore.collection('carts').doc(cart.userId).set(
        cart.toFirestore(),
      );
      
      // Also save to local storage for offline access
      await _saveCartLocally(cart);
    } catch (e) {
      print('Save cart error: $e');
      rethrow;
    }
  }

  // Add item to cart
  Future<void> addToCart({
    required String userId,
    required Product product,
    int quantity = 1,
    String? selectedSize,
    String? selectedColor,
  }) async {
    try {
      // Get current cart
      DocumentSnapshot cartDoc = await _firestore
          .collection('carts')
          .doc(userId)
          .get();

      cart_model.Cart cart;
      
      if (!cartDoc.exists) {
        // Create new cart
        cart = cart_model.Cart(
          id: userId,
          userId: userId,
          items: [],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
      } else {
        cart = cart_model.Cart.fromFirestore(cartDoc);
      }

      // Create cart item
      final cartItem = cart_model.CartItem(
        id: '${product.id}_${selectedSize ?? 'default'}_${selectedColor ?? 'default'}',
        productId: product.id,
        productName: product.name,
        productImageUrl: product.imageUrls.isNotEmpty ? product.imageUrls.first : '',
        price: product.price,
        quantity: quantity,
        selectedSize: selectedSize,
        selectedColor: selectedColor,
        brand: product.brand,
        addedAt: DateTime.now(),
      );

      // Add item to cart
      cart.addItem(cartItem);
      cart = cart.copyWith(updatedAt: DateTime.now());

      // Save cart
      await saveCart(cart);
    } catch (e) {
      print('Add to cart error: $e');
      rethrow;
    }
  }

  // Remove item from cart
  Future<void> removeFromCart({
    required String userId,
    required String productId,
    String? selectedSize,
    String? selectedColor,
  }) async {
    try {
      DocumentSnapshot cartDoc = await _firestore
          .collection('carts')
          .doc(userId)
          .get();

      if (!cartDoc.exists) return;

      cart_model.Cart cart = cart_model.Cart.fromFirestore(cartDoc);
      cart.removeItem(productId, size: selectedSize, color: selectedColor);
      cart = cart.copyWith(updatedAt: DateTime.now());

      await saveCart(cart);
    } catch (e) {
      print('Remove from cart error: $e');
      rethrow;
    }
  }

  // Update item quantity
  Future<void> updateCartItemQuantity({
    required String userId,
    required String productId,
    required int newQuantity,
    String? selectedSize,
    String? selectedColor,
  }) async {
    try {
      DocumentSnapshot cartDoc = await _firestore
          .collection('carts')
          .doc(userId)
          .get();

      if (!cartDoc.exists) return;

      cart_model.Cart cart = cart_model.Cart.fromFirestore(cartDoc);
      cart.updateItemQuantity(productId, newQuantity, size: selectedSize, color: selectedColor);
      cart = cart.copyWith(updatedAt: DateTime.now());

      await saveCart(cart);
    } catch (e) {
      print('Update cart item quantity error: $e');
      rethrow;
    }
  }

  // Clear entire cart
  Future<void> clearCart(String userId) async {
    try {
      final cart = cart_model.Cart(
        id: userId,
        userId: userId,
        items: [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await saveCart(cart);
    } catch (e) {
      print('Clear cart error: $e');
      rethrow;
    }
  }

  // Get cart item count for user
  Stream<int> getCartItemCount(String userId) {
    return _firestore
        .collection('carts')
        .doc(userId)
        .snapshots()
        .map((doc) {
      if (!doc.exists) return 0;
      
      final cart = cart_model.Cart.fromFirestore(doc);
      return cart.totalItems;
    });
  }

  // Check if product is in cart
  Future<bool> isProductInCart({
    required String userId,
    required String productId,
    String? selectedSize,
    String? selectedColor,
  }) async {
    try {
      DocumentSnapshot cartDoc = await _firestore
          .collection('carts')
          .doc(userId)
          .get();

      if (!cartDoc.exists) return false;

      final cart = cart_model.Cart.fromFirestore(cartDoc);
      return cart.hasItem(productId);
    } catch (e) {
      print('Check product in cart error: $e');
      return false;
    }
  }

  // Get cart item by product ID
  Future<cart_model.CartItem?> getCartItem({
    required String userId,
    required String productId,
    String? selectedSize,
    String? selectedColor,
  }) async {
    try {
      DocumentSnapshot cartDoc = await _firestore
          .collection('carts')
          .doc(userId)
          .get();

      if (!cartDoc.exists) return null;

      final cart = cart_model.Cart.fromFirestore(cartDoc);
      return cart.getItemByProductId(productId);
    } catch (e) {
      print('Get cart item error: $e');
      return null;
    }
  }

  // Merge guest cart with user cart (for when user logs in)
  Future<void> mergeGuestCartWithUserCart({
    required String userId,
    required cart_model.Cart guestCart,
  }) async {
    try {
      // Get current user cart
      DocumentSnapshot cartDoc = await _firestore
          .collection('carts')
          .doc(userId)
          .get();

      cart_model.Cart userCart;
      
      if (!cartDoc.exists) {
        // Create new cart with guest cart items
        userCart = cart_model.Cart(
          id: userId,
          userId: userId,
          items: guestCart.items,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
      } else {
        // Merge guest items with existing user cart
        userCart = cart_model.Cart.fromFirestore(cartDoc);
        
        for (var guestItem in guestCart.items) {
          userCart.addItem(guestItem);
        }
        
        userCart = userCart.copyWith(updatedAt: DateTime.now());
      }

      await saveCart(userCart);
      
      // Clear guest cart from local storage
      await _prefs.remove(_cartPrefsKey);
      await _prefs.remove(_cartCountKey);
    } catch (e) {
      print('Merge guest cart error: $e');
      rethrow;
    }
  }

  // Save cart locally for guest users
  Future<void> saveCartLocally(cart_model.Cart cart) async {
    try {
      await _prefs.setString(_cartPrefsKey, cart.toString()); // This is simplified
      await _prefs.setInt(_cartCountKey, cart.totalItems);
    } catch (e) {
      print('Save cart locally error: $e');
    }
  }

  // Load cart from local storage for guest users
  cart_model.Cart? loadCartLocally() {
    try {
      // This is a simplified implementation
      // In a real app, you'd want proper JSON serialization
      final cartString = _prefs.getString(_cartPrefsKey);
      if (cartString == null) return null;

      // For now, return empty cart
      return cart_model.Cart(
        id: 'guest_cart',
        userId: 'guest',
        items: [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    } catch (e) {
      print('Load cart locally error: $e');
      return null;
    }
  }

  // Get local cart item count
  int getLocalCartItemCount() {
    return _prefs.getInt(_cartCountKey) ?? 0;
  }

  // Private method to save cart locally
  Future<void> _saveCartLocally(cart_model.Cart cart) async {
    await saveCartLocally(cart);
  }

  // Delete user cart (when account is deleted)
  Future<void> deleteUserCart(String userId) async {
    try {
      await _firestore.collection('carts').doc(userId).delete();
    } catch (e) {
      print('Delete user cart error: $e');
      rethrow;
    }
  }

  // Get all carts (admin only)
  Stream<List<cart_model.Cart>> getAllCarts() {
    return _firestore
        .collection('carts')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => cart_model.Cart.fromFirestore(doc))
            .toList());
  }

  // Get cart statistics (admin only)
  Future<Map<String, dynamic>> getCartStatistics() async {
    try {
      QuerySnapshot snapshot = await _firestore.collection('carts').get();
      
      int totalCarts = snapshot.docs.length;
      int totalItems = 0;
      double totalValue = 0.0;
      
      for (var doc in snapshot.docs) {
        final cart = cart_model.Cart.fromFirestore(doc);
        totalItems += cart.totalItems;
        totalValue += cart.subtotal;
      }
      
      return {
        'totalCarts': totalCarts,
        'totalItems': totalItems,
        'totalValue': totalValue,
        'averageItemsPerCart': totalCarts > 0 ? totalItems / totalCarts : 0.0,
        'averageCartValue': totalCarts > 0 ? totalValue / totalCarts : 0.0,
      };
    } catch (e) {
      print('Get cart statistics error: $e');
      return {};
    }
  }
}
