extends SceneTree
## Test en jeu du bouclier : ramasser le bonus le met en réserve (sans protéger), la touche E l'active,
## il protège 6 s, et la touche qui lance la partie (Entrée avec ZQSD, qui sert aussi à tirer) ne tire pas. Lancer :
##   godot-4 --headless --path . --script res://tests/selftest_shield.gd
## La dernière ligne doit être « OK ».

var game
var frames := 0
var failed := false
var shots := 0


func _initialize() -> void:
	ControlScheme.setup()
	ControlScheme.apply(0)          # ZQSD : Entrée tire, E bouclier
	ControlScheme.chosen = true
	ScreenMode.chosen = true
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game


## Appuie sur (ou relâche) la touche Entrée, comme le clavier : toutes les actions liées à Entrée réagissent.
func _enter(down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ENTER
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "ÉCHEC ") + what)
	if not ok:
		failed = true


func _physics_process(_delta: float) -> bool:
	frames += 1
	match frames:
		2:
			game.witch.fired.connect(func(_p, _c): shots += 1)
		3:
			_check(game.state == game.State.TITLE, "titre affiché (commandes déjà choisies)")
			_enter(true)       # la vraie touche Entrée : lance la partie, et c'est aussi la touche de tir
		12:
			_check(game.state == game.State.PLAYING, "Entrée lance la partie")
			_check(shots == 0, "Entrée qui lance la partie ne tire pas, même maintenue")
			_enter(false)
		16:
			_enter(true)
		22:
			_enter(false)
			_check(shots >= 1, "Entrée tire ensuite normalement")
			var bonus := Bonus.new()
			game.world.add_child(bonus)
			bonus.setup("bouclier", game.witch.position)
		28:
			_check(game.witch.shield_charges == 1, "ramasser le bonus met le bouclier en réserve")
			_check(game.witch.shield == 0.0 and game.witch.is_hittable(), "en réserve : pas encore protégée")
			_check(game._bonus_text().contains("prêt ×1 : E"), "l'écran dit « Bouclier prêt ×1 : E »")
			Input.action_press("shield")
		32:
			Input.action_release("shield")
			_check(game.witch.shield > 5.0 and game.witch.shield_charges == 0, "E active le bouclier (6 s)")
			_check(not game.witch.is_hittable(), "protégée pendant le bouclier")
			_check(game._bonus_text().contains("Bouclier") and not game._bonus_text().contains("prêt"), "l'écran affiche le temps restant")
			print("ÉCHEC" if failed else "OK")
			ControlScheme.apply(ControlScheme.DEFAULT_INDEX)
			quit(1 if failed else 0)
	return false
