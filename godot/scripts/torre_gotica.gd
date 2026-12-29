class_name TorreGotica
extends ArrediGotici
## La torre della scalata nella grafica nuova: conci veri, cantonali, passerelle di legno vecchio su mensole, e nel muro alto
## fra un giro e l'altro bifore, rosoni, santi in nicchia, gabbie, drappi. La costruisce torre_gotica_costruisci.gd in
## scenes/torre/gotico.scn, coi pezzi come nodi. Regole, scale buone, enigmi e varchi sono quelli di ClimbRules: dove si
## gioca il muro resta calmo.

const V := ClimbSet.V
const PIEDE := -28.0
const CIMA := 440.0          # sopra restano i muri di sempre, per il duello
const FILA := 4.4            # quanto e' alto un concio, in unita' delle figure
const MATERIE := [["muri", 15.0, 1.42], ["pietra", 15.0, 1.42], ["legno", 9.0, 1.55], ["ferro", 8.0, 1.4], ["cera", 7.0, 1.15], ["stoffa", 7.0, 1.6], ["vetri", 7.0, 1.0], ["tetto", 8.0, 1.3]]
const CAMPATE := [22.0, 46.0, 70.0, 94.0, 118.0]

var ru := ClimbRules.new()
var pieni: Array = []        # [facciata, da r, a r, da y, a y]: qui non si mette niente
var luci: Array = []         # le finestre accese [facciata, r, y]


static func punto(u: float, y: float, o: float) -> Transform3D:
	var s := ClimbSet.on_tower(u, y, o)
	return Transform3D(Basis(Vector3.UP, s[1]), (s[0] as Vector3) * V)


## costruisce al suo posto: quello che fa(), nel suo sistema, finisce in t
func posa(t: Transform3D, fa: Callable) -> void:
	var da: Array = []
	for q: Array in MATERIE:
		da.append((get(q[0]).v as PackedVector3Array).size())
	fa.call()
	for k in MATERIE.size():
		var f: RefCounted = get(MATERIE[k][0])
		for i in range(da[k], f.v.size()):
			f.v[i] = t * (f.v[i] as Vector3)
			f.n[i] = (t.basis * (f.n[i] as Vector3)).normalized()
			var g: Vector3 = t.basis * Vector3(f.tg[i * 4], f.tg[i * 4 + 1], f.tg[i * 4 + 2])
			for z in 3:
				f.tg[i * 4 + z] = g[z]


func occupa(u0: float, u1: float, y0: float, y1: float) -> void:
	var u := u0
	while u < u1:      # spezzato sulle facciate
		var turno := floorf(u / ClimbRules.SIDE)
		var fine := minf(u1, (turno + 1.0) * ClimbRules.SIDE)
		pieni.append([posmod(int(turno), 4), u - turno * ClimbRules.SIDE, fine - turno * ClimbRules.SIDE, y0, y1])
		u = fine + 0.001


func libero(fa: int, r0: float, r1: float, y0: float, y1: float) -> bool:
	for q: Array in pieni:
		if q[0] == fa and r1 > float(q[1]) and r0 < float(q[2]) and y1 > float(q[3]) and y0 < float(q[4]):
			return false
	return true


func _segna() -> void:
	for l: Dictionary in ru.ladders:
		var b := ru.ladder_bottom(l)
		occupa(l["u"] - 9.0, l["u"] + 9.0, b - 2.0, b + 66.0)
	for g: Dictionary in ru.gaps:
		if g["kind"] == "scorre":
			occupa(g["a"] - 4.0, g["b"] + 4.0, ru.floor_y(g["f"], g["a"]) - 2.0, ru.floor_y(g["f"], g["b"]) + 36.0)
	for g: Dictionary in ru.puzzles.list:
		var y := ru.floor_y(g["f"], g["u"])
		occupa(g["u"] - 11.0, g["u"] + 11.0, y, y + 40.0)
		match str(g["kind"]):
			"peso":
				var l := ru.good_ladder(g["f"])
				occupa(l["u"] - 32.0, l["u"] + 14.0, y, ru.ladder_top(l) + 40.0)
			"campane":
				for d: float in ClimbPuzzles.BELL_AT:
					occupa(ru.puzzles.spot_u(g, d) - 9.0, ru.puzzles.spot_u(g, d) + 9.0, y - 4.0, y + 38.0)
				occupa(ru.puzzles.spot_u(g, 100.0) - 22.0, ru.puzzles.spot_u(g, 100.0) + 22.0, y - 4.0, y + 36.0)
			"vento":
				var l := ru.good_ladder(g["f"])
				occupa(l["u"] - 46.0, l["u"] + 46.0, y, y + 118.0)
			"buio":
				for d: float in ClimbPuzzles.BRAZIER_AT:
					occupa(ru.puzzles.spot_u(g, d) - 8.0, ru.puzzles.spot_u(g, d) + 8.0, y - 4.0, y + 28.0)
	occupa(ru.floors[ru.top]["a"] - 6.0, ru.floors[ru.top]["b"] + 6.0, 384.0, 440.0)
	var buio: int = ru.puzzles.of("buio")["f"]      # le torce: gli stessi conti di climb_tower.gd (_make_lights)
	for f in ru.floors.size():
		var u := float(ru.floors[f]["a"]) + 34.0
		while u < float(ru.floors[f]["b"]) - 12.0 and f != buio:
			if fposmod(u, ClimbRules.SIDE) < ClimbRules.FACE - 6.0:
				occupa(u - 7.0, u + 7.0, ru.floor_y(f, u) + 18.0, ru.floor_y(f, u) + 40.0)
			u += 78.0
	for q: Array in luci:
		pieni.append([q[0], q[1] - 11.0, q[1] + 11.0, q[2] - 16.0, q[2] + 22.0])


## le quote delle passerelle che passano sopra questo punto della facciata
func quote(fa: int, rr: float) -> Array:
	var out: Array = []
	for f in ru.floors.size():
		for giro in 20:
			var u := (giro * 4 + fa) * ClimbRules.SIDE + rr
			if u >= float(ru.floors[f]["a"]) - 4.0 and u <= float(ru.floors[f]["b"]) + 4.0:
				out.append(ru.floor_y(f, u))
	out.sort()
	return out


static func campanile(finestre: Array) -> TorreGotica:
	var g := TorreGotica.new()
	g.r.seed = 1985
	g.no.seed = 41
	g.no.frequency = 0.5
	for q: Array in MATERIE:
		(g.get(q[0]).rn as RandomNumberGenerator).seed = g.r.randi()
	for p: Vector3 in finestre:      # le finestre accese di sempre, gia' in celle
		var w := p / V
		var fa := 0
		var rr := w.x + 70.0
		if w.x > 75.0:
			fa = 1
			rr = 70.0 - w.z
		elif w.z < -75.0:
			fa = 2
			rr = 70.0 - w.x
		elif w.x < -75.0:
			fa = 3
			rr = w.z + 70.0
		g.luci.append([fa, rr, w.y])
	g._segna()
	g._conci()
	g._passerelle()
	g._edera()
	g._ricchezze()
	return g


# ------------------------------------------------------------------ il muro
func _conci() -> void:
	for fa in 4:
		var b0 := fa * ClimbRules.SIDE
		var y := PIEDE
		var riga := 0
		while y < CIMA - 0.5:
			var h := minf(FILA * r.randf_range(0.88, 1.14), CIMA - y)
			var basso := clampf((-4.0 - y) / 24.0, 0.0, 1.0) * 5.0      # il piede si allarga
			posa(punto(b0 + 70.0, y, basso), func() -> void:
				var sc := SCURO * 1.55
				muri.faccia(PackedVector3Array([Vector3(-72, -0.3, -0.7) * V, Vector3(72, -0.3, -0.7) * V, Vector3(72, h + 0.3, -0.7) * V, Vector3(-72, h + 0.3, -0.7) * V]), Vector3(0, 0, -9), Vector3.RIGHT, sc)
				var x := -70.0 - (5.0 if riga % 2 == 0 else 0.0)
				while x < 70.0:
					var l := r.randf_range(8.5, 13.5)
					var a := maxf(x + 0.22, -69.0)
					var b := minf(x + l - 0.22, 69.0)
					x += l
					if b - a < 1.2:
						continue
					var um := smoothstep(0.30, 0.72, no.get_noise_2d((fa * 156.0 + a) * 0.06, y * 0.028) * 0.5 + 0.5)
					var c := _v(CONCIO.lerp(Color(0.150, 0.152, 0.140), um), 0.13) * lerpf(1.06, 0.74, um)
					c.a = 1.0
					var s := r.randf()
					if s < 0.05:      # ne manca uno
						continue
					if s < 0.16:      # e uno sporge
						muri.t = Transform3D(Basis(Vector3.BACK, r.randf_range(-0.012, 0.012)), Vector3((a + b) * 0.5, h * 0.5, -0.2) * V)
						muri.cassa(Vector3(b - a, h - 0.4, r.randf_range(1.8, 3.4)) * V, c * 1.05, 0.03)
						muri.t = Transform3D.IDENTITY
						continue
					var z := r.randf_range(-0.16, 0.16)
					muri.faccia(PackedVector3Array([Vector3(a, 0.22, z) * V, Vector3(b, 0.22, z) * V, Vector3(b, h - 0.22, z) * V, Vector3(a, h - 0.22, z) * V]), Vector3(0, 0, -9), Vector3.RIGHT, c))
			y += h
			riga += 1
		# il cantonale, a conci lunghi e corti
		y = PIEDE
		riga = 0
		while y < CIMA:
			var lato := (14.5 if riga % 2 == 0 else 9.5) + r.randf_range(-0.8, 0.8) + clampf((-2.0 - y) / 26.0, 0.0, 1.0) * 9.0
			posa(Transform3D(Basis(Vector3.UP, fa * PI * 0.5), Basis(Vector3.UP, fa * PI * 0.5) * Vector3(72.4 - lato * 0.5 + r.randf_range(-0.25, 0.25), y + 2.75, 72.4 - lato * 0.5 + r.randf_range(-0.25, 0.25)) * V), func() -> void:
				pz(muri, Vector3.ZERO, Vector3(lato, 5.3, lato) * V, CONCIO * r.randf_range(0.66, 1.0), Vector3(0, r.randf_range(-0.6, 0.6), 0), 0.055))
			y += 5.5
			riga += 1
		# la cornice in cima e quella al piede: archetti su mensole
		for q: Array in [[CIMA, 4.6], [-3.4, 5.4]]:
			posa(punto(b0 + 70.0, q[0], 0.0), func() -> void:
				for i in 13:
					pz(pietra, Vector3(-72.0 + 12.0 * i, 1.0, 1.4) * V, Vector3(11.8, 2.6, q[1] * 2.0) * V, CONCIO * r.randf_range(1.0, 1.2), Vector3.ZERO, 0.04)
				if q[0] > 0.0:
					for i in 14:
						var x := -65.0 + 10.0 * i
						pz(pietra, Vector3(x, -3.4, 1.4) * V, Vector3(2.6, 6.4, 4.4) * V, CONCIO * 1.1, Vector3.ZERO, 0.03)
						if i < 13:
							qui = Transform3D(Basis.IDENTITY, Vector3(x + 5.0, -8.0, 2.4) * V)
							cordone(pietra, 0.0, 0.0, 3.6 * V, 0.0, 1.0 * V, 5.5 * V, 0.09, CONCIO * 1.12, 3)
							qui = Transform3D.IDENTITY)


# ------------------------------------------------------------------ dove si cammina
func _passerelle() -> void:
	for f in ru.floors.size():
		var fl: Dictionary = ru.floors[f]
		var u := float(fl["a"])
		var n := 0
		while u < float(fl["b"]) - 1.0:
			var l := r.randf_range(4.3, 5.6)
			var m := u + l * 0.5
			var vuoto := not ru.gap_at(f, m).is_empty()
			if not vuoto:
				var y := ru.floor_y(f, m)
				posa(punto(m, y, 5.6), func() -> void:      # un'asse, storta quanto basta
					var c := LEGNO * r.randf_range(1.0, 1.45)
					pz(legno, Vector3(0, -1.35 + r.randf_range(-0.22, 0.12), r.randf_range(-0.2, 0.9)) * V, Vector3(l - 0.45, 2.3, 10.6 + r.randf_range(-0.6, 1.3)) * V, c, Vector3(r.randf_range(-1.2, 1.2), r.randf_range(-1.6, 1.6), 0), 0.03)
					for z: float in [-3.4, 4.0]:      # le travi di sotto
						pz(legno, Vector3(0, -3.6, z) * V, Vector3(l + 1.6, 2.2, 1.9) * V, LEGNO * 0.62)
					for z: float in ([-3.4, 4.0] if n % 2 == 0 else []):
						pa(ferro, Vector3(0, -0.3, z) * V, Vector3(0, 0.02, z) * V, 0.045, 0.030, 4, FERRO * 1.6))
				if n % 5 == 2:      # la mensola di pietra e il puntone
					posa(punto(m, y, 0.0), func() -> void:
						pz(pietra, Vector3(0, -6.6, 1.6) * V, Vector3(4.6, 3.6, 5.0) * V, CONCIO * 1.12, Vector3.ZERO, 0.06)
						pz(pietra, Vector3(0, -9.4, 0.8) * V, Vector3(3.6, 2.6, 3.0) * V, CONCIO * 0.95, Vector3.ZERO, 0.06)
						pa(legno, Vector3(0, -13.0, 0.6) * V, Vector3(0, -4.6, 9.4) * V, 1.05 * V, 0.95 * V, 4, LEGNO * 0.75)
						pz(legno, Vector3(0, -4.9, 5.6) * V, Vector3(2.0, 1.8, 11.0) * V, LEGNO * 0.7))
				if n % 11 == 6 and r.randf() < 0.7:      # sotto pende una catena spezzata, o un drappo d'alghe
					posa(punto(m, y, 9.6), func() -> void:
						var h := r.randf_range(4.0, 8.0)
						for k in int(h / 1.5):
							pz(ferro, Vector3(0, -5.0 - k * 1.5, 0) * V, (Vector3(0.95, 1.7, 0.30) if k % 2 == 0 else Vector3(0.30, 1.7, 0.95)) * V, FERRO * 1.2, Vector3.ZERO, 0.01))
			u += l
			n += 1
	# scale di legno sbiancato: devono staccare dal muro, anche lontano dalle torce
	for l: Dictionary in ru.ladders:
		if str(l.get("gate", "")) in ["peso", "vento", "buio"]:
			continue      # li' la scala manca davvero: montacarichi, appigli e monconi li fa climb_puzzle_view.gd
		var b := ru.ladder_bottom(l)
		var h := ru.ladder_top(l) - b
		var rotta: bool = l["broken"]
		posa(punto(l["u"], b, 2.6), func() -> void:
			for e: float in [-1.0, 1.0]:
				var fine := h + 7.0 if not rotta else h * (0.42 if e < 0.0 else 0.58)
				pa(legno, Vector3(e * 3.6, 0, 0.4) * V, Vector3(e * 3.5, fine, 0) * V, 0.95 * V, 0.80 * V, 5, LEGNO * 2.3)
				if rotta:
					pa(legno, Vector3(e * 3.5, fine, 0) * V, Vector3(e * 3.9, fine + 3.0, 0.4) * V, 0.7 * V, 0.05 * V, 4, LEGNO * 2.5)
					pa(legno, Vector3(e * 3.5, h - 6.0, 0) * V, Vector3(e * 3.6, h + 5.0, 0) * V, 0.3 * V, 0.80 * V, 5, LEGNO * 2.2)
			var k := 0
			var y := 2.4
			while y < h + 4.0:
				if not rotta or (y < h * 0.40 and k % 3 != 1):
					pa(legno, Vector3(-4.3, y, 0.7) * V, Vector3(4.3, y + r.randf_range(-0.3, 0.3), 0.7) * V, 0.78 * V, 0.74 * V, 5, LEGNO * 2.9)
				y += 3.3
				k += 1)


# ------------------------------------------------------------------ il muro alto
func _ricchezze() -> void:
	for q: Array in luci:
		posa(punto(q[0] * ClimbRules.SIDE + float(q[1]), q[2], 0.0), func() -> void: bifora(0.95, 2.9, true))
		pieni.append([q[0], q[1] - 12.0, q[1] + 12.0, q[2] - 18.0, q[2] + 26.0])
	var giro := 0
	for fa in 4:
		for k in CAMPATE.size():
			var rr: float = CAMPATE[k]
			var pi: Array = quote(fa, rr)
			pi.append(CIMA + 2.0)
			for i in pi.size() - 1:
				var y0: float = float(pi[i]) + 40.0
				var y1: float = float(pi[i + 1]) - 15.0
				giro += 1
				if y1 - y0 >= 21.0 and libero(fa, rr - 10.0, rr + 10.0, y0, y1):
					var alto := minf(y1 - y0, 46.0)
					var me := (y0 + y1) * 0.5
					_pezzo(fa, k, rr, me, alto, i)
				elif libero(fa, rr - 7.0, rr + 7.0, float(pi[i]) + 23.0, float(pi[i]) + 34.0) and float(pi[i + 1]) - float(pi[i]) > 40.0:
					posa(punto(fa * ClimbRules.SIDE + rr, float(pi[i]) + 27.0, 0.0), ossario)
			if float(pi[0]) > 26.0 and float(pi[0]) > 52.0 and libero(fa, rr - 10.0, rr + 10.0, -2.0, 24.0) and k % 2 == 0:      # sotto la prima passerella
				posa(punto(fa * ClimbRules.SIDE + rr, minf(float(pi[0]) - 32.0, 26.0) * 0.5 + 6.0, 0.0), func() -> void: bifora(0.75, minf(float(pi[0]) - 30.0, 26.0) * V, false))
	# agli spigoli, sopra ogni passerella, un doccione
	for f in ru.floors.size():
		for t in 20:
			var u := t * ClimbRules.SIDE + ClimbRules.FACE + ClimbRules.CORNER * 0.5
			if u < float(ru.floors[f]["a"]) + 30.0 or u > float(ru.floors[f]["b"]) - 34.0:
				continue
			var y := ru.floor_y(f, u)
			posa(punto(u, y + 30.0, 0.0), func() -> void:
				pz(pietra, Vector3(0, -2.0, 1.0) * V, Vector3(9.0, 4.0, 13.0) * V, CONCIO * 1.1, Vector3.ZERO, 0.08)
				pz(pietra, Vector3(0, -5.0, -0.6) * V, Vector3(6.0, 3.0, 9.0) * V, CONCIO * 0.95, Vector3.ZERO, 0.08)
				doccione(Vector3(0, 0.0, 3.4 * V), 0.0, 1.65))


## una campata del muro alto: al centro i pezzi grandi, ai lati finestre e nicchie, agli estremi ferro e stoffa
func _pezzo(fa: int, k: int, rr: float, me: float, alto: float, i: int) -> void:
	var u := fa * ClimbRules.SIDE + rr
	var h := alto * V
	var quale := (fa + i) % 2
	posa(punto(u, me, 0.0), _campata.bind(k, h, alto, quale))


func _campata(k: int, h: float, alto: float, quale: int) -> void:
	match k:
		2:
			if quale == 0 and alto >= 24.0:
				rosone(CattedraleNuova.parete(Vector3.ZERO, Vector3.BACK), 0.0, 0.0, 1.12, 0.10)
			else:
				nicchia(h, true)
		1, 3:
			if quale == 0:
				nicchia(h, false)
			else:
				bifora(0.85, minf(h, 4.2), false)
		_:
			if (quale + k / 4) % 2 == 0:
				_drappo(minf(h, 4.4))
			elif alto >= 24.0:
				_appeso(minf(h, 4.0))
			else:
				ossario()


## due luci a sesto acuto sotto un arco solo; accesa: vetri a riquadri, qualcuno rotto. Origine al centro
func bifora(a: float, h: float, accesa: bool) -> void:
	var y0 := -h * 0.5
	var vi := h * 0.5 - a * 1.45
	pannello(vetri, 0.0, 0.03, a, y0, vi, a * 1.45, SCURO * 0.40)
	for e: float in [-1.0, 1.0]:
		var x := e * a * 0.50
		for q in 5:
			for s: float in [-1.0, 1.0]:
				if r.randf() < 0.26:
					continue      # il vetro non c'e' piu'
				var b0 := lerpf(y0 + 0.05, vi - 0.10, q / 5.0)
				var b1 := lerpf(y0 + 0.05, vi - 0.10, (q + 1) / 5.0) - 0.04
				var c := (Color(0.40, 0.150, 0.052, 0.82) if r.randf() < 0.58 else Color(0.25, 0.026, 0.028, 0.82)) if accesa else SPENTO * r.randf_range(1.0, 2.0)
				if not accesa:
					c.a = 1.0
				vetri.faccia(PackedVector3Array([Vector3(x + s * a * 0.02, b0, 0.06), Vector3(x + s * a * 0.36, b0, 0.06), Vector3(x + s * a * 0.36, b1, 0.06), Vector3(x + s * a * 0.02, b1, 0.06)]), Vector3(0, 0, -5), Vector3.UP, c)
		cordone(pietra, x, 0.13, a * 0.43, y0, vi - 0.12, a * 0.62, 0.050, CONCIO * 1.25, 3)
	var pt: Array = []
	for i in 9:
		pt.append(Vector3(cos(TAU * i / 8.0) * a * 0.25, vi + a * 0.72 + sin(TAU * i / 8.0) * a * 0.25, 0.13))
	catena(pietra, pt, 0.045, 0.045, 4, CONCIO * 1.25)
	ghiera(pietra, CattedraleNuova.parete(Vector3.ZERO, Vector3.BACK), 0.0, y0, vi, a, 1.55, 0.17, -0.05, 0.24, CONCIO * 1.12, 4)
	pz(pietra, Vector3(0, y0 - 0.10, 0.14), Vector3(a * 2.6, 0.20, 0.46), CONCIO * 1.2, Vector3.ZERO, 0.04)
	for e: float in [-1.0, 1.0]:
		teschio(Vector3(e * (a + 0.10), vi - 0.02, 0.32), 0.0, 0.70)


## la nicchia col santo incappucciato, baldacchino e pinnacoli
func nicchia(h: float, grande: bool) -> void:
	var a := 0.92 if grande else 0.70
	var alt := minf(h, 4.6 if grande else 3.7)
	var y0 := -alt * 0.5 + 0.35
	var vi := y0 + (alt - 0.75) * 0.62
	pannello(pietra, 0.0, 0.02, a, y0, vi, alt * 0.24, SCURO * 0.55)
	ghiera(pietra, CattedraleNuova.parete(Vector3.ZERO, Vector3.BACK), 0.0, y0, vi, a, 1.5, 0.15, -0.05, 0.26, CONCIO * 1.1, 4)
	var da: int = pietra.c.size()
	santo(Vector3(0, y0, 0.24), 0.0, (vi + alt * 0.17 - y0) / 1.88)
	for i in range(da, pietra.c.size()):      # pietra annerita dalla pioggia, non marmo
		var c: Color = pietra.c[i]
		pietra.c[i] = Color(c.r * 0.62, c.g * 0.63, c.b * 0.64)
	tn(pietra, Vector3(0, y0 - 0.58, 0.14), [Vector2(0.06, -0.10), Vector2(0.18, 0.05), Vector2(0.34, 0.30), Vector2(a * 0.86, 0.50), Vector2(a * 0.90, 0.60), Vector2(0.001, 0.61)], 8, CONCIO * 1.15)
	for e: float in [-1.0, 1.0]:      # colonnine coi pinnacoli
		pa(pietra, Vector3(e * (a + 0.26), y0 - 0.05, 0.16), Vector3(e * (a + 0.26), vi + 0.25, 0.16), 0.11, 0.10, 6, CONCIO * 1.2)
		pa(pietra, Vector3(e * (a + 0.26), vi + 0.25, 0.16), Vector3(e * (a + 0.26), vi + 0.95, 0.16), 0.17, 0.01, 4, CONCIO * 1.2)
		pa(pietra, Vector3(e * (a + 0.24), vi + 0.12, 0.24), Vector3(0, vi + alt * 0.40, 0.24), 0.075, 0.06, 4, CONCIO * 1.25)
	pa(pietra, Vector3(0, vi + alt * 0.37, 0.24), Vector3(0, vi + alt * 0.37 + 0.55, 0.24), 0.13, 0.01, 4, CONCIO * 1.25)
	if grande:
		for i in 5:
			cero(Vector3(-0.5 + i * 0.25, y0 + 0.03, 0.62), r.randf_range(0.10, 0.26), r.randf() < 0.55)


## una fila di teschi nel muro, sotto un architrave
func ossario() -> void:
	pz(pietra, Vector3(0, 0.52, 0.10), Vector3(1.55, 0.18, 0.44), CONCIO * 1.2, Vector3.ZERO, 0.04)
	pz(pietra, Vector3(0, -0.34, 0.10), Vector3(1.45, 0.16, 0.44), CONCIO * 1.1, Vector3.ZERO, 0.04)
	pz(vetri, Vector3(0, 0.08, 0.02), Vector3(1.30, 0.72, 0.03), SCURO * 0.4, Vector3.ZERO, 0.001)
	for i in 4:
		if r.randf() < 0.88:
			teschio(Vector3(-0.46 + i * 0.31, -0.05, 0.12), r.randf_range(-0.4, 0.4), 0.95)
	cero(Vector3(0.62, -0.26, 0.20), 0.14, r.randf() < 0.5)


## un drappo lungo, strappato in fondo
func _drappo(h: float) -> void:
	var la := 0.72
	pa(ferro, Vector3(-la - 0.18, h * 0.5, 0.30), Vector3(la + 0.18, h * 0.5, 0.30), 0.045, 0.045, 5, FERRO * 1.5)
	for e: float in [-1.0, 1.0]:
		pa(ferro, Vector3(e * la, h * 0.5, 0), Vector3(e * la, h * 0.5, 0.30), 0.04, 0.04, 4, FERRO * 1.3)
		pa(ferro, Vector3(e * (la + 0.16), h * 0.5, 0.30), Vector3(e * (la + 0.34), h * 0.5, 0.30), 0.075, 0.004, 4, FERRO * 1.5)
	var se := r.randf() * 9.0
	telo(func(u: float, v: float) -> Vector3:
		var orlo := 1.0 - 0.20 * absf(sin(u * 8.0 + se)) - 0.12 * absf(sin(u * 23.0 + se))
		return Vector3((u - 0.5) * la * 2.0 * (1.0 - 0.10 * v), h * 0.5 - v * h * 0.92 * lerpf(1.0, orlo, v), 0.30 + 0.09 * sin(u * 12.0 + se + v * 1.5) * (0.3 + v)), 9, 7, VINO * (0.95 if r.randf() < 0.6 else 0.6), 0.03, 0.10)
	teschio(Vector3(0, h * 0.5 + 0.10, 0.36), 0.0, 1.0, true)


## una gabbia, o un impiccato nel sudario, dal suo braccio di ferro
func _appeso(h: float) -> void:
	pa(ferro, Vector3(0, h * 0.5, 0), Vector3(0, h * 0.5, 1.0), 0.06, 0.05, 4, FERRO * 1.4)
	pa(ferro, Vector3(0, h * 0.5 - 0.65, 0), Vector3(0, h * 0.5, 0.75), 0.045, 0.045, 4, FERRO * 1.3)
	gabbia(Vector3(0, h * 0.5, 0.80), clampf(h - 2.2, 0.35, 1.2))
	teschio(Vector3(0, h * 0.5 - clampf(h - 2.2, 0.35, 1.2) - 0.82, 0.86), r.randf_range(-0.4, 0.4), 0.9)


# ------------------------------------------------------------------ l'edera: si e' presa la torre (scelta dell'utente, 28 dic)
const VERDI := [Color(0.086, 0.122, 0.066), Color(0.106, 0.138, 0.070), Color(0.066, 0.102, 0.060), Color(0.118, 0.126, 0.058), Color(0.108, 0.070, 0.042)]


func _edera() -> void:
	for fa in 4:
		for i in 11:      # dal piede: i ceppi vecchi, che arrivano piu' in alto
			_tralcio(fa, 3.0 + i * 13.4 + r.randf_range(-5.0, 5.0), PIEDE + 2.0, r.randf_range(38.0, 120.0), 1.25)
		for i in 44:      # e dalle fughe, dovunque abbia trovato un po' di terra
			_tralcio(fa, r.randf_range(3.0, 137.0), r.randf_range(20.0, 392.0), r.randf_range(22.0, 70.0), 1.0)
		for e: float in [3.0, 137.0]:      # agli spigoli si fa piu' fitta
			for i in 7:
				_tralcio(fa, e, 10.0 + i * 56.0 + r.randf_range(-16.0, 16.0), r.randf_range(30.0, 62.0), 1.15)
	for f in ru.floors.size():      # sul bordo delle passerelle: ciuffi che pendono
		var u := float(ru.floors[f]["a"]) + 6.0
		while u < float(ru.floors[f]["b"]) - 6.0:
			if r.randf() < 0.42 and ru.gap_at(f, u - 4.0).is_empty() and ru.gap_at(f, u + 4.0).is_empty():
				for k in r.randi_range(2, 4):
					var x := u + r.randf_range(-4.0, 4.0)
					var o := 10.9 + r.randf_range(-0.5, 0.5)
					var y := ru.floor_y(f, x) - 1.0
					var giu := r.randf_range(2.5, 9.5)
					posa(punto(x, y, o), func() -> void:
						pa(legno, Vector3.ZERO, Vector3(0, -giu, 0.3) * V, 0.022, 0.006, 3, LEGNO * 0.6)
						for q in int(giu * 1.5):
							_foglia(Vector3(r.randf_range(-0.8, 0.8), -giu * r.randf(), 0.4) * V, 1.0))
			u += 9.0


func _tralcio(fa: int, rr: float, y0: float, lungo: float, folto: float) -> void:
	var p := Vector2(rr, y0)
	var ang := r.randf_range(-0.5, 0.5)
	var fatto := 0.0
	while fatto < lungo:
		var d := Vector2(sin(ang), cos(ang)) * 3.2
		var n := p + d
		if n.x < 1.0 or n.x > 139.0:
			ang = -ang
			n = p + Vector2(-d.x, d.y)
		if n.y > CIMA - 4.0:
			return
		if not libero(fa, n.x - 1.5, n.x + 1.5, n.y - 1.5, n.y + 1.5):      # scale, fratture, incisioni e finestre accese restano libere
			ang += r.randf_range(0.5, 1.0) * (1.0 if r.randf() < 0.5 else -1.0)
			p.y += 1.0
			fatto += 3.2
			if r.randf() < 0.35:
				return
			continue
		var quanto := 1.0 - fatto / lungo
		var o := 3.1 if n.x < 9.0 or n.x > 131.0 else 0.35
		if n.y < 0.0:
			o += clampf((-4.0 - n.y) / 24.0, 0.0, 1.0) * 5.0
		posa(punto(fa * ClimbRules.SIDE + n.x, n.y, o), func() -> void:
			var indietro := Vector3(p.x - n.x, p.y - n.y, 0.0) * V
			pa(legno, indietro, Vector3.ZERO, 0.022 + 0.055 * quanto, 0.020 + 0.050 * quanto, 3, LEGNO * 0.62)
			var largo := 1.6 + 3.2 * quanto * folto
			for q in int(lerpf(2.5, 7.5, quanto) * folto):
				_foglia(Vector3(r.randf_range(-largo, largo), r.randf_range(-2.2, 2.2), r.randf_range(0.2, 0.9)) * V, r.randf_range(0.8, 1.25)))
		if r.randf() < 0.16 and quanto > 0.35:
			_tralcio(fa, n.x, n.y, lungo * quanto * 0.55, folto * 0.85)
		p = n
		ang = clampf(ang + r.randf_range(-0.45, 0.45), -1.15, 1.15)
		fatto += 3.2


## una foglia d'edera: due falde piegate sulla costa, la punta in giu'
func _foglia(p: Vector3, s: float) -> void:
	var g := 0.170 * s
	var b := Basis.from_euler(Vector3(r.randf_range(-0.55, 0.15), r.randf_range(-0.6, 0.6), r.randf_range(-0.8, 0.8)))
	var c: Color = VERDI[r.randi() % 5 if r.randf() < 0.35 else r.randi() % 3]
	c = _v(c, 0.22) * 1.25
	c.a = 1.0
	for e: float in [-1.0, 1.0]:
		stoffa.faccia(PackedVector3Array([p + b * Vector3(0, g * 0.75, 0.02), p + b * Vector3(e * g, g * 0.10, 0), p + b * Vector3(0, -g * 1.15, 0.03)]), p - Vector3(0, 0, 3), Vector3.UP, c if e > 0.0 else Color(c.r * 0.82, c.g * 0.82, c.b * 0.82))


# ------------------------------------------------------------------ la torcia (scenes/torre/torcia_gotica.tscn): origine sul muro
func torcia() -> void:
	pz(ferro, Vector3(0, -0.30, 0.03), Vector3(0.26, 0.86, 0.06), FERRO * 1.3, Vector3.ZERO, 0.02)
	for y: float in [-0.52, -0.10]:
		pa(ferro, Vector3(0, y, 0.02), Vector3(0, y + 0.05, 0.42 + y * 0.10), 0.040, 0.034, 4, FERRO * 1.5)
		var pt: Array = []
		for i in 9:
			pt.append(Vector3(cos(TAU * i / 8.0) * 0.13, y + 0.05, 0.50 + y * 0.10 + sin(TAU * i / 8.0) * 0.13))
		catena(ferro, pt, 0.030, 0.030, 4, FERRO * 1.5)
	pa(legno, Vector3(0, -0.92, 0.36), Vector3(0, 0.22, 0.58), 0.060, 0.085, 6, LEGNO * 1.1)
	pa(stoffa, Vector3(0, 0.10, 0.555), Vector3(0, 0.42, 0.62), 0.105, 0.145, 7, SCURO * 0.9)
	for i in 5:
		var a := TAU * i / 5.0
		pa(ferro, Vector3(cos(a) * 0.12, 0.16, 0.57 + sin(a) * 0.12), Vector3(cos(a) * 0.19, 0.60, 0.65 + sin(a) * 0.19), 0.020, 0.008, 3, FERRO * 1.6)


func fuoco() -> void:      # attorno all'origine: climb_tower.gd lo allunga coi suoi guizzi
	fiamma(Vector3(0, -0.04, 0), 0.62, 0.20)
	pa(cera, Vector3(0, -0.02, 0), Vector3(0.02, 0.34, 0), 0.12, 0.004, 5, Color(1.0, 0.72, 0.30, 0.45))
