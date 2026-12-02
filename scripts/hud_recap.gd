class_name HudRecap
extends Control
## Le bilan de fin de niveau (HUD-07), au centre-haut pendant l'état LEVEL_CLEAR : esprits vaincus, vies perdues et,
## si aucun coup n'a été reçu, la prime de 1000 points. Une plaque à disques wax, 2,5 s.

const SIZE := Vector2(560.0, 196.0)

var _data := {}
var _age := 0.0
var _life := 2.5


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SIZE
	custom_minimum_size = SIZE
	visible = false
	set_process(false)


## `data` : {"kills", "total", "hits", "bonus", "level"}.
func show_recap(data: Dictionary, life: float) -> void:
	_data = data
	_life = life
	_age = 0.0
	visible = true
	set_process(true)
	queue_redraw()


func clear() -> void:
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	_age += delta
	if _age >= _life:
		clear()
		return
	modulate.a = clampf(_age / 0.25, 0.0, 1.0) * clampf((_life - _age) / 0.3, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	if _data.is_empty():
		return
	var slide := 16.0 * (1.0 - smoothstep(0.0, 0.3, _age))
	draw_set_transform(Vector2(0.0, slide))
	var r := Rect2(Vector2.ZERO, SIZE)
	HudDraw.plate(self, r, UiStyle.WAX_YELLOW, UiStyle.HUD_PLATE, 14)
	HudDraw.wax_disc(self, Vector2(34.0, 34.0), 13.0)
	HudDraw.wax_disc(self, Vector2(SIZE.x - 34.0, 34.0), 13.0)
	HudDraw.text(self, Vector2(0.0, 46.0), "NIVEAU %d TERMINÉ" % int(_data.get("level", 1)), 32, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x)
	HudDraw.tricolor(self, Rect2(40.0, 58.0, SIZE.x - 80.0, 4.0))
	HudDraw.text(self, Vector2(60.0, 98.0), "Esprits vaincus", 22, UiStyle.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
	HudDraw.text(self, Vector2(SIZE.x - 60.0 - 160.0, 98.0), "%d / %d" % [int(_data.get("kills", 0)), int(_data.get("total", 0))], 26,
			UiStyle.TEXT, HORIZONTAL_ALIGNMENT_RIGHT, 160.0)
	HudDraw.text(self, Vector2(60.0, 134.0), "Vies perdues", 22, UiStyle.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
	var hits := int(_data.get("hits", 0))
	HudDraw.text(self, Vector2(SIZE.x - 60.0 - 160.0, 134.0), str(hits), 26, UiStyle.DANGER if hits > 0 else UiStyle.TEXT, HORIZONTAL_ALIGNMENT_RIGHT, 160.0)
	var bonus := int(_data.get("bonus", 0))
	if bonus > 0:
		var pop := 1.0 + 0.25 * maxf(1.0 - (_age - 0.35) * 3.0, 0.0) * (1.0 if _age > 0.35 else 0.0)
		draw_set_transform(Vector2(0.0, slide) + Vector2(SIZE.x / 2.0, 176.0), 0.0, Vector2.ONE * pop)
		HudDraw.text(self, Vector2(-SIZE.x / 2.0, 0.0), "Sans coup reçu : +%d" % bonus, 26, UiStyle.WAX_YELLOW, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x)
