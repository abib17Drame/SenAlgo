import 'package:flutter/services.dart';
import 'package:flutter_code_editor/flutter_code_editor.dart';

/// Position visible du début de la ligne [line] (à partir de 1).
/// Déplie les blocs qui la cachent.
int offsetOfLine(CodeController controller, int line) {
  final index = (line - 1).clamp(0, controller.code.lines.length - 1);
  for (final block in controller.code.foldedBlocks.toList()) {
    if (index > block.firstLine && index <= block.lastLine) {
      controller.unfoldAt(block.firstLine);
    }
  }
  final code = controller.code;
  final start = code.lines.lines[index].textRange.start;
  return code.hiddenRanges
      .cutSelection(TextSelection.collapsed(offset: start))
      .start;
}
