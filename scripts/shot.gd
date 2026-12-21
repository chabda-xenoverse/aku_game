class_name Shot
extends Node3D
## Un projectile : sort de la sorcière (groupe "player_shots") ou boule d'esprit ("enemy_shots").
## Trois allures (voir shaders/fx_bolt.gdshader) :
##   "fire"   : la boule de feu de la sorcière, une goutte de flamme avec sa traîne, qui éclaire la rue ;
##   "arcane" : le sort chargé, une grosse boule d'énergie rose et blanche qui crache des braises ;
##   "curse"  : la boule d'un esprit, violette et menaçante.

var velocity := Vector3.ZERO
var radius := 0.3
var damage := 1
var piercing := false       ## Un sort chargé traverse les esprits.
var hit := {}               ## Ennemis déjà touchés (pour ne frapper qu'une fois en traversant).
var previous := Vector3.ZERO ## Position à l'image d'avant : les sorts vont vite, on teste le segment.
var color := Color.WHITE    ## La couleur du sort, reprise par les effets d'impact.
var homing_target: Node3D = null  ## Un missile (phase 2 des boss, CONT-05) corrige sa trajectoire vers lui.
var homing_turn_rate := 1.5       ## Radians par seconde que `homing_target` peut corriger.

# Boule d'esprit (style "curse", ENN-02) : sa partie visible est dans `_visual`, qu'on agrandit de loin (pour rester lisible à
# 100 m) et qu'on rétrécit tout près de la caméra (pour ne pas faire un énorme blob magenta). La tête du tir, elle, n'est jamais mise à l'échelle.
var _visual: Node3D
var _glow: MeshInstance3D
var _glow_size := 1.0
var _spikes: Node3D
var _camera: Camera3D


## `with_light` : le sort éclaire la rue autour de lui (on ne le met pas sur chaque boule d'un éventail).
static func make(pos: Vector3, vel: Vector3, p_color: Color, size: float, group: String,
		style := "fire", with_light := true) -> Shot:
	var s := Shot.new()
	s.position = pos
	s.previous = pos
	s.velocity = vel
	s.radius = size
	s.color = p_color
	s.add_to_group(group)
	# La tête du sort (-Z) regarde dans le sens du tir.
	var dir := vel.normalized()
	var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	s.basis = Basis.looking_at(dir, up)
	match style:
		"arcane":
			s._build_arcane(size)
		"curse":
			s._build_curse(size)
		_:
			s._build_fire(size, with_light)
	return s


func _build_fire(size: float, with_light: bool) -> void:
	var seed := randf() * 40.0
	var flame := Fx.mesh(self, Effects.ball(), Effects.bolt_material(
			Color(1.0, 0.97, 0.75), Color(1.0, 0.55, 0.1), Color(0.85, 0.12, 0.04), 1.3, 1.0, seed))
	flame.scale = Vector3(size * 1.15, size * 1.15, size * 3.4)
	Effects.glow(self, Vector3.ZERO, Color(1.0, 0.6, 0.2), size * 3.0, 0.6, 3.0, 0.3)
	if with_light:
		Effects.light(self, Vector3.ZERO, Color(1.0, 0.65, 0.3), 0.9, 6.0)


func _build_arcane(size: float) -> void:
	var seed := randf() * 40.0
	var orb := Fx.mesh(self, Effects.ball(), Effects.bolt_material(
			Color(1.0, 0.92, 1.0), Color(1.0, 0.3, 0.9), Color(0.4, 0.1, 0.8), 1.3, 0.5, seed))
	orb.scale = Vector3(size * 0.8, size * 0.8, size * 1.7)
	Effects.glow(self, Vector3.ZERO, Color(1.0, 0.4, 0.95), size * 2.4, 0.6, 2.6, 0.4)
	Effects.light(self, Vector3.ZERO, Color(1.0, 0.4, 0.9), 1.8, 10.0)
	# Des braises roses s'échappent derrière lui et restent sur sa trajectoire.
	var colors := Effects.fade(Color(1.0, 0.85, 1.0), Color(1.0, 0.35, 0.9), Color(0.5, 0.1, 0.6))
	var motion := Effects.particle_motion(Vector3(0, 0, 1), 40.0, 1.0, 5.0, 0.0, 0.5, 0.18, 0.4, colors, 0.0)
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	motion.emission_sphere_radius = size * 0.7
	Effects.emitter(self, Vector3.ZERO, Effects.glow_material(Color.WHITE, 1.8, 2.2), motion, 36, 0.7, false)


## La boule d'un esprit, faite pour se lire sur n'importe quel fond (ENN-02) :
##  - un halo sombre autour d'elle : un additif ne peut qu'éclaircir, donc sur une façade claire la boule se perdait ;
##  - un cœur blanc-vert acide dans une couronne violette, en goutte orientée vers sa trajectoire ;
##  - quatre pointes qui tournent autour de l'axe de tir (3 rad/s) : on ne la confond plus avec un sort de la sorcière.
func _build_curse(size: float) -> void:
	var seed := randf() * 40.0
	_visual = Node3D.new()
	add_child(_visual)
	var halo_mat := Fx.mat(Color(1.0, 1.0, 1.0, 0.85) if Settings.high_contrast else Color(0.05, 0.0, 0.1, 0.55), 0.0, true)
	halo_mat.render_priority = -1          # dessiné avant l'additif, sinon le tri les mélange
	var halo := Fx.mesh(_visual, Effects.ball(), halo_mat)
	halo.scale = Vector3(size * 1.5, size * 1.5, size * 2.3)
	var orb := Fx.mesh(_visual, Effects.ball(), Effects.bolt_material(
			Color(0.88, 1.0, 0.78), Color(0.72, 0.28, 1.0), Color(0.15, 0.05, 0.4), 1.2, 0.7, seed))
	orb.scale = Vector3(size * 1.1, size * 1.1, size * 1.7)
	_spikes = Node3D.new()
	_visual.add_child(_spikes)
	var spike_mat := Fx.mat(Color(0.78, 0.4, 1.0), 3.0)
	for i in 4:
		var a := TAU * i / 4.0
		Fx.mesh(_spikes, Fx.cylinder(0.0, size * 0.3, size * 1.0, 6), spike_mat,
				Vector3(cos(a), sin(a), 0.0) * size * 1.5, Vector3(0.0, 0.0, a - PI / 2.0))
	_glow_size = size * 2.6
	_glow = Effects.glow(self, Vector3.ZERO, Color(0.65, 0.3, 1.0), _glow_size, 0.5, 2.8, 0.2)


## Taille à l'écran : plus grande de loin, nulle tout près de la caméra (ENN-02).
func _update_curse_scale(delta: float) -> void:
	if _camera == null or not is_instance_valid(_camera):
		_camera = get_viewport().get_camera_3d()
		if _camera == null:
			return
	var dist := _camera.global_position.distance_to(global_position)
	var k := clampf(dist / 40.0, 1.0, 2.2) * clampf((dist - 2.0) / 2.4, 0.0, 1.0)
	_visual.scale = Vector3.ONE * k
	_glow.scale = Vector3.ONE * _glow_size * k
	_spikes.rotate_z(3.0 * delta)


func _physics_process(delta: float) -> void:
	if homing_target != null and is_instance_valid(homing_target):
		var to_target := homing_target.position - position
		if to_target.length() > 0.01:
			velocity = velocity.normalized().slerp(to_target.normalized(), clampf(homing_turn_rate * delta, 0.0, 1.0)) * velocity.length()
	previous = position
	position += velocity * delta
	if _visual != null:
		_update_curse_scale(delta)
	var too_far := position.z < -GameConfig.SHOT_RANGE or position.z > GameConfig.DESPAWN_Z
	if too_far or absf(position.x) > 40.0 or absf(position.y) > 30.0:
		queue_free()
