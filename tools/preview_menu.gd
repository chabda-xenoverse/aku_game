extends SceneTree
## Les écrans du menu vus dans une vraie fenêtre (la taille se règle avec --resolution).
##   godot-4 --path . --resolution 1280x720 --script res://tools/preview_menu.gd -- <capture.png> [écran] [mode] [ligne]
## écran : « commandes » (par défaut), « ecran » (taille de l'écran), « titre », « gameover » ou « victoire » ;
## mode : 0 (ZQSD), 1 (flèches) ou 2 (souris) ; ligne : la ligne choisie dans les menus à choix (0 par défaut).
var frames := 0
var started := 0
var out_path := "/home/shabda/aku_game/.godot/shots/menu_preview.png"
var game


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 1:
		var args := OS.get_cmdline_user_args()
		if args.size() > 0:
			out_path = args[0]
		var screen := args[1] if args.size() > 1 else "commandes"
		var mode := int(args[2]) if args.size() > 2 else ControlScheme.DEFAULT_INDEX
		var line := int(args[3]) if args.size() > 3 else 0
		ControlScheme.setup()
		ControlScheme.chosen = screen != "commandes"
		ScreenMode.chosen = screen != "commandes" and screen != "ecran"
		if ControlScheme.chosen:
			ControlScheme.apply(mode)
		game = load("res://scenes/main.tscn").instantiate()
		root.add_child(game)
		current_scene = game
		game._choice = line
		started = Time.get_ticks_msec()
		match screen:
			"commandes":
				game._show_controls_menu()
			"ecran":
				game._show_screen_menu()
			"gameover":
				game.score = 12480
				game.state = game.State.GAME_OVER
				game._show_game_over("Les spectres ont eu raison de toi…")
			"victoire":
				game.score = 48250
				game.state = game.State.VICTORY
				game._show_victory()
	elif frames > 5 and Time.get_ticks_msec() - started > 2400:   # l'apparition, le décompte du score et le délai de 1,5 s sont finis
		root.get_texture().get_image().save_png(out_path)
		print("Capture : ", out_path, "  taille de la fenêtre : ", root.size)
		quit()
	return false
