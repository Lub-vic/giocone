extends "res://scripts/fabbrica_inquieta.gd"
## IL SIGNORE: Kilgore com'e' diventato dopo aver pagato troppi debiti. Stessa veste viola, stesso cappuccio a punta,
## stesso mantello rosso e stessi occhi gialli: ma alto, curvo, scarnito, la veste a brandelli e la barba fino in vita.
## Due aspetti nella stessa scena: "Coperto" (il cappuccio e il buio dentro) e "Scoperto" (il volto; il cappuccio e' sulle
## spalle). Lo costruisce signore_costruisci.gd in scenes/personaggi/inquieti/signore.tscn.

const TINTE_SUE := {
	"viola_v": "41355a", "viola_v_s": "17121f", "viola_o": "261f33", "viola_o_s": "0d0a13", "rosso_v": "54262c", "rosso_v_s": "1e0c10",
	"cera": "a89c8c", "cera_s": "463c3a", "barba_v": "a8a49a", "barba_v_s": "4c4a4e", "rughe": "7c7066", "rughe_s": "2c2524",
}


func col_of(k: String) -> String:
	return str(TINTE_SUE[k]) if TINTE_SUE.has(k) else super.col_of(k)


func has_col(k: String) -> bool:
	return TINTE_SUE.has(k) or super.has_col(k)


## una ciocca o uno straccio: striscia piatta che si assottiglia, con la larghezza lungo x
func _ciocca(pts: Array, r: Array, k: String, sq := Vector2(1.0, 0.45)) -> void:
	P_(_tubo(pts, r, Vector3.RIGHT, 6, sq), k)


func _signore(p: Dictionary = {}) -> void:
	rng.seed = 1985
	# ---- la veste: la campana di Kilgore, stirata e piegata in avanti, con l'orlo mangiato
	grp("Corpo", "", Vector3(0, 0.1, 0))
	var orlo: Array = []
	for i in 18:
		orlo.append([-0.07, 0.10, -0.02, 0.12, 0.0, 0.09][i % 6] * rng.randf_range(0.6, 1.0))
	var quote := [[0.13, 0.375, -0.02], [0.24, 0.335, -0.02], [0.42, 0.265, -0.015], [0.72, 0.215, 0.0], [0.98, 0.19, 0.045], [1.14, 0.165, 0.10], [1.23, 0.085, 0.145]]
	P_(_drappo(quote, 26, orlo, 0.11, 3), "viola_v")
	# il sotto, piu scuro, che si vede fra i brandelli
	P_(_drappo([[0.0, 0.33, -0.02], [0.2, 0.3, -0.02], [0.5, 0.22, -0.01]], 18, [], 0.05, 5), "viola_o")
	# strascico: la stoffa in piu' si trascina dietro
	P_(_strascico(), "viola_o")
	# corda in vita, coi capi lunghi
	P_(_drappo([[0.66, 0.222, 0.0], [0.675, 0.24, 0.0], [0.70, 0.238, 0.0], [0.715, 0.218, 0.0]], 26, [], 0.07, 3), "corda")
	_ciocca([Vector3(0.07, 0.69, 0.215), Vector3(0.09, 0.55, 0.26), Vector3(0.085, 0.36, 0.29)], [0.012, 0.011, 0.015], "corda", Vector2.ONE)
	_ciocca([Vector3(0.05, 0.69, 0.22), Vector3(0.04, 0.58, 0.255), Vector3(0.05, 0.47, 0.27)], [0.012, 0.011, 0.014], "corda", Vector2.ONE)
	# il mantello: lo stesso rosso, scolorito, ridotto a strisce
	grp("Mantello", "Corpo", Vector3(0, 1.16, 0.02))
	for i in 7:
		var a := lerpf(-1.25, 1.25, i / 6.0)
		var lungo := [0.42, 0.14, 0.3, 0.06, 0.22, 0.12, 0.5][i] as float
		var ra := 0.21
		var su := Vector3(sin(a) * ra, 1.16, 0.06 - cos(a) * ra * 0.9)
		var me := Vector3(sin(a) * 0.27, 0.75, -0.02 - cos(a) * 0.27)
		var gi := Vector3(sin(a) * 0.36, lungo, -0.03 - cos(a) * 0.40)
		_striscia_piatta([su, su.lerp(me, 0.5) + Vector3(0, 0, -0.03), me, me.lerp(gi, 0.6), gi], [0.075, 0.08, 0.085, 0.075, 0.02], a, "rosso_v")
	# ---- testa
	var hc := Vector3(0.0, 1.365, 0.235)
	grp("Testa", "Corpo", Vector3(0, 1.22, 0.14))
	# collo secco
	P_(_tubo([Vector3(0, 1.17, 0.11), Vector3(0, 1.24, 0.15), Vector3(0, 1.31, 0.2)], [0.075, 0.05, 0.048], Vector3.RIGHT, 8, Vector2.ONE), "cera")
	# la barba si vede anche col cappuccio su: e' il primo indizio
	_barba(hc, str(p.get("volto", "c")))
	# --- coperto
	grp("Coperto", "Testa", Vector3(0, 1.22, 0.14))
	P_(lo([Vector3(0, 1.12, 0.09), Vector3(0.02, 1.36, 0.17), Vector3(0.0, 1.58, 0.13), Vector3(0.1, 1.74, 0.1), Vector3(0.24, 1.75, 0.16), Vector3(0.33, 1.6, 0.22)],
			[0.2, 0.235, 0.17, 0.09, 0.045, 0.0], 5, Vector2(1, 1.0), [], false, 0.3), "viola_v")
	P_(ball(0.16, 12, 7), "nero", Vector3(0, 1.365, 0.315), Vector3(0, 0, 0.08), Vector3(0.95, 0.95, 0.5))
	P_(ball(0.027, 8, 5), "occhi", Vector3(-0.062, 1.39, 0.388), Vector3.ZERO, Vector3(1, 1, 0.5))
	P_(ball(0.017, 8, 5), "occhi", Vector3(0.056, 1.375, 0.39), Vector3.ZERO, Vector3(1.4, 0.7, 0.5))
	# --- scoperto
	grp("Scoperto", "Testa", Vector3(0, 1.22, 0.14))
	hidden.append("Scoperto")
	volto = str(p.get("volto", "c"))
	_volto_storto(hc)
	# il cappuccio caduto: un collare floscio dietro la nuca, con la punta che pende sulla schiena
	P_(_drappo([[1.15, 0.185, 0.07], [1.2, 0.215, 0.075], [1.25, 0.205, 0.065], [1.265, 0.165, 0.075], [1.23, 0.13, 0.09]], 22, [], 0.12, 4), "viola_v")
	_ciocca([Vector3(0.01, 1.25, -0.1), Vector3(0.03, 1.2, -0.2), Vector3(0.05, 1.04, -0.265), Vector3(0.08, 0.9, -0.27), Vector3(0.1, 0.82, -0.25)], [0.13, 0.12, 0.085, 0.045, 0.006], "viola_v", Vector2(1, 0.5))
	# ---- braccia: maniche larghe e cave, dentro solo buio
	for s: float in [-1.0, 1.0]:
		var lato := "sx" if s < 0.0 else "dx"
		var spalla := Vector3(0.155 * s, 1.12, 0.1)
		var gomito := Vector3(0.275 * s, 0.86, 0.09)
		var polso := Vector3(0.27 * s, 0.62, 0.25)
		grp("Braccio_" + lato, "Corpo", spalla)
		var a := (gomito - spalla).normalized()
		P_(_tubo([spalla - a * 0.05, spalla, spalla.lerp(gomito, 0.5), gomito, gomito + a * 0.03], [0.045, 0.082, 0.07, 0.066, 0.03], Vector3.BACK, 10, Vector2.ONE), "viola_v")
		grp("Avambraccio_" + lato, "Braccio_" + lato, gomito)
		var b := (polso - gomito).normalized()
		# manica: si apre a campana e pende strappata
		P_(_manica(gomito - b * 0.03, gomito.lerp(polso, 0.72), 0.062, 0.115, int(s) + 2), "viola_v")
		P_(_tubo([gomito, gomito.lerp(polso, 0.6), polso], [0.032, 0.026, 0.021], Vector3.RIGHT, 8, Vector2.ONE), "nero")
		chi = "signore"
		P_(ball(0.046, 10, 6), "nero", polso + b * 0.02)      # e' Kilgore: le sue mani non si vedono mai, solo buio
		if s < 0.0:      # il Cronotone, stretto al polso ormai troppo magro
			grp("Cronotone", "Avambraccio_sx", polso)
			var q := gomito.lerp(polso, 0.88)
			P_(_tubo([q - b * 0.024, q - b * 0.018, q + b * 0.018, q + b * 0.024], [0.03, 0.037, 0.037, 0.03], Vector3.RIGHT, 12, Vector2.ONE), "metallo")
			P_(ball(0.026, 10, 5), "metallo", q + Vector3(-0.034, 0.012, 0.012), Vector3(0, 0, 0.3), Vector3(0.45, 1, 1))
			P_(ball(0.017, 8, 5), "occhi_freddi", q + Vector3(-0.045, 0.016, 0.013), Vector3(0, 0, 0.3), Vector3(0.4, 1, 1))
	# il peso degli anni: tutto si piega in avanti e un poco di lato
	var piega := func(v: Vector3) -> Vector3:
		var t := clampf((v.y - 0.45) / 0.7, 0.0, 1.5)
		return v + Vector3(0.035 * t, -0.07 * t * t, 0.13 * t * t)
	for q: Array in parts:
		if not str(q[5]).begins_with("Avambraccio") and q[5] != "Cronotone":
			_cuoci(q, piega)
	var giu := {}
	for g: String in groups:
		var pv: Vector3 = groups[g][1]
		if g.begins_with("Avambraccio") or g == "Cronotone":
			var lato := "dx" if g.ends_with("dx") else "sx"
			if not giu.has(lato):
				giu[lato] = piega.call(groups["Avambraccio_" + lato][1]) - groups["Avambraccio_" + lato][1]
			groups[g][1] = pv + giu[lato]
		else:
			groups[g][1] = piega.call(pv)
	for q: Array in parts:
		if str(q[5]).begins_with("Avambraccio") or q[5] == "Cronotone":
			q[2] = (q[2] as Vector3) + giu["dx" if str(q[5]).ends_with("dx") else "sx"]


var volto := "b"
const TESTA_SUA := [[-0.95, 0.42, 0.34, 0.42], [-0.66, 0.5, 0.78, 0.9], [-0.15, 0.48, 0.98, 1.12], [0.32, 0.3, 0.92, 1.08], [0.66, 0.0, 0.76, 0.98], [0.82, -0.5, 0.6, 0.8], [0.8, -1.0, 0.46, 0.6], [0.62, -1.4, 0.26, 0.3]]


## che cosa c'era sotto il cappuccio: a = solo il buio, b = un volto colato, c = meta' volto e meta' buio
func _volto_storto(hc: Vector3) -> void:
	var R := 0.15
	var storta := Transform3D(Basis.from_euler(Vector3(0.05, 0, -0.16)), hc)
	match volto:
		"a":
			P_(_anelli(TESTA_SUA, R, 7, storta), "nero")
			_occhio_suo(hc + Vector3(-0.062, 0.035, 0.112), 0.0, 0.034)
			_occhio_suo(hc + Vector3(0.058, 0.0, 0.118), 0.0, 0.016)
			_ciocche_capo(hc, [-1.0, 1.0])
		"b":
			P_(_anelli(TESTA_SUA, R, 7, storta), "cera")
			_occhio_suo(hc + Vector3(-0.060, 0.030, 0.108), 0.066, 0.017)
			_occhio_suo(hc + Vector3(0.062, -0.012, 0.108), 0.036, 0.010)
			_fauci(hc + Vector3(0.0, -0.135, 0.108), 0.062, 0.075, 0.22, 7)
			_ciocche_capo(hc, [-1.0, 1.0])
		"c":
			P_(_anelli(TESTA_SUA, R * 0.93, 7, storta), "nero")
			P_(_scheggia(TESTA_SUA, R * 1.06, storta), "cera")
			_occhio_suo(hc + Vector3(-0.066, 0.034, 0.122), 0.056, 0.015)      # quello che gli resta
			_occhio_suo(hc + Vector3(0.056, 0.010, 0.122), 0.0, 0.031)      # quello del debito, nel buio
			_fauci(hc + Vector3(-0.036, -0.128, 0.124), 0.046, 0.05, -0.2, 5)
			_ciocche_capo(hc, [-1.0])
			for i in 6:      # schegge di volto che si staccano
				var q := hc + Vector3(0.05 + 0.028 * (i % 3), 0.15 - 0.055 * i, 0.135 - 0.018 * (i % 3))
				P_(lo([Vector3.ZERO, Vector3(0.004, 0.022 + 0.008 * (i % 2), 0.0)], [0.013 - 0.0012 * i, 0.002], 3, Vector2(1, 0.4), [], true), "cera", q, Vector3(0.2 * i, 0.4, 0.9 * i))


func _occhio_suo(q: Vector3, orbita: float, luce: float) -> void:
	if orbita > 0.0:
		P_(ball(orbita, 7, 5), "nero", q, Vector3(0, q.x * 4.0, 0.3 * signf(q.x)), Vector3(1.0, 1.2, 0.42))
	P_(ball(luce, 7, 5), "occhi", q + Vector3(0, 0, orbita * 0.36 + 0.004), Vector3.ZERO, Vector3(1, 1.1, 0.5))


## bocca aperta e storta, coi denti lunghi e radi
func _fauci(q: Vector3, larga: float, alta: float, giro: float, denti: int) -> void:
	P_(ball(larga, 8, 5), "nero", q, Vector3(0.12, 0, giro), Vector3(1.0, alta / larga, 0.42))
	for i in denti:
		var u := (i + 0.5) / denti * 2.0 - 1.0
		var bordo := alta * sqrt(maxf(1.0 - u * u, 0.0)) * 0.95
		var giu := i % 3 != 1
		var l := alta * (0.42 + 0.22 * ((i * 5) % 3))
		var da := Vector3(u * larga * 0.9, bordo if giu else -bordo, larga * 0.34).rotated(Vector3.BACK, giro)
		P_(lo([Vector3.ZERO, Vector3(0, -l if giu else l, 0.004)], [0.009, 0.001], 3), "denti", q + da, Vector3(0, 0, giro + u * 0.2))


func _ciocche_capo(hc: Vector3, lati: Array) -> void:
	for s: float in lati:
		for i in 5:
			var z := 0.02 - i * 0.04
			var x := (0.128 - i * 0.012) * s
			_ciocca([hc + Vector3(x * 0.8, 0.13 - i * 0.008, z), hc + Vector3(x * 1.2, 0.02, z - 0.012), hc + Vector3(x * 1.3, -0.13 - 0.03 * (i % 2), z), hc + Vector3(x * (1.14 + 0.1 * (i % 2)), -0.32 + 0.06 * (i % 3), z + 0.02)],
					[0.012, 0.026, 0.02, 0.002], "barba_v", Vector2(0.55, 1.0))


## il pezzo di volto rimasto: un guscio a piani col bordo spezzato, che copre solo un lato della testa
func _scheggia(anelli: Array, R: float, xf: Transform3D) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var facce := _anelli(anelli, R, 14, Transform3D.IDENTITY).get_faces()
	for k in range(0, facce.size(), 3):
		var c := (facce[k] + facce[k + 1] + facce[k + 2]) / 3.0
		if c.x > 0.028 * sin(c.y * 46.0) + 0.012 + (0.05 if c.y > 0.12 else 0.0):
			continue
		for j in 3:
			st.add_vertex(xf * facce[k + j])
	return st.commit()


## barba lunga fino in vita, a ciocche di lunghezze diverse, con i baffi
func _barba(hc: Vector3, tipo := "") -> void:
	var mento := hc + Vector3(0, -0.1, 0.085)
	for i in 7:
		var u := (i - 3) / 3.0
		if tipo == "b" and i % 2 == 1:      # rada, a ciocche strappate
			continue
		var lungo: float = 0.56 - absf(u) * 0.24 + [0.02, -0.05, 0.03, 0.0, -0.07, 0.04, -0.02][i]
		var da := mento + Vector3(u * 0.085, absf(u) * 0.075, 0.015 - absf(u) * 0.05)
		var fondo := Vector3(u * 0.075 + 0.012 * sin(i * 2.1), da.y - lungo, 0.265 + 0.012 * (i % 2))
		_ciocca([da + Vector3(0, 0.02, -0.02), da + Vector3(u * 0.012, -0.05, 0.02), da.lerp(fondo, 0.45) + Vector3(u * 0.03, 0, 0.03), da.lerp(fondo, 0.8) + Vector3(u * 0.012, 0, 0.02), fondo],
				[0.016, 0.04, 0.036, 0.02, 0.002], "barba_v", Vector2(1.0, 0.6))
	if tipo in ["b", "c"]:
		return      # niente baffi: la bocca si vede
	for s: float in [-1.0, 1.0]:
		_ciocca([hc + Vector3(0.004 * s, -0.076, 0.14), hc + Vector3(0.04 * s, -0.088, 0.135), hc + Vector3(0.07 * s, -0.15, 0.12), hc + Vector3(0.075 * s, -0.26, 0.115)], [0.009, 0.016, 0.013, 0.002], "barba_v", Vector2(1, 1))


## stoffa a giri attorno al corpo: ogni giro [quota, raggio, avanti]; pieghe piu' fonde in basso, orlo irregolare
func _drappo(giri: Array, lati: int, orlo: Array, fondo: float, passo: int) -> ArrayMesh:
	var pieghe: Array = []
	for k in lati:
		pieghe.append(rng.randf_range(0.5, 1.0) * (1.0 if k % passo == 0 else (-0.75 if k % passo == passo / 2 else 0.05)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rr: Array = []
	for i in giri.size():
		var g: Array = giri[i]
		var forte := fondo * (1.0 - 0.75 * float(i) / maxf(giri.size() - 1.0, 1.0))
		var r: Array = []
		for k in lati:
			var a := TAU * k / lati
			var q := float(g[1]) * (1.0 + forte * float(pieghe[k]))
			var v := Vector3(cos(a) * q, float(g[0]), sin(a) * q * 0.88 + float(g[2]))
			if i == 0 and not orlo.is_empty():
				v.y -= float(orlo[k % orlo.size()])
			r.append(v)
		rr.append(r)
	for i in rr.size() - 1:
		for k in lati:
			var k2 := (k + 1) % lati
			for v: Vector3 in [rr[i][k], rr[i][k2], rr[i + 1][k2], rr[i][k], rr[i + 1][k2], rr[i + 1][k]]:
				st.add_vertex(v)
	return st.commit()


func _strascico() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 11
	var righe: Array = []
	for i in 4:
		var u := i / 3.0
		var r: Array = []
		for k in n:
			var a := lerpf(-1.15, 1.15, float(k) / (n - 1))
			var q := lerpf(0.3, 0.62, u) * (1.0 + (0.16 * rng.randf_range(-1, 1) if i == 3 else 0.0)) * (1.0 - 0.25 * absf(a) * u)
			r.append(Vector3(sin(a) * q * 0.8, lerpf(0.13, 0.012, pow(u, 0.6)) + (0.018 if k % 2 == 0 and i < 3 else 0.0), -cos(a) * q))
		righe.append(r)
	for i in 3:
		for k in n - 1:
			for v: Vector3 in [righe[i][k], righe[i][k + 1], righe[i + 1][k + 1], righe[i][k], righe[i + 1][k + 1], righe[i + 1][k]]:
				st.add_vertex(v)
	return st.commit()


## striscia di stoffa sottile larga "largo", rivolta in fuori all'angolo a
func _striscia_piatta(pts: Array, larghi: Array, a: float, k: String) -> void:
	var lato := Vector3(cos(a), 0, sin(a))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size() - 1:
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[i + 1]
		var gonfio := Vector3(sin(a), 0, -cos(a)) * 0.022
		for w: Array in [[-1.0, 0.0], [0.0, 1.0]]:
			var g0 := gonfio if w[0] == 0.0 else Vector3.ZERO
			var g1 := gonfio if w[1] == 0.0 else Vector3.ZERO
			var q0 := p0 + lato * float(larghi[i]) * float(w[0]) + g0
			var q1 := p0 + lato * float(larghi[i]) * float(w[1]) + g1
			var q2 := p1 + lato * float(larghi[i + 1]) * float(w[1]) + g1
			var q3 := p1 + lato * float(larghi[i + 1]) * float(w[0]) + g0
			for v: Vector3 in [q0, q1, q2, q0, q2, q3]:
				st.add_vertex(v)
	P_(st.commit(), k)


## manica cava che si allarga e finisce a brandelli verso terra
func _manica(da: Vector3, a: Vector3, r0: float, r1: float, seme: int) -> ArrayMesh:
	var asse := (a - da).normalized()
	var side := Vector3.RIGHT
	var su := side.cross(asse).normalized()
	var lati := 14
	var rr: Array = []
	for i in 4:
		var u := i / 3.0
		var r: Array = []
		for k in lati:
			var an := TAU * k / lati
			var q := lerpf(r0, r1, pow(u, 1.4))
			var v := da.lerp(a, u) + side * cos(an) * q * 0.8 + su * sin(an) * q
			var sotto := clampf(-(su * sin(an)).normalized().y if absf(sin(an)) > 0.05 else 0.0, 0.0, 1.0)
			v.y -= sotto * u * u * (0.07 + 0.09 * fposmod(sin(k * 12.9 + seme * 7.1) * 43.7, 1.0))
			r.append(v)
		rr.append(r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		for k in lati:
			var k2 := (k + 1) % lati
			for v: Vector3 in [rr[i][k], rr[i][k2], rr[i + 1][k2], rr[i][k], rr[i + 1][k2], rr[i + 1][k]]:
				st.add_vertex(v)
	return st.commit()


func _mosse_signore(lib: AnimationLibrary, _p: Dictionary = {}) -> void:
	# respira a fatica: la schiena sale poco, la testa ciondola e una mano trema
	anim(lib, "fermo", 4.0, true, [
		["Corpo:rotation", [[0.0, Vector3(0.0, 0, 0)], [1.6, Vector3(-0.035, 0, 0.01)], [2.4, Vector3(-0.03, 0, 0.01)], [4.0, Vector3.ZERO]]],
		["Corpo/Testa:rotation", [[0.0, Vector3(0.06, 0, 0.05)], [1.8, Vector3(0.0, 0.08, 0.09)], [4.0, Vector3(0.06, 0, 0.05)]]],
		["Corpo/Mantello:rotation", [[0.0, Vector3.ZERO], [2.0, Vector3(0.05, 0, 0)], [4.0, Vector3.ZERO]]],
	])


# ------------------------------------------------------------------ la bambina dell'ultima domanda
## una bambina di Vespra con i capelli lunghi e la frangia
func _bambina(p: Dictionary) -> void:
	_umano(p)
	cur = "Testa"
	var h := float(p.get("h", 0.6))
	var hr := 0.15 * h * 1.08
	var hc: Vector3 = groups["Testa"][1] + Vector3(0, 0.15 * h, 0.02 * h)
	P_(_drappo([[hc.y + hr * 0.35, hr * 1.16, hc.z - hr * 0.12], [hc.y + hr * 0.85, hr * 1.02, hc.z - hr * 0.12], [hc.y + hr * 1.16, hr * 0.55, hc.z - hr * 0.12], [hc.y + hr * 1.24, 0.002, hc.z - hr * 0.12]], 12, [], 0.05, 3), "stoppia", Vector3(hc.x, 0, 0))
	for i in 5:      # frangia
		var u := (i - 2) / 2.0
		_ciocca([hc + Vector3(u * hr * 0.75, hr * 0.95, hr * (0.75 - absf(u) * 0.25)), hc + Vector3(u * hr * 0.92, hr * 0.62, hr * (1.0 - absf(u) * 0.3)), hc + Vector3(u * hr * 0.95, hr * (0.34 + 0.06 * (i % 2)), hr * (1.02 - absf(u) * 0.3))], [hr * 0.2, hr * 0.26, hr * 0.04], "stoppia", Vector2(1, 0.45))
	for i in 11:      # i lati e la nuca, fin sulle spalle
		var a := lerpf(-0.35, PI + 0.35, i / 10.0)
		var d := Vector3(cos(a), 0, -sin(a))
		var lungo := hr * (2.1 + 0.35 * ((i * 7) % 3))
		_ciocca([hc + d * hr * 1.0 + Vector3(0, hr * 0.65, -hr * 0.1), hc + d * hr * 1.2 + Vector3(0, -hr * 0.2, -hr * 0.1), hc + d * hr * 1.22 + Vector3(0, -lungo * 0.6, -hr * 0.12), hc + d * hr * 1.1 + Vector3(0, -lungo, -hr * 0.1)], [hr * 0.26, hr * 0.33, hr * 0.28, hr * 0.03], "stoppia", Vector2(1, 0.75))


func _mosse_bambina(lib: AnimationLibrary, p: Dictionary = {}) -> void:
	call("_mosse_umano", lib, p)
