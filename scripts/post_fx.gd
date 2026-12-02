class_name PostFx
extends CanvasLayer
## Le post-traitement plein écran (GFX-02) : un seul `ColorRect` et un seul shader (shaders/post_fx.gdshader),
## sur la couche 0, donc SOUS le HUD (couche 1) et les menus (couche 2) : ils restent nets.
## Les autres éléments le pilotent par ses propriétés : `damage`, `speed`, `flash`, `desaturate`, `shock`.
## Coût mesuré : environ -8 % d'images/s (211 à 194 en 720p). Coupé en qualité « basse » (Settings.quality = 1).

const SHADER := preload("res://shaders/post_fx.gdshader")

var _rect: ColorRect
var _mat: ShaderMaterial

# Effets de jeu pilotés par les méthodes `hurt()`, `set_low_life()` et `start_death()`. Les durées sont en temps réel (pas
# ralenties par le hit-stop) : on divise le delta par l'échelle de temps.
var _hurt := 0.0                 ## Bords rouges d'une vie perdue : 1 puis 0 en HURT_FADE_TIME.
var _boost_left := 0.0           ## Temps restant de l'aberration renforcée.
var _flash_left := 0.0           ## Temps restant de l'éclair blanc.
var _low_life := false
var _death_t := -1.0             ## Temps depuis la mort (négatif : vivante).
var _t := 0.0

## Bords rouges (0 à 1), quand la sorcière est touchée ou n'a plus qu'une vie.
var damage := 0.0:
	set(v):
		damage = v
		_param("damage", v)
## Flou radial de vitesse (0 à 1).
var speed := 0.0:
	set(v):
		speed = v
		_param("speed", v)
## Éclair blanc (0 à 1).
var flash := 0.0:
	set(v):
		flash = v
		_param("flash", v)
## Désaturation (0 à 1) : la mort ralentit et grise l'image.
var desaturate := 0.0:
	set(v):
		desaturate = v
		_param("desaturate", v)
## Aberration chromatique (0,009 : le rapport proposait 0,014, qui frange encore les fenêtres des bords).
var aberration := 0.009:
	set(v):
		aberration = v
		_param("aberration", v)
## Onde de choc : 0 = rien ; de 0 à 1 l'anneau s'étend et l'image se tord le long de son front.
var shock := 0.0:
	set(v):
		shock = v
		_param("shock", v)


func _init() -> void:
	layer = 0                    # sous le HUD (1) et les menus (2)
	process_mode = Node.PROCESS_MODE_ALWAYS    # les effets continuent pendant la pause et le hit-stop
	name = "PostFx"
	_rect = ColorRect.new()
	_rect.name = "Ecran"
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_rect.material = _mat
	add_child(_rect)
	apply_quality()


## Une vie perdue (FX-02) : bords rouges qui s'éteignent en 0,45 s, aberration ×3 pendant 0,15 s, éclair blanc de 40 ms.
## « Réduire les flashs » : intensité ÷ 3 et plus d'éclair blanc.
func hurt() -> void:
	_hurt = 1.0 / 3.0 if Settings.reduce_flashes else 1.0
	_boost_left = GameConfig.HURT_ABERRATION_TIME
	_flash_left = 0.0 if Settings.reduce_flashes else 0.04


## Dernière vie (HUD-04) : les bords rouges pulsent doucement (0,12 à 0,25, 1 fois par seconde).
func set_low_life(on: bool) -> void:
	_low_life = on


## La mort (FX-02) : l'image se désature en 0,8 s derrière l'écran GAME OVER.
func start_death() -> void:
	if _death_t < 0.0:
		_death_t = 0.0


func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.001)
	_t += real
	_hurt = maxf(_hurt - real / GameConfig.HURT_FADE_TIME, 0.0)
	_boost_left = maxf(_boost_left - real, 0.0)
	_flash_left = maxf(_flash_left - real, 0.0)
	var pulse := 0.0
	if _low_life:
		var calm := 1.0 / 3.0 if Settings.reduce_flashes else 1.0
		pulse = lerpf(GameConfig.LOW_LIFE_VIGNETTE.x, GameConfig.LOW_LIFE_VIGNETTE.y, 0.5 + 0.5 * sin(_t * TAU)) * calm
	damage = maxf(_hurt, pulse)
	aberration = 0.009 * (GameConfig.HURT_ABERRATION_BOOST if _boost_left > 0.0 else 1.0)
	flash = GameConfig.HURT_FLASH if _flash_left > 0.0 else 0.0
	if _death_t >= 0.0:
		_death_t += real
		desaturate = clampf(_death_t / GameConfig.DEATH_DESATURATE_TIME, 0.0, 1.0) * 0.75


## Centre de l'onde de choc, en part de l'écran (0 à 1 dans chaque sens).
func set_shock_center(uv: Vector2) -> void:
	_param("shock_center", uv)


## Qualité « basse » : plus de post-traitement du tout (l'image reste celle du jeu, sans vignette).
func apply_quality() -> void:
	_rect.visible = Settings.quality >= Settings.QUALITY_NORMAL
	_mat.set_shader_parameter("grain", 1.0)


## Le post-traitement est-il à l'écran ?
func is_active() -> bool:
	return _rect.visible


func _param(param: String, value) -> void:
	if _mat != null:
		_mat.set_shader_parameter(param, value)
