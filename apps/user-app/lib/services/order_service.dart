import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../main.dart';
import 'settings_service.dart';
import 'cart_service.dart';

class OrderItem {
  final String name;
  final int quantity;
  final double price;
  final String imageUrl;
  final String productId;
  final String variantId;

  OrderItem({
    required this.name,
    required this.quantity,
    required this.price,
    required this.imageUrl,
    required this.productId,
    required this.variantId,
  });
}

class Order {
  final String id;
  final String orderNumber;
  final String date;
  final String status;
  final String orderStatus;
  final String deliveryStatus;
  final String? deliveryPartnerName;
  final String? deliveryPartnerPhone;
  final String? deliveryPartnerPhoto;
  final String? vehicleType;
  final String? vehicleNumber;
  final double? customerLat;
  final double? customerLng;
  final List<OrderItem> items;
  final double total;
  final double discount;

  Order({
    required this.id,
    required this.orderNumber,
    required this.date,
    required this.status,
    this.orderStatus = '',
    this.deliveryStatus = '',
    this.deliveryPartnerName,
    this.deliveryPartnerPhone,
    this.deliveryPartnerPhoto,
    this.vehicleType,
    this.vehicleNumber,
    this.customerLat,
    this.customerLng,
    required this.items,
    required this.total,
    required this.discount,
  });

  String get itemsSummary {
    if (items.isEmpty) return "No items";
    return items.map((e) => "${e.name} (${e.quantity})").join(", ");
  }

  int get totalItemCount => items.fold(0, (sum, item) => sum + item.quantity);

  bool get isTerminal {
    final values = [
      status.trim().toLowerCase(),
      orderStatus.trim().toLowerCase(),
      deliveryStatus.trim().toLowerCase(),
    ];
    return values.any(
      (v) => const {
        'delivered',
        'completed',
        'cancelled',
        'rejected',
        'delivery_failed',
      }.contains(v),
    );
  }

  bool get isActive => !isTerminal;

  String get _effectiveStage {
    final del = deliveryStatus.trim().toLowerCase();
    final ord = orderStatus.trim().toLowerCase();
    final st = status.trim().toLowerCase();

    if (del == 'arrived_at_customer') return 'arrived_at_customer';
    if (del == 'out_for_delivery' ||
        del == 'picked_up' ||
        st == 'out_for_delivery') {
      return 'out_for_delivery';
    }
    if (del == 'customer_unavailable') return 'customer_unavailable';
    if (del == 'arrived_at_pickup') return 'arrived_at_pickup';
    if (del == 'assigned') return 'assigned';
    if (ord == 'ready_for_pickup' || st == 'ready_for_pickup')
      return 'ready_for_pickup';
    if (ord == 'processing' || st == 'preparing') return 'preparing';
    if (del == 'searching_delivery_partner') return 'searching_partner';
    return 'confirmed';
  }

  int get liveStep {
    switch (_effectiveStage) {
      case 'arrived_at_customer':
      case 'out_for_delivery':
      case 'customer_unavailable':
        return 3;
      case 'arrived_at_pickup':
      case 'assigned':
      case 'ready_for_pickup':
        return 2;
      case 'preparing':
      case 'searching_partner':
        return 1;
      default:
        return 0;
    }
  }

  String get liveTitle {
    switch (_effectiveStage) {
      case 'arrived_at_customer':
        return 'Arrived at your doorstep';
      case 'out_for_delivery':
        return 'Order is on the way';
      case 'customer_unavailable':
        return 'Partner waiting at location';
      case 'arrived_at_pickup':
        return 'Partner at store';
      case 'assigned':
        return 'Delivery partner assigned';
      case 'ready_for_pickup':
        return 'Order packed & ready';
      case 'preparing':
        return 'Preparing your order';
      case 'searching_partner':
        return 'Finding delivery partner';
      default:
        return 'Order confirmed';
    }
  }

  String get liveSubtitle {
    switch (_effectiveStage) {
      case 'arrived_at_customer':
        return 'Please collect your order';
      case 'out_for_delivery':
        return 'Out for delivery • Arriving soon';
      case 'customer_unavailable':
        return 'Unable to reach you • Check phone';
      case 'arrived_at_pickup':
        return 'Picking up your items';
      case 'assigned':
        return 'Heading to store for pickup';
      case 'ready_for_pickup':
        return 'Waiting for partner pickup';
      case 'preparing':
        return 'Packing your items with care';
      case 'searching_partner':
        return 'Assigning nearest delivery partner';
      default:
        return 'We have received your order';
    }
  }
}

class OrderService {
  static final OrderService _instance = OrderService._internal();
  factory OrderService() => _instance;
  OrderService._internal() {
    _initAuthAndSocket();
  }

  static String get baseUrl => SettingsService.baseUrl;

  final ValueNotifier<List<Order>> orders = ValueNotifier([]);
  Timer? _pollingTimer;
  io.Socket? _socket;
  String? _socketUserId;

  void _initAuthAndSocket() {
    try {
      FirebaseAuth.instance.authStateChanges().listen((User? user) {
        if (user != null) {
          fetchMyOrders();
          _connectSocket(user);
          _startPolling();
        } else {
          _pollingTimer?.cancel();
          _disconnectSocket();
          orders.value = [];
        }
      });
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        fetchMyOrders();
        _connectSocket(currentUser);
        _startPolling();
      }
    } catch (_) {
      // Firebase may not be initialized in unit/widget tests
    }
  }

  Future<void> _connectSocket(User user) async {
    if (_socket != null && _socket!.connected && _socketUserId == user.uid) {
      return;
    }
    try {
      final token = await user.getIdToken();
      if (token == null) return;
      _disconnectSocket();

      final socketUrl = baseUrl.replaceAll('/api/v1', '');
      _socketUserId = user.uid;
      _socket = io.io(
        socketUrl,
        io.OptionBuilder()
            .setTransports(['websocket'])
            .setAuth({'token': token})
            .enableAutoConnect()
            .enableReconnection()
            .build(),
      );

      void refreshFromSocket(dynamic _) {
        fetchMyOrders(isPolling: true);
      }

      _socket!.on('order_status_updated', refreshFromSocket);
      _socket!.on('delivery_assigned', refreshFromSocket);
      _socket!.on('delivery_step_updated', refreshFromSocket);
      _socket!.on('new_order', refreshFromSocket);
      _socket!.connect();
    } catch (e) {
      debugPrint('OrderService socket error: $e');
    }
  }

  void _disconnectSocket() {
    _socket?.dispose();
    _socket = null;
    _socketUserId = null;
  }

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 15), (timer) {
      try {
        if (FirebaseAuth.instance.currentUser != null) {
          fetchMyOrders(isPolling: true);
        }
      } catch (_) {}
    });
  }

  Future<bool> checkout({
    required Map<String, CartItem> items,
    required String deliveryAddressId,
    required String paymentMethod,
    String? customerNotes,
    String? deliveryTimePref,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return false;
      final token = await user.getIdToken();

      final List<Map<String, dynamic>> itemsPayload = items.values
          .map(
            (item) => {
              "productId": item.productId,
              "variantId": item.variantId,
              "quantity": item.quantity,
            },
          )
          .toList();

      final payload = {
        "items": itemsPayload,
        "deliveryAddressId": deliveryAddressId,
        "paymentMethod": paymentMethod,
        if (customerNotes != null) "customerNotes": customerNotes,
        if (deliveryTimePref != null) "deliveryTimePref": deliveryTimePref,
      };

      final response = await http.post(
        Uri.parse('$baseUrl/orders/checkout'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode(payload),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        // Fetch new orders after successful checkout
        await fetchMyOrders();
        return true;
      }

      debugPrint('Checkout failed: ${response.statusCode} - ${response.body}');
      return false;
    } catch (e) {
      debugPrint('Error during checkout: $e');
      return false;
    }
  }

  Future<void> fetchMyOrders({bool isPolling = false}) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      final token = await user.getIdToken();

      final response = await http.get(
        Uri.parse('$baseUrl/orders/me'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          final List<dynamic> ordersJson = data['data'];
          final List<Order> loadedOrders = ordersJson.map((json) {
            final itemsList = (json['items'] as List<dynamic>)
                .map(
                  (itemJson) => OrderItem(
                    name: itemJson['name'],
                    quantity: itemJson['quantity'],
                    price: itemJson['unitPricePaise'] / 100.0,
                    imageUrl: itemJson['imageUrl'] ?? 'assets/images/1L.png',
                    productId: itemJson['productId'] ?? '',
                    variantId: itemJson['variantId'] ?? '',
                  ),
                )
                .toList();

            final partner = json['deliveryPartner'] is Map
                ? Map<String, dynamic>.from(json['deliveryPartner'])
                : null;
            final partnerDetails = partner?['deliveryDetails'] is Map
                ? Map<String, dynamic>.from(partner!['deliveryDetails'])
                : null;
            final coords = json['deliveryAddressSnapshot']?['location']?['coordinates'];
            double? lat;
            double? lng;
            if (coords is List && coords.length >= 2) {
              lng = (coords[0] as num?)?.toDouble();
              lat = (coords[1] as num?)?.toDouble();
            }

            return Order(
              id: json['_id'],
              orderNumber: json['orderNumber'] ?? 'Unknown',
              date: DateTime.parse(
                json['createdAt'],
              ).toLocal().toString().split('.')[0], // Format basic date string
              status: json['status'] ?? '',
              orderStatus: json['orderStatus'] ?? '',
              deliveryStatus: json['deliveryStatus'] ?? '',
              deliveryPartnerName: partner?['displayName']?.toString(),
              deliveryPartnerPhone: partner?['phone']?.toString(),
              deliveryPartnerPhoto: partner?['photoUrl']?.toString(),
              vehicleType: partnerDetails?['vehicleType']?.toString(),
              vehicleNumber: partnerDetails?['vehicleNumber']?.toString(),
              customerLat: lat,
              customerLng: lng,
              items: itemsList,
              total: json['totalPaise'] / 100.0,
              discount: (json['discountPaise'] ?? 0) / 100.0,
            );
          }).toList();
          // Check for status changes and show notification
          if (orders.value.isNotEmpty && isPolling) {
            for (var newOrder in loadedOrders) {
              try {
                final oldOrder = orders.value.firstWhere(
                  (o) => o.id == newOrder.id,
                );
                if (oldOrder.status != newOrder.status ||
                    oldOrder.orderStatus != newOrder.orderStatus ||
                    oldOrder.deliveryStatus != newOrder.deliveryStatus) {
                  // Status changed!
                  if (SettingsService().pushNotificationsEnabled.value) {
                    showTopNotification(
                      newOrder.liveTitle,
                      'Order #${newOrder.orderNumber}: ${newOrder.liveSubtitle}',
                    );
                  }
                }
              } catch (e) {
                // New order that wasn't in the list before, ignore
              }
            }
          }

          orders.value = loadedOrders;
        }
      } else {
        debugPrint(
          'Failed to fetch orders: ${response.statusCode} - ${response.body}',
        );
      }
    } catch (e) {
      debugPrint('Error fetching orders: $e');
    }
  }

  Future<bool> deleteOrder(String orderId) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return false;
      final token = await user.getIdToken();

      final url = Uri.parse('$baseUrl/orders/me/$orderId');
      final response = await http.delete(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        // Remove from local list
        final currentOrders = List<Order>.from(orders.value);
        currentOrders.removeWhere((o) => o.id == orderId);
        orders.value = currentOrders;
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error deleting order: $e');
      return false;
    }
  }
}
