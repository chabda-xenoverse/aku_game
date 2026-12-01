class_name ScreenMode
extends RefCounted
## Taille de l'écran : grande fenêtre, plein écran ou mini fenêtre (voir GameConfig.SCREEN_MODES).
## Le menu du démarrage appelle apply() ; le choix reste valable quand on rejoue.

static var chosen := false   ## Vrai une fois le choix fait : le menu ne revient pas quand on rejoue.


## Texte d'une ligne du menu, avec la taille réellement obtenue.
static func label(index: int) -> String:
	var mode: Dictionary = GameConfig.SCREEN_MODES[index]
	var size: Vector2i = mode["size"]
	if size == Vector2i.ZERO:
		return mode["name"]
	size = fit(size)
	return "%s  (%d × %d)" % [mode["name"], size.x, size.y]


static func apply(index: int) -> void:
	var size: Vector2i = GameConfig.SCREEN_MODES[index]["size"]
	if size == Vector2i.ZERO:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	size = fit(size)
	DisplayServer.window_set_size(size)
	# On recentre la fenêtre (le compositeur Wayland peut l'ignorer : tant pis).
	var area := _usable_area()
	if area.size.x > 0:
		DisplayServer.window_set_position(area.position + (area.size - size) / 2)


## Réduit la taille demandée pour que la fenêtre (bordure et barre de titre comprises) tienne dans l'écran.
static func fit(size: Vector2i) -> Vector2i:
	var area := _usable_area()
	if area.size.x <= 0 or area.size.y <= 0:   # pas d'écran (mode sans fenêtre pour les tests)
		return size
	var border := DisplayServer.window_get_size_with_decorations() - DisplayServer.window_get_size()
	var room := area.size - border
	return Vector2i(mini(size.x, room.x), mini(size.y, room.y))


static func _usable_area() -> Rect2i:
	return DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
