class_name NaturaGotica
extends RefCounted
## LA NATURA RIMASTA VECCHIA, rifatta gotica (29 dic): campo di grano marcio, grande albero morto, albero bruciato, carcassa,
## bocca di lava, pira, cumulo di cenere. Stessi ingombri, collisioni e luci delle scene di sempre. Si cuociono con
## alberi_costruisci.gd -> scenes/oggetti_nuovi/.

const F := preload("res://scripts/fabbrica_oggetti.gd")
const PAGLIA := Color(0.345, 0.268, 0.138)
const TERRA := Color(0.100, 0.074, 0.054)
const LEGNO := Color(0.205, 0.158, 0.118)
const NERO := Color(0.022, 0.018, 0.017)
const OSSO := Color(0.300, 0.268, 0.200)
const CARBONE := Color(0.058, 0.050, 0.047)
const ARSO := Color(0.112, 0.102, 0.100)      # carbone imbiancato dalla cenere: nero puro non si leggerebbe sulla terra scura
const CUOIO := Color(0.118, 0.080, 0.058)
const BASALTO := Color(0.128, 0.112, 0.110)
const FUSO := Color(0.42, 0.075, 0.012, 0.74)
const BRACE := Color(0.46, 0.105, 0.026, 0.76)


static func _k(c: Color, f: float) -> Color:
	return Color(c.r * f, c.g * f, c.b * f, c.a)


static func _g(a: float, d: float, y := 0.0) -> Vector3:
	return Vector3(cos(a) * d, y, sin(a) * d)


static func fai(tipo: String, o: W3DBuilder, r: RandomNumberGenerator, vec: Dictionary) -> void:
	match tipo:
		"campo_di_grano": _grano(o, r, vec)
		"albero_gigante": _gigante(o, r, vec)
		"albero_bruciato": _bruciato(o, r)
		"carcassa_gigante": _carcassa(o, r)
		"bocca_di_lava": _lava(o, r)
		"pira": _pira(o, r)
		"cumulo_di_cenere": _cenere(o, r)
	o.segna_disegno(0)


## la vena del legno e della paglia corre nel verso dato (materiale 10)
static func vena(o: W3DBuilder, da: int, d: Vector3) -> void:
	o.tagged = true
	var m := o.mats()
	var v := d.normalized()
	for q in range(da, o.v.size()):
		m[q * 4] = v.x
		m[q * 4 + 1] = v.y
		m[q * 4 + 2] = v.z
		m[q * 4 + 3] = 10.0
	o.mt = m


static func palo(o: W3DBuilder, a: Vector3, b: Vector3, ra: float, rb: float, n: int, col: Color) -> void:
	var da := o.v.size()
	o.tubo([a, a.lerp(b, 0.5) + Vector3(o.rn.randf_range(-0.5, 0.5), 0, o.rn.randf_range(-0.5, 0.5)) * ra, b], [ra, (ra + rb) * 0.52, rb], n, col, 0.10)
	vena(o, da, b - a)


## IL GRANO: marcito in piedi. Ciuffi scuri che pendono tutti dalla stessa parte, spighe vuote, un sentiero calpestato che
## arriva allo spaventapasseri; attorno paletti appuntiti
static func _grano(o: W3DBuilder, r: RandomNumberGenerator, vec: Dictionary) -> void:
	var m := F.ingombro(vec, Vector3(7.0, 2.4, 5.8))
	var w := m.x - 1.25
	var d := m.z - 1.25
	var centro := Vector2(0, 0)
	var spavento := false
	for q: Array in vec["cols"]:
		if q[0] == "c" and absf((q[1] as Vector2).x) < 1.3 and absf((q[1] as Vector2).y) < 1.2 and float(q[2]) < 0.6:
			centro = q[1]
			spavento = true
	_ciuffi(o, r, w, d, centro, true)
	var hx := w * 0.5 + 0.5
	var hz := d * 0.5 + 0.5
	var cs := [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)]
	for s in 4:
		var a: Vector3 = cs[s]
		var b: Vector3 = cs[(s + 1) % 4]
		var n := roundi(a.distance_to(b) / 1.6)
		var pr := Vector3.INF
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			var su := p + Vector3(r.randf_range(-0.12, 0.12), r.randf_range(1.00, 1.32), r.randf_range(-0.12, 0.12))
			if i < n:
				o.parte("palo")
				palo(o, p - Vector3(0, 0.1, 0), su - Vector3(0, 0.16, 0), 0.085, 0.072, 5, _k(LEGNO, r.randf_range(0.82, 1.1)))
				o.tubo([su - Vector3(0, 0.18, 0), su], [0.072, 0.004], 5, _k(LEGNO, 1.25), 0.06)      # la punta tagliata con l'ascia
				if r.randf() < 0.16:
					teschio(o, su - Vector3(0, 0.02, 0), _g(r.randf() * TAU, 1.0), 0.62)
			if pr != Vector3.INF and not (s == 1 and i - 1 == n / 2):
				var rotta := r.randf() < 0.20
				for y: float in [0.36, 0.74]:
					o.parte("traversa")
					var q0 := pr + Vector3(0, y + r.randf_range(-0.05, 0.05), 0)
					var q1 := p + Vector3(0, y + r.randf_range(-0.07, 0.07), 0)
					if rotta and y > 0.5:
						q1 = q0.lerp(p + Vector3(0, 0.06, 0), 0.92)
					palo(o, q0, q1, 0.050, 0.038, 4, _k(LEGNO, r.randf_range(0.78, 1.05)))
			pr = p
	if spavento:
		var n0 := o.v.size()
		F._spaventapasseri(o, r, [], [], {})
		for i in range(n0, o.v.size()):
			o.v[i] += Vector3(centro.x, 0, centro.y)
			var c := o.c[i]
			o.c[i] = Color(c.r * 0.85, c.g * 0.82, c.b * 0.78, c.a)


## i solchi col grano marcio, attorno all'origine (senza recinto)
static func _ciuffi(o: W3DBuilder, r: RandomNumberGenerator, w: float, d: float, centro: Vector2, calpesta: bool) -> void:
	var no := FastNoiseLite.new()
	no.seed = r.randi() % 1000
	no.frequency = 0.32
	var vento := _g(r.randf() * TAU, 1.0)
	var veni: Array = []
	var righe := int(d / 0.44)
	for i in righe:
		var z := -d * 0.5 + (i + 0.5) * d / righe
		o.parte("solco")
		o.tubo([Vector3(-w * 0.5, -0.05, z), Vector3(-w * 0.2, 0.0, z + r.randf_range(-0.05, 0.05)), Vector3(w * 0.2, -0.02, z + r.randf_range(-0.05, 0.05)), Vector3(w * 0.5, -0.05, z)], [0.13, 0.16, 0.15, 0.12], 5, TERRA, 0.16)
		o.parte("grano")
		var n := int(w / 0.20)
		for j in n:
			var x := -w * 0.5 + (j + r.randf_range(0.1, 0.9)) * w / n
			var p := Vector3(x, 0.03, z + r.randf_range(-0.12, 0.12))
			var nn := no.get_noise_2d(x * 3.0, z * 3.0)
			var via := 9.0 if not calpesta else absf(p.z - centro.y + sin(x * 1.6) * 0.25) if x > centro.x else Vector2(x, p.z).distance_to(centro)
			var pesto := via < 0.36
			if nn < -0.34:      # chiazze morte: terra nuda
				continue
			var col := _k(PAGLIA, r.randf_range(0.72, 1.10) * (1.0 + nn * 0.5))
			for g in (2 if pesto else 3):
				var dir := (vento * 0.9 + _g(r.randf() * TAU, 0.75)).normalized()
				var h := r.randf_range(0.62, 1.05)
				var la := Vector3(-dir.z, 0, dir.x) * r.randf_range(0.014, 0.024)
				var su := p + dir * h * r.randf_range(0.10, 0.22) + Vector3(0, h * 0.72, 0)
				var fine := su + dir * h * 0.20 + Vector3(0, h * 0.13, 0)
				if pesto:      # piegato a terra
					su = p + dir * h * 0.5 + Vector3(0, 0.10, 0)
					fine = su + dir * h * 0.4
				var da := o.v.size()
				o.tri3(p - la, p + la, su, _k(col, 0.45), _k(col, 0.45), col)
				# la spiga: vuota, piegata in giu'
				var sp := fine + dir * 0.13 - Vector3(0, 0.10, 0)
				var ls := la * 2.1
				o.tri3(su, fine + ls, sp, _k(col, 0.9), _k(col, 1.24), _k(col, 0.95))
				o.tri3(su, sp, fine - ls, _k(col, 0.9), _k(col, 0.95), _k(col, 1.10))
				if g == 0:      # una foglia secca che ricade
					var f := p + dir * 0.05 + Vector3(0, h * 0.40, 0)
					var fd := _g(r.randf() * TAU, 0.26)
					o.tri(f, f + Vector3(0, 0.05, 0) + fd * 0.5, f + fd - Vector3(0, 0.16, 0), _k(col, 0.72))
				veni.append([da, o.v.size(), (sp - p).normalized()])
	o.tagged = true
	var m := o.mats()
	for q: Array in veni:
		for i in range(q[0], q[1]):
			m[i * 4] = q[2].x
			m[i * 4 + 1] = q[2].y
			m[i * 4 + 2] = q[2].z
			m[i * 4 + 3] = 10.0
	o.mt = m


# ------------------------------------------------------------------ quello che i lotti del villaggio posano da codice
static var _pronti := {}      # si costruisce una volta sola, poi si copia: nome -> W3DBuilder


## mette in `o` una cosa gia' pronta (solchi, orto, pontile, barca)
static func posa(nome: String, o: W3DBuilder, t: Transform3D, seme: int) -> void:
	var k := "%s%d" % [nome, posmod(seme, 2)]
	if not _pronti.has(k):
		var b := W3DBuilder.new()
		b.rn.seed = hash(k)
		b.auto_mat = true
		var r := RandomNumberGenerator.new()
		r.seed = hash(k) + 7
		match nome:
			"solchi": _ciuffi(b, r, 6.0, 4.8, Vector2(99, 99), false)
			"orto": _orto(b, r)
			"pontile": _pontile(b, r)
			"barca": _barca(b, r)
		b.mats()
		b.tagged = true
		_pronti[k] = b
	var q: W3DBuilder = _pronti[k]
	var n0 := o.v.size()
	o.v.append_array(t * q.v)
	o.c.append_array(q.c)
	o.take_mats(q, n0)


## l'orto lasciato andare: cavoli aperti e neri sull'orlo, zucche sfondate
static func _orto(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for i in 4:
		var z := -1.6 + i * 1.05
		o.tubo([Vector3(-2.4, -0.04, z), Vector3(-0.8, 0.05, z + r.randf_range(-0.06, 0.06)), Vector3(0.9, 0.04, z + r.randf_range(-0.06, 0.06)), Vector3(2.4, -0.04, z)], [0.22, 0.30, 0.29, 0.20], 6, TERRA, 0.14)
		for j in 7:
			if r.randf() < 0.22:
				continue
			var p := Vector3(-2.0 + j * 0.66 + r.randf_range(-0.10, 0.10), 0.20, z + r.randf_range(-0.08, 0.08))
			if i % 2 == 0:
				var c := Color(0.098, 0.122, 0.066).lerp(Color(0.128, 0.124, 0.070), r.randf())
				o.palla(p + Vector3(0, 0.05, 0), Vector3(0.10, 0.10, 0.10), _k(c, 1.25), 6, 3, 0.08)
				var a := r.randf() * TAU
				for q in 7:      # le foglie si aprono e ricadono, l'orlo e' marcio
					var la := _g(a + PI / 2, 0.095)
					var m := p + _g(a, 0.15, 0.10)
					var e := p + _g(a, r.randf_range(0.24, 0.33), -0.04)
					o.tri3(p - la * 0.4, p + la * 0.4, m + la, _k(c, 0.6), _k(c, 0.6), c)
					o.tri3(p - la * 0.4, m + la, m - la, _k(c, 0.6), c, c)
					o.tri3(m - la, m + la, e, c, c, _k(c, 0.35))
					a += TAU / 7.0 + r.randf_range(-0.15, 0.15)
			else:
				var c := Color(0.250, 0.128, 0.052).lerp(Color(0.190, 0.120, 0.060), r.randf())
				var s := r.randf_range(0.15, 0.24)
				var a0 := r.randf() * TAU
				for q in 6:      # a spicchi
					o.palla(p + _g(a0 + TAU * q / 6.0, s * 0.52, s * 0.35), Vector3(s * 0.62, s * 0.74, s * 0.62), _k(c, r.randf_range(0.8, 1.1)), 6, 4, 0.04)
				o.tubo([p + Vector3(0, s * 0.9, 0), p + Vector3(0.03, s * 1.45, 0.02)], [0.030, 0.018], 4, Color(0.092, 0.086, 0.048), 0.05)
				if r.randf() < 0.4:
					o.palla(p + _g(PI / 2 + r.randf_range(-0.6, 0.6), s * 0.86, s * 0.45), Vector3(s * 0.45, s * 0.36, s * 0.35), NERO, 6, 3, 0.10)


## il pontile: da x -1.8 a 5.5. Assi grigie, qualcuna manca, pali legati con la corda, una lanterna al gancio
static func _pontile(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var as_ := Color(0.158, 0.132, 0.108)
	var x := -1.8
	var veni: Array = []
	while x < 5.5:
		var l := r.randf_range(0.24, 0.36)
		if r.randf() > 0.07 or x < -0.6:
			var su := r.randf_range(-0.02, 0.03)
			var da := o.v.size()
			o.box(Transform3D(Basis(Vector3.UP, r.randf_range(-0.05, 0.05)) * Basis(Vector3.RIGHT, r.randf_range(-0.03, 0.03)), Vector3(x + l * 0.5, 0.10 + su, r.randf_range(-0.06, 0.06))), Vector3(l - 0.03, 0.06, r.randf_range(1.18, 1.42)), _k(as_, r.randf_range(0.74, 1.14)), 0.05, 8)
			veni.append([da, o.v.size(), Vector3.BACK])
		x += l
	for sz: float in [-1.0, 1.0]:
		var da := o.v.size()
		o.tubo([Vector3(-1.8, 0.02, sz * 0.52), Vector3(2.0, 0.0, sz * 0.54), Vector3(5.5, 0.02, sz * 0.52)], [0.07, 0.07, 0.07], 4, _k(as_, 0.55), 0.06)
		for q in 4:
			var px := 0.4 + q * 1.62
			var al := r.randf_range(0.28, 0.75)
			o.tubo([Vector3(px, -0.9, sz * 0.64), Vector3(px + r.randf_range(-0.05, 0.05), al, sz * 0.66)], [0.095, 0.080], 6, _k(as_, r.randf_range(0.50, 0.72)), 0.10)
			if q != 1:
				o.tubo([Vector3(px, 0.12, sz * 0.65), Vector3(px, 0.22, sz * 0.65)], [0.115, 0.112], 6, _k(CUOIO, 1.3), 0.05)
		veni.append([da, o.v.size(), Vector3.RIGHT])
	o.tubo([Vector3(5.5, -0.6, -0.55), Vector3(5.47, 0.9, -0.55), Vector3(5.42, 1.72, -0.53), Vector3(5.42, 1.86, -0.34), Vector3(5.42, 1.80, -0.20)], [0.075, 0.062, 0.042, 0.028, 0.014], 5, Color(0.085, 0.066, 0.055), 0.08)
	var c := Vector3(5.42, 1.52, -0.20)
	o.tubo([c + Vector3(0, 0.26, 0), c + Vector3(0, 0.15, 0)], [0.02, 0.10], 6, Color(0.062, 0.052, 0.048), 0.0)
	o.tubo([c + Vector3(0, 0.12, 0), c - Vector3(0, 0.12, 0)], [0.062, 0.062], 6, Color(0.86, 0.40, 0.12, 0.62), 0.0)
	for i in 4:
		o.tubo([c + _g(TAU * i / 4.0, 0.085, 0.15), c + _g(TAU * i / 4.0, 0.085, -0.15)], [0.011, 0.011], 3, Color(0.062, 0.052, 0.048), 0.0, false)
	o.tubo([c - Vector3(0, 0.13, 0), c - Vector3(0, 0.17, 0)], [0.10, 0.10], 6, Color(0.062, 0.052, 0.048), 0.0)
	o.tagged = true
	var m := o.mats()
	for q: Array in veni:
		for i in range(q[0], q[1]):
			m[i * 4] = q[2].x
			m[i * 4 + 1] = q[2].y
			m[i * 4 + 2] = q[2].z
			m[i * 4 + 3] = 10.0
	o.mt = m


## la barca: fasciame curvo, costole a vista; dentro qualcuno sotto un telo
static func _barca(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var le := Color(0.140, 0.112, 0.090)
	const NS := 9
	var fil: Array = []
	for i in NS:
		var u := float(i) / (NS - 1) * 2.0 - 1.0
		var la := 0.52 * sqrt(maxf(1.0 - pow(absf(u), 2.6), 0.0)) + 0.02
		var su := 0.34 + 0.24 * u * u
		var gg: Array = []
		for q in 7:
			var a := PI * q / 6.0
			gg.append(Vector3(u * 1.55 + 0.10 * signf(u) * absf(cos(a)), su - sin(a) * (0.40 + 0.12 * u * u), -cos(a) * la))
		fil.append(gg)
	for i in NS - 1:
		for q in 6:
			var c := _k(le, r.randf_range(0.82, 1.10) * (1.0 if q in [0, 5] else 0.8))
			var a: Vector3 = fil[i][q]
			var b: Vector3 = fil[i + 1][q]
			var e: Vector3 = fil[i + 1][q + 1]
			var f: Vector3 = fil[i][q + 1]
			o.quad(a, b, e, f, c)
			o.quad(f * Vector3(1, 1, 0.93) + Vector3(0, 0.03, 0), e * Vector3(1, 1, 0.93) + Vector3(0, 0.03, 0), b * Vector3(1, 1, 0.93) + Vector3(0, 0.03, 0), a * Vector3(1, 1, 0.93) + Vector3(0, 0.03, 0), _k(c, 0.55))
	for z in [0, 6]:
		var pt: Array = []
		var ra: Array = []
		for i in NS:
			pt.append(fil[i][z])
			ra.append(0.035)
		o.tubo(pt, ra, 4, _k(le, 1.15), 0.05)
	for x: float in [-0.75, 0.80]:
		o.box(Transform3D(Basis(Vector3.UP, r.randf_range(-0.05, 0.05)), Vector3(x, 0.24, 0)), Vector3(0.22, 0.04, 0.92), _k(le, 1.05), 0.05, 8)
	var te := Color(0.150, 0.134, 0.108)      # il telo
	o.tubo([Vector3(-0.62, 0.20, 0.02), Vector3(-0.48, 0.26, 0.02), Vector3(-0.15, 0.22, 0.0), Vector3(0.30, 0.20, -0.02), Vector3(0.68, 0.24, 0.0), Vector3(0.80, 0.20, 0.0)], [0.10, 0.15, 0.24, 0.20, 0.13, 0.04], 7, te, 0.12, true, 0.4)
	for x: float in [-0.28, 0.22]:
		o.tubo([Vector3(x, 0.20, 0.0), Vector3(x + 0.05, 0.20, 0.0)], [0.245, 0.245], 7, _k(CUOIO, 0.9), 0.03, false)
	o.tubo([Vector3(0.2, 0.42, 0.50), Vector3(1.0, 0.50, 0.42), Vector3(1.75, 0.40, 0.66)], [0.024, 0.024, 0.020], 4, _k(le, 1.2), 0.05)


static func teschio(o: W3DBuilder, p: Vector3, d: Vector3, s: float) -> void:
	o.parte("teschio")
	var f := Vector3(d.x, 0, d.z).normalized()
	var x := Vector3.UP.cross(f)
	o.palla(p + Vector3(0, 0.12, 0) * s, Vector3(0.115, 0.115, 0.125) * s, OSSO, 7, 4, 0.03)
	o.tubo([p + (f * 0.05 + Vector3(0, 0.07, 0)) * s, p + (f * 0.10 - Vector3(0, 0.03, 0)) * s], [0.085 * s, 0.050 * s], 5, _k(OSSO, 0.88), 0.03)
	for e: float in [-1.0, 1.0]:
		o.palla(p + (f * 0.105 + x * e * 0.048 + Vector3(0, 0.115, 0)) * s, Vector3(0.032, 0.034, 0.026) * s, NERO, 5, 3, 0.0)


static func osso(o: W3DBuilder, a: Vector3, b: Vector3, s: float) -> void:
	o.tubo([a, a.lerp(b, 0.16), a.lerp(b, 0.84), b], [0.055 * s, 0.030 * s, 0.028 * s, 0.050 * s], 5, _k(OSSO, o.rn.randf_range(0.72, 1.0)), 0.06)


static func ramo(o: W3DBuilder, r: RandomNumberGenerator, p: Vector3, d: Vector3, l: float, ra: float, liv: int, col: Color) -> void:
	var g := Vector3(r.randf_range(-1, 1), r.randf_range(-0.6, 0.7), r.randf_range(-1, 1)) * 0.55
	var m1 := p + (d + g * 0.5).normalized() * l * 0.34
	var m2 := m1 + (d - g * 0.8).normalized() * l * 0.32
	var d2 := (d + g * 0.3 + Vector3(0, 0.25 if liv > 0 else -0.10, 0)).normalized()
	var e := m2 + d2 * l * 0.34
	o.tubo([p, m1, m2, e], [ra, ra * 0.74, ra * 0.50, ra * 0.26 if liv > 0 else 0.0], 6 if ra > 0.16 else (5 if ra > 0.08 else 3), _k(col, r.randf_range(0.90, 1.08)), 0.14, false)
	if liv <= 0:
		return
	var u := d2.cross(Vector3.UP if absf(d2.y) < 0.9 else Vector3.RIGHT).normalized()
	var a := r.randf() * TAU
	for q: Array in [[e, 0.60, 0.34], [e, 0.50, 0.30], [m2, 0.46, 0.34], [m1, 0.36, 0.28]]:
		var via := (d2 + (u * cos(a) + d2.cross(u) * sin(a)) * r.randf_range(0.7, 1.05)).normalized()
		ramo(o, r, q[0], via, l * float(q[1]) * r.randf_range(0.85, 1.1), ra * float(q[2]), liv - 1, col)
		a += TAU * 0.382 + r.randf_range(-0.4, 0.4)


## IL GRANDE ALBERO MORTO: costoloni che si avvitano, una fenditura che pare una porta, radici inarcate, rami come mani;
## dai rami pendono cappi, gabbie d'ossa e fagotti
static func _gigante(o: W3DBuilder, r: RandomNumberGenerator, vec: Dictionary) -> void:
	var col := Color(0.132, 0.112, 0.098)
	o.parte("tronco")
	var pt := [Vector3(0, -0.15, 0), Vector3(0, 0.45, 0), Vector3(0.10, 1.4, -0.05), Vector3(0.18, 2.6, 0.02), Vector3(-0.08, 3.8, 0.12), Vector3(-0.02, 4.9, 0.02)]
	NaturaNuova.fusto(o, r, pt, [1.42, 1.08, 0.86, 0.76, 0.70, 0.62], col, 15, 5, 0.42)
	o.parte("costole")      # fusti cresciuti addosso, che salgono girando
	for i in 5:
		var a := TAU * i / 5.0 + r.randf_range(-0.2, 0.2)
		if absf(angle_difference(a, PI / 2)) < 0.40:
			a += 0.55
		var g := r.randf_range(0.7, 1.2)
		o.tubo([_g(a, 1.46, -0.1), _g(a + 0.10, 1.02, 0.7), _g(a + 0.4 * g, 0.84, 2.0), _g(a + 0.75 * g, 0.72, 3.4), _g(a + 1.1 * g, 0.60, 4.8)], [0.30, 0.26, 0.21, 0.18, 0.10], 5, _k(col, r.randf_range(0.80, 1.12)), 0.15, false)
	o.parte("radici")
	var a0 := r.randf() * TAU
	for i in 9:      # escono, si inarcano e rientrano nella terra
		var l := r.randf_range(2.0, 3.1)
		var gira := r.randf_range(-0.35, 0.35)
		var arco := r.randf_range(0.18, 0.55)
		o.tubo([_g(a0, 0.70, 0.75), _g(a0, 1.20, 0.42), _g(a0 + gira * 0.4, l * 0.62, arco), _g(a0 + gira * 0.8, l * 0.84, arco * 0.55), _g(a0 + gira, l, -0.12)], [0.30, 0.25, 0.17, 0.12, 0.04], 5, _k(col, r.randf_range(0.80, 1.05)), 0.14, false)
		a0 += TAU / 9.0 + r.randf_range(-0.16, 0.16)
	# la fenditura: labbra di legno attorno a un buio profondo
	o.parte("bocca")
	var bz := 0.98
	for e: float in [-1.0, 1.0]:
		o.tubo([Vector3(e * 0.62, 0.0, bz + 0.12), Vector3(e * 0.50, 0.9, bz + 0.04), Vector3(e * 0.30, 1.75, bz - 0.12), Vector3(e * 0.03, 2.35, bz - 0.24)], [0.20, 0.17, 0.14, 0.06], 5, _k(col, 1.12), 0.14, false)
	o.tri(Vector3(-0.52, -0.05, bz + 0.05), Vector3(0.52, -0.05, bz + 0.05), Vector3(0.40, 1.1, bz - 0.02), NERO)
	o.tri(Vector3(-0.52, -0.05, bz + 0.05), Vector3(0.40, 1.1, bz - 0.02), Vector3(-0.40, 1.1, bz - 0.02), NERO)
	o.tri(Vector3(-0.40, 1.1, bz - 0.02), Vector3(0.40, 1.1, bz - 0.02), Vector3(0.0, 2.25, bz - 0.22), NERO)
	for i in 5:      # dita di radice sull'orlo
		var y := 0.4 + i * 0.34
		var e := -1.0 if i % 2 == 0 else 1.0
		o.tubo([Vector3(e * (0.56 - i * 0.06), y, bz + 0.10 - i * 0.04), Vector3(e * 0.22, y - 0.10, bz + 0.14 - i * 0.04), Vector3(e * 0.04, y - 0.28, bz + 0.08 - i * 0.04)], [0.060, 0.042, 0.0], 4, _k(col, 0.9), 0.1, false)
	var ar := r.randf() * TAU
	var appesi: Array = []
	for q in 7:
		var su := 3.6 + 0.20 * q
		o.parte("ramo")
		var dir := (_g(ar, 1.0) + Vector3(0, r.randf_range(0.15, 0.75), 0)).normalized()
		ramo(o, r, Vector3(-0.03, su, 0.05) + _g(ar, 0.42), dir, r.randf_range(2.2, 3.1), 0.27 - q * 0.014, 2, col)
		if q % 2 == 0:      # un braccio basso, dritto in fuori, per chi pende
			var la := r.randf_range(1.7, 2.2)
			var h := r.randf_range(3.1, 3.7)
			o.parte("ramo")
			o.tubo([_g(ar + 0.6, 0.5, h - 0.3), _g(ar + 0.6, la * 0.6, h + 0.15), _g(ar + 0.6, la + 0.3, h), _g(ar + 0.7, la + 0.7, h + 0.25)], [0.19, 0.13, 0.08, 0.0], 5, col, 0.14, false)
			appesi.append(_g(ar + 0.6, la, h + 0.02))
		ar += TAU * 0.382 + r.randf_range(-0.2, 0.2)
	var n := int(vec.get("n", 0))
	for i in appesi.size():
		var p: Vector3 = appesi[i]
		match (i + n) % 3:
			0:
				_cappio(o, r, p, r.randf_range(0.9, 1.3))
			1:
				_fagotto(o, r, p, r.randf_range(0.55, 0.9))
			2:
				_gabbia(o, r, p, r.randf_range(0.6, 0.9))


static func _cappio(o: W3DBuilder, r: RandomNumberGenerator, p: Vector3, l: float) -> void:
	o.parte("corda")
	var g := _k(CUOIO, 1.35)
	var giu := p - Vector3(0, l, 0)
	o.tubo([p, giu], [0.022, 0.022], 4, g, 0.0, false)
	var x := _g(r.randf() * TAU, 1.0)
	var pr := giu
	for i in 8:
		var a := TAU * (i + 1) / 8.0
		var q := giu + x * sin(a) * 0.13 - Vector3(0, (1.0 - cos(a)) * 0.17, 0)
		o.tubo([pr, q], [0.022, 0.022], 4, g, 0.0, false)
		pr = q
	o.tubo([giu + Vector3(0, 0.16, 0), giu], [0.036, 0.040], 5, _k(g, 0.8), 0.0)


static func _fagotto(o: W3DBuilder, r: RandomNumberGenerator, p: Vector3, l: float) -> void:
	o.parte("corda")
	o.tubo([p, p - Vector3(0, l, 0)], [0.020, 0.020], 4, _k(CUOIO, 1.3), 0.0, false)
	o.parte("fagotto")      # avvolto nella tela, legato in tre punti: ha la misura di un uomo
	var q := p - Vector3(0, l, 0)
	var te := Color(0.158, 0.138, 0.108)
	o.tubo([q, q - Vector3(0, 0.14, 0), q - Vector3(0, 0.30, 0), q - Vector3(0.02, 0.62, 0), q - Vector3(0, 0.95, 0), q - Vector3(0.03, 1.30, 0), q - Vector3(0, 1.48, 0)], [0.03, 0.12, 0.13, 0.20, 0.16, 0.11, 0.03], 7, te, 0.10, true, 0.5)
	for y: float in [0.33, 0.72, 1.12]:
		o.tubo([q - Vector3(0, y, 0), q - Vector3(0, y + 0.05, 0)], [0.185 if y < 0.9 else 0.15, 0.185 if y < 0.9 else 0.15], 7, _k(CUOIO, 0.8), 0.03, false)


static func _gabbia(o: W3DBuilder, r: RandomNumberGenerator, p: Vector3, l: float) -> void:
	var fe := Color(0.085, 0.066, 0.056)
	o.parte("gabbia")
	o.tubo([p, p - Vector3(0, l, 0)], [0.020, 0.020], 3, fe, 0.0, false)
	var c := p - Vector3(0, l, 0)
	for i in 7:
		var a := TAU * i / 7.0
		o.tubo([c, c + _g(a, 0.26, -0.18), c + _g(a, 0.29, -0.55), c + _g(a, 0.24, -0.90)], [0.016, 0.018, 0.018, 0.016], 3, fe, 0.0, false)
	for y: float in [0.20, 0.56, 0.90]:
		for i in 7:
			var a := TAU * i / 7.0
			var b := TAU * (i + 1) / 7.0
			var ra := 0.26 if y < 0.5 else (0.29 if y < 0.8 else 0.24)
			o.tubo([c + _g(a, ra, -y), c + _g(b, ra, -y)], [0.020, 0.020], 3, fe, 0.0, false)
	teschio(o, c - Vector3(0, 0.80, 0), _g(r.randf() * TAU, 1.0), 0.95)
	for i in 3:
		osso(o, c + _g(r.randf() * TAU, 0.14, -0.86), c + _g(r.randf() * TAU, 0.18, -0.74), 0.6)


## L'ALBERO BRUCIATO: carbone spaccato a scaglie, la cima aperta in schegge; nel cuore resta un filo di brace
static func _bruciato(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var via := _g(r.randf() * TAU, 1.0)
	var alto := r.randf_range(2.6, 3.5)
	var p1 := Vector3(0, alto * 0.28, 0) + via * 0.08
	var p2 := Vector3(0, alto * 0.60, 0) + via * r.randf_range(0.15, 0.40)
	var cima := Vector3(0, alto, 0) + via * r.randf_range(0.35, 0.85)
	o.parte("tronco")
	NaturaNuova.fusto(o, r, [Vector3(0, -0.12, 0), Vector3(0, 0.22, 0), p1, p2, cima], [0.54, 0.37, 0.29, 0.25, 0.17], ARSO, 11, 4, 0.5)
	o.parte("schegge")
	for i in 6:
		var a := TAU * i / 6.0 + r.randf_range(-0.2, 0.2)
		var b := cima + _g(a, 0.12, -0.10)
		var la := _g(a + PI / 2, 0.055)
		var su := cima + _g(a, 0.16, r.randf_range(0.25, 0.95)) + via * 0.12
		o.tri3(b - la, b + la, su, ARSO, ARSO, _k(ARSO, 1.8))
		o.tri3(b + la, b - la, su, NERO, NERO, _k(ARSO, 0.8))
	var a1 := r.randf() * TAU
	for q in 6:
		var b := p1.lerp(cima, r.randf_range(0.20, 0.95))
		o.parte("ramo")
		if q % 3 == 2:      # moncone
			o.tubo([b, b + _g(a1, 0.35, 0.14), b + _g(a1, 0.52, 0.12)], [0.11, 0.085, 0.05], 5, ARSO, 0.16)
		else:
			ramo(o, r, b, (_g(a1, 1.0) + Vector3(0, r.randf_range(0.1, 0.8), 0)).normalized(), r.randf_range(0.9, 1.5), 0.10, 1, ARSO)
		a1 += TAU * 0.382 + r.randf_range(-0.3, 0.3)
	o.parte("radici")
	for q in 5:
		var a := TAU * q / 5.0 + r.randf_range(-0.3, 0.3)
		o.tubo([_g(a, 0.22, 0.34), _g(a, 0.52, 0.12), _g(a + 0.2, 0.82, 0.05), _g(a + 0.35, 1.08, -0.08)], [0.16, 0.12, 0.07, 0.02], 5, ARSO, 0.14, false)
	o.parte("cenere")
	for q in 6:
		var a := r.randf() * TAU
		o.palla(_g(a, r.randf_range(0.5, 1.1), -0.02), Vector3(r.randf_range(0.20, 0.42), 0.06, r.randf_range(0.16, 0.30)), Color(0.082, 0.076, 0.074), 7, 3, 0.12)
	o.parte("braci")      # una fenditura sola, sottile, e poche scintille nel cuore
	var af := r.randf() * TAU
	var pr := _g(af, 0.375, 0.30)
	for i in 5:
		var y := 0.30 + (i + 1) * 0.20
		var q := p1 * Vector3(1, 0, 1) * (y / p1.y) + _g(af + r.randf_range(-0.18, 0.18), lerpf(0.36, 0.30, i / 5.0), y)
		var la := _g(af + PI / 2, 0.016)
		o.tri(pr - la, pr + la, q, BRACE)
		o.tri(q + la * 0.8, q - la * 0.8, pr, BRACE)
		pr = q


## LA CARCASSA: una bestia che nessuno sa nominare, mezza sprofondata. Pelle conciata dal vento tesa fra le costole, corna,
## arpioni e catene di chi ha provato a portarla via
static func _carcassa(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	o.mat = W3DBuilder.M_PLAIN
	var spina := func(u: float) -> Vector3: return Vector3(lerpf(-3.5, 2.6, u), 0.10 + 1.45 * sin(PI * clampf(u * 0.86 + 0.14, 0.0, 1.0)), 0.30 * sin(u * 5.0))
	for q in 19:
		var u := q / 18.0
		var c: Vector3 = spina.call(u)
		var s := lerpf(0.07, 0.19, sin(PI * clampf(u * 0.8 + 0.18, 0, 1)))
		var col := _k(OSSO, r.randf_range(0.74, 1.0))
		o.parte("vertebra")
		o.tubo([c - Vector3(s * 0.9, 0, 0), c, c + Vector3(s * 0.9, 0, 0)], [s * 1.02, s * 0.74, s * 1.02], 6, col, 0.08)
		if r.randf() > 0.12:
			o.tubo([c + Vector3(0, s * 0.5, 0), c + Vector3(-0.10, s * 1.6, 0), c + Vector3(-0.24, s * (2.4 + r.randf()), 0)], [s * 0.44, s * 0.28, 0.0], 4, _k(col, 0.9), 0.08)
	var file: Array = [[], []]
	for q in 9:
		var u := 0.24 + q * 0.072
		var c: Vector3 = spina.call(u)
		var gr := 0.72 + 0.55 * sin(PI * (q + 1) / 10.5)
		for e in 2:
			var z := -1.0 if e == 0 else 1.0
			var pp: Array = []
			var rr: Array = []
			var fino := 7 if (q * 2 + e) % 7 != 3 else r.randi_range(3, 4)      # qualcuna e' spezzata
			for i in fino + 1:
				var f := i / 7.0
				var a := lerpf(0.10, 2.65, f)
				pp.append(Vector3(c.x - 0.30 * f * f + r.randf_range(-0.02, 0.02), c.y + 0.12 - (1.0 - cos(a)) * 0.92 * gr, c.z + z * sin(a) * 1.18 * gr))
				rr.append(lerpf(0.085, 0.030, f) * (1.0 + 0.25 * sin(PI * f)))
			if fino == 7:
				rr[-1] = 0.006
			o.parte("costola")
			o.tubo(pp, rr, 5, _k(OSSO, r.randf_range(0.70, 1.0)), 0.08, true, 0.0)
			(file[e] as Array).append(pp)
	o.parte("pelle")      # lembi tesi fra una costola e l'altra, strappati in basso
	for e in 2:
		for q in 8:
			if (q + e * 3) % 4 == 2:
				continue
			var a: Array = file[e][q]
			var b: Array = file[e][q + 1]
			var fin := mini(mini(a.size(), b.size()) - 1, r.randi_range(2, 5))
			for i in fin:
				var co := _k(CUOIO, r.randf_range(0.72, 1.05))
				var den := func(p: Vector3) -> Vector3: return p + Vector3(0, -0.03, 0) + (Vector3(p.x, 0.9, 0) - p) * 0.06
				var a0: Vector3 = den.call(a[i])
				var a1: Vector3 = den.call(a[i + 1])
				var b0: Vector3 = den.call(b[i])
				var b1: Vector3 = den.call(b[i + 1])
				if i == fin - 1:      # l'orlo: due punte
					o.tri(a0, a1, a0.lerp(b0, 0.6), co)
					o.tri(a0.lerp(b0, 0.45), b0.lerp(b1, r.randf_range(0.4, 0.9)), b0, co)
				else:
					o.quad(a0, a1, b1, b0, co)
				# si vede anche da dentro
				if i < fin - 1:
					o.quad(b0, b1, a1, a0, _k(co, 0.55))
	var t := Transform3D(Basis(Vector3.UP, -0.25) * Basis(Vector3.BACK, -0.16) * Basis(Vector3.RIGHT, 0.22), Vector3(3.25, 0.50, 0.1))
	o.parte("cranio")
	o.tubo([t * Vector3(-0.50, 0.16, 0), t * Vector3(-0.30, 0.24, 0), t * Vector3(0.05, 0.25, 0), t * Vector3(0.45, 0.10, 0), t * Vector3(0.95, 0.0, 0), t * Vector3(1.36, -0.12, 0), t * Vector3(1.46, -0.18, 0)], [0.16, 0.38, 0.41, 0.28, 0.19, 0.16, 0.05], 9, OSSO, 0.05, true, 0.0)
	o.parte("buio")
	for e: float in [-1.0, 1.0]:
		o.palla(t * Vector3(0.24, 0.27, e * 0.27), Vector3(0.15, 0.12, 0.10), NERO, 7, 4, 0.05)
		o.palla(t * Vector3(1.20, 0.02, e * 0.08), Vector3(0.09, 0.05, 0.035), NERO, 5, 3, 0.0)
	o.parte("corna")
	for e: float in [-1.0, 1.0]:
		var ro := e > 0.0 and r.randf() < 0.6
		var cc: Array = [t * Vector3(-0.15, 0.38, e * 0.26), t * Vector3(-0.38, 0.62, e * 0.70), t * Vector3(-0.30, 1.02, e * 1.02), t * Vector3(0.12, 1.42, e * 0.98)]
		if ro:
			cc.resize(3)
		o.tubo(cc, [0.13, 0.11, 0.07, 0.0] if not ro else [0.13, 0.11, 0.08], 6, _k(OSSO, 0.55), 0.08)
	o.parte("mandibola")
	for e: float in [-1.0, 1.0]:
		o.tubo([t * Vector3(-0.15, -0.10, e * 0.32), t * Vector3(0.20, -0.42, e * 0.29), t * Vector3(0.75, -0.50, e * 0.18), t * Vector3(1.22, -0.46, e * 0.05)], [0.09, 0.10, 0.07, 0.04], 5, _k(OSSO, 0.80), 0.06)
	o.parte("denti")
	for i in 7:
		for e: float in [-1.0, 1.0]:
			if (i * 3 + int(e)) % 5 == 0:
				continue
			var c := t * Vector3(0.50 + i * 0.13, -0.08 - i * 0.02, e * (0.19 - i * 0.017))
			o.tubo([c, c - Vector3(-0.02, r.randf_range(0.12, 0.26), 0)], [0.036, 0.0], 4, _k(OSSO, 1.05), 0.0)
	for q: Array in [[Vector3(-0.5, 1.35, 0.5), Vector3(-1.1, 3.0, 1.3)], [Vector3(1.2, 1.2, -0.6), Vector3(1.6, 2.7, -1.5)]]:      # gli arpioni
		o.parte("arpione")
		palo(o, q[0], q[1], 0.034, 0.030, 5, LEGNO)
		o.tubo([q[0], (q[0] as Vector3) - ((q[1] as Vector3) - (q[0] as Vector3)).normalized() * 0.4], [0.05, 0.0], 4, Color(0.09, 0.07, 0.06), 0.0)
		o.parte("catena")
		var a: Vector3 = (q[1] as Vector3)
		var b := Vector3(a.x * 1.4, 0.04, a.z * 1.7)
		var pr := a
		for i in 7:
			var u := (i + 1) / 7.0
			var x := a.lerp(b, u) - Vector3(0, sin(u * PI) * 0.45, 0)
			x.y = maxf(x.y, 0.03)
			o.tubo([pr, x], [0.022, 0.022], 4, Color(0.080, 0.062, 0.052), 0.0, false)
			pr = x
	o.parte("terra")      # la terra le e' salita addosso
	for i in 9:
		var x := lerpf(-3.4, 3.2, i / 8.0)
		o.palla(Vector3(x, -0.06, r.randf_range(-0.5, 0.5)), Vector3(r.randf_range(0.5, 0.8), r.randf_range(0.12, 0.24), r.randf_range(0.45, 0.8)), _k(TERRA, r.randf_range(0.85, 1.15)), 8, 3, 0.12)


## LA BOCCA DI LAVA: lastroni di basalto sollevati attorno a uno squarcio; la crosta e' nera, il fuoco si vede solo nelle crepe
static func _lava(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var a := r.randf() * TAU
	for q in 9:
		var s := r.randf_range(0.55, 0.92)
		var p := PackedVector2Array()
		for v in RocceNuove.contorno(r, 6):
			p.append(v * Vector2(s * 1.05, s * 0.72))
		var d := r.randf_range(1.42, 1.66)
		var fuori := Vector3(cos(a), 0, sin(a))
		o.parte("masso")      # inclinati verso fuori, come spinti da sotto
		var b := Basis(Vector3(-fuori.z, 0, fuori.x), r.randf_range(0.20, 0.50)) * Basis(Vector3.UP, -a + PI / 2 + r.randf_range(-0.3, 0.3))
		RocceNuove.blocco(o, Transform3D(b, fuori * d - Vector3(0, 0.05, 0)), p, r.randf_range(0.45, 1.05), _k(BASALTO, r.randf_range(0.80, 1.12)), r, 2)
		a += TAU / 9.0 + r.randf_range(-0.12, 0.12)
	o.parte("cono")
	const N := 14
	var f1 := r.randf() * TAU
	var an: Array = []
	for u: Array in [[2.25, -0.10], [1.75, 0.22], [1.36, 0.40], [1.12, 0.16]]:
		var gg: Array = []
		for s in N:
			gg.append(_g(TAU * s / N, float(u[0]) * (1.0 + 0.08 * sin(s * 1.7 + f1)) * r.randf_range(0.95, 1.05), float(u[1]) + r.randf_range(-0.05, 0.05)))
		an.append(gg)
	for i in 3:
		for s in N:
			o.quad(an[i][s], an[i][(s + 1) % N], an[i + 1][(s + 1) % N], an[i + 1][s], _k(BASALTO, r.randf_range(0.62, 0.86) * [1.0, 1.05, 0.55][i]))
	o.parte("lava")
	var y0 := 0.12
	for s in N:
		o.tri(Vector3(0, y0, 0), _g(TAU * (s + 1) / N, 1.22, y0), _g(TAU * s / N, 1.22, y0), _k(FUSO, r.randf_range(0.8, 1.15)))
	o.parte("crosta")      # placche nere una accanto all'altra: fra l'una e l'altra resta un filo di fuoco
	var posti: Array = [Vector2.ZERO]
	for i in 6:
		posti.append(Vector2.from_angle(TAU * i / 6.0 + f1 + r.randf_range(-0.15, 0.15)) * r.randf_range(0.56, 0.66))
	for i in 9:
		posti.append(Vector2.from_angle(TAU * i / 9.0 + r.randf_range(-0.12, 0.12)) * r.randf_range(0.98, 1.06))
	for i in posti.size():
		if i == 3:
			continue      # qui la crosta non c'e'
		var c: Vector2 = posti[i]
		var s := 0.33 if i < 7 else 0.23
		var p := PackedVector2Array()
		for v in RocceNuove.contorno(r, 6):
			p.append(v * s)
		RocceNuove.strato(o, Transform3D(Basis(Vector3(r.randf() - 0.5, 0, r.randf() - 0.5).normalized(), r.randf_range(0.0, 0.14)), Vector3(c.x, y0, c.y)), p, -0.05, r.randf_range(0.06, 0.14), 0.035, _k(CARBONE, r.randf_range(0.75, 1.15)), r)


## LA PIRA: il palo del rogo con le catene, fascine nere, e cio' che e' rimasto
static func _pira(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	o.parte("cenere")
	for i in 9:
		var a := TAU * i / 9.0 + r.randf_range(-0.2, 0.2)
		o.palla(_g(a, r.randf_range(0.30, 0.72), -0.02), Vector3(r.randf_range(0.28, 0.42), r.randf_range(0.07, 0.13), r.randf_range(0.24, 0.36)), Color(0.080, 0.073, 0.070) * r.randf_range(0.8, 1.2), 7, 3, 0.12)
	o.parte("palo")
	var ci := Vector3(r.randf_range(-0.12, 0.12), 2.05, r.randf_range(-0.12, 0.12))
	palo(o, Vector3(0, -0.1, 0), ci, 0.115, 0.080, 7, _k(CARBONE, 1.5))
	for i in 4:
		var a := TAU * i / 4.0 + r.randf()
		o.tubo([ci + _g(a, 0.05, -0.08), ci + _g(a, 0.07, r.randf_range(0.06, 0.26))], [0.036, 0.0], 3, _k(CARBONE, 1.5), 0.05)
	o.parte("fascine")
	for i in 15:      # appoggiate al palo, tutt'intorno
		var a := TAU * i / 15.0 + r.randf_range(-0.12, 0.12)
		var l := r.randf_range(0.55, 1.05)
		var c := _k(CARBONE, 1.5 * r.randf_range(0.8, 1.5)) if i % 4 != 0 else _k(LEGNO, 0.8)
		palo(o, _g(a, r.randf_range(0.66, 0.84), 0.0), _g(a + r.randf_range(-0.35, 0.35), 0.13, l), r.randf_range(0.045, 0.075), 0.032, 5, c)
	for i in 6:
		var a := r.randf() * TAU
		palo(o, _g(a, 0.78, 0.09), _g(a + 2.4, 0.72, 0.18), 0.055, 0.042, 5, _k(CARBONE, 1.5 * r.randf_range(0.8, 1.3)))
	# chi c'era: le catene ancora strette, le ossa scivolate giu'
	o.parte("catena")
	var fe := Color(0.088, 0.066, 0.055)
	for y: float in [1.18, 1.52]:
		for i in 9:
			o.tubo([ci * (y / 2.05) * Vector3(1, 0, 1) + _g(TAU * i / 9.0, 0.17, y + 0.02 * sin(i * 2.0)), ci * (y / 2.05) * Vector3(1, 0, 1) + _g(TAU * (i + 1) / 9.0, 0.17, y + 0.02 * sin((i + 1) * 2.0))], [0.022, 0.022], 4, fe, 0.0, false)
	var av := PI / 2 + r.randf_range(-0.7, 0.7)
	teschio(o, _g(av, 0.20, 1.56), _g(av, 1.0), 1.15)
	o.parte("ossa")
	for i in 5:      # la gabbia del petto, ancora al palo
		for e: float in [-1.0, 1.0]:
			var y := 1.44 - i * 0.075
			o.tubo([_g(av, 0.13, y), _g(av + e * 0.75, 0.26, y - 0.02), _g(av + e * 0.18, 0.31, y - 0.07)], [0.017, 0.017, 0.012], 4, _k(OSSO, 0.62), 0.05, false)
	for i in 5:
		osso(o, _g(r.randf() * TAU, 0.72, 0.16), _g(r.randf() * TAU, 0.92, 0.10), 0.7)
	o.parte("brace")
	for i in 11:
		var a := r.randf() * TAU
		var s := r.randf_range(0.030, 0.062)
		o.palla(_g(a, r.randf_range(0.18, 0.58), 0.08 + r.randf() * 0.10), Vector3(s * 1.6, s * 0.7, s), _k(BRACE, r.randf_range(0.7, 1.2)), 5, 3, 0.1)


## IL CUMULO DI CENERE: dune basse e grigie che si sono mangiate travi, ossa, un cerchio di ruota
static func _cenere(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var ce := Color(0.098, 0.090, 0.088)
	var no := FastNoiseLite.new()
	no.seed = r.randi() % 1000
	no.frequency = 0.55
	const N := 18
	const G := 6
	var an: Array = []
	var pende := _g(r.randf() * TAU, 0.22)
	for g in G + 1:
		var f := float(g) / G
		var gg: Array = []
		for s in N:
			var a := TAU * s / N
			var ra := (1.0 + 0.22 * sin(a * 2.0 + no.seed) + 0.12 * sin(a * 3.0 + 1.0)) * 1.62 * (1.0 - f)
			var y := 0.62 * pow(sin(f * PI * 0.5), 1.35) - 0.08
			var p := _g(a, ra, y) + pende * f
			p.y += no.get_noise_2d(p.x * 2.0, p.z * 2.0) * 0.16 * minf(f * 3.0, 1.0)
			gg.append(p)
		an.append(gg)
	o.parte("cenere")
	for g in G:
		for s in N:
			var s2 := (s + 1) % N
			var c := _k(ce, r.randf_range(0.88, 1.08) * lerpf(0.72, 1.18, float(g) / G))
			o.tri(an[g][s], an[g + 1][s2], an[g][s2], c)
			o.tri(an[g][s], an[g + 1][s], an[g + 1][s2], c)
	o.parte("legno arso")
	for q in 6:
		var a := TAU * q / 6.0 + r.randf_range(-0.4, 0.4)
		var b := _g(a, r.randf_range(0.5, 1.1), 0.02)
		palo(o, b, b + _g(a + r.randf_range(-0.9, 0.9), r.randf_range(0.35, 0.8), r.randf_range(0.35, 0.95)), 0.075, 0.030, 5, _k(CARBONE, 1.5 * r.randf_range(0.7, 1.2)))
	o.parte("ruota")
	var rc := _g(r.randf() * TAU, 0.75, 0.30)
	var rb := Basis(Vector3(r.randf() - 0.5, 0, r.randf() - 0.5).normalized(), r.randf_range(0.7, 1.1))
	for i in 11:
		if i == 4:
			continue
		var a := TAU * i / 12.0
		var b := TAU * (i + 1) / 12.0
		o.tubo([rc + rb * _g(a, 0.46), rc + rb * _g(b, 0.46)], [0.032, 0.032], 4, _k(CARBONE, 1.5 * 1.2), 0.04)
		if i % 2 == 0:
			o.tubo([rc, rc + rb * _g(a, 0.45)], [0.026, 0.020], 4, _k(CARBONE, 1.5), 0.04)
	var at := r.randf() * TAU
	teschio(o, _g(at, 0.95, 0.20), _g(at + 0.4, 1.0), 1.2)
	o.parte("ossa")
	for i in 5:
		var a := at + r.randf_range(-0.7, 0.7)
		var b := _g(a, r.randf_range(0.9, 1.3), 0.14)
		osso(o, b, b + _g(r.randf() * TAU, 0.34, 0.05), 0.9)
	for i in 4:      # le costole che affiorano
		var b := _g(at + 2.6, 0.70, 0.18) + _g(at + 2.6 + PI / 2, (i - 1.5) * 0.13)
		o.tubo([b, b + _g(at + 2.6, 0.10, 0.26), b + _g(at + 2.6, 0.30, 0.34)], [0.022, 0.020, 0.0], 4, _k(OSSO, 0.8), 0.04)
	o.parte("braci")
	for q in 8:
		var a := r.randf() * TAU
		var d := r.randf_range(0.35, 1.05)
		o.palla(_g(a, d, lerpf(0.55, 0.14, d)), Vector3(0.055, 0.025, 0.04) * r.randf_range(0.7, 1.3), _k(BRACE, r.randf_range(0.55, 1.0)), 5, 3, 0.1)
