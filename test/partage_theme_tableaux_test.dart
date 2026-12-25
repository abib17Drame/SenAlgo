import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senalgo/core/partage/lien.dart';
import 'package:senalgo/main.dart';
import 'package:senalgo/state/execution_provider.dart';
import 'package:senalgo/state/theme_provider.dart';
import 'package:senalgo/ui/editor/code_history.dart';
import 'package:senalgo/ui/editor/wrapping_code_field.dart';
import 'package:senalgo/ui/examples/example_programs.dart';
import 'package:senalgo/ui/screens/main_screen.dart';
import 'package:senalgo/ui/theme.dart';
import 'package:senalgo/ui/widgets/tableau_anime.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _tri = '''ALGORITHME Echange
VARIABLES
  t : tableau[1..3] de entier
  i, aide : entier
DEBUT
  i <- 1
  t[1] <- 9
  t[2] <- 4
  t[3] <- 7
  aide <- t[i]
  t[i] <- t[i + 1]
  t[i + 1] <- aide
FIN''';

SenAlgoCodeController _code(WidgetTester t) =>
    t.widget<WrappingCodeField>(find.byType(WrappingCodeField)).controller as SenAlgoCodeController;

Future<void> _lancer(WidgetTester t, {Uri? arrivee, Size taille = const Size(1280, 800)}) async {
  t.view.physicalSize = taille;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(SenAlgoApp(key: UniqueKey(), arrivee: arrivee));
  await t.pumpAndSettle();
}

/// Un collègue clique sur un lien alors que la page est déjà ouverte.
Future<void> _naviguer(WidgetTester t, String adresse) async {
  await t.binding.handlePushRoute(adresse);
  await t.pumpAndSettle();
}

ProviderContainer _etat(WidgetTester t) =>
    ProviderScope.containerOf(t.element(find.byType(MainScreen)));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => SenAlgoTheme.palette = Palette.sombre);

  group('Lien', () {
    test('tous les exemples font l’aller-retour', () {
      for (final e in kExamplePrograms) {
        final lien = LienPartage.creer(e.code);
        expect(lien, isNotNull, reason: e.title);
        expect(LienPartage.lire(Uri.parse(lien!)), e.code, reason: e.title);
      }
    });

    test('accents, flèches et émojis sont gardés', () {
      const source = 'écrire("ça ← marche 🎉")';
      expect(LienPartage.lire(Uri.parse(LienPartage.creer(source)!)), source);
    });

    test('un programme trop long est refusé, pas coupé', () {
      final long = [for (var i = 0; i < 9000; i++) (i * 7919 % 100003).toRadixString(36)].join(' ');
      expect(LienPartage.creer(long), isNull);
    });

    test('un lien abîmé ne donne rien et ne plante pas', () {
      final bon = LienPartage.creer(_tri)!;
      for (final mauvais in [
        '${LienPartage.adresse}#p=',
        '${LienPartage.adresse}#p=abc',
        '${LienPartage.adresse}#p=%%%',
        bon.substring(0, bon.length - 20),
        '${LienPartage.adresse}#p=${'A' * 20000}',
      ]) {
        final uri = Uri.tryParse(mauvais);
        if (uri != null) expect(LienPartage.lire(uri), isNull, reason: mauvais);
      }
      expect(LienPartage.estPartage(Uri.parse(LienPartage.adresse)), isFalse);
    });

    test('une petite adresse qui se décompresse en énorme est refusée', () {
      final code = base64Url.encode(const ZLibEncoder().encodeBytes(List.filled(2000000, 65)));
      expect(code.length, lessThan(LienPartage.tailleMax));
      expect(LienPartage.lire(Uri.parse('${LienPartage.adresse}#p=$code')), isNull);
    });
  });

  group('Ouverture d’un lien', () {
    testWidgets('le programme s’ouvre et Annuler rend le travail en cours', (t) async {
      await _lancer(t);
      _code(t).fullText = 'mon travail';
      await t.pumpAndSettle();
      await _naviguer(t, '/#p=${LienPartage.creer(_tri)!.split('#p=').last}');
      expect(_code(t).fullText, _tri);
      await t.tap(find.text('Annuler'));
      await t.pumpAndSettle();
      expect(_code(t).fullText, 'mon travail');
    });

    testWidgets('un lien abîmé se signale même juste après un bon lien', (t) async {
      await _lancer(t);
      await _naviguer(t, '/#p=${LienPartage.creer(_tri)!.split('#p=').last}');
      await _naviguer(t, '/#p=abc');
      expect(find.textContaining('abîmé'), findsOneWidget);
      expect(_code(t).fullText, _tri);
    });

    testWidgets('à l’arrivée, le lien ne masque pas la reprise', (t) async {
      await _lancer(t);
      _code(t).fullText = 'travail de la veille';
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      await _lancer(t, arrivee: Uri.parse(LienPartage.creer(_tri)!));
      expect(_code(t).fullText, _tri);
      await t.tap(find.text('Annuler'));
      await t.pumpAndSettle();
      expect(_code(t).fullText, 'travail de la veille');
    });

    testWidgets('un lien abîmé le dit et ne touche à rien', (t) async {
      await _lancer(t);
      final avant = _code(t).fullText;
      await _naviguer(t, '/#p=abc');
      expect(find.textContaining('abîmé'), findsOneWidget);
      expect(_code(t).fullText, avant);
    });
  });

  testWidgets('La feuille de partage montre le lien, sur téléphone aussi', (t) async {
    await _lancer(t, taille: const Size(320, 568));
    await t.tap(find.byTooltip('Outils du programme'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Partager par lien'));
    await t.pumpAndSettle();
    await t.tap(find.text('Partager par lien'));
    await t.pumpAndSettle();
    expect(find.textContaining(LienPartage.adresse), findsOneWidget);
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Le mode clair change tout de suite et se retient', (t) async {
    await _lancer(t);
    expect(SenAlgoTheme.clair, isFalse);
    await t.tap(find.byTooltip('Mode clair'));
    await t.pump(const Duration(milliseconds: 200));
    expect(t.takeException(), isNull);
    await t.pumpAndSettle();
    expect(SenAlgoTheme.clair, isTrue);
    expect(Theme.of(t.element(find.byType(MainScreen))).brightness, Brightness.light);
    expect(find.byTooltip('Mode sombre'), findsOneWidget);
    SenAlgoTheme.palette = Palette.sombre;
    await chargerTheme();
    expect(SenAlgoTheme.clair, isTrue);
  });

  test('Les deux modes restent lisibles', () {
    double contraste(Color a, Color b) {
      final x = a.computeLuminance() + 0.05, y = b.computeLuminance() + 0.05;
      return x > y ? x / y : y / x;
    }

    for (final p in [Palette.sombre, Palette.claire]) {
      SenAlgoTheme.palette = p;
      for (final fond in [SenAlgoTheme.darkBg, SenAlgoTheme.surfaceBg, SenAlgoTheme.raisedSurface]) {
        for (final c in [
          SenAlgoTheme.ink, SenAlgoTheme.muted, SenAlgoTheme.neonGreen, SenAlgoTheme.neonCyan,
          SenAlgoTheme.neonPink, SenAlgoTheme.neonYellow, SenAlgoTheme.error,
        ]) {
          expect(contraste(c, fond), greaterThan(4.5), reason: '$c sur $fond, clair=${SenAlgoTheme.clair}');
        }
      }
    }
  });

  test('Les indices d’un tableau se lisent dans le programme', () {
    expect(curseursDe('t[i] <- t[ j ]\nmat[k] <- 3\nx <- t[i + 1]', 't'), ['i', 'j']);
  });

  testWidgets('Le tableau s’anime pendant le pas à pas', (t) async {
    await _lancer(t);
    _code(t).fullText = _tri;
    await t.pumpAndSettle();
    await t.tap(find.text('Pas à pas'));
    await t.pumpAndSettle();
    final etat = _etat(t);
    var vols = 0;
    var gardeFou = 0;
    while (etat.read(executionProvider).status == ExecutionStatus.stepping && gardeFou++ < 40) {
      vols += etat.read(derniereEtapeProvider)?.vols.length ?? 0;
      etat.read(stepCompleterProvider)?.complete();
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(t.takeException(), isNull);
      await t.pumpAndSettle();
    }
    expect(etat.read(executionProvider).status, ExecutionStatus.finished);
    expect(vols, greaterThan(0));
    final tableau = t.widget<TableauAnime>(find.byType(TableauAnime));
    expect(tableau.tableau.values, [4, 9, 7]);
    expect(tableau.curseurs, {'i': 1});
  });

  testWidgets('La vitesse se règle pendant le pas à pas', (t) async {
    await _lancer(t);
    expect(find.textContaining('Vitesse'), findsNothing);
    await t.tap(find.text('Pas à pas'));
    await t.pumpAndSettle();
    for (final v in ['×1', '×2', '×4']) {
      await t.tap(find.text('Vitesse $v'));
      await t.pumpAndSettle();
    }
    expect(find.text('Vitesse ×1'), findsOneWidget);
    await t.tap(find.text('Arrêter'));
    await t.pumpAndSettle();
    expect(find.textContaining('Vitesse'), findsNothing);
  });
}
