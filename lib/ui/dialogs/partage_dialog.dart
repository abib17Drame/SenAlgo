import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/partage/lien.dart';
import '../theme.dart';

/// Propose le lien du programme : à copier, ou à envoyer sur WhatsApp.
Future<void> montrerPartage(BuildContext context, String source) {
  final messager = ScaffoldMessenger.of(context);
  final vide = source.trim().isEmpty;
  final lien = vide ? null : LienPartage.creer(source);

  void dire(String texte) => messager
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texte), duration: const Duration(seconds: 3)));

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (feuille) {
      Future<void> copier() async {
        Navigator.pop(feuille);
        try {
          await Clipboard.setData(ClipboardData(text: lien!));
          dire('Lien copié. Colle-le où tu veux.');
        } catch (_) {
          dire('Le lien n’a pas pu être copié.');
        }
      }

      Future<void> whatsapp() async {
        Navigator.pop(feuille);
        final message = Uri.encodeComponent('Regarde mon algorithme sur SenAlgo :\n$lien');
        try {
          final ouvert = await launchUrl(Uri.parse('https://wa.me/?text=$message'),
              mode: LaunchMode.externalApplication);
          if (!ouvert) dire('WhatsApp ne s’ouvre pas. Copie plutôt le lien.');
        } catch (_) {
          dire('WhatsApp ne s’ouvre pas. Copie plutôt le lien.');
        }
      }

      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          const Text('Partager ton programme', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(
            lien != null
                ? 'Le programme est dans le lien. Il s’ouvre dans le navigateur, sans compte ni installation.'
                : vide
                    ? 'L’éditeur est vide : écris d’abord un programme.'
                    : 'Ce programme est trop long pour un lien. Sauvegarde-le en fichier .algo et envoie le fichier.',
            style: TextStyle(color: SenAlgoTheme.muted, fontSize: 14, height: 1.5),
          ),
          if (lien != null) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: SenAlgoTheme.raisedSurface, borderRadius: BorderRadius.circular(14)),
              child: Text(lien, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: SenAlgoTheme.code(fontSize: 12, height: 1.5, color: SenAlgoTheme.ink)),
            ),
            const SizedBox(height: 16),
            Wrap(spacing: 10, runSpacing: 10, children: [
              ElevatedButton.icon(onPressed: copier, icon: const Icon(Icons.link_rounded, size: 20), label: const Text('Copier le lien')),
              OutlinedButton.icon(onPressed: whatsapp, icon: const Icon(Icons.send_rounded, size: 18), label: const Text('WhatsApp')),
            ]),
          ],
        ]),
      );
    },
  );
}
