/// Version de cette application. Un test vérifie qu'elle suit pubspec.yaml.
const versionActuelle = '1.1.1';

/// Fichier d'une version publiée, avec son empreinte SHA-256.
class PaquetPublie {
  final String nom;
  final Uri adresse;
  final int taille;
  final String empreinte;

  const PaquetPublie({
    required this.nom,
    required this.adresse,
    required this.taille,
    required this.empreinte,
  });
}

/// Une version publiée sur GitHub.
class VersionPubliee {
  static const _prefixe = '/abib17Drame/SenAlgo/releases/download/';

  final String numero;
  final List<PaquetPublie> paquets;

  const VersionPubliee(this.numero, this.paquets);

  /// Lit la réponse de l'API GitHub. Un fichier sans empreinte, ou hébergé
  /// ailleurs que dans les versions du projet, est ignoré.
  factory VersionPubliee.depuisJson(Map<String, dynamic> json) {
    final paquets = <PaquetPublie>[];
    for (final a in (json['assets'] as List? ?? const []).cast<Map<String, dynamic>>()) {
      final adresse = Uri.tryParse(a['browser_download_url'] as String? ?? '');
      final empreinte = RegExp(r'^sha256:([0-9a-f]{64})$')
          .firstMatch(a['digest'] as String? ?? '')?.group(1);
      if (adresse == null || empreinte == null) continue;
      if (adresse.scheme != 'https' || adresse.host != 'github.com') continue;
      if (!adresse.path.startsWith(_prefixe)) continue;
      paquets.add(PaquetPublie(
        nom: a['name'] as String,
        adresse: adresse,
        taille: a['size'] as int,
        empreinte: empreinte,
      ));
    }
    final numero = (json['tag_name'] as String).replaceFirst(RegExp('^v'), '');
    return VersionPubliee(numero, paquets);
  }

  PaquetPublie? paquet(String nom) => paquets.where((p) => p.nom == nom).firstOrNull;
}

/// [candidate] est-elle plus récente que [actuelle] ? Les versions d'essai
/// (`1.2.0-beta`) et les numéros illisibles sont ignorés.
bool estPlusRecente(String candidate, String actuelle) {
  final forme = RegExp(r'^(\d+)\.(\d+)\.(\d+)$');
  final a = forme.firstMatch(candidate), b = forme.firstMatch(actuelle);
  if (a == null || b == null) return false;
  for (var i = 1; i <= 3; i++) {
    final ecart = int.parse(a.group(i)!) - int.parse(b.group(i)!);
    if (ecart != 0) return ecart > 0;
  }
  return false;
}
