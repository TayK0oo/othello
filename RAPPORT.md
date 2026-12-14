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

L'objectif du projet est de construire un programme capable de jouer à Othello dans deux configurations : contre un joueur humain et contre un autre programme. Le travail couvre la chaîne complète — modélisation du plateau, génération des coups légaux, fonction d'évaluation, recherche arborescente, mesure de performance et interface de jeu — et se conforme au sujet officiel, qui demande explicitement de justifier toute adaptation de l'algorithme Minimax et de la fonction d'évaluation.

Othello constitue un cadre d'étude utile pour la recherche adversariale : les règles tiennent en quelques lignes, l'arbre de coups reste de taille modérée, mais le score peut basculer en quelques coups, ce qui donne à la fonction d'évaluation un poids déterminant.

Le projet est découpé en deux modules liés par un contrat écrit. Le module A fournit le moteur, les évaluations, le harnais de parties, les campagnes et l'interface ; le module B fournit la recherche et les mesures comparatives. Cette séparation n'est pas cosmétique : elle permet de tester le moteur indépendamment de la recherche, de remplacer un algorithme sans toucher aux règles, et de garantir que deux agents qui s'affrontent ne partagent aucun état mutable. La démarche suit cet ordre : modéliser et valider le moteur, doter l'agent d'une recherche et d'une évaluation, puis mesurer les stratégies dans un protocole reproductible.

## 1.2 Présentation du jeu et règles complètes

Othello se joue sur un damier de 8 × 8 cases, soit 64 cases, avec des pions noirs et blancs. La position initiale est fixe : les blancs occupent d4 et e5, les noirs occupent e4 et d5. Les blancs commencent.

Un coup consiste à poser un pion de sa couleur sur une case vide de manière à encadrer au moins un pion adverse. L'encadrement s'apprécie dans l'une des huit directions (horizontale, verticale, diagonale) : à partir de la case jouée, on rencontre une suite continue de pions adverses, puis un pion de sa propre couleur. Tous les pions adverses ainsi encadrés sont retournés et deviennent de la couleur du joueur. Un coup qui n'encadre aucun pion est illégal ; un coup qui encadre des pions dans plusieurs directions les retourne toutes.

Si le joueur au trait ne possède aucun coup légal, il passe son tour. La passe ne pose aucun pion et ne modifie pas le numéro de coup. Si les deux joueurs sont dans l'impossibilité de jouer, la partie se termine. Elle se termine également lorsque les 64 cases sont occupées. Le vainqueur est le joueur qui possède le plus de pions de sa couleur à la fin ; une égalité est possible.

Deux précisions du sujet ont des conséquences directes sur l'implémentation. D'une part, la profondeur est définie par convention : une profondeur de 1 correspond à l'étude des coups du joueur et des réponses de son adversaire, soit deux demi-coups. D'autre part, la fonction d'évaluation du cours doit être adaptée au jeu, et cette adaptation doit être justifiée. Ces deux points sont traités aux sections 2.4, 2.5.1 et 2.7.

## 1.3 Organisation du rapport et répartition du travail

Le rapport suit le plan du sujet. La section 2 expose l'analyse et la conception : modélisation, structures, moteur, Minimax, contraintes combinatoires, améliorations, stratégies, interface et extensions. La section 3 décrit l'implémentation et le contrat entre modules. La section 4 présente la validation expérimentale. Les sections 5 et 6 discutent les résultats et concluent. Les annexes contiennent des extraits de code, des sorties et les captures d'écran.

La répartition est la suivante. Théo Cornu (dev A) a réalisé le moteur, les quatre évaluations, le harnais, les campagnes, les tests de conformité et l'interface web. Habib Aidara (dev B) a réalisé un programme R autonome : plateau, règles, quatre évaluations, cinq formulations de la recherche, table de transposition, time-out, interface graphique, tournoi des stratégies et match croisé contre le module A. Toutes les valeurs du rapport proviennent des sorties des deux programmes ; aucune n'est estimée. Le tableau 15, en fin de rapport, détaille la répartition et la relecture croisée. La présentation du rapport applique les conventions typographiques du document fourni avec le sujet : espace insécable avant les signes doubles, guillemets français, légendes sous les figures [2] [7].

# 2. Analyse et conception

## 2.1 Modélisation

Le plateau est modélisé par une indexation linéaire : la case située à la ligne `ligne` et à la colonne `colonne`, toutes deux numérotées de 0 à 7, porte l'indice `8 * ligne + colonne`. Cette convention place a1 à l'indice 0, h1 à l'indice 7, a8 à l'indice 56 et h8 à l'indice 63. La notation textuelle utilisée par l'interface et par les fichiers de partie reprend la notation algébrique usuelle : colonne `a` à `h`, ligne `1` à `8`, si bien que l'indice 19 correspond à `d3`. La conversion est centralisée dans le moteur, ce qui évite les divergences entre le noyau, la ligne de commande et le serveur web.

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

Les conventions du tableau sont cohérentes entre elles : l'adversaire se déduit de `3 - joueur`, et la valeur `-1` est réservée à la passe, ce qui laisse les indices 0 à 63 aux seules cases du plateau.

La position initiale est construite par décalages de bits : les noirs occupent les indices 28 (e4) et 35 (d5), les blancs les indices 27 (d4) et 36 (e5). L'état initial porte `player = WHITE` et `move_number = 0`, conformément au sujet. Le moteur est l'unique source de vérité pour cette position : aucun autre module ne la reconstruit à la main.

## 2.2 Structures de données

Un plateau d'Othello se prête naturellement à une représentation en bits. Chaque joueur est représenté par un entier de 64 bits ; le bit d'indice `i` vaut 1 si la case `i` contient un pion de ce joueur. L'occupation totale est obtenue par un OU binaire, et le nombre de pions par un comptage de bits. Cette représentation rend les opérations de retournement peu coûteuses et permet de tester l'appartenance d'une case par un simple masque.

L'état est un objet immuable déclaré par `@dataclass(frozen=True, slots=True)`. Ses cinq champs sont présentés au tableau 2. L'immuabilité est une décision de conception, pas un détail : elle interdit les effets de bord lors de l'exploration, rend les états partageables entre appels récursifs et garantit qu'un agent ne peut pas corrompre l'état d'un autre. Un coup produit toujours un nouvel objet `State` ; l'ancien reste valide.

**Tableau 2 — Champs de l'objet `State`**

| Champ | Type | Sens |
|---|---|---|
| `black` | `int` | bitboard des pions noirs |
| `white` | `int` | bitboard des pions blancs |
| `player` | `int` | joueur au trait (`BLACK` ou `WHITE`) |
| `move_number` | `int` | nombre de coups posés depuis le départ, passes exclues |
| `hash` | `int` | hash Zobrist 64 bits, côté au trait inclus |

Les quatre premiers champs décrivent complètement une position ; le cinquième n'est qu'un cache, recalculable à partir des autres, ce qui explique que les tests le vérifient par recalcul plutôt que par comparaison à une constante.

Le hash Zobrist est calculé à partir d'une table aléatoire de 64 × 3 valeurs de 64 bits et d'une clé de côté, engendrées par un générateur initialisé avec la graine fixe `0xC0FFEE`. Le hash d'une position est le XOR des clés des pièces présentes, auquel s'ajoute la clé de côté si les blancs sont au trait. Lors d'un coup, le hash est mis à jour de façon incrémentale : XOR de la clé de la case jouée, XOR des clés des pions retournés (ancienne couleur puis nouvelle couleur) et XOR de la clé de côté. Une passe ne fait que basculer la clé de côté. Cette mise à jour évite de recalculer le hash depuis zéro à chaque nœud ; un test vérifie néanmoins l'égalité avec un recalcul complet, y compris sur des parties aléatoires [6].

## 2.3 Moteur de règles

Le moteur expose une API volontairement étroite : `initial_state`, `legal_moves`, `apply_move`, `is_terminal`, `score`, `mobility`, `board_list`, `to_notation`, `from_notation` et `perft`. Les agents n'utilisent que cette API et les champs publics de `State` ; ils n'accèdent jamais aux structures internes.

La génération des coups légaux parcourt les 64 cases. Pour chaque case vide, elle examine les huit directions. Dans chaque direction, elle avance tant qu'elle rencontre des pions adverses, puis conclut à la légalité si elle rencontre un pion de sa couleur après au moins un pion adverse. Un seul encadrement suffit. Les coups sont renvoyés triés par indice croissant, ce qui rend l'ordre déterministe et reproductible.

L'application d'un coup commence par vérifier la légalité ; un coup illégal lève `ValueError`. Elle place le pion, puis parcourt à nouveau les huit directions pour collecter les pions à retourner. Les retournements sont appliqués simultanément sur les deux bitboards, et le hash est mis à jour au fil des retournements. Le numéro de coup est incrémenté d'une unité et le joueur au trait devient l'adversaire.

La règle de passe est un point critique du sujet. Le moteur applique la convention suivante. Si le joueur au trait possède au moins un coup, `legal_moves` renvoie ces coups et jamais `PASS`. S'il n'en possède aucun mais que l'adversaire en possède un, `legal_moves` renvoie la liste singleton `[PASS]`. Si aucun des deux joueurs ne peut jouer, la partie est terminale et `legal_moves` renvoie la liste vide `[]`. Une passe ne modifie ni les bitboards ni `move_number` ; elle change seulement le joueur au trait et le hash de côté. Cette convention permet au harnais de distinguer « passe obligatoire » de « fin de partie » sans consulter d'état caché.

La fin de partie est détectée par `is_terminal` : le plateau est plein, ou bien le joueur au trait n'a aucun coup et l'adversaire non plus. Le score final est le couple `(nombre de noirs, nombre de blancs)`.

Le moteur fournit enfin un `perft`, c'est-à-dire un comptage exhaustif des feuilles de l'arbre à une profondeur donnée. Le perft est l'outil de validation privilégié d'un moteur de jeu : il ne dépend ni de l'évaluation ni de la recherche, et il détecte immédiatement une erreur de génération ou de retournement. Les valeurs de référence depuis la position initiale sont données au tableau 3. Les six premières sont vérifiées par les tests ; la septième sert de contrôle de non-régression plus coûteux.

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

Les valeurs progressent régulièrement d'une profondeur à la suivante, ce qui rend le test sensible : une erreur de génération ou de retournement ferait diverger le compte dès les premières profondeurs, sans attendre la profondeur 6.

## 2.4 Algorithme de base Minimax

Minimax repose sur une hypothèse explicite : l'adversaire joue toujours le coup qui lui est le plus favorable [5]. Le programme explore donc l'arbre des coups jusqu'à une profondeur fixée, évalue les positions feuilles, puis remonte les valeurs en alternant maximisation et minimisation. À un nœud du joueur, on retient le maximum des valeurs des fils ; à un nœud de l'adversaire, on retient le minimum. La valeur obtenue à la racine estime la qualité de la position pour le joueur au trait, et le coup associé est celui que l'agent joue.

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

Deuxièmement, l'évaluation ne traite pas les positions terminales. Un nœud terminal renvoie une valeur calculée par l'agent : `signe(diff) * (10 000 + |diff|)`, où `diff` est la différence de pions du point de vue du joueur racine, et `0` en cas d'égalité. Séparer les deux responsabilités évite qu'une évaluation heuristique, bornée par 1 000, ne soit confondue avec une victoire certaine. La constante terminale domine toutes les valeurs heuristiques, ce qui garantit qu'une victoire est toujours préférée à une position simplement favorable.

Troisièmement, l'évaluation est bornée : `|eval| < 1 000`. Cette borne n'est pas une contrainte du sujet, mais une décision de conception. Elle rend les valeurs comparables entre stratégies, facilite l'interprétation des scores journalisés et empêche qu'une heuristique mal calibrée n'écrase la valeur terminale. Les tests vérifient la borne et l'antisymétrie sur la position initiale pour les quatre stratégies.

## 2.5 Contraintes d'explosion combinatoire

### 2.5.1 Profondeur et demi-coup

Le sujet définit le demi-coup comme l'action d'un seul joueur, et fixe une convention : une profondeur de 1 correspond à l'étude des coups du joueur et des réponses de l'adversaire. Autrement dit, la profondeur du sujet se compte en tours complets, soit deux demi-coups. Le contrat d'interface, lui, exprime `max_depth` en demi-coups, car c'est l'unité naturelle de la récursion : chaque appel consomme exactement un demi-coup.

La conversion est donc `profondeur_sujet = max_depth / 2`. Un réglage `max_depth = 6` correspond à une profondeur de 3 au sens du sujet ; `max_depth = 3` correspond à 1,5, ce qui n'a pas de sens en tours complets mais reste parfaitement défini en demi-coups. Pour éviter toute ambiguïté dans les comparaisons, le rapport exprime les profondeurs en demi-coups et rappelle la conversion lorsqu'un réglage du sujet est évoqué. Les profils livrés utilisent 6 demi-coups et un budget de 1 000 ms ; la campagne utilise 3 demi-coups et un budget de 10 000 ms.

Ce choix de campagne mérite une justification. À 3 demi-coups, l'arbre reste assez petit pour que la recherche soit toujours terminée avant l'échéance : le budget de 10 000 ms n'est jamais atteint, et la profondeur, et non l'horloge, borne le calcul. Les parties sont donc reproductibles et les stratégies sont comparées à profondeur effective identique. Le time-out n'est pas nié pour autant : il est testé séparément, avec des budgets volontairement courts, et il est décrit à la section 2.5.2. Mélanger les deux protocoles aurait introduit une variable parasite, puisque deux stratégies différentes n'explorent pas le même nombre de nœuds et n'atteignent donc pas la même profondeur sous une contrainte de temps identique.

### 2.5.2 Time-out

Le budget temps est exprimé par coup, en millisecondes, et mesuré avec `time.perf_counter()`. L'agent utilise un approfondissement itératif : il lance une recherche de profondeur 1, puis 2, et ainsi de suite jusqu'à `max_depth`. Avant chaque nouvelle profondeur, il vérifie l'horloge ; pendant la recherche, chaque nœud vérifie également l'échéance. Si l'échéance est dépassée, la recherche en cours est interrompue et l'agent renvoie le meilleur coup de la dernière profondeur terminée ; si l'échéance survient pendant l'examen de la racine, il renvoie le meilleur coup partiel déjà examiné. Si aucune profondeur n'a pu être terminée, il renvoie le premier coup légal. Cette stratégie garantit qu'un coup légal est toujours produit, même avec un budget minuscule.

Le harnais applique une tolérance de 1,10 : un coup est compté comme violation si `time_ms > 1,10 * budget`. Cette tolérance est nécessaire parce que la vérification de l'horloge est périodique et non préemptive : entre deux vérifications, quelques nœuds peuvent être explorés. Le drapeau `timed_out` de `MoveResult` indique si la recherche a été coupée ; il est journalisé dans `moves.csv` et affiché par l'interface web.

### 2.5.3 Mémorisation des états

La mémorisation repose sur une table de transposition dont la clé est le hash Zobrist de l'état. Chaque entrée stocke l'identité complète de la position `(black, white, player)`, la profondeur à laquelle la valeur a été calculée, le score et, lorsqu'il est connu, le meilleur coup. Une lecture n'est acceptée que si l'identité stockée correspond exactement à l'état courant et si la profondeur stockée est au moins égale à la profondeur demandée. La vérification d'identité est essentielle : le hash est un entier de 64 bits, et une collision, quoique rare, produirait sinon une valeur fausse. Une discordance est traitée comme un échec de lecture, ce qui est le comportement conservateur correct.

Le gain attendu est double. D'une part, une même position peut être atteinte par plusieurs ordres de coups ; la table évite de la réévaluer. D'autre part, l'approfondissement itératif réutilise les valeurs des profondeurs précédentes, ce qui accélère les itérations suivantes. Le compteur `tt_hits` mesure les succès de lecture ; il est journalisé par coup et affiché dans l'interface. La table est propre à chaque agent : elle est créée dans le constructeur et n'est jamais partagée.

### 2.5.4 Réutilisation au tour suivant

L'agent conserve, entre deux coups, le meilleur coup choisi au tour précédent. Ce coup est essayé en priorité à la racine et dans les nœuds internes, ce qui augmente la probabilité de provoquer une coupure alpha-bêta tôt. La table de transposition persiste également pendant toute la partie : les positions déjà analysées restent disponibles, y compris après une passe de l'adversaire, puisque la clé est le hash de l'état et non l'historique.

Cette réutilisation ne constitue pas un apprentissage. Aucun poids d'évaluation n'est modifié, aucune statistique de victoire n'est exploitée, et la table est vidée par `new_game`. Il s'agit uniquement de réutiliser un travail de recherche déjà effectué, ce que le sujet demande explicitement au point 4.4. La distinction est importante : le projet ne prétend pas apprendre d'une partie à l'autre, et la section 2.9 traite l'apprentissage par renforcement comme une extension non implémentée.

### 2.5.5 Arbres distincts

Lorsque deux agents s'affrontent, chacun doit disposer de son propre arbre de recherche. Le contrat l'impose et l'implémentation le garantit par construction : la table de transposition, le meilleur coup précédent, le générateur aléatoire et les compteurs sont des attributs d'instance. Il n'existe aucune variable globale mutable ni attribut de classe partagé dans la classe `Agent`. Le harnais instancie deux objets distincts, un pour les noirs et un pour les blancs, et appelle `new_game` sur chacun au début de la partie. Le module B applique la même règle : chaque joueur crée sa propre table à sa construction, et le tournoi instancie des joueurs neufs à chaque partie.

## 2.6 Améliorations

### 2.6.1 Élagage alpha-bêta

L'élagage alpha-bêta conserve la valeur Minimax mais évite d'explorer des branches qui ne peuvent pas influencer la décision [3]. On maintient deux bornes : `alpha`, la meilleure valeur déjà garantie au joueur maximisant, et `beta`, la meilleure valeur déjà garantie au joueur minimisant. Si à un nœud `beta <= alpha`, la branche est coupée : le nœud maximisant a déjà une option au moins aussi bonne ailleurs, et le nœud minimisant ne choisira jamais cette branche.

Le pseudo-code, dans la formulation utilisée par l'implémentation, est le suivant. Le joueur racine est fixé ; un nœud est maximisant si son joueur au trait est le joueur racine, minimisant sinon.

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

À profondeur égale et pour un ordonnancement donné, alpha-bêta renvoie la même valeur que Minimax ; seuls le nombre de nœuds explorés et le temps de calcul changent. C'est précisément l'intérêt de l'amélioration, et c'est aussi ce qui rend la comparaison expérimentale délicate : une différence de valeur signalerait un bug, pas un gain. Le gain se mesure donc en nœuds et en temps, à qualité de coup identique.

L'efficacité de l'élagage dépend fortement de l'ordre dans lequel les coups sont examinés. L'implémentation applique quatre règles, dans cet ordre : le coup suggéré par la table de transposition, le meilleur coup du tour précédent, les coins, puis les autres coups triés par indice croissant. Les coins sont prioritaires parce qu'un coin ne peut jamais être retourné et qu'il stabilise les pions adjacents. Cet ordre est une heuristique, pas une garantie d'optimalité : il améliore le cas moyen sans modifier la valeur retournée.

### 2.6.2 NegaMax

NegaMax est une reformulation de Minimax pour les jeux à somme nulle [1]. Au lieu d'alterner maximisation et minimisation, on exprime toujours une maximisation, en niant la valeur renvoyée par l'adversaire. Le pseudo-code est le suivant.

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

L'équivalence avec Minimax repose sur deux propriétés. D'abord, l'évaluation est zéro-somme : `eval(s, p) == -eval(s, opp(p))`. Ensuite, le signe alterne à chaque demi-coup, puisque le joueur au trait change. Si l'on note `V(s, d)` la valeur Minimax de l'état `s` à profondeur `d` du point de vue du joueur au trait, alors `V(s, d) = max_c -V(s_c, d - 1)`. La négation du paramètre `alpha` et de `beta` à l'appel récursif maintient la fenêtre dans le repère de l'adversaire. Le code est plus compact, mais la convention de signe doit être appliquée avec rigueur : une évaluation exprimée du point de vue d'un joueur fixe, comme c'est le cas dans le module A, exige un adaptateur `signe(state.player) * eval(state, state.player)` avant d'être utilisée dans NegaMax.

La variante NegaMax est implémentée dans le module B, en deux versions : NegaMax seul et NegaMax avec élagage et table de transposition. Son équivalence avec Min-Max a été mesurée sur 200 positions et profondeurs : les cinq formulations renvoient la même valeur et les mêmes meilleurs coups, à coût identique pour NegaMax et Min-Max. Les protocoles et les résultats figurent aux sections 4.3 et 4.4.

## 2.7 Stratégies

Les quatre stratégies du sujet sont implémentées comme des fonctions `eval(state, player)`. Elles partagent la convention de signe, la borne et l'antisymétrie. Le tableau 4 en donne une synthèse.

**Tableau 4 — Synthèse des quatre stratégies**

| Stratégie | Principe | Formule | Phase privilégiée |
|---|---|---|---|
| Positionnelle | somme des poids statiques des cases occupées | `Σ poids(case) * signe(propriétaire)` | début et milieu |
| Absolue | différence du nombre de pions | `pions(player) - pions(adversaire)` | fin de partie |
| Mobilité | différence de coups légaux, coins et pions | `(mob - mob_adv) + 10 * (coins - coins_adv) + (pions - pions_adv)` | milieu |
| Mixte | bascule entre les trois précédentes | positionnelle si `move_number < 22`, mobilité sinon, absolue si `empties <= 12` | toutes |

Les trois premières stratégies reposent sur un critère unique, la mixte en change au cours de la partie ; c'est cette différence de nature, et non un simple écart de poids, qui explique les résultats de la section 4.5.

### 2.7.1 Stratégie positionnelle

La stratégie positionnelle affecte un poids à chaque case et somme les poids des cases occupées, avec le signe du propriétaire. La grille utilisée est donnée au tableau 5. Les coins valent +100 ; les cases X, situées en diagonale immédiate d'un coin, valent -50 ; les cases C, adjacentes orthogonalement à un coin, valent -20 ; les bords valent +10 ou +5 ; l'intérieur vaut -1 ou -2.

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

Le plus grand écart de la grille sépare les coins des cases X, et cet écart domine la somme : la stratégie se joue donc d'abord sur la conquête et la protection des coins, le reste de la grille ne faisant que départager les positions déjà stabilisées.

Cette grille est une adaptation de la grille du cours, et l'adaptation doit être justifiée. Un coin est définitif : une fois conquis, il ne peut plus être retourné, et il offre un point d'appui stable pour les pions voisins. Les cases X sont dangereuses parce qu'y jouer donne souvent accès au coin à l'adversaire ; les cases C le sont un peu moins, mais elles offrent également un chemin vers le coin. Les bords sont intéressants lorsqu'ils sont stabilisés, mais un bord non stabilisé peut être retourné ; d'où des poids positifs modérés. L'intérieur vaut légèrement négatif, car un pion intérieur est souvent retournable et n'apporte pas de structure. La symétrie de la grille par rotation et par réflexion évite d'introduire un biais de couleur.

La valeur renvoyée est la somme signée, sans normalisation. En valeur absolue, elle est bornée par la somme des valeurs absolues des poids de la grille, soit 928 (quatre coins à +100, cases X à -50, cases C à -20, bords à +10 ou +5, intérieur à -1 ou -2). Les autres stratégies sont encore plus petites : au plus 64 pour l'absolue, et de l'ordre d'une centaine pour la mobilité. La borne contractuelle de 1 000 est donc respectée par construction, et le test la vérifie sur la position initiale pour les quatre stratégies.

### 2.7.2 Stratégie absolue

La stratégie absolue renvoie simplement `pions(player) - pions(adversaire)`. Elle est la plus intuitive et la plus trompeuse. À Othello, le nombre de pions est un indicateur retardé : un joueur qui possède beaucoup de pions au début a souvent une mobilité réduite et offre des retournements à l'adversaire. La stratégie absolue est néanmoins pertinente en fin de partie, lorsque le plateau se remplit et que le score final approche. C'est cette complémentarité que la stratégie mixte exploite.

### 2.7.3 Stratégie de mobilité

La stratégie de mobilité combine trois termes : la différence de coups légaux, dix fois la différence de coins, et la différence de pions. Le premier terme mesure la liberté de manœuvre ; le deuxième valorise les positions stables ; le troisième évite de négliger complètement le matériel. Le coefficient 10 sur les coins est un choix empirique, cohérent avec l'idée qu'un coin vaut plusieurs coups de mobilité. La formule exacte est :

```text
mobilité = (coups(player) - coups(adversaire))
         + 10 * (coins(player) - coins(adversaire))
         + (pions(player) - pions(adversaire))
```

Le calcul de la mobilité adverse utilise `engine.mobility(state, adversaire)`, qui compte les coups légaux de ce joueur même s'il n'est pas au trait. Cette fonction est publique dans le contrat, précisément pour permettre ce calcul. La stratégie est zéro-somme par construction, puisque chaque terme change de signe lorsqu'on échange les joueurs.

### 2.7.4 Stratégie mixte

La stratégie mixte divise la partie en trois phases, conformément au sujet. Tant que `move_number < 22`, elle utilise la stratégie positionnelle. Ensuite, tant que le nombre de cases vides reste supérieur à 12, elle utilise la mobilité. Dès que `empties <= 12`, elle utilise la stratégie absolue. Les seuils 22 et 12 sont des paramètres déclarés dans `config.py` (`EARLY_MOVES` et `ENDGAME_EMPTIES`) et non des constantes dispersées dans le code.

Le seuil de 22 coups posés correspond à la fourchette « environ les 20 à 25 premiers coups » du sujet. Le seuil de 12 cases vides correspond à la fourchette « environ les 10 à 16 derniers coups ». Le choix de compter les coups posés plutôt que les demi-coups évite qu'une passe ne fasse basculer la phase prématurément. Le choix de compter les cases vides plutôt que les coups restants est plus robuste : il ne dépend pas du nombre de passes et reflète directement le remplissage du plateau.

### 2.7.5 Synthèse comparée

Les quatre stratégies ne jouent pas le même jeu. La positionnelle cherche la stabilité structurelle, l'absolue suit le score immédiat, la mobilité cherche le contrôle du tempo, et la mixte tente de combiner les trois. Leur comparaison expérimentale est présentée à la section 4.5. La mixte n'est pas pour autant un sur-ensemble mécanique de ses composantes : elle bascule d'une heuristique à l'autre, et une bascule mal calibrée peut produire un jeu moins cohérent que celui de chacune d'elles. Les résultats confirment cette réserve.

## 2.8 Interface graphique

L'interface graphique n'est pas essentielle selon le sujet, mais elle facilite les tests manuels et la démonstration. Elle est implémentée comme une page HTML unique servie par un serveur HTTP de la bibliothèque standard. Aucun framework, aucune dépendance externe, aucun build : `python web/server.py 8000` lance un `ThreadingHTTPServer` qui sert les fichiers statiques et une petite API JSON.

Le serveur maintient un état de partie global, protégé par un verrou. Il expose six routes de lecture ou d'écriture : `GET /api/state` renvoie le plateau, le joueur au trait, les coups légaux, le score, le numéro de coup et l'indicateur terminal ; `GET /api/profiles` renvoie les profils disponibles ; `POST /api/config` reconstruit les joueurs et réinitialise la partie ; `POST /api/new` réinitialise la partie avec les joueurs courants ; `POST /api/move` applique un coup humain ; `POST /api/ai` déclenche une recherche.

Trois mécanismes méritent d'être soulignés. Premièrement, un drapeau `AI_BUSY` empêche deux recherches simultanées : une deuxième requête pendant qu'une IA réfléchit reçoit un code 409. Deuxièmement, la recherche s'effectue sur un instantané de l'état ; à la fin, le serveur vérifie que le hash n'a pas changé avant d'appliquer le coup. Si l'état a changé, la réponse porte le drapeau `stale` et le coup n'est pas appliqué. Troisièmement, un corps JSON invalide produit un code 400, et un coup qui n'est pas un entier produit également un code 400 ; une exception interne produit un code 500 avec un message.

Le changement de stratégie reconstruit l'objet joueur, ce qui vide mécaniquement sa table de transposition. C'est un choix conservateur : une table construite avec une autre fonction d'évaluation n'est pas réutilisable, car les valeurs stockées dépendent de l'évaluation. Le changement de budget ou de profondeur, en revanche, met à jour les paramètres du joueur existant sans vider la table.

Côté navigateur, le plateau est une grille de 64 cellules ; les cases légales sont surlignées et un clic applique le coup. Le panneau affiche le tour, le score, le numéro de coup et l'état terminal. Les sélecteurs permettent de choisir les profils noir et blanc, la stratégie, le budget et la profondeur. Les boutons « Coup IA », « Auto IA vs IA », « Pause » et « Nouvelle partie » couvrent les usages de démonstration. Pendant une recherche, l'indicateur « IA réfléchit… » est affiché ; le panneau « Dernier coup IA » présente le coup, l'évaluation, les nœuds, les évals, le temps et la profondeur atteinte. L'historique conserve les coups joués.

La pause mérite une précision. Le bouton « Pause » arrête la planification des coups suivants dans le mode automatique ; il n'interrompt pas une requête déjà envoyée au serveur, car le navigateur ne peut pas annuler proprement une requête synchrone côté serveur. Le comportement observable est donc : la recherche en cours se termine, son résultat est appliqué, puis plus aucun coup n'est déclenché. C'est suffisant pour la démonstration et cela évite d'introduire un mécanisme d'annulation complexe dans un serveur volontairement minimal.

Les figures 1 et 2 montrent l'interface. La figure 1 est le plateau avec les coups légaux surlignés ; la figure 2 est le panneau d'analyse après un coup de l'IA.

![Figure 1 — Interface web : plateau initial et coups légaux surlignés.](figures/fig1.png)

![Figure 2 — Interface web : panneau d'analyse d'un coup de l'IA.](figures/fig2.png)

## 2.9 Extensions prévues

Le sujet propose trois extensions : l'apprentissage par renforcement, la mémorisation des parties et la journalisation des évaluations. Les deux dernières sont implémentées, la première ne l'est pas.

La mémorisation des parties est assurée par le harnais, qui écrit pour chaque partie un fichier `runs/games/<id>.txt` contenant une ligne d'en-tête et une ligne par coup au format `ply ;joueur ;coup ;eval_score`. La commande `python cli.py replay runs/games/<id>.txt` relit ce fichier, vérifie la légalité de chaque coup et rejoue la partie en affichant le score après chaque coup. C'est une extension du sujet, mais elle sert aussi de test d'intégration : un fichier rejoué sans erreur prouve que la notation, la génération des coups et l'application des retournements sont cohérentes.

La journalisation des évaluations est assurée par `runs/moves.csv`, qui contient une ligne par coup joué par un joueur, avec le score d'évaluation, le nombre de nœuds, le nombre d'évaluations, le temps, la profondeur atteinte, le drapeau de time-out et le nombre de succès de table. Ce fichier permet d'analyser finement le comportement de chaque stratégie sans instrumenter le code.

L'apprentissage par renforcement n'est pas implémenté. Aucun poids n'est ajusté après une partie, aucune partie d'auto-apprentissage n'est lancée, et `new_game` vide la table de transposition. Le sujet le présente comme une extension possible, pas comme une exigence ; le rapport ne revendique donc aucun gain d'apprentissage. Les pistes envisagées seraient l'ajustement des poids de la grille positionnelle par descente de gradient sur des parties auto-jouées, ou l'apprentissage d'une fonction de valeur par régression, mais elles sortent du périmètre livré.

D'autres extensions techniques sont identifiables : table de transposition avec remplacement et bornes exactes/supérieures/inférieures, recherche aspiration, tri des coups par history heuristic, ou parallélisation de la racine. Aucune n'est implémentée. Elles sont mentionnées pour situer le travail, pas pour suggérer qu'elles ont été mesurées.

# 3. Implémentation

## 3.1 Architecture et contrat d'interface

Le projet est organisé autour de deux modules et d'un contrat. Le module A regroupe le moteur, les évaluations, les joueurs humains, le harnais, les campagnes, la ligne de commande, les tests et l'interface web. Le module B regroupe la recherche et ses mesures. Le contrat `CONTRACT.md`, version 1.1, fixe les structures, les signatures, les conventions de signe, les formats de sortie et les responsabilités. Il est la source de vérité en cas de désaccord entre le code et les attentes.

La frontière entre les modules est la fonction d'évaluation `eval(state, player)`. Le module A fournit une fabrique `make_evaluator(name, engine)` qui renvoie une fonction pour l'une des quatre stratégies. Le module B ne connaît que cette signature : il reçoit un état et un joueur, et obtient un flottant. Cette frontière permet de tester la recherche avec une évaluation triviale, de changer de stratégie sans toucher à la recherche, et de comparer les stratégies à algorithme constant.

Les deux types partagés sont `State` et `MoveResult`. `State` est produit par le moteur et consommé par l'évaluateur et la recherche. `MoveResult` est produit par un joueur et consommé par le harnais ; il contient le coup, le score d'évaluation, les compteurs de nœuds et d'évaluations, le temps, la profondeur atteinte, le drapeau de time-out et le nombre de succès de table. Le harnais ne connaît que l'interface `Player` (`new_game` et `choose_move`), ce qui rend l'humain et l'IA interchangeables.

Le flux d'une partie est le suivant. Le harnais crée l'état initial, appelle `new_game` sur les deux joueurs, puis boucle : il demande les coups légaux au moteur, applique automatiquement une passe si la liste vaut `[PASS]`, sinon il appelle `choose_move` sur le joueur au trait, vérifie la légalité du coup, applique le coup, journalise le résultat, et s'arrête lorsque l'état est terminal. Un coup illégal entraîne un forfait et une journalisation sur la sortie d'erreur. Ce flux est identique pour une partie humain contre IA et pour une partie IA contre IA.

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

Le schéma ci-dessus résume les dépendances. Les flèches vont du fournisseur vers le consommateur. `config.py` ne dépend de rien ; `engine.py` dépend de `config.py` ; `evals.py` dépend de `config.py` et reçoit le moteur en paramètre ; `agent.py` dépend de `config.py` et de l'évaluateur ; `harness.py` dépend du moteur et des joueurs ; `cli.py` et `campaigns.py` assemblent le tout ; le serveur web réutilise les mêmes briques.

## 3.2 Module A

Le moteur (`engine.py`) implémente les règles décrites à la section 2.3. Il est volontairement sans dépendance externe et sans état global mutable, à l'exception de la table Zobrist construite à l'initialisation. La table est déterministe : la graine est fixe, donc deux exécutions produisent les mêmes hashs. Les méthodes publiques sont celles du contrat ; les méthodes préfixées par un souligné sont internes.

Les évaluations (`evals.py`) implémentent les quatre stratégies. Elles sont pures : elles ne modifient ni l'état ni le moteur. La stratégie de mobilité reçoit le moteur pour appeler `mobility` ; les autres l'ignorent. La fabrique `make_evaluator` lève `ValueError` si le nom est inconnu, ce qui évite les erreurs silencieuses dans les profils JSON.

Les joueurs (`human.py`, `players.py`) sont construits à partir de profils. Un profil humain ne demande qu'un nom. Un profil IA demande une stratégie, un algorithme, une profondeur, un budget, une graine et deux drapeaux (`use_tt`, `reuse_tree`). La fabrique `make_profile_player` lit `players_config.json` et lève `ValueError` si le profil est inconnu. Les profils livrés sont `human`, `mixed_ai`, `positional_ai`, `absolute_ai` et `mobility_ai` ; les quatre profils IA utilisent Alpha-Bêta, une profondeur de 6 demi-coups et un budget de 1 000 ms.

Le harnais (`harness.py`) déroule une partie et écrit trois sorties. `runs/moves.csv` contient une ligne par coup joué par un joueur, passes automatiques exclues. `runs/matches.csv` contient une ligne par partie. `runs/games/<id>.txt` contient une ligne d'en-tête et une ligne par coup, dans un format lisible par l'humain et rejouable. Les colonnes sont fixées par le contrat ; les tableaux 6 et 7 les récapitulent.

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

Ces treize colonnes constituent la trace par coup du module A ; le module B, écrit en R, mesure ses propres compteurs et les publie dans ses fichiers de résultats (sections 4.3 et 4.4).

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

Une ligne de `matches.csv` suffit à recomposer un classement : elle porte le score, le vainqueur et le nombre de violations de temps, sans dépendre des fichiers de coups.

La ligne de commande (`cli.py`) accepte deux profils, un nombre de parties et une graine optionnelle : `python cli.py <noir> <blanc> <n> --seed 42`. Elle accepte également `python cli.py replay <fichier>`, qui rejoue une partie en vérifiant la légalité de chaque coup. Les campagnes (`campaigns.py`) organisent un round-robin sur les quatre stratégies : deux parties par confrontation, couleurs alternées, profondeur 3, budget 10 000 ms, graine 0. Le script imprime deux tableaux et écrit `runs/campaign_summary.md`.

L'interface web (`web/server.py`, `web/index.html`) est décrite à la section 2.8. Elle réutilise les mêmes fabriques de joueurs et le même moteur ; elle n'implémente aucune règle du jeu. C'est un choix délibéré : une interface qui dupliquerait les règles finirait par diverger du moteur.

Les tests (`tests.py`) sont exécutés par `python tests.py`. Ils ne dépendent d'aucun framework : des assertions et des impressions suffisent. Ce choix réduit les dépendances et rend le test exécutable sur n'importe quelle installation Python 3.11+. Les résultats sont présentés à la section 4.2.

## 3.3 Module B

Le module B est un programme R autonome de treize fichiers et 2 145 lignes, placé dans `module_b/`. Il réimplémente le jeu complet — plateau, règles, quatre évaluations, cinq versions de la recherche et interface graphique à la souris — et se valide contre le module A par un match en réseau. Ses conventions diffèrent de celles du module A sur un point : les joueurs y sont codés `NOIR = 1` et `BLANC = -1`, de sorte que l'adversaire s'obtient par `-joueur`, ce qui simplifie NegaMax. Les blancs commencent, conformément au sujet, et les profondeurs restent comptées en demi-coups (`PROFONDEUR_ENONCE(p)` vaut `2 * p`).

Le contrat prévoyait une extension de `agent.py`, c'est-à-dire un algorithme supplémentaire branché sur le moteur Python. Le dev B a livré un programme séparé. Ce choix a un coût — les règles sont écrites deux fois — et un avantage décisif : les deux moteurs n'ont aucun code commun, si bien qu'un désaccord sur les coups légaux révèle une erreur dans l'un des deux. C'est ce que le match croisé exploite, en comparant les coups légaux à chaque position (section 4.4.1).

Les cinq recherches sont regroupées dans `ia.R` : `minmax` alterne maximisation et minimisation et renvoie une valeur du point de vue de la racine ; `negamax` n'a qu'une branche, grâce à l'identité `max(a, b) = -min(-a, -b)`, et évalue du point de vue du joueur au trait ; `alphabeta` ajoute l'élagage à Min-Max ; `negamax_ab` ajoute l'élagage à NegaMax, avec une table de transposition optionnelle ; la cinquième version active cette table. Les cinq partagent le même ordonnancement des coups et le même compteur de nœuds, condition nécessaire pour que leurs coûts soient comparables.

Le time-out repose sur une condition R. La fonction `compter_noeud` incrémente le compteur et lève `temps_ecoule` dès que l'échéance est dépassée ; la recherche itérative teste les profondeurs 1, 2, 3 et suivantes, conserve le dernier résultat complet et marque l'interruption. Si même la profondeur 1 n'aboutit pas, le joueur renvoie le coup le mieux placé selon les poids des cases. Le résultat d'un coup porte la profondeur effectivement terminée et un drapeau d'interruption, ce qui distingue une profondeur annoncée d'une profondeur atteinte.

La table de transposition (`memoire.R`) est un environnement de hachage indexé par une clé qui concatène le plateau et le joueur. Chaque entrée contient la valeur, la profondeur de calcul, le type de borne (`EXACTE`, `MINORANT`, `MAJORANT`) et le meilleur coup. Une entrée n'est lue que si sa profondeur est au moins égale à la profondeur demandée ; une borne minorante relève `alpha`, une borne majorante abaisse `beta`, et la coupure n'intervient que si la fenêtre se referme. La table est facultative : la même fabrique de joueur la crée ou l'omet selon un booléen.

L'ordonnancement trie les coups par poids de case décroissant et place en tête le coup conseillé par la table. Un seul coup légal est joué sans recherche, pour zéro nœud. Les expériences (`experiences.R`, `figures.R`) produisent la comparaison des algorithmes, le tournoi des stratégies et les figures ; `match.R` pilote les parties contre le serveur Python par requêtes HTTP ; `tests.R` vérifie onze blocs, dont un perft. Les résultats sont présentés aux sections 4.3 et 4.4.


## 3.4 Reproductibilité et configuration

La reproductibilité repose sur cinq choix. Premièrement, la graine Zobrist est fixe (`0xC0FFEE`), donc les hashs sont identiques d'une exécution à l'autre. Deuxièmement, chaque agent reçoit une graine explicite, utilisée pour son générateur aléatoire ; l'agent livré n'utilise ce générateur que pour l'initialisation, car l'ordonnancement est déterministe. Troisièmement, les profils de joueurs sont déclarés dans `players_config.json`, et les paramètres par défaut dans `config.py` ; il n'y a pas de valeur magique dispersée dans le code. Quatrièmement, l'ordre des coups légaux est trié par indice, et l'ordonnancement de recherche est déterministe. Cinquièmement, le projet n'utilise que la bibliothèque standard, ce qui élimine les variations de version de dépendances.

Les paramètres principaux sont `BOARD_SIZE = 8`, `CELL_COUNT = 64`, `EVALUATION_BOUND = 1000`, `TERMINAL_SCORE_BASE = 10000`, `EARLY_MOVES = 22`, `ENDGAME_EMPTIES = 12`, `DEFAULT_STRATEGY = "mixed"`, `DEFAULT_ALGO = "alphabeta"`, `DEFAULT_DEPTH = 6`, `DEFAULT_BUDGET_MS = 1000`, `TIME_TOLERANCE = 1.10`, `ZOBRIST_SEED = 0xC0FFEE` et `OUTPUT_DIR = "runs"`. Ces valeurs sont lues par les modules ; les modifier dans `config.py` suffit à changer le comportement par défaut.

La campagne a été lancée par `python campaigns.py`, avec 2 parties par confrontation, une profondeur de 3 demi-coups, un budget de 10 000 ms et une graine de 0. Deux exécutions successives ont produit les mêmes résultats. L'arborescence du projet est donnée à la figure 8 et l'historique Git à la figure 9, toutes deux regroupées en annexe D. Cette reproductibilité est une condition de validité des comparaisons : sans elle, une différence de score pourrait être attribuée à une stratégie alors qu'elle ne serait qu'un effet de l'aléa.

# 4. Validation expérimentale

## 4.1 Protocole et critères

La validation poursuit quatre objectifs : vérifier la conformité du moteur, vérifier la conformité des algorithmes, comparer les stratégies, et observer le comportement en partie humaine. Chaque objectif a son propre protocole, car les critères ne sont pas les mêmes.

Pour le moteur, le critère est la conformité à des valeurs de référence indépendantes : perft, antisymétrie, bornes, cohérence du hash, règles de passe et de fin, retournements multi-directions, rejet des coups illégaux, notation. Un test qui passe ne prouve pas l'absence de bug, mais un perft correct à profondeur 6 rend une erreur de génération très improbable.

Pour les algorithmes, le critère est l'équivalence de valeur à profondeur égale et la comparaison des coûts. Min-Max, Alpha-Bêta et NegaMax, ainsi que les deux variantes de NegaMax, doivent renvoyer la même valeur et les mêmes meilleurs coups sur un jeu de positions, seuls les nœuds et le temps devant varier. Le module B applique son propre protocole : 10 positions pour l'équivalence des algorithmes, 120 parties de tournoi et 404 parties de match croisé. Les deux protocoles ne sont pas fusionnés, et les résultats sont présentés séparément aux sections 4.3 et 4.4.

Pour les stratégies, le critère est le résultat des parties, à profondeur, budget, graine et ouverture identiques. Les quatre stratégies s'affrontent en round-robin, deux parties par confrontation, avec alternance des couleurs. Une victoire vaut 1, une défaite 0, un nul 0,5 dans l'analyse, mais les tableaux présentent les trois colonnes séparément pour ne pas masquer les nuls. Les métriques secondaires sont le nombre de nœuds, le temps par coup, la profondeur atteinte et le nombre de violations de temps.

Pour la partie humaine, le critère est qualitatif : légalité des coups proposés, lisibilité de l'interface, réactivité, et capacité à terminer une partie sans erreur. Une seule session a été jouée et consignée au tableau 14 ; elle illustre le fonctionnement de l'interface sans permettre de conclusion statistique.

Deux précautions méthodologiques s'appliquent à toutes les comparaisons. Premièrement, une partie n'est pas une observation indépendante : les coups d'une même partie sont corrélés, et deux parties avec la même ouverture ne valent pas deux expériences indépendantes. Les conclusions portent donc sur un petit échantillon et doivent être lues comme des tendances, pas comme des estimations précises. Deuxièmement, la profondeur effective peut différer de la profondeur demandée si le budget temps est atteint. La campagne évite ce problème en utilisant un budget large ; les tests de time-out l'exploitent au contraire volontairement.

## 4.2 Tests de conformité du moteur

Les tests sont exécutés par `python tests.py`. Les valeurs de référence du perft proviennent de la littérature sur Othello [4]. Le tableau 8 récapitule les neuf tests, ce qu'ils vérifient et leur résultat. Tous passent, et le programme affiche `TOUT EST OK`.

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

Chaque ligne correspond à une fonction de test distincte ; les neuf passent, ce qui couvre les règles, le hash et la notation, mais non la recherche, réservée au module B.

Le test de passe mérite un commentaire. Il utilise une position construite par exploration aléatoire, dans laquelle seule la case a1 est vide, les noirs sont au trait sans coup disponible et les blancs en ont un. Le test vérifie que `legal_moves` renvoie exactement `[PASS]`, que la passe change le joueur au trait, que `move_number` reste inchangé et que le hash est cohérent. C'est un cas limite important : une implémentation naïve renverrait `[]` et déclarerait la partie terminée prématurément.

Le test de retournements multi-directions utilise une position issue d'une partie aléatoire après deux coups. Blanc joue c3 et retourne des pions vers le sud et le sud-est. Le test vérifie les deux bitboards complets, le joueur suivant, le numéro de coup et le hash. Une erreur de retournement dans une seule direction serait détectée.

Le test de hash incrémental joue 50 parties aléatoires complètes et vérifie, après chaque coup, l'égalité entre le hash incrémental et le hash recalculé depuis zéro. C'est le test le plus coûteux et le plus convaincant pour la table Zobrist : il couvre les placements, les retournements, les passes et les fins de partie.

La figure 3 montre la sortie des tests. Elle sert de preuve d'exécution et de référence pour la relecture.

![Figure 3 — Sortie des tests de conformité du moteur.](figures/fig3.png)

## 4.3 Tests de conformité des algorithmes

Le protocole d'équivalence est implémenté dans `experiences.R` (`mesurer_algorithmes`). Dix ouvertures aléatoires de dix coups, tirées avec la graine 1, sont explorées aux profondeurs 1 à 4 demi-coups, avec la stratégie positionnelle et sans limite de temps. Cinq versions × dix positions × quatre profondeurs donnent 200 mesures ; chacune enregistre les nœuds, les évaluations, le temps, la valeur et l'ensemble des meilleurs coups. La référence est Min-Max, et l'absence de limite de temps garantit que chaque version atteint la profondeur demandée.

Les 200 mesures donnent un accord parfait. À chaque position et à chaque profondeur, les cinq versions renvoient la même valeur et le même ensemble de meilleurs coups que Min-Max : aucune mesure ne diverge. Ce résultat est la condition de validité des comparaisons de coût qui suivent, puisque la valeur ne varie pas et que seuls les nœuds et le temps peuvent différer.

Le tableau 9 récapitule les six vérifications du module B.

**Tableau 9 — Tests de conformité du module B**

| Test | Ce qui est vérifié | Résultat |
|---|---|---|
| Équivalence des cinq versions | même valeur et mêmes meilleurs coups, 200 mesures (10 positions × 4 profondeurs) | 200/200 |
| Table activée ou non | valeur identique, nœuds et temps différents (−2 % de nœuds à profondeur 4) | oui |
| Time-out | coup légal toujours renvoyé ; profondeur 1 non terminée → coup le mieux placé | oui |
| Perft des profondeurs 1 à 6 | 4, 12, 56, 244, 1 396, 8 200 | identique au module A |
| Accord des règles en match | coups légaux comparés à chaque position, 24 657 positions | 0 désaccord |
| Tests du module B | 11 blocs exécutés par `Rscript execution.R` | 11/11 |

Les six lignes couvrent deux niveaux distincts : l'équivalence des formulations, mesurée sur 200 mesures, et la conformité du jeu lui-même, mesurée par le perft et par l'accord des coups légaux pendant le match.

Le test de la table compare deux exécutions de NegaMax alpha-bêta, l'une avec mémoire, l'autre sans : la valeur reste identique et seuls les nœuds et le temps d'exécution diffèrent. Le test du time-out vérifie deux garanties : un coup légal est toujours produit, et lorsque même la profondeur 1 n'a pas le temps de finir, le joueur renvoie le coup le mieux placé selon les poids des cases.

Le perft du module B reproduit les valeurs de référence du module A aux profondeurs 1 à 6, en 12, 14, 5, 24, 101 et 618 ms. Les onze blocs de `tests.R` passent, et `Rscript execution.R` se termine par « --- Tous les tests passent --- ». Le match croisé ajoute une vérification indépendante : à chaque position, les coups légaux des deux moteurs sont comparés et la partie s'arrête au moindre désaccord. 24 657 positions ont été vérifiées, sans un seul désaccord.


## 4.4 Comparaison des algorithmes

Les 200 mesures décrites à la section 4.3 fournissent aussi les coûts. Les versions qui partagent un même arbre explorent un même nombre de nœuds : Min-Max et NegaMax d'un côté, Alpha-Bêta et NegaMax alpha-bêta de l'autre, la table ne modifiant que le second groupe. Le tableau 10 donne les moyennes à la profondeur 4, la seule où l'arbre est assez grand pour que l'élagage porte.

**Tableau 10 — Comparaison des algorithmes à profondeur 4 (10 positions)**

| Algorithme | Nœuds moyens | Temps moyen (ms) | Valeur identique | Coup identique |
|---|---:|---:|---|---|
| Min-Max | 8 017,8 | 537,7 | oui | oui |
| Alpha-Bêta | 696,6 | 88,9 | oui | oui |
| NegaMax | 8 017,8 | 543,9 | oui | oui |
| NegaMax alpha-bêta | 696,6 | 87,9 | oui | oui |
| Alpha-Bêta avec mémoire | 682,8 | 97,7 | oui | oui |

L'élagage divise les nœuds par 11,5 à profondeur 4 et le temps par 6,0 (537,7 ms contre 88,9 ms), sans changer la valeur ni le coup. Le gain croît avec la profondeur — 1,0 à la profondeur 1, où les arbres sont trop petits pour être coupés, puis 1,87, 3,66 et 11,5 —, ce qui est le comportement attendu d'Alpha-Bêta. NegaMax est identique à Min-Max en coût, puisque l'arbre parcouru est le même : sa formulation tient en une seule branche et une négation des bornes, ce qui la rend plus courte à lire.

La table de transposition apporte peu dans ce protocole : 2 % de nœuds en moins à la profondeur 4 et 10 % de temps en plus. Les dix ouvertures sont distinctes, si bien que les positions atteintes par des ordres de coups différents restent rares ; le coût de hachage dépasse alors le gain des reprises. La figure 10 montre cette évolution des coûts sur les quatre profondeurs, en échelle logarithmique.

![Figure 10 — Nœuds explorés par profondeur pour les cinq versions de la recherche (échelle logarithmique).](figures/fig10.png)

Les courbes de Min-Max et de NegaMax se superposent, et celles des deux versions élaguées se confondent également : la table ne déplace presque pas la courbe. Les annotations ÷1,9, ÷3,7 et ÷11,5 marquent l'écart entre les deux familles aux profondeurs 2, 3 et 4.

Le tournoi du module B confronte ensuite les quatre stratégies, avec des joueurs neufs à chaque partie. Il compte 6 confrontations de 20 parties, soit 120 parties, jouées à profondeur 4 sans limite de temps, sur des ouvertures aléatoires de quatre coups tirées avec la graine 1 ; chaque ouverture sert deux fois, une par couleur. La figure 11 en donne la matrice des taux de victoire.

![Figure 11 — Taux de victoire des quatre stratégies au tournoi du module B (120 parties).](figures/fig11.png)

Aucune partie n'est nulle. Sur 60 parties chacune, la mobilité en gagne 53 (88 %), la mixte 37 (62 %), la positionnelle 28 (47 %) et l'absolue 2 (3 %). Les confrontations directes confirment cet ordre total : la mobilité bat la mixte dans 80 % des cas, la positionnelle dans 85 % et l'absolue dans 100 % ; la mixte bat la positionnelle dans 65 % et l'absolue dans 100 % ; la positionnelle bat l'absolue dans 90 % des cas. L'absolue n'obtient que 2 victoires, ce qui prolonge la leçon de la campagne du module A.

### 4.4.1 Match croisé entre les deux modules

Le match oppose le module B au module A par le réseau. Côté R, le joueur utilise la stratégie mixte avec la matrice `POIDS_2`, retenue après avoir battu `POIDS_1` dans 19 parties sur 20, et la recherche NegaMax alpha-bêta. Côté Python, le module A répond par son API HTTP avec le profil `mixed_ai`. Le protocole prévoit 7 réglages × 30 ouvertures distinctes de quatre coups × 2 couleurs, soit 420 parties ; 404 ont été jouées, le réglage à 3 s n'en comptant que 44 sur 60. Les mêmes ouvertures servent à tous les réglages, et chaque partie est enregistrée dès qu'elle se termine, ce qui rend la campagne reprenable.

Deux familles de réglages sont comparées : une profondeur imposée des deux côtés, puis un temps par coup imposé des deux côtés. À chaque position, les coups légaux des deux moteurs sont comparés et la partie s'arrête au moindre désaccord. Le tableau 11 donne les résultats par réglage.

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

Le total est de 322 victoires, 5 nulles et 77 défaites, soit 80,3 % de score sur 404 parties. À profondeur imposée, le score du module B croît régulièrement avec la profondeur (61,7 %, 70,8 %, 75,8 %), signe que son évaluation tire davantage d'un arbre plus profond. Sous contrainte de temps, il reste au-dessus de 80 % à partir de 0,1 s, sans progression nette au-delà. La figure 12 montre le score selon le temps par coup, avec son intervalle de confiance.

![Figure 12 — Score du module B selon le temps par coup, avec intervalles de confiance à 95 %.](figures/fig12.png)

Une réserve porte sur la lecture des profondeurs. Celle qu'annonce Python compte l'itération interrompue par l'échéance : sa profondeur réellement terminée est plus faible, et l'écart affiché surestime donc son avance d'exploration. Les nœuds par seconde vont dans le même sens — 2 965 à 8 399 chez Python, 1 358 à 2 530 chez R —, mais le module B gagne malgré tout : son évaluation, mixte et calibrée sur `POIDS_2`, compense une exploration plus faible.


## 4.5 Comparaison des stratégies

La campagne compare les quatre stratégies en round-robin. Chaque confrontation se joue deux fois, avec alternance des couleurs, à profondeur 3 demi-coups, budget 10 000 ms et graine 0. Il y a 12 confrontations ordonnées, donc 24 parties. Chaque stratégie joue 12 parties. Le tableau 12 donne le bilan global, le tableau 13 les confrontations directes.

**Tableau 12 — Bilan du round-robin (24 parties, profondeur 3, graine 0)**

| Stratégie | Victoires | Défaites | Nulles |
|---|---:|---:|---:|
| Positionnelle | 10 | 0 | 2 |
| Absolue | 0 | 12 | 0 |
| Mobilité | 6 | 4 | 2 |
| Mixte | 6 | 6 | 0 |

Les quatre stratégies ont joué le même nombre de parties ; la positionnelle est la seule sans défaite et l'absolue la seule sans victoire, les deux autres se situant entre ces extrêmes.

**Tableau 13 — Confrontations directes (victoires-nulles-défaites de la ligne)**

| Noir \ Blanc | Positionnelle | Absolue | Mobilité | Mixte |
|---|---|---|---|---|
| Positionnelle | — | 2-0-0 | 1-1-0 | 2-0-0 |
| Absolue | 0-0-2 | — | 0-0-2 | 0-0-2 |
| Mobilité | 0-1-1 | 2-0-0 | — | 1-0-1 |
| Mixte | 0-0-2 | 2-0-0 | 1-0-1 | — |

La diagonale est vide par construction ; hors diagonale, la ligne de la positionnelle ne contient aucune défaite et celle de l'absolue aucune victoire, y compris lorsque l'absolue joue les noirs.

La lecture des tableaux appelle plusieurs remarques. La stratégie positionnelle est la seule invaincue : 10 victoires, 2 nulles, aucune défaite. Elle bat l'absolue et la mixte sur les deux parties, et partage avec la mobilité (une victoire, un nul). La stratégie absolue perd ses 12 parties, ce qui confirme le caractère myope du comptage de pions à Othello : accumuler des pions au début expose des retournements et réduit la mobilité. La stratégie de mobilité est positive (6 victoires, 4 défaites, 2 nulles) et bat nettement l'absolue, mais elle ne domine pas la positionnelle. La stratégie mixte termine à l'équilibre (6 victoires, 6 défaites) : elle bat l'absolue sur toutes ses parties, perd contre la positionnelle sur toutes ses parties et échange une victoire et une défaite avec la mobilité.

Ces résultats ne sont pas une hiérarchie absolue. Ils dépendent de la profondeur, de la graine, des seuils de la stratégie mixte et de l'échantillon. En particulier, la mixte utilise la positionnelle en début de partie, ce qui devrait lui donner un avantage structurel ; si elle perd contre la positionnelle, c'est que sa bascule vers la mobilité ou vers l'absolue dégrade la cohérence de son jeu. La mobilité, de son côté, valorise les coins avec un coefficient 10 et les pions avec un coefficient 1 ; ce dosage est une heuristique, pas un optimum démontré.

Le nombre total de parties est faible : 24 parties, dont 2 nulles, soit 22 parties décisives. Aucun test statistique n'est appliqué, et les intervalles de confiance seraient larges. Les conclusions doivent donc être lues comme des tendances robustes qualitativement — l'absolue est clairement la plus faible, la positionnelle clairement la plus forte dans ce cadre — et non comme des estimations précises de force relative.

La figure 4 montre la sortie de la campagne et le fichier `runs/campaign_summary.md`. Elle permet de vérifier que les tableaux du rapport correspondent aux sorties du programme.

![Figure 4 — Campagne round-robin : bilan et confrontations directes.](figures/fig4.png)

Le tournoi du module B produit un classement différent, et cet écart se lit comme un résultat. Sur 24 parties à profondeur 3, la positionnelle finit première et la mobilité troisième ; sur 120 parties à profondeur 4, la mobilité finit première (53 victoires sur 60) et la positionnelle troisième (28 sur 60). Quatre différences de protocole expliquent l'essentiel : la taille de l'échantillon (24 contre 120 parties), la profondeur (3 contre 4 demi-coups), le nombre de parties par confrontation (2 contre 20) et le coefficient du coin dans la stratégie de mobilité (10 dans le module A, 20 dans le module B). Un point reste stable : l'absolue est dernière dans les deux campagnes.

## 4.6 Humain contre IA

La partie humaine se joue de deux façons : en terminal avec `python cli.py human mixed_ai`, ou dans l'interface web avec le profil noir « Humain » et le profil blanc « IA Mixte ». Dans les deux cas, le moteur vérifie la légalité du coup, le harnais journalise la partie et l'interface affiche les coups légaux.

Le protocole prévu est de jouer au moins trois parties, dont une contre chaque stratégie, en notant le résultat, le nombre de coups et les difficultés rencontrées. Une seule session a été jouée et capturée ; elle est consignée au tableau 14. Les figures 5 et 6 montrent respectivement une session en ligne de commande et une partie terminée dans l'interface.

**Tableau 14 — Parties humain contre IA**

| Partie | Profil IA | Couleur humaine | Résultat | Nombre de coups | Remarques |
|---|---|---|---:|---:|---|
| 1 | `mixed_ai` | noirs | défaite 0–48 | 51 | session unique |

L'échantillon se réduit à une session : elle montre qu'une partie complète se déroule sans erreur et que l'interface reste lisible, mais elle ne permet aucune conclusion statistique sur la force du programme.

![Figure 5 — Partie humain contre IA en ligne de commande.](figures/fig5.png)

![Figure 6 — Partie humain contre IA terminée dans l'interface web.](figures/fig6.png)

## 4.7 Synthèse

La validation du moteur est concluante : les neuf tests passent, le perft coïncide avec les valeurs de référence jusqu'à la profondeur 6, et le hash incrémental résiste à 50 parties aléatoires. Les deux moteurs se confirment mutuellement : 24 657 positions ont livré les mêmes coups légaux. La validation des stratégies donne deux classements selon le protocole : la positionnelle domine la campagne du module A (24 parties, profondeur 3), la mobilité domine le tournoi du module B (120 parties, profondeur 4), et l'absolue est dernière dans les deux cas. La validation des algorithmes est faite : les cinq formulations renvoient la même valeur sur 200 mesures, et l'élagage divise les nœuds par 11,5 à profondeur 4.

Le notebook `Othello_Colab.ipynb` reprend les commandes principales pour une exécution dans Google Colab. Il sert de support de démonstration et de reproduction sur une machine sans installation locale. La figure 7 en montre l'ouverture.

![Figure 7 — Notebook Colab du projet.](figures/fig7.png)

# 5. Discussion

Le projet atteint l'objectif principal : un joueur artificiel complet, capable de jouer contre un humain et contre un autre programme, avec des règles validées et des résultats reproductibles. La séparation en deux modules et le contrat écrit ont joué un rôle central. Ils ont permis de tester le moteur indépendamment de la recherche, de remplacer une stratégie sans toucher aux règles, et de garantir que deux agents ne partagent aucun état. Le contrat a également imposé une définition uniforme des compteurs, condition nécessaire pour que les comparaisons de nœuds et de temps aient un sens.

La campagne apporte une leçon conforme à la théorie du jeu. La stratégie absolue, qui maximise le nombre de pions, est la plus faible : à Othello, le matériel immédiat n'est pas un bon indicateur de la qualité positionnelle. Elle termine dernière dans les deux protocoles : aucune victoire sur 12 parties dans la campagne du module A, 2 victoires sur 60 dans le tournoi du module B. Le haut du classement, en revanche, dépend du protocole. La stratégie positionnelle, qui valorise les coins et pénalise les cases X et C, domine sur 24 parties à profondeur 3 ; la mobilité, qui cherche à priver l'adversaire de coups, domine sur 120 parties à profondeur 4. Cet écart n'invalide aucun des deux résultats : il indique que l'avantage d'une heuristique dépend de la profondeur et du nombre de parties par confrontation. La mixte, qui combine les trois, ne réalise pas la somme de leurs avantages : une bascule mal calibrée peut produire un jeu moins cohérent que chacune de ses composantes.

Plusieurs limites doivent être reconnues. Premièrement, le jeu est écrit deux fois : les règles du module A et celles du module B ne partagent aucun code. Cette redondance garantit l'indépendance des vérifications, mais elle laisse deux implémentations à maintenir. Deuxièmement, les échantillons restent petits : 24 parties à une seule profondeur pour la campagne du module A, 120 parties à une seule profondeur pour le tournoi du module B. Les résultats sont des tendances, pas des estimations statistiques. Troisièmement, les poids de la grille positionnelle et les coefficients de la mobilité sont fixés à la main, sans calibration systématique ; une recherche automatique de paramètres pourrait modifier le classement. Quatrièmement, la profondeur de 3 demi-coups est faible au regard des programmes d'Othello modernes, qui explorent beaucoup plus profondément grâce à des évaluations et des techniques plus riches. Cinquièmement, l'interface web maintient une partie globale : elle est adaptée à la démonstration, pas à plusieurs utilisateurs simultanés. Sixièmement, la tolérance de temps de 1,10 masque de légers dépassements ; elle est documentée et journalisée, mais elle reste une approximation.

Le projet ne revendique aucun apprentissage. `new_game` vide la table de transposition, aucun poids n'est ajusté après une partie et aucune partie d'auto-apprentissage n'est lancée. L'apprentissage par renforcement est une extension du sujet, pas une exigence, et il est traité comme une perspective à la section 2.9. Aucune affirmation n'est donc portée sur un gain d'apprentissage qui n'aurait pas été mesuré.

Les menaces sur la validité sont de trois ordres. La validité interne est bonne pour le moteur, grâce au perft et aux tests de règles ; elle est plus fragile pour les comparaisons de stratégies, à cause de la taille de l'échantillon et de l'absence de répétition avec plusieurs graines. La validité externe est limitée : les résultats valent pour cette implémentation, cette profondeur et ces poids, pas pour Othello en général. La validité de conclusion est limitée par l'absence de test statistique et par la corrélation entre coups d'une même partie.

Pour renforcer le travail, plusieurs ajouts seraient utiles : répéter les campagnes avec plusieurs graines et plusieurs profondeurs, calculer des intervalles de confiance ou appliquer un test de proportion, calibrer les poids par recherche automatique, et comparer les deux moteurs à temps de réflexion égal plutôt qu'à profondeur imposée. Ces ajouts ne sont pas nécessaires pour valider les moteurs, mais ils donneraient aux comparaisons une portée plus solide.

# 6. Conclusion

Le projet livre un moteur d'Othello correct, une famille de quatre évaluations, un agent Alpha-Bêta à approfondissement itératif avec table de transposition et time-out, un harnais de parties, une campagne reproductible et une interface web. Il livre aussi un second moteur, écrit en R, qui réimplémente le jeu complet et cinq formulations de la recherche. Les tests de conformité passent intégralement dans les deux modules, les perft coïncident avec les valeurs de référence jusqu'à la profondeur 6, et la campagne de 24 parties produit des résultats reproductibles. La stratégie positionnelle termine première de cette campagne et la stratégie absolue dernière ; le tournoi du module B, plus large, place la mobilité en tête et confirme la dernière place de l'absolue.

Le travail montre aussi les limites de l'exercice. Une évaluation heuristique simple, même bien construite, ne suffit pas à égaler un programme expert, et la profondeur atteinte reste modeste : sous contrainte de 1 s, le module B termine 4,8 demi-coups quand son adversaire Python en annonce 11,2. La comparaison des algorithmes est en revanche complète : les cinq formulations renvoient la même valeur sur 200 mesures, et l'élagage divise les nœuds par 11,5 à profondeur 4, pour un temps divisé par 6.

Les perspectives sont claires : répéter les campagnes avec plusieurs graines, calibrer les poids, comparer les deux moteurs à temps égal, et éventuellement explorer l'apprentissage par renforcement. Le socle actuel — deux moteurs testés, un contrat stable, un harnais reproductible — rend ces extensions possibles sans remettre en cause l'architecture.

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

Chaque bloc est relu par l'autre membre du binôme, et la relecture finale est conjointe ; les blocs du module B sont donc relus par le dev A, ce qui assure une vérification indépendante de la recherche.

## 7.1 Difficultés rencontrées

Le projet a connu deux difficultés principales. La première tient à la forme du module B : livré en programme R séparé alors que le contrat prévoyait une extension de `agent.py`, il a imposé de maintenir deux moteurs complets. Elle a été traitée par la validation croisée du match — 24 657 positions comparées sans désaccord (§4.4.1) — plutôt que par une fusion tardive des codes. La seconde est la divergence des classements de stratégies entre les deux campagnes (§4.5) : faute de pouvoir départager deux protocoles différents, l'écart a été documenté avec ses causes (taille d'échantillon, profondeur, parties par confrontation, poids de coin) au lieu d'être masqué. Trois limites connues s'y ajoutent : le réglage à 3 s du match est incomplet (44 parties sur 60) ; la profondeur annoncée par le module A compte l'itération interrompue par le temps et surestime donc la profondeur terminée (§4.4.1) ; la table de transposition n'apporte que 2 % de nœuds en moins sur des ouvertures distinctes (§4.4).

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

Les extraits ci-dessous sont tirés du code livré. Ils illustrent les choix structurants : état immuable, génération des coups, mise à jour incrémentale du hash et évaluation.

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

Les extraits ci-dessous sont tirés de `module_b/ia.R` et de `module_b/memoire.R`. Ils montrent les trois formulations de la recherche, l'élagage, la table de transposition et l'approfondissement itératif. Les commentaires sont ceux du code livré, et les coupures sont marquées par `...`.

Min-Max alterne maximisation et minimisation selon que le joueur au trait est la racine ou son adversaire, et renvoie toujours une valeur du point de vue de la racine.

```r
# Min-max. Valeur de la position du point de vue de racine : racine maximise,
# son adversaire minimise.
minmax <- function(plateau, trait, profondeur, racine, ctx) {
  if (profondeur == 0) return(evaluer_feuille(plateau, racine, ctx))

  coups <- coups_a_explorer(plateau, trait)
  if (length(coups) == 0) return(valeur_finale(plateau, racine))

  if (trait == racine) {
    meilleur <- -Inf
    for (coup in coups) {
      compter_noeud(ctx)
      v <- minmax(appliquer(plateau, coup, trait), adversaire(trait), profondeur - 1, racine, ctx)
      meilleur <- max(meilleur, v)
    }
  } else {
    meilleur <- Inf
    for (coup in coups) {
      compter_noeud(ctx)
      v <- minmax(appliquer(plateau, coup, trait), adversaire(trait), profondeur - 1, racine, ctx)
      meilleur <- min(meilleur, v)
    }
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
  if (length(coups) == 0) return(valeur_finale(plateau, trait))

  meilleur <- -Inf
  for (coup in coups) {
    compter_noeud(ctx)
    v <- -negamax(appliquer(plateau, coup, trait), adversaire(trait), profondeur - 1, ctx)
    meilleur <- max(meilleur, v)
  }
  meilleur
}
```

NegaMax alpha-bêta ajoute la fenêtre, la coupure et la table de transposition. La fenêtre est renvoyée niée à l'appel récursif, ce qui conserve la symétrie de la formulation.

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
    if (v > meilleur) {
      meilleur <- v
      meilleur_coup <- coup
    }
    alpha <- max(alpha, meilleur)
    if (alpha >= beta) break
  }

  if (!is.null(ctx$memoire)) {
    ecrire_memoire(ctx$memoire, cle, meilleur, profondeur,
                   type_borne(meilleur, alpha_initial, beta), meilleur_coup)
  }
  meilleur
}
```

La lecture d'une entrée repose sur le type de borne : une borne minorante relève `alpha`, une borne majorante abaisse `beta`. Ces deux lignes suffisent à garantir qu'une valeur retournée par la table ne peut pas fausser la coupure.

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

Cette annexe regroupe les captures référencées dans le corps du rapport. Les figures 1 à 9 proviennent du module A ; les figures 10 à 12 sont les graphiques produits par `figures.R` à partir des résultats du module B.

![Figure 1 — Interface web : plateau initial et coups légaux surlignés.](figures/fig1.png)

![Figure 2 — Interface web : panneau d'analyse d'un coup de l'IA.](figures/fig2.png)

![Figure 3 — Sortie des tests de conformité du moteur.](figures/fig3.png)

![Figure 4 — Campagne round-robin : bilan et confrontations directes.](figures/fig4.png)

![Figure 5 — Partie humain contre IA en ligne de commande.](figures/fig5.png)

![Figure 6 — Partie humain contre IA terminée dans l'interface web.](figures/fig6.png)

![Figure 7 — Notebook Colab du projet.](figures/fig7.png)

![Figure 8 — Arborescence du projet.](figures/fig8.png)

![Figure 9 — Historique Git du projet.](figures/fig9.png)

![Figure 10 — Nœuds explorés par profondeur pour les cinq versions de la recherche (échelle logarithmique).](figures/fig10.png)

![Figure 11 — Taux de victoire des quatre stratégies au tournoi du module B (120 parties).](figures/fig11.png)

![Figure 12 — Score du module B selon le temps par coup, avec intervalles de confiance à 95 %.](figures/fig12.png)
