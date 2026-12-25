import 'package:flutter/material.dart';

import 'lecons.dart';

/// Toutes les leçons, dans l'ordre du cours d'initiation.
const kLecons = <Lecon>[
  Lecon(
    id: 'variables',
    chapitre: 'Les bases',
    titre: 'Les variables',
    resume: 'Des boîtes pour ranger des valeurs',
    icone: Icons.inventory_2_outlined,
    decor: Decor.boites,
    idee: [
      'Une variable, c’est une boîte avec un nom écrit dessus.',
      'Dans la boîte, on range une seule valeur à la fois.',
      'La flèche ← veut dire « range dans » : a ← 4 range 4 dans la boîte a.',
    ],
    attention: 'Quand on range une nouvelle valeur, l’ancienne disparaît.',
    source: '''ALGORITHME Boites
VARIABLES
  a, b : entier
DEBUT
  a <- {{a}}
  b <- a + 3
  a <- b * 2
  b <- b + 1
FIN''',
    reglage: Reglage('a', 'Première valeur de a', min: 1, max: 9, depart: 4),
    defis: [
      Defi(
        consigne: 'La boîte prix contient déjà une valeur. Ajoute 50 à cette valeur.',
        depart: '''ALGORITHME Prix
VARIABLES
  prix : entier
DEBUT
  Saisir prix
  // Ajoute 50 à prix ici

  Afficher prix
FIN''',
        indice: 'Prends la valeur de prix, ajoute 50, et range le résultat dans prix : prix <- prix + 50',
        solution: '''ALGORITHME Prix
VARIABLES
  prix : entier
DEBUT
  Saisir prix
  prix <- prix + 50
  Afficher prix
FIN''',
        essais: [Essai(['100'], '150'), Essai(['25'], '75')],
      ),
      Defi(
        consigne: 'Échange les valeurs de a et de b. Une troisième boîte, c, est là pour t’aider.',
        depart: '''ALGORITHME Echange
VARIABLES
  a, b, c : entier
DEBUT
  Saisir a
  Saisir b
  // Échange a et b ici

  Afficher a, " ", b
FIN''',
        indice: 'Si tu fais a <- b tout de suite, la valeur de a est perdue. Mets-la d’abord à l’abri dans c.',
        solution: '''ALGORITHME Echange
VARIABLES
  a, b, c : entier
DEBUT
  Saisir a
  Saisir b
  c <- a
  a <- b
  b <- c
  Afficher a, " ", b
FIN''',
        essais: [Essai(['4', '9'], '9 4'), Essai(['1', '7'], '7 1')],
      ),
    ],
  ),
  Lecon(
    id: 'saisir',
    chapitre: 'Les bases',
    titre: 'Saisir et afficher',
    resume: 'Parler avec celui qui utilise le programme',
    icone: Icons.keyboard_alt_outlined,
    decor: Decor.boites,
    idee: [
      'Saisir : le programme attend qu’on tape une valeur, puis la range dans une boîte.',
      'Afficher : le programme écrit quelque chose à l’écran.',
      'Presque tous les programmes font : je saisis, je calcule, j’affiche.',
    ],
    attention: 'Afficher "d" écrit la lettre d. Afficher d, sans guillemets, écrit ce qu’il y a dans la boîte d.',
    source: '''ALGORITHME Double
VARIABLES
  n, d : entier
DEBUT
  Afficher "Donne un nombre"
  Saisir n
  d <- n * 2
  Afficher "Son double est ", d
FIN''',
    entrees: ['{{n}}'],
    reglage: Reglage('n', 'Ce qu’on tape au clavier', min: 0, max: 20, depart: 6),
    defis: [
      Defi(
        consigne: 'Saisis deux nombres et affiche leur somme.',
        depart: '''ALGORITHME Somme
VARIABLES
  a, b : entier
DEBUT
  Saisir a
  Saisir b
  Afficher "a + b"
FIN''',
        indice: 'Entre guillemets, a + b est juste un texte. Enlève les guillemets pour que le calcul se fasse.',
        solution: '''ALGORITHME Somme
VARIABLES
  a, b : entier
DEBUT
  Saisir a
  Saisir b
  Afficher a + b
FIN''',
        essais: [Essai(['3', '4'], '7'), Essai(['10', '25'], '35')],
      ),
      Defi(
        consigne: 'Saisis trois notes et affiche leur moyenne.',
        depart: '''ALGORITHME Moyenne
VARIABLES
  a, b, c, m : reel
DEBUT
  Saisir a
  Saisir b
  Saisir c
  m <- a + b + c / 3
  Afficher m
FIN''',
        indice: 'La division passe avant les additions. Mets la somme entre parenthèses : (a + b + c) / 3',
        solution: '''ALGORITHME Moyenne
VARIABLES
  a, b, c, m : reel
DEBUT
  Saisir a
  Saisir b
  Saisir c
  m <- (a + b + c) / 3
  Afficher m
FIN''',
        essais: [Essai(['10', '12', '14'], '12.0'), Essai(['9', '9', '15'], '11.0')],
      ),
    ],
  ),
  Lecon(
    id: 'si',
    chapitre: 'Choisir',
    titre: 'SI … SINON',
    resume: 'Choisir entre deux chemins',
    icone: Icons.alt_route_rounded,
    decor: Decor.chemins,
    chemins: ['VRAI : ALORS', 'FAUX : SINON'],
    idee: [
      'Parfois, le programme doit choisir entre deux chemins.',
      'Il pose une question dont la réponse est VRAI ou FAUX.',
      'VRAI : il prend le chemin ALORS. FAUX : il prend le chemin SINON.',
    ],
    attention: 'Un seul des deux chemins est pris, jamais les deux.',
    source: '''ALGORITHME Signe
VARIABLES
  n : entier
DEBUT
  n <- {{n}}
  SI n > 0 ALORS
    Afficher "positif"
  SINON
    Afficher "négatif ou nul"
  FINSI
FIN''',
    reglage: Reglage('n', 'Valeur de n', min: -5, max: 5, depart: 3),
    defis: [
      Defi(
        consigne: 'Affiche « majeur » si l’âge est au moins 18. Sinon, affiche « mineur ».',
        depart: '''ALGORITHME Majorite
VARIABLES
  age : entier
DEBUT
  Saisir age
  SI age > 100 ALORS
    Afficher "majeur"
  SINON
    Afficher "mineur"
  FINSI
FIN''',
        indice: 'Seule la question est fausse. « Au moins 18 » s’écrit : age >= 18',
        solution: '''ALGORITHME Majorite
VARIABLES
  age : entier
DEBUT
  Saisir age
  SI age >= 18 ALORS
    Afficher "majeur"
  SINON
    Afficher "mineur"
  FINSI
FIN''',
        essais: [Essai(['20'], 'majeur'), Essai(['12'], 'mineur'), Essai(['18'], 'majeur')],
      ),
      Defi(
        consigne: 'Affiche le plus grand des deux nombres.',
        depart: '''ALGORITHME PlusGrand
VARIABLES
  a, b : entier
DEBUT
  Saisir a
  Saisir b
  // Compare a et b ici

FIN''',
        indice: 'Pose la question a > b. Si c’est vrai, affiche a. Sinon, affiche b.',
        solution: '''ALGORITHME PlusGrand
VARIABLES
  a, b : entier
DEBUT
  Saisir a
  Saisir b
  SI a > b ALORS
    Afficher a
  SINON
    Afficher b
  FINSI
FIN''',
        essais: [Essai(['3', '8'], '8'), Essai(['10', '2'], '10'), Essai(['5', '5'], '5')],
      ),
    ],
  ),
  Lecon(
    id: 'selon',
    chapitre: 'Choisir',
    titre: 'SELON',
    resume: 'Choisir entre plusieurs chemins',
    icone: Icons.traffic_outlined,
    decor: Decor.chemins,
    chemins: ['1 : vert', '2 : orange', 'SINON : rouge'],
    idee: [
      'SI donne deux chemins. SELON en donne autant qu’on veut.',
      'Le programme regarde la valeur, puis prend le chemin qui porte cette valeur.',
      'Si aucun chemin ne correspond, il prend SINON.',
    ],
    attention: 'Dès qu’un chemin correspond, les autres ne sont plus regardés.',
    source: '''ALGORITHME Feu
VARIABLES
  feu : entier
DEBUT
  feu <- {{feu}}
  SELON feu FAIRE
    1 : Afficher "passe"
    2 : Afficher "ralentis"
    SINON Afficher "arrête-toi"
  FINSELON
FIN''',
    reglage: Reglage('feu', 'Valeur de feu', min: 1, max: 4, depart: 2),
    defis: [
      Defi(
        consigne: 'Il manque le cas 3 : affiche « mercredi ».',
        depart: '''ALGORITHME Jour
VARIABLES
  j : entier
DEBUT
  Saisir j
  SELON j FAIRE
    1 : Afficher "lundi"
    2 : Afficher "mardi"
    SINON Afficher "autre jour"
  FINSELON
FIN''',
        indice: 'Ajoute une ligne sous mardi, sur le même modèle : 3 : Afficher "mercredi"',
        solution: '''ALGORITHME Jour
VARIABLES
  j : entier
DEBUT
  Saisir j
  SELON j FAIRE
    1 : Afficher "lundi"
    2 : Afficher "mardi"
    3 : Afficher "mercredi"
    SINON Afficher "autre jour"
  FINSELON
FIN''',
        essais: [Essai(['3'], 'mercredi'), Essai(['1'], 'lundi'), Essai(['6'], 'autre jour')],
      ),
      Defi(
        consigne: 'Affiche « échec » sous 10, « passable » de 10 à 13, et « bien » à partir de 14.',
        depart: '''ALGORITHME Mention
VARIABLES
  note : entier
DEBUT
  Saisir note
  SELON note FAIRE
    < 10 : Afficher "échec"
    SINON Afficher "bien"
  FINSELON
FIN''',
        indice: 'Un cas peut être une comparaison. Après « échec », ajoute : < 14 : Afficher "passable"',
        solution: '''ALGORITHME Mention
VARIABLES
  note : entier
DEBUT
  Saisir note
  SELON note FAIRE
    < 10 : Afficher "échec"
    < 14 : Afficher "passable"
    SINON Afficher "bien"
  FINSELON
FIN''',
        essais: [Essai(['8'], 'échec'), Essai(['10'], 'passable'), Essai(['13'], 'passable'), Essai(['14'], 'bien')],
      ),
    ],
  ),
  Lecon(
    id: 'pour',
    chapitre: 'Répéter',
    titre: 'La boucle POUR',
    resume: 'Refaire un nombre de fois connu',
    icone: Icons.loop_rounded,
    decor: Decor.circuit,
    idee: [
      'Une boucle répète les mêmes lignes, comme une bille qui fait des tours de circuit.',
      'Le compteur i dit à quel tour on est : 1, puis 2, puis 3…',
      'Après le dernier tour, on sort du circuit et le programme continue.',
    ],
    attention: 'Avec POUR, on sait dès le départ combien de tours on va faire.',
    source: '''ALGORITHME Somme
VARIABLES
  i, s : entier
DEBUT
  s <- 0
  POUR i DE 1 À {{n}} FAIRE
    s <- s + i
  FINPOUR
  Afficher "Total : ", s
FIN''',
    reglage: Reglage('n', 'Nombre de tours', min: 1, max: 6, depart: 3),
    defis: [
      Defi(
        consigne: 'Ce programme affiche 2 étoiles. Fais-lui en afficher 5.',
        depart: '''ALGORITHME Etoiles
VARIABLES
  i : entier
DEBUT
  POUR i DE 1 À 2 FAIRE
    ecrire("*")
  FINPOUR
FIN''',
        indice: 'Une étoile par tour : il faut donc 5 tours.',
        solution: '''ALGORITHME Etoiles
VARIABLES
  i : entier
DEBUT
  POUR i DE 1 À 5 FAIRE
    ecrire("*")
  FINPOUR
FIN''',
        essais: [Essai([], '*****')],
      ),
      Defi(
        consigne: 'Multiplie tous les nombres de 1 à n. Pour n = 4 : 1 × 2 × 3 × 4 = 24.',
        depart: '''ALGORITHME Produit
VARIABLES
  i, n, p : entier
DEBUT
  Saisir n
  p <- 1
  // Fais la boucle ici

  Afficher p
FIN''',
        indice: 'À chaque tour, p <- p * i. La boucle va de 1 à n.',
        solution: '''ALGORITHME Produit
VARIABLES
  i, n, p : entier
DEBUT
  Saisir n
  p <- 1
  POUR i DE 1 À n FAIRE
    p <- p * i
  FINPOUR
  Afficher p
FIN''',
        essais: [Essai(['4'], '24'), Essai(['1'], '1'), Essai(['6'], '720')],
      ),
    ],
  ),
  Lecon(
    id: 'tantque',
    chapitre: 'Répéter',
    titre: 'La boucle TANT QUE',
    resume: 'Refaire tant que c’est nécessaire',
    icone: Icons.savings_outlined,
    decor: Decor.circuit,
    idee: [
      'Parfois, on ne sait pas d’avance combien de tours il faut.',
      'Avant chaque tour, le programme pose une question. VRAI : il fait un tour. FAUX : il sort.',
      'Ici, on met 3 pièces par jour dans une tirelire, tant qu’on n’a pas assez.',
    ],
    attention: 'Quelque chose doit changer dans la boucle. Sinon la réponse reste VRAI et on tourne sans fin.',
    source: '''ALGORITHME Tirelire
VARIABLES
  argent, jours : entier
DEBUT
  argent <- 0
  jours <- 0
  TANTQUE argent < {{but}} FAIRE
    argent <- argent + 3
    jours <- jours + 1
  FINTANTQUE
  Afficher "Jours : ", jours
FIN''',
    reglage: Reglage('but', 'Somme à atteindre', min: 0, max: 12, depart: 7),
    defis: [
      Defi(
        consigne: 'Ce programme ne s’arrête jamais. Corrige-le pour qu’il compte de n jusqu’à 1.',
        depart: '''ALGORITHME Descente
VARIABLES
  n : entier
DEBUT
  Saisir n
  TANTQUE n > 0 FAIRE
    ecrire(n, " ")
  FINTANTQUE
FIN''',
        indice: 'Dans la boucle, n ne change jamais. Ajoute n <- n - 1 après l’affichage.',
        solution: '''ALGORITHME Descente
VARIABLES
  n : entier
DEBUT
  Saisir n
  TANTQUE n > 0 FAIRE
    ecrire(n, " ")
    n <- n - 1
  FINTANTQUE
FIN''',
        essais: [Essai(['4'], '4 3 2 1'), Essai(['2'], '2 1')],
      ),
      Defi(
        consigne: 'Additionne les nombres tapés. Quand on tape 0, arrête et affiche le total.',
        depart: '''ALGORITHME Total
VARIABLES
  x, total : entier
DEBUT
  total <- 0
  Saisir x
  // Écris la boucle ici

  Afficher total
FIN''',
        indice: 'Tant que x est différent de 0 (x <> 0) : ajoute x au total, puis saisis le x suivant.',
        solution: '''ALGORITHME Total
VARIABLES
  x, total : entier
DEBUT
  total <- 0
  Saisir x
  TANTQUE x <> 0 FAIRE
    total <- total + x
    Saisir x
  FINTANTQUE
  Afficher total
FIN''',
        essais: [Essai(['5', '8', '2', '0'], '15'), Essai(['0'], '0')],
      ),
    ],
  ),
  Lecon(
    id: 'repeter',
    chapitre: 'Répéter',
    titre: 'RÉPÉTER … JUSQU’À',
    resume: 'Faire d’abord, vérifier ensuite',
    icone: Icons.replay_circle_filled_outlined,
    decor: Decor.circuit,
    idee: [
      'RÉPÉTER fait d’abord un tour. La question vient à la fin.',
      'FAUX : on refait un tour. VRAI : on s’arrête.',
      'C’est pratique pour redemander une valeur jusqu’à ce qu’elle soit bonne.',
    ],
    attention: 'On fait toujours au moins un tour. Et c’est VRAI qui arrête, l’inverse de TANT QUE.',
    source: '''ALGORITHME Rebours
VARIABLES
  n : entier
DEBUT
  n <- {{n}}
  REPETER
    ecrire(n, " ")
    n <- n - 1
  JUSQU'À n <= 0
  Afficher "Partez !"
FIN''',
    reglage: Reglage('n', 'Départ du compte à rebours', min: 0, max: 5, depart: 3),
    defis: [
      Defi(
        consigne: 'Redemande un nombre jusqu’à ce qu’il soit entre 1 et 3, puis affiche-le.',
        depart: '''ALGORITHME Controle
VARIABLES
  n : entier
DEBUT
  REPETER
    Saisir n
  JUSQU'À n >= 1
  Afficher n
FIN''',
        indice: 'Il manque la limite du haut. Il faut les deux à la fois : n >= 1 ET n <= 3',
        solution: '''ALGORITHME Controle
VARIABLES
  n : entier
DEBUT
  REPETER
    Saisir n
  JUSQU'À n >= 1 ET n <= 3
  Afficher n
FIN''',
        essais: [Essai(['8', '0', '2'], '2'), Essai(['3'], '3')],
      ),
      Defi(
        consigne: 'Compte combien d’essais il faut pour taper le nombre secret, 7.',
        depart: '''ALGORITHME Secret
VARIABLES
  n, essais : entier
DEBUT
  essais <- 0
  REPETER
    Saisir n
    // Compte l'essai ici

  JUSQU'À n = 7
  Afficher essais
FIN''',
        indice: 'À chaque tour, ajoute 1 au compteur : essais <- essais + 1',
        solution: '''ALGORITHME Secret
VARIABLES
  n, essais : entier
DEBUT
  essais <- 0
  REPETER
    Saisir n
    essais <- essais + 1
  JUSQU'À n = 7
  Afficher essais
FIN''',
        essais: [Essai(['3', '9', '7'], '3'), Essai(['7'], '1')],
      ),
    ],
  ),
  Lecon(
    id: 'imbriquees',
    chapitre: 'Répéter',
    titre: 'Une boucle dans une boucle',
    resume: 'Dessiner un escalier d’étoiles',
    icone: Icons.stairs_outlined,
    decor: Decor.boites,
    idee: [
      'On peut mettre une boucle à l’intérieur d’une autre.',
      'Pour chaque tour de la grande, la petite fait tous ses tours.',
      'C’est comme une montre : l’aiguille des minutes fait un tour complet à chaque heure.',
    ],
    attention: 'Chaque boucle a son propre compteur : ici i pour les lignes et j pour les étoiles.',
    source: '''ALGORITHME Escalier
VARIABLES
  i, j : entier
DEBUT
  POUR i DE 1 À {{n}} FAIRE
    POUR j DE 1 À i FAIRE
      ecrire("*")
    FINPOUR
    ecrire("\\n")
  FINPOUR
FIN''',
    reglage: Reglage('n', 'Nombre de lignes', min: 1, max: 4, depart: 2),
    defis: [
      Defi(
        consigne: 'Dessine un rectangle : 3 lignes de 5 étoiles.',
        depart: '''ALGORITHME Rectangle
VARIABLES
  i, j : entier
DEBUT
  POUR i DE 1 À 3 FAIRE
    POUR j DE 1 À i FAIRE
      ecrire("*")
    FINPOUR
    ecrire("\\n")
  FINPOUR
FIN''',
        indice: 'Chaque ligne doit avoir 5 étoiles, quel que soit i. Change la fin de la petite boucle.',
        solution: '''ALGORITHME Rectangle
VARIABLES
  i, j : entier
DEBUT
  POUR i DE 1 À 3 FAIRE
    POUR j DE 1 À 5 FAIRE
      ecrire("*")
    FINPOUR
    ecrire("\\n")
  FINPOUR
FIN''',
        essais: [Essai([], '***** ***** *****')],
      ),
      Defi(
        consigne: 'Compte combien de fois on passe dans la petite boucle, et affiche ce nombre.',
        depart: '''ALGORITHME Compte
VARIABLES
  i, j, n, c : entier
DEBUT
  Saisir n
  c <- 0
  POUR i DE 1 À n FAIRE
    POUR j DE 1 À n FAIRE
      // Compte ici

    FINPOUR
  FINPOUR
  Afficher c
FIN''',
        indice: 'À chaque passage, c <- c + 1. Pour n = 3, tu dois trouver 3 × 3 = 9.',
        solution: '''ALGORITHME Compte
VARIABLES
  i, j, n, c : entier
DEBUT
  Saisir n
  c <- 0
  POUR i DE 1 À n FAIRE
    POUR j DE 1 À n FAIRE
      c <- c + 1
    FINPOUR
  FINPOUR
  Afficher c
FIN''',
        essais: [Essai(['3'], '9'), Essai(['5'], '25')],
      ),
    ],
  ),
  Lecon(
    id: 'tableaux',
    chapitre: 'Les tableaux',
    titre: 'Les tableaux',
    resume: 'Des cases numérotées',
    icone: Icons.view_column_outlined,
    decor: Decor.tableau,
    curseurs: ['i'],
    idee: [
      'Un tableau, c’est une rangée de cases qui portent le même nom.',
      'Chaque case a un numéro, qu’on appelle l’indice : t[1], t[2], t[3]…',
      'On peut mettre une variable entre les crochets : si i vaut 3, t[i] est la case 3.',
    ],
    attention: 'Ne confonds pas i, le numéro de la case, et t[i], ce qu’il y a dedans.',
    source: '''ALGORITHME Cases
VARIABLES
  i : entier
  t : tableau[1..5] de entier
DEBUT
  t[1] <- 8
  t[2] <- 3
  i <- 3
  t[i] <- {{v}}
  i <- i + 1
  t[i] <- t[1] + t[2]
  t[5] <- t[i] - 5
FIN''',
    reglage: Reglage('v', 'Valeur rangée dans la case 3', min: 1, max: 9, depart: 5),
    defis: [
      Defi(
        consigne: 'Affiche ce que contient la case numéro i.',
        depart: '''ALGORITHME Lecture
VARIABLES
  i : entier
  t : tableau[1..4] de entier
DEBUT
  t[1] <- 12
  t[2] <- 45
  t[3] <- 7
  t[4] <- 30
  Saisir i
  Afficher i
FIN''',
        indice: 'i est le numéro de la case. Son contenu s’écrit t[i].',
        solution: '''ALGORITHME Lecture
VARIABLES
  i : entier
  t : tableau[1..4] de entier
DEBUT
  t[1] <- 12
  t[2] <- 45
  t[3] <- 7
  t[4] <- 30
  Saisir i
  Afficher t[i]
FIN''',
        essais: [Essai(['2'], '45'), Essai(['4'], '30')],
      ),
      Defi(
        consigne: 'Remplis les 5 cases avec leur numéro multiplié par 10 : 10, 20, 30, 40, 50.',
        depart: '''ALGORITHME Dizaines
VARIABLES
  i : entier
  t : tableau[1..5] de entier
DEBUT
  POUR i DE 1 À 5 FAIRE
    t[i] <- i
  FINPOUR
  Afficher t[1], " ", t[3], " ", t[5]
FIN''',
        indice: 'Dans la boucle, la case i doit recevoir i * 10.',
        solution: '''ALGORITHME Dizaines
VARIABLES
  i : entier
  t : tableau[1..5] de entier
DEBUT
  POUR i DE 1 À 5 FAIRE
    t[i] <- i * 10
  FINPOUR
  Afficher t[1], " ", t[3], " ", t[5]
FIN''',
        essais: [Essai([], '10 30 50')],
      ),
    ],
  ),
  Lecon(
    id: 'parcours',
    chapitre: 'Les tableaux',
    titre: 'Parcourir un tableau',
    resume: 'Passer sur chaque case',
    icone: Icons.directions_walk_rounded,
    decor: Decor.tableau,
    curseurs: ['i'],
    ligneCachee: 6,
    idee: [
      'Pour visiter toutes les cases, on utilise une boucle POUR.',
      'Le compteur i sert de numéro de case : il avance d’une case à chaque tour.',
      'Ici, on ramasse chaque valeur pour faire le total dans s.',
    ],
    attention: 'Le total doit partir de 0 avant la boucle, sinon il contient n’importe quoi.',
    source: '''ALGORITHME Total
VARIABLES
  i, s : entier
  t : tableau[1..5] de entier
DEBUT
  t[1] <- 4 t[2] <- 7 t[3] <- {{v}} t[4] <- 2 t[5] <- 6
  s <- 0
  POUR i DE 1 À 5 FAIRE
    s <- s + t[i]
  FINPOUR
  Afficher "Total : ", s
FIN''',
    reglage: Reglage('v', 'Valeur de la case 3', min: 1, max: 9, depart: 5),
    defis: [
      Defi(
        consigne: 'Compte combien de notes sont au moins égales à 10.',
        depart: '''ALGORITHME Admis
VARIABLES
  i, c : entier
  t : tableau[1..4] de entier
DEBUT
  POUR i DE 1 À 4 FAIRE
    Saisir t[i]
  FINPOUR
  c <- 0
  // Parcours le tableau ici

  Afficher c
FIN''',
        indice: 'Fais une boucle de 1 à 4. Dedans : SI t[i] >= 10 ALORS c <- c + 1 FINSI',
        solution: '''ALGORITHME Admis
VARIABLES
  i, c : entier
  t : tableau[1..4] de entier
DEBUT
  POUR i DE 1 À 4 FAIRE
    Saisir t[i]
  FINPOUR
  c <- 0
  POUR i DE 1 À 4 FAIRE
    SI t[i] >= 10 ALORS
      c <- c + 1
    FINSI
  FINPOUR
  Afficher c
FIN''',
        essais: [Essai(['8', '12', '10', '5'], '2'), Essai(['1', '2', '3', '4'], '0')],
      ),
      Defi(
        consigne: 'Affiche le tableau à l’envers, de la dernière case à la première.',
        depart: '''ALGORITHME Envers
VARIABLES
  i : entier
  t : tableau[1..4] de entier
DEBUT
  POUR i DE 1 À 4 FAIRE
    Saisir t[i]
  FINPOUR
  POUR i DE 1 À 4 FAIRE
    ecrire(t[i], " ")
  FINPOUR
FIN''',
        indice: 'Au tour i, il faut lire la case 5 - i : 4, puis 3, puis 2, puis 1.',
        solution: '''ALGORITHME Envers
VARIABLES
  i : entier
  t : tableau[1..4] de entier
DEBUT
  POUR i DE 1 À 4 FAIRE
    Saisir t[i]
  FINPOUR
  POUR i DE 1 À 4 FAIRE
    ecrire(t[5 - i], " ")
  FINPOUR
FIN''',
        essais: [Essai(['1', '2', '3', '4'], '4 3 2 1'), Essai(['9', '5', '7', '6'], '6 7 5 9')],
      ),
    ],
  ),
  Lecon(
    id: 'maximum',
    chapitre: 'Les tableaux',
    titre: 'Trouver le plus grand',
    resume: 'Garder le champion en main',
    icone: Icons.emoji_events_outlined,
    decor: Decor.tableau,
    curseurs: ['i'],
    ligneCachee: 6,
    idee: [
      'On commence par dire que la première case est la plus grande.',
      'Puis on regarde les autres cases, une par une.',
      'Si on en trouve une plus grande, elle prend la place du champion.',
    ],
    attention: 'Ne pars pas de max ← 0 : avec des nombres négatifs, la réponse serait fausse.',
    source: '''ALGORITHME Champion
VARIABLES
  i, max : entier
  t : tableau[1..5] de entier
DEBUT
  t[1] <- 4 t[2] <- 7 t[3] <- {{v}} t[4] <- 2 t[5] <- 6
  max <- t[1]
  POUR i DE 2 À 5 FAIRE
    SI t[i] > max ALORS
      max <- t[i]
    FINSI
  FINPOUR
  Afficher "Le plus grand : ", max
FIN''',
    reglage: Reglage('v', 'Valeur de la case 3', min: 1, max: 9, depart: 9),
    defis: [
      Defi(
        consigne: 'Transforme ce programme pour qu’il trouve le plus petit.',
        depart: '''ALGORITHME PlusPetit
VARIABLES
  i, min : entier
  t : tableau[1..4] de entier
DEBUT
  POUR i DE 1 À 4 FAIRE
    Saisir t[i]
  FINPOUR
  min <- t[1]
  POUR i DE 2 À 4 FAIRE
    SI t[i] > min ALORS
      min <- t[i]
    FINSI
  FINPOUR
  Afficher min
FIN''',
        indice: 'Un nouveau plus petit est inférieur à min. Il suffit de retourner le signe.',
        solution: '''ALGORITHME PlusPetit
VARIABLES
  i, min : entier
  t : tableau[1..4] de entier
DEBUT
  POUR i DE 1 À 4 FAIRE
    Saisir t[i]
  FINPOUR
  min <- t[1]
  POUR i DE 2 À 4 FAIRE
    SI t[i] < min ALORS
      min <- t[i]
    FINSI
  FINPOUR
  Afficher min
FIN''',
        essais: [Essai(['5', '2', '8', '3'], '2'), Essai(['-1', '4', '-6', '0'], '-6')],
      ),
      Defi(
        consigne: 'Affiche le numéro de la case où se trouve le plus grand.',
        depart: '''ALGORITHME Position
VARIABLES
  i, p : entier
  t : tableau[1..4] de entier
DEBUT
  POUR i DE 1 À 4 FAIRE
    Saisir t[i]
  FINPOUR
  p <- 1
  // Cherche la position du plus grand ici

  Afficher p
FIN''',
        indice: 'p garde un numéro de case. Compare t[i] avec t[p]. Si t[i] est plus grand, p <- i.',
        solution: '''ALGORITHME Position
VARIABLES
  i, p : entier
  t : tableau[1..4] de entier
DEBUT
  POUR i DE 1 À 4 FAIRE
    Saisir t[i]
  FINPOUR
  p <- 1
  POUR i DE 2 À 4 FAIRE
    SI t[i] > t[p] ALORS
      p <- i
    FINSI
  FINPOUR
  Afficher p
FIN''',
        essais: [Essai(['5', '2', '8', '3'], '3'), Essai(['9', '4', '6', '0'], '1')],
      ),
    ],
  ),
  Lecon(
    id: 'recherche',
    chapitre: 'Les tableaux',
    titre: 'Chercher une valeur',
    resume: 'S’arrêter dès qu’on a trouvé',
    icone: Icons.search_rounded,
    decor: Decor.tableau,
    curseurs: ['i'],
    ligneCachee: 6,
    idee: [
      'On ouvre les cases une par une, en partant de la première.',
      'Tant que ce n’est pas la bonne, on passe à la suivante.',
      'À la fin, on vérifie : est-ce qu’on a trouvé, ou est-ce qu’il n’y a plus de cases ?',
    ],
    attention: 'Il faut aussi s’arrêter à la dernière case, sinon on sort du tableau.',
    source: '''ALGORITHME Recherche
VARIABLES
  i, x : entier
  t : tableau[1..5] de entier
DEBUT
  t[1] <- 4 t[2] <- 7 t[3] <- 1 t[4] <- 9 t[5] <- 6
  x <- {{x}}
  i <- 1
  TANTQUE i < 5 ET t[i] <> x FAIRE
    i <- i + 1
  FINTANTQUE
  SI t[i] = x ALORS
    Afficher "Trouvé, case ", i
  SINON
    Afficher "Pas trouvé"
  FINSI
FIN''',
    reglage: Reglage('x', 'Valeur cherchée', min: 1, max: 9, depart: 1),
    defis: [
      Defi(
        consigne: 'Compte combien de fois x apparaît dans le tableau.',
        depart: '''ALGORITHME Occurrences
VARIABLES
  i, x, c : entier
  t : tableau[1..5] de entier
DEBUT
  t[1] <- 4 t[2] <- 7 t[3] <- 4 t[4] <- 9 t[5] <- 4
  Saisir x
  c <- 0
  // Parcours tout le tableau ici

  Afficher c
FIN''',
        indice: 'Ici, on ne s’arrête pas au premier trouvé : prends une boucle POUR de 1 à 5.',
        solution: '''ALGORITHME Occurrences
VARIABLES
  i, x, c : entier
  t : tableau[1..5] de entier
DEBUT
  t[1] <- 4 t[2] <- 7 t[3] <- 4 t[4] <- 9 t[5] <- 4
  Saisir x
  c <- 0
  POUR i DE 1 À 5 FAIRE
    SI t[i] = x ALORS
      c <- c + 1
    FINSI
  FINPOUR
  Afficher c
FIN''',
        essais: [Essai(['4'], '3'), Essai(['9'], '1'), Essai(['2'], '0')],
      ),
      Defi(
        consigne: 'Affiche « oui » si x est dans le tableau, « non » sinon. Une seule réponse !',
        depart: '''ALGORITHME Present
VARIABLES
  i, x : entier
  trouve : booleen
  t : tableau[1..4] de entier
DEBUT
  t[1] <- 4 t[2] <- 7 t[3] <- 1 t[4] <- 9
  Saisir x
  trouve <- faux
  POUR i DE 1 À 4 FAIRE
    // Mets trouve à vrai si la case contient x

  FINPOUR
  SI trouve ALORS
    Afficher "oui"
  SINON
    Afficher "non"
  FINSI
FIN''',
        indice: 'Dans la boucle : SI t[i] = x ALORS trouve <- vrai FINSI',
        solution: '''ALGORITHME Present
VARIABLES
  i, x : entier
  trouve : booleen
  t : tableau[1..4] de entier
DEBUT
  t[1] <- 4 t[2] <- 7 t[3] <- 1 t[4] <- 9
  Saisir x
  trouve <- faux
  POUR i DE 1 À 4 FAIRE
    SI t[i] = x ALORS
      trouve <- vrai
    FINSI
  FINPOUR
  SI trouve ALORS
    Afficher "oui"
  SINON
    Afficher "non"
  FINSI
FIN''',
        essais: [Essai(['7'], 'oui'), Essai(['5'], 'non'), Essai(['9'], 'oui')],
      ),
    ],
  ),
  Lecon(
    id: 'tri',
    chapitre: 'Les tableaux',
    titre: 'Trier un tableau',
    resume: 'Du plus petit au plus grand',
    icone: Icons.bar_chart_rounded,
    decor: Decor.tableau,
    curseurs: ['i', 'j', 'm'],
    ligneCachee: 6,
    idee: [
      'On cherche le plus petit de tout le tableau, et on le met dans la première case.',
      'Puis on cherche le plus petit de ce qui reste, et on le met dans la deuxième.',
      'On continue jusqu’au bout : le tableau est trié.',
    ],
    attention: 'm retient le numéro de la case du plus petit, pas sa valeur. La boîte c sert à échanger.',
    source: '''ALGORITHME Tri
VARIABLES
  i, j, m, c : entier
  t : tableau[1..4] de entier
DEBUT
  t[1] <- 7 t[2] <- 4 t[3] <- {{v}} t[4] <- 5
  POUR i DE 1 À 3 FAIRE
    m <- i
    POUR j DE i + 1 À 4 FAIRE
      SI t[j] < t[m] ALORS
        m <- j
      FINSI
    FINPOUR
    c <- t[i]
    t[i] <- t[m]
    t[m] <- c
  FINPOUR
FIN''',
    reglage: Reglage('v', 'Valeur de la case 3', min: 1, max: 9, depart: 2),
    defis: [
      Defi(
        consigne: 'Échange les cases a et b du tableau.',
        depart: '''ALGORITHME EchangeCases
VARIABLES
  a, b, c : entier
  t : tableau[1..3] de entier
DEBUT
  t[1] <- 10 t[2] <- 20 t[3] <- 30
  Saisir a
  Saisir b
  // Échange t[a] et t[b] ici

  Afficher t[1], " ", t[2], " ", t[3]
FIN''',
        indice: 'Comme avec deux boîtes : c <- t[a], puis t[a] <- t[b], puis t[b] <- c.',
        solution: '''ALGORITHME EchangeCases
VARIABLES
  a, b, c : entier
  t : tableau[1..3] de entier
DEBUT
  t[1] <- 10 t[2] <- 20 t[3] <- 30
  Saisir a
  Saisir b
  c <- t[a]
  t[a] <- t[b]
  t[b] <- c
  Afficher t[1], " ", t[2], " ", t[3]
FIN''',
        essais: [Essai(['1', '3'], '30 20 10'), Essai(['2', '3'], '10 30 20')],
      ),
      Defi(
        consigne: 'Ce tri range du plus petit au plus grand. Fais l’inverse : du plus grand au plus petit.',
        depart: '''ALGORITHME TriInverse
VARIABLES
  i, j, m, c : entier
  t : tableau[1..4] de entier
DEBUT
  POUR i DE 1 À 4 FAIRE
    Saisir t[i]
  FINPOUR
  POUR i DE 1 À 3 FAIRE
    m <- i
    POUR j DE i + 1 À 4 FAIRE
      SI t[j] < t[m] ALORS
        m <- j
      FINSI
    FINPOUR
    c <- t[i]
    t[i] <- t[m]
    t[m] <- c
  FINPOUR
  POUR i DE 1 À 4 FAIRE
    ecrire(t[i], " ")
  FINPOUR
FIN''',
        indice: 'Au lieu de chercher le plus petit de ce qui reste, cherche le plus grand.',
        solution: '''ALGORITHME TriInverse
VARIABLES
  i, j, m, c : entier
  t : tableau[1..4] de entier
DEBUT
  POUR i DE 1 À 4 FAIRE
    Saisir t[i]
  FINPOUR
  POUR i DE 1 À 3 FAIRE
    m <- i
    POUR j DE i + 1 À 4 FAIRE
      SI t[j] > t[m] ALORS
        m <- j
      FINSI
    FINPOUR
    c <- t[i]
    t[i] <- t[m]
    t[m] <- c
  FINPOUR
  POUR i DE 1 À 4 FAIRE
    ecrire(t[i], " ")
  FINPOUR
FIN''',
        essais: [Essai(['3', '9', '1', '6'], '9 6 3 1'), Essai(['1', '2', '3', '4'], '4 3 2 1')],
      ),
    ],
  ),
  Lecon(
    id: 'fonctions',
    chapitre: 'Les sous-programmes',
    titre: 'Les fonctions',
    resume: 'Une petite machine qui répond',
    icone: Icons.functions_rounded,
    decor: Decor.pile,
    idee: [
      'Une fonction, c’est une petite machine : on lui donne une valeur, elle en rend une autre.',
      'On l’écrit une seule fois, puis on l’appelle par son nom quand on en a besoin.',
      'Pendant l’appel, le programme principal attend. RETOURNER donne la réponse.',
    ],
    attention: 'x n’existe que dans la fonction. Quand elle a répondu, x disparaît.',
    source: '''ALGORITHME Carres
VARIABLES
  a, r : entier

FONCTION carre(x : entier) : entier
DEBUT
  RETOURNER x * x
FIN

DEBUT
  a <- {{a}}
  r <- carre(a)
  r <- r + carre(2)
  Afficher r
FIN''',
    reglage: Reglage('a', 'Valeur de a', min: 1, max: 9, depart: 3),
    defis: [
      Defi(
        consigne: 'La fonction double doit rendre deux fois x. Corrige-la.',
        depart: '''ALGORITHME Doubles
VARIABLES
  n : entier

FONCTION double(x : entier) : entier
DEBUT
  RETOURNER x
FIN

DEBUT
  Saisir n
  Afficher double(n)
FIN''',
        indice: 'Seule la ligne RETOURNER est à changer : x * 2',
        solution: '''ALGORITHME Doubles
VARIABLES
  n : entier

FONCTION double(x : entier) : entier
DEBUT
  RETOURNER x * 2
FIN

DEBUT
  Saisir n
  Afficher double(n)
FIN''',
        essais: [Essai(['4'], '8'), Essai(['15'], '30')],
      ),
      Defi(
        consigne: 'Complète la fonction plusGrand, qui rend le plus grand de deux nombres.',
        depart: '''ALGORITHME Maximum
VARIABLES
  a, b : entier

FONCTION plusGrand(x : entier, y : entier) : entier
DEBUT
  // Rends x ou y
  RETOURNER 0
FIN

DEBUT
  Saisir a
  Saisir b
  Afficher plusGrand(a, b)
FIN''',
        indice: 'SI x > y, RETOURNER x. SINON, RETOURNER y.',
        solution: '''ALGORITHME Maximum
VARIABLES
  a, b : entier

FONCTION plusGrand(x : entier, y : entier) : entier
DEBUT
  SI x > y ALORS
    RETOURNER x
  SINON
    RETOURNER y
  FINSI
FIN

DEBUT
  Saisir a
  Saisir b
  Afficher plusGrand(a, b)
FIN''',
        essais: [Essai(['3', '8'], '8'), Essai(['10', '2'], '10')],
      ),
    ],
  ),
  Lecon(
    id: 'procedures',
    chapitre: 'Les sous-programmes',
    titre: 'Les procédures',
    resume: 'Confier un travail',
    icone: Icons.assignment_turned_in_outlined,
    decor: Decor.pile,
    idee: [
      'Une procédure fait un travail, mais ne rend pas de valeur avec RETOURNER.',
      'Un paramètre « donnée » apporte une valeur à la procédure.',
      'Un paramètre « résultat » rapporte une valeur au programme principal.',
    ],
    attention: 'Changer une « donnée » dans la procédure ne change rien dehors. Seul un « résultat » ressort.',
    source: '''ALGORITHME Partage
VARIABLES
  total, part, reste : entier

PROCEDURE partager(donnée n : entier, résultat p : entier, résultat q : entier)
DEBUT
  p <- n DIV 3
  q <- n MOD 3
FIN

DEBUT
  total <- {{n}}
  partager(total, part, reste)
  Afficher part, " chacun, reste ", reste
FIN''',
    reglage: Reglage('n', 'Bonbons à partager entre 3', min: 1, max: 20, depart: 11),
    defis: [
      Defi(
        consigne: 'La procédure doit afficher n étoiles. Corrige-la.',
        depart: '''ALGORITHME Ligne
VARIABLES
  a : entier

PROCEDURE etoiles(n : entier)
VARIABLES
  i : entier
DEBUT
  POUR i DE 1 À 3 FAIRE
    ecrire("*")
  FINPOUR
FIN

DEBUT
  Saisir a
  etoiles(a)
FIN''',
        indice: 'La boucle fait toujours 3 tours. Elle doit en faire n.',
        solution: '''ALGORITHME Ligne
VARIABLES
  a : entier

PROCEDURE etoiles(n : entier)
VARIABLES
  i : entier
DEBUT
  POUR i DE 1 À n FAIRE
    ecrire("*")
  FINPOUR
FIN

DEBUT
  Saisir a
  etoiles(a)
FIN''',
        essais: [Essai(['5'], '*****'), Essai(['1'], '*')],
      ),
      Defi(
        consigne: 'Complète la procédure pour qu’elle échange a et b.',
        depart: '''ALGORITHME Echanges
VARIABLES
  a, b : entier

PROCEDURE echanger(donnée-résultat x : entier, donnée-résultat y : entier)
VARIABLES
  c : entier
DEBUT
  // Échange x et y ici

FIN

DEBUT
  Saisir a
  Saisir b
  echanger(a, b)
  Afficher a, " ", b
FIN''',
        indice: 'c <- x, puis x <- y, puis y <- c. Comme x et y sont « donnée-résultat », a et b changent aussi.',
        solution: '''ALGORITHME Echanges
VARIABLES
  a, b : entier

PROCEDURE echanger(donnée-résultat x : entier, donnée-résultat y : entier)
VARIABLES
  c : entier
DEBUT
  c <- x
  x <- y
  y <- c
FIN

DEBUT
  Saisir a
  Saisir b
  echanger(a, b)
  Afficher a, " ", b
FIN''',
        essais: [Essai(['4', '9'], '9 4'), Essai(['1', '7'], '7 1')],
      ),
    ],
  ),
  Lecon(
    id: 'recursivite',
    chapitre: 'Les sous-programmes',
    titre: 'La récursivité',
    resume: 'Une fonction qui s’appelle elle-même',
    icone: Icons.layers_outlined,
    decor: Decor.pile,
    idee: [
      'Pour calculer 3 × 2 × 1, on peut dire : c’est 3 fois le résultat de 2 × 1.',
      'La fonction s’appelle donc elle-même, avec un nombre plus petit.',
      'Les appels s’empilent comme des assiettes. Le dernier arrivé répond en premier.',
    ],
    attention: 'Il faut toujours un cas simple où la fonction répond tout de suite. Sinon, la pile monte sans fin.',
    source: '''ALGORITHME Factorielle
VARIABLES
  r : entier

FONCTION fact(n : entier) : entier
DEBUT
  SI n <= 1 ALORS
    RETOURNER 1
  SINON
    RETOURNER n * fact(n - 1)
  FINSI
FIN

DEBUT
  r <- fact({{n}})
  Afficher r
FIN''',
    reglage: Reglage('n', 'Nombre de départ', min: 1, max: 5, depart: 3),
    defis: [
      Defi(
        consigne: 'Complète la fonction : elle rend 1 + 2 + … + n.',
        depart: '''ALGORITHME SommeRec
VARIABLES
  a : entier

FONCTION somme(n : entier) : entier
DEBUT
  SI n <= 1 ALORS
    RETOURNER 1
  SINON
    RETOURNER n
  FINSI
FIN

DEBUT
  Saisir a
  Afficher somme(a)
FIN''',
        indice: 'La somme jusqu’à n, c’est n plus la somme jusqu’à n - 1 : n + somme(n - 1)',
        solution: '''ALGORITHME SommeRec
VARIABLES
  a : entier

FONCTION somme(n : entier) : entier
DEBUT
  SI n <= 1 ALORS
    RETOURNER 1
  SINON
    RETOURNER n + somme(n - 1)
  FINSI
FIN

DEBUT
  Saisir a
  Afficher somme(a)
FIN''',
        essais: [Essai(['4'], '10'), Essai(['10'], '55'), Essai(['1'], '1')],
      ),
      Defi(
        consigne: 'Il manque le cas simple. Rends puissance(x, n) juste : x multiplié n fois par lui-même.',
        depart: '''ALGORITHME Puissance
VARIABLES
  a, b : entier

FONCTION puissance(x : entier, n : entier) : entier
DEBUT
  SI n = 0 ALORS
    RETOURNER 0
  SINON
    RETOURNER x * puissance(x, n - 1)
  FINSI
FIN

DEBUT
  Saisir a
  Saisir b
  Afficher puissance(a, b)
FIN''',
        indice: 'Multiplier par 0 donne toujours 0. Pour n = 0, il faut répondre 1.',
        solution: '''ALGORITHME Puissance
VARIABLES
  a, b : entier

FONCTION puissance(x : entier, n : entier) : entier
DEBUT
  SI n = 0 ALORS
    RETOURNER 1
  SINON
    RETOURNER x * puissance(x, n - 1)
  FINSI
FIN

DEBUT
  Saisir a
  Saisir b
  Afficher puissance(a, b)
FIN''',
        essais: [Essai(['2', '5'], '32'), Essai(['3', '2'], '9'), Essai(['7', '0'], '1')],
      ),
    ],
  ),
];
