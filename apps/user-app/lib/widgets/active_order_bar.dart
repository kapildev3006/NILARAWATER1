import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../screens/order_tracking_screen.dart';
import '../services/order_service.dart';

/// Floating bottom bar displaying live updates for the latest active (undelivered) order.
class ActiveOrderBar extends StatelessWidget {
  final EdgeInsetsGeometry margin;

  const ActiveOrderBar({
    super.key,
    this.margin = EdgeInsets.zero,
  });

  IconData _statusIcon(int step) {
    switch (step) {
      case 3:
        return Icons.delivery_dining;
      case 2:
        return Icons.inventory_2_outlined;
      case 1:
        return Icons.autorenew;
      default:
        return Icons.receipt_long_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<Order>>(
      valueListenable: OrderService().orders,
      builder: (context, orders, child) {
        final activeOrders = orders.where((o) => o.isActive).toList();
        if (activeOrders.isEmpty) {
          return const SizedBox.shrink();
        }

        final activeOrder = activeOrders.first;
        final itemCount = activeOrder.totalItemCount;
        final formattedTotal = activeOrder.total == activeOrder.total.roundToDouble()
            ? activeOrder.total.toInt().toString()
            : activeOrder.total.toStringAsFixed(0);
        final firstImage = activeOrder.items.isNotEmpty ? activeOrder.items.first.imageUrl : '';
        final step = activeOrder.liveStep;
        final extraOrders = activeOrders.length > 1 ? ' • +${activeOrders.length - 1} active' : '';

        return Padding(
          padding: margin,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => OrderTrackingScreen(order: activeOrder),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0F172A), Color(0xFF1E3A5F)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: firstImage.startsWith('http')
                                ? Image.network(
                                    firstImage,
                                    fit: BoxFit.cover,
                                    errorBuilder: (c, e, s) => Icon(
                                      _statusIcon(step),
                                      color: const Color(0xFF38BDF8),
                                      size: 22,
                                    ),
                                  )
                                : Icon(
                                    _statusIcon(step),
                                    color: const Color(0xFF38BDF8),
                                    size: 22,
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    margin: const EdgeInsets.only(right: 6),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF22C55E),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      activeOrder.liveTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.outfit(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${activeOrder.deliveryPartnerName != null && activeOrder.deliveryPartnerName!.isNotEmpty ? '${activeOrder.deliveryPartnerName} • ' : ''}${activeOrder.liveSubtitle} • $itemCount ${itemCount == 1 ? 'item' : 'items'} • ₹$formattedTotal$extraOrders',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontWeight: FontWeight.w500,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: const Color(0xFF22C55E),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Track',
                                style: GoogleFonts.outfit(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(width: 3),
                              const Icon(
                                Icons.arrow_forward_ios,
                                color: Colors.white,
                                size: 11,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: List.generate(4, (idx) {
                        final isDone = idx <= step;
                        return Expanded(
                          child: Container(
                            height: 3,
                            margin: EdgeInsets.only(right: idx < 3 ? 4 : 0),
                            decoration: BoxDecoration(
                              color: isDone
                                  ? const Color(0xFF22C55E)
                                  : Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
