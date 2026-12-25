import 'dart:async';

import '../analyzer/semantic_analyzer.dart';
import '../ast/ast.dart';
import '../interpreter/environment.dart';
import '../interpreter/interpreter.dart';
import '../interpreter/observateur.dart';
import '../lexer/lexer.dart';
import '../parser/parser.dart';

/// Une variable, ou une case de tableau si [indice] est donné.
class Lieu {
  final String nom;
  final int? indice;
  const Lieu(this.nom, [this.indice]);

  @override
  bool operator ==(Object other) => other is Lieu && other.nom == nom && other.indice == indice;
  @override
  int get hashCode => Object.hash(nom, indice);
  @override
  String toString() => indice == null ? nom : '$nom[$indice]';
}

/// Une valeur copiée pour en calculer une autre.
class Vol {
  final Lieu de, vers;
  final dynamic valeur;
  const Vol(this.de, this.vers, this.valeur);
}

/// Copie d'un tableau à un instant donné.
class TableauFige {
  final int debut;
  final List<dynamic> valeurs;
  TableauFige.de(ArrayData t) : debut = t.lower, valeurs = List.unmodifiable(t.values);
}

/// Un sous-programme en cours d'exécution.
class Appel {
  final String nom;
  final Map<String, dynamic> parametres;
  const Appel(this.nom, this.parametres);

  @override
  String toString() => '$nom(${parametres.values.map(afficherValeur).join(', ')})';
}

/// L'état juste avant d'exécuter [ligne], et ce qui s'est passé depuis
/// l'étape précédente.
class Etape {
  final int? ligne;
  final Map<String, dynamic> variables;
  final Set<Lieu> lus;
  final Set<Lieu> ecrits;
  final List<Vol> vols;
  final bool? condition;

  /// Nombre de conditions évaluées : un SELON en essaie plusieurs.
  final int essais;

  /// Compteur d'un POUR qui vient de changer, et sa valeur. Une valeur
  /// absente signale la sortie de la boucle.
  final String? compteur;
  final int? tour;

  /// Compteurs des POUR en cours.
  final Set<String> boucles;

  /// Les sous-programmes ouverts, le plus récent à la fin.
  final List<Appel> pile;

  /// L'appel qui vient de commencer, ou celui qui vient de se terminer.
  final Appel? entree;
  final Appel? sortie;
  final dynamic retour;

  /// Ce qui a déjà reçu une valeur : le reste est indéterminé.
  final Set<Lieu> remplies;

  /// Toute la console, et ce que l'étape vient d'y ajouter.
  final String console;
  final String nouveau;

  const Etape({
    required this.ligne,
    required this.variables,
    this.lus = const {},
    this.ecrits = const {},
    this.vols = const [],
    this.condition,
    this.essais = 0,
    this.compteur,
    this.tour,
    this.boucles = const {},
    this.pile = const [],
    this.entree,
    this.sortie,
    this.retour,
    this.remplies = const {},
    this.console = '',
    this.nouveau = '',
  });

  bool estRemplie(Lieu lieu) => remplies.contains(lieu);

  /// Le contenu de [lieu], ou null s'il n'existe pas.
  dynamic valeur(Lieu lieu) {
    final v = variables[lieu.nom];
    if (lieu.indice == null) return v;
    if (v is! TableauFige) return null;
    final i = lieu.indice! - v.debut;
    return i < 0 || i >= v.valeurs.length ? null : v.valeurs[i];
  }

  /// Rien de visible ne s'est passé depuis l'étape précédente.
  bool get vide =>
      ecrits.isEmpty && condition == null && compteur == null && entree == null &&
      sortie == null && nouveau.isEmpty;
}

/// Écrit une valeur simplement : Vrai, 3, "texte".
String afficherValeur(dynamic v) => switch (v) {
      null => '?',
      bool b => b ? 'Vrai' : 'Faux',
      String s => '"$s"',
      double d => double.parse(d.toStringAsFixed(4)).toString(),
      TableauFige t => '[${t.valeurs.map(afficherValeur).join(', ')}]',
      ArrayData t => '[${t.values.map(afficherValeur).join(', ')}]',
      _ => v.toString(),
    };

/// Note ce que fait un programme, étape par étape.
class Suivi implements Observateur {
  /// Appelé pour les moments qui ne sont pas des instructions.
  final Future<void> Function(int? ligne)? surPause;
  Suivi({this.surPause});

  final _lus = <Lieu>{};
  final _ecrits = <Lieu>{};
  final _vols = <Vol>[];
  final _remplies = <Lieu>{};
  final _console = StringBuffer();
  final _pile = <Appel>[];
  final _lignesDAppel = <int?>[];
  final _sousProgrammes = <String>{};
  final _boucles = <String>{};
  int _dejaVu = 0;
  int? _ligne;
  bool? _condition;
  int _essais = 0;
  String? _compteur;
  int? _tour;
  Appel? _entree, _sortie;
  dynamic _retour;

  void afficher(String texte) => _console.write(texte);

  /// Fige l'état et repart à zéro pour l'étape suivante.
  Etape passer(Map<String, dynamic> valeurs, int? ligne) {
    final console = _console.toString();
    final etape = Etape(
      ligne: ligne,
      variables: {
        for (final e in valeurs.entries)
          e.key: e.value is ArrayData ? TableauFige.de(e.value) : e.value,
      },
      lus: Set.of(_lus),
      ecrits: Set.of(_ecrits),
      vols: List.of(_vols),
      condition: _condition,
      essais: _essais,
      compteur: _compteur,
      tour: _tour,
      boucles: Set.of(_boucles),
      pile: List.of(_pile),
      entree: _entree,
      sortie: _sortie,
      retour: _retour,
      remplies: Set.of(_remplies),
      console: console,
      nouveau: console.substring(_dejaVu),
    );
    _ligne = ligne;
    _dejaVu = console.length;
    _lus.clear();
    _ecrits.clear();
    _vols.clear();
    _condition = null;
    _essais = 0;
    _compteur = null;
    _tour = null;
    _entree = _sortie = null;
    _retour = null;
    return etape;
  }

  @override
  void lectureTableau(String nom, int indice) => _lus.add(Lieu(nom, indice));

  @override
  void ecriture(String nom, int? indice, ASTNode? valeur, Environment env) {
    final cible = Lieu(nom, indice);
    _ecrits.add(cible);
    _remplies.add(cible);
    if (valeur == null) return;
    for (final source in _sources(valeur)) {
      final v = _lire(source, env);
      if (v != null && v is! ArrayData) _vols.add(Vol(source, cible, v));
    }
  }

  dynamic _lire(Lieu lieu, Environment env) {
    try {
      final v = env.get(lieu.nom);
      if (lieu.indice == null) return v;
      return v is ArrayData ? v.values[lieu.indice! - v.lower] : null;
    } catch (_) {
      return null;
    }
  }

  /// Les endroits lus pour calculer [n], sans les indices de tableau.
  Set<Lieu> _sources(ASTNode n) => switch (n) {
        VariableNode v => {Lieu(v.name.lexeme)},
        ArrayAccessNode a => _lus.where((l) => l.nom == a.name.lexeme).toSet(),
        BinaryNode b => {..._sources(b.left), ..._sources(b.right)},
        UnaryNode u => _sources(u.right),
        // La valeur d'un sous-programme vient de lui, pas de ses paramètres.
        CallNode c when _sousProgrammes.contains(c.callee) => {},
        CallNode c => _lus.any((l) => l.nom == c.callee)
            ? _lus.where((l) => l.nom == c.callee).toSet()
            : {for (final a in c.arguments) ..._sources(a)},
        _ => {},
      };

  @override
  void condition(bool resultat) {
    _condition = resultat;
    _essais++;
  }

  @override
  Future<void> pause(int? ligne) async => surPause?.call(ligne);

  @override
  void tour(String compteur, int? valeur) {
    _compteur = compteur;
    _tour = valeur;
    valeur == null ? _boucles.remove(compteur) : _boucles.add(compteur);
    _remplies.add(Lieu(compteur));
  }

  @override
  Future<void> entreeAppel(String nom, Map<String, dynamic> parametres, int? ligne) async {
    _entree = Appel(nom, parametres);
    _pile.add(_entree!);
    _lignesDAppel.add(_ligne);
    _sousProgrammes.add(nom);
    await surPause?.call(ligne);
  }

  @override
  Future<void> sortieAppel(dynamic retour) async {
    if (_pile.isEmpty) return;
    final ligne = _lignesDAppel.removeLast();
    // Deux procédures qui finissent ensemble font deux étapes.
    if (_sortie != null) await surPause?.call(ligne);
    _sortie = _pile.removeLast();
    _retour = retour;
    // Après une procédure, la suite est l'instruction suivante.
    if (retour != null) await surPause?.call(ligne);
  }
}

/// Une exécution complète, que l'on peut rejouer dans les deux sens.
class Trace {
  final List<Etape> etapes;
  final String console;
  final String? erreur;
  const Trace(this.etapes, this.console, this.erreur);
}

/// Exécute [source] d'une traite et garde chaque étape.
///
/// Sans [detail], seule la console est conservée. [entrees] répond aux SAISIR.
/// Les étapes de la ligne [ignorer] sont sautées : c'est une préparation.
Future<Trace> enregistrer(
  String source, {
  List<String> entrees = const [],
  bool detail = true,
  int? ignorer,
  int maxEtapes = 1500,
  Duration delai = const Duration(seconds: 3),
}) async {
  final etapes = <Etape>[];
  final reponses = List.of(entrees);
  final sortie = StringBuffer();
  Timer? garde;
  String? erreur;
  var trop = false;
  try {
    final programme = Parser(Lexer(source).scanTokens()).parse();
    final refus = SemanticAnalyzer().analyser(programme).where((d) => d.estErreur);
    if (refus.isNotEmpty) return Trace(const [], '', refus.first.toString());

    late final Interpreter interpreteur;
    late final Suivi suivi;
    void arreter() {
      trop = true;
      interpreteur.demanderArret();
    }

    Future<void> noter(int? ligne) async {
      final etape = suivi.passer(interpreteur.environment.getAllValues(), ligne);
      if (ligne != null && ligne == ignorer) return;
      if (etapes.isNotEmpty && etape.vide && (ligne == null || ligne == etapes.last.ligne)) return;
      etapes.add(etape);
      if (etapes.length >= maxEtapes) arreter();
    }

    suivi = Suivi(surPause: noter);
    interpreteur = Interpreter(
      onPrint: (t) {
        sortie.write(t);
        suivi.afficher(t);
        if (sortie.length > 20000) arreter();
      },
      onRead: () async {
        if (reponses.isEmpty) throw 'Le programme demande plus de valeurs que prévu.';
        final reponse = reponses.removeAt(0);
        // Ce qu'on tape se voit à l'écran, puis Entrée passe à la ligne.
        suivi.afficher(' $reponse\n');
        return reponse;
      },
      observateur: detail ? suivi : null,
      onStatement: !detail
          ? null
          : (noeud, _) => noter((noeud.anchor ??
                  (noeud is ExpressionStmtNode ? noeud.expression.anchor : null))
              ?.line),
    );
    garde = Timer(delai, arreter);
    await interpreteur.interpret(programme);
    if (detail) await noter(null);
  } catch (e) {
    erreur = trop
        ? 'Ton programme ne s’arrête jamais. Regarde ce qui doit faire sortir de la boucle.'
        : e.toString();
  } finally {
    garde?.cancel();
  }
  return Trace(etapes, sortie.toString(), erreur);
}
