import '../../core/lexer/lexer.dart';

const _sections = ['algorithme', 'constantes', 'variables', 'debut', 'fonction', 'procedure'];
const _instructions = [
  ..._sections, 'fin', 'si', 'alors', 'sinon', 'sinonsi', 'finsi',
  'pour', 'finpour', 'tant que', 'faire', 'fintant que', 'répéter', "jusqu'à",
  'selon', 'finselon', 'retourner',
  'ecrire', 'ecrireln', 'afficher', 'afficherln', 'lire', 'saisir',
];
const _expressions = [
  'alors', 'faire', 'allant', 'de', 'pas', 'vrai', 'faux', 'et', 'ou', 'non',
  'div', 'mod', 'abs', 'racine',
];
const _types = ['entier', 'réel', 'booléen', 'chaîne', 'caractère', 'tableau'];
const _parametres = ['donnée', 'résultat', 'donnée-résultat'];

final _motAvant = RegExp(r'[\p{L}_][\p{L}\p{N}_]*$', unicode: true);
final _motApres = RegExp(r'^[\p{L}\p{N}_]+', unicode: true);
final _entete = RegExp(r'^(fonction|proc[eé]dure)\b', caseSensitive: false);
final _ligneSection = RegExp(
  r'^\s*(constantes?|const|variables?|var|d[eé]but|fonction|proc[eé]dure|algorithme|fin)(?![\p{L}\p{N}_])',
  caseSensitive: false, multiLine: true, unicode: true,
);

/// Longueur à partir de laquelle la liste s'ouvre.
const longueurMinimale = 2;
const _maximum = 6;

/// Mot en cours de frappe, juste avant [curseur].
String motAvant(String texte, int curseur) =>
    _motAvant.stringMatch(texte.substring(0, curseur)) ?? '';

/// Suite du mot, juste après [curseur].
String motApres(String texte, int curseur) =>
    _motApres.stringMatch(texte.substring(curseur)) ?? '';

/// Met [mot] en minuscules sans accents, pour comparer.
String sansAccents(String mot) {
  const avec = 'àâäéèêëîïôöùûüç', sans = 'aaaeeeeiioouuuc';
  return mot.toLowerCase().split('').map((c) {
    final i = avec.indexOf(c);
    return i < 0 ? c : sans[i];
  }).join();
}

/// Mots à proposer à l'endroit du curseur, vide s'il vaut mieux se taire.
List<String> completions(String texte, int curseur) {
  final mot = motAvant(texte, curseur);
  if (mot.length < longueurMinimale || motApres(texte, curseur).isNotEmpty) return const [];
  final avant = texte.substring(0, curseur - mot.length);
  if (_dansCommentaireOuTexte(avant)) return const [];

  final ligne = avant.substring(avant.lastIndexOf('\n') + 1).trim();
  final (mots, noms) = _candidats(avant, ligne);
  final cible = sansAccents(mot);
  final proposes = <String>{
    if (noms) ...nomsDeclares(texte).where((n) => sansAccents(n).startsWith(cible)),
    for (final m in mots)
      if (sansAccents(m).startsWith(cible)) _memeCasse(m, mot),
  };
  // Le mot est déjà complet : rien à proposer.
  if (proposes.any((p) => sansAccents(p) == cible)) return const [];
  return proposes.take(_maximum).toList();
}

/// Mots du langage possibles ici, et si les noms du programme le sont aussi.
(List<String>, bool) _candidats(String avant, String ligne) {
  final entete = _entete.hasMatch(ligne);
  if (ligne.endsWith(':')) return (_types, false);
  if (RegExp(r'tableau', caseSensitive: false).hasMatch(ligne)) return (['de', ..._types], true);
  if (entete) return ligne.contains('(') ? (_parametres, false) : (const [], false);
  if (RegExp(r'^algorithme$', caseSensitive: false).hasMatch(ligne)) return (const [], false);

  final section = _ligneSection.allMatches(avant).lastOrNull?.group(1)?.toLowerCase() ?? '';
  if (section.startsWith('var') || section.startsWith('const')) {
    return (ligne.isEmpty ? _sections : const [], false);
  }
  final debutInstruction = ligne.isEmpty ||
      RegExp(r'(?:^|\s)(alors|sinon|faire|d[eé]but)$', caseSensitive: false).hasMatch(ligne);
  return (debutInstruction ? _instructions : _expressions, true);
}

bool _dansCommentaireOuTexte(String avant) {
  var i = 0;
  while (i < avant.length) {
    final String fin;
    if (avant[i] == '"') {
      fin = '"';
    } else if (avant[i] == '{') {
      fin = '}';
    } else if (avant.startsWith('//', i)) {
      fin = '\n';
    } else {
      i++;
      continue;
    }
    final suite = avant.indexOf(fin, i + 1);
    if (suite < 0) return true;
    i = suite + 1;
  }
  return false;
}

/// Suit la casse déjà tapée : `ec` donne `ecrire`, `EC` donne `ECRIRE`.
String _memeCasse(String mot, String tape) {
  if (tape == tape.toUpperCase()) return mot.toUpperCase();
  if (tape[0] == tape[0].toUpperCase()) return mot[0].toUpperCase() + mot.substring(1);
  return mot;
}

/// Variables, constantes, fonctions et procédures déclarées dans [source].
Set<String> nomsDeclares(String source) {
  final noms = <String>{};
  void ajouter(String nom) {
    if (nom.isNotEmpty && !Lexer.isReservedWord(nom)) noms.add(nom);
  }

  for (final ligne in source.split('\n')) {
    final fonction = RegExp(
      r'^\s*(?:fonction|proc[eé]dure)\s+([\p{L}_][\p{L}\p{N}_]*)',
      caseSensitive: false, unicode: true,
    ).firstMatch(ligne);
    if (fonction != null) ajouter(fonction.group(1)!);
    for (final m in RegExp(
      r'([\p{L}_][\p{L}\p{N}_]*(?:\s*,\s*[\p{L}_][\p{L}\p{N}_]*)*)\s*:\s*\p{L}',
      unicode: true,
    ).allMatches(ligne)) {
      m.group(1)!.split(',').map((n) => n.trim()).forEach(ajouter);
    }
    final constante = RegExp(r'^\s*([\p{L}_][\p{L}\p{N}_]*)\s*=', unicode: true).firstMatch(ligne);
    if (constante != null) ajouter(constante.group(1)!);
  }
  return noms;
}
