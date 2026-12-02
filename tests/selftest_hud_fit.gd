extends SceneTree
## Test du HUD : chaque texte tient dans la place qui lui est donnée (HUD-01). Le bogue d'origine : « BOUCLIER ACTIF »
## (143 px en 18 px gras) dessiné dans 140 px s'affichait « BOUCLIER ACTI », et « CADENCE » touchait « MAX ».
## On mesure avec la même police que le jeu (`HudDraw.text_width`), pour les trois modes de commandes. Lancer :
##   godot-4 --headless --path . --script res://tests/selftest_hud_fit.gd
## La dernière ligne doit être « OK ».

var failed := false


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "ÉCHEC ") + what)
	if not ok:
		failed = true


func _fits(text: String, size: int, room: float, what: String) -> void:
	var w := HudDraw.text_width(text, size)
	_check(w <= room, "%s : « %s » mesure %.0f px, place %.0f px" % [what, text, w, room])


func _initialize() -> void:
	# --- Le bouclier : libellés dans la largeur prévue, et dans le cadre du widget -------------------
	_fits(HudShield.ACTIVE_LABEL, HudShield.LABEL_SIZE, HudShield.LABEL_W, "bouclier actif")
	_fits(HudShield.READY_LABEL, HudShield.LABEL_SIZE, HudShield.LABEL_W, "bouclier prêt")
	_check(HudShield.CENTER_X - HudShield.LABEL_W / 2.0 >= 0.0 and HudShield.CENTER_X + HudShield.LABEL_W / 2.0 <= HudShield.SIZE.x,
			"le libellé du bouclier reste dans le widget (%.0f à %.0f sur %.0f)" % [HudShield.CENTER_X - HudShield.LABEL_W / 2.0,
			HudShield.CENTER_X + HudShield.LABEL_W / 2.0, HudShield.SIZE.x])

	for i in ControlScheme.SCHEMES.size():
		var scheme: Dictionary = ControlScheme.SCHEMES[i]
		var name: String = scheme["name"]
		# La touche du bouclier (cartouche de touche) tient dans le widget, en grand (prêt) et en petit (réserve pendant l'actif).
		var key: String = scheme["shield"]
		var big_cap := maxf(34.0, HudDraw.text_width(key, 20) + 22.0)
		_check(big_cap <= HudShield.SIZE.x - 8.0, "%s : la touche « %s » (%.0f px) tient dans le widget du bouclier" % [name, key, big_cap])
		var small_cap := maxf(34.0, HudDraw.text_width(key, 16) + 22.0)
		_check(HudShield.CENTER_X - 101.0 + small_cap <= HudShield.CENTER_X + HudShield.LABEL_W / 2.0,
				"%s : la petite touche de réserve (%.0f px) ne dépasse pas à droite" % [name, small_cap])
		# Le message du bouclier ramassé, l'invite du sort chargé, l'aide de saut : une seule ligne.
		_fits("BOUCLIER  (%s pour l'activer)" % key, HudToast.TEXT_SIZE, HudToast.TEXT_W, name + " / message bouclier")
		_fits("Maintenir %s" % scheme["fire"], 18, HudOrb.SIZE.x - (HudOrb.ORB - 8.0), name + " / orbe")
	# L'aide de saut de chaque mode (on change de mode pour la lire).
	for i in ControlScheme.SCHEMES.size():
		ControlScheme.apply(i)
		_fits(ControlScheme.short_jump_hint(), HudToast.TEXT_SIZE, HudToast.TEXT_W, "%s / aide de saut" % ControlScheme.current()["name"])
	ControlScheme.apply(ControlScheme.DEFAULT_INDEX)

	# --- Les bonus : le nom ne touche pas le niveau (« CADENCE » contre « MAX ») ---------------------
	var value_x := HudBonuses.ROW_W - HudBonuses.VALUE_RIGHT_MARGIN - HudDraw.text_width("MAX", HudBonuses.VALUE_SIZE)
	for kind in Bonus.KINDS:
		if kind == "vie" or kind == "bouclier":
			continue
		var label: String = Bonus.KINDS[kind]["label"]
		var end := HudBonuses.LABEL_X + HudDraw.text_width(label, HudBonuses.LABEL_SIZE, false)
		_check(end + HudBonuses.TEXT_GAP <= value_x, "bonus %s : le nom finit à %.0f, « MAX » commence à %.0f" % [label, end, value_x])

	# --- Les titres : le titre de niveau et le nom du boss tiennent dans leur plaque ----------------------
	for path in GameConfig.LEVELS:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		var parts: PackedStringArray = str(data.get("name", "")).split(" — ", false, 1)
		var big := parts[parts.size() - 1]
		var kicker_w := HudDraw.text_width(parts[0].to_upper(), 20, false) + 18.0 if parts.size() > 1 else 0.0
		var total := HudDraw.text_width(big, 30) + kicker_w + 120.0
		_check(total <= HudBanner.WIDTH, "titre « %s » : plaque de %.0f px sur %.0f" % [str(data.get("name", "")), total, HudBanner.WIDTH])
	for kind in GameConfig.BOSS_DATA:
		_fits(str(GameConfig.BOSS_DATA[kind]["name"]), 24, HudBoss.SIZE.x - 120.0, "barre du boss (%s)" % kind)

	# --- Contraste texte / plaque (HUD-08) : au moins 4,5 contre 1 (WCAG AA) ------------------------------------------
	var plate_alpha := UiStyle.HUD_PLATE.a
	for background in [0.6, 1.0]:      # une façade bien éclairée, puis le pire cas : du blanc pur derrière la plaque
		var normal := _blend(UiStyle.HUD_PLATE, plate_alpha, background)
		var strong := _blend(UiStyle.HUD_PLATE, 0.96, background)      # le mode « Contraste élevé » : plaques à 96 %
		for pair in [["TEXT", UiStyle.TEXT], ["TEXT_DIM", UiStyle.TEXT_DIM], ["ACCENT", UiStyle.ACCENT]]:
			var c_normal := _contrast(pair[1], normal)
			var c_strong := _contrast(pair[1], strong)
			if background < 1.0:
				_check(c_normal >= 4.5, "%s sur une plaque normale devant du gris %.1f : %.1f:1" % [pair[0], background, c_normal])
			_check(c_strong >= 4.5, "%s en contraste élevé devant du fond %.1f : %.1f:1" % [pair[0], background, c_strong])
	print("   (information : le texte crème sur une plaque normale devant du blanc pur donne %.1f:1 ; le mode contraste élevé rend la plaque opaque et ajoute un bord blanc)" % _contrast(UiStyle.TEXT, _blend(UiStyle.HUD_PLATE, plate_alpha, 1.0)))
	print("ÉCHEC" if failed else "OK")
	quit(1 if failed else 0)


## La plaque (couleur, opacité) posée sur un fond gris uniforme.
func _blend(plate: Color, alpha: float, background: float) -> Color:
	return Color(plate.r * alpha + background * (1.0 - alpha), plate.g * alpha + background * (1.0 - alpha), plate.b * alpha + background * (1.0 - alpha))


func _luminance(c: Color) -> float:
	var channels := []
	for v in [c.r, c.g, c.b]:
		channels.append(v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4))
	return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2]


func _contrast(fg: Color, bg: Color) -> float:
	var a := _luminance(fg)
	var b := _luminance(bg)
	return (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)
