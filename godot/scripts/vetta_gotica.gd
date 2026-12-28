class_name VettaGotica
extends TorreGotica
## La vetta del Campanile, dove si combatte Gigowatt, nella grafica nuova: lastricato a pezzi veri col rosone intarsiato,
## balaustre a sesto acuto, i due piloni con santi, vetrate, drappi ed edera, la trave coi suoi ferri, il bosco sotto.
## Le misure sono quelle della scena di sempre (scenes/vetta/scenario.tscn): x in fuori, z verso chi gioca, unita' delle
## figure. La costruisce vetta_gotica_costruisci.gd in scenes/vetta/gotico.scn.

const LX := 160.0           # il bordo del tetto
const LZ0 := -97.0
const LZ1 := 104.0
const PIL := Vector3(170.0, 0.0, -80.0)
const PIL_X := 23.0         # mezza misura dei piloni: le mani del custode si fermano li' (climb_gigowatt.gd)
const PIL_Z := 17.0
const PIL_ALTO := 345.0


static func p(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z) * V


static func su(x: float, y: float, z: float, giro := 0.0, s := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, giro).scaled(Vector3.ONE * s), Vector3(x, y, z) * V)


static func vetta() -> VettaGotica:
	var g := VettaGotica.new()
	g.r.seed = 1955
	g.no.seed = 12
	g.no.frequency = 0.5
	for q: Array in MATERIE:
		(g.get(q[0]).rn as RandomNumberGenerator).seed = g.r.randi()
	g._pavimento()
	g._intarsio()
	g._orlo()
	g._balaustre()
	for e: float in [-1.0, 1.0]:
		g._pilone(e)
		g._guglie(e)
		g.posa(su(e * 98.0, 0, 66.0, e, 2.0), func() -> void: g.braciere(Vector3.ZERO))
	g._trave()
	g._resti()
	return g


# ------------------------------------------------------------------ dove si combatte: calmo, i segnali a terra si devono leggere
func _tono(x: float, z: float) -> Color:
	var um := smoothstep(0.30, 0.74, no.get_noise_2d(x * 0.045, z * 0.045) * 0.5 + 0.5)
	var c := CONCIO.lerp(Color(0.128, 0.134, 0.118), um) * lerpf(1.02, 0.80, um)
	c.a = 1.0
	return c


func _pavimento() -> void:
	pz(muri, p(0, -3.4, 3.5), Vector3(LX * 2.0, 2.0, LZ1 - LZ0) * V, SCURO * 0.7, Vector3.ZERO, 0.01)
	var z := LZ0
	var riga := 0
	while z < LZ1 - 1.0:
		var d := minf(r.randf_range(12.0, 17.5), LZ1 - z)
		if LZ1 - z - d < 6.0:
			d = LZ1 - z
		var x := -LX - (r.randf_range(4.0, 14.0) if riga % 2 == 0 else 0.0)
		while x < LX:
			var l := r.randf_range(15.0, 27.0)
			var a := maxf(x, -LX)
			var b := minf(x + l, LX)
			x += l
			if b - a < 3.0:
				continue
			var mx := (a + b) * 0.5
			var mz := z + d * 0.5
			var giu := -0.25 * r.randf()
			var orlo := absf(mx) > 116.0 or mz < -62.0
			if orlo and r.randf() < 0.13:      # sfondata: solo lontano da dove si gioca
				giu = -r.randf_range(0.8, 1.6)
			var c := _v(_tono(mx, mz), 0.08)
			c.a = 1.0
			if r.randf() < 0.20:      # spaccata in due
				var k := r.randf_range(0.35, 0.65)
				var st := r.randf_range(-2.2, 2.2)
				for q in 2:
					var x0 := a + 0.3 if q == 0 else lerpf(a, b, k) + 0.18
					var x1 := lerpf(a, b, k) - 0.18 if q == 0 else b - 0.3
					_lastra([Vector2(x0 + (st if q == 1 else 0.0), z + 0.3), Vector2(x1 + (st if q == 0 else 0.0), z + 0.3), Vector2(x1 - (st if q == 0 else 0.0), z + d - 0.3), Vector2(x0 - (st if q == 1 else 0.0), z + d - 0.3)], giu - q * 0.15, c * (1.0 if q == 0 else 0.94))
			else:
				_lastra([Vector2(a + 0.3, z + 0.3), Vector2(b - 0.3, z + 0.3), Vector2(b - 0.3, z + d - 0.3), Vector2(a + 0.3, z + d - 0.3)], giu, c)
			if r.randf() < (0.75 if orlo else 0.14):      # erba e muschio nelle fughe
				for q in r.randi_range(2, 5):
					_ciuffo(Vector3(a, giu, z + r.randf() * d) if r.randf() < 0.5 else Vector3(lerpf(a, b, r.randf()), giu, z), 1.0 if orlo else 0.55)
		z += d
		riga += 1


## una lastra: la faccia di sopra un poco piu' stretta, gli smussi che scendono nella fuga
func _lastra(q: Array, y: float, c: Color) -> void:
	var ce := Vector2.ZERO
	for v: Vector2 in q:
		ce += v / q.size()
	var sopra := PackedVector3Array()
	var sotto := PackedVector3Array()
	for v: Vector2 in q:
		var i := v.move_toward(ce, 0.75)
		sopra.append(p(i.x, y + r.randf_range(-0.06, 0.06), i.y))
		sotto.append(p(v.x, y - 1.3, v.y))
	var dentro := p(ce.x, y - 9.0, ce.y)
	muri.faccia(sopra, dentro, Vector3.RIGHT, c)
	for i in q.size():
		var j := (i + 1) % q.size()
		muri.faccia(PackedVector3Array([sotto[i], sotto[j], sopra[j], sopra[i]]), dentro, Vector3.UP, c * (1.22 if i == 0 else 0.62))


func _ciuffo(o: Vector3, s: float) -> void:
	var c: Color = VERDI[r.randi() % 3]
	for i in r.randi_range(3, 6):
		var a := r.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		var la := Vector3(-d.z, 0, d.x) * r.randf_range(0.5, 1.0) * s
		var o1 := o + d * r.randf_range(0.0, 1.6) * s
		var ci := o1 + d * r.randf_range(0.8, 2.0) * s + Vector3(0, r.randf_range(0.5, 2.2) * s, 0)
		stoffa.faccia(PackedVector3Array([(o1 - la) * V, (o1 + la) * V, ci * V]), (o1 - Vector3(0, 9, 0)) * V, Vector3.UP, _v(c, 0.2))


## il rosone a terra: conci a ventaglio e otto lancette, appena piu' chiari; una goccia d'ottone fra l'una e l'altra
func _intarsio() -> void:
	var o := Vector3(0, 0, 14.0)
	var fetta := func(a0: float, a1: float, r0: float, r1: float, y: float, c: Color) -> void:
		var q := PackedVector3Array()
		for v: Vector2 in [Vector2(a0, r0), Vector2(a1, r0), Vector2(a1, r1), Vector2(a0, r1)]:
			q.append((o + Vector3(cos(v.x) * v.y, y, sin(v.x) * v.y)) * V)
		muri.faccia(q, (o - Vector3(0, 9, 0)) * V, Vector3.UP, c)
	for g: Array in [[40.0, 47.0, 26, 1.16], [38.2, 39.6, 26, 0.42], [6.2, 11.5, 10, 1.12], [47.5, 48.6, 26, 0.42]]:
		for i in int(g[2]):
			if r.randf() < 0.05:
				continue
			var gi: float = 0.012 if g[1] - g[0] > 3.0 else 0.0
			fetta.call(TAU * i / g[2] + gi, TAU * (i + 1) / g[2] - gi, g[0], g[1], 0.32, _v(CONCIO * g[3], 0.09))
	for i in 8:
		var a := TAU * i / 8.0
		var d := Vector3(cos(a), 0, sin(a))
		var la := Vector3(-d.z, 0, d.x)
		for e: float in [-1.0, 1.0]:      # i due archi della lancetta
			var prima := o + d * 12.5 + la * e * 2.0
			for k in range(1, 7):
				var f := k / 6.0
				var qui1 := o + d * lerpf(12.5, 37.0, f) + la * e * 7.2 * sin(PI * minf(f * 0.62 + 0.09, 1.0)) * (1.0 if f < 0.72 else (1.0 - f) / 0.28)
				var no1 := (qui1 - prima).cross(Vector3.UP).normalized() * 0.62
				muri.faccia(PackedVector3Array([p(prima.x - no1.x, 0.30, prima.z - no1.z), p(prima.x + no1.x, 0.30, prima.z + no1.z), p(qui1.x + no1.x, 0.30, qui1.z + no1.z), p(qui1.x - no1.x, 0.30, qui1.z - no1.z)]), (o - Vector3(0, 9, 0)) * V, Vector3.UP, CONCIO * 0.36)
				prima = qui1
		var b := a + PI / 8.0
		fetta.call(b - 0.035, b + 0.035, 27.0, 34.0, 0.32, _v(ORO * 0.85, 0.15))


# ------------------------------------------------------------------ il bordo
func _orlo() -> void:
	for lato in 4:
		var lungo := LX * 2.0 + 12.0 if lato % 2 == 0 else LZ1 - LZ0 + 12.0
		var t := [su(0, 0, LZ1, 0.0), su(LX, 0, 3.5, PI * 0.5), su(0, 0, LZ0, PI), su(-LX, 0, 3.5, -PI * 0.5)][lato] as Transform3D
		posa(t, func() -> void:
			var x := -lungo * 0.5
			while x < lungo * 0.5 - 1.0:      # la copertina
				var l := minf(r.randf_range(11.0, 16.0), lungo * 0.5 - x)
				pz(pietra, p(x + l * 0.5, 0.2 - r.randf() * 0.5, 3.0), Vector3(l - 0.5, 4.6, 8.0) * V, _v(CONCIO * 1.05, 0.10), Vector3(0, r.randf_range(-0.6, 0.6), 0), 0.07)
				x += l
			for i in int(lungo / 11.0):      # le mensole e l'archetto cieco
				pz(pietra, p(-lungo * 0.5 + 5.5 + i * 11.0, -5.6, 2.2), Vector3(3.6, 7.0, 6.0) * V, CONCIO * 0.9, Vector3.ZERO, 0.05)
			_corsi(lungo, -52.0, -4.0, 0.0))


## una parete a conci: x da -largo/2 a largo/2, faccia verso +z
func _corsi(largo: float, y0: float, y1: float, z: float) -> void:
	muri.faccia(PackedVector3Array([p(-largo * 0.5, y0, z - 0.7), p(largo * 0.5, y0, z - 0.7), p(largo * 0.5, y1, z - 0.7), p(-largo * 0.5, y1, z - 0.7)]), Vector3(0, 0, -99), Vector3.RIGHT, SCURO * 1.5)
	var y := y0
	var riga := 0
	while y < y1 - 0.5:
		var h := minf(r.randf_range(5.4, 7.4), y1 - y)
		var x := -largo * 0.5 - (6.0 if riga % 2 == 0 else 0.0)
		while x < largo * 0.5:
			var l := r.randf_range(9.0, 15.0)
			var a := maxf(x + 0.25, -largo * 0.5)
			var b := minf(x + l - 0.25, largo * 0.5)
			x += l
			if b - a < 1.4:
				continue
			var um := smoothstep(0.30, 0.72, no.get_noise_2d(a * 0.06 + largo, y * 0.028) * 0.5 + 0.5)
			var c := _v(CONCIO.lerp(Color(0.150, 0.152, 0.140), um), 0.13) * lerpf(1.06, 0.74, um)
			c.a = 1.0
			var s := r.randf()
			if s < 0.04:
				continue
			if s < 0.17:
				muri.t = Transform3D(Basis.IDENTITY, p((a + b) * 0.5, y + h * 0.5, z - 0.2))
				muri.cassa(Vector3(b - a, h - 0.5, r.randf_range(1.8, 3.4)) * V, c * 1.05, 0.03)
				muri.t = Transform3D.IDENTITY
				continue
			muri.faccia(PackedVector3Array([p(a, y + 0.25, z), p(b, y + 0.25, z), p(b, y + h - 0.25, z), p(a, y + h - 0.25, z)]), Vector3(0, 0, -99), Vector3.RIGHT, c)
		y += h
		riga += 1


# ------------------------------------------------------------------ le balaustre: basse, la vista resta libera
func _balaustre() -> void:
	const POSTI := [-50.0, -13.0, 24.0, 61.0, 98.0]
	for e: float in [-1.0, 1.0]:
		for i in POSTI.size():
			var z: float = POSTI[i]
			var rotto := (i == 2 and e > 0.0)
			posa(su(e * 163.0, 2.0, z, -e * PI * 0.5), func() -> void:
				pila(Vector3.ZERO, 1.05, 1.95 if not rotto else 0.9)
				if rotto:
					macerie(Vector3(0.3, 0.1, 0.9), 1.6, 9)
					return
				pz(pietra, Vector3(0, 2.02, 0), Vector3(1.36, 0.20, 1.36), CONCIO * 1.12, Vector3.ZERO, 0.05)
				if i == POSTI.size() - 1 or i == 0:      # chi prega da quando la campana ha smesso
					qui = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.25), Vector3(0, 2.1, 0))
					orante(Vector3(0, 2.1, 0), 0.0)
					qui = Transform3D.IDENTITY
				else:
					pa(pietra, Vector3(0, 2.1, 0), Vector3(0, 2.55, 0), 0.52, 0.34, 4, CONCIO * 1.05)
					pa(pietra, Vector3(0, 2.5, 0), Vector3(0, 4.0, 0), 0.36, 0.02, 4, CONCIO * 1.05)
					for k in 4:
						for q in 3:
							var a := TAU * k / 4.0 + PI * 0.25
							var ra := 0.33 * (1.0 - q * 0.28)
							pa(pietra, Vector3(cos(a) * ra, 2.72 + q * 0.36, sin(a) * ra), Vector3(cos(a) * (ra + 0.16), 2.86 + q * 0.36, sin(a) * (ra + 0.16)), 0.06, 0.02, 4, CONCIO * 1.12))
			if i == POSTI.size() - 1:
				continue
			var crollata := (i == 1 and e < 0.0) or (i == 2 and e > 0.0)
			posa(su(e * 163.0, 2.0, z + 18.5, -e * PI * 0.5), func() -> void:
				pz(pietra, Vector3(0, 0.16, 0), Vector3(3.4, 0.32, 0.62), CONCIO * 0.95, Vector3.ZERO, 0.05)
				for q in 4:
					var x := -1.23 + q * 0.82
					if crollata and q in [1, 2]:
						pa(pietra, Vector3(x, 0.3, 0), Vector3(x + 0.05, 0.3 + r.randf_range(0.2, 0.6), 0.04), 0.13, 0.10, 6, CONCIO)
						continue
					cordone(pietra, x, 0.0, 0.33, 0.32, 0.98, 0.46, 0.085, CONCIO * 1.12, 3)
				if not crollata:
					pz(pietra, Vector3(0, 1.60, 0), Vector3(3.5, 0.24, 0.56), CONCIO * 1.12, Vector3(0, 0, r.randf_range(-0.6, 0.6)), 0.05)
				else:
					pz(pietra, Vector3(-0.3, 0.42, 0.75), Vector3(1.5, 0.24, 0.5), CONCIO, Vector3(8, 24, 6), 0.05))
			for k in 7:
				_ciuffo(Vector3(e * 157.0, 1.0, z + r.randf_range(4.0, 34.0)), 1.6)
	for i in 9:      # dietro, dove pende il custode, ne restano i mozziconi
		var x := -112.0 + i * 28.0
		if absf(x) < 60.0:
			continue
		posa(su(x, 2.0, -99.0), func() -> void:
			pa(pietra, Vector3.ZERO, Vector3(0, 0.25, 0), 0.24, 0.17, 6, CONCIO)
			pa(pietra, Vector3(0, 0.2, 0), Vector3(r.randf_range(-0.06, 0.06), r.randf_range(0.6, 1.2), 0), 0.14, 0.12, 6, CONCIO * 1.05))


# ------------------------------------------------------------------ i due piloni della cella campanaria
func _pilone(e: float) -> void:
	var o := Vector3(PIL.x * e, 0, PIL.z)
	for q: Array in [[Vector3(0, 0, PIL_Z), 0.0, PIL_X], [Vector3(PIL_X, 0, 0), PI * 0.5, PIL_Z], [Vector3(0, 0, -PIL_Z), PI, PIL_X], [Vector3(-PIL_X, 0, 0), -PI * 0.5, PIL_Z]]:
		var c: Vector3 = o + q[0]
		posa(su(c.x, c.y, c.z, q[1]), func() -> void: _corsi(q[2] * 2.0, 0.0, PIL_ALTO, 0.0))
	for ex: float in [-1.0, 1.0]:      # le colonnine agli spigoli, coi loro anelli
		for ez: float in [-1.0, 1.0]:
			var a := o + Vector3(ex * (PIL_X - 0.8), 0, ez * (PIL_Z - 0.8))
			var y := 0.0
			while y < PIL_ALTO - 1.0:
				var h := minf(r.randf_range(24.0, 34.0), PIL_ALTO - y)
				pa(pietra, a * V + p(0, y, 0), a * V + p(0, y + h, 0), 2.7 * V, 2.7 * V, 7, CONCIO * r.randf_range(0.95, 1.2))
				pa(pietra, a * V + p(0, y + h - 1.6, 0), a * V + p(0, y + h, 0), 3.5 * V, 3.5 * V, 7, CONCIO * 1.15)
				y += h
	for y: float in [5.0, 118.0, 214.0, 318.0]:
		fascia(o * V, PIL_X * 2.0 * V, PIL_Z * 2.0 * V, y * V)
	pz(pietra, o * V + p(0, 4.0, 0), Vector3(PIL_X * 2.0 + 9.0, 8.0, PIL_Z * 2.0 + 9.0) * V, CONCIO * 0.9, Vector3.ZERO, 0.12)
	pz(pietra, o * V + p(0, 336.0, 0), Vector3(PIL_X * 2.0 + 12.0, 8.0, PIL_Z * 2.0 + 10.0) * V, CONCIO * 1.1, Vector3.ZERO, 0.10)
	var fr := o + Vector3(0, 0, PIL_Z)
	posa(su(fr.x, 62.0, fr.z, 0.0, 1.75), func() -> void: nicchia(4.6, true))
	posa(su(fr.x, 164.0, fr.z, 0.0, 1.75), func() -> void: bifora(0.95, 4.4, true))
	posa(su(fr.x, 264.0, fr.z, 0.0, 2.0), func() -> void: _drappo(4.6))
	var de := o + Vector3(-e * PIL_X, 0, 0)      # verso il custode: teschi in fila e la catena rotta
	posa(su(de.x, 40.0, de.z, -e * PI * 0.5, 1.5), func() -> void: ossario())
	posa(su(de.x, 140.0, de.z, -e * PI * 0.5, 1.5), func() -> void: ossario())
	posa(su(o.x + e * PIL_X, 232.0, o.z, e * PI * 0.5, 1.7), func() -> void: _appeso(3.6))
	for i in 9:      # l'edera e' arrivata fin quassu'
		_rampica(fr, 0.0, PIL_X - 2.0, r.randf_range(-PIL_X + 3.0, PIL_X - 3.0), 2.0 + (i % 3) * 78.0, r.randf_range(48.0, 110.0))
	for i in 5:
		_rampica(de, -e * PI * 0.5, PIL_Z - 2.0, r.randf_range(-PIL_Z + 3.0, PIL_Z - 3.0), 2.0 + (i % 2) * 90.0, r.randf_range(50.0, 120.0))


func _rampica(o: Vector3, giro: float, me: float, x: float, y: float, lungo: float) -> void:
	var a := r.randf_range(-0.5, 0.5)
	var fatto := 0.0
	var qui1 := Vector2(x, y)
	while fatto < lungo:
		var n := qui1 + Vector2(sin(a), cos(a)) * 4.0
		if absf(n.x) > me:
			a = -a
			n = qui1 + Vector2(sin(a), cos(a)) * 4.0
			n.x = clampf(n.x, -me, me)
		var f := 1.0 - fatto / lungo
		posa(su(o.x, o.y, o.z, giro) * Transform3D(Basis.IDENTITY, p(n.x, n.y, 1.0)), func() -> void:
			pa(legno, p(qui1.x - n.x, qui1.y - n.y, 0), Vector3.ZERO, 0.025 + 0.06 * f, 0.02 + 0.055 * f, 3, LEGNO * 0.62)
			for q in int(lerpf(3.0, 9.0, f)):
				_foglia(p(r.randf_range(-1.5 - 3.6 * f, 1.5 + 3.6 * f), r.randf_range(-3.0, 3.0), r.randf_range(0.2, 1.2)), r.randf_range(1.0, 1.6)))
		qui1 = n
		a = clampf(a + r.randf_range(-0.5, 0.5), -1.1, 1.1)
		fatto += 4.0


# ------------------------------------------------------------------ la trave da cui pende Gigowatt (perno a y 340, z -80)
func _trave() -> void:
	var x := -202.0
	while x < 201.0:      # a pezzi incastrati: niente facce enormi
		var l := minf(r.randf_range(34.0, 46.0), 202.0 - x)
		for q in 2:
			pz(legno, p(x + l * 0.5, 346.5 + q * 11.0, -80.0 + r.randf_range(-0.5, 0.5)), Vector3(l - 0.4, 10.8, 25.0 - q * 3.0) * V, LEGNO * r.randf_range(0.8, 1.1), Vector3.ZERO, 0.08)
		pz(ferro, p(x + l, 352.0, -80.0), Vector3(3.4, 24.0, 27.5) * V, FERRO * 1.4, Vector3.ZERO, 0.03)
		for q in 3:
			pa(ferro, p(x + l, 344.0 + q * 8.0, -66.5), p(x + l, 344.0 + q * 8.0, -65.0), 0.11, 0.07, 5, FERRO * 1.9)
		x += l
	for e: float in [-1.0, 1.0]:      # le saette, intagliate a sesto acuto
		var prima := Vector3(e * 146.0, 246.0, -80.0)
		for i in range(1, 8):
			var f := i / 7.0
			var n := Vector3(e * (146.0 - 62.0 * (1.0 - cos(f * PI * 0.5))), 246.0 + 94.0 * sin(f * PI * 0.5), -80.0)
			pa(legno, prima * V, n * V, 6.4 * V, 6.4 * V, 6, LEGNO * r.randf_range(0.85, 1.05))
			prima = n
		pa(ferro, p(e * 146.0, 252.0, -80), p(e * 146.0, 262.0, -80), 7.6 * V, 7.6 * V, 8, FERRO * 1.4)
		for q in 2:      # catene spezzate dell'ultima campana
			var cx := e * (112.0 - q * 13.0)
			for k in 9 + q * 5:
				pz(ferro, p(cx, 338.0 - k * 4.4, -70.0), (Vector3(2.8, 5.0, 0.9) if k % 2 == 0 else Vector3(0.9, 5.0, 2.8)) * V, FERRO * 1.3, Vector3.ZERO, 0.02)


func _guglie(e: float) -> void:
	for q: Array in [[232.0, -150.0, 34.0, 2.3, 11.0], [262.0, -40.0, -34.0, 1.9, 8.0], [205.0, -205.0, -6.0, 1.7, 8.5]]:
		posa(su(e * q[0], q[2], q[1]), func() -> void:
			pila(Vector3(0, -15.0, 0), q[3], 15.0)
			fascia(Vector3.ZERO, q[3], q[3], 0.0)
			guglia_di_pietra(Vector3(0, 0.1, 0), q[3] * 0.5, q[4]))


# ------------------------------------------------------------------ cio' che resta lungo i bordi: mai dove si corre
func _resti() -> void:
	posa(su(-124.0, 0, 34.0, 0.7, 1.35), func() -> void: a_campana_spezzata())
	for q: Array in [[-126.0, -52.0, 1.5], [128.0, -48.0, 1.5], [-70.0, -84.0, 1.3], [74.0, -86.0, 1.3], [130.0, 86.0, 1.5], [-132.0, 84.0, 1.4]]:
		posa(su(q[0], 0, q[1], r.randf() * TAU, q[2]), func() -> void:
			for i in 9:
				var a := r.randf() * TAU
				cero(Vector3(cos(a), 0, sin(a)) * r.randf_range(0.1, 0.75), r.randf_range(0.18, 0.75), r.randf() < 0.55, 1.3))
	for q: Array in [[116.0, 78.0], [-112.0, 84.0], [122.0, 18.0], [-134.0, -20.0], [104.0, -78.0], [-100.0, -80.0], [136.0, -14.0]]:
		posa(su(q[0], 0, q[1], r.randf() * TAU, 1.35), func() -> void:
			for i in r.randi_range(1, 4):
				teschio(Vector3(r.randf_range(-0.6, 0.6), 0.17, r.randf_range(-0.6, 0.6)), r.randf() * TAU, 1.0)
			for i in 5:
				var a := Vector3(r.randf_range(-0.9, 0.9), 0.05, r.randf_range(-0.9, 0.9))
				osso(a, a + Vector3(r.randf_range(-0.5, 0.5), 0.02, r.randf_range(-0.5, 0.5)), 1.2))
	for q: Array in [[142.0, 40.0], [-142.0, 8.0], [-146.0, -62.0]]:
		posa(su(q[0], 0, q[1]), func() -> void: macerie(Vector3.ZERO, 1.5, 8))


# ------------------------------------------------------------------ il bosco, sotto: sagome (materiale senza luce, colori gia' notturni)
## 0 abete, 1 abete magro, 2 secco. Alto 1, base all'origine
static func albero(tipo: int, rn: RandomNumberGenerator) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var giu := Color(0.034, 0.060, 0.086)
	var alto := Color(0.100, 0.150, 0.218)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, k: float) -> void:
		for v: Vector3 in [a, b, c]:
			var co := giu.lerp(alto, clampf(v.y * 0.75 + 0.25 * k, 0.0, 1.0)) * (0.75 + 0.45 * k)
			co.a = 1.0
			st.set_color(co)
			st.add_vertex(v)
	if tipo == 2:
		var ramo := func(a: Vector3, b: Vector3, w: float) -> void:
			var la := (b - a).cross(Vector3.BACK).normalized() * w
			tri.call(a - la, a + la, b, 0.35)
			tri.call(a - la.rotated(Vector3.UP, 1.5), a + la.rotated(Vector3.UP, 1.5), b, 0.2)
		ramo.call(Vector3.ZERO, Vector3(0.03, 0.85, 0.0), 0.030)
		for i in 9:
			var y := rn.randf_range(0.28, 0.75)
			var a := rn.randf() * TAU
			var fine := Vector3(cos(a) * 0.24 * (1.1 - y), y + rn.randf_range(0.05, 0.20), sin(a) * 0.24 * (1.1 - y))
			ramo.call(Vector3(0.02 * y, y, 0), fine, 0.012)
			ramo.call(fine * 0.6 + Vector3(0, y * 0.4, 0), fine + Vector3(rn.randf_range(-0.06, 0.06), 0.09, 0.0), 0.007)
		return st.commit()
	var giri := 7
	var largo := 0.20 if tipo == 0 else 0.12
	for g in giri:
		var f := float(g) / giri
		var y0 := 0.08 + 0.92 * f
		var ra := largo * pow(1.0 - f, 0.85) + 0.012
		var ci := Vector3(rn.randf_range(-0.01, 0.01), minf(y0 + 0.24, 1.0), 0)
		var n := 9
		var st0 := rn.randf()
		for i in n:
			var a0 := TAU * (i + st0) / n
			var a1 := TAU * (i + 0.5 + st0) / n
			var a2 := TAU * (i + 1.0 + st0) / n
			var pu := ra * rn.randf_range(0.8, 1.25)
			var p0 := Vector3(cos(a0) * ra * 0.55, y0 + 0.035, sin(a0) * ra * 0.55)
			var p1 := Vector3(cos(a1) * pu, y0 - 0.03 * rn.randf_range(0.3, 1.5), sin(a1) * pu)      # il ramo che cade
			var p2 := Vector3(cos(a2) * ra * 0.55, y0 + 0.035, sin(a2) * ra * 0.55)
			var lu := 0.5 + 0.5 * sin(a1 + 0.6)
			tri.call(ci, p0, p1, lu)
			tri.call(ci, p1, p2, lu * 0.7)
	return st.commit()
