import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ui/theme.dart';

const _cle = 'senalgo.mode_clair';

/// Relit le choix de la dernière session, avant le premier affichage.
Future<void> chargerTheme() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_cle) ?? false) SenAlgoTheme.palette = Palette.claire;
  } catch (_) {
    // Sans stockage, on garde le mode sombre.
  }
}

/// Vrai en mode clair.
class ThemeNotifier extends Notifier<bool> {
  @override
  bool build() => SenAlgoTheme.clair;

  void basculer() {
    SenAlgoTheme.palette = SenAlgoTheme.clair ? Palette.sombre : Palette.claire;
    state = SenAlgoTheme.clair;
    _retenir(state);
  }

  Future<void> _retenir(bool clair) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_cle, clair);
    } catch (_) {
      // Le choix dure alors le temps de la session.
    }
  }
}

final themeProvider = NotifierProvider<ThemeNotifier, bool>(ThemeNotifier.new);
