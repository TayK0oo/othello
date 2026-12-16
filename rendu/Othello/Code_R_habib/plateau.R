#Habib AIDARA
# Creation, affichage et score du plateau.


# Position de depart : quatre pions au centre, disposes en croix.
# d4 blanc, e4 noir, d5 noir, e5 blanc (figure 65 du cours).
plateau_initial <- function() {
  p <- rep(VIDE, NB_CASES)
  p[indice(4, 4)] <- BLANC
  p[indice(4, 5)] <- NOIR
  p[indice(5, 4)] <- NOIR
  p[indice(5, 5)] <- BLANC
  p
}


# Symbole affiche pour le contenu d'une case
symbole <- function(valeur) {
  if (valeur == NOIR)  return("N")
  if (valeur == BLANC) return("B")
  "."
}


# Affiche le plateau en console.
# Les coups legaux fournis en argument sont marques d'une etoile.
afficher <- function(plateau, coups = NULL) {
  cat("\n    ", paste(letters[1:TAILLE], collapse = " "), "\n", sep = "")

  for (l in 1:TAILLE) {
    cases <- character(TAILLE)
    for (c in 1:TAILLE) {
      i <- indice(l, c)
      if (!is.null(coups) && plateau[i] == VIDE && i %in% coups) {
        cases[c] <- "*"
      } else {
        cases[c] <- symbole(plateau[i])
      }
    }
    cat("  ", l, " ", paste(cases, collapse = " "), "\n", sep = "")
  }
  cat("\n")
}

# Nombre de pions d'un joueur
compter <- function(plateau, joueur) {
  sum(plateau == joueur)
}


# Affiche le decompte des pions
afficher_score <- function(plateau) {
  cat("Noirs :", compter(plateau, NOIR),
      "  Blancs :", compter(plateau, BLANC),
      "  Vides :", compter(plateau, VIDE), "\n")
}


# Nom du joueur, pour les messages
nom_joueur <- function(joueur) {
  if (joueur == NOIR) "Noir" else "Blanc"
}