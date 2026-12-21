extends Node3D
## Aku — la boucle de jeu : état de la partie, niveaux (vagues lues dans un JSON),
## collisions, santé et score. Même découpage que le R-Type :
## config.gd = GameConfig, patterns.gd = patterns, levels/*.json = niveaux,
## _check_collisions = CollisionSystem, Enemy.take_damage = HealthSystem.
## La caméra est derrière la sorcière ; les esprits arrivent du fond de l'avenue.

enum State { CONTROLS, SCREEN, TITLE, PLAYING, LEVEL_CLEAR, GAME_OVER, VICTORY, PAUSED }   # PAUSED est AJOUTÉ à la fin : les tests lisent les valeurs

var state := State.TITLE
var _choice := 0                ## Ligne choisie dans le menu en cours (commandes, puis taille de l'écran).
var _end_lock := 0.0            ## Juste après un Game Over ou une victoire, Entrée ne rejoue pas encore (elle sert aussi à tirer).
var score := 0
var lives := GameConfig.PLAYER_LIVES
var level_index := 0
var level_time := 0.0
var waves: Array = []
var next_wave := 0
var boss: Boss = null

var witch: Witch
var world: Node3D
var hud: Hud
var menu: Menu                  ## Les écrans de départ et de fin (commandes, taille de l'écran, titre, GAME OVER, VICTOIRE).
var post_fx: PostFx             ## Post-traitement plein écran (vignette, aberration, bords rouges…), sous le HUD.
var _camera: Camera3D
var _city: City
var _reticle: Node3D
var _shadow: GroundShadow       ## La tache d'ombre de la sorcière sur la route.
var speed_fx: SpeedFx           ## Traits de vitesse, flou radial et traînée du balai.
var _reticle_mat: StandardMaterial3D
var _charge_ring: MeshInstance3D
var _lock_enemy: Enemy = null   ## L'ennemi que les sorts toucheraient tout droit (le viseur passe au blanc chaud).
var _fov_extra := 0.0           ## Degrés de champ en plus (charge, vitesse, sort chargé) : voir _follow_camera.
var _fov_kick := 0.0
var _noise := FastNoiseLite.new()      ## La secousse de la caméra suit un bruit (et non plus des sinus périodiques).
var _push := Vector2.ZERO       ## Poussée de la caméra dans le sens du dernier coup reçu.
var _hit_end_ms := 0            ## Fin du hit-stop en cours (temps réel, ms).
var _slow_end_ms := 0           ## Fin du ralenti en cours.
var _stop_token := 0
var _clear_timer := 0.0
var _landings := 0              ## Nombre d'atterrissages (le conseil de saut ne s'affiche que les deux premières fois).
var _foot_k := 0.0              ## 0 en vol, 1 à pied : la caméra monte de 0,6 m et regarde 0,5 m plus bas (pieds visibles).
var _sweep_started := false     ## Le balayage de wax entre deux niveaux a-t-il commencé ?

# Statistiques de la partie (bilans de niveau et écrans de fin, MEN-04 et HUD-07).
var kills := 0                  ## Esprits vaincus depuis le début.
var level_kills := 0            ## … dans ce niveau.
var level_total := 0            ## Esprits apparus dans ce niveau.
var level_hits := 0             ## Vies perdues dans ce niveau.

# Pause et options (MEN-01, MEN-02b).
var _paused_from := State.PLAYING
var _pause_page := "main"       ## "main", "controls", "screen" ou "options".
var _pause_choice := 0
var _in_options := false        ## Les options ouvertes depuis l'écran titre (touche O), hors pause.
var _pause_input: PauseInput

# Vue : 3D (caméra derrière la sorcière) ou 2D (de côté, façon R-Type), touche P.
var side_view := false
var _trauma := 0.0                ## Secousse de la caméra (0 à 1) : les explosions et les coups la font trembler.
var _view_blend := 0.0          ## 0 = vue 3D, 1 = vue 2D, entre les deux pendant le changement.
var _cam_behind := Vector3(0, GameConfig.CAMERA_HEIGHT, GameConfig.CAMERA_Z)

# Mode test (ligne de commande), pour jouer tout seul et prendre une capture :
#   godot-4 --path . -- --screenshot=$HOME/capture.png --level=2 --time=38 --delay=6
var _autoplay := false
var _shot_path := ""
var _shot_delay := 6.0
var _start_level := 0
var _start_time := 0.0
var _start_side := false
var _start_power := 0
var _start_run := false
var _no_fire := false           ## Le pilote automatique ne tire pas (pour regarder les esprits).
var _drop_all := false          ## Chaque esprit vaincu lâche un bonus (pour tester).
var _cli_quality := -1          ## --quality=1|2|3 : force la qualité (mesures et captures).
var _auto_t := 0.0


func _ready() -> void:
	randomize()
	Engine.time_scale = 1.0         # un « rejouer » ne doit jamais hériter d'un ralenti
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.frequency = 1.0
	_noise.seed = randi()
	_read_cli()
	if _autoplay:
		Settings.use_defaults()     # les captures et mesures ne dépendent pas du fichier de réglages de la machine
	else:
		Settings.ensure_loaded()
	if _cli_quality > 0:
		Settings.quality = _cli_quality
	Engine.time_scale = Settings.speed_factor()
	ControlScheme.setup()

	_camera = Camera3D.new()
	_camera.fov = GameConfig.CAMERA_FOV
	_camera.far = 1500.0
	_camera.position = Vector3(0, GameConfig.CAMERA_HEIGHT, GameConfig.CAMERA_Z)
	add_child(_camera)
	_city = City.new()
	add_child(_city)

	world = Node3D.new()
	add_child(world)
	witch = Witch.new()
	witch.position = GameConfig.PLAYER_START
	witch.fired.connect(_on_witch_fired)
	witch.landed.connect(func():
		_landings += 1
		if _landings <= 2:       # le conseil de saut n'est montré qu'aux deux premiers atterrissages (SOR-07)
			hud.toast(ControlScheme.short_jump_hint(), Color(1.0, 0.8, 0.4)))
	witch.took_off.connect(func(): hud.toast("Envol !", Color(0.6, 0.85, 1.0)))
	witch.shield_started.connect(func():
		hud.toast("BOUCLIER !", Bonus.KINDS["bouclier"]["color"], "bouclier")
		Effects.shockwave(world, witch.position, Bonus.KINDS["bouclier"]["color"], 7.0)
		Sfx.play(world, "shield"))
	world.add_child(witch)
	_shadow = GroundShadow.new().setup(witch)
	world.add_child(_shadow)
	_reticle = _make_reticle()
	_reticle.visible = false
	world.add_child(_reticle)

	post_fx = PostFx.new()          # avant le HUD : couche 0, sous le HUD (1) et les menus (2)
	add_child(post_fx)
	speed_fx = SpeedFx.new().setup(witch, _camera, post_fx)
	add_child(speed_fx)
	hud = Hud.new()
	add_child(hud)
	menu = Menu.new()
	menu.process_mode = Node.PROCESS_MODE_ALWAYS      # le menu de pause reste animé et cliquable quand le jeu est en pause
	add_child(menu)
	menu.row_hovered.connect(_on_row_hovered)
	menu.row_clicked.connect(_on_row_clicked)
	menu.prompt_clicked.connect(_on_prompt_clicked)
	_pause_input = PauseInput.new().setup(self)
	add_child(_pause_input)
	_apply_quality_3d()
	hud.apply_scale()

	if _autoplay:   # le mode test ne passe pas par les menus du début
		ControlScheme.chosen = true
		ScreenMode.chosen = true
	if not ControlScheme.chosen:
		state = State.CONTROLS
		_show_controls_menu()
	elif not ScreenMode.chosen:
		state = State.SCREEN
		_show_screen_menu()
	else:
		_show_title()
	for kind in witch.power:
		witch.power[kind] = _start_power
	if _start_run:
		witch.start_running()
	if _start_side:
		_set_side_view(true, false)
		_view_blend = 1.0
	if _autoplay:
		_start_game()
		_take_screenshot()
	Warmup.run(self, hud)       # pré-chauffage des shaders sous un rideau noir (TEC-01) : rien sans fenêtre


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("toggle_view"):
		_set_side_view(not side_view)
	match state:
		State.CONTROLS, State.SCREEN:
			_update_menu()
		State.TITLE:
			if not _in_options:
				if Input.is_action_just_pressed("options"):
					_open_title_options()
				elif Input.is_action_just_pressed("start"):
					_start_game()
		State.GAME_OVER, State.VICTORY:
			_end_lock -= delta
			if _end_lock <= 0.0 and Input.is_action_just_pressed("start"):
				get_tree().reload_current_scene()
				return   # la scène est remplacée : on ne touche plus à la caméra ni au HUD
	_update_mouse_mode()
	if boss != null and not is_instance_valid(boss):
		boss = null
	_follow_camera(delta)
	_reticle.position = witch.muzzle() + Vector3(0, 0, -GameConfig.RETICLE_DISTANCE)
	_reticle.visible = witch.controls_enabled and not side_view
	_update_aim(delta)
	_update_threats()
	post_fx.set_low_life(lives == 1 and state == State.PLAYING)
	hud.update_stats(score, lives, witch.charge / GameConfig.CHARGE_TIME, boss)
	hud.set_bonuses(_bonus_text())
	hud.set_power(witch.power)
	hud.set_shield(witch.shield_charges, witch.shield, ControlScheme.shield_key())


func _physics_process(delta: float) -> void:
	if _autoplay:
		_autoplay_step(delta)
	match state:
		State.PLAYING:
			_run_level(delta)
			_assist_shots(delta)
			_check_collisions()
			_check_obstacles()
			_update_bonuses(delta)
		State.LEVEL_CLEAR:
			_check_collisions()
			_check_obstacles()
			_update_bonuses(delta)
			_clear_timer -= delta
			if _clear_timer <= GameConfig.SWEEP_TIME and not _sweep_started:
				_sweep_started = true
				hud.start_sweep(GameConfig.SWEEP_TIME)       # une bande de wax traverse l'écran vers le niveau suivant
			if _clear_timer <= 0.0:
				_load_level(level_index + 1)


# --- Caméra et viseur ----------------------------------------------------------

## Bascule entre la vue 3D (derrière la sorcière) et la vue 2D (de côté). Touche P.
func _set_side_view(on: bool, announce := true) -> void:
	side_view = on
	witch.side_view = on
	_city.set_side_view(on)
	Patterns.hover_z = GameConfig.SIDE_HOVER_Z if on else GameConfig.HOVER_Z
	if announce:
		hud.flash("Vue 2D" if on else "Vue 3D")


## Où apparaissent les esprits : tout au fond en 3D, juste hors écran en 2D.
func spawn_z() -> float:
	return GameConfig.SIDE_SPAWN_Z if side_view else GameConfig.SPAWN_Z


## Où le boss s'arrête pour combattre.
func boss_hover_z() -> float:
	return GameConfig.SIDE_BOSS_HOVER_Z if side_view else GameConfig.BOSS_HOVER_Z


## En vue 2D, la profondeur (x) n'existe plus à l'écran : on l'ignore pour les collisions et la visée.
func _flat(v: Vector3) -> Vector3:
	return Vector3(0.0, v.y, v.z) if side_view else v


## La caméra suit la sorcière à moitié en 3D ; en 2D elle regarde la scène de côté.
## Pendant le changement de vue, elle glisse de l'une à l'autre.
## Caméra dynamique (JEU-02) : le champ s'élargit quand le sort chargé est prêt, avec les niveaux de Vitesse et d'un coup
## quand un sort chargé part (retour exponentiel) ; elle reprend 12 % du roulis de la sorcière ; elle regarde un peu en avance
## dans le sens du déplacement. « Mouvements réduits » coupe tout ça.
func _follow_camera(delta: float) -> void:
	_view_blend = move_toward(_view_blend, 1.0 if side_view else 0.0, GameConfig.VIEW_BLEND_SPEED * delta)
	var k := smoothstep(0.0, 1.0, _view_blend)

	var p := witch.position
	var follow := GameConfig.CAMERA_FOLLOW
	var calm := Settings.reduce_motion
	# La caméra suit presque toute la hauteur de la sorcière : à pied, au ras du sol, elle reste dans le cadre.
	_foot_k = lerpf(_foot_k, 1.0 if witch.on_ground() else 0.0, 1.0 - exp(-6.0 * delta))
	var behind := Vector3(p.x * follow, p.y * 0.9 + GameConfig.CAMERA_HEIGHT + GameConfig.RUN_CAMERA_LIFT * _foot_k, GameConfig.CAMERA_Z)
	_cam_behind = _cam_behind.lerp(behind, 1.0 - exp(-6.0 * delta))
	var look_ahead := 0.0 if calm else witch.vel.x * GameConfig.CAMERA_LOOK_AHEAD
	var look_behind := Vector3(p.x * 0.35 + look_ahead, p.y * 0.6 + 1.5 - GameConfig.RUN_LOOK_DROP * _foot_k, -40.0)

	_fov_kick = maxf(_fov_kick - GameConfig.FOV_CHARGED_SHOT / 0.12 * delta, 0.0)
	var fov_goal := 0.0
	if not calm:
		fov_goal = GameConfig.FOV_CHARGE * clampf(witch.charge / GameConfig.CHARGE_TIME, 0.0, 1.0) \
				+ GameConfig.FOV_SPEED_PER_LEVEL * witch.power["vitesse"] + _fov_kick
	_fov_extra = lerpf(_fov_extra, fov_goal, 1.0 - exp(-GameConfig.FOV_RETURN * delta))

	_camera.position = _cam_behind.lerp(GameConfig.SIDE_CAMERA, k)
	_camera.fov = lerpf(GameConfig.CAMERA_FOV + _fov_extra, GameConfig.SIDE_FOV, k)
	_camera.look_at(look_behind.lerp(GameConfig.SIDE_LOOK, k), Vector3.UP)
	if not calm:
		_camera.rotation.z += witch.bank() * GameConfig.CAMERA_ROLL_FOLLOW * (1.0 - k)
	_apply_shake(delta)


## Fait trembler la caméra (0 à 1). Les secousses s'additionnent mais ne dépassent pas 1.
func shake(amount: float) -> void:
	_trauma = minf(_trauma + amount, 1.0)


## Pousse la caméra dans le sens d'un coup reçu (`dir` : direction du coup, en x et y).
func shake_push(dir: Vector2) -> void:
	_push = dir.normalized() * GameConfig.SHAKE_PUSH


## La secousse décroît vite ; son effet grandit avec le carré de la force (les petits chocs restent discrets).
## Elle suit un bruit simplex à 18 Hz (JEU-02 : trois sinus à fréquences fixes se voyaient périodiques) ; la force
## `_trauma` n'est jamais modifiée par les réglages, seulement l'effet : « Secousse » 0 % = aucun décalage.
func _apply_shake(delta: float) -> void:
	_trauma = maxf(_trauma - GameConfig.SHAKE_DECAY * delta, 0.0)
	_push = _push.lerp(Vector2.ZERO, 1.0 - exp(-10.0 * delta))
	var factor := Settings.shake_factor() * (0.3 if Settings.reduce_motion else 1.0)
	var s := _trauma * _trauma * factor
	var t := Time.get_ticks_msec() / 1000.0 * GameConfig.SHAKE_NOISE_FREQUENCY
	_camera.h_offset = _noise.get_noise_2d(t, 0.0) * GameConfig.SHAKE_OFFSET * s + _push.x * factor
	_camera.v_offset = _noise.get_noise_2d(t, 100.0) * GameConfig.SHAKE_OFFSET * s + _push.y * factor
	_camera.rotation.z += _noise.get_noise_2d(t, 200.0) * GameConfig.SHAKE_ROLL * s


## Le viseur : deux anneaux devant la sorcière, toujours visibles, et un troisième qui se resserre pendant la charge
## (JEU-03 d : l'orbe du coin est loin de l'œil). Le viseur passe au blanc chaud quand un ennemi est dans la ligne de tir.
func _make_reticle() -> Node3D:
	var r := Node3D.new()
	_reticle_mat = Fx.mat(Color(1.0, 0.7, 0.3, 0.8), 2.0, true)
	_reticle_mat.no_depth_test = true
	for size in [0.9, 0.5]:
		var ring := TorusMesh.new()
		ring.inner_radius = size
		ring.outer_radius = size + 0.08
		Fx.mesh(r, ring, _reticle_mat, Vector3.ZERO, Vector3(PI / 2.0, 0, 0))
	var charge_mat := Fx.mat(Color(1.0, 0.45, 0.95, 0.9), 2.5, true)
	charge_mat.no_depth_test = true
	var big := TorusMesh.new()
	big.inner_radius = 1.5
	big.outer_radius = 1.56
	_charge_ring = Fx.mesh(r, big, charge_mat, Vector3.ZERO, Vector3(PI / 2.0, 0, 0))
	_charge_ring.visible = false
	return r


## Le viseur réagit (JEU-03) : un ennemi dans la ligne de tir le passe au blanc chaud et un crochet l'entoure ; l'anneau de
## charge se resserre jusqu'à « prêt » ; un esprit à moins de 12 m fait apparaître un arc de danger.
func _update_aim(delta: float) -> void:
	var show := _reticle.visible
	var ratio := clampf(witch.charge / GameConfig.CHARGE_TIME, 0.0, 1.0)
	_charge_ring.visible = show and ratio > 0.05
	if _charge_ring.visible:
		var ready := ratio >= 0.999
		_charge_ring.scale = Vector3.ONE * (1.0 + (1.0 - ratio) * 1.2 + (0.06 * sin(Time.get_ticks_msec() * 0.03) if ready else 0.0))
	_lock_enemy = null
	var muzzle := witch.muzzle()
	var best_z := -INF
	var danger := 0.0
	if show:
		for node in get_tree().get_nodes_in_group("enemies"):
			var e := node as Enemy
			if e.is_queued_for_deletion():
				continue
			var d := _flat(e.position) - _flat(muzzle)
			if e.position.z < muzzle.z and absf(d.x) < e.radius + GameConfig.AIM_LOCK_MARGIN \
					and absf(d.y) < e.radius + GameConfig.AIM_LOCK_MARGIN and e.position.z > best_z:
				best_z = e.position.z
				_lock_enemy = e
			if not e is Boss:
				var near := _flat(e.position).distance_to(_flat(witch.position))
				if near < GameConfig.DANGER_RANGE:
					danger = maxf(danger, 1.0 - near / GameConfig.DANGER_RANGE)
	var locked := _lock_enemy != null
	_reticle_mat.albedo_color = Color(1.0, 0.97, 0.88, 0.95) if locked else Color(1.0, 0.7, 0.3, 0.8)
	_reticle_mat.emission = Color(1.0, 0.97, 0.88) if locked else Color(1.0, 0.7, 0.3)
	_reticle_mat.emission_energy_multiplier = 3.2 if locked else 2.0
	hud.update_aim(show, _reticle.position, locked, _lock_enemy.position if locked else Vector3.ZERO,
			_lock_enemy.radius if locked else 1.0, danger)


## Tirs ennemis qui touchent la sorcière dans moins de 0,8 s et esprits qui arrivent encore au fond (HUD-06).
func _update_threats() -> void:
	var shots: Array = []
	var arrivals: Array = []
	if state == State.PLAYING and not side_view:
		for node in get_tree().get_nodes_in_group("enemy_shots"):
			var shot := node as Shot
			if shot.is_queued_for_deletion() or shot.velocity.z <= 0.01:
				continue
			var t := (witch.position.z - shot.position.z) / shot.velocity.z      # le temps avant d'atteindre son plan
			if t < 0.0 or t > GameConfig.THREAT_TIME:
				continue
			var miss := _flat(shot.position + shot.velocity * t - witch.position).length()
			if miss <= shot.radius + witch.radius + 1.0:
				shots.append({"world": shot.position, "k": 1.0 - t / GameConfig.THREAT_TIME})
		shots.sort_custom(func(a, b): return float(a["k"]) > float(b["k"]))
		for node in get_tree().get_nodes_in_group("enemies"):
			var e := node as Enemy
			if e.position.z < GameConfig.FIRE_ZONE.x and not e.is_queued_for_deletion():
				arrivals.append({"world": e.position, "k": clampf((e.position.z - spawn_z()) / 35.0, 0.0, 1.0)})
	hud.update_threats(shots, arrivals)


## Visée assistée (option, JEU-03 c) : un sort de la sorcière se courbe jusqu'à 5° par seconde vers l'ennemi le plus proche
## de son tracé (à moins de 1,5 m, plus le rayon de l'ennemi). Désactivée par défaut : les collisions sont alors identiques.
func _assist_shots(delta: float) -> void:
	if not Settings.aim_assist:
		return
	var enemies := get_tree().get_nodes_in_group("enemies")
	if enemies.is_empty():
		return
	for node in get_tree().get_nodes_in_group("player_shots"):
		var shot := node as Shot
		if shot.is_queued_for_deletion() or shot.velocity.z >= -0.01:
			continue
		var dir := shot.velocity.normalized()
		var best_miss := INF
		var target := Vector3.ZERO
		for enemy_node in enemies:
			var e := enemy_node as Enemy
			if e.is_queued_for_deletion() or e.position.z >= shot.position.z:
				continue
			var along := (e.position.z - shot.position.z) / dir.z
			var miss := _flat(e.position - (shot.position + dir * along)).length()
			if miss < GameConfig.AIM_ASSIST_REACH + e.radius and miss < best_miss:
				best_miss = miss
				target = e.position
		if best_miss == INF:
			continue
		var want := _flat(target - shot.position).normalized()
		var angle := dir.angle_to(want)
		if angle < 0.0001:
			continue
		var axis := dir.cross(want).normalized()
		if axis.length() < 0.5:
			continue
		var turned := dir.rotated(axis, minf(angle, deg_to_rad(GameConfig.AIM_ASSIST_RATE) * delta))
		shot.velocity = turned * shot.velocity.length()
		shot.basis = Basis.looking_at(turned, Vector3.UP if absf(turned.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT)


# --- Écrans de départ : commandes, taille de l'écran, puis titre ----------------

func _show_controls_menu() -> void:
	hud.visible = false   # pendant les écrans du menu, le HUD de jeu (score, vies, jauges) est caché
	var names: Array = []
	var details: Array = []
	for i in ControlScheme.SCHEMES.size():
		names.append(ControlScheme.SCHEMES[i]["name"])
		details.append(ControlScheme.summary(i))
	menu.show_menu("AKU", "Choisis tes commandes\n(Haut / Bas pour choisir, Entrée pour valider)",
			names, _choice, details)


func _show_screen_menu() -> void:
	hud.visible = false
	var lines: Array = []
	for i in GameConfig.SCREEN_MODES.size():
		lines.append(ScreenMode.label(i))
	menu.show_menu("AKU", "Choisis la taille de l'écran\n(Haut / Bas pour choisir, Entrée pour valider)",
			lines, _choice)


## Haut / bas change de ligne, Entrée valide.
func _update_menu() -> void:
	var count := ControlScheme.SCHEMES.size() if state == State.CONTROLS else GameConfig.SCREEN_MODES.size()
	if Input.is_action_just_pressed("start"):
		_confirm_menu()
		return
	if Input.is_action_just_pressed("menu_up"):
		_choice = posmod(_choice - 1, count)
	elif Input.is_action_just_pressed("menu_down"):
		_choice = posmod(_choice + 1, count)
	else:
		return
	if state == State.CONTROLS:
		_show_controls_menu()
	else:
		_show_screen_menu()


func _confirm_menu() -> void:
	Sfx.play(world, "ui_click")
	if state == State.CONTROLS:
		ControlScheme.apply(_choice)
		ControlScheme.chosen = true
		_choice = 0
		if ScreenMode.chosen:
			state = State.TITLE
			_show_title()
		else:
			state = State.SCREEN
			_show_screen_menu()
	else:
		ScreenMode.apply(_choice)
		ScreenMode.chosen = true
		state = State.TITLE
		_show_title()


func _show_title() -> void:
	hud.visible = false
	menu.show_title("La sorcière de Cotonou, un conte de nuit", ControlScheme.title_help(), "Entrée pour commencer")


func _show_game_over(cause: String) -> void:
	hud.visible = false
	menu.show_game_over(cause, score, GameConfig.END_LOCK_TIME, _end_stats(false))


func _show_victory() -> void:
	hud.visible = false
	menu.show_victory(score, GameConfig.END_LOCK_TIME, _end_stats(true))


## Bilan des écrans de fin (MEN-04) : niveau atteint, esprits vaincus, meilleur score (gardé dans user://aku_best.cfg),
## record battu ou non, et à la victoire un rang de 1 à 3 chapeaux selon les vies qui restent.
func _end_stats(victory: bool) -> Dictionary:
	var record := Records.submit(score, not _autoplay) and score > 0
	var d := {"level": level_index + 1, "levels": GameConfig.LEVELS.size(), "kills": kills, "best": Records.best, "new_record": record}
	if victory:
		d["rank"] = clampi(lives, 1, 3)
	return d


## À la souris, le curseur reste dans la fenêtre pendant la partie (sinon un clic partirait ailleurs).
func _update_mouse_mode() -> void:
	var playing := state == State.PLAYING or state == State.LEVEL_CLEAR
	var wanted := Input.MOUSE_MODE_CONFINED if playing and ControlScheme.is_mouse() else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != wanted:
		Input.mouse_mode = wanted


# --- Pause et options (MEN-01, MEN-02b) -------------------------------------------------------
## Échap : en partie, la pause (jamais « quitter ») ; dans les menus de départ et de fin, quitter comme avant. La pause arrête
## l'arbre de scène (`get_tree().paused`) ; seuls le menu et `PauseInput` continuent de tourner. Perdre le focus de la
## fenêtre met aussi en pause (sauf en mode capture).

const PAUSE_ITEMS := ["Reprendre", "Commandes", "Taille de l'écran", "Options", "Quitter"]
## Les lignes de l'écran d'options : (réglage, libellé, valeurs possibles, noms affichés).
const OPTIONS := [
	{"id": "quality", "label": "Qualité", "values": [1, 2, 3], "names": ["Basse", "Normale", "Haute"]},
	{"id": "shake", "label": "Secousse de la caméra", "values": [0, 25, 50, 75, 100], "names": ["0 %", "25 %", "50 %", "75 %", "100 %"]},
	{"id": "reduce_flashes", "label": "Réduire les flashs", "values": [false, true], "names": ["Non", "Oui"]},
	{"id": "reduce_motion", "label": "Réduire les mouvements", "values": [false, true], "names": ["Non", "Oui"]},
	{"id": "hud_scale", "label": "Taille de l'interface", "values": [100, 125, 150], "names": ["100 %", "125 %", "150 %"]},
	{"id": "high_contrast", "label": "Contraste élevé", "values": [false, true], "names": ["Non", "Oui"]},
	{"id": "aim_assist", "label": "Visée assistée", "values": [false, true], "names": ["Non", "Oui"]},
	{"id": "game_speed", "label": "Vitesse du jeu", "values": [80, 90, 100], "names": ["80 %", "90 %", "100 %"]},
	{"id": "vibration", "label": "Vibration de la manette", "values": [true, false], "names": ["Oui", "Non"]},
	{"id": "sfx_volume", "label": "Effets sonores", "values": [0, 25, 50, 75, 100], "names": ["0 %", "25 %", "50 %", "75 %", "100 %"]},
]


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == State.PLAYING and not _autoplay:
		_pause()


## Échap (appelé par PauseInput, qui tourne même en pause).
func _on_escape() -> void:
	match state:
		State.PLAYING, State.LEVEL_CLEAR:
			_pause()
		State.PAUSED:
			if _pause_page == "main":
				_resume()
			else:
				_open_pause_page("main", {"controls": 1, "screen": 2, "options": 3}.get(_pause_page, 0))
		State.TITLE:
			if _in_options:
				_close_title_options()
			else:
				get_tree().quit()
		_:
			get_tree().quit()


func _pause() -> void:
	if state != State.PLAYING and state != State.LEVEL_CLEAR:
		return
	_paused_from = state
	state = State.PAUSED
	get_tree().paused = true
	_stop_token += 1                                 # un hit-stop ou un ralenti en cours est annulé
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.visible = false
	_open_pause_page("main", 0)


func _resume() -> void:
	if state != State.PAUSED:
		return
	get_tree().paused = false
	state = _paused_from
	menu.hide_message()
	hud.visible = true
	Engine.time_scale = _normal_time_scale()
	# La touche qui a validé « Reprendre » (Entrée sert aussi à tirer) ne doit pas lancer un sort.
	Input.action_release("shoot")
	Input.action_release("start")


## Ouvre l'écran des options depuis l'écran titre (touche O).
func _open_title_options() -> void:
	_in_options = true
	_open_pause_page("options", 0)


func _close_title_options() -> void:
	_in_options = false
	menu.hide_message()
	_show_title()


func _open_pause_page(page: String, choice: int) -> void:
	_pause_page = page
	_pause_choice = choice
	_show_pause_page()


func _pause_count() -> int:
	match _pause_page:
		"controls":
			return ControlScheme.SCHEMES.size()
		"screen":
			return GameConfig.SCREEN_MODES.size()
		"options":
			return OPTIONS.size() + 1
	return PAUSE_ITEMS.size()


func _show_pause_page() -> void:
	match _pause_page:
		"controls":
			var names: Array = []
			var details: Array = []
			for i in ControlScheme.SCHEMES.size():
				names.append(ControlScheme.SCHEMES[i]["name"])
				details.append(ControlScheme.summary(i))
			menu.show_menu("COMMANDES", "Choisis tes commandes\n(Haut / Bas pour choisir, Entrée pour valider, Échap pour revenir)", names, _pause_choice, details)
		"screen":
			var lines: Array = []
			for i in GameConfig.SCREEN_MODES.size():
				lines.append(ScreenMode.label(i))
			menu.show_menu("TAILLE DE L'ÉCRAN", "Choisis la taille de l'écran\n(Haut / Bas pour choisir, Entrée pour valider, Échap pour revenir)", lines, _pause_choice)
		"options":
			menu.show_menu("OPTIONS", "\n← / → : changer la valeur · Entrée : valeur suivante · Échap : retour", _option_lines(), _pause_choice, [], true)
		_:
			menu.show_menu("PAUSE", "Le jeu est en pause\n(Haut / Bas pour choisir, Entrée pour valider, Échap pour reprendre)", PAUSE_ITEMS, _pause_choice)


## Haut / bas / gauche / droite / Entrée dans la pause et dans les options du titre (appelé par PauseInput).
func _update_pause_input() -> void:
	if Input.is_action_just_pressed("start"):
		_pause_activate()
	elif Input.is_action_just_pressed("menu_up"):
		_pause_choice = posmod(_pause_choice - 1, _pause_count())
		_show_pause_page()
	elif Input.is_action_just_pressed("menu_down"):
		_pause_choice = posmod(_pause_choice + 1, _pause_count())
		_show_pause_page()
	elif Input.is_action_just_pressed("menu_left"):
		_pause_adjust(-1)
	elif Input.is_action_just_pressed("menu_right"):
		_pause_adjust(1)


func _pause_back() -> void:
	if _in_options:
		_close_title_options()
	else:
		_open_pause_page("main", {"controls": 1, "screen": 2, "options": 3}.get(_pause_page, 0))


func _pause_activate() -> void:
	Sfx.play(world, "ui_click")
	match _pause_page:
		"controls":
			ControlScheme.apply(_pause_choice)
			ControlScheme.chosen = true
			_pause_back()
		"screen":
			ScreenMode.apply(_pause_choice)
			ScreenMode.chosen = true
			_pause_back()
		"options":
			if _pause_choice >= OPTIONS.size():
				_pause_back()
			else:
				_pause_adjust(1)
		_:
			match _pause_choice:
				0:
					_resume()
				1:
					_open_pause_page("controls", ControlScheme.index)
				2:
					_open_pause_page("screen", 0)
				3:
					_open_pause_page("options", 0)
				_:
					get_tree().quit()


## La valeur actuelle d'un réglage de l'écran d'options.
func _option_value(id: String):
	match id:
		"quality":
			return Settings.quality
		"shake":
			return Settings.shake
		"reduce_flashes":
			return Settings.reduce_flashes
		"reduce_motion":
			return Settings.reduce_motion
		"hud_scale":
			return Settings.hud_scale
		"high_contrast":
			return Settings.high_contrast
		"aim_assist":
			return Settings.aim_assist
		"game_speed":
			return Settings.game_speed
		"vibration":
			return Settings.vibration
		"sfx_volume":
			return Settings.sfx_volume
	return null


func _option_set(id: String, value) -> void:
	match id:
		"quality":
			Settings.quality = int(value)
		"shake":
			Settings.shake = int(value)
		"reduce_flashes":
			Settings.reduce_flashes = bool(value)
		"reduce_motion":
			Settings.reduce_motion = bool(value)
		"hud_scale":
			Settings.hud_scale = int(value)
		"high_contrast":
			Settings.high_contrast = bool(value)
		"aim_assist":
			Settings.aim_assist = bool(value)
		"game_speed":
			Settings.game_speed = int(value)
		"vibration":
			Settings.vibration = bool(value)
		"sfx_volume":
			Settings.sfx_volume = int(value)


func _option_lines() -> Array:
	var lines: Array = []
	for o in OPTIONS:
		var index: int = (o["values"] as Array).find(_option_value(o["id"]))
		lines.append("%s : %s" % [o["label"], o["names"][maxi(index, 0)]])
	lines.append("Retour")
	return lines


## Change le réglage de la ligne choisie d'un cran (`direction` ±1) et l'applique tout de suite.
func _pause_adjust(direction: int) -> void:
	if _pause_page != "options" or _pause_choice >= OPTIONS.size():
		return
	var o: Dictionary = OPTIONS[_pause_choice]
	var values: Array = o["values"]
	var index := values.find(_option_value(o["id"]))
	_option_set(o["id"], values[posmod(index + direction, values.size())])
	_apply_settings()
	_show_pause_page()


## Applique les réglages qui touchent l'écran (qualité, taille de l'interface) et les garde sur le disque.
func _apply_settings() -> void:
	Settings.save()
	post_fx.apply_quality()
	_apply_quality_3d()
	hud.apply_scale()
	if state != State.PAUSED:
		Engine.time_scale = _normal_time_scale()


## Qualité haute : ombres de la lune sur les façades (coût mesuré par le rapport : -26 %) et anticrénelage 2×.
func _apply_quality_3d() -> void:
	var high := Settings.quality >= Settings.QUALITY_HIGH
	get_viewport().msaa_3d = Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED
	_city.set_shadows(high)


## La souris dans les menus (MEN-03) : survoler une ligne la choisit, cliquer la valide.
func _on_row_hovered(index: int) -> void:
	match state:
		State.CONTROLS, State.SCREEN:
			if index != _choice:
				_choice = index
				_show_controls_menu() if state == State.CONTROLS else _show_screen_menu()
		State.PAUSED, State.TITLE:
			if (state == State.PAUSED or _in_options) and index != _pause_choice:
				_pause_choice = index
				_show_pause_page()


func _on_row_clicked(index: int) -> void:
	match state:
		State.CONTROLS, State.SCREEN:
			_choice = index
			_confirm_menu()
		State.PAUSED, State.TITLE:
			if state == State.PAUSED or _in_options:
				_pause_choice = index
				_pause_activate()


## Un clic sur l'invite « Entrée pour commencer / rejouer ».
func _on_prompt_clicked() -> void:
	match state:
		State.TITLE:
			if not _in_options:
				_start_game()
		State.GAME_OVER, State.VICTORY:
			if _end_lock <= 0.0:
				get_tree().reload_current_scene()


# --- Hit-stop et ralenti (FX-03) -------------------------------------------------------

## L'échelle de temps « normale » : 1, ou la vitesse choisie dans les options (80 à 100 %).
func _normal_time_scale() -> float:
	return Settings.speed_factor()


## Arrêt sur image : le temps ralentit à 5 % pendant `duration` secondes RÉELLES (60 à 120 ms suffisent, plus donne une
## impression de lag). Jamais cumulatif (si un arrêt est en cours, on ne rajoute rien), jamais plus de 120 ms, jamais hors
## partie, coupé par « Mouvements réduits ». Le minuteur ignore l'échelle de temps ; l'échelle revient toujours à la normale.
func hitstop(duration: float) -> void:
	if not GameConfig.HITSTOP_ENABLED or Settings.reduce_motion:
		return
	if state != State.PLAYING and state != State.LEVEL_CLEAR:
		return
	var now := Time.get_ticks_msec()
	if now < _hit_end_ms or now < _slow_end_ms:
		return
	duration = minf(duration, GameConfig.HITSTOP_MAX)
	_hit_end_ms = now + int(duration * 1000.0)
	_stop_token += 1
	Engine.time_scale = GameConfig.HITSTOP_SCALE * _normal_time_scale()
	get_tree().create_timer(duration, true, false, true).timeout.connect(_end_time_effect.bind(_stop_token))


## Ralenti (la mort, le dernier coup du boss) : `scale` pendant `duration` secondes réelles, même sans partie en cours.
func slowmo(scale: float, duration: float) -> void:
	if not GameConfig.HITSTOP_ENABLED or Settings.reduce_motion:
		return
	_slow_end_ms = Time.get_ticks_msec() + int(duration * 1000.0)
	_stop_token += 1
	Engine.time_scale = scale * _normal_time_scale()
	get_tree().create_timer(duration, true, false, true).timeout.connect(_end_time_effect.bind(_stop_token))


func _end_time_effect(token: int) -> void:
	if token == _stop_token:
		Engine.time_scale = _normal_time_scale()


## Le jeu quitte (ou se recharge) : jamais de ralenti hérité.
func _exit_tree() -> void:
	Engine.time_scale = 1.0


# --- Niveaux (comme LevelSystem / LevelLoader) -------------------------------

func _start_game() -> void:
	Sfx.play(world, "ui_click")
	witch.controls_enabled = true
	menu.hide_message()
	hud.visible = true
	_load_level(_start_level)
	level_time = _start_time
	while next_wave < waves.size() and float(waves[next_wave]["time"]) < _start_time:
		next_wave += 1


func _load_level(index: int) -> void:
	level_index = index
	var file := FileAccess.open(GameConfig.LEVELS[index], FileAccess.READ)
	if file == null:
		push_error("Niveau introuvable : %s" % GameConfig.LEVELS[index])
		return
	var data: Dictionary = JSON.parse_string(file.get_as_text())
	waves = data.get("waves", [])
	waves.sort_custom(func(a, b): return float(a["time"]) < float(b["time"]))
	next_wave = 0
	level_time = 0.0
	level_kills = 0
	level_total = 0
	level_hits = 0
	state = State.PLAYING
	hud.flash(str(data.get("name", "Niveau %d" % (index + 1))))
	# Chaque niveau a sa ville (CONT-01) : le changement se fait caché, derrière le balayage de wax qui amène
	# ce niveau (ou au tout premier chargement, derrière le pré-chauffage).
	_city.set_theme(str(data.get("city", "cotonou")))


func _run_level(delta: float) -> void:
	level_time += delta
	while next_wave < waves.size() and level_time >= float(waves[next_wave]["time"]):
		_spawn_wave(waves[next_wave])
		next_wave += 1

	if next_wave >= waves.size() and get_tree().get_nodes_in_group("enemies").is_empty():
		if level_index + 1 < GameConfig.LEVELS.size():
			state = State.LEVEL_CLEAR
			_clear_timer = GameConfig.RECAP_TIME + GameConfig.SWEEP_TIME
			_sweep_started = false
			# Bilan (HUD-07) : esprits vaincus, vies perdues, et +1000 points si aucun coup n'a été reçu.
			var perfect := level_hits == 0
			if perfect:
				score += GameConfig.PERFECT_BONUS
			hud.show_recap({"kills": level_kills, "total": level_total, "hits": level_hits,
					"bonus": GameConfig.PERFECT_BONUS if perfect else 0, "level": level_index + 1}, GameConfig.RECAP_TIME)
		else:
			state = State.VICTORY
			_end_lock = GameConfig.END_LOCK_TIME
			witch.controls_enabled = false
			_show_victory()


## Le boss de chaque ville (CONT-02) : chacun hérite de Boss et ne change que son modèle et son algorithme
## d'attaque (voir boss.gd et boss_*.gd). La clé est celle de GameConfig.BOSS_DATA et du champ "boss" des vagues.
func _boss_class(kind: String) -> GDScript:
	match kind:
		"porto_novo":
			return BossPortoNovo
		"parakou":
			return BossParakou
		"ouidah":
			return BossOuidah
		"abomey":
			return BossAbomey
		_:
			return Boss


## Une vague : "column" = les esprits arrivent l'un derrière l'autre,
## "row" = côte à côte.
func _spawn_wave(wave: Dictionary) -> void:
	var kind := str(wave.get("type", "feu_follet"))
	var x := float(wave.get("x", 0.0))
	var z0 := spawn_z()
	var y := float(wave.get("y", 0.0))
	if kind == "boss":
		var boss_kind := str(wave.get("boss", "cotonou"))
		boss = _boss_class(boss_kind).new()
		boss.setup(self, y, boss_kind)
		# Plus la sorcière a de bonus, plus le boss est résistant : le combat reste un défi.
		boss.health = int(boss.health * (1.0 + GameConfig.BOSS_POWER_SCALE * witch.total_power()))
		boss.max_health = boss.health
		level_total += 1
		world.add_child(boss)
		hud.flash("Un grand esprit approche !")   # le nom du boss est déjà sur sa barre de vie
		return
	var pattern := str(wave.get("pattern", "linear"))
	var count := int(wave.get("count", 1))
	var row := str(wave.get("formation", "column")) == "row"
	level_total += count
	for i in count:
		var pos := Vector3(x, y, z0)
		if row:
			pos.x += (i - (count - 1) / 2.0) * GameConfig.ROW_SPACING
		else:
			pos.z -= i * GameConfig.WAVE_SPACING
		var spirit := Spirit.new()
		spirit.setup(kind, pattern, pos, self)
		world.add_child(spirit)


# --- Collisions et santé (comme CollisionSystem / HealthSystem) ---------------

func _check_collisions() -> void:
	var enemies := get_tree().get_nodes_in_group("enemies")
	_cancel_shots()

	for node in get_tree().get_nodes_in_group("player_shots"):
		var shot := node as Shot
		if shot.is_queued_for_deletion():
			continue
		for enemy_node in enemies:
			var enemy := enemy_node as Enemy
			var id := enemy.get_instance_id()
			if enemy.is_queued_for_deletion() or shot.hit.has(id):
				continue
			if _segment_hits(_flat(shot.previous), _flat(shot.position), _flat(enemy.position), shot.radius + enemy.radius):
				shot.hit[id] = true
				_spell_impact(shot, enemy)
				if enemy.take_damage(shot.damage):
					_kill_enemy(enemy)
				if not shot.piercing:
					shot.queue_free()
					break

	if witch.controls_enabled and witch.shield > 0.0:
		_absorb_shots()       # le bouclier arrête les boules : un anneau bleu à l'endroit du choc (FX-02)
	if not witch.is_hittable():
		return
	for enemy_node in enemies:
		var enemy := enemy_node as Enemy
		if enemy.is_queued_for_deletion():
			continue
		if _flat(witch.position).distance_to(_flat(enemy.position)) < witch.radius + enemy.radius:
			shake_push(Vector2(witch.position.x - enemy.position.x, witch.position.y - enemy.position.y))
			if not enemy is Boss:
				_kill_enemy(enemy)
			_hurt_player()
			return
	for node in get_tree().get_nodes_in_group("enemy_shots"):
		var shot := node as Shot
		if shot.is_queued_for_deletion():
			continue
		if _segment_hits(_flat(shot.previous), _flat(shot.position), _flat(witch.position), shot.radius + witch.radius):
			shake_push(Vector2(shot.velocity.x, shot.velocity.y))        # la caméra encaisse dans le sens du coup
			shot.queue_free()
			_hurt_player()
			return


## Un bouclier actif arrête les boules d'esprit qui l'atteignent (rayon de la bulle : 1,25 m).
func _absorb_shots() -> void:
	for node in get_tree().get_nodes_in_group("enemy_shots"):
		var shot := node as Shot
		if shot.is_queued_for_deletion():
			continue
		if _segment_hits(_flat(shot.previous), _flat(shot.position), _flat(witch.position), shot.radius + 1.25):
			Effects.shockwave(world, shot.position, Bonus.KINDS["bouclier"]["color"], 3.2)
			shot.queue_free()


## Obstacles du sol (voitures, bennes, bancs, buissons, poteaux, palmiers) : les heurter coûte une vie.
## Ils ne gênent que près du sol : en volant haut, ou en sautant, on passe par-dessus.
## En vue 2D la profondeur n'existe pas à l'écran, donc on ignore x comme pour les autres collisions.
func _check_obstacles() -> void:
	if _autoplay or not witch.is_hittable():
		return
	var feet := witch.feet_y() - GameConfig.GROUND_Y       # hauteur des pieds au-dessus du sol
	var body := GameConfig.PLAYER_BODY_RADIUS
	for c in _city.colliders_near(witch.position.z, body):
		if feet >= float(c["height"]):
			continue
		var node: Node3D = c["node"]
		var half: Vector2 = c["half"]
		var dx := 0.0 if side_view else absf(node.position.x - witch.position.x)
		if dx < half.x + body and absf(node.position.z - witch.position.z) < half.y + body:
			_hit_obstacle(str(c["kind"]))
			return


func _hit_obstacle(kind: String) -> void:
	_hurt_player("La circulation a eu raison de toi…" if kind == "voiture" else "Tu as foncé dans un obstacle…")
	witch.react_hit()
	if kind == "voiture":
		hud.toast("Renversée par une voiture !", Color(1.0, 0.4, 0.3))
	else:
		hud.toast("Aïe : %s !" % kind, Color(1.0, 0.6, 0.3))


## Quand un sort de la sorcière touche une boule d'esprit, les deux s'annulent.
## Un sort chargé détruit la boule mais continue sa route.
func _cancel_shots() -> void:
	var enemy_shots := get_tree().get_nodes_in_group("enemy_shots")
	for node in get_tree().get_nodes_in_group("player_shots"):
		var mine := node as Shot
		if mine.is_queued_for_deletion():
			continue
		for other_node in enemy_shots:
			var theirs := other_node as Shot
			if theirs.is_queued_for_deletion():
				continue
			# Les deux vont vite l'un vers l'autre : on teste le mouvement relatif pendant l'image.
			var before := _flat(mine.previous) - _flat(theirs.previous)
			var after := _flat(mine.position) - _flat(theirs.position)
			var reach := mine.radius + theirs.radius + GameConfig.SHOT_CANCEL_MARGIN
			if _segment_hits(before, after, Vector3.ZERO, reach):
				Effects.clash(world, theirs.position, Color(1.0, 0.6, 0.9))
				score += GameConfig.CLASH_SCORE
				hud.popup("+%d" % GameConfig.CLASH_SCORE, theirs.position, Color(1.0, 0.75, 0.95), 20)
				theirs.queue_free()
				if not mine.piercing:
					mine.queue_free()
					break


## Le segment [a, b] (trajet d'un projectile pendant une image) passe-t-il à moins de r du point c ?
func _segment_hits(a: Vector3, b: Vector3, c: Vector3, r: float) -> bool:
	var ab := b - a
	var len2 := ab.length_squared()
	var t := 0.0 if len2 == 0.0 else clampf((c - a).dot(ab) / len2, 0.0, 1.0)
	return (a + ab * t).distance_to(c) < r


func _kill_enemy(enemy: Enemy) -> void:
	score += enemy.score
	kills += 1
	level_kills += 1
	var was_boss := enemy == boss
	# Le score flotte à l'endroit du kill (HUD-03) : plus la valeur est haute, plus il est gros.
	hud.popup("+%d" % enemy.score, enemy.position, enemy.color.lightened(0.35), 22 if enemy.score <= 100 else (28 if enemy.score <= 300 else 36))
	if was_boss:
		boss = null
		Sfx.play(world, "boss_explosion")
		# Le dernier éclat du boss se joue au ralenti (FX-03).
		Effects.boss_death(world, enemy.position, enemy.color, shake, func(): slowmo(GameConfig.SLOWMO_DEATH_SCALE, GameConfig.SLOWMO_DEATH_TIME))
		for shot in get_tree().get_nodes_in_group("enemy_shots"):
			shot.queue_free()
	else:
		Effects.explosion(world, enemy.position, enemy.color, enemy.radius * 2.5)
		Sfx.play(world, "explosion", -2.0, randf_range(0.92, 1.08))
		shake(0.06 + enemy.radius * 0.07)
		if enemy.score >= 300:
			hitstop(GameConfig.HITSTOP_KILL)     # un esprit rouge (3 coups) : 50 ms d'arrêt
		if _drop_all or randf() < enemy.drop_chance:
			drop_bonus(Bonus.random_kind(), enemy.position)
	enemy.queue_free()


## Fait apparaître un bonus à `pos` (groupe "bonuses") : utilisé par les esprits vaincus (kind au hasard,
## voir Bonus.random_kind) et par un boss (FUREUR, kind fixe, voir boss.gd : CONT-05).
func drop_bonus(kind: String, pos: Vector3) -> void:
	var bonus := Bonus.new()
	bonus.setup(kind, pos)
	world.add_child(bonus)


## Un sort touche un esprit : éclat, étincelles renvoyées vers la caméra. Un sort chargé fait un gros impact.
func _spell_impact(shot: Shot, enemy: Enemy) -> void:
	var toward_shot := (shot.previous - enemy.position).normalized()
	var point := enemy.position + toward_shot * enemy.radius * 0.85
	var back := (shot.previous - shot.position).normalized()
	Effects.impact(world, point, shot.color, back if back != Vector3.ZERO else Vector3.BACK, shot.piercing)
	Sfx.play(world, "hit", -6.0, randf_range(0.9, 1.15))
	hud.hit_marker()                     # petite croix blanche sur le viseur (JEU-04)
	if shot.piercing:
		shake(0.1)
		hitstop(GameConfig.HITSTOP_CHARGED)


# --- Bonus ------------------------------------------------------------------------

## Ramasse un bonus quand la sorcière le touche. Il ne vient jamais vers elle : c'est à elle d'aller le chercher
## à sa position.
func _update_bonuses(_delta: float) -> void:
	if not witch.controls_enabled:
		return
	for node in get_tree().get_nodes_in_group("bonuses"):
		var bonus := node as Bonus
		if bonus.is_queued_for_deletion():
			continue
		if _flat(witch.position).distance_to(_flat(bonus.position)) < witch.radius + GameConfig.BONUS_PICKUP_RADIUS:
			_collect(bonus)


func _collect(bonus: Bonus) -> void:
	var info: Dictionary = Bonus.KINDS[bonus.kind]
	var text: String = info["label"]
	match bonus.kind:
		"vie":
			if lives < GameConfig.MAX_LIVES:
				lives += 1
				text = "+1 VIE"
			else:
				score += 500
				text = "VIE MAX  +500"
		"bouclier":
			if witch.apply_bonus("bouclier"):
				text = "BOUCLIER +%d  (%s pour l'activer)" % [witch.shield_charges, ControlScheme.shield_key()]
			else:
				score += 200
				text = "BOUCLIER MAX  +200"
		"fureur":
			witch.start_fureur(GameConfig.FUREUR_DURATION)
			text = "FUREUR ×%d  (%d s)" % [int(GameConfig.FUREUR_DAMAGE_MULT), int(GameConfig.FUREUR_DURATION)]
		_:
			if witch.apply_bonus(bonus.kind):
				text = "%s +%d" % [text, witch.power[bonus.kind]]
			else:
				score += 200
				text = "%s MAX  +200" % text
	Effects.pickup(world, bonus.position, info["color"])
	Sfx.play(world, "pickup")
	hud.popup(str(info["label"]), bonus.position, Color(info["color"]).lightened(0.3), 22, bonus.kind)
	hud.fly_bonus(bonus.kind, bonus.position, witch.power, info["color"])        # l'icône vole vers sa ligne du HUD (HUD-05)
	hud.toast(text, info["color"], bonus.kind)
	bonus.queue_free()


## Les bonus actifs, pour l'affichage sous les vies.
func _bonus_text() -> String:
	var parts: Array[String] = []
	for kind in witch.power:
		if witch.power[kind] > 0:
			parts.append("%s +%d" % [str(Bonus.KINDS[kind]["label"]).capitalize(), witch.power[kind]])
	if witch.shield > 0.0:
		parts.append("Bouclier %d s" % ceili(witch.shield))
	if witch.shield_charges > 0:
		parts.append("Bouclier prêt ×%d : %s" % [witch.shield_charges, ControlScheme.shield_key()])
	if witch.fureur_time > 0.0:
		parts.append("FUREUR ×%d  %d s" % [int(GameConfig.FUREUR_DAMAGE_MULT), ceili(witch.fureur_time)])
	return "   ".join(parts)


func _hurt_player(cause := "Les esprits ont eu raison de toi…") -> void:
	if _autoplay:
		return
	lives -= 1
	level_hits += 1
	witch.lose_power()
	Effects.explosion(world, witch.position, Color(1.0, 0.5, 0.2), 3.0)
	Sfx.play(world, "hurt")
	shake(0.55)
	post_fx.hurt()                                # bords rouges, aberration, éclair (FX-02)
	if Settings.vibration and not Input.get_connected_joypads().is_empty():
		Input.start_joy_vibration(Input.get_connected_joypads()[0], 0.4, 0.7, 0.25)
	if lives <= 0:
		state = State.GAME_OVER
		_end_lock = GameConfig.END_LOCK_TIME
		witch.die()                               # elle tourbillonne et tombe pendant 0,6 s, puis disparaît (SOR-06 f)
		post_fx.start_death()                     # l'image se grise derrière l'écran GAME OVER
		slowmo(GameConfig.SLOWMO_DEATH_SCALE, GameConfig.SLOWMO_DEATH_TIME)
		_show_game_over(cause)
	else:
		hitstop(GameConfig.HITSTOP_HURT)
		witch.hurt()
		if lives == 1:
			hud.toast("DERNIÈRE VIE !", UiStyle.DANGER)


# --- Tirs ---------------------------------------------------------------------

func _on_witch_fired(pos: Vector3, charged: bool) -> void:
	if charged:
		Effects.muzzle(world, pos, Color(1.0, 0.35, 0.9), true)
		Sfx.play(world, "shoot_charged")
		shake(0.22)
		_fov_kick = GameConfig.FOV_CHARGED_SHOT
		var big := Shot.make(pos, Vector3(0, 0, -GameConfig.CHARGED_SHOT_SPEED), Color(1.0, 0.35, 0.9),
				GameConfig.CHARGED_SHOT_RADIUS, "player_shots", "arcane")
		big.damage = int(round((GameConfig.CHARGED_SHOT_DAMAGE + 2 * witch.power["force"]) * witch.damage_multiplier()))
		big.piercing = true
		world.add_child(big)
		return

	# Le bonus Boules ajoute des boules de feu en éventail. On l'ouvre dans le sens visible :
	# à l'horizontale en vue 3D (derrière la sorcière), à la verticale en vue 2D (de côté).
	Effects.muzzle(world, pos, Color(1.0, 0.65, 0.25))
	Sfx.play(world, "shoot", -4.0, randf_range(0.9, 1.1))
	var count := witch.shot_count()
	var fan_axis := Vector3.RIGHT if side_view else Vector3.UP
	var lateral := Vector3.UP if side_view else Vector3.RIGHT
	for i in count:
		var k := i - (count - 1) / 2.0
		var dir := Vector3(0, 0, -1).rotated(fan_axis, k * GameConfig.SHOT_SPREAD_ANGLE)
		var shot := Shot.make(pos + lateral * k * GameConfig.SHOT_SPREAD_OFFSET, dir * GameConfig.SHOT_SPEED,
				Color(1.0, 0.7, 0.25), GameConfig.SHOT_RADIUS, "player_shots", "fire", absf(k) < 0.6)
		shot.damage = witch.damage()
		world.add_child(shot)


## Un esprit tire une boule vers la sorcière.
func enemy_fire(from: Vector3) -> void:
	if _can_fire(from):
		_enemy_shot(from, (_flat(witch.position) - _flat(from)).normalized())


## Un esprit tire seulement pendant la partie, et en vue 2D seulement une fois entré à l'écran.
func _can_fire(from: Vector3) -> bool:
	if state != State.PLAYING:
		return false
	return not (side_view and from.z < GameConfig.SIDE_VIEW_FAR_Z)


## Gerbe horizontale de n boules visées, écartées de `step` radians.
func enemy_spread(from: Vector3, n: int, step: float) -> void:
	if not _can_fire(from):
		return
	var aim := (_flat(witch.position) - _flat(from)).normalized()
	for i in n:
		var angle := (i - (n - 1) / 2.0) * step
		_enemy_shot(from, aim.rotated(Vector3.UP, angle))


## Couronne de n boules qui s'ouvre en arrivant vers la sorcière.
func enemy_ring(from: Vector3, n: int) -> void:
	if not _can_fire(from):
		return
	for i in n:
		var a := TAU * i / n
		_enemy_shot(from, (Vector3.BACK + Vector3(cos(a), sin(a), 0.0) * 0.2).normalized())


func _enemy_shot(from: Vector3, dir: Vector3) -> void:
	world.add_child(Shot.make(from, dir * GameConfig.ENEMY_SHOT_SPEED, Color(0.75, 0.35, 1.0),
			GameConfig.ENEMY_SHOT_RADIUS, "enemy_shots", "curse"))


## Un tir ennemi dans une direction précise, pas forcément visée (le faisceau tournant d'Ouidah).
func enemy_beam(from: Vector3, dir: Vector3) -> void:
	if _can_fire(from):
		_enemy_shot(from, dir.normalized())


## Un missile qui suit la sorcière (phase 2 des boss, CONT-05) : plus lent qu'une boule normale mais
## qui corrige sa trajectoire vers sa cible, donc il faut vraiment s'écarter plutôt que l'ignorer.
func enemy_missile(from: Vector3, target: Node3D) -> void:
	if not _can_fire(from):
		return
	var aim := (_flat(target.position) - _flat(from)).normalized()
	var missile := Shot.make(from, aim * GameConfig.MISSILE_SPEED, Color(1.0, 0.2, 0.1),
			GameConfig.MISSILE_RADIUS, "enemy_shots", "curse")
	missile.homing_target = target
	missile.homing_turn_rate = GameConfig.MISSILE_TURN_RATE
	world.add_child(missile)


## Un petit esprit convoqué par un boss (la garde d'Abomey). Compte dans le bilan du niveau comme les autres.
func spawn_minion(kind: String, pattern: String, pos: Vector3) -> Spirit:
	var spirit := Spirit.new()
	spirit.setup(kind, pattern, pos, self)
	level_total += 1
	world.add_child(spirit)
	return spirit


# --- Mode test ------------------------------------------------------------------

func _read_cli() -> void:
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg == "--autoplay":
			_autoplay = true
		elif arg.begins_with("--screenshot="):
			_shot_path = value
			_autoplay = true
		elif arg == "--no-fire":
			_no_fire = true
		elif arg == "--run":
			_start_run = true
		elif arg == "--drop-all":
			_drop_all = true
		elif arg.begins_with("--power="):
			_start_power = clampi(int(value), 0, GameConfig.MAX_POWER)
		elif arg.begins_with("--view="):
			_start_side = value == "2d"
		elif arg.begins_with("--level="):
			_start_level = clampi(int(value) - 1, 0, GameConfig.LEVELS.size() - 1)
		elif arg.begins_with("--time="):
			_start_time = float(value)
		elif arg.begins_with("--delay="):
			_shot_delay = float(value)
		elif arg.begins_with("--quality="):
			_cli_quality = clampi(int(value), Settings.QUALITY_LOW, Settings.QUALITY_HIGH)


func _autoplay_step(delta: float) -> void:
	_auto_t += delta
	if side_view:
		witch.position.z = -4.0 + sin(_auto_t * 0.6) * 5.0
	else:
		witch.position.x = sin(_auto_t * 0.6) * 5.0
	if not witch.on_ground():
		witch.position.y = 1.0 + sin(_auto_t * 0.9) * 3.0
	if int(_auto_t * 5.0) % 2 == 0 and not _no_fire:
		Input.action_press("shoot")
	else:
		Input.action_release("shoot")


func _take_screenshot() -> void:
	if _shot_path == "":
		return
	await get_tree().create_timer(_shot_delay).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shot_path)
	print("Capture enregistrée : ", _shot_path)
	get_tree().quit()
