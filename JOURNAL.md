# JOURNAL

## Entrées initiales

- Setup initial : moteur + evals + search + agent + harness + cli + tests.
- perft cibles : 4, 12, 56, 244, 1 396, 8 200.
- Première campagne round-robin (24 parties) : protocole non reproductible
  (budget serré), chiffres périmés — remplacée par la campagne du 2 décembre.

## 2 décembre 2026

- **Hash incrémental.** `apply_move` met à jour `State.hash` par XOR (case
  jouée, pions retournés, clé du joueur au trait) au lieu de recalculer depuis
  zéro. Un test dédié vérifie l'égalité avec `_hash` après chaque coup.
- **Schéma CSV aligné sur le contrat.** `harness.py` écrit exactement les
  en-têtes du §8 : `moves.csv` (13 colonnes) et `matches.csv` (16 colonnes,
  dont `seed` et `timeout_violations`). L'en-tête n'est écrit que si le fichier
  est vide, pour ne pas casser l'ajout entre deux parties.
- **Commande de rejeu.** `python cli.py replay runs/games/<game_id>.txt`
  relit la trace, vérifie la légalité de chaque coup et réaffiche le score après
  chaque ply. Le fichier de rejeu porte désormais `seed` dans son en-tête.
- **Seeds.** `--seed N` dans le CLI, `seed` dans `play_game`, `seed` dans
  `matches.csv` et dans l'en-tête `.txt` : une partie peut être rejouée à
  l'identique.
- **Tests dédiés.** La suite passe de 3 à 9 tests : passe, fin de partie,
  retournements multi-directions, coups illégaux, notation aller-retour,
  hash incrémental sur 50 parties aléatoires. `python tests.py` affiche
  `TOUT EST OK`.
- **Protocole de campagne corrigé.** L'ancien budget de 0,1 s rendait la
  profondeur atteinte dépendante de la machine, donc les tableaux n'étaient pas
  reproductibles. Nouveau protocole : profondeur 3, budget 10 000 ms jamais
  atteint, graine 0, deux parties par confrontation, couleurs alternées. Deux
  exécutions donnent exactement les mêmes tableaux. Le time-out est testé
  séparément (module B).
- **Nouveaux résultats (24 parties).** Positionnelle 10-0-2, absolue 0-12-0,
  mobilité 6-4-2, mixte 6-6-0. La positionnelle domine ; l'absolue perd tous
  ses matchs.
- **Clarifications du contrat.** `CONTRACT.md` reste en version 1.1 : tests
  dans `tests.py`, signature réelle `make_evaluator(name, engine)`,
  algorithmes `minimax` / `negamax` / `negamax_ab` documentés mais non
  implémentés. Aucune interface modifiée.

## 14 décembre 2026

- **Captures d'écran produites.** Les figures 1 à 9 du rapport sont désormais
  de vraies captures, enregistrées dans `figures/` : interface web (plateau
  initial, panneau d'analyse, partie terminée), sortie de `tests.py`, campagne
  round-robin, partie humain contre IA en ligne de commande, notebook,
  arborescence, historique Git. Les figures 10 à 12 restent au module B.
- **Profils par défaut inversés.** `players_config.json` donne maintenant
  l'humain aux noirs et l'IA mixte aux blancs : les blancs commençant, le
  bouton « Coup IA » fonctionne au premier clic. Même choix dans les sélecteurs
  de l'interface.
- **Historique en notation.** L'interface affichait les index de cases
  (`IA: 62`) ; elle affiche désormais la notation algébrique (`IA: g8`), comme
  le panneau d'analyse et les fichiers de rejeu.
- **Campagne rejouée depuis `runs/` vide.** 24 parties, 2 min 50 s, mêmes
  tableaux qu'avant : la reproductibilité tient sur une exécution complète.
- **Module B livré (branche `habib-othello-r`).** Habib a poussé un programme R
  autonome de 2 145 lignes : règles, deux matrices de poids, quatre stratégies,
  cinq recherches (Min-Max, NegaMax, Alpha-Bêta, NegaMax Alpha-Bêta, version
  avec table de transposition), time-out, interface souris, tournoi et match
  contre le module A. Intégré dans `module_b/` avec ses résultats.
- **Chiffres du module B retenus pour le rapport.** 200 mesures sur 10
  positions : les cinq versions donnent la même valeur et les mêmes meilleurs
  coups (200/200). Élagage : 11,5 fois moins de nœuds à profondeur 4
  (8 018 → 697). Table : −2 % de nœuds seulement, sur des ouvertures
  distinctes. Tournoi de 120 parties, profondeur 4 : mobilité 53/60, mixte
  37/60, positionnelle 28/60, absolue 2/60. Match contre Python : 404 parties,
  322 victoires, 5 nulles, 77 défaites (80,3 %), 24 657 positions vérifiées
  sans désaccord de règles.
- **Classements divergents assumés.** La campagne du module A (24 parties,
  profondeur 3) donne la positionnelle première ; le tournoi du module B
  (120 parties, profondeur 4) donne la mobilité première. Le rapport expose
  l'écart et ses causes (taille d'échantillon, profondeur, poids de coin de 20
  points dans la mobilité du module B).
- **Figures 10 à 12 produites par le module B.** Nœuds par profondeur pour les
  cinq versions, matrice des taux de victoire du tournoi, score du match selon
  le temps par coup. Copiées dans `figures/` depuis `module_b/resultats/figures/`.
- **Finalisation (14 décembre 2026).** Audit du sujet contre le code et le
  rapport : les 9 étapes de la synthèse du sujet sont couvertes (règles,
  Min-Max, évaluation, profondeur et time-out, mémorisation et réutilisation,
  Alpha-Bêta et NegaMax comparés, quatre stratégies, parties IA contre IA et
  humain contre IA, rapport). Couverture remplie : INSA Hauts-de-France,
  enseignant R. Mandiau (source : README du module B). `CONTRACT.md` reçoit un
  addendum §13 (module B livré en R séparé, interface Python inchangée) ;
  `GUIDE.md` est mis à jour sur l'état des algorithmes ; la checklist du module B
  est supprimée (livrée). Tests du module A relancés : TOUT EST OK, pyflakes
  propre. R n'est pas installé sur cette machine : les résultats du module B
  reposent sur les CSV et figures livrés par Habib (produits par exécution chez
  lui), et sur le match croisé qui a vérifié les deux moteurs l'un contre
  l'autre.
