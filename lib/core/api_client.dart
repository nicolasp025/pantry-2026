import 'package:dio/dio.dart';

import 'package:pantry/data/fault_injection_interceptor.dart';
import 'package:pantry/data/offline_mocks_interceptor.dart';

/// URL de base du service interrogé par l'application : le service du cours,
/// par défaut.
///
/// La valeur est lue **à la compilation**, et n'est écrite dans aucun widget.
/// Une autre adresse se passe au lancement :
///
/// ```bash
/// flutter run -d chrome --dart-define=PANTRY_API_BASE_URL=http://localhost:8080/
/// ```
///
/// Le service du cours imite la forme d'Open Food Facts : mêmes chemins, mêmes
/// enveloppes. Changer cette URL suffit donc à passer du miroir à l'API
/// publique, sans modifier le code. La séance 10 distingue ce mécanisme,
/// `--dart-define`, des flavors (`--flavor`).
const String apiBaseUrl = String.fromEnvironment(
  'PANTRY_API_BASE_URL',
  defaultValue: 'https://pantry.systmd.tech/',
);

/// Sert les réponses depuis `assets/mocks/` au lieu du réseau.
///
/// Faux par défaut : l'application interroge le service du cours. Quand il est
/// injoignable, les mocks prennent le relais, par une option de lancement et
/// non par une modification de code :
///
/// ```bash
/// flutter run -d chrome --dart-define=PANTRY_OFFLINE=true
/// ```
const bool useOfflineMocks = bool.fromEnvironment('PANTRY_OFFLINE');

/// Construit le client HTTP de l'application.
///
/// À compléter. Deux réglages manquent dans `BaseOptions` :
///
///  - un délai de connexion et un délai de réception. Sans eux, une requête
///    sans réponse laisse l'écran en chargement indéfiniment : lancer
///    l'application avec `--dart-define=PANTRY_FAULT=timeout` le montre ;
///  - un `validateStatus`. Par défaut, `dio` lève une exception sur tout ce
///    qui n'est pas un `2xx`, y compris le `404` d'un produit absent, qui
///    n'est pourtant pas une panne.
///
/// L'URL de base et les deux intercepteurs sont fournis. Leur ordre compte :
/// le premier pose les paramètres de panne, le second les lit.
Dio createDio() {
  final dio = Dio(
    BaseOptions(
      baseUrl: apiBaseUrl,
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 5),
      // Les `4xx` sont des réponses du service (un `404` dit « produit
      // absent ») : le repository les lit. Les `5xx` restent des erreurs.
      validateStatus: (status) => status != null && status < 500,
    ),
  );

  dio.interceptors.add(FaultInjectionInterceptor());
  if (useOfflineMocks) {
    dio.interceptors.add(OfflineMocksInterceptor());
  }

  return dio;
}
