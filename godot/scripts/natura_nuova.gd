class_name NaturaNuova
extends RefCounted
## LE COSE DEL SOTTOBOSCO E DELLA PALUDE nella grafica nuova (28 dic): specchi d'acqua, canneti, tronchi marci, alberi secchi.
## L'acqua (parte "specchio") la disegna w3d.gdshader col materiale 18: qui si da' solo quanto si e' lontani dal centro
## (0 = largo, 1 = fuori), la riva frastagliata esce dal rumore. Le scene: alberi_costruisci.gd -> scenes/oggetti_nuovi/.

const SCORZA := Color(0.150, 0.128, 0.110)


static func _k(c: Color, f: float) -> Color:
	return Color(c.r * f, c.g * f, c.b * f, c.a)


static func _giro(a: float, d: float, y := 0.0) -> Vector3:
	return Vector3(cos(a) * d, y, sin(a) * d)


## uno specchio d'acqua ferma: `rad` = mezze misure dell'acqua (la riva di fango sporge di un terzo)
static func specchio(o: W3DBuilder, r: RandomNumberGenerator, rad: Vector2, n := 18) -> void:
	o.parte("specchio")
	var f1 := r.randf() * TAU
	var lobi := PackedFloat32Array()
	for i in n:
		var a := TAU * i / n
		lobi.append(1.0 + 0.17 * sin(a * 2.0 + f1) + 0.12 * sin(a * 3.0 + f1 * 2.3) + r.randf_range(-0.05, 0.05))
	var fasce := [0.0, 0.45, 1.0]
	var punto := func(z: int, i: int) -> Vector3:
		var a := TAU * (i % n) / n
		var d: float = float(fasce[z]) * 1.55 * lobi[i % n]
		return Vector3(cos(a) * rad.x * d, 0.035, sin(a) * rad.y * d)
	var col := Color(0.05, 0.08, 0.07)
	for i in n:
		o.tri(punto.call(0, i), punto.call(1, i), punto.call(1, i + 1), col)
		_quanto(o, [0.0, fasce[1], fasce[1]])
		o.tri(punto.call(1, i), punto.call(2, i), punto.call(2, i + 1), col)
		_quanto(o, [fasce[1], 1.0, 1.0])
		o.tri(punto.call(1, i), punto.call(2, i + 1), punto.call(1, i + 1), col)
		_quanto(o, [fasce[1], 1.0, fasce[1]])


static func _quanto(o: W3DBuilder, e: Array) -> void:
	o.tagged = true
	var m := o.mats()
	var n := m.size() - 12
	for i in 3:
		m[n + i * 4] = float(e[i])
		m[n + i * 4 + 1] = 0.0
		m[n + i * 4 + 2] = 0.0
		m[n + i * 4 + 3] = 0.0
	o.mt = m


## una foglia di canna: sale, si piega e ricade; quelle spezzate cadono di colpo
static func _lama(o: W3DBuilder, r: RandomNumberGenerator, p: Vector3, h: float, col: Color) -> void:
	var d := _giro(r.randf() * TAU, 1.0)
	var lato := Vector3(-d.z, 0, d.x) * r.randf_range(0.022, 0.040)
	var rotta := r.randf() < 0.16
	var m := p + d * h * r.randf_range(0.05, 0.14) + Vector3(0, h * (0.45 if rotta else 0.62), 0)
	var e := m + (d * h * 0.42 + Vector3(0, -h * 0.22, 0) if rotta else d * h * r.randf_range(0.10, 0.30) + Vector3(0, h * r.randf_range(0.24, 0.38), 0))
	var piede := _k(col, 0.45)
	o.tri3(p - lato, p + lato, m + lato * 0.8, piede, piede, col)
	o.tri3(p - lato, m + lato * 0.8, m - lato * 0.8, piede, col, col)
	o.tri3(m - lato * 0.8, m + lato * 0.8, e, col, col, _k(col, 1.35))


static func _ciuffo_canne(o: W3DBuilder, r: RandomNumberGenerator, c: Vector3, largo: float, n: int, alto: float) -> void:
	const TINTE := [Color(0.092, 0.128, 0.066), Color(0.118, 0.136, 0.078), Color(0.150, 0.148, 0.096), Color(0.070, 0.106, 0.066)]
	o.parte("foglie")
	for i in n:
		_lama(o, r, c + _giro(r.randf() * TAU, sqrt(r.randf()) * largo), alto * r.randf_range(0.55, 1.1), _k(TINTE[r.randi() % 4], r.randf_range(0.85, 1.15)))


static func _tifa(o: W3DBuilder, r: RandomNumberGenerator, c: Vector3, h: float) -> void:
	var e := c + _giro(r.randf() * TAU, h * r.randf_range(0.04, 0.16), h)
	var su := (e - c).normalized()
	o.parte("canne")
	o.tubo([c, c.lerp(e, 0.6) + Vector3(0, h * 0.03, 0), e], [0.020, 0.016, 0.012], 3, Color(0.165, 0.155, 0.085), 0.05, false)
	o.tubo([e - su * 0.05, e, e + su * 0.22, e + su * 0.27], [0.015, 0.050, 0.046, 0.010], 5, Color(0.130, 0.082, 0.052), 0.08)
	o.tubo([e + su * 0.27, e + su * 0.42], [0.010, 0.0], 3, Color(0.165, 0.155, 0.085), 0.0, false)


static func canneto(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	specchio(o, r, Vector2(0.95, 0.85), 12)
	var fase := r.randf() * TAU
	for i in 3:      # a macchie, fitte in mezzo
		_ciuffo_canne(o, r, _giro(fase + TAU * i / 3.0, r.randf_range(0.25, 0.60)), 0.34, 12, r.randf_range(1.3, 1.95))
	for i in 4:
		_tifa(o, r, _giro(r.randf() * TAU, r.randf_range(0.1, 0.75)), r.randf_range(1.35, 2.05))
	o.segna_disegno(0)


static func pozza(o: W3DBuilder, r: RandomNumberGenerator, vec: Dictionary) -> void:
	var m := FabbricaOggetti.ingombro(vec, Vector3(3, 0, 2.6))
	var rad := Vector2(m.x, m.z) * 0.40
	specchio(o, r, rad, 14)
	var fase := r.randf() * TAU
	for i in 2:
		var a := fase + i * r.randf_range(1.8, 3.4)
		_ciuffo_canne(o, r, Vector3(cos(a) * rad.x, 0, sin(a) * rad.y) * 1.05, 0.26, 8, r.randf_range(0.6, 1.0))
	_sassi(o, r, rad, 3)
	o.segna_disegno(0)


static func _sassi(o: W3DBuilder, r: RandomNumberGenerator, rad: Vector2, n: int) -> void:
	for i in n:
		var a := r.randf() * TAU
		var z := r.randf_range(0.16, 0.36)
		var pic := PackedVector2Array()
		for q in RocceNuove.contorno(r, 6):
			pic.append(q * z)
		o.parte("sasso")
		RocceNuove.strato(o, Transform3D(Basis(Vector3(r.randf() - 0.5, 0, r.randf() - 0.5).normalized(), 0.2), Vector3(cos(a) * rad.x * 1.1, 0, sin(a) * rad.y * 1.1)), pic, -0.15, z * 0.55, z * 0.2, Color(0.17, 0.17, 0.165), r)


static func stagno(o: W3DBuilder, r: RandomNumberGenerator, vec: Dictionary) -> void:
	var rad := Vector2(2.75, 2.25)
	specchio(o, r, rad, 26)
	if int(vec.get("n", 0)) != 2:
		FabbricaOggetti.annegato(o, r, Vector3(-0.5, 0.045, -0.5), 0.44, Color(0.03, 0.05, 0.045))
	var fase := r.randf() * TAU
	for i in 5:
		var a := fase + TAU * i / 5.0 + r.randf_range(-0.5, 0.5)
		var c := Vector3(cos(a) * rad.x, 0, sin(a) * rad.y) * r.randf_range(0.92, 1.12)
		_ciuffo_canne(o, r, c, 0.42, 13, r.randf_range(1.0, 1.7))
		if i % 2 == 0:
			_tifa(o, r, c + _giro(r.randf() * TAU, 0.2), r.randf_range(1.3, 1.9))
	for i in 9:      # ninfee spente, a gruppi
		var a := fase + 1.0 + (i / 3) * 2.0
		FabbricaOggetti._ninfea(o, r, _giro(a, 1.25, 0.055) + _giro(r.randf() * TAU, 0.42), r.randf_range(0.14, 0.30), false)
	_sassi(o, r, rad, 7)
	o.segna_disegno(0)


## un fusto nodoso: la sezione e' a costole che si avvitano salendo
static func fusto(o: W3DBuilder, r: RandomNumberGenerator, pts: Array, radii: Array, col: Color, n := 9, lobi := 3, svita := 0.55) -> void:
	var anelli: Array = []
	var f := r.randf() * TAU
	for i in pts.size():
		var d: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var u := d.cross(Vector3.FORWARD if absf(d.z) < 0.9 else Vector3.RIGHT).normalized()
		var w := d.cross(u)
		var an := PackedVector3Array()
		for q in n:
			var a := TAU * q / n
			var rr := float(radii[i]) * (1.0 + 0.24 * cos(a * lobi + f + i * svita) + r.randf_range(-0.07, 0.07))
			an.append((pts[i] as Vector3) + (u * cos(a) + w * sin(a)) * rr)
		anelli.append(an)
	o._prim(col, ((pts[-1] as Vector3) - (pts[0] as Vector3)).normalized())
	for i in pts.size() - 1:
		for q in n:
			var q2 := (q + 1) % n
			var c := _k(col, 0.86 + 0.24 * cos(TAU * q / n * lobi + f + i * svita))      # i solchi fra le costole sono in ombra
			o.quad(anelli[i][q], anelli[i][q2], anelli[i + 1][q2], anelli[i + 1][q], c)
	o._end()


## dove il legno si e' spezzato: schegge lunghe attorno, dentro e' buio
static func schianto(o: W3DBuilder, r: RandomNumberGenerator, c: Vector3, d: Vector3, ra: float, lungo: float, col: Color) -> void:
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := d.cross(u)
	var n := 7
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var p0 := c + (u * cos(a0) + w * sin(a0)) * ra
		var p1 := c + (u * cos(a1) + w * sin(a1)) * ra
		var am := (a0 + a1) * 0.5
		var e := c + (u * cos(am) + w * sin(am)) * ra * 0.82 + d * lungo * r.randf_range(0.25, 1.0)
		var chiaro := _k(Color(0.235, 0.185, 0.130), r.randf_range(0.8, 1.1))
		o.tri3(p0, p1, e, col, col, chiaro)
		o.tri3(p0 * 0.9 + c * 0.1, e, c - d * ra * 0.5, Color(0.045, 0.035, 0.03), chiaro, Color(0.02, 0.017, 0.015))
		o.tri3(e, p1 * 0.9 + c * 0.1, c - d * ra * 0.5, chiaro, Color(0.045, 0.035, 0.03), Color(0.02, 0.017, 0.015))


static func tronco(o: W3DBuilder, r: RandomNumberGenerator, vec: Dictionary) -> void:
	var m := FabbricaOggetti.ingombro(vec, Vector3(2.4, 0.5, 0.5))
	var l := clampf(Vector2(m.x, m.z).length(), 1.9, 3.3)
	var b := Basis(Vector3.UP, r.randf() * TAU)
	var ra := r.randf_range(0.25, 0.34)
	var col := _k(Color(0.150, 0.122, 0.098), r.randf_range(0.9, 1.1))
	var pts: Array = []
	var radii: Array = []
	for i in 5:
		var t := i / 4.0
		pts.append(b * Vector3((t - 0.5) * l, ra * lerpf(0.78, 0.52, t) + r.randf_range(-0.02, 0.03), sin(t * 3.0) * 0.10 + r.randf_range(-0.03, 0.03)))
		radii.append(ra * lerpf(1.12, 0.66, t))
	var asse := ((pts[4] as Vector3) - (pts[0] as Vector3)).normalized()
	o.mat = 10      # la vena corre per il lungo
	o.parte("tronco")
	fusto(o, r, pts, radii, col, 9, 3, 0.35)
	o.parte("schianto")
	schianto(o, r, pts[4], asse, float(radii[4]) * 0.98, 0.42, col)
	if int(vec.get("n", 0)) % 2 == 1:      # sradicato: la zolla con le radici all'aria
		o.parte("radici")
		for i in 7:
			var a := TAU * i / 7.0 + r.randf_range(-0.3, 0.3)
			var via := b * Vector3(0, sin(a), cos(a))
			var lr := r.randf_range(0.42, 0.85) * (0.55 if via.y < -0.3 else 1.0)
			var c0: Vector3 = pts[0]
			o.tubo([c0 + asse * 0.12 + via * ra * 0.5, c0 - asse * 0.12 + via * lr * 0.55, c0 - asse * r.randf_range(0.12, 0.38) + via * lr + Vector3(0, -0.08, 0)], [0.115, 0.075, 0.0], 4, _k(col, r.randf_range(0.8, 1.05)), 0.16, false)
	else:
		o.parte("schianto")
		schianto(o, r, pts[0], -asse, float(radii[0]) * 0.98, 0.30, col)
	o.parte("moncone")
	for i in 2:
		var t := 0.32 + 0.34 * i + r.randf_range(-0.06, 0.06)
		var c := (pts[0] as Vector3).lerp(pts[4], t)
		var via := (b * Vector3(0.35, r.randf_range(0.6, 1.0), (1.0 if i == 0 else -1.0) * r.randf_range(0.4, 0.9))).normalized()
		var lr := r.randf_range(0.35, 0.72)
		o.tubo([c, c + via * lr * 0.6, c + via * lr + asse * 0.08], [0.085, 0.06, 0.028], 5, _k(col, 1.05), 0.14)
	o.mat = W3DBuilder.M_NONE
	# il muschio sta sulla schiena, a chiazze che seguono il tronco
	o.parte("cappello")
	var verde := Color(0.082, 0.100, 0.050)
	for i in 3:
		var t := r.randf_range(0.10, 0.80)
		var c := (pts[0] as Vector3).lerp(pts[4], t) + Vector3(0, ra * lerpf(1.02, 0.66, t), 0)
		var nn := 7
		var orlo := PackedVector3Array()
		var lung := r.randf_range(0.22, 0.42)
		for q in nn:
			var a := TAU * q / nn
			var z := sin(a) * ra * 0.72 * r.randf_range(0.7, 1.1)
			orlo.append(c + asse * cos(a) * lung * r.randf_range(0.7, 1.1) + b * Vector3(0, 0, z) + Vector3(0, -absf(z) * 0.55 - 0.015, 0))
		for q in nn:
			o.tri3(c + Vector3(0, 0.045, 0), orlo[q], orlo[(q + 1) % nn], _k(verde, 1.2), _k(verde, 0.75), _k(verde, 0.75))
	if r.randf() < 0.6:      # mensole di fungo sul fianco
		o.parte("cappello")
		for i in 4:
			var t := 0.30 + 0.11 * i
			var c := (pts[0] as Vector3).lerp(pts[4], t) + b * Vector3(0, r.randf_range(-0.02, 0.10), ra * 0.86)
			var g := r.randf_range(0.08, 0.15)
			var tinta := Color(0.205, 0.165, 0.120)
			for q in 4:
				var a0 := -0.2 + PI * 1.12 * q / 4.0
				var a1 := -0.2 + PI * 1.12 * (q + 1) / 4.0
				o.tri3(c + Vector3(0, 0.035, 0), c + b * Vector3(cos(a0) * g, 0, sin(a0) * g), c + b * Vector3(cos(a1) * g, 0, sin(a1) * g), _k(tinta, 0.7), _k(tinta, 1.2), _k(tinta, 1.2))
	o.segna_disegno(0)


## un ramo secco: parte grosso, fa due gomiti, si divide; in punta rametti
static func _ramo(o: W3DBuilder, r: RandomNumberGenerator, p: Vector3, d: Vector3, l: float, ra: float, liv: int) -> void:
	var g := Vector3(r.randf_range(-1, 1), r.randf_range(-0.5, 0.8), r.randf_range(-1, 1)) * 0.42
	var m := p + (d + g * 0.5).normalized() * l * 0.42
	var d2 := (d - g * 0.7 + Vector3(0, 0.18, 0)).normalized()
	var e := m + d2 * l * 0.58
	var col := _k(SCORZA, 0.95 + 0.10 * (2 - liv))
	o.tubo([p, m, e], [ra, ra * 0.66, ra * 0.30 if liv > 0 else 0.0], 5 if ra > 0.09 else (4 if ra > 0.045 else 3), col, 0.14, false)
	if liv <= 0:
		return
	var u := d2.cross(Vector3.UP if absf(d2.y) < 0.9 else Vector3.RIGHT).normalized()
	var a := r.randf() * TAU
	for i in 2:
		var via := (d2 + (u * cos(a) + d2.cross(u) * sin(a)) * r.randf_range(0.6, 0.95)).normalized()
		_ramo(o, r, e, via, l * r.randf_range(0.50, 0.68), ra * 0.36, liv - 1)
		a += PI * r.randf_range(0.8, 1.2)
	var via2 := (d + (u * cos(a + 1.5) + d.cross(u) * sin(a + 1.5)) * 0.9).normalized()
	_ramo(o, r, m, via2, l * r.randf_range(0.34, 0.5), ra * 0.36, liv - 1)


static func albero_secco(o: W3DBuilder, r: RandomNumberGenerator, vec: Dictionary) -> void:
	var h := clampf(FabbricaOggetti.ingombro(vec, Vector3(1, 5, 1)).y * 0.80, 3.4, 5.8)
	var via := _giro(r.randf() * TAU, 1.0)
	var trav := Vector3(-via.z, 0, via.x)
	var p1 := Vector3(0, h * 0.16, 0) + trav * 0.10
	var p2 := Vector3(0, h * 0.34, 0) + trav * r.randf_range(0.22, 0.40) + via * 0.10
	var p3 := Vector3(0, h * 0.52, 0) + trav * 0.08 + via * r.randf_range(0.30, 0.55)
	var cima := Vector3(0, h * 0.68, 0) - trav * 0.10 + via * r.randf_range(0.45, 0.80)
	o.parte("tronco")
	fusto(o, r, [Vector3(0, -0.10, 0), Vector3(0, 0.20, 0), p1, p2, p3, cima], [0.56, 0.38, 0.29, 0.27, 0.21, 0.15], SCORZA, 9, 3, 0.6)
	o.parte("radici")
	var a := r.randf() * TAU
	for i in 5:
		var l := r.randf_range(0.80, 1.35)
		o.tubo([_giro(a, 0.20, 0.42), _giro(a, 0.46, 0.17), _giro(a + 0.16, l * 0.75, 0.05), _giro(a + 0.30, l, -0.10)], [0.17, 0.135, 0.075, 0.02], 5, _k(SCORZA, r.randf_range(0.88, 1.05)), 0.14, false)
		a += TAU / 5.0 + r.randf_range(-0.3, 0.3)
	# la cima si e' schiantata: resta la punta scheggiata, i rami partono sotto
	o.parte("schianto")
	schianto(o, r, cima, (cima - p3).normalized(), 0.145, r.randf_range(0.35, 0.7), SCORZA)
	a = r.randf() * TAU
	for q: Array in [[p2, 0.12, 0.36, 1], [p3, 0.13, 0.40, 2], [p3.lerp(cima, 0.45), 0.115, 0.38, 2], [cima - Vector3(0, 0.12, 0), 0.10, 0.34, 2]]:
		o.parte("ramo")
		_ramo(o, r, q[0], (_giro(a, 1.0) + Vector3(0, r.randf_range(0.25, 0.85), 0)).normalized(), h * float(q[2]) * r.randf_range(0.85, 1.1), q[1], q[3])
		a += TAU * 0.382 + r.randf_range(-0.25, 0.25)
	var n := int(vec.get("n", 0))
	if n % 5 == 1:
		FabbricaOggetti.volto(o, p1.lerp(p2, 0.45) + Vector3(0, 0, 0.29), Vector3(0, 0, 1), 0.42, SCORZA)
	elif n % 5 == 3:
		var mo := p2 + _giro(0.9, 0.9, 0.35)
		o.parte("moncone")
		o.tubo([p2, p2 + _giro(0.9, 0.5, 0.25), mo], [0.14, 0.1, 0.075], 5, SCORZA, 0.08)
		FabbricaOggetti.amuleto(o, r, mo - _giro(0.9, 0.12, 0.06), 0.35, 0.42)
	o.segna_disegno(0)


## IL FIENO: un mucchio di ciuffi che ricadono uno sull'altro su un cuore scuro; ogni ciuffo ha la vena nel suo verso (10)
static func _mucchio(o: W3DBuilder, r: RandomNumberGenerator, c: Vector3, rr: float, h: float) -> void:
	const PAGLIA := Color(0.235, 0.195, 0.112)
	var pende := Vector3(r.randf_range(-0.09, 0.09), 0, r.randf_range(-0.09, 0.09)) * h
	var pro := func(u: float) -> float: return rr * (1.0 - pow(u, 1.9)) * (1.0 + 0.10 * sin(u * 9.0))      # u: 0 a terra, 1 in cima
	var su := func(a: float, u: float, fuori: float) -> Vector3:
		return c + pende * u * u + Vector3(cos(a), 0, sin(a)) * (float(pro.call(u)) + fuori) + Vector3(0, h * u, 0)
	o.parte("cuore")
	o.tubo([c, c + pende * 0.2 + Vector3(0, h * 0.45, 0), c + pende * 0.8 + Vector3(0, h * 0.93, 0)], [rr * 0.94, rr * 0.76, rr * 0.10], 9, _k(PAGLIA, 0.32), 0.03, true, 0.0)
	o.parte("ciuffi")
	o.tagged = true
	var giri := maxi(5, roundi(h / 0.30))
	for j in giri:
		var u0 := float(j) / giri
		var n := maxi(5, roundi(TAU * float(pro.call(u0)) / 0.30))
		for i in n:
			var a := TAU * (i + 0.5 * (j % 2) + r.randf_range(-0.25, 0.25)) / n
			var lu := r.randf_range(1.5, 2.1) / giri
			var ub := maxf(u0 - r.randf_range(0.0, 0.35) / giri, 0.0)
			var p0: Vector3 = su.call(a, minf(ub + lu, 0.985), -0.02)
			var p1: Vector3 = su.call(a, ub + lu * 0.45, 0.05)
			var p2: Vector3 = su.call(a + r.randf_range(-0.07, 0.07), ub, r.randf_range(0.07, 0.15))
			var lato := Vector3(-sin(a), 0, cos(a)) * r.randf_range(0.15, 0.22)
			var col := _k(PAGLIA, r.randf_range(0.82, 1.14) * (0.86 + 0.22 * u0))
			var prima := o.v.size()
			o.quad(p1 - lato, p1 + lato, p0 + lato * 0.5, p0 - lato * 0.5, col)
			var giu := (p2 - p1)
			o.tri(p1 - lato, p2 - lato * 0.62, p1 + lato * 0.1, _k(col, 0.94))      # il fondo si apre in due punte
			o.tri(p1 - lato * 0.1, p2 + lato * 0.62 - giu * r.randf_range(0.0, 0.3), p1 + lato, _k(col, 1.05))
			var m := o.mats()
			var v := (p0 - p2).normalized()
			for q in range(prima, o.v.size()):
				m[q * 4] = v.x
				m[q * 4 + 1] = v.y
				m[q * 4 + 2] = v.z
				m[q * 4 + 3] = 10.0
	o.parte("palo")
	o.tubo([c + pende * 0.8 + Vector3(0, h * 0.8, 0), c + pende * 1.2 + Vector3(0, h * 1.16, 0)], [0.045, 0.028], 5, Color(0.13, 0.095, 0.07), 0.08)


static func fieno(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	_mucchio(o, r, Vector3.ZERO, 1.02, 1.35)
	o.parte("forcone")
	var b := Basis(Vector3.UP, r.randf_range(-0.6, 1.2))
	o.tubo([b * Vector3(0.6, 0.6, 0.2), b * Vector3(1.05, 1.75, 0.35)], [0.028, 0.024], 5, Color(0.17, 0.125, 0.09), 0.05)
	o.segna_disegno(0)


static func covoni(o: W3DBuilder, r: RandomNumberGenerator, vec: Dictionary) -> void:
	for q: Array in vec["cols"]:
		_mucchio(o, r, Vector3(q[1].x, 0, q[1].y), 0.90, r.randf_range(1.8, 2.4))
	if int(vec.get("n", 0)) % 2 == 0:      # da un covone escono due stivali
		var q0: Vector2 = vec["cols"][0][1]
		var fuori := Vector3(q0.x, 0, q0.y).normalized()
		var x := fuori.cross(Vector3.UP)
		o.parte("stivali")
		for e: float in [-1.0, 1.0]:
			var p := Vector3(q0.x, 0.13, q0.y) + fuori * 0.7 + x * e * 0.14
			var t := p + fuori * (0.66 if e > 0 else 0.56)
			o.tubo([p, p.lerp(t, 0.55) + Vector3(0, 0.02, 0), t], [0.1, 0.085, 0.09], 6, Color(0.10, 0.09, 0.10), 0.08)
			o.tubo([t - fuori * 0.05 + Vector3(0, -0.02, 0), t + fuori * 0.04 + x * e * 0.05 + Vector3(0, 0.12, 0), t + fuori * 0.02 + x * e * 0.12 + Vector3(0, 0.27, 0)], [0.1, 0.085, 0.05], 6, Color(0.07, 0.052, 0.044), 0.06)
	o.segna_disegno(0)
