import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Les parties réussies de chaque leçon, sous la forme « variables/regarder ».
class ProgresNotifier extends Notifier<Set<String>> {
  static const _cle = 'senalgo.progres';

  @override
  Set<String> build() {
    _relire();
    return const {};
  }

  Future<void> _relire() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final vus = prefs.getStringList(_cle);
      if (vus != null && ref.mounted) state = {...vus, ...state};
    } catch (_) {
      // Sans stockage, la progression dure le temps de la session.
    }
  }

  Future<void> reussir(String lecon, String partie) async {
    final nouveau = '$lecon/$partie';
    if (state.contains(nouveau)) return;
    state = {...state, nouveau};
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_cle, state.toList());
    } catch (_) {
      // Même remarque.
    }
  }
}

final progresProvider = NotifierProvider<ProgresNotifier, Set<String>>(ProgresNotifier.new);
