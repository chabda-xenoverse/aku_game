extends SceneTree
## Test : au démarrage, deux menus se suivent (les commandes, puis la taille de l'écran) ; on les parcourt avec
## haut/bas, on les valide avec Entrée, puis le titre apparaît. Ils ne reviennent pas quand on rejoue. Les écrans sont
## ceux de scripts/menu.gd (game.menu) : on vérifie aussi ce qu'ils affichent, le HUD caché, puis GAME OVER et VICTOIRE. Lancer :
##   godot-4 --headless --path . --script res://tests/selftest_screen_menu.gd
## La dernière ligne doit être « OK ».

var game
var frames := 0
var failed := false


func _initialize() -> void:
	ControlScheme.chosen = false
	ScreenMode.chosen = false
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "ÉCHEC ") + what)
	if not ok:
		failed = true


func _press(action: String) -> void:
	Input.action_press(action)
	Input.flush_buffered_events()


func _process(_delta: float) -> bool:
	frames += 1
	match frames:
		3:
			_check(game.state == game.State.CONTROLS, "le jeu démarre sur le menu des commandes")
			_check(game._choice == 0, "première ligne (ZQSD) choisie au départ")
			_check(game.menu.screen == "menu" and game.menu.selected == 0, "le menu à choix est affiché, première ligne en surbrillance")
			_check(not game.hud.visible, "le HUD de jeu est caché pendant le menu")
			_press("menu_down")
		5:
			Input.action_release("menu_down")
			_check(game._choice == 1, "bas : flèches")
			_check(game.menu.selected == 1, "le marqueur du menu suit la sélection")
			_press("menu_down")
		7:
			Input.action_release("menu_down")
			_check(game._choice == 2, "bas : souris")
			_press("menu_down")
		9:
			Input.action_release("menu_down")
			_check(game._choice == 0, "bas sur la dernière ligne : retour à la première")
			_press("menu_up")
		11:
			Input.action_release("menu_up")
			_check(game._choice == 2, "haut sur la première ligne : va à la dernière")
			_press("start")
		13:
			Input.action_release("start")
			_check(game.state == game.State.SCREEN, "Entrée : le menu de l'écran apparaît")
			_check(ControlScheme.chosen and ControlScheme.index == 2, "le mode souris est retenu")
			_check(game._choice == 0, "le menu de l'écran repart de la première ligne")
			_check(game.menu.screen == "menu" and game.menu.selected == 0, "le menu de l'écran est affiché")
			_press("menu_down")
		15:
			Input.action_release("menu_down")
			_check(game._choice == 1, "bas : plein écran")
			_press("menu_down")
		17:
			Input.action_release("menu_down")
			_check(game._choice == 2, "bas : mini fenêtre")
			_press("start")
		19:
			Input.action_release("start")
			_check(game.state == game.State.TITLE, "Entrée : le titre apparaît")
			_check(ScreenMode.chosen, "la taille de l'écran est retenue")
			_check(game.menu.screen == "title", "l'écran titre du menu est affiché")
			_press("start")
		21:
			Input.action_release("start")
			_check(game.state == game.State.PLAYING, "Entrée sur le titre : la partie commence")
			_check(not game.menu.is_showing() and game.hud.visible, "en jeu, le menu disparaît et le HUD revient")
			game.lives = 1
			game._hurt_player()
		22:
			_check(game.state == game.State.GAME_OVER and game.menu.screen == "game_over", "plus de vie : l'écran GAME OVER s'affiche")
			_check(not game.hud.visible, "le HUD est caché sous l'écran GAME OVER")
			game.menu.show_victory(1234, 0.0)
		23:
			_check(game.menu.screen == "victory", "l'écran VICTOIRE s'affiche")
			game.queue_free()
		24:
			# Rejouer : la scène est rechargée, aucun menu ne doit revenir.
			var again = load("res://scenes/main.tscn").instantiate()
			root.add_child(again)
			current_scene = again
			game = again
		27:
			_check(game.state == game.State.TITLE, "en rejouant, on arrive directement sur le titre")
			_check(game.menu.screen == "title", "et l'écran titre est affiché")
			ControlScheme.apply(ControlScheme.DEFAULT_INDEX)
			print("ÉCHEC" if failed else "OK")
			quit(1 if failed else 0)
	return false
