import 'package:flutter/foundation.dart';
import '../models/order.dart' as order_model;
import '../services/order_service.dart';

class OrderProvider with ChangeNotifier {
  final OrderService _orderService = OrderService();
  
  List<order_model.Order> _orders = [];
  List<order_model.Order> _userOrders = [];
  List<order_model.Order> _recentOrders = [];
  order_model.Order? _currentOrder;
  
  bool _isLoading = false;
  String? _error;
  Map<String, dynamic>? _orderStatistics;

  // Getters
  List<order_model.Order> get orders => _orders;
  List<order_model.Order> get userOrders => _userOrders;
  List<order_model.Order> get recentOrders => _recentOrders;
  order_model.Order? get currentOrder => _currentOrder;
  bool get isLoading => _isLoading;
  String? get error => _error;
  Map<String, dynamic>? get orderStatistics => _orderStatistics;

  OrderProvider() {
    _init();
  }

  void _init() {
    // Initialize with empty lists
    _orders = [];
    _userOrders = [];
    _recentOrders = [];
  }

  // Create new order
  Future<String> createOrder(order_model.Order order) async {
    try {
      _isLoading = true;
      notifyListeners();

      final orderId = await _orderService.createOrder(order);
      _currentOrder = order.copyWith(id: orderId);
      
      // Add to user orders if it's the current user's order
      _userOrders.insert(0, _currentOrder!);
      
      _error = null;
      return orderId;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Get order by ID
  Future<order_model.Order?> getOrderById(String orderId) async {
    try {
      _isLoading = true;
      notifyListeners();

      final order = await _orderService.getOrderById(orderId);
      _currentOrder = order;
      
      _error = null;
      return order;
    } catch (e) {
      _error = e.toString();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Load user orders
  void loadUserOrders(String userId) {
    _isLoading = true;
    notifyListeners();

    _orderService.getOrdersByUser(userId).listen(
      (orders) {
        _userOrders = orders;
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

  // Load all orders (admin only)
  void loadAllOrders() {
    _isLoading = true;
    notifyListeners();

    _orderService.getAllOrders().listen(
      (orders) {
        _orders = orders;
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

  // Load recent orders (admin only)
  void loadRecentOrders({int limit = 10}) {
    _orderService.getRecentOrders(limit: limit).listen(
      (orders) {
        _recentOrders = orders;
        notifyListeners();
      },
      onError: (error) {
        print('Load recent orders error: $error');
      },
    );
  }

  // Update order status (admin only)
  Future<void> updateOrderStatus({
    required String orderId,
    required order_model.OrderStatus status,
    String? trackingNumber,
    String? notes,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      await _orderService.updateOrderStatus(
        orderId: orderId,
        status: status,
        trackingNumber: trackingNumber,
        notes: notes,
      );

      // Update local orders
      _updateOrderInLists(orderId, status, trackingNumber, notes);
      
      _error = null;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Update payment status (admin only)
  Future<void> updatePaymentStatus({
    required String orderId,
    required order_model.PaymentStatus paymentStatus,
    String? notes,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      await _orderService.updatePaymentStatus(
        orderId: orderId,
        paymentStatus: paymentStatus,
        notes: notes,
      );

      // Update local orders
      _updatePaymentStatusInLists(orderId, paymentStatus, notes);
      
      _error = null;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Cancel order
  Future<void> cancelOrder({
    required String orderId,
    String? reason,
  }) async {
    try {
      await updateOrderStatus(
        orderId: orderId,
        status: order_model.OrderStatus.cancelled,
        notes: reason,
      );
    } catch (e) {
      _error = e.toString();
      rethrow;
    }
  }

  // Load orders by status (admin only)
  Stream<List<order_model.Order>> getOrdersByStatus(order_model.OrderStatus status) {
    return _orderService.getOrdersByStatus(status);
  }

  // Load orders by date range
  Stream<List<order_model.Order>> getOrdersByDateRange({
    required DateTime startDate,
    required DateTime endDate,
    String? userId,
  }) {
    return _orderService.getOrdersByDateRange(
      startDate: startDate,
      endDate: endDate,
      userId: userId,
    );
  }

  // Load order statistics (admin only)
  void loadOrderStatistics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final statistics = await _orderService.getOrderStatistics(
        startDate: startDate,
        endDate: endDate,
      );

      _orderStatistics = statistics;
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Search orders (admin only)
  Stream<List<order_model.Order>> searchOrders(String query) {
    return _orderService.searchOrders(query);
  }

  // Delete order (admin only)
  Future<void> deleteOrder(String orderId) async {
    try {
      _isLoading = true;
      notifyListeners();

      await _orderService.deleteOrder(orderId);
      
      // Remove from local lists
      _orders.removeWhere((order) => order.id == orderId);
      _userOrders.removeWhere((order) => order.id == orderId);
      
      _error = null;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Helper method to update order in all lists
  void _updateOrderInLists(
    String orderId,
    order_model.OrderStatus status,
    String? trackingNumber,
    String? notes,
  ) {
    // Update in user orders
    final userOrderIndex = _userOrders.indexWhere((order) => order.id == orderId);
    if (userOrderIndex != -1) {
      _userOrders[userOrderIndex] = _userOrders[userOrderIndex].copyWith(
        status: status,
        trackingNumber: trackingNumber,
        notes: notes,
      );
    }

    // Update in all orders
    final orderIndex = _orders.indexWhere((order) => order.id == orderId);
    if (orderIndex != -1) {
      _orders[orderIndex] = _orders[orderIndex].copyWith(
        status: status,
        trackingNumber: trackingNumber,
        notes: notes,
      );
    }

    // Update current order if it matches
    if (_currentOrder?.id == orderId) {
      _currentOrder = _currentOrder!.copyWith(
        status: status,
        trackingNumber: trackingNumber,
        notes: notes,
      );
    }

    notifyListeners();
  }

  // Helper method to update payment status in all lists
  void _updatePaymentStatusInLists(
    String orderId,
    order_model.PaymentStatus paymentStatus,
    String? notes,
  ) {
    // Update in user orders
    final userOrderIndex = _userOrders.indexWhere((order) => order.id == orderId);
    if (userOrderIndex != -1) {
      _userOrders[userOrderIndex] = _userOrders[userOrderIndex].copyWith(
        paymentStatus: paymentStatus,
        notes: notes,
      );
    }

    // Update in all orders
    final orderIndex = _orders.indexWhere((order) => order.id == orderId);
    if (orderIndex != -1) {
      _orders[orderIndex] = _orders[orderIndex].copyWith(
        paymentStatus: paymentStatus,
        notes: notes,
      );
    }

    // Update current order if it matches
    if (_currentOrder?.id == orderId) {
      _currentOrder = _currentOrder!.copyWith(
        paymentStatus: paymentStatus,
        notes: notes,
      );
    }

    notifyListeners();
  }

  // Get orders by specific status
  List<order_model.Order> getOrdersByStatusLocal(order_model.OrderStatus status) {
    return _orders.where((order) => order.status == status).toList();
  }

  // Get user orders by status
  List<order_model.Order> getUserOrdersByStatus(order_model.OrderStatus status) {
    return _userOrders.where((order) => order.status == status).toList();
  }

  // Check if user has pending orders
  bool hasPendingOrders(String userId) {
    return _userOrders.any((order) => 
        order.userId == userId && order.status == order_model.OrderStatus.pending);
  }

  // Get total revenue (admin only)
  double get totalRevenue {
    if (_orderStatistics != null) {
      return _orderStatistics!['totalRevenue'] ?? 0.0;
    }
    return _orders.fold(0.0, (sum, order) => sum + order.total);
  }

  // Get total orders count
  int get totalOrdersCount {
    if (_orderStatistics != null) {
      return _orderStatistics!['totalOrders'] ?? 0;
    }
    return _orders.length;
  }

  // Format price
  String formatPrice(double price) {
    return '\$${price.toStringAsFixed(2)}';
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void clearCurrentOrder() {
    _currentOrder = null;
    notifyListeners();
  }
}
