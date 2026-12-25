import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../core/trace/trace.dart';
import '../theme.dart';
import 'lecons.dart';
import 'moteur3d.dart';

/// Avancement de [t] entre [a] et [b], ramené entre 0 et 1.
double _part(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

/// Traduit une trace en scène, à n'importe quel instant. La position 2.5 est
/// à mi-chemin entre les étapes 2 et 3 : on peut donc aussi reculer.
class SceneLecon {
  static List<Color> get _couleurs => [
        SenAlgoTheme.neonCyan, SenAlgoTheme.neonGreen, SenAlgoTheme.neonPink, SenAlgoTheme.neonYellow,
      ];

  final Trace trace;
  final Lecon lecon;
  final List<String> _noms;
  final List<String> _lignes;
  final String? _tableau;

  /// Endroit de la bille sur le circuit après chaque étape.
  late final List<double> _tours = _calculerTours();

  SceneLecon(this.trace, this.lecon, String source)
      : _lignes = source.split('\n'),
        _tableau = trace.etapes.last.variables.entries
            .where((e) => e.value is TableauFige)
            .firstOrNull
            ?.key,
        _noms = [
          for (final e in trace.etapes.last.variables.entries)
            if (e.value is! TableauFige && !lecon.curseurs.contains(e.key)) e.key,
        ];

  Decor get decor => lecon.decor;
  int get derniere => trace.etapes.length - 1;

  /// Ligne exécutée pour arriver à [position], ou null au départ.
  int? ligne(double position) =>
      position <= 0 ? null : trace.etapes[(position.ceil() - 1).clamp(0, derniere)].ligne;

  final _rubans = <Ruban>[];
  final _objets = <Objet>[];
  final _etiquettes = <Etiquette>[];

  Scene3D a(double position) {
    final k = position.floor().clamp(0, derniere);
    final suivante = min(k + 1, derniere);
    // À la dernière étape, plus rien ne bouge.
    final t = k == suivante ? 0.0 : (position - k).clamp(0.0, 1.0);
    _rubans.clear();
    _objets.clear();
    _etiquettes.clear();
    if (decor == Decor.tableau) _cases(k, suivante, t);
    _boites(k, suivante, t);
    if (decor == Decor.chemins) _chemins(k, suivante, t);
    if (decor == Decor.circuit) _circuit(k, suivante, t);
    if (decor == Decor.pile) _pile(k, suivante, t);
    final (largeur, hauteur, cible) = switch (decor) {
      Decor.boites => (max(7.5, _noms.length * 2.6 + 2), 5.6, const V3(0, 1.3, 0)),
      Decor.tableau when lecon.curseurs.length > 1 => (11.5, 7.6, const V3(1, 0.9, 0.8)),
      Decor.tableau => (10.5, 8.2, const V3(0, 0.9, 0.9)),
      Decor.pile when _noms.length > 2 => (14.5, 7.4, const V3(-0.7, 1.7, 0)),
      Decor.pile => (11.5, 7.4, const V3(0, 1.7, 0)),
      _ => (11.5, 7.4, const V3(0, 0.9, -0.2)),
    };
    return Scene3D(
      rubans: List.of(_rubans), objets: List.of(_objets), etiquettes: List.of(_etiquettes),
      largeur: largeur, hauteur: hauteur, cible: cible,
    );
  }

  // Les boîtes

  V3 _placeBoite(String nom) {
    final i = _noms.indexOf(nom);
    final x = (i - (_noms.length - 1) / 2) * 2.7;
    return switch (decor) {
      Decor.boites => V3(x, 0, 0),
      Decor.chemins => V3(x - 2.4, 0, 1.6),
      Decor.circuit => V3(x, 0, 2.5),
      // Avec plusieurs curseurs, la place devant le tableau est prise.
      Decor.tableau when lecon.curseurs.length > 1 => V3(_modele!.valeurs.length * 0.8 + 1.3 + x, 0, 0.6),
      Decor.tableau => V3(x, 0, 3.9),
      Decor.pile => V3(-3 + (i - (_noms.length - 1) / 2) * 1.9, 0, 1.2),
    };
  }

  Color _couleur(Lieu lieu) {
    if (lieu.indice != null) return SenAlgoTheme.neonPink;
    final i = _noms.indexOf(lieu.nom);
    return i < 0 ? SenAlgoTheme.neonYellow : _couleurs[i % _couleurs.length];
  }

  /// D'où part une valeur copiée, ou null si l'endroit n'est pas dessiné.
  V3? _depart(Lieu lieu, Etape etape) {
    if (lieu.indice != null) {
      return lieu.nom == _tableau
          ? _placeCase(lieu.indice!) + V3(0, _hauteur(etape.valeur(lieu)), 0)
          : null;
    }
    if (lecon.curseurs.contains(lieu.nom)) return _placeCurseur(lieu.nom, etape);
    return _noms.contains(lieu.nom) ? _placeBoite(lieu.nom) + const V3(0, 0.3, 0) : null;
  }

  Bloc _cube(V3 base, String texte, Color couleur, {double taille = 1.05, double opacite = 1}) =>
      Bloc(base, V3(taille, taille, taille), couleur, texte: texte, opacite: opacite);

  /// Les valeurs utiles volent vers [haut], où naît la nouvelle valeur.
  /// Renvoie la taille de cette nouvelle valeur, de 0 à 1.
  double _calcul(List<Vol> vols, V3 haut, Etape avant, double t) {
    final visibles = [for (final v in vols) if (_depart(v.de, avant) case final V3 d) (v, d)];
    for (final (i, (v, depart)) in visibles.indexed) {
      final x = Curves.easeInOutCubic.transform(_part(t, 0.02, 0.4));
      final arrivee = haut + V3((i - (visibles.length - 1) / 2) * 1.1, 0, 0);
      final p = V3.entre(depart, arrivee, x) + V3(0, sin(pi * x) * 0.9, 0);
      final fusion = _part(t, 0.42, 0.52);
      if (fusion < 1) {
        _objets.add(_cube(V3.entre(p, haut, fusion), afficherValeur(v.valeur), _couleur(v.de),
            taille: 0.8 * (1 - fusion * 0.6), opacite: 1 - fusion));
      }
    }
    final debut = visibles.isEmpty ? 0.05 : 0.44;
    return Curves.easeOutBack.transform(_part(t, debut, debut + 0.16));
  }

  void _boites(int k, int suivante, double t) {
    final avant = trace.etapes[k], apres = trace.etapes[suivante];
    for (final nom in _noms) {
      final lieu = Lieu(nom);
      final base = _placeBoite(nom), couleur = _couleur(lieu);
      final petite = decor == Decor.pile;
      final cote = petite ? 0.95 : 1.05;
      final ecrite = t > 0 && (apres.ecrits.contains(lieu) || (apres.compteur == nom && apres.tour != null));
      final pleine = avant.estRemplie(lieu);
      final fond = base + const V3(0, 0.12, 0);
      Objet? contenu;

      if (!ecrite) {
        if (pleine) contenu = _cube(fond, afficherValeur(avant.variables[nom]), couleur, taille: cote);
      } else {
        final haut = base + const V3(0, 3, 0);
        final nait = _calcul(apres.vols.where((v) => v.vers == lieu).toList(), haut, avant, t);
        final tombe = Curves.bounceOut.transform(_part(t, 0.64, 0.96));
        // L'ancienne valeur s'écrase quand la nouvelle arrive.
        final reste = 1 - _part(t, 0.64, 0.74);
        if (pleine && reste > 0) {
          contenu = Bloc(fond, V3(cote, cote * reste, cote), couleur,
              texte: reste > 0.6 ? afficherValeur(avant.variables[nom]) : null, opacite: reste);
        }
        if (nait > 0) {
          final cube = _cube(V3.entre(haut, fond, tombe), afficherValeur(apres.variables[nom]), couleur,
              taille: max(0.02, cote * nait));
          if (tombe > 0.75) {
            contenu = cube;
          } else {
            _objets.add(cube);
          }
        }
      }

      final mur = petite ? 1.35 : 1.5;
      _objets.add(Bloc(base, V3(mur, 1.35, mur), couleur, ouvert: true, contenu: contenu));
      if (contenu == null) {
        _etiquettes.add(Etiquette(base + const V3(0, 0.6, 0), '?', taille: 0.6, couleur: SenAlgoTheme.muted));
      }
      _etiquettes.add(Etiquette(base + const V3(0, -0.12, 1.05), nom,
          taille: 0.36, couleur: SenAlgoTheme.darkBg, fond: couleur));
    }
  }

  // Le tableau

  late final TableauFige? _modele =
      _tableau == null ? null : trace.etapes.last.variables[_tableau] as TableauFige;

  /// La plus grande valeur vue, pour garder la même échelle tout du long.
  late final double _maximum = [
    1.0,
    for (final e in trace.etapes)
      if (e.variables[_tableau] case final TableauFige t)
        for (final v in t.valeurs)
          if (v is num) v.abs().toDouble(),
  ].reduce(max);

  V3 _placeCase(int indice) {
    final n = _modele!.valeurs.length;
    return V3((indice - _modele.debut - (n - 1) / 2) * 1.6, 0, -1.4);
  }

  double _hauteur(dynamic v) => v is num ? 0.3 + 2.2 * v.abs() / _maximum : 0.3;

  Color _teinte(dynamic v) => v is num
      ? Color.lerp(SenAlgoTheme.neonCyan, SenAlgoTheme.neonPink, (v.abs() / _maximum).clamp(0, 1))!
      : SenAlgoTheme.border;

  V3 _placeCurseur(String nom, Etape etape) {
    final v = etape.variables[nom];
    final m = _modele!;
    final indice = (v is int ? v : 0).clamp(m.debut - 1, m.debut + m.valeurs.length);
    // Chaque curseur a son couloir, pour ne pas se cacher.
    final couloir = lecon.curseurs.indexOf(nom) * 1.15;
    return _placeCase(indice) + V3(0, 0.1, 2.1 + couloir);
  }

  void _cases(int k, int suivante, double t) {
    final avant = trace.etapes[k], apres = trace.etapes[suivante];
    final m = _modele!;
    for (var i = m.debut; i < m.debut + m.valeurs.length; i++) {
      final lieu = Lieu(_tableau!, i);
      final base = _placeCase(i);
      final pleine = avant.estRemplie(lieu);
      final ancienne = pleine ? avant.valeur(lieu) : null;
      final ecrite = t > 0 && apres.ecrits.contains(lieu);
      final lue = t > 0 && apres.lus.contains(lieu);
      var hauteur = _hauteur(ancienne);
      var couleur = _teinte(ancienne);
      var texte = pleine ? afficherValeur(ancienne) : '?';

      if (ecrite) {
        final nouvelle = apres.valeur(lieu);
        final haut = base + const V3(0, 3.5, 0);
        final nait = _calcul(apres.vols.where((v) => v.vers == lieu).toList(), haut, avant, t);
        final tombe = Curves.easeInCubic.transform(_part(t, 0.62, 0.78));
        final pousse = Curves.easeOutBack.transform(_part(t, 0.78, 1));
        if (nait > 0 && tombe < 1) {
          _objets.add(_cube(V3.entre(haut, base + V3(0, hauteur, 0), tombe), afficherValeur(nouvelle),
              _teinte(nouvelle), taille: max(0.02, 0.85 * nait)));
        }
        if (tombe >= 1) {
          hauteur = lerpDouble(hauteur, _hauteur(nouvelle), pousse)!;
          couleur = Color.lerp(couleur, _teinte(nouvelle), pousse.clamp(0, 1))!;
          texte = afficherValeur(nouvelle);
        }
      }
      // Une case lue se soulève et s'éclaire.
      final eclat = lue ? sin(pi * t) : 0.0;
      _objets.add(Bloc(base + V3(0, eclat * 0.3, 0), V3(1.25, hauteur, 1.25),
          Color.lerp(couleur, SenAlgoTheme.neonYellow, eclat * 0.8)!));
      _etiquettes.add(Etiquette(base + V3(0, hauteur + 0.42 + eclat * 0.3, 0), texte,
          taille: 0.46 + eclat * 0.12, couleur: pleine || ecrite ? SenAlgoTheme.ink : SenAlgoTheme.muted));
      _etiquettes.add(Etiquette(base + const V3(0, 0, 0.98), '$_tableau[$i]',
          taille: 0.27, couleur: SenAlgoTheme.muted));
    }

    for (final (c, nom) in lecon.curseurs.indexed) {
      final lieu = Lieu(nom);
      final etait = avant.estRemplie(lieu), sera = apres.estRemplie(lieu);
      if (!etait && (!sera || t == 0)) continue;
      final x = Curves.easeInOutCubic.transform(_part(t, 0.15, 0.85));
      final p = etait
          ? V3.entre(_placeCurseur(nom, avant), _placeCurseur(nom, apres), x)
          : _placeCurseur(nom, apres);
      final couleur = _couleurs[(c + 3) % 4];
      final v = (x > 0.5 || !etait ? apres : avant).variables[nom];
      _objets.add(Bloc(p + const V3(0, -0.1, 0), const V3(1.25, 0.07, 0.6), couleur, opacite: 0.35));
      _etiquettes.add(Etiquette(p, '$nom = ${afficherValeur(v)}',
          taille: 0.32, couleur: SenAlgoTheme.darkBg, fond: couleur, opacite: etait ? 1 : x));
    }
  }

  // Le carrefour

  void _chemins(int k, int suivante, double t) {
    const depart = V3(-4.6, 0.02, -1.4), fourche = V3(-0.9, 0.02, -1.4);
    final noms = lecon.chemins;
    final deux = noms.length == 2;
    V3 bout(int i) => V3(3, 0.02, deux ? -4 + i * 5.2 : -4.8 + i * 3.3);
    Color teinte(int i) => switch (i) {
          0 => SenAlgoTheme.neonGreen,
          1 when !deux => SenAlgoTheme.neonYellow,
          _ => SenAlgoTheme.error,
        };

    final iSi = trace.etapes.indexWhere((e) => e.condition != null);
    final etapeSi = iSi < 0 ? null : trace.etapes[iSi];
    final choix = etapeSi == null ? -1 : etapeSi.essais - (etapeSi.condition! ? 1 : 0);
    // 0 : au départ, 1 : arrivé au bout du chemin choisi.
    final x = iSi < 0 ? 0.0 : (k >= iSi ? 1.0 : (suivante == iSi ? t : 0.0));

    List<V3> virage(V3 fin) => [
          for (var i = 0; i <= 14; i++)
            V3.entre(fourche, fin, i / 14) +
                V3(0, 0, (fin.z - fourche.z) * (Curves.easeInOut.transform(i / 14) - i / 14)),
        ];
    for (var i = 0; i < noms.length; i++) {
      _rubans.add(Ruban(virage(bout(i)), SenAlgoTheme.border));
    }
    _rubans.add(Ruban(const [depart, fourche], SenAlgoTheme.border));

    final avance = Curves.easeInOut.transform(_part(x, 0.35, 1));
    var bille = V3.entre(depart, fourche, Curves.easeInOut.transform(_part(x, 0, 0.3)));
    if (avance > 0) {
      final route = [depart, ...virage(bout(choix))];
      final f = avance * 14;
      final i = min(13, f.floor());
      bille = V3.entre(route[i + 1], route[i + 2], f - i);
      _rubans.add(Ruban([...route.take(i + 2), bille], teinte(choix).withValues(alpha: 0.75), largeur: 0.26));
    }
    for (var i = 0; i < noms.length; i++) {
      final c = teinte(i), ou = bout(i);
      final allume = i == choix ? _part(x, 0.85, 1) : 0.0;
      _objets.add(Bloc(ou + const V3(0.9, 0, 0), V3(1.5, 0.35 + 0.25 * allume, 1.3),
          Color.lerp(SenAlgoTheme.raisedSurface, c, 0.25 + 0.75 * allume)!));
      _etiquettes.add(Etiquette(ou + V3(0.9, 1.25 + 0.2 * allume, 0), noms[i],
          taille: 0.4, couleur: allume > 0.5 ? SenAlgoTheme.darkBg : c,
          fond: allume > 0.5 ? c : SenAlgoTheme.raisedSurface));
    }
    final saut = sin(pi * _part(x, 0.88, 1)) * 0.6;
    _objets.add(Bille(bille + V3(0, 0.36 + saut, 0), 0.36, SenAlgoTheme.neonYellow));
    final ligneSi = iSi < 1 ? null : trace.etapes[iSi - 1].ligne;
    final question = ligneSi == null ? '' : questionDe(_lignes[ligneSi - 1]);
    _etiquettes.add(Etiquette(fourche + const V3(-0.4, 1.7, 0), '$question ?',
        taille: 0.44, couleur: SenAlgoTheme.ink, fond: SenAlgoTheme.raisedSurface));
  }

  // Le circuit

  static final _debutBoucle = RegExp(r'^\s*(POUR|TANT|R[EÉ]P)', caseSensitive: false);
  static final _finBoucle = RegExp(r'^\s*(FIN\s*(POUR|TANT|TQ)|JUSQU)', caseSensitive: false);

  late final String _mot =
      _lignes.firstWhere(_debutBoucle.hasMatch, orElse: () => '').trim().toUpperCase();

  /// -1 avant la boucle, puis le nombre de tours, puis -2 une fois sorti.
  List<double> _calculerTours() {
    final haut = _lignes.indexWhere(_debutBoucle.hasMatch) + 1;
    final bas = _lignes.indexWhere(_finBoucle.hasMatch) + 1;
    final questionEnBas = _mot.startsWith('R');
    final places = <double>[-1];
    var tours = -1;
    for (var k = 1; k <= derniere; k++) {
      final l = trace.etapes[k - 1].ligne ?? 0;
      final e = trace.etapes[k];
      final fini = questionEnBas
          ? l == bas && e.condition == true
          : l == haut && (e.compteur != null ? e.tour == null : e.condition == false);
      if (places.last == -2 || fini) {
        places.add(-2);
      } else if (l == haut || (questionEnBas && l == bas)) {
        tours++;
        places.add(tours.toDouble());
      } else {
        places.add(l > haut && l < bas ? tours + (l - haut) / (bas - haut) : places.last);
      }
    }
    return places;
  }

  void _circuit(int k, int suivante, double t) {
    const milieu = V3(0, 0.02, -1.6), rx = 3.5, rz = 1.75;
    // La porte est à gauche : on y entre par derrière, on en sort par devant.
    V3 sur(double tour) =>
        milieu + V3(-cos(tour * 2 * pi) * rx, 0, sin(tour * 2 * pi) * rz);
    const entree = V3(-4.3, 0.02, -5), sortie = V3(-4.6, 0.02, 1.6);
    V3 lieu(double p) => p == -1 ? entree : (p == -2 ? sortie : sur(p));

    _rubans.addAll([
      Ruban([entree, sur(0)], SenAlgoTheme.border),
      Ruban([sortie, sur(0)], SenAlgoTheme.border),
      Ruban([for (var i = 0; i <= 60; i++) sur(i / 60)], SenAlgoTheme.border),
    ]);
    final a = _tours[k], b = _tours[suivante];
    final x = Curves.easeInOutCubic.transform(t);
    final V3 bille;
    if (a >= 0 && b >= 0) {
      final p = lerpDouble(a, b, x)!;
      final debut = p.floorToDouble();
      bille = sur(p);
      _rubans.add(Ruban([
        for (var i = 0; i <= 40; i++) sur(debut + (p - debut) * i / 40),
      ], SenAlgoTheme.neonGreen.withValues(alpha: 0.7), largeur: 0.26));
    } else if (b == -2 && a != -2) {
      // Finir le tour avant de sortir, ou sortir sans être entré.
      final V3 porte = sur(0);
      final debut = a < 0 ? V3.entre(entree, porte, min(1, x * 2)) : sur(lerpDouble(a, a.ceilToDouble(), min(1, x * 2))!);
      bille = x < 0.5 ? debut : V3.entre(porte, sortie, x * 2 - 1);
    } else {
      bille = V3.entre(lieu(a), lieu(b), x);
    }

    // Une porte par laquelle on repasse à chaque tour.
    final porte = sur(0);
    for (final dx in [-0.75, 0.75]) {
      _objets.add(Bloc(porte + V3(dx, 0, 0), const V3(0.22, 1.5, 0.22), SenAlgoTheme.neonPink));
    }
    _objets.add(Bloc(porte + const V3(0, 1.5, 0), const V3(1.8, 0.26, 0.26), SenAlgoTheme.neonPink));
    _objets.add(Bille(bille + const V3(0, 0.36, 0), 0.36, SenAlgoTheme.neonYellow));

    final total = _tours.where((p) => p >= 0 && p == p.floorToDouble()).toSet().length;
    // Seul POUR connaît le nombre de tours à l'avance.
    final connu = _mot.startsWith('POUR');
    final p = t > 0.5 ? b : a;
    final texte = p == -1
        ? 'Pas encore commencé'
        : (p == -2
            ? (total == 0 ? 'Aucun tour' : 'Boucle terminée')
            : 'Tour ${p.floor() + 1}${connu ? ' sur $total' : ''}');
    _etiquettes.add(Etiquette(milieu + const V3(0, 3.1, -2), texte,
        taille: 0.5, couleur: SenAlgoTheme.ink, fond: SenAlgoTheme.raisedSurface));
    // Un jeton par tour fait.
    final faits = p == -2 ? total : (p < 0 ? 0 : p.floor());
    for (var i = 0; i < (connu ? total : faits); i++) {
      final neuf = i == faits - 1 && t > 0.5 && b != a ? sin(pi * _part(t, 0.5, 1)) * 0.5 : 0.0;
      _objets.add(Bloc(
        milieu + V3((i - (total - 1) / 2) * 0.62, neuf, 0),
        const V3(0.42, 0.24, 0.42),
        i < faits ? SenAlgoTheme.neonGreen : SenAlgoTheme.border,
      ));
    }
  }

  // La pile d'appels

  static const _etage = 0.78;
  static V3 _placePlaque(int etage) => V3(2.6, etage * _etage, -0.8);

  /// Ce que l'on lit sur une plaque : le nom et les paramètres du moment.
  String _surPlaque(Appel appel, Etape etape, bool dessus) {
    final params = [
      for (final p in appel.parametres.entries)
        '${p.key} = ${afficherValeur(dessus ? etape.variables[p.key] ?? p.value : p.value)}',
    ].join(', ');
    return '${appel.nom} : $params';
  }

  Bloc _plaque(V3 base, String texte, int etage, {double opacite = 1}) => Bloc(
      base, const V3(4.6, 0.62, 1.9),
      etage == 0 ? SenAlgoTheme.border : _couleurs[(etage + 1) % 4],
      texte: texte, opacite: opacite, encre: etage == 0 ? SenAlgoTheme.ink : SenAlgoTheme.darkBg);

  /// Où se pose la réponse d'un appel terminé : la plaque qui attendait, ou
  /// au-dessus de la boîte qui va la recevoir.
  V3 _arriveeReponse(Etape etape) {
    if (etape.pile.isNotEmpty) return _placePlaque(etape.pile.length) + const V3(-1.6, _etage, 0.4);
    final n = etape.ligne;
    final cible = n == null ? null : RegExp(r'^\s*(\w+)\s*<-').firstMatch(_lignes[n - 1])?.group(1);
    return (cible != null && _noms.contains(cible) ? _placeBoite(cible) : const V3(-1, 0, 1)) + const V3(0, 3, 0);
  }

  void _pile(int k, int suivante, double t) {
    final avant = trace.etapes[k], apres = trace.etapes[suivante];
    _objets.add(_plaque(_placePlaque(0), 'Programme principal', 0));
    for (final (i, appel) in avant.pile.indexed) {
      final dessus = i == avant.pile.length - 1;
      final etape = dessus && t > 0.7 && apres.entree == null && apres.sortie == null ? apres : avant;
      final part = t > 0 && apres.sortie != null && dessus ? Curves.easeIn.transform(_part(t, 0.5, 0.9)) : 0.0;
      _objets.add(_plaque(_placePlaque(i + 1) + V3(part * 3, 0, 0), _surPlaque(appel, etape, dessus), i + 1,
          opacite: 1 - part));
    }
    if (t > 0 && apres.entree != null) {
      final etage = apres.pile.length;
      final tombe = Curves.bounceOut.transform(_part(t, 0.1, 0.85));
      _objets.add(_plaque(_placePlaque(etage) + V3(0, 3.4 * (1 - tombe), 0),
          _surPlaque(apres.entree!, apres, true), etage, opacite: _part(t, 0.02, 0.2)));
    }
    if (t > 0 && apres.sortie != null && apres.retour != null) {
      final x = Curves.easeInOutCubic.transform(_part(t, 0.3, 0.95));
      final nait = Curves.easeOutBack.transform(_part(t, 0.05, 0.25));
      final depart = _placePlaque(apres.pile.length + 2) + const V3(0, 0.1, 0);
      _objets.add(_cube(V3.entre(depart, _arriveeReponse(apres), x) + V3(0, sin(pi * x) * 0.8, 0),
          afficherValeur(apres.retour), SenAlgoTheme.neonGreen, taille: max(0.02, 0.95 * nait)));
    }
    // La réponse reçue attend d'être utilisée.
    if (avant.retour != null) {
      final reste = 1 - _part(t, 0, 0.18);
      if (reste > 0) {
        _objets.add(_cube(_arriveeReponse(avant), afficherValeur(avant.retour), SenAlgoTheme.neonGreen,
            taille: 0.95, opacite: reste));
      }
    }
  }
}
