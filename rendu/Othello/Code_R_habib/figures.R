#Habib AIDARA
# Figures du rapport : style commun, experiences internes et match contre Python.
#
# Une figure, un message. R en bleu et Python en orange sur toutes les figures,
# chaque pourcentage avec son intervalle de confiance a 95 %. Pas de titre dans
# l'image : la legende va dans le rapport, sous la figure. Les textes accentues
# sont ecrits en \u pour que les sources restent en ASCII.


COULEUR_R      <- "#0072B2"
COULEUR_PYTHON <- "#D55E00"

# Carte des victoires : brun quand la ligne perd, vert quand elle gagne,
# blanc a 50 %. Distincte du bleu et de l'orange, reserves a R et Python.
DEGRADE_VICTOIRE <- colorRampPalette(c("#8C510A", "#D8B365", "white", "#5AB4AC", "#01665E"))(101)

# Noms affiches, avec leurs accents
NOMS_STRATEGIES <- c(positionnel = "positionnel", absolu = "absolu",
                     mobilite = "mobilit\u00e9", mixte = "mixte")


# Ouvre une figure PNG haute resolution et pose le style commun
ouvrir_figure <- function(fichier, largeur = 7, hauteur = 4.5) {
  png(fichier, width = largeur, height = hauteur, units = "in", res = 200, type = "cairo")
  par(mar = c(4.5, 5, 1, 1), las = 1, mgp = c(3.3, 0.7, 0), tcl = -0.3, bty = "l",
      cex.axis = 0.9, cex.lab = 1)
}


# Nombre ecrit a la francaise : virgule decimale, espace entre les milliers
nombre <- function(x, chiffres = 0) {
  formatC(x, format = "f", digits = chiffres, decimal.mark = ",", big.mark = " ")
}


# Intervalle de confiance a 95 % d'une proportion, methode de Wilson.
# Contrairement a p +- 1,96 sigma, il reste entre 0 et 1 meme a 0 ou 20 sur 20.
intervalle_wilson <- function(succes, n, z = 1.96) {
  p <- succes / n
  centre <- (p + z^2 / (2 * n)) / (1 + z^2 / n)
  marge <- z * sqrt(p * (1 - p) / n + z^2 / (4 * n^2)) / (1 + z^2 / n)
  # pmax et pmin effacent les arrondis du calcul (un -1e-17 a 0 sur 20)
  cbind(bas = pmax(0, centre - marge), haut = pmin(1, centre + marge))
}


# ---------------------------------------------------------------- experiences

# Carte des taux de victoire, ligne contre colonne, avec le total de chaque
# ligne. Message : le classement des strategies et la nettete des ecarts.
# Les strategies sont rangees de la meilleure a la moins bonne.
tracer_tournoi <- function(taux, parties_par_paire, fichier) {
  victoires <- round(taux * parties_par_paire)
  ordre <- order(-rowSums(victoires, na.rm = TRUE))
  victoires <- victoires[ordre, ordre]
  noms <- NOMS_STRATEGIES[rownames(victoires)]
  n <- nrow(victoires)
  total <- rowSums(victoires, na.rm = TRUE)
  sur <- parties_par_paire * (n - 1)

  case <- function(x, y, gagnees, sur_combien) {
    p <- gagnees / sur_combien
    fond <- DEGRADE_VICTOIRE[round(100 * p) + 1]
    encre <- if (abs(p - 0.5) > 0.3) "white" else "black"
    rect(x, y, x + 1, y + 1, col = fond, border = "white", lwd = 2)
    text(x + 0.5, y + 0.6, paste(nombre(100 * p), "%"), col = encre, cex = 1.15, font = 2)
    text(x + 0.5, y + 0.3, paste0(gagnees, "/", sur_combien), col = encre, cex = 0.75)
  }

  ouvrir_figure(fichier, largeur = 7, hauteur = 4.6)
  par(mar = c(0.5, 7.5, 3.5, 0.5))
  plot(NA, xlim = c(0, n + 1.3), ylim = c(0, n), axes = FALSE, xlab = "", ylab = "")
  for (i in 1:n) {
    y <- n - i
    for (j in 1:n) {
      if (i == j) {
        rect(j - 1, y, j, y + 1, col = "grey94", border = "white", lwd = 2)
      } else {
        case(j - 1, y, victoires[i, j], parties_par_paire)
      }
    }
    case(n + 0.3, y, total[i], sur)
  }
  axis(3, at = 1:n - 0.5, labels = noms, tick = FALSE, line = -0.6)
  axis(3, at = n + 0.8, labels = "total", tick = FALSE, line = -0.6, font = 2)
  axis(2, at = n:1 - 0.5, labels = noms, tick = FALSE, line = -0.8)
  mtext("adversaire", side = 3, line = 2, at = n / 2, cex = 0.9)
  dev.off()
}


# Redessine la figure du tournoi a partir des CSV de
# lancer_experiences, sans relancer les calculs.
figures_experiences <- function(dossier = "resultats") {
  sortie <- file.path(dossier, "figures")
  dir.create(sortie, showWarnings = FALSE, recursive = TRUE)

  tournoi <- read.csv(file.path(dossier, "tournoi.csv"))
  taux <- as.matrix(read.csv(file.path(dossier, "taux_victoire.csv"), row.names = 1))
  parties_par_paire <- nrow(tournoi) / choose(nrow(taux), 2)
  tracer_tournoi(taux, parties_par_paire, file.path(sortie, "taux_victoire.png"))

  invisible(list.files(sortie, full.names = TRUE))
}


# --------------------------------------------------------------------- match

# Une ligne par reglage : score de R, intervalle de confiance, profondeur
# moyenne terminee et vitesse de chaque camp. Les coups forces (profondeur 0)
# sont ecartes des moyennes : ils ne demandent aucune recherche. Pour Python,
# une iteration coupee par le temps est retiree de la profondeur annoncee.
synthese_match <- function(parties, coups) {
  coups <- coups[coups$profondeur > 0, ]
  coups$terminee <- coups$profondeur - ifelse(coups$camp == "Python" & coups$interrompu, 1, 0)
  reglages <- unique(parties[, c("experience", "valeur")])

  lignes <- lapply(seq_len(nrow(reglages)), function(k) {
    e <- reglages$experience[k]
    v <- reglages$valeur[k]
    p <- parties[parties$experience == e & parties$valeur == v, ]
    c <- coups[coups$experience == e & coups$valeur == v, ]
    cr <- c[c$camp == "R", ]
    cp <- c[c$camp == "Python", ]
    gagnees <- sum(p$resultat == "victoire R")
    nulles <- sum(p$resultat == "egalite")
    score <- gagnees + nulles / 2
    ic <- intervalle_wilson(score, nrow(p))
    data.frame(experience = e, valeur = v, parties = nrow(p), victoires_r = gagnees,
               nulles = nulles, victoires_python = nrow(p) - gagnees - nulles,
               score_r = score / nrow(p), bas = ic[, "bas"], haut = ic[, "haut"],
               profondeur_r = mean(cr$terminee), profondeur_python = mean(cp$terminee),
               profondeur_python_annoncee = mean(cp$profondeur),
               noeuds_par_s_r = sum(cr$noeuds) / sum(cr$temps),
               noeuds_par_s_python = sum(cp$noeuds) / sum(cp$temps),
               positions_verifiees = sum(p$positions_verifiees), row.names = NULL)
  })
  do.call(rbind, lignes)
}


# Score de R selon le reglage d'une experience, avec intervalle de confiance.
# Message : qui gagne, et si l'ecart est plus grand que le hasard (la barre
# ne touche pas la ligne des 50 %).
tracer_score <- function(synthese, experience, fichier) {
  s <- synthese[synthese$experience == experience, ]
  s <- s[order(s$valeur), ]
  temps <- experience == "temps"
  x <- if (temps) s$valeur else seq_len(nrow(s))

  ouvrir_figure(fichier)
  plot(NA, xlim = if (temps) range(x) * c(0.7, 1.4) else c(0.5, nrow(s) + 0.5),
       ylim = c(0, 110), log = if (temps) "x" else "", axes = FALSE,
       xlab = if (temps) "temps par coup, le m\u00eame pour les deux IA (s, \u00e9chelle log)"
              else "profondeur de recherche des deux IA (demi-coups)",
       ylab = "score de l'IA en R")
  axis(1, at = x, labels = nombre(s$valeur, if (temps) 1 else 0))
  axis(2, at = seq(0, 100, 25), labels = paste(seq(0, 100, 25), "%"))
  abline(h = 50, lty = 2, col = "grey50")
  text(par("usr")[2], 52, "\u00e9galit\u00e9", adj = c(1, 0), col = "grey40", cex = 0.85)

  if (temps) lines(x, 100 * s$score_r, col = COULEUR_R, lwd = 1.5)
  arrows(x, 100 * s$bas, x, 100 * s$haut, angle = 90, code = 3, length = 0.06,
         col = COULEUR_R, lwd = 1.5)
  points(x, 100 * s$score_r, pch = 16, cex = 1.5, col = COULEUR_R)
  text(x, 100 * s$haut + 6, paste(nombre(100 * s$score_r), "%"), cex = 0.85)
  dev.off()
}


# Profondeur moyenne terminee selon le temps par coup, une courbe par IA.
# Message : a temps egal, laquelle cherche le plus loin, et de combien.
tracer_profondeur_atteinte <- function(coups, fichier) {
  c <- coups[coups$experience == "temps" & coups$profondeur > 0, ]
  c$terminee <- c$profondeur - ifelse(c$camp == "Python" & c$interrompu, 1, 0)
  budgets <- sort(unique(c$valeur))
  resume <- function(camp) {
    t(sapply(budgets, function(b) {
      x <- c$terminee[c$camp == camp & c$valeur == b]
      m <- mean(x)
      e <- 1.96 * sd(x) / sqrt(length(x))
      c(m, m - e, m + e)
    }))
  }
  r <- resume("R")
  p <- resume("Python")

  ouvrir_figure(fichier)
  plot(NA, xlim = range(budgets) * c(0.7, 1.6), ylim = c(0, max(r, p) * 1.1), log = "x",
       axes = FALSE, xlab = "temps par coup, le m\u00eame pour les deux IA (s, \u00e9chelle log)",
       ylab = "profondeur moyenne termin\u00e9e (demi-coups)")
  axis(1, at = budgets, labels = nombre(budgets, 1))
  axis(2)
  for (camp in list(list(m = r, couleur = COULEUR_R, nom = "R"),
                    list(m = p, couleur = COULEUR_PYTHON, nom = "Python"))) {
    lines(budgets, camp$m[, 1], col = camp$couleur, lwd = 2)
    arrows(budgets, camp$m[, 2], budgets, camp$m[, 3], angle = 90, code = 3, length = 0.04,
           col = camp$couleur)
    points(budgets, camp$m[, 1], pch = 16, cex = 1.3, col = camp$couleur)
    text(max(budgets) * 1.12, camp$m[length(budgets), 1], camp$nom, adj = 0,
         col = camp$couleur, font = 2)
  }
  dev.off()
}


# Deroulement moyen des parties pour un temps par coup : ecart de coups
# possibles en haut, ecart de pions en bas, vus du cote de R. Message : a quel
# moment l'une des deux IA prend l'avantage, et sous quelle forme.
tracer_deroulement <- function(coups, budget, fichier) {
  c <- coups[coups$experience == "temps" & coups$valeur == budget, ]
  c$tour <- ceiling(c$numero / 2)
  tours <- sort(unique(c$tour))

  panneau <- function(ecart, legende_y, bas_de_page) {
    resume <- t(sapply(tours, function(t) {
      x <- ecart[c$tour == t]
      if (length(x) < 2) return(c(mean(x), NA, NA))
      e <- 1.96 * sd(x) / sqrt(length(x))
      c(mean(x), mean(x) - e, mean(x) + e)
    }))
    garde <- !is.na(resume[, 2])
    limite <- max(abs(resume[garde, 2:3]))
    plot(NA, xlim = range(tours), ylim = c(-limite, limite), xlab = "", ylab = legende_y,
         xaxt = if (bas_de_page) "s" else "n")
    polygon(c(tours[garde], rev(tours[garde])), c(resume[garde, 2], rev(resume[garde, 3])),
            col = "grey85", border = NA)
    abline(h = 0, col = "grey50")
    lines(tours, resume[, 1], lwd = 2, col = "grey15")
    text(min(tours), limite * 0.85, "avantage R", adj = 0, col = COULEUR_R, font = 2, cex = 0.85)
    text(min(tours), -limite * 0.85, "avantage Python", adj = 0, col = COULEUR_PYTHON, font = 2,
         cex = 0.85)
  }

  ouvrir_figure(fichier, hauteur = 6)
  par(mfrow = c(2, 1), mar = c(1.5, 5, 1, 1), oma = c(3, 0, 0, 0))
  panneau(c$mobilite_r - c$mobilite_python, "coups possibles, R moins Python", FALSE)
  panneau(c$pions_r - c$pions_python, "pions, R moins Python", TRUE)
  mtext("tour de jeu (un coup de chaque IA)", side = 1, outer = TRUE, line = 1.5)
  dev.off()
}


# Toutes les figures du match, plus le tableau de synthese, a partir des CSV
# de campagne_match.
figures_match <- function(dossier = "resultats/match", sortie = "resultats/figures",
                          budget_deroulement = 1) {
  dir.create(sortie, showWarnings = FALSE, recursive = TRUE)
  parties <- read.csv(file.path(dossier, "parties.csv"))
  coups <- read.csv(file.path(dossier, "coups.csv"))
  synthese <- synthese_match(parties, coups)
  write.csv(synthese, file.path(dossier, "synthese.csv"), row.names = FALSE)

  if (any(synthese$experience == "profondeur")) {
    tracer_score(synthese, "profondeur", file.path(sortie, "match_profondeur_egale.png"))
  }
  if (any(synthese$experience == "temps")) {
    tracer_score(synthese, "temps", file.path(sortie, "match_temps_egal.png"))
    tracer_profondeur_atteinte(coups, file.path(sortie, "match_profondeur_atteinte.png"))
    if (budget_deroulement %in% coups$valeur[coups$experience == "temps"]) {
      tracer_deroulement(coups, budget_deroulement, file.path(sortie, "match_deroulement.png"))
    }
  }
  invisible(synthese)
}
