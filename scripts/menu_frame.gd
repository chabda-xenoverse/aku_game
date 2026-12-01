class_name MenuFrame
extends MarginContainer
## Le cadre des écrans du menu, entièrement dessiné en code :
##  - un panneau de terre sombre au liseré ocre (les bas-reliefs d'Abomey sont faits de terre et de pigments) ;
##  - en haut et en bas, une frise de triangles aux couleurs du wax, façon bord d'appliqué ;
##  - une couture en pointillés crème (comme sur les tissus appliqués) ;
##  - un petit disque de wax à chaque coin.
## Les enfants se posent à l'intérieur ; les marges laissent la place de la frise.

const SEAM_INSET := 8.0       ## Distance de la couture au bord.
const FRIEZE_TOP := 13.0      ## Où commence la frise (depuis le haut, ou depuis le bas).
const FRIEZE_HEIGHT := 11.0
const TRIANGLE_WIDTH := 22.0

var _t := 0.0
var _body := StyleBoxFlat.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("margin_left", 34)
	add_theme_constant_override("margin_right", 34)
	add_theme_constant_override("margin_top", 38)
	add_theme_constant_override("margin_bottom", 38)
	_body.bg_color = UiStyle.MENU_EARTH
	_body.set_corner_radius_all(14)
	_body.set_border_width_all(3)
	_body.border_color = UiStyle.MENU_EARTH_EDGE
	_body.shadow_color = Color(0, 0, 0, 0.5)
	_body.shadow_size = 18


func _process(delta: float) -> void:
	_t += delta
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_style_box(_body, Rect2(Vector2.ZERO, size))

	# Léger relief : un filet clair en haut à gauche, un filet sombre en bas à droite (comme un bas-relief éclairé de côté).
	var light := Color(1.0, 0.8, 0.55, 0.14)
	var shade := Color(0.0, 0.0, 0.0, 0.35)
	draw_line(Vector2(6, 4), Vector2(w - 6, 4), light, 2.0)
	draw_line(Vector2(4, 6), Vector2(4, h - 6), light, 2.0)
	draw_line(Vector2(6, h - 4), Vector2(w - 6, h - 4), shade, 2.0)
	draw_line(Vector2(w - 4, 6), Vector2(w - 4, h - 6), shade, 2.0)

	# Les frises de triangles, du bord vers l'intérieur. La teinte ondule très doucement.
	var colors := [UiStyle.WAX_ORANGE, UiStyle.WAX_YELLOW, UiStyle.WAX_RED, UiStyle.WAX_BASE.lightened(0.25)]
	var inner := w - 2.0 * (SEAM_INSET + 10.0)
	var count := maxi(int(inner / TRIANGLE_WIDTH), 4)
	var step := inner / count
	for i in count:
		var c: Color = colors[i % colors.size()]
		c = c.lightened(0.12 * maxf(sin(_t * 1.6 - i * 0.55), 0.0))
		var x := SEAM_INSET + 10.0 + i * step
		draw_colored_polygon(PackedVector2Array([
			Vector2(x + 1.0, FRIEZE_TOP), Vector2(x + step - 1.0, FRIEZE_TOP), Vector2(x + step * 0.5, FRIEZE_TOP + FRIEZE_HEIGHT)]), c)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x + 1.0, h - FRIEZE_TOP), Vector2(x + step - 1.0, h - FRIEZE_TOP),
			Vector2(x + step * 0.5, h - FRIEZE_TOP - FRIEZE_HEIGHT)]), c)

	# La couture : un rectangle en pointillés crème.
	var seam := UiStyle.HUD_STITCH
	var a := Vector2(SEAM_INSET, SEAM_INSET)
	var b := Vector2(w - SEAM_INSET, h - SEAM_INSET)
	draw_dashed_line(Vector2(a.x, a.y), Vector2(b.x, a.y), seam, 1.5, 7.0, true, true)
	draw_dashed_line(Vector2(b.x, a.y), Vector2(b.x, b.y), seam, 1.5, 7.0, true, true)
	draw_dashed_line(Vector2(b.x, b.y), Vector2(a.x, b.y), seam, 1.5, 7.0, true, true)
	draw_dashed_line(Vector2(a.x, b.y), Vector2(a.x, a.y), seam, 1.5, 7.0, true, true)

	# Un disque de wax à chaque coin.
	for corner in [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]:
		MenuDisc.paint(self, corner, 11.0, _t * 0.6)
