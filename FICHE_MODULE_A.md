# Fiche module A — moteur, évaluations, harnais

Document destiné au module B (recherche). Il résume ce qui est livré, ce qui
est utilisable, et les pièges à connaître. Référence complète : `CONTRACT.md`
(version 1.1).

## Rôle

Le module A fournit tout ce qui entoure la recherche : règles du jeu, état
immuable, hash Zobrist, quatre évaluations, joueur humain, harnais de partie et
exports CSV/TXT. Le module B n'a qu'à écrire un `Player` qui choisit un coup.

## Fichiers

| Fichier | Contenu |
|---|---|
| `config.py` | Constantes (`BLACK`, `WHITE`, `PASS`, bornes, seuils, graines). |
| `engine.py` | `State`, `OthelloEngine` (règles, hash, perft). |
| `evals.py` | `make_evaluator(name, engine)` et les 4 stratégies. |
| `human.py` | `HumanPlayer`. |
| `players.py` | Fabrique de joueurs depuis `players_config.json`. |
| `harness.py` | `play_game(...)` et écriture des sorties. |
| `tests.py` | Suite de conformité du module A. |

## Entrées / sorties publiques

Entrées utilisables par le module B :

- `OthelloEngine.initial_state()`, `legal_moves(state)`,
  `apply_move(state, move)`, `is_terminal(state)`, `score(state)`,
  `mobility(state, player)` ;
- champs publics de `State` : `black`, `white`, `player`, `move_number`,
  `hash` ;
- `make_evaluator(name, engine)` avec
  `name ∈ {"positional", "absolute", "mobility", "mixed"}`.

Sorties attendues du module B :

```python
@dataclass(frozen=True)
class MoveResult:
    move: int
    eval_score: float
    nodes: int
    evals: int
    time_ms: float
    depth_reached: int
    timed_out: bool
    tt_hits: int

class Player:
    name: str
    def new_game(self, color: int) -> None: ...
    def choose_move(self, state) -> MoveResult: ...
```

Le harnais appelle `new_game(BLACK)` puis `new_game(WHITE)` au début, et
`choose_move(state)` à chaque tour. Il n'appelle jamais `choose_move` quand
`legal_moves(state) == [PASS]`.

## Ce que le module B peut utiliser

- L'API publique du moteur uniquement (pas `_legal_moves_for`, pas
  `_hash`, pas `zobrist_table`).
- `state.hash` comme clé de table de transposition ; le hash inclut le joueur
  au trait.
- Les évaluations du module A via `make_evaluator`, sans les modifier.

## Pièges connus

1. **Passe.** `legal_moves` renvoie `[PASS]` si le joueur au trait n'a aucun
   coup mais que l'adversaire en a un, et `[]` si la partie est finie.
   `apply_move(state, PASS)` ne change que `player` : `move_number` reste
   identique. Ne pas confondre `[PASS]` et `[]`.
2. **Hash.** Il est calculé de façon incrémentale par le moteur. Ne jamais le
   recalculer ni le modifier dans l'agent ; deux positions différentes peuvent
   partager un hash par collision, donc stocker aussi `(black, white, player)`
   dans chaque entrée de cache.
3. **Immuabilité.** `State` est `frozen=True, slots=True`. Toute « modification »
   passe par `apply_move`, qui renvoie un nouvel objet. Ne jamais écrire dans
   `state.black`, etc.
4. **Budget temps.** `time_budget_ms` est par coup. La tolérance du harnais est
   `time_ms <= 1.10 * budget`. Un dépassement est compté dans
   `timeout_violations`. Toujours renvoyer un coup légal, même après une
   coupure.
5. **Un agent = un cache.** Aucun état partagé entre deux agents ;
   `new_game` doit vider le cache.
6. **Un seul coup légal.** Le harnais appelle quand même `choose_move` ; le
   renvoyer sans recherche est autorisé et attendu.

## Lancer les tests

```bash
python tests.py
```

Attendu : `TOUT EST OK` (perft 1→6, antisymétrie et bornes, hash, passe,
fin de partie, retournements, coups illégaux, notation, hash incrémental).
