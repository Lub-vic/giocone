extends SceneTree
## Costruisce IL FALCIATORE (boss del primo sigillo, Atto III) in scenes/falciatore/falciatore.tscn: pezzi = nodi, per le mosse poi.
## Il primo uomo del Cronotone: un medico della peste altissimo e cadaverico, usato dal tempo troppe volte. Becco di cuoio con due lenti
## d'ambra, orologio rotto sul petto, braccia che arrivano alle ginocchia, falce con il filo di ingranaggio, cartelle strappate cucite al cappotto.
## Stile dei colossi (forme scolpite irregolari, colore nei vertici, pelle dipinta). Guarda verso +X; la camera lo vede da -Z.
## Uso: godot --headless --path godot --script res://scripts/falciatore_costruisci.gd [-- --forza]

const OUT := "res://scenes/falciatore/falciatore.tscn"

const PANNO := Color(0.10, 0.10, 0.14)
const PANNO_2 := Color(0.15, 0.13, 0.13)
const PELLE := Color(0.34, 0.37, 0.43)
const LIVIDO := Color(0.23, 0.25, 0.31)
const CARNE := Color(0.25, 0.06, 0.08)
const OSSO := Color(0.55, 0.58, 0.64)
const CUOIO := Color(0.17, 0.10, 0.07)
const LEGNO := Color(0.17, 0.12, 0.08)
const CAPELLI := Color(0.06, 0.05, 0.05)
const FERRO := Color(0.17, 0.18, 0.20)
const METALLO := Color(0.40, 0.41, 0.43)
const RUGGINE := Color(0.27, 0.12, 0.05)
const LAMIERA := Color(0.33, 0.26, 0.08)
const OTTONE := Color(0.55, 0.40, 0.14)
const CROMO := Color(0.36, 0.37, 0.4)
const BIANCO := Color(0.62, 0.65, 0.72)
const L_AMBRA := Color(1.0, 0.55, 0.1)
const L_ORO := Color(1.0, 0.78, 0.25)

const TORACE := "Bacino/Vita/Torace"

var sh: Shader
var mats := {}
var root_n: Node3D
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	if FileAccess.file_exists(OUT) and not OS.get_cmdline_user_args().has("--forza"):
		print("C'e' gia' ", OUT, ": con -- --forza lo rifaccio (le modifiche fatte in Godot si perdono)")
		quit()
		return
	sh = load("res://shaders/disegno.gdshader")
	rng.seed = 29
	root_n = Node3D.new()
	root_n.name = "Falciatore"
	_corpo()
	_mosse()
	DirAccess.make_dir_recursive_absolute("res://scenes/falciatore")
	var ps := PackedScene.new()
	ps.pack(root_n)
	print("FALCIATORE salvato: ", error_string(ResourceSaver.save(ps, OUT)))
	root_n.free()
	quit()


# ------------------------------------------------------------------ forme (le stesse del Casellante)

func _nodo(padre: Node3D, nome: String, pos := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.name = nome
	n.position = pos
	padre.add_child(n, true)
	n.owner = root_n
	return n


## la forma base: anelli impilati lungo "punti", ognuno con i suoi raggi; "quadro" < 1 squadra la sezione, "rumore" la rovina
func _forma_libera(padre: Node3D, nome: String, punti: Array, raggi: Array, lati: int, c: Color, rumore := 0.08, quadro := 1.0) -> MeshInstance3D:
	var anelli: Array = []
	var rif := Vector3.RIGHT
	for i in punti.size():
		var t: Vector3 = ((punti[mini(i + 1, punti.size() - 1)] as Vector3) - (punti[maxi(i - 1, 0)] as Vector3)).normalized()
		if t.length() < 0.5:
			t = Vector3.UP
		var u := rif - t * rif.dot(t)
		if u.length() < 0.2:
			u = t.cross(Vector3.BACK)
		u = u.normalized()
		rif = u
		var v := u.cross(t).normalized()
		var r: Vector2 = raggi[i]
		var a: Array = []
		for k in lati:
			var ang := TAU * k / lati + (0.13 if quadro < 1.0 else 0.0)
			var cx := signf(cos(ang)) * pow(absf(cos(ang)), quadro)
			var cz := signf(sin(ang)) * pow(absf(sin(ang)), quadro)
			var j := 1.0 + rng.randf_range(-rumore, rumore)
			a.append((punti[i] as Vector3) + (u * cx * r.x + v * cz * r.y) * j)
		anelli.append(a)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var acceso := _tipo(c) == "acceso"
	var tri := func(a0: Vector3, a1: Vector3, a2: Vector3) -> void:
		var tono := 1.0 if acceso else rng.randf_range(0.82, 1.16)
		var col := Color(c.r * tono, c.g * tono, c.b * tono)
		for p: Vector3 in [a0, a1, a2]:
			st.set_color(col)
			st.set_uv(Vector2(p.x, p.y))
			st.set_uv2(Vector2(p.z, 0))
			st.add_vertex(p)
	for i in anelli.size() - 1:
		for k in lati:
			var k2 := (k + 1) % lati
			tri.call(anelli[i][k], anelli[i + 1][k], anelli[i + 1][k2])
			tri.call(anelli[i][k], anelli[i + 1][k2], anelli[i][k2])
	for fine in [0, anelli.size() - 1]:
		var centro := Vector3.ZERO
		for p: Vector3 in anelli[fine]:
			centro += p / lati
		for k in lati:
			if fine == 0:
				tri.call(centro, anelli[fine][k], anelli[fine][(k + 1) % lati])
			else:
				tri.call(centro, anelli[fine][(k + 1) % lati], anelli[fine][k])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = st.commit()
	mi.material_override = _mat(_tipo(c), c)
	padre.add_child(mi, true)
	mi.owner = root_n
	return mi


## tubo affusolato lungo una linea (arti, dita, cavi, costole, capelli)
func _asta(padre: Node3D, nome: String, punti: Array, spessori: Array, c: Color, lati := 7, rumore := 0.1) -> MeshInstance3D:
	var p: Array = []
	var r: Array = []
	for i in punti.size() - 1:
		for k in 3:
			var f := k / 3.0
			p.append((punti[i] as Vector3).lerp(punti[i + 1], f))
			var s := lerpf(spessori[i], spessori[i + 1], f)
			r.append(Vector2(s, s))
	p.append(punti[-1])
	r.append(Vector2(spessori[-1], spessori[-1]))
	return _forma_libera(padre, nome, p, r, lati, c, rumore)


## grumo: un ellissoide irregolare
func _grumo(padre: Node3D, nome: String, centro: Vector3, raggi: Vector3, c: Color, rumore := 0.16, lati := 10) -> MeshInstance3D:
	var p: Array = []
	var r: Array = []
	for i in 8:
		var a := PI * (i / 7.0) - PI * 0.5
		p.append(centro + Vector3(0, sin(a) * raggi.y, 0))
		var k := maxf(cos(a), 0.08)
		r.append(Vector2(raggi.x * k, raggi.z * k))
	return _forma_libera(padre, nome, p, r, lati, c, rumore)


## cassa di lamiera con gli spigoli smussati, storta quanto basta
func _cassa(padre: Node3D, nome: String, dim: Vector3, pos: Vector3, c: Color, rumore := 0.04) -> MeshInstance3D:
	var h := dim.y * 0.5
	var b := minf(minf(dim.x, dim.z), dim.y) * 0.12
	var w := Vector2(dim.x, dim.z) * 0.56
	var mi := _forma_libera(padre, nome, [Vector3(0, -h, 0), Vector3(0, -h + b, 0), Vector3(0, -h * 0.3, 0), Vector3(0, h * 0.35, 0), Vector3(0, h - b, 0), Vector3(0, h, 0)],
		[w * 0.85, w, w, w, w, w * 0.85], 14, c, rumore, 0.32)
	mi.position = pos
	return mi


## un ferro a punta che esce dalla pelle
func _spuntone(padre: Node3D, nome: String, pos: Vector3, dir: Vector3, lung: float, grosso: float, c: Color) -> void:
	var n := _nodo(padre, nome, pos)
	var d := dir.normalized()
	var s := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	_asta(n, "Punta", [Vector3.ZERO, d * lung * 0.55 + s * lung * 0.08, d * lung], [grosso, grosso * 0.5, 0.004], c, 5, 0.2)


## un brandello di stoffa che pende, sfrangiato in fondo
func _straccio(padre: Node3D, da: Vector3, lung: float, larg: float, c: Color) -> void:
	var fuori := Vector3(da.x, 0, da.z).normalized()
	var tang := Vector3(-fuori.z, 0, fuori.x)
	var punti := [da, da + fuori * 0.06 + Vector3(0, -lung * 0.45, 0), da + fuori * 0.14 + tang * rng.randf_range(-0.07, 0.07) + Vector3(0, -lung * 0.78, 0),
		da + fuori * 0.12 + tang * rng.randf_range(-0.1, 0.1) + Vector3(0, -lung, 0)]
	_forma_libera(padre, "Straccio", punti, [Vector2(larg, 0.025), Vector2(larg * 0.9, 0.02), Vector2(larg * 0.5, 0.016), Vector2(larg * 0.07, 0.008)], 6, c, 0.3)



func _mat(tipo: String, c := Color.WHITE) -> ShaderMaterial:
	var chiave := tipo + (c.to_html() if tipo == "acceso" else "")
	if not mats.has(chiave):
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("colori_vertici", true)
		m.set_shader_parameter("luce", tipo == "acceso")
		if tipo == "acceso":
			m.set_shader_parameter("col", c)      # le cose accese prendono il colore da qui, non dai vertici
		m.set_shader_parameter("trama", {"pelle": 0.2, "panno": 0.08, "ferro": 0.15, "liscio": 0.0, "acceso": 0.0}[tipo])
		m.set_shader_parameter("bordo_luce", Vector3.ZERO if tipo == "acceso" else Vector3(0.09, 0.11, 0.16))
		m.set_shader_parameter("boil", 0.004)
		# come la Cosa in gioco: luci vere con le ombre (chiaroscuro), i suoi colori appena leggibili al buio
		m.set_shader_parameter("mondo", 1.0)
		m.set_shader_parameter("luce_k", 1.9)
		m.set_shader_parameter("colori_propri", 0.05)
		m.set_shader_parameter("hero_glow", 0.0)
		m.set_shader_parameter("chiave", Vector3(0.85, 0.85, 0.95))      # luce neutra: niente rosso sulla pelle
		m.set_shader_parameter("filo", Vector3(0.0, 0.0, 0.0))
		mats[chiave] = m
	return mats[chiave]


func _tipo(c: Color) -> String:
	if c in [CARNE, OSSO, BIANCO]:
		return "pelle"
	if c in [PANNO, PANNO_2, CUOIO, LEGNO, CAPELLI, PELLE, LIVIDO]:
		return "panno"
	if c in [FERRO, METALLO, RUGGINE, LAMIERA, OTTONE, CROMO]:
		return "ferro"
	if c in [L_AMBRA, L_ORO]:
		return "acceso"
	return "liscio"


# ------------------------------------------------------------------ il corpo

func _corpo() -> void:
	var bac := _nodo(root_n, "Bacino", Vector3(0, 1.95, 0))
	var vita := _nodo(bac, "Vita", Vector3(0, 0.1, 0))
	var tor := _nodo(vita, "Torace", Vector3(0.04, 0.3, 0))
	tor.scale = Vector3(1.0, 1.28, 1.0)      # busto lungo e stretto: le braccia crescono con lui e arrivano alle ginocchia
	tor.rotation.z = -0.26          # curvo in avanti, come chi guarda sempre in basso
	vita.rotation.z = -0.1
	_bacino(bac)
	_gambe(bac)
	_busto(tor)
	_orologio(tor)
	_testa(tor)
	_braccio(tor, 1.0)
	_braccio(tor, -1.0)
	_cappotto(bac, tor)
	_cartelle(bac, tor)


func _bacino(bac: Node3D) -> void:
	_grumo(bac, "Anche", Vector3(0, 0.0, 0), Vector3(0.17, 0.15, 0.25), PANNO, 0.12)


func _gambe(bac: Node3D) -> void:
	for lato in [1.0, -1.0]:
		var nome := "D" if lato > 0.0 else "S"
		var co := _nodo(bac, "Coscia" + nome, Vector3(0, -0.05, 0.14 * lato))
		_asta(co, "Osso", [Vector3.ZERO, Vector3(0.06, -0.48, 0), Vector3(0.12, -0.95, 0)], [0.075, 0.06, 0.05], PANNO, 8, 0.12)
		var st := _nodo(co, "Stinco", Vector3(0.12, -0.95, 0))
		_asta(st, "Osso", [Vector3.ZERO, Vector3(-0.06, -0.47, 0), Vector3(-0.12, -0.93, 0)], [0.05, 0.042, 0.04], PANNO, 8, 0.12)
		var pie := _nodo(st, "Piede", Vector3(-0.12, -0.93, 0))
		_asta(pie, "Suola", [Vector3(-0.08, 0.0, 0), Vector3(0.18, -0.03, 0), Vector3(0.42, -0.06, 0)], [0.05, 0.05, 0.02], CUOIO, 6, 0.12)


## il busto e' di un cadavere: gabbia toracica lunga e stretta sotto il cappotto aperto, la colonna a gobba
func _busto(tor: Node3D) -> void:
	_forma_libera(tor, "Gabbia", [Vector3(0, -0.15, 0), Vector3(0.02, 0.1, 0), Vector3(0.04, 0.45, 0), Vector3(0.05, 0.8, 0), Vector3(0.04, 1.0, 0)],
		[Vector2(0.17, 0.2), Vector2(0.21, 0.25), Vector2(0.24, 0.28), Vector2(0.23, 0.3), Vector2(0.14, 0.2)], 10, LIVIDO, 0.07)
	for k in 6:
		var y := 0.1 + k * 0.13
		_asta(tor, "Costola", [Vector3(-0.04, y, 0.13), Vector3(0.22, y - 0.02, 0.1), Vector3(0.28, y - 0.04, 0.0), Vector3(0.22, y - 0.02, -0.1), Vector3(-0.04, y, -0.13)],
			[0.018, 0.022, 0.024, 0.022, 0.018], OSSO, 5, 0.1)
	# la colonna: nodi d'osso lungo la schiena curva
	for k in 8:
		_grumo(tor, "Vertebra", Vector3(-0.2 - sin(k * 0.45) * 0.04, -0.05 + k * 0.14, 0), Vector3(0.05, 0.05, 0.05), OSSO, 0.2, 6)


## l'orologio rotto sul petto: l'ora che si e' fermata sul suo corpo
func _orologio(tor: Node3D) -> void:
	var o := _nodo(tor, "Orologio", Vector3(0.3, 0.5, 0))
	o.scale = Vector3(1.0, 0.78, 1.0)
	_forma_libera(o, "Cassa", [Vector3(-0.02, 0, 0), Vector3(0.05, 0, 0)], [Vector2(0.2, 0.2), Vector2(0.2, 0.2)], 14, OTTONE, 0.04)
	_forma_libera(o, "Quadrante", [Vector3(0.05, 0, 0), Vector3(0.065, 0, 0)], [Vector2(0.17, 0.17), Vector2(0.17, 0.17)], 14, BIANCO, 0.03)
	_forma_libera(o, "Crepa", [Vector3(0.07, 0.12, -0.05), Vector3(0.075, 0.0, 0.0), Vector3(0.07, -0.13, 0.07)], [Vector2(0.01, 0.012), Vector2(0.012, 0.016), Vector2(0.008, 0.01)], 5, CAPELLI, 0.1)
	_asta(o, "Lancetta_ora", [Vector3(0.075, 0, 0), Vector3(0.085, 0.09, 0.07)], [0.012, 0.006], CAPELLI, 5, 0.05)
	_asta(o, "Lancetta_minuti", [Vector3(0.075, 0, 0), Vector3(0.09, -0.13, 0.06)], [0.01, 0.005], CAPELLI, 5, 0.05)
	_grumo(o, "Brace", Vector3(0.05, -0.1, -0.07), Vector3(0.03, 0.03, 0.03), L_AMBRA, 0.0, 6)      # dalla crepa filtra una luce d'ambra
	# la catena che lo regge al collo
	_asta(tor, "Catena", [Vector3(0.22, 0.75, 0.12), Vector3(0.28, 0.66, 0.1), Vector3(0.3, 0.7, 0.0), Vector3(0.28, 0.66, -0.1), Vector3(0.22, 0.75, -0.12)], [0.01, 0.01, 0.01, 0.01, 0.01], FERRO, 4, 0.05)


## il medico della peste: collo lungo, cappello a tesa larga, becco di cuoio e due lenti d'ambra nel buio
func _testa(tor: Node3D) -> void:
	var collo := _nodo(tor, "Collo", Vector3(0.06, 1.0, 0))
	collo.rotation.z = -0.2
	collo.scale = Vector3(1.0, 0.78, 1.0)      # la testa non si stira con il busto
	_asta(collo, "Tendini", [Vector3.ZERO, Vector3(0.03, 0.14, 0), Vector3(0.1, 0.3, 0)], [0.07, 0.055, 0.06], PELLE, 7, 0.14)
	var te := _nodo(collo, "Testa", Vector3(0.1, 0.32, 0))
	te.rotation.z = 0.3      # la testa si rialza sotto la tesa: lo sguardo d'ambra incontra quello di chi guarda
	_grumo(te, "Cranio", Vector3(0.0, 0.08, 0), Vector3(0.14, 0.17, 0.13), PELLE, 0.1)
	_forma_libera(te, "Cappuccio", [Vector3(-0.04, 0.0, 0), Vector3(-0.04, 0.12, 0), Vector3(-0.02, 0.26, 0), Vector3(0.02, 0.35, 0)], [Vector2(0.17, 0.17), Vector2(0.19, 0.19), Vector2(0.15, 0.15), Vector2(0.04, 0.04)], 9, PANNO, 0.1)
	_forma_libera(te, "Tesa", [Vector3(-0.02, 0.14, 0), Vector3(-0.02, 0.16, 0)], [Vector2(0.5, 0.5), Vector2(0.5, 0.5)], 13, CAPELLI, 0.1)
	for k in 9:      # brandelli di stoffa che pendono dalla tesa: non lasciano vedere bene il volto
		var a := TAU * k / 9.0
		_straccio(te, Vector3(cos(a) * 0.46, 0.14, sin(a) * 0.46), rng.randf_range(0.3, 0.6), 0.06, PANNO_2)
	_grumo(te, "Terzo_occhio", Vector3(0.14, 0.27, 0.0), Vector3(0.025, 0.035, 0.02), L_AMBRA, 0.0, 6)      # sulla fronte, un terzo occhio piccolo e fisso
	_forma_libera(te, "Becco", [Vector3(0.1, 0.02, 0), Vector3(0.3, -0.02, 0), Vector3(0.52, -0.1, 0), Vector3(0.7, -0.22, 0)], [Vector2(0.1, 0.1), Vector2(0.075, 0.07), Vector2(0.045, 0.04), Vector2(0.012, 0.012)], 8, CUOIO, 0.07)
	for lato in [1.0, -1.0]:
		_forma_libera(te, "Lente_bordo", [Vector3(0.11, 0.1, 0.075 * lato), Vector3(0.13, 0.1, 0.085 * lato)], [Vector2(0.065, 0.065), Vector2(0.065, 0.065)], 10, OTTONE, 0.03)
		_grumo(te, "Orbita", Vector3(0.125, 0.1, 0.085 * lato), Vector3(0.075, 0.075, 0.025), CAPELLI, 0.08, 8)      # occhiaia nera attorno alla lente
		_grumo(te, "Occhio", Vector3(0.14, 0.1 + (0.02 if lato > 0.0 else -0.01), 0.085 * lato), Vector3(0.038 if lato > 0.0 else 0.024, 0.05 if lato > 0.0 else 0.03, 0.02), L_AMBRA, 0.0, 8)      # uno grande e uno stretto: non guardano insieme
	# il tubo del respiratore: dal becco giu' al petto, come una trachea di cuoio e ferro
	_asta(te, "Tubo", [Vector3(0.38, -0.08, 0.04), Vector3(0.3, -0.35, 0.12), Vector3(0.12, -0.6, 0.1), Vector3(0.12, -0.9, 0.04)], [0.025, 0.025, 0.025, 0.02], FERRO, 6, 0.1)
	for k in 5:
		_grumo(te, "Rivetto", Vector3(0.14 + k * 0.09, 0.0 - k * 0.018, 0.0), Vector3(0.012, 0.012, 0.012), OTTONE, 0.0, 5)
	for lato in [1.0, -1.0]:
		_asta(te, "Laccio", [Vector3(0.0, 0.09, 0.14 * lato), Vector3(-0.2, 0.0, 0.1 * lato), Vector3(-0.28, -0.12, 0.03 * lato)], [0.012, 0.01, 0.008], CUOIO, 4, 0.08)


## le braccia arrivano alle ginocchia; dita lunghe, sottili e troppe falangi. La destra tiene la falce, la sinistra l'orologio da tasca
func _braccio(tor: Node3D, lato: float) -> void:
	var d := lato > 0.0
	var br := _nodo(tor, "BraccioD" if d else "BraccioS", Vector3(0.0, 0.92, 0.26 * lato))
	br.rotation = Vector3(0.12 * lato, 0, 0.1)
	_asta(br, "Omero", [Vector3(0, 0.0, 0), Vector3(0.06, -0.45, 0.04 * lato), Vector3(0.1, -0.92, 0.06 * lato)], [0.095, 0.07, 0.055], PELLE, 8, 0.12)
	var av := _nodo(br, "Avambraccio", Vector3(0.1, -0.92, 0.06 * lato))
	av.rotation.z = -0.3 if d else -0.15
	_asta(av, "Ulna", [Vector3.ZERO, Vector3(0.03, -0.45, 0.02 * lato), Vector3(0.05, -0.92, 0.03 * lato)], [0.06, 0.05, 0.042], PELLE, 8, 0.12)
	var ma := _nodo(av, "Mano", Vector3(0.05, -0.92, 0.03 * lato))
	_grumo(ma, "Palmo", Vector3(0.02, -0.08, 0), Vector3(0.05, 0.1, 0.07), PELLE, 0.1)
	for k in 4:
		var z := (-0.04 + k * 0.027) * lato
		_asta(ma, "Dito", [Vector3(0.03, -0.14, z), Vector3(0.06, -0.3, z * 1.1), Vector3(0.09, -0.5, z * 1.3)], [0.014, 0.011, 0.005], PELLE, 5, 0.1)
	_asta(ma, "Pollice", [Vector3(0.0, -0.05, -0.05 * lato), Vector3(0.1, -0.12, -0.07 * lato), Vector3(0.2, -0.16, -0.05 * lato)], [0.016, 0.012, 0.005], PELLE, 5, 0.1)
	if d:
		_falce(ma)
	else:
		_orologio_tasca(ma)


## l'asta e' piantata a terra, la lama in alto e' fatta con una ruota dentata: il filo sono denti d'ingranaggio
func _falce(ma: Node3D) -> void:
	var f := _nodo(ma, "Falce", Vector3(0.03, -0.1, 0))
	f.rotation.z = 0.5      # il manico resta quasi dritto nonostante il braccio inclinato
	f.scale = Vector3(1.0, 0.78, 1.0)
	_asta(f, "Manico", [Vector3(-0.05, -0.7, 0), Vector3(-0.03, 0.4, 0), Vector3(0.0, 1.9, 0), Vector3(0.0, 3.4, 0)], [0.045, 0.045, 0.04, 0.036], OSSO, 7, 0.08)
	_forma_libera(f, "Lama", [Vector3(0.0, 3.4, 0), Vector3(0.25, 3.58, 0), Vector3(0.62, 3.56, 0), Vector3(0.98, 3.3, 0), Vector3(1.22, 2.95, 0)],
		[Vector2(0.09, 0.016), Vector2(0.13, 0.02), Vector2(0.12, 0.018), Vector2(0.08, 0.012), Vector2(0.012, 0.006)], 6, METALLO, 0.06)
	for k in 8:
		var u := (k + 0.5) / 8.0
		var p := Vector3(0.12 + 1.0 * u, 3.4 + 0.2 * sin(u * PI * 0.85) - 0.3 * u * u, 0)
		_spuntone(f, "Dente", p + Vector3(0, -0.07, 0), Vector3(0.15, -1.0, 0), 0.1, 0.016, OTTONE)
	_grumo(f, "Perno", Vector3(0.14, 3.42, 0.0), Vector3(0.06, 0.06, 0.06), OTTONE, 0.05, 8)
	_asta(f, "Anello", [Vector3(0.0, 2.2, 0), Vector3(0.0, 2.18, 0.05)], [0.04, 0.04], FERRO, 6, 0.06)


## nella sinistra, appeso a una catena sottile, l'orologio da tasca che il Cronotone gli ha tolto: oscilla
func _orologio_tasca(ma: Node3D) -> void:
	var c := _nodo(ma, "Orologio", Vector3(0.07, -0.5, 0))
	_asta(c, "Catena", [Vector3(0, 0.5, 0), Vector3(0.0, 0.2, 0.0), Vector3(0.0, 0.0, 0)], [0.008, 0.008, 0.008], FERRO, 4, 0.05)
	_forma_libera(c, "Cassa", [Vector3(0, -0.02, -0.04), Vector3(0, -0.02, 0.04)], [Vector2(0.09, 0.09), Vector2(0.09, 0.09)], 12, OTTONE, 0.04)
	_grumo(c, "Luce", Vector3(0.0, -0.02, 0.045), Vector3(0.05, 0.05, 0.01), L_ORO, 0.0, 8)


## il cappotto da medico della peste, nero e fradicio, lungo fino alle caviglie: spalle strette, orlo a brandelli
func _cappotto(bac: Node3D, tor: Node3D) -> void:
	var p: Array = []
	var r: Array = []
	for i in 6:
		var y := 0.25 - i * 0.27
		p.append(Vector3(-0.02 * i, y, 0))
		r.append(Vector2(0.23 + 0.022 * i, 0.26 + 0.03 * i))
	_forma_libera(bac, "Cappotto", p, r, 12, PANNO, 0.1)
	for k in 14:
		var a := TAU * k / 14.0
		var da := Vector3(cos(a) * 0.45, -1.1, sin(a) * 0.5)
		_straccio(bac, da, rng.randf_range(0.2, 0.5), rng.randf_range(0.05, 0.1), PANNO_2)
	# le spalle: due spioventi di stoffa e un bavero alto
	for lato in [1.0, -1.0]:
		_forma_libera(tor, "Spalla", [Vector3(-0.05, 0.98, 0.1 * lato), Vector3(0.0, 0.94, 0.28 * lato), Vector3(0.05, 0.78, 0.36 * lato)], [Vector2(0.09, 0.07), Vector2(0.11, 0.08), Vector2(0.06, 0.05)], 8, PANNO, 0.1)
	_forma_libera(tor, "Bavero", [Vector3(-0.12, 0.95, 0), Vector3(-0.1, 1.12, 0), Vector3(0.0, 1.18, 0)], [Vector2(0.2, 0.3), Vector2(0.18, 0.26), Vector2(0.1, 0.12)], 10, PANNO, 0.12)


## le cartelle del Sanatorio: fogli strappati cuciti al cappotto con filo nero, uno per ogni nome che ha portato via
func _cartelle(bac: Node3D, tor: Node3D) -> void:
	for k in 9:
		var a := TAU * k / 9.0 + 0.3
		var y := 0.0 - rng.randf_range(0.0, 0.9)
		var da := Vector3(cos(a) * (0.38 - y * 0.05), y, sin(a) * (0.44 - y * 0.05))
		_straccio(bac, da, rng.randf_range(0.28, 0.5), rng.randf_range(0.07, 0.11), BIANCO)
	for k in 3:
		_straccio(tor, Vector3(0.18, 0.2 + k * 0.28, -0.22 + k * 0.2), rng.randf_range(0.25, 0.4), 0.09, BIANCO)


# ------------------------------------------------------------------ le mosse
## ogni posa e' uno scarto in gradi sui nodi (z = avanti/indietro, x = di lato) e uno spostamento "q" del bacino in metri
const PERCORSI := {"v": "Bacino/Vita", "t": "Bacino/Vita/Torace", "c": "Bacino/Vita/Torace/Collo", "h": "Bacino/Vita/Torace/Collo/Testa",
	"bd": "Bacino/Vita/Torace/BraccioD", "ad": "Bacino/Vita/Torace/BraccioD/Avambraccio", "bs": "Bacino/Vita/Torace/BraccioS",
	"as": "Bacino/Vita/Torace/BraccioS/Avambraccio", "cd": "Bacino/CosciaD", "sd": "Bacino/CosciaD/Stinco", "cs": "Bacino/CosciaS",
	"ss": "Bacino/CosciaS/Stinco", "fal": "Bacino/Vita/Torace/BraccioD/Avambraccio/Mano/Falce",
	"or": "Bacino/Vita/Torace/BraccioS/Avambraccio/Mano/Orologio"}
var _base := {}


func _mosse() -> void:
	for k: String in PERCORSI:
		_base[k] = (root_n.get_node(PERCORSI[k]) as Node3D).rotation
	var ap := AnimationPlayer.new()
	ap.name = "Mosse"
	root_n.add_child(ap)
	ap.owner = root_n
	var lib := AnimationLibrary.new()
	var V3 := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z)
	# attesa: respira piano, l'orologio da tasca oscilla, il capo ciondola
	lib.add_animation("attesa", _anim(2.8, true, [
		[0.0, {"t": V3.call(0, 0, 0), "h": V3.call(0, 0, 0), "or": V3.call(0, 0, 12), "bd": V3.call(0, 0, 2), "bs": V3.call(0, 0, -2), "q": V3.call(0, 0, 0)}],
		[0.7, {"t": V3.call(0, 0, -2), "h": V3.call(0, 6, 5), "or": V3.call(0, 0, -10), "bd": V3.call(0, 0, 4), "bs": V3.call(0, 0, -3), "q": V3.call(0, 0.02, 0)}],
		[1.4, {"t": V3.call(0, 0, -3.5), "h": V3.call(0, 10, 8), "or": V3.call(0, 0, 12), "bd": V3.call(0, 0, 2), "bs": V3.call(0, 0, 0), "q": V3.call(0, 0.03, 0)}],
		[2.1, {"t": V3.call(0, 0, -1.5), "h": V3.call(0, -6, 2), "or": V3.call(0, 0, -10), "bd": V3.call(0, 0, 0), "bs": V3.call(0, 0, -3), "q": V3.call(0, 0.01, 0)}]]))
	# cammina: passo lungo e lento, il busto dondola
	lib.add_animation("cammina", _anim(1.4, true, [
		[0.0, {"cd": V3.call(0, 0, 30), "sd": V3.call(0, 0, -6), "cs": V3.call(0, 0, -24), "ss": V3.call(0, 0, -38), "bd": V3.call(0, 0, -10), "bs": V3.call(0, 0, 10), "t": V3.call(0, 4, -3), "q": V3.call(0, 0, 0)}],
		[0.35, {"cd": V3.call(0, 0, 4), "sd": V3.call(0, 0, -52), "cs": V3.call(0, 0, 4), "ss": V3.call(0, 0, -4), "bd": V3.call(0, 0, 0), "bs": V3.call(0, 0, 0), "t": V3.call(0, 0, -5), "q": V3.call(0, 0.06, 0)}],
		[0.7, {"cd": V3.call(0, 0, -24), "sd": V3.call(0, 0, -38), "cs": V3.call(0, 0, 30), "ss": V3.call(0, 0, -6), "bd": V3.call(0, 0, 10), "bs": V3.call(0, 0, -10), "t": V3.call(0, -4, -3), "q": V3.call(0, 0, 0)}],
		[1.05, {"cd": V3.call(0, 0, 4), "sd": V3.call(0, 0, -4), "cs": V3.call(0, 0, 4), "ss": V3.call(0, 0, -52), "bd": V3.call(0, 0, 0), "bs": V3.call(0, 0, 0), "t": V3.call(0, 0, -5), "q": V3.call(0, 0.06, 0)}]]))
	# la mezzaluna: la falce va dietro la schiena, sale, poi taglia un arco enorme davanti
	lib.add_animation("taglio", _anim(2.2, false, [
		[0.0, {}],
		[0.6, {"q": V3.call(-0.25, 0, 0), "v": V3.call(0, 0, 8), "t": V3.call(0, 0, 16), "h": V3.call(0, 0, -14), "bd": V3.call(0, 0, -70), "ad": V3.call(0, 0, -30), "fal": V3.call(0, 0, 116), "bs": V3.call(0, 0, 25), "cd": V3.call(0, 0, 14), "cs": V3.call(0, 0, -12)}],
		[0.9, {"q": V3.call(-0.35, 0.08, 0), "v": V3.call(0, 0, 10), "t": V3.call(0, 0, 20), "h": V3.call(0, 0, -16), "bd": V3.call(0, 0, -160), "ad": V3.call(0, 0, -25), "fal": V3.call(0, 0, 230), "bs": V3.call(0, 0, 30), "cd": V3.call(0, 0, 16), "cs": V3.call(0, 0, -14)}],
		[1.05, {"q": V3.call(0.7, -0.14, 0), "v": V3.call(0, 0, -14), "t": V3.call(0, 0, -24), "h": V3.call(0, 0, -6), "bd": V3.call(0, 0, 105), "ad": V3.call(0, 0, 14), "fal": V3.call(0, 0, 179), "bs": V3.call(0, 0, -30), "cd": V3.call(0, 0, 44), "sd": V3.call(0, 0, -12), "cs": V3.call(0, 0, -34), "ss": V3.call(0, 0, -22)}],
		[1.3, {"q": V3.call(0.78, -0.16, 0), "v": V3.call(0, 0, -16), "t": V3.call(0, 0, -28), "bd": V3.call(0, 0, 118), "ad": V3.call(0, 0, 20), "fal": V3.call(0, 0, 116), "bs": V3.call(0, 0, -34), "cd": V3.call(0, 0, 46), "cs": V3.call(0, 0, -36), "ss": V3.call(0, 0, -24)}],
		[2.2, {}]]))
	# il salto nel tempo: si accovaccia, scatta indietro e atterra dove era tre secondi prima
	lib.add_animation("salto", _anim(1.8, false, [
		[0.0, {}],
		[0.45, {"q": V3.call(0, -0.55, 0), "v": V3.call(0, 0, -14), "t": V3.call(0, 0, -14), "h": V3.call(0, 0, -6), "cd": V3.call(0, 0, 60), "sd": V3.call(0, 0, -110), "cs": V3.call(0, 0, 60), "ss": V3.call(0, 0, -110), "bd": V3.call(0, 0, 25), "bs": V3.call(0, 0, 25)}],
		[0.62, {"q": V3.call(-1.0, 0.5, 0), "v": V3.call(0, 0, 8), "t": V3.call(0, 0, 14), "h": V3.call(0, 0, 18), "cd": V3.call(0, 0, -12), "sd": V3.call(0, 0, -6), "cs": V3.call(0, 0, -12), "ss": V3.call(0, 0, -6), "bd": V3.call(0, 0, -50), "bs": V3.call(0, 0, -50)}],
		[0.9, {"q": V3.call(-1.9, -0.1, 0), "v": V3.call(0, 0, -8), "t": V3.call(0, 0, -10), "cd": V3.call(0, 0, 50), "sd": V3.call(0, 0, -80), "cs": V3.call(0, 0, 40), "ss": V3.call(0, 0, -70), "bd": V3.call(0, 0, 20), "bs": V3.call(0, 0, 20)}],
		[1.3, {"q": V3.call(-1.9, 0, 0), "h": V3.call(0, 8, 4)}],
		[1.8, {"q": V3.call(-1.9, 0, 0)}]]))
	# le cartelle: le braccia si aprono, la testa si rovescia all'indietro e tutto trema; i fogli cuciti sul cappotto si alzano
	lib.add_animation("cartelle", _anim(1.2, true, [
		[0.0, {"t": V3.call(2, 3, 22), "c": V3.call(0, 0, -10), "h": V3.call(0, 8, -40), "bd": V3.call(-78, 0, -12), "bs": V3.call(78, 0, -12), "ad": V3.call(0, 0, 10), "as": V3.call(0, 0, 10), "q": V3.call(0, 0.04, 0)}],
		[0.3, {"t": V3.call(-2, -3, 24), "c": V3.call(0, 0, -12), "h": V3.call(0, -8, -44), "bd": V3.call(-84, 0, -8), "bs": V3.call(84, 0, -8), "ad": V3.call(0, 0, 6), "as": V3.call(0, 0, 6), "q": V3.call(0, 0.07, 0)}],
		[0.6, {"t": V3.call(2, 3, 22), "c": V3.call(0, 0, -10), "h": V3.call(0, 8, -40), "bd": V3.call(-76, 0, -14), "bs": V3.call(76, 0, -14), "ad": V3.call(0, 0, 12), "as": V3.call(0, 0, 12), "q": V3.call(0, 0.04, 0)}],
		[0.9, {"t": V3.call(-2, -3, 25), "c": V3.call(0, 0, -12), "h": V3.call(0, -8, -46), "bd": V3.call(-86, 0, -6), "bs": V3.call(86, 0, -6), "ad": V3.call(0, 0, 4), "as": V3.call(0, 0, 4), "q": V3.call(0, 0.08, 0)}]]))
	# la fine: rinculo, in ginocchio, e poi cade in avanti
	lib.add_animation("morte", _anim(3.4, false, [
		[0.0, {}],
		[0.5, {"t": V3.call(0, 0, 26), "h": V3.call(0, 0, -32), "bd": V3.call(-34, 0, 10), "bs": V3.call(34, 0, 10), "q": V3.call(-0.2, 0, 0)}],
		[1.3, {"q": V3.call(-0.1, -0.85, 0), "cd": V3.call(0, 0, 85), "sd": V3.call(0, 0, -150), "cs": V3.call(0, 0, 85), "ss": V3.call(0, 0, -150), "t": V3.call(0, 0, -22), "h": V3.call(0, 0, 32), "bd": V3.call(0, 0, 14), "bs": V3.call(0, 0, 14)}],
		[2.3, {"q": V3.call(0.35, -1.15, 0), "cd": V3.call(0, 0, 85), "sd": V3.call(0, 0, -150), "cs": V3.call(0, 0, 85), "ss": V3.call(0, 0, -150), "v": V3.call(0, 0, -30), "t": V3.call(0, 0, -70), "h": V3.call(0, 0, 44), "bd": V3.call(0, 0, 55), "bs": V3.call(0, 0, 42)}],
		[3.4, {"q": V3.call(0.4, -1.2, 0), "cd": V3.call(0, 0, 85), "sd": V3.call(0, 0, -150), "cs": V3.call(0, 0, 85), "ss": V3.call(0, 0, -150), "v": V3.call(0, 0, -30), "t": V3.call(0, 0, -72), "h": V3.call(0, 0, 46), "bd": V3.call(0, 0, 58), "bs": V3.call(0, 0, 44)}]]))
	ap.add_animation_library("", lib)


func _anim(durata: float, gira: bool, chiavi: Array) -> Animation:
	var an := Animation.new()
	an.length = durata
	an.loop_mode = Animation.LOOP_LINEAR if gira else Animation.LOOP_NONE
	var tr := {}
	for k: String in PERCORSI:
		var i := an.add_track(Animation.TYPE_VALUE)
		an.track_set_path(i, PERCORSI[k] + ":rotation")
		an.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC)
		tr[k] = i
	var qi := an.add_track(Animation.TYPE_VALUE)
	an.track_set_path(qi, "Bacino:position")
	an.track_set_interpolation_type(qi, Animation.INTERPOLATION_CUBIC)
	for kk in chiavi:
		var t: float = kk[0]
		var p: Dictionary = kk[1]
		for k: String in PERCORSI:
			var d: Vector3 = p.get(k, Vector3.ZERO)
			an.track_insert_key(tr[k], t, (_base[k] as Vector3) + d * (PI / 180.0))
		var q: Vector3 = p.get("q", Vector3.ZERO)
		an.track_insert_key(qi, t, Vector3(0, 1.95, 0) + q)
	return an
