class_name UiStyle
extends RefCounted
## Les couleurs communes du menu et du HUD, pour que tout ait la même allure.
## Elles reprennent le wax de la sorcière (shaders/wax.gdshader) et les couleurs déjà utilisées dans le jeu.
## Règle : on peut AJOUTER des constantes (avec un commentaire), jamais changer ou retirer celles qui existent.

# Texte
const TEXT := Color(1.0, 0.95, 0.85)           ## Crème : texte normal.
const TEXT_DIM := Color(0.75, 0.7, 0.85)       ## Violet pâle : texte secondaire, choix non sélectionné.
const OUTLINE := Color(0.05, 0.02, 0.1)        ## Contour sombre autour de tout texte posé sur la ville.
const ACCENT := Color(1.0, 0.7, 0.3)           ## Orange : titre, choix sélectionné.

# Fonds
const PANEL := Color(0.03, 0.01, 0.08, 0.55)   ## Voile sombre translucide derrière les textes.

# Les couleurs du wax de la sorcière
const WAX_BASE := Color(0.04, 0.30, 0.40)      ## Bleu-vert profond.
const WAX_ORANGE := Color(0.95, 0.55, 0.08)
const WAX_YELLOW := Color(0.98, 0.84, 0.25)
const WAX_RED := Color(0.82, 0.10, 0.14)

# Jauges
const CHARGE := Color(1.0, 0.35, 0.9)          ## Sort chargé (rose magique).
const BOSS := Color(0.3, 0.85, 1.0)            ## Barre du boss (bleu esprit).

# Ajouts pour le HUD de jeu (scripts/hud*.gd)
const HUD_PLATE := Color(0.045, 0.03, 0.11, 0.82)  ## Plaque nuit derrière les éléments du HUD : plus opaque que PANEL, pour rester lisible sur les façades claires.
const HUD_STITCH := Color(1.0, 0.95, 0.85, 0.5)    ## Fil crème des coutures pointillées (comme sur les tissus appliqués).
const DANGER := Color(1.0, 0.35, 0.3)              ## Dernière vie, vie perdue.
# Pan-africain, comme le drapeau du Bénin (valeurs de Wikipédia, « Flag of Benin »). Servent de filet décoratif, jamais de drapeau.
const BENIN_GREEN := Color(0.0, 0.533, 0.314)      ## #008850
const BENIN_YELLOW := Color(0.988, 0.824, 0.059)   ## #FCD20F
const BENIN_RED := Color(0.914, 0.035, 0.161)      ## #E90929

# Ajouts pour le menu (scripts/menu*.gd)
const MENU_EARTH := Color(0.115, 0.06, 0.08, 0.86) ## Terre sombre du cadre : les bas-reliefs d'Abomey sont faits de terre de termitière et de pigments.
const MENU_EARTH_EDGE := Color(0.62, 0.38, 0.16)   ## Ocre du liseré du cadre.
const MENU_GOLD := Color(0.85, 0.62, 0.18)         ## Or du chapeau de la sorcière, pour les filets et les rebords.
const MENU_DEFEAT := Color(1.0, 0.45, 0.4)         ## Titre « GAME OVER » : un rouge doux, lisible sur fond sombre.
const MENU_CHIP := Color(0.02, 0.01, 0.06, 0.62)   ## Fond des petites étiquettes de commandes.
