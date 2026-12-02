extends SceneTree
## Test des réglages du joueur (classe Settings, MEN-02a) : valeurs par défaut, aller-retour dans un fichier de test
## (jamais le vrai fichier), valeurs hors limites ramenées dans les bornes, et lecture désactivée sans fenêtre pour que
## les autres tests ne dépendent pas d'un fichier présent sur la machine. Lancer :
##   godot-4 --headless --path . --script res://tests/selftest_settings.gd
## La dernière ligne doit être « OK ».

const TEST_PATH := "user://aku_settings_test.cfg"

var failed := false


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "ÉCHEC ") + what)
	if not ok:
		failed = true


func _initialize() -> void:
	Settings.use_defaults()
	_check(Settings.shake == 100 and Settings.quality == Settings.QUALITY_NORMAL and not Settings.reduce_flashes
			and not Settings.reduce_motion and Settings.hud_scale == 100 and not Settings.high_contrast
			and not Settings.aim_assist and Settings.game_speed == 100 and Settings.seen_tips.is_empty(),
			"valeurs par défaut : secousse 100 %, qualité normale, aucune réduction, HUD 100 %, vitesse 100 %")

	# --- Aller-retour dans un fichier de test --------------------------------------------------
	Settings.shake = 35
	Settings.reduce_flashes = true
	Settings.reduce_motion = true
	Settings.quality = Settings.QUALITY_HIGH
	Settings.hud_scale = 150
	Settings.high_contrast = true
	Settings.aim_assist = true
	Settings.game_speed = 85
	Settings.vibration = false
	Settings.seen_tips = ["tir", "bouclier"]
	_check(Settings.save_to(TEST_PATH), "les réglages s'écrivent dans le fichier de test")
	Settings.use_defaults()
	_check(Settings.shake == 100, "après use_defaults, tout est revenu aux valeurs d'origine")
	_check(Settings.load_from(TEST_PATH), "le fichier de test se relit")
	_check(Settings.shake == 35 and Settings.reduce_flashes and Settings.reduce_motion and Settings.quality == 3
			and Settings.hud_scale == 150 and Settings.high_contrast and Settings.aim_assist and Settings.game_speed == 85
			and not Settings.vibration, "toutes les valeurs reviennent identiques après l'aller-retour")
	_check(Settings.seen_tips == ["tir", "bouclier"] and Settings.has_seen("tir") and not Settings.has_seen("autre"),
			"les conseils déjà vus sont gardés")
	_check(is_equal_approx(Settings.shake_factor(), 0.35) and is_equal_approx(Settings.speed_factor(), 0.85),
			"shake_factor() et speed_factor() donnent des facteurs de 0 à 1")

	# --- Un fichier exotique : valeurs hors limites, mauvais types ---------------------------------
	var cfg := ConfigFile.new()
	cfg.set_value(Settings.SECTION, "shake", 900)
	cfg.set_value(Settings.SECTION, "quality", -4)
	cfg.set_value(Settings.SECTION, "hud_scale", 333)
	cfg.set_value(Settings.SECTION, "game_speed", 5)
	cfg.set_value(Settings.SECTION, "seen_tips", "pas une liste")
	cfg.save(TEST_PATH)
	Settings.load_from(TEST_PATH)
	_check(Settings.shake == 100 and Settings.quality == 1 and Settings.hud_scale == 100 and Settings.game_speed == 80
			and Settings.seen_tips.is_empty(), "valeurs hors limites : ramenées dans les bornes, mauvais types ignorés")

	# --- Fichier absent ----------------------------------------------------------------------------
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	_check(not Settings.load_from(TEST_PATH) and Settings.shake == 100, "fichier absent : on garde les valeurs par défaut")

	# --- Sans fenêtre, le vrai fichier n'est jamais lu (les tests ne dépendent pas de la machine) -----
	Settings.shake = 7
	Settings.use_defaults()
	Settings.ensure_loaded()
	_check(DisplayServer.get_name() != "headless" or Settings.shake == 100, "sans fenêtre : ensure_loaded() ne lit rien")
	Settings.use_defaults()
	print("ÉCHEC" if failed else "OK")
	quit(1 if failed else 0)
