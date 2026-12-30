extends Node3D
## I segnali del gioco sul tavolo della VR: tutto cio' che nella versione normale l'interfaccia disegna sopra il mondo
## qui sta nel mondo, dov'e' la cosa che indica.
##  - missioni: rombo sospeso sul bersaglio; se e' fuori dal tavolo, freccia sulla cornice con la distanza (l'ufo e' un disco);
##  - mirino a terra; bersaglio agganciato: parentesi rosse attorno ai piedi, punta e livello sopra la testa;
##  - interfaccia minimale: archi di vita, vigore e magia ai piedi dell'eroe;
##  - inviti ("PARLA", "APRI"...) sopra l'eroe; numeri dei danni sopra chi li prende.
## Le forme si ridisegnano a ogni fotogramma in una sola mesh; dietro case e alberi restano visibili appena.

const NERO := Color(0.03, 0.01, 0.04, 0.9)
const ALTO := 0.14      # quanto stanno sopra il terreno

var v                    # vr_modo.gd
var im := ImmediateMesh.new()
var vuota := true
var scritte := {}        # nome -> Label3D
var usate := {}
var contati := {}        # per le prove: quanti segnali di ogni tipo


func _init(modo) -> void:
	v = modo
	for dietro in [true, false]:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.disable_fog = true
		m.no_depth_test = dietro
		m.albedo_color.a = 0.22 if dietro else 1.0
		m.render_priority = 8 if dietro else 9
		var mi := MeshInstance3D.new()
		mi.mesh = im
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func aggiorna() -> void:
	im.clear_surfaces()
	usate.clear()
	contati.clear()
	visible = v.modo == v.GIOCO and v.apertura >= 1.0
	if visible:
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		vuota = true
		if str(v.gm.state) == "play":
			_missioni()
			_mirino()
			_minimale()
			_invito()
		_danni()
		if vuota:      # una superficie senza vertici e' un errore
			_tri(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Color(0, 0, 0, 0))
		im.surface_end()
	for k in scritte.keys():
		if not usate.has(k):
			(scritte[k] as Node).queue_free()
			scritte.erase(k)


# ------------------------------------------------------------------ che cosa
func _missioni() -> void:
	var gm = v.gm
	if gm.side_road != null:
		return
	var n := 0
	var lista: Array = []
	for tg in gm.obj_targets():
		if n >= (int(Story.INV_FEW) if tg.get("inv", false) else 3):
			break
		lista.append([Percorso.verso(gm, tg["p"]), tg["c"], bool(tg.get("ufo", false))])
		n += 1
	if gm.area == "world" and gm.ev_chest != null:
		lista.append([gm.ev_pos, Color(0.4, 0.9, 1.0), false])
	for i in lista.size():
		_bersaglio(i, lista[i][0], lista[i][1], lista[i][2])


func _bersaglio(i: int, px: Vector2, col: Color, ufo: bool) -> void:
	var p := px / 16.0
	var mezza: Vector2 = v.stanza.mezza_vasca * v.scala
	var d: Vector2 = p - v.fuoco
	var t := Time.get_ticks_msec() / 1000.0
	if absf(d.x) < mezza.x - 0.5 and absf(d.y) < mezza.y - 0.5:
		if px.distance_to(v.gm.player.position) <= 36.0:
			return
		var c := Vector3(p.x, v.w.elev_at(p.x, p.y) + 3.3 + sin(t * 3.4) * 0.18, p.y)
		_rombo(c, 0.42, 0.62, col, t * 1.4)
		_arco(p, 0.75, 0.0, TAU, 0.11, Color(col.r, col.g, col.b, 0.55 + 0.25 * sin(t * 4.0)))
		_conta("rombi")
		return
	if d.length() < 0.1:
		return
	# fuori: la freccia sta sull'asse di legno della cornice, dal lato giusto
	var dir := d.normalized()
	var k := minf((mezza.x + 0.07 * v.scala) / maxf(absf(dir.x), 0.001), (mezza.y + 0.07 * v.scala) / maxf(absf(dir.y), 0.001))
	var q: Vector2 = v.fuoco + dir * k
	var y: float = v.quota + 0.022 * v.scala
	var u: float = 1.45 * v.scala / 30.0      # stessa grandezza in mano qualunque sia l'ingrandimento
	var f := Vector3(dir.x, 0, dir.y)
	var s := Vector3(-dir.y, 0, dir.x)
	var o := Vector3(q.x, y, q.y)
	if ufo:
		_disco(o + Vector3(0, 0.9 * u, 0), u, t)
		_conta("dischi")
	else:
		var a := 0.75 + 0.25 * sin(t * 4.0)
		_freccia(o, f, s, 1.22 * u, NERO)
		_freccia(o + Vector3(0, 0.06 * u, 0), f, s, u, Color(col.r * a, col.g * a, col.b * a))
		_conta("frecce")
	_scritta("m%d" % i, str(int(px.distance_to(v.gm.player.position) / 16.0)), o + Vector3(0, 1.75 * u, 0), col, 0.021 * u)


func _mirino() -> void:
	var gm = v.gm
	if gm.side_road != null or ForgeColpo.senza_mirino(gm) or not gm.manual_aim():
		return
	var p: Player = gm.player
	var t := Time.get_ticks_msec() / 1000.0
	if p.lock != null and is_instance_valid(p.lock):
		var e: Enemy = p.lock
		var c := e.position / 16.0
		if not _sul_tavolo(c):
			return
		var r := 0.75 + e.radius / 16.0 + sin(t * 8.0) * 0.06
		var rosso := Color(1.0, 0.3, 0.25)
		for i in 4:
			var a := t * 0.7 + TAU * i / 4.0
			_arco(c, r, a - 0.38, a + 0.38, 0.24, NERO)
			_arco(c, r, a - 0.34, a + 0.34, 0.13, rosso, 0.03)
		var testa: Vector3 = v.w.punto_nemico(e) + Vector3(0, 1.5 * maxf(e.scl, 0.6), 0)
		_rombo(testa + Vector3(0, 0.12 * sin(t * 5.0), 0), 0.2, 0.32, rosso, t * 2.0)
		if not gm.run_mode:
			_scritta("livello", "LV %d" % e.nivel(), testa + Vector3(0, 0.75, 0), _col_livello(e.nivel() - p.lv), 0.022)
		_conta("agganciati")
		return
	var at := p.aim_world / 16.0
	if not _sul_tavolo(at):
		return
	var oro := Color(1.0, 0.82, 0.42, 0.95)
	_arco(at, 0.42, 0.0, TAU, 0.17, NERO)
	_arco(at, 0.42, 0.0, TAU, 0.08, oro, 0.03)
	for i in 4:
		var dir := Vector2.from_angle(TAU * i / 4.0)
		_tratto(at + dir * 0.30, at + dir * 0.85, 0.17, NERO)
		_tratto(at + dir * 0.32, at + dir * 0.82, 0.08, oro, 0.03)
	_conta("mirini")


func _col_livello(d: int) -> Color:
	return Color(0.62, 0.62, 0.66) if d <= -5 else Color(0.55, 0.9, 0.55) if d < 0 else Color(0.95, 0.95, 0.95) if d == 0 else Color(1.0, 0.82, 0.3) if d < 5 else Color(1.0, 0.35, 0.28)


## interfaccia minimale: nella versione normale gli archi stanno attorno all'eroe
func _minimale() -> void:
	if v.gm.hud._hud_style() != 2:
		return
	var p: Player = v.gm.player
	var c := p.position / 16.0
	for riga: Array in [[p.hp / p.max_hp, Color(0.85, 0.14, 0.18), 0.95, 0.2], [p.st / p.max_st, Color(0.3, 0.8, 0.4), 1.2, 0.1], [p.mana / p.max_mana, Color(0.35, 0.55, 1.0), 1.4, 0.1]]:
		var k := clampf(float(riga[0]), 0.0, 1.0)
		if k > 0.995:
			continue
		var a0 := PI * 0.15
		var a1 := PI * 0.85
		_arco(c, riga[2], a0, a1, float(riga[3]) + 0.1, NERO)
		if k > 0.0:
			_arco(c, riga[2], a1 - (a1 - a0) * k, a1, riga[3], riga[1], 0.03)
	_conta("archi")


func _invito() -> void:
	var testo := str(v.gm.prompt)
	if testo == "" or v.gm.inv_open:
		return
	if str(v.gm.prompt2) != "":
		testo += "\n" + str(v.gm.prompt2)
	var c: Vector2 = v.gm.player.position / 16.0
	_scritta("invito", testo, Vector3(c.x, v.w.elev_at(c.x, c.y) + 3.4, c.y), Color(1, 0.92, 0.6), 0.020 * v.scala / 30.0)
	_conta("inviti")


func _danni() -> void:
	for id in v.w.pop_nodes:
		var lb = (v.w.pop_nodes[id]["src"] as WeakRef).get_ref()
		if lb == null or not is_instance_valid(lb):
			continue
		var q: Vector2 = lb.position / 16.0
		if not _sul_tavolo(q):
			continue
		var c: Color = lb.get_theme_color("font_color")
		c.a = lb.modulate.a
		_scritta("d%d" % id, lb.text, Vector3(q.x + 0.5, v.w.elev_at(q.x, q.y) + 2.2, q.y), c, 0.022)
		_conta("numeri")


func _sul_tavolo(p: Vector2) -> bool:
	var mezza: Vector2 = v.stanza.mezza_vasca * v.scala
	return absf(p.x - v.fuoco.x) < mezza.x and absf(p.y - v.fuoco.y) < mezza.y


func _conta(k: String) -> void:
	contati[k] = int(contati.get(k, 0)) + 1


# ------------------------------------------------------------------ come
func _tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	for p in [a, b, c]:
		im.surface_set_color(col)
		im.surface_add_vertex(p)
	vuota = false


func _a_terra(p: Vector2, su := 0.0) -> Vector3:
	return Vector3(p.x, v.w.elev_at(p.x, p.y) + ALTO + su, p.y)


## arco steso sul terreno, che ne segue le quote
func _arco(c: Vector2, r: float, a0: float, a1: float, largo: float, col: Color, su := 0.0) -> void:
	var n := maxi(int((a1 - a0) * 5.0), 3)
	for i in n:
		var u := Vector2.from_angle(lerpf(a0, a1, float(i) / n))
		var w := Vector2.from_angle(lerpf(a0, a1, float(i + 1) / n))
		var p := [_a_terra(c + u * (r - largo * 0.5), su), _a_terra(c + u * (r + largo * 0.5), su), _a_terra(c + w * (r + largo * 0.5), su), _a_terra(c + w * (r - largo * 0.5), su)]
		_tri(p[0], p[1], p[2], col)
		_tri(p[0], p[2], p[3], col)


func _tratto(a: Vector2, b: Vector2, largo: float, col: Color, su := 0.0) -> void:
	var s := (b - a).normalized().orthogonal() * largo * 0.5
	_tri(_a_terra(a - s, su), _a_terra(a + s, su), _a_terra(b + s, su), col)
	_tri(_a_terra(a - s, su), _a_terra(b + s, su), _a_terra(b - s, su), col)


func _rombo(c: Vector3, r: float, h: float, col: Color, giro: float) -> void:
	for i in 4:
		var a := c + Vector3(cos(giro + TAU * i / 4.0), 0, sin(giro + TAU * i / 4.0)) * r
		var b := c + Vector3(cos(giro + TAU * (i + 1) / 4.0), 0, sin(giro + TAU * (i + 1) / 4.0)) * r
		_tri(a, b, c + Vector3(0, h, 0), col.lightened(0.12 * i))
		_tri(a, b, c - Vector3(0, h, 0), col.darkened(0.15 + 0.13 * i))


func _freccia(o: Vector3, f: Vector3, s: Vector3, u: float, col: Color) -> void:
	var su := Vector3(0, 0.5 * u, 0)
	_tri(o + f * 1.25 * u, o + s * 0.85 * u - f * 0.55 * u, o - f * 0.1 * u + su, col)
	_tri(o + f * 1.25 * u, o - s * 0.85 * u - f * 0.55 * u, o - f * 0.1 * u + su, col.darkened(0.25))


## l'ufo sospeso fuori dal tavolo: si riconosce anche da lontano
func _disco(c: Vector3, u: float, t: float) -> void:
	for i in 12:
		var a := Vector3(cos(TAU * i / 12.0), 0, sin(TAU * i / 12.0))
		var b := Vector3(cos(TAU * (i + 1) / 12.0), 0, sin(TAU * (i + 1) / 12.0))
		var ombra := 0.06 * (i % 3)
		_tri(c + a * 1.3 * u, c + b * 1.3 * u, c + Vector3(0, 0.32 * u, 0), Color(0.62, 0.66, 0.78).darkened(ombra))
		_tri(c + a * 1.3 * u, c + b * 1.3 * u, c - Vector3(0, 0.25 * u, 0), Color(0.34, 0.37, 0.48).darkened(ombra))
		_tri(c + a * 0.55 * u + Vector3(0, 0.2 * u, 0), c + b * 0.55 * u + Vector3(0, 0.2 * u, 0), c + Vector3(0, 0.75 * u, 0), Color(0.7, 0.95, 1.0))
		if (i + int(t * 5.0)) % 4 == 0:
			_tri(c + a * 1.34 * u, c + b * 1.34 * u, c + (a + b) * 0.5 * u + Vector3(0, 0.22 * u, 0), Color(0.5, 0.88, 1.0))


func _scritta(nome: String, testo: String, p: Vector3, col: Color, grande: float) -> void:
	usate[nome] = true
	if not scritte.has(nome):
		var l := Label3D.new()
		l.font = Game.font()
		l.font_size = 32
		l.outline_size = 10
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.render_priority = 12
		l.outline_render_priority = 11
		add_child(l)
		scritte[nome] = l
	var n: Label3D = scritte[nome]
	n.text = Loc.t(testo) if nome == "invito" else testo
	n.position = p
	n.pixel_size = grande
	n.modulate = col
	n.outline_modulate = Color(0, 0, 0, col.a)
