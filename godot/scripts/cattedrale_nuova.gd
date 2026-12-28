class_name CattedraleNuova
extends DettagliGotici
## LA CATTEDRALE e IL PORTALE DEL CAMPANILE ALTO della grafica nuova. Stesso ingombro (13x20), stesse aperture e stesse
## collisioni della scena di sempre: muri a conci coi bordi rotti, portale strombato a sesto acuto, rosone traforato, torre con
## la guglia a germogli, contrafforti coi pinnacoli, archi spezzati sulla navata. Li salva tetti_fuori_costruisci.gd in
## scenes/oggetti_nuovi/cattedrale/ e scenes/oggetti_nuovi/campanile_alto/, coi pezzi come nodi.
## Su una parete si lavora con u (lungo il muro), v (altezza), out (fuori dal muro): vedi parete().

const CONCIO := Color(0.168, 0.166, 0.178)
const SCURO := Color(0.052, 0.052, 0.062)
const VETRO := Color(0.62, 0.20, 0.070, 0.78)
const VETRO_ROSSO := Color(0.40, 0.040, 0.045, 0.78)
const SPENTO := Color(0.030, 0.034, 0.048)
const VINO := Color(0.135, 0.028, 0.034)

var muri: RefCounted = Forme.new()
var tetto: RefCounted = Forme.new()
var vetri: RefCounted = Forme.new()


static func costruisci(cosa: String, seme: int, aperte: Array = [{}, {}]) -> Dictionary:
	var g := CattedraleNuova.new()
	g.r.seed = seme
	for f: RefCounted in [g.ferro, g.pietra, g.legno, g.cera, g.stoffa, g.muri, g.tetto, g.vetri]:
		(f.rn as RandomNumberGenerator).seed = g.r.randi()
	if cosa == "cattedrale":
		g._cattedrale(aperte)
	else:
		g._campanile_alto()
	var out := {}
	for q: Array in [["Muri", g.muri, 15.0], ["Tetto", g.tetto, 8.0], ["Vetrate", g.vetri, 7.0], ["Ferro", g.ferro, 8.0], ["Sculture", g.pietra, 15.0], ["Legno", g.legno, 9.0], ["Cera", g.cera, 7.0], ["Stoffa", g.stoffa, 7.0]]:
		if (q[1].v as PackedVector3Array).size() > 0:
			out[q[0]] = [q[1], q[2]]
	return out


# ------------------------------------------------------------------ il mestiere
## la terna di una parete: x lungo il muro, y fuori, z in giu'. o = punto a terra, fuori = la normale
static func parete(o: Vector3, fuori: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP.cross(fuori), fuori, Vector3.DOWN), o)


static func _p(u: float, v: float) -> Vector2:
	return Vector2(u, -v)


## i punti di un arco acuto largo 2a, dall'imposta sinistra alla destra; k: quanto e' slanciato (2 = equilatero)
static func arco(uc: float, vi: float, a: float, k: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var fine := acos((k - 1.0) / k)
	for i in n + 1:
		var q := fine * i / n
		out.append(Vector2(uc + (k - 1.0) * a - k * a * cos(q), vi + k * a * sin(q)))
	for i in range(n - 1, -1, -1):
		out.append(Vector2(2.0 * uc - out[i].x, out[i].y))
	return out


## una ghiera di conci fra l'arco e il suo esterno; gli stipiti scendono fino a v0
func ghiera(f: RefCounted, t: Transform3D, uc: float, v0: float, vi: float, a: float, k: float, sp: float, y0: float, y1: float, col: Color, n := 4, intera := 1.0) -> void:
	f.t = t
	var de := arco(uc, vi, a, k, n)
	var fu := arco(uc, vi, a + sp, k, n)
	for i in de.size() - 1:
		if float(i) / (de.size() - 2) > intera:
			break
		f.prisma(PackedVector2Array([_p(de[i].x, de[i].y), _p(de[i + 1].x, de[i + 1].y), _p(fu[i + 1].x, fu[i + 1].y), _p(fu[i].x, fu[i].y)]), y0, y1, 0.0, _v(col, 0.10))
	if vi > v0 + 0.05:
		var pezzi := maxi(1, roundi((vi - v0) / 0.62))
		for e: float in [-1.0, 1.0]:
			for q in pezzi:
				var b0 := lerpf(v0, vi, float(q) / pezzi)
				var b1 := lerpf(v0, vi, float(q + 1) / pezzi) - 0.02
				f.prisma(PackedVector2Array([_p(uc + e * a, b0), _p(uc + e * (a + sp), b0), _p(uc + e * (a + sp), b1), _p(uc + e * a, b1)]), y0, y1, 0.0, _v(col, 0.10))
	f.t = Transform3D.IDENTITY


## una finestra a sesto acuto: fondo nero, due luci con l'occhio in cima, piombi, ghiera e davanzale
func finestra(t: Transform3D, uc: float, v0: float, a: float, alta: float, accesa: bool) -> void:
	var vi := v0 + alta - a * 1.75
	var sag := func(m: float) -> PackedVector2Array:
		var q := PackedVector2Array([_p(uc - m, v0), _p(uc + m, v0)])
		var ar := arco(uc, vi, m, 2.0, 3)
		ar.reverse()
		for x in ar:
			q.append(_p(x.x, x.y))
		return q
	vetri.t = t
	vetri.prisma(sag.call(a), -0.04, 0.030, 0.0, SCURO * 0.6)
	var strati := 4
	for q in strati:      # i vetri a riquadri, non un colore solo: rosso cupo e brace, qualcuno rotto
		for e: float in [-1.0, 1.0]:
			var b0 := lerpf(v0 + 0.07, vi, float(q) / strati)
			var b1 := lerpf(v0 + 0.07, vi, float(q + 1) / strati) - 0.05
			var c := SPENTO
			if accesa and r.randf() > 0.12:
				c = VETRO_ROSSO if r.randf() < 0.42 else VETRO
			vetri.prisma(PackedVector2Array([_p(uc + e * 0.045, b0), _p(uc + e * (a - 0.05), b0), _p(uc + e * (a - 0.05), b1), _p(uc + e * 0.045, b1)]), 0.0, 0.045, 0.0, c)
	var oc := PackedVector2Array()
	for i in 6:
		var an := TAU * i / 6.0 + 0.52
		oc.append(_p(uc + cos(an) * a * 0.42, vi + a * 0.72 + sin(an) * a * 0.42))
	vetri.prisma(oc, 0.0, 0.05, 0.0, VETRO_ROSSO if accesa else SPENTO)
	vetri.t = Transform3D.IDENTITY
	ghiera(pietra, t, uc, v0, vi, a, 2.0, 0.15, -0.05, 0.15, CONCIO * 1.12, 3)
	pietra.t = t
	pietra.prisma(PackedVector2Array([_p(uc - 0.035, v0), _p(uc + 0.035, v0), _p(uc + 0.035, vi + a * 0.35), _p(uc - 0.035, vi + a * 0.35)]), 0.0, 0.10, 0.0, CONCIO * 1.1)
	pietra.prisma(PackedVector2Array([_p(uc - a - 0.24, v0 - 0.17), _p(uc + a + 0.24, v0 - 0.17), _p(uc + a + 0.24, v0), _p(uc - a - 0.24, v0)]), -0.05, 0.26, 0.04, CONCIO * 1.05)
	pietra.t = Transform3D.IDENTITY


## muro a corsi di conci sfalsati attorno a un nucleo scuro. cima(u) = altezza; vano(v) = [u0, u1] da lasciare aperto, o []
func muro(t: Transform3D, u0: float, u1: float, spesso: float, cima: Callable, vano := Callable(), dietro := true) -> void:
	var top := 0.0
	for i in 9:
		top = maxf(top, cima.call(lerpf(u0, u1, i / 8.0)))
	var v := 0.0
	var riga := 0
	while v < top - 0.1:
		var h := 0.52 * r.randf_range(0.86, 1.14)
		var tratti: Array = [[u0, u1]]
		var bu: Array = vano.call(v + h * 0.5) if vano.is_valid() else []
		if not bu.is_empty():
			tratti = [[u0, bu[0]], [bu[1], u1]]
		for tr: Array in tratti:
			var lung: float = tr[1] - tr[0]
			if lung < 0.12:
				continue
			var n := maxi(1, roundi(lung / 0.98))
			var tagli: Array = [tr[0]]
			for i in range(1, n):
				tagli.append(tr[0] + lung * (i + (0.25 if riga % 2 == 0 else -0.22) + r.randf_range(-0.10, 0.10)) / n)
			tagli.append(tr[1])
			for i in n:
				var um: float = (tagli[i] + tagli[i + 1]) * 0.5
				var ci: float = cima.call(um)
				if v + h * 0.6 > ci:
					continue
				var spo := r.randf_range(-0.022, 0.030)
				muri.t = t
				var c := _v(CONCIO, 0.13) * lerpf(0.74, 1.0, smoothstep(0.0, 1.8, v))      # l'umido sale dal basso
				c.a = 1.0
				muri.prisma(PackedVector2Array([_p(tagli[i] + 0.018, v + 0.018), _p(tagli[i + 1] - 0.018, v + 0.018), _p(tagli[i + 1] - 0.018, v + h - 0.018), _p(tagli[i] + 0.018, v + h - 0.018)]), 0.0, spesso * 0.5 + spo, 0.0, c)
				if dietro:
					muri.prisma(PackedVector2Array([_p(tagli[i] + 0.018, v + 0.018), _p(tagli[i + 1] - 0.018, v + 0.018), _p(tagli[i + 1] - 0.018, v + h - 0.018), _p(tagli[i] + 0.018, v + h - 0.018)]), 0.0, -spesso * 0.5 - spo, 0.0, c)
				if v + h < ci - 0.35:      # la malta scura, solo dove sopra c'e' altro muro
					var m := spesso * 0.5 - 0.05
					for e: float in ([-1.0, 1.0] if dietro else [1.0]):
						muri.faccia(PackedVector3Array([Vector3(tagli[i], e * m, -v), Vector3(tagli[i + 1], e * m, -v), Vector3(tagli[i + 1], e * m, -v - h), Vector3(tagli[i], e * m, -v - h)]), Vector3(um, 0, -v), Vector3.RIGHT, SCURO)
		v += h
		riga += 1
	muri.t = Transform3D.IDENTITY


## una torre quadra: quattro pareti, lesene agli spigoli
func torre(ce: Vector3, lx: float, lz: float, cima: Callable) -> void:
	for q: Array in [[Vector3.BACK, lx, lz], [Vector3.FORWARD, lx, lz], [Vector3.RIGHT, lz, lx], [Vector3.LEFT, lz, lx]]:
		var fu: Vector3 = q[0]
		var t := parete(ce + fu * (float(q[2]) * 0.5 - 0.2), fu)
		muro(t, -float(q[1]) * 0.5 + 0.1, float(q[1]) * 0.5 - 0.1, 0.4, cima, Callable(), cima.call(0.0) < 10.0)


## una fascia marcapiano con le mensoline sotto
func fascia(ce: Vector3, lx: float, lz: float, y: float, mensole := true) -> void:
	pietra.t = Transform3D(Basis.IDENTITY, Vector3(ce.x, y, ce.z))
	pietra.cassa(Vector3(lx + 0.34, 0.20, lz + 0.34), _v(CONCIO * 1.06, 0.05), 0.06)
	if mensole:
		for i in 6:
			for e: float in [-1.0, 1.0]:
				var u := lerpf(-0.5, 0.5, (i + 0.5) / 6.0)
				pietra.t = Transform3D(Basis.IDENTITY, Vector3(ce.x + u * lx, y - 0.22, ce.z + e * (lz * 0.5 + 0.06)))
				pietra.cassa(Vector3(0.16, 0.26, 0.20), CONCIO * 0.9)
				pietra.t = Transform3D(Basis.IDENTITY, Vector3(ce.x + e * (lx * 0.5 + 0.06), y - 0.22, ce.z + u * lz))
				pietra.cassa(Vector3(0.20, 0.26, 0.16), CONCIO * 0.9)
	pietra.t = Transform3D.IDENTITY


## la guglia: giri di lastre d'ardesia che si stringono, germogli di pietra sugli spigoli, croce di ferro
func guglia_di_pietra(p: Vector3, lato: float, alta: float) -> void:
	var giri := 11
	for g in giri:
		var w0 := lato * (1.0 - float(g) / giri)
		var w1 := lato * (1.0 - float(g + 1) / giri)
		var y0 := alta * g / giri
		var y1 := alta * (g + 1) / giri + 0.05
		var n := maxi(1, roundi(w0 * 2.0 / 0.48))
		for fu: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]:
			var la := Vector3.UP.cross(fu)
			for i in n:
				var a := lerpf(-1.0, 1.0, float(i) / n)
				var b := lerpf(-1.0, 1.0, float(i + 1) / n) - 0.02
				var sco := r.randf_range(0.03, 0.08)
				tetto.faccia(PackedVector3Array([p + la * a * (w0 + 0.05) + fu * (w0 + sco) + Vector3(0, y0 - 0.06, 0), p + la * b * (w0 + 0.05) + fu * (w0 + sco) + Vector3(0, y0 - 0.06, 0),
					p + la * b * w1 + fu * w1 + Vector3(0, y1, 0), p + la * a * w1 + fu * w1 + Vector3(0, y1, 0)]), p + Vector3(0, y0, 0), Vector3.UP, _v(Color(0.098, 0.092, 0.108), 0.16))
	for ex: float in [-1.0, 1.0]:
		for ez: float in [-1.0, 1.0]:
			for i in 7:
				var u := (i + 0.6) / 7.6
				var q := p + Vector3(ex * lato * (1.0 - u), alta * u, ez * lato * (1.0 - u))
				var d := Vector3(ex, 0.0, ez).normalized()
				pietra.palo(q - d * 0.05, q + d * 0.20 + Vector3(0, 0.10, 0), 0.085, 0.060, 4, CONCIO * 1.05)
				pietra.palo(q + d * 0.20 + Vector3(0, 0.10, 0), q + d * 0.23 + Vector3(0, 0.30, 0), 0.070, 0.010, 4, CONCIO * 1.05)
	guglia(p + Vector3(0, alta - 0.15, 0), 2.1)


## una figura incappucciata, a mani giunte, sul suo piedistallo
func santo(p: Vector3, guarda: float, s := 1.0) -> void:
	var c := _v(CONCIO * 1.55, 0.06)      # piu' chiare del muro: si devono leggere
	pietra.t = Transform3D(Basis(Vector3.UP, guarda).scaled(Vector3.ONE * s), p)
	pietra.prisma(PackedVector2Array([Vector2(-0.30, -0.26), Vector2(0.30, -0.26), Vector2(0.30, 0.26), Vector2(-0.30, 0.26)]), 0.0, 0.55, 0.06, _v(CONCIO * 0.85, 0.05))
	pietra.palo(Vector3(0, 0.52, 0), Vector3(0, 1.42, -0.02), 0.27, 0.17, 7, c)
	pietra.palo(Vector3(0, 1.36, -0.02), Vector3(0, 1.62, 0.0), 0.22, 0.13, 6, c)
	pietra.palo(Vector3(0, 1.56, -0.02), Vector3(0, 1.88, 0.06), 0.150, 0.075, 6, c)      # il cappuccio
	pietra.palo(Vector3(0, 1.68, 0.09), Vector3(0, 1.69, 0.16), 0.075, 0.070, 5, SCURO * 0.6)      # dentro, niente faccia
	for e: float in [-1.0, 1.0]:
		pietra.palo(Vector3(e * 0.19, 1.46, 0.0), Vector3(e * 0.20, 1.16, 0.16), 0.075, 0.075, 5, c)
		pietra.palo(Vector3(e * 0.20, 1.16, 0.16), Vector3(e * 0.02, 1.28, 0.26), 0.070, 0.045, 5, c)
	pietra.t = Transform3D.IDENTITY


## tre archi uno dentro l'altro, colonnine agli stipiti
func portale(t: Transform3D, a: float, vi: float, k: float, fuori: float, ordini := 3) -> void:
	for q in ordini:
		ghiera(pietra, t, 0.0, 0.0, vi, a + q * 0.24, k, 0.27, fuori - 0.5, fuori + 0.10 * q, CONCIO * (0.92 + 0.13 * q), 5)
	for e: float in [-1.0, 1.0]:
		for q in ordini:
			var b := t * Vector3(e * (a + 0.12 + q * 0.24), fuori + 0.10 * q + 0.03, 0.0)
			pietra.palo(b, b + Vector3(0, 0.22, 0), 0.15, 0.11, 6, CONCIO)
			pietra.palo(b + Vector3(0, 0.2, 0), b + Vector3(0, vi - 0.12, 0), 0.075, 0.075, 6, CONCIO * 1.12)
			pietra.palo(b + Vector3(0, vi - 0.16, 0), b + Vector3(0, vi + 0.10, 0), 0.08, 0.17, 6, CONCIO * 1.05)


## il rosone: anello, dodici raggi, petali accesi
func rosone(t: Transform3D, uc: float, vc: float, ra: float, y: float) -> void:
	for i in 16:
		var a0 := TAU * i / 16.0
		var a1 := TAU * (i + 1) / 16.0
		var d0 := Vector2(cos(a0), sin(a0))
		var d1 := Vector2(cos(a1), sin(a1))
		pietra.t = t
		pietra.prisma(PackedVector2Array([_p(uc + d0.x * ra, vc + d0.y * ra), _p(uc + d1.x * ra, vc + d1.y * ra), _p(uc + d1.x * (ra + 0.26), vc + d1.y * (ra + 0.26)), _p(uc + d0.x * (ra + 0.26), vc + d0.y * (ra + 0.26))]), y - 0.3, y + 0.20, 0.0, _v(CONCIO * 1.14, 0.08))
	vetri.t = t
	var fondo := PackedVector2Array()
	for i in 16:
		fondo.append(_p(uc + cos(TAU * i / 16.0) * ra, vc + sin(TAU * i / 16.0) * ra))
	vetri.prisma(fondo, y - 0.1, y + 0.02, 0.0, CONCIO * 0.62)
	for i in 12:
		var am := TAU * (i + 0.5) / 12.0
		var d := Vector2(cos(am), sin(am))
		var s := Vector2(-d.y, d.x)
		# due corone di vetri, con la pietra in mezzo: lance strette dentro, tondi fuori
		for q: Array in [[[Vector2(0.32, -0.055), Vector2(0.56, -0.115), Vector2(0.64, 0.0), Vector2(0.56, 0.115), Vector2(0.32, 0.055)], VETRO_ROSSO],
				[[Vector2(0.72, 0.0), Vector2(0.76, -0.10), Vector2(0.85, -0.135), Vector2(0.94, -0.08), Vector2(0.94, 0.08), Vector2(0.85, 0.135), Vector2(0.76, 0.10)], VETRO if i % 3 == 0 else VETRO_ROSSO]]:
			var pet := PackedVector2Array()
			for w: Vector2 in q[0]:
				var x := (d * w.x + s * w.y) * ra
				pet.append(_p(uc + x.x, vc + x.y))
			vetri.prisma(pet, y, y + 0.05, 0.0, SPENTO if i in [4, 9] else q[1])
	var oc := PackedVector2Array()
	for i in 8:
		oc.append(_p(uc + cos(TAU * i / 8.0) * ra * 0.25, vc + sin(TAU * i / 8.0) * ra * 0.25))
	vetri.prisma(oc, y, y + 0.07, 0.0, VETRO)
	pietra.t = Transform3D.IDENTITY
	vetri.t = Transform3D.IDENTITY
	for i in 12:
		var an := TAU * i / 12.0
		var q0 := t * Vector3(uc + cos(an) * ra * 0.26, y + 0.06, -(vc + sin(an) * ra * 0.26))
		var q1 := t * Vector3(uc + cos(an) * ra * 1.02, y + 0.06, -(vc + sin(an) * ra * 1.02))
		pietra.palo(q0, q1, 0.038, 0.060, 4, CONCIO * 1.15)


# ------------------------------------------------------------------ la cattedrale: x 0..13, z 0..20, la facciata a z = 20
func _cattedrale(aperte: Array) -> void:
	const W := 13.0
	const H := 20.0
	const M := 6.5
	var no := FastNoiseLite.new()
	no.seed = r.randi() % 1000
	no.frequency = 0.22
	# il pavimento
	for z in 19:
		for x in 12:
			if r.randf() < 0.90:
				muri.t = Transform3D(Basis(Vector3.UP, r.randf_range(-0.03, 0.03)) * Basis(Vector3.RIGHT, r.randf_range(-0.012, 0.012)), Vector3(x + 1.0, r.randf_range(0.0, 0.03), z + 1.0))
				var c := _v(CONCIO * 0.62, 0.14)
				muri.cassa(Vector3(0.96, 0.08, 0.96), Color(c.r, c.g, c.b), 0.0, 0.015)
	# i fianchi, rotti in cima; aperti dove passa il transetto
	for lato in 2:
		var x := 0.5 if lato == 0 else W - 0.5
		var fu := Vector3.LEFT if lato == 0 else Vector3.RIGHT
		var t := parete(Vector3(x, 0, 0), fu)
		var se := 1.0 if t.basis.x.z > 0.0 else -1.0
		var gap: Dictionary = aperte[lato]
		var da := 0.9
		for z in range(1, 17):
			if z == 16 or gap.has(z):
				if z - da > 0.4:
					var u0 := minf(se * da, se * z)
					var u1 := maxf(se * da, se * z)
					muro(t, u0, u1, 0.8, func(u: float) -> float: return 6.3 + no.get_noise_2d(u * 5.0, lato * 60.0) * 2.0)
				da = z + 1.0
		if not gap.is_empty():
			var a0: float = gap.keys().min()
			var a1: float = gap.keys().max() + 1.0
			ghiera(pietra, t, se * (a0 + a1) * 0.5, 0.0, 2.7, (a1 - a0) * 0.5, 1.5, 0.42, -0.48, 0.48, CONCIO * 1.08, 5)
		for i in 5:
			var bz := 2.0 + i * 3.1
			if gap.has(int(bz)) or gap.has(int(bz) - 1) or gap.has(int(bz) + 1):
				continue
			for q in 3:      # il contrafforte a gradoni, col pinnacolo in cima
				muri.t = Transform3D(Basis.IDENTITY, Vector3(x + fu.x * (0.62 - q * 0.12), 1.0 + q * 1.7, bz))
				muri.cassa(Vector3(0.86 - q * 0.20, 2.0 if q == 0 else 1.7, 0.74 - q * 0.06), _v(CONCIO, 0.08), 0.10)
			pinnacolo(Vector3(x + fu.x * 0.42, 5.2, bz), 0.95, 0.17, 1.5)
		for i in 4:
			var wz := 3.55 + i * 3.1
			if gap.has(int(wz)) or gap.has(int(wz) - 1) or gap.has(int(wz) + 1):
				continue
			var acc := r.randf() < 0.5
			finestra(t.translated(fu * 0.42), se * wz, 1.5, 0.42, 3.0, acc)
			var ti := parete(Vector3(x, 0, 0) - fu * 0.42, -fu)
			finestra(ti, (1.0 if ti.basis.x.z > 0.0 else -1.0) * wz, 1.5, 0.42, 3.0, acc)
	# l'abside
	var ab := parete(Vector3(0, 0, 0.5), Vector3.BACK)
	muro(ab, 0.1, W - 0.1, 0.8, func(u: float) -> float: return 8.0 - absf(u - M) * 0.42 + no.get_noise_2d(u * 6.0, 200.0) * 1.8)
	for i in 3:
		finestra(ab.translated(Vector3.BACK * 0.42), M + (i - 1) * 2.1, 1.6, 0.58, 4.6 - absf(i - 1) * 0.9, true)
	# l'altare: una bara incatenata, ceri, la croce di ferro
	muri.t = Transform3D(Basis.IDENTITY, Vector3(M, 0.18, 2.3))
	muri.cassa(Vector3(4.2, 0.36, 2.0), CONCIO * 0.8, 0.05)
	muri.t = Transform3D(Basis.IDENTITY, Vector3(M, 0.78, 2.1))
	muri.cassa(Vector3(2.5, 0.84, 0.9), CONCIO * 1.05, 0.06)
	bara(Transform3D(Basis(Vector3.UP, PI / 2 + 0.04), Vector3(M, 1.20, 2.1)), 1.95)
	guglia(Vector3(M, 1.2, 1.25), 2.6)
	for e: float in [-1.0, 1.0]:
		candele(Vector3(M + e * 1.65, 0.36, 2.45), 8, 0.30)
		candele(Vector3(M + e * 1.25, 0.0, 3.6), 5, 0.22)
	# le colonne a fascio e gli archi della navata: il primo intero, gli altri spezzati
	for riga in 4:
		var cz := 4.5 + riga * 3.0
		if cz > H - 6.4:
			break
		var rotte := [riga == 2, riga == 1 or riga == 3]
		for lato in 2:
			var ce := Vector3(3.5 if lato == 0 else W - 3.5, 0, cz)
			var alt := r.randf_range(1.5, 2.7) if rotte[lato] else 4.7
			pietra.palo(ce, ce + Vector3(0, 0.36, 0), 0.60, 0.50, 8, CONCIO * 0.82)
			pietra.palo(ce + Vector3(0, 0.34, 0), ce + Vector3(0, alt, 0), 0.30, 0.28, 8, CONCIO)
			for i in 4:
				var d := Vector3(cos(i * PI / 2 + PI / 4), 0, sin(i * PI / 2 + PI / 4)) * 0.29
				pietra.palo(ce + d + Vector3(0, 0.34, 0), ce + d + Vector3(0, alt - r.randf_range(0.0, 0.35 if rotte[lato] else 0.01), 0), 0.10, 0.10, 5, CONCIO * 1.1)
			if rotte[lato]:
				for i in 3:
					pietra.roccia(ce + Vector3(r.randf_range(-0.8, 0.8), 0.16, r.randf_range(0.7, 1.2)), Vector3(0.36, 0.26, 0.30), CONCIO)
			else:
				pietra.palo(ce + Vector3(0, alt - 0.05, 0), ce + Vector3(0, alt + 0.35, 0), 0.33, 0.58, 8, CONCIO * 1.05)
		if not rotte[0]:
			ghiera(pietra, parete(Vector3(0, 0, cz), Vector3.BACK), M, 5.0, 5.0, 2.78, 1.45, 0.42, -0.24, 0.24, CONCIO * 1.02, 6, 1.0 if not rotte[1] else 0.42)
		if riga == 0:      # dall'arco intero pende un incensiere
			var ch := Vector3(M, 9.0, cz)
			ferro.palo(ch, ch - Vector3(0, 3.6, 0), 0.030, 0.030, 3, FERRO)
			ferro.palo(ch - Vector3(0, 3.6, 0), ch - Vector3(0, 4.1, 0), 0.06, 0.36, 8, FERRO)
			ferro.palo(ch - Vector3(0, 4.1, 0), ch - Vector3(0, 4.4, 0), 0.36, 0.10, 8, FERRO)
	# le due torri della facciata: la destra e' crollata a meta'
	var ts := Vector3(1.55, 0, H - 2.0)
	var td := Vector3(W - 1.55, 0, H - 2.0)
	torre(ts, 2.95, 3.85, func(_u: float) -> float: return 11.8)
	torre(td, 2.95, 3.85, func(u: float) -> float: return 7.9 + no.get_noise_2d(u * 9.0, 400.0) * 3.6)
	for q: Array in [[ts, 4.9], [ts, 8.4], [ts, 11.8], [td, 4.9]]:
		fascia(q[0], 2.95, 3.85, q[1])
	for q: Array in [[ts, 11.9], [td, 5.0]]:
		for ex: float in [-1.0, 1.0]:
			for ez: float in [-1.0, 1.0]:
				if q[0] == ts:
					pinnacolo((q[0] as Vector3) + Vector3(ex * 1.38, q[1], ez * 1.80), 0.85, 0.19, 1.7)
	guglia_di_pietra(ts + Vector3(0, 11.9, 0), 1.42, 6.6)
	for tt: Vector3 in [ts, td]:
		var tf := parete(Vector3(0, 0, H - 0.07), Vector3.BACK)
		finestra(tf, tt.x, 5.6, 0.40, 2.3, tt == ts)
		if tt == ts:
			finestra(tf, tt.x, 9.0, 0.44, 2.3, false)
		santo(Vector3(tt.x, 0.0, H + 0.12), 0.0, 1.45)
		ghiera(pietra, tf, tt.x, 0.0, 2.5, 0.62, 1.7, 0.18, -0.05, 0.34, CONCIO * 1.12, 4)      # la nicchia
		vetri.t = tf
		vetri.prisma(PackedVector2Array([_p(tt.x - 0.62, 0), _p(tt.x + 0.62, 0), _p(tt.x + 0.62, 2.5), _p(tt.x, 3.5), _p(tt.x - 0.62, 2.5)]), 0.0, 0.03, 0.0, SCURO)
		vetri.t = Transform3D.IDENTITY
	for e: float in [-1.0, 1.0]:
		doccione(Vector3(ts.x + e * 1.35, 8.5, H + 0.10), e * 0.5, 1.75)
	doccione(Vector3(td.x + 1.35, 5.0, H + 0.10), 0.5, 1.75)
	doccione(Vector3(ts.x - 1.6, 8.5, H - 3.6), -PI / 2, 1.75)
	corvo(td + Vector3(0.4, 8.6, 1.75), 0.3)
	for i in 14:
		pietra.roccia(td + Vector3(r.randf_range(-1.1, 1.1), 7.2 + r.randf_range(-0.6, 0.5), r.randf_range(-1.5, 1.5)), Vector3(0.45, 0.40, 0.45), _v(CONCIO, 0.15))
	# il corpo della facciata: portale strombato, rosone, frontone ripido
	var fa := parete(Vector3(M, 0, H - 0.5), Vector3.BACK)
	const A := 1.55
	const VI := 2.25
	var frontone := func(u: float) -> float: return 10.4 - absf(u) * 1.22
	muro(fa, -3.5, 3.5, 0.8, frontone, func(v: float) -> Array:
		if v <= VI:
			return [-A - 0.12, A + 0.12]
		var q := pow(1.4 * A, 2.0) - pow(v - VI, 2.0)
		var x := (sqrt(q) - 0.4 * A) if q > 0.0 else 0.0
		return [-x - 0.12, x + 0.12] if x > 0.0 else [])
	portale(fa, A, VI, 1.4, 0.46)
	rosone(fa, 0.0, 6.55, 1.12, 0.42)
	for e: float in [-1.0, 1.0]:      # la cornice del frontone coi germogli
		var q0 := Vector3(M + e * 3.55, 6.15, H - 0.45)
		var q1 := Vector3(M, 10.55, H - 0.45)
		var di := (q1 - q0).normalized()
		pietra.t = Transform3D(Basis(di, Vector3.BACK.cross(di), Vector3.BACK), (q0 + q1) * 0.5)
		pietra.cassa(Vector3(q0.distance_to(q1), 0.30, 1.05), CONCIO * 1.1, 0.05)
		pietra.t = Transform3D.IDENTITY
		for i in 7:
			var q := q0.lerp(q1, (i + 0.5) / 7.0) + Vector3(0, 0.12, 0.30)
			pietra.palo(q, q + Vector3(e * 0.16, 0.24, 0), 0.10, 0.075, 4, CONCIO * 1.1)
			pietra.palo(q + Vector3(e * 0.16, 0.24, 0), q + Vector3(e * 0.10, 0.48, 0), 0.090, 0.012, 4, CONCIO * 1.1)
		finestra(fa.translated(Vector3.BACK * 0.42), e * 2.78, 2.5, 0.34, 2.4, true)
		candele(Vector3(M + e * 2.45, 0.0, H + 0.32), 7, 0.26)
		lanterna(Vector3(M + e * 2.78, 2.25, H - 0.05), Vector3.BACK, 0.45)
	guglia(Vector3(M, 10.6, H - 0.45), 2.0)
	sudario(Vector3(ts.x - 0.75, 8.2, H + 0.16), Vector3(ts.x - 0.45, 8.2, H + 0.16), 2.6, Vector3.BACK)
	_stendardo(Vector3(W - 1.55, 5.0, H + 0.20), 1.0, 2.0)
	for i in 34:      # macerie
		var q := Vector3(r.randf_range(1.4, W - 1.4), 0.10, r.randf_range(3.6, H - 5.0))
		if absf(q.x - 3.5) < 0.9 or absf(q.x - 9.5) < 0.9 or absf(q.x - M) < 1.2:
			continue
		var s := r.randf_range(0.14, 0.36)
		pietra.roccia(q, Vector3(s * 1.1, s * 0.7, s), _v(CONCIO * 0.9, 0.15))


## un drappo color vino, strappato in fondo
func _stendardo(p: Vector3, largo: float, alto: float) -> void:
	var n := 5
	for i in n:
		var a := p + Vector3((float(i) / n - 0.5) * largo, 0, 0)
		var b := p + Vector3((float(i + 1) / n - 0.5) * largo, 0, 0)
		var l := alto * r.randf_range(0.72, 1.0)
		var pi_ := Vector3(0, 0, 0.05 if i % 2 == 0 else 0.0)
		var c := _v(VINO, 0.14)
		for e: float in [-1.0, 1.0]:
			var den := a - Vector3(0, l * 0.5, e)
			stoffa.faccia(PackedVector3Array([a, b, b - Vector3(0, l * 0.85, 0) + pi_, a - Vector3(0, l * 0.8, 0) + pi_]), den, Vector3.UP, c)
			stoffa.faccia(PackedVector3Array([a - Vector3(0, l * 0.8, 0) + pi_, b - Vector3(0, l * 0.85, 0) + pi_, (a + b) * 0.5 - Vector3(0, l, 0) + pi_]), den, Vector3.UP, c)
	ferro.palo(p + Vector3(-largo * 0.62, 0.03, 0), p + Vector3(largo * 0.62, 0.03, 0), 0.04, 0.04, 4, FERRO)


# ------------------------------------------------------------------ il piede del campanile alto: origine al centro, la porta a z = 4.45
func _campanile_alto() -> void:
	const Z := 4.45
	var t := parete(Vector3(0, 0, Z), Vector3.BACK)
	vetri.t = t
	var vano := PackedVector2Array([_p(-0.95, 0.0), _p(0.95, 0.0)])
	var ar := arco(0.0, 2.2, 0.95, 1.6, 4)
	ar.reverse()
	for x in ar:
		vano.append(_p(x.x, x.y))
	vetri.prisma(vano, -0.2, 0.10, 0.0, Color(0.020, 0.015, 0.025))
	vetri.t = Transform3D.IDENTITY
	portale(t, 0.95, 2.2, 1.6, 0.16)
	for e: float in [-1.0, 1.0]:      # la ghimberga sopra il portale
		var q0 := Vector3(e * 2.05, 2.9, Z + 0.2)
		var q1 := Vector3(0, 5.5, Z + 0.2)
		var di := (q1 - q0).normalized()
		pietra.t = Transform3D(Basis(di, Vector3.BACK.cross(di), Vector3.BACK), (q0 + q1) * 0.5)
		pietra.cassa(Vector3(q0.distance_to(q1), 0.24, 0.62), CONCIO * 1.12, 0.04)
		pietra.t = Transform3D.IDENTITY
		for i in 4:
			var q := q0.lerp(q1, (i + 0.5) / 4.0) + Vector3(0, 0.10, 0.12)
			pietra.palo(q, q + Vector3(e * 0.14, 0.20, 0), 0.085, 0.065, 4, CONCIO * 1.1)
			pietra.palo(q + Vector3(e * 0.14, 0.20, 0), q + Vector3(e * 0.08, 0.40, 0), 0.075, 0.010, 4, CONCIO * 1.1)
		pinnacolo(Vector3(e * 2.25, 0.0, Z + 0.18), 3.0, 0.19, 1.5)
		santo(Vector3(e * 3.10, 0.0, Z + 0.22), 0.0, 1.35)
		candele(Vector3(e * 1.85, 0.0, Z + 0.62), 7, 0.24)
		doccione(Vector3(e * 4.15, 8.4, Z - 0.1), e * 0.6, 1.9)
	guglia(Vector3(0, 5.5, Z + 0.2), 1.5)
	bara_in_piedi(Vector3(3.95, 0.0, Z), Vector3.BACK)
