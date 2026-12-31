@Timeout(Duration(minutes: 2))
library;

import 'dart:convert';
import 'dart:io';

import 'package:senalgo/core/interpreter/interpreter.dart';
import 'package:senalgo/core/lexer/lexer.dart';
import 'package:senalgo/core/parser/parser.dart';
import 'package:senalgo/core/transpiler/python_transpiler.dart';
import 'package:senalgo/ui/examples/example_programs.dart';
import 'package:test/test.dart';

/// Exécute [source] avec l'interpréteur SenAlgo. Les [saisies] répondent aux
/// `lire` successifs ; en manquer est une erreur, comme pour Python.
Future<String> _viaInterpreteur(String source, List<String> saisies) async {
  var sortie = '';
  final reste = saisies.iterator;
  final programme = Parser(Lexer(source).scanTokens()).parse();
  await Interpreter(onPrint: (m) => sortie += m, onRead: () async {
    if (!reste.moveNext()) throw StateError('saisies épuisées');
    return reste.current;
  }).interpret(programme);
  return sortie;
}

/// Traduit [source] en Python et exécute le résultat.
Future<String> _viaPython(String source, List<String> saisies, Directory dossier) async {
  final programme = Parser(Lexer(source).scanTokens()).parse();
  final code = PythonTranspiler().transpile(programme);
  final fichier = File('${dossier.path}/programme.py')..writeAsStringSync(code);
  final python = await Process.start('python3', [fichier.path], environment: {'PYTHONIOENCODING': 'utf-8'});
  final sortie = python.stdout.transform(utf8.decoder).join();
  final erreurs = python.stderr.transform(utf8.decoder).join();
  // Un programme refusé par Python se ferme avant d'avoir lu ses saisies.
  python.stdin.done.ignore();
  python.stdin.write(saisies.map((s) => '$s\n').join());
  await python.stdin.close().catchError((_) {});
  if (await python.exitCode != 0) {
    fail('Le code Python généré a échoué :\n${await erreurs}\n--- code ---\n$code');
  }
  return sortie;
}

void main() {
  late Directory dossier;

  setUpAll(() {
    if (Process.runSync('python3', ['--version']).exitCode != 0) {
      throw StateError('python3 est requis pour ces tests');
    }
    dossier = Directory.systemTemp.createTempSync('senalgo_py');
  });

  tearDownAll(() => dossier.deleteSync(recursive: true));

  /// Vérifie que les deux exécutions donnent exactement le même résultat.
  Future<void> memeResultat(String titre, String source, [List<String> saisies = const []]) async {
    final attendu = await _viaInterpreteur(source, saisies);
    final obtenu = await _viaPython(source, saisies, dossier);
    expect(obtenu, equals(attendu), reason: 'divergence sur « $titre »');
  }

  test('Un appel avec paramètre résultat imbriqué dans une expression', () async {
    // Régression : la traduction produisait « x = (3 + Calcul(5, t)) », or la
    // fonction Python renvoie un tuple. Le code levait une TypeError et « t »
    // n'était jamais mis à jour.
    await memeResultat('appel imbriqué', '''
ALGORITHME T
FONCTION Calcul(donnee a : entier, resultat trace : entier) : entier
DEBUT
  trace <- a
  RETOURNER a * 2
FIN

VARIABLES x, t : entier
DEBUT
  x <- 3 + Calcul(5, t)
  ecrire(x, " ", t)
FIN
''');
  });

  test('Deux appels imbriqués dans la même expression', () async {
    await memeResultat('deux appels', '''
ALGORITHME T
FONCTION F(donnee a : entier, resultat vu : entier) : entier
DEBUT
  vu <- a
  RETOURNER a + 1
FIN

VARIABLES x, p, q : entier
DEBUT
  x <- F(1, p) * F(10, q)
  ecrire(x, " ", p, " ", q)
FIN
''');
  });

  test("Appel avec paramètre résultat dans une condition de SI", () async {
    await memeResultat('condition SI', '''
ALGORITHME T
FONCTION Test(donnee a : entier, resultat vu : entier) : entier
DEBUT
  vu <- a
  RETOURNER a
FIN

VARIABLES v : entier
DEBUT
  SI Test(4, v) > 2 ALORS
    ecrire("grand ", v)
  SINON
    ecrire("petit ", v)
  FINSI
FIN
''');
  });

  test('Appel avec paramètre résultat dans une condition de TANT QUE', () async {
    // La condition doit être réévaluée à chaque tour : la remontée ne peut pas
    // se faire avant la boucle.
    await memeResultat('condition TANT QUE', '''
ALGORITHME T
FONCTION Suivant(donnee a : entier, resultat vu : entier) : entier
DEBUT
  vu <- a + 1
  RETOURNER a + 1
FIN

VARIABLES i, v : entier
DEBUT
  i <- 0
  TANTQUE Suivant(i, v) < 4 FAIRE
    i <- i + 1
  FINTANTQUE
  ecrire(i, " ", v)
FIN
''');
  });

  test('Procédure donnée-résultat appelée comme instruction', () async {
    await memeResultat('échange', '''
ALGORITHME T
PROCEDURE Echanger(donnee-resultat a : entier, donnee-resultat b : entier)
VARIABLES tmp : entier
DEBUT
  tmp <- a
  a <- b
  b <- tmp
FIN

VARIABLES x, y : entier
DEBUT
  x <- 1
  y <- 2
  Echanger(x, y)
  ecrire(x, " ", y)
FIN
''');
  });

  test('Programme sans paramètre de sortie : boucles, tableaux, conditions', () async {
    await memeResultat('programme complet', '''
ALGORITHME T
VARIABLES
  t : TABLEAU[1..5] DE entier
  i, s : entier
DEBUT
  POUR i ALLANT DE 1 à 5 FAIRE
    t[i] <- i * i
  FINPOUR
  s <- 0
  POUR i ALLANT DE 1 à 5 FAIRE
    s <- s + t[i]
  FINPOUR
  SI s > 50 ALORS
    ecrire("grand ", s)
  SINONSI s > 20 ALORS
    ecrire("moyen ", s)
  SINON
    ecrire("petit ", s)
  FINSI
FIN
''');
  });

  test('REPETER ... JUSQU\'A', () async {
    await memeResultat('repeter', '''
ALGORITHME T
VARIABLES n : entier
DEBUT
  n <- 0
  REPETER
    n <- n + 1
  JUSQUA n >= 4
  ecrire(n)
FIN
''');
  });

  group('DIV et MOD avec des opérandes négatifs', () {
    // Régression : DIV se traduisait par // et MOD par % de Python, qui
    // arrondissent vers moins l'infini et suivent le signe du diviseur. DIV
    // tronque vers zéro et MOD reste toujours positif (comme ~/ et % de
    // Dart, que suit l'interprète) : les deux ne coïncidaient que pour des
    // opérandes positifs, jamais exercés par les autres tests de ce fichier.

    test('DIV, dividende négatif', () async {
      await memeResultat('DIV dividende négatif', '''
ALGORITHME T
VARIABLES a : entier
DEBUT
  a <- (-7) DIV 2
  ecrire(a)
FIN
''');
    });

    test('DIV, diviseur négatif', () async {
      await memeResultat('DIV diviseur négatif', '''
ALGORITHME T
VARIABLES a : entier
DEBUT
  a <- 7 DIV (-2)
  ecrire(a)
FIN
''');
    });

    test('DIV, dividende et diviseur négatifs', () async {
      await memeResultat('DIV deux négatifs', '''
ALGORITHME T
VARIABLES a : entier
DEBUT
  a <- (-7) DIV (-2)
  ecrire(a)
FIN
''');
    });

    test('MOD, diviseur négatif', () async {
      await memeResultat('MOD diviseur négatif', '''
ALGORITHME T
VARIABLES a : entier
DEBUT
  a <- 7 MOD (-3)
  ecrire(a)
FIN
''');
    });

    test('MOD, dividende négatif', () async {
      await memeResultat('MOD dividende négatif', '''
ALGORITHME T
VARIABLES a : entier
DEBUT
  a <- (-7) MOD 3
  ecrire(a)
FIN
''');
    });

    test('MOD, dividende et diviseur négatifs', () async {
      await memeResultat('MOD deux négatifs', '''
ALGORITHME T
VARIABLES a : entier
DEBUT
  a <- (-7) MOD (-3)
  ecrire(a)
FIN
''');
    });

    test('DIV et MOD, opérandes positifs : non-régression', () async {
      await memeResultat('DIV/MOD positifs', '''
ALGORITHME T
VARIABLES a, b : entier
DEBUT
  a <- 17 DIV 5
  b <- 17 MOD 5
  ecrire(a, " ", b)
FIN
''');
    });
  });

  test('entier(x) : conversion d\'un réel, y compris négatif', () async {
    // Régression : 'entier' est le mot réservé du type ET le nom de cette
    // fonction intégrée ; 'entier(x)' ne passait pas l'analyse syntaxique,
    // donc ce chemin (parseur, analyse sémantique, interprète, transpileur)
    // n'avait jamais été exercé de bout en bout.
    await memeResultat('entier() sur un réel positif et un réel négatif', '''
ALGORITHME T
VARIABLES x, y : reel
VARIABLES a, b : entier
DEBUT
  x <- 3.9
  y <- -3.9
  a <- entier(x)
  b <- entier(y)
  ecrire(a, " ", b)
FIN
''');
  });

  group('Chaque exemple livré donne un Python qui tourne', () {
    // Régression : 18 exemples sur 19 produisaient une SyntaxError, faute
    // d'échapper les sauts de ligne, sans qu'aucun test ne s'en aperçoive.
    const saisies = <String, List<String>>{
      "Table de multiplication": ['7'],
      "Factorielle": ['6'],
      "Somme Simple": ['12', '30'],
      "Parité d'un nombre": ['9'],
      "Infos Personne (Chaînes)": ['Awa', 'Diop', '20'],
      "Calculatrice Simple": ['7', '2'],
      "Triangle d'étoiles (Imbriqué)": ['4'],
      "Jeu : Devine le nombre (REPETER)": ['10', '90', '42'],
      "PGCD (TANTQUE)": ['48', '18'],
      "Somme chiffres (TANTQUE)": ['4096'],
      "Tri à Bulle (Tableaux)": ['5', '1', '4', '2', '3'],
      "Taux selon montant ": ['2500'],
      "Mois en lettres (SELON valeurs)": ['8'],
      "Procédure donnée-résultat (passage par référence)": [],
      "Compteur (Tant que … Faire)": [],
      "Rectangle d'étoiles (procédure avec paramètre)": ['5', '3'],
      "Saisie contrôlée (fonction qui redemande)": ['-4', '-1', '6'],
      "Mini et maxi d'un tableau (paramètres résultats)": ['12.5', '8.25', '17.5', '9.75', '14.5'],
      "Tri par échange (tableau en donnée-résultat)": ['9', '4', '2', '7', '1'],
    };

    test('Les saisies couvrent exactement les exemples', () {
      expect(saisies.keys.toSet(), kExamplePrograms.map((e) => e.title).toSet());
    });

    for (final e in kExamplePrograms) {
      test(e.title, () => memeResultat(e.title, e.code, saisies[e.title]!));
    }
  });

  test('Sauts de ligne, tabulations, apostrophes et barres obliques dans un texte', () async {
    await memeResultat('échappements', r"""
ALGORITHME T
DEBUT
  ecrire("a\nb\tc", " l'un \\ \"deux\"\n", '\n')
FIN
""");
  });

  group('Variables du programme principal dans un sous-programme', () {
    test('Constante lue par une fonction', () async {
      await memeResultat('constante', """
ALGORITHME T
CONSTANTES
  PI = 3.14
VARIABLES s : reel
FONCTION Aire(r : reel) : reel
DEBUT
  RETOURNER PI * r * r
FIN
DEBUT
  s <- Aire(2.0)
  ecrire(s)
FIN
""");
    });

    test('Variable modifiée par affectation, saisie et paramètre résultat', () async {
      await memeResultat('globales modifiées', """
ALGORITHME T
VARIABLES n, m, k : entier
PROCEDURE Donner(resultat x : entier)
DEBUT
  x <- 7
FIN
PROCEDURE Tout()
DEBUT
  n <- n + 1
  lire(m)
  Donner(k)
FIN
DEBUT
  n <- 1
  Tout()
  Tout()
  ecrire(n, " ", m, " ", k)
FIN
""", ['4', '5']);
    });

    test('Une variable locale ou un compteur masque celle du programme principal', () async {
      await memeResultat('masquage', """
ALGORITHME T
VARIABLES n, i : entier
PROCEDURE P()
VARIABLES n : entier
DEBUT
  n <- 50
  POUR i ALLANT DE 1 à 3 FAIRE
    n <- n + i
  FINPOUR
  ecrire(n, " ")
FIN
DEBUT
  n <- 1
  i <- 9
  P()
  ecrire(n, " ", i)
FIN
""");
    });

    test('Tableau : la borne inférieure reste connue', () async {
      await memeResultat('tableau global', """
ALGORITHME T
CONSTANTES
  DEB = 5
VARIABLES
  t : TABLEAU[DEB..8] DE entier
PROCEDURE Remplir()
VARIABLES i : entier
DEBUT
  POUR i ALLANT DE 5 à 8 FAIRE
    t[i] <- i * 10
  FINPOUR
FIN
DEBUT
  Remplir()
  ecrire(t[5], " ", t(8))
FIN
""");
    });

    test("Les bornes d'un paramètre ne débordent pas sur le sous-programme suivant", () async {
      await memeResultat('portée des bornes', """
ALGORITHME T
VARIABLES
  t : TABLEAU[1..2] DE entier
PROCEDURE A(t : TABLEAU[5..6] DE entier)
DEBUT
FIN
FONCTION B() : entier
DEBUT
  RETOURNER t[2]
FIN
DEBUT
  t[1] <- 10
  t[2] <- 20
  ecrire(B())
FIN
""");
    });
  });

  group('Noms autorisés en SenAlgo mais pas en Python', () {
    test('Variables, paramètres et tableau', () async {
      await memeResultat('noms réservés', """
ALGORITHME T
VARIABLES
  str : chaine
  is, print, str_ : entier
  in : TABLEAU[1..2] DE entier
FONCTION Double(def : entier) : entier
DEBUT
  RETOURNER def * 2
FIN
DEBUT
  str <- "abc"
  str_ <- 3
  is <- Double(str_)
  in[1] <- 8
  print <- 0
  POUR range ALLANT DE 1 à 3 FAIRE
    print <- print + range
  FINPOUR
  ecrire(str, " ", str_, " ", is, " ", in[1], " ", print)
FIN
""");
    });

    test('Sous-programme nommé comme un mot de Python ou comme une variable', () async {
      await memeResultat('noms de sous-programmes', """
ALGORITHME T
VARIABLES carre : entier
FONCTION main(n : entier) : entier
DEBUT
  RETOURNER n + 1
FIN
FONCTION carre(n : entier) : entier
DEBUT
  RETOURNER n * n
FIN
DEBUT
  carre <- carre(4)
  ecrire(carre, " ", main(1))
FIN
""");
    });
  });

  test('Lire une case notée avec des parenthèses', () async {
    await memeResultat('lire t(i)', """
ALGORITHME T
VARIABLES
  t : TABLEAU[1..2] DE entier
DEBUT
  lire(t(1))
  lire(t(2))
  ecrire(t(1) + t(2))
FIN
""", ['3', '4']);
  });

  test('Appel avec paramètre résultat dans un RETOURNER et dans un SELON', () async {
    await memeResultat('remontée', """
ALGORITHME T
FONCTION F(donnee a : entier, resultat vu : entier) : entier
DEBUT
  vu <- a
  RETOURNER a + 1
FIN
FONCTION G(a : entier) : entier
VARIABLES v : entier
DEBUT
  RETOURNER F(a, v) * 10
FIN
VARIABLES w : entier
DEBUT
  SELON F(2, w) FAIRE
    1 : ecrire("un")
    3 : ecrire("trois")
    SINON ecrire("autre")
  FINSELON
  ecrire(" ", w, " ", G(4))
FIN
""");
  });
}
