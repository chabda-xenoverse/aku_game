class_name Boss
extends Enemy
## Un grand esprit spectral, un par ville (CONT-02) : il surgit du fond de l'avenue, flotte devant la sorcière,
## et attaque selon un algorithme propre à sa ville (voir game.gd : BOSS_CLASSES). Cette classe est celle de
## Cotonou, l'Esprit du Lac Nokoué, un squelette-mage ; les quatre autres (boss_porto_novo.gd, boss_parakou.gd,
## boss_ouidah.gd, boss_abomey.gd) en héritent et ne changent que le modèle (`_build`) et l'attaque (`_attack`).
## Modèles CC0 (voir assets/CREDITS.md).

const MODEL := "res://assets/models/characters/Skeleton_Mage.glb"

var kind_id := "cotonou"
var my_scale := 3.0
var display_name := "L'Esprit du Lac Nokoué"   ## Lu par hud_boss.gd (le nom sur la barre de vie).

var _elapsed := 0.0
var _fire_timer := 2.5
var _volley := 0
var _flash := 0.0
var _glow: Array[ShaderMaterial] = []   ## Matériaux du modèle, dont la lueur s'emballe quand il est touché
var _orbs: Node3D
var _ring: MeshInstance3D

# Esquive (CONT-04) : le boss peut s'écarter d'un sort en approche. Son « potentiel » (probabilité, réaction,
# cadence) augmente à chaque niveau, comme sa vie (voir setup()).
var dodge_chance := 0.0
var dodge_cooldown := 2.6
var _dodge_window := 0.3         ## Combien de temps à l'avance il « voit » un sort venir, en secondes.
var _dodge_cd := 1.0
var _dodge_timer := 0.0
var _dodge_target := Vector2.ZERO
var _dodge_offset := Vector2.ZERO

# Bouclier générique (CONT-04) : des passages d'invulnérabilité, de plus en plus fréquents et longs à chaque
# niveau. Les sous-classes avec leur propre bouclier (la garde d'Abomey) redéfinissent _has_own_shield().
var shield_cooldown := 7.0
var shield_duration := 0.8
var _shield_active := false
var _shield_timer := 4.0
var _shield_mesh: MeshInstance3D

# FUREUR (CONT-05) : lâchée à intervalles de vie réguliers, le nombre total double à chaque boss suivant.
var _fureur_count := 0
var _fureur_spawned := 0

# Phase 2 (CONT-05) : sous les deux tiers de sa vie, pour de bon (jamais de retour en phase 1) : ses cadences
# doublent (voir stat_mult()) et il tire en plus des missiles qui suivent la sorcière.
var phase2 := false
var _missile_timer := 0.0


## `kind` : une clé de GameConfig.BOSS_DATA (nom, vie, score, taille de base).
func setup(p_game, y: float, kind := "cotonou") -> void:
	game = p_game
	kind_id = kind
	add_to_group("enemies")
	_fureur_count = GameConfig.FUREUR_BASE_COUNT * int(pow(2, GameConfig.boss_ordinal(kind) - 1))
	var data: Dictionary = GameConfig.BOSS_DATA.get(kind, GameConfig.BOSS_DATA["cotonou"])
	var lvl: int = game.level_index
	# Difficulté croissante (CONT-03) : la vie double à chaque niveau (en plus du bonus lié à la puissance de la
	# sorcière, ajouté par game._spawn_wave après cet appel).
	health = int(ceil(float(data["health"]) * GameConfig.level_health_scale(lvl)))
	max_health = health
	score = int(data["score"])
	my_scale = float(data["scale"])
	display_name = str(data["name"])
	radius = 2.6 * my_scale
	color = Color(0.3, 0.85, 1.0)
	position = Vector3(0.0, y, game.spawn_z() - 30.0)
	scale = Vector3.ONE * my_scale
	# Le potentiel d'esquive et de bouclier grandit avec le niveau, comme la vie.
	dodge_chance = clampf(0.1 + 0.1 * lvl, 0.1, 0.7)
	dodge_cooldown = maxf(2.6 - 0.3 * lvl, 1.0)
	_dodge_window = clampf(0.25 + 0.07 * lvl, 0.25, 0.6)
	_dodge_cd = dodge_cooldown * 0.5
	shield_cooldown = maxf(7.0 - 0.6 * lvl, 2.5)
	shield_duration = clampf(0.8 + 0.15 * lvl, 0.8, 2.2)
	_shield_timer = shield_cooldown * 0.6
	_build()
	if not _has_own_shield():
		_shield_mesh = Fx.mesh(self, Fx.sphere(2.2, 20), Effects.shield_material(Color(0.6, 0.85, 1.0)), Vector3.ZERO)
		_shield_mesh.visible = false


func _build() -> void:
	var model := Models.load_scene(MODEL)
	model.scale = Vector3.ONE * 2.0
	_glow = Models.ghostify(model, Color(0.45, 0.7, 1.0), 0.22)
	Models.play(model, "Spellcasting", true, 0.8)
	var box := Models.bounds(model)
	model.position = -(box.position + box.size / 2.0) * model.scale
	add_child(model)

	var ring := TorusMesh.new()
	ring.inner_radius = 3.6
	ring.outer_radius = 3.85
	_ring = Fx.mesh(self, ring, Fx.mat(color, 3.0), Vector3.ZERO, Vector3(PI / 2.6, 0.0, 0.0))

	_orbs = Node3D.new()
	add_child(_orbs)
	var orb_mat := Fx.mat(Color(0.5, 1.0, 0.9), 4.0)
	for i in 8:
		var a := TAU * i / 8.0
		Fx.mesh(_orbs, Fx.sphere(0.35, 10), orb_mat, Vector3(cos(a), sin(a), 0.0) * 4.6)

	var light := OmniLight3D.new()
	light.light_color = Color(0.4, 0.7, 1.0)
	light.light_energy = 4.0
	light.omni_range = 16.0
	add_child(light)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	# En vue 2D l'écran est bien plus petit : le boss y est réduit à 30 % (son corps et sa zone de touche).
	var k := 0.3 if game.side_view else 1.0
	scale = Vector3.ONE * my_scale * k
	radius = 2.6 * my_scale * k
	var hover_z: float = game.boss_hover_z()
	_move(delta, hover_z)
	_update_dodge(delta)
	position.x += _dodge_offset.x
	position.y += _dodge_offset.y
	_update_shield(delta)
	if _orbs != null:
		_orbs.rotation.z += delta * 1.2
	if _ring != null:
		_ring.rotation.y += delta * 0.8

	_flash = maxf(_flash - delta * 5.0, 0.0)
	for m in _glow:
		m.set_shader_parameter("glow", 0.22 + _flash * 2.5)

	_update_fureur_drops()
	if not phase2 and health < max_health * GameConfig.PHASE2_HEALTH_RATIO:
		_enter_phase2()
	if phase2 and absf(position.z - hover_z) < 1.0:
		_missile_timer -= delta
		if _missile_timer <= 0.0:
			_missile_timer = GameConfig.PHASE2_MISSILE_INTERVAL
			game.enemy_missile(position, game.witch)

	_fire_timer -= delta * stat_mult()
	if _fire_timer <= 0.0 and absf(position.z - hover_z) < 1.0:
		_attack(health < max_health / 2)


## Lâche un bonus FUREUR à intervalles de vie réguliers (CONT-05) : réparti sur toute la vie du boss pour
## qu'il en tombe exactement `_fureur_count` au total, quel que soit le rythme des coups reçus.
func _update_fureur_drops() -> void:
	var target := _fureur_count - int(ceil(float(health) / float(max_health) * _fureur_count))
	while _fureur_spawned < target:
		_fureur_spawned += 1
		game.drop_bonus("fureur", position)


## Au-delà des deux tiers de sa vie perdue, il entre en phase 2 (CONT-05) : ses cadences doublent (voir
## stat_mult()) et il tire en plus des missiles qui suivent la sorcière.
func _enter_phase2() -> void:
	phase2 = true
	game.hud.toast("Il s'enrage !", Color(1.0, 0.2, 0.1))
	game.shake(0.3)


## ×2 une fois en phase 2 : multiplie la vitesse à laquelle les minuteurs d'attaque de chaque boss s'écoulent
## (voir boss.gd et les boss_*.gd qui ont leurs propres minuteurs).
func stat_mult() -> float:
	return GameConfig.PHASE2_STAT_MULT if phase2 else 1.0


## Esquive (CONT-04) : s'il repère un sort de la sorcière qui va le toucher dans moins de `_dodge_window`
## secondes, il tente de s'écarter (probabilité `dodge_chance`), puis revient doucement à sa place.
func _update_dodge(delta: float) -> void:
	_dodge_timer -= delta
	if _dodge_timer <= 0.0:
		_dodge_target = Vector2.ZERO
	_dodge_offset = _dodge_offset.move_toward(_dodge_target, GameConfig.BOSS_DODGE_SPEED * delta)
	_dodge_cd -= delta
	if _dodge_cd > 0.0 or dodge_chance <= 0.0:
		return
	if _incoming_shot_threat():
		_dodge_cd = dodge_cooldown
		if randf() < dodge_chance:
			var side := 1.0 if randf() < 0.5 else -1.0
			_dodge_target = Vector2(side, randf_range(-0.6, 0.6)) * GameConfig.BOSS_DODGE_DISTANCE
			_dodge_timer = GameConfig.BOSS_DODGE_TIME


## Un sort de la sorcière va-t-il passer près du boss dans moins de `_dodge_window` secondes ?
func _incoming_shot_threat() -> bool:
	for node in get_tree().get_nodes_in_group("player_shots"):
		var shot := node as Shot
		if shot.is_queued_for_deletion() or shot.velocity.z >= -0.01:
			continue
		var t := (position.z - shot.position.z) / shot.velocity.z
		if t < 0.0 or t > _dodge_window:
			continue
		var miss := (shot.position + shot.velocity * t - position).length()
		if miss < radius + shot.radius + 1.5:
			return true
	return false


## Bouclier générique (CONT-04) : des passages d'invulnérabilité périodiques, pendant `shield_duration` secondes
## toutes les `shield_cooldown` secondes. Rien ne se passe pour un boss qui a son propre bouclier (_has_own_shield).
func _update_shield(delta: float) -> void:
	if _has_own_shield():
		return
	_shield_timer -= delta
	if _shield_timer > 0.0:
		return
	if _shield_active:
		_shield_active = false
		_shield_mesh.visible = false
		_shield_timer = shield_cooldown
	elif absf(position.z - game.boss_hover_z()) < 1.0:
		_shield_active = true
		_shield_mesh.visible = true
		_shield_timer = shield_duration


## true pour un boss qui gère déjà sa propre invulnérabilité (la garde d'Abomey) : le bouclier générique
## ci-dessus ne s'applique pas à lui.
func _has_own_shield() -> bool:
	return false


## Le déplacement par défaut : il approche jusqu'à sa position de combat puis se balance devant la sorcière.
## Les sous-classes qui changent de position pendant le combat (une charge, par exemple) le redéfinissent.
func _move(delta: float, hover_z: float) -> void:
	position.z = move_toward(position.z, hover_z, GameConfig.BOSS_ENTER_SPEED * delta)
	position.x = 6.0 * sin(_elapsed * 0.45)
	position.y = (-0.2 + 0.9 * sin(_elapsed * 0.7)) if game.side_view else (2.5 + 3.0 * sin(_elapsed * 0.7))


## L'algorithme d'attaque de Cotonou : gerbes visées et couronnes de boules en alternance, qui s'accélèrent
## quand il est enragé (moins de la moitié de sa vie). Chaque sous-classe définit son propre algorithme.
func _attack(enraged: bool) -> void:
	_fire_timer = 0.8 if enraged else 1.3
	_volley += 1
	if _volley % 3 == 0:
		game.enemy_ring(position, 14 if enraged else 10)
	else:
		game.enemy_spread(position, 5 if enraged else 3, 0.12)


func _on_damaged() -> void:
	_flash = 1.0


## Invulnérable pendant un passage de bouclier générique (CONT-04).
func take_damage(amount: int) -> bool:
	if _shield_active:
		return false
	return super.take_damage(amount)
