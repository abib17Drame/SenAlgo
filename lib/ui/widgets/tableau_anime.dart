import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../core/interpreter/interpreter.dart' show ArrayData;
import '../../core/trace/trace.dart';
import '../apprendre/moteur3d.dart' show Etiquette;
import '../theme.dart';

/// Les variables qui servent d'indice à [tableau] dans [source] : t[i] donne i.
List<String> curseursDe(String source, String tableau) => {
      for (final m in RegExp('(?<![\\wÀ-ÿ])${RegExp.escape(tableau)}\\s*[\\[(]\\s*([A-Za-zÀ-ÿ_][\\wÀ-ÿ]*)\\s*[\\])]')
          .allMatches(source))
        m.group(1)!,
    }.toList();

/// Un tableau dessiné : on y voit les valeurs se copier d'une case à l'autre.
class TableauAnime extends StatefulWidget {
  final String nom;
  final ArrayData tableau;

  /// Ce que le pas-à-pas vient de faire, s'il y en a un.
  final Etape? etape;

  /// Les indices en cours, par nom de variable.
  final Map<String, int> curseurs;
  final Duration duree;

  const TableauAnime({
    super.key,
    required this.nom,
    required this.tableau,
    this.etape,
    this.curseurs = const {},
    this.duree = const Duration(milliseconds: 750),
  });

  @override
  State<TableauAnime> createState() => _TableauAnimeState();
}

class _TableauAnimeState extends State<TableauAnime> with SingleTickerProviderStateMixin {
  late final _temps = AnimationController(vsync: this, duration: widget.duree, value: 1);

  // Le tableau de l'interpréteur change sur place : on en garde des copies.
  late List<dynamic> _avant = List.of(widget.tableau.values);
  late List<dynamic> _apres = _avant;
  late Map<String, int> _curseursAvant = widget.curseurs;
  Etape? _montree;

  @override
  void initState() {
    super.initState();
    _montree = widget.etape;
  }

  bool _different(List<dynamic> a, List<dynamic> b) {
    if (a.length != b.length) return true;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return true;
    }
    return false;
  }

  @override
  void didUpdateWidget(TableauAnime ancien) {
    super.didUpdateWidget(ancien);
    _temps.duration = widget.duree;
    final valeurs = widget.tableau.values;
    final etape = widget.etape;
    final nouvelle = etape != null && !identical(etape, _montree);
    final change = _different(valeurs, _apres);
    if (!nouvelle && !change) return;
    _montree = etape;
    _avant = _apres;
    _curseursAvant = ancien.curseurs;
    _apres = List.of(valeurs);
    if (_avant.length != _apres.length) _avant = _apres;
    MediaQuery.disableAnimationsOf(context) ? _temps.value = 1 : _temps.forward(from: 0);
  }

  @override
  void dispose() {
    _temps.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = _apres.length;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: BoxDecoration(color: SenAlgoTheme.raisedSurface, borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${widget.nom}  ·  $n case${n > 1 ? 's' : ''}',
            style: TextStyle(color: SenAlgoTheme.neonCyan, fontSize: 14)),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Semantics(
            label: 'Tableau ${widget.nom} : ${_apres.map(afficherValeur).join(', ')}',
            child: CustomPaint(
              size: Size(n * _Peintre.pas, _Peintre.hauteur(widget.curseurs.isNotEmpty)),
              painter: _Peintre(
                nom: widget.nom, debut: widget.tableau.lower, avant: _avant, apres: _apres,
                etape: _montree, curseursAvant: _curseursAvant, curseurs: widget.curseurs, temps: _temps,
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class _Peintre extends CustomPainter {
  static const pas = 48.0, _large = 42.0;
  static const _vol = 30.0, _barre = 40.0, _case = 32.0;
  static double hauteur(bool curseurs) => _vol + _barre + _case + 18 + (curseurs ? 22 : 0);

  final String nom;
  final int debut;
  final List<dynamic> avant, apres;
  final Etape? etape;
  final Map<String, int> curseursAvant, curseurs;
  final Animation<double> temps;
  _Peintre({
    required this.nom, required this.debut, required this.avant, required this.apres,
    required this.etape, required this.curseursAvant, required this.curseurs, required this.temps,
  }) : super(repaint: temps);

  static double _part(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

  static String _court(dynamic v) {
    final s = afficherValeur(v);
    return s.length > 6 ? '${s.substring(0, 5)}…' : s;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = temps.value;
    final maximum = [
      1.0,
      for (final v in [...avant, ...apres]) if (v is num && v.isFinite) v.abs().toDouble(),
    ].reduce(max);
    double haut(dynamic v) => v is num && v.isFinite ? 3 + (_barre - 3) * v.abs() / maximum : 0;
    Offset centre(int i) => Offset(i * pas + _large / 2, _vol + _barre + _case / 2);

    // Les étapes passées restent affichées, sans leurs couleurs.
    final eclat = sin(pi * t.clamp(0, 1));
    for (var i = 0; i < apres.length; i++) {
      final lieu = Lieu(nom, i + debut);
      final ecrite = t < 1 && ((etape?.ecrits.contains(lieu) ?? false) || avant[i] != apres[i]);
      final lue = t < 1 && (etape?.lus.contains(lieu) ?? false);
      final pose = Curves.easeOutBack.transform(_part(t, 0.55, 1));
      final h = ecrite ? lerpDouble(haut(avant[i]), haut(apres[i]), pose)! : haut(apres[i]);
      final couleur = ecrite
          ? Color.lerp(SenAlgoTheme.neonCyan, SenAlgoTheme.neonGreen, eclat)!
          : lue
              ? Color.lerp(SenAlgoTheme.neonCyan, SenAlgoTheme.neonYellow, eclat)!
              : SenAlgoTheme.neonCyan;
      final x = i * pas;
      if (h > 0) {
        canvas.drawRRect(
          RRect.fromRectAndCorners(Rect.fromLTWH(x + 6, _vol + _barre - h, _large - 12, h),
              topLeft: const Radius.circular(4), topRight: const Radius.circular(4)),
          Paint()..color = couleur.withValues(alpha: 0.55),
        );
      }
      final cadre = RRect.fromRectAndRadius(
          Rect.fromLTWH(x, _vol + _barre, _large, _case), const Radius.circular(8));
      canvas.drawRRect(cadre, Paint()..color = SenAlgoTheme.surfaceBg);
      canvas.drawRRect(cadre, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = ecrite || lue ? 1 + 1.5 * eclat : 1
        ..color = ecrite || lue ? couleur : SenAlgoTheme.border);
      Etiquette.ecrire(canvas, centre(i), _court(ecrite && t < 0.6 ? avant[i] : apres[i]), 13, SenAlgoTheme.ink);
      Etiquette.ecrire(canvas, Offset(x + _large / 2, _vol + _barre + _case + 9), '${i + debut}', 11, SenAlgoTheme.muted);
    }

    // Une copie part de la case lue, ou descend d'une autre boîte.
    if (t < 0.62 && etape != null) {
      final x = Curves.easeInOutCubic.transform(_part(t, 0, 0.6));
      for (final v in etape!.vols) {
        final versIci = v.vers.nom == nom && v.vers.indice != null, deIci = v.de.nom == nom && v.de.indice != null;
        if (!versIci && !deIci) continue;
        final depart = deIci ? centre(v.de.indice! - debut) : null;
        final arrivee = versIci ? centre(v.vers.indice! - debut) : null;
        final a = depart ?? Offset(arrivee!.dx, 12);
        final b = arrivee ?? Offset(a.dx, 12);
        final p = Offset.lerp(a, b, x)! - Offset(0, sin(pi * x) * 58);
        Etiquette.ecrire(canvas, Offset(p.dx, max(12, p.dy)), _court(v.valeur), 13, SenAlgoTheme.darkBg,
            SenAlgoTheme.neonGreen);
      }
    }

    // Deux indices sur la même case se partagent la place.
    final parCase = <int, int>{};
    for (final e in curseurs.entries) {
      if (e.value < debut || e.value >= debut + apres.length) continue;
      final rang = parCase.update(e.value, (n) => n + 1, ifAbsent: () => 0);
      final x = Curves.easeInOutCubic.transform(t);
      final de = (curseursAvant[e.key] ?? e.value).clamp(debut, debut + apres.length - 1);
      final i = lerpDouble(de, e.value, x)! - debut;
      Etiquette.ecrire(canvas, Offset(i * pas + _large / 2 + rang * 16, _vol + _barre + _case + 29), e.key, 11,
          SenAlgoTheme.darkBg, SenAlgoTheme.neonYellow);
    }
  }

  @override
  bool shouldRepaint(_Peintre ancien) => true;
}
