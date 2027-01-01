class_name SorpreseCose
extends RefCounted
## Le cose moderne degli squarci, rifatte (30 dicembre): auto, camion, moto, distributore, satellite, televisore, porta, palazzo.
## Attrezzi e tinte in SorpreseForme; il fronte guarda +Z.

const F := preload("res://scripts/sorprese_forme.gd")
const LUCE := Color(1.0, 0.92, 0.70, 0.04)
const CODA := Color(0.95, 0.10, 0.07, 0.14)
const CEMENTO := Color(0.20, 0.20, 0.21)


static func fa(o: W3DBuilder, nome: String) -> bool:
	match nome:
		"auto0": _auto(o, 0, Color(0.27, 0.060, 0.050))
		"auto1": _auto(o, 1, Color(0.085, 0.13, 0.19))
		"auto2": _auto(o, 0, Color(0.30, 0.285, 0.235))
		"auto3": _auto(o, 2, Color(0.115, 0.165, 0.125))
		"camion": _camion(o)
		"moto": _moto(o)
		"moto_sola": _moto(o, false)
		"tettoia": _tettoia(o)
		"pompa": _pompa(o)
		"negozio": _negozio(o)
		"satellite": _satellite(o)
		"tele": _tele(o, true)
		"tele_spento": _tele(o, false)
		"porta": _porta(o)
		"anta": _anta(o)
		"palazzo": _palazzo(o, Vector3(8.4, 8.6, 6.4), 5, 7, 1985)
		"palazzina": _palazzo(o, Vector3(6.0, 6.2, 5.0), 3, 4, 77)
		_: return false
	return true


static func _q(o: W3DBuilder, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	o.quad(a, b, c, d, col)


## carrozzeria: sezioni lungo z [z, mezza larghezza, quota sotto, quota spalla, quota cima, mezza larghezza in cima]
static func _cassa(o: W3DBuilder, sez: Array, col: Color, sotto: Color) -> void:
	var giro := func(s: Array, e: float) -> Array:
		return [Vector3(0, s[2], s[0]), Vector3(e * float(s[1]) * 0.90, s[2], s[0]), Vector3(e * float(s[1]), lerpf(s[2], s[3], 0.35), s[0]), Vector3(e * float(s[1]) * 1.01, lerpf(s[2], s[3], 0.72), s[0]), Vector3(e * float(s[1]) * 0.965, s[3], s[0]), Vector3(e * float(s[5]), s[4], s[0]), Vector3(0, float(s[4]) + 0.012, s[0])]
	for i in sez.size() - 1:
		for e: float in [-1.0, 1.0]:
			var a: Array = giro.call(sez[i], e)
			var b: Array = giro.call(sez[i + 1], e)
			for j in a.size() - 1:
				_q(o, a[j], a[j + 1], b[j + 1], b[j], F._k(sotto if j < 2 else col, 0.90 + 0.13 * F._h(i, j)))
	for t: int in [0, sez.size() - 1]:
		for e: float in [-1.0, 1.0]:
			var a: Array = giro.call(sez[t], e)
			for j in a.size() - 1:
				o.tri(Vector3(0, lerpf(sez[t][2], sez[t][4], 0.5), sez[t][0]), a[j], a[j + 1], F._k(sotto if j < 2 else col, 0.9))


## un vetro col telaio: quattro angoli e quanto sporge
static func _vetro(o: W3DBuilder, a: Vector3, b: Vector3, c: Vector3, d: Vector3, fuori: Vector3, col := Color(0.05, 0.07, 0.085)) -> void:
	var m := (a + b + c + d) * 0.25
	_q(o, a + fuori * 0.006, b + fuori * 0.006, c + fuori * 0.006, d + fuori * 0.006, F.NERO)
	var k := 0.90
	var g := fuori * 0.016
	_q(o, m + (a - m) * k + g, m + (b - m) * k + g, m + (c - m) * k + g, m + (d - m) * k + g, col)
	_q(o, m + (a - m) * k * 0.55 + g * 1.3, m + (a - m) * k * 0.30 + g * 1.3, m + (c - m) * k * 0.55 + g * 1.3, m + (c - m) * k * 0.80 + g * 1.3, F._k(col, 1.9))


## 0 berlina, 1 familiare, 2 due volumi
static func _auto(o: W3DBuilder, tipo: int, col: Color) -> void:
	var l := 2.05 if tipo < 2 else 1.80
	var w := 0.86
	var gomma := Color(0.055, 0.055, 0.062)
	_cassa(o, [[l + 0.08, w * 0.90, 0.36, 0.60, 0.64, 0.70], [l, w * 0.97, 0.30, 0.68, 0.74, 0.74], [l - 0.55, w, 0.26, 0.76, 0.82, 0.76], [0.95, w, 0.25, 0.81, 0.89, 0.76], [0.0, w * 1.01, 0.25, 0.83, 0.90, 0.76], [-0.95, w, 0.25, 0.83, 0.90, 0.76], [-l + 0.5, w, 0.27, 0.80, 0.87, 0.76], [-l + 0.05, w * 0.97, 0.31, 0.76, 0.83, 0.74], [-l - 0.05, w * 0.91, 0.36, 0.68, 0.74, 0.70]], col, gomma)
	# abitacolo: montanti, tetto, vetri
	var cz0 := 0.92      # base del parabrezza
	var cz1 := 0.32
	var cz2: float = [-0.72, -1.55, -1.15][tipo]
	var cz3: float = [-1.28, -1.88, -1.62][tipo]
	var yb := 0.87
	var yt := 1.34
	var xb := 0.76
	var xt := 0.60
	for e: float in [-1.0, 1.0]:
		_q(o, Vector3(e * xb, yb, cz0), Vector3(e * xt, yt, cz1), Vector3(e * xt, yt, cz2), Vector3(e * xb, yb, cz3), F._k(col, 0.92))
		var n := Vector3(e, 0.34, 0).normalized()
		var tagli := [cz0 - 0.10, -0.10, cz3 + 0.10] if tipo != 1 else [cz0 - 0.10, -0.10, -1.0, cz3 + 0.08]
		for i in tagli.size() - 1:
			var za: float = tagli[i] - 0.04
			var zb: float = tagli[i + 1] + 0.04
			var ta := minf(za, cz1 - 0.02)
			var tb := maxf(zb, cz2 + 0.02)
			_vetro(o, Vector3(e * (xb - 0.02), yb + 0.05, za), Vector3(e * (xt + 0.015), yt - 0.05, ta), Vector3(e * (xt + 0.015), yt - 0.05, tb), Vector3(e * (xb - 0.02), yb + 0.05, zb), n)
			F._b(o, Vector3(e * (w * 1.005 + 0.012), 0.70, zb + 0.16), Vector3(0.025, 0.03, 0.15), F.OSSO * 0.8)      # maniglia
			F._b(o, Vector3(e * (w + 0.008), 0.56, zb - 0.03), Vector3(0.012, 0.50, 0.014), F.NERO)      # il taglio della portiera
		F._b(o, Vector3(e * (w * 1.01 + 0.012), 0.50, 0.0), Vector3(0.03, 0.06, 2.3), gomma)      # fascia paracolpi
		F._b(o, Vector3(e * 0.94, 0.94, 0.78), Vector3(0.18, 0.12, 0.08), F._k(col, 0.8))      # specchietto
		for z: float in [l - 0.72, -l + 0.70]:      # passaruota e ruote
			for i in 8:
				var a := PI * (i + 0.5) / 8.0
				F._b(o, Vector3(e * (w + 0.006), 0.30 + sin(a) * 0.375, z + cos(a) * 0.375), Vector3(0.05, 0.05, 0.17), F._k(col, 0.72), Vector3(-a + PI * 0.5, 0, 0))
			F._ruota(o, Vector3(e * (w - 0.08), 0.30, z), 0.31, 0.21, Color(0.29, 0.29, 0.30))
		# fari squadrati e fanali
		F._b(o, Vector3(e * 0.56, 0.60, l + 0.055), Vector3(0.36, 0.17, 0.07), F.NERO)
		F._b(o, Vector3(e * 0.53, 0.60, l + 0.085), Vector3(0.26, 0.12, 0.04), LUCE)
		F._b(o, Vector3(e * 0.75, 0.60, l + 0.045), Vector3(0.09, 0.13, 0.07), Color(0.80, 0.36, 0.06, 0.45))
		F._b(o, Vector3(e * 0.55, 0.62, -l - 0.055), Vector3(0.34, 0.15, 0.05), F.NERO)
		F._b(o, Vector3(e * 0.60, 0.62, -l - 0.075), Vector3(0.22, 0.10, 0.04), CODA)
		F._b(o, Vector3(e * 0.40, 0.62, -l - 0.075), Vector3(0.09, 0.10, 0.04), F.OSSO * 0.7)
	for i in 3:
		_q(o, Vector3(-xt, yt, lerpf(cz1, cz2, i / 3.0)), Vector3(xt, yt, lerpf(cz1, cz2, i / 3.0)), Vector3(xt, yt, lerpf(cz1, cz2, (i + 1) / 3.0)), Vector3(-xt, yt, lerpf(cz1, cz2, (i + 1) / 3.0)), F._k(col, 0.95 + 0.06 * i))
	_q(o, Vector3(-xb, yb, cz0), Vector3(xb, yb, cz0), Vector3(xt, yt, cz1), Vector3(-xt, yt, cz1), F._k(col, 0.9))
	_q(o, Vector3(-xb, yb, cz3), Vector3(xb, yb, cz3), Vector3(xt, yt, cz2), Vector3(-xt, yt, cz2), F._k(col, 0.9))
	_vetro(o, Vector3(-xb + 0.05, yb + 0.03, cz0 - 0.02), Vector3(-xt + 0.03, yt - 0.03, cz1 + 0.04), Vector3(xt - 0.03, yt - 0.03, cz1 + 0.04), Vector3(xb - 0.05, yb + 0.03, cz0 - 0.02), Vector3(0, 0.75, 0.66), Color(0.07, 0.09, 0.10))
	_vetro(o, Vector3(-xb + 0.06, yb + 0.04, cz3 + 0.02), Vector3(-xt + 0.04, yt - 0.04, cz2 - 0.03), Vector3(xt - 0.04, yt - 0.04, cz2 - 0.03), Vector3(xb - 0.06, yb + 0.04, cz3 + 0.02), Vector3(0, 0.75, -0.66))
	for z: float in [l + 0.12, -l - 0.10]:      # paraurti di plastica grigia
		F._b(o, Vector3(0, 0.42, z), Vector3(1.66, 0.15, 0.14), gomma * 1.6)
		F._b(o, Vector3(0, 0.44, z + 0.075 * signf(z)), Vector3(0.42, 0.10, 0.015), F.OSSO)
	for i in 5:
		F._b(o, Vector3(0, 0.53 + i * 0.035, l + 0.085), Vector3(0.68, 0.014, 0.03), F.FERRO * 1.6)
	F._b(o, Vector3(-0.10, 0.905, 1.02), Vector3(0.52, 0.018, 0.025), F.NERO, Vector3(0, 0.12, 0))
	F._b(o, Vector3(0.36, 0.905, 1.02), Vector3(0.40, 0.018, 0.025), F.NERO, Vector3(0, 0.12, 0))
	o.tubo([Vector3(-0.55, 1.33, cz2 + 0.1), Vector3(-0.60, 1.78, cz2 - 0.25)], [0.010, 0.005], 4, F.FERRO, 0.0)
	if tipo == 1:      # il portapacchi con una valigia legata: qualcuno partiva
		for x: float in [-0.5, 0.5]:
			F._b(o, Vector3(x, 1.40, -0.6), Vector3(0.03, 0.03, 1.5), F.FERRO * 1.6)
		for z: float in [-0.1, -0.6, -1.1]:
			F._b(o, Vector3(0, 1.40, z), Vector3(1.05, 0.025, 0.04), F.FERRO * 1.6)
		F._b(o, Vector3(0.10, 1.52, -0.55), Vector3(0.62, 0.20, 0.85), Color(0.17, 0.095, 0.055), Vector3(0, 0.08, 0))
		F._b(o, Vector3(0.10, 1.53, -0.55), Vector3(0.64, 0.21, 0.05), F.OTTONE, Vector3(0, 0.08, 0))


static func _camion(o: W3DBuilder) -> void:
	var col := Color(0.26, 0.075, 0.055)
	var telo := Color(0.215, 0.205, 0.175)
	F._b(o, Vector3(0, 0.66, -0.3), Vector3(0.85, 0.20, 6.0), F.FERRO)
	# la cabina, col muso inclinato
	_cassa(o, [[3.06, 1.00, 0.55, 1.35, 1.45, 0.98], [3.02, 1.08, 0.48, 1.45, 1.55, 1.04], [2.72, 1.12, 0.48, 1.55, 2.42, 0.96], [2.40, 1.13, 0.48, 1.55, 2.56, 0.94], [1.45, 1.13, 0.48, 1.55, 2.56, 0.94], [1.36, 1.08, 0.55, 1.55, 2.48, 0.90]], col, F.FERRO)
	_vetro(o, Vector3(-0.98, 1.56, 3.03), Vector3(-0.90, 2.36, 2.76), Vector3(0.90, 2.36, 2.76), Vector3(0.98, 1.56, 3.03), Vector3(0, 0.32, 0.95), Color(0.075, 0.095, 0.10))
	F._b(o, Vector3(0, 2.66, 2.05), Vector3(1.75, 0.20, 0.85), F._k(col, 0.8), Vector3(0.12, 0, 0))
	for i in 5:      # luci sul tetto, griglia a listelli
		F._b(o, Vector3(-0.7 + i * 0.35, 2.60, 2.52), Vector3(0.12, 0.08, 0.10), Color(0.95, 0.45, 0.10, 0.25))
		F._b(o, Vector3(0, 0.84 + i * 0.12, 3.085), Vector3(1.25, 0.045, 0.05), F.OSSO * 0.75)
	F._b(o, Vector3(0, 0.52, 3.12), Vector3(2.24, 0.30, 0.22), F.FERRO * 1.7)
	F._b(o, Vector3(0, 0.50, 3.24), Vector3(0.50, 0.12, 0.02), F.OSSO)
	for e: float in [-1.0, 1.0]:
		_vetro(o, Vector3(e * 1.085, 1.62, 2.62), Vector3(e * 0.99, 2.38, 2.46), Vector3(e * 0.985, 2.38, 1.72), Vector3(e * 1.085, 1.62, 1.72), Vector3(e, 0.12, 0))
		F._b(o, Vector3(e * 1.145, 1.08, 2.13), Vector3(0.012, 1.0, 0.016), F.NERO)
		F._b(o, Vector3(e * 1.155, 1.38, 1.80), Vector3(0.04, 0.04, 0.20), F.OSSO)
		F._b(o, Vector3(e * 1.36, 1.95, 2.78), Vector3(0.20, 0.46, 0.08), F.NERO, Vector3(0, -e * 0.25, 0))
		F._b(o, Vector3(e * 1.22, 2.16, 2.74), Vector3(0.26, 0.03, 0.03), F.FERRO)
		F._b(o, Vector3(e * 0.84, 0.86, 3.08), Vector3(0.36, 0.30, 0.08), F.NERO)
		F._b(o, Vector3(e * 0.84, 0.86, 3.12), Vector3(0.26, 0.21, 0.04), LUCE)
		for i in 2:
			F._b(o, Vector3(e * 1.10, 0.40 + i * 0.28, 1.95), Vector3(0.16, 0.05, 0.42), F.FERRO * 1.6)
		o.tubo([Vector3(e * 0.95, 0.8, 1.25), Vector3(e * 0.95, 2.95, 1.25), Vector3(e * 1.0, 3.10, 1.12)], [0.07, 0.07, 0.06], 8, F.RUGGINE, 0.0)
		_ser(o, Vector3(e * 0.92, 0.62, 0.65))
		# il telone teso sulle centine, con le cinghie
		for i in 9:
			var z0 := 1.10 - i * 0.475
			var tira := 0.035 if i % 2 else 0.0
			var tira1 := 0.0 if i % 2 else 0.035
			for y: Array in [[0.98, 1.75, 1.20, 1.20], [1.75, 2.62, 1.20, 1.16], [2.62, 2.86, 1.16, 0.88]]:
				_q(o, Vector3(e * (float(y[2]) - tira), y[0], z0), Vector3(e * (float(y[3]) - tira), y[1], z0), Vector3(e * (float(y[3]) - tira1), y[1], z0 - 0.475), Vector3(e * (float(y[2]) - tira1), y[0], z0 - 0.475), F._k(telo, 0.80 + 0.22 * F._h(i, y[0] + e)))
			_q(o, Vector3(e * 0.88, 2.86 - tira, z0), Vector3(0, 2.95 - tira, z0), Vector3(0, 2.95 - tira1, z0 - 0.475), Vector3(e * 0.88, 2.86 - tira1, z0 - 0.475), F._k(telo, 0.85 + 0.2 * F._h(i, 9.0)))
			F._b(o, Vector3(e * 1.215, 1.12, z0), Vector3(0.02, 0.30, 0.05), F.NERO)
		F._b(o, Vector3(e * 1.20, 0.90, -1.05), Vector3(0.07, 0.18, 4.35), F.FERRO * 1.5)
		F._b(o, Vector3(e * 1.215, 1.95, -1.05), Vector3(0.012, 0.22, 4.2), F.ROSSO)
		for z: float in [2.30, -1.75, -2.55]:
			F._ruota(o, Vector3(e * 0.98, 0.48, z), 0.48, 0.30, Color(0.25, 0.24, 0.23))
			F._b(o, Vector3(e * 1.02, 1.02, z), Vector3(0.36, 0.05, 0.98), F.NERO)
		F._b(o, Vector3(e * 0.95, 0.78, -3.24), Vector3(0.34, 0.14, 0.05), CODA)
		F._b(o, Vector3(e * 0.90, 0.40, -3.10), Vector3(0.50, 0.46, 0.04), F.GOMMA)
	for y: float in [1.05, 2.86]:
		F._b(o, Vector3(0, y, 1.12), Vector3(2.3, 0.10, 0.06), F.FERRO)
	_q(o, Vector3(-1.18, 0.98, 1.10), Vector3(1.18, 0.98, 1.10), Vector3(0.9, 2.88, 1.10), Vector3(-0.9, 2.88, 1.10), telo * 0.7)
	_q(o, Vector3(-1.18, 0.98, -3.17), Vector3(1.18, 0.98, -3.17), Vector3(0.9, 2.88, -3.17), Vector3(-0.9, 2.88, -3.17), telo * 0.8)
	F._b(o, Vector3(0, 1.85, -3.20), Vector3(0.03, 1.75, 0.03), F.NERO)


static func _ser(o: W3DBuilder, p: Vector3) -> void:
	F._tornio(o, Transform3D(Basis.IDENTITY, p), [[-0.55, 0.0], [-0.54, 0.26], [0.54, 0.26], [0.55, 0.0]], 12, func(i, j): return F._k(F.FERRO, 2.0 if i == 1 else 1.3))


static func _moto(o: W3DBuilder, guidata := true) -> void:
	var col := Color(0.27, 0.060, 0.050)
	var cromo := Color(0.34, 0.34, 0.33)
	for z: float in [0.86, -0.80]:
		F._ruota(o, Vector3(0, 0.40, z), 0.40, 0.17, F.NERO)
		for k in 5:
			var a := TAU * k / 5.0
			F._b(o, Vector3(0, 0.40 + sin(a) * 0.17, z + cos(a) * 0.17), Vector3(0.09, 0.05, 0.30), cromo, Vector3(-a, 0, 0))
		o.tubo([Vector3(0, 0.60, z - 0.36), Vector3(0, 0.86, z - 0.12), Vector3(0, 0.82, z + 0.18)], [0.06, 0.085, 0.05], 5, col, 0.0)
	for e: float in [-1.0, 1.0]:
		o.tubo([Vector3(e * 0.12, 0.40, 0.86), Vector3(e * 0.13, 0.98, 0.56)], [0.035, 0.045], 7, cromo, 0.0)
		o.tubo([Vector3(e * 0.10, 0.42, -0.80), Vector3(e * 0.13, 0.46, -0.22)], [0.04, 0.05], 6, F.FERRO, 0.0)
		o.tubo([Vector3(e * 0.18, 0.72, -0.42), Vector3(e * 0.15, 0.42, -0.74)], [0.05, 0.05], 7, F.OTTONE, 0.0)
		o.tubo([Vector3(e * 0.16, 0.62, 0.30), Vector3(e * 0.20, 0.32, 0.18), Vector3(e * 0.22, 0.30, -0.35), Vector3(e * 0.23, 0.40, -0.95)], [0.035, 0.04, 0.055, 0.065], 8, cromo, 0.0)
		o.tubo([Vector3(0, 1.10, 0.50), Vector3(e * 0.24, 1.16, 0.46), Vector3(e * 0.38, 1.12, 0.32)], [0.025, 0.022, 0.03], 6, F.FERRO, 0.0)
		F._b(o, Vector3(e * 0.33, 1.32, 0.45), Vector3(0.13, 0.09, 0.03), cromo)
		F._b(o, Vector3(e * 0.18, 0.74, 0.02), Vector3(0.04, 0.18, 0.30), col)
	F._guscio(o, [[0.44, 0.88, 0.10, 0.08], [0.30, 0.92, 0.17, 0.15], [0.05, 0.94, 0.20, 0.16], [-0.18, 0.88, 0.13, 0.10], [-0.28, 0.84, 0.08, 0.06]], [0.0, 0.5, 1.0, 1.5, 2.1, PI], func(_z, a): return F.OTTONE if a > 1.0 and a < 1.5 else col)
	F._guscio(o, [[-0.14, 0.90, 0.12, 0.06, 3.0], [-0.40, 0.89, 0.15, 0.07, 3.0], [-0.80, 0.96, 0.14, 0.07, 3.0], [-1.10, 1.04, 0.09, 0.05, 3.0]], [0.0, 0.6, 1.2, 1.8, PI], func(_z, _a): return F.NERO * 1.7)
	for i in 5:      # il motore con le alette
		F._b(o, Vector3(0, 0.56 + i * 0.045, 0.14), Vector3(0.34 - i * 0.02, 0.022, 0.26), cromo * 0.8)
	F._b(o, Vector3(0, 0.44, 0.02), Vector3(0.30, 0.22, 0.46), F.FERRO * 1.5)
	F._tornio(o, Transform3D(Basis.IDENTITY, Vector3(0, 0.98, 0.62)), [[-0.10, 0.0], [-0.08, 0.10], [0.05, 0.13], [0.08, 0.12]], 12, func(_i, _j): return cromo)
	F._tornio(o, Transform3D(Basis.IDENTITY, Vector3(0, 0.98, 0.62)), [[0.07, 0.12], [0.10, 0.0]], 12, func(_i, _j): return LUCE)
	F._b(o, Vector3(0, 0.92, -1.14), Vector3(0.15, 0.07, 0.05), CODA)
	if not guidata:
		return
	# chi guida: curvo sul manubrio, casco chiuso
	var pelle := Color(0.065, 0.06, 0.07)
	o.tubo([Vector3(0, 0.98, -0.40), Vector3(0, 1.28, -0.30), Vector3(0, 1.52, -0.04)], [0.17, 0.18, 0.19], 9, pelle, 0.02)
	o.blob(Vector3(0, 1.76, 0.12), Vector3(0.155, 0.17, 0.18), F.OSSO * 0.9, 10, 7, 0.02, 0.0)
	F._b(o, Vector3(0, 1.76, 0.25), Vector3(0.22, 0.10, 0.09), F.NERO)
	for e: float in [-1.0, 1.0]:
		o.tubo([Vector3(e * 0.18, 1.50, -0.02), Vector3(e * 0.30, 1.26, 0.12), Vector3(e * 0.37, 1.14, 0.33)], [0.08, 0.065, 0.055], 7, pelle, 0.02)
		o.tubo([Vector3(e * 0.10, 1.00, -0.40), Vector3(e * 0.23, 0.86, 0.02), Vector3(e * 0.21, 0.42, -0.14)], [0.11, 0.09, 0.07], 7, pelle, 0.02)


static func _tettoia(o: W3DBuilder) -> void:
	for x: float in [-3.4, 3.4]:
		for z: float in [-1.7, 1.7]:
			F._b(o, Vector3(x, 0.22, z), Vector3(0.62, 0.44, 0.62), CEMENTO)
			F._b(o, Vector3(x, 0.40, z), Vector3(0.64, 0.12, 0.64), F.OTTONE)
			o.cyl(Transform3D(Basis.IDENTITY, Vector3(x, 0.4, z)), 0.14, 0.12, 3.2, 12, F.FERRO * 1.4, 0.03)
			for k in 4:
				var a := k * PI * 0.5
				o.tubo([Vector3(x, 3.05, z), Vector3(x + sin(a) * 0.6, 3.52, z + cos(a) * 0.6)], [0.045, 0.045], 5, F.FERRO * 1.4, 0.0)
	# il tetto: lastre grecate a pezzi, verniciate a fasce, sfondato sopra una pompa: sotto si vedono pompe, travi e auto
	for i in 12:
		var x := -4.04 + i * 0.734
		for k in 5:
			var z := -2.0 + k
			var s := F._h(i * 1.7, k)
			if i >= 7 and i <= 9 and k >= 1 and not (i == 7 and k == 1) and not (i == 9 and k == 4):
				continue
			var col := F._k(Color(0.185, 0.18, 0.17), 0.80 + 0.16 * s)
			if k == 0 or k == 4:      # le due fasce rosse sbiadite lungo i bordi
				col = F._k(F.ROSSO, 0.80 + 0.18 * s)
			if F._h(i, 6.0) < 0.16 and k > 1:      # due colature lunghe, non una scacchiera
				col = F._k(F.RUGGINE, 0.7 + 0.3 * s)
			F._b(o, Vector3(x, 3.76 + (0.05 if i % 2 else 0.0), z), Vector3(0.72, 0.06, 1.0), col)
	for q: Array in [[1.05, 3.58, 0.2, 0.5, 0.3], [3.02, 3.40, 1.1, -0.9, -0.2], [1.9, 3.50, -1.5, 0.2, 0.7]]:      # lastre piegate che pendono dal bordo del buco
		F._b(o, Vector3(q[0], q[1], q[2]), Vector3(0.36, 0.04, 1.1), F._k(F.RUGGINE, 1.1), Vector3(q[4], 0.1, q[3]))
	for k in 3:      # grondaia, faretti, un copertone tirato su chissa' come
		F._b(o, Vector3(-3.4 + k * 1.9, 3.86, -2.36), Vector3(0.28, 0.14, 0.18), F.NERO * 1.8)
		F._b(o, Vector3(-3.4 + k * 1.9, 3.88, -2.26), Vector3(0.22, 0.12, 0.03), Color(0.62, 0.50, 0.28, 0.4) if k != 1 else F.NERO)
	F._tornio(o, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 + 0.05), Vector3(-3.7, 3.90, 1.55)), [[-0.10, 0.20], [-0.10, 0.33], [0.0, 0.38], [0.10, 0.33], [0.10, 0.20]], 9, func(_i, _j): return F.GOMMA)
	var et := W3DEighties.new()      # il nome dipinto sul tetto, mangiato dagli anni
	var nome_tetto := W3DEighties.scritta("BENZINA")      # larga uguale in tutte le lingue: a destra c'e' il buco
	et._text(o, Transform3D(Basis(Vector3.UP, 0.0), Vector3(-1.75, 3.82, 0.0)), nome_tetto, 4.43 / (nome_tetto.length() * 6 - 1), F.OSSO * 1.1, 59)
	et.free()
	for z: float in [-2.0, 0.0, 2.0]:
		F._b(o, Vector3(0, 3.62, z), Vector3(8.6, 0.16, 0.12), F.FERRO * 1.3)
	for z: float in [-2.52, 2.52]:
		F._b(o, Vector3(0, 3.72, z), Vector3(9.0, 0.56, 0.12), F.OSSO * 0.72)
		F._b(o, Vector3(0, 3.62, z * 1.028), Vector3(9.0, 0.16, 0.04), F.ROSSO)
		F._b(o, Vector3(0, 3.50, z * 1.035), Vector3(8.8, 0.05, 0.05), Color(0.95, 0.24, 0.12, 0.2))
		for k in 7:
			F._b(o, Vector3(-3.9 + k * 1.27, 3.80 - 0.1 * F._h(k), z * 1.030), Vector3(0.05 + 0.08 * F._h(k, 2.0), 0.36, 0.03), F.RUGGINE * 0.9)
	for x: float in [-4.45, 4.45]:
		F._b(o, Vector3(x, 3.72, 0), Vector3(0.12, 0.56, 5.1), F.OSSO * 0.72)
		F._b(o, Vector3(x * 1.012, 3.62, 0), Vector3(0.04, 0.16, 5.1), F.ROSSO)
	for i in 3:      # plafoniere al neon
		F._b(o, Vector3(-2.6 + i * 2.6, 3.52, 0), Vector3(1.7, 0.08, 0.42), F.OSSO * 0.6)
		for z: float in [-0.10, 0.10]:
			F._b(o, Vector3(-2.6 + i * 2.6, 3.46, z), Vector3(1.5, 0.05, 0.06), Color(0.62, 0.78, 0.78, 0.15) if i != 1 or z > 0 else F.OSSO * 0.4)
	F._b(o, Vector3(0, 0.22, 0), Vector3(7.4, 0.28, 1.3), CEMENTO)
	for i in 11:      # il cordolo a strisce
		for z: float in [-0.66, 0.66]:
			F._b(o, Vector3(-3.36 + i * 0.672, 0.24, z), Vector3(0.66, 0.25, 0.06), F.OTTONE if i % 2 else F.NERO * 1.6)
	F._b(o, Vector3(0, 0.62, 0), Vector3(0.42, 0.56, 0.42), F.FERRO * 1.5)      # il bidone e gli stracci
	F._b(o, Vector3(0, 0.92, 0), Vector3(0.46, 0.05, 0.46), F.ROSSO)


static func _pompa(o: W3DBuilder) -> void:
	F._b(o, Vector3(0, 0.10, 0), Vector3(0.90, 0.20, 0.62), F.FERRO)
	F._guscio_box(o, Vector3(0, 0.92, 0), Vector3(0.74, 1.46, 0.48), 0.06, F.ROSSO)
	F._guscio_box(o, Vector3(0, 1.88, 0), Vector3(0.82, 0.34, 0.54), 0.08, F.OSSO * 0.85)
	for z: float in [-1.0, 1.0]:
		F._b(o, Vector3(0, 1.88, z * 0.275), Vector3(0.62, 0.20, 0.02), Color(0.95, 0.40, 0.12, 0.35))
		F._b(o, Vector3(0, 1.36, z * 0.245), Vector3(0.58, 0.46, 0.02), F.NERO)
		F._b(o, Vector3(0, 1.36, z * 0.260), Vector3(0.52, 0.40, 0.015), F.OSSO * 0.75)
		for r in 3:      # i rulli dei litri
			F._b(o, Vector3(-0.04, 1.48 - r * 0.13, z * 0.272), Vector3(0.36, 0.085, 0.012), F.NERO)
			F._b(o, Vector3(-0.04, 1.48 - r * 0.13, z * 0.280), Vector3(0.28, 0.045, 0.01), F.OSSO)
		F._b(o, Vector3(0, 0.72, z * 0.245), Vector3(0.56, 0.60, 0.015), F._k(F.ROSSO, 0.72))
		for r in 2:
			F._b(o, Vector3(0, 0.56 + r * 0.16, z * 0.255), Vector3(0.42, 0.07, 0.015), F.NERO)
	for e: float in [-1.0, 1.0]:      # pistola nella fondina e tubo che pende
		F._b(o, Vector3(e * 0.42, 1.18, 0.02), Vector3(0.12, 0.32, 0.20), F.NERO)
		F._b(o, Vector3(e * 0.49, 1.24, 0.02), Vector3(0.05, 0.20, 0.07), F.OSSO * 0.7, Vector3(0.4, 0, 0))
		F._b(o, Vector3(e * 0.49, 1.34, 0.10), Vector3(0.04, 0.05, 0.18), F.OSSO * 0.7)
		o.tubo([Vector3(e * 0.49, 1.14, 0.0), Vector3(e * 0.60, 0.62, 0.05), Vector3(e * 0.56, 0.30, -0.05), Vector3(e * 0.50, 0.62, -0.14), Vector3(e * 0.40, 1.62, -0.12)], [0.036, 0.036, 0.036, 0.036, 0.036], 4, F.GOMMA, 0.0)


static func _negozio(o: W3DBuilder) -> void:
	var muro := Color(0.255, 0.245, 0.215)
	F._b(o, Vector3(0, 1.4, 0), Vector3(5.6, 2.8, 3.2), muro)
	F._b(o, Vector3(0, 0.22, 0), Vector3(5.68, 0.44, 3.28), F._k(muro, 0.55))
	for y: float in [0.62, 0.78]:
		F._b(o, Vector3(0, y, 0), Vector3(5.64, 0.07, 3.24), F.ROSSO)
	F._b(o, Vector3(0, 2.90, 0), Vector3(6.0, 0.16, 3.7), F.FERRO * 1.3)
	F._b(o, Vector3(0, 3.02, 1.80), Vector3(6.0, 0.42, 0.10), F.OSSO * 0.72)
	F._b(o, Vector3(0, 2.86, 1.86), Vector3(5.9, 0.05, 0.05), Color(0.95, 0.24, 0.12, 0.2))
	for k in 3:      # tre riquadri accesi sul frontone: una scritta, cosi' piccola, non si leggerebbe
		F._b(o, Vector3(-1.9 + k * 1.9, 3.04, 1.86), Vector3(1.5, 0.24, 0.04), Color(0.95, 0.24, 0.12, 0.25) if k == 1 else Color(0.60, 0.46, 0.24, 0.45))
	for x: float in [-1.85, 1.85]:      # le vetrine: dentro si vedono gli scaffali
		F._b(o, Vector3(x, 1.62, 1.62), Vector3(1.66, 1.42, 0.08), F.NERO * 1.5)
		F._b(o, Vector3(x, 1.62, 1.655), Vector3(1.52, 1.28, 0.04), Color(0.66, 0.50, 0.24, 0.5))
		for r in 2:
			F._b(o, Vector3(x, 1.12 + r * 0.58, 1.685), Vector3(1.50, 0.07, 0.02), F.NERO)
			for k in 5:
				var h := 0.20 + 0.18 * F._h(k + r * 8, x)
				F._b(o, Vector3(x - 0.58 + k * 0.29, 1.15 + r * 0.58 + h * 0.5, 1.685), Vector3(0.18, h, 0.02), [F.NERO, F.ROSSO * 0.5, F.RUGGINE * 0.6][k % 3])
		F._b(o, Vector3(x, 1.62, 1.70), Vector3(0.04, 1.30, 0.03), F.FERRO)
	F._b(o, Vector3(0, 1.30, 1.63), Vector3(1.22, 2.22, 0.09), F.NERO * 1.5)      # la porta a vetri
	for s: float in [-0.28, 0.28]:
		F._b(o, Vector3(s, 1.42, 1.68), Vector3(0.46, 1.62, 0.03), Color(0.66, 0.50, 0.24, 0.5))
		F._b(o, Vector3(s * 0.4, 1.30, 1.72), Vector3(0.03, 0.42, 0.04), F.OSSO)
	F._b(o, Vector3(0.28, 1.78, 1.705), Vector3(0.32, 0.13, 0.02), Color(0.95, 0.10, 0.07, 0.3))
	for i in 9:      # tendone a strisce sopra la porta
		F._b(o, Vector3(-1.0 + i * 0.25, 2.56, 2.02), Vector3(0.245, 0.04, 0.85), F.ROSSO if i % 2 else F.OSSO * 0.8, Vector3(0.42, 0, 0))
	# dietro e di fianco: porta di servizio, contatori, grondaia, scritte, bidoni
	F._b(o, Vector3(-1.5, 1.20, -1.62), Vector3(1.02, 2.06, 0.06), F.FERRO * 1.5)
	F._b(o, Vector3(-1.5, 1.18, -1.65), Vector3(0.90, 1.94, 0.04), F._k(Color(0.10, 0.15, 0.13), 1.1))
	F._b(o, Vector3(-1.16, 1.15, -1.69), Vector3(0.07, 0.16, 0.05), F.OTTONE)
	F._b(o, Vector3(-1.5, 2.42, -1.72), Vector3(0.30, 0.12, 0.18), Color(0.72, 0.44, 0.17, 0.4))
	for k in 2:
		F._b(o, Vector3(0.2 + k * 0.46, 1.55, -1.66), Vector3(0.38, 0.52, 0.12), F.FERRO * 1.8)
		o.tubo([Vector3(0.2 + k * 0.46, 1.8, -1.68), Vector3(0.2 + k * 0.46, 2.8, -1.68)], [0.025, 0.025], 5, F.RUGGINE, 0.0)
	F._b(o, Vector3(0.43, 1.0, -1.61), Vector3(1.9, 0.9, 0.02), F._k(muro, 0.72))      # una toppa di vernice sopra i graffiti
	for x: float in [-2.72, 2.72]:
		o.tubo([Vector3(x, 2.84, -1.68), Vector3(x, 0.3, -1.68), Vector3(x, 0.12, -1.86)], [0.05, 0.05, 0.05], 7, F.RUGGINE, 0.0)
	for k in 2:
		o.cyl(Transform3D(Basis.IDENTITY, Vector3(1.75 + k * 0.62, 0.0, -1.98)), 0.24, 0.27, 0.78, 12, F._k(F.FERRO, 1.7 - 0.4 * k), 0.05)
		o.cyl(Transform3D(Basis(Vector3.RIGHT, 0.12 * k), Vector3(1.75 + k * 0.62, 0.79, -1.98)), 0.29, 0.22, 0.08, 12, F.FERRO * 1.2, 0.03)
	for e: float in [-1.0, 1.0]:      # ai fianchi una finestrella con la grata e un manifesto
		F._b(o, Vector3(e * 2.81, 1.85, -0.5), Vector3(0.04, 0.56, 0.90), F.NERO * 1.5)
		F._b(o, Vector3(e * 2.83, 1.85, -0.5), Vector3(0.03, 0.46, 0.80), Color(0.44, 0.33, 0.16, 0.55))
		for k in 3:
			F._b(o, Vector3(e * 2.86, 1.85, -0.74 + k * 0.24), Vector3(0.03, 0.54, 0.07), F.FERRO)
		F._b(o, Vector3(e * 2.82, 1.60, 0.80), Vector3(0.02, 0.84, 0.60), F.OSSO * 0.7, Vector3(0.04, 0, 0))
		F._b(o, Vector3(e * 2.835, 1.74, 0.80), Vector3(0.02, 0.36, 0.50), F._k(F.ROSSO, 0.8), Vector3(0.04, 0, 0))
	# sul tetto: condizionatore con la ventola, sfiato, guaina rattoppata, insegna spenta
	F._b(o, Vector3(1.6, 3.28, -0.6), Vector3(1.1, 0.62, 0.95), F.FERRO * 1.8)
	o.cyl(Transform3D(Basis.IDENTITY, Vector3(1.6, 3.58, -0.6)), 0.36, 0.36, 0.06, 14, F.NERO, 0.0)
	for k in 5:
		F._b(o, Vector3(1.6 + sin(k * 1.257) * 0.17, 3.65, -0.6 + cos(k * 1.257) * 0.17), Vector3(0.11, 0.02, 0.30), F.OSSO * 0.6, Vector3(0, k * 1.257, 0))
	o.tubo([Vector3(-2.1, 2.95, -0.9), Vector3(-2.1, 3.55, -0.9), Vector3(-1.85, 3.70, -0.9)], [0.10, 0.10, 0.10], 9, F.RUGGINE, 0.0)
	for i in 5:      # guaina a teli, rattoppata, coi ristagni; muretto tutt'attorno
		for k in 2:
			F._b(o, Vector3(-2.35 + i * 1.174, 2.99, -0.85 + k * 1.7), Vector3(1.16, 0.03 + 0.012 * (i % 2), 1.69), F._k(Color(0.115, 0.112, 0.115), 0.72 + 0.5 * F._h(i, k + 9.0)))
	for q: Array in [[0.0, -1.78, 5.9, 0.10], [-2.92, 0.0, 0.10, 3.5], [2.92, 0.0, 0.10, 3.5]]:
		F._b(o, Vector3(q[0], 3.10, q[1]), Vector3(q[2], 0.26, q[3]), F._k(muro, 0.85))
		F._b(o, Vector3(q[0], 3.25, q[1]), Vector3(float(q[2]) + 0.06, 0.05, float(q[3]) + 0.06), F.RUGGINE)
	F._b(o, Vector3(-0.7, 3.06, -0.55), Vector3(0.95, 0.14, 0.95), F.FERRO * 1.6)      # lucernario: sotto c'e' luce
	for k in 4:
		F._b(o, Vector3(-0.92 + (k % 2) * 0.44, 3.14, -0.77 + (k / 2) * 0.44), Vector3(0.38, 0.03, 0.38), Color(0.50, 0.37, 0.18, 0.5) if k != 2 else F.NERO)
	o.tubo([Vector3(1.05, 3.06, -0.6), Vector3(0.4, 3.05, 0.5), Vector3(-1.2, 3.05, 0.9), Vector3(-2.1, 3.05, 0.3), Vector3(-2.1, 3.05, -0.8)], [0.04, 0.04, 0.04, 0.04, 0.04], 3, F.NERO, 0.0)
	for k in 2:      # l'antenna della tv e una cassetta vuota
		o.tubo([Vector3(2.3, 3.0, 1.1), Vector3(2.3, 4.0, 1.1)] if k == 0 else [Vector3(1.9, 3.85, 1.1), Vector3(2.7, 3.85, 1.1)], [0.04, 0.035], 3, F.OSSO * 0.8, 0.0)
	for k in 3:
		F._b(o, Vector3(2.0 + k * 0.28, 3.85, 1.1), Vector3(0.06, 0.06, 0.50 - 0.10 * k), F.OSSO * 0.8)
	F._b(o, Vector3(-0.1, 3.14, 1.0), Vector3(0.52, 0.24, 0.38), F.ROSSO * 0.8, Vector3(0, 0.5, 0))
	F._b(o, Vector3(-0.1, 3.25, 1.0), Vector3(0.44, 0.03, 0.30), F.NERO, Vector3(0, 0.5, 0))
	F._b(o, Vector3(2.55, 0.86, 1.85), Vector3(0.55, 1.0, 0.45), Color(0.30, 0.34, 0.36))      # il frigo del ghiaccio
	F._b(o, Vector3(2.55, 1.0, 2.08), Vector3(0.44, 0.50, 0.02), Color(0.34, 0.47, 0.50, 0.5))


static func _satellite(o: W3DBuilder) -> void:
	var oro := Color(0.40, 0.27, 0.09)
	var t := Transform3D(Basis.from_euler(Vector3(0.35, 0.3, 0.2)), Vector3(0, 0.62, 0))
	var a := W3DBuilder.new()
	var n := 8
	for i in 5:      # il corpo a otto facce, avvolto nella stagnola accartocciata
		for j in n:
			var p := func(ii: int, jj: int) -> Vector3:
				var g := TAU * (jj % n) / n
				var r := 0.62 + 0.05 * F._h(ii, jj % n)
				return Vector3(sin(g) * r, cos(g) * r, -0.95 + ii * 0.38 + 0.05 * F._h(jj % n, ii + 4.0))
			var c := F._k(oro, 0.62 + 0.75 * F._h(i * 3.0, j))
			a.tri(p.call(i, j), p.call(i, j + 1), p.call(i + 1, j + 1), c)
			a.tri(p.call(i, j), p.call(i + 1, j + 1), p.call(i + 1, j), F._k(c, 1.25))
	for z: float in [-0.97, 0.97]:
		F._tornio(a, Transform3D(Basis.IDENTITY, Vector3(0, 0, z)), [[-0.05, 0.0], [-0.05, 0.66], [0.05, 0.66], [0.05, 0.0]], 8, func(_i, _j): return F.FERRO * 1.6)
	F._tornio(a, Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 0, -1.0)), [[0.0, 0.14], [0.22, 0.20], [0.48, 0.34], [0.44, 0.30]], 14, func(i, _j): return F.NERO if i == 2 else F.RUGGINE)
	# la parabola con la griglia e il feed
	var tp := Transform3D(Basis.from_euler(Vector3(-0.55, 0.35, 0)), Vector3(0.1, 0.55, 1.05))
	F._tornio(a, tp, [[0.0, 0.0], [0.05, 0.28], [0.17, 0.55], [0.34, 0.80], [0.36, 0.80], [0.18, 0.56], [0.04, 0.26]], 20, func(i, j): return F._k(F.OSSO, (0.95 if j % 5 else 0.62) - 0.05 * i))
	for k in 3:
		var g := TAU * k / 3.0
		a.tubo([tp * Vector3(sin(g) * 0.72, cos(g) * 0.72, 0.31), tp * Vector3(0, 0, 0.72)], [0.018, 0.018], 4, F.FERRO * 1.6, 0.0)
	F._tornio(a, tp, [[0.62, 0.05], [0.80, 0.09], [0.82, 0.0]], 8, func(_i, _j): return F.ROSSO)
	for i in a.v.size():
		o.v.append(t * a.v[i])
	o.c.append_array(a.c)
	# i pannelli solari: celle blu coi bordi, uno spezzato
	for q: Array in [[Vector3(0.72, 0.60, 0.22), Vector3(0.12, 0.32, 0.30), 4], [Vector3(-0.68, 0.52, -0.30), Vector3(-0.20, 3.6, 0.28), 2]]:
		var tb := Transform3D(Basis.from_euler(q[1]), q[0])
		o.tubo([tb * Vector3(-0.2, 0, 0), tb * Vector3(0.35, 0, 0)], [0.045, 0.045], 6, F.FERRO * 1.6, 0.0)
		for i: int in q[2]:
			var tz := tb * Transform3D(Basis(Vector3.BACK, 0.16 * (1.0 if i % 2 else -1.0)), Vector3(0.70 + i * 0.68, 0, 0))
			o.box(tz, Vector3(0.66, 0.05, 1.20), F.OSSO * 0.72, 0.0, 0)
			for cx in 3:
				for cz in 6:
					if F._h(i * 9 + cx, cz) < 0.10:
						continue
					o.box(tz * Transform3D(Basis.IDENTITY, Vector3(-0.21 + cx * 0.21, 0.03, -0.485 + cz * 0.194)), Vector3(0.185, 0.02, 0.170), Color(0.035, 0.055, 0.15) * (0.8 + 0.7 * F._h(cx + i, cz)), 0.0, 0)
	for k in 4:      # antenne storte e fili bruciati
		var g := k * 1.7
		o.tubo([Vector3(sin(g) * 0.4, 1.0, cos(g) * 0.4), Vector3(sin(g) * 0.9, 1.6 + 0.2 * k, cos(g) * 0.7), Vector3(sin(g) * 1.3, 1.5 + 0.25 * k, cos(g) * 1.3)], [0.022, 0.016, 0.006], 4, F.FERRO * 1.5, 0.0)
	F._b(o, Vector3(0.2, 1.34, -0.4), Vector3(0.12, 0.12, 0.12), Color(0.95, 0.10, 0.07, 0.12))


static func _tele(o: W3DBuilder, acceso: bool) -> void:
	var legno := Color(0.165, 0.095, 0.055)
	F._guscio_box(o, Vector3(0, 0.66, 0), Vector3(1.24, 0.94, 0.72), 0.07, legno)
	F._guscio(o, [[-0.35, 0.68, 0.50, 0.36, 4.0], [-0.55, 0.68, 0.40, 0.30, 3.6], [-0.72, 0.68, 0.24, 0.20, 3.0]], [0.0, 0.4, 0.8, 1.2, 1.6, 2.2, PI], func(_z, _a): return F.NERO * 1.3)
	F._b(o, Vector3(0, 0.66, 0.355), Vector3(1.12, 0.82, 0.04), F.NERO * 1.6)
	F._b(o, Vector3(0, 0.66, 0.372), Vector3(1.08, 0.78, 0.02), F.OTTONE * 0.8)
	F._b(o, Vector3(-0.15, 0.68, 0.385), Vector3(0.76, 0.66, 0.02), F.NERO)
	# lo schermo e' bombato
	for i in 6:
		for j in 5:
			var p := func(ii: int, jj: int) -> Vector3:
				var x := ii / 6.0 * 2.0 - 1.0
				var y := jj / 5.0 * 2.0 - 1.0
				return Vector3(-0.15 + x * 0.345 * (1.0 - 0.05 * y * y), 0.68 + y * 0.29 * (1.0 - 0.05 * x * x), 0.40 + 0.055 * (1.0 - 0.5 * (x * x + y * y)))
			var c := F.VETRO
			if acceso:      # neve, e in mezzo una sagoma che non si muove
				var sag := (i in [2, 3] and j == 3) or (i in [1, 2, 3, 4] and j < 2) or (i in [2, 3] and j == 2)
				var g := 0.11 if sag else 0.26 + 0.40 * F._h(i * 3.1, j * 7.7)
				c = Color(g * 0.86, g * 1.02, g * 1.08, 0.45)
			o.quad(p.call(i, j), p.call(i, j + 1), p.call(i + 1, j + 1), p.call(i + 1, j), c)
	for k in 2:      # manopole, griglia dell'altoparlante, tasti
		F._tornio(o, Transform3D(Basis.IDENTITY, Vector3(0.42, 0.90 - k * 0.18, 0.38)), [[0.0, 0.075], [0.05, 0.065], [0.055, 0.0]], 10, func(_i, _j): return F.OSSO * 0.8)
		F._b(o, Vector3(0.42, 0.90 - k * 0.18, 0.44), Vector3(0.015, 0.11, 0.01), F.NERO)
	for k in 6:
		F._b(o, Vector3(0.42, 0.56 - k * 0.04, 0.385), Vector3(0.20, 0.014, 0.02), F.NERO)
	for x: float in [-0.46, 0.46]:
		for z: float in [-0.24, 0.24]:
			o.tubo([Vector3(x, 0.24, z), Vector3(x * 1.16, 0.0, z * 1.3)], [0.04, 0.022], 6, legno * 0.7, 0.0)
	F._tornio(o, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 1.12, -0.05)), [[0.0, 0.13], [0.06, 0.09], [0.10, 0.0]], 10, func(_i, _j): return F.NERO)
	for e: float in [-1.0, 1.0]:
		o.tubo([Vector3(e * 0.03, 1.18, -0.05), Vector3(e * 0.38, 1.86, -0.12)], [0.014, 0.008], 5, F.OSSO, 0.0)


static func _porta(o: W3DBuilder) -> void:
	var legno := Color(0.115, 0.070, 0.050)
	for e: float in [-1.0, 1.0]:
		F._b(o, Vector3(e * 0.78, 1.36, 0), Vector3(0.24, 2.60, 0.34), legno)
		F._b(o, Vector3(e * 0.68, 1.36, 0.05), Vector3(0.06, 2.50, 0.36), F._k(legno, 1.35))
		F._b(o, Vector3(e * 0.90, 1.36, 0), Vector3(0.05, 2.60, 0.38), F._k(legno, 1.35))
		F._guscio_box(o, Vector3(e * 0.78, 0.30, 0), Vector3(0.32, 0.44, 0.42), 0.04, F._k(legno, 0.85))
		F._guscio_box(o, Vector3(e * 0.78, 2.64, 0), Vector3(0.32, 0.16, 0.42), 0.03, F._k(legno, 1.2))
		for y: float in [0.62, 1.30, 1.98]:
			F._b(o, Vector3(-0.66, y, 0.10), Vector3(0.05, 0.18, 0.10), F.OTTONE)
	F._b(o, Vector3(0, 2.80, 0), Vector3(2.0, 0.20, 0.42), legno)
	F._b(o, Vector3(0, 2.94, 0), Vector3(2.16, 0.08, 0.52), F._k(legno, 1.3))
	F._b(o, Vector3(0, 0.10, 0.02), Vector3(1.9, 0.20, 0.62), CEMENTO)
	F._b(o, Vector3(0, 0.215, 0.62), Vector3(1.0, 0.03, 0.55), Color(0.17, 0.10, 0.06))      # lo zerbino
	for k in 5:
		F._b(o, Vector3(-0.42 + k * 0.21, 0.225, 0.62), Vector3(0.03, 0.03, 0.50), F.NERO)
	for x: float in [-0.94, 0.94]:      # brandelli di carta da parati ai lati: c'era una casa
		for k in 4:
			F._b(o, Vector3(x * (1.06 + k * 0.05), 0.5 + k * 0.52, -0.05), Vector3(0.22 - k * 0.03, 0.46, 0.05), F._k(Color(0.20, 0.17, 0.12), 0.8 + 0.4 * F._h(k, x)), Vector3(0, 0, 0.08 * sin(k * 2.0 + x)))


static func _anta(o: W3DBuilder) -> void:      # si apre dal cardine: l'origine e' li'
	var legno := Color(0.150, 0.085, 0.055)
	F._b(o, Vector3(0.62, 1.25, 0), Vector3(1.24, 2.4, 0.07), legno)
	for s: float in [-1.0, 1.0]:
		for q: Array in [[0.34, 1.90, 0.40, 0.78], [0.90, 1.90, 0.40, 0.78], [0.34, 0.78, 0.40, 0.92], [0.90, 0.78, 0.40, 0.92]]:      # quattro specchi incorniciati
			F._b(o, Vector3(q[0], q[1], s * 0.038), Vector3(q[2], q[3], 0.02), F._k(legno, 1.45))
			F._b(o, Vector3(q[0], q[1], s * 0.045), Vector3(q[2] - 0.08, q[3] - 0.08, 0.02), F._k(legno, 0.55))
			F._b(o, Vector3(q[0], q[1], s * 0.054), Vector3(q[2] - 0.16, q[3] - 0.16, 0.02), F._k(legno, 1.05))
		o.blob(Vector3(1.12, 1.27, s * 0.11), Vector3(0.05, 0.05, 0.05), F.OTTONE * 1.3, 9, 6, 0.0, 0.0)
		F._b(o, Vector3(1.12, 1.22, s * 0.045), Vector3(0.09, 0.26, 0.02), F.OTTONE)
		F._b(o, Vector3(0.62, 1.55, s * 0.045), Vector3(0.20, 0.05, 0.02), F.OTTONE)
	F._b(o, Vector3(0.62, 2.10, 0.085), Vector3(0.05, 0.20, 0.03), F.OTTONE)      # il battente: un sette senza la gamba
	F._b(o, Vector3(0.56, 2.19, 0.085), Vector3(0.16, 0.04, 0.03), F.OTTONE)


static func _palazzo(o: W3DBuilder, m: Vector3, piani: int, finestre: int, seme: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seme
	var h := m.y / piani
	var intonaco := Color(0.235, 0.225, 0.205)
	o.mat = W3DBuilder.M_PLASTER
	F._b(o, Vector3(0, m.y * 0.5, 0), Vector3(m.x, m.y, m.z), intonaco)
	o.mat = W3DBuilder.M_PLAIN
	for p in piani:
		var y := h * p
		F._b(o, Vector3(0, y + h - 0.08, 0), Vector3(m.x + 0.16, 0.14, m.z + 0.16), F._k(CEMENTO, 0.8))
		for lato in 4:
			var largo := m.x if lato % 2 == 0 else m.z
			var fuori := (m.z if lato % 2 == 0 else m.x) * 0.5
			var b := Basis(Vector3.UP, lato * PI * 0.5)
			var n := finestre if lato % 2 == 0 else finestre - 2
			var bx := func(q: Vector3, s: Vector3, c: Color) -> void:
				o.box(Transform3D(b, b * q), s, c, 0.0, 0)
			for i in n:
				if p == 0 and lato == 0 and absi(i * 2 - n + 1) < 2:
					continue
				var x := (i + 0.5) * largo / n - largo * 0.5
				var lw := largo / n * 0.54
				var lh := h * 0.52
				var yc := y + h * 0.50
				var sorte := rng.randf()
				var c: Color = F.VETRO
				if sorte < 0.30:
					c = F.CALDA
				elif sorte < 0.38:
					c = F.FREDDA
				bx.call(Vector3(x, yc, fuori + 0.01), Vector3(lw + 0.14, lh + 0.14, 0.06), F._k(intonaco, 1.35))
				bx.call(Vector3(x, yc, fuori + 0.03), Vector3(lw, lh, 0.06), F.NERO)
				bx.call(Vector3(x, yc, fuori + 0.05), Vector3(lw - 0.07, lh - 0.07, 0.05), c)
				bx.call(Vector3(x, yc, fuori + 0.07), Vector3(0.035, lh, 0.05), F.OSSO * 0.6)
				bx.call(Vector3(x, yc + lh * 0.18, fuori + 0.07), Vector3(lw, 0.03, 0.05), F.OSSO * 0.6)
				bx.call(Vector3(x, yc - lh * 0.5 - 0.09, fuori + 0.10), Vector3(lw + 0.20, 0.06, 0.18), CEMENTO)
				if rng.randf() < 0.45:      # la tapparella mezza giu'
					var q := rng.randf_range(0.25, 0.95)
					bx.call(Vector3(x, yc + lh * 0.5 * (1.0 - q), fuori + 0.085), Vector3(lw - 0.02, lh * q, 0.05), F._k(Color(0.19, 0.17, 0.13), rng.randf_range(0.7, 1.2)))
				elif c.a < 0.9 and rng.randf() < 0.35:      # qualcuno dietro il vetro
					bx.call(Vector3(x + lw * 0.2, yc - lh * 0.16, fuori + 0.082), Vector3(0.24, lh * 0.55, 0.01), F.NERO * 0.6)
					bx.call(Vector3(x + lw * 0.2, yc + lh * 0.20, fuori + 0.082), Vector3(0.13, 0.17, 0.01), F.NERO * 0.6)
				if rng.randf() < 0.22:
					bx.call(Vector3(x + lw * 0.5 + 0.18, yc - 0.12, fuori + 0.16), Vector3(0.30, 0.26, 0.24), F.OSSO * 0.6)      # condizionatore
					bx.call(Vector3(x + lw * 0.5 + 0.18, yc - 0.12, fuori + 0.285), Vector3(0.20, 0.18, 0.01), F.NERO)
				if rng.randf() < 0.4:
					bx.call(Vector3(x + rng.randf_range(-0.3, 0.3), yc - lh * 0.5 - 0.35, fuori + 0.012), Vector3(rng.randf_range(0.05, 0.16), 0.45, 0.02), F._k(intonaco, 0.62))      # colatura
				if p > 0 and lato == 0 and i % 2 == 0:      # balconi: soletta, ringhiera a stecche, panni stesi
					var bw := largo / n * 1.12
					bx.call(Vector3(x, y + 0.12, fuori + 0.42), Vector3(bw, 0.12, 0.84), CEMENTO)
					bx.call(Vector3(x, y + 0.68, fuori + 0.80), Vector3(bw, 0.05, 0.05), F.RUGGINE)
					for e: float in [-1.0, 1.0]:
						bx.call(Vector3(x + e * bw * 0.48, y + 0.68, fuori + 0.42), Vector3(0.04, 0.05, 0.80), F.RUGGINE)
						for k in 4:
							bx.call(Vector3(x + e * bw * 0.48, y + 0.43, fuori + 0.12 + k * 0.2), Vector3(0.025, 0.50, 0.025), F.RUGGINE)
					for k in 9:
						bx.call(Vector3(x - bw * 0.48 + k * bw * 0.12, y + 0.43, fuori + 0.80), Vector3(0.025, 0.50, 0.025), F.RUGGINE)
					if rng.randf() < 0.5:
						for k in 3:
							bx.call(Vector3(x - 0.30 + k * 0.30, y + 0.42, fuori + 0.86), Vector3(0.22, 0.46, 0.02), [F.OSSO * 0.8, F.ROSSO * 0.8, Color(0.10, 0.14, 0.19)][rng.randi() % 3])
	for e: float in [-1.0, 1.0]:      # pluviali
		o.tubo([Vector3(e * (m.x * 0.5 - 0.12), m.y, m.z * 0.5 + 0.09), Vector3(e * (m.x * 0.5 - 0.12), 0.1, m.z * 0.5 + 0.09)], [0.06, 0.06], 7, F.RUGGINE, 0.0)
		F._b(o, Vector3(0, m.y + 0.22, e * (m.z * 0.5)), Vector3(m.x + 0.3, 0.45, 0.24), F._k(CEMENTO, 0.9))
		F._b(o, Vector3(e * (m.x * 0.5), m.y + 0.22, 0), Vector3(0.24, 0.45, m.z + 0.3), F._k(CEMENTO, 0.9))
	# il tetto: guaina a strisce, vano scala, cisterna sui piedi, ventole, antenne, parabola
	for k in 9:
		F._b(o, Vector3(-m.x * 0.5 + (k + 0.5) * m.x / 9.0, m.y + 0.02, 0), Vector3(m.x / 9.0 - 0.03, 0.04, m.z - 0.2), F._k(Color(0.115, 0.115, 0.125), 0.8 + 0.4 * F._h(k, seme)))
	var vs := Vector3(-m.x * 0.27, m.y, -m.z * 0.20)
	F._b(o, vs + Vector3(0, 0.75, 0), Vector3(1.7, 1.5, 1.5), intonaco)
	F._b(o, vs + Vector3(0, 1.55, 0.1), Vector3(1.95, 0.10, 1.9), CEMENTO)
	F._b(o, vs + Vector3(0, 0.62, 0.77), Vector3(0.72, 1.2, 0.04), F.NERO)
	F._b(o, vs + Vector3(0, 0.62, 0.79), Vector3(0.62, 1.1, 0.04), F.CALDA)
	var ci := Vector3(m.x * 0.28, m.y, -m.z * 0.20)
	for k in 4:
		o.tubo([ci + Vector3(0.6 * (1 if k % 2 else -1), 0, 0.6 * (1 if k > 1 else -1)), ci + Vector3(0.45 * (1 if k % 2 else -1), 0.7, 0.45 * (1 if k > 1 else -1))], [0.06, 0.06], 5, F.FERRO, 0.0)
	F._tornio(o, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), ci + Vector3(0, 0.65, 0)), [[0.0, 0.0], [0.0, 0.74], [0.45, 0.78], [0.50, 0.81], [0.55, 0.78], [1.05, 0.78], [1.10, 0.81], [1.15, 0.76], [1.60, 0.10], [1.70, 0.0]], 18, func(i, j): return F._k(F.RUGGINE if i < 7 else F.FERRO, 0.75 + 0.35 * F._h(j, i)))
	for k in 3:
		var q := Vector3(m.x * (0.05 + k * 0.15), m.y, m.z * 0.24)
		F._guscio_box(o, q + Vector3(0, 0.30, 0), Vector3(0.88, 0.60, 0.88), 0.05, F.FERRO * 1.7)
		o.cyl(Transform3D(Basis.IDENTITY, q + Vector3(0, 0.59, 0)), 0.32, 0.32, 0.04, 14, F.NERO, 0.0)
		for i in 5:
			F._b(o, q + Vector3(sin(i * 1.257 + k) * 0.15, 0.645, cos(i * 1.257 + k) * 0.15), Vector3(0.10, 0.02, 0.26), F.OSSO * 0.55, Vector3(0, i * 1.257 + k, 0))
	for k in 3:
		var q := Vector3(-m.x * 0.02 - k * 1.1, m.y, m.z * (0.32 - 0.1 * k))
		o.tubo([q, q + Vector3(0.03, 2.2 - k * 0.4, 0)], [0.03, 0.02], 5, F.FERRO * 1.5, 0.0)
		for a in 5:
			F._b(o, q + Vector3(0.03, 1.0 + a * 0.22, 0), Vector3(0.95 - a * 0.13, 0.025, 0.025), F.FERRO * 1.5, Vector3(0, k * 0.4, 0))
	F._tornio(o, Transform3D(Basis.from_euler(Vector3(-0.6, 0.5, 0)), Vector3(m.x * 0.42, m.y + 0.75, m.z * 0.40)), [[0.0, 0.0], [0.04, 0.22], [0.14, 0.42], [0.16, 0.42], [0.05, 0.2]], 14, func(_i, _j): return F.OSSO * 0.8)
	# il portone
	F._b(o, Vector3(0, 1.05, m.z * 0.5 + 0.04), Vector3(1.75, 2.15, 0.12), F.NERO)
	for s: float in [-0.40, 0.40]:
		F._b(o, Vector3(s, 1.10, m.z * 0.5 + 0.10), Vector3(0.70, 1.80, 0.04), F.CALDA)
		for y: float in [0.62, 1.10, 1.58]:
			F._b(o, Vector3(s, y, m.z * 0.5 + 0.13), Vector3(0.72, 0.03, 0.03), F.FERRO)
	F._b(o, Vector3(1.10, 1.25, m.z * 0.5 + 0.05), Vector3(0.26, 0.46, 0.06), F.OTTONE)      # il citofono
	F._b(o, Vector3(0, 2.34, m.z * 0.5 + 0.60), Vector3(2.6, 0.12, 1.3), CEMENTO)
	F._b(o, Vector3(0, 0.12, m.z * 0.5 + 0.5), Vector3(2.2, 0.22, 0.9), CEMENTO)
