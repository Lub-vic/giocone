class_name RovineVere
extends RefCounted
## Muri, colonne e statue delle rovine nella grafica nuova (Impostazioni > GRAFICA): conci uno per uno, rocchi, figure velate.
## Prendono il posto delle scatole di W3DProps; ognuna e' diversa. Si decide quando il blocco del mondo si costruisce.

const F := preload("res://scripts/fabbrica_oggetti.gd")
const PIETRA := Color(0.37, 0.345, 0.325)
const VERO := 8      # pezzo vero di pietra: solo grana (w3d.gdshader)

static var nuova := false


static func build(name: String, o: W3DBuilder, p: Vector2, tw: float, th: float, r: RandomNumberGenerator) -> bool:
	if not nuova:
		return false
	var t := Transform3D(Basis.IDENTITY, Vector3(p.x, 0.0, p.y))
	var b := W3DBuilder.new()
	b.rn.seed = r.randi()
	b.sat = 1.3
	b.con = 1.2
	b.mat = VERO
	if name.begins_with("wall_top"):
		_muro(b, t, tw, th, r)
	elif name.begins_with("column_top"):
		_colonna(b, t, tw, r)
	elif name.begins_with("statue_top"):
		_statua(b, t, tw, r)
	elif name.begins_with("menhir_top"):
		_menhir(b, t, tw, r, name.ends_with("_ice"))
	elif name.begins_with("crystal_top"):
		_ghiacci(b, t, tw, r)
	else:
		return false
	var n0 := o.v.size()
	o.v.append_array(b.v)
	o.c.append_array(b.c)
	o.take_mats(b, n0)
	return true


static func _muro(b: W3DBuilder, t: Transform3D, w: float, h: float, r: RandomNumberGenerator) -> void:
	var lungo := maxf(w, h)
	var spesso := minf(w, h) * 0.86
	if h > w:
		t = t * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	var c := FabbricaEdifici.k(PIETRA, r.randf_range(0.92, 1.06))
	# il profilo: il muro e' caduto piu' da una parte che dall'altra
	var alti := [r.randf_range(0.55, 1.75), r.randf_range(0.8, 1.9), r.randf_range(0.55, 1.75)]
	var y := 0.0
	var fila := 0
	while y < 1.8:
		var hh := r.randf_range(0.27, 0.36)
		var x := -lungo * 0.5
		var i := 0
		while x < lungo * 0.5 - 0.05:
			var l := r.randf_range(0.5, 0.95) * (0.55 if i == 0 and fila % 2 == 1 else 1.0)
			if lungo * 0.5 - (x + l) < 0.28:
				l = lungo * 0.5 - x
			var f := (x + l * 0.5) / lungo + 0.5
			var cima := lerpf(alti[0], alti[1], f * 2.0) if f < 0.5 else lerpf(alti[1], alti[2], f * 2.0 - 1.0)
			if y + hh * 0.6 < cima:
				var su := y + hh * 1.6 >= cima      # l'ultima pietra sta su per miracolo
				var tt := t * Transform3D(Basis(Vector3.UP, r.randf_range(-0.03, 0.03) * (5.0 if su else 1.0)), Vector3(x + l * 0.5, y, r.randf_range(-0.04, 0.04) * (2.0 if su else 1.0)))
				F.mattone(b, tt, Vector3(l - 0.035, hh - 0.02, spesso * r.randf_range(0.9, 1.04)), FabbricaEdifici.k(c, r.randf_range(0.80, 1.16) * (0.86 if fila == 0 else 1.0)))
			x += l
			i += 1
		y += hh
		fila += 1
	for i in r.randi_range(1, 4):      # quelle gia' cadute
		var s := r.randf_range(0.24, 0.46)
		var q := Vector3(r.randf_range(-0.5, 0.5) * lungo, -0.03, (spesso * 0.5 + r.randf_range(0.12, 0.6)) * (1.0 if r.randf() < 0.5 else -1.0))
		F.mattone(b, t * Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.BACK, r.randf_range(-0.35, 0.35)), q), Vector3(s * 1.4, s * 0.75, s), FabbricaEdifici.k(c, r.randf_range(0.75, 1.0)))


static func _colonna(b: W3DBuilder, t: Transform3D, w: float, r: RandomNumberGenerator) -> void:
	var c := FabbricaEdifici.k(Color(0.34, 0.33, 0.35), r.randf_range(0.92, 1.08))
	var rr := w * 0.27
	F.concio(b, t * Transform3D(Basis(Vector3.UP, r.randf_range(-0.06, 0.06)), Vector3.ZERO), Vector3(w * 0.86, 0.2, w * 0.86), FabbricaEdifici.k(c, 0.82), 0.08)
	F.strati(b, t * Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0)), [[0.0, F.tondo(b, rr * 1.35, 12, 0.01)], [0.09, F.tondo(b, rr * 1.4, 12, 0.01)], [0.17, F.tondo(b, rr * 1.08, 12, 0.01)]], FabbricaEdifici.k(c, 0.95))
	var rotta := r.randf() < 0.45
	var n := r.randi_range(1, 3) if rotta else 4
	t = t * Transform3D(Basis(Vector3(r.randf() - 0.5, 0, r.randf() - 0.5).normalized(), r.randf_range(0.0, 0.11)), Vector3.ZERO)      # il terreno ha ceduto: nessuna e' piu' dritta
	var y := 0.37
	var via := Vector2.ZERO
	for i in n:      # i rocchi, uno sull'altro e nessuno piu' in asse
		var hh := r.randf_range(0.34, 0.54)
		via += Vector2(r.randf_range(-0.03, 0.03), r.randf_range(-0.03, 0.03))
		var g := rr * (1.0 - 0.03 * i)
		F.strati(b, t * Transform3D(Basis(Vector3.UP, r.randf() * 0.5) * Basis(Vector3.BACK, r.randf_range(-0.16, 0.16) if rotta and i == n - 1 else 0.0), Vector3(via.x, y, via.y)),
				[[0.0, F.tondo(b, g * 0.95, 12, 0.012)], [0.03, F.tondo(b, g, 12, 0.012)], [hh - 0.03, F.tondo(b, g, 12, 0.012)], [hh, F.tondo(b, g * 0.95, 12, 0.012)]], FabbricaEdifici.k(c, r.randf_range(0.9, 1.1)))
		y += hh
	if not rotta:
		F.strati(b, t * Transform3D(Basis.IDENTITY, Vector3(via.x, y, via.y)), [[0.0, F.tondo(b, rr, 8, 0.01)], [0.14, F.tondo(b, rr * 1.45, 8, 0.02)]], FabbricaEdifici.k(c, 1.05))
		F.concio(b, t * Transform3D(Basis(Vector3.UP, r.randf_range(-0.12, 0.12)), Vector3(via.x, y + 0.13, via.y)), Vector3(w * 0.82, 0.16, w * 0.82), FabbricaEdifici.k(c, 0.95), 0.08)
	if r.randf() < 0.5:      # l'edera secca che la strozza
		var ed := r.randf() * TAU
		var pe := t * Vector3(cos(ed) * rr * 1.3, 0.1, sin(ed) * rr * 1.3)
		for i in 7:
			ed += 0.75
			var q := t * Vector3(cos(ed) * rr * 1.05 + via.x * 0.5, 0.2 + (y - 0.2) * (i + 1) / 7.0, sin(ed) * rr * 1.05 + via.y * 0.5)
			b.tubo([pe, q], [0.035, 0.028], 4, Color(0.095, 0.080, 0.060), 0.1, false)
			for z in 2:
				var f := Vector3(cos(ed + z), 0.2, sin(ed + z)) * 0.17
				b.tri(q, q + f + Vector3(0, 0.07, 0), q + f * 0.8 - Vector3(0, 0.12, 0), Color(0.082, 0.088, 0.046))
			pe = q
	if rotta:      # il pezzo che manca e' li' accanto, coricato
		var a := r.randf() * TAU
		F.strati(b, t * Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, PI * 0.5), Vector3(cos(a) * w * 0.75, rr * 0.8, -sin(a) * w * 0.75)),
				[[0.0, F.tondo(b, rr * 0.95, 10, 0.012)], [0.5, F.tondo(b, rr * 0.92, 10, 0.03)]], FabbricaEdifici.k(c, 0.85), Color(0, 0, 0, 0), true)


static func _statua(b: W3DBuilder, t: Transform3D, w: float, r: RandomNumberGenerator) -> void:
	var c := FabbricaEdifici.k(Color(0.33, 0.32, 0.345), r.randf_range(0.94, 1.08))
	var m := minf(w, 1.3)
	F.concio(b, t, Vector3(m * 0.92, 0.2, m * 0.92), FabbricaEdifici.k(c, 0.8), 0.08)
	F.concio(b, t * Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0)), Vector3(m * 0.68, 0.5, m * 0.68), FabbricaEdifici.k(c, 0.94), 0.08)
	F.concio(b, t * Transform3D(Basis.IDENTITY, Vector3(0, 0.68, 0)), Vector3(m * 0.8, 0.11, m * 0.8), FabbricaEdifici.k(c, 1.08), 0.08)
	FabbricaEdifici.dolente(b, r, t * Vector3(0, 0.78, 0), r.randf_range(-0.6, 0.6), 1.55, FabbricaEdifici.k(c, 1.1), r.randf() < 0.35)


## una pietra dritta, spaccata a scaglioni, con un volto appena scavato e tacche di chi ha contato. In vetta la brina le e' salita
## addosso e il ghiaccio cola dagli spigoli
static func _menhir(b: W3DBuilder, t: Transform3D, w: float, r: RandomNumberGenerator, gelo: bool) -> void:
	var col := Color(0.250, 0.262, 0.290) if gelo else Color(0.200, 0.195, 0.205)
	var h := r.randf_range(2.5, 3.5)
	var gira := r.randf_range(-0.5, 0.5)
	var tt := t * Transform3D(Basis(Vector3.UP, gira) * Basis(Vector3(r.randf() - 0.5, 0, r.randf() - 0.5).normalized(), r.randf_range(0.03, 0.17)), Vector3.ZERO)
	var g := minf(w, 1.2) * 0.42
	const N := 8
	var an: Array = []
	var fase := r.randf() * TAU
	for u: Array in [[-0.05, 1.12], [0.14, 1.05], [0.42, 0.98], [0.70, 0.84], [0.90, 0.66], [1.0, 0.36]]:
		var gg: Array = []
		for s in N:
			var a := TAU * s / N
			var q := 1.0 + 0.13 * sin(a * 3.0 + fase) + r.randf_range(-0.09, 0.09)
			gg.append(tt * Vector3(cos(a) * g * 1.12 * float(u[1]) * q + 0.10 * float(u[0]), h * float(u[0]) + (r.randf_range(-0.09, 0.09) if float(u[0]) > 0.1 else 0.0), sin(a) * g * 0.78 * float(u[1]) * q))
		an.append(gg)
	for i in 5:
		for s in N:
			var s2 := (s + 1) % N
			var c := FabbricaEdifici.k(col, r.randf_range(0.80, 1.10) * lerpf(0.72, 1.05, i / 4.0))
			b.tri(an[i][s], an[i + 1][s2], an[i][s2], c)
			b.tri(an[i][s], an[i + 1][s], an[i + 1][s2], FabbricaEdifici.k(c, 0.94))
	var ci := tt * Vector3(0.10, h * 1.03, 0)
	for s in N:
		b.tri(an[5][s], ci, an[5][(s + 1) % N], FabbricaEdifici.k(col, 1.15))
	var nero := Color(0.030, 0.028, 0.032)
	var zf := g * 0.80
	for q: Array in [[-0.10, 0.70, 0.055, 0.075], [0.12, 0.71, 0.050, 0.085], [0.01, 0.56, 0.060, 0.12]]:      # due occhi e una bocca
		b.palla(tt * Vector3(float(q[0]) + 0.07, h * float(q[1]), zf * (0.90 if float(q[1]) > 0.6 else 0.96)), Vector3(q[2], q[3], 0.05), nero, 6, 4, 0.04)
	for i in r.randi_range(4, 7):
		b.box(tt * Transform3D(Basis(Vector3.BACK, r.randf_range(-0.12, 0.12)), Vector3(-0.17 + i * 0.062, h * 0.34, zf * 1.0)), Vector3(0.020, 0.15, 0.04), nero, 0.0, 8)
	if gelo:
		var gh := Color(0.250, 0.310, 0.365)
		for i in 9:      # i ghiaccioli, dove l'acqua si ferma
			var s := r.randi() % N
			var p: Vector3 = (an[4 if i % 2 == 0 else 3][s] as Vector3)
			var via := (p - tt * Vector3(0.05, 0, 0)) * Vector3(1, 0, 1)
			p += via.normalized() * 0.02
			b.tubo([p + Vector3(0, 0.05, 0), p - Vector3(0, r.randf_range(0.22, 0.60), 0)], [0.050, 0.0], 4, FabbricaEdifici.k(gh, r.randf_range(0.8, 1.15)), 0.08)
		for i in 5:      # la neve ammucchiata al piede
			var a := TAU * i / 5.0 + r.randf()
			b.palla(tt * Vector3(cos(a) * g * 1.0, -0.02, sin(a) * g * 0.8), Vector3(0.34, 0.15, 0.28), Color(0.30, 0.33, 0.39), 7, 3, 0.10)
	else:
		for i in 3:
			var a := TAU * i / 3.0 + r.randf()
			b.palla(tt * Vector3(cos(a) * g, 0.0, sin(a) * g * 0.8), Vector3(0.24, 0.12, 0.20), Color(0.060, 0.076, 0.038), 6, 3, 0.12)


## ghiaccio cresciuto attorno a qualcuno: lame scure e una mano che esce
static func _ghiacci(b: W3DBuilder, t: Transform3D, w: float, r: RandomNumberGenerator) -> void:
	var gh := Color(0.165, 0.225, 0.275)
	var a := r.randf() * TAU
	for i in 8:
		var h := r.randf_range(1.0, 1.75) if i < 3 else r.randf_range(0.35, 0.95)
		var d := 0.10 if i < 3 else r.randf_range(0.26, 0.42)
		var p := Vector3(cos(a), 0, sin(a)) * d * w
		var e := p + Vector3(cos(a), 0, sin(a)) * h * r.randf_range(0.18, 0.48) + Vector3(0, h, 0)
		F.cristallo(b, t * (p - Vector3(0, 0.08, 0)), t * e, r.randf_range(0.10, 0.19), FabbricaEdifici.k(gh, r.randf_range(0.75, 1.30)))
		a += TAU * 0.382 + r.randf_range(-0.2, 0.2)
	var m := Vector3(cos(a), 0, sin(a)) * 0.34 * w
	var pe := Color(0.175, 0.170, 0.180)
	var po := m + Vector3(0.02, 0.52, 0.03)
	b.tubo([t * m, t * (m + Vector3(0.03, 0.28, 0)), t * po], [0.060, 0.050, 0.042], 5, pe, 0.06)
	for i in 5:
		var af := -0.9 + i * 0.45
		var q := po + Vector3(sin(af) * 0.09, 0.07, 0.02 * i)
		b.tubo([t * po, t * q, t * (q + Vector3(sin(af) * 0.05 + 0.03, 0.075 if i != 4 else 0.02, 0.04))], [0.022, 0.018, 0.008], 4, FabbricaEdifici.k(pe, 0.95), 0.0)
	for i in 4:
		var an := TAU * i / 4.0 + r.randf()
		b.palla(t * Vector3(cos(an) * 0.36 * w, -0.02, sin(an) * 0.36 * w), Vector3(0.32, 0.13, 0.26), Color(0.30, 0.33, 0.39), 7, 3, 0.10)


## i massi sciolti della mappa: spaccati come quelli dei blocchi (RocceNuove), mezzi sepolti, scuri
static func masso(o: W3DBuilder, p: Vector2, s: float, r: RandomNumberGenerator, name: String) -> void:
	var b := W3DBuilder.new()
	b.rn.seed = r.randi()
	b.mat = 15
	var c := Color(0.170, 0.166, 0.176)
	for q: Array in [["mossy", Color(0.128, 0.142, 0.110)], ["boulder_for", Color(0.138, 0.146, 0.126)], ["boulder_swa", Color(0.118, 0.130, 0.116)], ["boulder_ice", Color(0.36, 0.42, 0.48)], ["boulder_cat", Color(0.178, 0.168, 0.182)]]:
		if name.begins_with(q[0]):
			c = q[1]
	var a := r.randf() * TAU
	for i in r.randi_range(2, 3):
		var m := s * (1.0 if i == 0 else r.randf_range(0.42, 0.62))
		var pz := PackedVector2Array()
		for v in RocceNuove.contorno(r, 8 if i == 0 else 6):
			pz.append(v * m * Vector2(1.0, 0.82))
		var d := Vector3.ZERO if i == 0 else Vector3(cos(a), 0, sin(a)) * s * r.randf_range(0.72, 0.95)
		RocceNuove.blocco(b, Transform3D(Basis(Vector3(sin(a), 0, -cos(a)), r.randf_range(0.02, 0.20)) * Basis(Vector3.UP, r.randf() * TAU), Vector3(p.x, 0, p.y) + d), pz, m * r.randf_range(0.75, 1.15), RocceNuove._k(c, r.randf_range(0.86, 1.10)), r, 3 if i == 0 else 2)
		a += r.randf_range(1.6, 2.8)
	var n0 := o.v.size()
	o.v.append_array(b.v)
	o.c.append_array(b.c)
	o.take_mats(b, n0)
	o.segna_disegno(n0)
