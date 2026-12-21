extends SceneTree
## Le HUD de jeu vu dans une vraie fenêtre, avec des états difficiles à obtenir en jouant. La taille se règle avec --resolution :
##   godot-4 --path . --resolution 1280x720 --script res://tools/preview_hud.gd -- <capture.png> [état] [mode de commandes]
## état : « debut » (rien ramassé), « reserve » (bouclier en réserve, orbe à moitié pleine, 2 vies),
##        « actif » (bouclier actif + un autre en réserve, orbe pleine, dernière vie), « max » (tous les bonus au maximum, 5 vies),
##        « boss » (le boss à moitié vaincu), « boss_bas » (le boss presque vaincu, bouclier actif).
## mode : 0 (ZQSD), 1 (flèches) ou 2 (souris : la touche du bouclier est « Clic droit »).
var frames := 0
var out_path := "/home/shabda/aku_game/.godot/shots/hud_preview.png"
var state := "reserve"
var game


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 1:
		var args := OS.get_cmdline_user_args()
		if args.size() > 0:
			out_path = args[0]
		if args.size() > 1:
			state = args[1]
		var mode := int(args[2]) if args.size() > 2 else 0
		ControlScheme.setup()
		ControlScheme.apply(mode)
		ControlScheme.chosen = true
		ScreenMode.chosen = true
		game = load("res://scenes/main.tscn").instantiate()
		root.add_child(game)
		current_scene = game
	elif frames == 3:
		if state.begins_with("boss"):
			game._start_level = 1
		game._start_game()
		if state.begins_with("boss"):
			game._spawn_wave({"type": "boss", "x": 0.0, "y": 2.0})
			game.boss.position.z = game.boss_hover_z()
	elif frames > 3:
		_force()
		if frames == 5:
			_toasts()
		elif frames == 46:
			root.get_texture().get_image().save_png(out_path)
			print("Capture : ", out_path, "  taille de la fenêtre : ", root.size)
			quit()
	return false


## Les états sont reposés à chaque image : le jeu les recalcule (charge, vies…) et le HUD les relit.
func _force() -> void:
	var witch = game.witch
	match state:
		"debut":
			pass
		"reserve":
			game.lives = 2
			witch.charge = 0.55
			witch.shield_charges = 1
			witch.power["force"] = 2
			witch.power["vitesse"] = 1
		"actif":
			game.lives = 1
			witch.charge = GameConfig.CHARGE_TIME
			if frames == 4:
				witch.shield = 4.2      # il se vide ensuite tout seul
			witch.shield_charges = 1
			witch.power["boules"] = 3
			witch.power["cadence"] = 1
		"max":
			game.lives = 5
			game.score = 123450
			witch.charge = 0.9
			witch.shield_charges = GameConfig.MAX_POWER
			for kind in witch.power:
				witch.power[kind] = GameConfig.MAX_POWER
		"boss", "boss_bas":
			game.lives = 3
			game.score = 8200
			witch.charge = 0.3
			for kind in witch.power:
				witch.power[kind] = GameConfig.MAX_POWER if kind == "force" else 2
			if game.boss != null:
				game.boss.health = int(game.boss.max_health * (0.52 if state == "boss" else 0.16))
				game.boss.position.z = game.boss_hover_z()
			if state == "boss_bas" and frames == 4:
				witch.shield = 3.0


func _toasts() -> void:
	var h = game.hud
	match state:
		"reserve":
			h.toast("BOUCLIER  (%s pour l'activer)" % ControlScheme.shield_key(), Bonus.KINDS["bouclier"]["color"], "bouclier")
			h.toast("FORCE +2", Bonus.KINDS["force"]["color"], "force")
		"actif":
			h.toast("BOUCLIER !", Bonus.KINDS["bouclier"]["color"], "bouclier")
			h.toast(ControlScheme.short_jump_hint(), Color(1.0, 0.8, 0.4))
		"max":
			h.toast("CADENCE MAX  +200", Bonus.KINDS["cadence"]["color"], "cadence")
			h.toast("+1 VIE", Bonus.KINDS["vie"]["color"], "vie")
		"boss", "boss_bas":
			h.flash("Un grand esprit approche !")
			h.toast("Aïe : benne !", Color(1.0, 0.6, 0.3))
