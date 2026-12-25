import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/update/release_info.dart';
import '../ui/services/update_service.dart';

enum EtapeMiseAJour { repos, recherche, aJour, disponible, telechargement, prete, erreur }

class EtatMiseAJour {
  final EtapeMiseAJour etape;
  final VersionPubliee? version;
  final double progression;
  final String? message;

  const EtatMiseAJour(this.etape, {this.version, this.progression = 0, this.message});
}

final serviceMiseAJourProvider = Provider<ServiceMiseAJour?>((ref) => ServiceMiseAJour.courant());

/// Déroule une mise à jour : recherche, téléchargement, installation.
class MiseAJourNotifier extends Notifier<EtatMiseAJour> {
  static const _cle = 'senalgo.derniere_recherche_maj';

  @override
  EtatMiseAJour build() => const EtatMiseAJour(EtapeMiseAJour.repos);

  ServiceMiseAJour? get _service => ref.read(serviceMiseAJourProvider);

  /// Recherche discrète au lancement, une fois par jour au plus.
  Future<void> chercherEnSilence({bool enDeveloppement = kDebugMode}) async {
    final service = _service;
    if (service == null || enDeveloppement) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final maintenant = DateTime.now().millisecondsSinceEpoch;
      final ecart = maintenant - (prefs.getInt(_cle) ?? 0);
      if (ecart >= 0 && ecart < Duration.millisecondsPerDay) return;
      final version = await service.chercher();
      await prefs.setInt(_cle, maintenant);
      if (version != null && ref.mounted && state.etape == EtapeMiseAJour.repos) {
        state = EtatMiseAJour(EtapeMiseAJour.disponible, version: version);
      }
    } catch (_) {
      // Hors ligne : on retentera au prochain lancement.
    }
  }

  /// Recherche demandée par l'utilisateur : le résultat est toujours affiché.
  Future<void> chercher() => _tenter(null, (service) async {
        state = const EtatMiseAJour(EtapeMiseAJour.recherche);
        final version = await service.chercher();
        state = version == null
            ? const EtatMiseAJour(EtapeMiseAJour.aJour)
            : EtatMiseAJour(EtapeMiseAJour.disponible, version: version);
      });

  Future<void> telecharger() async {
    final version = state.version;
    if (version == null || state.etape == EtapeMiseAJour.telechargement) return;
    await _tenter(version, (service) async {
      state = EtatMiseAJour(EtapeMiseAJour.telechargement, version: version);
      await service.telecharger(version, (p) {
        // Un pas d'un pour cent suffit à l'affichage.
        if (p - state.progression >= 0.01) {
          state = EtatMiseAJour(EtapeMiseAJour.telechargement, version: version, progression: p);
        }
      });
      state = EtatMiseAJour(EtapeMiseAJour.prete, version: version);
    });
  }

  Future<void> installer() => _tenter(state.version, (service) => service.installer());

  void plusTard() => state = const EtatMiseAJour(EtapeMiseAJour.repos);

  Future<void> _tenter(
      VersionPubliee? version, Future<void> Function(ServiceMiseAJour) action) async {
    final service = _service;
    if (service == null) return;
    try {
      await action(service);
    } catch (e) {
      state = EtatMiseAJour(
        EtapeMiseAJour.erreur,
        version: version,
        message: e is ErreurMiseAJour ? e.message : 'La mise à jour a échoué. Réessaie plus tard.',
      );
    }
  }
}

final miseAJourProvider =
    NotifierProvider<MiseAJourNotifier, EtatMiseAJour>(MiseAJourNotifier.new);
