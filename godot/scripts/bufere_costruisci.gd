extends SceneTree
## crea scenes/bufere/cutscene.tscn (rilanciarlo cancella i ritocchi fatti in Godot):
##   Godot --headless --path godot --script res://scripts/bufere_costruisci.gd
## il vicolo corre lungo Z: la parte vuota (dove arrivano le Bufere) e' attorno a z=0, i discepoli in fondo a z=-8

const DURATA := 24.0
# i tempi qui sotto sono scritti "larghi"; RITMO stringe voli e capriole e lascia quasi interi pose e primi piani:
# [tempo scritto, tempo vero]
const RITMO := [[0.0, 0.0], [1.2, 1.0], [1.45, 1.15], [2.85, 1.9], [4.4, 3.4], [5.4, 4.4], [5.5, 4.5], [6.2, 4.9], [8.2, 6.7],
	[9.2, 7.7], [11.3, 9.0], [12.6, 10.3], [13.8, 11.4], [15.4, 12.7], [17.6, 14.7], [19.15, 15.55], [19.85, 16.1], [20.95, 16.7],
	[21.3, 17.0], [24.0, 19.4]]
const SCATTO := 0.13      # quanto (in tempo scritto) dura il passaggio da una posa all'altra: mosse secche, pose tenute
# dove atterra ognuna, separate: poi al cambio di inquadratura si ritrovano di profilo
const ATTERRA := {"Pioggia": Vector3(1.5, 0, 0), "Tuono": Vector3(0, 0, 0), "Lampo": Vector3(-1.5, 0, 0)}
const VENTRE := 0.65      # attorno a che altezza si fa la capriola
# le tre stanno su una stessa linea, di traverso al vicolo: sfalsate le fa vedere solo la camera, di sbieco
const POSTO := {"Pioggia": Vector3(0.85, 0, 0), "Tuono": Vector3(0, 0, 0), "Lampo": Vector3(-0.85, 0, 0)}
const SBIECO := 0.7      # di quanto la camera gira dal puro profilo verso il davanti

var radice: Node3D
var anim := Animation.new()
var caso := RandomNumberGenerator.new()
var chiavi := {}          # percorso -> [[tempo, valore]]
var scatti_dir := {}      # percorso -> true se discreta


func _initialize() -> void:
	_run.call_deferred()


func _ritmo(t: float) -> float:
	for i in range(1, RITMO.size()):
		if t <= RITMO[i][0]:
			return remap(t, RITMO[i - 1][0], RITMO[i][0], RITMO[i - 1][1], RITMO[i][1])
	return t - RITMO[-1][0] + RITMO[-1][1]


func _metti(n: Node, padre: Node, nome: String) -> Node:
	n.name = nome
	padre.add_child(n, true)
	n.owner = radice
	return n


func _gruppo(nome: String, padre: Node = null, p := Vector3.ZERO) -> Node3D:
	var n: Node3D = _metti(Node3D.new(), padre if padre else radice, nome)
	n.position = p
	return n


func _k(nodo: Node, prop: String, t: float, v: Variant, scatto := false) -> void:
	var path := "%s:%s" % [radice.get_path_to(nodo), prop]
	if not chiavi.has(path):
		chiavi[path] = []
		scatti_dir[path] = scatto
	(chiavi[path] as Array).append([t, v])


func _vede(nodo: Node3D, da: float, a: float) -> void:
	if da > 0.0:
		_k(nodo, "visible", 0.0, false, true)
	_k(nodo, "visible", da, true, true)
	if a < DURATA:
		_k(nodo, "visible", a, false, true)


func _mat(c: String, luce := 0.0, alfa := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(Color(c), alfa)
	m.roughness = 1.0
	if luce > 0.0:
		m.emission_enabled = true
		m.emission = Color(c)
		m.emission_energy_multiplier = luce
	if alfa < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _pezzo(padre: Node, mesh: Mesh, m: Material, p: Vector3, giro := Vector3.ZERO, nome := "Pezzo") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	_metti(mi, padre, nome)
	mi.position = p
	mi.rotation = giro
	return mi


func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


func _palla(r: float) -> SphereMesh:
	var b := SphereMesh.new()
	b.radius = r
	b.height = r * 2.0
	b.radial_segments = 8
	b.rings = 5
	return b


func _luce(padre: Node, nome: String, p: Vector3, c: String, e: float, r: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color(c)
	l.light_energy = e
	l.omni_range = r
	_metti(l, padre, nome)
	l.position = p
	return l


func _fumo(padre: Node, m: Material, quanti: int, r: float, alto: float) -> void:
	for i in quanti:
		_pezzo(padre, _palla(caso.randf_range(r * 0.2, r * 0.42)), m,
			Vector3(caso.randf_range(-r, r), caso.randf_range(0, alto), caso.randf_range(-r, r) * 0.5), Vector3.ZERO, "Sbuffo")


func _saetta(padre: Node, m: Material, a: Vector3, b: Vector3, sp: float, scarto: float) -> void:
	var prima := a
	for i in range(1, 13):
		var p := a.lerp(b, i / 12.0)
		if i < 12:
			p += Vector3(caso.randf_range(-scarto, scarto), 0, caso.randf_range(-scarto, scarto) * 0.4)
		var d := p - prima
		var s := _pezzo(padre, _box(sp, d.length(), sp), m, (p + prima) / 2.0, Vector3.ZERO, "Tratto")
		s.basis = Basis(Quaternion(Vector3.UP, d.normalized()))
		prima = p


func _figura(tipo: String, padre: Node, nome: String) -> Node3D:
	var n: Node3D = (load("res://scenes/personaggi/inquieti/%s.tscn" % tipo) as PackedScene).instantiate()
	_metti(n, padre, nome)
	return n


func _parte(f: Node3D, nome: String) -> Node3D:
	return f.find_child(nome, true, false) as Node3D


## chiavi delle braccia (e della testa) di una figura: [[t, sx, dx, testa], ...]
func _posa(f: Node3D, righe: Array) -> void:
	var prima: Array = []
	for r: Array in righe:
		if not prima.is_empty() and r[0] - prima[0] > SCATTO * 1.5:      # la posa di prima si tiene fino all'ultimo
			_k(_parte(f, "Braccio_sx"), "rotation", r[0] - SCATTO, prima[1])
			_k(_parte(f, "Braccio_dx"), "rotation", r[0] - SCATTO, prima[2])
			if r.size() > 3 and prima.size() > 3:
				_k(_parte(f, "Testa"), "rotation", r[0] - SCATTO, prima[3])
		prima = r
		_k(_parte(f, "Braccio_sx"), "rotation", r[0], r[1])
		_k(_parte(f, "Braccio_dx"), "rotation", r[0], r[2])
		if r.size() > 3:
			_k(_parte(f, "Testa"), "rotation", r[0], r[3])


## una Bufera: il nodo si sposta, "Giro" fa le capriole attorno al ventre
func _bufera(nome: String, tipo: String) -> Dictionary:
	var n := _gruppo(nome, null, POSTO[nome])
	var giro := _gruppo("Giro", n, Vector3(0, VENTRE, 0))
	var f := _figura(tipo, giro, "Figura")
	f.position = Vector3(0, -VENTRE, 0)
	f.rotation.y = PI
	var arma := _parte(f, "Arma")
	_k(arma, "visible", 0.0, false, true)
	return {"n": n, "giro": giro, "f": f, "arma": arma}


func _scena_fissa() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("2a2830")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("8a8698")
	e.ambient_light_energy = 0.7
	e.fog_enabled = true
	e.fog_light_color = Color("46424e")
	e.fog_density = 0.03
	e.glow_enabled = true
	e.adjustment_enabled = true      # colori piu' spenti e duri
	e.adjustment_saturation = 0.78
	e.adjustment_contrast = 1.12
	we.environment = e
	_metti(we, radice, "Cielo")
	var sole := DirectionalLight3D.new()
	sole.light_energy = 0.7
	sole.shadow_enabled = true
	_metti(sole, radice, "Luna")
	sole.rotation = Vector3(-0.8, 0.5, 0)

	var v := _gruppo("Luci")
	for lato: float in [-1.0, 1.0]:
		_luce(v, "Lanterna%d" % int(lato + 2), Vector3(lato * 2.4, 2.2, -2.0), "ffa860", 1.2, 5.0)
		_luce(v, "LanternaFondo%d" % int(lato + 2), Vector3(lato * 2.4, 2.2, -8.5), "ffa860", 1.4, 5.5)
	# la via vera di Vespra attorno, per l'editor e per F6 (in gioco si toglie: c'e' il mondo)
	var vista := VistaMondo.new()
	vista.raggio_blocchi = 2
	vista.nomi = false
	_metti(vista, radice, "Anteprima")


## i discepoli si azzuffano in fondo; al lancio delle lame scappano
func _rissa() -> void:
	var g := _gruppo("Rissa")
	for i in 12:
		var lato := -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(lato * 0.35 + ((i / 2) % 3 - 1) * 1.5, 0, -7.0 - (i / 2) * 0.55)
		var n := _figura("contadino" if i % 2 == 0 else "fabbro", g, "Discepolo%d" % i)
		n.position = p
		n.rotation.y = -lato * PI / 2.0
		var braccio := _parte(n, "Braccio_dx")
		braccio.rotation.x = -1.6
		var t := caso.randf() * 0.4
		var su := true
		while t < 1.4:      # si menano finche' non scoppia il fumo
			_k(braccio, "rotation", t, Vector3(-2.4 if su else -0.7, 0, 0))
			_k(n, "position", t, p + Vector3(-lato * (0.0 if su else 0.18), 0, 0))
			t += caso.randf_range(0.22, 0.4)
			su = not su
		# si voltano a guardare, restano di sasso, poi via
		_k(n, "rotation", 1.4, Vector3(0, -lato * PI / 2.0, 0))
		_k(n, "rotation", 2.0 + caso.randf() * 0.3, Vector3(0, 0.0, 0))
		_k(braccio, "rotation", 2.0, Vector3(-0.6, 0, 0))
		_k(n, "position", 20.9, p)
		_k(n, "rotation", 20.9, Vector3(0, 0.0, 0))
		_k(n, "rotation", 21.15, Vector3(0, PI, 0))
		_k(n, "position", DURATA, p + Vector3(lato * 0.4, 0, -6.0 - caso.randf() * 2.0))
		_k(braccio, "rotation", 21.15, Vector3(-3.0, 0, 0))


## il vicolo vissuto: pozzanghere, fango, rifiuti, roba buttata contro i muri e foschia che passa
func _sporco() -> void:
	var g := _gruppo("Sporco")
	var macchia := CylinderMesh.new()
	macchia.top_radius = 1.0
	macchia.bottom_radius = 1.0
	macchia.height = 0.004
	macchia.radial_segments = 9
	var acqua := _mat("1c2028")
	acqua.roughness = 0.08
	acqua.metallic = 0.5
	var tinte := [_mat("241c16", 0.0, 0.85), _mat("1a1816", 0.0, 0.7), _mat("3a2c1c", 0.0, 0.6), acqua]
	for i in 90:
		var m := _pezzo(g, macchia, tinte[i % 4], Vector3(caso.randf_range(-2.4, 2.4), 0.018 + i * 0.0001, caso.randf_range(-13, 7)),
			Vector3(0, caso.randf() * TAU, 0), "Macchia")
		m.scale = Vector3(caso.randf_range(0.1, 0.55), 1, caso.randf_range(0.07, 0.3))
	var scarti := [_mat("8a7a4a"), _mat("6a6258"), _mat("4a3424"), _mat("a89c86")]
	for i in 260:
		var lato := -1.0 if i % 2 == 0 else 1.0
		var x := lato * (2.7 - absf(caso.randfn(0.0, 0.8)))       # piu' fitti ai bordi della via
		_pezzo(g, _box(caso.randf_range(0.03, 0.2), caso.randf_range(0.01, 0.07), caso.randf_range(0.02, 0.08)), scarti[i % 4],
			Vector3(x, 0.04, caso.randf_range(-13, 7)), Vector3(caso.randf_range(-0.4, 0.4), caso.randf() * TAU, caso.randf_range(-0.4, 0.4)), "Rifiuto")
	var banchi := _gruppo("Foschia")
	var sh: Shader = load("res://shaders/fumo_banco.gdshader")
	var k := 0
	for z: float in [-11.0, -6.0, -2.6, 2.2]:
		var m := ShaderMaterial.new()
		m.shader = sh
		for r: Array in [["colore", Color(0.36, 0.33, 0.32)], ["colore_ombra", Color(0.12, 0.1, 0.11)], ["densita", 0.2 if z > -3.0 else 0.32],
				["scala", Vector2(2.4, 1.2)], ["vento", Vector2(0.12, 0.01)], ["morbido", 0.8], ["seme", k * 7.3]]:
			m.set_shader_parameter(r[0], r[1])
		var q := QuadMesh.new()
		q.size = Vector2(11, 2.6)
		var b := _pezzo(banchi, q, m, Vector3(0, 0.8, z), Vector3.ZERO, "Banco")
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		k += 1


## pietre e schizzi che saltano a un colpo
func _schegge(nome: String, centro: Vector3, quando: float, tinta: String, quante: int) -> void:
	var g := _gruppo(nome, null, centro)
	var m := _mat(tinta)
	_vede(g, quando, quando + 1.3)
	for i in quante:
		var s := _pezzo(g, _box(caso.randf_range(0.04, 0.13), caso.randf_range(0.03, 0.09), caso.randf_range(0.04, 0.12)), m,
			Vector3.ZERO, Vector3.ZERO, "Scheggia")
		var a := caso.randf() * TAU
		var fine := Vector3(cos(a), 0, sin(a)) * caso.randf_range(0.8, 2.4)
		var alto := caso.randf_range(0.5, 1.8)
		_k(s, "position", quando, Vector3(0, 0.1, 0))
		_k(s, "position", quando + 0.3, fine * 0.45 + Vector3(0, alto, 0))
		_k(s, "position", quando + 0.65, fine * 0.8 + Vector3(0, alto * 0.7, 0))
		_k(s, "position", quando + 1.0, fine + Vector3(0, 0.04, 0))
		_k(s, "rotation", quando, Vector3.ZERO)
		_k(s, "rotation", quando + 1.0, Vector3(caso.randf_range(-9, 9), caso.randf_range(-9, 9), 0))
	g.visible = false


func _run() -> void:
	caso.seed = 7
	radice = Node3D.new()
	radice.name = "Bufere"
	root.add_child(radice)
	radice.set_script(load("res://scripts/bufere_cine.gd"))
	radice.set_process(false)
	_scena_fissa()
	_sporco()
	_rissa()
	var tu := _bufera("Tuono", "furia_tuono")
	var pi := _bufera("Pioggia", "furia_pioggia")
	var la := _bufera("Lampo", "furia_lampo")

	# ------------------------------------------------------------ effetti
	var verde := _gruppo("FumoVerde", null, Vector3(0, 0, 1.1))
	_fumo(verde, _mat("6cff5a", 1.4, 0.75), 60, 0.8, 0.9)
	_luce(verde, "Bagliore", Vector3(0, 1.0, -0.4), "6cff5a", 5.0, 7.0)
	var grigio := _gruppo("FumoGrigio", null, Vector3(0, 0.7, 1.1))
	_fumo(grigio, _mat("d8dcd6", 0.0, 0.6), 36, 0.85, 1.5)
	_vede(verde, 1.2, 3.6)
	_vede(grigio, 1.25, 4.4)
	_k(verde, "scale", 1.2, Vector3.ONE * 0.15)
	_k(verde, "scale", 1.45, Vector3.ONE * 1.15)
	_k(verde, "scale", 3.6, Vector3(0.7, 0.3, 0.7))
	_k(grigio, "scale", 1.25, Vector3.ONE * 0.2)
	_k(grigio, "scale", 1.8, Vector3.ONE)
	_k(grigio, "scale", 4.4, Vector3.ONE * 1.5)
	_k(grigio, "position", 1.25, Vector3(0, 0.4, 1.1))
	_k(grigio, "position", 4.4, Vector3(0, 2.2, 1.1))

	var pp: Vector3 = ATTERRA["Pioggia"]
	var crepa := _gruppo("Crepa", null, pp)
	var pietra := _mat("8a8078")
	for i in 22:
		var a := TAU * i / 22.0
		_pezzo(crepa, _box(0.18, 0.12, 0.26), pietra, Vector3(cos(a) * 1.0, 0.07, sin(a) * 1.0), Vector3(0.4, -a, 0.3), "Lastra")
	_vede(crepa, 6.2, 13.8)
	_k(crepa, "scale", 6.2, Vector3(0.3, 2.5, 0.3))
	_k(crepa, "scale", 6.45, Vector3.ONE)
	var polvere := _gruppo("Polvere", null, pp)
	_fumo(polvere, _mat("b8b0a8", 0.0, 0.35), 20, 0.7, 0.1)
	_vede(polvere, 6.2, 7.4)
	_k(polvere, "scale", 6.2, Vector3.ONE * 0.4)
	_k(polvere, "scale", 7.4, Vector3(2.2, 0.7, 2.2))

	var gocce := _gruppo("Pioggia_gocce")
	var acqua := _mat("a8c8e0", 0.25, 0.16)
	for i in 240:
		_pezzo(gocce, _box(0.012, 0.28, 0.012), acqua, Vector3(caso.randf_range(-3.2, 3.2), caso.randf_range(0, 5), caso.randf_range(-6, 3)), Vector3(0, 0, 0.12), "Goccia")
	_vede(gocce, 5.4, 9.2)

	var lp: Vector3 = ATTERRA["Lampo"]
	var azzurro := _mat("bfe8ff", 3.0)
	var fulmine := _gruppo("Fulmine", null, Vector3(lp.x - 0.35, 0, lp.z))
	var scariche := _gruppo("Scariche", null, lp)
	for nome: String in ["A", "B"]:
		var f := _gruppo(nome, fulmine)
		_saetta(f, azzurro, Vector3(0, 8, 0), Vector3(0.0, 0, 0), 0.08, 0.2)
		_saetta(f, azzurro, Vector3(0, 8, 0), Vector3(0.05, 0, 0), 0.025, 0.55)
		for i in 6:
			_saetta(f, azzurro, Vector3(0, 0.05, 0), Vector3(caso.randf_range(-1.8, 1.8), 0.05, caso.randf_range(-1.5, 1.5)), 0.022, 0.2)
		var s := _gruppo(nome, scariche)
		for i in 9:
			var c := Vector3(caso.randf_range(-.5, .5), caso.randf_range(.3, 1.0), caso.randf_range(-.45, -.1))
			_saetta(s, azzurro, c, c + Vector3(caso.randf_range(-.35, .35), caso.randf_range(-.35, .35), 0), 0.008, 0.06)
	_luce(fulmine, "Bagliore", Vector3(0, 1.6, -0.7), "70b8ff", 6.0, 8.0)
	_luce(scariche, "Bagliore", Vector3(0, 0.9, -0.7), "70b8ff", 2.0, 3.0)
	_vede(fulmine, 9.4, 11.5)
	_vede(scariche, 11.4, 13.8)

	_schegge("ScheggeScoppio", Vector3(0, 0, 1.1), 1.2, "3a4a30", 40)
	_schegge("ScheggeTuono", ATTERRA["Tuono"], 2.85, "5a5048", 24)
	_schegge("ScheggePioggia", pp, 6.2, "7a7068", 46)
	_schegge("ScheggeLampo", lp, 9.4, "2a2620", 32)
	_schegge("ScheggeSalto", Vector3(0, 0, -1.8), 19.05, "5a5048", 36)

	# ------------------------------------------------------------ Tuono: capriola fuori dal fumo verde
	var tp: Vector3 = ATTERRA["Tuono"]
	var n: Node3D = tu["n"]
	_vede(n, 1.45, DURATA)
	_k(n, "position", 1.45, Vector3(0, 0.3, 1.2))
	_k(n, "position", 2.15, Vector3(0, 1.9, 0.4))
	_k(n, "position", 2.85, tp)
	_k(n, "position", 13.79, tp)
	_k(tu["giro"], "rotation", 1.45, Vector3.ZERO)
	_k(tu["giro"], "rotation", 2.8, Vector3(-TAU, 0, 0))
	_k(tu["giro"], "rotation", 2.81, Vector3.ZERO)
	var apre := Vector3(0, 0, -1.4)
	var apre_d := Vector3(0, 0, 1.4)
	var giu := Vector3.ZERO
	_posa(tu["f"], [[1.45, apre, apre_d, giu], [2.85, apre, apre_d, giu], [3.2, Vector3(-1.5, 0, 0.5), Vector3(0.4, 0, 0.2), giu],
		[3.55, Vector3(0.4, 0, -0.2), Vector3(-1.5, 0, -0.5), giu], [3.9, Vector3(-0.4, 0, -1.5), Vector3(-0.4, 0, 1.5), giu],
		[4.4, Vector3(-0.5, 0, 0.3), Vector3(-0.5, 0, -0.3), Vector3(-0.15, 0, 0)], [5.4, Vector3(-0.7, 0, 0.3), Vector3(-0.7, 0, -0.3), Vector3(0.1, 0, 0)]])

	# ------------------------------------------------------------ Pioggia: piomba
	n = pi["n"]
	_vede(n, 5.5, DURATA)
	_k(n, "position", 5.5, pp + Vector3(0, 7.0, 0))
	_k(n, "position", 5.85, pp + Vector3(0, 4.6, 0))
	_k(n, "position", 6.2, pp)
	_k(n, "position", 13.79, pp)
	_k(n, "scale", 6.15, Vector3.ONE)
	_k(n, "scale", 6.3, Vector3(1.2, 0.62, 1.2))
	_k(n, "scale", 6.9, Vector3.ONE)
	_posa(pi["f"], [[5.5, Vector3(0, 0, -2.5), Vector3(0, 0, 2.5), giu], [6.2, apre, apre_d, giu], [6.9, apre, apre_d, giu],
		[7.2, Vector3(-1.7, 0, 0.7), Vector3(0.3, 0, 0.9), Vector3(0, -0.3, 0)], [7.55, Vector3(0.3, 0, -0.9), Vector3(-1.7, 0, -0.7), Vector3(0, 0.3, 0)],
		[7.9, Vector3(-2.4, 0, -0.6), Vector3(-2.4, 0, 0.6), giu], [8.2, Vector3(-1.3, 0, 0.6), Vector3(-0.4, 0, 0.3), Vector3(0.1, 0, 0)],
		[9.2, Vector3(-1.5, 0, 0.6), Vector3(-0.3, 0, 0.3), Vector3(0.18, 0, 0)]])

	# ------------------------------------------------------------ Lampo: scende dal fulmine
	n = la["n"]
	_vede(n, 9.5, DURATA)
	_k(n, "position", 9.5, lp + Vector3(0, 4.2, 0))
	_k(n, "position", 11.3, lp)
	_k(n, "position", 13.79, lp)
	_k(n, "scale", 11.25, Vector3.ONE)
	_k(n, "scale", 11.4, Vector3(1.12, 0.78, 1.12))
	_k(n, "scale", 11.8, Vector3.ONE)
	var presa := Vector3(-1.2, 0, 1.3)
	var presa_d := Vector3(-2.2, 0, 0.1)
	_posa(la["f"], [[9.5, presa, presa_d, giu], [11.3, presa, presa_d, giu], [11.7, apre, apre_d, giu],
		[12.0, Vector3(-1.6, 0, 0.8), Vector3(-1.6, 0, -0.8), giu], [12.35, Vector3(-0.2, 0, -1.3), Vector3(-2.2, 0, 0.3), giu],
		[12.6, Vector3(-0.9, 0, 0.5), Vector3(-0.9, 0, -0.5), Vector3(0.12, 0, 0)], [13.8, Vector3(-1.1, 0, 0.5), Vector3(-1.1, 0, -0.5), Vector3(-0.05, 0, 0)]])

	# ------------------------------------------------------------ di profilo: le teste, le lame, il grido
	var porta := _gruppo("Porta")
	_luce(porta, "Viso", Vector3(2.0, 1.8, -1.6), "ffe0c0", 1.4, 5.0)
	_vede(porta, 13.8, 17.6)
	porta.rotation.y = SBIECO

	var lame := _gruppo("Lame")
	var wr := Basis.from_euler(Vector3(0.55, 0.15, -0.25))
	var sguaina := Vector3(-1.25, 0, 0.2)
	var fianco_s := Vector3(-0.35, 0, 0.25)
	var fianco_d := Vector3(-0.35, 0, -0.25)
	var verso_camera := Vector3(cos(SBIECO), 0, -sin(SBIECO))
	var occhio := Vector3(0, 1.05, -0.15) + verso_camera * 4.1
	var i := 0
	for b: Dictionary in [pi, tu, la]:
		var f: Node3D = b["f"]
		_posa(f, [[13.8, fianco_s, fianco_d, Vector3(-0.12, 0, 0)], [15.4, fianco_s, fianco_d, Vector3(-0.12, 0, 0)],
			[15.65, fianco_s, Vector3(0.5, 0, 0.1), Vector3(-0.12, 0, 0)], [16.0, fianco_s, sguaina, Vector3(-0.25, 0, 0)],
			[17.55, fianco_s, sguaina, Vector3(-0.25, 0, 0)]])
		_k(b["n"], "rotation", 0.0, Vector3.ZERO)
		_k(b["n"], "rotation", 13.79, Vector3.ZERO)
		_k(b["n"], "rotation", 13.8, Vector3.ZERO)
		_k(b["n"], "rotation", 17.59, Vector3.ZERO)
		_k(b["n"], "rotation", 17.6, Vector3.ZERO)
		_k(b["n"], "position", 13.8, POSTO[["Pioggia", "Tuono", "Lampo"][i]])
		# la lama sta davanti, allineata alla mano come la vede la camera
		var posto: Vector3 = POSTO[["Pioggia", "Tuono", "Lampo"][i]]
		var braccio := _parte(f, "Braccio_dx")
		var prima := braccio.rotation
		braccio.rotation = sguaina
		var mano := braccio.find_child("Carne_*", false, false) as Node3D
		var a_mano: Vector3 = mano.global_position
		braccio.rotation = prima
		var dove := a_mano + (occhio - a_mano).normalized() * 0.55
		var lama := (b["arma"] as Node3D).duplicate() as Node3D
		_metti(lama, lame, "Lama%d" % i)
		for c in lama.find_children("*", "", true, false):
			c.owner = radice
		lama.visible = true
		var dritta := Basis(Vector3.UP, SBIECO) * Basis(Vector3.RIGHT, -0.8) * Basis(Vector3.UP, PI / 2.0) * wr.inverse()
		var giro_l := dritta.get_euler()
		lama.scale = Vector3.ONE * 0.9
		for v: Array in [[0.0, false], [15.65, true], [17.6, false], [19.85, true], [20.95, false]]:
			_k(lama, "visible", v[0], v[1], true)
		_k(lama, "position", 15.65, dove + Vector3(0, -0.45, 0.35))
		_k(lama, "position", 16.0, dove)
		_k(lama, "rotation", 15.65, (Basis(Vector3.RIGHT, 1.2) * dritta).get_euler())
		_k(lama, "rotation", 16.0, giro_l)
		_k(lama, "position", 17.6, dove)
		_k(lama, "rotation", 17.6, giro_l)
		lama.position = dove
		lama.rotation = giro_l
		# prima la capriola, con la lama in pugno
		var parte := 17.65 + i * 0.07
		var arrivo := posto + Vector3(0, 0, -1.8)
		_k(b["arma"], "visible", 17.6, true, true)
		_k(b["arma"], "visible", 19.85, false, true)
		_k(b["n"], "position", parte, posto)
		_k(b["n"], "position", parte + 0.65, posto + Vector3(0, 1.7 + i * 0.2, -0.9))
		_k(b["n"], "position", parte + 1.35, arrivo)
		_k(b["giro"], "rotation", parte, Vector3.ZERO)
		_k(b["giro"], "rotation", parte + 1.3, Vector3(-TAU, 0, 0))
		_k(b["giro"], "rotation", parte + 1.31, Vector3.ZERO)
		_k(b["n"], "scale", parte + 1.3, Vector3.ONE)
		_k(b["n"], "scale", parte + 1.45, Vector3(1.12, 0.8, 1.12))
		_k(b["n"], "scale", parte + 1.65, Vector3.ONE)
		# atterrate: caricano il braccio e lanciano
		var carica := Vector3(-2.9, 0, 0.3)
		var lanciato := Vector3(-1.1, 0, 0.0)
		_posa(f, [[17.75, apre, apre_d, giu], [18.8, apre, apre_d, giu], [19.15, fianco_s, fianco_d, giu],
			[19.65, Vector3(-1.0, 0, -0.4), carica, giu], [19.85, fianco_s, lanciato, Vector3(0.1, 0, 0)],
			[DURATA, fianco_s, Vector3(-0.8, 0, 0), giu]])
		var via := arrivo + Vector3(0.2, 1.0, -0.35)
		_k(lama, "position", 19.84, via)
		_k(lama, "rotation", 19.84, giro_l)
		var volo := 0
		for t: float in [19.85, 20.07, 20.29, 20.51, 20.73, 20.95]:
			var q := volo / 5.0
			_k(lama, "position", t, via + Vector3(-0.08 * volo, sin(q * 2.6) * 0.9, -6.0 * q))
			_k(lama, "rotation", t, (Basis(Vector3.RIGHT, -volo * 1.9) * dritta).get_euler())
			volo += 1
		i += 1

	# ------------------------------------------------------------ camera: ogni riga e' uno scatto
	# [inizio, fine, occhio, mira, campo, occhio a fine scatto, mira a fine scatto, campo a fine scatto]
	var primo := func(p: Vector3, da: float, a: float) -> Array:
		return [da, a, p + Vector3(-0.1, 0.72, -1.25), p + Vector3(0, 1.22, 0), 52.0, p + Vector3(-0.05, 0.8, -1.0), p + Vector3(0, 1.25, 0), 48.0]
	var davanti := func(p: Vector3, da: float, a: float, alto: float) -> Array:
		return [da, a, p + Vector3(-0.4, 0.9, -3.4), p + Vector3(0, alto, 0), 55.0, p + Vector3(-0.3, 0.85, -2.7), p + Vector3(0, 0.9, 0), 52.0]
	var scatti := [
		[0.0, 2.9, Vector3(-0.5, 2.3, 5.2), Vector3(0.3, 1.0, -4.0), 58.0, Vector3(-0.4, 1.9, 4.3), Vector3(0.2, 1.2, -2.0), 55.0],
		davanti.call(tp, 2.9, 4.4, 1.0), primo.call(tp, 4.4, 5.4),
		davanti.call(pp, 5.4, 8.2, 2.2), primo.call(pp, 8.2, 9.2),
		[9.2, 11.4, lp + Vector3(-0.9, 0.45, -4.2), lp + Vector3(0, 3.0, 0), 62.0, lp + Vector3(-0.8, 0.45, -3.8), lp + Vector3(0, 1.0, 0), 58.0],
		davanti.call(lp, 11.4, 12.6, 1.0), primo.call(lp, 12.6, 13.8),
		[13.8, 15.4, occhio, Vector3(0, 1.1, -0.15), 23.0, occhio.lerp(Vector3(0, 1.1, -0.15), 0.04), Vector3(0, 1.1, -0.15), 23.0],
		[15.4, 17.6, occhio, Vector3(0, 1.17, -0.3), 25.0, occhio, Vector3(0, 1.17, -0.3), 25.0],
		[17.6, 19.4, Vector3(2.8, 0.8, -2.9), Vector3(0, 1.75, -0.6), 74.0, Vector3(2.9, 0.9, -4.0), Vector3(0, 1.25, -1.6), 66.0],
		[19.4, 21.3, Vector3(3.2, 1.7, 1.0), Vector3(-0.4, 0.9, -3.0), 58.0, Vector3(3.0, 1.7, 0.6), Vector3(-0.4, 0.9, -3.8), 56.0],
		[21.3, DURATA, Vector3(1.7, 2.4, 3.0), Vector3(-0.2, 0.7, -5.0), 55.0, Vector3(1.5, 2.0, 2.2), Vector3(-0.2, 0.7, -6.0), 52.0],
	]
	var cam: Camera3D = _metti(Camera3D.new(), radice, "Camera")
	for s: Array in scatti:
		for fine in 2:
			var t: float = s[1] - 0.01 if fine == 1 else s[0]
			var p: Vector3 = s[5] if fine == 1 else s[2]
			var mira: Vector3 = s[6] if fine == 1 else s[3]
			_k(cam, "position", t, p)
			_k(cam, "rotation", t, Transform3D(Basis.IDENTITY, p).looking_at(mira, Vector3.UP).basis.get_euler())
			_k(cam, "fov", t, s[7] if fine == 1 else s[4])
	cam.position = scatti[0][2]
	cam.look_at(scatti[0][3])
	# la camera e' a mano: trema sempre un poco
	var th := 0.0
	while th < DURATA:
		_k(cam, "h_offset", th, caso.randf_range(-0.022, 0.022))
		th += 0.3
	# i colpi: esplosione, tonfo, fulmine, grido
	for c: Array in [[1.2, 0.09], [2.85, 0.07], [6.2, 0.14], [9.4, 0.08], [11.3, 0.07], [16.0, 0.025]]:
		var t: float = c[0]
		var q: float = c[1]
		for s: Array in [[-0.01, 0.0], [0.03, q], [0.1, -q * 0.7], [0.18, q * 0.4], [0.3, 0.0]]:
			_k(cam, "v_offset", t + s[0], s[1])

	var schermo: CanvasLayer = _metti(CanvasLayer.new(), radice, "Schermo")
	var film := ColorRect.new()
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/pellicola_sporca.gdshader")
	film.material = fm
	film.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_metti(film, schermo, "Pellicola")
	film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for b in 2:
		var barra := ColorRect.new()
		barra.color = Color.BLACK
		_metti(barra, schermo, "Barra%d" % b)
		barra.anchor_right = 1.0
		barra.anchor_top = 0.0 if b == 0 else 0.903
		barra.anchor_bottom = 0.097 if b == 0 else 1.0
	for v: Array in [["Lampo", Color(0.85, 0.92, 1.0)], ["Nero", Color.BLACK]]:
		var r := ColorRect.new()
		r.color = v[1]
		_metti(r, schermo, v[0] + "Schermo")
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		r.modulate.a = 0.0
	var nero := schermo.get_node("NeroSchermo")
	for s: Array in [[0.0, 1.0], [0.5, 0.0], [23.2, 0.0], [23.95, 1.0]]:
		_k(nero, "modulate:a", s[0], s[1])
	var lampo := schermo.get_node("LampoSchermo")
	for s: Array in [[0.0, 0.0], [1.19, 0.0], [1.23, 0.5], [1.5, 0.0], [9.39, 0.0], [9.43, 0.8], [9.8, 0.0]]:
		_k(lampo, "modulate:a", s[0], s[1])

	# ------------------------------------------------------------ tracce
	anim.length = _ritmo(DURATA)
	for path: String in chiavi:
		var t := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(t, NodePath(path))
		anim.value_track_set_update_mode(t, Animation.UPDATE_DISCRETE if scatti_dir[path] else Animation.UPDATE_CONTINUOUS)
		for k: Array in chiavi[path]:
			anim.track_insert_key(t, _ritmo(k[0]), k[1])
	var met := anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(met, NodePath("."))
	for s: Array in [[1.2, "slam"], [1.6, "swing"], [2.85, "hit"], [6.2, "slam"], [9.4, "zap"], [10.4, "zap"], [15.7, "swing"], [16.0, "uemando"], [17.8, "roll"], [19.1, "hit"], [19.82, "swing"]]:
		anim.track_insert_key(met, _ritmo(s[0]), {"method": &"suono", "args": [s[1]]})

	# nell'editor si parte dal primo scatto
	for nome: String in ["Tuono", "Pioggia", "Lampo", "FumoVerde", "FumoGrigio", "Crepa", "Polvere", "Pioggia_gocce", "Fulmine", "Scariche", "Porta"]:
		(radice.get_node(nome) as Node3D).visible = false
	for l: Node3D in lame.get_children():
		l.visible = false

	var lib := AnimationLibrary.new()
	lib.add_animation("entrata", anim)
	var regia: AnimationPlayer = _metti(AnimationPlayer.new(), radice, "Regia")
	regia.add_animation_library("", lib)

	# nella via vera: il fondo della scena (-Z) guarda lungo la strada verso est
	radice.position = Vector3(BufereCine.ORIGINE.x, 0.0, BufereCine.ORIGINE.y)
	radice.rotation.y = BufereCine.GIRO

	var ps := PackedScene.new()
	ps.pack(radice)
	DirAccess.make_dir_recursive_absolute("res://scenes/bufere")
	print("BUFERE ", ResourceSaver.save(ps, "res://scenes/bufere/cutscene.tscn"))
	quit()
