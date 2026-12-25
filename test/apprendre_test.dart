import 'package:flutter_test/flutter_test.dart';
import 'package:senalgo/core/trace/trace.dart';
import 'package:senalgo/ui/apprendre/catalogue.dart';
import 'package:senalgo/ui/apprendre/lecons.dart';
import 'package:senalgo/ui/apprendre/scene_lecon.dart';

Lecon _lecon(String id) => kLecons.firstWhere((l) => l.id == id);

void main() {
  test('chaque leçon a son identifiant', () {
    expect(kLecons.map((l) => l.id).toSet(), hasLength(kLecons.length));
  });

  for (final lecon in kLecons) {
    group(lecon.titre, () {
      test('tourne pour chaque réglage et raconte chaque étape', () async {
        for (var v = lecon.reglage.min; v <= lecon.reglage.max; v++) {
          final source = lecon.programme(v);
          final trace = await lecon.executer(v);
          expect(trace.erreur, isNull, reason: 'réglage $v');
          expect(trace.etapes.length, inInclusiveRange(3, 60));
          for (var k = 1; k < trace.etapes.length; k++) {
            final phrase = raconter(trace.etapes[k - 1], trace.etapes[k], source);
            expect(phrase, isNot('On passe à la ligne suivante.'), reason: 'étape $k, réglage $v');
            expect(phrase, isNot(contains('null')));
          }
          for (final q in questionsPour(trace, source)) {
            expect(q.choix.toSet(), hasLength(q.choix.length));
            expect(q.choix, contains(q.reponse));
          }
          // La scène se dessine à tout instant, y compris entre deux étapes.
          final scene = SceneLecon(trace, lecon, source);
          for (var p = 0.0; p <= scene.derniere; p += 0.17) {
            final s = scene.a(p);
            for (final o in s.objets) {
              expect(o.centre.x.isFinite && o.centre.y.isFinite && o.centre.z.isFinite, isTrue);
              expect(o.centre.y, inInclusiveRange(-0.5, 9));
            }
          }
        }
      });

      test('pose des questions avec le réglage de départ', () async {
        final d = lecon.reglage.depart;
        expect(questionsPour(await lecon.executer(d), lecon.programme(d)), isNotEmpty);
      });

      test('les défis refusent le départ et acceptent la solution', () async {
        for (final defi in lecon.defis) {
          expect(await corriger(defi, defi.depart), isNotNull, reason: defi.consigne);
          expect(await corriger(defi, defi.solution), isNull, reason: defi.consigne);
        }
      });
    });
  }

  test('la trace des boîtes suit les copies et les valeurs', () async {
    final l = _lecon('variables');
    final t = await l.executer(4);
    expect(t.etapes.map((e) => e.ligne), [5, 6, 7, 8, null]);
    expect(t.etapes.first.remplies, isEmpty);
    expect(t.etapes.last.variables, {'a': 14, 'b': 8});
    expect(t.etapes[2].vols.single.valeur, 4);
    expect(raconter(t.etapes[2], t.etapes[3], l.programme(4)),
        'On calcule b * 2 : ça fait 14. On range 14 dans la boîte a. L’ancienne valeur, 4, disparaît.');
  });

  test('la boucle POUR repasse par sa ligne à chaque tour', () async {
    final t = await _lecon('pour').executer(3);
    expect(t.etapes.map((e) => e.ligne), [5, 6, 7, 6, 7, 6, 7, 6, 9, null]);
    expect([for (final e in t.etapes) if (e.compteur != null) e.tour], [1, 2, 3, null]);
  });

  test('TANT QUE peut ne faire aucun tour, RÉPÉTER en fait toujours un', () async {
    final tantque = await _lecon('tantque').executer(0);
    expect([for (final e in tantque.etapes) ?e.condition], [false]);
    final repeter = await _lecon('repeter').executer(0);
    expect([for (final e in repeter.etapes) ?e.condition], [true]);
    expect(repeter.console, startsWith('0 '));
  });

  test('SELON retient le chemin pris', () async {
    for (final (valeur, chemin) in [(1, 0), (2, 1), (3, 2), (4, 2)]) {
      final t = await _lecon('selon').executer(valeur);
      final e = t.etapes.firstWhere((e) => e.condition != null);
      expect(e.essais - (e.condition! ? 1 : 0), chemin);
    }
  });

  test('le tri range le tableau et ses échanges sont des copies', () async {
    final l = _lecon('tri');
    for (var v = 1; v <= 9; v++) {
      final t = await l.executer(v);
      final fin = (t.etapes.last.variables['t'] as TableauFige).valeurs.cast<int>();
      expect(fin, [...fin]..sort());
      for (final vol in t.etapes.expand((e) => e.vols)) {
        expect(vol.valeur, isA<int>());
      }
    }
  });

  test('les appels s’empilent puis répondent dans l’ordre inverse', () async {
    final t = await _lecon('recursivite').executer(3);
    expect([for (final e in t.etapes) ?e.entree?.toString()], ['fact(3)', 'fact(2)', 'fact(1)']);
    expect([for (final e in t.etapes) if (e.sortie != null) e.retour], [1, 2, 6]);
    expect(t.etapes.last.pile, isEmpty);
    expect(t.etapes.last.variables['r'], 6);
  });

  test('une procédure rapporte ses résultats', () async {
    final l = _lecon('procedures');
    final t = await l.executer(11);
    final k = t.etapes.indexWhere((e) => e.sortie != null);
    expect(raconter(t.etapes[k - 1], t.etapes[k], l.programme(11)),
        'partager a fini son travail. part reçoit 3 et reste reçoit 2.');
  });

  test('un programme sans fin est arrêté avec un message clair', () async {
    final t = await enregistrer(
      'ALGORITHME T\nVARIABLES\n  a : entier\nDEBUT\n  a <- 1\n  TANTQUE a > 0 FAIRE\n    a <- 1\n  FINTANTQUE\nFIN',
      detail: false, delai: const Duration(milliseconds: 200),
    );
    expect(t.erreur, contains('ne s’arrête jamais'));
  });
}
