class_name HudScore
extends Control
## Le score, en haut à gauche : un cartouche avec un disque wax, le mot « SCORE » et les chiffres.
## Les chiffres défilent quand on gagne des points, et brillent un instant.

const SIZE := Vector2(228, 64)

var value := 0
var _shown := 0.0       ## Le nombre affiché : il rattrape `value` en une fraction de seconde.
var _pulse := 0.0       ## 1 quand on vient de gagner des points, puis redescend à 0.


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = SIZE
	size = SIZE
	set_process(false)


func set_value(v: int) -> void:
	if v == value:
		return
	if v > value:
		_pulse = 1.0
	else:
		_shown = float(v)       # nouvelle partie : on repart de zéro sans faire défiler
	value = v
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_pulse = maxf(_pulse - delta * 3.0, 0.0)
	_shown = move_toward(_shown, float(value), maxf(80.0, absf(value - _shown) * 8.0) * delta)
	queue_redraw()
	if _pulse == 0.0 and is_equal_approx(_shown, float(value)):
		set_process(false)


func _draw() -> void:
	HudDraw.plate(self, Rect2(Vector2.ZERO, SIZE))
	HudDraw.wax_disc(self, Vector2(34.0, 32.0), 18.0 * (1.0 + 0.18 * _pulse))
	HudDraw.text(self, Vector2(66.0, 25.0), "SCORE", 19, UiStyle.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
	HudDraw.text(self, Vector2(66.0, 55.0), "%06d" % int(round(_shown)), 34,
			UiStyle.TEXT.lerp(UiStyle.WAX_YELLOW, _pulse))
