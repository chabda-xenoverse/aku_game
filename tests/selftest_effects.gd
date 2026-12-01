extends SceneTree
## Test des effets d'attaque : chaque effet se fabrique, puis se détruit tout seul (rien ne traîne dans la
## scène) ; les sorts ont les trois allures et regardent dans le sens du tir ; la caméra tremble puis se calme.
## (Les shaders ne sont compilés qu'avec une vraie fenêtre : voir tools/preview_fx.gd pour les regarder.) Lancer :
##   godot-4 --headless --path . --script res://tests/selftest_effects.gd
## La dernière ligne doit être « OK ».

var failed := false
var holder: Node3D
var game
var frames := 0
var started_at := 0.0


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "ÉCHEC ") + what)
	if not ok:
		failed = true


func _initialize() -> void:
	ControlScheme.setup()
	ControlScheme.chosen = true
	ScreenMode.chosen = true
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	holder = Node3D.new()
	root.add_child(holder)

	# --- Les sorts ---------------------------------------------------------------------
	for style in ["fire", "arcane", "curse"]:
		var dir := Vector3(0.3, 0.1, -1.0).normalized()
		var shot := Shot.make(Vector3.ZERO, dir * 80.0, Color(1.0, 0.7, 0.25), 0.35, "player_shots", style)
		holder.add_child(shot)
		_check(shot.get_child_count() >= 2, "sort « %s » : il a un corps et un halo" % style)
		_check((shot.basis * Vector3.FORWARD).dot(dir) > 0.999, "sort « %s » : sa tête regarde dans le sens du tir" % style)
		_check(shot.color == Color(1.0, 0.7, 0.25), "sort « %s » : il garde sa couleur pour l'impact" % style)
	var vertical := Shot.make(Vector3.ZERO, Vector3(0, 80, 0), Color.WHITE, 0.3, "player_shots")
	holder.add_child(vertical)
	_check(is_finite(vertical.basis.get_scale().x) and vertical.basis.get_scale().x > 0.5, "sort tiré droit vers le haut : pas de repère cassé")

	# --- Les effets composés --------------------------------------------------------------
	var made: Array[FxLife] = [
		Effects.muzzle(holder, Vector3.ZERO, Color.ORANGE),
		Effects.muzzle(holder, Vector3.ZERO, Color.MAGENTA, true),
		Effects.impact(holder, Vector3.ZERO, Color.GREEN, Vector3.BACK),
		Effects.impact(holder, Vector3.ZERO, Color.MAGENTA, Vector3.BACK, true),
		Effects.clash(holder, Vector3.ZERO, Color.VIOLET),
		Effects.pickup(holder, Vector3.ZERO, Color.CYAN),
		Effects.shockwave(holder, Vector3.ZERO, Color.BLUE, 5.0),
		Effects.explosion(holder, Vector3.ZERO, Color.RED, 4.0),
		Effects.explosion(holder, Vector3.ZERO, Color.RED, 20.0),
	]
	for fx in made:
		_check(fx != null and fx.get_parent() == holder and fx.get_child_count() >= 1, "effet fabriqué : %d éléments, durée %.2f s" % [fx.get_child_count(), fx.duration])
	var shaken := [0.0]
	var boss_fx := Effects.boss_death(holder, Vector3.ZERO, Color.CYAN, func(a: float): shaken[0] += a)
	started_at = Time.get_ticks_msec() / 1000.0
	_check(boss_fx != null, "la mort du boss se fabrique")

	# --- La secousse de la caméra ---------------------------------------------------------------
	game.shake(0.7)
	game.shake(0.7)
	_check(is_equal_approx(game._trauma, 1.0), "les secousses s'additionnent mais ne dépassent pas 1")
	root.set_meta("shaken", shaken)


func _process(delta: float) -> bool:
	frames += 1
	var waited := Time.get_ticks_msec() / 1000.0 - started_at
	# Les effets durent au plus ~2,6 s (la mort du boss) : on attend qu'ils aient tous disparu.
	var fx_left := holder.get_children().filter(func(n): return n is FxLife).size()
	if fx_left > 0 and waited < 6.0:
		return false
	_check(fx_left == 0, "tous les effets se sont détruits tout seuls (après %.1f s)" % waited)
	var shaken: Array = root.get_meta("shaken")
	_check(shaken[0] > 1.0, "la mort du boss a fait trembler la caméra (total %.2f)" % shaken[0])
	_check(game._trauma < 1.0, "la secousse retombe avec le temps")
	print("ÉCHEC" if failed else "OK")
	quit(1 if failed else 0)
	return false
