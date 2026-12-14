# Othello en R

TP du cours Fondements de l'intelligence artificielle (R. Mandiau), Insa Hauts-de-France, 2026-2027.
Auteur : Habib AIDARA.

Joueur artificiel pour Othello : règles complètes, cinq versions de la recherche (min-max, NegaMax, alpha-bêta, NegaMax alpha-bêta, NegaMax alpha-bêta avec mémoire), évaluation par *time-out*, les quatre stratégies de l'énoncé (positionnel, absolu, mobilité, mixte) et une interface graphique à la souris.

## Fichiers

| Fichier | Contenu |
|---|---|
| `constantes.R` | codage du plateau, conversions entre cases et notation |
| `plateau.R` | position initiale, affichage en console |
| `regles.R` | coups légaux, captures, passe, *perft* |
| `partie.R` | boucle de jeu, joueur humain au clavier |
| `evaluation.R` | matrices de poids et quatre stratégies |
| `memoire.R` | table de transposition |
| `ia.R` | les cinq recherches et le *time-out* |
| `interface.R` | interface graphique |
| `experiences.R` | comparaison des algorithmes, tournoi |
| `figures.R` | graphiques |
| `match.R` | match contre le programme Python de Théo |
| `tests.R` | tests |
| `execution.R` | charge le projet et lance les tests |
| `jouer.R` | lance le jeu |

## Lancer

Le dossier du projet doit être le répertoire de travail (dans RStudio : Session > Set Working Directory > To Source File Location).

- Tests : `Rscript execution.R`
- Jouer contre l'IA : ouvrir `jouer.R` dans RStudio et cliquer sur Source
- Refaire les expériences (environ 35 minutes) : `lancer_experiences()`
- Redessiner les graphiques à partir des CSV : `figures_experiences()` et `figures_match()`

Le match contre Python (`campagne_match()`) demande le serveur web du programme de Théo ([TayK0oo/othello](https://github.com/TayK0oo/othello), branche `main`), lancé sur la même machine : `python3 web/server.py 8765`. Il utilise aussi le paquet R `jsonlite` et la commande `curl`.

## Résultats

- `resultats/*.csv` : *perft*, comparaison des algorithmes, tournoi entre stratégies, choix de la matrice de poids.
- `resultats/match/*.csv` : parties et coups du match contre Python, et leur synthèse par réglage.
- `resultats/figures/` : les graphiques.

La campagne contre Python compte 404 parties sur les 420 prévues : le réglage à 3 s par coup en a 44 sur 60. Les graphiques `noeuds_par_profondeur.png` et `temps_par_profondeur.png` viennent d'une version précédente de `figures.R`, qui ne les dessine plus.
