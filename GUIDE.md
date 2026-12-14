# Guide complet — Projet Othello

Ce guide explique le projet de bout en bout, pour pouvoir le présenter à l'oral.

---

## 1. Le but du projet

Faire une IA qui joue à Othello :

- contre un humain ;
- contre une autre IA.

Et comparer plusieurs façons d'évaluer une position et plusieurs algorithmes
de recherche, avec des mesures (temps, nœuds, profondeur).

---

## 2. Rappel des règles d'Othello

- Plateau 8×8, 64 cases.
- Deux joueurs : noirs et blancs.
- Les blancs commencent.
- Un coup est valide s'il **encadre** au moins un pion adverse entre le pion
  posé et un pion de sa couleur.
- Les pions encadrés sont **retournés**.
- Si un joueur n'a aucun coup, il **passe**.
- La partie se termine quand le plateau est plein ou quand aucun des deux
  joueurs ne peut jouer.
- Le gagnant est celui qui a le plus de pions.

---

## 3. Vue d'ensemble des fichiers

| Fichier | Rôle |
|---|---|
| `config.py` | Toutes les constantes et valeurs par défaut. |
| `players_config.json` | Profils de joueurs (humain, IA mixte, etc.). |
| `engine.py` | Règles du jeu : coups légaux, retournements, passe, score, hash. |
| `evals.py` | Les 4 stratégies d'évaluation. |
| `agent.py` | L'IA : recherche Alpha-Bêta, cache, time-out. |
| `human.py` | Le joueur humain au clavier. |
| `players.py` | Fabrique de joueurs à partir des profils. |
| `harness.py` | Déroule une partie et écrit les résultats. |
| `cli.py` | Lance des parties, fixe la graine, rejoue une partie. |
| `campaigns.py` | Lance des tournois reproductibles entre stratégies. |
| `tests.py` | Tests de conformité. |
| `web/server.py` + `web/index.html` | Interface web pour jouer et voir les infos. |
| `FICHE_MODULE_A.md` | Résumé d'une page pour le binôme (module B). |
| `CONTRACT.md` | Contrat d'interface entre les deux modules. |
| `RAPPORT.md/.docx/.pdf` | Rapport du projet. |

---

## 4. Le moteur (`engine.py`)

### Représentation du plateau

Chaque joueur a un **bitboard** : un entier de 64 bits.

- bit `i` à 1 = il y a un pion sur la case `i`.

Exemple : `black = 0b...` signifie que certaines cases ont un pion noir.

Avantages :

- tester une case = une opération bit à bit ;
- retourner des pions = opérations rapides ;
- peu de mémoire.

### L'état `State`

Un état contient :

- `black` : bitboard noir ;
- `white` : bitboard blanc ;
- `player` : joueur au trait (1 noir, 2 blanc) ;
- `move_number` : nombre de coups posés ;
- `hash` : identifiant unique de la position (Zobrist).

L'état est **immuable** : on ne le modifie jamais, on en crée un nouveau. C'est
ce qui permet de garder un instantané de la position pendant qu'une IA
réfléchit, sans risque qu'un autre thread le modifie.

### Les fonctions importantes

- `initial_state()` : position de départ (blancs commencent).
- `legal_moves(state)` : liste des coups valides.
  - `[]` = fin de partie ;
  - `[PASS]` = le joueur doit passer.
- `apply_move(state, move)` : applique le coup et retourne un nouvel état.
  - lève une erreur si le coup est illégal ;
  - `PASS` change seulement le joueur, pas `move_number`.
- `is_terminal(state)` : vrai si la partie est finie.
- `score(state)` : `(nombre de noirs, nombre de blancs)`.
- `mobility(state, player)` : nombre de coups possibles d'un joueur.
- `perft(state, depth)` : compte les positions atteignables.
  - sert à vérifier que les règles sont correctes.

### Le hash Zobrist

On associe un nombre aléatoire à chaque couple (case, couleur), plus un pour
le joueur au trait. Le hash de la position est le XOR de ces nombres.

Le moteur ne recalcule pas tout à chaque coup : il **met à jour le hash de
façon incrémentale**. Quand on pose un pion, on XOR le hash avec la case jouée
et avec chaque pion retourné, puis avec la clé du joueur au trait. Le test
`test_hash_incremental` vérifie sur 50 parties aléatoires que ce hash
incrémental est toujours égal au hash recalculé depuis zéro.

Cela donne un identifiant rapide et fiable de la position, utilisé par le
cache de l'IA.

---

## 5. Les évaluations (`evals.py`)

Une évaluation donne un score à une position pour un joueur :

```python
eval(state, player) -> float
```

Règles :

- positif = bon pour `player` ;
- négatif = mauvais ;
- zéro-somme : `eval(s, 1) = -eval(s, 2)` ;
- borné entre -1000 et 1000.

### Positionnelle

On donne un poids à chaque case :

- coins = +100 (jamais retournés) ;
- cases proches des coins = négatif (donnent des coups à l'adversaire) ;
- centre = faible.

Score = somme des poids de mes pions - somme des poids adverses.

### Absolue

Score = mes pions - pions adverses.

Simple, mais pertinente seulement en fin de partie.

### Mobilité

Score =

- mes coups possibles - coups adverses ;
- + bonus pour les coins ;
- + différence de pions.

Idée : priver l'adversaire de coups est souvent plus important que retourner
des pions.

### Mixte

Trois phases :

1. début (`move_number < 22`) → positionnelle ;
2. milieu → mobilité ;
3. fin (`empties <= 12`) → absolue.

C'est la stratégie qui adapte l'évaluation au moment de la partie.

---

## 6. L'IA (`agent.py`)

### Le principe

L'IA ne connaît pas le calcul de l'évaluation : elle reçoit une fonction
`evaluator` en paramètre. C'est l'interface entre le module A (évaluations)
et le module B (recherche).

### Alpha-Bêta

On explore l'arbre des coups :

- je maximise mon score ;
- l'adversaire minimise le mien.

Alpha-Bêta coupe les branches inutiles :

- `alpha` = meilleur score déjà garanti pour moi ;
- `beta` = meilleur score déjà garanti pour l'adversaire ;
- si `beta <= alpha`, on arrête d'explorer cette branche.

Résultat : même coup que Min-Max, mais beaucoup moins de nœuds.

**État actuel** : dans le module A (Python), seul `algo="alphabeta"` est
implémenté ; `minimax` et `negamax` lèvent `NotImplementedError`. Les variantes
Min-Max pur, NegaMax et NegaMax alpha-bêta sont implémentées et mesurées dans le
module B (`module_b/`, en R) : les cinq formulations donnent la même valeur sur
200 mesures, et l'élagage divise les nœuds par 11,5 à profondeur 4.

### Approfondissement itératif

On cherche d'abord à profondeur 1, puis 2, puis 3, etc.

- si le temps manque, on garde le meilleur coup de la dernière profondeur
  terminée ;
- on a toujours un coup légal à jouer.

### Table de transposition

Un cache `hash -> (position, profondeur, score, coup)`.

Si on retombe sur une position déjà analysée, on réutilise le résultat.

Chaque agent a **son propre cache** : deux IA ne partagent rien. Changer de
stratégie dans l'interface web reconstruit le joueur, donc repart d'un cache
vide.

### Time-out

`time_budget_ms` est le temps maximum par coup.

- l'agent vérifie l'horloge pendant la recherche ;
- il renvoie toujours un coup légal ;
- le harnais tolère 10 % de dépassement et compte les `timeout_violations`.

### Profondeur fixe ou budget temps ?

Les deux mécanismes existent, mais ils ne servent pas à la même chose :

- **en campagne**, on fixe `depth=3` et un budget très large (10 000 ms). La
  profondeur borne la recherche, le budget n'est jamais atteint : les parties
  sont reproductibles ;
- **le time-out** se teste à part, avec un budget minuscule, pour vérifier que
  l'agent rend la main à temps et joue quand même un coup légal.

Mélanger les deux (petit budget en campagne) rendrait les résultats
non reproductibles : la machine s'arrêterait à une profondeur variable selon sa
charge.

### `MoveResult`

Contient :

- `move` : coup choisi ;
- `eval_score` : score de la racine ;
- `nodes` : nœuds générés ;
- `evals` : appels à l'évaluation ;
- `time_ms` : temps de calcul ;
- `depth_reached` : profondeur atteinte ;
- `timed_out` : coup coupé par le temps ;
- `tt_hits` : succès du cache.

---

## 7. Le déroulement d'une partie (`harness.py`)

`play_game(engine, black, white, *, game_id, out_dir, seed)` :

1. appelle `new_game()` sur les deux joueurs ;
2. tant que la partie n'est pas finie :
   - récupère les coups légaux ;
   - applique les passes automatiquement, sans appeler l'IA ;
   - demande un coup au joueur courant ;
   - vérifie la légalité ;
   - applique le coup ;
3. calcule le gagnant ;
4. écrit les résultats.

### Sorties

- `runs/moves.csv` : un coup par ligne ;
- `runs/matches.csv` : une partie par ligne, avec la graine et le nombre de
  violations de temps ;
- `runs/games/<id>.txt` : rejeu de la partie avec scores d'évaluation.

---

## 8. Les joueurs (`players.py`, `human.py`)

- `HumanPlayer` : lit un coup au clavier (`d3` ou `pass`).
- `Agent` : IA.
- `players.py` : construit un joueur à partir d'un profil JSON.

Exemple de profil :

```json
"mixed_ai": {
  "type": "ai",
  "strategy": "mixed",
  "algo": "alphabeta",
  "depth": 6,
  "budget_ms": 1000
}
```

---

## 9. Le CLI (`cli.py`)

```bash
python cli.py human mixed_ai
python cli.py positional_ai mobility_ai 5
python cli.py positional_ai mobility_ai 5 --seed 42
python cli.py replay runs/games/<game_id>.txt
```

- argument 1 = profil des noirs ;
- argument 2 = profil des blancs ;
- argument 3 = nombre de parties ;
- `--seed N` = graine du harnais (0 par défaut).

`replay` relit un fichier de rejeu, vérifie que chaque coup est légal et
réaffiche le déroulé avec le score après chaque ply. C'est la démonstration
facile à faire à l'oral : on montre la trace, puis on la rejoue.

---

## 10. Les campagnes (`campaigns.py`)

```bash
python campaigns.py
```

Chaque stratégie affronte les autres, couleurs alternées, deux parties par
confrontation.

### Protocole reproductible

- 24 parties au total ;
- profondeur fixe : `depth=3` ;
- budget : `budget_ms=10 000`, jamais atteint (la profondeur borne la
  recherche) ;
- graine : `seed=0` ;
- deux exécutions successives donnent exactement les mêmes tableaux.

### Résultats obtenus

| Stratégie | Victoires | Défaites | Nulles |
|---|---|---|---|
| Positionnelle | 10 | 0 | 2 |
| Absolue | 0 | 12 | 0 |
| Mobilité | 6 | 4 | 2 |
| Mixte | 6 | 6 | 0 |

Confrontations directes (victoires-nulles-défaites de la stratégie en ligne) :

| Noir \ Blanc | Positionnelle | Absolue | Mobilité | Mixte |
|---|---|---|---|---|
| Positionnelle | — | 2-0-0 | 1-1-0 | 2-0-0 |
| Absolue | 0-0-2 | — | 0-0-2 | 0-0-2 |
| Mobilité | 0-1-1 | 2-0-0 | — | 1-0-1 |
| Mixte | 0-0-2 | 2-0-0 | 1-0-1 | — |

Conclusion : la positionnelle domine (10 victoires, 2 nulles, aucune défaite) ;
l'absolue est la plus faible car elle privilégie le nombre de pions trop tôt ;
la mobilité et la mixte se neutralisent souvent.

### Pourquoi ces résultats sont fiables

L'ancien protocole utilisait un budget de 0,1 s : la profondeur atteinte
dépendait de la charge de la machine, donc les tableaux changeaient d'une
exécution à l'autre. En fixant la profondeur à 3 et en laissant un budget très
large, on mesure les stratégies, pas la vitesse du processeur.

---

## 11. L'interface web (`web/`)

```bash
python web/server.py 8000
```

Puis http://localhost:8000.

- plateau cliquable ;
- coups légaux surlignés ;
- choix des profils noir/blanc ;
- bouton « Coup IA » ;
- auto-play IA vs IA ;
- bouton « Pause », actif même pendant une recherche ;
- indicateur « IA réfléchit… » ;
- infos : coup, évaluation, nœuds, évals, temps, profondeur.

Côté serveur, `ThreadingHTTPServer` traite plusieurs requêtes à la fois, mais un
verrou protège l'état de la partie. Trois garde-fous sont faciles à montrer :

- une deuxième recherche simultanée est refusée avec **HTTP 409** ;
- si l'état change pendant la recherche (hash différent de l'instantané), la
  réponse est marquée `stale` et n'est pas appliquée ;
- un JSON invalide renvoie **HTTP 400**.

Changer de stratégie ou de profil via « Appliquer » réinitialise la partie et
reconstruit les joueurs.

---

## 12. Les tests (`tests.py`)

```bash
python tests.py
```

La suite se termine par `TOUT EST OK`.

### Perft

Compte les positions atteignables :

| Profondeur | Attendu |
|---|---|
| 1 | 4 |
| 2 | 12 |
| 3 | 56 |
| 4 | 244 |
| 5 | 1 396 |
| 6 | 8 200 |

Si les nombres correspondent, les règles de base sont correctes. La profondeur
7 a aussi été vérifiée à 55 092, en dehors de la suite pour ne pas ralentir
l'exécution.

### Autres tests

- `test_symmetry_and_bounds` : `eval(s,1) = -eval(s,2)` et `|eval| < 1000` ;
- `test_hash_consistency` : hash recalculé identique après un coup ;
- `test_pass_rule` : le passe change le joueur, pas le plateau ;
- `test_terminal` : plateau plein, aucun coup possible ;
- `test_multi_direction_flips` : retournements dans plusieurs directions ;
- `test_illegal_moves` : coups hors plateau et passe illégal refusés ;
- `test_notation` : aller-retour `d3` ↔ index, entrées invalides rejetées ;
- `test_hash_incremental` : hash incrémental vérifié sur 50 parties aléatoires.

---

## 13. Le contrat (`CONTRACT.md`)

Il définit les interfaces entre :

- **module A** (Théo) : moteur, évaluations, humain, harnais ;
- **module B** (binôme) : recherche.

Point clé : une seule fonction `eval(state, player)` relie les deux.

Règles :

- un agent = un cache propre ;
- l'agent n'accède qu'à l'API publique du moteur ;
- toute modification du contrat = accord des deux.

La version courante est **1.1**. Les clarifications récentes (emplacement des
tests, signature de `make_evaluator`, algorithmes non encore implémentés) n'ont
changé aucune interface.

---

## 14. Le module B en R (`module_b/`, Habib Aidara)

Le module B est un programme R autonome (13 fichiers) qui réimplémente le jeu
complet : plateau, règles, évaluations, interface graphique à la souris, et
cinq versions de la recherche. Le contrat prévoyait une extension de
`agent.py` ; le dev B a livré un programme séparé. Ce choix coûte une double
implémentation des règles, mais il rend la validation croisée possible : les
deux moteurs n'ont aucun code commun.

Conventions : blanc = −1, noir = 1, donc l'adversaire s'obtient par
`-joueur`, ce qui simplifie NegaMax. Les blancs commencent, comme dans le
module A. Les profondeurs sont comptées en demi-coups ; `PROFONDEUR_ENONCE(p)`
vaut `2 * p`, car l'énoncé compte un coup des deux joueurs.

Les cinq recherches (`ia.R`) partagent la même racine : `minmax` (alternance
max/min), `negamax` (une branche, négation), `alphabeta`, `negamax_ab` et la
même version avec table de transposition. La racine conserve tous les coups
ex æquo grâce à une marge de 0,5 sur des valeurs entières, ce qui rend
l'équivalence mesurable exactement. La table (`memoire.R`) indexe un
environnement de hachage par la position et le joueur ; chaque entrée porte
valeur, profondeur, type de borne (`EXACTE`, `MINORANT`, `MAJORANT`) et
meilleur coup. Le time-out lève une condition R (`temps_ecoule`) dans
`compter_noeud` ; l'approfondissement itératif conserve la dernière
profondeur terminée, et si même la profondeur 1 ne finit pas, le coup le mieux
placé selon les poids est joué. L'ordonnancement trie les coups par poids de
case décroissant, avec le coup de la mémoire en tête. Un seul coup légal est
joué sans recherche (0 nœud). Chaque joueur reçoit sa propre table : deux IA
ne partagent aucun arbre.

Résultats à retenir :

- équivalence : 200 mesures (10 ouvertures, profondeurs 1 à 4), 200/200 même
  valeur et mêmes meilleurs coups ;
- élagage : nœuds divisés par 11,5 à profondeur 4 (8 018 → 697), temps
  538 → 89 ms ; la table ne retire que 2 % de nœuds sur des ouvertures
  distinctes, pour 10 % de temps en plus ;
- tournoi des stratégies (120 parties, profondeur 4) : mobilité 53/60, mixte
  37/60, positionnelle 28/60, absolue 2/60 — classement différent de la
  campagne du module A (24 parties, profondeur 3), écart expliqué au rapport
  (§4.5) ;
- match contre le module A par HTTP (`match.R`) : 404 parties, 322 victoires
  R, 5 nulles, 77 défaites (80,3 %), et 24 657 positions où les coups légaux
  des deux moteurs ont été comparés sans aucun désaccord ;
- perft du module B identique à celui du module A (4, 12, 56, 244, 1 396,
  8 200) ; 11 blocs de tests dans `tests.R`.

Questions probables de l'enseignant sur ce module : « Pourquoi deux
implémentations ? » (indépendance = validation croisée réelle) ; « Pourquoi
NegaMax est-il plus compact ? » (une branche, bornes niées) ; « La table sert
à quelque chose ? » (peu sur des ouvertures distinctes, −2 % de nœuds, mais
elle deviendrait utile sur des ouvertures répétées) ; « Pourquoi la mobilité
gagne-t-elle ici alors que la positionnelle gagne dans la campagne A ? »
(protocoles différents : 120 parties contre 24, profondeur 4 contre 3, poids
de coin 20 contre 10).

---

## 15. Ce qu'il faut savoir dire à l'oral

### « Pourquoi des bitboards ? »

Parce que les opérations sur les bits sont rapides et compactes : tester une
case, retourner des pions, calculer un hash.

### « Pourquoi Alpha-Bêta ? »

Il donne le même résultat que Min-Max mais coupe les branches inutiles, donc
il va plus profond dans le même temps.

### « Pourquoi une table de transposition ? »

Pour éviter de réanalyser une position déjà vue. Elle change la vitesse, pas
le résultat.

### « Pourquoi l'approfondissement itératif ? »

Pour respecter le temps : on garde toujours le meilleur coup de la dernière
profondeur terminée.

### « Pourquoi quatre évaluations ? »

Pour comparer objectivement plusieurs hypothèses de jeu : matériel, position,
mobilité, et une combinaison adaptée aux phases.

### « Les deux IA sont-elles indépendantes ? »

Oui : chaque `Agent` a sa propre table de transposition et son propre
historique. Aucun état partagé.

### « Pourquoi la campagne ne dépend-elle pas du temps machine ? »

Parce qu'elle fixe la profondeur à 3 et un budget de 10 s jamais atteint. La
graine est fixée à 0 : deux exécutions donnent les mêmes tableaux. Le time-out
est testé à part.

### « Quelles sont les limites ? »

- profondeur limitée par le temps en partie réelle ;
- pas d'apprentissage ;
- pas de livre d'ouverture ;
- réutilisation de l'arbre partielle (meilleur coup précédent) ;
- seul Alpha-Bêta est implémenté à ce stade (Min-Max et NegaMax : module B).

### « Quelles perspectives ? »

- apprentissage par renforcement ;
- meilleure réutilisation de l'arbre ;
- élagage plus avancé ;
- ouverture précalculée.

---

## 16. Démonstration rapide

```bash
cd othello
python tests.py
python cli.py human mixed_ai
python cli.py positional_ai mobility_ai 5 --seed 42
python cli.py replay runs/games/<game_id>.txt
python campaigns.py
python web/server.py 8000
cd module_b && Rscript execution.R   # tests du module B (11 blocs)
```

Puis montrer l'interface web et une partie IA vs IA avec pause.
