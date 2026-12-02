class_name ControlScheme
extends RefCounted
## Les trois façons de jouer, choisies dans le premier menu : clavier ZQSD, clavier à flèches ou souris.
## apply() branche les actions du jeu (move_*, shoot, shield, toggle_view) sur les bonnes touches ;
## la manette marche toujours (stick gauche, A = tirer, B = bouclier, Start = commencer).
##
## Les lettres sont liées à la touche *imprimée* (keycode) et non à sa place sur le clavier :
## sur un AZERTY, Z est bien la touche marquée Z, pas celle qui est à la place du Z d'un QWERTY.

const SCHEMES := [
	{
		"name": "Clavier ZQSD",
		"move": "ZQSD", "fire": "Entrée", "shield": "E",
		"jump": "Z : sauter (voitures !)   Deux fois : s'envoler",
		"jump_short": "Z : sauter  ·  Z Z : s'envoler",
		"keys": {
			"move_up": [KEY_Z], "move_left": [KEY_Q], "move_down": [KEY_S], "move_right": [KEY_D],
			"shoot": [KEY_ENTER, KEY_KP_ENTER], "shield": [KEY_E], "toggle_view": [KEY_P],
		},
	},
	{
		"name": "Clavier flèches",
		"move": "Flèches", "fire": "Espace", "shield": "E",
		"jump": "Flèche haut : sauter (voitures !)   Deux fois : s'envoler",
		"jump_short": "Haut : sauter  ·  Haut Haut : s'envoler",
		"keys": {
			"move_up": [KEY_UP], "move_left": [KEY_LEFT], "move_down": [KEY_DOWN], "move_right": [KEY_RIGHT],
			"shoot": [KEY_SPACE, KEY_J], "shield": [KEY_E], "toggle_view": [KEY_P],
		},
	},
	{
		"name": "Souris",
		"move": "Souris", "fire": "Clic gauche", "shield": "Clic droit",
		"jump": "Souris vers le haut : sauter (voitures !)   La garder en haut : s'envoler",
		"jump_short": "Curseur en haut : sauter  ·  le garder : s'envoler",
		"keys": {"toggle_view": [KEY_P]},
		"mouse": {"shoot": MOUSE_BUTTON_LEFT, "shield": MOUSE_BUTTON_RIGHT},
	},
]

const DEFAULT_INDEX := 1                 ## Les flèches : le mode du jeu avant ce menu (et celui des tests).
const SCHEME_ACTIONS := ["move_up", "move_down", "move_left", "move_right", "shoot", "shield", "toggle_view"]

static var chosen := false               ## Vrai une fois le choix fait : le menu ne revient pas quand on rejoue.
static var index := DEFAULT_INDEX


static func current() -> Dictionary:
	return SCHEMES[index]


static func is_mouse() -> bool:
	return current().has("mouse")


## Une ligne qui résume les commandes, pour le menu.
static func summary(i: int) -> String:
	var s: Dictionary = SCHEMES[i]
	return "%s : voler     %s : tirer     %s : bouclier     P : vue 2D / 3D" % [s["move"], s["fire"], s["shield"]]


## Le texte de l'écran titre, avec les commandes du mode choisi.
static func title_help() -> String:
	var s := current()
	return "%s : voler     %s : lancer un sort\n" % [s["move"], s["fire"]] \
			+ "Maintenir %s : sort chargé     P : vue 3D / 2D     O : options\n" % s["fire"] \
			+ "%s : activer le bouclier, quand on en a un\n" % s["shield"] \
			+ "Près du sol, elle atterrit et court.\n" + s["jump"]


static func shield_key() -> String:
	return current()["shield"]


static func jump_hint() -> String:
	return "Elle court !  " + current()["jump"]


## La même chose en une courte ligne (HUD-02 : les messages du HUD ne doivent plus recouvrir l'écran).
static func short_jump_hint() -> String:
	return current()["jump_short"]


## À appeler au lancement du jeu (et à chaque rechargement de la scène) : actions fixes, puis le mode en cours.
static func setup() -> void:
	_bind("start", [KEY_ENTER, KEY_KP_ENTER], -1, 0.0, JOY_BUTTON_START)
	_bind("quit", [KEY_ESCAPE], -1, 0.0, JOY_BUTTON_BACK)       # Échap : pause en partie, quitter dans les menus
	# Les menus se parcourent avec les flèches ou Z / S, quel que soit le mode de jeu choisi.
	_bind("menu_up", [KEY_UP, KEY_Z], JOY_AXIS_LEFT_Y, -1.0)
	_bind("menu_down", [KEY_DOWN, KEY_S], JOY_AXIS_LEFT_Y, 1.0)
	_bind("menu_left", [KEY_LEFT, KEY_Q], JOY_AXIS_LEFT_X, -1.0)     # changer une valeur dans l'écran d'options
	_bind("menu_right", [KEY_RIGHT, KEY_D], JOY_AXIS_LEFT_X, 1.0)
	_bind("options", [KEY_O], -1, 0.0, JOY_BUTTON_Y)                # ouvre les options depuis l'écran titre
	_bind("menu_left", [KEY_LEFT, KEY_Q], JOY_AXIS_LEFT_X, -1.0)     # changer une valeur dans l'écran d'options
	_bind("menu_right", [KEY_RIGHT, KEY_D], JOY_AXIS_LEFT_X, 1.0)
	_bind("options", [KEY_O], -1, 0.0, JOY_BUTTON_Y)                # ouvre les options depuis l'écran titre
	apply(index)


static func apply(new_index: int) -> void:
	index = new_index
	var s := current()
	var keys: Dictionary = s["keys"]
	var mouse: Dictionary = s.get("mouse", {})
	_bind("move_up", keys.get("move_up", []), JOY_AXIS_LEFT_Y, -1.0)
	_bind("move_down", keys.get("move_down", []), JOY_AXIS_LEFT_Y, 1.0)
	_bind("move_left", keys.get("move_left", []), JOY_AXIS_LEFT_X, -1.0)
	_bind("move_right", keys.get("move_right", []), JOY_AXIS_LEFT_X, 1.0)
	_bind("shoot", keys.get("shoot", []), -1, 0.0, JOY_BUTTON_A, mouse.get("shoot", -1))
	_bind("shield", keys.get("shield", []), -1, 0.0, JOY_BUTTON_B, mouse.get("shield", -1))
	_bind("toggle_view", keys.get("toggle_view", []))


## Remplace les touches d'une action (la crée au besoin).
static func _bind(action: String, keys: Array, axis := -1, axis_value := 0.0, button := -1, mouse_button := -1) -> void:
	if InputMap.has_action(action):
		InputMap.action_erase_events(action)
	else:
		InputMap.add_action(action, 0.3)
	for key in keys:
		var ev := InputEventKey.new()
		ev.keycode = key
		InputMap.action_add_event(action, ev)
	if axis >= 0:
		var motion := InputEventJoypadMotion.new()
		motion.axis = axis
		motion.axis_value = axis_value
		InputMap.action_add_event(action, motion)
	if button >= 0:
		var pad := InputEventJoypadButton.new()
		pad.button_index = button
		InputMap.action_add_event(action, pad)
	if mouse_button >= 0:
		var click := InputEventMouseButton.new()
		click.button_index = mouse_button
		InputMap.action_add_event(action, click)
