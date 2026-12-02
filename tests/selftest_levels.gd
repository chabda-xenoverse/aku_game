extends SceneTree
## Test des niveaux JSON (TEC-04) : chaque fichier de `GameConfig.LEVELS` se charge, a un nom, une ville connue et des vagues,
## chaque vague a un type connu, une date croissante, un nombre, une position dans l'avenue et une trajectoire connue ; chaque
## niveau a au plus un boss connu (GameConfig.BOSS_DATA), toujours dans sa dernière vague, et il y a exactement un boss par
## ville (CONT-01/02 : Cotonou couvre deux niveaux mais un seul boss, dans le second). Lancer :
##   godot-4 --headless --path . --script res://tests/selftest_levels.gd
## La dernière ligne doit être « OK ».

const TYPES := ["feu_follet", "esprit_rouge", "boss"]
const PATTERNS := ["linear", "sine", "zigzag", "spiral", "hover"]
const FORMATIONS := ["column", "row"]

var failed := false


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "ÉCHEC ") + what)
	if not ok:
		failed = true


func _initialize() -> void:
	var bosses := 0
	for index in GameConfig.LEVELS.size():
		var path: String = GameConfig.LEVELS[index]
		var text := FileAccess.get_file_as_string(path)
		var data = JSON.parse_string(text)
		_check(data is Dictionary, "%s : le JSON se charge" % path)
		if not data is Dictionary:
			continue
		_check(str(data.get("name", "")) != "", "%s : un nom (« %s »)" % [path, data.get("name", "")])
		_check(City.THEMES.has(str(data.get("city", "cotonou"))), "%s : une ville connue (« %s »)" % [path, data.get("city", "")])
		var waves: Array = data.get("waves", [])
		_check(waves.size() > 0, "%s : %d vagues" % [path, waves.size()])
		var last_time := -1.0
		var ok_types := true
		var ok_order := true
		var ok_fields := true
		var level_bosses := 0
		for i in waves.size():
			var w: Dictionary = waves[i]
			var kind := str(w.get("type", "feu_follet"))
			if not TYPES.has(kind):
				ok_types = false
				print("   type inconnu « %s » (vague %d)" % [kind, i])
			var t := float(w.get("time", -1.0))
			if t < 0.0 or t < last_time:
				ok_order = false
				print("   dates non croissantes à la vague %d" % i)
			last_time = t
			var x := float(w.get("x", 0.0))
			var y := float(w.get("y", 0.0))
			if x < GameConfig.PLAY_MIN.x or x > GameConfig.PLAY_MAX.x or y < GameConfig.PLAY_MIN.y or y > 7.0 \
					or int(w.get("count", 1)) < 1 or not PATTERNS.has(str(w.get("pattern", "linear"))) \
					or not FORMATIONS.has(str(w.get("formation", "column"))):
				ok_fields = false
				print("   champ hors limites à la vague %d : %s" % [i, w])
			if kind == "boss":
				bosses += 1
				level_bosses += 1
				_check(i == waves.size() - 1, "%s : le boss est la dernière vague du niveau" % path)
				_check(GameConfig.BOSS_DATA.has(str(w.get("boss", ""))), "%s : un boss connu (« %s »)" % [path, w.get("boss", "")])
		_check(ok_types, "%s : tous les types sont connus" % path)
		_check(ok_order, "%s : les dates sont croissantes" % path)
		_check(ok_fields, "%s : x, y, nombre, trajectoire et formation sont valides" % path)
		_check(level_bosses <= 1, "%s : au plus un boss (%d)" % [path, level_bosses])
	# Une ville peut couvrir plusieurs niveaux (Cotonou : niveaux 1 et 2) mais n'a qu'un seul boss, dans le dernier.
	_check(bosses == City.THEMES.size(), "un boss par ville (%d sur %d)" % [bosses, City.THEMES.size()])
	print("ÉCHEC" if failed else "OK")
	quit(1 if failed else 0)
