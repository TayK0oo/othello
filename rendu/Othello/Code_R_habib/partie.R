#Habib AIDARA
# Deroulement d'une partie : boucle de jeu, passes et fin de partie

chrono <- function() {
  proc.time()[["elapsed"]]
}

tirer_au_sort <- function(x) {
  x[sample.int(length(x), 1)]
}


# La partie est finie quand aucun des deux joueurs ne peut jouer, ce qui peut
# arriver avant que le plateau soit plein.
partie_finie <- function(plateau) {
  length(coups_legaux(plateau, NOIR)) == 0 && length(coups_legaux(plateau, BLANC)) == 0
}


# Gagnant d'une position finale 
gagnant <- function(plateau) {
  sign(sum(plateau))
}

texte_resultat <- function(plateau) {
  g <- gagnant(plateau)
  if (g == VIDE) "egalite" else paste0("victoire des ", tolower(nom_joueur(g)), "s")
}

lire_ligne <- function(invite) {
  if (interactive()) return(readline(invite))
  cat(invite)
  ligne <- readLines("stdin", n = 1)
  if (length(ligne) == 0) stop("saisie interrompue")
  ligne
}


# Joueur humain au clavier : il tape son coup en notation exemple e3.
creer_joueur_humain <- function() {
  function(plateau, joueur) {
    coups <- coups_legaux(plateau, joueur)
    invite <- paste0(nom_joueur(joueur), ", ton coup (",
                     paste(indice_vers_notation(coups), collapse = " "), ") : ")
    repeat {
      i <- notation_vers_indice(lire_ligne(invite))
      if (!is.na(i) && i %in% coups) return(list(coup = i))
      cat("Coup refuse, choisis parmi les cases proposees.\n")
    }
  }
}


# Joue n coups au hasard depuis le depart, pour varier les debuts de partie.
# Renvoie la position atteinte, le joueur au trait et les coups joues.
ouverture_aleatoire <- function(n) {
  plateau <- plateau_initial()
  trait <- JOUEUR_INITIAL
  coups <- integer(0)
  while (length(coups) < n) {
    possibles <- coups_legaux(plateau, trait)
    if (length(possibles) == 0) break  
    i <- tirer_au_sort(possibles)
    plateau <- jouer_coup(plateau, i, trait)
    coups <- c(coups, i)
    trait <- adversaire(trait)
  }
  list(plateau = plateau, trait = trait, coups = coups)
}

ou_na <- function(x) {
  if (is.null(x)) NA else x
}


# Fait jouer une partie complete entre deux joueurs.
# On peut partir d'une autre position que le depart (ouverture tiree au sort).

jouer_partie <- function(joueur_blanc, joueur_noir, affichage = TRUE,
                         plateau = plateau_initial(), trait = JOUEUR_INITIAL) {
  joueur_de <- function(couleur) if (couleur == BLANC) joueur_blanc else joueur_noir
  lignes <- list()

  repeat {
    coups <- coups_a_explorer(plateau, trait)
    if (length(coups) == 0) break

    if (identical(coups, PASSE)) {
      if (affichage) cat(nom_joueur(trait), "ne peut pas jouer et passe son tour.\n")
      trait <- adversaire(trait)
      next
    }

    if (affichage) {
      afficher(plateau, coups)
      afficher_score(plateau)
    }

    debut <- chrono()
    choix <- joueur_de(trait)(plateau, trait)
    duree <- chrono() - debut

    if (!(choix$coup %in% coups)) {
      stop("coup illegal propose par ", nom_joueur(trait), " : ", choix$coup)
    }

    plateau <- jouer_coup(plateau, choix$coup, trait)
    lignes[[length(lignes) + 1]] <- data.frame(
      num            = length(lignes) + 1,
      joueur         = nom_joueur(trait),
      coup           = indice_vers_notation(choix$coup),
      temps          = duree,
      noeuds         = ou_na(choix$noeuds),
      evaluations    = ou_na(choix$evaluations),
      profondeur     = ou_na(choix$profondeur),
      valeur         = ou_na(choix$valeur),
      succes_memoire = ou_na(choix$succes_memoire),
      interrompu     = ou_na(choix$interrompu)
    )

    if (affichage) cat(nom_joueur(trait), "joue", indice_vers_notation(choix$coup), "\n")
    trait <- adversaire(trait)
  }

  if (affichage) {
    afficher(plateau)
    afficher_score(plateau)
    cat("Fin de partie :", texte_resultat(plateau), "\n")
  }

  list(plateau = plateau,
       gagnant = gagnant(plateau),
       noirs   = compter(plateau, NOIR),
       blancs  = compter(plateau, BLANC),
       coups   = do.call(rbind, lignes))
}
