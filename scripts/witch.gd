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
var shield_charges := 0    ## Boucliers en réserve, cumulables comme les autres bonus (jusqu'à GameConfig.MAX_POWER) :
                            ## elle les active un par un, quand elle veut (touche E ou clic droit).
var fureur_time := 0.0      ## Secondes restantes du buff FUREUR (×10 dégâts), ramassé sur un boss (CONT-05).

## Vitesse lissée (m/s, x : latéral, y : vertical), JEU-01 : elle accélère en ≈ 0,14 s et s'arrête en ≈ 0,11 s.
## Les autres éléments (roulis, caméra, lignes de vitesse) la lisent.
var vel := Vector2.ZERO

var _low_time := 0.0       ## Depuis quand elle est sous le seuil d'atterrissage (il faut LAND_DELAY pour atterrir).
var _jump_buffer := 0.0    ## Un appui sur « haut » pendant l'atterrissage est gardé un instant pour sauter dès qu'elle court.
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

# Animations d'action (lot 4 : SOR-03, SOR-04, SOR-06, SOR-07).
var _rider: Node3D         ## Le modèle assis (WitchLook.riding) et ses accessoires.
var _pose: WitchPose       ## Sa posture de vol (buste penché, mains sur le manche, jambes repliées).
var _hat: Node3D
var _scarf_mat: ShaderMaterial
var _cat: Node3D
var _roll := 0.0           ## Roulis à ressort (radians) : un petit dépassement, retombe en moins de 0,4 s.
var _roll_v := 0.0
var _recoil := 0.0         ## 1 juste après un tir, puis redescend en 0,08 s.
var _release := 0.0        ## 1 juste après un sort chargé : recul plus fort.
var _barrel_t := 0.0       ## Temps restant du tonneau après un choc en vol.
var _spread_t := 0.0       ## Temps restant des bras écartés à l'activation du bouclier.
var _death_t := -1.0       ## Temps restant de la chute en spirale (négatif : elle n'est pas morte).
var _squash_t := 0.0       ## Écrasement à l'atterrissage.
var _pop_t := 0.0          ## Apparition du modèle de vol au décollage.
var _punch_t := 0.0        ## Temps restant du geste de lancer à pied.
var _hat_v := 0.0
var _hat_roll := 0.0
var _charge_orb: MeshInstance3D
var _charge_glow: MeshInstance3D
var _shield_mesh: MeshInstance3D

const ANIM_RUN := "HumanArmature|Female_Run"
const ANIM_JUMP := "HumanArmature|Female_Jump"
const ANIM_HIT := "HumanArmature|Female_Death"
const ANIM_PUNCH := "HumanArmature|Female_Punch"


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
	_rider = rider
	_pose = rider.get_meta("pose") as WitchPose
	_hat = rider.get_meta("hat") as Node3D
	_scarf_mat = rider.get_meta("scarf_material") as ShaderMaterial
	_cat = rider.get_meta("cat") as Node3D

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
	fureur_time = maxf(fureur_time - delta, 0.0)
	_update_animation()
	_update_actions(delta)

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
	if _death_t >= 0.0:
		_update_death(delta)
		return

	if not controls_enabled:
		vel = Vector2.ZERO
		return

	if Input.is_action_just_pressed("shield"):
		activate_shield()
	_jump_buffer = maxf(_jump_buffer - delta, 0.0)
	if mode == Mode.LANDING and not ControlScheme.is_mouse() and Input.is_action_just_pressed("move_up"):
		_jump_buffer = GameConfig.JUMP_BUFFER_TIME

	var dir := steer()
	var speed := move_speed() * (GameConfig.RUN_SPEED_FACTOR if mode == Mode.RUNNING else 1.0)
	_update_velocity(dir, speed, delta)
	var step := speed * delta
	match mode:
		Mode.FLYING:
			position.y += vel.y * delta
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
		position.z = clampf(position.z - vel.x * delta, GameConfig.SIDE_Z_RANGE.x, GameConfig.SIDE_Z_RANGE.y)
	else:
		position.z = move_toward(position.z, 0.0, step * 1.5)
		position.x += vel.x * delta
	var clamped_x := clampf(position.x, GameConfig.PLAY_MIN.x, GameConfig.PLAY_MAX.x)
	if clamped_x != position.x and not side_view:
		vel.x = 0.0                      # contre le bord de la zone de vol : plus de vitesse accumulée
	position.x = clamped_x
	if mode == Mode.FLYING:
		position.y = minf(position.y, GameConfig.PLAY_MAX.y)
		position.y = maxf(position.y, GameConfig.PLAY_MIN.y)
		# Assez près du sol, assez longtemps : elle atterrit. Le délai évite d'atterrir par accident en frôlant le seuil
		# (la zone de vol descend jusqu'à -4 m, le seuil est à -3,3 m) ; l'ombre au sol clignote avant (landing_warning).
		if position.y <= GameConfig.LAND_TRIGGER_Y:
			_low_time += delta
			if _low_time >= GameConfig.LAND_DELAY:
				_set_mode(Mode.LANDING)
		else:
			_low_time = 0.0
	_update_banking(dir, delta)

	_update_shooting(delta)


## Rapproche la vitesse lissée de la vitesse voulue : on accélère à ACCEL, on freine (ou on fait demi-tour) à DECEL.
func _update_velocity(dir: Vector2, speed: float, delta: float) -> void:
	var target := Vector2(dir.x * speed, dir.y * speed if mode == Mode.FLYING else 0.0)
	for axis in 2:
		var t: float = target[axis]
		var v: float = vel[axis]
		var braking := t == 0.0 or absf(t) < absf(v) or (v != 0.0 and signf(t) != signf(v))
		vel[axis] = move_toward(v, t, (GameConfig.DECEL if braking else GameConfig.ACCEL) * delta)


## Part de sa vitesse maximale en travers, de -1 à 1 : la caméra, les traits de vitesse et le roulis la lisent.
func lateral_ratio() -> float:
	return clampf(vel.x / maxf(move_speed(), 0.001), -1.0, 1.0)


## Son roulis actuel (radians) : la caméra en reprend une petite part (sans le tonneau d'un choc).
func bank() -> float:
	return _roll


## Roulis à ressort, lacet et tangage (SOR-03) : le roulis vise `-vitesse latérale × 0,55` avec un ressort un peu sous-amorti (petit
## dépassement), le lacet suit la vitesse, le tangage suit la montée ; le tonneau d'un choc s'ajoute au roulis. `_tilt` garde son nom.
func _update_banking(dir: Vector2, delta: float) -> void:
	var k := 1.0 - exp(-8.0 * delta)
	var flying := not on_ground()
	var target := 0.0 if side_view else -lateral_ratio() * (0.55 if flying else 0.2)
	_roll_v += (target - _roll) * 90.0 * delta
	_roll_v *= exp(-12.0 * delta)
	_roll += _roll_v * delta
	var barrel := 0.0
	if _barrel_t > 0.0:
		_barrel_t = maxf(_barrel_t - delta, 0.0)
		barrel = TAU * (1.0 - _barrel_t / 0.45)
	_tilt.rotation.z = _roll + barrel                                                         # roulis
	_tilt.rotation.y = 0.0 if side_view else lerpf(_tilt.rotation.y, -0.18 * lateral_ratio(), k)    # lacet
	_tilt.rotation.x = lerpf(_tilt.rotation.x, dir.y * 0.25 if flying else 0.0, k)            # tangage


## Les gestes : recul, charge, bouclier, chapeau et foulard qui réagissent, chat, écrasement et apparition (SOR-04, 05, 06, 07).
func _update_actions(delta: float) -> void:
	_recoil = maxf(_recoil - delta / 0.08, 0.0)
	_release = maxf(_release - delta / 0.14, 0.0)
	_spread_t = maxf(_spread_t - delta, 0.0)
	_punch_t = maxf(_punch_t - delta, 0.0)
	var calm := Settings.reduce_motion
	var ratio := clampf(charge / GameConfig.CHARGE_TIME, 0.0, 1.0)
	if _pose != null:
		_pose.lean = lerpf(-0.38, -0.52, ratio)                    # le buste se penche encore plus pendant la charge
		_pose.hand_back = 0.0 if calm else 0.05 * _recoil + 0.16 * _release
		_pose.side_lean = _roll * 0.3                              # contrepoids : le buste se penche à l'opposé du roulis (autour de -Z, le signe est inversé)
		_pose.spread = clampf(_spread_t / 0.25, 0.0, 1.0)
		_pose.head_up = 0.0
	if not calm:
		_tilt.position.z = 0.05 * _recoil + 0.16 * _release       # le balai recule d'un coup à chaque tir
		_tilt.rotation.x += 0.04 * _recoil
	else:
		_tilt.position.z = 0.0
	# Chapeau : un ressort qui se penche à l'opposé du déplacement, la pointe en retard, un sursaut à chaque tir.
	if _hat != null:
		var want := -0.35 * lateral_ratio() - 0.12 * ratio
		_hat_v += (want - _hat_roll) * 120.0 * delta
		_hat_v *= exp(-9.0 * delta)
		_hat_roll += _hat_v * delta
		_hat.rotation.z = _hat_roll
		_hat.rotation.x = deg_to_rad(-8.0) - 0.12 * _recoil
		var tip := _hat.get_meta("tip") as Node3D
		tip.rotation.z = lerpf(tip.rotation.z, -0.7 * lateral_ratio() + 0.3 * ratio, 1.0 - exp(-7.0 * delta))
	# Foulard : son bout reste en arrière quand elle accélère.
	if _scarf_mat != null:
		var lag := Vector2(-vel.x, vel.y) * 0.012 if not calm else Vector2.ZERO
		_scarf_mat.set_shader_parameter("lag", lag)
		_scarf_mat.set_shader_parameter("wave", 0.12 + 0.1 * ratio)
	# Chat : il se baisse au tir, fait le dos rond au choc.
	if _cat != null:
		var squat := 0.9 + 0.1 * (1.0 - _recoil)
		var arch := 1.1 if _barrel_t > 0.0 else 1.0
		_cat.scale = Vector3(0.9 * arch, 0.9 * squat, 0.9)
	# À pied : écrasement à l'atterrissage ; en vol : le modèle apparaît en grandissant au décollage.
	if _squash_t > 0.0:
		_squash_t = maxf(_squash_t - delta, 0.0)
		_runner.scale = Vector3(1.0 + 0.08 * _squash_t / 0.15, 1.0 - 0.15 * _squash_t / 0.15, 1.0 + 0.08 * _squash_t / 0.15)
	elif _runner.scale != Vector3.ONE:
		_runner.scale = Vector3.ONE
	if _pop_t > 0.0:
		_pop_t = maxf(_pop_t - delta, 0.0)
		_body.scale = Vector3.ONE * lerpf(1.0, 0.6, _pop_t / 0.15)
	elif _body.scale != Vector3.ONE:
		_body.scale = Vector3.ONE


## La mort (SOR-06 f) : elle tourbillonne et tombe pendant 0,6 s avant de disparaître. L'état de la partie et l'écran GAME OVER
## ne l'attendent pas (le jeu passe en GAME_OVER tout de suite) : l'animation se joue derrière le fondu du menu.
func die() -> void:
	if _death_t >= 0.0:
		return
	_death_t = 0.6
	controls_enabled = false
	_charging = false
	charge = 0.0
	visible = true
	_charge_orb.visible = false
	_shield_mesh.visible = false


func _update_death(delta: float) -> void:
	_death_t -= delta
	var k := 1.0 - clampf(_death_t / 0.6, 0.0, 1.0)
	visible = true
	_tilt.rotation.z += 13.0 * delta
	_tilt.position.y = -2.5 * k * k
	scale = Vector3.ONE * (1.0 - 0.6 * k)
	if _death_t <= 0.0:
		_death_t = -1.0
		visible = false
		scale = Vector3.ONE
		_tilt.position.y = 0.0


## Est-elle en train de mourir (l'animation de chute) ?
func is_dying() -> bool:
	return _death_t >= 0.0


## Elle approche du sol en vol : l'ombre clignote pour prévenir qu'elle va atterrir.
func landing_warning() -> bool:
	return mode == Mode.FLYING and position.y < GameConfig.LAND_TRIGGER_Y + GameConfig.LAND_WARNING_MARGIN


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


## Active un bouclier de la réserve. Rien ne se passe si elle n'en a pas, ou si un bouclier est déjà actif.
func activate_shield() -> bool:
	if shield_charges <= 0 or shield > 0.0:
		return false
	shield_charges -= 1
	shield = GameConfig.SHIELD_TIME
	_spread_t = 0.25                         # les bras s'écartent à l'activation (SOR-06 d)
	shield_started.emit()
	return true


func _update_shooting(delta: float) -> void:
	_cooldown -= delta
	if Input.is_action_just_pressed("shoot"):
		_charging = true
		charge = 0.0
		if _cooldown <= 0.0:
			_cooldown = fire_cooldown()
			_recoil = 1.0                       # recul du balai (SOR-06 a)
			if on_ground():
				_punch_t = 0.25                 # geste de lancer à pied (SOR-07)
			fired.emit(muzzle(), false)
	if _charging and Input.is_action_pressed("shoot"):
		charge = minf(charge + delta, GameConfig.CHARGE_TIME)
	if _charging and not Input.is_action_pressed("shoot"):
		if charge >= GameConfig.CHARGE_TIME:
			_release = 1.0                      # recul fort du sort chargé (SOR-06 b)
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
	_low_time = 0.0
	if new_mode != Mode.FLYING:
		vel.y = 0.0
	if new_mode == Mode.RUNNING and _jump_buffer > 0.0:
		_jump_buffer = 0.0
		start_jump()       # l'appui juste avant de toucher le sol : le saut part dès qu'elle court
	if new_mode == Mode.TAKING_OFF and was_on_ground:
		_pop_t = 0.15                              # le modèle de vol apparaît en grandissant au lieu d'un échange sec (SOR-07)
	if announce:
		if new_mode == Mode.RUNNING:
			_squash_t = 0.15                       # écrasement et poussière à l'atterrissage (SOR-07)
			if get_parent() != null:
				Effects.dust(get_parent(), Vector3(position.x, GameConfig.GROUND_Y + 0.1, position.z))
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
	elif _punch_t > 0.0:
		wanted = ANIM_PUNCH
	if wanted != _anim:
		_anim = wanted
		match wanted:
			ANIM_HIT:
				Models.play(_runner_model, wanted, false, 2.0)
			ANIM_JUMP:
				Models.play(_runner_model, wanted, false, 1.04 / GameConfig.JUMP_TIME)   # l'animation dure 1,04 s : on la cale sur le saut
			ANIM_PUNCH:
				Models.play(_runner_model, wanted, false, 2.0)                           # le geste de lancer, deux fois plus vite
			_:
				Models.play(_runner_model, wanted, true, 1.0)


## Le bout des brins du balai, dans le monde (la traînée en part). En vol seulement : à pied, c'est son dos.
func broom_tail() -> Vector3:
	return _tilt.global_transform * Vector3(0.0, -0.45 + WitchLook.SEAT, WitchLook.BROOM_Z + 1.4)


## Point de départ des sorts : le bout du balai en vol, la main à pied.
func muzzle() -> Vector3:
	if on_ground():
		return position + Vector3(0.0, 0.3, -0.9)
	return position + Vector3(0.0, _tilt.position.y, -1.6)


## Dégâts d'un sort : 1, plus 1 par niveau de Force, multiplié par ×10 pendant le buff FUREUR (CONT-05).
func damage() -> int:
	return int(round((1 + power["force"]) * damage_multiplier()))


## Lance (ou relance à plein) le buff FUREUR : les dégâts des sorts sont multipliés pendant `duration` secondes.
func start_fureur(duration: float) -> void:
	fureur_time = duration


## ×10 pendant le buff FUREUR, ×1 sinon.
func damage_multiplier() -> float:
	return GameConfig.FUREUR_DAMAGE_MULT if fureur_time > 0.0 else 1.0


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


## Applique un bonus cumulable (force, boules, vitesse, cadence, ou un bouclier de plus en réserve ;
## activate_shield en consomme un). Renvoie false si le niveau (ou la réserve) est déjà au maximum.
func apply_bonus(kind: String) -> bool:
	if kind == "bouclier":
		if shield_charges >= GameConfig.MAX_POWER:
			return false
		shield_charges += 1
		return true
	if not power.has(kind) or power[kind] >= GameConfig.MAX_POWER:
		return false
	power[kind] += 1
	return true


## Un coup reçu fait aussi perdre 1 niveau à chaque bonus cumulable encore actif : se faire toucher coûte
## un peu de puissance, pas seulement une vie.
func lose_power() -> void:
	for kind in power:
		if power[kind] > 0:
			power[kind] -= 1


## La sorcière peut-elle être touchée maintenant ?
func is_hittable() -> bool:
	return controls_enabled and invincible <= 0.0 and shield <= 0.0


func hurt() -> void:
	if not on_ground():
		_barrel_t = 0.45                    # un tonneau complet en vol (SOR-06 c)
		if get_parent() != null:
			Effects.sparks(get_parent(), position, Color(1.0, 0.25, 0.15), 14, Vector3.UP, 120.0, 3.0, 8.0, 0.5, 0.14)
	invincible = GameConfig.PLAYER_INVINCIBLE_TIME
	_charging = false
	charge = 0.0
