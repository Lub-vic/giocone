class_name DuelloBarre
extends Control
## le barre del duello (duello.gd): energia, round vinti, mana e Cronotone. In sala giochi: i nomi, e i colpi di fila
## (ROUND, FIGHT e K.O. li dice coinop.gd); i comandi
## restano in basso solo per i primi secondi.

var duel: Duello


func _process(_dt: float) -> void:
	queue_redraw()


func _text(s: String, at: Vector2, px: int, col: Color, align := 0) -> void:
	s = Loc.t(s)
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var p := at - Vector2(w * 0.5 * align, 0)
	draw_string(font, p + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(0, 0, 0, col.a))
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _draw() -> void:
	if duel == null or duel.view == null or duel.state == "finale":
		return
	modulate.a = clampf(duel.shown_t * 1.4 - 0.5, 0.0, 1.0)
	var W := size.x
	var u := size.y / 360.0
	var long := W * 0.38
	for side in 2:
		var f: Duello.Fighter = duel.hero if side == 0 else duel.rival
		var x := W * 0.04 if side == 0 else W * 0.96 - long
		var part := func(frac: float, y: float, h: float, col: Color) -> void:
			var len_ := long * clampf(frac, 0.0, 1.0)
			draw_rect(Rect2(x if side == 0 else x + long - len_, y, len_, h), col)
		draw_rect(Rect2(x - 2, 14 * u - 2, long + 4, 11 * u + 4), Color(0, 0, 0, 0.8))
		part.call(f.shown / f.max_hp, 14 * u, 11 * u, Color(0.86, 0.76, 0.44))
		part.call(f.hp / f.max_hp, 14 * u, 11 * u, Color(0.65, 0.16, 0.16))
		for i in 2:
			var cx := x + long - (6 + i * 12) * u if side == 0 else x + (6 + i * 12) * u
			draw_circle(Vector2(cx, 33 * u), 3.5 * u, Color(0.91, 0.83, 0.6) if i < f.wins else Color(0.1, 0.1, 0.13, 0.8))
		if side == 0:
			var p: Player = duel.play.main.player
			draw_rect(Rect2(x - 2, 28 * u - 2, long * 0.55 + 4, 4 * u + 4), Color(0, 0, 0, 0.8))
			draw_rect(Rect2(x, 28 * u, long * 0.55 * clampf(p.mana / p.max_mana, 0.0, 1.0), 4 * u), Color(0.29, 0.39, 0.78))
			var full := f.power >= 100.0
			draw_rect(Rect2(x - 2, 35 * u - 2, long * 0.55 + 4, 3 * u + 4), Color(0, 0, 0, 0.8))
			draw_rect(Rect2(x, 35 * u, long * 0.55 * f.power / 100.0, 3 * u), Color(0.9, 1.0, 1.0) if full and int(duel.clock * 6.0) % 2 == 0 else Color(0.22, 0.72, 0.78))
	_text("KILGORE", Vector2(W * 0.04 + long * 0.6, 37 * u), int(9 * u), Color(0.86, 0.76, 0.44))
	var nome := Loc.t("PIOGGIA")
	var largo := ThemeDB.fallback_font.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, int(9 * u)).x
	_text(nome, Vector2(W * 0.96 - largo, 37 * u), int(9 * u), Color(0.86, 0.76, 0.44))
	var fila := duel.clock - duel.rival.chain_at
	if duel.rival.chain >= 2 and fila < 1.2 and duel.state != "intro":
		_text("%d HITS" % duel.rival.chain, Vector2(W * 0.04, 62 * u), int((13.0 + 5.0 * maxf(0.0, 1.0 - fila * 8.0)) * u), Color(1.0, 0.86, 0.35, clampf((1.2 - fila) * 4.0, 0.0, 1.0)))
	var fade := clampf(14.0 - duel.shown_t, 0.0, 1.0)
	if fade <= 0.0:
		return
	var m: Node = duel.play.main
	var pad: bool = m.use_pad
	var key := func(a: String) -> String: return Keybinds.pad_text(a) if pad else Keybinds.key_text(a)
	# da tastiera la barra spaziatrice salta: il pugno e' il clic o J
	var punch: String = key.call("attack") if pad else "CLIC/J"
	var col := Color(0.75, 0.72, 0.65, fade)
	_text("%s PUGNO   %s CALCIO   %s PARATA   %s %s MAGIE   %s CRONOTONE" % [punch, key.call("heavy"), key.call("parry"),
			key.call("spell1"), key.call("spell2"), key.call("summon")], Vector2(W * 0.5, size.y - 20 * u), int(9 * u), col, 1)
	_text("GIU+PUGNO montante   AVANTI+CALCIO scivolata   in aria GIU+CALCIO schianto   PUGNO+CALCIO presa   PARATA all'ultimo istante",
			Vector2(W * 0.5, size.y - 8 * u), int(8 * u), col, 1)
