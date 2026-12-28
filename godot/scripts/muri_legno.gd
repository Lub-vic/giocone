class_name MuriLegno
extends RefCounted
## I MURI DI LEGNO, GRAFICA NUOVA: i tronchi delle case della foresta e della vetta, le tavole delle palafitte. Un tronco e'
## un tronco (continua da una cella all'altra, con le spaccature e la corteccia rimasta), un'asse e' un'asse. Le tinte sono
## quelle della scena dell'area (look_colore_muri, look_tinte_muri).

const OSSO := Color(0.42, 0.38, 0.30)
const NERO := Color(0.014, 0.012, 0.016)
const SPAGO := Color(0.17, 0.13, 0.085)


static func h(x: float, y: float, s := 0.0) -> float:
	return InterniStile.h(x, y, s)


static func nz(x: float, y: float, s := 0.0) -> float:
	return InterniStile.nz(x, y, s)


static func k(c: Color, f: float) -> Color:
	return InterniStile.k(c, f)


static func cella(tp: String, c: Vector2i, facce: Array, muro: Dictionary, col: Color, acc: Color, wb: W3DBuilder, ob: W3DBuilder, luci: Array) -> void:
	var o := Transform3D(Basis.IDENTITY, Vector3(c.x + 0.5, 0, c.y + 0.5))
	wb.mat = CasaNuova.PIETRA
	wb.box(o * Transform3D(Basis.IDENTITY, Vector3(0, 1.26, 0)), Vector3(0.78 if not facce.is_empty() else 1.0, 2.52, 0.78 if not facce.is_empty() else 1.0), k(col, 0.16), 0.03)
	_cima(wb, c, facce, col)
	for f: Array in facce:
		var t: Transform3D = f[0]
		var i := int(f[1])
		var lato: Vector2i = f[2]
		var s := float(lato.x * 3 + lato.y * 5) + (c.y if lato.x == 0 else c.x) * 7.0
		if lato.y < 0:      # la camera non la vede mai
			wb.mat = CasaNuova.PIETRA
			wb.quad(t * Vector3(-0.5, 2.5, 0), t * Vector3(0.5, 2.5, 0), t * Vector3(0.5, 0, 0), t * Vector3(-0.5, 0, 0), k(col, 0.4))
			continue
		var finestra := lato == Vector2i(0, 1) and posmod(i, 3) == 1 and CasaNuova._finestra_qui(c)
		var d := Vector2i(1, 0) if lato.x == 0 else Vector2i(0, 1)
		var testa := not muro.has(c + d) and not muro.has(c - d)
		if tp == "tronchi":
			if testa:
				_teste(wb, t, s, col)
			else:
				_tronchi(wb, t, s, col, finestra)
		else:
			_tavole(wb, t, s, col, finestra)
		CasaNuova.trave(wb, t, Vector3(-0.5, 2.56, -0.02), Vector3(0.5, 2.56, -0.02), 0.26, 0.24, k(acc, 1.05), i * 3.0 + s)
		if finestra:
			CasaNuova._finestra(wb, ob, t, i, k(acc, 1.05))
			luci.append([t * Vector3(0, 1.75, 0.9), 0.16, Color(0.50, 0.60, 0.80)])
		elif not testa and lato == Vector2i(0, 1) and posmod(i, 3) == 0 and not CasaNuova.occupate.has(c + lato):
			_appeso(ob, t, h(i, s, 131), tp == "tavole")
	wb.mat = 0
	ob.mat = 0


## vista dall'alto: assi grezze per il lungo, scure, qualcuna spaccata
static func _cima(b: W3DBuilder, c: Vector2i, facce: Array, col: Color) -> void:
	var lungo := facce.is_empty() or (facce[0][2] as Vector2i).x == 0
	var f := 0.42 if not facce.is_empty() else 0.20
	for q in 3:
		var hq := h(c.x * 3 + q, c.y, 132)
		var z := (q - 1) * 0.31
		var g := Transform3D(Basis.IDENTITY if lungo else Basis(Vector3.UP, PI * 0.5), Vector3(c.x + 0.5, 2.60 + 0.035 * hq, c.y + 0.5))
		CasaNuova.trave(b, g, Vector3(-0.5, 0, z), Vector3(0.5, 0, z), 0.30, 0.09, k(col, f * (0.8 + 0.4 * hq)), c.x * 5.0 + c.y * 3.0 + q)


# ------------------------------------------------------------------ tronchi
static func _tronchi(b: W3DBuilder, t: Transform3D, s: float, col: Color, finestra: bool) -> void:
	var p0 := t * Vector3.ZERO
	var asse := t.basis.x.normalized()
	var w0 := p0.x * absf(asse.x) + p0.z * absf(asse.z)
	var verso := asse.x + asse.z
	for r in 7:
		if finestra and r >= 2 and r <= 5:
			continue
		var y := 0.20 + r * 0.37
		var giri: Array = []
		for q in 4:
			var u := -0.5 + q / 3.0
			var w := w0 + u * verso
			var ra := 0.205 * (0.90 + 0.20 * nz(w * 0.9, r * 7.0, s))
			var cy := y + 0.05 * (nz(w * 0.35, r * 5.0, s + 3) - 0.5)
			var g: Array = []
			for a: float in [-1.75, -1.0, -0.42, 0.12, 0.70, 1.55]:
				var rr := ra * (1.0 + 0.10 * (h(roundf(w * 3.0), a, r + s) - 0.5))
				g.append(t * Vector3(u, cy + sin(a) * rr, -0.075 + cos(a) * rr))
			giri.append(g)
		b.mat = CasaNuova.LEGNO
		b.grain = asse
		var c0 := k(col, 0.74 + 0.42 * h(r, s, 133))
		for q in 3:
			var w := w0 + (-0.33 + q / 3.0) * verso
			for v in 5:
				var cc := k(c0, [0.55, 0.82, 1.0, 1.16, 1.02][v] * (0.94 + 0.12 * h(w * 3.0, v, r)))
				if nz(w * 1.4, v * 0.8 + r * 3.0, s + 5) > 0.64:      # dove e' rimasta la corteccia
					cc = Color(cc.r * 0.55, cc.g * 0.56, cc.b * 0.60)
				if r < 2:      # il piede marcisce
					cc = cc.lerp(Color(cc.r * 0.55, cc.g * 0.68, cc.b * 0.50), 0.55 - 0.3 * r)
				var fuori: Vector3 = (giri[q][v] + giri[q][v + 1]) * 0.5 - t * Vector3(-0.33 + q / 3.0, y, -0.12)
				SotterraneiNuovi._f(b, giri[q][v], giri[q + 1][v], giri[q + 1][v + 1], giri[q][v + 1], fuori, cc)
		b.grain = Vector3.ZERO
		if h(r, w0, 134) < 0.55:      # la spaccatura del legno secco
			var x := (h(r, w0, 135) - 0.5) * 0.5
			b.mat = CasaNuova.COTTO
			b.box(t * Transform3D(Basis(Vector3.BACK, (h(w0, r, 136) - 0.5) * 0.12), Vector3(x, y + 0.02, 0.118)), Vector3(0.34 + 0.2 * h(r, w0, 137), 0.016, 0.02), k(col, 0.16), 0.0, 32)
		if r < 6 and not (finestra and r >= 1 and r <= 5):      # muschio e argilla nelle fughe
			b.mat = CasaNuova.PIETRA
			var mu := Color(0.082, 0.092, 0.052).lerp(Color(0.135, 0.118, 0.092), nz(w0 * 0.5, r, 8))
			for q in 3:
				var x := -0.33 + q / 3.0
				b.box(t * Transform3D(Basis(Vector3.BACK, (h(w0 + q, r, 138) - 0.5) * 0.15), Vector3(x, y + 0.185, 0.0)), Vector3(0.36, 0.09, 0.10 + 0.04 * h(q, w0, r)), k(mu, 0.8 + 0.4 * h(q + w0, r, 139)), 0.04, 40)
	if finestra:
		for y: float in [0.79, 2.18]:
			CasaNuova.trave(b, t, Vector3(-0.5, y, 0.0), Vector3(0.5, y, 0.0), 0.18, 0.19, k(col, 0.9), w0 + y)


## la fine di un muro: le teste tagliate dei tronchi, una sull'altra
static func _teste(b: W3DBuilder, t: Transform3D, s: float, col: Color) -> void:
	for r in 7:
		for e: float in [-0.26, 0.26]:
			var ra := 0.19 + 0.03 * h(r, e, s)
			b.mat = CasaNuova.LEGNO
			b.grain = t.basis.z
			b.cyl(t * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(e, 0.20 + r * 0.37, -0.12)), ra, ra * 0.95, 0.20 + 0.07 * h(r, e, 141), 8, k(col, 0.8 + 0.3 * h(r, e, 142)), 0.08, false)
			b.grain = Vector3.ZERO
			b.mat = CasaNuova.COTTO
			for q in 2:      # il taglio, piu' chiaro, col cuore scuro
				var g := t * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(e, 0.20 + r * 0.37, 0.078 + 0.07 * h(r, e, 141) + 0.004 * q))
				for v in 8:
					var a := TAU * v / 8.0
					var a1 := TAU * (v + 1) / 8.0
					var rr := ra * (0.95 if q == 0 else 0.42)
					SotterraneiNuovi._f(b, g * Vector3.ZERO, g * Vector3(cos(a) * rr, 0, sin(a) * rr), g * Vector3(cos(a1) * rr, 0, sin(a1) * rr), g * Vector3.ZERO, t.basis.z, k(col, 1.25 if q == 0 else 0.75))


# ------------------------------------------------------------------ tavole
static func _tavole(b: W3DBuilder, t: Transform3D, s: float, col: Color, finestra: bool) -> void:
	var p0 := t * Vector3.ZERO
	var w0 := p0.x * absf(t.basis.x.x) + p0.z * absf(t.basis.x.z)
	for q in 5:
		var hq := h(w0 * 5.0 + q, s, 143)
		if hq < 0.05 and not finestra:      # manca: dietro c'e' il buio
			continue
		var x := -0.4 + q * 0.2
		var tratti: Array = [[0.0, 0.84], [2.10, 2.46]] if finestra else [[0.0, 2.46 - (0.35 * h(q, w0, 144) if hq > 0.93 else 0.0)]]
		for tr: Array in tratti:
			_asse(b, t, x, tr[0], tr[1], 0.093 + 0.008 * hq, 0.03 + 0.05 * h(q, w0, 145), (h(q, w0, 146) - 0.5) * (0.045 if not finestra else 0.0), k(col, 0.72 + 0.55 * h(w0 * 5.0 + q, s, 147)), w0 * 5.0 + q)
	if not finestra:
		for y: float in [0.62, 1.90]:      # le traverse, inchiodate storte
			CasaNuova.trave(b, t, Vector3(-0.5, y, 0.105), Vector3(0.5, y, 0.105), 0.07, 0.15, k(col, 0.62), w0 * 3.0 + y)
			b.mat = CasaNuova.COTTO
			for q in 2:
				b.box(t * Transform3D(Basis.IDENTITY, Vector3(-0.28 + q * 0.6, y + 0.02, 0.145)), Vector3(0.03, 0.03, 0.03), Color(0.09, 0.055, 0.035), 0.0, 32)
		if h(w0, s, 148) < 0.22:      # la toppa
			CasaNuova.trave(b, t, Vector3(-0.42, 0.95, 0.125), Vector3(0.44, 1.52, 0.125), 0.05, 0.19, k(col, 1.15), w0 + s)
	# le alghe che pendono dalla banchina
	b.mat = CasaNuova.COTTO
	for q in 4:
		var hq := h(w0 * 4.0 + q, s, 149)
		if hq > 0.42:
			continue
		var x := -0.4 + q * 0.26
		var giu := 0.25 + hq * 1.3
		var z := 0.135
		SotterraneiNuovi._f(b, t * Vector3(x - 0.05, 2.46, z), t * Vector3(x + 0.05, 2.46, z), t * Vector3(x + 0.035 + 0.04 * hq, 2.46 - giu * 0.55, z + 0.02), t * Vector3(x - 0.03, 2.46 - giu * 0.6, z + 0.02), t.basis.z, Color(0.062, 0.078, 0.040))
		SotterraneiNuovi._f(b, t * Vector3(x - 0.03, 2.46 - giu * 0.6, z + 0.02), t * Vector3(x + 0.035 + 0.04 * hq, 2.46 - giu * 0.55, z + 0.02), t * Vector3(x + 0.02, 2.46 - giu, z), t * Vector3(x + 0.015, 2.46 - giu, z), t.basis.z, Color(0.048, 0.062, 0.034))


## un'asse in piedi: davanti, i fianchi smussati e la testa; in basso l'acqua l'ha annerita
static func _asse(b: W3DBuilder, t: Transform3D, x: float, y0: float, y1: float, me: float, z: float, storta: float, col: Color, s: float) -> void:
	var giri: Array = []
	var toni: Array = []
	var ys := [y0, lerpf(y0, y1, 0.16), lerpf(y0, y1, 0.34), lerpf(y0, y1, 0.70), y1]
	for y: float in ys:
		var cx := x + storta * (y - 1.2) + 0.012 * (h(s, y, 151) - 0.5)
		var zz := z + 0.03 * (nz(y * 1.1, s, 152) - 0.5)
		giri.append([t * Vector3(cx - me, y, zz - 0.09), t * Vector3(cx - me * 0.86, y, zz), t * Vector3(cx + me * 0.86, y + 0.02 * (h(s, 1, 153) - 0.5), zz), t * Vector3(cx + me, y, zz - 0.09)])
		var acqua := smoothstep(0.85 + 0.25 * nz(s * 0.23, 2.0, 9), 0.15, y)
		toni.append(col.lerp(Color(col.r * 0.32, col.g * 0.42, col.b * 0.36), acqua))
	b.mat = CasaNuova.LEGNO
	b.grain = t.basis.y
	for i in ys.size() - 1:
		for v in 3:
			var f: float = [0.62, 1.0, 0.78][v]
			var a: Vector3 = giri[i][v]
			var e: Vector3 = giri[i][v + 1]
			var e1: Vector3 = giri[i + 1][v + 1]
			var a1: Vector3 = giri[i + 1][v]
			var fu: Vector3 = [-t.basis.x + t.basis.z * 0.3, t.basis.z, t.basis.x + t.basis.z * 0.3][v]
			var g := k(toni[i], f)
			var g1 := k(toni[i + 1], f)
			if (e - a).cross(a1 - a).dot(fu) < 0.0:      # come tri(): il davanti e' in senso orario
				b.tri3(a, e, e1, g, g, g1)
				b.tri3(a, e1, a1, g, g1, g1)
			else:
				b.tri3(a, e1, e, g, g1, g)
				b.tri3(a, a1, e1, g, g1, g1)
	var cima: Array = giri[-1]
	SotterraneiNuovi._f(b, cima[0], cima[1], cima[2], cima[3], t.basis.y, k(col, 1.3))
	b.grain = Vector3.ZERO


# ------------------------------------------------------------------ cio' che ci hanno appeso
static func _appeso(o: W3DBuilder, t: Transform3D, a: float, palude: bool) -> void:
	var fu := t.basis.z
	o.mat = SotterraneiNuovi.LISCIO
	if a < 0.34 and not palude:      # il cranio del cervo
		var p := t * Vector3(0, 1.62, 0.24)
		SotterraneiNuovi._teschio(o, p, fu, 0.30)
		o.box(Transform3D(t.basis * Basis(Vector3.RIGHT, 0.5), p + fu * 0.12 - Vector3(0, 0.17, 0)), Vector3(0.10, 0.26, 0.10), k(OSSO, 0.9), 0.03)
		for e: float in [-1.0, 1.0]:
			var q := [Vector3(e * 0.08, 1.74, 0.20), Vector3(e * 0.27, 1.92, 0.24), Vector3(e * 0.36, 2.16, 0.22), Vector3(e * 0.30, 2.36, 0.26)]
			for v in 3:
				SotterraneiNuovi._asta(o, t * q[v], t * q[v + 1], 0.034 - v * 0.008, 0.026 - v * 0.008, k(OSSO, 0.72), 4)
			SotterraneiNuovi._asta(o, t * q[1], t * Vector3(e * 0.20, 2.12, 0.30), 0.022, 0.006, k(OSSO, 0.72), 4)
			SotterraneiNuovi._asta(o, t * q[2], t * Vector3(e * 0.47, 2.32, 0.24), 0.020, 0.006, k(OSSO, 0.72), 4)
	elif a < 0.62:      # il pupazzo di rametti e spago, contro il malocchio
		var ra := Color(0.12, 0.085, 0.055)
		SotterraneiNuovi._asta(o, t * Vector3(0, 2.44, 0.14), t * Vector3(0, 1.98, 0.17), 0.008, 0.008, SPAGO, 3)
		for q: Array in [[Vector3(0, 2.0, 0.17), Vector3(0.02, 1.40, 0.17)], [Vector3(-0.24, 1.86, 0.18), Vector3(0.25, 1.80, 0.18)], [Vector3(0.0, 1.42, 0.17), Vector3(-0.17, 1.02, 0.18)], [Vector3(0.02, 1.42, 0.17), Vector3(0.19, 1.04, 0.18)], [Vector3(-0.12, 1.98, 0.18), Vector3(0.10, 1.72, 0.18)], [Vector3(0.12, 1.97, 0.18), Vector3(-0.10, 1.71, 0.18)]]:
			SotterraneiNuovi._asta(o, t * q[0], t * q[1], 0.021, 0.013, ra, 4)
		o.box(t * Transform3D(Basis(Vector3.BACK, 0.6), Vector3(0, 1.84, 0.185)), Vector3(0.09, 0.09, 0.05), SPAGO, 0.03)
	elif a < 0.86 and palude:      # il pesce secco: testa, lisca e coda
		for q in 3:
			var x := -0.24 + q * 0.24
			var y := 1.92 - 0.1 * (q % 2)
			SotterraneiNuovi._asta(o, t * Vector3(x, 2.44, 0.14), t * Vector3(x, y, 0.19), 0.007, 0.007, SPAGO, 3)
			o.box(t * Transform3D(Basis(Vector3.BACK, 0.78), Vector3(x, y - 0.06, 0.19)), Vector3(0.10, 0.10, 0.05), k(OSSO, 0.7), 0.03)
			SotterraneiNuovi._asta(o, t * Vector3(x, y - 0.1, 0.19), t * Vector3(x, y - 0.52, 0.19), 0.013, 0.008, k(OSSO, 0.85), 3)
			for v in 4:
				o.box(t * Transform3D(Basis.IDENTITY, Vector3(x, y - 0.18 - v * 0.075, 0.19)), Vector3(0.15 - v * 0.028, 0.018, 0.02), k(OSSO, 0.8), 0.0)
			o.box(t * Transform3D(Basis(Vector3.BACK, 0.78), Vector3(x, y - 0.55, 0.19)), Vector3(0.07, 0.07, 0.015), k(OSSO, 0.6), 0.0)
	o.mat = 0
