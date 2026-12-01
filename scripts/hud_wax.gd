class_name HudWax
extends ColorRect
## Une bande de wax (shaders/hud_wax.gdshader) : sert de bordure aux cadres du HUD, comme un galon de tissu.

const SHADER := preload("res://shaders/hud_wax.gdshader")

var _mat: ShaderMaterial


## `cell` : taille d'un motif en pixels (une bande de la même hauteur montre une rangée de disques).
func _init(cell := 12.0) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color.WHITE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("cell", cell)
	material = _mat
	resized.connect(func(): _mat.set_shader_parameter("rect_size", size))


## 0 à 1 : assombrit la bande.
func set_shade(value: float) -> void:
	_mat.set_shader_parameter("shade", value)
