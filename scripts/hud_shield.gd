class_name HudShield
extends Control
## Le bouclier, en bas à droite. Rien tant qu'on n'en a pas. Cumulable comme les autres bonus (jusqu'à
## GameConfig.MAX_POWER en réserve) : activate_shield() en consomme un à la fois.
##  - en réserve : un médaillon violet qui pulse, avec la touche pour l'activer (par exemple « E »), et
##    leur nombre si on en a plus d'un ;
##  - actif : un anneau qui se vide, le nombre de secondes restantes au milieu, qui clignote à la fin ;
##  - actif avec d'autres en réserve : un petit médaillon en plus, à gauche, avec sa touche et leur nombre.

const SIZE := Vector2(196.0, 138.0)
const RADIUS := 36.0
# Les libellés : « BOUCLIER ACTIF » mesure 143 px en 18 px gras, il lui faut 190 px (140 px le coupait en « ACTI »).
const LABEL_W := 190.0
const LABEL_SIZE := 20
const ACTIVE_LABEL := "BOUCLIER ACTIF"
const READY_LABEL := "BOUCLIER PRÊT"
const CENTER_X := SIZE.x - LABEL_W / 2.0 - 3.0     ## Le centre du médaillon et de son libellé.

var stored := 0
var left := 0.0
var key := "E"
var total := GameConfig.SHIELD_TIME
var _t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = SIZE
	size = SIZE
	visible = false
	set_process(false)


## `charges` : boucliers en réserve ; `time_left` : secondes de protection restantes ; `key_name` : la touche.
func set_shield(charges: int, time_left: float, key_name: String, duration := GameConfig.SHIELD_TIME) -> void:
	var show_it := charges > 0 or time_left > 0.0
	if show_it != visible:
		visible = show_it
		set_process(show_it)
	stored = charges
	left = maxf(time_left, 0.0)
	key = key_name
	total = duration
	if show_it and left > 0.0:
		queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	modulate.a = 0.5 + 0.5 * absf(sin(_t * 11.0)) if left > 0.0 and left < 1.5 else 1.0
	queue_redraw()


func _draw() -> void:
	var color: Color = Bonus.KINDS["bouclier"]["color"]
	var c := Vector2(CENTER_X, 44.0)       # le libellé (190 px de large) reste dans la fenêtre
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	if left > 0.0:
		HudDraw.medallion(self, c, RADIUS, Color(color, 0.35), 0.5)
		var f := clampf(left / total, 0.0, 1.0)
		draw_arc(c, RADIUS - 1.0, 0.0, TAU, 48, Color(color, 0.22), 6.0, true)
		draw_arc(c, RADIUS - 1.0, -PI / 2.0, -PI / 2.0 + TAU * f, 48, color.lightened(0.25), 6.0, true)
		HudDraw.text(self, c + Vector2(-20.0, 13.0), str(ceili(left)), 38, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER, 40.0)
		# Avec un autre bouclier en réserve, sa touche (« Clic droit » est large) occupe le bas à gauche : le libellé descend.
		var label_y := 134.0 if stored > 0 else 112.0
		HudDraw.text(self, Vector2(c.x - LABEL_W / 2.0, label_y), ACTIVE_LABEL, LABEL_SIZE, color.lightened(0.45),
				HORIZONTAL_ALIGNMENT_CENTER, LABEL_W, false)
		if stored > 0:
			var small := c + Vector2(-84.0, 12.0)
			HudDraw.medallion(self, small, 18.0, color, pulse)
			HudDraw.glyph(self, "bouclier", small, 10.0, color.lightened(0.2))
			HudDraw.keycap(self, small + Vector2(-17.0, 24.0), key, 19)
			if stored > 1:
				HudDraw.text(self, small + Vector2(6.0, -10.0), "×%d" % stored, 15, color.lightened(0.5))
	elif stored > 0:
		HudDraw.medallion(self, c, RADIUS, color.lightened(0.1 * pulse), 0.6 + 0.4 * pulse)
		HudDraw.glyph(self, "bouclier", c, 20.0, color.lightened(0.25))
		HudDraw.text(self, Vector2(c.x - LABEL_W / 2.0, 100.0), READY_LABEL, LABEL_SIZE, color.lightened(0.45),
				HORIZONTAL_ALIGNMENT_CENTER, LABEL_W, false)
		var w := HudDraw.text_width(key, 20) + 22.0
		HudDraw.keycap(self, Vector2(c.x - maxf(34.0, w) / 2.0, 104.0), key, 20)
		if stored > 1:
			HudDraw.text(self, c + Vector2(22.0, -22.0), "×%d" % stored, 18, color.lightened(0.5))
