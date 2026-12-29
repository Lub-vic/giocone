class_name CastelloStile
extends RefCounted
## L'ASPETTO DI CASTEL MALORA: gotico vittoriano, una casa in lutto. Pavimenti, muri, finestre e lumi a gas sono solo suoi:
## nessun altro interno li usa. Lo accende il metadato look_malora della scena (InterniStile.costruisci passa la mano qui).
##   look_pavimenti  uno per stanza: encausto spina damasco ottagoni tavolato funebre ferro cesto
##   look_muri       uno per stanza: gotico cappella piastrelle torre volta cripta
##   look_tinte_pavimenti, look_tinte_muri   un colore per stanza (per il muro gotico e' la carta da parati)
##   look_smussi     Vector3i(stanza, angolo 0 NO 1 NE 2 SO 3 SE, celle): gli angoli tagliati (absidi, torre ottagonale)
##   look_vetrate    Vector2i(stanza, x): le finestre a sesto acuto sul muro nord; la loro luce a terra la mette castello.gd
##   look_guide      corsie lunghe (Rect2i in celle)

const H := 3.0
const EBANO := Color(0.115, 0.07, 0.06)
const OTTONE := Color(0.5, 0.36, 0.13)
const FERRO := Color(0.1, 0.1, 0.115)
const NERO := Color(0.016, 0.014, 0.02)
const LUNA := Color(0.3, 0.44, 0.66, 0.55)


static func k(c: Color, f: float) -> Color:
	return InterniStile.k(c, f)


static func h(x: float, y: float, s := 0.0) -> float:
	return InterniStile.h(x, y, s)


## contorno di un arco a sesto acuto largo w e alto a (base in y = 0)
static func arco(w: float, a: float, n := 4) -> Array:
	var out: Array = [Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0)]
	var imp := a - w * 0.866      # due cerchi di raggio w coi centri alle imposte
	for i in n + 1:
		var t := PI / 3.0 * i / n
		out.append(Vector2(-w * 0.5 + cos(t) * w, imp + sin(t) * w))
	for i in range(n - 1, -1, -1):
		var t := PI / 3.0 * i / n
		out.append(Vector2(w * 0.5 - cos(t) * w, imp + sin(t) * w))
	return out


## una figura piana a terra (contorno in x, z), un colore solo; guardata dall'alto
static func piano(b: W3DBuilder, cont: Array, y: float, col: Color, t := Transform2D.IDENTITY) -> void:
	var cen := Vector2.ZERO
	for q: Vector2 in cont:
		cen += q
	cen = t * (cen / float(cont.size()))
	for i in cont.size():
		var a: Vector2 = t * (cont[i] as Vector2)
		var c: Vector2 = t * (cont[(i + 1) % cont.size()] as Vector2)
		b.tri(Vector3(cen.x, y, cen.y), Vector3(a.x, y, a.y), Vector3(c.x, y, c.y), col)


static func cerchio(r: float, n := 24, r2 := -1.0) -> Array:      # con r2: stella
	var out: Array = []
	for i in n:
		out.append(Vector2.from_angle(TAU * i / n) * (r if r2 < 0.0 or i % 2 == 0 else r2))
	return out


static func anello(b: W3DBuilder, c: Vector2, r0: float, r1: float, y: float, col: Color, n := 40) -> void:
	for i in n:
		var a := Vector2.from_angle(TAU * i / n)
		var d := Vector2.from_angle(TAU * (i + 1) / n)
		b.quad(Vector3(c.x + a.x * r0, y, c.y + a.y * r0), Vector3(c.x + a.x * r1, y, c.y + a.y * r1), Vector3(c.x + d.x * r1, y, c.y + d.y * r1), Vector3(c.x + d.x * r0, y, c.y + d.y * r0), col)


## le celle tagliate agli angoli: {cella: [stanza, angolo, sul taglio]}
static func smussate(look: Dictionary, stanze: Array) -> Dictionary:
	var out := {}
	for s: Vector3i in look.get("smussi", []):
		var r: Rect2i = stanze[s.x]
		for j in s.z:
			for i in s.z - j:
				var c := Vector2i(r.position.x + i if s.y % 2 == 0 else r.end.x - 1 - i, r.position.y + j if s.y < 2 else r.end.y - 1 - j)
				out[c] = [s.x, s.y, i + j == s.z - 1]
	return out


# ------------------------------------------------------------------ tutto insieme (come InterniStile.costruisci)
static func costruisci(look: Dictionary, celle: Dictionary, stanza: Callable, stanze: Array, fb: W3DBuilder, wb: W3DBuilder, ob: W3DBuilder) -> Dictionary:
	var luci: Array = []
	var smussi := smussate(look, stanze)
	var gruppi := {}
	for c: Vector2i in celle:
		var ri := int(stanza.call(c))
		if not gruppi.has(ri):
			gruppi[ri] = {}
		gruppi[ri][c] = true
	for c: Vector2i in smussi:
		if smussi[c][2]:
			gruppi[int(smussi[c][0])][c] = true
	for ri: int in gruppi:
		if CasaNuova.accesa:      # grafica nuova: gli stessi disegni, a pezzi veri
			if ri < 0:
				CastelloNuovo.soglie(fb, gruppi[ri])
			else:
				CastelloNuovo.pavimento(str(look["pavimenti"][ri]), gruppi[ri], stanze[ri], look["tinte_pavimenti"][ri], fb, ob, ri)
		elif ri < 0:
			_soglie(fb, gruppi[ri])
		else:
			_pavimento(str(look["pavimenti"][ri]), gruppi[ri], stanze[ri], look["tinte_pavimenti"][ri], fb, ob, ri)
	for g: Rect2i in look.get("guide", []):
		if CasaNuova.accesa:
			CastelloNuovo.corsia(fb, g)
		else:
			_corsia(fb, g)
	fb.mat = 0
	_muri(look, celle, stanza, stanze, smussi, wb, ob, luci)
	wb.mat = 0
	ob.mat = 0
	return {"manto": InterniStile.manto(str(look.get("manto", "")), celle, look, celle), "luci": luci}


# ------------------------------------------------------------------ pavimenti
static func _q(b: W3DBuilder, x0: float, z0: float, x1: float, z1: float, y: float, col: Color) -> void:
	InterniStile._q(b, x0, z0, x1, z1, y, col)


static func _soglie(fb: W3DBuilder, celle: Dictionary) -> void:      # i passaggi: pietra nera consumata in mezzo
	fb.mat = W3DBuilder.M_ROCK
	for c: Vector2i in celle:
		_q(fb, c.x, c.y, c.x + 1, c.y + 1, 0.0, Color(0.05, 0.045, 0.05))
		_q(fb, c.x + 0.02, c.y + 0.02, c.x + 0.98, c.y + 0.98, 0.012, k(Color(0.17, 0.155, 0.16), 0.85 + 0.3 * h(c.x, c.y, 4)))


static func _pavimento(tp: String, celle: Dictionary, r: Rect2i, col: Color, fb: W3DBuilder, ob: W3DBuilder, ri: int) -> void:
	var cen := Vector2(r.position) + Vector2(r.size) * 0.5
	match tp:
		"encausto":      # piastrelle encaustiche: stelle a otto punte e croci, fascia di bordo, e al centro il quadrante dell'ora ferma
			fb.mat = W3DBuilder.M_PLAIN
			var rosso := Color(col.r * 1.25, col.g * 0.62, col.b * 0.52)
			var crema := Color(col.r * 1.75, col.g * 1.65, col.b * 1.38)
			for c: Vector2i in celle:
				var u := 0.86 + 0.28 * InterniStile.nz(c.x * 0.45, c.y * 0.45, 6)      # il passo di chi ha camminato
				var q := Vector2(c) + Vector2(0.5, 0.5)
				_q(fb, c.x, c.y, c.x + 1, c.y + 1, 0.0, k(col, 0.32))
				var bordo := _fila(c, r)
				if bordo == 0:
					_q(fb, c.x + 0.02, c.y + 0.02, c.x + 0.98, c.y + 0.98, 0.01, k(rosso, 0.75 * u))
					piano(fb, cerchio(0.32, 4), 0.016, k(col, 0.4), Transform2D(0, q))
					piano(fb, cerchio(0.17, 4), 0.022, k(crema, 0.7 * u), Transform2D(0, q))
					continue
				if q.distance_to(cen) < 3.4 and ri == 0:
					continue
				if posmod(c.x + c.y, 2) == 0:
					piano(fb, cerchio(0.5, 16, 0.36), 0.012, k(crema, 0.62 * u), Transform2D(0, q))
					piano(fb, cerchio(0.3, 8, 0.2), 0.018, k(rosso, u), Transform2D(0, q))
					piano(fb, cerchio(0.1, 4), 0.024, k(col, 0.35), Transform2D(0, q))
				else:
					piano(fb, cerchio(0.48, 4), 0.012, k(col, 0.85 * u), Transform2D(0, q))
					piano(fb, cerchio(0.27, 4), 0.018, k(rosso, 0.6 * u), Transform2D(0, q))
			if ri == 0:
				_quadrante(fb, cen, 3.3, col, rosso, crema)
		"spina":         # quercia affumicata a spina di pesce, fascia nera lungo i muri
			fb.mat = W3DBuilder.M_WOOD
			for c: Vector2i in celle:
				_q(fb, c.x, c.y, c.x + 1, c.y + 1, 0.0, k(col, 0.3))
			var passo := 0.3
			for m in range(-2, int(r.size.x / 0.92) + 3):
				for n in range(-3, int(r.size.y / 0.424) + 4):
					for s in 2:
						var p := Vector2(r.position) + Vector2(m * 0.92 + s * 0.46, n * 0.424)
						if not celle.has(Vector2i(p.floor())) or _fila(Vector2i(p.floor()), r) == 0:
							continue
						var v := h(m * 2 + s, n, ri)
						var tn := k(col, 0.72 + 0.55 * v)
						piano(fb, [Vector2(-0.31, -passo * 0.47), Vector2(0.31, -passo * 0.47), Vector2(0.31, passo * 0.47), Vector2(-0.31, passo * 0.47)], 0.012, tn, Transform2D(PI * 0.25 if s == 0 else -PI * 0.25, p))
			fb.mat = W3DBuilder.M_WOOD
			for c: Vector2i in celle:
				if _fila(c, r) == 0:
					_q(fb, c.x, c.y, c.x + 1, c.y + 1, 0.02, k(col, 0.42))
					fb.mat = W3DBuilder.M_PLAIN
					piano(fb, cerchio(0.2, 4), 0.026, k(col, 0.95), Transform2D(0, Vector2(c) + Vector2(0.5, 0.5)))
					fb.mat = W3DBuilder.M_WOOD
		"damasco":       # tappeto da muro a muro: grandi mandorle damascate, consumato dove si passa
			fb.mat = W3DBuilder.M_PLAIN
			for c: Vector2i in celle:
				_q(fb, c.x, c.y, c.x + 1, c.y + 1, 0.0, k(col, (0.8 if _fila(c, r) > 0 else 0.5) * (0.9 + 0.2 * InterniStile.nz(c.x * 0.4, c.y * 0.4, 2))))
			var mandorla: Array = [Vector2(0, -0.92), Vector2(0.3, -0.55), Vector2(0.44, 0), Vector2(0.3, 0.55), Vector2(0, 0.92), Vector2(-0.3, 0.55), Vector2(-0.44, 0), Vector2(-0.3, -0.55)]
			for c: Vector2i in celle:
				if posmod(c.y + (c.x % 2), 2) == 0 and _fila(c, r) > 0 and _fila(c + Vector2i(0, 1), r) > 0 and celle.has(c + Vector2i(0, 1)):
					var q := Transform2D(0, Vector2(c) + Vector2(0.5, 1.0))
					piano(fb, mandorla, 0.008, k(col, 1.22), q)
					piano(fb, mandorla.map(func(v): return v * 0.8), 0.014, k(col, 0.66), q)
					piano(fb, cerchio(0.24, 12, 0.13), 0.02, k(col, 1.5), q)
					piano(fb, [Vector2(0, -0.6), Vector2(0.1, -0.36), Vector2(-0.1, -0.36)], 0.02, k(col, 1.4), q)
					piano(fb, [Vector2(0, 0.6), Vector2(0.1, 0.36), Vector2(-0.1, 0.36)], 0.02, k(col, 1.4), q)
		"ottagoni":      # cucina: ottagoni chiari e tozzetti neri, macchiati
			fb.mat = W3DBuilder.M_PLAIN
			for c: Vector2i in celle:
				_q(fb, c.x, c.y, c.x + 1, c.y + 1, 0.0, Color(0.04, 0.04, 0.045))
				for i in 4:
					var q := Vector2(c) + Vector2(0.25 + 0.5 * (i % 2), 0.25 + 0.5 * floorf(i / 2.0))
					var sporco := smoothstep(0.45, 0.85, InterniStile.nz(q.x * 0.7, q.y * 0.7, 9))
					var tn := k(col, 0.62 + 0.24 * h(q.x * 2, q.y * 2)).lerp(Color(0.13, 0.07, 0.05), sporco * 0.75)
					piano(fb, cerchio(0.262, 8), 0.012, tn, Transform2D(PI / 8.0, q))
		"tavolato":      # assi larghe imbiancate, quasi tutte consumate
			fb.mat = W3DBuilder.M_WOOD
			for c: Vector2i in celle:
				_q(fb, c.x, c.y, c.x + 1, c.y + 1, 0.0, k(col, 0.25))
				for i in 2:
					var v := h(floorf((c.y + i * 2) / 5.0) + i * 3, c.x, 3)
					var tn := k(col, 0.75 + 0.45 * v).lerp(k(col, 0.5), smoothstep(0.5, 0.9, InterniStile.nz(c.x * 0.6, c.y * 0.5, 4)))
					_q(fb, c.x + i * 0.5 + 0.012, c.y, c.x + i * 0.5 + 0.488, c.y + (0.97 if posmod(c.y + i * 2, 5) == 4 else 1.0), 0.012, tn)
		"funebre":       # marmo nero con l'intarsio bianco: croci quadrilobate
			fb.mat = W3DBuilder.M_ROCK
			for c: Vector2i in celle:
				_q(fb, c.x, c.y, c.x + 1, c.y + 1, 0.0, k(col, 1.5))
				var a := posmod(c.x, 2) == 0
				var d := posmod(c.y, 2) == 0
				_q(fb, c.x + (0.03 if a else 0.0), c.y + (0.03 if d else 0.0), c.x + (1.0 if a else 0.97), c.y + (1.0 if d else 0.97), 0.012, k(col, 0.42 + 0.14 * h(floorf(c.x / 2.0), floorf(c.y / 2.0), 7)))
			for c: Vector2i in celle:
				if posmod(c.x, 2) == 0 and posmod(c.y, 2) == 0 and celle.has(c + Vector2i(1, 1)) and _fila(c, r) > 0 and _fila(c + Vector2i(1, 1), r) > 0:
					var q := Vector2(c) + Vector2(1, 1)
					for i in 4:
						piano(fb, cerchio(0.15, 9), 0.018, k(col, 0.85), Transform2D(0, q + Vector2.from_angle(TAU * i / 4.0) * 0.3))
					piano(fb, cerchio(0.24, 4), 0.022, k(col, 0.5), Transform2D(0, q))
		"ferro":         # piastre rivettate della torre; al centro le ore incise in ottone
			fb.mat = W3DBuilder.M_ROCK
			for c: Vector2i in celle:
				_q(fb, c.x, c.y, c.x + 1, c.y + 1, 0.0, k(col, 0.25))
				var a := posmod(c.x + (c.y / 2) % 2, 2) == 0
				var d := posmod(c.y, 2) == 0
				_q(fb, c.x + (0.03 if a else 0.0), c.y + (0.03 if d else 0.0), c.x + (1.0 if a else 0.97), c.y + (1.0 if d else 0.97), 0.012, k(col, 0.75 + 0.35 * h(floorf((c.x + (c.y / 2) % 2) / 2.0), floorf(c.y / 2.0), 5)))
				piano(fb, cerchio(0.05, 6), 0.02, k(col, 1.7), Transform2D(0, Vector2(c) + Vector2(0.12 if a else 0.88, 0.12 if d else 0.88)))
			fb.mat = W3DBuilder.M_PLAIN
			var ot := k(OTTONE, 0.55)
			anello(fb, cen + Vector2(0, 1), 4.7, 4.82, 0.024, ot, 56)
			anello(fb, cen + Vector2(0, 1), 3.55, 3.62, 0.024, ot, 48)
			_ore(fb, cen + Vector2(0, 1), 4.15, 0.95, 0.024, ot)
		_:               # cesto: mattoni a canestro, umidi
			fb.mat = W3DBuilder.M_ROCK
			for c: Vector2i in celle:
				_q(fb, c.x, c.y, c.x + 1, c.y + 1, 0.0, k(col, 0.25))
				var dritto := posmod(c.x + c.y, 2) == 0
				var um := 1.0 - 0.45 * smoothstep(0.4, 0.8, InterniStile.nz(c.x * 0.35, c.y * 0.35, 8))
				for i in 3:
					var tn := k(col, (0.75 + 0.5 * h(c.x * 3 + i, c.y, 3)) * um)
					var a := 0.02 + i / 3.0
					if dritto:
						_q(fb, c.x + 0.02, c.y + a, c.x + 0.98, c.y + a + 0.3, 0.012, tn)
					else:
						_q(fb, c.x + a, c.y + 0.02, c.x + a + 0.3, c.y + 0.98, 0.012, tn)


## quante celle dal bordo della stanza
static func _fila(c: Vector2i, r: Rect2i) -> int:
	return mini(mini(c.x - r.position.x, r.end.x - 1 - c.x), mini(c.y - r.position.y, r.end.y - 1 - c.y))


## i numeri romani: aste e croci, bastano a leggere un orologio
static func _ore(fb: W3DBuilder, c: Vector2, rag: float, alto: float, y: float, col: Color) -> void:
	var rom := ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
	for i in 12:
		var a := TAU * i / 12.0
		var t := Transform2D(a, c + Vector2(sin(a), -cos(a)) * rag)
		var s: String = rom[i]
		var x := -0.13 * (s.length() - 1) * alto
		for l in s:
			var o := Transform2D(0, Vector2(x, 0))
			var w := 0.035 * alto
			var hh := alto * 0.42
			var asta: Array = [Vector2(-w, -hh), Vector2(w, -hh), Vector2(w, hh), Vector2(-w, hh)]
			if l == "I":
				piano(fb, asta, y, col, t * o)
			elif l == "X":
				piano(fb, asta, y, col, t * o * Transform2D(0.33, Vector2.ZERO))
				piano(fb, asta, y, col, t * o * Transform2D(-0.33, Vector2.ZERO))
			else:
				piano(fb, asta, y, col, t * o * Transform2D(0.17, Vector2(0.07 * alto, 0)))
				piano(fb, asta, y, col, t * o * Transform2D(-0.17, Vector2(-0.07 * alto, 0)))
			x += 0.26 * alto


static func _quadrante(fb: W3DBuilder, c: Vector2, r: float, col: Color, rosso: Color, crema: Color) -> void:
	piano(fb, cerchio(r, 40), 0.012, k(col, 0.42), Transform2D(0, c))
	anello(fb, c, r - 0.14, r, 0.02, k(crema, 0.7))
	anello(fb, c, r - 1.02, r - 0.96, 0.02, k(crema, 0.6))
	piano(fb, cerchio(r - 1.06, 24, (r - 1.06) * 0.55), 0.02, k(rosso, 0.75), Transform2D(PI / 24.0, c))
	piano(fb, cerchio((r - 1.06) * 0.52, 16, 0.55), 0.028, k(crema, 0.6), Transform2D(0, c))
	piano(fb, cerchio(0.5, 20), 0.034, k(col, 0.4), Transform2D(0, c))
	_ore(fb, c, r - 0.55, 0.72, 0.024, k(crema, 0.85))
	for l in [[0.0, 1.35, 0.16], [-TAU / 60.0, 2.15, 0.1]]:      # un minuto a mezzanotte
		piano(fb, [Vector2(-l[2] * 0.4, 0.3), Vector2(-l[2], -l[1] * 0.6), Vector2(0, -l[1]), Vector2(l[2], -l[1] * 0.6), Vector2(l[2] * 0.4, 0.3)], 0.042, NERO, Transform2D(l[0], c))


static func _corsia(fb: W3DBuilder, g: Rect2i) -> void:
	fb.mat = W3DBuilder.M_PLAIN
	var a := Vector2(g.position)
	var e := Vector2(g.end)
	_q(fb, a.x + 0.08, a.y + 0.08, e.x - 0.08, e.y - 0.08, 0.05, Color(0.025, 0.02, 0.028))
	_q(fb, a.x + 0.2, a.y + 0.2, e.x - 0.2, e.y - 0.2, 0.056, k(OTTONE, 0.5))
	_q(fb, a.x + 0.26, a.y + 0.26, e.x - 0.26, e.y - 0.26, 0.062, Color(0.15, 0.02, 0.035))
	var lungo := g.size.y > g.size.x
	var n := maxi(g.size.x, g.size.y)
	for i in n:
		var q := Vector2(g.position.x + g.size.x * 0.5, a.y + i + 0.5) if lungo else Vector2(a.x + i + 0.5, g.position.y + g.size.y * 0.5)
		piano(fb, cerchio(0.42, 8, 0.24), 0.068, Color(0.24, 0.05, 0.055) if i % 2 == 0 else Color(0.05, 0.03, 0.04), Transform2D(0, q))
		piano(fb, cerchio(0.13, 4), 0.074, k(OTTONE, 0.6), Transform2D(0, q))


# ------------------------------------------------------------------ muri
static func _muri(look: Dictionary, celle: Dictionary, stanza: Callable, stanze: Array, smussi: Dictionary, wb: W3DBuilder, ob: W3DBuilder, luci: Array) -> void:
	var muri: Array = look["muri"]
	var tinte: Array = look["tinte_muri"]
	var vetrate: Array = look.get("vetrate", [])
	var muro := {}
	for c: Vector2i in celle:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var v := c + Vector2i(dx, dy)
				if not celle.has(v) and not smussi.has(v):
					muro[v] = true
	for c: Vector2i in smussi:      # dietro l'angolo tagliato
		if not smussi[c][2]:
			muro[c] = true
	for c: Vector2i in muro:
		var facce: Array = []
		for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
			if celle.has(c + d):
				facce.append([Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), Vector3(c.x + 0.5 + d.x * 0.5, 0, c.y + 0.5 + d.y * 0.5)), c.x if d.x == 0 else c.y, d, int(stanza.call(c + d))])
		_massa(wb, Vector3(c.x + 0.5, 0, c.y + 0.5))
		if CasaNuova.accesa:
			SotterraneiNuovi._cima(wb, c, H, CastelloNuovo.TESTA, not facce.is_empty())
			wb.mat = 0
		for f: Array in facce:
			var ri: int = f[3]
			var tp := str(muri[ri]) if ri >= 0 else "gotico"
			var vetro: bool = f[2] == Vector2i(0, 1) and ri >= 0 and vetrate.has(Vector2i(ri, c.x - (stanze[ri] as Rect2i).position.x))
			_faccia(tp, f[0], int(f[1]), tinte[ri] if ri >= 0 else Color(0.12, 0.09, 0.1), 1.0, vetro, wb, ob, luci)
	for s: Vector3i in look.get("smussi", []):      # il muro di traverso
		var r: Rect2i = stanze[s.x]
		var o := Vector2(r.position.x if s.y % 2 == 0 else r.end.x, r.position.y if s.y < 2 else r.end.y)
		var vx := 1.0 if s.y % 2 == 0 else -1.0
		var vz := 1.0 if s.y < 2 else -1.0
		var a := o + Vector2(s.z * vx, 0)
		var b := o + Vector2(0, s.z * vz)
		var verso := Vector2(vx, vz).normalized()
		var pezzi := roundi(s.z * 1.4142)
		var w := s.z * 1.4142 / pezzi
		for i in pezzi:
			var p := b.lerp(a, (i + 0.5) / pezzi)
			_faccia(str(muri[s.x]), Transform3D(Basis(Vector3.UP, atan2(verso.x, verso.y)), Vector3(p.x, 0, p.y)), i * 3, tinte[s.x], w, false, wb, ob, luci)
		wb.mat = W3DBuilder.M_PLAIN      # la testa del muro
		wb.tri(Vector3(o.x, H, o.y), Vector3(a.x, H, a.y), Vector3(b.x, H, b.y), Color(0.03, 0.026, 0.034))
		wb.quad(Vector3(b.x, 0, b.y), Vector3(a.x, 0, a.y), Vector3(a.x, H, a.y), Vector3(b.x, H, b.y), k(tinte[s.x], 0.5))


## il pieno del muro: dall'alto e' un taglio nero, comanda la stanza
static func _massa(wb: W3DBuilder, p: Vector3) -> void:
	wb.mat = W3DBuilder.M_PLAIN
	wb.box(Transform3D(Basis.IDENTITY, p + Vector3(0, H * 0.5, 0)), Vector3(1, H, 1), Color(0.03, 0.026, 0.034), 0.0)


static func _bx(b: W3DBuilder, t: Transform3D, p: Vector3, s: Vector3, col: Color, j := 0.05) -> void:
	b.box(t * Transform3D(Basis.IDENTITY, p), s, col, j)


static func _ar(b: W3DBuilder, t: Transform3D, p: Vector3, w: float, a: float, sp: float, col: Color) -> void:
	b.lastra(t * Transform3D(Basis.IDENTITY, p), arco(w, a, 3), sp, col)


## una faccia di muro larga w (x lungo il muro, z verso la stanza)
static func _faccia(tp: String, t: Transform3D, i: int, col: Color, w: float, vetro: bool, wb: W3DBuilder, ob: W3DBuilder, luci: Array) -> void:
	if CasaNuova.accesa:
		CastelloNuovo.faccia(tp, t, i, col, w, vetro, wb, ob, luci)
		return
	var m3 := posmod(i, 3)
	var cresta := k(OTTONE, 0.55)
	match tp:
		"cappella":      # pietra scura, costoloni a fascio e finestre cieche; le vetrate vere
			wb.mat = W3DBuilder.M_STONE
			_bx(wb, t, Vector3(0, 1.5, 0.02), Vector3(w, H, 0.06), col)
			_bx(wb, t, Vector3(0, 0.16, 0.12), Vector3(w, 0.32, 0.26), k(col, 0.6))
			wb.mat = 0
			if vetro:
				_vetrata(ob, t, i, true)
				luci.append([t * Vector3(0, 2.0, 1.2), 1.1, Color(0.65, 0.35, 0.75)])
			elif m3 != 0:
				_ar(ob, t, Vector3(0, 0.5, 0.06), 0.74, 2.1, 0.03, k(col, 0.35))
				_ar(ob, t, Vector3(0, 0.55, 0.075), 0.56, 1.85, 0.03, k(col, 0.6))
			if m3 == 0 and not vetro:
				for q in 3:
					wb.cyl(t * Transform3D(Basis.IDENTITY, Vector3((q - 1) * 0.16, 0.3, 0.14 + (0.12 if q == 1 else 0.0))), 0.11, 0.1, 2.5, 7, k(col, 1.15), 0.04)
				_bx(wb, t, Vector3(0, 2.86, 0.22), Vector3(0.6, 0.2, 0.44), k(col, 1.3))
				wb.shard(t * Vector3(0, 2.9, 0.26), t * Vector3(0, 3.32, 0.3), 0.1, 0.1, k(col, 1.5), 0.3, 0.0, 0.0)
			_bx(wb, t, Vector3(0, 2.94, 0.06), Vector3(w, 0.14, 0.16), k(col, 0.9))
		"piastrelle":    # cucina: piastrelle fino a mezza altezza, sopra calce affumicata
			wb.mat = W3DBuilder.M_PLASTER
			_bx(wb, t, Vector3(0, 2.2, 0.02), Vector3(w, 1.6, 0.05), k(col, 0.55 + 0.25 * h(i, t.origin.z, 3)))
			wb.mat = W3DBuilder.M_PLAIN
			_bx(wb, t, Vector3(0, 0.75, 0.03), Vector3(w, 1.5, 0.05), k(col, 0.3))
			for r in 4:
				for q in 3:
					var v := h(i * 3 + q, r, t.origin.z)
					if v > 0.07:
						_bx(ob, t, Vector3((q - 1) * w / 3.0, 0.2 + r * 0.34, 0.062), Vector3(w / 3.0 - 0.025, 0.315, 0.02), k(Color(0.42, 0.43, 0.36), 0.7 + 0.4 * v), 0.0)
			_bx(wb, t, Vector3(0, 1.56, 0.07), Vector3(w, 0.09, 0.1), Color(0.06, 0.13, 0.09))
			_bx(wb, t, Vector3(0, 2.9, 0.05), Vector3(w, 0.2, 0.12), k(EBANO, 0.8))
			if vetro:
				_vetrata(ob, t, i, false)
		"torre":         # mattone nero, travi di ferro imbullonate, qualche ruota incastrata nel muro
			wb.mat = W3DBuilder.M_STONE
			_bx(wb, t, Vector3(0, 1.5, 0.02), Vector3(w, H, 0.06), k(col, 0.85 + 0.3 * h(i, 2)))
			wb.mat = 0
			for y in [0.3, 2.75]:
				_bx(wb, t, Vector3(0, y, 0.09), Vector3(w, 0.16, 0.12), FERRO)
				ob.cyl(t * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, y, 0.15)), 0.05, 0.04, 0.05, 6, k(FERRO, 2.2))
			if m3 == 0:
				_bx(wb, t, Vector3(0, 1.5, 0.12), Vector3(0.22, 2.9, 0.18), k(FERRO, 1.2))
				_bx(wb, t, Vector3(0, 1.5, 0.22), Vector3(0.34, 2.9, 0.05), k(FERRO, 1.5))
			elif h(i, t.origin.x + t.origin.z, 5) < 0.4:
				_ruota(ob, t * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.2 + 0.9 * h(i, 7), 0.08)), 0.42, 0.12, k(OTTONE, 0.6), 12)
		"volta":         # cantina e cisterna: arconi di mattone con le nicchie nere
			wb.mat = W3DBuilder.M_STONE
			_bx(wb, t, Vector3(0, 1.5, 0.02), Vector3(w, H, 0.06), col)
			wb.mat = 0
			if m3 == 0:
				wb.mat = W3DBuilder.M_ROCK
				_bx(wb, t, Vector3(0, 1.4, 0.16), Vector3(0.5, 2.8, 0.32), k(col, 1.1))
				_bx(wb, t, Vector3(0, 0.2, 0.22), Vector3(0.64, 0.4, 0.44), k(col, 0.7))
			else:
				_ar(ob, t, Vector3(0, 0.0, 0.055), 0.9, 2.3, 0.03, k(col, 1.35))
				_ar(ob, t, Vector3(0, 0.0, 0.075), 0.7, 2.05, 0.03, NERO)
			wb.mat = W3DBuilder.M_ROCK
			for q in 3:
				_bx(wb, t, Vector3((q - 1) * w / 3.0, 2.9, 0.1), Vector3(w / 3.0 - 0.02, 0.2, 0.22 + 0.1 * h(i * 3 + q, 1)), k(col, 0.8 + 0.5 * h(i * 3 + q, 5)))
		"cripta":        # marmo nero: lapidi ad arco coi nomi, una corona di ferro ogni tanto
			wb.mat = W3DBuilder.M_ROCK
			_bx(wb, t, Vector3(0, 1.5, 0.02), Vector3(w, H, 0.06), k(col, 0.4))
			_bx(wb, t, Vector3(0, 0.14, 0.12), Vector3(w, 0.28, 0.26), k(col, 0.3))
			if m3 == 0:
				wb.cyl(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.28, 0.16)), 0.15, 0.13, 2.4, 8, k(col, 0.7), 0.03)
				_bx(wb, t, Vector3(0, 2.78, 0.18), Vector3(0.46, 0.22, 0.4), k(col, 0.95))
			else:
				_ar(ob, t, Vector3(0, 0.36, 0.06), 0.82, 1.95, 0.04, k(OTTONE, 0.5))
				_ar(ob, t, Vector3(0, 0.4, 0.085), 0.7, 1.8, 0.04, k(col, 1.25))
				for r in 4:
					_bx(ob, t, Vector3(0, 1.45 - r * 0.16, 0.11), Vector3(0.44 - 0.07 * (r % 2) - 0.1 * h(i, r), 0.035, 0.012), NERO, 0.0)
				_bx(ob, t, Vector3(0, 1.72, 0.11), Vector3(0.05, 0.24, 0.012), NERO, 0.0)
				_bx(ob, t, Vector3(0, 1.76, 0.11), Vector3(0.16, 0.05, 0.012), NERO, 0.0)
			_bx(wb, t, Vector3(0, 2.92, 0.07), Vector3(w, 0.16, 0.16), k(col, 0.75))
		_:               # gotico: boiserie d'ebano ad archi acuti, carta damascata coi segni dell'umido, cornice e pinnacoli
			wb.mat = 0
			_bx(wb, t, Vector3(0, 2.25, 0.02), Vector3(w, 1.5, 0.05), k(col, 0.8 + 0.3 * InterniStile.nz(i * 0.6, t.origin.z * 0.6, 3)), 0.02)
			wb.mat = W3DBuilder.M_WOOD
			_bx(wb, t, Vector3(0, 0.85, 0.05), Vector3(w, 1.7, 0.1), EBANO)
			_bx(wb, t, Vector3(0, 0.12, 0.12), Vector3(w, 0.24, 0.16), k(EBANO, 0.7))
			_bx(wb, t, Vector3(0, 1.72, 0.12), Vector3(w, 0.09, 0.2), k(EBANO, 1.9))
			wb.mat = 0
			if vetro:
				_vetrata(ob, t, i, false)
				luci.append([t * Vector3(0.3, 1.9, 1.5), 1.25, Color(0.42, 0.58, 1.0)])
			else:
				for s: float in [-0.25, 0.25]:
					_ar(ob, t, Vector3(s * w, 0.3, 0.115), 0.42 * w, 1.28, 0.03, k(EBANO, 1.8))
					_ar(ob, t, Vector3(s * w, 0.34, 0.135), 0.31 * w, 1.1, 0.03, k(EBANO, 0.55))
					# la carta da parati: una mandorla con dentro la pupilla. Da lontano sono fiori
					var d := t * Transform3D(Basis.IDENTITY, Vector3(s * w, 2.2 + (0.22 if s > 0.0 else -0.1), 0.05))
					ob.lastra(d, [Vector2(0, -0.2), Vector2(0.13, 0), Vector2(0, 0.2), Vector2(-0.13, 0)], 0.012, k(col, 1.75))
					ob.lastra(d * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.01)), [Vector2(0, -0.09), Vector2(0.06, 0), Vector2(0, 0.09), Vector2(-0.06, 0)], 0.012, k(col, 0.4))
			if m3 == 0 and not vetro:
				wb.mat = W3DBuilder.M_WOOD
				wb.cyl(t * Transform3D(Basis.IDENTITY, Vector3(-0.5 * w, 0.2, 0.15)), 0.1, 0.08, 2.6, 7, k(EBANO, 1.6), 0.04)
				_bx(wb, t, Vector3(-0.5 * w, 2.84, 0.18), Vector3(0.32, 0.16, 0.34), k(EBANO, 2.0))
				wb.mat = 0
				ob.shard(t * Vector3(-0.5 * w, 2.9, 0.24), t * Vector3(-0.5 * w, 3.34, 0.24), 0.07, 0.07, cresta, 0.3, 0.0, 0.0)
			wb.mat = W3DBuilder.M_WOOD
			_bx(wb, t, Vector3(0, 2.92, 0.1), Vector3(w, 0.14, 0.2), k(EBANO, 1.3))
			wb.mat = 0
			_bx(ob, t, Vector3(0, 2.99, 0.17), Vector3(w, 0.03, 0.05), cresta, 0.03)


## due lancette e un quadrilobo; coi tendaggi di crespo, o (cappella) coi vetri di colore
static func _vetrata(ob: W3DBuilder, t: Transform3D, i: int, sacra: bool) -> void:
	_ar(ob, t, Vector3(0, 0.75, 0.13), 1.0, 2.2, 0.06, k(EBANO, 1.7) if not sacra else Color(0.12, 0.12, 0.14))
	var vetri := [Color(0.42, 0.05, 0.08, 0.5), Color(0.08, 0.14, 0.42, 0.5), Color(0.42, 0.26, 0.05, 0.5), Color(0.06, 0.26, 0.2, 0.5)]
	for s in [-1.0, 1.0]:
		var v: Color = vetri[posmod(i + int(s), 4)] if sacra else LUNA
		_ar(ob, t, Vector3(s * 0.21, 0.85, 0.165), 0.34, 1.5, 0.03, v)
		for y in 3:
			_bx(ob, t, Vector3(s * 0.21, 1.15 + y * 0.36, 0.185), Vector3(0.34, 0.03, 0.02), NERO, 0.0)
	ob.palla(t * Vector3(0, 2.42, 0.16), Vector3(0.14, 0.14, 0.06), vetri[posmod(i, 4)] if sacra else LUNA, 8, 4)
	if sacra:
		return
	for s in [-1.0, 1.0]:      # tende pesanti, raccolte: la stoffa arriva a terra e si ammucchia
		for q in 3:
			var x: float = s * (0.46 + q * 0.13)
			ob.tubo([t * Vector3(x, 2.85, 0.24), t * Vector3(x + s * 0.03, 1.5, 0.28), t * Vector3(x - s * 0.02, 0.1, 0.34 + 0.05 * q)], [0.08, 0.075, 0.12], 6, Color(0.13, 0.025, 0.04) if q % 2 == 0 else Color(0.075, 0.015, 0.03), 0.05)
	_bx(ob, t, Vector3(0, 2.88, 0.26), Vector3(1.7, 0.07, 0.07), k(OTTONE, 0.7))


static func _ruota(b: W3DBuilder, t: Transform3D, r: float, sp: float, col: Color, denti: int) -> void:
	b.cyl(t, r, r, sp, 18, col, 0.03)
	b.cyl(t * Transform3D(Basis.IDENTITY, Vector3(0, sp, 0)), r * 0.72, r * 0.72, 0.012, 18, k(col, 0.35), 0.0)
	for i in 5:
		b.box(t * Transform3D(Basis(Vector3.UP, TAU * i / 5.0), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(r * 0.38, sp + 0.02, 0)), Vector3(r * 0.72, 0.03, r * 0.13), col, 0.03)
	b.cyl(t * Transform3D(Basis.IDENTITY, Vector3(0, sp, 0)), r * 0.2, r * 0.16, 0.07, 8, k(col, 1.3), 0.0)
	for i in denti:
		var a := TAU * i / denti
		b.box(t * Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * (r + 0.03), sp * 0.5, -sin(a) * (r + 0.03))), Vector3(0.1, sp, r * 0.24), k(col, 0.85), 0.03)


# ------------------------------------------------------------------ i lumi a gas: braccio d'ottone e tulipano di vetro
static func lume(ob: W3DBuilder, p: Vector2) -> void:
	var b := Vector3(p.x, 0, p.y)
	ob.lastra(Transform3D(Basis.IDENTITY, b + Vector3(0, 1.85, 0.08)), [Vector2(0, -0.3), Vector2(0.13, -0.05), Vector2(0.08, 0.2), Vector2(0, 0.32), Vector2(-0.08, 0.2), Vector2(-0.13, -0.05)], 0.05, OTTONE)
	for s in [-1.0, 1.0]:
		ob.tubo([b + Vector3(0, 1.8, 0.1), b + Vector3(s * 0.14, 1.66, 0.26), b + Vector3(s * 0.3, 1.8, 0.36)], [0.03, 0.028, 0.03], 5, OTTONE, 0.0)
		var q := b + Vector3(s * 0.3, 1.82, 0.36)
		ob.cyl(Transform3D(Basis.IDENTITY, q), 0.05, 0.13, 0.2, 8, Color(0.75, 0.55, 0.28, 0.62), 0.0, false)
		ob.shard(q + Vector3(0, 0.03, 0), q + Vector3(0, 0.26, 0), 0.045, 0.045, Color(1.0, 0.82, 0.45, 0.2), 0.35, 0.0, 0.0)
