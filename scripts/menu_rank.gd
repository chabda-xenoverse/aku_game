class_name MenuRank
extends Control
## Le rang de la victoire (MEN-04) : de un à trois chapeaux de sorcière dorés, selon les vies qui restent.

const HAT := 17.0
const GAP := 58.0

var rank := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(GAP * 3.0, 44.0)


func set_rank(n: int) -> void:
	rank = clampi(n, 0, 3)
	queue_redraw()


func _draw() -> void:
	for i in 3:
		var c := Vector2(size.x / 2.0 + (i - 1) * GAP, size.y / 2.0 + 2.0)
		if i < rank:
			HudDraw.hat(self, c, HAT, Color(0.2, 0.11, 0.3), UiStyle.WAX_YELLOW, UiStyle.WAX_ORANGE)
		else:
			HudDraw.hat(self, c, HAT, Color(0.0, 0.0, 0.0, 0.25), Color(UiStyle.TEXT_DIM, 0.3), Color(0.0, 0.0, 0.0, 0.0))
