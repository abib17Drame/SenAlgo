import 'package:flutter/material.dart';
import 'package:flutter_code_editor/flutter_code_editor.dart';
// ignore_for_file: implementation_imports
import 'package:flutter_code_editor/src/code_field/actions/enter_key.dart';
import 'package:flutter_code_editor/src/code_field/actions/tab.dart';

import '../editor_highlight.dart';
import 'code_history.dart';
import 'senalgo_analyzer.dart';
import 'senalgo_enter_modifier.dart';

/// Un contrôleur d'éditeur complet : couleurs, erreurs, indentation, annulation.
SenAlgoCodeController creerEditeur(String texte) {
  final c = SenAlgoCodeController(
    text: texte,
    language: SenAlgoMode.grammaire,
    analyzer: const SenAlgoAnalyzer(),
    modifiers: [
      const SenAlgoEnterModifier(),
      ...CodeController.defaultCodeModifiers.where((m) => m.char != '\n'),
    ],
  );
  // Crée l'historique avant la première frappe, sinon elle n'est pas annulable.
  c.historyController;

  c.actions[UndoTextIntent] = CallbackAction<UndoTextIntent>(onInvoke: (_) => c.undoEdit());
  c.actions[RedoTextIntent] = CallbackAction<RedoTextIntent>(onInvoke: (_) => c.redoEdit());

  // Entrée et Tab ne complètent un mot que si c'est sans risque.
  c.actions[EnterKeyIntent] = CallbackAction<Intent>(
    onInvoke: (_) {
      if (c.completionApplicable) {
        c.insertSelectedWord();
        return null;
      }
      final sel = c.selection;
      if (!sel.isValid) return null;

      // Le raccourci doit produire l'indentation et son curseur ensemble,
      // sans dépendre de la détection d'insertion du package sur le Web.
      final newValue = const SenAlgoEnterModifier().updateString(c.text, sel, c.params);
      if (newValue != null) c.value = newValue;
      return null;
    },
  );
  c.actions[TabKeyIntent] = CallbackAction<Intent>(
    onInvoke: (_) {
      if (c.completionApplicable) {
        c.insertSelectedWord();
      } else {
        c.insertStr('  ');
      }
      return null;
    },
  );
  return c;
}
