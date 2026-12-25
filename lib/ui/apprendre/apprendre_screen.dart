import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/progres_provider.dart';
import '../theme.dart';
import '../widgets/bascule_theme.dart';
import 'catalogue.dart';
import 'lecon_screen.dart';
import 'lecons.dart';

/// Les parties d'une leçon qui comptent dans la progression.
const kParties = ['regarder', 'deviner', 'essayer'];

/// La liste des leçons, avec ce qui est déjà réussi.
class ApprendreScreen extends ConsumerWidget {
  const ApprendreScreen({super.key});

  Future<void> _ouvrir(BuildContext context, Lecon lecon) async {
    // Une leçon rend un programme à ouvrir, ou la leçon suivante.
    final suite = await Navigator.of(context).push<Object>(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 420),
      pageBuilder: (_, _, _) => LeconScreen(lecon: lecon),
      transitionsBuilder: (_, a, _, page) {
        final c = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: c,
          child: ScaleTransition(scale: Tween(begin: 0.94, end: 1.0).animate(c), child: page),
        );
      },
    ));
    if (!context.mounted) return;
    if (suite is String) Navigator.of(context).pop(suite);
    if (suite is Lecon) await _ouvrir(context, suite);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progres = ref.watch(progresProvider);
    int faites(Lecon l) => kParties.where((p) => progres.contains('${l.id}/$p')).length;
    final prochaine = kLecons.where((l) => faites(l) < kParties.length).firstOrNull;
    final finies = kLecons.where((l) => faites(l) == kParties.length).length;
    final s = finies > 1 ? 's' : '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Apprendre', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        actions: const [BoutonTheme(), SizedBox(width: 8)],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
            const Text('L’algorithmique, pas à pas',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.6, height: 1.25)),
            const SizedBox(height: 8),
            Text(
                finies == 0
                    ? 'Tu regardes, tu devines, puis tu essaies. Commence où tu veux.'
                    : '$finies leçon$s terminée$s sur ${kLecons.length}.',
                style: TextStyle(color: SenAlgoTheme.muted, fontSize: 15, height: 1.5)),
            for (final (i, lecon) in kLecons.indexed) ...[
              if (i == 0 || kLecons[i - 1].chapitre != lecon.chapitre)
                Padding(
                  padding: const EdgeInsets.only(top: 28, bottom: 12),
                  child: Text(lecon.chapitre, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                ),
              _Entree(
                rang: i,
                child: _Carte(
                  numero: i + 1,
                  lecon: lecon,
                  faites: faites(lecon),
                  conseillee: lecon == prochaine,
                  onTap: () => _ouvrir(context, lecon),
                ),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}

/// Fait monter les premières cartes l'une après l'autre.
class _Entree extends StatelessWidget {
  final int rang;
  final Widget child;
  const _Entree({required this.rang, required this.child});

  @override
  Widget build(BuildContext context) {
    if (rang > 6 || MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 420 + rang * 120),
      curve: Interval(rang * 0.1, 1, curve: Curves.easeOutCubic),
      builder: (_, t, enfant) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 28 * (1 - t)), child: enfant),
      ),
      child: child,
    );
  }
}

class _Carte extends StatelessWidget {
  final int numero, faites;
  final Lecon lecon;
  final bool conseillee;
  final VoidCallback onTap;
  const _Carte({
    required this.numero, required this.faites, required this.lecon,
    required this.conseillee, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final finie = faites == kParties.length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: SenAlgoTheme.surfaceBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: conseillee ? SenAlgoTheme.neonGreen : SenAlgoTheme.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(children: [
              Icon(lecon.icone, size: 30, color: finie ? SenAlgoTheme.neonGreen : SenAlgoTheme.neonCyan),
              const SizedBox(width: 18),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$numero. ${lecon.titre}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(lecon.resume, style: TextStyle(color: SenAlgoTheme.muted, fontSize: 14, height: 1.4)),
                  const SizedBox(height: 12),
                  Semantics(
                    label: '$faites parties réussies sur ${kParties.length}',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: faites / kParties.length),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, _) => LinearProgressIndicator(
                          value: v, minHeight: 5,
                          color: SenAlgoTheme.neonGreen, backgroundColor: SenAlgoTheme.raisedSurface,
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
              const SizedBox(width: 14),
              Icon(finie ? Icons.check_circle_rounded : Icons.arrow_forward_rounded,
                  color: finie || conseillee ? SenAlgoTheme.neonGreen : SenAlgoTheme.muted),
            ]),
          ),
        ),
      ),
    );
  }
}
