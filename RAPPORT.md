# Othello

## Rapport de projet

**TP : Intelligence artificielle pour le jeu d'Othello**

**Théo Cornu et Habib Aidara**

Cours : Fondements de l'intelligence artificielle
Année universitaire : 2026-2027
Semestre : 6
Date de remise : 2 décembre 2026
Version du contrat d'interface : 1.1

---

## Résumé

Ce rapport présente la conception, l'implémentation et l'évaluation d'un joueur artificiel pour le jeu d'Othello. Le moteur de règles repose sur deux bitboards de 64 bits et sur un état immuable ; il expose une API étroite (coups légaux, application d'un coup, test terminal, score, mobilité) et calcule un hash Zobrist incrémental qui sert de clé de mémorisation. Quatre fonctions d'évaluation zéro-somme et bornées sont définies : positionnelle, absolue, mobilité et mixte. La recherche livrée est un Alpha-Bêta à approfondissement itératif, doté d'une table de transposition, d'un ordonnancement des coups et d'un budget temps par coup ; sa sémantique est celle de Minimax. Une campagne reproductible de 24 parties, à profondeur fixe et graine fixe, compare les quatre stratégies : la stratégie positionnelle termine première (10 victoires, 0 défaite, 2 nulles) et la stratégie absolue dernière (0 victoire, 12 défaites). Les tests de conformité du moteur (perft, antisymétrie, bornes, hash, passe, fin de partie, retournements, notation) passent intégralement. Les variantes pures Min-Max et NegaMax, ainsi que leurs mesures comparatives, relèvent du module B et sont identifiées comme telles dans le rapport.

## Sommaire

1. Introduction
   1.1 Objectif
   1.2 Présentation du jeu et règles complètes
   1.3 Organisation du rapport et répartition du travail
2. Analyse et conception
   2.1 Modélisation
   2.2 Structures de données
   2.3 Moteur de règles
   2.4 Algorithme de base Minimax
   2.5 Contraintes d'explosion combinatoire
   2.6 Améliorations
   2.7 Stratégies
   2.8 Interface graphique
   2.9 Extensions prévues
3. Implémentation
   3.1 Architecture et contrat d'interface
   3.2 Module A
   3.3 Module B
   3.4 Reproductibilité et configuration
4. Validation expérimentale
   4.1 Protocole et critères
   4.2 Tests de conformité du moteur
   4.3 Tests de conformité des algorithmes
   4.4 Comparaison des algorithmes
   4.5 Comparaison des stratégies
   4.6 Humain contre IA
   4.7 Synthèse
5. Discussion
6. Conclusion
7. Bibliographie
8. Annexes
   A. Code du module A
   B. Code du module B
   C. Exemples de sorties
   D. Cahier d'expériences et captures

Liste des figures
Liste des tableaux
Répartition du travail et relecture croisée

---

# 1. Introduction

## 1.1 Objectif

L'objectif du projet est de construire un programme capable de jouer à Othello dans deux configurations : contre un joueur humain et contre un autre programme. Le travail couvre la chaîne complète — modélisation du plateau, génération des coups légaux, fonction d'évaluation, recherche arborescente, mesure de performance et interface de jeu — et se conforme au sujet officiel, qui demande explicitement de justifier toute adaptation de l'algorithme Minimax et de la fonction d'évaluation.

Le projet est découpé en deux modules liés par un contrat écrit. Le module A fournit le moteur, les évaluations, le harnais de parties, les campagnes et l'interface ; le module B fournit la recherche et les mesures comparatives. Cette séparation n'est pas cosmétique : elle permet de tester le moteur indépendamment de la recherche, de remplacer un algorithme sans toucher aux règles, et de garantir que deux agents qui s'affrontent ne partagent aucun état mutable.

## 1.2 Présentation du jeu et règles complètes

Othello se joue sur un damier de 8 × 8 cases, soit 64 cases, avec des pions noirs et blancs. La position initiale est fixe : les blancs occupent d4 et e5, les noirs occupent e4 et d5. Les blancs commencent.

Un coup consiste à poser un pion de sa couleur sur une case vide de manière à encadrer au moins un pion adverse. L'encadrement s'apprécie dans l'une des huit directions (horizontale, verticale, diagonale) : à partir de la case jouée, on rencontre une suite continue de pions adverses, puis un pion de sa propre couleur. Tous les pions adverses ainsi encadrés sont retournés et deviennent de la couleur du joueur. Un coup qui n'encadre aucun pion est illégal ; un coup qui encadre des pions dans plusieurs directions les retourne toutes.

Si le joueur au trait ne possède aucun coup légal, il passe son tour. La passe ne pose aucun pion et ne modifie pas le numéro de coup. Si les deux joueurs sont dans l'impossibilité de jouer, la partie se termine. Elle se termine également lorsque les 64 cases sont occupées. Le vainqueur est le joueur qui possède le plus de pions de sa couleur à la fin ; une égalité est possible.

Deux précisions du sujet ont des conséquences directes sur l'implémentation. D'une part, la profondeur est définie par convention : une profondeur de 1 correspond à l'étude des coups du joueur et des réponses de son adversaire, soit deux demi-coups. D'autre part, la fonction d'évaluation du cours doit être adaptée au jeu, et cette adaptation doit être justifiée. Ces deux points sont traités aux sections 2.4, 2.5.1 et 2.7.

## 1.3 Organisation du rapport et répartition du travail

Le rapport suit le plan du sujet. La section 2 expose l'analyse et la conception : modélisation, structures, moteur, Minimax, contraintes combinatoires, améliorations, stratégies, interface et extensions. La section 3 décrit l'implémentation et le contrat entre modules. La section 4 présente la validation expérimentale. Les sections 5 et 6 discutent les résultats et concluent. Les annexes contiennent des extraits de code, des sorties et les captures d'écran.

La répartition est la suivante. Théo Cornu (dev A) a réalisé le moteur, les quatre évaluations, le harnais, les campagnes, les tests de conformité et l'interface web. Habib Aidara (dev B) est responsable des algorithmes de recherche comparés (Min-Max pur, Alpha-Bêta, NegaMax), de la table de transposition, du time-out et des mesures de performance. Les sections qui dépendent de ses livrables sont signalées par un bloc explicite et ne contiennent aucune valeur inventée. Le tableau 14, en fin de rapport, détaille la répartition et la relecture croisée.

# 2. Analyse et conception

## 2.1 Modélisation

Le plateau est modélisé par une indexation linéaire : la case située à la ligne `ligne` et à la colonne `colonne`, toutes deux numérotées de 0 à 7, porte l'indice `8 * ligne + colonne`. Cette convention place a1 à l'indice 0, h1 à l'indice 7, a8 à l'indice 56 et h8 à l'indice 63. La notation textuelle utilisée par l'interface et par les fichiers de partie reprend la notation algébrique usuelle : colonne `a` à `h`, ligne `1` à `8`, si bien que l'indice 19 correspond à `d3`. La conversion est centralisée dans le moteur, ce qui évite les divergences entre le noyau, la ligne de commande et le serveur web.

Le tableau 1 récapitule les conventions.

**Tableau 1 — Indexation et notation des cases**

| Élément | Convention |
|---|---|
| Indice d'une case | `i = 8 * ligne + colonne`, avec `ligne`, `colonne` ∈ 0..7 |
| Notation texte | colonne `a`..`h`, ligne `1`..`8` |
| Coins | `a1 = 0`, `h1 = 7`, `a8 = 56`, `h8 = 63` |
| Joueurs | `BLACK = 1`, `WHITE = 2`, adversaire `3 - joueur` |
| Coup | entier 0..63, ou `PASS = -1` |
| Qui commence | les blancs |

La position initiale est construite par décalages de bits : les noirs occupent les indices 28 (e4) et 35 (d5), les blancs les indices 27 (d4) et 36 (e5). L'état initial porte `player = WHITE` et `move_number = 0`, conformément au sujet. Le moteur est l'unique source de vérité pour cette position : aucun autre module ne la reconstruit à la main.

## 2.2 Structures de données

Un plateau d'Othello se prête naturellement à une représentation en bits. Chaque joueur est représenté par un entier de 64 bits ; le bit d'indice `i` vaut 1 si la case `i` contient un pion de ce joueur. L'occupation totale est obtenue par un OU binaire, et le nombre de pions par un comptage de bits. Cette représentation rend les opérations de retournement peu coûteuses et permet de tester l'appartenance d'une case par un simple masque.

L'état est un objet immuable déclaré par `@dataclass(frozen=True, slots=True)`. Ses cinq champs sont présentés au tableau 2. L'immuabilité est une décision de conception, pas un détail : elle interdit les effets de bord lors de l'exploration, rend les états partageables entre appels récursifs et garantit qu'un agent ne peut pas corrompre l'état d'un autre. Un coup produit toujours un nouvel objet `State` ; l'ancien reste valide.

**Tableau 2 — Champs de l'objet `State`**

| Champ | Type | Sens |
|---|---|---|
| `black` | `int` | bitboard des pions noirs |
| `white` | `int` | bitboard des pions blancs |
| `player` | `int` | joueur au trait (`BLACK` ou `WHITE`) |
| `move_number` | `int` | nombre de coups posés depuis le départ, passes exclues |
| `hash` | `int` | hash Zobrist 64 bits, côté au trait inclus |

Le hash Zobrist est calculé à partir d'une table aléatoire de 64 × 3 valeurs de 64 bits et d'une clé de côté, engendrées par un générateur initialisé avec la graine fixe `0xC0FFEE`. Le hash d'une position est le XOR des clés des pièces présentes, auquel s'ajoute la clé de côté si les blancs sont au trait. Lors d'un coup, le hash est mis à jour de façon incrémentale : XOR de la clé de la case jouée, XOR des clés des pions retournés (ancienne couleur puis nouvelle couleur) et XOR de la clé de côté. Une passe ne fait que basculer la clé de côté. Cette mise à jour évite de recalculer le hash depuis zéro à chaque nœud ; un test vérifie néanmoins l'égalité avec un recalcul complet, y compris sur des parties aléatoires.

## 2.3 Moteur de règles

Le moteur expose une API volontairement étroite : `initial_state`, `legal_moves`, `apply_move`, `is_terminal`, `score`, `mobility`, `board_list`, `to_notation`, `from_notation` et `perft`. Les agents n'utilisent que cette API et les champs publics de `State` ; ils n'accèdent jamais aux structures internes.

La génération des coups légaux parcourt les 64 cases. Pour chaque case vide, elle examine les huit directions. Dans chaque direction, elle avance tant qu'elle rencontre des pions adverses, puis conclut à la légalité si elle rencontre un pion de sa couleur après au moins un pion adverse. Un seul encadrement suffit. Les coups sont renvoyés triés par indice croissant, ce qui rend l'ordre déterministe et reproductible.

L'application d'un coup commence par vérifier la légalité ; un coup illégal lève `ValueError`. Elle place le pion, puis parcourt à nouveau les huit directions pour collecter les pions à retourner. Les retournements sont appliqués simultanément sur les deux bitboards, et le hash est mis à jour au fil des retournements. Le numéro de coup est incrémenté d'une unité et le joueur au trait devient l'adversaire.

La règle de passe est un point critique du sujet. Le moteur applique la convention suivante. Si le joueur au trait possède au moins un coup, `legal_moves` renvoie ces coups et jamais `PASS`. S'il n'en possède aucun mais que l'adversaire en possède un, `legal_moves` renvoie la liste singleton `[PASS]`. Si aucun des deux joueurs ne peut jouer, la partie est terminale et `legal_moves` renvoie la liste vide `[]`. Une passe ne modifie ni les bitboards ni `move_number` ; elle change seulement le joueur au trait et le hash de côté. Cette convention permet au harnais de distinguer « passe obligatoire » de « fin de partie » sans consulter d'état caché.

La fin de partie est détectée par `is_terminal` : le plateau est plein, ou bien le joueur au trait n'a aucun coup et l'adversaire non plus. Le score final est le couple `(nombre de noirs, nombre de blancs)`.

Le moteur fournit enfin un `perft`, c'est-à-dire un comptage exhaustif des feuilles de l'arbre à une profondeur donnée. Le perft est l'outil de validation privilégié d'un moteur de jeu : il ne dépend ni de l'évaluation ni de la recherche, et il détecte immédiatement une erreur de génération ou de retournement. Les valeurs de référence depuis la position initiale sont données au tableau 3. Les six premières sont vérifiées par les tests ; la septième sert de contrôle de non-régression plus coûteux.

**Tableau 3 — Valeurs de perft depuis la position initiale**

| Profondeur | Nombre de feuilles |
|---:|---:|
| 1 | 4 |
| 2 | 12 |
| 3 | 56 |
| 4 | 244 |
| 5 | 1 396 |
| 6 | 8 200 |
| 7 | 55 092 |

## 2.4 Algorithme de base Minimax

Minimax repose sur une hypothèse explicite : l'adversaire joue toujours le coup qui lui est le plus favorable. Le programme explore donc l'arbre des coups jusqu'à une profondeur fixée, évalue les positions feuilles, puis remonte les valeurs en alternant maximisation et minimisation. À un nœud du joueur, on retient le maximum des valeurs des fils ; à un nœud de l'adversaire, on retient le minimum. La valeur obtenue à la racine estime la qualité de la position pour le joueur au trait, et le coup associé est celui que l'agent joue.

Le pseudo-code de référence est le suivant.

```text
fonction minimax(état, profondeur, joueur_racine):
    si terminal(état) ou profondeur == 0:
        retourner évaluation(état, joueur_racine)
    si état.joueur == joueur_racine:
        valeur ← -∞
        pour chaque coup dans coups_légaux(état):
            enfant ← appliquer(état, coup)
            valeur ← max(valeur, minimax(enfant, profondeur - 1, joueur_racine))
        retourner valeur
    sinon:
        valeur ← +∞
        pour chaque coup dans coups_légaux(état):
            enfant ← appliquer(état, coup)
            valeur ← min(valeur, minimax(enfant, profondeur - 1, joueur_racine))
        retourner valeur
```

Trois adaptations par rapport à la présentation générique du cours sont assumées et justifiées.

Premièrement, la fonction d'évaluation prend deux arguments, `eval(state, player)`, et non un seul. Elle renvoie une valeur positive lorsque la position est favorable à `player`, quel que soit le joueur au trait. Cette convention de signe est indispensable pour que la même fonction serve aux deux camps et pour que la propriété zéro-somme `eval(s, p) == -eval(s, opp(p))` soit vérifiable. Elle est testée pour les quatre stratégies.

Deuxièmement, l'évaluation ne traite pas les positions terminales. Un nœud terminal renvoie une valeur calculée par l'agent : `signe(diff) * (10 000 + |diff|)`, où `diff` est la différence de pions du point de vue du joueur racine, et `0` en cas d'égalité. Séparer les deux responsabilités évite qu'une évaluation heuristique, bornée par 1 000, ne soit confondue avec une victoire certaine. La constante terminale domine toutes les valeurs heuristiques, ce qui garantit qu'une victoire est toujours préférée à une position simplement favorable.

Troisièmement, l'évaluation est bornée : `|eval| < 1 000`. Cette borne n'est pas une contrainte du sujet, mais une décision de conception. Elle rend les valeurs comparables entre stratégies, facilite l'interprétation des scores journalisés et empêche qu'une heuristique mal calibrée n'écrase la valeur terminale. Les tests vérifient la borne et l'antisymétrie sur la position initiale pour les quatre stratégies.

## 2.5 Contraintes d'explosion combinatoire

### 2.5.1 Profondeur et demi-coup

Le sujet définit le demi-coup comme l'action d'un seul joueur, et fixe une convention : une profondeur de 1 correspond à l'étude des coups du joueur et des réponses de l'adversaire. Autrement dit, la profondeur du sujet se compte en tours complets, soit deux demi-coups. Le contrat d'interface, lui, exprime `max_depth` en demi-coups, car c'est l'unité naturelle de la récursion : chaque appel consomme exactement un demi-coup.

La conversion est donc `profondeur_sujet = max_depth / 2`. Un réglage `max_depth = 6` correspond à une profondeur de 3 au sens du sujet ; `max_depth = 3` correspond à 1,5, ce qui n'a pas de sens en tours complets mais reste parfaitement défini en demi-coups. Pour éviter toute ambiguïté dans les comparaisons, le rapport exprime désormais les profondeurs en demi-coups et rappelle la conversion lorsqu'un réglage du sujet est évoqué. Les profils livrés utilisent 6 demi-coups et un budget de 1 000 ms ; la campagne utilise 3 demi-coups et un budget de 10 000 ms.

Ce choix de campagne mérite une justification. À 3 demi-coups, l'arbre reste assez petit pour que la recherche soit toujours terminée avant l'échéance : le budget de 10 000 ms n'est jamais atteint, et la profondeur, et non l'horloge, borne le calcul. Les parties sont donc reproductibles et les stratégies sont comparées à profondeur effective identique. Le time-out n'est pas nié pour autant : il est testé séparément, avec des budgets volontairement courts, et il est décrit à la section 2.5.2. Mélanger les deux protocoles aurait introduit une variable parasite, puisque deux stratégies différentes n'explorent pas le même nombre de nœuds et n'atteignent donc pas la même profondeur sous une contrainte de temps identique.

### 2.5.2 Time-out

Le budget temps est exprimé par coup, en millisecondes, et mesuré avec `time.perf_counter()`. L'agent utilise un approfondissement itératif : il lance une recherche de profondeur 1, puis 2, et ainsi de suite jusqu'à `max_depth`. Avant chaque nouvelle profondeur, il vérifie l'horloge ; pendant la recherche, chaque nœud vérifie également l'échéance. Si l'échéance est dépassée, la recherche en cours est interrompue et l'agent renvoie le meilleur coup de la dernière profondeur terminée ; si l'échéance survient pendant l'examen de la racine, il renvoie le meilleur coup partiel déjà examiné. Si aucune profondeur n'a pu être terminée, il renvoie le premier coup légal. Cette stratégie garantit qu'un coup légal est toujours produit, même avec un budget minuscule.

Le harnais applique une tolérance de 1,10 : un coup est compté comme violation si `time_ms > 1,10 * budget`. Cette tolérance est nécessaire parce que la vérification de l'horloge est périodique et non préemptive : entre deux vérifications, quelques nœuds peuvent être explorés. Le drapeau `timed_out` de `MoveResult` indique si la recherche a été coupée ; il est journalisé dans `moves.csv` et affiché par l'interface web.

### 2.5.3 Mémorisation des états

La mémorisation repose sur une table de transposition dont la clé est le hash Zobrist de l'état. Chaque entrée stocke l'identité complète de la position `(black, white, player)`, la profondeur à laquelle la valeur a été calculée, le score et, lorsqu'il est connu, le meilleur coup. Une lecture n'est acceptée que si l'identité stockée correspond exactement à l'état courant et si la profondeur stockée est au moins égale à la profondeur demandée. La vérification d'identité est essentielle : le hash est un entier de 64 bits, et une collision, quoique rare, produirait sinon une valeur fausse. Une discordance est traitée comme un échec de lecture, ce qui est le comportement conservateur correct.

Le gain attendu est double. D'une part, une même position peut être atteinte par plusieurs ordres de coups ; la table évite de la réévaluer. D'autre part, l'approfondissement itératif réutilise les valeurs des profondeurs précédentes, ce qui accélère les itérations suivantes. Le compteur `tt_hits` mesure les succès de lecture ; il est journalisé par coup et affiché dans l'interface. La table est propre à chaque agent : elle est créée dans le constructeur et n'est jamais partagée.

### 2.5.4 Réutilisation au tour suivant

L'agent conserve, entre deux coups, le meilleur coup choisi au tour précédent. Ce coup est essayé en priorité à la racine et dans les nœuds internes, ce qui augmente la probabilité de provoquer une coupure alpha-bêta tôt. La table de transposition persiste également pendant toute la partie : les positions déjà analysées restent disponibles, y compris après une passe de l'adversaire, puisque la clé est le hash de l'état et non l'historique.

Cette réutilisation ne constitue pas un apprentissage. Aucun poids d'évaluation n'est modifié, aucune statistique de victoire n'est exploitée, et la table est vidée par `new_game`. Il s'agit uniquement de réutiliser un travail de recherche déjà effectué, ce que le sujet demande explicitement au point 4.4. La distinction est importante : le projet ne prétend pas apprendre d'une partie à l'autre, et la section 2.9 traite l'apprentissage par renforcement comme une extension non implémentée.

### 2.5.5 Arbres distincts

Lorsque deux agents s'affrontent, chacun doit disposer de son propre arbre de recherche. Le contrat l'impose et l'implémentation le garantit par construction : la table de transposition, le meilleur coup précédent, le générateur aléatoire et les compteurs sont des attributs d'instance. Il n'existe aucune variable globale mutable ni attribut de classe partagé dans la classe `Agent`. Le harnais instancie deux objets distincts, un pour les noirs et un pour les blancs, et appelle `new_game` sur chacun au début de la partie. Un test de conformité du module B devra vérifier qu'après un coup joué par l'un, le cache de l'autre est resté vide ; ce test est listé au tableau 9.

## 2.6 Améliorations

### 2.6.1 Élagage alpha-bêta

L'élagage alpha-bêta conserve la valeur Minimax mais évite d'explorer des branches qui ne peuvent pas influencer la décision. On maintient deux bornes : `alpha`, la meilleure valeur déjà garantie au joueur maximisant, et `beta`, la meilleure valeur déjà garantie au joueur minimisant. Si à un nœud `beta <= alpha`, la branche est coupée : le nœud maximisant a déjà une option au moins aussi bonne ailleurs, et le nœud minimisant ne choisira jamais cette branche.

Le pseudo-code, dans la formulation utilisée par l'implémentation, est le suivant. Le joueur racine est fixé ; un nœud est maximisant si son joueur au trait est le joueur racine, minimisant sinon.

```text
fonction alpha_beta(état, profondeur, joueur_racine, alpha, beta):
    si terminal(état) ou aucun coup:
        retourner valeur_terminale(état, joueur_racine)
    si profondeur == 0:
        retourner évaluation(état, joueur_racine)

    si état.joueur == joueur_racine:
        meilleur ← -∞
        pour chaque coup dans ordonner(coups_légaux(état)):
            enfant ← appliquer(état, coup)
            meilleur ← max(meilleur, alpha_beta(enfant, profondeur - 1,
                                               joueur_racine, alpha, beta))
            alpha ← max(alpha, meilleur)
            si beta <= alpha: rompre
        retourner meilleur
    sinon:
        meilleur ← +∞
        pour chaque coup dans ordonner(coups_légaux(état)):
            enfant ← appliquer(état, coup)
            meilleur ← min(meilleur, alpha_beta(enfant, profondeur - 1,
                                                joueur_racine, alpha, beta))
            beta ← min(beta, meilleur)
            si beta <= alpha: rompre
        retourner meilleur
```

À profondeur égale et pour un ordonnancement donné, alpha-bêta renvoie la même valeur que Minimax ; seuls le nombre de nœuds explorés et le temps de calcul changent. C'est précisément l'intérêt de l'amélioration, et c'est aussi ce qui rend la comparaison expérimentale délicate : une différence de valeur signalerait un bug, pas un gain. Le gain se mesure donc en nœuds et en temps, à qualité de coup identique.

L'efficacité de l'élagage dépend fortement de l'ordre dans lequel les coups sont examinés. L'implémentation applique quatre règles, dans cet ordre : le coup suggéré par la table de transposition, le meilleur coup du tour précédent, les coins, puis les autres coups triés par indice croissant. Les coins sont prioritaires parce qu'un coin ne peut jamais être retourné et qu'il stabilise les pions adjacents. Cet ordre est une heuristique, pas une garantie d'optimalité : il améliore le cas moyen sans modifier la valeur retournée.

### 2.6.2 NegaMax

NegaMax est une reformulation de Minimax pour les jeux à somme nulle. Au lieu d'alterner maximisation et minimisation, on exprime toujours une maximisation, en niant la valeur renvoyée par l'adversaire. Le pseudo-code est le suivant.

```text
fonction negamax(état, profondeur, alpha, beta):
    si terminal(état) ou profondeur == 0:
        retourner signe(état.joueur) * évaluation(état, état.joueur)
    valeur ← -∞
    pour chaque coup dans ordonner(coups_légaux(état)):
        enfant ← appliquer(état, coup)
        valeur ← max(valeur, -negamax(enfant, profondeur - 1, -beta, -alpha))
        alpha ← max(alpha, valeur)
        si alpha >= beta: rompre
    retourner valeur
```

L'équivalence avec Minimax repose sur deux propriétés. D'abord, l'évaluation est zéro-somme : `eval(s, p) == -eval(s, opp(p))`. Ensuite, le signe alterne à chaque demi-coup, puisque le joueur au trait change. Si l'on note `V(s, d)` la valeur Minimax de l'état `s` à profondeur `d` du point de vue du joueur au trait, alors `V(s, d) = max_c -V(s_c, d - 1)`. La négation du paramètre `alpha` et de `beta` à l'appel récursif maintient la fenêtre dans le repère de l'adversaire. Le code est plus compact, mais la convention de signe doit être appliquée avec rigueur : une évaluation exprimée du point de vue d'un joueur fixe, comme c'est le cas dans le module A, exige un adaptateur `signe(state.player) * eval(state, state.player)` avant d'être utilisée dans NegaMax.

La variante NegaMax n'est pas implémentée dans l'état livré. Le module B en est responsable, et les sections 4.3 et 4.4 sont réservées à ses mesures. Le présent rapport ne présente donc aucune valeur de nœuds ou de temps pour NegaMax, et ne compare pas expérimentalement les trois formulations.

## 2.7 Stratégies

Les quatre stratégies du sujet sont implémentées comme des fonctions `eval(state, player)`. Elles partagent la convention de signe, la borne et l'antisymétrie. Le tableau 4 en donne une synthèse.

**Tableau 4 — Synthèse des quatre stratégies**

| Stratégie | Principe | Formule | Phase privilégiée |
|---|---|---|---|
| Positionnelle | somme des poids statiques des cases occupées | `Σ poids(case) * signe(propriétaire)` | début et milieu |
| Absolue | différence du nombre de pions | `pions(player) - pions(adversaire)` | fin de partie |
| Mobilité | différence de coups légaux, coins et pions | `(mob - mob_adv) + 10 * (coins - coins_adv) + (pions - pions_adv)` | milieu |
| Mixte | bascule entre les trois précédentes | positionnelle si `move_number < 22`, mobilité sinon, absolue si `empties <= 12` | toutes |

### 2.7.1 Stratégie positionnelle

La stratégie positionnelle affecte un poids à chaque case et somme les poids des cases occupées, avec le signe du propriétaire. La grille utilisée est donnée au tableau 5. Les coins valent +100 ; les cases X, situées en diagonale immédiate d'un coin, valent -50 ; les cases C, adjacentes orthogonalement à un coin, valent -20 ; les bords valent +10 ou +5 ; l'intérieur vaut -1 ou -2.

**Tableau 5 — Grille des poids positionnels**

|  | a | b | c | d | e | f | g | h |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 8 | 100 | -20 | 10 | 5 | 5 | 10 | -20 | 100 |
| 7 | -20 | -50 | -2 | -2 | -2 | -2 | -50 | -20 |
| 6 | 10 | -2 | -1 | -1 | -1 | -1 | -2 | 10 |
| 5 | 5 | -2 | -1 | -1 | -1 | -1 | -2 | 5 |
| 4 | 5 | -2 | -1 | -1 | -1 | -1 | -2 | 5 |
| 3 | 10 | -2 | -1 | -1 | -1 | -1 | -2 | 10 |
| 2 | -20 | -50 | -2 | -2 | -2 | -2 | -50 | -20 |
| 1 | 100 | -20 | 10 | 5 | 5 | 10 | -20 | 100 |

Cette grille est une adaptation de la grille du cours, et l'adaptation doit être justifiée. Un coin est définitif : une fois conquis, il ne peut plus être retourné, et il offre un point d'appui stable pour les pions voisins. Les cases X sont dangereuses parce qu'y jouer donne souvent accès au coin à l'adversaire ; les cases C le sont un peu moins, mais elles offrent également un chemin vers le coin. Les bords sont intéressants lorsqu'ils sont stabilisés, mais un bord non stabilisé peut être retourné ; d'où des poids positifs modérés. L'intérieur vaut légèrement négatif, car un pion intérieur est souvent retournable et n'apporte pas de structure. La symétrie de la grille par rotation et par réflexion évite d'introduire un biais de couleur.

La valeur renvoyée est la somme signée, sans normalisation. En valeur absolue, elle est bornée par la somme des valeurs absolues des poids de la grille, soit 928 (quatre coins à +100, cases X à -50, cases C à -20, bords à +10 ou +5, intérieur à -1 ou -2). Les autres stratégies sont encore plus petites : au plus 64 pour l'absolue, et de l'ordre d'une centaine pour la mobilité. La borne contractuelle de 1 000 est donc respectée par construction, et le test la vérifie sur la position initiale pour les quatre stratégies.

### 2.7.2 Stratégie absolue

La stratégie absolue renvoie simplement `pions(player) - pions(adversaire)`. Elle est la plus intuitive et la plus trompeuse. À Othello, le nombre de pions est un indicateur retardé : un joueur qui possède beaucoup de pions au début a souvent une mobilité réduite et offre des retournements à l'adversaire. La stratégie absolue est néanmoins pertinente en fin de partie, lorsque le plateau se remplit et que le score final approche. C'est cette complémentarité que la stratégie mixte exploite.

### 2.7.3 Stratégie de mobilité

La stratégie de mobilité combine trois termes : la différence de coups légaux, dix fois la différence de coins, et la différence de pions. Le premier terme mesure la liberté de manœuvre ; le deuxième valorise les positions stables ; le troisième évite de négliger complètement le matériel. Le coefficient 10 sur les coins est un choix empirique, cohérent avec l'idée qu'un coin vaut plusieurs coups de mobilité. La formule exacte est :

```text
mobilité = (coups(player) - coups(adversaire))
         + 10 * (coins(player) - coins(adversaire))
         + (pions(player) - pions(adversaire))
```

Le calcul de la mobilité adverse utilise `engine.mobility(state, adversaire)`, qui compte les coups légaux de ce joueur même s'il n'est pas au trait. Cette fonction est publique dans le contrat, précisément pour permettre ce calcul. La stratégie est zéro-somme par construction, puisque chaque terme change de signe lorsqu'on échange les joueurs.

### 2.7.4 Stratégie mixte

La stratégie mixte divise la partie en trois phases, conformément au sujet. Tant que `move_number < 22`, elle utilise la stratégie positionnelle. Ensuite, tant que le nombre de cases vides reste supérieur à 12, elle utilise la mobilité. Dès que `empties <= 12`, elle utilise la stratégie absolue. Les seuils 22 et 12 sont des paramètres déclarés dans `config.py` (`EARLY_MOVES` et `ENDGAME_EMPTIES`) et non des constantes dispersées dans le code.

Le seuil de 22 coups posés correspond à la fourchette « environ les 20 à 25 premiers coups » du sujet. Le seuil de 12 cases vides correspond à la fourchette « environ les 10 à 16 derniers coups ». Le choix de compter les coups posés plutôt que les demi-coups évite qu'une passe ne fasse basculer la phase prématurément. Le choix de compter les cases vides plutôt que les coups restants est plus robuste : il ne dépend pas du nombre de passes et reflète directement le remplissage du plateau.

### 2.7.5 Synthèse comparée

Les quatre stratégies ne jouent pas le même jeu. La positionnelle cherche la stabilité structurelle, l'absolue suit le score immédiat, la mobilité cherche le contrôle du tempo, et la mixte tente de combiner les trois. Leur comparaison expérimentale est présentée à la section 4.5. Il faut noter dès maintenant que la mixte n'est pas une superset mécanique : elle bascule d'une heuristique à l'autre, et une mauvaise bascule peut produire une stratégie moins cohérente que chacune de ses composantes. Les résultats observés confirment cette prudence.

## 2.8 Interface graphique

L'interface graphique n'est pas essentielle selon le sujet, mais elle facilite les tests manuels et la démonstration. Elle est implémentée comme une page HTML unique servie par un serveur HTTP de la bibliothèque standard. Aucun framework, aucune dépendance externe, aucun build : `python web/server.py 8000` lance un `ThreadingHTTPServer` qui sert les fichiers statiques et une petite API JSON.

Le serveur maintient un état de partie global, protégé par un verrou. Il expose six routes de lecture ou d'écriture : `GET /api/state` renvoie le plateau, le joueur au trait, les coups légaux, le score, le numéro de coup et l'indicateur terminal ; `GET /api/profiles` renvoie les profils disponibles ; `POST /api/config` reconstruit les joueurs et réinitialise la partie ; `POST /api/new` réinitialise la partie avec les joueurs courants ; `POST /api/move` applique un coup humain ; `POST /api/ai` déclenche une recherche.

Trois mécanismes méritent d'être soulignés. Premièrement, un drapeau `AI_BUSY` empêche deux recherches simultanées : une deuxième requête pendant qu'une IA réfléchit reçoit un code 409. Deuxièmement, la recherche s'effectue sur un instantané de l'état ; à la fin, le serveur vérifie que le hash n'a pas changé avant d'appliquer le coup. Si l'état a changé, la réponse porte le drapeau `stale` et le coup n'est pas appliqué. Troisièmement, un corps JSON invalide produit un code 400, et un coup qui n'est pas un entier produit également un code 400 ; une exception interne produit un code 500 avec un message.

Le changement de stratégie reconstruit l'objet joueur, ce qui vide mécaniquement sa table de transposition. C'est un choix conservateur : une table construite avec une autre fonction d'évaluation n'est pas réutilisable, car les valeurs stockées dépendent de l'évaluation. Le changement de budget ou de profondeur, en revanche, met à jour les paramètres du joueur existant sans vider la table.

Côté navigateur, le plateau est une grille de 64 cellules ; les cases légales sont surlignées et un clic applique le coup. Le panneau affiche le tour, le score, le numéro de coup et l'état terminal. Les sélecteurs permettent de choisir les profils noir et blanc, la stratégie, le budget et la profondeur. Les boutons « Coup IA », « Auto IA vs IA », « Pause » et « Nouvelle partie » couvrent les usages de démonstration. Pendant une recherche, l'indicateur « IA réfléchit… » est affiché ; le panneau « Dernier coup IA » présente le coup, l'évaluation, les nœuds, les évals, le temps et la profondeur atteinte. L'historique conserve les coups joués.

La pause mérite une précision. Le bouton « Pause » arrête la planification des coups suivants dans le mode automatique ; il n'interrompt pas une requête déjà envoyée au serveur, car le navigateur ne peut pas annuler proprement une requête synchrone côté serveur. Le comportement observable est donc : la recherche en cours se termine, son résultat est appliqué, puis plus aucun coup n'est déclenché. C'est suffisant pour la démonstration et cela évite d'introduire un mécanisme d'annulation complexe dans un serveur volontairement minimal.

Les figures 1 et 2 montrent l'interface. La figure 1 est le plateau avec les coups légaux surlignés ; la figure 2 est le panneau d'analyse après un coup de l'IA.

> **\[CAPTURE D'ÉCRAN — Figure 1\]**
> **À capturer :** la page web complète, plateau 8 × 8 au début d'une partie, avec les quatre pions initiaux, les cases légales surlignées et le panneau de droite visible.
> **Commande / manipulation :** lancer `python web/server.py 8000`, ouvrir `http://localhost:8000`, laisser les profils par défaut (noir « IA Mixte », blanc « Humain »).
> **Légende à conserver :** Figure 1 — Interface web : plateau initial et coups légaux surlignés.

> **\[CAPTURE D'ÉCRAN — Figure 2\]**
> **À capturer :** le panneau « Dernier coup IA » après un coup, avec les champs Coup, Eval, Nœuds, Évals, Temps ms et Profondeur renseignés.
> **Commande / manipulation :** dans l'interface, cliquer sur « Coup IA », attendre la fin de la recherche, puis capturer le panneau de droite.
> **Légende à conserver :** Figure 2 — Interface web : panneau d'analyse d'un coup de l'IA.

## 2.9 Extensions prévues

Le sujet propose trois extensions : l'apprentissage par renforcement, la mémorisation des parties et la journalisation des évaluations. Les deux dernières sont implémentées, la première ne l'est pas.

La mémorisation des parties est assurée par le harnais, qui écrit pour chaque partie un fichier `runs/games/<id>.txt` contenant une ligne d'en-tête et une ligne par coup au format `ply;joueur;coup;eval_score`. La commande `python cli.py replay runs/games/<id>.txt` relit ce fichier, vérifie la légalité de chaque coup et rejoue la partie en affichant le score après chaque coup. C'est une extension du sujet, mais elle sert aussi de test d'intégration : un fichier rejoué sans erreur prouve que la notation, la génération des coups et l'application des retournements sont cohérentes.

La journalisation des évaluations est assurée par `runs/moves.csv`, qui contient une ligne par coup joué par un joueur, avec le score d'évaluation, le nombre de nœuds, le nombre d'évaluations, le temps, la profondeur atteinte, le drapeau de time-out et le nombre de succès de table. Ce fichier permet d'analyser finement le comportement de chaque stratégie sans instrumenter le code.

L'apprentissage par renforcement n'est pas implémenté. Aucun poids n'est ajusté après une partie, aucune partie d'auto-apprentissage n'est lancée, et `new_game` vide la table de transposition. Le sujet le présente comme une extension possible, pas comme une exigence ; le rapport ne revendique donc aucun gain d'apprentissage. Les pistes envisagées seraient l'ajustement des poids de la grille positionnelle par descente de gradient sur des parties auto-jouées, ou l'apprentissage d'une fonction de valeur par régression, mais elles sortent du périmètre livré.

D'autres extensions techniques sont identifiables : table de transposition avec remplacement et bornes exactes/supérieures/inférieures, recherche aspiration, tri des coups par history heuristic, ou parallélisation de la racine. Aucune n'est implémentée. Elles sont mentionnées pour situer le travail, pas pour suggérer qu'elles ont été mesurées.

# 3. Implémentation

## 3.1 Architecture et contrat d'interface

Le projet est organisé autour de deux modules et d'un contrat. Le module A regroupe le moteur, les évaluations, les joueurs humains, le harnais, les campagnes, la ligne de commande, les tests et l'interface web. Le module B regroupe la recherche et ses mesures. Le contrat `CONTRACT.md`, version 1.1, fixe les structures, les signatures, les conventions de signe, les formats de sortie et les responsabilités. Il est la source de vérité en cas de désaccord entre le code et les attentes.

La frontière entre les modules est la fonction d'évaluation `eval(state, player)`. Le module A fournit une fabrique `make_evaluator(name, engine)` qui renvoie une fonction pour l'une des quatre stratégies. Le module B ne connaît que cette signature : il reçoit un état et un joueur, et obtient un flottant. Cette frontière permet de tester la recherche avec une évaluation triviale, de changer de stratégie sans toucher à la recherche, et de comparer les stratégies à algorithme constant.

Les deux types partagés sont `State` et `MoveResult`. `State` est produit par le moteur et consommé par l'évaluateur et la recherche. `MoveResult` est produit par un joueur et consommé par le harnais ; il contient le coup, le score d'évaluation, les compteurs de nœuds et d'évaluations, le temps, la profondeur atteinte, le drapeau de time-out et le nombre de succès de table. Le harnais ne connaît que l'interface `Player` (`new_game` et `choose_move`), ce qui rend l'humain et l'IA interchangeables.

Le flux d'une partie est le suivant. Le harnais crée l'état initial, appelle `new_game` sur les deux joueurs, puis boucle : il demande les coups légaux au moteur, applique automatiquement une passe si la liste vaut `[PASS]`, sinon il appelle `choose_move` sur le joueur au trait, vérifie la légalité du coup, applique le coup, journalise le résultat, et s'arrête lorsque l'état est terminal. Un coup illégal entraîne un forfait et une journalisation sur la sortie d'erreur. Ce flux est identique pour une partie humain contre IA et pour une partie IA contre IA.

```text
config.py ──► engine.py ──► evals.py ──► agent.py
                 │                          │
                 ├──► human.py ─────────────┤
                 │                          ▼
                 └──► harness.py ◄──── players.py
                          │
                          ├──► cli.py
                          ├──► campaigns.py
                          └──► web/server.py ──► web/index.html
```

Le schéma ci-dessus résume les dépendances. Les flèches vont du fournisseur vers le consommateur. `config.py` ne dépend de rien ; `engine.py` dépend de `config.py` ; `evals.py` dépend de `config.py` et reçoit le moteur en paramètre ; `agent.py` dépend de `config.py` et de l'évaluateur ; `harness.py` dépend du moteur et des joueurs ; `cli.py` et `campaigns.py` assemblent le tout ; le serveur web réutilise les mêmes briques.

## 3.2 Module A

Le moteur (`engine.py`) implémente les règles décrites à la section 2.3. Il est volontairement sans dépendance externe et sans état global mutable, à l'exception de la table Zobrist construite à l'initialisation. La table est déterministe : la graine est fixe, donc deux exécutions produisent les mêmes hashs. Les méthodes publiques sont celles du contrat ; les méthodes préfixées par un souligné sont internes.

Les évaluations (`evals.py`) implémentent les quatre stratégies. Elles sont pures : elles ne modifient ni l'état ni le moteur. La stratégie de mobilité reçoit le moteur pour appeler `mobility` ; les autres l'ignorent. La fabrique `make_evaluator` lève `ValueError` si le nom est inconnu, ce qui évite les erreurs silencieuses dans les profils JSON.

Les joueurs (`human.py`, `players.py`) sont construits à partir de profils. Un profil humain ne demande qu'un nom. Un profil IA demande une stratégie, un algorithme, une profondeur, un budget, une graine et deux drapeaux (`use_tt`, `reuse_tree`). La fabrique `make_profile_player` lit `players_config.json` et lève `ValueError` si le profil est inconnu. Les profils livrés sont `human`, `mixed_ai`, `positional_ai`, `absolute_ai` et `mobility_ai` ; les quatre profils IA utilisent Alpha-Bêta, une profondeur de 6 demi-coups et un budget de 1 000 ms.

Le harnais (`harness.py`) déroule une partie et écrit trois sorties. `runs/moves.csv` contient une ligne par coup joué par un joueur, passes automatiques exclues. `runs/matches.csv` contient une ligne par partie. `runs/games/<id>.txt` contient une ligne d'en-tête et une ligne par coup, dans un format lisible par l'humain et rejouable. Les colonnes sont fixées par le contrat ; les tableaux 6 et 7 les récapitulent.

**Tableau 6 — Colonnes de `runs/moves.csv`**

| Colonne | Sens |
|---|---|
| `contract_version` | version du contrat, `1.1` |
| `game_id` | identifiant de la partie |
| `ply` | numéro du demi-coup |
| `player` | couleur du joueur (`1` noir, `2` blanc) |
| `player_name` | nom lisible du joueur |
| `move` | coup joué (0..63, ou -1 pour une passe) |
| `eval_score` | valeur de la racine pour ce coup |
| `nodes` | nœuds générés pendant ce coup |
| `evals` | appels à l'évaluateur pendant ce coup |
| `time_ms` | temps de calcul en millisecondes |
| `depth_reached` | plus grande profondeur entièrement terminée |
| `timed_out` | `True` si la recherche a été coupée |
| `tt_hits` | succès de lecture dans la table |

**Tableau 7 — Colonnes de `runs/matches.csv`**

| Colonne | Sens |
|---|---|
| `contract_version` | version du contrat |
| `game_id` | identifiant de la partie |
| `seed` | graine de la partie |
| `black_name`, `white_name` | noms des joueurs |
| `black_algo`, `white_algo` | algorithmes utilisés |
| `black_eval`, `white_eval` | stratégies d'évaluation |
| `max_depth` | profondeur maximale en demi-coups |
| `time_budget_ms` | budget temps par coup |
| `black_score`, `white_score` | score final |
| `winner` | `1`, `2` ou `0` pour un nul |
| `n_plies` | nombre de demi-coups joués |
| `timeout_violations` | nombre de dépassements au-delà de 1,10 × budget |

La ligne de commande (`cli.py`) accepte deux profils, un nombre de parties et une graine optionnelle : `python cli.py <noir> <blanc> <n> --seed 42`. Elle accepte également `python cli.py replay <fichier>`, qui rejoue une partie en vérifiant la légalité de chaque coup. Les campagnes (`campaigns.py`) organisent un round-robin sur les quatre stratégies : deux parties par confrontation, couleurs alternées, profondeur 3, budget 10 000 ms, graine 0. Le script imprime deux tableaux et écrit `runs/campaign_summary.md`.

L'interface web (`web/server.py`, `web/index.html`) est décrite à la section 2.8. Elle réutilise les mêmes fabriques de joueurs et le même moteur ; elle n'implémente aucune règle du jeu. C'est un choix délibéré : une interface qui dupliquerait les règles finirait par diverger du moteur.

Les tests (`tests.py`) sont exécutés par `python tests.py`. Ils ne dépendent d'aucun framework : des assertions et des impressions suffisent. Ce choix réduit les dépendances et rend le test exécutable sur n'importe quelle installation Python 3.11+. Les résultats sont présentés à la section 4.2.

## 3.3 Module B

L'état livré du module B contient un agent Alpha-Bêta à approfondissement itératif. L'agent est construit avec un moteur, un évaluateur, un algorithme, une profondeur maximale, un budget temps, une graine et un nom. Le constructeur refuse tout algorithme autre que `alphabeta` en levant `NotImplementedError` ; les variantes Min-Max pur et NegaMax ne sont pas implémentées.

La recherche s'effectue en deux niveaux. `choose_move` gère l'horloge, l'approfondissement et les compteurs. `_search_root` parcourt les coups de la racine, applique chacun, appelle `_alpha_beta` sur l'enfant et conserve le meilleur score. `_alpha_beta` est la récursion principale : elle traite d'abord les cas terminaux et la profondeur nulle, puis la table de transposition, puis l'ordonnancement, puis l'alternance maximisation/minimisation selon que le joueur au trait est le joueur racine ou non.

La table de transposition est un dictionnaire indexé par `state.hash`. Chaque valeur est un tuple `(black, white, player, depth, score, move)`. Une lecture vérifie l'identité complète et la profondeur ; une entrée trop superficielle n'est pas utilisée pour couper, mais son coup peut encore servir à l'ordonnancement. Une écriture remplace l'entrée existante. Le compteur `tt_hits` n'est incrémenté que lorsqu'une valeur est effectivement retournée.

L'ordonnancement des coups suit quatre priorités : le coup de la table, le meilleur coup du tour précédent, les coins, puis les autres coups par indice croissant. Les doublons sont éliminés. Cet ordre est déterministe, ce qui contribue à la reproductibilité : à état, profondeur et graine identiques, l'agent explore les mêmes branches dans le même ordre.

Le time-out est vérifié à la racine et dans chaque nœud. Lorsqu'une vérification échoue, la fonction renvoie la meilleure valeur courante si elle existe, sinon une évaluation statique. La racine renvoie le meilleur coup examiné ; si la profondeur a été interrompue, ce peut être un coup partiel, mais il reste légal. Le drapeau `timed_out` signale une interruption de la recherche ; il ne prouve pas à lui seul un dépassement mesuré au-delà de la tolérance du harnais.

Les compteurs sont remis à zéro au début de chaque `choose_move`. `nodes` compte les appels à `apply_move` effectués par la recherche, `evals` compte les appels à l'évaluateur, `tt_hits` compte les lectures réussies. Cette définition est celle du contrat, et elle est identique pour tous les algorithmes, ce qui rend les comparaisons valides. Le nombre de nœuds n'est donc pas le nombre d'appels récursifs : un nœud terminal ou une coupure de table ne génère pas d'appel à `apply_move`.

Les variantes Min-Max pur et NegaMax, leurs tests d'équivalence et leurs mesures de performance sont du ressort du dev B. Les sections 4.3 et 4.4 leur sont réservées ; elles contiennent des blocs de rédaction et des tableaux vides, et aucune valeur n'y est anticipée.

## 3.4 Reproductibilité et configuration

La reproductibilité repose sur cinq choix. Premièrement, la graine Zobrist est fixe (`0xC0FFEE`), donc les hashs sont identiques d'une exécution à l'autre. Deuxièmement, chaque agent reçoit une graine explicite, utilisée pour son générateur aléatoire ; l'agent livré n'utilise ce générateur que pour l'initialisation, car l'ordonnancement est déterministe. Troisièmement, les profils de joueurs sont déclarés dans `players_config.json`, et les paramètres par défaut dans `config.py` ; il n'y a pas de valeur magique dispersée dans le code. Quatrièmement, l'ordre des coups légaux est trié par indice, et l'ordonnancement de recherche est déterministe. Cinquièmement, le projet n'utilise que la bibliothèque standard, ce qui élimine les variations de version de dépendances.

Les paramètres principaux sont `BOARD_SIZE = 8`, `CELL_COUNT = 64`, `EVALUATION_BOUND = 1000`, `TERMINAL_SCORE_BASE = 10000`, `EARLY_MOVES = 22`, `ENDGAME_EMPTIES = 12`, `DEFAULT_STRATEGY = "mixed"`, `DEFAULT_ALGO = "alphabeta"`, `DEFAULT_DEPTH = 6`, `DEFAULT_BUDGET_MS = 1000`, `TIME_TOLERANCE = 1.10`, `ZOBRIST_SEED = 0xC0FFEE` et `OUTPUT_DIR = "runs"`. Ces valeurs sont lues par les modules ; les modifier dans `config.py` suffit à changer le comportement par défaut.

La campagne est lancée par `python campaigns.py`. Elle utilise 2 parties par confrontation, une profondeur de 3 demi-coups, un budget de 10 000 ms et une graine de 0. Deux exécutions successives produisent les mêmes résultats, ce qui a été vérifié. L'arborescence du projet est donnée à la figure 8 et l'historique Git à la figure 9, toutes deux regroupées en annexe D. Cette reproductibilité est une condition de validité des comparaisons : sans elle, une différence de score pourrait être attribuée à une stratégie alors qu'elle ne serait qu'un effet de l'aléa.

# 4. Validation expérimentale

## 4.1 Protocole et critères

La validation poursuit quatre objectifs : vérifier la conformité du moteur, vérifier la conformité des algorithmes, comparer les stratégies, et observer le comportement en partie humaine. Chaque objectif a son propre protocole, car les critères ne sont pas les mêmes.

Pour le moteur, le critère est la conformité à des valeurs de référence indépendantes : perft, antisymétrie, bornes, cohérence du hash, règles de passe et de fin, retournements multi-directions, rejet des coups illégaux, notation. Un test qui passe ne prouve pas l'absence de bug, mais un perft correct à profondeur 6 rend une erreur de génération très improbable.

Pour les algorithmes, le critère est l'équivalence de valeur à profondeur égale et la comparaison des coûts. Min-Max, Alpha-Bêta et NegaMax doivent renvoyer la même valeur et le même coup sur un jeu de positions, seuls les nœuds et le temps devant varier. Le protocole exact, le nombre de positions et les seuils sont définis par le dev B et documentés dans les sections 4.3 et 4.4.

Pour les stratégies, le critère est le résultat des parties, à profondeur, budget, graine et ouverture identiques. Les quatre stratégies s'affrontent en round-robin, deux parties par confrontation, avec alternance des couleurs. Une victoire vaut 1, une défaite 0, un nul 0,5 dans l'analyse, mais les tableaux présentent les trois colonnes séparément pour ne pas masquer les nuls. Les métriques secondaires sont le nombre de nœuds, le temps par coup, la profondeur atteinte et le nombre de violations de temps.

Pour la partie humaine, le critère est qualitatif : légalité des coups proposés, lisibilité de l'interface, réactivité, et capacité à terminer une partie sans erreur. Un tableau de parties sera rempli par le dev B ou lors des tests finaux ; il est laissé vide pour ne pas inventer de résultats.

Deux précautions méthodologiques s'appliquent à toutes les comparaisons. Premièrement, une partie n'est pas une observation indépendante : les coups d'une même partie sont corrélés, et deux parties avec la même ouverture ne valent pas deux expériences indépendantes. Les conclusions portent donc sur un petit échantillon et doivent être lues comme des tendances, pas comme des estimations précises. Deuxièmement, la profondeur effective peut différer de la profondeur demandée si le budget temps est atteint. La campagne évite ce problème en utilisant un budget large ; les tests de time-out l'exploitent au contraire volontairement.

## 4.2 Tests de conformité du moteur

Les tests sont exécutés par `python tests.py`. Le tableau 8 récapitule les neuf tests, ce qu'ils vérifient et leur résultat. Tous passent, et le programme affiche `TOUT EST OK`.

**Tableau 8 — Tests de conformité du moteur**

| Test | Ce qui est vérifié | Résultat |
|---|---|---|
| `test_perft` | comptage des feuilles aux profondeurs 1 à 6 : 4, 12, 56, 244, 1 396, 8 200 | OK |
| `test_symmetry_and_bounds` | `eval(s, p) == -eval(s, opp(p))` et `abs(eval) < 1 000` pour les quatre stratégies | OK |
| `test_hash_consistency` | hash incrémental égal au hash recalculé après un coup | OK |
| `test_pass_rule` | `[PASS]` lorsque le joueur au trait n'a aucun coup, passe qui change le joueur sans changer le plateau | OK |
| `test_terminal` | plateau plein, `legal_moves == []`, `is_terminal` vrai, perft à 1 égal à 1 | OK |
| `test_multi_direction_flips` | retournements simultanés dans plusieurs directions | OK |
| `test_illegal_moves` | rejet des coups hors plateau, occupés ou sans encadrement, et de la passe illégale | OK |
| `test_notation` | aller-retour `to_notation`/`from_notation` sur les 64 cases, rejet des notations invalides | OK |
| `test_hash_incremental` | hash incrémental égal au hash recalculé sur 50 parties aléatoires | OK |

Le test de passe mérite un commentaire. Il utilise une position construite par exploration aléatoire, dans laquelle seule la case a1 est vide, les noirs sont au trait sans coup disponible et les blancs en ont un. Le test vérifie que `legal_moves` renvoie exactement `[PASS]`, que la passe change le joueur au trait, que `move_number` reste inchangé et que le hash est cohérent. C'est un cas limite important : une implémentation naïve renverrait `[]` et déclarerait la partie terminée prématurément.

Le test de retournements multi-directions utilise une position issue d'une partie aléatoire après deux coups. Blanc joue c3 et retourne des pions vers le sud et le sud-est. Le test vérifie les deux bitboards complets, le joueur suivant, le numéro de coup et le hash. Une erreur de retournement dans une seule direction serait détectée.

Le test de hash incrémental joue 50 parties aléatoires complètes et vérifie, après chaque coup, l'égalité entre le hash incrémental et le hash recalculé depuis zéro. C'est le test le plus coûteux et le plus convaincant pour la table Zobrist : il couvre les placements, les retournements, les passes et les fins de partie.

La figure 3 montre la sortie des tests. Elle sert de preuve d'exécution et de référence pour la relecture.

> **\[CAPTURE D'ÉCRAN — Figure 3\]**
> **À capturer :** la sortie complète de `python tests.py`, depuis les lignes `1 4 4` jusqu'à `TOUT EST OK`.
> **Commande / manipulation :** `cd` dans le dossier du projet, puis `python tests.py`.
> **Légende à conserver :** Figure 3 — Sortie des tests de conformité du moteur.

## 4.3 Tests de conformité des algorithmes

Cette section est réservée au module B. Elle doit vérifier que les trois formulations de la recherche — Min-Max pur, Alpha-Bêta et NegaMax — produisent la même valeur et le même coup à profondeur égale, puis que la table de transposition et le time-out respectent le contrat. Aucun résultat n'est avancé ici : les variantes pures ne sont pas implémentées dans l'état livré, et le rapport ne doit pas confondre une intention avec une mesure.

> **\[HABIB AIDARA — DEV B — À RÉDIGER\]**
> **Ce qu'il faut écrire :** implémenter Min-Max pur et NegaMax dans `agent.py`, puis rédiger le protocole d'équivalence (mêmes valeur et coup à profondeur égale sur un jeu de positions), le test de la table de transposition (même `eval_score` avec et sans table, seuls `nodes` et `time_ms` changent), le test du respect du temps (`time_ms <= 1,10 * budget`, coup légal renvoyé même avec un budget minuscule), le test d'indépendance de deux agents et le test de `new_game`.
> **Où trouver les données :** `agent.py` (implémentation de référence Alpha-Bêta), `CONTRACT.md` §5 et §9 (règles et tests attendus), `runs/moves.csv` (colonnes `nodes`, `evals`, `time_ms`, `depth_reached`, `timed_out`, `tt_hits`), `tests.py` (style des tests du module A).
> **Critère de validation :** sur au moins 100 positions, `minimax == alphabeta == negamax` en valeur et en coup à profondeur égale ; avec et sans table, `eval_score` identique ; sur 20 coups à budget court, aucune violation au-delà de 1,10 × budget et toujours un coup légal ; après un coup joué par un agent, la table de l'autre agent est vide ; après `new_game`, les résultats sont identiques pour une même graine.

**Tableau 9 — Tests de conformité des algorithmes (à compléter par le dev B)**

| Test | Attendu | Résultat |
|---|---|---|
| Alpha-Bêta = Min-Max | même valeur et même coup à profondeur égale, 100 positions | — |
| NegaMax = Min-Max | même valeur et même coup à profondeur égale, 100 positions | — |
| Table activée ou non | même `eval_score`, `nodes` et `time_ms` différents | — |
| Respect du temps | `time_ms <= 1,10 * budget`, coup légal garanti | — |
| Deux agents indépendants | le cache de l'autre agent reste vide | — |
| `new_game` | cache vidé, résultats identiques à graine égale | — |

## 4.4 Comparaison des algorithmes

Cette section est également réservée au module B. Elle doit comparer les trois formulations sur les mêmes positions et avec les mêmes critères : valeur retournée, coup choisi, nombre de nœuds, temps de calcul et profondeur atteinte. La comparaison n'a de sens que si les compteurs sont définis de la même façon, ce que le contrat impose : `nodes` compte les appels à `apply_move`, `evals` les appels à l'évaluateur, et le temps est mesuré avec `time.perf_counter()`.

> **\[HABIB AIDARA — DEV B — À RÉDIGER\]**
> **Ce qu'il faut écrire :** un tableau comparatif Minimax / Alpha-Bêta / NegaMax (nœuds moyens, temps moyen, valeur identique, coup identique), une lecture du gain de l'élagage à profondeur fixe, une lecture du gain de la table de transposition, et une discussion de la lisibilité du code NegaMax par rapport à Minimax. Ajouter les captures de comparaison (figures 10 à 12) et commenter les écarts.
> **Où trouver les données :** exécutions de `agent.py` sur un jeu de positions figé, `runs/moves.csv`, `runs/matches.csv`, et les scripts de mesure à ajouter dans le module B.
> **Critère de validation :** les trois algorithmes renvoient la même valeur et le même coup à profondeur égale ; Alpha-Bêta explore strictement moins de nœuds que Min-Max sur les positions de test ; la table réduit les nœuds sans changer la valeur ; les temps sont mesurés sur la même machine et le même jeu de positions.

**Tableau 10 — Comparaison des algorithmes (à compléter par le dev B)**

| Algorithme | Profondeur | Positions | Nœuds moyens | Temps moyen (ms) | Valeur identique | Coup identique |
|---|---:|---:|---:|---:|---|---|
| Min-Max | — | — | — | — | — | — |
| Alpha-Bêta | — | — | — | — | — | — |
| NegaMax | — | — | — | — | — | — |

Les figures 10 à 12 sont réservées aux captures de cette comparaison : courbe ou tableau des nœuds, comparaison Min-Max / Alpha-Bêta, puis comparaison NegaMax. Leurs blocs sont regroupés en annexe D avec les autres captures.

## 4.5 Comparaison des stratégies

La campagne compare les quatre stratégies en round-robin. Chaque confrontation se joue deux fois, avec alternance des couleurs, à profondeur 3 demi-coups, budget 10 000 ms et graine 0. Il y a 12 confrontations ordonnées, donc 24 parties. Chaque stratégie joue 12 parties. Le tableau 11 donne le bilan global, le tableau 12 les confrontations directes.

**Tableau 11 — Bilan du round-robin (24 parties, profondeur 3, graine 0)**

| Stratégie | Victoires | Défaites | Nulles |
|---|---:|---:|---:|
| Positionnelle | 10 | 0 | 2 |
| Absolue | 0 | 12 | 0 |
| Mobilité | 6 | 4 | 2 |
| Mixte | 6 | 6 | 0 |

**Tableau 12 — Confrontations directes (victoires-nulles-défaites de la ligne)**

| Noir \ Blanc | Positionnelle | Absolue | Mobilité | Mixte |
|---|---|---|---|---|
| Positionnelle | — | 2-0-0 | 1-1-0 | 2-0-0 |
| Absolue | 0-0-2 | — | 0-0-2 | 0-0-2 |
| Mobilité | 0-1-1 | 2-0-0 | — | 1-0-1 |
| Mixte | 0-0-2 | 2-0-0 | 1-0-1 | — |

La lecture des tableaux appelle plusieurs remarques. La stratégie positionnelle est la seule invaincue : 10 victoires, 2 nulles, aucune défaite. Elle bat l'absolue et la mixte sur les deux parties, et partage avec la mobilité (une victoire, un nul). La stratégie absolue perd ses 12 parties, ce qui confirme le caractère myope du comptage de pions à Othello : accumuler des pions au début expose des retournements et réduit la mobilité. La stratégie de mobilité est positive (6 victoires, 4 défaites, 2 nulles) et bat nettement l'absolue, mais elle ne domine pas la positionnelle. La stratégie mixte termine à l'équilibre (6 victoires, 6 défaites) : elle bat l'absolue sur toutes ses parties, perd contre la positionnelle sur toutes ses parties et échange une victoire et une défaite avec la mobilité.

Ces résultats ne sont pas une hiérarchie absolue. Ils dépendent de la profondeur, de la graine, des seuils de la stratégie mixte et de l'échantillon. En particulier, la mixte utilise la positionnelle en début de partie, ce qui devrait lui donner un avantage structurel ; si elle perd contre la positionnelle, c'est que sa bascule vers la mobilité ou vers l'absolue dégrade la cohérence de son jeu. La mobilité, de son côté, valorise les coins avec un coefficient 10 et les pions avec un coefficient 1 ; ce dosage est une heuristique, pas un optimum démontré.

Le nombre total de parties est faible : 24 parties, dont 2 nulles, soit 22 parties décisives. Aucun test statistique n'est appliqué, et les intervalles de confiance seraient larges. Les conclusions doivent donc être lues comme des tendances robustes qualitativement — l'absolue est clairement la plus faible, la positionnelle clairement la plus forte dans ce cadre — et non comme des estimations précises de force relative.

La figure 4 montre la sortie de la campagne et le fichier `runs/campaign_summary.md`. Elle permet de vérifier que les tableaux du rapport correspondent aux sorties du programme.

> **\[CAPTURE D'ÉCRAN — Figure 4\]**
> **À capturer :** la sortie console de `python campaigns.py`, avec les deux tableaux, puis le contenu de `runs/campaign_summary.md`.
> **Commande / manipulation :** `cd` dans le dossier du projet, puis `python campaigns.py` ; ouvrir ensuite `runs/campaign_summary.md`.
> **Légende à conserver :** Figure 4 — Campagne round-robin : bilan et confrontations directes.

## 4.6 Humain contre IA

La partie humaine se joue de deux façons : en terminal avec `python cli.py human mixed_ai`, ou dans l'interface web avec le profil blanc « Humain » et le profil noir « IA Mixte ». Dans les deux cas, le moteur vérifie la légalité du coup, le harnais journalise la partie et l'interface affiche les coups légaux.

Le protocole de test humain est simple : jouer au moins trois parties, dont une contre chaque stratégie, en notant le résultat, le nombre de coups et les difficultés rencontrées. Le tableau 13 est prévu pour ces observations ; il est laissé vide, car aucun résultat humain n'a été mesuré au moment de la rédaction. Les figures 5 et 6 montrent respectivement une session en ligne de commande et une partie terminée dans l'interface.

**Tableau 13 — Parties humain contre IA (à compléter)**

| Partie | Profil IA | Couleur humaine | Résultat | Nombre de coups | Remarques |
|---|---|---|---:|---:|---|
| 1 | — | — | — | — | — |
| 2 | — | — | — | — | — |
| 3 | — | — | — | — | — |

> **\[CAPTURE D'ÉCRAN — Figure 5\]**
> **À capturer :** une session `python cli.py human mixed_ai` avec les coups légaux affichés, une saisie de coup et la réponse de l'IA.
> **Commande / manipulation :** lancer `python cli.py human mixed_ai`, jouer un coup en notation algébrique (par exemple `d3`), laisser l'IA répondre.
> **Légende à conserver :** Figure 5 — Partie humain contre IA en ligne de commande.

> **\[CAPTURE D'ÉCRAN — Figure 6\]**
> **À capturer :** une partie terminée dans l'interface web, avec le score final, l'indicateur « Terminé : Oui » et l'historique complet.
> **Commande / manipulation :** lancer `python web/server.py 8000`, jouer une partie jusqu'à la fin (ou utiliser « Auto IA vs IA »), puis capturer le plateau et le panneau.
> **Légende à conserver :** Figure 6 — Partie humain contre IA terminée dans l'interface web.

## 4.7 Synthèse

La validation du moteur est complète et concluante : les neuf tests passent, le perft coïncide avec les valeurs de référence jusqu'à la profondeur 6, et le hash incrémental résiste à 50 parties aléatoires. La validation des stratégies est concluante mais limitée : elle montre une hiérarchie nette entre la positionnelle et l'absolue, et un classement intermédiaire entre la mobilité et la mixte. La validation des algorithmes reste à faire : les variantes Min-Max pur et NegaMax ne sont pas implémentées, et aucune mesure comparative ne peut être affirmée avant leur livraison.

Le notebook `Othello_Colab.ipynb` reprend les commandes principales pour une exécution dans Google Colab. Il sert de support de démonstration et de reproduction sur une machine sans installation locale. La figure 7 en montre l'ouverture.

> **\[CAPTURE D'ÉCRAN — Figure 7\]**
> **À capturer :** le notebook `Othello_Colab.ipynb` ouvert dans Google Colab, avec la première cellule visible et le bouton d'exécution.
> **Commande / manipulation :** ouvrir le notebook dans Colab, ou l'importer depuis le dépôt, puis capturer la première cellule avant exécution.
> **Légende à conserver :** Figure 7 — Notebook Colab du projet.

# 5. Discussion

Le projet atteint l'objectif principal : un joueur artificiel complet, capable de jouer contre un humain et contre un autre programme, avec des règles validées et des résultats reproductibles. La séparation en deux modules et le contrat écrit ont joué un rôle central. Ils ont permis de tester le moteur indépendamment de la recherche, de remplacer une stratégie sans toucher aux règles, et de garantir que deux agents ne partagent aucun état. Le contrat a également imposé une définition uniforme des compteurs, condition nécessaire pour que les comparaisons de nœuds et de temps aient un sens.

La campagne apporte une leçon conforme à la théorie du jeu. La stratégie absolue, qui maximise le nombre de pions, est la plus faible : à Othello, le matériel immédiat n'est pas un bon indicateur de la qualité positionnelle. La stratégie positionnelle, qui valorise les coins et pénalise les cases X et C, domine. La mobilité, qui cherche à priver l'adversaire de coups, est compétitive mais ne surclasse pas la positionnelle dans ce cadre. La mixte, qui combine les trois, ne réalise pas la somme de leurs avantages : une bascule mal calibrée peut produire un jeu moins cohérent que chacune de ses composantes.

Plusieurs limites doivent être reconnues. Premièrement, seul Alpha-Bêta est implémenté. Les variantes Min-Max pur et NegaMax, leurs tests d'équivalence et leurs mesures de performance sont attendues du module B ; le rapport ne les anticipe pas. Deuxièmement, l'échantillon de la campagne est petit : 24 parties, deux par confrontation, à une seule profondeur. Les résultats sont des tendances, pas des estimations statistiques. Troisièmement, les poids de la grille positionnelle et les coefficients de la mobilité sont fixés à la main, sans calibration systématique ; une recherche automatique de paramètres pourrait modifier le classement. Quatrièmement, la profondeur de 3 demi-coups est faible au regard des programmes d'Othello modernes, qui explorent beaucoup plus profondément grâce à des évaluations et des techniques plus riches. Cinquièmement, l'interface web maintient une partie globale : elle est adaptée à la démonstration, pas à plusieurs utilisateurs simultanés. Sixièmement, la tolérance de temps de 1,10 masque de légers dépassements ; elle est documentée et journalisée, mais elle reste une approximation.

Le projet ne revendique aucun apprentissage. `new_game` vide la table de transposition, aucun poids n'est ajusté après une partie et aucune partie d'auto-apprentissage n'est lancée. L'apprentissage par renforcement est une extension du sujet, pas une exigence, et il est traité comme une perspective à la section 2.9. Cette honnêteté méthodologique est préférable à une affirmation non étayée.

Les menaces sur la validité sont de trois ordres. La validité interne est bonne pour le moteur, grâce au perft et aux tests de règles ; elle est plus fragile pour les comparaisons de stratégies, à cause de la taille de l'échantillon et de l'absence de répétition avec plusieurs graines. La validité externe est limitée : les résultats valent pour cette implémentation, cette profondeur et ces poids, pas pour Othello en général. La validité de conclusion est limitée par l'absence de test statistique et par la corrélation entre coups d'une même partie.

Pour renforcer le travail, plusieurs ajouts seraient utiles : répéter la campagne avec plusieurs graines et plusieurs profondeurs, calculer des intervalles de confiance ou appliquer un test de proportion, calibrer les poids par recherche automatique, et implémenter les variantes de recherche pour comparer les coûts à valeur égale. Ces ajouts ne sont pas nécessaires pour valider le moteur, mais ils donneraient aux comparaisons une portée plus solide.

# 6. Conclusion

Le projet livre un moteur d'Othello correct, une famille de quatre évaluations, un agent Alpha-Bêta à approfondissement itératif avec table de transposition et time-out, un harnais de parties, une campagne reproductible et une interface web. Les tests de conformité du moteur passent intégralement, le perft coïncide avec les valeurs de référence, et la campagne de 24 parties produit des résultats reproductibles. La stratégie positionnelle termine première, la stratégie absolue dernière, et les stratégies de mobilité et mixte se situent entre les deux.

Le travail montre aussi les limites de l'exercice. Une évaluation heuristique simple, même bien construite, ne suffit pas à égaler un programme expert ; la profondeur de recherche reste modeste ; et la comparaison des algorithmes n'est pas encore complète. Les variantes Min-Max pur et NegaMax, ainsi que leurs mesures, restent à livrer par le module B. Une fois ces éléments ajoutés, le rapport disposera d'une comparaison complète entre formulation de la recherche et stratégie d'évaluation.

Les perspectives sont claires : implémenter et mesurer les variantes de recherche, répéter les campagnes avec plusieurs graines, calibrer les poids, et éventuellement explorer l'apprentissage par renforcement. Le socle actuel — moteur testé, contrat stable, harnais reproductible — rend ces extensions possibles sans remettre en cause l'architecture.

# 7. Bibliographie

- Allis, L. V. (1994). *Searching for Solutions in Games and Artificial Intelligence*. Thèse de doctorat, Rijksuniversiteit Limburg, Maastricht.
- André, J. (1990, révisé 2012). *Petites leçons de typographie*. Éditions du jobet. Version consultée : `http://jacques-andre.fr/faqtypo/lessons.pdf`.
- Knuth, D. E., et Moore, R. W. (1975). An analysis of alpha-beta pruning. *Artificial Intelligence*, 6(4), 293–326.
- Rosenbloom, P. S. (1982). A world-championship-level Othello program. *Artificial Intelligence*, 19(3), 279–320.
- Russell, S., et Norvig, P. (2021). *Artificial Intelligence: A Modern Approach* (4e éd.). Pearson.
- Zobrist, A. L. (1970). *A New Hashing Method with Application for Game Playing*. Technical Report 88, Computer Sciences Department, University of Wisconsin.

# 8. Annexes

## Annexe A — Code du module A

Les extraits ci-dessous sont tirés du code livré. Ils illustrent les choix structurants : état immuable, génération des coups, mise à jour incrémentale du hash et évaluation.

```python
@dataclass(frozen=True, slots=True)
class State:
    black: int
    white: int
    player: int
    move_number: int
    hash: int
```

```python
def legal_moves(self, state):
    moves = self._legal_moves_for(state.black, state.white, state.player)
    if moves:
        return moves
    opponent_moves = self._legal_moves_for(state.black, state.white, 3 - state.player)
    if opponent_moves:
        return [PASS]
    return []
```

```python
new_hash = state.hash ^ self.zobrist_table[move][player] ^ self.zobrist_side_key
# ...
new_hash ^= (self.zobrist_table[index][opponent]
             ^ self.zobrist_table[index][player])
```

```python
def eval_mobility(state, player, engine):
    own_moves = engine.mobility(state, player)
    other_moves = engine.mobility(state, opponent_of(player))
    own_bits = state.black if player == BLACK else state.white
    other_bits = state.white if player == BLACK else state.black
    own_corners = sum(1 for index in CORNER_INDICES if own_bits & (1 << index))
    other_corners = sum(1 for index in CORNER_INDICES if other_bits & (1 << index))
    own_pieces = _piece_count(own_bits)
    other_pieces = _piece_count(other_bits)
    return float((own_moves - other_moves) + 10 * (own_corners - other_corners)
                 + (own_pieces - other_pieces))
```

## Annexe B — Code du module B

Cette annexe est réservée au code de recherche comparée. Elle doit contenir les implémentations de Min-Max pur, d'Alpha-Bêta et de NegaMax, ainsi que les scripts de mesure. L'état livré contient l'Alpha-Bêta dans `agent.py` ; les deux autres variantes restent à ajouter.

> **\[HABIB AIDARA — DEV B — À RÉDIGER\]**
> **Ce qu'il faut écrire :** coller les extraits de code de Min-Max pur, d'Alpha-Bêta et de NegaMax, avec les signatures exactes et les commentaires de complexité. Ajouter le script de mesure des nœuds et du temps.
> **Où trouver les données :** `agent.py`, `CONTRACT.md` §5, et les fichiers de mesure produits par le module B.
> **Critère de validation :** le code compile, les tests d'équivalence passent, et chaque extrait correspond au fichier livré (aucun code inventé).

## Annexe C — Exemples de sorties

La sortie des tests, vérifiée lors de la rédaction, est la suivante.

```text
1 4 4
2 12 12
3 56 56
4 244 244
5 1396 1396
6 8200 8200
perft OK
symétrie + bornes OK
hash OK
passe OK
terminal OK
retournements multi-directions OK
coups illégaux OK
notation OK
hash incrémental OK
TOUT EST OK
```

Un fichier de partie commence par une ligne d'en-tête, puis une ligne par coup. L'extrait ci-dessous provient d'une partie de campagne.

```text
# game_id=camp_positional_vs_absolute_0 seed=0 contract=1.1
0;white;e3;3.0
1;black;f5;0.0
2;white;c6;3.0
3;black;c3;0.0
```

Le rejeu s'effectue par `python cli.py replay runs/games/<id>.txt`. La commande vérifie la légalité de chaque coup et affiche, pour chaque demi-coup, le joueur, la notation, le score d'évaluation et le score courant, puis le gagnant.

## Annexe D — Cahier d'expériences et captures

Cette annexe regroupe les captures d'écran référencées dans le corps du rapport. Chaque bloc indique ce qu'il faut capturer, la commande ou la manipulation, et la légende à conserver.

> **\[CAPTURE D'ÉCRAN — Figure 1\]**
> **À capturer :** la page web complète, plateau 8 × 8 au début d'une partie, avec les quatre pions initiaux, les cases légales surlignées et le panneau de droite visible.
> **Commande / manipulation :** lancer `python web/server.py 8000`, ouvrir `http://localhost:8000`, laisser les profils par défaut.
> **Légende à conserver :** Figure 1 — Interface web : plateau initial et coups légaux surlignés.

> **\[CAPTURE D'ÉCRAN — Figure 2\]**
> **À capturer :** le panneau « Dernier coup IA » après un coup, avec Coup, Eval, Nœuds, Évals, Temps ms et Profondeur renseignés.
> **Commande / manipulation :** dans l'interface, cliquer sur « Coup IA », attendre la fin de la recherche.
> **Légende à conserver :** Figure 2 — Interface web : panneau d'analyse d'un coup de l'IA.

> **\[CAPTURE D'ÉCRAN — Figure 3\]**
> **À capturer :** la sortie complète de `python tests.py`, jusqu'à `TOUT EST OK`.
> **Commande / manipulation :** `python tests.py`.
> **Légende à conserver :** Figure 3 — Sortie des tests de conformité du moteur.

> **\[CAPTURE D'ÉCRAN — Figure 4\]**
> **À capturer :** la sortie console de `python campaigns.py` et le contenu de `runs/campaign_summary.md`.
> **Commande / manipulation :** `python campaigns.py`, puis ouvrir le fichier de synthèse.
> **Légende à conserver :** Figure 4 — Campagne round-robin : bilan et confrontations directes.

> **\[CAPTURE D'ÉCRAN — Figure 5\]**
> **À capturer :** une session `python cli.py human mixed_ai` avec coups légaux, saisie et réponse de l'IA.
> **Commande / manipulation :** `python cli.py human mixed_ai`, jouer un coup.
> **Légende à conserver :** Figure 5 — Partie humain contre IA en ligne de commande.

> **\[CAPTURE D'ÉCRAN — Figure 6\]**
> **À capturer :** une partie terminée dans l'interface web, score final, indicateur terminal et historique.
> **Commande / manipulation :** `python web/server.py 8000`, jouer jusqu'à la fin.
> **Légende à conserver :** Figure 6 — Partie humain contre IA terminée dans l'interface web.

> **\[CAPTURE D'ÉCRAN — Figure 7\]**
> **À capturer :** le notebook `Othello_Colab.ipynb` ouvert dans Google Colab, première cellule visible.
> **Commande / manipulation :** ouvrir le notebook dans Colab ou l'importer depuis le dépôt.
> **Légende à conserver :** Figure 7 — Notebook Colab du projet.

> **\[CAPTURE D'ÉCRAN — Figure 8\]**
> **À capturer :** l'arborescence du projet, avec les fichiers Python, `web/`, `runs/`, les documents et le notebook.
> **Commande / manipulation :** `tree -L 2` ou `ls -R` à la racine du projet.
> **Légende à conserver :** Figure 8 — Arborescence du projet.

> **\[CAPTURE D'ÉCRAN — Figure 9\]**
> **À capturer :** l'historique Git, par exemple `git log --oneline --graph`, ou la page GitHub du dépôt.
> **Commande / manipulation :** `git log --oneline --graph` à la racine du projet, ou capture de la page GitHub.
> **Légende à conserver :** Figure 9 — Historique Git du projet.

> **\[CAPTURE D'ÉCRAN — Figure 10\]**
> **À capturer :** le tableau ou le graphique de comparaison des trois algorithmes (nœuds et temps).
> **Commande / manipulation :** exécuter le script de mesure du module B et capturer sa sortie.
> **Légende à conserver :** Figure 10 — Comparaison des algorithmes de recherche.

> **\[CAPTURE D'ÉCRAN — Figure 11\]**
> **À capturer :** la comparaison Min-Max / Alpha-Bêta à profondeur fixe, en nœuds et en temps.
> **Commande / manipulation :** exécuter le script de mesure du module B sur les positions de test.
> **Légende à conserver :** Figure 11 — Min-Max contre Alpha-Bêta : nœuds et temps.

> **\[CAPTURE D'ÉCRAN — Figure 12\]**
> **À capturer :** la comparaison NegaMax / Min-Max, valeur et coup identiques, coûts comparés.
> **Commande / manipulation :** exécuter le script de mesure du module B sur les positions de test.
> **Légende à conserver :** Figure 12 — NegaMax contre Min-Max : équivalence et coûts.

## Liste des figures

1. Interface web : plateau initial et coups légaux surlignés.
2. Interface web : panneau d'analyse d'un coup de l'IA.
3. Sortie des tests de conformité du moteur.
4. Campagne round-robin : bilan et confrontations directes.
5. Partie humain contre IA en ligne de commande.
6. Partie humain contre IA terminée dans l'interface web.
7. Notebook Colab du projet.
8. Arborescence du projet.
9. Historique Git du projet.
10. Comparaison des algorithmes de recherche.
11. Min-Max contre Alpha-Bêta : nœuds et temps.
12. NegaMax contre Min-Max : équivalence et coûts.

## Liste des tableaux

1. Indexation et notation des cases.
2. Champs de l'objet `State`.
3. Valeurs de perft depuis la position initiale.
4. Synthèse des quatre stratégies.
5. Grille des poids positionnels.
6. Colonnes de `runs/moves.csv`.
7. Colonnes de `runs/matches.csv`.
8. Tests de conformité du moteur.
9. Tests de conformité des algorithmes.
10. Comparaison des algorithmes.
11. Bilan du round-robin.
12. Confrontations directes.
13. Parties humain contre IA.
14. Répartition du travail et relecture croisée.

## Répartition du travail et relecture croisée

**Tableau 14 — Répartition du travail et relecture croisée**

| Bloc | Responsable | Relecteur |
|---|---|---|
| Moteur, structures, hash Zobrist | Théo Cornu | Habib Aidara |
| Évaluations (4 stratégies) | Théo Cornu | Habib Aidara |
| Harnais, formats de sortie | Théo Cornu | Habib Aidara |
| Campagnes et analyse des résultats | Théo Cornu | Habib Aidara |
| Tests de conformité du moteur | Théo Cornu | Habib Aidara |
| Interface web | Théo Cornu | Habib Aidara |
| Min-Max pur, Alpha-Bêta, NegaMax | Habib Aidara | Théo Cornu |
| Table de transposition, time-out | Habib Aidara | Théo Cornu |
| Mesures de performance et sections 4.3–4.4 | Habib Aidara | Théo Cornu |
| Contrat d'interface et relecture finale | Théo Cornu et Habib Aidara | — |



