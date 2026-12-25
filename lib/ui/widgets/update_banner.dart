import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/update/release_info.dart';
import '../../state/update_provider.dart';
import '../theme.dart';

/// Bandeau de mise à jour, au-dessus de l'éditeur. Absent s'il n'a rien à dire.
class UpdateBanner extends ConsumerWidget {
  /// Appelé juste avant l'installation, qui ferme l'application.
  final Future<void> Function() avantInstallation;

  const UpdateBanner({super.key, required this.avantInstallation});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final etat = ref.watch(miseAJourProvider);
    final maj = ref.read(miseAJourProvider.notifier);
    final numero = etat.version?.numero;
    final enTelechargement = etat.etape == EtapeMiseAJour.telechargement;

    final (IconData icone, String texte, String? action, VoidCallback? surAction) = switch (etat.etape) {
      EtapeMiseAJour.repos => (Icons.check, '', null, null),
      EtapeMiseAJour.recherche => (Icons.sync_rounded, 'Recherche d’une mise à jour…', null, null),
      EtapeMiseAJour.aJour => (Icons.check_circle_outline_rounded, 'SenAlgo est à jour (version $versionActuelle).', null, null),
      EtapeMiseAJour.disponible => (Icons.system_update_alt_rounded, 'SenAlgo $numero est disponible.', 'Mettre à jour', maj.telecharger),
      EtapeMiseAJour.telechargement => (Icons.downloading_rounded, 'Téléchargement : ${(etat.progression * 100).round()} %', null, null),
      EtapeMiseAJour.prete => (Icons.restart_alt_rounded, 'SenAlgo $numero est prêt. Ton programme est conservé.', 'Installer', () async {
        await avantInstallation();
        await maj.installer();
      }),
      EtapeMiseAJour.erreur => (Icons.error_outline_rounded, etat.message!, 'Réessayer',
        etat.version == null ? maj.chercher : maj.telecharger),
    };
    if (etat.etape == EtapeMiseAJour.repos) return const SizedBox.shrink();

    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
        decoration: BoxDecoration(
          color: SenAlgoTheme.raisedSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: SenAlgoTheme.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.only(left: 14, right: 4),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(children: [
                Icon(icone, size: 20, color: etat.etape == EtapeMiseAJour.erreur ? SenAlgoTheme.error : SenAlgoTheme.neonGreen),
                const SizedBox(width: 10),
                Expanded(child: Text(texte, style: const TextStyle(fontSize: 13))),
                if (action != null)
                  TextButton(
                    onPressed: surAction,
                    style: TextButton.styleFrom(foregroundColor: SenAlgoTheme.neonGreen),
                    child: Text(action),
                  ),
                if (!enTelechargement && etat.etape != EtapeMiseAJour.recherche)
                  IconButton(
                    tooltip: 'Plus tard',
                    onPressed: maj.plusTard,
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
              ]),
            ),
          ),
          if (enTelechargement)
            LinearProgressIndicator(
              value: etat.progression, minHeight: 3,
              color: SenAlgoTheme.neonGreen, backgroundColor: SenAlgoTheme.border,
            ),
        ]),
      ),
    );
  }
}
