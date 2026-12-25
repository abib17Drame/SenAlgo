import 'package:flutter/material.dart';

import '../theme.dart';
import 'animated_variable_row.dart';
import 'panel_shell.dart';
import 'empty_panel.dart';

/// Panneau listant les variables et leur valeur courante.
///
/// Extrait de `main_screen.dart` lors du découpage.
class VariablesPanel extends StatelessWidget {
  final Map<String, dynamic> variables;

  const VariablesPanel({super.key, required this.variables});

  @override
  Widget build(BuildContext context) {
    return PanelShell(
      title: 'Variables',
      actions: [Padding(padding: const EdgeInsets.all(12), child: Text('${variables.length}', style: const TextStyle(fontSize: 12)))],
      icon: Icons.memory,
      child: variables.isEmpty ? const EmptyPanel(
        icon: Icons.data_object_rounded, title: 'Tes variables, en direct',
        description: 'Lance un programme ou avance pas à pas pour suivre les valeurs ici.',
      ) : Column(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            // Les deux libellés sont `Flexible` + ellipsis : le panneau
            // Variables peut être redimensionné très étroit (split-view), et
            // un Row rigide déborderait alors de quelques pixels.
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'Nom',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: SenAlgoTheme.muted, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
                SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Valeur',
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: TextStyle(color: SenAlgoTheme.muted, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white10, height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(8),
              children: variables.entries
                  .map((e) => AnimatedVariableRow(name: e.key, value: e.value))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}
