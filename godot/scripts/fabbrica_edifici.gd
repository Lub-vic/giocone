class_name FabbricaEdifici
extends RefCounted
## Edifici e grandi strutture rifatti (23 dic): stesse misure, porte, collisioni e luci del codice di prima (W3DStructs,
## W3DBig, W3D), ma murati a conci, coperti a scandole, con le travi vere. Tutti storti, e in ognuno una cosa che non va:
## una faccia nella facciata, scarponi in fila fuori dalla miniera, sedie in cerchio attorno al pozzo.
## Materiali da edificio (OggettiScene.costruttore_mondo), non disegnati. Origine al centro, fronte verso +z.

const F := preload("res://scripts/fabbrica_oggetti.gd")
const TIPI := ["mulino", "granaio", "stalla", "capanna_del_cacciatore", "torre_di_vedetta", "palafitta", "rifugio_di_ghiaccio", "fornace",
	"cappella", "mausoleo", "monastero_in_rovina", "forte_di_palizzata", "anfiteatro_in_rovina", "villaggio_abbandonato",
	"ingresso_di_miniera", "tempio_nel_ghiaccio", "accampamento_di_banditi"]

const LEGNO := Color(0.24, 0.16, 0.1)
const LEGNO_S := Color(0.15, 0.1, 0.07)
const LEGNO_C := Color(0.36, 0.26, 0.16)
const PIETRA := Color(0.3, 0.29, 0.3)
const FERRO := Color(0.1, 0.095, 0.1)
const PAGLIA := Color(0.42, 0.34, 0.16)
const NERO := Color(0.015, 0.012, 0.017)
const MUSCHIO := Color(0.135, 0.155, 0.1)
const LUME := Color(1.0, 0.78, 0.42, 0.18)
const OSSO := Color(0.55, 0.51, 0.42)


static func costruisci(tipo: String, o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array) -> bool:
	if not TIPI.has(tipo):
		return false
	Callable(FabbricaEdifici, "_" + tipo).call(o, r, cols, lamps)
	_solidi(o, cols)
	if tipo == "tempio_nel_ghiaccio":      # il basamento quasi a terra: l'eroe cammina sul suolo e i gradini alti lo coprivano fino al petto
		for i in o.v.size():
			o.v[i].y -= 0.62
	return true


## pezzi che si vedono interi e quindi fermano chi ci cammina contro
const SOLIDI := ["cassa", "barile", "barricata", "tronco", "balla", "tavola", "sedia", "altare", "figura", "macina", "sacco", "recinti", "rastrelliera", "ghiaccio"]


## mette un ingombro tondo dove un pezzo solido, all'altezza delle gambe, non ne ha gia' uno
static func _solidi(o: W3DBuilder, cols: Array) -> void:
	var punti: Array[Vector2] = []
	for q in o.parti.size():
		if not SOLIDI.has(str(o.parti[q][0])):
			continue
		var fine := int(o.parti[q + 1][1]) if q + 1 < o.parti.size() else o.v.size()
		var visti := {}
		for i in range(int(o.parti[q][1]), fine - 2, 3):
			var a := o.v[i]
			var u := o.v[i + 1] - a
			var w := o.v[i + 2] - a
			var n := clampi(ceili(maxf(u.length(), w.length()) / 0.2), 1, 40)
			for x in n + 1:
				for y in n + 1 - x:
					var p := a + u * (float(x) / n) + w * (float(y) / n)
					if p.y > 0.4 and p.y < 1.5:
						visti[Vector2i(floori(p.x * 5.0), floori(p.z * 5.0))] = true
		for c: Vector2i in visti:
			punti.append((Vector2(c) + Vector2(0.5, 0.5)) / 5.0)
	punti = punti.filter(func(p: Vector2) -> bool: return not _coperto(p, cols))
	while not punti.is_empty():
		var p0: Vector2 = punti[0]
		var vicini := punti.filter(func(p: Vector2) -> bool: return p.distance_to(p0) < 0.75)
		var c := Vector2.ZERO
		for p: Vector2 in vicini:
			c += p / vicini.size()
		var rag := 0.15
		for p: Vector2 in vicini:
			rag = maxf(rag, p.distance_to(c))
		cols.append(["c", c, minf(rag, 0.75)])
		punti = punti.filter(func(p: Vector2) -> bool: return p.distance_to(p0) >= 0.75 and not _coperto(p, cols))


static func _coperto(p: Vector2, cols: Array) -> bool:
	for e: Array in cols:
		if str(e[0]) == "c":
			if p.distance_to(e[1]) < float(e[2]) + 0.1:
				return true
		else:
			var q := (p - (e[1] as Vector2)).rotated(float(e[3]) if e.size() > 3 else 0.0).abs()
			if q.x < (e[2] as Vector2).x + 0.1 and q.y < (e[2] as Vector2).y + 0.1:
				return true
	return false


# ------------------------------------------------------------------ attrezzi
static func k(c: Color, f: float) -> Color:
	return F.k(c, f)


static func sp(r: RandomNumberGenerator, a: float) -> float:
	return r.randf_range(-a, a)


static func giro(a: float, d: float, y := 0.0) -> Vector3:
	return Vector3(cos(a) * d, y, sin(a) * d)


static func posto(p: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), p)


## un oggetto del mondo dentro l'edificio, col suo materiale disegnato
static func metti(o: W3DBuilder, r: RandomNumberGenerator, tipo: String, t: Transform3D, n := 1) -> void:
	var b := W3DBuilder.new()
	b.rn.seed = r.randi()
	F.costruisci(tipo, b, r, [], [], {"cols": [], "lamps": [], "n": n})
	unisci(o, b, t, tipo)


static func unisci(o: W3DBuilder, b: W3DBuilder, t: Transform3D, nome: String) -> void:
	o.parte(nome)
	var n0 := o.v.size()
	for q in b.v:
		o.v.append(t * q)
	o.c.append_array(b.c)
	o.take_mats(b, n0)


## pezzo di muro a corsi nel riquadro x0..x1 (asse x di t), alto h: `vani` = [[x0, x1, y0, y1], ...]; `cima` = funzione x -> altezza
static func corsi(o: W3DBuilder, r: RandomNumberGenerator, t: Transform3D, x0: float, x1: float, h: float, sp_: float, col: Color, vani: Array = [], ch := 0.42, cw := 0.7, cima := Callable()) -> void:
	var n := maxi(1, roundi(h / ch))
	ch = h / n
	for j in n:
		var y := j * ch
		var tratti: Array = [[x0, x1]]
		for g: Array in vani:
			if y + ch * 0.6 <= float(g[2]) or y + ch * 0.4 >= float(g[3]):
				continue
			var nuovi: Array = []
			for q: Array in tratti:
				if float(g[1]) <= float(q[0]) or float(g[0]) >= float(q[1]):
					nuovi.append(q)
					continue
				if float(g[0]) - float(q[0]) > 0.08:
					nuovi.append([q[0], g[0]])
				if float(q[1]) - float(g[1]) > 0.08:
					nuovi.append([g[1], q[1]])
			tratti = nuovi
		for q: Array in tratti:
			var x: float = q[0]
			while x < float(q[1]) - 0.02:
				var w := cw * r.randf_range(0.72, 1.3) * (0.6 if x == float(q[0]) and j % 2 == 1 else 1.0)
				if float(q[1]) - x - w < cw * 0.35:
					w = float(q[1]) - x
				if cima.is_null() or y + ch * 0.55 < float(cima.call(x + w * 0.5)):
					F.mattone(o, t * posto(Vector3(x + w * 0.5, y, sp(r, sp_ * 0.04)), sp(r, 0.012)), Vector3(w * 0.985, ch * 0.985, sp_ * r.randf_range(0.94, 1.05)), k(col, r.randf_range(0.78, 1.16)))
				x += w


## muro in rovina da a a b, coi varchi (frazioni) e le collisioni; la cima e' crollata a denti
static func muro(o: W3DBuilder, r: RandomNumberGenerator, a: Vector2, b: Vector2, h: float, th: float, col: Color, cols: Array, varchi: Array = [], crollo := 0.3, finestre: Array = [], ch := 0.55, cw := 1.0) -> void:
	o.parte("muro")
	var l := a.distance_to(b)
	var d := (b - a) / l
	var ang := -atan2(d.y, d.x)
	var t := posto(Vector3(a.x, 0, a.y), ang)
	var f1 := r.randf() * TAU
	var f2 := r.randf() * TAU
	var cima := func(x: float) -> float:
		var u := 0.5 + 0.32 * sin(x * 0.62 + f1) + 0.18 * sin(x * 1.7 + f2)
		return h * (1.0 - crollo * 1.7 * maxf(u - 0.35, 0.0)) + sin(x * 5.0) * 0.12
	var vani: Array = finestre.duplicate()
	for g: Array in varchi:
		vani.append([float(g[0]) * l, float(g[1]) * l, -1.0, 99.0])
	corsi(o, r, t, 0.0, l, h, th, col, vani, ch, cw, cima)
	var x := 0.0      # collisioni: i tratti pieni
	var vv := varchi.duplicate()
	vv.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	vv.append([1.0, 1.0])
	for g: Array in vv:
		var x1 := float(g[0]) * l
		if x1 - x > 0.2:
			cols.append(["b", a + d * (x + x1) * 0.5, Vector2((x1 - x) * 0.5 + 0.1, th * 0.5 + 0.1), ang])
		x = float(g[1]) * l


static func recinto(o: W3DBuilder, r: RandomNumberGenerator, c: Vector2, m: Vector2, h: float, th: float, col: Color, cols: Array, varchi: Dictionary, crollo := 0.3, finestre := {}, ch := 0.55, cw := 1.0) -> void:
	var q := [c + Vector2(-m.x, -m.y), c + Vector2(m.x, -m.y), c + Vector2(m.x, m.y), c + Vector2(-m.x, m.y)]
	for i in 4:
		muro(o, r, q[i], q[(i + 1) % 4], h, th, col, cols, varchi.get(i, []), crollo, finestre.get(i, []), ch, cw)


## arco di conci: luce fra i due piedi, y = imposta; resta = quanto ne e' rimasto per parte (0..1)
static func arco(o: W3DBuilder, t: Transform3D, luce: float, y: float, alt: float, spes: float, prof: float, col: Color, n := 9, resta := 1.0) -> void:
	var p := func(u: float, fuori: float) -> Vector2:
		var a := PI * (1.0 - u)
		return Vector2(cos(a) * (luce * 0.5 + fuori), y + pow(maxf(sin(a), 0.0), 0.85) * (alt + fuori))
	for i in n:
		var u := (i + 0.5) / n
		if minf(u, 1.0 - u) * 2.0 > resta:
			continue
		var s := spes * o.rn.randf_range(0.92, 1.12)
		var u0 := (i + 0.03) / n
		var u1 := (i + 0.97) / n
		o.lastra(t, [p.call(u0, 0.0), p.call(u1, 0.0), p.call(u1, s), p.call(u0, s)], prof * o.rn.randf_range(0.95, 1.05), k(col, o.rn.randf_range(0.82, 1.16)))


## una scandola (o tegola, o falda di paglia): faccia, bordo davanti e i due fianchi
static func scandola(o: W3DBuilder, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, s: float, col: Color) -> void:
	# a, b in alto; c, d in basso (c sotto b)
	var q := n * s
	o._prim(col, (d - a).normalized(), false, 1.0)
	var cc := o.shade(col, 0.03)
	o.quad(a, b, c + q, d + q, cc)
	o.quad(d + q, c + q, c, d, o.shade(k(col, 0.6), 0.0))
	o.quad(b, b - q, c, c + q, cc)
	o.quad(a - q, a, d + q, d, cc)
	o._end()


## falda di tetto: e0-e1 gronda, c0-c1 colmo; insella = quanto il colmo cede in mezzo; buchi = parte che manca
static func falda(o: W3DBuilder, r: RandomNumberGenerator, e0: Vector3, e1: Vector3, c0: Vector3, c1: Vector3, col: Color, righe: int, lar: float, insella := 0.2, buchi := 0.05, spes := 0.05, frange := 0.08) -> void:
	var l := e0.distance_to(e1)
	var n := maxi(2, roundi(l / lar))
	var nor := (e1 - e0).cross(c0 - e0).normalized()
	if nor.y < 0.0:
		nor = -nor
	var p := func(u: float, w: float) -> Vector3:      # u lungo la gronda, w dal colmo (0) alla gronda (1)
		return c0.lerp(c1, u).lerp(e0.lerp(e1, u), w) - Vector3(0, insella * sin(PI * clampf(u, 0.0, 1.0)) * (1.0 - w * 0.6), 0)
	o._prim(NERO, Vector3.ZERO, true, 1.0)      # il buio sotto
	for i in 4:
		for e: float in [-0.05, -0.14]:
			o.quad(p.call(i / 4.0, 0.0) + nor * e, p.call((i + 1) / 4.0, 0.0) + nor * e, p.call((i + 1) / 4.0, 0.98) + nor * e, p.call(i / 4.0, 0.98) + nor * e, k(col, 0.22))
	o._end()
	for j in range(righe - 1, -1, -1):
		var fase := 0.5 * (j % 2)
		for i in range(-1 if fase > 0.0 else 0, n):
			if r.randf() < buchi:
				continue
			var u0 := maxf((i + fase + 0.02) / n, 0.0)
			var u1 := minf((i + fase + 0.98) / n, 1.0)
			if u1 - u0 < 0.15 / n:
				continue
			var w0 := maxf((j - 0.15) / righe, 0.0)
			var w1 := (j + 1.0 + r.randf_range(-frange, frange)) / righe
			var st := sp(r, 0.03) + (sp(r, 0.25) if r.randf() < 0.05 else 0.0)
			var alza := nor * (spes * 0.5 + r.randf() * spes * 0.4)
			scandola(o, p.call(u0, w0), p.call(u1, w0), p.call(u1, w1 + st / righe) + alza, p.call(u0, w1 - st / righe) + alza, nor, spes, k(col, r.randf_range(0.72, 1.25)))


## tetto a due falde col colmo lungo x (o lungo z con t girato)
static func tetto(o: W3DBuilder, r: RandomNumberGenerator, t: Transform3D, l: float, w: float, alza: float, col: Color, righe := 7, lar := 0.42, insella := 0.22, buchi := 0.05, spes := 0.05) -> void:
	o.parte("tetto")
	var c0 := t * Vector3(-l * 0.5, alza, 0)
	var c1 := t * Vector3(l * 0.5, alza, 0)
	for e: float in [-1.0, 1.0]:
		falda(o, r, t * Vector3(-l * 0.5, 0, e * w * 0.5), t * Vector3(l * 0.5, 0, e * w * 0.5), c0, c1, col, righe, lar, insella, buchi, spes)
	o.parte("colmo")
	var pp: Array = []
	for i in 7:
		var u := i / 6.0
		pp.append(c0.lerp(c1, u * 1.04 - 0.02) - Vector3(0, insella * sin(PI * u) - 0.05, 0))
	o.tubo(pp, [0.1, 0.11, 0.1, 0.11, 0.1, 0.11, 0.1], 6, k(col, 0.62), 0.12)


## tetto a cono, a giri di scandole; la punta pende
static func cono(o: W3DBuilder, r: RandomNumberGenerator, c: Vector3, rr: float, h: float, punta: Vector3, col: Color, righe := 6, n0 := 16, spes := 0.05, buchi := 0.03, frange := 0.1) -> void:
	o.parte("tetto")
	var asse_ := func(w: float) -> Vector3: return c + Vector3(0, h * (1.0 - w), 0) + punta * pow(maxf(1.0 - w, 0.0), 2.2)
	var rag := func(w: float) -> float: return rr * lerpf(w, pow(w, 1.35), 0.55)
	var giri: Array = []
	for i in 6:
		var g: Array = []
		for s in 10:
			g.append((asse_.call(i / 5.0) as Vector3) + giro(TAU * s / 10.0, float(rag.call(i / 5.0)) * 0.94, -0.04))
		giri.append(g)
	o._prim(NERO, Vector3.ZERO, true, 1.0)
	for i in 5:
		for s in 10:
			o.quad(giri[i][s], giri[i][(s + 1) % 10], giri[i + 1][(s + 1) % 10], giri[i + 1][s], k(col, 0.25))
	for s in 10:
		o.tri(c + Vector3(0, 0.05, 0), giri[5][s], giri[5][(s + 1) % 10], k(col, 0.2))
	o._end()
	for j in range(righe - 1, -1, -1):
		var w0 := maxf((j - 0.2) / righe, 0.02)
		var w1 := float(j + 1) / righe
		var n := maxi(5, roundi(n0 * float(rag.call(w1)) / rr))
		for i in n:
			if r.randf() < buchi:
				continue
			var a0 := TAU * (i + 0.02 + 0.5 * (j % 2)) / n
			var a1 := TAU * (i + 0.98 + 0.5 * (j % 2)) / n
			var am := (a0 + a1) * 0.5
			var nor := giro(am, 1.0, rr / h).normalized()
			var ww := w1 + r.randf_range(-frange, frange) / righe
			var su: Vector3 = asse_.call(w0)
			var gi: Vector3 = asse_.call(ww)
			scandola(o, su + giro(a0, rag.call(w0)), su + giro(a1, rag.call(w0)), gi + giro(a1, rag.call(ww)) + nor * 0.03, gi + giro(a0, rag.call(ww)) + nor * 0.03, nor, spes, k(col, r.randf_range(0.72, 1.25)))
	o.tubo([asse_.call(0.12), asse_.call(0.0) + Vector3(0, 0.1, 0) + punta * 0.12], [float(rag.call(0.12)) * 1.05, 0.02], 6, k(col, 0.7), 0.08)


## parete di assi verticali fra a e b (a terra); cima = altezza lungo u (0..1)
static func tavolato(o: W3DBuilder, r: RandomNumberGenerator, a: Vector3, b: Vector3, cima: Callable, lar: float, col: Color, vani: Array = [], manca := 0.03) -> void:
	var l := a.distance_to(b)
	var d := (b - a) / l
	var n := maxi(1, roundi(l / lar))
	var fuori := d.cross(Vector3.UP)
	for i in n:
		var u := (i + 0.5) / n
		if r.randf() < manca:
			continue
		var y0 := r.randf_range(0.0, 0.05)
		var y1: float = float(cima.call(u)) - r.randf_range(0.0, 0.06)
		var pezzi: Array = [[y0, y1]]
		for g: Array in vani:      # [x0, x1, y0, y1]
			if u * l > float(g[0]) and u * l < float(g[1]):
				pezzi = []
				if float(g[2]) > 0.15:
					pezzi.append([y0, g[2]])
				if y1 - float(g[3]) > 0.15:
					pezzi.append([g[3], y1])
		for q: Array in pezzi:
			var p := a + d * (u * l) + fuori * sp(r, 0.02)
			F.asse(o, p + Vector3(0, q[0], 0), p + d * sp(r, 0.03) + Vector3(0, q[1], 0), l / n * 0.97, 0.06, k(col, r.randf_range(0.72, 1.22)), fuori, 1, 0.05)


## porta di assi con le bande, appesa al cardine c; apre = angolo (0 chiusa verso +x)
static func anta(o: W3DBuilder, r: RandomNumberGenerator, c: Vector3, w: float, h: float, apre: float, col: Color) -> void:
	var b := Basis(Vector3.UP, apre)
	var n := maxi(2, roundi(absf(w) / 0.22))
	for i in n:
		var x := w * (i + 0.5) / n
		F.asse(o, c + b * Vector3(x, 0.03, 0), c + b * Vector3(x, h - r.randf() * 0.03, 0), absf(w) / n * 0.97, 0.06, k(col, r.randf_range(0.75, 1.2)), b * Vector3.BACK, 1, 0.04)
	for y: float in [0.2, 0.78]:
		F.asse(o, c + b * Vector3(0, h * y, 0.045), c + b * Vector3(w * 0.96, h * y + sp(r, 0.03), 0.045), 0.03, 0.1, FERRO, Vector3.UP, 1, 0.03)
	o.palla(c + b * Vector3(w * 0.86, h * 0.48, 0.07), Vector3.ONE * 0.05, k(FERRO, 1.6), 6, 3, 0.0)


## finestra: stipiti di legno o pietra, vetro acceso o buio, crociera storta
static func finestra(o: W3DBuilder, r: RandomNumberGenerator, t: Transform3D, w: float, h: float, vetro: Color, col: Color) -> void:
	o.box(t * posto(Vector3(0, 0, 0)), Vector3(w, h, 0.05), vetro, 0.0, 8)
	for e: float in [-1.0, 1.0]:
		F.asse(o, t * Vector3(e * w * 0.54, -h * 0.58, 0.04), t * Vector3(e * w * 0.54 + sp(r, 0.03), h * 0.58, 0.04), 0.1, 0.12, col, t.basis.z, 1, 0.08)
		F.asse(o, t * Vector3(-w * 0.62, e * h * 0.54, 0.05), t * Vector3(w * 0.62, e * h * 0.54 + sp(r, 0.03), 0.05), 0.12, 0.1, k(col, 1.1), Vector3.UP, 1, 0.08)
	F.asse(o, t * Vector3(sp(r, 0.03), -h * 0.5, 0.04), t * Vector3(sp(r, 0.05), h * 0.5, 0.04), 0.045, 0.04, k(col, 0.7), t.basis.z, 1)
	F.asse(o, t * Vector3(-w * 0.5, sp(r, 0.05), 0.04), t * Vector3(w * 0.5, sp(r, 0.05), 0.04), 0.04, 0.045, k(col, 0.7), Vector3.UP, 1)


## lanterna di ferro appesa a un gancio
static func lanterna(o: W3DBuilder, c: Vector3, su: float, col := Color(1.0, 0.75, 0.36, 0.15)) -> void:
	o.parte("lanterna")
	if su > 0.0:
		o.tubo([c + Vector3(0, 0.24, 0), c + Vector3(0, 0.24 + su, 0)], [0.014, 0.014], 3, FERRO, 0.0, false)
	o.tubo([c + Vector3(0, -0.13, 0), c + Vector3(0, 0.12, 0)], [0.09, 0.075], 6, col, 0.0, true, 0.0)
	o.tubo([c + Vector3(0, 0.11, 0), c + Vector3(0, 0.14, 0), c + Vector3(0, 0.25, 0)], [0.13, 0.13, 0.03], 6, FERRO, 0.0, true, 0.0)
	o.tubo([c + Vector3(0, -0.18, 0), c + Vector3(0, -0.13, 0)], [0.12, 0.12], 6, FERRO, 0.0, true, 0.0)
	for i in 6:
		var d := giro(TAU * i / 6.0, 1.0)
		o.tubo([c + d * 0.105 + Vector3(0, -0.14, 0), c + d * 0.095 + Vector3(0, 0.12, 0)], [0.012, 0.012], 3, FERRO, 0.0, false)


static func torcia(o: W3DBuilder, r: RandomNumberGenerator, p: Vector3, lamps: Array, forza := 1.6) -> void:
	o.parte("torcia")
	var top := p + Vector3(sp(r, 0.08), 1.25, sp(r, 0.08))
	o.tubo([p, p.lerp(top, 0.5) + Vector3(sp(r, 0.03), 0, sp(r, 0.03)), top], [0.07, 0.055, 0.06], 6, LEGNO, 0.1)
	o.tubo([top - Vector3(0, 0.08, 0), top + Vector3(0, 0.12, 0)], [0.08, 0.14], 7, FERRO, 0.05)
	o.tubo([top + Vector3(0, 0.05, 0), top + Vector3(0, 0.2, 0), top + Vector3(sp(r, 0.05), 0.4, sp(r, 0.05)), top + Vector3(sp(r, 0.1), 0.65, sp(r, 0.1))], [0.1, 0.14, 0.08, 0.0], 6, Color(1.0, 0.5, 0.12, 0.12), 0.12)
	o.tubo([top + Vector3(0, 0.1, 0), top + Vector3(0, 0.25, 0), top + Vector3(0, 0.45, 0)], [0.06, 0.07, 0.0], 5, Color(1.0, 0.85, 0.4, 0.12), 0.05)
	lamps.append(Vector4(top.x, top.y + 0.2, top.z, forza))


static func falo(o: W3DBuilder, r: RandomNumberGenerator, lamps: Array) -> void:
	o.parte("focolare")
	for q in 9:
		var s := r.randf_range(0.2, 0.3)
		F.roccia(o, giro(TAU * q / 9.0 + sp(r, 0.1), 1.0, 0.08), Vector3(s, s * 0.7, s), k(PIETRA, r.randf_range(0.6, 1.0)), 6, 3, 7)
	o.palla(Vector3(0, 0, 0), Vector3(0.85, 0.12, 0.85), Color(0.07, 0.06, 0.06), 10, 4, 0.05)
	for q in 6:
		var a := TAU * q / 6.0 + sp(r, 0.2)
		o.tubo([giro(a, 0.75, 0.08), giro(a, 0.3, 0.6), giro(a + PI, 0.12, 1.05 + r.randf() * 0.2)], [0.09, 0.08, 0.05], 5, Color(0.11, 0.075, 0.06), 0.1)
	o.parte("fiamma")
	for q in 5:
		var a := TAU * q / 5.0
		var h := r.randf_range(0.7, 1.15)
		o.tubo([giro(a, 0.22, 0.12), giro(a + 0.4, 0.3, h * 0.4), giro(a + 0.9, 0.16, h * 0.75), giro(a + 1.4, 0.1, h)], [0.16, 0.18, 0.1, 0.0], 5, Color(0.98, 0.42, 0.1, 0.12), 0.12)
	o.tubo([Vector3(0, 0.15, 0), Vector3(0, 0.5, 0), Vector3(0.05, 1.0, 0.03), Vector3(-0.04, 1.5, 0)], [0.2, 0.24, 0.13, 0.0], 6, Color(1.0, 0.72, 0.3, 0.12), 0.1)
	lamps.append(Vector4(0, 1.0, 0, 2.4))


## tenda a capanna: due pali incrociati, il telo che cede, la bocca buia, toppe e tiranti
static func tenda(o: W3DBuilder, r: RandomNumberGenerator, c: Vector3, yaw: float, col: Color) -> void:
	var b := Basis(Vector3.UP, yaw)
	var l := 2.7
	var w := 2.5
	var h := r.randf_range(1.85, 2.15)
	o.parte("pali")
	for z: float in [-l * 0.5, l * 0.5]:
		for e: float in [-1.0, 1.0]:
			o.tubo([c + b * Vector3(e * w * 0.5, 0, z), c + b * Vector3(e * 0.03, h, z), c + b * Vector3(-e * 0.22, h + 0.36 + r.randf() * 0.15, z)], [0.05, 0.045, 0.03], 5, LEGNO_S, 0.08)
	o.mat = W3DBuilder.M_PLAIN
	o.parte("telo")
	for e: float in [-1.0, 1.0]:
		var g: Array = []
		for i in 6:
			var u := i / 5.0
			var riga: Array = []
			for j in 5:
				var s := j / 4.0
				var ced := 0.16 * sin(PI * u) * sin(PI * minf(s + 0.15, 1.0))
				riga.append(c + b * Vector3(e * w * 0.5 * s * (1.06 if j == 4 else 1.0) - e * ced * 0.6, h * (1.0 - s) - ced * (1.0 - s * 0.4) + (sp(r, 0.03) if j == 4 else 0.0) + 0.02, (u - 0.5) * l * 1.06))
			g.append(riga)
		o._prim(col, Vector3.UP)
		for i in 5:
			for j in 4:
				o.quad(g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1], o.shade(k(col, 0.86 if i % 2 == 0 else 1.06), 0.05))
		o._end()
		var q: Vector3 = (g[2][2] as Vector3).lerp(g[3][2], 0.4)      # la toppa
		var n := (b * Vector3(e * h, w * 0.5, 0)).normalized()
		o.quad(q + n * 0.02 + b * Vector3(0, 0.2, -0.2), q + n * 0.02 + b * Vector3(0, 0.22, 0.18), q + n * 0.02 + b * Vector3(e * 0.16, -0.16, 0.22), q + n * 0.02 + b * Vector3(e * 0.15, -0.14, -0.2), o.shade(k(col, 0.55), 0.0))
	o.tri(c + b * Vector3(0, h * 0.97, -l * 0.5), c + b * Vector3(-w * 0.49, 0, -l * 0.5), c + b * Vector3(w * 0.49, 0, -l * 0.5), o.shade(k(col, 0.6), 0.0))
	o.tri(c + b * Vector3(0, h * 0.94, l * 0.44), c + b * Vector3(-w * 0.46, 0, l * 0.44), c + b * Vector3(w * 0.46, 0, l * 0.44), NERO)
	for e: float in [-1.0, 1.0]:      # i lembi scostati
		o.tri(c + b * Vector3(0, h * 0.96, l * 0.5), c + b * Vector3(e * w * 0.5, 0, l * 0.52), c + b * Vector3(e * w * (0.3 if e > 0 else 0.12), 0.02, l * 0.62), o.shade(k(col, 1.1), 0.0))
	o.mat = W3DBuilder.M_NONE
	o.parte("tiranti")
	for z: float in [-1.0, 1.0]:
		o.tubo([c + b * Vector3(0, h, z * l * 0.5), c + b * Vector3(0, 0.05, z * l * 0.98)], [0.014, 0.014], 3, F.CORDA, 0.0, false)
		o.tubo([c + b * Vector3(0, -0.02, z * l * 0.96), c + b * Vector3(0, 0.2, z * l * 1.0)], [0.035, 0.03], 4, LEGNO_S, 0.1)


## figura velata di pietra: china, le mani sul viso che non c'e'. ginocchio = in ginocchio, seduta su un gradino
static func dolente(o: W3DBuilder, r: RandomNumberGenerator, c: Vector3, yaw: float, h: float, col: Color, ginocchio := false) -> void:
	o.parte("figura")
	var t := Transform3D(Basis(Vector3.UP, yaw + sp(r, 0.12)) * Basis(Vector3.BACK, sp(r, 0.05)), c)
	var s := h / 1.75
	var pt := func(x: float, y: float, z: float) -> Vector3: return t * (Vector3(x, y, z) * s)
	const N := 10
	var pr: Array = [[0.0, 0.36, 0.32, 0.0], [0.5, 0.26, 0.24, 0.0], [0.95, 0.23, 0.19, 0.02], [1.28, 0.27, 0.18, 0.05], [1.42, 0.12, 0.13, 0.1]]
	if ginocchio:
		pr = [[0.0, 0.36, 0.5, -0.08], [0.2, 0.34, 0.46, -0.08], [0.42, 0.28, 0.3, -0.04], [0.85, 0.26, 0.2, 0.08], [1.0, 0.12, 0.13, 0.16]]
	var g: Array = []
	for i in pr.size():
		var q: Array = pr[i]
		var riga: Array = []
		for a in N:
			var an := TAU * a / N
			var pg := 1.0 + (0.13 if a % 2 == 0 else -0.1) * (1.0 - float(i) / pr.size())
			riga.append(pt.call(cos(an) * float(q[1]) * pg, q[0], sin(an) * float(q[2]) * pg + float(q[3])))
		g.append(riga)
	o._prim(col, Vector3.UP, true, 1.0)
	for i in pr.size() - 1:
		for a in N:
			o.quad(g[i][a], g[i][(a + 1) % N], g[i + 1][(a + 1) % N], g[i + 1][a], o.shade(k(col, 1.08 if a % 2 == 0 else 0.8), 0.02))
	o._end()
	var dy := -0.42 if ginocchio else 0.0
	var dz := 0.1 if ginocchio else 0.0
	o.tubo([pt.call(0, 1.34 + dy, 0.0 + dz), pt.call(0, 1.5 + dy, 0.04 + dz), pt.call(0, 1.66 + dy, 0.08 + dz), pt.call(0, 1.75 + dy, 0.03 + dz)], [0.13 * s, 0.175 * s, 0.14 * s, 0.02 * s], 8, k(col, 1.05), 0.05)      # il velo
	o.palla(pt.call(0, 1.5 + dy, 0.16 + dz), Vector3(0.095, 0.125, 0.09) * s, NERO, 7, 4, 0.0)
	for e: float in [-1.0, 1.0]:
		o.tubo([pt.call(e * 0.24, 1.25 + dy, 0.05 + dz), pt.call(e * 0.29, 1.02 + dy, 0.2 + dz), pt.call(e * 0.08, 1.4 + dy, 0.27 + dz)], [0.1 * s, 0.1 * s, 0.05 * s], 6, k(col, 0.95), 0.06)
		for i in 3:
			o.tubo([pt.call(e * 0.08, 1.38 + dy, 0.27 + dz), pt.call(e * (0.05 + 0.025 * i), 1.54 + dy, 0.26 + dz)], [0.022 * s, 0.013 * s], 4, k(col, 1.1), 0.05)


## colonna scanalata con base e capitello; se rotta e' piu' bassa e scheggiata
static func colonna(o: W3DBuilder, c: Vector3, h: float, rr: float, col: Color, rotta: bool) -> void:
	o.parte("colonna")
	F.strati(o, posto(c), [[0.0, F.rett(o, rr * 3.0, rr * 3.0, 0.08)], [rr * 0.5, F.rett(o, rr * 3.0, rr * 3.0, 0.08)]], k(col, 0.8))
	F.strati(o, posto(c + Vector3(0, rr * 0.5, 0)), [[0.0, F.tondo(o, rr * 1.35, 12, 0.01)], [rr * 0.3, F.tondo(o, rr * 1.4, 12, 0.01)], [rr * 0.55, F.tondo(o, rr * 1.1, 12, 0.01)]], k(col, 0.95))
	var y1 := h if rotta else h - rr * 1.0
	F.rocchio(o, c + Vector3(0, rr * 1.0, 0), c + Vector3(o.rn.randf_range(-0.04, 0.04), y1, o.rn.randf_range(-0.04, 0.04)), rr, col, rotta)
	if not rotta:
		F.strati(o, posto(c + Vector3(0, y1 - 0.02, 0)), [[0.0, F.tondo(o, rr * 1.0, 8, 0.01)], [rr * 0.5, F.tondo(o, rr * 1.5, 8, 0.02)]], k(col, 1.05))
		F.concio(o, posto(c + Vector3(0, y1 + rr * 0.45, 0)), Vector3(rr * 3.1, rr * 0.55, rr * 3.1), k(col, 0.92), 0.08)


static func balla(o: W3DBuilder, r: RandomNumberGenerator, c: Vector3, yaw: float) -> void:
	o.parte("balla")
	var d := giro(yaw, 0.42)
	var col := k(PAGLIA, r.randf_range(0.95, 1.2))
	c += Vector3(0, 0.42, 0)
	o.tubo([c - d, c - d * 0.6, c + d * 0.6, c + d], [0.39, 0.43, 0.43, 0.39], 11, col, 0.04)
	o.tubo([c + d * 0.6, c - d, c - d * 1.01], [0.2, 0.38, 0.0], 11, k(col, 0.8), 0.04, false)
	for e: float in [-0.4, 0.4]:
		o.tubo([c + d * (e - 0.05), c + d * (e + 0.05)], [0.445, 0.445], 11, F.CORDA, 0.01, false)
	for i in 6:
		var a := r.randf() * TAU
		var p := c + d * sp(r, 0.9) + (d.normalized().cross(Vector3.UP) * cos(a) + Vector3(0, sin(a), 0)) * 0.42
		F.nastro(o, [p, p + (p - c).normalized() * 0.1, p + (p - c).normalized() * 0.16 - Vector3(0, 0.1, 0)], 0.035, k(col, 1.25))


## fagotto umano fasciato e legato, appeso per i piedi a `su`
static func fagotto(o: W3DBuilder, r: RandomNumberGenerator, su: Vector3, l: float, s: float) -> void:
	o.parte("fagotto")
	var p := su - Vector3(0, l, 0)
	o.tubo([su, p], [0.022, 0.022], 4, F.CORDA, 0.0, false)
	var q := func(y: float) -> Vector3: return p + Vector3(sin(y * 3.0) * 0.04, -y, cos(y * 2.0) * 0.03 - 0.03) * s
	var panno := Color(0.4, 0.36, 0.28)
	o.tubo([q.call(-0.02), q.call(0.1), q.call(0.4), q.call(0.8), q.call(1.15), q.call(1.38), q.call(1.5), q.call(1.68), q.call(1.76)], [0.03 * s, 0.09 * s, 0.13 * s, 0.17 * s, 0.22 * s, 0.17 * s, 0.1 * s, 0.13 * s, 0.05 * s], 8, panno, 0.07)
	for y: float in [0.12, 0.45, 0.8, 1.12, 1.46]:
		var rr: float = {0.12: 0.105, 0.45: 0.15, 0.8: 0.185, 1.12: 0.235, 1.46: 0.12}[y]
		o.tubo([(q.call(y) as Vector3) + Vector3(0, 0.02, 0), (q.call(y) as Vector3) - Vector3(0, 0.02, 0)], [rr * s, rr * s], 8, F.CORDA, 0.03, false)


# ------------------------------------------------------------------ edifici del mondo aperto
static func _mulino(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array) -> void:
	var st := Color(0.34, 0.31, 0.29)
	var asse_ := func(y: float) -> Vector3: return Vector3(0.34 * pow(y / 5.6, 1.6), y, -0.1 * y / 5.6)
	var rag := func(y: float) -> float: return lerpf(2.12, 1.5, y / 5.6) + 0.1 * pow(1.0 - y / 5.6, 4.0)
	o.parte("muro")
	o.tubo([asse_.call(0.0), asse_.call(2.8), asse_.call(5.6)], [1.92, 1.6, 1.3], 12, k(LEGNO_S, 0.35), 0.0, true, 0.0)
	const FR := PI / 2
	var vani := [[0.0, 0.25, 0.0, 2.0], [-0.42, 0.2, 3.25, 4.0], [0.42, 0.15, 3.35, 3.85]]
	for j in 14:
		var y := j * 0.4
		var n := 15 - j / 5
		for i in n:
			var a := TAU * (i + 0.5 * (j % 2) + sp(r, 0.05)) / n
			var salta := false
			for g: Array in vani:
				if absf(angle_difference(a, FR + float(g[0]))) < float(g[1]) + 0.08 and y + 0.3 > float(g[2]) and y + 0.1 < float(g[3]):
					salta = true
			if salta:
				continue
			var rr: float = rag.call(y)
			F.mattone(o, posto((asse_.call(y) as Vector3) + giro(a, rr - 0.2), -a + PI / 2), Vector3(TAU * rr / n * 0.985, 0.395, 0.42 + sp(r, 0.04)), k(st, r.randf_range(0.72, 1.16)))
	o.parte("porta")
	var zp := 2.02
	o.box(posto(Vector3(0, 1.0, zp - 0.35)), Vector3(1.2, 2.1, 0.1), NERO, 0.0, 8)
	arco(o, posto(Vector3(0, 0, zp - 0.1)), 1.1, 1.75, 0.35, 0.26, 0.4, k(st, 1.1), 7)
	for e: float in [-1.0, 1.0]:
		for q in 4:
			F.concio(o, posto(Vector3(e * 0.68, q * 0.44, zp - 0.1), sp(r, 0.05)), Vector3(0.28 + 0.08 * (q % 2), 0.43, 0.42), k(st, r.randf_range(0.95, 1.2)), 0.1)
	anta(o, r, Vector3(-0.52, 0.0, zp + 0.05), 1.0, 1.85, -0.75, LEGNO)
	F.concio(o, posto(Vector3(0, 0, zp + 0.35)), Vector3(1.5, 0.14, 0.6), k(st, 0.8), 0.1)
	o.parte("finestre")      # due occhi: uno acceso, uno con lo scuro che pende
	var f1 := FR - 0.42
	var f2 := FR + 0.42
	finestra(o, r, posto((asse_.call(3.62) as Vector3) + giro(f1, 1.68), -f1 + PI / 2), 0.82, 0.78, Color(1.0, 0.8, 0.45, 0.2), LEGNO_S)
	finestra(o, r, posto((asse_.call(3.6) as Vector3) + giro(f2, 1.66), -f2 + PI / 2), 0.62, 0.58, NERO, LEGNO_S)
	var pf := (asse_.call(3.85) as Vector3) + giro(f2 + 0.24, 1.78)
	F.asse(o, pf, pf + Vector3(-0.22, -0.7, 0.1), 0.34, 0.05, k(LEGNO, 0.8), giro(f2, 1.0), 1, 0.05)
	cono(o, r, (asse_.call(5.5) as Vector3), 1.98, 2.7, Vector3(0.75, -0.1, -0.35), Color(0.2, 0.13, 0.1), 7, 20)
	# le pale: aste, regoli e tela strappata
	var m := Vector3(0.3, 5.0, 2.0)
	o.parte("mozzo")
	o.tubo([m - Vector3(0, 0, 0.75), m + Vector3(0, 0, 0.35)], [0.2, 0.22], 8, LEGNO_S, 0.05)
	o.tubo([m + Vector3(0, 0, 0.3), m + Vector3(0, 0, 0.42), m + Vector3(0, 0, 0.5)], [0.3, 0.28, 0.1], 8, FERRO, 0.04)
	for q in 4:
		var b := Basis(Vector3.BACK, PI * 0.25 + q * PI * 0.5 + 0.09)
		var z := Vector3(0, 0, 0.32)
		var lung := 3.6 if q != 1 else 2.0      # una e' spezzata
		o.parte("pala")
		F.asse(o, m + z, m + z + b * Vector3(0, lung, 0) + Vector3(0, 0, 0.05), 0.17, 0.13, LEGNO, Vector3.BACK, 3, 0.1)
		var n := int((lung - 0.7) / 0.42)
		for i in n:
			var y := 0.75 + i * 0.42
			F.asse(o, m + z + b * Vector3(-0.12, y, 0.08), m + z + b * Vector3(0.78, y + sp(r, 0.05), 0.08), 0.06, 0.04, k(LEGNO_C, r.randf_range(0.7, 1.1)), Vector3.BACK, 1, 0.1)
		F.asse(o, m + z + b * Vector3(0.76, 0.7, 0.08), m + z + b * Vector3(0.74, 0.75 + (n - 1) * 0.42, 0.08), 0.06, 0.05, LEGNO_C, Vector3.BACK, 2, 0.1)
		o.mat = W3DBuilder.M_PLAIN
		o.parte("tela")
		for i in n - 1:
			if r.randf() < (0.22 if q != 1 else 0.6):
				continue
			var y := 0.75 + i * 0.42
			var st2 := r.randf() < 0.25
			var p := func(x: float, yy: float, zz: float) -> Vector3: return m + z + b * Vector3(x, yy, zz)
			var c := o.shade(k(Color(0.44, 0.39, 0.3), r.randf_range(0.75, 1.1)), 0.0)
			o.quad(p.call(0.06, y, 0.12), p.call(0.42, y, 0.2), p.call(0.42, y + 0.42, 0.2), p.call(0.06, y + 0.42, 0.12), c)
			if st2:
				o.tri(p.call(0.42, y + 0.42, 0.2), p.call(0.42, y + 0.1, 0.2), p.call(0.68, y + 0.4, 0.13), c)
			else:
				o.quad(p.call(0.42, y, 0.2), p.call(0.74, y, 0.12), p.call(0.74, y + 0.42, 0.12), p.call(0.42, y + 0.42, 0.2), k(c, 0.92))
		o.mat = W3DBuilder.M_NONE
		if q == 2:
			fagotto(o, r, m + z + b * Vector3(0.0, 3.3, 0.02), 0.35, 0.72)
	# attorno: la macina spezzata e i sacchi
	o.parte("macina")
	F.strati(o, Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, 1.25), Vector3(1.75, 0.55, 2.0)), [[0.0, F.tondo(o, 0.62, 14, 0.02)], [0.2, F.tondo(o, 0.6, 14, 0.02)]], k(st, 0.9), Color(0, 0, 0, 0), true)
	F.incavo(o, Vector3(1.83, 0.6, 2.24), Vector3(0.4, 0.35, 1.0), 0.1, 0.1, 0.0, st)
	for q in 3:
		o.parte("sacco")
		F.sacco(o, r, Vector3(-2.3 + q * 0.52, 0, 2.35 + 0.2 * (q % 2)), 0.5, Color(0.36, 0.3, 0.2))
	cols.append(["c", Vector2.ZERO, 2.2])


static func _granaio(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array) -> void:
	var rosso := Color(0.29, 0.125, 0.095)
	var X := 3.6
	var Z := 2.5
	o.parte("buio")
	o.box(posto(Vector3(0, 1.75, 0)), Vector3(X * 2 - 0.3, 3.4, Z * 2 - 0.3), NERO, 0.0, 8)
	o.parte("zoccolo")
	for e: float in [-1.0, 1.0]:
		corsi(o, r, posto(Vector3(0, 0, e * Z)), -X - 0.12, X + 0.12, 0.36, 0.34, PIETRA, [[-1.4, 1.4, -1, 9]] if e > 0 else [], 0.36, 0.55)
		corsi(o, r, posto(Vector3(e * X, 0, 0), PI / 2), -Z, Z, 0.36, 0.34, PIETRA, [], 0.36, 0.55)
	o.parte("pareti")
	var pari := func(_u: float) -> float: return 3.42
	tavolato(o, r, Vector3(-X, 0.3, Z), Vector3(X, 0.3, Z), pari, 0.33, rosso, [[X - 1.4, X + 1.4, -1.0, 2.5]], 0.04)
	tavolato(o, r, Vector3(-X, 0.3, -Z), Vector3(X, 0.3, -Z), pari, 0.33, rosso, [], 0.05)
	var timp := func(u: float) -> float: return 3.3 + 1.85 * (1.0 - absf(u * 2.0 - 1.0))
	for e: float in [-1.0, 1.0]:
		tavolato(o, r, Vector3(e * X, 0.3, -Z), Vector3(e * X, 0.3, Z), timp, 0.33, k(rosso, 0.92), [[Z - 0.4, Z + 0.4, 3.4, 4.2]] if e > 0 else [], 0.04)
	o.parte("travi")
	for x: float in [-X, X]:
		for z: float in [-Z, Z]:
			F.asse(o, Vector3(x * 1.01, 0.3, z * 1.01), Vector3(x * 1.01 + sp(r, 0.08), 3.7, z * 1.01), 0.24, 0.24, LEGNO_S, Vector3.BACK, 2, 0.08)
	F.asse(o, Vector3(-X, 2.92, Z + 0.06), Vector3(X, 2.92, Z + 0.06), 0.1, 0.18, k(LEGNO_S, 1.2), Vector3.UP, 3, 0.1)
	tetto(o, r, posto(Vector3(0, 3.5, 0)), 7.9, 5.9, 2.05, Color(0.2, 0.14, 0.11), 8, 0.44, 0.38, 0.04)
	o.parte("portone")      # un'anta chiusa, l'altra scostata sul buio
	for e: float in [-1.0, 1.0]:
		F.asse(o, Vector3(e * 1.45, 0, Z + 0.08), Vector3(e * 1.45, 2.95, Z + 0.08), 0.18, 0.16, LEGNO_S, Vector3.BACK, 2, 0.08)
	anta(o, r, Vector3(-1.36, 0.05, Z + 0.12), 1.34, 2.72, 0.0, LEGNO_C)
	anta(o, r, Vector3(1.36, 0.05, Z + 0.14), -1.34, 2.72, 0.62, LEGNO_C)
	F.asse(o, Vector3(-1.3, 0.3, Z + 0.19), Vector3(-0.08, 2.5, Z + 0.19), 0.05, 0.14, LEGNO_S, Vector3.BACK, 1)
	F.asse(o, Vector3(-1.3, 2.5, Z + 0.2), Vector3(-0.08, 0.3, Z + 0.2), 0.05, 0.14, LEGNO_S, Vector3.BACK, 1)
	F.teschietto(o, Vector3(0, 3.18, Z + 0.24), Basis(Vector3.RIGHT, 0.5), 0.75, 1.15)
	o.parte("abbaino")      # l'apertura del fienile: luce accesa e l'argano
	for e: float in [-1.0, 1.0]:
		F.asse(o, Vector3(e * 0.55, 3.35, Z + 0.1), Vector3(e * 0.55, 4.45, Z + 0.1), 0.12, 0.7, LEGNO_S, Vector3.BACK, 1, 0.06)
	o.box(posto(Vector3(0, 3.95, Z + 0.32)), Vector3(1.0, 0.8, 0.06), Color(1.0, 0.75, 0.4, 0.15), 0.0, 8)
	F.asse(o, Vector3(0.12, 3.5, Z + 0.4), Vector3(0.1, 4.4, Z + 0.4), 0.06, 0.05, LEGNO_S, Vector3.BACK, 1)
	for e: float in [-1.0, 1.0]:
		falda(o, r, Vector3(e * 0.82, 4.35, Z - 0.9), Vector3(e * 0.82, 4.35, Z + 0.72), Vector3(0, 4.95, Z - 0.9), Vector3(0, 4.95, Z + 0.78), Color(0.2, 0.14, 0.11), 3, 0.4, 0.0, 0.0)
	F.asse(o, Vector3(0, 4.78, Z - 0.4), Vector3(0.03, 4.72, Z + 1.55), 0.14, 0.16, LEGNO_S, Vector3.UP, 1, 0.05)
	fagotto(o, r, Vector3(0.03, 4.66, Z + 1.42), 0.4, 0.95)
	for q: Array in [[-3.0, 0, 3.55, 0.3], [-2.05, 0, 3.9, 1.2], [-2.6, 0.78, 3.7, 0.7], [2.9, 0, 3.4, 1.5]]:
		balla(o, r, Vector3(q[0], q[1], q[2]), q[3])
	o.parte("forcone")
	o.tubo([Vector3(2.0, 0.02, 3.1), Vector3(2.08, 1.75, 2.72)], [0.028, 0.025], 5, LEGNO_C, 0.05)
	for e: float in [-0.12, 0.0, 0.12]:
		o.tubo([Vector3(2.08, 1.72, 2.72), Vector3(2.09 + e, 1.86, 2.7), Vector3(2.1 + e, 2.2, 2.68)], [0.018, 0.016, 0.0], 4, FERRO, 0.0)
	cols.append(["b", Vector2.ZERO, Vector2(3.7, 2.6), 0.0])


static func _stalla(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array) -> void:
	o.parte("pali")
	for x: float in [-3.0, -1.0, 1.0, 3.0]:
		for z: float in [-1.35, 1.3]:
			if z > 0 and absf(x) < 2.0:
				continue
			o.tubo([Vector3(x, 0, z), Vector3(x + sp(r, 0.07), 1.2, z + sp(r, 0.05)), Vector3(x + sp(r, 0.04), 2.35, z)], [0.15, 0.12, 0.12], 7, LEGNO_S, 0.1)
	o.tubo([Vector3(0, 0, 1.3), Vector3(-0.12, 1.1, 1.34), Vector3(0.02, 2.35, 1.3)], [0.16, 0.13, 0.12], 7, LEGNO_S, 0.1)
	for z: float in [-1.35, 1.3]:
		o.tubo([Vector3(-3.25, 2.3, z), Vector3(0, 2.18, z), Vector3(3.25, 2.32, z)], [0.1, 0.11, 0.1], 6, LEGNO, 0.08)
	for x: float in [-3.0, 0.0, 3.0]:      # saette
		for e: float in ([-1.0, 1.0] if x == 0.0 else [-signf(x)]):
			F.asse(o, Vector3(x, 1.65, 1.3), Vector3(x + e * 0.6, 2.22, 1.3), 0.09, 0.1, LEGNO, Vector3.BACK, 1)
	o.parte("pareti")
	tavolato(o, r, Vector3(-3.0, 0, -1.42), Vector3(3.0, 0, -1.42), func(_u: float) -> float: return 2.25, 0.3, LEGNO, [], 0.08)
	for e: float in [-1.0, 1.0]:
		tavolato(o, r, Vector3(e * 3.0, 0, -1.3), Vector3(e * 3.0, 0, 0.4), func(u: float) -> float: return 2.1 - 0.9 * u, 0.3, k(LEGNO, 0.9), [], 0.06)
	tetto(o, r, posto(Vector3(0, 2.28, 0)), 6.9, 3.9, 1.0, Color(0.3, 0.24, 0.13), 5, 0.34, 0.24, 0.02, 0.1)
	o.parte("divisori")
	for x: float in [-1.0, 1.0]:
		for y: float in [0.3, 0.62, 0.95]:
			F.asse(o, Vector3(x, y, -1.3), Vector3(x + sp(r, 0.05), y - 0.05, 1.05), 0.07, 0.2, k(LEGNO, r.randf_range(0.8, 1.2)), Vector3.UP, 2, 0.1)
		o.tubo([Vector3(x, 0, 1.08), Vector3(x + sp(r, 0.05), 1.3, 1.08)], [0.1, 0.085], 6, LEGNO_S, 0.1)
	for x: float in [-2.0, 0.0]:
		o.parte("mangiatoia")
		F.asse(o, Vector3(x - 0.7, 0.55, -0.72), Vector3(x + 0.7, 0.55, -0.72), 0.06, 0.28, LEGNO_C, Vector3(0, 1, 0.3), 1, 0.05)
		F.asse(o, Vector3(x - 0.7, 0.55, -1.2), Vector3(x + 0.7, 0.55, -1.2), 0.06, 0.28, LEGNO_C, Vector3(0, 1, -0.3), 1, 0.05)
		F.asse(o, Vector3(x - 0.7, 0.42, -0.96), Vector3(x + 0.7, 0.42, -0.96), 0.4, 0.06, LEGNO_S, Vector3.UP, 1, 0.05)
		o.palla(Vector3(x, 0.58, -0.96), Vector3(0.6, 0.15, 0.2), PAGLIA, 9, 4, 0.07)
		for i in 8:
			var p := Vector3(x + sp(r, 0.5), 0.66, -0.9)
			F.nastro(o, [p, p + Vector3(sp(r, 0.1), 0.08, 0.14), p + Vector3(sp(r, 0.15), -0.1, 0.28)], 0.035, k(PAGLIA, 1.25))
	o.parte("box chiuso")      # il terzo box e' stato inchiodato da fuori. Dalle fessure, i graffi
	for i in 4:
		F.asse(o, Vector3(1.0, 0.35 + i * 0.42, 1.2), Vector3(3.05, 0.35 + i * 0.42 + sp(r, 0.18), 1.4), 0.07, 0.24, k(LEGNO_C, r.randf_range(0.7, 1.05)), Vector3.UP, 2, 0.1)
	F.asse(o, Vector3(1.15, 0.2, 1.36), Vector3(2.9, 1.8, 1.46), 0.06, 0.22, LEGNO_S, Vector3.BACK, 1, 0.08)
	o.box(posto(Vector3(2.0, 0.95, 0.85)), Vector3(1.9, 1.9, 0.05), NERO, 0.0, 8)
	F.incavo(o, Vector3(2.35, 1.3, 1.36), Vector3.BACK, 0.09, 0.07, 0.2, LEGNO)
	o.parte("finimenti")
	for x: float in [-3.0, 0.0]:
		var c := Vector3(x + 0.05, 1.72, 1.46)
		o.tubo([c, c + Vector3(-0.17, -0.2, 0.03), c + Vector3(-0.13, -0.52, 0.03), c + Vector3(0.0, -0.64, 0.03), c + Vector3(0.13, -0.5, 0.03), c + Vector3(0.16, -0.2, 0.03), c], [0.035, 0.05, 0.06, 0.05, 0.06, 0.05, 0.035], 5, Color(0.17, 0.1, 0.07), 0.05)
	F.teschietto(o, Vector3(0.0, 2.05, 1.5), Basis(Vector3.RIGHT, 0.9), 0.8)      # teschio di cavallo
	for q: Array in [[-2.5, 0, 2.3, 0.2], [-1.6, 0, 2.55, 1.0]]:
		balla(o, r, Vector3(q[0], q[1], q[2]), q[3])
	o.parte("secchio")
	F._secchiello(o, Vector3(0.65, 0, 1.75), 0.2, 0.32)
	cols.append(["b", Vector2.ZERO, Vector2(3.2, 1.9), 0.0])


static func _capanna_del_cacciatore(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	o.parte("buio")
	o.box(posto(Vector3(0, 1.2, 0)), Vector3(3.9, 2.35, 2.5), NERO, 0.0, 8)
	o.parte("tronchi")
	for q in 8:
		var y := 0.2 + q * 0.31
		for e: float in [-1.0, 1.0]:
			var c := k(LEGNO, r.randf_range(0.78, 1.25))
			if e > 0 and y < 1.85:      # davanti: il vano della porta
				F.tronco(o, Vector3(-2.35 - r.randf() * 0.15, y, 1.4), Vector3(-0.5, y, 1.4), 0.17, 0.165, c, 7, 0.02)
				F.tronco(o, Vector3(0.5, y, 1.4), Vector3(2.35 + r.randf() * 0.15, y, 1.4), 0.165, 0.17, c, 7, 0.02)
			else:
				F.tronco(o, Vector3(-2.35 - r.randf() * 0.15, y, e * 1.4), Vector3(2.35 + r.randf() * 0.15, y, e * 1.4), 0.17, 0.165, c, 7, 0.03)
			F.tronco(o, Vector3(e * 2.1, y + 0.155, -1.7 - r.randf() * 0.1), Vector3(e * 2.1, y + 0.155, 1.7 + r.randf() * 0.1), 0.165, 0.17, k(LEGNO, r.randf_range(0.7, 1.15)), 7, 0.03)
	for q in 4:      # i timpani, a tronchi sempre piu' corti
		var y := 2.82 + q * 0.31
		var m := 1.35 - q * 0.36
		for e: float in [-1.0, 1.0]:
			F.tronco(o, Vector3(e * 2.1, y, -m), Vector3(e * 2.1, y, m), 0.16, 0.16, k(LEGNO, r.randf_range(0.7, 1.15)), 7, 0.0)
	tetto(o, r, posto(Vector3(0, 2.55, 0)), 5.4, 4.0, 1.5, Color(0.22, 0.16, 0.1), 6, 0.4, 0.2, 0.05)
	o.parte("muschio")
	for i in 5:
		o.palla(Vector3(sp(r, 2.2), 3.25 + 0.1 * i, -0.75 + 0.05 * i), Vector3(0.45, 0.1, 0.3), MUSCHIO, 7, 3, 0.1)
	o.parte("porta")
	for e: float in [-1.0, 1.0]:
		F.asse(o, Vector3(e * 0.52, 0, 1.52), Vector3(e * 0.5, 1.95, 1.52), 0.13, 0.2, LEGNO_S, Vector3.BACK, 1, 0.08)
	F.asse(o, Vector3(-0.68, 1.98, 1.52), Vector3(0.68, 1.95, 1.52), 0.2, 0.16, LEGNO_S, Vector3.UP, 1, 0.08)
	anta(o, r, Vector3(-0.45, 0.03, 1.56), 0.9, 1.88, -0.3, LEGNO)
	F.teschietto(o, Vector3(0, 2.3, 1.68), Basis(Vector3.RIGHT, 0.5), 0.6, 1.9)
	o.parte("finestra")
	finestra(o, r, posto(Vector3(1.4, 1.3, 1.62)), 0.5, 0.5, Color(1.0, 0.75, 0.4, 0.2), LEGNO_S)
	o.parte("camino")
	corsi(o, r, posto(Vector3(2.62, 0, -0.35), PI / 2), -0.5, 0.5, 1.9, 0.8, PIETRA, [], 0.32, 0.45)
	corsi(o, r, posto(Vector3(2.55, 1.9, -0.35), PI / 2), -0.34, 0.34, 2.6, 0.62, k(PIETRA, 0.9), [], 0.3, 0.36)
	F.concio(o, posto(Vector3(2.55, 4.5, -0.35), 0.15), Vector3(0.8, 0.14, 0.86), k(PIETRA, 0.8), 0.1)
	# il telaio delle pelli: quella tesa ha due braccia e due gambe
	o.parte("telaio")
	for z: float in [-0.35, 1.75]:
		o.tubo([Vector3(-3.4, 0, z), Vector3(-3.4 + sp(r, 0.06), 1.1, z), Vector3(-3.4, 2.15, z)], [0.08, 0.065, 0.06], 6, LEGNO_S, 0.1)
	for y: float in [0.25, 2.0]:
		o.tubo([Vector3(-3.4, y, -0.5), Vector3(-3.4, y + sp(r, 0.05), 1.9)], [0.05, 0.05], 6, LEGNO_S, 0.1)
	var sago := [Vector2(-0.1, 0.5), Vector2(-0.16, 0.66), Vector2(0.0, 0.8), Vector2(0.15, 0.67), Vector2(0.1, 0.5), Vector2(0.52, 0.66), Vector2(0.82, 0.74), Vector2(0.6, 0.42), Vector2(0.3, 0.2), Vector2(0.27, -0.15), Vector2(0.42, -0.5), Vector2(0.5, -0.78), Vector2(0.24, -0.66), Vector2(0.02, -0.3), Vector2(-0.2, -0.64), Vector2(-0.5, -0.8), Vector2(-0.4, -0.45), Vector2(-0.28, -0.1), Vector2(-0.3, 0.22), Vector2(-0.6, 0.4), Vector2(-0.84, 0.68), Vector2(-0.5, 0.68)]
	o.mat = W3DBuilder.M_PLAIN
	o.parte("pelle")
	o.lastra(Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-3.4, 1.12, 0.7)), sago, 0.03, Color(0.37, 0.25, 0.17))
	o.mat = W3DBuilder.M_NONE
	for q: Array in [[0.74, 1.8, 1.75, 2.0], [-0.74, 1.8, -0.35, 2.0], [0.45, 0.36, 1.75, 0.25], [-0.45, 0.36, -0.35, 0.25], [0.0, 1.9, 0.7, 2.0]]:
		o.tubo([Vector3(-3.4, q[1], 0.7 + float(q[0])), Vector3(-3.4, q[3], q[2])], [0.012, 0.012], 3, F.CORDA, 0.0, false)
	o.parte("ceppo")
	F.tronco(o, Vector3(2.0, 0, 2.5), Vector3(2.02, 0.42, 2.5), 0.3, 0.28, LEGNO, 9, 0.0, 1)
	accetta(o, Vector3(2.05, 0.46, 2.5))
	for q in 5:
		F.tronco(o, Vector3(3.15 + 0.28 * (q % 3) + (0.14 if q > 2 else 0.0), 0.15 + 0.25 * (q / 3), -1.6), Vector3(3.15 + 0.28 * (q % 3) + (0.14 if q > 2 else 0.0), 0.15 + 0.25 * (q / 3), -0.9), 0.14, 0.135, k(LEGNO, r.randf_range(0.8, 1.2)), 6, 0.0)
	F.amuleto(o, r, Vector3(-1.5, 2.5, 1.95), 0.3, 0.45)
	F.amuleto(o, r, Vector3(-0.95, 2.48, 1.95), 0.5, 0.36)
	lanterna(o, Vector3(0.8, 2.0, 1.95), 0.3)
	lamps.append(Vector4(0, 1.2, 2.2, 1.4))
	cols.append(["b", Vector2.ZERO, Vector2(2.6, 1.9), 0.0])


static func _torre_di_vedetta(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	var gamba := {}
	o.parte("gambe")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := [Vector3(sx * 1.35, -0.05, sz * 1.35), Vector3(sx * 1.2 + sp(r, 0.12), 1.9, sz * 1.2 + sp(r, 0.12)), Vector3(sx * 1.0 + sp(r, 0.1), 3.7, sz * 1.0 + sp(r, 0.1)), Vector3(sx * 0.9, 5.25, sz * 0.9)]
			gamba[Vector2(sx, sz)] = p
			o.tubo(p, [0.19, 0.16, 0.14, 0.13], 7, LEGNO, 0.1)
	var lati := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	o.parte("croci")
	for i in 4:
		var a: Array = gamba[lati[i]]
		var b: Array = gamba[lati[(i + 1) % 4]]
		for j in 3:
			F.asse(o, a[j].lerp(a[j + 1], 0.15), b[j].lerp(b[j + 1], 0.9), 0.09, 0.12, k(LEGNO_S, r.randf_range(0.9, 1.3)), Vector3.UP, 1, 0.1)
			if r.randf() < 0.8:
				F.asse(o, b[j].lerp(b[j + 1], 0.15), a[j].lerp(a[j + 1], 0.9), 0.09, 0.12, k(LEGNO_S, r.randf_range(0.9, 1.3)), Vector3.UP, 1, 0.1)
			var c: Vector3 = a[j + 1]
			o.tubo([c - Vector3(0, 0.09, 0), c, c + Vector3(0, 0.09, 0)], [0.16, 0.19, 0.16], 7, F.CORDA, 0.04, false)
	o.parte("piattaforma")
	for i in 9:
		F.asse(o, Vector3(-1.28 + 0.32 * i, 5.3, -1.4 + sp(r, 0.08)), Vector3(-1.28 + 0.32 * i, 5.3, 1.4 + sp(r, 0.08)), 0.3, 0.08, k(LEGNO_C, r.randf_range(0.75, 1.1)), Vector3.UP, 1, 0.05)
	o.parte("parapetto")
	for i in 4:
		var b := Basis(Vector3.UP, i * PI / 2)
		for j in 7:
			if i == 0 and (j == 5 or j == 4):
				continue      # dove arriva la scala
			var x := -1.15 + j * 0.383
			F.asse(o, b * Vector3(x, 5.3, 1.25), b * Vector3(x + sp(r, 0.05), 6.15 + sp(r, 0.13), 1.27), 0.33, 0.06, k(LEGNO, r.randf_range(0.75, 1.2)), b * Vector3.BACK, 1, 0.06)
		F.asse(o, b * Vector3(-1.3, 5.75, 1.32), b * Vector3(0.45 if i == 0 else 1.3, 5.75, 1.32), 0.06, 0.12, LEGNO_S, Vector3.UP, 1, 0.08)
	o.parte("montanti")
	for q: Vector2 in lati:
		o.tubo([Vector3(q.x * 1.1, 5.3, q.y * 1.1), Vector3(q.x * 1.08, 7.35, q.y * 1.08)], [0.08, 0.07], 6, LEGNO_S, 0.08)
	cono(o, r, Vector3(0, 7.2, 0), 1.95, 1.7, Vector3(-0.45, -0.1, 0.2), Color(0.22, 0.15, 0.1), 5, 17)
	o.parte("scala")
	for e: float in [-1.0, 1.0]:
		o.tubo([Vector3(0.68 + e * 0.26, 0, 2.05), Vector3(0.66 + e * 0.25, 2.7, 1.72), Vector3(0.64 + e * 0.23, 5.75, 1.36)], [0.055, 0.05, 0.045], 5, LEGNO, 0.08)
	for i in 14:
		if i == 6:
			continue      # un piolo manca
		var u := (i + 0.6) / 14.5
		var c := Vector3(0.68, 0, 2.05).lerp(Vector3(0.64, 5.75, 1.36), u)
		o.tubo([c + Vector3(-0.3, sp(r, 0.03), 0), c + Vector3(0.3, sp(r, 0.03), 0)], [0.028, 0.028], 5, LEGNO_C, 0.08)
	# una gabbia appesa sotto la piattaforma, abitata
	o.parte("gabbia")
	F.asse(o, Vector3(-1.0, 5.12, 0.4), Vector3(-2.35, 5.18, 0.4), 0.13, 0.14, LEGNO_S, Vector3.UP, 1)
	var g := Vector3(-2.15, 3.3, 0.4)
	F.catena(o, Vector3(-2.15, 5.1, 0.4), g + Vector3(0, 1.0, 0), 0.09, FERRO)
	o.parte("gabbia")
	for i in 8:
		var a := TAU * i / 8.0
		o.tubo([g + giro(a, 0.32, -0.45), g + giro(a, 0.36, 0.1), g + giro(a, 0.28, 0.65), g + Vector3(0, 1.0, 0)], [0.018, 0.018, 0.018, 0.018], 4, FERRO, 0.0, false)
	for y: float in [-0.45, 0.1, 0.62]:
		o.tubo([g + Vector3(0, y - 0.025, 0), g + Vector3(0, y + 0.025, 0)], [0.37 if y == 0.1 else 0.32, 0.37 if y == 0.1 else 0.32], 12, FERRO, 0.0, y < 0.0, 0.0)
	o.parte("ossa")
	o.palla(g + Vector3(0.06, 0.28, 0.12), Vector3(0.12, 0.14, 0.14), OSSO, 8, 5, 0.03)
	for e: float in [-1.0, 1.0]:
		o.palla(g + Vector3(0.06 + e * 0.05, 0.3, 0.245), Vector3(0.035, 0.04, 0.03), NERO, 5, 3, 0.0)
		o.tubo([g + Vector3(e * 0.14, -0.1, 0.0), g + Vector3(e * 0.2, 0.02, 0.24), g + Vector3(e * 0.12, -0.42, 0.14)], [0.03, 0.03, 0.02], 5, OSSO, 0.05)
	o.tubo([g + Vector3(0, -0.42, -0.05), g + Vector3(0, -0.1, -0.1), g + Vector3(0.03, 0.16, 0.02)], [0.12, 0.13, 0.06], 7, Color(0.2, 0.16, 0.12), 0.1)
	o.tubo([g + Vector3(0.1, -0.35, 0.3), g + Vector3(0.12, -0.65, 0.36), g + Vector3(0.12, -0.95, 0.34)], [0.035, 0.03, 0.02], 5, OSSO, 0.05)      # una gamba pende fuori
	lanterna(o, Vector3(0, 6.2, 0), 0.85)
	lamps.append(Vector4(0, 6.0, 0, 2.0))
	cols.append(["c", Vector2.ZERO, 1.6])


static func _palafitta(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	F._pozza(o, r, Vector2(3.2, 2.95), Color(0.045, 0.08, 0.065), Color(0.12, 0.115, 0.08), 22)
	o.parte("zampe")      # i pali: piegati come zampe, con le dita nel fango
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var g := Vector3(sx * (1.85 + sp(r, 0.15)), 0.75, sz * (1.4 + sp(r, 0.12)))
			var pie := Vector3(sx * (1.45 + sp(r, 0.15)), 0.0, sz * (1.5 + sp(r, 0.15)))
			o.tubo([Vector3(sx * 1.2, 1.6, sz * 0.9), g, pie.lerp(g, 0.25), pie], [0.17, 0.15, 0.1, 0.09], 7, LEGNO_S, 0.1)
			for i in 3:
				var a := atan2(sz, sx) + (i - 1) * 0.6
				o.tubo([pie + Vector3(0, 0.1, 0), pie + giro(a, 0.28, 0.1), pie + giro(a, 0.5, -0.03)], [0.07, 0.05, 0.0], 5, LEGNO_S, 0.08)
	for sz: float in [-1.0, 1.0]:
		o.tubo([Vector3(0, 0, sz), Vector3(0.08, 0.8, sz * 1.05), Vector3(0, 1.55, sz)], [0.13, 0.11, 0.12], 6, LEGNO_S, 0.1)
	o.parte("piattaforma")
	for i in 11:
		F.asse(o, Vector3(-1.75 + 0.35 * i, 1.58, -1.45 + sp(r, 0.1)), Vector3(-1.75 + 0.35 * i, 1.56, 1.5 + sp(r, 0.15)), 0.32, 0.08, k(LEGNO_C, r.randf_range(0.6, 1.0)), Vector3.UP, 1, 0.06)
	var t := Transform3D(Basis(Vector3.BACK, 0.06) * Basis(Vector3.RIGHT, 0.03), Vector3(0, 1.6, -0.1))      # la casa pende
	o.parte("buio")
	o.box(t * posto(Vector3(0, 0.8, 0)), Vector3(2.55, 1.6, 1.75), NERO, 0.0, 8)
	o.parte("pareti")
	for i in 5:
		for e: float in [-1.0, 1.0]:
			var y := 0.16 + i * 0.33
			var c := k(LEGNO, r.randf_range(0.7, 1.15))
			if e > 0:
				if y < 1.35:
					F.asse(o, t * Vector3(-1.42, y, 1.0), t * Vector3(-0.4, y, 1.0), 0.06, 0.32, c, Vector3.UP, 1, 0.05)
					if y < 0.7 or y > 1.3:
						F.asse(o, t * Vector3(0.4, y, 1.0), t * Vector3(1.42, y, 1.0), 0.06, 0.32, c, Vector3.UP, 1, 0.05)
					else:
						F.asse(o, t * Vector3(0.4, y, 1.0), t * Vector3(0.7, y, 1.0), 0.06, 0.32, c, Vector3.UP, 1, 0.05)
						F.asse(o, t * Vector3(1.24, y, 1.0), t * Vector3(1.42, y, 1.0), 0.06, 0.32, c, Vector3.UP, 1, 0.05)
				else:
					F.asse(o, t * Vector3(-1.42, y, 1.0), t * Vector3(1.42, y, 1.0), 0.06, 0.32, c, Vector3.UP, 1, 0.05)
			else:
				F.asse(o, t * Vector3(-1.42, y, -1.0), t * Vector3(1.42, y, -1.0), 0.06, 0.32, c, Vector3.UP, 2, 0.05)
			F.asse(o, t * Vector3(e * 1.4, y, -1.0), t * Vector3(e * 1.4, y, 1.0), 0.06, 0.32, k(LEGNO, r.randf_range(0.7, 1.1)), Vector3.UP, 1, 0.05)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			o.tubo([t * Vector3(sx * 1.4, 0, sz), t * Vector3(sx * 1.42, 1.75, sz)], [0.09, 0.08], 6, LEGNO_S, 0.1)
	o.parte("porta")
	anta(o, r, t * Vector3(-0.38, 0.03, 1.05), 0.76, 1.28, -0.55, k(LEGNO, 0.8))
	finestra(o, r, t * posto(Vector3(0.97, 0.98, 1.02)), 0.45, 0.45, Color(0.7, 1.0, 0.6, 0.18), LEGNO_S)
	o.mat = W3DBuilder.M_THATCH
	cono(o, r, Vector3(-0.1, 3.1, -0.1), 2.55, 1.9, Vector3(-0.85, -0.2, 0.3), Color(0.24, 0.25, 0.12), 6, 24, 0.09, 0.0, 0.22)
	o.mat = W3DBuilder.M_NONE
	o.parte("scaletta")
	for e: float in [-1.0, 1.0]:
		o.tubo([Vector3(e * 0.32, 0.0, 2.75), Vector3(e * 0.3, 1.62, 1.52)], [0.05, 0.045], 5, LEGNO, 0.1)
	for i in 5:
		var c := Vector3(0, 0.0, 2.75).lerp(Vector3(0, 1.62, 1.52), (i + 0.7) / 5.4)
		F.asse(o, c + Vector3(-0.4, sp(r, 0.05), 0), c + Vector3(0.4, sp(r, 0.05), 0), 0.17, 0.045, k(LEGNO_C, 0.85), Vector3.UP, 1, 0.08)
	o.parte("braccio")
	o.tubo([Vector3(1.6, 1.55, 1.3), Vector3(1.65, 2.6, 1.32), Vector3(2.05, 2.75, 1.4)], [0.06, 0.05, 0.035], 5, LEGNO_S, 0.1)
	lanterna(o, Vector3(1.98, 1.75, 1.38), 0.75, Color(0.6, 1.0, 0.55, 0.15))
	for i in 7:      # cose appese alla gronda: ossa, pesci, bamboline
		var a := PI / 2 + (i - 3) * 0.42
		var p := Vector3(-0.1, 3.05, -0.1) + giro(a, 2.25)
		if i % 2 == 0:
			F.amuleto(o, r, p, r.randf_range(0.2, 0.5), 0.36)
		else:
			o.parte("ossa")
			var q := p - Vector3(0, r.randf_range(0.3, 0.6), 0)
			o.tubo([p, q], [0.01, 0.01], 3, F.CORDA, 0.0, false)
			o.tubo([q, q - Vector3(0, 0.03, 0), q - Vector3(0, 0.27, 0), q - Vector3(0, 0.3, 0)], [0.04, 0.022, 0.02, 0.04], 5, OSSO, 0.08)
	o.parte("canne")
	for q in 5:
		var a := 0.5 + TAU * q / 5.0 + sp(r, 0.2)
		F._lame(o, r, giro(a, r.randf_range(2.6, 3.1)), 7, 1.7, Color(0.25, 0.3, 0.12))
	lamps.append(Vector4(1.9, 1.6, 1.3, 1.5))
	cols.append(["b", Vector2.ZERO, Vector2(1.9, 1.5), 0.0])


static func _rifugio_di_ghiaccio(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	var gh := Color(0.6, 0.72, 0.82)
	var neve := Color(0.8, 0.86, 0.92)
	o.parte("buio")
	o.palla(Vector3.ZERO, Vector3(2.0, 1.58, 2.0), Color(0.09, 0.13, 0.19), 12, 7, 0.0)
	o.parte("blocchi")
	for j in 7:      # cupola di blocchi di neve tagliati
		var f0 := (PI / 2) * j / 7.0
		var f1 := (PI / 2) * (j + 1) / 7.0
		var rr := 2.45 * cos((f0 + f1) * 0.5)
		var n := maxi(4, roundi(TAU * rr / 0.95))
		for i in n:
			var a0 := TAU * (i + 0.02 + 0.5 * (j % 2)) / n
			var a1 := TAU * (i + 0.98 + 0.5 * (j % 2)) / n
			var am := (a0 + a1) * 0.5
			if j < 3 and absf(angle_difference(am, PI / 2)) < 0.3:
				continue
			var p := func(a: float, f: float, s: float) -> Vector3: return Vector3(cos(a) * cos(f) * 2.45, sin(f) * 1.98, sin(a) * cos(f) * 2.45) * s
			var s := r.randf_range(1.0, 1.05)
			var c := o.shade(gh.lerp(neve, r.randf()) * r.randf_range(0.86, 1.0), 0.0)
			var fg := f0 + 0.012
			var fh := f1 - 0.012
			o._prim(gh, Vector3.ZERO, true)
			o.quad(p.call(a0, fg, s), p.call(a1, fg, s), p.call(a1, fh, s), p.call(a0, fh, s), c)
			o.quad(p.call(a0, fh, s), p.call(a1, fh, s), p.call(a1, fh, 0.86), p.call(a0, fh, 0.86), k(c, 0.95))
			o.quad(p.call(a1, fg, s), p.call(a1, fg, 0.86), p.call(a1, fh, 0.86), p.call(a1, fh, s), k(c, 0.85))
			o.quad(p.call(a0, fg, 0.86), p.call(a0, fg, s), p.call(a0, fh, s), p.call(a0, fh, 0.86), k(c, 0.85))
			o._end()
	o.parte("cunicolo")
	for j in 3:
		arco(o, posto(Vector3(0, 0, 2.35 + j * 0.42), sp(r, 0.03)), 1.05, 0.45, 0.62, 0.3, 0.4, gh.lerp(neve, 0.6), 7)
		for e: float in [-1.0, 1.0]:
			F.concio(o, posto(Vector3(e * 0.68, 0, 2.35 + j * 0.42)), Vector3(0.32, 0.46, 0.4), gh.lerp(neve, 0.4), 0.1)
	o.box(posto(Vector3(0, 0.5, 2.5)), Vector3(1.0, 1.1, 0.05), Color(0.03, 0.045, 0.07), 0.0, 8)
	o.parte("finestra")
	o.box(posto(Vector3(0.95, 1.12, 2.02), 0.42), Vector3(0.42, 0.4, 0.1), Color(1.0, 0.85, 0.5, 0.2), 0.0, 8)
	# il blocco di fianco: dentro c'e' qualcuno, con le mani sul ghiaccio
	o.parte("blocco")
	var b := Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.BACK, 0.05), Vector3(-1.85, 0, 2.05))
	F.strati(o, b, [[0.0, F.rett(o, 1.25, 0.7, 0.14, 0.03)], [1.7, F.rett(o, 1.16, 0.62, 0.14, 0.03)], [2.05, F.rett(o, 0.86, 0.4, 0.14, 0.04)]], Color(0.46, 0.62, 0.74), neve)
	o.parte("sagoma")
	var buio := Color(0.2, 0.29, 0.37)
	var dav := b * posto(Vector3(0, 0, 0.352))
	o.lastra(dav, [Vector2(-0.12, 1.36), Vector2(-0.14, 1.52), Vector2(0, 1.66), Vector2(0.13, 1.53), Vector2(0.1, 1.36)], 0.012, k(buio, 0.85))
	o.lastra(dav, [Vector2(-0.09, 1.38), Vector2(0.08, 1.38), Vector2(0.27, 1.26), Vector2(0.21, 0.8), Vector2(0.24, 0.08), Vector2(0.03, 0.08), Vector2(-0.2, 0.08), Vector2(-0.2, 0.8), Vector2(-0.27, 1.24)], 0.01, buio)
	for e: float in [-1.0, 1.0]:
		o.lastra(dav, [Vector2(e * 0.24, 1.25), Vector2(e * 0.36, 1.02), Vector2(e * 0.44, 1.2 + 0.08 * e), Vector2(e * 0.36, 1.24 + 0.08 * e), Vector2(e * 0.33, 1.14)], 0.014, buio)
		o.lastra(dav, [Vector2(e * 0.44, 1.18 + 0.08 * e), Vector2(e * 0.5, 1.28 + 0.08 * e), Vector2(e * 0.46, 1.4 + 0.08 * e), Vector2(e * 0.38, 1.4 + 0.08 * e), Vector2(e * 0.35, 1.26 + 0.08 * e)], 0.018, k(buio, 0.7))
		o.lastra(dav, [Vector2(e * 0.05 - 0.025, 1.5), Vector2(e * 0.05, 1.525), Vector2(e * 0.05 + 0.025, 1.5), Vector2(e * 0.05, 1.475)], 0.02, Color(0.7, 0.8, 0.86))
	o.parte("neve")
	for q in 9:
		var a := r.randf_range(2.2, TAU + 0.9)
		o.palla(giro(a, r.randf_range(2.45, 3.1)), Vector3(r.randf_range(0.6, 1.1), r.randf_range(0.22, 0.42), r.randf_range(0.5, 0.9)), neve, 9, 4, 0.05)
	o.parte("attrezzi")      # sci infilati nella neve, e un paio di ciaspole piccole
	for e: float in [0.0, 0.22]:
		o.tubo([Vector3(1.55 + e, 0, 2.75), Vector3(1.6 + e, 1.5, 2.66), Vector3(1.62 + e, 1.75, 2.75)], [0.05, 0.045, 0.02], 4, LEGNO, 0.05)
	lamps.append(Vector4(0.9, 1.1, 2.1, 1.3))
	cols.append(["c", Vector2.ZERO, 2.4])


static func _fornace(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	var cotto := Color(0.28, 0.135, 0.1)
	o.parte("buio")
	o.box(posto(Vector3(0, 0.8, 0)), Vector3(3.3, 1.55, 2.7), NERO, 0.0, 8)
	o.parte("base")
	corsi(o, r, posto(Vector3(0, 0, 1.4)), -1.8, 1.8, 1.68, 0.3, cotto, [[-0.8, 0.8, 0.0, 1.35]], 0.21, 0.44)
	corsi(o, r, posto(Vector3(0, 0, -1.4)), -1.8, 1.8, 1.68, 0.3, cotto, [], 0.28, 0.6)
	for e: float in [-1.0, 1.0]:
		corsi(o, r, posto(Vector3(e * 1.68, 0, 0), PI / 2), -1.4, 1.4, 1.68, 0.3, cotto, [], 0.28, 0.6)
	F.concio(o, posto(Vector3(0, 1.66, 0)), Vector3(3.9, 0.16, 3.3), k(PIETRA, 0.7), 0.04)
	arco(o, posto(Vector3(0, 0, 1.55)), 1.5, 0.85, 0.62, 0.26, 0.3, k(cotto, 1.25), 11)
	o.parte("bocca")      # il fuoco dietro i denti di ferro
	o.box(posto(Vector3(0, 0.7, 1.4)), Vector3(1.6, 1.36, 0.06), Color(1.0, 0.45, 0.12, 0.12), 0.0, 8)
	for i in 7:
		var x := -0.6 + i * 0.2
		o.tubo([Vector3(x, 1.5, 1.5), Vector3(x, 1.0 + 0.06 * (i % 2), 1.52), Vector3(x + sp(r, 0.03), 0.72 + sp(r, 0.08), 1.5)], [0.045, 0.045, 0.0], 5, FERRO, 0.04)
		if i % 2 == 0:
			o.tubo([Vector3(x + 0.1, 0.0, 1.52), Vector3(x + 0.1, 0.32, 1.54), Vector3(x + 0.1, 0.52 + sp(r, 0.06), 1.52)], [0.045, 0.045, 0.0], 5, FERRO, 0.04)
	o.parte("camino")
	var asse_ := func(y: float) -> Vector3:
		var u := (y - 1.7) / 7.6
		return Vector3(0.45 * sin(u * 3.4) * u, y, -0.12 * u)
	var rag := func(y: float) -> float: return lerpf(1.32, 0.62, clampf((y - 1.7) / 3.4, 0.0, 1.0)) - 0.13 * clampf((y - 5.1) / 4.2, 0.0, 1.0)
	var pp: Array = []
	var ra: Array = []
	for i in 9:
		pp.append(asse_.call(1.7 + i * 0.95))
		ra.append(float(rag.call(1.7 + i * 0.95)) - 0.14)
	o.tubo(pp, ra, 10, k(cotto, 0.35), 0.0, true, 0.0)
	var y := 1.75
	var j := 0
	while y < 9.2:
		var rr: float = rag.call(y)
		var n := maxi(7, roundi(TAU * rr / 0.52))
		for i in n:
			var a := TAU * (i + 0.5 * (j % 2)) / n
			var occhio := (y > 2.55 and y < 3.15 and absf(angle_difference(a, PI / 2 - 0.42)) < 0.24) or (y > 2.75 and y < 3.15 and absf(angle_difference(a, PI / 2 + 0.44)) < 0.17)
			if not occhio:
				F.mattone(o, posto((asse_.call(y) as Vector3) + giro(a, rr - 0.12), -a + PI / 2), Vector3(TAU * rr / n * 0.985, 0.295, 0.26 + sp(r, 0.03)), k(cotto, r.randf_range(0.62, 1.1) * lerpf(1.0, 0.62, (y - 1.7) / 7.5)))
		y += 0.3
		j += 1
	o.parte("sfiati")      # due sfiati accesi, uno piu' grande
	for q: Array in [[PI / 2 - 0.42, 2.98, 0.5, 0.46], [PI / 2 + 0.44, 3.05, 0.34, 0.34]]:
		var d := giro(q[0], 1.0)
		o.box(posto((asse_.call(q[1]) as Vector3) + d * (float(rag.call(q[1])) - 0.1), -float(q[0]) + PI / 2), Vector3(q[2], q[3], 0.04), Color(1.0, 0.5, 0.15, 0.12), 0.0, 8)
	o.parte("cerchi")
	for yy: float in [4.4, 6.0, 7.6]:
		var c: Vector3 = asse_.call(yy)
		o.tubo([c, c + Vector3(0, 0.12, 0)], [float(rag.call(yy)) + 0.05, float(rag.call(yy)) + 0.05], 14, FERRO, 0.0, false, 0.0)
	var cim: Vector3 = asse_.call(9.2)
	o.tubo([cim, cim + Vector3(0, 0.18, 0), cim + Vector3(0, 0.34, 0)], [0.55, 0.68, 0.64], 12, Color(0.12, 0.08, 0.07), 0.03)
	o.tubo([cim + Vector3(0, 0.34, 0), cim + Vector3(0, 0.36, 0)], [0.46, 0.44], 10, Color(1.0, 0.45, 0.12, 0.1), 0.0)
	o.parte("lingotti")
	for q in 6:
		F.concio(o, posto(Vector3(-2.45 + 0.34 * (q % 3) + (0.16 if q > 2 else 0.0), 0.16 * (q / 3), 2.2), sp(r, 0.08)), Vector3(0.28, 0.15, 0.62), Color(0.34, 0.33, 0.36), 0.16)
	o.parte("carrello")
	var cc := Vector3(2.55, 0, 2.15)
	F.strati(o, posto(cc + Vector3(0, 0.3, 0), 0.25), [[0.0, F.rett(o, 0.75, 0.5, 0.1)], [0.5, F.rett(o, 1.05, 0.75, 0.1)]], Color(0.17, 0.15, 0.15), Color(0.05, 0.045, 0.05), true)
	for e: float in [-1.0, 1.0]:
		F.ruota(o, cc + Vector3(0.02, 0.25, e * 0.42), 0.25, 0.06, LEGNO_S)
	for i in 6:
		var s := r.randf_range(0.12, 0.2)
		F.roccia(o, cc + Vector3(sp(r, 0.3), 0.84, sp(r, 0.2)), Vector3(s, s * 0.8, s), Color(0.07, 0.065, 0.075), 5, 3, 6)
	o.parte("scorie")
	for q in 9:
		var a := r.randf_range(-0.6, PI + 0.6)
		var c := giro(a, r.randf_range(2.35, 3.2), 0.03)
		var s := r.randf_range(0.12, 0.26)
		F.roccia(o, c, Vector3(s, s * 0.55, s), Color(0.09, 0.07, 0.07) if q % 3 != 0 else Color(1.0, 0.4, 0.1, 0.1), 5, 3, 6)
	o.parte("mantice")
	o.tubo([Vector3(-1.95, 0.5, 0.4), Vector3(-2.3, 0.55, 0.4), Vector3(-2.9, 0.6, 0.4), Vector3(-3.1, 0.6, 0.4)], [0.07, 0.24, 0.32, 0.1], 8, Color(0.2, 0.12, 0.08), 0.06)
	o.smokes.append(Vector3(cim.x, 9.6, cim.z))
	lamps.append(Vector4(0, 1.0, 2.0, 2.4))
	cols.append(["b", Vector2.ZERO, Vector2(1.9, 1.6), 0.0])
	cols.append(["b", Vector2.ZERO, Vector2(1.5, 1.5), 0.0])


## lancetta gotica: vetro, conci attorno e un tirante
static func lancetta(o: W3DBuilder, t: Transform3D, w: float, h: float, vetro: Color, col: Color) -> void:
	o.lastra(t, [Vector2(-w / 2, 0), Vector2(w / 2, 0), Vector2(w / 2, h * 0.68), Vector2(w * 0.3, h * 0.88), Vector2(0, h), Vector2(-w * 0.3, h * 0.88), Vector2(-w / 2, h * 0.68)], 0.05, vetro)
	arco(o, t, w, h * 0.66, h * 0.36, 0.13, 0.2, k(col, 1.15), 7)
	for e: float in [-1.0, 1.0]:
		for i in 3:
			F.mattone(o, t * posto(Vector3(e * (w * 0.5 + 0.07), h * 0.22 * i, 0)), Vector3(0.14 + 0.05 * (i % 2), h * 0.215, 0.2), k(col, o.rn.randf_range(0.95, 1.2)))
	F.mattone(o, t * posto(Vector3(0, -0.12, 0.03)), Vector3(w + 0.4, 0.12, 0.28), k(col, 1.1))
	o.tubo([t * Vector3(0, 0, 0.03), t * Vector3(0, h * 0.97, 0.03)], [0.018, 0.018], 4, FERRO, 0.0, false)
	for y: float in [0.3, 0.6]:
		o.tubo([t * Vector3(-w / 2, h * y, 0.03), t * Vector3(w / 2, h * y, 0.03)], [0.015, 0.015], 4, FERRO, 0.0, false)


static func croce(o: W3DBuilder, c: Vector3, s: float, pende: float, col: Color) -> void:
	var b := Basis(Vector3.BACK, pende)
	F.asse(o, c, c + b * Vector3(0, s, 0), s * 0.13, s * 0.11, col, Vector3.BACK, 1, 0.08)
	F.asse(o, c + b * Vector3(-s * 0.3, s * 0.68, 0), c + b * Vector3(s * 0.3, s * 0.68, 0), s * 0.11, s * 0.13, col, Vector3.UP, 1, 0.08)


static func _cappella(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	var st := Color(0.27, 0.26, 0.28)
	var ard := Color(0.14, 0.15, 0.19)
	var w := 4.4
	var d := 6.6
	var h := 3.0
	o.parte("buio")
	o.box(posto(Vector3(0, h * 0.5, 0)), Vector3(w - 0.3, h, d - 0.3), NERO, 0.0, 8)
	o.parte("basamento")
	for e: float in [-1.0, 1.0]:
		corsi(o, r, posto(Vector3(e * (w * 0.5 + 0.04), 0, 0), PI / 2), -d * 0.5 - 0.1, d * 0.5 + 0.1, 0.4, 0.5, k(st, 0.72), [], 0.4, 0.8)
		corsi(o, r, posto(Vector3(0, 0, e * (d * 0.5 + 0.04))), -w * 0.5, w * 0.5, 0.4, 0.5, k(st, 0.72), [[-0.7, 0.7, -1, 9]] if e > 0 else [], 0.4, 0.8)
	o.parte("muri")
	for e: float in [-1.0, 1.0]:
		var vv: Array = []
		for z: float in [-1.7, 0.2, 2.0]:
			vv.append([-z * 1.0 - 0.36, -z * 1.0 + 0.36, 1.05, 2.45])
		corsi(o, r, posto(Vector3(e * (w * 0.5 - 0.12), 0, 0), PI / 2), -d * 0.5, d * 0.5, h, 0.3, st, vv, 0.4, 0.66)
	corsi(o, r, posto(Vector3(0, 0, -d * 0.5 + 0.12)), -w * 0.5, w * 0.5, h, 0.3, st, [], 0.4, 0.7)
	var tim := func(x: float) -> float: return h + 2.05 * (1.0 - absf(x) / (w * 0.5)) - 0.22
	corsi(o, r, posto(Vector3(0, 0, d * 0.5 - 0.12)), -w * 0.5, w * 0.5, h + 2.0, 0.3, k(st, 1.05), [[-0.75, 0.75, 0.0, 2.4], [-0.42, 0.42, 3.05, 3.85]], 0.36, 0.6, tim)
	o.parte("contrafforti")
	for z: float in [-2.65, -0.75, 1.1, 2.95]:
		for e: float in [-1.0, 1.0]:
			F.concio(o, posto(Vector3(e * (w * 0.5 + 0.3), 0, z)), Vector3(0.62, 1.4, 0.4), k(st, r.randf_range(0.85, 1.05)), 0.08)
			F.strati(o, posto(Vector3(e * (w * 0.5 + 0.18), 1.36, z)), [[0.0, F.rett(o, 0.44, 0.36, 0.08)], [0.9, F.rett(o, 0.4, 0.34, 0.08)], [1.2, F.rett(o, 0.12, 0.3, 0.08)]], k(st, r.randf_range(0.9, 1.1)))
	tetto(o, r, posto(Vector3(0, h - 0.12, 0), PI / 2), d + 0.9, w + 1.0, 2.15, ard, 8, 0.42, 0.3, 0.05)
	o.parte("vetrate")
	for z: float in [-1.7, 0.2, 2.0]:
		for e: float in [-1.0, 1.0]:
			lancetta(o, posto(Vector3(e * (w * 0.5 + 0.02), 1.08, z), e * PI / 2), 0.58, 1.35, Color(0.95, 0.8, 0.5, 0.2), st)
			lamps.append(Vector4(e * (w * 0.5 + 0.75), 1.7, z, 0.5))
	o.parte("rosone")      # un occhio di vetro sopra la bocca della porta
	var ro := posto(Vector3(0, 3.45, d * 0.5 + 0.05))
	var giro_v: Array = []
	for i in 12:
		giro_v.append(Vector2.from_angle(TAU * i / 12.0) * 0.4)
	o.lastra(ro, giro_v, 0.05, Color(0.75, 0.3, 0.16, 0.25))
	for i in 12:
		var a := TAU * i / 12.0
		var b := TAU * (i + 0.96) / 12.0
		o.lastra(ro, [Vector2.from_angle(a) * 0.4, Vector2.from_angle(b) * 0.4, Vector2.from_angle(b) * 0.55, Vector2.from_angle(a) * 0.55], 0.2, k(st, r.randf_range(0.95, 1.25)))
	o.palla(ro * Vector3(0.03, -0.02, 0.05), Vector3(0.14, 0.17, 0.04), NERO, 8, 4, 0.03)
	for i in 6:
		var a := Vector2.from_angle(TAU * i / 6.0 + 0.2)
		o.tubo([ro * Vector3(a.x * 0.12, a.y * 0.12, 0.04), ro * Vector3(a.x * 0.42, a.y * 0.42, 0.04)], [0.02, 0.025], 4, FERRO, 0.0, false)
	o.parte("portale")
	o.box(posto(Vector3(0, 1.1, d * 0.5 - 0.2)), Vector3(1.5, 2.6, 0.05), NERO, 0.0, 8)
	for q in 2:
		arco(o, posto(Vector3(0, 0, d * 0.5 + 0.02 + q * 0.16)), 1.4 + q * 0.34, 1.5, 0.85 + q * 0.16, 0.2, 0.22, k(st, 1.15 - 0.12 * q), 11)
		for e: float in [-1.0, 1.0]:
			o.tubo([Vector3(e * (0.8 + q * 0.17), 0.1, d * 0.5 + 0.04 + q * 0.16), Vector3(e * (0.8 + q * 0.17), 1.52, d * 0.5 + 0.04 + q * 0.16)], [0.09, 0.085], 8, k(st, 1.1), 0.03, true, 0.0)
	anta(o, r, Vector3(-0.7, 0.12, d * 0.5 + 0.0), 0.69, 1.95, 0.0, LEGNO_S)
	anta(o, r, Vector3(0.7, 0.12, d * 0.5 + 0.0), -0.69, 1.95, -0.55, LEGNO_S)
	o.parte("scalini")
	F.concio(o, posto(Vector3(0, 0, d * 0.5 + 0.75)), Vector3(2.8, 0.13, 1.1), k(st, 0.75), 0.06)
	F.concio(o, posto(Vector3(0.03, 0.12, d * 0.5 + 0.5)), Vector3(2.3, 0.13, 0.7), k(st, 0.85), 0.06)
	# campanile, che pende di lato
	var tc := Transform3D(Basis(Vector3.BACK, -0.035) * Basis(Vector3.RIGHT, -0.02), Vector3(0, 0, -d * 0.5 - 0.6))
	o.parte("campanile")
	o.box(tc * posto(Vector3(0, 2.4, 0)), Vector3(1.7, 4.8, 1.7), NERO, 0.0, 8)
	for i in 4:
		var b := tc * posto(Vector3.ZERO, i * PI / 2)
		corsi(o, r, b * posto(Vector3(0, 0, 0.88)), -1.0, 1.0, 6.0, 0.26, k(st, 1.05), [[-0.36, 0.36, 4.55, 5.65]], 0.4, 0.62)
		arco(o, b * posto(Vector3(0, 0, 0.96)), 0.74, 5.2, 0.42, 0.16, 0.24, k(st, 1.2), 7)
		F.mattone(o, b * posto(Vector3(0, 4.42, 0.98)), Vector3(1.0, 0.13, 0.36), k(st, 1.15))
	F.concio(o, tc * posto(Vector3(0, 5.98, 0)), Vector3(2.4, 0.28, 2.4), k(st, 0.72), 0.05)
	o.parte("campana")
	var ca := tc * Vector3(0, 5.35, 0)
	o.tubo([ca + Vector3(0, 0.3, 0), ca + Vector3(0, 0.24, 0), ca + Vector3(0, -0.1, 0), ca + Vector3(0, -0.34, 0)], [0.06, 0.2, 0.27, 0.42], 12, Color(0.33, 0.25, 0.12), 0.02, false, 0.0)
	cono(o, r, tc * Vector3(0, 6.2, 0), 1.5, 3.1, Vector3(0.5, -0.1, 0.12), k(ard, 1.15), 8, 14)
	o.parte("croce")
	croce(o, tc * Vector3(0.55, 9.1, 0.12), 0.85, -0.3, k(st, 1.2))
	o.palla(Vector3(-w * 0.5 - 0.2, 0.3, 2.0), Vector3(0.25, 0.3, 0.5), MUSCHIO, 7, 3, 0.1)
	cols.append(["b", Vector2.ZERO, Vector2(w * 0.5 + 0.3, d * 0.5 + 0.3), 0.0])
	cols.append(["b", Vector2(0, -d * 0.5 - 0.6), Vector2(1.2, 1.2), 0.0])


static func _mausoleo(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	var st := Color(0.3, 0.3, 0.33)
	var w := 4.6
	var d := 4.2
	var h := 3.4
	var zf := d * 0.5
	o.parte("buio")
	o.box(posto(Vector3(0, h * 0.5, 0)), Vector3(w - 0.4, h, d - 0.4), NERO, 0.0, 8)
	o.parte("scalini")
	for i in 3:
		var n := 4
		for q in n:
			F.concio(o, posto(Vector3((q - 1.5) * (w + 0.5) / n + sp(r, 0.02), i * 0.1, zf + 1.5 - i * 0.36), sp(r, 0.01)), Vector3((w + 0.5) / n * 0.985, 0.115, 0.7), k(st, r.randf_range(0.7, 0.92)), 0.06)
	o.parte("corpo")
	for e: float in [-1.0, 1.0]:
		corsi(o, r, posto(Vector3(e * (w * 0.5 - 0.14), 0, 0), PI / 2), -zf, zf, h, 0.36, st, [], 0.55, 1.0)
	corsi(o, r, posto(Vector3(0, 0, -zf + 0.14)), -w * 0.5, w * 0.5, h, 0.36, st, [], 0.55, 1.0)
	corsi(o, r, posto(Vector3(0, 0, zf - 0.14)), -w * 0.5, w * 0.5, h, 0.36, st, [[-0.75, 0.75, 0.0, 2.75]], 0.55, 0.8)
	o.parte("colonne")
	for x: float in [-1.75, -0.72, 0.72, 1.75]:
		colonna(o, Vector3(x, 0.3, zf + 0.62), h - 0.25, 0.23, k(st, 1.1), false)
	o.parte("trabeazione")
	F.concio(o, posto(Vector3(0, h, 0.4)), Vector3(w + 0.7, 0.32, d + 1.5), k(st, 0.85), 0.03)
	F.concio(o, posto(Vector3(0, h + 0.3, 0.4)), Vector3(w + 1.0, 0.16, d + 1.8), k(st, 1.05), 0.03)
	o.parte("frontone")
	var y0 := h + 0.46
	var zt := zf + 1.05
	o.lastra(posto(Vector3(0, y0, zt)), [Vector2(-w * 0.5 - 0.3, 0), Vector2(w * 0.5 + 0.3, 0), Vector2(0, 1.35)], 0.16, st)
	for e: float in [-1.0, 1.0]:
		F.asse(o, Vector3(e * (w * 0.5 + 0.55), y0 + 0.03, zt + 0.04), Vector3(-e * 0.05, y0 + 1.5, zt + 0.04), 0.4, 0.2, k(st, 1.12), Vector3(0, 1, 0), 1, 0.02)
	# nel frontone un viso senza occhi, con le mani ai lati
	o.parte("rilievo")
	o.palla(Vector3(0.0, y0 + 0.6, zt + 0.07), Vector3(0.3, 0.42, 0.16), k(st, 1.2), 11, 7, 0.02)
	o.tubo([Vector3(0, y0 + 0.75, zt + 0.2), Vector3(0.0, y0 + 0.58, zt + 0.27), Vector3(0, y0 + 0.5, zt + 0.21)], [0.03, 0.05, 0.04], 5, k(st, 1.25), 0.05)
	for e: float in [-1.0, 1.0]:
		o.palla(Vector3(e * 0.12, y0 + 0.7, zt + 0.18), Vector3(0.075, 0.05 if e > 0 else 0.065, 0.04), k(st, 0.3), 6, 4, 0.04)
		for i in 4:
			o.tubo([Vector3(e * 0.72, y0 + 0.16 + i * 0.05, zt + 0.1), Vector3(e * 0.48, y0 + 0.28 + i * 0.1, zt + 0.16), Vector3(e * 0.3, y0 + 0.34 + i * 0.12, zt + 0.16)], [0.05, 0.045, 0.02], 5, k(st, 1.15), 0.05)
	o.palla(Vector3(0.01, y0 + 0.36, zt + 0.17), Vector3(0.09, 0.05, 0.04), k(st, 0.25), 6, 4, 0.05)
	tetto(o, r, posto(Vector3(0, y0 - 0.02, 0.3), PI / 2), d + 1.6, w + 1.1, 1.5, k(st, 0.62), 6, 0.55, 0.05, 0.04, 0.07)
	o.parte("porta")      # di pietra, socchiusa: dal buio escono quattro dita
	for e: float in [-1.0, 1.0]:
		F.concio(o, posto(Vector3(e * 0.82, 0.3, zf + 0.06)), Vector3(0.24, 2.4, 0.3), k(st, 1.15), 0.06)
	F.concio(o, posto(Vector3(0, 2.68, zf + 0.08)), Vector3(2.0, 0.28, 0.36), k(st, 1.2), 0.05)
	F.concio(o, posto(Vector3(-0.38, 0.3, zf + 0.0)), Vector3(0.7, 2.38, 0.14), k(st, 0.72), 0.04)
	F.concio(o, posto(Vector3(0.52, 0.3, zf + 0.16), -0.42), Vector3(0.7, 2.38, 0.14), k(st, 0.78), 0.04)
	for e: float in [-1.0, 1.0]:
		o.box(posto(Vector3(-0.38, 1.05 + 0.75 * (e + 1.0), zf + 0.08)), Vector3(0.46, 0.5, 0.03), k(st, 0.5), 0.03, 8)
	o.parte("dita")
	for i in 4:
		var p := Vector3(-0.05, 1.25 + i * 0.05, zf + 0.0)
		o.tubo([p + Vector3(0.06, 0, -0.08), p + Vector3(0.0, 0.01, 0.1), p + Vector3(-0.1, 0.0, 0.11)], [0.022, 0.024, 0.012], 5, Color(0.42, 0.4, 0.34), 0.05)
	F.catena(o, Vector3(0.78, 1.5, zf + 0.3), Vector3(0.86, 0.34, zf + 0.42), 0.08, FERRO, 0.0)
	o.parte("croce")
	croce(o, Vector3(0, y0 + 1.35, zt), 0.95, 0.14, k(st, 1.1))
	for e: float in [-1.0, 1.0]:
		o.parte("piedistallo")
		F.concio(o, posto(Vector3(e * 3.2, 0, zf + 0.6), e * 0.1), Vector3(0.95, 0.24, 0.95), k(st, 0.75), 0.06)
		F.concio(o, posto(Vector3(e * 3.2, 0.22, zf + 0.6), e * 0.1), Vector3(0.72, 0.62, 0.72), k(st, 0.95), 0.06)
		dolente(o, r, Vector3(e * 3.2, 0.82, zf + 0.6), -e * 0.45, 1.65, k(st, 1.1))
	lanterna(o, Vector3(-1.2, 1.7, zf + 0.92), 1.4, Color(0.9, 0.85, 0.6, 0.15))
	lamps.append(Vector4(-1.2, 1.6, zf + 0.9, 0.9))
	o.palla(Vector3(1.9, 0.12, zf + 1.5), Vector3(0.5, 0.12, 0.2), MUSCHIO, 7, 3, 0.1)
	cols.append(["b", Vector2.ZERO, Vector2(w * 0.5 + 0.3, zf + 0.3), 0.0])
	cols.append(["b", Vector2(0, zf + 0.9), Vector2(w * 0.5, 0.35), 0.0])


## accetta piantata: la lama in p, il manico in su
static func accetta(o: W3DBuilder, p: Vector3) -> void:
	o.parte("accetta")
	o.tubo([p + Vector3(-0.04, 0.06, 0), p + Vector3(0.42, 0.42, 0.06)], [0.022, 0.024], 5, LEGNO_C, 0.05)
	o.lastra(posto(p), [Vector2(-0.08, 0.13), Vector2(-0.17, -0.02), Vector2(-0.03, -0.1), Vector2(0.03, 0.02), Vector2(0.0, 0.12)], 0.035, Color(0.3, 0.31, 0.34))


# ------------------------------------------------------------------ grandi strutture
static func _monastero_in_rovina(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	var st := PIETRA
	const H := 8.0
	_lastricato(o, r, Vector2.ZERO, Vector2(H + 1.5, H + 1.5), Color(0.15, 0.15, 0.16), 1.6)
	var ang := [Vector2(-H, -H), Vector2(H, -H), Vector2(H, H), Vector2(-H, H)]
	const N := 7
	for lato in 4:      # il chiostro: colonne e archi, qualcuno spezzato
		var a: Vector2 = ang[lato]
		var b: Vector2 = ang[(lato + 1) % 4]
		var dir := (b - a).normalized()
		var passo := a.distance_to(b) / N
		var su: Array = []
		for i in N + 1:
			if lato == 2 and (i == 3 or i == 4):
				su.append(false)
				continue      # ingresso a sud
			var c := a.lerp(b, float(i) / N)
			var rotta := r.randf() < 0.25 and i > 0 and i < N
			su.append(not rotta)
			if i < N:
				colonna(o, Vector3(c.x, 0, c.y), r.randf_range(1.0, 2.6) if rotta else 2.7, 0.33, k(st, 1.12), rotta)
				cols.append(["c", c, 0.5])
		o.parte("archi")
		for i in N:
			var c := a.lerp(b, (i + 0.5) / N)
			var intero: bool = su[i] and su[i + 1]
			if not (su[i] or su[i + 1]) or (lato == 2 and i == 3):
				continue
			var t := posto(Vector3(c.x, 0, c.y), -atan2(dir.y, dir.x))
			if intero:
				arco(o, t, passo - 0.5, 2.75, 0.95, 0.34, 0.6, st, 9, 1.0 if r.randf() < 0.75 else 0.55)
			if intero and r.randf() < 0.7:
				corsi(o, r, t * posto(Vector3(0, 4.05, 0)), -passo * 0.5, passo * 0.5, 0.5, 0.62, k(st, 0.9), [], 0.5, 0.9)
	# cappella a nord, scoperchiata
	var cc := Vector2(0, -H - 7.0)
	var fin: Array = []
	for z: float in [2.5, 6.0, 9.5]:
		fin.append([z - 0.6, z + 0.6, 2.2, 5.0])
	recinto(o, r, cc, Vector2(4.2, 6.0), 7.0, 0.9, st, cols, {2: [[0.38, 0.62]]}, 0.34, {1: fin, 3: fin})
	for e: float in [-1.0, 1.0]:
		for z: float in [-3.5, 0.0, 3.5]:
			o.parte("vetrata")
			lancetta(o, posto(Vector3(e * 4.24, 2.25, cc.y + z), e * PI / 2), 1.05, 2.7, Color(0.3, 0.42, 0.75, 0.14) if r.randf() < 0.7 else NERO, st)
	o.parte("altare")
	F.concio(o, posto(Vector3(0, 0, cc.y - 4.9)), Vector3(3.0, 0.2, 1.8), k(st, 0.8), 0.05)
	F.concio(o, posto(Vector3(0, 0.2, cc.y - 5.0)), Vector3(2.0, 0.85, 0.9), k(st, 1.0), 0.05)
	F.concio(o, posto(Vector3(0, 1.03, cc.y - 5.0), 0.04), Vector3(2.4, 0.16, 1.15), k(st, 1.2), 0.05)
	croce(o, Vector3(0.06, 1.15, cc.y - 5.2), 1.3, 0.2, LEGNO_S)
	# i fedeli: figure velate in ginocchio, tutte girate verso la porta e non verso l'altare
	for q: Array in [[-2.2, -2.2], [-0.9, -1.4], [2.1, -2.0], [1.9, 0.6], [-2.3, 1.0]]:
		dolente(o, r, Vector3(q[0], 0.03, cc.y + float(q[1])), sp(r, 0.1), 1.7, k(st, r.randf_range(0.9, 1.15)), true)
	torcia(o, r, Vector3(-1.7, 0, cc.y - 4.0), lamps, 1.5)
	torcia(o, r, Vector3(1.7, 0, cc.y - 4.0), lamps, 1.5)
	# fontana
	o.parte("fontana")
	for i in 12:
		F.mattone(o, posto(giro(TAU * i / 12.0, 1.72), -TAU * i / 12.0 + PI / 2), Vector3(0.9, 0.62, 0.36), k(st, r.randf_range(0.9, 1.2)))
		F.mattone(o, posto(giro(TAU * (i + 0.5) / 12.0, 1.76, 0.61), -TAU * (i + 0.5) / 12.0 + PI / 2), Vector3(0.96, 0.13, 0.5), k(st, 1.25))
	o.cyl(posto(Vector3(0, 0.45, 0)), 1.62, 1.62, 0.03, 14, Color(0.035, 0.06, 0.07), 0.0)
	o.tubo([Vector3(0, 0, 0), Vector3(0, 0.7, 0), Vector3(0, 0.85, 0)], [0.5, 0.36, 0.55], 10, k(st, 0.95), 0.03)
	dolente(o, r, Vector3(0, 0.85, 0), 0.3, 1.5, k(st, 1.15))
	cols.append(["c", Vector2.ZERO, 2.0])
	_detriti(o, r, Vector2(-4.5, 4.0), 2.3, 9, st)
	_detriti(o, r, Vector2(4.8, -4.6), 1.8, 6, st)
	o.parte("erbacce")
	for q in 12:
		F.ciuffo(o, r, giro(r.randf() * TAU, r.randf_range(2.8, 7.0)), 5, r.randf_range(0.35, 0.8), Color(0.18, 0.24, 0.12), 0.5)
	# refettorio: la tavola ancora apparecchiata
	recinto(o, r, Vector2(H + 7.0, 0), Vector2(5.0, 4.0), 5.0, 0.9, k(st, 0.95), cols, {3: [[0.4, 0.6]], 0: [[0.2, 0.34]]}, 0.45)
	_tavola(o, r, posto(Vector3(H + 7.4, 0, 0.2), 0.05), 5.0)


static func _lastricato(o: W3DBuilder, r: RandomNumberGenerator, c: Vector2, m: Vector2, col: Color, passo: float) -> void:
	o.parte("pavimento")
	o.mat = W3DBuilder.M_ROCK
	o.quad(Vector3(c.x - m.x, 0.015, c.y - m.y), Vector3(c.x + m.x, 0.015, c.y - m.y), Vector3(c.x + m.x, 0.015, c.y + m.y), Vector3(c.x - m.x, 0.015, c.y + m.y), o.shade(k(col, 0.55), 0.0))
	var nx := roundi(m.x * 2 / passo)
	var nz := roundi(m.y * 2 / passo)
	for i in nx:
		for j in nz:
			if r.randf() < 0.13:
				continue
			var p := Vector3(c.x - m.x + (i + 0.5) * m.x * 2 / nx, 0.04 + r.randf() * 0.015, c.y - m.y + (j + 0.5) * m.y * 2 / nz)
			var hx := m.x / nx * 0.95
			var hz := m.y / nz * 0.95
			var g: Array = []
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				g.append(p + Vector3(q.x * hx + sp(r, 0.05), 0, q.y * hz + sp(r, 0.05)))
			o.quad(g[0], g[1], g[2], g[3], o.shade(k(col, r.randf_range(0.8, 1.2)), 0.0))
	o.mat = W3DBuilder.M_NONE


static func _detriti(o: W3DBuilder, r: RandomNumberGenerator, c: Vector2, rad: float, n: int, col: Color) -> void:
	o.parte("macerie")
	for i in n:
		var d := sqrt(r.randf()) * rad
		var p := Vector3(c.x, 0, c.y) + giro(r.randf() * TAU, d)
		var s := r.randf_range(0.3, 0.75)
		if i % 2 == 0:
			F.concio(o, Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.BACK, sp(r, 0.45)), p), Vector3(s * 1.3, s * 0.6, s * 0.8), k(col, r.randf_range(0.8, 1.1)), 0.1, true)
		else:
			F.roccia(o, p + Vector3(0, s * 0.15, 0), Vector3(s, s * 0.6, s * 0.8) * 0.6, k(col, r.randf_range(0.75, 1.05)), 6, 3, 7)


## tavola lunga con le panche, le ciotole tutte girate e una sedia sola scostata
static func _tavola(o: W3DBuilder, r: RandomNumberGenerator, t: Transform3D, l: float) -> void:
	o.parte("tavola")
	for i in 3:
		F.asse(o, t * Vector3(-l * 0.5 + sp(r, 0.05), 0.82, (i - 1) * 0.3), t * Vector3(l * 0.5 + sp(r, 0.05), 0.8, (i - 1) * 0.3), 0.29, 0.07, k(LEGNO, r.randf_range(0.8, 1.2)), Vector3.UP, 3, 0.05)
	for x: float in [-l * 0.4, 0.0, l * 0.4]:
		for e: float in [-1.0, 1.0]:
			F.asse(o, t * Vector3(x, 0.8, e * 0.1), t * Vector3(x, 0, e * 0.4), 0.1, 0.1, LEGNO_S, t.basis.x, 1)
	for e: float in [-1.0, 1.0]:
		F.asse(o, t * Vector3(-l * 0.46, 0.45, e * 0.85), t * Vector3(l * 0.46, 0.45, e * 0.87), 0.26, 0.06, k(LEGNO, 0.9), Vector3.UP, 2, 0.06)
		for x: float in [-l * 0.38, l * 0.38]:
			F.asse(o, t * Vector3(x, 0.44, e * 0.86), t * Vector3(x, 0, e * 0.86), 0.2, 0.08, LEGNO_S, t.basis.x, 1)
	o.parte("ciotole")
	var n := int(l / 0.7)
	for i in n:
		for e: float in [-1.0, 1.0]:
			var p := t * Vector3(-l * 0.42 + i * l * 0.84 / (n - 1), 0.86, e * 0.27)
			o.tubo([p + Vector3(0, 0.0, 0), p + Vector3(0, 0.05, 0), p + Vector3(0, 0.08, 0)], [0.13, 0.1, 0.05], 8, Color(0.34, 0.27, 0.2), 0.04)


static func _forte_di_palizzata(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	const R := 12.0
	const N := 14
	o.mat = W3DBuilder.M_PLAIN
	o.parte("terra")
	var bordo: Array = []
	for i in 28:
		bordo.append(giro(TAU * i / 28.0, R * r.randf_range(0.99, 1.07), 0.03))
	for i in 28:
		o.tri(Vector3(0, 0.03, 0), bordo[i], bordo[(i + 1) % 28], o.shade(Color(0.17, 0.14, 0.1), 0.06))
	o.mat = W3DBuilder.M_NONE
	for i in N:      # palizzata di tronchi, uno per uno
		var a := Vector2.from_angle(TAU * i / N) * R
		var b := Vector2.from_angle(TAU * (i + 1) / N) * R
		var l := a.distance_to(b)
		var n := roundi(l / 0.4)
		o.parte("palizzata")
		for j in n:
			var u := (j + 0.5) / n
			if i == 0 and u > 0.25 and u < 0.75:
				continue
			var p2 := a.lerp(b, u)
			var p := Vector3(p2.x, -0.1, p2.y) + giro(r.randf() * TAU, 0.05)
			var h := 3.7 + sp(r, 0.35)
			var pi := Vector3(sp(r, 0.14), 0, sp(r, 0.14))
			var c := k(LEGNO, r.randf_range(0.65, 1.25))
			o.tubo([p, p + pi * 0.6 + Vector3(0, h * 0.55, 0), p + pi + Vector3(0, h, 0)], [0.22, 0.2, 0.18], 6, c, 0.07, false)
			o.tubo([p + pi + Vector3(0, h, 0), p + pi * 1.1 + Vector3(0, h + 0.6, 0)], [0.18, 0.0], 6, k(LEGNO_C, r.randf_range(0.8, 1.1)), 0.05, false)
			if j % 6 == 3 and r.randf() < 0.45:      # sulle punte, chi e' stato avvisato
				F.teschietto(o, p + pi * 1.1 + Vector3(0, h + 0.5, 0) + Vector3(p2.x, 0, p2.y).normalized() * 0.1, Basis(Vector3.UP, -p2.angle() + PI / 2 + sp(r, 0.4)), 0.55, 0.9 if r.randf() < 0.4 else 0.0)
				o.parte("palizzata")
		var d := Vector3(a.x, 0, a.y).normalized().lerp(Vector3(b.x, 0, b.y).normalized(), 0.5).normalized()
		if i > 0:
			for y: float in [1.1, 2.7]:
				F.asse(o, Vector3(a.x, y, a.y) - d * 0.28, Vector3(b.x, y + sp(r, 0.08), b.y) - d * 0.28, 0.12, 0.18, LEGNO_S, Vector3.UP, 2, 0.1)
		var ang := -(b - a).angle()
		if i == 0:
			for u: float in [0.125, 0.875]:
				cols.append(["b", a.lerp(b, u), Vector2(l * 0.125 + 0.1, 0.35), ang])
		else:
			cols.append(["b", (a + b) * 0.5, Vector2(l * 0.5 + 0.1, 0.35), ang])
	# il cancello
	var ga := Vector2.from_angle(0.0) * R
	var gb := Vector2.from_angle(TAU / N) * R
	o.parte("cancello")
	var piedi: Array = []
	for u: float in [0.24, 0.76]:
		var q := ga.lerp(gb, u)
		var p := Vector3(q.x, 0, q.y)
		piedi.append(p)
		o.tubo([p, p + Vector3(0, 2.4, 0), p + Vector3(sp(r, 0.1), 4.9, sp(r, 0.1))], [0.32, 0.28, 0.25], 8, LEGNO_S, 0.08)
	F.asse(o, (piedi[0] as Vector3) + Vector3(0, 4.35, 0) - Vector3(0, 0, 0.7), (piedi[1] as Vector3) + Vector3(0, 4.25, 0) + Vector3(0, 0, 0.7), 0.3, 0.34, LEGNO, Vector3.UP, 2, 0.08)
	var mez := ((piedi[0] as Vector3) + (piedi[1] as Vector3)) * 0.5
	F.teschietto(o, mez + Vector3(0.35, 4.5, 0.05), Basis(Vector3.UP, PI / 2 - TAU / N * 0.5) * Basis(Vector3.RIGHT, 0.45), 1.5, 1.6)
	for e: float in [-0.7, 0.75]:
		F.amuleto(o, r, mez + Vector3(0.1, 4.1, e), 0.5, 0.6)
	for q in 2:      # torrette
		var a := PI * q + PI * 0.5
		var c := Vector3(cos(a), 0, sin(a)) * (R - 0.2)
		o.parte("torretta")
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				o.tubo([c + Vector3(sx * 1.05, 0, sz * 1.05), c + Vector3(sx * 0.95 + sp(r, 0.08), 2.6, sz * 0.95), c + Vector3(sx * 0.95, 6.3, sz * 0.95)], [0.19, 0.16, 0.13], 7, LEGNO_S, 0.08)
		for i in 7:
			F.asse(o, c + Vector3(-1.2 + 0.4 * i, 5.0, -1.3), c + Vector3(-1.2 + 0.4 * i, 5.0, 1.3), 0.38, 0.09, k(LEGNO_C, r.randf_range(0.75, 1.1)), Vector3.UP, 1, 0.05)
		for i in 4:
			var b := Basis(Vector3.UP, i * PI / 2)
			for j in 5:
				F.asse(o, c + b * Vector3(-0.92 + j * 0.46, 5.0, 1.15), c + b * Vector3(-0.92 + j * 0.46, 5.75 + sp(r, 0.12), 1.17), 0.4, 0.06, k(LEGNO, r.randf_range(0.75, 1.2)), b * Vector3.BACK, 1, 0.06)
			F.asse(o, c + b * Vector3(-1.0, 0.8, 1.0), c + b * Vector3(1.0, 3.6, 1.0), 0.09, 0.13, LEGNO, Vector3.UP, 1, 0.08)
		cono(o, r, c + Vector3(0, 6.2, 0), 1.85, 1.5, Vector3(0.3 - 0.6 * q, -0.1, 0.2), Color(0.22, 0.15, 0.1), 4, 15)
		cols.append(["c", Vector2(c.x, c.z), 1.3])
	# casa lunga
	var ca := Vector3(-5.5, 0, -4.0)
	o.parte("casa lunga")
	o.box(posto(ca + Vector3(0, 1.2, 0)), Vector3(5.1, 2.3, 2.8), NERO, 0.0, 8)
	tavolato(o, r, ca + Vector3(-2.75, 0, 1.6), ca + Vector3(2.75, 0, 1.6), func(_u: float) -> float: return 2.4, 0.32, LEGNO, [[2.25, 3.25, -1.0, 1.95]], 0.0)
	tavolato(o, r, ca + Vector3(-2.75, 0, -1.6), ca + Vector3(2.75, 0, -1.6), func(_u: float) -> float: return 2.4, 0.32, LEGNO, [], 0.03)
	for e: float in [-1.0, 1.0]:
		tavolato(o, r, ca + Vector3(e * 2.75, 0, -1.6), ca + Vector3(e * 2.75, 0, 1.6), func(u: float) -> float: return 2.35 + 1.45 * (1.0 - absf(u * 2.0 - 1.0)), 0.32, k(LEGNO, 0.9), [], 0.0)
	anta(o, r, ca + Vector3(-0.48, 0.02, 1.66), 0.95, 1.92, -0.7, LEGNO_C)
	tetto(o, r, posto(ca + Vector3(0, 2.4, 0)), 6.2, 4.2, 1.65, Color(0.24, 0.18, 0.1), 6, 0.36, 0.3, 0.03, 0.08)
	for e: float in [-1.0, 1.0]:      # assi incrociate sul timpano, a corna
		F.asse(o, ca + Vector3(e * 3.1, 3.6, -0.5), ca + Vector3(e * 3.1, 4.9, 0.55), 0.09, 0.16, LEGNO_S, Vector3.RIGHT, 1)
		F.asse(o, ca + Vector3(e * 3.1, 3.6, 0.5), ca + Vector3(e * 3.1, 4.9, -0.55), 0.09, 0.16, LEGNO_S, Vector3.RIGHT, 1)
	cols.append(["b", Vector2(-5.5, -4.0), Vector2(2.9, 1.7), 0.0])
	falo(o, r, lamps)
	cols.append(["c", Vector2.ZERO, 0.9])
	for q in 3:
		var c3 := Vector3(5.0 + (q % 2) * 2.6, 0, -3.0 + q * 3.4)
		tenda(o, r, c3, -PI / 2 + sp(r, 0.4), Color(0.4, 0.34, 0.24).lerp(Color(0.3, 0.12, 0.1), r.randf() * 0.6))
		cols.append(["c", Vector2(c3.x, c3.z), 1.3])
	for q in 3:
		metti(o, r, "cassa" if q < 2 else "barile", posto(Vector3(-2.0 + q * 0.95, 0, 6.5 + 0.2 * (q % 2))), 1 + q)
	o.parte("rastrelliera")
	for x: float in [-6.6, -4.4]:
		o.tubo([Vector3(x, 0, 2.6), Vector3(x, 1.35, 2.6)], [0.08, 0.07], 6, LEGNO_S, 0.08)
	F.asse(o, Vector3(-6.75, 1.2, 2.6), Vector3(-4.25, 1.22, 2.6), 0.08, 0.1, LEGNO, Vector3.UP, 1)
	for i in 5:
		var x := -6.3 + i * 0.42
		o.tubo([Vector3(x, 0, 3.0), Vector3(x + sp(r, 0.05), 2.15, 2.5)], [0.025, 0.022], 5, LEGNO_C, 0.04)
		o.tubo([Vector3(x, 2.12, 2.5), Vector3(x, 2.25, 2.47), Vector3(x, 2.55, 2.4)], [0.02, 0.06, 0.0], 4, FERRO, 0.0)


static func _anfiteatro_in_rovina(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	var st := PIETRA
	o.parte("sabbia")
	o.mat = W3DBuilder.M_PLAIN
	# ad anelli stretti: il suolo e' mosso e ogni vertice ne segue la quota; a spicchi lunghi ne uscivano solo lame
	var orlo: Array = []      # il bordo mangiato dal selciato
	for i in 24:
		orlo.append(r.randf_range(-0.9, 0.0))
	for g in 12:
		var r0 := 8.3 * g / 12.0
		var r1 := 8.3 * (g + 1) / 12.0
		for i in 24:
			var a0 := TAU * i / 24.0
			var a1 := TAU * (i + 1) / 24.0
			var b0: float = r1 + (orlo[i] if g == 11 else 0.0)
			var b1: float = r1 + (orlo[(i + 1) % 24] if g == 11 else 0.0)
			var cs := o.shade(Color(0.2, 0.175, 0.135), 0.07)
			o.tri(giro(a0, r0, 0.1), giro(a0, b0, 0.1), giro(a1, b1, 0.1), cs)
			if g > 0:
				o.tri(giro(a0, r0, 0.1), giro(a1, b1, 0.1), giro(a1, r0, 0.1), cs)
	o.mat = W3DBuilder.M_NONE
	var giri := [[9.2, 1.6], [10.8, 2.8], [12.4, 4.0]]
	for g in 3:
		var rad: float = giri[g][0]
		var h: float = giri[g][1]
		var n := int(rad * 2.2)
		var l := TAU * rad / n + 0.06
		for i in n:
			var a := TAU * (i + 0.5) / n
			var varco := false
			for q in 4:
				if absf(angle_difference(a, q * PI * 0.5)) < 0.2:
					varco = true
			if varco or r.randf() < 0.1:
				continue
			var intero := r.randf() > 0.25
			var hh := h if intero else h * r.randf_range(0.4, 0.8)
			var t := posto(giro(a, rad), -a - PI / 2)
			o.parte("gradinata")
			corsi(o, r, t, -l * 0.5, l * 0.5, hh, 1.6, k(st, r.randf_range(0.88, 1.08)), [], 0.55, 1.4)
			if intero:      # il sedile che sporge
				F.mattone(o, t * posto(Vector3(0, h, 0.1)), Vector3(l * 0.98, 0.14, 1.6), k(st, 1.18))
				# gli spettatori: tutti da una parte, tutti velati
				if g > 0 and absf(angle_difference(a, -PI * 0.75)) < 0.52 and r.randf() < 0.85:
					dolente(o, r, giro(a + sp(r, 0.04), rad + 0.1, h + 0.13), -a - PI / 2, 1.6, k(st, r.randf_range(0.95, 1.25)), true)
			cols.append(["b", Vector2.from_angle(a) * rad, Vector2(l * 0.5, 0.85), -a + PI * 0.5])
	var alt: Array = []
	for i in 12:      # il giro esterno: pilastri e archi spezzati
		alt.append(0.0 if r.randf() < 0.25 else r.randf_range(3.2, 6.5))
	for i in 12:
		var hp: float = alt[i]
		if hp <= 0.0:
			continue
		var a := TAU * i / 12.0 + 0.13
		var c := giro(a, 14.0)
		o.parte("pilastro")
		corsi(o, r, posto(c, -a - PI / 2), -0.6, 0.6, hp, 1.1, k(st, 0.95), [], 0.55, 0.8)
		cols.append(["c", Vector2(c.x, c.z), 0.9])
		var dopo: float = alt[(i + 1) % 12]
		if dopo > 4.2 and hp > 4.2:
			var am := a + TAU / 24.0
			o.parte("arco")
			arco(o, posto(giro(am, 14.0 * cos(TAU / 24.0)), -am - PI / 2), 6.1, 3.3, 2.2, 0.7, 1.0, st, 15, r.randf_range(0.45, 1.0))
	# al centro il palo coi ceppi e la sabbia scura
	colonna(o, Vector3(0, 0, 0), 2.6, 0.36, k(st, 0.95), true)
	cols.append(["c", Vector2.ZERO, 0.6])
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		F.catena(o, giro(a, 0.4, 1.7), giro(a + 0.4, 1.6, 0.1), 0.11, FERRO, 0.3)
	o.parte("macchie")
	for q in 7:
		var a := r.randf() * TAU
		var c := giro(a, r.randf_range(0.8, 5.5), 0.13)
		var s := r.randf_range(0.35, 0.85)
		for i in 16:
			var f := func(u: float) -> Vector3: return c + giro(u, s * (1.0 + 0.22 * sin(u * 2.0 + q) + 0.13 * sin(u * 5.0 + q * 2.0)))
			o.tri(c, f.call(TAU * i / 16.0), f.call(TAU * (i + 1) / 16.0), o.shade(Color(0.17, 0.05, 0.045), 0.0))
	o.parte("resti")
	for q in 4:
		var c := giro(r.randf() * TAU, r.randf_range(3.0, 7.0), 0.1)
		o.tubo([c, c + giro(q, 0.03), c + giro(q, 0.4), c + giro(q, 0.43)], [0.06, 0.035, 0.035, 0.06], 5, OSSO, 0.08)
	torcia(o, r, Vector3(0.0, 0.0, 7.9), lamps, 1.6)
	torcia(o, r, Vector3(7.9, 0.0, 0.0), lamps, 1.6)


static func _villaggio_abbandonato(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	for i in 6:
		var a := TAU * i / 6.0 + sp(r, 0.2)
		var d := r.randf_range(11.0, 14.0)
		var hy := a + PI * 0.5 + sp(r, 0.3)
		var hw := r.randf_range(2.6, 3.4)
		var hd := r.randf_range(2.0, 2.8)
		var mc := Color(0.3, 0.26, 0.2).lerp(Color(0.22, 0.2, 0.17), r.randf())
		var b := W3DBuilder.new()      # ogni casa nel suo sistema, poi girata al suo posto
		OggettiScene.costruttore_mondo(b)
		b.rn.seed = r.randi()
		var cc: Array = []
		_casa_rotta(b, r, hw, hd, mc, cc, i)
		var t := posto(Vector3(cos(a) * d, 0, sin(a) * d), hy)
		unisci(o, b, t, "casa")
		for q: Array in cc:
			var m := t * Vector3((q[1] as Vector2).x, 0, (q[1] as Vector2).y)
			cols.append(["b", Vector2(m.x, m.z), q[2], float(q[3]) + hy])
	metti(o, r, "pozzo", Transform3D.IDENTITY, 1)
	cols.append(["c", Vector2.ZERO, 1.25])
	for i in 7:      # sette sedie attorno al pozzo, tutte girate verso l'acqua
		var a := TAU * i / 7.0 + 0.25
		_sedia(o, r, posto(giro(a, 2.5 + sp(r, 0.1)), -a - PI / 2), i == 4)
	metti(o, r, "carro", posto(Vector3(4.0, 0, 3.0), 0.5), 2)
	cols.append(["b", Vector2(4.0, 3.0), Vector2(1.3, 0.8), 0.5])
	o.parte("recinti")
	for q in 9:
		var a := r.randf() * TAU
		var c := giro(a, r.randf_range(5.5, 9.0))
		o.tubo([c, c + Vector3(sp(r, 0.2), 0.6, sp(r, 0.2)), c + Vector3(sp(r, 0.4), 1.15, sp(r, 0.4))], [0.1, 0.085, 0.03], 6, LEGNO_S, 0.1)
		if q % 2 == 0:
			F.asse(o, c + Vector3(0, 0.55, 0), c + giro(a + 1.4, 1.5, 0.08), 0.06, 0.13, LEGNO, Vector3.UP, 1, 0.1)
	o.parte("palo")
	o.tubo([Vector3(0.35, 0, 3.35), Vector3(0.3, 1.3, 3.33), Vector3(0.0, 2.15, 3.1)], [0.08, 0.065, 0.045], 6, LEGNO_S, 0.1)
	lanterna(o, Vector3(0.0, 1.6, 3.08), 0.3)
	lamps.append(Vector4(0, 1.5, 3.0, 0.9))


static func _sedia(o: W3DBuilder, r: RandomNumberGenerator, t: Transform3D, caduta: bool) -> void:
	o.parte("sedia")
	if caduta:
		t = t * Transform3D(Basis(Vector3.BACK, PI / 2 - 0.05), Vector3(0.25, 0.25, 0))
	var col := k(LEGNO, r.randf_range(0.8, 1.35))
	for i in 2:
		F.asse(o, t * Vector3(-0.24, 0.46, -0.11 + 0.22 * i), t * Vector3(0.24, 0.46, -0.11 + 0.22 * i), 0.21, 0.05, col, t.basis.y, 1, 0.04)
	for sx: float in [-0.2, 0.2]:
		o.tubo([t * Vector3(sx * 1.1, 0, 0.2), t * Vector3(sx, 0.45, 0.18)], [0.03, 0.035], 5, k(col, 0.7), 0.06)
		o.tubo([t * Vector3(sx * 1.1, 0, -0.22), t * Vector3(sx, 0.5, -0.19), t * Vector3(sx * 1.05, 1.08, -0.3)], [0.03, 0.035, 0.028], 5, k(col, 0.7), 0.06)
	for y: float in [0.72, 0.94]:
		F.asse(o, t * Vector3(-0.21, y, -0.245), t * Vector3(0.21, y + sp(r, 0.02), -0.265), 0.03, 0.12, col, t.basis.y, 1, 0.06)


static func _casa_rotta(o: W3DBuilder, r: RandomNumberGenerator, hw: float, hd: float, col: Color, cols: Array, quale: int) -> void:
	o.quad(Vector3(-hw, 0.05, -hd), Vector3(hw, 0.05, -hd), Vector3(hw, 0.05, hd), Vector3(-hw, 0.05, hd), o.shade(Color(0.13, 0.1, 0.08), 0.0))
	for i in int(hw * 2 / 0.4):
		if r.randf() < 0.3:
			continue
		var x := -hw + 0.3 + i * 0.4
		F.asse(o, Vector3(x, 0.07, -hd + 0.1), Vector3(x, 0.07, hd - 0.1), 0.36, 0.04, k(LEGNO_S, r.randf_range(0.8, 1.4)), Vector3.UP, 1, 0.05)
	var lato2: int = [0, 1, 3][r.randi() % 3]
	var fin := {1: [[hd - 0.35, hd + 0.35, 1.0, 1.9]], 3: [[hd - 0.35, hd + 0.35, 1.0, 1.9]], 0: [[hw - 0.4, hw + 0.4, 1.0, 1.9]]}
	fin.erase(lato2)
	recinto(o, r, Vector2.ZERO, Vector2(hw, hd), 2.7, 0.35, col, cols, {2: [[0.4, 0.6]], lato2: [[0.15, 0.4]]}, 0.45, fin, 0.34, 0.6)
	var g := hw * 0.2
	for e: float in [-1.0, 1.0]:      # stipiti rimasti in piedi
		F.asse(o, Vector3(e * g, 0, hd), Vector3(e * g + sp(r, 0.08), 2.15, hd), 0.16, 0.42, LEGNO_S, Vector3.BACK, 1, 0.06)
	F.asse(o, Vector3(-g - 0.3, 2.2, hd), Vector3(g + 0.3, 2.12 + sp(r, 0.1), hd), 0.42, 0.18, LEGNO_S, Vector3.UP, 1, 0.06)
	anta(o, r, Vector3(-g + 0.06, 0.03, hd - 0.1), g * 1.9, 1.95, r.randf_range(0.7, 1.7), LEGNO)
	for i in 3:      # sullo stipite, tre segni: uno per ciascuno
		o.box(Transform3D(Basis(Vector3.BACK, 0.5 - i * 0.12), Vector3(g + 0.35 + 0.15 * i, 1.55, hd + 0.19)), Vector3(0.05, 0.42, 0.02), Color(0.3, 0.05, 0.045), 0.0, 8)
	for i in 5:      # travi del tetto crollate dentro
		var x := lerpf(-hw * 0.8, hw * 0.8, i / 4.0)
		var c := k(LEGNO_S, r.randf_range(0.7, 1.2))
		if r.randf() < 0.45:
			F.asse(o, Vector3(x, 2.6, -hd), Vector3(x + sp(r, 0.2), 3.5, 0.0), 0.15, 0.17, c, Vector3.UP, 1, 0.08)
		else:
			F.asse(o, Vector3(x, 2.5, -hd), Vector3(x + sp(r, 0.8), 0.15, hd * r.randf_range(0.0, 0.7)), 0.15, 0.17, c, Vector3.UP, 2, 0.08)
	corsi(o, r, posto(Vector3(-hw + 0.45, 0, -hd + 0.5)), -0.5, 0.5, 3.9, 0.8, k(PIETRA, 0.85), [[-0.28, 0.28, 0.0, 0.9]], 0.36, 0.5, func(x: float) -> float: return 3.7 - 1.0 * absf(x))      # il camino resta
	if quale % 2 == 0:
		_tavola(o, r, posto(Vector3(hw * 0.3, 0.05, 0.1), 0.2), 1.8)
	else:      # una culla
		var c := posto(Vector3(hw * 0.4, 0.05, 0.0), 0.5)
		for e: float in [-1.0, 1.0]:
			F.asse(o, c * Vector3(-0.45, 0.35, e * 0.25), c * Vector3(0.45, 0.35, e * 0.25), 0.05, 0.3, LEGNO_C, c.basis * Vector3(0, 1, e * 0.3), 1)
			F.asse(o, c * Vector3(e * 0.47, 0.42, -0.25), c * Vector3(e * 0.47, 0.42, 0.25), 0.05, 0.45, LEGNO_C, Vector3.UP, 1)
			F.asse(o, c * Vector3(e * 0.4, 0.08, -0.4), c * Vector3(e * 0.4, 0.08, 0.4), 0.06, 0.1, LEGNO_S, Vector3.UP, 2, 0.2)
		o.box(c * posto(Vector3(0, 0.24, 0)), Vector3(0.85, 0.06, 0.45), Color(0.05, 0.04, 0.04), 0.0, 8)


static func _ingresso_di_miniera(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	var rock := Color(0.2, 0.19, 0.21)
	for q in 9:
		var x := -8.0 + q * 2.0
		if absf(x) < 2.2:
			continue
		var h := 7.6 - absf(x) * 0.42 + sp(r, 0.7)
		o.parte("roccia")
		F.roccia(o, Vector3(x, h * 0.36, sp(r, 0.25) - 0.2), Vector3(1.75, h * 0.66, 1.9), k(rock, r.randf_range(0.85, 1.15)), 11, 8, 14)
		F.roccia(o, Vector3(x + sp(r, 0.6), 0.3, 1.2 + sp(r, 0.2)), Vector3(0.8, 0.8, 0.6), k(rock, r.randf_range(0.85, 1.2)), 7, 4, 8)
		cols.append(["c", Vector2(x, 0), 1.5])
	o.parte("fronte")      # la roccia sopra la bocca: fronte e due cavita'
	F.roccia(o, Vector3(0, 6.3, -0.4), Vector3(3.7, 2.35, 2.0), rock, 13, 8, 12)
	F.roccia(o, Vector3(-2.1, 4.6, 0.0), Vector3(1.0, 1.5, 1.5), k(rock, 1.08), 9, 6, 10)
	F.roccia(o, Vector3(2.15, 4.5, 0.0), Vector3(1.0, 1.4, 1.5), k(rock, 0.95), 9, 6, 10)
	for q: Array in [[-1.15, 5.95, 0.52, 0.42, 0.25], [1.25, 6.15, 0.42, 0.55, -0.3]]:
		F.incavo(o, Vector3(q[0], q[1], 1.32), Vector3(float(q[0]) * 0.25, -0.1, 1.0), q[2], q[3], q[4], k(rock, 0.95))
	o.parte("galleria")
	o.box(posto(Vector3(0, 1.7, -0.6)), Vector3(3.6, 3.6, 0.3), Color(0.008, 0.008, 0.012), 0.0, 8)
	for q in 3:      # i quadri di legno che entrano nel buio
		var z := 1.35 - q * 0.75
		var s := 1.0 - q * 0.08
		o.parte("quadro")
		for e: float in [-1.0, 1.0]:
			o.tubo([Vector3(e * 1.8 * s, 0, z), Vector3(e * 1.68 * s + sp(r, 0.05), 1.8, z), Vector3(e * 1.55 * s, 3.4 * s, z)], [0.23, 0.2, 0.2], 7, k(LEGNO, 1.1 - 0.3 * q), 0.08)
		F.asse(o, Vector3(-2.15 * s, 3.5 * s, z), Vector3(2.15 * s, 3.42 * s + sp(r, 0.08), z), 0.42, 0.36, k(LEGNO, 1.15 - 0.3 * q), Vector3.UP, 3, 0.06)
	o.parte("denti")      # assi spezzate che pendono dall'architrave
	for q in 7:
		if q == 3:
			continue
		var x := -1.2 + q * 0.4
		var l := r.randf_range(0.35, 0.85)
		F.asse(o, Vector3(x, 3.35, 1.45), Vector3(x + sp(r, 0.08), 3.35 - l, 1.47), 0.26, 0.05, k(LEGNO, r.randf_range(0.7, 1.2)), Vector3.BACK, 1, 0.08)
		o.lastra(posto(Vector3(x, 3.35 - l, 1.47)), [Vector2(-0.12, 0.02), Vector2(0.12, 0.02), Vector2(0.03 + sp(r, 0.06), -0.3)], 0.045, k(LEGNO, 0.95))
	F.teschietto(o, Vector3(0, 3.55, 1.68), Basis(Vector3.RIGHT, 0.3), 0.8, 0.0)
	cols.append(["b", Vector2(0, -0.4), Vector2(1.8, 0.6), 0.0])
	o.parte("binari")
	for q in 13:
		F.asse(o, Vector3(-0.85 + sp(r, 0.08), 0.04, 0.6 + q * 0.75), Vector3(0.85 + sp(r, 0.08), 0.04, 0.6 + q * 0.75 + sp(r, 0.08)), 0.22, 0.08, k(LEGNO_S, r.randf_range(0.9, 1.4)), Vector3.UP, 1, 0.08)
	for e: float in [-0.55, 0.55]:
		F.asse(o, Vector3(e, 0.13, 0.2), Vector3(e, 0.13, 7.6), 0.06, 0.09, Color(0.2, 0.17, 0.16), Vector3.UP, 2, 0.02)
		o.tubo([Vector3(e, 0.13, 7.6), Vector3(e + 0.05, 0.2, 8.6), Vector3(e + 0.25, 0.75, 9.3)], [0.045, 0.045, 0.04], 5, Color(0.22, 0.15, 0.12), 0.03)
	o.parte("vagonetto")
	F.strati(o, posto(Vector3(0, 0.34, 5.0), 0.02), [[0.0, F.rett(o, 0.75, 1.15, 0.1)], [0.62, F.rett(o, 1.12, 1.6, 0.1)], [0.68, F.rett(o, 1.16, 1.64, 0.1)]], Color(0.21, 0.155, 0.135), NERO, true)
	for y: float in [0.5, 0.86]:
		o.box(posto(Vector3(0, y, 5.0)), Vector3(0.8 + 0.42 * y, 0.06, 1.2 + 0.46 * y), FERRO, 0.0, 8)
	for e: float in [-1.0, 1.0]:
		for z: float in [4.6, 5.4]:
			o.tubo([Vector3(e * 0.42, 0.24, z), Vector3(e * 0.5, 0.24, z), Vector3(e * 0.62, 0.24, z)], [0.1, 0.2, 0.18], 10, FERRO, 0.0)
	for q in 9:
		var s := r.randf_range(0.14, 0.24)
		F.roccia(o, Vector3(sp(r, 0.35), 1.05 + 0.1 * r.randf(), 5.0 + sp(r, 0.55)), Vector3(s, s * 0.8, s), Color(0.42, 0.28, 0.17) if q % 3 == 0 else Color(0.16, 0.16, 0.19), 6, 3, 7)
	cols.append(["b", Vector2(0, 5.0), Vector2(0.6, 0.85), 0.0])
	for q in 3:
		var sx := 1.0 if q % 2 == 0 else -1.0
		var c := Vector2((4.5 + r.randf() * 2.0) * sx, 3.0 + r.randf() * 3.0)
		o.parte("minerale")
		for i in 9:
			var s := r.randf_range(0.28, 0.55)
			F.roccia(o, Vector3(c.x + sp(r, 0.8), s * 0.3, c.y + sp(r, 0.8)), Vector3(s, s * 0.75, s), Color(0.3, 0.27, 0.25).lerp(Color(0.18, 0.25, 0.34), r.randf()), 7, 4, 8)
		for i in 3:
			F.cristallo(o, Vector3(c.x + sp(r, 0.4), 0.2, c.y + sp(r, 0.4)), Vector3(c.x + sp(r, 0.9), r.randf_range(0.8, 1.3), c.y + sp(r, 0.9)), 0.13, Color(0.26, 0.38, 0.52))
		cols.append(["c", c, 1.1])
	# sette paia di scarponi in fila, puliti, con la punta verso la bocca
	o.parte("scarponi")
	for i in 7:
		for e: float in [-0.08, 0.08]:
			var p := Vector3(1.55 + i * 0.42 + e, 0.0, 2.75 + 0.02 * (i % 2))
			o.tubo([p + Vector3(0, 0.05, 0.02), p + Vector3(0, 0.07, -0.1), p + Vector3(0, 0.05, -0.2)], [0.065, 0.06, 0.035], 6, Color(0.13, 0.085, 0.06), 0.05)
			o.tubo([p + Vector3(0, 0.04, 0.03), p + Vector3(0, 0.27, 0.05)], [0.062, 0.07], 7, Color(0.15, 0.1, 0.07), 0.05, true)
	o.parte("attrezzi")
	for i in 2:
		var p := Vector3(-2.75 - 0.5 * i, 0, 2.0)
		o.tubo([p, p + Vector3(0.12, 1.25, -0.4)], [0.03, 0.028], 5, LEGNO_C, 0.05)
		o.tubo([p + Vector3(-0.28, 1.12, -0.38), p + Vector3(0.12, 1.28, -0.4), p + Vector3(0.5, 1.08, -0.42)], [0.0, 0.05, 0.0], 5, FERRO, 0.05)
	torcia(o, r, Vector3(-2.4, 0.0, 1.95), lamps, 1.6)
	torcia(o, r, Vector3(2.4, 0.0, 1.95), lamps, 1.6)


static func _tempio_nel_ghiaccio(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	# scure: la luce sta subito sopra e le pietre chiare si bruciavano
	var gh := Color(0.27, 0.36, 0.45)
	var neve := Color(0.5, 0.56, 0.63)
	var sasso := Color(0.16, 0.19, 0.23)
	for q in 3:      # la gradinata, a lastroni
		var m := Vector2(9.0 - q * 1.5, (9.0 - q * 1.5) * 1.3) * 0.5
		o.parte("gradino")
		o.box(posto(Vector3(0, q * 0.3 + 0.13, 0)), Vector3(m.x * 2 - 1.0, 0.26, m.y * 2 - 1.0), sasso.lerp(neve, 0.25 + q * 0.12), 0.0, 8)
		for e: float in [-1.0, 1.0]:
			for i in 6:
				F.concio(o, posto(Vector3((i - 2.5) * m.x * 2 / 6.0, q * 0.3 - 0.01, e * (m.y - 0.4)), sp(r, 0.015)), Vector3(m.x * 2 / 6.0 * 0.985, 0.3 + sp(r, 0.015), 0.85), k(sasso.lerp(neve, r.randf() * 0.5), r.randf_range(0.85, 1.05)), 0.06)
			for i in 7:
				F.concio(o, posto(Vector3(e * (m.x - 0.4), q * 0.3 - 0.01, (i - 3.0) * (m.y * 2 - 1.6) / 7.0), sp(r, 0.015)), Vector3(0.85, 0.3 + sp(r, 0.015), (m.y * 2 - 1.6) / 7.0 * 0.985), k(sasso.lerp(neve, r.randf() * 0.5), r.randf_range(0.85, 1.05)), 0.06)
	var intere: Array = []
	for sz: float in [-1.0, 1.0]:
		for q in 4:
			var c := Vector2(-3.4 + q * 2.27, sz * 4.0)
			var rotta := r.randf() < 0.3 and not (sz > 0 and q < 2)
			if not rotta:
				intere.append(c)
			colonna(o, Vector3(c.x, 0.88, c.y), r.randf_range(1.5, 3.0) if rotta else 4.6, 0.45, gh.lerp(neve, 0.25), rotta)
			if rotta:
				o.palla(Vector3(c.x, 0.9, c.y + 0.5), Vector3(0.7, 0.3, 0.6), neve, 9, 4, 0.05)
			cols.append(["c", c, 0.65])
	for q in 3:      # architravi dove reggono ancora, coi ghiaccioli
		for sz: float in [-1.0, 1.0]:
			var a := Vector2(-3.4 + q * 2.27, sz * 4.0)
			var b := a + Vector2(2.27, 0)
			if not (intere.has(a) and intere.has(b)):
				continue
			o.parte("architrave")
			F.concio(o, posto(Vector3((a.x + b.x) * 0.5, 5.72, a.y), sp(r, 0.02)), Vector3(2.25, 0.5, 1.1), k(gh.lerp(neve, 0.35), 0.95), 0.05, true)
			o.palla(Vector3((a.x + b.x) * 0.5, 6.22, a.y), Vector3(1.1, 0.2, 0.52), neve, 10, 4, 0.05)
			for i in 7:
				var p := Vector3(a.x + 0.2 + i * 0.31, 5.75, a.y + 0.42 * (1.0 if i % 2 == 0 else -1.0))
				o.tubo([p, p - Vector3(0, r.randf_range(0.15, 0.4), 0), p - Vector3(sp(r, 0.03), r.randf_range(0.6, 1.3), 0)], [0.09, 0.05, 0.0], 5, gh.lerp(neve, 0.5), 0.06, false)
	o.parte("altare")
	F.concio(o, posto(Vector3(0, 0.9, -1.0)), Vector3(2.5, 0.22, 1.7), k(sasso, 1.1), 0.05)
	F.concio(o, posto(Vector3(0, 1.1, -1.0)), Vector3(1.9, 0.5, 1.15), k(sasso, 0.9), 0.05)
	F.concio(o, posto(Vector3(0, 1.58, -1.0), 0.03), Vector3(2.3, 0.18, 1.45), k(sasso, 0.7), 0.05)
	for q: Array in [[0.05, 0.3, 2.0, 0.0], [-0.42, -0.35, 1.2, -0.3], [0.5, 0.1, 0.95, 0.35], [0.1, 0.5, 0.7, 0.1]]:
		F.cristallo(o, Vector3(q[0], 1.7, -1.0 + float(q[1]) * 0.6), Vector3(float(q[0]) + float(q[3]), 1.7 + float(q[2]), -1.0 + float(q[1]) * 0.8), 0.12 + float(q[2]) * 0.09, Color(0.55, 0.85, 1.0, 0.15))
	lamps.append(Vector4(0, 2.2, -1.0, 2.4))
	cols.append(["b", Vector2(0, -1.0), Vector2(1.2, 0.8), 0.0])
	# chi pregava e' rimasto li', in due file. Il posto in mezzo e' vuoto
	for q: Array in [[-1.7, 1.3], [1.6, 1.25], [-2.1, 2.5], [-0.75, 2.6], [0.85, 2.45], [2.2, 2.6]]:
		dolente(o, r, Vector3(q[0], 0.9, q[1]), PI + atan2(float(q[0]), float(q[1]) + 1.0) + sp(r, 0.1), 1.65, k(gh.lerp(neve, r.randf() * 0.5), r.randf_range(0.8, 0.95)), true)
	o.parte("ghiaccio")
	for q in 11:
		var a := TAU * q / 11.0 + sp(r, 0.2)
		var c := giro(a, r.randf_range(7.0, 9.0))
		for i in 2:
			F.cristallo(o, c + giro(a + i * 2.0, 0.3), c + giro(a + i * 2.0, r.randf_range(0.4, 0.9), r.randf_range(0.8, 2.6 - i)), r.randf_range(0.2, 0.36), gh.lerp(neve, r.randf() * 0.4))


static func _accampamento_di_banditi(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	falo(o, r, lamps)
	cols.append(["c", Vector2.ZERO, 0.8])
	o.parte("treppiede")      # il paiolo, e quello che ne esce
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		o.tubo([giro(a, 1.25), giro(a + PI, 0.08, 2.35)], [0.05, 0.04], 5, LEGNO_S, 0.08)
	F.catena(o, Vector3(0, 2.2, 0), Vector3(0, 1.85, 0), 0.08, FERRO)
	o.parte("paiolo")
	o.tubo([Vector3(0, 1.32, 0), Vector3(0, 1.4, 0), Vector3(0, 1.6, 0), Vector3(0, 1.82, 0), Vector3(0, 1.86, 0)], [0.1, 0.27, 0.36, 0.3, 0.34], 11, FERRO, 0.02, false, 0.0)
	o.tubo([Vector3(0, 1.79, 0), Vector3(0, 1.8, 0)], [0.3, 0.3], 11, Color(0.13, 0.07, 0.045), 0.0, true, 0.0)
	o.tubo([Vector3(0.12, 1.7, 0.1), Vector3(0.24, 1.98, 0.2), Vector3(0.27, 2.08, 0.22)], [0.03, 0.028, 0.05], 5, OSSO, 0.06)
	for q in 4:
		var a := TAU * q / 4.0 + 0.6
		var c := giro(a, 5.0)
		tenda(o, r, c, -a - PI / 2 + sp(r, 0.25), Color(0.36, 0.29, 0.2).lerp(Color(0.32, 0.11, 0.09), r.randf() * 0.7))
		cols.append(["c", Vector2(c.x, c.z), 1.3])
		o.parte("tronco")
		var b := giro(a + 0.7, 2.4, 0.26)
		var d := giro(a + 0.7 + PI / 2, 0.75)
		F.tronco(o, b - d, b + d, 0.27, 0.25, k(LEGNO, r.randf_range(0.85, 1.2)), 8, 0.03)
	o.parte("barricata")
	for q in 12:
		if q == 5 or q == 6:
			continue
		var a := 0.9 + q * 0.34
		var c := giro(a, 8.5)
		for i in 3:      # pali aguzzi a cavalletto, verso fuori
			var p := c + giro(a + PI / 2, (i - 1) * 0.4)
			var f := p + giro(a, 0.55 + sp(r, 0.15), r.randf_range(1.35, 1.9))
			o.tubo([p - giro(a, 0.35), p.lerp(f, 0.7), f], [0.11, 0.1, 0.0], 6, k(LEGNO, r.randf_range(0.75, 1.25)), 0.08)
		F.asse(o, c + giro(a + PI / 2, -0.75, 0.62), c + giro(a + PI / 2, 0.75, 0.66), 0.12, 0.12, LEGNO_S, Vector3.UP, 1)
		cols.append(["c", Vector2(c.x, c.z), 0.3])
	metti(o, r, "cassa", posto(Vector3(-2.2, 0, -4.1)), 2)
	metti(o, r, "barile", posto(Vector3(-1.1, 0, -4.4)), 1)
	metti(o, r, "cassa", posto(Vector3(0.0, 0, -4.0)), 1)
	# lo stendardo: una pelle, un cranio e gli occhi buttati via
	var p := Vector3(3.0, 0, -5.5)
	o.parte("stendardo")
	o.tubo([p, p + Vector3(0.08, 2.0, 0), p + Vector3(-0.03, 4.0, 0)], [0.09, 0.07, 0.055], 6, LEGNO_S, 0.08)
	F.asse(o, p + Vector3(-0.75, 3.45, 0.06), p + Vector3(0.75, 3.55, 0.06), 0.06, 0.07, LEGNO, Vector3.UP, 1)
	o.mat = W3DBuilder.M_PLAIN
	for i in 6:
		var x0 := -0.66 + i * 0.22
		var l := 1.3 + 0.35 * sin(i * 1.9) + sp(r, 0.12)
		var z := 0.09 + 0.05 * (i % 2)
		var z1 := 0.09 + 0.05 * ((i + 1) % 2)
		var c := o.shade(k(Color(0.21, 0.055, 0.058), 0.85 + 0.3 * (i % 2)), 0.0)
		o.quad(p + Vector3(x0, 3.47 + x0 * 0.06, z), p + Vector3(x0 + 0.22, 3.47 + x0 * 0.06, z1), p + Vector3(x0 + 0.22, 3.4 - l, z1 + 0.06), p + Vector3(x0, 3.4 - l - 0.1, z + 0.06), c)
	o.mat = W3DBuilder.M_NONE
	for e: float in [-0.24, 0.24]:
		o.box(posto(p + Vector3(e, 2.95 + e * 0.2, 0.19)), Vector3(0.16, 0.2 + e * 0.2, 0.02), Color(0.5, 0.45, 0.36), 0.0, 8)
	F.teschietto(o, p + Vector3(-0.03, 4.1, 0.1), Basis(Vector3.RIGHT, 0.3), 0.85, 1.3)
	# legato al palo, uno rimasto a fare la guardia
	fagotto(o, r, Vector3(-4.2, 2.95, 1.4), 0.3, 0.95)
	o.parte("palo")
	o.tubo([Vector3(-4.75, 0, 1.4), Vector3(-4.7, 2.0, 1.4), Vector3(-4.55, 2.95, 1.4), Vector3(-4.0, 3.05, 1.4)], [0.11, 0.09, 0.08, 0.05], 6, LEGNO_S, 0.08)
