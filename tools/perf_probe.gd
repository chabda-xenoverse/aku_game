extends SceneTree
## Mesure (hors dépôt) : images par seconde, objets dessinés, appels de dessin, pires images.
##   godot-4 --path . --resolution 1280x720 --script /home/shabda/aku_game/.godot/shots/rapport_mesure.gd -- --autoplay --level=1 --time=10 --power=4 --secs=12
var frames := 0
var game
var secs := 12.0
var t := 0.0
var deltas: Array[float] = []
var objs: Array[float] = []
var calls: Array[float] = []
var prims: Array[float] = []
var nodes: Array[float] = []
var warm := 0.0


func _process(delta: float) -> bool:
	frames += 1
	if frames == 1:
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--secs="):
				secs = float(a.get_slice("=", 1))
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		ControlScheme.setup()
		ControlScheme.chosen = true
		ScreenMode.chosen = true
		game = load("res://scenes/main.tscn").instantiate()
		root.add_child(game)
		current_scene = game
		print("Rendu : ", RenderingServer.get_current_rendering_method(), " / ", RenderingServer.get_video_adapter_name())
		return false
	t += delta
	if t < warm:
		return false
	deltas.append(delta)
	if delta > 0.025:
		print("HITCH t=%.2fs  %.0f ms  ennemis=%d tirs=%d" % [t, delta * 1000.0, get_nodes_in_group("enemies").size(), get_nodes_in_group("player_shots").size()])
	objs.append(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	prims.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	nodes.append(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	if t > warm + secs:
		_report()
		quit()
	return false


func _avg(a: Array[float]) -> float:
	var s := 0.0
	for v in a:
		s += v
	return s / maxf(a.size(), 1)


func _report() -> void:
	var sorted := deltas.duplicate()
	sorted.sort()
	var total := 0.0
	for d in deltas:
		total += d
	var fps := deltas.size() / total
	var p95: float = sorted[int(sorted.size() * 0.95)]
	var p99: float = sorted[int(sorted.size() * 0.99)]
	var worst: float = sorted[sorted.size() - 1]
	var slow := 0
	for d in deltas:
		if d > 1.0 / 30.0:
			slow += 1
	var maxo := 0.0
	for o in objs:
		maxo = maxf(maxo, o)
	var maxc := 0.0
	for o in calls:
		maxc = maxf(maxc, o)
	var shots := get_nodes_in_group("player_shots").size()
	print("MESURE fps_moyen=%.0f  p95_ms=%.1f  p99_ms=%.1f  pire_ms=%.1f  images>33ms=%d/%d" % [fps, p95 * 1000.0, p99 * 1000.0, worst * 1000.0, slow, deltas.size()])
	print("MESURE objets_moy=%.0f (max %.0f)  appels_dessin_moy=%.0f (max %.0f)  primitives_moy=%.0f  noeuds=%.0f  lumieres_omni=%d" % [_avg(objs), maxo, _avg(calls), maxc, _avg(prims), _avg(nodes), _count_lights()])
	print("MESURE sorts_en_vol=%d  ennemis=%d" % [shots, get_nodes_in_group("enemies").size()])


func _count_lights() -> int:
	var n := 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var x: Node = stack.pop_back()
		if x is OmniLight3D and (x as OmniLight3D).is_visible_in_tree():
			n += 1
		stack.append_array(x.get_children())
	return n
