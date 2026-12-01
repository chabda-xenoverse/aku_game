class_name MenuDisc
extends Control
## Un disque de wax : des cercles concentriques comme sur la robe de la sorcière (shaders/wax.gdshader),
## entourés de petits points qui tournent. C'est le marqueur de sélection du menu ; le cadre et le logo
## réutilisent `paint()` pour leurs décors.

@export var spin_speed := 0.9    ## Vitesse des petits points (radians par seconde).
@export var pulse := true        ## Le disque « respire » très légèrement.

var _t := 0.0


func _init(pixels := 40.0) -> void:
	custom_minimum_size = Vector2(pixels, pixels)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_t = randf() * TAU
	pivot_offset = Vector2(pixels, pixels) * 0.5   # pour le petit « pop » quand on change de ligne


func _process(delta: float) -> void:
	_t += delta
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var r := minf(size.x, size.y) * 0.5
	if pulse:
		r *= 1.0 + 0.05 * sin(_t * 3.0)
	paint(self, size * 0.5, r, _t * spin_speed)


## Dessine un disque de wax centré en `center`, de rayon `r` ; `turn` fait tourner les points du pourtour.
static func paint(item: CanvasItem, center: Vector2, r: float, turn := 0.0, dots := 8) -> void:
	item.draw_circle(center, r, UiStyle.OUTLINE, true, -1.0, true)      # fond sombre : lisible sur tous les décors
	for i in dots:
		var a := turn + TAU * i / dots
		item.draw_circle(center + Vector2(cos(a), sin(a)) * r * 0.83, r * 0.085, UiStyle.WAX_YELLOW, true, -1.0, true)
	item.draw_circle(center, r * 0.68, UiStyle.WAX_RED, true, -1.0, true)
	item.draw_circle(center, r * 0.53, UiStyle.WAX_YELLOW, true, -1.0, true)
	item.draw_circle(center, r * 0.38, UiStyle.WAX_ORANGE, true, -1.0, true)
	item.draw_circle(center, r * 0.19, UiStyle.WAX_BASE, true, -1.0, true)
