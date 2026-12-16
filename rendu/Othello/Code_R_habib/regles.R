#Habib AIDARA
# Directions de deplacement et regles du jeu.
# Decalage d'indice pour chacune des huit directions :
DIRECTIONS <- c(-9, -8, -7, -1, 1, 7, 8, 9)

# Variation de colonne
DELTA_COLONNE <- c(-1, 0, 1, -1, 1, -1, 0, 1)


# Case voisine dans la direction k (1 a 8), NA si on sort du plateau.
voisin <- function(i, k) {
  j <- i + DIRECTIONS[k]

  # sortie par le haut ou par le bas
  if (j < 1 || j > NB_CASES) return(NA_integer_)

  # sortie par la gauche ou par la droite
  if (colonne_de(j) - colonne_de(i) != DELTA_COLONNE[k]) return(NA_integer_)

  j
}


# Cases rencontrees en partant de i dans la direction k, jusqu'au bord.
rayon <- function(i, k) {
  cases <- integer(0)
  j <- voisin(i, k)
  while (!is.na(j)) {
    cases <- c(cases, j)
    j <- voisin(j, k)
  }
  cases
}

RAYONS <- lapply(1:NB_CASES, function(i) lapply(1:8, function(k) rayon(i, k)))

VOISINES <- lapply(RAYONS, function(r) unlist(lapply(r, head, 1)))

captures_direction <- function(plateau, i, k, joueur) {
  cases <- RAYONS[[i]][[k]]
  contenu <- plateau[cases]

  # position de la premiere case qui n'est pas un pion adverse
  fin <- match(TRUE, contenu != adversaire(joueur))

  if (is.na(fin) || fin == 1 || contenu[fin] != joueur) return(integer(0))
  cases[seq_len(fin - 1)]
}


# Tous les pions retournes par le coup i, les huit directions reunies.
captures <- function(plateau, i, joueur) {
  unlist(lapply(1:8, function(k) captures_direction(plateau, i, k, joueur)))
}


# Un coup est legal si la case est vide et qu'il retourne au moins un pion.
coup_legal <- function(plateau, i, joueur) {
  if (plateau[i] != VIDE) return(FALSE)
  for (k in 1:8) {
    if (length(captures_direction(plateau, i, k, joueur)) > 0) return(TRUE)
  }
  FALSE
}


# Coups autorises pour le joueur, vecteur vide s'il est bloque.
# Seule une case vide qui touche un pion adverse peut convenir : on ecarte
# les autres d'entree, ce qui evite de tester les huit directions pour rien.
coups_legaux <- function(plateau, joueur) {
  adv <- adversaire(joueur)
  candidats <- which(plateau == VIDE)
  candidats <- candidats[vapply(candidats, function(i) any(plateau[VOISINES[[i]]] == adv), logical(1))]
  candidats[vapply(candidats, function(i) coup_legal(plateau, i, joueur), logical(1))]
}


# Plateau obtenu apres le coup i : le pion est pose, les captures retournees.
# R copie le vecteur quand on le modifie, le plateau d'origine reste intact.
jouer_coup <- function(plateau, i, joueur) {
  retournes <- captures(plateau, i, joueur)
  if (plateau[i] != VIDE || length(retournes) == 0) {
    stop("coup illegal : ", indice_vers_notation(i))
  }
  plateau[c(i, retournes)] <- joueur
  plateau
}


# Code du passe. 0 ne designe aucune case, il ne peut pas etre confondu avec un coup.
PASSE <- 0

# Coups a explorer depuis une position : les coups legaux s'il y en a, PASSE si
# le joueur est bloque mais pas son adversaire, vecteur vide si la partie est finie.
coups_a_explorer <- function(plateau, joueur) {
  coups <- coups_legaux(plateau, joueur)
  if (length(coups) > 0) return(coups)
  if (length(coups_legaux(plateau, adversaire(joueur))) > 0) return(PASSE)
  integer(0)
}

# Plateau apres un coup, le passe compris (il ne change rien au plateau)
appliquer <- function(plateau, coup, joueur) {
  if (coup == PASSE) plateau else jouer_coup(plateau, coup, joueur)
}


# Nombre de parties differentes de longueur donnee depuis cette position.
# Valeurs de reference d'Othello depuis le depart, pour les profondeurs 1 a 6 :
# 4, 12, 56, 244, 1396, 8200. Les retrouver valide les regles.
perft <- function(plateau, joueur, profondeur) {
  if (profondeur == 0) return(1)

  coups <- coups_a_explorer(plateau, joueur)
  if (length(coups) == 0) return(1)

  total <- 0
  for (coup in coups) {
    total <- total + perft(appliquer(plateau, coup, joueur), adversaire(joueur), profondeur - 1)
  }
  total
}
