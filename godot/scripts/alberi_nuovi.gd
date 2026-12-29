class_name AlberiNuovi
extends RefCounted
## GLI ALBERI della grafica nuova (28 dic): modelli rifatti, non trame. La chioma e' fatta di fronde vere, tonde e
## sovrapposte come tegole attorno a un cuore scuro; fra una massa e l'altra si vedono i rami; i pini hanno i rami uno per
## uno, che pendono. Le scene stanno in scenes/oggetti_nuovi/<tipo>/ (alberi_costruisci.gd), stessi nomi di scenes/oggetti/:
## OggettiScene le mette al posto delle altre quando la grafica nuova e' accesa. Tronchi, collisioni e misure non cambiano.

const TIPI := ["quercia", "pino", "abete_innevato", "cipresso", "salice", "mangrovia", "cespuglio", "masso", "funghi_giganti", "cerchio_di_funghi", "blocchi_di_ghiaccio", "canneto", "pozza_di_fango", "stagno",
	"tronco_caduto", "albero_secco", "fieno", "covoni",
	"campo_di_grano", "albero_gigante", "albero_bruciato", "carcassa_gigante", "bocca_di_lava", "pira", "cumulo_di_cenere"]


## il costruttore di sempre, ma le palle delle chiome diventano masse di fronde
class Fronde extends W3DBuilder:
	func palla(c: Vector3, r: Vector3, col: Color, seg := 7, rings := 4, wob := 0.035) -> void:
		if parti.is_empty() or str(parti[-1][0]) != "chioma" or r.x < 0.5:
			super.palla(c, r, col, seg, rings, wob)
			return
		AlberiNuovi.massa(self, rn, c, r, col)


static func costruisci(tipo: String, o: W3DBuilder, r: RandomNumberGenerator, vec: Dictionary) -> void:
	match tipo:
		"quercia": _quercia(o, r, vec)
		"pino": _pino(o, r, vec, false)
		"abete_innevato": _pino(o, r, vec, true)
		"cipresso": _cipresso(o, r, vec)
		"cespuglio": _cespuglio(o, r, vec)
		"funghi_giganti": FunghiNuovi.giganti(o, r, vec)
		"cerchio_di_funghi": FunghiNuovi.cerchio(o, r)
		"blocchi_di_ghiaccio": RocceNuove.ghiaccio(o, r)
		"campo_di_grano", "albero_gigante", "albero_bruciato", "carcassa_gigante", "bocca_di_lava", "pira", "cumulo_di_cenere": NaturaGotica.fai(tipo, o, r, vec)
		"canneto": NaturaNuova.canneto(o, r)
		"pozza_di_fango": NaturaNuova.pozza(o, r, vec)
		"stagno": NaturaNuova.stagno(o, r, vec)
		"tronco_caduto": NaturaNuova.tronco(o, r, vec)
		"albero_secco": NaturaNuova.albero_secco(o, r, vec)
		"fieno": NaturaNuova.fieno(o, r)
		"covoni": NaturaNuova.covoni(o, r, vec)
		"masso": RocceNuove.masso(o, r, vec)
		"salice": FabbricaOggetti._salice(o, r, [["c", Vector2.ZERO, 0.55]], [], {})
		"mangrovia": FabbricaOggetti._mangrovia(o, r, [["c", Vector2.ZERO, 0.5]], [], {})


static func k(c: Color, f: float) -> Color:
	return FabbricaOggetti.k(c, f)


static func giro(a: float, d: float, y := 0.0) -> Vector3:
	return FabbricaOggetti.giro(a, d, y)


## una fronda: piastra tonda attaccata in alto, che scende lungo `giu` e si stacca verso `fuori`; la punta e' piu' chiara
static func fronda(o: W3DBuilder, c: Vector3, fuori: Vector3, giu: Vector3, l: float, w: float, col: Color) -> void:
	var lato := giu.cross(fuori).normalized()
	var a := c - giu * l * 0.45
	var m := c + fuori * l * 0.10
	var e := c + giu * l * 0.50 + fuori * l * 0.22
	var s1 := m - lato * w * 0.5
	var s2 := m + lato * w * 0.5
	var e1 := e - lato * w * 0.24
	var e2 := e + lato * w * 0.24
	var su := k(col, 0.92)
	var pu := k(col, 1.06)
	o.tri3(a, s1, s2, su, col, col)
	o.tri3(s1, e1, s2, col, pu, col)
	o.tri3(s2, e1, e2, col, pu, pu)
	traverso(o, [0, -1, 1, -1, -1, 1, 1, -1, 1])


## quanto ogni vertice appena messo sta di lato rispetto al centro della fronda (-1..1): lo shader ne dentella l'orlo
static func traverso(o: W3DBuilder, u: Array, lungo := []) -> void:
	o.tagged = true
	var m := o.mats()
	var n := m.size() - u.size() * 4
	for i in u.size():
		m[n + i * 4] = float(u[i])
		m[n + i * 4 + 1] = 1.0      # segno: e' una fronda
		if not lungo.is_empty():
			m[n + i * 4 + 2] = float(lungo[i])
	o.mt = m


## una massa della chioma: cuore scuro e file di fronde dal basso alla cima
static func massa(o: W3DBuilder, r: RandomNumberGenerator, c: Vector3, rr: Vector3, col: Color, piccola := false) -> void:
	var cuore := k(col, 0.80)
	o._prim(cuore, Vector3.ZERO)
	var G := 5 if piccola else 7
	var anelli := [[-0.62, 0.55], [-0.1, 0.84], [0.5, 0.62]]
	for q in G:
		var a0 := TAU * q / G
		var a1 := TAU * (q + 1) / G
		for z in 2:
			var b0: Array = anelli[z]
			var b1: Array = anelli[z + 1]
			o.quad(c + giro(a0, b0[1], b0[0]) * rr, c + giro(a1, b0[1], b0[0]) * rr, c + giro(a1, b1[1], b1[0]) * rr, c + giro(a0, b1[1], b1[0]) * rr, cuore)
		o.tri(c + giro(a0, 0.62, 0.5) * rr, c + giro(a1, 0.62, 0.5) * rr, c + Vector3(0, 0.8, 0) * rr, cuore)
	var fase := r.randf() * TAU
	for fila: Array in [[0.0, 6, 0.80], [0.62, 5, 1.20]] if piccola else [[-0.32, 9, 0.60], [0.12, 9, 0.94], [0.55, 7, 1.28], [0.98, 4, 1.55]]:
		var lat: float = fila[0]
		var n: int = fila[1]
		fase += PI / n + r.randf() * 0.3
		for i in n:
			var a := fase + TAU * i / n + r.randf_range(-0.1, 0.1)
			var la := lat + r.randf_range(-0.09, 0.09)
			var fuori := Vector3(cos(a) * cos(la), sin(la), sin(a) * cos(la))
			var giu := Vector3(cos(a) * sin(la), -cos(la), sin(a) * sin(la))
			var g := rr.x * r.randf_range(0.62, 0.78)
			fronda(o, c + fuori * rr * 0.92, fuori, giu, g, g * r.randf_range(0.92, 1.12), k(col, 1.15))
	fronda(o, c + Vector3(0, rr.y * 0.98, 0), Vector3.UP, giro(fase, 1.0), rr.x * 0.7, rr.x * 0.8, k(col, 1.15))
	o._end()


static func _quercia(o: W3DBuilder, r: RandomNumberGenerator, vec: Dictionary) -> void:
	var bark := Color(0.19, 0.125, 0.085)
	var h := float((vec["cols"] as Array)[0][2]) / 0.6
	var piega := r.randf() * TAU
	var gob := giro(piega, 0.34 * h, 1.05 * h)
	var top := giro(piega + 2.6, 0.28 * h, 2.1 * h)
	o.parte("tronco")
	o.tubo([Vector3.ZERO, Vector3(0, 0.26 * h, 0), gob, gob.lerp(top, 0.6), top], [0.72 * h, 0.5 * h, 0.40 * h, 0.36 * h, 0.40 * h], 8, bark, 0.1)
	o.parte("costole")
	for i in 4:
		var a := TAU * i / 4.0 + FabbricaOggetti.sp(r, 0.3)
		o.tubo([giro(a, 0.55 * h, 0.03), gob + giro(a + 0.4, 0.35 * h), top + giro(a + 0.8, 0.30 * h)], [0.14 * h, 0.1 * h, 0.07 * h], 4, k(bark, 1.2 if i % 2 == 0 else 0.8), 0.12, false)
	FabbricaOggetti._artigli(o, r, 5, 0.52 * h, 1.4 * h, 0.21 * h, 0.42 * h, bark)
	# quattro o cinque rami grossi e storti, ognuno porta la sua massa larga e schiacciata, a quote diverse
	var n := r.randi_range(4, 5)
	var base := Color(0.075, 0.20, 0.07).lerp(Color(0.15, 0.27, 0.09), r.randf())
	for q in n:
		var a := piega + TAU * q / n + FabbricaOggetti.sp(r, 0.25)
		var d := r.randf_range(1.45, 1.95) * h
		var y := (2.75 + 0.85 * float(q % 3) + FabbricaOggetti.sp(r, 0.2)) * h
		var fine := giro(a, d, y)
		o.parte("ramo")
		o.tubo([top - Vector3(0, 0.3 * h, 0), top + giro(a - 0.35, 0.55 * h, 0.28 * h), giro(a + 0.12, d * 0.72, lerpf(top.y, y, 0.62)), fine], [0.27 * h, 0.2 * h, 0.14 * h, 0.06 * h], 5, bark, 0.12)
		o.parte("chioma")
		var g := r.randf_range(1.15, 1.45) * h
		massa(o, r, fine + Vector3(0, 0.2 * h, 0), Vector3(g, g * 0.66, g), k(base, r.randf_range(0.86, 1.14)))
		if q % 2 == 0:
			o.parte("chioma")
			var g2 := g * r.randf_range(0.56, 0.66)
			massa(o, r, fine + giro(a + (0.9 if q % 4 == 0 else -0.9), g * 0.95, 0.5 * h), Vector3(g2, g2 * 0.7, g2), k(base, r.randf_range(1.0, 1.25)))
	o.parte("ramo")
	var cima := top + giro(piega, 0.3 * h, 2.35 * h)
	o.tubo([top - Vector3(0, 0.1 * h, 0), top + giro(piega + 1.0, 0.25 * h, 1.1 * h), cima], [0.26 * h, 0.17 * h, 0.07 * h], 5, bark, 0.12)
	o.parte("chioma")
	massa(o, r, cima + Vector3(0, 0.15 * h, 0), Vector3(1.35, 0.95, 1.35) * h, k(base, 1.12))
	var nv := int(vec.get("n", 0))
	if nv % 2 == 1:
		FabbricaOggetti.volto(o, gob + Vector3(0, 0.12 * h, 0.39 * h), Vector3(0, 0, 1), 0.6 * h, bark)
	else:
		for i in 2:
			FabbricaOggetti.amuleto(o, r, giro(0.6 + i * 1.7, 1.5 * h, 2.6 * h), r.randf_range(0.5, 1.0), r.randf_range(0.32, 0.46))
	o.segna_disegno(0)


## un ramo di pino: costa rialzata che esce dal tronco, sale appena, poi pende; largo in mezzo, punta stretta
static func _ramo_pino(o: W3DBuilder, a: float, c0: Vector3, l: float, giu: float, w: float, dentro: Color, fuori: Color, punta: Color) -> void:
	var d := giro(a, 1.0)
	var lato := giro(a + PI * 0.5, 1.0)
	var p0 := c0 + d * l * 0.10 + Vector3(0, l * 0.10, 0)
	var p1 := c0 + d * l * 0.58 + Vector3(0, -giu * 0.30, 0)
	var p2 := c0 + d * l + Vector3(0, -giu, 0)
	for s: float in [-1.0, 1.0]:
		var b1 := p1 + lato * s * w - Vector3(0, w * 0.42, 0) - d * l * 0.08
		var b2 := c0 + d * l * 0.84 + lato * s * w * 0.62 + Vector3(0, -giu * 0.78 - w * 0.30, 0)
		o.tri3(p0, p1, b1, dentro, fuori, fuori)
		o.tri3(p1, b2, b1, fuori, punta, fuori)
		o.tri3(p1, p2, b2, fuori, punta, punta)
		traverso(o, [0, 0, s, 0, s, s, 0, 0, s], [0.10, 0.58, 0.50, 0.58, 0.84, 0.50, 0.58, 1.0, 0.84])


static func _pino(o: W3DBuilder, r: RandomNumberGenerator, vec: Dictionary, neve: bool) -> void:
	var h := clampf(FabbricaOggetti.ingombro(vec, Vector3.ONE).y / 7.0, 0.7, 1.4)
	var lean := Vector3(FabbricaOggetti.sp(r, 0.4), 0, FabbricaOggetti.sp(r, 0.4))
	var corteccia := Color(0.18, 0.115, 0.08)
	o.parte("tronco")
	o.tubo([Vector3.ZERO, Vector3(0, 0.35 * h, 0), Vector3(0, 1.8 * h, 0) + lean * 0.4, Vector3(0, 4.6 * h, 0) + lean, Vector3(0, 6.6 * h, 0) + lean * 1.2], [0.42 * h, 0.27 * h, 0.22 * h, 0.13 * h, 0.03], 6, corteccia, 0.12)
	for i in 4:      # rami morti sotto la chioma
		var a := TAU * i / 4.0 + r.randf()
		var p := Vector3(0, r.randf_range(0.7, 1.2) * h, 0)
		o.tubo([p, p + giro(a, 0.55 * h, 0.02), p + giro(a + 0.3, r.randf_range(0.8, 1.2) * h, -0.25 * h)], [0.06 * h, 0.04 * h, 0.0], 3, k(corteccia, 0.8), 0.1)
	var verde := Color(0.052, 0.098, 0.056).lerp(Color(0.080, 0.112, 0.056), r.randf())
	# palchi fitti che si stringono senza salti fino alla cima; sull'abete la neve e' posata sopra i rami, a cumuli
	var g := PackedInt32Array([10, 10, 9, 9, 8, 8, 7, 6, 5, 5])
	for i in g.size():
		var f := float(i) / (g.size() - 1)
		var rad := lerpf(2.1, 0.30, pow(f, 0.92)) * h
		var y0 := lerpf(1.45, 6.75, pow(f, 0.94)) * h
		var c0 := Vector3(0, y0, 0) + lean * minf(y0 / (4.6 * h), 1.2)
		var n := g[i]
		var fase := r.randf() * TAU
		o.parte("palco")
		o._prim(verde, Vector3.ZERO)
		for q in n:
			var a := fase + TAU * q / n + FabbricaOggetti.sp(r, 0.12)
			var l := rad * r.randf_range(0.80, 1.10)
			var t := r.randf_range(0.88, 1.12)
			var giu := l * lerpf(r.randf_range(0.34, 0.48), 0.9, f * f)
			var w := l * lerpf(0.27, 0.42, f) * r.randf_range(0.9, 1.1)
			var ce := c0 + Vector3(0, r.randf_range(-0.10, 0.10) * h, 0)
			_ramo_pino(o, a, ce, l, giu, w, k(verde, 0.42), k(verde, 1.05 * t), k(verde, 1.6 * t))
			if neve and r.randf() < 0.82:
				_neve(o, a, ce, l * r.randf_range(0.70, 0.90), giu * 0.80, w * r.randf_range(0.62, 0.86), r)
		o._end()
	o.parte("punta")
	var cc := Vector3(0, 6.7 * h, 0) + lean * 1.2
	o.tubo([cc - Vector3(0, 0.2 * h, 0), cc + Vector3(0, 0.62 * h, 0)], [0.07 * h, 0.0], 4, k(verde, 1.3) if not neve else Color(0.60, 0.68, 0.76), 0.05)
	o.segna_disegno(0)


## la neve su un ramo: un cumulo che segue la costa, un poco staccato, piu' stretto del ramo e dall'orlo irregolare
static func _neve(o: W3DBuilder, a: float, c0: Vector3, l: float, giu: float, w: float, r: RandomNumberGenerator) -> void:
	var d := giro(a, 1.0)
	var lato := giro(a + PI * 0.5, 1.0)
	var su := Vector3(0, 0.05 + w * 0.10, 0)
	var p0 := c0 + d * l * 0.14 + Vector3(0, l * 0.10, 0) + su
	var p1 := c0 + d * l * 0.62 + Vector3(0, -giu * 0.30, 0) + su * 1.5
	var p2 := c0 + d * l * 1.05 + Vector3(0, -giu * 0.98, 0) + su
	var cima := Color(0.66, 0.73, 0.80)
	var orlo := Color(0.44, 0.52, 0.61)
	for s: float in [-1.0, 1.0]:
		var b1 := c0 + d * l * r.randf_range(0.42, 0.56) + lato * s * w * r.randf_range(0.8, 1.0) + Vector3(0, -giu * 0.30 - w * 0.34, 0) + su
		var b2 := c0 + d * l * r.randf_range(0.84, 0.96) + lato * s * w * r.randf_range(0.45, 0.75) + Vector3(0, -giu * 0.78 - w * 0.22, 0) + su
		o.tri3(p0, p1, b1, cima, cima, orlo)
		o.tri3(p1, b2, b1, cima, orlo, orlo)
		o.tri3(p1, p2, b2, cima, orlo, orlo)


static func _cipresso(o: W3DBuilder, r: RandomNumberGenerator, vec: Dictionary) -> void:
	var h: float = FabbricaOggetti.ingombro(vec, Vector3(1.8, 7.0, 1.8)).y
	var col := Color(0.05, 0.14, 0.075).lerp(Color(0.075, 0.18, 0.09), r.randf())
	var bend := Vector3(FabbricaOggetti.sp(r, 0.3), 0, FabbricaOggetti.sp(r, 0.3))
	o.parte("tronco")
	o.tubo([Vector3.ZERO, Vector3(0, 0.5, 0), Vector3(0, 1.3, 0)], [0.27, 0.18, 0.15], 6, Color(0.18, 0.115, 0.08), 0.12)
	var su := func(u: float) -> Vector3: return Vector3(0, 0.5 + (h - 0.5) * u, 0) + bend * u * u * 1.6
	var lar := func(u: float) -> float: return 0.92 * pow(sin(PI * clampf(u * 0.86 + 0.12, 0.0, 1.0)), 0.7)
	o.parte("cuore")
	o.tubo([su.call(0.0), su.call(0.12), su.call(0.4), su.call(0.7), su.call(0.96)], [0.3, 0.62, 0.66, 0.42, 0.0], 6, k(col, 0.32), 0.06, true, 0.2)
	o.parte("fiamma")      # fronde piccole e fitte strette al fusto: una fiamma compatta, senza punte che escono
	o._prim(col, Vector3.ZERO)
	const FILE := 13
	for i in FILE:
		var u := float(i) / FILE
		var n := 8 if i < 9 else 6
		var la := float(lar.call(u))
		for q in n:
			var a := TAU * (q + 0.5 * (i % 2)) / n + FabbricaOggetti.sp(r, 0.10)
			var fuori := (giro(a, 1.0) + Vector3(0, 0.35 * u, 0)).normalized()
			var g := h * 0.135 * r.randf_range(0.92, 1.10)
			fronda(o, (su.call(u) as Vector3) + giro(a, la * r.randf_range(0.84, 0.96)) + Vector3(0, g * 0.3, 0), fuori, Vector3.DOWN, g, la * TAU / n * 1.45, k(col, 1.3))
	for q in 5:
		fronda(o, (su.call(0.985) as Vector3) + giro(TAU * q / 5.0, 0.10), giro(TAU * q / 5.0, 1.0), Vector3.DOWN, h * 0.09, 0.26, k(col, 1.3))
	o._end()
	o.segna_disegno(0)


## cespuglio: tre o quattro ciuffi bassi delle stesse fronde degli alberi, rametti secchi e ogni tanto bacche
static func _cespuglio(o: W3DBuilder, r: RandomNumberGenerator, vec: Dictionary) -> void:
	var c0 := FabbricaOggetti.colore(vec, Color(0.12, 0.17, 0.09))
	var nv := int(vec.get("n", 0))
	var base := c0.lerp(Color(0.10, 0.20, 0.085), 0.75)
	if nv % 4 == 3:
		base = Color(0.21, 0.155, 0.085)      # uno su quattro e' secco
	var n := 3
	var fase := r.randf() * TAU
	for q in n:
		o.parte("chioma")
		var g := r.randf_range(0.50, 0.66)
		massa(o, r, giro(fase + TAU * q / n + FabbricaOggetti.sp(r, 0.3), r.randf_range(0.36, 0.52), 0.30), Vector3(g, g * 0.86, g), k(base, r.randf_range(0.88, 1.12)), true)
	o.parte("chioma")
	massa(o, r, giro(fase, 0.1, 0.62), Vector3(0.52, 0.46, 0.52), k(base, 1.16), true)
	o.parte("rametti")
	for i in 2:
		var a := r.randf() * TAU
		o.tubo([giro(a, 0.2, 0.3), giro(a, 0.5, 0.9), giro(a + 0.2, 0.85, 1.2 + r.randf() * 0.2)], [0.03, 0.024, 0.0], 3, Color(0.17, 0.125, 0.09), 0.1)
	if nv % 3 == 1:
		o.parte("bacche")
		for i in 6:
			var a := TAU * i / 6.0 + r.randf() * 0.6
			o.palla(giro(a, r.randf_range(0.62, 0.85), r.randf_range(0.5, 0.75)), Vector3.ONE * 0.055, Color(0.42, 0.05, 0.06), 4, 2, 0.0)
	o.segna_disegno(0)
