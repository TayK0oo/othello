#Habib AIDARA
# Poids tactiques des cases et fonctions d'evaluation d'une position.

POIDS_1 <- c(
   500, -150,   30,   10,   10,   30, -150,  500,
  -150, -250,    0,    0,    0,    0, -250, -150,
    30,    0,    1,    2,    2,    1,    0,   30,
    10,    0,    2,   16,   16,    2,    0,   10,
    10,    0,    2,   16,   16,    2,    0,   10,
    30,    0,    1,    2,    2,    1,    0,   30,
  -150, -250,    0,    0,    0,    0, -250, -150,
   500, -150,   30,   10,   10,   30, -150,  500
)

POIDS_2 <- c(
   100,  -20,   10,    5,    5,   10,  -20,  100,
   -20,  -50,   -2,   -2,   -2,   -2,  -50,  -20,
    10,   -2,   -1,   -1,   -1,   -1,   -2,   10,
     5,   -2,   -1,   -1,   -1,   -1,   -2,    5,
     5,   -2,   -1,   -1,   -1,   -1,   -2,    5,
    10,   -2,   -1,   -1,   -1,   -1,   -2,   10,
   -20,  -50,   -2,   -2,   -2,   -2,  -50,  -20,
   100,  -20,   10,    5,    5,   10,  -20,  100
)

# Jeu de valeurs utilise par defaut
POIDS <- POIDS_1

# Indices des quatre coins
COINS <- c(1, 8, 57, 64)

# Seuils de la strategie mixte
DEBUT_PARTIE <- 22
FIN_PARTIE   <- 13

# Valeur d'un coin dans la strategie mobilite
VALEUR_COIN <- 20

# Base des positions finales
VICTOIRE <- 10000


# Nombre de coups poses depuis le depart
nb_coups_joues <- function(plateau) {
  sum(plateau != VIDE) - 4
}


# Strategie absolu :
# avec le codage 1 / -1, la somme du plateau vaut deja noirs moins blancs.
eval_absolu <- function(plateau, joueur) {
  joueur * sum(plateau)
}


# Strategie positionnel
eval_positionnel <- function(plateau, joueur, poids = POIDS) {
  joueur * sum(poids * plateau)
}


# Strategie mobilite 
eval_mobilite <- function(plateau, joueur) {
  mobilite <- length(coups_legaux(plateau, joueur)) -
              length(coups_legaux(plateau, adversaire(joueur)))
  coins <- joueur * sum(plateau[COINS])
  mobilite + VALEUR_COIN * coins
}


# Strategie mixte 
eval_mixte <- function(plateau, joueur, poids = POIDS) {
  if (nb_coups_joues(plateau) < DEBUT_PARTIE) return(eval_positionnel(plateau, joueur, poids))
  if (sum(plateau == VIDE) <= FIN_PARTIE) return(eval_absolu(plateau, joueur))
  eval_mobilite(plateau, joueur)
}


# Valeur exacte d'une position finale 
valeur_finale <- function(plateau, joueur) {
  ecart <- eval_absolu(plateau, joueur)
  if (ecart == 0) return(0)
  sign(ecart) * (VICTOIRE + abs(ecart))
}


# Les quatre strategies 
STRATEGIES <- list(
  positionnel = eval_positionnel,
  absolu      = eval_absolu,
  mobilite    = eval_mobilite,
  mixte       = eval_mixte
)
