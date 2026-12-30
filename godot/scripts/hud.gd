class_name Hud
extends Control
## Interfaccia in pixel art: font a pixel 5x7, cornici smussate con rivetti, barre a segmenti.

var main
var font: Font = Game.font()
var shown_hp := 100.0

const OUTLINE := Color(0.03, 0.0, 0.05, 1.0)
const GOLD := Color(0.72, 0.54, 0.18)
const GOLD_D := Color(0.38, 0.27, 0.09)
const GOLD_L := Color(0.95, 0.8, 0.4)


var _gia := {}      # testi gia' tradotti in questo fotogramma
var registro: Array = []      # solo nella prova dei menu: lista di {"t", "r"} (testi) e {"f"} (cornici) del fotogramma
func _process(dt: float) -> void:
	if main != null and main.player != null:
		shown_hp = move_toward(shown_hp, main.player.hp, 60.0 * dt)
	if main != null:
		_logo_giro()
	queue_redraw()


func _k(k: String, p: String) -> String:
	var r := Loc.t(p if main.use_pad else k)
	_gia[r] = true
	return r


# ---------------------------------------------------------------- testo
func _fs(sz: int) -> int:
	return 9 if sz <= 11 else (18 if sz <= 19 else 27)


func _txt(s: String, pos: Vector2, c: Color, sz := 8, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	var t := (s if _gia.has(s) else Loc.t(s)).to_upper()      # le righe di _wrap e _k sono gia' tradotte: Loc.t non e' idempotente (MODIFICA -> MODIFICATION -> MODIFICATIONTION)
	var fs := _fs(sz)
	var x := roundf(pos.x)
	var y := roundf(pos.y)
	if w > 0.0 and al != HORIZONTAL_ALIGNMENT_LEFT:
		var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if al == HORIZONTAL_ALIGNMENT_CENTER:
			x += roundf((w - tw) / 2.0)
		else:
			x += roundf(w - tw)
	var p := Vector2(x, y)
	if registro != null:      # prova dei menu (menu_test.gd): dove finisce ogni testo
		var asc := font.get_ascent(fs)
		registro.append({"t": t, "r": Rect2(x, y - asc, font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, font.get_height(fs))})
	for o in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1)]:
		draw_string(font, p + o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, OUTLINE)
	draw_string(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)


## testo che sta in w pixel: se non ci sta si toglie in coda (con un punto se si perdono due o piu' lettere). Le schede e le
## etichette hanno larghezza fissa e in inglese le parole sono piu' lunghe
func _fit(s: String, w: float) -> String:
	var t := Loc.t(s).to_upper()
	if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs(8)).x <= w:
		return t
	var n := t.length()
	while n > 2 and font.get_string_size(t.substr(0, n), HORIZONTAL_ALIGNMENT_LEFT, -1, _fs(8)).x + (6.0 if t.length() - n >= 2 else 0.0) > w:
		n -= 1
	return t.substr(0, n) + ("." if t.length() - n >= 2 else "")


func _wrap(s: String, n: int) -> Array:
	var lines: Array = []
	var localized := Loc.t(s)
	var cur := ""
	for wd in localized.split(" "):
		if cur != "" and (cur + " " + wd).length() > n:
			lines.append(cur)
			cur = wd
		else:
			cur = wd if cur == "" else cur + " " + wd
	if cur != "":
		lines.append(cur)
	for ln: String in lines:
		_gia[ln] = true
	return lines


# ---------------------------------------------------------------- elementi
func _frame(r: Rect2, hot := true, dark := 0.96) -> void:
	if registro != null:
		registro.append({"f": r})
	var x := int(r.position.x)
	var y := int(r.position.y)
	var w := int(r.size.x)
	var h := int(r.size.y)
	var gold := GOLD if hot else GOLD_D
	draw_rect(Rect2(x + 2, y + 2, w, h), Color(0, 0, 0, 0.45))                    # ombra
	draw_rect(Rect2(x + 1, y + 1, w - 2, h - 2), Color(0.05, 0.032, 0.085, dark))   # fondo
	if h >= 40:      # i pannelli grandi hanno il lume in alto, che sfuma liscio verso il basso
		_sfuma(Rect2(x + 2, y + 2, w - 4, mini(42, h - 6)), Color(0.30, 0.20, 0.42, 0.2 * dark), Color(0.30, 0.20, 0.42, 0.0))
	draw_rect(Rect2(x + 1, y, w - 2, 1), OUTLINE)                                   # contorno con angoli smussati
	draw_rect(Rect2(x + 1, y + h - 1, w - 2, 1), OUTLINE)
	draw_rect(Rect2(x, y + 1, 1, h - 2), OUTLINE)
	draw_rect(Rect2(x + w - 1, y + 1, 1, h - 2), OUTLINE)
	draw_rect(Rect2(x + 2, y + 1, w - 4, 1), gold)                                  # filo d'oro
	draw_rect(Rect2(x + 2, y + h - 2, w - 4, 1), gold.darkened(0.4))
	draw_rect(Rect2(x + 1, y + 2, 1, h - 4), gold)
	draw_rect(Rect2(x + w - 2, y + 2, 1, h - 4), gold.darkened(0.4))
	draw_rect(Rect2(x + 3, y + 2, w - 6, 1), Color(1, 1, 1, 0.07))                  # luce interna
	if h < 40:
		for c in [Vector2(x + 3, y + 3), Vector2(x + w - 5, y + 3), Vector2(x + 3, y + h - 5), Vector2(x + w - 5, y + h - 5)]:
			draw_rect(Rect2(c.x, c.y, 2, 2), gold if hot else gold.darkened(0.2))       # rivetti
			draw_rect(Rect2(c.x, c.y, 1, 1), GOLD_L if hot else gold)
		return
	var alto := GOLD_L if hot else gold
	for sx in [0, 1]:      # squadrette di metallo agli angoli
		for sy in [0, 1]:
			var ox := x + 1 if sx == 0 else x + w - 2
			var oy := y + 1 if sy == 0 else y + h - 2
			var dx := 1 if sx == 0 else -1
			var dy := 1 if sy == 0 else -1
			for k in 9:
				draw_rect(Rect2(ox + dx * k, oy + dy, 1, 1), alto if k < 7 else gold)
				draw_rect(Rect2(ox + dx, oy + dy * k, 1, 1), alto if k < 7 else gold)
			for k in 3:
				draw_rect(Rect2(ox + dx * (3 + k), oy + dy * 3, 1, 1), gold.darkened(0.25))
				draw_rect(Rect2(ox + dx * 3, oy + dy * (3 + k), 1, 1), gold.darkened(0.25))


## una fascia che sfuma liscia da un colore all'altro, dall'alto in basso oppure da sinistra a destra (25 dic: niente retino a puntini)
func _sfuma(r: Rect2, da: Color, verso: Color, di_lato := false) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
			PackedColorArray([da, verso, verso, da] if di_lato else [da, da, verso, verso]))


## un chiarore tondo e morbido, bianco: il colore lo da' chi lo disegna
static var _alone_tex: GradientTexture2D


static func _alone() -> GradientTexture2D:
	if _alone_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color(1, 1, 1, 0))
		_alone_tex = GradientTexture2D.new()
		_alone_tex.gradient = g
		_alone_tex.fill = GradientTexture2D.FILL_RADIAL
		_alone_tex.fill_from = Vector2(0.5, 0.5)
		_alone_tex.fill_to = Vector2(1.0, 0.5)
		_alone_tex.width = 256
		_alone_tex.height = 256
	return _alone_tex


## fondo delle schermate a tutto campo: buio, con un'ombra che sfuma sui bordi
func _velo(a := 0.86) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.0, 0.03, a))
	_sfuma(Rect2(0, 0, size.x, 30), Color(0, 0, 0, 0.4), Color(0, 0, 0, 0))
	_sfuma(Rect2(0, size.y - 30, size.x, 30), Color(0, 0, 0, 0), Color(0, 0, 0, 0.4))


## rombo di tre o cinque pixel, l'ornamento delle righe
func _rombo(x: float, y: float, c: Color, r := 2) -> void:
	for k in range(-r, r + 1):
		var l := r - absi(k)
		draw_rect(Rect2(x - l, y + k, l * 2 + 1, 1), c)


## titolo di una schermata, in grande, coi fregi ai lati; y = riga di base
func _titolo(s: String, r: Rect2, y := 25.0) -> void:
	var t := Loc.t(s).to_upper()
	var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var by := r.position.y + y
	_gia[t] = true
	_txt(t, Vector2(r.position.x, by), Color(1, 0.8, 0.4), 18, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	var c := r.position.x + roundf(r.size.x * 0.5)
	var dentro := roundf(tw * 0.5) + 10.0
	var fuori := r.size.x * 0.5 - 14.0
	if fuori - dentro < 12.0:
		return
	for lato in [-1.0, 1.0]:
		var a: float = c + float(lato) * dentro
		var b: float = c + float(lato) * fuori
		draw_rect(Rect2(minf(a, b), by - 6, absf(b - a), 1), GOLD_D)
		draw_rect(Rect2(minf(a, b), by - 5, absf(b - a), 1), Color(0, 0, 0, 0.5))
		_rombo(a, by - 6, GOLD_L)
		_rombo(b, by - 6, GOLD_D, 1)


## intestazione di un gruppo, col filo che arriva in fondo
func _sezione(s: String, x: float, y: float, w: float, c := GOLD_L) -> void:
	var t := Loc.t(s).to_upper()
	_gia[t] = true
	_txt(t, Vector2(x, y), c)
	var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	if w - tw > 12.0:
		draw_rect(Rect2(x + tw + 5, y - 4, w - tw - 5, 1), GOLD_D)
		_rombo(x + tw + 5, y - 4, GOLD_D, 1)


## la riga scelta: una fascia ambrata che sfuma verso destra, con la tacca d'oro a sinistra
func _scelta(r: Rect2, viva := true) -> void:
	var c := Color(0.42, 0.25, 0.07) if viva else Color(0.2, 0.15, 0.2)
	var pieno := roundf(r.size.x * 0.55)
	draw_rect(Rect2(r.position, Vector2(pieno, r.size.y)), Color(c, 0.85))
	var resto := r.size.x - pieno
	_sfuma(Rect2(r.position.x + pieno, r.position.y, resto, r.size.y), Color(c, 0.85), Color(c, 0.0), true)
	draw_rect(Rect2(r.position, Vector2(2, r.size.y)), GOLD_L if viva else GOLD_D)


## un tasto disegnato come un tasto; ritorna la larghezza
func _tasto(k: String, x: float, y: float) -> float:
	var tw := font.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	var w := maxf(tw + 7.0, 11.0)
	draw_rect(Rect2(x + 1, y - 10, w - 2, 14), OUTLINE)      # angoli smussati di un pixel
	draw_rect(Rect2(x, y - 9, w, 12), OUTLINE)
	draw_rect(Rect2(x + 1, y - 9, w - 2, 12), Color(0.34, 0.28, 0.45))
	draw_rect(Rect2(x + 1, y - 9, w - 2, 10), Color(0.2, 0.155, 0.29))
	draw_rect(Rect2(x + 2, y - 9, w - 4, 1), Color(0.46, 0.4, 0.58))
	var px := x + roundf((w - tw + 1.0) * 0.5)
	if registro != null:
		registro.append({"t": k, "r": Rect2(px, y - 9, tw, 11)})
	draw_string(font, Vector2(px, y - 1), k, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 0.95, 0.8))      # senza contorno: sul tasto impasta le lettere
	return w


## riga di comandi: coppie [tasto da tastiera, tasto del pad, che cosa fa]; tasto vuoto = la voce non c'e' su quel dispositivo
func _tasti(voci: Array, y: float, x0 := 0.0, w := -1.0) -> void:
	var largo := size.x if w < 0.0 else w
	var pezzi: Array = []
	var tot := 0.0
	for v: Array in voci:
		var k := Loc.t(str(v[1] if main.use_pad else v[0])).to_upper()
		if k == "":
			continue
		var t := Loc.t(str(v[2])).to_upper()
		var kw := maxf(font.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x + 7.0, 11.0)
		var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		pezzi.append([k, t, kw, tw])
		tot += kw + 3.0 + tw
	var spazio := clampf((largo - 12.0 - tot) / maxf(1.0, pezzi.size() - 1.0), 3.0, 12.0)
	var x := roundf(x0 + (largo - tot - spazio * (pezzi.size() - 1)) * 0.5)
	for p: Array in pezzi:
		_tasto(p[0], x, y)
		_gia[p[1]] = true
		_txt(p[1], Vector2(x + p[2] + 3.0, y - 1), Color(0.66, 0.64, 0.78))
		x += roundf(p[2] + 3.0 + p[3] + spazio)


## nicchia con un chiarore dietro a un ritratto o a un oggetto
func _nicchia(r: Rect2, luce := Color(0.34, 0.26, 0.46)) -> void:
	draw_rect(r.grow(1), OUTLINE)
	draw_rect(r, Color(0.085, 0.06, 0.12))
	draw_texture_rect(_alone(), r, false, Color(luce, 0.5))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), Color(1, 1, 1, 0.08))
	draw_rect(r, GOLD_D, false, 1.0)


## valore a tacche (0..1), per confrontare a colpo d'occhio
func _tacche(x: float, y: float, frac: float, c: Color, n := 10) -> void:
	var pieni := clampi(int(ceilf(clampf(frac, 0.0, 1.0) * n)), 0, n)
	for i in n:
		draw_rect(Rect2(x + i * 5, y - 6, 4, 6), OUTLINE)
		draw_rect(Rect2(x + i * 5, y - 6, 3, 5), c if i < pieni else Color(0.13, 0.1, 0.18))
		if i < pieni:
			draw_rect(Rect2(x + i * 5, y - 6, 3, 1), c.lightened(0.4))


func _mat_tex(id: String) -> Texture2D:
	return Game.tex("mat_" + id) if id in ["pelle", "carne", "osso"] else Game.tex("res_" + id)


func _panel(r: Rect2) -> void:
	_frame(r, true, 0.97)


func _bar(pos: Vector2, w: float, h: float, frac: float, col: Color, ghost := -1.0) -> void:
	var x := int(pos.x)
	var y := int(pos.y)
	var wi := int(w)
	var hi := int(h)
	draw_rect(Rect2(x - 1, y - 1, wi + 2, hi + 2), OUTLINE)
	draw_rect(Rect2(x, y, wi, hi), Color(0.1, 0.05, 0.09))
	if ghost > frac:
		draw_rect(Rect2(x, y, int(wi * clampf(ghost, 0.0, 1.0)), hi), Color(0.8, 0.6, 0.22))
	var fw := int(round(wi * clampf(frac, 0.0, 1.0)))
	if fw > 0:
		draw_rect(Rect2(x, y, fw, hi), col)
		draw_rect(Rect2(x, y, fw, 1), col.lightened(0.45))
		if hi > 3:
			draw_rect(Rect2(x, y + hi - 1, fw, 1), col.darkened(0.35))
	for sx in range(x + 8, x + wi, 8):                                                # tacche a segmenti
		draw_rect(Rect2(sx, y, 1, hi), Color(0, 0, 0, 0.35))


## dove cade sullo schermo un punto del mondo (pixel del 2D): nel 3D si tiene conto della quota del terreno, altrimenti
## mirino e rombi scivolano su e giu' sui pendii; "lift" e' l'altezza sopra il suolo in unita' del mondo
func _proietta(wp: Vector2, lift := 0.0) -> Vector2:
	var sk = main.skin
	if sk is W3DSkin and (sk as W3DSkin).cam != null and (sk as W3DSkin).vp != null and main.area == "world":
		var s3: W3DSkin = sk
		var q := wp / float(Game.TS)
		var p3 := Vector3(q.x, s3.elev_at(q.x, q.y) + lift, q.y)
		if not s3.cam.is_position_behind(p3):
			return s3.cam.unproject_position(p3) * Vector2(size.x / s3.vp.size.x, size.y / s3.vp.size.y)
	return get_viewport().get_canvas_transform() * wp - position


## un punto del mondo 3D -> schermo dell'HUD; INF se sta dietro la camera
func _proietta3(s3: W3DSkin, p3: Vector3) -> Vector2:
	if s3.cam.is_position_behind(p3):
		return Vector2.INF
	return s3.cam.unproject_position(p3) * Vector2(size.x / s3.vp.size.x, size.y / s3.vp.size.y)


func _crosshair(p: Player) -> void:
	if main.skin is W3DSkin and (main.skin as W3DSkin).vr_tavolo:
		return      # in VR il mirino sta sul terreno (vr_segnali.gd)
	var cp: Vector2 = get_viewport().get_canvas_transform() * p.aim_world - position
	var s3 := main.skin as W3DSkin
	if s3 != null and s3.cam != null and s3.vp != null:
		if p.lock != null and is_instance_valid(p.lock):      # agganciato: il mirino sta addosso al nemico, com'e' disegnato in 3D
			cp = _proietta3(s3, s3.punto_nemico(p.lock))
		elif s3.tilt_i > 0:      # camera inclinata: la vista 2D non corrisponde piu' (stessa altezza di mouse_aim)
			var q := p.aim_world / float(Game.TS)
			cp = _proietta3(s3, Vector3(q.x, s3.elev_at(s3.pos.x, s3.pos.y) + 0.7, q.y))
		if cp == Vector2.INF:
			return
	if p.lock != null and is_instance_valid(p.lock):   # nemico agganciato: parentesi rosse attorno
		var lc: Vector2 = cp if s3 != null else _proietta(p.lock.position, 0.5)
		var r := 11.0 + p.lock.radius * 0.6 + sin(Time.get_ticks_msec() / 120.0)
		var lcol := Color(1.0, 0.3, 0.25)
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				var c := lc + Vector2(sx, sy) * r
				draw_line(c, c - Vector2(sx * 4, 0), Color(0, 0, 0, 0.8), 3.0)
				draw_line(c, c - Vector2(0, sy * 4), Color(0, 0, 0, 0.8), 3.0)
				draw_line(c, c - Vector2(sx * 4, 0), lcol, 1.0)
				draw_line(c, c - Vector2(0, sy * 4), lcol, 1.0)
		_lock_level(p, Vector2(cp.x, lc.y + r))
	if cp.x < -10.0 or cp.x > size.x + 10.0 or cp.y < -10.0 or cp.y > size.y + 10.0:
		return
	var col := Color(1.0, 0.82, 0.42, 0.95)
	var shadow := Color(0.03, 0.01, 0.04, 0.9)
	draw_arc(cp, 5.0, 0.0, TAU, 16, shadow, 3.0)
	draw_arc(cp, 5.0, 0.0, TAU, 16, col, 1.0)
	draw_line(cp + Vector2(-9, 0), cp + Vector2(-3, 0), shadow, 3.0)
	draw_line(cp + Vector2(3, 0), cp + Vector2(9, 0), shadow, 3.0)
	draw_line(cp + Vector2(0, -9), cp + Vector2(0, -3), shadow, 3.0)
	draw_line(cp + Vector2(0, 3), cp + Vector2(0, 9), shadow, 3.0)
	draw_line(cp + Vector2(-9, 0), cp + Vector2(-3, 0), col, 1.0)
	draw_line(cp + Vector2(3, 0), cp + Vector2(9, 0), col, 1.0)
	draw_line(cp + Vector2(0, -9), cp + Vector2(0, -3), col, 1.0)
	draw_line(cp + Vector2(0, 3), cp + Vector2(0, 9), col, 1.0)


func _fpv_crosshair(p: Player, sk: W3DSkin) -> void:
	var center := size * 0.5
	var color := Color(0.55, 1.0, 0.78) if p.lock != null and is_instance_valid(p.lock) else Color(1.0, 0.82, 0.42, 0.95)
	var shadow := Color(0.03, 0.01, 0.04, 0.9)
	draw_arc(center, 5.0, 0.0, TAU, 16, shadow, 3.0)
	draw_arc(center, 5.0, 0.0, TAU, 16, color, 1.0)
	for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_line(center + direction * 7.0, center + direction * 11.0, shadow, 3.0)
		draw_line(center + direction * 7.0, center + direction * 11.0, color, 1.0)
	if p.lock == null or not is_instance_valid(p.lock) or p.lock.dying or sk.cam == null:
		return
	var target_pos: Vector2 = p.lock.position / Game.TS
	var target_world := Vector3(target_pos.x, sk.elev_at(target_pos.x, target_pos.y) + 0.9, target_pos.y)
	if sk.cam.is_position_behind(target_world):
		return
	var marker: Vector2 = sk.cam.unproject_position(target_world) * Vector2(size.x / sk.vp.size.x, size.y / sk.vp.size.y)
	var radius := 10.0 + p.lock.radius / Game.TS * 0.6
	var lock_color := Color(1.0, 0.3, 0.25)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var corner := marker + Vector2(sx, sy) * radius
			draw_line(corner, corner - Vector2(sx * 4.0, 0.0), shadow, 3.0)
			draw_line(corner, corner - Vector2(0.0, sy * 4.0), shadow, 3.0)
			draw_line(corner, corner - Vector2(sx * 4.0, 0.0), lock_color, 1.0)
			draw_line(corner, corner - Vector2(0.0, sy * 4.0), lock_color, 1.0)
	_lock_level(p, Vector2(size.x * 0.5, marker.y + radius))


func _fpv_weapon(p: Player) -> void:
	if p.wspr == null or p.wspr.texture == null:
		return
	var weapon_texture: Texture2D = p.wspr.texture
	var family := str(p.weapon()["f"])
	var ranged: bool = bool(Rpg.FAM[family]["ranged"])
	var angle := 0.18
	var horizontal_offset := 0.0
	var vertical_offset := 0.0
	if ranged and p.atk_t > 0.0 and p.atk_dur > 0.0:
		var progress := clampf(1.0 - p.atk_t / p.atk_dur, 0.0, 1.0)
		angle -= 0.35 * sin(progress * PI)
		vertical_offset = 4.0 * sin(progress * PI)
	elif not ranged and p.heavy_t > 0.0:
		angle = -0.9
	elif not ranged and p.atk_t > 0.0 and p.atk_dur > 0.0:
		var progress := clampf(1.0 - p.atk_t / p.atk_dur, 0.0, 1.0)
		angle = lerpf(-1.3, 2.0, progress)
		horizontal_offset = 5.0 * sin(progress * PI)
	var scale_factor := 3.0
	var origin := Vector2(size.x * 0.82 + horizontal_offset, size.y + 3.0 - vertical_offset)
	draw_set_transform(origin, angle, Vector2(scale_factor, scale_factor))
	draw_rect(Rect2(-3.0, -11.0, 6.0, 18.0), Color(0.24, 0.12, 0.09))
	draw_rect(Rect2(-2.0, -12.0, 4.0, 14.0), Color(0.68, 0.39, 0.25))
	draw_rect(Rect2(-3.0, -18.0, 6.0, 7.0), Color(0.78, 0.52, 0.34))
	draw_texture(weapon_texture, Vector2(-weapon_texture.get_width() * 0.5, -weapon_texture.get_height()))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if ranged and p.atk_t > 0.0:
		var flash := Vector2(size.x * 0.82 + horizontal_offset, size.y - weapon_texture.get_height() * scale_factor - 2.0 - vertical_offset)
		draw_circle(flash, 4.0, Color(1.0, 0.78, 0.3, 0.85))
		draw_circle(flash, 2.0, Color(1.0, 0.98, 0.72, 0.95))


# ---------------------------------------------------------------- stili dell'interfaccia (IMPOSTAZIONI)
## 0 compatta: tutto sempre; 1 a comparsa: ogni pezzo solo quando serve (fermandosi un attimo torna tutto);
## 2 minima: anello ai piedi dell'eroe e bussola
var _show := {"bars": true, "obj": true, "map": true, "clock": true, "equip": true, "souls": true}
var _fight_t := 0.0
var _still_t := 0.0
var _last_pos := Vector2.ZERO
var _last_hp := 0.0
var _souls_seen := -1
var _souls_t := 0.0
var _sky_sig := ""
var _sky_t := 0.0


func _hud_style() -> int:
	return int(main.settings.get("hud", 0))


func _hud_state(p: Player) -> void:
	var dt := get_process_delta_time()
	_still_t = _still_t + dt if p.position.distance_to(_last_pos) < 0.5 else 0.0
	_last_pos = p.position
	_fight_t = maxf(0.0, _fight_t - dt)
	if p.hp < _last_hp - 0.5 or (main.boss != null and main.boss.awake):
		_fight_t = 4.0
	_last_hp = p.hp
	for e in main.enemies:
		if is_instance_valid(e) and not e.dying and e.position.distance_to(p.position) < 130.0:
			_fight_t = 4.0
			break
	if p.souls != _souls_seen:
		if _souls_seen >= 0:
			_souls_t = 4.0
		_souls_seen = p.souls
	_souls_t = maxf(0.0, _souls_t - dt)
	var sig: String = str(main.day_name()) + str(main.weather)
	if sig != _sky_sig:
		_sky_sig = sig
		_sky_t = 5.0
	_sky_t = maxf(0.0, _sky_t - dt)
	var style := _hud_style()
	var fight := _fight_t > 0.0
	var idle := _still_t > 2.5 and not fight
	var hurt: bool = p.hp < p.max_hp - 0.5 or p.st < p.max_st - 0.5 or p.mana < p.max_mana - 0.5
	_show = {"bars": style == 0 or (style == 1 and (fight or hurt or idle)),
		"obj": style == 0 or _obj_t > 7.0 or idle,
		"map": style == 0 or (style == 1 and not fight),
		"clock": style == 0 or (style == 1 and (idle or _sky_t > 0.0)),
		"equip": style == 0 or (style == 1 and (fight or idle)) or _eq_t > 0.0,
		"souls": style == 0 or _souls_t > 0.0 or idle}


func _top_bars(p: Player) -> void:
	# HUD COMPATTO: barre sottili, fiale e livello sulla riga della vita
	var hw: float = min(78.0, 24.0 + p.max_hp * 0.25)
	var sw: float = min(68.0, 20.0 + p.max_st * 0.25)
	var msw: float = min(60.0, 18.0 + p.max_mana * 0.21)
	_bar(Vector2(5, 5), hw, 4, p.hp / p.max_hp, Color(0.78, 0.1, 0.16), shown_hp / p.max_hp)
	_bar(Vector2(5, 11), sw, 2, p.st / p.max_st, Color(0.3, 0.75, 0.38))
	_bar(Vector2(5, 15), msw, 2, p.mana / p.max_mana, Color(0.3, 0.5, 0.98))
	_bar(Vector2(5, 19), 36, 2, p.focus / 100.0, Color(0.72, 0.42, 0.98))
	var cr_full: bool = p.chrono >= Chrono.COST
	if Story.has_chrono(main):
		_bar(Vector2(43, 19), 30, 2, p.chrono / Chrono.MAX_E, Color(0.4, 1.0, 1.0) if cr_full else Color(0.25, 0.55, 0.7))
	var fx := 5.0 + hw + 5.0
	draw_texture_rect(Game.tex("flask"), Rect2(fx, 2, 9, 9), false, Color(1, 1, 1, 0.95))
	_txt("%d" % p.flasks, Vector2(fx + 11, 10), Color(1, 0.82, 0.4))
	_txt("LV %d" % p.lv, Vector2(fx + 23, 10), Color(0.85, 0.82, 0.95))
	var nx := fx + 56.0
	if not p.veh.is_empty():
		_bar(Vector2(77, 19), 30, 2, float(p.veh["hp"]) / float(p.veh["max"]), Color(1.0, 0.6, 0.25))
		_txt("%s %ds" % [str(Chrono.JACKPOT[p.veh["id"]]["n"]), int(ceil(float(p.veh["t"])))], Vector2(111, 22), Color(1.0, 0.8, 0.5))
	elif cr_full and Story.has_chrono(main) and main.state == "play":
		_txt("%s: EVOCA" % _k(Keybinds.key_text("summon"), Keybinds.pad_text("summon")), Vector2(77, 22), Color(0.5, 1.0, 1.0))
	if not main.run_mode and p.souls >= Upgrades.cost(p.lv) and main.state == "play" and main.area != "":
		_txt("PRONTO AL FALO'", Vector2(nx, 10), Color(0.62, 1.0, 0.86))


## interfaccia minima: archi di vita, fiato e mana ai piedi dell'eroe, bordi rossi se si sta male, bussola in alto
func _minimal(p: Player) -> void:
	var low := 1.0 - clampf(p.hp / (p.max_hp * 0.35), 0.0, 1.0)
	if low > 0.0:
		var beat := 0.8 + 0.2 * sin(Time.get_ticks_msec() / 200.0)
		for i in 14:
			draw_rect(Rect2(Vector2.ONE * i * 3.0, size - Vector2.ONE * i * 6.0), Color(0.55, 0.0, 0.0, 0.55 * low * beat * (1.0 - i / 14.0)), false, 3.0)
	var in_vr: bool = main.skin is W3DSkin and (main.skin as W3DSkin).vr_tavolo      # gli archi li disegna vr_segnali.gd ai piedi dell'eroe
	var at: Vector2 = get_viewport().get_canvas_transform() * p.position - position + Vector2(0, 2)
	var rows := [[p.hp / p.max_hp, Color(0.85, 0.14, 0.18), 15.0, 3.0], [p.st / p.max_st, Color(0.3, 0.8, 0.4), 19.0, 1.5],
		[p.mana / p.max_mana, Color(0.35, 0.55, 1.0), 22.0, 1.5]]
	for row: Array in rows:
		var k := clampf(float(row[0]), 0.0, 1.0)
		if k > 0.995 or in_vr:
			continue
		var a0 := PI * 0.15
		var a1 := PI * 0.85
		draw_arc(at, float(row[2]), a0, a1, 24, Color(0, 0, 0, 0.65), float(row[3]) + 2.0)
		if k > 0.0:
			draw_arc(at, float(row[2]), a1 - (a1 - a0) * k, a1, 24, row[1], float(row[3]))
	if p.hp < p.max_hp - 0.5:
		_txt("%d" % p.flasks, at + Vector2(24, 12), Color(1, 0.82, 0.4))
	if main.skin is W3DSkin and (main.skin as W3DSkin).fpv:
		return      # in prima persona bastano le frecce sul bordo
	var mid := size.x * 0.5
	draw_line(Vector2(mid - 70, 13), Vector2(mid + 70, 13), Color(0.8, 0.75, 0.62, 0.55), 1.0)
	for mark: Array in [["O", -35.0], ["N", 0.0], ["E", 35.0]]:
		_txt(str(mark[0]), Vector2(mid + float(mark[1]) - 3.0, 9), Color(0.85, 0.85, 0.9, 0.8))
	for tg in main.obj_targets().slice(0, 3):
		var d: Vector2 = Percorso.verso(main, tg["p"] as Vector2) - p.position
		var x := mid + atan2(d.x, -d.y) / PI * 70.0
		var dia := PackedVector2Array([Vector2(x, 9), Vector2(x + 4, 13), Vector2(x, 17), Vector2(x - 4, 13)])
		draw_colored_polygon(dia, tg["c"] as Color)


# ---------------------------------------------------------------- schermata principale
const Tutorial = preload("res://scripts/tutorial.gd")


func _draw() -> void:
	_gia.clear()
	if registro != null:
		registro.clear()
	_draw_base()
	if main != null and main.player != null:
		Tutorial.draw(self)


func _draw_base() -> void:
	if main != null and main.state == "play" and main.side_road != null and main.side_road.play != null and main.side_road.play.casellante != null and main.side_road.play.casellante.locked():
		if main.side_road.play.casellante.derby != null:
			_derby_extra(main.side_road.play.casellante.derby)
		return      # la trasformazione del Casellante: niente interfaccia
	if main != null and main.ufo != null and main.state == "play" and not main.ufo is ClimbTower:
		return      # in volo c'e' solo l'interfaccia dell'ufo (la scalata usa quella del gioco)
	if main == null or main.player == null:
		return
	if main.state == "loading":
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.0, 0.04, 1.0))
		var mid := roundf(size.y * 0.5)
		if main.loading_title:
			_txt("FASE %d" % (main.phase + 1), Vector2(0, mid - 26), Color(0.55, 0.55, 0.68), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		if main.loading_title:
			_txt(main.PHASE_TITLES[main.phase], Vector2(0, mid), Color(0.95, 0.72, 0.3), 18, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		_txt("CARICAMENTO...", Vector2(0, size.y - 22), Color(0.8, 0.78, 0.92), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		return
	if main.state == "story":
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.0, 0.04, 0.96))
		_logo(16.0)
		var sy := 85.0
		for ln in main.STORY:
			_txt(ln, Vector2(0, sy), Color(0.88, 0.84, 0.95), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
			sy += 12.0
		_txt("PREMI UN TASTO PER INIZIARE", Vector2(0, size.y - 19), Color(1, 0.85, 0.5), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		return
	if main.state == "alba":
		_alba()
		return
	if main.state == "results" and NightDebt.active:
		_fine_debito()
		return
	if main.state == "results":
		var rr: Dictionary = main.run_result
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.0, 0.04, 0.97))
		_txt("LA VALLE E' LIBERA" if rr["win"] else "GAME OVER", Vector2(0, 60), Color(0.95, 0.72, 0.3) if rr["win"] else Color(0.85, 0.15, 0.2), 22, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		var tt := int(rr["t"])
		var ys := 96.0
		for ln in ["TEMPO  %d:%02d" % [tt / 60, tt % 60], "LIVELLO  %d" % int(rr["lv"]), "NEMICI UCCISI  %d" % int(rr["kills"]), "CUSTODI SCONFITTI  %d" % int(rr["stage"]), "ISTANTI RACCOLTI  %d" % int(rr["souls"])]:
			_txt(ln, Vector2(0, ys), Color(0.88, 0.84, 0.95), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
			ys += 14.0
		_txt("CENERI GUADAGNATE  +%d" % int(rr["ceneri"]), Vector2(0, ys + 8), Color(1, 0.8, 0.4), 12, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		_txt("PREMI UN TASTO", Vector2(0, size.y - 24), Color(0.7, 0.68, 0.8), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		return
	if main.state == "title":
		_title()
		return
	if (main.state == "options" or main.state == "controls" or main.state == "remap") and main.in_title_menu:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.0, 0.04, 0.0 if Titolo.viva != null else 1.0))
		if main.state == "options":
			_options()
		elif main.state == "remap":
			_remap()
		else:
			_controls()
		return
	var p: Player = main.player
	if main.state in SCHERMATE:      # le schermate a tutto campo non hanno dietro le barre di gioco
		if registro != null:
			registro.append({"base": true})
		_schermata(p)
		return
	_hud_state(p)
	if _show["bars"]:
		_top_bars(p)
	if main.run_mode:
		_bar(Vector2(7, 53), 100, 3, clampf(float(p.souls) / float(main.run_need(p.lv)), 0.0, 1.0), Color(0.55, 1.0, 0.85))
		var tm := int(main.run_t)
		_txt("%d:%02d" % [tm / 60, tm % 60], Vector2(0, 10), Color(0.95, 0.85, 0.6), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if main.cycle > 0:
		_txt("CICLO %d" % (main.cycle + 1), Vector2(5, 31), Color(1, 0.62, 0.3))
	if Chrono.era() > 0:
		_txt("ERA: " + Chrono.era_name(), Vector2(5, 40 if main.cycle > 0 else 31), Color(0.95, 0.8, 0.5))
	# obiettivo: intero per qualche secondo quando cambia, poi una riga sola e attenuata
	var obj: String = main.objective()
	var obj_key := obj.substr(0, mini(obj.find("("), 28) if obj.find("(") > 0 else 28)
	if obj_key != _obj_last:
		_obj_last = obj_key
		_obj_t = 12.0
	_obj_t = maxf(0.0, _obj_t - get_process_delta_time())
	var oa := 1.0 if _obj_t > 0.0 else 0.5
	var oy := (24.0 if _hud_style() == 0 else 20.0) + (9.0 if main.cycle > 0 else 0.0) + (9.0 if Chrono.era() > 0 else 0.0)
	var olines: Array = _wrap(obj, 52)
	if _obj_t <= 0.0 and olines.size() > 1 and not Missions.guided(main):      # le tappe guidate restano intere
		olines = [str(olines[0]) + "..."]
	if main.boss != null and main.boss.awake and str(main.area) != CosaBoss.AREA:      # nome e barra del boss stanno al centro in alto: l'obiettivo si accorcia a una riga a sinistra
		olines = _wrap(obj, 28)
		if olines.size() > 1:
			olines = [str(olines[0]) + "..."]
	if main.ufo is ClimbTower and (main.ufo as ClimbTower).rules.boss.active():      # in vetta li' in alto stanno i suggerimenti del duello
		olines = []
	for ln in (olines if _show["obj"] else []):
		if _hud_style() == 0:
			_txt(ln, Vector2(5, oy + 7.0), Color(0.95, 0.8, 0.45, oa))
		else:      # a comparsa e minima: in alto al centro (sotto la bussola)
			_txt(ln, Vector2(0, oy + 7.0), Color(0.95, 0.8, 0.45), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		oy += 9.0
	if main.side_scroll_active and main.side_scroll_mode == "temporal_clearing":
		var ufo_bar_x := size.x * 0.5 - 55.0
		_txt("DANNI UFO  %d%%" % int(main.ufo_damage_frac() * 100.0), Vector2(ufo_bar_x, 69), Color(0.72, 0.9, 1.0), 8)
		_bar(Vector2(ufo_bar_x, 73), 110, 4, main.ufo_damage_frac(), Color(0.28, 0.8, 1.0))
		if not main.side_scroll_temporal_shots.is_empty():
			_txt("PROIETTILE IN VOLO", Vector2(0, size.y - 20), Color(1.0, 0.78, 0.42), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		elif main.side_scroll_weapon_t > 0.0:
			var weapon_name: String = str(Rpg.FAM[main.side_scroll_weapon_family]["n"]).to_upper()
			_txt("%s  %.0f s" % [weapon_name, ceilf(main.side_scroll_weapon_t)], Vector2(0, size.y - 20), Color(0.42, 1.0, 0.62), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		else:
			_txt("CERCA UN'ARMA TEMPORALE", Vector2(0, size.y - 20), Color(0.88, 0.82, 0.62), 8, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	var ql: Array = main.quest_lines()
	if ql.size() > 0 and _obj_t > 0.0 and _hud_style() == 0 and not (main.boss != null and main.boss.awake):
		var qs: Array = _wrap(str(ql[0]), 52)
		_txt(str(qs[0]), Vector2(5, oy + 9.0), Color(0.7, 0.92, 0.85, oa * 0.9))
		if ql.size() > 1 or qs.size() > 1:
			_txt("...", Vector2(5 + 6.0 * minf(52.0, str(qs[0]).length()), oy + 9.0), Color(0.7, 0.92, 0.85, oa * 0.9))
	if p.zmode > 0:
		_txt("MODALITA ORDA" if p.zmode == 1 else "MODALITA TATTICA", Vector2(0, 20), Color(1.0, 0.6, 0.9) if p.zmode == 1 else Color(0.6, 0.9, 1.0), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	var overlay: bool = main.inv_open or main.state in ["menu", "pick", "travel", "pause", "options", "controls", "remap", "dialog", "craft", "map", "bestiary", "journal", "debug", "mission_test", "demo_end"]
	if not overlay and main.side_road != null:
		_side_extra(main.side_road.play)
	var tower: ClimbTower = main.ufo as ClimbTower if main.ufo is ClimbTower else null
	if not overlay and tower != null:
		_climb_extra(tower)
	if not overlay:
		if _show["equip"]:
			_equip_panel(p)
		_item_line(p)
		_relic_row(p)
		_spirit_row(p)
		_mat_row(p)
		if _show["map"]:
			_minimap()
		if _show["clock"]:
			_clock()
		if _hud_style() == 2 and main.state == "play" and tower == null:
			_minimal(p)
		if tower == null:
			_edge_markers()
		if tower != null:
			pass      # sulla torre non si mira col puntatore
		elif ForgeColpo.senza_mirino(main):
			pass      # davanti ai manometri delle Forge: niente arma ne' mirino
		elif ForgeColpo.solo_mirino(main):
			_fpv_crosshair(p, main.skin as W3DSkin)      # contro il Debito: solo il mirino del rampino
		elif main.state == "play" and main.skin is W3DSkin and (main.skin as W3DSkin).fpv:
			if (main.skin as W3DSkin).fp_temporal_family() == "":      # l'arma temporale si vede in 3D
				_fpv_weapon(p)
			_fpv_crosshair(p, main.skin as W3DSkin)
		elif main.manual_aim() and main.state == "play" and main.side_road == null:
			_crosshair(p)
	if main.chain >= 2:
		_txt("SERIE x%d   ISTANTI x%.1f" % [main.chain, main.chain_mult()], Vector2(0, 78), Color(1, 0.78, 0.3), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		_bar(Vector2(size.x / 2 - 40, 82), 80, 3, clampf(main.chain_t / 4.5, 0.0, 1.0), Color(1, 0.62, 0.2))
	if main.show_fps:
		_txt("%d FPS" % Engine.get_frames_per_second(), Vector2(size.x - 60, size.y - 26), Color(0.7, 1, 0.7))
	# anime
	if _show["souls"]:
		draw_texture(Game.tex("soul"), Vector2(size.x - 50, size.y - 15), Color(1, 1, 1, 0.9))
		_txt("%d" % p.souls, Vector2(size.x - 38, size.y - 6), Color(0.62, 1.0, 0.86))
	if main.msg_t > 0.0 and main.state == "play":
		var ly := 96.0   # sotto l'obiettivo, sopra il personaggio
		for ln in _wrap(main.msg, 54).slice(0, 2):
			_txt(ln, Vector2(0, ly), Color(0.98, 0.88, 0.72), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
			ly += 10.0
	if main.prompt != "" and main.state == "play" and not (main.skin is W3DSkin and (main.skin as W3DSkin).vr_tavolo):
		_txt(main.prompt, Vector2(0, size.y - 68), Color(1, 0.92, 0.6), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		if main.prompt2 != "":
			_txt(main.prompt2, Vector2(0, size.y - 58), Color(0.82, 0.8, 0.92), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if main.boss != null and main.boss.awake:
		var bx := size.x / 2 - 100
		var by := size.y - 20.0 if str(main.area) == CosaBoss.AREA else 50.0      # la Cosa e' alta: la barra sta in basso
		_txt(main.boss.nm, Vector2(0, by - 4.0), Color(1, 0.82, 0.82), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		_bar(Vector2(bx, by), 200, 7, main.boss.hp / main.boss.max_hp, Color(0.7, 0.08, 0.14))
	if registro != null:
		registro.append({"base": true})      # fin qui e' l'interfaccia di gioco, sotto le schermate
	if main.inv_open and main.state == "play":
		_inv(p)
	_schermata(p)


const SCHERMATE := ["menu", "pick", "travel", "pause", "options", "controls", "remap", "craft", "map", "bestiary", "journal"]


func _schermata(p: Player) -> void:
	match main.state:
		"map":
			_map()
		"bestiary":
			_bestiary()
		"journal":
			Journal.disegna(self)
		"craft":
			_craft(p)
		"dialog":
			_dialog()
		"dying":
			var a: float = clamp((2.6 - main.death_t) / 1.2, 0.0, 1.0)
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0, 0.01, 0.78 * a))
			_txt("GAME OVER", Vector2(0, 142), Color(0.85, 0.12, 0.16, a), 26, HORIZONTAL_ALIGNMENT_CENTER, size.x)
			if main.boss != null and is_instance_valid(main.boss) and main.boss.is_boss:
				_continua(main.death_t, 2.6, a)
		"win":
			draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.82))
			if FinaliCine.ultimo != 2:      # nel terzo finale il Signore e' lui: non e' caduto nessuno
				_txt("IL SIGNORE E' CADUTO", Vector2(0, 112), Color(1, 0.82, 0.3), 18, HORIZONTAL_ALIGNMENT_CENTER, size.x)
			_txt("Nemici: %d    Livello: %d" % [p.kills, p.lv], Vector2(0, 138), Color.WHITE, 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
			if main.over_t <= 0.0:
				_txt("PREMI %s PER INIZIARE IL CICLO %d" % [_k("R", "A"), main.cycle + 2], Vector2(0, 168), Color(0.85, 0.8, 0.95), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
				_txt("Tieni livello e potenziamenti: mappa nuova, nemici piu' forti", Vector2(0, 182), Color(1, 0.7, 0.4), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		"demo_end":
			draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 1))
			_demo_end_scenes()
			_txt("To be continued..." if Loc.language() == Loc.EN else "Continua...", Vector2(0, 142), Color(1, 0.82, 0.3), 26, HORIZONTAL_ALIGNMENT_CENTER, size.x)
			if Time.get_ticks_msec() / 1000.0 - main.demo_t0 > 3.0:
				_txt("PREMI UN TASTO", Vector2(0, 176), Color(0.7, 0.68, 0.8), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		"pause":
			_pause()
		"debug":
			_debug()
		"mission_test":
			_mission_test()
		"options":
			_options()
		"controls":
			_controls()
		"remap":
			_remap()
		"menu":
			_menu(p)
		"travel":
			_travel()
		"pick":
			_pick(p)


## fine della demo: scene dei capitoli futuri che affiorano dal nero e svaniscono una dopo l'altra, sotto "Continua..."
## Le immagini sono quelle in res://assets/finale/ (png o jpg, in ordine alfabetico: 1.png, 2.png...). Se la cartella e' vuota non c'e' nulla.
const FINALE_DIR := "res://assets/finale/"
const FINALE_SECS := 3.6          # durata di ogni scena (sale, resta, scende)
var finale_tex: Array = []
var finale_loaded := false


func _demo_end_scenes() -> void:
	if not finale_loaded:
		finale_loaded = true
		var names := Array(ResourceLoader.list_directory(FINALE_DIR)) if DirAccess.dir_exists_absolute(FINALE_DIR) else []
		names = names.filter(func(n): return str(n).get_extension().to_lower() in ["png", "jpg", "jpeg", "webp"])
		names.sort()
		for n in names:
			finale_tex.append(load(FINALE_DIR + str(n)))
	if finale_tex.is_empty():
		return
	var t: float = Time.get_ticks_msec() / 1000.0 - main.demo_t0 - 0.8
	if t < 0.0:
		return
	var k: int = int(t / FINALE_SECS) % finale_tex.size()
	var f: float = fmod(t, FINALE_SECS) / FINALE_SECS
	var a: float = minf(smoothstep(0.0, 0.3, f), 1.0 - smoothstep(0.7, 1.0, f)) * 0.55      # mai piena: la scritta resta in primo piano
	var tex: Texture2D = finale_tex[k]
	var ts := tex.get_size()
	var sc: float = maxf(size.x / ts.x, size.y / ts.y) * (1.0 + 0.06 * f)      # lenta spinta in avanti
	var dsz := ts * sc
	draw_texture_rect(tex, Rect2((size - dsz) * 0.5, dsz), false, Color(1, 1, 1, a))


# ---------------------------------------------------------------- pannelli
var td_ui: Dictionary = {}


## sprite dall'alto (usato dalla grafica 3D) se esiste, altrimenti nil
func _td_tex(name: String) -> Texture2D:
	if main.skin != null and is_instance_valid(main.skin) and ResourceLoader.exists("res://assets/topdown/%s.png" % name):
		if td_ui.has(name):
			return td_ui[name]
		var im: Image = (load("res://assets/topdown/%s.png" % name) as Texture2D).get_image()
		if im.is_compressed():
			im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		var it := ImageTexture.create_from_image(im)
		td_ui[name] = it
		return it
	return null


## il ritratto disegnato di un nemico del bestiario (assets/ritratti), o il vecchio sprite se non c'e'
func _ritratto_nemico(kind: String, spr: String, px: int) -> Texture2D:
	var t := Disegni.ritratto(Disegni.scena_nemico(kind), px)
	return t if t != null else _ui_tex(spr)


func _ui_tex(name: String) -> Texture2D:
	var t := _td_tex(name)
	return t if t != null else Game.tex(name)


func _debug() -> void:
	var menu = main.DebugMenu
	var rows: Array = menu.page(main)
	var inside: bool = main.debug_group >= 0
	var r := Rect2(70, 14, size.x - 140, size.y - 28)
	_frame(r, true, 0.95)
	_txt(str(menu.GROUPS[main.debug_group]) if inside else "MENU DEBUG", Vector2(0, 31), GOLD_L, 11, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	_txt("INVIO AVVIA   ESC GRUPPI   PAG SU/GIU' SCORRE   F2 CHIUDI" if inside else "INVIO APRE   ESC CHIUDI",
			Vector2(0, size.y - 21), Color(0.7, 0.7, 0.8), 7, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if main.msg_t > 0.0 and str(main.msg) != "":      # la risposta di una voce che lascia nel menu
		_txt(_fit(str(main.msg), r.size.x - 20.0), Vector2(0, size.y - 31), GOLD_L, 7, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	elif main.debug_prova:
		_txt("PROVA IN CORSO: LA PARTITA SALVATA NON CAMBIA", Vector2(0, size.y - 31), Color(0.6, 0.9, 0.75), 7, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	var n := rows.size()
	var first: int = menu.prima_riga(main, n)
	for i in range(first, mini(n, first + menu.VISIBILI)):
		var y := 48.0 + (i - first) * 14.0
		if str(rows[i][0]) == "#":
			_txt(str(rows[i][1]), Vector2(r.position.x + 14, y), Color(0.62, 0.5, 0.3), 7)
			draw_rect(Rect2(r.position.x + 14, y + 2, r.size.x - 28, 1), Color(0.62, 0.5, 0.3, 0.25))
			continue
		var sel: bool = i == main.debug_row
		if sel:
			draw_rect(Rect2(r.position.x + 8, y - 10, r.size.x - 16, 14), Color(0.4, 0.28, 0.1, 0.8))
		var nome := str(rows[i][1])
		_txt(nome if nome.length() <= 52 else nome.left(50) + "...", Vector2(r.position.x + 22, y), GOLD_L if sel else Color(0.75, 0.73, 0.85), 9)
		if not inside:
			_txt(">", Vector2(r.end.x - 24, y), GOLD_L if sel else Color(0.55, 0.55, 0.7), 9)
	if n > menu.VISIBILI:      # a che punto dell'elenco si e'
		var h: float = menu.VISIBILI * 14.0
		draw_rect(Rect2(r.end.x - 7, 38, 2, h), Color(0.3, 0.28, 0.38, 0.6))
		draw_rect(Rect2(r.end.x - 7, 38 + h * first / n, 2, h * menu.VISIBILI / n), GOLD_L)


func _mission_test() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.0, 0.03, 0.9))
	var r := Rect2(18, 12, size.x - 36, size.y - 24)
	_frame(r, true, 0.97)
	_txt("TEST MISSIONI", Vector2(0, 28), GOLD_L, 11, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	_txt("%d DISPONIBILI  |  ESC CHIUDE" % main.mission_test_entries.size(), Vector2(0, 41), Color(0.72, 0.68, 0.82), 8, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	var first: int = main.mission_test_first()
	for i in range(first, mini(main.mission_test_entries.size(), first + 9)):
		var row := i - first
		var y := 49.0 + row * 17.0
		var selected: bool = i == main.mission_test_sel
		if selected:
			draw_rect(Rect2(r.position.x + 5, y - 11, r.size.x - 10, 15), Color(0.4, 0.28, 0.1, 0.85))
		var label := str(main.mission_test_entries[i]["label"])
		if label.length() > 68:
			label = label.substr(0, 65) + "..."
		_txt(label, Vector2(r.position.x + 10, y), GOLD_L if selected else Color(0.79, 0.77, 0.88), 8)
	if main.mission_test_entries.is_empty():
		_txt("NESSUNA MISSIONE DISPONIBILE", Vector2(0, 130), Color(0.75, 0.72, 0.82), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	_txt("SU/GIU' + INVIO AVVIA  |  CLIC PER AVVIARE", Vector2(0, size.y - 25), Color(0.8, 0.78, 0.9), 8, HORIZONTAL_ALIGNMENT_CENTER, size.x)


func _menu(p: Player) -> void:
	_velo(0.66)
	var r := Rect2(size.x / 2 - 190, 12, 380, 246)
	_panel(r)
	_titolo("ACCAMPAMENTO", r, 24)
	_txt("Vita e fiale ripristinate. I nemici sono tornati.", Vector2(r.position.x, r.position.y + 37), Color(0.72, 0.68, 0.84), 9, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	# sinistra: chi sei
	var x := r.position.x + 14
	var y := r.position.y + 46
	var ni := Rect2(x, y, 76, 76)
	_nicchia(ni, Color(0.55, 0.33, 0.16))
	var t := Disegni.ritratto_giocatore(str(p.cls), str(p.weapon()["f"]), 72)
	if t != null:
		draw_texture_rect(t, Rect2(ni.position + Vector2(2, 2), Vector2(72, 72)), false)
	_txt("LIVELLO %d" % p.lv, Vector2(ni.position.x, ni.end.y + 12), GOLD_L, 9, HORIZONTAL_ALIGNMENT_CENTER, ni.size.x)
	var c := Upgrades.cost(p.lv)
	var ok: bool = p.souls >= c
	draw_texture(Game.tex("soul"), Vector2(ni.position.x + 10, ni.end.y + 16), Color.WHITE)
	_txt("%d" % p.souls, Vector2(ni.position.x + 24, ni.end.y + 25), Color(0.62, 1, 0.86))
	# destra: che cosa si puo' fare al campo
	var ax := x + 90
	var aw := r.end.x - ax - 12
	var righe := [
		[_k("INVIO", "A"), "Sali di livello", ("%d ISTANTI" % c), ok],
		[_k("C", "X"), "Forgia", "", true],
		[_k("T", "Y"), "Viaggio rapido", "", true],
		[_k("ESC", "B"), "Lascia il campo", "", true],
	]
	var pronte: Dictionary = Consigli.ricette(main)
	for i in righe.size():
		var ry := y + 1 + i * 18.0
		var q: Array = righe[i]
		var viva: bool = (i == 0 and ok) or (i == 1 and not pronte.is_empty())
		if viva:
			_scelta(Rect2(ax, ry, aw, 16))
		else:
			draw_rect(Rect2(ax, ry, aw, 16), Color(0.1, 0.075, 0.15, 0.7))
		var kw := _tasto(str(q[0]), ax + 6, ry + 11)
		_txt(str(q[1]), Vector2(ax + 6 + maxf(kw, 34.0) + 6, ry + 11), (Color(1, 0.95, 0.75) if viva else Color(0.86, 0.85, 0.96)) if q[3] else Color(0.5, 0.48, 0.58))
		if i == 1 and not pronte.is_empty():
			var nomi: Array = []
			for tipo in ["arma", "armatura", "crono"]:
				if pronte.has(tipo):
					nomi.append(Loc.t({"arma": "ARMA", "armatura": "ARMATURA", "crono": "ANACRON."}[tipo]))
			var tx := Loc.t("PRONTI:") + " " + ", ".join(nomi)
			tx = _fit(tx, aw - 100.0)
			_gia[tx] = true
			_txt(tx, Vector2(ax, ry + 11), Color(0.62, 1.0, 0.7), 8, HORIZONTAL_ALIGNMENT_RIGHT, aw - 6)
		elif str(q[2]) != "":
			_txt(str(q[2]), Vector2(ax, ry + 11), Color(0.62, 1.0, 0.86) if q[3] else Color(0.85, 0.42, 0.42), 8, HORIZONTAL_ALIGNMENT_RIGHT, aw - 6)
	# magie: ogni tasto cambia la sua
	var sy := y + 84.0
	_sezione("MAGIE", ax, sy, aw)
	for i in p.slot_count():
		if str(p.spells[i]) == "":
			continue
		var k2: String = [_k("Z", "LB"), _k("X", "RB"), ""][i]
		var yy := sy + 13.0 + i * 13.0
		var kw2 := _tasto(k2, ax, yy) if k2 != "" else 0.0
		_txt(str(Rpg.SPELLS[p.spells[i]]["n"]), Vector2(ax + maxf(kw2, 18.0) + 6, yy - 1), Color(0.66, 0.86, 1.0))
	# sotto: attributi
	var by := r.position.y + 178.0
	_sezione("ATTRIBUTI", x, by, r.size.x - 28)
	var pesi := _pesi_arma(p)
	for i in Stats.LIST.size():
		var u: Dictionary = Stats.LIST[i]
		var cx := x + (i % 2) * 180.0
		var cy := by + 14.0 + (i / 2) * 12.0
		var forte: bool = float(pesi.get(str(u["id"]), 0.0)) >= 0.5
		_txt(str(u["n"]), Vector2(cx, cy), GOLD_L if forte else Color(0.86, 0.84, 0.96))
		_tacche(cx + 84, cy, p.a(u["id"]) / 25.0, Color(0.35, 0.85, 0.68), 13)
		_txt("%d" % p.a(u["id"]), Vector2(cx, cy), Color(0.62, 1.0, 0.86), 8, HORIZONTAL_ALIGNMENT_RIGHT, 168.0)
	_txt("DANNO ARMA", Vector2(x + 180.0, by + 50.0), Color(0.72, 0.68, 0.84))
	_txt("%d" % int(round(p.dmg())), Vector2(x + 180.0, by + 50.0), Color(0.72, 0.68, 0.84), 8, HORIZONTAL_ALIGNMENT_RIGHT, 168.0)


## quanto conta ogni attributo per l'arma in mano (0..1)
func _pesi_arma(p: Player) -> Dictionary:
	var s: Array = Stats.SCALE.get(str(p.weapon()["f"]), [0.0, 0.0, 0.0, 0.0])
	return {"for": float(s[0]), "des": float(s[1]), "int": float(s[2]), "fed": float(s[3])}


## valori del personaggio da mostrare (per l'anteprima dell'attributo scelto)
func _sheet(p: Player) -> Array:
	return [
		["VITA", "%d" % int(p.max_hp)],
		["STAMINA", "%d" % int(p.max_st)],
		["MANA", "%d" % int(p.max_mana)],
		["DANNO ARMA", "%.1f" % p.dmg()],
		["POTERE MAGICO", "%d%%" % int(round(p.spell_pow() * 100.0))],
		["CRITICO", "%.1f%%" % (p.crit * 100.0)],
		["FIALE", "%d" % p.max_flasks],
	]


func _attr_pick(p: Player) -> void:
	_velo()
	var c := Upgrades.cost(p.lv)
	var tutto := Rect2(8, 8, size.x - 16, size.y - 16)
	_panel(tutto)
	_titolo(Loc.t("LIVELLO %d") % (p.lv + 1), tutto, 24)
	_txt("COSTO %d ISTANTI      ISTANTI %d" % [c, p.souls], Vector2(0, 45), Color(0.62, 1.0, 0.86), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	var pesi := _pesi_arma(p)
	for i in main.picks.size():
		var u: Dictionary = main.picks[i]
		var r := Rect2(18, 54 + i * 24, 266, 21)
		var qui: bool = i == main.pick_sel
		if qui:
			_scelta(r)
		else:
			draw_rect(r, Color(0.1, 0.075, 0.15, 0.7))
		var v := p.a(u["id"])
		_tasto("%d" % (i + 1), r.position.x + 7, r.position.y + 14) if not main.use_pad else 0.0
		_txt(str(u["n"]), Vector2(r.position.x + 24, r.position.y + 13), Color(1, 0.92, 0.6) if qui else Color(0.86, 0.84, 0.95))
		if float(pesi.get(str(u["id"]), 0.0)) >= 0.5:
			_txt("PER LA TUA ARMA", Vector2(r.position.x, r.position.y + 13), Color(0.62, 1.0, 0.7), 8, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 44)
		_txt("%d > %d" % [v, v + 1], Vector2(r.position.x, r.position.y + 13), Color(0.62, 1.0, 0.86) if qui else Color(0.6, 0.6, 0.72), 8, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 6)
	if main.picks.is_empty():
		return
	var sel: Dictionary = main.picks[clampi(main.pick_sel, 0, main.picks.size() - 1)]
	var pr := Rect2(294, 54, 168, 165)
	_frame(pr, true, 0.9)
	_txt(sel["n"], Vector2(pr.position.x, pr.position.y + 15), GOLD_L, 9, HORIZONTAL_ALIGNMENT_CENTER, pr.size.x)
	var ly := pr.position.y + 28.0
	for ln in _wrap(sel["d"], 25):
		_txt(ln, Vector2(pr.position.x + 9, ly), Color(0.86, 0.86, 0.96))
		ly += 9.0
	# anteprima: valori attuali e dopo il punto
	var before := _sheet(p)
	var id: String = sel["id"]
	p.attr[id] = p.a(id) + 1
	p.apply_stats()
	var after := _sheet(p)
	p.attr[id] = p.a(id) - 1
	if p.a(id) <= 0:
		p.attr.erase(id)
	p.apply_stats()
	ly = maxf(ly + 2.0, pr.position.y + 82.0)
	for k in before.size():
		var changed: bool = before[k][1] != after[k][1]
		if changed:
			draw_rect(Rect2(pr.position.x + 5, ly - 5, pr.size.x - 10, 10), Color(0.12, 0.3, 0.22, 0.6))
		_txt(before[k][0], Vector2(pr.position.x + 9, ly + 3), Color(0.8, 0.95, 0.86) if changed else Color(0.66, 0.64, 0.78))
		_txt((before[k][1] + " > " if changed else "") + after[k][1], Vector2(pr.position.x, ly + 3),
			Color(0.62, 1.0, 0.86) if changed else Color(0.86, 0.86, 0.96), 8, HORIZONTAL_ALIGNMENT_RIGHT, pr.size.x - 9)
		ly += 11.0
	_tasti([["SU/GIU", "SU/GIU", "SCEGLI"], ["INVIO", "A", "SALI"], ["ESC", "B", "INDIETRO"]], size.y - 16)


func _pick(p: Player) -> void:
	if not main.run_mode:
		_attr_pick(p)
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.72))
	_txt("SCEGLI UN POTENZIAMENTO", Vector2(0, 36), Color(1, 0.82, 0.3), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	for i in main.picks.size():
		var u: Dictionary = main.picks[i]
		var r := Rect2(14 + i * 154, 52, 146, 150)
		_frame(r, i == main.pick_sel, 0.97)
		_txt("%d" % (i + 1), Vector2(r.position.x, r.position.y + 28), Color(1, 1, 1), 18, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		_txt(u["n"], Vector2(r.position.x, r.position.y + 50), Color(1, 0.86, 0.5), 9, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		draw_rect(Rect2(r.position.x + 14, r.position.y + 56, r.size.x - 28, 1), GOLD_D)
		var ly := r.position.y + 70.0
		for ln in _wrap(u["d"], 20):
			_txt(ln, Vector2(r.position.x, ly), Color(0.88, 0.88, 0.98), 9, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
			ly += 10.0
		_txt("grado %d / %d" % [main.pick_rank(u) if main.run_mode else p.r(u["id"]) + 1, u["max"]], Vector2(r.position.x, r.end.y - 11), Color(0.65, 0.6, 0.78), 9, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	_txt(_k("1 2 3  oppure  SINISTRA/DESTRA + INVIO", "SINISTRA/DESTRA  +  A"), Vector2(0, size.y - 26), Color(0.8, 0.78, 0.9), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	_txt(_k("ESC", "B") + "  indietro", Vector2(0, size.y - 14), Color(0.65, 0.65, 0.75), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)


func _edge_markers() -> void:
	if main.skin is W3DSkin and (main.skin as W3DSkin).vr_tavolo:
		return      # in VR il bordo del cartellone non e' il bordo del mondo: le frecce stanno sul tavolo (vr_segnali.gd)
	if main.side_road != null:      # nello scorrimento la via e' una sola: niente frecce, ne' per tornare indietro
		return
	if main.state != "play":
		return
	var n := 0
	for tg in main.obj_targets():
		if n >= (int(Story.INV_FEW) if tg.get("inv", false) else 3):
			break
		_edge_arrow(Percorso.verso(main, tg["p"] as Vector2), tg["c"] as Color, bool(tg.get("ufo", false)), tg["p"])
		n += 1
	if main.area == "world" and main.ev_chest != null:
		_edge_arrow(main.ev_pos, Color(0.4, 0.9, 1.0))


## freccia sul bordo dello schermo verso un bersaglio fuori inquadratura, con la distanza in celle
func _edge_arrow(wp: Vector2, col: Color, ufo := false, meta: Variant = null) -> void:
	var sp: Vector2 = _proietta(wp)
	var inner := Rect2(10, 10, size.x - 20, size.y - 20)
	if inner.has_point(sp):
		if wp.distance_to(main.player.position) > 36.0:
			var bob := sin(Time.get_ticks_msec() / 180.0) * 2.0
			var m := sp + Vector2(0, -22 + bob)
			var dia := PackedVector2Array([m + Vector2(0, -4), m + Vector2(3, 0), m + Vector2(0, 4), m + Vector2(-3, 0)])
			var big := PackedVector2Array([m + Vector2(0, -6), m + Vector2(5, 0), m + Vector2(0, 6), m + Vector2(-5, 0)])
			draw_colored_polygon(big, OUTLINE)
			draw_colored_polygon(dia, col)
		return
	var cen := size / 2.0
	var dv := sp - cen
	if dv.length() < 1.0:
		return
	var dir := dv.normalized()
	var tx := (size.x / 2.0 - 14.0) / maxf(absf(dir.x), 0.001)
	var ty := (size.y / 2.0 - 14.0) / maxf(absf(dir.y), 0.001)
	var pt := cen + dir * minf(tx, ty)
	var perp := Vector2(-dir.y, dir.x)
	var a := pt + dir * 6.0
	var b := pt + perp * 4.0 - dir * 3.0
	var c := pt - perp * 4.0 - dir * 3.0
	var pulse := 0.65 + 0.35 * sin(Time.get_ticks_msec() / 250.0)
	if ufo:
		_edge_saucer(pt - dir * 10.0, pulse)      # l'ufo sospeso sulla radura: si riconosce anche da lontano
	else:
		draw_colored_polygon(PackedVector2Array([a + dir * 1.5, b + perp * 1.5, c - perp * 1.5]), OUTLINE)
		draw_colored_polygon(PackedVector2Array([a, b, c]), Color(col.r, col.g, col.b, pulse))
	var dist := int((meta if meta != null else wp).distance_to(main.player.position) / 16.0)      # quanto manca alla meta, anche quando la freccia indica la strada
	var lbl := "%d" % dist
	var lp := pt - dir * 12.0 - Vector2(font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs(8)).x / 2.0, -3.0)
	_txt(lbl, lp, Color(col.r, col.g, col.b, 0.9))


## un disco volante con la cupola e la luce che pulsa, per l'ufo sospeso fuori inquadratura
func _edge_saucer(c: Vector2, pulse: float) -> void:
	var glow := Color(0.5, 0.88, 1.0)
	var disc := PackedVector2Array()
	var dome := PackedVector2Array()
	for i in 14:
		var ang := TAU * i / 14.0
		disc.append(c + Vector2(cos(ang) * 11.0, sin(ang) * 3.6))
		var up := PI + PI * i / 13.0
		dome.append(c + Vector2(cos(up) * 5.0, sin(up) * 5.0 - 2.0))
	var halo := PackedVector2Array()
	for i in 14:
		var ang2 := TAU * i / 14.0
		halo.append(c + Vector2(cos(ang2) * 14.0, sin(ang2) * 6.4))
	draw_colored_polygon(halo, Color(glow.r, glow.g, glow.b, 0.16 * pulse))
	draw_colored_polygon(dome, OUTLINE)
	draw_colored_polygon(disc, OUTLINE)
	draw_colored_polygon(dome, Color(0.7, 0.95, 1.0, 0.9))
	var body := PackedVector2Array()
	for p in disc:
		body.append(c + (p - c) * 0.82)
	draw_colored_polygon(body, Color(0.62, 0.66, 0.78))
	for k in 3:
		draw_rect(Rect2(c.x - 6.0 + k * 5.0, c.y - 0.5, 2.0, 2.0), Color(glow.r, glow.g, glow.b, pulse))

func _clock() -> void:
	if main.area != "world":
		return
	var nm: String = main.day_name()
	var col := Color(0.95, 0.85, 0.55) if nm == "GIORNO" else (Color(1.0, 0.7, 0.5) if nm == "TRAMONTO" or nm == "ALBA" else Color(0.6, 0.7, 1.0))
	_txt(main.day_clock(), Vector2(0, 50), col, 9, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 5)      # il colore dice giorno o notte


var _obj_last := ""
var _obj_t := 0.0
var _mat_sig := ""
var _mat_t := 0.0


func _minimap() -> void:
	if main.mm_tex == null:
		return
	var W: int = Game.MW
	var H: int = Game.MH
	var cw := mini(70, W)
	var ch := mini(50, H)
	var pc := Vector2i(floori(main.player.position.x / Game.TS), floori(main.player.position.y / Game.TS))
	var ox := clampi(pc.x - cw / 2, 0, W - cw)
	var oy := clampi(pc.y - ch / 2, 0, H - ch)
	var sc := 0.7
	var dst := Rect2(int(size.x - cw * sc - 5), 5, int(cw * sc), int(ch * sc))
	draw_rect(dst.grow(2), OUTLINE)
	draw_rect(dst.grow(1), Color(GOLD_D, 0.9))
	if main.mm3d != null and main.area == "world":
		draw_texture_rect(main.mm3d, dst, false)
	else:
		draw_texture_rect_region(main.mm_tex, dst, Rect2(ox, oy, cw, ch))
	for pr in main.props:
		var cc: Vector2i = pr.cell
		if cc.x < ox or cc.y < oy or cc.x >= ox + cw or cc.y >= oy + ch:
			continue
		if main.seen.size() == 0 or main.seen[cc.y * W + cc.x] == 0:
			continue
		var pos := (dst.position + (Vector2(cc) - Vector2(ox, oy)) * sc).floor()
		if pr.kind == "bonfire":
			draw_rect(Rect2(pos - Vector2(1, 1), Vector2(3, 3)), Color(1.0, 0.62, 0.2) if pr.lit else Color(0.5, 0.5, 0.85))
		elif pr.kind == "portal":
			draw_rect(Rect2(pos - Vector2(1, 1), Vector2(3, 3)), Color(0.85, 0.45, 1.0))
		elif pr.kind == "npc":
			draw_rect(Rect2(pos, Vector2(2, 2)), Color(0.4, 1.0, 0.6))
	for tg in main.obj_targets():
		var tw: Vector2 = tg["p"]
		var jc := Vector2(floori(tw.x / Game.TS), floori(tw.y / Game.TS))
		var jp := (dst.position + (jc - Vector2(ox, oy)) * sc).floor()
		jp = Vector2(clampf(jp.x, dst.position.x + 2, dst.end.x - 3), clampf(jp.y, dst.position.y + 2, dst.end.y - 3))
		if fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.65:
			draw_rect(Rect2(jp - Vector2(2, 2), Vector2(5, 5)), OUTLINE)
			draw_rect(Rect2(jp - Vector2(1, 1), Vector2(3, 3)), tg["c"] as Color)
	if main.ev_chest != null:
		var ec := Vector2(floori(main.ev_pos.x / Game.TS), floori(main.ev_pos.y / Game.TS))
		var ep := (dst.position + (ec - Vector2(ox, oy)) * sc).floor()
		ep = Vector2(clampf(ep.x, dst.position.x + 2, dst.end.x - 3), clampf(ep.y, dst.position.y + 2, dst.end.y - 3))
		draw_rect(Rect2(ep - Vector2(2, 2), Vector2(5, 5)), OUTLINE)
		draw_rect(Rect2(ep - Vector2(1, 1), Vector2(3, 3)), Color(0.4, 0.9, 1.0))
	var pp := (dst.position + (Vector2(pc) - Vector2(ox, oy)) * sc).floor()
	draw_rect(Rect2(pp - Vector2(2, 2), Vector2(5, 5)), OUTLINE)
	draw_rect(Rect2(pp - Vector2(1, 1), Vector2(3, 3)), Color(1, 1, 1))


## BESTIARIO: griglia dei nemici (sagome scure se non ancora incontrati) e scheda del selezionato
func _bestiary() -> void:
	_velo(0.94)
	var tutto := Rect2(6, 6, size.x - 12, size.y - 12)
	_panel(tutto)
	var book: Dictionary = main.persist.get("bestiary", {})
	var E: Array = Bestiary.ENTRIES
	var found := 0
	for en in E:
		if book.has(en[0]):
			found += 1
	_titolo("BESTIARIO", Rect2(8, 6, 220, 30), 24)
	const COL := 7
	const LATO := 30.0
	var righe := 6
	var prima := bestie_prima()
	for i in range(prima * COL, mini(E.size(), (prima + righe) * COL)):
		var cell := Rect2(16 + (i % COL) * (LATO + 1), 40 + (i / COL - prima) * (LATO + 1), LATO - 1, LATO - 1)
		var sel: bool = i == main.beast_sel
		var noto: bool = book.has(E[i][0])
		var capo: bool = str(E[i][0]).begins_with("boss_") or str(E[i][0]) == "vampire"
		draw_rect(cell, Color(0.1, 0.075, 0.14) if noto else Color(0.05, 0.035, 0.08))
		if noto:
			draw_texture_rect(_alone(), cell, false, Color(0.5, 0.2, 0.2, 0.3) if capo else Color(0.34, 0.28, 0.46, 0.3))
		var t := _figura(E[i][0], 27)
		if t != null:
			draw_texture_rect(t, Rect2(cell.position + Vector2(1, 1), Vector2(27, 27)), false, Color.WHITE if noto else Color(0.09, 0.07, 0.13))
		draw_rect(cell, (GOLD_D if noto else Color(0.16, 0.12, 0.2)) if not sel else GOLD_L, false, 1.0)
		if sel:
			draw_rect(cell.grow(1), GOLD, false, 1.0)
	_txt("SCOPERTI %d / %d" % [found, E.size()], Vector2(16, 238), Color(0.62, 1.0, 0.86))
	if (E.size() + COL - 1) / COL > righe:
		_txt("^" if prima > 0 else "v", Vector2(16, 238), Color(0.7, 0.65, 0.78), 8, HORIZONTAL_ALIGNMENT_RIGHT, COL * (LATO + 1) - 2)
	# scheda
	var en: Array = E[main.beast_sel]
	var known: bool = book.has(en[0])
	var r := Rect2(242, 16, size.x - 256, size.y - 46)
	_frame(r, true, 0.9)
	var ni := Rect2(r.position.x + 9, r.position.y + 9, 100, 100)
	_nicchia(ni, Color(0.5, 0.2, 0.18) if str(en[0]).begins_with("boss_") else Color(0.36, 0.3, 0.5))
	var t2 := _figura(en[0], 96)
	if t2 != null:
		draw_texture_rect(t2, Rect2(ni.position + Vector2(2, 2), Vector2(96, 96)), false, Color.WHITE if known else Color(0.03, 0.02, 0.05))
	var dx := ni.end.x + 9
	var dw := r.end.x - dx - 8
	var st2: Dictionary = Bestiary.stats(en[0])
	var ty := r.position.y + 20.0
	for ln in _wrap(str(en[1]) if known else "???", 16):
		_txt(ln, Vector2(dx, ty), Color(1, 0.86, 0.5))
		ty += 11.0
	if not known:
		for ln in _wrap("NON ANCORA INCONTRATO", 16):
			_txt(ln, Vector2(dx, ty + 4), Color(0.6, 0.58, 0.7))
			ty += 10.0
	else:
		draw_rect(Rect2(dx, ty - 6, dw, 1), GOLD_D)
		if not st2.is_empty():
			var barre := [["VITA", clampf(log(maxf(float(st2["hp"]), 1.0)) / log(4000.0), 0.0, 1.0), Color(0.85, 0.25, 0.25), "%d" % int(st2["hp"])],
				["DANNO", clampf(float(st2["dmg"]) / 45.0, 0.0, 1.0), Color(0.95, 0.62, 0.22), "%d" % int(st2["dmg"])],
				["VELOCITA'", clampf(float(st2["spd"]) / 90.0, 0.0, 1.0), Color(0.4, 0.75, 1.0), ""]]
			for b: Array in barre:
				ty += 6.0
				_txt(str(b[0]), Vector2(dx, ty), Color(0.72, 0.7, 0.84))
				if str(b[3]) != "":
					_txt(str(b[3]), Vector2(dx, ty), Color(0.95, 0.92, 0.8), 8, HORIZONTAL_ALIGNMENT_RIGHT, dw)
				ty += 9.0
				_tacche(dx, ty, b[1], b[2], int(dw / 5.0))
				ty += 4.0
		_txt("UCCISI %d" % int(book[en[0]]), Vector2(dx, r.position.y + 106), Color(0.62, 1.0, 0.86))
	if not known:
		_tasti([["FRECCE", "CROCE", "SCEGLI"], ["ESC", "B", "CHIUDI"]], size.y - 13)
		return
	var y := ni.end.y + 16.0
	for ln in _wrap(str(en[2]), 34):
		_txt(ln, Vector2(r.position.x + 9, y), Color(0.86, 0.84, 0.95))
		y += 10.0
	y += 4.0
	_sezione("DOVE", r.position.x + 9, y, r.size.x - 18)
	for ln in _wrap(str(en[3]), 34):
		y += 10.0
		_txt(ln, Vector2(r.position.x + 9, y), Color(0.7, 0.85, 1.0))
	if not st2.is_empty():
		y += 14.0
		_sezione("COME COMBATTE", r.position.x + 9, y, r.size.x - 18)
		_txt(str(Bestiary.AI_TXT.get(str(st2["ai"]), "")), Vector2(r.position.x + 9, y + 10), Color(1.0, 0.75, 0.6))
		_txt("%d ISTANTI" % int(st2["souls"]), Vector2(r.position.x, y + 10), Color(0.62, 1.0, 0.86), 8, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 9)
	_tasti([["FRECCE", "CROCE", "SCEGLI"], ["ESC", "B", "CHIUDI"]], size.y - 13)


## prima riga visibile del bestiario (sette schede per riga, sei righe)
func bestie_prima() -> int:
	return clampi(int(main.beast_sel) / 7 - 4, 0, maxi(0, (Bestiary.ENTRIES.size() + 6) / 7 - 6))


## la figura di una scheda: il ritratto del modello di adesso
func _figura(kind: String, px: int) -> Texture2D:
	var st: Dictionary = Bestiary.stats(kind)
	var t := Disegni.ritratto(str(Bestiary.FIGURE.get(kind, Disegni.scena_nemico(kind))), px)
	if t != null or st.is_empty():
		return t
	return _ui_tex(str(st["spr"]))


## MAPPA: solo le zone gia' esplorate; intera oppure ingrandita attorno al giocatore (si scorre col movimento)
func _map() -> void:
	if main.area == CastelMalora.AREA:
		_pianta_malora()
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.01, 0.04, 0.95))
	var W: int = Game.MW
	var H: int = Game.MH
	var box := Rect2(14, 30, size.x - 28, size.y - 56)
	var title := "MAPPA DEL MONDO" if main.area == "world" else (str(main.dun["n"]) if main.dun.has("n") else "MAPPA")
	_titolo(title, Rect2(0, 0, size.x, size.y), 19)
	var pc: Vector2 = main.player.position / Game.TS
	var fit := minf(box.size.x / W, box.size.y / H)
	var sc := fit
	var src := Rect2(0, 0, W, H)
	if main.map_zoom == 1:
		sc = maxf(1.0, fit * 3.0)
		var vw := box.size / sc
		var cen: Vector2 = pc + main.map_pan / sc
		cen.x = clampf(cen.x, vw.x / 2.0, maxf(vw.x / 2.0, W - vw.x / 2.0))
		cen.y = clampf(cen.y, vw.y / 2.0, maxf(vw.y / 2.0, H - vw.y / 2.0))
		main.map_pan = (cen - pc) * sc
		src = Rect2(cen - vw / 2.0, vw).intersection(Rect2(0, 0, W, H))
	var dst := Rect2(box.position + (box.size - src.size * sc) / 2.0, src.size * sc)
	_frame(dst.grow(4), true, 0.9)
	draw_rect(dst, Color(0.05, 0.04, 0.07))
	draw_texture_rect_region(main.mm_tex, dst, src)
	var to_s := func(cell: Vector2) -> Vector2:
		return (dst.position + (cell - src.position) * sc).floor()
	var inside := func(v: Vector2) -> bool:
		return dst.grow(-1).has_point(v)
	var seen_at := func(c: Vector2i) -> bool:
		if c.x < 0 or c.y < 0 or c.x >= W or c.y >= H or main.seen.size() != W * H:
			return false
		return main.seen[c.y * W + c.x] != 0
	if main.area == "world":
		# nomi delle regioni gia' visitate
		for i in main.SEEDS.size():
			var sd: Vector2i = main.SEEDS[i]
			var bi: int = main.biome_at(sd.x, sd.y)
			if seen_at.call(sd):
				var sp: Vector2 = to_s.call(Vector2(sd))
				if inside.call(sp):
					var nm := str(Game.BIO[bi]["n"])
					var nw := font.get_string_size(Loc.t(nm).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, _fs(8)).x      # come lo disegna _txt
					var nx := clampf(sp.x - nw / 2.0, dst.position.x + 3.0, maxf(dst.position.x + 3.0, dst.end.x - 3.0 - nw))      # vicino al bordo della mappa resta dentro il riquadro
					_txt(nm, Vector2(nx, sp.y), Color(0.86, 0.82, 0.95, 0.85))
		# ingressi dei dungeon scoperti
		for g in main.ENTR:
			var gc: Vector2i = main.ENTR[g]
			if seen_at.call(gc):
				var gp: Vector2 = to_s.call(Vector2(gc))
				if inside.call(gp):
					draw_rect(Rect2(gp - Vector2(2, 2), Vector2(5, 5)), OUTLINE)
					draw_rect(Rect2(gp - Vector2(1, 1), Vector2(3, 3)), Color(0.85, 0.45, 1.0))
					if main.map_zoom == 1 and main.DUNS.has(g):
						_map_label(str(main.DUNS[g]["n"]), gp, Color(0.85, 0.65, 1.0), dst)
		# falo' accesi (viaggio rapido)
		for k in main.persist["fires"].keys():
			var ks := str(k)
			if not ks.begins_with("world:"):
				continue
			var xy := ks.substr(6).split(",")
			var fp: Vector2 = to_s.call(Vector2(int(xy[0]), int(xy[1])))
			if inside.call(fp):
				draw_rect(Rect2(fp - Vector2(2, 2), Vector2(4, 4)), OUTLINE)
				draw_rect(Rect2(fp - Vector2(1, 1), Vector2(2, 2)), Color(1.0, 0.62, 0.2))
	# obiettivi: sempre visibili (anche in zone non ancora esplorate), bloccati al bordo della mappa
	var blink := fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.7
	for tg in main.obj_targets():
		var tp: Vector2 = to_s.call((tg["p"] as Vector2) / Game.TS)
		tp = Vector2(clampf(tp.x, dst.position.x + 3, dst.end.x - 4), clampf(tp.y, dst.position.y + 3, dst.end.y - 4))
		var c: Color = tg["c"]
		var dia := PackedVector2Array([tp + Vector2(0, -4), tp + Vector2(4, 0), tp + Vector2(0, 4), tp + Vector2(-4, 0)])
		draw_colored_polygon(PackedVector2Array([tp + Vector2(0, -6), tp + Vector2(6, 0), tp + Vector2(0, 6), tp + Vector2(-6, 0)]), OUTLINE)
		draw_colored_polygon(dia, c if blink else c.darkened(0.4))
		if main.map_zoom == 1:
			var lbl := str(tg["n"])
			if lbl.length() > 26:
				lbl = lbl.substr(0, 26) + "..."
			_map_label(lbl, tp, c, dst)
	var pp: Vector2 = to_s.call(pc)
	if inside.call(pp):
		draw_rect(Rect2(pp - Vector2(3, 3), Vector2(7, 7)), OUTLINE)
		draw_rect(Rect2(pp - Vector2(2, 2), Vector2(5, 5)), Color(1, 1, 1) if blink else Color(0.7, 0.9, 1.0))
	# legenda
	var ly := size.y - 14.0
	var lx := 14.0      # le voci scorrono in base alla larghezza del testo (in inglese sono piu' lunghe)
	for v: Array in [["OBIETTIVO", Color(1.0, 0.85, 0.25)], ["MISSIONI", Color(0.45, 1.0, 0.7)], ["FALO'", Color(1.0, 0.62, 0.2)], ["INGRESSI", Color(0.85, 0.45, 1.0)]]:
		draw_rect(Rect2(lx, ly - 6, 5, 5), v[1])
		_txt(str(v[0]), Vector2(lx + 8, ly), Color(0.85, 0.8, 0.7))
		lx += 8.0 + font.get_string_size(Loc.t(str(v[0])).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, _fs(8)).x + 5.0
	_tasti([["E", "A", "RIDUCI" if main.map_zoom == 1 else "INGRANDISCI"], ["WASD", "STICK", "SCORRI"], ["M", "B", "CHIUDI"]], ly, lx, size.x - lx - 4.0)


## la pianta di Castel Malora, un piano per foglio: a inchiostro le stanze gia' viste, a matita quelle ancora da trovare
func _pianta_malora() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.01, 0.02, 0.96))
	var qui := CastelMalora.piano(main.player.position)
	var pn: int = posmod(qui + main.map_zoom, 3)
	_titolo("CASTEL MALORA", Rect2(0, 0, size.x, size.y), 19)
	_txt(["PIANO TERRA", "PIANO NOBILE", "SOTTERRANEI"][pn], Vector2(0, 27), Color(0.85, 0.7, 0.45), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	var d := CastelMalora.carica()
	var ss: Array = d["stanze"]
	var tutto := Rect2()
	for r: Rect2i in ss:      # la stessa misura per tutti i piani, cosi' si vede che cosa sta sopra che cosa
		var o := CastelMalora.ORIGINI[CastelMalora.piano(Vector2(r.get_center()) * 16.0)] as Vector2
		var q := Rect2(Vector2(r.position) - o, r.size)
		tutto = q if tutto.size == Vector2.ZERO else tutto.merge(q)
	var foglio := Rect2(14, 33, size.x - 28, size.y - 56)
	draw_rect(foglio.grow(1), Color(0.3, 0.2, 0.1))
	draw_rect(foglio, Color(0.63, 0.55, 0.4))
	draw_rect(foglio.grow(-3), Color(0.68, 0.6, 0.45))
	var sc := minf((foglio.size.x - 14.0) / tutto.size.x, (foglio.size.y - 26.0) / tutto.size.y)
	var base: Vector2 = Vector2(foglio.position.x + 12.0 + tutto.size.x * sc * 0.5, foglio.get_center().y) - tutto.get_center() * sc - (CastelMalora.ORIGINI[pn] as Vector2) * sc
	var inch := Color(0.16, 0.09, 0.06)
	var viste: Dictionary = CastelMalora.stato(main)["viste"]
	var nota := func(i: int) -> bool: return viste.has(str(i))
	for giro in 2:      # la massa dei muri: spessi, tutti attaccati, col bordo a inchiostro
		for i in ss.size():
			if nota.call(i) and CastelMalora.piano(Vector2((ss[i] as Rect2i).get_center()) * 16.0) == pn:
				var m := Rect2(base + Vector2(ss[i].position) * sc, Vector2(ss[i].size) * sc).grow(1.3 * sc + (1.5 if giro == 0 else 0.0))
				var g := 0.0
				for v: Vector3i in d["smussi"]:
					g = maxf(g, v.z * sc * 0.6) if v.x == i and v.y == 0 else g
				draw_colored_polygon(PackedVector2Array([m.position + Vector2(g, 0), Vector2(m.end.x - g, m.position.y), Vector2(m.end.x, m.position.y + g), m.end, Vector2(m.position.x, m.end.y), m.position + Vector2(0, g)]) if g > 0.0
					else PackedVector2Array([m.position, Vector2(m.end.x, m.position.y), m.end, Vector2(m.position.x, m.end.y)]), inch if giro == 0 else Color(0.45, 0.36, 0.25))
	for q: Rect2i in d["passaggi"]:
		if CastelMalora.piano(Vector2(q.position) * 16.0) != pn:
			continue
		var vista := false
		for i in ss.size():
			vista = vista or (nota.call(i) and (ss[i] as Rect2i).grow(1).intersects(q))
		if vista:
			draw_rect(Rect2(base + Vector2(q.position) * sc, Vector2(q.size) * sc).grow(1.2), inch)
	for i in ss.size():
		var r: Rect2i = ss[i]
		if CastelMalora.piano(Vector2(r.get_center()) * 16.0) != pn:
			continue
		var t := [0.0, 0.0, 0.0, 0.0]
		for v: Vector3i in d["smussi"]:
			if v.x == i:
				t[v.y] = v.z * sc
		var a := base + Vector2(r.position) * sc
		var b := base + Vector2(r.end) * sc
		var p := PackedVector2Array()
		for v: Vector2 in [a + Vector2(0, t[0]), a + Vector2(t[0], 0), Vector2(b.x - t[1], a.y), Vector2(b.x, a.y + t[1]), b - Vector2(0, t[3]), b - Vector2(t[3], 0), Vector2(a.x + t[2], b.y), Vector2(a.x, b.y - t[2])]:
			if p.is_empty() or not p[-1].is_equal_approx(v):
				p.append(v)
		if p[0].is_equal_approx(p[-1]):
			p.remove_at(p.size() - 1)
		var chiusa := p.duplicate()
		chiusa.append(p[0])
		if not nota.call(i):
			draw_polyline(chiusa, Color(inch, 0.22), 1.0)
			continue
		draw_colored_polygon(p, Color(0.8, 0.72, 0.56) if i != _stanza_malora() else Color(0.86, 0.66, 0.5))
		draw_polyline(chiusa, inch, 3.0)
	for q: Rect2i in d["passaggi"]:      # i varchi aperti nel muro
		if CastelMalora.piano(Vector2(q.position) * 16.0) != pn:
			continue
		for i in ss.size():
			if nota.call(i) and (ss[i] as Rect2i).grow(1).intersects(q):
				draw_rect(Rect2(base + Vector2(q.position) * sc, Vector2(q.size) * sc).grow_individual(0.0 if q.size.y > q.size.x or q.size.x == 2 and q.size.y == 2 else 1.6, 0, 0, 0), Color(0.74, 0.65, 0.49))
				break
	var legenda: Array[String] = []
	var fz := _fs(8)
	for i in ss.size():      # i nomi, a capo parola per parola; dove non ci stanno un numero e la legenda
		var r: Rect2i = ss[i]
		if not nota.call(i) or CastelMalora.piano(Vector2(r.get_center()) * 16.0) != pn:
			continue
		var nome := Loc.t(str(d["nomi"][i]))
		var righe: Array[String] = []
		var largo := 0.0
		for w in nome.split(" "):
			if not righe.is_empty() and font.get_string_size(righe[-1] + " " + w, HORIZONTAL_ALIGNMENT_LEFT, -1, fz).x < r.size.x * sc - 5.0:
				righe[-1] += " " + w
			else:
				righe.append(w)
			largo = maxf(largo, font.get_string_size(righe[-1], HORIZONTAL_ALIGNMENT_LEFT, -1, fz).x)
		if largo > r.size.x * sc - 4.0 or righe.size() * 9.0 > r.size.y * sc - 2.0:
			legenda.append(nome)
			righe = [str(legenda.size())]
		var c := base + (Vector2(r.position) + Vector2(r.size) * 0.5) * sc
		if righe.size() == 1 and r.size.x <= 7:      # nelle torri la scala sta in mezzo
			c.y += 2.4 * sc
		elif (d["punti"] as Array).any(func(p): return p["k"] == "scala" and r.has_point(Vector2i((p["pos"] / 16.0).floor()))):      # sotto il segno della scala
			c.y += 9.0
		for k in righe.size():
			var lw := font.get_string_size(righe[k], HORIZONTAL_ALIGNMENT_LEFT, -1, fz).x
			draw_string(font, Vector2(c.x - lw * 0.5, c.y + 3.0 + (k - (righe.size() - 1) * 0.5) * 9.0).round(), righe[k], HORIZONTAL_ALIGNMENT_LEFT, -1, fz, Color(0.2, 0.1, 0.07))
	var ll := 0.0
	for k in legenda.size():
		ll = maxf(ll, font.get_string_size("%d %s" % [k + 1, legenda[k]], HORIZONTAL_ALIGNMENT_LEFT, -1, fz).x)
	for k in legenda.size():
		draw_string(font, Vector2(foglio.end.x - 6.0 - ll, foglio.end.y - 8 - (legenda.size() - 1 - k) * 10.0), "%d %s" % [k + 1, legenda[k]], HORIZONTAL_ALIGNMENT_LEFT, -1, fz, Color(0.2, 0.1, 0.07))
	for p: Dictionary in d["punti"]:
		var pp: Vector2 = p["pos"]
		if CastelMalora.piano(pp) != pn:
			continue
		var s: Vector2 = base + pp / 16.0 * sc
		if p["k"] == "porta":
			var acc := false
			for i in ss.size():
				acc = acc or (nota.call(i) and (ss[i] as Rect2i).grow(3).has_point(Vector2i((pp / 16.0).floor())))
			if acc:
				var oriz: bool = absf(sin(float(p["yaw"]))) < 0.7
				var g := Vector2(2.0 * sc, 3.0) if oriz else Vector2(3.0, 2.0 * sc)
				var aperta: bool = (CastelMalora.stato(main)["aperte"] as Dictionary).has(p["nome"])
				draw_rect(Rect2(s - g * 0.5, g), Color(0.3, 0.42, 0.22) if aperta else (Color(0.62, 0.08, 0.06) if str(p.get("chiave", "")) != "" or int(p.get("chiavistello", -1)) >= 0 else inch))
		elif p["k"] == "scala":
			for i in ss.size():
				if nota.call(i) and (ss[i] as Rect2i).has_point(Vector2i((pp / 16.0).floor())):
					var su: bool = CastelMalora.piano(CastelMalora.punto(str(p["a"]))["pos"]) != 2 and pn != 1
					draw_rect(Rect2(s - Vector2(5, 4), Vector2(10, 8)), inch)
					for k in 4:
						draw_rect(Rect2(s + Vector2(-4 + k * 2, (3 - (k + 1) * 1.6) if su else (-3 + k * 1.6)), Vector2(1.4, 1.0)), Color(0.95, 0.8, 0.45))
	if pn == qui:
		var e: Vector2 = base + main.player.position / 16.0 * sc
		draw_circle(e, 4.0, inch)
		draw_circle(e, 2.6, Color(1, 1, 1) if fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.7 else Color(0.8, 0.2, 0.15))
	var ly := size.y - 12.0
	var lx := 14.0
	for v: Array in [["CHIUSA A CHIAVE", Color(0.7, 0.12, 0.08)], ["APERTA", Color(0.4, 0.56, 0.3)], ["SCALA", Color(0.95, 0.8, 0.45)]]:
		draw_rect(Rect2(lx, ly - 6, 5, 5), v[1])
		_txt(str(v[0]), Vector2(lx + 8, ly), Color(0.85, 0.8, 0.7))
		lx += 8.0 + font.get_string_size(Loc.t(str(v[0])).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, _fs(8)).x + 5.0
	_tasti([["E", "A", "ALTRO PIANO"], ["M", "B", "CHIUDI"]], ly, lx, size.x - lx - 4.0)


func _stanza_malora() -> int:
	return CastelMalora.istanza.stanza if CastelMalora.istanza != null else -1


## scritta accanto a un segno della mappa: a destra, oppure a sinistra se uscirebbe dal riquadro
func _map_label(t: String, at: Vector2, col: Color, box: Rect2) -> void:
	var w := font.get_string_size(Loc.t(t).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, _fs(8)).x      # come lo disegna _txt
	var x := at.x + 7.0
	if x + w > box.end.x - 2.0:
		x = at.x - 7.0 - w
	x = clampf(x, box.position.x + 3.0, maxf(box.position.x + 3.0, box.end.x - 3.0 - w))      # mai fuori dal riquadro, ne' a destra ne' a sinistra
	_txt(t, Vector2(x, clampf(at.y + 3.0, box.position.y + 8.0, box.end.y - 2.0)), col)


func _travel() -> void:
	_velo()
	var r := Rect2(size.x / 2 - 160, 18, 320, 234)
	_panel(r)
	_titolo("VIAGGIO RAPIDO", r, 26)
	var n: int = main.travel_list.size()
	var first := clampi(main.travel_sel - 5, 0, maxi(0, n - 11))
	for k in range(first, mini(n, first + 11)):
		var y := r.position.y + 50.0 + (k - first) * 15.0
		var sel: bool = k == main.travel_sel
		if sel:
			_scelta(Rect2(r.position.x + 12, y - 10, r.size.x - 24, 13))
		_rombo(r.position.x + 22, y - 4, Color(1.0, 0.6, 0.25) if sel else GOLD_D)
		_txt(main.travel_label(main.travel_list[k]), Vector2(r.position.x + 32, y), Color(1, 0.92, 0.6) if sel else Color(0.78, 0.74, 0.88))
	_tasti([["SU/GIU", "SU/GIU", "SCEGLI"], ["INVIO", "A", "VIAGGIA"], ["ESC", "B", "INDIETRO"]], r.end.y - 8, r.position.x, r.size.x)


## la scritta del gioco, a pixel e sfumata (tools/trailer/logo.py), centrata con l'alto in "y"
var _logo_tex: Texture2D       # va tenuta: rilasciata subito, al suo posto esce un rettangolo bianco


func _logo(y: float) -> void:
	if _logo_tex == null:
		_logo_tex = load("res://assets/ui/titolo.png")
	draw_texture(_logo_tex, Vector2(roundf((size.x - _logo_tex.get_width()) * 0.5) + 3.0, y))      # +3: si centrano le lettere, l'ombra sporge a destra


## Night of the Living Debt: la scelta a ogni alba e il riepilogo (debito_notte.gd)
func _alba() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.0, 0.04, 0.96))
	_txt("SPUNTA L'ALBA", Vector2(0, 58), Color(0.95, 0.72, 0.3), 22, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	_txt("NOTTE %d SUPERATA" % NightDebt.notte, Vector2(0, 92), Color(0.88, 0.84, 0.95), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	_txt("BOTTINO IN GIOCO %d" % NightDebt.bottino, Vector2(0, 108), Color(1, 0.8, 0.4), 12, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	var righe := ["UN'ALTRA NOTTE", "INCASSO E TORNO"]
	for i in 2:
		var y := 148.0 + i * 18
		if i == NightDebt.scelta:
			_voce_centrata(righe[i], y)
		else:
			_txt(righe[i], Vector2(0, y), Color(0.72, 0.7, 0.82), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	_txt("SE CADI PERDI TUTTO IL BOTTINO", Vector2(0, 200), Color(0.75, 0.5, 0.55), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	_tasti([["SU/GIU", "SU/GIU", "SCEGLI"], ["INVIO", "A", "CONFERMA"]], 255)


func _fine_debito() -> void:
	var f: Dictionary = NightDebt.fine
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.0, 0.04, 0.97))
	_txt("DEBITO SALDATO" if f["salvo"] else "IL DEBITO TI HA PRESO", Vector2(0, 60), Color(0.95, 0.72, 0.3) if f["salvo"] else Color(0.85, 0.15, 0.2), 18, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	var y := 104.0
	for ln in ["NOTTE %d" % int(f["notte"]), "NEMICI UCCISI  %d" % int(f["uccisi"]), "INCASSATO  %d" % int(f["bottino"]), "IN BANCA  %d" % int(f["banca"])]:
		_txt(ln, Vector2(0, y), Color(0.88, 0.84, 0.95), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		y += 16.0
	if not f["salvo"] and not (main.meta.get("eco", {}) as Dictionary).is_empty():
		_txt("IL TUO ECO CUSTODISCE CIO' CHE HAI PERSO", Vector2(0, y + 10), Color(0.7, 0.6, 1.0), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	_txt("PREMI UN TASTO", Vector2(0, size.y - 24), Color(0.7, 0.68, 0.8), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)


const TIT_PASSO := 16.0       # le voci del menu iniziale stanno dentro la bolla grande (titolo.gd)
const LOGO_SHADER := """shader_type canvas_item;
uniform float k = 0.0;
uniform float t = 0.0;
float h(float x) { return fract(sin(x * 127.1) * 43758.5453); }
void fragment() {
	float passo = floor(t * 24.0);
	float riga = floor(UV.y * 11.0);
	vec2 uv = UV + vec2((h(riga + passo * 7.3) - 0.5) * step(0.5, h(riga * 3.1 + passo)) * k * 0.12, 0.0);
	COLOR = texture(TEXTURE, uv) * step(0.0, uv.x) * step(uv.x, 1.0);
}"""
var _logo_nodo: TextureRect


## riga della prima voce: il gruppo sta sempre in mezzo al quadrante
static func titolo_y(quante: int) -> float:
	return roundf(Titolo.CENTRO.y + 5.0 - (quante - 1) * TIT_PASSO * 0.5)


## il nodo del logo vive solo nel titolo: parte da dove sta nello splash e sale
func _logo_giro() -> void:
	var on: bool = main.state == "title"
	if _logo_nodo == null:
		if not on:
			return
		_logo_nodo = TextureRect.new()
		_logo_nodo.texture = load("res://assets/ui/titolo.png")
		_logo_nodo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sh := Shader.new()
		sh.code = LOGO_SHADER
		var m := ShaderMaterial.new()
		m.shader = sh
		_logo_nodo.material = m
		add_child(_logo_nodo)
	_logo_nodo.visible = on
	if on:
		var v := Titolo.viva
		var a := v.arrivo if v != null else 1.0
		var ts := _logo_nodo.texture.get_size()
		_logo_nodo.position = Vector2(roundf((size.x - ts.x) * 0.5) + 3.0, roundf(lerpf(116.0, 12.0, a)))      # +3: si centrano le lettere, l'ombra sporge a destra
		(_logo_nodo.material as ShaderMaterial).set_shader_parameter("k", v.strappo if v != null else 0.0)
		(_logo_nodo.material as ShaderMaterial).set_shader_parameter("t", v.t if v != null else 0.0)


func _title() -> void:
	var v := Titolo.viva
	if v == null:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.0, 0.04, 1.0))
	var a := clampf((v.arrivo - 0.6) / 0.4, 0.0, 1.0) if v != null else 1.0
	if a <= 0.0:
		return
	var cx := Titolo.CENTRO.x
	for q: Array in [["XII", -52.0], ["VI", 62.0]]:
		_txt(q[0], Vector2(0, Titolo.CENTRO.y + float(q[1])), Color(0.55, 0.72, 0.88, a * 0.75), 8, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	var opts: Array = main.title_options()
	var y0 := titolo_y(opts.size())
	for i in opts.size():
		var y := y0 + i * TIT_PASSO
		var t := Loc.t(str(opts[i])).to_upper()
		_gia[t] = true
		var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs(9)).x
		if i == main.title_sel:      # la voce colpita dal fulmine: porpora del titolo dietro, cromo dorato sopra
			var luce := 0.62 + (v.scossa * 0.38 if v != null else 0.0) + 0.06 * sin(Time.get_ticks_msec() * 0.006)
			var fondo := Color(0.42, 0.05, 0.30, luce * a)
			_sfuma(Rect2(cx - w * 0.5 - 20, y - 10, w * 0.5 + 20, 13), Color(fondo, 0.0), fondo, true)
			_sfuma(Rect2(cx, y - 10, w * 0.5 + 20, 13), fondo, Color(fondo, 0.0), true)
			_txt(t, Vector2(0, y), Color(1.0, 0.90, 0.62, a), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
			if v != null:
				v.scelta = Vector2(cx - w * 0.5 - 8.0, y - 4.0)
		else:
			_txt(t, Vector2(0, y), Color(0.66, 0.74, 0.90, a), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	_txt("...a proposito di un ufo e uno stregone", Vector2(0, 68), Color(0.66, 0.62, 0.80, a), 8, HORIZONTAL_ALIGNMENT_CENTER, size.x)      # sottotitolo provvisorio
	var s: Dictionary = main.title_save
	var sotto := ""
	if main.run_mode:
		var bt := int(main.meta["best"])
		sotto = "Ceneri %d     Partite %d     Record %d:%02d" % [int(main.meta["ceneri"]), int(main.meta["runs"]), bt / 60, bt % 60]
	elif not s.is_empty():
		var pd: Dictionary = s["player"]
		sotto = "Livello %d   Ciclo %d   Diari %d" % [int(pd["lv"]), int(s.get("cycle", 0)) + 1, int(s.get("pages", 0))]
	if sotto != "":
		_txt(sotto, Vector2(0, 252), Color(1.0, 0.80, 0.48, a), 8, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	_tasti([["SU/GIU", "SU/GIU", "SCEGLI"], ["INVIO", "A", "CONFERMA"], ["F11", "", "SCHERMO INTERO"]], 264)


## voce scelta in mezzo allo schermo, fra due rombi
func _voce_centrata(s: String, y: float) -> void:
	var t := Loc.t(s).to_upper()
	_gia[t] = true
	var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	var c := roundf(size.x * 0.5)
	var l := roundf(tw * 0.5) + 26.0
	for lato in [0, 1]:
		var a := c - l if lato == 0 else c + tw * 0.5 + 4.0
		var ambra := Color(0.42, 0.25, 0.07, 0.9)
		_sfuma(Rect2(roundf(a), y - 10, 22, 13), Color(ambra, 0.0) if lato == 0 else ambra, ambra if lato == 0 else Color(ambra, 0.0), true)
	draw_rect(Rect2(c - roundf(tw * 0.5) - 4, y - 10, tw + 8, 13), Color(0.42, 0.25, 0.07, 0.9))
	_rombo(c - l - 4, y - 4, GOLD_L)
	_rombo(c + l + 4, y - 4, GOLD_L)
	_txt(t, Vector2(0, y), Color(1, 0.92, 0.6), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)


func _spirit_row(p: Player) -> void:
	var x := size.x - 18.0
	var y := size.y - 32.0
	for sp in p.spirits:
		var d: Dictionary = Spirit.DATA[sp["k"]]
		draw_texture_rect(Game.tex(str(d["spr"])), Rect2(x, y, 12, 12), false, Color(0.6, 1.0, 1.4, 0.85))
		_txt("%d" % int(sp["lv"]), Vector2(x + 8, y + 13), Color(0.7, 1.0, 1.0, 0.85))
		x -= 16.0


func _craft(p: Player) -> void:
	_velo()
	var r := Rect2(size.x / 2 - 200, 8, 400, 254)
	_panel(r)
	_titolo("FORGIA", r, 23)
	var x := r.position.x + 14
	# materiali: una casella per tipo, spenta se non se ne hanno
	for i in main.MAT_ORDER.size():
		var mid := str(main.MAT_ORDER[i])
		var n := int(p.mats.get(mid, 0))
		var q := Rect2(x + i * 53.5, r.position.y + 32, 50, 15)
		draw_rect(q, Color(0.1, 0.075, 0.15, 0.9))
		draw_rect(q, GOLD_D if n > 0 else Color(0.16, 0.12, 0.2), false, 1.0)
		draw_texture_rect(_mat_tex(mid), Rect2(q.position + Vector2(3, 1), Vector2(12, 12)), false, Color.WHITE if n > 0 else Color(1, 1, 1, 0.25))
		_txt("%d" % n, Vector2(q.position.x, q.position.y + 11), Color(0.92, 0.96, 0.82) if n > 0 else Color(0.42, 0.4, 0.5), 8, HORIZONTAL_ALIGNMENT_RIGHT, 45)
	# schede; il rombo verde segna quelle in cui si puo' creare qualcosa subito
	var pronte: Dictionary = Consigli.ricette(main)
	var ty := r.position.y + 63.0
	var tw := (r.size.x - 28.0) / Forge.TABS.size()
	for i in Forge.TABS.size():
		var on: bool = i == main.craft_tab
		var q := Rect2(x + i * tw, ty - 10, tw - 2, 14)
		draw_rect(q, Color(0.42, 0.25, 0.07, 0.95 if main.craft_row == 0 else 0.6) if on else Color(0.1, 0.075, 0.15, 0.8))
		if on:
			draw_rect(Rect2(q.position, Vector2(q.size.x, 1)), GOLD_L)
		var fl := _fit("UPGRADE" if (Forge.TABS[i] == "MODIFICA" and Loc.language() == Loc.EN) else str(Forge.TABS[i]), tw - 14.0)
		_gia[fl] = true
		_txt(fl, Vector2(q.position.x, ty), GOLD_L if on else Color(0.66, 0.64, 0.76), 8, HORIZONTAL_ALIGNMENT_CENTER, q.size.x)
		var tipo: String = {0: "arma", 2: "armatura", 4: "crono"}.get(i, "")
		if tipo != "" and pronte.has(tipo):
			_rombo(q.end.x - 5, q.position.y + 5, Color(0.5, 1.0, 0.6))
	draw_rect(Rect2(x, ty + 4, r.size.x - 30, 1), GOLD)
	# scelte (sinistra)
	var sl: Array = Forge.slots(main.craft_tab)
	var ids: Array = main.craft_ids()
	var y := r.position.y + 82.0
	for i in sl.size():
		var sel: bool = main.craft_row == i + 1
		var opts: Array = sl[i][1]
		var vi: int = clampi(int(main.craft_vals[main.craft_tab][i]), 0, opts.size() - 1)
		var dim: bool = main.craft_tab == 1 and i == 1 and str(ids[0]) != "infondi"
		if sel:
			_scelta(Rect2(x - 4, y - 10, 192, 14))
		_txt(str(sl[i][0]), Vector2(x + 2, y), Color(0.72, 0.7, 0.84) if not dim else Color(0.4, 0.4, 0.48))
		var val := str(opts[vi][1])
		_txt(("< %s >" % val) if sel else val, Vector2(x + 82, y), (Color(1, 0.92, 0.5) if sel else Color(0.92, 0.9, 1.0)) if not dim else Color(0.4, 0.4, 0.48), 8, HORIZONTAL_ALIGNMENT_CENTER, 104)
		y += 15.0
	var pv: Dictionary = main.craft_preview()
	var cost: Dictionary = pv["cost"]
	var bloccata: bool = str(pv.get("err", "")) != ""
	var ok: bool = main.craft_afford(cost) and not bloccata
	var csel: bool = main.craft_row == sl.size() + 1
	y += 2.0
	var bt := Rect2(x - 2, y - 9, 188, 17)
	if ok:
		draw_rect(bt, Color(0.12, 0.34, 0.16, 0.95) if csel else Color(0.09, 0.2, 0.12, 0.9))
	_frame(bt, csel, 0.0 if ok else 0.9)
	_txt("CREA" if ok else ("NON ANCORA POSSIBILE" if bloccata else "MANCANO MATERIALI"), Vector2(bt.position.x, y + 3),
		(Color(0.8, 1.0, 0.7) if csel else Color(0.62, 0.9, 0.62)) if ok else (Color(0.95, 0.5, 0.45) if csel else Color(0.62, 0.42, 0.45)), 8, HORIZONTAL_ALIGNMENT_CENTER, bt.size.x)
	# costo
	y += 23.0
	_sezione("COSTO", x, y, 184)
	y += 6.0
	var col := 0
	for k in cost:
		var have := int(p.mats.get(k, 0))
		var need := int(cost[k])
		var basta := have >= need
		draw_texture_rect(_mat_tex(str(k)) if str(k) in main.MAT_ORDER else Game.tex("ch_" + str(k)), Rect2(x + col * 94, y, 11, 11), false, Color.WHITE if basta else Color(1, 0.6, 0.6, 0.8))
		_txt("%d %s" % [need, str(main.MAT_NAMES[k])], Vector2(x + 14 + col * 94, y + 9), Color(0.75, 0.95, 0.7) if basta else Color(0.95, 0.45, 0.45))
		col += 1
		if col == 2:
			col = 0
			y += 12.0
	if cost.is_empty():
		_txt("NESSUNO", Vector2(x, y + 9), Color(0.6, 0.6, 0.7))
	# anteprima (destra)
	var pr := Rect2(r.position.x + 210, r.position.y + 72, 178, r.size.y - 94)
	_frame(pr, true, 0.85)
	var ry := pr.position.y + 15.0
	var ic: Variant = _forgia_icona(pv.get("item", {}))
	if ic != null:
		var ni := Rect2(pr.end.x - 33, pr.position.y + 7, 26, 26)
		_nicchia(ni, Color(0.55, 0.33, 0.16))
		draw_texture_rect(ic[0], Rect2(ni.position + Vector2(1, 1), Vector2(24, 24)), false, ic[1])
	var lines: Array = pv["lines"]
	for li in lines.size():
		for ln in _wrap(str(lines[li]), 22 if ry < pr.position.y + 36 else 27):
			if ry > pr.end.y - 6:
				break
			_txt(ln, Vector2(pr.position.x + 9, ry), GOLD_L if li == 0 else Color(0.86, 0.86, 0.96))
			ry += 10.0
	if bloccata:
		ry += 4.0
		for ln in _wrap(str(pv["err"]), 27):      # a capo come l'anteprima: da una riga sola usciva dal pannello
			_txt(ln, Vector2(pr.position.x + 9, ry), Color(0.95, 0.5, 0.45))
			ry += 10.0
	if main.craft_tab == 2:
		_txt("INDOSSATI: %d / 3" % p.armor.size(), Vector2(pr.position.x + 9, pr.end.y - 7), Color(0.6, 0.8, 1.0))
	_tasti([["Q/E", "LB/RB", "SCHEDA"], ["SU/GIU", "SU/GIU", "RIGA"], ["SIN/DES", "SX/DX", "SCEGLI"], ["INVIO", "A", "CREA"], ["ESC", "B", "ESCI"]], r.end.y - 8, r.position.x, r.size.x)


## [figura, tinta] di cio' che si sta per creare, o null
func _forgia_icona(it) -> Variant:
	if not it is Dictionary or (it as Dictionary).is_empty():
		return null
	match int(main.craft_tab):
		0, 1:
			return [Game.tex(Rpg.wicon(it)), Color.WHITE]
		2:
			return [Game.tex("ai_" + str(it["slot"])), ARM_COL.get(str(it.get("m", "pelle")), Color.WHITE)]
		4:
			var id := str(main.craft_ids()[0])
			return [Game.tex("ch_" + id), Color.WHITE] if id != "" else null
	var base := str((it.get("fx", {}) as Dictionary).get("base", ""))
	return [Game.tex("flask"), {"heal": BREW_COL["erba"], "mana": BREW_COL["fungo"]}.get(base, BREW_COL["carne"])]


const ARM_COL := {"pelle": Color(0.78, 0.56, 0.36), "osso": Color(0.92, 0.9, 0.78), "minerale": Color(0.72, 0.78, 0.9), "legna": Color(0.62, 0.44, 0.28)}
const BREW_COL := {"erba": Color(0.5, 1.0, 0.55), "carne": Color(1.0, 0.45, 0.45), "fungo": Color(0.6, 0.6, 1.2), "osso": Color(1.0, 0.95, 0.8)}
const QCOL := [Color(0.78, 0.78, 0.84), Color(0.78, 0.78, 0.84), Color(0.4, 0.65, 1.0), Color(0.4, 0.65, 1.0), Color(0.75, 0.45, 1.0), Color(1.0, 0.75, 0.25)]


## posizioni condivise fra disegno e clic: slot del personaggio, schede, caselle della borsa
func inv_layout() -> Dictionary:
	var lx := 14.0
	var slots: Array = [Rect2(lx + 4, 40, 22, 22), Rect2(lx + 4, 68, 22, 22),
		Rect2(lx + 122, 30, 22, 22), Rect2(lx + 122, 56, 22, 22), Rect2(lx + 122, 82, 22, 22)]
	for i in 4:
		slots.append(Rect2(lx + 4 + i * 26, 124, 22, 22))
	for i in 3:
		slots.append(Rect2(lx + 4 + i * 26, 220, 22, 22))
	var bx := lx + 170.0
	var tabs: Array = []
	for i in main.INV_TABS.size():
		tabs.append(Rect2(bx + i * 41.0 - 2, 11, 40, 12))
	var cells: Array = []
	for i in 36:
		cells.append(Rect2(bx + (i % 12) * 23.0, 28 + (i / 12) * 23.0, 21, 21))
	return {"lx": lx, "bx": bx, "slots": slots, "tabs": tabs, "cells": cells}


func inv_hit(pos: Vector2) -> Array:
	var L := inv_layout()
	for i in (L["tabs"] as Array).size():
		if (L["tabs"][i] as Rect2).has_point(pos):
			return ["tab", i]
	for i in (L["slots"] as Array).size():
		if (L["slots"][i] as Rect2).grow(1).has_point(pos):
			return ["slot", i]
	for i in (L["cells"] as Array).size():
		if (L["cells"][i] as Rect2).has_point(pos):
			return ["cell", i]
	return []


func _icon(e: Dictionary, r: Rect2, a := 1.0) -> void:
	match str(e["k"]):
		"w":
			draw_texture_rect(Game.tex(Rpg.wicon(e["w"])), r, false, Color(1, 1, 1, a))
		"a":
			draw_texture_rect(Game.tex("ai_" + str(e["a"]["slot"])), r, false, ARM_COL.get(str(e["a"].get("m", "pelle")), Color.WHITE) * Color(1, 1, 1, a))
		"b":
			if str(e["id"]).begins_with("b:chrono:"):
				draw_texture_rect(Game.tex("ch_" + str(e["id"]).substr(9)), r, false, Color(1, 1, 1, a))
				return
			draw_texture_rect(Game.tex("flask"), r, false, BREW_COL.get(main.brew_base(str(e["id"])), Color.WHITE) * Color(1, 1, 1, a))
		"m":
			var mid := str(e["id"])
			draw_texture_rect(Game.tex("mat_" + mid) if mid in ["pelle", "carne", "osso"] else Game.tex("res_" + mid), r, false, Color(1, 1, 1, a))
		"r":
			draw_texture_rect(Game.tex("relic_" + str(e["id"])), r, false, Color(1, 1, 1, a))


func _rcol(e: Dictionary) -> Color:
	match str(e["k"]):
		"w":
			return Rpg.RARITY[int(e["w"]["r"])]["c"]
		"a":
			return QCOL[clampi(int(e["a"].get("q", 1)), 0, 5)]
		"r":
			return Color(1.0, 0.75, 0.25)
	return Color(0.86, 0.86, 0.96)


func _slot(r: Rect2, label: String, e, sel := false) -> void:
	draw_rect(r.grow(1), OUTLINE)
	draw_rect(r, Color(0.09, 0.06, 0.13, 0.95))
	if e == null:
		var lt := Loc.t(label).to_upper()      # l'etichetta non deve uscire dallo slot (in inglese WEAPON/HELMET sono piu' larghe)
		var maxc := maxi(3, int((r.size.x + 5.0) / 6.0))
		if lt.length() > maxc:
			lt = lt.substr(0, maxc)
		_gia[lt] = true
		_txt(lt, Vector2(r.position.x, r.position.y + r.size.y / 2 + 3), Color(0.36, 0.33, 0.45), 8, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	else:
		draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), _rcol(e) * Color(1, 1, 1, 0.8))
		_icon(e, Rect2(r.position + (r.size - Vector2(16, 16)) / 2, Vector2(16, 16)))
		if e.has("n") and str(e["k"]) == "b":
			_txt("%d" % int(e["n"]), Vector2(r.position.x + 14, r.end.y - 1), Color(1, 0.9, 0.6))
	if sel:
		draw_rect(r.grow(2), GOLD_L, false, 1.0)


func _inv(p: Player) -> void:
	var L := inv_layout()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.0, 0.03, 0.72))   # il mondo resta visibile: non e' una pausa
	var r := Rect2(6, 6, size.x - 12, size.y - 12)
	_panel(r)
	var lx: float = L["lx"]
	var sl: Array = L["slots"]
	var s0: bool = main.inv_side == 0
	# ---- personaggio
	_sezione("EQUIPAGGIAMENTO", lx, 19, 154)
	_nicchia(Rect2(lx + 34, 25, 80, 80), Color(0.3, 0.3, 0.52))
	var cx := lx + 74.0
	var td_hero: Texture2D = Disegni.ritratto_giocatore(str(p.cls), str(p.weapon()["f"]), 80)   # disegnato, con l'arma in mano
	if td_hero == null:
		td_hero = _td_tex(str(Rpg.CLASSES[p.cls]["spr"]))
	if td_hero != null:
		# con la grafica 3D il personaggio e' mostrato come in gioco (visto dall'alto, con la sua arma)
		draw_texture_rect(td_hero, Rect2(cx - 40, 24, 80, 80), false)
	else:
		draw_texture_rect(Game.tex(str(Rpg.CLASSES[p.cls]["spr"]) + "_b"), Rect2(cx - 30, 34, 60, 60), false)
		draw_set_transform(Vector2(cx + 16, 73), 0.18, Vector2(2.4, 2.4))
		draw_texture(Game.tex(str(p.weapon().get("hs", "hw_" + str(p.weapon()["f"])))), Vector2(-12, -18))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var labels := ["ARMA", "ARMA", "ELMO", "TORSO", "GAMBE", "-", "-", "-", "-", "-", "-", "-"]
	for i in 12:
		_slot(sl[i], labels[i], main.inv_slot_entry(i), s0 and main.inv_slot == i)
	_txt("1" if p.wcur != 0 else ">", Vector2(lx - 4, 54), Color(0.6, 0.58, 0.7) if p.wcur != 0 else GOLD_L)
	_txt("2" if p.wcur != 1 else ">", Vector2(lx - 4, 82), Color(0.6, 0.58, 0.7) if p.wcur != 1 else GOLD_L)
	_sezione("CINTURA  (Z / X)", lx, 119, 154)
	_sezione("RELIQUIE  (MAX 3)", lx, 215, 154)
	var sy := 160.0
	draw_rect(Rect2(lx, sy - 7, 154, 1), GOLD_D)
	var stats: Array = [["VITA", "%d" % int(p.max_hp)], ["STAMINA", "%d" % int(p.max_st)], ["MANA", "%d" % int(p.max_mana)],
		["DIFESA", "%d%%" % int(round(p.arm("df") * 100.0))], ["DANNO", "%.1f" % p.dmg()], ["CRITICO", "%.0f%%" % (p.crit * 100.0)],
		["VELOCITA'", "%+d%%" % int(round(p.arm("mv") * 100.0))], ["SPINE", "%d%%" % int(round(p.arm("th") * 100.0))]]
	for i in stats.size():
		var px := lx + (i % 2) * 78.0
		_txt(stats[i][0], Vector2(px, sy + 4 + (i / 2) * 11), Color(0.66, 0.64, 0.78))
		_txt(stats[i][1], Vector2(px, sy + 4 + (i / 2) * 11), Color(0.92, 0.92, 1.0), 8, HORIZONTAL_ALIGNMENT_RIGHT, 72)
	draw_rect(Rect2(lx + 160, r.position.y + 6, 1, r.size.y - 12), GOLD_D)
	# ---- borsa
	var bx: float = L["bx"]
	for i in main.INV_TABS.size():
		var tr: Rect2 = L["tabs"][i]
		var on: bool = i == main.inv_tab
		draw_rect(tr, Color(0.42, 0.25, 0.07, 0.95) if on else Color(0.1, 0.075, 0.15, 0.8))
		if on:
			draw_rect(Rect2(tr.position, Vector2(tr.size.x, 1)), GOLD_L)
		var tl := _fit(str(main.INV_TABS[i]), tr.size.x - 1.0)
		_gia[tl] = true
		_txt(tl, Vector2(tr.position.x, tr.position.y + 9), GOLD_L if on else Color(0.6, 0.58, 0.7), 8, HORIZONTAL_ALIGNMENT_CENTER, tr.size.x)
	var lst: Array = main.inv_list(main.inv_tab)
	for i in 36:
		var cr: Rect2 = L["cells"][i]
		var li: int = i + main.inv_scroll * 12
		draw_rect(cr, Color(0.07, 0.05, 0.11, 0.9))
		draw_rect(cr, Color(0.25, 0.19, 0.3, 0.8), false, 1.0)
		if li < lst.size():
			var e: Dictionary = lst[li]
			draw_rect(cr.grow(-1), Color(_rcol(e), 0.05))
			draw_rect(Rect2(cr.position.x, cr.end.y - 2, cr.size.x, 2), _rcol(e) * Color(1, 1, 1, 0.7))
			_icon(e, Rect2(cr.position + Vector2(2.5, 2), Vector2(16, 16)), 0.55 if str(e["k"]) == "m" else 1.0)
			if e.has("n") and int(e["n"]) > 1:
				_txt("%d" % int(e["n"]), Vector2(cr.position.x + 1, cr.end.y - 1), Color(1, 0.95, 0.8), 8, HORIZONTAL_ALIGNMENT_RIGHT, 19)
			if e.get("eq", false):
				_txt("E", Vector2(cr.position.x + 2, cr.position.y + 8), Color(0.55, 1.0, 0.7))
		if li == main.inv_cell and not s0:
			draw_rect(cr.grow(1), GOLD_L, false, 1.0)
	var dy: float = (L["cells"][35] as Rect2).end.y + 9.0
	var more: int = lst.size() - (main.inv_scroll + 3) * 12
	_txt(("ALTRO SOTTO (%d)   " % more if more > 0 else "") + "BORSA %d / %d" % [p.bag_used(), p.BAG_MAX], Vector2(bx, dy - 1),
		Color(0.9, 0.5, 0.45) if p.bag_free() <= 0 else Color(0.5, 0.48, 0.6), 8, HORIZONTAL_ALIGNMENT_RIGHT, r.end.x - bx - 8)
	dy += 4
	var dr := Rect2(bx - 2, dy, r.end.x - bx - 6, r.end.y - dy - 18)
	_frame(dr, true, 0.92)
	var sel = main.inv_selected()
	if sel != null:
		_detail(p, sel, dr)
	_tasti([["INVIO", "A", "EQUIPAGGIA" if not s0 else "TOGLI"], ["X", "X", "SMONTA"], ["G", "Y", "GETTA"], ["Q/E", "LB/RB", "SCHEDA"], ["TAB", "", "LATO"], ["I", "B", "CHIUDI"]],
		r.end.y - 5, r.position.x, r.size.x)


func _detail(p: Player, e: Dictionary, dr: Rect2) -> void:
	_nicchia(Rect2(dr.position + Vector2(6, 6), Vector2(18, 18)), Color(_rcol(e), 1.0).darkened(0.5))
	_icon(e, Rect2(dr.position + Vector2(7, 7), Vector2(16, 16)))
	var lines: Array = []
	var title := ""
	var sub := ""
	match str(e["k"]):
		"w":
			title = Rpg.wname(e["w"]).to_upper()
			sub = "%s  -  %s" % [str(Rpg.FAM[e["w"]["f"]]["n"]).to_upper(), Rpg.RARITY[int(e["w"]["r"])]["n"]]
			lines = Forge.wlines(e["w"])
		"a":
			title = str(e["a"]["n"])
			sub = "%s  -  QUALITA' %d" % [Forge.PIECE_N[e["a"]["slot"]], int(e["a"].get("q", 1))]
			lines = Forge.alines(e["a"]["st"])
		"b":
			var id := str(e["id"])
			title = main.item_name(id)
			sub = "POZIONE  x%d%s" % [int(e["n"]), "   (NELLA CINTURA)" if e.get("eq", false) else ""]
			if p.brews.has(id):
				lines = Forge.brew_lines(p.brews[id]["fx"])
			else:
				for rc in main.RECIPES:
					if rc["id"] == id:
						lines = [str(rc["d"])]
		"r":
			var inf: Dictionary = Relics.info(str(e["id"]))
			title = str(inf["n"]).to_upper()
			sub = "RELIQUIA  x%d   %s" % [int(e["n"]), "INDOSSATA" if e.get("eq", false) else "NON ATTIVA"]
			lines = _wrap(Loc.t(str(inf["d"])).to_upper(), 40)
		"m":
			title = str(main.MAT_NAMES[e["id"]])
			sub = "MATERIALE  x%d" % int(e["n"])
			lines = ["SI USA ALLA FORGIA DEL FALO' (C)", "NON OCCUPA SPAZIO NELLA BORSA"]
	_txt(title, Vector2(dr.position.x + 28, dr.position.y + 12), _rcol(e))
	_txt(sub, Vector2(dr.position.x + 28, dr.position.y + 22), Color(0.6, 0.58, 0.72))
	var ly := dr.position.y + 36.0
	for ln in lines:
		if ly > dr.end.y - 4:
			break
		_txt(str(ln), Vector2(dr.position.x + 8, ly), Color(0.88, 0.88, 0.98))
		ly += 10.0
	if main.inv_side == 1 and str(e["k"]) in ["w", "a"]:
		var cmp: Array = main.inv_compare(e)
		var cxx := dr.position.x + 140
		_txt("RISPETTO ALL'INDOSSATO", Vector2(cxx, dr.position.y + 36), Color(0.6, 0.58, 0.72))
		var cy := dr.position.y + 46.0
		if cmp.is_empty():
			_txt("UGUALE", Vector2(cxx, cy), Color(0.7, 0.7, 0.8))
		for c in cmp:
			if cy > dr.end.y - 4:
				break
			var up: bool = float(c[1]) >= 0.0
			_txt(str(c[0]) + "  " + str(c[2]), Vector2(cxx, cy), Color(0.5, 1.0, 0.6) if up else Color(1.0, 0.45, 0.45))
			cy += 10.0
		var sv: Dictionary = main.salvage_of(e)
		var parts: Array = []
		for k in sv:
			parts.append("%d %s" % [int(sv[k]), str(main.MAT_NAMES[k])])
		_txt("SMONTANDO: " + (", ".join(parts) if not parts.is_empty() else "NULLA"), Vector2(dr.position.x + 8, dr.end.y - 4), Color(0.6, 0.75, 0.6))


func _mat_row(p: Player) -> void:
	var sig := ""
	for mid2 in main.MAT_ORDER:
		sig += "%s%d," % [str(mid2), int(p.mats.get(mid2, 0))]
	if sig != _mat_sig:
		if _mat_sig != "":
			_mat_t = 4.0
		_mat_sig = sig
	_mat_t = maxf(0.0, _mat_t - get_process_delta_time())
	var ma := clampf(_mat_t / 1.0, 0.0, 1.0)
	var x := 6.0
	var y := size.y - 66.0
	for mid in main.MAT_ORDER:
		if ma <= 0.0:
			break
		var n := int(p.mats.get(mid, 0))
		if n <= 0:
			continue
		draw_texture(Game.tex("mat_" + str(mid)) if mid in ["pelle", "carne", "osso"] else Game.tex("res_" + str(mid)), Vector2(x, y), Color(1, 1, 1, 0.95 * ma))
		_txt("%d" % n, Vector2(x + 12, y + 12), Color(0.9, 0.95, 0.8, ma))
		x += 24.0
	var bx := 0.0
	var bt := ""
	for bk in p.buffs:
		bt += "%s %d:%02d   " % [Forge.buff_name(str(bk)), int(p.buffs[bk]) / 60, int(p.buffs[bk]) % 60]
	if bt != "":
		_txt(bt.strip_edges(), Vector2(0, 60), Color(0.7, 1.0, 0.85), 8, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 6)


var _dlg_zone: Array = []      # [Rect2, indice] di ogni risposta disegnata
var _dlg_box := Rect2()


## la risposta del dialogo sotto quel punto, -1 se nessuna
func dialogo_a(pos: Vector2, quante: int) -> int:
	if quante == 1:
		return 0 if _dlg_box.has_point(pos) else -1
	for z: Array in _dlg_zone:
		if (z[0] as Rect2).has_point(pos):
			return int(z[1])
	return -1


func _dialog() -> void:
	var d: Dictionary = main.dlg
	_dlg_zone = []
	if d.is_empty():
		return
	var lines: Array = _wrap(str(d["text"]), 66)
	var opts: Array = d["opts"]
	# le opzioni vanno a capo se non stanno in una riga (misurate sul testo, non a passo fisso)
	var righe: Array = [[]]
	var w_riga := 0.0
	var larg := size.x - 40.0 - 24.0
	for i in opts.size():
		var tw := font.get_string_size("> " + Loc.t(str(opts[i])).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, _fs(8)).x + 14.0
		if w_riga > 0.0 and w_riga + tw > larg:
			righe.append([])
			w_riga = 0.0
		(righe[-1] as Array).append([i, w_riga, tw])
		w_riga += tw
	var h := maxf(96.0, 32.0 + lines.size() * 10.0 + 10.0 + righe.size() * 11.0)
	var r := Rect2(20, 254.0 - h, size.x - 40, h)
	_dlg_box = r
	_frame(r, true, 0.97)
	_rombo(r.position.x + 14, r.position.y + 11, GOLD_L)
	_txt(str(d["head"]), Vector2(r.position.x + 22, r.position.y + 15), Color(1, 0.82, 0.4))
	_tasti([["INVIO", "A", "CONFERMA"], ["ESC", "B", "CHIUDI"]], r.position.y + 15, r.end.x - 172, 166)
	draw_rect(Rect2(r.position.x + 10, r.position.y + 20, r.size.x - 20, 1), GOLD_D)
	var ly := r.position.y + 32.0
	for ln in lines:
		_txt(ln, Vector2(r.position.x + 12, ly), Color(0.9, 0.88, 0.98))
		ly += 10.0
	var oy := r.end.y - 12.0 - (righe.size() - 1) * 11.0
	for riga: Array in righe:
		for o: Array in riga:
			var sel: bool = int(o[0]) == int(d["sel"])
			var otxt := "  " + Loc.t(str(opts[int(o[0])]))
			_dlg_zone.append([Rect2(r.position.x + 12.0 + float(o[1]), oy - 9, float(o[2]) - 2, 11), int(o[0])])
			if sel:
				_scelta(Rect2(r.position.x + 12.0 + float(o[1]), oy - 9, float(o[2]) - 2, 11))
			_gia[otxt] = true
			_txt(otxt, Vector2(r.position.x + 12.0 + float(o[1]), oy), Color(1, 0.92, 0.5) if sel else Color(0.65, 0.63, 0.78))
		oy += 11.0

var _rel_sig := ""
var _rel_t := 0.0


func _relic_row(p: Player, y := -1.0, always := false) -> void:
	var sig := str(p.relics)
	if sig != _rel_sig:
		if _rel_sig != "":
			_rel_t = 4.0
		_rel_sig = sig
	_rel_t = maxf(0.0, _rel_t - get_process_delta_time())
	var ra := 1.0 if always else clampf(_rel_t, 0.0, 1.0)
	if ra <= 0.0:
		return
	var x := 6.0
	if y < 0.0:
		y = size.y - 86.0
	for rr in Relics.LIST:
		var n := p.rl(str(rr["id"]))
		if n <= 0:
			continue
		draw_texture(Game.tex("relic_" + str(rr["id"])), Vector2(x, y), Color(1, 1, 1, ra))
		if n > 1:
			_txt("x%d" % n, Vector2(x + 11, y + 14), Color(1.0, 0.9, 0.6, ra))
		x += 26.0 if n > 1 else 16.0


func _item_line(p: Player) -> void:
	var id: String = main.item_current()
	if id == "":
		return
	var txt := "%s: CAMBIA  %s: %s  %s  x%d" % [main.cmd("item_next"), main.cmd("item_use"), "EVOCA" if id.begins_with("anima:") else "USA", main.item_name(id), 1 if id.begins_with("anima:") else int(p.items.get(id, 0))]
	var n: int = main.item_ids().size()
	if n > 1:
		txt += "  (+%d)" % (n - 1)
	_txt(txt, Vector2(5, size.y - 25), Color(0.78, 0.95, 0.82, 0.8))


## scorrimento laterale: i comandi nei primi secondi e la vita del cavaliere che sbarra la strada
## la scalata: quanto manca al fulmine, i comandi all'inizio e la caduta, con lo stile del resto del gioco
func _climb_extra(c: ClimbTower) -> void:
	if c.over == "dead":
		var a: float = clampf((ClimbTower.DEAD_TIME - c.over_t) / 1.2, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0, 0.01, 0.78 * a))
		_txt("GAME OVER", Vector2(0, 142), Color(0.85, 0.12, 0.16, a), 26, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		if c.rules.boss.active():
			_continua(c.over_t, ClimbTower.DEAD_TIME, a)
		return
	var x := size.x * 0.5 - 55.0
	var boss: ClimbBoss = c.rules.boss
	if boss.active():
		if boss.engaged() and (boss.state != "rise" or boss.state_t >= ClimbBoss.ROAR_AT):
			x = size.x * 0.5 - 85.0
			_txt("GIGOWATT", Vector2(0, 12), Color(1.0, 0.72, 0.58), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
			_bar(Vector2(x, 17), 170, 5, clampf(boss.hp / boss.max_hp, 0.0, 1.0), Color(0.72, 0.12, 0.15))
		var hint := "SCHIVA, E ASPETTA CHE SI CALI A SUONARE"
		match boss.state:
			"slam_tel", "slam", "stuck":
				hint = "IL FULMINE TI SEGUE: ESCI DAL CERCHIO"
			"sweep_tel", "sweep":
				hint = "IL PENDOLO: ESCI DALLA FASCIA O SALTA"
			"toll_tel", "toll":
				hint = "SALTA LE ONDE"
			"open":
				hint = "COLPISCI GLI ISOLATORI"
			"collapse":
				hint = "LO REGGE SOLO LA CORRENTE"
			"dead":
				hint = "PRENDI IL FULMINE"
		if boss.state != "rise" and not boss.got_bolt:      # preso il fulmine, l'invito non serve piu'
			_txt(hint, Vector2(0, 32), Color(1.0, 0.86, 0.62), 7, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		if boss.state == "rise":      # i comandi del duello, mentre il custode si alza
			_txt("WASD MUOVI  SPAZIO SALTA  SHIFT ROTOLA" if not main.use_pad else "LS MUOVI  A SALTA  B ROTOLA",
					Vector2(0, 32), Color(0.85, 0.9, 1.0), 7, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		return
	else:
		_txt("FULMINE  %d%%" % int(c.climbed() * 100.0), Vector2(x, 14), Color(0.72, 0.9, 1.0), 8)
		_bar(Vector2(x, 18), 110, 4, c.climbed(), Color(0.28, 0.8, 1.0))
	var task: String = c.rules.puzzles.hint()      # il compito del tratto resta scritto finche' non e' risolto
	if task != "":
		_txt(task, Vector2(0, size.y - 58), Color(1.0, 0.9, 0.6), 7, HORIZONTAL_ALIGNMENT_CENTER, size.x)      # in basso: in alto si pesta con la vita
	if c.hud_clock < 18.0:
		var keys := "LS CORRI E SCALE  A SALTA  RB MAGIA  Y FRATTURA  X FIALA  SELECT SCENDI" if main.use_pad else "A D CORRI  W S SCALE  SPAZIO SALTA  CLICK MAGIA  E FRATTURA  Q FIALA  BACKSPACE SCENDI"
		_txt(keys, Vector2(0, size.y - 46), Color(1.0, 0.95, 0.75), 7, HORIZONTAL_ALIGNMENT_CENTER, size.x)


## caduti contro un boss: il conto alla rovescia del gettone, sotto GAME OVER
func _continua(resta: float, tutto: float, a: float) -> void:
	_txt("CONTINUE?  %d" % clampi(ceili(resta / tutto * 3.0), 1, 3), Vector2(0, 164), Color(0.95, 0.8, 0.45, a), 12, HORIZONTAL_ALIGNMENT_CENTER, size.x)


func _side_extra(s: SidePlay) -> void:
	if s.tuono != null:
		_tuono_extra(s.tuono)
		return
	if s.over == "dead":
		var a: float = clampf((SidePlay.DEATH_TIME - s.over_t) / 1.2, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0, 0.01, 0.78 * a))
		_txt("GAME OVER", Vector2(0, 142), Color(0.85, 0.12, 0.16, a), 26, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		if not s.boss_foe().is_empty() or (s.custode != null and is_instance_valid(s.custode) and absf(s.x - s.custode.at) < 24.0):
			_continua(s.over_t, SidePlay.DEATH_TIME, a)
		return
	if s.casellante != null and s.casellante.locked():
		return      # la trasformazione: niente scritte
	if s.clock < 18.0:
		var keys := "LS CAMMINA  A SALTA  B SCHIVA  RS MIRA  RB COLPISCI  RT PESANTE  X FIALA" if main.use_pad else "A D CAMMINA  SPAZIO SALTA  SHIFT SCHIVA  CLICK COLPISCI  DESTRO PESANTE  1 2 MAGIE  Q FIALA"
		var righe := _wrap(Loc.t(keys), 46)      # su due righe: su una usciva dallo schermo
		for i in righe.size():
			_txt(righe[i], Vector2(0, size.y - 46 - 9 * (righe.size() - 1 - i)), Color(1.0, 0.95, 0.75), 7, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	# davanti alla bolla i comandi cambiano
	elif s.stormo != null and s.stormo.active() and s.stormo.state_t < 12.0:
		var bubble_keys := "LS CAMMINA  A SALTA  B SCHIVA  RS MUOVI LA BOLLA  X FIALA" if main.use_pad else "A D CAMMINA  SPAZIO SALTA  SHIFT SCHIVA  MOUSE MUOVI LA BOLLA  Q FIALA"
		_txt(bubble_keys, Vector2(0, size.y - 46), Color(1.0, 0.95, 0.75), 7, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	var boss: Dictionary = s.boss_foe()
	if not boss.is_empty():
		var w := 170.0
		var at := Vector2(size.x * 0.5 - w * 0.5, 48)      # sotto la riga dell'obiettivo
		_txt(str(boss.get("nome", "L'ULTIMO CUSTODE" if boss.get("last", false) else "CAVALIERE CADUTO")), Vector2(0, at.y - 4), Color(1.0, 0.85, 0.65), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		_bar(at, w, 5, clampf(float(boss["hp"]) / float(boss["max"]), 0.0, 1.0), Color(0.85, 0.16, 0.14))
		if boss.has("guardia"):      # gli occhi di Aracron, o il tempo che la testa resta aperta
			_bar(at + Vector2(0, 7), w, 2, clampf(float(boss["guardia"]), 0.0, 1.0), Color(0.45, 0.85, 1.0) if boss["aperto"] else Color(1.0, 0.72, 0.3))


## il derby della Cenere: i pezzi del casello ancora in piedi, l'auto (o la vita, a piedi) e i comandi all'inizio
func _derby_extra(d: CasellanteDerby) -> void:
	if d.fase == "arriva":
		if d.t > 0.6 and d.t < 4.6:      # l'unica cosa che dice
			_txt("LEI E' GIA' PASSATO. NON HA PAGATO.", Vector2(0, size.y - 40), Color(0.95, 0.95, 0.95), 10, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		return
	if d.fase == "fine" or d.fase == "torna":
		return
	_txt("IL CASELLANTE", Vector2(0, 12), Color(0.95, 0.95, 0.95), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	var tot := 0.0
	for k: String in CasellanteDerby.PEZZI:
		tot += float(CasellanteDerby.PEZZI[k])
	var x := size.x * 0.5 - 120.0
	for k: String in CasellanteDerby.PEZZI:
		var w := 240.0 * float(CasellanteDerby.PEZZI[k]) / tot - 3.0
		var su := float(d.pezzi[k]) > 0.0
		_bar(Vector2(x, 17), w, 5, clampf(float(d.pezzi[k]) / float(CasellanteDerby.PEZZI[k]), 0.0, 1.0), Color.WHITE if float(d.flash.get(k, 0.0)) > 0.3 else Color(0.95, 0.16, 0.68))
		if k != "sr":      # le due sbarre hanno un nome solo
			var largo := w * 2.0 + 3.0 if k == "sl" else w
			su = su or (k == "sl" and float(d.pezzi["sr"]) > 0.0)
			_txt("SBARRE" if k == "sl" else str(CasellanteDerby.NOMI[k]), Vector2(x, 31), Color(0.9, 0.9, 0.9) if su else Color(0.4, 0.4, 0.42), 6, HORIZONTAL_ALIGNMENT_CENTER, largo)
		x += w + 3.0
	var p: Player = main.player
	_txt("KILGORE", Vector2(6, size.y - 30), Color(0.9, 0.9, 0.9), 7)
	_bar(Vector2(6, size.y - 27), 80, 5, clampf(p.hp / p.max_hp, 0.0, 1.0), Color(0.8, 0.12, 0.15))
	if d.piedi:
		_txt("PRENDI UN'AUTO:  %s" % (Keybinds.pad_text("attack") if main.use_pad else "CLICK"), Vector2(0, size.y - 46), Color(1, 1, 1), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	else:
		_txt("AUTO", Vector2(6, size.y - 13), Color(0.9, 0.9, 0.9), 7)
		_bar(Vector2(6, size.y - 10), 80, 5, clampf(d.hp / float(CasellanteDerby.MEZZI[d.me.kind]["hp"]), 0.0, 1.0), Color(0.85, 0.85, 0.88))
		if d.t < 16.0:
			var keys := ("LS GUIDA DOVE PUNTI  TIENI %s RAMPINO, LASCIA PER LANCIARE" % Keybinds.pad_text("attack")) if main.use_pad \
					else "W A S D GUIDA DOVE PUNTI  TIENI CLICK RAMPINO, LASCIA PER LANCIARE"
			var righe := _wrap(Loc.t(keys), 46)
			for i in righe.size():
				_txt(righe[i], Vector2(0, size.y - 8 - 9 * (righe.size() - 1 - i)), Color(1.0, 1.0, 1.0), 7, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		elif d.t < 24.0:
			_txt("DI MUSO FAI MALE, DI FIANCO LO SUBISCI", Vector2(0, size.y - 8), Color(1, 1, 1), 7, HORIZONTAL_ALIGNMENT_CENTER, size.x)


## le fonderie: il cuore da difendere, la vita di Tuono, i comandi all'inizio
func _tuono_extra(t: Tuono) -> void:
	if t.clock < 16.0:
		var keys := ("LS MUOVI  A SALTA  %s SCHIVA  %s COLPISCI  %s %s MAGIE  %s FIALA" % [Keybinds.pad_text("dash"), Keybinds.pad_text("attack"),
				Keybinds.pad_text("spell1"), Keybinds.pad_text("spell2"), Keybinds.pad_text("flask")]) if main.use_pad else "WASD MUOVI  SPAZIO SALTA  SHIFT SCHIVA  CLICK COLPISCI  1 2 MAGIE  Q FIALA"
		_txt(keys, Vector2(0, size.y - 46), Color(1.0, 0.95, 0.75), 7, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	var x := size.x * 0.5 - 60.0
	_txt("IL CUORE DEL CARRO", Vector2(0, 12), Color(0.7, 0.92, 1.0), 8, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	_bar(Vector2(x, 16), 120, 4, clampf(t.heart_hp / 100.0, 0.0, 1.0), Color(0.3, 0.75, 0.9) if t.heart_hp > 35.0 else Color(0.9, 0.35, 0.25))
	if t.group == -1 and t.arena > 0 and t.arena < Tuono.ARENE.size() and t.fine == "" and fposmod(t.clock, 0.8) < 0.5:      # piazza libera: avanti
		Coinop.chrome(self, "GO >>", Vector2(size.x * 0.88, size.y * 0.36), size.x * 0.12, Coinop.ORO, 1.0, 0.0)
	var boss: Tuono.Foe = t.boss()
	if boss != null:
		_txt("TUONO", Vector2(0, 32), Color(0.8, 1.0, 0.8), 9, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		_bar(Vector2(size.x * 0.5 - 85.0, 37), 170, 5, clampf(boss.f.hp / boss.f.max_hp, 0.0, 1.0), Color(0.37, 0.75, 0.45))


var _eq_sig := ""
var _eq_t := 0.0


## arma e incantesimi senza riquadro: icona e due caselle che si riempiono; i nomi solo quando cambiano
func _equip_panel(p: Player) -> void:
	var w: Dictionary = p.weapon()
	var sig := Rpg.wname(w) + str(p.spells) + str(p.slot_count())
	if sig != _eq_sig:
		_eq_sig = sig
		_eq_t = 3.0
	_eq_t = maxf(0.0, _eq_t - get_process_delta_time())
	var y := size.y - 17.0
	draw_texture(Game.tex(Rpg.wicon(w)), Vector2(4, y - 1), Color(1, 1, 1, 0.95))
	if p.wslots[1 - p.wcur] != null:
		var w2: Dictionary = p.wslots[1 - p.wcur]
		draw_texture_rect(Game.tex(Rpg.wicon(w2)), Rect2(58.0 + (17.0 if p.slot_count() > 2 else 0.0), y + 3, 9, 9), false, Color(1, 1, 1, 0.45))
	for i in p.slot_count():
		if str(p.spells[i]) == "":
			continue
		var sd: Dictionary = Rpg.SPELLS[p.spells[i]]
		var bx := 22.0 + i * 17.0
		var ready: bool = p.spell_cd[i] <= 0.0 and p.mana >= float(sd["cost"])
		var frac: float = 1.0 - clampf(p.spell_cd[i] / float(sd["cd"]), 0.0, 1.0)
		var fh := int(13.0 * frac)
		draw_rect(Rect2(bx - 1, y - 1, 15, 15), OUTLINE)
		draw_rect(Rect2(bx, y, 13, 13), Color(0.07, 0.05, 0.15, 0.7))
		draw_rect(Rect2(bx, y + 13 - fh, 13, fh), Color(0.25, 0.42, 0.85, 0.75) if ready else Color(0.3, 0.28, 0.42, 0.7))
		_txt("%d" % (i + 1), Vector2(bx + 4, y + 10), Color(0.92, 0.95, 1.0) if ready else Color(0.55, 0.55, 0.66))
	if _eq_t > 0.0:
		var a := clampf(_eq_t, 0.0, 1.0)
		var names := "%s  1 %s  2 %s" % [Rpg.wname(w), Loc.t(str(Rpg.SHORT[p.spells[0]])), Loc.t(str(Rpg.SHORT[p.spells[1]]))]
		if p.slot_count() > 2 and str(p.spells[2]) != "":
			names += "  3 " + Loc.t(str(Rpg.SHORT[p.spells[2]]))
		_txt(names, Vector2(72.0 + (17.0 if p.slot_count() > 2 else 0.0), size.y - 7), Color(Rpg.RARITY[int(w["r"])]["c"], a))


func _pause() -> void:
	_velo(0.72)
	var r := Rect2(size.x / 2 - 165, 24, 330, 206)
	_panel(r)
	_titolo("PAUSA", r, 26)
	var items := ["RIPRENDI", "MAPPA", "MISSIONI E DIARIO", "BESTIARIO", "IMPOSTAZIONI", "CONTROLLI", "TORNA AL TITOLO", "ESCI DAL GIOCO"]
	for i in items.size():
		var sel: bool = i == main.pause_sel
		var y := r.position.y + 48 + i * 17.0
		if sel:
			_scelta(Rect2(r.position.x + 12, y - 11, 182, 15))
		_txt(items[i], Vector2(r.position.x + 24, y), Color(1, 0.92, 0.6) if sel else Color(0.78, 0.76, 0.88))
	var p: Player = main.player
	if p != null:
		var ni := Rect2(r.end.x - 118, r.position.y + 38, 104, 88)
		_nicchia(ni, Color(0.3, 0.3, 0.52))
		var t := Disegni.ritratto_giocatore(str(p.cls), str(p.weapon()["f"]), 84)
		if t != null:
			draw_texture_rect(t, Rect2(ni.position + Vector2(10, 2), Vector2(84, 84)), false)
		var iy := ni.end.y + 13
		_txt("LIVELLO %d" % p.lv, Vector2(ni.position.x, iy), GOLD_L)
		draw_texture(Game.tex("soul"), Vector2(ni.position.x, iy + 5))
		_txt("%d" % p.souls, Vector2(ni.position.x + 14, iy + 14), Color(0.62, 1.0, 0.86))
		var wn := _fit(Rpg.wname(p.weapon()), ni.size.x)
		_gia[wn] = true
		_txt(wn, Vector2(ni.position.x, iy + 27), Rpg.RARITY[int(p.weapon()["r"])]["c"])
	_tasti([["SU/GIU", "SU/GIU", "SCEGLI"], ["INVIO", "A", "CONFERMA"], ["ESC", "B", "RIPRENDI"]], r.end.y - 9, r.position.x, r.size.x)
	if p != null:
		_relic_row(p, size.y - 34.0, true)
		var n_mat := 0
		for mid in main.MAT_ORDER:
			n_mat += 1 if int(p.mats.get(mid, 0)) > 0 else 0
		var x := roundf(size.x * 0.5 - n_mat * 17.0) + 3.0
		if n_mat > 0:
			_frame(Rect2(x - 9, size.y - 25.0, n_mat * 34.0 + 12.0, 21), false, 0.9)
		for mid in main.MAT_ORDER:
			var n := int(p.mats.get(mid, 0))
			if n <= 0:
				continue
			draw_texture(_mat_tex(str(mid)), Vector2(x, size.y - 21.0))
			_txt("%d" % n, Vector2(x + 14, size.y - 9.0), Color(0.9, 0.95, 0.8))
			x += 34.0


func _options() -> void:
	if not main.in_title_menu:
		_velo()
	var r := Rect2(size.x / 2 - 170, 6, 340, 258)
	_panel(r)
	_titolo("IMPOSTAZIONI", r, 24)
	var first := clampi(main.opt_sel - 7, 0, maxi(0, main.OPTIONS.size() - 15))
	for row: int in mini(15, main.OPTIONS.size()):      # quindici righe alla volta: le altre scorrono (^ e v)
		var i: int = first + row
		if i >= main.OPTIONS.size():
			break
		var o: Dictionary = main.OPTIONS[i]
		var y: float = r.position.y + 43.0 + row * 12.5
		var sel: bool = i == main.opt_sel
		if sel:
			_scelta(Rect2(r.position.x + 10, y - 9, r.size.x - 26, 12))
		var col := Color(1, 0.92, 0.6) if sel else Color(0.78, 0.76, 0.88)
		_txt(str(o["n"]), Vector2(r.position.x + 20, y), col, 8)
		var fine := r.size.x - 22.0
		if o["t"] == "toggle":
			var si: bool = bool(main.settings[o["k"]])
			_txt("SI" if si else "NO", Vector2(r.position.x, y), Color(0.55, 1.0, 0.65) if si else Color(0.6, 0.56, 0.68), 8, HORIZONTAL_ALIGNMENT_RIGHT, fine)
		elif o["t"] == "list":
			var vt := Loc.t(str(o["v"][int(main.settings[o["k"]])]))
			vt = "< %s >" % vt if sel else vt
			_gia[vt] = true
			_txt(vt, Vector2(r.position.x, y), col, 8, HORIZONTAL_ALIGNMENT_RIGHT, fine)
		elif o["t"] == "choice":
			var vc := Loc.language_name()
			_txt("< %s >" % vc if sel else vc, Vector2(r.position.x, y), col, 8, HORIZONTAL_ALIGNMENT_RIGHT, fine)
		elif o["t"] == "slider":
			var n: int = int(o["max"])
			var v: int = int(main.settings[o["k"]])
			var x0 := r.position.x + (fine - n * 8)
			for s in n:
				var on: bool = s < v
				draw_rect(Rect2(x0 + s * 8, y - 7, 7, 8), OUTLINE)
				draw_rect(Rect2(x0 + s * 8 + 1, y - 6, 5, 6), (Color(1, 0.82, 0.35) if sel else Color(0.7, 0.55, 0.25)) if on else Color(0.14, 0.1, 0.2))
	# la barra di scorrimento dice quanto manca
	if main.OPTIONS.size() > 15:
		var alta := 184.0
		draw_rect(Rect2(r.end.x - 11, r.position.y + 35, 3, alta), Color(0.1, 0.07, 0.15))
		draw_rect(Rect2(r.end.x - 11, r.position.y + 35 + alta * first / main.OPTIONS.size(), 3, alta * 15.0 / main.OPTIONS.size()), GOLD)
	_tasti([["SU/GIU", "SU/GIU", "SCEGLI"], ["SIN/DES", "SX/DX", "CAMBIA"], ["ESC", "B", "INDIETRO"]], r.end.y - 8, r.position.x, r.size.x)


func _controls() -> void:
	if not main.in_title_menu:
		_velo()
	var r := Rect2(size.x / 2 - 230, 4, 460, 264)
	_panel(r)
	_titolo("COMANDI PREDEFINITI", r, 27)
	var x := r.position.x + 14
	_txt("AZIONE", Vector2(x, r.position.y + 46), GOLD_L)
	_txt("TASTIERA", Vector2(x + 152, r.position.y + 46), GOLD_L)
	_txt("CONTROLLER", Vector2(x + 290, r.position.y + 46), GOLD_L)
	var rows := [
		["MUOVERSI", "WASD / FRECCE", "STICK SX / CROCE"],
		["COLPO LEGGERO", "SPAZIO / J / CLICK", "RB"],
		["COLPO PESANTE", "L / CLICK DESTRO", "RT"],
		["ROTOLATA", "SHIFT / K", "B"],
		["PARATA (TEMPISMO)", "C", "LT"],
		["PRIMA PERSONA (SCONTRI)", "V / F7", "L3 (STICK SX)"],
		["FIALA", "Q / F", "X"],
		["OGGETTO: CAMBIA / USA", "Z / X", "CROCE SX / DX"], ["BORSA ED EQUIPAGGIAMENTO", "I", "SELECT (TIENI)"],
		["MAGIA 1 / 2", "1 / 2  (R / G)", "LB / CROCE SU"],
		["CAMBIA ARMA", "TAB", "SELECT"],
		["INTERAGISCI", "E", "A"],
		["PAUSA", "ESC", "START"],
		["MAPPA / BESTIARIO", "M / B", "START > MAPPA"],
		["SCHERMO INTERO / FPS", "F11 / F3", "-"],
		["ZOOM ESTERNO 3D", "U", "-"],
		["ZOOM: ORDA/TATTICA", "H", "CROCE GIU"],
		["AGGANCIA NEMICO", "Y", "R3"],
		["TATTICA: INVIA", "CLICK / SPAZIO", "RB"],
		["TATTICA: RICHIAMA", "L / CLICK DESTRO", "RT"],
		["CAMPO: MAGIE / VIAGGIO", "Z / X / T", "LB / RB / Y"],
		["CRONOTONE: BOLLA", "N", "Y"],
	]
	for i in rows.size():
		var y: float = r.position.y + 57.0 + i * 8.5
		if i % 2 == 0:
			draw_rect(Rect2(x - 4, y - 7, r.size.x - 20, 8), Color(0.14, 0.1, 0.2, 0.6))
		_txt(rows[i][0], Vector2(x, y), Color(0.85, 0.83, 0.95))
		_txt(rows[i][1], Vector2(x + 152, y), Color(0.7, 0.85, 1.0))
		_txt(rows[i][2], Vector2(x + 290, y), Color(0.7, 1.0, 0.8))
	_tasti([["ESC", "B", "INDIETRO"]], r.end.y - 7, r.position.x, r.size.x)


func _remap() -> void:
	if not main.in_title_menu:
		_velo()
	var r := Rect2(size.x / 2 - 230, 4, 460, 264)
	_panel(r)
	_titolo("RIMAPPA TASTI", r, 27)
	var x := r.position.x + 14
	_txt("AZIONE", Vector2(x, r.position.y + 46), GOLD_L)
	_txt("TASTIERA", Vector2(x + 170, r.position.y + 46), GOLD_L)
	_txt("CONTROLLER", Vector2(x + 320, r.position.y + 46), GOLD_L)
	var n: int = Keybinds.ACTIONS.size()
	for i in n + 1:
		var y := 62.0 + float(i) * minf(9.2, 180.0 / float(n))      # l ultima riga (ripristina) deve restare sopra la riga dei suggerimenti
		var sel: bool = i == main.remap_sel
		if sel:
			_scelta(Rect2(r.position.x + 6, y - 9, r.size.x - 12, 10))
		if i == n:
			_txt("  RIPRISTINA I COMANDI PREDEFINITI", Vector2(x, y), Color(1, 0.6, 0.5) if sel else Color(0.8, 0.5, 0.45))
			continue
		var act: String = Keybinds.ACTIONS[i][0]
		_txt("  " + str(Keybinds.ACTIONS[i][1]), Vector2(x, y), Color(1, 0.92, 0.5) if sel else Color(0.85, 0.83, 0.95))
		var kc := Color(0.7, 0.85, 1.0)
		var pc := Color(0.7, 1.0, 0.8)
		var kt := Keybinds.key_text(act)
		var pt := Keybinds.pad_text(act) if Keybinds.can_pad(act) else "STICK"
		if sel:
			if main.remap_col == 0:
				kc = Color(1, 0.92, 0.5)
			else:
				pc = Color(1, 0.92, 0.5)
			if main.remap_wait:
				if main.remap_col == 0:
					kt = "PREMI UN TASTO..."
				else:
					pt = "PREMI UN PULSANTE..."
		_txt(kt, Vector2(x + 170, y), kc)
		_txt(pt, Vector2(x + 320, y), pc)
	var foot := ""
	if main.remap_wait:
		foot = "PREMI IL NUOVO COMANDO  (ESC ANNULLA)"
	elif main.remap_msg != "":
		foot = main.remap_msg
	if main.remap_wait or main.remap_msg != "":
		_txt(foot, Vector2(r.position.x, r.end.y - 9), Color(1, 0.85, 0.5), 9, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	else:
		_tasti([["SU/GIU", "SU/GIU", "SCEGLI"], ["SIN/DES", "SX/DX", "COLONNA"], ["INVIO", "A", "CAMBIA"], ["ESC", "B", "INDIETRO"]], r.end.y - 7, r.position.x, r.size.x)


## livello del nemico agganciato, piccolo sotto le parentesi: grigio molto piu' debole di te, verde piu' debole,
## bianco pari, giallo piu' forte, rosso molto piu' forte (da +5)
func _lock_level(p: Player, at: Vector2) -> void:
	var e: Enemy = p.lock
	if e == null or not is_instance_valid(e) or main.run_mode:
		return
	var nl := e.nivel()
	var d := nl - p.lv
	var c := Color(0.62, 0.62, 0.66) if d <= -5 else (Color(0.55, 0.9, 0.55) if d < 0 else (Color(0.95, 0.95, 0.95) if d == 0 else (Color(1.0, 0.82, 0.3) if d < 5 else Color(1.0, 0.35, 0.3))))
	_cifre_mini(str(nl), at + Vector2(0.0, -2.0), Color(c.r, c.g, c.b, 0.75))


## cifre minuscole 3x5 pixel (il font del gioco ha solo tre corpi: 9, 18 e 27), centrate in x, con ombra di un pixel
const CIFRE := {"0": "111101101101111", "1": "010110010010111", "2": "111001111100111", "3": "111001111001111", "4": "101101111001001",
		"5": "111100111001111", "6": "111100111101111", "7": "111001001010010", "8": "111101111101111", "9": "111101111001111"}


func _cifre_mini(s: String, at: Vector2, c: Color) -> void:
	var w := s.length() * 4 - 1
	var x0 := roundf(at.x) - floorf(float(w) * 0.5)
	var y0 := roundf(at.y)
	for pass_i in 2:
		var o := Vector2(1, 1) if pass_i == 0 else Vector2.ZERO
		var col := Color(0.03, 0.01, 0.04, 0.8) if pass_i == 0 else c
		for i in s.length():
			var g: String = CIFRE[s[i]]
			for k in 15:
				if g[k] == "1":
					draw_rect(Rect2(x0 + float(i * 4 + k % 3) + o.x, y0 + float(k / 3) + o.y, 1, 1), col)
