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
var _boss_shown := false         ## La barre du boss est-elle affichée ? (le titre se place dessous, les messages se réduisent)
var bonus_summary := ""          ## Le résumé des bonus en texte (voir set_bonuses), pour les tests.


func _ready() -> void:
	_build_widgets()


## Bords de l'écran : tout le HUD reste dans les coins et en haut, jamais au milieu (le viseur doit rester libre).
const MARGIN := 24.0
const BANNER_TOP := 16.0         ## Le titre de niveau, quand il n'y a pas de boss.
const BANNER_TOP_BOSS := 108.0   ## Sous la barre du boss (qui va de 16 à 100 px).


## Pose les éléments du HUD de jeu, ancrés aux bords de la fenêtre (la taille de base est 1280 × 720,
## le HUD s'adapte aux autres formats grâce aux ancres).
func _build_widgets() -> void:
	_score = HudScore.new()
	_place(_score, Vector2(0.0, 0.0), Vector2(MARGIN, 16.0))
	_lives = HudLives.new()
	_place(_lives, Vector2(0.0, 0.0), Vector2(MARGIN, 88.0))
	_bonuses = HudBonuses.new()
	_place(_bonuses, Vector2(0.0, 0.0), Vector2(MARGIN, 144.0))
	_orb = HudOrb.new()
	_place(_orb, Vector2(0.0, 1.0), Vector2(MARGIN, -MARGIN))
	_shield = HudShield.new()
	_place(_shield, Vector2(1.0, 1.0), Vector2(-MARGIN, -MARGIN))
	_boss = HudBoss.new()
	_place(_boss, Vector2(0.5, 0.0), Vector2(0.0, 16.0))
	_banner = HudBanner.new()
	_place(_banner, Vector2(0.5, 0.0), Vector2(0.0, BANNER_TOP))
	# Les messages sont en bas au centre : leur pile commence à 160 px du bas, au-dessus de l'orbe et du bouclier (HUD-02).
	_toasts = HudToast.new()
	_place(_toasts, Vector2(0.5, 1.0), Vector2(0.0, -60.0))


## Ancre `c` au point `anchor` de la fenêtre (0 à 1 dans les deux sens), à `at` pixels de ce point.
func _place(c: Control, anchor: Vector2, at: Vector2) -> void:
	var s := c.custom_minimum_size
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.offset_left = at.x - s.x * anchor.x
	c.offset_right = c.offset_left + s.x
	c.offset_top = at.y - s.y * anchor.y
	c.offset_bottom = c.offset_top + s.y
	add_child(c)


## À appeler à chaque image : score, vies, jauge du sort chargé (0 à 1) et boss (ou null).
func update_stats(score: int, lives: int, charge_ratio: float, boss: Enemy) -> void:
	_score.set_value(score)
	_lives.set_lives(lives)
	_orb.set_ratio(charge_ratio)
	var has_boss := boss != null and is_instance_valid(boss)
	var boss_ratio := 1.0
	if has_boss:
		boss_ratio = float(boss.health) / maxf(float(boss.max_health), 1.0)
	_boss.update_boss(has_boss, boss_ratio)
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
