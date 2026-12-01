class_name HudToast
extends Control
## Les petits messages (bonus ramassé, atterrissage, choc…) : de jolies plaques de 20 px qui s'empilent en BAS au centre
## (HUD-02 : elles ne recouvrent plus la zone où apparaît le boss), les plus récentes en haut (deux au plus, une seule
## pendant le boss : `max_entries`). Chacune porte l'icône du bonus s'il y en a une, et son bord a la couleur du message.

const WIDTH := 840.0
const LIFE := 2.2
const MAX_ENTRIES := 2
const TEXT_SIZE := 20
const TEXT_W := 620.0
const GAP := 6.0
const MIN_H := 40.0

var max_entries := MAX_ENTRIES          ## Le HUD le baisse à 1 pendant le boss.
var _entries: Array[Entry] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(WIDTH, 100.0)
	custom_minimum_size = size
	set_process(false)


## `kind` : un genre de `Bonus.KINDS` pour afficher son icône (facultatif).
func push(text: String, color: Color, kind := "") -> void:
	for e in _entries:
		if e.text == text:      # le même message qui revient : on le garde au lieu de l'empiler
			e.age = 0.0
			return
	for e in _entries:
		e.age = maxf(e.age, LIFE - 0.9)       # les anciens partent plus vite
	var entry := Entry.new(text, color, kind)
	entry.position = Vector2((WIDTH - entry.size.x) / 2.0, -10.0)
	entry.modulate.a = 0.0
	add_child(entry)
	_entries.push_front(entry)
	while _entries.size() > max_entries:
		_entries.pop_back().queue_free()
	set_process(true)


## Efface tous les messages tout de suite (pré-chauffage, changement d'écran).
func clear() -> void:
	for e in _entries:
		e.queue_free()
	_entries.clear()
	set_process(false)


func _process(delta: float) -> void:
	while _entries.size() > max_entries:
		_entries.pop_back().queue_free()
	var y := 0.0
	for e in _entries.duplicate():
		e.age += delta
		if e.age >= LIFE:
			_entries.erase(e)
			e.queue_free()
			continue
		var appear := clampf(e.age / 0.15, 0.0, 1.0)
		e.modulate.a = appear * clampf((LIFE - e.age) / 0.4, 0.0, 1.0)
		e.scale = Vector2.ONE * (0.9 + 0.1 * appear)
		e.position.x = (WIDTH - e.size.x) / 2.0
		e.position.y = lerpf(e.position.y, y, 1.0 - exp(-16.0 * delta))
		y += e.size.y + GAP
	if _entries.is_empty():
		set_process(false)


## Une plaque de message.
class Entry extends Control:
	var text: String
	var color: Color
	var kind: String
	var age := 0.0
	var _text_size: Vector2

	func _init(p_text: String, p_color: Color, p_kind: String) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		text = p_text
		color = p_color
		kind = p_kind
		_text_size = HudDraw.font().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, TEXT_W, TEXT_SIZE)
		size = Vector2(_text_size.x + 90.0, maxf(MIN_H, _text_size.y + 14.0))
		pivot_offset = size / 2.0

	func _draw() -> void:
		HudDraw.plate(self, Rect2(Vector2.ZERO, size), color.lerp(UiStyle.TEXT, 0.15), UiStyle.HUD_PLATE, 12)
		var c := Vector2(30.0, size.y / 2.0)
		if kind != "":
			HudDraw.medallion(self, c, 15.0, color)
			HudDraw.glyph(self, kind, c, 9.0, color.lightened(0.2))
		else:
			HudDraw.wax_disc(self, c, 8.0)
		var f := HudDraw.font()
		var pos := Vector2(56.0, (size.y - _text_size.y) / 2.0 + f.get_ascent(TEXT_SIZE))
		draw_multiline_string_outline(f, pos, text, HORIZONTAL_ALIGNMENT_LEFT, TEXT_W, TEXT_SIZE, -1, 6, UiStyle.OUTLINE)
		draw_multiline_string(f, pos, text, HORIZONTAL_ALIGNMENT_LEFT, TEXT_W, TEXT_SIZE, -1, UiStyle.TEXT)
