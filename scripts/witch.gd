class_name Witch
extends Node3D
## La sorcière sur son balai, vue de dos : déplacement, sorts (appui court)
## et sort chargé (maintenir). Elle vole vers le fond de l'avenue (-Z).
## Si elle descend près du sol, elle atterrit et court à pied ; deux appuis rapides
## sur la flèche du haut la font décoller.

signal fired(pos: Vector3, charged: bool)
signal landed
signal took_off
signal shield_started

enum Mode { FLYING, LANDING, RUNNING, TAKING_OFF }

var mode := Mode.FLYING

var radius := GameConfig.PLAYER_RADIUS
var controls_enabled := false
var side_view := false      ## Vue 2D (touche P) : ←/→ la font avancer/reculer vers la droite/gauche de l'écran.
var invincible := 0.0
var charge := 0.0
## Niveaux des bonus cumulables (0 = aucun, jusqu'à GameConfig.MAX_POWER).
var power := {"force": 0, "boules": 0, "vitesse": 0, "cadence": 0}
var shield := 0.0           ## Secondes de bouclier restantes.
var shield_ready := false   ## Elle a ramassé un bouclier : elle l'active quand elle veut (touche E ou clic droit).

var _cooldown := 0.0
var _charging := false
var _time := 0.0
var _last_up_tap := -10.0  ## Moment du dernier appui sur la flèche du haut (double appui = décollage).
var _mouse_up := false     ## À la souris : le curseur est-il au-dessus d'elle ? (pour sauter et s'envoler)
var _up_since := 0.0       ## À la souris : depuis quand.
var _tilt: Node3D          ## Roulis et tangage quand elle se déplace.
var _body: Node3D          ## Le modèle en vol : elle assise sur son balai, avec son chat.
var _runner: Node3D        ## Le modèle debout, pour la course.
var _runner_model: Node3D  ## Le modèle animé de la sorcière à pied (pour changer d'animation).
var _jump_t := -1.0        ## Temps écoulé depuis le début du saut (négatif = elle ne saute pas).
var _hit_timer := 0.0      ## Temps restant de l'animation de choc.
var _anim := ""            ## Animation en cours à pied.
var _charge_orb: MeshInstance3D
var _charge_glow: MeshInstance3D
var _shield_mesh: MeshInstance3D

const ANIM_RUN := "HumanArmature|Female_Run"
const ANIM_JUMP := "HumanArmature|Female_Jump"
const ANIM_HIT := "HumanArmature|Female_Death"


func _ready() -> void:
	_tilt = Node3D.new()
	add_child(_tilt)
	_build_flying()
	_build_runner()

	# Halo magique : éclaire son dos, côté caméra.
	var aura := OmniLight3D.new()
	aura.light_color = Color(1.0, 0.6, 0.3)
	aura.light_energy = 1.6
	aura.omni_range = 5.0
	aura.position = Vector3(0, 1.0, 1.4)
	_tilt.add_child(aura)

	# Lumière de bord froide, devant elle et en haut : elle dessine les épaules et le chapeau par derrière (SOR-02).
	var rim := OmniLight3D.new()
	rim.light_color = Color(0.55, 0.65, 1.0)
	rim.light_energy = 2.0
	rim.omni_range = 5.0
	rim.position = Vector3(0.0, 1.5, -1.5)
	_tilt.add_child(rim)

	# Boule d'énergie qui grossit devant elle pendant la charge (son point d'attache change à pied).
	_charge_orb = Fx.mesh(_tilt, Effects.ball(), Effects.bolt_material(
			Color(1.0, 0.92, 1.0), Color(1.0, 0.3, 0.9), Color(0.4, 0.1, 0.8), 4.0, 0.0), Vector3(0, 0.2, -1.6))
	_charge_orb.visible = false
	_charge_glow = Effects.glow(_charge_orb, Vector3.ZERO, Color(1.0, 0.4, 0.95), 6.0, 2.2, 2.2, 0.5)

	# Bulle du bouclier.
	_shield_mesh = Fx.mesh(self, Fx.sphere(1.25, 24), Effects.shield_material(Color(0.45, 0.6, 1.0)),
			Vector3(0, 0.1, 0))
	_shield_mesh.visible = false


## En vol : assise sur son balai, avec son chat noir derrière elle. WitchLook fabrique tout, en mètres.
func _build_flying() -> void:
	_body = Node3D.new()
	_body.position.y = -0.45          # ses pieds pendent à 0,45 m sous son centre ; le balai passe juste en dessous de lui
	_tilt.add_child(_body)
	var rider := WitchLook.riding()
	_body.add_child(rider)

	# Étincelles qui tombent des brins du balai, et une lueur violette à l'avant.
	var sparks := GPUParticles3D.new()
	sparks.amount = 28
	sparks.lifetime = 0.55
	sparks.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0, 1)
	pm.spread = 22.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.8
	pm.gravity = Vector3(0, -2.0, 0)
	pm.scale_min = 0.4
	pm.scale_max = 0.9
	sparks.process_material = pm
	var spark_mesh := Fx.sphere(0.035, 6)
	spark_mesh.material = Fx.mat(Color(1.0, 0.75, 0.3), 3.5)
	sparks.draw_pass_1 = spark_mesh
	sparks.position = Vector3(0, WitchLook.SEAT, WitchLook.BROOM_Z + 1.5)
	rider.add_child(sparks)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.65, 0.4, 1.0)
	glow.light_energy = 1.4
	glow.omni_range = 3.5
	glow.position = Vector3(0, WitchLook.SEAT, WitchLook.BROOM_Z - 1.0)
	rider.add_child(glow)


## À pied : la même sorcière, debout, le balai en bandoulière dans le dos, avec l'animation de course.
func _build_runner() -> void:
	_runner = Node3D.new()
	_runner.position.y = -GameConfig.RUN_HEIGHT
	_runner.visible = false
	_tilt.add_child(_runner)
	var runner := WitchLook.running()
	_runner.add_child(runner)
	_runner_model = runner.get_meta("model")


func _physics_process(delta: float) -> void:
	_time += delta
	_tilt.position.y = 0.0 if on_ground() else sin(_time * 3.0) * 0.08
	_hit_timer = maxf(_hit_timer - delta, 0.0)
	_update_animation()

	if shield > 0.0:
		shield -= delta
		# Clignote pendant la dernière seconde et demie pour prévenir que ça s'arrête.
		_shield_mesh.visible = shield > 1.5 or int(shield * 10.0) % 2 == 0
		_shield_mesh.scale = Vector3.ONE * (1.0 + 0.04 * sin(_time * 8.0))
	else:
		_shield_mesh.visible = false

	if invincible > 0.0:
		invincible -= delta
		visible = int(invincible * 12.0) % 2 == 0
	elif controls_enabled:
		visible = true

	if not controls_enabled:
		return

	if Input.is_action_just_pressed("shield"):
		activate_shield()

	var dir := steer()
	var step := move_speed() * delta
	match mode:
		Mode.FLYING:
			position.y += dir.y * step
		Mode.LANDING:
			# Elle descend toute seule jusqu'au sol, puis se met à courir.
			position.y = move_toward(position.y, GameConfig.RUN_Y, GameConfig.LAND_SPEED * delta)
			if is_equal_approx(position.y, GameConfig.RUN_Y):
				_set_mode(Mode.RUNNING)
		Mode.RUNNING:
			step *= GameConfig.RUN_SPEED_FACTOR
			if _jump_t >= 0.0:
				_jump_t += delta
				if _jump_t >= GameConfig.JUMP_TIME:
					_jump_t = -1.0
			position.y = GameConfig.RUN_Y + jump_height()
			_ground_up(dir)
		Mode.TAKING_OFF:
			position.y = move_toward(position.y, GameConfig.TAKEOFF_Y, GameConfig.TAKEOFF_SPEED * delta)
			if is_equal_approx(position.y, GameConfig.TAKEOFF_Y):
				_set_mode(Mode.FLYING)

	if side_view:
		# Vue de côté : la droite de l'écran est le -Z du jeu ; on se recale sur x = 0.
		position.x = move_toward(position.x, 0.0, step * 1.5)
		position.z = clampf(position.z - dir.x * step, GameConfig.SIDE_Z_RANGE.x, GameConfig.SIDE_Z_RANGE.y)
	else:
		position.z = move_toward(position.z, 0.0, step * 1.5)
		position.x += dir.x * step
	position.x = clampf(position.x, GameConfig.PLAY_MIN.x, GameConfig.PLAY_MAX.x)
	if mode == Mode.FLYING:
		position.y = minf(position.y, GameConfig.PLAY_MAX.y)
		position.y = maxf(position.y, GameConfig.PLAY_MIN.y)
		# Assez près du sol : elle atterrit.
		if position.y <= GameConfig.LAND_TRIGGER_Y:
			_set_mode(Mode.LANDING)
	var k := 1.0 - exp(-8.0 * delta)
	var flying := not on_ground()
	var roll := 0.0 if side_view else -dir.x * (0.55 if flying else 0.2)
	_tilt.rotation.z = lerpf(_tilt.rotation.z, roll, k)                                  # roulis
	_tilt.rotation.x = lerpf(_tilt.rotation.x, dir.y * 0.25 if flying else 0.0, k)       # tangage

	_update_shooting(delta)


## La direction voulue, de -1 à 1 sur chaque axe (x : droite, y : haut). Clavier et manette, ou la souris :
## en mode souris la sorcière file vers le curseur (la manette reste prioritaire si on touche le stick).
func steer() -> Vector2:
	var pad := Input.get_vector("move_left", "move_right", "move_down", "move_up")
	if not ControlScheme.is_mouse() or pad.length() > 0.2:
		return pad
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.is_position_behind(global_position):
		return Vector2.ZERO
	var to_cursor := get_viewport().get_mouse_position() - camera.unproject_position(global_position)
	return mouse_steer(to_cursor, get_viewport().get_visible_rect().size.y)


## Du curseur à la direction : plus le curseur est loin de la sorcière, plus elle va vite (1 au maximum).
## `to_cursor` est en pixels, écran vers le bas ; le résultat a y vers le haut.
static func mouse_steer(to_cursor: Vector2, screen_height: float) -> Vector2:
	if to_cursor.length() < screen_height * GameConfig.MOUSE_DEADZONE:
		return Vector2.ZERO
	var v := (to_cursor / (screen_height * GameConfig.MOUSE_RAMP)).limit_length(1.0)
	return Vector2(v.x, -v.y)


## À pied, vers le haut. Clavier : un appui fait sauter, un second appui rapide la fait s'envoler sur son balai.
## Souris : le curseur passe au-dessus d'elle = un saut ; le garder en haut = elle s'envole.
func _ground_up(dir: Vector2) -> void:
	if ControlScheme.is_mouse():
		var up := dir.y > GameConfig.MOUSE_UP
		if up and not _mouse_up:
			start_jump()
			_up_since = _time
		elif up and _time - _up_since >= GameConfig.DOUBLE_TAP_TIME:
			_set_mode(Mode.TAKING_OFF)
		_mouse_up = up
	elif Input.is_action_just_pressed("move_up"):
		if _time - _last_up_tap <= GameConfig.DOUBLE_TAP_TIME:
			_set_mode(Mode.TAKING_OFF)
		else:
			start_jump()
		_last_up_tap = _time


## Active le bouclier ramassé. Rien ne se passe si elle n'en a pas, ou si un bouclier est déjà actif.
func activate_shield() -> bool:
	if not shield_ready or shield > 0.0:
		return false
	shield_ready = false
	shield = GameConfig.SHIELD_TIME
	shield_started.emit()
	return true


func _update_shooting(delta: float) -> void:
	_cooldown -= delta
	if Input.is_action_just_pressed("shoot"):
		_charging = true
		charge = 0.0
		if _cooldown <= 0.0:
			_cooldown = fire_cooldown()
			fired.emit(muzzle(), false)
	if _charging and Input.is_action_pressed("shoot"):
		charge = minf(charge + delta, GameConfig.CHARGE_TIME)
	if _charging and not Input.is_action_pressed("shoot"):
		if charge >= GameConfig.CHARGE_TIME:
			fired.emit(muzzle(), true)
		_charging = false
		charge = 0.0

	var ratio := charge / GameConfig.CHARGE_TIME
	_charge_orb.visible = ratio > 0.15
	_charge_orb.scale = Vector3.ONE * (0.3 + ratio) * 0.4 * (1.0 + 0.1 * sin(_time * 30.0) * ratio)


## Est-elle au sol (en train d'atterrir ou de courir) ?
func on_ground() -> bool:
	return mode == Mode.LANDING or mode == Mode.RUNNING


## Pose directement la sorcière en train de courir (mode test).
func start_running() -> void:
	position.y = GameConfig.RUN_Y
	_set_mode(Mode.RUNNING, false)


## Change d'état et montre le bon modèle : sur le balai en vol, debout au sol.
func _set_mode(new_mode: Mode, announce := true) -> void:
	var was_on_ground := on_ground()
	mode = new_mode
	var grounded := on_ground()
	_body.visible = not grounded
	_runner.visible = grounded
	# La boule de charge se tient au bout du balai en vol, dans la main à pied.
	_charge_orb.position = Vector3(0.0, 0.3, -0.9) if grounded else Vector3(0.0, 0.2, -1.6)
	_last_up_tap = -10.0
	_mouse_up = false
	_jump_t = -1.0
	_anim = ""
	if announce:
		if new_mode == Mode.RUNNING:
			landed.emit()
		elif new_mode == Mode.TAKING_OFF and was_on_ground:
			took_off.emit()


## Hauteur actuelle du saut au-dessus du sol (0 si elle ne saute pas). Trajectoire en parabole :
## elle monte de JUMP_HEIGHT en JUMP_TIME / 2 puis redescend.
func jump_height() -> float:
	if _jump_t < 0.0:
		return 0.0
	var gravity := 8.0 * GameConfig.JUMP_HEIGHT / (GameConfig.JUMP_TIME * GameConfig.JUMP_TIME)
	var launch := 4.0 * GameConfig.JUMP_HEIGHT / GameConfig.JUMP_TIME
	return maxf(launch * _jump_t - 0.5 * gravity * _jump_t * _jump_t, 0.0)


func is_jumping() -> bool:
	return _jump_t >= 0.0


## Elle saute, si elle court et qu'elle n'est pas déjà en l'air.
func start_jump() -> void:
	if mode == Mode.RUNNING and _jump_t < 0.0:
		_jump_t = 0.0


## Hauteur de ses pieds dans le monde : sert aux obstacles (on passe par-dessus si les pieds sont plus hauts).
func feet_y() -> float:
	if on_ground():
		return position.y - GameConfig.RUN_HEIGHT
	return position.y - 0.5


## Elle vient d'être percutée : animation de choc.
func react_hit() -> void:
	if on_ground():
		_hit_timer = 0.6


## Choisit l'animation à pied : course, saut en l'air, ou chute après un choc.
func _update_animation() -> void:
	if not on_ground() or _runner_model == null:
		return
	var wanted := ANIM_RUN
	if _hit_timer > 0.0:
		wanted = ANIM_HIT
	elif _jump_t >= 0.0:
		wanted = ANIM_JUMP
	if wanted != _anim:
		_anim = wanted
		match wanted:
			ANIM_HIT:
				Models.play(_runner_model, wanted, false, 2.0)
			ANIM_JUMP:
				Models.play(_runner_model, wanted, false, 1.04 / GameConfig.JUMP_TIME)   # l'animation dure 1,04 s : on la cale sur le saut
			_:
				Models.play(_runner_model, wanted, true, 1.0)


## Point de départ des sorts : le bout du balai en vol, la main à pied.
func muzzle() -> Vector3:
	if on_ground():
		return position + Vector3(0.0, 0.3, -0.9)
	return position + Vector3(0.0, _tilt.position.y, -1.6)


## Dégâts d'un sort : 1, plus 1 par niveau de Force.
func damage() -> int:
	return 1 + power["force"]


## Nombre de boules de feu par tir : 1, plus 1 par niveau de Boules.
func shot_count() -> int:
	return 1 + power["boules"]


func move_speed() -> float:
	return GameConfig.PLAYER_SPEED * (1.0 + GameConfig.SPEED_PER_LEVEL * power["vitesse"])


func fire_cooldown() -> float:
	return GameConfig.PLAYER_FIRE_COOLDOWN / (1.0 + GameConfig.CADENCE_PER_LEVEL * power["cadence"])


## Somme des niveaux de bonus : sert à durcir le boss quand la sorcière est très puissante.
func total_power() -> int:
	var total := 0
	for k in power:
		total += power[k]
	return total


## Applique un bonus cumulable, ou met un bouclier en réserve (un seul à la fois ; il s'active avec
## activate_shield). Renvoie false si le niveau est déjà au maximum, ou si elle a déjà un bouclier.
func apply_bonus(kind: String) -> bool:
	if kind == "bouclier":
		if shield_ready:
			return false
		shield_ready = true
		return true
	if not power.has(kind) or power[kind] >= GameConfig.MAX_POWER:
		return false
	power[kind] += 1
	return true


## La sorcière peut-elle être touchée maintenant ?
func is_hittable() -> bool:
	return controls_enabled and invincible <= 0.0 and shield <= 0.0


func hurt() -> void:
	invincible = GameConfig.PLAYER_INVINCIBLE_TIME
	_charging = false
	charge = 0.0
