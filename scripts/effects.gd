class_name Effects
extends RefCounted
## Les effets des attaques : éclairs de tir, impacts, explosions, ondes de choc, étincelles, braises, fumée.
## Tout est fabriqué en code avec les shaders shaders/fx_*.gdshader, et s'additionne à l'image (lueur / bloom).
## Chaque effet composé est un FxLife : il se détruit tout seul quand il est fini.

const GLOW := preload("res://shaders/fx_glow.gdshader")
const SMOKE := preload("res://shaders/fx_smoke.gdshader")
const RING := preload("res://shaders/fx_ring.gdshader")
const BOLT := preload("res://shaders/fx_bolt.gdshader")
const FIRE := preload("res://shaders/fx_fire.gdshader")
const SHIELD := preload("res://shaders/fx_shield.gdshader")

static var _quad: QuadMesh
static var _ball: SphereMesh


# --- Pièces de base ------------------------------------------------------------------

static func quad() -> QuadMesh:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2.ONE
	return _quad


static func ball() -> SphereMesh:
	if _ball == null:
		_ball = Fx.sphere(1.0, 20)
	return _ball


static func glow_material(color: Color, energy := 3.0, falloff := 2.0, core := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = GLOW
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("energy", energy)
	m.set_shader_parameter("falloff", falloff)
	m.set_shader_parameter("core", core)
	return m


static func bolt_material(hot: Color, mid: Color, cold: Color, energy := 3.5, stretch := 1.0, seed := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = BOLT
	m.set_shader_parameter("hot", hot)
	m.set_shader_parameter("mid", mid)
	m.set_shader_parameter("cold", cold)
	m.set_shader_parameter("energy", energy)
	m.set_shader_parameter("stretch", stretch)
	m.set_shader_parameter("seed", seed)
	return m


static func shield_material(color: Color, energy := 2.5) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHIELD
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("energy", energy)
	return m


## Une tache de lumière douce tournée vers la caméra (`size` en mètres).
static func glow(parent: Node3D, pos: Vector3, color: Color, size: float, energy := 3.0, falloff := 2.0, core := 0.0) -> MeshInstance3D:
	var mi := Fx.mesh(parent, quad(), glow_material(color, energy, falloff, core), pos)
	mi.scale = Vector3.ONE * size
	return mi


## Un anneau qui grandit (réglé ensuite avec le paramètre `progress` de son matériau).
static func ring(parent: Node3D, pos: Vector3, color: Color, size: float, energy := 3.0) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = RING
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("energy", energy)
	var mi := Fx.mesh(parent, quad(), m, pos)
	mi.scale = Vector3.ONE * size
	return mi


static func light(parent: Node3D, pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.position = pos
	parent.add_child(l)
	return l


static func _life(parent: Node3D, pos: Vector3, duration: float) -> FxLife:
	var fx := FxLife.new()
	fx.position = pos
	fx.duration = duration
	parent.add_child(fx)
	return fx


# --- Particules ----------------------------------------------------------------------

## Dégradé de couleur d'une particule au fil de sa vie : trois couleurs (l'alpha de la dernière s'éteint).
static func fade(c0: Color, c1: Color, c2: Color) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([c0, c1, Color(c2, 0.0)])
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


## Taille d'une particule au fil de sa vie : (début, fin) en part de sa taille.
static func size_curve(start: float, end: float) -> CurveTexture:
	var c := Curve.new()
	c.add_point(Vector2(0.0, start))
	c.add_point(Vector2(1.0, end))
	var t := CurveTexture.new()
	t.curve = c
	return t


static func particle_motion(dir: Vector3, spread: float, speed_min: float, speed_max: float, gravity: float,
		damping: float, size_min: float, size_max: float, colors: GradientTexture1D, shrink := 0.0) -> ParticleProcessMaterial:
	var pm := ParticleProcessMaterial.new()
	pm.direction = dir if dir != Vector3.ZERO else Vector3.UP
	pm.spread = spread
	pm.initial_velocity_min = speed_min
	pm.initial_velocity_max = speed_max
	pm.gravity = Vector3(0.0, gravity, 0.0)
	pm.damping_min = damping
	pm.damping_max = damping
	pm.scale_min = size_min
	pm.scale_max = size_max
	pm.color_ramp = colors
	pm.scale_curve = size_curve(1.0, shrink)
	return pm


static func emitter(parent: Node3D, pos: Vector3, material: ShaderMaterial, motion: ParticleProcessMaterial,
		amount: int, lifetime: float, one_shot := true) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.position = pos
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = one_shot
	p.explosiveness = 1.0 if one_shot else 0.0
	p.local_coords = false            # les particules restent où elles sont nées quand l'effet bouge
	p.process_material = motion
	p.draw_pass_1 = quad()
	p.material_override = material
	p.visibility_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80))
	p.emitting = true
	parent.add_child(p)
	return p


## Des étincelles : petits points très lumineux qui jaillissent puis retombent.
static func sparks(parent: Node3D, pos: Vector3, color: Color, count: int, dir: Vector3, spread: float,
		speed_min: float, speed_max: float, lifetime := 0.6, size := 0.16, gravity := -9.0) -> GPUParticles3D:
	var colors := fade(Color(1.0, 0.97, 0.85), color.lerp(Color(1.0, 0.8, 0.4), 0.3), color.darkened(0.4))
	var motion := particle_motion(dir, spread, speed_min, speed_max, gravity, 1.2, size * 0.7, size, colors, 0.15)
	return emitter(parent, pos, glow_material(Color.WHITE, 2.4, 2.6), motion, count, lifetime)


## Des braises : plus lentes et plus rouges, elles montent et s'éteignent.
static func embers(parent: Node3D, pos: Vector3, color: Color, count: int, radius: float, lifetime := 1.1) -> GPUParticles3D:
	var colors := fade(Color(1.0, 0.85, 0.5), color, color.darkened(0.6))
	var motion := particle_motion(Vector3.UP, 180.0, radius * 0.4, radius * 1.4, 1.5, 1.0, 0.1, 0.2, colors, 0.0)
	return emitter(parent, pos, glow_material(Color.WHITE, 1.8, 2.2), motion, count, lifetime)


## De la fumée : des bouffées sombres qui grossissent en s'élevant.
static func smoke(parent: Node3D, pos: Vector3, count: int, radius: float, lifetime := 1.4) -> GPUParticles3D:
	var colors := fade(Color(0.16, 0.11, 0.2, 0.55), Color(0.1, 0.07, 0.14, 0.4), Color(0.08, 0.05, 0.1))
	var motion := particle_motion(Vector3.UP, 120.0, radius * 0.15, radius * 0.5, 0.8, 1.5, radius * 0.5, radius * 0.9, colors, 1.0)
	motion.scale_curve = size_curve(0.4, 1.4)
	var m := ShaderMaterial.new()
	m.shader = SMOKE
	return emitter(parent, pos, m, motion, count, lifetime)


# --- Effets composés -------------------------------------------------------------------

## Un petit nuage de poussière latéritique (atterrissage de la sorcière, SOR-07) : 8 bouffées brun-rouge qui montent et s'étalent.
static func dust(parent: Node3D, pos: Vector3) -> FxLife:
	var fx := _life(parent, pos, 1.0)
	var colors := fade(Color(0.55, 0.26, 0.14, 0.55), Color(0.45, 0.22, 0.12, 0.4), Color(0.4, 0.2, 0.1))
	var motion := particle_motion(Vector3.UP, 80.0, 0.6, 1.6, 0.3, 1.8, 0.5, 0.9, colors, 1.0)
	motion.scale_curve = size_curve(0.4, 1.5)
	var m := ShaderMaterial.new()
	m.shader = SMOKE
	emitter(fx, Vector3.ZERO, m, motion, 8, 0.8)
	return fx


## Éclair au départ d'un sort, au bout du balai.
static func muzzle(parent: Node3D, pos: Vector3, color: Color, charged := false) -> FxLife:
	var fx := _life(parent, pos, 0.3)
	var s := 2.0 if charged else 0.9
	var flash := glow(fx, Vector3.ZERO, Color(1.0, 0.95, 0.8).lerp(color, 0.3), s, 2.2, 2.2, 0.8)
	var lamp := light(fx, Vector3.ZERO, color, 1.8 if charged else 0.9, 6.0 if charged else 4.0)
	sparks(fx, Vector3.ZERO, color, 10 if charged else 5, Vector3(0, 0, -1), 35.0, 5.0, 14.0, 0.3, 0.12, -4.0)
	fx.on_update = func(e: float) -> void:
		var k := clampf(e / 0.14, 0.0, 1.0)
		flash.scale = Vector3.ONE * s * lerpf(0.6, 1.2, k)
		flash.get_active_material(0).set_shader_parameter("energy", 2.2 * (1.0 - k))
		lamp.light_energy = (1.8 if charged else 0.9) * (1.0 - k)
	return fx


## Un sort qui touche un esprit : éclair blanc, anneau, étincelles renvoyées vers la caméra.
static func impact(parent: Node3D, pos: Vector3, color: Color, back: Vector3, big := false) -> FxLife:
	var fx := _life(parent, pos, 0.55)
	var s := 2.6 if big else 1.3
	var flash := glow(fx, Vector3.ZERO, Color(1.0, 0.95, 0.85), s, 2.6, 2.0, 0.9)
	var wave := ring(fx, Vector3.ZERO, color.lerp(Color.WHITE, 0.4), s * 1.8, 2.0)
	var lamp := light(fx, Vector3.ZERO, color.lerp(Color.WHITE, 0.3), 1.8 if big else 1.0, 6.0 if big else 4.0)
	sparks(fx, Vector3.ZERO, color, 18 if big else 9, back, 50.0, 6.0, 16.0, 0.4, 0.14 if not big else 0.2)
	fx.on_update = func(e: float) -> void:
		var k := clampf(e / 0.12, 0.0, 1.0)
		flash.scale = Vector3.ONE * s * lerpf(0.5, 1.15, k)
		flash.get_active_material(0).set_shader_parameter("energy", 2.6 * (1.0 - k))
		wave.get_active_material(0).set_shader_parameter("progress", clampf(e / 0.4, 0.0, 1.0))
		lamp.light_energy = (1.8 if big else 1.0) * maxf(1.0 - e / 0.15, 0.0)
	return fx


## Deux sorts qui s'annulent : un éclat vif et une petite onde.
static func clash(parent: Node3D, pos: Vector3, color: Color) -> FxLife:
	var fx := _life(parent, pos, 0.5)
	var flash := glow(fx, Vector3.ZERO, Color(1.0, 0.9, 1.0), 1.8, 2.4, 2.0, 0.9)
	var wave := ring(fx, Vector3.ZERO, color, 3.0, 2.0)
	sparks(fx, Vector3.ZERO, color, 12, Vector3.UP, 180.0, 4.0, 11.0, 0.4, 0.13, -6.0)
	fx.on_update = func(e: float) -> void:
		var k := clampf(e / 0.14, 0.0, 1.0)
		flash.scale = Vector3.ONE * 1.8 * lerpf(0.5, 1.2, k)
		flash.get_active_material(0).set_shader_parameter("energy", 2.4 * (1.0 - k))
		wave.get_active_material(0).set_shader_parameter("progress", clampf(e / 0.4, 0.0, 1.0))
	return fx


## Un bonus ramassé : une onde douce et des étincelles qui montent.
static func pickup(parent: Node3D, pos: Vector3, color: Color) -> FxLife:
	var fx := _life(parent, pos, 0.9)
	var flash := glow(fx, Vector3.ZERO, color.lerp(Color.WHITE, 0.4), 3.0, 2.0, 2.0, 0.6)
	var wave := ring(fx, Vector3.ZERO, color, 6.0, 2.0)
	sparks(fx, Vector3.ZERO, color, 16, Vector3.UP, 70.0, 2.0, 6.0, 0.8, 0.14, 1.5)
	fx.on_update = func(e: float) -> void:
		var k := clampf(e / 0.25, 0.0, 1.0)
		flash.scale = Vector3.ONE * 3.0 * lerpf(0.6, 1.1, k)
		flash.get_active_material(0).set_shader_parameter("energy", 2.0 * (1.0 - k))
		wave.get_active_material(0).set_shader_parameter("progress", clampf(e / 0.6, 0.0, 1.0))
	return fx


## Une onde de choc seule (le bouclier qui s'active par exemple).
static func shockwave(parent: Node3D, pos: Vector3, color: Color, size: float) -> FxLife:
	var fx := _life(parent, pos, 0.7)
	var wave := ring(fx, Vector3.ZERO, color, size, 1.4)
	fx.on_update = func(e: float) -> void:
		wave.get_active_material(0).set_shader_parameter("progress", clampf(e / 0.6, 0.0, 1.0))
	return fx


## Une explosion : éclair blanc, boule de feu qui bouillonne puis se dissout, onde de choc, étincelles qui
## retombent, braises, fumée, et une vraie lumière qui éclaire la rue un instant. `size` : à peu près le diamètre.
static func explosion(parent: Node3D, pos: Vector3, color: Color, size: float) -> FxLife:
	var fx := _life(parent, pos, 1.7)
	# FX-05 : un cœur plus coloré (il écrasait tout en blanc pur), un éclair plafonné (taille 6 au lieu de 9, énergie 1,6 au
	# lieu de 2,6) pour que les grosses explosions n'éblouissent pas la moitié de l'écran. « Réduire les flashs » : moitié moins.
	var calm := 0.5 if Settings.reduce_flashes else 1.0
	var hot := Color(1.0, 0.85, 0.6).lerp(color, 0.2)
	var flash_size := minf(size, 6.0) * 2.4 * (0.6 if Settings.reduce_flashes else 1.0)
	var flash_energy := 1.6 * calm
	var flash := glow(fx, Vector3.ZERO, hot, flash_size, flash_energy, 2.0, 0.9)

	var fire_mat := ShaderMaterial.new()
	fire_mat.shader = FIRE
	fire_mat.set_shader_parameter("energy", 1.2)
	fire_mat.set_shader_parameter("hot", Color(1.0, 0.95, 0.8).lerp(color, 0.15))
	fire_mat.set_shader_parameter("mid", color.lerp(Color(1.0, 0.6, 0.15), 0.35))
	fire_mat.set_shader_parameter("cold", color.darkened(0.6))
	fire_mat.set_shader_parameter("seed", randf() * 50.0)
	var fireball := Fx.mesh(fx, ball(), fire_mat)

	var wave := ring(fx, Vector3.ZERO, color.lerp(Color.WHITE, 0.35), size * 2.4, 1.4)
	var lamp_energy := (2.0 + size * 0.25) * calm
	var lamp := light(fx, Vector3.ZERO, color.lerp(Color(1.0, 0.7, 0.4), 0.4), lamp_energy, size * 5.0)

	sparks(fx, Vector3.ZERO, color, int(14 + size * 3.0), Vector3.UP, 180.0, size * 2.5, size * 6.0, 0.8, 0.16 + size * 0.02)
	embers(fx, Vector3.ZERO, color, int(8 + size * 2.0), size * 1.0)
	smoke(fx, Vector3.ZERO, int(5 + size), size * 0.8)

	fx.on_update = func(e: float) -> void:
		var kf := clampf(e / 0.14, 0.0, 1.0)
		flash.scale = Vector3.ONE * flash_size * lerpf(0.5, 1.2, kf)
		flash.get_active_material(0).set_shader_parameter("energy", flash_energy * (1.0 - kf))
		var p := clampf(e / 0.75, 0.0, 1.0)
		fireball.scale = Vector3.ONE * size * lerpf(0.35, 0.62, 1.0 - pow(1.0 - p, 2.0))
		fire_mat.set_shader_parameter("progress", p)
		fireball.visible = p < 1.0
		wave.get_active_material(0).set_shader_parameter("progress", clampf(e / 0.5, 0.0, 1.0))
		lamp.light_energy = lamp_energy * exp(-e * 7.0)
	return fx


## La mort du boss : une série d'explosions autour de lui, de plus en plus fortes, et un grand éclat final.
## `shake` : fonction appelée avec une force de secousse de caméra ; `on_final` (facultatif) : appelée au grand éclat final
## (le jeu y met un ralenti, FX-03).
## FX-05 : une explosion toutes les 0,34 s (≈ 2,9 par seconde, sous la limite de 3 flashs par seconde sur une grande surface ;
## c'était toutes les 0,17 s, soit 6 par seconde), et le grand éclat final à la fin de la série.
const BOSS_BLAST_INTERVAL := 0.34

static func boss_death(parent: Node3D, pos: Vector3, color: Color, shake: Callable, on_final := Callable()) -> FxLife:
	var series_end := 9 * BOSS_BLAST_INTERVAL
	var fx := _life(parent, pos, series_end + 1.0)
	var state := {"next": 0}
	fx.on_update = func(e: float) -> void:
		while state["next"] < 9 and e >= state["next"] * BOSS_BLAST_INTERVAL:
			var i: int = state["next"]
			state["next"] = i + 1
			var offset := Vector3(randf_range(-6, 6), randf_range(-5, 5), randf_range(-3, 3))
			Effects.explosion(parent, pos + offset, color, 7.0 + i)
			if shake.is_valid():
				shake.call(0.25 + 0.05 * i)
		if state["next"] == 9 and e >= series_end:
			state["next"] = 10
			Effects.explosion(parent, pos, Color(1.0, 0.9, 0.7).lerp(color, 0.3), 16.0)
			if shake.is_valid():
				shake.call(1.0)
			if on_final.is_valid():
				on_final.call()
	return fx
