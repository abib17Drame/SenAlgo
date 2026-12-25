import '../ast/ast.dart';
import 'environment.dart';

/// Suit ce que fait l'interpréteur, pour pouvoir le dessiner.
abstract class Observateur {
  void lectureTableau(String nom, int indice);

  /// Appelé juste avant l'écriture. [valeur] est absent pour une saisie.
  void ecriture(String nom, int? indice, ASTNode? valeur, Environment env);

  void condition(bool resultat);

  /// Un moment à montrer, en plus des instructions : retour en haut d'une
  /// boucle, condition de JUSQU'À, RETOURNER.
  Future<void> pause(int? ligne);

  /// Le compteur d'un POUR prend [valeur], ou la boucle se termine si null.
  void tour(String compteur, int? valeur);

  /// On entre dans un sous-programme, dont la première ligne est [ligne].
  Future<void> entreeAppel(String nom, Map<String, dynamic> parametres, int? ligne);

  /// On en sort. [retour] est absent pour une procédure.
  Future<void> sortieAppel(dynamic retour);
}
