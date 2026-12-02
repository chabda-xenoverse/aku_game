class_name Warmup
extends Node
## Pré-chauffage (TEC-01) : fait dessiner une fois, sous un rideau noir, tout ce que le jeu montrera plus tard.
##
## Pourquoi : le rendu Compatibility (OpenGL) n'a ni ubershader ni précompilation des pipelines : chaque shader,
## chaque matériau et chaque particule est compilé la PREMIÈRE fois qu'on le dessine, ce qui gèle le jeu 40 à 500 ms
## (mesuré : 133 ms au démarrage, 48 ms au premier esprit, 115 ms à la première explosion, ≈ 500 ms dans la prévisualisation).
## La documentation de Godot (« Reducing stutter from shader (pipeline) compilations ») recommande de les afficher
## une fois à l'avance : c'est ce que fait cette classe, pendant les premières images, sous un rideau noir.
##
## Ce qui est montré : tous les effets (petits et grands), les trois allures de sort, les deux esprits, le boss, chaque bonus,
## la bulle du bouclier et les éléments du HUD (messages, titre, barre du boss, bonus, orbe, bouclier).
## Rien n'est fait sans fenêtre (`--headless`, tests) ni lors d'un rechargement de la scène (« rejouer ») : les
## shaders sont déjà compilés. Les objets de pré-chauffage ne sont dans aucun groupe du jeu (pas d'ennemi fantôme).

const FRAMES := 5                ## Images pendant lesquelles tout est dessiné avant de retirer le rideau.

static var done := false         ## Le pré-chauffage a déjà eu lieu dans ce processus (un « rejouer » ne le refait pas).

var _game: Node3D
var _hud: Hud
var _stuff: Node3D
var _cover: CanvasLayer
var _frames := 0
var _fake_boss: Enemy


## Lance le pré-chauffage (sans effet sans fenêtre, ou s'il a déjà eu lieu). Renvoie le nœud créé, ou null.
static func run(game: Node3D, hud: Hud) -> Warmup:
	if done or DisplayServer.get_name() == "headless":
		return null
	done = true
	var w := Warmup.new()
	w.name = "Warmup"
	game.add_child(w)
	w._begin(game, hud)
	return w


func _begin(game: Node3D, hud: Hud) -> void:
	_game = game
	_hud = hud
	# Le rideau : au-dessus de tout (HUD, menus), pour qu'on ne voie rien de ce qui est fabriqué.
	_cover = CanvasLayer.new()
	_cover.layer = 100
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.add_child(black)
	add_child(_cover)

	# Les objets, devant la caméra (un objet hors du champ n'est jamais dessiné donc jamais compilé).
	_stuff = Node3D.new()
	_stuff.position = Vector3(0.0, 1.5, -7.0)
	game.add_child(_stuff)
	_build_effects()
	_build_shots()
	_build_creatures()
	_build_bonuses()
	Fx.mesh(_stuff, Fx.sphere(1.25, 24), Effects.shield_material(Color(0.45, 0.6, 1.0)), Vector3(0.0, -1.0, 0.0))
	_hud.visible = true


func _build_effects() -> void:
	var c := Color(1.0, 0.5, 0.2)
	Effects.muzzle(_stuff, Vector3(-3, 0, 0), c)
	Effects.muzzle(_stuff, Vector3(-3, 0, 0), Color(1.0, 0.35, 0.9), true)
	Effects.impact(_stuff, Vector3(-2, 1, 0), c, Vector3.BACK)
	Effects.impact(_stuff, Vector3(-2, 1, 0), Color(1.0, 0.35, 0.9), Vector3.BACK, true)
	Effects.clash(_stuff, Vector3(-1, 1, 0), Color(1.0, 0.6, 0.9))
	Effects.pickup(_stuff, Vector3(0, 1, 0), Color(0.5, 0.8, 1.0))
	Effects.shockwave(_stuff, Vector3(1, 1, 0), Color(0.5, 0.6, 1.0), 5.0)
	Effects.explosion(_stuff, Vector3(2, 0, 0), Color(0.45, 1.0, 0.75), 2.5)
	Effects.explosion(_stuff, Vector3(3, 1, 0), Color(1.0, 0.22, 0.18), 12.0)


func _build_shots() -> void:
	for style in ["fire", "arcane", "curse"]:
		var shot := Shot.make(Vector3(-4, -1, 0), Vector3(0, 0, -0.01), Color(1.0, 0.7, 0.25), 0.35, "warmup", style, true)
		shot.set_physics_process(false)
		_stuff.add_child(shot)


func _build_creatures() -> void:
	# Le guerrier rouge joue « Idle_Combat » quand il tient sa position (pattern hover) et « Running_A » sinon : on montre les deux.
	var x := 4.0
	for spec in [["feu_follet", "linear"], ["esprit_rouge", "linear"], ["esprit_rouge", "hover"]]:
		var spirit := Spirit.new()
		spirit.setup(spec[0], spec[1], Vector3.ZERO, _game)
		spirit.remove_from_group("enemies")
		spirit.set_physics_process(false)
		_stuff.add_child(spirit)
		spirit.position = Vector3(x, -1.0, 0.0)
		x += 1.6
	var bx := 0.0
	for spec in [[Boss, "cotonou"], [BossPortoNovo, "porto_novo"], [BossParakou, "parakou"],
			[BossOuidah, "ouidah"], [BossAbomey, "abomey"]]:
		var boss: Boss = (spec[0] as GDScript).new()
		boss.setup(_game, 0.0, spec[1])
		boss.remove_from_group("enemies")
		boss.set_physics_process(false)
		_stuff.add_child(boss)
		boss.position = Vector3(bx, 2.0, -6.0)
		boss.scale = Vector3.ONE * 0.4
		bx += 0.1


func _build_bonuses() -> void:
	var x := -4.0
	for kind in Bonus.KINDS:
		var bonus := Bonus.new()
		bonus.setup(kind, Vector3.ZERO)
		bonus.remove_from_group("bonuses")
		bonus.set_physics_process(false)
		_stuff.add_child(bonus)
		bonus.position = Vector3(x, -2.0, 0.0)
		x += 1.5


## Chaque image : on remet les éléments du HUD en vue (le jeu les recalcule avant nous, mais nous passons après lui).
func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 1:
		_fake_boss = Enemy.new()
		_fake_boss.health = 5
		_fake_boss.max_health = 10
	_hud.toast("Pré-chauffage", Color(1.0, 0.8, 0.4), "force")
	_hud.flash("Niveau 1 — Pré-chauffage")
	_hud.update_stats(0, 3, 1.0, _fake_boss)
	_hud.set_power({"force": 2, "boules": 4, "vitesse": 1, "cadence": 1})
	_hud.set_shield(true, 3.0, "E")
	# Les couches plein écran du lot 2 : score flottant, croix de touche, crochet de visée, arc de danger, chevrons.
	var at := _stuff.global_position
	_hud.popup("+100", at, Color(0.5, 1.0, 0.8))
	_hud.popup("FORCE", at + Vector3(1.0, 1.0, 0.0), Color(1.0, 0.4, 0.3), 22, "force")
	_hud.hit_marker()
	_hud.update_aim(true, at, true, at, 2.0, 1.0)
	_hud.update_threats([{"world": at + Vector3(-30.0, 0.0, 0.0), "k": 1.0}], [{"world": at, "k": 0.5}])
	if _frames >= FRAMES:
		_finish()


func _finish() -> void:
	set_process(false)
	_stuff.queue_free()
	_fake_boss.free()
	_hud.clear_messages()
	_hud.update_stats(0, 3, 0.0, null)
	# Le HUD est visible pendant la partie seulement (les menus le cachent) : on le remet selon l'état du jeu à cet instant,
	# pas selon celui du début (une partie lancée pendant le pré-chauffage, comme en mode capture, doit garder son HUD).
	var playing: bool = _game.state == _game.State.PLAYING or _game.state == _game.State.LEVEL_CLEAR
	_hud.visible = playing
	_cover.queue_free()
	queue_free()
