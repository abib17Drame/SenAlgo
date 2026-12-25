import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_code_editor/flutter_code_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senalgo/main.dart';
import 'package:senalgo/ui/editor/completion_popup.dart';
import 'package:senalgo/ui/editor/senalgo_completion.dart';
import 'package:senalgo/ui/editor/wrapping_code_field.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Suggestions à l'endroit marqué par `|`.
List<String> _a(String source) =>
    completions(source.replaceFirst('|', ''), source.indexOf('|'));

const _tete = 'ALGORITHME T\nVARIABLES\n  a, b, somme : entier\nDEBUT\n';

void main() {
  group('Se tait quand il faut', () {
    final cas = {
      'une seule lettre': '$_tete  d|\nFIN',
      'une variable dans une condition': '$_tete  si a = b|\nFIN',
      'un mot déjà complet': '$_tete  si|\nFIN',
      'une variable complète': '$_tete  somme|\nFIN',
      'un commentaire': '$_tete  // de|\nFIN',
      'un bloc de commentaire': '$_tete  { note\n de| }\nFIN',
      'une chaîne': '$_tete  ecrire("de|")\nFIN',
      'le nom de l’algorithme': 'ALGORITHME de|',
      'un nom en cours de déclaration': 'ALGORITHME T\nVARIABLES\n  a, de|',
      'le milieu d’un mot': '$_tete  so|mme\nFIN',
    };
    for (final c in cas.entries) {
      test(c.key, () => expect(_a(c.value), isEmpty));
    }
  });

  group('Propose ce qui a du sens', () {
    test('une instruction en début de ligne', () {
      expect(_a('$_tete  ec|\nFIN'), ['ecrire', 'ecrireln']);
    });
    test('un seul « jusqu’à »', () => expect(_a('$_tete  ju|\nFIN'), ["jusqu'à"]));
    test('les variables d’abord', () => expect(_a('$_tete  a <- so|\nFIN'), ['somme']));
    test('alors après une condition', () => expect(_a('$_tete  si a = b al|\nFIN'), contains('alors')));
    test('les types après deux-points', () {
      expect(_a('ALGORITHME T\nVARIABLES\n  x : bo|'), ['booléen']);
      expect(_a('FONCTION f(x : en|'), ['entier']);
    });
    test('la casse tapée est suivie', () {
      expect(_a('$_tete  EC|\nFIN'), ['ECRIRE', 'ECRIRELN']);
      expect(_a('$_tete  Ec|\nFIN'), ['Ecrire', 'Ecrireln']);
    });
    test('les accents ne sont pas exigés', () => expect(_a('$_tete  rep|\nFIN'), ['répéter']));
    test('tous les mots proposés sont compris par le langage', () {
      expect(nomsDeclares('$_tete FIN'), {'a', 'b', 'somme'});
      expect(nomsDeclares('FONCTION aire(l : réel) : réel'), containsAll(['aire', 'l']));
    });
  });

  for (final taille in const {'ordinateur': Size(1280, 800), 'téléphone': Size(390, 700)}.entries) {
    testWidgets('La liste ne couvre jamais la ligne tapée : ${taille.key}', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = taille.value;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const SenAlgoApp());
      await tester.pumpAndSettle();
      final CodeController c = tester.widget<WrappingCodeField>(find.byType(WrappingCodeField)).controller;
      final corps = [for (var i = 0; i < 40; i++) '  a <- $i + 1000 + 2000 + 3000 + 4000 + 5000'];
      await tester.tap(find.byType(WrappingCodeField));
      for (final ligne in [0, 5, 39]) {
        c.fullText = '$_tete${corps.take(ligne).join('\n')}\n  \n${corps.skip(ligne).join('\n')}\nFIN';
        final ici = c.text.indexOf('\n  \n') + 3;
        c.selection = TextSelection.collapsed(offset: ici);
        await tester.pumpAndSettle();
        for (final lettre in ['e', 'c']) {
          final o = c.selection.start;
          tester.testTextInput.updateEditingValue(TextEditingValue(
            text: c.text.replaceRange(o, o, lettre),
            selection: TextSelection.collapsed(offset: o + 1),
          ));
          await tester.pumpAndSettle();
        }
        final liste = tester.getRect(find.descendant(
          of: find.byType(CompletionPopup), matching: find.byType(TextFieldTapRegion)));
        final rendu = tester.state<EditableTextState>(find.descendant(
          of: find.byType(WrappingCodeField), matching: find.byType(EditableText))).renderEditable;
        final local = rendu.getLocalRectForCaret(c.selection.extent);
        final curseur = rendu.localToGlobal(local.topLeft) & local.size;
        expect(liste.top >= curseur.bottom || liste.bottom <= curseur.top, isTrue, reason: 'ligne $ligne');
        expect((liste.top - curseur.bottom).abs() < 10 || (curseur.top - liste.bottom).abs() < 10, isTrue);
        expect(tester.getRect(find.byType(WrappingCodeField)).contains(liste.center), isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        await tester.tap(find.text('ecrireln'));
        await tester.pumpAndSettle();
        expect(c.text.substring(0, c.selection.start), endsWith('  ecrireln'));
        expect(find.byType(CompletionPopup), findsNothing);
      }
    });
  }
}
