class_name Sfx
extends RefCounted
## Les effets sonores (SON-01) : chaque appel crée son propre lecteur éphémère, qui se libère tout seul une
## fois le son joué (comme un FxLife visuel), donc deux sons qui se chevauchent ne se coupent jamais l'un
## l'autre. Rien ne se passe sans fenêtre (`--headless`, tests) ni si le volume est à 0.
##
## Fichiers CC0 (domaine public, aucune attribution requise) du pack « 150 Combat Sound Effects »
## (OpenGameArt, voir assets/CREDITS.md).

const SOUNDS := {
	"shoot": "res://assets/audio/sfx/shoot.wav",
	"shoot_charged": "res://assets/audio/sfx/shoot_charged.wav",
	"hit": "res://assets/audio/sfx/hit.wav",
	"explosion": "res://assets/audio/sfx/explosion.wav",
	"boss_explosion": "res://assets/audio/sfx/boss_explosion.wav",
	"pickup": "res://assets/audio/sfx/pickup.wav",
	"shield": "res://assets/audio/sfx/shield.wav",
	"hurt": "res://assets/audio/sfx/hurt.wav",
	"ui_click": "res://assets/audio/sfx/ui_click.wav",
}

static var _streams := {}   ## kind -> AudioStream, chargé une seule fois puis réutilisé.


## Joue un son une fois. `volume_db` s'ajoute au réglage « Effets sonores » des options ; `pitch` fait varier
## la hauteur (1 = normal). `parent` : un nœud déjà dans l'arbre (le son est son enfant, pour vivre avec lui).
static func play(parent: Node, kind: String, volume_db := 0.0, pitch := 1.0) -> void:
	if DisplayServer.get_name() == "headless" or Settings.sfx_volume <= 0:
		return
	var stream := _stream(kind)
	if stream == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume_db + linear_to_db(Settings.sfx_volume / 100.0)
	p.pitch_scale = pitch
	parent.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


static func _stream(kind: String) -> AudioStream:
	if not _streams.has(kind):
		var path: String = SOUNDS.get(kind, "")
		_streams[kind] = load(path) if path != "" and ResourceLoader.exists(path) else null
	return _streams[kind]
