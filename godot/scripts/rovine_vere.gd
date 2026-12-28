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
	var rotta := r.randf() < 0.35
	var n := r.randi_range(2, 3) if rotta else 4
	var y := 0.37
	var via := Vector2.ZERO
	for i in n:      # i rocchi, uno sull'altro e nessuno piu' in asse
		var hh := 0.42
		via += Vector2(r.randf_range(-0.03, 0.03), r.randf_range(-0.03, 0.03))
		var g := rr * (1.0 - 0.03 * i)
		F.strati(b, t * Transform3D(Basis(Vector3.UP, r.randf() * 0.5) * Basis(Vector3.BACK, r.randf_range(-0.16, 0.16) if rotta and i == n - 1 else 0.0), Vector3(via.x, y, via.y)),
				[[0.0, F.tondo(b, g * 0.95, 12, 0.012)], [0.03, F.tondo(b, g, 12, 0.012)], [hh - 0.03, F.tondo(b, g, 12, 0.012)], [hh, F.tondo(b, g * 0.95, 12, 0.012)]], FabbricaEdifici.k(c, r.randf_range(0.9, 1.1)))
		y += hh
	if not rotta:
		F.strati(b, t * Transform3D(Basis.IDENTITY, Vector3(via.x, y, via.y)), [[0.0, F.tondo(b, rr, 8, 0.01)], [0.14, F.tondo(b, rr * 1.45, 8, 0.02)]], FabbricaEdifici.k(c, 1.05))
		F.concio(b, t * Transform3D(Basis(Vector3.UP, r.randf_range(-0.12, 0.12)), Vector3(via.x, y + 0.13, via.y)), Vector3(w * 0.82, 0.16, w * 0.82), FabbricaEdifici.k(c, 0.95), 0.08)
	else:      # il pezzo che manca e' li' accanto, coricato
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
