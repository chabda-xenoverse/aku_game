class_name HudBoss
extends Control
## La barre du boss, en haut au centre : une plaque bordée de deux bandes de wax, son nom entre deux disques wax,
## et une jauge graduée en quarts. Quand le boss est touché, un morceau orange reste un instant à l'endroit perdu.
## Sous le quart restant, la jauge vire au rouge en clignotant.

const SIZE := Vector2(640.0, 84.0)
const BAR := Rect2(26.0, 44.0, 588.0, 22.0)

var boss_name := GameConfig.BOSS_DATA["cotonou"]["name"]
var ratio := 1.0
var _ghost := 1.0       ## La vie « perdue » qui rattrape lentement la vraie.
var _fade := 0.0
var _t := 0.0
var _top: HudWax
var _bottom: HudWax


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = SIZE
	size = SIZE
	visible = false
	set_process(false)
	_top = HudWax.new(12.0)
	_top.position = Vector2(28.0, 0.0)
	_top.size = Vector2(SIZE.x - 56.0, 12.0)
	add_child(_top)
	_bottom = HudWax.new(12.0)
	_bottom.position = Vector2(28.0, 72.0)
	_bottom.size = Vector2(SIZE.x - 56.0, 12.0)
	add_child(_bottom)


## À appeler à chaque image : `active` faux quand il n'y a pas de boss ; `r` : sa vie, de 0 à 1 ; `name` : son nom
## (CONT-02, un par ville), laissé vide pour garder celui déjà affiché.
func update_boss(active: bool, r: float, name := "") -> void:
	if active and not visible:
		visible = true
		_fade = 0.0
		_ghost = clampf(r, 0.0, 1.0)
		set_process(true)
	elif not active and visible:
		visible = false
		set_process(false)
	if active:
		ratio = clampf(r, 0.0, 1.0)
		if name != "":
			boss_name = name


func _process(delta: float) -> void:
	_t += delta
	_fade = minf(_fade + delta * 2.5, 1.0)
	modulate.a = _fade
	if _ghost > ratio:
		_ghost = maxf(ratio, _ghost - delta * 0.3)
	else:
		_ghost = ratio
	var low := ratio < 0.25
	_top.set_shade(0.35 * (0.5 + 0.5 * sin(_t * 9.0)) if low else 0.0)
	_bottom.set_shade(0.35 * (0.5 + 0.5 * sin(_t * 9.0)) if low else 0.0)
	queue_redraw()


func _draw() -> void:
	HudDraw.plate(self, Rect2(0.0, 6.0, SIZE.x, 72.0), UiStyle.WAX_YELLOW, UiStyle.HUD_PLATE, 8, false)
	# Le nom, entre deux disques wax.
	var tw := HudDraw.text_width(boss_name, 24)
	HudDraw.text(self, Vector2(0.0, 36.0), boss_name, 24, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x)
	HudDraw.wax_disc(self, Vector2(SIZE.x / 2.0 - tw / 2.0 - 22.0, 27.0), 9.0)
	HudDraw.wax_disc(self, Vector2(SIZE.x / 2.0 + tw / 2.0 + 22.0, 27.0), 9.0)
	# La jauge.
	draw_rect(BAR, Color(0.02, 0.01, 0.05, 0.95))
	var low := ratio < 0.25
	var fill_color := UiStyle.BOSS.lerp(UiStyle.WAX_RED.lightened(0.3), (0.5 + 0.5 * sin(_t * 9.0)) if low else 0.0)
	var x_ratio := BAR.position.x + BAR.size.x * ratio
	var x_ghost := BAR.position.x + BAR.size.x * _ghost
	if _ghost > ratio:
		draw_rect(Rect2(x_ratio, BAR.position.y, x_ghost - x_ratio, BAR.size.y), UiStyle.WAX_ORANGE)
	draw_rect(Rect2(BAR.position, Vector2(BAR.size.x * ratio, BAR.size.y)), fill_color)
	draw_rect(Rect2(BAR.position, Vector2(BAR.size.x * ratio, BAR.size.y * 0.38)), Color(1.0, 1.0, 1.0, 0.25))
	for i in 3:
		var x := BAR.position.x + BAR.size.x * (i + 1) / 4.0
		draw_line(Vector2(x, BAR.position.y), Vector2(x, BAR.end.y), Color(0.02, 0.01, 0.05, 0.7), 2.0)
	draw_rect(BAR.grow(1.0), UiStyle.WAX_YELLOW, false, 2.0)
