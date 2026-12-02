class_name WitchPose
extends Node
## La posture de vol de la sorcière (SOR-01) : le modèle assis est figé sur une pose de chaise (tronc droit, bras le long du corps,
## jambes pendantes) ; ce nœud la corrige chaque image, APRÈS l'animation et AVANT les accessoires (`BoneFollower`, priorité 100) :
##  - le buste se penche en avant (≈ 16°), la tête se redresse ;
##  - les deux mains tiennent le manche (solveur à deux os maison) ;
##  - les jambes se replient, les pieds posés sur le balai (idem).
##
## Pourquoi pas `TwoBoneIK3D` (présent en 4.7) : le squelette FBX est à l'échelle x100 puis x0,376 (la doc de Godot déconseille
## les squelettes mis à l'échelle). Ce solveur travaille en coordonnées du monde, sans dépendre des axes locaux des os :
## « tourne cet os par le plus court arc pour qu'il pointe là ». C'est le repli prévu par le rapport (« poser directement des
## rotations d'os, plus fiable »).
##
## Les réglages vivants (`lean`, `hand_back`, `spread`, `crouch`…) sont modifiés par `Witch` : recul au tir, charge, bouclier…

const BONES := {
	"abdomen": "Abdomen", "torso": "Torso", "neck": "Neck", "head": "Head", "head_end": "Head_end",
	"arm_l": "UpperArm.L", "fore_l": "LowerArm.L", "palm_l": "Palm.L",
	"arm_r": "UpperArm.R", "fore_r": "LowerArm.R", "palm_r": "Palm.R",
	"leg_l": "UpperLeg.L", "shin_l": "LowerLeg.L", "ankle_l": "LowerLeg.L_end", "foot_l": "Foot.L",
	"leg_r": "UpperLeg.R", "shin_r": "LowerLeg.R", "ankle_r": "LowerLeg.R_end", "foot_r": "Foot.R",
}

var lean := -0.38             ## Inclinaison du buste vers l'avant (radians, négatif = vers l'avant) : -0,38 donne ≈ 14° mesurés entre l'abdomen et le cou (le rapport proposait -0,28 pour ≈ 16° ; les os du bas se penchent moins que ceux du haut).
var side_lean := 0.0          ## Contrepoids : inclinaison latérale du buste (radians), autour de l'axe de la marche.
var hand_back := 0.0          ## Les mains reculent d'autant (mètres) : recul d'un tir.
var spread := 0.0             ## 0 à 1 : bras écartés (le bouclier s'active).
var breath := 0.0             ## Petite oscillation de repos (mètres) sur les épaules.
var head_up := 0.0            ## Relève la tête en plus (radians).

var _rider: Node3D
var _sk: Skeleton3D
var _idx := {}
var _rest := {}               ## clé -> direction de repos (de l'os vers son enfant), dans le repère du cavalier
var _len := {}                ## clé -> longueur de l'os (mètres)
var _ready_pose := false


func setup(rider: Node3D, skeleton: Skeleton3D) -> WitchPose:
	_rider = rider
	_sk = skeleton
	name = "Posture"
	process_priority = 50     # après l'animation, avant les BoneFollower (100)
	for key in BONES:
		_idx[key] = skeleton.find_bone(BONES[key])
	return self


func _process(_delta: float) -> void:
	if _sk == null or not _rider.is_inside_tree():
		return
	if not _ready_pose:
		_capture()
		return
	_apply()


## La position d'un os dans le repère du cavalier (origine à ses pieds, -Z devant elle).
func _p(key: String) -> Vector3:
	return _rider.global_transform.affine_inverse() * (_sk.global_transform * _sk.get_bone_global_pose(_idx[key]).origin)


## Mémorise la pose d'assise d'origine : directions et longueurs des os, avant toute retouche.
func _capture() -> void:
	_sk.force_update_all_bone_transforms()
	var pairs := {"abdomen": "torso", "torso": "neck", "neck": "head", "head": "head_end", "arm_l": "fore_l", "fore_l": "palm_l",
			"arm_r": "fore_r", "fore_r": "palm_r", "leg_l": "shin_l", "shin_l": "ankle_l", "leg_r": "shin_r", "shin_r": "ankle_r"}
	for key in pairs:
		var d: Vector3 = _p(pairs[key]) - _p(key)
		_len[key] = d.length()
		_rest[key] = d.normalized()
	_ready_pose = true


func _apply() -> void:
	var l := lean
	# --- Le buste : chaque os reprend sa direction d'origine, penchée de sa part de l'inclinaison.
	_aim("abdomen", "torso", _tilted(_rest["abdomen"], l * 0.45))
	_aim("torso", "neck", _tilted(_rest["torso"], l * 0.95))
	_aim("neck", "head", _tilted(_rest["neck"], l * 0.55))
	_aim("head", "head_end", _tilted(_rest["head"], l * 0.2 - head_up))

	# --- Les bras vers le manche, les jambes vers les repose-pieds.
	for side in [-1.0, 1.0]:
		var k := "l" if side < 0.0 else "r"
		var hand := Vector3(side * lerpf(0.13, 0.55, spread), WitchLook.SEAT + 0.04 + 0.056 + 0.35 * spread, WitchLook.BROOM_Z - 0.40 + hand_back + 0.1 * spread)
		_two_bone("arm_" + k, "fore_" + k, "palm_" + k, hand, Vector3(side * 0.6, -0.7, 0.5))
		var foot := Vector3(side * 0.15, WitchLook.SEAT - 0.07, WitchLook.BROOM_Z - 0.14)
		_two_bone("leg_" + k, "shin_" + k, "ankle_" + k, foot, Vector3(side * 0.35, 0.7, -0.6))
		_move_foot(k, foot)


## Une direction de repos penchée de `angle` autour de l'axe X (côté) : négatif = vers l'avant (-Z), et un peu de côté.
func _tilted(rest_dir: Vector3, angle: float) -> Vector3:
	var d := Basis(Vector3.RIGHT, angle) * rest_dir
	return (Basis(Vector3.FORWARD, side_lean) * d).normalized()


## Tourne l'os `key` (par le plus court arc, autour de sa propre origine) pour qu'il pointe dans la direction `want` (repère du cavalier).
func _aim(key: String, child: String, want_local: Vector3) -> void:
	var rb := _rider.global_transform.basis.orthonormalized()
	var want := (rb * want_local).normalized()
	var bone: int = _idx[key]
	var gt := _sk.global_transform
	var cur := ((gt * _sk.get_bone_global_pose(_idx[child]).origin) - (gt * _sk.get_bone_global_pose(bone).origin)).normalized()
	if cur.length() < 0.001:
		return
	var parent := _sk.get_bone_parent(bone)
	var pb := (gt.basis * (_sk.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY)).orthonormalized()
	var bone_world := pb * Basis(_sk.get_bone_pose_rotation(bone))
	var new_world := Basis(Quaternion(cur, want)) * bone_world
	_sk.set_bone_pose_rotation(bone, (pb.inverse() * new_world).get_rotation_quaternion())
	_sk.force_update_all_bone_transforms()


## Solveur à deux os : la racine `a`, le milieu `b`, le bout `c` ; le bout va à `target` (repère du cavalier), le milieu se plie vers `pole`.
func _two_bone(a: String, b: String, c: String, target: Vector3, pole: Vector3) -> void:
	var root := _p(a)
	var l1: float = _len[a]
	var l2: float = _len[b]
	var to_t := target - root
	var d := clampf(to_t.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.005)
	var dir := to_t.normalized()
	var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(l1 * l1 - along * along, 0.0))
	var perp := pole - dir * pole.dot(dir)
	perp = perp.normalized() if perp.length() > 0.001 else Vector3.UP
	var elbow := root + dir * along + perp * h
	_aim(a, b, (elbow - root).normalized())
	_aim(b, c, (target - _p(b)).normalized())


## Les pieds sont des os à part (enfants de la racine) : on les place sur le repose-pied.
func _move_foot(k: String, target_local: Vector3) -> void:
	var foot: int = _idx["foot_" + k]
	var parent := _sk.get_bone_parent(foot)
	var world := _rider.global_transform * target_local
	var in_sk := _sk.global_transform.affine_inverse() * world
	var parent_pose := _sk.get_bone_global_pose(parent) if parent >= 0 else Transform3D.IDENTITY
	_sk.set_bone_pose_position(foot, parent_pose.affine_inverse() * in_sk)
	_sk.force_update_all_bone_transforms()
