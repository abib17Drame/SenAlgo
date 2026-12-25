import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../state/execution_provider.dart';
import '../../state/diagnostics_provider.dart';
import '../../state/partage_provider.dart';
import '../../state/update_provider.dart';
import '../../core/partage/lien.dart';
import '../dialogs/partage_dialog.dart';
import '../widgets/update_banner.dart';
import '../theme.dart';
import '../apprendre/apprendre_screen.dart';
import '../editor/code_history.dart';
import '../editor/code_lines.dart';
import '../editor/editeur_pret.dart';
import '../widgets/resizable_split_view.dart';
import '../widgets/execution_status_view.dart';
import '../widgets/diagnostics_badge.dart';
import '../widgets/editor_panel.dart';
import '../widgets/console_panel.dart';
import '../widgets/variables_panel.dart';
import '../widgets/app_toolbar.dart';
import '../dialogs/python_translation_dialog.dart';
import '../dialogs/examples_dialog.dart';
import '../dialogs/language_guide.dart';
import '../services/algo_file_service.dart';
import '../services/auto_save_service.dart';

class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> {
  late SenAlgoCodeController _codeController;
  final _focusEditeur = FocusNode();

  /// Dernier texte vu, pour ignorer les simples déplacements du curseur.
  late String _dernierTexte;
  bool _showVariables = true;
  bool _autoPlayEnabled = false;
  bool _repriseFinie = false;

  /// Vitesse de la lecture automatique : 1, 2 ou 4.
  int _vitesse = 1;

  /// Retour à la ligne automatique dans l'éditeur. Activé par défaut : sans
  /// lui, une instruction un peu longue sort de l'écran sur un téléphone.
  bool _wrapLines = true;
  int _selectedTabIndex = 0; // 0: Editor, 1: Console, 2: Variables
  
  Timer? _diagnosticsTimer;

  /// Programme affiché au démarrage, avant toute reprise ou saisie. Sert de
  /// témoin pour savoir si l'utilisateur a déjà touché à l'éditeur.
  late final String _programmeInitial;

  @override
  void initState() {
    super.initState();
    _programmeInitial = ref.read(sourceCodeProvider);
    _codeController = creerEditeur(_programmeInitial);
    _dernierTexte = _codeController.fullText;

    _codeController.addListener(() {
      // `fullText` partout : `text` omet les blocs repliés.
      if (_codeController.fullText == _dernierTexte) return;
      _dernierTexte = _codeController.fullText;
      ref.read(sourceCodeProvider.notifier).setCode(_dernierTexte);
      _scheduleDiagnostics();
    });
    _scheduleDiagnostics();
    // Un programme partagé s'ouvre par-dessus le travail repris, jamais avant.
    _reprendreProgramme().whenComplete(() {
      _repriseFinie = true;
      _ouvrirPartage();
    });
    ref.read(miseAJourProvider.notifier).chercherEnSilence();
  }

  /// Recharge le programme de la session précédente, s'il y en a un.
  ///
  /// La lecture du stockage est asynchrone : l'utilisateur peut donc avoir
  /// commencé à taper entre-temps. Dans ce cas son texte prime, on n'écrase
  /// rien, d'où la comparaison avec le programme affiché au démarrage.
  Future<void> _reprendreProgramme() async {
    final source = await AutoSaveService.reprendre();
    if (source == null || !mounted) return;
    if (_codeController.fullText != _programmeInitial) return;
    _codeController.replaceProgram(source);
    // Annuler ne doit pas ramener le programme d'exemple.
    _codeController.historyController.deleteHistory();
  }

  /// Ouvre le programme reçu par un lien, s'il y en a un.
  void _ouvrirPartage() {
    if (!mounted || !_repriseFinie) return;
    final uri = ref.read(partageRecuProvider);
    if (uri == null) return;
    ref.read(partageRecuProvider.notifier).oublier();
    Navigator.of(context).popUntil((r) => r.isFirst);
    final source = LienPartage.lire(uri);
    if (source == null) {
      (ScaffoldMessenger.of(context)..hideCurrentSnackBar()).showSnackBar(const SnackBar(
        content: Text('Ce lien est abîmé ou incomplet. Demande qu’on te le renvoie.'),
      ));
    } else if (source != _codeController.fullText) {
      _remplacerProgramme(source, 'Programme partagé ouvert', duree: const Duration(seconds: 20));
    }
  }

  /// Remplace le programme en laissant une chance de revenir en arrière.
  void _remplacerProgramme(String source, String message, {Duration duree = const Duration(seconds: 8)}) {
    if (ref.read(executionProvider).enCours) _arreter();
    final ancien = _codeController.fullText;
    _codeController.replaceProgram(source);
    setState(() => _selectedTabIndex = 0);
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(message),
      duration: duree,
      persist: false,
      action: ancien.trim().isEmpty || ancien == source
          ? null
          : SnackBarAction(
              label: 'Annuler',
              textColor: SenAlgoTheme.neonGreen,
              onPressed: () {
                if (mounted) _codeController.replaceProgram(ancien);
              },
            ),
    ));
  }

  void _arreter() {
    setState(() => _autoPlayEnabled = false);
    // Débloque le pas-à-pas ou l'attente de saisie...
    for (final attente in [ref.read(stepCompleterProvider), ref.read(inputCompleterProvider)]) {
      if (attente != null && !attente.isCompleted) attente.completeError(kStoppedByUserSignal);
    }
    // ...et prévient l'interpréteur, seul moyen d'arrêter une exécution
    // normale, qui ne s'interrompt sur rien.
    ref.read(runningInterpreterProvider)?.demanderArret();
  }

  @override
  void dispose() {
    _autoPlayEnabled = false;
    _diagnosticsTimer?.cancel();
    _codeController.dispose();
    _focusEditeur.dispose();
    super.dispose();
  }

  void _toggleAutoPlay() {
    setState(() => _autoPlayEnabled = !_autoPlayEnabled);
    if (_autoPlayEnabled) {
      _runAutoPlayCycle();
    }
  }

  void _runAutoPlayCycle() async {
    if (!mounted || !_autoPlayEnabled) return;
    
    final state = ref.read(executionProvider);
    if (state.status == ExecutionStatus.stepping) {
      final completer = ref.read(stepCompleterProvider);
      if (completer != null && !completer.isCompleted) {
        completer.complete();
      }
    } else if (state.status == ExecutionStatus.idle || state.status == ExecutionStatus.error || state.status == ExecutionStatus.finished || state.status == ExecutionStatus.stopped) {
      if (mounted) setState(() => _autoPlayEnabled = false);
      return;
    }
    
    await Future.delayed(Duration(milliseconds: 1500 ~/ _vitesse));
    if (mounted && _autoPlayEnabled) {
      _runAutoPlayCycle();
    }
  }

  /// Lance une analyse lexicale + syntaxique en tâche de fond (avec un léger
  /// délai pour ne pas analyser à chaque frappe), pour signaler les erreurs
  /// AVANT même que l'utilisateur ne clique sur Exécuter.
  void _scheduleDiagnostics() {
    _diagnosticsTimer?.cancel();
    _diagnosticsTimer = Timer(const Duration(milliseconds: 400), _runDiagnostics);
  }

  void _runDiagnostics() {
    if (!mounted) return;
    ref.read(diagnosticsProvider.notifier).analyser(_codeController.fullText);
    // La barre du bas rend compte d'un programme qui vient de tourner. Le
    // texte a changé depuis : son verdict porte sur des lignes qui n'existent
    // plus sous cette forme, et le numéro qu'il cite désigne autre chose.
    // On revient donc à l'état neutre, jusqu'au prochain lancement.
    final statut = ref.read(executionProvider).status;
    if (statut == ExecutionStatus.error ||
        statut == ExecutionStatus.finished ||
        statut == ExecutionStatus.stopped) {
      ref.read(executionProvider.notifier).setStatus(ExecutionStatus.idle, line: null);
    }
    // Même logique pour la sauvegarde automatique : écrire à chaque touche
    // serait inutile, 400 ms après la dernière frappe suffit largement.
    AutoSaveService.enregistrer(_codeController.fullText);
  }

  /// Place le curseur au début de [ligne] et rend la main à l'éditeur.
  void _allerALaLigne(int? ligne) {
    if (ligne == null) return;
    setState(() => _selectedTabIndex = 0);
    final offset = offsetOfLine(_codeController, ligne);
    _codeController.selection = TextSelection.collapsed(offset: offset);
    _focusEditeur.requestFocus();
  }

  /// Badge d'état, cf. [DiagnosticsBadge].
  Widget _buildDiagnosticsBadge() {
    final diagnostics = ref.watch(diagnosticsProvider);
    return DiagnosticsBadge(
      error: diagnostics.errorSansLigne,
      errorLine: diagnostics.errorLine,
      warnings: diagnostics.warnings,
      onTap: () => _allerALaLigne(ref.read(diagnosticsProvider).ligneAAtteindre),
      onVoirTout: _showDiagnostics,
    );
  }

  void _showDiagnostics() {
    final diagnostics = ref.read(diagnosticsProvider);
    FocusManager.instance.primaryFocus?.unfocus();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (sheetContext) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.75),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              const Expanded(child: Text('Diagnostics du programme', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
              IconButton(tooltip: 'Fermer les diagnostics', onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close_rounded)),
            ]),
            const SizedBox(height: 8),
            Text('Choisis un message pour aller à sa ligne.', style: TextStyle(color: SenAlgoTheme.muted, fontSize: 13, height: 1.5)),
            const SizedBox(height: 16),
            for (final diagnostic in [...diagnostics.erreurs, ...diagnostics.avertissements])
              _diagnosticCard(diagnostic.toString(), diagnostic.estErreur, () {
                Navigator.pop(sheetContext);
                _allerALaLigne(diagnostic.line);
              }),
          ]),
        ),
      ),
    );
  }

  Widget _diagnosticCard(String message, bool error, VoidCallback onTap) {
    final color = error ? SenAlgoTheme.error : SenAlgoTheme.neonYellow;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        tileColor: color.withValues(alpha: 0.06),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: color.withValues(alpha: 0.2)),
        ),
        leading: Icon(error ? Icons.error_outline_rounded : Icons.warning_amber_rounded, color: color, size: 20),
        title: Text(message, style: const TextStyle(fontSize: 13, height: 1.6)),
        trailing: const Icon(Icons.arrow_forward_rounded, size: 18),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final executionState = ref.watch(executionProvider);

    ref.listen<ExecutionState>(executionProvider, (previous, next) {
      const terminees = {
        ExecutionStatus.error,
        ExecutionStatus.finished,
        ExecutionStatus.stopped,
      };
      if (next.status == ExecutionStatus.waitingForInput &&
          MediaQuery.sizeOf(context).width < 800 && mounted) {
        setState(() => _selectedTabIndex = 1);
      }
      if (terminees.contains(next.status) && mounted) {
        setState(() => _autoPlayEnabled = false);
      }
    });

    ref.listen(partageRecuProvider, (_, uri) {
      if (uri != null) _ouvrirPartage();
    });

    final consoleState = ref.watch(consoleProvider);
    final variables = ref.watch(variablesProvider);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 800;
        // Le sous-titre de marque laisse la place aux outils sur petit écran.
        final isCompact = constraints.maxWidth < 420;
        final isTablet = constraints.maxWidth >= 600 && isMobile;
        final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;

        return Scaffold(
          appBar: AppToolbar(
            isMobile: isMobile,
            isCompact: isCompact,
            executionState: executionState,
            autoPlayEnabled: _autoPlayEnabled,
            examplesMenu: _buildExamplesMenu(),
            onLearn: _apprendre,
            onShare: () => montrerPartage(context, _codeController.fullText),
            onOpenFile: _openFile,
            onSaveFile: _saveFile,
            onNewFile: _createNewFile,
            onClearCode: () => _remplacerProgramme('', 'Code effacé'),
            onShowPython: _showPythonTranslation,
            onShowHelp: () => showLanguageGuide(context),
            onCheckUpdate: ref.watch(serviceMiseAJourProvider) == null
                ? null
                : () => ref.read(miseAJourProvider.notifier).chercher(),
            onStop: _arreter,
            onStep: () {
              setState(() => _autoPlayEnabled = false);
              ref.read(stepCompleterProvider)?.complete();
            },
            onToggleAutoPlay: _toggleAutoPlay,
            onRunStepByStep: () {
              FocusManager.instance.primaryFocus?.unfocus();
              Runner(ref).run(_codeController.fullText, stepByStep: true);
              if (isMobile) setState(() => _selectedTabIndex = 0);
            },
            onRun: () {
              FocusManager.instance.primaryFocus?.unfocus();
              Runner(ref).run(_codeController.fullText);
              if (isMobile) setState(() => _selectedTabIndex = 1);
            },
          ),
          body: SafeArea(
            top: false,
            bottom: false,
            child: Column(
              children: [
                UpdateBanner(
                  avantInstallation: () => AutoSaveService.enregistrer(_codeController.fullText),
                ),
                if (isMobile && (executionState.status != ExecutionStatus.idle))
                  _buildExecutionStrip(executionState),
                Expanded(child: isMobile
                  ? Row(children: [
                      if (isTablet && !keyboardVisible)
                        NavigationRail(
                          selectedIndex: _selectedTabIndex,
                          backgroundColor: SenAlgoTheme.darkBg,
                          indicatorColor: SenAlgoTheme.neonGreen.withValues(alpha: 0.14),
                          labelType: NavigationRailLabelType.all,
                          onDestinationSelected: (index) {
                            FocusManager.instance.primaryFocus?.unfocus();
                            setState(() => _selectedTabIndex = index);
                          },
                          destinations: const [
                            NavigationRailDestination(icon: Icon(Icons.code_rounded), label: Text('Code')),
                            NavigationRailDestination(icon: Icon(Icons.terminal_rounded), label: Text('Console')),
                            NavigationRailDestination(icon: Icon(Icons.data_object_rounded), label: Text('Variables')),
                          ],
                        ),
                      Expanded(child: IndexedStack(
                        index: _selectedTabIndex,
                        children: [
                          _buildEditorPanel(executionState),
                          _buildConsolePanel(consoleState, executionState),
                          _buildVariablesPanel(variables),
                        ],
                      )),
                    ])
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                      child: ResizableSplitView(
                        axis: Axis.horizontal,
                        initialRatio: 0.6,
                        child1: _buildEditorPanel(executionState),
                        child2: _showVariables
                          ? ResizableSplitView(
                              axis: Axis.vertical, initialRatio: 0.5,
                              child1: _buildConsolePanel(consoleState, executionState),
                              child2: _buildVariablesPanel(variables),
                            )
                          : _buildConsolePanel(consoleState, executionState),
                      ),
                    )),
              ],
            ),
          ),
          bottomNavigationBar: isMobile
            ? (keyboardVisible || isTablet ? null : NavigationBar(
                selectedIndex: _selectedTabIndex,
                onDestinationSelected: (index) {
                  FocusManager.instance.primaryFocus?.unfocus();
                  setState(() => _selectedTabIndex = index);
                },
                destinations: [
                  const NavigationDestination(icon: Icon(Icons.code_rounded), label: 'Code'),
                  NavigationDestination(
                    icon: Badge(isLabelVisible: executionState.status == ExecutionStatus.waitingForInput,
                      smallSize: 8, child: const Icon(Icons.terminal_rounded)),
                    label: 'Console',
                  ),
                  NavigationDestination(icon: Badge(isLabelVisible: variables.isNotEmpty,
                    label: Text('${variables.length}'), child: const Icon(Icons.data_object_rounded)), label: 'Variables'),
                ],
              ))
            : Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(color: SenAlgoTheme.darkBg, border: Border(top: BorderSide(color: SenAlgoTheme.border))),
                child: Row(children: [
                  _buildStatusIndicator(executionState.status),
                  const SizedBox(width: 10),
                  Expanded(child: Text(_getStatusMessage(executionState), overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: _getStatusColor(executionState.status), fontSize: 12))),
                  const SizedBox(width: 16),
                  Icon(Icons.restore_rounded, color: SenAlgoTheme.muted, size: 16),
                  const SizedBox(width: 8),
                  Text('Reprise automatique', style: TextStyle(color: SenAlgoTheme.muted, fontSize: 12)),
                ]),
              ),
        );
      }
    );
  }

  Widget _buildEditorPanel(ExecutionState executionState) {
    return EditorPanel(
      controller: _codeController,
      diagnosticsBadge: _buildDiagnosticsBadge(),
      debugLine: executionState.status == ExecutionStatus.stepping
          ? executionState.currentLine
          : null,
      wrapLines: _wrapLines,
      onToggleWrap: () => setState(() => _wrapLines = !_wrapLines),
      onRun: () {
        if (executionState.enCours) return;
        Runner(ref).run(_codeController.fullText);
        if (MediaQuery.of(context).size.width < 800) {
          setState(() => _selectedTabIndex = 1);
        }
      },
      onSave: _saveFile,
      focusNode: _focusEditeur,
      readOnly: executionState.enCours,
    );
  }

  Widget _buildConsolePanel(ConsoleState consoleState, ExecutionState executionState) {
    final estLarge = MediaQuery.of(context).size.width >= 800;
    return ConsolePanel(
      showVariables: _showVariables,
      onToggleVariables:
          estLarge ? () => setState(() => _showVariables = !_showVariables) : null,
    );
  }

  Widget _buildVariablesPanel(Map<String, dynamic> variables) =>
      VariablesPanel(
        variables: variables,
        etape: ref.watch(derniereEtapeProvider),
        source: _codeController.fullText,
        vitesse: _vitesse,
        onVitesse: ref.watch(executionProvider).status == ExecutionStatus.stepping
            ? () => setState(() => _vitesse = _vitesse == 4 ? 1 : _vitesse * 2)
            : null,
      );

  Widget _buildStatusIndicator(ExecutionStatus status) => ExecutionStatusDot(status: status);

  String _getStatusMessage(ExecutionState state) => ExecutionStatusDot.messagePour(state);

  Color _getStatusColor(ExecutionStatus status) => ExecutionStatusDot.couleurPour(status);


  Future<void> _openFile() async {
    // Le ScaffoldMessenger est récupéré AVANT le premier await : le sélecteur
    // de fichier est asynchrone, et l'écran pourrait avoir été démonté entre
    // temps (utiliser `context` après coup lèverait une exception).
    final messenger = ScaffoldMessenger.of(context);
    try {
      final contents = await AlgoFileService.pickAndRead();
      if (contents == null || !mounted) return;
      _remplacerProgramme(contents, 'Fichier chargé');
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Erreur lors du chargement: $e', style: TextStyle(color: SenAlgoTheme.darkBg)), backgroundColor: SenAlgoTheme.error),
      );
    }
  }

  Future<void> _saveFile() async {
    // Voir _openFile : messager capturé avant tout await.
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (!await AlgoFileService.pickAndWrite(_codeController.fullText)) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Fichier sauvegardé avec succès', style: TextStyle(color: SenAlgoTheme.darkBg)), backgroundColor: SenAlgoTheme.neonGreen),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Erreur lors de la sauvegarde: $e', style: TextStyle(color: SenAlgoTheme.darkBg)), backgroundColor: SenAlgoTheme.error),
      );
    }
  }

  void _createNewFile() {
    _remplacerProgramme("""ALGORITHME NomDeLAlgorithme
CONSTANTES
  // Définis tes constantes ici (ex: PI = 3.14)

VARIABLES
  // Déclare tes variables ici (ex: x: entier)

DEBUT
  // Écris tes instructions ici
  ecrire("Bonjour SenAlgo !\\n")
FIN""", 'Nouveau fichier créé');
  }


  void _showPythonTranslation() {
    FocusManager.instance.primaryFocus?.unfocus();
    showPythonTranslationDialog(context, _codeController.fullText);
  }

  /// Ouvre les leçons. Un programme choisi là-bas revient dans l'éditeur.
  Future<void> _apprendre() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final source = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const ApprendreScreen()),
    );
    if (source != null && mounted) _remplacerProgramme(source, 'Programme de la leçon chargé');
  }

  Widget _buildExamplesMenu() {
    return IconButton(
      icon: Icon(Icons.auto_stories_outlined, color: SenAlgoTheme.neonCyan, size: 21),
      tooltip: 'Exemples',
      onPressed: () async {
        FocusManager.instance.primaryFocus?.unfocus();
        final code = await showExamplesLibrary(context);
        if (code == null || !mounted) return;
        _remplacerProgramme(code, 'Exemple chargé');
      },
    );
  }

  Widget _buildExecutionStrip(ExecutionState state) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: SenAlgoTheme.raisedSurface, borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        ExecutionStatusDot(status: state.status),
        const SizedBox(width: 10),
        Expanded(child: Text(ExecutionStatusDot.messagePour(state), maxLines: 2,
          overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, height: 1.5))),
        if (state.status == ExecutionStatus.stepping && _selectedTabIndex == 0)
          TextButton(onPressed: () => setState(() => _selectedTabIndex = 2),
            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
            child: const Text('Variables', style: TextStyle(fontSize: 12))),
      ]),
    );
  }
}
