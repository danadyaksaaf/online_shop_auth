import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/order.dart' as order_model;

class OrderService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Create new order
  Future<String> createOrder(order_model.Order order) async {
    try {
      final docRef = await _firestore.collection('orders').add(
        order.toFirestore(),
      );
      return docRef.id;
    } catch (e) {
      print('Create order error: $e');
      rethrow;
    }
  }

  // Get order by ID
  Future<order_model.Order?> getOrderById(String orderId) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection('orders')
          .doc(orderId)
          .get();
      
      if (doc.exists) {
        return order_model.Order.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      print('Get order by ID error: $e');
      return null;
    }
  }

  // Get orders by user ID
  Stream<List<order_model.Order>> getOrdersByUser(String userId) {
    return _firestore
        .collection('orders')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => order_model.Order.fromFirestore(doc))
            .toList());
  }

  // Get all orders (admin only)
  Stream<List<order_model.Order>> getAllOrders() {
    return _firestore
        .collection('orders')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => order_model.Order.fromFirestore(doc))
            .toList());
  }

  // Get orders by status (admin only)
  Stream<List<order_model.Order>> getOrdersByStatus(order_model.OrderStatus status) {
    return _firestore
        .collection('orders')
        .where('status', isEqualTo: status.toString().split('.').last)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => order_model.Order.fromFirestore(doc))
            .toList());
  }

  // Update order status
  Future<void> updateOrderStatus({
    required String orderId,
    required order_model.OrderStatus status,
    String? trackingNumber,
    String? notes,
  }) async {
    try {
      final updates = {
        'status': status.toString().split('.').last,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      };

      // Add specific timestamps based on status
      switch (status) {
        case order_model.OrderStatus.shipped:
          updates['shippedAt'] = Timestamp.fromDate(DateTime.now());
          if (trackingNumber != null) {
            updates['trackingNumber'] = trackingNumber;
          }
          break;
        case order_model.OrderStatus.delivered:
          updates['deliveredAt'] = Timestamp.fromDate(DateTime.now());
          break;
        case order_model.OrderStatus.cancelled:
          updates['notes'] = 'Order cancelled${notes != null ? ': $notes' : ''}';
          break;
        default:
          break;
      }

      if (notes != null && status != order_model.OrderStatus.cancelled) {
        updates['notes'] = notes;
      }

      await _firestore.collection('orders').doc(orderId).update(updates);
    } catch (e) {
      print('Update order status error: $e');
      rethrow;
    }
  }

  // Update payment status
  Future<void> updatePaymentStatus({
    required String orderId,
    required order_model.PaymentStatus paymentStatus,
    String? notes,
  }) async {
    try {
      final updates = {
        'paymentStatus': paymentStatus.toString().split('.').last,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      };

      if (notes != null) {
        updates['notes'] = notes;
      }

      await _firestore.collection('orders').doc(orderId).update(updates);
    } catch (e) {
      print('Update payment status error: $e');
      rethrow;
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
      print('Cancel order error: $e');
      rethrow;
    }
  }

  // Get orders for date range
  Stream<List<order_model.Order>> getOrdersByDateRange({
    required DateTime startDate,
    required DateTime endDate,
    String? userId,
  }) {
    Query query = _firestore
        .collection('orders')
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
        .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
        .orderBy('createdAt', descending: true);

    if (userId != null) {
      query = query.where('userId', isEqualTo: userId);
    }

    return query.snapshots().map((snapshot) => snapshot.docs
        .map((doc) => order_model.Order.fromFirestore(doc))
        .toList());
  }

  // Get order statistics (admin only)
  Future<Map<String, dynamic>> getOrderStatistics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      Query query = _firestore.collection('orders');
      
      if (startDate != null) {
        query = query.where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
      }
      
      if (endDate != null) {
        query = query.where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(endDate));
      }

      QuerySnapshot snapshot = await query.get();
      
      int totalOrders = snapshot.docs.length;
      double totalRevenue = 0.0;
      int pendingOrders = 0;
      int processingOrders = 0;
      int shippedOrders = 0;
      int deliveredOrders = 0;
      int cancelledOrders = 0;
      
      Map<String, int> categorySales = {};
      Map<String, int> brandSales = {};
      
      for (var doc in snapshot.docs) {
        order_model.Order order = order_model.Order.fromFirestore(doc);
        totalRevenue += order.total;
        
        switch (order.status) {
          case order_model.OrderStatus.pending:
            pendingOrders++;
            break;
          case order_model.OrderStatus.processing:
            processingOrders++;
            break;
          case order_model.OrderStatus.shipped:
            shippedOrders++;
            break;
          case order_model.OrderStatus.delivered:
            deliveredOrders++;
            break;
          case order_model.OrderStatus.cancelled:
            cancelledOrders++;
            break;
        }
        
        // Count category and brand sales
        for (var item in order.items) {
          // This would need product data to get category/brand
          // For now, we'll skip this detailed analytics
        }
      }
      
      return {
        'totalOrders': totalOrders,
        'totalRevenue': totalRevenue,
        'pendingOrders': pendingOrders,
        'processingOrders': processingOrders,
        'shippedOrders': shippedOrders,
        'deliveredOrders': deliveredOrders,
        'cancelledOrders': cancelledOrders,
        'categorySales': categorySales,
        'brandSales': brandSales,
      };
    } catch (e) {
      print('Get order statistics error: $e');
      return {};
    }
  }

  // Get recent orders (admin only)
  Stream<List<order_model.Order>> getRecentOrders({int limit = 10}) {
    return _firestore
        .collection('orders')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => order_model.Order.fromFirestore(doc))
            .toList());
  }

  // Search orders (admin only)
  Stream<List<order_model.Order>> searchOrders(String query) {
    return _firestore
        .collection('orders')
        .where('items', arrayContains: {
          'productName': query, // This might not work as expected, need proper search
        })
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => order_model.Order.fromFirestore(doc))
            .toList());
  }

  // Delete order (admin only)
  Future<void> deleteOrder(String orderId) async {
    try {
      await _firestore.collection('orders').doc(orderId).delete();
    } catch (e) {
      print('Delete order error: $e');
      rethrow;
    }
  }
}
