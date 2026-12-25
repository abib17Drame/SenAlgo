// Les icônes de la gouttière ne sont pas exportées par le package.
// ignore_for_file: implementation_imports

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_code_editor/flutter_code_editor.dart';
import 'package:flutter_code_editor/src/gutter/fold_toggle.dart';

import '../theme.dart';

/// Gouttière dont chaque numéro occupe la hauteur réelle de sa ligne de code,
/// retours à la ligne compris.
class AlignedGutter extends StatelessWidget {
  static const double _iconColumn = 16;

  /// Place prise par le curseur du champ, retirée de la largeur du texte.
  static const double _caretMargin = 3;

  final CodeController controller;
  final GutterStyle style;

  /// Style du code, partagé avec le champ pour obtenir les mêmes hauteurs.
  final TextStyle codeStyle;

  /// Largeur du champ, infinie en défilement horizontal.
  final double codeWidth;
  final double width;
  final ScrollController? scrollController;
  final TextSpan Function(int, TextStyle?)? lineNumberBuilder;

  const AlignedGutter({
    super.key,
    required this.controller,
    required this.style,
    required this.codeStyle,
    required this.codeWidth,
    required this.width,
    required this.scrollController,
    this.lineNumberBuilder,
  });

  /// Largeur nécessaire au plus grand numéro, marqueur du pas à pas compris.
  static double widthFor(
    BuildContext context,
    CodeController controller,
    GutterStyle style,
    TextStyle codeStyle,
  ) {
    final digits = max(2, '${controller.code.lines.length}'.length);
    final painter = TextPainter(
      text: TextSpan(text: '0' * (digits + 1), style: codeStyle),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final numbers = painter.width.ceilToDouble();
    painter.dispose();
    return max(
      style.width,
      numbers +
          style.margin +
          (style.showErrors ? _iconColumn : 0) +
          (style.showFoldingHandles ? _iconColumn : 0),
    );
  }

  StrutStyle get _strut => StrutStyle.fromTextStyle(codeStyle, forceStrutHeight: true);

  /// Hauteur de chaque ligne visible, mesurée comme le champ la dessine.
  List<double> _lineHeights(BuildContext context) {
    final painter = TextPainter(
      text: controller.buildTextSpan(context: context, style: codeStyle, withComposing: false),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      strutStyle: _strut,
    )..layout(maxWidth: max(0, codeWidth - _caretMargin));

    final tops = <double>[];
    var offset = 0;
    for (final line in controller.text.split('\n')) {
      tops.add(painter.getOffsetForCaret(TextPosition(offset: offset), Rect.zero).dy);
      offset += line.length + 1;
    }
    tops.add(tops.first + painter.height);
    painter.dispose();
    return [for (var i = 0; i + 1 < tops.length; i++) tops[i + 1] - tops[i]];
  }

  @override
  Widget build(BuildContext context) {
    final code = controller.code;
    final issues = <int, List<Issue>>{};
    for (final issue in controller.analysisResult.issues) {
      issues.putIfAbsent(issue.line, () => []).add(issue);
    }
    final foldable = {
      for (final block in [...code.foldableBlocks, ...code.foldedBlocks]) block.firstLine,
    };
    final folded = {for (final block in code.foldedBlocks) block.firstLine};
    final heights = _lineHeights(context);
    final numbers = code.hiddenLineRanges.visibleLineNumbers.toList();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: SizedBox(
        width: width,
        child: SingleChildScrollView(
          controller: scrollController,
          child: Column(
            children: [
              for (var i = 0; i < min(numbers.length, heights.length); i++)
                SizedBox(
                  height: heights[i],
                  child: _row(numbers[i], issues[numbers[i]], foldable, folded),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _issueIcon(List<Issue> issues) {
    final error = issues.any((issue) => issue.type == IssueType.error);
    return Tooltip(
      message: issues.map((issue) => issue.message).join('\n'),
      child: Icon(
        error ? Icons.cancel : Icons.warning_rounded,
        size: _iconColumn,
        color: error ? SenAlgoTheme.error : SenAlgoTheme.neonYellow,
      ),
    );
  }

  Widget _row(int line, List<Issue>? issues, Set<int> foldable, Set<int> folded) {
    final number = line + 1;
    return Padding(
      padding: EdgeInsets.only(right: style.margin),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: style.showLineNumbers
                ? Text.rich(
                    lineNumberBuilder?.call(number, style.textStyle) ??
                        TextSpan(text: '$number', style: style.textStyle),
                    key: ValueKey('numero-$number'),
                    style: style.textStyle,
                    strutStyle: _strut,
                    textAlign: style.textAlign,
                    maxLines: 1,
                    softWrap: false,
                  )
                : const SizedBox(),
          ),
          if (style.showErrors)
            _icon(issues == null ? null : _issueIcon(issues)),
          if (style.showFoldingHandles)
            _icon(!foldable.contains(line)
                ? null
                : FoldToggle(
                    color: style.textStyle?.color,
                    isFolded: folded.contains(line),
                    onTap: () => folded.contains(line)
                        ? controller.unfoldAt(line)
                        : controller.foldAt(line),
                  )),
        ],
      ),
    );
  }

  /// Centre l'icône sur la première rangée visuelle de la ligne.
  Widget _icon(Widget? icon) => SizedBox(
        width: _iconColumn,
        child: icon == null
            ? null
            : Stack(alignment: Alignment.center, children: [
                Text(' ', style: codeStyle, strutStyle: _strut),
                icon,
              ]),
      );
}
