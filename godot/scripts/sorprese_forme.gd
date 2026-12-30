class_name SorpreseForme
extends RefCounted
## I modelli grandi degli eventi a sorpresa, scolpiti (30 dicembre): aereo, treno, elicottero, viandante, cavallo da giostra.
## Prima erano tubi e scatole. Qui: scafi a sezioni, ali col profilo vero, finestrini con la cornice, carrelli, ossa.
## Il fronte guarda +Z. Banco di prova senza caricare il mondo: scripts/sorprese_foglio.gd

const OSSO := Color(0.42, 0.39, 0.33)
const FERRO := Color(0.12, 0.125, 0.14)
const NERO := Color(0.040, 0.040, 0.050)
const GOMMA := Color(0.030, 0.030, 0.036)
const ROSSO := Color(0.30, 0.055, 0.045)
const RUGGINE := Color(0.20, 0.105, 0.065)
const OTTONE := Color(0.34, 0.24, 0.10)
const CALDA := Color(0.72, 0.44, 0.17, 0.42)
const FREDDA := Color(0.34, 0.47, 0.50, 0.42)
const VETRO := Color(0.045, 0.065, 0.085)


static func fa(o: W3DBuilder, nome: String) -> bool:
	match nome:
		"aereo": _aereo(o)
		"locomotiva": _treno(o, true)
		"vagone": _treno(o, false)
		"elicottero": _elicottero(o)
		"rotore": _rotore(o)
		"viandante": _viandante(o)
		"viandante_testa": _testa_viandante(o)
		"viandante_coda": _coda_viandante(o)
		"viandante_campana": _campana_viandante(o)
		"viandante_corda": _corda_viandante(o)
		"viandante_croce": _croce_viandante(o)
		"coscia": _coscia(o)
		"stinco": _stinco(o)
		"piede": _piede(o)
		"cavallo": _cavallo(o)
		_:
			if not nome.begins_with("viandante_brandello_"):
				return false
			_brandello(o, int(nome.get_slice("_", 2)))
	return true


# ------------------------------------------------------------------ attrezzi
## un numero fisso (0..1) per ogni posto: lo sporco non cambia da una volta all'altra
static func _h(a: float, b := 0.0) -> float:
	return fposmod(sin(a * 127.1 + b * 311.7) * 43758.5453, 1.0)


static func _k(c: Color, f: float) -> Color:
	return Color(c.r * f, c.g * f, c.b * f, c.a)


static func _b(o: W3DBuilder, p: Vector3, s: Vector3, c: Color, g := Vector3.ZERO) -> void:
	o.box(Transform3D(Basis.from_euler(g), p), s, c, 0.04 if c.a > 0.99 else 0.0, 0)


## scatola con gli spigoli smussati
static func _guscio_box(o: W3DBuilder, p: Vector3, s: Vector3, sm: float, col: Color) -> void:
	var h := s * 0.5
	for q: Array in [[Vector3(h.x, h.y - sm, h.z - sm), 1.0], [Vector3(h.x - sm, h.y, h.z - sm), 1.08], [Vector3(h.x - sm, h.y - sm, h.z), 0.96]]:
		_b(o, p, (q[0] as Vector3) * 2.0, _k(col, q[1]))
	for a in 3:      # le facce oblique lungo i dodici spigoli
		var i := (a + 1) % 3
		var j := (a + 2) % 3
		for si: float in [-1.0, 1.0]:
			for sj: float in [-1.0, 1.0]:
				var pt := []
				for k: Array in [[-1.0, 0.0], [1.0, 0.0], [1.0, 1.0], [-1.0, 1.0]]:
					var v := Vector3.ZERO
					v[a] = float(k[0]) * (h[a] - sm)
					v[i] = si * (h[i] - (sm if k[1] > 0.5 else 0.0))
					v[j] = sj * (h[j] - (0.0 if k[1] > 0.5 else sm))
					pt.append(p + v)
				o.quad(pt[0], pt[1], pt[2], pt[3], _k(col, 1.15))


## sezione dello scafo: [z, centro y, mezza larghezza, mezza altezza, esponente (2 = ellisse, 4 = quasi quadra)]
static func _sul(s: Array, a: float) -> Vector3:
	var e := 2.0 / (float(s[4]) if s.size() > 4 else 2.0)
	var x := sin(a)
	var y := cos(a)
	return Vector3(signf(x) * pow(absf(x), e) * float(s[2]), float(s[1]) + signf(y) * pow(absf(y), e) * float(s[3]), float(s[0]))


static func _sezione(st: Array, z: float) -> Array:
	for i in st.size() - 1:
		var a: Array = st[i]
		var b: Array = st[i + 1]
		if z <= float(a[0]) and z >= float(b[0]):
			var k := (float(a[0]) - z) / maxf(float(a[0]) - float(b[0]), 0.0001)
			var out := [z]
			for j in range(1, a.size()):
				out.append(lerpf(a[j], b[j], k))
			return out
	return st[0] if z > float(st[0][0]) else st[-1]


## un punto della pelle (z, angolo dalla cima), rialzato di `su`
static func _pelle(st: Array, z: float, a: float, su := 0.0) -> Vector3:
	var s := _sezione(st, z)
	var p := _sul(s, a)
	var t := _sul(s, a + 0.02) - _sul(s, a - 0.02)
	return p + Vector3(-t.y, t.x, 0).normalized() * su


## lo scafo: angoli della meta' destra (0 = cima, PI = pancia), specchiati a sinistra. tinta.call(z, angolo) -> Color
static func _guscio(o: W3DBuilder, st: Array, angoli: Array, tinta: Callable) -> void:
	for i in st.size() - 1:
		for j in angoli.size() - 1:
			var a0: float = angoli[j]
			var a1: float = angoli[j + 1]
			var col: Color = tinta.call((float(st[i][0]) + float(st[i + 1][0])) * 0.5, (a0 + a1) * 0.5)
			for e: float in [1.0, -1.0]:
				var p := _sul(st[i], a0 * e)
				var q := _sul(st[i], a1 * e)
				var r := _sul(st[i + 1], a1 * e)
				var s := _sul(st[i + 1], a0 * e)
				if e > 0.0:
					o.quad(p, q, r, s, col)
				else:
					o.quad(s, r, q, p, col)
	for t: int in [0, st.size() - 1]:      # i tappi in testa e in coda
		var c := Vector3(0, float(st[t][1]), float(st[t][0]))
		for j in angoli.size() - 1:
			for e: float in [1.0, -1.0]:
				o.tri(c, _sul(st[t], float(angoli[j + (0 if t == 0 else 1)]) * e), _sul(st[t], float(angoli[j + (1 if t == 0 else 0)]) * e), tinta.call(float(st[t][0]), float(angoli[j])))


## una toppa che segue la pelle (vetri, portelloni, strisce)
static func _toppa(o: W3DBuilder, st: Array, z0: float, z1: float, a0: float, a1: float, su: float, col: Color, nz := 1, na := 2) -> void:
	for i in nz:
		for j in na:
			var za := lerpf(z0, z1, i / float(nz))
			var zb := lerpf(z0, z1, (i + 1) / float(nz))
			var aa := lerpf(a0, a1, j / float(na))
			var ab := lerpf(a0, a1, (j + 1) / float(na))
			o.quad(_pelle(st, za, aa, su), _pelle(st, za, ab, su), _pelle(st, zb, ab, su), _pelle(st, zb, aa, su), col)


## finestrino: cornice scura e vetro sopra
static func _oblo(o: W3DBuilder, st: Array, z: float, a: float, lz: float, la: float, col: Color, cornice: Color) -> void:
	_toppa(o, st, z + lz * 0.5 + 0.045, z - lz * 0.5 - 0.045, a - (la * 0.5 + 0.03) * signf(a), a + (la * 0.5 + 0.03) * signf(a), 0.022, cornice)
	_toppa(o, st, z + lz * 0.5, z - lz * 0.5, a - la * 0.5 * signf(a), a + la * 0.5 * signf(a), 0.035, col)


## tornito lungo l'asse z di `t`: profilo di [z, raggio]
static func _tornio(o: W3DBuilder, t: Transform3D, prof: Array, n: int, tinta: Callable) -> void:
	for i in prof.size() - 1:
		for j in n:
			var a := TAU * j / n
			var b := TAU * (j + 1) / n
			var r0: float = prof[i][1]
			var r1: float = prof[i + 1][1]
			o.quad(t * Vector3(sin(a) * r0, cos(a) * r0, prof[i][0]), t * Vector3(sin(b) * r0, cos(b) * r0, prof[i][0]), t * Vector3(sin(b) * r1, cos(b) * r1, prof[i + 1][0]), t * Vector3(sin(a) * r1, cos(a) * r1, prof[i + 1][0]), tinta.call(i, j))


const PROFILO := [Vector2(0, 0), Vector2(0.04, 0.55), Vector2(0.18, 1.0), Vector2(0.42, 0.95), Vector2(0.70, 0.55), Vector2(1.0, 0.06), Vector2(0.70, -0.18), Vector2(0.40, -0.40), Vector2(0.15, -0.45), Vector2(0.03, -0.28)]


## ala: sezioni [bordo d'attacco, corda, spessore]; `su` = verso del dorso. tinta.call(sezione, lato del profilo) -> Color
static func _ala(o: W3DBuilder, sez: Array, su: Vector3, tinta: Callable) -> void:
	var n := PROFILO.size()
	var ring := func(s: Array) -> Array:
		return PROFILO.map(func(q: Vector2) -> Vector3: return (s[0] as Vector3) + Vector3(0, 0, -1) * q.x * float(s[1]) + su * q.y * float(s[2]))
	for i in sez.size() - 1:
		var a: Array = ring.call(sez[i])
		var b: Array = ring.call(sez[i + 1])
		for j in n:
			o.quad(a[j], a[(j + 1) % n], b[(j + 1) % n], b[j], tinta.call(i, j))
	var f: Array = ring.call(sez[-1])
	for j in range(1, n - 1):
		o.tri(f[0], f[j], f[j + 1], tinta.call(sez.size() - 2, 1))


static func _infittisci(sez: Array, n: int) -> Array:
	var out := []
	for i in sez.size() - 1:
		for k in n:
			var t := k / float(n)
			out.append([(sez[i][0] as Vector3).lerp(sez[i + 1][0], t), lerpf(sez[i][1], sez[i + 1][1], t), lerpf(sez[i][2], sez[i + 1][2], t)])
	out.append(sez[-1])
	return out


static func _ruota(o: W3DBuilder, p: Vector3, r: float, largo: float, cerchio := FERRO) -> void:
	var t := Transform3D(Basis(Vector3.UP, PI * 0.5), p)
	_tornio(o, t, [[-largo * 0.5, r * 0.55], [-largo * 0.5, r * 0.92], [-largo * 0.28, r], [largo * 0.28, r], [largo * 0.5, r * 0.92], [largo * 0.5, r * 0.55]], 16, func(_i, _j): return GOMMA)
	for e: float in [-1.0, 1.0]:
		_tornio(o, t, [[e * largo * 0.44, r * 0.56], [e * largo * 0.30, r * 0.30], [e * largo * 0.52, r * 0.14], [e * largo * 0.54, 0.0]], 12, func(i, j): return _k(cerchio, 1.5 if i == 1 and j % 3 == 0 else 1.0))


# ------------------------------------------------------------------ l'aereo di linea, basso, col carrello fuori
static func _aereo(o: W3DBuilder) -> void:
	var bianco := Color(0.40, 0.395, 0.37)
	var grigio := Color(0.185, 0.19, 0.205)
	var st := [[11.75, -0.42, 0.04, 0.04], [11.62, -0.41, 0.24, 0.22], [11.3, -0.38, 0.48, 0.44], [10.8, -0.31, 0.74, 0.72], [10.1, -0.20, 1.00, 1.02], [9.3, -0.09, 1.22, 1.27], [8.4, -0.02, 1.37, 1.44], [7.4, 0.0, 1.45, 1.50]]
	for i in 14:
		st.append([6.4 - i, 0.0, 1.45, 1.50])
	st.append_array([[-7.8, 0.07, 1.38, 1.42], [-9.0, 0.21, 1.20, 1.26], [-10.2, 0.39, 0.95, 1.03], [-11.4, 0.58, 0.67, 0.76], [-12.5, 0.75, 0.40, 0.48], [-13.3, 0.86, 0.20, 0.25], [-13.7, 0.90, 0.10, 0.12]])
	var ang := [0.0, 0.22, 0.46, 0.70, 0.93, 1.14, 1.34, 1.50, 1.58, 1.72, 1.80, 2.0, 2.25, 2.55, 2.85, PI]
	_guscio(o, st, ang, func(z: float, a: float) -> Color:
		var sporco := 1.0 - 0.13 * _h(floorf(z), floorf(a * 3.0)) - (0.16 if z < -7.0 else 0.0)
		if z > 11.2:
			return NERO * 1.6
		if a > 1.50 and a < 1.58:
			return _k(OTTONE, sporco)
		if a > 1.58 and a < 1.72:
			return _k(ROSSO, sporco * 1.1)
		if a > 1.80:
			return _k(grigio, sporco * (0.8 if absf(z) < 3.0 else 1.0))
		return _k(bianco, sporco))
	# i finestrini: qualcuno acceso, qualcuno con la tendina
	for i in 27:
		var z := 7.3 - i * 0.56
		if absf(z - 1.0) < 0.5:
			continue
		for e: float in [1.0, -1.0]:
			var s := _h(i, e * 3.0)
			_oblo(o, st, z, e * 1.28, 0.23, 0.22, CALDA if s < 0.62 else (_k(bianco, 0.62) if s < 0.75 else VETRO), _k(grigio, 0.75))
	for e: float in [1.0, -1.0]:      # portelloni e uscite sulle ali
		for z: float in [8.35, -8.45, 1.0]:
			var l := 0.62 if absf(z) > 2.0 else 0.42
			_toppa(o, st, z + l * 0.5 + 0.05, z - l * 0.5 - 0.05, e * 0.86, e * (1.62 if l > 0.5 else 1.45), 0.020, _k(grigio, 0.7), 2, 4)
			_toppa(o, st, z + l * 0.5, z - l * 0.5, e * 0.89, e * (1.59 if l > 0.5 else 1.42), 0.034, _k(bianco, 0.86), 2, 4)
			_oblo(o, st, z, e * 1.16, 0.16, 0.14, VETRO, _k(grigio, 0.7))
		# la cabina: tre vetri per lato
		for v: Array in [[10.72, 10.08, 0.06, 0.52], [10.62, 9.90, 0.60, 0.98], [10.15, 9.50, 1.04, 1.26]]:
			_toppa(o, st, v[0] + 0.05, v[1] - 0.05, e * (v[2] - 0.035), e * (v[3] + 0.035), 0.020, _k(grigio, 0.55), 2, 3)
			_toppa(o, st, v[0], v[1], e * v[2], e * v[3], 0.036, Color(0.30, 0.36, 0.34, 0.62), 2, 3)
		# colature dietro porte e raccordi
		for k in 7:
			var z := lerpf(6.6, -9.5, k / 6.0) + _h(k, e) * 0.8
			_toppa(o, st, z, z - 0.10 - 0.10 * _h(k, 4.0), e * 1.75, e * (2.1 + 0.5 * _h(k, 7.0)), 0.012, RUGGINE * 0.8, 1, 3)
	# il ventre: raccordo delle ali
	_guscio(o, [[4.2, -1.05, 0.25, 0.10], [3.4, -1.08, 1.25, 0.52], [1.8, -1.10, 1.72, 0.72], [-2.0, -1.10, 1.72, 0.72], [-3.6, -1.05, 1.2, 0.5], [-4.6, -1.0, 0.2, 0.1]], [0.0, 0.5, 1.0, 1.4, 1.8, 2.3, 2.8, PI], func(z, a): return _k(grigio, 0.85 + 0.12 * _h(z, a)))
	for e: float in [-1.0, 1.0]:
		var sez := _infittisci([[Vector3(e * 1.2, -0.95, 3.7), 5.9, 0.42], [Vector3(e * 4.5, -0.62, 1.35), 3.9, 0.28], [Vector3(e * 12.4, 0.16, -3.9), 1.55, 0.10]], 5)
		_ala(o, sez, Vector3.UP, func(i, j):
			var base := bianco if j in [1, 2, 3] else grigio
			if j in [0, 9]:
				return Color(0.46, 0.46, 0.46)      # il bordo d'attacco e' metallo nudo
			if j in [4, 5]:      # ipersostentatori e alettoni, con lo stacco fra uno e l'altro
				return _k(grigio, 0.62 if i in [2, 6] else (1.35 if j == 4 else 0.9))
			return _k(base, 0.80 + 0.14 * _h(i, j)))
		# la punta girata in su
		_ala(o, [[Vector3(e * 12.4, 0.16, -3.9), 1.55, 0.10], [Vector3(e * 12.75, 0.32, -4.15), 1.35, 0.09], [Vector3(e * 13.05, 1.0, -4.6), 1.0, 0.07], [Vector3(e * 13.25, 1.85, -5.2), 0.55, 0.05]], Vector3(-e * 0.7, 0.7, 0), func(_i, _j): return ROSSO)
		_b(o, Vector3(e * 12.8, 0.40, -4.05), Vector3(0.14, 0.12, 0.30), Color(0.95, 0.10, 0.07, 0.12) if e < 0 else Color(0.12, 0.9, 0.42, 0.12))
		for x: float in [3.2, 6.1, 9.0]:      # le carenature sotto gli ipersostentatori
			var k := (x - 1.2) / 11.2
			o.tubo([Vector3(e * x, -1.05 + k * 1.05, -0.7 - x * 0.28), Vector3(e * x, -1.20 + k * 1.05, -1.6 - x * 0.28), Vector3(e * x, -1.02 + k * 1.1, -2.9 - x * 0.24)], [0.05, 0.16, 0.02], 7, _k(grigio, 1.15), 0.0, false, 0.0)
		_b(o, Vector3(e * 1.75, -0.78, 3.42), Vector3(0.36, 0.16, 0.08), Color(1.0, 0.93, 0.74, 0.04))      # fari d'atterraggio
		_motore(o, Vector3(e * 4.6, -1.62, 2.35), bianco, grigio)
		_ala(o, [[Vector3(e * 4.6, -0.95, 2.6), 3.3, 0.12], [Vector3(e * 4.6, -0.55, 1.4), 2.7, 0.10]], Vector3(e, 0, 0), func(_i, _j): return _k(grigio, 1.1))
		# impennaggi di coda
		_ala(o, _infittisci([[Vector3(e * 0.45, 0.62, -10.4), 2.4, 0.15], [Vector3(e * 4.7, 0.98, -12.9), 1.05, 0.06]], 4), Vector3.UP, func(i, j): return _k(bianco if j < 4 else grigio, (0.6 if j in [4, 5] else 0.85) + 0.1 * _h(i, j)))
		# carrello principale
		var gx := e * 2.1
		o.tubo([Vector3(gx, -0.95, 0.1), Vector3(gx, -1.8, 0.0), Vector3(gx, -2.75, -0.05)], [0.13, 0.11, 0.08], 8, Color(0.30, 0.30, 0.31), 0.0, true, 0.0)
		o.tubo([Vector3(gx - e * 0.9, -1.3, 0.1), Vector3(gx, -2.25, 0.0)], [0.06, 0.05], 6, FERRO, 0.0, false, 0.0)
		o.tubo([Vector3(gx, -1.2, 1.1), Vector3(gx, -2.3, 0.05)], [0.05, 0.05], 6, FERRO, 0.0, false, 0.0)
		_b(o, Vector3(gx, -2.75, -0.05), Vector3(0.14, 0.14, 1.15), FERRO)
		for z: float in [-0.52, 0.42]:
			for x: float in [-0.24, 0.24]:
				_ruota(o, Vector3(gx + x, -2.80, z), 0.36, 0.22, Color(0.28, 0.28, 0.29))
		_b(o, Vector3(gx + e * 0.32, -1.65, 0.0), Vector3(0.05, 1.15, 1.0), _k(bianco, 0.8), Vector3(0, 0, e * 0.12))
	# la deriva, col colore della compagnia e il timone staccato
	_ala(o, _infittisci([[Vector3(0, 1.25, -8.4), 4.6, 0.10], [Vector3(0, 1.75, -9.5), 3.9, 0.17], [Vector3(0, 5.2, -12.4), 1.75, 0.08]], 4), Vector3.RIGHT, func(i, j):
		if j in [4, 5]:
			return _k(ROSSO, 0.68)
		return OTTONE if i == 5 else _k(ROSSO, 0.95 + 0.15 * _h(i, j)))
	_b(o, Vector3(0, 5.32, -13.2), Vector3(0.10, 0.14, 0.30), Color(0.95, 0.10, 0.07, 0.12))
	# il carrello davanti, coi due fari
	o.tubo([Vector3(0, -1.2, 8.4), Vector3(0, -2.75, 8.65)], [0.10, 0.07], 8, Color(0.30, 0.30, 0.31), 0.0, true, 0.0)
	o.tubo([Vector3(0, -1.35, 7.5), Vector3(0, -2.2, 8.55)], [0.05, 0.05], 6, FERRO, 0.0, false, 0.0)
	for x: float in [-0.17, 0.17]:
		_ruota(o, Vector3(x, -2.80, 8.66), 0.29, 0.17, Color(0.28, 0.28, 0.29))
		_b(o, Vector3(x * 1.1, -2.05, 8.72), Vector3(0.20, 0.20, 0.08), Color(1.0, 0.93, 0.74, 0.04))
		_b(o, Vector3(x * 2.3, -1.72, 8.3), Vector3(0.04, 0.60, 1.0), _k(bianco, 0.8), Vector3(0, 0, x * 1.4))
	for a: Array in [[4.6, 0.32], [-3.2, 0.26]]:      # le lame delle antenne
		_ala(o, [[Vector3(0, 1.48, a[0]), 0.42, 0.03], [Vector3(0, 1.48 + a[1], a[0] - 0.25), 0.18, 0.02]], Vector3.RIGHT, func(_i, _j): return grigio)
	_b(o, Vector3(0, 1.56, 0.9), Vector3(0.18, 0.14, 0.26), Color(0.95, 0.10, 0.07, 0.12))


static func _motore(o: W3DBuilder, c: Vector3, bianco: Color, grigio: Color) -> void:
	var t := Transform3D(Basis.IDENTITY, c)
	var n := 22
	_tornio(o, t, [[1.55, 0.70], [1.68, 0.76], [1.58, 0.84]], n, func(_i, _j): return Color(0.50, 0.50, 0.49))
	_tornio(o, t, [[1.58, 0.84], [1.1, 0.92], [0.4, 0.95], [-0.5, 0.92], [-1.2, 0.82], [-1.75, 0.70]], n, func(i, j): return _k(ROSSO if i == 1 else (bianco if j < 5 or j > 16 else grigio), 0.82 + 0.14 * _h(i, j)))
	_tornio(o, t, [[1.55, 0.70], [1.0, 0.66]], n, func(_i, _j): return NERO)
	_tornio(o, t, [[-1.75, 0.70], [-1.5, 0.46], [-2.3, 0.34], [-2.35, 0.24], [-2.9, 0.03]], n, func(i, _j): return [NERO, RUGGINE, FERRO, RUGGINE * 0.8][i])
	for k in 18:      # le pale della ventola e l'ogiva con la spirale
		var a := TAU * k / 18.0
		var b := a + 0.26
		o.quad(t * Vector3(sin(a) * 0.17, cos(a) * 0.17, 1.12), t * Vector3(sin(a) * 0.66, cos(a) * 0.66, 1.14), t * Vector3(sin(b) * 0.66, cos(b) * 0.66, 0.98), t * Vector3(sin(b) * 0.17, cos(b) * 0.17, 1.0), _k(Color(0.17, 0.175, 0.19), 0.8 + 0.4 * (k % 2)))
	_tornio(o, t, [[1.0, 0.66], [0.98, 0.0]], n, func(_i, _j): return NERO * 0.6)
	_tornio(o, t, [[1.10, 0.20], [1.28, 0.14], [1.42, 0.0]], 12, func(i, j): return OSSO if (j + i * 3) % 12 in [0, 1] else FERRO)


# ------------------------------------------------------------------ il treno
const FIANCO := [[0.86, 1.10], [1.02, 1.21], [1.50, 1.26], [1.90, 1.255], [2.70, 1.20], [2.88, 1.10], [3.02, 0.86], [3.10, 0.45], [3.13, 0.0]]      # [quota, mezza larghezza]


static func _fianco(y: float) -> float:
	for i in FIANCO.size() - 1:
		if y >= float(FIANCO[i][0]) and y <= float(FIANCO[i + 1][0]):
			return lerpf(FIANCO[i][1], FIANCO[i + 1][1], (y - float(FIANCO[i][0])) / (float(FIANCO[i + 1][0]) - float(FIANCO[i][0])))
	return 1.1


## un pannello sul fianco: segue la curva della cassa
static func _pan(o: W3DBuilder, e: float, z: float, lz: float, y0: float, y1: float, su: float, col: Color) -> void:
	var n := 2 if y1 - y0 > 0.4 else 1
	for i in n:
		var a := lerpf(y0, y1, i / float(n))
		var b := lerpf(y0, y1, (i + 1) / float(n))
		o.quad(Vector3(e * (_fianco(a) + su), a, z - lz * 0.5), Vector3(e * (_fianco(b) + su), b, z - lz * 0.5), Vector3(e * (_fianco(b) + su), b, z + lz * 0.5), Vector3(e * (_fianco(a) + su), a, z + lz * 0.5), col)


## chi e' a bordo: una sagoma nera contro la luce, ferma, voltata verso di te
static func _passeggero(o: W3DBuilder, e: float, z: float, y: float, k := 1.0) -> void:
	for i in 8:
		var a := TAU * i / 8.0
		var b := TAU * (i + 1) / 8.0
		o.tri(Vector3(e * (_fianco(y) + 0.062), y, z), Vector3(e * (_fianco(y) + 0.062), y + cos(a) * 0.125 * k, z + sin(a) * 0.095 * k), Vector3(e * (_fianco(y) + 0.062), y + cos(b) * 0.125 * k, z + sin(b) * 0.095 * k), NERO * 0.5)
	var f := e * (_fianco(y) + 0.062)
	o.quad(Vector3(f, y - 0.08, z - 0.05), Vector3(f, y - 0.08, z + 0.05), Vector3(f, y - 0.20 * k, z + 0.21 * k), Vector3(f, y - 0.20 * k, z - 0.21 * k), NERO * 0.5)
	var giu := maxf(y - 0.62 * k, 1.99)
	o.quad(Vector3(f, y - 0.20 * k, z - 0.21 * k), Vector3(f, y - 0.20 * k, z + 0.21 * k), Vector3(f, giu, z + 0.23 * k), Vector3(f, giu, z - 0.23 * k), NERO * 0.5)


static func _treno(o: W3DBuilder, testa: bool) -> void:
	var lam := Color(0.115, 0.15, 0.155)
	var crema := Color(0.31, 0.295, 0.245)
	var tetto := Color(0.135, 0.135, 0.145)
	var fine := 4.05
	for i in 14:      # la cassa, a pannelli sporchi
		var z0 := lerpf(-4.12, fine, i / 14.0)
		var z1 := lerpf(-4.12, fine, (i + 1) / 14.0)
		for k in FIANCO.size() - 1:
			var y0: float = FIANCO[k][0]
			var y1: float = FIANCO[k + 1][0]
			var col := lam if k < 3 else (crema if k == 3 else (ROSSO if k == 4 else tetto))
			col = _k(col, 0.84 + 0.16 * _h(i, k + (3.0 if testa else 0.0)))
			for e: float in [-1.0, 1.0]:
				o.quad(Vector3(e * FIANCO[k][1], y0, z0), Vector3(e * FIANCO[k + 1][1], y1, z0), Vector3(e * FIANCO[k + 1][1], y1, z1), Vector3(e * FIANCO[k][1], y0, z1), col)
	_b(o, Vector3(0, 0.84, 0), Vector3(2.2, 0.10, 8.2), FERRO)
	for e: float in [-1.0, 1.0]:
		for y: float in [1.12, 1.24, 1.36, 1.48]:      # le nervature basse, come sui vagoni veri
			for tr: Array in [[-3.45, 1.25], [0.0, 2.7], [3.42, 1.25]]:
				_b(o, Vector3(e * (_fianco(y) + 0.012), y, tr[0]), Vector3(0.035, 0.035, tr[1]), _k(lam, 1.35))
		_pan(o, e, 0.0, 8.15, 1.62, 1.76, 0.010, ROSSO)
		_pan(o, e, 0.0, 8.15, 1.79, 1.83, 0.010, OTTONE)
		# finestrini
		var fin := [-3.42, -0.92, 0.0, 0.92, 3.42]
		for i in fin.size():
			var z: float = fin[i]
			_pan(o, e, z, 0.90, 1.90, 2.72, 0.022, FERRO)
			_pan(o, e, z, 0.78, 1.97, 2.65, 0.036, CALDA if _h(i, e + (9.0 if testa else 2.0)) < 0.86 else VETRO)
			_pan(o, e, z, 0.78, 2.44, 2.465, 0.056, FERRO)      # il battente
			if i in [1, 3] or (i == 4 and e > 0):
				_passeggero(o, e, z + 0.14 * (1.0 if i == 1 else -1.0), 2.36)
			if i == 2:
				_passeggero(o, e, z - 0.18, 2.34)
				_passeggero(o, e, z + 0.20, 2.27, 0.8)
		for z: float in [-2.12, 2.12]:      # le porte a due ante
			_pan(o, e, z, 1.32, 0.92, 2.80, 0.018, FERRO)
			for s: float in [-0.31, 0.31]:
				_pan(o, e, z + s, 0.58, 0.96, 2.76, 0.034, _k(crema, 0.80))
				_pan(o, e, z + s, 0.40, 1.66, 2.62, 0.046, NERO)
				_pan(o, e, z + s, 0.34, 1.71, 2.57, 0.054, CALDA)
				_b(o, Vector3(e * (_fianco(1.4) + 0.06), 1.42, z + s * 0.32), Vector3(0.05, 0.34, 0.035), OSSO)
			_passeggero(o, e, z + 0.30, 2.33, 0.92)
			_pan(o, e, z, 0.025, 0.96, 2.76, 0.048, NERO)
			_b(o, Vector3(e * 1.28, 0.80, z), Vector3(0.22, 0.05, 1.25), OTTONE * 0.8)
			_b(o, Vector3(e * 1.23, 2.86, z), Vector3(0.08, 0.05, 0.34), Color(0.95, 0.42, 0.10, 0.3))
		for k in 9:      # la ruggine cola dal tetto e sale dal telaio
			var z := -3.8 + k * 0.95 + _h(k, e) * 0.3
			_pan(o, e, z, 0.06 + 0.10 * _h(k, 2.0), 0.90, 1.0 + 0.45 * _h(k, 5.0 + e), 0.014, RUGGINE)
			if k % 2 == 0:
				_pan(o, e, z, 0.07, 2.62 - 0.5 * _h(k, 8.0), 2.86, 0.012, RUGGINE * 0.75)
	# sopra: condizionatori con le griglie, canaline, sfiati (dall'alto si vede solo questo)
	for z: float in ([-2.3, 0.4] if testa else [-2.4, 2.4]):
		_b(o, Vector3(0, 3.22, z), Vector3(1.25, 0.26, 1.75), _k(tetto, 1.25))
		_b(o, Vector3(0, 3.36, z), Vector3(1.05, 0.03, 1.55), NERO)
		for i in 9:
			_b(o, Vector3(0, 3.385, z - 0.66 + i * 0.165), Vector3(1.05, 0.035, 0.07), _k(tetto, 1.5), Vector3(0.5, 0, 0))
	for x: float in [-0.80, 0.80]:
		_b(o, Vector3(x, 3.09, 0), Vector3(0.07, 0.07, 8.0), FERRO)
		for i in 5:
			_b(o, Vector3(x, 3.09, -3.6 + i * 1.8), Vector3(0.14, 0.12, 0.10), RUGGINE)
	for z: float in ([-3.7, -0.9] if testa else [-0.7, 0.0, 0.7]):
		o.cyl(Transform3D(Basis.IDENTITY, Vector3(0.0, 3.08, z)), 0.16, 0.14, 0.18, 9, FERRO, 0.03)
		o.cyl(Transform3D(Basis.IDENTITY, Vector3(0.0, 3.26, z)), 0.22, 0.10, 0.06, 9, _k(tetto, 1.4), 0.03)
	# sotto: carrelli con le ruote bordate, molle, casse e serbatoi
	for zc: float in [-2.65, 2.65]:
		for e: float in [-1.0, 1.0]:
			for z: float in [-0.62, 0.62]:
				var t := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(e * 0.82, 0.42, zc + z))
				_tornio(o, t, [[-0.10, 0.0], [-0.10, 0.12], [-0.03, 0.30], [-0.08, 0.42], [0.08, 0.42]] if e > 0 else [[0.10, 0.0], [0.10, 0.12], [0.03, 0.30], [0.08, 0.42], [-0.08, 0.42]], 16, func(i, j): return RUGGINE if i == 2 and j % 4 == 0 else (Color(0.27, 0.27, 0.28) if i == 3 else FERRO))
				o.cyl(Transform3D(Basis.IDENTITY, Vector3(e * 1.02, 0.46, zc + z * 0.45)), 0.09, 0.09, 0.30, 8, RUGGINE, 0.1)
				_b(o, Vector3(e * 1.04, 0.44, zc + z), Vector3(0.12, 0.24, 0.28), FERRO)
			_b(o, Vector3(e * 1.04, 0.62, zc), Vector3(0.11, 0.16, 1.75), _k(FERRO, 1.3))
			_b(o, Vector3(e * 1.04, 0.36, zc), Vector3(0.10, 0.10, 0.62), FERRO)
		_b(o, Vector3(0, 0.55, zc), Vector3(1.7, 0.24, 0.5), NERO)
	for e: float in [-1.0, 1.0]:
		_b(o, Vector3(e * 0.78, 0.56, -0.62), Vector3(0.46, 0.46, 1.0), _k(FERRO, 0.9))
		for i in 4:
			_b(o, Vector3(e * 1.015, 0.42 + i * 0.09, -0.62), Vector3(0.02, 0.035, 0.85), NERO)
		o.cyl(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(e * 0.80, 0.56, 0.18)), 0.20, 0.20, 0.95, 10, RUGGINE * 0.9, 0.05)
	# il soffietto fra un vagone e l'altro
	for i in 4:
		_b(o, Vector3(0, 1.85, -4.16 - i * 0.075), Vector3(1.55 - 0.12 * (i % 2), 2.0 - 0.12 * (i % 2), 0.05), GOMMA if i % 2 else NERO * 1.6)
	_b(o, Vector3(0, 1.95, -4.13), Vector3(2.3, 2.05, 0.03), _k(lam, 0.7))
	if not testa:
		for i in 4:
			_b(o, Vector3(0, 1.85, 4.10 + i * 0.075), Vector3(1.55 - 0.12 * (i % 2), 2.0 - 0.12 * (i % 2), 0.05), GOMMA if i % 2 else NERO * 1.6)
		_b(o, Vector3(0, 1.95, 4.07), Vector3(2.3, 2.05, 0.03), _k(lam, 0.7))
		return
	# il muso: sezioni della cassa che si stringono e si inclinano
	var naso := [[4.05, 1.0, 0.0], [4.45, 0.985, 0.10], [4.78, 0.93, 0.42], [4.98, 0.84, 0.95]]      # [z in basso, stretta, quanto arretra in alto]
	var pt := func(n: Array, k: int, e: float) -> Vector3:
		var y: float = FIANCO[k][0]
		var su := clampf((y - 1.75) / 1.35, 0.0, 1.0)
		return Vector3(e * float(FIANCO[k][1]) * float(n[1]), y - su * 0.10 * float(n[2]), float(n[0]) - su * float(n[2]) * 0.62)
	for i in naso.size() - 1:
		for k in FIANCO.size() - 1:
			for e: float in [-1.0, 1.0]:
				o.quad(pt.call(naso[i], k, e), pt.call(naso[i], k + 1, e), pt.call(naso[i + 1], k + 1, e), pt.call(naso[i + 1], k, e), _k(ROSSO if k < 4 else tetto, 0.95 - 0.10 * _h(i, k)))
	for k in FIANCO.size() - 1:
		o.quad(pt.call(naso[3], k, -1.0), pt.call(naso[3], k, 1.0), pt.call(naso[3], k + 1, 1.0), pt.call(naso[3], k + 1, -1.0), _k(ROSSO, 1.05) if k < 3 else (NERO if k == 3 else ROSSO * 0.7))
	var sg := Transform3D(Basis(Vector3.RIGHT, -0.40), Vector3(0, 2.32, 4.78))      # il parabrezza inclinato, due vetri
	for e: float in [-1.0, 1.0]:
		o.box(sg * Transform3D(Basis.IDENTITY, Vector3(e * 0.49, 0, 0.0)), Vector3(0.92, 0.80, 0.06), GOMMA, 0.0, 0)
		o.box(sg * Transform3D(Basis.IDENTITY, Vector3(e * 0.49, 0, 0.035)), Vector3(0.82, 0.70, 0.04), Color(0.30, 0.25, 0.15, 0.62), 0.0, 0)
		o.box(sg * Transform3D(Basis(Vector3.BACK, e * 0.5), Vector3(e * 0.42, -0.12, 0.08)), Vector3(0.03, 0.55, 0.03), FERRO, 0.0, 0)
		# fari tondi incassati, con la ghiera
		for f: Array in [[0.70, 1.42, 0.19, Color(1.0, 0.92, 0.70, 0.04)], [0.36, 1.36, 0.10, Color(0.95, 0.10, 0.07, 0.35)]]:
			var tf := Transform3D(Basis.IDENTITY, Vector3(e * f[0], f[1], 4.97))
			_tornio(o, tf, [[0.0, f[2] * 1.45], [0.10, f[2] * 1.35], [0.10, f[2] * 1.02], [0.03, f[2]]], 14, func(i, _j): return Color(0.40, 0.40, 0.39) if i < 2 else NERO)
			_tornio(o, tf, [[0.05, f[2]], [0.07, 0.0]], 14, func(_i, _j): return f[3])
		_b(o, Vector3(e * 0.78, 0.86, 5.05), Vector3(0.10, 0.10, 0.34), FERRO)      # respingenti
		_tornio(o, Transform3D(Basis.IDENTITY, Vector3(e * 0.78, 0.86, 5.18)), [[0.0, 0.0], [0.0, 0.20], [0.08, 0.19], [0.10, 0.0]], 12, func(_i, _j): return FERRO * 1.3)
		for i in 5:      # il cacciapietre
			_b(o, Vector3(e * (0.12 + i * 0.22), 0.42, 5.12 - i * 0.11), Vector3(0.10, 0.60, 0.07), OSSO * 0.8 if i % 2 else ROSSO, Vector3(0.22, 0, 0))
		_b(o, Vector3(e * 0.55, 0.68, 5.02), Vector3(1.05, 0.10, 0.10), FERRO, Vector3(0, e * 0.42, 0))
		_b(o, Vector3(e * 0.18, 3.17, 3.85), Vector3(0.10, 0.10, 0.62), OTTONE)      # la tromba
		_tornio(o, Transform3D(Basis.IDENTITY, Vector3(e * 0.18, 3.17, 4.15)), [[0.0, 0.05], [0.16, 0.13]], 10, func(_i, _j): return OTTONE)
	_b(o, Vector3(0, 1.10, 5.0), Vector3(1.9, 0.10, 0.05), OTTONE)
	_b(o, Vector3(0, 0.72, 5.18), Vector3(0.26, 0.24, 0.42), NERO)
	_b(o, Vector3(0, 2.88, 4.40), Vector3(1.10, 0.26, 0.40), NERO)
	var e80 := W3DEighties.new()
	e80._text(o, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 2.88, 4.615)), "1985", 0.030, Color(1.0, 0.55, 0.12, 0.12))
	e80.free()
	# il pantografo, alzato verso un filo che non c'e'
	for e: float in [-0.42, 0.42]:
		o.tubo([Vector3(e, 3.12, 2.55), Vector3(e * 0.8, 3.75, 1.75), Vector3(e, 4.35, 2.45)], [0.035, 0.03, 0.025], 6, FERRO, 0.0, true, 0.0)
	for q: Array in [[4.37, 2.45, 1.5], [3.75, 1.75, 0.72], [3.14, 2.55, 1.0]]:
		_b(o, Vector3(0, q[0], q[1]), Vector3(q[2], 0.05, 0.10), RUGGINE)


# ------------------------------------------------------------------ l'elicottero
static func _elicottero(o: W3DBuilder) -> void:
	var lam := Color(0.115, 0.135, 0.125)
	var st := [[3.05, -0.42, 0.05, 0.05, 2.0], [2.92, -0.40, 0.30, 0.26, 2.0], [2.6, -0.30, 0.60, 0.52, 2.1], [2.1, -0.14, 0.86, 0.80, 2.3], [1.5, 0.02, 1.02, 1.02, 2.6], [0.8, 0.08, 1.08, 1.10, 3.0], [0.0, 0.08, 1.08, 1.12, 3.0], [-0.9, 0.08, 1.06, 1.10, 3.0], [-1.7, 0.16, 0.92, 0.96, 2.6], [-2.5, 0.32, 0.62, 0.66, 2.2], [-3.3, 0.44, 0.40, 0.42], [-4.4, 0.54, 0.30, 0.32], [-5.5, 0.64, 0.23, 0.25], [-6.5, 0.74, 0.17, 0.19], [-7.1, 0.80, 0.10, 0.12]]
	var ang := [0.0, 0.3, 0.6, 0.9, 1.15, 1.4, 1.6, 1.85, 2.15, 2.5, 2.8, PI]
	_guscio(o, st, ang, func(z: float, a: float) -> Color:
		if a > 1.4 and a < 1.6:
			return _k(OSSO, 0.66)
		return _k(lam, 0.82 + 0.24 * _h(floorf(z * 1.7), floorf(a * 4.0))))
	for e: float in [-1.0, 1.0]:      # la bolla: vetri grandi col telaio, e la luce verde degli strumenti
		for v: Array in [[2.55, 1.35, 0.07, 0.78], [2.40, 1.28, 0.86, 1.30], [2.72, 1.98, 1.72, 2.30], [1.12, 0.34, 0.80, 1.40]]:
			_toppa(o, st, v[0] + 0.06, v[1] - 0.06, e * (v[2] - 0.05), e * (v[3] + 0.05), 0.022, NERO, 4, 4)
			_toppa(o, st, v[0], v[1], e * v[2], e * v[3], 0.042, Color(0.14, 0.26, 0.22, 0.60), 4, 4)
			_toppa(o, st, v[0] - 0.12, v[0] - 0.24, e * v[2], e * v[3], 0.052, Color(0.36, 0.46, 0.44, 0.60), 1, 4)      # un riflesso
		_toppa(o, st, 0.22, -1.12, e * 0.70, e * 2.25, 0.020, NERO, 3, 6)      # il portellone scorrevole
		_toppa(o, st, 0.16, -1.06, e * 0.74, e * 2.21, 0.036, _k(lam, 1.18), 3, 6)
		_toppa(o, st, 0.02, -0.92, e * 0.88, e * 1.36, 0.048, NERO, 2, 3)
		_toppa(o, st, -0.04, -0.86, e * 0.92, e * 1.32, 0.056, Color(0.55, 0.30, 0.12, 0.60), 2, 3)
		_b(o, Vector3(e * 1.14, -0.10, -0.90), Vector3(0.05, 0.05, 0.26), OSSO)
		_b(o, Vector3(e * 1.13, 0.72, -0.8), Vector3(0.05, 0.05, 2.3), FERRO)
		# pattini curvi con le traverse e il predellino
		o.tubo([Vector3(e * 1.28, -1.28, 2.30), Vector3(e * 1.28, -1.58, 1.95), Vector3(e * 1.28, -1.64, 1.4), Vector3(e * 1.28, -1.64, -1.7)], [0.045, 0.06, 0.06, 0.055], 8, FERRO * 1.2, 0.0, true, 0.0)
		for z: float in [1.05, -1.05]:
			o.tubo([Vector3(0, -0.98, z), Vector3(e * 0.70, -1.08, z), Vector3(e * 1.12, -1.32, z), Vector3(e * 1.28, -1.62, z)], [0.055, 0.055, 0.05, 0.045], 7, FERRO, 0.0, false, 0.0)
		_b(o, Vector3(e * 1.16, -1.20, 0.0), Vector3(0.26, 0.04, 1.5), FERRO)
		# presa d'aria e scarico
		_b(o, Vector3(e * 0.50, 1.52, 0.42), Vector3(0.44, 0.40, 0.08), NERO)
		for i in 4:
			_b(o, Vector3(e * 0.50, 1.38 + i * 0.09, 0.47), Vector3(0.42, 0.025, 0.05), FERRO * 1.5)
		_tornio(o, Transform3D(Basis(Vector3.UP, PI - e * 0.35), Vector3(e * 0.42, 1.42, -1.85)), [[-0.2, 0.15], [0.35, 0.19], [0.36, 0.15], [0.1, 0.12]], 10, func(i, _j): return RUGGINE if i < 2 else NERO)
		_ala(o, [[Vector3(e * 0.15, 0.62, -5.0), 0.75, 0.05], [Vector3(e * 1.35, 0.66, -5.15), 0.52, 0.03]], Vector3.UP, func(_i, j): return lam if j < 4 else OSSO * 0.6)
		_ala(o, [[Vector3(e * 1.35, 0.30, -5.05), 0.60, 0.03], [Vector3(e * 1.35, 1.05, -5.25), 0.48, 0.03]], Vector3(e, 0, 0), func(_i, _j): return OSSO * 0.66)
		# cannoncini di faro sul muso
		_tornio(o, Transform3D(Basis(Vector3.RIGHT, 0.30), Vector3(e * 0.34, -0.98, 2.05)), [[-0.18, 0.10], [0.16, 0.15], [0.12, 0.13], [0.10, 0.0]], 10, func(i, _j): return FERRO if i < 2 else Color(1.0, 0.95, 0.82, 0.05))
	# il cofano della turbina e il pilone del rotore
	_guscio(o, [[0.55, 1.36, 0.30, 0.20, 3.0], [0.30, 1.42, 0.72, 0.42, 3.0], [-0.6, 1.42, 0.76, 0.46, 3.0], [-1.6, 1.32, 0.60, 0.36, 2.6], [-2.6, 1.0, 0.28, 0.20, 2.0]], [0.0, 0.4, 0.8, 1.2, 1.6, 2.0, PI], func(z, a): return _k(lam, 0.75 + 0.25 * _h(z, a)))
	for i in 5:
		_b(o, Vector3(0, 1.885, -0.95 + i * 0.13), Vector3(0.80, 0.03, 0.05), NERO)
	_tornio(o, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 1.75, -0.15)), [[0.0, 0.26], [0.18, 0.15], [0.75, 0.09]], 10, func(_i, _j): return FERRO * 1.2)
	# coda: albero di trasmissione, deriva a freccia, rotorino
	_b(o, Vector3(0, 0.98, -4.4), Vector3(0.09, 0.09, 3.7), FERRO, Vector3(0.09, 0, 0))
	_ala(o, [[Vector3(0, 0.70, -6.15), 1.15, 0.07], [Vector3(0, 1.45, -6.85), 0.85, 0.06], [Vector3(0, 2.35, -7.45), 0.55, 0.04]], Vector3.RIGHT, func(i, _j): return lam if i == 0 else OSSO * 0.60)
	_ala(o, [[Vector3(0, 0.72, -6.3), 0.85, 0.05], [Vector3(0, 0.02, -6.75), 0.45, 0.03]], Vector3.RIGHT, func(_i, _j): return lam)
	o.tubo([Vector3(0, 0.10, -6.95), Vector3(0, -0.22, -7.25)], [0.03, 0.03], 5, FERRO, 0.0, true, 0.0)
	_b(o, Vector3(0.20, 1.55, -7.18), Vector3(0.30, 0.14, 0.14), FERRO)
	for k in 4:
		var q := Basis(Vector3.RIGHT, k * PI * 0.5 + 0.4)
		o.box(Transform3D(q * Basis(Vector3.UP, 0.22), Vector3(0.36, 1.55, -7.18) + q * Vector3(0, 0.46, 0)), Vector3(0.03, 0.78, 0.12), OSSO * 0.8 if k % 2 else NERO, 0.0, 0)
	# il faro cercatore nella sua gabbia, le antenne, le luci
	_tornio(o, Transform3D(Basis(Vector3.RIGHT, 0.95), Vector3(0, -1.28, 1.45)), [[-0.26, 0.0], [-0.24, 0.16], [0.0, 0.27], [0.20, 0.29], [0.20, 0.25], [0.12, 0.23]], 14, func(i, _j): return FERRO * 1.3 if i < 4 else NERO)
	_tornio(o, Transform3D(Basis(Vector3.RIGHT, 0.95), Vector3(0, -1.28, 1.45)), [[0.13, 0.23], [0.15, 0.0]], 14, func(_i, _j): return Color(0.95, 0.98, 1.0, 0.03))
	o.tubo([Vector3(0, 0.95, 1.55), Vector3(0, 1.55, 1.35)], [0.02, 0.012], 4, FERRO, 0.0, true, 0.0)
	_b(o, Vector3(0, 1.10, -3.2), Vector3(0.14, 0.12, 0.18), Color(0.95, 0.10, 0.07, 0.12))
	_b(o, Vector3(0, 2.42, -7.75), Vector3(0.09, 0.10, 0.16), Color(0.95, 0.10, 0.07, 0.12))


static func _rotore(o: W3DBuilder) -> void:
	_tornio(o, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO), [[-0.16, 0.14], [-0.10, 0.30], [0.05, 0.30], [0.16, 0.10], [0.18, 0.0]], 12, func(i, _j): return FERRO * (1.0 + 0.3 * (i % 2)))
	for k in 4:
		var q := Basis(Vector3.UP, k * PI * 0.5)
		o.box(Transform3D(q, q * Vector3(0, 0.02, 0.48)), Vector3(0.14, 0.10, 0.70), RUGGINE, 0.0, 0)
		o.tubo([q * Vector3(0.12, -0.16, 0.24), q * Vector3(0.14, 0.0, 0.72)], [0.02, 0.02], 4, OSSO, 0.0, false, 0.0)
		var prima := [Vector3(-0.13, 0.03, 0.75), Vector3(0.17, -0.01, 0.75)]
		for i in 7:      # la pala si piega sotto il suo peso e ha la punta chiara
			var r := 0.75 + (i + 1) * 0.58
			var giu := -0.022 * pow((i + 1) * 0.62, 1.7)
			var ora := [Vector3(-0.13, 0.03 + giu, r), Vector3(0.17, -0.01 + giu, r)]
			var col := OSSO * 0.9 if i == 6 else (ROSSO if i == 5 else NERO * 1.4)
			col.a = 1.0
			for s: float in [0.0, -0.045]:
				var g := Vector3(0, s, 0)
				o.quad(q * (prima[0] + g), q * (prima[1] + g), q * (ora[1] + g), q * (ora[0] + g), col)
			for b in 2:
				o.quad(q * prima[b], q * ora[b], q * (ora[b] + Vector3(0, -0.045, 0)), q * (prima[b] + Vector3(0, -0.045, 0)), col)
			prima = ora


# ------------------------------------------------------------------ il viandante
const CARNE := Color(0.155, 0.125, 0.12)
const PELLE := Color(0.215, 0.185, 0.165)


## alto come un campanile: costole aperte, e dentro la gabbia la campana di un paese che non c'e' piu'
static func _viandante(o: W3DBuilder) -> void:
	o.rn.seed = 5
	var osso := Color(0.37, 0.335, 0.27)
	var schiena := func(z: float) -> Vector3:      # la linea della spina, dal bacino al collo
		return Vector3(0, 1.10 + 0.45 * cos(z * 0.42 - 0.35) + 0.12 * sin(z * 1.7), z)
	# il dorso: pelle tesa solo sopra, strappata ai bordi; sotto si vede dentro
	for i in 22:
		var z0 := -3.0 + i * 0.27
		var z1 := z0 + 0.27
		for e: float in [-1.0, 1.0]:
			var giri := 6
			var fin := 1.25 + 0.75 * _h(i / 2, e * 2.0)
			for j in giri:
				var a0 := fin * j / giri
				var a1 := fin * (j + 1) / giri
				var p := func(z: float, a: float) -> Vector3:
					var g := 0.62 + 0.50 * sin(clampf((z + 3.1) / 6.0, 0.0, 1.0) * PI) + 0.05 * absf(sin(z * 4.6))
					return (schiena.call(z) as Vector3) + Vector3(e * sin(a) * g, (cos(a) - 1.0) * g * 1.15 - 0.10, 0)
				o.quad(p.call(z0, a0), p.call(z0, a1), p.call(z1, a1), p.call(z1, a0), _k(PELLE, 0.78 + 0.30 * _h(i, j + e) - 0.05 * j))
	# costole, ognuna storta a modo suo; qualcuna spezzata
	for i in 10:
		var z := -2.0 + i * 0.44
		for e: float in [-1.0, 1.0]:
			var rotta := _h(i, e * 7.0) < 0.16
			var g := 0.70 + 0.62 * sin(clampf((z + 3.1) / 6.0, 0.0, 1.0) * PI)
			var pts := []
			var rr := []
			for k in (5 if rotta else 9):
				var a := 0.15 + k * 0.325
				pts.append((schiena.call(z) as Vector3) + Vector3(e * sin(a) * g * 1.06, (cos(a) - 1.0) * g * 1.12, 0.16 * k * 0.35 + 0.04 * sin(k * 2.0 + i)))
				rr.append(0.085 - k * 0.0055 if k < (4 if rotta else 8) else 0.02)
			o.tubo(pts, rr, 6, osso, 0.10, true)
	o.tubo([Vector3(0, -0.92, -1.2), Vector3(0, -1.10, 0.2), Vector3(0, -0.92, 1.6), Vector3(0, -0.4, 2.5)], [0.08, 0.15, 0.16, 0.10], 6, osso, 0.12)      # lo sterno
	# vertebre con la spina
	for i in 17:
		var z := -3.3 + i * 0.36
		var p: Vector3 = schiena.call(z)
		o.palla(p, Vector3(0.20, 0.17, 0.15), osso, 7, 4, 0.10)
		var alta := 0.35 + 0.55 * absf(sin(i * 0.42 + 0.3))
		o.tubo([p + Vector3(0, 0.08, 0), p + Vector3(0.03 * sin(i), alta * 0.6, -0.12), p + Vector3(0.05 * sin(i * 2.0), alta, -0.34)], [0.085, 0.055, 0.0], 5, osso, 0.12)
		for e: float in [-1.0, 1.0]:
			o.tubo([p, p + Vector3(e * 0.34, 0.06, -0.05)], [0.06, 0.015], 4, osso, 0.1)
	# spalle e bacino: masse di carne tirata coi tendini
	for z: float in [1.43, -1.43]:
		for e: float in [-1.0, 1.0]:
			o.blob(Vector3(e * 0.98, 0.62, z), Vector3(0.52, 0.60, 0.62), CARNE, 11, 7, 0.10, 0.05)
			for k in 4:
				o.tubo([schiena.call(z + (k - 1.5) * 0.42), Vector3(e * 0.72, 1.05 + 0.05 * k, z + (k - 1.5) * 0.24), Vector3(e * 1.12, 0.45, z + (k - 1.5) * 0.12)], [0.05, 0.085, 0.05], 5, PELLE, 0.14)
	# il collo: vertebre, gola, tendini
	var collo := [Vector3(0, 1.15, 2.55), Vector3(0, 1.22, 3.25), Vector3(0.05, 1.02, 3.95), Vector3(0.02, 0.62, 4.55), Vector3(0, 0.22, 4.95)]
	o.tubo(collo, [0.40, 0.31, 0.25, 0.22, 0.20], 9, CARNE, 0.10)
	for i in 9:
		var k := i / 8.0 * 3.999
		var p := (collo[int(k)] as Vector3).lerp(collo[int(k) + 1], fposmod(k, 1.0)) + Vector3(0, 0.24 - i * 0.012, 0)
		o.palla(p, Vector3(0.13, 0.12, 0.14), osso, 6, 4, 0.1)
		o.tubo([p, p + Vector3(0, 0.34 - i * 0.02, -0.16)], [0.06, 0.0], 5, osso, 0.1)
	for e: float in [-1.0, 1.0]:
		o.tubo([Vector3(e * 0.42, 0.72, 2.3), Vector3(e * 0.34, 0.66, 3.3), Vector3(e * 0.22, 0.30, 4.3), Vector3(e * 0.16, -0.02, 4.9)], [0.07, 0.05, 0.045, 0.05], 5, PELLE, 0.12)


## la campana col batacchio, appesa a una catena dentro la gabbia. L'origine e' il gancio
static func _campana_viandante(o: W3DBuilder) -> void:
	var tc := Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, 0.10), Vector3(0, -0.58, 0))
	_tornio(o, tc, [[0.0, 0.0], [0.02, 0.20], [0.12, 0.31], [0.55, 0.37], [0.88, 0.50], [1.02, 0.62], [1.06, 0.60], [0.95, 0.48]], 18, func(i, j): return _k(OTTONE, 1.25 if i in [2, 4] else (0.62 + 0.4 * _h(i, j))))
	_tornio(o, tc, [[0.80, 0.03], [1.10, 0.06], [1.22, 0.11], [1.30, 0.0]], 8, func(_i, _j): return FERRO)
	for i in 4:
		_b(o, Vector3(0, -0.50 + i * 0.13, 0), Vector3(0.05, 0.15, 0.10) if i % 2 else Vector3(0.10, 0.15, 0.05), RUGGINE)


## il teschio: lungo, di cervo, mascella aperta. L'origine e' la nuca
static func _testa_viandante(o: W3DBuilder) -> void:
	var osso := Color(0.37, 0.335, 0.27)
	var cr := [[2.15, -0.02, 0.05, 0.05], [2.05, 0.0, 0.13, 0.10], [1.75, 0.04, 0.16, 0.13], [1.35, 0.09, 0.17, 0.17], [1.0, 0.13, 0.21, 0.21], [0.72, 0.19, 0.31, 0.27], [0.42, 0.25, 0.36, 0.32], [0.12, 0.25, 0.32, 0.32], [-0.15, 0.20, 0.22, 0.24], [-0.28, 0.16, 0.08, 0.10]]
	_guscio(o, cr, [0.0, 0.35, 0.7, 1.05, 1.4, 1.8, 2.3, PI], func(z, a): return _k(osso, 0.86 + 0.28 * _h(z * 3.0, a) - (0.25 if a > 2.0 else 0.0)))
	for e: float in [-1.0, 1.0]:
		o.blob(Vector3(e * 0.27, 0.27, 0.62), Vector3(0.10, 0.12, 0.15), NERO * 0.5, 9, 6, 0.0, 0.0)      # l'orbita, e in fondo la brace
		o.blob(Vector3(e * 0.335, 0.27, 0.64), Vector3(0.045, 0.045, 0.05), Color(0.95, 0.50, 0.14, 0.12), 7, 5, 0.0, 0.0)
		o.tubo([Vector3(e * 0.33, 0.40, 0.30), Vector3(e * 0.38, 0.38, 0.62), Vector3(e * 0.28, 0.31, 0.92)], [0.05, 0.06, 0.03], 6, osso * 1.08, 0.05)      # l'arcata
		o.blob(Vector3(e * 0.07, 0.06, 2.02), Vector3(0.045, 0.06, 0.10), NERO * 0.6, 7, 5, 0.0, 0.0)
		o.tubo([Vector3(e * 0.24, 0.0, 0.10), Vector3(e * 0.23, -0.34, 0.35), Vector3(e * 0.14, -0.46, 1.2), Vector3(e * 0.05, -0.50, 1.85)], [0.07, 0.09, 0.06, 0.05], 6, osso * 0.92, 0.06)      # la mandibola
		for k in 8:      # denti
			var z := 0.85 + k * 0.145
			o.tubo([Vector3(e * (0.17 - k * 0.012), -0.04, z), Vector3(e * (0.165 - k * 0.012), -0.17 - 0.05 * _h(k, e), z + 0.02)], [0.030, 0.006], 4, OSSO * 1.1, 0.0)
			o.tubo([Vector3(e * (0.17 - k * 0.013), -0.42, z), Vector3(e * (0.165 - k * 0.013), -0.31, z)], [0.028, 0.006], 4, OSSO, 0.0)
		# corna come rami secchi
		var ramo := [Vector3(e * 0.18, 0.48, 0.10), Vector3(e * 0.50, 1.00, -0.25), Vector3(e * 0.95, 1.50, -0.20), Vector3(e * 1.25, 2.10, 0.15), Vector3(e * 1.20, 2.65, 0.55)]
		o.tubo(ramo, [0.10, 0.085, 0.065, 0.045, 0.0], 6, osso * 0.80, 0.12)
		for r: Array in [[1, Vector3(e * 0.10, 0.62, 0.50)], [2, Vector3(e * 0.55, 0.50, -0.30)], [2, Vector3(-e * 0.05, 0.60, 0.45)], [3, Vector3(e * 0.42, 0.42, -0.20)], [3, Vector3(-e * 0.30, 0.55, 0.05)]]:
			var b: Vector3 = ramo[r[0]]
			o.tubo([b, b + (r[1] as Vector3) * 0.55 + Vector3(0, 0.02, 0.05), b + r[1]], [0.055, 0.035, 0.0], 5, osso * 0.80, 0.12)
	for i in o.c.size():
		if o.c[i].a > 0.7:
			o.c[i].a = 1.0


static func _coda_viandante(o: W3DBuilder) -> void:
	o.rn.seed = 6
	o.tubo([Vector3(0, 0.05, 0.25), Vector3(0.05, -0.40, -1.0), Vector3(-0.08, -1.20, -1.9), Vector3(0.05, -2.20, -2.4), Vector3(0, -3.15, -2.5)], [0.24, 0.17, 0.11, 0.07, 0.0], 7, CARNE, 0.14)


## un brandello di pelle: [aggancio sul corpo, lunghezza]
static func brandello(i: int) -> Array:
	var e := 1.0 if i % 2 else -1.0
	return [Vector3(e * (0.55 + 0.45 * _h(i, 3.0)), 0.30, -2.4 + i * 0.36), 0.7 + 1.5 * _h(i, 9.0)]


static func _brandello(o: W3DBuilder, i: int) -> void:
	var lung: float = brandello(i)[1]
	var l := 0.09 + 0.12 * _h(i, 5.0)
	var p := Vector3.ZERO
	for k in 4:
		var q := Vector3(0.05 * sin(k + i), -lung * (k + 1) / 4.0, 0.07 * sin(k * 1.7 + i))
		var l1 := l * (1.0 - k * 0.24)
		o.quad(p + Vector3(0, 0, -l1), p + Vector3(0, 0, l1), q + Vector3(0, 0, l1 * 0.74), q + Vector3(0, 0, -l1 * 0.74), _k(CARNE if i % 3 else ROSSO * 0.6, 0.9 - 0.1 * k))
		p = q


## un tratto di corda lungo un metro (in gioco si allunga fra i due capi) e la croce che ci pende
static func _corda_viandante(o: W3DBuilder) -> void:
	o.tubo([Vector3.ZERO, Vector3(0, 0.5, 0), Vector3(0, 1.0, 0)], [0.028, 0.028, 0.028], 5, Color(0.20, 0.155, 0.095), 0.1)


static func _croce_viandante(o: W3DBuilder) -> void:
	_b(o, Vector3(0, -0.32, 0), Vector3(0.07, 0.75, 0.07), RUGGINE)
	_b(o, Vector3(0, -0.20, 0), Vector3(0.42, 0.07, 0.07), RUGGINE)


## le zampe: lunghe un metro lungo Y, in gioco si allungano fra le giunture (la larghezza resta)
static func _coscia(o: W3DBuilder) -> void:
	o.rn.seed = 7
	o.tubo([Vector3(0, -0.03, 0), Vector3(0, 0.06, 0), Vector3(0.03, 0.20, 0.02), Vector3(0.02, 0.42, 0), Vector3(0, 0.66, 0), Vector3(0, 0.86, 0), Vector3(0, 0.96, 0), Vector3(0, 1.02, 0)], [0.26, 0.46, 0.44, 0.29, 0.18, 0.16, 0.23, 0.16], 10, CARNE, 0.08)
	for k in 5:      # muscoli e tendini a fasci
		var a := TAU * k / 5.0 + 0.3
		var d := Vector3(cos(a), 0, sin(a))
		o.tubo([d * 0.34 + Vector3(0, 0.02, 0), d * 0.44 + Vector3(0, 0.20, 0), d * 0.25 + Vector3(0, 0.50, 0), d * 0.17 + Vector3(0, 0.93, 0)], [0.05, 0.10, 0.055, 0.035], 5, PELLE, 0.12)
	o.tubo([Vector3(0, 0.88, 0.10), Vector3(0, 0.99, 0.34), Vector3(0, 1.05, 0.62)], [0.15, 0.10, 0.0], 6, Color(0.37, 0.335, 0.27), 0.1)      # lo sperone del ginocchio


static func _stinco(o: W3DBuilder) -> void:
	o.rn.seed = 9
	o.tubo([Vector3(0, -0.03, 0), Vector3(0, 0.05, 0), Vector3(0, 0.16, 0.02), Vector3(0, 0.45, 0), Vector3(0, 0.80, 0), Vector3(0, 0.95, 0), Vector3(0, 1.0, 0)], [0.17, 0.25, 0.19, 0.115, 0.085, 0.14, 0.12], 9, CARNE, 0.08)
	for k in 3:
		var a := TAU * k / 3.0 + 0.8
		var d := Vector3(cos(a), 0, sin(a))
		o.tubo([d * 0.17 + Vector3(0, 0.03, 0), d * 0.16 + Vector3(0, 0.25, 0), d * 0.09 + Vector3(0, 0.62, 0), d * 0.10 + Vector3(0, 0.95, 0)], [0.05, 0.055, 0.035, 0.03], 5, PELLE, 0.1)
	o.tubo([Vector3(0.05, 0.10, 0.12), Vector3(0.03, 0.40, 0.13), Vector3(0, 0.78, 0.09)], [0.05, 0.07, 0.03], 5, Color(0.37, 0.335, 0.27), 0.1)      # l'osso scoperto


## la zampa: tre dita lunghe davanti e una dietro, con le unghie nella terra
static func _piede(o: W3DBuilder) -> void:
	o.rn.seed = 3
	var osso := Color(0.37, 0.335, 0.27)
	o.blob(Vector3(0, 0.34, 0), Vector3(0.20, 0.22, 0.22), CARNE, 9, 6, 0.08, 0.05)
	for d: Array in [[0.0, 1.35], [0.62, 1.15], [-0.62, 1.15], [PI, 0.80]]:
		var v := Vector3(sin(d[0]), 0, cos(d[0]))
		var l: float = d[1]
		o.tubo([Vector3(0, 0.32, 0), v * l * 0.35 + Vector3(0, 0.42, 0), v * l * 0.68 + Vector3(0, 0.20, 0), v * l * 0.80 + Vector3(0, 0.12, 0)], [0.12, 0.105, 0.09, 0.07], 7, CARNE, 0.10)
		o.palla(v * l * 0.36 + Vector3(0, 0.46, 0), Vector3(0.10, 0.09, 0.10), PELLE, 6, 4, 0.1)
		o.tubo([v * l * 0.74 + Vector3(0, 0.16, 0), v * l * 0.95 + Vector3(0, 0.13, 0), v * l * 1.12 + Vector3(0, -0.08, 0)], [0.075, 0.055, 0.0], 5, osso, 0.05)


# ------------------------------------------------------------------ il cavallo da giostra
static func _cavallo(o: W3DBuilder) -> void:
	o.rn.seed = 4
	var pelo := Color(0.42, 0.395, 0.36)
	var scuro := Color(0.10, 0.065, 0.06)
	o.tubo([Vector3(0, 1.30, -0.82), Vector3(0, 1.34, -0.62), Vector3(0, 1.27, -0.20), Vector3(0, 1.28, 0.22), Vector3(0, 1.36, 0.50), Vector3(0, 1.42, 0.66)], [0.12, 0.29, 0.275, 0.29, 0.27, 0.16], 11, pelo, 0.03)
	o.tubo([Vector3(0, 1.40, 0.46), Vector3(0, 1.68, 0.68), Vector3(0, 1.95, 0.80), Vector3(0, 2.10, 0.84)], [0.25, 0.185, 0.14, 0.13], 9, pelo, 0.03)
	o.tubo([Vector3(0, 2.12, 0.74), Vector3(0, 2.10, 0.92), Vector3(0, 1.96, 1.10), Vector3(0, 1.82, 1.25), Vector3(0, 1.77, 1.31)], [0.10, 0.145, 0.105, 0.085, 0.05], 9, pelo, 0.02)
	o.tubo([Vector3(0, 1.93, 0.96), Vector3(0, 1.74, 1.10), Vector3(0, 1.64, 1.20)], [0.07, 0.055, 0.03], 7, _k(pelo, 0.9), 0.02)      # la mascella, aperta
	_b(o, Vector3(0, 1.745, 1.19), Vector3(0.09, 0.05, 0.12), Color(0.24, 0.05, 0.05), Vector3(0.75, 0, 0))
	for e: float in [-1.0, 1.0]:
		o.tubo([Vector3(e * 0.07, 2.17, 0.78), Vector3(e * 0.10, 2.36, 0.77)], [0.05, 0.0], 5, pelo, 0.0)
		o.blob(Vector3(e * 0.115, 2.06, 0.97), Vector3(0.028, 0.04, 0.04), NERO * 0.4, 7, 5, 0.0, 0.0)
		for k in 4:
			_b(o, Vector3(e * 0.04, 1.80 - k * 0.012, 1.15 + k * 0.03), Vector3(0.03, 0.05, 0.022), OSSO * 1.1)
		# zampe al galoppo, coi garretti e gli zoccoli
		var av := 0.16 if e > 0 else 0.0
		o.tubo([Vector3(e * 0.17, 1.26, 0.46), Vector3(e * 0.18, 1.06, 0.68 + av), Vector3(e * 0.17, 0.88, 0.86 + av), Vector3(e * 0.16, 0.68, 0.76 + av), Vector3(e * 0.16, 0.54, 0.62 + av)], [0.13, 0.095, 0.065, 0.045, 0.05], 7, pelo, 0.03)
		o.tubo([Vector3(e * 0.16, 0.55, 0.63 + av), Vector3(e * 0.16, 0.45, 0.55 + av)], [0.055, 0.075], 7, scuro, 0.0)
		o.tubo([Vector3(e * 0.17, 1.26, -0.58), Vector3(e * 0.19, 1.02, -0.72 - av), Vector3(e * 0.17, 0.86, -0.92 - av), Vector3(e * 0.16, 0.66, -1.04 - av), Vector3(e * 0.16, 0.52, -1.20 - av)], [0.17, 0.115, 0.06, 0.045, 0.05], 7, pelo, 0.03)
		o.tubo([Vector3(e * 0.16, 0.53, -1.19 - av), Vector3(e * 0.16, 0.43, -1.27 - av)], [0.055, 0.075], 7, scuro, 0.0)
		# briglia e staffa
		o.tubo([Vector3(e * 0.09, 1.84, 1.17), Vector3(e * 0.17, 1.86, 0.85), Vector3(e * 0.22, 1.64, 0.42), Vector3(e * 0.12, 1.60, 0.10)], [0.014, 0.014, 0.014, 0.014], 4, OTTONE, 0.0)
		o.tubo([Vector3(e * 0.28, 1.36, 0.02), Vector3(e * 0.31, 1.02, 0.06)], [0.018, 0.018], 4, scuro, 0.0)
		_b(o, Vector3(e * 0.31, 0.98, 0.06), Vector3(0.05, 0.03, 0.16), OTTONE)
	for i in 8:      # criniera a ciocche, coda
		var p := Vector3(0, 2.20 - i * 0.10, 0.74 - i * 0.045)
		o.tubo([p, p + Vector3(0.06 * sin(i * 2.0), 0.05, -0.12), p + Vector3(0.12 * sin(i * 2.0), -0.10, -0.24)], [0.06, 0.05, 0.0], 5, scuro, 0.1)
	for i in 5:
		o.tubo([Vector3(0, 1.38, -0.80), Vector3(0.05 * (i - 2), 1.28, -1.10), Vector3(0.08 * (i - 2), 0.92, -1.26 - 0.05 * (i % 2)), Vector3(0.05 * (i - 2), 0.66, -1.18)], [0.05, 0.065, 0.045, 0.0], 5, scuro, 0.1)
	# sella con la gualdrappa
	o.tubo([Vector3(0, 1.32, -0.34), Vector3(0, 1.31, 0.20)], [0.315, 0.315], 12, ROSSO, 0.0, false, 0.0)
	o.tubo([Vector3(0, 1.318, -0.37), Vector3(0, 1.316, -0.33)], [0.328, 0.328], 12, OTTONE, 0.0, false, 0.0)
	o.tubo([Vector3(0, 1.312, 0.19), Vector3(0, 1.310, 0.23)], [0.328, 0.328], 12, OTTONE, 0.0, false, 0.0)
	o.tubo([Vector3(0, 1.74, -0.36), Vector3(0, 1.62, -0.22), Vector3(0, 1.60, 0.02), Vector3(0, 1.74, 0.16)], [0.06, 0.13, 0.12, 0.04], 7, scuro, 0.03)
	for i in 14:      # il palo d'ottone attorcigliato
		o.tubo([Vector3(0, 0.30 + i * 0.245, 0), Vector3(0, 0.545 + i * 0.245, 0)], [0.050, 0.038], 7, _k(OTTONE, 1.2 if i % 2 else 0.85), 0.0, true, 0.6)
