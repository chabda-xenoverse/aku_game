class_name HudOrb
extends Control
## La jauge du sort chargé, en bas à gauche : une orbe de verre (shaders/hud_orb.gdshader) qui se remplit d'un
## liquide rose pendant qu'on maintient la touche de tir. Pleine, elle pulse et affiche « PRÊT ».

const SIZE := Vector2(300.0, 104.0)
const ORB := 104.0
const SHADER := preload("res://shaders/hud_orb.gdshader")

var ratio := 0.0
var _mat: ShaderMaterial


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = SIZE
	size = SIZE
	var orb := ColorRect.new()
	orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orb.color = Color.WHITE
	orb.size = Vector2(ORB, ORB)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("liquid_deep", UiStyle.CHARGE.darkened(0.45))
	_mat.set_shader_parameter("liquid_top", UiStyle.CHARGE.lightened(0.45))
	_mat.set_shader_parameter("rim", UiStyle.WAX_YELLOW)
	orb.material = _mat
	add_child(orb)


## `r` : de 0 (rien) à 1 (sort chargé prêt).
func set_ratio(r: float) -> void:
	r = clampf(r, 0.0, 1.0)
	if is_equal_approx(r, ratio):
		return
	var was_full := ratio >= 0.999
	ratio = r
	_mat.set_shader_parameter("fill", r)
	_mat.set_shader_parameter("full", 1.0 if r >= 0.999 else 0.0)
	if (r >= 0.999) != was_full:
		queue_redraw()


func _draw() -> void:
	var x := ORB - 8.0
	HudDraw.text(self, Vector2(x, 46.0), "SORT CHARGÉ", 18, UiStyle.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
	if ratio >= 0.999:
		HudDraw.text(self, Vector2(x, 76.0), "PRÊT !", 28, UiStyle.ACCENT)
	else:
		HudDraw.text(self, Vector2(x, 72.0), "Maintenir %s" % ControlScheme.current()["fire"], 18, UiStyle.TEXT_DIM,
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
