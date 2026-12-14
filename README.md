# Othello — Projet IA

Projet universitaire d'IA pour le jeu d'Othello, réalisé en binôme :
**Théo Cornu** (dev A) et **Habib Aidara** (dev B). Deux programmes
indépendants se valident mutuellement.

| Module | Contenu | Langage |
|---|---|---|
| Module A (racine) | Moteur bitboards, 4 évaluations, harnais, campagnes reproductibles, CLI, interface web, tests | Python (bibliothèque standard) |
| Module B (`module_b/`) | Règles réimplémentées, 5 recherches (Min-Max, NegaMax, Alpha-Bêta, NegaMax Alpha-Bêta, avec mémoire), table de transposition, time-out, tournoi de 120 parties, match de 404 parties contre le module A | R |

Résultats clés : les cinq formulations de la recherche donnent la même valeur
sur 200 mesures (l'élagage divise les nœuds par 11,5 à profondeur 4) ; le match
croisé A contre B compte 404 parties et 24 657 positions comparées sans aucun
désaccord sur les coups légaux. Détail chapitre par chapitre dans les sections
ci-dessous et dans `RAPPORT.md`. La branche `main` est la branche unique du
dépôt : le module B y est intégré dans `module_b/`.

Démarrage rapide des deux modules :

```bash
python tests.py                                   # module A : TOUT EST OK
cd module_b && Rscript execution.R                # module B : 11 blocs de tests
```

---

## 1. Installation

Le projet utilise uniquement la bibliothèque standard Python (3.11+).
Aucune dépendance à installer.

```bash
cd othello
python tests.py
```

La sortie attendue se termine par `TOUT EST OK`.

---

## 2. Lancer une partie

### Terminal

```bash
# humain contre IA mixte
python cli.py human mixed_ai

# IA positionnelle contre IA mobilité, 5 parties
python cli.py positional_ai mobility_ai 5

# cinq parties avec une graine explicite
python cli.py positional_ai mobility_ai 5 --seed 42

# rejouer une partie enregistrée
python cli.py replay runs/games/<game_id>.txt

# liste des profils disponibles
python cli.py --help
```

### Interface web

```bash
python web/server.py 8000
```

Puis ouvrir http://localhost:8000.

L'interface permet :

- de choisir le profil des joueurs noir et blanc (humain ou IA) ;
- de jouer un coup avec le bouton « Coup IA » ;
- de lancer un auto-play IA contre IA avec le bouton « Auto IA vs IA » ;
- de mettre en pause à tout moment avec « Pause », y compris pendant qu'une
  recherche est en cours ;
- de voir le coup choisi, l'évaluation, les nœuds, les évals, le temps et la
  profondeur.

---

## 3. Structure du projet

| Fichier | Rôle |
|---|---|
| `config.py` | Configuration centrale (constantes du jeu et valeurs par défaut). |
| `players_config.json` | Profils de joueurs (humain / IA et leurs paramètres). |
| `engine.py` | Moteur : règles, coups légaux, retournements, passe, fin, hash, perft. |
| `evals.py` | Les 4 stratégies d'évaluation. |
| `agent.py` | Agent de recherche Alpha-Bêta, table de transposition, time-out. |
| `human.py` | Joueur humain au clavier. |
| `players.py` | Fabrique de joueurs à partir des profils JSON. |
| `harness.py` | Déroulement d'une partie et export CSV/TXT. |
| `cli.py` | Ligne de commande : parties, graine, rejeu. |
| `campaigns.py` | Campagnes reproductibles entre stratégies (round-robin + tableaux). |
| `tests.py` | Tests de conformité (perft, évaluations, hash, règles). |
| `web/server.py` | Serveur HTTP multi-thread (API JSON + fichiers statiques). |
| `web/index.html` | Interface web (plateau, panneaux, historique). |
| `CONTRACT.md` | Contrat d'interface entre modules A et B. |
| `FICHE_MODULE_A.md` | Fiche synthétique du module A pour le binôme (module B). |
| `REPARTITION.md` | Répartition détaillée du travail entre les deux développeurs. |
| `RAPPORT.md` | Rapport complet (source Markdown). |
| `RAPPORT.docx` | Rapport formaté, prêt à importer dans Google Docs. |
| `RAPPORT.pdf` | Aperçu PDF du rapport. |
| `module_b/` | Module B en R : règles, évaluations, cinq recherches, interface, tournoi, match. |
| `module_b/resultats/` | CSV des expériences, du tournoi et du match contre Python, et leurs figures. |
| `figures/` | Captures et figures du rapport (figures 1 à 12). |
| `JOURNAL.md` | Cahier de bord des décisions et résultats. |
| `GUIDE.md` | Explication complète du projet pour l'oral. |
| `Othello_Colab.ipynb` | Notebook pour Google Colab. |

---

## 4. Configuration

### `config.py`

Toutes les valeurs modifiables sont regroupées ici :

- `CONTRACT_VERSION` : version du contrat ;
- `BOARD_SIZE`, `CELL_COUNT` : taille du plateau ;
- `EMPTY`, `BLACK`, `WHITE`, `PASS` : valeurs des cases et du passe ;
- `EVALUATION_BOUND`, `TERMINAL_SCORE_BASE` : bornes d'évaluation ;
- `EARLY_MOVES`, `ENDGAME_EMPTIES` : seuils de la stratégie mixte ;
- `DEFAULT_STRATEGY`, `DEFAULT_ALGO`, `DEFAULT_DEPTH`, `DEFAULT_BUDGET_MS` ;
- `TIME_TOLERANCE` : tolérance du budget temps ;
- `ZOBRIST_SEED` : graine du hash ;
- `OUTPUT_DIR` : dossier des résultats.

### `players_config.json`

Définit les profils utilisables par le CLI et l'interface web. Les blancs
commencent : par défaut, l'humain joue les noirs et l'IA ouvre la partie avec
les blancs, ce qui rend le bouton « Coup IA » immédiatement utilisable.

```json
{
  "default_black": "human",
  "default_white": "mixed_ai",
  "profiles": {
    "human": {"type": "human", "name": "Humain"},
    "mixed_ai": {
      "type": "ai",
      "name": "IA Mixte",
      "strategy": "mixed",
      "algo": "alphabeta",
      "depth": 6,
      "budget_ms": 1000
    }
  }
}
```

Chaque profil IA précise : stratégie, algorithme, profondeur et budget en
millisecondes.

---

## 5. Moteur — `engine.py`

### `State`

Objet immuable (`@dataclass(frozen=True, slots=True)`) représentant une
position :

- `black` : bitboard des pions noirs ;
- `white` : bitboard des pions blancs ;
- `player` : joueur au trait ;
- `move_number` : nombre de coups posés ;
- `hash` : hash Zobrist de la position, côté au trait inclus.

### `OthelloEngine`

- `initial_state()` : position de départ (blancs commencent) ;
- `legal_moves(state)` : coups légaux, `[PASS]` si seul le passe est possible,
  `[]` si fin ;
- `apply_move(state, move)` : nouvelle position, lève `ValueError` si le coup
  est illégal ;
- `is_terminal(state)` : fin de partie ;
- `score(state)` : `(noirs, blancs)` ;
- `mobility(state, player)` : nombre de coups légaux d'un joueur ;
- `board_list(state)` : plateau sous forme de 64 entiers ;
- `to_notation(move)` / `from_notation(text)` : conversion `d3` ↔ index ;
- `perft(state, depth)` : comptage de positions pour valider les règles.

Le hash Zobrist est calculé à partir de la graine fixe `ZOBRIST_SEED`, puis
mis à jour de façon incrémentale à chaque coup : le hash stocké dans `State`
est toujours égal au hash recalculé depuis zéro. C'est ce qui rend les parties
reproductibles et la table de transposition fiable.

---

## 6. Évaluations — `evals.py`

Une évaluation est une fonction `eval(state, player) -> float` :

- positive si la position est favorable à `player` ;
- zéro-somme : `eval(state, 1) == -eval(state, 2)` ;
- bornée par `EVALUATION_BOUND`.

### Les quatre stratégies

1. **Positionnelle** : somme des poids statiques du plateau.
   Les coins valent 100, les cases instables sont pénalisées.
2. **Absolue** : différence du nombre de pions.
3. **Mobilité** : différence de coups possibles, bonus pour les coins,
   différence de pions.
4. **Mixte** : positionnelle en début de partie, mobilité au milieu, absolue en
   fin de partie.

`make_evaluator(name, engine)` renvoie l'évaluation demandée.
Les noms valides sont dans `EVALUATION_NAMES`.

---

## 7. Recherche — `agent.py`

### `MoveResult`

Résultat d'un coup :

- `move`, `eval_score`, `nodes`, `evals`, `time_ms`,
  `depth_reached`, `timed_out`, `tt_hits`.

### `Agent`

- `choose_move(state)` : choisit un coup légal ;
- `new_game(color)` : vide le cache et réinitialise la graine ;
- utilise un approfondissement itératif avec Alpha-Bêta (sémantique Minimax) ;
- respecte `time_budget_ms` ;
- trie les coups (coup de la table de transposition, meilleur coup précédent,
  coins d'abord) ;
- possède sa propre table de transposition : deux agents ne partagent rien.

Valeurs terminales : `signe(diff) * (TERMINAL_SCORE_BASE + |diff|)`.

**État actuel** : seul `algo="alphabeta"` est implémenté. Les valeurs
`minimax`, `negamax` et `negamax_ab` sont prévues par le contrat mais lèvent
`NotImplementedError("algorithme non implémenté : <algo> (module B)")` tant que
le module B n'est pas livré. L'agent actuel n'est donc pas un Min-Max pur : il
s'agit d'un Alpha-Bêta à sémantique Minimax.

---

## 8. Joueur humain — `human.py`

`HumanPlayer` :

- affiche les coups légaux en notation `d3` ;
- lit le coup au clavier ;
- redemande en cas de saisie illégale ;
- renvoie un `MoveResult` avec `nodes = evals = 0`.

---

## 9. Fabrique de joueurs — `players.py`

- `load_player_config()` : lit `players_config.json` ;
- `make_ai(...)` : construit un agent ;
- `make_human(...)` : construit un joueur humain ;
- `make_player(engine, profile)` : construit depuis un profil ;
- `make_profile_player(engine, name, config)` : construit depuis un nom de
  profil.

C'est le point d'entrée utilisé par le CLI et le serveur web.

---

## 10. Harnais — `harness.py`

```python
play_game(engine, black, white, *, game_id, out_dir, seed)
```

- appelle `new_game` sur les deux joueurs ;
- applique les passes automatiquement, sans appeler `choose_move` ;
- vérifie la légalité des coups (un coup illégal fait perdre par forfait) ;
- compte les `timeout_violations` au-delà de `TIME_TOLERANCE * budget` ;
- écrit les résultats.

### Sorties

- `runs/moves.csv` : un coup par ligne, en-tête conforme à `CONTRACT.md` §8 ;
- `runs/matches.csv` : une partie par ligne, avec la colonne `seed` ;
- `runs/games/<game_id>.txt` : rejeu de la partie, en-tête
  `# game_id=... seed=... contract=1.1`, puis `ply;joueur;coup;eval_score`.

Les fichiers CSV sont ouverts en ajout : l'en-tête n'est écrit que si le
fichier est vide.

---

## 11. CLI — `cli.py`

```bash
python cli.py <profil_noir> <profil_blanc> [nb_parties] [--seed N]
python cli.py replay <fichier.txt>
```

Les profils sont lus dans `players_config.json`.
Le script construit les joueurs, lance les parties et affiche le gagnant,
le score final et le nombre de coups.

`--seed` fixe la graine transmise au harnais (valeur par défaut : 0), donc les
parties sont reproductibles. `replay` relit un fichier
`runs/games/<game_id>.txt`, vérifie chaque coup et réaffiche le déroulé avec le
score après chaque ply.

---

## 12. Campagnes — `campaigns.py`

```bash
python campaigns.py
```

Lance un round-robin reproductible entre les quatre stratégies et affiche :

- le tableau des victoires / défaites / nulles ;
- le tableau des confrontations directes.

Les résultats sont aussi écrits dans `runs/campaign_summary.md`.

### Protocole

- 24 parties : 2 parties par confrontation ordonnée, couleurs alternées ;
- profondeur fixe `depth=3` ;
- budget `budget_ms=10 000`, **jamais atteint** : c'est la profondeur qui borne
  la recherche, donc les parties sont reproductibles ;
- graine `seed=0` ;
- deux exécutions successives donnent exactement les mêmes tableaux.

Le time-out n'est pas mesuré par cette campagne : il est testé séparément par
le module B, avec des budgets volontairement minuscules.

### Résultats

| Stratégie | Victoires | Défaites | Nulles |
|---|---|---|---|
| positional | 10 | 0 | 2 |
| absolute | 0 | 12 | 0 |
| mobility | 6 | 4 | 2 |
| mixed | 6 | 6 | 0 |

Confrontations directes (victoires-nulles-défaites de la stratégie en ligne) :

| Noir \ Blanc | positional | absolute | mobility | mixed |
|---|---|---|---|---|
| positional | — | 2-0-0 | 1-1-0 | 2-0-0 |
| absolute | 0-0-2 | — | 0-0-2 | 0-0-2 |
| mobility | 0-1-1 | 2-0-0 | — | 1-0-1 |
| mixed | 0-0-2 | 2-0-0 | 1-0-1 | — |

---

## 13. Interface web — `web/`

### `web/server.py`

Serveur HTTP basé sur `ThreadingHTTPServer`, avec un verrou `threading.Lock`
partagé :

- `GET /api/state` : état courant ;
- `GET /api/profiles` : profils disponibles ;
- `POST /api/config` : choisit les profils noir/blanc et **réinitialise la
  partie** ;
- `POST /api/new` : nouvelle partie ;
- `POST /api/move` : joue un coup humain ;
- `POST /api/ai` : fait jouer l'IA courante.

Garanties de concurrence :

- un drapeau `AI_BUSY` empêche deux recherches simultanées : la seconde
  requête reçoit **HTTP 409** ;
- la recherche travaille sur un instantané de l'état ; le résultat n'est
  appliqué que si le hash n'a pas changé, sinon la réponse porte
  `{"stale": true}` ;
- un corps JSON invalide renvoie **HTTP 400** ;
- changer de stratégie reconstruit le joueur, ce qui vide sa table de
  transposition.

### `web/index.html`

Page unique sans dépendance :

- plateau 8×8 cliquable ;
- surlignage des coups légaux ;
- panneau de score et d'informations ;
- sélection des profils ;
- auto-play et pause (la pause interrompt la boucle, y compris pendant une
  recherche) ;
- indicateur « IA réfléchit… » ;
- historique des coups.

---

## 14. Tests — `tests.py`

```bash
python tests.py
```

Contenu :

- `test_perft` : profondeurs 1 à 6 → 4, 12, 56, 244, 1 396, 8 200
  (la profondeur 7 a été vérifiée à 55 092 en dehors de la suite) ;
- `test_symmetry_and_bounds` : antisymétrie et bornes des évaluations ;
- `test_hash_consistency` : hash incrémental égal au hash recalculé après un
  coup ;
- `test_pass_rule` : règle de passe (`[PASS]`, joueur inchangé, hash recalculé) ;
- `test_terminal` : plateau plein, aucun coup, `is_terminal` vrai ;
- `test_multi_direction_flips` : retournements dans plusieurs directions ;
- `test_illegal_moves` : rejet des coups hors plateau et du passe illégal ;
- `test_notation` : aller-retour `to_notation` / `from_notation` et rejet des
  entrées invalides ;
- `test_hash_incremental` : hash incrémental vérifié sur 50 parties aléatoires.

---

## 15. Contrat — `CONTRACT.md`

Le contrat décrit les interfaces entre :

- module A : moteur, évaluations, humain, harnais ;
- module B : agent de recherche.

Toute modification doit être répercutée dans `CONTRACT.md` et acceptée par les
deux parties. La version courante est **1.1** ; les clarifications récentes
n'ont changé aucune interface.

`FICHE_MODULE_A.md` résume en une page ce que le module B peut utiliser.

---

## 16. Rapport — `RAPPORT.*`

- `RAPPORT.md` : source complète du rapport (module A et module B).
- `RAPPORT.docx` : version formatée à importer dans Google Docs.
- `RAPPORT.pdf` : aperçu.

Le rapport contient : introduction, analyse, validations chiffrées, discussion,
conclusion, bibliographie, annexes et listes des figures et des tableaux.

---

## 17. Google Colab

1. Ouvrir `Othello_Colab.ipynb`.
2. Uploader les fichiers `.py` et `players_config.json` dans `/content`.
3. Exécuter les cellules : tests complets, IA contre IA, humain contre IA,
   campagne reproductible (profondeur 3, budget 10 000 ms, graine 0), rejeu,
   interface web.

---

## 18. Reproductibilité

- graine Zobrist fixe (`ZOBRIST_SEED`) et hash incrémental vérifié ;
- `--seed` explicite pour le CLI, `seed=0` pour les campagnes ;
- budget temps fixe, mais profondeur fixe dans les campagnes : le budget n'est
  jamais atteint, donc aucune course au temps ne perturbe les résultats ;
- profils et paramètres dans des fichiers de configuration ;
- résultats horodatés par `game_id`, avec la graine dans `matches.csv` et dans
  l'en-tête du fichier de rejeu ;
- aucune dépendance externe.

---

## 19. Module B — `module_b/`

Le module B est un programme R indépendant, écrit par Habib Aidara. Il
réimplémente le jeu complet et sert de contrôle croisé au module A.

| Fichier | Rôle |
|---|---|
| `constantes.R` | Codage du plateau, conversions indice / notation, joueurs (blanc −1, noir 1). |
| `plateau.R` | Position initiale, affichage console. |
| `regles.R` | Coups légaux, retournements, passe, fin de partie, perft. |
| `partie.R` | Boucle de jeu, joueur humain au clavier. |
| `evaluation.R` | Deux matrices de poids et les quatre stratégies. |
| `memoire.R` | Table de transposition (valeur, profondeur, borne, meilleur coup). |
| `ia.R` | Min-Max, NegaMax, Alpha-Bêta, NegaMax Alpha-Bêta, version avec mémoire, time-out et approfondissement itératif. |
| `interface.R` | Interface graphique à la souris. |
| `experiences.R` | Comparaison des algorithmes, tournoi des stratégies. |
| `match.R` | Match contre le module A par son API HTTP, avec vérification des règles. |
| `figures.R` | Graphiques produits à partir des CSV. |
| `tests.R` | Onze blocs de tests et perft. |
| `execution.R` | Charge le projet et lance les tests. |
| `jouer.R` | Lance une partie. |

Lancer les tests : `cd module_b && Rscript execution.R`. Refaire les
expériences (environ 35 minutes) : `lancer_experiences()`. Le match demande le
serveur du module A (`python3 web/server.py 8765`) et les paquets R `jsonlite`
et la commande `curl`.

Résultats livrés dans `module_b/resultats/` : perft jusqu'à la profondeur 6,
200 mesures de comparaison des cinq recherches, 120 parties de tournoi,
20 parties de comparaison des matrices de poids, 404 parties de match contre le
module A avec 24 657 positions vérifiées.
