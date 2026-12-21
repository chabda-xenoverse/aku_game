class_name GameConfig
extends RefCounted
## Tous les réglages du jeu au même endroit (tailles, vitesses, cadences),
## comme GameConfig.hpp dans le R-Type. Les unités sont des mètres Godot.
##
## Repère : la sorcière vole dans le plan z = 0, vers le fond (-Z).
## La caméra est derrière elle (z positif). Les esprits arrivent du fond.

# Commandes à la souris : la sorcière file vers le curseur. Les distances sont en part de la hauteur de la fenêtre.
const MOUSE_RAMP := 0.15                ## À cette distance du curseur (ou plus), elle va à pleine vitesse ; plus près, elle ralentit.
const MOUSE_DEADZONE := 0.012           ## Tout près du curseur, elle ne bouge plus (pas de tremblement).
const MOUSE_UP := 0.5                   ## À pied, curseur plus haut que ça (0 à 1, en « pleine vitesse ») : elle saute, et s'envole si on le garde.

const END_LOCK_TIME := 1.5               ## Après un Game Over ou une victoire, Entrée ne rejoue qu'au bout de ce délai (elle peut servir à tirer).

# Écran, choisi dans le menu du démarrage : (nom, taille de la fenêtre ; Vector2i.ZERO = plein écran).
# Une fenêtre plus grande que l'écran est réduite pour tenir dedans.
const SCREEN_MODES := [
	{"name": "Grande fenêtre", "size": Vector2i(1800, 1200)},
	{"name": "Plein écran", "size": Vector2i.ZERO},
	{"name": "Mini fenêtre", "size": Vector2i(960, 540)},
]

# Caméra (derrière la sorcière, elle la suit en partie).
const CAMERA_Z := 4.8
const CAMERA_HEIGHT := 1.7
const CAMERA_FOV := 70.0
const CAMERA_FOLLOW := 0.6              ## Part du déplacement de la sorcière que la caméra suit.

# Vue de côté (touche P), façon R-Type : la caméra passe sur le côté, les esprits
# arrivent de la droite (le -Z du jeu devient la droite de l'écran).
const SIDE_CAMERA := Vector3(22.0, 1.0, -6.0)
const SIDE_LOOK := Vector3(0.0, -0.8, -6.0)
const SIDE_FOV := 28.0
const SIDE_Z_RANGE := Vector2(-9.0, 2.5)   ## Zone de vol en profondeur (min, max) : l'écran en 2D.
const SIDE_VIEW_FAR_Z := -15.0              ## Au-delà (hors écran à droite), les esprits ne tirent pas.
const SIDE_SPAWN_Z := -45.0                 ## Apparition juste hors écran, pour que ça arrive vite.
const SIDE_HOVER_Z := -11.0                 ## Les esprits "hover" s'arrêtent ici en vue de côté.
const SIDE_BOSS_HOVER_Z := -12.0
const VIEW_BLEND_SPEED := 2.5               ## Vitesse du changement de vue (1 / seconde).

# Secousse de la caméra (explosions, coups reçus, sort chargé).
const SHAKE_DECAY := 1.8                ## Force perdue par seconde (la secousse s'éteint en moins d'une seconde).
const SHAKE_OFFSET := 0.45              ## Décalage maximum de la caméra, en mètres.
const SHAKE_ROLL := 0.05                ## Roulis maximum, en radians.

# Zone de vol de la sorcière, dans le plan z = 0.
const PLAY_MIN := Vector2(-9.0, -4.0)
const PLAY_MAX := Vector2(9.0, 4.2)
const GROUND_Y := -6.0

# Atterrissage et course : près du sol, la sorcière descend et court. Deux appuis rapides
# sur la flèche du haut la font décoller.
const LAND_TRIGGER_Y := -3.3            ## En vol, à cette hauteur ou moins, elle atterrit.
const RUN_HEIGHT := 0.9                 ## Hauteur de son centre au-dessus du sol quand elle court (1,72 m sans chapeau).
const RUN_Y := GROUND_Y + RUN_HEIGHT
const LAND_SPEED := 9.0                 ## Vitesse de descente (mètres par seconde).
const TAKEOFF_SPEED := 12.0             ## Vitesse de montée au décollage.
const TAKEOFF_Y := -2.0                 ## Hauteur où le décollage rend la main au vol libre.
const RUN_SPEED_FACTOR := 0.85          ## À pied, elle va un peu moins vite qu'en vol.
const DOUBLE_TAP_TIME := 0.35           ## Délai max entre les deux appuis pour décoller.

# Saut (à pied) : un appui sur la flèche du haut. Assez haut pour passer par-dessus une voiture (1,6 m).
const JUMP_HEIGHT := 2.6                ## Hauteur du saut, en mètres.
const JUMP_TIME := 0.8                  ## Durée en l'air, en secondes.

# Obstacles : ils ne gênent que ce qui est près du sol.
const PLAYER_BODY_RADIUS := 0.4         ## Largeur de la sorcière pour les obstacles (elle mesure 1,9 m de haut).
const OBSTACLE_ZONE := 2.0              ## Poteaux et troncs ne comptent que sous cette hauteur : en vol, on passe au-dessus.

# Vitesse de vol : la ville défile vers la caméra.
const SCROLL_SPEED := 18.0

# Sorcière.
const PLAYER_START := Vector3(0.0, 0.5, 0.0)
const PLAYER_SPEED := 10.0
const PLAYER_RADIUS := 0.6
const PLAYER_LIVES := 3
const PLAYER_INVINCIBLE_TIME := 2.0     ## Secondes d'invincibilité après un coup.
const PLAYER_FIRE_COOLDOWN := 0.18      ## Secondes entre deux sorts.
const CHARGE_TIME := 1.0                ## Secondes à maintenir pour un sort chargé.
const RETICLE_DISTANCE := 30.0          ## Distance du viseur devant la sorcière.

# Sorts de la sorcière (ils partent vers le fond).
const SHOT_SPEED := 80.0
const SHOT_RADIUS := 0.35
const SHOT_RANGE := 170.0
const CHARGED_SHOT_SPEED := 55.0
const CHARGED_SHOT_RADIUS := 1.4
const CHARGED_SHOT_DAMAGE := 5          ## Traverse les esprits.

# Bonus lâchés par les esprits. Force, boules, vitesse et cadence se cumulent jusqu'à MAX_POWER.
const MAX_POWER := 4                    ## Niveau maximum de chaque bonus cumulable.
const MAX_LIVES := 5
const BONUS_DROP_SPEED := 11.0          ## Les bonus dérivent vers la sorcière (+Z).
const BONUS_PICKUP_RADIUS := 1.4        ## Distance de ramassage (en plus du rayon de la sorcière).
const SHIELD_TIME := 6.0                ## Secondes d'invincibilité du bouclier.
const SPEED_PER_LEVEL := 0.15           ## +15 % de vitesse de vol par niveau.
const CADENCE_PER_LEVEL := 0.25         ## +25 % de cadence de tir par niveau.
const SHOT_SPREAD_ANGLE := 0.07         ## Écart (radians) entre deux boules de l'éventail.
const SHOT_SPREAD_OFFSET := 0.45        ## Écart (mètres) entre deux boules au départ.
const BOSS_POWER_SCALE := 0.3           ## Le boss gagne 30 % de vie par niveau de bonus de la sorcière.

# Esprits.
const SPIRIT_SPEED := 22.0             ## Vitesse d'approche vers la caméra.
const SPIRIT_RADIUS := 1.5
const SINE_AMPLITUDE := 4.0             ## Largeur de la vague.
const SINE_FREQUENCY := 0.4             ## Vagues par seconde.
const ZIGZAG_AMPLITUDE := 3.0
const SPIRAL_RADIUS := 3.0
const HOVER_Z := -32.0                  ## Les esprits "hover" s'arrêtent à cette distance…
const HOVER_TIME := 5.0                 ## …pendant ce temps, puis foncent.
const FIRE_ZONE := Vector2(-95.0, -14.0) ## Les esprits ne tirent qu'entre ces profondeurs.
const ENEMY_SHOT_SPEED := 30.0
const ENEMY_SHOT_RADIUS := 0.45
const SHOT_CANCEL_MARGIN := 0.7         ## Marge pour qu'un sort annule facilement une boule d'esprit.

# Boss : un par niveau, lancé par sa dernière vague (CONT-02). Chaque ville a le sien (nom, vie, score,
# taille), choisi par le champ "boss" de cette vague ; voir game.gd : BOSS_CLASSES et boss_*.gd pour l'algorithme.
const BOSS_HOVER_Z := -26.0
const BOSS_ENTER_SPEED := 25.0
const BOSS_DODGE_SPEED := 14.0          ## Vitesse de l'écart (et du retour), en m/s (CONT-04).
const BOSS_DODGE_DISTANCE := 3.5        ## Distance maximum de l'écart, en mètres.
const BOSS_DODGE_TIME := 0.4            ## Durée de l'écart avant de revenir à sa place, en secondes.
const BOSS_DATA := {
	"cotonou": {"name": "L'Esprit du Lac Nokoué", "health": 60, "score": 2000, "scale": 3.0},
	"porto_novo": {"name": "L'Esprit du Lagon", "health": 70, "score": 2200, "scale": 2.8},
	"parakou": {"name": "L'Esprit du Carrefour", "health": 85, "score": 2400, "scale": 3.0},
	"ouidah": {"name": "L'Esprit du Phare", "health": 95, "score": 2600, "scale": 3.1},
	"abomey": {"name": "L'Esprit du Palais", "health": 100, "score": 2900, "scale": 3.2},
}

# FUREUR (CONT-05) : un boss lâche ce bonus à intervalles de vie réguliers (BASE_COUNT pour le premier,
# ×2 par boss suivant, voir boss_ordinal) ; le ramasser double les dégâts du sort ×10 pendant DURATION secondes.
const FUREUR_BASE_COUNT := 3
const FUREUR_DAMAGE_MULT := 10.0
const FUREUR_DURATION := 10.0
const BOSS_ORDER := ["cotonou", "porto_novo", "parakou", "ouidah", "abomey"]

## Le rang du boss dans la campagne (1 pour Cotonou, jusqu'à 5 pour Abomey) : sert à faire doubler le
## nombre de FUREUR lâchées à chaque boss suivant.
static func boss_ordinal(kind: String) -> int:
	return maxi(BOSS_ORDER.find(kind), 0) + 1

# Phase 2 des boss (CONT-05) : sous les deux tiers de sa vie, un boss s'enrage pour de bon (pas de retour en
# arrière) — ses cadences doublent et il tire en plus des missiles qui suivent la sorcière.
const PHASE2_HEALTH_RATIO := 2.0 / 3.0
const PHASE2_STAT_MULT := 2.0
const PHASE2_MISSILE_INTERVAL := 2.5
const MISSILE_SPEED := 18.0             ## Plus lent qu'une boule normale (ENEMY_SHOT_SPEED) : il faut l'éviter, pas juste la croiser.
const MISSILE_RADIUS := 0.6
const MISSILE_TURN_RATE := 1.2          ## Radians par seconde qu'il peut corriger sa trajectoire vers la sorcière.

# Apparition et disparition des entités.
const SPAWN_Z := -130.0
const WAVE_SPACING := 9.0               ## Écart entre les esprits d'une colonne (en profondeur).
const ROW_SPACING := 3.5                ## Écart entre les esprits d'une ligne (côte à côte).
const DESPAWN_Z := 14.0                 ## Derrière la caméra : l'entité disparaît.

# Difficulté croissante (CONT-03) : à chaque niveau, la vie de tous les ennemis (esprits et boss) double par
# rapport au niveau précédent, pour qu'il faille deux fois plus d'effort pour le vaincre. Voir level_health_scale.
const LEVEL_DIFFICULTY_MULT := 2.0

# Campagne : fichiers de niveaux, dans l'ordre. Cotonou (1 et 2), puis Porto-Novo, Parakou, Ouidah et Abomey
# (CONT-01/02) : chacun a sa ville (City.THEMES) et son boss (BOSS_DATA).
const LEVELS := [
	"res://levels/level1.json", "res://levels/level2.json", "res://levels/level3.json",
	"res://levels/level4.json", "res://levels/level5.json", "res://levels/level6.json",
]


## Le multiplicateur de vie des ennemis pour ce niveau (0 = niveau 1, sans multiplicateur) : LEVEL_DIFFICULTY_MULT
## à la puissance de l'index, donc ×1, ×2, ×4, ×8, ×16, ×32 du niveau 1 au niveau 6 (CONT-03).
static func level_health_scale(level_index: int) -> float:
	return pow(LEVEL_DIFFICULTY_MULT, level_index)

# --- Le toucher (lot 2 : JEU-01, JEU-02, FX-01 à FX-03, HUD-03 à HUD-06) ------------------------------
# Inertie de la sorcière (JEU-01) : elle accélère et s'arrête en une fraction de seconde au lieu d'être instantanée.
const ACCEL := 70.0                     ## Accélération (m/s²) : 10 m/s atteints en ≈ 0,14 s.
const DECEL := 90.0                     ## Freinage (m/s²) : arrêt en ≈ 0,11 s.
const JUMP_BUFFER_TIME := 0.1           ## Un appui sur « haut » juste avant de toucher le sol déclenche quand même le saut.
const LAND_DELAY := 0.15                ## Il faut rester sous le seuil d'atterrissage ce temps-là pour atterrir (pas d'atterrissage par accident).
const LAND_WARNING_MARGIN := 0.8        ## Au-dessus du seuil de cette marge, l'ombre au sol clignote pour prévenir.

# Caméra dynamique (JEU-02).
const FOV_CHARGE := 3.0                 ## Degrés de champ en plus quand le sort chargé est prêt.
const FOV_CHARGED_SHOT := 5.0           ## Coup de champ à la sortie d'un sort chargé.
const FOV_SPEED_PER_LEVEL := 0.75       ## Degrés par niveau du bonus Vitesse.
const FOV_RETURN := 8.0                 ## Vitesse de retour du champ (exponentielle).
const CAMERA_ROLL_FOLLOW := 0.12        ## Part du roulis de la sorcière que la caméra reprend.
const CAMERA_LOOK_AHEAD := 0.05         ## Mètres de regard en avance par m/s de vitesse latérale.
const SHAKE_NOISE_FREQUENCY := 18.0     ## Fréquence du bruit de la secousse (Hz).
const SHAKE_PUSH := 0.35                ## Poussée de la caméra dans le sens du coup reçu (mètres).

# Hit-stop et ralenti (FX-03).
const HITSTOP_ENABLED := true
const HITSTOP_MAX := 0.12               ## Jamais plus de 120 ms d'arrêt d'un coup.
const HITSTOP_SCALE := 0.05             ## Échelle de temps pendant le hit-stop.
const HITSTOP_KILL := 0.05              ## Mort d'un esprit rouge.
const HITSTOP_CHARGED := 0.07           ## Sort chargé qui touche.
const HITSTOP_HURT := 0.09              ## Vie perdue.
const SLOWMO_DEATH_SCALE := 0.35        ## Ralenti de la mort (et de la dernière explosion du boss).
const SLOWMO_DEATH_TIME := 0.8          ## … pendant ce temps (en secondes réelles).

# Dégâts à l'écran (FX-02) et vie faible (HUD-04).
const HURT_FADE_TIME := 0.45            ## Les bords rouges s'éteignent en ce temps.
const HURT_ABERRATION_BOOST := 3.0      ## L'aberration chromatique est multipliée par ça …
const HURT_ABERRATION_TIME := 0.15      ## … pendant ce temps.
const HURT_FLASH := 0.25                ## Éclair blanc (opacité), 40 ms.
const LOW_LIFE_VIGNETTE := Vector2(0.12, 0.25)   ## Bords rouges de la vie faible : minimum et maximum, à 1 Hz.
const DEATH_DESATURATE_TIME := 0.8      ## La mort grise l'image en ce temps.

# Vitesse (FX-01).
const SPEED_LINES := 40                 ## Nombre de traits de vitesse.
const SPEED_LINES_SPEED := 1.6          ## Ils défilent à SCROLL_SPEED fois ça.
const TRAIL_POINTS := 24                ## Segments de la traînée du balai.
const TRAIL_TIME := 0.5                 ## Durée de vie de la traînée (secondes).

# Retours d'information (HUD-03, JEU-03, JEU-04, HUD-06).
const POPUP_POOL := 12                  ## Scores flottants simultanés au maximum.
const CLASH_SCORE := 10                 ## Points quand un sort annule une boule d'esprit.
const AIM_LOCK_MARGIN := 0.8            ## Marge (m) autour d'un ennemi pour que le viseur « verrouille ».
const AIM_ASSIST_RATE := 5.0            ## Visée assistée : degrés par seconde dont un sort se courbe vers l'ennemi.
const AIM_ASSIST_REACH := 1.5           ## … si l'ennemi est à moins de ça (m) du tracé.
const THREAT_TIME := 0.8                ## Un tir ennemi qui touchera dans moins de ce temps est signalé au bord de l'écran.
const THREAT_MAX := 6                   ## Chevrons de danger au maximum.
const DANGER_RANGE := 12.0              ## Un esprit plus près que ça : arc de danger autour du viseur.

# --- Pause, options, menus, bilans (lot 3) ----------------------------------------------------------------
const RECAP_TIME := 2.5                 ## Le bilan de fin de niveau reste affiché ce temps-là (HUD-07) …
const SWEEP_TIME := 0.5                 ## … puis une bande de wax traverse l'écran pendant ce temps.
const PERFECT_BONUS := 1000             ## Points si on termine un niveau sans coup reçu.

# --- La sorcière (lot 4) ----------------------------------------------------------------------------------
const RUN_CAMERA_LIFT := -0.5           ## À pied, la caméra change de hauteur de ça (mètres) : plus BAS, pour que les pieds ne soient plus coupés par le bas de l'écran (SOR-07).
const RUN_LOOK_DROP := 0.0              ## … et son point de visée descend de ça (0 : inutile). Le rapport proposait +0,6 m (plus haut) et un regard 0,5 m plus bas : mesuré, cela éloigne encore les pieds du cadre.
