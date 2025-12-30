import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import '../models/product.dart';
import '../services/product_service.dart';

class ProductProvider with ChangeNotifier {
  final ProductService _productService = ProductService();
  
  List<Product> _products = [];
  List<Product> _filteredProducts = [];
  List<Product> _popularProducts = [];
  List<Product> _recentProducts = [];
  List<Product> _lowStockProducts = [];
  
  bool _isLoading = false;
  String? _error;
  
  // Filter states
  String _searchQuery = '';
  ProductCategory? _selectedCategory;
  ProductCondition? _selectedCondition;
  String? _selectedBrand;
  double _minPrice = 0.0;
  double _maxPrice = 1000.0;
  List<String> _brands = [];
  Map<String, double> _priceRange = {'min': 0.0, 'max': 1000.0};

  // Getters
  List<Product> get products => _filteredProducts.isNotEmpty ? _filteredProducts : _products;
  List<Product> get popularProducts => _popularProducts;
  List<Product> get recentProducts => _recentProducts;
  List<Product> get lowStockProducts => _lowStockProducts;
  bool get isLoading => _isLoading;
  String? get error => _error;
  
  // Filter getters
  String get searchQuery => _searchQuery;
  ProductCategory? get selectedCategory => _selectedCategory;
  ProductCondition? get selectedCondition => _selectedCondition;
  String? get selectedBrand => _selectedBrand;
  double get minPrice => _minPrice;
  double get maxPrice => _maxPrice;
  List<String> get brands => _brands;
  Map<String, double> get priceRange => _priceRange;
  
  bool get hasFilters => 
      _searchQuery.isNotEmpty || 
      _selectedCategory != null || 
      _selectedCondition != null || 
      _selectedBrand != null ||
      _minPrice > 0 ||
      _maxPrice < 1000.0;

  ProductProvider() {
    _init();
  }

  void _init() {
    _loadAllProducts();
    _loadPopularProducts();
    _loadRecentProducts();
    _loadLowStockProducts();
    _loadBrands();
    _loadPriceRange();
  }

  // Load all products
  void _loadAllProducts() {
    _isLoading = true;
    notifyListeners();

    _productService.getAllProducts().listen(
      (products) {
        _products = products;
        _applyFilters();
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

  // Load popular products
  void _loadPopularProducts() {
    _productService.getPopularProducts(limit: 10).listen(
      (products) {
        _popularProducts = products;
        notifyListeners();
      },
      onError: (error) {
        print('Load popular products error: $error');
      },
    );
  }

  // Load recent products
  void _loadRecentProducts() {
    _productService.getRecentProducts(limit: 10).listen(
      (products) {
        _recentProducts = products;
        notifyListeners();
      },
      onError: (error) {
        print('Load recent products error: $error');
      },
    );
  }

  // Load low stock products
  void _loadLowStockProducts() {
    _productService.getLowStockProducts(threshold: 5).listen(
      (products) {
        _lowStockProducts = products;
        notifyListeners();
      },
      onError: (error) {
        print('Load low stock products error: $error');
      },
    );
  }

  // Load all brands
  void _loadBrands() async {
    try {
      _brands = await _productService.getAllBrands();
      notifyListeners();
    } catch (e) {
      print('Load brands error: $e');
    }
  }

  // Load price range
  void _loadPriceRange() async {
    try {
      _priceRange = await _productService.getPriceRange();
      _minPrice = _priceRange['min'] ?? 0.0;
      _maxPrice = _priceRange['max'] ?? 1000.0;
      notifyListeners();
    } catch (e) {
      print('Load price range error: $e');
    }
  }

  // Search products
  void searchProducts(String query) {
    _searchQuery = query;
    _applyFilters();
    notifyListeners();
  }

  // Filter by category
  void filterByCategory(ProductCategory? category) {
    _selectedCategory = category;
    _applyFilters();
    notifyListeners();
  }

  // Filter by condition
  void filterByCondition(ProductCondition? condition) {
    _selectedCondition = condition;
    _applyFilters();
    notifyListeners();
  }

  // Filter by brand
  void filterByBrand(String? brand) {
    _selectedBrand = brand;
    _applyFilters();
    notifyListeners();
  }

  // Filter by price range
  void filterByPriceRange(double min, double max) {
    _minPrice = min;
    _maxPrice = max;
    _applyFilters();
    notifyListeners();
  }

  // Apply all filters
  void _applyFilters() {
    _filteredProducts = List.from(_products);

    // Search filter
    if (_searchQuery.isNotEmpty) {
      _filteredProducts = _filteredProducts.where((product) =>
        product.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        product.brand.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        product.description.toLowerCase().contains(_searchQuery.toLowerCase())
      ).toList();
    }

    // Category filter
    if (_selectedCategory != null) {
      _filteredProducts = _filteredProducts.where((product) =>
        product.category == _selectedCategory
      ).toList();
    }

    // Condition filter
    if (_selectedCondition != null) {
      _filteredProducts = _filteredProducts.where((product) =>
        product.condition == _selectedCondition
      ).toList();
    }

    // Brand filter
    if (_selectedBrand != null) {
      _filteredProducts = _filteredProducts.where((product) =>
        product.brand == _selectedBrand
      ).toList();
    }

    // Price range filter
    _filteredProducts = _filteredProducts.where((product) =>
      product.price >= _minPrice && product.price <= _maxPrice
    ).toList();
  }

  // Clear all filters
  void clearFilters() {
    _searchQuery = '';
    _selectedCategory = null;
    _selectedCondition = null;
    _selectedBrand = null;
    _minPrice = _priceRange['min'] ?? 0.0;
    _maxPrice = _priceRange['max'] ?? 1000.0;
    _filteredProducts = List.from(_products);
    notifyListeners();
  }

  // Get products by category
  Stream<List<Product>> getProductsByCategory(ProductCategory category) {
    return _productService.getProductsByCategory(category);
  }

  // Get product by ID
  Future<Product?> getProductById(String productId) async {
    return await _productService.getProductById(productId);
  }

  // Create new product (admin only)
  Future<String> createProduct(Product product) async {
    try {
      _isLoading = true;
      notifyListeners();

      final productId = await _productService.createProduct(product);
      return productId;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Update product (admin only)
  Future<void> updateProduct(String productId, Product product) async {
    try {
      _isLoading = true;
      notifyListeners();

      await _productService.updateProduct(productId, product);
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Delete product (admin only)
  Future<void> deleteProduct(String productId) async {
    try {
      _isLoading = true;
      notifyListeners();

      await _productService.deleteProduct(productId);
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Update product stock (admin only)
  Future<void> updateStock(String productId, int newStockQuantity) async {
    try {
      await _productService.updateStock(productId, newStockQuantity);
    } catch (e) {
      _error = e.toString();
      rethrow;
    }
  }

  // Upload product images (admin only)
  Future<List<String>> uploadProductImages({
    required List<XFile> images,
    required String productId,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final imageUrls = await _productService.uploadProductImages(
        images: images,
        productId: productId,
      );
      
      return imageUrls;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Get products by price range
  Stream<List<Product>> getProductsByPriceRange(double minPrice, double maxPrice) {
    return _productService.getProductsByPriceRange(minPrice, maxPrice);
  }

  // Get products by brand
  Stream<List<Product>> getProductsByBrand(String brand) {
    return _productService.getProductsByBrand(brand);
  }

  // Get products by condition
  Stream<List<Product>> getProductsByCondition(ProductCondition condition) {
    return _productService.getProductsByCondition(condition);
  }

  // Get available products only
  Stream<List<Product>> getAvailableProducts() {
    return _productService.getAvailableProducts();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
