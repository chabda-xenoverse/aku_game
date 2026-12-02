class_name Hud
extends CanvasLayer
## Le HUD en jeu : score, vies, bonus, sort chargé, bouclier, barre du boss, titres de niveau et messages flottants.
## Les menus et les écrans de titre / fin de partie sont dans scripts/menu.gd.

# Les éléments du HUD de jeu, un fichier chacun (scripts/hud_*.gd) :
var _score: HudScore             ## En haut à gauche : le score.
var _lives: HudLives             ## Dessous : les vies, en petits chapeaux.
var _bonuses: HudBonuses         ## Dessous : les bonus de puissance et leur niveau.
var _orb: HudOrb                 ## En bas à gauche : l'orbe du sort chargé.
var _shield: HudShield           ## En bas à droite : le bouclier (prêt / actif).
var _boss: HudBoss               ## En haut au centre : la barre du boss.
var _banner: HudBanner           ## En haut : les titres de niveau (sous la barre quand il y a un boss).
var _toasts: HudToast            ## En bas au centre : les petits messages.
var _popups: HudPopups           ## Plein écran : les scores flottants.
var _aim: HudAim                 ## Plein écran : crochet de verrouillage, arc de danger, croix de touche.
var _threats: HudThreats         ## Plein écran : chevrons de danger au bord, triangles des arrivées.
var _recap: HudRecap             ## Au centre-haut : le bilan de fin de niveau (HUD-07).
var _sweep: HudSweep             ## Plein écran : le balayage de wax entre deux niveaux (HUD-07).
var _boss_shown := false         ## La barre du boss est-elle affichée ? (le titre se place dessous, les messages se réduisent)
var bonus_summary := ""          ## Le résumé des bonus en texte (voir set_bonuses), pour les tests.


func _ready() -> void:
	_build_widgets()


## Bords de l'écran : tout le HUD reste dans les coins et en haut, jamais au milieu (le viseur doit rester libre).
const MARGIN := 24.0
const BANNER_TOP := 16.0         ## Le titre de niveau, quand il n'y a pas de boss.
const BANNER_TOP_BOSS := 108.0   ## Sous la barre du boss (qui va de 16 à 100 px), pour une interface à 100 %.


## Pose les éléments du HUD de jeu, ancrés aux bords de la fenêtre (la taille de base est 1280 × 720,
## le HUD s'adapte aux autres formats grâce aux ancres).
func _build_widgets() -> void:
	# Les couches plein écran d'abord : elles sont sous les plaques du HUD.
	_threats = HudThreats.new()
	add_child(_threats)
	_aim = HudAim.new()
	add_child(_aim)
	_popups = HudPopups.new()
	add_child(_popups)
	_score = HudScore.new()
	add_child(_score)
	_lives = HudLives.new()
	add_child(_lives)
	_bonuses = HudBonuses.new()
	add_child(_bonuses)
	_orb = HudOrb.new()
	add_child(_orb)
	_shield = HudShield.new()
	add_child(_shield)
	_boss = HudBoss.new()
	add_child(_boss)
	_banner = HudBanner.new()
	add_child(_banner)
	_toasts = HudToast.new()
	add_child(_toasts)
	_recap = HudRecap.new()
	add_child(_recap)
	_sweep = HudSweep.new()
	add_child(_sweep)
	apply_scale()


## Taille de l'interface (HUD-08) : 100, 125 ou 150 % (`Settings.hud_scale`). Chaque plaque grandit autour du coin où elle est
## ancrée, et la pile en haut à gauche se redécale pour que rien ne se chevauche.
func apply_scale() -> void:
	var k := Settings.hud_scale / 100.0
	_put(_score, Vector2(0.0, 0.0), Vector2(MARGIN, 16.0), k)
	_put(_lives, Vector2(0.0, 0.0), Vector2(MARGIN, 16.0 + (HudScore.SIZE.y + 8.0) * k), k)
	_put(_bonuses, Vector2(0.0, 0.0), Vector2(MARGIN, 16.0 + (HudScore.SIZE.y + 8.0 + _lives.size.y + 10.0) * k), k)
	_put(_orb, Vector2(0.0, 1.0), Vector2(MARGIN, -MARGIN), k)
	_put(_shield, Vector2(1.0, 1.0), Vector2(-MARGIN, -MARGIN), k)
	# La barre du boss et le titre de niveau, déjà larges, ne grandissent pas (à 150 % ils recouvriraient la pile de gauche) ;
	# les messages grandissent un peu.
	var kc := minf(k, 1.0)
	_put(_boss, Vector2(0.5, 0.0), Vector2(0.0, 16.0), kc)
	var banner_top := (BANNER_TOP + (BANNER_TOP_BOSS - BANNER_TOP) * kc) if _boss_shown else BANNER_TOP
	_put(_banner, Vector2(0.5, 0.0), Vector2(0.0, banner_top), kc)
	# Les messages sont en bas au centre : leur pile commence à 160 px du bas, au-dessus de l'orbe et du bouclier (HUD-02).
	_put(_toasts, Vector2(0.5, 1.0), Vector2(0.0, -60.0), minf(k, 1.25))
	_put(_recap, Vector2(0.5, 0.0), Vector2(0.0, 150.0), k)


## Ancre `c` au point `anchor` de la fenêtre (0 à 1 dans les deux sens), à `at` pixels de ce point, et l'agrandit de `k`
## autour de ce point d'ancrage : la plaque reste dans son coin.
func _put(c: Control, anchor: Vector2, at: Vector2, k: float) -> void:
	var s := c.custom_minimum_size
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.offset_left = at.x - s.x * anchor.x
	c.offset_right = c.offset_left + s.x
	c.offset_top = at.y - s.y * anchor.y
	c.offset_bottom = c.offset_top + s.y
	c.pivot_offset = Vector2(s.x * anchor.x, s.y * anchor.y)
	c.scale = Vector2(k, k)


## À appeler à chaque image : score, vies, jauge du sort chargé (0 à 1) et boss (ou null).
func update_stats(score: int, lives: int, charge_ratio: float, boss: Enemy) -> void:
	_score.set_value(score)
	_lives.set_lives(lives)
	_orb.set_ratio(charge_ratio)
	var has_boss := boss != null and is_instance_valid(boss)
	var boss_ratio := 1.0
	if has_boss:
		boss_ratio = float(boss.health) / maxf(float(boss.max_health), 1.0)
	_boss.update_boss(has_boss, boss_ratio, boss.display_name if has_boss and boss is Boss else "")
	if has_boss != _boss_shown:
		_boss_shown = has_boss
		var top := BANNER_TOP_BOSS if has_boss else BANNER_TOP
		_banner.offset_top = top
		_banner.offset_bottom = top + _banner.size.y
		_toasts.max_entries = 1 if has_boss else HudToast.MAX_ENTRIES


## Les niveaux des bonus de puissance (le dictionnaire `witch.power`) : icônes et pastilles sous les vies.
func set_power(power: Dictionary) -> void:
	_bonuses.set_power(power)


## Le bouclier : `stored` s'il est en réserve, `time_left` secondes de protection restantes, `key_name` la touche.
func set_shield(stored: bool, time_left: float, key_name: String) -> void:
	_shield.set_shield(stored, time_left, key_name)


## Les bonus actifs en texte (ancienne interface) : on le garde seulement dans `bonus_summary`,
## l'écran utilise `set_power` et `set_shield`.
func set_bonuses(text: String) -> void:
	bonus_summary = text


## Petit message quand on ramasse un bonus, atterrit, etc. `kind` : un genre de `Bonus.KINDS` pour afficher son icône.
func toast(text: String, color: Color, kind := "") -> void:
	_toasts.push(text, color, kind)


## Titre de niveau (ou « Vue 2D »), en haut au centre.
func flash(text: String) -> void:
	_banner.show_text(text)



## Efface les titres et les messages en cours (les écrans de menu, le pré-chauffage).
func clear_messages() -> void:
	_banner.clear()
	_toasts.clear()
	_recap.clear()
	_sweep.stop()
	_popups.clear()
	_threats.clear()


## Un score flottant (HUD-03) à l'endroit du monde `world_pos` (« +100 » quand un esprit est vaincu, le nom d'un bonus ramassé…).
## `kind` : un genre de `Bonus.KINDS` pour afficher son icône. Rien si le point est derrière la caméra.
func popup(text: String, world_pos: Vector3, color: Color, font_size := 24, kind := "") -> void:
	var p = project(world_pos)
	if p != null:
		_popups.add(text, p, color, font_size, kind)


## Position à l'écran (pixels de l'interface) d'un point du monde, ou null s'il est derrière la caméra.
func project(world_pos: Vector3):
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(world_pos):
		return null
	return cam.unproject_position(world_pos)


## La visée, à appeler à chaque image (JEU-03) : le viseur (point du monde), l'ennemi verrouillé éventuel (point du monde et son
## rayon en mètres), le danger de proximité de 0 à 1.
func update_aim(show_reticle: bool, reticle_world: Vector3, locked: bool, lock_world: Vector3, lock_radius_m: float, danger: float) -> void:
	var r = project(reticle_world) if show_reticle else null
	var l = project(lock_world) if locked else null
	var px := 40.0
	if l != null:
		var edge = project(lock_world + get_viewport().get_camera_3d().global_transform.basis.x * lock_radius_m)
		if edge != null:
			px = (edge as Vector2).distance_to(l) + 10.0
	_aim.set_aim(r != null, r if r != null else Vector2.ZERO, l != null, l if l != null else Vector2.ZERO, px, danger)


## Une touche sur un ennemi : petite croix blanche sur le viseur (JEU-04).
func hit_marker() -> void:
	_aim.hit_marker()


## Dangers hors de vue (HUD-06) : `shots` = liste de {world: Vector3, k: float} (tirs ennemis imminents), `arrivals` = liste de
## {world: Vector3, k: float} (esprits qui arrivent au fond). Le HUD les projette sur l'écran.
func update_threats(shots: Array, arrivals: Array) -> void:
	var cam := get_viewport().get_camera_3d()
	var s: Array = []
	var a: Array = []
	if cam != null:
		for item in shots:
			var w: Vector3 = item["world"]
			if cam.is_position_behind(w):
				continue
			s.append({"screen": cam.unproject_position(w), "k": item["k"]})
		for item in arrivals:
			var w: Vector3 = item["world"]
			if cam.is_position_behind(w):
				continue
			a.append({"screen_x": cam.unproject_position(w).x, "k": item["k"]})
	_threats.set_threats(s, a)


## Nombre de scores flottants, de chevrons (pour les tests).
func popup_count() -> int:
	return _popups.count()


func threat_count() -> int:
	return _threats.count()


## Le bilan de fin de niveau (HUD-07) : `data` = {"kills", "total", "hits", "bonus", "level"}, affiché `life` secondes.
func show_recap(data: Dictionary, life: float) -> void:
	_recap.show_recap(data, life)


## Le balayage de wax vers le niveau suivant (HUD-07), pendant `duration` secondes.
func start_sweep(duration: float) -> void:
	_sweep.start(duration)


## Un bonus ramassé : son icône vole du point du monde `world_pos` jusqu'à sa ligne du HUD (HUD-05). `power` : `witch.power`.
func fly_bonus(kind: String, world_pos: Vector3, power: Dictionary, color: Color) -> void:
	var from = project(world_pos)
	if from == null:
		return
	_popups.fly(kind, from, _bonuses.slot_center(kind, power), color)


## Les bonus de puissance sont-ils affichés en mode compact (une rangée d'icônes) ? Pour les tests.
func bonuses_compact() -> bool:
	return _bonuses.compact
