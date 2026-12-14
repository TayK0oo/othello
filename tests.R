plateau_depuis <- function(lignes) {
  cases <- unlist(strsplit(paste(lignes, collapse = ""), ""))
  ifelse(cases == "N", NOIR, ifelse(cases == "B", BLANC, VIDE))
}


tester_constantes <- function() {
  stopifnot(indice(1, 1) == 1)
  stopifnot(indice(8, 8) == 64)
  stopifnot(indice(4, 5) == 29)
  stopifnot(ligne_de(29) == 4)
  stopifnot(colonne_de(29) == 5)
  stopifnot(notation_vers_indice("e4") == 29)
  stopifnot(indice_vers_notation(29) == "e4")
  stopifnot(is.na(notation_vers_indice("z9")))
  stopifnot(adversaire(NOIR) == BLANC)
  stopifnot(PROFONDEUR_ENONCE(1) == 2)

  cat("  constantes : ok\n")
}


tester_plateau <- function() {
  p <- plateau_initial()

  stopifnot(compter(p, NOIR)  == 2)
  stopifnot(compter(p, BLANC) == 2)
  stopifnot(compter(p, VIDE)  == 60)

  stopifnot(p[notation_vers_indice("d4")] == BLANC)
  stopifnot(p[notation_vers_indice("e4")] == NOIR)
  stopifnot(p[notation_vers_indice("d5")] == NOIR)
  stopifnot(p[notation_vers_indice("e5")] == BLANC)

  cat("  plateau : ok\n")
}


tester_regles <- function() {
  nb_a1 <- sum(!is.na(sapply(1:8, function(k) voisin(1, k))))
  stopifnot(nb_a1 == 3)

  nb_d4 <- sum(!is.na(sapply(1:8, function(k) voisin(28, k))))
  stopifnot(nb_d4 == 8)

  stopifnot(is.na(voisin(notation_vers_indice("h4"), 5)))
  stopifnot(is.na(voisin(notation_vers_indice("a5"), 4)))

  p <- plateau_initial()
  stopifnot(identical(sort(indice_vers_notation(coups_legaux(p, BLANC))),
                      c("c5", "d6", "e3", "f4")))

  q <- jouer_coup(p, notation_vers_indice("e3"), BLANC)
  stopifnot(compter(q, BLANC) == 4, compter(q, NOIR) == 1)
  stopifnot(compter(p, BLANC) == 2)

  stopifnot(inherits(try(jouer_coup(p, 1, BLANC), silent = TRUE), "try-error"))

  m <- plateau_depuis(c("........",
                        "........",
                        "........",
                        "....NNB.",
                        "...N....",
                        "...B....",
                        "........",
                        "........"))
  r <- jouer_coup(m, notation_vers_indice("d4"), BLANC)
  stopifnot(compter(r, NOIR) == 0, compter(r, BLANC) == 6)

  bord <- plateau_depuis(c("........", "........", "........", ".......N",
                           "B.......", "........", "........", "........"))
  stopifnot(length(coups_legaux(bord, BLANC)) == 0)

  passe <- plateau_depuis(c("BN......", rep("........", 7)))
  stopifnot(identical(coups_a_explorer(passe, NOIR), PASSE))
  stopifnot(indice_vers_notation(coups_a_explorer(passe, BLANC)) == "c1")

  fin <- plateau_depuis(c("NN......", rep("........", 7)))
  stopifnot(length(coups_a_explorer(fin, NOIR)) == 0)

  stopifnot(sapply(1:4, function(d) perft(p, BLANC, d)) == PERFT_REFERENCE[1:4])

  cat("  regles : ok\n")
}


tester_partie <- function() {
  fin <- plateau_depuis(c("NN......", rep("........", 7)))
  stopifnot(partie_finie(fin), gagnant(fin) == NOIR)
  stopifnot(!partie_finie(plateau_initial()))

  set.seed(2)
  r <- jouer_partie(creer_joueur_aleatoire(), creer_joueur_aleatoire(), affichage = FALSE)
  stopifnot(partie_finie(r$plateau))
  stopifnot(r$noirs + r$blancs == sum(r$plateau != VIDE))
  stopifnot(nrow(r$coups) == nb_coups_joues(r$plateau))
  stopifnot(r$coups$joueur[1] == "Blanc")

  o <- ouverture_aleatoire(4)
  stopifnot(length(o$coups) == 4, nb_coups_joues(o$plateau) == 4, o$trait == JOUEUR_INITIAL)

  cat("  partie : ok\n")
}


tester_evaluation <- function() {
  stopifnot(length(POIDS_1) == 64)
  stopifnot(length(POIDS_2) == 64)

  stopifnot(all(POIDS_1[COINS] == max(POIDS_1)))
  stopifnot(all(POIDS_2[COINS] == max(POIDS_2)))

  stopifnot(sum(abs(POIDS_1)) < VICTOIRE, sum(abs(POIDS_2)) < VICTOIRE)
  fin <- plateau_depuis(c("NNN.....", rep("........", 7)))
  stopifnot(valeur_finale(fin, NOIR) == VICTOIRE + 3, valeur_finale(fin, BLANC) == -(VICTOIRE + 3))

  stopifnot(eval_absolu(plateau_initial(), NOIR) == 0)

  set.seed(4)
  for (n in c(5, 15, 25, 35, 45)) {
    q <- ouverture_aleatoire(n)$plateau
    for (s in STRATEGIES) stopifnot(s(q, NOIR) == -s(q, BLANC))
  }

  set.seed(4)
  debut  <- ouverture_aleatoire(10)$plateau
  milieu <- ouverture_aleatoire(30)$plateau
  final  <- ouverture_aleatoire(52)$plateau
  stopifnot(nb_coups_joues(debut) < DEBUT_PARTIE, nb_coups_joues(milieu) >= DEBUT_PARTIE)
  stopifnot(sum(milieu == VIDE) > FIN_PARTIE, sum(final == VIDE) <= FIN_PARTIE)
  stopifnot(eval_mixte(debut, NOIR)  == eval_positionnel(debut, NOIR))
  stopifnot(eval_mixte(milieu, NOIR) == eval_mobilite(milieu, NOIR))
  stopifnot(eval_mixte(final, NOIR)  == eval_absolu(final, NOIR))

  cat("  evaluation : ok\n")
}


tester_memoire <- function() {
  m <- creer_memoire()
  p <- plateau_initial()
  stopifnot(is.null(lire_memoire(m, cle_position(p, BLANC))))
  ecrire_memoire(m, cle_position(p, BLANC), 7, 3, EXACTE, 21)
  stopifnot(lire_memoire(m, cle_position(p, BLANC))$valeur == 7)

  stopifnot(is.null(lire_memoire(m, cle_position(p, NOIR))))
  stopifnot(taille_memoire(m) == 1)

  e <- list(valeur = 7, profondeur = 3, borne = EXACTE, coup = 21)
  stopifnot(is.null(consulter_memoire(e, 4, -Inf, Inf)$valeur))
  stopifnot(consulter_memoire(e, 3, -Inf, Inf)$valeur == 7)

  mino <- list(valeur = 5, profondeur = 3, borne = MINORANT, coup = 21)
  stopifnot(is.null(consulter_memoire(mino, 3, 0, 10)$valeur))
  stopifnot(consulter_memoire(mino, 3, 0, 10)$alpha == 5)
  stopifnot(consulter_memoire(mino, 3, 0, 4)$valeur == 5)

  stopifnot(type_borne(3, 3, 8) == MAJORANT)
  stopifnot(type_borne(8, 3, 8) == MINORANT)
  stopifnot(type_borne(5, 3, 8) == EXACTE)

  cat("  memoire : ok\n")
}


tester_ia <- function() {
  mes <- mesurer_algorithmes(positions_test(3, 10, graine = 7), 1:3)
  stopifnot(all(mes$accord))
  for (n in 1:3) {
    for (d in 1:3) {
      e <- mes[mes$position == n & mes$profondeur == d, ]
      stopifnot(e$noeuds[e$version == "negamax"] == e$noeuds[e$version == "min-max"])
      stopifnot(e$noeuds[e$version == "alpha-beta"] <= e$noeuds[e$version == "min-max"])
    }
  }

  for (pos in positions_test(3, 10, graine = 7)) {
    m <- creer_memoire()
    recherche_racine(pos$plateau, pos$trait, 4, "negamax_ab", nouveau_contexte(eval_positionnel, Inf, m))
    for (coup in coups_a_explorer(pos$plateau, pos$trait)) {
      enfant <- appliquer(pos$plateau, coup, pos$trait)
      trait <- adversaire(pos$trait)
      if (length(coups_a_explorer(enfant, trait)) == 0) next
      sans <- recherche_racine(enfant, trait, 3, "alphabeta", nouveau_contexte(eval_positionnel))
      avec <- recherche_racine(enfant, trait, 3, "negamax_ab", nouveau_contexte(eval_positionnel, Inf, m))
      stopifnot(sans$valeur == avec$valeur, identical(sort(sans$meilleurs), sort(avec$meilleurs)))
    }
  }

  r <- recherche_racine(plateau_initial(), BLANC, 1, "negamax_ab", nouveau_contexte(eval_positionnel))
  stopifnot(length(r$meilleurs) == 4)

  set.seed(8)
  o <- ouverture_aleatoire(12)
  legaux <- coups_legaux(o$plateau, o$trait)
  ia <- creer_joueur_ia("mobilite", profondeur = 60, budget = 0.2)
  debut <- chrono()
  c1 <- ia(o$plateau, o$trait)
  stopifnot(c1$coup %in% legaux, chrono() - debut < 0.3, c1$interrompu)

  c2 <- creer_joueur_ia("positionnel", budget = 1e-6)(o$plateau, o$trait)
  stopifnot(c2$coup %in% legaux)

  a <- creer_joueur_ia("positionnel", profondeur = 3, budget = Inf)
  b <- creer_joueur_ia("positionnel", profondeur = 3, budget = Inf)
  a(o$plateau, o$trait)
  stopifnot(taille_memoire(environment(a)$table_memoire) > 0)
  stopifnot(taille_memoire(environment(b)$table_memoire) == 0)

  stopifnot(creer_joueur_aleatoire()(o$plateau, o$trait)$coup %in% legaux)

  cat("  ia : ok\n")
}


tester_interface <- function() {
  stopifnot(case_depuis_coordonnees(0.5, 7.5) == notation_vers_indice("a1"))
  stopifnot(case_depuis_coordonnees(7.5, 0.5) == notation_vers_indice("h8"))
  stopifnot(case_depuis_coordonnees(4.5, 3.5) == notation_vers_indice("e5"))
  stopifnot(is.na(case_depuis_coordonnees(8.5, 2)), is.na(case_depuis_coordonnees(3, -0.5)))

  stopifnot(bouton_touche(BOUTONS_COULEUR, 2, 4) == NOIR)
  stopifnot(bouton_touche(BOUTONS_COULEUR, 5, 4) == BLANC)
  stopifnot(is.null(bouton_touche(BOUTONS_COULEUR, 4, 4)))
  stopifnot(bouton_touche(BOUTONS_STRATEGIE, 4, 4.8) == "mixte")
  stopifnot(bouton_touche(BOUTONS_STRATEGIE, 4, 1.4) == "absolu")

  ecran <- creer_ecran()
  noter_coup(ecran, 20, BLANC)
  stopifnot(annonce(ecran, NOIR) == "", annonce(ecran, BLANC) != "")

  f <- tempfile(fileext = ".png")
  png(f)
  dessiner_ecran("Othello", "Tu joues avec :", BOUTONS_COULEUR)
  dessiner_plateau(plateau_initial(), coups_legaux(plateau_initial(), BLANC), dernier = 29,
                   panneau = list(lignes = c("Egalite", "Toi 32 - IA 32"), boutons = BOUTONS_FIN))
  set.seed(5)
  ecran <- creer_ecran()

  ia <- creer_joueur_aleatoire()
  ia <- a_l_ecran(ia, ecran, pause = 0)
  stopifnot(ia(plateau_initial(), BLANC)$coup %in% coups_legaux(plateau_initial(), BLANC))

  ecran <- creer_ecran()
  r <- jouer_partie(a_l_ecran(creer_joueur_aleatoire(), ecran, pause = 0),
                    a_l_ecran(creer_joueur_aleatoire(), ecran, pause = 0), affichage = FALSE)
  dev.off()
  unlink(f)
  stopifnot(indice_vers_notation(ecran$dernier) == r$coups$coup[nrow(r$coups)])

  cat("  interface : ok\n")
}


tester_match <- function() {
  etat <- list(board = c(rep(0, 27), 2, 1, rep(0, 6), 1, 2, rep(0, 27)),
               player = 2, legal = c(20, 29, 34, 43), terminal = FALSE)
  t <- traduire_etat(etat)
  stopifnot(identical(t$plateau, plateau_initial()))
  stopifnot(t$trait == BLANC)
  stopifnot(identical(sort(t$coups), sort(coups_legaux(plateau_initial(), BLANC))))
  verifier_accord(t)

  stopifnot(coup_serveur(notation_vers_indice("e3")) == 20)
  stopifnot(coup_serveur(PASSE) == PASSE_SERVEUR)
  etat$legal <- -1
  stopifnot(traduire_etat(etat)$coups == PASSE)

  stopifnot(isTRUE(all.equal(unlist(photo(plateau_initial(), BLANC)),
                             c(pions_r = 2, pions_python = 2, mobilite_r = 4, mobilite_python = 4,
                               coins_r = 0, coins_python = 0))))

  ouvertures <- ouvertures_distinctes(8, k = 4)
  cles <- sapply(ouvertures, function(coups) {
    plateau <- plateau_initial()
    trait <- JOUEUR_INITIAL
    for (coup in coups) {
      stopifnot(coup %in% coups_legaux(plateau, trait))
      plateau <- jouer_coup(plateau, coup, trait)
      trait <- adversaire(trait)
    }
    cle_position(plateau, trait)
  })
  stopifnot(length(ouvertures) == 8, !anyDuplicated(cles))

  cat("  match : ok\n")
}


tester_figures <- function() {
  ic <- intervalle_wilson(c(10, 0, 20), 20)
  stopifnot(abs(ic[1, "bas"] + ic[1, "haut"] - 1) < 1e-12)
  stopifnot(ic[2, "bas"] >= 0, ic[3, "haut"] <= 1, ic[3, "bas"] < 1)
  stopifnot(nombre(1234.5, 1) == "1 234,5")

  parties <- data.frame(experience = "temps", valeur = 1, ouverture = 1:3,
                        couleur_r = "Blanc", resultat = c("victoire R", "egalite", "victoire Python"),
                        pions_r = 40, pions_python = 24, positions_verifiees = 60, duree = 1)
  coups <- expand.grid(numero = 5:10, ouverture = 1:3)
  coups <- cbind(experience = "temps", valeur = 1, coups, couleur_r = "Blanc",
                 camp = c("R", "Python"), coup = "a1", temps = 0.5, noeuds = 100,
                 profondeur = c(4, 6, 0, 5, 3, 7), interrompu = c(FALSE, TRUE),
                 pions_r = 5, pions_python = 4, mobilite_r = 6, mobilite_python = 3,
                 coins_r = 0, coins_python = 0)
  s <- synthese_match(parties, coups)
  stopifnot(s$score_r == 0.5, s$nulles == 1, s$noeuds_par_s_r == 200)
  stopifnot(s$profondeur_r == 3.5, s$profondeur_python == 5)

  dossier <- file.path(tempdir(), "figures_test")
  dir.create(dossier, showWarnings = FALSE)
  tracer_score(s, "temps", file.path(dossier, "score.png"))
  tracer_profondeur_atteinte(coups, file.path(dossier, "profondeur.png"))
  tracer_deroulement(coups, 1, file.path(dossier, "deroulement.png"))
  stopifnot(length(list.files(dossier, pattern = "png$")) == 3)
  unlink(dossier, recursive = TRUE)

  cat("  figures : ok\n")
}


PERFT_REFERENCE <- c(4, 12, 56, 244, 1396, 8200)

verifier_perft <- function(jusqua = 6) {
  lignes <- lapply(seq_len(jusqua), function(d) {
    debut <- chrono()
    n <- perft(plateau_initial(), JOUEUR_INITIAL, d)
    data.frame(profondeur = d, positions = n, reference = PERFT_REFERENCE[d],
               temps = chrono() - debut)
  })
  tableau <- do.call(rbind, lignes)
  stopifnot(all(tableau$positions == tableau$reference))
  tableau
}


tester_tout <- function() {
  cat("--- Tests ---\n")

  tester_constantes()
  tester_plateau()
  tester_regles()
  tester_partie()
  tester_evaluation()
  tester_memoire()
  tester_ia()
  tester_interface()
  tester_match()
  tester_figures()

  cat("--- Tous les tests passent ---\n")
  invisible(TRUE)
}
