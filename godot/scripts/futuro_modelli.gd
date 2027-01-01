class_name FuturoModelli
extends RefCounted
## L'arredo del futuro che si vede piu' spesso (Vespra anni Ottanta, squarci, pezzi che restano), rifatto il primo gennaio:
## cabina del telefono, pompe di benzina, lampione, semaforo, traliccio, insegne. Prima erano quattro scatole l'una. La camera sta a 60-48
## gradi: contano la facciata E il tetto. Attrezzi e tinte in SorpreseForme; il fronte guarda +Z; stesse misure di prima.
## LOW POLY: si gioca a 960x540, dove una cella vale una trentina di pixel. Niente pezzi sotto 0,06 celle (due pixel: piu' piccoli
## tremolano), scritte con punti da almeno 0,04, poche forme grandi e nette.

const F := preload("res://scripts/sorprese_forme.gd")
const CEMENTO := Color(0.20, 0.20, 0.21)
const ZINCO := Color(0.215, 0.225, 0.235)
const CREMA := Color(0.36, 0.33, 0.26)
const VERDE := Color(0.085, 0.135, 0.115)
const CALDA := Color(0.74, 0.50, 0.22, 0.45)


static func fa(o: W3DBuilder, nome: String) -> bool:
	match nome:
		"cabina": _cabina(o)
		"distributori": _distributori(o)
		"lampione": _lampione(o)
		"semaforo": _semaforo(o)
		"semaforo_rosso": _lente(o, 2.98, Color(0.95, 0.10, 0.07, 0.12))
		"semaforo_verde": _lente(o, 2.26, Color(0.12, 0.85, 0.42, 0.12))
		"antenna": _antenna(o)
		"insegna_0": _insegna(o, "HOTEL", Color(0.80, 0.07, 0.10))
		"insegna_1": _insegna(o, "VIDEO", Color(0.06, 0.52, 0.62))
		"insegna_2": _insegna(o, "BAR", Color(0.82, 0.40, 0.05))
		_: return false
	return true


## scatola dentro un riferimento (un lato della cabina, un pannello inclinato)
static func _p(o: W3DBuilder, t: Transform3D, p: Vector3, s: Vector3, c: Color, g := Vector3.ZERO) -> void:
	o.box(t * Transform3D(Basis.from_euler(g), p), s, c, 0.04 if c.a > 0.99 else 0.0, 0)


static func _testo(o: W3DBuilder, t: Transform3D, testo: String, px: float, col: Color, skip := 59) -> void:
	var e := W3DEighties.new()
	e._text(o, t, testo, px, col, skip)
	e.free()


## quattro punti in giro (a, b, c, d visti da fuori) con lo spessore sotto
static func _falda(o: W3DBuilder, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	o.quad(a, b, c, d, col)
	o.quad(d, c, b, a, F._k(col, 0.5))


# ------------------------------------------------------------------ la cabina del telefono
static func _cabina(o: W3DBuilder) -> void:
	var rosso := Color(0.30, 0.050, 0.040)
	var cupo := F._k(rosso, 0.62)
	o.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.07, 0)), Vector3(1.24, 0.16, 1.24), CEMENTO, 0.04, 8)
	for x: float in [-0.47, 0.47]:
		for z: float in [-0.47, 0.47]:
			o.box(Transform3D(Basis.IDENTITY, Vector3(x, 1.24, z)), Vector3(0.14, 2.20, 0.14), rosso, 0.04, 12)
	for k in 4:
		var t := Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO)
		# la fascia piegata all'insu' con la cornetta accesa: un segno grande, si riconosce anche a dieci pixel (una scritta no)
		var f := t * Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.62), Vector3(0, 2.36, 0.64))
		_p(o, f, Vector3(0, -0.02, 0), Vector3(1.14, 0.08, 0.46), rosso)
		_p(o, f, Vector3(0, 0.03, 0), Vector3(1.00, 0.03, 0.36), F.NERO)
		var acceso := Color(0.86, 0.66, 0.34, 0.22) if k != 1 else Color(0.13, 0.11, 0.08)      # una e' fulminata
		_p(o, f, Vector3(0, 0.05, -0.07), Vector3(0.66, 0.03, 0.11), acceso)
		for e: float in [-1.0, 1.0]:
			_p(o, f, Vector3(e * 0.27, 0.05, 0.03), Vector3(0.18, 0.03, 0.21), acceso)
		if k > 0:
			_vetrata(o, t, Vector3(0, 0, 0.47), rosso, cupo, k)
	# la porta: cardine a sinistra, aperta di un terzo
	_vetrata(o, Transform3D(Basis(Vector3.UP, -0.62), Vector3(-0.40, 0, 0.47)), Vector3(0.40, 0, 0), rosso, cupo, 0)
	# il tetto a volta, con qualche lastra arrugginita e il lucernario a quattro vetri, uno rotto
	var quote := [[0.54, 2.56], [0.48, 2.76], [0.27, 2.92]]
	for i in 2:
		for k in 4:
			var b := Basis(Vector3.UP, k * PI * 0.5)
			var q0: Array = quote[i]
			var q1: Array = quote[i + 1]
			for e: float in [-1.0, 0.0]:
				var r := F._h(k * 3.0 + e, i)
				o.quad(b * Vector3(e * q0[0], q0[1], q0[0]), b * Vector3((e + 1.0) * q0[0], q0[1], q0[0]), b * Vector3((e + 1.0) * q1[0], q1[1], q1[0]), b * Vector3(e * q1[0], q1[1], q1[0]), F._k(rosso if r > 0.15 else F.RUGGINE, 0.85 + 0.25 * r))
	o.box(Transform3D(Basis.IDENTITY, Vector3(0, 2.91, 0)), Vector3(0.56, 0.06, 0.56), cupo, 0.04, 8)
	for k in 4:
		o.box(Transform3D(Basis.IDENTITY, Vector3(-0.13 + (k % 2) * 0.26, 2.95, -0.13 + (k / 2) * 0.26)), Vector3(0.20, 0.03, 0.20), Color(0.40, 0.31, 0.16, 0.5) if k != 2 else F.NERO, 0.0, 8)
	# dentro: la lampada, l'apparecchio sul fondo, la cornetta che pende
	o.box(Transform3D(Basis.IDENTITY, Vector3(0, 2.48, 0)), Vector3(0.52, 0.06, 0.52), Color(0.90, 0.72, 0.42, 0.10), 0.0, 0)
	o.box(Transform3D(Basis.IDENTITY, Vector3(0.02, 1.48, -0.30)), Vector3(0.42, 0.62, 0.24), F.NERO * 2.2, 0.03, 0)
	o.box(Transform3D(Basis.IDENTITY, Vector3(0.06, 1.46, -0.17)), Vector3(0.24, 0.26, 0.04), CREMA, 0.0, 0)
	o.box(Transform3D(Basis.IDENTITY, Vector3(0, 1.06, -0.24)), Vector3(0.74, 0.06, 0.34), ZINCO, 0.03, 0)
	o.tubo([Vector3(-0.20, 1.34, -0.20), Vector3(-0.28, 1.0, 0.0), Vector3(-0.26, 0.76, 0.05)], [0.03, 0.03, 0.03], 3, ZINCO * 1.2, 0.0, false, 0.0)
	o.box(Transform3D(Basis(Vector3.BACK, 0.2), Vector3(-0.25, 0.62, 0.06)), Vector3(0.09, 0.30, 0.10), F.NERO * 2.0, 0.0, 0)


## un lato di cabina: specchio in basso, due colonne e tre file di vetri; alcuni sporchi, qualcuno sfondato
static func _vetrata(o: W3DBuilder, t: Transform3D, q: Vector3, rosso: Color, cupo: Color, seme: int) -> void:
	_p(o, t, q + Vector3(0, 0.50, 0), Vector3(0.80, 0.66, 0.07), rosso)
	_p(o, t, q + Vector3(0, 0.50, 0.035), Vector3(0.56, 0.40, 0.03), cupo)
	for x: float in [-0.37, 0.0, 0.37]:
		_p(o, t, q + Vector3(x, 1.52, 0), Vector3(0.07, 1.42, 0.07), rosso)
	for i in 3:
		_p(o, t, q + Vector3(0, 1.28 + i * 0.46, 0), Vector3(0.78, 0.07, 0.07), rosso)
		for j in 2:
			var s := F._h(i * 3 + j, seme + 2.0)
			if s < 0.18:
				continue
			_p(o, t, q + Vector3(-0.185 + j * 0.37, 1.05 + i * 0.46, 0), Vector3(0.31, 0.40, 0.02), Color(0.36, 0.27, 0.14, 0.55) if s > 0.42 else Color(0.20, 0.17, 0.11, 0.55))      # la luce di dentro attraverso lo sporco


# ------------------------------------------------------------------ due pompe sulla loro isola
static func _distributori(o: W3DBuilder) -> void:
	F._b(o, Vector3(0, 0.10, 0), Vector3(2.76, 0.22, 1.16), CEMENTO)
	for i in 7:      # il cordolo a strisce, sbeccato
		for z: float in [-0.565, 0.565]:
			F._b(o, Vector3(-1.16 + i * 0.386, 0.12, z), Vector3(0.38, 0.17, 0.06), F.OTTONE if i % 2 else F.NERO * 1.6)
	for i in 2:
		var a := W3DBuilder.new()
		a.mat = o.mat
		SorpreseCose._pompa(a)
		var x := -0.80 + 1.60 * i
		for j in a.v.size():
			a.v[j] = Vector3(a.v[j].x + x, a.v[j].y + 0.18, a.v[j].z)
			var c := a.c[j]
			if i == 1 and c.r > c.g * 2.4 and c.a > 0.99:      # la seconda e' verde bottiglia
				a.c[j] = Color(c.r * 0.26, c.r * 0.50, c.r * 0.42)
		var da := o.v.size()
		o.v.append_array(a.v)
		o.c.append_array(a.c)
		o.take_mats(a, da)
		# sul coperchio il numero della pompa
		F._b(o, Vector3(x, 2.235, 0), Vector3(0.56, 0.03, 0.34), CREMA * 0.9)
		_testo(o, Transform3D(Basis.IDENTITY, Vector3(x, 2.24, 0)), ["1", "2"][i], 0.042, Color(0.25, 0.04, 0.03))
	# in mezzo il palo con l'insegna tonda e il cartello dei prezzi
	o.tubo([Vector3(0, 0.18, -0.12), Vector3(0, 2.86, -0.12)], [0.07, 0.06], 6, ZINCO, 0.0, true, 0.0)
	for e: float in [0.0, PI]:
		var t := Transform3D(Basis(Vector3.UP, e) * Basis(Vector3.RIGHT, -0.38), Vector3(0, 3.02, -0.12 + (0.05 if e == 0.0 else -0.05)))
		F._tornio(o, t, [[-0.04, 0.44], [0.05, 0.44], [0.07, 0.40]], 12, func(_i, _j): return ZINCO)
		F._tornio(o, t, [[0.06, 0.40], [0.07, 0.29]], 12, func(_i, j): return Color(0.70, 0.10, 0.06, 0.4) if j != 8 else F.NERO)
		F._tornio(o, t, [[0.07, 0.29], [0.08, 0.0]], 12, func(_i, _j): return Color(0.62, 0.50, 0.30, 0.45))
		var goccia := [Vector2(0, 0.20)]
		for k in 6:
			var a := lerpf(0.55, TAU - 0.55, k / 5.0)
			goccia.append(Vector2(sin(a) * 0.125, cos(a) * 0.125 - 0.055))
		for k in goccia.size() - 2:
			o.tri(t * Vector3(goccia[0].x, goccia[0].y, 0.092), t * Vector3(goccia[k + 1].x, goccia[k + 1].y, 0.092), t * Vector3(goccia[k + 2].x, goccia[k + 2].y, 0.092), Color(0.12, 0.020, 0.015))
	F._b(o, Vector3(0, 1.92, -0.03), Vector3(0.50, 0.66, 0.05), F.NERO * 1.5)
	for r in 2:      # il cartello dei prezzi: due righe, le cifre a blocchi
		F._b(o, Vector3(0, 2.07 - r * 0.30, 0.0), Vector3(0.42, 0.24, 0.03), CREMA * (0.95 - 0.15 * r))
		for k in 2:
			F._b(o, Vector3(-0.08 + k * 0.16, 2.07 - r * 0.30, 0.02), Vector3(0.09, 0.15, 0.02), F.NERO)
	o.cyl(Transform3D(Basis.IDENTITY, Vector3(0.08, 0.21, 0.34)), 0.12, 0.15, 0.26, 7, ZINCO * 0.9, 0.04)      # il secchio e una latta
	o.cyl(Transform3D(Basis.IDENTITY, Vector3(-0.22, 0.21, 0.36)), 0.09, 0.09, 0.22, 6, F.OTTONE, 0.04)


# ------------------------------------------------------------------ il lampione stradale: il braccio sporge verso +X
static func _lampione(o: W3DBuilder) -> void:
	F._guscio_box(o, Vector3(0, 0.07, 0), Vector3(0.62, 0.18, 0.62), 0.05, CEMENTO)
	o.cyl(Transform3D(Basis.IDENTITY, Vector3(0, 0.16, 0)), 0.16, 0.13, 0.84, 7, ZINCO * 0.8, 0.03)
	# il palo rastremato che si piega nel braccio, in un pezzo solo
	o.tubo([Vector3(0, 0.95, 0), Vector3(0, 2.2, 0), Vector3(0, 3.35, 0), Vector3(0.10, 3.78, 0), Vector3(0.40, 4.06, 0), Vector3(0.85, 4.17, 0), Vector3(1.32, 4.17, 0)], [0.095, 0.085, 0.075, 0.072, 0.066, 0.060, 0.055], 6, ZINCO, 0.0, true, 0.0)
	o.tubo([Vector3(0.02, 3.12, 0), Vector3(0.34, 3.66, 0), Vector3(0.80, 4.12, 0)], [0.035, 0.035, 0.035], 4, F.RUGGINE, 0.0, false, 0.0)
	o.cyl(Transform3D(Basis.IDENTITY, Vector3(0, 3.02, 0)), 0.12, 0.12, 0.10, 6, F.RUGGINE, 0.03)
	# la testa: guscio bombato, cerniera, la coppa di vetro sotto
	var t := Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, 0.07), Vector3(1.72, 4.16, 0))
	var a := W3DBuilder.new()
	a.mat = o.mat
	F._guscio(a, [[0.50, -0.01, 0.10, 0.05, 2.6], [0.40, 0.0, 0.20, 0.10, 2.6], [0.12, 0.0, 0.25, 0.13, 2.6], [-0.22, 0.0, 0.20, 0.12, 2.6], [-0.44, 0.0, 0.09, 0.08, 2.4]], [0.0, 0.7, 1.3, 2.0, PI], func(z, an): return F._k(ZINCO, (1.15 if an < 1.5 else 0.6) * (0.85 + 0.25 * F._h(z, an))))
	F._guscio(a, [[0.36, -0.09, 0.12, 0.05], [0.18, -0.11, 0.19, 0.10], [-0.08, -0.11, 0.18, 0.10], [-0.24, -0.09, 0.10, 0.05]], [0.0, 1.57, 2.4, PI], func(_z, _an): return Color(0.62, 0.72, 0.66, 0.08))
	a.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.13, -0.14)), Vector3(0.10, 0.08, 0.12), F.NERO * 1.8, 0.0, 8)
	var da := o.v.size()
	for q: Vector3 in a.v:
		o.v.append(t * q)
	o.c.append_array(a.c)
	o.take_mats(a, da)
	# lo sportello dei fili e due manifesti, uno strappato sopra l'altro
	o.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.60, 0.13)), Vector3(0.15, 0.36, 0.05), F.NERO, 0.0, 0)
	o.box(Transform3D(Basis(Vector3.BACK, 0.05), Vector3(0, 2.05, 0.11)), Vector3(0.44, 0.60, 0.03), CREMA * 0.85, 0.03, 0)
	o.box(Transform3D(Basis(Vector3.BACK, 0.05), Vector3(0, 2.20, 0.13)), Vector3(0.34, 0.14, 0.02), F.ROSSO, 0.0, 0)
	o.box(Transform3D(Basis(Vector3.BACK, -0.14), Vector3(0.03, 1.84, 0.135)), Vector3(0.34, 0.26, 0.02), Color(0.20, 0.13, 0.11), 0.03, 0)


# ------------------------------------------------------------------ il semaforo
static func _semaforo(o: W3DBuilder) -> void:
	F._guscio_box(o, Vector3(0, 0.08, 0), Vector3(0.58, 0.20, 0.58), 0.05, CEMENTO)
	o.cyl(Transform3D(Basis.IDENTITY, Vector3(0, 0.17, 0)), 0.17, 0.12, 0.22, 7, F.FERRO * 1.5, 0.03)
	o.tubo([Vector3(0, 0.3, 0), Vector3(0.02, 1.3, 0), Vector3(0, 2.0, 0), Vector3(0, 3.42, -0.06)], [0.08, 0.077, 0.075, 0.065], 6, ZINCO * 0.9, 0.0, true, 0.0)
	for i in 4:      # le fasce nere e gialle sul palo
		o.cyl(Transform3D(Basis.IDENTITY, Vector3(0.01, 0.50 + i * 0.16, 0)), 0.092, 0.092, 0.155, 6, F.OTTONE if i % 2 else F.NERO * 1.5, 0.04)
	# lo sfondo col bordo chiaro, la cassa a tre sportelli
	F._b(o, Vector3(0, 2.62, 0.02), Vector3(0.80, 1.40, 0.05), CREMA * 0.85)
	F._b(o, Vector3(0, 2.62, 0.04), Vector3(0.66, 1.26, 0.05), F.NERO * 1.3)
	for i in 3:
		var y := 2.98 - i * 0.36
		F._b(o, Vector3(0, y, 0.12), Vector3(0.38, 0.33, 0.26), Color(0.135, 0.145, 0.10))
		var t := Transform3D(Basis.IDENTITY, Vector3(0, y, 0.25))
		F._tornio(o, t, [[0.0, 0.155], [0.02, 0.155], [0.02, 0.125]], 8, func(_i, _j): return F.NERO * 1.4)
		F._tornio(o, t, [[0.012, 0.125], [0.03, 0.0]], 8, func(_i, _j): return [Color(0.12, 0.025, 0.02), Color(0.13, 0.085, 0.02), Color(0.02, 0.075, 0.04)][i])
		for k in 4:      # la visiera: mezzo tubo inclinato, aperto sotto
			var a := lerpf(-1.75, 1.75, k / 4.0)
			var b := lerpf(-1.75, 1.75, (k + 1) / 4.0)
			var l0 := 0.20 * cos(a * 0.72) + 0.03
			var l1 := 0.20 * cos(b * 0.72) + 0.03
			_falda(o, t * Vector3(sin(a) * 0.155, cos(a) * 0.155, 0), t * Vector3(sin(a) * 0.155, cos(a) * 0.155 - l0 * 0.18, l0), t * Vector3(sin(b) * 0.155, cos(b) * 0.155 - l1 * 0.18, l1), t * Vector3(sin(b) * 0.155, cos(b) * 0.155, 0), F.NERO * 1.7)
	# sopra: il cappello e i cavi strappati; sotto: l'omino fermo e il pulsante
	F._b(o, Vector3(0, 3.19, 0.10), Vector3(0.48, 0.07, 0.38), F.FERRO * 1.5)
	o.tubo([Vector3(0, 3.40, -0.06), Vector3(-0.24, 3.60, -0.16), Vector3(-0.56, 3.10, -0.24)], [0.032, 0.032, 0.028], 3, F.NERO * 1.4, 0.0)      # il cavo strappato
	F._b(o, Vector3(0.26, 1.68, 0.06), Vector3(0.32, 0.40, 0.20), F.NERO * 1.5)      # l'omino fermo
	for q: Array in [[0.10, 0.08, 0.08], [-0.04, 0.14, 0.18]]:
		o.box(Transform3D(Basis.IDENTITY, Vector3(0.26, 1.68 + q[0], 0.165)), Vector3(q[1], q[2], 0.02), Color(0.80, 0.14, 0.08, 0.3), 0.0, 0)
	F._b(o, Vector3(0.0, 1.30, 0.12), Vector3(0.17, 0.26, 0.12), F.OTTONE)


## la lampada accesa: bombata, cosi' si vede spuntare anche da sopra la visiera
static func _lente(o: W3DBuilder, y: float, col: Color) -> void:
	F._tornio(o, Transform3D(Basis.IDENTITY, Vector3(0, y, 0.25)), [[0.02, 0.128], [0.075, 0.105], [0.11, 0.06], [0.12, 0.0]], 8, func(_i, _j): return col)
	o.box(Transform3D(Basis.IDENTITY, Vector3(0, y - 0.155, 0.36)), Vector3(0.24, 0.03, 0.16), Color(col.r * 0.5, col.g * 0.5, col.b * 0.5, 0.4), 0.0, 0)      # il riverbero sotto la visiera


# ------------------------------------------------------------------ il traliccio delle antenne
static func _antenna(o: W3DBuilder) -> void:
	var alto := 9.0
	var r := func(y: float) -> float: return lerpf(0.78, 0.20, y / alto)
	var livelli := [0.0, 2.3, 4.5, 6.5, 9.0]
	for k in 4:
		var d := Vector3(1, 0, 1).rotated(Vector3.UP, k * PI * 0.5)
		F._b(o, d * 0.78 + Vector3(0, 0.10, 0), Vector3(0.42, 0.26, 0.42), CEMENTO)
		o.tubo([d * float(r.call(0.0)) + Vector3(0, 0.1, 0), d * float(r.call(alto)) + Vector3(0, alto, 0)], [0.075, 0.055], 4, ZINCO * 0.85, 0.0, true, 0.0)
	for i in livelli.size() - 1:      # a ogni campo il quadro e la croce su tutte e quattro le facce
		var y0: float = livelli[i]
		var y1: float = livelli[i + 1]
		for k in 4:
			var b := Basis(Vector3.UP, k * PI * 0.5)
			var r0: float = r.call(y0)
			var r1: float = r.call(y1)
			var col := F.RUGGINE if F._h(i, k) < 0.35 else ZINCO * 0.7
			o.tubo([b * Vector3(-r0, y0 + 0.15, r0), b * Vector3(r1, y1, r1)], [0.038, 0.038], 3, col, 0.0, false, 0.0)
			if not (i == 1 and k == 0):      # una traversa si e' staccata e pende
				o.tubo([b * Vector3(r0, y0 + 0.15, r0), b * Vector3(-r1, y1, r1)], [0.038, 0.038], 3, col, 0.0, false, 0.0)
			o.tubo([b * Vector3(-r1, y1, r1), b * Vector3(r1, y1, r1)], [0.038, 0.038], 3, ZINCO * 0.8, 0.0, false, 0.0)
	# il ballatoio con la ringhiera
	o.box(Transform3D(Basis.IDENTITY, Vector3(0, 6.5, 0)), Vector3(1.44, 0.07, 1.44), F.FERRO * 1.5, 0.03, 0)
	for k in 4:
		var b := Basis(Vector3.UP, k * PI * 0.5)
		o.tubo([b * Vector3(-0.70, 7.1, 0.70), b * Vector3(0.70, 7.1, 0.70)], [0.036, 0.036], 3, F.RUGGINE, 0.0, false, 0.0)
		o.tubo([b * Vector3(0.70, 6.5, 0.70), b * Vector3(0.70, 7.18, 0.70)], [0.036, 0.036], 3, F.RUGGINE, 0.0, true, 0.0)
	# tre pannelli sulle staffe, due tamburi, la stilo in cima
	for k in 3:
		var b := Basis(Vector3.UP, k * TAU / 3.0 + 0.3)
		var c := b * Vector3(0, 8.15, 0.62)
		_pannello(o, Transform3D(b * Basis(Vector3.RIGHT, 0.10), c))
		o.tubo([c, Vector3(0, 8.15, 0) + b * Vector3(0, 0, 0.20)], [0.04, 0.04], 3, F.FERRO * 1.5, 0.0, false, 0.0)
	for q: Array in [[0.9, 7.2, 0.46], [3.7, 5.6, 0.40]]:
		var b := Basis(Vector3.UP, q[0])
		var t := Transform3D(b, b * Vector3(0, q[1], float(r.call(q[1])) + 0.24))
		var s: float = q[2]
		F._tornio(o, t, [[-0.16, 0.0], [-0.16, s * 0.5], [0.0, s], [0.20, s]], 9, func(_i, j): return F._k(CREMA, 0.62 + 0.2 * F._h(j, s)))
		F._tornio(o, t, [[0.20, s], [0.25, 0.0]], 9, func(_i, _j): return CREMA * 0.95)
		o.tubo([t * Vector3(0, 0, -0.14), b * Vector3(0, q[1], 0.1)], [0.05, 0.05], 4, F.FERRO * 1.5, 0.0, false, 0.0)
	o.tubo([Vector3(0, 8.9, 0), Vector3(0, 10.0, 0)], [0.050, 0.035], 6, ZINCO, 0.0, true, 0.0)
	o.tubo([Vector3(0.18, 8.95, 0.1), Vector3(0.18, 10.5, 0.1)], [0.035, 0.03], 3, CREMA, 0.0, true, 0.0)
	F._tornio(o, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 10.02, 0)), [[0.0, 0.13], [0.12, 0.13], [0.22, 0.0]], 6, func(_i, _j): return Color(0.95, 0.10, 0.07, 0.12))
	# a terra l'armadio degli apparati
	F._b(o, Vector3(0, 0.62, 0.05), Vector3(0.66, 1.05, 0.46), VERDE * 1.3)
	F._b(o, Vector3(0, 1.17, 0.05), Vector3(0.78, 0.09, 0.58), VERDE)
	o.lastra(Transform3D(Basis.IDENTITY, Vector3(0.10, 0.80, 0.29)), [Vector2(-0.15, -0.13), Vector2(0.15, -0.13), Vector2(0, 0.15)], 0.03, F.OTTONE * 1.2)


static func _pannello(o: W3DBuilder, t: Transform3D) -> void:
	_p(o, t, Vector3.ZERO, Vector3(0.30, 1.05, 0.14), CREMA * 0.72)
	_p(o, t, Vector3(0, 0, 0.07), Vector3(0.22, 0.95, 0.03), CREMA * 0.95)


# ------------------------------------------------------------------ l'insegna sul palo, piegata all'indietro cosi' si legge dall'alto
static func _insegna(o: W3DBuilder, testo: String, col: Color) -> void:
	var acceso := Color(col.r, col.g, col.b, 0.40)
	var px := 0.115
	var largo := (testo.length() * 6 - 1) * px + 0.62
	var t := Transform3D(Basis(Vector3.RIGHT, 0.75), Vector3(0, 2.55, 0))
	# due pali a traliccio coi plinti
	for x: float in [-largo * 0.32, largo * 0.32]:
		F._b(o, Vector3(x, 0.08, -0.15), Vector3(0.46, 0.22, 0.50), CEMENTO)
		for z: float in [-0.28, -0.02]:
			o.tubo([Vector3(x, 0.15, z), Vector3(x, 2.52 - (z + 0.15) * 0.9, z)], [0.05, 0.045], 4, F.FERRO * 1.4, 0.0, true, 0.0)
		for i in 3:
			var y := 0.35 + i * 0.62
			o.tubo([Vector3(x, y, -0.28 if i % 2 else -0.02), Vector3(x, y + 0.62, -0.02 if i % 2 else -0.28)], [0.034, 0.034], 3, F.RUGGINE, 0.0, false, 0.0)
	o.tubo([Vector3(-largo * 0.32, 1.95, -0.15), Vector3(largo * 0.32, 1.95, -0.15)], [0.04, 0.04], 4, F.FERRO * 1.4, 0.0, false, 0.0)
	# il cassone: bordo di lamiera smussato, fondo a doghe, costole dietro
	var a := W3DBuilder.new()
	a.mat = o.mat
	F._guscio_box(a, Vector3(0, -0.06, 0), Vector3(largo, 0.20, 1.34), 0.05, F._k(Color(col.r, col.g, col.b), 0.26))
	F._b(a, Vector3(0, 0.045, 0), Vector3(largo - 0.16, 0.02, 1.16), F.NERO * 1.3)
	for i in 3:
		F._b(a, Vector3((i - 1) * largo * 0.32, -0.18, 0), Vector3(0.10, 0.08, 1.2), F.FERRO * 1.3)
	F._b(a, Vector3(largo * 0.24, -0.24, 0.1), Vector3(0.42, 0.16, 0.34), ZINCO * 0.7)      # il trasformatore
	# il tubo al neon che corre tutt'attorno, rotto in un punto
	var hx := largo * 0.5 - 0.10
	var hz := 0.56
	for q: Array in [[Vector3(-hx * 0.2, 0.08, hz), Vector3(hx * 1.6, 0.06, 0.06)], [Vector3(0, 0.08, -hz), Vector3(hx * 2.0, 0.06, 0.06)], [Vector3(-hx, 0.08, 0), Vector3(0.06, 0.06, hz * 2.0)], [Vector3(hx, 0.08, -0.12), Vector3(0.06, 0.06, hz * 1.75)]]:
		F._b(a, q[0], q[1], acceso)
	# lampadine sul bordo, non tutte vive
	var n := int(largo / 0.42)
	for i in n + 1:
		for z: float in [-0.665, 0.665]:
			var viva := F._h(i, z * 3.0) > 0.28
			a.blob(Vector3(-largo * 0.5 + 0.10 + i * (largo - 0.2) / n, 0.035, z * 0.96), Vector3(0.055, 0.055, 0.055), CALDA if viva else F.NERO * 2.0, 4, 2, 0.0, 0.0)
	# le lettere: la scatola scura sotto, il neon sopra
	_testo(a, Transform3D(Basis.IDENTITY, Vector3(0.018, 0.045, 0.018)), testo, px * 1.0, F._k(Color(col.r, col.g, col.b), 0.18))
	_testo(a, Transform3D(Basis.IDENTITY, Vector3(0, 0.095, 0)), testo, px, acceso, 8)
	var da := o.v.size()
	for q: Vector3 in a.v:
		o.v.append(t * q)
	o.c.append_array(a.c)
	o.take_mats(a, da)
