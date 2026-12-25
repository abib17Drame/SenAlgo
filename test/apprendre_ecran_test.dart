import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senalgo/main.dart';
import 'package:senalgo/state/progres_provider.dart';
import 'package:senalgo/ui/apprendre/apprendre_screen.dart';
import 'package:senalgo/ui/apprendre/lecon_screen.dart';
import 'package:senalgo/ui/apprendre/catalogue.dart';
import 'package:senalgo/ui/editor/code_history.dart';
import 'package:senalgo/ui/editor/wrapping_code_field.dart';
import 'package:senalgo/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _tailles = [Size(1280, 800), Size(860, 600), Size(390, 844), Size(320, 568)];

Future<ProviderContainer> _ouvrir(WidgetTester tester, Widget page, Size taille) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = taille;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final boite = ProviderContainer();
  addTearDown(boite.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: boite,
    child: MaterialApp(theme: SenAlgoTheme.theme, home: page),
  ));
  await tester.pumpAndSettle();
  return boite;
}

Future<void> _toucher(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
}

SenAlgoCodeController _code(WidgetTester tester) =>
    tester.widget<WrappingCodeField>(find.byType(WrappingCodeField)).controller as SenAlgoCodeController;

void main() {
  for (final taille in _tailles) {
    testWidgets('Aucun débordement en ${taille.width.toInt()}x${taille.height.toInt()}', (tester) async {
      await _ouvrir(tester, const ApprendreScreen(), taille);
      expect(tester.takeException(), isNull);
      for (final lecon in kLecons) {
        await tester.pumpWidget(const SizedBox());
        await _ouvrir(tester, LeconScreen(lecon: lecon), taille);
        for (final partie in ['Je regarde', 'Je devine', 'J’essaie', 'L’idée']) {
          await _toucher(tester, find.text(partie));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '${lecon.titre}, $partie');
        }
      }
    });
  }

  for (final lecon in kLecons) {
    testWidgets('${lecon.titre} : on peut aller jusqu’au bout', (tester) async {
      final boite = await _ouvrir(tester, LeconScreen(lecon: lecon), const Size(1280, 900));

      await _toucher(tester, find.text('Regarder l’animation'));
      for (var i = 0; i < 2000 && find.text('Je devine maintenant').evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await _toucher(tester, find.text('Je devine maintenant'));
      await tester.pumpAndSettle();
      expect(boite.read(progresProvider), contains('${lecon.id}/regarder'));

      // On répond toujours la première proposition, juste ou fausse.
      final questions = find.textContaining('Question ');
      var gardeFou = 0;
      while (questions.evaluate().isNotEmpty && gardeFou++ < 10) {
        await _toucher(tester, find.byType(OutlinedButton).first);
        await tester.pumpAndSettle();
        await _toucher(tester, find.text('Continuer'));
        await tester.pumpAndSettle();
      }
      expect(find.textContaining(' sur '), findsOneWidget);

      await _toucher(tester, find.text('Passer aux exercices'));
      await tester.pumpAndSettle();
      for (final (i, defi) in lecon.defis.indexed) {
        await _toucher(tester, find.text('Vérifier'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Bravo'), findsNothing);
        _code(tester).fullText = defi.solution;
        await _toucher(tester, find.text('Vérifier'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Bravo'), findsOneWidget);
        if (i + 1 < lecon.defis.length) {
          await _toucher(tester, find.text('Exercice suivant'));
          await tester.pumpAndSettle();
        }
      }
      expect(boite.read(progresProvider), contains('${lecon.id}/essayer'));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Changer le réglage ou d’onglet pendant la lecture ne casse rien', (tester) async {
    await _ouvrir(tester, LeconScreen(lecon: kLecons[2]), const Size(390, 844));
    await _toucher(tester, find.text('Regarder l’animation'));
    await tester.pump(const Duration(milliseconds: 2100));
    await tester.ensureVisible(find.byType(Slider));
    await tester.pump();
    await tester.drag(find.byType(Slider), const Offset(200, 0));
    await tester.pumpAndSettle();
    await _toucher(tester, find.byTooltip('Lecture'));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.ensureVisible(find.text('J’essaie'));
    await tester.pump();
    await tester.tap(find.text('J’essaie'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Un exercice s’ouvre dans l’éditeur principal', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SenAlgoApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Apprendre l’algorithmique'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Les variables'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('J’essaie'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ouvrir dans l’éditeur'));
    await tester.pumpAndSettle();
    expect(_code(tester).fullText, contains('ALGORITHME Prix'));
  });
}
