class_name BossOuidah
extends Boss
## L'Esprit du Phare (Ouidah) : son algorithme, « le faisceau » — au lieu de viser coup par coup, il tire en
## continu le long d'un rayon qui tourne, comme la lumière d'un phare ; il faut se placer hors de sa
## trajectoire plutôt que l'éviter un sort à la fois.
## Modèle CC0 (voir assets/CREDITS.md).

const OUIDAH_MODEL := "res://assets/models/characters/Skeleton_Warrior.glb"
const BEAM_SPEED := 1.6     ## Radians par seconde.
const BEAM_TICK := 0.09     ## Entre deux boules du faisceau.

var _beam_angle := 0.0
var _beam_timer := 0.0
var _beaming := false


func _build() -> void:
	var model := Models.load_scene(OUIDAH_MODEL)
	model.scale = Vector3.ONE * 2.2
	_glow = Models.ghostify(model, Color(0.6, 0.85, 1.0), 0.22)
	Models.play(model, "Idle_Combat", true, 0.85)
	var box := Models.bounds(model)
	model.position = -(box.position + box.size / 2.0) * model.scale
	add_child(model)

	var ring := TorusMesh.new()
	ring.inner_radius = 3.6
	ring.outer_radius = 3.85
	_ring = Fx.mesh(self, ring, Fx.mat(Color(0.7, 0.9, 1.0), 3.5), Vector3.ZERO, Vector3(PI / 2.6, 0.0, 0.0))

	_orbs = Node3D.new()
	add_child(_orbs)
	var orb_mat := Fx.mat(Color(0.85, 0.95, 1.0), 4.0)
	for i in 8:
		var a := TAU * i / 8.0
		Fx.mesh(_orbs, Fx.sphere(0.35, 10), orb_mat, Vector3(cos(a), sin(a), 0.0) * 4.6)

	var light := OmniLight3D.new()
	light.light_color = Color(0.7, 0.9, 1.0)
	light.light_energy = 4.0
	light.omni_range = 18.0
	add_child(light)


## Le faisceau tourne en continu une fois en position, indépendamment du minuteur de volée de la classe de
## base (qui ne sert plus qu'à déclencher le premier passage en mode « faisceau »).
func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not _beaming or absf(position.z - game.boss_hover_z()) >= 1.0:
		return
	var enraged := health < max_health / 2
	_beam_angle += BEAM_SPEED * (1.6 if enraged else 1.0) * stat_mult() * delta
	_beam_timer -= delta * stat_mult()
	if _beam_timer <= 0.0:
		_beam_timer = BEAM_TICK
		var dir := Vector3(sin(_beam_angle), cos(_beam_angle) * 0.6, 1.0)
		game.enemy_beam(position, dir)


func _attack(_enraged: bool) -> void:
	_beaming = true
	_fire_timer = 999.0   # le faisceau tourne tout seul dans _physics_process ; pas de volée classique.
