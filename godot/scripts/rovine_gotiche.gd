class_name RovineGotiche
extends CattedraleNuova
## Le grandi rovine della grafica nuova, stessa mano della cattedrale. Ingombri, varchi e bracieri sono quelli della scena di
## sempre (le collisioni restano le sue). Le salva tetti_fuori_costruisci.gd in scenes/oggetti_nuovi/<tipo>/, coi pezzi come nodi.
## Muri grandi: il paramento e' fatto di facce sole sopra la malta scura, i conci interi stanno dove il muro finisce o sporge.

const ROVINE := ["castello_in_rovina", "monastero_in_rovina", "forte_di_palizzata", "villaggio_abbandonato", "anfiteatro_in_rovina",
	"tempio_nel_ghiaccio", "arco_in_rovina", "campanile_crollato", "colonne_crollate", "rovine_di_marmo",
	"ingresso_di_miniera", "accampamento_di_banditi", "edicola", "cerchio_di_menhir", "rifugio_di_ghiaccio",
	"obelisco", "arco_di_roccia", "guglia_di_basalto", "guglie_di_ghiaccio"]
const ARDESIA := Color(0.098, 0.092, 0.108)
const RIGA := 0.74
const CHIARO := {"Muri": 1.62, "Sculture": 1.55, "Tetti": 1.35, "Legno": 1.35, "Ferro": 1.2, "Finestre": 0.50}      # la pietra delle rovine sta all'aperto: piu' chiara di quella della cattedrale

const TINTE := {"forte_di_palizzata": {"Legno": Color(2.15, 1.75, 1.30), "Tetti": Color(2.30, 1.95, 1.55), "Stoffa": Color(2.5, 2.35, 2.1), "Muri": Color(1.7, 1.55, 1.3)},
	"villaggio_abbandonato": {"Legno": Color(1.75, 1.45, 1.12), "Tetti": Color(2.0, 1.75, 1.48), "Stoffa": Color(2.2, 2.1, 1.9), "Muri": Color(1.25, 1.19, 1.08)},
	"anfiteatro_in_rovina": {"Muri": Color(1.22, 1.14, 1.02), "Sculture": Color(1.18, 1.12, 1.02)},
	"tempio_nel_ghiaccio": {"Muri": Color(1.45, 1.70, 1.95), "Sculture": Color(1.45, 1.70, 1.95), "Stoffa": Color(1.55, 1.55, 1.55)},
	"rovine_di_marmo": {"Sculture": Color(1.75, 1.68, 1.55), "Muri": Color(1.75, 1.68, 1.55)}, "colonne_crollate": {"Sculture": Color(1.25, 1.2, 1.12)},
	"ingresso_di_miniera": {"Legno": Color(1.9, 1.55, 1.18), "Muri": Color(0.92, 0.90, 0.95)}, "edicola": {"Sculture": Color(1.2, 1.15, 1.08), "Muri": Color(1.2, 1.15, 1.08)},
	"accampamento_di_banditi": {"Legno": Color(2.0, 1.6, 1.22), "Stoffa": Color(2.4, 2.2, 1.95)},
	"rifugio_di_ghiaccio": {"Muri": Color(0.66, 0.95, 1.22), "Legno": Color(1.7, 1.45, 1.15)}}

var no := FastNoiseLite.new()
var ingombri: Array = []      # le collisioni della scena di sempre, per chi cambia pianta da una variante all'altra


static func rovina(tipo: String, seme: int, cols: Array = []) -> Dictionary:
	var g := RovineGotiche.new()
	g.ingombri = cols
	g.r.seed = seme
	g.no.seed = seme % 1000
	g.no.frequency = 0.16
	for f: RefCounted in [g.ferro, g.pietra, g.legno, g.cera, g.stoffa, g.muri, g.tetto, g.vetri]:
		(f.rn as RandomNumberGenerator).seed = g.r.randi()
	g.call("_" + tipo)
	var out := {}
	for q: Array in [["Muri", g.muri, 15.0], ["Tetti", g.tetto, 8.0], ["Finestre", g.vetri, 7.0], ["Ferro", g.ferro, 8.0], ["Sculture", g.pietra, 15.0], ["Legno", g.legno, 9.0], ["Cera", g.cera, 7.0], ["Stoffa", g.stoffa, 7.0]]:
		if (q[1].v as PackedVector3Array).size() > 0:
			var k: float = CHIARO.get(q[0], 1.0)
			var ti: Color = (TINTE.get(tipo, {}) as Dictionary).get(q[0], Color.WHITE)      # la tinta propria del luogo
			for i in (q[1].c as PackedColorArray).size():
				var c: Color = q[1].c[i]
				q[1].c[i] = Color(c.r * k * ti.r, c.g * k * ti.g, c.b * k * ti.b, lerpf(c.a, 1.0, 0.45) if q[0] == "Finestre" else c.a)
			out[q[0]] = [q[1], q[2]]
	return out


# ------------------------------------------------------------------ il mestiere delle rovine
func _umido(v: float) -> Color:
	var c := _v(CONCIO, 0.11) * lerpf(0.76, 1.0, smoothstep(0.0, 2.4, v))
	c.a = 1.0
	return c


## muro lungo da u0 a u1. cima(u): dove finisce; vano(v): [a, b] aperto, o []
func parato(t: Transform3D, u0: float, u1: float, spesso: float, cima: Callable, vano := Callable(), dietro := true) -> void:
	var top := 0.0
	for i in 25:
		top = maxf(top, cima.call(lerpf(u0, u1, i / 24.0)))
	var v := 0.0
	var riga := 0
	muri.t = t
	while v < top - 0.15:
		var h := RIGA * r.randf_range(0.9, 1.1)
		var tratti: Array = [[u0, u1]]
		var bu: Array = vano.call(v + h * 0.5) if vano.is_valid() else []
		if not bu.is_empty():
			tratti = [[u0, bu[0]], [bu[1], u1]]
		for tr: Array in tratti:
			var lung: float = tr[1] - tr[0]
			if lung < 0.15:
				continue
			var n := maxi(1, roundi(lung / 1.42))
			var tagli: Array = [tr[0]]
			for i in range(1, n):
				tagli.append(tr[0] + lung * (i + (0.25 if riga % 2 == 0 else -0.22) + r.randf_range(-0.12, 0.12)) / n)
			tagli.append(tr[1])
			for i in n:
				var a: float = tagli[i]
				var b: float = tagli[i + 1]
				var ci: float = cima.call((a + b) * 0.5)
				if v + h * 0.55 > ci:
					continue
				var c := _umido(v)
				if v + h * 2.3 > ci or (not bu.is_empty() and (i == 0 or i == n - 1)):      # qui il muro finisce: conci interi
					var s := spesso * 0.5 + r.randf_range(-0.05, 0.05)
					muri.prisma(PackedVector2Array([_p(a + 0.02, v), _p(b - 0.02, v), _p(b - 0.02, v + h - 0.02), _p(a + 0.02, v + h - 0.02)]), -s if dietro else 0.0, s, 0.0, c)
					continue
				for e: float in ([-1.0, 1.0] if dietro else [1.0]):
					if e > 0.0 and r.randf() < 0.10:      # ogni tanto uno sporge
						muri.prisma(PackedVector2Array([_p(a + 0.03, v + 0.03), _p(b - 0.03, v + 0.03), _p(b - 0.03, v + h - 0.03), _p(a + 0.03, v + h - 0.03)]), 0.0, spesso * 0.5 + 0.10, 0.0, c)
					else:
						_quadro(a + 0.03, b - 0.03, v + 0.03, v + h - 0.03, e * spesso * 0.5, c)
					_quadro(a, b, v, v + h, e * (spesso * 0.5 - 0.05), SCURO)
		v += h
		riga += 1
	muri.t = Transform3D.IDENTITY


func _quadro(a: float, b: float, v0: float, v1: float, y: float, c: Color) -> void:
	muri.faccia(PackedVector3Array([Vector3(a, y, -v0), Vector3(b, y, -v0), Vector3(b, y, -v1), Vector3(a, y, -v1)]), Vector3((a + b) * 0.5, 0, -(v0 + v1) * 0.5), Vector3.RIGHT, c)


## merlo gotico: un concio alto col cappello a punta
func merlo(p: Vector3, giro: float, largo: float, alto: float, sp: float) -> void:
	pietra.t = Transform3D(Basis(Vector3.UP, giro + r.randf_range(-0.03, 0.03)), p)
	var b := PackedVector2Array([Vector2(-largo, -sp) * 0.5, Vector2(largo, -sp) * 0.5, Vector2(largo, sp) * 0.5, Vector2(-largo, sp) * 0.5])
	var c := _v(CONCIO, 0.12)
	pietra.prisma(b, 0.0, alto, 0.0, c)
	var g := PackedVector2Array()
	for q in b:
		g.append(q * 1.16)
	pietra.prisma(g, alto, alto + 0.13, 0.0, c * 1.15)
	for e: float in [-1.0, 1.0]:      # due falde
		pietra.faccia(PackedVector3Array([Vector3(-largo * 0.58, alto + 0.13, e * sp * 0.58), Vector3(largo * 0.58, alto + 0.13, e * sp * 0.58), Vector3(largo * 0.58, alto + 0.46, 0), Vector3(-largo * 0.58, alto + 0.46, 0)]), Vector3(0, alto, 0), Vector3.RIGHT, c * 1.12)
		pietra.faccia(PackedVector3Array([Vector3(e * largo * 0.58, alto + 0.13, -sp * 0.58), Vector3(e * largo * 0.58, alto + 0.13, sp * 0.58), Vector3(e * largo * 0.58, alto + 0.46, 0)]), Vector3(0, alto, 0), Vector3.UP, c * 1.05)
	pietra.t = Transform3D.IDENTITY


## un tratto di cinta fra a e b: cammino di ronda, mensole, merli, contrafforti. frana: [all'inizio, alla fine]
func cinta(a: Vector2, b: Vector2, fuori: Vector2, alta: float, spesso: float, frana: Array, ricca := true) -> void:
	var fu := Vector3(fuori.x, 0, fuori.y)
	var t := parete(Vector3(a.x, 0, a.y), fu)
	var lu := a.distance_to(b)
	var se := signf(t.basis.x.dot(Vector3(b.x - a.x, 0, b.y - a.y)))
	var sale := a.x * 1.7 + a.y * 3.1
	var cima := func(u: float) -> float:
		var d := absf(u)
		var x := alta - maxf(0.0, no.get_noise_2d(d * 1.1, sale) - 0.16) * 13.0
		if frana[0]:
			x = minf(x, 1.1 + d * 1.25 + no.get_noise_1d(d * 9.0) * 1.2)
		if frana[1]:
			x = minf(x, 1.1 + (lu - d) * 1.25 + no.get_noise_1d(d * 9.0 + 70.0) * 1.2)
		return maxf(x, 0.8)
	parato(t, minf(0.0, se * lu), maxf(0.0, se * lu), spesso, cima)
	var passo := 1.62
	var n := int(lu / passo)
	for i in n:
		var d := (i + 0.5) * lu / n
		var intero: bool = cima.call(se * d) > alta - 0.05 and cima.call(se * (d - 0.8)) > alta - 0.4 and cima.call(se * (d + 0.8)) > alta - 0.4
		if not intero:
			continue
		var p := t * Vector3(se * d, 0, 0)
		var giro := atan2(fu.x, fu.z)
		pietra.t = Transform3D(Basis(Vector3.UP, giro), p + Vector3(0, alta + 0.02, 0) + fu * 0.10)
		pietra.cassa(Vector3(lu / n - 0.03, 0.18, spesso + 0.55), _v(CONCIO * 0.94, 0.10), 0.03)
		pietra.t = Transform3D.IDENTITY
		merlo(p + fu * (spesso * 0.5 + 0.10) + Vector3(0, alta + 0.1, 0), giro, 0.98, 1.05, 0.46)
		if ricca:
			pietra.t = Transform3D(Basis(Vector3.UP, giro), p + fu * (spesso * 0.5 + 0.12) + Vector3(0, alta - 0.34, 0))
			pietra.cassa(Vector3(0.34, 0.56, 0.34), CONCIO * 0.86)
			pietra.t = Transform3D.IDENTITY
	if ricca:
		var m := maxi(1, roundi(lu / 6.2))
		for i in m:
			var d := (i + 0.5) * lu / m
			var ci: float = minf(cima.call(se * d), alta - 1.0)
			if ci < 3.0:
				continue
			for lato: float in [1.0, -1.0]:
				var p := t * Vector3(se * d, 0, 0) + fu * lato * (spesso * 0.5 + 0.14)
				for q in 3:
					muri.t = Transform3D(Basis(Vector3.UP, atan2(fu.x, fu.z)), p + Vector3(0, ci * (q + 0.5) / 3.2, 0) - fu * lato * q * 0.09)
					muri.cassa(Vector3(1.15 - q * 0.16, ci / 3.2, 0.62), _umido(q * 1.4), 0.10)
				muri.t = Transform3D.IDENTITY
				if ci > alta - 1.2 and i % 2 == 0 and lato > 0.0:
					doccione(p + fu * 0.25 + Vector3(0, ci - 0.1, 0), atan2(fu.x, fu.z), 1.7)
		for i in m:
			var u := se * (i + 0.02) * lu / m
			if i > 0 and cima.call(u) > 5.4:      # feritoie a croce
				vetri.t = t
				vetri.prisma(PackedVector2Array([_p(u - 0.09, 2.6), _p(u + 0.09, 2.6), _p(u + 0.09, 4.5), _p(u - 0.09, 4.5)]), -spesso * 0.5 - 0.03, spesso * 0.5 + 0.03, 0.0, SCURO * 0.4)
				vetri.prisma(PackedVector2Array([_p(u - 0.34, 3.65), _p(u + 0.34, 3.65), _p(u + 0.34, 3.85), _p(u - 0.34, 3.85)]), -spesso * 0.5 - 0.03, spesso * 0.5 + 0.03, 0.0, SCURO * 0.4)
				vetri.t = Transform3D.IDENTITY


## torre tonda. cima(angolo) = altezza. dentro: a che quota sta il solaio che si vede da sopra
func tonda(ce: Vector3, ra: float, cima: Callable, dentro: float) -> void:
	var n := roundi(TAU * ra / 1.28)
	var top := 0.0
	for i in n:
		top = maxf(top, cima.call(TAU * i / n))
	var v := 0.0
	var riga := 0
	while v < top - 0.15:
		var h := RIGA * r.randf_range(0.92, 1.08)
		var rr := ra - 0.30 * smoothstep(0.0, 2.6, v)
		for i in n:
			var a0 := TAU * (i + (0.5 if riga % 2 == 0 else 0.0)) / n
			var a1 := a0 + TAU / n
			var ci: float = cima.call(fposmod((a0 + a1) * 0.5, TAU))
			if v + h * 0.55 > ci:
				continue
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var c := _umido(v)
			if v + h * 2.3 > ci or r.randf() < 0.06:
				var q0 := ce + d0 * rr
				var q1 := ce + d1 * rr
				var q2 := ce + d1 * (rr - 0.85)
				var q3 := ce + d0 * (rr - 0.85)
				muri.prisma(PackedVector2Array([Vector2(q0.x, q0.z), Vector2(q1.x, q1.z), Vector2(q2.x, q2.z), Vector2(q3.x, q3.z)]), ce.y + v, ce.y + v + h - 0.02, 0.0, c)
				continue
			var s := 0.03 / rr
			var e0 := Vector3(cos(a0 + s), 0, sin(a0 + s)) * rr + ce
			var e1 := Vector3(cos(a1 - s), 0, sin(a1 - s)) * rr + ce
			var y := Vector3.UP
			muri.faccia(PackedVector3Array([e0 + y * (v + 0.03), e1 + y * (v + 0.03), e1 + y * (v + h - 0.03), e0 + y * (v + h - 0.03)]), ce + y * v, Vector3.UP, c)
			muri.faccia(PackedVector3Array([ce + d0 * (rr - 0.07) + y * v, ce + d1 * (rr - 0.07) + y * v, ce + d1 * (rr - 0.07) + y * (v + h), ce + d0 * (rr - 0.07) + y * (v + h)]), ce + y * v, Vector3.UP, SCURO)
			if v > dentro - 0.7:      # il rovescio, dove da sopra si guarda dentro
				var me := ce + (d0 + d1) * 0.5 * (rr + 2.0) + y * v
				muri.faccia(PackedVector3Array([ce + d0 * (rr - 0.8) + y * v, ce + d1 * (rr - 0.8) + y * v, ce + d1 * (rr - 0.8) + y * (v + h), ce + d0 * (rr - 0.8) + y * (v + h)]), me, Vector3.UP, c * 0.7)
		v += h
		riga += 1
	_solaio(ce + Vector3(0, dentro, 0), ra - 0.9, ra - 0.9, true)


## il solaio di una torre scoperchiata: assi, qualcuna caduta nel buio
func _solaio(ce: Vector3, rx: float, rz: float, tondo: bool) -> void:
	var g := PackedVector3Array()
	for i in 14:
		var d := Vector3(cos(TAU * i / 14.0), 0, sin(TAU * i / 14.0))
		if not tondo:
			d /= maxf(absf(d.x), absf(d.z))
		g.append(ce + Vector3(d.x * rx, -0.5, d.z * rz) * Vector3(1.05, 1, 1.05))
	muri.faccia(g, ce - Vector3(0, 2, 0), Vector3.RIGHT, SCURO * 0.45)
	var n := maxi(3, int(rx * 2.0 / 0.52))
	for i in n:
		var x := lerpf(-rx, rx, (i + 0.5) / n)
		var l := sqrt(maxf(0.05, 1.0 - pow(x / rx, 2.0))) * rz if tondo else rz
		if r.randf() < 0.22:
			continue
		var a := -l
		var b := l
		if r.randf() < 0.4:
			b = l * r.randf_range(-0.3, 0.6)
		legno.t = Transform3D(Basis(Vector3.UP, r.randf_range(-0.03, 0.03)), ce + Vector3(x, r.randf_range(-0.06, 0.02), (a + b) * 0.5))
		legno.cassa(Vector3(rx * 2.0 / n - 0.05, 0.10, b - a), _v(LEGNO * 0.95, 0.22), 0.0, 0.02, Vector3.BACK)
	legno.t = Transform3D.IDENTITY


## la corona di una torre tonda: mensole, parapetto sporgente, merli
func corona(ce: Vector3, ra: float, merli := true) -> void:
	var n := roundi(TAU * ra / 1.55)
	for i in n:
		var a := TAU * (i + 0.5) / n
		var d := Vector3(cos(a), 0, sin(a))
		var giro := atan2(d.x, d.z)
		pietra.t = Transform3D(Basis(Vector3.UP, giro), ce + d * (ra + 0.05) - Vector3(0, 0.36, 0))
		pietra.cassa(Vector3(0.36, 0.60, 0.46), CONCIO * 0.86)
		pietra.t = Transform3D(Basis(Vector3.UP, giro), ce + d * (ra - 0.05) + Vector3(0, 0.12, 0))
		pietra.cassa(Vector3(TAU * (ra + 0.35) / n - 0.02, 0.36, 0.80), _v(CONCIO * 1.04, 0.08), 0.05)
		pietra.t = Transform3D.IDENTITY
		if merli and r.randf() > 0.10:
			merlo(ce + d * (ra + 0.05) + Vector3(0, 0.28, 0), giro, 0.88, 0.95, 0.46)


## tetto a cono di lastre, coi buchi: buco = angolo dove e' sfondato, o -1
func cono(p: Vector3, ra: float, alta: float, buco := -1.0) -> void:
	var giri := 12
	for g in giri:
		var f0 := float(g) / giri
		var f1 := float(g + 1) / giri
		var r0 := ra * (1.0 - f0) * (1.0 + 0.10 * (1.0 - f0))      # la falda si apre verso la gronda
		var r1 := ra * (1.0 - f1) * (1.0 + 0.10 * (1.0 - f1))
		var n := maxi(6, roundi(TAU * r0 / 0.74))
		for i in n:
			var a0 := TAU * (i + (g % 2) * 0.5) / n
			var a1 := a0 + TAU / n * 0.97
			if buco >= 0.0 and absf(angle_difference((a0 + a1) * 0.5, buco)) < 0.62 + r.randf_range(-0.2, 0.2) and f0 > 0.10 and f0 < 0.62:
				continue
			var sc := r.randf_range(0.02, 0.10)
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			tetto.faccia(PackedVector3Array([p + d0 * (r0 + sc) + Vector3(0, alta * f0 - 0.07, 0), p + d1 * (r0 + sc) + Vector3(0, alta * f0 - 0.07, 0), p + d1 * r1 + Vector3(0, alta * f1 + 0.05, 0), p + d0 * r1 + Vector3(0, alta * f1 + 0.05, 0)]), p + Vector3(0, alta * f0 - 0.3, 0), Vector3.UP, _v(ARDESIA, 0.20))
	if buco >= 0.0:
		for i in 7:
			var a := buco + (i - 3) * 0.24
			legno.palo(p + Vector3(cos(a), 0, sin(a)) * ra * 0.94 + Vector3(0, 0.15, 0), p + Vector3(cos(a) * ra * 0.30, alta * 0.66, sin(a) * ra * 0.30), 0.075, 0.06, 4, LEGNO * 0.85)
		tetto.palo(p + Vector3(0, 0.05, 0), p + Vector3(0, alta * 0.6, 0), ra * 0.80, ra * 0.10, 10, SCURO * 0.5)
	guglia(p + Vector3(0, alta - 0.12, 0), 2.0)


## torre quadra dal muro spesso; rotta: cade in diagonale verso "verso"
func quadra(ce: Vector3, lx: float, lz: float, alta: float, verso := Vector2.ZERO, frana := 0.0) -> void:
	var minimo := alta
	for q: Array in [[Vector3.BACK, lx, lz], [Vector3.FORWARD, lx, lz], [Vector3.RIGHT, lz, lx], [Vector3.LEFT, lz, lx]]:
		var fu: Vector3 = q[0]
		var t := parete(ce + fu * (float(q[2]) * 0.5 - 0.45), fu)
		var cima := func(u: float) -> float:
			if frana <= 0.0:
				return alta
			var w := t * Vector3(u, 0, 0) - ce
			var x := Vector2(w.x / lx, w.z / lz).dot(verso) + 0.12
			return alta - maxf(0.0, x) * frana + no.get_noise_2d(w.x * 6.0 + ce.x, w.z * 6.0) * 1.6
		parato(t, -float(q[1]) * 0.5 + (0.0 if absf(fu.z) > 0.5 else 0.9), float(q[1]) * 0.5 - (0.0 if absf(fu.z) > 0.5 else 0.9), 0.9, cima)
		for i in 5:
			minimo = minf(minimo, cima.call((i / 4.0 - 0.5) * float(q[1]) * 0.9))
	_solaio(ce + Vector3(0, clampf(minimo - 0.9, 0.6, alta - 0.9), 0), lx * 0.5 - 0.9, lz * 0.5 - 0.9, false)
	if frana <= 0.0:
		for q: Array in [[Vector3.BACK, lx, lz], [Vector3.FORWARD, lx, lz], [Vector3.RIGHT, lz, lx], [Vector3.LEFT, lz, lx]]:
			var fu: Vector3 = q[0]
			var la := Vector3.UP.cross(fu)
			var n := maxi(2, roundi(float(q[1]) / 1.55))
			var giro := atan2(fu.x, fu.z)
			for i in n:
				var p := ce + la * (((i + 0.5) / n - 0.5) * float(q[1])) + fu * float(q[2]) * 0.5
				pietra.t = Transform3D(Basis(Vector3.UP, giro), p + Vector3(0, alta - 0.38, 0) + fu * 0.05)
				pietra.cassa(Vector3(0.34, 0.58, 0.42), CONCIO * 0.86)
				pietra.t = Transform3D(Basis(Vector3.UP, giro), p + Vector3(0, alta + 0.10, 0) - fu * 0.05)
				pietra.cassa(Vector3(float(q[1]) / n, 0.34, 0.80), _v(CONCIO * 1.04, 0.08), 0.04)
				pietra.t = Transform3D.IDENTITY
				merlo(p + Vector3(0, alta + 0.26, 0), giro, 0.88, 0.95, 0.46)
	else:
		macerie(ce + Vector3(verso.x * lx * 0.75, 0, verso.y * lz * 0.75), 2.4, 16)


func macerie(ce: Vector3, largo: float, n: int) -> void:
	for i in n:
		var a := r.randf() * TAU
		var d := sqrt(r.randf()) * largo
		var s := r.randf_range(0.20, 0.52) * (1.15 - 0.5 * d / largo)
		var p := ce + Vector3(cos(a) * d, s * 0.35, sin(a) * d)
		if i % 3 == 0:
			muri.t = Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.4, 0.4), r.randf() * TAU, r.randf_range(-0.4, 0.4))), p)
			muri.cassa(Vector3(s * 2.0, s * 1.05, s * 1.2), _v(CONCIO * 0.95, 0.16), 0.04)
			muri.t = Transform3D.IDENTITY
		else:
			pietra.roccia(p, Vector3(s, s * 0.7, s * 0.9), _v(CONCIO * 0.9, 0.16))


## colonna a fascio; intera porta il capitello
func colonna(p: Vector3, alta: float, ra: float, intera: bool) -> void:
	pietra.palo(p, p + Vector3(0, 0.42, 0), ra * 1.55, ra * 1.3, 8, CONCIO * 0.85)
	pietra.palo(p + Vector3(0, 0.40, 0), p + Vector3(0, alta, 0), ra * 0.78, ra * 0.74, 8, CONCIO)
	for i in 4:
		var d := Vector3(cos(i * PI / 2 + PI / 4), 0, sin(i * PI / 2 + PI / 4)) * ra * 0.78
		pietra.palo(p + d + Vector3(0, 0.40, 0), p + d + Vector3(0, alta - (0.0 if intera else r.randf_range(0.1, 0.8)), 0), ra * 0.27, ra * 0.27, 5, CONCIO * 1.12)
	if intera:
		pietra.palo(p + Vector3(0, alta - 0.05, 0), p + Vector3(0, alta + 0.45, 0), ra * 0.85, ra * 1.5, 8, CONCIO * 1.08)


## braciere di ferro: la luce sta gia' nelle lampade della scena di sempre
func braciere(p: Vector3) -> void:
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		var d := Vector3(cos(a), 0, sin(a))
		ferro.palo(p + d * 0.34, p + d * 0.13 + Vector3(0, 0.75, 0), 0.032, 0.032, 4, FERRO)
	ferro.palo(p + Vector3(0, 0.62, 0), p + Vector3(0, 0.98, 0), 0.14, 0.36, 8, FERRO)
	for i in 8:
		var a := TAU * i / 8.0
		var d := Vector3(cos(a), 0, sin(a)) * 0.35
		ferro.palo(p + d + Vector3(0, 0.95, 0), p + d * 1.12 + Vector3(0, 1.20, 0), 0.030, 0.005, 3, FERRO)
	for i in 5:
		cera.roccia(p + Vector3(r.randf_range(-0.16, 0.16), 1.0, r.randf_range(-0.16, 0.16)), Vector3(0.10, 0.09, 0.10), FUOCO if i % 2 == 0 else Color(0.45, 0.10, 0.04, 0.72))


## lastricato a facce sole, che si perde nella terra
func lastre(da: Vector2, a: Vector2, y: float, passo: float, col: Color, piene: float) -> void:
	var nz := roundi((a.y - da.y) / passo)
	for iz in nz:
		var z0 := lerpf(da.y, a.y, float(iz) / nz)
		var z1 := lerpf(da.y, a.y, float(iz + 1) / nz)
		var x := da.x + (0.0 if iz % 2 == 0 else -passo * 0.4)
		while x < a.x - 0.1:
			var l := passo * r.randf_range(0.8, 1.4)
			var x0 := maxf(x, da.x)
			var x1 := minf(x + l, a.x)
			x += l
			if x1 - x0 < 0.2 or no.get_noise_2d((x0 + x1) * 1.4, z0 * 2.8) * 1.6 + r.randf_range(-0.10, 0.10) > piene:
				continue
			var h := y + r.randf_range(0.0, 0.035)
			var g := 0.035
			muri.faccia(PackedVector3Array([Vector3(x0 + g, h, z0 + g), Vector3(x1 - g, h, z0 + g), Vector3(x1 - g, h, z1 - g), Vector3(x0 + g, h, z1 - g)]), Vector3((x0 + x1) * 0.5, -1.0, z0), Vector3.RIGHT, _v(col, 0.07))


func gabbia(p: Vector3, lunga: float) -> void:
	ferro.palo(p, p - Vector3(0, lunga, 0), 0.030, 0.030, 3, FERRO)
	var c := p - Vector3(0, lunga, 0)
	ferro.palo(c - Vector3(0, 0.32, 0), c, 0.42, 0.05, 8, FERRO)
	for i in 8:
		var d := Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * 0.40
		ferro.palo(c + d - Vector3(0, 0.3, 0), c + d * 0.9 - Vector3(0, 1.75, 0), 0.028, 0.028, 3, FERRO)
	ferro.palo(c - Vector3(0, 1.75, 0), c - Vector3(0, 1.85, 0), 0.38, 0.30, 8, FERRO)
	stoffa.palo(c - Vector3(0, 1.72, 0), c - Vector3(0.06, 0.85, 0.05), 0.24, 0.11, 6, STOFFA)      # chi ci e' rimasto


# ------------------------------------------------------------------ il castello: x -30..30, z -24..24, il portone a sud
func _castello_in_rovina() -> void:
	const X := 30.0
	const Z := 24.0
	const H := 7.4
	muri.faccia(PackedVector3Array([Vector3(-X, 0.03, -Z), Vector3(X, 0.03, -Z), Vector3(X, 0.03, Z), Vector3(-X, 0.03, Z)]), Vector3(0, -3, 0), Vector3.RIGHT, Color(0.066, 0.063, 0.066))
	lastre(Vector2(-X + 1, -Z + 1), Vector2(X - 1, Z - 1), 0.05, 1.25, CONCIO * 0.60, 0.13)
	lastre(Vector2(-3.4, -7.0), Vector2(3.4, Z + 3.0), 0.09, 1.0, CONCIO * 0.80, 0.42)      # la via che porta al mastio
	# la cinta, con le tre brecce di sempre
	for q: Array in [[Vector2(-X, -Z), Vector2(-19.3, -Z), Vector2.UP, [false, true]], [Vector2(-12.5, -Z), Vector2(X, -Z), Vector2.UP, [true, false]],
			[Vector2(X, -Z), Vector2(X, 1.95), Vector2.RIGHT, [false, true]], [Vector2(X, 9.13), Vector2(X, Z), Vector2.RIGHT, [true, false]],
			[Vector2(X, Z), Vector2(11.0, Z), Vector2.DOWN, [false, false]], [Vector2(-11.0, Z), Vector2(-X, Z), Vector2.DOWN, [false, false]],
			[Vector2(-X, Z), Vector2(-X, -9.33), Vector2.LEFT, [false, true]], [Vector2(-X, -16.5), Vector2(-X, -Z), Vector2.LEFT, [true, false]]]:
		cinta(q[0], q[1], q[2], H, 2.0, q[3])
	macerie(Vector3(-15.9, 0, -Z - 0.4), 2.6, 14)
	macerie(Vector3(X + 1.4, 0, 5.5), 2.4, 14)
	macerie(Vector3(-X - 1.4, 0, -12.9), 2.4, 14)
	# le torri d'angolo: due col tetto, due crollate
	tonda(Vector3(-X, 0, -Z), 4.5, func(_a: float) -> float: return 11.0, 10.2)
	corona(Vector3(-X, 11.0, -Z), 4.3, false)
	cono(Vector3(-X, 11.3, -Z), 4.6, 7.4, 0.9)
	tonda(Vector3(X, 0, Z), 4.5, func(_a: float) -> float: return 11.6, 10.6)
	corona(Vector3(X, 11.6, Z), 4.3)
	for q: Array in [[Vector3(X, 0, -Z), 11.6, -0.6], [Vector3(-X, 0, Z), 9.6, 2.4]]:
		var alta: float = q[1]
		var ve: float = q[2]
		tonda(q[0], 4.5, func(a: float) -> float: return alta - maxf(0.0, cos(a - ve) + 0.25) * alta * 0.50 + no.get_noise_2d(cos(a) * 14.0, sin(a) * 14.0 + ve * 30.0) * 2.4, alta * 0.34)
		macerie((q[0] as Vector3) + Vector3(cos(ve), 0, sin(ve)) * 4.9, 2.8, 24)
	quadra(Vector3(-X, 0, 0), 6.8, 6.8, 10.4)
	quadra(Vector3(X, 0, 0), 6.8, 6.8, 10.2, Vector2(0.4, 1.0), 7.5)
	# il portone: due torri, l'arco, la saracinesca a meta'
	quadra(Vector3(-7.4, 0, Z), 7.2, 7.2, 11.9)
	quadra(Vector3(7.4, 0, Z), 7.2, 7.2, 12.2, Vector2(1.0, -0.5), 5.0)
	for ex: float in [-1.0, 1.0]:
		for ez: float in [-1.0, 1.0]:
			pinnacolo(Vector3(-7.4 + ex * 3.55, 11.9, Z + ez * 3.55), 1.2, 0.34, 2.2)
	var pf := parete(Vector3(0, 0, Z), Vector3.BACK)
	const PA := 3.0
	const PV := 2.9
	parato(pf, -3.8, 3.8, 2.6, func(u: float) -> float: return 9.2 - maxf(0.0, u - 0.6) * 0.45, func(v: float) -> Array:
		if v <= PV:
			return [-PA - 0.3, PA + 0.3]
		var q := pow(1.3 * PA, 2.0) - pow(v - PV, 2.0)
		var x := (sqrt(q) - 0.3 * PA) if q > 0.0 else 0.0
		return [-x - 0.2, x + 0.2] if x > 0.05 else [])
	portale(parete(Vector3(0, 0, Z + 0.6), Vector3.BACK), PA, PV, 1.3, 0.72, 2)
	ghiera(pietra, parete(Vector3(0, 0, Z - 0.9), Vector3.FORWARD), 0.0, 0.0, PV, PA, 1.3, 0.34, -0.2, 0.50, CONCIO * 1.1, 5)
	for i in 9:      # la saracinesca, sollevata, coi denti
		var x := (i - 4) * 0.62
		var y0 := 4.35 + r.randf_range(-0.15, 0.10)
		ferro.palo(Vector3(x, 7.2 - absf(x) * 0.7, Z), Vector3(x, y0, Z), 0.075, 0.075, 4, FERRO)
		ferro.palo(Vector3(x, y0, Z), Vector3(x, y0 - 0.38, Z), 0.10, 0.008, 4, FERRO)
	for y: float in [4.75, 5.5, 6.2]:
		var l := 2.6 - (y - 4.75) * 0.75
		ferro.palo(Vector3(-l, y, Z), Vector3(l, y, Z), 0.065, 0.065, 4, FERRO)
	for i in 4:
		merlo(Vector3(-2.7 + i * 1.5, 9.1, Z + 1.05), 0.0, 0.95, 0.95, 0.46)
	guglia(Vector3(-1.95, 10.3, Z + 1.05), 1.6)
	for e: float in [-1.0, 1.0]:
		santo(Vector3(e * 4.55, 0.0, Z + 3.85), 0.0, 2.1)
		doccione(Vector3(e * 7.4 - 2.6, 8.6, Z + 3.6), -0.35, 2.0)
		doccione(Vector3(e * 7.4 + 2.6, 8.6, Z + 3.6), 0.35, 2.0)
		finestra(parete(Vector3(0, 0, Z + 3.62), Vector3.BACK), e * 7.4, 5.0, 0.55, 3.0, false)
		braciere(Vector3(e * 3.0, 0, Z + 5.5))
		# il barbacane davanti
		var x := e * 3.6
		parato(parete(Vector3(x, 0, Z + 3.7), Vector3.RIGHT * e), -8.3 if e > 0.0 else 0.0, 0.0 if e > 0.0 else 8.3, 1.4, func(u: float) -> float: return 4.6 - maxf(0.0, absf(u) - 3.0) * 0.55 + no.get_noise_2d(u * 5.0, e * 40.0) * 1.8)
		pinnacolo(Vector3(x, 0.0, Z + 12.0), 3.4, 0.42, 2.4)
		candele(Vector3(e * 2.55, 0.0, Z + 4.4), 7, 0.28)
	_stendardo(Vector3(-7.4, 4.7, Z + 3.80), 1.5, 3.4)
	gabbia(Vector3(-2.2, 9.0, Z + 1.75), 3.2)
	ferro.palo(Vector3(-2.2, 9.1, Z + 0.8), Vector3(-2.2, 9.1, Z + 2.0), 0.07, 0.05, 4, FERRO)
	corvo(Vector3(8.6, 8.4, Z + 3.1), 0.5)
	for i in 9:      # il ponte levatoio
		if i in [3, 7]:
			continue
		legno.t = Transform3D(Basis(Vector3.UP, r.randf_range(-0.03, 0.03)), Vector3(r.randf_range(-0.15, 0.15), 0.14, Z + 3.1 + i * 0.86))
		legno.cassa(Vector3(5.0 + r.randf_range(-0.4, 0.2), 0.16, 0.76), _v(LEGNO, 0.2), 0.03, 0.03)
	legno.t = Transform3D.IDENTITY
	# il muro interno e le sue torrette
	cinta(Vector2(-27.1, -6), Vector2(-7.7, -6), Vector2.DOWN, H, 1.8, [false, false])
	cinta(Vector2(7.7, -6), Vector2(16.3, -6), Vector2.DOWN, H, 1.8, [false, true])
	cinta(Vector2(19.7, -6), Vector2(27.1, -6), Vector2.DOWN, H, 1.8, [true, false])
	quadra(Vector3(-5.5, 0, -6), 4.4, 4.4, 10.6)
	quadra(Vector3(5.5, 0, -6), 4.4, 4.4, 10.8, Vector2(1.0, -1.0), 7.0)
	for e: float in [-1.0, 1.0]:
		var fr := parete(Vector3(0, 0, -3.78), Vector3.BACK)
		ghiera(pietra, fr, e * 5.5, 0.0, 3.2, 0.95, 1.7, 0.22, -0.05, 0.30, CONCIO * 1.12, 4)
		vetri.t = fr
		vetri.prisma(PackedVector2Array([_p(e * 5.5 - 0.95, 0), _p(e * 5.5 + 0.95, 0), _p(e * 5.5 + 0.95, 3.2), _p(e * 5.5, 4.7), _p(e * 5.5 - 0.95, 3.2)]), 0.0, 0.03, 0.0, SCURO)
		vetri.t = Transform3D.IDENTITY
		santo(Vector3(e * 5.5, 0.0, -3.62), 0.0, 1.75)
	for q: Array in [[Vector3(-24, 0, -4), Vector3(0.5, 0, 0), 11, 0.67], [Vector3(24, 0, 22), Vector3(0, 0, -0.5), 9, 0.80]]:      # le scale per la ronda
		for i in q[2]:
			var hh: float = (i + 1) * q[3]
			var p: Vector3 = q[0] + q[1] * (i + 0.5)
			muri.t = Transform3D(Basis.IDENTITY, p + Vector3(0, hh * 0.5, 0))
			muri.cassa(Vector3(0.52 if q[1].x != 0.0 else 1.6, hh, 1.6 if q[1].x != 0.0 else 0.52), _v(CONCIO * 1.05, 0.10), 0.03)
	muri.t = Transform3D.IDENTITY
	_mastio()
	_sala()
	_cappella_del_castello()
	_cortile()


func _mastio() -> void:
	lastre(Vector2(-8.4, -20.4), Vector2(8.4, -7.4), 0.10, 1.0, CONCIO * 0.78, 0.36)
	var alto := func(k: float, giu: float) -> Callable:
		return func(u: float) -> float: return 13.6 - maxf(0.0, no.get_noise_2d(u * 0.8, k) + giu) * 13.0
	# nord, est, ovest (col varco), sud (col portale)
	var tn := parete(Vector3(0, 0, -21.5), Vector3.FORWARD)
	var te := parete(Vector3(9.5, 0, -15.0), Vector3.RIGHT)
	var tw := parete(Vector3(-9.5, 0, -15.0), Vector3.LEFT)
	var ts := parete(Vector3(0, 0, -8.5), Vector3.BACK)
	parato(tn, -8.6, 8.6, 2.2, alto.call(10.0, 0.0))
	parato(te, -5.6, 5.6, 2.2, alto.call(90.0, 0.02))
	parato(tw, -5.6, 5.6, 2.2, alto.call(150.0, 0.10), func(v: float) -> Array: return [0.1, 3.15] if v < 3.8 + absf(sin(v * 3.0)) * 0.3 else [])
	const A := 1.6
	const VI := 2.7
	parato(ts, -8.6, 8.6, 2.2, alto.call(220.0, 0.14), func(v: float) -> Array:
		if v <= VI:
			return [-A - 0.15, A + 0.15]
		var q := pow(1.5 * A, 2.0) - pow(v - VI, 2.0)
		var x := (sqrt(q) - 0.5 * A) if q > 0.0 else 0.0
		return [-x - 0.15, x + 0.15] if x > 0.0 else [])
	portale(ts, A, VI, 1.5, 1.14, 2)
	for e: float in [-1.0, 1.0]:
		var q0 := Vector3(e * 2.55, 3.5, -7.1)
		var q1 := Vector3(0, 7.0, -7.1)
		var di := (q1 - q0).normalized()
		pietra.t = Transform3D(Basis(di, Vector3.BACK.cross(di), Vector3.BACK), (q0 + q1) * 0.5)
		pietra.cassa(Vector3(q0.distance_to(q1), 0.30, 0.70), CONCIO * 1.12, 0.05)
		pietra.t = Transform3D.IDENTITY
		_stendardo(Vector3(e * 4.6, 9.2, -7.28), 1.35, 4.4)
		braciere(Vector3(e, 0, -10.1))
		doccione(Vector3(e * 3.0, 9.6, -7.35), e * 0.3, 2.0)
	guglia(Vector3(0, 7.0, -7.1), 1.7)
	for t: Transform3D in [te, tw]:      # le bifore alte: in tutto il rudere la sola luce e' quella di Castel Malora
		for u: float in [-3.6, 3.9]:
			var fu := t.basis.y
			finestra(t.translated(fu * 1.12), u, 5.2, 0.62, 4.0, false)
			finestra(parete(t.origin - fu * 1.12, -fu), -u, 5.2, 0.62, 4.0, false)
	for u: float in [-6.0, -3.4]:
		finestra(tn.translated(Vector3.FORWARD * 1.12), u, 5.0, 0.62, 4.4, false)
	# quattro torri tonde, due ancora col tetto aguzzo
	for q: Array in [[Vector3(-9.5, 0, -21.5), 14.2, 7.4, 0.6], [Vector3(9.5, 0, -8.5), 14.4, 7.6, -1.0]]:
		var alta: float = q[1]
		tonda(q[0], 3.0, func(_a: float) -> float: return alta, alta - 0.8)
		corona((q[0] as Vector3) + Vector3(0, alta, 0), 2.8, false)
		cono((q[0] as Vector3) + Vector3(0, alta + 0.3, 0), 3.15, q[2], q[3])
	tonda(Vector3(9.5, 0, -21.5), 3.0, func(_a: float) -> float: return 14.6, 13.6)
	corona(Vector3(9.5, 14.6, -21.5), 2.8)
	tonda(Vector3(-9.5, 0, -8.5), 3.0, func(a: float) -> float: return 12.8 - maxf(0.0, cos(a - 2.2) + 0.3) * 6.0 + no.get_noise_2d(cos(a) * 12.0, sin(a) * 12.0) * 2.4, 4.4)
	macerie(Vector3(-12.4, 0, -4.4), 1.6, 12)
	# il tramezzo, le colonne, i costoloni della volta caduta
	parato(parete(Vector3(-2.5, 0, -17.0), Vector3.RIGHT), -3.6, 3.6, 1.2, func(u: float) -> float: return 8.4 - maxf(0.0, -u) * 1.2 + no.get_noise_1d(u * 9.0) * 1.8)
	for i in 4:
		var x := -6.5 + i * 4.2
		var intera := i % 2 == 0
		colonna(Vector3(x, 0, -11.8), 9.4 if intera else 6.4, 0.55, intera)
		if x > -2.0:
			ghiera(pietra, parete(Vector3(x, 0, -16.1), Vector3.RIGHT), 0.0, 9.7, 9.7, 4.0, 1.15, 0.46, -0.26, 0.26, CONCIO * 1.05, 6, 1.0 if intera else 0.36)
	# il trono, vuoto, davanti alla vetrata spenta
	pietra.t = Transform3D(Basis.IDENTITY, Vector3(3.5, 0.28, -19.2))
	pietra.cassa(Vector3(7.0, 0.56, 2.8), CONCIO * 0.86, 0.06)
	pietra.t = Transform3D(Basis.IDENTITY, Vector3(3.5, 0.82, -19.5))
	pietra.cassa(Vector3(5.2, 0.54, 2.0), CONCIO * 0.98, 0.06)
	pietra.t = Transform3D(Basis.IDENTITY, Vector3(3.5, 1.42, -20.0))
	pietra.cassa(Vector3(1.4, 0.66, 0.9), CONCIO * 1.1, 0.05)
	pietra.t = Transform3D(Basis.IDENTITY, Vector3(3.5, 2.4, -20.35))
	pietra.cassa(Vector3(1.5, 2.6, 0.34), CONCIO * 1.15, 0.05)
	pietra.t = Transform3D.IDENTITY
	for e: float in [-1.0, 1.0]:
		pinnacolo(Vector3(3.5 + e * 0.85, 1.1, -20.3), 2.5, 0.15, 1.5)
		candele(Vector3(3.5 + e * 2.9, 0.56, -18.4), 8, 0.30)
	guglia(Vector3(3.5, 3.6, -20.35), 1.5)
	var ti := parete(Vector3(0, 0, -20.38), Vector3.BACK)
	for i in 3:
		finestra(ti, 3.5 + (i - 1) * 2.0, 4.6, 0.72, 5.6 - absf(i - 1) * 1.1, false)
	braciere(Vector3(3.5, 0, -17.6))
	for i in 9:      # la guida rossa, a brandelli
		if i in [2, 6]:
			continue
		var z := -17.2 + i * 0.95
		var a := 0.9 + r.randf_range(-0.12, 0.05)
		var cx := lerpf(3.5, 0.0, i / 8.0)
		stoffa.faccia(PackedVector3Array([Vector3(cx - a, 0.16, z), Vector3(cx + a, 0.16, z), Vector3(cx - 0.3 + a, 0.16, z + 0.98), Vector3(cx - 0.3 - a, 0.16, z + 0.98)]), Vector3(cx, -1, z), Vector3.RIGHT, _v(VINO, 0.14))
	legno.palo(Vector3(-8.6, 12.9, -17.3), Vector3(-3.2, 7.4, -14.0), 0.26, 0.24, 4, LEGNO)      # travi del tetto, cadute di traverso
	legno.palo(Vector3(8.4, 12.2, -13.0), Vector3(3.0, 9.8, -11.6), 0.26, 0.22, 4, LEGNO)


func _sala() -> void:
	lastre(Vector2(6.8, 7.6), Vector2(25.2, 16.4), 0.10, 1.1, CONCIO * 0.74, 0.34)
	var cima := func(k: float) -> Callable:
		return func(u: float) -> float: return 8.6 - maxf(0.0, no.get_noise_2d(u * 0.7, k) + 0.12) * 12.0
	var tn := parete(Vector3(0, 0, 6.8), Vector3.FORWARD)
	parato(tn, -9.43, -6.0, 1.5, cima.call(300.0))
	parato(tn, -26.0, -12.57, 1.5, cima.call(300.0))
	ghiera(pietra, tn, -11.0, 0.0, 2.6, 1.55, 1.5, 0.42, -0.86, 0.86, CONCIO * 1.1, 5)
	parato(parete(Vector3(16.0, 0, 17.2), Vector3.BACK), -10.0, 10.0, 1.5, cima.call(360.0))
	for x: float in [6.0, 26.0]:
		var fu := Vector3.LEFT if x < 10.0 else Vector3.RIGHT
		for q: Array in [[7.5, 10.35], [13.65, 16.5]]:
			var t := parete(Vector3(x, 0, 0), fu)
			var se := signf(t.basis.x.z)
			parato(t, minf(se * q[0], se * q[1]), maxf(se * q[0], se * q[1]), 1.5, cima.call(420.0 + x))
	for i in 4:
		var x := 8.5 + i * 5.0
		for t: Transform3D in [parete(Vector3(0, 0, 17.98), Vector3.BACK), parete(Vector3(0, 0, 16.42), Vector3.FORWARD)]:
			finestra(t, signf(t.basis.x.x) * x, 2.2, 0.62, 3.6, false)
		if i < 3:
			pinnacolo(Vector3(x + 2.5, 0.0, 18.1), 5.6, 0.36, 2.0)
	for i in 4:
		var x := 9.5 + i * 4.4
		var intera := i != 2
		for e: float in [-1.0, 1.0]:
			colonna(Vector3(x, 0, 12.0 + e * 2.2), 6.6 if intera or e > 0.0 else 3.1, 0.50, intera or e > 0.0)
		ghiera(pietra, parete(Vector3(x, 0, 12.0), Vector3.RIGHT), 0.0, 7.0, 7.0, 1.95, 1.35, 0.42, -0.24, 0.24, CONCIO * 1.06, 5, 1.0 if intera else 0.3)
	braciere(Vector3(7.0, 0, 12.0))
	macerie(Vector3(18.3, 0, 11.6), 1.6, 10)
	gabbia(Vector3(13.9, 9.4, 12.0), 3.4)
	_stendardo(Vector3(10.95, 5.6, 18.05), 1.2, 2.8)
	_stendardo(Vector3(20.95, 5.6, 18.05), 1.2, 2.8)


func _cappella_del_castello() -> void:
	lastre(Vector2(-23.4, 9.1), Vector2(-10.7, 16.9), 0.10, 0.95, CONCIO * 0.80, 0.40)
	var cima := func(k: float) -> Callable:
		return func(u: float) -> float: return 8.2 - maxf(0.0, no.get_noise_2d(u * 0.7, k) + 0.08) * 11.0
	for e: float in [-1.0, 1.0]:
		var fu := Vector3.BACK * e
		var t := parete(Vector3(0, 0, 13.0 + e * 4.6), fu)
		var se := signf(t.basis.x.x)
		parato(t, minf(-24.0 * se, -10.0 * se), maxf(-24.0 * se, -10.0 * se), 1.4, cima.call(500.0 + e * 40.0))
		for i in 3:
			finestra(t.translated(fu * 0.72), se * (-21.0 + i * 4.0), 1.9, 0.58, 4.0, false)
			finestra(parete(Vector3(0, 0, 13.0 + e * 3.88), -fu), -se * (-21.0 + i * 4.0), 1.9, 0.58, 4.0, false)
			if i < 2:
				pinnacolo(Vector3(-19.0 + i * 4.0, 0.0, 13.0 + e * 5.4), 5.2, 0.32, 1.9)
	var est := parete(Vector3(-10.0, 0, 13.0), Vector3.RIGHT)
	parato(est, -3.9, 3.9, 1.4, func(u: float) -> float: return 9.4 - absf(u) * 0.95 + no.get_noise_1d(u * 8.0) * 0.8)
	rosone(est, 0.0, 6.3, 0.95, 0.72)
	ghiera(pietra, est, 0.0, 0.0, 2.6, 1.05, 1.6, 0.24, 0.5, 0.95, CONCIO * 1.12, 4)
	vetri.t = est
	vetri.prisma(PackedVector2Array([_p(-1.05, 0), _p(1.05, 0), _p(1.05, 2.6), _p(0, 4.2), _p(-1.05, 2.6)]), 0.68, 0.74, 0.0, SCURO)      # murata
	vetri.t = Transform3D.IDENTITY
	santo(Vector3(-9.05, 0, 13.0), PI / 2, 1.5)
	# l'arco trionfale e l'abside a tre lati
	for q: Array in [[9.1, 11.6], [14.4, 16.9]]:
		parato(parete(Vector3(-24.0, 0, 0), Vector3.LEFT), q[0], q[1], 1.4, func(_u: float) -> float: return 7.0)
	ghiera(pietra, parete(Vector3(-24.0, 0, 13.0), Vector3.RIGHT), 0.0, 0.0, 3.6, 1.42, 1.7, 0.46, -0.78, 0.78, CONCIO * 1.1, 5)
	for q: Array in [[Vector2(-24.0, 17.6), Vector2(-27.4, 15.07)], [Vector2(-27.4, 15.07), Vector2(-27.4, 10.93)], [Vector2(-27.4, 10.93), Vector2(-24.0, 8.4)]]:
		var a: Vector2 = q[0]
		var b: Vector2 = q[1]
		var me := (a + b) * 0.5
		var fu2 := Vector2(b.y - a.y, a.x - b.x).normalized()
		if fu2.dot(me - Vector2(-24.0, 13.0)) < 0.0:
			fu2 = -fu2
		var fu := Vector3(fu2.x, 0, fu2.y)
		var t := parete(Vector3(me.x, 0, me.y), fu)
		var l := a.distance_to(b) * 0.5
		parato(t, -l, l, 1.4, func(u: float) -> float: return 7.6 + no.get_noise_2d(u * 5.0, me.x * 9.0 + me.y * 7.0) * 1.6)
		finestra(t.translated(fu * 0.72), 0.0, 1.8, 0.62, 4.6, false)
		finestra(parete(Vector3(me.x, 0, me.y) - fu * 0.72, -fu), 0.0, 1.8, 0.62, 4.6, false)
	muri.t = Transform3D(Basis.IDENTITY, Vector3(-25.8, 0.5, 13.0))
	muri.cassa(Vector3(1.2, 1.0, 2.3), CONCIO * 1.1, 0.06)
	muri.t = Transform3D.IDENTITY
	bara(Transform3D(Basis.IDENTITY, Vector3(-25.8, 1.0, 13.0)), 2.0)
	braciere(Vector3(-24.5, 0, 11.5))
	for e: float in [-1.0, 1.0]:
		candele(Vector3(-24.9, 0.0, 13.0 + e * 1.0), 8, 0.28)
		candele(Vector3(-23.2, 0.0, 13.0 + e * 2.6), 6, 0.24)


func _cortile() -> void:
	# la scuderia: pali, tettoia sfondata, balle marce
	for i in 5:
		legno.palo(Vector3(-10.0 + i * 2.0, 0, 20.3), Vector3(-10.0 + i * 2.0, 2.3, 20.3), 0.14, 0.12, 5, LEGNO)
	legno.palo(Vector3(-10.3, 2.35, 20.3), Vector3(-1.7, 2.25, 20.3), 0.12, 0.12, 4, LEGNO)
	for i in 16:
		if i in [5, 6, 11]:
			continue
		var x := -10.1 + i * 0.53
		var l := r.randf_range(2.4, 2.9)
		legno.t = Transform3D(Basis(Vector3.RIGHT, -0.28) * Basis(Vector3.UP, r.randf_range(-0.03, 0.03)), Vector3(x, 2.75, 21.4))
		legno.cassa(Vector3(0.48, 0.09, l), _v(LEGNO * 0.9, 0.22), 0.0, 0.02, Vector3.BACK)
	legno.t = Transform3D.IDENTITY
	# il pozzo, con l'arco di ferro
	for i in 12:
		var a := TAU * i / 12.0
		pietra.t = Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 1.42, 0.5, 8.0 + sin(a) * 1.42))
		pietra.cassa(Vector3(0.52, 1.0, 0.74), _v(CONCIO, 0.14), 0.08)
	pietra.t = Transform3D.IDENTITY
	vetri.palo(Vector3(0, 0.0, 8), Vector3(0, 0.30, 8), 1.25, 1.25, 10, SCURO * 0.3)
	for e: float in [-1.0, 1.0]:
		ferro.palo(Vector3(e * 1.45, 0.9, 8), Vector3(e * 1.25, 2.6, 8), 0.07, 0.06, 5, FERRO)
		ferro.palo(Vector3(e * 1.25, 2.6, 8), Vector3(0, 3.4, 8), 0.06, 0.06, 5, FERRO)
	guglia(Vector3(0, 3.35, 8), 0.9)
	ferro.palo(Vector3(0, 3.35, 8), Vector3(0, 0.4, 8), 0.028, 0.028, 3, FERRO)
	# il carro dei morti, rimasto li' col carico
	carro_dei_morti(Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 0.10), Vector3(10.0, 0.75, -1.0)))
	# il tronco di torre caduto, col suo tetto
	var ax := Basis(Vector3.UP, 0.6) * Vector3.RIGHT
	for i in 4:
		var p := Vector3(-19.0, 1.25, -16.0) - ax * (3.0 - i * 1.75) + Vector3(0, -0.12 * i, 0)
		pietra.palo(p, p + ax * 1.66, 1.42 - i * 0.05, 1.42 - i * 0.05, 12, _v(CONCIO, 0.14))
	tetto.palo(Vector3(-19.0, 0.8, -16.0) + ax * 4.1, Vector3(-19.0, 0.3, -16.0) + ax * 6.4, 1.25, 0.08, 10, ARDESIA)
	macerie(Vector3(-26.0, 0, 5.0), 2.6, 10)
	macerie(Vector3(25.0, 0, -14.0), 3.4, 16)
	macerie(Vector3(0.5, 0, 17.5), 1.6, 5)
	for q: Array in [[Vector3(-13.6, 0, -4.7), 0.0], [Vector3(-20.0, 0, -4.7), 0.0], [Vector3(12.0, 0, -4.7), 0.0]]:
		santo(q[0], q[1], 1.5)
		candele((q[0] as Vector3) + Vector3(0.9, 0, 0.3), 6, 0.24)


# ------------------------------------------------------------------ il monastero: chiostro x/z -8..8, cappella a nord, refettorio a est
## un'arcata del chiostro fra due colonne: arco acuto, il pieno sopra, la cornice
func arcata(a: Vector3, b: Vector3, fuori: Vector3, vi: float, alta: float) -> void:
	var t := parete((a + b) * 0.5, fuori)
	var m := a.distance_to(b) * 0.5
	var ap := m - 0.34
	ghiera(pietra, t, 0.0, vi, vi, ap, 1.5, 0.20, -0.30, 0.30, CONCIO * 1.12, 3)
	var ar := arco(0.0, vi, ap + 0.18, 1.5, 3)
	ar.insert(0, Vector2(-m, vi))
	ar.append(Vector2(m, vi))
	muri.t = t
	for i in ar.size() - 1:
		if ar[i + 1].x - ar[i].x > 0.03:
			muri.prisma(PackedVector2Array([_p(ar[i].x, ar[i].y), _p(ar[i + 1].x, ar[i + 1].y), _p(ar[i + 1].x, alta), _p(ar[i].x, alta)]), -0.24, 0.24, 0.0, _v(CONCIO, 0.06))
	muri.t = Transform3D.IDENTITY
	pietra.t = t
	pietra.prisma(PackedVector2Array([_p(-m, alta), _p(m - 0.03, alta), _p(m - 0.03, alta + 0.24), _p(-m, alta + 0.24)]), -0.42, 0.42, 0.05, _v(CONCIO * 1.1, 0.08))
	pietra.t = Transform3D.IDENTITY


func _panca(ce: Vector3, lunga: float, giro: float) -> void:
	legno.t = Transform3D(Basis(Vector3.UP, giro), ce + Vector3(0, 0.44, 0))
	legno.cassa(Vector3(lunga, 0.09, 0.40), _v(LEGNO, 0.18), 0.02, 0.02)
	for e: float in [-1.0, 1.0]:
		legno.t = Transform3D(Basis(Vector3.UP, giro), ce + Basis(Vector3.UP, giro) * Vector3(e * (lunga * 0.5 - 0.12), 0.21, 0))
		legno.cassa(Vector3(0.10, 0.42, 0.36), LEGNO * 0.85)
	legno.t = Transform3D.IDENTITY


func _monastero_in_rovina() -> void:
	const H := 8.0
	lastre(Vector2(-9.4, -9.2), Vector2(9.4, -6.4), 0.07, 0.95, CONCIO * 0.80, 0.46)      # il deambulatorio
	lastre(Vector2(-9.4, 6.4), Vector2(9.4, 9.2), 0.07, 0.95, CONCIO * 0.80, 0.46)
	lastre(Vector2(-9.4, -6.4), Vector2(-6.4, 6.4), 0.07, 0.95, CONCIO * 0.80, 0.46)
	lastre(Vector2(6.4, -6.4), Vector2(9.4, 6.4), 0.07, 0.95, CONCIO * 0.80, 0.46)
	lastre(Vector2(-1.4, 1.6), Vector2(1.4, 6.4), 0.07, 0.9, CONCIO * 0.70, 0.30)
	# il chiostro: dove le colonne stanno in piedi reggono gli archi, altrove restano i mozziconi
	var angoli := [Vector3(-H, 0, -H), Vector3(H, 0, -H), Vector3(H, 0, H), Vector3(-H, 0, H)]
	var retta := {}
	for lato in 4:
		var a: Vector3 = angoli[lato]
		var b: Vector3 = angoli[(lato + 1) % 4]
		var fu: Vector3 = [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT][lato]
		var intere: Array = []
		for i in 8:
			var p := a.lerp(b, i / 7.0)
			var k := Vector2i((p * 10.0).round().x, (p * 10.0).round().z)
			if not retta.has(k):
				retta[k] = r.randf() > (0.20 if lato != 2 else 0.35)
				if not (lato == 2 and i in [3, 4]):
					colonna(p, 2.9 if retta[k] else r.randf_range(0.9, 2.2), 0.36, retta[k])
			intere.append(retta[k] and not (lato == 2 and i in [3, 4]))
		for i in 7:
			if intere[i] and intere[i + 1]:
				arcata(a.lerp(b, i / 7.0), a.lerp(b, (i + 1) / 7.0), fu, 3.3, 5.0)
				if i % 3 == 1:
					doccione(a.lerp(b, (i + 0.5) / 7.0) + fu * 0.3 + Vector3(0, 5.0, 0), atan2(fu.x, fu.z), 1.2)
			elif r.randf() < 0.5:
				macerie(a.lerp(b, (i + 0.5) / 7.0), 0.9, 4)
		if intere[0]:
			pinnacolo(a + Vector3(0, 5.1, 0), 0.7, 0.24, 1.5)
	# la fontana secca, col monaco senza volto
	for i in 10:
		var an := TAU * i / 10.0
		pietra.t = Transform3D(Basis(Vector3.UP, -an), Vector3(cos(an) * 1.62, 0.38, sin(an) * 1.62))
		pietra.cassa(Vector3(0.44, 0.76, 1.06), _v(CONCIO, 0.12), 0.07)
	pietra.t = Transform3D.IDENTITY
	vetri.palo(Vector3.ZERO, Vector3(0, 0.40, 0), 1.45, 1.45, 10, SCURO * 0.4)
	santo(Vector3(0, 0.15, 0), 0.0, 1.55)
	candele(Vector3(0.75, 0.40, 0.75), 6, 0.24)
	candele(Vector3(-0.8, 0.40, 0.6), 5, 0.20)
	for q: Vector2 in [Vector2(-4.2, -3.8), Vector2(-2.6, -4.3), Vector2(3.4, -4.1), Vector2(4.9, -3.5), Vector2(-4.6, 3.6), Vector2(4.3, 3.9)]:      # i frati, sotto le loro lastre
		var g := Basis(Vector3.UP, r.randf_range(-0.12, 0.12))
		pietra.t = Transform3D(g * Basis(Vector3.BACK, r.randf_range(-0.05, 0.05)), Vector3(q.x, 0.10, q.y))
		pietra.cassa(Vector3(0.95, 0.20, 1.95), _v(CONCIO * 0.95, 0.10), 0.05)
		pietra.t = Transform3D(g, Vector3(q.x, 0.22, q.y))
		pietra.cassa(Vector3(0.12, 0.05, 1.2), CONCIO * 1.3)
		pietra.t = Transform3D(g, Vector3(q.x, 0.22, q.y - 0.25))
		pietra.cassa(Vector3(0.58, 0.05, 0.12), CONCIO * 1.3)
		if r.randf() < 0.6:
			candele(Vector3(q.x + 0.1, 0.18, q.y + 0.9), 4, 0.18)
	pietra.t = Transform3D.IDENTITY
	_cappella_del_monastero()
	_refettorio()


func _cappella_del_monastero() -> void:
	lastre(Vector2(-3.7, -20.5), Vector2(3.7, -8.6), 0.09, 0.9, CONCIO * 0.82, 0.42)
	var cima := func(k: float) -> Callable:
		return func(u: float) -> float: return 6.6 - maxf(0.0, no.get_noise_2d(u * 1.1, k) + 0.08) * 9.0
	for e: float in [-1.0, 1.0]:
		var fu := Vector3.RIGHT * e
		var t := parete(Vector3(e * 4.2, 0, -15.0), fu)
		parato(t, -5.5, 5.5, 1.0, cima.call(600.0 + e * 50.0))
		for i in 3:
			var u := (i - 1) * 3.6
			finestra(t.translated(fu * 0.52), u, 1.5, 0.48, 3.4, i == 0)
			finestra(parete(Vector3(e * 3.68, 0, -15.0), -fu), -u, 1.5, 0.48, 3.4, i == 0)
		for i in 4:
			var z := -20.4 + i * 3.6
			muri.t = Transform3D(Basis.IDENTITY, Vector3(e * 4.9, 1.6, z))
			muri.cassa(Vector3(0.62, 3.2, 0.62), _umido(1.0), 0.10)
			muri.t = Transform3D.IDENTITY
			pinnacolo(Vector3(e * 4.85, 3.1, z), 1.3, 0.22, 1.6)
	# l'abside
	var tn := parete(Vector3(0, 0, -21.0), Vector3.FORWARD)
	parato(tn, -4.7, 4.7, 1.0, func(u: float) -> float: return 8.6 - absf(u) * 0.62 + no.get_noise_1d(u * 7.0) * 1.0)
	for i in 3:
		var u := (i - 1) * 2.2
		finestra(tn.translated(Vector3.FORWARD * 0.52), u, 1.9, 0.60, 4.8 - absf(i - 1) * 1.0, true)
		finestra(parete(Vector3(0, 0, -20.48), Vector3.BACK), u, 1.9, 0.60, 4.8 - absf(i - 1) * 1.0, true)
	# la facciata: portale, rosone, campanile a vela
	var ts := parete(Vector3(0, 0, -9.0), Vector3.BACK)
	const A := 0.88
	const VI := 2.0
	parato(ts, -4.7, 4.7, 1.0, func(u: float) -> float: return 9.2 - absf(u) * 1.12, func(v: float) -> Array:
		if v <= VI:
			return [-A - 0.12, A + 0.12]
		var q := pow(1.5 * A, 2.0) - pow(v - VI, 2.0)
		var x := (sqrt(q) - 0.5 * A) if q > 0.0 else 0.0
		return [-x - 0.12, x + 0.12] if x > 0.0 else [])
	portale(ts, A, VI, 1.5, 0.52, 2)
	rosone(ts, 0.0, 5.4, 0.95, 0.52)
	for e: float in [-1.0, 1.0]:
		var q0 := Vector3(e * 4.8, 3.95, -9.0)
		var q1 := Vector3(e * 1.05, 8.2, -9.0)
		var di := (q1 - q0).normalized()
		pietra.t = Transform3D(Basis(di, Vector3.BACK.cross(di), Vector3.BACK), (q0 + q1) * 0.5)
		pietra.cassa(Vector3(q0.distance_to(q1), 0.26, 1.20), CONCIO * 1.12, 0.05)
		pietra.t = Transform3D.IDENTITY
		for i in 5:
			var q := q0.lerp(q1, (i + 0.5) / 5.0) + Vector3(0, 0.10, 0.4)
			pietra.palo(q, q + Vector3(e * 0.16, 0.24, 0), 0.10, 0.075, 4, CONCIO * 1.1)
			pietra.palo(q + Vector3(e * 0.16, 0.24, 0), q + Vector3(e * 0.08, 0.48, 0), 0.085, 0.012, 4, CONCIO * 1.1)
		santo(Vector3(e * 2.35, 0.0, -8.25), 0.0, 1.25)
		candele(Vector3(e * 1.65, 0.0, -8.1), 6, 0.22)
		pinnacolo(Vector3(e * 4.6, 4.0, -9.0), 1.5, 0.30, 2.0)
		doccione(Vector3(e * 3.4, 4.6, -8.45), e * 0.35, 1.5)
		pietra.t = Transform3D(Basis.IDENTITY, Vector3(e * 0.95, 9.3, -9.0))
		pietra.cassa(Vector3(0.52, 2.0, 0.85), _v(CONCIO, 0.06), 0.05)
		pietra.t = Transform3D.IDENTITY
	ghiera(pietra, ts, 0.0, 10.3, 10.3, 0.70, 1.5, 0.52, -0.42, 0.42, CONCIO * 1.1, 3)
	guglia(Vector3(0, 11.65, -9.0), 1.5)
	ferro.palo(Vector3(-0.7, 10.2, -9.0), Vector3(0.7, 10.2, -9.0), 0.06, 0.06, 4, FERRO)
	ferro.palo(Vector3(0, 10.15, -9.0), Vector3(0, 9.75, -9.0), 0.10, 0.30, 8, FERRO * 1.6)      # la campana
	ferro.palo(Vector3(0, 9.75, -9.0), Vector3(0, 9.35, -9.0), 0.30, 0.44, 8, FERRO * 1.6)
	# costoloni della volta: uno intero, gli altri spezzati
	for i in 3:
		ghiera(pietra, parete(Vector3(0, 0, -12.0 - i * 3.0), Vector3.BACK), 0.0, 3.9, 3.9, 3.3, 1.25, 0.36, -0.20, 0.20, CONCIO * 1.08, 5, 1.0 if i == 1 else r.randf_range(0.2, 0.45))
	# altare, ceri, panche
	muri.t = Transform3D(Basis.IDENTITY, Vector3(0, 0.5, -20.0))
	muri.cassa(Vector3(2.3, 1.0, 0.95), CONCIO * 1.12, 0.06)
	muri.t = Transform3D.IDENTITY
	bara(Transform3D(Basis(Vector3.UP, PI / 2 - 0.05), Vector3(0, 1.0, -20.0)), 1.8)
	for e: float in [-1.0, 1.0]:
		var c := Vector3(e * 1.7, 0, -19.0)      # i candelabri: la luce e' quella di sempre
		ferro.palo(c, c + Vector3(0, 0.10, 0), 0.26, 0.10, 6, FERRO)
		ferro.palo(c, c + Vector3(0, 1.30, 0), 0.045, 0.035, 5, FERRO)
		for q in 3:
			var d := Vector3((q - 1) * 0.26, 0, 0)
			ferro.palo(c + Vector3(0, 1.05, 0), c + d + Vector3(0, 1.32, 0), 0.028, 0.045, 4, FERRO)
			cera.palo(c + d + Vector3(0, 1.32, 0), c + d + Vector3(0, 1.56, 0), 0.045, 0.040, 5, CERA)
			cera.palo(c + d + Vector3(0, 1.57, 0), c + d + Vector3(0, 1.70, 0), 0.032, 0.004, 4, FUOCO)
	for q: Vector2 in [Vector2(-2.2, -17.1), Vector2(-0.9, -16.3), Vector2(2.15, -16.9), Vector2(1.9, -14.3), Vector2(-2.3, -13.9)]:
		orante(Vector3(q.x, 0, q.y), PI + q.x * 0.10)


## un frate in ginocchio, di pietra o quasi
func orante(p: Vector3, guarda: float) -> void:
	var c := _v(CONCIO * 1.35, 0.08)
	pietra.t = Transform3D(Basis(Vector3.UP, guarda + r.randf_range(-0.15, 0.15)).scaled(Vector3.ONE * 1.25), p)
	pietra.palo(Vector3(0, 0, -0.18), Vector3(0, 0.42, -0.08), 0.40, 0.26, 7, c)
	pietra.palo(Vector3(0, 0.12, -0.55), Vector3(0, 0.16, -0.10), 0.12, 0.22, 6, c)
	pietra.palo(Vector3(0, 0.38, -0.10), Vector3(0, 0.92, 0.06), 0.26, 0.19, 7, c)
	pietra.palo(Vector3(0, 0.88, 0.05), Vector3(0, 1.02, 0.10), 0.22, 0.12, 6, c)
	pietra.palo(Vector3(0, 0.98, 0.08), Vector3(0, 1.24, 0.24), 0.15, 0.07, 6, c)
	pietra.palo(Vector3(0, 1.05, 0.20), Vector3(0, 1.03, 0.27), 0.075, 0.065, 5, SCURO * 0.6)
	for e: float in [-1.0, 1.0]:
		pietra.palo(Vector3(e * 0.19, 0.86, 0.06), Vector3(e * 0.18, 0.62, 0.30), 0.075, 0.070, 5, c)
		pietra.palo(Vector3(e * 0.18, 0.62, 0.30), Vector3(e * 0.02, 0.84, 0.42), 0.065, 0.040, 5, c)
	pietra.t = Transform3D.IDENTITY


func _refettorio() -> void:
	lastre(Vector2(10.4, -3.6), Vector2(19.6, 3.6), 0.08, 1.0, CONCIO * 0.74, 0.34)
	var cima := func(k: float) -> Callable:
		return func(u: float) -> float: return 4.9 - maxf(0.0, no.get_noise_2d(u * 1.2, k) + 0.12) * 8.0
	var tn := parete(Vector3(15.0, 0, -4.0), Vector3.FORWARD)
	parato(tn, 2.9, 5.0, 1.0, cima.call(700.0))
	parato(tn, -5.0, 1.7, 1.0, cima.call(700.0))
	var te := parete(Vector3(20.0, 0, 0), Vector3.RIGHT)
	parato(te, -3.5, 3.5, 1.0, func(u: float) -> float: return 6.2 - absf(u) * 0.75 + no.get_noise_1d(u * 8.0) * 0.7)
	var ts := parete(Vector3(15.0, 0, 4.0), Vector3.BACK)
	parato(ts, -5.0, 5.0, 1.0, cima.call(760.0))
	var tw := parete(Vector3(10.0, 0, 0), Vector3.LEFT)
	parato(tw, -3.5, -0.75, 1.0, cima.call(800.0))
	parato(tw, 0.75, 3.5, 1.0, cima.call(800.0))
	ghiera(pietra, tw, 0.0, 0.0, 2.0, 0.76, 1.5, 0.34, -0.56, 0.56, CONCIO * 1.12, 4)
	for x: float in [-3.0, 0.0, 3.0]:
		finestra(ts.translated(Vector3.BACK * 0.52), x, 1.3, 0.42, 2.4, false)
		finestra(parete(Vector3(15.0, 0, 3.48), Vector3.FORWARD), -x, 1.3, 0.42, 2.4, false)
	# il camino, con la canna ancora in piedi
	muri.t = Transform3D(Basis.IDENTITY, Vector3(20.0, 3.9, 0))
	muri.cassa(Vector3(1.05, 7.8, 1.3), _v(CONCIO, 0.05), 0.08)
	muri.t = Transform3D.IDENTITY
	fascia(Vector3(20.0, 0, 0), 1.05, 1.3, 7.6, false)
	ghiera(pietra, parete(Vector3(19.5, 0, 0), Vector3.LEFT), 0.0, 0.0, 1.0, 0.80, 1.3, 0.24, -0.1, 0.28, CONCIO * 1.12, 4)
	vetri.t = parete(Vector3(19.48, 0, 0), Vector3.LEFT)
	vetri.prisma(PackedVector2Array([_p(-0.78, 0), _p(0.78, 0), _p(0.78, 1.0), _p(0, 2.0), _p(-0.78, 1.0)]), 0.0, 0.04, 0.0, SCURO * 0.4)
	vetri.t = Transform3D.IDENTITY
	# la tavola, apparecchiata per nessuno
	for i in 3:
		legno.t = Transform3D(Basis.IDENTITY, Vector3(15.4, 0.86, -0.32 + i * 0.32))
		legno.cassa(Vector3(5.0 - r.randf_range(0.0, 0.3), 0.11, 0.30), _v(LEGNO, 0.18), 0.02)
	for x: float in [13.3, 15.4, 17.5]:
		legno.t = Transform3D(Basis.IDENTITY, Vector3(x, 0.40, 0))
		legno.cassa(Vector3(0.16, 0.80, 0.72), LEGNO * 0.85)
	legno.t = Transform3D.IDENTITY
	for i in 5:
		var p := Vector3(13.5 + i * 0.95, 0.92, 0.22 if i % 2 == 0 else -0.24)
		ferro.palo(p, p + Vector3(0, 0.07, 0), 0.10, 0.17, 7, FERRO * 1.5)
	candele(Vector3(15.3, 0.92, 0), 7, 0.24)
	_panca(Vector3(13.8, 0, 1.15), 1.2, 0.0)
	_panca(Vector3(16.4, 0, 1.0), 2.2, 0.08)
	_panca(Vector3(14.3, 0, -0.85), 1.2, 0.0)
	_panca(Vector3(16.7, 0, -0.9), 1.8, 0.0)
	legno.palo(Vector3(11.2, 0.2, 3.2), Vector3(14.6, 4.6, 3.7), 0.18, 0.16, 4, LEGNO)
	macerie(Vector3(11.6, 0, 2.7), 0.8, 6)


# ------------------------------------------------------------------ il forte: palizzata a quattordici lati (raggio 12), cancello a est
const OSSO := Color(0.300, 0.275, 0.215)
const TELO := Color(0.150, 0.125, 0.098)
const CUOIO := Color(0.140, 0.062, 0.045)


func teschio(p: Vector3, guarda: float, s := 1.0, corna := false) -> void:
	var c := _v(OSSO, 0.08)
	pietra.t = Transform3D(Basis(Vector3.UP, guarda).scaled(Vector3.ONE * s), p)
	pietra.palo(Vector3(0, 0.02, -0.12), Vector3(0, 0.05, 0.06), 0.13, 0.16, 7, c)
	pietra.palo(Vector3(0, 0.05, 0.05), Vector3(0, 0.02, 0.15), 0.16, 0.10, 7, c)
	pietra.palo(Vector3(0, -0.06, 0.05), Vector3(0, -0.17, 0.12), 0.085, 0.060, 5, c * 0.9)
	for e: float in [-1.0, 1.0]:
		pietra.palo(Vector3(e * 0.055, 0.045, 0.12), Vector3(e * 0.055, 0.04, 0.165), 0.040, 0.034, 5, SCURO * 0.3)
		if corna:
			pietra.palo(Vector3(e * 0.10, 0.10, 0), Vector3(e * 0.32, 0.20, 0.02), 0.045, 0.032, 5, c * 0.8)
			pietra.palo(Vector3(e * 0.32, 0.20, 0.02), Vector3(e * 0.40, 0.44, 0.06), 0.032, 0.004, 5, c * 0.8)
	pietra.t = Transform3D.IDENTITY


## un tronco piantato, con la punta fatta ad ascia
func tronco(p: Vector3, alto: float, ra: float, pende := Vector3.ZERO, punta := true) -> void:
	var c := _v(LEGNO, 0.20)
	var a := p + Vector3(0, alto, 0) + pende
	legno.palo(p - Vector3(0, 0.1, 0), a, ra * 1.06, ra * 0.94, 7, c)
	if punta:
		legno.palo(a, a + Vector3(pende.x * 0.1, ra * 2.7, pende.z * 0.1), ra * 0.94, 0.015, 6, c * 1.35)      # il taglio e' piu' chiaro
	else:
		legno.palo(a, a + Vector3(r.randf_range(-0.06, 0.06), 0.16, 0), ra * 0.8, ra * 0.2, 5, LEGNO * 0.35)      # bruciato


func _forte_di_palizzata() -> void:
	const R := 12.0
	var g := PackedVector3Array()
	for i in 28:
		var a := TAU * i / 28.0
		var d := 11.9 + r.randf_range(-0.7, 0.4)
		g.append(Vector3(cos(a) * d, 0.035, sin(a) * d))
	muri.faccia(g, Vector3(0, -3, 0), Vector3.RIGHT, Color(0.050, 0.041, 0.034))
	for i in 9:      # passerella d'assi dal cancello al fuoco
		legno.t = Transform3D(Basis(Vector3.UP, 0.20 + r.randf_range(-0.10, 0.10)), Vector3(10.6 - i * 0.98, 0.07, 2.5 - i * 0.22))
		legno.cassa(Vector3(0.42, 0.07, 1.6 + r.randf_range(-0.2, 0.2)), _v(LEGNO * 0.9, 0.2), 0.0, 0.03, Vector3.BACK)
	legno.t = Transform3D.IDENTITY
	for i in 14:
		var a := Vector3(cos(TAU * i / 14.0), 0, sin(TAU * i / 14.0)) * R
		var b := Vector3(cos(TAU * (i + 1) / 14.0), 0, sin(TAU * (i + 1) / 14.0)) * R
		var tratti: Array = [[0.0, 0.24], [0.76, 1.0]] if i == 0 else [[0.0, 1.0]]
		var fu := (a + b).normalized()
		for tr: Array in tratti:
			var p0 := a.lerp(b, tr[0])
			var p1 := a.lerp(b, tr[1])
			var n := maxi(2, roundi(p0.distance_to(p1) / 0.45))
			var brace := r.randi_range(1, n - 2) if i > 0 and r.randf() < 0.35 else -9
			for q in n:
				var p := p0.lerp(p1, (q + 0.5) / n) + fu * r.randf_range(-0.06, 0.06)
				var bruciato := absi(q - brace) <= 1
				var alto := r.randf_range(3.3, 4.0) if not bruciato else r.randf_range(1.7, 2.6)
				tronco(p, alto, r.randf_range(0.20, 0.25), fu * r.randf_range(-0.16, 0.22), not bruciato)
				if not bruciato and r.randf() < 0.08:
					teschio(p + Vector3(0, alto + 0.42, 0) + fu * 0.05, atan2(fu.x, fu.z), 1.5)
			for y: float in [1.0, 2.5]:      # traverse dentro, catene fuori
				legno.palo(p0 - fu * 0.30 + Vector3(0, y, 0), p1 - fu * 0.30 + Vector3(0, y + r.randf_range(-0.12, 0.12), 0), 0.10, 0.10, 5, LEGNO * 0.85)
				if y > 2.0 and i != 0:
					ferro.palo(p0 + fu * 0.30 + Vector3(0, y, 0), p1 + fu * 0.30 + Vector3(0, y, 0), 0.055, 0.055, 4, FERRO)
			if i > 0:
				for q in 3:      # pali aguzzi verso chi arriva
					var p := p0.lerp(p1, (q + 0.5) / 3.0)
					legno.palo(p + fu * 0.2 + Vector3(0, 0.1, 0), p + fu * 0.75 + Vector3(0, 1.15, 0), 0.10, 0.012, 5, _v(LEGNO * 1.1, 0.2))
	# il cancello
	var c0 := Vector3(R, 0, 0).lerp(Vector3(cos(TAU / 14.0), 0, sin(TAU / 14.0)) * R, 0.20)
	var c1 := Vector3(R, 0, 0).lerp(Vector3(cos(TAU / 14.0), 0, sin(TAU / 14.0)) * R, 0.80)
	var fc := (c0 + c1).normalized()
	for p: Vector3 in [c0, c1]:
		tronco(p, 4.9, 0.32)
		teschio(p + fc * 0.36 + Vector3(0, 3.3, 0), atan2(fc.x, fc.z), 2.0, true)
	var lu := (c1 - c0).normalized()
	legno.palo(c0 - lu * 0.7 + Vector3(0, 4.35, 0), c1 + lu * 0.7 + Vector3(0, 4.45, 0), 0.22, 0.20, 7, LEGNO)
	legno.palo(c0 - lu * 0.4 + Vector3(0, 3.95, 0), c1 + lu * 0.4 + Vector3(0, 3.90, 0), 0.12, 0.12, 6, LEGNO * 0.9)
	teschio((c0 + c1) * 0.5 + fc * 0.25 + Vector3(0, 4.95, 0), atan2(fc.x, fc.z), 3.0, true)
	for i in 5:      # ossa e ferri appesi
		var p := c0.lerp(c1, (i + 0.7) / 5.4) + Vector3(0, 3.9, 0)
		var l := r.randf_range(0.3, 0.7)
		ferro.palo(p, p - Vector3(0, l, 0), 0.014, 0.014, 3, FERRO)
		pietra.palo(p - Vector3(0, l, 0), p - Vector3(0.03, l + 0.34, 0), 0.045, 0.035, 4, OSSO)
	for e: float in [0.0, 1.0]:      # i battenti, spalancati verso l'interno
		var p := c0.lerp(c1, e) - fc * 0.2
		var gi := -fc + lu * (e * 2.0 - 1.0) * 0.35
		for q in 4:
			var x := p + gi.normalized() * (0.18 + q * 0.30)
			legno.palo(x + Vector3(0, 0.1, 0), x + Vector3(0, r.randf_range(2.7, 3.1), 0), 0.15, 0.13, 6, _v(LEGNO, 0.2))
		for y: float in [0.8, 2.2]:
			ferro.palo(p + Vector3(0, y, 0), p + gi.normalized() * 1.25 + Vector3(0, y, 0), 0.17, 0.17, 4, FERRO)
	_torretta(Vector3(0, 0, 11.8), true)
	_torretta(Vector3(0, 0, -11.8), false)
	_casa_lunga()
	fuoco_da_campo()
	for q: Array in [[Vector3(5.0, 0, -3.0), TELO], [Vector3(7.6, 0, 0.4), CUOIO], [Vector3(5.0, 0, 3.8), TELO * 0.85]]:
		_tenda(q[0], q[1])
	# casse, barile, bara
	for q: Array in [[Vector3(-2.2, 0, 6.5), 0.85, 0.2], [Vector3(-1.2, 0, 6.7), 0.95, -0.2], [Vector3(-1.75, 0.86, 6.6), 0.62, 0.5]]:
		legno.t = Transform3D(Basis(Vector3.UP, q[2]), q[0] + Vector3(0, float(q[1]) * 0.45, 0))
		legno.cassa(Vector3(q[1], float(q[1]) * 0.9, q[1]), _v(LEGNO, 0.12), 0.03)
		for y: float in [-0.36, 0.36]:
			legno.t = Transform3D(Basis(Vector3.UP, q[2]), q[0] + Vector3(0, float(q[1]) * (0.45 + y), 0))
			legno.cassa(Vector3(float(q[1]) + 0.07, 0.10, float(q[1]) + 0.07), LEGNO * 1.3)
	legno.t = Transform3D.IDENTITY
	var ba := Vector3(-0.05, 0, 6.45)
	legno.palo(ba, ba + Vector3(0, 0.5, 0), 0.34, 0.42, 9, _v(LEGNO, 0.1))
	legno.palo(ba + Vector3(0, 0.5, 0), ba + Vector3(0, 1.0, 0), 0.42, 0.34, 9, _v(LEGNO, 0.1))
	for y: float in [0.22, 0.78]:
		ferro.palo(ba + Vector3(0, y, 0), ba + Vector3(0, y + 0.07, 0), 0.43, 0.43, 9, FERRO)
	# la rastrelliera
	for x: float in [-6.5, -4.65]:
		legno.palo(Vector3(x, 0, 2.65), Vector3(x, 1.5, 2.65), 0.09, 0.08, 5, LEGNO)
	legno.palo(Vector3(-6.7, 1.35, 2.65), Vector3(-4.45, 1.35, 2.65), 0.07, 0.07, 5, LEGNO)
	for i in 6:
		var x := -6.25 + i * 0.29
		var cima := Vector3(x + 0.04, r.randf_range(2.1, 2.5), 2.55)
		legno.palo(Vector3(x, 0, 2.92), cima, 0.030, 0.026, 4, LEGNO * 1.3)
		ferro.palo(cima, cima + Vector3(0, 0.12, -0.02), 0.03, 0.085, 4, FERRO * 2.2)
		ferro.palo(cima + Vector3(0, 0.12, -0.02), cima + Vector3(0, 0.46, -0.05), 0.085, 0.004, 4, FERRO * 2.2)


func _torretta(p: Vector3, campana: bool) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			legno.palo(p + Vector3(sx * 1.0, 0, sz * 1.0), p + Vector3(sx * 0.86, 7.0, sz * 0.86), 0.17, 0.13, 6, _v(LEGNO, 0.12))
		legno.palo(p + Vector3(sx * 0.98, 0.5, -0.95), p + Vector3(sx * 0.9, 4.9, 0.92), 0.075, 0.075, 4, LEGNO * 0.9)
		legno.palo(p + Vector3(-0.95, 0.5, sx * 0.98), p + Vector3(0.92, 4.9, sx * 0.9), 0.075, 0.075, 4, LEGNO * 0.9)
	for i in 6:
		legno.t = Transform3D(Basis(Vector3.UP, r.randf_range(-0.03, 0.03)), p + Vector3(-1.2 + i * 0.48, 5.1, 0))
		legno.cassa(Vector3(0.44, 0.14, 2.8), _v(LEGNO * 1.1, 0.18), 0.02, 0.02, Vector3.BACK)
	legno.t = Transform3D.IDENTITY
	for lato in 4:      # parapetto di assi appuntite
		var fu := Vector3(cos(lato * PI / 2), 0, sin(lato * PI / 2))
		var la := Vector3.UP.cross(fu)
		for i in 7:
			if r.randf() < 0.12:
				continue
			var q := p + fu * 1.32 + la * (i - 3) * 0.41 + Vector3(0, 5.1, 0)
			legno.palo(q, q + Vector3(0, r.randf_range(0.75, 1.0), 0), 0.12, 0.10, 4, _v(LEGNO, 0.18))
			legno.palo(q + Vector3(0, 0.75, 0), q + Vector3(0, 1.25, 0), 0.10, 0.008, 4, LEGNO * 1.3)
	_guglia_di_scandole(p + Vector3(0, 6.9, 0), 1.30, 2.7)
	guglia(p + Vector3(0, 9.5, 0), 1.0)
	var den := -signf(p.z)
	for i in 11:      # la scala a pioli, dentro
		legno.palo(p + Vector3(-0.32, 0.4 + i * 0.44, den * (1.42 - i * 0.012)), p + Vector3(0.32, 0.4 + i * 0.44, den * (1.42 - i * 0.012)), 0.035, 0.035, 4, LEGNO * 1.2)
	for e: float in [-0.36, 0.36]:
		legno.palo(p + Vector3(e, 0, den * 1.45), p + Vector3(e, 5.4, den * 1.30), 0.05, 0.05, 4, LEGNO)
	if campana:
		ferro.palo(p + Vector3(0, 6.95, 0), p + Vector3(0, 6.6, 0), 0.06, 0.24, 8, FERRO * 1.8)
		ferro.palo(p + Vector3(0, 6.6, 0), p + Vector3(0, 6.25, 0), 0.24, 0.36, 8, FERRO * 1.8)
	else:
		corvo(p + Vector3(1.32, 6.3, 0.5), 0.9)
	gabbia(p + Vector3(1.75, 5.1, den * 0.9), 0.5)
	legno.palo(p + Vector3(0.9, 5.05, den * 0.9), p + Vector3(1.95, 5.15, den * 0.9), 0.08, 0.06, 4, LEGNO)


## copertura a quattro falde ripide, scandole nere una per una
func _guglia_di_scandole(p: Vector3, lato: float, alta: float) -> void:
	var giri := 7
	for g in giri:
		var w0 := lato * (1.0 - float(g) / giri) * (1.0 + 0.12 * (1.0 - float(g) / giri))
		var w1 := lato * (1.0 - float(g + 1) / giri)
		var y0 := alta * g / giri
		var y1 := alta * (g + 1) / giri + 0.05
		var n := maxi(1, roundi(w0 * 2.0 / 0.50))
		for fu: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]:
			var la := Vector3.UP.cross(fu)
			for i in n:
				var a := lerpf(-1.0, 1.0, float(i) / n)
				var b := lerpf(-1.0, 1.0, float(i + 1) / n) - 0.02
				var sc := r.randf_range(0.02, 0.09)
				tetto.faccia(PackedVector3Array([p + la * a * w0 + fu * (w0 + sc) + Vector3(0, y0 - 0.06, 0), p + la * b * w0 + fu * (w0 + sc) + Vector3(0, y0 - 0.06 - sc, 0),
					p + la * b * w1 + fu * w1 + Vector3(0, y1, 0), p + la * a * w1 + fu * w1 + Vector3(0, y1, 0)]), p + Vector3(0, y0 - 0.3, 0), Vector3.UP, _v(Color(0.088, 0.074, 0.068), 0.20))


func _casa_lunga() -> void:
	const C := Vector3(-5.5, 0, -4.0)
	const LX := 2.75
	const LZ := 1.55
	for e: float in [-1.0, 1.0]:      # tronchi coricati, incrociati agli angoli
		for i in 6:
			var y := 0.20 + i * 0.38
			var c := _v(LEGNO, 0.16)
			if e > 0.0 and i < 5:
				legno.palo(C + Vector3(-LX - 0.25, y, LZ), C + Vector3(-0.55, y, LZ), 0.20, 0.20, 6, c, LEGNO * 1.5)
				legno.palo(C + Vector3(0.55, y, LZ), C + Vector3(LX + 0.25, y, LZ), 0.20, 0.20, 6, c, LEGNO * 1.5)
			else:
				legno.palo(C + Vector3(-LX - 0.25, y, e * LZ), C + Vector3(LX + 0.25, y, e * LZ), 0.20, 0.20, 6, c, LEGNO * 1.5)
			legno.palo(C + Vector3(e * LX, y + 0.17, -LZ - 0.25), C + Vector3(e * LX, y + 0.17, LZ + 0.25), 0.20, 0.20, 6, _v(LEGNO, 0.16), LEGNO * 1.5)
		# il timpano
		for i in 7:
			var z := (i - 3) * 0.46
			legno.palo(C + Vector3(e * LX, 2.4, z), C + Vector3(e * LX, 4.35 - absf(z) * 1.25, z), 0.22, 0.20, 4, _v(LEGNO * 0.9, 0.18))
	vetri.t = Transform3D(Basis.IDENTITY, C + Vector3(0, 1.0, LZ - 0.12))
	vetri.cassa(Vector3(1.15, 2.0, 0.10), SCURO * 0.35)
	vetri.t = Transform3D.IDENTITY
	for i in 3:
		legno.t = Transform3D(Basis(Vector3.UP, 0.75), C + Vector3(-0.50, 0.98, LZ + 0.10)).translated_local(Vector3(0.16 + i * 0.29, 0, 0))
		legno.cassa(Vector3(0.27, 1.85, 0.08), _v(LEGNO * 1.1, 0.15), 0.0, 0.0, Vector3.UP)
	legno.t = Transform3D.IDENTITY
	# il tetto ripido: scandole, con uno strappo
	for e: float in [-1.0, 1.0]:
		var gi := 8
		for g in gi:
			for i in 13:
				var x := lerpf(-3.25, 3.25, i / 13.0) + (0.12 if g % 2 == 0 else -0.10)
				if e > 0.0 and absf(x - 1.4) < 0.62 - absf(g - 4) * 0.12:
					continue
				var f0 := float(g) / gi
				var f1 := float(g + 1) / gi
				var z0 := lerpf(2.15, 0.02, f0)
				var z1 := lerpf(2.15, 0.02, f1)
				var y0 := lerpf(2.05, 4.75, f0) + r.randf_range(0.03, 0.10)
				var y1 := lerpf(2.05, 4.75, f1) + 0.02
				tetto.faccia(PackedVector3Array([C + Vector3(x, y0 - 0.06, e * (z0 + 0.05)), C + Vector3(x + 0.48, y0 - 0.06 - r.randf_range(0.0, 0.06), e * (z0 + 0.05)), C + Vector3(x + 0.48, y1, e * z1), C + Vector3(x, y1, e * z1)]), C + Vector3(x, 1.5, 0), Vector3.UP, _v(Color(0.088, 0.074, 0.068), 0.22))
		for x: float in [0.95, 1.4, 1.85]:
			legno.palo(C + Vector3(x, 2.25, e * 1.9), C + Vector3(x, 4.6, 0.05), 0.07, 0.07, 4, LEGNO)
		# le travi incrociate in testa
		for s: float in [-1.0, 1.0]:
			legno.palo(C + Vector3(e * 3.30, 1.95, s * 2.25), C + Vector3(e * 3.30, 5.55, -s * 0.62), 0.12, 0.09, 5, _v(LEGNO * 1.1, 0.10))
		teschio(C + Vector3(e * 3.42, 4.75, 0), e * PI / 2, 2.2, true)
	legno.palo(C + Vector3(-3.3, 4.80, 0), C + Vector3(3.3, 4.80, 0), 0.13, 0.13, 5, LEGNO)
	for i in 6:
		lancia(C + Vector3(-2.5 + i, 4.85, 0), 0.55)
	teschio(C + Vector3(0, 2.35, LZ + 0.30), 0.0, 1.6)
	lanterna(C + Vector3(1.0, 1.95, LZ + 0.15), Vector3.BACK, 0.5)


## tenda conica: teli cuciti, pali che escono in cima, uno spicchio aperto verso il fuoco
func _tenda(p: Vector3, col: Color) -> void:
	var n := 9
	var verso := atan2(-p.z, -p.x)
	for i in n:
		var a0 := verso + TAU * (i + 0.5) / n
		var a1 := verso + TAU * (i + 1.5) / n
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		legno.palo(p + d0 * 1.38, p + Vector3(0, 2.75, 0) - d0 * 0.22, 0.045, 0.035, 4, LEGNO)
		if i == n - 1:
			continue
		var c := _v(col, 0.12)
		var pieghe: Array = [[1.45, 0.0], [0.92, 0.92], [0.45, 1.75], [0.10, 2.45]]
		for q in 3:
			var s := 0.94 if q == 1 else 1.0      # il telo cede fra un palo e l'altro
			var m0: Vector3 = p + (d0 + d1) * 0.5 * float(pieghe[q][0]) * (0.95 if q == 0 else s * 0.93) + Vector3(0, pieghe[q][1], 0)
			var m1: Vector3 = p + (d0 + d1) * 0.5 * float(pieghe[q + 1][0]) * 0.93 + Vector3(0, pieghe[q + 1][1], 0)
			for e: Vector3 in [d0, d1]:
				stoffa.faccia(PackedVector3Array([p + e * float(pieghe[q][0]) + Vector3(0, pieghe[q][1], 0), m0, m1, p + e * float(pieghe[q + 1][0]) + Vector3(0, pieghe[q + 1][1], 0)]), p + Vector3(0, float(pieghe[q][1]) * 0.6, 0), Vector3.UP, c * (1.0 if q != 1 else 0.88))
		if i % 3 == 1:      # una toppa
			var m := p + (d0 + d1) * 0.5 * 0.86 + Vector3(0, 1.0, 0)
			var la := (d1 - d0).normalized() * 0.17
			var su := Vector3(-(d0.x + d1.x) * 0.10, 0.36, -(d0.z + d1.z) * 0.10)
			var f := (d0 + d1) * 0.03
			stoffa.faccia(PackedVector3Array([m - la + f, m + la + f, m + la + su + f, m - la + su + f]), p, Vector3.UP, _v(CUOIO * 0.9, 0.1))
	vetri.palo(p, p + Vector3(0, 0.05, 0), 1.25, 1.25, 9, SCURO * 0.4)
	teschio(p + Vector3(0, 2.72, 0), verso * -1.0 + PI / 2, 1.3, true)


## il carro col suo carico; tc = il piano del cassone
func carro_dei_morti(tc: Transform3D) -> void:
	for i in 4:
		legno.t = tc.translated_local(Vector3(0, 0, -0.52 + i * 0.35))
		legno.cassa(Vector3(2.7, 0.10, 0.32), _v(LEGNO, 0.2), 0.02)
	legno.t = Transform3D.IDENTITY
	for e: float in [-1.0, 1.0]:
		var c := tc * Vector3(-0.2, -0.1, e * 0.85)
		for i in 10:
			var p0 := tc.basis * Vector3(cos(TAU * i / 10.0), sin(TAU * i / 10.0), 0) * 0.62
			var p1 := tc.basis * Vector3(cos(TAU * (i + 1) / 10.0), sin(TAU * (i + 1) / 10.0), 0) * 0.62
			legno.palo(c + p0, c + p1, 0.06, 0.06, 4, LEGNO * 0.8)
			if i % 2 == 0:
				legno.palo(c, c + p0, 0.035, 0.035, 3, LEGNO)
	bara(tc * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 0.06, 0)), 2.0)


# ------------------------------------------------------------------ il villaggio abbandonato: sei case dove dicono gli ingombri, il pozzo in mezzo
const CALCE := Color(0.205, 0.190, 0.165)


static func _verso(q: Array) -> Vector2:
	return Vector2(cos(float(q[3])), -sin(float(q[3])))


func _villaggio_abbandonato() -> void:
	var muri_case: Array = ingombri.filter(func(q: Array) -> bool: return q[0] == "b" and (q[2] as Vector2).y < 0.3)
	for i in muri_case.size() / 6:
		_casa_vuota(muri_case.slice(i * 6, i * 6 + 6), i)
	for i in 60:      # l'acciottolato del pozzo, che si perde
		var a := r.randf() * TAU
		var d := 1.3 + sqrt(r.randf()) * 3.6
		var s := r.randf_range(0.16, 0.34)
		pietra.palo(Vector3(cos(a) * d, 0, sin(a) * d), Vector3(cos(a) * d, 0.05 + r.randf() * 0.03, sin(a) * d), s, s * 0.85, 6, _v(CONCIO * 0.72, 0.14))
	# il pozzo, col suo tetto di scandole
	for i in 10:
		var a := TAU * i / 10.0
		for y in 2:
			pietra.t = Transform3D(Basis(Vector3.UP, -a - y * 0.3), Vector3(cos(a + y * 0.3) * 0.98, 0.22 + y * 0.42, sin(a + y * 0.3) * 0.98))
			pietra.cassa(Vector3(0.40, 0.41, 0.60), _v(CONCIO, 0.14), 0.05)
	pietra.t = Transform3D.IDENTITY
	vetri.palo(Vector3.ZERO, Vector3(0, 0.45, 0), 0.82, 0.82, 10, SCURO * 0.25)
	for e: float in [-1.0, 1.0]:
		legno.palo(Vector3(e * 1.05, 0, 0), Vector3(e * 1.02, 2.5, 0), 0.10, 0.09, 5, LEGNO)
	legno.palo(Vector3(-1.1, 1.75, 0), Vector3(1.1, 1.75, 0), 0.08, 0.08, 6, LEGNO * 1.2)
	ferro.palo(Vector3(0.1, 1.75, 0), Vector3(0.1, 0.6, 0), 0.022, 0.022, 3, FERRO)
	for e: float in [-1.0, 1.0]:
		for g in 3:
			for i in 6:
				if r.randf() < 0.16:
					continue
				var x := -1.35 + i * 0.45
				tetto.faccia(PackedVector3Array([Vector3(x, 2.25 + g * 0.34, e * (0.98 - g * 0.32)), Vector3(x + 0.43, 2.22 + g * 0.34, e * (0.98 - g * 0.32)), Vector3(x + 0.43, 2.63 + g * 0.34, e * (0.66 - g * 0.32)), Vector3(x, 2.63 + g * 0.34, e * (0.66 - g * 0.32))]), Vector3(x, 1.8, 0), Vector3.UP, _v(Color(0.088, 0.074, 0.068), 0.2))
	guglia(Vector3(0, 3.2, 0), 0.8)
	# il palo della lanterna: la luce e' quella di sempre
	legno.palo(Vector3(0.3, 0, 3.25), Vector3(0.35, 2.3, 3.2), 0.10, 0.07, 5, LEGNO)
	lanterna(Vector3(0.33, 2.05, 3.2), Vector3(-0.86, 0, -0.5).normalized(), 0.42)
	carro_dei_morti(Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 0.16), Vector3(4.0, 0.72, 3.0)))
	# le sedie in cerchio, tutte girate verso il pozzo; su una c'e' ancora qualcuno
	var posti: Array = []
	for q: Array in ingombri:
		if q[0] != "c":
			continue
		var p: Vector2 = q[1]
		if p.length() > 1.8 and p.length() < 3.1 and float(q[2]) > 0.3:
			posti.append(q)
		elif p.length() >= 3.1:
			_steccato(Vector3(p.x, 0, p.y), maxf(float(q[2]), 0.25))
	for i in posti.size():
		var p: Vector2 = posti[i][1]
		_sedia(Vector3(p.x, 0, p.y), atan2(-p.x, -p.y), float(posti[i][2]) > 0.55, i == 1)


func _sedia(p: Vector3, guarda: float, caduta: bool, seduto: bool) -> void:
	var b := Basis(Vector3.UP, guarda + r.randf_range(-0.12, 0.12))
	var o := p
	if caduta:
		b = b * Basis(Vector3.RIGHT, -PI * 0.5)
		o = p + b * Vector3(0, -0.45, 0) + Vector3(0, 0.24, 0)
	legno.t = Transform3D(b, o)
	var c := _v(LEGNO * 1.15, 0.12)
	for ex: float in [-1.0, 1.0]:
		legno.palo(Vector3(ex * 0.21, 0, 0.20), Vector3(ex * 0.21, 0.50, 0.20), 0.034, 0.034, 4, c)
		legno.palo(Vector3(ex * 0.21, 0, -0.20), Vector3(ex * 0.22, 1.38, -0.27), 0.038, 0.032, 4, c)
		legno.palo(Vector3(ex * 0.22, 1.36, -0.27), Vector3(ex * 0.22, 1.56, -0.28), 0.045, 0.005, 4, c)
	for x: float in [-0.10, 0.0, 0.10]:
		legno.palo(Vector3(x, 0.55, -0.22), Vector3(x, 1.20, -0.26), 0.022, 0.022, 4, c)
	legno.palo(Vector3(-0.22, 1.20, -0.26), Vector3(0.22, 1.20, -0.26), 0.045, 0.045, 4, c)
	legno.t = Transform3D(b, o + b * Vector3(0, 0.50, 0))
	legno.cassa(Vector3(0.52, 0.06, 0.50), c * 1.1, 0.01)
	legno.t = Transform3D.IDENTITY
	if seduto:      # sotto il lenzuolo
		stoffa.t = Transform3D(b, o)
		var l := _v(STOFFA * 2.0, 0.05)
		stoffa.palo(Vector3(0, 0.50, -0.05), Vector3(0, 1.22, -0.10), 0.30, 0.17, 7, l)
		stoffa.palo(Vector3(0, 0.12, 0.27), Vector3(0, 0.62, 0.16), 0.29, 0.22, 7, l * 0.92)
		stoffa.palo(Vector3(0, 1.16, -0.09), Vector3(0, 1.34, -0.04), 0.20, 0.15, 7, l)
		stoffa.palo(Vector3(0, 1.32, -0.05), Vector3(0, 1.52, 0.03), 0.150, 0.075, 7, l)
		stoffa.t = Transform3D.IDENTITY


func _steccato(p: Vector3, ra: float) -> void:
	var a := atan2(p.z, p.x)
	var la := Vector3(-sin(a), 0, cos(a)).rotated(Vector3.UP, r.randf_range(-0.3, 0.3))
	var n := maxi(2, roundi(ra * 2.0 / 0.27))
	for i in n:
		var q := p + la * lerpf(-ra, ra, (i + 0.5) / n)
		var pe := Vector3(r.randf_range(-0.10, 0.10), 0, r.randf_range(-0.10, 0.10))
		var h := r.randf_range(0.65, 1.05)
		legno.palo(q, q + pe + Vector3(0, h, 0), 0.055, 0.050, 4, _v(LEGNO, 0.16))
		legno.palo(q + pe + Vector3(0, h, 0), q + pe * 1.1 + Vector3(0, h + 0.2, 0), 0.050, 0.004, 4, LEGNO * 1.4)
	legno.palo(p - la * ra + Vector3(0, 0.35, 0), p + la * ra + Vector3(0, 0.55, 0), 0.040, 0.040, 4, LEGNO)


## una casa: zoccolo di pietra, graticcio, calce che cade, il tetto quasi tutto a terra
func _casa_vuota(m: Array, quale: int) -> void:
	var ax := _verso(m[0])
	var ay := Vector2(-ax.y, ax.x)
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for q: Array in m:
		for e: float in [-1.0, 1.0]:
			var x: Vector2 = (q[1] as Vector2) + _verso(q) * (float(q[2].x) - 0.1) * e
			var w := Vector2(x.dot(ax), x.dot(ay))
			lo = lo.min(w)
			hi = hi.max(w)
	var me := (lo + hi) * 0.5
	var ce2 := ax * me.x + ay * me.y
	var ce := Vector3(ce2.x, 0, ce2.y)
	var mezzo := (hi - lo) * 0.5
	if mezzo.y > mezzo.x:      # il colmo corre per il lungo
		var z := ax
		ax = ay
		ay = -z
		mezzo = Vector2(mezzo.y, mezzo.x)
	var X := Vector3(ax.x, 0, ax.y)
	var Z := Vector3(ay.x, 0, ay.y)
	const H := 2.65
	var colmo := mezzo.y * 1.15
	var lungo := 0
	for i in m.size():
		var q: Array = m[i]
		if float(q[2].x) > float(m[lungo][2].x):
			lungo = i
	for i in m.size():
		var q: Array = m[i]
		var d := _verso(q)
		var c: Vector2 = q[1]
		var fu2 := Vector2(-d.y, d.x)
		if fu2.dot(c - ce2) < 0.0:
			fu2 = -fu2
		_graticcio(Vector3(c.x, 0, c.y), Vector3(fu2.x, 0, fu2.y), float(q[2].x) - 0.08, H, i == lungo, quale * 10 + i)
		if i == lungo:      # il camino resta sempre
			var p := Vector3(c.x, 0, c.y)
			var y := 0.0
			while y < 4.45:
				var h := r.randf_range(0.34, 0.46)
				var w := 1.15 if y < 2.6 else 0.76
				for z: float in [-0.25, 0.25]:
					muri.t = Transform3D(Basis(Vector3.UP, atan2(fu2.x, fu2.y) + r.randf_range(-0.03, 0.03)), p + Vector3(0, y + h * 0.5, 0)).translated_local(Vector3(z * w, 0, 0))
					muri.cassa(Vector3(w * 0.5 - 0.02, h - 0.03, (0.86 if y < 2.6 else 0.68) + r.randf_range(-0.05, 0.05)), _v(CONCIO * 0.95, 0.15), 0.03)
				y += h
			muri.t = Transform3D(Basis(Vector3.UP, atan2(fu2.x, fu2.y)), p + Vector3(0, 4.5, 0))
			muri.cassa(Vector3(0.95, 0.20, 0.86), CONCIO * 1.1, 0.04)
			muri.t = Transform3D.IDENTITY
			vetri.palo(p + Vector3(0, 4.5, 0), p + Vector3(0, 4.615, 0), 0.24, 0.24, 6, SCURO * 0.3)
	# il pavimento di assi
	var n := int(mezzo.x * 2.0 / 0.36)
	for i in n:
		if r.randf() < 0.16:
			continue
		var l := mezzo.y * r.randf_range(0.75, 0.94)
		legno.t = Transform3D(Basis(X, Vector3.UP, X.cross(Vector3.UP)), ce + X * lerpf(-mezzo.x + 0.4, mezzo.x - 0.4, (i + 0.5) / n) + Vector3(0, 0.05, 0))
		legno.cassa(Vector3((mezzo.x * 2.0 - 0.8) / n - 0.03, 0.06, l * 2.0), _v(LEGNO * 0.66, 0.16), 0.0, 0.01, Vector3.BACK)
	legno.t = Transform3D.IDENTITY
	# l'orditura del tetto, e le scandole rimaste su una falda
	var coppie := maxi(3, roundi(mezzo.x * 2.0 / 1.05))
	var buona := 1.0 if r.randf() < 0.5 else -1.0
	for i in coppie + 1:
		var x := lerpf(-mezzo.x, mezzo.x, float(i) / coppie)
		var testa := i == 0 or i == coppie
		for e: float in [-1.0, 1.0]:
			var a := ce + X * x + Z * e * (mezzo.y + 0.30) + Vector3(0, H - 0.25, 0)
			var b := ce + X * x + Vector3(0, H + colmo, 0)
			if not testa and r.randf() < 0.30:
				b = a.lerp(b, r.randf_range(0.25, 0.6))
			elif not testa and r.randf() < 0.30:      # questa ha ceduto, e sta di traverso
				a = ce + X * (x + r.randf_range(-0.9, 0.9)) + Z * e * mezzo.y * 0.3 + Vector3(0, 0.15, 0)
				b = ce + X * x + Z * e * mezzo.y + Vector3(0, H - 0.1, 0)
			var gobba := (a + b) * 0.5 + Vector3(r.randf_range(-0.06, 0.06), r.randf_range(-0.16, 0.0), r.randf_range(-0.06, 0.06))
			legno.palo(a, gobba, 0.10, 0.09, 4, _v(LEGNO, 0.22))
			legno.palo(gobba, b, 0.09, 0.07, 4, _v(LEGNO, 0.22))
		if testa:
			var y := H + colmo * 0.42
			legno.palo(ce + X * x + Z * mezzo.y * 0.60 + Vector3(0, y, 0), ce + X * x - Z * mezzo.y * 0.60 + Vector3(0, y, 0), 0.08, 0.08, 4, LEGNO)
			legno.palo(ce + X * x + Vector3(0, H, 0), ce + X * x + Vector3(0, H + colmo, 0), 0.085, 0.085, 4, LEGNO)
			guglia(ce + X * x + Vector3(0, H + colmo, 0), 0.75)
	legno.palo(ce - X * mezzo.x + Vector3(0, H + colmo, 0), ce + X * mezzo.x * (1.0 if r.randf() < 0.5 else 0.25) + Vector3(0, H + colmo - 0.05, 0), 0.10, 0.10, 5, LEGNO)
	var file := 7
	for e: float in [-1.0, 1.0]:
		for g in file:
			var f0 := float(g) / file
			var f1 := float(g + 1) / file
			var np := int((mezzo.x * 2.0 + 0.5) / 0.46)
			for i in np:
				var x0 := -mezzo.x - 0.25 + i * 0.46 + (0.12 if g % 2 == 0 else 0.0)
				var fitto := 0.30 if e == buona else 0.02
				if no.get_noise_2d(x0 * 5.0 + quale * 60.0, f0 * 14.0 + e * 30.0) - f0 * 0.25 + fitto < 0.0:
					continue
				var a := func(x: float, f: float, su: float) -> Vector3: return ce + X * x + Z * e * (mezzo.y + 0.36) * (1.0 - f) + Vector3(0, H - 0.28 + (colmo + 0.28) * f + su, 0)
				var su := r.randf_range(0.10, 0.17)
				tetto.faccia(PackedVector3Array([a.call(x0, f0, su), a.call(x0 + 0.44, f0, su - r.randf_range(0.0, 0.05)), a.call(x0 + 0.44, f1, 0.13), a.call(x0, f1, 0.13)]), ce + X * x0 + Vector3(0, H - 0.6, 0), Vector3.UP, _v(Color(0.088, 0.074, 0.068), 0.22))
	# quello che e' rimasto dentro
	match quale % 3:
		0:
			candele(ce + X * (mezzo.x - 0.8) + Z * (mezzo.y - 0.8), 6, 0.24)
		1:      # una culla
			var p := ce - X * (mezzo.x - 0.95)
			legno.t = Transform3D(Basis(X, Vector3.UP, X.cross(Vector3.UP)), p + Vector3(0, 0.36, 0))
			legno.cassa(Vector3(0.50, 0.10, 0.95), LEGNO * 1.1, 0.02)
			for s: float in [-1.0, 1.0]:
				legno.t = Transform3D(Basis(X, Vector3.UP, X.cross(Vector3.UP)), p + X * s * 0.27 + Vector3(0, 0.50, 0))
				legno.cassa(Vector3(0.05, 0.34, 1.0), LEGNO * 1.2)
				legno.t = Transform3D(Basis(X, Vector3.UP, X.cross(Vector3.UP)), p + Z * s * 0.48 + Vector3(0, 0.52, 0))
				legno.cassa(Vector3(0.54, 0.52, 0.05), LEGNO * 1.2)
			legno.t = Transform3D.IDENTITY
		2:
			bara(Transform3D(Basis(X, Vector3.UP, X.cross(Vector3.UP)), ce - Z * (mezzo.y - 0.75) + Vector3(0, 0.10, 0)), 1.7)
	macerie(ce + X * r.randf_range(-0.8, 0.8) + Z * buona * -mezzo.y * 0.45, 0.9, 5)


func _graticcio(p: Vector3, fu: Vector3, l: float, alta: float, sano: bool, seme: int) -> void:
	var t := parete(p, fu)
	parato(t, -l, l, 0.50, func(_u: float) -> float: return 0.74)
	var n := maxi(1, roundi(l * 2.0 / 1.05))
	var su := func(u: float) -> float:
		return alta if sano else clampf(alta + 0.25 - maxf(0.0, no.get_noise_2d(u * 5.0, seme * 23.0) + 0.05) * 5.0, 1.35, alta)
	for i in n + 1:
		var u := lerpf(-l + 0.08, l - 0.08, float(i) / n)
		legno.palo(t * Vector3(u, 0, -0.70), t * Vector3(u + r.randf_range(-0.03, 0.03), 0, -su.call(u) - (0.0 if sano else r.randf_range(0.0, 0.3))), 0.115, 0.105, 4, _v(LEGNO, 0.12))
	legno.palo(t * Vector3(-l, 0, -0.78), t * Vector3(l, 0, -0.78), 0.10, 0.10, 4, LEGNO)
	for i in n:
		var u0 := lerpf(-l + 0.08, l - 0.08, float(i) / n)
		var u1 := lerpf(-l + 0.08, l - 0.08, float(i + 1) / n)
		var h0: float = su.call(u0)
		var h1: float = su.call(u1)
		if h0 > alta - 0.05 and h1 > alta - 0.05:
			legno.palo(t * Vector3(u0 - 0.1, 0, -alta), t * Vector3(u1 + 0.1, 0, -alta), 0.105, 0.105, 4, LEGNO)
		if not sano and r.randf() < 0.20:      # caduta la calce: restano le canne
			for q in 5:
				var u := lerpf(u0, u1, (q + 0.5) / 5.0)
				legno.palo(t * Vector3(u, 0, -0.8), t * Vector3(u, 0, -minf(h0, h1) + r.randf_range(0.0, 0.5)), 0.020, 0.018, 3, LEGNO * 1.2)
			for q in 3:
				legno.palo(t * Vector3(u0, 0.02, -1.1 - q * 0.45), t * Vector3(u1, 0.02, -1.15 - q * 0.45), 0.018, 0.018, 3, LEGNO * 1.2)
			continue
		var c := _v(CALCE, 0.07)
		var um := lerpf(u0, u1, r.randf_range(0.35, 0.65))
		var hm := (h0 + h1) * 0.5 - (0.0 if sano else r.randf_range(0.0, 0.35))
		muri.t = t
		muri.prisma(PackedVector2Array([_p(u0, 0.78), _p(um, 0.78), _p(um, hm), _p(u0, h0 - 0.05)]), -0.09, 0.09, 0.0, c)
		muri.prisma(PackedVector2Array([_p(um, 0.78), _p(u1, 0.78), _p(u1, h1 - 0.05), _p(um, hm)]), -0.09, 0.09, 0.0, c * 0.97)
		muri.t = Transform3D.IDENTITY
		if i % 2 == seme % 2:
			legno.palo(t * Vector3(u0, 0.08, -0.85), t * Vector3(u1, 0.08, -minf(h1, 2.4)), 0.075, 0.070, 4, _v(LEGNO, 0.1))
		elif r.randf() < 0.30 and minf(h0, h1) > 2.0:      # il segno di chi e' passato a contare i morti
			for e: float in [-1.0, 1.0]:
				var mu := (u0 + u1) * 0.5
				pietra.palo(t * Vector3(mu - 0.22 * e, 0.105, -1.25), t * Vector3(mu + 0.24 * e, 0.105, -1.88), 0.035, 0.030, 4, Color(0.17, 0.028, 0.026))


# ------------------------------------------------------------------ l'anfiteatro: tre giri di gradinate, i pilastri fuori, il palo in mezzo
const SANGUE := Color(0.085, 0.016, 0.016)


func _anfiteatro_in_rovina() -> void:
	var g := PackedVector3Array()
	for i in 30:
		var a := TAU * i / 30.0
		g.append(Vector3(cos(a), 0, sin(a)) * r.randf_range(8.0, 8.5) + Vector3(0, 0.14, 0))
	muri.faccia(g, Vector3(0, -3, 0), Vector3.RIGHT, Color(0.108, 0.092, 0.068))
	for i in 9:      # quello che la sabbia non ha bevuto
		var a := r.randf() * TAU
		var d := r.randf_range(1.0, 6.5)
		var ra := r.randf_range(0.25, 0.75)
		var m := PackedVector3Array()
		for q in 7:
			var b := TAU * q / 7.0
			m.append(Vector3(cos(a) * d + cos(b) * ra * r.randf_range(0.6, 1.3), 0.16, sin(a) * d + sin(b) * ra * r.randf_range(0.5, 1.0)))
		stoffa.faccia(m, Vector3(cos(a) * d, -1, sin(a) * d), Vector3.RIGHT, SANGUE)
	var pilastri: Array = []
	for q: Array in ingombri:
		var c: Vector2 = q[1]
		var fuori := Vector3(c.x, 0, c.y).normalized()
		if q[0] == "c":
			if c.length() > 5.0:
				pilastri.append(c)
			continue
		var giro := roundi((c.length() - 9.2) / 1.6)
		var h: float = [1.55, 2.75, 3.95][clampi(giro, 0, 2)]
		var rotta := r.randf() < 0.30
		var k := r.randf() * 90.0
		var t := parete(Vector3(c.x, 0, c.y), -fuori)
		var l: float = q[2].x
		parato(t, -l, l, 1.55, func(u: float) -> float: return h if not rotta else h * (0.62 + no.get_noise_2d(u * 5.0, k) * 0.7), Callable(), giro == 2)
		if rotta:
			continue
		for e: float in [-0.5, 0.5]:      # la seduta, consumata
			pietra.t = Transform3D(Basis(Vector3.UP.cross(-fuori), Vector3.UP, fuori), Vector3(c.x, h + 0.05, c.y)).translated_local(Vector3(e * l, 0, -0.03))
			pietra.cassa(Vector3(l - 0.03, 0.17, 1.72), _v(CONCIO * 1.08, 0.12), 0.05)
		pietra.t = Transform3D.IDENTITY
		if giro == 0:      # le punte verso l'arena
			for i in 4:
				var p := t * Vector3(lerpf(-l, l, (i + 0.5) / 4.0), 0.74, -h - 0.05)
				ferro.palo(p, p - fuori * 0.34 + Vector3(0, 0.62, 0), 0.050, 0.006, 4, FERRO * 1.2)
		elif r.randf() < 0.22:      # il pubblico, rimasto a guardare
			orante(Vector3(c.x, h + 0.12, c.y), atan2(-c.x, -c.y))
	pilastri.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.angle() < b.angle())
	for i in pilastri.size():
		var c: Vector2 = pilastri[i]
		var c2: Vector2 = pilastri[(i + 1) % pilastri.size()]
		var fuori := Vector3(c.x, 0, c.y).normalized()
		var alto := r.randf_range(4.9, 5.6)
		var y := 0.0
		while y < alto:
			var h := r.randf_range(0.55, 0.72)
			muri.t = Transform3D(Basis(Vector3.UP, atan2(fuori.x, fuori.z) + r.randf_range(-0.03, 0.03)), Vector3(c.x, y + h * 0.5, c.y))
			muri.cassa(Vector3(1.12, h - 0.03, 1.12) * (1.25 if y < 0.5 else 1.0) * Vector3(1, 0.8 if y < 0.5 else 1.0, 1), _umido(y), 0.04)
			y += h
		muri.t = Transform3D.IDENTITY
		pinnacolo(Vector3(c.x, y, c.y), 0.7, 0.36, 2.0)
		if r.randf() < 0.4:
			doccione(Vector3(c.x, y - 0.5, c.y) - fuori * 0.55, atan2(-fuori.x, -fuori.z), 1.6)
		if absf(angle_difference(c.angle(), c2.angle())) < 0.62:      # l'arco fino al prossimo, quasi sempre spezzato
			var me := (c + c2) * 0.5
			var t := parete(Vector3(me.x, 0, me.y), Vector3(me.x, 0, me.y).normalized())
			var ap := c.distance_to(c2) * 0.5 - 0.50
			ghiera(pietra, t, 0.0, 3.5, 3.5, ap, 1.12, 0.55, -0.42, 0.42, CONCIO * 1.06, 6, 1.0 if r.randf() < 0.35 else r.randf_range(0.18, 0.40))
	# il palo dei condannati
	colonna(Vector3.ZERO, 2.5, 0.42, false)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var d := Vector3(cos(a), 0, sin(a))
		var p := d * 0.40 + Vector3(0, 1.9, 0)
		for q in 6:
			var z := d * (0.40 + q * 0.20) + Vector3(0, maxf(0.09, 1.9 - q * 0.42), 0)
			ferro.palo(p, z, 0.034, 0.034, 4, FERRO * 1.3)
			p = z
		ferro.palo(p - Vector3(0, 0.02, 0), p + Vector3(0, 0.05, 0), 0.16, 0.16, 8, FERRO * 1.3)
	for i in 7:      # resti
		var a := r.randf() * TAU
		var d := r.randf_range(2.0, 6.8)
		var p := Vector3(cos(a) * d, 0.18, sin(a) * d)
		if i % 2 == 0:
			teschio(p + Vector3(0, 0.10, 0), r.randf() * TAU, 1.3)
		for q in 3:
			var b := r.randf() * TAU
			pietra.palo(p + Vector3(r.randf_range(-0.3, 0.3), 0, r.randf_range(-0.3, 0.3)), p + Vector3(cos(b) * 0.55, 0.03, sin(b) * 0.55), 0.045, 0.036, 4, OSSO)
	braciere(Vector3(0, 0, 7.9))
	braciere(Vector3(7.85, 0, 0))


# ------------------------------------------------------------------ il tempio nel ghiaccio
const GHIACCIO := Color(0.200, 0.285, 0.350)
const NEVE := Color(0.375, 0.420, 0.475)


func scheggia(p: Vector3, alta: float, ra: float) -> void:
	var pe := Vector3(r.randf_range(-0.28, 0.28), 0, r.randf_range(-0.28, 0.28)) * alta * 0.4
	var c := _v(GHIACCIO, 0.16)
	stoffa.palo(p - Vector3(0, 0.1, 0), p + pe * 0.55 + Vector3(0, alta * 0.55, 0), ra, ra * 0.74, 5, c)
	stoffa.palo(p + pe * 0.55 + Vector3(0, alta * 0.55, 0), p + pe + Vector3(0, alta, 0), ra * 0.74, 0.01, 5, c * 1.15)


func neve(p: Vector3, m: Vector3, giro := 0.0) -> void:
	stoffa.t = Transform3D(Basis(Vector3.UP, giro), p)
	stoffa.cassa(m, _v(NEVE, 0.05), minf(m.y * 0.7, 0.10), 0.04)
	stoffa.t = Transform3D.IDENTITY


func _tempio_nel_ghiaccio() -> void:
	for q in 3:      # i gradoni, un concio alla volta sul bordo
		var m := Vector3(9.0 - q * 1.5, 0, (9.0 - q * 1.5) * 1.3)
		var y := -0.30 + q * 0.30
		muri.t = Transform3D(Basis.IDENTITY, Vector3(0, y - 0.18, 0))
		muri.cassa(Vector3(m.x - 0.5, 0.34, m.z - 0.5), CONCIO * 0.72)
		for la: Array in [[Vector3.BACK, m.x, m.z], [Vector3.FORWARD, m.x, m.z], [Vector3.RIGHT, m.z, m.x], [Vector3.LEFT, m.z, m.x]]:
			var fu: Vector3 = la[0]
			var n := roundi(float(la[1]) / 1.1)
			for i in n:
				muri.t = Transform3D(Basis(Vector3.UP, atan2(fu.x, fu.z) + r.randf_range(-0.02, 0.02)), Vector3(0, y - 0.15, 0) + Vector3.UP.cross(fu) * (((i + 0.5) / n - 0.5) * float(la[1])) + fu * (float(la[2]) * 0.5 - 0.35))
				muri.cassa(Vector3(float(la[1]) / n - 0.03, 0.30, 0.72), _v(CONCIO, 0.12), 0.04)
		muri.t = Transform3D.IDENTITY
	lastre(Vector2(-2.6, -3.6), Vector2(2.6, 3.6), 0.31, 0.9, CONCIO * 0.95, 0.60)
	var file := {}
	for e: float in [-1.0, 1.0]:
		var intere: Array = []
		file[e] = intere
		for i in 4:
			var p := Vector3(-3.4 + i * 2.267, 0.3, e * 4.0)
			var su := r.randf() > 0.28
			intere.append(su)
			colonna(p, 3.7 if su else r.randf_range(1.3, 2.6), 0.42, su)
			for q in 3:      # il ghiaccio che sale dal piede
				var a := r.randf() * TAU
				scheggia(p + Vector3(cos(a), 0, sin(a)) * 0.45, r.randf_range(0.6, 1.4), 0.13)
		for i in 3:
			if not (intere[i] and intere[i + 1]):
				continue
			var a := Vector3(-3.4 + i * 2.267, 0.3, e * 4.0)
			var b := a + Vector3(2.267, 0, 0)
			arcata(a, b, Vector3.BACK * e, 4.1, 5.8)
			neve((a + b) * 0.5 + Vector3(0, 6.10, 0), Vector3(2.2, 0.20, 0.80))
			for q in 6:      # ghiaccioli
				var x := a.lerp(b, (q + 0.5) / 6.0) + Vector3(0, 5.8, e * 0.42)
				stoffa.palo(x, x - Vector3(0, r.randf_range(0.3, 1.0), 0), 0.075, 0.005, 4, _v(GHIACCIO * 1.2, 0.1))
		for i in [0, 3]:
			if intere[i]:
				pinnacolo(Vector3(-3.4 + i * 2.267, 6.1, e * 4.0), 0.6, 0.28, 1.8)
	for i in [0, 3]:      # i costoloni attraverso partono solo da una colonna che li regge
		var giu: bool = file[1.0][i]
		var su: bool = file[-1.0][i]
		if giu or su:
			var t := parete(Vector3(-3.4 + i * 2.267, 0.3, 0), Vector3.RIGHT if giu else Vector3.LEFT)
			ghiera(pietra, t, 0.0, 4.4, 4.4, 3.55, 1.05, 0.44, -0.24, 0.24, CONCIO * 1.05, 6, 1.0 if giu and su and i == 0 else 0.30)
	# l'altare e il cristallo
	pietra.t = Transform3D(Basis.IDENTITY, Vector3(0, 0.75, -1.0))
	pietra.cassa(Vector3(2.2, 0.90, 1.35), CONCIO * 1.1, 0.07)
	pietra.t = Transform3D(Basis.IDENTITY, Vector3(0, 1.26, -1.0))
	pietra.cassa(Vector3(2.5, 0.16, 1.6), CONCIO * 1.25, 0.04)
	pietra.t = Transform3D.IDENTITY
	for q: Array in [[0.0, 0.0, 1.9, 0.34], [0.36, 0.12, 1.1, 0.20], [-0.38, -0.05, 1.3, 0.22], [0.1, 0.3, 0.7, 0.16]]:
		var p := Vector3(q[0], 1.3, -1.0 + float(q[1]))
		var pe := Vector3(float(q[0]) * 0.7, 0, float(q[1]) * 0.7)
		var c := Color(0.30, 0.52, 0.62, 0.62)
		cera.palo(p, p + pe * 0.6 + Vector3(0, float(q[2]) * 0.6, 0), float(q[3]) * 0.8, q[3], 6, c)
		cera.palo(p + pe * 0.6 + Vector3(0, float(q[2]) * 0.6, 0), p + pe + Vector3(0, q[2], 0), q[3], 0.01, 6, c)
	for e: float in [-1.0, 1.0]:
		bara_in_piedi(Vector3(e * 1.9, 0.3, -3.25), Vector3.BACK)
	for q: Array in ingombri:
		if q[0] != "c":
			continue
		var c: Vector2 = q[1]
		var ra: float = q[2]
		if absf(c.x) < 3.0 and absf(c.y) < 3.2:      # chi pregava quando e' arrivato il gelo
			orante(Vector3(c.x, 0.3, c.y), atan2(-c.x, -1.0 - c.y))
			neve(Vector3(c.x, 0.33, c.y), Vector3(1.0, 0.10, 1.0), r.randf())
		elif absf(c.y) > 4.6 or absf(c.x) > 4.6:
			for i in (4 if ra > 0.35 else 1):
				var a := r.randf() * TAU
				scheggia(Vector3(c.x + cos(a) * ra * 0.55, 0, c.y + sin(a) * ra * 0.55), r.randf_range(0.8, 1.6) * (1.6 if i == 0 and ra > 0.35 else 1.0), clampf(ra * 0.5, 0.12, 0.34))
	for i in 9:      # neve accumulata negli angoli
		var e := -1.0 if i % 2 == 0 else 1.0
		neve(Vector3(r.randf_range(-3.6, 3.6), 0.06 if i > 4 else -0.24, e * (4.75 if i > 4 else 5.5)), Vector3(r.randf_range(0.9, 2.0), 0.16, r.randf_range(0.5, 0.8)), r.randf_range(-0.1, 0.1))


# ------------------------------------------------------------------ le rovine sparse
func edera(p: Vector3, fu: Vector3, alta: float, larga: float) -> void:
	var la := Vector3.UP.cross(fu)
	for i in 26:
		var y := r.randf() * alta
		var o := p + la * r.randf_range(-larga, larga) * (1.0 - 0.6 * y / alta) + Vector3(0, y, 0) + fu * r.randf_range(0.03, 0.10)
		var s := r.randf_range(0.10, 0.19)
		stoffa.faccia(PackedVector3Array([o - la * s, o - Vector3(0, s, 0) + fu * 0.06, o + la * s, o + Vector3(0, s * 0.8, 0)]), o - fu, Vector3.UP, _v(Color(0.052, 0.078, 0.040), 0.25))


func pila(p: Vector3, lato: float, alta: float, base := true) -> void:
	if base:
		muri.t = Transform3D(Basis.IDENTITY, p + Vector3(0, 0.15, 0))
		muri.cassa(Vector3(lato * 1.32, 0.34, lato * 1.32), _v(CONCIO * 0.85, 0.06), 0.06)
	var y := 0.30
	while y < alta - 0.1:
		var h := minf(r.randf_range(0.38, 0.52), alta - y)
		muri.t = Transform3D(Basis(Vector3.UP, r.randf_range(-0.05, 0.05)), p + Vector3(r.randf_range(-0.02, 0.02), y + h * 0.5, r.randf_range(-0.02, 0.02)))
		muri.cassa(Vector3(lato, h - 0.025, lato), _umido(y), 0.035, 0.02)
		y += h
	muri.t = Transform3D.IDENTITY


func _arco_in_rovina() -> void:
	pila(Vector3(-1.9, 0, 0), 0.95, 3.6)
	pila(Vector3(1.9, 0, 0), 0.95, r.randf_range(2.3, 3.2))
	pietra.t = Transform3D(Basis.IDENTITY, Vector3(-1.9, 3.68, 0))
	pietra.cassa(Vector3(1.22, 0.20, 1.15), CONCIO * 1.12, 0.05)
	pietra.t = Transform3D.IDENTITY
	var t := parete(Vector3.ZERO, Vector3.BACK)
	ghiera(pietra, t, 0.0, 3.78, 3.78, 1.44, 1.45, 0.30, -0.34, 0.34, CONCIO * 1.14, 5, 0.55)
	ghiera(muri, t, 0.0, 3.78, 3.78, 1.74, 1.45, 0.34, -0.42, 0.42, CONCIO, 5, 0.45)
	pinnacolo(Vector3(-2.12, 3.8, 0), 1.2, 0.24, 1.6)
	doccione(Vector3(-2.35, 3.3, 0), -PI / 2, 1.3)
	edera(Vector3(-1.9, 0.4, 0.48), Vector3.BACK, 2.9, 0.42)
	macerie(Vector3(1.0, 0, 0.9), 0.9, 6)
	macerie(Vector3(-1.9, 0, -1.1), 0.7, 3)
	candele(Vector3(-1.15, 0, 0.75), 6, 0.24)


func _campanile_crollato() -> void:
	for e: float in [-1.0, 1.0]:
		pila(Vector3(e * 1.35, 0, 0), 0.62, 3.2)
		pietra.t = Transform3D(Basis.IDENTITY, Vector3(e * 1.35, 3.27, 0))
		pietra.cassa(Vector3(0.86, 0.18, 0.80), CONCIO * 1.12, 0.04)
		pietra.t = Transform3D.IDENTITY
	ghiera(pietra, parete(Vector3.ZERO, Vector3.BACK), 0.0, 3.36, 3.36, 1.02, 1.5, 0.40, -0.26, 0.26, CONCIO * 1.12, 4, 0.62)
	pinnacolo(Vector3(-1.45, 3.36, 0), 0.9, 0.20, 1.5)
	legno.palo(Vector3(-1.45, 3.20, 0), Vector3(1.45, 3.05, 0), 0.13, 0.12, 6, LEGNO)
	var br := Color(0.150, 0.118, 0.066)
	var g := Transform3D(Basis(Vector3.BACK, 0.20) * Basis(Vector3.RIGHT, 0.10), Vector3(0, 3.05, 0))
	ferro.t = g
	ferro.palo(Vector3(0, 0, 0), Vector3(0, -0.22, 0), 0.07, 0.09, 6, FERRO * 1.5)
	for q: Array in [[-0.18, -0.36, 0.18, 0.36], [-0.36, -0.82, 0.36, 0.46], [-0.82, -1.10, 0.46, 0.66], [-1.10, -1.20, 0.70, 0.70]]:      # la campana, col bordo
		ferro.palo(Vector3(0, q[0], 0), Vector3(0, q[1], 0), q[2], q[3], 10, br)
	ferro.palo(Vector3(0, -1.15, 0), Vector3(0.05, -1.45, 0), 0.05, 0.11, 6, FERRO * 1.4)
	ferro.t = Transform3D.IDENTITY
	vetri.t = g
	vetri.palo(Vector3(0.10, -0.62, 0.44), Vector3(0.16, -1.18, 0.70), 0.035, 0.05, 3, SCURO * 0.2)      # la crepa
	vetri.t = Transform3D.IDENTITY
	corvo(Vector3(0.95, 3.14, 0), 0.4)
	legno.palo(Vector3(1.3, 0.12, 1.5), Vector3(3.2, 0.42, 0.7), 0.13, 0.12, 5, LEGNO)
	guglia_caduta(Vector3(-2.3, 0.26, 1.0), 0.5)
	macerie(Vector3(1.9, 0, -0.9), 0.8, 5)
	macerie(Vector3(-1.9, 0, -0.9), 0.7, 3)
	edera(Vector3(1.35, 0.3, 0.32), Vector3.BACK, 2.2, 0.28)
	candele(Vector3(0.55, 0, 0.62), 5, 0.2)


## una cuspide di pietra finita a terra
func guglia_caduta(p: Vector3, giro: float) -> void:
	var d := Basis(Vector3.UP, giro) * Vector3.RIGHT
	pietra.palo(p - d * 0.35, p, 0.28, 0.28, 4, CONCIO)
	pietra.palo(p, p + d * 0.10, 0.36, 0.36, 4, CONCIO * 1.12)
	pietra.palo(p + d * 0.10, p + d * 1.25 - Vector3(0, 0.16, 0), 0.26, 0.02, 4, CONCIO * 1.06)


## rocchi di colonna a fascio, coricati uno dietro l'altro
func rocchi(p: Vector3, d: Vector3, mezza: float, ra: float) -> void:
	var n := maxi(1, roundi(mezza * 2.0 / 0.85))
	var su := Vector3.UP
	var la := d.cross(su)
	for i in n:
		var a := p + d * lerpf(-mezza, mezza, float(i) / n) + la * r.randf_range(-0.05, 0.05)
		var b := a + d * (mezza * 2.0 / n - 0.05)
		var c := _v(CONCIO, 0.12)
		pietra.palo(a, b, ra * 0.86, ra * 0.86, 8, c, CONCIO * 0.8)
		for q in 6:
			var w := (su * sin(TAU * q / 6.0 + 0.5) + la * cos(TAU * q / 6.0 + 0.5)) * ra * 0.82
			if w.y > -ra * 0.5:
				pietra.palo(a + w, b + w, ra * 0.24, ra * 0.24, 4, c * 1.14)


func _colonne_crollate() -> void:
	var sdraiate := 0
	for q: Array in ingombri:
		if q[0] == "b" and float(q[2].x) > 0.9:
			rocchi(Vector3(q[1].x, 0.42, q[1].y), Vector3.RIGHT.rotated(Vector3.UP, r.randf_range(-0.06, 0.06)), float(q[2].x) - 0.12, 0.44)
			sdraiate += 1
	muri.t = Transform3D(Basis.IDENTITY, Vector3(-2.0, 0.17, -1.0))
	muri.cassa(Vector3(1.25, 0.36, 1.25), CONCIO * 0.85, 0.06)
	muri.t = Transform3D.IDENTITY
	colonna(Vector3(-2.0, 0.30, -1.0), r.randf_range(1.8, 2.5), 0.46, false)
	# il capitello rovesciato
	pietra.palo(Vector3(-0.30, 0.46, -1.0), Vector3(0.22, 0.34, -0.9), 0.36, 0.60, 8, CONCIO * 1.15)
	pietra.palo(Vector3(0.22, 0.34, -0.9), Vector3(0.36, 0.31, -0.87), 0.66, 0.66, 4, CONCIO * 1.2)
	edera(Vector3(-2.0, 0.6, -0.62), Vector3.BACK, 1.4, 0.30)
	macerie(Vector3(1.4, 0, 0.0), 0.9, 4)
	candele(Vector3(-1.35, 0, -0.25), 5, 0.2)


func _rovine_di_marmo() -> void:
	var g := r.randf() * TAU
	var d := Vector3(cos(g), 0, sin(g))
	rocchi(Vector3(-d.z * 0.62, 0.30, d.x * 0.62), d, 0.62, 0.32)
	var p := Vector3(d.z * 0.40, 0, -d.x * 0.40)
	match r.randi() % 3:
		0:      # un santo rotto alla vita
			pietra.palo(p, p + Vector3(0, 0.30, 0), 0.42, 0.38, 4, CONCIO * 0.95)
			pietra.palo(p + Vector3(0, 0.28, 0), p + Vector3(0.03, 0.98, 0.02), 0.30, 0.22, 7, CONCIO * 1.25)
			pietra.roccia(p + d * 0.75 + Vector3(0, 0.13, 0), Vector3(0.17, 0.17, 0.15), CONCIO * 1.25)
		1:      # la cuspide
			guglia_caduta(p + Vector3(0, 0.24, 0) - d * 0.35, -g + 0.5)
		2:
			pietra.palo(p, p + Vector3(0, 0.22, 0), 0.46, 0.42, 8, CONCIO * 0.95)
			pietra.palo(p + Vector3(0, 0.2, 0), p + Vector3(0.05, 0.85, 0), 0.27, 0.25, 8, CONCIO * 1.15)
	for i in 4:
		var a := g + r.randf_range(0.4, 5.8)
		var s := r.randf_range(0.11, 0.21)
		pietra.roccia(Vector3(cos(a) * 0.85, s * 0.4, sin(a) * 0.85), Vector3(s, s * 0.7, s), _v(CONCIO, 0.1))


## il fuoco, col calderone appeso al treppiede
func fuoco_da_campo() -> void:
	for i in 9:
		var a := TAU * i / 9.0
		pietra.roccia(Vector3(cos(a) * 0.95, 0.12, sin(a) * 0.95), Vector3(0.28, 0.26, 0.26), _v(CONCIO, 0.15))
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		legno.palo(Vector3(cos(a) * 0.75, 0.10, sin(a) * 0.75), Vector3(-cos(a) * 0.08, 0.55, -sin(a) * 0.08), 0.10, 0.08, 5, LEGNO * 0.45)
	for i in 7:
		var a := TAU * i / 7.0
		var d := Vector3(cos(a), 0, sin(a)) * (0.24 if i > 0 else 0.0)
		cera.palo(d + Vector3(0, 0.22, 0), d * 1.1 + Vector3(0, r.randf_range(0.95, 1.45), 0), 0.21, 0.01, 5, FUOCO)
	for i in 3:
		var a := TAU * i / 3.0 + 0.8
		ferro.palo(Vector3(cos(a) * 0.95, 0, sin(a) * 0.95), Vector3(0, 2.5, 0), 0.045, 0.040, 4, FERRO)
	ferro.palo(Vector3(0, 2.45, 0), Vector3(0, 1.75, 0), 0.02, 0.02, 3, FERRO)
	ferro.palo(Vector3(0, 1.25, 0), Vector3(0, 1.45, 0), 0.24, 0.36, 8, FERRO * 1.3)
	ferro.palo(Vector3(0, 1.45, 0), Vector3(0, 1.75, 0), 0.36, 0.30, 8, FERRO * 1.3)


## roccia a piani: anelli storti uno sull'altro, che si stringono verso la cima
func masso(p: Vector3, rx: float, rz: float, alta: float, col: Color, pende := Vector3.ZERO, stretta := 0.45) -> void:
	var n := 8
	var giri := 4
	var an: Array = []
	var gi := r.randf() * TAU
	for g in giri + 1:
		var f := float(g) / giri
		var k := lerpf(1.0, stretta, pow(f, 1.6))
		var a := PackedVector3Array()
		for i in n:
			var w := gi + TAU * (i + 0.35 * (g % 2)) / n
			var q := r.randf_range(0.84, 1.10)
			a.append(p + pende * f + Vector3(cos(w) * rx * k * q, alta * f + (r.randf_range(-0.10, 0.10) * alta / giri if g > 0 else -0.2), sin(w) * rz * k * q))
		an.append(a)
	for g in giri:
		var den := p + pende * ((g + 0.5) / giri) + Vector3(0, alta * (g + 0.5) / giri, 0)
		for i in n:
			var c := _v(col, 0.10) * lerpf(0.78, 1.08, float(g) / giri)
			c.a = 1.0
			var a0: Vector3 = an[g][i]
			var a1: Vector3 = an[g][(i + 1) % n]
			var b0: Vector3 = an[g + 1][i]
			var b1: Vector3 = an[g + 1][(i + 1) % n]
			muri.faccia(PackedVector3Array([a0, a1, b0]), den, Vector3.RIGHT, c)
			muri.faccia(PackedVector3Array([a1, b1, b0]), den, Vector3.RIGHT, c * 0.96)
	var ce := p + pende + Vector3(0, alta * 1.04, 0)
	for i in n:
		muri.faccia(PackedVector3Array([an[giri][i], an[giri][(i + 1) % n], ce]), p + Vector3(0, alta * 0.5, 0), Vector3.RIGHT, _v(col * 1.14, 0.06))


# ------------------------------------------------------------------ l'ingresso di miniera: la bocca verso z
func _ingresso_di_miniera() -> void:
	var cumuli: Array = []
	for q: Array in ingombri:
		var c: Vector2 = q[1]
		if q[0] == "c" and absf(c.y) < 0.1:
			var h := r.randf_range(4.2, 6.2) - absf(c.x) * 0.10
			masso(Vector3(c.x, 0, -0.15), 1.55, 1.75, h, CONCIO * 0.95, Vector3(-signf(c.x) * 0.3, 0, -0.3), 0.55)
			masso(Vector3(c.x + signf(c.x) * 0.9, 0, 0.75), 0.75, 0.70, h * r.randf_range(0.28, 0.45), CONCIO * 0.88)
		elif q[0] == "c":
			cumuli.append(c)
	masso(Vector3(-1.2, 3.9, -0.6), 2.3, 1.6, 2.5, CONCIO * 0.95, Vector3(0.3, 0, -0.2), 0.6)      # il fronte sopra la bocca
	masso(Vector3(1.5, 3.8, -0.7), 2.1, 1.5, 3.1, CONCIO, Vector3(-0.2, 0, -0.2), 0.5)
	for e: float in [-1.0, 1.0]:
		masso(Vector3(e * 2.55, 0, -0.35), 0.80, 1.1, 4.2, CONCIO * 0.90, Vector3(0, 0, -0.1), 0.8)
	var t := parete(Vector3(0, 0, 0.45), Vector3.BACK)
	vetri.t = t
	vetri.prisma(PackedVector2Array([_p(-1.75, 0), _p(1.75, 0), _p(1.75, 3.0), _p(0, 4.1), _p(-1.75, 3.0)]), -0.9, -0.75, 0.0, SCURO * 0.10)
	vetri.t = Transform3D.IDENTITY
	portale(t, 1.45, 2.0, 1.45, 0.40, 2)      # chi l'ha aperta la credeva una chiesa
	for i in 3:      # i quadri di legno, sempre piu' in fondo
		var z := 1.35 - i * 0.62
		var l := 1.62 - i * 0.13
		for e: float in [-1.0, 1.0]:
			legno.palo(Vector3(e * (l + 0.12), 0, z), Vector3(e * l, 3.15 - i * 0.12, z), 0.18, 0.15, 6, _v(LEGNO, 0.12))
		legno.palo(Vector3(-l - 0.45, 3.22 - i * 0.12, z), Vector3(l + 0.40, 3.30 - i * 0.12 - (0.22 if i == 1 else 0.0), z), 0.18, 0.17, 6, _v(LEGNO, 0.12))
	teschio(Vector3(0, 3.62, 1.45), 0.0, 1.9)
	for i in 6:      # ferri appesi all'architrave, come denti
		ferro.palo(Vector3(-1.2 + i * 0.48, 3.1, 1.42), Vector3(-1.2 + i * 0.48, 3.1 - r.randf_range(0.35, 0.8), 1.42), 0.06, 0.006, 4, FERRO * 1.4)
	lanterna(Vector3(1.62, 2.65, 1.5), Vector3.BACK, 0.45)
	guglia(Vector3(0, 6.3, -0.4), 1.6)
	for i in 11:      # traversine e binari
		legno.t = Transform3D(Basis(Vector3.UP, r.randf_range(-0.06, 0.06)), Vector3(r.randf_range(-0.05, 0.05), 0.07, 0.6 + i * 0.86))
		legno.cassa(Vector3(1.75, 0.10, 0.24), _v(LEGNO * 0.75, 0.16), 0.02, 0.02)
	legno.t = Transform3D.IDENTITY
	for e: float in [-0.6, 0.6]:
		ferro.palo(Vector3(e, 0.17, 0.2), Vector3(e, 0.17, 7.2), 0.05, 0.05, 4, FERRO * 1.9)
		ferro.palo(Vector3(e, 0.17, 7.2), Vector3(e * 1.25, 0.42, 9.4), 0.05, 0.045, 4, FERRO * 1.9)
	for lato: Array in [[Vector3(0, 0.78, 5.8), Vector3(1.15, 0.72, 0.10)], [Vector3(0, 0.78, 4.2), Vector3(1.15, 0.72, 0.10)], [Vector3(-0.56, 0.78, 5.0), Vector3(0.10, 0.72, 1.6)], [Vector3(0.56, 0.78, 5.0), Vector3(0.10, 0.72, 1.6)], [Vector3(0, 0.46, 5.0), Vector3(1.1, 0.10, 1.6)]]:
		ferro.t = Transform3D(Basis.IDENTITY, lato[0])
		ferro.cassa(lato[1], Color(0.105, 0.068, 0.050), 0.02)
	ferro.t = Transform3D.IDENTITY
	for ex: float in [-0.6, 0.6]:
		for z: float in [4.45, 5.55]:
			ferro.palo(Vector3(ex - 0.05, 0.34, z), Vector3(ex + 0.05, 0.34, z), 0.23, 0.23, 9, FERRO * 1.4)
	for i in 9:      # il minerale, e fra il minerale altro
		pietra.roccia(Vector3(r.randf_range(-0.34, 0.34), 1.08, 4.45 + i * 0.13), Vector3(0.24, 0.20, 0.24), _v(CONCIO * 0.8, 0.2))
	teschio(Vector3(0.12, 1.30, 5.35), 0.3, 1.1)
	pietra.palo(Vector3(-0.2, 1.15, 4.9), Vector3(-0.72, 1.35, 5.1), 0.05, 0.04, 4, OSSO)
	for c: Vector2 in cumuli:
		for i in 13:
			var a := r.randf() * TAU
			var d := sqrt(r.randf())
			var s := r.randf_range(0.26, 0.46)
			pietra.roccia(Vector3(c.x + cos(a) * d * 0.95, (1.0 - d) * 0.65 + s * 0.3, c.y + sin(a) * d * 0.95), Vector3(s, s * 0.75, s), _v(CONCIO * 0.85, 0.2))
		stoffa.roccia(Vector3(c.x + 0.2, 0.75, c.y + 0.25), Vector3(0.20, 0.18, 0.18), Color(0.080, 0.135, 0.165))
	for i in 5:      # gli scarponi, in fila: nessuno e' tornato a prenderli
		for e: float in [-0.10, 0.10]:
			var p := Vector3(1.75 + i * 0.55 + e, 0, 2.75 + r.randf_range(-0.05, 0.05))
			legno.palo(p + Vector3(0, 0.02, -0.05), p + Vector3(0, 0.34, -0.06), 0.085, 0.080, 6, LEGNO * 0.45)
			legno.palo(p + Vector3(0, 0.07, -0.05), p + Vector3(0, 0.05, 0.20), 0.080, 0.060, 6, LEGNO * 0.45)
	for i in 3:      # i picconi, appoggiati alla roccia
		var p := Vector3(-3.4 + i * 0.38, 0, 2.2)
		var su := Vector3(-3.3 + i * 0.36, 1.35, 1.75)
		legno.palo(p, su, 0.035, 0.030, 4, LEGNO * 1.2)
		ferro.palo(su, su + Vector3(-0.42, -0.12, 0.05), 0.055, 0.008, 4, FERRO * 2.0)
		ferro.palo(su, su + Vector3(0.42, -0.12, 0.05), 0.055, 0.008, 4, FERRO * 2.0)
	braciere(Vector3(-2.42, 0, 1.95))
	braciere(Vector3(2.42, 0, 1.92))


# ------------------------------------------------------------------ l'accampamento dei banditi
func _accampamento_di_banditi() -> void:
	fuoco_da_campo()
	var tende := 0
	var casse: Array = []
	for q: Array in ingombri:
		var c: Vector2 = q[1]
		var ra: float = q[2] if q[2] is float else 1.0
		var p := Vector3(c.x, 0, c.y)
		var d := c.length()
		if ra > 1.2 and d > 3.0:
			_tenda(p, [TELO, CUOIO, TELO * 0.85, CUOIO * 0.85][tende % 4])
			tende += 1
		elif d > 1.8 and d < 2.75 and ra > 0.5:      # i tronchi attorno al fuoco
			var la := Vector3(-c.y, 0, c.x).normalized()
			legno.palo(p - la * 0.75 + Vector3(0, 0.27, 0), p + la * 0.75 + Vector3(0, 0.27, 0), 0.27, 0.25, 7, _v(LEGNO * 0.8, 0.1), LEGNO * 1.5)
			if r.randf() < 0.5:
				pietra.palo(p + Vector3(0.1, 0.55, 0), p + Vector3(-0.35, 0.57, 0.1), 0.05, 0.04, 4, OSSO)
		elif d > 6.5 and is_equal_approx(ra, 0.3):      # la barricata: pali incrociati, legati col ferro
			var fu := p.normalized()
			var la := Vector3.UP.cross(fu)
			for i in 5:
				var o := p + la * (i - 2) * 0.40
				var e := 1.0 if i % 2 == 0 else -1.0
				legno.palo(o - fu * 0.55 * e, o + fu * 0.75 * e + Vector3(0, r.randf_range(1.5, 1.9), 0), 0.10, 0.012, 5, _v(LEGNO * 1.1, 0.2))
			legno.palo(p - la * 1.05 + Vector3(0, 0.72, 0), p + la * 1.05 + Vector3(0, 0.80, 0), 0.09, 0.08, 5, LEGNO * 0.8)
			if r.randf() < 0.45:
				legno.palo(p, p + Vector3(0, 2.0, 0), 0.07, 0.05, 4, LEGNO)
				teschio(p + Vector3(0, 2.12, 0), atan2(fu.x, fu.z), 1.6, r.randf() < 0.4)
		elif c.y < -3.3 and c.y > -5.2 and c.x > -3.0 and c.x < 0.8 and ra > 0.5:
			casse.append(p)
	for i in casse.size():
		var p: Vector3 = casse[i]
		if i % 3 == 1:      # una bara al posto di una cassa: quello che si ruba ai morti
			bara(Transform3D(Basis(Vector3.UP, r.randf_range(-0.4, 0.4)), p + Vector3(0, 0.02, 0)), 1.3)
			continue
		var g := Basis(Vector3.UP, r.randf_range(-0.4, 0.4))
		legno.t = Transform3D(g, p + Vector3(0, 0.40, 0))
		legno.cassa(Vector3(0.9, 0.80, 0.9), _v(LEGNO, 0.12), 0.03)
		for y: float in [0.08, 0.74]:
			legno.t = Transform3D(g, p + Vector3(0, y, 0))
			legno.cassa(Vector3(0.97, 0.10, 0.97), LEGNO * 1.3)
		legno.t = Transform3D.IDENTITY
	# lo stendardo della banda, e chi l'ha tradita
	legno.palo(Vector3(3.0, 0, -5.9), Vector3(3.0, 3.9, -5.9), 0.09, 0.06, 5, LEGNO)
	_stendardo(Vector3(3.55, 3.55, -5.85), 0.9, 1.7)
	teschio(Vector3(3.0, 4.05, -5.9), 0.0, 2.0, true)
	legno.palo(Vector3(-4.8, 0, 1.3), Vector3(-4.75, 3.2, 1.3), 0.12, 0.09, 5, LEGNO)
	legno.palo(Vector3(-4.85, 3.05, 1.3), Vector3(-3.85, 3.2, 1.3), 0.08, 0.06, 5, LEGNO)
	ferro.palo(Vector3(-3.95, 3.15, 1.3), Vector3(-3.95, 2.55, 1.3), 0.022, 0.022, 3, FERRO)
	stoffa.palo(Vector3(-3.95, 2.6, 1.3), Vector3(-3.95, 2.25, 1.3), 0.10, 0.17, 6, STOFFA * 1.3)
	stoffa.palo(Vector3(-3.95, 2.25, 1.3), Vector3(-3.95, 1.45, 1.3), 0.19, 0.23, 6, STOFFA * 1.2)
	stoffa.palo(Vector3(-3.95, 1.45, 1.3), Vector3(-3.97, 0.80, 1.3), 0.22, 0.09, 6, STOFFA * 1.1)
	corvo(Vector3(-4.45, 3.22, 1.3), 0.6)


# ------------------------------------------------------------------ edicola: una cappella in miniatura
func _edicola() -> void:
	for i in 2:
		pietra.t = Transform3D(Basis.IDENTITY, Vector3(0, 0.11 + i * 0.20, 0))
		pietra.cassa(Vector3(1.5 - i * 0.28, 0.21, 1.4 - i * 0.28), _v(CONCIO * 0.88, 0.05), 0.04)
	pietra.t = Transform3D(Basis.IDENTITY, Vector3(0, 1.05, -0.32))
	pietra.cassa(Vector3(1.02, 1.30, 0.30), CONCIO * 0.95, 0.03)
	for e: float in [-1.0, 1.0]:
		pietra.t = Transform3D(Basis.IDENTITY, Vector3(e * 0.44, 1.05, 0.02))
		pietra.cassa(Vector3(0.17, 1.30, 0.62), _v(CONCIO, 0.05), 0.03)
	pietra.t = Transform3D.IDENTITY
	var t := parete(Vector3(0, 0, 0.30), Vector3.BACK)
	ghiera(pietra, t, 0.0, 1.45, 1.45, 0.36, 1.5, 0.16, -0.30, 0.06, CONCIO * 1.15, 3)
	vetri.t = parete(Vector3(0, 0, -0.16), Vector3.BACK)
	vetri.prisma(PackedVector2Array([_p(-0.36, 0.42), _p(0.36, 0.42), _p(0.36, 1.5), _p(0, 2.0), _p(-0.36, 1.5)]), 0.0, 0.02, 0.0, SCURO * 0.5)
	vetri.t = Transform3D.IDENTITY
	for e: float in [-1.0, 1.0]:      # il tettuccio ripido, a lastre
		for g in 3:
			for i in 2:
				var z0 := -0.52 + i * 0.48
				var x0 := e * lerpf(0.68, 0.0, g / 3.0)
				var x1 := e * lerpf(0.68, 0.0, (g + 1) / 3.0)
				var y0 := lerpf(1.62, 2.72, g / 3.0) + 0.05
				var y1 := lerpf(1.62, 2.72, (g + 1) / 3.0) + 0.02
				tetto.faccia(PackedVector3Array([Vector3(x0, y0, z0), Vector3(x0, y0, z0 + 0.47), Vector3(x1, y1, z0 + 0.47), Vector3(x1, y1, z0)]), Vector3(0, 1.5, z0), Vector3.UP, _v(ARDESIA * 1.2, 0.18))
		pinnacolo(Vector3(e * 0.60, 0.42, 0.34), 1.15, 0.085, 0.62)
	guglia(Vector3(0, 2.68, 0.05), 0.75)
	santo(Vector3(0, 0.42, 0.05), 0.0, 0.62)
	candele(Vector3(-0.32, 0.42, 0.46), 4, 0.13)
	candele(Vector3(0.34, 0.42, 0.48), 4, 0.13)
	if r.randf() < 0.6:
		teschio(Vector3(0.52, 0.30, 0.58), 0.3, 0.8)
	edera(Vector3(-0.50, 0.3, 0.36), Vector3.BACK, 1.1, 0.14)


# ------------------------------------------------------------------ il cerchio di menhir
func _cerchio_di_menhir() -> void:
	var cima: Array = []
	for i in ingombri.size():
		var c: Vector2 = ingombri[i][1]
		var p := Vector3(c.x, 0, c.y)
		var de := -p.normalized()
		var rotto := i == 2
		var h := r.randf_range(2.5, 3.5) if not rotto else 1.1
		var pende := de * r.randf_range(-0.10, 0.30)
		masso(p, 0.46, 0.38, h, CONCIO * 0.92, pende, 0.24 if not rotto else 0.85)
		cima.append(p + pende * 0.62 + Vector3(0, h * 0.62, 0) + de * 0.36 if not rotto else Vector3.INF)
		if rotto:
			masso(p * 1.28 + Vector3(0.5, 0, 0.2), 0.75, 0.34, 0.42, CONCIO * 0.88)
			continue
		var la := Vector3.UP.cross(de)
		var f := p + pende * 0.55 + Vector3(0, h * 0.55, 0) + de * 0.36      # un volto appena abbozzato, rivolto dentro
		for e: float in [-1.0, 1.0]:
			vetri.palo(f + la * e * 0.11 + Vector3(0, 0.12, 0), f + la * e * 0.11 + Vector3(0, 0.12, 0) + de * 0.05, 0.062, 0.050, 5, SCURO * 0.3)
		vetri.palo(f - Vector3(0, 0.16, 0), f - Vector3(0, 0.16, 0) + de * 0.05, 0.075, 0.055, 5, SCURO * 0.3)
		if i % 2 == 0:
			candele(p + de * 0.72, 4, 0.16)
	for i in cima.size():      # le catene, da una pietra all'altra
		var a: Vector3 = cima[i]
		var b: Vector3 = cima[(i + 1) % cima.size()]
		if a == Vector3.INF or b == Vector3.INF or i == 4:
			continue
		var pr := a
		for q in 6:
			var u := (q + 1) / 6.0
			var x := a.lerp(b, u) - Vector3(0, sin(u * PI) * 0.55, 0)
			ferro.palo(pr, x, 0.030, 0.030, 4, FERRO * 1.2)
			pr = x
	# la pietra di mezzo: scavata, scura di quello che ci hanno versato
	pietra.palo(Vector3(0, 0, 0), Vector3(0, 0.26, 0), 1.10, 1.02, 9, CONCIO * 1.05)
	stoffa.palo(Vector3(0, 0.2, 0), Vector3(0, 0.275, 0), 0.52, 0.50, 9, SANGUE)
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		var d := Vector3(cos(a), 0, sin(a))
		var la := Vector3(-d.z, 0, d.x) * 0.05
		stoffa.faccia(PackedVector3Array([d * 0.45 - la + Vector3(0, 0.285, 0), d * 0.45 + la + Vector3(0, 0.285, 0), d * 1.0 + la + Vector3(0, 0.285, 0), d * 1.0 - la + Vector3(0, 0.285, 0)]), Vector3(0, -1, 0), Vector3.RIGHT, SANGUE)
	for i in 7:
		var a := TAU * i / 7.0
		candele(Vector3(cos(a) * 0.78, 0.26, sin(a) * 0.78), 2, 0.06)
	teschio(Vector3(0, 0.34, 0), 0.5, 1.4, true)


# ------------------------------------------------------------------ il rifugio di ghiaccio: la cupola, il cunicolo d'ossa
func _rifugio_di_ghiaccio() -> void:
	const R := 2.42
	const A := 2.05
	vetri.tornito([[R - 0.12, 0.0], [R * 0.93, A * 0.36], [R * 0.72, A * 0.68], [R * 0.40, A * 0.90], [0.05, A * 0.96]].map(func(q: Array) -> Vector2: return Vector2(q[0], q[1])), 14, Color(0.035, 0.048, 0.062))
	var file := 6
	for g in file:
		var f0 := PI * 0.5 * g / file
		var f1 := PI * 0.5 * (g + 1) / file
		var n := maxi(5, roundi(TAU * R * cos(f0) / 0.95))
		for i in n:
			var a0 := TAU * (i + (g % 2) * 0.5) / n + 0.016
			var a1 := TAU * (i + 1 + (g % 2) * 0.5) / n - 0.016
			var am := (a0 + a1) * 0.5
			if g < 2 and absf(angle_difference(am, PI * 0.5)) < 0.28:
				continue
			if g == 3 and i % 5 == 2:      # un blocco caduto: si vede il nero
				continue
			var rr := R + r.randf_range(-0.02, 0.06)
			var y0 := f0 + 0.018
			var y1 := f1 - 0.018
			var c := _v(CONCIO * 1.45, 0.08) * lerpf(0.72, 1.05, float(g) / file)
			c.a = 1.0
			muri.faccia(PackedVector3Array([Vector3(cos(a0) * cos(y0) * rr, sin(y0) * A * rr / R, sin(a0) * cos(y0) * rr), Vector3(cos(a1) * cos(y0) * rr, sin(y0) * A * rr / R, sin(a1) * cos(y0) * rr),
				Vector3(cos(a1) * cos(y1) * rr, sin(y1) * A * rr / R, sin(a1) * cos(y1) * rr), Vector3(cos(a0) * cos(y1) * rr, sin(y1) * A * rr / R, sin(a0) * cos(y1) * rr)]), Vector3.ZERO, Vector3.UP, c)
	# il cunicolo: tre archi di costole, teso di pelli
	for i in 4:
		var z := 2.15 + i * 0.42
		for e: float in [-1.0, 1.0]:
			var a := Vector3(e * 0.86, 0, z)
			var b := Vector3(e * 0.80, 0.85, z)
			var c := Vector3(e * 0.06, 1.62 - i * 0.04, z)
			pietra.palo(a, b, 0.090, 0.075, 5, OSSO)
			pietra.palo(b, c, 0.075, 0.045, 5, OSSO)
			if i < 3:
				var d := Vector3(0, -0.05, 0.42)
				stoffa.faccia(PackedVector3Array([a, a + d + Vector3(0, 0.05, 0), b + d * 0.98, b]), Vector3(0, 0.6, z), Vector3.UP, _v(CUOIO * 1.5, 0.14))
				stoffa.faccia(PackedVector3Array([b, b + d * 0.98, c + d, c]), Vector3(0, 0.3, z), Vector3.UP, _v(CUOIO * 1.7, 0.14))
	vetri.t = parete(Vector3(0, 0, 2.6), Vector3.BACK)
	vetri.prisma(PackedVector2Array([_p(-0.78, 0), _p(0.78, 0), _p(0.74, 0.85), _p(0, 1.5), _p(-0.74, 0.85)]), 0.0, 0.03, 0.0, SCURO * 0.2)
	vetri.t = Transform3D.IDENTITY
	teschio(Vector3(0, 1.78, 3.46), 0.0, 2.0, true)
	# lo spiraglio, con la luce di sempre
	var fu := Vector3(0.9, 0.55, 2.1).normalized()
	var ce := Vector3(0.93, 1.02, 2.02)
	var la := Vector3.UP.cross(fu).normalized() * 0.19
	var su := fu.cross(la).normalized() * 0.19
	cera.faccia(PackedVector3Array([ce - la - su, ce + la - su, ce + la + su, ce - la + su]), Vector3.ZERO, Vector3.UP, Color(0.62, 0.30, 0.10, 0.72))
	# il blocco con dentro qualcuno
	var bt := Transform3D(Basis(Vector3.UP, -0.35), Vector3(-1.85, 0, 2.05))
	stoffa.t = bt.translated_local(Vector3(0, 1.0, 0))
	stoffa.cassa(Vector3(1.15, 2.0, 0.70), GHIACCIO * 1.25, 0.10, 0.04)
	stoffa.t = bt
	var ds := Color(0.040, 0.058, 0.075)
	stoffa.palo(Vector3(0, 0.20, 0.34), Vector3(0, 1.20, 0.34), 0.20, 0.25, 6, ds)
	stoffa.palo(Vector3(0, 1.42, 0.33), Vector3(0, 1.70, 0.33), 0.15, 0.10, 6, ds)
	for e: float in [-1.0, 1.0]:      # con le mani contro il ghiaccio
		stoffa.palo(Vector3(e * 0.22, 1.12, 0.34), Vector3(e * 0.36, 1.48, 0.37), 0.055, 0.045, 4, ds)
	stoffa.t = Transform3D.IDENTITY
	for i in 7:
		var a := r.randf_range(2.6, 6.6)
		neve(Vector3(cos(a) * 2.55, 0.10, sin(a) * 2.55), Vector3(r.randf_range(0.8, 1.5), 0.30, 0.7), -a + PI * 0.5)
	for i in 4:
		var a := -0.6 - i * 0.75
		scheggia(Vector3(cos(a) * 2.75, 0, sin(a) * 2.75), r.randf_range(0.8, 1.7), 0.17)
	for i in 2:      # le lance
		var p := Vector3(1.55 + i * 0.22, 0, 2.75)
		legno.palo(p, p + Vector3(0.05, 1.7, -0.45), 0.030, 0.026, 4, LEGNO * 1.2)
		pietra.palo(p + Vector3(0.05, 1.7, -0.45), p + Vector3(0.06, 2.02, -0.53), 0.055, 0.004, 4, OSSO)
	guglia(Vector3(0, A - 0.05, 0), 0.9)


# ------------------------------------------------------------------ le pietre della natura e l'obelisco
## roccia a strati lungo una linea: banchi che sporgono e rientrano, facce piccole
func dorsale(pt: Array, ra: Array, lati: int, col: Color, banco := 0.42) -> void:
	var an: Array = []
	for g in pt.size():
		var p: Vector3 = pt[g]
		var d := ((pt[mini(g + 1, pt.size() - 1)] as Vector3) - (pt[maxi(g - 1, 0)] as Vector3)).normalized()
		var la := d.cross(Vector3.BACK).normalized()
		var su := la.cross(d).normalized()
		var giro := PackedVector3Array()
		for i in lati:
			var w := TAU * i / lati
			var o := la * cos(w) + su * sin(w)
			var q := p + o * float(ra[g])
			var str := no.get_noise_2d(floorf(q.y / banco) * 37.0, 5.0) * 0.55      # ogni banco ha la sua sporgenza
			var k := 1.0 + str + no.get_noise_3dv(q * 7.0) * 0.5 + r.randf_range(-0.05, 0.05)
			q = p + o * float(ra[g]) * clampf(k, 0.68, 1.35)
			giro.append(q)
		an.append(giro)
	for g in pt.size() - 1:
		var den: Vector3 = (pt[g] + pt[g + 1]) * 0.5
		for i in lati:
			var j := (i + 1) % lati
			var q := (an[g][i] + an[g + 1][j]) * 0.5 as Vector3
			var c := _v(col, 0.09) * (1.0 + clampf(no.get_noise_2d(floorf(q.y / banco) * 53.0, 90.0) * 0.8, -0.22, 0.22)) * lerpf(0.70, 1.06, smoothstep(0.0, 1.6, q.y))
			c.a = 1.0
			muri.faccia(PackedVector3Array([an[g][i], an[g][j], an[g + 1][i]]), den, Vector3.RIGHT, c)
			muri.faccia(PackedVector3Array([an[g][j], an[g + 1][j], an[g + 1][i]]), den, Vector3.RIGHT, c)
	for i in lati:
		muri.faccia(PackedVector3Array([an[-1][i], an[-1][(i + 1) % lati], pt[-1]]), pt[-2], Vector3.RIGHT, _v(col * 1.05, 0.06))


func _arco_di_roccia() -> void:
	var pt: Array = []
	var ra: Array = []
	var n := 46
	for i in n + 1:
		var u := float(i) / n
		var a := PI * (1.0 - u)
		var storto := sin(u * 7.0) * 0.12
		pt.append(Vector3(cos(a) * 2.25 + storto, pow(sin(a), 0.72) * 3.95 - 0.35, sin(u * 5.0) * 0.22))
		ra.append(lerpf(1.12, 0.52, pow(sin(a), 0.8)) + r.randf_range(-0.04, 0.04))
	dorsale(pt, ra, 18, CONCIO * 0.68, 0.30)
	for e: float in [-1.0, 1.0]:
		for i in 5:      # i piedi franati
			var a := r.randf() * TAU
			var h := r.randf_range(0.35, 1.0)
			masso(Vector3(e * 2.4 + cos(a) * 1.0, 0, sin(a) * 0.95), h * 0.55, h * 0.48, h, CONCIO * 0.74, Vector3.ZERO, 0.5)
	macerie(Vector3(-2.3, 0, 0.6), 1.3, 4)
	for i in 7:      # denti di pietra sotto la volta
		var u := lerpf(0.30, 0.70, (i + r.randf() * 0.6) / 7.0)
		var a := PI * (1.0 - u)
		var p := Vector3(cos(a) * 2.2, pow(sin(a), 0.72) * 3.95 - 0.78, sin(u * 5.0) * 0.22)
		pietra.palo(p, p - Vector3(0, r.randf_range(0.25, 0.70), 0), 0.12, 0.008, 5, CONCIO * 0.62)
	gabbia(Vector3(-0.55, 3.45, 0.1), 0.30 + r.randf() * 0.25)
	for x: float in [0.55, 1.05]:      # catene vuote
		ferro.palo(Vector3(x, 3.3, 0.15), Vector3(x + 0.05, 3.3 - r.randf_range(0.7, 1.3), 0.17), 0.030, 0.026, 4, FERRO * 1.1)
	edera(Vector3(2.35, 0, 1.0), Vector3.BACK, 2.6, 0.8)
	teschio(Vector3(-1.05, 0.16, 1.15), 0.4, 1.0)


## una canna a sei lati, a tronchi: ogni giunto e' un filo storto
func canna(p: Vector3, alta: float, ra: float, pende: Vector3, col: Color) -> void:
	var gi := r.randf() * TAU
	var y := -0.15
	var c0 := _v(col, 0.12)
	while y < alta:
		var h := minf(r.randf_range(0.42, 0.85), alta - y + 0.02)
		var giro := PackedVector2Array()
		var k := r.randf_range(0.95, 1.05)
		for i in 6:
			giro.append(Vector2.from_angle(gi + TAU * i / 6.0) * ra * k)
		muri.t = Transform3D(Basis.IDENTITY, p + pende * clampf(y / alta, 0.0, 1.0))
		var c := c0 * r.randf_range(0.90, 1.08) * lerpf(0.66, 1.05, smoothstep(0.0, 1.8, y))
		c.a = 1.0
		muri.prisma(giro, y, y + h - 0.02, 0.0, c)
		y += h
	muri.t = Transform3D.IDENTITY


func _guglia_di_basalto() -> void:
	var col := Color(0.118, 0.112, 0.124)
	var cima := r.randf_range(3.3, 3.9)
	for gx in range(-4, 5):
		for gz in range(-4, 5):
			var p := Vector3(gx * 0.37 + (gz % 2) * 0.185, 0, gz * 0.32)
			var d := p.length()
			if d > 1.12:
				continue
			var h := cima * pow(1.0 - d / 1.45, 1.15) * r.randf_range(0.70, 1.06)
			canna(p, maxf(h, 0.22), 0.205, p * 0.10 + Vector3(0.10, 0, -0.06) * h * 0.3, col)
	for i in 5:      # canne cadute
		var a := r.randf() * TAU
		var p := Vector3(cos(a) * 1.25, 0.15, sin(a) * 1.15)
		var d := Vector3(cos(a + 1.3), r.randf_range(-0.05, 0.15), sin(a + 1.3)) * r.randf_range(0.25, 0.42)
		pietra.palo(p - d, p + d, 0.17, 0.165, 6, _v(col * 0.95, 0.12))
	for g in 2:      # una catena stretta attorno, coi ceppi
		var y := 0.95 + g * 0.42
		var pr := Vector3.INF
		for i in 13:
			var a := TAU * i / 12.0
			var ra := 0.98 - g * 0.10
			var q := Vector3(cos(a) * ra, y + sin(a * 2.0 + g) * 0.09, sin(a) * ra * 0.95)
			if pr != Vector3.INF:
				ferro.palo(pr, q, 0.036, 0.036, 4, FERRO * 1.25)
			pr = q
	teschio(Vector3(0.05, 1.05, 1.02), 0.0, 1.15, true)
	for e: float in [-1.0, 1.0]:
		candele(Vector3(e * 0.42, 0.0, 1.22), 3, 0.10)


## neve ammucchiata: un dosso basso col bordo irregolare
func cumulo(p: Vector3, ra: float, alta: float) -> void:
	var an: Array = []
	for g in 5:
		var u := g / 4.0
		var giro := PackedVector3Array()
		for i in 16:
			var w := TAU * i / 16.0
			var o := Vector3(cos(w), 0, sin(w))
			var q := 1.0 + no.get_noise_3dv((p + o) * 5.0) * 0.55
			giro.append(p + o * ra * (1.0 - u) * q + Vector3(0, alta * sin(u * PI * 0.5) - 0.04, 0))
		an.append(giro)
	for g in 4:
		for i in 16:
			var j := (i + 1) % 16
			var c := _v(NEVE * 0.80, 0.04) * lerpf(0.72, 1.0, g / 3.0)
			c.a = 1.0
			stoffa.faccia(PackedVector3Array([an[g][i], an[g][j], an[g + 1][j], an[g + 1][i]]) if g < 3 else PackedVector3Array([an[g][i], an[g][j], an[4][0]]), p - Vector3(0, 1, 0), Vector3.UP, c)


## una lama di ghiaccio: sei lati, scheggiata, piu' chiara in alto
func lama(p: Vector3, d: Vector3, ra: float, col: Color) -> void:
	var n := 5
	var pr := p - Vector3(0, 0.12, 0)
	var rp := ra
	var c := _v(col, 0.10)
	for i in n:
		var u := float(i + 1) / n
		var q := p + d * u + Vector3(r.randf_range(-0.03, 0.03), 0, r.randf_range(-0.03, 0.03)) * (1.0 - u)
		var ru := ra * (1.0 - pow(u, 1.7)) * r.randf_range(0.92, 1.05) + 0.004
		var k := c * lerpf(0.62, 1.30, u)
		k.a = 1.0
		stoffa.palo(pr, q, rp, ru, 6, k)
		pr = q
		rp = ru


func _guglie_di_ghiaccio() -> void:
	for i in 9:
		var a := TAU * i / 9.0
		if i % 3 == 0:
			cumulo(Vector3(cos(a) * 0.85, 0, sin(a) * 0.80), 0.55, r.randf_range(0.16, 0.26))
	cumulo(Vector3.ZERO, 1.45, 0.30)
	var gelo := GHIACCIO * 0.72
	for i in 4:      # le grandi, dietro
		var a := PI * (1.05 + 0.30 * i)
		var h := r.randf_range(2.6, 4.2)
		lama(Vector3(cos(a) * 0.48, 0, sin(a) * 0.42 - 0.05), Vector3(cos(a) * h * 0.17, h, sin(a) * h * 0.12), r.randf_range(0.25, 0.34), gelo)
	for i in 17:
		var a := TAU * i / 17.0 + r.randf() * 0.2
		var h := r.randf_range(0.5, 1.7)
		var d := r.randf_range(0.65, 0.95)
		if sin(a) > 0.55 and absf(cos(a)) < 0.75:      # davanti resta basso: si vede chi c'e' dentro
			h *= 0.35
		lama(Vector3(cos(a) * d, 0, sin(a) * d), Vector3(cos(a) * h * 0.30, h, sin(a) * h * 0.30), r.randf_range(0.08, 0.16), gelo * r.randf_range(0.85, 1.25))
	# chi e' rimasto preso: una sagoma scura, le braccia alzate
	var ds := Color(0.036, 0.048, 0.062)
	var f := Vector3(0.02, 0, 0.50)
	stoffa.palo(f, f + Vector3(0, 1.12, -0.03), 0.25, 0.19, 7, ds)
	stoffa.palo(f + Vector3(0, 1.10, -0.03), f + Vector3(0, 1.40, 0), 0.20, 0.08, 7, ds * 1.2)
	teschio(f + Vector3(0, 1.52, 0.04), 0.15, 0.95)
	for e: float in [-1.0, 1.0]:
		stoffa.palo(f + Vector3(e * 0.17, 1.24, 0), f + Vector3(e * 0.36, 1.52, 0.10), 0.062, 0.05, 5, ds * 1.2)
		stoffa.palo(f + Vector3(e * 0.36, 1.52, 0.10), f + Vector3(e * 0.31, 1.92, 0.14), 0.045, 0.035, 5, OSSO * 0.8)
	for i in 6:
		var x := (i - 2.5) * 0.11
		lama(f + Vector3(x, 0, 0.18), Vector3(x * 0.3, r.randf_range(0.45, 0.95), 0.02), 0.075, gelo * 1.05)


## obelisco funebre: tre gradini, il fusto a conci coi cordoni, la nicchia con l'incappucciato, la cuspide a uncini
func _obelisco() -> void:
	var alta: float = [3.0, 3.8, 3.3][r.randi() % 3]
	for g in 3:
		muri.t = Transform3D(Basis.IDENTITY, Vector3(0, 0.09 + g * 0.17, 0))
		muri.cassa(Vector3(1.28 - g * 0.20, 0.18, 1.28 - g * 0.20), _v(CONCIO * (0.80 + g * 0.06), 0.06), 0.03)
	var y := 0.52
	var giu := 0.36
	while y < alta - 0.05:
		var h := minf(r.randf_range(0.24, 0.36), alta - y)
		var u := (y - 0.5) / (alta - 0.5)
		var l := lerpf(giu, 0.23, u)
		muri.t = Transform3D(Basis(Vector3.UP, r.randf_range(-0.025, 0.025)), Vector3(r.randf_range(-0.01, 0.01), y + h * 0.5, 0))
		muri.cassa(Vector3(l * 2.0, h - 0.018, l * 2.0), _umido(y), 0.03, 0.015)
		y += h
	muri.t = Transform3D.IDENTITY
	for ex: float in [-1.0, 1.0]:
		for ez: float in [-1.0, 1.0]:
			pietra.palo(Vector3(ex * giu, 0.5, ez * giu), Vector3(ex * 0.23, alta, ez * 0.23), 0.060, 0.045, 6, CONCIO * 1.12)
			guglia(Vector3(ex * 0.25, alta + 0.05, ez * 0.25), 0.34)
	for yy: float in [1.72, alta]:      # le cornici
		var l := lerpf(giu, 0.23, (yy - 0.5) / (alta - 0.5)) + 0.08
		muri.t = Transform3D(Basis.IDENTITY, Vector3(0, yy, 0))
		muri.cassa(Vector3(l * 2.0, 0.11, l * 2.0), _v(CONCIO * 1.10, 0.05), 0.03)
	muri.t = Transform3D.IDENTITY
	for g in 7:      # la cuspide
		var w0 := 0.23 * (1.0 - g / 7.0)
		var w1 := 0.23 * (1.0 - (g + 1) / 7.0) + 0.006
		pietra.palo(Vector3(0, alta + 0.05 + g * 0.115, 0), Vector3(0, alta + 0.05 + (g + 1) * 0.115, 0), w0 * 1.35, w1 * 1.35, 4, _v(CONCIO * 0.86, 0.08))
		for i in 4:
			var d := Vector3(cos(TAU * i / 4.0), 0, sin(TAU * i / 4.0))
			if g < 6 and g % 2 == 0:
				pietra.palo(Vector3(0, alta + 0.10 + g * 0.115, 0) + d * w0 * 1.25, Vector3(0, alta + 0.20 + g * 0.115, 0) + d * (w0 * 1.25 + 0.10), 0.036, 0.010, 4, CONCIO * 1.1)
	guglia(Vector3(0, alta + 0.78, 0), 0.42)
	# la nicchia
	vetri.t = parete(Vector3(0, 0.62, 0.375), Vector3.BACK)
	vetri.prisma(PackedVector2Array([_p(-0.22, 0), _p(0.22, 0), _p(0.22, 0.62), _p(0, 0.98), _p(-0.22, 0.62)]), 0.0, 0.015, 0.0, SCURO * 0.35)
	vetri.t = Transform3D.IDENTITY
	santo(Vector3(0, 0.40, 0.42), 0.0, 0.52)
	teschio(Vector3(0, 2.02, 0.36), 0.0, 0.85, true)
	for i in 9:      # le righe dei nomi, consumate
		if r.randf() < 0.8:
			var yy := 2.30 + i * 0.085
			if yy < alta - 0.15:
				var l := lerpf(giu, 0.23, (yy - 0.5) / (alta - 0.5))
				pietra.palo(Vector3(-l * r.randf_range(0.35, 0.7), yy, l + 0.004), Vector3(l * r.randf_range(0.35, 0.7), yy, l + 0.004), 0.014, 0.014, 3, SCURO * 0.6)
	candele(Vector3(0.40, 0.18, 0.60), 4, 0.10)
	candele(Vector3(-0.44, 0.18, 0.56), 3, 0.08)
	edera(Vector3(-0.30, 0.45, 0.36), Vector3.BACK, 1.9, 0.22)
	edera(Vector3(0.36, 0.45, 0.0), Vector3.RIGHT, 2.3, 0.28)


# ------------------------------------------------------------------ la torre della Campana dei Condannati: origine al centro, la porta a z = 3.2
## Misure della torre di sempre (campana_build/base.gd): mezzo lato 3,2, la campana sta fra 10,6 e 12,8. La scrive
## campana_nuova_costruisci.gd in scenes/campana/mesh/, vale nel mondo e nella cutscene.
func _torre_della_campana() -> void:
	const L := 3.2
	const PIANO := 9.8      # il pavimento della cella campanaria
	for q: Array in [[Vector3.BACK, 0], [Vector3.FORWARD, 1], [Vector3.RIGHT, 2], [Vector3.LEFT, 3]]:
		var fu: Vector3 = q[0]
		var giro := atan2(fu.x, fu.z)
		var m := L if absf(fu.z) > 0.5 else L - 0.9
		var vano := (func(v: float) -> Array: return [-0.95, 0.95] if v < 3.0 else []) if q[1] == 0 else Callable()
		parato(parete(fu * (L - 0.45), fu), -m, m, 0.9, func(_u: float) -> float: return PIANO, vano, false)
		var t := parete(fu * L, fu)
		if q[1] == 0:
			vetri.t = t
			var nero := PackedVector2Array([_p(-0.95, 0.0), _p(0.95, 0.0)])
			var ar := arco(0.0, 1.9, 0.95, 1.6, 4)
			ar.reverse()
			for x in ar:
				nero.append(_p(x.x, x.y))
			vetri.prisma(nero, -0.4, 0.02, 0.0, Color(0.020, 0.015, 0.025))
			vetri.t = Transform3D.IDENTITY
			portale(t, 0.95, 1.9, 1.6, 0.16)
			rosone(t, 0.0, 6.9, 0.95, 0.10)
			santo(Vector3(-1.95, 0.0, L + 0.34), 0.0, 1.05)
			santo(Vector3(1.95, 0.0, L + 0.34), 0.0, 1.05)
			candele(Vector3(-1.45, 0.0, L + 0.75), 7, 0.24)
			candele(Vector3(1.40, 0.0, L + 0.80), 5, 0.20)
		else:
			finestra(t, 0.0, 5.6, 0.62, 2.7, false)
			_manto(fu * (L + 0.02) + Vector3.UP.cross(fu) * 1.3, fu, 5.2, 1.0)
			_manto(fu * (L + 0.02) - Vector3.UP.cross(fu) * 1.0, fu, 3.4, 1.2)
			_manto(fu * (L + 0.02) + Vector3.UP.cross(fu) * 1.7, fu, 8.4, 0.7)
		# la cella campanaria: due archi a sesto acuto per lato su una colonna, e il muro che li chiude sopra
		for e: float in [-1.0, 1.0]:
			ghiera(pietra, t, e * 1.08, PIANO + 0.1, 12.35, 0.86, 1.5, 0.24, -0.62, 0.04, CONCIO * 1.12, 5)
		pietra.palo(fu * (L - 0.30) + Vector3(0, PIANO, 0), fu * (L - 0.30) + Vector3(0, 12.3, 0), 0.17, 0.15, 8, CONCIO * 1.1)
		_timpano(t, 1.08, 12.35, 1.10, 14.2)
		for i in 5:      # la balaustra
			for e: float in [-1.0, 1.0]:
				var x := Vector3.UP.cross(fu) * (e * 1.08 + (i - 2) * 0.32) + fu * (L - 0.18)
				pietra.palo(x + Vector3(0, PIANO + 0.1, 0), x + Vector3(0, PIANO + 0.72, 0), 0.055, 0.055, 4, CONCIO)
		pietra.t = Transform3D(Basis(Vector3.UP, giro), fu * (L - 0.18) + Vector3(0, PIANO + 0.80, 0))
		pietra.cassa(Vector3(L * 2.0 - 1.4, 0.14, 0.26), CONCIO * 1.1, 0.03)
		pietra.t = Transform3D.IDENTITY
		for i in 5:
			merlo(fu * (L + 0.12) + Vector3.UP.cross(fu) * (i - 2) * 1.08 + Vector3(0, 14.42, 0), giro, 0.70, 0.62, 0.34)
	for y: float in [3.75, PIANO, 14.3]:
		fascia(Vector3.ZERO, L * 2.0, L * 2.0, y)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			pila(Vector3(sx * 3.35, 0, sz * 3.35), 1.55, 3.7)      # contrafforti a gradoni
			pila(Vector3(sx * 3.25, 3.5, sz * 3.25), 1.22, 3.3, false)
			pila(Vector3(sx * 3.10, 6.6, sz * 3.10), 0.98, 3.2, false)
			pila(Vector3(sx * 2.72, PIANO - 0.2, sz * 2.72), 1.02, 4.5, false)      # i quattro pilastri della cella
			pinnacolo(Vector3(sx * 3.62, 6.7, sz * 3.62), 0.75, 0.22, 1.5)
			pinnacolo(Vector3(sx * 3.02, 14.4, sz * 3.02), 1.15, 0.30, 2.1)
			doccione(Vector3(sx * 3.35, 9.95, sz * 3.35), atan2(sx, sz), 1.35)
			if sz < 0.0:
				_manto(Vector3(sx * 3.35, 0.2, sz * 4.14), Vector3.FORWARD, 4.4, 0.7)
				_manto(Vector3(sx * 4.14, 0.2, sz * 3.35), Vector3(sx, 0, 0), 5.2, 0.7)
	_solaio(Vector3(0, PIANO + 0.05, 0), L - 0.7, L - 0.7, false)
	legno.palo(Vector3(-2.7, 13.05, 0), Vector3(2.7, 13.05, 0), 0.20, 0.20, 6, LEGNO)      # la trave della campana
	_guglia_di_scandole(Vector3(0, 14.5, 0), 2.75, 5.9)
	for q: Array in [[-1, 1, 1, 1], [1, 1, 1, -1], [1, -1, -1, -1], [-1, -1, -1, 1]]:      # il pieno sotto le scandole: dagli spigoli non passa luce
		muri.faccia(PackedVector3Array([Vector3(q[0] * 2.7, 14.45, q[1] * 2.7), Vector3(q[2] * 2.7, 14.45, q[3] * 2.7), Vector3(0, 20.25, 0)]), Vector3(0, 15, 0), Vector3.UP, SCURO * 0.4)
	guglia(Vector3(0, 20.2, 0), 1.9)
	for q: Array in [[Vector3.BACK, 0.0], [Vector3.FORWARD, 0.0], [Vector3.RIGHT, 0.0], [Vector3.LEFT, 0.0]]:      # abbaini ciechi sulla guglia
		var fu: Vector3 = q[0]
		_guglia_di_scandole(fu * 2.05 + Vector3(0, 15.6, 0), 0.52, 1.5)
		pila(fu * 2.05 + Vector3(0, 14.6, 0), 0.80, 1.1, false)
		guglia(fu * 2.05 + Vector3(0, 17.0, 0), 0.7)
	corvo(Vector3(1.2, PIANO + 0.90, L - 0.18), 0.4)
	corvo(Vector3(-L + 0.18, PIANO + 0.90, -1.3), -1.4)
	macerie(Vector3(4.6, 0, -2.2), 1.2, 7)
	macerie(Vector3(-4.7, 0, 1.2), 1.0, 5)


## il muro sopra due archi accostati, da sotto l'imposta fino a "alto": strisce verticali tagliate sul profilo dell'arco
func _timpano(t: Transform3D, uc: float, vi: float, a: float, alto: float) -> void:
	var ar := arco(uc, vi, a - 0.06, 1.5, 6)
	muri.t = t
	for e: float in [-1.0, 1.0]:
		for i in ar.size() - 1:
			var p0 := Vector2(ar[i].x * e, ar[i].y)
			var p1 := Vector2(ar[i + 1].x * e, ar[i + 1].y)
			if p0.x > p1.x:
				var z := p0
				p0 = p1
				p1 = z
			if p1.x - p0.x < 0.02:
				continue
			muri.prisma(PackedVector2Array([_p(p0.x, p0.y), _p(p1.x, p1.y), _p(p1.x, alto), _p(p0.x, alto)]), -0.55, -0.02, 0.0, _v(CONCIO, 0.10))
	muri.t = Transform3D.IDENTITY


## edera fitta: piu' strati, larga in basso e a lingue in alto
func _manto(p: Vector3, fu: Vector3, alta: float, larga: float) -> void:
	var la := Vector3.UP.cross(fu)
	for i in 5:
		edera(p + la * r.randf_range(-0.25, 0.25) * larga, fu, alta * [1.0, 0.8, 0.6, 0.45, 0.35][i], larga * [0.45, 0.6, 0.8, 1.0, 1.1][i])
