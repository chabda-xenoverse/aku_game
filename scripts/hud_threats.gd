class_name HudThreats
extends Control
## Les dangers hors de vue (HUD-06) :
##  - des chevrons au bord de l'écran pour les tirs ennemis venant de la périphérie ou de hors cadre (au-delà de 70 % de la
##    demi-largeur ou demi-hauteur) qui toucheront la sorcière dans moins de 0,8 s (six au plus ; plus le tir est proche,
##    plus le chevron est grand et opaque) ;
##  - de petits triangles en haut pour les esprits qui arrivent encore au fond de l'avenue (huit au plus).
## L'information passe par la FORME et la taille, pas par la couleur seule ; en contraste élevé, contour blanc.

const EDGE := 34.0

var _chevrons: Array[Dictionary] = []     ## {pos: Vector2, dir: Vector2, k: float 0..1}
var _arrivals: Array[Dictionary] = []     ## {x: float, k: float}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


## Remplace ce qui est affiché. `shots` : liste de {screen: Vector2, k: float} (k : 0 loin → 1 imminent),
## `arrivals` : liste de {screen_x: float, k: float}. Les positions sont celles de l'écran, éventuellement hors du cadre.
func set_threats(shots: Array, arrivals: Array) -> void:
	var rect := get_rect()
	var center := rect.size / 2.0
	_chevrons.clear()
	for s in shots:
		if _chevrons.size() >= GameConfig.THREAT_MAX:
			break
		var p: Vector2 = s["screen"]
		# Seulement ce qui vient de la périphérie (ou de hors cadre) : un tir qui arrive au milieu de l'écran se voit déjà.
		var nx := absf(p.x - center.x) / maxf(rect.size.x / 2.0, 1.0)
		var ny := absf(p.y - center.y) / maxf(rect.size.y / 2.0, 1.0)
		if maxf(nx, ny) < 0.7:
			continue
		var dir := (p - center).normalized() if p.distance_to(center) > 1.0 else Vector2.UP
		_chevrons.append({"pos": _on_edge(center, dir, rect.size), "dir": dir, "k": float(s["k"])})
	_arrivals.clear()
	for a in arrivals:
		if _arrivals.size() >= 8:
			break
		_arrivals.append({"x": clampf(float(a["screen_x"]), 40.0, rect.size.x - 40.0), "k": float(a["k"])})
	queue_redraw()


## Le point du bord de l'écran (rentré de EDGE pixels) où sort le rayon partant du centre dans la direction `dir`.
func _on_edge(center: Vector2, dir: Vector2, size: Vector2) -> Vector2:
	var half := size / 2.0 - Vector2(EDGE, EDGE)
	var kx := half.x / maxf(absf(dir.x), 0.0001)
	var ky := half.y / maxf(absf(dir.y), 0.0001)
	return center + dir * minf(kx, ky)


func clear() -> void:
	_chevrons.clear()
	_arrivals.clear()
	queue_redraw()


func count() -> int:
	return _chevrons.size()


func _draw() -> void:
	var outline := Color.WHITE if Settings.high_contrast else UiStyle.OUTLINE
	for c in _chevrons:
		var k: float = c["k"]
		var dir: Vector2 = c["dir"]
		var side := Vector2(-dir.y, dir.x)
		var size := lerpf(14.0, 28.0, k)
		var tip: Vector2 = c["pos"] + dir * size * 0.6
		var pts := PackedVector2Array([tip - dir * size + side * size, tip, tip - dir * size - side * size])
		draw_polyline(pts, Color(outline, 0.55 + 0.4 * k), 9.0, true)
		draw_polyline(pts, Color(UiStyle.DANGER, 0.5 + 0.5 * k), 5.0, true)
	for a in _arrivals:
		var x: float = a["x"]
		var h := lerpf(8.0, 15.0, float(a["k"]))
		var tri := PackedVector2Array([Vector2(x - h, 6.0), Vector2(x + h, 6.0), Vector2(x, 6.0 + h * 1.4)])
		draw_colored_polygon(tri, Color(UiStyle.WAX_ORANGE, 0.55 + 0.4 * float(a["k"])))
		draw_polyline(tri + PackedVector2Array([tri[0]]), outline, 1.6, true)
