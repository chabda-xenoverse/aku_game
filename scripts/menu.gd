class_name Menu
extends CanvasLayer
## Les écrans du début et de la fin : choix des commandes, taille de l'écran, titre, GAME OVER et VICTOIRE.
## L'API ressemble à celle de Hud (show_menu, show_message, hide_message) ; game.gd s'en sert à la place du Hud.
##
## Le décor est entièrement dessiné en code, avec des motifs profanes : le wax de la robe de la sorcière,
## les frises de l'appliqué, la terre des bas-reliefs, les trois couleurs du drapeau en simple filet.
##   - scripts/menu_logo.gd  : le logo « AKU » (lettres peintes comme sur une enseigne)
##   - scripts/menu_frame.gd : le cadre (terre sombre, frise de triangles, couture en pointillés)
##   - scripts/menu_disc.gd  : le disque de wax, marqueur de sélection
##   - scripts/menu_rule.gd  : le filet vert-jaune-rouge
##   - shaders/menu_backdrop.gdshader : le voile de nuit et les lueurs qui montent
##   - shaders/menu_wax_band.gdshader : les bandes de wax du haut et du bas
## La ville 3D reste visible derrière : le voile est léger au centre. Tout est calé sur une interface de
## 1280 × 720 qui s'agrandit avec la fenêtre (project.godot : stretch canvas_items), donc lisible de 960 × 540 à 1800 × 1000.

const LOGO_TITLE := "AKU"                 ## Ce titre-là s'affiche en logo ; tout autre titre, en gros texte.
const BAND_HEIGHT := 44.0
const TAGLINE := "La nuit tombe sur l'avenue… les esprits sortent de la brume."
const INTRO_TIME := 0.4
const SCORE_COUNT_TIME := 1.0

signal row_hovered(index: int)            ## La souris passe sur une ligne du menu (MEN-03).
signal row_clicked(index: int)            ## Clic gauche sur une ligne.
signal prompt_clicked                     ## Clic sur l'invite « Entrée pour commencer / rejouer ».

enum Mood { NIGHT, DEFEAT, VICTORY }       ## L'ambiance du voile : nuit normale, défaite (rougeoyante), victoire (dorée).

var screen := ""                           ## L'écran affiché : "" (aucun), "menu", "title", "message", "game_over" ou "victory".
var selected := 0                          ## La ligne choisie dans le menu en cours.

var _root: Control
var _backdrop_mat: ShaderMaterial
var _bands: Array[ColorRect] = []
var _column: VBoxContainer
var _logo: MenuLogo
var _title: Label
var _title_rule: MenuRule
var _heading: Label
var _tagline: Label
var _panel: MenuFrame
var _rows_box: VBoxContainer
var _help_box: VBoxContainer
var _score_box: VBoxContainer
var _score_value: Label
var _stats_label: Label
var _record_label: Label
var _rank: MenuRank
var _prompt: HBoxContainer
var _prompt_label: Label
var _prompt_discs: Array[MenuDisc] = []
var _row_on := StyleBoxFlat.new()
var _row_off := StyleBoxFlat.new()

var _rows: Array = []
var _signature: Array = []
var _panel_wanted := 900.0
var _intro := 1.0
var _pulse := 0.0
var _lock := 0.0                           ## Juste après la mort ou la victoire, l'invite est atténuée (Entrée ne rejoue pas encore).
var _score_target := 0
var _score_shown := 0.0
var _fade: Tween


## Une ligne du menu : le marqueur, le nom du choix et ses commandes (en petites étiquettes).
class _Row:
	var panel: PanelContainer
	var disc: MenuDisc
	var name_label: Label
	var chips: HFlowContainer
	var chips_text := ""


func _init() -> void:
	layer = 2                               # au-dessus du HUD (couche 1)
	_build()


# --- Construction -------------------------------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = false
	_root.resized.connect(_on_resized)
	add_child(_root)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop_mat = ShaderMaterial.new()
	_backdrop_mat.shader = load("res://shaders/menu_backdrop.gdshader")
	backdrop.material = _backdrop_mat
	_root.add_child(backdrop)

	for top in [true, false]:
		var band := ColorRect.new()
		band.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		band.offset_top = 0.0 if top else -BAND_HEIGHT
		band.offset_bottom = BAND_HEIGHT if top else 0.0
		band.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/menu_wax_band.gdshader")
		mat.set_shader_parameter("rule_at_bottom", top)
		band.material = mat
		_root.add_child(band)
		_bands.append(band)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.offset_top = BAND_HEIGHT + 6.0
	center.offset_bottom = -(BAND_HEIGHT + 6.0)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)

	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 10)
	_column.alignment = BoxContainer.ALIGNMENT_CENTER
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_column)

	_logo = MenuLogo.new()
	_column.add_child(_logo)
	_title = _label(88, UiStyle.ACCENT, _column, 10)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_rule = MenuRule.new(380.0, 26.0)
	_title_rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_column.add_child(_title_rule)
	_heading = _label(32, UiStyle.TEXT, _column)
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tagline = _label(22, UiStyle.TEXT_DIM, _column, 5)
	_tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_panel = MenuFrame.new()
	_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_column.add_child(_panel)
	_rows_box = _vbox(8)
	_help_box = _vbox(5)
	_score_box = _vbox(0)
	_panel.add_child(_rows_box)
	_panel.add_child(_help_box)
	_panel.add_child(_score_box)
	var score_caption := _label(22, UiStyle.TEXT_DIM, _score_box, 4)
	score_caption.text = "Score"
	score_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_value = _label(56, UiStyle.WAX_YELLOW, _score_box, 8)
	_score_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_value.text = "000000"
	_stats_label = _label(20, UiStyle.TEXT_DIM, _score_box, 4)
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_record_label = _label(26, UiStyle.WAX_YELLOW, _score_box, 6)
	_record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_record_label.pivot_offset = Vector2(260.0, 18.0)
	_rank = MenuRank.new()
	_score_box.add_child(_rank)

	_prompt = HBoxContainer.new()
	_prompt.add_theme_constant_override("separation", 16)
	_prompt.alignment = BoxContainer.ALIGNMENT_CENTER
	_prompt.mouse_filter = Control.MOUSE_FILTER_STOP          # on peut cliquer sur l'invite (MEN-03)
	_prompt.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_prompt.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _prompt.modulate.a > 0.5:
			prompt_clicked.emit())
	_column.add_child(_prompt)
	for side in 2:
		var disc := MenuDisc.new(32.0)
		disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_prompt_discs.append(disc)
		if side == 1:
			_prompt_label = _label(30, UiStyle.ACCENT, _prompt)
		_prompt.add_child(disc)         # ordre : disque, texte, disque

	# Ligne choisie : un fond bleu-vert du wax et un liseré jaune. Les autres : même gabarit, mais transparent.
	for style in [_row_on, _row_off]:
		style.set_corner_radius_all(10)
		style.set_border_width_all(2)
		style.content_margin_left = 12.0
		style.content_margin_right = 14.0
		style.content_margin_top = 5.0
		style.content_margin_bottom = 5.0
	_row_on.bg_color = Color(UiStyle.WAX_BASE, 0.55)
	_row_on.border_color = UiStyle.WAX_YELLOW
	_row_off.bg_color = Color(0, 0, 0, 0)
	_row_off.border_color = Color(0, 0, 0, 0)

	set_process(false)


func _vbox(separation: int) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.visible = false
	return box


func _label(font_size: int, color: Color, parent: Node = null, outline := 6) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", UiStyle.OUTLINE)
	l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if parent != null:
		parent.add_child(l)
	return l


func _on_resized() -> void:
	for band in _bands:
		(band.material as ShaderMaterial).set_shader_parameter("rect_size", band.size)
	_fit_panel()


## Le cadre a la largeur voulue, sans dépasser la fenêtre.
func _fit_panel() -> void:
	_panel.custom_minimum_size.x = minf(_panel_wanted, _root.size.x - 60.0)


# --- L'API : les écrans ---------------------------------------------------------------

## Un menu à choix : le titre (« AKU » devient le logo), une phrase d'accroche (sa première ligne en gros, les suivantes
## en petit sous le cadre), puis un choix par ligne ; le choix en cours porte le disque de wax.
## `details` : les commandes de chaque choix, séparées par au moins trois espaces (une étiquette par commande).
func show_menu(title: String, subtitle: String, options: Array, new_selected: int, details: Array = [], compact := false) -> void:
	var before := selected
	var fresh := _begin("menu", [title, subtitle, options.size()], Mood.NIGHT)
	selected = clampi(new_selected, 0, maxi(options.size() - 1, 0))
	var lines := _lines(subtitle)
	if compact:                       # liste serrée (options) : pas d'accroche, la consigne passe en petit sous le cadre
		lines = PackedStringArray(["", subtitle.strip_edges()])
	_set_header(title, 0.8, 52 if compact else 72)
	_set_texts(lines[0], "")
	_rows_box.add_theme_constant_override("separation", 1 if compact else 8)
	for style in [_row_on, _row_off]:
		style.content_margin_top = 1.0 if compact else 5.0
		style.content_margin_bottom = 1.0 if compact else 5.0
	_show_content(_rows_box)
	var has_details := details.size() > 0
	_panel_wanted = 1140.0 if has_details else 760.0
	_fit_panel()
	while _rows.size() < options.size():
		_make_row()
	for i in _rows.size():
		var row: _Row = _rows[i]
		row.panel.visible = i < options.size()
		if not row.panel.visible:
			continue
		var on := i == selected
		row.panel.add_theme_stylebox_override("panel", _row_on if on else _row_off)
		row.name_label.text = options[i]
		row.name_label.add_theme_font_size_override("font_size", 25 if compact else 32)
		row.disc.custom_minimum_size = Vector2(30.0, 30.0) if compact else Vector2(42.0, 42.0)
		row.disc.pivot_offset = row.disc.custom_minimum_size * 0.5
		row.name_label.add_theme_color_override("font_color", UiStyle.ACCENT if on else UiStyle.TEXT_DIM)
		row.name_label.custom_minimum_size.x = 240.0 if has_details else 0.0
		row.name_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if has_details else Control.SIZE_EXPAND_FILL
		row.disc.modulate.a = 1.0 if on else 0.0
		if on and (fresh or i != before):
			_pop(row.disc)
		var chips_text: String = details[i] if i < details.size() else ""
		row.chips.visible = chips_text != ""
		if chips_text != row.chips_text:
			row.chips_text = chips_text
			_fill_chips(row.chips, chips_text, 20)
		row.chips.modulate = Color.WHITE if on else Color(1, 1, 1, 0.72)
	_set_prompt("\n".join(lines.slice(1)).strip_edges(), false)


## L'écran titre : le logo, une accroche, les commandes du mode choisi (une ligne par ligne de `help`) et l'invite.
func show_title(subtitle: String, help: String, prompt := "Entrée pour commencer") -> void:
	_begin("title", [subtitle, help], Mood.NIGHT)
	_set_header(LOGO_TITLE, 0.82)
	_set_texts(subtitle, TAGLINE)
	_fill_help(help)
	_show_content(_help_box)
	_panel_wanted = 940.0
	_fit_panel()
	_set_prompt(prompt, true)


## Un message simple, comme `Hud.show_message` : un titre (le logo si c'est « AKU ») puis du texte.
func show_message(title: String, subtitle := "") -> void:
	_begin("message", [title, subtitle], Mood.NIGHT)
	_set_header(title, 0.88, 72, UiStyle.ACCENT)
	var lines := _lines(subtitle)
	_set_texts(lines[0], "\n".join(lines.slice(1)).strip_edges())
	_show_content(null)
	_set_prompt("", false)


## L'écran de défaite. `lock` : le temps pendant lequel Entrée ne rejoue pas encore (l'invite reste atténuée).
## `stats` (facultatif) : {"level", "levels", "kills", "best", "new_record"} pour les lignes de bilan et la bannière de record.
func show_game_over(cause: String, score: int, lock := 0.0, stats := {}) -> void:
	_show_ending("game_over", "GAME OVER", UiStyle.MENU_DEFEAT, cause, "Mais la nuit n'est pas finie : le Bénin compte sur toi.",
			score, lock, Mood.DEFEAT, stats)


## L'écran de victoire.
## `stats` (facultatif) : comme pour GAME OVER, plus "rank" (1 à 3 chapeaux selon les vies qui restent).
func show_victory(score: int, lock := 0.0, stats := {}) -> void:
	_show_ending("victory", "VICTOIRE", UiStyle.WAX_YELLOW, "Les esprits ont quitté le Bénin, de Cotonou à Abomey.",
			"Les lampadaires se rallument sur les avenues. Bravo, Aku !", score, lock, Mood.VICTORY, stats)


## Fait disparaître l'écran en fondu.
func hide_message() -> void:
	screen = ""
	_signature = []
	set_process(false)
	if not _root.visible:
		return
	_kill_fade()
	_fade = create_tween()
	_fade.tween_property(_root, "modulate:a", 0.0, 0.25)
	_fade.tween_callback(func() -> void:
		_root.visible = false
		_root.modulate.a = 1.0)


func is_showing() -> bool:
	return screen != ""


# --- Détails des écrans ---------------------------------------------------------------

func _show_ending(kind: String, title: String, color: Color, heading: String, tagline: String, score: int, lock: float, mood: int,
		stats := {}) -> void:
	var fresh := _begin(kind, [title, score, stats], mood)
	_set_header(title, 1.0, 80, color)
	_set_texts(heading, tagline)
	_show_content(_score_box)
	_panel_wanted = 520.0
	_fit_panel()
	_score_target = score
	if fresh:
		_score_shown = 0.0
		_score_value.text = "%06d" % 0
		_lock = lock
	_score_value.add_theme_color_override("font_color", color)
	# Bilan : niveau atteint, esprits vaincus, meilleur score ; bannière de record ; rang en chapeaux à la victoire.
	var first: Array[String] = []
	if stats.has("level"):
		first.append("Niveau atteint : %d sur %d" % [int(stats["level"]), int(stats.get("levels", stats["level"]))])
	if stats.has("kills"):
		first.append("Esprits vaincus : %d" % int(stats["kills"]))
	var lines: Array[String] = []
	if not first.is_empty():
		lines.append("   ·   ".join(first))
	if stats.has("best"):
		lines.append("Meilleur score : %06d" % maxi(int(stats["best"]), score))
	_stats_label.text = "\n".join(lines)
	_stats_label.visible = not lines.is_empty()
	var record: bool = bool(stats.get("new_record", false))
	_record_label.text = "Nouveau record !"
	_record_label.visible = record
	_rank.visible = kind == "victory" and stats.has("rank")
	if _rank.visible:
		_rank.set_rank(int(stats["rank"]))
	if record and fresh:
		_record_label.scale = Vector2(0.4, 0.4)
		var tween := create_tween()
		tween.tween_property(_record_label, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_set_prompt("Entrée pour rejouer", true)


## Prépare un nouvel écran. Renvoie vrai quand il faut rejouer l'apparition (écran différent ou menu caché).
func _begin(kind: String, signature: Array, mood: int) -> bool:
	var fresh := not _root.visible or _root.modulate.a < 1.0 or screen != kind or _signature != signature
	screen = kind
	_signature = signature
	_set_mood(mood)
	if fresh:
		_kill_fade()
		_root.modulate.a = 1.0
		_root.visible = true
		_on_resized()
		_intro = 0.0
		_lock = 0.0
		set_process(true)
	return fresh


func _kill_fade() -> void:
	if _fade != null:
		_fade.kill()
		_fade = null


## Le titre : le logo, ou un gros texte avec le filet tricolore dessous.
func _set_header(title: String, logo_scale: float, title_size := 72, title_color := UiStyle.ACCENT) -> void:
	var is_logo := title == LOGO_TITLE
	_logo.visible = is_logo
	_logo.logo_scale = logo_scale
	_title.visible = not is_logo
	_title_rule.visible = not is_logo
	_title.text = title
	_title.add_theme_font_size_override("font_size", title_size)
	_title.add_theme_color_override("font_color", title_color)


func _set_texts(heading: String, tagline: String) -> void:
	_heading.text = heading
	_heading.visible = heading != ""
	_tagline.text = tagline
	_tagline.visible = tagline != ""


## Affiche le cadre avec un seul de ses trois contenus (choix, commandes ou score) ; null cache le cadre.
func _show_content(content: Control) -> void:
	_panel.visible = content != null
	for box in [_rows_box, _help_box, _score_box]:
		box.visible = box == content


## L'invite sous le cadre : en grand avec deux disques (écrans titre et de fin), ou en petit (menus à choix).
func _set_prompt(text: String, big: bool) -> void:
	_prompt.visible = text != ""
	_prompt_label.text = text
	_prompt_label.add_theme_font_size_override("font_size", 30 if big else 20)
	_prompt_label.add_theme_color_override("font_color", UiStyle.ACCENT if big else UiStyle.TEXT_DIM)
	_prompt_label.add_theme_constant_override("outline_size", 6 if big else 5)
	for disc in _prompt_discs:
		disc.visible = big


func _lines(text: String) -> PackedStringArray:
	var lines := text.strip_edges().split("\n")
	return lines if lines.size() > 0 else PackedStringArray([""])


func _make_row() -> void:
	var row := _Row.new()
	var index := _rows.size()
	row.panel = PanelContainer.new()
	# La souris (MEN-03) : survoler une ligne la choisit, un clic gauche la valide. Le clavier reste inchangé.
	row.panel.mouse_filter = Control.MOUSE_FILTER_STOP
	row.panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.panel.mouse_entered.connect(func() -> void: row_hovered.emit(index))
	row.panel.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			row_clicked.emit(index))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 16)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.panel.add_child(line)
	row.disc = MenuDisc.new(42.0)
	row.disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(row.disc)
	row.name_label = _label(32, UiStyle.TEXT_DIM, line)
	row.chips = HFlowContainer.new()
	row.chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.chips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.chips.add_theme_constant_override("h_separation", 8)
	row.chips.add_theme_constant_override("v_separation", 6)
	row.chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(row.chips)
	_rows_box.add_child(row.panel)
	_rows.append(row)


## Les commandes de l'écran titre : une ligne de petites étiquettes par ligne de texte, centrée.
func _fill_help(help: String) -> void:
	for child in _help_box.get_children():
		_help_box.remove_child(child)
		child.queue_free()
	for line in help.split("\n", false):
		var flow := HFlowContainer.new()
		flow.alignment = FlowContainer.ALIGNMENT_CENTER
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 6)
		flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_help_box.add_child(flow)
		_fill_chips(flow, line, 21)


## Une étiquette par commande (le texte est coupé aux espaces triples) : « touche : action ».
func _fill_chips(box: Container, text: String, font_size: int) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	for part in text.split("   ", false):
		var piece := part.strip_edges()
		if piece != "":
			box.add_child(_chip(piece, font_size))


func _chip(piece: String, font_size: int) -> Control:
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = UiStyle.MENU_CHIP
	style.set_corner_radius_all(8)
	style.set_border_width_all(1)
	style.border_color = Color(UiStyle.WAX_YELLOW, 0.28)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 2.0
	style.content_margin_bottom = 2.0
	chip.add_theme_stylebox_override("panel", style)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(line)
	var cut := piece.find(" : ")
	if cut >= 0:
		_label(font_size, UiStyle.WAX_YELLOW, line, 3).text = piece.substr(0, cut)
		_label(font_size, UiStyle.TEXT, line, 3).text = piece.substr(cut + 3)
	else:
		_label(font_size, UiStyle.TEXT, line, 3).text = piece
	return chip


## L'ambiance du voile : nuit normale, défaite (rouge sombre, peu de lueurs) ou victoire (dorée, beaucoup de lueurs).
func _set_mood(mood: int) -> void:
	var m := _backdrop_mat
	match mood:
		Mood.DEFEAT:
			m.set_shader_parameter("tint", Color(0.12, 0.012, 0.035))
			m.set_shader_parameter("glow_a", Color(0.95, 0.32, 0.25))
			m.set_shader_parameter("glow_b", Color(0.6, 0.15, 0.35))
			m.set_shader_parameter("glow_amount", 0.5)
			m.set_shader_parameter("center_alpha", 0.62)
			m.set_shader_parameter("rise", 0.012)
		Mood.VICTORY:
			m.set_shader_parameter("tint", Color(0.05, 0.03, 0.1))
			m.set_shader_parameter("glow_a", UiStyle.WAX_YELLOW)
			m.set_shader_parameter("glow_b", Color(1.0, 0.5, 0.75))
			m.set_shader_parameter("glow_amount", 2.2)
			m.set_shader_parameter("center_alpha", 0.46)
			m.set_shader_parameter("rise", 0.07)
		_:
			m.set_shader_parameter("tint", Color(0.03, 0.01, 0.08))
			m.set_shader_parameter("glow_a", UiStyle.WAX_YELLOW)
			m.set_shader_parameter("glow_b", UiStyle.WAX_ORANGE)
			m.set_shader_parameter("glow_amount", 1.0)
			m.set_shader_parameter("center_alpha", 0.5)
			m.set_shader_parameter("rise", 0.03)


## Le disque qui arrive sur la ligne choisie « fait un pop ».
func _pop(disc: Control) -> void:
	disc.scale = Vector2(0.3, 0.3)
	var tween := create_tween()
	tween.tween_property(disc, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- Animations ---------------------------------------------------------------------

func _process(delta: float) -> void:
	_pulse += delta
	if _intro < 1.0:
		_intro = minf(_intro + delta / INTRO_TIME, 1.0)
		var k := 1.0 - pow(1.0 - _intro, 3.0)
		_column.modulate.a = k
		_column.pivot_offset = _column.size * 0.5
		_column.scale = Vector2.ONE * lerpf(0.94, 1.0, k)
	_lock -= delta
	if _prompt.visible:
		var big := _prompt_discs[0].visible
		_prompt.modulate.a = 0.3 if _lock > 0.0 else (0.8 + 0.2 * sin(_pulse * 4.0) if big else 1.0)
	if _score_box.visible and _score_shown < _score_target:
		_score_shown = move_toward(_score_shown, _score_target, maxf(_score_target, 1) / SCORE_COUNT_TIME * delta)
		_score_value.text = "%06d" % int(_score_shown)
	elif _score_box.visible:
		_score_value.text = "%06d" % _score_target
