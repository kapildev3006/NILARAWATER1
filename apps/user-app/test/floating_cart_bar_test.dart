import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:blinkit_clone/services/cart_service.dart';
import 'package:blinkit_clone/widgets/floating_cart_bar.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('FloatingCartBar dynamically shows added item and item count', (tester) async {
    CartService().items.value = {};

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FloatingCartBar(),
        ),
      ),
    );

    expect(find.text('View Cart'), findsNothing);

    CartService().items.value = {
      'p1': CartItem(
        productId: 'p1',
        variantId: 'v1',
        title: 'Nilara Mustard Oil 1 L',
        imagePath: 'assets/images/nilara1lmustardoil.png',
        price: '₹165',
        quantity: 1,
      ),
    };
    await tester.pump();

    expect(find.text('1 item in cart'), findsOneWidget);
    expect(find.text('Nilara Mustard Oil 1 L • ₹165'), findsOneWidget);
    expect(find.text('View Cart'), findsOneWidget);

    CartService().items.value = {
      'p1': CartItem(
        productId: 'p1',
        variantId: 'v1',
        title: 'Nilara Mustard Oil 1 L',
        imagePath: 'assets/images/nilara1lmustardoil.png',
        price: '₹165',
        quantity: 2,
      ),
      'p2': CartItem(
        productId: 'p2',
        variantId: 'v2',
        title: 'Nilara 1 Litre',
        imagePath: 'assets/images/1L.png',
        price: '₹30',
        quantity: 1,
      ),
    };
    await tester.pump();

    expect(find.text('3 items in cart'), findsOneWidget);
    expect(find.text('Nilara Mustard Oil 1 L + 1 more • ₹360'), findsOneWidget);

    CartService().items.value = {};
    await tester.pump();
    expect(find.text('View Cart'), findsNothing);
  });
}
