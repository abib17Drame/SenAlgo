@Timeout(Duration(seconds: 30))
library;

import 'dart:async';

import 'package:senalgo/core/interpreter/interpreter.dart';
import 'package:senalgo/core/lexer/lexer.dart';
import 'package:senalgo/core/parser/parser.dart';
import 'package:test/test.dart';

/// Exécute [source] et renvoie ce qu'il affiche.
///
/// Dans la zone racine, comme l'application : celle de `test` relève la pile à
/// chaque `await`, ce qui prend des minutes sur une récursion profonde.
Future<String> _executer(String source) async {
  // Une erreur ne passe pas d'une zone à l'autre : on la transporte en valeur.
  final (sortie, erreur) = await Zone.root.run(() async {
    try {
      return (await _interpreter(source), null);
    } catch (e) {
      return ('', e);
    }
  });
  if (erreur != null) throw erreur;
  return sortie;
}

Future<String> _interpreter(String source) async {
  final sortie = StringBuffer();
  await Interpreter(onPrint: sortie.write, onRead: () async => '')
      .interpret(Parser(Lexer(source).scanTokens()).parse());
  return sortie.toString();
}

/// Une fonction qui s'appelle [n] fois ; [fond] est ce qu'elle fait à la fin.
String _fonction(int n, {String fond = 'RETOURNER 0'}) => '''
ALGORITHME Profondeur
FONCTION F(n : entier) : entier
DEBUT
  SI n = 0 ALORS
    $fond
  FINSI
  RETOURNER 1 + F(n - 1)
FIN
DEBUT
  ecrire(F($n))
FIN
''';

void main() {
  // Régression : la remontée débordait la pile vers 200 appels. La limite de
  // temps du fichier compte aussi : 5000 appels ont un moment pris 25 s.
  test('Une fonction peut s\'appeler des milliers de fois', () async {
    expect(await _executer(_fonction(200)), '200');
    expect(await _executer(_fonction(Interpreter.appelsImbriquesMax - 1)),
        '${Interpreter.appelsImbriquesMax - 1}');
  });

  test('Une procédure à paramètre donnée-résultat aussi', () async {
    expect(await _executer('''
ALGORITHME T
VARIABLES total : entier
PROCEDURE Compter(donnee n : entier, donnee-resultat t : entier)
DEBUT
  SI n > 0 ALORS
    t <- t + 1
    Compter(n - 1, t)
  FINSI
FIN
DEBUT
  Compter(3000, total)
  ecrire(total)
FIN
'''), '3000');
  });

  test('Une récursion sans fin s\'arrête avec un message', () async {
    await expectLater(
      _executer(_fonction(-1)),
      throwsA(allOf(contains("Trop d'appels imbriqués"), contains("'F'"))),
    );
  });

  test('Une erreur au fond de la récursion remonte intacte', () async {
    await expectLater(
      _executer(_fonction(3000, fond: 'RETOURNER 1 DIV 0')),
      throwsA(contains('zéro')),
    );
  });

  test('Les appels terminés ne comptent pas dans la limite', () async {
    expect(await _executer('''
ALGORITHME T
VARIABLES i, s : entier
FONCTION Un() : entier
DEBUT
  RETOURNER 1
FIN
DEBUT
  POUR i ALLANT DE 1 à ${Interpreter.appelsImbriquesMax + 500} FAIRE
    s <- s + Un()
  FINPOUR
  ecrire(s)
FIN
'''), '${Interpreter.appelsImbriquesMax + 500}');
  });
}
