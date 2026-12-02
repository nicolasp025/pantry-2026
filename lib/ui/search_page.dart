import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:pantry/data/repository_scope.dart';
import 'package:pantry/models/product.dart';
import 'package:pantry/ui/widgets/product_image.dart';

/// Écran de recherche sur le service.
///
/// La saisie est interprétée : faite uniquement de chiffres, c'est un
/// code-barres, lu directement ; sinon, c'est une recherche plein texte. La
/// longueur n'est pas vérifiée ici : c'est le service qui juge un code valide.
///
/// La recherche part à la validation du champ, pas à chaque frappe : une
/// requête par caractère saturerait le service (le debounce est le sujet de la
/// séance 5).
///
/// Les états de l'écran sont portés par un `FutureBuilder` ; l'exercice 2 le
/// remplace par une hiérarchie `sealed` à quatre cas.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  static final _digitsOnly = RegExp(r'^\d+$');

  final _controller = TextEditingController();

  /// Requête en cours ou terminée. `null` tant qu'aucune recherche n'est
  /// partie.
  Future<List<Product>>? _results;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final input = _controller.text.trim();
    if (input.isEmpty) {
      return;
    }
    // Le `Future` est créé ici, une fois, et non dans `build` : sinon chaque
    // reconstruction relancerait la requête.
    //
    // Corps entre accolades, et non `() => _results = …` : une affectation
    // renvoie la valeur affectée, ici un `Future`, et `setState` refuse un
    // callback qui renvoie un `Future`.
    setState(() {
      _results = _load(input);
    });
  }

  Future<List<Product>> _load(String input) async {
    final repository = RepositoryScope.of(context);
    if (_digitsOnly.hasMatch(input)) {
      final product = await repository.fetchByBarcode(input);
      return product == null ? const [] : [product];
    }
    final page = await repository.search(input);
    return page.products;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rechercher un produit')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _controller,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Nom, marque ou code-barres',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Rechercher',
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: _submit,
                ),
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _submit(),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Product>>(
              future: _results,
              builder: (context, snapshot) {
                if (_results == null) {
                  return const _Message(
                    icon: Icons.search,
                    text:
                        'Saisir un nom, une marque ou un code-barres, '
                        'puis valider.',
                  );
                }
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return _Message(
                    icon: Icons.cloud_off,
                    text: _errorText(snapshot.error),
                    action: FilledButton(
                      onPressed: _submit,
                      child: const Text('Réessayer'),
                    ),
                  );
                }
                final products = snapshot.data ?? const [];
                if (products.isEmpty) {
                  return const _Message(
                    icon: Icons.inventory_2_outlined,
                    text: 'Aucun produit trouvé.',
                  );
                }
                return ListView.builder(
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final product = products[index];
                    return _ResultTile(
                      product: product,
                      onTap: () => context.push('/add', extra: product),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Phrase affichée pour une panne. L'exercice 2 la remplace par un `switch`
  /// sur des erreurs nommées.
  static String _errorText(Object? error) {
    if (error is DioException) {
      return switch (error.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout =>
          'Le service met trop de temps à répondre.',
        DioExceptionType.connectionError =>
          'Le service est injoignable. Vérifier la connexion.',
        _ => 'Le service n’a pas pu répondre.',
      };
    }
    return 'La réponse du service est illisible.';
  }
}

/// Ligne de résultat : photo, nom, marque et contenance.
class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // La marque disparaît quand elle est absente, sans laisser de séparateur.
    final details = [?product.brand, ?product.quantity].join(' · ');

    return ListTile(
      onTap: onTap,
      leading: ProductImage(
        imageUrl: product.imageUrl,
        initial: product.initial,
        size: 48,
      ),
      title: Text(
        product.displayName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: details.isEmpty
          ? null
          : Text(details, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: const Icon(Icons.add),
    );
  }
}

/// Message centré : invitation, état vide ou erreur.
class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(
              text,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (action case final action?) ...[
              const SizedBox(height: 24),
              action,
            ],
          ],
        ),
      ),
    );
  }
}
