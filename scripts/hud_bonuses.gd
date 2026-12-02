class_name HudBonuses
extends Control
## Les bonus de puissance actifs, en colonne sous les vies : un médaillon à la couleur du bonus, son nom,
## des pastilles pour le niveau (jusqu'à GameConfig.MAX_POWER) et le niveau en chiffres.
## Un bonus au maximum se signale par « MAX » en jaune et un cadre doré. Rien ne s'affiche tant qu'on n'a rien ramassé.

const ROW_W := 208.0
const ROW_H := 48.0
const ROW_GAP := 6.0
# Mise en page des textes d'une ligne (le test tests/selftest_hud_fit.gd vérifie qu'ils ne se touchent pas) :
# le nom en 17 px à partir de LABEL_X, le niveau (« +2 » ou « MAX ») en 17 px aligné à droite, à VALUE_RIGHT_MARGIN du bord.
const LABEL_X := 54.0
const LABEL_SIZE := 19
const VALUE_SIZE := 19
const VALUE_RIGHT_MARGIN := 8.0
const TEXT_GAP := 4.0                   ## Espace minimum entre le nom et le niveau.
const CELL_W := 54.0                    ## Mode compact : largeur d'une icône.
const CELL_H := 64.0

var _levels := {}       ## genre -> niveau (seulement ceux qui sont > 0, dans l'ordre de witch.power)
var _pop := {}          ## genre -> 1 juste après un gain, puis redescend à 0
var compact := false    ## Mode compact (HUD-05) : une seule rangée d'icônes, quand on a au moins 3 bonus ou que la fenêtre fait moins de 1000 px.
var _t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(ROW_W + 8.0, 4.0 * (ROW_H + ROW_GAP))
	custom_minimum_size = size
	set_process(false)


## `power` : le dictionnaire `witch.power` (genre -> niveau).
func set_power(power: Dictionary) -> void:
	var changed := false
	var now := {}
	for kind in power:
		var level := int(power[kind])
		if level > 0:
			now[kind] = level
		if level > int(_levels.get(kind, 0)):
			_pop[kind] = 1.0
	if now != _levels:
		_levels = now
		changed = true
	var want_compact := now.size() >= 3 or DisplayServer.window_get_size().x < 1000
	if want_compact != compact:
		compact = want_compact
		changed = true
	if changed:
		_resize()
	if changed:
		set_process(true)
		queue_redraw()


## La taille du widget suit le mode et le nombre de bonus.
func _resize() -> void:
	if compact:
		size = Vector2(maxf(_levels.size(), 1) * CELL_W + 10.0, CELL_H)
	else:
		size = Vector2(ROW_W + 8.0, 4.0 * (ROW_H + ROW_GAP))


## Où est l'icône du bonus `kind` dans le HUD (pixels de l'écran), pour y faire voler l'icône ramassée (HUD-05).
## `power` : `witch.power` ; le bonus ramassé compte déjà. L'ordre est celui de `witch.power`.
func slot_center(kind: String, power: Dictionary) -> Vector2:
	var index := 0
	for k in power:
		if k == kind:
			break
		if int(power[k]) > 0:
			index += 1
	var local := Vector2(CELL_W * index + 5.0 + CELL_W / 2.0, 24.0) if compact else Vector2(27.0, index * (ROW_H + ROW_GAP) + ROW_H / 2.0)
	return get_global_transform() * local


func _process(delta: float) -> void:
	_t += delta
	var any := false
	for kind in _pop.keys():
		_pop[kind] = maxf(float(_pop[kind]) - delta * 2.5, 0.0)
		if _pop[kind] > 0.0:
			any = true
		else:
			_pop.erase(kind)
	queue_redraw()
	if not any:
		set_process(false)


func _draw() -> void:
	if compact:
		_draw_compact()
		return
	var row := 0
	for kind in _levels:
		var level := int(_levels[kind])
		var info: Dictionary = Bonus.KINDS.get(kind, {"label": str(kind).to_upper(), "color": UiStyle.TEXT})
		var color: Color = info["color"]
		var pop := float(_pop.get(kind, 0.0))
		var maxed := level >= GameConfig.MAX_POWER
		var y := row * (ROW_H + ROW_GAP)
		HudDraw.plate(self, Rect2(0.0, y, ROW_W, ROW_H), color.lerp(UiStyle.WAX_YELLOW, 0.5 * pop if not maxed else 1.0),
				UiStyle.HUD_PLATE, 10, false)
		var c := Vector2(27.0, y + ROW_H / 2.0)
		HudDraw.medallion(self, c, 18.0 * (1.0 + 0.3 * pop), color, pop)
		HudDraw.glyph(self, kind, c, 10.0 * (1.0 + 0.3 * pop), color.lightened(0.2))
		var label: String = info["label"]
		HudDraw.text(self, Vector2(LABEL_X, y + 21.0), label, LABEL_SIZE, color.lightened(0.45), HORIZONTAL_ALIGNMENT_LEFT, -1.0, false)
		HudDraw.pips(self, Vector2(60.0, y + 34.0), GameConfig.MAX_POWER, level, UiStyle.WAX_YELLOW if maxed else color)
		# À droite : le niveau, ou « MAX » quand on ne peut plus monter.
		HudDraw.text(self, Vector2(ROW_W - VALUE_RIGHT_MARGIN - 60.0, y + 32.0), "MAX" if maxed else "+%d" % level, VALUE_SIZE,
				UiStyle.WAX_YELLOW if maxed else UiStyle.TEXT, HORIZONTAL_ALIGNMENT_RIGHT, 60.0)
		row += 1


## Mode compact : une plaque, une icône par bonus (médaillon et glyphe), les pastilles de niveau dessous. ≈ 150 px de moins en hauteur.
func _draw_compact() -> void:
	if _levels.is_empty():
		return
	var any_max := false
	for kind in _levels:
		if int(_levels[kind]) >= GameConfig.MAX_POWER:
			any_max = true
	HudDraw.plate(self, Rect2(Vector2.ZERO, Vector2(_levels.size() * CELL_W + 10.0, CELL_H)), UiStyle.WAX_YELLOW if any_max else UiStyle.WAX_ORANGE,
			UiStyle.HUD_PLATE, 10, false)
	var i := 0
	for kind in _levels:
		var level := int(_levels[kind])
		var info: Dictionary = Bonus.KINDS.get(kind, {"label": str(kind).to_upper(), "color": UiStyle.TEXT})
		var color: Color = info["color"]
		var pop := float(_pop.get(kind, 0.0))
		var maxed := level >= GameConfig.MAX_POWER
		var c := Vector2(5.0 + CELL_W * (i + 0.5), 25.0)
		var shimmer := 0.5 + 0.5 * sin(_t * 18.0) if maxed and pop > 0.0 else 0.0       # « MAX » : scintillement doré de 0,5 s
		HudDraw.medallion(self, c, 18.0 * (1.0 + 0.3 * pop), UiStyle.WAX_YELLOW if maxed else color, maxf(pop, shimmer))
		HudDraw.glyph(self, kind, c, 10.0 * (1.0 + 0.3 * pop), color.lightened(0.2))
		HudDraw.pips(self, Vector2(c.x - 13.5, 52.0), GameConfig.MAX_POWER, level, UiStyle.WAX_YELLOW if maxed else color, 3.6, 9.0)
		i += 1
