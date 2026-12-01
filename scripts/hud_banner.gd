class_name HudBanner
extends Control
## Le titre qui s'affiche au début d'un niveau (et pour « Vue 2D », « Niveau terminé »…), en haut au centre :
## une plaque compacte (56 px, une seule ligne) avec deux disques wax et, dessous, un filet vert / jaune / rouge.
## Un titre « Niveau 1 — L'avenue des spectres » devient « NIVEAU 1 » en petit suivi du nom en plus grand, sur la même ligne.
## Il reste 2,2 s (HUD-02 : la pile de plaques du haut ne doit plus masquer la zone où apparaît le boss).

const WIDTH := 960.0
const LIFE := 2.2
const PLATE_H := 56.0

var _lines: PackedStringArray = []
var _age := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(WIDTH, 70.0)
	custom_minimum_size = size
	visible = false
	set_process(false)


func show_text(text: String) -> void:
	_lines = text.split(" — ", false, 1)
	_age = 0.0
	visible = true
	set_process(true)
	queue_redraw()


## Efface le titre tout de suite (pré-chauffage, changement d'écran).
func clear() -> void:
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		visible = false
		set_process(false)
		return
	modulate.a = clampf(_age / 0.2, 0.0, 1.0) * clampf((LIFE - _age) / 0.6, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	if _lines.is_empty():
		return
	var two := _lines.size() > 1
	var big := _lines[_lines.size() - 1]
	var big_size := 30
	var kicker := _lines[0].to_upper() if two else ""
	var kicker_w := HudDraw.text_width(kicker, 20, false) + 18.0 if two else 0.0
	var w := HudDraw.text_width(big, big_size) + kicker_w + 120.0
	w = maxf(w, 300.0)
	var slide := 12.0 * (1.0 - smoothstep(0.0, 0.3, _age))
	draw_set_transform(Vector2(0.0, -slide))
	var r := Rect2((WIDTH - w) / 2.0, 0.0, w, PLATE_H)
	HudDraw.plate(self, r, UiStyle.WAX_YELLOW, UiStyle.HUD_PLATE, 12)
	HudDraw.wax_disc(self, Vector2(r.position.x + 30.0, PLATE_H / 2.0), 11.0)
	HudDraw.wax_disc(self, Vector2(r.end.x - 30.0, PLATE_H / 2.0), 11.0)
	var x := r.position.x + 60.0
	if two:
		HudDraw.text(self, Vector2(x, PLATE_H / 2.0 + 7.0), kicker, 20, UiStyle.ACCENT, HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
		x += kicker_w
	HudDraw.text(self, Vector2(x, PLATE_H / 2.0 + 11.0), big, big_size, UiStyle.TEXT)
	HudDraw.tricolor(self, Rect2(r.position.x + 22.0, PLATE_H + 6.0, w - 44.0, 4.0))
