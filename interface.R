# Affichage graphique : menu, damier, saisie a la souris, ecran de fin.
# Centre de la case i dans le dessin. La ligne 1 est en haut, comme en console.
centre_x <- function(i) colonne_de(i) - 0.5
centre_y <- function(i) TAILLE - ligne_de(i) + 0.5


# Un bouton : un rectangle du dessin, son texte, et la valeur renvoyee au clic
bouton <- function(x0, y0, x1, y1, texte, valeur, detail = "", fond = "grey90", encre = "black") {
  list(x0 = x0, y0 = y0, x1 = x1, y1 = y1, texte = texte, valeur = valeur,
       detail = detail, fond = fond, encre = encre)
}


# Taille de texte qui suit celle du dessin : dans un petit panneau Plots, le
# texte reduit avec les boutons au lieu de deborder. par("pin") donne la
# taille de la zone de dessin en pouces.
taille_texte <- function(cex) {
  cex * min(1, min(par("pin")) / 5.5)
}


dessiner_boutons <- function(boutons) {
  for (b in boutons) {
    rect(b$x0, b$y0, b$x1, b$y1, col = b$fond, border = "black", lwd = 2)
    milieu <- (b$y0 + b$y1) / 2
    if (b$detail == "") {
      text((b$x0 + b$x1) / 2, milieu, b$texte, col = b$encre, cex = taille_texte(1.2), font = 2)
    } else {
      text((b$x0 + b$x1) / 2, milieu + 0.15, b$texte, col = b$encre, cex = taille_texte(1.2), font = 2)
      text((b$x0 + b$x1) / 2, milieu - 0.2, b$detail, col = b$encre, cex = taille_texte(0.8))
    }
  }
}


# Valeur du bouton qui contient le point (x, y), NULL si aucun
bouton_touche <- function(boutons, x, y) {
  for (b in boutons) {
    if (x >= b$x0 && x <= b$x1 && y >= b$y0 && y <= b$y1) return(b$valeur)
  }
  NULL
}


# Prepare un dessin de la taille du damier, sur fond vert
nouveau_dessin <- function() {
  plot.new()
  plot.window(xlim = c(0, TAILLE), ylim = c(0, TAILLE), asp = 1)
  rect(0, 0, TAILLE, TAILLE, col = "darkgreen", border = NA)
}


# Dessine le plateau.
dessiner_plateau <- function(plateau, coups = NULL, titre = "", dernier = NULL, panneau = NULL) {
  ancien <- par(mar = c(3, 2, 3, 1))
  on.exit(par(ancien))

  nouveau_dessin()
  segments(0:TAILLE, 0, 0:TAILLE, TAILLE, col = "black")
  segments(0, 0:TAILLE, TAILLE, 0:TAILLE, col = "black")

  text(1:TAILLE - 0.5, TAILLE + 0.3, letters[1:TAILLE], xpd = TRUE)
  text(-0.3, TAILLE - 1:TAILLE + 0.5, 1:TAILLE, xpd = TRUE)

  occupees <- which(plateau != VIDE)
  if (length(occupees) > 0) {
    symbols(centre_x(occupees), centre_y(occupees), circles = rep(0.4, length(occupees)),
            inches = FALSE, add = TRUE,
            bg = ifelse(plateau[occupees] == NOIR, "black", "white"))
  }

  if (length(coups) > 0) {
    points(centre_x(coups), centre_y(coups), pch = 19, col = "yellow")
  }
  if (length(dernier) > 0) {
    points(centre_x(dernier), centre_y(dernier), pch = 19, col = "red", cex = 0.8)
  }

  if (!is.null(panneau)) {
    rect(1, 2.6, 7, 5.4, col = rgb(0, 0, 0, 0.8), border = "white", lwd = 2)
    text(TAILLE / 2, 5.0 - 0.55 * (seq_along(panneau$lignes) - 1), panneau$lignes,
         col = "white", cex = taille_texte(c(1.6, 1.1)[pmin(seq_along(panneau$lignes), 2)]), font = 2)
    dessiner_boutons(panneau$boutons)
  }

  title(main = titre)
  title(sub = paste("Noirs", compter(plateau, NOIR), "- Blancs", compter(plateau, BLANC)), line = 1)
}


# Ecran sans damier, pour le menu : titre, quelques lignes de texte, boutons
dessiner_ecran <- function(titre, lignes, boutons) {
  ancien <- par(mar = c(3, 2, 3, 1))
  on.exit(par(ancien))

  nouveau_dessin()
  text(TAILLE / 2, 7, titre, col = "white", cex = taille_texte(2.5), font = 2)
  text(TAILLE / 2, 6.2 - 0.45 * (seq_along(lignes) - 1), lignes, col = "white", cex = taille_texte(1.1))
  dessiner_boutons(boutons)
}


# Case correspondant a un point du dessin, NA en dehors du plateau
case_depuis_coordonnees <- function(x, y) {
  colonne <- floor(x) + 1
  ligne <- TAILLE - floor(y)
  if (colonne < 1 || colonne > TAILLE || ligne < 1 || ligne > TAILLE) return(NA_integer_)
  indice(ligne, colonne)
}


# Attend un clic et renvoie la case visee : NA si le clic tombe hors du
# plateau, NULL si la saisie est abandonnee (touche Echap).
case_cliquee <- function() {
  p <- locator(1)
  if (is.null(p)) return(NULL)
  case_depuis_coordonnees(p$x, p$y)
}


# Affiche un dessin et attend un clic sur l'un des boutons.
# Renvoie la valeur du bouton, NULL si la saisie est abandonnee (Echap).
choisir <- function(dessiner, boutons) {
  dessiner()
  repeat {
    p <- locator(1)
    if (is.null(p)) return(NULL)
    v <- bouton_touche(boutons, p$x, p$y)
    if (!is.null(v)) return(v)
  }
}


# Ce que les deux joueurs d'une partie a l'ecran partagent : le dernier coup
# joue et la couleur de son auteur.
creer_ecran <- function() {
  ecran <- new.env()
  ecran$dernier <- NULL
  ecran$auteur <- NULL
  ecran
}


# Si le joueur au trait est aussi l'auteur du dernier coup, son adversaire
# vient de passer : on l'annonce en tete du titre.
annonce <- function(ecran, joueur) {
  if (!identical(ecran$auteur, joueur)) return("")
  paste0("Les ", tolower(nom_joueur(adversaire(joueur))), "s passent. ")
}


noter_coup <- function(ecran, coup, joueur) {
  ecran$dernier <- coup
  ecran$auteur <- joueur
}


# Joueur humain a la souris. Un clic hors du plateau est ignore ; la touche
# Echap bascule sur la saisie clavier, utile si la fenetre ne repond pas.
creer_joueur_souris <- function(ecran = creer_ecran()) {
  clavier <- creer_joueur_humain()
  function(plateau, joueur) {
    coups <- coups_legaux(plateau, joueur)
    titre <- paste0(annonce(ecran, joueur), "A toi (", tolower(nom_joueur(joueur)), "s) : clique sur un point jaune")
    dessiner_plateau(plateau, coups, titre, ecran$dernier)
    repeat {
      i <- case_cliquee()
      if (is.null(i)) {
        choix <- clavier(plateau, joueur)
        break
      }
      if (!is.na(i) && i %in% coups) {
        choix <- list(coup = i)
        break
      }
    }
    noter_coup(ecran, choix$coup, joueur)
    choix
  }
}


a_l_ecran <- function(ia, ecran, pause = 0.05) {
  force(ia)
  function(plateau, joueur) {
    dessiner_plateau(plateau, titre = paste0(annonce(ecran, joueur), "L'IA reflechit..."),
                     dernier = ecran$dernier)
    Sys.sleep(pause)
    choix <- ia(plateau, joueur)
    noter_coup(ecran, choix$coup, joueur)
    choix
  }
}


# Boutons du menu : la couleur du joueur, puis la strategie de l'IA
BOUTONS_COULEUR <- list(
  bouton(0.8, 3.2, 3.8, 4.8, "Les noirs", NOIR, fond = "black", encre = "white"),
  bouton(4.2, 3.2, 7.2, 4.8, "Les blancs", BLANC, fond = "white", encre = "black")
)

BOUTONS_STRATEGIE <- list(
  bouton(1.5, 4.4, 6.5, 5.3, "Mixte", "mixte", "positionnel, mobilite puis absolu"),
  bouton(1.5, 3.25, 6.5, 4.15, "Mobilite", "mobilite", "etouffe l'adversaire, prend les coins"),
  bouton(1.5, 2.1, 6.5, 3.0, "Positionnel", "positionnel", "vise les bonnes cases"),
  bouton(1.5, 0.95, 6.5, 1.85, "Absolu", "absolu", "prend le plus de pions possible")
)

BOUTONS_FIN <- list(
  bouton(1.5, 2.9, 3.8, 3.7, "Rejouer", "rejouer"),
  bouton(4.2, 2.9, 6.5, 3.7, "Quitter", "quitter")
)


# Le jeu complet a l'ecran 
lancer_interface <- function(budget = 2) {
  bilans <- list()
  repeat {
    couleur <- choisir(function() dessiner_ecran("Othello", c("Tu joues avec :", "(les blancs commencent)"),
                                                 BOUTONS_COULEUR), BOUTONS_COULEUR)
    if (is.null(couleur)) break
    strategie <- choisir(function() dessiner_ecran("Ton adversaire", "Choisis la strategie de l'IA :",
                                                   BOUTONS_STRATEGIE), BOUTONS_STRATEGIE)
    if (is.null(strategie)) break

    r <- jouer_contre_ia(strategie, couleur, budget, souris = TRUE)
    bilans[[length(bilans) + 1]] <- r$bilan

    texte <- c("victoire humain" = "Tu as gagne !", "egalite" = "Egalite", "victoire IA" = "L'IA a gagne")
    panneau <- list(lignes = c(texte[[r$bilan$resultat]],
                               paste("Toi", r$bilan$pions_humain, "- IA", r$bilan$pions_ia)),
                    boutons = BOUTONS_FIN)
    suite <- choisir(function() dessiner_plateau(r$plateau, titre = "Fin de partie", dernier = r$dernier,
                                                 panneau = panneau), BOUTONS_FIN)
    if (!identical(suite, "rejouer")) break
  }
  invisible(do.call(rbind, bilans))
}
