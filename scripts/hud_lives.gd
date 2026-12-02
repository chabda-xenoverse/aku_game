class_name HudLives
extends Control
## Les vies : une rangée de petits chapeaux de sorcière (cinq places au maximum, les vides sont en creux).
## À une seule vie le dernier chapeau et le cadre clignotent en rouge ; une vie perdue s'envole en rouge.

const SLOT := 40.0

var lives := 0
var capacity := GameConfig.MAX_LIVES
var _hurt := 0.0        ## 1 juste après une vie perdue, puis redescend à 0.
var _t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fit()
	set_process(false)


func set_lives(n: int) -> void:
	n = maxi(n, 0)
	if n == lives:
		return
	if n < lives:
		_hurt = 1.0
	lives = n
	capacity = maxi(GameConfig.MAX_LIVES, n)
	_fit()
	set_process(true)
	queue_redraw()


func _fit() -> void:
	size = Vector2(capacity * SLOT + 16.0, 46.0)
	custom_minimum_size = size


func _process(delta: float) -> void:
	_t += delta
	_hurt = maxf(_hurt - delta * 1.6, 0.0)
	queue_redraw()
	if lives != 1 and _hurt == 0.0:
		set_process(false)


func _draw() -> void:
	var warn := lives == 1
	var blink := 0.5 + 0.5 * sin(_t * 8.0)
	if warn and not Settings.reduce_motion:
		draw_set_transform(Vector2(sin(_t * 61.0), cos(_t * 53.0)) * 1.4)      # le cadre tremble de 2 px (HUD-04)
	var edge := UiStyle.WAX_YELLOW.lerp(UiStyle.DANGER, blink if warn else _hurt)
	HudDraw.plate(self, Rect2(Vector2.ZERO, size), edge, UiStyle.HUD_PLATE, 10, false)
	for i in capacity:
		var c := Vector2(8.0 + SLOT * (i + 0.5), 25.0)
		if i < lives:
			var last := warn and i == lives - 1
			var s := 1.0 + (0.12 * blink if last else 0.0)
			HudDraw.hat(self, c, 15.0 * s, Color(0.22, 0.12, 0.32), UiStyle.DANGER if last and blink > 0.5 else UiStyle.WAX_YELLOW,
					UiStyle.WAX_ORANGE)
		elif i == lives and _hurt > 0.0:    # la vie qui vient de partir
			HudDraw.hat(self, c + Vector2(0.0, -10.0 * (1.0 - _hurt)), 15.0 * (1.0 + 0.5 * (1.0 - _hurt)),
					Color(UiStyle.DANGER, 0.5 * _hurt), Color(UiStyle.DANGER, _hurt), Color(UiStyle.DANGER, _hurt))
		else:
			HudDraw.hat(self, c, 15.0, Color(0.0, 0.0, 0.0, 0.25), Color(UiStyle.TEXT_DIM, 0.3), Color(0.0, 0.0, 0.0, 0.0))
