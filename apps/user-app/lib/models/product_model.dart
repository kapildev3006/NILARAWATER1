class ProductVariant {
  final String id;
  final String sku;
  final int pricePaise;
  final int discountPricePaise;
  final int stockQuantity;
  final String unit;
  final double weightOrVolume;

  ProductVariant({
    required this.id,
    required this.sku,
    required this.pricePaise,
    required this.discountPricePaise,
    required this.stockQuantity,
    required this.unit,
    required this.weightOrVolume,
  });

  factory ProductVariant.fromJson(Map<String, dynamic> json) {
    return ProductVariant(
      id: json['_id'] ?? '',
      sku: json['sku'] ?? '',
      pricePaise: json['pricePaise'] ?? 0,
      discountPricePaise: json['discountPricePaise'] ?? json['pricePaise'] ?? 0,
      stockQuantity: json['stockQuantity'] ?? 0,
      unit: json['unit'] ?? 'piece',
      weightOrVolume: (json['weightOrVolume'] ?? 1).toDouble(),
    );
  }
}

class ProductModel {
  final String id;
  final String name;
  final String slug;
  final String description;
  final List<String> images;
  final List<ProductVariant> variants;
  final bool isActive;
  final String? categoryName;
  final String? categorySlug;

  ProductModel({
    required this.id,
    required this.name,
    required this.slug,
    required this.description,
    required this.images,
    required this.variants,
    required this.isActive,
    this.categoryName,
    this.categorySlug,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    List<ProductVariant> parsedVariants = [];
    if (json['variants'] != null) {
      json['variants'].forEach((v) {
        parsedVariants.add(ProductVariant.fromJson(v));
      });
    }

    return ProductModel(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      slug: json['slug'] ?? '',
      description: json['description'] ?? '',
      images: json['images'] != null ? List<String>.from(json['images']) : [],
      variants: parsedVariants,
      isActive: json['isActive'] ?? true,
      categoryName: json['category'] != null ? json['category']['name'] : null,
      categorySlug: json['category'] != null ? json['category']['slug'] : null,
    );
  }

  // Getters for UI convenience
  String get displayPrice => '₹${((variants.isNotEmpty ? variants.first.discountPricePaise : 0) / 100).toStringAsFixed(0)}';
  String get originalPrice => '₹${((variants.isNotEmpty ? variants.first.pricePaise : 0) / 100).toStringAsFixed(0)}';
  String get displayImage => images.isNotEmpty ? images.first : '';
  
  // Tags/badges logic based on name/category/stock for now, since tags are not directly in schema
  List<String> get displayTags {
    if (matchesCategory('water')) return ['WATER'];
    if (matchesCategory('oil')) return ['OIL'];
    if (matchesCategory('dairy')) return ['DAIRY'];
    return ['NEW'];
  }

  /// Matches category tabs (e.g. "Water") against backend names/slugs like "Water bottled" / "water-bottled".
  bool matchesCategory(String category) {
    final target = category.trim().toLowerCase();
    if (target.isEmpty) return true;
    final catName = categoryName?.trim().toLowerCase() ?? '';
    final catSlug = categorySlug?.trim().toLowerCase() ?? '';
    return catName == target ||
        catSlug == target ||
        catName.contains(target) ||
        catSlug.contains(target);
  }

  static final RegExp _volumePattern = RegExp(
    r'(\d+(?:\.\d+)?)\s*(ml|l|litre|liter|litres|liters|g|gm|kg)\b',
    caseSensitive: false,
  );

  static String _normalizeUnit(String unit) {
    final u = unit.trim().toLowerCase();
    if (u == 'litre' || u == 'liter' || u == 'litres' || u == 'liters') return 'l';
    if (u == 'gm') return 'g';
    return u;
  }

  static String _formatAmount(double value) {
    return value == value.roundToDouble() ? value.toInt().toString() : value.toString();
  }

  bool _hasVariantVolume(String amount, String unit) {
    final parsed = double.tryParse(amount);
    final normalizedAmount = parsed != null ? _formatAmount(parsed) : amount;
    final targetUnit = _normalizeUnit(unit);
    for (final v in variants) {
      if (_formatAmount(v.weightOrVolume) == normalizedAmount &&
          _normalizeUnit(v.unit) == targetUnit) {
        return true;
      }
    }
    return false;
  }

  bool _matchesSingleClause(String clause) {
    final trimmed = clause.trim().toLowerCase();
    if (trimmed.isEmpty) return true;

    final nameLower = name.toLowerCase();
    final compactName = nameLower.replaceAll(' ', '');
    if (compactName.contains(trimmed.replaceAll(' ', ''))) return true;

    final textCorpus = '$nameLower ${description.toLowerCase()} ${slug.toLowerCase()}';
    final volumeMatch = _volumePattern.firstMatch(trimmed);
    if (volumeMatch != null) {
      final rawAmount = volumeMatch.group(1)!;
      final parsed = double.tryParse(rawAmount);
      final amount = parsed != null ? _formatAmount(parsed) : rawAmount;
      final unit = _normalizeUnit(volumeMatch.group(2)!);
      final unitAlt = unit == 'l' ? 'l|litre|liter|litres|liters' : RegExp.escape(unit);

      final bool volumeMatches = _hasVariantVolume(amount, unit) ||
          RegExp('(?:^|\\b|\\s)${RegExp.escape(amount)}\\s*(?:$unitAlt)(?:\\b|\\s|\$)',
                  caseSensitive: false)
              .hasMatch(nameLower);

      if (!volumeMatches) return false;

      final remainder = trimmed
          .replaceFirst(volumeMatch.group(0)!, ' ')
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty && !const {'can', 'jar', 'bottle', 'pack'}.contains(w))
          .toList();

      return remainder.every((word) => textCorpus.contains(word));
    }

    final words = trimmed.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    return words.every((word) {
      if (textCorpus.contains(word)) return true;
      if (word.length > 3 && word.endsWith('s')) {
        return textCorpus.contains(word.substring(0, word.length - 1));
      }
      return false;
    });
  }

  /// Matches subcategory chip labels and banner search queries (including variant volumes).
  bool matchesFilter(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return true;
    return trimmed.split(RegExp(r'[|&,]')).any(_matchesSingleClause);
  }
  
  String get variantId => variants.isNotEmpty ? variants.first.id : '';
}
