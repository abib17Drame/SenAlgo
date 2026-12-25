import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/partage/lien.dart';
import 'state/partage_provider.dart';
import 'state/theme_provider.dart';
import 'ui/screens/main_screen.dart';
import 'ui/theme.dart';
import 'ui/widgets/bascule_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // L'adresse se lit avant que Flutter ne la réécrive.
  final arrivee = kIsWeb ? Uri.base : null;
  await chargerTheme();
  runApp(SenAlgoApp(arrivee: arrivee));
}

class SenAlgoApp extends StatelessWidget {
  /// L'adresse d'ouverture sur le Web, qui peut contenir un programme.
  final Uri? arrivee;
  const SenAlgoApp({super.key, this.arrivee});

  @override
  Widget build(BuildContext context) => ProviderScope(child: _Application(arrivee));
}

class _Application extends ConsumerStatefulWidget {
  final Uri? arrivee;
  const _Application(this.arrivee);

  @override
  ConsumerState<_Application> createState() => _ApplicationState();
}

class _ApplicationState extends ConsumerState<_Application> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final arrivee = widget.arrivee;
    if (arrivee != null && LienPartage.estPartage(arrivee)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _recevoir(arrivee));
    }
  }

  void _recevoir(Uri uri) {
    if (mounted) ref.read(partageRecuProvider.notifier).recevoir(uri);
  }

  /// Un lien collé alors que la page est déjà ouverte.
  @override
  Future<bool> didPushRouteInformation(RouteInformation route) async {
    // Le moteur donne ce qui suit le #, parfois sans le reste de l'adresse.
    final texte = route.uri.toString();
    final uri = route.uri.hasFragment ? route.uri : Uri(fragment: texte);
    if (!LienPartage.estPartage(uri)) return false;
    _recevoir(uri);
    return true;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(themeProvider);
    Route<void> accueil() => MaterialPageRoute(
          settings: const RouteSettings(name: '/'),
          builder: (_) => const MainScreen(),
        );
    return MaterialApp(
      title: 'SenAlgo',
      debugShowCheckedModeBanner: false,
      theme: SenAlgoTheme.theme,
      themeAnimationDuration: Duration.zero,
      builder: (_, enfant) => BasculeTheme(child: enfant!),
      // Quelle que soit l'adresse, on ouvre l'éditeur.
      onGenerateInitialRoutes: (_) => [accueil()],
      onGenerateRoute: (_) => accueil(),
    );
  }
}
