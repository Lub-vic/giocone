extends SceneTree
## crea scenes/loggia/cutscene.tscn (rilanciarlo cancella i ritocchi fatti in Godot):
## DOPO aver rilanciato questo vanno rilanciati loggia_puntate.gd e loggia_atmosfera.gd (ambiente, pavimento lucido, tende a due file, polvere).
##   Godot --headless --path godot --script res://scripts/loggia_costruisci.gd
## Due luoghi nella stessa regia: il TELEVISORE a tubo che respira, solo, nel buio (origine della scena, guarda verso +Z),
## e la STANZA ROSSA della Loggia Nera (gruppo "Stanza", 300 m sopra, fuori dalla vista del mondo).

const DURATA := 46.0
const STANZA_Y := 300.0
const SALTO := 17.0
const BLACKOUT := [[24.3, 24.45], [28.6, 28.7], [33.2, 33.35], [33.5, 33.6], [34.1, 34.4], [38.0, 38.15], [40.0, 40.2], [40.35, 40.5]]        # qui lo schermo diventa bianco e si passa nella stanza

var radice: Node3D
var anim := Animation.new()
var caso := RandomNumberGenerator.new()
var chiavi := {}
var scatti_dir := {}


func _initialize() -> void:
	_run.call_deferred()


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
	m.roughness = 0.9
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


func _cil(rb: float, rt: float, h: float, lati := 10) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = rb
	c.top_radius = rt
	c.height = h
	c.radial_segments = lati
	c.rings = 1
	return c


func _palla(r: float) -> SphereMesh:
	var b := SphereMesh.new()
	b.radius = r
	b.height = r * 2.0
	b.radial_segments = 12
	b.rings = 7
	return b


func _luce(padre: Node, nome: String, p: Vector3, c: String, e: float, r: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color(c)
	l.light_energy = e
	l.omni_range = r
	_metti(l, padre, nome)
	l.position = p
	return l


func _figura(tipo: String, padre: Node, nome: String) -> Node3D:
	var n: Node3D = (load("res://scenes/personaggi/%s.tscn" % tipo) as PackedScene).instantiate()
	_metti(n, padre, nome)
	return n


func _parte(f: Node3D, nome: String) -> Node3D:
	return f.find_child(nome, true, false) as Node3D


## trama di rumore (si ripete senza giunture); "normale" la usa come rilievo
func _rumore(freq: float, normale := false, grana := 1.0) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = 4
	var t := NoiseTexture2D.new()
	t.noise = n
	t.width = 256
	t.height = 256
	t.seamless = true
	t.as_normal_map = normale
	t.bump_strength = 6.0 * grana
	return t


## materiale con trama: colore di base moltiplicato per il rumore, rilievo, scala della trama
func _trama(c: String, freq: float, scala: Vector3, rough := 0.85, rilievo := 0.0, contrasto := 0.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c)
	var tx := _rumore(freq)
	tx.color_ramp = Gradient.new()
	tx.color_ramp.colors = PackedColorArray([Color(1 - contrasto, 1 - contrasto, 1 - contrasto), Color(1, 1, 1)])
	m.albedo_texture = tx
	m.uv1_scale = scala
	m.roughness = rough
	if rilievo > 0.0:
		m.normal_enabled = true
		m.normal_texture = _rumore(freq, true)
		m.normal_scale = rilievo
	return m


## pavimento a zigzag bianco e nero della Loggia
func _zigzag() -> ImageTexture:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var banda := n / 4
	for y in n:
		for x in n:
			var u := absi((x % (n / 2)) - n / 4)      # triangolo: 0..n/4..0
			var riga := int(floor(float(y + u) / banda)) % 2
			img.set_pixel(x, y, Color(0.93, 0.92, 0.88) if riga == 0 else Color(0.04, 0.035, 0.04))
	var t := ImageTexture.create_from_image(img)
	return t


# ------------------------------------------------------------------ il televisore
func _televisore() -> void:
	var tv := _gruppo("Televisore")
	_vede(tv, 0.0, SALTO + 0.05)
	# suolo scuro per l'editor (in gioco si toglie: c'e' il mondo vero)
	var suolo := _pezzo(radice, PlaneMesh.new(), _trama("2a2c30", 0.03, Vector3(14, 14, 1), 0.95, 1.2, 0.6), Vector3.ZERO, Vector3.ZERO, "Suolo")
	(suolo.mesh as PlaneMesh).size = Vector2(60, 60)
	_pezzo(tv, _cil(0.5, 0.56, 0.08, 14), _mat("1c1b1a"), Vector3(0, 0.04, 0), Vector3.ZERO, "Zoccolo")
	var resp := _gruppo("Respiro", tv, Vector3(0, 0.62, 0))
	var legno := _trama("4a3220", 0.03, Vector3(1, 6, 1), 0.55, 0.6, 0.55)
	var plastica := _trama("4a4846", 0.05, Vector3(2, 2, 1), 0.5, 0.4, 0.3)
	_pezzo(resp, _box(0.86, 0.72, 0.62), legno, Vector3.ZERO, Vector3.ZERO, "Cassa")
	_pezzo(resp, _box(0.72, 0.58, 0.06), plastica, Vector3(0, 0.02, 0.32), Vector3.ZERO, "Cornice")
	_pezzo(resp, _box(0.3, 0.22, 0.34), plastica, Vector3(0, 0.4, -0.12), Vector3.ZERO, "Gobba")
	for i in 3:
		_pezzo(resp, _cil(0.03, 0.03, 0.05, 10), _mat("b4ae9c"), Vector3(0.3, 0.18 - i * 0.1, 0.35), Vector3(PI / 2, 0, 0), "Manopola")
	for a in 2:      # antenna a V
		_pezzo(resp, _cil(0.008, 0.008, 0.7, 6), _mat("a8a8a4"), Vector3(-0.2 + a * 0.4, 0.8, -0.14), Vector3(0, 0, 0.45 - a * 0.9), "Antenna")
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/tv_statica.gdshader")
	var pm := PlaneMesh.new()
	pm.orientation = PlaneMesh.FACE_Z
	pm.size = Vector2(0.62, 0.47)
	pm.subdivide_width = 24
	pm.subdivide_depth = 24
	_pezzo(resp, pm, sm, Vector3(0, 0.02, 0.352), Vector3.ZERO, "Schermo")
	# il cavo: esce da dietro e corre nel buio, senza nessuna presa
	var cavo := _gruppo("Cavo", tv)
	var prima := Vector3(0, 0.5, -0.32)
	for i in range(1, 17):
		var p := Vector3(sin(i * 0.5) * 0.5 * (i / 16.0), 0.03 if i > 2 else 0.5 - i * 0.2, -0.32 - i * 0.5)
		var d := p - prima
		var seg := _pezzo(cavo, _cil(0.016, 0.016, d.length() + 0.02, 6), _mat("0c0c0c"), (p + prima) / 2.0, Vector3.ZERO, "Tratto")
		seg.basis = Basis.looking_at(d.normalized(), Vector3.UP) * Basis(Vector3.RIGHT, PI / 2)
		prima = p
	# luce dello schermo, con le ombre dei sassi sul terreno
	var bag := _luce(tv, "Bagliore", Vector3(0, 0.7, 1.3), "8cb4ff", 1.6, 11.0)
	bag.shadow_enabled = true
	var t := 0.0
	while t < SALTO:
		_k(bag, "light_energy", t, caso.randf_range(0.9, 2.2))
		t += 0.13
	_k(bag, "light_energy", SALTO - 0.4, 3.0)
	_k(bag, "light_energy", SALTO, 14.0)
	# il RESPIRO: ogni ciclo dura 2,4 s (inspira, espira); la cassa si gonfia e il vetro si spinge in fuori, sempre di piu'
	var sp := "Televisore/Respiro/Schermo:material_override:shader_parameter/gonfio"
	chiavi[sp] = []
	scatti_dir[sp] = false
	t = 0.0
	var forza := 0.05
	while t < SALTO - 1.2:
		_k(resp, "scale", t, Vector3.ONE)
		_k(resp, "scale", t + 1.1, Vector3(1.0 + forza * 0.5, 1.0 + forza * 0.7, 1.0 + forza * 1.6))
		(chiavi[sp] as Array).append([t, 0.0])
		(chiavi[sp] as Array).append([t + 1.1, minf(1.0, forza * 7.0)])
		forza = minf(forza + 0.018, 0.16)
		t += 2.4
	_k(resp, "scale", SALTO - 0.7, Vector3(1.0, 1.0, 1.0))
	_k(resp, "scale", SALTO, Vector3(1.2, 1.2, 1.7))
	(chiavi[sp] as Array).append([SALTO - 0.7, 0.0])
	(chiavi[sp] as Array).append([SALTO, 1.0])
	# schermo: bianco alla fine
	var lp := "Televisore/Respiro/Schermo:material_override:shader_parameter/lampo"
	chiavi[lp] = [[0.0, 0.0], [SALTO - 1.4, 0.0], [SALTO - 0.15, 1.0]]
	scatti_dir[lp] = false
	# qualche sasso per dare la scala (a terra, con la loro ombra) e ciuffi d'erba secca
	var sassi := _gruppo("Sassi")
	for i in 16:
		var a := caso.randf_range(0, TAU)
		var r := caso.randf_range(1.6, 9.0)
		_pezzo(sassi, _box(caso.randf_range(0.15, 0.5), caso.randf_range(0.1, 0.35), caso.randf_range(0.15, 0.5)), _trama("3c3f44", 0.08, Vector3(2, 2, 1), 0.95, 1.0, 0.5),
			Vector3(cos(a) * r, 0.08, sin(a) * r), Vector3(0, caso.randf_range(0, 3), 0), "Sasso")
	for i in 22:
		var a2 := caso.randf_range(0, TAU)
		var r2 := caso.randf_range(1.2, 8.0)
		var erba := _gruppo("Ciuffo", sassi, Vector3(cos(a2) * r2, 0, sin(a2) * r2))
		for l in 4:
			_pezzo(erba, _box(0.02, caso.randf_range(0.25, 0.55), 0.02), _mat("4a4a30"), Vector3(caso.randf_range(-0.05, 0.05), 0.15, caso.randf_range(-0.05, 0.05)),
				Vector3(caso.randf_range(-0.4, 0.4), 0, caso.randf_range(-0.4, 0.4)), "Filo")


# ------------------------------------------------------------------ la stanza rossa
func _stanza() -> void:
	var st := _gruppo("Stanza", null, Vector3(0, STANZA_Y, 0))
	_vede(st, SALTO, DURATA)
	var pav := _pezzo(st, PlaneMesh.new(), null, Vector3.ZERO, Vector3.ZERO, "Pavimento")
	(pav.mesh as PlaneMesh).size = Vector2(16, 16)
	var pm := StandardMaterial3D.new()
	pm.albedo_texture = _zigzag()
	pm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	pm.uv1_scale = Vector3(4, 4, 1)
	pm.roughness = 0.95      # opaco: nessun riflesso di luci che non si vedono
	pm.metallic_specular = 0.1
	pav.material_override = pm
	_pezzo(st, _box(16, 0.2, 16), _mat("050204"), Vector3(0, 5.0, 0), Vector3.ZERO, "Soffitto")
	# tende di velluto: pieghe rotonde, ognuna di un rosso appena diverso; nessuna trama ripetuta, solo un sfumato dall'alto in basso
	var sfumato := GradientTexture2D.new()
	sfumato.fill_from = Vector2(0, 0)
	sfumato.fill_to = Vector2(0, 1)
	sfumato.gradient = Gradient.new()
	sfumato.gradient.colors = PackedColorArray([Color(0.55, 0.55, 0.55), Color(1, 1, 1), Color(0.45, 0.45, 0.45)])
	sfumato.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var rossi: Array = []
	for k in 6:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.5 + caso.randf() * 0.12 - (0.18 if k % 2 == 1 else 0.0), 0.04, 0.06)
		m.albedo_texture = sfumato
		m.roughness = 0.75
		m.rim_enabled = true
		m.rim = 0.5
		m.rim_tint = 0.6
		rossi.append(m)
	var tende := _gruppo("Tende", st)
	for lato in 4:
		var parete := _gruppo("Parete%d" % lato, tende)
		parete.rotation.y = lato * PI / 2.0
		for i in 38:
			var x := -8.0 + i * (16.0 / 38.0) + 0.2
			_pezzo(parete, _cil(0.3, 0.3, 5.0, 12), rossi[(i * 5 + lato) % 6], Vector3(x, 2.5, -8.0 + (0.14 if i % 2 == 0 else -0.1)), Vector3.ZERO, "Piega")
	# due poltrone nere di pelle, la Venere in fondo
	var pelle := _trama("1a181b", 0.06, Vector3(2, 2, 1), 0.3, 0.4, 0.5)
	for lato: float in [-1.0, 1.0]:
		var p := _gruppo("Poltrona%d" % int(lato + 2), st, Vector3(lato * 1.6, 0, -4.0))
		p.rotation.y = -lato * 0.5
		_pezzo(p, _box(0.9, 0.3, 0.85), pelle, Vector3(0, 0.3, 0), Vector3.ZERO, "Seduta")
		_pezzo(p, _box(0.9, 0.9, 0.2), pelle, Vector3(0, 0.75, -0.35), Vector3.ZERO, "Schienale")
		for b: float in [-1.0, 1.0]:
			_pezzo(p, _box(0.15, 0.55, 0.85), pelle, Vector3(b * 0.5, 0.45, 0), Vector3.ZERO, "Bracciolo")
	var venere := _gruppo("Venere", st, Vector3(-4.6, 0, -6.6))
	venere.rotation.y = 0.55
	var marmo := _trama("e0dacd", 0.05, Vector3(1, 1, 1), 0.4, 0.0, 0.1)
	_pezzo(venere, _box(0.9, 0.7, 0.9), marmo, Vector3(0, 0.35, 0), Vector3.ZERO, "Piedistallo")
	var vf := _figura("venere", venere, "Statua")      # fatta nel laboratorio (data/personaggi.json, "venere")
	vf.position = Vector3(0, 0.7, 0)
	vf.scale = Vector3.ONE * 1.8
	# luci: poche e dure. Un cono dall'alto sul centro (il resto resta nel buio), il rosso dal fondo che disegna le pieghe,
	# una luce bassa di fianco che stende le ombre lunghe delle figure sulle tende
	var alto := SpotLight3D.new()
	alto.light_color = Color("ffc88a")
	alto.light_energy = 6.0
	alto.spot_range = 12.0
	alto.spot_angle = 26.0
	alto.spot_angle_attenuation = 0.6
	alto.shadow_enabled = true
	_metti(alto, st, "Lume")
	alto.position = Vector3(0.0, 4.6, -1.5)
	alto.look_at_from_position(alto.position, Vector3(0, 0, -3.4), Vector3.FORWARD)
	var fondo := _luce(st, "Rosso", Vector3(0, 3.4, -7.4), "ff2a1e", 1.2, 9.0)
	fondo.light_specular = 0.0
	fondo.shadow_enabled = true
	var fianco := _luce(st, "Fianco", Vector3(5.6, 0.45, -2.6), "ffb27a", 2.2, 11.0)
	fianco.shadow_enabled = true
	_k(fianco, "light_energy", 0.0, 0.0)
	_k(fianco, "light_energy", 33.5, 0.0)
	_k(fianco, "light_energy", 33.6, 2.2)
	# luce che salta: la stanza si spegne e si riaccende
	for b: Array in BLACKOUT:
		_k(alto, "light_energy", b[0] - 0.01, 6.0)
		_k(alto, "light_energy", b[0], 0.0)
		_k(alto, "light_energy", b[1], 6.0)
		_k(fondo, "light_energy", b[0] - 0.01, 1.2)
		_k(fondo, "light_energy", b[0], 0.0)
		_k(fondo, "light_energy", b[1], 1.2)
	# fuori dai blackout la luce rossa respira piano
	var tl := SALTO + 1.0
	while tl < 32.0:
		_k(fondo, "light_energy", tl, 0.9)
		_k(fondo, "light_energy", tl + 1.6, 1.4)
		tl += 3.2

	# gli attori
	var kil := _gruppo("Kilgore", st, Vector3(-1.6, 0.18, -4.0))
	kil.rotation.y = 0.5
	var kf := _figura("eroe", kil, "Figura")
	for arma: Node in kf.find_children("Arma_*", "Node3D", true, false):
		_k(arma, "visible", 0.0, false, true)      # seduto, a mani vuote
	var omino := _gruppo("Omino", st, Vector3(1.3, 0, -3.2))
	var of := _figura("bambino", omino, "Figura")
	of.scale = Vector3.ONE * 1.1
	_vede(omino, SALTO, DURATA)
	# l'omino e' nella stanza dall'inizio e viene verso la camera ALL'INDIETRO (di spalle: la figura guarda +Z a rotazione 0,
	# quindi qui e' girata di PI). Danza lenta, a scatti, a tempo: un battito al secondo, a ogni battito la posa
	# scatta (gambe che si scambiano, braccia storte, busto e testa inclinati) e lui avanza di mezzo passo.
	var bs := _parte(of, "Braccio_sx")
	var bd := _parte(of, "Braccio_dx")
	var testa := _parte(of, "Testa")
	var corpo := _parte(of, "Corpo")
	var gs := _parte(of, "Gamba_sx")
	var gd := _parte(of, "Gamba_dx")
	var ks := _parte(of, "Stinco_sx")
	var kd := _parte(of, "Stinco_dx")
	var t0 := SALTO
	var t1 := 41.4
	var z0 := -6.2
	var z1 := -2.7
	var battito := 1.0
	var n := int((t1 - t0) / battito)
	var bracci := [[Vector3(-1.5, 0, 0.3), Vector3(0.4, 0, -0.2)], [Vector3(-0.3, 0, 1.2), Vector3(-1.7, 0, -0.5)],
			[Vector3(0.6, 0, 0.2), Vector3(-1.2, 0, -1.3)], [Vector3(-1.9, 0, 0.9), Vector3(-1.9, 0, -0.9)]]
	for k in n + 1:
		var tt := t0 + k * battito
		var par := 1.0 if k % 2 == 0 else -1.0
		var f := float(k) / n
		_k(omino, "rotation", tt, Vector3(0, PI, 0.0), true)
		_k(omino, "position", tt, Vector3(lerpf(0.9, 0.3, f) + 0.08 * par, 0, lerpf(z0, z1, f)), true)
		if gs != null:
			_k(gs, "rotation", tt, Vector3(0.6 * par, 0, 0.1), true)
			_k(gd, "rotation", tt, Vector3(-0.6 * par, 0, -0.1), true)
			_k(ks, "rotation", tt, Vector3(0.9 if par < 0 else 0.1, 0, 0), true)
			_k(kd, "rotation", tt, Vector3(0.9 if par > 0 else 0.1, 0, 0), true)
		var br: Array = bracci[k % 4]
		if bs != null:
			_k(bs, "rotation", tt, br[0], true)
			_k(bd, "rotation", tt, br[1], true)
		if corpo != null:
			_k(corpo, "rotation", tt, Vector3(0.1 * par, 0, 0.18 * par), true)
		if testa != null:
			var gir := clampf((tt - 24.0) / 14.0, 0.0, 1.0) * PI
			_k(testa, "rotation", tt, Vector3(0.12, gir, -0.3 * par), true)


func _luogo(t: float, cambi: Array) -> int:
	var n := 0
	for c: float in cambi:
		if t >= c:
			n += 1
	return n


func _run() -> void:
	caso.seed = 1990
	radice = Node3D.new()
	radice.name = "Loggia"
	root.add_child(radice)
	radice.set_script(load("res://scripts/loggia_cine.gd"))
	radice.set_process(false)

	# la notte del televisore (in gioco si tolgono cielo e luna: ci sono quelli veri)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("0a0c12")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("303848")
	e.ambient_light_energy = 0.5
	e.fog_enabled = true
	e.fog_light_color = Color("12151c")
	e.fog_density = 0.035
	e.glow_enabled = true
	we.environment = e
	_metti(we, radice, "Cielo")
	var luna := DirectionalLight3D.new()
	luna.light_energy = 0.25
	luna.light_color = Color("8fa0c8")
	_metti(luna, radice, "Luna")
	luna.rotation = Vector3(-0.9, 0.7, 0)

	_televisore()
	_stanza()

	# ------------------------------------------------------------ camera: [da, a, p0, mira0, fov0, p1, mira1, fov1]
	var o := Vector3(0, STANZA_Y, 0)
	var scatti := [
		[0.0, 9.0, Vector3(0.5, 1.1, 11.0), Vector3(0, 0.7, 0), 38.0, Vector3(0.2, 1.0, 6.0), Vector3(0, 0.7, 0), 38.0],
		[9.0, SALTO, Vector3(0.1, 0.85, 4.6), Vector3(0, 0.66, 0), 34.0, Vector3(0.0, 0.68, 1.5), Vector3(0, 0.66, 0), 30.0],
		[SALTO, 24.0, o + Vector3(0, 1.0, 6.0), o + Vector3(0, 1.3, -5.0), 52.0, o + Vector3(0, 1.1, 0.2), o + Vector3(-0.4, 1.2, -5.0), 52.0],
		[24.0, 33.0, o + Vector3(4.2, 1.2, -1.0), o + Vector3(0.5, 1.0, -3.6), 44.0, o + Vector3(3.4, 1.3, -1.6), o + Vector3(0.2, 1.0, -3.4), 40.0, 0.0, 0.03],
		[33.0, 41.0, o + Vector3(1.4, 1.1, -0.8), o + Vector3(0.0, 1.1, -2.6), 36.0, o + Vector3(0.6, 1.1, -1.4), o + Vector3(0.1, 1.1, -2.4), 30.0, 0.04, 0.09],
		[41.0, DURATA, o + Vector3(0.3, 0.95, 0.4), o + Vector3(0.3, 0.8, -1.6), 34.0, o + Vector3(0.3, 0.9, -0.4), o + Vector3(0.3, 0.82, -1.6), 22.0, 0.09, 0.2],
	]
	var cam: Camera3D = _metti(Camera3D.new(), radice, "Camera")
	for s: Array in scatti:
		for fine in 2:
			var tt: float = s[1] - 0.01 if fine == 1 else s[0]
			var p: Vector3 = s[5] if fine == 1 else s[2]
			var mira: Vector3 = s[6] if fine == 1 else s[3]
			_k(cam, "position", tt, p)
			var rollo: float = float(s[9] if fine == 1 else s[8]) if s.size() > 9 else 0.0
			_k(cam, "rotation", tt, (Transform3D(Basis.IDENTITY, p).looking_at(mira, Vector3.UP).basis * Basis(Vector3(0, 0, 1), rollo)).get_euler())
			_k(cam, "fov", tt, s[7] if fine == 1 else s[4])
	cam.position = scatti[0][2]
	cam.look_at(scatti[0][3])
	cam.far = 120.0

	# ------------------------------------------------------------ schermo: nero, bianco del salto, buio della luce che salta
	var schermo: CanvasLayer = _metti(CanvasLayer.new(), radice, "Schermo")
	# filtro leggero su tutta la scena (viraggio, contrasto, bordi scuri): sotto le barre e i lampi
	var filtro := ColorRect.new()
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/loggia_filtro.gdshader")
	filtro.material = fm
	filtro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_metti(filtro, schermo, "Filtro")
	filtro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fp := "Schermo/Filtro:material:shader_parameter/stanza"
	chiavi[fp] = [[0.0, 0.0], [SALTO - 0.2, 0.0], [SALTO + 0.4, 1.0]]
	scatti_dir[fp] = false
	for b in 2:
		var barra := ColorRect.new()
		barra.color = Color.BLACK
		_metti(barra, schermo, "Barra%d" % b)
		barra.anchor_right = 1.0
		barra.anchor_top = 0.0 if b == 0 else 0.903
		barra.anchor_bottom = 0.097 if b == 0 else 1.0
	for v: Array in [["Bianco", Color(1, 1, 1)], ["Nero", Color.BLACK]]:
		var r := ColorRect.new()
		r.color = v[1]
		_metti(r, schermo, v[0] + "Schermo")
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.modulate.a = 0.0
	var nero := schermo.get_node("NeroSchermo")
	for s: Array in [[0.0, 1.0], [1.5, 0.0], [45.0, 0.0], [45.9, 1.0]]:
		_k(nero, "modulate:a", s[0], s[1])
	# nei blackout della stanza lo schermo e' proprio nero (le luci sono spente)
	for b: Array in BLACKOUT:
		_k(nero, "modulate:a", b[0] - 0.01, 0.0)
		_k(nero, "modulate:a", b[0], 0.9)
		_k(nero, "modulate:a", b[1], 0.0)
	var bianco := schermo.get_node("BiancoSchermo")
	for s: Array in [[0.0, 0.0], [SALTO - 0.9, 0.0], [SALTO - 0.1, 1.0], [SALTO + 0.1, 1.0], [SALTO + 1.6, 0.0]]:
		_k(bianco, "modulate:a", s[0], s[1])
	# ogni scatto del nano e' un lampo: la posa cambia nel bianco, come uno stroboscopio
	var tf := SALTO + 1.0
	while tf <= 41.4:
		_k(bianco, "modulate:a", tf - 0.1, 0.0)
		_k(bianco, "modulate:a", tf, 0.8)
		_k(bianco, "modulate:a", tf + 0.22, 0.0)
		tf += 1.0

	# ------------------------------------------------------------ tracce
	anim.length = DURATA
	for path: String in chiavi:
		var tr := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(tr, NodePath(path))
		anim.value_track_set_update_mode(tr, Animation.UPDATE_DISCRETE if scatti_dir[path] else Animation.UPDATE_CONTINUOUS)
		for k: Array in chiavi[path]:
			anim.track_insert_key(tr, k[0], k[1])
	var met := anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(met, NodePath("."))
	for s: Array in [[0.3, "static"], [4.0, "breath"], [7.0, "breath"], [9.0, "zap"], [11.4, "zap"], [14.0, "breath"],
			[SALTO - 0.4, "roar"], [SALTO, "zap"], [33.2, "zap"], [34.1, "zap"], [40.0, "zap"], [41.0, "static"]]:
		anim.track_insert_key(met, s[0], {"method": &"suono", "args": [s[1]]})

	# nell'editor si parte dal primo scatto
	(radice.get_node("Stanza") as Node3D).visible = false
	(radice.get_node("Stanza/Omino") as Node3D).visible = false

	var lib := AnimationLibrary.new()
	lib.add_animation("entrata", anim)
	var regia: AnimationPlayer = _metti(AnimationPlayer.new(), radice, "Regia")
	regia.add_animation_library("", lib)

	var ps := PackedScene.new()
	ps.pack(radice)
	DirAccess.make_dir_recursive_absolute("res://scenes/loggia")
	print("LOGGIA ", ResourceSaver.save(ps, "res://scenes/loggia/cutscene.tscn"))
	quit()
