class_name GroundShadow
extends MeshInstance3D
## L'ombre de la sorcière sur la route (GFX-03, partie « tache »). Elle suit sa position x, reste au sol, et
## s'étale en s'affaiblissant quand la sorcière monte : c'est le repère d'altitude qui manquait pour viser et
## pour savoir si on passe au-dessus d'une voiture. Visible aussi quand elle court.
##
## ÉCART avec le rapport : l'ombre n'est PAS posée à la verticale de la sorcière. La caméra est à peine 4,8 m derrière elle
## et suit sa hauteur : dès qu'elle est à plus de ~3 m du sol, le point juste en dessous d'elle sort du bas de l'écran
## (vérifié par capture). L'ombre est donc portée vers l'avant, comme par une lampe placée derrière elle (son halo
## orange) : décalage = 1,45 m par mètre d'altitude, au plus 16 m. Elle reste ainsi dans le tiers bas de l'image,
## alignée sur sa position gauche-droite ; plus elle est loin devant, plus la sorcière est haute.
## (Les ombres portées des lumières directionnelles sont une autre fiche, GFX-03 partie b.)

const SIZE := 2.4                 ## Largeur de la tache au sol, en mètres.
const LIFT := 0.08                ## Au-dessus de la chaussée (assez pour ne pas se confondre avec elle).
const BASE_ALPHA := 0.8
const MAX_HEIGHT := 16.0          ## Au-delà, l'ombre est trop pâle pour compter : on la cache.
const FORWARD_PER_METER := 1.45   ## Décalage vers l'avant (-Z) par mètre d'altitude.
const MAX_FORWARD := 16.0

var _witch: Witch
var _mat: ShaderMaterial


func setup(witch: Witch) -> GroundShadow:
	_witch = witch
	name = "OmbreSorciere"
	var q := QuadMesh.new()
	q.size = Vector2(SIZE, SIZE)
	q.orientation = PlaneMesh.FACE_Y
	mesh = q
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/ground_shadow.gdshader")
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return self


func _process(_delta: float) -> void:
	if _witch == null:
		return
	var h := maxf(_witch.feet_y() - GameConfig.GROUND_Y, 0.0)         # hauteur de ses pieds au-dessus de la route
	visible = _witch.visible and h < MAX_HEIGHT
	position = Vector3(_witch.position.x, GameConfig.GROUND_Y + LIFT, _witch.position.z - minf(h * FORWARD_PER_METER, MAX_FORWARD))
	scale = Vector3.ONE * clampf(1.0 + h * 0.15, 1.0, 2.2)
	var strength := BASE_ALPHA / (1.0 + 0.08 * h)
	# Elle approche du sol : l'ombre clignote pour prévenir qu'elle va atterrir (JEU-01).
	if _witch.landing_warning():
		strength *= 1.0 + 0.6 * sin(Time.get_ticks_msec() * 0.018)
	_mat.set_shader_parameter("strength", strength)
