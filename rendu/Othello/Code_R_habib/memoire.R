#Habib AIDARA
# Table de transposition.
EXACTE   <- 0   
MINORANT <- 1   
MAJORANT <- 2  


# Table vide. Un environnement de hachage donne un acces rapide par cle.
creer_memoire <- function() {
  new.env(hash = TRUE, parent = emptyenv())
}


# Cle d'une position
cle_position <- function(plateau, joueur) {
  paste0(paste(plateau + 1, collapse = ""), joueur + 1)
}


# Entree associee a une cle, NULL si la position n'a jamais ete vue
lire_memoire <- function(memoire, cle) {
  memoire[[cle]]
}


# Enregistre une position : valeur, profondeur de calcul, type de borne, meilleur coup
ecrire_memoire <- function(memoire, cle, valeur, profondeur, borne, coup) {
  assign(cle, list(valeur = valeur, profondeur = profondeur, borne = borne, coup = coup),
         envir = memoire)
}


# Nombre de positions retenues
taille_memoire <- function(memoire) {
  length(memoire)
}

consulter_memoire <- function(entree, profondeur, alpha, beta) {
  if (is.null(entree)) return(list(valeur = NULL, alpha = alpha, beta = beta, coup = NULL))

  if (entree$profondeur >= profondeur) {
    if (entree$borne == EXACTE) return(list(valeur = entree$valeur))
    if (entree$borne == MINORANT) alpha <- max(alpha, entree$valeur)
    if (entree$borne == MAJORANT) beta  <- min(beta, entree$valeur)
    if (alpha >= beta) return(list(valeur = entree$valeur))
  }

  list(valeur = NULL, alpha = alpha, beta = beta, coup = entree$coup)
}


# Type de borne d'une valeur trouvee avec la fenetre [alpha_initial, beta]
type_borne <- function(valeur, alpha_initial, beta) {
  if (valeur <= alpha_initial) return(MAJORANT)
  if (valeur >= beta) return(MINORANT)
  EXACTE
}
