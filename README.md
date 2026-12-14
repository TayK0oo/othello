# Othello — IA en binôme

TP « Fondements de l'intelligence artificielle » (INSA Hauts-de-France,
enseignant : R. Mandiau), semestre 6, 2026-2027. Réalisé par
**Théo Cornu** (dev A) et **Habib Aidara** (dev B). Les blancs commencent.

Deux programmes indépendants qui implémentent les mêmes règles et se
valident l'un l'autre par un match.

| Module | Où | Contenu |
|---|---|---|
| A | racine, `web/` | moteur bitboards, 4 évaluations, Alpha-Bêta + table de transposition + time-out, harnais, campagnes, CLI, interface web, tests |
| B | `module_b/` | programme R autonome : Min-Max, NegaMax, Alpha-Bêta, NegaMax Alpha-Bêta, version avec mémoire, tournoi, match contre A |

## Lancer

```bash
# Module A (Python 3.11+, bibliothèque standard uniquement)
python tests.py            # doit finir par « TOUT EST OK »
python cli.py human mixed_ai
python campaigns.py        # campagne reproductible, 24 parties
python web/server.py 8000  # interface web : http://localhost:8000

# Module B (R)
cd module_b && Rscript execution.R   # 11 blocs de tests
```

Match A contre B : lancer le serveur à la racine
(`python3 web/server.py 8765`), puis `campagne_match()` dans R
(voir `module_b/README.md`).

## Fichiers

Module A : `config.py` (constantes), `engine.py` (règles, hash, perft),
`evals.py` (positionnelle, absolue, mobilité, mixte), `agent.py`
(Alpha-Bêta), `players.py` / `human.py` (joueurs), `harness.py` (parties,
exports CSV), `cli.py`, `campaigns.py`, `tests.py`, `web/` (serveur +
interface), `players_config.json`, `CONTRACT.md` (interface entre modules),
`Othello_Colab.ipynb`, `figures/` (captures du rapport).

Module B : voir `module_b/README.md` ; résultats bruts dans
`module_b/resultats/` (CSV du perft, de la comparaison des algorithmes, du
tournoi et du match).

## Résultats

- Perft identique des deux côtés : 4, 12, 56, 244, 1 396, 8 200
  (profondeurs 1 à 6).
- Cinq recherches équivalentes sur 200 mesures ; l'élagage divise les nœuds
  par 11,5 à profondeur 4 ; la table retire 2 % de nœuds.
- Tournoi B (120 parties) : mobilité 53/60, mixte 37, positionnelle 28,
  absolue 2. Campagne A (24 parties) : positionnelle 10-0-2, absolue 0-12-0.
  L'écart vient du protocole ; il est discuté au rapport (§4.5).
- Match A contre B : 404 parties, 322 victoires R (80,3 %), 24 657 positions
  comparées, aucun désaccord sur les coups légaux.

## Rapport

`RAPPORT.md` (source), `RAPPORT.docx`, `RAPPORT.pdf` (53 pages).
Reconstruction : `python3 build_report.py` (pandoc + LibreOffice).
