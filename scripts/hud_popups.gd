class_name HudPopups
extends Control
## Les scores flottants (HUD-03) : « +100 » qui monte depuis l'endroit où un esprit vient d'être vaincu, rebondit d'abord
## (échelle 0,6 → 1,1 → 1,0) puis s'efface en 0,7 s. Un bonus ramassé affiche son nom, avec son icône, à taille constante.
## Pool de GameConfig.POPUP_POOL entrées : au-delà, la plus ancienne disparaît. L'écran entier, sans souris.

const LIFE := 0.7
const RISE := 44.0

var _entries: Array[Dictionary] = []
var _flyers: Array[Dictionary] = []      ## Icônes de bonus qui volent vers le HUD (HUD-05).

const FLY_TIME := 0.45


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	set_process(false)


## `pos` : position à l'écran (pixels de l'interface), `size` : corps du texte, `kind` : un genre de `Bonus.KINDS` pour l'icône.
func add(text: String, pos: Vector2, color: Color, font_size := 24, kind := "") -> void:
	while _entries.size() >= GameConfig.POPUP_POOL:
		_entries.pop_front()
	_entries.append({"text": text, "pos": pos, "color": color, "size": font_size, "kind": kind, "age": 0.0})
	set_process(true)
	queue_redraw()


## Une icône de bonus qui vole de `from` à `to` en 0,45 s (départ vif, arrivée douce) avec une petite traînée.
func fly(kind: String, from: Vector2, to: Vector2, color: Color) -> void:
	_flyers.append({"kind": kind, "from": from, "to": to, "color": color, "age": 0.0})
	set_process(true)
	queue_redraw()


func flying_count() -> int:
	return _flyers.size()


## Nombre de scores affichés en ce moment (pour les tests).
func count() -> int:
	return _entries.size()


func clear() -> void:
	_entries.clear()
	_flyers.clear()
	set_process(false)
	queue_redraw()


func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.001)    # le hit-stop ne les fige pas
	for e in _entries:
		e["age"] = float(e["age"]) + real
	_entries = _entries.filter(func(e): return float(e["age"]) < LIFE)
	for f in _flyers:
		f["age"] = float(f["age"]) + real
	_flyers = _flyers.filter(func(f): return float(f["age"]) < FLY_TIME)
	if _entries.is_empty() and _flyers.is_empty():
		set_process(false)
	queue_redraw()


func _draw() -> void:
	for f in _flyers:
		var t: float = float(f["age"]) / FLY_TIME
		var e := 1.0 - pow(1.0 - t, 3.0)                # ease-out
		var color: Color = f["color"]
		for trail in 3:
			var te := 1.0 - pow(1.0 - maxf(t - 0.05 * (trail + 1), 0.0), 3.0)
			var tp: Vector2 = (f["from"] as Vector2).lerp(f["to"], te)
			draw_circle(tp, 9.0 - trail * 2.5, Color(color, 0.35 - 0.1 * trail), true, -1.0, true)
		var p: Vector2 = (f["from"] as Vector2).lerp(f["to"], e)
		HudDraw.medallion(self, p, 15.0, color, 0.6)
		HudDraw.glyph(self, f["kind"], p, 9.0, color.lightened(0.2))
	for e in _entries:
		var t: float = float(e["age"]) / LIFE
		var bounce := 0.6 + 0.5 * smoothstep(0.0, 0.25, t) - 0.1 * smoothstep(0.25, 0.5, t)    # 0,6 → 1,1 → 1,0
		var alpha := 1.0 - smoothstep(0.55, 1.0, t)
		var at: Vector2 = e["pos"] + Vector2(0.0, -RISE * (1.0 - pow(1.0 - t, 2.0)))
		draw_set_transform(at, 0.0, Vector2.ONE * bounce)
		var color: Color = e["color"]
		color.a = alpha
		var shift := 0.0
		if e["kind"] != "":
			shift = 14.0
			HudDraw.glyph(self, e["kind"], Vector2(-HudDraw.text_width(e["text"], int(e["size"])) / 2.0 - 8.0, -8.0), 9.0, color)
		HudDraw.text(self, Vector2(-120.0 + shift, 0.0), e["text"], int(e["size"]), color, HORIZONTAL_ALIGNMENT_CENTER, 240.0)
	draw_set_transform(Vector2.ZERO)
