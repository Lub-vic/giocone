class_name CastelloNuovo
extends RefCounted
## PAVIMENTI E MURI DI CASTEL MALORA NELLA GRAFICA NUOVA (Impostazioni > GRAFICA). Disegni, tinte e pianta sono quelli di
## CastelloStile (che resta la grafica di sempre e ci passa la mano quando CasaNuova.accesa): qui ogni mattonella, doga, lastra,
## pannello e cornice e' un pezzo vero, con lo spigolo consumato; qualcuno manca, qualcuno si e' spaccato. Solo pezzi del castello.

const PIETRA := 35      # pietra tagliata al chiuso (w3d.gdshader, 19 + il segno DISEGNO)
const LEGNO := 10       # legno con la vena nel verso del pezzo
const LISCIO := 7
const GRANA := 8
const EBANO := Color(0.105, 0.064, 0.055)
const OTTONE := Color(0.34, 0.25, 0.10)
const FERRO := Color(0.10, 0.10, 0.112)
const NERO := Color(0.016, 0.014, 0.02)
const TESTA := Color(0.105, 0.095, 0.105)      # la cima dei muri
const H := 3.0


static func h(x: float, y: float, s := 0.0) -> float:
	return InterniStile.h(x, y, s)


static func nz(x: float, y: float, s := 0.0) -> float:
	return InterniStile.nz(x, y, s)


static func k(c: Color, f: float) -> Color:
	return InterniStile.k(c, f)


# ------------------------------------------------------------------ pavimenti
static func _q(b: W3DBuilder, x0: float, z0: float, x1: float, z1: float, y: float, col: Color) -> void:
	InterniStile._q(b, x0, z0, x1, z1, y, col)


static func _tr(co: Array, t: Transform2D) -> Array:
	return co.map(func(v: Vector2) -> Vector2: return t * v)


static func _posa(b: W3DBuilder, co: Array, y: float, col: Color, s: float, fuga := 0.010, smusso := 0.016) -> void:
	SotterraneiNuovi._posa(b, co, y, col, s, fuga, smusso)


## una mattonella intera, o spaccata in due pezzi che non sono piu' alla pari; vera se e' ancora al suo posto
static func _mattonella(b: W3DBuilder, r: Rect2, y: float, col: Color, s: float, rotte := 0.07, mancanti := 0.018) -> bool:
	var q := h(s, 1.0, 201)
	if q < mancanti:
		return false
	if q < mancanti + rotte:
		var a := r.position
		var e := r.end
		var m0 := lerpf(a.x, e.x, 0.25 + 0.5 * h(s, 2.0, 201))
		var m1 := lerpf(a.x, e.x, 0.25 + 0.5 * h(s, 3.0, 201))
		_posa(b, [a, Vector2(m0, a.y), Vector2(m1, e.y), Vector2(a.x, e.y)], y, col, s)
		_posa(b, [Vector2(m0, a.y), Vector2(e.x, a.y), e, Vector2(m1, e.y)], y * 0.60, k(col, 0.88), s + 0.5)
		return false
	_posa(b, SotterraneiNuovi._rett(r), y, col, s)
	return true


static func soglie(fb: W3DBuilder, celle: Dictionary) -> void:      # i passaggi: due lastre nere, scavate in mezzo da chi e' passato
	fb.mat = PIETRA
	for c: Vector2i in celle:
		_q(fb, c.x, c.y, c.x + 1, c.y + 1, -0.022, Color(0.04, 0.036, 0.04))
		var m := 0.42 + 0.16 * h(c.x, c.y, 202)
		for i in 2:
			var r := Rect2(c.x, c.y + (0.0 if i == 0 else m), 1.0, m if i == 0 else 1.0 - m)
			_posa(fb, SotterraneiNuovi._rett(r), 0.016 + 0.012 * h(c.x, c.y + i * 0.5, 203), k(Color(0.165, 0.150, 0.155), 0.78 + 0.34 * h(c.x, c.y + i * 0.5, 204)), c.x * 3.0 + c.y * 7.0 + i, 0.016, 0.028)


static func pavimento(tp: String, celle: Dictionary, r: Rect2i, col: Color, fb: W3DBuilder, ob: W3DBuilder, ri: int) -> void:
	var cen := Vector2(r.position) + Vector2(r.size) * 0.5
	var passo := func(p: Vector2) -> float: return 0.80 + 0.36 * nz(p.x * 0.42, p.y * 0.42, 6)      # dove si e' camminato, e dove l'acqua ha lasciato il segno
	match tp:
		"encausto":
			var rosso := Color(col.r * 1.05, col.g * 0.58, col.b * 0.50)
			var crema := Color(col.r * 1.38, col.g * 1.28, col.b * 1.08)
			fb.mat = GRANA
			for c: Vector2i in celle:
				_q(fb, c.x, c.y, c.x + 1, c.y + 1, -0.022, k(col, 0.26))
				var q := Vector2(c) + Vector2(0.5, 0.5)
				if ri == 0 and (q - cen).abs().distance_to(Vector2(-0.5, -0.5)) < 3.4:
					continue
				var u: float = passo.call(q)
				var s := c.x * 7.0 + c.y * 13.0
				var y := 0.016 + 0.010 * h(c.x, c.y, 205)
				if CastelloStile._fila(c, r) == 0:      # la fascia: quattro mattonelle, la losanga in mezzo
					if _mattonella(fb, Rect2(c, Vector2.ONE), y, k(rosso, 0.62 * u), s, 0.05):
						CastelloStile.piano(fb, CastelloStile.cerchio(0.30, 4), y + 0.016, k(col, 0.42), Transform2D(0, q))
						CastelloStile.piano(fb, CastelloStile.cerchio(0.15, 4), y + 0.022, k(crema, 0.52 * u), Transform2D(0, q))
					continue
				var stella := posmod(c.x + c.y, 2) == 0
				if not _mattonella(fb, Rect2(c, Vector2.ONE), y, k(col, (0.66 if stella else 0.80) * u), s):
					continue
				var liso := nz(c.x * 0.7, c.y * 0.7, 207)      # il disegno si e' consumato: a tratti resta solo l'ombra
				var forza := lerpf(0.86, 0.58, liso) * u
				if stella:
					CastelloStile.piano(fb, CastelloStile.cerchio(0.43, 16, 0.30), y + 0.016, k(crema, forza), Transform2D(0, q))
					CastelloStile.piano(fb, CastelloStile.cerchio(0.26, 8, 0.17), y + 0.022, k(rosso, 0.95 * u), Transform2D(0, q))
					CastelloStile.piano(fb, CastelloStile.cerchio(0.08, 4), y + 0.028, k(col, 0.35), Transform2D(0, q))
				else:
					CastelloStile.piano(fb, CastelloStile.cerchio(0.40, 4), y + 0.016, k(col, 1.12 * u), Transform2D(0, q))
					CastelloStile.piano(fb, CastelloStile.cerchio(0.22, 4), y + 0.022, k(rosso, 0.72 * u), Transform2D(0, q))
			if ri == 0:
				_quadrante(fb, cen, 3.35, col, rosso, crema)
		"spina":
			_spina(fb, celle, r, col, ri, passo)
		"damasco":
			_tappeto(fb, celle, r, col, passo)
		"ottagoni":
			fb.mat = GRANA
			for c: Vector2i in celle:
				_q(fb, c.x, c.y, c.x + 1, c.y + 1, -0.022, Color(0.045, 0.045, 0.046))
				for i in 4:
					var q := Vector2(c) + Vector2(0.25 + 0.5 * (i % 2), 0.25 + 0.5 * floorf(i / 2.0))
					var s := q.x * 11.0 + q.y * 29.0
					if h(q.x, q.y, 208) < 0.035:      # saltata: resta il letto di malta
						continue
					var sporco := smoothstep(0.45, 0.85, nz(q.x * 0.7, q.y * 0.7, 9))
					var tn := k(col, (0.52 + 0.20 * h(q.x * 2, q.y * 2)) * float(passo.call(q))).lerp(Color(0.10, 0.070, 0.050), sporco * 0.70)
					var y := 0.014 + 0.010 * h(q.x, q.y, 209)
					var ot := _tr(CastelloStile.cerchio(0.268, 8), Transform2D(PI / 8.0, q))
					if h(q.x, q.y, 210) < 0.06:      # scheggiata
						ot.remove_at(int(h(q.x, q.y, 211) * 7.9))
					_posa(fb, ot, y, tn, s, 0.008, 0.015)
				if h(c.x, c.y, 212) > 0.08:      # il tozzetto nero in mezzo ai quattro
					_posa(fb, _tr(CastelloStile.cerchio(0.105, 4), Transform2D(0, Vector2(c) + Vector2(0.5, 0.5))), 0.018, Color(0.075, 0.075, 0.08), c.x + c.y * 3.0, 0.006, 0.010)
		"tavolato":
			_doghe(fb, celle, col, passo)
		"funebre":
			_marmo(fb, celle, r, col, passo)
		"ferro":
			_ferro(fb, celle, col, passo)
			fb.mat = GRANA
			var ot := k(OTTONE, 0.95)
			for e: Array in [[4.7, 4.82, 56], [3.55, 3.62, 48]]:
				CastelloStile.anello(fb, cen + Vector2(0, 1), e[0], e[1], 0.052, ot, e[2])
			CastelloStile._ore(fb, cen + Vector2(0, 1), 4.15, 0.95, 0.052, ot)
		_:      # cesto: mattoni a canestro, umidi
			fb.mat = PIETRA
			for c: Vector2i in celle:
				_q(fb, c.x, c.y, c.x + 1, c.y + 1, -0.022, k(col, 0.24))
				var dritto := posmod(c.x + c.y, 2) == 0
				var um := 1.0 - 0.40 * smoothstep(0.4, 0.8, nz(c.x * 0.35, c.y * 0.35, 8))
				for i in 3:
					var a := i / 3.0
					var q := Rect2(c.x, c.y + a, 1.0, 1.0 / 3.0) if dritto else Rect2(c.x + a, c.y, 1.0 / 3.0, 1.0)
					_mattonella(fb, q, 0.014 + 0.016 * h(c.x * 3 + i, c.y, 213), k(col, (0.72 + 0.42 * h(c.x * 3 + i, c.y, 3)) * um), c.x * 9.0 + c.y * 5.0 + i, 0.03, 0.010)
	fb.mat = 0
	fb.grain = Vector3.ZERO
	_resti(ob, celle, col, tp in ["damasco"])


## quercia a spina di pesce: una doga alla volta, con la vena nel suo verso; qualcuna si e' alzata, qualcuna l'hanno portata via
static func _spina(b: W3DBuilder, celle: Dictionary, r: Rect2i, col: Color, ri: int, passo: Callable) -> void:
	b.mat = LEGNO
	for c: Vector2i in celle:
		_q(b, c.x, c.y, c.x + 1, c.y + 1, -0.022, k(col, 0.22))
	var l := 0.46 * sqrt(2.0)      # lunga il doppio di quanto e' larga: a 45 gradi le file si incastrano senza buchi
	var w := l * 0.5
	var ax := Vector2(1, 1).normalized()
	var ay := Vector2(-1, 1).normalized()
	var n := ceili(float(r.size.x + r.size.y) / w) + 2
	var o := Vector2(r.position)
	for i in range(-n, n):
		for j in range(-n, n):
			var m := posmod(i - j, 4)      # il motivo a spina: chi parte da questa casella?
			var p0 := Vector2(i, j) * w
			var q: Rect2
			if m == 0:
				q = Rect2(p0, Vector2(l, w))
			elif m == 3:
				q = Rect2(p0, Vector2(w, l))
			else:
				continue
			var lo := q.get_center()
			var ce := o + ax * lo.x + ay * lo.y
			var cc := Vector2i(ce.floor())
			if not celle.has(cc) or CastelloStile._fila(cc, r) == 0 and h(cc.x, cc.y) >= 0.0 and not _dentro(ce, r, 0.62):
				continue
			var s := i * 17.0 + j * 5.0
			if h(s, ri, 214) < 0.012:
				continue
			var pt: Array = []
			for v: Vector2 in [q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)]:
				pt.append(o + ax * v.x + ay * v.y)
			var alza := 0.022 if h(s, ri, 215) < 0.05 else 0.0
			b.grain = Vector3(ax.x, 0, ax.y) if m == 0 else Vector3(ay.x, 0, ay.y)
			_posa(b, pt, 0.014 + 0.008 * h(s, ri, 216) + alza, k(col, (0.66 + 0.40 * h(s, ri, 217)) * float(passo.call(ce))), s, 0.006, 0.012)
	# la fascia lungo i muri: due assi scure e un filetto
	for c: Vector2i in celle:
		var d := _lato(c, r)
		if d == Vector2i.ZERO:
			continue
		var lungo := Vector2(absi(d.y), absi(d.x))
		b.grain = Vector3(lungo.x, 0, lungo.y)
		for i in 2:
			var a := 0.0 if i == 0 else 0.31
			var q := Rect2(c.x, c.y + a, 1.0, 0.31) if d.y < 0 else (Rect2(c.x, c.y + 1.0 - a - 0.31, 1.0, 0.31) if d.y > 0 else (Rect2(c.x + a, c.y, 0.31, 1.0) if d.x < 0 else Rect2(c.x + 1.0 - a - 0.31, c.y, 0.31, 1.0)))
			_posa(b, SotterraneiNuovi._rett(q), 0.040, k(col, (0.40 if i == 0 else 0.52) * (0.85 + 0.3 * h(c.x, c.y + i * 0.4, 218))), c.x * 3.0 + c.y + i, 0.004, 0.010)


static func _dentro(p: Vector2, r: Rect2i, m: float) -> bool:
	return p.x > r.position.x + m and p.y > r.position.y + m and p.x < r.end.x - m and p.y < r.end.y - m


static func _lato(c: Vector2i, r: Rect2i) -> Vector2i:      # verso il muro piu' vicino, se la cella e' sul bordo della stanza
	if c.y == r.position.y:
		return Vector2i(0, -1)
	if c.y == r.end.y - 1:
		return Vector2i(0, 1)
	if c.x == r.position.x:
		return Vector2i(-1, 0)
	if c.x == r.end.x - 1:
		return Vector2i(1, 0)
	return Vector2i.ZERO


## il tappeto da muro a muro: mandorle tono su tono, liso dove si passa, qualche piega, e ai bordi l'ordito che si vede
static func _tappeto(b: W3DBuilder, celle: Dictionary, r: Rect2i, col: Color, passo: Callable) -> void:
	b.mat = GRANA
	var mandorla: Array = [Vector2(0, -0.92), Vector2(0.17, -0.66), Vector2(0.34, -0.36), Vector2(0.42, 0), Vector2(0.34, 0.36), Vector2(0.17, 0.66), Vector2(0, 0.92), Vector2(-0.17, 0.66), Vector2(-0.34, 0.36), Vector2(-0.42, 0), Vector2(-0.34, -0.36), Vector2(-0.17, -0.66)]
	for c: Vector2i in celle:
		var u: float = passo.call(Vector2(c) + Vector2(0.5, 0.5))
		var bordo := CastelloStile._fila(c, r) == 0
		_q(b, c.x, c.y, c.x + 1, c.y + 1, 0.0, k(col, (0.58 if bordo else 0.86) * (0.75 + 0.25 * u)))
		var d := _lato(c, r)
		if d != Vector2i.ZERO:      # il gallone, cucito a mezzo passo dal muro
			for e: Array in [[0.60, 0.68, 0.85], [0.74, 0.77, 0.62]]:
				var a: float = e[0]
				var z: float = e[1]
				var q := Rect2(c.x, c.y + a, 1.0, z - a) if d.y < 0 else (Rect2(c.x, c.y + 1.0 - z, 1.0, z - a) if d.y > 0 else (Rect2(c.x + a, c.y, z - a, 1.0) if d.x < 0 else Rect2(c.x + 1.0 - z, c.y, z - a, 1.0)))
				_q(b, q.position.x, q.position.y, q.end.x, q.end.y, 0.006, k(col.lerp(OTTONE, 0.35), e[2]))
		if h(c.x, c.y, 219) < 0.10:      # la piega che si e' alzata
			var g := h(c.x, c.y, 220) * TAU
			var x := Vector2.from_angle(g)
			var p := Vector2(c) + Vector2(0.5, 0.5)
			var l := 0.34 + 0.30 * h(c.x, c.y, 221)
			var a0 := p - x * l
			var a1 := p + x * l
			var tr := x.orthogonal() * 0.055
			for s: float in [-1.0, 1.0]:
				b.tri(Vector3(a0.x, 0.004, a0.y), Vector3(p.x, 0.045, p.y), Vector3(p.x + tr.x * s, 0.004, p.y + tr.y * s), k(col, 0.95 if s > 0.0 else 0.42)) if s < 0.0 else b.tri(Vector3(a0.x, 0.004, a0.y), Vector3(p.x + tr.x * s, 0.004, p.y + tr.y * s), Vector3(p.x, 0.045, p.y), k(col, 0.95))
				b.tri(Vector3(a1.x, 0.004, a1.y), Vector3(p.x + tr.x * s, 0.004, p.y + tr.y * s), Vector3(p.x, 0.045, p.y), k(col, 0.42)) if s < 0.0 else b.tri(Vector3(a1.x, 0.004, a1.y), Vector3(p.x, 0.045, p.y), Vector3(p.x + tr.x * s, 0.004, p.y + tr.y * s), k(col, 0.95))
	for c: Vector2i in celle:
		if posmod(c.y + (c.x % 2), 2) == 0 and CastelloStile._fila(c, r) > 0 and CastelloStile._fila(c + Vector2i(0, 1), r) > 0 and celle.has(c + Vector2i(0, 1)):
			var q := Transform2D(0, Vector2(c) + Vector2(0.5, 1.0))
			var liso := lerpf(1.0, 0.55, smoothstep(0.45, 0.85, nz(c.x * 0.55, c.y * 0.55, 222)))
			var su := lerpf(0.90, 1.30, liso)
			CastelloStile.piano(b, mandorla, 0.008, k(col, su), q)
			CastelloStile.piano(b, mandorla.map(func(v: Vector2) -> Vector2: return v * 0.84), 0.012, k(col, 0.72), q)
			CastelloStile.piano(b, CastelloStile.cerchio(0.22, 16, 0.13), 0.016, k(col, su * 1.10), q)
			CastelloStile.piano(b, CastelloStile.cerchio(0.07, 8), 0.020, k(col, 0.5), q)
			for s: float in [-1.0, 1.0]:
				for e: Array in [[0.0, 0.58, 0.075], [-0.12, 0.44, 0.055], [0.12, 0.44, 0.055]]:      # il fiore che si apre dalle due parti
					var p := Vector2(e[0], s * float(e[1]))
					var w: float = e[2]
					CastelloStile.piano(b, [p + Vector2(0, -0.12), p + Vector2(w, 0), p + Vector2(0, 0.12), p + Vector2(-w, 0)], 0.016, k(col, su), q)
	b.mat = LEGNO
	for c: Vector2i in celle:      # dove si e' strappato si vedono le assi
		if h(c.x, c.y, 223) > 0.045:
			continue
		var p := Vector2(c) + Vector2(0.3 + 0.4 * h(c.x, c.y, 224), 0.3 + 0.4 * h(c.x, c.y, 225))
		var co: Array = []
		for i in 9:
			co.append(p + Vector2.from_angle(TAU * i / 9.0) * Vector2(0.42, 0.24) * (0.65 + 0.5 * h(c.x * 9 + i, c.y, 226)))
		b.mat = GRANA
		CastelloStile.piano(b, co.map(func(v: Vector2) -> Vector2: return p + (v - p) * 1.14), 0.022, k(col.lerp(Color(0.2, 0.17, 0.13), 0.4), 0.8))
		b.mat = LEGNO
		b.grain = Vector3.RIGHT
		CastelloStile.piano(b, co, 0.025, Color(0.075, 0.050, 0.036))
	b.grain = Vector3.ZERO


## assi larghe per il lungo della stanza: capi sfalsati, chiodi, la vernice se n'e' andata in mezzo
static func _doghe(b: W3DBuilder, celle: Dictionary, col: Color, passo: Callable) -> void:
	b.mat = LEGNO
	b.grain = Vector3.BACK
	for c: Vector2i in celle:
		_q(b, c.x, c.y, c.x + 1, c.y + 1, -0.022, k(col, 0.20))
	for c: Vector2i in celle:
		for i in 3:
			var x := c.x + i / 3.0
			var inizio := func(y: int) -> bool: return posmod(y + int(h(c.x * 3 + i, 1, 227) * 4.0), 4) == 0
			if celle.has(c + Vector2i(0, -1)) and not inizio.call(c.y):
				continue
			var fine := c.y + 1
			while celle.has(Vector2i(c.x, fine)) and not inizio.call(fine):
				fine += 1
			var s := c.x * 3.0 + i + c.y * 11.0
			if h(s, 2, 227) < 0.02:
				continue
			var liso: float = passo.call(Vector2(x, (c.y + fine) * 0.5))
			_posa(b, SotterraneiNuovi._rett(Rect2(x, c.y, 1.0 / 3.0, fine - c.y)), 0.014 + 0.012 * h(s, 3, 227), k(col, (0.62 + 0.34 * h(s, 4, 227)) * liso), s, 0.007, 0.014)
			b.mat = GRANA
			for e: float in [c.y + 0.10, fine - 0.10]:
				for z: float in [0.08, 0.25]:
					CastelloStile.piano(b, CastelloStile.cerchio(0.016, 5), 0.034, k(col, 0.22), Transform2D(0, Vector2(x + z, e)))
			b.mat = LEGNO
	b.grain = Vector3.ZERO


## marmo nero dei Malora: lastroni da due celle, i quadrilobi incastonati agli incroci
static func _marmo(b: W3DBuilder, celle: Dictionary, r: Rect2i, col: Color, passo: Callable) -> void:
	b.mat = PIETRA
	for c: Vector2i in celle:
		_q(b, c.x, c.y, c.x + 1, c.y + 1, -0.022, k(col, 0.95))
	SotterraneiNuovi._a_lastre(celle, 2.0, 2.0, 0.0, func(q: Rect2, s: float, intera: bool) -> void:
		var cc := k(col, (0.42 + 0.16 * h(s, 1, 228)) * float(passo.call(q.get_center())))
		var y := 0.022 + 0.012 * h(s, 2, 228)
		if not intera:
			_posa(b, SotterraneiNuovi._rett(q), y, cc, s, 0.014, 0.026)
			return
		if h(s, 3, 228) < 0.12:
			_mattonella(b, q, y, cc, s, 1.0, 0.0)
			return
		_posa(b, SotterraneiNuovi._rett(q), y, cc, s, 0.014, 0.026)
		if CastelloStile._fila(Vector2i(q.get_center().floor()), r) > 0:
			for i in 4:
				CastelloStile.piano(b, CastelloStile.cerchio(0.15, 9), y + 0.018, k(col, 0.92), Transform2D(0, q.get_center() + Vector2.from_angle(TAU * i / 4.0) * 0.27))
				CastelloStile.piano(b, CastelloStile.cerchio(0.10, 9), y + 0.024, k(col, 0.48), Transform2D(0, q.get_center() + Vector2.from_angle(TAU * i / 4.0) * 0.27))
			CastelloStile.piano(b, CastelloStile.cerchio(0.13, 4), y + 0.030, k(col, 0.80), Transform2D(0, q.get_center())))
	for c: Vector2i in celle:      # le vene: poche, sottili, spezzate
		if h(c.x, c.y, 229) < 0.22:
			var p := Vector2(c) + Vector2(h(c.x, c.y, 230), h(c.x, c.y, 231))
			var g := 0.5 + 0.8 * h(c.x, c.y, 232)
			for i in 3:
				var e := p + Vector2.from_angle(g + (h(c.x + i, c.y, 233) - 0.5) * 1.4) * 0.34
				if not celle.has(Vector2i(e.floor())):
					break
				var n := (e - p).orthogonal().normalized() * 0.009
				CastelloStile.piano(b, [p - n, e - n * 0.6, e + n * 0.6, p + n], 0.048, k(col, 0.70))
				p = e


static func _ferro(b: W3DBuilder, celle: Dictionary, col: Color, passo: Callable) -> void:
	b.mat = GRANA
	for c: Vector2i in celle:
		_q(b, c.x, c.y, c.x + 1, c.y + 1, -0.022, k(col, 0.22))
	SotterraneiNuovi._a_lastre(celle, 2.0, 2.0, 0.5, func(q: Rect2, s: float, intera: bool) -> void:
		var ru := smoothstep(0.50, 0.85, nz(q.position.x * 0.33, q.position.y * 0.33, 234))
		var cc := k(col, (0.70 + 0.28 * h(s, 1, 235)) * float(passo.call(q.get_center()))).lerp(Color(0.105, 0.064, 0.044), ru * 0.45)
		var y := 0.020 + 0.010 * h(s, 2, 235)
		_posa(b, SotterraneiNuovi._rett(q), y, cc, s, 0.012, 0.022)
		if not intera:
			return
		for e: Vector2 in [Vector2(0.14, 0.14), Vector2(1.86, 0.14), Vector2(1.86, 1.86), Vector2(0.14, 1.86), Vector2(1.0, 0.14), Vector2(1.0, 1.86), Vector2(0.14, 1.0), Vector2(1.86, 1.0)]:
			var p := q.position + e
			_posa(b, _tr(CastelloStile.cerchio(0.050, 6), Transform2D(0, p)), y + 0.028, k(cc, 1.35), s, 0.0, 0.018)
		for i in 3:      # le nervature antiscivolo
			var z := q.position.y + 0.55 + i * 0.45
			_posa(b, SotterraneiNuovi._rett(Rect2(q.position.x + 0.42, z - 0.022, 1.16, 0.044)), y + 0.012, k(cc, 1.14), s + i, 0.0, 0.012))


## cio' che nessuno ha piu' spazzato: intonaco sbriciolato e schegge, solo al piede dei muri
static func _resti(ob: W3DBuilder, celle: Dictionary, col: Color, pochi: bool) -> void:
	ob.mat = GRANA
	for c: Vector2i in celle:
		if h(c.x, c.y, 236) > (0.12 if pochi else 0.24):
			continue
		for d: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
			if celle.has(c + d):
				continue
			for i in 4 + int(h(c.x, c.y, 237) * 5.0):
				var u := h(c.x * 7 + i, c.y, 238) - 0.5
				var f := 0.44 - 0.26 * pow(h(c.x, c.y * 7 + i, 239), 2.0)
				var p := Vector2(c) + Vector2(0.5, 0.5) + Vector2(d) * f + Vector2(-d.y, d.x) * u
				var m := 0.030 + 0.055 * h(c.x + i, c.y, 240)
				var g := h(i, c.x, 241) * TAU
				var a: Array = []
				for q in 4:
					a.append(p + Vector2.from_angle(g + TAU * q / 4.0) * m * (0.7 + 0.6 * h(i * 4 + q, c.y, 242)))
				_posa(ob, a, 0.030 + m * 0.5, k(col.lerp(Color(0.20, 0.185, 0.16), 0.6), 0.55 + 0.5 * h(i, c.y, 243)), i, 0.0, m * 0.3)
			break
	ob.mat = 0


static func _quadrante(b: W3DBuilder, c: Vector2, r: float, col: Color, rosso: Color, crema: Color) -> void:
	b.mat = GRANA
	CastelloStile.piano(b, CastelloStile.cerchio(r + 0.10, 48), 0.040, k(col, 0.30), Transform2D(0, c))
	var spicchio := func(r0: float, r1: float, a0: float, a1: float, y: float, cc: Color, s: float) -> void:
		var p: Array = []
		for i in 3:
			p.append(c + Vector2.from_angle(lerpf(a0, a1, i / 2.0)) * r1)
		for i in 3:
			p.append(c + Vector2.from_angle(lerpf(a1, a0, i / 2.0)) * r0)
		_posa(b, p, y, cc, s, 0.008, 0.016)
	b.mat = PIETRA
	for i in 24:
		var a := TAU * i / 24.0
		spicchio.call(r - 0.20, r + 0.08, a, a + TAU / 24.0, 0.062, k(crema, 0.66 + 0.18 * h(i, 1, 244)), i)
	for i in 12:      # il giro delle ore: una lastra per numero
		var a := TAU * (i - 0.5) / 12.0 - PI * 0.5
		spicchio.call(r - 0.98, r - 0.20, a, a + TAU / 12.0, 0.052, k(col, 0.42 + 0.10 * h(i, 2, 244)), i + 30)
	for i in 36:
		var a := TAU * i / 36.0
		spicchio.call(r - 1.10, r - 0.98, a, a + TAU / 36.0, 0.060, k(crema, 0.40 + 0.12 * h(i, 3, 244)), i + 50)
	var ri := r - 1.12
	for i in 12:      # il sole nero: dodici raggi a losanga, ognuno in due meta'
		var a := TAU * i / 12.0
		var pu := c + Vector2.from_angle(a) * ri
		var mz := ri * 0.52
		for s: float in [-1.0, 1.0]:
			var l := c + Vector2.from_angle(a + s * TAU / 24.0) * mz
			_posa(b, [c + Vector2.from_angle(a) * 0.52, l, pu] if s > 0.0 else [c + Vector2.from_angle(a) * 0.52, pu, l], 0.058, k(rosso, (1.05 if s > 0.0 else 0.74) * (0.9 + 0.2 * h(i, 4, 244))), i, 0.006, 0.012)
	b.mat = GRANA
	CastelloStile.piano(b, CastelloStile.cerchio(0.64, 24), 0.070, k(col, 0.32), Transform2D(0, c))
	CastelloStile.anello(b, c, 0.50, 0.56, 0.078, k(crema, 0.5), 24)
	CastelloStile._ore(b, c, r - 0.58, 0.72, 0.078, k(crema, 1.30))
	for l: Array in [[0.0, 1.35, 0.16], [-TAU / 60.0, 2.15, 0.1]]:      # un minuto a mezzanotte
		CastelloStile.piano(b, [Vector2(-l[2] * 0.4, 0.3), Vector2(-l[2], -l[1] * 0.6), Vector2(0, -l[1]), Vector2(l[2], -l[1] * 0.6), Vector2(l[2] * 0.4, 0.3)], 0.094, NERO, Transform2D(l[0], c))


## la guida rossa dei corridoi: ondula, i bordi si sono sfilacciati
static func corsia(b: W3DBuilder, g: Rect2i) -> void:
	var lungo := g.size.y > g.size.x
	var n := maxi(g.size.x, g.size.y)
	var w := (g.size.x if lungo else g.size.y) * 0.5 - 0.10
	var pt := func(u: float, v: float, y: float) -> Vector3:      # u lungo la corsia, v di traverso (-1..1)
		var o := v * w + 0.035 * sin(u * 1.7 + g.position.x) + 0.02 * sin(u * 4.1)
		return Vector3(g.position.x + g.size.x * 0.5 + o, y, g.position.y + u) if lungo else Vector3(g.position.x + u, y, g.position.y + g.size.y * 0.5 + o)
	b.mat = GRANA
	for i in n * 2:
		var u0 := maxf(0.08, i * 0.5)
		var u1 := minf(n - 0.08, i * 0.5 + 0.5)
		var ton := 0.76 + 0.34 * nz(u0 * 0.7, g.position.x + g.position.y, 245)
		for e: Array in [[-1.0, -0.90, 0.050, Color(0.030, 0.024, 0.030)], [-0.90, -0.84, 0.056, k(OTTONE, 0.55)], [-0.84, 0.0, 0.060, Color(0.115, 0.022, 0.032)], [0.0, 0.84, 0.060, Color(0.115, 0.022, 0.032)], [0.84, 0.90, 0.056, k(OTTONE, 0.55)], [0.90, 1.0, 0.050, Color(0.030, 0.024, 0.030)]]:
			var y: float = e[2]
			var y0 := y + 0.010 * sin(u0 * 5.0)
			var y1 := y + 0.010 * sin(u1 * 5.0)
			SotterraneiNuovi._f(b, pt.call(u0, e[0], y0), pt.call(u0, e[1], y0), pt.call(u1, e[1], y1), pt.call(u1, e[0], y1), Vector3.UP, k(e[3], ton))
		if h(i, g.position.x, 246) < 0.5:      # il filo che pende
			for s: float in [-1.0, 1.0]:
				var a: Vector3 = pt.call(u0 + 0.2, s, 0.045)
				var z: Vector3 = pt.call(u0 + 0.12 + 0.2 * h(i, 1, 246), s * (1.0 + 0.10 + 0.10 * h(i, 2, 246)), 0.034)
				var t: Vector3 = pt.call(u0 + 0.24, s, 0.045)
				SotterraneiNuovi._f(b, a, t, z, a, Vector3.UP, Color(0.05, 0.03, 0.035))
	for i in n:
		var q3: Vector3 = pt.call(i + 0.5, 0.0, 0.0)
		var q := Vector2(q3.x, q3.z)
		CastelloStile.piano(b, CastelloStile.cerchio(0.40, 16, 0.27), 0.074, Color(0.165, 0.040, 0.044) if i % 2 == 0 else Color(0.055, 0.026, 0.034), Transform2D(0, q))
		CastelloStile.piano(b, CastelloStile.cerchio(0.24, 8, 0.15), 0.078, Color(0.060, 0.016, 0.024), Transform2D(0, q))
		CastelloStile.piano(b, CastelloStile.cerchio(0.10, 4), 0.082, k(OTTONE, 0.55), Transform2D(0, q))


# ------------------------------------------------------------------ muri
static func _bx(b: W3DBuilder, t: Transform3D, p: Vector3, s: Vector3, col: Color, j := 0.05) -> void:
	b.box(t * Transform3D(Basis.IDENTITY, p), s, col, j)


## un listello con lo smusso sopra e sotto, lungo la parete: x0..x1 a quota y, alto a, sporge fino a z
static func _listello(b: W3DBuilder, t: Transform3D, x0: float, x1: float, y: float, a: float, z: float, col: Color) -> void:
	var s := minf(a * 0.28, 0.028)
	var m := a * 0.5
	var g := func(x: float, yy: float, zz: float) -> Vector3: return t * Vector3(x, yy, zz)
	SotterraneiNuovi._f(b, g.call(x0, y - m + s, z), g.call(x1, y - m + s, z), g.call(x1, y + m - s, z), g.call(x0, y + m - s, z), t.basis.z, col)
	SotterraneiNuovi._f(b, g.call(x0, y + m - s, z), g.call(x1, y + m - s, z), g.call(x1, y + m, z - s), g.call(x0, y + m, z - s), t.basis.y + t.basis.z, k(col, 1.28))
	SotterraneiNuovi._f(b, g.call(x0, y + m, z - s), g.call(x1, y + m, z - s), g.call(x1, y + m, 0.0), g.call(x0, y + m, 0.0), t.basis.y, k(col, 1.08))
	SotterraneiNuovi._f(b, g.call(x0, y - m + s, z), g.call(x1, y - m + s, z), g.call(x1, y - m, z - s), g.call(x0, y - m, z - s), t.basis.z - t.basis.y, k(col, 0.60))
	SotterraneiNuovi._f(b, g.call(x0, y - m, z - s), g.call(x1, y - m, z - s), g.call(x1, y - m, 0.0), g.call(x0, y - m, 0.0), -t.basis.y, k(col, 0.45))


## un montante con gli spigoli smussati: largo w attorno a x, da y0 a y1, sporge fino a z
static func _montante(b: W3DBuilder, t: Transform3D, x: float, w: float, y0: float, y1: float, z: float, col: Color) -> void:
	var s := w * 0.26
	var m := w * 0.5
	SotterraneiNuovi._f(b, t * Vector3(x - m + s, y0, z), t * Vector3(x + m - s, y0, z), t * Vector3(x + m - s, y1, z), t * Vector3(x - m + s, y1, z), t.basis.z, col)
	for e: float in [-1.0, 1.0]:
		SotterraneiNuovi._f(b, t * Vector3(x + e * (m - s), y0, z), t * Vector3(x + e * (m - s), y1, z), t * Vector3(x + e * m, y1, z - s), t * Vector3(x + e * m, y0, z - s), t.basis.z + t.basis.x * e, k(col, 1.22))
		SotterraneiNuovi._f(b, t * Vector3(x + e * m, y0, z - s), t * Vector3(x + e * m, y1, z - s), t * Vector3(x + e * m, y1, 0), t * Vector3(x + e * m, y0, 0), t.basis.x * e, k(col, 0.72))


static func _fondale(b: W3DBuilder, t: Transform3D, x0: float, x1: float, y0: float, y1: float, z: float, col: Color) -> void:
	SotterraneiNuovi._f(b, t * Vector3(x0, y0, z), t * Vector3(x1, y0, z), t * Vector3(x1, y1, z), t * Vector3(x0, y1, z), t.basis.z, col)


static func _pinnacolo(ob: W3DBuilder, p: Vector3, alto: float, r: float, col: Color) -> void:
	var ci := CastelloInciso.new()
	ci.rn.seed = hash(p)
	ci._su(CastelloInciso.LEGNO, Vector3.UP)
	ci._pinnacolo(p, alto, r, col)
	var n := ob.v.size()
	ob.v.append_array(ci.v)
	ob.c.append_array(ci.c)
	ob.take_mats(ci, n)


## una faccia di muro larga w (x lungo il muro, z verso la stanza)
static func faccia(tp: String, t0: Transform3D, i: int, col: Color, w: float, vetro: bool, wb: W3DBuilder, ob: W3DBuilder, luci: Array) -> void:
	var t := t0 * Transform3D(Basis.IDENTITY.scaled(Vector3(w, 1, 1)), Vector3.ZERO)
	var s := roundf(t0.origin.x * 2.0) * 0.5 + roundf(t0.origin.z * 2.0) * 3.5
	var m3 := posmod(i, 3)
	var gi := Vector3(t0.basis.x)
	match tp:
		"cappella":
			wb.mat = PIETRA
			SotterraneiNuovi._conci(wb, t, i, s, 0.30, 2.80, 0.42, k(col, 0.90), 0.03)
			SotterraneiNuovi._zoccolo(wb, t, k(col, 0.85))
			if vetro:
				_vetrata(ob, t0, i, true)
				luci.append([t0 * Vector3(0, 2.0, 1.2), 1.1, Color(0.65, 0.35, 0.75)])
			elif m3 != 0:      # la finestra cieca, col traforo; dentro il muro e' annerito dai ceri
				SotterraneiNuovi._fondo(wb, t, 0, 1.75, 0.60, 0.62, 0.045, k(col, 0.32), 1.20)
				SotterraneiNuovi._ghiera(wb, t, 0, 1.75, 0.60, 0.62, 0.085, 0.0, 0.13, k(col, 1.12), 1.20)
				for e: float in [-0.145, 0.145]:
					SotterraneiNuovi._ghiera(wb, t, e, 1.55, 0.21, 0.30, 0.030, 0.04, 0.085, k(col, 0.86), 1.0, 3)
				_montante(wb, t, 0, 0.045, 0.55, 1.62, 0.095, k(col, 0.95))
				_listello(wb, t, -0.42, 0.42, 0.52, 0.09, 0.17, k(col, 1.1))
			else:
				SotterraneiNuovi._fascio(wb, t, 2.92, 0.085, k(col, 1.05), k(col, 1.2))
				_pinnacolo(ob, t0 * Vector3(0, 2.92, 0.16), 0.50, 0.085, k(col, 1.2))
			SotterraneiNuovi._cornice(wb, t, 2.92, i, k(col, 0.95))
		"piastrelle":
			wb.mat = PIETRA
			_fondale(wb, t, -0.5, 0.5, 0.0, 1.56, 0.02, Color(0.055, 0.056, 0.050))
			_fondale(wb, t, -0.5, 0.5, 1.5, 2.9, 0.03, k(col, 0.52 + 0.20 * nz(i * 0.5, s * 0.3, 3)))
			for q in 3:      # la calce che si gonfia e cade: sotto, i mattoni
				if h(i * 3 + q, s, 247) < 0.30:
					var x := (q - 1) * 0.32
					var y := 1.95 + 0.55 * h(i * 3 + q, s, 248)
					for z in 3:
						SotterraneiNuovi._concio(wb, t, x - 0.15 + 0.05 * (z % 2), x + 0.13 + 0.04 * (z % 2), y + z * 0.11, y + (z + 1) * 0.11, 0.055, k(Color(0.170, 0.088, 0.062), 0.7 + 0.5 * h(q, z, 249)))
			ob.mat = GRANA
			for r in 4:
				for q in 3:
					var v := h(i * 3 + q, r, s)
					if v < 0.08:
						continue
					var giu := smoothstep(0.35, 0.85, nz((i + q / 3.0) * 1.1, r * 0.6 + s, 250))
					var cc := k(Color(0.330, 0.340, 0.275), 0.66 + 0.30 * v).lerp(Color(0.115, 0.082, 0.052), giu * 0.62)
					SotterraneiNuovi._concio(ob, t, -0.5 + q / 3.0, -0.5 + (q + 1) / 3.0, 0.10 + r * 0.355, 0.10 + (r + 1) * 0.355, 0.052 + (0.014 if v > 0.92 else 0.0), cc)
			ob.mat = 0
			wb.mat = GRANA
			_listello(wb, t, -0.5, 0.5, 1.57, 0.12, 0.11, Color(0.045, 0.085, 0.062))
			_listello(wb, t, -0.5, 0.5, 0.06, 0.12, 0.09, Color(0.050, 0.052, 0.050))
			wb.mat = LEGNO
			wb.grain = gi
			_listello(wb, t, -0.5, 0.5, 2.88, 0.22, 0.13, k(EBANO, 1.1))
			_listello(wb, t, -0.5, 0.5, 2.12, 0.08, 0.07, k(EBANO, 1.2))
			wb.grain = Vector3.ZERO
			if vetro:
				_vetrata(ob, t0, i, false)
		"torre":
			wb.mat = PIETRA
			SotterraneiNuovi._conci(wb, t, i, s, 0.0, 2.92, 0.265, k(col, 1.0), 0.045)
			wb.mat = GRANA
			for y: float in [0.30, 2.75]:
				_listello(wb, t, -0.5, 0.5, y, 0.17, 0.16, k(FERRO, 1.05).lerp(Color(0.12, 0.066, 0.040), 0.35 * h(i, y, 251)))
				for e: float in [-0.30, 0.0, 0.30]:
					ob.mat = GRANA
					ob.cyl(t0 * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(e * w, y, 0.155)), 0.036, 0.022, 0.035, 6, k(FERRO, 1.8))
			if m3 == 0:      # la trave a doppio T, coi rinforzi a farfalla
				_montante(wb, t, 0, 0.13, 0.0, 2.9, 0.16, k(FERRO, 1.1))
				_montante(wb, t, 0, 0.30, 0.0, 2.9, 0.045, k(FERRO, 1.25))
				_montante(wb, t, 0, 0.26, 0.0, 2.9, 0.225, k(FERRO, 1.45))
				for y in 5:
					ob.mat = GRANA
					for e: float in [-0.075, 0.075]:
						ob.cyl(t0 * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(e, 0.45 + y * 0.52, 0.22)), 0.022, 0.014, 0.025, 5, k(FERRO, 2.0))
			elif h(i, t0.origin.x + t0.origin.z, 5) < 0.4:
				ob.mat = GRANA
				CastelloStile._ruota(ob, t0 * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.2 + 0.9 * h(i, 7), 0.08)), 0.42, 0.12, k(OTTONE, 0.75), 16)
			elif h(i, s, 252) < 0.3:      # la colata di ruggine sotto la trave
				wb.mat = PIETRA
				_fondale(wb, t, -0.10, 0.06, 1.7, 2.66, 0.052, Color(0.115, 0.060, 0.038))
			ob.mat = 0
		"volta":
			wb.mat = PIETRA
			SotterraneiNuovi._conci(wb, t, i, s, 0.0, 2.80, 0.24, k(col, 0.95), 0.05)
			if m3 == 0:
				for y in 6:
					SotterraneiNuovi._concio(wb, t, -0.27 + 0.02 * (y % 2), 0.27 - 0.02 * (y % 2), 0.34 + y * 0.41, 0.34 + (y + 1) * 0.41, 0.30, k(col, 0.92 + 0.26 * h(i, y, 253)))
				_listello(wb, t, -0.34, 0.34, 0.20, 0.40, 0.42, k(col, 0.72))
				for e: float in [-1.0, 1.0]:
					_fondale(wb, t * Transform3D(Basis(Vector3.UP, e * PI * 0.5), Vector3(e * 0.26, 0, 0.15)), -0.15, 0.15, 0.3, 2.8, 0.0, k(col, 0.62))
			else:
				SotterraneiNuovi._fondo(wb, t, 0, 1.45, 0.70, 0.62, 0.062, NERO, 1.45)
				SotterraneiNuovi._ghiera(wb, t, 0, 1.45, 0.70, 0.62, 0.13, 0.0, 0.17, k(col, 1.15), 1.45, 5)
				if h(i, s, 254) < 0.35:      # l'acqua trova sempre da dove uscire
					_fondale(wb, t, 0.36, 0.46, 0.0, 1.5, 0.175, k(col, 0.45))
			for q in 3:
				SotterraneiNuovi._concio(wb, t, -0.5 + q / 3.0, -0.5 + (q + 1) / 3.0, 2.78, 3.0, 0.20 + 0.10 * h(i * 3 + q, 1), k(col, 0.80 + 0.42 * h(i * 3 + q, 5)))
		"cripta":
			wb.mat = PIETRA
			SotterraneiNuovi._conci(wb, t, i, s, 0.24, 2.84, 0.44, k(col, 0.55), 0.03)
			SotterraneiNuovi._zoccolo(wb, t, k(col, 0.50))
			if m3 == 0:
				SotterraneiNuovi._fascio(wb, t, 2.86, 0.080, k(col, 0.78), k(col, 0.95))
			else:      # la lapide: cornice, nome graffiato, e davanti il portafiori vuoto
				SotterraneiNuovi._fondo(wb, t, 0, 1.55, 0.66, 0.60, 0.085, k(col, 0.98), 1.10)
				SotterraneiNuovi._ghiera(wb, t, 0, 1.55, 0.66, 0.60, 0.075, 0.0, 0.14, k(col, 0.72), 1.10)
				wb.mat = LISCIO
				for r in 4:
					var l := 0.20 - 0.035 * (r % 2) - 0.05 * h(i, r)
					_fondale(wb, t, -l, l, 1.42 - r * 0.15, 1.45 - r * 0.15, 0.090, k(col, 0.28))
				_fondale(wb, t, -0.022, 0.022, 1.62, 1.92, 0.090, k(col, 0.28))
				_fondale(wb, t, -0.090, 0.090, 1.78, 1.82, 0.091, k(col, 0.28))
				ob.mat = GRANA
				ob.cyl(t0 * Transform3D(Basis.IDENTITY, Vector3(0.24 * w, 0.62, 0.13)), 0.022, 0.050, 0.15, 6, k(OTTONE, 0.75))
				if h(i, s, 255) < 0.6:
					for q in 3:
						ob.shard(t0 * Vector3(0.24 * w, 0.76, 0.13), t0 * Vector3(0.24 * w + (q - 1) * 0.07, 0.90 - 0.03 * q, 0.19), 0.016, 0.016, Color(0.105, 0.040, 0.045), 0.8, 0.0, 0.0)
				ob.mat = 0
			wb.mat = PIETRA
			SotterraneiNuovi._cornice(wb, t, 2.92, i, k(col, 0.80), false)
		_:
			_gotico(t, t0, i, col, w, vetro, m3, s, gi, wb, ob, luci)
	wb.mat = 0
	wb.grain = Vector3.ZERO


## boiserie d'ebano ad archi, carta damascata che si stacca, cornicione coi dentelli
static func _gotico(t: Transform3D, t0: Transform3D, i: int, col: Color, w: float, vetro: bool, m3: int, s: float, gi: Vector3, wb: W3DBuilder, ob: W3DBuilder, luci: Array) -> void:
	# la carta: tre teli, ognuno col suo tono; dove ha ceduto si vede l'intonaco umido e il lembo pende
	wb.mat = GRANA
	_fondale(wb, t, -0.5, 0.5, 1.6, 2.9, 0.020, Color(0.120, 0.105, 0.085))
	for q in 3:
		var x0 := -0.5 + q / 3.0
		var x1 := x0 + 1.0 / 3.0
		var cc := k(col, (0.72 + 0.26 * nz(i * 0.6 + q * 0.2, s * 0.6, 3)) * (0.94 + 0.12 * h(i * 3 + q, s, 256)))
		var st := h(i * 3 + q, s, 257)
		if st < 0.16 and not vetro:      # il telo e' sceso: resta su solo sotto, e il lembo si arriccia in fuori
			var y := 2.15 + 0.30 * h(i * 3 + q, s, 258)
			SotterraneiNuovi._f(wb, t * Vector3(x0, 1.7, 0.040), t * Vector3(x1, 1.7, 0.040), t * Vector3(x1, y + 0.10, 0.040), t * Vector3(x0, y - 0.05, 0.040), t.basis.z, cc)
			SotterraneiNuovi._f(wb, t * Vector3(x0, y - 0.05, 0.040), t * Vector3(x1, y + 0.10, 0.040), t * Vector3(x1 - 0.02, y - 0.12, 0.17), t * Vector3(x0 + 0.03, y - 0.26, 0.15), t.basis.z + t.basis.y, k(Color(0.17, 0.15, 0.115), 0.9))
		else:
			_fondale(wb, t, x0, x1, 1.7, 2.86, 0.040, cc)
			_fondale(wb, t, x0, x0 + 0.012, 1.7, 2.86, 0.042, k(cc, 0.6))
	if vetro:
		_vetrata(ob, t0, i, false)
		luci.append([t0 * Vector3(0.3, 1.9, 1.5), 1.25, Color(0.42, 0.58, 1.0)])
	else:
		ob.mat = GRANA
		for e: float in [-0.25, 0.25]:      # una mandorla con dentro la pupilla. Da lontano sono fiori
			if h(i * 3 + (0 if e < 0.0 else 2), s, 257) < 0.16:
				continue
			var d := t0 * Transform3D(Basis.IDENTITY, Vector3(e * w, 2.2 + (0.22 if e > 0.0 else -0.1), 0.044))
			ob.lastra(d, [Vector2(0, -0.2), Vector2(0.075, -0.09), Vector2(0.12, 0), Vector2(0.075, 0.09), Vector2(0, 0.2), Vector2(-0.075, 0.09), Vector2(-0.12, 0), Vector2(-0.075, -0.09)], 0.010, k(col, 1.34))
			ob.lastra(d * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.008)), [Vector2(0, -0.09), Vector2(0.055, 0), Vector2(0, 0.09), Vector2(-0.055, 0)], 0.010, k(col, 0.42))
		ob.mat = 0
	# la boiserie: fondo, due specchiature ad arco, montanti, zoccolo e cimasa
	wb.mat = LEGNO
	wb.grain = Vector3.UP
	_fondale(wb, t, -0.5, 0.5, 0.2, 1.70, 0.055, k(EBANO, 0.62))
	if not vetro:
		for e: float in [-0.25, 0.25]:
			wb.grain = Vector3.UP
			SotterraneiNuovi._fondo(wb, t, e, 1.10, 0.30, 0.34, 0.070, k(EBANO, 0.86 + 0.2 * h(i, e, 259)), 0.74)
			SotterraneiNuovi._ghiera(wb, t, e, 1.10, 0.30, 0.34, 0.042, 0.05, 0.125, k(EBANO, 1.55), 0.74, 4)
			for z: float in [-1.0, 1.0]:      # i trifogli negli angoli sopra l'arco
				wb.tri(t * Vector3(e + z * 0.19, 1.62, 0.10), t * Vector3(e + z * 0.19, 1.34, 0.10), t * Vector3(e + z * 0.06, 1.62, 0.10), k(EBANO, 1.05)) if z < 0.0 else wb.tri(t * Vector3(e + z * 0.19, 1.62, 0.10), t * Vector3(e + z * 0.06, 1.62, 0.10), t * Vector3(e + z * 0.19, 1.34, 0.10), k(EBANO, 1.05))
	wb.grain = Vector3.UP
	_montante(wb, t, 0.0, 0.070, 0.2, 1.68, 0.140, k(EBANO, 1.35))
	_montante(wb, t, 0.5, 0.070, 0.2, 1.68, 0.140, k(EBANO, 1.35))
	wb.grain = gi
	_listello(wb, t, -0.5, 0.5, 0.13, 0.26, 0.19, k(EBANO, 0.95))
	_listello(wb, t, -0.5, 0.5, 0.29, 0.06, 0.155, k(EBANO, 1.4))
	_listello(wb, t, -0.5, 0.5, 1.66, 0.07, 0.165, k(EBANO, 1.25))
	_listello(wb, t, -0.5, 0.5, 1.735, 0.08, 0.225, k(EBANO, 1.75))
	if m3 == 0 and not vetro:
		wb.grain = Vector3.UP
		for q in 3:      # il fascetto di colonnine, col capitello a foglie
			wb.cyl(t0 * Transform3D(Basis.IDENTITY, Vector3(-0.5 * w + (q - 1) * 0.085, 0.28, 0.14 + (0.05 if q == 1 else 0.0))), 0.050, 0.044, 2.35, 6, k(EBANO, 1.45), 0.05, false)
		wb.cyl(t0 * Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(-0.5 * w, 2.58, 0.14)), 0.12, 0.25, 0.16, 4, k(EBANO, 1.75))
		_listello(wb, t0, -0.5 * w - 0.17, -0.5 * w + 0.17, 0.18, 0.34, 0.30, k(EBANO, 1.1))
		_pinnacolo(ob, t0 * Vector3(-0.5 * w, 2.96, 0.17), 0.46, 0.075, k(EBANO, 1.9))
	wb.grain = gi
	_listello(wb, t, -0.5, 0.5, 2.72, 0.07, 0.10, k(EBANO, 1.15))
	for q in 4:
		_montante(wb, t, -0.375 + q * 0.25, 0.10, 2.75, 2.84, 0.145, k(EBANO, 1.5))
	_listello(wb, t, -0.5, 0.5, 2.88, 0.11, 0.20, k(EBANO, 1.35))
	_listello(wb, t, -0.5, 0.5, 2.97, 0.08, 0.27, k(EBANO, 1.8))
	wb.mat = GRANA
	_listello(wb, t, -0.5, 0.5, 2.815, 0.022, 0.150, k(OTTONE, 0.85))


## due lancette e l'occhio, coi vetri di prima; attorno la cornice vera, i piombi, e le tende che si ammucchiano a terra
static func _vetrata(ob: W3DBuilder, t: Transform3D, i: int, sacra: bool) -> void:
	var col := Color(0.150, 0.148, 0.165) if sacra else k(EBANO, 1.6)
	ob.mat = PIETRA if sacra else LEGNO
	ob.grain = Vector3.UP
	SotterraneiNuovi._fondo(ob, t, 0, 2.05, 0.92, 0.80, 0.120, k(col, 0.55), 1.30)
	SotterraneiNuovi._ghiera(ob, t, 0, 2.05, 0.92, 0.80, 0.085, 0.0, 0.235, k(col, 1.1), 1.30, 5)
	_montante(ob, t, 0, 0.055, 0.80, 2.15, 0.21, k(col, 1.15))
	_listello(ob, t, -0.58, 0.58, 0.73, 0.11, 0.30, k(col, 1.2))
	var vetri := [Color(0.42, 0.05, 0.08, 0.5), Color(0.08, 0.14, 0.42, 0.5), Color(0.42, 0.26, 0.05, 0.5), Color(0.06, 0.26, 0.2, 0.5)]
	for s: float in [-1.0, 1.0]:
		var v: Color = vetri[posmod(i + int(s), 4)] if sacra else CastelloStile.LUNA
		ob.mat = 0
		CastelloStile._ar(ob, t, Vector3(s * 0.21, 0.85, 0.165), 0.34, 1.5, 0.03, v)
		ob.mat = PIETRA if sacra else LEGNO
		SotterraneiNuovi._ghiera(ob, t, s * 0.21, 2.06, 0.34, 0.29, 0.030, 0.16, 0.205, k(col, 1.0), 1.20, 3)
		ob.mat = GRANA
		for y in 5:
			_fondale(ob, t, s * 0.21 - 0.17, s * 0.21 + 0.17, 1.03 + y * 0.25, 1.05 + y * 0.25, 0.186, NERO)
		_fondale(ob, t, s * 0.21 - 0.009, s * 0.21 + 0.009, 0.86, 2.28, 0.187, NERO)
	ob.mat = 0
	ob.palla(t * Vector3(0, 2.46, 0.165), Vector3(0.12, 0.12, 0.05), vetri[posmod(i, 4)] if sacra else CastelloStile.LUNA, 8, 4)
	ob.mat = PIETRA if sacra else LEGNO
	for q in 8:
		var a := Vector2.from_angle(TAU * q / 8.0) * 0.145 + Vector2(0, 2.46)
		var e := Vector2.from_angle(TAU * (q + 1) / 8.0) * 0.145 + Vector2(0, 2.46)
		SotterraneiNuovi._asta(ob, t * Vector3(a.x, a.y, 0.19), t * Vector3(e.x, e.y, 0.19), 0.022, 0.022, k(col, 1.1), 4)
	ob.grain = Vector3.ZERO
	if not sacra:
		var ci := CastelloInciso.new()
		ci.rn.seed = i * 7 + 3
		for s: float in [-1.0, 1.0]:
			for q in 3:
				var x: float = s * (0.50 + q * 0.12)
				ci.tubo([t * Vector3(x, 2.86, 0.27), t * Vector3(x + s * 0.05, 1.35, 0.30), t * Vector3(x - s * 0.02, 0.06, 0.36 + 0.05 * q)], [0.065, 0.060, 0.11], 6, Color(0.095, 0.022, 0.034) if q % 2 == 0 else Color(0.060, 0.014, 0.024))
			ci.tubo([t * Vector3(s * 0.46, 1.32, 0.38), t * Vector3(s * 0.62, 1.24, 0.44), t * Vector3(s * 0.80, 1.34, 0.36)], [0.035, 0.040, 0.035], 5, Color(0.26, 0.19, 0.08))
		ci.tubo([t * Vector3(-0.92, 2.88, 0.27), t * Vector3(0.92, 2.88, 0.27)], [0.035, 0.035], 6, Color(0.26, 0.19, 0.08), 0.0)
		for s: float in [-1.0, 1.0]:
			ci.palla(t * Vector3(s * 0.95, 2.88, 0.27), Vector3(0.07, 0.07, 0.07), Color(0.26, 0.19, 0.08), 6, 4)
		var n := ob.v.size()
		ob.v.append_array(ci.v)
		ob.c.append_array(ci.c)
		ob.take_mats(ci, n)
	ob.mat = 0
