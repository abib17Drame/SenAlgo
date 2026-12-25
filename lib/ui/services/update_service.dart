import '../../core/update/release_info.dart';
import 'update_service_web.dart' if (dart.library.io) 'update_service_io.dart';

/// Erreur de mise à jour, avec un message destiné à l'utilisateur.
class ErreurMiseAJour implements Exception {
  final String message;
  const ErreurMiseAJour(this.message);
  @override
  String toString() => message;
}

/// Recherche, télécharge et installe les nouvelles versions de SenAlgo.
abstract class ServiceMiseAJour {
  /// Service de la plateforme, `null` sur le Web, toujours à jour.
  static ServiceMiseAJour? courant() => creerService();

  /// Dernière version si elle est plus récente, sinon `null`.
  Future<VersionPubliee?> chercher();

  /// Télécharge et prépare la version. [progression] va de 0 à 1.
  Future<void> telecharger(VersionPubliee version, void Function(double) progression);

  /// Installe la version préparée. Sur ordinateur, l'application redémarre.
  Future<void> installer();
}
