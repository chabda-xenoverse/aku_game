extends SceneTree
## Test du « toucher » (lot 2) : inertie de la sorcière (arrêt en moins de 0,15 s, dérive d'au plus 1,2 m), atterrissage
## retardé, hit-stop qui rend toujours l'échelle de temps à 1, secousse coupée par l'option, caméra qui s'élargit pendant
## la charge, vignette de dégâts qui retombe, vie faible, scores flottants limités à 12, chevrons de danger limités à 6,
## visée assistée. Lancer :
##   godot-4 --headless --path . --script res://tests/selftest_feel.gd
## La dernière ligne doit être « OK ».

var game
var witch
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


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


## Attend `seconds` de temps RÉEL (le minuteur ignore l'échelle de temps).
func _real(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


func _new_game() -> void:
	if game != null:
		game.free()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	witch = game.witch
	game._start_game()
	game.set_physics_process(false)        # pas de vagues : on contrôle la scène
	witch.position = Vector3(-7.0, 1.0, 0.0)
	witch.vel = Vector2.ZERO


func _run() -> void:
	await _new_game()

	# --- Inertie (JEU-01) ---------------------------------------------------------------------
	Input.action_press("move_right")
	var t0: float = witch._time
	var x0: float = witch.position.x
	var reached_14 := -1.0
	for i in 200:
		await physics_frame
		if reached_14 < 0.0 and witch.position.x - x0 >= 14.0 - 0.001:
			reached_14 = witch._time - t0
		if reached_14 >= 0.0:
			break
	Input.action_release("move_right")
	var speed: float = witch.move_speed()
	_check(witch.vel.x > speed * 0.9, "en maintenant la touche, elle atteint sa vitesse (%.1f sur %.1f m/s)" % [witch.vel.x, speed])
	var ideal: float = 14.0 / speed
	_check(reached_14 > 0.0 and absf(reached_14 - ideal) / ideal <= 0.10,
			"un trajet de 14 m dure %.2f s contre %.2f s sans inertie (écart %.1f %%, limite 10 %%)" % [reached_14, ideal, 100.0 * (reached_14 - ideal) / ideal])
	var release_x: float = witch.position.x
	var release_t: float = witch._time
	var stopped := -1.0
	for i in 60:
		await physics_frame
		if absf(witch.vel.x) < 0.01:
			stopped = witch._time - release_t
			break
	_check(stopped >= 0.0 and stopped <= 0.15, "relâcher la touche : arrêt en %.3f s (limite 0,15 s)" % stopped)
	_check(absf(witch.position.x - release_x) <= 1.2, "dérive après le relâchement : %.2f m (limite 1,2 m)" % absf(witch.position.x - release_x))
	_check(witch.vel.x == 0.0 or absf(witch.vel.x) < 0.01, "à l'arrêt, plus de vitesse")

	# --- Atterrissage retardé (JEU-01) ----------------------------------------------------------
	witch.position = Vector3(0.0, GameConfig.LAND_TRIGGER_Y - 0.1, 0.0)
	await _frames(3)                                           # 0,05 s sous le seuil : pas encore
	witch.position.y = 1.0
	await _frames(3)
	_check(witch.mode == Witch.Mode.FLYING, "frôler le seuil d'atterrissage moins de 0,15 s ne la fait pas atterrir")
	witch.position.y = GameConfig.LAND_TRIGGER_Y - 0.1
	await _frames(4)
	_check(witch.landing_warning() or witch.mode != Witch.Mode.FLYING, "près du sol, l'ombre prévient")
	witch.position.y = GameConfig.LAND_TRIGGER_Y - 0.1
	await _frames(20)
	_check(witch.mode == Witch.Mode.LANDING or witch.mode == Witch.Mode.RUNNING, "restée sous le seuil plus de 0,15 s, elle atterrit")
	witch.position.y = 1.0
	witch._set_mode(Witch.Mode.FLYING, false)

	# --- Hit-stop (FX-03) ----------------------------------------------------------------------
	_check(is_equal_approx(Engine.time_scale, 1.0), "départ : échelle de temps 1")
	game.hitstop(0.08)
	_check(Engine.time_scale < 0.1, "hitstop(0,08) : le temps ralentit (échelle %.2f)" % Engine.time_scale)
	var end_before: int = game._hit_end_ms
	game.hitstop(0.1)
	_check(game._hit_end_ms == end_before, "un hit-stop en cours n'est jamais cumulé")
	await _real(0.25)
	_check(is_equal_approx(Engine.time_scale, 1.0), "0,25 s plus tard, l'échelle de temps est revenue à 1 (%.2f)" % Engine.time_scale)
	game.hitstop(5.0)
	await _real(0.3)
	_check(is_equal_approx(Engine.time_scale, 1.0), "un hit-stop de 5 s demandé est limité à 120 ms")
	Settings.reduce_motion = true
	game.hitstop(0.08)
	_check(is_equal_approx(Engine.time_scale, 1.0), "« Mouvements réduits » coupe le hit-stop")
	Settings.reduce_motion = false
	game.slowmo(0.35, 0.3)
	_check(Engine.time_scale < 0.5, "ralenti de la mort : échelle %.2f" % Engine.time_scale)
	await _real(0.5)
	_check(is_equal_approx(Engine.time_scale, 1.0), "le ralenti rend l'échelle de temps à 1")
	game.slowmo(0.35, 5.0)
	await _new_game()                                          # « rejouer » en plein ralenti
	_check(is_equal_approx(Engine.time_scale, 1.0), "une nouvelle partie ne garde jamais un ralenti")
	game.state = game.State.TITLE
	game.hitstop(0.08)
	_check(is_equal_approx(Engine.time_scale, 1.0), "pas de hit-stop hors partie (menus)")
	game.state = game.State.PLAYING

	# --- Caméra (JEU-02) -------------------------------------------------------------------------
	Settings.shake = 0
	game.shake(1.0)
	await _frames(3)
	_check(game._camera.h_offset == 0.0 and game._camera.v_offset == 0.0, "« Secousse » 0 % : aucun décalage de la caméra après shake(1.0)")
	Settings.shake = 100
	game._trauma = 0.0
	game.shake(1.0)
	var biggest := 0.0
	for i in 12:
		await process_frame
		biggest = maxf(biggest, maxf(absf(game._camera.h_offset), absf(game._camera.v_offset)))
	_check(biggest > 0.02, "secousse à 100 %% : la caméra bouge (décalage max %.2f m)" % biggest)
	game._trauma = 0.0
	witch.charge = GameConfig.CHARGE_TIME
	await _real(0.6)
	_check(game._camera.fov > 72.0, "sort chargé prêt : le champ s'élargit (%.1f°)" % game._camera.fov)
	witch.charge = 0.0
	await _real(0.8)
	_check(game._camera.fov < 71.0, "puis il revient (%.1f°)" % game._camera.fov)

	# --- Dégâts et vie faible (FX-02, HUD-04) ---------------------------------------------------------
	game.lives = 3
	witch.invincible = 0.0
	game._hurt_player()
	await process_frame
	await process_frame
	_check(game.lives == 2, "une vie perdue : lives passe de 3 à 2")
	_check(game.post_fx.damage > 0.5, "bords rouges juste après le coup (%.2f)" % game.post_fx.damage)
	await _real(1.0)
	_check(game.post_fx.damage < 0.01, "les bords rouges s'éteignent en moins d'une seconde (%.3f)" % game.post_fx.damage)
	game.lives = 1
	await _real(0.6)
	var low: float = game.post_fx.damage
	_check(low >= 0.1 and low <= 0.26, "à 1 vie : vignette douce, au plus 25 %% (%.2f)" % low)
	game.lives = 3
	await _real(0.3)

	# --- Scores flottants et chevrons (HUD-03, HUD-06) ---------------------------------------------------
	for i in 40:
		game.hud.popup("+100", Vector3(0, 1, -10), Color.WHITE)
	_check(game.hud.popup_count() <= GameConfig.POPUP_POOL, "au plus %d scores flottants en même temps (%d)" % [GameConfig.POPUP_POOL, game.hud.popup_count()])
	var spirit := Spirit.new()
	spirit.setup("feu_follet", "linear", Vector3(0, 0, -12), game)
	spirit.set_physics_process(false)
	game.world.add_child(spirit)
	var score_before: int = game.score
	game.hud.clear_messages()
	game._kill_enemy(spirit)
	_check(game.score == score_before + 100, "un esprit vaincu rapporte toujours 100 points")
	_check(game.hud.popup_count() == 1, "et son score flotte à l'écran (« +100 »)")
	var many: Array = []
	for i in 12:
		many.append({"world": Vector3(-30.0, 0.5, -3.0), "k": 0.9})
	game.hud.update_threats(many, [])
	_check(game.hud.threat_count() <= GameConfig.THREAT_MAX, "au plus %d chevrons de danger (%d)" % [GameConfig.THREAT_MAX, game.hud.threat_count()])

	# --- Visée assistée (JEU-03 c) : sans l'option, rien ne change ; avec, le sort se courbe -----------------
	var target := Spirit.new()
	target.setup("feu_follet", "linear", Vector3(1.2, 0.0, -20.0), game)
	target.set_physics_process(false)
	game.world.add_child(target)
	var shot := Shot.make(Vector3(0.0, 0.0, 0.0), Vector3(0, 0, -80.0), Color.ORANGE, 0.3, "player_shots")
	shot.set_physics_process(false)
	game.world.add_child(shot)
	game._assist_shots(0.5)
	game._assist_shots(0.5)
	var vx_assist: float = shot.velocity.x
	Settings.aim_assist = true
	_check(vx_assist == 0.0, "sans la visée assistée, le sort ne dévie pas (vx = %.2f)" % vx_assist)
	game._assist_shots(0.5)
	game._assist_shots(0.5)
	_check(shot.velocity.x > 0.5 and shot.velocity.z < -70.0, "avec l'option, le sort se courbe vers l'esprit (vx = %.2f)" % shot.velocity.x)
	Settings.aim_assist = false

	Settings.use_defaults()
	print("ÉCHEC" if failed else "OK")
	quit(1 if failed else 0)
