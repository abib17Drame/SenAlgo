import 'package:flutter/services.dart';
import 'package:flutter_code_editor/flutter_code_editor.dart';
// ignore: implementation_imports
import 'package:flutter_code_editor/src/history/code_history_record.dart';

import 'senalgo_completion.dart';

/// Contrôleur de l'éditeur : complétion adaptée au langage, et historique qui
/// garde toujours un curseur valide.
class SenAlgoCodeController extends CodeController {
  SenAlgoCodeController({super.text, super.language, super.analyzer, super.modifiers});

  @override
  Future<void> generateSuggestions() async {
    final mots = selection.isValid && selection.isCollapsed
        ? completions(text, selection.start)
        : const <String>[];
    mots.isEmpty ? popupController.hide() : popupController.show(mots);
  }

  /// La suggestion choisie prolonge-t-elle vraiment le mot en cours ? La liste
  /// garde ses mots une fois masquée, il faut donc toujours vérifier.
  bool get completionApplicable {
    if (!popupController.shouldShow || !selection.isValid) return false;
    if (popupController.suggestions.isEmpty) return false;
    final mot = motAvant(text, selection.start);
    return mot.isNotEmpty &&
        sansAccents(popupController.getSelectedWord()).startsWith(sansAccents(mot));
  }

  @override
  void insertSelectedWord() {
    if (completionApplicable) {
      final curseur = selection.start;
      final debut = curseur - motAvant(text, curseur).length;
      final mot = popupController.getSelectedWord();
      value = TextEditingValue(
        text: text.replaceRange(debut, curseur + motApres(text, curseur).length, mot),
        selection: TextSelection.collapsed(offset: debut + mot.length),
      );
    }
    popupController.hide();
  }

  /// Une étape sans curseur ferait repartir l'historique : on le place après
  /// le texte qui change.
  @override
  void applyHistoryRecord(CodeHistoryRecord record) {
    if (record.selection.isValid) return super.applyHistoryRecord(record);
    final cible = record.code.visibleText;
    var fin = 0;
    while (fin < cible.length && fin < text.length &&
        cible[cible.length - 1 - fin] == text[text.length - 1 - fin]) {
      fin++;
    }
    super.applyHistoryRecord(CodeHistoryRecord(
      code: record.code,
      selection: TextSelection.collapsed(offset: cible.length - fin),
    ));
  }
}

/// Accès à l'historique de l'éditeur, le même pour les boutons et Ctrl+Z.
extension CodeHistory on CodeController {
  // ignore: invalid_use_of_visible_for_testing_member
  List<String> get _versions => [for (final r in historyController.stack) r.code.text];

  bool get canUndo {
    final versions = _versions;
    return versions.isNotEmpty && versions.first != fullText;
  }

  bool get canRedo {
    final versions = _versions;
    final current = versions.lastIndexOf(fullText);
    return current >= 0 && current < versions.length - 1;
  }

  void undoEdit() => _jusquAuChangement(historyController.undo);
  void redoEdit() => _jusquAuChangement(historyController.redo);

  /// Saute les étapes où seul le curseur a bougé.
  void _jusquAuChangement(void Function() etape) {
    final depart = fullText;
    for (var reste = _versions.length; reste >= 0 && fullText == depart; reste--) {
      etape();
    }
  }

  /// Remplace tout le programme en une étape annulable.
  void replaceProgram(String source) {
    fullText = source;
    historyController.beforeCodeControllerValueChanged(
      code: code,
      selection: const TextSelection.collapsed(offset: 0),
      isTextChanging: true,
    );
  }
}
