# Lance le jeu dans RStudio : menu, partie contre l'IA, rejoueretc...
# Ouvrir ce fichier et cliquer sur Source. Les tests restent dans execution.R.


source("constantes.R")
source("plateau.R")
source("regles.R")
source("partie.R")
source("evaluation.R")
source("memoire.R")
source("ia.R")
source("interface.R")
source("experiences.R")
source("figures.R")
source("match.R")
source("tests.R")

# locator() a besoin d'une session interactive : lance par Rscript, il n'y a
# pas de fenetre ou cliquer.
if (interactive()) {
  bilans <- lancer_interface(budget = 2)
  if (!is.null(bilans)) print(bilans)
} else {
  cat("Le jeu se lance dans RStudio : ouvrir jouer.R et cliquer sur Source.\n")
}
