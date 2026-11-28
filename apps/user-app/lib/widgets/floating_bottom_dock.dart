import 'package:flutter/material.dart';
import '../services/cart_service.dart';
import '../services/order_service.dart';
import 'active_order_bar.dart';
import 'floating_cart_bar.dart';

/// Stacks the live active order bar and floating cart bar cleanly at the bottom of screens.
class FloatingBottomDock extends StatelessWidget {
  final EdgeInsetsGeometry margin;

  const FloatingBottomDock({
    super.key,
    this.margin = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<Order>>(
      valueListenable: OrderService().orders,
      builder: (context, orders, _) {
        final hasActiveOrder = orders.any((o) => o.isActive);
        return ValueListenableBuilder<Map<String, CartItem>>(
          valueListenable: CartService().items,
          builder: (context, cartItems, _) {
            final hasCartItems = cartItems.isNotEmpty;
            if (!hasActiveOrder && !hasCartItems) {
              return const SizedBox.shrink();
            }

            return Padding(
              padding: margin,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasActiveOrder) const ActiveOrderBar(),
                  if (hasActiveOrder && hasCartItems) const SizedBox(height: 8),
                  if (hasCartItems) const FloatingCartBar(),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
