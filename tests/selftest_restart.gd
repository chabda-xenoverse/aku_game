extends SceneTree
## Test : rejouer avec Entrée après un Game Over ne doit produire aucune erreur, et Entrée pressée juste après
## la mort (on tire peut-être avec) ne doit pas rejouer tout de suite. Lancer :
##   godot-4 --headless --path . --script res://tests/selftest_restart.gd 2>&1 | grep -c ERROR
## Le résultat doit être 0 ; les deux lignes affichées doivent dire « true ».

var game
var frames := 0
var pressed_late := false
var wait_start := 0


func _initialize() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 5:
		game._start_game()
		game.lives = 1
		game._hurt_player()
		print("état après la dernière vie perdue : ", game.state, " (GAME_OVER = ", game.State.GAME_OVER, ")")
	elif frames == 10:
		Input.action_press("start")
	elif frames == 12:
		Input.action_release("start")
	elif frames == 14:
		print("Entrée tout de suite après la mort : on ne rejoue pas encore : ", current_scene == game)
	elif frames > 14 and not pressed_late and game._end_lock <= 0.0:
		pressed_late = true
		wait_start = frames
		Input.action_press("start")
	elif pressed_late and frames == wait_start + 2:
		Input.action_release("start")
	elif pressed_late and frames == wait_start + 20:
		print("scène rechargée : ", current_scene != game and current_scene != null)
		quit()
	return false
