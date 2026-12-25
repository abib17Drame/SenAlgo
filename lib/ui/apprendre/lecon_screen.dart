import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_code_editor/flutter_code_editor.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/progres_provider.dart';
import '../editor/code_history.dart';
import '../editor/editeur_pret.dart';
import '../editor/wrapping_code_field.dart';
import '../editor_highlight.dart';
import '../theme.dart';
import '../widgets/bascule_theme.dart';
import 'catalogue.dart';
import 'confettis.dart';
import 'lecons.dart';
import 'moteur3d.dart';
import 'scene_lecon.dart';

enum _Partie {
  idee('L’idée'),
  regarder('Je regarde'),
  deviner('Je devine'),
  essayer('J’essaie');

  final String titre;
  const _Partie(this.titre);
}

/// Durée d'une étape, puis temps laissé pour lire la phrase.
enum _Vitesse {
  lent('Lent', 3200, 1600),
  normal('Normal', 1700, 900),
  rapide('Rapide', 850, 350);

  final String titre;
  final int etape, lecture;
  const _Vitesse(this.titre, this.etape, this.lecture);
}

/// Une leçon : une idée, une animation, des questions, puis des exercices.
class LeconScreen extends ConsumerStatefulWidget {
  final Lecon lecon;
  const LeconScreen({super.key, required this.lecon});

  @override
  ConsumerState<LeconScreen> createState() => _LeconScreenState();
}

class _LeconScreenState extends ConsumerState<LeconScreen> with SingleTickerProviderStateMixin {
  /// Endroit où l'on est dans l'exécution : 2.5 est entre les étapes 2 et 3.
  late final _position = AnimationController.unbounded(vsync: this, value: 0);
  late int _reglage = widget.lecon.reglage.depart;
  late String _source = widget.lecon.programme(_reglage);
  SceneLecon? _scene;
  Timer? _pause;

  _Partie _partie = _Partie.idee;
  bool _lecture = false;
  _Vitesse _vitesse = _Vitesse.normal;
  int _fetes = 0;

  List<Question> _questions = const [];
  int _question = 0, _justes = 0;
  String? _choix;

  int _defi = 0;
  bool _indice = false, _correction = false;
  String? _verdict;
  bool _reussi = false;
  late SenAlgoCodeController _code = creerEditeur(_defiActuel.depart);
  final _focus = FocusNode();

  Lecon get _lecon => widget.lecon;
  Defi get _defiActuel => _lecon.defis[_defi];

  @override
  void initState() {
    super.initState();
    _preparer();
  }

  @override
  void dispose() {
    _pause?.cancel();
    _position.dispose();
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _preparer() async {
    final source = _source;
    final trace = await _lecon.executer(_reglage);
    if (!mounted || source != _source || trace.etapes.isEmpty) return;
    setState(() {
      _scene = SceneLecon(trace, _lecon, source);
      _questions = questionsPour(trace, source);
      _position.value = 0;
    });
  }

  void _arreter() {
    _pause?.cancel();
    _lecture = false;
    _position.stop();
  }

  /// Joue l'animation jusqu'à l'étape [cible].
  Future<void> _jouer(double cible) async {
    _pause?.cancel();
    final distance = (cible - _position.value).abs();
    if (distance == 0) return;
    final rapide = MediaQuery.disableAnimationsOf(context);
    final ms = rapide ? 1 : (distance.clamp(0.2, 1.0) * _vitesse.etape).round();
    final fin = _position.animateTo(cible, duration: Duration(milliseconds: ms), curve: Curves.linear);
    setState(() {});
    // Ne se termine pas si l'élève interrompt l'animation.
    await fin;
    if (!mounted) return;
    setState(() {});
    if (cible >= _scene!.derniere && _partie == _Partie.regarder) {
      _lecture = false;
      ref.read(progresProvider.notifier).reussir(_lecon.id, 'regarder');
    } else if (_lecture) {
      // Le temps de lire la phrase avant la suite.
      _pause = Timer(Duration(milliseconds: _vitesse.lecture), _suivant);
    }
  }

  void _suivant() {
    final s = _scene;
    if (s == null) return;
    final k = _position.value;
    if (k < s.derniere) _jouer((k.floor() + 1).toDouble());
  }

  void _precedent() {
    _arreter();
    final k = _position.value;
    if (k > 0) _jouer((k.ceil() - 1).toDouble());
  }

  void _basculerLecture() {
    if (_lecture) {
      setState(_arreter);
      return;
    }
    if (_position.value >= _scene!.derniere) _position.value = 0;
    _lecture = true;
    _suivant();
  }

  void _aller(_Partie partie) {
    _arreter();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _partie = partie;
      _position.value = 0;
      if (partie == _Partie.deviner) _placerQuestion(0);
    });
  }

  void _placerQuestion(int i) {
    if (i == 0) _justes = 0;
    _question = i;
    _choix = null;
    if (i < _questions.length) _position.value = (_questions[i].etape - 1).toDouble();
  }

  void _repondre(String choix) {
    if (_choix != null) return;
    final q = _questions[_question];
    setState(() {
      _choix = choix;
      if (choix == q.reponse) _justes++;
    });
    _jouer(q.etape.toDouble());
  }

  void _questionSuivante() {
    _arreter();
    setState(() {
      _placerQuestion(_question + 1);
      if (_question == _questions.length && _justes == _questions.length) {
        _fetes++;
        ref.read(progresProvider.notifier).reussir(_lecon.id, 'deviner');
      }
    });
  }

  void _ouvrirDefi(int i) {
    final ancien = _code;
    setState(() {
      _defi = i;
      _indice = false;
      _verdict = null;
      _reussi = false;
      _code = creerEditeur(_defiActuel.depart);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => ancien.dispose());
  }

  Future<void> _verifier() async {
    setState(() => _correction = true);
    final verdict = await corriger(_defiActuel, _code.fullText);
    if (!mounted) return;
    setState(() {
      _correction = false;
      _verdict = verdict;
      _reussi = verdict == null;
      if (_reussi) _fetes++;
    });
    if (_reussi && _defi == _lecon.defis.length - 1) {
      ref.read(progresProvider.notifier).reussir(_lecon.id, 'essayer');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_lecon.titre, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        actions: const [BoutonTheme(), SizedBox(width: 8)],
        bottom: PreferredSize(preferredSize: const Size.fromHeight(56), child: _onglets()),
      ),
      body: SafeArea(
        child: Confettis(
          declencheur: _fetes,
          child: _scene == null
              ? const Center(child: CircularProgressIndicator())
              : LayoutBuilder(builder: (context, c) => _corps(c.maxWidth >= 860, c)),
        ),
      ),
    );
  }

  Widget _onglets() => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Row(children: [
          for (final p in _Partie.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(p.titre),
                selected: p == _partie,
                showCheckmark: false,
                labelPadding: const EdgeInsets.symmetric(horizontal: 3),
                onSelected: (_) => _aller(p),
                selectedColor: SenAlgoTheme.neonGreen,
                backgroundColor: SenAlgoTheme.raisedSurface,
                side: BorderSide.none,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                labelStyle: TextStyle(
                  fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600,
                  color: p == _partie ? SenAlgoTheme.darkBg : SenAlgoTheme.ink,
                ),
              ),
            ),
        ]),
      );

  Widget _corps(bool large, BoxConstraints c) {
    if (_partie == _Partie.essayer) return _essai(large, c.maxHeight);
    final panneau = SingleChildScrollView(
      key: ValueKey(_partie),
      padding: const EdgeInsets.all(20),
      child: switch (_partie) {
        _Partie.idee => _idee(),
        _Partie.regarder => _regarder(),
        _ => _deviner(),
      },
    );
    final anime = AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      layoutBuilder: (actuel, anciens) =>
          Stack(alignment: Alignment.topCenter, children: [...anciens, ?actuel]),
      child: panneau,
    );
    final vue = Padding(
      padding: EdgeInsets.fromLTRB(12, 0, large ? 0 : 12, large ? 12 : 0),
      child: ClipRRect(borderRadius: BorderRadius.circular(20), child: _vue()),
    );
    return large
        ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(flex: 3, child: vue),
            Expanded(flex: 2, child: anime),
          ])
        : Column(children: [
            SizedBox(height: (c.maxHeight * 0.4).clamp(170, 380), child: vue),
            Expanded(child: anime),
          ]);
  }

  Widget _vue() => Stack(fit: StackFit.expand, children: [
        Vue3D(
          scene: () => _scene!.a(_position.value),
          animation: _position,
          description: 'Animation de la leçon. ${_phrase()}',
        ),
        Positioned(
          left: 14, bottom: 12, right: 14,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _position,
              builder: (_, _) {
                final k = _position.value.floor().clamp(0, _scene!.derniere);
                final ecran = _scene!.trace.etapes[k].console.trim();
                if (ecran.isEmpty) return const SizedBox.shrink();
                final lignes = ecran.split('\n');
                final fin = lignes.skip(lignes.length > 6 ? lignes.length - 6 : 0).join('\n');
                return Text(lignes.length > 1 ? 'Écran :\n$fin' : 'Écran : $ecran', style: SenAlgoTheme.code(fontSize: 14, color: SenAlgoTheme.neonGreen));
              },
            ),
          ),
        ),
      ]);

  /// Ce que raconte l'étape en cours ou qui vient de se jouer.
  String _phrase() {
    final k = _position.value.ceil();
    if (k == 0) return 'Tout est prêt. Les boîtes marquées « ? » n’ont encore rien reçu.';
    final e = _scene!.trace.etapes;
    return raconter(e[k - 1], e[k], _source);
  }

  Widget _idee() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final (i, phrase) in _lecon.idee.indexed)
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: Duration(milliseconds: 500 + i * 350),
            curve: Interval(i * 0.25, 1, curve: Curves.easeOutCubic),
            builder: (_, t, enfant) => Opacity(
              opacity: t,
              child: Transform.translate(offset: Offset(24 * (1 - t), 0), child: enfant),
            ),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(phrase, style: const TextStyle(fontSize: 18, height: 1.5, fontWeight: FontWeight.w600)),
            ),
          ),
        _encart(Icons.lightbulb_outline_rounded, _lecon.attention, SenAlgoTheme.neonYellow),
        const SizedBox(height: 20),
        _bouton('Regarder l’animation', Icons.play_arrow_rounded, () {
          _aller(_Partie.regarder);
          _basculerLecture();
        }),
      ]);

  Widget _regarder() {
    final fini = _position.value >= _scene!.derniere;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _narration(),
      const SizedBox(height: 8),
      FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
          tooltip: 'Étape précédente',
          onPressed: _precedent,
          icon: const Icon(Icons.skip_previous_rounded, size: 28),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          tooltip: _lecture ? 'Pause' : 'Lecture',
          onPressed: _basculerLecture,
          style: IconButton.styleFrom(
            backgroundColor: SenAlgoTheme.neonGreen, foregroundColor: SenAlgoTheme.darkBg,
            minimumSize: const Size(60, 60),
          ),
          icon: Icon(_lecture ? Icons.pause_rounded : (fini ? Icons.replay_rounded : Icons.play_arrow_rounded), size: 30),
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: 'Étape suivante',
          onPressed: () {
            _arreter();
            _suivant();
          },
          icon: const Icon(Icons.skip_next_rounded, size: 28),
        ),
        const SizedBox(width: 8),
        TextButton(
          onPressed: () => setState(
              () => _vitesse = _Vitesse.values[(_vitesse.index + 1) % _Vitesse.values.length]),
          child: Text(_vitesse.titre, semanticsLabel: 'Vitesse : ${_vitesse.titre}'),
        ),
      ])),
      const SizedBox(height: 12),
      if (fini) ...[
        _bouton('Je devine maintenant', Icons.arrow_forward_rounded, () => _aller(_Partie.deviner)),
        const SizedBox(height: 14),
      ],
      _programme(),
      const SizedBox(height: 16),
      Text('${_lecon.reglage.libelle} : $_reglage', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
      Slider(
        value: _reglage.toDouble(),
        min: _lecon.reglage.min.toDouble(),
        max: _lecon.reglage.max.toDouble(),
        divisions: _lecon.reglage.max - _lecon.reglage.min,
        label: '$_reglage',
        onChanged: (v) {
          if (v.round() == _reglage) return;
          _arreter();
          setState(() {
            _reglage = v.round();
            _source = _lecon.programme(_reglage);
          });
          _preparer();
        },
      ),
    ]);
  }

  Widget _deviner() {
    if (_question >= _questions.length) {
      final tout = _justes == _questions.length;
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$_justes sur ${_questions.length}', style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text(tout ? 'Parfait, tu as tout vu venir.' : 'Regarde encore l’animation, puis réessaie.',
            style: const TextStyle(fontSize: 16, height: 1.5)),
        const SizedBox(height: 20),
        Wrap(spacing: 10, runSpacing: 10, children: [
          _bouton('Passer aux exercices', Icons.edit_rounded, () => _aller(_Partie.essayer)),
          OutlinedButton(onPressed: () => _aller(_Partie.deviner), child: const Text('Recommencer')),
        ]),
      ]);
    }
    final q = _questions[_question];
    final repondu = _choix != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Question ${_question + 1} sur ${_questions.length}',
          style: TextStyle(color: SenAlgoTheme.muted, fontSize: 13)),
      const SizedBox(height: 8),
      Text(q.texte, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.4)),
      const SizedBox(height: 14),
      Row(children: [
        for (final c in q.choix)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: OutlinedButton(
                onPressed: repondu ? null : () => _repondre(c),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 56),
                  disabledForegroundColor: c == q.reponse ? SenAlgoTheme.darkBg : SenAlgoTheme.muted,
                  disabledBackgroundColor: !repondu
                      ? null
                      : (c == q.reponse
                          ? SenAlgoTheme.neonGreen
                          : (c == _choix ? SenAlgoTheme.error.withValues(alpha: 0.25) : null)),
                  textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.w700),
                ),
                child: Text(c),
              ),
            ),
          ),
      ]),
      if (repondu) ...[
        const SizedBox(height: 16),
        _encart(
          _choix == q.reponse ? Icons.check_circle_outline_rounded : Icons.info_outline_rounded,
          '${_choix == q.reponse ? 'Oui !' : 'Pas tout à fait.'} '
          '${raconter(_scene!.trace.etapes[q.etape - 1], _scene!.trace.etapes[q.etape], _source)}',
          _choix == q.reponse ? SenAlgoTheme.neonGreen : SenAlgoTheme.neonYellow,
        ),
        const SizedBox(height: 14),
        _bouton('Continuer', Icons.arrow_forward_rounded, _questionSuivante),
      ],
      const SizedBox(height: 16),
      _programme(ligne: _scene!.trace.etapes[q.etape - 1].ligne),
    ]);
  }

  Widget _essai(bool large, double hauteur) {
    final suivant = _defi + 1 < _lecon.defis.length;
    final prochaine = kLecons.elementAtOrNull(kLecons.indexOf(_lecon) + 1);
    final consigne = Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Text('Exercice ${_defi + 1} sur ${_lecon.defis.length}',
          style: TextStyle(color: SenAlgoTheme.muted, fontSize: 13)),
      const SizedBox(height: 8),
      Text(_defiActuel.consigne, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.45)),
      if (_indice) ...[
        const SizedBox(height: 12),
        _encart(Icons.lightbulb_outline_rounded, _defiActuel.indice, SenAlgoTheme.neonYellow),
      ],
      if (_reussi) ...[
        const SizedBox(height: 12),
        _encart(Icons.check_circle_outline_rounded,
            suivant ? 'Bravo, ça marche !' : 'Bravo, leçon terminée !', SenAlgoTheme.neonGreen),
      ] else if (_verdict != null) ...[
        const SizedBox(height: 12),
        _encart(Icons.info_outline_rounded, _verdict!, SenAlgoTheme.error),
      ],
      const SizedBox(height: 14),
      Wrap(spacing: 10, runSpacing: 10, children: [
        if (_reussi)
          suivant
              ? _bouton('Exercice suivant', Icons.arrow_forward_rounded, () => _ouvrirDefi(_defi + 1))
              : prochaine != null
                  ? _bouton('Leçon suivante', Icons.arrow_forward_rounded,
                      () => Navigator.of(context).pop<Object>(prochaine))
                  : _bouton('Retour aux leçons', Icons.check_rounded, () => Navigator.of(context).pop())
        else
          _bouton('Vérifier', Icons.check_rounded, _correction ? null : _verifier),
        if (!_indice && !_reussi)
          OutlinedButton(onPressed: () => setState(() => _indice = true), child: const Text('Un indice')),
        TextButton(
          onPressed: () => Navigator.of(context).pop<Object>(_code.fullText),
          child: const Text('Ouvrir dans l’éditeur'),
        ),
      ]),
    ]);
    final editeur = Container(
      margin: const EdgeInsets.all(12),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: SenAlgoTheme.surfaceBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: SenAlgoTheme.border),
      ),
      child: CodeTheme(
        data: CodeThemeData(styles: SenAlgoSyntaxColors.styles),
        child: WrappingCodeField(
          key: ObjectKey(_code),
          controller: _code, focusNode: _focus, expands: true, wrap: true,
          textStyle: SenAlgoTheme.code(fontSize: 15, height: 1.65, color: SenAlgoTheme.ink),
          background: SenAlgoTheme.surfaceBg,
          cursorColor: SenAlgoTheme.neonGreen,
          padding: const EdgeInsets.only(top: 8, right: 16, bottom: 24),
          gutterStyle: GutterStyle(width: 46, margin: 8, textStyle: TextStyle(color: SenAlgoTheme.muted)),
        ),
      ),
    );
    return large
        ? Row(children: [
            Expanded(flex: 2, child: SingleChildScrollView(padding: const EdgeInsets.all(20), child: consigne)),
            Expanded(flex: 3, child: editeur),
          ])
        : Column(children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: hauteur * 0.5),
              child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 0), child: consigne),
            ),
            Expanded(child: editeur),
          ]);
  }

  Widget _narration() => AnimatedBuilder(
        animation: _position,
        builder: (_, _) => ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 78),
          child: Semantics(
            liveRegion: true,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              layoutBuilder: (actuel, anciens) =>
                  Stack(alignment: Alignment.topLeft, children: [...anciens, ?actuel]),
              child: Text(_phrase(),
                  key: ValueKey(_position.value.ceil()),
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, height: 1.5)),
            ),
          ),
        ),
      );

  /// Le programme, avec la ligne concernée mise en valeur.
  Widget _programme({int? ligne}) => AnimatedBuilder(
        animation: _position,
        builder: (_, _) {
          final active = ligne ?? _scene!.ligne(_position.value);
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(color: SenAlgoTheme.surfaceBg, borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final (i, texte) in _source.split('\n').indexed)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                  color: SenAlgoTheme.neonGreen.withValues(alpha: i + 1 == active ? 0.18 : 0),
                  child: Text(
                    texte.replaceAll('<-', '←'),
                    style: SenAlgoTheme.code(
                      fontSize: 14, height: 1.45,
                      color: i + 1 == active ? SenAlgoTheme.neonGreen : SenAlgoTheme.ink,
                    ),
                  ),
                ),
            ]),
          );
        },
      );

  Widget _encart(IconData icone, String texte, Color couleur) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: couleur.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icone, color: couleur, size: 22),
          const SizedBox(width: 12),
          Expanded(child: Text(texte, style: const TextStyle(fontSize: 15, height: 1.5))),
        ]),
      );

  Widget _bouton(String texte, IconData icone, VoidCallback? action) => ElevatedButton.icon(
        onPressed: action, icon: Icon(icone, size: 20), label: Text(texte),
      );
}
