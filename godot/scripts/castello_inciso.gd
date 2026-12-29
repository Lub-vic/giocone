class_name CastelloInciso
extends W3DBuilder
## GLI ARREDI DI CASTEL MALORA NELLA GRAFICA NUOVA. Le composizioni sono quelle di CastelloPezzi, una per una; qui cambia come e'
## fatto ogni pezzo: le tavole sono assi con gli spigoli consumati, i mobili hanno montanti, traverse e specchiature, i pali sono
## torniti, le guglie hanno i ganci e il giglio, gli archi la cornice e il traforo, le stoffe pieghe e strappi, i ceri le colate.
## Li salva castello_arredi_costruisci.gd in scenes/oggetti_nuovi/<tipo>/.

enum {ALTRO, LEGNO, METALLO, PIETRA, STOFFA, LUCE}
const MATERIALE := {ALTRO: 7, LEGNO: 10, METALLO: 8, PIETRA: 35, STOFFA: 7}
const DI_PIETRA := ["camino_gotico", "altare_gotico", "madonna_velata", "busto_bendato", "bara_bimba", "colonna_gotica", "orologio_malora", "acquaio", "buffet_campane", "toeletta"]
const NERO := Color(0.016, 0.014, 0.02)

var pietre := false      # i grigi di questo arredo sono marmo (altrimenti ferro)


static func k(col: Color, f: float) -> Color:
	return Color(minf(col.r * f, 1.0), minf(col.g * f, 1.0), minf(col.b * f, 1.0), col.a)


func che(col: Color) -> int:
	if col.a < 0.99:
		return LUCE
	var hi := maxf(col.r, maxf(col.g, col.b))
	var lo := minf(col.r, minf(col.g, col.b))
	if hi < 0.035:
		return ALTRO
	var s := (hi - lo) / hi
	if col.b >= col.r:      # grigi freddi: ferro o marmo; se tirano al viola e' il crespo del lutto
		if col.g < col.r and s > 0.22 or s >= 0.24:
			return STOFFA
		return PIETRA if pietre else METALLO
	if s < 0.13:
		return PIETRA if pietre else ALTRO
	if s < 0.32:
		return STOFFA if hi < 0.6 else ALTRO
	if col.g / col.r < 0.34 or col.g <= col.b:
		return STOFFA
	if col.g / col.r > 0.64 and s > 0.6 or (hi > 0.29 and s > 0.7):
		return METALLO
	return LEGNO


func _su(q: int, asse := Vector3.ZERO) -> void:
	mat = MATERIALE.get(q, 0)
	grain = asse.normalized() if q == LEGNO and asse.length() > 0.001 else Vector3.ZERO


func _giu() -> void:
	mat = M_NONE
	grain = Vector3.ZERO


## una faccia che guarda verso `fuori`, comunque siano dati i punti
func _f(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, fuori: Vector3, col: Color) -> void:
	if (p2 - p0).cross(p3 - p1).dot(fuori) > 0.0:
		quad(p3, p2, p1, p0, col)
	else:
		quad(p0, p1, p2, p3, col)


func _t3(p0: Vector3, p1: Vector3, p2: Vector3, fuori: Vector3, col: Color) -> void:
	if (p1 - p0).cross(p2 - p0).dot(fuori) > 0.0:
		tri(p2, p1, p0, col)
	else:
		tri(p0, p1, p2, col)


# ------------------------------------------------------------------ parallelepipedi
## lo spigolo consumato: sei facce rientrate, dodici smussi piu' chiari, otto angoli
func smussata(t: Transform3D, m: Vector3, col: Color, sm: float, j := 0.05, storto := 0.0) -> void:
	var h := m * 0.5
	var px: Array = []
	var py: Array = []
	var pz: Array = []
	for i in 8:
		var s := Vector3(1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0)
		var o := Vector3(rn.randf_range(-storto, storto), rn.randf_range(-storto, storto), rn.randf_range(-storto, storto))
		px.append(t * (s * Vector3(h.x, h.y - sm, h.z - sm) + o))
		py.append(t * (s * Vector3(h.x - sm, h.y, h.z - sm) + o))
		pz.append(t * (s * Vector3(h.x - sm, h.y - sm, h.z) + o))
	var fc := [px, py, pz]
	var bs := [t.basis.x, t.basis.y, t.basis.z]
	for a in 3:
		var u := 1 << ((a + 1) % 3)
		var w := 1 << ((a + 2) % 3)
		for s in 2:
			if a == 1 and s == 0:
				continue
			var q := (1 << a) * s
			var p: Array = fc[a]
			_f(p[q], p[q + u], p[q + u + w], p[q + w], bs[a] * (1.0 if s else -1.0), shade(col, j))
	var orlo := k(shade(col, 0.0), 1.16)
	for a in 3:      # gli smussi lungo l'asse a, fra le facce dei due altri assi
		var b1 := (a + 1) % 3
		var b2 := (a + 2) % 3
		for e in 4:
			var q := (1 << b1) * (e & 1) + (1 << b2) * (e >> 1)
			if (b1 == 1 and e & 1 == 0) or (b2 == 1 and e >> 1 == 0):
				continue
			var via: Vector3 = bs[b1] * (1.0 if e & 1 else -1.0) + bs[b2] * (1.0 if e >> 1 else -1.0)
			_f(fc[b1][q], fc[b1][q + (1 << a)], fc[b2][q + (1 << a)], fc[b2][q], via, orlo)
	for i in 8:
		if i & 2:
			_t3(px[i], py[i], pz[i], bs[0] * (1.0 if i & 1 else -1.0) + bs[1] + bs[2] * (1.0 if i & 4 else -1.0), orlo)


func _assi_di(t: Transform3D, m: Vector3) -> Array:      # gli assi dal piu' lungo al piu' corto
	var o := [0, 1, 2]
	o.sort_custom(func(a: int, b: int) -> bool: return m[a] > m[b])
	return o


func box(t: Transform3D, size: Vector3, col: Color, j := 0.07, skip := 8) -> void:
	var q := che(col)
	if q == LUCE:
		super.box(t, size, col, j, skip)
		return
	var o := _assi_di(t, size)
	var lu: float = size[o[0]]
	var la: float = size[o[1]]
	var sp: float = size[o[2]]
	_su(q, t.basis[o[0]])
	if lu < 0.10 or q == ALTRO or sp < 0.018:
		super.box(t, size, col, j, skip)
	elif q == STOFFA:
		if sp < 0.12 and la > 0.2:
			_drappo(t, size, o, col)
		else:
			_cuscino(t, size, col)
	elif q == LEGNO and sp > 0.24 and size.y > 0.34 and la > 0.4:
		_mobile(t, size, col)
	elif la > 0.40 and q == LEGNO:
		_assito(t, size, o, col)
	elif q == PIETRA and lu > 1.0 and sp > 0.05:
		_filare(t, size, o, col)
	else:
		smussata(t, size, col, clampf(sp * 0.18, 0.006, 0.028), 0.05, minf(sp * 0.03, 0.006))
	_giu()


## un piano di assi accostate, ognuna col suo tono; qualcuna si e' imbarcata
func _assito(t: Transform3D, m: Vector3, o: Array, col: Color) -> void:
	var n := maxi(2, roundi(m[o[1]] / 0.21))
	var l := m[o[1]] / n
	for i in n:
		var p := Vector3.ZERO
		p[o[1]] = (i + 0.5) * l - m[o[1]] * 0.5
		p[o[2]] = rn.randf_range(-0.004, 0.006)
		p[o[0]] = rn.randf_range(-0.008, 0.008)
		var s := m
		s[o[1]] = l - 0.012
		smussata(t * Transform3D(Basis.IDENTITY, p), s, k(col, rn.randf_range(0.82, 1.14)), minf(0.014, m[o[2]] * 0.25), 0.04, 0.002)


## marmo a pezzi: lastre accostate con la fuga, qualche spigolo e' saltato
func _filare(t: Transform3D, m: Vector3, o: Array, col: Color) -> void:
	var n := maxi(2, roundi(m[o[0]] / 0.8))
	var a := -m[o[0]] * 0.5
	for i in n:
		var e := -m[o[0]] * 0.5 + m[o[0]] * (i + 1.0) / n + (rn.randf_range(-0.07, 0.07) if i < n - 1 else 0.0)
		var p := Vector3.ZERO
		p[o[0]] = (a + e) * 0.5
		var s := m
		s[o[0]] = e - a - 0.012
		smussata(t * Transform3D(Basis.IDENTITY, p), s, k(col, rn.randf_range(0.88, 1.10)), minf(0.03, m[o[2]] * 0.22), 0.05, minf(0.008, m[o[2]] * 0.05))
		a = e


## un mobile: il corpo, i montanti agli spigoli, le traverse, le specchiature sui fianchi e il piano di assi
func _mobile(t: Transform3D, m: Vector3, col: Color) -> void:
	var g := func(p: Vector3) -> Transform3D: return t * Transform3D(Basis.IDENTITY, p)
	var h := m * 0.5
	var mo := clampf(minf(m.x, m.z) * 0.12, 0.05, 0.09)
	grain = t.basis.y.normalized()
	super.box(t, m - Vector3(0.03, 0.0, 0.03), k(col, 0.72), 0.04, 8 + (4 if m.y < 1.4 else 0))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			smussata(g.call(Vector3(x * (h.x - mo * 0.42), 0, z * (h.z - mo * 0.42))), Vector3(mo, m.y, mo), k(col, 1.12), 0.012, 0.05)
	var tr := clampf(m.y * 0.10, 0.05, 0.10)
	for y: float in [-1.0, 1.0]:
		var yy := y * (h.y - tr * 0.5)
		grain = t.basis.x.normalized()
		for z: float in [-1.0, 1.0]:
			smussata(g.call(Vector3(0, yy, z * (h.z - 0.012))), Vector3(m.x - mo, tr, 0.03), k(col, 1.05), 0.008)
		grain = t.basis.z.normalized()
		for x: float in [-1.0, 1.0]:
			smussata(g.call(Vector3(x * (h.x - 0.012), yy, 0)), Vector3(0.03, tr, m.z - mo), k(col, 1.05), 0.008)
	grain = t.basis.y.normalized()
	for x: float in [-1.0, 1.0]:      # i fianchi: due specchi, uno sopra l'altro
		var righe := 2 if m.y > 1.2 else 1
		for r in righe:
			var al := (m.y - tr * 2.0) / righe
			smussata(g.call(Vector3(x * (h.x - 0.006), -h.y + tr + al * (r + 0.5), 0)), Vector3(0.02, al - 0.10, m.z - mo * 2.0 - 0.08), k(col, 0.95), 0.009)
	if m.y < 1.4:
		grain = Vector3.ZERO
		_su(LEGNO, t.basis.x if m.x > m.z else t.basis.z)
		_assito(g.call(Vector3(0, h.y - 0.02, 0)), Vector3(m.x - 0.01, 0.04, m.z - 0.01), [0, 2, 1] if m.x > m.z else [2, 0, 1], k(col, 1.08))


## stoffa stesa: ondula, e sui bordi cade
func _drappo(t: Transform3D, m: Vector3, o: Array, col: Color) -> void:
	var nu := clampi(ceili(m[o[0]] / 0.13), 3, 26)
	var nv := clampi(ceili(m[o[1]] / 0.13), 2, 12)
	var fa := rn.randf() * 9.0
	var su := Vector3.ZERO
	su[o[2]] = 1.0 if (t.basis[o[2]] as Vector3).y >= -0.01 else -1.0
	if absf((t.basis[o[2]] as Vector3).normalized().y) < 0.3 and (t.basis[o[2]] as Vector3).z < 0.0:
		su[o[2]] = -1.0
	var g: Array = []
	for i in nu + 1:
		for q in nv + 1:
			var a := float(i) / nu - 0.5
			var b := float(q) / nv - 0.5
			var p := Vector3.ZERO
			p[o[0]] = a * m[o[0]]
			p[o[1]] = b * m[o[1]]
			var onda := sin(a * m[o[0]] * 9.0 + sin(b * m[o[1]] * 5.0 + fa) * 1.6 + fa) * 0.5 + sin(b * m[o[1]] * 13.0 + a * 4.0 + fa) * 0.35
			var lembo := minf(0.5 - absf(a), 0.5 - absf(b))
			p[o[2]] = su[o[2]] * (m[o[2]] * 0.5 + onda * minf(0.012, m[o[2]] * 0.3 + 0.004)) * (1.0 if lembo > 0.001 else 0.55)
			g.append([t * p, onda])
	for i in nu:
		for q in nv:
			var v0: Array = g[i * (nv + 1) + q]
			var v1: Array = g[(i + 1) * (nv + 1) + q]
			var v2: Array = g[(i + 1) * (nv + 1) + q + 1]
			var v3: Array = g[i * (nv + 1) + q + 1]
			_f(v0[0], v1[0], v2[0], v3[0], t.basis * su, k(shade(col, 0.03), 1.0 + 0.16 * (float(v0[1]) + float(v2[1])) * 0.5))
	super.box(t, m * Vector3(0.985, 0.985, 0.985) - (su.abs() * m[o[2]] * 0.4), k(col, 0.72), 0.03, 8)


## imbottitura: gli spigoli non ci sono, il mezzo e' piu' gonfio, le cuciture tirano
func _cuscino(t: Transform3D, m: Vector3, col: Color) -> void:
	var fa := rn.randf() * 6.0
	_gonfio(func(d: Vector3) -> Vector3:
		var e := Vector3(signf(d.x) * pow(absf(d.x), 0.42), signf(d.y) * pow(absf(d.y), 0.55), signf(d.z) * pow(absf(d.z), 0.42))
		return t * (e * m * 0.5 * (1.0 + 0.025 * sin(d.x * 9.0 + d.z * 7.0 + fa))), t.origin, 14, 7, col)


func _gonfio(fn: Callable, ce: Vector3, seg: int, giri: int, col: Color) -> void:
	var an: Array = []
	for r in giri + 1:
		var f := -PI * 0.5 + PI * r / giri
		var a: Array = []
		for s in seg:
			var q := TAU * (s + 0.5) / seg
			a.append(fn.call(Vector3(cos(f) * cos(q), sin(f), cos(f) * sin(q))))
		an.append(a)
	for r in giri:
		for s in seg:
			var z := (s + 1) % seg
			var me: Vector3 = (an[r][s] + an[r + 1][z]) * 0.5
			var cc := k(shade(col, 0.03), 0.78 + 0.30 * float(r) / giri)
			if r == 0:
				_t3(an[0][0], an[1][s], an[1][z], me - ce, cc)
			elif r == giri - 1:
				_t3(an[r][s], an[r][z], an[giri][0], me - ce, cc)
			else:
				_f(an[r][s], an[r][z], an[r + 1][z], an[r + 1][s], me - ce, cc)


# ------------------------------------------------------------------ cose tonde
func _giro(t: Transform3D, prof: Array, seg: int, col: Color, j := 0.05, tappo := true) -> void:
	var toni: Array = []
	for i in seg:
		toni.append(shade(col, j))
	for r in prof.size() - 1:
		var a: Vector2 = prof[r]
		var b: Vector2 = prof[r + 1]
		var sale := b - a
		for i in seg:
			var c0 := Vector3(cos(TAU * i / seg), 0, sin(TAU * i / seg))
			var c1 := Vector3(cos(TAU * (i + 1) / seg), 0, sin(TAU * (i + 1) / seg))
			var m := (c0 + c1).normalized()
			var fu := t.basis * (m * sale.y + Vector3(0, -sale.x, 0))
			var tono := 1.0 if sale.y > absf(sale.x) * 1.5 else (1.18 if sale.x < 0.0 else 0.66)
			_f(t * (c0 * a.x + Vector3(0, a.y, 0)), t * (c1 * a.x + Vector3(0, a.y, 0)), t * (c1 * b.x + Vector3(0, b.y, 0)), t * (c0 * b.x + Vector3(0, b.y, 0)), fu, k(toni[i], tono))
	if tappo:
		var u: Vector2 = prof[-1]
		if u.x > 0.004:
			for i in seg:
				var c0 := Vector3(cos(TAU * i / seg) * u.x, u.y, sin(TAU * i / seg) * u.x)
				var c1 := Vector3(cos(TAU * (i + 1) / seg) * u.x, u.y, sin(TAU * (i + 1) / seg) * u.x)
				_t3(t * Vector3(0, u.y, 0), t * c0, t * c1, t.basis.y, k(toni[i], 1.05))


func cyl(t: Transform3D, rb: float, rt: float, h: float, segs: int, col: Color, j := 0.07, cap := true) -> void:
	var q := che(col)
	var r := maxf(rb, rt)
	if q == LUCE:
		super.cyl(t, rb, rt, h, segs, col, j, cap)
		return
	_su(q, t.basis.y)
	if r < 0.032 or (h < 0.02 and r < 0.2) or q == ALTRO and r < 0.12:
		super.cyl(t, rb, rt, h, segs, col, j, cap)
	elif rt < 0.01:      # un tettuccio: scandole a giri
		for i in 5:
			var a := float(i) / 5.0
			var b := float(i + 1) / 5.0
			super.cyl(t * Transform3D(Basis(Vector3.UP, 0.2 * i), Vector3(0, h * a, 0)), lerpf(rb, 0, a) * 1.06, lerpf(rb, 0, b), h / 5.0, segs, k(col, 0.86 + 0.12 * (i % 3)), 0.10, i == 4)
	elif h < r * 0.45:      # un disco: orlo smussato e una gola tutt'attorno
		var s := minf(h * 0.35, 0.02)
		var pr: Array = [Vector2(rb - s, 0), Vector2(rb, s), Vector2(rt, h - s), Vector2(rt - s, h)]
		if r > 0.22 and h > 0.03:
			pr.append_array([Vector2(rt * 0.86, h), Vector2(rt * 0.84, h - 0.008), Vector2(rt * 0.80, h - 0.008), Vector2(rt * 0.78, h)])
		_giro(t, pr, maxi(segs, 12), col, 0.04, cap)
	elif h > r * 3.4 and q in [LEGNO, METALLO, PIETRA] and h > 0.3:
		if q == PIETRA:
			_giro(t, [Vector2(rb * 1.45, 0), Vector2(rb * 1.45, 0.05), Vector2(rb * 1.12, 0.10), Vector2(rb, 0.14), Vector2(rt, h - 0.14), Vector2(rt * 1.22, h - 0.12), Vector2(rt * 1.05, h - 0.08), Vector2(rt * 1.4, h)], maxi(segs, 8), col, 0.05, cap)
		else:      # tornito: anelli, balaustri, il fuso che si assottiglia
			var pr: Array = [Vector2(1.35, 0), Vector2(1.35, 0.035), Vector2(0.9, 0.06), Vector2(1.15, 0.10), Vector2(0.95, 0.13), Vector2(1.0, 0.30), Vector2(0.80, 0.46), Vector2(1.38, 0.49), Vector2(1.38, 0.515), Vector2(0.78, 0.55), Vector2(1.0, 0.74), Vector2(0.92, 0.90), Vector2(1.36, 0.93), Vector2(1.36, 0.965), Vector2(1.0, 1.0)]
			for i in pr.size():
				var v: Vector2 = pr[i]
				pr[i] = Vector2(v.x * lerpf(rb, rt, v.y), v.y * h)
			_giro(t, pr, maxi(segs, 7), col, 0.05, cap)
	else:      # vasi, pentole, tamburi: labbro e due fasce
		var b := r * 0.07
		_giro(t, [Vector2(rb * 0.92, 0), Vector2(rb, h * 0.05), Vector2(lerpf(rb, rt, 0.16), h * 0.16), Vector2(lerpf(rb, rt, 0.18) + b, h * 0.18), Vector2(lerpf(rb, rt, 0.24) + b, h * 0.24), Vector2(lerpf(rb, rt, 0.26), h * 0.26),
			Vector2(lerpf(rb, rt, 0.86), h * 0.86), Vector2(rt + b, h * 0.89), Vector2(rt + b, h * 0.97), Vector2(rt, h)], maxi(segs, 9), col, 0.05, cap)
	_giu()


func palla(p: Vector3, r: Vector3, col: Color, seg := 7, rings := 4, wob := 0.035) -> void:
	var q := che(col)
	if q == LUCE:
		super.palla(p, r, col, seg, rings, wob)
		return
	_su(q)
	if q == LEGNO or q == METALLO:
		mat = 8
	if q == STOFFA and maxf(r.x, r.z) > 0.15 and r.y < maxf(r.x, r.z) * 0.62:      # un cuscino vero
		_cuscino(Transform3D(Basis.IDENTITY, p), r * 2.0, col)
	else:
		super.palla(p, r, col, maxi(seg, 8) if maxf(r.x, r.z) > 0.09 else seg, maxi(rings, 6) if maxf(r.x, r.z) > 0.09 else rings, wob)
	_giu()


# ------------------------------------------------------------------ sagome
func _stringi(co: Array, d: float) -> Array:      # il contorno rientrato di d
	var out: Array = []
	var n := co.size()
	var area := 0.0
	for i in n:
		area += (co[i] as Vector2).cross(co[(i + 1) % n])
	var v := 1.0 if area > 0.0 else -1.0
	for i in n:
		var a: Vector2 = co[(i + n - 1) % n]
		var b: Vector2 = co[i]
		var e: Vector2 = co[(i + 1) % n]
		var n1 := (b - a).orthogonal().normalized() * -v
		var n2 := (e - b).orthogonal().normalized() * -v
		var m := n1 + n2
		out.append(b + (m.normalized() * d / maxf(0.45, m.length() * 0.5) if m.length() > 0.05 else n1 * d))
	return out


func lastra(t: Transform3D, contorno: Array, spessore: float, col: Color) -> void:
	var q := che(col)
	var a := Vector2(INF, INF)
	var e := -a
	for p: Vector2 in contorno:
		a = a.min(p)
		e = e.max(p)
	var m := e - a
	if q in [LUCE, ALTRO, STOFFA] or minf(m.x, m.y) < 0.24 or contorno.size() > 12 or contorno.size() < 5:
		_su(q, t.basis.y)
		if q == LUCE:
			_giu()
		super.lastra(t, contorno, spessore, col)
		_giu()
		return
	_su(q, t.basis.y if m.y > m.x else t.basis.x)
	var f := spessore * 0.5
	var largo := clampf(minf(m.x, m.y) * 0.075, 0.022, 0.065)
	var gola := minf(0.022, spessore * 0.45)
	var ver := 1.0 if t.basis.z.dot(Vector3(0, 0.6, 1)) >= 0.0 else -1.0      # il davanti e' dove si guarda
	var giri := [[contorno, -f], [contorno, f - 0.010], [_stringi(contorno, 0.010), f], [_stringi(contorno, largo), f], [_stringi(contorno, largo + 0.014), f - gola]]
	var n := contorno.size()
	var ce := (a + e) * 0.5
	for g in giri.size() - 1:
		for i in n:
			var z := (i + 1) % n
			var p0: Vector2 = giri[g][0][i]
			var p1: Vector2 = giri[g][0][z]
			var p2: Vector2 = giri[g + 1][0][z]
			var p3: Vector2 = giri[g + 1][0][i]
			var via := ((p0 + p1) * 0.5 - ce).normalized()
			var fu: Vector3 = [t.basis * Vector3(via.x, via.y, 0), t.basis * Vector3(via.x, via.y, ver), t.basis * Vector3(0, 0, ver), t.basis * Vector3(-via.x, -via.y, ver * 0.4)][g]
			_f(t * Vector3(p0.x, p0.y, giri[g][1] * ver), t * Vector3(p1.x, p1.y, giri[g][1] * ver), t * Vector3(p2.x, p2.y, giri[g + 1][1] * ver), t * Vector3(p3.x, p3.y, giri[g + 1][1] * ver), fu, k(shade(col, 0.04), [0.8, 1.2, 1.1, 0.6][g]))
	var fondo: Array = giri[-1][0]
	var zf: float = giri[-1][1] * ver
	for i in n:
		_t3(t * Vector3(ce.x, ce.y, zf), t * Vector3(fondo[i].x, fondo[i].y, zf), t * Vector3(fondo[(i + 1) % n].x, fondo[(i + 1) % n].y, zf), t.basis.z * ver, shade(k(col, 0.82), 0.03))
		_t3(t * Vector3(ce.x, ce.y, -f * ver), t * Vector3(contorno[i].x, contorno[i].y, -f * ver), t * Vector3(contorno[(i + 1) % n].x, contorno[(i + 1) % n].y, -f * ver), t.basis.z * -ver, k(shade(col, 0.0), 0.7))
	if n == 9 and m.x > 0.46 and m.y > 0.6:      # il traforo: due lancette e l'occhio
		var w := m.x * 0.5 - largo * 1.6
		for s: float in [-0.5, 0.5]:
			_cordone(t, CastelloStile.arco(w, m.y * 0.56, 3), Vector2(ce.x + s * w * 1.02, a.y + largo), zf + 0.004 * ver, 0.014, k(col, 1.15))
		var oc: Array = []
		for i in 8:
			oc.append(Vector2.from_angle(TAU * i / 8.0) * w * 0.30)
		_cordone(t, oc, Vector2(ce.x, a.y + m.y * 0.70), zf + 0.004 * ver, 0.014, k(col, 1.15))
	_giu()


func _cordone(t: Transform3D, co: Array, dove: Vector2, z: float, sp: float, col: Color) -> void:
	for i in co.size():
		var a: Vector2 = co[i] + dove
		var b: Vector2 = co[(i + 1) % co.size()] + dove
		var d := (b - a).normalized()
		var n := d.orthogonal() * sp
		var p0 := t * Vector3(a.x - n.x, a.y - n.y, z)
		var p1 := t * Vector3(b.x - n.x, b.y - n.y, z)
		var p2 := t * Vector3(b.x + n.x, b.y + n.y, z)
		var p3 := t * Vector3(a.x + n.x, a.y + n.y, z)
		var su := t.basis.z.normalized() * sp * signf(z if absf(z) > 0.0001 else 1.0)
		var c0 := t * Vector3(a.x, a.y, z) + su
		var c1 := t * Vector3(b.x, b.y, z) + su
		_f(p0, p1, c1, c0, su * 0.6 - t.basis * Vector3(n.x, n.y, 0), k(col, 0.92))
		_f(p3, p2, c1, c0, su * 0.6 + t.basis * Vector3(n.x, n.y, 0), k(col, 1.12))


## le guglie: un pinnacolo a quattro facce coi ganci sugli spigoli e il giglio in cima. Il resto e' una scheggia, come sempre
func shard(p0: Vector3, p1: Vector3, w1_: float, w2_: float, col: Color, t := 0.4, j := 0.15, wob := 0.12) -> void:
	var q := che(col)
	if q == LUCE:
		super.shard(p0, p1, w1_, w2_, col, t, j, wob)
		return
	var d := p1 - p0
	_su(q, d)
	if q in [LEGNO, METALLO, PIETRA] and w1_ >= 0.042 and d.length() > 0.24 and t <= 0.35 and d.normalized().y > 0.9:
		_pinnacolo(p0, d.length(), w1_, col)
	else:
		super.shard(p0, p1, w1_, w2_, col, t, j, wob)
	_giu()


func _pinnacolo(p: Vector3, h: float, r: float, col: Color) -> void:
	var pie := h * 0.26
	smussata(Transform3D(Basis.IDENTITY, p + Vector3(0, pie * 0.5, 0)), Vector3(r * 1.5, pie, r * 1.5), col, r * 0.18, 0.04)
	for i in 4:      # i quattro frontoncini
		var g := Basis(Vector3.UP, PI * 0.5 * i)
		_t3(p + g * Vector3(-r * 0.9, pie, r * 0.92), p + g * Vector3(r * 0.9, pie, r * 0.92), p + g * Vector3(0, pie + r * 1.7, r * 0.80), g * Vector3.BACK, k(col, 1.2))
	var a: Array = []
	for i in 4:
		a.append(p + Basis(Vector3.UP, PI * 0.5 * i) * Vector3(r * 0.72, pie, r * 0.72))
	var cima := p + Vector3(0, h * 0.90, 0)
	for i in 4:
		var z := (i + 1) % 4
		_t3(a[i], a[z], cima, (a[i] + a[z]) * 0.5 - p, shade(col, 0.08))
		for g in 3:      # i ganci
			var u := 0.18 + 0.25 * g
			var c0: Vector3 = (a[i] as Vector3).lerp(cima, u)
			var via: Vector3 = ((a[i] as Vector3) - p) * Vector3(1, 0, 1)
			var gr := r * (0.62 - 0.14 * g)
			var pu := c0 + via.normalized() * gr + Vector3(0, gr * 0.55, 0)
			var tr := via.normalized().cross(Vector3.UP) * gr * 0.34
			_t3(c0 + tr - Vector3(0, gr * 0.3, 0), c0 - tr - Vector3(0, gr * 0.3, 0), pu, Vector3.DOWN + via, k(col, 0.8))
			_t3(c0 + tr - Vector3(0, gr * 0.3, 0), c0 + Vector3(0, gr * 0.6, 0), pu, tr, k(col, 1.1))
			_t3(c0 - tr - Vector3(0, gr * 0.3, 0), c0 + Vector3(0, gr * 0.6, 0), pu, -tr, k(col, 1.1))
	super.palla(cima, Vector3(r * 0.34, r * 0.26, r * 0.34), k(col, 1.2), 6, 3, 0.0)
	super.shard(cima, p + Vector3(0, h * 1.02, 0), r * 0.24, r * 0.24, k(col, 1.25), 0.35, 0.0, 0.0)


## tubi: le curve sono curve, e se e' stoffa e' una colonna di pieghe
func tubo(pts: Array, radii: Array, sides: int, col: Color, wob := 0.12, cap := true, torci := 0.35) -> void:
	var q := che(col)
	if q == LUCE:
		super.tubo(pts, radii, sides, col, wob, cap, torci)
		return
	var asse: Vector3 = (pts[-1] as Vector3) - (pts[0] as Vector3)
	_su(q, asse)
	var p := pts
	var ra := radii
	if pts.size() >= 3 and asse.length() > 0.12:
		p = []
		ra = []
		for i in pts.size() - 1:
			p.append(pts[i])
			ra.append(radii[i])
			var a: Vector3 = pts[maxi(i - 1, 0)]
			var e: Vector3 = pts[mini(i + 2, pts.size() - 1)]
			p.append((pts[i] as Vector3).cubic_interpolate(pts[i + 1], a, e, 0.5))
			ra.append((float(radii[i]) + float(radii[i + 1])) * 0.5)
		p.append(pts[-1])
		ra.append(radii[-1])
	var grosso := 0.0
	for x in ra:
		grosso = maxf(grosso, x)
	if q == STOFFA and grosso > 0.045 and asse.length() > 0.5:
		_tenda(p, ra, col)
	else:
		super.tubo(p, ra, maxi(sides, 6) if grosso > 0.05 else sides, col, minf(wob, 0.06), cap, torci if torci == 0.0 else 0.12)
	_giu()


func _tenda(p: Array, ra: Array, col: Color) -> void:
	const N := 10
	var an: Array = []
	var fa := rn.randf() * TAU
	for i in p.size():
		var d: Vector3 = ((p[mini(i + 1, p.size() - 1)] as Vector3) - (p[maxi(i - 1, 0)] as Vector3)).normalized()
		var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var w := d.cross(u)
		var a: Array = []
		for s in N:
			var r := float(ra[i]) * (1.28 if s % 2 == 0 else 0.70) * (1.0 + 0.10 * sin(s * 2.3 + i * 0.8 + fa))
			a.append((p[i] as Vector3) + (u * cos(TAU * s / N + fa) + w * sin(TAU * s / N + fa)) * r)
		an.append(a)
	for i in p.size() - 1:
		for s in N:
			var z := (s + 1) % N
			_f(an[i][s], an[i][z], an[i + 1][z], an[i + 1][s], ((an[i][s] as Vector3) + an[i + 1][z]) * 0.5 - ((p[i] as Vector3) + p[i + 1]) * 0.5, k(shade(col, 0.04), 1.18 if s % 4 < 2 else 0.82))


func lattice(p00: Vector3, p10: Vector3, p01: Vector3, p11: Vector3, nx: int, ny: int, col: Color, j: float, bulge: float, nrm: Vector3, holes := 0.0, jag := 0.0) -> void:
	_su(STOFFA)
	super.lattice(p00, p10, p01, p11, nx * 2, ny * 2, col, minf(j, 0.12), bulge * 0.45, nrm, maxf(holes, 0.02), maxf(jag, 0.03))
	_giu()


# ------------------------------------------------------------------ gli attrezzi di CastelloPezzi che qui hanno una forma loro
## stoffa che cade dalla vita a terra: la campana si apre, l'orlo e' liso e a tratti strappato
func telo(p: Vector3, rx: float, rz: float, h: float, col: Color, sopra := 0.5, pieghe := 9) -> void:
	_su(STOFFA if che(col) == STOFFA else che(col))
	if mat == 10:
		mat = 7
	var n := pieghe * 2
	var giri := 6 if h > 0.3 else 3
	var ph := rn.randf() * 6.0
	var an: Array = []
	for g in giri + 1:
		var u := float(g) / giri
		var ape := lerpf(1.0, sopra, pow(u, 0.72))
		var am := 0.17 * (1.0 - u * 0.75)
		var a: Array = []
		for i in n:
			var q := TAU * i / n + 0.10 * sin(u * 3.0 + ph)
			var f := ape * (1.0 + (am if i % 2 == 0 else -am) + 0.05 * sin(q * 3.0 + ph))
			var y := h * u
			if g == 0:
				y += (rn.randf_range(0.0, 0.05) + (0.16 if rn.randf() < 0.10 else 0.0)) * minf(h, 0.8)
			a.append(p + Vector3(cos(q) * rx * f, y, sin(q) * rz * f))
		an.append(a)
	for g in giri:
		for i in n:
			var z := (i + 1) % n
			var me: Vector3 = (an[g][i] + an[g + 1][z]) * 0.5
			_f(an[g][i], an[g][z], an[g + 1][z], an[g + 1][i], me - Vector3(p.x, me.y - 0.02, p.z), k(shade(col, 0.05), (1.22 if i % 2 == 0 else 0.76) * lerpf(0.74, 1.05, float(g) / giri)))
	for i in n:
		_t3(p + Vector3(0, h * 1.05, 0), an[giri][i], an[giri][(i + 1) % n], Vector3.UP, k(col, 1.12))
	_giu()


## una testa di porcellana: il naso, le palpebre pesanti, le crepe, le ciocche; e un'occhiaia piu' fonda dell'altra
func volto(p: Vector3, s: float, capelli: Color, c := Color(0.62, 0.56, 0.52)) -> void:
	_su(ALTRO)
	var sq := func(d: Vector3) -> Vector3:
		var g := 1.0 - 0.16 * smoothstep(-0.2, -0.9, d.y) * absf(d.x)
		return p + Vector3(d.x * s * 0.98 * g, d.y * s * 1.16, d.z * s * (1.0 - 0.10 * smoothstep(0.5, 1.0, d.z)))
	_gonfio(sq, p, 12, 8, c)
	super.shard(p + Vector3(0, s * 0.16, s * 0.84), p + Vector3(0, -s * 0.20, s * 1.08), s * 0.11, s * 0.08, k(c, 1.05), 0.75, 0.0, 0.0)
	for x: float in [-1.0, 1.0]:
		super.palla(p + Vector3(x * s * 0.38, s * 0.14, s * 0.80), Vector3(s * (0.25 if x < 0.0 else 0.29), s * 0.24, s * 0.16), k(c, 0.34), 7, 4, 0.0)
		super.palla(p + Vector3(x * s * 0.38, s * 0.12, s * 0.89), Vector3(s * 0.15, s * 0.17, s * 0.10), NERO, 6, 4, 0.0)
		super.palla(p + Vector3(x * s * 0.50, -s * 0.28, s * 0.74), Vector3(s * 0.20, s * 0.13, s * 0.10), k(Color(c.r, c.g * 0.74, c.b * 0.72), 0.92), 6, 3, 0.0)
		for q in 4:      # le ciocche
			var a := 0.5 + q * 0.42
			super.tubo([p + Vector3(x * s * 0.62 * sin(a), s * 0.86, -s * 0.1 + cos(a) * s * 0.35), p + Vector3(x * s * (0.9 + 0.08 * q), s * 0.1, cos(a) * s * 0.55), p + Vector3(x * s * (1.02 + 0.05 * (q % 2)), -s * (0.75 + 0.18 * (q % 2)), cos(a) * s * 0.5)], [s * 0.24, s * 0.20, s * 0.05], 5, k(capelli, 0.8 + 0.18 * q), 0.05)
	super.palla(p + Vector3(0, s * 0.42, -s * 0.30), Vector3(s * 1.08, s * 0.86, s * 0.94), capelli, 11, 6, 0.03)
	super.box(Transform3D(Basis.IDENTITY, p + Vector3(0, -s * 0.46, s * 0.90)), Vector3(s * 0.30, s * 0.07, s * 0.12), Color(0.17, 0.03, 0.04), 0.0)
	var cr: Array = [Vector3(0.10, 0.62, 0.80), Vector3(0.24, 0.40, 0.92), Vector3(0.16, 0.18, 1.0), Vector3(0.34, -0.06, 0.94), Vector3(0.30, -0.34, 0.86)]
	for i in cr.size() - 1:
		super.shard(p + (cr[i] as Vector3) * s, p + (cr[i + 1] as Vector3) * s, s * 0.03, s * 0.03, k(c, 0.25), 0.5, 0.0, 0.0)
	_giu()


## il cero che cola: la pozza alla base, le colate, lo stoppino
func cero(p: Vector3, h: float) -> void:
	_su(ALTRO)
	var c := Color(0.50, 0.45, 0.33)
	_giro(Transform3D(Basis.IDENTITY, p), [Vector2(0.085, 0), Vector2(0.075, 0.015), Vector2(0.050, 0.025), Vector2(0.046, h * 0.5), Vector2(0.044, h - 0.01), Vector2(0.036, h), Vector2(0.018, h - 0.012)], 7, c, 0.06)
	for i in 3:
		var a := rn.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a)) * 0.044
		super.tubo([p + d + Vector3(0, h, 0), p + d * 1.15 + Vector3(0, h * rn.randf_range(0.45, 0.8), 0), p + d * 1.2 + Vector3(0, h * rn.randf_range(0.1, 0.4), 0)], [0.014, 0.016, 0.011], 4, k(c, 0.92), 0.0)
	_giu()


func _steso(co: Array, y: float, col: Color) -> void:
	CastelloStile.piano(self, co, y, col)


## il persiano: bordo a tre gale, cantonali ad arco, il medaglione che da lontano e' un occhio; liso, coi colori mangiati dalla polvere
func tappeto(w: float, z: float, c: Color) -> void:
	mat = 8
	var oro := Color(0.215, 0.155, 0.068)
	var campo := k(c, 0.62)
	var scuro := k(c, 0.36)
	var ret := func(m: float) -> Array: return [Vector2(-w + m, -z + m), Vector2(w - m, -z + m), Vector2(w - m, z - m), Vector2(-w + m, z - m)]
	for e: Array in [[0.0, 0.050, scuro], [0.10, 0.056, k(oro, 0.60)], [0.15, 0.060, k(c, 0.44)], [0.55, 0.066, k(oro, 0.55)], [0.59, 0.070, scuro], [0.68, 0.074, campo]]:
		_steso(ret.call(e[0]), e[1], e[2])
	var fiore := func(p: Vector2, s: float, a: float, y: float, col: Color) -> void:
		_steso(CastelloStile.cerchio(s, 10, s * 0.52).map(func(v: Vector2) -> Vector2: return p + v.rotated(a)), y, col)
		_steso(CastelloStile.cerchio(s * 0.34, 5).map(func(v: Vector2) -> Vector2: return p + v), y + 0.005, k(col, 0.45))
	var nx := roundi((w * 2.0 - 0.7) / 0.46)      # la gala dei fiori: uno chiaro, uno spento, e la foglia fra i due
	var nz := roundi((z * 2.0 - 0.7) / 0.46)
	for s: float in [-1.0, 1.0]:
		for i in nx + 1:
			var x := lerpf(-w + 0.35, w - 0.35, float(i) / nx)
			fiore.call(Vector2(x, s * (z - 0.35)), 0.125 if i % 2 == 0 else 0.095, i * 0.7, 0.066, k(oro, 0.92 if i % 2 == 0 else 0.55))
		for i in range(1, nz):
			var y := lerpf(-z + 0.35, z - 0.35, float(i) / nz)
			fiore.call(Vector2(s * (w - 0.35), y), 0.125 if i % 2 == 0 else 0.095, i * 0.7, 0.066, k(oro, 0.92 if i % 2 == 0 else 0.55))
	var cw := w - 0.68
	var cz := z - 0.68
	for sx: float in [-1.0, 1.0]:      # i cantonali: un quarto di rosone
		for sz: float in [-1.0, 1.0]:
			for e: Array in [[1.0, 0.080, k(oro, 0.50)], [0.94, 0.084, k(c, 0.34)], [0.62, 0.088, k(c, 0.72)], [0.36, 0.092, k(oro, 0.62)]]:
				var co: Array = [Vector2(sx * cw, sz * cz)]
				for i in 9:
					var a := PI * 0.5 * i / 8.0
					var ra: float = float(e[0]) * (1.0 if i % 2 == 0 else 0.86)
					co.append(Vector2(sx * (cw - cos(a) * cw * 0.46 * ra), sz * (cz - sin(a) * cz * 0.60 * ra)))
				_steso(co, e[1], e[2])
	for i in 26:      # i fiorellini del campo
		var p := Vector2(rn.randf_range(-cw, cw) * 0.93, rn.randf_range(-cz, cz) * 0.90)
		var q := Vector2(p.x / (cw * 0.66), p.y / (cz * 0.80)).length()
		if q > 1.05 and (absf(p.x) < cw * 0.5 or absf(p.y) < cz * 0.34):
			fiore.call(p, 0.065, rn.randf() * 6.0, 0.080, k(oro, 0.50))
	var giro := func(f: float, dente: float) -> Array:
		var co: Array = []
		for i in 48:
			var a := TAU * i / 48.0
			var u: float = f * (1.0 - dente * (0.5 - 0.5 * cos(a * 12.0)))
			co.append(Vector2(cos(a) * cw * 0.62, sin(a) * cz * 0.76) * u)
		return co
	for e: Array in [[1.0, 0.16, 0.096, k(oro, 0.62)], [0.94, 0.16, 0.100, k(c, 0.30)], [0.70, 0.12, 0.104, k(c, 0.95)], [0.65, 0.12, 0.108, k(c, 0.52)], [0.42, 0.10, 0.112, k(oro, 0.70)], [0.37, 0.10, 0.116, k(c, 0.40)], [0.20, 0.0, 0.120, NERO]]:
		_steso(giro.call(e[0], e[1]), e[2], e[3])
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		fiore.call(Vector2(cos(a) * cw * 0.62, sin(a) * cz * 0.76) * 0.80, 0.075, a, 0.106, k(oro, 0.66))
	for s: float in [-1.0, 1.0]:      # i pendenti alle due punte
		_steso([Vector2(s * cw * 0.63, 0), Vector2(s * cw * 0.70, -0.13), Vector2(s * cw * 0.84, 0), Vector2(s * cw * 0.70, 0.13)], 0.086, k(oro, 0.62))
		_steso([Vector2(s * cw * 0.66, 0), Vector2(s * cw * 0.70, -0.08), Vector2(s * cw * 0.79, 0), Vector2(s * cw * 0.70, 0.08)], 0.090, k(c, 0.34))
	for s: float in [-1.0, 1.0]:      # la frangia: fili annodati, qualcuno manca
		for i in roundi(z * 2.0 / 0.11):
			if rn.randf() < 0.12:
				continue
			var y := -z + (i + 0.5) * 0.11
			var l := rn.randf_range(0.10, 0.20)
			var st := rn.randf_range(-0.04, 0.04)
			_steso([Vector2(s * (w - 0.03), y - 0.028), Vector2(s * (w + l), y + st - 0.014), Vector2(s * (w + l), y + st + 0.014), Vector2(s * (w - 0.03), y + 0.028)], 0.046, Color(0.20, 0.180, 0.140) if rn.randf() < 0.7 else Color(0.135, 0.12, 0.095))
	for i in 7:      # liso: la polvere e i passi hanno mangiato il disegno
		var p := Vector2(rn.randf_range(-0.7, 0.7) * w, rn.randf_range(-0.7, 0.7) * z)
		var a := rn.randf() * TAU
		for q in 3 + rn.randi() % 3:
			var d := Vector2.from_angle(a + rn.randf_range(-0.12, 0.12)) * rn.randf_range(0.14, 0.34)
			var o := p + d.orthogonal() * (q - 1.5) * 0.35
			var n := d.orthogonal().normalized() * 0.016
			_steso([o - d, o - n, o + d, o + n], 0.124, k(c, 0.30))
	_giu()
	SotterraneiNuovi.affina(self, 0, 0.55, 0.0, 0.0)      # il mondo e' curvo: una stesa grande affonda nel mezzo
