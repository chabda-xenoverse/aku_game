class_name PauseInput
extends Node
## Écoute Échap et les touches des menus de pause, même quand le jeu est en pause (MEN-01) : il est le seul nœud du jeu
## à tourner pendant la pause (`PROCESS_MODE_ALWAYS`), avec le menu. Toute la logique est dans `Game` (`_on_escape`,
## `_update_pause_input`) ; ce nœud ne fait que lui transmettre les touches.

var game


func setup(p_game) -> PauseInput:
	game = p_game
	name = "EntreePause"
	process_mode = Node.PROCESS_MODE_ALWAYS
	return self


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("quit"):
		game._on_escape()
	elif game.state == game.State.PAUSED or (game.state == game.State.TITLE and game._in_options):
		game._update_pause_input()
