extends "res://scripts/casellante_costruisci.gd"
## Le mosse di lotta del Casellante (attesa, cammina, spazzata, mazzata, pedaggio, cannone), rifatte il 23 dicembre: stesse
## pose e stesso passo uno a 12 fotogrammi, ma con un peso. Il busto guida e braccia, sbarra e testa lo seguono; i piedi
## restano dove si posano e si spostano solo facendo un passo; la sbarra batte davvero a terra.
## Tocca SOLO queste sei mosse dentro scenes/casellante/casellante.tscn: figura, antico e trasforma restano com'erano.
## Uso: godot --headless --path godot --script res://scripts/casellante_mosse.gd

const SIM := 1.0 / 120.0
const FPS := 12.0
const ANTICIPO := 0.05
## canale -> [rapidita' (rad/s), smorzamento, ritardo (s)]: chi e' pesante guida, chi e' in punta arriva dopo
const MASSE := {"q": [24.0, 0.95, 0.0], "x": [22.0, 0.95, 0.0], "b": [24.0, 0.9, 0.0], "arco": [22.0, 0.8, 0.01], "tw": [24.0, 0.85, 0.0], "fianco": [18.0, 0.8, 0.02],
	"collo": [19.0, 0.65, 0.04], "testa": [22.0, 0.6, 0.05], "tx": [24.0, 0.6, 0.04], "ty": [24.0, 0.6, 0.04], "mb": [20.0, 0.45, 0.05],
	"bd": [26.0, 0.85, 0.01], "ad": [24.0, 0.75, 0.03], "bdx": [20.0, 0.8, 0.02], "sbarra": [24.0, 0.75, 0.04],
	"bs": [18.0, 0.6, 0.04], "as": [16.0, 0.5, 0.07], "bsx": [16.0, 0.7, 0.04]}
const ANCA := 0.04
const COSCIA := 1.2
const STINCO := 1.18
const CAVIGLIA := 0.1
const FERMO := {"D": Vector2(0.62, 0.0), "S": Vector2(-1.0, 0.0)}      # dove stanno i piedi in guardia (avanti, di lato)
## quanto si sposta nel gioco, nelle misure della figura (casellante.gd: 1,7 celle al secondo, SCALA, girato di VOLTA)
const PASSO := Vector2(1.7 / 0.85 * 0.8525, 1.7 / 0.85 * 0.5227)

var peggio := 0.0


func _initialize() -> void:
	root_n = (load(OUT) as PackedScene).instantiate()
	var ap: AnimationPlayer = root_n.get_node("Mosse")
	var lib := ap.get_animation_library("")
	for m in ["attesa", "cammina", "spazzata", "mazzata", "pedaggio", "cannone"]:
		peggio = 0.0
		call("_m_" + m, lib.get_animation(m))
		print("CASELLANTE ", m, ": piede a terra fuori posto max ", snappedf(peggio, 0.001))
	# la scena si salva in piedi, nella posa di partenza
	var ps := PackedScene.new()
	_applica_primo(lib.get_animation("antico"))
	ps.pack(root_n)
	print("CASELLANTE salvato: ", error_string(ResourceSaver.save(ps, OUT)))
	root_n.free()
	quit()


func _applica_primo(an: Animation) -> void:
	for tr in an.get_track_count():
		var p := an.track_get_path(tr)
		var n := root_n.get_node_or_null(NodePath(p.get_concatenated_names()))
		if n != null and an.track_get_key_count(tr) > 0:
			n.set_indexed(NodePath(":" + p.get_concatenated_subnames()), an.track_get_key_value(tr, 0))


# ------------------------------------------------------------------ mosse
func _m_attesa(an: Animation) -> void:
	var respira := _mostro({"q": 2.07, "b": -71.0, "arco": 21.0, "mb": -32.0, "bs": -11.0, "bd": -44.0, "x": -0.04})
	var pesa := _mostro({"q": 1.96, "b": -81.0, "tx": -84.0, "testa": 28.0, "mb": -54.0, "fianco": 15.0, "x": 0.13, "bs": -20.0, "as": 4.0})
	var pesa2 := _mostro({"q": 1.94, "b": -83.0, "tx": -90.0, "testa": 31.0, "mb": -58.0, "fianco": 17.0, "x": 0.15, "bs": -21.0, "as": 6.0})
	var scatta := _mostro({"q": 1.98, "tx": 56.0, "ty": -44.0, "testa": -4.0, "mb": -66.0, "b": -70.0, "tw": 2.0, "x": 0.08})
	var guarda := _mostro({"q": 2.02, "tx": 48.0, "ty": -36.0, "testa": 2.0, "mb": -54.0, "b": -72.0, "tw": 6.0, "x": 0.02})
	_cuoci(an, 3.8, [[0.0, _mostro()], [0.85, respira], [1.75, pesa], [2.5, pesa2], [2.68, scatta], [3.15, guarda]], {}, true)


func _m_cammina(an: Animation) -> void:
	# la gamba davanti regge e spinge, l'altra si trascina: due passi diversi
	var d := 1.7
	var chiavi := []
	var pose := [
		[0.0, {"q": 1.98, "fianco": 5.0, "tw": 26.0, "b": -78.0, "x": -0.05, "bs": -26.0, "as": -14.0, "tx": -76.0, "mb": -46.0}],
		[0.12, {"q": 1.93, "fianco": 3.0, "tw": 22.0, "b": -83.0, "x": 0.0, "bs": -24.0, "as": -4.0, "tx": -80.0, "mb": -56.0}],
		[0.33, {"q": 2.1, "fianco": 2.0, "tw": 8.0, "b": -72.0, "x": 0.06, "bs": -6.0, "as": 2.0, "tx": -66.0, "mb": -40.0}],
		[0.5, {"q": 1.94, "fianco": 20.0, "tw": 0.0, "b": -84.0, "x": -0.02, "bs": 10.0, "as": 18.0, "tx": -52.0, "mb": -48.0}],
		[0.62, {"q": 1.88, "fianco": 24.0, "tw": 4.0, "b": -90.0, "x": 0.0, "bs": 8.0, "as": 26.0, "tx": -50.0, "mb": -62.0}],
		[0.82, {"q": 2.03, "fianco": 13.0, "tw": 18.0, "b": -76.0, "x": 0.05, "bs": -14.0, "as": 6.0, "tx": -68.0, "mb": -44.0}]]
	for p: Array in pose:
		chiavi.append([fposmod(p[0] - 0.08, 1.0) * d, _mostro(p[1])])
	chiavi.sort_custom(func(a, b): return a[0] < b[0])
	_cuoci(an, d, chiavi, {"cammina": true}, true)


func _m_spazzata(an: Animation) -> void:
	var piega := _mostro({"q": 1.92, "b": -80.0, "tw": 34.0, "bs": -28.0, "x": 0.1})
	var carica := _posa({"x": -0.28, "q": 1.92, "b": -36.0, "tw": -34.0, "testa": 26.0, "bd": -40.0, "ad": -20.0, "bs": 52.0, "as": 82.0, "mb": -34.0})
	var carica2 := carica.duplicate()
	carica2.merge({"x": -0.33, "q": 1.89, "tw": -42.0, "bd": -46.0, "bs": 58.0, "mb": -24.0}, true)
	var passa := _posa({"x": 0.22, "q": 1.72, "b": -52.0, "tw": -2.0, "testa": 36.0, "bd": 6.0, "ad": 14.0, "bs": -10.0, "as": 20.0, "mb": -50.0})
	var fine := _posa({"x": 0.4, "q": 1.72, "b": -50.0, "tw": 28.0, "testa": 30.0, "bd": 60.0, "ad": 80.0, "bs": -46.0, "as": -20.0, "mb": -40.0})
	var oltre := fine.duplicate()
	oltre.merge({"x": 0.46, "q": 1.68, "b": -57.0, "tw": 40.0, "bd": 66.0, "ad": 92.0, "bs": -58.0, "as": -40.0, "mb": -58.0}, true)
	var ansima := fine.duplicate()
	ansima.merge({"x": 0.4, "q": 1.76, "b": -60.0, "tw": 30.0, "testa": 38.0, "mb": -46.0, "bd": 52.0, "ad": 78.0}, true)
	_cuoci(an, 2.6, [[0.0, _mostro()], [0.2, piega], [0.8, carica], [1.12, carica2], [1.3, passa, "passa"], [1.45, fine, "passa"], [1.64, oltre], [2.0, ansima], [2.6, _mostro()]],
		{"D": [[0.98, 1.24, Vector2(1.12, 0.0), 0.26], [2.12, 2.4, FERMO["D"], 0.12]]}, false,
		[[0.0, 174.0, 0.0], [0.2, 170.0, 8.0], [0.8, 96.0, -172.0], [1.12, 97.0, -184.0], [1.3, 88.0, -90.0, "passa"], [1.45, 87.0, 8.0, "passa"], [1.64, 90.0, 30.0], [2.0, 98.0, 22.0], [2.6, 174.0, 0.0]])


func _m_mazzata(an: Animation) -> void:
	var piega := _mostro({"q": 1.88, "b": -84.0, "bd": -56.0, "ad": 50.0, "x": 0.08, "mb": -52.0})
	var su := _posa({"q": 2.3, "x": -0.05, "b": 4.0, "arco": 14.0, "testa": -18.0, "bd": 166.0, "ad": 190.0, "sbarra": 206.0, "bs": 62.0, "as": 108.0, "bsx": 30.0, "mb": -48.0})
	var su2 := su.duplicate()
	su2.merge({"q": 2.35, "x": -0.12, "b": 11.0, "arco": 18.0, "bd": 174.0, "ad": 200.0, "sbarra": 222.0, "bs": 74.0, "mb": -64.0}, true)
	var giu := _posa({"q": 1.8, "x": 0.45, "b": -56.0, "testa": 30.0, "bd": 48.0, "ad": 60.0, "sbarra": 62.0, "bs": -40.0, "as": -12.0, "bsx": 24.0, "mb": -20.0})
	giu["sbarra"] = _tocca(giu)
	var rimbalza := giu.duplicate()
	rimbalza.merge({"q": 1.75, "b": -62.0, "bd": 52.0, "ad": 68.0, "sbarra": float(giu["sbarra"]) + 11.0, "mb": -62.0, "bs": -54.0, "as": -34.0}, true)
	var resta := giu.duplicate()
	resta.merge({"q": 1.77, "b": -60.0, "bd": 46.0, "ad": 58.0, "mb": -48.0, "bs": -44.0}, true)
	resta["sbarra"] = _tocca(resta)
	var strappa := resta.duplicate()      # la sbarra pesa: prima si tira indietro il corpo, poi viene via
	strappa.merge({"q": 1.88, "x": 0.22, "b": -48.0, "mb": -30.0, "testa": 20.0}, true)
	strappa["sbarra"] = _tocca(strappa)
	_cuoci(an, 2.8, [[0.0, _mostro()], [0.22, piega], [0.8, su], [1.2, su2], [1.42, giu, "urto"], [1.55, rimbalza], [1.72, resta], [2.08, resta], [2.28, strappa], [2.8, _mostro()]],
		{"S": [[0.28, 0.56, Vector2(-0.42, 0.0), 0.1], [2.3, 2.52, FERMO["S"], 0.1]], "D": [[0.46, 0.74, Vector2(0.4, 0.0), 0.12], [1.16, 1.42, Vector2(1.12, 0.0), 0.42], [2.5, 2.74, FERMO["D"], 0.12]]}, false)


func _m_pedaggio(an: Animation) -> void:
	var chiede := _posa({"q": 2.24, "b": -32.0, "testa": 24.0, "tx": -30.0, "bs": 66.0, "as": 94.0, "bd": 20.0, "ad": 70.0, "sbarra": 160.0})
	var chiede2 := chiede.duplicate()
	chiede2.merge({"q": 2.2, "x": 0.08, "b": -37.0, "tx": -46.0, "testa": 30.0, "bs": 72.0, "as": 84.0, "mb": -28.0}, true)
	var tira := _posa({"q": 2.27, "x": -0.16, "b": 0.0, "arco": 16.0, "testa": -32.0, "tx": 0.0, "mb": -8.0, "bs": 40.0, "as": 70.0, "bsx": 32.0, "bd": 10.0, "ad": 64.0, "sbarra": 166.0})
	var sputa := _posa({"q": 2.04, "x": 0.3, "b": -50.0, "arco": -6.0, "testa": 10.0, "tx": 0.0, "mb": -64.0, "bs": 22.0, "as": 50.0, "bsx": 44.0, "bdx": 34.0, "sbarra": 172.0})
	var svuota := sputa.duplicate()
	svuota.merge({"q": 1.98, "x": 0.34, "b": -60.0, "testa": 22.0, "tx": -14.0, "mb": -56.0, "bs": 8.0, "as": 30.0}, true)
	_cuoci(an, 3.0, [[0.0, _mostro()], [0.62, chiede], [1.15, chiede2], [1.52, tira], [1.75, sputa, "urto"], [2.0, svuota], [2.35, svuota], [3.0, _mostro()]],
		{"S": [[0.1, 0.4, Vector2(-0.6, 0.0), 0.08], [2.4, 2.66, FERMO["S"], 0.08]], "D": [[1.5, 1.74, Vector2(1.05, 0.0), 0.2], [2.64, 2.9, FERMO["D"], 0.1]]}, false)
	var bocca := _punto_x(sputa, TESTA, Vector3(0.45, 0.02, -0.05))
	for i in 5:
		var t0 := 1.72 + i * 0.09
		_corre(an, "Volante%d:position" % i, [[t0, bocca], [t0 + 0.75, Vector3(bocca.x + 5.0, 0.4 + i * 0.7, bocca.z)]])


func _m_cannone(an: Animation) -> void:
	var punta := _posa({"q": 2.02, "b": -30.0, "testa": 10.0, "bs": 62.0, "as": 70.0, "bsx": 14.0, "bd": 16.0, "ad": 58.0, "sbarra": 176.0, "mb": -24.0})
	var alza := punta.duplicate()      # il cannone pesa: lo solleva oltre e lo lascia ricadere in mira
	alza.merge({"q": 2.1, "x": -0.12, "b": -18.0, "bs": 74.0, "as": 88.0, "mb": -40.0}, true)
	var trema := punta.duplicate()
	trema.merge({"b": -35.0, "as": 67.0, "testa": 16.0, "mb": -40.0, "x": 0.06, "q": 1.99}, true)
	var pronto := punta.duplicate()
	pronto.merge({"b": -39.0, "bs": 60.0, "as": 69.0, "testa": 20.0, "mb": -12.0, "x": 0.12, "q": 1.95}, true)
	var botto := _posa({"q": 2.12, "x": -0.4, "b": 14.0, "arco": 12.0, "testa": -30.0, "bs": 100.0, "as": 130.0, "bsx": 24.0, "bd": -18.0, "ad": 22.0, "bdx": 32.0, "sbarra": 148.0, "mb": -64.0})
	var cede := _posa({"q": 1.92, "x": -0.5, "b": -34.0, "testa": 26.0, "tx": -40.0, "bs": 30.0, "as": 44.0, "bsx": 24.0, "bd": 4.0, "ad": 60.0, "bdx": 26.0, "sbarra": 164.0, "mb": -50.0})
	_cuoci(an, 2.8, [[0.0, _mostro()], [0.42, alza], [0.62, punta], [0.84, trema], [1.04, punta], [1.32, pronto], [1.47, botto, "urto"], [1.95, cede], [2.8, _mostro()]],
		{"S": [[1.38, 1.62, Vector2(-1.5, 0.0), 0.03], [2.3, 2.6, FERMO["S"], 0.1]], "D": [[1.5, 1.78, Vector2(0.25, 0.0), 0.16], [2.05, 2.3, FERMO["D"], 0.12]]}, false)
	var da := _punto_x(pronto, AS + "/Cannone", Vector3(0, -2.0, 0))
	_corre(an, "Palla:position", [[1.38, da], [1.95, Vector3(da.x + 3.8, 0.4, da.z)]])


# ------------------------------------------------------------------ aiuti
func _punto_x(p: Dictionary, path: String, locale: Vector3) -> Vector3:
	return _punto(p, path, locale) + Vector3(float(p.get("x", 0.0)), 0, 0)


## l'angolo della sbarra con cui la punta tocca terra
func _tocca(p: Dictionary) -> float:
	var q := p.duplicate()
	var basso := 20.0
	var alto := 100.0
	for i in 20:
		q["sbarra"] = (basso + alto) * 0.5
		if _punto(q, SB + "/Strisce", Vector3(0, -3.95, 0)).y > 0.09:
			alto = q["sbarra"]
		else:
			basso = q["sbarra"]
	return alto


## un oggetto che vola, campionato a passo uno
func _corre(an: Animation, path: String, k: Array) -> void:
	var tr := an.find_track(NodePath(path), Animation.TYPE_VALUE)
	an.remove_track(tr)
	tr = _discreta(an, path)
	var n := int(roundf(an.length * FPS))
	for i in n + 1:
		var t := minf(i / FPS, an.length)
		an.track_insert_key(tr, t, (k[0][1] as Vector3).lerp(k[1][1], clampf((t - float(k[0][0])) / (float(k[1][0]) - float(k[0][0])), 0.0, 1.0)))


func _discreta(an: Animation, path: String) -> int:
	var tr := an.add_track(Animation.TYPE_VALUE)
	an.track_set_path(tr, NodePath(path))
	an.value_track_set_update_mode(tr, Animation.UPDATE_DISCRETE)
	return tr


## la curva per le chiavi [tempo, valore, tipo]: "urto" arriva in piena velocita' e si ferma, "passa" non rallenta
func _curva(k: Array) -> Array:
	var mi := []
	var mo := []
	for i in k.size():
		var a := 0.0
		var b := 0.0
		if i > 0 and i < k.size() - 1:
			var h0: float = k[i][0] - k[i - 1][0]
			var h1: float = k[i + 1][0] - k[i][0]
			var d0: float = (k[i][1] - k[i - 1][1]) / h0
			var d1: float = (k[i + 1][1] - k[i][1]) / h1
			if k[i][2] == "urto":
				a = d0 * 2.0
				b = clampf(a * 0.3, -absf(d1) * 2.5, absf(d1) * 2.5) if a * d1 > 0.0 else 0.0
			elif d0 * d1 > 0.0:
				a = (h0 + h1) * 3.0 / ((2.0 * h1 + h0) / d0 + (h1 + 2.0 * h0) / d1)
				if k[i][2] == "passa":
					a = signf(d0) * minf(maxf(absf(d0), absf(d1)) * 1.4, 2.8 * minf(absf(d0), absf(d1)))
				b = a
		mi.append(a)
		mo.append(b)
	return [k, mi, mo]


func _leggi(tr: Array, t: float) -> float:
	var k: Array = tr[0]
	if t <= k[0][0]:
		return k[0][1]
	for i in k.size() - 1:
		if t <= k[i + 1][0]:
			var d: float = k[i + 1][0] - k[i][0]
			var u: float = (t - k[i][0]) / d
			var u2 := u * u
			var u3 := u2 * u
			return k[i][1] * (2.0 * u3 - 3.0 * u2 + 1.0) + tr[2][i] * d * (u3 - 2.0 * u2 + u) + k[i + 1][1] * (3.0 * u2 - 2.0 * u3) + tr[1][i + 1] * d * (u3 - u2)
	return k[-1][1]


## [posizione (avanti, di lato), quota, inclinazione, quanto regge]
func _piede(passi: Dictionary, l: String, t: float, durata: float) -> Array:
	if passi.has("cammina"):
		const REGGE := 0.6
		var ph := fposmod(t / durata + 0.08 + (0.0 if l == "D" else 0.5), 1.0)
		var via := PASSO * REGGE * durata
		var davanti := Vector2(-0.02 if l == "D" else -0.1, 0.0) + via * 0.5
		if ph < REGGE:
			return [davanti - via * (ph / REGGE), 0.0, 0.0, 1.0]
		var u := (ph - REGGE) / (1.0 - REGGE)
		var alto := 0.26 if l == "D" else 0.05      # la sinistra striscia
		return [davanti - via * (1.0 - smoothstep(0.0, 1.0, u)), alto * pow(sin(PI * pow(u, 0.8)), 1.2), (28.0 if l == "D" else 34.0) * sin(TAU * u) * (1.0 - 0.4 * u), maxf(1.0 - smoothstep(0.0, 0.4, u), smoothstep(0.6, 1.0, u))]
	var dov: Vector2 = FERMO[l]
	for s: Array in passi.get(l, []):
		if t <= s[0]:
			break
		if t < s[1]:
			var u: float = (t - s[0]) / (s[1] - s[0])
			return [dov.lerp(s[2], smoothstep(0.0, 1.0, u)), float(s[3]) * pow(sin(PI * pow(u, 0.8)), 1.2), 24.0 * sin(TAU * u) * (1.0 - 0.4 * u), maxf(1.0 - smoothstep(0.0, 0.35, u), smoothstep(0.65, 1.0, u))]
		dov = s[2]
	return [dov, 0.0, 0.0, 1.0]


func _cuoci(an: Animation, durata: float, chiavi: Array, passi: Dictionary, giro: bool, giri := []) -> void:
	var kk := chiavi
	if giro:
		kk = []
		for g in [-1, 0, 1]:
			for k: Array in chiavi:
				kk.append([float(k[0]) + g * durata, k[1]])
	var tr := {}
	for c: String in MASSE:
		var l := []
		for k: Array in kk:
			l.append([float(k[0]), float((k[1] as Dictionary).get(c, 0.0)), str(k[2]) if k.size() > 2 else ""])
		tr[c] = _curva(l)
	var masse := MASSE.duplicate()
	if not giri.is_empty():      # la sbarra che gira in orizzontale: inclinazione e giro al posto dell'angolo
		for j in 2:
			var l := []
			for k: Array in giri:
				l.append([float(k[0]), float(k[1 + j]), str(k[3]) if k.size() > 3 else ""])
			tr["g%d" % j] = _curva(l)
			masse["g%d" % j] = [30.0, 0.85, 0.02]
	var x := {}
	var v := {}
	for c: String in masse:
		x[c] = _leggi(tr[c], 0.0)
		v[c] = 0.0
	# via le tracce vecchie delle articolazioni
	var nomi := _gradi(BASE).keys()
	for path: String in nomi:
		for q in [":rotation_degrees", ":quaternion"]:
			var i := an.find_track(NodePath(path + q), Animation.TYPE_VALUE)
			if i >= 0:
				an.remove_track(i)
	an.remove_track(an.find_track(^"Bacino:position", Animation.TYPE_VALUE))
	for i in an.get_track_count():      # chi resta oltre la nuova durata non serve
		for k in range(an.track_get_key_count(i) - 1, -1, -1):
			if an.track_get_key_time(i, k) > durata + 0.001:
				an.track_remove_key(i, k)
	an.length = durata
	var tracce := {}
	for path: String in nomi:
		tracce[path] = _discreta(an, path + (":quaternion" if path == SB and not giri.is_empty() else ":rotation_degrees"))
	var quota := _discreta(an, "Bacino:position")
	var n := int(roundf(durata / SIM))
	var primo := n * 2 if giro else 0
	var ogni := int(roundf(1.0 / FPS / SIM))
	for s in range(0, primo + n + 1):
		var t := s * SIM
		var tl := fposmod(t, durata) if giro else t
		var fine := 0.0 if giro else smoothstep(durata - 0.3, durata, t)
		var p := _mostro()
		for c: String in masse:
			var m: Array = masse[c]
			var tt := tl - float(m[2])
			var meta := _leggi(tr[c], fposmod(tt, durata) if giro else maxf(tt + ANTICIPO, 0.0))
			v[c] += ((meta - x[c]) * m[0] * m[0] - v[c] * 2.0 * float(m[1]) * float(m[0])) * SIM
			x[c] += v[c] * SIM
			p[c] = lerpf(x[c], _leggi(tr[c], durata), fine)
		# le gambe: il bacino non sale e non si allontana piu' di quanto permettono i piedi a terra
		var bac := Vector3(p["x"], p["q"], 0.0)
		var piedi := {"D": _piede(passi, "D", tl, durata), "S": _piede(passi, "S", tl, durata)}
		for giro_i in 12:
			for l: String in piedi:
				var f: Array = piedi[l]
				var lato := 0.24 if l == "D" else -0.24
				var cav := Vector3((f[0] as Vector2).x, CAVIGLIA + f[1], (f[0] as Vector2).y + lato)
				var d := bac + Vector3(0, -ANCA, lato) - cav
				var lung := (COSCIA + STINCO) * 0.99
				if d.length() > lung:
					bac -= d.normalized() * (d.length() - lung) * float(f[3])
		if s < primo or (s - primo) % ogni != 0 and s != primo + n:
			continue
		var out := t - primo * SIM
		p["q"] = bac.y
		var g := _gradi(p)
		for l: String in piedi:
			var f: Array = piedi[l]
			var lato := 0.24 if l == "D" else -0.24
			var d := Vector3((f[0] as Vector2).x, CAVIGLIA + f[1], (f[0] as Vector2).y + lato) - (bac + Vector3(0, -ANCA, lato))
			var fi := -atan2(d.z, -d.y)
			var giu := Vector2(d.x, -Vector2(d.y, d.z).length())      # nel piano della gamba
			var dist := clampf(giu.length(), 0.4, (COSCIA + STINCO) * 0.999)
			var dir := atan2(giu.x, -giu.y)
			var a1 := acos(clampf((COSCIA * COSCIA + dist * dist - STINCO * STINCO) / (2.0 * COSCIA * dist), -1.0, 1.0))
			var a2 := acos(clampf((STINCO * STINCO + dist * dist - COSCIA * COSCIA) / (2.0 * STINCO * dist), -1.0, 1.0))
			var cd := dir + a1      # il ginocchio sempre in avanti
			var sd := dir - a2
			var k := "Bacino/Coscia" + l
			g[k] = Vector3(rad_to_deg(fi), 0, rad_to_deg(cd))
			g[k + "/Stinco"] = Vector3(0, 0, rad_to_deg(sd - cd))
			var piano := (Basis(Vector3.RIGHT, fi) * Basis(Vector3.BACK, sd)).inverse() * Basis(Vector3.BACK, deg_to_rad(-float(f[2])))
			g[k + "/Stinco/Piede"] = piano.get_euler() * 180.0 / PI
			if float(f[3]) >= 1.0:
				var arriva := Vector2(COSCIA * sin(cd) + STINCO * sin(sd), -COSCIA * cos(cd) - STINCO * cos(sd))
				peggio = maxf(peggio, arriva.distance_to(giu))
		for path: String in nomi:
			if path == SB and not giri.is_empty():
				var a := deg_to_rad(p["g0"])
				var y := deg_to_rad(p["g1"])
				an.track_insert_key(tracce[path], out, Quaternion(Vector3.BACK, -deg_to_rad(p["ad"])) * Quaternion(Vector3.DOWN, Vector3(sin(a) * cos(y), -cos(a), sin(a) * sin(y)).normalized()))
			else:
				an.track_insert_key(tracce[path], out, g[path])
		an.track_insert_key(quota, out, bac)
