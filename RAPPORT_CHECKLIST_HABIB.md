# Checklist — Habib Aidara (module B)

Ce document liste, dans l'ordre, ce que tu dois livrer pour compléter le
projet et le rapport. Toutes les commandes se lancent depuis la racine du
dépôt. Le module A est terminé et testé ; ne modifie que `agent.py`, les
fichiers de mesure que tu crées, et les sections du rapport qui te sont
réservées (4.3, 4.4, annexe B, figures 10 à 12).

## 1. Implémenter Min-Max pur

- Dans `agent.py`, ajoute `"minimax"` aux algorithmes acceptés dans
  `Agent.__init__` (le contrôle actuel lève `NotImplementedError` pour tout
  `algo != "alphabeta"`).
- Implémente la récursion Min-Max (sans élagage, sans table de
  transposition). Réutilise l'API publique du moteur : `legal_moves`,
  `apply_move`, `is_terminal`, `score`, et l'évaluateur passé au constructeur.
- Critère : `algo="minimax"` doit produire le même coup et la même valeur
  qu'`alphabeta` à profondeur égale.

## 2. Implémenter NegaMax

- Ajoute `"negamax"` (et `"negamax_ab"` si tu veux la variante avec élagage).
- Attention à la convention de signe : l'évaluation du module A est exprimée
  du point de vue d'un joueur fixe (`eval(state, player)`). NegaMax travaille
  du point de vue du joueur au trait ; il faut donc l'adaptateur
  `signe(state.player) * evaluator(state, state.player)` aux feuilles, et
  nier `alpha`/`beta` à chaque appel récursif.
- Critère : `algo="negamax"` produit le même coup et la même valeur que
  `minimax` et `alphabeta`.

## 3. Tests d'équivalence (à ajouter dans `tests.py` ou un script dédié)

- Sur au moins 100 positions (générées par des parties aléatoires à graine
  fixe), vérifier : `minimax == alphabeta == negamax`, en valeur **et** en
  coup, à profondeur égale (par exemple 4 demi-coups).
- Commande : `python tests.py` (ou ton script) → aucune divergence.

## 4. Test de la table de transposition

- Jouer le même coup avec `use_tt=True` puis `use_tt=False`.
- Critère : même `eval_score` et même coup ; seuls `nodes`, `evals` et
  `time_ms` diffèrent (et `tt_hits` est nul sans table).

## 5. Test du time-out

- Lancer l'agent sur des budgets très courts (par exemple 1 ms, 5 ms).
- Critère : `move_result.time_ms <= 1.10 * budget` et un coup **légal** est
  toujours renvoyé. Le harnais compte les violations dans
  `timeout_violations`.

## 6. Test d'indépendance des deux agents

- Faire jouer un agent, puis vérifier que la table de transposition de
  l'autre agent est restée vide.
- Critère : `len(agent_b.transposition_table) == 0` après un coup de `agent_a`.

## 7. Test de `new_game`

- Critère : `new_game` vide la table, et une même graine redonne des
  résultats identiques.

## 8. Remplir le rapport

- **Tableau 9** (section 4.3) : tests de conformité des algorithmes.
- **Tableau 10** (section 4.4) : comparaison Min-Max / Alpha-Bêta / NegaMax
  (nœuds moyens, temps moyen, valeur identique, coup identique).
- **Annexe B** : coller les extraits de code de Min-Max pur, Alpha-Bêta et
  NegaMax, avec signatures et commentaires de complexité.
- **Figures 10 à 12** : captures des comparaisons (nœuds/temps), à insérer
  dans le rapport et en Annexe D.

## 9. Relecture croisée

- Relire les sections écrites par Théo (module A) : sections 2.1 à 2.3,
  2.7, 3.2, 3.4, 4.1, 4.2, 4.5 à 4.7, annexes A et C.
- Signaler toute incohérence ; Théo relit tes sections 2.4, 2.5, 2.6, 3.3,
  4.3, 4.4.

## Commandes utiles

```bash
python tests.py                 # tests du module A (doit rester « TOUT EST OK »)
python cli.py mixed_ai mixed_ai 1 --seed 0
python campaigns.py             # round-robin reproductible des 4 stratégies
python cli.py replay runs/games/<id>.txt
python web/server.py 8000
```
