import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:pantry/models/product.dart';
import 'package:pantry/ui/widgets/product_image_placeholder.dart';

/// Écran « mon stock » : recherche, liste, retrait par balayage.
///
/// `products` est le stock complet, non filtré, `onProductAdded` reçoit le
/// produit que renvoie la route `/add`, et `onProductRemoved` le code-barres
/// du produit retiré.
class StockPage extends StatefulWidget {
  const StockPage({
    required this.products,
    required this.onProductAdded,
    required this.onProductRemoved,
    super.key,
  });

  /// Stock complet, dans l'ordre d'ajout. Le filtrage n'est pas fait ici.
  final List<Product> products;

  /// Appelé avec le produit renvoyé par la route `/add`.
  final ValueChanged<Product> onProductAdded;

  /// Appelé avec le code-barres du produit retiré du stock.
  final ValueChanged<String> onProductRemoved;

  @override
  State<StockPage> createState() => _StockPageState();
}

class _StockPageState extends State<StockPage> {
  /// Texte de recherche, normalisé en minuscules.
  String _query = '';

  /// Filtre sur le nom et la marque, sans distinction de casse. On filtre sur
  /// `name` et non `displayName` : sinon « produit » trouverait tous les
  /// produits sans nom, via leur libellé de repli.
  List<Product> get _filtered {
    if (_query.isEmpty) return widget.products;
    return widget.products.where((p) {
      final name = p.name?.toLowerCase() ?? '';
      final brand = p.brand?.toLowerCase() ?? '';
      return name.contains(_query) || brand.contains(_query);
    }).toList();
  }

  Future<void> _openAddForm() async {
    final product = await context.push<Product>('/product/add');
    if (product != null) widget.onProductAdded(product);
  }

  void _remove(Product product) {
    widget.onProductRemoved(product.barcode);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('${product.displayName} retiré du stock')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final products = _filtered;

    return Scaffold(
      appBar: AppBar(title: const Text('Mon stock')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Rechercher un produit ou une marque',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) =>
                  setState(() => _query = value.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: products.isEmpty
                ? Center(
                    child: Text(
                      _query.isEmpty
                          ? 'Le stock est vide'
                          : 'Aucun produit ne correspond à « $_query »',
                    ),
                  )
                : ListView.builder(
                    itemCount: products.length,
                    itemBuilder: (context, index) {
                      final product = products[index];
                      return Dismissible(
                        // Identité stable : le code-barres est unique dans le
                        // stock (voir `addProduct`).
                        key: ValueKey(product.barcode),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: Theme.of(context).colorScheme.errorContainer,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Icon(
                            Icons.delete,
                            color:
                                Theme.of(context).colorScheme.onErrorContainer,
                          ),
                        ),
                        onDismissed: (_) => _remove(product),
                        child: _ProductTile(
                          product: product,
                          onTap: () =>
                              context.go('/product/${product.barcode}'),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddForm,
        tooltip: 'Ajouter un produit',
        child: const Icon(Icons.add),
      ),
    );
  }
}

/// Ligne de la liste : vignette, nom tronqué, marque et péremption si
/// présentes.
class _ProductTile extends StatelessWidget {
  const _ProductTile({required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final brand = product.brand;
    final expiresOn = product.expiresOn;
    final details = [
      if (brand != null && brand.isNotEmpty) brand,
      if (expiresOn != null) 'Expire le ${_formatDate(expiresOn)}',
    ];

    return ListTile(
      leading: ProductImagePlaceholder(initial: product.initial, size: 40),
      title: Text(
        product.displayName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: details.isEmpty
          ? null
          : Text(
              details.join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
      onTap: onTap,
    );
  }

  static String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/${d.year}';
}
