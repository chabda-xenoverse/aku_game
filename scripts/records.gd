class_name Records
extends RefCounted
## Le meilleur score (MEN-04), gardé dans `user://aku_best.cfg`. Comme `Settings`, il ne lit ni n'écrit rien sans fenêtre
## (`--headless`, tests) ; le mode capture (`--autoplay`) ne l'écrit pas non plus (voir `Game`).

const PATH := "user://aku_best.cfg"

static var best := 0
static var _loaded := false


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if DisplayServer.get_name() != "headless":
		load_from(PATH)


## Lit le fichier. Renvoie faux s'il n'existe pas (le meilleur score reste alors celui en mémoire).
static func load_from(path: String) -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return false
	best = maxi(int(cfg.get_value("records", "best", 0)), 0)
	return true


static func save_to(path: String) -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("records", "best", best)
	return cfg.save(path) == OK


## Propose un score : renvoie vrai (et le garde) s'il bat le meilleur. `persist` faux : rien n'est écrit sur le disque.
static func submit(score: int, persist := true) -> bool:
	ensure_loaded()
	if score <= best:
		return false
	best = score
	if persist and DisplayServer.get_name() != "headless":
		save_to(PATH)
	return true


## Remet le meilleur score à zéro en mémoire (les tests).
static func reset() -> void:
	best = 0
	_loaded = true
