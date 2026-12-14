# Parties automatiques, tournoi entre strategies et mesures.
# Les versions de la recherche comparees, sur les memes criteres
VERSIONS <- list(
  "min-max"            = list(algo = "minmax",     memoire = FALSE),
  "negamax"            = list(algo = "negamax",    memoire = FALSE),
  "alpha-beta"         = list(algo = "alphabeta",  memoire = FALSE),
  "negamax alpha-beta" = list(algo = "negamax_ab", memoire = FALSE),
  "avec memoire"       = list(algo = "negamax_ab", memoire = TRUE)
)


# Positions de test : n debuts de partie de k coups tires au sort
positions_test <- function(n = 10, k = 10, graine = 1) {
  set.seed(graine)
  lapply(seq_len(n), function(x) ouverture_aleatoire(k))
}


# Compare les versions de la recherche sur les memes positions et aux memes
# profondeurs, sans limite de temps. 
mesurer_algorithmes <- function(positions, profondeurs = 1:4, strategie = "positionnel",
                                versions = VERSIONS) {
  lignes <- list()
  for (n in seq_along(positions)) {
    pos <- positions[[n]]
    for (p in profondeurs) {
      reference <- NULL
      for (nom in names(versions)) {
        v <- versions[[nom]]
        ctx <- nouveau_contexte(STRATEGIES[[strategie]], Inf,
                                if (v$memoire) creer_memoire() else NULL)
        debut <- chrono()
        r <- recherche_racine(pos$plateau, pos$trait, p, v$algo, ctx)
        duree <- chrono() - debut

        resume <- paste(r$valeur, paste(sort(r$meilleurs), collapse = " "))
        if (is.null(reference)) reference <- resume

        lignes[[length(lignes) + 1]] <- data.frame(
          position = n, profondeur = p, profondeur_enonce = p / 2, version = nom,
          noeuds = ctx$noeuds, evaluations = ctx$evaluations, temps = duree,
          valeur = r$valeur, accord = resume == reference)
      }
    }
  }
  do.call(rbind, lignes)
}


# Moyennes par version et par profondeur, pour le rapport
resumer_algorithmes <- function(mesures) {
  aggregate(cbind(noeuds, evaluations, temps) ~ version + profondeur, data = mesures, FUN = mean)
}


# Moyenne d'une mesure sur les coups reellement cherches par un camp
moyenne_camp <- function(coups, camp, mesure) {
  m <- coups[coups$joueur == camp & !is.na(coups$profondeur) & coups$profondeur > 0, mesure]
  if (length(m) == 0) NA else mean(m)
}


# Fait jouer chaque strategie contre chaque autre. Chaque paire joue
# nb_parties.
# Une ouverture tiree au sort sert deux fois, une fois avec chaque couleur
tournoi <- function(strategies = names(STRATEGIES), nb_parties = 20, profondeur = 4,
                    budget = Inf, algo = "negamax_ab", coups_ouverture = 4,
                    graine = 1, bavard = TRUE) {
  if (is.character(strategies)) strategies <- STRATEGIES[strategies]
  noms <- names(strategies)
  set.seed(graine)
  lignes <- list()

  for (a in 1:(length(noms) - 1)) {
    for (b in (a + 1):length(noms)) {
      for (n in seq_len(nb_parties)) {
        if (n %% 2 == 1) ouverture <- ouverture_aleatoire(coups_ouverture)
        blanc <- if (n %% 2 == 1) noms[a] else noms[b]
        noir  <- if (n %% 2 == 1) noms[b] else noms[a]

        # Joueurs neufs a chaque partie : aucune memoire ne passe d'une partie a l'autre
        r <- jouer_partie(creer_joueur_ia(strategies[[blanc]], profondeur, budget, algo),
                          creer_joueur_ia(strategies[[noir]], profondeur, budget, algo),
                          affichage = FALSE, plateau = ouverture$plateau, trait = ouverture$trait)

        vainqueur <- if (r$gagnant == BLANC) blanc else if (r$gagnant == NOIR) noir else "egalite"
        lignes[[length(lignes) + 1]] <- data.frame(
          blanc = blanc, noir = noir, gagnant = vainqueur,
          pions_blanc = r$blancs, pions_noir = r$noirs, nb_coups = nrow(r$coups),
          noeuds_blanc     = moyenne_camp(r$coups, "Blanc", "noeuds"),
          noeuds_noir      = moyenne_camp(r$coups, "Noir", "noeuds"),
          temps_blanc      = moyenne_camp(r$coups, "Blanc", "temps"),
          temps_noir       = moyenne_camp(r$coups, "Noir", "temps"),
          profondeur_blanc = moyenne_camp(r$coups, "Blanc", "profondeur"),
          profondeur_noir  = moyenne_camp(r$coups, "Noir", "profondeur"))

        if (bavard) cat(sprintf("%-12s (B) %2d - %2d %-12s (N) : %s\n",
                                blanc, r$blancs, r$noirs, noir, vainqueur))
      }
    }
  }
  do.call(rbind, lignes)
}


# Taux de victoire de chaque strategie (ligne) contre chaque autre (colonne).
taux_victoire <- function(resultats) {
  noms <- unique(c(resultats$blanc, resultats$noir))
  m <- matrix(NA, length(noms), length(noms), dimnames = list(noms, noms))
  for (a in noms) {
    for (b in noms) {
      if (a == b) next
      parties <- resultats[(resultats$blanc == a & resultats$noir == b) |
                           (resultats$blanc == b & resultats$noir == a), ]
      if (nrow(parties) == 0) next
      m[a, b] <- mean(ifelse(parties$gagnant == a, 1, ifelse(parties$gagnant == "egalite", 0.5, 0)))
    }
  }
  m
}


# Une partie de que je joue contre une IA
jouer_contre_ia <- function(strategie = "mixte", couleur = NOIR, budget = 2, souris = FALSE) {
  ia <- creer_joueur_ia(strategie, budget = budget)
  if (souris) {
    ecran <- creer_ecran()
    humain <- creer_joueur_souris(ecran)
    ia <- a_l_ecran(ia, ecran)
  } else {
    humain <- creer_joueur_humain()
  }
  r <- if (couleur == BLANC) jouer_partie(humain, ia, affichage = !souris) else jouer_partie(ia, humain, affichage = !souris)

  if (souris) {
    r$dernier <- ecran$dernier
    dessiner_plateau(r$plateau, titre = paste("Fin de partie :", texte_resultat(r$plateau)), dernier = r$dernier)
  }

  r$bilan <- data.frame(
    strategie = if (is.character(strategie)) strategie else "personnalisee",
    budget = budget, couleur_humain = nom_joueur(couleur),
    resultat = if (r$gagnant == couleur) "victoire humain" else if (r$gagnant == VIDE) "egalite" else "victoire IA",
    pions_humain = compter(r$plateau, couleur), pions_ia = compter(r$plateau, adversaire(couleur)))
  r
}


# Lance toutes les experience
lancer_experiences <- function(dossier = "resultats", nb_positions = 10, profondeurs = 1:4,
                               nb_parties = 20, profondeur_tournoi = 4, graine = 1) {
  dir.create(dossier, showWarnings = FALSE, recursive = TRUE)
  ecrire <- function(tableau, nom) write.csv(tableau, file.path(dossier, nom), row.names = FALSE)

  cat("1. Perft, validation des regles\n")
  table_perft <- verifier_perft(6)
  ecrire(table_perft, "perft.csv")

  cat("2. Comparaison des algorithmes\n")
  mesures <- mesurer_algorithmes(positions_test(nb_positions, 10, graine), profondeurs)
  ecrire(mesures, "algorithmes.csv")
  ecrire(resumer_algorithmes(mesures), "algorithmes_moyennes.csv")

  cat("3. Tournoi des quatre strategies\n")
  resultats <- tournoi(names(STRATEGIES), nb_parties, profondeur_tournoi, graine = graine)
  ecrire(resultats, "tournoi.csv")
  write.csv(taux_victoire(resultats), file.path(dossier, "taux_victoire.csv"))

  cat("4. Les deux matrices de poids de la figure 66\n")
  poids <- tournoi(list(poids_1 = function(p, j) eval_positionnel(p, j, POIDS_1),
                        poids_2 = function(p, j) eval_positionnel(p, j, POIDS_2)),
                   nb_parties, profondeur_tournoi, graine = graine)
  ecrire(poids, "matrices_de_poids.csv")

  cat("5. Figures\n")
  figures_experiences(dossier)

  invisible(list(perft = table_perft, algorithmes = mesures, tournoi = resultats, poids = poids))
}
