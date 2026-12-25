class_name FabbricaOggetti
extends RefCounted
## Le forme rifatte degli oggetti del mondo (23 dic): stessi colori, misure, collisioni e luci di prima, ma ogni cosa e'
## costruita come la farebbe un falegname o uno scalpellino: assi, doghe, conci smussati, sassi tagliati a piani, ossa curve.
## Le scrive in scenes/oggetti/ scripts/oggetti_rifai.gd; OggettiScene.nuova_variante le usa per le varianti nuove.
## Ogni costruttore riceve `vec` = la variante di prima appiattita (cols, lamps, misure, colore), o vuoto.

const TIPI := ["cespuglio", "masso", "tronco_caduto", "canneto", "cipresso", "pino", "abete_innevato", "albero_bruciato", "mangrovia",
	"pozza_di_fango", "stagno", "rovine_di_marmo", "pira", "barile", "cassa", "fieno", "covoni", "legnaia", "carro", "panca",
	"cartello", "spaventapasseri", "pozzo", "forca", "palo_recinto", "assi_recinto", "lapide", "croce", "obelisco", "sarcofago",
	"tomba_aperta", "tumulo", "lapide_spezzata", "edicola", "arco_in_rovina", "campanile_crollato", "cerchio_di_menhir",
	"cerchio_di_funghi", "funghi_giganti", "guglie_di_ghiaccio", "blocchi_di_ghiaccio", "bocca_di_lava", "colonne_crollate",
	"ometto_di_pietre", "arco_di_roccia", "carcassa_gigante", "guglia_di_basalto", "cumulo_di_cenere", "scheletro_incatenato",
	"paglia_marcia", "quercia", "albero_secco", "albero_gigante", "salice", "lampione", "lastra", "campo_di_grano", "cella_sbarre",
	"muro_cella", "porta_cella", "ceppi_muro", "branda", "secchio", "grata_scolo", "pozza_acqua"]

const LEGNO := Color(0.25, 0.17, 0.11)
const LEGNO_S := Color(0.15, 0.1, 0.07)
const LEGNO_C := Color(0.4, 0.29, 0.18)
const PIETRA := Color(0.29, 0.29, 0.31)
const FERRO := Color(0.13, 0.12, 0.13)
const CORDA := Color(0.42, 0.35, 0.22)
const MUSCHIO := Color(0.13, 0.18, 0.08)
const PAGLIA := Color(0.44, 0.35, 0.16)
const TERRA := Color(0.2, 0.15, 0.11)
const OSSO := Color(0.62, 0.58, 0.48)
const NERO := Color(0.02, 0.017, 0.022)
const P_MURO := Color(0.36, 0.35, 0.33)
const P_FERRO := Color(0.27, 0.22, 0.19)


static func costruisci(tipo: String, o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array, vec := {}) -> bool:
	if not TIPI.has(tipo):
		return false
	var vc: Array = vec.get("cols", [])
	var mie: Array = []
	var luci: Array = []
	var nuovo := not vec.has("cols")
	if nuovo:
		vec["n"] = r.randi_range(1, 6)
	Callable(FabbricaOggetti, "_" + tipo).call(o, r, mie if vc.is_empty() else vc.duplicate(true), luci, vec if not nuovo else {})
	_tocco(tipo, int(vec.get("n", 0)), o, r)
	cols.append_array(mie if nuovo else vc)
	lamps.append_array(luci if nuovo else vec["lamps"])
	return true


# ------------------------------------------------------------------ attrezzi
static func k(c: Color, f: float) -> Color:
	return Color(minf(c.r * f, 1.0), minf(c.g * f, 1.0), minf(c.b * f, 1.0), c.a)


static func sp(r: RandomNumberGenerator, a: float) -> float:
	return r.randf_range(-a, a)


static func giro(a: float, d: float, y := 0.0) -> Vector3:
	return Vector3(cos(a) * d, y, sin(a) * d)


## il colore di prima (la variante secca resta secca): il piu' chiaro fra i pezzi grandi
static func colore(vec: Dictionary, se_no: Color) -> Color:
	var cc: PackedColorArray = vec.get("c", PackedColorArray())
	if cc.is_empty():
		return se_no
	var s := Color(0, 0, 0)
	var n := 0
	for i in range(0, cc.size(), 3):
		if cc[i].get_luminance() > 0.11:
			s += cc[i]
			n += 1
	return Color(s.r / n, s.g / n, s.b / n) if n > 0 else cc[0]


static func ingombro(vec: Dictionary, se_no: Vector3) -> Vector3:
	var vv: PackedVector3Array = vec.get("v", PackedVector3Array())
	if vv.is_empty():
		return se_no
	var a := vv[0]
	var b := vv[0]
	for q in vv:
		a = a.min(q)
		b = b.max(q)
	return b - a


## trave o asse squadrata a mano da a a b: w = larghezza di fianco, h = spessore verso `su`; un poco imbarcata
static func asse(o: W3DBuilder, a: Vector3, b: Vector3, w: float, h: float, col: Color, su := Vector3.UP, sez := 2, storta := 0.12) -> void:
	var d := (b - a).normalized()
	var x := d.cross(su).normalized()
	var y := x.cross(d).normalized()
	o._prim(col, d, false, a.distance_to(b))
	var giri: Array = []
	for i in sez + 1:
		var u := float(i) / sez
		var c := a.lerp(b, u)
		if i > 0 and i < sez:
			c += (x * o.rn.randf_range(-1, 1) * w + y * o.rn.randf_range(-1, 1) * h) * storta
		var kw := w * 0.5 * (1.0 + o.rn.randf_range(-storta, storta) * 0.7)
		var kh := h * 0.5 * (1.0 + o.rn.randf_range(-storta, storta) * 0.7)
		var fine := d * o.rn.randf_range(-0.25, 0.25) * minf(w, 0.2) if i == 0 or i == sez else Vector3.ZERO
		giri.append([c - x * kw - y * kh + fine, c + x * kw - y * kh - fine, c + x * kw + y * kh - fine, c - x * kw + y * kh + fine])
	var cc := o.shade(col, 0.05)
	for i in sez:
		for q in 4:
			var q2 := (q + 1) % 4
			o.quad(giri[i][q], giri[i][q2], giri[i + 1][q2], giri[i + 1][q], cc)
	var testa := o.shade(k(col, 1.3), 0.0)
	o.quad(giri[0][3], giri[0][2], giri[0][1], giri[0][0], testa)
	o.quad(giri[sez][0], giri[sez][1], giri[sez][2], giri[sez][3], testa)
	o._end()


## foglia o filo d'erba: un nastro che si piega e finisce a punta
static func nastro(o: W3DBuilder, pts: Array, w: float, col: Color, giu := Vector3.ZERO) -> void:
	var n := pts.size()
	var d := (pts[n - 1] as Vector3) - (pts[0] as Vector3)
	var x := d.cross(giu if giu != Vector3.ZERO else giro(o.rn.randf() * TAU, 1.0)).normalized() * w * 0.5
	var cc := o.shade(col, 0.06)
	o._prim(col, Vector3.ZERO)
	for i in n - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var ka := 1.0 - 0.35 * float(i) / n
		if i == n - 2:
			o.tri(a - x * ka, a + x * ka, b, cc)
		else:
			var kb := 1.0 - 0.35 * float(i + 1) / n
			o.quad(a - x * ka, a + x * ka, b + x * kb, b - x * kb, cc)
	o._end()


static func ciuffo(o: W3DBuilder, r: RandomNumberGenerator, c: Vector3, n: int, h: float, col: Color, apre := 0.5) -> void:
	for i in n:
		var a := TAU * i / n + sp(r, 0.4)
		var hh := h * r.randf_range(0.6, 1.1)
		nastro(o, [c + giro(a, h * 0.06), c + giro(a, h * apre * 0.35, hh * 0.65), c + giro(a, h * apre, hh * 0.9)], h * 0.13, k(col, r.randf_range(0.8, 1.25)), giro(a, 1.0))


## solido a strati: giri = [[quota, contorno (Vector2 x,z)], ...] dal basso; il tappo sopra e' di `tappo`
static func strati(o: W3DBuilder, t: Transform3D, giri: Array, col: Color, tappo := Color(0, 0, 0, 0), sotto := false) -> void:
	var n: int = giri[0][1].size()
	o._prim(col, t.basis.y.normalized(), true, 1.0)
	var cc := o.shade(col, 0.05)
	for i in giri.size() - 1:
		var ya: float = giri[i][0]
		var yb: float = giri[i + 1][0]
		for q in n:
			var q2 := (q + 1) % n
			var a: Vector2 = giri[i][1][q]
			var b: Vector2 = giri[i][1][q2]
			var c: Vector2 = giri[i + 1][1][q2]
			var d: Vector2 = giri[i + 1][1][q]
			o.quad(t * Vector3(a.x, ya, a.y), t * Vector3(b.x, ya, b.y), t * Vector3(c.x, yb, c.y), t * Vector3(d.x, yb, d.y), cc)
	var tc := o.shade(tappo, 0.0) if tappo.a > 0.0 else cc
	for e: int in ([giri.size() - 1, 0] if sotto else [giri.size() - 1]):
		var m := Vector2.ZERO
		for q: Vector2 in giri[e][1]:
			m += q / float(n)
		for q in n:
			var a: Vector2 = giri[e][1][q]
			var b: Vector2 = giri[e][1][(q + 1) % n]
			o.tri(t * Vector3(m.x, giri[e][0], m.y), t * Vector3(a.x, giri[e][0], a.y), t * Vector3(b.x, giri[e][0], b.y), tc)
	o._end()


## contorno rettangolare con gli angoli smussati (s = quanto), un poco irregolare
static func rett(o: W3DBuilder, w: float, d: float, s := 0.12, j := 0.015) -> Array:
	var c := minf(w, d) * s
	var out: Array = []
	for q: Vector2 in [Vector2(w / 2 - c, -d / 2), Vector2(w / 2, -d / 2 + c), Vector2(w / 2, d / 2 - c), Vector2(w / 2 - c, d / 2), Vector2(-w / 2 + c, d / 2), Vector2(-w / 2, d / 2 - c), Vector2(-w / 2, -d / 2 + c), Vector2(-w / 2 + c, -d / 2)]:
		out.append(q + Vector2(o.rn.randf_range(-j, j), o.rn.randf_range(-j, j)))
	return out


static func tondo(o: W3DBuilder, rr: float, n: int, j := 0.04, fase := 0.0) -> Array:
	var out: Array = []
	for i in n:
		out.append(Vector2.from_angle(TAU * i / n + fase) * rr * (1.0 + o.rn.randf_range(-j, j)))
	return out


## pietra squadrata coi bordi consumati, con la base in t (centro della faccia di sotto)
static func concio(o: W3DBuilder, t: Transform3D, s: Vector3, col: Color, sm := 0.14, sotto := false) -> void:
	var j := minf(s.x, s.z) * 0.03
	strati(o, t, [[0.0, rett(o, s.x, s.z, sm, j)], [s.y - minf(s.y, s.x) * 0.16, rett(o, s.x, s.z, sm, j)], [s.y, rett(o, s.x * 0.86, s.z * 0.86, sm, j)]], col, k(col, 1.12), sotto)


## blocco semplice a quattro spigoli storti (per chi ne ha tanti)
static func mattone(o: W3DBuilder, t: Transform3D, s: Vector3, col: Color) -> void:
	var g: Array = []
	for f: float in [1.0, 0.94]:
		var q: Array = []
		for e: Vector2 in [Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]:
			q.append(Vector2(e.x * s.x, e.y * s.z) * 0.5 * f * o.rn.randf_range(0.94, 1.04))
		g.append(q)
	strati(o, t, [[0.0, g[0]], [s.y, g[1]]], col, k(col, 1.12))


## sasso scalpellato: una palla tagliata da piani a caso, facce larghe e spigoli vivi
static func roccia(o: W3DBuilder, c: Vector3, rr: Vector3, col: Color, seg := 8, rings := 5, tagli := 9, b := Basis.IDENTITY) -> void:
	var piani: Array = []
	for i in tagli:
		var a := TAU * (i + o.rn.randf()) / tagli
		var y := o.rn.randf_range(-0.35, 0.85)
		piani.append([Vector3(cos(a), y, sin(a)).normalized(), o.rn.randf_range(0.66, 0.9)])
	piani.append([Vector3(o.rn.randf_range(-0.3, 0.3), 1.0, o.rn.randf_range(-0.3, 0.3)).normalized(), o.rn.randf_range(0.7, 0.9)])
	var pts: Array = []
	for ri in rings + 1:
		var phi := -PI * 0.5 + PI * ri / rings
		var ring: Array = []
		for si in seg:
			var th := TAU * (si + 0.5 * (ri % 2)) / seg
			var d := Vector3(cos(phi) * cos(th), sin(phi), cos(phi) * sin(th))
			var l := 1.0
			for q: Array in piani:
				var dt := d.dot(q[0])
				if dt > 0.05:
					l = minf(l, float(q[1]) / dt)
			ring.append(c + b * (d * l * rr))
		pts.append(ring)
	o._prim(col, Vector3.ZERO, true)
	for ri in rings:
		for si in seg:
			var s2 := (si + 1) % seg
			var cc := o.shade(k(col, 0.62 if ri == 0 else (0.85 if ri == 1 and rings > 3 else 1.0)), 0.05)
			if ri == 0:
				o.tri(pts[0][0], pts[1][s2], pts[1][si], cc)
			elif ri == rings - 1:
				o.tri(pts[ri][si], pts[ri][s2], pts[rings][0], cc)
			else:
				o.quad(pts[ri][si], pts[ri][s2], pts[ri + 1][s2], pts[ri + 1][si], cc)
	o._end()


static func macerie(o: W3DBuilder, r: RandomNumberGenerator, n: int, rx: float, rz: float, s0: float, s1: float, col: Color) -> void:
	for i in n:
		var s := r.randf_range(s0, s1)
		o.parte("maceria")
		roccia(o, Vector3(sp(r, rx), s * 0.2, sp(r, rz)), Vector3(s, s * 0.65, s * 0.8), k(col, r.randf_range(0.85, 1.1)), 6, 3, 7, Basis(Vector3.UP, r.randf() * TAU))


static func muschio(o: W3DBuilder, c: Vector3, rr: Vector3) -> void:
	o.parte("muschio")
	o.palla(c, rr, MUSCHIO, 6, 3, 0.1)


## giri di corda attorno a un asse
static func legatura(o: W3DBuilder, c: Vector3, asse_: Vector3, rr: float, giri := 2, col := CORDA) -> void:
	for i in giri:
		var q := c + asse_ * (i - (giri - 1) * 0.5) * rr * 0.62
		o.tubo([q - asse_ * rr * 0.26, q, q + asse_ * rr * 0.26], [rr * 0.86, rr * 1.12, rr * 0.86], 6, col, 0.04, false, 0.0)


## palo tondo con le teste chiare
static func tronco(o: W3DBuilder, a: Vector3, b: Vector3, ra: float, rb: float, col: Color, lati := 6, piega := 0.06, teste := 2) -> void:
	var d := (b - a).normalized()
	var x := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var m := a.lerp(b, 0.5) + (x * o.rn.randf_range(-1, 1) + d.cross(x) * o.rn.randf_range(-1, 1)) * piega
	o.tubo([a, m, b], [ra, (ra + rb) * 0.52, rb], lati, col, 0.1, true, 0.15)
	if teste >= 1:
		o.tubo([b, b + d * 0.012], [rb * 0.8, rb * 0.74], lati, k(LEGNO_C, 0.95), 0.04, true, 0.0)
	if teste >= 2:
		o.tubo([a, a - d * 0.012], [ra * 0.8, ra * 0.74], lati, k(LEGNO_C, 0.95), 0.04, true, 0.0)


## una colonna scanalata distesa o in piedi lungo a->b, con le testate spezzate
static func rocchio(o: W3DBuilder, a: Vector3, b: Vector3, rr: float, col: Color, rotta := true) -> void:
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := d.cross(u)
	const N := 16
	var sez := 3
	var g: Array = []
	for i in sez + 1:
		var q: Array = []
		for s in N:
			var an := TAU * s / N
			var fine := o.rn.randf_range(-0.22, 0.12) * rr * 2.0 if (i == sez and rotta) else 0.0
			q.append(a.lerp(b, float(i) / sez) + (u * cos(an) + w * sin(an)) * rr * (1.0 if s % 2 == 0 else 0.86) + d * fine)
		g.append(q)
	o._prim(col, d, true, 1.0)
	for i in sez:
		for s in N:
			o.quad(g[i][s], g[i][(s + 1) % N], g[i + 1][(s + 1) % N], g[i + 1][s], o.shade(k(col, 1.0 if s % 2 == 0 else 0.86), 0.02))
	for e: int in [0, sez]:
		var c := a if e == 0 else b - d * rr * 0.12
		for s in N:
			o.tri(c, g[e][s], g[e][(s + 1) % N], o.shade(k(col, 0.8), 0.0))
	o._end()


# ------------------------------------------------------------------ piante
static func _cespuglio(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, vec: Dictionary) -> void:
	# un cuore scuro e tante foglie vere sopra: di sole palle sembrava un sasso
	var base := colore(vec, Color(0.12, 0.17, 0.09))
	var palle: Array = []
	for i in 4:
		palle.append([giro(TAU * i / 4.0 + sp(r, 0.35), r.randf_range(0.4, 0.58), 0.32), r.randf_range(0.46, 0.58)])
	palle.append([giro(r.randf() * TAU, 0.16, 0.66), r.randf_range(0.44, 0.52)])
	o.parte("cuore")
	for q: Array in palle:
		o.palla(q[0], Vector3(1.0, 0.86, 1.0) * float(q[1]) * 0.86, k(base, 0.62), 5, 3, 0.05)
	o.parte("foglie")
	for i in 64:
		var q: Array = palle[i % 5]
		var a := i * 2.4 + sp(r, 0.3)
		var y := r.randf_range(-0.35, 1.0)
		var d := giro(a, sqrt(1.0 - minf(y * y, 1.0)), y)
		var fuori := (d + giro(a + sp(r, 1.6), 0.7, r.randf_range(-0.5, 0.35))).normalized()
		foglia(o, (q[0] as Vector3) + d * float(q[1]) * 0.78, fuori, r.randf_range(0.27, 0.42), k(base, (0.72 + 0.36 * maxf(y, 0.0)) * r.randf_range(0.86, 1.14)))
	o.parte("rametti")
	for i in 2:      # rami secchi che escono come dita
		var a := r.randf() * TAU
		var p := giro(a, 0.45, 0.85)
		var e := giro(a + 0.2, 0.8, 1.15 + r.randf() * 0.2)
		o.tubo([giro(a, 0.2, 0.3), p, e], [0.03, 0.024, 0.0], 3, Color(0.16, 0.12, 0.09), 0.1)
	if int(vec.get("n", 0)) % 3 == 1:      # bacche scure, a due a due
		o.parte("bacche")
		for i in 5:
			var q: Array = palle[i]
			var a := r.randf() * TAU
			for e: float in [-0.16, 0.16]:
				o.palla((q[0] as Vector3) + giro(a + e, float(q[1]) * 0.98, float(q[1]) * 0.3), Vector3.ONE * 0.045, Color(0.36, 0.04, 0.05), 4, 2, 0.0)
	if cols.is_empty() and r.randf() < 0.5:
		cols.append(["c", Vector2.ZERO, 0.55])
	o.segna_disegno(0)


static func _masso(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	var g := Color(0.5, 0.5, 0.5)
	var s := r.randf_range(0.9, 1.12)
	o.parte("masso")
	roccia(o, Vector3(0, 0.3, 0), Vector3(1.4, 1.0, 1.2) * s, g, 9, 5, 10)
	var a := r.randf() * TAU
	o.parte("masso")
	roccia(o, giro(a, 1.0, 0.12), Vector3(0.75, 0.6, 0.65), k(g, 0.9), 7, 4, 8)
	for q in r.randi_range(3, 5):
		var z := r.randf_range(0.16, 0.36)
		o.parte("sasso")
		roccia(o, giro(a + 0.8 + r.randf() * 4.6, r.randf_range(1.25, 1.8), z * 0.25), Vector3(z, z * 0.7, z * 0.85), k(g, r.randf_range(0.92, 1.15)), 5, 3, 6)
	cols.append(["c", Vector2.ZERO, 0.62])
	o.segna_disegno(0)


static func _tronco_caduto(o: W3DBuilder, r: RandomNumberGenerator, _c: Array, _l: Array, vec: Dictionary) -> void:
	var m := ingombro(vec, Vector3(2.4, 0.5, 0.5))
	var l := clampf(Vector2(m.x, m.z).length(), 1.8, 3.3)
	var b := Basis(Vector3.UP, r.randf() * TAU)
	var col := Color(0.18, 0.13, 0.1)
	var x0 := b * Vector3(-l * 0.5, 0.24, 0)
	var x1 := b * Vector3(l * 0.5, 0.19, sp(r, 0.15))
	o.parte("tronco")
	o.tubo([x0, x0.lerp(x1, 0.3) + b * Vector3(0, 0.03, sp(r, 0.07)), x0.lerp(x1, 0.7) + b * Vector3(0, -0.01, sp(r, 0.07)), x1], [0.3, 0.26, 0.23, 0.18], 6, col, 0.1, true, 0.2)
	var d := (x1 - x0).normalized()
	o.parte("taglio")
	o.tubo([x0 - d * 0.005, x0 - d * 0.02], [0.27, 0.24], 6, k(LEGNO_C, 0.9), 0.05, true, 0.0)
	o.tubo([x0 - d * 0.02, x0 - d * 0.03], [0.12, 0.1], 5, k(LEGNO_S, 0.6), 0.1, true, 0.0)
	o.parte("moncone")      # rami spezzati
	for q: Array in [[0.35, 0.9], [0.62, -0.8], [0.8, 0.5]]:
		var c := x0.lerp(x1, q[0])
		o.tubo([c, c + b * Vector3(0.08, 0.22, float(q[1]) * 0.28), c + b * Vector3(0.2, 0.34 + r.randf() * 0.15, float(q[1]) * 0.5)], [0.09, 0.07, 0.045], 4, k(col, 1.1), 0.12)
	var mc := x0.lerp(x1, r.randf_range(0.3, 0.6))
	muschio(o, mc + Vector3(0, 0.2, 0), Vector3(0.38, 0.09, 0.2))
	o.parte("funghi")
	for i in 3:
		var c := x0.lerp(x1, 0.12 + 0.09 * i) + b * Vector3(0, 0.02 + 0.05 * (i % 2), 0.25)
		o.palla(c, Vector3(0.1, 0.045, 0.09), Color(0.42, 0.33, 0.22), 4, 2, 0.05)
	o.segna_disegno(0)


static func _pozza(o: W3DBuilder, r: RandomNumberGenerator, rad: Vector2, acqua: Color, riva: Color, n: int) -> Array:
	# una pozza: fango basso che si perde nella terra, bordo bagnato sottile, acqua scura; da' il contorno dell'acqua
	var est: Array = []
	var mid: Array = []
	var intr: Array = []
	var f1 := r.randf() * TAU
	for q in n:
		var a := TAU * q / n
		var rr := 1.0 + sin(a * 2.0 + f1) * 0.14 + sin(a * 3.0 + f1 * 2.3) * 0.1 + sp(r, 0.05)
		var e := Vector3(cos(a) * rad.x, 0, sin(a) * rad.y) * rr
		est.append(e * r.randf_range(1.12, 1.34) + Vector3(0, 0.004, 0))
		mid.append(e * r.randf_range(1.0, 1.05) + Vector3(0, 0.026, 0))
		intr.append(e * 0.93 + Vector3(0, 0.03, 0))
	o.parte("riva")
	for q in n:
		var q2 := (q + 1) % n
		o.quad(est[q], est[q2], mid[q2], mid[q], k(riva, 0.95))
		o.quad(mid[q], mid[q2], intr[q2], intr[q], k(riva, 0.6))
	o.parte("acqua")
	for q in n:
		o.tri(Vector3(0, 0.032, 0), intr[q], intr[(q + 1) % n], acqua)
	for z in 2:      # riflessi: due lame di luce
		var c := Vector3(sp(r, rad.x * 0.35), 0.042, sp(r, rad.y * 0.35))
		var w := rad.x * r.randf_range(0.22, 0.36)
		o.quad(c + Vector3(-w, 0, 0.0), c + Vector3(-w * 0.2, 0, -0.05), c + Vector3(w, 0, 0.0), c + Vector3(w * 0.2, 0, 0.06), Color(acqua.r * 1.9 + 0.02, acqua.g * 1.8 + 0.02, acqua.b * 1.9 + 0.03))
	return intr


static func _ninfea(o: W3DBuilder, r: RandomNumberGenerator, c: Vector3, s: float, fiore: bool) -> void:
	o.parte("ninfea")
	var f := r.randf() * TAU
	var col := Color(0.14, 0.3, 0.12).lerp(Color(0.2, 0.28, 0.1), r.randf())
	for i in 8:      # il taglio della foglia
		var a := f + (TAU - 0.55) * i / 8.0
		var b := f + (TAU - 0.55) * (i + 1) / 8.0
		o.tri(c, c + giro(a, s, 0.02), c + giro(b, s, 0.02), k(col, 0.9 + 0.2 * (i % 2)))
	if fiore:
		o.parte("fiore")
		for i in 6:
			var a := TAU * i / 6.0
			o.tri(c + giro(a - 0.5, s * 0.14, 0.04), c + giro(a + 0.5, s * 0.14, 0.04), c + giro(a, s * 0.45, 0.16), Color(0.55, 0.42, 0.5))
		o.palla(c + Vector3(0, 0.08, 0), Vector3.ONE * s * 0.14, Color(0.6, 0.45, 0.16), 5, 3)


static func _canna(o: W3DBuilder, r: RandomNumberGenerator, c: Vector3, h: float) -> void:
	var p := Vector3(sp(r, 0.14), 0, sp(r, 0.14))
	o.tubo([c, c + p * 0.5 + Vector3(0, h * 0.6, 0), c + p + Vector3(0, h, 0)], [0.022, 0.018, 0.012], 3, Color(0.27, 0.29, 0.13), 0.05, false)
	o.tubo([c + p + Vector3(0, h - 0.02, 0), c + p + Vector3(0, h + 0.05, 0), c + p + Vector3(0, h + 0.27, 0), c + p + Vector3(0, h + 0.33, 0)], [0.02, 0.055, 0.052, 0.012], 5, Color(0.25, 0.15, 0.08), 0.05)


static func _canneto(o: W3DBuilder, r: RandomNumberGenerator, _c: Array, _l: Array, _v: Dictionary) -> void:
	_pozza(o, r, Vector2(1.02, 0.95), Color(0.045, 0.07, 0.055), Color(0.09, 0.09, 0.055), 11)
	var n1 := o.v.size()
	o.parte("foglie")
	for i in 4:
		_lame(o, r, giro(TAU * i / 4.0 + sp(r, 0.4), sqrt(r.randf()) * 0.85), 5, r.randf_range(1.1, 1.8), Color(0.21, 0.27, 0.11).lerp(Color(0.34, 0.31, 0.15), r.randf() * 0.7))
	o.parte("canne")
	for i in 4:
		_canna(o, r, giro(TAU * i / 4.0 + r.randf(), r.randf_range(0.2, 0.8)), r.randf_range(1.3, 2.0))
	o.segna_disegno(n1)


static func _pozza_di_fango(o: W3DBuilder, r: RandomNumberGenerator, _c: Array, _l: Array, vec: Dictionary) -> void:
	var m := ingombro(vec, Vector3(3, 0, 2.6))
	_pozza(o, r, Vector2(m.x, m.z) * 0.43, Color(0.035, 0.07, 0.07), Color(0.11, 0.095, 0.065), 12)
	var w := minf(m.x, m.z) * 0.5
	for i in r.randi_range(1, 3):
		_ninfea(o, r, giro(r.randf() * TAU, w * r.randf_range(0.1, 0.55), 0.05), r.randf_range(0.18, 0.32), i == 0 and r.randf() < 0.4)
	var n1 := o.v.size()
	o.parte("erba")
	for i in 3:
		var a := r.randf() * TAU
		ciuffo(o, r, Vector3(cos(a) * m.x * 0.47, 0, sin(a) * m.z * 0.47), 5, r.randf_range(0.35, 0.6), Color(0.2, 0.24, 0.1), 0.5)
	o.parte("sasso")
	var a2 := r.randf() * TAU
	roccia(o, Vector3(cos(a2) * m.x * 0.46, 0.05, sin(a2) * m.z * 0.46), Vector3(0.24, 0.16, 0.2), Color(0.2, 0.2, 0.19), 6, 3, 6)
	o.segna_disegno(n1)


static func _stagno(o: W3DBuilder, r: RandomNumberGenerator, _c: Array, _l: Array, vec: Dictionary) -> void:
	var acqua := Color(0.04, 0.085, 0.075)
	_pozza(o, r, Vector2(2.9, 2.35), acqua, Color(0.1, 0.095, 0.06), 22)
	if int(vec.get("n", 0)) != 2:
		annegato(o, r, Vector3(-0.5 + sp(r, 0.4), 0.04, -0.55 + sp(r, 0.3)), 0.44, acqua)
	for i in 8:
		_ninfea(o, r, giro(0.6 + r.randf() * 2.6, r.randf_range(0.5, 1.9), 0.05), r.randf_range(0.2, 0.4), i % 3 == 0)
	var n1 := o.v.size()
	o.parte("canne")
	for q in 4:      # le canne crescono a macchie, non in fila
		var a := TAU * q / 4.0 + r.randf()
		var c := Vector3(cos(a) * 3.0, 0, sin(a) * 2.45)
		_lame(o, r, c, 8, r.randf_range(0.9, 1.4), Color(0.22, 0.27, 0.11))
		for z in 2:
			_canna(o, r, c + giro(r.randf() * TAU, 0.25), r.randf_range(1.1, 1.7))
	for i in 5:
		var a := r.randf() * TAU
		var s := r.randf_range(0.2, 0.42)
		o.parte("sasso")
		roccia(o, Vector3(cos(a) * 3.1, 0.05, sin(a) * 2.5), Vector3(s, s * 0.6, s * 0.8), Color(0.2, 0.2, 0.19), 6, 3, 7)
	o.parte("tronco")      # un tronco marcio affonda nell'acqua
	o.tubo([Vector3(-1.7, 0.18, -1.9), Vector3(-1.0, 0.16, -1.1), Vector3(-0.4, -0.02, -0.5)], [0.17, 0.14, 0.1], 6, Color(0.14, 0.11, 0.08), 0.12)
	o.segna_disegno(n1)


static func _cipresso(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, vec: Dictionary) -> void:
	var h: float = ingombro(vec, Vector3(1.8, r.randf_range(5.8, 8.5), 1.8)).y
	var col := Color(0.04, 0.12, 0.065).lerp(Color(0.07, 0.17, 0.09), r.randf())
	var bend := Vector3(sp(r, 0.3), 0, sp(r, 0.3))
	o.parte("tronco")
	o.tubo([Vector3.ZERO, Vector3(sp(r, 0.05), 0.5, 0), Vector3(0, 1.2, 0)], [0.26, 0.17, 0.14], 6, Color(0.17, 0.11, 0.08), 0.12)
	o.parte("chioma")
	var su := func(u: float) -> Vector3: return Vector3(0, 0.45 + (h - 0.45) * u, 0) + bend * u * u * 1.6
	o.tubo([su.call(0.0), su.call(0.1), su.call(0.3), su.call(0.55), su.call(0.8), su.call(1.0)], [0.42, 0.78, 0.86, 0.68, 0.36, 0.0], 8, k(col, 0.85), 0.1, true, 0.2)
	for i in 6:      # fiamme di foglie che salgono strette al fusto
		var a := TAU * i / 6.0 + sp(r, 0.3)
		var u := r.randf_range(0.04, 0.42)
		var g := r.randf_range(0.32, 0.45)
		var rr := lerpf(0.72, 0.5, u * 2.0)
		o.parte("fiamma")
		o.tubo([(su.call(u) as Vector3) + giro(a, rr * 0.75), (su.call(u + g * 0.4) as Vector3) + giro(a, rr * 0.9), (su.call(u + g) as Vector3) + giro(a, rr * 0.35)], [0.12, 0.34, 0.0], 5, k(col, r.randf_range(1.05, 1.5)), 0.1)
	cols.append(["c", Vector2.ZERO, 0.35])
	o.segna_disegno(0)


static func _conifera(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, neve: bool, vec: Dictionary) -> void:
	var h := r.randf_range(0.85, 1.35)
	if not vec.is_empty():
		h = clampf(ingombro(vec, Vector3.ONE).y / 7.0, 0.7, 1.4)
	var lean := Vector3(sp(r, 0.4), 0, sp(r, 0.4))
	o.parte("tronco")
	var corteccia := Color(0.17, 0.11, 0.075)
	o.tubo([Vector3.ZERO, Vector3(0, 0.35 * h, 0), Vector3(0, 1.8 * h, 0) + lean * 0.4, Vector3(0, 3.6 * h, 0) + lean], [0.42 * h, 0.27 * h, 0.22 * h, 0.12 * h], 6, corteccia, 0.12)
	for i in 3:      # rami bassi morti, sotto i palchi
		var a := TAU * i / 3.0 + r.randf()
		var p := Vector3(0, r.randf_range(0.6, 1.0) * h, 0)
		o.tubo([p, p + giro(a, 0.55 * h, 0.02), p + giro(a + 0.3, r.randf_range(0.8, 1.1) * h, -0.22 * h)], [0.06 * h, 0.04 * h, 0.0], 3, k(corteccia, 0.8), 0.1)
	const N := 12
	for i in 6:      # palchi: rami larghi che scendono, il bordo tondo ma non regolare
		var f := float(i) / 5.0
		var rad := lerpf(2.0, 0.55, f) * h
		var y0 := (1.15 + i * 0.93) * h
		var c0 := Vector3(0, y0, 0) + lean * (y0 / (3.6 * h))
		var tip := c0 + Vector3(sp(r, 0.12), lerpf(1.5, 1.35, f) * h, sp(r, 0.12))
		var verde := Color(0.04, 0.13, 0.065).lerp(Color(0.07, 0.19, 0.09), r.randf())
		var sopra := Color(0.78, 0.86, 0.92).lerp(Color(0.62, 0.74, 0.84), r.randf() * 0.7) if neve else k(verde, 1.18)
		var orlo: Array = []
		var mezzo: Array = []
		var fase := r.randf() * TAU
		var fr := r.randf() * TAU
		for q in N:
			var a := fase + TAU * q / N + sp(r, 0.06)
			var giu := q % 2 == 0
			var rr := rad * (1.0 + 0.07 * sin(a * 2.0 + fr)) * (r.randf_range(0.96, 1.05) if giu else r.randf_range(0.88, 0.94))
			orlo.append(c0 + giro(a, rr, -0.2 * h if giu else -0.02 * h))
			mezzo.append(c0 + giro(a, rr * 0.56, 0.38 * h))
		o.parte("palco")
		o._prim(verde, Vector3.ZERO)
		for q in N:
			var q2 := (q + 1) % N
			o.tri(tip, mezzo[q], mezzo[q2], o.shade(sopra, 0.03))
			o.quad(mezzo[q], orlo[q], orlo[q2], mezzo[q2], o.shade(verde if not neve or q % 4 == 3 else sopra, 0.05))
			o.tri(c0 + Vector3(0, 0.12 * h, 0), orlo[q2], orlo[q], k(verde, 0.5))
		o._end()
	cols.append(["c", Vector2.ZERO, 0.5 * h])
	o.segna_disegno(0)


static func _pino(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, vec: Dictionary) -> void:
	_conifera(o, r, cols, false, vec)


static func _abete_innevato(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, vec: Dictionary) -> void:
	_conifera(o, r, cols, true, vec)


static func _albero_bruciato(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	var col := Color(0.055, 0.05, 0.055)
	var lean := Vector3(sp(r, 0.5), 0, sp(r, 0.5))
	o.parte("tronco")
	var f1 := Vector3(0, 0.7, 0) + Vector3(sp(r, 0.12), 0, sp(r, 0.12))
	var f2 := Vector3(0, 1.8, 0) + lean * 0.35
	var f3 := Vector3(0, 2.8, 0) + lean * 0.9
	o.tubo([Vector3.ZERO, Vector3(0, 0.25, 0), f1, f2, f3], [0.52, 0.38, 0.3, 0.24, 0.17], 7, col, 0.14)
	o.parte("schegge")      # la cima spezzata
	for i in 4:
		var a := TAU * i / 4.0 + r.randf() * 0.5
		o.tubo([f3 + giro(a, 0.08, -0.05), f3 + giro(a, 0.13, r.randf_range(0.3, 0.75))], [0.08, 0.0], 3, col, 0.1)
	for q in 5:
		var a := TAU * q / 5.0 + sp(r, 0.5)
		var u := r.randf_range(0.35, 1.0)
		var b := f1.lerp(f3, u)
		var l := r.randf_range(0.7, 1.5)
		var g := b + giro(a, l * 0.55, 0.3)
		var e := g + giro(a + sp(r, 0.8), l * 0.5, r.randf_range(0.35, 0.8))
		o.parte("ramo")
		o.tubo([b, g, e], [0.12, 0.08, 0.0], 4, col, 0.12)
		if q % 2 == 0:
			o.tubo([g, g + giro(a - 0.9, l * 0.4, 0.15)], [0.05, 0.0], 3, col, 0.1)
	o.parte("radici")
	for q in 4:
		var a := TAU * q / 4.0 + r.randf()
		o.tubo([giro(a, 0.25, 0.22), giro(a, 0.6, 0.06), giro(a + 0.3, 0.95, -0.03)], [0.15, 0.09, 0.02], 4, col, 0.1)
	o.parte("braci")      # crepe ancora accese: fessure lunghe nella scorza
	for q in 6:
		var a := r.randf() * TAU
		var y := r.randf_range(0.3, 1.7)
		var c := f1.lerp(f2, clampf((y - 0.7) / 1.1, -0.5, 1.0)) * Vector3(1, 0, 1) + giro(a, lerpf(0.4, 0.28, y / 1.8), y)
		var x := giro(a + PI / 2, 0.035)
		o.quad(c + Vector3(0, -0.2, 0), c + x, c + Vector3(0, 0.22, 0) + x * 0.5, c - x, Color(1.0, 0.4, 0.1, 0.12))
	cols.append(["c", Vector2.ZERO, 0.4])
	o.segna_disegno(0)


static func _mangrovia(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	var bark := Color(0.15, 0.12, 0.085)
	var cima := Vector3(sp(r, 0.35), 3.5, sp(r, 0.35))
	o.parte("radici")
	for q in 7:
		var a := TAU * q / 7.0 + r.randf() * 0.4
		var d := r.randf_range(1.2, 1.8)
		o.tubo([giro(a, 0.12, 1.75), giro(a, d * 0.6, 1.35), giro(a + 0.1, d * 0.92, 0.65), giro(a + 0.12, d, -0.05)], [0.14, 0.11, 0.08, 0.05], 5, k(bark, r.randf_range(0.85, 1.15)), 0.1)
	o.parte("tronco")
	o.tubo([Vector3(0, 1.45, 0), Vector3(sp(r, 0.15), 2.1, sp(r, 0.15)), Vector3(sp(r, 0.2), 2.8, sp(r, 0.2)), cima], [0.3, 0.34, 0.26, 0.2], 6, bark, 0.12)
	var leaf := Color(0.09, 0.21, 0.1).lerp(Color(0.16, 0.28, 0.1), r.randf() * 0.6)
	o.parte("chioma")
	o.chioma(cima + Vector3(0, 0.65, 0), Vector3(1.55, 0.85, 1.55), leaf, 6, 3)
	for q in 2:
		var a := r.randf() * TAU
		o.parte("ramo")
		o.tubo([Vector3(0, 2.6, 0), giro(a, 0.7, 3.1), giro(a, 1.2, 3.6)], [0.16, 0.11, 0.07], 4, bark, 0.1)
		o.parte("chioma")
		o.palla(giro(a, 1.35, 3.8), Vector3(0.8, 0.5, 0.8), k(leaf, 1.15), 7, 4, 0.07)
	o.parte("liane")
	for q in 9:
		var a := TAU * q / 9.0 + sp(r, 0.2)
		var c := cima + giro(a, r.randf_range(1.0, 1.45), 0.35)
		var l := r.randf_range(0.9, 1.9)
		nastro(o, [c, c + Vector3(sp(r, 0.08), -l * 0.55, sp(r, 0.08)), c + Vector3(sp(r, 0.1), -l, sp(r, 0.1))], 0.1, Color(0.3, 0.36, 0.18))
	cols.append(["c", Vector2.ZERO, 0.5])
	o.segna_disegno(0)


# ------------------------------------------------------------------ legno e villaggio
static func _barile(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	var t := Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.FORWARD, sp(r, 0.05)), Vector3.ZERO)
	var legno := Color(0.27, 0.18, 0.11).lerp(Color(0.32, 0.2, 0.12), r.randf())
	const N := 14
	var ys := [0.0, 0.2, 0.5, 0.78, 0.98]
	var rs := [0.36, 0.425, 0.46, 0.425, 0.365]
	o.parte("doghe")
	for s in N:
		var cc := o.shade(k(legno, r.randf_range(0.82, 1.18)), 0.0)
		var a := TAU * s / N
		var b := TAU * (s + 1) / N
		var alto := sp(r, 0.012)
		o._prim(legno, Vector3.UP, false, 1.0)
		for i in 4:
			o.quad(t * giro(a, rs[i], ys[i]), t * giro(b, rs[i], ys[i]), t * giro(b, rs[i + 1], ys[i + 1] + (alto if i == 3 else 0.0)), t * giro(a, rs[i + 1], ys[i + 1] + (alto if i == 3 else 0.0)), cc)
		o.quad(t * giro(a, 0.365, 0.98 + alto), t * giro(b, 0.365, 0.98 + alto), t * giro(b, 0.315, 0.98 + alto), t * giro(a, 0.315, 0.98 + alto), k(cc, 1.25))
		o.quad(t * giro(a, 0.315, 0.98 + alto), t * giro(b, 0.315, 0.98 + alto), t * giro(b, 0.315, 0.91), t * giro(a, 0.315, 0.91), k(cc, 0.6))
		o._end()
	for y: float in [0.14, 0.33, 0.67, 0.86]:
		o.parte("cerchio")
		var rr := 0.47 - 0.42 * (y - 0.5) * (y - 0.5) + 0.004
		o.tubo([t * Vector3(0, y - 0.03, 0), t * Vector3(0, y + 0.03, 0)], [rr, rr], N, FERRO.lerp(Color(0.25, 0.15, 0.1), r.randf() * 0.5), 0.005, false, 0.0)
	o.parte("coperchio")
	for i in 4:
		var x := -0.225 + 0.15 * i
		var z := sqrt(0.31 * 0.31 - x * x)
		asse(o, t * Vector3(x, 0.92, -z), t * Vector3(x, 0.92, z), 0.142, 0.03, k(legno, r.randf_range(0.95, 1.35)), Vector3.UP, 1, 0.03)
	asse(o, t * Vector3(-0.25, 0.95, sp(r, 0.05)), t * Vector3(0.25, 0.95, sp(r, 0.05)), 0.09, 0.03, k(legno, 0.65), Vector3.UP, 1, 0.05)
	cols.append(["c", Vector2.ZERO, 0.45])
	o.segna_disegno(0)


static func _cassa(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, vec: Dictionary) -> void:
	var s := r.randf_range(0.7, 1.1)
	if not cols.is_empty():
		s = float(cols[0][2]) / 0.7
	var t := Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.FORWARD, sp(r, 0.04)), Vector3.ZERO)
	var legno := Color(0.28, 0.2, 0.13)
	var m := s * 0.5
	o.parte("buio")
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, m, 0)), Vector3(s, s, s) * 0.9, k(LEGNO_S, 0.45), 0.0, 8)
	for f in 4:      # quattro fianchi di tre assi
		var b := Basis(Vector3.UP, f * PI / 2)
		o.parte("fianco")
		for i in 3:
			var y := s * (0.17 + 0.33 * i)
			asse(o, t * (b * Vector3(-m, y + sp(r, 0.01), m * 0.95)), t * (b * Vector3(m, y + sp(r, 0.01), m * 0.95)), 0.05, s * 0.3, k(legno, r.randf_range(0.8, 1.2)), t.basis.y, 1, 0.05)
		o.parte("montante")
		asse(o, t * (b * Vector3(m * 0.96, 0, m * 0.96)), t * (b * Vector3(m * 0.96, s * 1.01, m * 0.96)), 0.12 * s, 0.12 * s, k(legno, 0.72), t.basis * (b * Vector3.BACK), 1, 0.05)
		if f % 2 == 0:
			asse(o, t * (b * Vector3(-m * 0.85, s * 0.12, m * 1.02)), t * (b * Vector3(m * 0.85, s * 0.88, m * 1.02)), 0.045, 0.1 * s, k(legno, 0.62), t.basis.y, 1, 0.05)
	o.parte("coperchio")
	for i in 4:
		var z := (i - 1.5) * s * 0.262
		var su := s + 0.03 + (0.05 if i == 3 and r.randf() < 0.6 else 0.0)
		asse(o, t * Vector3(-m * 1.06, su, z), t * Vector3(m * 1.06, s + 0.03, z + sp(r, 0.03)), s * 0.24, 0.05, legno.lightened(0.12 + r.randf() * 0.12), t.basis.y, 2, 0.05)
	o.parte("chiodi")
	for i in 4:
		for e: float in [-0.86, 0.86]:
			o.box(t * Transform3D(Basis.IDENTITY, Vector3(m * e, s + 0.06, (i - 1.5) * s * 0.262)), Vector3(0.035, 0.02, 0.035), FERRO, 0.0, 8)
	if cols.is_empty():
		cols.append(["c", Vector2.ZERO, s * 0.7])
	o.segna_disegno(0)


static func _pagliaio(o: W3DBuilder, r: RandomNumberGenerator, c: Vector3, rr: float, h: float, col: Color) -> void:
	o.parte("paglia")
	var giu := Vector3(sp(r, 0.08), 0, sp(r, 0.08)) * h
	var us := [0.0, 0.12, 0.36, 0.6, 0.8, 0.94, 1.0]
	var ks := [1.13, 1.1, 0.97, 0.75, 0.48, 0.2, 0.0]
	var pp: Array = []
	var ra: Array = []
	for i in us.size():
		pp.append(c + giu * us[i] * us[i] + Vector3(0, h * us[i], 0))
		ra.append(rr * ks[i])
	o.tubo(pp, ra, 11, col, 0.05, true, 0.2)
	for i in 3:      # gonne: gli strati buttati uno sull'altro
		var y: float = h * [0.26, 0.5, 0.74][i]
		var rg: float = rr * [1.1, 0.92, 0.64][i]
		o.parte("strato")
		var n := 13
		var su: Array = []
		var gi: Array = []
		var asse_ := giu * (y / h) * (y / h)
		for q in n:
			var a := TAU * q / n
			su.append(c + asse_ + giro(a, rg * 0.8, y + h * 0.13))
			gi.append(c + asse_ + giro(a, rg * r.randf_range(0.98, 1.06), y - h * r.randf_range(0.02, 0.09)))
		o._prim(col, Vector3.UP)
		for q in n:
			o.quad(gi[q], gi[(q + 1) % n], su[(q + 1) % n], su[q], o.shade(k(col, 1.1), 0.1))
		o._end()
	o.parte("fili")
	for i in 14:
		var a := r.randf() * TAU
		var u := r.randf_range(0.08, 0.85)
		var p := c + giu * u * u + giro(a, rr * lerpf(1.02, 0.45, u * u), h * u)
		nastro(o, [p, p + giro(a + sp(r, 0.5), 0.17, 0.02), p + giro(a + sp(r, 0.7), 0.3, -0.09)], 0.04, k(col, 1.3))
	o.parte("palo")
	o.tubo([c + giu * 0.8 + Vector3(0, h * 0.85, 0), c + giu * 1.3 + Vector3(0, h * 1.17, 0)], [0.05, 0.03], 4, LEGNO_S, 0.1)


static func _fieno(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	_pagliaio(o, r, Vector3.ZERO, 0.98, 1.45, Color(0.36, 0.29, 0.14))
	o.parte("forcone")
	var b := Basis(Vector3.UP, r.randf() * TAU)
	var q := b * Vector3(0.62, 0.62, 0)
	var e := b * Vector3(1.05, 1.75, 0.12)
	o.tubo([q, e], [0.025, 0.022], 4, LEGNO, 0.05)
	cols.append(["c", Vector2.ZERO, 1.0])
	o.segna_disegno(0)


static func _covoni(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, vec: Dictionary) -> void:
	if cols.is_empty():
		for q in 4:
			var c := giro(q * TAU / 4.0 + r.randf() * 0.5, 1.5)
			cols.append(["c", Vector2(c.x, c.z), 0.95])
	for q: Array in cols:
		_pagliaio(o, r, Vector3(q[1].x, 0, q[1].y), 0.86, r.randf_range(1.9, 2.6), Color(0.5, 0.4, 0.18).lerp(Color(0.56, 0.45, 0.2), r.randf()))
	if int(vec.get("n", 0)) % 2 == 0:      # da un covone escono due stivali
		o.parte("stivali")
		var q0: Vector2 = cols[0][1]
		var fuori := Vector3(q0.x, 0, q0.y).normalized()
		var x := fuori.cross(Vector3.UP)
		for e: float in [-1.0, 1.0]:
			var p := Vector3(q0.x, 0.13, q0.y) + fuori * 0.7 + x * e * 0.14
			var t := p + fuori * (0.62 if e > 0 else 0.52)
			o.tubo([p, p.lerp(t, 0.55) + Vector3(0, 0.02, 0), t], [0.1, 0.085, 0.09], 6, Color(0.17, 0.15, 0.17), 0.08)
			o.tubo([t - fuori * 0.05 + Vector3(0, -0.02, 0), t + fuori * 0.04 + x * e * 0.05 + Vector3(0, 0.12, 0), t + fuori * 0.02 + x * e * 0.12 + Vector3(0, 0.27, 0)], [0.1, 0.085, 0.05], 6, Color(0.1, 0.07, 0.055), 0.06)
	o.segna_disegno(0)


static func _legnaia(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	for row in 4:
		for i in 5 - row:
			var rr := r.randf_range(0.125, 0.165)
			var x := (i - (4 - row) * 0.5) * 0.31 + sp(r, 0.02)
			var y := 0.17 + row * 0.262
			o.parte("ceppo")
			tronco(o, Vector3(x, y, -0.72 + sp(r, 0.09)), Vector3(x + sp(r, 0.03), y, 0.72 + sp(r, 0.09)), rr, rr * 0.94, Color(0.2, 0.14, 0.1).lerp(Color(0.26, 0.19, 0.13), r.randf()), 6, 0.02)
	for e: float in [-1.0, 1.0]:
		o.parte("picchetto")
		for z: float in [-0.45, 0.45]:
			o.tubo([Vector3(e * 0.84, 0, z), Vector3(e * 0.78, 0.75 + r.randf() * 0.15, z)], [0.045, 0.035], 4, LEGNO_S, 0.1)
	o.parte("accetta")
	o.tubo([Vector3(0.05, 1.1, 0.1), Vector3(0.45, 1.42, 0.2)], [0.02, 0.022], 4, LEGNO_C, 0.05)
	o.lastra(Transform3D(Basis(Vector3.UP, 0.2), Vector3(0.03, 1.12, 0.1)), [Vector2(-0.06, 0.07), Vector2(-0.12, -0.1), Vector2(0.06, -0.14), Vector2(0.05, 0.03)], 0.03, Color(0.32, 0.33, 0.36))
	cols.append(["c", Vector2.ZERO, 0.9])
	o.segna_disegno(0)


static func ruota(o: W3DBuilder, c: Vector3, rr: float, sp_: float, col: Color, fase := 0.0) -> void:
	# ruota nel piano xy: cerchio di legno, ferro fuori, raggi e mozzo
	const N := 14
	var z := Vector3(0, 0, sp_ * 0.5)
	o._prim(col, Vector3.ZERO)
	for i in N:
		var a := Vector3(cos(TAU * i / N), sin(TAU * i / N), 0)
		var b := Vector3(cos(TAU * (i + 1) / N), sin(TAU * (i + 1) / N), 0)
		var cc := o.shade(col, 0.12)
		o.quad(c + a * rr - z, c + b * rr - z, c + b * rr + z, c + a * rr + z, FERRO)
		for e: float in [-1.0, 1.0]:
			o.quad(c + a * rr + z * e, c + b * rr + z * e, c + b * rr * 0.8 + z * e, c + a * rr * 0.8 + z * e, cc)
		o.quad(c + a * rr * 0.8 - z, c + b * rr * 0.8 - z, c + b * rr * 0.8 + z, c + a * rr * 0.8 + z, k(cc, 0.6))
	o._end()
	for i in 7:
		var a := fase + TAU * i / 7.0
		asse(o, c, c + Vector3(cos(a), sin(a), 0) * rr * 0.82, sp_ * 0.6, rr * 0.11, k(col, 1.1), Vector3(-sin(a), cos(a), 0), 1, 0.05)
	o.tubo([c - z * 1.7, c - z, c + z, c + z * 1.7], [rr * 0.1, rr * 0.18, rr * 0.18, rr * 0.1], 6, k(col, 0.8), 0.03, true, 0.0)
	o.tubo([c + z * 1.7, c - z * 1.7], [rr * 0.1, rr * 0.08], 6, k(col, 0.8), 0.03, true, 0.0)


static func sacco(o: W3DBuilder, r: RandomNumberGenerator, c: Vector3, s: float, col: Color) -> void:
	var l := Vector3(sp(r, 0.2), 0, sp(r, 0.2)) * s
	o.tubo([c, c + Vector3(0, s * 0.2, 0), c + l * 0.4 + Vector3(0, s * 0.6, 0), c + l + Vector3(0, s * 0.95, 0), c + l + Vector3(0, s * 1.08, 0), c + l * 1.3 + Vector3(0, s * 1.3, 0)], [s * 0.42, s * 0.55, s * 0.5, s * 0.2, s * 0.11, s * 0.24], 8, col, 0.07)
	legatura(o, c + l + Vector3(0, s * 1.08, 0), Vector3.UP, s * 0.13, 1)


static func _carro(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	var col := Color(0.23, 0.16, 0.105)
	o.parte("pianale")
	for i in 5:
		asse(o, Vector3(-1.15 + sp(r, 0.05), 0.68, (i - 2) * 0.25), Vector3(1.12 + sp(r, 0.05), 0.68, (i - 2) * 0.25), 0.235, 0.06, k(col, r.randf_range(0.85, 1.25)), Vector3.UP, 2, 0.04)
	o.parte("sponde")
	for e: float in [-1.0, 1.0]:
		for j in 2:
			asse(o, Vector3(-1.12, 0.86 + j * 0.2, e * 0.66), Vector3(1.1, 0.86 + j * 0.2 + sp(r, 0.02), e * 0.68), 0.05, 0.15, k(col, r.randf_range(0.85, 1.2)), Vector3.UP, 2, 0.08)
		for x: float in [-1.05, 0.0, 1.02]:
			asse(o, Vector3(x, 0.55, e * 0.72), Vector3(x, 1.2, e * 0.74), 0.08, 0.07, k(col, 0.7), Vector3.BACK, 1, 0.08)
	asse(o, Vector3(1.12, 0.86, -0.62), Vector3(1.12, 0.86, 0.62), 0.05, 0.17, col, Vector3.UP, 1)
	asse(o, Vector3(1.12, 1.06, -0.62), Vector3(1.12, 1.06, 0.62), 0.05, 0.17, k(col, 1.15), Vector3.UP, 1)
	for e: float in [-1.0, 1.0]:
		o.parte("ruota")
		ruota(o, Vector3(-0.15, 0.54, e * 0.86), 0.54, 0.1, Color(0.19, 0.135, 0.09), r.randf())
	o.parte("assale")
	o.tubo([Vector3(-0.15, 0.54, -0.95), Vector3(-0.15, 0.54, 0.95)], [0.055, 0.055], 5, LEGNO_S, 0.04)
	o.parte("stanghe")
	for e: float in [-1.0, 1.0]:
		o.tubo([Vector3(0.7, 0.6, e * 0.5), Vector3(1.7, 0.45, e * 0.44), Vector3(2.7, 0.12, e * 0.36)], [0.06, 0.055, 0.045], 5, k(col, 1.1), 0.06)
	asse(o, Vector3(2.35, 0.27, -0.42), Vector3(2.35, 0.27, 0.42), 0.07, 0.06, k(col, 0.8), Vector3.UP, 1)
	if r.randf() < 0.55:      # il telo gettato sul carico
		o.parte("carico")
		o.palla(Vector3(0.45, 0.95, 0.0), Vector3(0.62, 0.42, 0.58), Color(0.3, 0.14, 0.11), 9, 4, 0.08)
		legatura(o, Vector3(0.45, 1.0, 0.0), Vector3.RIGHT, 0.0, 0)
	else:
		o.parte("sacco")
		sacco(o, r, Vector3(0.55, 0.7, -0.22), 0.52, Color(0.36, 0.3, 0.2))
	for q in 2:
		o.parte("sacco")
		sacco(o, r, Vector3(-0.72 + q * 0.5, 0.7, -0.22 + q * 0.42), r.randf_range(0.46, 0.55), Color(0.36, 0.31, 0.2) * r.randf_range(0.85, 1.1))
	cols.append(["b", Vector2.ZERO, Vector2(1.3, 0.8), 0.0])
	o.segna_disegno(0)


static func _panca(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	var col := Color(0.23, 0.155, 0.11)
	o.parte("seduta")
	for i in 2:
		asse(o, Vector3(-0.92 + sp(r, 0.04), 0.51, (i - 0.5) * 0.25), Vector3(0.92 + sp(r, 0.04), 0.5, (i - 0.5) * 0.25), 0.235, 0.07, k(col, r.randf_range(0.95, 1.35)), Vector3.UP, 3, 0.07)
	o.parte("gambe")
	for x: float in [-0.68, 0.68]:
		asse(o, Vector3(x, 0.45, -0.22), Vector3(x, 0.45, 0.22), 0.09, 0.07, k(col, 0.75), Vector3.UP, 1)
		for e: float in [-1.0, 1.0]:
			asse(o, Vector3(x * 0.98, 0.46, e * 0.13), Vector3(x * 1.08, 0.0, e * 0.26), 0.08, 0.08, k(col, 0.8), Vector3.RIGHT, 1, 0.1)
	o.parte("traversa")
	asse(o, Vector3(-0.72, 0.2, 0), Vector3(0.72, 0.22, 0), 0.05, 0.08, k(col, 0.7), Vector3.UP, 1)
	cols.append(["b", Vector2.ZERO, Vector2(0.95, 0.3), 0.0])
	o.segna_disegno(0)


static func _cartello(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	o.parte("palo")
	o.tubo([Vector3.ZERO, Vector3(sp(r, 0.05), 1.1, sp(r, 0.05)), Vector3(sp(r, 0.07), 2.3, sp(r, 0.07)), Vector3(sp(r, 0.07), 2.42, 0)], [0.105, 0.085, 0.075, 0.02], 6, Color(0.19, 0.13, 0.09), 0.1)
	var quanti := r.randi_range(1, 2)
	for i in quanti:      # frecce di legno inchiodate storte
		var e := 1.0 if i == 0 else -1.0
		var t := Transform3D(Basis(Vector3.UP, i * 0.35) * Basis(Vector3.BACK, sp(r, 0.13)), Vector3(0, 1.93 - i * 0.44, 0.09))
		var legno := k(Color(0.27, 0.185, 0.125), r.randf_range(0.95, 1.25))
		o.parte("freccia")
		o.lastra(t, [Vector2(-0.22 * e, -0.17), Vector2(0.78 * e, -0.16), Vector2(1.04 * e, 0.01), Vector2(0.77 * e, 0.18), Vector2(-0.25 * e, 0.16), Vector2(-0.17 * e, 0.0)], 0.06, legno)
		o.parte("segni")
		for f: float in [1.0, -1.0]:      # tacche al posto delle lettere, illeggibili
			for q in 4:
				o.box(t * Transform3D(Basis(Vector3.BACK, sp(r, 0.25)), Vector3((0.1 + q * 0.16) * e, sp(r, 0.02), 0.034 * f)), Vector3(0.09, 0.03 + 0.05 * (q % 2), 0.012), k(LEGNO_S, 0.6), 0.0, 8)
		o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0.035)), Vector3(0.04, 0.04, 0.03), FERRO, 0.0, 8)
	o.parte("sassi")
	for i in 3:
		roccia(o, giro(TAU * i / 3.0 + r.randf(), 0.16, 0.03), Vector3(0.13, 0.11, 0.12), PIETRA, 5, 3, 6)
	cols.append(["c", Vector2.ZERO, 0.3])
	o.segna_disegno(0)


static func _spaventapasseri(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	var t := Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, sp(r, 0.1)), Vector3.ZERO)
	var veste := Color(0.24, 0.16, 0.12).lerp(Color(0.2, 0.2, 0.17), r.randf())
	o.parte("palo")
	o.tubo([t * Vector3.ZERO, t * Vector3(0.03, 1.0, 0), t * Vector3(0, 2.0, 0)], [0.07, 0.06, 0.05], 5, LEGNO_S, 0.1)
	var sx := t * Vector3(-0.84, 1.5 + sp(r, 0.1), 0.03)
	var dx := t * Vector3(0.84, 1.5 + sp(r, 0.1), 0.03)
	var sp0 := t * Vector3(0, 1.62, 0)
	o.tubo([sx, sp0, dx], [0.035, 0.05, 0.035], 4, LEGNO_S, 0.1)
	o.parte("veste")      # sacco che cade a pieghe dalle spalle, con l'orlo a brandelli
	const N := 12
	var giri: Array = []
	for i in 4:
		var g: Array = []
		for q in N:
			var a := TAU * q / N
			var orlo := (0.16 * r.randf() if q % 2 == 0 else -0.05) if i == 0 else 0.0
			var pg := 1.0 + (0.14 if q % 2 == 0 else -0.1) * (1.0 - i / 3.0)
			g.append(t * Vector3(cos(a) * [0.42, 0.33, 0.3, 0.1][i] * pg, [0.72, 1.15, 1.52, 1.7][i] + orlo, sin(a) * [0.32, 0.23, 0.19, 0.09][i] * pg))
		giri.append(g)
	o._prim(veste, Vector3.UP)
	for i in 3:
		for q in N:
			o.quad(giri[i][q], giri[i][(q + 1) % N], giri[i + 1][(q + 1) % N], giri[i + 1][q], o.shade(k(veste, 0.9 + 0.2 * (q % 2)), 0.03))
	o._end()
	for e: Vector3 in [sx, dx]:      # maniche larghe e mani di paglia
		o.parte("manica")
		var d := (e - sp0).normalized()
		o.tubo([sp0 + d * 0.1, sp0 + d * 0.45 + Vector3(0, -0.04, 0), e - d * 0.12 + Vector3(0, -0.07, 0)], [0.14, 0.125, 0.15], 7, k(veste, 1.1), 0.1, false)
		o.parte("paglia")
		for i in 6:
			nastro(o, [e - d * 0.16, e + d * 0.06 + Vector3(sp(r, 0.05), sp(r, 0.06), sp(r, 0.05)), e + d * r.randf_range(0.14, 0.24) + Vector3(sp(r, 0.1), -0.1 * r.randf(), sp(r, 0.1))], 0.035, k(PAGLIA, 1.25))
	o.parte("testa")
	var c := t * Vector3(sp(r, 0.05), 2.0, 0.04)
	o.palla(c, Vector3(0.21, 0.24, 0.2), Color(0.43, 0.37, 0.26), 8, 5, 0.05)
	legatura(o, t * Vector3(0, 1.78, 0.01), t.basis.y, 0.09, 1)
	o.parte("faccia")
	for e: float in [-1.0, 1.0]:
		for q: float in [-0.8, 0.8]:
			o.box(Transform3D(t.basis * Basis(Vector3.BACK, q), c + t.basis * Vector3(e * 0.085, 0.04, 0.185)), Vector3(0.09, 0.02, 0.03), NERO, 0.0, 8)
	for i in 5:
		o.box(Transform3D(t.basis * Basis(Vector3.BACK, 0.3 * (1 if i % 2 == 0 else -1)), c + t.basis * Vector3(-0.1 + 0.05 * i, -0.09 - 0.015 * (2 - absi(i - 2)), 0.175)), Vector3(0.016, 0.06, 0.03), NERO, 0.0, 8)
	o.parte("cappello")
	var h := Transform3D(t.basis * Basis(Vector3.BACK, sp(r, 0.25)) * Basis(Vector3.RIGHT, -0.12), c + Vector3(0, 0.13, 0))
	var cap := Color(0.17, 0.125, 0.09)
	o.tubo([h * Vector3(0, -0.01, 0), h * Vector3(0, 0.03, 0), h * Vector3(0, 0.05, 0), h * Vector3(0, 0.2, -0.02), h * Vector3(0.05, 0.38, -0.08)], [0.38, 0.36, 0.2, 0.15, 0.02], 9, cap, 0.08)
	cols.append(["c", Vector2.ZERO, 0.4])
	o.segna_disegno(0)


static func _pozzo(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	var st := Color(0.27, 0.265, 0.28)
	for j in 3:      # tre corsi di pietre sfalsate
		for i in 11:
			var a := TAU * (i + 0.5 * (j % 2)) / 11.0
			o.parte("pietra")
			mattone(o, Transform3D(Basis(Vector3.UP, -a + sp(r, 0.05)), giro(a, 0.95 + sp(r, 0.02), j * 0.27)), Vector3(0.34 + sp(r, 0.03), 0.265, 0.5), k(st, r.randf_range(0.8, 1.2)))
	o.parte("acqua")
	o.cyl(Transform3D(Basis.IDENTITY, Vector3(0, 0.42, 0)), 0.84, 0.84, 0.02, 10, Color(0.02, 0.03, 0.05), 0.0)
	muschio(o, giro(r.randf() * TAU, 1.05, 0.12), Vector3(0.32, 0.12, 0.25))
	for sx: float in [-1.0, 1.0]:
		o.parte("montante")
		asse(o, Vector3(sx * 1.02, 0, 0), Vector3(sx * 1.0, 2.62, 0), 0.15, 0.15, LEGNO_S.lerp(LEGNO, 0.5), Vector3.BACK, 3, 0.1)
		asse(o, Vector3(sx * 1.0, 2.05, 0), Vector3(sx * 0.98, 2.62, 0.42), 0.08, 0.08, LEGNO_S, Vector3.RIGHT, 1)
		asse(o, Vector3(sx * 1.0, 2.05, 0), Vector3(sx * 0.98, 2.62, -0.42), 0.08, 0.08, LEGNO_S, Vector3.RIGHT, 1)
	o.parte("argano")
	o.tubo([Vector3(-1.1, 1.75, 0), Vector3(1.28, 1.75, 0)], [0.075, 0.075], 7, LEGNO, 0.05)
	legatura(o, Vector3(0.05, 1.75, 0), Vector3.RIGHT, 0.095, 5)
	o.tubo([Vector3(1.28, 1.75, 0), Vector3(1.3, 1.5, 0.12), Vector3(1.45, 1.48, 0.13)], [0.03, 0.03, 0.025], 4, FERRO, 0.02)
	o.parte("corda")
	o.tubo([Vector3(0.1, 1.72, 0.09), Vector3(0.1, 1.02, 0.09)], [0.018, 0.018], 3, CORDA, 0.0)
	o.parte("secchio")
	_secchiello(o, Vector3(0.1, 0.72, 0.09), 0.17, 0.26)
	for sg: float in [-1.0, 1.0]:      # tetto di scandole, qualcuna storta e una mancante
		for j in 3:
			for i in 7:
				if j == 1 and i == 5 and sg > 0:
					continue
				var y := 3.28 - j * 0.23
				var z := sg * (0.06 + j * 0.36)
				o.parte("scandola")
				asse(o, Vector3((i - 3) * 0.4 + sp(r, 0.02), y, z), Vector3((i - 3) * 0.4 + sp(r, 0.03), y - 0.3, z + sg * 0.46), 0.39, 0.045, k(Color(0.2, 0.135, 0.1), r.randf_range(0.8, 1.3)), Vector3.UP, 1, 0.06)
	o.parte("colmo")
	o.tubo([Vector3(-1.45, 3.32, 0), Vector3(0, 3.28, 0), Vector3(1.45, 3.32, 0)], [0.07, 0.075, 0.07], 5, Color(0.14, 0.1, 0.08), 0.08)
	o.parte("secchio")
	_secchiello(o, Vector3(1.5, 0, 1.0), 0.2, 0.32)
	cols.append(["c", Vector2.ZERO, 1.25])
	o.segna_disegno(0)


static func _secchiello(o: W3DBuilder, c: Vector3, rr: float, h: float) -> void:
	var col := Color(0.3, 0.21, 0.13)
	o.tubo([c, c + Vector3(0, h, 0)], [rr * 0.78, rr], 9, col, 0.02, false, 0.0)
	o.tubo([c + Vector3(0, h, 0), c + Vector3(0, h * 0.55, 0)], [rr * 0.86, rr * 0.8], 9, k(col, 0.35), 0.0, true, 0.0)
	for y: float in [0.2, 0.75]:
		o.tubo([c + Vector3(0, h * y - 0.015, 0), c + Vector3(0, h * y + 0.02, 0)], [rr * lerpf(0.8, 1.02, y), rr * lerpf(0.82, 1.04, y)], 9, FERRO, 0.0, false, 0.0)
	o.tubo([c + Vector3(-rr, h * 0.95, 0), c + Vector3(-rr * 0.6, h * 1.5, 0), c + Vector3(rr * 0.6, h * 1.5, 0), c + Vector3(rr, h * 0.95, 0)], [0.012, 0.012, 0.012, 0.012], 3, FERRO, 0.0, false)


static func _forca(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	var col := Color(0.2, 0.14, 0.1)
	o.parte("palco")
	for i in 9:
		asse(o, Vector3(-1.48 + i * 0.37, 0.52, -1.18 + sp(r, 0.05)), Vector3(-1.48 + i * 0.37, 0.52, 1.18 + sp(r, 0.05)), 0.345, 0.08, k(col, r.randf_range(0.8, 1.35)), Vector3.UP, 2, 0.04)
	for z: float in [-0.95, 0.95]:
		asse(o, Vector3(-1.6, 0.42, z), Vector3(1.6, 0.42, z), 0.14, 0.13, k(col, 0.65), Vector3.UP, 1)
	for x: float in [-1.45, 0.0, 1.45]:
		for z: float in [-0.95, 0.95]:
			asse(o, Vector3(x, 0, z), Vector3(x, 0.4, z), 0.16, 0.16, k(col, 0.7), Vector3.BACK, 1)
	o.parte("buio")
	o.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0)), Vector3(2.7, 0.36, 1.7), NERO, 0.0, 8)
	o.parte("gradini")
	for i in 2:
		asse(o, Vector3(1.78 + i * 0.26, 0.36 - i * 0.18, -0.45), Vector3(1.78 + i * 0.26, 0.36 - i * 0.18, 0.45), 0.27, 0.07, k(col, 1.1), Vector3.UP, 1)
	o.parte("palo")
	asse(o, Vector3(-1.2, 0.5, 0), Vector3(-1.2, 4.2, 0), 0.27, 0.27, LEGNO_S.lerp(LEGNO, 0.35), Vector3.BACK, 3, 0.06)
	o.parte("braccio")
	asse(o, Vector3(-1.45, 4.08, 0), Vector3(1.2, 4.02, 0), 0.23, 0.25, LEGNO_S.lerp(LEGNO, 0.35), Vector3.UP, 3, 0.05)
	o.parte("saetta")
	asse(o, Vector3(-1.15, 3.1, 0), Vector3(-0.25, 4.0, 0), 0.15, 0.16, LEGNO_S, Vector3.UP, 1)
	legatura(o, Vector3(0.7, 4.04, 0), Vector3.RIGHT, 0.17, 3)
	o.parte("corda")
	o.tubo([Vector3(0.7, 3.95, 0), Vector3(0.72, 3.05, 0)], [0.024, 0.024], 4, CORDA, 0.0)
	# l'impiccato: un fagotto avvolto in un lenzuolo legato, coi piedi che pendono
	var s := Color(0.27, 0.235, 0.205)
	var c := Vector3(0.72, 0, 0)
	o.parte("impiccato")
	o.tubo([c + Vector3(0, 3.06, 0), c + Vector3(0.03, 2.96, 0), c + Vector3(0.07, 2.8, 0.03), c + Vector3(0.02, 2.66, 0)], [0.05, 0.13, 0.14, 0.07], 7, k(s, 1.15), 0.05)
	o.tubo([c + Vector3(0, 2.68, 0), c + Vector3(0, 2.52, 0), c + Vector3(0, 2.15, 0), c + Vector3(0, 1.75, 0), c + Vector3(0, 1.42, 0)], [0.08, 0.235, 0.21, 0.17, 0.11], 8, s, 0.07)
	for y: float in [2.35, 1.98, 1.62]:
		legatura(o, c + Vector3(0, y, 0), Vector3.UP, 0.21 - (2.35 - y) * 0.06, 1, k(CORDA, 0.8))
	for e: float in [-1.0, 1.0]:
		o.tubo([c + Vector3(e * 0.05, 1.45, 0), c + Vector3(e * 0.06, 1.33, 0.02), c + Vector3(e * 0.07, 1.22, 0.1)], [0.05, 0.045, 0.025], 5, Color(0.36, 0.33, 0.28), 0.05)
	cols.append(["b", Vector2.ZERO, Vector2(1.7, 1.3), 0.0])
	o.segna_disegno(0)


static func _pira(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array, _v: Dictionary) -> void:
	var buco := r.randi_range(0, 8)      # il cerchio di sassi ha un varco: qualcuno ci e' passato
	for i in 9:
		if i == buco:
			continue
		var a := TAU * i / 9.0 + sp(r, 0.16)
		o.parte("sasso")
		roccia(o, giro(a, r.randf_range(0.72, 0.86), 0.05), Vector3(0.17, 0.12, 0.15) * r.randf_range(0.7, 1.35), Color(0.17, 0.165, 0.17), 5, 3, 6)
	# il letto di cenere, scuro: dall'alto non deve sembrare un sole
	o.parte("cenere")
	o.cyl(Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)), 0.68, 0.56, 0.05, 11, Color(0.085, 0.075, 0.075), 0.2)
	# catasta crollata: ceppi di traverso, uno sull'altro, tutti piu' o meno nello stesso verso
	var verso := r.randf() * TAU
	for i in 6:
		var a := verso + (sp(r, 0.35) if i % 2 == 0 else PI * 0.42 + sp(r, 0.3))
		var d := Vector3(cos(a), 0.0, sin(a))
		var lato := Vector3(-d.z, 0.0, d.x) * (sp(r, 0.24))
		var h := 0.1 + 0.12 * i
		var l := r.randf_range(0.36, 0.62)
		var b := lato - d * l + Vector3(0, h, 0)
		var e := lato + d * l * r.randf_range(0.7, 1.0) + Vector3(0, h + sp(r, 0.14), 0)
		var m := b.lerp(e, 0.45)
		o.parte("ceppo")
		o.tubo([b, m], [0.1, 0.09], 6, Color(0.17, 0.115, 0.08), 0.1, true, 0.0)
		o.tubo([m, e], [0.092, 0.05], 6, Color(0.055, 0.045, 0.045), 0.1, true, 0.0)
	# un ceppo ancora in piedi, storto
	o.parte("ceppo")
	o.tubo([giro(verso, 0.34, 0.05), giro(verso + 0.5, 0.2, 0.6), giro(verso + 1.2, 0.12, 1.15)], [0.09, 0.075, 0.03], 6, Color(0.07, 0.055, 0.05), 0.1, true, 0.0)
	o.parte("brace")
	for i in 7:
		var s := r.randf_range(0.06, 0.13)
		o.palla(giro(r.randf() * TAU, r.randf_range(0.05, 0.34), 0.07 + r.randf() * 0.2), Vector3(s, s * 0.7, s), Color(0.95, 0.3, 0.05, 0.1) if i % 3 != 0 else Color(0.1, 0.075, 0.07), 5, 3, 0.1)
	lamps.append(Vector4(0, 1.0, 0, 1.9))
	cols.append(["c", Vector2.ZERO, 0.9])
	o.segna_disegno(0)


static func _palo_recinto(o: W3DBuilder, r: RandomNumberGenerator, _c: Array, _l: Array, vec: Dictionary) -> void:
	var h: float = ingombro(vec, Vector3(0, r.randf_range(1.2, 1.8), 0)).y
	h = minf(h, 1.9)
	var lean := Vector3(sp(r, 0.12), 0, sp(r, 0.12))
	var col := Color(0.29, 0.2, 0.15).lerp(Color(0.24, 0.18, 0.14), r.randf())
	o.parte("palo")
	o.tubo([Vector3.ZERO, Vector3(0, h * 0.5, 0) + lean * 0.5, Vector3(0, h * 0.86, 0) + lean * 0.9], [0.125, 0.105, 0.09], 6, col, 0.08)
	o.tubo([Vector3(0, h * 0.86, 0) + lean * 0.9, Vector3(0, h, 0) + lean], [0.088, 0.012], 6, k(LEGNO_C, 0.85), 0.08)      # la punta fatta con l'accetta
	o.parte("corda")
	for y: float in [0.5, 0.95]:
		if y < h * 0.8:
			var c := Vector3(0, y, 0) + lean * (y / h)
			o.tubo([c - Vector3(0, 0.05, 0), c - Vector3(0, 0.03, 0), c + Vector3(0, 0.03, 0), c + Vector3(0, 0.05, 0)], [0.11, 0.135, 0.135, 0.11], 8, CORDA, 0.02, false, 0.0)
	if int(vec.get("n", 0)) == 2:      # il teschio di un corvo inchiodato
		teschietto(o, Vector3(0, h * 0.72, 0) + lean * 0.72 + Vector3(0, 0, 0.13), Basis(Vector3.RIGHT, 0.5), 0.3)
	o.segna_disegno(0)


static func _assi_recinto(o: W3DBuilder, r: RandomNumberGenerator, _c: Array, _l: Array, vec: Dictionary) -> void:
	var tutte: float = ingombro(vec, Vector3(0, 0.6, 0)).y
	for q in 2:
		if tutte < 0.4 and q == 1:      # la variante a cui manca un'asse
			continue
		var y := 0.5 + q * 0.45
		o.parte("asse")
		asse(o, Vector3(-0.86, y + sp(r, 0.05), 0.02), Vector3(0.86, y + sp(r, 0.05), 0.02), 0.055, 0.135, k(Color(0.3, 0.21, 0.155), r.randf_range(0.85, 1.2)), Vector3.UP, 3, 0.16)
	o.segna_disegno(0)


# ------------------------------------------------------------------ cimitero
static func _erba_tomba(o: W3DBuilder, r: RandomNumberGenerator, w: float, d: float) -> void:
	o.parte("erba")
	for i in 3:
		ciuffo(o, r, Vector3(sp(r, w), 0, (d if i % 2 == 0 else -d)), 4, r.randf_range(0.2, 0.36), Color(0.17, 0.19, 0.1), 0.6)


static func _stele(o: W3DBuilder, r: RandomNumberGenerator, t: Transform3D, ct: Array, sp_: float, col: Color) -> void:
	# lastra con lo spigolo smussato davanti e dietro
	var cen := Vector2.ZERO
	for q: Vector2 in ct:
		cen += q / ct.size()
	var n := ct.size()
	var g: Array = []
	for z: Array in [[-0.5, 0.9], [-0.32, 1.0], [0.32, 1.0], [0.5, 0.9]]:
		var riga: Array = []
		for q: Vector2 in ct:
			var p := cen + (q - cen) * float(z[1])
			p.y = maxf(p.y, 0.0) if q.y > 0.01 else 0.0
			riga.append(t * Vector3(p.x, p.y, float(z[0]) * sp_))
		g.append(riga)
	o._prim(col, t.basis.y, true, 1.0)
	for i in 3:
		for q in n:
			o.quad(g[i][q], g[i][(q + 1) % n], g[i + 1][(q + 1) % n], g[i + 1][q], o.shade(k(col, 0.9 if i == 1 else 1.18), 0.03))
	for e: Array in [[0, -0.5], [3, 0.5]]:
		var c := t * Vector3(cen.x, cen.y, float(e[1]) * sp_)
		for q in n:
			o.tri(c, g[e[0]][q], g[e[0]][(q + 1) % n], o.shade(col, 0.0))
	o._end()


static func _incisa(o: W3DBuilder, r: RandomNumberGenerator, t: Transform3D, h: float, w: float, z: float, col: Color) -> void:
	o.parte("incisioni")
	var s := k(col, 0.42)
	for f: float in [-1.0, 1.0]:      # davanti e dietro: si legge da qualunque parte la giri il mondo
		if r.randf() < 0.55:      # croce
			o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, h * 0.72, z * f)), Vector3(0.055, h * 0.2, 0.02), s, 0.0, 8)
			o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, h * 0.75, z * f)), Vector3(w * 0.26, 0.05, 0.02), s, 0.0, 8)
		else:      # teschietto
			o.palla(t * Vector3(0, h * 0.73, z * f), Vector3(0.12, 0.12, 0.025), k(col, 1.3), 7, 4, 0.02)
			for e: float in [-1.0, 1.0]:
				o.box(t * Transform3D(Basis.IDENTITY, Vector3(e * 0.045, h * 0.735, (z + 0.02) * f)), Vector3(0.045, 0.05, 0.02), NERO, 0.0, 8)
		for i in 3:
			o.box(t * Transform3D(Basis(Vector3.BACK, sp(r, 0.05)), Vector3(sp(r, 0.04), h * (0.5 - 0.1 * i), z * f)), Vector3(w * r.randf_range(0.35, 0.6), 0.035, 0.02), s, 0.0, 8)


static func _lapide(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, vec: Dictionary) -> void:
	var m := ingombro(vec, Vector3(1.35, r.randf_range(1.5, 2.3), 0.6))
	var h := m.y
	var w := clampf(m.x / 1.25, 0.9, 1.3)
	var st := Color(0.30, 0.30, 0.32)
	var t := Transform3D(Basis(Vector3.BACK, sp(r, 0.05)) * Basis(Vector3.RIGHT, sp(r, 0.05)), Vector3(0, 0.1, 0))
	var ct: Array = [Vector2(-w * 0.46, 0), Vector2(w * 0.46, 0)]
	match r.randi() % 3:
		0:      # tonda
			for q in 8:
				var a := PI * q / 7.0
				ct.append(Vector2(cos(a) * w * 0.5, h - 0.1 - w * 0.5 + sin(a) * w * 0.5))
		1:      # con le spalle
			var y := h - 0.1 - w * 0.36
			ct.append_array([Vector2(w * 0.5, y - 0.08), Vector2(w * 0.5, y), Vector2(w * 0.35, y + 0.03)])
			for q in 6:
				var a := PI * q / 5.0
				ct.append(Vector2(cos(a) * w * 0.33, y + 0.05 + sin(a) * w * 0.32))
			ct.append_array([Vector2(-w * 0.35, y + 0.03), Vector2(-w * 0.5, y), Vector2(-w * 0.5, y - 0.08)])
		_:      # ogivale
			var y := h - 0.1 - w * 0.62
			ct.append_array([Vector2(w * 0.5, y), Vector2(w * 0.46, y + w * 0.25), Vector2(w * 0.28, y + w * 0.47), Vector2(0, y + w * 0.62), Vector2(-w * 0.28, y + w * 0.47), Vector2(-w * 0.46, y + w * 0.25), Vector2(-w * 0.5, y)])
	var i_sc := r.randi_range(3, ct.size() - 2)      # uno spigolo sbeccato
	ct[i_sc] = (ct[i_sc] as Vector2).lerp(Vector2(0, h * 0.5), 0.12)
	o.parte("lastra")
	_stele(o, r, t, ct, 0.26, st)
	_incisa(o, r, t, h, w, 0.135, st)
	o.parte("base")
	concio(o, Transform3D(Basis(Vector3.UP, sp(r, 0.05)), Vector3.ZERO), Vector3(w * 1.25, 0.18, 0.62), k(st, 0.8))
	muschio(o, Vector3(w * 0.35 * (1 if r.randf() < 0.5 else -1), 0.16, 0.12), Vector3(0.24, 0.12, 0.16))
	_erba_tomba(o, r, w * 0.7, 0.36)
	cols.append(["c", Vector2.ZERO, 0.6])
	o.segna_disegno(0)


static func _croce(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, vec: Dictionary) -> void:
	var st := Color(0.31, 0.31, 0.335)
	var h: float = ingombro(vec, Vector3(1, r.randf_range(2.0, 3.0), 1)).y
	var y := h * 0.72
	o.parte("base")
	concio(o, Transform3D(Basis(Vector3.UP, sp(r, 0.1)), Vector3.ZERO), Vector3(0.95, 0.18, 0.95), k(st, 0.75))
	concio(o, Transform3D(Basis(Vector3.UP, sp(r, 0.1)), Vector3(0, 0.17, 0)), Vector3(0.68, 0.2, 0.68), k(st, 0.88))
	if r.randf() < 0.4:      # di legno, legata con la corda
		var c := Color(0.27, 0.19, 0.14)
		o.parte("fusto")
		asse(o, Vector3(0, 0.25, 0), Vector3(sp(r, 0.08), h, 0), 0.2, 0.17, c, Vector3.BACK, 3, 0.1)
		o.parte("braccio")
		asse(o, Vector3(-0.68, y + sp(r, 0.07), 0.07), Vector3(0.68, y + sp(r, 0.07), 0.07), 0.13, 0.19, k(c, 1.12), Vector3.UP, 2, 0.1)
		o.parte("corda")
		for e: float in [-0.75, 0.75]:
			var d := Vector3(sin(e), cos(e), 0)
			o.tubo([Vector3(0, y, 0.15) - d * 0.17, Vector3(0, y, 0.18), Vector3(0, y, 0.15) + d * 0.17], [0.03, 0.034, 0.03], 4, CORDA, 0.05)
	else:      # di pietra, col cerchio celtico
		var bas := Basis(Vector3.BACK, sp(r, 0.05))
		o.parte("fusto")
		strati(o, Transform3D(bas, Vector3(0, 0.36, 0)), [[0.0, rett(o, 0.36, 0.28, 0.2)], [y - 0.75, rett(o, 0.27, 0.23, 0.2)], [h - 0.5, rett(o, 0.3, 0.24, 0.2)], [h - 0.4, rett(o, 0.2, 0.16, 0.2)]], st, k(st, 1.1))
		for e: float in [-1.0, 1.0]:
			o.parte("braccio")
			strati(o, Transform3D(bas * Basis(Vector3.BACK, -e * PI / 2), bas * Vector3(0, y, 0)), [[0.0, rett(o, 0.24, 0.23, 0.2)], [0.58, rett(o, 0.3, 0.24, 0.2)], [0.66, rett(o, 0.2, 0.16, 0.2)]], st, k(st, 1.1))
		o.parte("cerchio")
		const N := 16
		for i in N:
			if i % 4 == 0 and i == 4 and r.randf() < 0.5:
				continue
			var a := bas * Vector3(cos(TAU * i / N), sin(TAU * i / N), 0)
			var b := bas * Vector3(cos(TAU * (i + 1) / N), sin(TAU * (i + 1) / N), 0)
			var c := bas * Vector3(0, y, 0)
			var z := Vector3(0, 0, 0.075)
			for f: float in [-1.0, 1.0]:
				o.quad(c + a * 0.44 + z * f, c + b * 0.44 + z * f, c + b * 0.33 + z * f, c + a * 0.33 + z * f, k(st, 1.05))
			o.quad(c + a * 0.44 - z, c + b * 0.44 - z, c + b * 0.44 + z, c + a * 0.44 + z, k(st, 0.9))
			o.quad(c + a * 0.33 - z, c + b * 0.33 - z, c + b * 0.33 + z, c + a * 0.33 + z, k(st, 0.6))
		muschio(o, Vector3(0.1, 0.4, 0.1), Vector3(0.22, 0.09, 0.2))
	_erba_tomba(o, r, 0.5, 0.5)
	cols.append(["c", Vector2.ZERO, 0.55])
	o.segna_disegno(0)


static func _obelisco(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, vec: Dictionary) -> void:
	var st := Color(0.31, 0.31, 0.33)
	var h: float = ingombro(vec, Vector3(1, r.randf_range(3.6, 4.8), 1)).y
	var bas := Basis(Vector3.BACK, sp(r, 0.035)) * Basis(Vector3.RIGHT, sp(r, 0.035))
	o.parte("base")
	concio(o, Transform3D.IDENTITY, Vector3(1.25, 0.24, 1.25), k(st, 0.72))
	concio(o, Transform3D(Basis.IDENTITY, Vector3(0, 0.23, 0)), Vector3(0.98, 0.4, 0.98), k(st, 0.88))
	o.parte("fusto")
	var t := Transform3D(bas, Vector3(0, 0.62, 0))
	var l := h - 0.62
	strati(o, t, [[0.0, rett(o, 0.7, 0.7, 0.1)], [0.1, rett(o, 0.62, 0.62, 0.1)], [l * 0.45, rett(o, 0.5, 0.5, 0.1)], [l * 0.86, rett(o, 0.38, 0.38, 0.1)], [l, rett(o, 0.02, 0.02, 0.1, 0.0)]], st)
	o.parte("fascia")
	strati(o, t, [[l * 0.3, rett(o, 0.6, 0.6, 0.1)], [l * 0.34, rett(o, 0.62, 0.62, 0.1)], [l * 0.37, rett(o, 0.56, 0.56, 0.1)]], k(st, 1.2))
	o.parte("incisioni")
	for f in 4:
		var b := bas * Basis(Vector3.UP, f * PI / 2)
		for i in 4:
			var y := l * (0.42 + 0.09 * i)
			o.box(Transform3D(b, t * (Basis(Vector3.UP, f * PI / 2) * Vector3(0, y, lerpf(0.262, 0.215, i / 4.0)))), Vector3([0.2, 0.08, 0.16, 0.05][i], 0.05 + 0.05 * (i % 2), 0.03), k(st, 0.42), 0.0, 8)
	muschio(o, Vector3(0.35, 0.3, 0.42), Vector3(0.28, 0.12, 0.18))
	_erba_tomba(o, r, 0.6, 0.66)
	cols.append(["c", Vector2.ZERO, 0.7])
	o.segna_disegno(0)


static func _sarcofago(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	var st := Color(0.28, 0.28, 0.3)
	o.parte("zoccolo")
	concio(o, Transform3D.IDENTITY, Vector3(1.45, 0.16, 2.65), k(st, 0.75), 0.06)
	o.parte("cassa")
	strati(o, Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 0)), [[0.0, rett(o, 1.28, 2.46, 0.06)], [0.08, rett(o, 1.14, 2.32, 0.06)], [0.52, rett(o, 1.14, 2.32, 0.06)], [0.6, rett(o, 1.28, 2.46, 0.06)], [0.68, rett(o, 1.28, 2.46, 0.06)]], st, NERO)
	o.parte("archetti")      # nicchie scolpite sui fianchi
	for e: float in [-1.0, 1.0]:
		for i in 4:
			o.lastra(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(e * 0.572, 0.27, (i - 1.5) * 0.52)), [Vector2(-0.17, 0), Vector2(0.17, 0), Vector2(0.17, 0.2), Vector2(0.1, 0.32), Vector2(0, 0.37), Vector2(-0.1, 0.32), Vector2(-0.17, 0.2)], 0.03, k(st, 0.5))
	var t := Transform3D(Basis(Vector3.UP, 0.08 + r.randf() * 0.12) * Basis(Vector3.BACK, sp(r, 0.04)), Vector3(0.1 + r.randf() * 0.1, 0.84, 0.05))
	o.parte("coperchio")      # a schiena d'asino, scostato: dentro e' buio
	strati(o, t, [[0.0, rett(o, 1.42, 2.6, 0.06)], [0.1, rett(o, 1.42, 2.6, 0.06)], [0.3, rett(o, 0.34, 2.1, 0.2)]], k(st, 1.12))
	o.parte("croce")
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.31, 0.0)), Vector3(0.12, 0.05, 1.7), k(st, 1.3), 0.0, 8)
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.29, -0.4)), Vector3(0.56, 0.07, 0.12), k(st, 1.3), 0.0, 8)
	muschio(o, Vector3(-0.5, 0.2, 0.9), Vector3(0.24, 0.12, 0.3))
	macerie(o, r, 2, 0.9, 1.4, 0.1, 0.16, st)
	_erba_tomba(o, r, 0.7, 1.4)
	cols.append(["b", Vector2.ZERO, Vector2(0.78, 1.38), 0.0])
	o.segna_disegno(0)


static func _tomba_aperta(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	var n0 := o.v.size()
	o.parte("buca")      # pareti di terra che scendono nel buio
	var w := 0.56
	var d := 1.15
	var su: Array = [Vector3(-w, 0.09, -d), Vector3(w, 0.1, -d * 1.03), Vector3(w * 1.05, 0.08, 0), Vector3(w, 0.09, d), Vector3(-w, 0.1, d * 1.02), Vector3(-w * 1.06, 0.08, 0.1)]
	for i in 6:
		var a: Vector3 = su[i]
		var b: Vector3 = su[(i + 1) % 6]
		var a2 := Vector3(a.x * 0.72, 0.045, a.z * 0.84)
		var b2 := Vector3(b.x * 0.72, 0.045, b.z * 0.84)
		o.quad(a, b, b2, a2, k(TERRA, 0.38 + 0.08 * (i % 2)))
		o.tri(Vector3(0, 0.04, 0), a2, b2, Color(0.012, 0.01, 0.016))
	o.segna_disegno(n0)
	for q in 11:      # la terra buttata tutto attorno, a zolle
		var a := TAU * q / 11.0
		var c := Vector3(cos(a) * 0.98, 0.08, sin(a) * 1.5) + giro(r.randf() * TAU, 0.1)
		if q == 8:
			continue
		var s := r.randf_range(0.17, 0.34)
		o.parte("zolla")
		roccia(o, c, Vector3(s, s * 0.6, s * 1.1), k(TERRA, r.randf_range(0.8, 1.15)), 6, 4, 6)
	o.parte("bara")      # la bara scoperchiata: un'asse in fondo, il coperchio di traverso
	asse(o, Vector3(-0.1, 0.08, -0.8), Vector3(-0.14, 0.1, 0.75), 0.3, 0.05, k(LEGNO, 0.7), Vector3.UP, 1)
	asse(o, Vector3(-0.75, 0.42, 0.1), Vector3(0.62, 0.2, 0.62), 0.36, 0.05, LEGNO, Vector3.UP, 2)
	asse(o, Vector3(-0.68, 0.44, 0.42), Vector3(0.52, 0.24, 0.88), 0.2, 0.05, k(LEGNO, 1.2), Vector3.UP, 1)
	o.parte("pala")
	var m := Vector3(0.95, 0.3, -0.9)
	var e := Vector3(1.2, 1.4, -1.15)
	o.tubo([m, e], [0.024, 0.022], 4, LEGNO_C, 0.05)
	asse(o, e + Vector3(-0.09, 0, 0.05), e + Vector3(0.09, 0, -0.05), 0.035, 0.035, LEGNO_C, Vector3.UP, 1)
	o.lastra(Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, 0.25), m), [Vector2(-0.1, 0.1), Vector2(0.1, 0.1), Vector2(0.11, -0.1), Vector2(0, -0.24), Vector2(-0.11, -0.1)], 0.02, Color(0.3, 0.29, 0.3))
	cols.append(["b", Vector2.ZERO, Vector2(0.6, 1.2), 0.0])
	o.segna_disegno(n0)


static func _tumulo(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array, _v: Dictionary) -> void:
	o.parte("terra")
	o.palla(Vector3(0, 0.05, 0), Vector3(0.8, 0.42, 1.45), Color(0.2, 0.15, 0.11), 12, 6, 0.045)
	for q in 9:
		o.parte("zolla")
		var s := r.randf_range(0.06, 0.13)
		var x := sp(r, 0.5)
		var z := sp(r, 1.0)
		roccia(o, Vector3(x, 0.05 + 0.4 * sqrt(maxf(1.0 - x * x / 0.64 - z * z / 2.1, 0.0)), z), Vector3(s, s * 0.6, s), k(TERRA, r.randf_range(0.85, 1.2)), 5, 3, 6)
	for q in 13:      # contorno di sassi
		var a := TAU * q / 13.0
		if q == 4:
			continue
		o.parte("sasso")
		var s := r.randf_range(0.1, 0.17)
		roccia(o, Vector3(cos(a) * 0.86, 0.05, sin(a) * 1.5), Vector3(s, s * 0.8, s), k(PIETRA, r.randf_range(0.75, 1.05)), 5, 3, 6)
	o.parte("croce")
	var in_su := Vector3(sp(r, 0.2), 1.4, -1.05)
	asse(o, Vector3(0, 0.05, -1.05), in_su, 0.11, 0.07, LEGNO, Vector3.BACK, 2)
	var c := Vector3(0, 0.05, -1.05).lerp(in_su, 0.75)
	asse(o, c + Vector3(-0.36, sp(r, 0.07), 0.05), c + Vector3(0.36, sp(r, 0.07), 0.05), 0.06, 0.1, k(LEGNO, 1.15), Vector3.UP, 1)
	for e: float in [-0.7, 0.7]:
		var d := Vector3(sin(e), cos(e), 0) * 0.1
		o.tubo([c - d + Vector3(0, 0, 0.09), c + d + Vector3(0, 0, 0.09)], [0.02, 0.02], 4, CORDA, 0.0)
	if int(_v.get("n", 0)) % 2 == 0:      # la campanella del sepolto vivo: il filo entra nella terra
		o.parte("campanella")
		var p := Vector3(0.52, 0.0, 0.55)
		o.tubo([p, p + Vector3(0.02, 0.6, 0), p + Vector3(-0.02, 1.0, 0), p + Vector3(-0.16, 1.08, -0.02), p + Vector3(-0.3, 0.98, -0.04)], [0.028, 0.026, 0.022, 0.02, 0.016], 4, FERRO, 0.05)
		var b := p + Vector3(-0.3, 0.9, -0.04)
		o.tubo([b + Vector3(0, 0.08, 0), b + Vector3(0, 0.05, 0), b + Vector3(0, -0.05, 0), b + Vector3(0, -0.13, 0)], [0.02, 0.06, 0.07, 0.115], 8, Color(0.42, 0.31, 0.13), 0.02, false, 0.0)
		o.tubo([b + Vector3(0, -0.1, 0), b + Vector3(-0.03, -0.32, 0.03), Vector3(0.12, 0.4, 0.42)], [0.01, 0.01, 0.01], 3, CORDA, 0.0, false)
	o.parte("erba")
	for i in 4:
		var a := r.randf() * TAU
		ciuffo(o, r, Vector3(cos(a) * 0.8, 0.02, sin(a) * 1.3), 4, r.randf_range(0.2, 0.34), Color(0.17, 0.19, 0.1), 0.6)
	if (not _v.is_empty() and not (_v["lamps"] as Array).is_empty()) or (_v.is_empty() and r.randf() < 0.5):
		o.parte("lume")
		o.tubo([Vector3(0.4, 0.2, -0.7), Vector3(0.4, 0.42, -0.7)], [0.055, 0.045], 6, Color(0.6, 0.55, 0.42), 0.05)
		o.tubo([Vector3(0.4, 0.42, -0.7), Vector3(0.4, 0.48, -0.7), Vector3(0.41, 0.6, -0.7)], [0.012, 0.03, 0.0], 5, Color(0.95, 0.82, 0.55, 0.15), 0.0)
		lamps.append(Vector4(0.4, 0.4, -0.7, 0.45))
	cols.append(["b", Vector2.ZERO, Vector2(0.55, 1.0), 0.0])
	o.segna_disegno(0)


static func _lapide_spezzata(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	var st := Color(0.30, 0.30, 0.32)
	var t := Transform3D(Basis(Vector3.BACK, sp(r, 0.12)) * Basis(Vector3.RIGHT, sp(r, 0.1)), Vector3(0, 0.08, 0))
	o.parte("lastra")
	_stele(o, r, t, [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.52, 0.62 + r.randf() * 0.15), Vector2(0.32, 0.78), Vector2(0.2, 0.66), Vector2(0.02, 0.92), Vector2(-0.14, 0.86), Vector2(-0.3, 1.08 + r.randf() * 0.15), Vector2(-0.52, 1.12)], 0.26, st)
	o.parte("base")
	concio(o, Transform3D.IDENTITY, Vector3(1.3, 0.16, 0.62), k(st, 0.8))
	o.parte("pezzo")      # la meta' di sopra, caduta davanti
	var p := Transform3D(Basis(Vector3.UP, r.randf_range(-0.6, 0.6)) * Basis(Vector3.RIGHT, -1.42), Vector3(sp(r, 0.3), 0.14, 1.15))
	_stele(o, r, p, [Vector2(-0.5, 0.05), Vector2(-0.3, 0.02), Vector2(-0.14, 0.2), Vector2(0.02, 0.12), Vector2(0.2, 0.3), Vector2(0.5, 0.18), Vector2(0.46, 0.45), Vector2(0.28, 0.68), Vector2(0, 0.76), Vector2(-0.28, 0.68), Vector2(-0.46, 0.45)], 0.24, k(st, 0.92))
	macerie(o, r, 4, 0.8, 1.0, 0.07, 0.16, st)
	muschio(o, Vector3(-0.3, 0.16, 0.14), Vector3(0.26, 0.12, 0.16))
	_erba_tomba(o, r, 0.7, 0.4)
	cols.append(["c", Vector2.ZERO, 0.6])
	o.segna_disegno(0)


# ------------------------------------------------------------------ rovine e pietra
static func _muratura(o: W3DBuilder, r: RandomNumberGenerator, c: Vector3, w: float, h: float, col: Color, rotta := true) -> float:
	# pilastro di conci: a corsi alterni uno intero e due mezzi; da' la quota della cima
	var y := 0.0
	var j := 0
	while y < h - 0.1:
		var hh := r.randf_range(0.4, 0.54)
		o.parte("concio")
		if j % 2 == 0:
			concio(o, Transform3D(Basis(Vector3.UP, sp(r, 0.05)), c + Vector3(sp(r, 0.02), y, sp(r, 0.02))), Vector3(w, hh, w), k(col, r.randf_range(0.85, 1.15)), 0.08)
		else:
			for e: float in [-1.0, 1.0]:
				concio(o, Transform3D(Basis(Vector3.UP, sp(r, 0.04)), c + Vector3(e * w * 0.255, y, sp(r, 0.02))), Vector3(w * 0.5, hh, w), k(col, r.randf_range(0.85, 1.15)), 0.08)
		y += hh * 0.985
		j += 1
	if rotta:
		o.parte("cima")
		roccia(o, c + Vector3(sp(r, 0.1), y + 0.05, 0), Vector3(w * 0.42, 0.2, w * 0.4), col, 6, 3, 7)
	return y


static func _edera(o: W3DBuilder, r: RandomNumberGenerator, c: Vector3, h: float, w: float) -> void:
	o.parte("edera")
	for i in 7:
		var s := r.randf_range(0.1, 0.22)
		o.palla(c + Vector3(sp(r, w), h * (1.0 - float(i) / 7.0), sp(r, 0.04)), Vector3(s * 1.2, s, s * 0.55), k(Color(0.1, 0.16, 0.075), r.randf_range(0.8, 1.35)), 5, 3, 0.12)


static func _edicola(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array, _v: Dictionary) -> void:
	o.mat = W3DBuilder.M_ROCK
	var st := Color(0.31, 0.305, 0.325)
	o.parte("gradino")
	concio(o, Transform3D.IDENTITY, Vector3(1.5, 0.2, 1.35), k(st, 0.75), 0.08)
	concio(o, Transform3D(Basis.IDENTITY, Vector3(0, 0.19, -0.05)), Vector3(1.22, 0.24, 1.0), k(st, 0.88), 0.08)
	o.parte("corpo")
	strati(o, Transform3D(Basis.IDENTITY, Vector3(0, 0.42, -0.08)), [[0.0, rett(o, 1.0, 0.72, 0.1)], [0.1, rett(o, 0.9, 0.64, 0.1)], [1.4, rett(o, 0.86, 0.62, 0.1)], [1.5, rett(o, 1.04, 0.8, 0.1)], [1.6, rett(o, 1.04, 0.8, 0.1)]], st)
	o.parte("nicchia")
	var ark: Array = [Vector2(-0.27, 0), Vector2(0.27, 0), Vector2(0.27, 0.52), Vector2(0.2, 0.74), Vector2(0, 0.86), Vector2(-0.2, 0.74), Vector2(-0.27, 0.52)]
	var gr: Array = []
	for q: Vector2 in ark:
		gr.append(q * Vector2(1.25, 1.1) + Vector2(0, -0.04))
	o.lastra(Transform3D(Basis.IDENTITY, Vector3(0, 0.76, 0.235)), gr, 0.07, k(st, 1.2))
	o.lastra(Transform3D(Basis.IDENTITY, Vector3(0, 0.76, 0.27)), ark, 0.02, Color(0.035, 0.03, 0.035))
	o.parte("santo")      # una figuretta incappucciata, consumata
	o.tubo([Vector3(0, 0.77, 0.3), Vector3(0, 1.05, 0.3), Vector3(0, 1.22, 0.3), Vector3(0, 1.3, 0.3), Vector3(0, 1.4, 0.32), Vector3(0, 1.5, 0.29)], [0.13, 0.1, 0.11, 0.06, 0.075, 0.0], 7, k(st, 1.25), 0.05)
	o.parte("candele")
	for q: Array in [[-0.2, 0.18], [0.19, 0.24], [0.3, 0.12], [-0.34, 0.1]]:
		var c := Vector3(q[0], 0.43, 0.42)
		o.tubo([c, c + Vector3(0, q[1], 0)], [0.05, 0.035], 6, Color(0.6, 0.55, 0.42), 0.08)
		o.tubo([c + Vector3(0, q[1], 0), c + Vector3(0, float(q[1]) + 0.04, 0), c + Vector3(0, float(q[1]) + 0.14, 0)], [0.008, 0.026, 0.0], 4, Color(1.0, 0.85, 0.45, 0.15), 0.0)
	o.parte("tetto")
	strati(o, Transform3D(Basis.IDENTITY, Vector3(0, 2.0, -0.08)), [[0.0, rett(o, 1.24, 1.0, 0.05)], [0.08, rett(o, 1.24, 1.0, 0.05)], [0.52, rett(o, 0.62, 0.3, 0.05)], [0.66, rett(o, 0.24, 0.12, 0.05)]], Color(0.2, 0.2, 0.225))
	o.parte("croce")
	o.box(Transform3D(Basis(Vector3.BACK, sp(r, 0.12)), Vector3(0, 2.85, -0.08)), Vector3(0.07, 0.46, 0.07), FERRO, 0.0, 8)
	o.box(Transform3D(Basis(Vector3.BACK, sp(r, 0.12)), Vector3(0, 2.92, -0.08)), Vector3(0.28, 0.07, 0.07), FERRO, 0.0, 8)
	o.mat = W3DBuilder.M_PLAIN
	for q in 6:
		var c := Vector3(-0.62 + q * 0.25, 0.2, 0.55 + 0.1 * (q % 2))
		o.parte("fiore")
		nastro(o, [c, c + Vector3(sp(r, 0.05), 0.14, 0.02)], 0.03, Color(0.16, 0.22, 0.1))
		o.palla(c + Vector3(sp(r, 0.03), 0.17, 0.02), Vector3.ONE * 0.055, Color(0.42, 0.12, 0.16).lerp(Color(0.6, 0.5, 0.24), r.randf()), 5, 3, 0.1)
	o.mat = W3DBuilder.M_NONE
	muschio(o, Vector3(-0.5, 0.25, 0.25), Vector3(0.24, 0.14, 0.2))
	lamps.append(Vector4(0, 1.3, 0.6, 1.1))
	cols.append(["c", Vector2.ZERO, 0.8])
	o.segna_disegno(0)


static func _arco_in_rovina(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	o.mat = W3DBuilder.M_ROCK
	var st := Color(0.28, 0.275, 0.295)
	for e: float in [-1.0, 1.0]:
		o.parte("base")
		concio(o, Transform3D(Basis.IDENTITY, Vector3(e * 1.9, 0, 0)), Vector3(1.3, 0.3, 1.3), k(st, 0.85), 0.08)
	var alto := _muratura(o, r, Vector3(-1.9, 0.29, 0), 0.92, 3.3, st, false) + 0.29
	_muratura(o, r, Vector3(1.9, 0.29, 0), 0.92, r.randf_range(1.7, 2.6), st)
	o.parte("capitello")
	concio(o, Transform3D(Basis.IDENTITY, Vector3(-1.9, alto, 0)), Vector3(1.15, 0.22, 1.1), k(st, 1.15), 0.08)
	for q in 5:      # i conci dell'arco che reggono ancora, a cuneo
		var a := PI - (q + 0.5) * PI / 9.0
		var c := Vector3(cos(a) * 1.9, alto + 0.22 + sin(a) * 1.75, 0)
		o.parte("cuneo")
		concio(o, Transform3D(Basis(Vector3.BACK, a - PI / 2 + sp(r, 0.03)), c - Vector3(cos(a), sin(a), 0) * 0.36), Vector3(0.6, 0.72, 0.86), k(st, r.randf_range(0.88, 1.18)), 0.1, true)
	_edera(o, r, Vector3(-1.9, 0.3, 0.52), 3.2, 0.3)
	macerie(o, r, 7, 2.7, 1.5, 0.2, 0.48, st)
	o.parte("cuneo")
	concio(o, Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, 0.35), Vector3(0.6, 0.05, 0.9)), Vector3(0.62, 0.6, 0.8), st, 0.1)
	o.mat = W3DBuilder.M_NONE
	if cols.is_empty():
		cols.append(["b", Vector2(-1.9, 0), Vector2(0.6, 0.6), 0.0])
		cols.append(["b", Vector2(1.9, 0), Vector2(0.6, 0.6), 0.0])
	o.segna_disegno(0)


static func _campanile_crollato(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	o.mat = W3DBuilder.M_ROCK
	var st := Color(0.28, 0.275, 0.295)
	for e: float in [-1.0, 1.0]:
		o.parte("base")
		concio(o, Transform3D(Basis.IDENTITY, Vector3(e * 1.35, 0, 0)), Vector3(0.82, 0.25, 0.82), k(st, 0.8), 0.1)
		_muratura(o, r, Vector3(e * 1.35, 0.24, 0), 0.54, 3.15, st, false)
	o.mat = W3DBuilder.M_NONE
	o.parte("trave")
	asse(o, Vector3(-1.75, 3.72, 0), Vector3(1.78, 3.64, 0), 0.4, 0.36, LEGNO, Vector3.UP, 3, 0.05)
	for e: float in [-1.0, 1.0]:
		asse(o, Vector3(e * 1.2, 2.9, 0), Vector3(e * 0.55, 3.55, 0), 0.14, 0.14, LEGNO_S, Vector3.UP, 1)
	var bz := Color(0.42, 0.32, 0.13)
	o.parte("campana")
	var b := Basis(Vector3.BACK, sp(r, 0.12))
	var pp: Array = []
	for y: float in [2.02, 2.08, 2.2, 2.55, 2.95, 3.2, 3.3]:
		pp.append(Vector3(0, 3.5, 0) + b * Vector3(0, y - 3.5, 0))
	o.tubo(pp, [0.72, 0.8, 0.7, 0.52, 0.46, 0.34, 0.12], 12, bz, 0.01, true, 0.0)
	o.tubo([pp[0], pp[0] + Vector3(0, 0.35, 0)], [0.68, 0.4], 12, k(bz, 0.2), 0.0, true, 0.0)      # l'interno buio
	o.tubo([pp[2] + b * Vector3(0, 0.1, 0), pp[2] + b * Vector3(0, 0.17, 0)], [0.685, 0.655], 12, k(bz, 1.35), 0.0, false, 0.0)
	o.tubo([pp[4] + b * Vector3(0, -0.04, 0), pp[4] + b * Vector3(0, 0.03, 0)], [0.49, 0.48], 12, k(bz, 1.35), 0.0, false, 0.0)
	o.parte("batacchio")
	o.tubo([Vector3(0, 2.4, 0), pp[0] + Vector3(0.05, -0.12, 0)], [0.03, 0.035], 4, FERRO, 0.0)
	o.palla(pp[0] + Vector3(0.05, -0.14, 0), Vector3.ONE * 0.11, FERRO, 6, 4, 0.02)
	o.parte("crepa")
	var z0 := Vector3(0.02, 2.05, 0.79)
	for q in 3:
		var z1 := z0 + Vector3([0.09, -0.07, 0.05][q], 0.17, [-0.09, -0.09, -0.06][q])
		o.quad(z0 + Vector3(-0.028, 0, 0.015), z0 + Vector3(0.028, 0, 0.015), z1 + Vector3(0.018, 0, 0.015), z1 + Vector3(-0.018, 0, 0.015), NERO)
		z0 = z1
	o.parte("ferri")
	o.tubo([Vector3(0, 3.28, 0), Vector3(0, 3.55, 0)], [0.07, 0.07], 5, FERRO, 0.02)
	legatura(o, Vector3(0, 3.68, 0), Vector3.RIGHT, 0.27, 2, FERRO)
	o.parte("trave caduta")
	asse(o, Vector3(1.3, 0.45, 1.5), Vector3(3.4, 0.14, 0.5), 0.27, 0.27, LEGNO_S, Vector3.UP, 2, 0.08)
	o.mat = W3DBuilder.M_ROCK
	macerie(o, r, 7, 2.4, 1.7, 0.2, 0.48, k(st, 1.15))
	_edera(o, r, Vector3(1.35, 0.2, 0.32), 2.4, 0.18)
	o.mat = W3DBuilder.M_NONE
	if cols.is_empty():
		cols.append(["b", Vector2.ZERO, Vector2(1.7, 0.6), 0.0])
	o.segna_disegno(0)


static func _cerchio_di_menhir(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array, _v: Dictionary) -> void:
	if cols.is_empty():
		for q in 8:
			cols.append(["c", Vector2.from_angle(TAU * q / 8.0) * 3.3, 0.55])
	var st := Color(0.24, 0.24, 0.26)
	var i := 0
	for q: Array in cols:
		var c := Vector3(q[1].x, 0, q[1].y)
		var a := -(q[1] as Vector2).angle()
		var b := Basis(Vector3.UP, a) * Basis(Vector3.BACK, sp(r, 0.12)) * Basis(Vector3.RIGHT, sp(r, 0.1))
		var h := r.randf_range(1.9, 3.1)
		var col := k(st, r.randf_range(0.88, 1.15))
		o.parte("menhir")
		if i == 2:      # quello caduto
			roccia(o, c + Vector3(0, 0.6, 0), Vector3(0.45, 0.7, 0.55), col, 8, 4, 9, b)
			o.parte("menhir")
			roccia(o, c + (Basis(Vector3.UP, a) * Vector3(1.25, 0.25, 0.2)), Vector3(0.85, 0.32, 0.46), k(col, 0.95), 8, 4, 9, b)
		else:
			var g: Array = []
			for u: Array in [[0.0, 0.5, 0.4], [0.3, 0.52, 0.41], [0.65, 0.47, 0.36], [0.88, 0.37, 0.28], [1.0, 0.2, 0.14]]:
				var gg: Array = []
				for s in 7:
					var an := TAU * s / 7.0
					gg.append(Vector2(sin(an) * float(u[2]), cos(an) * float(u[1])) * (1.0 + 0.09 * sin(s * 2.4 + i)) + Vector2(sp(r, 0.02), sp(r, 0.02)) + Vector2(0.0, 0.1 * u[0]))
				g.append([h * float(u[0]), gg])
			strati(o, Transform3D(b, c), g, col, k(col, 1.15))
			o.parte("incisioni")      # spirali e tacche verso il centro
			for z in 3:
				o.box(Transform3D(b, c + b * Vector3(-0.4 + 0.03 * z, h * (0.42 + 0.13 * z), 0)), Vector3(0.06, 0.05, [0.32, 0.2, 0.26][z]), k(col, 0.45), 0.0, 8)
		if i % 3 == 0:
			muschio(o, c + Vector3(0.1, 0.12, 0.2), Vector3(0.4, 0.22, 0.38))
		i += 1
	o.parte("altare")
	strati(o, Transform3D.IDENTITY, [[0.0, tondo(o, 1.08, 10)], [0.17, tondo(o, 1.02, 10)], [0.23, tondo(o, 0.9, 10)]], k(st, 0.95), k(st, 1.2))
	o.parte("runa")      # un cerchio e tre raggi accesi, non un disco
	var lu := Color(0.45, 0.35, 1.0, 0.2)
	for s in 14:
		if s % 7 == 3:
			continue
		var a := TAU * s / 14.0
		var b := TAU * (s + 1) / 14.0
		o.quad(giro(a, 0.62, 0.26), giro(b, 0.62, 0.26), giro(b, 0.54, 0.26), giro(a, 0.54, 0.26), lu)
	for s in 3:
		var a := TAU * s / 3.0 + 0.4
		var x := giro(a + PI / 2, 0.035)
		o.quad(giro(a, 0.5, 0.26) + x, giro(a, 0.5, 0.26) - x, giro(a, 0.12, 0.26) - x, giro(a, 0.12, 0.26) + x, lu)
	lamps.append(Vector4(0, 0.4, 0, 1.1))
	o.segna_disegno(0)


static func fungo(o: W3DBuilder, r: RandomNumberGenerator, c: Vector3, h: float, cap: float, col: Color, lume: Color, ricco: bool) -> void:
	o.mat = W3DBuilder.M_PLAIN
	var l := Vector3(sp(r, 0.12), 0, sp(r, 0.12)) * h
	var cima := c + l + Vector3(0, h, 0)
	var gambo := Color(0.52, 0.5, 0.42)
	var n := 9 if ricco else 7
	o.tubo([c, c + l * 0.2 + Vector3(0, h * 0.4, 0), cima + Vector3(0, cap * 0.1, 0)], [cap * 0.24, cap * 0.14, cap * 0.16], 6, gambo, 0.08)
	if ricco:
		o.tubo([c + l * 0.75 + Vector3(0, h * 0.78, 0), c + l * 0.72 + Vector3(0, h * 0.7, 0)], [cap * 0.16, cap * 0.32], 9, k(gambo, 1.15), 0.12, false)
	# cappello a campana: orlo che rientra, lamelle scure sotto
	var orlo: Array = []
	for i in n:
		orlo.append(cima + giro(TAU * i / n, cap * r.randf_range(0.93, 1.05), -cap * 0.02 + sp(r, 0.03) * cap))
	o._prim(col, Vector3.ZERO)
	for i in n:
		var i2 := (i + 1) % n
		var a := TAU * i / n
		var b := TAU * i2 / n
		var m1 := cima + giro(a, cap * 0.78, cap * 0.32)
		var m2 := cima + giro(b, cap * 0.78, cap * 0.32)
		o.quad(orlo[i], orlo[i2], m2, m1, o.shade(k(col, 0.85), 0.04))
		var s1 := cima + giro(a, cap * 0.4, cap * 0.56)
		var s2 := cima + giro(b, cap * 0.4, cap * 0.56)
		if ricco:
			o.quad(m1, m2, s2, s1, o.shade(col, 0.05))
			o.tri(s1, s2, cima + Vector3(0, cap * 0.64, 0), o.shade(k(col, 1.12), 0.03))
		else:
			o.tri(m1, m2, cima + Vector3(0, cap * 0.62, 0), o.shade(col, 0.05))
		o.tri(cima + Vector3(0, cap * 0.12, 0), orlo[i2], orlo[i], k(gambo, 0.55 if i % 2 == 0 else 0.75))
	o._end()
	o.mat = W3DBuilder.M_NONE
	for i in (7 if ricco else 3):      # verruche che fanno luce, sparse
		var a := TAU * i / (6.0 if ricco else 3.0) + sp(r, 0.3)
		var d := 0.0 if i == 6 else cap * r.randf_range(0.3, 0.68)
		var y := cap * (0.63 - 0.45 * pow(d / cap, 2.0) * 1.35)
		var s := cap * r.randf_range(0.07, 0.13)
		o.palla(cima + giro(a, d, y), Vector3(s, s * 0.5, s), lume, 5, 2, 0.05)


static func _cerchio_di_funghi(o: W3DBuilder, r: RandomNumberGenerator, _c: Array, _l: Array, _v: Dictionary) -> void:
	for q in 11:
		var a := TAU * q / 11.0 + r.randf() * 0.25
		var d := 2.35 + r.randf() * 0.3
		o.parte("fungo")
		fungo(o, r, giro(a, d), r.randf_range(0.28, 0.62), r.randf_range(0.22, 0.4), Color(0.45, 0.2, 0.5).lerp(Color(0.5, 0.18, 0.3), r.randf() * 0.5), Color(0.7, 1.0, 0.8, 0.2), false)
		if q % 3 == 0:
			o.parte("fungo")
			fungo(o, r, giro(a + 0.12, d + 0.28), 0.17, 0.13, Color(0.45, 0.2, 0.5), Color(0.7, 1.0, 0.8, 0.2), false)
	o.parte("erba")
	for q in 7:
		ciuffo(o, r, giro(r.randf() * TAU, 2.5 + sp(r, 0.4)), 4, r.randf_range(0.22, 0.4), Color(0.14, 0.2, 0.1), 0.6)
	o.segna_disegno(0)


static func _funghi_giganti(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array, _v: Dictionary) -> void:
	if cols.is_empty():
		for q in 3:
			cols.append(["c", Vector2.from_angle(TAU * q / 3.0) * r.randf_range(1.0, 2.2), 0.45])
	var i := 0
	for q: Array in cols:
		var col := Color(0.15, 0.4, 0.35) if i % 2 == 0 else Color(0.45, 0.22, 0.5)
		var c := Vector3(q[1].x, 0, q[1].y)
		o.parte("fungo")
		fungo(o, r, c, r.randf_range(1.9, 3.5), r.randf_range(1.15, 1.75), col, Color(0.6, 1.0, 0.85, 0.18), true)
		for z in 2:
			o.parte("funghetto")
			fungo(o, r, c + giro(r.randf() * TAU, r.randf_range(0.5, 0.75)), r.randf_range(0.35, 0.7), r.randf_range(0.2, 0.34), k(col, 1.1), Color(0.6, 1.0, 0.85, 0.18), false)
		i += 1
	lamps.append(Vector4(0, 2.0, 0, 1.6))
	o.segna_disegno(0)


static func cristallo(o: W3DBuilder, a: Vector3, b: Vector3, rr: float, col: Color) -> void:
	# prisma a sei facce con la punta tagliata di sbieco
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized()
	var w := d.cross(u)
	var fase := o.rn.randf() * TAU
	var l := a.distance_to(b)
	var punta := b + u * rr * 0.25
	o._prim(col, Vector3.ZERO)
	var g: Array = [[], []]
	for s in 6:
		var an := fase + TAU * s / 6.0
		var e := u * cos(an) + w * sin(an)
		g[0].append(a + e * rr * 0.8)
		g[1].append(a + d * l * (0.74 + 0.07 * sin(s * 2.0 + fase)) + e * rr * o.rn.randf_range(0.88, 1.05))
	for s in 6:
		var s2 := (s + 1) % 6
		var tono := [0.8, 1.0, 1.15, 0.92, 0.74, 1.08][s] as float
		o.quad(g[0][s], g[0][s2], g[1][s2], g[1][s], k(col, tono))
		o.tri(g[1][s], g[1][s2], punta, k(col, tono * 1.12))
	o._end()


static func _guglie_di_ghiaccio(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	var gh := Color(0.52, 0.72, 0.87)
	for q in 7:      # un ciuffo di cristalli che si apre: il piu' alto in mezzo
		var a := TAU * q / 6.0 + sp(r, 0.25)
		var d := 0.0 if q == 6 else r.randf_range(0.7, 1.15)
		var h := r.randf_range(3.6, 4.8) if q == 6 else r.randf_range(1.5, 3.2)
		o.parte("cristallo")
		cristallo(o, giro(a, d, 0.0), giro(a, d + h * 0.2 * (0.0 if q == 6 else 1.0), h) + Vector3(sp(r, 0.2), 0, sp(r, 0.2)), r.randf_range(0.3, 0.46) if q < 6 else 0.55, gh.lerp(Color.WHITE, r.randf() * 0.25))
	for q in 6:
		var a := TAU * q / 6.0 + 0.5 + sp(r, 0.2)
		o.parte("scheggia")
		cristallo(o, giro(a, 1.35, -0.05), giro(a, 1.75, r.randf_range(0.4, 0.9)), 0.14, k(gh, 1.1))
	o.parte("neve")
	o.palla(Vector3(0, -0.05, 0), Vector3(1.75, 0.42, 1.75), Color(0.72, 0.79, 0.88), 11, 4, 0.05)
	cols.append(["c", Vector2.ZERO, 1.2])
	o.segna_disegno(0)


static func _blocchi_di_ghiaccio(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	var gh := Color(0.52, 0.7, 0.85)
	for q in 4:
		var a := TAU * q / 4.0 + r.randf()
		var s := r.randf_range(0.6, 1.0) if q > 0 else 1.15
		o.parte("blocco")
		var c := giro(a, 0.0 if q == 0 else r.randf_range(0.8, 1.15), s * 0.3)
		roccia(o, c, Vector3(s, s * 0.85, s * 0.85), gh.lerp(Color.WHITE, r.randf() * 0.25), 8, 5, 8, Basis(Vector3.UP, a))
		if q < 2:      # la neve posata sopra
			o.parte("neve")
			o.palla(c + Vector3(0, s * 0.62, 0), Vector3(s * 0.62, s * 0.16, s * 0.55), Color(0.76, 0.83, 0.92), 8, 3, 0.06)
	for q in 3:
		var a := TAU * q / 3.0 + r.randf()
		o.parte("cristallo")
		cristallo(o, giro(a, 0.7, 0), giro(a, 1.0, r.randf_range(1.1, 2.1)), r.randf_range(0.16, 0.26), k(gh, 1.15))
	cols.append(["c", Vector2.ZERO, 1.3])
	o.segna_disegno(0)


static func _bocca_di_lava(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array, _v: Dictionary) -> void:
	var st := Color(0.125, 0.1, 0.1)
	const N := 12
	o.parte("cono")      # il cratere: colata raffreddata che sale fino all'orlo
	var g: Array = []
	for u: Array in [[2.15, -0.02], [1.72, 0.4], [1.42, 0.62], [1.12, 0.42], [0.98, 0.2]]:
		var gg: Array = []
		for s in N:
			gg.append(giro(TAU * s / N, float(u[0]) * r.randf_range(0.93, 1.09), float(u[1]) * r.randf_range(0.8, 1.2)))
		g.append(gg)
	o._prim(st, Vector3.ZERO, true)
	for i in 4:
		for s in N:
			o.quad(g[i][s], g[i][(s + 1) % N], g[i + 1][(s + 1) % N], g[i + 1][s], o.shade(k(st, [0.9, 1.2, 1.0, 0.7][i]), 0.1) if i < 3 else Color(0.7, 0.17, 0.04, 0.3))
	o._end()
	for q in 7:
		var a := TAU * q / 7.0 + sp(r, 0.2)
		var s := r.randf_range(0.28, 0.5)
		o.parte("scoglio")
		roccia(o, giro(a, 1.6, 0.42), Vector3(s, s * 0.95, s * 0.9), k(st, r.randf_range(0.8, 1.25)), 6, 4, 7)
	o.parte("lava")      # pelle scura che si crepa sopra il fuoco
	o.cyl(Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0)), 1.12, 1.08, 0.1, N, Color(1.0, 0.35, 0.08, 0.1), 0.05)
	for q in 5:
		var a := TAU * q / 5.0 + r.randf() * 0.4
		var c := giro(a, 0.62, 0.235)
		var ct: Array = []
		for s in 5:
			ct.append(c + giro(TAU * s / 5.0 + a, r.randf_range(0.2, 0.32)))
		for s in 5:
			o.tri(c + Vector3(0, 0.02, 0), ct[s], ct[(s + 1) % 5], Color(0.2, 0.07, 0.05))
	o.parte("bolla")
	o.palla(Vector3(0.05, 0.22, 0), Vector3(0.24, 0.16, 0.24), Color(1.0, 0.75, 0.3, 0.05), 7, 4, 0.05)
	o.palla(Vector3(-0.3, 0.22, 0.34), Vector3(0.12, 0.09, 0.12), Color(1.0, 0.75, 0.3, 0.05), 6, 3, 0.05)
	o.parte("colate")
	for q in 5:      # rivoli che scendono a zig zag
		var a := TAU * q / 5.0 + sp(r, 0.35)
		var p: Array = [giro(a, 1.5, 0.63), giro(a + 0.1, 1.85, 0.34), giro(a - 0.03, 2.25, 0.05), giro(a + 0.12, 2.75, 0.04)]
		for i in 3:
			var x0 := giro(a + PI / 2, [0.11, 0.09, 0.07][i])
			var x1 := giro(a + PI / 2, [0.09, 0.07, 0.0][i])
			o.quad(p[i] + x0, p[i] - x0, p[i + 1] - x1, p[i + 1] + x1, Color(1.0, 0.4, 0.1, 0.1))
	lamps.append(Vector4(0, 0.7, 0, 2.2))
	cols.append(["c", Vector2.ZERO, 2.0])
	o.segna_disegno(0)


static func _capitello(o: W3DBuilder, t: Transform3D, rr: float, col: Color) -> void:
	strati(o, t, [[0.0, rett(o, rr * 1.7, rr * 1.7, 0.29)], [rr * 0.25, rett(o, rr * 1.75, rr * 1.75, 0.29)], [rr * 0.7, rett(o, rr * 2.5, rr * 2.5, 0.2)], [rr * 0.75, rett(o, rr * 2.7, rr * 2.7, 0.08)], [rr * 1.0, rett(o, rr * 2.7, rr * 2.7, 0.08)]], col, k(col, 1.12), true)


static func _colonne_crollate(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	var st := Color(0.33, 0.325, 0.345)
	o.parte("base")
	concio(o, Transform3D(Basis.IDENTITY, Vector3(-2.0, 0, -1.0)), Vector3(1.3, 0.28, 1.3), k(st, 0.75), 0.06)
	strati(o, Transform3D(Basis.IDENTITY, Vector3(-2.0, 0.27, -1.0)), [[0.0, tondo(o, 0.6, 12, 0.01)], [0.12, tondo(o, 0.62, 12, 0.01)], [0.22, tondo(o, 0.5, 12, 0.01)]], k(st, 0.95))
	o.parte("colonna")
	rocchio(o, Vector3(-2.0, 0.45, -1.0), Vector3(-1.98, 2.2, -1.0), 0.45, st)
	if cols.is_empty():
		for q in 3:
			cols.append(["b", Vector2(-0.5 + q * 1.5, 0.8 + (q % 2) * 0.9), Vector2(1.5, 0.5), 0.0])
		cols.append(["b", Vector2(-2.0, -1.0), Vector2(0.65, 0.65), 0.0])
	for i in cols.size() - 1:      # i rocchi stanno dove stanno le collisioni
		var c: Vector2 = cols[i][1]
		var l: float = (cols[i][2] as Vector2).x
		var a := sp(r, 0.26)
		var d := Vector3(cos(a), 0, sin(a)) * l
		var m := Vector3(c.x + l, 0.44, c.y) if i < 0 else Vector3(c.x, 0.44, c.y) + Vector3(l, 0, 0)
		var taglio := r.randf_range(-0.2, 0.35)
		o.parte("rocchio")
		rocchio(o, m - d, m + d * (taglio - 0.12), 0.45, k(st, r.randf_range(0.9, 1.1)))
		o.parte("rocchio")
		rocchio(o, m + d * (taglio + 0.12) + Vector3(0, -0.03, sp(r, 0.12)), m + d, 0.43, k(st, r.randf_range(0.9, 1.1)))
	o.parte("capitello")
	_capitello(o, Transform3D(Basis(Vector3.UP, 0.6) * Basis(Vector3.BACK, 1.9), Vector3(0.0, 0.62, -1.2)), 0.42, k(st, 1.1))
	macerie(o, r, 6, 3.0, 1.9, 0.14, 0.36, st)
	muschio(o, Vector3(0.6, 0.78, 0.8), Vector3(0.45, 0.1, 0.24))
	_erba_tomba(o, r, 1.6, 1.1)
	o.segna_disegno(0)


static func _rovine_di_marmo(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	var m := Color(0.35, 0.335, 0.385)
	var b := Basis(Vector3.UP, r.randf() * TAU)
	o.parte("rocchio")
	rocchio(o, b * Vector3(-1.0, 0.42, 0.75), b * Vector3(0.35, 0.42, 0.95), 0.43, k(m, 1.1))
	o.parte("rocchio")
	rocchio(o, b * Vector3(0.7, 0.4, 0.9), b * Vector3(1.35, 0.36, 0.6), 0.41, m)
	var tipo := r.randi() % 3
	o.parte("capitello")
	if tipo == 0:
		_capitello(o, Transform3D(b * Basis(Vector3.BACK, 0.4), b * Vector3(-0.6, 0.12, -0.65)), 0.42, k(m, 1.15))
	elif tipo == 1:      # un pezzo di trabeazione col fregio
		concio(o, Transform3D(b * Basis(Vector3.RIGHT, 0.12), b * Vector3(-0.4, 0.0, -0.7)), Vector3(1.6, 0.55, 0.7), k(m, 1.05), 0.06)
		for i in 5:
			o.box(Transform3D(b * Basis(Vector3.RIGHT, 0.12), b * Vector3(-1.0 + 0.3 * i, 0.3, -0.33)), Vector3(0.1, 0.28, 0.05), k(m, 0.6), 0.0, 8)
	else:      # la testa di una statua, a terra
		o.palla(b * Vector3(-0.5, 0.36, -0.6), Vector3(0.36, 0.44, 0.38), k(m, 1.15), 9, 6, 0.03)
		var f := b * Vector3(-0.5, 0.36, -0.6)
		o.tubo([f + b * Vector3(0, 0.08, 0.33), f + b * Vector3(0, -0.05, 0.45), f + b * Vector3(0, -0.09, 0.36)], [0.05, 0.075, 0.03], 4, k(m, 1.2), 0.03)
		for e: float in [-1.0, 1.0]:
			o.palla(f + b * Vector3(e * 0.14, 0.06, 0.325), Vector3(0.08, 0.05, 0.05), k(m, 0.42), 6, 3, 0.02)
		o.box(Transform3D(b, f + b * Vector3(0, -0.2, 0.33)), Vector3(0.17, 0.03, 0.05), k(m, 0.42), 0.0, 8)
	for i in 2:
		o.parte("blocco")
		var s := r.randf_range(0.45, 0.7)
		concio(o, Transform3D(b * Basis(Vector3.UP, r.randf() * 3.0) * Basis(Vector3.RIGHT, sp(r, 0.25)), b * Vector3(0.5 + i * 0.65, 0.0, -0.55 - 0.3 * i)), Vector3(s * 1.3, s * 0.75, s), k(m, r.randf_range(0.9, 1.15)), 0.1)
	macerie(o, r, 5, 1.4, 1.4, 0.08, 0.2, m)
	cols.append(["c", Vector2.ZERO, 1.1])
	o.segna_disegno(0)


static func _ometto_di_pietre(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	var y := 0.0
	for q in 7:      # pietre piatte in bilico, sempre piu' piccole
		var s := 0.62 - q * 0.072
		var hh := r.randf_range(0.13, 0.19) * (1.0 + 0.25 * (q % 2))
		o.parte("pietra")
		roccia(o, Vector3(sp(r, 0.07), y + hh, sp(r, 0.07)), Vector3(s, hh * 1.25, s * 0.82), Color(0.26, 0.26, 0.28).lerp(Color(0.36, 0.35, 0.36), r.randf()), 8, 4, 7, Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.BACK, sp(r, 0.08)))
		y += hh * 1.72
	for q in 5:
		var a := TAU * q / 5.0 + r.randf()
		o.parte("sasso")
		var s := r.randf_range(0.1, 0.2)
		roccia(o, giro(a, 0.66, 0.05), Vector3(s, s * 0.7, s), Color(0.28, 0.28, 0.3), 5, 3, 6)
	o.parte("straccio")
	var c := Vector3(0.05, y - 0.12, 0.1)
	nastro(o, [c, c + Vector3(0.25, 0.02, 0.18), c + Vector3(0.48, -0.16, 0.3)], 0.12, Color(0.36, 0.12, 0.1), Vector3.BACK)
	cols.append(["c", Vector2.ZERO, 0.55])
	o.segna_disegno(0)


static func _arco_di_roccia(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	var st := Color(0.215, 0.205, 0.235)
	# un solo arco di roccia: sezioni che salgono da un piede, scavalcano e scendono sull'altro
	const N := 9
	var pts: Array = [Vector3(-2.35, -0.2, 0.1), Vector3(-2.15, 1.3, 0.1), Vector3(-1.75, 2.7, 0), Vector3(-0.8, 3.75, sp(r, 0.2)), Vector3(0.45, 4.0, sp(r, 0.2)), Vector3(1.5, 3.3, 0), Vector3(2.05, 1.9, 0), Vector3(2.2, 0.7, 0.05), Vector3(2.4, -0.2, 0)]
	var rad: Array = [1.3, 0.95, 0.85, 0.72, 0.62, 0.72, 0.8, 0.98, 1.3]
	var g: Array = []
	for i in pts.size():
		var d := ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var u := d.cross(Vector3.BACK).normalized()
		var gg: Array = []
		for s in N:
			var a := TAU * s / N
			var lob := 1.0 + 0.14 * sin(s * 2.7 + i * 0.8) + sp(r, 0.1)
			gg.append((pts[i] as Vector3) + (u * cos(a) + Vector3.BACK * sin(a) * 0.92) * float(rad[i]) * lob)
		g.append(gg)
	o.parte("arco")
	o._prim(st, Vector3.ZERO, true)
	for i in pts.size() - 1:
		for s in N:
			var s2 := (s + 1) % N
			var cc := o.shade(k(st, 1.0 + 0.14 * sin(i * 1.9 + s * 0.6)), 0.07)      # vene di roccia
			o.tri(g[i][s], g[i][s2], g[i + 1][s2], cc)
			o.tri(g[i][s], g[i + 1][s2], g[i + 1][s], o.shade(cc, 0.05))
	o._end()
	for e: float in [-1.0, 1.0]:
		for q in 3:
			var s := r.randf_range(0.45, 0.8)
			o.parte("scoglio")
			roccia(o, Vector3(e * 2.3 + sp(r, 0.9), s * 0.2, [0.9, -0.9, 0.3][q]), Vector3(s, s * 0.75, s * 0.85), k(st, r.randf_range(0.8, 1.05)), 7, 4, 8, Basis(Vector3.UP, r.randf() * TAU))
	macerie(o, r, 4, 2.4, 1.3, 0.12, 0.28, st)
	if cols.is_empty():
		cols.append(["b", Vector2(-2.0, 0), Vector2(1.2, 1.0), 0.0])
		cols.append(["b", Vector2(2.0, 0), Vector2(1.2, 1.0), 0.0])
	o.segna_disegno(0)


static func _carcassa_gigante(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	o.mat = W3DBuilder.M_PLAIN
	var spina := func(u: float) -> Vector3: return Vector3(lerpf(-3.3, 2.7, u), 0.32 + 1.15 * sin(PI * clampf(u * 0.9 + 0.14, 0.0, 1.0)), 0.25 * sin(u * 5.0))
	for q in 15:      # vertebre con la spina
		var u := q / 14.0
		var c: Vector3 = spina.call(u)
		var s := lerpf(0.09, 0.21, sin(PI * clampf(u * 0.8 + 0.18, 0, 1)))
		o.parte("vertebra")
		o.palla(c, Vector3(s * 1.05, s, s), k(OSSO, r.randf_range(0.85, 1.08)), 6, 3, 0.08)
		o.tubo([c + Vector3(0, s * 0.6, 0), c + Vector3(-0.09, s * 0.6 + s * 1.7, 0)], [s * 0.42, s * 0.12], 4, OSSO, 0.08)
	for q in 8:      # costole vere: salgono, si aprono e rientrano, qualcuna spezzata
		var u := 0.24 + q * 0.082
		var c: Vector3 = spina.call(u)
		var gr := 0.75 + 0.5 * sin(PI * (q + 1) / 9.5)
		for e: float in [-1.0, 1.0]:
			var pp: Array = [c, c + Vector3(-0.06, 0.05, e * 0.62 * gr), c + Vector3(-0.16, -0.45 * gr, e * 1.12 * gr), c + Vector3(-0.2, -1.0 * gr, e * 1.12 * gr), c + Vector3(-0.1, -1.42 * gr, e * 0.72 * gr)]
			var rr: Array = [0.1, 0.095, 0.085, 0.065, 0.02]
			if (q + (1 if e > 0 else 0)) % 5 == 2:
				pp.resize(3)
				rr = [0.1, 0.095, 0.06]
			o.parte("costola")
			o.tubo(pp, rr, 5, k(OSSO, r.randf_range(0.85, 1.05)), 0.07, true, 0.0)
	var t := Transform3D(Basis(Vector3.UP, -0.2) * Basis(Vector3.BACK, -0.18), Vector3(3.25, 0.6, 0.1))      # il cranio, muso verso +x
	o.parte("cranio")
	o.palla(t * Vector3(0.0, 0.18, 0), Vector3(0.52, 0.44, 0.46), OSSO, 9, 5, 0.04)
	o.tubo([t * Vector3(0.25, 0.1, 0), t * Vector3(0.75, 0.02, 0), t * Vector3(1.25, -0.1, 0), t * Vector3(1.42, -0.15, 0)], [0.36, 0.26, 0.2, 0.1], 7, k(OSSO, 0.95), 0.05)
	o.parte("mandibola")
	for e: float in [-1.0, 1.0]:
		o.tubo([t * Vector3(-0.15, -0.15, e * 0.32), t * Vector3(0.4, -0.42, e * 0.27), t * Vector3(1.1, -0.42, e * 0.1)], [0.1, 0.09, 0.05], 5, k(OSSO, 0.85), 0.05)
	o.parte("denti")
	for i in 5:
		for e: float in [-1.0, 1.0]:
			var c := t * Vector3(0.62 + i * 0.16, -0.1 - i * 0.02, e * (0.2 - i * 0.025))
			o.tubo([c, c + t.basis * Vector3(0.02, -0.2 + 0.05 * (i % 2), 0)], [0.04, 0.0], 4, k(OSSO, 1.25), 0.0)
	o.parte("orbite")
	for e: float in [-1.0, 1.0]:
		o.palla(t * Vector3(0.26, 0.24, e * 0.36), Vector3(0.14, 0.13, 0.1), NERO, 6, 4, 0.03)
		o.parte("corno")
		o.tubo([t * Vector3(-0.15, 0.45, e * 0.28), t * Vector3(-0.45, 0.8, e * 0.55), t * Vector3(-0.35, 1.2, e * 0.8), t * Vector3(-0.02, 1.4, e * 0.85)], [0.14, 0.11, 0.07, 0.0], 6, k(OSSO, 0.7), 0.06)
	o.parte("arto")
	o.tubo([Vector3(-1.6, 0.12, 1.3), Vector3(-0.9, 0.1, 1.55), Vector3(-0.2, 0.12, 1.5)], [0.15, 0.08, 0.14], 6, k(OSSO, 0.9), 0.06)
	o.mat = W3DBuilder.M_NONE
	o.parte("erba")
	for q in 5:
		ciuffo(o, r, Vector3(sp(r, 2.5), 0, sp(r, 1.2)), 4, r.randf_range(0.3, 0.5), Color(0.2, 0.2, 0.11), 0.5)
	if cols.is_empty():
		cols.append(["b", Vector2(0.4, 0), Vector2(3.5, 0.5), 0.0])
	o.segna_disegno(0)


static func _guglia_di_basalto(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, _v: Dictionary) -> void:
	const R := 0.36
	var h0 := r.randf_range(3.2, 4.3)
	var posti: Array = [Vector2.ZERO]
	for i in 6:
		posti.append(Vector2.from_angle(TAU * i / 6.0 + PI / 6) * R * 1.76)
	for i in 3:
		posti.append(Vector2.from_angle(TAU * i / 3.0 + r.randf_range(0.0, 0.3)) * R * 3.1)
	var i := 0
	for q: Vector2 in posti:      # canne esagonali strette una all'altra, a gradini
		var h := maxf(h0 - q.length() * r.randf_range(1.9, 3.2), r.randf_range(0.3, 0.7))
		var col := Color(0.085, 0.075, 0.085).lerp(Color(0.15, 0.1, 0.1), r.randf() * 0.6)
		o.parte("canna")
		strati(o, Transform3D(Basis(Vector3.BACK, sp(r, 0.02)), Vector3(q.x, 0, q.y)), [[0.0, tondo(o, R, 6, 0.03)], [h * 0.5, tondo(o, R * 0.99, 6, 0.03)], [h * 0.97, tondo(o, R * 0.96, 6, 0.03)], [h, tondo(o, R * 0.84, 6, 0.03)]], col, k(col, 1.7))
		if i in [2, 4, 6]:      # fuoco nelle fessure
			o.parte("fessura")
			var d := q.normalized()
			var x := Vector3(-d.y, 0, d.x) * R * 0.98
			var c := Vector3(q.x, 0, q.y) + Vector3(d.x, 0, d.y) * R * 0.18 + x
			o.quad(c + Vector3(d.x, 0, d.y) * 0.03, c - Vector3(d.x, 0, d.y) * 0.03, c + Vector3(0, h * 0.75, 0), c + Vector3(d.x * 0.02, h * 0.4, d.y * 0.02), Color(1.0, 0.4, 0.1, 0.12))
		i += 1
	macerie(o, r, 4, 1.3, 1.3, 0.12, 0.26, Color(0.12, 0.1, 0.11))
	cols.append(["c", Vector2.ZERO, 1.1])
	o.segna_disegno(0)


static func _cumulo_di_cenere(o: W3DBuilder, r: RandomNumberGenerator, _c: Array, _l: Array, _v: Dictionary) -> void:
	var cen := Color(0.125, 0.115, 0.125)
	o.parte("cenere")
	o.palla(Vector3(0, -0.05, 0), Vector3(1.6, 0.42, 1.4), k(cen, 0.8), 12, 4, 0.06)
	o.parte("cenere")
	o.palla(Vector3(0.15, 0.2, 0.05), Vector3(0.95, 0.42, 0.85), cen, 10, 4, 0.07)
	o.parte("cenere")
	o.palla(Vector3(0.1, 0.46, 0), Vector3(0.45, 0.24, 0.42), k(cen, 1.35), 8, 4, 0.08)
	for q in 5:
		var a := TAU * q / 5.0 + r.randf()
		var c := giro(a, r.randf_range(0.6, 1.1), 0.18)
		o.parte("legno arso")
		o.tubo([c, c + giro(a + sp(r, 0.6), 0.35, r.randf_range(0.1, 0.4)), c + giro(a + sp(r, 0.6), 0.65, r.randf_range(0.2, 0.55))], [0.07, 0.06, 0.03], 5, Color(0.05, 0.045, 0.045), 0.12)
	o.parte("braci")
	for q in 7:
		var a := r.randf() * TAU
		var d := r.randf_range(0.4, 1.0)
		o.palla(giro(a, d, lerpf(0.5, 0.22, d)), Vector3(0.09, 0.05, 0.08) * r.randf_range(0.7, 1.4), Color(1.0, 0.4, 0.1, 0.1), 5, 3, 0.1)
	o.parte("ossa")
	o.tubo([Vector3(-0.7, 0.3, 0.75), Vector3(-0.3, 0.33, 0.85)], [0.05, 0.04], 5, k(OSSO, 0.7), 0.1)
	o.segna_disegno(0)


# ------------------------------------------------------------------ prigione
static func _scheletro_incatenato(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, vec: Dictionary) -> void:
	# seduto contro il muro, un braccio ancora appeso al ceppo; il fronte e' +z
	var p := Color(0.36, 0.35, 0.33)
	var os := Color(0.6, 0.56, 0.46)
	var fe := Color(0.3, 0.24, 0.2)
	o.parte("muro")
	for j in 5:
		var x := -1.1
		while x < 1.05:
			var w := minf(r.randf_range(0.42, 0.68), 1.1 - x)
			if w > 0.12:
				mattone(o, Transform3D(Basis.IDENTITY, Vector3(x + w * 0.5, j * 0.445, -0.1 + sp(r, 0.012))), Vector3(w * 0.97, 0.435, 0.2), k(p, r.randf_range(0.8, 1.1)))
			x += w
	o.parte("catene")
	for e: float in [-1.0, 1.0]:
		var a := Vector3(e * 0.55, 1.95, 0.05)
		var b := Vector3(e * 0.5, 1.5, 0.12) if e < 0 else Vector3(0.62, 0.75, 0.1)
		o.palla(a, Vector3.ONE * 0.06, fe, 6, 3, 0.02)
		var n := 6 if e < 0 else 11
		for i in n:
			var c := a.lerp(b, (i + 0.5) / n)
			o.box(Transform3D(Basis(Vector3.UP, 0.2 + (PI / 2) * (i % 2)), c), Vector3(0.05, 0.095, 0.02), k(fe, 0.9 + 0.2 * (i % 2)), 0.0, 0)
		o.tubo([b + Vector3(0, 0.03, 0), b + Vector3(0, -0.04, 0)], [0.06, 0.06], 7, fe, 0.0, false, 0.0)
	var bac := Vector3(0, 0.16, 0.24)
	var col := Vector3(0.05, 0.86, 0.16)
	o.parte("bacino")
	o.palla(bac, Vector3(0.19, 0.1, 0.12), os, 8, 4, 0.08)
	o.parte("spina")
	for i in 7:
		o.palla(bac.lerp(col, i / 6.0) + Vector3(0, 0, -0.05 * sin(PI * i / 6.0)), Vector3(0.042, 0.045, 0.045), k(os, 0.9), 5, 3, 0.05)
	o.parte("costole")
	for i in 6:
		var c := bac.lerp(col, 0.45 + 0.09 * i)
		var g := [0.13, 0.155, 0.17, 0.17, 0.15, 0.115][i] as float
		for e: float in [-1.0, 1.0]:
			o.tubo([c + Vector3(0, 0, -0.04), c + Vector3(e * g, 0.0, 0.0), c + Vector3(e * g * 0.95, -0.03, 0.1), c + Vector3(e * 0.04, -0.045, 0.16)], [0.016, 0.018, 0.017, 0.012], 4, os, 0.05, true, 0.0)
	o.parte("cranio")      # ciondola sul petto
	var t := Transform3D(Basis(Vector3.BACK, -0.3) * Basis(Vector3.RIGHT, 0.4), Vector3(0.1, 1.06, 0.25))
	o.palla(t * Vector3(0, 0.04, -0.02), Vector3(0.115, 0.125, 0.135), k(os, 1.12), 9, 6, 0.02)
	o.tubo([t * Vector3(0, -0.02, 0.07), t * Vector3(0, -0.12, 0.085)], [0.075, 0.055], 7, os, 0.03)
	o.tubo([t * Vector3(0, -0.13, 0.05), t * Vector3(0.01, -0.18, 0.09)], [0.065, 0.045], 7, k(os, 0.85), 0.03)
	for e: float in [-1.0, 1.0]:
		o.palla(t * Vector3(e * 0.048, 0.015, 0.108), Vector3(0.033, 0.036, 0.024), NERO, 6, 4, 0.03)
	o.palla(t * Vector3(0, -0.04, 0.13), Vector3(0.015, 0.022, 0.02), NERO, 5, 3, 0.0)
	var osso := func(pp: Array, rr: float) -> void:
		o.tubo([pp[0], (pp[0] as Vector3).lerp(pp[1], 0.12), (pp[0] as Vector3).lerp(pp[1], 0.88), pp[1]], [rr * 1.5, rr, rr, rr * 1.5], 5, os, 0.05, true, 0.0)
	o.parte("braccia")
	osso.call([col + Vector3(-0.17, -0.03, 0), Vector3(-0.42, 1.12, 0.16)], 0.02)
	osso.call([Vector3(-0.42, 1.13, 0.16), Vector3(-0.5, 1.47, 0.13)], 0.017)
	osso.call([col + Vector3(0.17, -0.05, 0), Vector3(0.36, 0.52, 0.2)], 0.02)
	osso.call([Vector3(0.36, 0.52, 0.2), Vector3(0.6, 0.72, 0.14)], 0.017)
	for m: Vector3 in [Vector3(-0.5, 1.5, 0.13), Vector3(0.62, 0.72, 0.13)]:
		for i in 4:
			o.tubo([m, m + Vector3(sp(r, 0.03) + 0.025 * (i - 1.5), 0.09 if m.x < 0 else -0.1, 0.04)], [0.009, 0.006], 3, os, 0.05)
	o.parte("gambe")
	osso.call([bac + Vector3(-0.12, 0, 0.05), Vector3(-0.26, 0.42, 0.62)], 0.026)
	osso.call([Vector3(-0.26, 0.42, 0.62), Vector3(-0.3, 0.05, 0.92)], 0.021)
	osso.call([bac + Vector3(0.12, 0, 0.05), Vector3(0.24, 0.1, 0.74)], 0.026)
	osso.call([Vector3(0.24, 0.1, 0.74), Vector3(0.32, 0.05, 1.18)], 0.021)
	for m: Vector3 in [Vector3(-0.3, 0.03, 0.93), Vector3(0.32, 0.05, 1.19)]:
		o.tubo([m, m + Vector3(0, 0.02, 0.09), m + Vector3(0.01, 0.0, 0.18)], [0.03, 0.028, 0.012], 5, os, 0.08)
	o.parte("stracci")
	o.tubo([bac + Vector3(0, 0.06, 0), bac + Vector3(0, -0.04, 0.04), bac + Vector3(0.02, -0.1, 0.2)], [0.2, 0.25, 0.22], 9, Color(0.16, 0.13, 0.1), 0.14, false)
	for i in 5:
		nastro(o, [bac + Vector3((i - 2) * 0.09, 0.0, 0.16), bac + Vector3((i - 2) * 0.11, -0.06, 0.34), bac + Vector3((i - 2) * 0.13, -0.12, 0.45 + sp(r, 0.08))], 0.1, Color(0.17, 0.14, 0.11), Vector3.UP)
	if cols.is_empty():
		cols.append(["b", Vector2(0, -0.1), Vector2(1.1, 0.12), 0.0])
	o.segna_disegno(0)


static func _paglia_marcia(o: W3DBuilder, r: RandomNumberGenerator, _c: Array, _l: Array, _v: Dictionary) -> void:
	var col := Color(0.34, 0.29, 0.14)
	o.parte("strame")
	for i in 3:
		o.palla(giro(TAU * i / 3.0 + r.randf(), 0.22, 0.02), Vector3(r.randf_range(0.3, 0.42), 0.09, r.randf_range(0.26, 0.36)), k(col, r.randf_range(0.6, 0.85)), 8, 3, 0.12)
	o.parte("fili")
	for i in 34:
		var c := giro(r.randf() * TAU, sqrt(r.randf()) * 0.5, r.randf_range(0.04, 0.13))
		var a := r.randf() * TAU
		var l := r.randf_range(0.16, 0.34)
		nastro(o, [c, c + giro(a, l * 0.5, r.randf_range(0.0, 0.06)), c + giro(a + sp(r, 0.4), l, -0.03)], 0.035, k(col, r.randf_range(0.8, 1.6)), Vector3.UP)
	o.segna_disegno(0)


static func incavo(o: W3DBuilder, c: Vector3, n: Vector3, w: float, h: float, gira: float, col: Color) -> void:
	var z := n.normalized()
	var x := Vector3.UP.cross(z).normalized() if absf(z.y) < 0.9 else Vector3.RIGHT
	var b := Basis(x, z.cross(x), z) * Basis(Vector3.BACK, gira)
	for e: Array in [[1.35, 0.05, 0.0, k(col, 1.18)], [1.0, 0.03, 0.022, NERO]]:
		var cc: Array = []
		for i in 7:
			var a := TAU * i / 7.0
			cc.append(Vector2(cos(a) * w, sin(a) * h) * float(e[0]) * o.rn.randf_range(0.86, 1.1))
		o.lastra(Transform3D(b, c + z * float(e[2])), cc, float(e[1]), e[3])


static func volto(o: W3DBuilder, c: Vector3, n: Vector3, s: float, col: Color) -> void:
	o.parte("nodi")
	var z := n.normalized()
	var x := Vector3.UP.cross(z).normalized()
	var g := o.rn.randf_range(-0.12, 0.12)
	incavo(o, c + x * s * 0.42 + Vector3(0, s * 0.34, 0) - z * s * 0.1, z + x * 0.35, s * 0.17, s * 0.2, 0.3 + g, col)
	incavo(o, c - x * s * 0.4 + Vector3(0, s * 0.46, 0) - z * s * 0.1, z - x * 0.35, s * 0.12, s * 0.26, -0.35 + g, col)
	incavo(o, c + x * s * 0.05 - Vector3(0, s * 0.52, 0), z, s * 0.2, s * 0.4, g * 2.0, col)


static func teschietto(o: W3DBuilder, c: Vector3, b: Basis, s: float, corna := 0.0) -> void:
	o.parte("teschio")
	var os := Color(0.58, 0.54, 0.44)
	var m := func(x: float, y: float, z: float) -> Vector3: return c + b * (Vector3(x, y, z) * s)
	o.tubo([m.call(0, 0.05, -0.28), m.call(0, 0.08, -0.12), m.call(0, 0.05, 0.1), m.call(0, -0.04, 0.36), m.call(0, -0.12, 0.62), m.call(0, -0.15, 0.7)], [0.1 * s, 0.24 * s, 0.24 * s, 0.13 * s, 0.09 * s, 0.05 * s], 7, os, 0.04, true, 0.0)
	for e: float in [-1.0, 1.0]:
		o.palla(m.call(e * 0.17, 0.08, 0.13), Vector3(0.085, 0.09, 0.1) * s, NERO, 6, 4, 0.03)
		if corna > 0.0:
			o.tubo([m.call(e * 0.14, 0.18, -0.1), m.call(e * 0.42 * corna, 0.4 * corna, -0.16), m.call(e * 0.4 * corna, 0.78 * corna, 0.05)], [0.07 * s, 0.05 * s, 0.0], 5, k(os, 0.75), 0.05)
	o.palla(m.call(0, -0.03, 0.62), Vector3(0.05, 0.05, 0.06) * s, NERO, 5, 3, 0.0)


static func dita(o: W3DBuilder, c: Vector3, fuori: Vector3, s: float, giu := 0.8, n := 4) -> void:
	o.parte("dita")
	var pelle := Color(0.36, 0.35, 0.31)
	var f := fuori.normalized()
	var x := f.cross(Vector3.UP).normalized()
	for i in n:
		var l: float = [0.8, 1.0, 0.94, 0.72][i % 4]
		var p := c + x * (i - (n - 1) * 0.5) * s * 0.3
		o.tubo([p - f * s * 0.35 + Vector3(0, s * 0.02, 0), p + Vector3(0, s * 0.12, 0), p + f * s * 0.3 * l + Vector3(0, -s * giu * 0.35 * l, 0), p + f * s * 0.34 * l + Vector3(0, -s * giu * l, 0)], [s * 0.11, s * 0.125, s * 0.1, s * 0.06], 5, k(pelle, 0.9 + 0.1 * (i % 2)), 0.06)
		o.palla(p + f * s * 0.4 * l + Vector3(0, -s * giu * l, 0), Vector3(0.06, 0.09, 0.06) * s, Color(0.1, 0.08, 0.07), 4, 3, 0.0)


static func amuleto(o: W3DBuilder, r: RandomNumberGenerator, su: Vector3, l: float, s: float) -> void:
	o.parte("amuleto")
	var p := su + Vector3(sp(r, 0.05), -l, sp(r, 0.05))
	o.tubo([su, p], [0.012, 0.012], 3, CORDA, 0.0, false)
	var g := giro(r.randf() * TAU, 1.0)
	var col := Color(0.34, 0.27, 0.17)
	var corpo := p - Vector3(0, s * 0.62, 0)
	o.tubo([p, corpo], [s * 0.055, s * 0.06], 4, col, 0.1)
	o.tubo([p - g * s * 0.42 - Vector3(0, s * 0.16, 0), p - Vector3(0, s * 0.26, 0), p + g * s * 0.38 - Vector3(0, s * 0.34, 0)], [0.012, s * 0.05, 0.012], 4, col, 0.1)
	for e: float in [-1.0, 1.0]:
		o.tubo([corpo, corpo + g * e * s * 0.26 - Vector3(0, s * 0.42, 0)], [s * 0.05, 0.012], 4, col, 0.1)
	o.palla(p - Vector3(0, s * 0.04, 0), Vector3.ONE * s * 0.13, Color(0.5, 0.45, 0.35), 6, 4, 0.08)
	legatura(o, p - Vector3(0, s * 0.27, 0), Vector3.UP, s * 0.08, 1, Color(0.33, 0.08, 0.07))


static func catena(o: W3DBuilder, a: Vector3, b: Vector3, s: float, col: Color, pancia := 0.0) -> void:
	o.parte("catena")
	var n := maxi(2, int(a.distance_to(b) * (1.0 + pancia) / (s * 1.5)))
	var pp: Array = []
	for i in n + 1:
		var u := float(i) / n
		pp.append(a.lerp(b, u) - Vector3(0, sin(PI * u) * pancia, 0))
	for i in n:
		var c: Vector3 = ((pp[i] as Vector3) + (pp[i + 1] as Vector3)) * 0.5
		var d := ((pp[i + 1] as Vector3) - (pp[i] as Vector3)).normalized()
		var x := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP).normalized()
		if i % 2 == 1:
			x = d.cross(x)
		var y := x * s * 0.42
		var l := d * s * 0.98
		var g: Array = [c - l, c - l * 0.45 + y, c + l * 0.45 + y, c + l, c + l * 0.45 - y, c - l * 0.45 - y, c - l]
		o.tubo(g, [s * 0.15, s * 0.15, s * 0.15, s * 0.15, s * 0.15, s * 0.15, s * 0.15], 3, k(col, o.rn.randf_range(0.8, 1.2)), 0.0, false, 0.0)


static func foglia(o: W3DBuilder, c: Vector3, d: Vector3, l: float, col: Color) -> void:
	var x := d.cross(Vector3(o.rn.randf_range(-0.6, 0.6), 1.0, o.rn.randf_range(-0.6, 0.6))).normalized() * l * 0.36
	var m := c + d * l * 0.55
	o._prim(col, Vector3.ZERO)
	o.quad(c, m + x, c + d * l - Vector3(0, l * 0.15, 0), m - x, o.shade(col, 0.0))
	o._end()


static func annegato(o: W3DBuilder, r: RandomNumberGenerator, c: Vector3, s: float, acqua: Color) -> void:
	o.parte("sotto l'acqua")
	var g := r.randf() * TAU
	var b := Basis(Vector3.UP, g)
	for i in 9:      # capelli
		var a := PI + (i - 4) * 0.42
		var d := b * giro(a + PI / 2, 1.0)
		var x := d.cross(Vector3.UP) * s * 0.09
		var f := c + d * s * r.randf_range(1.5, 2.1) + x * sp(r, 4.0)
		o.tri(c + d * s * 0.5 - x + Vector3(0, 0.003, 0), c + d * s * 0.5 + x + Vector3(0, 0.003, 0), f + Vector3(0, 0.003, 0), k(acqua, 0.4))
	var pelle := acqua.lerp(Color(0.5, 0.52, 0.44), 0.32)
	for i in 10:
		var a := TAU * i / 10.0
		var e := TAU * (i + 1) / 10.0
		o.tri(c + Vector3(0, 0.007, 0), c + b * Vector3(cos(a) * 0.66 * s, 0.006, sin(a) * 0.95 * s), c + b * Vector3(cos(e) * 0.66 * s, 0.006, sin(e) * 0.95 * s), pelle)
	for q: Array in [[-0.27, -0.1, 0.15, 0.13], [0.25, -0.16, 0.12, 0.17], [0.03, 0.5, 0.16, 0.2]]:
		for i in 7:
			var a := TAU * i / 7.0
			var e := TAU * (i + 1) / 7.0
			var m := Vector3(q[0], 0.0, q[1]) * s
			o.tri(c + b * m + Vector3(0, 0.012, 0), c + b * (m + Vector3(cos(a) * q[2], 0, sin(a) * q[3]) * s) + Vector3(0, 0.012, 0), c + b * (m + Vector3(cos(e) * q[2], 0, sin(e) * q[3]) * s) + Vector3(0, 0.012, 0), k(acqua, 0.35))


static func _lame(o: W3DBuilder, r: RandomNumberGenerator, c: Vector3, n: int, h: float, col: Color) -> void:
	for i in n:
		var a := TAU * i / n + sp(r, 0.5)
		var hh := h * r.randf_range(0.6, 1.1)
		var p := c + giro(a, 0.08 + 0.1 * r.randf())
		var d := giro(a, 1.0)
		var f := d * h * r.randf_range(0.12, 0.34)
		nastro(o, [p, p + f * 0.35 + Vector3(0, hh * 0.6, 0), p + f + Vector3(0, hh * 0.95, 0), p + f * 1.9 + Vector3(0, hh * (0.78 if i % 3 == 0 else 1.06), 0)], 0.075, k(col, r.randf_range(0.75, 1.25)), d)


static func _tocco(tipo: String, n: int, o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var n0 := o.v.size()
	match tipo:
		"pozzo":
			if n == 1:
				dita(o, Vector3(-0.42, 0.8, 0.98), Vector3(-0.35, 0, 1), 0.24)
		"tomba_aperta":
			if n % 2 == 0:
				dita(o, Vector3(0.6, 0.1, 0.5), Vector3(1, 0, 0.1), 0.22, 0.4)
		"cassa":
			if n == 2:      # qualcosa dentro ha i capelli lunghi
				o.parte("capelli")
				for i in 7:
					var p := Vector3(-0.12 + i * 0.04, 0.0, 0.0)
					nastro(o, [Vector3(p.x, 0.95, 0.36), Vector3(p.x + 0.02, 0.8, 0.52), Vector3(p.x + sp(r, 0.05), 0.42, 0.5), Vector3(p.x + sp(r, 0.08), 0.2 + 0.1 * r.randf(), 0.52)], 0.035, Color(0.07, 0.055, 0.05), Vector3.BACK)
		"carro":
			if n % 2 == 0:      # un corpo sotto il telo: i piedi sporgono dalla sponda dietro
				o.parte("sudario")
				o.tubo([Vector3(0.62, 1.2, 0.05), Vector3(0.35, 1.26, 0.05), Vector3(-0.3, 1.2, 0.04), Vector3(-0.95, 1.16, 0.02), Vector3(-1.28, 1.13, 0.0)], [0.13, 0.19, 0.24, 0.17, 0.12], 8, Color(0.42, 0.39, 0.32), 0.07)
				for x: float in [0.4, -0.25, -0.85]:
					legatura(o, Vector3(x, 1.21, 0.04), Vector3.RIGHT, 0.23, 1)
				for e: float in [-1.0, 1.0]:
					o.tubo([Vector3(-1.2, 1.12, e * 0.07), Vector3(-1.42, 1.1, e * 0.08), Vector3(-1.46, 1.27, e * 0.11)], [0.06, 0.055, 0.035], 5, Color(0.4, 0.38, 0.33), 0.05)
		"panca":
			if n == 2:      # una bambola seduta, girata verso chi arriva
				o.parte("bambola")
				var c := Vector3(-0.5, 0.56, 0.02)
				o.tubo([c, c + Vector3(0, 0.12, 0), c + Vector3(0.01, 0.24, 0)], [0.1, 0.08, 0.035], 7, Color(0.32, 0.1, 0.09), 0.08)
				o.palla(c + Vector3(0.03, 0.32, 0.01), Vector3(0.075, 0.085, 0.075), Color(0.52, 0.47, 0.38), 8, 5, 0.03)
				for e: float in [-1.0, 1.0]:
					o.palla(c + Vector3(0.03 + e * 0.03, 0.33, 0.075), Vector3.ONE * (0.017 if e > 0 else 0.012), NERO, 5, 3, 0.0)
					o.tubo([c + Vector3(e * 0.05, 0.03, 0.05), c + Vector3(e * 0.07, 0.02, 0.2), c + Vector3(e * 0.08, -0.1, 0.24)], [0.03, 0.026, 0.02], 5, Color(0.46, 0.41, 0.33), 0.05)
		"legnaia":
			if n == 2:
				teschietto(o, Vector3(-0.1, 1.24, -0.2), Basis(Vector3.UP, 0.5), 0.36, 0.9)
	o.segna_disegno(n0)


static func _ramo(o: W3DBuilder, r: RandomNumberGenerator, da: Vector3, dir: Vector3, l: float, rad: float, liv: int, col: Color, giu := 0.12) -> void:
	var x := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := dir.cross(x)
	var g := x * sp(r, l * 0.2) + y * sp(r, l * 0.14)
	var m1 := da + dir * l * 0.36 + g
	var m2 := da + dir * l * 0.7 - g * 0.5 + Vector3(0, -giu * l * 0.2, 0)
	var e := da + dir * l + g * 0.6 + Vector3(0, -giu * l, 0)
	var lati := 4 if liv >= 2 else 3
	o.tubo([da, m1, m2, e] if liv > 0 else [da, m1, e], [rad, rad * 0.8, rad * 0.62, rad * 0.4] if liv > 0 else [rad, rad * 0.7, 0.0], lati, col, 0.1, liv > 0)
	if liv <= 0:
		return
	for i in 3:
		if liv == 1 and i == 0:
			continue
		var s: Vector3 = [m1, m2, e][i]
		var a := r.randf() * TAU
		var nd := (dir * 0.9 + (x * cos(a) + y * sin(a)) * 0.85 + Vector3(0, 0.12, 0)).normalized()
		_ramo(o, r, s, nd, l * r.randf_range(0.5, 0.66), rad * [0.5, 0.48, 0.42][i], liv - 1, col, giu)


static func _artigli(o: W3DBuilder, r: RandomNumberGenerator, n: int, dentro: float, fuori: float, rad: float, alto: float, col: Color) -> void:
	o.parte("radici")
	for q in n:
		var a := TAU * q / n + sp(r, 0.35)
		var d := fuori * r.randf_range(0.75, 1.2)
		o.tubo([giro(a, dentro * 0.5, alto), giro(a, dentro * 1.1, alto * 0.62), giro(a + sp(r, 0.2), d * 0.68, alto * 0.42), giro(a + sp(r, 0.3), d, -0.08)], [rad, rad * 0.85, rad * 0.62, rad * 0.15], 5, k(col, r.randf_range(0.9, 1.1)), 0.1, false)


static func _albero_secco(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, vec: Dictionary) -> void:
	var h := r.randf_range(3.2, 5.6)
	if not vec.is_empty():
		h = clampf(ingombro(vec, Vector3.ONE).y * 0.78, 3.2, 5.6)
	var bark := Color(0.15, 0.11, 0.09)
	var lean := giro(r.randf() * TAU, r.randf_range(0.3, 0.8))
	var gobba := lean.normalized().cross(Vector3.UP) * r.randf_range(0.2, 0.45)
	o.parte("tronco")
	var p1 := Vector3(0, h * 0.2, 0) + gobba * 0.4
	var p2 := Vector3(0, h * 0.42, 0) + gobba + lean * 0.2
	var p3 := Vector3(0, h * 0.62, 0) + gobba * 0.4 + lean * 0.8
	var p4 := Vector3(0, h * 0.78, 0) + lean * 1.3
	o.tubo([Vector3.ZERO, Vector3(0, 0.22, 0), p1, p2, p3, p4], [0.52, 0.38, 0.31, 0.27, 0.19, 0.12], 6, bark, 0.12)
	o.parte("costole")      # la scorza torta che sale sul tronco
	for i in 2:
		var a := TAU * i / 2.0 + r.randf()
		o.tubo([giro(a, 0.36, 0.05), p1 + giro(a + 0.5, 0.27), p2 + giro(a + 1.0, 0.22), p3 + giro(a + 1.5, 0.13)], [0.12, 0.09, 0.075, 0.03], 4, k(bark, 1.15), 0.12, false)
	_artigli(o, r, 4, 0.42, 1.25, 0.17, 0.34, bark)
	for i in 4:
		o.parte("ramo")
		var a := TAU * i / 4.0 + sp(r, 0.6)
		var da: Vector3 = [p2, p3, p3, p4][i]
		_ramo(o, r, da, giro(a, 1.0, r.randf_range(0.45, 1.0)).normalized(), h * r.randf_range(0.27, 0.38), [0.13, 0.12, 0.1, 0.09][i], 2 if i > 0 else 1, bark, 0.16)
	var n := int(vec.get("n", 0))
	if n % 5 == 1:
		volto(o, p1.lerp(p2, 0.45) + Vector3(0, 0, 0.27), Vector3(0, 0, 1), 0.42, bark)
	elif n % 5 == 3:      # moncone tagliato, e quello che ci hanno appeso
		var m := p2 + giro(0.9, 0.9, 0.35)
		o.parte("moncone")
		o.tubo([p2, p2 + giro(0.9, 0.5, 0.25), m], [0.14, 0.1, 0.075], 5, bark, 0.08)
		amuleto(o, r, m - giro(0.9, 0.12, 0.06), 0.35, 0.42)
	cols.append(["c", Vector2.ZERO, 0.5])
	o.segna_disegno(0)


static func _quercia(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, vec: Dictionary) -> void:
	var bark := Color(0.17, 0.11, 0.075)
	var h := r.randf_range(0.9, 1.3)
	if not cols.is_empty():
		h = float(cols[0][2]) / 0.6
	var top := Vector3(sp(r, 0.4), 2.35 * h, sp(r, 0.4))
	var gob := Vector3(sp(r, 0.25), 1.15 * h, sp(r, 0.25))
	o.parte("tronco")
	o.tubo([Vector3.ZERO, Vector3(0, 0.28 * h, 0), gob, gob.lerp(top, 0.6), top], [0.66 * h, 0.5 * h, 0.42 * h, 0.4 * h, 0.44 * h], 8, bark, 0.1)
	o.parte("costole")
	for i in 4:
		var a := TAU * i / 4.0 + sp(r, 0.3)
		o.tubo([giro(a, 0.5 * h, 0.03), gob + giro(a + 0.35, 0.38 * h), top + giro(a + 0.7, 0.36 * h)], [0.13 * h, 0.1 * h, 0.08 * h], 4, k(bark, 1.14 if i % 2 == 0 else 0.86), 0.12, false)
	_artigli(o, r, 5, 0.52 * h, 1.35 * h, 0.2 * h, 0.4 * h, bark)
	for q in 4:      # rami maestri che si aprono nella chioma
		var a := TAU * q / 4.0 + sp(r, 0.4)
		o.parte("ramo")
		o.tubo([top - Vector3(0, 0.15 * h, 0), top + giro(a, 0.55 * h, 0.5 * h), top + giro(a + 0.25, 1.35 * h, 0.75 * h), top + giro(a + 0.1, 1.9 * h, 1.3 * h)], [0.28 * h, 0.2 * h, 0.14 * h, 0.06 * h], 5, bark, 0.1)
	# chioma a due piani di masse tonde, con dei vuoti da cui si vedono i rami
	var n := r.randi_range(6, 7)
	var masse: Array = []
	for q in n:
		var a2 := TAU * q / n + sp(r, 0.25)
		masse.append([Vector3(cos(a2) * 1.65 * h, (3.45 + sp(r, 0.35)) * h, sin(a2) * 1.65 * h), r.randf_range(1.05, 1.5) * h, 0.0])
	for q in 4:
		var a2 := TAU * q / 4.0 + r.randf()
		masse.append([Vector3(cos(a2) * 0.85 * h, (4.45 + sp(r, 0.25)) * h, sin(a2) * 0.85 * h), r.randf_range(1.05, 1.35) * h, 0.6])
	for q: Array in masse:
		var leaf := Color(0.06, 0.2, 0.07).lerp(Color(0.16, 0.32, 0.1), clampf(r.randf() * 0.6 + float(q[2]) * 0.6, 0.0, 1.0))
		o.parte("chioma")
		var rr: float = q[1]
		o.palla(q[0], Vector3(rr, rr * 0.8, rr), k(leaf, r.randf_range(0.72, 1.18)), 7, 4, 0.06)
		var fuori := Vector3((q[0] as Vector3).x, 0, (q[0] as Vector3).z).normalized()
		for z in 1:
			var a3 := atan2(fuori.z, fuori.x) + r.randf_range(-0.9, 0.9)
			o.palla((q[0] as Vector3) + giro(a3, rr * 0.72, rr * r.randf_range(0.0, 0.5)), Vector3(1.0, 0.85, 1.0) * rr * r.randf_range(0.46, 0.6), leaf.lightened(r.randf() * 0.16), 6, 3, 0.06)
	var nv := int(vec.get("n", 0))
	if nv % 2 == 1:
		volto(o, gob + Vector3(0, 0.12 * h, 0.41 * h), Vector3(0, 0, 1), 0.62 * h, bark)
	else:
		for i in 2 if nv != 2 else 4:
			var a := 0.6 + i * 1.5 + sp(r, 0.3)
			amuleto(o, r, giro(a, 1.7 * h, 2.95 * h), r.randf_range(0.5, 1.0), r.randf_range(0.32, 0.46))
	cols.append(["c", Vector2.ZERO, 0.6 * h])
	o.segna_disegno(0)


static func _salice(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, vec: Dictionary) -> void:
	# chinato su se stesso, coi rami che cadono come capelli bagnati
	var col := Color(0.16, 0.13, 0.09)
	var leaf := Color(0.12, 0.2, 0.1).lerp(Color(0.2, 0.26, 0.1), r.randf() * 0.6)
	var curva := giro(r.randf() * TAU, 0.45)
	var top := Vector3(0.3, 2.9, 0.1) + curva
	o.parte("tronco")
	o.tubo([Vector3.ZERO, Vector3(0, 0.25, 0), Vector3(0.1, 1.0, 0.05) - curva * 0.6, Vector3(0.2, 2.0, 0.08) - curva * 0.2, top], [0.6, 0.45, 0.38, 0.33, 0.24], 7, col, 0.12)
	for i in 4:
		var a := TAU * i / 4.0 + r.randf()
		o.tubo([giro(a, 0.44, 0.04), Vector3(0.1, 1.0, 0.05) - curva * 0.6 + giro(a + 0.6, 0.34), Vector3(0.2, 2.0, 0.08) - curva * 0.2 + giro(a + 1.2, 0.28)], [0.12, 0.09, 0.05], 4, k(col, 1.15), 0.1, false)
	_artigli(o, r, 5, 0.45, 1.2, 0.17, 0.36, col)
	o.parte("ramo")
	for i in 3:
		var a := TAU * i / 3.0 + r.randf() * 0.6
		o.tubo([top - Vector3(0, 0.3, 0), top + giro(a, 0.6, 0.4), top + giro(a, 1.25, 0.6)], [0.18, 0.13, 0.07], 5, col, 0.1)
	var cen := Vector3(0.3, 3.75, 0.1) + curva * 0.5
	o.parte("chioma")
	o.palla(cen + Vector3(0, 0.15, 0), Vector3(1.5, 0.95, 1.5), leaf, 9, 4, 0.05)
	for i in 5:
		var a := TAU * i / 5.0 + sp(r, 0.3)
		o.palla(cen + giro(a, 1.05, r.randf_range(-0.1, 0.3)), Vector3(0.95, 0.62, 0.95) * r.randf_range(0.85, 1.1), leaf.lightened(r.randf() * 0.1), 7, 3, 0.06)
	o.parte("rami cadenti")
	for q in 28:
		var a := TAU * q / 28.0 + sp(r, 0.07)
		var d := r.randf_range(1.35, 1.95)
		var b := cen + giro(a, d, r.randf_range(-0.15, 0.25))
		var l := r.randf_range(1.7, 3.3)
		var f := giro(a, r.randf_range(0.15, 0.4))
		var tinta := k(leaf.lerp(Color(0.3, 0.32, 0.12), r.randf() * 0.4), r.randf_range(0.75, 1.2))
		nastro(o, [b, b + f * 0.7 + Vector3(0, -l * 0.3, 0), b + f + Vector3(0, -l * 0.68, 0), b + f * 0.8 + Vector3(sp(r, 0.1), -l, sp(r, 0.1))], r.randf_range(0.24, 0.36), tinta, giro(a, 1.0))
	if int(vec.get("n", 0)) % 5 == 2:
		volto(o, Vector3(0.12, 1.35, 0.4) - curva * 0.5, Vector3(0, 0, 1), 0.46, col)
	cols.append(["c", Vector2.ZERO, 0.55])
	o.segna_disegno(0)


static func _albero_gigante(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, vec: Dictionary) -> void:
	# un albero morto fatto di piu' fusti cresciuti l'uno sull'altro, con una bocca in cui si entrerebbe
	var col := Color(0.15, 0.1, 0.075)
	o.parte("tronco")
	o.tubo([Vector3.ZERO, Vector3(0, 0.5, 0), Vector3(0.15, 2.2, 0), Vector3(-0.1, 3.9, 0.1), Vector3(0.1, 5.1, 0)], [1.3, 1.0, 0.82, 0.68, 0.6], 9, col, 0.1)
	o.parte("fusti")
	for i in 6:
		var a := TAU * i / 6.0 + sp(r, 0.2)
		if absf(angle_difference(a, PI / 2)) < 0.42:
			a += 0.5
		o.tubo([giro(a, 1.35, -0.05), giro(a + 0.1, 0.95, 0.7), giro(a + 0.45, 0.78, 2.2), giro(a + 0.8, 0.62, 3.8), giro(a + 1.1, 0.5, 5.0)], [0.36, 0.33, 0.27, 0.23, 0.16], 5, k(col, r.randf_range(0.85, 1.25)), 0.1, false)
	_artigli(o, r, 8, 1.15, 2.7, 0.34, 0.6, col)
	o.parte("bocca")
	incavo(o, Vector3(0.03, 1.15, 1.02), Vector3(0, -0.05, 1), 0.34, 0.85, 0.08, col)
	incavo(o, Vector3(0.46, 2.75, 0.72), Vector3(0.4, 0, 1), 0.19, 0.24, 0.35, col)
	incavo(o, Vector3(-0.4, 3.0, 0.72), Vector3(-0.4, 0, 1), 0.13, 0.3, -0.3, col)
	for q in 6:
		var a := TAU * q / 6.0 + sp(r, 0.35)
		o.parte("ramo")
		_ramo(o, r, Vector3(0, 4.3 + 0.13 * q, 0) + giro(a, 0.35), giro(a, 1.0, r.randf_range(0.35, 0.9)).normalized(), r.randf_range(2.5, 3.4), 0.3, 2, col, 0.14)
	var n := int(vec.get("n", 0))
	if n % 3 != 0:      # appesi
		for i in 3:
			var a := 0.5 + i * 1.1
			o.parte("ramo")
			o.tubo([Vector3(0, 3.7, 0), giro(a, 1.3, 4.0), giro(a, 2.1, 3.9)], [0.2, 0.13, 0.06], 5, col, 0.1)
			amuleto(o, r, giro(a, 1.85, 3.88), r.randf_range(0.5, 1.2), r.randf_range(0.5, 0.75))
	cols.append(["c", Vector2.ZERO, 1.3])
	o.segna_disegno(0)


static func _lampione(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array, _v: Dictionary) -> void:
	# la torcia su palo approvata il 7 dic: stessa sagoma, lavorata meglio
	var lean := Vector3(sp(r, 0.14), 0, sp(r, 0.14))
	var top := Vector3(0, 2.0, 0) + lean
	o.parte("piede")
	for i in 6:
		var a := TAU * i / 6.0 + r.randf() * 0.4
		var s := r.randf_range(0.13, 0.2)
		roccia(o, giro(a, 0.22, 0.05), Vector3(s, s * 0.9, s), Color(0.27, 0.25, 0.24) * r.randf_range(0.8, 1.15), 5, 3, 6)
	o.parte("palo")
	o.tubo([Vector3.ZERO, Vector3(sp(r, 0.05), 0.7, sp(r, 0.05)) + lean * 0.2, Vector3(sp(r, 0.05), 1.4, sp(r, 0.05)) + lean * 0.6, top], [0.15, 0.125, 0.12, 0.1], 7, Color(0.3, 0.19, 0.11), 0.12)
	o.parte("corda")
	for y: float in [1.62, 1.7]:
		o.tubo([Vector3(0, y - 0.035, 0) + lean * 0.8, Vector3(0, y, 0) + lean * 0.8, Vector3(0, y + 0.035, 0) + lean * 0.8], [0.12, 0.15, 0.12], 8, CORDA, 0.03, false, 0.0)
	o.parte("cesto")
	var ferro := Color(0.12, 0.1, 0.08)
	o.tubo([top - Vector3(0, 0.05, 0), top + Vector3(0, 0.05, 0), top + Vector3(0, 0.2, 0)], [0.11, 0.17, 0.21], 8, ferro, 0.04)
	for i in 6:
		var d := giro(TAU * i / 6.0, 1.0)
		o.tubo([top + d * 0.18 + Vector3(0, 0.08, 0), top + d * 0.27 + Vector3(0, 0.3, 0), top + d * 0.3 + Vector3(0, 0.5 + 0.05 * r.randf(), 0), top + d * 0.37 + Vector3(0, 0.58, 0)], [0.026, 0.024, 0.02, 0.0], 4, ferro, 0.04)
	o.tubo([top + Vector3(0, 0.32, 0), top + Vector3(0, 0.37, 0)], [0.285, 0.295], 10, ferro, 0.02, false, 0.0)
	o.parte("fiamma")
	var f0 := top + Vector3(0, 0.2, 0)
	o.tubo([f0, f0 + Vector3(0, 0.18, 0), f0 + Vector3(sp(r, 0.06), 0.42, sp(r, 0.06)), f0 + Vector3(sp(r, 0.12), 0.74, sp(r, 0.12))], [0.17, 0.2, 0.12, 0.0], 7, Color(1.0, 0.45, 0.08, 0.15), 0.12)
	for i in 4:
		var a := 0.6 + TAU * i / 4.0
		o.tubo([f0 + giro(a, 0.11, 0.05), f0 + giro(a + 0.3, 0.2, 0.22), f0 + giro(a + 0.6, 0.17, r.randf_range(0.36, 0.52))], [0.075, 0.06, 0.0], 4, Color(0.95, 0.28, 0.05, 0.15), 0.1)
	o.tubo([f0 + Vector3(0, 0.1, 0), f0 + Vector3(0, 0.3, 0), f0 + Vector3(0, 0.56, 0)], [0.1, 0.09, 0.0], 5, Color(1.0, 0.85, 0.35, 0.15), 0.05)
	lamps.append(Vector4(top.x, top.y + 0.5, top.z, 1.5))
	cols.append(["c", Vector2.ZERO, 0.3])
	o.segna_disegno(0)


static func _lastra(o: W3DBuilder, r: RandomNumberGenerator, _c: Array, _l: Array, _v: Dictionary) -> void:
	var col := Color(0.27, 0.26, 0.26).lerp(Color(0.3, 0.29, 0.27), r.randf())
	o.parte("lastra")
	var t := Transform3D(Basis(Vector3.UP, sp(r, 0.2)), Vector3.ZERO)
	strati(o, t, [[0.0, tondo(o, 0.36, 9, 0.12)], [0.09, tondo(o, 0.35, 9, 0.1)], [0.13, tondo(o, 0.3, 9, 0.08)]], col, k(col, 1.12))
	o.parte("crepa")
	o.quad(t * Vector3(-0.22, 0.133, -0.1), t * Vector3(0.0, 0.134, 0.02), t * Vector3(0.18, 0.133, 0.12), t * Vector3(-0.01, 0.134, 0.055), k(col, 0.4))
	ciuffo(o, r, t * Vector3(0.32, 0, 0.12), 4, 0.17, Color(0.17, 0.19, 0.1), 0.6)
	o.segna_disegno(0)


static func _campo_di_grano(o: W3DBuilder, r: RandomNumberGenerator, cols: Array, _l: Array, vec: Dictionary) -> void:
	var m := ingombro(vec, Vector3(7.0, 2.4, 5.8))
	var w := m.x - 1.25
	var d := m.z - 1.25
	var righe := int(d / 0.5)
	for i in righe:
		var z := -d * 0.5 + (i + 0.5) * d / righe
		o.parte("solco")
		o.tubo([Vector3(-w * 0.5, 0.0, z), Vector3(0, 0.02, z + sp(r, 0.05)), Vector3(w * 0.5, 0.0, z)], [0.16, 0.18, 0.15], 6, Color(0.12, 0.085, 0.055), 0.12)
		o.parte("spighe")
		var n := int(w / 0.24)
		for j in n:
			var x := -w * 0.5 + (j + r.randf()) * w / n
			var b := Vector3(x, 0.05, z + sp(r, 0.08))
			var pie := Vector3(sp(r, 0.12) + 0.1, 0, sp(r, 0.1))
			var h := r.randf_range(0.62, 1.0)
			var wc := Color(0.6, 0.46, 0.16).lerp(Color(0.76, 0.6, 0.24), r.randf())
			var c := b + pie * 0.6 + Vector3(0, h, 0)
			nastro(o, [b, b + pie * 0.2 + Vector3(0, h * 0.6, 0), c], 0.05, k(wc, 0.8), Vector3.BACK)
			o.tubo([c - Vector3(0, 0.05, 0), c + pie * 0.25 + Vector3(0, 0.1, 0), c + pie * 0.75 + Vector3(0, 0.2, 0)], [0.022, 0.05, 0.0], 3, k(wc, 1.2), 0.08)
			if j % 3 == 0:
				nastro(o, [b, b + giro(r.randf() * TAU, 0.14, h * 0.5), b + giro(r.randf() * TAU, 0.3, h * 0.42)], 0.055, k(wc, 0.7))
	var hx := w * 0.5 + 0.5
	var hz := d * 0.5 + 0.5
	var cs := [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)]
	for s in 4:
		var a: Vector3 = cs[s]
		var b: Vector3 = cs[(s + 1) % 4]
		var l := a.distance_to(b)
		var n := roundi(l / 1.6)
		var pali: Array = []
		for i in n + 1:
			pali.append(a.lerp(b, float(i) / n))
		for i in n:
			var p: Vector3 = pali[i]
			var lean := Vector3(sp(r, 0.1), 0, sp(r, 0.1))
			o.parte("palo")
			o.tubo([p, p + Vector3(0, 0.85, 0) + lean, p + Vector3(0, 1.05 + sp(r, 0.08), 0) + lean], [0.1, 0.085, 0.02], 6, k(LEGNO, r.randf_range(0.85, 1.25)), 0.1)
			if s == 1 and i == n / 2:
				continue      # il varco
			var q: Vector3 = pali[i + 1]
			o.parte("traversa")
			for y: float in [0.38, 0.74]:
				asse(o, p + Vector3(0, y + sp(r, 0.05), 0), q + Vector3(0, y + sp(r, 0.05), 0), 0.06, 0.11, k(LEGNO, r.randf_range(0.9, 1.3)), Vector3.UP, 2, 0.12)
	for q: Array in cols:      # lo spaventapasseri dov'era
		if q[0] == "c" and absf((q[1] as Vector2).x) < 1.3 and absf((q[1] as Vector2).y) < 1.2 and float(q[2]) < 0.6:
			var n0 := o.v.size()
			_spaventapasseri(o, r, [], [], {})
			for i in range(n0, o.v.size()):
				o.v[i] += Vector3((q[1] as Vector2).x, 0, (q[1] as Vector2).y)
			break
	o.segna_disegno(0)


# ------------------------------------------------------------------ prigione

static func _corsi(o: W3DBuilder, r: RandomNumberGenerator, x0: float, x1: float, h: float, z: float, sp_: float, col: Color, alto := 0.42) -> void:
	# muro a corsi di pietre squadrate, sfalsate e un poco sporgenti
	var n := maxi(1, roundi(h / alto))
	for j in n:
		var x := x0 - (0.0 if j % 2 == 0 else 0.0)
		while x < x1 - 0.02:
			var w := r.randf_range(0.42, 0.72)
			if x1 - x - w < 0.25:
				w = x1 - x
			mattone(o, Transform3D(Basis.IDENTITY, Vector3(x + w * 0.5, j * h / n, z + sp(r, 0.012))), Vector3(w * 0.985, h / n * 0.985, sp_), k(col, r.randf_range(0.78, 1.12)))
			x += w


static func _barra(o: W3DBuilder, r: RandomNumberGenerator, a: Vector3, b: Vector3, rr: float) -> void:
	o.tubo([a, a.lerp(b, 0.5) + Vector3(sp(r, 0.012), 0, sp(r, 0.012)), b], [rr, rr, rr], 6, k(P_FERRO, r.randf_range(0.75, 1.2)), 0.05, true, 0.0)


static func _cella_sbarre(o: W3DBuilder, r: RandomNumberGenerator, _c: Array, _l: Array, vec: Dictionary) -> void:
	var w := 3.0
	var h := 1.7
	o.parte("pilastri")
	for sx: float in [-w * 0.5, w * 0.5]:
		for j in 4:
			concio(o, Transform3D(Basis(Vector3.UP, sp(r, 0.05)), Vector3(sx, j * h / 4.0, 0)), Vector3(0.3, h / 4.0, 0.36), k(P_MURO, r.randf_range(0.8, 1.12)), 0.1)
	o.parte("architrave")
	for i in 5:
		mattone(o, Transform3D(Basis.IDENTITY, Vector3(-1.32 + i * 0.66, h - 0.03, 0)), Vector3(0.65, 0.27, 0.36), k(P_MURO, r.randf_range(0.85, 1.1)))
	o.parte("soglia")
	for e: float in [-1.0, 1.0]:
		concio(o, Transform3D(Basis.IDENTITY, Vector3(e * 0.95, 0, 0)), Vector3(0.82, 0.17, 0.32), k(P_MURO, 0.85), 0.1)
	concio(o, Transform3D(Basis.IDENTITY, Vector3(0, -0.02, 0)), Vector3(1.06, 0.07, 0.34), k(P_MURO, 0.7), 0.1)
	o.parte("traverse")
	for y: float in [0.45, 1.0, 1.5]:
		for e: float in [-1.0, 1.0]:
			asse(o, Vector3(e * 0.52, y, 0), Vector3(e * 1.38, y, 0), 0.05, 0.1, k(P_FERRO, 0.85), Vector3.UP, 1, 0.03)
	for i in 12:
		var x := -w * 0.5 + 0.2 + (w - 0.4) * i / 11.0
		if absf(x) < 0.5:
			continue
		o.parte("sbarra")
		var pi := sp(r, 0.05) if r.randf() < 0.3 else 0.0
		_barra(o, r, Vector3(x, 0.15, 0), Vector3(x + pi, h - 0.02, 0), 0.042)
		for y: float in [0.45, 1.0, 1.5]:
			o.palla(Vector3(x, y, 0.045), Vector3(0.05, 0.05, 0.03), k(P_FERRO, 1.3), 5, 3, 0.0)
	o.parte("battente")      # aperto verso fuori
	for y: float in [0.3, 0.85, 1.45]:
		asse(o, Vector3(-0.5, y, 0.02), Vector3(-0.5, y, 0.92), 0.05, 0.1, k(P_FERRO, 0.9), Vector3.UP, 1, 0.03)
	for i in 6:
		_barra(o, r, Vector3(-0.5, 0.14, 0.05 + 0.17 * i), Vector3(-0.5, 1.6, 0.05 + 0.17 * i), 0.038)
	o.box(Transform3D(Basis.IDENTITY, Vector3(-0.5, 0.86, 0.86)), Vector3(0.12, 0.24, 0.16), Color(0.29, 0.18, 0.11), 0.05, 8)
	o.palla(Vector3(-0.43, 0.85, 0.86), Vector3(0.02, 0.035, 0.022), NERO, 5, 3, 0.0)
	if int(vec.get("n", 0)) == 2:      # due mani strette alle sbarre, e nessuno dietro
		for e: Array in [[0.81, 1.12], [1.06, 1.02]]:
			var c := Vector3(e[0], e[1], 0.0)
			o.parte("mano")
			for i in 4:
				o.tubo([c + Vector3(-0.06, 0.05 - i * 0.034, -0.03), c + Vector3(-0.02, 0.05 - i * 0.034, 0.062), c + Vector3(0.05, 0.045 - i * 0.034, 0.05)], [0.018, 0.02, 0.014], 4, Color(0.4, 0.38, 0.32), 0.05)
			o.tubo([c + Vector3(-0.06, 0.0, -0.03), c + Vector3(-0.03, -0.1, -0.16), c + Vector3(0.0, -0.2, -0.24)], [0.05, 0.034, 0.03], 6, Color(0.36, 0.34, 0.29), 0.06)
	o.segna_disegno(0)


static func _porta_cella(o: W3DBuilder, r: RandomNumberGenerator, _c: Array, _l: Array, vec: Dictionary) -> void:
	var legno := Color(0.14, 0.12, 0.09).lerp(Color(0.2, 0.14, 0.1), r.randf())
	o.parte("assi")
	for i in 6:
		var x := -0.52 + 0.208 * i
		if i == 2 or i == 3:      # sotto e sopra lo spioncino
			asse(o, Vector3(x, 0.02, 0), Vector3(x, 1.52, 0), 0.2, 0.12, k(legno, r.randf_range(0.8, 1.25)), Vector3.BACK, 2, 0.03)
			asse(o, Vector3(x, 1.86, 0), Vector3(x, 2.2, 0), 0.2, 0.12, k(legno, r.randf_range(0.8, 1.25)), Vector3.BACK, 1, 0.03)
		else:
			asse(o, Vector3(x, 0.02, 0), Vector3(x, 2.2, 0), 0.2, 0.12, k(legno, r.randf_range(0.8, 1.25)), Vector3.BACK, 2, 0.03)
	o.box(Transform3D(Basis.IDENTITY, Vector3(0, 1.69, -0.03)), Vector3(0.42, 0.36, 0.04), NERO, 0.0, 8)
	o.parte("bande")
	for y: float in [0.35, 1.1, 2.03]:
		asse(o, Vector3(-0.62, y, 0.075), Vector3(0.62, y + sp(r, 0.02), 0.075), 0.03, 0.11, k(P_FERRO, 0.85), Vector3.UP, 1, 0.03)
		for i in 6:
			o.palla(Vector3(-0.52 + 0.208 * i, y, 0.1), Vector3(0.028, 0.028, 0.02), k(P_FERRO, 1.35), 5, 3, 0.0)
	o.parte("spioncino")
	for x: float in [-0.13, 0.0, 0.13]:
		_barra(o, r, Vector3(x, 1.5, 0.05), Vector3(x, 1.88, 0.05), 0.018)
	o.parte("serratura")
	o.box(Transform3D(Basis.IDENTITY, Vector3(0.45, 0.88, 0.09)), Vector3(0.18, 0.24, 0.05), Color(0.29, 0.18, 0.11), 0.05, 8)
	o.palla(Vector3(0.45, 0.88, 0.118), Vector3(0.02, 0.035, 0.01), NERO, 5, 3, 0.0)
	o.tubo([Vector3(0.38, 1.35, 0.08), Vector3(0.38, 1.33, 0.15), Vector3(0.45, 1.24, 0.15), Vector3(0.52, 1.33, 0.15), Vector3(0.52, 1.35, 0.08)], [0.016, 0.016, 0.016, 0.016, 0.016], 4, P_FERRO, 0.0)
	o.parte("stipiti")
	for sx: float in [-0.74, 0.74]:
		for j in 5:
			concio(o, Transform3D(Basis(Vector3.UP, sp(r, 0.04)), Vector3(sx, j * 0.46, 0)), Vector3(0.18 + 0.05 * (j % 2), 0.455, 0.32), k(P_MURO, r.randf_range(0.82, 1.1)), 0.1)
	for i in 3:
		concio(o, Transform3D(Basis.IDENTITY, Vector3((i - 1) * 0.56, 2.28, 0)), Vector3(0.55, 0.25, 0.34), k(P_MURO, r.randf_range(0.85, 1.12)), 0.1)
	if int(vec.get("n", 0)) == 1:
		dita(o, Vector3(0.02, 1.53, 0.06), Vector3(0, 0, 1), 0.15, 0.9)
	else:      # graffi dal basso
		o.parte("graffi")
		for i in 4:
			o.quad(Vector3(-0.2 + i * 0.07, 0.95, 0.068), Vector3(-0.17 + i * 0.07, 0.95, 0.068), Vector3(-0.21 + i * 0.075, 0.55 + 0.05 * (i % 2), 0.068), Vector3(-0.215 + i * 0.075, 0.55, 0.068), k(LEGNO_C, 1.1))
	o.segna_disegno(0)


static func _muro_cella(o: W3DBuilder, r: RandomNumberGenerator, _c: Array, _l: Array, vec: Dictionary) -> void:
	o.parte("pietre")
	_corsi(o, r, -1.5, 1.5, 1.7, 0.0, 0.5, k(P_MURO, 0.92))
	o.parte("coronamento")
	var x := -1.54
	while x < 1.5:
		var w := minf(r.randf_range(0.6, 0.9), 1.54 - x)
		if 1.54 - x - w < 0.3:
			w = 1.54 - x
		concio(o, Transform3D(Basis.IDENTITY, Vector3(x + w * 0.5, 1.69, 0)), Vector3(w * 0.985, 0.15, 0.6), k(P_MURO, r.randf_range(1.2, 1.36)), 0.08)
		x += w
	muschio(o, Vector3(sp(r, 1.1), 0.06, 0.27), Vector3(0.3, 0.16, 0.1))
	o.parte("tacche")      # i giorni contati, poi non piu' contati
	var n := 17 if int(vec.get("n", 0)) == 1 else 8
	for i in n:
		var c := Vector3(-0.9 + (i % 9) * 0.075 + (i % 9) / 5 * 0.06, 1.05 - 0.24 * (i / 9), 0.267)
		o.box(Transform3D(Basis(Vector3.BACK, sp(r, 0.14) if i % 5 != 4 else 1.1), c), Vector3(0.018, 0.15, 0.012), k(P_MURO, 1.55), 0.0, 8)
	o.segna_disegno(0)


static func _ceppi_muro(o: W3DBuilder, r: RandomNumberGenerator, _c: Array, _l: Array, vec: Dictionary) -> void:
	o.parte("muro")
	_corsi(o, r, -1.1, 1.1, 2.6, -0.1, 0.2, k(P_MURO, 0.9), 0.44)
	o.parte("piastra")
	asse(o, Vector3(-0.85, 2.05, 0.03), Vector3(0.85, 2.05, 0.03), 0.05, 0.13, k(P_FERRO, 0.85), Vector3.UP, 1, 0.03)
	for sx: float in [-0.65, 0.65]:
		o.palla(Vector3(sx, 2.05, 0.07), Vector3(0.09, 0.09, 0.05), k(P_FERRO, 1.2), 7, 4, 0.03)
		var giu := Vector3(sx + sp(r, 0.08), 0.06, 0.42)
		catena(o, Vector3(sx, 2.0, 0.12), giu, 0.085, P_FERRO, 0.12)
		o.parte("ceppo")      # polsiera aperta
		var g: Array = []
		for i in 7:
			g.append(giu + giro(0.5 + i * 0.86, 0.12, 0.02))
		o.tubo(g, [0.026, 0.028, 0.028, 0.028, 0.028, 0.028, 0.026], 5, Color(0.32, 0.2, 0.13), 0.05, true, 0.0)
	o.parte("graffi")      # dove arrivavano le unghie
	for e: float in [-0.65, 0.65]:
		for i in 4:
			var x := e + (i - 1.5) * 0.045
			o.quad(Vector3(x, 1.62, 0.012), Vector3(x + 0.018, 1.62, 0.012), Vector3(x + sp(r, 0.04), 1.2 + 0.08 * (i % 2), 0.012), Vector3(x + sp(r, 0.04), 1.2, 0.012), k(P_MURO, 1.5))
	o.parte("macchia")
	for i in 9:
		var a := TAU * i / 9.0
		var b := TAU * (i + 1) / 9.0
		var f := func(q: float) -> Vector3: return Vector3(cos(q) * 0.85 * (1.0 + 0.2 * sin(q * 3.0)), 0.014, 0.42 + sin(q) * 0.34)
		o.tri(Vector3(0, 0.015, 0.42), f.call(a), f.call(b), Color(0.08, 0.05, 0.045))
	if int(vec.get("n", 0)) == 2:
		o.parte("mano")      # nel ceppo e' rimasta la mano
		var c := Vector3(-0.62, 0.07, 0.42)
		for i in 4:
			o.tubo([c, c + giro(0.6 + i * 0.28, 0.16, 0.04), c + giro(0.6 + i * 0.3, 0.27, -0.03)], [0.016, 0.014, 0.008], 4, Color(0.56, 0.52, 0.42), 0.05)
	o.segna_disegno(0)


static func _branda(o: W3DBuilder, r: RandomNumberGenerator, _c: Array, _l: Array, vec: Dictionary) -> void:
	var umido := Color(0.14, 0.12, 0.09)
	o.parte("telaio")
	for sz: float in [-0.4, 0.4]:
		asse(o, Vector3(-1.0, 0.38, sz), Vector3(1.0, 0.38, sz), 0.07, 0.1, k(umido, 1.2), Vector3.UP, 2, 0.08)
		for sx: float in [-0.88, 0.88]:
			asse(o, Vector3(sx, 0.0, sz * 1.05), Vector3(sx, 0.48, sz), 0.09, 0.09, umido, Vector3.RIGHT, 1, 0.1)
	o.parte("assi")
	for i in 8:
		var x := -0.87 + 0.25 * i
		asse(o, Vector3(x, 0.45, -0.43 + sp(r, 0.03)), Vector3(x + sp(r, 0.03), 0.45, 0.43 + sp(r, 0.03)), 0.21, 0.04, k(LEGNO, r.randf_range(0.7, 1.15)), Vector3.UP, 1, 0.06)
	o.parte("paglia")
	o.palla(Vector3(-0.05, 0.47, 0), Vector3(0.9, 0.09, 0.38), Color(0.36, 0.3, 0.14), 12, 4, 0.05)
	for i in 26:
		var p := Vector3(sp(r, 0.85), 0.52, sp(r, 0.36))
		var a := r.randf() * TAU
		nastro(o, [p, p + giro(a, 0.12, 0.05), p + giro(a + 0.4, 0.26, -0.03)], 0.028, k(Color(0.44, 0.36, 0.17), r.randf_range(0.7, 1.2)))
	var panno := Color(0.24, 0.19, 0.17)
	if int(vec.get("n", 0)) == 2:      # la coperta tiene ancora la forma di chi ci dormiva
		o.parte("coperta")
		o.tubo([Vector3(-0.62, 0.56, 0.02), Vector3(-0.5, 0.63, 0.02), Vector3(-0.36, 0.6, 0.03), Vector3(-0.18, 0.66, 0.05), Vector3(0.25, 0.65, 0.0), Vector3(0.62, 0.61, -0.03), Vector3(0.88, 0.64, -0.02), Vector3(0.96, 0.52, -0.02)], [0.03, 0.13, 0.1, 0.21, 0.2, 0.15, 0.12, 0.05], 9, panno, 0.07)
	else:
		o.parte("coperta")
		var g: Array = []
		for i in 6:
			g.append([Vector3(0.12 + i * 0.13, 0.57 + 0.035 * (i % 2), -0.4 + sp(r, 0.03)), Vector3(0.1 + i * 0.13 + sp(r, 0.03), 0.6 + 0.03 * ((i + 1) % 2), 0.05), Vector3(0.12 + i * 0.13, 0.5, 0.44), Vector3(0.13 + i * 0.13 + sp(r, 0.02), 0.26 + sp(r, 0.05), 0.47)])
		for i in 5:
			for j in 3:
				o.quad(g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1], k(panno, 1.0 if i % 2 == 0 else 0.85))
	o.segna_disegno(0)


static func _secchio(o: W3DBuilder, r: RandomNumberGenerator, _c: Array, _l: Array, _v: Dictionary) -> void:
	const N := 12
	var legno := Color(0.14, 0.12, 0.09).lerp(Color(0.2, 0.14, 0.1), r.randf())
	o.parte("doghe")
	for s in N:
		var a := TAU * s / N
		var b := TAU * (s + 1) / N
		var h := 0.4 + sp(r, 0.015)
		var cc := k(legno, r.randf_range(0.8, 1.3))
		o.quad(giro(a, 0.21), giro(b, 0.21), giro(b, 0.28, h), giro(a, 0.28, h), cc)
		o.quad(giro(a, 0.28, h), giro(b, 0.28, h), giro(b, 0.25, h), giro(a, 0.25, h), k(cc, 1.4))
		o.quad(giro(a, 0.25, h), giro(b, 0.25, h), giro(b, 0.235, 0.27), giro(a, 0.235, 0.27), k(cc, 0.45))
		o.tri(Vector3(0, 0.29, 0), giro(a, 0.24, 0.29), giro(b, 0.24, 0.29), Color(0.05, 0.075, 0.065))
	o.parte("cerchi")
	for y: float in [0.09, 0.31]:
		var rr := 0.217 + 0.175 * y
		o.tubo([Vector3(0, y - 0.022, 0), Vector3(0, y + 0.022, 0)], [rr, rr + 0.007], N, P_FERRO, 0.0, false, 0.0)
	o.parte("manico")
	o.tubo([Vector3(-0.29, 0.37, 0), Vector3(-0.3, 0.36, 0.14), Vector3(-0.15, 0.32, 0.3), Vector3(0.1, 0.31, 0.32), Vector3(0.29, 0.36, 0.16), Vector3(0.29, 0.37, 0)], [0.012, 0.012, 0.016, 0.016, 0.012, 0.012], 4, P_FERRO, 0.0)
	o.segna_disegno(0)


static func _grata_scolo(o: W3DBuilder, r: RandomNumberGenerator, _c: Array, _l: Array, vec: Dictionary) -> void:
	o.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0)), Vector3(1.24, 0.03, 1.24), Color(0.012, 0.016, 0.016), 0.0, 8)
	o.parte("cornice")
	for i in 4:
		var b := Basis(Vector3.UP, i * PI / 2)
		for e: float in [-0.35, 0.35]:
			concio(o, Transform3D(b, b * Vector3(e, 0.0, 0.66)), Vector3(0.7, 0.07, 0.2), k(P_MURO, r.randf_range(0.7, 0.95)), 0.1)
	o.parte("grata")
	for i in 6:
		var x := -0.5 + i * 0.2
		if i == 3:      # una sbarra manca, forzata da sotto
			_barra(o, r, Vector3(x, 0.05, -0.58), Vector3(x + 0.02, 0.06, -0.2), 0.035)
			o.tubo([Vector3(x + 0.02, 0.06, -0.2), Vector3(x + 0.1, 0.16, 0.0), Vector3(x + 0.24, 0.24, 0.06)], [0.035, 0.034, 0.03], 6, k(P_FERRO, 0.9), 0.05)
			continue
		_barra(o, r, Vector3(x, 0.05, -0.58), Vector3(x, 0.05, 0.58), 0.035)
	for z: float in [-0.3, 0.32]:
		asse(o, Vector3(-0.58, 0.035, z), Vector3(0.58, 0.035, z), 0.06, 0.03, k(P_FERRO, 0.8), Vector3.UP, 1, 0.02)
	if int(vec.get("n", 0)) == 2:
		dita(o, Vector3(0.1, 0.09, 0.62), Vector3(0, 0, 1), 0.17, 0.15)
	o.segna_disegno(0)


static func _pozza_acqua(o: W3DBuilder, r: RandomNumberGenerator, _c: Array, _l: Array, vec: Dictionary) -> void:
	var s := ingombro(vec, Vector3(2.4, 0, 2.4)).x * 0.37
	_pozza(o, r, Vector2(s, s * 0.82), Color(0.06, 0.1, 0.105), Color(0.13, 0.13, 0.12), 16)
	var n1 := o.v.size()
	for i in 4:
		var a := r.randf() * TAU
		var z := r.randf_range(0.07, 0.15)
		o.parte("sasso")
		roccia(o, Vector3(cos(a) * s * 1.08, 0.02, sin(a) * s * 0.9), Vector3(z, z * 0.6, z), k(P_MURO, 0.85), 5, 3, 6)
	o.segna_disegno(n1)
