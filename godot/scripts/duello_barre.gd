class_name DuelloBarre
extends Control
## le barre del picchiaduro (duello.gd): energia, round vinti, Cronotone, la scritta al centro e i comandi

var duel: Duello


func _process(_dt: float) -> void:
	queue_redraw()


func _text(s: String, at: Vector2, px: int, col: Color, align := 0) -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var p := at - Vector2(w * 0.5 * align, 0)
	draw_string(font, p + Vector2(2, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color.BLACK)
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _draw() -> void:
	if duel == null or duel.hero.is_empty() or not duel.hero.has("hp"):
		return
	var W := size.x
	var u := size.y / 360.0
	var long := W * 0.38
	for side in 2:
		var f: Dictionary = duel.hero if side == 0 else duel.rival
		var x := W * 0.04 if side == 0 else W * 0.96 - long
		var part := func(frac: float, y: float, h: float, col: Color) -> void:
			var len_ := long * clampf(frac, 0.0, 1.0)
			draw_rect(Rect2(x if side == 0 else x + long - len_, y, len_, h), col)
		draw_rect(Rect2(x - 2, 16 * u - 2, long + 4, 14 * u + 4), Color.BLACK)
		part.call(1.0, 16 * u, 14 * u, Color(0.22, 0.07, 0.08))
		part.call(float(f["shown"]) / 100.0, 16 * u, 14 * u, Color(0.9, 0.88, 0.78))
		part.call(float(f["hp"]) / 100.0, 16 * u, 14 * u, Color(0.79, 0.63, 0.23) if float(f["hp"]) > 30.0 else Color(0.78, 0.25, 0.17))
		if side == 0:
			var full := float(f["power"]) >= 100.0
			draw_rect(Rect2(x - 2, 33 * u - 2, long + 4, 5 * u + 4), Color.BLACK)
			part.call(float(f["power"]) / 100.0, 33 * u, 5 * u, Color(0.9, 1.0, 1.0) if full and int(duel.t * 6.0) % 2 == 0 else Color(0.22, 0.72, 0.78))
		_text(str(f["name"]), Vector2(x if side == 0 else x + long, 52 * u), int(13 * u), Color(0.91, 0.88, 0.78), 0 if side == 0 else 2)
		for i in 2:
			var cx := x + long - (10 + i * 14) * u if side == 0 else x + (10 + i * 14) * u
			draw_circle(Vector2(cx, 48 * u), 4.5 * u, Color(0.91, 0.83, 0.6) if i < int(f["wins"]) else Color(0.16, 0.16, 0.19))
	if duel.shout_t > 0.0:
		_text(duel.shout, Vector2(W * 0.5, 116 * u), int((22 if duel.shout.length() > 12 else 40) * u), Color(0.91, 0.83, 0.6), 1)
	var m: Node = duel.play.main
	var pad: bool = m.use_pad
	var key := func(a: String) -> String: return Keybinds.pad_text(a) if pad else Keybinds.key_text(a)
	# da tastiera la barra spaziatrice salta: il pugno e' il clic o J
	var punch: String = key.call("attack") if pad else "CLIC/J"
	var help := "%s PUGNO   %s CALCIO   %s PARATA   %s CRONOTONE" % [punch, key.call("heavy"), key.call("parry"), key.call("summon")]
	_text(help, Vector2(W * 0.5, size.y - 10 * u), int(10 * u), Color(0.75, 0.72, 0.65), 1)
