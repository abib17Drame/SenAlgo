# SenAlgo

[![CI](https://github.com/abib17Drame/SenAlgo/actions/workflows/ci.yml/badge.svg)](https://github.com/abib17Drame/SenAlgo/actions/workflows/ci.yml)

Un environnement de développement pour l'**algorithmique en pseudocode français**

Écrire un algorithme sur une feuille ne dit pas s'il est juste. SenAlgo permet de le **taper**, de l'**exécuter**, de le **dérouler pas à pas** en regardant les variables changer, puis de le **traduire en Python** pour faire le pont avec un vrai langage de programmation.

```
ALGORITHME MonAlgo
VARIABLES
  a, b, s: entier
DEBUT
  a <- 5
  b <- 10
  s <- a + b
  ecrire("La somme de ", a, " et ", b, " est ", s, "\n")
FIN
```

Site de présentation : **https://senalgo.vercel.app**

## Fonctionnalités

- **16 leçons animées en 3D**, des variables à la récursivité, pour apprendre l'algorithmique depuis zéro ([détails](#apprendre)).
- **Éditeur** avec coloration syntaxique, autocomplétion (mots-clés du langage **et** noms que tu déclares), indentation automatique des blocs et retour à la ligne activable.
- **Diagnostics en direct** : les erreurs de syntaxe sont signalées pendant la frappe, avec le numéro de ligne, sans avoir à lancer le programme.
- **Vérification des types**, à deux niveaux : ce qui est certainement faux (`n : entier` recevant une chaîne, un `SI` dont la condition n'est pas booléenne) **empêche le programme de démarrer** ; ce qui est douteux mais défendable se contente d'un avertissement, y compris une variable lue avant d'avoir reçu une valeur. Le type déclaré est ensuite tenu à l'exécution, et toutes les erreurs s'affichent en français avec leur ligne.
- **Exécution** avec console interactive (`Lire` attend une saisie), interruptible à tout moment : une boucle infinie s'arrête d'un clic sur **Arrêter**. La sortie se copie dans le presse-papier d'un clic.
- **Débogueur pas à pas** : une instruction à la fois, ligne courante surlignée, explication de ce qui se passe, et panneau des variables mis à jour en direct. Mode automatique disponible, à vitesse réglable. Les **tableaux sont dessinés** : chaque valeur passe d'une case à l'autre et les indices glissent en dessous.
- **Traduction en Python**, pour transposer un algorithme connu vers un langage réel.
- **19 exemples** prêts à charger, du plus simple aux sous-programmes : procédure avec paramètre, fonction de saisie contrôlée, paramètres `résultat` et `donnée-résultat`.
- **Partage par lien** : le programme tient dans l'adresse, à copier ou à envoyer sur WhatsApp. Il s'ouvre dans le navigateur, sans compte, et ne passe par aucun serveur. Un programme trop long pour un lien s'envoie en fichier `.algo`.
- **Mode clair et mode sombre**, dans toute l'application. Le choix est retenu.
- **Mise à jour intégrée** sur Windows, Linux et Android : l'application cherche une nouvelle version une fois par jour au plus et propose de l'installer.
- **Ouverture et sauvegarde** de fichiers `.algo`, et **reprise automatique** : le programme en cours est retrouvé au lancement suivant, même après une fermeture brutale.

## Apprendre

Le chapeau de diplômé, en haut de l'écran, ouvre 16 leçons réparties en cinq
chapitres : *Les bases*, *Choisir*, *Répéter*, *Les tableaux* et *Les
sous-programmes*. Chacune se déroule en quatre temps :

1. **L'idée** : la notion en quelques phrases simples.
2. **Je regarde** : le programme se joue en 3D, avec une phrase par étape. On peut changer les valeurs et relancer.
3. **Je devine** : à toi de dire ce qui va se passer avant de le voir.
4. **J'essaie** : des exercices corrigés tout de suite, avec un indice en cas de blocage.

La progression est conservée sur l'appareil.

## Interface

L’interface s’adapte à votre écran : éditeur, console et variables côte à côte
sur ordinateur, navigation latérale sur tablette et onglets sur téléphone.
Les outils permettent d’ouvrir, de sauvegarder et de créer un fichier sur tous
les formats. L’éditeur propose une taille de texte réglable, l’annulation et le
rétablissement ; sur téléphone, une rangée de symboles facilite la saisie.

La bibliothèque d’exemples permet de rechercher un programme et de le lire avant
chargement. Les diagnostics s’ouvrent pour consulter les messages complets et
revenir au code. Un guide du langage est accessible dans les outils.

## Utiliser SenAlgo dans le navigateur

Ouvrez **https://abib17drame.github.io/SenAlgo/** sur ordinateur, tablette ou
mobile. Vous pouvez importer un fichier `.algo` et télécharger votre programme
sans installer l’application. Le programme en cours est conservé dans le
stockage local de ce navigateur.

Le site est mis à jour automatiquement depuis `main` par GitHub Actions.

## Installation

Les paquets prêts à l'emploi pour **Windows**, **Linux** et **Android** sont sur
la [page des versions](https://github.com/abib17Drame/SenAlgo/releases/latest).

### Depuis les sources

Il faut [Flutter](https://docs.flutter.dev/get-started/install) (développé avec la 3.41.9, Dart SDK `^3.10.1`).

```bash
git clone https://github.com/abib17Drame/SenAlgo.git
cd SenAlgo
flutter pub get
flutter run          # ou : flutter run -d linux / -d chrome
```

Plateformes configurées : **Linux**, **Windows**, **Android** et **Web**.

## Le langage

SenAlgo est volontairement **tolérant sur l'écriture** : accents facultatifs, casse indifférente, pluriels acceptés, et plusieurs notations pour un même symbole. L'idée est que ce que tu recopies de ton polycopié fonctionne.

### Structure d'un programme

```
ALGORITHME NomDeLAlgorithme
CONSTANTES
  PI = 3.14
VARIABLES
  x, y : entier
  nom : chaine
DEBUT
  ...
FIN
```

### Types

`entier` · `réel` · `booléen` · `caractère` · `chaîne` · `tableau`

Les variantes sans accent et au pluriel sont acceptées (`reel`, `booleens`, `chaines`…).

Un **caractère** s'écrit entre apostrophes et n'en contient qu'un seul, une **chaîne** entre guillemets doubles et en contient autant qu'on veut :

```
rep <- 'o'
nom <- "moussa"
```

Ce sont les guillemets qui décident du type, pas la longueur du texte. `c <- "o"` met une chaîne dans un caractère : ça tient, donc le programme tourne, mais un avertissement rappelle la bonne notation. L'inverse, `nom <- 'o'`, ne dit rien : un caractère est une chaîne d'une lettre, il n'y a rien à perdre.

Les caractères se comparent dans l'ordre ASCII, donc `'Z' < 'a'` est vrai.

### Instructions

| Construction | Écriture |
|---|---|
| Affectation | `x <- 5` (aussi `←`, `:=`, `->`) |
| Condition | `SI … ALORS … SINONSI … ALORS … SINON … FINSI`, ou `SI … ALORS` suivi d'une seule instruction sur la même ligne, sans `FINSI` |
| Boucle bornée | `POUR i ALLANT DE 1 à 10 [PAS 2] FAIRE … FINPOUR` |
| Boucle conditionnelle | `TANT QUE … FAIRE … FINTANTQUE` (aussi `FINTQ`) |
| Boucle à sortie | `REPETER … JUSQU'À …` (aussi `JUSQU'A`, `JUSQUÀ`, `JUSQUA`) |
| Sélection | `SELON expr FAIRE … FINSELON` |
| Affichage | `ecrire(…)`, `ecrireln(…)`, `afficher(…)` |
| Saisie | `lire(x)`, `saisir(x)` |

`Tant que` et `FinTant que` s'écrivent indifféremment en un ou deux mots.

`SELON` accepte à la fois des valeurs et des comparaisons enchaînées :

```
Selon montant Faire
  < 1000 : taux <- 10
  ≥ 1000 et < 3000 : taux <- 20
  Sinon taux <- 40
FinSelon
```

### Tableaux

```
VARIABLES
  t : TABLEAU[1..10] DE entier    { ou :  t(1:10) : tableau de entier }
DEBUT
  t[1] <- 42                       { ou :  t(1) <- 42 }
```

Les bornes sont libres : `TABLEAU[5..20]` est valide, l'indexation reste celle que tu as déclarée.

### Fonctions et procédures

Les trois statuts de paramètres sont implémentés : `donnée` (entrée, par défaut), `résultat` (sortie), `donnée-résultat` (entrée-sortie, passage par référence).

```
PROCEDURE Echanger(donnée-résultat a : entier, donnée-résultat b : entier)
VARIABLES tmp : entier
DEBUT
  tmp <- a
  a <- b
  b <- tmp
FIN

FONCTION Carre(n : entier) : entier
DEBUT
  RETOURNER n * n
FIN
```

Un tableau se passe en paramètre avec l'une ou l'autre notation des
déclarations, bornes comprises ou non :

```
FONCTION Somme(t : TABLEAU[1..3] DE entier) : entier
FONCTION Somme(t(1 : 3) : tableau d'entiers) : entier
FONCTION Somme(t : tableau de entier) : entier
```

Plusieurs paramètres partagent un statut et un type quand ils sont écrits
ensemble, et `résultat` accepte le pluriel :

```
PROCEDURE MinMax(donnée t(1 : 30) : tableau de réels, résultats mini, maxi : réel)
```

La récursivité fonctionne, jusqu'à 10 000 appels imbriqués ; au-delà,
l'exécution s'arrête en signalant une récursion sans doute infinie. Une fonction dont le corps ne contient aucun
`RETOURNER` est refusée avant l'exécution ; si elle sort par un chemin qui n'en
rencontre pas, l'exécution s'arrête avec un message plutôt que de rendre une
valeur vide.

Une **procédure ne renvoie rien** : elle s'appelle seule sur sa ligne. L'employer
dans un calcul ou dans un `ecrire` est refusé avant l'exécution.

### Opérateurs

- Arithmétiques : `+` `-` `*` `/` `DIV` (division entière) `MOD` (reste) `^` (puissance, ou `**`)
- Comparaison : `=` `≠` (ou `<>`, `!=`) `<` `≤` (ou `<=`) `>` `≥` (ou `>=`), sur les nombres, les caractères et les chaînes
- Logiques : `ET` `OU` `NON`

### Fonctions intégrées

`abs(x)` · `racine(x)` (alias `sqrt`) · `entier(x)`

### Commentaires

```
// commentaire sur une ligne
{ commentaire pouvant tenir sur plusieurs lignes }
```

## Architecture

```
lib/
  core/                    le langage, sans aucune dépendance à l'interface
    lexer/                 texte  ->  jetons
    parser/                jetons ->  arbre syntaxique
    ast/                   noeuds de l'arbre + visiteur
    analyzer/              vérification des types et des variables
    interpreter/           exécution de l'arbre
    trace/                 enregistrement des étapes, pour les animations
    transpiler/            génération de code Python
    partage/               programme <-> lien
    update/                lecture des versions publiées
  state/                   état de l'application (Riverpod)
  ui/
    screens/               écran principal
    apprendre/             leçons animées et moteur 3D
    widgets/               panneaux et composants réutilisables
    editor/                éditeur de code et indentation
    dialogs/               boîtes de dialogue
    examples/              programmes d'exemple
    services/              fichiers, sauvegarde automatique, mise à jour
website/                   site de présentation
```

L'interpréteur et le transpileur implémentent le **même visiteur** sur l'arbre syntaxique : ajouter un langage cible ne demande pas de toucher au reste.

## Tests

```bash
flutter test
flutter analyze     # doit rester à « No issues found! »
```

La couverture porte sur l'analyse lexicale, l'analyse syntaxique, l'analyse sémantique, l'exécution, la traduction Python, les leçons, le partage par lien, la mise à jour, la validité de chacun des 19 exemples, et l'absence de débordement d'affichage sur six tailles d'écran allant de 320×568 à 1920×1080.

Trois familles de tests méritent d'être signalées :

- **Traduction Python vérifiée par exécution.** Chaque programme est exécuté par l'interpréteur SenAlgo *et* par `python3` ; les deux sorties doivent coïncider au caractère près. Les 19 exemples y passent tous, avec de vraies saisies. Une traduction plausible mais fausse est ainsi repérée sur tous les programmes testés.
- **Absence de faux positifs.** Les 19 exemples doivent produire zéro avertissement sémantique. Un analyseur qui crie au loup sur du code correct est pire qu'une absence d'analyse : il apprend à ignorer les avertissements, et depuis que les erreurs bloquent l'exécution, un seul faux positif empêcherait carrément de travailler.
- **Le refus d'exécuter est vérifié par son effet.** Le programme fautif du test affiche quelque chose *avant* la ligne en faute : si le blocage cessait de fonctionner, cet affichage apparaîtrait. Un test qui se contenterait de chercher le message « Exécution refusée » passerait encore.

## Contribuer

Les règles du projet (version de Flutter attendue, fichiers générés à ne pas
committer, conventions de code et de messages) tiennent en une page :
[CONTRIBUTING.md](CONTRIBUTING.md).

## Limites connues

- **`Fin` ne peut pas servir de nom de variable.** Le mot ferme un bloc, l'accepter comme variable rendrait la fin des sous-programmes indécidable. Le message le dit et propose un autre nom.
- **Types personnalisés non implémentés.** `Type`, `Structure` et `Enregistrement` sont reconnus par l'analyseur lexical mais lèvent une erreur explicite plutôt que d'être ignorés en silence.
- **Traduction Python** : un tableau dont la borne inférieure ne peut pas être déterminée à la déclaration (paramètre sans bornes explicites) est supposé indexé à partir de 0.
- **Traduction Python** : un indice trop petit, comme `t[0]` sur `TABLEAU[1..3]`, est refusé par SenAlgo, mais Python lit alors la case en partant de la fin.
- **Traduction Python** : Python limite la récursion à environ 1 000 appels imbriqués, SenAlgo à 10 000.
- **Traduction Python** : un booléen affiché s'écrit `true` dans SenAlgo et `True` en Python.

## Licence

SenAlgo est distribué sous licence [MIT](LICENSE) : tu peux l'utiliser, le
modifier et le redistribuer, à condition de conserver la mention de copyright.

Les polices embarquées gardent leur propre licence, la SIL Open Font License :
[Inter](assets/fonts/Inter-OFL.txt) et [Fira Code](assets/fonts/FiraCode-OFL.txt).
