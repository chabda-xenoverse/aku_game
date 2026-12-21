class_name HudDraw
extends RefCounted
## Les petites formes du HUD, toutes dessinées en code : plaques à coutures pointillées, chapeau, icônes de bonus,
## disque wax, pastilles, touche de clavier. Chaque fonction reçoit l'élément (`ci`) dans lequel on dessine :
## à appeler depuis son `_draw()`.
##
## Les motifs restent profanes : le wax (les cercles de la robe de la sorcière) et la couture des tissus appliqués
## (aplats de couleur cernés d'un fil clair). Aucun emblème royal ni objet de culte.

static var _regular: Font
static var _bold: Font
static var _plate: StyleBoxFlat
static var _cap: StyleBoxFlat


## La police du jeu ; `bold` : la même, épaissie (chiffres et titres).
static func font(bold := true) -> Font:
	if _regular == null:
		_regular = ThemeDB.fallback_font
		var v := FontVariation.new()
		v.base_font = _regular
		v.variation_embolden = 0.5
		_bold = v
	return _bold if bold else _regular


## Texte avec son contour sombre (lisible sur la ville). `pos` est le bas de la ligne ; avec `width` > 0 le texte
## est aligné dans cette largeur à partir de pos.x.
static func text(ci: CanvasItem, pos: Vector2, s: String, size: int, color: Color = UiStyle.TEXT,
		align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, bold := true) -> void:
	var f := font(bold)
	ci.draw_string_outline(f, pos, s, align, width, size, maxi(4, size / 4), UiStyle.OUTLINE)
	ci.draw_string(f, pos, s, align, width, size, color)


static func text_width(s: String, size: int, bold := true) -> float:
	return font(bold).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


# --- Plaques -----------------------------------------------------------------------------------------

## Plaque nuit aux coins arrondis, bord coloré, ombre portée et couture pointillée.
static func plate(ci: CanvasItem, rect: Rect2, edge: Color = UiStyle.WAX_YELLOW, fill: Color = UiStyle.HUD_PLATE,
		radius := 10, stitched := true) -> void:
	if _plate == null:
		_plate = StyleBoxFlat.new()
		_plate.anti_aliasing = true
		_plate.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
		_plate.shadow_size = 6
		_plate.shadow_offset = Vector2(0.0, 2.0)
		_plate.set_border_width_all(2)
	if Settings.high_contrast:          # contraste élevé (HUD-08) : plaques presque opaques et bord blanc de 3 px
		fill = Color(fill.r, fill.g, fill.b, 0.96)
		edge = edge.lerp(Color.WHITE, 0.6)
	_plate.set_border_width_all(3 if Settings.high_contrast else 2)
	_plate.bg_color = fill
	_plate.border_color = edge
	_plate.set_corner_radius_all(radius)
	ci.draw_style_box(_plate, rect)
	if stitched:
		stitches(ci, rect.grow(-5.0), radius + 2.0)


## Couture pointillée le long des quatre côtés d'un rectangle (les coins sont laissés libres).
static func stitches(ci: CanvasItem, r: Rect2, corner: float, color: Color = UiStyle.HUD_STITCH) -> void:
	var a := r.position
	var b := r.end
	ci.draw_dashed_line(Vector2(a.x + corner, a.y), Vector2(b.x - corner, a.y), color, 1.2, 4.0, true, true)
	ci.draw_dashed_line(Vector2(a.x + corner, b.y), Vector2(b.x - corner, b.y), color, 1.2, 4.0, true, true)
	ci.draw_dashed_line(Vector2(a.x, a.y + corner), Vector2(a.x, b.y - corner), color, 1.2, 4.0, true, true)
	ci.draw_dashed_line(Vector2(b.x, a.y + corner), Vector2(b.x, b.y - corner), color, 1.2, 4.0, true, true)


## Filet de trois bandes égales vert / jaune / rouge (les couleurs pan-africaines du drapeau du Bénin), en décor.
static func tricolor(ci: CanvasItem, rect: Rect2) -> void:
	var w := rect.size.x / 3.0
	var cols := [UiStyle.BENIN_GREEN, UiStyle.BENIN_YELLOW, UiStyle.BENIN_RED]
	for i in 3:
		ci.draw_rect(Rect2(rect.position.x + w * i, rect.position.y, w + 0.5, rect.size.y), cols[i])


## Rangée de petits triangles qui alternent orange / jaune / rouge, comme une bordure de tissu appliqué.
## `down` : la pointe regarde vers le bas (sinon vers le haut).
static func triangles(ci: CanvasItem, x0: float, x1: float, y: float, h: float, down := true) -> void:
	var cols := [UiStyle.WAX_ORANGE, UiStyle.WAX_YELLOW, UiStyle.WAX_RED]
	var count := maxi(1, int(round((x1 - x0) / h)))
	var w := (x1 - x0) / count
	for i in count:
		var xa := x0 + w * i
		var tip := Vector2(xa + w / 2.0, y + (h if down else -h))
		ci.draw_colored_polygon(PackedVector2Array([Vector2(xa, y), Vector2(xa + w, y), tip]), cols[i % 3])


## Disque wax : les cercles concentriques de la robe (bleu-vert, rouge, jaune, orange).
static func wax_disc(ci: CanvasItem, c: Vector2, r: float) -> void:
	ci.draw_circle(c, r, UiStyle.WAX_BASE, true, -1.0, true)
	ci.draw_circle(c, r * 0.88, UiStyle.WAX_RED, true, -1.0, true)
	ci.draw_circle(c, r * 0.70, UiStyle.WAX_YELLOW, true, -1.0, true)
	ci.draw_circle(c, r * 0.50, UiStyle.WAX_ORANGE, true, -1.0, true)
	ci.draw_circle(c, r * 0.24, UiStyle.WAX_BASE, true, -1.0, true)


## Médaillon rond : fond nuit, anneau de couleur, fil pointillé à l'intérieur. `glow` (0 à 1) ajoute un halo.
static func medallion(ci: CanvasItem, c: Vector2, r: float, ring: Color, glow := 0.0) -> void:
	if glow > 0.0:
		ci.draw_circle(c, r + 6.0, Color(ring, 0.18 * glow), true, -1.0, true)
		ci.draw_circle(c, r + 3.0, Color(ring, 0.28 * glow), true, -1.0, true)
	ci.draw_circle(c + Vector2(0.0, 2.0), r + 1.0, Color(0.0, 0.0, 0.0, 0.4), true, -1.0, true)
	ci.draw_circle(c, r, Color(0.045, 0.03, 0.11, 0.92), true, -1.0, true)
	ci.draw_arc(c, r - 1.0, 0.0, TAU, 40, ring, 3.0, true)
	var n := 16
	for i in n:
		ci.draw_arc(c, r - 5.5, TAU * i / n, TAU * (i + 0.55) / n, 4, UiStyle.HUD_STITCH, 1.2, true)


## Petites pastilles de niveau : `filled` pleines sur `total`.
static func pips(ci: CanvasItem, origin: Vector2, total: int, filled: int, color: Color, r := 4.5, gap := 13.0) -> void:
	for i in total:
		var p := origin + Vector2(gap * i, 0.0)
		if i < filled:
			ci.draw_circle(p, r, color, true, -1.0, true)
			ci.draw_circle(p, r * 0.4, Color(1.0, 1.0, 1.0, 0.55), true, -1.0, true)
		else:
			ci.draw_circle(p, r, Color(0.0, 0.0, 0.0, 0.45), true, -1.0, true)
			ci.draw_arc(p, r, 0.0, TAU, 14, Color(color, 0.55), 1.3, true)


## Une touche de clavier (cartouche crème) : renvoie sa largeur. `top_left` : coin haut-gauche.
static func keycap(ci: CanvasItem, top_left: Vector2, label: String, size := 20) -> float:
	if _cap == null:
		_cap = StyleBoxFlat.new()
		_cap.anti_aliasing = true
		_cap.bg_color = Color(0.99, 0.94, 0.82)
		_cap.border_color = Color(0.62, 0.47, 0.28)
		_cap.border_width_bottom = 4
		_cap.set_corner_radius_all(7)
		_cap.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
		_cap.shadow_size = 4
	var w := maxf(34.0, text_width(label, size) + 22.0)
	var rect := Rect2(top_left, Vector2(w, 32.0))
	ci.draw_style_box(_cap, rect)
	ci.draw_string(font(), Vector2(top_left.x, top_left.y + 22.0), label, HORIZONTAL_ALIGNMENT_CENTER, w, size,
			Color(0.12, 0.07, 0.18))
	return w


# --- Icônes -----------------------------------------------------------------------------------------

## Le chapeau pointu de la sorcière (noir et or dans le jeu ; ici prune pour se voir sur la plaque).
static func hat(ci: CanvasItem, c: Vector2, r: float, fill: Color, edge: Color, band: Color) -> void:
	var brim := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		brim.append(c + Vector2(cos(a) * 0.98, 0.38 + sin(a) * 0.22) * r)
	var cone := _pts(c, r, [Vector2(-0.60, 0.36), Vector2(-0.32, -0.30), Vector2(-0.06, -0.72), Vector2(0.30, -1.0),
			Vector2(0.27, -0.52), Vector2(0.44, -0.02), Vector2(0.60, 0.36)])
	ci.draw_colored_polygon(brim, fill)
	ci.draw_polyline(brim + PackedVector2Array([brim[0]]), edge, 1.6, true)
	ci.draw_colored_polygon(cone, fill)
	ci.draw_colored_polygon(_pts(c, r, [Vector2(-0.59, 0.34), Vector2(-0.49, 0.10), Vector2(0.49, 0.10), Vector2(0.59, 0.34)]), band)
	ci.draw_polyline(cone + PackedVector2Array([cone[0]]), edge, 1.6, true)


## L'icône d'un bonus (clés de `Bonus.KINDS`), centrée en `c`, de rayon `r`.
static func glyph(ci: CanvasItem, kind: String, c: Vector2, r: float, color: Color) -> void:
	match kind:
		"force":     # étincelle à huit branches
			var star := PackedVector2Array()
			for i in 16:
				var a := TAU * i / 16.0 - PI / 2.0
				star.append(c + Vector2(cos(a), sin(a)) * r * (1.0 if i % 2 == 0 else 0.42))
			ci.draw_colored_polygon(star, color)
		"boules":    # une boule qui part en éventail
			var pivot := c + Vector2(0.0, 0.62 * r)
			for k in [-1, 0, 1]:
				var dir := Vector2(sin(k * 0.66), -cos(k * 0.66))
				ci.draw_line(pivot, pivot + dir * 0.95 * r, Color(color, 0.55), 1.6, true)
				ci.draw_circle(pivot + dir * 1.05 * r, 0.22 * r, color, true, -1.0, true)
			ci.draw_circle(pivot, 0.26 * r, color, true, -1.0, true)
		"vitesse":   # deux chevrons
			var w := maxf(2.0, r * 0.26)
			for dx in [-0.22, 0.34]:
				ci.draw_polyline(_pts(c, r, [Vector2(dx - 0.5, -0.58), Vector2(dx, 0.0), Vector2(dx - 0.5, 0.58)]), color, w, true)
		"cadence":   # éclair
			ci.draw_colored_polygon(_pts(c, r, [Vector2(0.18, -1.0), Vector2(-0.58, 0.12), Vector2(-0.06, 0.12),
					Vector2(-0.22, 1.0), Vector2(0.58, -0.18), Vector2(0.06, -0.18)]), color)
		"vie":       # un chapeau de plus
			hat(ci, c + Vector2(0.0, 0.05 * r), r * 0.95, Color(0.2, 0.11, 0.3), color, color)
		"bouclier":
			var outline := _shield_points(c, r)
			ci.draw_colored_polygon(outline, color)
			ci.draw_colored_polygon(_shield_points(c, r * 0.55), Color(0.0, 0.0, 0.0, 0.3))
		"fureur":    # une flamme
			ci.draw_colored_polygon(_pts(c, r, [Vector2(0.0, -1.0), Vector2(0.55, -0.15), Vector2(0.3, 0.1),
					Vector2(0.4, 0.75), Vector2(0.0, 1.0), Vector2(-0.4, 0.75), Vector2(-0.3, 0.1), Vector2(-0.55, -0.15)]), color)
		_:
			ci.draw_circle(c, r * 0.6, color, true, -1.0, true)


static func _shield_points(c: Vector2, r: float) -> PackedVector2Array:
	var right := [Vector2(0.0, -0.95), Vector2(0.74, -0.78), Vector2(0.74, -0.05)]
	var p0 := Vector2(0.74, -0.05)
	var ctrl := Vector2(0.66, 0.66)
	var p2 := Vector2(0.0, 1.0)
	for i in range(1, 9):
		var t := i / 8.0
		right.append((1.0 - t) * (1.0 - t) * p0 + 2.0 * (1.0 - t) * t * ctrl + t * t * p2)
	var pts: Array = right.duplicate()
	for i in range(right.size() - 2, 0, -1):    # on retourne la moitié droite pour faire la gauche
		pts.append(Vector2(-right[i].x, right[i].y))
	return _pts(c, r, pts)


## Points d'un dessin en unités (-1 à 1) vers des pixels autour de c.
static func _pts(c: Vector2, r: float, unit: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in unit:
		out.append(c + (p as Vector2) * r)
	return out
