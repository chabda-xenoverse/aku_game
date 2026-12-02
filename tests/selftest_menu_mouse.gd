extends SceneTree
## Test de la souris dans les menus (MEN-03) : survoler une ligne la choisit, un clic gauche la valide, un clic droit ou à côté
## ne fait rien, cliquer l'invite du titre lance la partie ; le flux COMMANDES → TAILLE DE L'ÉCRAN → TITRE est le même qu'au clavier.
## Les événements sont de vrais événements de souris envoyés par `Input.parse_input_event`. Lancer :
##   godot-4 --headless --path . --script res://tests/selftest_menu_mouse.gd
## La dernière ligne doit être « OK ».

var game
var failed := false


func _initialize() -> void:
	ControlScheme.chosen = false
	ScreenMode.chosen = false
	Settings.use_defaults()
	_run()


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "ÉCHEC ") + what)
	if not ok:
		failed = true


## Position d'écran (pixels de la fenêtre) du centre d'un contrôle du menu : l'interface est mise à l'échelle (stretch).
func _screen_center(c: Control) -> Vector2:
	return root.get_final_transform() * c.get_global_rect().get_center()


func _move_to(pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	Input.parse_input_event(ev)
	await process_frame
	await process_frame


func _click(pos: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	await _move_to(pos)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.position = pos
		ev.global_position = pos
		ev.button_index = button
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await process_frame
	await process_frame
	await process_frame


func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	for i in 8:
		await process_frame
	_check(game.state == game.State.CONTROLS, "le jeu démarre sur le menu des commandes")
	var rows: Array = game.menu._rows
	_check(rows.size() >= 3 and rows[1].panel.visible, "les lignes du menu sont là")

	# --- Survol ---------------------------------------------------------------------------------------
	await _move_to(_screen_center(rows[1].panel))
	_check(game._choice == 1 and game.menu.selected == 1, "survoler la 2ᵉ ligne la choisit (choix %d, marqueur %d)" % [game._choice, game.menu.selected])
	await _move_to(_screen_center(rows[0].panel))
	_check(game._choice == 0, "survoler la 1ʳᵉ la choisit à son tour")

	# --- Clic droit et clic à côté : rien ---------------------------------------------------------------
	await _click(_screen_center(rows[1].panel), MOUSE_BUTTON_RIGHT)
	_check(game.state == game.State.CONTROLS, "un clic droit ne valide pas")
	await _click(Vector2(5.0, 300.0))
	_check(game.state == game.State.CONTROLS, "un clic à côté des lignes ne valide pas")

	# --- Clic gauche sur la 3ᵉ ligne : valide « Souris » --------------------------------------------------------
	await _click(_screen_center(rows[2].panel))
	_check(game.state == game.State.SCREEN and ControlScheme.index == 2 and ControlScheme.chosen, "clic gauche sur la 3ᵉ ligne : mode « Souris » retenu, menu de l'écran")
	_check(game._choice == 0, "le menu de l'écran repart de la première ligne")
	rows = game.menu._rows
	await _click(_screen_center(rows[2].panel))
	_check(game.state == game.State.TITLE and ScreenMode.chosen, "clic sur « Mini fenêtre » : l'écran titre apparaît")
	_check(game.menu.screen == "title", "l'écran titre du menu est affiché")

	# --- L'invite du titre -------------------------------------------------------------------------------------
	await _click(_screen_center(game.menu._prompt))
	_check(game.state == game.State.PLAYING, "clic sur « Entrée pour commencer » : la partie commence")
	ControlScheme.apply(ControlScheme.DEFAULT_INDEX)

	# --- Fin de partie : le clic sur l'invite n'est pris qu'après le délai ------------------------------------------
	game.lives = 1
	game._hurt_player()
	await process_frame
	await process_frame
	_check(game.state == game.State.GAME_OVER, "plus de vie : GAME OVER")
	game._end_lock = 5.0
	game._on_prompt_clicked()
	_check(game.state == game.State.GAME_OVER and current_scene == game, "pendant le délai de 1,5 s, cliquer l'invite ne rejoue pas")

	Settings.use_defaults()
	print("ÉCHEC" if failed else "OK")
	quit(1 if failed else 0)
