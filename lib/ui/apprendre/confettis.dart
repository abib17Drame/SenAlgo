import 'dart:math';

import 'package:flutter/material.dart';

import '../theme.dart';

/// Une pluie de confettis à chaque changement de [declencheur].
class Confettis extends StatefulWidget {
  final int declencheur;
  final Widget child;
  const Confettis({super.key, required this.declencheur, required this.child});

  @override
  State<Confettis> createState() => _ConfettisState();
}

class _ConfettisState extends State<Confettis> with SingleTickerProviderStateMixin {
  late final _temps = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));

  @override
  void didUpdateWidget(Confettis ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.declencheur != widget.declencheur && !MediaQuery.disableAnimationsOf(context)) {
      _temps.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _temps.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        widget.child,
        IgnorePointer(child: CustomPaint(painter: _Pluie(_temps))),
      ]);
}

class _Pluie extends CustomPainter {
  final Animation<double> temps;
  _Pluie(this.temps) : super(repaint: temps);

  static List<Color> get _couleurs => [
        SenAlgoTheme.neonGreen, SenAlgoTheme.neonCyan, SenAlgoTheme.neonPink, SenAlgoTheme.neonYellow,
      ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = temps.value;
    if (t == 0 || t == 1) return;
    final hasard = Random(7), couleurs = _couleurs;
    for (var i = 0; i < 90; i++) {
      final cote = i.isEven ? 0.0 : 1.0;
      final vx = (0.25 + hasard.nextDouble() * 0.75) * (cote == 0 ? 1 : -1) * 0.7;
      final vy = 0.9 + hasard.nextDouble() * 0.9;
      final tour = hasard.nextDouble() * 6;
      final grand = 6 + hasard.nextDouble() * 6;
      final x = (cote + vx * t) * size.width;
      final y = (0.75 - vy * t + 1.7 * t * t) * size.height;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(tour + t * 9);
      canvas.scale(1, cos(tour + t * 16));
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: grand, height: grand * 0.6),
            const Radius.circular(1.5)),
        Paint()..color = couleurs[i % 4].withValues(alpha: (3 * (1 - t)).clamp(0, 1)),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Pluie ancien) => false;
}
