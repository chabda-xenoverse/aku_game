class_name BossPortoNovo
extends Boss
## L'Esprit du Lagon (Porto-Novo) : son algorithme, « la vague » — au lieu d'attendre puis de tirer une
## gerbe ou une couronne comme à Cotonou, il se balance large et vite, et tire un seul sort visé en rythme
## avec son balancement. Ses sorts dessinent donc une vague continue sur l'avenue plutôt qu'une salve.
## Modèle CC0 (voir assets/CREDITS.md).

const PORTO_MODEL := "res://assets/models/characters/Skeleton_Warrior.glb"


func _build() -> void:
	var model := Models.load_scene(PORTO_MODEL)
	model.scale = Vector3.ONE * 2.2
	_glow = Models.ghostify(model, Color(0.4, 0.95, 0.85), 0.22)
	Models.play(model, "Idle_Combat", true, 0.9)
	var box := Models.bounds(model)
	model.position = -(box.position + box.size / 2.0) * model.scale
	add_child(model)

	var ring := TorusMesh.new()
	ring.inner_radius = 3.6
	ring.outer_radius = 3.85
	_ring = Fx.mesh(self, ring, Fx.mat(Color(0.3, 0.9, 0.85), 3.0), Vector3.ZERO, Vector3(PI / 2.6, 0.0, 0.0))

	_orbs = Node3D.new()
	add_child(_orbs)
	var orb_mat := Fx.mat(Color(0.55, 1.0, 0.95), 4.0)
	for i in 8:
		var a := TAU * i / 8.0
		Fx.mesh(_orbs, Fx.sphere(0.35, 10), orb_mat, Vector3(cos(a), sin(a), 0.0) * 4.6)

	var light := OmniLight3D.new()
	light.light_color = Color(0.4, 0.9, 0.85)
	light.light_energy = 4.0
	light.omni_range = 16.0
	add_child(light)


## Un balancement plus large et bien plus rapide que la normale : c'est le rythme de la vague.
func _move(delta: float, hover_z: float) -> void:
	position.z = move_toward(position.z, hover_z, GameConfig.BOSS_ENTER_SPEED * delta)
	position.x = 7.0 * sin(_elapsed * 0.9)
	position.y = (-0.2 + 1.1 * sin(_elapsed * 1.3)) if game.side_view else (2.5 + 3.6 * sin(_elapsed * 1.3))


func _attack(enraged: bool) -> void:
	_fire_timer = 0.22 if enraged else 0.34
	game.enemy_fire(position)
