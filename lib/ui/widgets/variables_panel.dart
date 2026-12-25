import 'package:flutter/material.dart';

import '../../core/interpreter/interpreter.dart' show ArrayData;
import '../../core/trace/trace.dart';
import '../theme.dart';
import 'animated_variable_row.dart';
import 'empty_panel.dart';
import 'panel_shell.dart';
import 'tableau_anime.dart';

/// Panneau listant les variables et leur valeur courante.
///
/// Extrait de `main_screen.dart` lors du découpage.
class VariablesPanel extends StatelessWidget {
  final Map<String, dynamic> variables;

  /// Ce que le pas-à-pas vient de faire, pour animer les tableaux.
  final Etape? etape;

  /// Le programme, où l'on cherche les variables qui servent d'indices.
  final String source;

  /// Vitesse de la lecture automatique, et de quoi la changer.
  final int vitesse;
  final VoidCallback? onVitesse;

  const VariablesPanel({
    super.key,
    required this.variables,
    this.etape,
    this.source = '',
    this.vitesse = 1,
    this.onVitesse,
  });

  /// Au-delà, un dessin n'aide plus : on revient au texte.
  static const _casesMax = 200;

  Widget _ligne(String nom, dynamic valeur) {
    if (valeur is! ArrayData || valeur.values.isEmpty || valeur.values.length > _casesMax) {
      return AnimatedVariableRow(key: ValueKey(nom), name: nom, value: valeur);
    }
    return TableauAnime(
      key: ValueKey(nom),
      nom: nom,
      tableau: valeur,
      etape: etape,
      duree: Duration(milliseconds: 900 ~/ vitesse),
      curseurs: {
        if (etape != null)
          for (final c in curseursDe(source, nom))
            if (variables[c] case final int v) c: v,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final entete = TextStyle(color: SenAlgoTheme.muted, fontSize: 12, fontWeight: FontWeight.w600);
    return PanelShell(
      title: 'Variables',
      actions: [
        if (onVitesse != null)
          TextButton(
            onPressed: onVitesse,
            child: Text('Vitesse ×$vitesse', style: const TextStyle(fontSize: 12)),
          ),
        Padding(padding: const EdgeInsets.all(12), child: Text('${variables.length}', style: const TextStyle(fontSize: 12))),
      ],
      icon: Icons.memory,
      child: variables.isEmpty ? const EmptyPanel(
        icon: Icons.data_object_rounded, title: 'Tes variables, en direct',
        description: 'Lance un programme ou avance pas à pas pour suivre les valeurs ici.',
      ) : Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            // Les deux libellés sont `Flexible` + ellipsis : le panneau
            // Variables peut être redimensionné très étroit (split-view), et
            // un Row rigide déborderait alors de quelques pixels.
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(child: Text('Nom', overflow: TextOverflow.ellipsis, style: entete)),
                const SizedBox(width: 8),
                Flexible(child: Text('Valeur', overflow: TextOverflow.ellipsis, textAlign: TextAlign.right, style: entete)),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(8),
              // Les tableaux d'abord : c'est là que ça bouge.
              children: [
                for (final e in variables.entries) if (e.value is ArrayData) _ligne(e.key, e.value),
                for (final e in variables.entries) if (e.value is! ArrayData) _ligne(e.key, e.value),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
