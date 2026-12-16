#Habib AIDARA
# Constantes du jeu et conversions entre coordonnees, indices et notation


# Les joueurs sont codes 1 et -1 plutot que 1 et 2 : l'adversaire
# s'obtient par -joueur, cela a pour but de simplifier le negamax
VIDE  <- 0
NOIR  <- 1
BLANC <- -1

TAILLE   <- 8
NB_CASES <- TAILLE * TAILLE

# Les blancs commencent ici dans  notre TP or
# dans les regles officielle d'Othello les noirs commence
JOUEUR_INITIAL <- BLANC

# (ligne, colonne) -> indice
indice <- function(ligne, colonne) {
  (ligne - 1) * TAILLE + colonne
}

# indice -> ligne
ligne_de <- function(i) {
  ((i - 1) %/% TAILLE) + 1
}


# indice -> colonne
colonne_de <- function(i) {
  ((i - 1) %% TAILLE) + 1
}


# "e3" -> indice, NA si la case n'existe pas
notation_vers_indice <- function(texte) {
  texte <- tolower(trimws(texte))
  if (nchar(texte) != 2) return(NA_integer_)

  colonne <- match(substr(texte, 1, 1), letters[1:TAILLE])
  ligne   <- suppressWarnings(as.integer(substr(texte, 2, 2)))

  if (is.na(colonne) || is.na(ligne))  return(NA_integer_)
  if (ligne < 1 || ligne > TAILLE)     return(NA_integer_)

  indice(ligne, colonne)
}

# indice -> "e3"
indice_vers_notation <- function(i) {
  paste0(letters[colonne_de(i)], ligne_de(i))
}


# Adversaire du joueur
adversaire <- function(joueur) {
  -joueur
}


# L'enonce compte une profondeur 1 comme un coup du joueur plus la reponse de
# son adversaire. Le code compte en demi-coups : profondeur p de l'enonce = 2p
PROFONDEUR_ENONCE <- function(p) {
  2 * p
}

