class_name PostFx
extends CanvasLayer
## Le post-traitement plein écran (GFX-02) : un seul `ColorRect` et un seul shader (shaders/post_fx.gdshader),
## sur la couche 0, donc SOUS le HUD (couche 1) et les menus (couche 2) : ils restent nets.
## Les autres éléments le pilotent par ses propriétés : `damage`, `speed`, `flash`, `desaturate`, `shock`.
## Coût mesuré : environ -8 % d'images/s (211 à 194 en 720p). Coupé en qualité « basse » (Settings.quality = 1).

const SHADER := preload("res://shaders/post_fx.gdshader")

var _rect: ColorRect
var _mat: ShaderMaterial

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
