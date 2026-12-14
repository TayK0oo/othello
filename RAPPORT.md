::: {custom-style="CoverTop"}
INSA Hauts-de-France\
Enseignant : R. Mandiau — Fondements de l'intelligence artificielle
:::

::: {custom-style="CoverType"}
Rapport de projet
:::

::: {custom-style="CoverTitle"}
Othello — joueur artificiel pour le jeu de plateau
:::

::: {custom-style="CoverSub"}
Moteur de règles, évaluations heuristiques et recherche Alpha-Bêta
:::

::: {custom-style="CoverText"}
Réalisé par :\
Théo Cornu\
Habib Aidara
:::

::: {custom-style="CoverText"}
Fondements de l'intelligence artificielle — semestre 6\
Année universitaire 2026-2027\
Date de remise : 2 décembre 2026\
Version du contrat d'interface : 1.1
:::

---

# Résumé

Ce rapport présente la conception, l'implémentation et l'évaluation d'un joueur artificiel pour le jeu d'Othello. Le moteur de règles repose sur deux bitboards de 64 bits et sur un état immuable ; il expose une API étroite (coups légaux, application d'un coup, test terminal, score, mobilité) et calcule un hash Zobrist incrémental qui sert de clé de mémorisation. Quatre fonctions d'évaluation zéro-somme et bornées sont définies : positionnelle, absolue, mobilité et mixte. La recherche livrée est un Alpha-Bêta à approfondissement itératif, doté d'une table de transposition, d'un ordonnancement des coups et d'un budget temps par coup ; sa sémantique est celle de Minimax. Une campagne reproductible de 24 parties, à profondeur fixe et graine fixe, compare les quatre stratégies : la stratégie positionnelle termine première (10 victoires, 0 défaite, 2 nulles) et la stratégie absolue dernière (0 victoire, 12 défaites). Les tests de conformité du moteur (perft, antisymétrie, bornes, hash, passe, fin de partie, retournements, notation) passent intégralement. Le module B, écrit en R, fournit cinq formulations de la recherche équivalentes sur 200 mesures et un match croisé de 404 parties, remporté à 80,3 %.

# Sommaire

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
      2.5.1 Profondeur et demi-coup
      2.5.2 Time-out
      2.5.3 Mémorisation des états
      2.5.4 Réutilisation au tour suivant
      2.5.5 Arbres distincts
   2.6 Améliorations
      2.6.1 Élagage alpha-bêta
      2.6.2 NegaMax
   2.7 Stratégies
      2.7.1 Stratégie positionnelle
      2.7.2 Stratégie absolue
      2.7.3 Stratégie de mobilité
      2.7.4 Stratégie mixte
      2.7.5 Synthèse comparée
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
7. Répartition du travail et relecture croisée
   7.1 Difficultés rencontrées
8. Bibliographie / Webographie
Annexes
   Annexe A — Code du module A
   Annexe B — Code du module B
   Annexe C — Exemples de sorties
   Annexe D — Cahier d'expériences et captures

# Liste des figures

1. Interface web : plateau initial et coups légaux surlignés.
2. Interface web : panneau d'analyse d'un coup de l'IA.
3. Sortie des tests de conformité du moteur.
4. Campagne round-robin : bilan et confrontations directes.
5. Partie humain contre IA en ligne de commande.
6. Partie humain contre IA terminée dans l'interface web.
7. Notebook Colab du projet.
8. Arborescence du projet.
9. Historique Git du projet.
10. Nœuds explorés par profondeur pour les cinq versions de la recherche.
11. Taux de victoire des quatre stratégies au tournoi du module B.
12. Score du module B selon le temps par coup, avec intervalles de confiance.

# Liste des tableaux

1. Indexation et notation des cases.
2. Champs de l'objet `State`.
3. Valeurs de perft depuis la position initiale.
4. Synthèse des quatre stratégies.
5. Grille des poids positionnels.
6. Colonnes de `runs/moves.csv`.
7. Colonnes de `runs/matches.csv`.
8. Tests de conformité du moteur.
9. Tests de conformité du module B.
10. Comparaison des algorithmes à profondeur 4.
11. Match croisé R / Python : sept réglages et leurs résultats.
12. Bilan du round-robin.
13. Confrontations directes.
14. Parties humain contre IA.
15. Répartition du travail et relecture croisée.

# 1. Introduction

## 1.1 Objectif
L'objectif du projet est de construire un programme capable de jouer à Othello contre un humain et contre un autre programme. Le travail couvre la chaîne complète — modélisation, génération des coups légaux, évaluation, recherche arborescente, mesures et interface — et se conforme au sujet, qui demande de justifier toute adaptation de Minimax et de la fonction d'évaluation.

Le projet est découpé en deux modules liés par un contrat écrit : le module A fournit le moteur, les évaluations, le harnais, les campagnes et l'interface ; le module B fournit la recherche et les mesures comparatives. Cette séparation permet de tester le moteur indépendamment de la recherche, de remplacer un algorithme sans toucher aux règles et de garantir qu'aucun état mutable n'est partagé entre deux agents. La démarche suit cet ordre : modéliser et valider le moteur, doter l'agent d'une recherche et d'une évaluation, puis mesurer les stratégies dans un protocole reproductible.

## 1.2 Présentation du jeu et règles complètes
Othello se joue sur un damier de 8 × 8 cases avec des pions noirs et blancs. La position initiale est fixe : les blancs occupent d4 et e5, les noirs e4 et d5, et les blancs commencent. Un coup consiste à poser un pion sur une case vide de manière à encadrer, dans l'une des huit directions, une suite continue de pions adverses suivie d'un pion de sa couleur ; tous les pions adverses ainsi encadrés sont retournés. Un coup sans encadrement est illégal, et un coup peut retourner des pions dans plusieurs directions à la fois.

Si le joueur au trait n'a aucun coup légal, il passe son tour sans poser de pion ni modifier le numéro de coup. La partie se termine lorsque les deux joueurs ne peuvent plus jouer ou lorsque les 64 cases sont occupées ; le vainqueur est alors le joueur qui possède le plus de pions, une égalité étant possible. Deux précisions du sujet ont des conséquences directes sur l'implémentation : une profondeur de 1 y désigne l'étude des coups du joueur et des réponses de l'adversaire, soit deux demi-coups, et la fonction d'évaluation du cours doit être adaptée au jeu avec justification. Ces deux points sont traités aux sections 2.4, 2.5.1 et 2.7.

## 1.3 Organisation du rapport et répartition du travail
Le rapport suit le plan du sujet : la section 2 expose l'analyse et la conception, la section 3 l'implémentation et le contrat entre modules, la section 4 la validation expérimentale ; les sections 5 et 6 discutent les résultats et concluent, et les annexes contiennent les extraits de code, les sorties et les captures. Théo Cornu (dev A) a réalisé le moteur, les quatre évaluations, le harnais, les campagnes, les tests de conformité et l'interface web. Habib Aidara (dev B) a réalisé un programme R autonome : plateau, règles, quatre évaluations, cinq formulations de la recherche, table de transposition, time-out, interface graphique, tournoi des stratégies et match croisé contre le module A. Toutes les valeurs du rapport proviennent des sorties des deux programmes ; aucune n'est estimée. Le tableau 15, en fin de rapport, détaille la répartition et la relecture croisée. La présentation du rapport applique les conventions typographiques du document fourni avec le sujet : espace insécable avant les signes doubles, guillemets français, légendes sous les figures [2] [7].

# 2. Analyse et conception

## 2.1 Modélisation
Le plateau est indexé linéairement : la case de ligne `ligne` et de colonne `colonne`, numérotées de 0 à 7, porte l'indice `8 * ligne + colonne`. La notation textuelle suit la notation algébrique usuelle (colonne `a` à `h`, ligne `1` à `8`), si bien que l'indice 19 correspond à `d3`. Le tableau 1 récapitule les conventions.

**Tableau 1 — Indexation et notation des cases**

| Élément | Convention |
|---|---|
| Indice d'une case | `i = 8 * ligne + colonne`, avec `ligne`, `colonne` ∈ 0..7 |
| Notation texte | colonne `a`..`h`, ligne `1`..`8` |
| Coins | `a1 = 0`, `h1 = 7`, `a8 = 56`, `h8 = 63` |
| Joueurs | `BLACK = 1`, `WHITE = 2`, adversaire `3 - joueur` |
| Coup | entier 0..63, ou `PASS = -1` |
| Qui commence | les blancs |

L'adversaire se déduit de `3 - joueur` et la valeur `-1` est réservée à la passe. La position initiale est construite par décalages de bits (noirs en 28 et 35, blancs en 27 et 36), avec `player = WHITE` et `move_number = 0` ; le moteur est l'unique source de vérité pour cette position.

## 2.2 Structures de données
Chaque joueur est représenté par un entier de 64 bits, le bit `i` valant 1 si la case `i` contient un pion de ce joueur ; l'occupation totale s'obtient par un OU binaire et le nombre de pions par un comptage de bits. L'état est un objet immuable déclaré par `@dataclass(frozen=True, slots=True)`, ce qui interdit les effets de bord lors de l'exploration et garantit qu'un agent ne peut corrompre l'état d'un autre ; un coup produit toujours un nouvel objet `State`. Ses cinq champs sont présentés au tableau 2.

**Tableau 2 — Champs de l'objet `State`**

| Champ | Type | Sens |
|---|---|---|
| `black` | `int` | bitboard des pions noirs |
| `white` | `int` | bitboard des pions blancs |
| `player` | `int` | joueur au trait (`BLACK` ou `WHITE`) |
| `move_number` | `int` | nombre de coups posés depuis le départ, passes exclues |
| `hash` | `int` | hash Zobrist 64 bits, côté au trait inclus |

Les quatre premiers champs décrivent la position ; `hash` n'est qu'un cache, recalculable à partir des autres. Le hash Zobrist est le XOR des clés des pièces présentes (table de 64 × 3 valeurs de 64 bits, graine fixe `0xC0FFEE`) auquel s'ajoute une clé de côté ; il est mis à jour de façon incrémentale lors d'un coup, et une passe ne fait que basculer la clé de côté. Un test vérifie l'égalité avec un recalcul complet, y compris sur des parties aléatoires [6].

## 2.3 Moteur de règles
Le moteur expose une API étroite (`initial_state`, `legal_moves`, `apply_move`, `is_terminal`, `score`, `mobility`, `board_list`, `to_notation`, `from_notation`, `perft`) que les agents seuls utilisent. La génération des coups parcourt les 64 cases et les huit directions, et renvoie les coups triés par indice croissant. L'application d'un coup vérifie sa légalité (`ValueError` sinon), place le pion, retourne simultanément les pions encadrés sur les deux bitboards, met à jour le hash, incrémente le numéro de coup et change de joueur.

La convention de passe distingue trois cas : des coups légaux existants sont renvoyés tels quels, jamais `PASS` ; à défaut, si l'adversaire peut jouer, la liste `[PASS]` est renvoyée ; sinon la partie est terminale et la liste est vide. Une passe ne modifie ni les bitboards ni `move_number`. La fin de partie est détectée par `is_terminal` (plateau plein, ou aucun coup pour les deux joueurs) et le score final est le couple des nombres de pions. Le `perft` compte exhaustivement les feuilles de l'arbre à une profondeur donnée, indépendamment de l'évaluation et de la recherche ; ses valeurs de référence sont données au tableau 3. Une erreur de génération ou de retournement ferait diverger le compte dès les premières profondeurs ; les six premières valeurs sont vérifiées par les tests, la septième servant de contrôle de non-régression.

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

*Source : valeurs de référence de la littérature sur Othello [4].*

## 2.4 Algorithme de base Minimax
Minimax repose sur l'hypothèse que l'adversaire joue toujours le coup qui lui est le plus favorable [5] : le programme explore l'arbre jusqu'à une profondeur fixée, évalue les feuilles, puis remonte les valeurs en retenant le maximum chez le joueur et le minimum chez l'adversaire. La valeur de la racine estime la qualité de la position pour le joueur au trait, et le coup associé est celui que l'agent joue.

Trois adaptations sont assumées et justifiées. L'évaluation prend deux arguments, `eval(state, player)`, positive quand la position favorise `player`, de sorte que la propriété zéro-somme `eval(s, p) == -eval(s, opp(p))` est vérifiable pour les deux camps. Les positions terminales ne sont pas déléguées à l'évaluation heuristique : l'agent renvoie `signe(diff) * (10 000 + |diff|)` (et 0 en cas d'égalité), ce qui garantit qu'une victoire prime sur toute position simplement favorable. Enfin, l'évaluation est bornée par `|eval| < 1 000`, décision de conception qui rend les valeurs comparables entre stratégies ; la borne et l'antisymétrie sont testées pour les quatre stratégies.

## 2.5 Contraintes d'explosion combinatoire

### 2.5.1 Profondeur et demi-coup
Le sujet compte la profondeur en tours complets (une profondeur de 1 vaut deux demi-coups), alors que le contrat exprime `max_depth` en demi-coups, unité naturelle de la récursion où chaque appel consomme exactement un demi-coup. La conversion est `profondeur_sujet = max_depth / 2` : `max_depth = 6` correspond à une profondeur de 3 au sens du sujet, et `max_depth = 3` à 1,5. Le rapport exprime les profondeurs en demi-coups ; les profils livrés utilisent 6 demi-coups et 1 000 ms, la campagne 3 demi-coups et 10 000 ms. À 3 demi-coups, l'arbre reste assez petit pour que la recherche se termine avant l'échéance : le budget de 10 000 ms n'est jamais atteint et la profondeur, non l'horloge, borne le calcul, ce qui rend les parties reproductibles et les stratégies comparées à profondeur effective identique. Le time-out est testé séparément, avec des budgets courts (section 2.5.2).

### 2.5.2 Time-out
Le budget est exprimé par coup, en millisecondes, et mesuré avec `time.perf_counter()`. L'agent procède par approfondissement itératif (profondeurs 1, 2, …, `max_depth`), l'horloge étant vérifiée avant chaque profondeur et dans chaque nœud ; en cas de dépassement, l'agent renvoie le meilleur coup de la dernière profondeur terminée, à défaut le meilleur coup partiel de la racine, à défaut le premier coup légal, de sorte qu'un coup légal est toujours produit. Le harnais compte une violation si `time_ms > 1,10 * budget`, la vérification périodique de l'horloge ne pouvant être préemptive ; le drapeau `timed_out` est journalisé et affiché.

### 2.5.3 Mémorisation des états
La table de transposition est indexée par le hash Zobrist ; chaque entrée stocke l'identité complète `(black, white, player)`, la profondeur calculée, le score et le meilleur coup connu. Une lecture n'est acceptée que si l'identité correspond exactement et si la profondeur stockée atteint la profondeur demandée, ce qui écarte toute valeur issue d'une collision de hash. La table évite de réévaluer une position atteinte par plusieurs ordres de coups et réutilise les valeurs des profondeurs précédentes de l'approfondissement itératif ; `tt_hits` mesure les lectures réussies. La table est propre à chaque agent et jamais partagée.

### 2.5.4 Réutilisation au tour suivant
L'agent conserve le meilleur coup du tour précédent et l'essaie en priorité, ce qui favorise une coupure alpha-bêta précoce ; la table persiste pendant toute la partie, y compris après une passe. Cette réutilisation n'est pas un apprentissage : aucun poids n'est modifié et `new_game` vide la table. Elle correspond au point 4.4 du sujet ; l'apprentissage par renforcement est traité comme extension non implémentée à la section 2.9.

### 2.5.5 Arbres distincts
Lorsque deux agents s'affrontent, chacun dispose de son propre arbre : table de transposition, meilleur coup précédent, générateur et compteurs sont des attributs d'instance, sans variable globale mutable ni attribut de classe partagé dans `Agent`. Le harnais instancie deux objets et appelle `new_game` sur chacun. Le module B applique la même règle : chaque joueur crée sa propre table à sa construction, et le tournoi instancie des joueurs neufs à chaque partie.

## 2.6 Améliorations

### 2.6.1 Élagage alpha-bêta
L'élagage alpha-bêta conserve la valeur Minimax tout en évitant d'explorer des branches sans influence sur la décision [3]. Deux bornes sont maintenues, `alpha` (meilleure valeur garantie au maximisant) et `beta` (meilleure valeur garantie au minimisant) ; si `beta <= alpha`, la branche est coupée. À profondeur égale et pour un ordonnancement donné, la valeur renvoyée est identique à celle de Minimax : seuls les nœuds et le temps changent, ce qui rend toute différence de valeur suspecte d'un bug. L'efficacité dépend de l'ordre d'examen des coups : coup suggéré par la table, meilleur coup du tour précédent, coins, puis autres coups par indice croissant. Les coins passent en premier parce qu'ils ne peuvent jamais être retournés et stabilisent les pions voisins. Cet ordre est une heuristique qui améliore le cas moyen sans modifier la valeur retournée.

### 2.6.2 NegaMax
NegaMax reformule Minimax pour les jeux à somme nulle [1] : on exprime toujours une maximisation en niant la valeur renvoyée par l'adversaire, selon `V(s, d) = max_c -V(s_c, d - 1)`, la fenêtre `[alpha, beta]` étant renvoyée `[−beta, −alpha]` à l'appel récursif. L'équivalence repose sur l'évaluation zéro-somme et sur l'alternance du signe à chaque demi-coup ; le code tient en une seule branche, mais exige la rigueur de signe, avec un adaptateur `signe(state.player) * eval(state, state.player)` pour une évaluation exprimée du point de vue d'un joueur fixe, comme dans le module A.

La variante est implémentée dans le module B, en deux versions (NegaMax seul, puis avec élagage et table). Son équivalence avec Min-Max a été mesurée sur 200 positions et profondeurs : les cinq formulations renvoient la même valeur et les mêmes meilleurs coups, à coût identique pour NegaMax et Min-Max. Les protocoles et les résultats figurent aux sections 4.3 et 4.4.

## 2.7 Stratégies
Les quatre stratégies du sujet sont des fonctions `eval(state, player)` partageant convention de signe, borne et antisymétrie. Le tableau 4 en donne une synthèse.

**Tableau 4 — Synthèse des quatre stratégies**

| Stratégie | Principe | Formule | Phase privilégiée |
|---|---|---|---|
| Positionnelle | somme des poids statiques des cases occupées | `Σ poids(case) * signe(propriétaire)` | début et milieu |
| Absolue | différence du nombre de pions | `pions(player) - pions(adversaire)` | fin de partie |
| Mobilité | différence de coups légaux, coins et pions | `(mob - mob_adv) + 10 * (coins - coins_adv) + (pions - pions_adv)` | milieu |
| Mixte | bascule entre les trois précédentes | positionnelle si `move_number < 22`, mobilité sinon, absolue si `empties <= 12` | toutes |

Les trois premières reposent sur un critère unique, la mixte change de critère au cours de la partie ; cette différence de nature explique l'essentiel des résultats de la section 4.5.

### 2.7.1 Stratégie positionnelle
La stratégie positionnelle somme les poids statiques des cases occupées, avec le signe du propriétaire : coins à +100, cases X (diagonale immédiate d'un coin) à -50, cases C (adjacentes orthogonalement) à -20, bords à +10 ou +5, intérieur à -1 ou -2, selon le tableau 5.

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

Un coin est définitif et offre un point d'appui stable ; les cases X et C sont dangereuses parce qu'elles ouvrent l'accès au coin à l'adversaire ; les bords ne valent que stabilisés, et un pion intérieur est souvent retournable, d'où leurs poids modérés ou négatifs. La grille est symétrique par rotation et réflexion, sans biais de couleur. La somme signée est bornée par 928 en valeur absolue, donc par la borne contractuelle de 1 000, vérifiée par les tests ; les autres stratégies restent bien en dessous.

### 2.7.2 Stratégie absolue
La stratégie absolue renvoie `pions(player) - pions(adversaire)`. Elle est intuitive mais trompeuse : en début de partie, posséder beaucoup de pions réduit souvent la mobilité et offre des retournements à l'adversaire. Elle n'est pertinente qu'en fin de partie, lorsque le plateau se remplit, complémentarité que la stratégie mixte exploite.

### 2.7.3 Stratégie de mobilité
La stratégie de mobilité combine la différence de coups légaux, dix fois la différence de coins et la différence de pions : le premier terme mesure la liberté de manœuvre, le deuxième valorise les positions stables, le troisième ne néglige pas le matériel. Le coefficient 10 des coins est un choix empirique, cohérent avec l'idée qu'un coin vaut plusieurs coups de mobilité. La mobilité adverse est obtenue par `engine.mobility(state, adversaire)`, publique au contrat précisément pour ce calcul, et chaque terme change de signe lorsqu'on échange les joueurs, ce qui rend la stratégie zéro-somme par construction.

### 2.7.4 Stratégie mixte
La stratégie mixte suit les seuils du sujet : positionnelle tant que `move_number < 22`, mobilité ensuite tant qu'il reste plus de 12 cases vides, absolue dès que `empties <= 12`, seuils déclarés dans `config.py` (`EARLY_MOVES`, `ENDGAME_EMPTIES`) plutôt que dispersés dans le code. Le seuil de 22 coups posés reste dans la fourchette « environ les 20 à 25 premiers coups » du sujet, celui de 12 cases vides dans celle des « environ 10 à 16 derniers coups » ; compter les cases vides plutôt que les coups restants est robuste aux passes et reflète directement le remplissage du plateau.

### 2.7.5 Synthèse comparée
La positionnelle cherche la stabilité structurelle, l'absolue suit le score immédiat, la mobilité contrôle le tempo, et la mixte combine les trois par bascules successives ; sa comparaison expérimentale est présentée à la section 4.5. La mixte n'est pas un sur-ensemble mécanique de ses composantes : une bascule mal calibrée peut produire un jeu moins cohérent que chacune d'elles, réserve que les résultats confirment.

## 2.8 Interface graphique
L'interface, non exigée par le sujet mais utile aux tests manuels et à la démonstration, est une page HTML unique servie par un serveur de la bibliothèque standard, sans framework ni build : `python web/server.py 8000` lance un `ThreadingHTTPServer` qui sert les fichiers statiques et une petite API JSON. Le serveur maintient un état de partie global protégé par un verrou et expose six routes : `GET /api/state` (plateau, trait, coups légaux, score, numéro de coup, état terminal), `GET /api/profiles`, `POST /api/config` (reconstruit les joueurs et réinitialise), `POST /api/new`, `POST /api/move` (coup humain) et `POST /api/ai` (recherche).

Trois mécanismes protègent la cohérence : un drapeau `AI_BUSY` refuse une deuxième recherche simultanée par un code 409 ; la recherche s'effectue sur un instantané de l'état et le coup n'est appliqué que si le hash est inchangé, sinon la réponse porte le drapeau `stale` ; un corps JSON invalide ou un coup non entier produit un code 400, une exception interne un code 500. Changer de stratégie reconstruit le joueur et vide sa table, des valeurs calculées avec une autre évaluation n'étant pas réutilisables, tandis que budget et profondeur se mettent à jour sans vider la table. Côté navigateur, le plateau de 64 cellules surligne les cases légales et applique le coup au clic ; le panneau affiche tour, score, numéro de coup et état terminal, les sélecteurs choisissent profils, stratégie, budget et profondeur, et les boutons « Coup IA », « Auto IA vs IA », « Pause » et « Nouvelle partie » couvrent la démonstration. Pendant une recherche, « IA réfléchit… » s'affiche et le panneau « Dernier coup IA » donne coup, évaluation, nœuds, évals, temps et profondeur atteinte. La pause n'arrête que la planification des coups suivants, sans annuler une requête en cours. Les figures 1 et 2 montrent le plateau et le panneau d'analyse.

La figure 1 présente le plateau initial et les coups légaux surlignés&nbsp;; la figure 2 présente le panneau d'analyse d'un coup de l'IA.

![Figure 1 — Interface web : plateau initial et coups légaux surlignés](figures/fig1.png)

![Figure 2 — Interface web : panneau d'analyse d'un coup de l'IA](figures/fig2.png)

## 2.9 Extensions prévues
Le sujet propose trois extensions : l'apprentissage par renforcement, la mémorisation des parties et la journalisation des évaluations. Les deux dernières sont implémentées : le harnais écrit `runs/games/<id>.txt` (en-tête puis une ligne par coup), relisable par `python cli.py replay runs/games/<id>.txt`, qui vérifie chaque coup et sert de test d'intégration, et il journalise chaque coup dans `runs/moves.csv` avec score, nœuds, évaluations, temps, profondeur, time-out et succès de table, ce qui permet d'analyser les stratégies sans instrumenter le code. L'apprentissage par renforcement n'est pas implémenté : aucun poids n'est ajusté après une partie, aucune partie d'auto-apprentissage n'est lancée, et `new_game` vide la table ; le rapport ne revendique donc aucun gain d'apprentissage. Des extensions techniques (remplacement dans la table, recherche aspiration, history heuristic, parallélisation de la racine) sont mentionnées pour situer le travail, sans avoir été mesurées.

# 3. Implémentation

## 3.1 Architecture et contrat d'interface
Le projet réunit deux modules et un contrat. Le module A regroupe moteur, évaluations, joueurs, harnais, campagnes, ligne de commande, tests et interface web ; le module B regroupe la recherche et ses mesures. Le contrat `CONTRACT.md`, version 1.1, fixe structures, signatures, conventions de signe, formats de sortie et responsabilités, et fait foi en cas de désaccord entre code et attentes. La frontière entre modules est `eval(state, player)` : le module A fournit `make_evaluator(name, engine)`, et le module B ne connaît que cette signature, ce qui permet de tester la recherche avec une évaluation triviale et de comparer les stratégies à algorithme constant. Les types partagés sont `State`, produit par le moteur et consommé par l'évaluation et la recherche, et `MoveResult`, produit par un joueur et consommé par le harnais ; le harnais ne connaît que l'interface `Player` (`new_game`, `choose_move`), rendant humain et IA interchangeables. Le flux d'une partie est le suivant : état initial, `new_game` sur les deux joueurs, puis boucle demandant les coups légaux, appliquant une passe automatique si `[PASS]`, sinon le coup du joueur au trait après vérification de légalité, journalisation du résultat, jusqu'à l'état terminal ; un coup illégal entraîne un forfait journalisé. `config.py` ne dépend de rien, `engine.py` de `config.py`, `evals.py` reçoit le moteur en paramètre, `agent.py` dépend de l'évaluateur, et `cli.py`, `campaigns.py` et le serveur web assemblent ces briques.

## 3.2 Module A
Le moteur (`engine.py`, section 2.3) est sans dépendance externe ni état global mutable, hors la table Zobrist à graine fixe. Les évaluations (`evals.py`, section 2.7) sont pures ; la mobilité reçoit le moteur pour appeler `mobility`, et `make_evaluator` lève `ValueError` sur un nom inconnu. Les joueurs (`human.py`, `players.py`) sont construits depuis des profils déclarés dans `players_config.json` (`human`, `mixed_ai`, `positional_ai`, `absolute_ai`, `mobility_ai`, ces quatre profils IA utilisant Alpha-Bêta, 6 demi-coups et 1 000 ms) ; `make_profile_player` lève `ValueError` sur un profil inconnu. Le harnais (`harness.py`) écrit, par partie, les trois sorties dont les colonnes sont fixées par le contrat :

Les traces produites par le harnais sont décrites aux tableaux 6 et 7.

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

Une ligne de `matches.csv` suffit à recomposer un classement, sans dépendre des fichiers de coups. La ligne de commande (`cli.py`) joue deux profils pour un nombre de parties et une graine optionnelle, ou rejoue un fichier avec vérification de légalité ; les campagnes (`campaigns.py`) organisent le round-robin décrit à la section 4.5 et écrivent `runs/campaign_summary.md`. L'interface web (section 2.8) réutilise moteur et fabriques sans implémenter aucune règle. Les tests (`tests.py`) n'utilisent que des assertions et des impressions, donc aucun framework, et leurs résultats sont présentés à la section 4.2. Ces treize colonnes constituent la trace par coup du module A ; le module B, écrit en R, mesure ses propres compteurs et les publie dans ses fichiers de résultats (sections 4.3 et 4.4).

## 3.3 Module B
Le module B est un programme R autonome de treize fichiers et 2 145 lignes, placé dans `module_b/`, qui réimplémente le jeu complet (plateau, règles, quatre évaluations, cinq versions de la recherche, interface à la souris) et se valide contre le module A par un match en réseau. Ses conventions diffèrent sur un point : `NOIR = 1` et `BLANC = -1`, de sorte que l'adversaire s'obtient par `-joueur`, ce qui simplifie NegaMax ; les blancs commencent et les profondeurs restent comptées en demi-coups (`PROFONDEUR_ENONCE(p)` vaut `2 * p`). Le contrat prévoyait une extension de `agent.py` ; le dev B a livré un programme séparé. Les règles sont donc écrites deux fois, mais les deux moteurs n'ont aucun code commun, si bien qu'un désaccord sur les coups légaux révèle une erreur dans l'un des deux : c'est ce que le match croisé exploite (section 4.4.1).

Les cinq recherches de `ia.R` partagent ordonnancement et compteur de nœuds, condition de comparabilité des coûts : `minmax` alterne maximisation et minimisation du point de vue de la racine, `negamax` n'a qu'une branche par l'identité `max(a, b) = -min(-a, -b)`, `alphabeta` ajoute l'élagage à Min-Max, et `negamax_ab` ajoute l'élagage à NegaMax avec une table optionnelle, que la cinquième version active. Le time-out repose sur une condition R : `compter_noeud` lève `temps_ecoule` dès l'échéance dépassée, la recherche itérative conserve le dernier résultat complet et marque l'interruption, et le joueur renvoie le coup le mieux placé si même la profondeur 1 n'aboutit pas ; le résultat porte la profondeur effectivement terminée et un drapeau d'interruption. La table de transposition (`memoire.R`) est un environnement de hachage indexé par une clé concaténant plateau et joueur ; chaque entrée contient valeur, profondeur, type de borne (`EXACTE`, `MINORANT`, `MAJORANT`) et meilleur coup, et n'est lue que si sa profondeur atteint la profondeur demandée, une borne minorante relevant `alpha`, une majorante abaissant `beta`, la coupure n'intervenant que si la fenêtre se referme. La table est facultative, créée ou omise par la fabrique de joueur selon un booléen. L'ordonnancement trie par poids de case décroissant avec le coup conseillé par la table en tête, et un seul coup légal est joué sans recherche. Les expériences (`experiences.R`, `figures.R`) produisent comparaison des algorithmes, tournoi et figures ; `match.R` pilote les parties contre le serveur Python par HTTP ; `tests.R` vérifie onze blocs, dont un perft. Les résultats sont présentés aux sections 4.3 et 4.4.

## 3.4 Reproductibilité et configuration
La reproductibilité repose sur cinq choix : graine Zobrist fixe `0xC0FFEE` ; graine explicite par agent, sans effet sur l'ordre déterministe des coups ; profils déclarés dans `players_config.json` et valeurs par défaut dans `config.py`, sans valeur magique dispersée ; ordre des coups légaux trié par indice et ordonnancement déterministe ; bibliothèque standard seule, sans variation de version de dépendances. Les paramètres principaux sont `BOARD_SIZE = 8`, `CELL_COUNT = 64`, `EVALUATION_BOUND = 1000`, `TERMINAL_SCORE_BASE = 10000`, `EARLY_MOVES = 22`, `ENDGAME_EMPTIES = 12`, `DEFAULT_STRATEGY = "mixed"`, `DEFAULT_ALGO = "alphabeta"`, `DEFAULT_DEPTH = 6`, `DEFAULT_BUDGET_MS = 1000`, `TIME_TOLERANCE = 1.10`, `ZOBRIST_SEED = 0xC0FFEE` et `OUTPUT_DIR = "runs"`. La campagne a été lancée par `python campaigns.py` (2 parties par confrontation, profondeur 3 demi-coups, budget 10 000 ms, graine 0) et deux exécutions successives ont produit les mêmes résultats. L'arborescence du projet (figure 8) et l'historique Git (figure 9) sont regroupés en annexe D. Sans cette reproductibilité, une différence de score pourrait être attribuée à une stratégie alors qu'elle ne serait qu'un effet de l'aléa.

# 4. Validation expérimentale

## 4.1 Protocole et critères
La validation poursuit quatre objectifs, chacun avec son protocole : conformité du moteur, conformité des algorithmes, comparaison des stratégies, comportement en partie humaine. Pour le moteur, le critère est la conformité à des références indépendantes (perft, antisymétrie, bornes, hash, passe, fin, retournements, rejet des coups illégaux, notation) ; un perft correct à la profondeur 6 rend une erreur de génération très improbable, sans prouver l'absence de tout bug.

Pour les algorithmes, le critère est l'équivalence de valeur à profondeur égale, seuls nœuds et temps devant varier, entre Min-Max, Alpha-Bêta, NegaMax et ses deux variantes élaguées. Le module B applique son propre protocole : 10 positions pour l'équivalence, 120 parties de tournoi et 404 parties de match croisé, présentés séparément aux sections 4.3 et 4.4 sans être fusionnés avec celui du module A.

Pour les stratégies, le critère est le résultat des parties à profondeur, budget, graine et ouverture identiques, en round-robin à deux parties par confrontation avec alternance des couleurs ; une victoire vaut 1, une défaite 0, un nul 0,5 dans l'analyse, les tableaux présentant les trois colonnes séparément. Les métriques secondaires sont nœuds, temps par coup, profondeur atteinte et violations de temps. Pour la partie humaine, le critère est qualitatif (légalité des coups proposés, lisibilité, réactivité, partie terminée sans erreur) ; une seule session a été jouée et consignée au tableau 14, sans conclusion statistique possible. Deux précautions s'appliquent à toutes les comparaisons : une partie n'est pas une observation indépendante (ses coups sont corrélés), ce qui impose de lire les résultats comme des tendances ; et la profondeur effective peut différer de la profondeur demandée sous contrainte de temps, ce que la campagne évite par un budget large et que les tests de time-out exploitent volontairement.

## 4.2 Tests de conformité du moteur
Les tests sont exécutés par `python tests.py` ; les références du perft proviennent de la littérature sur Othello [4]. Le tableau 8 récapitule les neuf tests, tous réussis (`TOUT EST OK`) ; la figure 3 (annexe D) montre la sortie du programme.

**Tableau 8 — Tests de conformité du moteur**

| Test | Ce qui est vérifié | Résultat |
| ---------------------------------------- | ------------------------------------------ | ------------ |
| `test_perft` | comptage des feuilles aux profondeurs 1 à 6 : 4, 12, 56, 244, 1 396, 8 200 | OK |
| `test_symmetry_and_bounds` | `eval(s, p) == -eval(s, opp(p))` et `abs(eval) < 1 000` pour les quatre stratégies | OK |
| `test_hash_consistency` | hash incrémental égal au hash recalculé après un coup | OK |
| `test_pass_rule` | `[PASS]` lorsque le joueur au trait n'a aucun coup, passe qui change le joueur sans changer le plateau | OK |
| `test_terminal` | plateau plein, `legal_moves == []`, `is_terminal` vrai, perft à 1 égal à 1 | OK |
| `test_multi_direction_flips` | retournements simultanés dans plusieurs directions | OK |
| `test_illegal_moves` | rejet des coups hors plateau, occupés ou sans encadrement, et de la passe illégale | OK |
| `test_notation` | aller-retour `to_notation`/`from_notation` sur les 64 cases, rejet des notations invalides | OK |
| `test_hash_incremental` | hash incrémental égal au hash recalculé sur 50 parties aléatoires | OK |

Trois tests méritent un commentaire. Le test de passe utilise une position où seule `a1` est vide, les noirs au trait sans coup et les blancs avec un coup : `legal_moves` doit renvoyer exactement `[PASS]`, sans changer `move_number`, ce qu'une implémentation naïve raterait en renvoyant `[]`. Le test multi-directions vérifie, après un coup blanc en `c3` retournant vers le sud et le sud-est, les deux bitboards complets, le joueur suivant, le numéro de coup et le hash. Le test de hash incrémental joue 50 parties aléatoires complètes en vérifiant après chaque coup l'égalité avec le hash recalculé depuis zéro, ce qui couvre placements, retournements, passes et fins de partie.

## 4.3 Tests de conformité des algorithmes
Le protocole d'équivalence est implémenté dans `experiences.R` (`mesurer_algorithmes`) : dix ouvertures aléatoires de dix coups (graine 1), explorées aux profondeurs 1 à 4 demi-coups avec la stratégie positionnelle et sans limite de temps, soit 200 mesures (cinq versions × dix positions × quatre profondeurs) enregistrant nœuds, évaluations, temps, valeur et meilleurs coups, Min-Max servant de référence. Les 200 mesures donnent un accord parfait : à chaque position et profondeur, les cinq versions renvoient la même valeur et le même ensemble de meilleurs coups que Min-Max, condition de validité des comparaisons de coût, la valeur étant constante. Le tableau 9 récapitule les six vérifications du module B.

**Tableau 9 — Tests de conformité du module B**

| Test | Ce qui est vérifié | Résultat |
|---|---|---|
| Équivalence des cinq versions | même valeur et mêmes meilleurs coups, 200 mesures (10 positions × 4 profondeurs) | 200/200 |
| Table activée ou non | valeur identique, nœuds et temps différents (−2 % de nœuds à profondeur 4) | oui |
| Time-out | coup légal toujours renvoyé ; profondeur 1 non terminée → coup le mieux placé | oui |
| Perft des profondeurs 1 à 6 | 4, 12, 56, 244, 1 396, 8 200 | identique au module A |
| Accord des règles en match | coups légaux comparés à chaque position, 24 657 positions | 0 désaccord |
| Tests du module B | 11 blocs exécutés par `Rscript execution.R` | 11/11 |

Ces vérifications couvrent deux niveaux : l'équivalence des formulations, et la conformité du jeu lui-même. Le test de la table compare NegaMax alpha-bêta avec et sans mémoire : valeur identique, seuls nœuds et temps diffèrent ; le test du time-out garantit un coup légal toujours produit, et le coup le mieux placé si la profondeur 1 n'a pas le temps de finir. Le perft du module B reproduit les références du module A aux profondeurs 1 à 6 (12, 14, 5, 24, 101 et 618 ms), les onze blocs de `tests.R` passent (`Rscript execution.R` se termine par « --- Tous les tests passent --- »), et le match croisé compare les coups légaux des deux moteurs à chaque position, arrêté au moindre désaccord : 24 657 positions vérifiées, sans un seul désaccord.

## 4.4 Comparaison des algorithmes
Les 200 mesures de la section 4.3 fournissent aussi les coûts. Les versions partageant un même arbre explorent autant de nœuds : Min-Max et NegaMax d'un côté, Alpha-Bêta et NegaMax alpha-bêta de l'autre, la table ne modifiant que le second groupe. Le tableau 10 donne les moyennes à la profondeur 4, seule profondeur où l'arbre est assez grand pour que l'élagage porte.

**Tableau 10 — Comparaison des algorithmes à profondeur 4 (10 positions)**

| Algorithme | Nœuds moyens | Temps moyen (ms) | Valeur identique | Coup identique |
|---|---:|---:|---|---|
| Min-Max | 8 017,8 | 537,7 | oui | oui |
| Alpha-Bêta | 696,6 | 88,9 | oui | oui |
| NegaMax | 8 017,8 | 543,9 | oui | oui |
| NegaMax alpha-bêta | 696,6 | 87,9 | oui | oui |
| Alpha-Bêta avec mémoire | 682,8 | 97,7 | oui | oui |

L'élagage divise les nœuds par 11,5 à la profondeur 4 et le temps par 6,0 (537,7 ms contre 88,9 ms), sans changer valeur ni coup ; le gain croît avec la profondeur (1,0, puis 1,87, 3,66 et 11,5), comportement attendu d'Alpha-Bêta. NegaMax a le même coût que Min-Max, l'arbre parcouru étant identique, avec une formulation plus courte en une seule branche. La table apporte peu dans ce protocole (2 % de nœuds en moins, 10 % de temps en plus à la profondeur 4) : dix ouvertures distinctes rendent les reprises rares et le coût de hachage dépasse le gain. La figure 10 montre l'évolution des coûts sur les quatre profondeurs, en échelle logarithmique.

![Figure 10 — Nœuds explorés par profondeur pour les cinq versions de la recherche (échelle logarithmique)](figures/fig10.png)

Les courbes de Min-Max et de NegaMax se superposent, comme celles des deux versions élaguées ; les annotations ÷1,9, ÷3,7 et ÷11,5 marquent l'écart entre les deux familles aux profondeurs 2, 3 et 4. Le tournoi du module B confronte ensuite les quatre stratégies, avec des joueurs neufs à chaque partie : 6 confrontations de 20 parties, soit 120 parties à profondeur 4 sans limite de temps, sur des ouvertures aléatoires de quatre coups (graine 1), chaque ouverture jouée deux fois, une par couleur. La figure 11 en donne la matrice des taux de victoire.

![Figure 11 — Taux de victoire des quatre stratégies au tournoi du module B (120 parties)](figures/fig11.png)

Aucune partie n'est nulle. Sur 60 parties chacune, la mobilité en gagne 53 (88 %), la mixte 37 (62 %), la positionnelle 28 (47 %) et l'absolue 2 (3 %). Les confrontations directes confirment cet ordre total (mobilité contre mixte 80 %, contre positionnelle 85 %, contre absolue 100 % ; mixte contre positionnelle 65 %, contre absolue 100 % ; positionnelle contre absolue 90 %), et l'absolue, avec 2 victoires, prolonge la leçon de la campagne du module A.

### 4.4.1 Match croisé entre les deux modules
Le match oppose le module B au module A par le réseau : côté R, stratégie mixte avec la matrice `POIDS_2` (retenue après 19 victoires sur 20 contre `POIDS_1`) et recherche NegaMax alpha-bêta ; côté Python, le profil `mixed_ai` servi par HTTP. Le protocole prévoit 7 réglages × 30 ouvertures de quatre coups × 2 couleurs, soit 420 parties ; 404 ont été jouées, le réglage à 3 s n'en comptant que 44 sur 60. Les mêmes ouvertures servent à tous les réglages et chaque partie est enregistrée dès sa fin, ce qui rend la campagne reprenable.

Deux familles de réglages sont comparées, profondeur imposée puis temps par coup imposé, les coups légaux des deux moteurs étant comparés à chaque position avec arrêt au moindre désaccord. Le tableau 11 donne les résultats par réglage.

**Tableau 11 — Match croisé R / Python : sept réglages et leurs résultats**

| Réglage | Parties | V–N–D (R) | Score R (nulles ½) | Profondeur R | Profondeur Python |
|---|---:|---|---:|---:|---:|
| profondeur 2 | 60 | 37–0–23 | 61,7 % | 2 | 2 |
| profondeur 4 | 60 | 42–1–17 | 70,8 % | 4 | 4 |
| profondeur 6 | 60 | 44–3–13 | 75,8 % | 6 | 6 |
| temps 0,1 s | 60 | 54–1–5 | 90,8 % | 2,97 | 7,34 |
| temps 0,3 s | 60 | 49–0–11 | 81,7 % | 3,86 | 9,49 |
| temps 1 s | 60 | 56–0–4 | 93,3 % | 4,77 | 11,16 |
| temps 3 s | 44 | 40–0–4 | 90,9 % | 5,26 | 12,62 |

Le total est de 322 victoires, 5 nulles et 77 défaites, soit 80,3 % de score sur 404 parties. À profondeur imposée, le score du module B croît régulièrement (61,7 %, 70,8 %, 75,8 %), signe que son évaluation tire davantage d'un arbre plus profond ; sous contrainte de temps, il reste au-dessus de 80 % dès 0,1 s, sans progression nette au-delà. La figure 12 montre le score selon le temps par coup, avec son intervalle de confiance.

![Figure 12 — Score du module B selon le temps par coup, avec intervalles de confiance à 95 %](figures/fig12.png)

Une réserve porte sur la lecture des profondeurs : celle qu'annonce Python compte l'itération interrompue par l'échéance, sa profondeur réellement terminée est plus faible, et l'écart affiché surestime son avance d'exploration. Les nœuds par seconde vont dans le même sens (2 965 à 8 399 chez Python, 1 358 à 2 530 chez R), mais le module B gagne malgré tout : son évaluation mixte, calibrée sur `POIDS_2`, compense une exploration plus faible.

## 4.5 Comparaison des stratégies
La campagne du module A compare les quatre stratégies en round-robin : chaque confrontation deux fois, couleurs alternées, profondeur 3 demi-coups, budget 10 000 ms, graine 0, soit 12 confrontations ordonnées, 24 parties, 12 par stratégie. Le tableau 12 donne le bilan global et le tableau 13 les confrontations directes.

**Tableau 12 — Bilan du round-robin (24 parties, profondeur 3, graine 0)**

| Stratégie | Victoires | Défaites | Nulles |
|---|---:|---:|---:|
| Positionnelle | 10 | 0 | 2 |
| Absolue | 0 | 12 | 0 |
| Mobilité | 6 | 4 | 2 |
| Mixte | 6 | 6 | 0 |

**Tableau 13 — Confrontations directes (victoires-nulles-défaites de la ligne)**

| Noir \ Blanc | Positionnelle | Absolue | Mobilité | Mixte |
|---|---|---|---|---|
| Positionnelle | — | 2-0-0 | 1-1-0 | 2-0-0 |
| Absolue | 0-0-2 | — | 0-0-2 | 0-0-2 |
| Mobilité | 0-1-1 | 2-0-0 | — | 1-0-1 |
| Mixte | 0-0-2 | 2-0-0 | 1-0-1 | — |

Hors diagonale, vide par construction, la ligne de la positionnelle ne contient aucune défaite et celle de l'absolue aucune victoire, y compris lorsque l'absolue joue les noirs. La positionnelle est invaincue (10 victoires, 2 nulles), battant l'absolue et la mixte sur les deux parties et partageant avec la mobilité (une victoire, un nul). L'absolue perd ses 12 parties, ce qui confirme le caractère myope du comptage de pions : accumuler des pions au début expose des retournements et réduit la mobilité. La mobilité est positive (6 victoires, 4 défaites, 2 nulles) sans dominer la positionnelle, et la mixte termine à l'équilibre (6 victoires, 6 défaites). Ces résultats dépendent de la profondeur, de la graine, des seuils de la mixte et de l'échantillon ; la bascule de la mixte dégrade la cohérence de son jeu, et le dosage 10/1 de la mobilité reste une heuristique. Avec 24 parties dont 2 nulles et aucun test statistique, les conclusions se lisent comme des tendances qualitatives, non comme des estimations précises.

La figure 4 montre la sortie de la campagne et le fichier `runs/campaign_summary.md`, qui permet de vérifier que les tableaux correspondent aux sorties du programme.

![Figure 4 — Campagne round-robin : bilan et confrontations directes](figures/fig4.png)

Le tournoi du module B produit un classement différent, écart qui se lit comme un résultat : sur 120 parties à profondeur 4, la mobilité finit première (53 victoires sur 60) et la positionnelle troisième (28 sur 60). Quatre différences de protocole expliquent l'essentiel (24 contre 120 parties ; profondeur 3 contre 4 ; 2 contre 20 parties par confrontation ; coefficient de coin 10 contre 20 dans la mobilité), et un point reste stable : l'absolue est dernière dans les deux campagnes.

## 4.6 Humain contre IA
La partie humaine se joue en terminal (`python cli.py human mixed_ai`) ou dans l'interface web (noir « Humain », blanc « IA Mixte ») ; dans les deux cas le moteur vérifie la légalité, le harnais journalise et l'interface affiche les coups légaux.

Le protocole prévoyait au moins trois parties, dont une contre chaque stratégie. Une seule session a été jouée et capturée ; elle est consignée au tableau 14. Les figures 5 et 6 (annexe D) montrent respectivement la session en ligne de commande et la partie terminée dans l'interface.

**Tableau 14 — Parties humain contre IA**

| Partie | Profil IA | Couleur humaine | Résultat | Nombre de coups | Remarques |
|---|---|---|---:|---:|---|
| 1 | `mixed_ai` | noirs | défaite 0–48 | 51 | session unique |

L'échantillon se réduit à une session : elle montre qu'une partie complète se déroule sans erreur et que l'interface reste lisible, mais elle ne permet aucune conclusion statistique sur la force du programme.

## 4.7 Synthèse
La validation du moteur est concluante (neuf tests réussis, perft conforme jusqu'à la profondeur 6, hash incrémental vérifié sur 50 parties aléatoires) et les deux moteurs se confirment mutuellement sur 24 657 positions. La validation des stratégies donne deux classements selon le protocole — positionnelle dominante en campagne A (24 parties, profondeur 3), mobilité dominante au tournoi B (120 parties, profondeur 4), absolue dernière dans les deux cas — et la validation des algorithmes est complète : cinq formulations concordantes sur 200 mesures, élagage divisant les nœuds par 11,5 à la profondeur 4. Le notebook `Othello_Colab.ipynb` reprend les commandes principales pour une exécution dans Google Colab, support de démonstration et de reproduction sans installation locale ; la figure 7 (annexe D) en montre l'ouverture.

# 5. Discussion
Le projet atteint l'objectif principal : un joueur complet contre un humain et contre un autre programme, avec des règles validées et des résultats reproductibles. La séparation en deux modules et le contrat écrit ont joué un rôle central, permettant de tester le moteur indépendamment de la recherche, de remplacer une stratégie sans toucher aux règles, de garantir qu'aucun état n'est partagé entre agents, et d'imposer une définition uniforme des compteurs, condition de comparabilité des nœuds et des temps.

La leçon des campagnes est conforme à la théorie du jeu : la stratégie absolue, qui maximise le nombre de pions, est la plus faible dans les deux protocoles (aucune victoire sur 12 parties en campagne A, 2 victoires sur 60 au tournoi B), car le matériel immédiat n'indique pas la qualité positionnelle. Le haut du classement dépend en revanche du protocole — positionnelle sur 24 parties à profondeur 3, mobilité sur 120 parties à profondeur 4 —, ce qui montre que l'avantage d'une heuristique dépend de la profondeur et du nombre de parties par confrontation. La mixte, qui combine les trois, ne réalise pas la somme de leurs avantages : une bascule mal calibrée produit un jeu moins cohérent que chacune de ses composantes.

Plusieurs limites doivent être reconnues. Le jeu est écrit deux fois, dans deux moteurs sans code commun : l'indépendance des vérifications y gagne, mais deux implémentations restent à maintenir. Les échantillons restent petits (24 et 120 parties, à une seule profondeur chacun) et leurs résultats sont des tendances, pas des estimations statistiques. Les poids de la grille et les coefficients de mobilité sont fixés à la main, sans calibration systématique. La profondeur de 3 demi-coups en campagne A est faible au regard des programmes modernes. L'interface web maintient une partie globale, adaptée à la démonstration et non à plusieurs utilisateurs simultanés. La tolérance de temps de 1,10 masque de légers dépassements, documentée et journalisée mais approximative.

Le projet ne revendique aucun apprentissage : `new_game` vide la table, aucun poids n'est ajusté et aucune partie d'auto-apprentissage n'est lancée ; l'apprentissage par renforcement reste une extension du sujet à la section 2.9. La validité interne est bonne pour les moteurs (perft, tests, accord croisé) mais fragile pour les comparaisons de stratégies, faute d'échantillon suffisant et de répétition avec plusieurs graines ; la validité externe est limitée à cette implémentation, cette profondeur et ces poids ; la validité de conclusion souffre de l'absence de test statistique et de la corrélation entre coups d'une même partie. Renforcer le travail supposerait plusieurs graines et profondeurs, des intervalles de confiance, une calibration automatique des poids et une comparaison des deux moteurs à temps égal plutôt qu'à profondeur imposée.

# 6. Conclusion
Le projet livre un moteur correct, quatre évaluations, un agent Alpha-Bêta à approfondissement itératif avec table et time-out, un harnais, une campagne reproductible et une interface web, ainsi qu'un second moteur en R réimplémentant le jeu complet et cinq formulations de la recherche. Les tests passent intégralement dans les deux modules, les perft coïncident avec les références jusqu'à la profondeur 6, et la campagne de 24 parties est reproductible : la positionnelle y termine première et l'absolue dernière, tandis que le tournoi du module B, plus large, place la mobilité en tête et confirme la dernière place de l'absolue. Une évaluation heuristique simple ne suffit pas à égaler un programme expert et la profondeur atteinte reste modeste, en particulier sous contrainte de temps, où le module R explore moins loin que son adversaire Python tout en gagnant le match. La comparaison des algorithmes est en revanche complète : cinq formulations concordantes sur 200 mesures, élagage qui divise les nœuds par 11,5 et le temps par 6 à profondeur 4. Les perspectives sont de répéter les campagnes avec plusieurs graines, de calibrer les poids, de comparer les moteurs à temps égal et, éventuellement, d'explorer l'apprentissage par renforcement ; deux moteurs testés, un contrat stable et un harnais reproductible rendent ces extensions possibles sans remettre en cause l'architecture.

# 7. Répartition du travail et relecture croisée
Le tableau 15 répartit les blocs de travail et associe à chacun un relecteur.

**Tableau 15 — Répartition du travail et relecture croisée**

| Bloc | Responsable | Relecteur |
|---|---|---|
| Moteur, structures, hash Zobrist | Théo Cornu | Habib Aidara |
| Évaluations (4 stratégies) | Théo Cornu | Habib Aidara |
| Harnais, formats de sortie | Théo Cornu | Habib Aidara |
| Campagnes et analyse des résultats | Théo Cornu | Habib Aidara |
| Tests de conformité du moteur | Théo Cornu | Habib Aidara |
| Interface web | Théo Cornu | Habib Aidara |
| Programme R autonome : plateau, règles, évaluations, interface | Habib Aidara | Théo Cornu |
| Min-Max pur, Alpha-Bêta, NegaMax | Habib Aidara | Théo Cornu |
| Tournoi des stratégies et match croisé | Habib Aidara | Théo Cornu |
| Table de transposition, time-out | Habib Aidara | Théo Cornu |
| Mesures de performance et sections 4.3–4.4 | Habib Aidara | Théo Cornu |
| Contrat d'interface et relecture finale | Théo Cornu et Habib Aidara | — |

Chaque bloc est relu par l'autre membre du binôme et la relecture finale est conjointe ; les blocs du module B sont donc relus par le dev A, ce qui assure une vérification indépendante de la recherche.

## 7.1 Difficultés rencontrées
Le projet a connu deux difficultés principales. La première tient à la forme du module B : livré en programme R séparé alors que le contrat prévoyait une extension de `agent.py`, il a imposé de maintenir deux moteurs complets, difficulté traitée par la validation croisée du match — 24 657 positions comparées sans désaccord (§4.4.1) — plutôt que par une fusion tardive des codes. La seconde est la divergence des classements de stratégies entre les deux campagnes (§4.5), écart documenté avec ses causes (taille d'échantillon, profondeur, parties par confrontation, poids de coin) faute de pouvoir départager deux protocoles différents. Trois limites connues s'y ajoutent : le réglage à 3 s du match est incomplet (44 parties sur 60) ; la profondeur annoncée par le module A compte l'itération interrompue par le temps et surestime la profondeur terminée (§4.4.1) ; la table de transposition n'apporte que 2 % de nœuds en moins sur des ouvertures distinctes (§4.4).

# 8. Bibliographie / Webographie
[1] Allis, L. V. (1994). *Searching for Solutions in Games and Artificial Intelligence*. Thèse de doctorat, Rijksuniversiteit Limburg, Maastricht.

[2] André, J. (1990, révisé 2012). *Petites leçons de typographie*. Éditions du jobet.

[3] Knuth, D. E., et Moore, R. W. (1975). An analysis of alpha-beta pruning. *Artificial Intelligence*, 6(4), 293–326.

[4] Rosenbloom, P. S. (1982). A world-championship-level Othello program. *Artificial Intelligence*, 19(3), 279–320.

[5] Russell, S., et Norvig, P. (2021). *Artificial Intelligence : A Modern Approach* (4e éd.). Pearson.

[6] Zobrist, A. L. (1970). *A New Hashing Method with Application for Game Playing*. Technical Report 88, Computer Sciences Department, University of Wisconsin.

[7] Sujet du TP « Intelligence artificielle pour le jeu d'Othello », *Fondements de l'intelligence artificielle*, semestre 6, 2026-2027 (document fourni avec le sujet).

# Annexes

## Annexe A — Code du module A
Les deux extraits ci-dessous, tirés du code livré, montrent la création des coups légaux, avec sa convention de passe, et la stratégie mixte avec ses seuils.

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
def eval_mixed(state, player, engine):
    empties = 64 - _piece_count(state.black | state.white)
    if state.move_number < EARLY_MOVES:
        return eval_positional(state, player, engine)
    if empties <= ENDGAME_EMPTIES:
        return eval_absolute(state, player, engine)
    return eval_mobility(state, player, engine)
```

## Annexe B — Code du module B

Les extraits ci-dessous sont tirés de `module_b/ia.R` et de `module_b/memoire.R` ; les commentaires sont ceux du code livré et les coupures sont marquées par `...`.

Min-Max alterne maximisation et minimisation selon que le joueur au trait est la racine ou son adversaire, et renvoie toujours une valeur du point de vue de la racine.

```r
# Min-max. Valeur de la position du point de vue de racine : racine maximise,
# son adversaire minimise.
minmax <- function(plateau, trait, profondeur, racine, ctx) {
  if (profondeur == 0) return(evaluer_feuille(plateau, racine, ctx))
  coups <- coups_a_explorer(plateau, trait)
  if (trait == racine) {
    meilleur <- -Inf
    for (coup in coups) {
      compter_noeud(ctx)
      v <- minmax(appliquer(plateau, coup, trait), adversaire(trait), profondeur - 1, racine, ctx)
      meilleur <- max(meilleur, v)
    }
  } else {
    ...
      meilleur <- min(meilleur, v)
  }
  meilleur
}
```

NegaMax supprime l'alternance en niant la valeur rendue par l'adversaire, ce qui ramène les deux branches à une seule.

```r
# Negamax : min-max en une seule branche, grace a max(a, b) = -min(-a, -b).
negamax <- function(plateau, trait, profondeur, ctx) {
  if (profondeur == 0) return(evaluer_feuille(plateau, trait, ctx))
  coups <- coups_a_explorer(plateau, trait)
  meilleur <- -Inf
  for (coup in coups) {
    compter_noeud(ctx)
    v <- -negamax(appliquer(plateau, coup, trait), adversaire(trait), profondeur - 1, ctx)
    meilleur <- max(meilleur, v)
  }
  meilleur
}
```

NegaMax alpha-bêta ajoute la fenêtre, la coupure et la table de transposition ; la fenêtre est renvoyée niée à l'appel récursif, ce qui conserve la symétrie de la formulation.

```r
# Negamax avec elagage alpha-beta et table de transposition
negamax_ab <- function(plateau, trait, profondeur, alpha, beta, ctx) {
  ...
  alpha_initial <- alpha
  prefere <- NULL
  if (!is.null(ctx$memoire)) {
    cle <- cle_position(plateau, trait)
    vu <- consulter_memoire(lire_memoire(ctx$memoire, cle), profondeur, alpha, beta)
    if (!is.null(vu$valeur)) {
      ctx$succes_memoire <- ctx$succes_memoire + 1
      return(vu$valeur)
    }
    alpha <- vu$alpha
    beta <- vu$beta
    prefere <- vu$coup
  }
  meilleur <- -Inf
  meilleur_coup <- NULL
  for (coup in ordonner(coups, prefere)) {
    compter_noeud(ctx)
    v <- -negamax_ab(appliquer(plateau, coup, trait), adversaire(trait), profondeur - 1,
                     -beta, -alpha, ctx)
    ...
    alpha <- max(alpha, meilleur)
    if (alpha >= beta) break
  }
  ...
  meilleur
}
```

La lecture d'une entrée repose sur le type de borne : une borne minorante relève `alpha`, une borne majorante abaisse `beta`, ce qui garantit qu'une valeur retournée par la table ne fausse pas la coupure.

```r
    if (entree$borne == MINORANT) alpha <- max(alpha, entree$valeur)
    if (entree$borne == MAJORANT) beta  <- min(beta, entree$valeur)
```

L'approfondissement itératif enveloppe ces fonctions : il explore les profondeurs croissantes, conserve le dernier résultat complet et signale l'interruption par le signal `temps_ecoule` (section 3.3). Les scripts `experiences.R`, `figures.R` et `match.R` produisent les mesures des sections 4.3 à 4.4.1.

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

Un fichier de partie commence par une ligne d'en-tête, puis une ligne par coup ; l'extrait ci-dessous provient d'une partie de campagne, et le rejeu s'effectue par `python cli.py replay runs/games/<id>.txt`, avec vérification de la légalité de chaque coup.

```text
# game_id=camp_positional_vs_absolute_0 seed=0 contract=1.1
0;white;e3;3.0
1;black;f5;0.0
2;white;c6;3.0
3;black;c3;0.0
```

## Annexe D — Cahier d'expériences et captures

Cette annexe regroupe les captures référencées dans le corps du rapport mais non reproduites à leur place : la sortie des tests (figure 3), la partie humaine en ligne de commande et dans l'interface (figures 5 et 6), l'ouverture du notebook Colab (figure 7), l'arborescence du projet (figure 8) et l'historique Git (figure 9). Les figures 1, 2, 4 et 10 à 12 figurent dans le corps, à leur place.

![Figure 3 — Sortie des tests de conformité du moteur](figures/fig3.png)

![Figure 5 — Partie humain contre IA en ligne de commande](figures/fig5.png)

![Figure 6 — Partie humain contre IA terminée dans l'interface web](figures/fig6.png)

![Figure 7 — Notebook Colab du projet](figures/fig7.png)

![Figure 8 — Arborescence du projet](figures/fig8.png)

![Figure 9 — Historique Git du projet](figures/fig9.png)
