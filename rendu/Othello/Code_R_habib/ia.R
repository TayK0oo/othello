#Habib AIDARA
# Algorithmes de decision de l'ia
# Quatre versions de la recherche minmax, alphabeta, negamax, negamax_ab
# Les profondeurs sont comptees en demi-coups


# Signal emis quand le temps est epuise
temps_ecoule <- structure(class = c("temps_ecoule", "condition"),
                          list(message = "budget de temps epuise", call = NULL))

nouveau_contexte <- function(evaluer, echeance = Inf, memoire = NULL) {
  ctx <- new.env()
  ctx$evaluer        <- evaluer
  ctx$echeance       <- echeance
  ctx$memoire        <- memoire
  ctx$noeuds         <- 0
  ctx$evaluations    <- 0
  ctx$succes_memoire <- 0
  ctx
}


# Compte un noeud genere et arrete tout si le temps est depasse
compter_noeud <- function(ctx) {
  ctx$noeuds <- ctx$noeuds + 1
  if (chrono() > ctx$echeance) stop(temps_ecoule)
}


# Valeur d'une feuille de l'arbre, du point de vue de joueur
evaluer_feuille <- function(plateau, joueur, ctx) {
  if (!any(plateau == VIDE)) return(valeur_finale(plateau, joueur))
  ctx$evaluations <- ctx$evaluations + 1
  ctx$evaluer(plateau, joueur)
}


# Les coups sont tries du plus prometteur au moins prometteur d'apres les poids des
# cases, avec en tete le coup conseille par la memoire s'il y en a un.
ordonner <- function(coups, prefere = NULL) {
  if (length(coups) <= 1) return(coups)
  coups <- coups[order(-POIDS[coups])]
  if (!is.null(prefere) && prefere %in% coups) coups <- c(prefere, coups[coups != prefere])
  coups
}


# Min-max. Valeur de la position du point de vue de racine : racine maximise,
# son adversaire minimise.
minmax <- function(plateau, trait, profondeur, racine, ctx) {
  if (profondeur == 0) return(evaluer_feuille(plateau, racine, ctx))

  coups <- coups_a_explorer(plateau, trait)
  if (length(coups) == 0) return(valeur_finale(plateau, racine))

  if (trait == racine) {
    meilleur <- -Inf
    for (coup in coups) {
      compter_noeud(ctx)
      v <- minmax(appliquer(plateau, coup, trait), adversaire(trait), profondeur - 1, racine, ctx)
      meilleur <- max(meilleur, v)
    }
  } else {
    meilleur <- Inf
    for (coup in coups) {
      compter_noeud(ctx)
      v <- minmax(appliquer(plateau, coup, trait), adversaire(trait), profondeur - 1, racine, ctx)
      meilleur <- min(meilleur, v)
    }
  }
  meilleur
}


# Alpha-beta : meme valeur que min-max, mais une branche est abandonnee des
# qu'on sait qu'elle ne changera pas le resultat.
alphabeta <- function(plateau, trait, profondeur, alpha, beta, racine, ctx) {
  if (profondeur == 0) return(evaluer_feuille(plateau, racine, ctx))

  coups <- coups_a_explorer(plateau, trait)
  if (length(coups) == 0) return(valeur_finale(plateau, racine))

  if (trait == racine) {
    meilleur <- -Inf
    for (coup in ordonner(coups)) {
      compter_noeud(ctx)
      v <- alphabeta(appliquer(plateau, coup, trait), adversaire(trait), profondeur - 1,
                     alpha, beta, racine, ctx)
      meilleur <- max(meilleur, v)
      alpha <- max(alpha, meilleur)
      if (alpha >= beta) break   # coupure beta
    }
  } else {
    meilleur <- Inf
    for (coup in ordonner(coups)) {
      compter_noeud(ctx)
      v <- alphabeta(appliquer(plateau, coup, trait), adversaire(trait), profondeur - 1,
                     alpha, beta, racine, ctx)
      meilleur <- min(meilleur, v)
      beta <- min(beta, meilleur)
      if (alpha >= beta) break   # coupure alpha
    }
  }
  meilleur
}


# Negamax : min-max en une seule branche, grace a max(a, b) = -min(-a, -b).
negamax <- function(plateau, trait, profondeur, ctx) {
  if (profondeur == 0) return(evaluer_feuille(plateau, trait, ctx))

  coups <- coups_a_explorer(plateau, trait)
  if (length(coups) == 0) return(valeur_finale(plateau, trait))

  meilleur <- -Inf
  for (coup in coups) {
    compter_noeud(ctx)
    v <- -negamax(appliquer(plateau, coup, trait), adversaire(trait), profondeur - 1, ctx)
    meilleur <- max(meilleur, v)
  }
  meilleur
}


# Negamax avec elagage alpha-beta et table de transposition
negamax_ab <- function(plateau, trait, profondeur, alpha, beta, ctx) {
  if (profondeur == 0) return(evaluer_feuille(plateau, trait, ctx))

  coups <- coups_a_explorer(plateau, trait)
  if (length(coups) == 0) return(valeur_finale(plateau, trait))

  alpha_initial <- alpha
  prefere <- NULL
  if (!is.null(ctx$memoire)) {
    cle <- cle_position(plateau, trait)
    vu <- consulter_memoire(lire_memoire(ctx$memoire, cle), profondeur, alpha, beta)
    if (!is.null(vu$valeur)) {
      ctx$succes_memoire <- ctx$succes_memoire + 1
      return(vu$valeur)
    }
    alpha <- vu$alpha
    beta <- vu$beta
    prefere <- vu$coup
  }

  meilleur <- -Inf
  meilleur_coup <- NULL
  for (coup in ordonner(coups, prefere)) {
    compter_noeud(ctx)
    v <- -negamax_ab(appliquer(plateau, coup, trait), adversaire(trait), profondeur - 1,
                     -beta, -alpha, ctx)
    if (v > meilleur) {
      meilleur <- v
      meilleur_coup <- coup
    }
    alpha <- max(alpha, meilleur)
    if (alpha >= beta) break
  }

  if (!is.null(ctx$memoire)) {
    ecrire_memoire(ctx$memoire, cle, meilleur, profondeur,
                   type_borne(meilleur, alpha_initial, beta), meilleur_coup)
  }
  meilleur
}


# Explore chaque coup de la racine a la profondeur donnee avec l'algorithme
# choisi. Renvoie la meilleure valeur et tous les coups qui l'atteignent.
recherche_racine <- function(plateau, joueur, profondeur, algo, ctx, prefere = NULL) {
  meilleur <- -Inf
  meilleurs <- integer(0)

  for (coup in ordonner(coups_legaux(plateau, joueur), prefere)) {
    enfant <- jouer_coup(plateau, coup, joueur)
    compter_noeud(ctx)

    # Les evaluations sont entieres. Avec une marge de 0.5, un coup qui egale
    # le meilleur n'est pas coupe : on repere ainsi tous les ex aequo.
    seuil <- meilleur - 0.5

    v <- switch(algo,
      minmax     =  minmax(enfant, adversaire(joueur), profondeur - 1, joueur, ctx),
      alphabeta  =  alphabeta(enfant, adversaire(joueur), profondeur - 1, seuil, Inf, joueur, ctx),
      negamax    = -negamax(enfant, adversaire(joueur), profondeur - 1, ctx),
      negamax_ab = -negamax_ab(enfant, adversaire(joueur), profondeur - 1, -Inf, -seuil, ctx),
      stop("algorithme inconnu : ", algo))

    if (v > meilleur) {
      meilleur <- v
      meilleurs <- coup
    } else if (v == meilleur) {
      meilleurs <- c(meilleurs, coup)
    }
  }

  list(valeur = meilleur, meilleurs = meilleurs)
}


# Approfondissement iteratif : profondeur 1, puis 2, puis 3, tant qu'il reste
# du temps. On garde le resultat de la derniere profondeur terminee
recherche_iterative <- function(plateau, joueur, profondeur_max, algo, ctx) {
  resultat <- NULL
  interrompu <- FALSE

  for (p in 1:profondeur_max) {
    prefere <- if (is.null(resultat)) NULL else resultat$meilleurs[1]
    essai <- tryCatch(recherche_racine(plateau, joueur, p, algo, ctx, prefere),
                      temps_ecoule = function(e) NULL)
    if (is.null(essai)) {
      interrompu <- TRUE
      break
    }
    resultat <- essai
    resultat$profondeur <- p

    # Au-dela, l'arbre ne grandit plus : toutes les branches atteignent la fin
    # de la partie (aux passes pres).
    if (p >= sum(plateau == VIDE)) break
  }

  if (!is.null(resultat)) resultat$interrompu <- interrompu
  resultat
}


# Fabrique un joueur artificiel.
creer_joueur_ia <- function(strategie = "mixte", profondeur = 60, budget = 1,
                            algo = "negamax_ab", memoire = TRUE) {
  evaluer <- if (is.function(strategie)) strategie else STRATEGIES[[strategie]]
  if (is.null(evaluer)) stop("strategie inconnue : ", strategie)
  table_memoire <- if (memoire) creer_memoire() else NULL

  function(plateau, joueur) {
    coups <- coups_legaux(plateau, joueur)

    if (length(coups) == 1) {
      return(list(coup = coups, valeur = NA, noeuds = 0, evaluations = 0,
                  profondeur = 0, succes_memoire = 0, interrompu = FALSE))
    }

    ctx <- nouveau_contexte(evaluer, chrono() + budget, table_memoire)

    if (is.finite(budget)) {
      r <- recherche_iterative(plateau, joueur, profondeur, algo, ctx)
    } else {
      r <- recherche_racine(plateau, joueur, profondeur, algo, ctx)
      r$profondeur <- profondeur
      r$interrompu <- FALSE
    }

    # Budget trop court pour finir meme la profondeur 1 : coup le mieux place
    if (is.null(r)) {
      r <- list(valeur = NA, meilleurs = ordonner(coups)[1], profondeur = 0, interrompu = TRUE)
    }

    list(coup           = tirer_au_sort(r$meilleurs),
         valeur         = r$valeur,
         noeuds         = ctx$noeuds,
         evaluations    = ctx$evaluations,
         profondeur     = r$profondeur,
         succes_memoire = ctx$succes_memoire,
         interrompu     = r$interrompu)
  }
}

creer_joueur_aleatoire <- function() {
  function(plateau, joueur) {
    list(coup = tirer_au_sort(coups_legaux(plateau, joueur)))
  }
}
