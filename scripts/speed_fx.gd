class_name SpeedFx
extends Node3D
## Les effets de vitesse (FX-01), tous coupés par « Mouvements réduits » (Settings.reduce_motion) et en qualité basse :
##  (a) des traits de vitesse : 40 fines barres additives qui défilent vers la caméra à 1,6 fois la vitesse du décor, autour
##      de l'axe de la caméra (jamais au centre, pour ne pas gêner la visée) ; on les voit d'autant plus que la sorcière
##      se déplace vite en travers ou qu'elle a de niveaux de Vitesse ;
##  (b) le flou radial de PostFx (`speed`) ;
##  (c) la traînée du balai : un ruban additif de 24 segments, violet puis transparent, qui reste en place dans le monde
##      (donc file vers la caméra avec le décor). Pas de `GPUParticles3D.trail_enabled` (non vérifié en Compatibility).

const SHADER := preload("res://shaders/fx_speed.gdshader")
const SPAN := 68.0            ## Profondeur sur laquelle les traits sont répartis.
const Z_FAR := -64.0
const Z_NEAR := 4.0

var amount := 0.0             ## 0 à 1 : intensité actuelle (lue par les tests).
var _witch: Witch
var _camera: Camera3D
var _post: PostFx
var _mm: MultiMesh
var _lines: MultiMeshInstance3D
var _mat: ShaderMaterial
var _line_data: Array[Vector4] = []      ## x, y relatifs à la caméra, z absolu, longueur
var _trail: MeshInstance3D
var _trail_mesh: ImmediateMesh
var _history: Array[Dictionary] = []     ## {pos, t} : où était le bout du balai, et quand
var _clock := 0.0
var _warm_frames := 6                    ## Les premières images (sous le rideau du pré-chauffage) montrent tout une fois.


func setup(witch: Witch, camera: Camera3D, post: PostFx) -> SpeedFx:
	_witch = witch
	_camera = camera
	_post = post
	name = "EffetsDeVitesse"
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = Fx.box(Vector3.ONE)
	_mm.instance_count = GameConfig.SPEED_LINES
	_lines = MultiMeshInstance3D.new()
	_lines.multimesh = _mm
	_lines.material_override = _mat
	_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lines.custom_aabb = AABB(Vector3(-60, -40, -120), Vector3(120, 80, 140))
	add_child(_lines)
	for i in GameConfig.SPEED_LINES:
		_line_data.append(_respawn(Vector4(), true))
	var trail_mat := StandardMaterial3D.new()
	trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trail_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	trail_mat.vertex_color_use_as_albedo = true
	trail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	trail_mat.no_depth_test = false
	trail_mat.disable_fog = true
	_trail_mesh = ImmediateMesh.new()
	_trail = MeshInstance3D.new()
	_trail.mesh = _trail_mesh
	_trail.material_override = trail_mat
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail.custom_aabb = AABB(Vector3(-40, -30, -120), Vector3(80, 60, 140))
	add_child(_trail)
	return self


## Un trait : place autour de l'axe de la caméra (rayon 3,5 à 14 m), profondeur au hasard si `anywhere`, sinon au fond.
func _respawn(d: Vector4, anywhere: bool) -> Vector4:
	var a := randf() * TAU
	var r := randf_range(3.5, 14.0)
	d.x = cos(a) * r
	d.y = sin(a) * r * 0.6
	d.z = randf_range(Z_FAR, Z_NEAR) if anywhere else Z_FAR
	d.w = randf_range(4.0, 8.0)
	return d


## Les effets de mouvement sont-ils permis ?
func motion_allowed() -> bool:
	return Settings.quality >= Settings.QUALITY_NORMAL and not Settings.reduce_motion


func _process(delta: float) -> void:
	_clock += delta
	var warm := _warm_frames > 0
	if warm:
		_warm_frames -= 1
	var wanted := 0.0
	if motion_allowed() and _witch != null and _witch.controls_enabled and not _witch.side_view:
		wanted = clampf(absf(_witch.lateral_ratio()) * 0.75 + 0.07 * _witch.power["vitesse"], 0.0, 1.0)
	if warm:
		wanted = 1.0
	amount = lerpf(amount, wanted, 1.0 - exp(-6.0 * delta))
	_mat.set_shader_parameter("amount", amount)
	_lines.visible = amount > 0.02
	if _post != null:
		_post.speed = amount * 0.3 if motion_allowed() else 0.0      # le rapport donne 0,6 au maximum : trop flou, à 0,3 le décor reste lisible
	if _lines.visible:
		_move_lines(delta)
	_update_trail(warm)


func _move_lines(delta: float) -> void:
	var cam := _camera.global_position
	for i in _line_data.size():
		var d := _line_data[i]
		d.z += GameConfig.SCROLL_SPEED * GameConfig.SPEED_LINES_SPEED * delta
		if d.z > Z_NEAR:
			d = _respawn(d, false)
		_line_data[i] = d
		var basis := Basis().scaled(Vector3(0.05, 0.05, d.w))
		_mm.set_instance_transform(i, Transform3D(basis, Vector3(cam.x + d.x, cam.y + d.y, d.z)))


## La traînée : on note où est le bout du balai, et on dessine le ruban à travers ces points, en les faisant filer avec le décor.
func _update_trail(warm: bool) -> void:
	_trail_mesh.clear_surfaces()
	if _witch == null or not motion_allowed() or not _witch.visible or _witch.on_ground() or not _witch.controls_enabled:
		if not warm:
			_history.clear()
			return
	var tail := _witch.broom_tail() if _witch != null else Vector3.ZERO
	if warm:
		for i in 6:
			_history.append({"pos": tail + Vector3(0.0, 0.0, 0.1 * i), "t": _clock - 0.05 * i})
	elif _history.is_empty() or _clock - float(_history.back()["t"]) > GameConfig.TRAIL_TIME / GameConfig.TRAIL_POINTS:
		_history.append({"pos": tail, "t": _clock})
	while not _history.is_empty() and _clock - float(_history[0]["t"]) > GameConfig.TRAIL_TIME:
		_history.pop_front()
	if _history.size() < 2:
		return
	var cam := _camera.global_position
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for h in _history:
		var age := _clock - float(h["t"])
		var life := 1.0 - clampf(age / GameConfig.TRAIL_TIME, 0.0, 1.0)
		var p: Vector3 = h["pos"] + Vector3(0.0, 0.0, GameConfig.SCROLL_SPEED * age)
		var side := Vector3.FORWARD.cross((cam - p).normalized()).normalized() * 0.5 * 0.14 * life
		_trail_mesh.surface_set_color(Color(0.78, 0.5, 1.0, 0.85 * life))
		_trail_mesh.surface_add_vertex(p + side)
		_trail_mesh.surface_set_color(Color(0.78, 0.5, 1.0, 0.85 * life))
		_trail_mesh.surface_add_vertex(p - side)
	_trail_mesh.surface_end()
