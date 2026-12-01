extends SceneTree
## Les effets des attaques, vus dans une vraie fenêtre : un scénario, plusieurs captures à des instants précis.
##   godot-4 --path . --resolution 1280x720 --script res://tools/preview_fx.gd -- /home/shabda/aku_game/.godot/shots/fx tirs
## scénarios : tirs | charge | impact | explosion | grosse | boss | bouclier | jeu (tirs en vol, caméra du jeu)
## Un troisième argument « pres » rapproche la caméra des effets (pour juger les formes).
## Les captures s'appellent <préfixe>_<scénario>_<n>.png.
var prefix := "/home/shabda/aku_game/.godot/shots/fx"
var scenario := "tirs"
var game
var t := 0.0
var frames := 0
var started := false
var times: Array[float] = [0.1, 0.25, 0.5, 0.9]
var next := 0
var close := false


func _process(delta: float) -> bool:
	frames += 1
	if frames == 1:
		var args := OS.get_cmdline_user_args()
		if args.size() > 0:
			prefix = args[0]
		if args.size() > 1:
			scenario = args[1]
		close = args.size() > 2 and args[2] == "pres"
		ControlScheme.setup()
		ControlScheme.chosen = true
		ScreenMode.chosen = true
		game = load("res://scenes/main.tscn").instantiate()
		root.add_child(game)
		current_scene = game
	elif frames == 8:
		game._start_game()
		game.set_physics_process(false)     # plus de vagues, plus de pilote : seulement nos effets
		game.witch.position = Vector3(0, 0.5, 0)
	elif frames == 90 and not started:
		started = true
		t = 0.0
		if close:
			game.set_process(false)     # on place la caméra nous-mêmes
			var cam: Camera3D = game._camera
			cam.position = Vector3(0, 1.5, -2.0)
			cam.fov = 50.0
			cam.look_at(Vector3(0, 1.5, -12.0), Vector3.UP)
		_spawn()
	if started:
		t += delta
		if scenario == "jeu" and t < 1.5 and int(t / 0.18) != int((t - delta) / 0.18):
			game._on_witch_fired(game.witch.muzzle(), t > 1.2)
		if next < times.size() and t >= times[next]:
			var path := "%s_%s_%d.png" % [prefix, scenario, next]
			root.get_texture().get_image().save_png(path)
			print("Capture : ", path, "  (%d images/s, %d sorts en vol, %d objets dessinés)" % [Engine.get_frames_per_second(),
					get_nodes_in_group("player_shots").size(), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)])
			next += 1
		if next >= times.size():
			quit()
	return false


func _spawn() -> void:
	var w: Node3D = game.world
	match scenario:
		"tirs":
			times = [0.3]
			for i in 5:
				var k := i - 2.0
				w.add_child(Shot.make(Vector3(k * 1.0, 0.9, -6.0), Vector3(0, 0, -0.01), Color(1.0, 0.7, 0.25), 0.35, "player_shots", "fire", true))
			w.add_child(Shot.make(Vector3(0.0, 2.6, -8.0), Vector3(0, 0, -0.01), Color(1.0, 0.35, 0.9), 1.4, "player_shots", "arcane"))
			for i in 3:
				w.add_child(Shot.make(Vector3(-1.6 + i * 1.6, 0.0, -6.0), Vector3(0, 0, 0.01), Color(0.75, 0.35, 1.0), 0.45, "enemy_shots", "curse"))
		"charge":
			times = [0.3]
			var big := Shot.make(Vector3(0, 1.5, -9.0), Vector3(0, 0, -0.01), Color(1.0, 0.35, 0.9), 1.4, "player_shots", "arcane")
			w.add_child(big)
		"impact":
			times = [0.05, 0.12, 0.3]
			Effects.impact(w, Vector3(-2.5, 2.0, -12.0), Color(0.45, 1.0, 0.75), Vector3.BACK, false)
			Effects.impact(w, Vector3(2.5, 2.0, -12.0), Color(1.0, 0.35, 0.9), Vector3.BACK, true)
			Effects.muzzle(w, Vector3(0, 0.3, -2.5), Color(1.0, 0.65, 0.25))
		"explosion":
			Effects.explosion(w, Vector3(-3.0, 2.0, -14.0), Color(0.45, 1.0, 0.75), 2.5)
			Effects.explosion(w, Vector3(3.0, 2.0, -14.0), Color(1.0, 0.22, 0.18), 4.75)
		"grosse":
			Effects.explosion(w, Vector3(0, 2.5, -16.0), Color(1.0, 0.22, 0.18), 9.0)
		"boss":
			times = [0.2, 0.6, 1.2, 1.8, 2.1, 2.5]
			Effects.boss_death(w, Vector3(0, 3.0, -26.0), Color(0.3, 0.85, 1.0), game.shake)
		"jeu":
			times = [1.0, 1.55]
			game.witch.power["boules"] = 4
			game.witch.power["cadence"] = 4
		"bouclier":
			times = [0.2]
			game.witch.shield_ready = true
			game.witch.activate_shield()
			Effects.shockwave(w, game.witch.position, Color(0.5, 0.6, 1.0), 7.0)
