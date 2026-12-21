class_name BossParakou
extends Boss
## L'Esprit du Carrefour (Parakou) : son algorithme, « la charge » — il s'arrête, sa lueur s'emballe pour
## prévenir, puis fonce vers la sorcière comme un train avant de reculer (SOR-préavis : jamais d'attaque
## sans signe). Entre deux charges il tire des gerbes comme à Cotonou, mais jamais de couronne : un seul
## algorithme à la fois, pour qu'on le lise d'un coup d'œil.
## Modèle CC0 (voir assets/CREDITS.md).

const PARAKOU_MODEL := "res://assets/models/characters/Skeleton_Mage.glb"
const CHARGE_DISTANCE := 15.0     ## Mètres gagnés vers la caméra pendant la charge.
const TELEGRAPH_TIME := 0.6       ## Temps de prévenir avant de foncer.

var _charge_phase := "idle"       ## idle, telegraph, dash, retreat
var _charge_t := 0.0
var _charge_cd := 3.5
var _rest_z := 0.0
var _warn: OmniLight3D


func _build() -> void:
	var model := Models.load_scene(PARAKOU_MODEL)
	model.scale = Vector3.ONE * 2.0
	_glow = Models.ghostify(model, Color(1.0, 0.75, 0.35), 0.22)
	Models.play(model, "Spellcasting", true, 0.8)
	var box := Models.bounds(model)
	model.position = -(box.position + box.size / 2.0) * model.scale
	add_child(model)

	var ring := TorusMesh.new()
	ring.inner_radius = 3.6
	ring.outer_radius = 3.85
	_ring = Fx.mesh(self, ring, Fx.mat(Color(1.0, 0.65, 0.2), 3.0), Vector3.ZERO, Vector3(PI / 2.6, 0.0, 0.0))

	_orbs = Node3D.new()
	add_child(_orbs)
	var orb_mat := Fx.mat(Color(1.0, 0.8, 0.4), 4.0)
	for i in 8:
		var a := TAU * i / 8.0
		Fx.mesh(_orbs, Fx.sphere(0.35, 10), orb_mat, Vector3(cos(a), sin(a), 0.0) * 4.6)

	_warn = OmniLight3D.new()
	_warn.light_color = Color(1.0, 0.4, 0.1)
	_warn.light_energy = 0.0
	_warn.omni_range = 16.0
	add_child(_warn)


func _move(delta: float, hover_z: float) -> void:
	if _charge_phase == "idle":
		position.z = move_toward(position.z, hover_z, GameConfig.BOSS_ENTER_SPEED * delta)
		position.x = 6.0 * sin(_elapsed * 0.45)
		position.y = (-0.2 + 0.9 * sin(_elapsed * 0.7)) if game.side_view else (2.5 + 3.0 * sin(_elapsed * 0.7))
		if absf(position.z - hover_z) < 1.0:
			_rest_z = hover_z
			_charge_cd -= delta * stat_mult()
			if _charge_cd <= 0.0:
				_charge_phase = "telegraph"
				_charge_t = TELEGRAPH_TIME
		return
	match _charge_phase:
		"telegraph":
			_charge_t -= delta
			_warn.light_energy = 5.0 * (1.0 - _charge_t / TELEGRAPH_TIME)
			if _charge_t <= 0.0:
				_charge_phase = "dash"
				game.hud.toast("Il charge !", Color(1.0, 0.5, 0.2))
		"dash":
			position.z = move_toward(position.z, _rest_z + CHARGE_DISTANCE, GameConfig.BOSS_ENTER_SPEED * 3.5 * delta)
			if position.z >= _rest_z + CHARGE_DISTANCE - 0.2:
				_charge_phase = "retreat"
				game.shake(0.15)
		"retreat":
			_warn.light_energy = maxf(_warn.light_energy - delta * 10.0, 0.0)
			position.z = move_toward(position.z, _rest_z, GameConfig.BOSS_ENTER_SPEED * delta)
			if absf(position.z - _rest_z) < 0.2:
				_charge_phase = "idle"
				_charge_cd = 3.5


func _attack(enraged: bool) -> void:
	_fire_timer = 1.0 if enraged else 1.5
	if _charge_phase == "idle":
		game.enemy_spread(position, 5 if enraged else 3, 0.12)
