class_name Settings
extends RefCounted
## Les réglages du joueur (secousse, flashs, qualité, taille du HUD…), gardés dans `user://aku_settings.cfg`.
## Comme `ControlScheme`, tout est statique : n'importe quel script lit `Settings.shake` ou `Settings.quality`.
##
## Règles :
##  - `ensure_loaded()` lit le fichier une seule fois ; il ne lit RIEN en mode sans fenêtre (`--headless`, tests) ni en
##    mode capture (`--autoplay`) : les valeurs par défaut s'appliquent, aucun test ne dépend d'un fichier présent
##    sur la machine. `use_defaults()` remet tout à zéro à la main.
##  - `save()` écrit le fichier ; l'écran « Options » l'appelle à chaque changement.
##  - Les chemins sont paramétrables (`load_from`, `save_to`) pour tester l'aller-retour sans toucher au vrai fichier.

const PATH := "user://aku_settings.cfg"
const SECTION := "reglages"

const QUALITY_LOW := 1      ## Sans post-traitement (vignette, aberration, flou radial) ni ombres.
const QUALITY_NORMAL := 2   ## Le réglage par défaut : post-traitement actif.
const QUALITY_HIGH := 3     ## Plus : ombres des lumières directionnelles et anticrénelage 2×.

const HUD_SCALES := [100, 125, 150]      ## Tailles possibles de l'interface, en %.

static var shake := 100                  ## Secousse de la caméra, en % (0 à 100).
static var reduce_flashes := false       ## Moins de flashs : énergie des éclairs divisée, pas de flash blanc plein écran.
static var reduce_motion := false        ## Moins de mouvements : pas de flou radial, pas de lignes de vitesse, pas de ralenti, pas de roulis.
static var quality := QUALITY_NORMAL     ## 1 bas, 2 normal, 3 haut.
static var hud_scale := 100              ## Taille de l'interface, en % (100, 125 ou 150).
static var high_contrast := false        ## Plaques opaques et contour blanc sur les tirs ennemis.
static var aim_assist := false           ## Visée assistée : les sorts se courbent un peu vers l'ennemi le plus proche.
static var game_speed := 100             ## Vitesse du jeu, en % (80 à 100).
static var vibration := true             ## Vibration de la manette quand on perd une vie.
static var sfx_volume := 100             ## Volume des effets sonores, en % (0 à 100).
static var seen_tips: Array = []         ## Conseils déjà montrés (une seule fois par installation).

static var _loaded := false


## Les valeurs d'origine. Les tests (et le mode capture) partent de là.
static func use_defaults() -> void:
	shake = 100
	reduce_flashes = false
	reduce_motion = false
	quality = QUALITY_NORMAL
	hud_scale = 100
	high_contrast = false
	aim_assist = false
	game_speed = 100
	vibration = true
	sfx_volume = 100
	seen_tips = []
	_loaded = true


## Lit le fichier une fois, sauf sans fenêtre (tests) : voir plus haut.
static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if DisplayServer.get_name() == "headless":
		return
	load_from(PATH)


## Lit un fichier de réglages. Une valeur absente ou hors limites est remplacée par sa valeur par défaut.
## Renvoie faux si le fichier n'existe pas ou est illisible (les valeurs par défaut sont alors appliquées).
static func load_from(path: String) -> bool:
	use_defaults()
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return false
	shake = clampi(int(cfg.get_value(SECTION, "shake", shake)), 0, 100)
	reduce_flashes = bool(cfg.get_value(SECTION, "reduce_flashes", reduce_flashes))
	reduce_motion = bool(cfg.get_value(SECTION, "reduce_motion", reduce_motion))
	quality = clampi(int(cfg.get_value(SECTION, "quality", quality)), QUALITY_LOW, QUALITY_HIGH)
	var wanted_scale := int(cfg.get_value(SECTION, "hud_scale", hud_scale))
	hud_scale = wanted_scale if HUD_SCALES.has(wanted_scale) else 100
	high_contrast = bool(cfg.get_value(SECTION, "high_contrast", high_contrast))
	aim_assist = bool(cfg.get_value(SECTION, "aim_assist", aim_assist))
	game_speed = clampi(int(cfg.get_value(SECTION, "game_speed", game_speed)), 80, 100)
	vibration = bool(cfg.get_value(SECTION, "vibration", vibration))
	sfx_volume = clampi(int(cfg.get_value(SECTION, "sfx_volume", sfx_volume)), 0, 100)
	var tips = cfg.get_value(SECTION, "seen_tips", [])
	seen_tips = (tips as Array).duplicate() if tips is Array else []
	return true


## Écrit les réglages dans le fichier. Renvoie faux si l'écriture échoue.
static func save_to(path: String) -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "shake", shake)
	cfg.set_value(SECTION, "reduce_flashes", reduce_flashes)
	cfg.set_value(SECTION, "reduce_motion", reduce_motion)
	cfg.set_value(SECTION, "quality", quality)
	cfg.set_value(SECTION, "hud_scale", hud_scale)
	cfg.set_value(SECTION, "high_contrast", high_contrast)
	cfg.set_value(SECTION, "aim_assist", aim_assist)
	cfg.set_value(SECTION, "game_speed", game_speed)
	cfg.set_value(SECTION, "vibration", vibration)
	cfg.set_value(SECTION, "sfx_volume", sfx_volume)
	cfg.set_value(SECTION, "seen_tips", seen_tips)
	return cfg.save(path) == OK


## Enregistre dans le vrai fichier (sans fenêtre, on n'écrit rien : les tests ne laissent aucune trace).
static func save() -> void:
	if DisplayServer.get_name() == "headless":
		return
	save_to(PATH)


## Le conseil a-t-il déjà été montré ?
static func has_seen(tip: String) -> bool:
	return seen_tips.has(tip)


## Note qu'un conseil a été montré, et le garde.
static func mark_seen(tip: String) -> void:
	if not seen_tips.has(tip):
		seen_tips.append(tip)
		save()


## Le facteur de secousse (0 à 1).
static func shake_factor() -> float:
	return shake / 100.0


## Le facteur de vitesse du jeu (0,8 à 1).
static func speed_factor() -> float:
	return game_speed / 100.0
