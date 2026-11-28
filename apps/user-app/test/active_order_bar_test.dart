import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:blinkit_clone/services/cart_service.dart';
import 'package:blinkit_clone/services/order_service.dart';
import 'package:blinkit_clone/widgets/active_order_bar.dart';
import 'package:blinkit_clone/widgets/floating_bottom_dock.dart';

Order _makeOrder({
  required String status,
  String orderStatus = '',
  String deliveryStatus = '',
  String? deliveryPartnerName,
}) {
  return Order(
    id: 'o1',
    orderNumber: 'ORD-1234',
    date: '2026-11-29 00:10',
    status: status,
    orderStatus: orderStatus,
    deliveryStatus: deliveryStatus,
    deliveryPartnerName: deliveryPartnerName,
    items: [
      OrderItem(
        name: 'Nilara 250 ml',
        quantity: 2,
        price: 15,
        imageUrl: 'assets/images/1L.png',
        productId: 'p1',
        variantId: 'v1',
      ),
    ],
    total: 177,
    discount: 0,
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('ActiveOrderBar shows live order updates and hides when delivered', (tester) async {
    OrderService().orders.value = [];

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ActiveOrderBar(),
        ),
      ),
    );

    expect(find.text('Track'), findsNothing);

    // 1. Placed / searching delivery partner
    OrderService().orders.value = [
      _makeOrder(
        status: 'confirmed',
        orderStatus: 'CONFIRMED',
        deliveryStatus: 'SEARCHING_DELIVERY_PARTNER',
      ),
    ];
    await tester.pump();

    expect(find.text('Finding delivery partner'), findsOneWidget);
    expect(find.textContaining('2 items • ₹177'), findsOneWidget);
    expect(find.text('Track'), findsOneWidget);

    // 2. Out for delivery update with real partner name
    OrderService().orders.value = [
      _makeOrder(
        status: 'out_for_delivery',
        orderStatus: 'CONFIRMED',
        deliveryStatus: 'OUT_FOR_DELIVERY',
        deliveryPartnerName: 'Sahil',
      ),
    ];
    await tester.pump();

    expect(find.text('Order is on the way'), findsOneWidget);
    expect(find.textContaining('Sahil'), findsOneWidget);
    expect(find.text('Track'), findsOneWidget);

    // 3. Delivered -> hides automatically
    OrderService().orders.value = [
      _makeOrder(
        status: 'delivered',
        orderStatus: 'COMPLETED',
        deliveryStatus: 'DELIVERED',
      ),
    ];
    await tester.pump();

    expect(find.text('Track'), findsNothing);
  });

  testWidgets('FloatingBottomDock stacks ActiveOrderBar and FloatingCartBar together', (tester) async {
    OrderService().orders.value = [
      _makeOrder(
        status: 'confirmed',
        orderStatus: 'CONFIRMED',
        deliveryStatus: 'ASSIGNED',
      ),
    ];
    CartService().items.value = {
      'p2': CartItem(
        productId: 'p2',
        variantId: 'v2',
        title: 'Nilara 1 Litre',
        imagePath: 'assets/images/1L.png',
        price: '₹30',
        quantity: 1,
      ),
    };

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FloatingBottomDock(),
        ),
      ),
    );

    expect(find.text('Delivery partner assigned'), findsOneWidget);
    expect(find.text('Track'), findsOneWidget);
    expect(find.text('1 item in cart'), findsOneWidget);
    expect(find.text('View Cart'), findsOneWidget);

    OrderService().orders.value = [];
    CartService().items.value = {};
  });
}
