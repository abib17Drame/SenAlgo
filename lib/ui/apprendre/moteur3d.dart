import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../theme.dart';

/// Un point de l'espace : x vers la droite, y vers le haut, z vers nous.
class V3 {
  final double x, y, z;
  const V3(this.x, this.y, this.z);
  V3 operator +(V3 o) => V3(x + o.x, y + o.y, z + o.z);
  V3 operator -(V3 o) => V3(x - o.x, y - o.y, z - o.z);
  static V3 entre(V3 a, V3 b, double t) =>
      V3(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, a.z + (b.z - a.z) * t);
}

class Camera extends ChangeNotifier {
  static const _lacet = -0.32, _tangage = 0.42;
  double lacet = _lacet, tangage = _tangage, zoom = 1;

  void tourner(Offset d) {
    lacet = (lacet - d.dx * 0.008).clamp(-1.3, 1.3);
    tangage = (tangage + d.dy * 0.006).clamp(0.08, 1.25);
    notifyListeners();
  }

  void zoomer(double facteur) {
    zoom = (zoom * facteur).clamp(0.6, 2.2);
    notifyListeners();
  }

  void replacer() {
    lacet = _lacet;
    tangage = _tangage;
    zoom = 1;
    notifyListeners();
  }
}

/// Passe de l'espace à l'écran, avec la perspective.
class Projecteur {
  static const _distance = 17.0;
  final Size taille;
  final V3 cible;
  final double _echelle, _cosL, _sinL, _cosT, _sinT;

  Projecteur(this.taille, Camera c, this.cible, double largeur, double hauteur)
      : _echelle = min(taille.width / largeur, taille.height / hauteur) * c.zoom,
        _cosL = cos(c.lacet),
        _sinL = sin(c.lacet),
        _cosT = cos(c.tangage),
        _sinT = sin(c.tangage);

  V3 _tourne(V3 p) {
    final q = p - cible;
    final x = q.x * _cosL - q.z * _sinL;
    final z = q.x * _sinL + q.z * _cosL;
    return V3(x, q.y * _cosT - z * _sinT, q.y * _sinT + z * _cosT);
  }

  /// Plus grand quand le point est loin.
  double profondeur(V3 p) => _distance - _tourne(p).z;

  /// Nombre de pixels pour une unité, à cet endroit.
  double echelle(V3 p) => _echelle * _distance / max(1, profondeur(p));

  Offset ecran(V3 p) {
    final r = _tourne(p);
    final e = _echelle * _distance / max(1, _distance - r.z);
    return Offset(taille.width / 2 + r.x * e, taille.height / 2 - r.y * e);
  }
}

Color _nuance(Color c, double f) => f >= 1
    ? Color.lerp(c, Colors.white, (f - 1).clamp(0, 1))!.withValues(alpha: c.a)
    : Color.lerp(Colors.black, c, f.clamp(0, 1))!.withValues(alpha: c.a);

abstract class Objet {
  V3 get centre;
  void ombre(Canvas canvas, Projecteur p) {}
  void dessiner(Canvas canvas, Projecteur p);
}

/// Écrit un texte toujours tourné vers l'élève.
class Etiquette extends Objet {
  @override
  final V3 centre;
  final String texte;
  final double taille;
  final Color couleur;
  final Color? fond;
  final double opacite;
  Etiquette(this.centre, this.texte,
      {this.taille = 0.42, required this.couleur, this.fond, this.opacite = 1});

  @override
  void dessiner(Canvas canvas, Projecteur p) =>
      ecrire(canvas, p.ecran(centre), texte, max(11, taille * p.echelle(centre)), couleur, fond, opacite, p.taille.width);

  /// Avec [largeur], le texte est ramené dans le cadre au lieu d'être coupé.
  static void ecrire(Canvas canvas, Offset ou, String texte, double taille, Color couleur,
      [Color? fond, double opacite = 1, double? largeur]) {
    if (opacite <= 0.01) return;
    final t = TextPainter(
      text: TextSpan(
        text: texte,
        style: TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w700,
          fontSize: taille,
          color: couleur.withValues(alpha: opacite),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    var coin = ou - Offset(t.width / 2, t.height / 2);
    final marge = taille * 0.35 + 4;
    if (largeur != null && t.width + 2 * marge < largeur) {
      coin = Offset(coin.dx.clamp(marge, largeur - marge - t.width), coin.dy);
    }
    if (fond != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          (coin & t.size).inflate(taille * 0.35),
          Radius.circular(taille * 0.6),
        ),
        Paint()..color = fond.withValues(alpha: fond.a * opacite),
      );
    }
    t.paint(canvas, coin);
    t.dispose();
  }
}

/// Un pavé, posé sur [base].
class Bloc extends Objet {
  final V3 base, taille;
  final Color couleur;
  final double opacite;
  final String? texte;
  final Color encre;

  /// Une boîte ouverte sur le dessus, dont on voit l'intérieur.
  final bool ouvert;
  final Objet? contenu;

  Bloc(this.base, this.taille, this.couleur,
      {this.opacite = 1, this.texte, Color? encre, this.ouvert = false, this.contenu})
      : encre = encre ?? SenAlgoTheme.darkBg;

  @override
  V3 get centre => base + V3(0, taille.y / 2, 0);

  static const _faces = [
    ([4, 5, 6, 7], 0.92), // devant
    ([1, 0, 3, 2], 0.7), // derrière
    ([5, 1, 2, 6], 0.76), // droite
    ([0, 4, 7, 3], 0.84), // gauche
    ([7, 6, 2, 3], 1.14), // dessus
    ([0, 1, 5, 4], 0.5), // dessous
  ];

  @override
  void ombre(Canvas canvas, Projecteur p) {
    if (base.y < -0.02 || opacite < 0.05) return;
    final flou = (1 - base.y / 6).clamp(0.0, 1.0);
    final l = taille.x / 2 + base.y * 0.05, z = taille.z / 2 + base.y * 0.05;
    final ombre = Path()
      ..addPolygon([
        for (final (sx, sz) in const [(-1, -1), (1, -1), (1, 1), (-1, 1)])
          p.ecran(V3(base.x + sx * l + 0.12, 0, base.z + sz * z + 0.1)),
      ], true);
    canvas.drawPath(ombre, Paint()
      ..color = Colors.black.withValues(alpha: 0.32 * flou * opacite)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3 + base.y * 3));
  }

  @override
  void dessiner(Canvas canvas, Projecteur p) {
    if (opacite <= 0.01) return;
    final dx = taille.x / 2, dz = taille.z / 2;
    final coins = [
      V3(-dx, 0, -dz), V3(dx, 0, -dz), V3(dx, taille.y, -dz), V3(-dx, taille.y, -dz),
      V3(-dx, 0, dz), V3(dx, 0, dz), V3(dx, taille.y, dz), V3(-dx, taille.y, dz),
    ].map((c) => p.ecran(base + c)).toList();

    void face(int i, double alpha) {
      final (points, lumiere) = _faces[i];
      final q = [for (final n in points) coins[n]];
      final haut = _nuance(couleur, lumiere * 1.08).withValues(alpha: alpha);
      final bas = _nuance(couleur, lumiere * 0.86).withValues(alpha: alpha);
      final forme = Path()..addPolygon(q, true);
      final cadre = forme.getBounds();
      canvas.drawPath(forme, Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [haut, bas],
        ).createShader(cadre.isEmpty ? const Rect.fromLTWH(0, 0, 1, 1) : cadre));
      canvas.drawPath(forme, Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = ouvert ? 2 : 1.2
        ..color = _nuance(couleur, 1.35).withValues(alpha: ouvert ? opacite * 0.9 : alpha * 0.55));
    }

    bool visible(int i) {
      final q = [for (final n in _faces[i].$1) coins[n]];
      final u = q[1] - q[0], v = q[2] - q[0];
      return u.dx * v.dy - u.dy * v.dx < 0;
    }

    if (ouvert) {
      // Le fond d'abord, puis le contenu, puis les parois de devant.
      for (var i = 0; i < 6; i++) {
        if (i != 4 && !visible(i)) face(i, opacite * 0.28);
      }
      contenu?.dessiner(canvas, p);
      for (var i = 0; i < 6; i++) {
        if (i != 4 && visible(i)) face(i, opacite * 0.16);
      }
    } else {
      for (var i = 0; i < 6; i++) {
        if (visible(i)) face(i, opacite);
      }
    }
    if (texte != null) {
      final ou = centre + V3(0, 0, dz);
      final place = taille.x * 0.95 * p.echelle(ou);
      final corps = min(taille.y * 0.62 * p.echelle(ou), place / (0.62 * max(1, texte!.length)));
      Etiquette.ecrire(canvas, p.ecran(ou), texte!, max(9, corps), encre, null, opacite);
    }
  }
}

class Bille extends Objet {
  @override
  final V3 centre;
  final double rayon;
  final Color couleur;
  Bille(this.centre, this.rayon, this.couleur);

  @override
  void ombre(Canvas canvas, Projecteur p) {
    final sol = p.ecran(V3(centre.x + 0.1, 0, centre.z + 0.08));
    final r = rayon * p.echelle(centre);
    canvas.drawOval(Rect.fromCenter(center: sol, width: r * 2.1, height: r * 1.1), Paint()
      ..color = Colors.black.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
  }

  @override
  void dessiner(Canvas canvas, Projecteur p) {
    final o = p.ecran(centre);
    final r = rayon * p.echelle(centre);
    canvas.drawCircle(o, r * 1.7, Paint()
      ..color = couleur.withValues(alpha: 0.18)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.6));
    canvas.drawCircle(o, r, Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.4, -0.5),
        colors: [Colors.white, couleur, _nuance(couleur, 0.55)],
        stops: const [0, 0.35, 1],
      ).createShader(Rect.fromCircle(center: o, radius: r)));
  }
}

/// Un chemin posé sur le sol.
class Ruban {
  final List<V3> points;
  final Color couleur;
  final double largeur;
  const Ruban(this.points, this.couleur, {this.largeur = 0.5});

  void dessiner(Canvas canvas, Projecteur p) {
    if (points.length < 2) return;
    final trace = Path()..addPolygon([for (final q in points) p.ecran(q)], false);
    canvas.drawPath(trace, Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = largeur * p.echelle(points[points.length ~/ 2])
      ..color = couleur);
  }
}

class Scene3D {
  final List<Ruban> rubans;
  final List<Objet> objets;

  /// Toujours dessinées par-dessus, pour rester lisibles.
  final List<Etiquette> etiquettes;
  final double largeur, hauteur;
  final V3 cible;
  const Scene3D({
    this.rubans = const [],
    required this.objets,
    this.etiquettes = const [],
    this.largeur = 10,
    this.hauteur = 6.5,
    this.cible = const V3(0, 1.1, 0),
  });
}

/// Affiche une scène que l'on tourne au doigt et que l'on zoome.
class Vue3D extends StatefulWidget {
  final Scene3D Function() scene;
  final Listenable animation;

  /// Décrit la scène à qui ne la voit pas.
  final String description;
  const Vue3D({super.key, required this.scene, required this.animation, required this.description});

  @override
  State<Vue3D> createState() => _Vue3DState();
}

class _Vue3DState extends State<Vue3D> {
  final _camera = Camera();
  double _zoomPrecedent = 1;

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: widget.description,
        image: true,
        child: Listener(
          onPointerSignal: (e) {
            if (e is PointerScrollEvent) _camera.zoomer(e.scrollDelta.dy > 0 ? 0.92 : 1.08);
          },
          child: GestureDetector(
            onDoubleTap: _camera.replacer,
            onScaleStart: (_) => _zoomPrecedent = 1,
            onScaleUpdate: (d) {
              if (d.pointerCount > 1) {
                _camera.zoomer(d.scale / _zoomPrecedent);
                _zoomPrecedent = d.scale;
              } else {
                _camera.tourner(d.focalPointDelta);
              }
            },
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _Peintre(widget.scene, _camera, Listenable.merge([widget.animation, _camera])),
                size: Size.infinite,
              ),
            ),
          ),
        ),
      );
}

class _Peintre extends CustomPainter {
  final Scene3D Function() scene;
  final Camera camera;
  _Peintre(this.scene, this.camera, Listenable repaint) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.2), radius: 1.1,
        colors: [SenAlgoTheme.lumiere, SenAlgoTheme.clair ? SenAlgoTheme.raisedSurface : SenAlgoTheme.darkBg],
      ).createShader(Offset.zero & size));

    final s = scene();
    final p = Projecteur(size, camera, s.cible, s.largeur, s.hauteur);
    _sol(canvas, p);
    for (final r in s.rubans) {
      r.dessiner(canvas, p);
    }
    for (final o in s.objets) {
      o.ombre(canvas, p);
    }
    // Du plus loin au plus proche.
    final ordre = [...s.objets]
      ..sort((a, b) => p.profondeur(b.centre).compareTo(p.profondeur(a.centre)));
    for (final o in ordre) {
      o.dessiner(canvas, p);
    }
    for (final e in s.etiquettes) {
      e.dessiner(canvas, p);
    }
  }

  void _sol(Canvas canvas, Projecteur p) {
    for (var i = -7; i <= 7; i++) {
      final trait = Paint()
        ..strokeWidth = 1
        ..color = SenAlgoTheme.neonCyan.withValues(alpha: (SenAlgoTheme.clair ? 0.2 : 0.10) * (1 - i.abs() / 8));
      canvas.drawLine(p.ecran(V3(i.toDouble(), 0, -7)), p.ecran(V3(i.toDouble(), 0, 7)), trait);
      canvas.drawLine(p.ecran(V3(-7, 0, i.toDouble())), p.ecran(V3(7, 0, i.toDouble())), trait);
    }
  }

  @override
  bool shouldRepaint(_Peintre ancien) => true;
}
