import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

import '../../providers/product_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/product.dart';
import '../../widgets/product_card.dart';
import '../../widgets/custom_widgets.dart' as custom_widgets;
import '../../utils/constants.dart';

class ProductCatalogScreen extends StatefulWidget {
  const ProductCatalogScreen({super.key});

  @override
  State<ProductCatalogScreen> createState() => _ProductCatalogScreenState();
}

class _ProductCatalogScreenState extends State<ProductCatalogScreen> {
  final _searchController = TextEditingController();
  String _selectedCategory = 'all';
  String _selectedCondition = 'all';
  String _selectedBrand = 'all';
  double _minPrice = 0.0;
  double _maxPrice = 1000.0;
  String _sortBy = 'newest';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }

  void _loadInitialData() {
    final productProvider = Provider.of<ProductProvider>(context, listen: false);
    productProvider.clearFilters();
    
    // Set initial price range
    setState(() {
      _minPrice = productProvider.priceRange['min'] ?? 0.0;
      _maxPrice = productProvider.priceRange['max'] ?? 1000.0;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applyFilters() {
    final productProvider = Provider.of<ProductProvider>(context, listen: false);
    
    // Apply search
    if (_searchController.text.isNotEmpty) {
      productProvider.searchProducts(_searchController.text);
    } else {
      productProvider.searchProducts('');
    }
    
    // Apply category filter
    if (_selectedCategory != 'all') {
      final category = ProductCategory.values.firstWhere(
        (e) => e.toString().split('.').last == _selectedCategory,
      );
      productProvider.filterByCategory(category);
    } else {
      productProvider.filterByCategory(null);
    }
    
    // Apply condition filter
    if (_selectedCondition != 'all') {
      final condition = ProductCondition.values.firstWhere(
        (e) => e.toString().split('.').last == _selectedCondition,
      );
      productProvider.filterByCondition(condition);
    } else {
      productProvider.filterByCondition(null);
    }
    
    // Apply brand filter
    if (_selectedBrand != 'all') {
      productProvider.filterByBrand(_selectedBrand);
    } else {
      productProvider.filterByBrand(null);
    }
    
    // Apply price range
    productProvider.filterByPriceRange(_minPrice, _maxPrice);
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _selectedCategory = 'all';
      _selectedCondition = 'all';
      _selectedBrand = 'all';
      _minPrice = 0.0;
      _maxPrice = 1000.0;
    });
    
    final productProvider = Provider.of<ProductProvider>(context, listen: false);
    productProvider.clearFilters();
  }

  Future<void> _addToCart(Product product) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    
    if (!authProvider.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in to add items to cart'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    
    try {
      await cartProvider.addToCart(
        userId: authProvider.currentUser!.id,
        product: product,
        quantity: 1,
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Added to cart!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to add to cart: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Products'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => _showFilterDialog(),
          ),
          Consumer<CartProvider>(
            builder: (context, cartProvider, child) {
              return Stack(
                children: [
                  IconButton(
                    icon: const Icon(Icons.shopping_cart),
                    onPressed: () {
                      // TODO: Navigate to cart screen
                    },
                  ),
                  if (cartProvider.itemCount > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          cartProvider.itemCount.toString(),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search products...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              onChanged: (value) {
                _applyFilters();
              },
            ),
          ),
          
          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _buildFilterChip('All', _selectedCategory == 'all', () {
                  setState(() => _selectedCategory = 'all');
                  _applyFilters();
                }),
                const SizedBox(width: 8),
                _buildFilterChip('Bags', _selectedCategory == 'bags', () {
                  setState(() => _selectedCategory = 'bags');
                  _applyFilters();
                }),
                const SizedBox(width: 8),
                _buildFilterChip('Shoes', _selectedCategory == 'shoes', () {
                  setState(() => _selectedCategory = 'shoes');
                  _applyFilters();
                }),
                const SizedBox(width: 8),
                _buildFilterChip('Accessories', _selectedCategory == 'accessories', () {
                  setState(() => _selectedCategory = 'accessories');
                  _applyFilters();
                }),
              ],
            ),
          ),
          
          // Products Grid
          Expanded(
            child: Consumer<ProductProvider>(
              builder: (context, productProvider, child) {
                if (productProvider.isLoading) {
                  return const custom_widgets.LoadingWidget(message: 'Loading products...');
                }
                
                if (productProvider.error != null) {
                  return custom_widgets.ErrorWidget(
                    message: productProvider.error!,
                    onRetry: () {
                      productProvider.clearError();
                      _loadInitialData();
                    },
                  );
                }
                
                final products = productProvider.products;
                
                if (products.isEmpty) {
                  return custom_widgets.EmptyStateWidget(
                    title: 'No Products Found',
                    message: 'Try adjusting your filters or search terms',
                    icon: Icons.search_off,
                    onAction: _clearFilters,
                    actionText: 'Clear Filters',
                  );
                }
                
                return RefreshIndicator(
                  onRefresh: () async {
                    _loadInitialData();
                  },
                  child: MasonryGridView.count(
                    padding: const EdgeInsets.all(16),
                    crossAxisCount: 2,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    itemCount: products.length,
                    itemBuilder: (context, index) {
                      final product = products[index];
                      return ProductCard(
                        product: product,
                        onAddToCart: () => _addToCart(product),
                        showAddToCart: true,
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, bool isSelected, VoidCallback onTap) {
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (value) => onTap(),
      selectedColor: Theme.of(context).primaryColor.withOpacity(0.2),
      checkmarkColor: Theme.of(context).primaryColor,
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Filter Products'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Category Filter
                Text(
                  'Category',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    _buildDialogFilterChip('All', _selectedCategory, 'all'),
                    _buildDialogFilterChip('Bags', _selectedCategory, 'bags'),
                    _buildDialogFilterChip('Shoes', _selectedCategory, 'shoes'),
                    _buildDialogFilterChip('Accessories', _selectedCategory, 'accessories'),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Condition Filter
                Text(
                  'Condition',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    _buildDialogFilterChip('All', _selectedCondition, 'all'),
                    _buildDialogFilterChip('New', _selectedCondition, 'brandNew'),
                    _buildDialogFilterChip('Used', _selectedCondition, 'used'),
                    _buildDialogFilterChip('Refurbished', _selectedCondition, 'refurbished'),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Price Range
                Text(
                  'Price Range',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                RangeSlider(
                  values: RangeValues(_minPrice, _maxPrice),
                  min: 0,
                  max: 1000,
                  divisions: 20,
                  labels: RangeLabels(
                    '\$${_minPrice.round()}',
                    '\$${_maxPrice.round()}',
                  ),
                  onChanged: (values) {
                    setState(() {
                      _minPrice = values.start;
                      _maxPrice = values.end;
                    });
                  },
                ),
                const SizedBox(height: 16),
                
                // Clear Filters Button
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    _clearFilters();
                  },
                  child: const Text('Clear All Filters'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _applyFilters();
              },
              child: const Text('Apply Filters'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDialogFilterChip(String label, String currentValue, String value) {
    final isSelected = currentValue == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        Navigator.of(context).pop();
        setState(() {
          if (label.toLowerCase() == 'category') {
            _selectedCategory = value;
          } else if (label.toLowerCase() == 'condition') {
            _selectedCondition = value;
          }
        });
        _applyFilters();
      },
      selectedColor: Theme.of(context).primaryColor.withOpacity(0.2),
    );
  }
}
