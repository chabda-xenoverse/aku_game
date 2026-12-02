class_name City
extends Node3D
## Cotonou la nuit, vue depuis le balai : une grande avenue bordée d'immeubles,
## de palmiers et de lampadaires, qui défile vers la caméra.
## Au loin : la ligne des toits, la lune et les étoiles. Sur la route : des voitures.
## Les immeubles, les voitures, les lampadaires et les palmiers sont des modèles CC0
## (voir assets/CREDITS.md) ; leurs fenêtres s'allument la nuit grâce à un masque d'émission.

const NEAR_Z := 30.0          ## Un élément qui dépasse la caméra repart au fond…
const FAR_Z := -300.0         ## …à cette profondeur.
const ROAD_HALF := 4.0        ## Demi-largeur de la chaussée.
const FRONT_ROW_X := 10.0     ## Façades de la première rangée d'immeubles.
const BACK_ROW_X := 26.0      ## Deuxième rangée, plus haute, derrière.

const CITY_DIR := "res://assets/models/city/"
const NATURE_DIR := "res://assets/models/nature/"
const BUILDINGS := ["A", "B", "C", "D", "E", "F", "G", "H"]
const CARS := ["car_taxi", "car_sedan", "car_hatchback", "car_stationwagon"]
const PALMS := ["ExoticPalmDefalt", "ExoticPalmOld", "ExoticPalmCurve", "ExoticPalmYoung"]
const PALM_HEIGHT := 9.0      ## Hauteur voulue d'un palmier, en mètres.
const CAR_HEIGHT := 1.6
const LAMP_HEIGHT := 7.5
const LANES := [-3.0, -1.3, 1.3, 3.0]   ## Quatre voies de circulation : les deux du côté -X viennent vers nous, les deux autres s'éloignent.
const LANE_SPEEDS := [8.0, 11.0, 11.0, 8.0]
const CARS_PER_LANE := 4

var _scrolling: Node3D        ## Tout ce qui défile est enfant de ce nœud.
var _cars: Array[Node3D] = []
var _car_speeds: Array[float] = []
var _bounds := {}             ## Taille de chaque modèle, mesurée une seule fois.
var _colliders: Array[Dictionary] = []   ## Les obstacles du sol : {node, half (demi-largeur x, demi-longueur z), height, kind}.
var _window_mesh: QuadMesh
var _window_mats: Array[StandardMaterial3D] = []
var _wall_mats: Array[StandardMaterial3D] = []
var _moon: DirectionalLight3D         ## La lumière de la lune (ses ombres : qualité haute).
var _road_mat: ShaderMaterial          ## L'asphalte : son bruit défile avec la ville.
var _scroll := 0.0                     ## Distance parcourue par le décor (pour l'asphalte).
var _pool_mesh: QuadMesh               ## Flaque de lumière sous les lampadaires (partagée par tous).
var _pool_mat: ShaderMaterial

# Habillage par ville (CONT-01) : chaque niveau a sa ville (City.THEMES, choisie par game._load_level via set_theme).
# Les bâtiments, voitures et palmiers restent les mêmes modèles CC0 partout (comme pour Cotonou) ; ce qui change,
# c'est l'ambiance (ciel, brume, lumières) et le monument. Tout est réglé d'un coup, caché par le balayage de wax
# entre deux niveaux (HUD-07) : jamais pendant que le joueur regarde.
var theme := "cotonou"
var _sky_mat: ProceduralSkyMaterial
var _env: Environment
var _dome_mat: ShaderMaterial
var _skyline_mat: StandardMaterial3D
var _lamp_lights: Array[OmniLight3D] = []
var _monument: Node3D
var _monument_pos := Vector3.ZERO

const THEMES := {
	"cotonou": {
		"sky_top": Color(0.01, 0.015, 0.05), "sky_horizon": Color(0.2, 0.09, 0.13),
		"ground_horizon": Color(0.2, 0.09, 0.13), "ground_bottom": Color(0.01, 0.01, 0.02),
		"fog": Color(0.17, 0.09, 0.19), "ambient": Color(0.16, 0.18, 0.32),
		"moon": Color(0.6, 0.7, 1.0), "lamp": Color(1.0, 0.62, 0.3),
		"skyline": Color(0.06, 0.06, 0.1), "dome": Color(0.9, 0.35, 0.25),
		"windows": [Color(1.0, 0.72, 0.35), Color(1.0, 0.85, 0.55), Color(0.7, 0.85, 1.0), Color(1.0, 0.55, 0.25)],
	},
	"porto_novo": {   # la lagune : ambiance plus fraîche, bleu-vert.
		"sky_top": Color(0.01, 0.03, 0.05), "sky_horizon": Color(0.08, 0.18, 0.2),
		"ground_horizon": Color(0.08, 0.18, 0.2), "ground_bottom": Color(0.0, 0.02, 0.03),
		"fog": Color(0.07, 0.17, 0.2), "ambient": Color(0.14, 0.22, 0.28),
		"moon": Color(0.65, 0.85, 0.95), "lamp": Color(0.7, 0.92, 0.9),
		"skyline": Color(0.05, 0.09, 0.1), "dome": Color(0.25, 0.55, 0.55),
		"windows": [Color(0.6, 0.95, 0.9), Color(0.85, 0.95, 0.75), Color(1.0, 0.85, 0.55), Color(0.55, 0.8, 1.0)],
	},
	"parakou": {   # le carrefour du Nord : savane sèche, lueur ocre.
		"sky_top": Color(0.03, 0.02, 0.02), "sky_horizon": Color(0.28, 0.16, 0.06),
		"ground_horizon": Color(0.28, 0.16, 0.06), "ground_bottom": Color(0.02, 0.015, 0.01),
		"fog": Color(0.22, 0.13, 0.07), "ambient": Color(0.24, 0.18, 0.12),
		"moon": Color(0.95, 0.8, 0.55), "lamp": Color(1.0, 0.5, 0.15),
		"skyline": Color(0.09, 0.07, 0.05), "dome": Color(0.85, 0.5, 0.15),
		"windows": [Color(1.0, 0.75, 0.3), Color(1.0, 0.6, 0.25), Color(0.95, 0.85, 0.5), Color(0.85, 0.5, 0.2)],
	},
	"ouidah": {   # la côte : turquoise et embruns.
		"sky_top": Color(0.01, 0.02, 0.05), "sky_horizon": Color(0.05, 0.16, 0.22),
		"ground_horizon": Color(0.05, 0.16, 0.22), "ground_bottom": Color(0.0, 0.01, 0.03),
		"fog": Color(0.05, 0.15, 0.2), "ambient": Color(0.14, 0.24, 0.3),
		"moon": Color(0.75, 0.9, 1.0), "lamp": Color(0.75, 0.9, 1.0),
		"skyline": Color(0.04, 0.08, 0.1), "dome": Color(0.2, 0.6, 0.65),
		"windows": [Color(0.65, 0.95, 0.95), Color(1.0, 0.8, 0.45), Color(0.6, 0.85, 1.0), Color(1.0, 0.65, 0.3)],
	},
	"abomey": {   # la ville royale : terre cuite et ocre rouge.
		"sky_top": Color(0.02, 0.01, 0.02), "sky_horizon": Color(0.26, 0.1, 0.08),
		"ground_horizon": Color(0.26, 0.1, 0.08), "ground_bottom": Color(0.02, 0.01, 0.01),
		"fog": Color(0.2, 0.08, 0.08), "ambient": Color(0.22, 0.14, 0.14),
		"moon": Color(0.9, 0.75, 0.65), "lamp": Color(1.0, 0.35, 0.2),
		"skyline": Color(0.08, 0.05, 0.05), "dome": Color(0.75, 0.25, 0.2),
		"windows": [Color(1.0, 0.65, 0.3), Color(0.95, 0.5, 0.25), Color(1.0, 0.8, 0.5), Color(0.8, 0.4, 0.2)],
	},
}


func _ready() -> void:
	_window_mesh = QuadMesh.new()
	_window_mesh.size = Vector2(0.6, 0.75)
	for c in [Color(1.0, 0.72, 0.35), Color(1.0, 0.85, 0.55), Color(0.7, 0.85, 1.0), Color(1.0, 0.55, 0.25)]:
		_window_mats.append(Fx.mat(c, 2.5))
	for c in [Color(0.16, 0.12, 0.1), Color(0.12, 0.12, 0.15), Color(0.2, 0.15, 0.1), Color(0.1, 0.1, 0.12)]:
		_wall_mats.append(Fx.mat(c))

	_scrolling = Node3D.new()
	add_child(_scrolling)

	_build_environment()
	_build_sky()
	_build_ground()
	_build_skyline()
	for side in [-1.0, 1.0]:
		_building_row(side, FRONT_ROW_X, Vector2(7, 13), true)
		_building_row(side, BACK_ROW_X, Vector2(14, 30), false)
		_street_furniture(side)
	_road_markings()
	_road_props()
	_build_cars()


## Vue de côté : la caméra est du côté x > 0, on cache ce qui lui boucherait la vue.
func set_side_view(on: bool) -> void:
	for child in _scrolling.get_children():
		(child as Node3D).visible = not (on and (child as Node3D).position.x > 0.0)
	# Les voitures des voies proches de la caméra masqueraient la sorcière : on ne garde que celles du fond.
	# Cachées, elles ne comptent pas non plus pour les collisions.
	for car in _cars:
		car.visible = not (on and car.position.x > 0.0)


## Les ombres de la lune sur les façades et la route (qualité haute seulement : -26 % d'images/s mesurés par le rapport).
func set_shadows(on: bool) -> void:
	_moon.shadow_enabled = on
	_moon.directional_shadow_max_distance = 60.0


func _process(delta: float) -> void:
	var span := NEAR_Z - FAR_Z
	var step := GameConfig.SCROLL_SPEED * delta
	_scroll += step
	_road_mat.set_shader_parameter("scroll", _scroll)
	for child in _scrolling.get_children():
		var n := child as Node3D
		n.position.z += step
		if n.position.z > NEAR_Z:
			n.position.z -= span
	for i in _cars.size():
		var m := _cars[i]
		m.position.z += (_car_speeds[i] + GameConfig.SCROLL_SPEED) * delta
		if m.position.z > NEAR_Z:
			m.position.z -= span
		elif m.position.z < FAR_Z:
			m.position.z += span


func _build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.01, 0.015, 0.05)
	sky_mat.sky_horizon_color = Color(0.2, 0.09, 0.13)   # lueur orangée de la ville
	sky_mat.ground_horizon_color = Color(0.2, 0.09, 0.13)
	sky_mat.ground_bottom_color = Color(0.01, 0.01, 0.02)
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.16, 0.18, 0.32)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# Étalonnage de nuit (GFX-01) : un peu plus de contraste, moins de saturation, pour que les façades se calment
	# et que les vraies lumières (lampadaires, fenêtres) ressortent. Coût mesuré : aucun.
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 0.86
	env.glow_enabled = true
	env.glow_intensity = 1.1
	env.glow_bloom = 0.10
	# Brume de nuit : les esprits sortent du fond de l'avenue.
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.17, 0.09, 0.19)
	env.fog_density = 1.0
	env.fog_depth_begin = 18.0
	env.fog_depth_end = 240.0
	env.fog_depth_curve = 1.4
	env.fog_sky_affect = 0.0
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	_sky_mat = sky_mat
	_env = env

	var moonlight := DirectionalLight3D.new()
	moonlight.light_color = Color(0.6, 0.7, 1.0)
	moonlight.light_energy = 0.45
	moonlight.rotation_degrees = Vector3(-35.0, 150.0, 0.0)
	moonlight.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(moonlight)
	_moon = moonlight


func _build_sky() -> void:
	var moon_pos := Vector3(90, 110, -480)
	# La lune : un disque clair avec quelques « mers » (shaders/sky_moon.gdshader), et un halo doux qui se tourne
	# vers la caméra (shader des effets, additif, sans brouillard).
	var moon_mat := ShaderMaterial.new()
	moon_mat.shader = load("res://shaders/sky_moon.gdshader")
	Fx.mesh(self, Fx.sphere(20.0, 32), moon_mat, moon_pos)
	var halo := Fx.mesh(self, Effects.quad(), Effects.glow_material(Color(0.7, 0.8, 1.0), 0.8, 2.2, 0.0), moon_pos + Vector3(0, 0, 25))
	halo.scale = Vector3.ONE * 260.0

	# Dôme de lumière de la ville, derrière la ligne des toits : l'horizon se réchauffe.
	var dome_mat := ShaderMaterial.new()
	dome_mat.shader = load("res://shaders/sky_glow.gdshader")
	var dome_mesh := QuadMesh.new()
	dome_mesh.size = Vector2(1500, 150)
	Fx.mesh(self, dome_mesh, dome_mat, Vector3(0, GameConfig.GROUND_Y + 75.0, -440))
	_dome_mat = dome_mat

	# Les étoiles : 400 petites et 60 plus grosses, chacune d'une teinte (blanc, bleuté, chaud) et qui scintille.
	var tints := [Color(0.9, 0.92, 1.0), Color(0.75, 0.85, 1.0), Color(1.0, 0.92, 0.78), Color(1.0, 0.97, 0.95)]
	var stars := MultiMesh.new()
	stars.transform_format = MultiMesh.TRANSFORM_3D
	stars.use_colors = true
	stars.mesh = Fx.sphere(0.5, 6)
	stars.instance_count = 460
	for i in stars.instance_count:
		var big := i >= 400
		var basis := Basis().scaled(Vector3.ONE * (randf_range(1.8, 3.0) if big else randf_range(0.5, 1.6)))
		var pos := Vector3(randf_range(-700, 700), randf_range(40, 500), randf_range(-560, -500))
		stars.set_instance_transform(i, Transform3D(basis, pos))
		var c: Color = tints.pick_random()
		stars.set_instance_color(i, Color(c.r * randf_range(0.8, 1.0), c.g, c.b * randf_range(0.8, 1.0)))
	var stars_node := MultiMeshInstance3D.new()
	stars_node.multimesh = stars
	var stars_mat := ShaderMaterial.new()
	stars_mat.shader = load("res://shaders/sky_stars.gdshader")
	stars_node.material_override = stars_mat
	add_child(stars_node)


func _build_ground() -> void:
	var y := GameConfig.GROUND_Y
	var ground := PlaneMesh.new()
	ground.size = Vector2(900, 900)
	Fx.mesh(self, ground, Fx.mat(Color(0.05, 0.04, 0.045)), Vector3(0, y - 0.02, -300))
	var laterite := PlaneMesh.new()   # bas-côtés en terre rouge
	laterite.size = Vector2((FRONT_ROW_X) * 2.0, 900)
	Fx.mesh(self, laterite, Fx.mat(Color(0.32, 0.12, 0.05)), Vector3(0, y, -300))
	var road := PlaneMesh.new()
	road.size = Vector2(ROAD_HALF * 2.0, 900)
	_road_mat = ShaderMaterial.new()     # asphalte légèrement bleuté, au bruit doux qui défile (GFX-05)
	_road_mat.shader = load("res://shaders/road_asphalt.gdshader")
	Fx.mesh(self, road, _road_mat, Vector3(0, y + 0.01, -300))


## Ligne des toits au loin, immobile : donne l'horizon de la ville.
func _build_skyline() -> void:
	_skyline_mat = Fx.mat(Color(0.06, 0.06, 0.1))
	for i in 70:
		var w := randf_range(12, 30)
		var h := randf_range(15, 60)
		var b := _building(w, h, 15.0, _skyline_mat, 0.06, false)
		b.position = Vector3(randf_range(-320, 320), GameConfig.GROUND_Y, randf_range(-360, -330))
		add_child(b)


## Enregistre un obstacle du sol. half = demi-largeur (x) et demi-longueur (z) ; height = hauteur au-dessus du sol.
func _register(node: Node3D, half: Vector2, height: float, kind: String) -> void:
	_colliders.append({"node": node, "half": half, "height": height, "kind": kind})


## Les obstacles dont la profondeur est proche de z (pour les collisions de la sorcière).
## Ceux qu'on a cachés (vue 2D : le côté de la caméra) ne comptent pas.
func colliders_near(z: float, margin: float) -> Array[Dictionary]:
	var near: Array[Dictionary] = []
	for c in _colliders:
		var node: Node3D = c["node"]
		var half: Vector2 = c["half"]
		if absf(node.position.z - z) < half.y + margin and node.is_visible_in_tree():
			near.append(c)
	return near


## Taille d'un modèle (mesurée une fois, puis gardée).
func _box_of(path: String) -> AABB:
	if not _bounds.has(path):
		var model := Models.load_scene(path)
		_bounds[path] = Models.bounds(model)
		model.free()
	return _bounds[path]


## Un modèle mis à l'échelle et posé dans un pivot, que l'appelant place ensuite.
##   "centre"  : centré en x et z, base au sol (voitures)
##   "facade"  : centré en x, façade (z max) à l'origine du pivot, base au sol (immeubles)
##   "origine" : l'origine du modèle sert de pied (palmiers, lampadaires)
func _place(path: String, scale: float, mode := "centre") -> Node3D:
	var pivot := Node3D.new()
	var model := Models.load_scene(path)
	model.scale = Vector3.ONE * scale
	var box := _box_of(path)
	var cx := box.position.x + box.size.x / 2.0
	var cz := box.position.z + box.size.z / 2.0
	match mode:
		"facade":
			model.position = Vector3(-cx, -box.position.y, -(box.position.z + box.size.z)) * scale
		"origine":
			model.position = Vector3.ZERO
		_:
			model.position = Vector3(-cx, -box.position.y, -cz) * scale
	pivot.add_child(model)
	return pivot


## Une rangée d'immeubles le long de l'avenue. side = -1 à gauche, +1 à droite.
## Chaque immeuble est un modèle choisi au hasard, agrandi jusqu'à une hauteur tirée dans `height`.
func _building_row(side: float, x_front: float, height: Vector2, with_monument: bool) -> void:
	var z := FAR_Z
	var index := 0
	while z < NEAR_Z:
		if with_monument and side < 0.0 and index == 6:
			# Le monument de la ville : une trouée dans la rangée de gauche (change avec set_theme).
			_monument_pos = Vector3(side * (x_front + 6.0), GameConfig.GROUND_Y, z + 15.0)
			_monument = _monument_for_theme(theme)
			_monument.position = _monument_pos
			_scrolling.add_child(_monument)
			z += 30.0
		else:
			var path: String = CITY_DIR + "building_%s_withoutBase.gltf" % BUILDINGS.pick_random()
			var box := _box_of(path)
			var scale := randf_range(height.x, height.y) / box.size.y
			var width := box.size.x * scale
			var b := _place(path, scale, "facade")
			# La façade regarde vers +Z dans le modèle : on la tourne vers la route.
			b.rotation.y = -side * PI / 2.0
			b.position = Vector3(side * x_front, GameConfig.GROUND_Y, z + width / 2.0)
			Models.light_windows(b)
			_scrolling.add_child(b)
			z += width + randf_range(0.3, 2.0)
		index += 1


## Un immeuble, façade vers +Z, posé au sol.
func _building(w: float, h: float, d: float, wall: Material, window_chance: float, shops: bool) -> Node3D:
	var b := Node3D.new()
	Fx.mesh(b, Fx.box(Vector3(w, h, d)), wall, Vector3(0, h / 2.0, 0))

	var cols := int(w / 1.6)
	var floors := int((h - 1.5) / 2.0)
	var margin := (w - cols * 1.6) / 2.0
	for f in floors:
		for c in cols:
			if randf() < window_chance:
				var pos := Vector3(-w / 2.0 + margin + 0.8 + c * 1.6, 2.6 + f * 2.0, d / 2.0 + 0.02)
				Fx.mesh(b, _window_mesh, _window_mats.pick_random(), pos)

	# Réservoir d'eau sur le toit, très courant à Cotonou.
	if randf() < 0.45:
		Fx.mesh(b, Fx.cylinder(0.6, 0.6, 1.2), Fx.mat(Color(0.12, 0.12, 0.14)),
				Vector3(randf_range(-w / 3.0, w / 3.0), h + 0.6, 0))

	# Enseigne lumineuse de boutique au rez-de-chaussée.
	if shops and randf() < 0.65:
		var colors := [Color(1.0, 0.85, 0.1), Color(0.1, 0.8, 0.3), Color(0.9, 0.15, 0.15), Color(0.2, 0.5, 1.0)]
		Fx.mesh(b, Fx.box(Vector3(w * 0.6, 0.7, 0.1)), Fx.mat(colors.pick_random(), 2.0),
				Vector3(0, 2.8, d / 2.0 + 0.1))
	return b


## Change de ville (CONT-01) : ciel, brume, lumières et monument. Appelé par game._load_level, pendant le
## balayage de wax qui cache l'écran entre deux niveaux (jamais pendant que le joueur regarde).
func set_theme(new_theme: String) -> void:
	if not THEMES.has(new_theme):
		new_theme = "cotonou"
	theme = new_theme
	var t: Dictionary = THEMES[theme]
	_sky_mat.sky_top_color = t["sky_top"]
	_sky_mat.sky_horizon_color = t["sky_horizon"]
	_sky_mat.ground_horizon_color = t["ground_horizon"]
	_sky_mat.ground_bottom_color = t["ground_bottom"]
	_env.fog_light_color = t["fog"]
	_env.ambient_light_color = t["ambient"]
	_moon.light_color = t["moon"]
	_dome_mat.set_shader_parameter("color", t["dome"])
	_skyline_mat.albedo_color = t["skyline"]
	var windows: Array = t["windows"]
	for i in _window_mats.size():
		var c: Color = windows[i % windows.size()]
		_window_mats[i].albedo_color = c
		_window_mats[i].emission = c
	for light in _lamp_lights:
		light.light_color = t["lamp"]
	if _monument != null and is_instance_valid(_monument):
		_monument.queue_free()
	_monument = _monument_for_theme(theme)
	_monument.position = _monument_pos
	_scrolling.add_child(_monument)


## Le monument de la ville, à la place de l'Étoile Rouge : un par thème (tous inventés, pour rester neutres).
func _monument_for_theme(t: String) -> Node3D:
	match t:
		"porto_novo":
			return _baobab_monument()
		"parakou":
			return _clocktower_monument()
		"ouidah":
			return _lighthouse_monument()
		"abomey":
			return _palace_wall_monument()
		_:
			return _red_star_monument()


## Porto-Novo, la lagune : un grand baobab.
func _baobab_monument() -> Node3D:
	var m := Node3D.new()
	var bark := Fx.mat(Color(0.32, 0.22, 0.15))
	Fx.mesh(m, Fx.cylinder(1.6, 2.2, 7.0, 10), bark, Vector3(0, 3.5, 0))
	var crown := Fx.mat(Color(0.18, 0.28, 0.14))
	for i in 7:
		var a := TAU * i / 7.0
		var r := randf_range(1.6, 2.4)
		Fx.mesh(m, Fx.sphere(r, 10), crown, Vector3(cos(a) * 1.8, 7.5 + sin(a) * 0.6, sin(a) * 1.8))
	Fx.mesh(m, Fx.sphere(2.6, 12), crown, Vector3(0, 8.2, 0))
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.6, 0.95, 0.85)
	glow.light_energy = 3.0
	glow.omni_range = 18.0
	glow.position = Vector3(0, 8.0, 0)
	m.add_child(glow)
	return m


## Parakou, le carrefour du Nord : une tour-horloge.
func _clocktower_monument() -> Node3D:
	var m := Node3D.new()
	var stone := Fx.mat(Color(0.5, 0.42, 0.3))
	Fx.mesh(m, Fx.box(Vector3(4, 1.0, 4)), stone, Vector3(0, 0.5, 0))
	Fx.mesh(m, Fx.cylinder(1.3, 1.6, 14.0, 10), stone, Vector3(0, 8.0, 0))
	var face := Fx.mat(Color(0.95, 0.85, 0.6), 1.5)
	Fx.mesh(m, Fx.cylinder(1.5, 1.5, 0.3, 16), face, Vector3(0, 15.2, 1.4), Vector3(PI / 2.0, 0, 0))
	var needle := Fx.mat(Color(0.1, 0.1, 0.1))
	Fx.mesh(m, Fx.box(Vector3(0.12, 1.0, 0.05)), needle, Vector3(0, 15.6, 1.56))
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.75, 0.4)
	glow.light_energy = 4.0
	glow.omni_range = 16.0
	glow.position = Vector3(0, 15.2, 1.6)
	m.add_child(glow)
	return m


## Ouidah, la côte : un phare.
func _lighthouse_monument() -> Node3D:
	var m := Node3D.new()
	var white := Fx.mat(Color(0.85, 0.85, 0.82))
	var red := Fx.mat(Color(0.65, 0.15, 0.12))
	Fx.mesh(m, Fx.cylinder(1.8, 2.2, 3.0, 12), white, Vector3(0, 1.5, 0))
	Fx.mesh(m, Fx.cylinder(1.1, 1.8, 10.0, 12), white, Vector3(0, 8.0, 0))
	Fx.mesh(m, Fx.cylinder(1.3, 1.3, 1.0, 12), red, Vector3(0, 13.5, 0))
	var lamp_glow := OmniLight3D.new()
	lamp_glow.light_color = Color(1.0, 0.95, 0.75)
	lamp_glow.light_energy = 6.0
	lamp_glow.omni_range = 26.0
	lamp_glow.position = Vector3(0, 14.3, 0)
	m.add_child(lamp_glow)
	Fx.mesh(m, Fx.sphere(0.9, 10), Fx.mat(Color(1.0, 0.95, 0.8), 4.0), Vector3(0, 14.3, 0))
	return m


## Abomey, la ville royale : un pan de mur de terre et deux piliers, au motif en losanges (invention neutre,
## sans scène ni symbole précis).
func _palace_wall_monument() -> Node3D:
	var m := Node3D.new()
	var clay := Fx.mat(Color(0.45, 0.22, 0.14))
	Fx.mesh(m, Fx.box(Vector3(8.0, 3.2, 0.8)), clay, Vector3(0, 1.6, 0))
	var trim := Fx.mat(Color(0.7, 0.45, 0.2), 0.6)
	for i in 6:
		Fx.mesh(m, Fx.box(Vector3(0.9, 0.9, 0.9)), trim, Vector3(-3.0 + i * 1.2, 3.0, 0.5), Vector3(0, 0, PI / 4.0))
	for side in [-1.0, 1.0]:
		Fx.mesh(m, Fx.cylinder(0.5, 0.6, 4.4, 10), clay, Vector3(side * 4.4, 2.2, 0))
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.65, 0.35)
	glow.light_energy = 3.5
	glow.omni_range = 16.0
	glow.position = Vector3(0, 3.0, 2.0)
	m.add_child(glow)
	return m


## La Place de l'Étoile Rouge : une colonne surmontée d'une étoile rouge.
func _red_star_monument() -> Node3D:
	var m := Node3D.new()
	var stone := Fx.mat(Color(0.55, 0.5, 0.45))
	Fx.mesh(m, Fx.box(Vector3(6, 1.2, 6)), stone, Vector3(0, 0.6, 0))
	Fx.mesh(m, Fx.cylinder(0.6, 0.9, 16, 16), stone, Vector3(0, 9.2, 0))
	var star := Node3D.new()
	star.position = Vector3(0, 19.5, 0)
	star.rotation.y = PI / 2.0   # face à l'avenue
	m.add_child(star)
	var red := Fx.mat(Color(1.0, 0.08, 0.05), 3.5)
	var spike := PrismMesh.new()
	spike.size = Vector3(1.4, 2.4, 0.5)
	for i in 5:
		var a := TAU * i / 5.0
		Fx.mesh(star, spike, red, Vector3(-sin(a), cos(a), 0) * 1.6, Vector3(0, 0, a))
	Fx.mesh(star, Fx.sphere(1.0, 12), red)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.15, 0.1)
	glow.light_energy = 5.0
	glow.omni_range = 22.0
	star.add_child(glow)
	return m


## Lampadaires et palmiers en alternance au bord de la route.
func _street_furniture(side: float) -> void:
	var z := FAR_Z + (0.0 if side < 0.0 else 10.0)
	var lamp := true
	while z < NEAR_Z:
		var item := Node3D.new()
		_scrolling.add_child(item)
		if lamp:
			item.position = Vector3(side * (ROAD_HALF + 1.5), GameConfig.GROUND_Y, z)
			var path := CITY_DIR + "streetlight.gltf"
			var post := _place(path, LAMP_HEIGHT / _box_of(path).size.y, "origine")
			# Le bras du lampadaire part vers -X dans le modèle : on le tourne vers la route.
			post.rotation.y = PI if side < 0.0 else 0.0
			item.add_child(post)
			_register(item, Vector2(0.25, 0.25), GameConfig.OBSTACLE_ZONE, "poteau")
			var light := OmniLight3D.new()
			light.light_color = Color(1.0, 0.62, 0.3)
			light.light_energy = 3.0
			light.omni_range = 11.0
			light.position = Vector3(-side * 1.6, LAMP_HEIGHT * 0.9, 0)
			item.add_child(light)
			_lamp_lights.append(light)
			# Ampoule visible au bout du bras.
			Fx.mesh(item, Fx.sphere(0.3, 10), Fx.mat(Color(1.0, 0.7, 0.35), 5.0), Vector3(-side * 1.6, LAMP_HEIGHT * 0.93, 0))
			# Flaque de lumière et reflet allongé sur la chaussée, sous l'ampoule (GFX-05).
			Fx.mesh(item, _pool(), _pool_material(), Vector3(-side * 1.6, 0.06, 1.0))
		else:
			item.position = Vector3(side * (ROAD_HALF + 3.2), GameConfig.GROUND_Y, z)
			var path: String = NATURE_DIR + PALMS.pick_random() + ".fbx"
			var palm := _place(path, PALM_HEIGHT / _box_of(path).size.y, "origine")
			palm.rotation.y = randf() * TAU
			item.add_child(palm)
			_register(item, Vector2(0.4, 0.4), GameConfig.OBSTACLE_ZONE, "palmier")
		lamp = not lamp
		z += 12.0


## Le quad d'une flaque de lumière (partagé) : 7 m en travers, 13 m le long de la route, posé à plat.
func _pool() -> QuadMesh:
	if _pool_mesh == null:
		_pool_mesh = QuadMesh.new()
		_pool_mesh.size = Vector2(7.0, 13.0)
		_pool_mesh.orientation = PlaneMesh.FACE_Y
	return _pool_mesh


func _pool_material() -> ShaderMaterial:
	if _pool_mat == null:
		_pool_mat = ShaderMaterial.new()
		_pool_mat.shader = load("res://shaders/street_pool.gdshader")
		_pool_mat.set_shader_parameter("quad_size", Vector2(7.0, 13.0))
		_pool_mat.set_shader_parameter("lamp_y", -1.0)
	return _pool_mat


func _road_markings() -> void:
	var paint := Fx.mat(Color(0.75, 0.75, 0.65), 0.4)
	var z := FAR_Z
	while z < NEAR_Z:
		var dash := Fx.mesh(_scrolling, Fx.box(Vector3(0.18, 0.02, 2.5)), paint, Vector3(0, GameConfig.GROUND_Y + 0.03, z))
		dash.position.z = z
		z += 7.0


## Des objets posés sur la chaussée et le trottoir : bennes, bancs, buissons. Ils défilent avec la ville,
## et la sorcière peut les heurter (ou sauter par-dessus). Hauteurs et tailles de la vraie vie.
## [modèle, hauteur voulue en mètres, x possibles, nom]
const PROPS := [
	["dumpster", 1.3, [-4.8, 4.8], "benne"],
	["bench", 0.55, [-4.8, 4.8], "banc"],
	["bush", 1.0, [0.0], "buisson"],
]

func _road_props() -> void:
	var z := FAR_Z + 10.0
	while z < NEAR_Z:
		var spec: Array = PROPS.pick_random()
		var path: String = CITY_DIR + String(spec[0]) + ".gltf"
		var box := _box_of(path)
		var scale: float = float(spec[1]) / box.size.y
		var prop := _place(path, scale, "centre")
		var x: float = (spec[2] as Array).pick_random()
		prop.position = Vector3(x, GameConfig.GROUND_Y, z)
		prop.rotation.y = 0.0 if x <= 0.0 else PI
		_scrolling.add_child(prop)
		_register(prop, Vector2(box.size.x * scale / 2.0, box.size.z * scale / 2.0), float(spec[1]), String(spec[3]))
		z += randf_range(18.0, 32.0)


## Voitures sur quatre voies : la moitié vient vers nous, l'autre s'éloigne. Chaque voie a sa vitesse,
## donc les voitures d'une même voie gardent leurs distances et ne se traversent pas.
func _build_cars() -> void:
	var span := NEAR_Z - FAR_Z
	for lane in LANES.size():
		var x: float = LANES[lane]
		var away := x > 0.0
		var speed: float = LANE_SPEEDS[lane]
		for k in CARS_PER_LANE:
			var path: String = CITY_DIR + CARS.pick_random() + ".gltf"
			var box := _box_of(path)
			var scale := CAR_HEIGHT / box.size.y
			var car := _place(path, scale, "centre")
			# Le devant de la voiture est à +Z dans le modèle : on la tourne dans le sens de la marche.
			car.rotation.y = PI if away else 0.0
			car.position = Vector3(x, GameConfig.GROUND_Y, FAR_Z + span * (k + randf_range(0.0, 0.6)) / CARS_PER_LANE)
			add_child(car)
			_cars.append(car)
			_car_speeds.append(-speed if away else speed)
			_register(car, Vector2(box.size.x * scale / 2.0, box.size.z * scale / 2.0), CAR_HEIGHT * 0.95, "voiture")
