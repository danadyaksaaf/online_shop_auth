import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/cart.dart' as cart_model;
import '../models/product.dart';
import '../services/cart_service.dart';

class CartProvider with ChangeNotifier {
  final CartService _cartService;
  
  cart_model.Cart? _cart;
  bool _isLoading = false;
  String? _error;

  // Getters
  cart_model.Cart? get cart => _cart;
  bool get isLoading => _isLoading;
  String? get error => _error;
  
  bool get isEmpty => _cart?.isEmpty ?? true;
  bool get isNotEmpty => _cart?.isNotEmpty ?? false;
  int get itemCount => _cart?.totalItems ?? 0;
  double get subtotal => _cart?.subtotal ?? 0.0;
  double get tax => subtotal * 0.1; // 10% tax
  double get shipping => subtotal > 50 ? 0.0 : 10.0; // Free shipping over $50
  double get total => subtotal + tax + shipping;

  CartProvider(SharedPreferences prefs) : _cartService = CartService(prefs);

  // Initialize cart for user
  void initCart(String userId) {
    _loadUserCart(userId);
  }

  // Load user cart
  void _loadUserCart(String userId) {
    _isLoading = true;
    notifyListeners();

    _cartService.getUserCart(userId).listen(
      (cart) {
        _cart = cart;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (error) {
        _error = error.toString();
        _isLoading = false;
        notifyListeners();
      },
    );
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
      _isLoading = true;
      notifyListeners();

      await _cartService.addToCart(
        userId: userId,
        product: product,
        quantity: quantity,
        selectedSize: selectedSize,
        selectedColor: selectedColor,
      );

      _error = null;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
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
      _isLoading = true;
      notifyListeners();

      await _cartService.removeFromCart(
        userId: userId,
        productId: productId,
        selectedSize: selectedSize,
        selectedColor: selectedColor,
      );

      _error = null;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Update item quantity
  Future<void> updateQuantity({
    required String userId,
    required String productId,
    required int newQuantity,
    String? selectedSize,
    String? selectedColor,
  }) async {
    try {
      if (newQuantity <= 0) {
        await removeFromCart(
          userId: userId,
          productId: productId,
          selectedSize: selectedSize,
          selectedColor: selectedColor,
        );
        return;
      }

      _isLoading = true;
      notifyListeners();

      await _cartService.updateCartItemQuantity(
        userId: userId,
        productId: productId,
        newQuantity: newQuantity,
        selectedSize: selectedSize,
        selectedColor: selectedColor,
      );

      _error = null;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Clear entire cart
  Future<void> clearCart(String userId) async {
    try {
      _isLoading = true;
      notifyListeners();

      await _cartService.clearCart(userId);
      _cart = cart_model.Cart(
        id: userId,
        userId: userId,
        items: [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      _error = null;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Check if product is in cart
  Future<bool> isProductInCart({
    required String userId,
    required String productId,
    String? selectedSize,
    String? selectedColor,
  }) async {
    try {
      return await _cartService.isProductInCart(
        userId: userId,
        productId: productId,
        selectedSize: selectedSize,
        selectedColor: selectedColor,
      );
    } catch (e) {
      print('Check product in cart error: $e');
      return false;
    }
  }

  // Get cart item count for user
  Stream<int> getCartItemCount(String userId) {
    return _cartService.getCartItemCount(userId);
  }

  // Check if cart has specific product
  bool hasProduct(String productId) {
    return _cart?.hasItem(productId) ?? false;
  }

  // Get specific cart item
  cart_model.CartItem? getItemByProductId(String productId) {
    return _cart?.getItemByProductId(productId);
  }

  // Update cart data (for real-time updates)
  void updateCart(cart_model.Cart cart) {
    _cart = cart;
    notifyListeners();
  }

  // Merge guest cart with user cart
  Future<void> mergeGuestCartWithUserCart({
    required String userId,
    required cart_model.Cart guestCart,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      await _cartService.mergeGuestCartWithUserCart(
        userId: userId,
        guestCart: guestCart,
      );

      // Reload user cart after merge
      _loadUserCart(userId);

      _error = null;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Increment quantity
  Future<void> incrementQuantity({
    required String userId,
    required String productId,
    String? selectedSize,
    String? selectedColor,
  }) async {
    final item = getItemByProductId(productId);
    if (item != null) {
      await updateQuantity(
        userId: userId,
        productId: productId,
        newQuantity: item.quantity + 1,
        selectedSize: selectedSize,
        selectedColor: selectedColor,
      );
    }
  }

  // Decrement quantity
  Future<void> decrementQuantity({
    required String userId,
    required String productId,
    String? selectedSize,
    String? selectedColor,
  }) async {
    final item = getItemByProductId(productId);
    if (item != null && item.quantity > 1) {
      await updateQuantity(
        userId: userId,
        productId: productId,
        newQuantity: item.quantity - 1,
        selectedSize: selectedSize,
        selectedColor: selectedColor,
      );
    }
  }

  // Format price
  String formatPrice(double price) {
    return '\$${price.toStringAsFixed(2)}';
  }

  // Get formatted totals
  String get formattedSubtotal => formatPrice(subtotal);
  String get formattedTax => formatPrice(tax);
  String get formattedShipping => shipping == 0.0 ? 'FREE' : formatPrice(shipping);
  String get formattedTotal => formatPrice(total);

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
