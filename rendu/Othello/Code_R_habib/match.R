#Habib AIDARA
# Match contre l'IA Python de mon cammarard, a travers son serveur web.
URL_SERVEUR <- "http://localhost:8765"

# Ses conventions : cases 0 a 63, noir 1, blanc 2, passe -1
BLANC_SERVEUR <- 2
PASSE_SERVEUR <- -1

# Objet JSON vide, {} et non []
JSON_VIDE <- structure(list(), names = character(0))

# Ma strategie pour le match : mixte avec la matrice POIDS_2, celle qu'il
# utilise aussi et qui bat POIDS_1 19 parties sur 20 (matrices_de_poids.csv).
STRATEGIE_MATCH <- function(plateau, joueur) eval_mixte(plateau, joueur, POIDS_2)

# Temps accorde a son IA quand seule la profondeur doit la limiter
BUDGET_ILLIMITE <- 3600

# Reglages de la campagne, des plus rapides aux plus longs pour que les
# premiers resultats arrivent vite. Experience "profondeur" : meme profondeur
# des deux cotes, temps illimite. Experience "temps" : meme temps par coup,
# profondeur libre. Environ 8 h avec 30 ouvertures.
CAMPAGNE <- data.frame(
  experience = c("profondeur", "profondeur", "temps", "temps", "temps", "profondeur", "temps"),
  valeur     = c(2, 4, 0.1, 0.3, 1, 6, 3)
)


# Envoie une requete a son serveur et renvoie la reponse decodee
requete <- function(chemin, corps = NULL) {
  args <- c("-s", "--max-time", "7200")
  if (!is.null(corps)) {
    json <- as.character(jsonlite::toJSON(corps, auto_unbox = TRUE))
    args <- c(args, "-X", "POST", "-H", shQuote("Content-Type: application/json"),
              "-d", shQuote(json))
  }
  sortie <- suppressWarnings(system2("curl", c(args, shQuote(paste0(URL_SERVEUR, chemin))),
                                     stdout = TRUE, stderr = FALSE))

  if (!is.null(attr(sortie, "status")) || length(sortie) == 0) {
    stop("serveur injoignable sur ", URL_SERVEUR,
         ", lancer d'abord : python3 web/server.py 8765 (dans le dossier Code_python_theo)")
  }
  reponse <- jsonlite::fromJSON(paste(sortie, collapse = ""))
  if (!is.null(reponse$error)) stop("le serveur refuse la requete : ", reponse$error)
  reponse
}


# Etat renvoye par son serveur, traduit dans mes conventions :
# cases 1 a 64, blanc -1, passe PASSE.
traduire_etat <- function(etat) {
  plateau <- as.numeric(etat$board)
  plateau[plateau == BLANC_SERVEUR] <- BLANC

  coups <- as.integer(unlist(etat$legal))
  coups <- ifelse(coups == PASSE_SERVEUR, PASSE, coups + 1)

  list(plateau  = plateau,
       trait    = if (etat$player == BLANC_SERVEUR) BLANC else NOIR,
       coups    = as.integer(coups),
       terminal = isTRUE(etat$terminal))
}


# Mon coup traduit pour son serveur : case 0 a 63
coup_serveur <- function(coup) {
  if (coup == PASSE) PASSE_SERVEUR else coup - 1
}


# Verification croisee des regles : ses coups legaux doivent etre les miens.
# Au moindre desaccord, l'un des deux moteurs a un bug et le match s'arrete.
verifier_accord <- function(etat) {
  miens <- coups_a_explorer(etat$plateau, etat$trait)
  if (!identical(sort(as.integer(miens)), sort(etat$coups))) {
    afficher(etat$plateau)
    stop("desaccord sur les regles. Coups legaux de ", nom_joueur(etat$trait),
         " selon son moteur : ", paste(etat$coups, collapse = " "),
         ", selon le mien : ", paste(miens, collapse = " "))
  }
}


# Etat de la partie vu par chaque camp, apres un coup : pions, coups
# possibles et coins. Sert a voir a quel moment la partie bascule.
photo <- function(plateau, couleur) {
  adv <- adversaire(couleur)
  data.frame(pions_r = compter(plateau, couleur), pions_python = compter(plateau, adv),
             mobilite_r = length(coups_legaux(plateau, couleur)),
             mobilite_python = length(coups_legaux(plateau, adv)),
             coins_r = sum(plateau[COINS] == couleur), coins_python = sum(plateau[COINS] == adv))
}


# Une partie complete contre son IA
jouer_match <- function(ia, couleur, profil = "mixed_ai", budget_python = 1,
                        profondeur_python = 60, ouverture = integer(0), affichage = TRUE) {
  if (couleur == NOIR) {
    config <- list(black = "human", white = profil)
  } else {
    config <- list(black = profil, white = "human")
  }
  requete("/api/config", config)
  etat <- traduire_etat(requete("/api/new", JSON_VIDE))
  verifiees <- 0

  for (coup in ouverture) {
    verifier_accord(etat)
    verifiees <- verifiees + 1
    etat <- traduire_etat(requete("/api/move", list(move = coup_serveur(coup))))
  }

  lignes <- list()
  while (!etat$terminal) {
    verifier_accord(etat)
    verifiees <- verifiees + 1

    if (etat$trait == couleur) {
      if (identical(etat$coups, as.integer(PASSE))) {
        reponse <- requete("/api/move", list(move = PASSE_SERVEUR))
        ligne <- data.frame(camp = "R", coup = "passe", temps = 0, noeuds = 0,
                            profondeur = 0, interrompu = FALSE)
      } else {
        debut <- chrono()
        choix <- ia(etat$plateau, couleur)
        duree <- chrono() - debut
        reponse <- requete("/api/move", list(move = coup_serveur(choix$coup)))
        ligne <- data.frame(camp = "R", coup = indice_vers_notation(choix$coup), temps = duree,
                            noeuds = choix$noeuds, profondeur = choix$profondeur,
                            interrompu = isTRUE(choix$interrompu))
      }
    } else {
      reponse <- requete("/api/ai", list(budget_ms = round(1000 * budget_python),
                                         depth = profondeur_python))
      # Son depth_reached compte aussi une iteration coupee par le temps :
      # interrompu permet de retrouver la derniere profondeur terminee.
      ligne <- data.frame(camp = "Python", coup = reponse$ai_notation,
                          temps = reponse$time_ms / 1000, noeuds = reponse$nodes,
                          profondeur = reponse$depth_reached,
                          interrompu = isTRUE(reponse$timed_out))
    }

    etat <- traduire_etat(reponse)
    ligne <- cbind(numero = nb_coups_joues(etat$plateau), ligne, photo(etat$plateau, couleur))
    lignes[[length(lignes) + 1]] <- ligne
    if (affichage) cat(sprintf("%-6s %-5s %6.2f s  profondeur %2d\n",
                               ligne$camp, ligne$coup, ligne$temps, ligne$profondeur))
  }

  if (affichage) {
    afficher(etat$plateau)
    afficher_score(etat$plateau)
  }

  g <- gagnant(etat$plateau)
  list(plateau = etat$plateau,
       resultat = if (g == couleur) "victoire R" else if (g == VIDE) "egalite" else "victoire Python",
       pions_r = compter(etat$plateau, couleur),
       pions_python = compter(etat$plateau, adversaire(couleur)),
       verifiees = verifiees,
       coups = do.call(rbind, lignes))
}


# n ouvertures differentes de k coups tires au hasard. Son IA etant
# deterministe, deux ouvertures identiques donneraient deux fois la meme partie.
ouvertures_distinctes <- function(n, k = 4, graine = 1) {
  set.seed(graine)
  ouvertures <- list()
  vues <- character(0)
  while (length(ouvertures) < n) {
    o <- ouverture_aleatoire(k)
    cle <- cle_position(o$plateau, o$trait)
    if (!cle %in% vues) {
      vues <- c(vues, cle)
      ouvertures[[length(ouvertures) + 1]] <- o$coups
    }
  }
  ouvertures
}


# Ajoute des lignes a un fichier CSV, avec l'en-tete s'il n'existe pas encore
ajouter_csv <- function(lignes, fichier) {
  write.table(lignes, fichier, sep = ",", row.names = FALSE, append = file.exists(fichier),
              col.names = !file.exists(fichier))
}


# Campagne de matchs contre son IA. Chaque ouverture est jouee deux fois, une
# fois avec chaque couleur, et les memes ouvertures servent a tous les
# reglages : seules les conditions du reglage changent d'une serie a l'autre.
# Chaque partie est enregistree des qu'elle finit, et une campagne relancee
# reprend la ou elle s'etait arretee.
campagne_match <- function(reglages = CAMPAGNE, nb_ouvertures = 30, coups_ouverture = 4,
                           profil = "mixed_ai", dossier = "resultats/match", graine = 1) {
  dir.create(dossier, showWarnings = FALSE, recursive = TRUE)
  f_parties <- file.path(dossier, "parties.csv")
  f_coups <- file.path(dossier, "coups.csv")
  faites <- if (file.exists(f_parties)) read.csv(f_parties) else NULL
  ouvertures <- ouvertures_distinctes(nb_ouvertures, coups_ouverture, graine)
  echecs <- 0

  for (r in seq_len(nrow(reglages))) {
    experience <- reglages$experience[r]
    valeur <- reglages$valeur[r]
    for (n in seq_along(ouvertures)) {
      for (couleur in c(BLANC, NOIR)) {
        deja <- !is.null(faites) && any(faites$experience == experience &
                                        faites$valeur == valeur & faites$ouverture == n &
                                        faites$couleur_r == nom_joueur(couleur))
        if (deja) next

        if (experience == "profondeur") {
          ia <- creer_joueur_ia(STRATEGIE_MATCH, profondeur = valeur, budget = Inf)
          budget_python <- BUDGET_ILLIMITE
          profondeur_python <- valeur
        } else {
          ia <- creer_joueur_ia(STRATEGIE_MATCH, profondeur = 60, budget = valeur)
          budget_python <- valeur
          profondeur_python <- 60
        }

        debut <- chrono()
        m <- tryCatch(jouer_match(ia, couleur, profil, budget_python, profondeur_python,
                                  ouvertures[[n]], affichage = FALSE),
                      error = function(e) e)
        duree <- chrono() - debut

        if (inherits(m, "error")) {
          echecs <- echecs + 1
          message(format(Sys.time(), "[%H:%M] "), experience, " ", valeur, ", ouverture ", n,
                  " : ", conditionMessage(m))
          cat(format(Sys.time()), experience, valeur, n, nom_joueur(couleur),
              conditionMessage(m), "\n", file = file.path(dossier, "erreurs.txt"), append = TRUE)
          if (echecs >= 3) stop("trois echecs de suite, campagne arretee")
          next
        }
        echecs <- 0

        cle <- data.frame(experience = experience, valeur = valeur, ouverture = n,
                          couleur_r = nom_joueur(couleur))
        ajouter_csv(cbind(cle, resultat = m$resultat, pions_r = m$pions_r,
                          pions_python = m$pions_python, positions_verifiees = m$verifiees,
                          duree = round(duree, 1)), f_parties)
        ajouter_csv(cbind(cle, m$coups), f_coups)

        cat(sprintf("%s %s %s, ouverture %2d, R en %-5s : %s (%d - %d), %.0f s\n",
                    format(Sys.time(), "[%H:%M]"), experience, format(valeur), n,
                    nom_joueur(couleur), m$resultat, m$pions_r, m$pions_python, duree))
      }
    }
  }
  invisible(read.csv(f_parties))
}

