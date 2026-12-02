import 'package:pantry/models/product.dart';

class ProductDto {
  const ProductDto({
    required this.code,
    this.productName,
    this.productNameFr,
    this.brands,
    this.quantity,
    this.nutriscoreGrade,
    this.imageFrontSmallUrl,
    this.imageFrontUrl,
    this.categoriesTagsFr = const [],
  });

  factory ProductDto.fromJson(Map<String, dynamic> json) {
    final code = json['code'];
    if (code is! String || code.isEmpty) {
      throw FormatException('Fiche produit sans code-barres', json);
    }
    final categories = json['categories_tags_fr'];

    return ProductDto(
      code: code,
      productName: _string(json['product_name']),
      productNameFr: _string(json['product_name_fr']),
      brands: _string(json['brands']),
      quantity: _string(json['quantity']),
      nutriscoreGrade: _string(json['nutriscore_grade']),
      imageFrontSmallUrl: _string(json['image_front_small_url']),
      imageFrontUrl: _string(json['image_front_url']),
      categoriesTagsFr: categories is List
          ? categories.whereType<String>().toList()
          : const [],
    );
  }

  final String code;
  final String? productName;
  final String? productNameFr;
  final String? brands;
  final String? quantity;
  final String? nutriscoreGrade;
  final String? imageFrontSmallUrl;
  final String? imageFrontUrl;
  final List<String> categoriesTagsFr;

  static const _nutriScoreGrades = {'a', 'b', 'c', 'd', 'e'};

  Product toProduct() {
    final grade = _blankToNull(nutriscoreGrade)?.toLowerCase();

    return Product(
      barcode: code,
      name: _blankToNull(productNameFr) ?? _blankToNull(productName),
      brand: _blankToNull(brands),
      quantity: _blankToNull(quantity),
      nutriScore: _nutriScoreGrades.contains(grade) ? grade : null,
      imageUrl: _blankToNull(imageFrontSmallUrl),
      largeImageUrl: _blankToNull(imageFrontUrl),
      categories: [
        for (final c in categoriesTagsFr) ?_blankToNull(c),
      ],
    );
  }

  static String? _string(Object? value) => value is String ? value : null;

  static String? _blankToNull(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
