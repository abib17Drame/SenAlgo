import 'dart:convert';

import 'package:archive/archive.dart';

/// Un programme rangé dans une adresse. Rien ne passe par un serveur : ce qui
/// suit le # n'est même pas envoyé par le navigateur.
class LienPartage {
  const LienPartage._();

  static const adresse = 'https://abib17drame.github.io/SenAlgo/';

  /// Au-delà, les messageries coupent le lien.
  static const tailleMax = 6000;
  static const _programmeMax = 60000;

  /// Le lien qui ouvre [source], ou null si le programme est trop long.
  static String? creer(String source) {
    final code = base64Url
        .encode(const ZLibEncoder().encodeBytes(utf8.encode(source)))
        .replaceAll('=', '');
    return code.length > tailleMax ? null : '$adresse#p=$code';
  }

  /// Vrai si [uri] prétend contenir un programme.
  static bool estPartage(Uri uri) => _code(uri) != null;

  /// Le programme contenu dans [uri], ou null s'il est absent ou abîmé.
  static String? lire(Uri uri) {
    final code = _code(uri);
    if (code == null || code.isEmpty || code.length > tailleMax) return null;
    try {
      final octets = const ZLibDecoder().decodeBytes(base64Url.decode(base64Url.normalize(code)));
      if (octets.isEmpty || octets.length > _programmeMax) return null;
      return utf8.decode(octets);
    } catch (_) {
      return null;
    }
  }

  static String? _code(Uri uri) => RegExp(r'^/?p=([A-Za-z0-9_\-=%]*)').firstMatch(uri.fragment)?.group(1);
}
