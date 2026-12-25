import 'package:flutter/material.dart';

import '../../core/trace/trace.dart';

/// Ce que montre la scène autour des boîtes de variables.
enum Decor { boites, chemins, circuit, tableau, pile }

/// Un nombre que l'élève peut changer pour voir ce que ça change.
class Reglage {
  final String cle, libelle;
  final int min, max, depart;
  const Reglage(this.cle, this.libelle, {required this.min, required this.max, required this.depart});
}

class Essai {
  final List<String> entrees;
  final String attendu;
  const Essai(this.entrees, this.attendu);
}

class Defi {
  final String consigne, depart, indice, solution;
  final List<Essai> essais;
  const Defi({
    required this.consigne,
    required this.depart,
    required this.indice,
    required this.solution,
    required this.essais,
  });
}

class Lecon {
  final String id, chapitre, titre, resume;
  final IconData icone;
  final Decor decor;

  /// L'idée, une phrase par bulle.
  final List<String> idee;

  /// Le piège classique, dit simplement.
  final String attention;
  final String source;

  /// Ce qui est tapé au clavier pendant l'animation.
  final List<String> entrees;
  final Reglage reglage;
  final List<Defi> defis;

  /// Le nom de chaque chemin d'un SI ou d'un SELON.
  final List<String> chemins;

  /// Les variables qui désignent une case : elles glissent sous le tableau.
  final List<String> curseurs;

  /// Ligne de remplissage du tableau, exécutée sans être animée.
  final int? ligneCachee;

  const Lecon({
    required this.id,
    required this.chapitre,
    required this.titre,
    required this.resume,
    required this.icone,
    required this.decor,
    required this.idee,
    required this.attention,
    required this.source,
    required this.reglage,
    required this.defis,
    this.entrees = const [],
    this.chemins = const [],
    this.curseurs = const [],
    this.ligneCachee,
  });

  String _remplir(String modele, int valeur) => modele.replaceAll('{{${reglage.cle}}}', '$valeur');

  String programme(int valeur) => _remplir(source, valeur);

  Future<Trace> executer(int valeur) => enregistrer(
        programme(valeur),
        entrees: [for (final e in entrees) _remplir(e, valeur)],
        ignorer: ligneCachee,
      );
}

/// Ce que contient une condition ou un choix, sans les mots autour.
String questionDe(String ligne) => ligne
    .trim()
    .replaceAll(RegExp(r"^(SI|SELON|TANT\s*QUE|JUSQU'À)\s+|\s+(ALORS|FAIRE)$", caseSensitive: false), '');

/// Raconte en une phrase ce qui vient de se passer entre deux étapes.
String raconter(Etape avant, Etape apres, String source) {
  final lignes = source.split('\n');
  final n = avant.ligne;
  final brute = n == null || n > lignes.length ? '' : lignes[n - 1];
  final texte = brute.trim();

  if (apres.sortie != null) {
    final appel = apres.sortie!;
    if (apres.retour != null) {
      return '$appel répond ${afficherValeur(apres.retour)}. '
          '${apres.pile.isEmpty ? 'On revient au programme principal.' : 'On revient à ${apres.pile.last}, qui attendait.'}';
    }
    final recus = apres.ecrits.map((l) => '$l reçoit ${afficherValeur(apres.valeur(l))}').join(' et ');
    return '${appel.nom} a fini son travail.${recus.isEmpty ? '' : ' $recus.'}';
  }
  if (apres.entree != null) {
    return 'On appelle ${apres.entree}. ${apres.pile.length > 1 ? 'L’appel précédent attend sa réponse.' : 'Le programme principal attend.'}';
  }
  if (apres.compteur != null) {
    final c = apres.compteur!;
    if (apres.tour == null) return 'Tous les tours de $c sont faits : on sort de la boucle.';
    return avant.boucles.contains(c)
        ? 'Le compteur $c passe à ${apres.tour} : on refait un tour.'
        : 'La boucle démarre : le compteur $c vaut ${apres.tour}.';
  }
  if (apres.condition != null) {
    final vrai = apres.condition!;
    final question = questionDe(brute);
    final mot = texte.toUpperCase();
    if (mot.startsWith('SELON')) {
      return '$question vaut ${afficherValeur(apres.variables[question])} : on prend le chemin qui correspond.';
    }
    final reponse = '« $question » ? C’est ${vrai ? 'VRAI' : 'FAUX'} : ';
    if (mot.startsWith('TANT')) return '$reponse${vrai ? 'on fait un tour.' : 'on sort de la boucle.'}';
    if (mot.startsWith('JUSQU')) return '$reponse${vrai ? 'on sort de la boucle.' : 'on refait un tour.'}';
    if (vrai) return '${reponse}on prend le chemin ALORS.';
    return '$reponse${_aUnSinon(lignes, n!) ? 'on prend le chemin SINON.' : 'on ne fait rien.'}';
  }
  if (apres.ecrits.isNotEmpty) {
    final cible = apres.ecrits.last;
    final valeur = afficherValeur(apres.valeur(cible));
    final endroit = '${cible.indice == null ? 'la boîte' : 'la case'} $cible';
    if (RegExp(r'^(lire|saisir)', caseSensitive: false).hasMatch(texte)) {
      return 'On tape $valeur au clavier. La valeur va dans $endroit.';
    }
    final calcul = texte.split(RegExp(r'<-|←|:=')).last.trim();
    final debut = RegExp(r'^\w+$').hasMatch(calcul) && apres.vols.isEmpty
        ? 'On range $valeur dans $endroit.'
        : RegExp(r'^\w+(\[[^\]]*\])?$').hasMatch(calcul)
            ? 'On copie $calcul : $valeur va dans $endroit.'
            : 'On calcule $calcul : ça fait $valeur. On range $valeur dans $endroit.';
    final ancienne = afficherValeur(avant.valeur(cible));
    return avant.estRemplie(cible) && ancienne != valeur
        ? '$debut L’ancienne valeur, $ancienne, disparaît.'
        : debut;
  }
  if (apres.nouveau.trim().isNotEmpty) return 'L’écran affiche : ${apres.nouveau.trim()}';
  if (apres.nouveau.isNotEmpty) return 'L’écran passe à la ligne.';
  if (RegExp(r'^R[EÉ]P[EÉ]TER', caseSensitive: false).hasMatch(texte)) {
    return 'On entre dans la boucle sans poser de question.';
  }
  return 'On passe à la ligne suivante.';
}

/// Le SI de la ligne [n] a-t-il un SINON au même niveau ?
bool _aUnSinon(List<String> lignes, int n) {
  int marge(String l) => l.length - l.trimLeft().length;
  final niveau = marge(lignes[n - 1]);
  for (final l in lignes.skip(n)) {
    if (l.trim().isEmpty || marge(l) > niveau) continue;
    return l.trim().toUpperCase().startsWith('SINON');
  }
  return false;
}

/// Une question posée avant de jouer l'étape [etape].
class Question {
  final int etape;
  final String texte;
  final List<String> choix;
  final String reponse;
  const Question(this.etape, this.texte, this.choix, this.reponse);
}

/// Tire de la trace jusqu'à [max] questions, dans l'ordre du programme.
List<Question> questionsPour(Trace trace, String source, {int max = 5}) {
  final lignes = source.split('\n');
  final toutes = <Question>[];
  for (var k = 1; k < trace.etapes.length; k++) {
    final avant = trace.etapes[k - 1], apres = trace.etapes[k];
    if (apres.sortie != null) {
      if (apres.retour is int) {
        toutes.add(_nombre(k, 'Que va répondre ${apres.sortie} ?', apres.retour as int, avant, null));
      }
    } else if (apres.entree != null) {
      continue;
    } else if (apres.compteur != null) {
      if (apres.tour != null && avant.boucles.contains(apres.compteur)) {
        toutes.add(_boite(k, Lieu(apres.compteur!), avant, apres));
      }
    } else if (apres.condition != null) {
      final ligne = lignes[(avant.ligne ?? 1) - 1];
      if (ligne.trim().toUpperCase().startsWith('SELON')) continue;
      toutes.add(Question(k, '« ${questionDe(ligne)} » ? La réponse sera…', const ['Vrai', 'Faux'],
          apres.condition! ? 'Vrai' : 'Faux'));
    } else if (apres.ecrits.length == 1 && apres.valeur(apres.ecrits.first) is int) {
      toutes.add(_boite(k, apres.ecrits.first, avant, apres));
    }
  }
  if (toutes.length <= max) return toutes;
  return [for (var i = 0; i < max; i++) toutes[(i * (toutes.length - 1) / (max - 1)).round()]];
}

Question _boite(int k, Lieu cible, Etape avant, Etape apres) => _nombre(
    k,
    'Que contiendra ${cible.indice == null ? 'la boîte' : 'la case'} $cible après la ligne en vert ?',
    apres.valeur(cible) as int,
    avant,
    cible);

/// Les mauvaises réponses viennent des erreurs courantes : l'ancienne valeur,
/// celle d'une autre boîte, ou un cran d'écart.
Question _nombre(int k, String texte, int juste, Etape avant, Lieu? cible) {
  final choix = <int>{
    juste,
    if (cible != null && avant.estRemplie(cible) && avant.valeur(cible) is int) avant.valeur(cible) as int,
    for (final e in avant.variables.entries)
      if (e.value is int && avant.estRemplie(Lieu(e.key))) e.value as int,
    juste + 1,
    juste - 1,
    juste + 2,
  }.take(3).toList()
    ..sort();
  return Question(k, texte, [for (final c in choix) '$c'], '$juste');
}

/// Vérifie un défi. Renvoie null si tout est bon, sinon ce qui ne va pas.
Future<String?> corriger(Defi defi, String source) async {
  String net(String s) => s.trim().replaceAll(RegExp(r'\s+'), ' ');
  for (final essai in defi.essais) {
    final trace = await enregistrer(source,
        entrees: essai.entrees, detail: false, delai: const Duration(milliseconds: 1500));
    if (trace.erreur != null) return trace.erreur;
    if (net(trace.console) == net(essai.attendu)) continue;
    final avec = essai.entrees.isEmpty ? '' : 'Avec ${essai.entrees.join(' puis ')}, ';
    final obtenu = net(trace.console);
    return '${avec.isEmpty ? 'Il' : '${avec}il'} fallait afficher « ${essai.attendu} ». '
        '${obtenu.isEmpty ? 'Ton programme n’affiche rien.' : 'Ton programme affiche « $obtenu ».'}';
  }
  return null;
}
