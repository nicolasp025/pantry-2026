import 'package:dio/dio.dart';

import 'package:pantry/data/product_dto.dart';
import 'package:pantry/models/product.dart';

/// Une page de résultats, telle que l'écran la consomme.
///
/// Fournie : sa forme est imposée pour que le débrief compare les mêmes
/// rendus.
class ProductPage {
  const ProductPage({
    required this.products,
    required this.count,
    required this.page,
    required this.pageSize,
  });

  final List<Product> products;

  /// Nombre total de produits correspondant à la recherche, toutes pages
  /// confondues. À ne pas confondre avec `page_count`, qui est le nombre
  /// d'éléments de la page courante.
  final int count;

  final int page;
  final int pageSize;

  /// Vrai tant qu'une page suivante existe.
  bool get hasMore => page * pageSize < count;
}

/// Accès aux fiches produit du service.
///
/// Seule classe de l'application qui connaisse `dio`, des chemins d'API et des
/// enveloppes JSON. Les écrans manipulent des [Product] et des erreurs nommées,
/// jamais une `Response`. La séance 6 fournit ce repository par injection, et
/// un test peut le remplacer par un double sans toucher aux écrans.
class ProductRepository {
  ProductRepository(this._dio);

  final Dio _dio;

  /// Fiche d'un code-barres, ou `null` si le service n'en a pas.
  ///
  Future<Product?> fetchByBarcode(
    String barcode, {
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get<Object?>(
      'api/v2/product/${Uri.encodeComponent(barcode)}.json',
      cancelToken: cancelToken,
    );

    if (response.statusCode == 404) {
      return null;
    }
    _throwUnlessOk(response);

    final body = _jsonObject(response);
    final product = body['product'];
    if (body['status'] != 1 || product is! Map<String, dynamic>) {
      return null;
    }
    return ProductDto.fromJson(product).toProduct();
  }

  Future<ProductPage> search(
    String terms, {
    int page = 1,
    int pageSize = 20,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get<Object?>(
      'api/v2/search',
      queryParameters: {
        'search_terms': terms,
        'page': page,
        'page_size': pageSize,
      },
      cancelToken: cancelToken,
    );
    _throwUnlessOk(response);

    final body = _jsonObject(response);
    final products = body['products'];

    return ProductPage(
      products: products is List
          ? [
              for (final json in products.whereType<Map<String, dynamic>>())
                ProductDto.fromJson(json).toProduct(),
            ]
          : const [],
      count: _int(body['count']) ?? 0,
      page: _int(body['page']) ?? page,
      pageSize: _int(body['page_size']) ?? pageSize,
    );
  }

  static void _throwUnlessOk(Response<Object?> response) {
    final status = response.statusCode ?? 0;
    if (status < 200 || status >= 300) {
      throw DioException.badResponse(
        statusCode: status,
        requestOptions: response.requestOptions,
        response: response,
      );
    }
  }

  static Map<String, dynamic> _jsonObject(Response<Object?> response) {
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return data;
    }
    throw FormatException('Réponse illisible', data);
  }

  static int? _int(Object? value) => value is num ? value.toInt() : null;
}
