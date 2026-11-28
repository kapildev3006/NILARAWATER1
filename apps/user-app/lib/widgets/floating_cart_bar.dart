import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../screens/cart_screen.dart';
import '../services/cart_service.dart';

/// Floating bottom bar showing added cart items, total count, total price, and a View Cart action.
class FloatingCartBar extends StatelessWidget {
  final EdgeInsetsGeometry margin;

  const FloatingCartBar({
    super.key,
    this.margin = EdgeInsets.zero,
  });

  Widget _buildThumbnail(String imagePath) {
    return imagePath.startsWith('http')
        ? Image.network(
            imagePath,
            fit: BoxFit.cover,
            errorBuilder: (c, e, s) =>
                const Icon(Icons.water_drop, color: Color(0xFF0288D1), size: 20),
          )
        : Image.asset(
            imagePath,
            fit: BoxFit.cover,
            errorBuilder: (c, e, s) =>
                const Icon(Icons.water_drop, color: Color(0xFF0288D1), size: 20),
          );
  }

  Widget _buildLeadingThumbnails(List<CartItem> entries) {
    if (entries.length == 1) {
      return Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: _buildThumbnail(entries.first.imagePath),
        ),
      );
    }

    final preview = entries.take(3).toList();
    return SizedBox(
      width: preview.length * 16.0 + 22,
      height: 38,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: List.generate(preview.length, (index) {
          return Positioned(
            left: index * 16.0,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF00875A), width: 2),
              ),
              child: ClipOval(
                child: _buildThumbnail(preview[index].imagePath),
              ),
            ),
          );
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Map<String, CartItem>>(
      valueListenable: CartService().items,
      builder: (context, cartItems, child) {
        if (cartItems.isEmpty) {
          return const SizedBox.shrink();
        }

        final entries = cartItems.values.toList();
        final totalItems = CartService().getTotalItems();
        final totalPrice = CartService().getTotalPrice();
        final formattedTotal = totalPrice == totalPrice.roundToDouble()
            ? totalPrice.toInt().toString()
            : totalPrice.toStringAsFixed(2);
        final firstItem = entries.first;
        final itemSummary = entries.length == 1
            ? '${firstItem.title} • ₹$formattedTotal'
            : '${firstItem.title} + ${entries.length - 1} more • ₹$formattedTotal';

        return Padding(
          padding: margin,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CartScreen()),
                );
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF00875A),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    _buildLeadingThumbnails(entries),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$totalItems ${totalItems > 1 ? 'items' : 'item'} in cart',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            itemSummary,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontWeight: FontWeight.w500,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'View Cart',
                            style: GoogleFonts.outfit(
                              color: const Color(0xFF00875A),
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.arrow_forward_ios,
                            color: Color(0xFF00875A),
                            size: 12,
                          ),
                        ],
                      ),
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
