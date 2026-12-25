import 'package:flutter_code_editor/flutter_code_editor.dart';

import '../../state/diagnostics_provider.dart';

/// Place les diagnostics de SenAlgo dans la gouttière de l'éditeur.
class SenAlgoAnalyzer extends AbstractAnalyzer {
  const SenAlgoAnalyzer();

  @override
  Future<AnalysisResult> analyze(Code code) async {
    final diagnostics = Diagnostics.pour(code.text);
    final ligne = diagnostics.errorLine;
    return AnalysisResult(issues: [
      if (diagnostics.error != null && ligne != null)
        Issue(line: ligne - 1, message: diagnostics.errorSansLigne!, type: IssueType.error),
      for (final d in diagnostics.warnings)
        Issue(
          line: d.line - 1,
          message: d.message,
          type: d.estErreur ? IssueType.error : IssueType.warning,
        ),
    ]);
  }
}
