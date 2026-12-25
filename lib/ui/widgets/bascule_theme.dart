import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/theme_provider.dart';
import '../theme.dart';

/// Passe du sombre au clair par un cercle qui grandit depuis le bouton.
class BasculeTheme extends ConsumerStatefulWidget {
  final Widget child;
  const BasculeTheme({super.key, required this.child});

  /// Change de mode, depuis le widget de [context].
  static void basculer(BuildContext context) {
    final boite = context.findRenderObject() as RenderBox?;
    final centre = boite == null ? Offset.zero : boite.localToGlobal(boite.size.center(Offset.zero));
    context.findAncestorStateOfType<_BasculeThemeState>()?._basculer(centre);
  }

  @override
  ConsumerState<BasculeTheme> createState() => _BasculeThemeState();
}

class _BasculeThemeState extends ConsumerState<BasculeTheme> with SingleTickerProviderStateMixin {
  final _ecran = GlobalKey();
  late final AnimationController _temps;
  ui.Image? _ancien;
  Offset _centre = Offset.zero;

  @override
  void initState() {
    super.initState();
    _temps = AnimationController(vsync: this, duration: const Duration(milliseconds: 550))
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) setState(_oublier);
      });
  }

  void _oublier() {
    _ancien?.dispose();
    _ancien = null;
  }

  void _basculer(Offset centre) {
    _oublier();
    if (!MediaQuery.disableAnimationsOf(context)) {
      try {
        final limite = _ecran.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        _ancien = limite.toImageSync(pixelRatio: MediaQuery.devicePixelRatioOf(context));
        _centre = centre;
      } catch (_) {
        // Sans photo de l'écran, le changement est immédiat.
      }
    }
    ref.read(themeProvider.notifier).basculer();
    // Les couleurs sont lues directement : chaque widget doit se redessiner.
    void salir(Element e) {
      e.markNeedsBuild();
      e.visitChildren(salir);
    }

    salir(context as Element);
    if (_ancien != null) _temps.forward(from: 0);
  }

  @override
  void dispose() {
    _oublier();
    _temps.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
        textDirection: TextDirection.ltr,
        fit: StackFit.expand,
        children: [
          RepaintBoundary(key: _ecran, child: widget.child),
          if (_ancien != null)
            IgnorePointer(child: CustomPaint(painter: _Cercle(_ancien!, _centre, _temps))),
        ],
      );
}

/// Le soleil ou la lune, pour changer de mode.
class BoutonTheme extends StatelessWidget {
  const BoutonTheme({super.key});

  @override
  Widget build(BuildContext context) {
    final clair = SenAlgoTheme.clair;
    return IconButton(
      tooltip: clair ? 'Mode sombre' : 'Mode clair',
      onPressed: () => BasculeTheme.basculer(context),
      icon: Icon(clair ? Icons.dark_mode_outlined : Icons.light_mode_outlined, size: 21),
    );
  }
}

class _Cercle extends CustomPainter {
  final ui.Image ancien;
  final Offset centre;
  final Animation<double> temps;
  _Cercle(this.ancien, this.centre, this.temps) : super(repaint: temps);

  @override
  void paint(Canvas canvas, Size size) {
    final cadre = Offset.zero & size;
    final loin = [cadre.topLeft, cadre.topRight, cadre.bottomLeft, cadre.bottomRight]
        .map((c) => (c - centre).distance)
        .reduce((a, b) => a > b ? a : b);
    final rayon = loin * Curves.easeInOutCubic.transform(temps.value);
    canvas.clipPath(Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(cadre)
      ..addOval(Rect.fromCircle(center: centre, radius: rayon)));
    paintImage(canvas: canvas, rect: cadre, image: ancien, fit: BoxFit.fill);
    canvas.drawCircle(centre, rayon, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = SenAlgoTheme.neonGreen);
  }

  @override
  bool shouldRepaint(_Cercle a) => a.ancien != ancien;
}
