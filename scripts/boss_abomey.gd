class_name BossAbomey
extends Boss
## L'Esprit du Palais (Abomey) : son algorithme, « la garde » — il s'entoure d'un bouclier qui le rend
## invulnérable et fait venir deux petits esprits à sa garde ; il faut d'abord vaincre la garde pour qu'il
## redevienne vulnérable, plutôt que de l'affaiblir coup après coup comme les autres.
## Modèle CC0 (voir assets/CREDITS.md).

const ABOMEY_MODEL := "res://assets/models/characters/Skeleton_Mage.glb"

var guard_cooldown := 7.0
var guard_time := 9.0        ## Durée maximum du bouclier (il tombe avant si la garde est vaincue).

var _guard_cd := 4.0
var _guarded := false
var _guard_t := 0.0
var _minions: Array[Spirit] = []


func setup(p_game, y: float, kind := "abomey") -> void:
	super.setup(p_game, y, kind)
	# Son potentiel de garde grandit aussi à chaque niveau (CONT-03/04) : plus fréquente et plus longue.
	var lvl: int = game.level_index
	guard_cooldown = maxf(7.0 - 0.6 * lvl, 2.5)
	guard_time = clampf(9.0 + 1.0 * lvl, 9.0, 14.0)
	_guard_cd = guard_cooldown * 0.6


func _build() -> void:
	var model := Models.load_scene(ABOMEY_MODEL)
	model.scale = Vector3.ONE * 2.0
	_glow = Models.ghostify(model, Color(1.0, 0.55, 0.3), 0.22)
	Models.play(model, "Spellcasting", true, 0.75)
	var box := Models.bounds(model)
	model.position = -(box.position + box.size / 2.0) * model.scale
	add_child(model)

	var ring := TorusMesh.new()
	ring.inner_radius = 3.6
	ring.outer_radius = 3.85
	_ring = Fx.mesh(self, ring, Fx.mat(Color(1.0, 0.45, 0.25), 3.0), Vector3.ZERO, Vector3(PI / 2.6, 0.0, 0.0))

	_orbs = Node3D.new()
	add_child(_orbs)
	var orb_mat := Fx.mat(Color(1.0, 0.6, 0.35), 4.0)
	for i in 8:
		var a := TAU * i / 8.0
		Fx.mesh(_orbs, Fx.sphere(0.35, 10), orb_mat, Vector3(cos(a), sin(a), 0.0) * 4.6)

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.3)
	light.light_energy = 4.0
	light.omni_range = 16.0
	add_child(light)

	_shield_mesh = Fx.mesh(self, Fx.sphere(3.4, 20), Effects.shield_material(Color(1.0, 0.7, 0.3)), Vector3.ZERO)
	_shield_mesh.visible = false


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _guarded:
		_guard_t -= delta
		_minions = _minions.filter(func(s): return is_instance_valid(s) and not s.is_queued_for_deletion())
		if _minions.is_empty() or _guard_t <= 0.0:
			_drop_guard()
	elif absf(position.z - game.boss_hover_z()) < 1.0:
		_guard_cd -= delta * stat_mult()
		if _guard_cd <= 0.0:
			_raise_guard()


## Son propre bouclier (la garde) remplace le bouclier générique de la classe de base.
func _has_own_shield() -> bool:
	return true


func _raise_guard() -> void:
	_guarded = true
	_guard_t = guard_time
	_shield_mesh.visible = true
	game.hud.toast("Il appelle sa garde !", Color(1.0, 0.55, 0.3))
	for side in [-1.0, 1.0]:
		_minions.append(game.spawn_minion("feu_follet", "hover", position + Vector3(side * 4.0, 0.0, 3.0)))


func _drop_guard() -> void:
	_guarded = false
	_shield_mesh.visible = false
	_guard_cd = guard_cooldown
	for m in _minions:
		if is_instance_valid(m) and not m.is_queued_for_deletion():
			m.queue_free()
	_minions.clear()


## Invulnérable tant que la garde tient (il faut d'abord la vaincre).
func take_damage(amount: int) -> bool:
	if _guarded:
		return false
	return super.take_damage(amount)


func _attack(enraged: bool) -> void:
	_fire_timer = 0.9 if enraged else 1.4
	if not _guarded:
		game.enemy_spread(position, 5 if enraged else 3, 0.12)
