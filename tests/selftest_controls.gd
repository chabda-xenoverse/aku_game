extends SceneTree
## Test des commandes : les trois modes (ZQSD, flèches, souris), le bouclier qu'on garde puis qu'on active,
## la souris qui guide la sorcière, et Entrée qui sert à la fois à tirer et à rejouer. Lancer :
##   godot-4 --headless --path . --script res://tests/selftest_controls.gd
## La dernière ligne doit être « OK ».

var failed := false


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "ÉCHEC ") + what)
	if not ok:
		failed = true


func _key(code: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	return ev


func _click(button: MouseButton) -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = true
	return ev


func _initialize() -> void:
	ControlScheme.setup()

	# --- ZQSD -----------------------------------------------------------------
	ControlScheme.apply(0)
	_check(InputMap.event_is_action(_key(KEY_Z), "move_up"), "ZQSD : Z monte")
	_check(InputMap.event_is_action(_key(KEY_Q), "move_left"), "ZQSD : Q va à gauche")
	_check(InputMap.event_is_action(_key(KEY_S), "move_down"), "ZQSD : S descend")
	_check(InputMap.event_is_action(_key(KEY_D), "move_right"), "ZQSD : D va à droite")
	_check(InputMap.event_is_action(_key(KEY_ENTER), "shoot"), "ZQSD : Entrée tire")
	_check(not InputMap.event_is_action(_key(KEY_SPACE), "shoot"), "ZQSD : Espace ne tire pas")
	_check(InputMap.event_is_action(_key(KEY_E), "shield"), "ZQSD : E active le bouclier")
	_check(InputMap.event_is_action(_key(KEY_P), "toggle_view"), "ZQSD : P change de vue")
	_check(not InputMap.event_is_action(_key(KEY_UP), "move_up"), "ZQSD : la flèche haut ne sert plus")

	# --- Flèches --------------------------------------------------------------
	ControlScheme.apply(1)
	_check(InputMap.event_is_action(_key(KEY_UP), "move_up"), "flèches : haut monte")
	_check(InputMap.event_is_action(_key(KEY_RIGHT), "move_right"), "flèches : droite va à droite")
	_check(not InputMap.event_is_action(_key(KEY_Z), "move_up"), "flèches : Z ne monte pas")
	_check(InputMap.event_is_action(_key(KEY_SPACE), "shoot"), "flèches : Espace tire")
	_check(not InputMap.event_is_action(_key(KEY_ENTER), "shoot"), "flèches : Entrée ne tire pas")
	_check(InputMap.event_is_action(_key(KEY_E), "shield"), "flèches : E active le bouclier")
	_check(InputMap.event_is_action(_key(KEY_P), "toggle_view"), "flèches : P change de vue")

	# --- Souris ---------------------------------------------------------------
	ControlScheme.apply(2)
	_check(ControlScheme.is_mouse(), "souris : le mode est reconnu")
	_check(InputMap.event_is_action(_click(MOUSE_BUTTON_LEFT), "shoot"), "souris : clic gauche tire")
	_check(not InputMap.event_is_action(_click(MOUSE_BUTTON_RIGHT), "shoot"), "souris : clic droit ne tire pas")
	_check(InputMap.event_is_action(_click(MOUSE_BUTTON_RIGHT), "shield"), "souris : clic droit active le bouclier")
	_check(not InputMap.event_is_action(_click(MOUSE_BUTTON_LEFT), "shield"), "souris : clic gauche n'active pas le bouclier")
	_check(not InputMap.event_is_action(_key(KEY_E), "shield"), "souris : E n'active pas le bouclier")
	_check(not InputMap.event_is_action(_key(KEY_Z), "move_up"), "souris : pas de touches de déplacement")
	_check(InputMap.event_is_action(_key(KEY_P), "toggle_view"), "souris : P change de vue")
	_check(InputMap.event_is_action(_key(KEY_ENTER), "start"), "Entrée commence la partie dans tous les modes")

	# La souris guide la sorcière : curseur à droite et en haut => elle va à droite et en haut.
	var h := 720.0
	var v := Witch.mouse_steer(Vector2(300, -300), h)
	_check(is_equal_approx(v.length(), 1.0) and v.x > 0.0 and v.y > 0.0, "curseur loin en haut à droite : pleine vitesse vers le haut et la droite  %s" % v)
	v = Witch.mouse_steer(Vector2(-300, 0), h)
	_check(v.is_equal_approx(Vector2(-1, 0)), "curseur à gauche : elle va à gauche  %s" % v)
	v = Witch.mouse_steer(Vector2(0, 300), h)
	_check(v.is_equal_approx(Vector2(0, -1)), "curseur en bas : elle descend  %s" % v)
	v = Witch.mouse_steer(Vector2(2, 2), h)
	_check(v == Vector2.ZERO, "curseur sur elle : elle ne bouge pas  %s" % v)
	v = Witch.mouse_steer(Vector2(27, 0), h)   # 27 px = 25 % de la distance de pleine vitesse (108 px)
	_check(v.x > 0.2 and v.x < 0.3, "curseur proche : elle ralentit  %s" % v)

	# --- Bouclier : on le garde, puis on l'active -----------------------------------
	ControlScheme.apply(1)
	var witch := Witch.new()
	root.add_child(witch)
	_check(witch.shield_charges == 0 and witch.shield == 0.0, "départ : pas de bouclier")
	_check(not witch.activate_shield(), "sans bouclier ramassé, rien à activer")
	_check(witch.apply_bonus("bouclier"), "ramasser un bouclier le met en réserve")
	_check(witch.shield_charges == 1 and witch.shield == 0.0, "en réserve, mais pas encore actif : elle reste vulnérable")
	# Cumulable comme les autres bonus (CONT-05/06), jusqu'à MAX_POWER en réserve.
	for i in GameConfig.MAX_POWER - 1:
		_check(witch.apply_bonus("bouclier"), "le bouclier se cumule comme les autres bonus")
	_check(witch.shield_charges == GameConfig.MAX_POWER, "réserve pleine : %d boucliers" % GameConfig.MAX_POWER)
	_check(witch.apply_bonus("bouclier") == false, "réserve déjà au maximum")
	_check(witch.activate_shield(), "l'activer marche")
	_check(witch.shield_charges == GameConfig.MAX_POWER - 1 and is_equal_approx(witch.shield, GameConfig.SHIELD_TIME),
			"actif %.0f s, un de moins en réserve" % GameConfig.SHIELD_TIME)
	var before := witch.shield
	_check(not witch.activate_shield() and witch.shield == before and witch.shield_charges == GameConfig.MAX_POWER - 1,
			"un bouclier actif n'est pas relancé : la réserve est gardée")
	for i in GameConfig.MAX_POWER - 1:
		witch.activate_shield()
		witch.shield = 0.0    # simule la fin du bouclier pour pouvoir en activer un autre tout de suite
	_check(witch.shield_charges == 0, "réserve vidée un par un")
	_check(not witch.activate_shield(), "pas de bouclier en réserve : rien ne se passe")

	witch.free()

	print("ÉCHEC" if failed else "OK")
	quit(1 if failed else 0)
