extends SceneTree
## Test des bilans (MEN-04, HUD-07) : le bilan de fin de niveau (esprits vaincus, vies perdues, prime de 1000 points sans coup reçu)
## s'affiche pendant 2,5 s puis le niveau suivant se charge ; les écrans GAME OVER et VICTOIRE montrent le niveau atteint, les
## esprits vaincus, le meilleur score, la bannière « Nouveau record ! » (seulement si le record est battu) et le rang en chapeaux.
## Aucun fichier n'est écrit. Lancer :
##   godot-4 --headless --path . --script res://tests/selftest_endings.gd
## La dernière ligne doit être « OK ».

var game
var failed := false


func _initialize() -> void:
	ControlScheme.setup()
	ControlScheme.apply(1)
	ControlScheme.chosen = true
	ScreenMode.chosen = true
	Settings.use_defaults()
	Records.reset()
	_run()


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "ÉCHEC ") + what)
	if not ok:
		failed = true


func _real(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	game._start_game()

	# --- Bilan de fin de niveau : aucun esprit, aucun coup reçu -----------------------------------------------
	game.waves = []
	game.next_wave = 0
	game.level_hits = 0
	game.level_kills = 4
	game.level_total = 4
	var score_before: int = game.score
	await _real(0.3)
	_check(game.state == game.State.LEVEL_CLEAR, "plus de vague ni d'esprit : le niveau est terminé")
	_check(game.hud._recap.visible, "le bilan de niveau s'affiche")
	_check(game.score == score_before + GameConfig.PERFECT_BONUS, "sans coup reçu : +%d points" % GameConfig.PERFECT_BONUS)
	await _real(GameConfig.RECAP_TIME + GameConfig.SWEEP_TIME + 0.4)
	_check(game.level_index == 1 and game.state == game.State.PLAYING, "puis le niveau suivant se charge (niveau %d)" % (game.level_index + 1))
	_check(not game.hud._recap.visible, "le bilan a disparu")
	_check(game.level_kills == 0 and game.level_total >= 0, "les compteurs du niveau repartent à zéro")

	# --- Bilan avec un coup reçu : pas de prime -------------------------------------------------------------------
	game.waves = []
	game.next_wave = 0
	game.level_hits = 1
	game.level_index = 0
	var s2: int = game.score
	game.state = game.State.PLAYING
	await _real(0.3)
	_check(game.state == game.State.LEVEL_CLEAR and game.score == s2, "avec un coup reçu : pas de prime")
	game.state = game.State.PLAYING

	# --- Écrans de fin ---------------------------------------------------------------------------------------------
	game.kills = 17
	game.level_index = 1
	game.score = 500
	game.state = game.State.GAME_OVER
	game._show_game_over("test")
	var m = game.menu
	_check(m._stats_label.visible and m._stats_label.text.contains("Niveau atteint : 2 sur %d" % GameConfig.LEVELS.size()) and m._stats_label.text.contains("Esprits vaincus : 17"),
			"GAME OVER : niveau atteint et esprits vaincus (« %s »)" % m._stats_label.text.replace("\n", " / "))
	_check(m._stats_label.text.contains("Meilleur score : 000500"), "GAME OVER : meilleur score")
	_check(m._record_label.visible, "premier score : « Nouveau record ! »")
	game.score = 300
	game.state = game.State.GAME_OVER
	game._show_game_over("test 2")
	_check(not m._record_label.visible and m._stats_label.text.contains("Meilleur score : 000500"), "un score plus bas ne bat pas le record (le meilleur reste 000500)")
	game.score = 900
	game.lives = 2
	game.state = game.State.VICTORY
	game._show_victory()
	_check(m._record_label.visible and m._rank.visible and m._rank.rank == 2, "VICTOIRE : record battu et rang de 2 chapeaux (2 vies)")
	game.lives = 5
	game._show_victory()
	_check(m._rank.rank == 3, "le rang ne dépasse pas 3 chapeaux")
	# Les anciens appels (sans bilan) marchent toujours.
	m.show_victory(1234, 0.0)
	_check(m.screen == "victory" and not m._rank.visible and not m._stats_label.visible, "show_victory(score, délai) sans bilan : écran simple")
	m.show_game_over("cause", 10, 0.0)
	_check(m.screen == "game_over" and not m._record_label.visible, "show_game_over(cause, score, délai) sans bilan : écran simple")

	Records.reset()
	Settings.use_defaults()
	print("ÉCHEC" if failed else "OK")
	quit(1 if failed else 0)
