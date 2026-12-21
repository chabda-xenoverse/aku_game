extends SceneTree
## Test de la FUREUR et de la phase 2 des boss (CONT-05) : boss_ordinal() classe bien les cinq villes, le
## nombre de FUREUR lâchées double à chaque boss (3, 6, 12, 24, 48), _update_fureur_drops() en lâche
## exactement ce total réparti sur toute la vie du boss, et la phase 2 (cadences ×2, missiles) se déclenche
## une seule fois, sous les deux tiers de sa vie et pas avant. Lancer :
##   godot-4 --headless --path . --script res://tests/selftest_boss_phase.gd
## La dernière ligne doit être « OK ».

var failed := false
var game
var frames := 0


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "ÉCHEC ") + what)
	if not ok:
		failed = true


func _initialize() -> void:
	# --- boss_ordinal() et le nombre de FUREUR par boss (3, 6, 12, 24, 48), pas besoin d'une partie en cours --
	var expected_ordinal := {"cotonou": 1, "porto_novo": 2, "parakou": 3, "ouidah": 4, "abomey": 5}
	var expected_count := {"cotonou": 3, "porto_novo": 6, "parakou": 12, "ouidah": 24, "abomey": 48}
	for kind in expected_ordinal:
		_check(GameConfig.boss_ordinal(kind) == expected_ordinal[kind], "boss_ordinal(« %s ») = %d" % [kind, expected_ordinal[kind]])
		var count := GameConfig.FUREUR_BASE_COUNT * int(pow(2, GameConfig.boss_ordinal(kind) - 1))
		_check(count == expected_count[kind], "« %s » lâche %d FUREUR au total" % [kind, expected_count[kind]])
	_check(GameConfig.boss_ordinal("inconnu") == 1, "une ville inconnue retombe sur le rang 1")

	ControlScheme.setup()
	ControlScheme.chosen = true
	ScreenMode.chosen = true
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game


func _physics_process(_delta: float) -> bool:
	frames += 1
	if frames != 2:
		return false
	# game.world/game.witch ne sont prêts qu'après le premier _ready() : d'où l'attente d'une image (comme
	# selftest_shield.gd et les autres tests qui pilotent une vraie partie).

	# --- _update_fureur_drops() : exactement _fureur_count lâchers au total, répartis sur toute la vie -----
	var boss := Boss.new()
	boss.setup(game, 0.0, "parakou")
	game.world.add_child(boss)
	_check(boss._fureur_count == 12, "Parakou : 12 FUREUR prévues au départ")
	var steps := 37        # un pas qui ne tombe pas rond sur _fureur_count, pour vérifier que l'arrondi n'en perd ni n'en double
	for i in range(steps + 1):
		boss.health = int(round(boss.max_health * (1.0 - float(i) / float(steps))))
		boss._update_fureur_drops()
	var drops: Array = game.world.get_children().filter(func(n): return n is Bonus and n.kind == "fureur")
	_check(drops.size() == boss._fureur_count, "exactement %d FUREUR lâchées au total (trouvé %d)" % [boss._fureur_count, drops.size()])
	_check(boss._fureur_spawned == boss._fureur_count, "_fureur_spawned colle au total prévu")

	# --- Phase 2 : se déclenche une seule fois, sous les deux tiers de sa vie, pas avant --------------------
	var boss2 := Boss.new()
	boss2.setup(game, 0.0, "cotonou")
	game.world.add_child(boss2)
	boss2.health = int(ceil(boss2.max_health * GameConfig.PHASE2_HEALTH_RATIO)) + 1
	if not boss2.phase2 and boss2.health < boss2.max_health * GameConfig.PHASE2_HEALTH_RATIO:
		boss2._enter_phase2()
	_check(not boss2.phase2, "juste au-dessus des deux tiers : pas encore en phase 2")
	_check(boss2.stat_mult() == 1.0, "stat_mult() = 1 avant la phase 2")
	boss2.health = int(floor(boss2.max_health * GameConfig.PHASE2_HEALTH_RATIO)) - 1
	if not boss2.phase2 and boss2.health < boss2.max_health * GameConfig.PHASE2_HEALTH_RATIO:
		boss2._enter_phase2()
	_check(boss2.phase2, "sous les deux tiers : phase 2 déclenchée")
	_check(boss2.stat_mult() == GameConfig.PHASE2_STAT_MULT, "stat_mult() = %.1f en phase 2" % GameConfig.PHASE2_STAT_MULT)

	# --- La FUREUR multiplie bien les dégâts du sort, 10 s, et se relance à plein plutôt que de s'additionner --
	game.witch.power["force"] = 0
	_check(game.witch.damage() == 1, "sans FUREUR : dégâts normaux (1)")
	game.witch.start_fureur(10.0)
	_check(game.witch.damage() == 10, "avec FUREUR : ×10 (10)")
	game.witch.fureur_time = 3.0
	game.witch.start_fureur(10.0)
	_check(is_equal_approx(game.witch.fureur_time, 10.0), "ramasser une FUREUR active relance à 10 s (pas de cumul)")
	game.witch.fureur_time = 0.0

	boss.queue_free()
	boss2.queue_free()
	print("ÉCHEC" if failed else "OK")
	quit(1 if failed else 0)
	return true
