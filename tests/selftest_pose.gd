extends SceneTree
## Test de la sorcière (lot 4) : la posture de vol (buste penché d'au moins 12°, mains sur le manche, genoux pliés, pieds sur le
## balai), le roulis à ressort (≥ 25° au virage maximum, retombe vite), le tonneau d'un choc, la chute de la mort (l'écran GAME OVER
## n'attend pas), le geste de lancer à pied, le conseil d'atterrissage limité à deux fois, la caméra plus basse à pied. Lancer :
##   godot-4 --headless --path . --script res://tests/selftest_pose.gd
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


func _real(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


func _bone(rider: Node3D, sk: Skeleton3D, name: String) -> Vector3:
	return rider.global_transform.affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(name)).origin)


func _run() -> void:
	# --- La posture de vol ------------------------------------------------------------------------------------------
	var rider := WitchLook.riding()
	root.add_child(rider)
	for i in 6:
		await process_frame
	var sk := rider.get_meta("skeleton") as Skeleton3D
	var abdomen := _bone(rider, sk, "Abdomen")
	var neck := _bone(rider, sk, "Neck")
	var lean_deg := rad_to_deg(atan2(-(neck.z - abdomen.z), neck.y - abdomen.y))        # vers l'avant = -Z
	_check(lean_deg >= 12.0, "le tronc est penché de %.1f° vers l'avant (au moins 12°)" % lean_deg)
	for side in ["L", "R"]:
		var palm := _bone(rider, sk, "Palm." + side)
		var grip := Vector3(0.13 if side == "R" else -0.13, WitchLook.SEAT + 0.096, WitchLook.BROOM_Z - 0.40)
		_check(palm.distance_to(grip) < 0.12, "main %s sur le manche (à %.0f cm du point de prise)" % [side, palm.distance_to(grip) * 100.0])
		var hip := _bone(rider, sk, "UpperLeg." + side)
		var knee := _bone(rider, sk, "LowerLeg." + side)
		var ankle := _bone(rider, sk, "LowerLeg.%s_end" % side)
		var knee_angle := rad_to_deg((hip - knee).angle_to(ankle - knee))
		_check(knee_angle < 140.0, "genou %s plié (%.0f°, une jambe tendue ferait 180°)" % [side, knee_angle])
		_check(ankle.y > 0.2 and ankle.y < WitchLook.SEAT + 0.05, "pied %s posé près du balai (hauteur %.2f m)" % [side, ankle.y])
	rider.queue_free()

	# --- Dans le jeu ---------------------------------------------------------------------------------------------------
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	witch = game.witch
	game._start_game()
	game.set_physics_process(false)
	witch.position = Vector3(-6.0, 1.0, 0.0)

	# Roulis à ressort.
	Input.action_press("move_right")
	var peak := 0.0
	var t0: float = witch._time
	while witch._time - t0 < 0.7:
		await physics_frame
		peak = maxf(peak, absf(witch.bank()))
	Input.action_release("move_right")
	_check(rad_to_deg(peak) >= 25.0, "virage maximum : roulis de %.1f° (au moins 25°)" % rad_to_deg(peak))
	_check(absf(witch._tilt.rotation.y) > 0.05, "et un lacet visible (%.1f°)" % rad_to_deg(absf(witch._tilt.rotation.y)))
	t0 = witch._time
	var settled := -1.0
	while witch._time - t0 < 1.0:
		await physics_frame
		if settled < 0.0 and absf(witch.bank()) < deg_to_rad(2.0) and absf(witch._roll_v) < 0.3:
			settled = witch._time - t0
	_check(settled >= 0.0 and settled < 0.6, "après le relâchement, le roulis retombe sous 2° en %.2f s" % settled)

	# Tonneau d'un choc : le roulis du modèle fait un tour, la caméra ne roule pas avec.
	witch.invincible = 0.0
	witch.hurt()
	var max_turn := 0.0
	var max_bank := 0.0
	t0 = witch._time
	while witch._time - t0 < 0.5:
		await physics_frame
		max_turn = maxf(max_turn, witch._tilt.rotation.z - witch._roll)
		max_bank = maxf(max_bank, absf(witch.bank()))
	_check(max_turn > 5.5, "un choc en vol : tonneau complet du modèle (%.1f rad sur 6,28)" % max_turn)
	_check(max_bank < 0.2, "la caméra ne reprend pas le tonneau (roulis lu : %.2f rad)" % max_bank)
	_check(is_equal_approx(witch.invincible, GameConfig.PLAYER_INVINCIBLE_TIME) or witch.invincible > 0.0, "hurt() donne toujours l'invincibilité")

	# Recul au tir et geste de lancer à pied.
	witch.invincible = 0.0
	Input.action_press("shoot")
	await physics_frame
	await physics_frame
	Input.action_release("shoot")
	_check(witch._recoil > 0.2, "un tir fait reculer le balai")
	witch.start_running()
	witch._cooldown = 0.0
	Input.action_press("shoot")
	await physics_frame
	await physics_frame
	Input.action_release("shoot")
	_check(witch._punch_t > 0.0, "à pied, un tir joue le geste de lancer")
	await _real(0.8)
	_check(game._foot_k > 0.9, "à pied, la caméra a changé de hauteur (%.2f)" % game._foot_k)
	witch._set_mode(Witch.Mode.FLYING, false)
	witch.position.y = 1.0

	# Conseil d'atterrissage : seulement les deux premières fois.
	game.hud.clear_messages()
	for i in 3:
		witch.landed.emit()
		if i == 1:
			game.hud.clear_messages()
	await process_frame
	_check(game._landings == 3, "trois atterrissages comptés")
	_check(game.hud._toasts._entries.size() == 0, "le troisième atterrissage n'affiche plus le conseil de saut")

	# La mort : l'état et l'écran GAME OVER n'attendent pas la chute.
	game.lives = 1
	game._hurt_player()
	await process_frame
	_check(game.state == game.State.GAME_OVER and game.menu.screen == "game_over", "plus de vie : GAME OVER tout de suite")
	_check(witch.is_dying() and witch.visible, "pendant ce temps elle tourbillonne et tombe")
	await _real(2.2)
	_check(not witch.is_dying() and not witch.visible, "puis elle disparaît")
	_check(is_equal_approx(Engine.time_scale, 1.0), "l'échelle de temps est revenue à 1")

	Settings.use_defaults()
	print("ÉCHEC" if failed else "OK")
	quit(1 if failed else 0)
