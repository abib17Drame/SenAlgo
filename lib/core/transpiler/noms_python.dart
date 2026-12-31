import '../ast/ast.dart';

/// Les noms qu'un sous-programme (ou le programme principal) emploie.
class PorteeNoms {
  /// Paramètres, déclarations locales et compteurs de boucle.
  final Set<String> locaux = {};
  final Set<String> lus = {};
  final Set<String> ecrits = {};

  /// Ceux qui viennent du programme principal.
  Set<String> get libres => {...lus, ...ecrits}.difference(locaux);
}

/// Choisit les noms Python d'un programme et repère les variables que ses
/// sous-programmes partagent avec le programme principal.
///
/// Deux différences entre les langages l'imposent :
/// - `is`, `def` ou `str` sont des noms ordinaires en SenAlgo, pas en Python ;
/// - un sous-programme SenAlgo voit et modifie les variables du programme
///   principal, alors qu'en Python celles de `main()` lui sont invisibles sans
///   `global`.
class NomsPython {
  static const _reserves = {
    // Mots-clés de Python.
    'False', 'None', 'True', 'and', 'as', 'assert', 'async', 'await', 'break',
    'class', 'continue', 'def', 'del', 'elif', 'else', 'except', 'finally',
    'for', 'from', 'global', 'if', 'import', 'in', 'is', 'lambda', 'nonlocal',
    'not', 'or', 'pass', 'raise', 'return', 'try', 'while', 'with', 'yield',
    // Noms dont le code généré se sert.
    'abs', 'float', 'input', 'int', 'main', 'math', 'print', 'range', 'str',
    '_lire_booleen', '_div_entiere', '_mod_entier', '__name__',
  };
  static final _temporaires = RegExp(r'^(_t\d+|_pas_.*)$');

  final Map<String, PorteeNoms> _portees = {};
  final Map<String, String> _variables = {};
  final Map<String, String> _sousProgrammes = {};

  /// Variables du programme principal employées par un sous-programme.
  final Set<String> partagees = {};

  NomsPython(ProgramNode programme) {
    final parametres = <String, List<Parameter>>{};
    for (final d in programme.declarations) {
      if (d is FunctionDeclarationNode) parametres[d.name] = d.parameters;
      if (d is ProcedureDeclarationNode) parametres[d.name] = d.parameters;
    }

    final principal = _Releve(parametres);
    for (final d in programme.declarations) {
      if (d is FunctionDeclarationNode) {
        _portees[d.name] = _relever(parametres, d.parameters, d.declarations, d.body);
      } else if (d is ProcedureDeclarationNode) {
        _portees[d.name] = _relever(parametres, d.parameters, d.declarations, d.body);
      } else {
        d.accept(principal);
      }
    }
    programme.body.accept(principal);

    // Le décalage d'indice d'un tableau relit sa borne inférieure.
    for (final d in programme.declarations.whereType<ArrayDeclarationNode>()) {
      for (final p in _portees.values.where((p) => d.identifiers.any(p.libres.contains))) {
        final borne = _Releve(parametres);
        d.lowerBound.accept(borne);
        p.lus.addAll(borne.portee.lus);
      }
    }

    for (final p in _portees.values) {
      partagees.addAll(p.libres.intersection(principal.portee.locaux));
    }

    final variables = {
      for (final p in [principal.portee, ..._portees.values]) ...{...p.locaux, ...p.lus, ...p.ecrits},
    };
    final pris = {..._reserves, ...variables, ...parametres.keys};
    String libre(String nom) {
      var essai = '${nom}_';
      while (!pris.add(essai)) {
        essai = '${essai}_';
      }
      return essai;
    }

    bool interdit(String nom) => _reserves.contains(nom) || _temporaires.hasMatch(nom);
    for (final nom in parametres.keys) {
      _sousProgrammes[nom] = interdit(nom) ? libre(nom) : nom;
    }
    // SenAlgo range variables et sous-programmes séparément, Python ensemble.
    for (final nom in variables) {
      _variables[nom] = interdit(nom) || parametres.containsKey(nom) ? libre(nom) : nom;
    }
  }

  static PorteeNoms _relever(Map<String, List<Parameter>> parametres,
      List<Parameter> siens, List<ASTNode> declarations, BlockNode corps) {
    final releve = _Releve(parametres);
    for (final p in siens) {
      releve.portee.locaux.add(p.name);
      p.lowerBound?.accept(releve);
      p.upperBound?.accept(releve);
    }
    for (final d in declarations) {
      d.accept(releve);
    }
    corps.accept(releve);
    return releve.portee;
  }

  String variable(String nom) => _variables[nom] ?? nom;
  String sousProgramme(String nom) => _sousProgrammes[nom] ?? nom;

  /// Variables partagées que [sousProgramme] modifie.
  List<String> modifieesPar(String sousProgramme) {
    final p = _portees[sousProgramme];
    if (p == null) return const [];
    return p.ecrits.difference(p.locaux).intersection(partagees).toList();
  }
}

/// Parcourt un corps et note les noms rencontrés.
class _Releve implements ASTVisitor<void> {
  final Map<String, List<Parameter>> parametres;
  final portee = PorteeNoms();
  _Releve(this.parametres);

  @override
  void visitProgram(ProgramNode node) {}
  @override
  void visitTypeDeclaration(TypeDeclarationNode node) {}
  @override
  void visitFunctionDeclaration(FunctionDeclarationNode node) {}
  @override
  void visitProcedureDeclaration(ProcedureDeclarationNode node) {}
  @override
  void visitLiteral(LiteralNode node) {}

  @override
  void visitVarDeclaration(VarDeclarationNode node) => portee.locaux.addAll(node.identifiers);

  @override
  void visitConstDeclaration(ConstDeclarationNode node) {
    portee.locaux.add(node.identifier);
    node.value.accept(this);
  }

  @override
  void visitArrayDeclaration(ArrayDeclarationNode node) {
    portee.locaux.addAll(node.identifiers);
    node.lowerBound.accept(this);
    node.upperBound.accept(this);
  }

  @override
  void visitBlock(BlockNode node) {
    for (final s in node.statements) {
      s.accept(this);
    }
  }

  @override
  void visitAssignment(AssignmentNode node) {
    portee.ecrits.add(node.identifier);
    node.value.accept(this);
  }

  // Modifier une case ne remplace pas le tableau : `global` est inutile.
  @override
  void visitArrayAssignment(ArrayAssignmentNode node) {
    portee.lus.add(node.identifier);
    node.index.accept(this);
    node.value.accept(this);
  }

  @override
  void visitIf(IfNode node) {
    node.condition.accept(this);
    node.thenBranch.accept(this);
    for (final e in node.elseIfs) {
      e.condition.accept(this);
      e.body.accept(this);
    }
    node.elseBranch?.accept(this);
  }

  @override
  void visitWhile(WhileNode node) {
    node.condition.accept(this);
    node.body.accept(this);
  }

  // L'interpréteur définit le compteur dans la portée en cours.
  @override
  void visitFor(ForNode node) {
    portee.locaux.add(node.identifier);
    node.startValue.accept(this);
    node.endValue.accept(this);
    node.step?.accept(this);
    node.body.accept(this);
  }

  @override
  void visitRepeat(RepeatNode node) {
    node.body.accept(this);
    node.condition.accept(this);
  }

  @override
  void visitSelon(SelonNode node) {
    for (final c in node.cases) {
      c.guard.accept(this);
      c.body.accept(this);
    }
    node.defaultBranch?.accept(this);
  }

  @override
  void visitCall(CallNode node) {
    final siens = parametres[node.callee];
    // t(i) s'analyse comme un appel, mais lit le tableau t.
    if (siens == null) portee.lus.add(node.callee);
    final saisie = const {'lire', 'saisir'}.contains(node.callee.toLowerCase());
    for (final (i, a) in node.arguments.indexed) {
      final sortie = saisie || (siens != null && i < siens.length && siens[i].mode != ParamMode.donnee);
      if (sortie && a is VariableNode) portee.ecrits.add(a.name.lexeme);
      a.accept(this);
    }
  }

  @override
  void visitReturn(ReturnNode node) => node.value?.accept(this);
  @override
  void visitExpressionStmt(ExpressionStmtNode node) => node.expression.accept(this);

  @override
  void visitBinary(BinaryNode node) {
    node.left.accept(this);
    node.right.accept(this);
  }

  @override
  void visitUnary(UnaryNode node) => node.right.accept(this);
  @override
  void visitVariable(VariableNode node) => portee.lus.add(node.name.lexeme);

  @override
  void visitArrayAccess(ArrayAccessNode node) {
    portee.lus.add(node.name.lexeme);
    node.index.accept(this);
  }
}
