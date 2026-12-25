import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_code_editor/flutter_code_editor.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senalgo/main.dart';
import 'package:senalgo/state/diagnostics_provider.dart';
import 'package:senalgo/state/execution_provider.dart';
import 'package:senalgo/ui/editor/wrapping_code_field.dart';
import 'package:senalgo/ui/screens/main_screen.dart';
import 'package:senalgo/ui/theme.dart';
import 'package:senalgo/ui/widgets/console_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _cle = 'senalgo.programme_en_cours';
const _simple = 'ALGORITHME T\nVARIABLES\n  n : entier\nDEBUT\n  n <- 1\n  ecrire(n)\nFIN';
final _long = [
  'ALGORITHME T', 'VARIABLES', '  n : entier', 'DEBUT',
  for (var i = 0; i < 80; i++) '  n <- $i',
  'FIN',
].join('\n');

Future<CodeController> _ouvrir(WidgetTester tester, String source, {Size taille = const Size(1280, 800)}) async {
  SharedPreferences.setMockInitialValues({'flutter.$_cle': source});
  tester.view.physicalSize = taille;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const SenAlgoApp());
  await tester.pumpAndSettle();
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  return _champ(tester).controller;
}

WrappingCodeField _champ(WidgetTester tester) => tester.widget(find.byType(WrappingCodeField));

ProviderContainer _etat(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(MainScreen)));

Future<void> _outil(WidgetTester tester, String nom) async {
  await tester.tap(find.byTooltip('Outils du programme'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text(nom));
  await tester.tap(find.text(nom));
  await tester.pumpAndSettle();
}

/// Laisse partir le message temporaire et son minuteur.
Future<void> _finirMessage(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 9));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Un bloc replié est exécuté et sauvegardé', (tester) async {
    const source = 'ALGORITHME T\n{ une\nnote }\nDEBUT\n  ecrire("fait")\nFIN';
    final controller = await _ouvrir(tester, source);
    controller.foldAt(1);
    await tester.pumpAndSettle();
    expect(controller.text, isNot(source));
    controller.selection = TextSelection.collapsed(offset: controller.text.length);
    controller.insertStr('\n');
    await tester.pump(const Duration(seconds: 1));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(_cle), contains('note }'));
    expect(_etat(tester).read(sourceCodeProvider), contains('note }'));
  });

  for (final cas in ['Nouveau fichier', 'Effacer le code']) {
    testWidgets('$cas : le message permet de revenir en arrière', (tester) async {
      final controller = await _ouvrir(tester, _simple);
      await _outil(tester, cas);
      expect(controller.fullText, isNot(_simple));
      await tester.tap(find.widgetWithText(SnackBarAction, 'Annuler'));
      await tester.pumpAndSettle();
      expect(controller.fullText, _simple);
    });

    testWidgets('$cas : le bouton Annuler de l’éditeur aussi', (tester) async {
      final controller = await _ouvrir(tester, _simple);
      await _outil(tester, cas);
      final nouveau = controller.fullText;
      await tester.tap(find.byTooltip('Annuler la modification'));
      await tester.pumpAndSettle();
      expect(controller.fullText, _simple);
      await tester.tap(find.byTooltip('Rétablir la modification'));
      await tester.pumpAndSettle();
      expect(controller.fullText, nouveau);
      await _finirMessage(tester);
      expect(find.byType(SnackBar), findsNothing);
    });
  }

  testWidgets('La première frappe est annulable, la reprise ne l’est pas', (tester) async {
    final controller = await _ouvrir(tester, _simple);
    IconButton annuler() => tester.widget(find.ancestor(
          of: find.byIcon(Icons.undo_rounded), matching: find.byType(IconButton)));
    expect(annuler().onPressed, isNull);
    controller.selection = TextSelection.collapsed(offset: controller.text.length);
    controller.insertStr(' x');
    await tester.pump(const Duration(seconds: 1));
    expect(annuler().onPressed, isNotNull);
    await tester.tap(find.byTooltip('Annuler la modification'));
    await tester.pumpAndSettle();
    expect(controller.fullText, _simple);

    // Ctrl+Z annule aussi du premier coup, éditeur actif.
    await tester.tap(find.byType(WrappingCodeField));
    controller.selection = TextSelection.collapsed(offset: controller.text.length);
    controller.insertStr(' y');
    await tester.pump(const Duration(seconds: 1));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(controller.fullText, _simple);
  });

  group('Pas à pas', () {
    testWidgets('F5 ne lance pas une seconde exécution', (tester) async {
      await _ouvrir(tester, _long);
      await tester.tap(find.byType(WrappingCodeField));
      await tester.tap(find.text('Pas à pas'));
      await tester.pump(const Duration(milliseconds: 100));
      final interprete = _etat(tester).read(runningInterpreterProvider);
      await tester.tap(find.byType(WrappingCodeField));
      await tester.sendKeyEvent(LogicalKeyboardKey.f5);
      await tester.pump(const Duration(milliseconds: 100));
      expect(_etat(tester).read(executionProvider).status, ExecutionStatus.stepping);
      expect(_etat(tester).read(runningInterpreterProvider), same(interprete));
      await tester.tap(find.text('Arrêter'));
      await tester.pumpAndSettle();
    });

    testWidgets('Le code est verrouillé puis redevient modifiable', (tester) async {
      final controller = await _ouvrir(tester, _long);
      await tester.tap(find.text('Pas à pas'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(_champ(tester).readOnly, isTrue);
      expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
      await tester.tap(find.byType(WrappingCodeField));
      for (final touche in [LogicalKeyboardKey.tab, LogicalKeyboardKey.enter, LogicalKeyboardKey.backspace]) {
        await tester.sendKeyEvent(touche);
      }
      await tester.pump();
      expect(controller.fullText, _long);
      await tester.tap(find.text('Arrêter'));
      await tester.pumpAndSettle();
      expect(_champ(tester).readOnly, isFalse);
    });

    testWidgets('L’éditeur suit la ligne courante', (tester) async {
      await _ouvrir(tester, _long);
      await tester.tap(find.text('Pas à pas'));
      await tester.pump(const Duration(milliseconds: 100));
      for (var i = 0; i < 60; i++) {
        await tester.tap(find.text('Suivant'));
        await tester.pump(const Duration(milliseconds: 20));
      }
      await tester.pump(const Duration(milliseconds: 400));
      final ligne = _etat(tester).read(executionProvider).currentLine!;
      expect(ligne, greaterThan(50));
      final numero = tester.getRect(find.byKey(ValueKey('numero-$ligne')));
      final champ = tester.getRect(find.byType(WrappingCodeField));
      expect(champ.top <= numero.top && numero.bottom <= champ.bottom, isTrue);
      await tester.tap(find.text('Arrêter'));
      await tester.pumpAndSettle();
    });

    testWidgets('Le compteur d’un POUR est suivi dans les variables', (tester) async {
      await _ouvrir(tester, 'ALGORITHME T\nVARIABLES\n  i : entier\nDEBUT\n'
          '  POUR i ALLANT DE 1 à 3 FAIRE\n    ecrire(i)\n  FINPOUR\nFIN');
      await tester.tap(find.text('Pas à pas'));
      await tester.pump(const Duration(milliseconds: 100));
      final vus = <Object?>{};
      for (var i = 0; i < 4; i++) {
        vus.add(_etat(tester).read(variablesProvider)['i']);
        if (find.text('Suivant').evaluate().isEmpty) break;
        await tester.tap(find.text('Suivant'));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(vus, containsAll([1, 2, 3]));
      if (_etat(tester).read(executionProvider).enCours) {
        await tester.tap(find.text('Arrêter'));
      }
      await tester.pumpAndSettle();
    });

    testWidgets('Le marqueur suit aussi les appels comme ecrire', (tester) async {
      await _ouvrir(tester, _simple);
      await tester.tap(find.text('Pas à pas'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('▶5'), findsOneWidget);
      await tester.tap(find.text('Suivant'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('▶6'), findsOneWidget);
      await tester.tap(find.text('Arrêter'));
      await tester.pumpAndSettle();
    });

    testWidgets('Charger un nouveau fichier arrête l’exécution', (tester) async {
      await _ouvrir(tester, _long);
      await tester.tap(find.text('Pas à pas'));
      await tester.pump(const Duration(milliseconds: 100));
      await _outil(tester, 'Nouveau fichier');
      expect(_etat(tester).read(executionProvider).enCours, isFalse);
      await _finirMessage(tester);
    });
  });

  group('Erreurs', () {
    testWidgets('Le numéro de ligne n’est écrit qu’une fois', (tester) async {
      final d = Diagnostics.pour('ALGORITHME T\nVARIABLES\n  n : entier\nDEBUT\n  n <-\nFIN');
      expect(d.errorLine, isNotNull);
      expect(d.errorSansLigne, isNot(contains('ligne')));
    });

    testWidgets('Toucher l’erreur y mène sans rien ouvrir', (tester) async {
      final source = _long.replaceFirst('  n <- 60', '  inconnu <- 60');
      final controller = await _ouvrir(tester, source);
      await tester.tap(find.textContaining('1 erreur'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      final avant = controller.text.substring(0, controller.selection.start);
      expect('\n'.allMatches(avant).length + 1, 65);
      expect(_champ(tester).focusNode!.hasFocus, isTrue);
      final numero = tester.getRect(find.byKey(const ValueKey('numero-65')));
      final champ = tester.getRect(find.byType(WrappingCodeField));
      expect(champ.top <= numero.top && numero.bottom <= champ.bottom, isTrue);
    });

    testWidgets('La liste complète mène à la ligne choisie', (tester) async {
      final source = _simple.replaceFirst('  n <- 1', '  x <- 1\n  y <- 2');
      final controller = await _ouvrir(tester, source);
      await tester.tap(find.text('Voir tout'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ListTile).at(1));
      await tester.pumpAndSettle();
      expect(controller.selection.start, source.indexOf('  y <- 2'));
    });

    testWidgets('La gouttière signale la ligne fautive', (tester) async {
      await _ouvrir(tester, _simple.replaceFirst('n <- 1', 'n <- "texte"'));
      final champ = find.byType(WrappingCodeField);
      expect(find.descendant(of: champ, matching: find.byType(Tooltip)), findsWidgets);
    });
  });

  group('Console', () {
    Future<ProviderContainer> console(WidgetTester tester) async {
      tester.view.physicalSize = const Size(600, 400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final etat = ProviderContainer();
      addTearDown(etat.dispose);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: etat,
        child: MaterialApp(
          theme: SenAlgoTheme.darkTheme,
          home: const Scaffold(body: ConsolePanel(showVariables: false)),
        ),
      ));
      return etat;
    }

    testWidgets('Suit la sortie et montre la question posée', (tester) async {
      final etat = await console(tester);
      final sortie = etat.read(consoleProvider.notifier);
      for (var i = 0; i < 100; i++) {
        sortie.addLine('ligne $i\n');
      }
      await tester.pumpAndSettle();
      sortie.addLine('Ton âge ?');
      etat.read(executionProvider.notifier).setStatus(ExecutionStatus.waitingForInput);
      await tester.pumpAndSettle();
      expect(find.text('Ton âge ?').hitTestable(), findsOneWidget);
    });

    testWidgets('Laisse relire le début pendant que ça écrit', (tester) async {
      final etat = await console(tester);
      final sortie = etat.read(consoleProvider.notifier);
      for (var i = 0; i < 100; i++) {
        sortie.addLine('ligne $i\n');
      }
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, 5000));
      await tester.pumpAndSettle();
      sortie.addLine('suite\n');
      await tester.pumpAndSettle();
      expect(find.text('ligne 0').hitTestable(), findsOneWidget);
    });

    testWidgets('Une saisie vide est expliquée', (tester) async {
      final etat = await console(tester);
      etat.read(executionProvider.notifier).setStatus(ExecutionStatus.waitingForInput);
      await tester.pumpAndSettle();
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
      expect(find.text('Écris une valeur avant de valider.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '7');
      await tester.pumpAndSettle();
      expect(find.text('Écris une valeur avant de valider.'), findsNothing);
    });
  });

  test('Les polices sont dans l’application', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final nom in ['FiraCode-Regular', 'FiraCode-Bold', 'Inter-Regular', 'Inter-SemiBold', 'Inter-Bold']) {
      final police = await rootBundle.load('assets/fonts/$nom.ttf');
      expect(police.lengthInBytes, greaterThan(100000));
    }
    expect(SenAlgoTheme.darkTheme.textTheme.bodyMedium!.fontFamily, 'Inter');
  });
}
