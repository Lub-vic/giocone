extends "res://scripts/fabbrica_signore.gd"
## LE TRE BUFERE, le stesse di sempre (ricette furia_* di data/personaggi.json): stesso corpo, stessi snodi, stessa lama, quindi le
## mosse della cutscene e dei duelli restano quelle. Cambia quello che si vede: il cappello di paglia gialla da contadino e' una
## falda di canne marce, le facce sono di tre morti di temporale, i panni sono scuri e strappati.
##   furia_pioggia  l'annegata: capelli incollati alla faccia, la bocca piena d'acqua, l'orlo del cappello che gronda
##   furia_tuono    il gonfio: la mascella spaccata da un orecchio all'altro e ricucita, funi che stringono il busto
##   furia_lampo    il fulminato: pelle di carbone crepata di luce, la mascella caduta, mezzo cappello bruciato
## Le costruisce bufere_figure.gd in scenes/personaggi/inquieti/.

const TINTE_BUFERE := {
	"capelli_f": "1d2122", "capelli_f_s": "080a0a", "fradicio": "3a464d", "fradicio_s": "11171b", "fradicio2": "252e34", "fradicio2_s": "0a0e11", "annegato": "8d9a93", "annegato_s": "36423f",
	"filo_acqua": "66787f", "filo_acqua_s": "3b4b53", "canna": "453f30", "canna_s": "15130b", "canna2": "2b281b", "canna2_s": "0d0c07",
	"otre": "8a6f60", "otre_s": "33221c", "panno_t": "4b3e33", "panno_t_s": "17110d", "panno_t2": "33291f", "panno_t2_s": "0e0a07",
	"labbro": "5a2a2a", "labbro_s": "1f0b0c", "gola": "0a0506", "gola_s": "040203",
	"carbone": "2a2627", "carbone_s": "0a090b", "carbone2": "37302f", "carbone2_s": "120e0e", "panno_l": "2b2936", "panno_l_s": "0c0b12",
	"fune2": "7d6a45", "fune2_s": "2c2413", "ruggine": "6a5a52", "ruggine_s": "231b18",
}
## di che colore diventano i pezzi del corpo che restano
const CAMBI := {
	"furia_pioggia": {"carne": "annegato", "pioggia": "fradicio", "cuoio": "fradicio2", "rosso_s": "fradicio2", "marrone": "fradicio2"},
	"furia_tuono": {"carne": "otre", "tuono": "panno_t", "marrone": "panno_t2"},
	"furia_lampo": {"carne": "carbone", "lampo": "panno_l", "grigio": "carbone2", "marrone": "carbone2"},
}


func col_of(k: String) -> String:
	return str(TINTE_BUFERE[k]) if TINTE_BUFERE.has(k) else super.col_of(k)


func has_col(k: String) -> bool:
	return TINTE_BUFERE.has(k) or super.has_col(k)


func _umano(p: Dictionary) -> void:
	super._umano(p)
	rng.seed = 1986
	var cambi: Dictionary = CAMBI[chi]
	for q: Array in parts.duplicate():
		if q[5] == "Testa":      # faccia e cappello si rifanno da capo
			parts.erase(q)
		elif cambi.has(q[1]):
			q[1] = cambi[q[1]]
	var h := float(p["h"])
	_stracci(h)
	cur = "Testa"
	call("_testa_" + chi.trim_prefix("furia_"), (groups["Testa"][1] as Vector3) + Vector3(0, 0.15, 0.03) * h, 0.15 * h)


# ------------------------------------------------------------------ il busto: si veste prima della piega della schiena
func _vesti(p: Dictionary) -> void:
	super._vesti(p)
	if busto.is_empty() or busto["mesh"] == null:
		return
	var rot := Vector3.ZERO
	for q: Array in parts:
		if q[0] == busto["mesh"]:
			rot = q[3]
	cur = "Corpo"
	match chi:
		"furia_tuono":      # tre giri di fune che gli tengono insieme il corpo
			for t: float in [0.2, 0.47, 0.72]:
				var pts: Array = []
				for k in LATI + 1:
					pts.append(_dove(t + 0.05 * sin(k * TAU / LATI + t * 9.0), k % LATI, 0.014))
				P_(_tubo_giro(pts, 0.016), "fune2", Vector3.ZERO, rot)
			for i in 3:      # i capi pendono
				var da := _dove([0.2, 0.47, 0.72][i], 7.0 + i, 0.02)
				_cordino([da, da + Vector3(0.01, -0.08, 0.03), da + Vector3(0.02 - 0.02 * i, -0.2, 0.03)], 0.013, rot)
		"furia_lampo":      # il fulmine gli e' entrato dalla spalla: la crepa si vede ancora
			for via: Array in [[[1.0, 9.0], [0.84, 7.2], [0.74, 8.0], [0.55, 5.6], [0.44, 6.6], [0.22, 4.0], [0.05, 4.6]], [[0.74, 8.0], [0.66, 10.0], [0.5, 10.6]], [[0.55, 5.6], [0.5, 3.0], [0.36, 2.2]], [[1.0, 14.0], [0.8, 16.5], [0.62, 15.6], [0.4, 18.0], [0.2, 17.0]]]:
				var pts: Array = []
				var rr: Array = []
				for i in via.size():
					pts.append(_dove(via[i][0], via[i][1], 0.022))
					rr.append(0.011 * (1.0 - 0.75 * i / (via.size() - 1.0)))
				P_(_tubo(pts, rr, Vector3.RIGHT, 4, Vector2.ONE), "occhi_freddi", Vector3.ZERO, rot)


func _tubo_giro(pts: Array, r: float) -> ArrayMesh:
	return _tubo(pts, _piene(pts.size(), r), Vector3.UP, 5, Vector2.ONE)


func _cordino(pts: Array, r: float, rot: Vector3) -> void:
	P_(_tubo(pts, _piene(pts.size(), r), Vector3.RIGHT, 5, Vector2.ONE), "fune2", Vector3.ZERO, rot)


## quanto e' largo il corpo verso "a" (0 = davanti) a quella quota
func _largo(punti: PackedVector3Array, a: float, y: float) -> float:
	var d := Vector3(sin(a), 0, cos(a))
	var m := 0.1
	for v: Vector3 in punti:
		if absf(v.y - y) < 0.16 and Vector3(v.x, 0, v.z).normalized().dot(d) > 0.8:
			m = maxf(m, v.x * d.x + v.z * d.z)
	return m


## la veste non finisce piu' con un orlo tondo da campana: strisce strappate e fradice fino a terra, e dalle maniche
func _stracci(h: float) -> void:
	var c1: String = {"furia_pioggia": "fradicio", "furia_tuono": "panno_t", "furia_lampo": "panno_l"}[chi]
	var c2: String = {"furia_pioggia": "fradicio2", "furia_tuono": "panno_t2", "furia_lampo": "carbone2"}[chi]
	var punti := PackedVector3Array()
	for q: Array in parts:
		if q[5] == "Corpo" and q[1] == c1:
			var b := Transform3D(Basis.from_euler(q[3]).scaled_local(q[4]), q[2])
			for v: Vector3 in (q[0] as Mesh).get_faces():
				punti.append(b * v)
	cur = "Corpo"
	for i in 15:
		var a := TAU * i / 15.0 + rng.randf_range(-0.12, 0.12)
		var d := Vector3(sin(a), 0, cos(a))
		var su := rng.randf_range(0.30, 0.52) * h
		var giu := rng.randf_range(0.015, 0.09)
		var pts: Array = []
		for k in 4:
			var y := lerpf(su, giu, k / 3.0)
			pts.append(d * (_largo(punti, a, y) + 0.004 + 0.012 * k) + Vector3(0.012 * sin(i * 2.0 + k), y, 0))
		_ciocca(pts, [0.012, 0.05 * h, 0.046 * h, 0.006], c2 if i % 3 == 0 else c1, Vector2(1.0, 0.25))
	for lato: String in ["sx", "dx"]:
		var g := "Avambraccio_" + lato
		if not groups.has(g):
			continue
		var gomito: Vector3 = groups[g][1]
		cur = g
		for i in 4:
			var a := TAU * i / 4.0 + 0.5
			var da := gomito + Vector3(sin(a) * 0.05, -0.07, cos(a) * 0.05) * h
			var l := rng.randf_range(0.14, 0.27) * h
			_ciocca([da, da + Vector3(sin(a) * 0.015, -l * 0.5, cos(a) * 0.015), da + Vector3(0, -l, 0)], [0.03 * h, 0.03 * h, 0.003], c2 if i == 1 else c1, Vector2(1.0, 0.3))


# ------------------------------------------------------------------ attrezzi
## falda a cono: giri [quota, raggio, avanti], intrecciata a stecche, con l'orlo irregolare
func _falda(giri: Array, lati: int, orlo: Array, k: String, k2: String) -> void:
	P_(_drappo(giri, lati, orlo, 0.035, 2), k)
	for i in range(0, lati, 2):      # le stecche, in rilievo
		var a := TAU * (i + 0.5) / lati
		var pts: Array = []
		for g: Array in giri:
			pts.append(Vector3(cos(a) * float(g[1]) * 1.01, float(g[0]) + 0.006, sin(a) * float(g[1]) * 0.89 + float(g[2])))
		_ciocca(pts, _piene(pts.size(), 0.009), k2, Vector2.ONE)


func _piene(n: int, r: float) -> Array:
	var v: Array = []
	for i in n:
		v.append(r)
	return v


# ------------------------------------------------------------------ le teste ("hc" = centro, "R" = raggio)
func _collo_suo(hc: Vector3, R: float, k: String) -> void:
	P_(_tubo([hc + Vector3(0, -R * 1.5, -R * 0.35), hc + Vector3(0, -R * 0.9, -R * 0.2), hc + Vector3(0, -R * 0.3, 0)], [R * 0.5, R * 0.42, R * 0.45], Vector3.RIGHT, 7, Vector2.ONE), k)


func _buco(q: Vector3, r: float, lungo: float, lume: float, tinta := "occhi") -> void:
	P_(ball(r, 8, 5), "gola", q, Vector3.ZERO, Vector3(1.0, lungo, 0.45))
	if lume > 0.0:
		P_(ball(r * lume, 6, 4), tinta, q + Vector3(0, 0, r * 0.38))


## falda larga e bassa di canne marce, calata sugli occhi. "morsi" = pezzi d'orlo che mancano
func _cappellaccio(hc: Vector3, R: float, larga: float, cala: float, orlo: Array, alto := 1.0) -> void:
	var y := hc.y + R * 0.58
	_falda([[y - R * cala, R * larga, hc.z - R * 0.1], [y + R * 0.06, R * larga * 0.72, hc.z - R * 0.1], [y + R * 0.3, R * 1.4, hc.z - R * 0.1], [y + R * 0.72 * alto, R * 1.02, hc.z - R * 0.14], [y + R * 1.1 * alto, R * 0.45, hc.z - R * 0.3], [y + R * 1.2 * alto, 0.002, hc.z - R * 0.45]], 26, orlo, "canna", "canna2")


## il cappello sta un po' indietro: sotto l'orlo gli occhi si devono vedere
func _indietro(da: int, hc: Vector3, quanto: float) -> void:
	var giro := Basis(Vector3.RIGHT, -quanto)
	for i in range(da, parts.size()):
		_cuoci(parts[i], func(m: Vector3) -> Vector3: return hc + giro * (m - hc))


func _testa_pioggia(hc: Vector3, R: float) -> void:
	_collo_suo(hc, R, "annegato")
	P_(_anelli([[-0.9, 0.3, 0.5, 0.6], [-0.4, 0.3, 0.84, 1.0], [0.2, 0.05, 0.86, 1.15], [0.6, -0.2, 0.7, 1.15], [0.82, -0.6, 0.46, 0.9], [0.8, -1.15, 0.28, 0.5]], R, 7, Transform3D(Basis.IDENTITY, hc)), "annegato")
	_buco(hc + Vector3(-0.36, -0.06, 0.74) * R, R * 0.27, 1.5, 0.0)
	_buco(hc + Vector3(0.36, 0.0, 0.74) * R, R * 0.25, 1.3, 0.28)
	P_(ball(R * 0.3, 8, 5), "gola", hc + Vector3(0.03, -0.98, 0.84) * R, Vector3(0.1, 0, 0.1), Vector3(0.8, 1.55, 0.4))      # la bocca, aperta e piena
	_ciocca([hc + Vector3(0.0, -1.1, 0.95) * R, hc + Vector3(0.05, -1.7, 1.08) * R, hc + Vector3(0.0, -2.7, 0.95) * R, hc + Vector3(0.05, -4.2, 0.9) * R], [R * 0.1, R * 0.1, R * 0.06, 0.002], "filo_acqua", Vector2.ONE)
	for i in 17:      # i capelli, lunghi e incollati: uno attraversa la faccia
		var a := lerpf(-2.9, 2.9, i / 16.0)
		if absf(a) < 0.62:
			continue
		var d := Vector3(sin(a), 0, cos(a))
		var l := R * (3.0 + 1.9 * rng.randf())
		_ciocca([hc + d * R * 0.5 + Vector3(0, R * 0.9, 0), hc + d * R * 0.93 + Vector3(0, R * 0.3, 0), hc + d * R * 0.98 + Vector3(0, -R * 0.9, 0), hc + d * R * 1.0 + Vector3(R * 0.1 * sin(i * 2.3), -l * 0.65, 0), hc + d * R * 0.95 + Vector3(0, -l, 0)], [R * 0.14, R * 0.21, R * 0.18, R * 0.11, 0.002], "capelli_f" if i % 2 else "fradicio2", Vector2(1.0, 0.5))
	_ciocca([hc + Vector3(-0.1, 0.8, 0.75) * R, hc + Vector3(-0.28, 0.2, 0.98) * R, hc + Vector3(-0.2, -0.6, 1.02) * R, hc + Vector3(-0.35, -1.8, 0.85) * R], [R * 0.05, R * 0.08, R * 0.05, 0.002], "capelli_f", Vector2(1.0, 0.5))
	var orlo: Array = []
	for i in 26:
		orlo.append(rng.randf_range(0.0, 0.05) + (0.05 if i % 6 == 3 else 0.0))
	var da_qui := parts.size()
	_cappellaccio(hc, R, 2.75, 0.34, orlo)
	_indietro(da_qui, hc, 0.26)
	for i in 15:      # l'orlo gronda, tranne davanti alla faccia
		var a := TAU * i / 15.0 + rng.randf_range(-0.16, 0.16)
		if absf(wrapf(a, -PI, PI)) < 0.5:
			continue
		var da := hc + Vector3(sin(a) * R * 2.68, R * (0.12 + 0.66 * cos(a)), cos(a) * R * 2.6 * 0.88 - R * 0.1)
		var l := R * rng.randf_range(0.5, 2.2)
		_ciocca([da, da + Vector3(0, -l * 0.5, 0), da + Vector3(0, -l, 0)], [0.0042, 0.003, 0.001], "filo_acqua", Vector2.ONE)


func _testa_tuono(hc: Vector3, R: float) -> void:
	_collo_suo(hc, R * 1.35, "otre")
	P_(_anelli([[-0.9, 0.1, 0.6, 0.6], [-0.4, 0.15, 1.05, 0.98], [0.2, 0.05, 1.12, 1.05], [0.62, -0.25, 1.1, 1.0], [0.88, -0.62, 0.98, 0.78], [0.86, -0.95, 0.7, 0.45]], R, 8, Transform3D(Basis.IDENTITY, hc)), "otre")
	for s: float in [-1.0, 1.0]:      # due occhietti affondati nel gonfiore
		_buco(hc + Vector3(0.42 * s, 0.08 + 0.05 * s, 0.83) * R, R * (0.27 if s < 0 else 0.2), 0.9, 0.16)
	# la bocca: da un orecchio all'altro, spaccata
	var su: Array = []
	var giu: Array = []
	for i in 11:
		var u := (i - 5) / 5.0
		var z := 1.06 - 0.62 * u * u
		var apre := 0.34 * pow(1.0 - u * u, 0.7)
		su.append(hc + Vector3(u * 1.06, -0.46 + 0.42 * u * u, z) * R)
		giu.append(hc + Vector3(u * 1.06, -0.46 + 0.42 * u * u - apre * 1.5, z) * R)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		for v: Vector3 in [su[i], su[i + 1], giu[i + 1], su[i], giu[i + 1], giu[i]]:
			st.add_vertex(v)
	P_(st.commit(), "gola")
	for riga: Array in [su, giu]:
		_ciocca(riga, [0.002, R * 0.07, R * 0.08, R * 0.08, R * 0.08, R * 0.08, R * 0.08, R * 0.08, R * 0.08, R * 0.07, 0.002], "labbro", Vector2.ONE)
	for i in range(1, 10):      # denti lunghi e storti, sopra e sotto
		var l: float = ((su[i] as Vector3).y - (giu[i] as Vector3).y)
		P_(lo([Vector3.ZERO, Vector3(0.004 * sin(i * 3.0), -l * (0.5 + 0.22 * sin(i * 2.1)), 0.004)], [R * 0.075, 0.001], 3), "denti", (su[i] as Vector3) + Vector3(0, 0, 0.004))
		if i % 2:
			P_(lo([Vector3.ZERO, Vector3(0.004 * cos(i * 2.0), l * 0.45, 0.004)], [R * 0.07, 0.001], 3), "denti", (giu[i] as Vector3) + Vector3(0, 0, 0.004))
	for i: int in [1, 3, 7, 8]:      # i punti di spago che la tenevano chiusa: due hanno ceduto
		var a: Vector3 = su[i] + Vector3(0, R * 0.2, 0.004)
		var b: Vector3 = giu[i] + Vector3(R * 0.05, -R * 0.16, 0.004)
		if i == 3:
			_ciocca([a, a + Vector3(0, -R * 0.2, R * 0.2), a + Vector3(R * 0.06, -R * 0.85, R * 0.2)], [R * 0.045, R * 0.045, R * 0.07], "fune2", Vector2.ONE)
		else:
			_ciocca([a, a.lerp(b, 0.5) + Vector3(0, 0, R * 0.14), b], [R * 0.045, R * 0.05, R * 0.045], "fune2", Vector2.ONE)
	var orlo: Array = []
	for i in 26:
		orlo.append(rng.randf_range(0.0, 0.03) + (0.07 if i % 9 == 4 else 0.0))
	var da_qui := parts.size()
	_cappellaccio(hc, R * 1.06, 3.0, 0.2, orlo, 0.85)
	_indietro(da_qui, hc, 0.24)


func _testa_lampo(hc: Vector3, R: float) -> void:
	_collo_suo(hc, R, "carbone")
	var tx := Transform3D(Basis.IDENTITY, hc)
	P_(_anelli([[-0.9, 0.35, 0.5, 0.55], [-0.4, 0.3, 0.85, 0.95], [0.2, 0.25, 0.86, 0.95], [0.66, 0.12, 0.68, 0.78], [0.86, 0.02, 0.45, 0.5]], R, 7, tx), "carbone")
	P_(_anelli([[-0.1, -0.95, 0.55, 0.2], [0.35, -1.25, 0.55, 0.18], [0.72, -1.42, 0.42, 0.14], [0.92, -1.46, 0.22, 0.09]], R, 6, tx), "carbone2")      # la mascella e' caduta
	for s: float in [-1.0, 1.0]:
		_ciocca([hc + Vector3(0.62 * s, -0.1, 0.42) * R, hc + Vector3(0.6 * s, -0.7, 0.55) * R, hc + Vector3(0.44 * s, -1.25, 0.5) * R], [R * 0.13, R * 0.06, R * 0.12], "carbone2", Vector2.ONE)
		_buco(hc + Vector3(0.33 * s, 0.24, 0.80) * R, R * 0.24, 1.0, 0.5 if s < 0 else 0.32, "occhi_freddi")
	P_(ball(R * 0.42, 9, 6), "gola", hc + Vector3(0, -0.8, 0.42) * R, Vector3.ZERO, Vector3(1.0, 1.1, 0.5))
	P_(ball(R * 0.2, 8, 5), "occhi_freddi", hc + Vector3(0, -0.84, 0.56) * R, Vector3.ZERO, Vector3(1.0, 1.25, 0.5))      # in fondo alla gola brucia ancora
	for i in 7:
		var u := (i - 3) / 3.0
		P_(lo([Vector3.ZERO, Vector3(0, -R * (0.28 + 0.12 * (i % 2)), 0.004)], [R * 0.07, 0.001], 3), "denti", hc + Vector3(u * 0.4, -0.34, 0.94 - 0.22 * u * u) * R)
	for via: Array in [[Vector3(0.1, 0.75, 0.62), Vector3(0.18, 0.45, 0.86), Vector3(0.0, 0.1, 0.98), Vector3(-0.12, -0.2, 0.96)], [Vector3(0.62, 0.15, 0.52), Vector3(0.7, -0.15, 0.4), Vector3(0.55, -0.4, 0.45)]]:      # crepe di luce
		var pts: Array = []
		for v: Vector3 in via:
			pts.append(hc + v * R)
		_ciocca(pts, [R * 0.03, R * 0.055, R * 0.05, 0.001].slice(0, pts.size()) if pts.size() == 4 else [R * 0.03, R * 0.05, 0.001], "occhi_freddi", Vector2.ONE)
	# mezzo cappello e' bruciato: l'orlo si e' ritirato e restano le stecche, con la punta ancora accesa
	var y := hc.y + R * 0.5
	var da_qui := parts.size()
	var orlo: Array = []
	for i in 26:
		orlo.append(rng.randf_range(0.0, 0.07))
	_falda([[y + R * 0.02, R * 1.75, hc.z - R * 0.1], [y + R * 0.16, R * 1.5, hc.z - R * 0.12], [y + R * 0.34, R * 1.16, hc.z - R * 0.15], [y + R * 0.95, R * 0.7, hc.z - R * 0.2], [y + R * 1.25, R * 0.34, hc.z - R * 0.3]], 26, orlo, "canna2", "carbone")
	for i in 30:
		var a := TAU * i / 30.0 + rng.randf_range(-0.05, 0.05)
		var d := Vector3(sin(a), 0, cos(a) * 0.89)
		var l := R * rng.randf_range(2.1, 3.0)
		var su2 := R * rng.randf_range(-0.35, 0.3)
		var c := Vector3(hc.x, y, hc.z - R * 0.1)
		_ciocca([c + d * R * 1.3 + Vector3(0, R * 0.2, 0), c + d * l * 0.8 + Vector3(0, su2 * 0.4, 0), c + d * l + Vector3(0, su2, 0)], [R * 0.09, R * 0.075, R * 0.012], "canna2" if i % 2 else "canna", Vector2(1.0, 0.6))
		if i % 5 == 0:
			P_(ball(R * 0.045, 5, 3), "occhi_freddi", c + d * l + Vector3(0, su2, 0))
	for i in [3, 4, 5, 11, 12, 18, 19, 20, 26]:      # lembi di intreccio rimasti fra le stecche
		var a0: float = TAU * i / 30.0
		var a1: float = TAU * (i + 1.1) / 30.0
		var q: float = R * rng.randf_range(2.1, 2.6)
		var c := Vector3(hc.x, y + R * 0.06, hc.z - R * 0.1)
		var v := [c + Vector3(sin(a0), 0, cos(a0) * 0.89) * R * 1.5, c + Vector3(sin(a1), 0, cos(a1) * 0.89) * R * 1.5, c + Vector3(sin(a1) * q, -R * 0.05, cos(a1) * 0.89 * q), c + Vector3(sin(a0) * q * 0.9, -R * 0.05, cos(a0) * 0.89 * q * 0.9)]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k: int in [0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2]:
			st.add_vertex(v[k])
		P_(st.commit(), "canna2")
	_indietro(da_qui, hc, 0.16)
