class_name HudBonuses
extends Control
## Les bonus de puissance actifs, en colonne sous les vies : un médaillon à la couleur du bonus, son nom,
## des pastilles pour le niveau (jusqu'à GameConfig.MAX_POWER) et le niveau en chiffres.
## Un bonus au maximum se signale par « MAX » en jaune et un cadre doré. Rien ne s'affiche tant qu'on n'a rien ramassé.

const ROW_W := 188.0
const ROW_H := 48.0
const ROW_GAP := 6.0
# Mise en page des textes d'une ligne (le test tests/selftest_hud_fit.gd vérifie qu'ils ne se touchent pas) :
# le nom en 17 px à partir de LABEL_X, le niveau (« +2 » ou « MAX ») en 17 px aligné à droite, à VALUE_RIGHT_MARGIN du bord.
const LABEL_X := 54.0
const LABEL_SIZE := 17
const VALUE_SIZE := 17
const VALUE_RIGHT_MARGIN := 8.0
const TEXT_GAP := 4.0                   ## Espace minimum entre le nom et le niveau.

var _levels := {}       ## genre -> niveau (seulement ceux qui sont > 0, dans l'ordre de witch.power)
var _pop := {}          ## genre -> 1 juste après un gain, puis redescend à 0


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
	if changed:
		set_process(true)
		queue_redraw()


func _process(delta: float) -> void:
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
