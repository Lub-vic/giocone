extends SceneTree
## Costruisce scenes/forge/mockup.tscn: la pianta del colpo al deposito, su TRE PIANI che si scendono e poi si risalgono
## nella fuga. Pareti, tubi, ganci, presse, nastri e deposito sono nodi da spostare in Godot: la logica (forge_mockup.gd)
## li legge per nome ("Muro*", "Canale*", "Gancio*", "Maglio*", "Nastro*", "Scala*", "Valvola*", "Tubo", "Manometri",
## "Deposito") e il piano dalla quota. Meta: "solo_fuga" / "solo_andata" (esiste solo in quella parte), "pianta"
## (ingombro di magli e nastri), "spinta" (nastri), "uscita" (scale: dove si arriva).
## godot --headless --path . -s res://scripts/forge_mockup_costruisci.gd -- --forza

const DOVE := "res://scenes/forge/mockup.tscn"
const Y1 := -8.0                  # piano delle presse
const Y2 := -16.0                 # piano del deposito
const DZ := -90.0                 # il piano del deposito sta oltre gli altri due (stessa pianta del primo mockup)

# il percorso del carburante, dalla scala al deposito (e due rami finti che finiscono nel nulla), nel piano del deposito
const VERO := [Vector2(-3, -11), Vector2(-3, -15), Vector2(4, -15), Vector2(4, -20), Vector2(-4, -20), Vector2(-4, -24), Vector2(0, -24), Vector2(0, -27)]
const FINTI := [[Vector2(-3, -15), Vector2(-7.5, -15), Vector2(-7.5, -19)], [Vector2(4, -20), Vector2(7.5, -20), Vector2(7.5, -25)]]

var r: Node3D
var ferro: StandardMaterial3D
var pietra: StandardMaterial3D
var suolo: StandardMaterial3D
var lava: StandardMaterial3D
var ghiaccio: StandardMaterial3D
var gomma: StandardMaterial3D


func _init() -> void:
	if ResourceLoader.exists(DOVE) and not OS.get_cmdline_user_args().has("--forza"):
		print("c'e' gia': -- --forza per rifarla")
		quit()
		return
	DirAccess.make_dir_recursive_absolute("res://scenes/forge")
	r = Node3D.new()
	r.name = "ForgeMockup"
	r.set_script(load("res://scripts/forge_mockup.gd"))
	ferro = _mat(Color(0.42, 0.37, 0.35), 0.0, 0.4)
	pietra = _mat(Color(0.36, 0.27, 0.25))
	suolo = _mat(Color(0.24, 0.2, 0.19))
	lava = _mat(Color(1.0, 0.36, 0.05), 1.6)
	ghiaccio = _mat(Color(0.45, 0.9, 1.0), 2.2)
	gomma = _mat(Color(0.1, 0.09, 0.09))
	_piano_colata()
	_piano_presse()
	_piano_deposito()
	_debito()
	var p := PackedScene.new()
	p.pack(r)
	print(DOVE, " ", error_string(ResourceSaver.save(p, DOVE)))
	quit()


# ------------------------------------------------------------------ piano 1: la colata
func _piano_colata() -> void:
	_cassa("Suolo", Vector3(0, -0.6, 8), Vector3(18, 1, 8), suolo)            # z 4..12
	_cassa("Suolo2", Vector3(0, -0.6, -8), Vector3(18, 1, 16), suolo)         # z -16..0
	_cassa("Suolo3", Vector3(0, -0.6, -24.5), Vector3(18, 1, 11), suolo)      # z -30..-19
	_cassa("Canale", Vector3(0, -0.75, 2), Vector3(18, 0.5, 4), lava)         # z 0..4
	_cassa("Canale2", Vector3(0, -0.75, -17.5), Vector3(18, 0.5, 3), lava)    # z -19..-16
	_luce("LuceCanale", Vector3(0, 1.0, 2), Color(1.0, 0.45, 0.1), 9.0, 2.2)
	_luce("LuceCanale2", Vector3(0, 1.0, -17.5), Color(1.0, 0.45, 0.1), 8.0, 1.8)
	_cassa("MuroO", Vector3(-9.3, 0.8, -9), Vector3(0.6, 2.6, 42), pietra)
	_cassa("MuroE", Vector3(9.3, 0.8, -9), Vector3(0.6, 2.6, 42), pietra)
	_cassa("MuroS", Vector3(0, 0.3, 12.3), Vector3(19, 1.6, 0.6), pietra)
	_cassa("MuroN", Vector3(0, 0.8, -30.3), Vector3(19, 2.6, 0.6), pietra)
	_cassa("MuroPilastro1", Vector3(-4.5, 0.8, -8.0), Vector3(1.4, 2.6, 1.4), pietra)
	_cassa("MuroPilastro2", Vector3(4.0, 0.8, -24.0), Vector3(1.4, 2.6, 1.4), pietra)
	_gancio("GancioNord", Vector3(0, 0, -0.8))
	_gancio("GancioSud", Vector3(0, 0, 5.0))
	# il secondo canale: all'andata si passa a ovest; nella fuga quel palo e' crollato e se ne usa uno a est
	_gancio("Gancio2Sud", Vector3(-5.0, 0, -14.8))
	_gancio("Gancio2Nord", Vector3(-5.0, 0, -20.2))
	_gancio("Gancio2SudFuga", Vector3(5.5, 0, -14.8), "solo_fuga")
	(r.get_node("Gancio2Sud") as Node).set_meta("solo_andata", true)
	_scala("Scala01", Vector3(6.0, 0, -28.0), Vector3(0, 0, 1.7))
	# le tre valvole del vapore: contro il Debito, alla fine
	for v: Array in [["Valvola0", Vector3(-6.5, 0, 9.5)], ["Valvola1", Vector3(6.5, 0, 9.5)], ["Valvola2", Vector3(0, 0, 11.2)]]:
		var n := Node3D.new()
		n.position = v[1]
		_metti(n, r, v[0])
		_figlio(n, "Colonna", _cil(0.22, 0.28, 1.3), ferro, Vector3(0, 0.65, 0))
		_figlio(n, "Volano", _toro(0.22, 0.42), ferro, Vector3(0, 1.4, 0))
		var spia := _figlio(n, "Spia", _sfera(0.12), _mat(Color(0.25, 0.04, 0.03)), Vector3(0, 1.75, 0))
		spia.name = "Spia"
	for p in [[-7.0, 8.0], [7.0, -5.0], [-7.0, -26.0]]:
		_fornace(Vector3(p[0], 0, p[1]))


# ------------------------------------------------------------------ piano 2: le presse
func _piano_presse() -> void:
	var y := Y1
	_cassa("SuoloB1", Vector3(0, y - 0.6, -43.5), Vector3(18, 1, 11), suolo)           # z -49..-38
	_cassa("SuoloB2", Vector3(-4.35, y - 0.6, -51), Vector3(9.3, 1, 4), suolo)         # z -53..-49, ovest
	_cassa("SuoloB3", Vector3(0, y - 0.6, -56), Vector3(18, 1, 6), suolo)              # z -59..-53
	_cassa("SuoloB4", Vector3(0, y - 0.6, -63), Vector3(15, 1, 8), suolo)              # z -67..-59 (fra le due lave)
	_cassa("SuoloB5", Vector3(0, y - 0.6, -74), Vector3(18, 1, 14), suolo)             # z -81..-67
	_cassa("CanaleEst", Vector3(4.65, y - 0.75, -51), Vector3(8.7, 0.5, 4), lava)      # la fossa a est
	_cassa("CanaleNastroE", Vector3(8.25, y - 0.75, -63), Vector3(1.5, 0.5, 8), lava)
	_cassa("CanaleNastroO", Vector3(-8.25, y - 0.75, -63), Vector3(1.5, 0.5, 8), lava)
	_luce("LuceCanaleEst", Vector3(4.6, y + 1.0, -51), Color(1.0, 0.45, 0.1), 8.0, 2.0)
	_luce("LuceNastri", Vector3(0, y + 3.0, -63), Color(1.0, 0.55, 0.25), 11.0, 1.4)
	_cassa("MuroBO", Vector3(-9.3, y + 0.8, -59.5), Vector3(0.6, 2.6, 44), pietra)
	_cassa("MuroBE", Vector3(9.3, y + 0.8, -59.5), Vector3(0.6, 2.6, 44), pietra)
	_cassa("MuroBS", Vector3(0, y + 0.8, -37.7), Vector3(19, 2.6, 0.6), pietra)
	_cassa("MuroBN", Vector3(0, y + 0.8, -81.3), Vector3(19, 2.6, 0.6), pietra)
	# il corridoio delle presse: a ovest pieno, a est la fossa
	_cassa("MuroPresseO", Vector3(-7.95, y + 0.8, -51), Vector3(2.7, 2.6, 14), pietra)
	_cassa("MuroDivisorio", Vector3(0, y + 0.8, -51), Vector3(0.6, 2.6, 14), pietra)
	for i in 3:
		var z: float = [-46.5, -51.0, -55.5][i]
		var m := Node3D.new()
		m.position = Vector3(-3.45, y, z)
		m.set_meta("pianta", Vector2(6.3, 2.2))
		_metti(m, r, "Maglio%d" % i)
		for s: float in [-1.0, 1.0]:
			_figlio(m, "Montante%d" % int(s + 1), _box(Vector3(0.4, 4.2, 0.4)), ferro, Vector3(3.0 * s, 2.1, 0))
		_figlio(m, "Trave", _box(Vector3(6.6, 0.4, 0.5)), ferro, Vector3(0, 4.3, 0))
		_figlio(m, "Testa", _box(Vector3(5.8, 1.1, 2.0)), ferro, Vector3(0, 2.8, 0))
		_figlio(m, "Incudine", _box(Vector3(5.8, 0.12, 2.0)), _mat(Color(0.5, 0.18, 0.08), 0.5), Vector3(0, 0.06, 0))
	# nella fuga il corridoio e' crollato: si passa sopra la fossa col rampino da un gancio caduto
	_cassa("MuroCrollo", Vector3(-3.45, y + 0.6, -58.4), Vector3(6.3, 2.2, 0.8), pietra)
	(r.get_node("MuroCrollo") as Node).set_meta("solo_fuga", true)
	_gancio("GancioCrollo", Vector3(4.5, y, -48.1), "solo_fuga")
	# i nastri: spingono verso la lava ai lati
	for q: Array in [["Nastro0", -61.5, 2.6], ["Nastro1", -65.5, -2.6]]:
		var n := Node3D.new()
		n.position = Vector3(0, y, q[1])
		n.set_meta("pianta", Vector2(15.0, 3.0))
		n.set_meta("spinta", Vector3(q[2], 0, 0))
		_metti(n, r, q[0])
		_figlio(n, "Fondo", _box(Vector3(15.0, 0.1, 3.0)), gomma, Vector3(0, 0.0, 0))
		for k in 12:
			_figlio(n, "Riga%d" % k, _box(Vector3(0.18, 0.04, 2.9)), ferro, Vector3(-7.5 + k * 1.25, 0.07, 0))
	# i manometri aprono la saracinesca verso la scala del deposito
	_cassa("MuroCancelloO", Vector3(-6.5, y + 0.8, -77), Vector3(5, 2.2, 0.6), pietra)
	_cassa("MuroCancelloE", Vector3(3.5, y + 0.8, -77), Vector3(11, 2.2, 0.6), pietra)
	_cassa("MuroSaracinesca", Vector3(-3, y + 0.6, -77), Vector3(2.0, 1.8, 0.3), ferro)
	var quadro := Node3D.new()
	quadro.position = Vector3(-6.0, y, -76.4)
	_metti(quadro, r, "Manometri")
	_figlio(quadro, "Piastra", _box(Vector3(3.4, 1.9, 0.2)), ferro, Vector3(0, 1.15, 0))
	for i in 3:
		var g := Node3D.new()
		g.position = Vector3(-1.05 + 1.05 * i, 1.25, 0.14)
		_metti(g, quadro, "Orologio%d" % i)
		var disco := _figlio(g, "Disco", _cil(0.45, 0.45, 0.08), _mat(Color(0.78, 0.72, 0.58)), Vector3.ZERO)
		disco.rotation.x = PI * 0.5
		_figlio(g, "Zona", _box(Vector3(0.1, 0.14, 0.02)), _mat(Color(0.2, 0.9, 0.3), 1.2), Vector3(0, 0.33, 0.06))
		var ago := Node3D.new()
		ago.position.z = 0.08
		_metti(ago, g, "Ago")
		_figlio(ago, "Lama", _box(Vector3(0.035, 0.38, 0.02)), _mat(Color(0.7, 0.08, 0.05), 0.5), Vector3(0, 0.17, 0))
		_figlio(g, "Spia", _sfera(0.08), _mat(Color(0.25, 0.04, 0.03)), Vector3(0, -0.62, 0.02))
	_luce("LuceQuadro", Vector3(-6, y + 2.4, -74.8), Color(1.0, 0.8, 0.5), 4.0, 1.4)
	_scala("Scala10", Vector3(0, y, -39.0), Vector3(0, 0, -1.7))
	_scala("Scala12", Vector3(-3.0, y, -79.6), Vector3(0, 0, 1.7))
	for p in [[7.0, -42.0], [-7.0, -71.0], [7.0, -79.0]]:
		_fornace(Vector3(p[0], y, p[1]))


# ------------------------------------------------------------------ piano 3: il deposito (la pianta del primo mockup)
func _piano_deposito() -> void:
	var y := Y2
	_cassa("SuoloC", Vector3(0, y - 0.6, -18 + DZ), Vector3(18, 1, 24), suolo)          # z -120..-96
	_cassa("MuroCO", Vector3(-9.3, y + 0.8, -18 + DZ), Vector3(0.6, 2.6, 25), pietra)
	_cassa("MuroCE", Vector3(9.3, y + 0.8, -18 + DZ), Vector3(0.6, 2.6, 25), pietra)
	_cassa("MuroCS", Vector3(0, y + 0.8, -6.0 + DZ), Vector3(19, 2.6, 0.6), pietra)
	_cassa("MuroCN", Vector3(0, y + 0.8, -30.3 + DZ), Vector3(19, 2.6, 0.6), pietra)
	for w in [[-1.0, -13.0, 0.5, 2.0], [1.0, -13.4, 4.0, 0.5], [-5.2, -17.2, 6.0, 0.5], [1.4, -17.4, 0.5, 2.2],
			[6.4, -17.0, 4.0, 0.5], [-1.4, -22.2, 7.0, 0.5], [6.0, -22.6, 0.5, 2.0], [-6.2, -22.0, 0.5, 4.0], [3.0, -25.6, 4.0, 0.5]]:
		_cassa("MuroInterno%d" % r.get_child_count(), Vector3(w[0], y + 0.5, w[1] + DZ), Vector3(w[2], 1.6, w[3]), pietra)
	var tubo := Path3D.new()
	var curva := Curve3D.new()
	for p: Vector2 in VERO:
		curva.add_point(Vector3(p.x, y + 0.16, p.y + DZ))
	tubo.curve = curva
	_metti(tubo, r, "Tubo")
	_tubazione("TuboVero", VERO, y)
	for i in [1, 2, 3, 4, 5, 6]:
		_luce("LuceTubo%d" % i, Vector3(VERO[i].x, y + 2.3, VERO[i].y + DZ), Color(1.0, 0.62, 0.35), 5.5, 0.9)
	for i in FINTI.size():
		_tubazione("TuboFinto%d" % i, FINTI[i], y)
	var dep := Node3D.new()
	dep.position = Vector3(0, y, -28 + DZ)
	_metti(dep, r, "Deposito")
	_figlio(dep, "Vasca", _cil(1.6, 1.9, 1.0), ferro, Vector3(0, 0.5, 0))
	_figlio(dep, "Carburante", _cil(0.55, 0.55, 1.3), ghiaccio, Vector3(0, 1.7, 0))
	for i in 3:
		var a := TAU * i / 3.0
		_figlio(dep, "Staffa%d" % i, _box(Vector3(0.14, 2.4, 0.14)), ferro, Vector3(cos(a) * 0.8, 1.4, sin(a) * 0.8))
	_luce("LuceDeposito", Vector3(0, y + 2.4, -27 + DZ), Color(0.4, 0.85, 1.0), 6.0, 2.4)
	_scala("Scala21", Vector3(-3.0, y, -7.2 + DZ), Vector3(0, 0, -1.7))
	for p in [[6.0, -13.0], [-7.0, -26.0], [7.0, -28.0]]:
		_fornace(Vector3(p[0], y, p[1] + DZ))


# ------------------------------------------------------------------ il Debito: per ora solo una sagoma (mockup)
func _debito() -> void:
	_luce("LuceDebito", Vector3(-3.5, 4.5, 6.0), Color(1.0, 0.45, 0.2), 9.0, 2.0)
	_luce("LuceDebito2", Vector3(3.5, 6.0, -0.5), Color(0.5, 0.65, 1.0), 9.0, 2.5)
	var debito := Node3D.new()
	debito.position = Vector3(0, -7.0, 2.0)
	debito.visible = false
	_metti(debito, r, "Debito")
	var cenere := _mat(Color(0.17, 0.13, 0.12))
	_figlio(debito, "Busto", _cil(2.3, 1.2, 4.2), cenere, Vector3(0, 2.4, 0))
	_figlio(debito, "Capo", _cil(0.45, 0.75, 1.1), cenere, Vector3(0.2, 5.0, 0.25)).rotation.z = 0.3
	for s in [-1.0, 1.0]:
		_figlio(debito, "Braccio%d" % int(s + 2), _cil(0.28, 0.6, 4.4), cenere, Vector3(2.5 * s, 2.3, 0.5)).rotation.z = 0.5 * s
	for i in 14:
		var k := _figlio(debito, "Rottame%d" % i, _box(Vector3(0.7, 0.18, 0.3)), ferro, Vector3(sin(i * 2.3) * 1.6, 1.0 + fmod(i * 0.77, 3.4), 1.0 + cos(i * 1.7) * 0.6))
		k.rotation = Vector3(i * 0.7, i * 1.9, i * 0.4)
	_figlio(debito, "Cuore", _sfera(0.34), _mat(Color(1.0, 0.5, 0.1), 3.0), Vector3(0, 3.0, 1.95))


# ------------------------------------------------------------------ pezzi
func _gancio(nome: String, pos: Vector3, meta := "") -> void:
	var palo := Node3D.new()
	palo.position = pos
	if meta != "":
		palo.set_meta(meta, true)
	_metti(palo, r, nome)
	_figlio(palo, "Palo", _cil(0.12, 0.16, 2.2), ferro, Vector3(0, 1.1, 0))
	_figlio(palo, "Anello", _toro(0.14, 0.24), _mat(Color(0.75, 0.8, 0.95), 0.6), Vector3(0, 2.3, 0))


## una scala: un pozzo scuro con i gradini e una lanterna; "uscita" = dove si arriva scendendo o salendo qui
func _scala(nome: String, pos: Vector3, uscita: Vector3) -> void:
	var n := Node3D.new()
	n.position = pos
	n.set_meta("uscita", uscita)
	_metti(n, r, nome)
	_figlio(n, "Pozzo", _box(Vector3(1.8, 0.05, 1.8)), _mat(Color(0.02, 0.015, 0.015)), Vector3(0, 0.0, 0))
	for k in 4:
		_figlio(n, "Gradino%d" % k, _box(Vector3(1.6, 0.12, 0.35)), pietra, Vector3(0, -0.15 - k * 0.2, -0.6 + k * 0.4))
	_luce("Lanterna" + nome, pos + Vector3(0.9, 2.0, 0), Color(1.0, 0.75, 0.45), 4.0, 1.2)


func _fornace(p: Vector3) -> void:
	_figlio(r, "Fornace%d" % r.get_child_count(), _box(Vector3(1.4, 0.8, 0.2)), lava, p + Vector3(0, 0.7, 0))
	_luce("LuceFornace%d" % r.get_child_count(), p + Vector3(0, 1.5, 0.6), Color(1.0, 0.4, 0.1), 7.0, 1.3)


func _metti(n: Node, padre: Node, nome: String) -> Node:
	n.name = nome
	padre.add_child(n)
	n.owner = r
	return n


func _figlio(padre: Node, nome: String, mesh: Mesh, m: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	_metti(mi, padre, nome)
	return mi


func _cassa(nome: String, pos: Vector3, misura: Vector3, m: Material) -> void:
	_figlio(r, nome, _box(misura), m, pos)


func _tubazione(nome: String, punti: Array, y: float) -> void:
	var g := Node3D.new()
	_metti(g, r, nome)
	for i in punti.size() - 1:
		var a := Vector3(punti[i].x, y + 0.16, punti[i].y + DZ)
		var b := Vector3(punti[i + 1].x, y + 0.16, punti[i + 1].y + DZ)
		var pezzo := _figlio(g, "Tratto%d" % i, _cil(0.14, 0.14, a.distance_to(b)), ferro, (a + b) * 0.5)
		pezzo.basis = RampinoUncino.verso(a, b).basis
		_figlio(g, "Giunto%d" % i, _sfera(0.22), ferro, b)


func _mat(col: Color, luce := 0.0, metallo := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.75
	m.metallic = metallo
	if luce > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = luce
	return m


func _luce(nome: String, pos: Vector3, col: Color, raggio: float, energia: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.omni_range = raggio
	l.light_energy = energia
	_metti(l, r, nome)


func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


func _cil(sopra: float, sotto: float, alto: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = sopra
	c.bottom_radius = sotto
	c.height = alto
	c.radial_segments = 8
	return c


func _sfera(raggio: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = raggio
	s.height = raggio * 2.0
	s.radial_segments = 10
	s.rings = 5
	return s


func _toro(dentro: float, fuori: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = dentro
	t.outer_radius = fuori
	return t
