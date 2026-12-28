class_name CasaNuova
extends RefCounted
## LE CASE DENTRO, GRAFICA NUOVA (Impostazioni > GRAFICA, scripts/materia.gd): pavimenti e muri a pezzi veri invece che
## disegnati. Assi una per una con spigoli e chiodi, mattonelle posate a mano, intonaco che si stacca e lascia vedere i mattoni,
## travi squadrate con l'ascia. Tinte e misure sono quelle della scena dell'area (look_*): qui cambia solo la forma.

const LEGNO := 10      # legno con la vena nel verso del pezzo (w3d.gdshader)
const COTTO := 8
const PIETRA := 6

static var accesa := false      # deciso quando si costruisce l'area (W3DSkin._rebuild_static)


static var occupate: Dictionary = {}      # celle con un mobile o una lanterna: niente finestra li' dietro
static var celle: Dictionary = {}         # il pavimento della casa


## una finestra sta solo in un muro verso fuori, in mezzo alla parete: mai sullo stipite di un passaggio
static func _finestra_qui(c: Vector2i) -> bool:
	for v in 3:
		if occupate.has(c + Vector2i(0, v)) or celle.has(c - Vector2i(0, v + 1)):
			return false
	for x in [-1, 1]:
		if celle.has(c + Vector2i(x, 0)):
			return false
	return celle.has(c + Vector2i(-1, 1)) or celle.has(c + Vector2i(1, 1))


## tutti gli interni con un aspetto loro (look_pavimento); Castel Malora ha pezzi e luci suoi e resta com'e'
static func voluta(_area: String, look: Dictionary) -> bool:
	return InterniStile.attivo(look) and not look.has("malora")


static func h(x: float, y: float, s := 0.0) -> float:
	return InterniStile.h(x, y, s)


static func nz(x: float, y: float, s := 0.0) -> float:
	return InterniStile.nz(x, y, s)


static func k(c: Color, f: float) -> Color:
	return InterniStile.k(c, f)


# ------------------------------------------------------------------ pavimenti
## i tratti continui di pavimento di una riga di celle: [[x0, x1], ...]
static func _tratti(celle: Dictionary) -> Dictionary:
	var righe := {}
	for c: Vector2i in celle:
		if not righe.has(c.y):
			righe[c.y] = []
		(righe[c.y] as Array).append(c.x)
	for y: int in righe:
		var xs: Array = righe[y]
		xs.sort()
		var t: Array = []
		for x: int in xs:
			if not t.is_empty() and t[-1][1] == x:
				t[-1][1] = x + 1
			else:
				t.append([x, x + 1])
		righe[y] = t
	return righe


## un pezzo posato: faccia di sopra un poco storta, quattro smussi che scendono nella fuga
static func _posato(b: W3DBuilder, x0: float, z0: float, x1: float, z1: float, y: float, storto: float, smusso: float, col: Color, s: float) -> void:
	var p: Array = []
	var g: Array = []
	var n := 0
	for q: Vector2 in [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]:
		var verso := Vector2(1.0 if n == 0 or n == 3 else -1.0, 1.0 if n < 2 else -1.0) * smusso
		p.append(Vector3(q.x + verso.x, y + (h(s, n, 71) - 0.5) * storto, q.y + verso.y))
		g.append(Vector3(q.x, 0.0, q.y))
		n += 1
	b.quad(p[0], p[1], p[2], p[3], col)
	for i in 4:
		var j := (i + 1) % 4
		b.quad(g[i], g[j], p[j], p[i], k(col, 0.76))


static func assi(b: W3DBuilder, celle: Dictionary, col: Color) -> void:
	var righe := _tratti(celle)
	for y: int in righe:
		for t: Array in righe[y]:
			b.mat = PIETRA
			InterniStile._q(b, t[0], y, t[1], y + 1, -0.01, k(col, 0.32))
			b.mat = LEGNO
			b.grain = Vector3.RIGHT
			var tagli := [0.0, 0.30 + 0.09 * h(y, 1, 72), 0.63 + 0.09 * h(y, 2, 72), 1.0]      # tre assi per cella, nessuna larga uguale
			for r in 3:
				var x := float(t[0]) - 2.6 * h(y, r, 73)
				var i := 0
				while x < t[1]:
					var x2 := x + 1.7 + 1.9 * h(x, y * 3 + r, 74)
					if t[1] - x2 < 0.5:
						x2 = t[1]
					var a := maxf(x, t[0])
					var s: float = y * 31.0 + r * 7.0 + i
					var tono := (0.90 + 0.20 * h(s, 0, 75)) * (0.88 + 0.24 * nz(a * 0.3, y * 0.3, 5))
					var cc := k(col, tono)
					cc = cc.lerp(Color(cc.v, cc.v, cc.v) * 0.8, 0.14 * h(s, 1, 75))      # legno piu' vecchio: piu' spento
					cc.a = 1.0
					var z0: float = y + tagli[r] + 0.012
					var z1: float = y + tagli[r + 1] - 0.012
					var alto := 0.022 + 0.022 * h(s, 2, 75)
					if x2 - a > 0.05:
						_posato(b, a + 0.012, z0, x2 - 0.012, z1, alto, 0.018, 0.016, cc, s)
						for e: float in [a + 0.09, x2 - 0.09]:      # i chiodi
							for z: float in [z0 + 0.07, z1 - 0.07]:
								InterniStile._q(b, e - 0.016, z - 0.016, e + 0.016, z + 0.016, alto + 0.012, k(col, 0.45))
						if h(s, 3, 75) < 0.22 and x2 - a > 1.0:      # la fessura che si apre dal capo
							var lung := 0.5 + 0.5 * h(s, 4, 75)
							var zz := lerpf(z0, z1, 0.35 + 0.3 * h(s, 5, 75))
							b.tri(Vector3(a + 0.02, alto + 0.011, zz - 0.02), Vector3(a + lung, alto + 0.011, zz), Vector3(a + 0.02, alto + 0.011, zz + 0.02), k(col, 0.38))
					x = x2
					i += 1
			b.grain = Vector3.ZERO


static func cotto(b: W3DBuilder, celle: Dictionary, col: Color) -> void:
	var righe := _tratti(celle)
	for y: int in righe:
		for t: Array in righe[y]:
			b.mat = PIETRA
			InterniStile._q(b, t[0], y, t[1], y + 1, 0.0, k(col.lerp(Color(col.v, col.v, col.v), 0.5), 0.5))      # la malta
			b.mat = COTTO
			for r in 3:
				var z0 := y + r / 3.0
				var i := 0
				var x := float(t[0]) - (0.3333 if (y * 3 + r) % 2 == 0 else 0.0)
				while x < t[1] - 0.02:
					var a := maxf(x, t[0])
					var e := minf(x + 0.6667, t[1])
					var s: float = (y * 3 + r) * 37.0 + i + t[0] * 5.0
					var tono := (0.89 + 0.22 * h(s, 0, 76)) * (0.87 + 0.26 * nz(a * 0.35, z0 * 0.35, 5))
					var cc := k(col, tono)
					if h(s, 1, 76) < 0.10:      # cotta troppo, quasi nera
						cc = k(cc, 0.8)
					var f := 0.016 + 0.012 * h(s, 2, 76)
					var alto := 0.026 + 0.022 * h(s, 3, 76)
					if h(s, 4, 76) < 0.07 and e - a > 0.5:      # spaccata in due, le meta' non sono piu' alla pari
						var m := lerpf(a, e, 0.35 + 0.3 * h(s, 5, 76))
						_posato(b, a + f, z0 + f, m - 0.008, z0 + 0.3333 - f, alto, 0.03, 0.02, cc, s)
						_posato(b, m + 0.014, z0 + f, e - f, z0 + 0.3333 - f, alto * 0.55, 0.03, 0.02, k(cc, 0.86), s + 0.5)
					else:
						_posato(b, a + f, z0 + f, e - f, z0 + 0.3333 - f, alto, 0.014, 0.022, cc, s)
					x += 0.6667
					i += 1


# ------------------------------------------------------------------ legname
## trave squadrata con l'ascia fra due punti (spazio di t): spigoli smussati, un poco piu' grossa da una parte, testa piu' chiara
static func trave(b: W3DBuilder, t: Transform3D, da: Vector3, a: Vector3, largo: float, alto: float, col: Color, s: float) -> void:
	var asse := (a - da).normalized()
	var su := Vector3.BACK if absf(asse.z) < 0.7 else Vector3.UP
	var lato := asse.cross(su).normalized()
	su = lato.cross(asse).normalized()
	var giri: Array = []
	var n := 4
	for i in n:
		var f := float(i) / (n - 1)
		var cen := da.lerp(a, f)
		var gl := largo * 0.5 * (0.92 + 0.16 * h(s, i, 81))
		var ga := alto * 0.5 * (0.92 + 0.16 * h(s, i, 82))
		var g: Array = []
		for q: Vector2 in [Vector2(1, 0.62), Vector2(0.62, 1), Vector2(-0.62, 1), Vector2(-1, 0.62), Vector2(-1, -0.62), Vector2(-0.62, -1), Vector2(0.62, -1), Vector2(1, -0.62)]:
			g.append(t * (cen + lato * q.x * gl + su * q.y * ga))
		giri.append(g)
	b.mat = LEGNO
	b.grain = (t.basis * asse).normalized()
	for i in n - 1:
		for q in 8:
			var w := (q + 1) % 8
			b.quad(giri[i][q], giri[i + 1][q], giri[i + 1][w], giri[i][w], k(col, (1.0 if q % 2 == 1 else 1.12) * (0.96 + 0.08 * h(s, i * 8 + q, 83))))
	for capo in 2:
		var g: Array = giri[0 if capo == 0 else n - 1]
		for q in range(1, 7):
			if capo == 0:
				b.tri(g[0], g[q], g[q + 1], k(col, 1.5))
			else:
				b.tri(g[0], g[q + 1], g[q], k(col, 1.5))
	b.grain = Vector3.ZERO


# ------------------------------------------------------------------ muri
## quanto manca d'intonaco in un punto del muro (sopra 0 = caduto)
static func _caduto(u: float, y: float, s: float) -> float:
	return nz(u * 0.75, y * 0.9, 84 + s) * 0.62 + nz(u * 2.3, y * 2.3, 85 + s) * 0.38 - 0.66 + 0.10 * smoothstep(1.0, 0.0, y)


static func cella(c: Vector2i, facce: Array, col: Color, acc: Color, wb: W3DBuilder, ob: W3DBuilder, luci: Array) -> void:
	var o := Transform3D(Basis.IDENTITY, Vector3(c.x + 0.5, 0, c.y + 0.5))
	var matt := Color(0.24, 0.125, 0.085).lerp(k(col, 0.6), 0.55)
	wb.mat = PIETRA
	wb.box(o * Transform3D(Basis.IDENTITY, Vector3(0, 1.28, 0)), Vector3(0.86, 2.56, 0.86), k(matt, 0.4), 0.05)      # il cuore, buio
	# in cima: pietre a secco oltre la trave di banchina (visto dall'alto il muro e' un muro, non una striscia nera)
	for q in 5:
		var hq := h(c.x * 5 + q, c.y, 86)
		var hr := h(c.x * 5 + q, c.y, 90)
		var p := Vector2(0.5, 0.5) if q == 4 else Vector2(0.29 + 0.42 * (q % 2), 0.29 + 0.42 * (q / 2)) + Vector2(hq - 0.5, hr - 0.5) * 0.08
		wb.rock(Vector3(c.x + p.x, 2.48 + 0.04 * hr, c.y + p.y), Vector3(0.38 + 0.10 * hq, 0.16 + 0.10 * hr, 0.36 + 0.10 * hr), k(col, 0.17 + 0.13 * hq), 0.05, 0.12, (hr - 0.5) * 0.5)
	if facce.is_empty():
		return
	for f: Array in facce:
		var t: Transform3D = f[0]
		var i := int(f[1])
		var lato: Vector2i = f[2]
		var s := float(lato.x * 3 + lato.y * 5) + (c.y if lato.x == 0 else c.x) * 7.0
		var finestra := lato == Vector2i(0, 1) and posmod(i, 3) == 1 and _finestra_qui(c)
		_mattoni(wb, t, i, s, matt)
		_intonaco(wb, t, i, s, col, finestra)
		# lo zoccolo, la catena a mezz'altezza, la banchina in cima
		trave(wb, t, Vector3(-0.5, 0.13, 0.05), Vector3(0.5, 0.13, 0.05), 0.24, 0.15, k(acc, 0.85), i * 3.0 + s)
		if not finestra:
			trave(wb, t, Vector3(-0.5, 1.72, 0.03), Vector3(0.5, 1.72, 0.03), 0.15, 0.12, acc, i * 3.0 + s + 1.0)
		trave(wb, t, Vector3(-0.5, 2.56, -0.04), Vector3(0.5, 2.56, -0.04), 0.24, 0.26, k(acc, 1.15), i * 3.0 + s + 2.0)
		if posmod(i, 3) == 0:
			trave(wb, t, Vector3(0, 0.05, 0.06), Vector3(0, 2.6, 0.06), 0.22, 0.17, k(acc, 1.05), i + s)
			for v in [-1.0, 1.0]:      # le saette che tengono la banchina
				if h(i, v + s, 88) < 0.75:
					trave(wb, t, Vector3(0.06 * v, 1.86, 0.07), Vector3(0.46 * v, 2.44, 0.07), 0.12, 0.10, k(acc, 0.95), i + s + v)
		if finestra:
			_finestra(wb, ob, t, i, acc)
			luci.append([t * Vector3(0, 1.75, 0.9), 0.16, Color(0.50, 0.60, 0.80)])
	wb.mat = 0


static func _mattoni(b: W3DBuilder, t: Transform3D, i: int, s: float, col: Color) -> void:
	b.mat = COTTO
	for r in 11:
		var y := 0.28 + r * 0.2
		for q in 2:
			var u := (q - 0.25 if r % 2 == 0 else q + 0.0) * 0.5 - 0.125
			if _caduto(i + u, y, s) < -0.16:      # sta sotto l'intonaco: non si vedra' mai
				continue
			var hq := h(i * 2 + q, r, s)
			b.box(t * Transform3D(Basis.IDENTITY, Vector3(u, y, -0.085 + 0.03 * hq)), Vector3(0.46, 0.165, 0.12), k(col, 0.9 + 0.3 * hq), 0.04)


## la pelle d'intonaco: gobbe a mano, fumo in alto, umido in basso; dove e' caduta resta il bordo spesso
static func _intonaco(b: W3DBuilder, t: Transform3D, i: int, s: float, col: Color, finestra: bool) -> void:
	b.mat = 2
	var nx := 6
	var ny := 14
	var pieno := func(ix: int, iy: int) -> bool:
		if finestra and ix >= 1 and ix <= 4 and iy >= 5 and iy <= 10:
			return false
		return _caduto(i - 0.5 + (ix + 0.5) / nx, (iy + 0.5) * 2.5 / ny, s) < 0.0
	for iy in ny:
		for ix in nx:
			if not pieno.call(ix, iy):
				continue
			var p: Array = []
			var cc: Array = []
			for q: Vector2i in [Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0)]:
				var u := float(ix + q.x) / nx - 0.5
				var y := (iy + q.y) * 2.5 / ny
				# i vertici scivolano di poco: il bordo dove e' caduto non e' una scaletta
				var du := (h(roundi((i + u) * nx), iy + q.y, s + 2) - 0.5) * 0.10 if absf(u) < 0.49 else 0.0
				var dy := (h(roundi((i + u) * nx), iy + q.y, s + 3) - 0.5) * 0.10
				p.append(t * Vector3(u + du, y + dy, 0.02 * nz((i + u) * 2.0, y * 2.0, s)))
				var fumo := smoothstep(1.5, 2.6, y) * 0.22
				var umido := smoothstep(0.9, 0.1, y) * 0.26 * (0.5 + nz((i + u) * 0.8, y, s + 9))
				var c := k(col, (0.95 + 0.12 * nz((i + u) * 0.7, y * 0.7, s + 4)) * (1.0 - fumo) * (1.0 - umido))
				cc.append(c.lerp(Color(c.r * 0.82, c.g * 0.92, c.b * 0.80), umido))
			b.tri3(p[0], p[1], p[2], cc[0], cc[1], cc[2])
			b.tri3(p[0], p[2], p[3], cc[0], cc[2], cc[3])
			var giu := t.basis.z * -0.07
			for l: Array in [[ix, iy - 1, 2, 3], [ix, iy + 1, 0, 1], [ix - 1, iy, 3, 0], [ix + 1, iy, 1, 2]]:      # lo spessore, dove il vicino manca
				if l[1] < 0 or l[1] >= ny or l[0] < 0 or l[0] >= nx or pieno.call(l[0], l[1]):
					continue
				b.quad(p[l[3]], p[l[2]], p[l[2]] + giu, p[l[3]] + giu, k(cc[l[2]], 1.15))
				b.quad(p[l[2]], p[l[3]], p[l[3]] + giu, p[l[2]] + giu, k(cc[l[2]], 1.15))


## finestrella a piombo, con le imposte di dentro accostate e la luce fredda di fuori
static func _finestra(wb: W3DBuilder, ob: W3DBuilder, t: Transform3D, i: int, acc: Color) -> void:
	for v in [-1.0, 1.0]:
		trave(wb, t, Vector3(0.36 * v, 0.88, 0.04), Vector3(0.36 * v, 2.04, 0.04), 0.10, 0.14, k(acc, 1.1), i + v)
	trave(wb, t, Vector3(-0.46, 0.88, 0.08), Vector3(0.46, 0.88, 0.08), 0.10, 0.24, k(acc, 1.25), i + 3.0)
	trave(wb, t, Vector3(-0.46, 2.04, 0.05), Vector3(0.46, 2.04, 0.05), 0.12, 0.16, k(acc, 1.1), i + 4.0)
	ob.mat = 0
	for r in 5:
		for q in 3:
			var hq := h(i * 3 + q, r, 89)
			ob.box(t * Transform3D(Basis.IDENTITY, Vector3((q - 1) * 0.205, 1.03 + r * 0.205, -0.03)), Vector3(0.18, 0.18, 0.02), Color(0.075 + 0.05 * hq, 0.115 + 0.05 * hq, 0.165 + 0.05 * hq, 0.86), 0.0)
	ob.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 1.45, -0.05)), Vector3(0.66, 1.1, 0.02), Color(0.03, 0.03, 0.035), 0.0)
	ob.mat = 0
