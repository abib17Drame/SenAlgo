import 'dart:math';

import 'package:flutter/material.dart';
// ignore: implementation_imports
import 'package:flutter_code_editor/src/wip/autocomplete/popup_controller.dart';
// ignore: depend_on_referenced_packages
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../theme.dart';

/// Liste de complétion, placée sous la ligne du curseur, ou au-dessus s'il
/// manque de place. Elle ne couvre jamais la ligne en cours de frappe.
class CompletionPopup extends StatelessWidget {
  static const _largeur = 240.0;
  static const _ecart = 4.0;

  final PopupController controller;

  /// Curseur et éditeur, en coordonnées de l'écran.
  final Rect caret;
  final Rect editor;
  final TextStyle style;
  final VoidCallback onSelected;

  const CompletionPopup({
    super.key,
    required this.controller,
    required this.caret,
    required this.editor,
    required this.style,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final mots = controller.suggestions;
    final visible = caret.bottom > editor.top && caret.top < editor.bottom;
    if (mots.isEmpty || !visible) return const SizedBox.shrink();
    final ligne = MediaQuery.textScalerOf(context).scale(style.fontSize ?? 14) + 18;
    final voulue = ligne * mots.length + 2;
    final dessous = editor.bottom - caret.bottom - _ecart;
    final dessus = caret.top - editor.top - _ecart;
    final auDessus = dessous < voulue && dessus > dessous;
    final hauteur = min(voulue, max(ligne, auDessus ? dessus : dessous));
    final gauche = caret.left.clamp(editor.left, max(editor.left, editor.right - _largeur));

    return Positioned(
      left: gauche.toDouble(),
      top: auDessus ? caret.top - _ecart - hauteur : caret.bottom + _ecart,
      width: _largeur,
      height: hauteur,
      child: TextFieldTapRegion(
        child: Material(
          color: SenAlgoTheme.raisedSurface,
          elevation: 8,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: SenAlgoTheme.border),
          ),
          child: PageStorage(
            bucket: PageStorageBucket(),
            child: ScrollablePositionedList.builder(
              physics: const ClampingScrollPhysics(),
              itemScrollController: controller.itemScrollController,
              itemPositionsListener: controller.itemPositionsListener,
              itemCount: mots.length,
              itemBuilder: (context, index) => InkWell(
                canRequestFocus: false,
                onTap: () {
                  controller.selectedIndex = index;
                  onSelected();
                },
                child: Container(
                  height: ligne,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  color: controller.selectedIndex == index
                      ? SenAlgoTheme.neonGreen.withValues(alpha: 0.16)
                      : null,
                  child: Text(
                    mots[index],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style.copyWith(height: 1.2),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
