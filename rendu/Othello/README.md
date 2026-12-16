# Othello, code du TP

TP « Fondements de l'intelligence artificielle », Insa Hauts-de-France, enseignant : R. Mandiau, 2026-2027.
Binôme : Théo Cornu (code Python) et Habib Aidara (code R).

## Code Python de Théo (bibliothèque standard seule)

Dossier `Code_python_theo/` : `config.py` (constantes), `engine.py` (règles, hash, perft), `evals.py` (quatre stratégies), `agent.py` (Alpha-Bêta, table de transposition, time-out), `players.py` et `human.py` (joueurs), `harness.py` (parties et sorties CSV), `cli.py` (ligne de commande), `campaigns.py` (tournoi), `tests.py`, `players_config.json` (profils).

```bash
cd Code_python_theo
python3 tests.py                 # doit finir par « TOUT EST OK »
python3 cli.py human mixed_ai    # partie humain contre IA en terminal
python3 campaigns.py             # campagne de 24 parties
```

## Code R de Habib

Dossier `Code_R_habib/` : `constantes.R`, `plateau.R`, `regles.R`, `partie.R`, `evaluation.R`, `memoire.R`, `ia.R` (cinq versions de la recherche et time-out), `experiences.R` (comparaison des algorithmes, tournoi), `figures.R`, `match.R` (match contre le code Python), `tests.R`, `execution.R`.

```bash
cd Code_R_habib && Rscript execution.R   # charge le projet et lance les tests
```

Dans R, depuis `Code_R_habib/` :

- partie contre l'IA en console : `jouer_contre_ia("mixte", couleur = NOIR)` ;
- toutes les expériences : `lancer_experiences()` ;
- match contre le code Python : lancer d'abord `python3 web/server.py 8765` dans `Code_python_theo/`, puis `campagne_match()` (paquet R `jsonlite` et commande `curl` nécessaires).

## Remarque

L'interface graphique, que le sujet ne demande pas, n'est pas incluse. `Code_python_theo/web/server.py` ne sert ici qu'au match entre les deux programmes.
