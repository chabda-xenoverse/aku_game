class_name HudSweep
extends ColorRect
## Le balayage de wax entre deux niveaux (HUD-07) : `start(durée)` fait traverser l'écran à une bande de cercles de wax
## (shaders/hud_sweep.gdshader). Invisible le reste du temps.

var _mat: ShaderMaterial
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	color = Color.WHITE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/hud_sweep.gdshader")
	material = _mat
	visible = false
	resized.connect(func() -> void: _mat.set_shader_parameter("rect_size", size))


func start(duration: float) -> void:
	if _tween != null:
		_tween.kill()
	_mat.set_shader_parameter("rect_size", size)
	_mat.set_shader_parameter("progress", 0.0)
	visible = true
	_tween = create_tween()
	_tween.tween_method(func(v: float) -> void: _mat.set_shader_parameter("progress", v), 0.0, 1.0, duration)
	_tween.tween_callback(func() -> void: visible = false)


func stop() -> void:
	if _tween != null:
		_tween.kill()
	visible = false
