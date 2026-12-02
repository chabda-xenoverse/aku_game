class_name HudAim
extends Control
## La visée (JEU-03) et le retour de touche (JEU-04), dessinés par-dessus le viseur 3D :
##  - un crochet blanc autour de l'ennemi que les sorts toucheraient (le viseur 3D passe au blanc chaud en même temps) ;
##  - un arc rouge autour du viseur quand un esprit est à moins de 12 m (HUD-06) ;
##  - une petite croix blanche de 80 ms quand un sort touche (hit-marker).
## Le centre de l'écran reste libre : tout est fin et ne se montre que quand il y a quelque chose à dire.

var _reticle := Vector2.ZERO
var _show_reticle := false
var _lock := false
var _lock_pos := Vector2.ZERO
var _lock_radius := 30.0
var _danger := 0.0
var _marker := 0.0          ## 1 juste après une touche, puis redescend.
var _t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


## À appeler à chaque image : où est le viseur à l'écran, y a-t-il un ennemi verrouillé (et où, de quelle taille),
## et le danger de proximité de 0 à 1.
func set_aim(show_reticle: bool, reticle: Vector2, locked: bool, lock_pos: Vector2, lock_radius: float, danger: float) -> void:
	_show_reticle = show_reticle
	_reticle = reticle
	_lock = locked and show_reticle
	_lock_pos = lock_pos
	_lock_radius = lock_radius
	_danger = danger if show_reticle else 0.0
	queue_redraw()


func hit_marker() -> void:
	_marker = 1.0
	set_process(true)


func _process(delta: float) -> void:
	_t += delta
	_marker = maxf(_marker - delta / 0.08, 0.0)
	queue_redraw()
	if _marker <= 0.0 and _danger <= 0.0:
		set_process(false)


func _draw() -> void:
	var outline := Color.WHITE if Settings.high_contrast else UiStyle.OUTLINE
	if _lock:
		var r := clampf(_lock_radius, 22.0, 140.0)
		var pulse := 1.0 + 0.06 * sin(_t * 10.0)
		_brackets(_lock_pos, r * pulse, Color(1.0, 0.97, 0.88), outline)
	if _danger > 0.0 and _show_reticle:
		var a := 0.35 + 0.35 * sin(_t * 12.0)
		var col := Color(UiStyle.DANGER, clampf(_danger, 0.0, 1.0) * (0.55 + a))
		for k in 3:
			var start := TAU * k / 3.0 + _t * 2.0
			draw_arc(_reticle, 46.0, start, start + 0.9, 12, col, 4.0, true)
	if _marker > 0.0 and _show_reticle:
		var c := Color(1.0, 1.0, 1.0, _marker)
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(_reticle + d * 7.0, _reticle + d * 17.0, Color(outline, _marker), 5.0, true)
			draw_line(_reticle + d * 7.0, _reticle + d * 17.0, c, 2.5, true)
	if _marker <= 0.0 and _danger <= 0.0 and not _lock:
		set_process(false)
	elif not is_processing():
		set_process(true)


## Quatre coins autour de `c` (rayon `r`) : le « crochet » de verrouillage.
func _brackets(c: Vector2, r: float, color: Color, outline: Color) -> void:
	var arm := r * 0.38
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var corner := c + Vector2(sx * r, sy * r)
			var pts := PackedVector2Array([corner + Vector2(-sx * arm, 0.0), corner, corner + Vector2(0.0, -sy * arm)])
			draw_polyline(pts, outline, 6.0, true)
			draw_polyline(pts, color, 3.0, true)
