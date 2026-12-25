import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/execution_provider.dart';
import '../theme.dart';
import 'panel_shell.dart';
import 'empty_panel.dart';

/// Console de sortie du programme, avec la zone de saisie qui apparaît
/// lorsqu'un `Lire` attend une valeur.
///
/// Extrait de `main_screen.dart` lors du découpage. Le contrôleur de la zone
/// de saisie appartient désormais à ce panneau : il n'est utilisé que par lui,
/// et l'écran principal n'a plus à le créer ni à le libérer.
class ConsolePanel extends ConsumerStatefulWidget {
  /// Le panneau des variables est-il visible ? Détermine l'icône du bouton
  /// d'affichage, dont l'état appartient à l'écran principal.
  final bool showVariables;

  /// Bascule l'affichage du panneau des variables. `null` sur petit écran,
  /// où les panneaux sont présentés en onglets.
  final VoidCallback? onToggleVariables;

  const ConsolePanel({super.key, required this.showVariables, this.onToggleVariables});

  @override
  ConsumerState<ConsolePanel> createState() => _ConsolePanelState();
}

class _ConsolePanelState extends ConsumerState<ConsolePanel> {
  final TextEditingController _saisieController = TextEditingController();
  final ScrollController _defilement = ScrollController();
  final FocusNode _focusSaisie = FocusNode();
  bool _saisieVide = false;

  @override
  void dispose() {
    _saisieController.dispose();
    _defilement.dispose();
    _focusSaisie.dispose();
    super.dispose();
  }

  /// Suit la sortie, sauf si l'utilisateur est remonté pour relire.
  void _suivreLaSortie({bool force = false}) {
    if (_defilement.hasClients && !force) {
      final position = _defilement.position;
      if (position.maxScrollExtent - position.pixels > 48) return;
    }
    _allerEnBas(3);
  }

  /// La hauteur de la liste est estimée : quelques images suffisent à
  /// atteindre la vraie fin.
  void _allerEnBas(int essais) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_defilement.hasClients) return;
      final position = _defilement.position;
      if (position.pixels >= position.maxScrollExtent) return;
      _defilement.jumpTo(position.maxScrollExtent);
      if (essais > 1) _allerEnBas(essais - 1);
    });
  }

  void _valider(String valeur) {
    if (valeur.isEmpty) {
      setState(() => _saisieVide = true);
      _focusSaisie.requestFocus();
      return;
    }
    final completer = ref.read(inputCompleterProvider);
    if (completer == null) return;
    ref.read(consoleProvider.notifier).addLine("> $valeur\n");
    _saisieController.clear();
    completer.complete(valeur);
  }

  /// Envoie la sortie de la console dans le presse-papier, et dit ce qui a
  /// été copié : sans retour visible, on ne sait pas si le clic a pris.
  void _copierConsole() {
    final console = ref.read(consoleProvider);
    final nombre = console.nombreDeLignes;
    final texte = console.texte;

    if (texte.isEmpty) {
      _annoncer('Console vide : rien à copier', Colors.orange);
      return;
    }

    Clipboard.setData(ClipboardData(text: texte)).then((_) {
      _annoncer('$nombre ligne${nombre > 1 ? "s" : ""} copiée${nombre > 1 ? "s" : ""}',
          SenAlgoTheme.neonGreen);
    }).catchError((error) {
      _annoncer('Erreur lors de la copie : $error', Colors.redAccent);
    });
  }

  void _annoncer(String message, Color couleur) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: SenAlgoTheme.darkBg)),
        duration: const Duration(seconds: 2),
        backgroundColor: couleur,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final consoleState = ref.watch(consoleProvider);
    final executionState = ref.watch(executionProvider);
    ref.listen(consoleProvider, (_, _) => _suivreLaSortie());
    ref.listen(executionProvider.select((e) => e.status), (_, statut) {
      if (statut != ExecutionStatus.waitingForInput) return;
      setState(() => _saisieVide = false);
      _suivreLaSortie(force: true);
    });

    return PanelShell(
      title: 'Console',
      icon: Icons.terminal,
      actions: [
        if (widget.onToggleVariables != null)
          IconButton(
            icon: Icon(
              widget.showVariables ? Icons.visibility_off_outlined : Icons.visibility_outlined,
              size: 20,
            ),
            onPressed: widget.onToggleVariables,
            tooltip: widget.showVariables ? 'Masquer les variables' : 'Afficher les variables',
          ),
        IconButton(
          icon: const Icon(Icons.copy, size: 20),
          onPressed: _copierConsole,
          tooltip: 'Copier la console',
        ),
        IconButton(
          icon: const Icon(Icons.delete_outline, size: 20),
          onPressed: () => ref.read(consoleProvider.notifier).clear(),
          tooltip: 'Effacer la console',
        ),
      ],
      child: Column(
        children: [
          Expanded(
            child: consoleState.texte.isEmpty ? const EmptyPanel(
              icon: Icons.terminal_rounded, title: 'Place au résultat',
              description: 'Exécute ton programme : ses messages et ses résultats apparaîtront ici.',
            ) : SelectionArea(
              child: ListView.builder(
                controller: _defilement,
                padding: const EdgeInsets.all(16),
                itemCount: consoleState.lines.length,
                itemBuilder: (context, index) => Text(
                  consoleState.lines[index],
                  style: SenAlgoTheme.code(color: SenAlgoTheme.ink, height: 1.6),
                ),
              ),
            ),
          ),
          if (executionState.status == ExecutionStatus.waitingForInput) _buildSaisie(),
        ],
      ),
    );
  }

  Widget _buildSaisie() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(
        color: SenAlgoTheme.raisedSurface,
        border: Border(top: BorderSide(color: SenAlgoTheme.border)),
      ),
      child: Row(
        children: [
          const Text("> ", style: TextStyle(color: SenAlgoTheme.neonGreen)),
          Expanded(
            child: TextField(
              controller: _saisieController,
              autofocus: true,
              focusNode: _focusSaisie,
              style: SenAlgoTheme.code(color: SenAlgoTheme.ink, height: 1.6),
              onChanged: (_) {
                if (_saisieVide) setState(() => _saisieVide = false);
              },
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                filled: false,
                hintText: "Ta valeur…",
                hintStyle: const TextStyle(color: SenAlgoTheme.muted, fontSize: 13),
                errorText: _saisieVide ? 'Écris une valeur avant de valider.' : null,
                errorStyle: const TextStyle(color: SenAlgoTheme.error, fontSize: 12),
              ),
              textInputAction: TextInputAction.send,
              onSubmitted: _valider,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.send_rounded, color: SenAlgoTheme.neonCyan, size: 18),
            onPressed: () => _valider(_saisieController.text),
            tooltip: 'Valider',
          ),
        ],
      ),
    );
  }
}
