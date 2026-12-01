class_name MenuLogo
extends Control
## Le logo « AKU », dessiné en code (pas de police, pas d'image) dans le style des lettres peintes à la main sur les enseignes :
## ombre portée, contour sombre, liseré jaune, face orange, reflet, et des petits cercles de wax semés sur les jambages.
## Le A est un chapeau pointu : une bande noire et or au milieu et un rebord noir et or en bas, comme le chapeau de la sorcière ;
## une étoile scintille au-dessus de sa pointe.
## Sous les lettres, un filet vert-jaune-rouge avec un disque de wax (voir MenuRule).

const LETTER_W := 118.0
const LETTER_H := 140.0
const STROKE := 29.0
const GAP := 26.0
const TOP := 28.0                 ## Place au-dessus des lettres pour l'étoile.
const SIDE := 26.0                ## Marge de chaque côté (ombre et contour).
const RULE_Y := 24.0              ## Distance entre le bas des lettres et le filet.

var logo_scale := 1.0:
	set(value):
		logo_scale = value
		custom_minimum_size = Vector2(_width() + 2.0 * SIDE, TOP + LETTER_H + RULE_Y + 16.0) * value
		queue_redraw()

var _t := 0.0
var _letters: Array = []          ## Pour chaque lettre : { "at": position, "paths": [tracés], "bands": [bandes noires et or, facultatif] }


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_letters()
	logo_scale = 1.0


func _process(delta: float) -> void:
	_t += delta
	if is_visible_in_tree():
		queue_redraw()


func _width() -> float:
	return 3.0 * LETTER_W + 2.0 * GAP


# --- Les tracés ---------------------------------------------------------------------

func _build_letters() -> void:
	var s := STROKE * 0.5
	var w := LETTER_W
	var h := LETTER_H

	var a_paths := [PackedVector2Array([Vector2(s, h - s), Vector2(w * 0.5, s), Vector2(w - s, h - s)])]
	# La bande du chapeau : de jambe à jambe, à 66 % de la hauteur.
	var band_y := h * 0.68
	var leg := (w * 0.5 - s) * (1.0 - (h - s - band_y) / (h - 2.0 * s))   # demi-écartement des jambes à cette hauteur
	var a_band := PackedVector2Array([Vector2(w * 0.5 - leg - 2.0, band_y), Vector2(w * 0.5 + leg + 2.0, band_y)])
	var a_brim := PackedVector2Array([Vector2(-9.0, h - 7.0), Vector2(w + 9.0, h - 7.0)])   # le rebord du chapeau

	var k_paths := [
		PackedVector2Array([Vector2(s, s), Vector2(s, h - s)]),
		PackedVector2Array([Vector2(w - s, s), Vector2(s + 8.0, h * 0.57)]),
		PackedVector2Array([Vector2(s + 24.0, h * 0.5), Vector2(w - s, h - s)]),
	]

	var radius := w * 0.5 - s
	var arc := PackedVector2Array([Vector2(s, s)])
	var centre := Vector2(w * 0.5, h - w * 0.5)
	arc.append(Vector2(s, centre.y))
	for i in range(1, 12):
		var ang := PI - PI * i / 12.0     # de la gauche (π) vers la droite (0), en passant par le bas
		arc.append(centre + Vector2(cos(ang), sin(ang)) * radius)
	arc.append(Vector2(w - s, centre.y))
	arc.append(Vector2(w - s, s))

	_letters = [
		{"at": Vector2(0, 0), "paths": a_paths, "bands": [a_band, a_brim]},
		{"at": Vector2(w + GAP, 0), "paths": k_paths},
		{"at": Vector2((w + GAP) * 2.0, 0), "paths": [arc]},
	]


# --- Dessin -------------------------------------------------------------------------

func _stroke(path: PackedVector2Array, at: Vector2, color: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for p in path:
		pts.append(p + at)
	draw_polyline(pts, color, width, true)
	for p in pts:                                   # bouts et coins arrondis
		draw_circle(p, width * 0.5, color, true, -1.0, true)


func _pass(color: Color, width: float, offset := Vector2.ZERO) -> void:
	for letter in _letters:
		for path in letter["paths"]:
			_stroke(path, letter["at"] + offset, color, width)


func _draw() -> void:
	var origin := Vector2((size.x - _width() * logo_scale) * 0.5, TOP * logo_scale)
	draw_set_transform(origin, 0.0, Vector2(logo_scale, logo_scale))

	# Halo chaud derrière les lettres, comme une enseigne éclairée dans la nuit.
	var centre := Vector2(_width() * 0.5, LETTER_H * 0.5)
	for i in 8:
		draw_set_transform(origin + centre * logo_scale, 0.0, Vector2(1.9, 1.0) * logo_scale)
		draw_circle(Vector2.ZERO, 120.0 - i * 13.0, Color(1.0, 0.55, 0.12, 0.022), true, -1.0, true)
	draw_set_transform(origin, 0.0, Vector2(logo_scale, logo_scale))

	_pass(Color(0, 0, 0, 0.5), STROKE + 12.0, Vector2(5, 8))      # ombre portée
	_pass(UiStyle.OUTLINE, STROKE + 12.0)                          # contour sombre
	_pass(UiStyle.MENU_GOLD, STROKE + 4.0)                         # liseré doré
	_pass(UiStyle.ACCENT, STROKE - 2.0)                            # face orange
	_pass(Color(1.0, 0.93, 0.6, 0.55), 4.0, Vector2(-4, -3))       # reflet

	# Des cercles de wax le long des jambages.
	var n := 0
	for letter in _letters:
		for path in letter["paths"]:
			for p in _along(path, 28.0):
				_wax_dot(p + letter["at"], n)
				n += 1

	# Les bandes du chapeau sur le A (la bande du milieu, puis le rebord) : contour, or, puis noir.
	var bands: Array = _letters[0]["bands"]
	for i in bands.size():
		var band: PackedVector2Array = bands[i]
		var thick := 16.0 if i == 0 else 14.0
		_stroke(band, _letters[0]["at"], UiStyle.OUTLINE, thick + 4.0)
		_stroke(band, _letters[0]["at"], UiStyle.MENU_GOLD, thick)
		_stroke(band, _letters[0]["at"], Color(0.08, 0.04, 0.12), thick - 7.0)
	var mid: Vector2 = (bands[0][0] + bands[0][1]) * 0.5
	draw_rect(Rect2(mid + Vector2(-5.5, -5.0), Vector2(11.0, 10.0)), UiStyle.WAX_YELLOW)   # la boucle de la bande

	# L'étoile qui scintille au-dessus de la pointe du A.
	var phase := maxf(sin(_t * 1.7), 0.0)
	_star(Vector2(LETTER_W * 0.5 + 22.0, -8.0), 5.0 + 17.0 * phase * phase, Color(1.0, 0.95, 0.7, 0.35 + 0.65 * phase))

	# Le filet tricolore sous les lettres.
	MenuRule.paint(self, Vector2(0, LETTER_H + RULE_Y), _width(), 4.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Des points régulièrement espacés le long d'un tracé.
func _along(path: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var next := step * 0.5
	for i in path.size() - 1:
		var a := path[i]
		var b := path[i + 1]
		var length := a.distance_to(b)
		while next <= length:
			out.append(a.lerp(b, next / length))
			next += step
		next -= length
	return out


func _wax_dot(p: Vector2, i: int) -> void:
	draw_circle(p, 5.0, UiStyle.WAX_BASE if i % 2 == 0 else UiStyle.WAX_RED, true, -1.0, true)
	draw_circle(p, 2.6, UiStyle.WAX_YELLOW, true, -1.0, true)


## Une étoile à quatre branches.
func _star(c: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var ang := TAU * i / 8.0 - PI * 0.5
		var rad := r if i % 2 == 0 else r * 0.22
		pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
	draw_colored_polygon(pts, color)
