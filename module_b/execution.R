# charge les sources et lance les tests.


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

cat("Projet Othello charge.\n\n")

tester_tout()

cat("\nPosition initiale :\n")
afficher(plateau_initial())
afficher_score(plateau_initial())
cat("Au trait :", nom_joueur(JOUEUR_INITIAL), "\n")

cat("\nJouer avec l'interface  : ouvrir jouer.R et cliquer sur Source\n")
cat("Jouer en console        : jouer_contre_ia(\"mixte\", couleur = NOIR)\n")
cat("Deux IA entre elles     : jouer_partie(creer_joueur_ia(\"mixte\"), creer_joueur_ia(\"positionnel\"))\n")
cat("Toutes les experiences  : lancer_experiences()\n")
cat("Match contre Python     : campagne_match()  (serveur de Theo lance avant)\n")
cat("Figures du rapport      : figures_experiences() puis figures_match()\n")
