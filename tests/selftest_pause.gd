extends SceneTree
## Test de la pause (MEN-01) : Échap en partie met le jeu en pause (et ne quitte pas), tout est figé pendant la pause,
## « Reprendre » le relance, Échap dans un sous-menu revient au menu de pause, les options se changent avec ← / →,
## perdre le focus met en pause. Lancer :
##   godot-4 --headless --path . --script res://tests/selftest_pause.gd
## La dernière ligne doit être « OK ».

var game
var failed := false


func _initialize() -> void:
	ControlScheme.setup()
	ControlScheme.apply(1)
	ControlScheme.chosen = true
	ScreenMode.chosen = true
	Settings.use_defaults()
	_run()


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "ÉCHEC ") + what)
	if not ok:
		failed = true


func _real(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


## Appuie sur une action pendant deux images. (On commence par attendre une image : un appui simulé juste après la reprise
## d'un minuteur tombe entre deux images et « vient d'être pressé » n'est alors jamais vrai.)
func _tap(action: String) -> void:
	await process_frame
	Input.action_press(action)
	Input.flush_buffered_events()
	await process_frame
	await process_frame
	Input.action_release(action)
	await process_frame


func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	game._start_game()
	await _real(0.3)
	_check(game.state == game.State.PLAYING and not paused, "en partie, le jeu tourne")
	var level_time_before: float = game.level_time
	_check(level_time_before > 0.1, "le temps du niveau avance (%.2f s)" % level_time_before)

	# --- Échap : pause, pas de sortie --------------------------------------------------------------
	await _tap("quit")
	_check(paused and game.state == game.State.PAUSED, "Échap en partie : le jeu est en pause (et le programme tourne encore)")
	_check(game.menu.screen == "menu" and game.menu.selected == 0, "le menu de pause est affiché, « Reprendre » choisi")
	_check(not game.hud.visible, "le HUD est caché pendant la pause")
	_check(is_equal_approx(Engine.time_scale, 1.0), "l'échelle de temps reste à 1 pendant la pause")
	var pos: Vector3 = game.witch.position
	var level_time: float = game.level_time
	Input.action_press("move_right")
	await _real(0.5)
	Input.action_release("move_right")
	_check(game.witch.position.is_equal_approx(pos), "pendant la pause, la sorcière ne bouge pas")
	_check(is_equal_approx(game.level_time, level_time), "pendant la pause, le temps du niveau est figé")

	# --- Sous-menus : Échap revient à la pause ------------------------------------------------------------
	await _tap("menu_down")
	await _tap("menu_down")
	await _tap("menu_down")
	_check(game._pause_choice == 3, "Bas, bas, bas : « Options » est choisi")
	await _tap("start")
	_check(game._pause_page == "options" and paused, "Entrée sur « Options » : l'écran d'options s'ouvre")
	var quality_before: int = Settings.quality
	await _tap("menu_right")
	_check(Settings.quality == Settings.QUALITY_HIGH and quality_before == Settings.QUALITY_NORMAL, "→ sur « Qualité » : Normale devient Haute")
	_check(game.get_viewport().msaa_3d == Viewport.MSAA_2X, "la qualité haute active l'anticrénelage 2×")
	await _tap("menu_left")
	_check(Settings.quality == Settings.QUALITY_NORMAL and game.get_viewport().msaa_3d == Viewport.MSAA_DISABLED, "← : retour à Normale, anticrénelage coupé")
	await _tap("menu_down")
	await _tap("start")
	_check(Settings.shake == 0, "Entrée sur « Secousse » : valeur suivante (100 % → 0 %)")
	Settings.shake = 100
	await _tap("quit")
	_check(game._pause_page == "main" and paused, "Échap dans les options : retour au menu de pause (pas de reprise)")
	await _tap("menu_up")                              # on revient sur « Options » (3) : deux fois haut = « Commandes »
	await _tap("menu_up")
	_check(game._pause_choice == 1, "Haut, haut : « Commandes » est choisi")
	await _tap("start")
	_check(game._pause_page == "controls", "« Commandes » ouvre le choix des commandes")
	await _tap("quit")
	_check(game._pause_page == "main", "Échap : retour au menu de pause")

	# --- Reprendre ------------------------------------------------------------------------------------------
	await _tap("quit")
	_check(not paused and game.state == game.State.PLAYING, "Échap dans le menu de pause : le jeu reprend")
	await _real(0.3)
	_check(game.level_time > level_time + 0.1, "le temps du niveau repart (%.2f → %.2f s)" % [level_time, game.level_time])
	_check(game.hud.visible, "le HUD revient")
	await _tap("quit")
	_check(paused, "Échap de nouveau : pause")
	await _tap("start")
	_check(not paused and game.state == game.State.PLAYING, "Entrée sur « Reprendre » : le jeu reprend")

	# --- Perte du focus ----------------------------------------------------------------------------------------
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(paused and game.state == game.State.PAUSED, "perdre le focus de la fenêtre met en pause")
	game._resume()
	_check(not paused and is_equal_approx(Engine.time_scale, 1.0), "reprendre rend l'échelle de temps à 1")

	# --- Le niveau terminé peut aussi être mis en pause ------------------------------------------------------
	game.state = game.State.LEVEL_CLEAR
	game._pause()
	_check(paused and game._paused_from == game.State.LEVEL_CLEAR, "pause pendant le bilan de niveau")
	game._resume()
	_check(game.state == game.State.LEVEL_CLEAR, "… et on y revient à la reprise")

	Settings.use_defaults()
	print("ÉCHEC" if failed else "OK")
	quit(1 if failed else 0)
