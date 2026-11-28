import 'package:flutter_test/flutter_test.dart';
import 'package:blinkit_clone/models/product_model.dart';

ProductModel _makeProduct({
  required String name,
  String slug = '',
  String description = '',
  String? categoryName,
  String? categorySlug,
  double weightOrVolume = 1,
  String unit = 'l',
}) {
  return ProductModel(
    id: name,
    name: name,
    slug: slug.isEmpty ? name.toLowerCase().replaceAll(' ', '-') : slug,
    description: description,
    images: const [],
    variants: [
      ProductVariant(
        id: 'v1',
        sku: 'SKU-$name',
        pricePaise: 2000,
        discountPricePaise: 1500,
        stockQuantity: 10,
        unit: unit,
        weightOrVolume: weightOrVolume,
      ),
    ],
    isActive: true,
    categoryName: categoryName,
    categorySlug: categorySlug,
  );
}

void main() {
  group('ProductModel category & filter matching', () {
    final nilarBottle = _makeProduct(
      name: 'nilar bottle',
      description: 'fresh and premium quality',
      categoryName: 'Water bottled',
      categorySlug: 'water-bottled',
      weightOrVolume: 250,
      unit: 'ml',
    );
    final water250 = _makeProduct(
      name: 'Nilara 250 ml',
      categoryName: 'Water bottled',
      categorySlug: 'water-bottled',
      weightOrVolume: 250,
      unit: 'ml',
    );
    final water500 = _makeProduct(
      name: 'Nilara 500 ml',
      categoryName: 'Water bottled',
      categorySlug: 'water-bottled',
      weightOrVolume: 500,
      unit: 'ml',
    );
    final water1L = _makeProduct(
      name: 'Nilara 1 Litre',
      categoryName: 'Water bottled',
      categorySlug: 'water-bottled',
      weightOrVolume: 1,
      unit: 'l',
    );
    final water10L = _makeProduct(
      name: 'Nilara 10L Water Jar',
      categoryName: 'Water bottled',
      categorySlug: 'water-bottled',
      weightOrVolume: 10,
      unit: 'l',
    );
    final water20L = _makeProduct(
      name: 'Nilara 20L Water Jar',
      categoryName: 'Water bottled',
      categorySlug: 'water-bottled',
      weightOrVolume: 20,
      unit: 'l',
    );
    final mustard1L = _makeProduct(
      name: 'Nilara Mustard Oil 1 L',
      categoryName: 'Oil',
      categorySlug: 'oil',
      weightOrVolume: 1,
      unit: 'l',
    );
    final mustard5L = _makeProduct(
      name: 'Nilara Mustard Oil 5 L',
      categoryName: 'Oil',
      categorySlug: 'oil',
      weightOrVolume: 5,
      unit: 'l',
    );
    final paneer = _makeProduct(
      name: 'Fresh Malai Paneer 200g',
      categoryName: 'Dairy',
      categorySlug: 'dairy',
      weightOrVolume: 200,
      unit: 'g',
    );
    final toorDal = _makeProduct(
      name: 'Tata Sampann Toor Dal 1kg',
      categoryName: 'Grocery',
      categorySlug: 'grocery',
      weightOrVolume: 1,
      unit: 'kg',
    );

    test('matchesCategory matches Water bottled for Water tab and sets WATER tag', () {
      for (final p in [nilarBottle, water250, water500, water1L, water10L, water20L]) {
        expect(p.matchesCategory('Water'), isTrue);
        expect(p.matchesCategory('Oil'), isFalse);
        expect(p.displayTags, ['WATER']);
      }
      expect(mustard1L.matchesCategory('Oil'), isTrue);
      expect(mustard1L.matchesCategory('Water'), isFalse);
    });

    test('matchesFilter handles Water size chips and variant volumes accurately', () {
      expect(nilarBottle.matchesFilter('250 ml'), isTrue);
      expect(water250.matchesFilter('250 ml'), isTrue);
      expect(water500.matchesFilter('250 ml'), isFalse);

      expect(water500.matchesFilter('500 ml'), isTrue);
      expect(water1L.matchesFilter('1 Litre'), isTrue);
      expect(water10L.matchesFilter('1 Litre'), isFalse);
      expect(water20L.matchesFilter('1 Litre'), isFalse);

      expect(water20L.matchesFilter('20 L Can'), isTrue);
      expect(water10L.matchesFilter('20 L Can'), isFalse);
      expect(water20L.matchesFilter('5 L Jar'), isFalse);
      expect(water20L.matchesFilter('20l|can'), isTrue);
    });

    test('matchesFilter handles Oil, Dairy, and Grocery subcategory chips', () {
      expect(mustard1L.matchesFilter('Mustard Oil 1L'), isTrue);
      expect(mustard5L.matchesFilter('Mustard Oil 1L'), isFalse);
      expect(mustard5L.matchesFilter('Mustard Oil 5L'), isTrue);

      expect(paneer.matchesFilter('Paneer & Curd'), isTrue);
      expect(toorDal.matchesFilter('Dals & Pulses'), isTrue);
    });
  });
}
