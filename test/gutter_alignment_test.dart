import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_code_editor/flutter_code_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senalgo/main.dart';
import 'package:senalgo/ui/editor/wrapping_code_field.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Un programme de plus de cent lignes : les numéros passent à trois chiffres.
final _programme = [
  'ALGORITHME Test',
  'VARIABLES',
  '  a : entier',
  'DEBUT',
  for (var i = 0; i < 110; i++) '  a <- $i',
  'FIN',
].join('\n');

final _avecLigneLongue =
    _programme.replaceFirst('  a <- 2\n', '  ecrire("${'mot ' * 60}")\n');

Future<CodeController> _ouvrir(WidgetTester tester, Size taille, String source) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = taille;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const SenAlgoApp());
  await tester.pumpAndSettle();
  final controller = tester.widget<WrappingCodeField>(find.byType(WrappingCodeField)).controller;
  controller.fullText = source;
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  return controller;
}

/// Compare la position de chaque numéro à celle de sa ligne dans le champ.
void _verifierAlignement(WidgetTester tester, CodeController controller) {
  final champ = tester.state<EditableTextState>(find.descendant(
    of: find.byType(WrappingCodeField), matching: find.byType(EditableText),
  )).renderEditable;
  final visibles = controller.code.hiddenLineRanges.visibleLineNumbers.toList();
  final lignes = controller.text.split('\n');
  expect(lignes.length, visibles.length);
  var offset = 0;
  for (var i = 0; i < lignes.length; i++) {
    final curseur = champ.getLocalRectForCaret(TextPosition(offset: offset));
    final attendu = champ.localToGlobal(curseur.center).dy;
    final numero = visibles[i] + 1;
    final hauteur = tester.getRect(find.byKey(ValueKey('numero-$numero'))).center.dy;
    expect(hauteur, closeTo(attendu, 1), reason: 'numéro $numero décalé');
    offset += lignes[i].length + 1;
  }
}

void main() {
  const tailles = {'ordinateur': Size(1280, 800), 'téléphone': Size(390, 844)};
  for (final taille in tailles.entries) {
    testWidgets('Les numéros suivent le code : ${taille.key}', (tester) async {
      _verifierAlignement(tester, await _ouvrir(tester, taille.value, _programme));
    }, variant: const TargetPlatformVariant({TargetPlatform.android, TargetPlatform.linux}));

    testWidgets('Une ligne repliée ne décale pas les numéros : ${taille.key}', (tester) async {
      _verifierAlignement(tester, await _ouvrir(tester, taille.value, _avecLigneLongue));
    });
  }

  testWidgets('Alignés en défilement horizontal et après agrandissement', (tester) async {
    final controller = await _ouvrir(tester, const Size(1280, 800), _avecLigneLongue);
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agrandir le texte'));
      await tester.pumpAndSettle();
    }
    _verifierAlignement(tester, controller);
    await tester.tap(find.byIcon(Icons.wrap_text));
    await tester.pumpAndSettle();
    _verifierAlignement(tester, controller);
  });

  testWidgets('Alignés quand un bloc est replié', (tester) async {
    final controller = await _ouvrir(
      tester, const Size(1280, 800), 'ALGORITHME T\n{ une\nnote }\nDEBUT\n  ecrire(1)\nFIN',
    );
    controller.foldAt(1);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('numero-3')), findsNothing);
    _verifierAlignement(tester, controller);
  });

  testWidgets('Alignés quand le système agrandit les textes', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    _verifierAlignement(
      tester, await _ouvrir(tester, const Size(1280, 800), _avecLigneLongue),
    );
  });

  testWidgets('Le pas à pas marque la ligne courante', (tester) async {
    await _ouvrir(tester, const Size(1280, 800), _programme);
    await tester.tap(find.text('Pas à pas'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('▶5'), findsOneWidget);
    await tester.tap(find.text('Arrêter'));
    await tester.pumpAndSettle();
    expect(find.textContaining('▶'), findsNothing);
  });

  // En dernier : la police chargée reste active pour tout le fichier.
  testWidgets('Alignés quand la police arrive après l’affichage', (tester) async {
    final controller = await _ouvrir(tester, const Size(390, 844), _avecLigneLongue);
    double hauteur() => tester.getRect(find.byKey(const ValueKey('numero-8'))).top;
    final avant = hauteur();
    final racine = Platform.environment['FLUTTER_ROOT']!;
    final police = File('$racine/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf');
    final octets = police.readAsBytesSync();
    await tester.runAsync(() => (FontLoader('FiraCode')
          ..addFont(Future.value(ByteData.sublistView(octets))))
        .load());
    await tester.pumpAndSettle();
    expect(hauteur(), isNot(avant), reason: 'la police n’a pas changé la mise en page');
    _verifierAlignement(tester, controller);
  });
}
