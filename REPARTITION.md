# Projet Othello — Répartition du travail v2

## 1. Verdict sur la répartition précédente

**Cohérente sur le principe** (contrat d'abord, moteur découplé des IA), mais trois défauts :

| Problème | Conséquence |
|---|---|
| **Charge déséquilibrée** : A a le moteur (petit, ~1-2 jours) + infra ; B a MinMax, AB, NegaMax, TT, time-out, réutilisation, 4 évaluations | B est le goulot d'étranglement, A finit tôt et attend |
| **Silos** : chacun ne connaît que sa moitié | À l'oral / dans le rapport, personne ne peut défendre l'ensemble |
| **Pas de contrôle croisé prévu** | Les bugs d'un module se découvrent tard (à l'intégration) |

## 2. Nouvelle coupe : par interface naturelle

La frontière la plus propre entre deux modules est **la fonction d'évaluation** : la recherche reçoit une fonction `eval(state, player) -> float` en paramètre. Elle ne sait pas comment elle est calculée.

| **Dev A — Règles, Évaluation, Expériences** | **Dev B — Recherche & Performance** |
|---|---|
| Moteur : coups légaux, retournements, passe, fin de partie | Min-Max de base (profondeur fixe) |
| Tests des règles (perft, voir §5) | Alpha-Bêta, puis NegaMax |
| Les 4 stratégies d'évaluation (positionnelle, absolue, mobilité, mixte par phases) | Time-out + approfondissement itératif (fallback = coup légal) |
| Justification théorique de chaque évaluation (poids, coins, phases) | Table de transposition (Zobrist) = « états déjà traités » |
| CLI humain vs IA, rejeu des parties, export `.txt` du score d'éval | Réutilisation de l'arbre du tour précédent |
| Harnais de matchs (N parties, seeds, CSV) | Instrumentation : nœuds, temps, profondeur atteinte |
| Campagnes de matchs entre stratégies | Comparaison MinMax vs AB vs NegaMax (mêmes critères) |

**Pourquoi c'est mieux :**
- Charge équilibrée : A a beaucoup de réflexion « Othello » (évaluations + expériences), B a la technique algorithmique.
- Interface minimale : une seule fonction `eval` entre les deux. Chacun peut tester seul (B avec une éval triviale = différence de pions, A avec une recherche de profondeur 1-2 maison).
- Chaque personne possède un **bloc complet de rapport** (voir §6).

> Si vous êtes 3 : le 3e prend le harnais de matchs + campagnes + figures + bibliographie.

## 3. Contrat à figer avant de coder (`CONTRACT.md`)

```python
# Convention : plateau = 64 cases, 0 vide / 1 noir / 2 blanc, index = 8*ligne + colonne
# Les blancs commencent (cf. sujet) -> à noter dans le contrat

class OthelloEngine:            # A
    def initial_state() -> State
    def legal_moves(state) -> list[int]       # [] = passe
    def apply_move(state, move) -> State      # état immuable
    def is_terminal(state) -> bool
    def score(state) -> tuple[int, int]

Evaluator = Callable[[State, int], float]     # A : eval(state, player)

class Agent:                    # B — une instance par IA
    def __init__(self, evaluator, max_depth, time_budget_ms, algo="alphabeta")
    def choose_move(state, legal_moves) -> MoveResult
    # état interne privé : table de transposition, arbre précédent, compteurs

MoveResult = {move, eval_score, nodes, time_ms, depth_reached}
```

Règles : une instance d'`Agent` = un cache propre (deux IA = deux arbres distincts, exigence du sujet). L'IA ne touche pas aux internes du moteur. Toute modification du contrat = accord des deux.

## 4. Planning (à caler sur votre date de rendu)

| Phase | A | B | Ensemble |
|---|---|---|---|
| **0 — Jour 1** | | | Contrat, repo, conventions git, format CSV/logs. A livre un moteur minimal en 1 jour |
| **1 — Semaine 1** | Règles complètes + tests perft, éval absolue + positionnelle | Min-Max + éval triviale, puis Alpha-Bêta | **Walkthrough de 30 min** en fin de semaine (§7) |
| **2 — Semaine 2** | Éval mobilité + mixte, CLI humain, harnais | NegaMax, time-out, itérative, TT | **Échange de revue** : chacun relit et teste le code de l'autre |
| **3 — Semaine 3** | Campagnes de matchs (stratégies) | Campagnes de perf (algos) | Intégration IA vs IA, humain vs IA |
| **4 — Semaine 4** | Rapport (sections A) | Rapport (sections B) | Discussion, intro, conclusion, relecture croisée |

## 5. Garantir que chacun est « correct » dans son travail

**Pour le moteur (A) — tests de référence Othello (perft depuis la position de départ) :**

| Profondeur | Nombre de positions |
|---|---|
| 1 | 4 |
| 2 | 12 |
| 3 | 56 |
| 4 | 244 |
| 5 | 1 396 |
| 6 | 8 200 |

Si votre compteur donne ces nombres, vos règles de base sont bonnes. Ajoutez des tests pour la passe, la fin de partie et les retournements multi-directions.

**Pour la recherche (B) :**
- **Alpha-Bêta doit donner le même coup et la même valeur que Min-Max** à profondeur égale (test automatique sur 100 positions aléatoires). Écart = bug.
- NegaMax = même résultat que Min-Max.
- Le time-out ne doit **jamais** dépasser le budget et **toujours** renvoyer un coup légal.
- Avec TT activée ou non, la valeur retournée doit être identique (la TT ne change que la vitesse).

**Pour les évaluations (A) :**
- Test de symétrie : `eval(état, joueur 1) == -eval(état, joueur 2)` pour les évaluations zéro-somme.
- Chaque évaluation est justifiée dans le rapport avant d'être comparée (exigence du sujet).

**Pour tous :**
- `main` protégée, PR obligatoire, **relecteur = l'autre personne**.
- Definition of Done : tests verts + contrat respecté + docstrings à jour.
- Seeds et versions loggées dans les CSV (reproductibilité).

## 6. Rapport : chacun écrit son bloc, relit l'autre

| Section | Rédacteur | Relecteur |
|---|---|---|
| Introduction, rappel des règles | A | B |
| Analyse — modélisation, structures de données, moteur | A | B |
| Analyse — évaluations (4 stratégies, justification) | A | B |
| Analyse — Min-Max, Alpha-Bêta, NegaMax, TT, time-out | B | A |
| Validation — comparaison des algorithmes (temps, nœuds) | B | A |
| Validation — comparaison des stratégies, humain vs IA | A | B |
| **Discussion** (efficacité, position de l'humain, limites, perspectives) | **Ensemble** | — |
| Conclusion | Ensemble | — |
| Annexe code, bibliographie, figures numérotées | Chacun pour ses fichiers, B assemble | A |

## 7. Garder une vision de l'ensemble (le point clé)

1. **Fiche module d'1 page** : chacun écrit en fin de semaine 1 « comment marche mon module, ses entrées/sorties, ses pièges ». L'autre doit pouvoir la lire sans poser de question.
2. **Walkthrough hebdo de 30 min** : chacun explique son code à l'autre en partageant l'écran. Si l'autre ne comprend pas, le code ou la fiche est à clarifier.
3. **Échange de rôles en semaine 2** : A écrit un petit test sur l'algorithme de B ; B écrit un test sur le moteur de A. On comprend vraiment ce qu'on teste.
4. **Questions croisées avant le rendu** : chacun se prépare à répondre sur l'autre moitié (« pourquoi Alpha-Bêta coupe ici ? », « pourquoi ce poids sur les coins ? »). Utile si une soutenance orale a lieu.
5. **Cahier de bord partagé** (1 fichier `JOURNAL.md`) : décisions prises, bugs trouvés, résultats intermédiaires. Alimente directement la section Discussion.

## 8. Outils (gratuits)

- **GitHub** : code, PR, issues (une issue par ligne de la check-list du sujet).
- **Overleaf** (ou Google Docs) : rapport.
- **Google Colab** : lancer les campagnes de matchs et produire tableaux/figures, en important les `.py` du dépôt.
- **Trello/Notion** : suivi des tâches (facultatif si les issues GitHub suffisent).

## 9. Points ouverts à clarifier (section 10 du sujet)

- Date de rendu et modalités
- Binôme ou groupe de 3
- Langage imposé ou conseillé (Python recommandé pour aller vite ; si un langage compilé est imposé, gardez le même contrat)
- Version exacte des règles de départ (voir cours)

## 10. Ce qui a été livré en réalité

La répartition prévue n'a pas été suivie à la lettre sur le module B, et il
faut le dire clairement dans le rapport.

| Prévision | Livraison |
|---|---|
| Dev B étend `agent.py` en Python (`minimax`, `negamax`, `negamax_ab`). | Dev B a livré un **programme R autonome** (`module_b/`, 2 145 lignes) qui réimplémente règles, évaluations, cinq recherches, table de transposition, time-out et interface. |
| Comparaison des algorithmes sur les positions du module A, via `runs/moves.csv`. | Comparaison faite dans le module R sur 10 positions et 5 versions, soit 200 mesures, plus un tournoi de 120 parties et un match de 404 parties contre le module A. |
| Relecture croisée limitée au code. | Relecture croisée par le match : **24 657 positions** où les coups légaux des deux moteurs sont comparés, sans désaccord. |

Conséquence sur le contrat : `CONTRACT.md` décrit toujours un `Agent` Python
avec `NotImplementedError` pour les variantes pures. Le module A reste
conforme à cette description ; le module B n'a pas eu à la modifier puisqu'il
est un programme séparé, joint par HTTP. Le rapport documente cet écart et le
présente comme un gain de validation, pas comme un manque.
