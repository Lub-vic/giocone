extends SceneTree
## Costruisce IL CASELLANTE (boss a meta' della Via della Cenere) in scenes/casellante/casellante.tscn: pezzi = nodi, mosse in un
## AnimationPlayer. Stile dei colossi: forme scolpite irregolari a facce piatte, colore nei vertici, pelle dipinta (disegno.gdshader).
## Guarda verso +X; la camera lo vede da -Z. Uso: godot --headless --path godot --script res://scripts/casellante_costruisci.gd [-- --forza]

const OUT := "res://scenes/casellante/casellante.tscn"

const PANNO := Color(0.10, 0.10, 0.14)
const PANNO_2 := Color(0.15, 0.13, 0.13)
const PELLE := Color(0.46, 0.45, 0.38)
const LIVIDO := Color(0.30, 0.22, 0.27)
const CARNE := Color(0.25, 0.06, 0.08)
const OSSO := Color(0.62, 0.57, 0.43)
const CUOIO := Color(0.17, 0.10, 0.07)
const LEGNO := Color(0.17, 0.12, 0.08)
const CAPELLI := Color(0.06, 0.05, 0.05)
const FERRO := Color(0.17, 0.18, 0.20)
const METALLO := Color(0.40, 0.41, 0.43)
const RUGGINE := Color(0.27, 0.12, 0.05)
const LAMIERA := Color(0.33, 0.26, 0.08)
const OTTONE := Color(0.55, 0.40, 0.14)
const ROSSO := Color(0.45, 0.05, 0.05)
const BIANCO := Color(0.66, 0.64, 0.55)
const CROMO := Color(0.36, 0.37, 0.4)
const N_CIANO := Color(0.92, 0.14, 0.68)       # i neon sono tutti magenta: l'unico colore dello scontro
const N_MAGENTA := Color(1.0, 0.2, 0.75)
const BUIO := Color(0.018, 0.012, 0.012)
const L_ROSSA := Color(1.0, 0.14, 0.72)
const L_VERDE := Color(0.2, 1.0, 0.45)
const L_AMBRA := Color(1.0, 0.55, 0.1)

const B := "Bacino/Vita"
const T := "Bacino/Vita/Torace"
const COLLO := T + "/Collo"
const TESTA := COLLO + "/Testa"
const AD := T + "/BraccioD/Avambraccio"
const AS := T + "/BraccioS/Avambraccio"
const SB := AD + "/Mano/Sbarra"
## angolo di riposo del bastone rispetto all'avambraccio (174 - 82) e punto della mano dove lo si stringe
const REL_PUGNO := 92.0
const PRESA := Vector3(0, -0.28, -0.1)
const CYBER := [T + "/Cyber", AD + "/Cyber", B + "/Cyber", AS + "/Cyber", "Bacino/CosciaD/Stinco/Cyber", "Bacino/CosciaS/Stinco/Cyber"]

## angoli in gradi nel piano della strada. Arti e sbarra: 0 = giu', 90 = avanti, 180 = su. "b" = inclinazione del torace
## (negativo = piegato avanti), "arco" = quanto la schiena si inarca (positivo) o si accartoccia. "tw" = torsione, "fianco" =
## piegamento di lato, "tx"/"ty" = testa di lato e girata, "bdx"/"bsx" = braccio scostato dal corpo, "mb" = mandibola (negativa = aperta).
const BASE := {"q": 2.38, "b": -26.0, "arco": 0.0, "tw": 0.0, "fianco": 0.0, "collo": -10.0, "testa": 14.0, "tx": -14.0, "ty": 0.0, "mb": -12.0,
	"bd": 26.0, "ad": 82.0, "bdx": 8.0, "sbarra": 174.0, "bs": 4.0, "as": 26.0, "bsx": 6.0,
	"cd": 18.0, "sd": -8.0, "cs": -12.0, "ss": -24.0, "rosso": false}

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
	rng.seed = 17
	root_n = Node3D.new()
	root_n.name = "Casellante"
	_corpo()
	_mosse()
	DirAccess.make_dir_recursive_absolute("res://scenes/casellante")
	var ps := PackedScene.new()
	ps.pack(root_n)
	print("CASELLANTE salvato: ", error_string(ResourceSaver.save(ps, OUT)))
	root_n.free()
	quit()


# ------------------------------------------------------------------ forme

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


## un grappolo di ferraglia: molle, tubi a soffietto, bulloni, fili, punte
func _rottami(padre: Node3D, centro: Vector3, raggio: float, quanti: int) -> void:
	for i in quanti:
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		var p := centro + d * raggio * rng.randf_range(0.4, 1.0)
		var c: Color = [FERRO, METALLO, RUGGINE, FERRO, BUIO][rng.randi() % 5]
		var lato := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		match i % 5:
			0:
				var pts := []
				var sp := []
				for k in 7:
					pts.append(p + d * k * 0.045 + lato.rotated(d, k * 2.3) * 0.065)
					sp.append(0.017)
				_asta(padre, "Molla", pts, sp, METALLO, 5, 0.05)
			1:
				var pts2 := []
				var sp2 := []
				for k in 7:
					pts2.append(p + d * k * 0.05 + lato * sin(k * 0.7) * 0.07)
					sp2.append(0.065 if k % 2 == 0 else 0.042)
				_asta(padre, "Soffietto", pts2, sp2, c, 8, 0.05)
			2:
				_asta(padre, "Bullone", [p, p + d * 0.17, p + d * 0.18, p + d * 0.24], [0.028, 0.028, 0.07, 0.065], c, 6, 0.04)
			3:
				_asta(padre, "Filo", [centro, p + lato * 0.14, p + d * 0.2 + Vector3(0, -0.22, 0)], [0.015, 0.013, 0.008], BUIO, 4)
			4:
				_spuntone(padre, "Scheggia", p, d, rng.randf_range(0.2, 0.44), 0.045, c)


# ------------------------------------------------------------------ il corpo

func _corpo() -> void:
	var bac := _nodo(root_n, "Bacino", Vector3(0, 2.35, 0))
	_grumo(bac, "Anche", Vector3.ZERO, Vector3(0.27, 0.24, 0.36), PANNO, 0.12)
	_asta(bac, "Cintura", [Vector3(0.24, 0.1, -0.32), Vector3(0.3, 0.04, 0), Vector3(0.24, 0.1, 0.32)], [0.05, 0.055, 0.05], CUOIO)
	for i in 5:
		var p := Vector3(0.24 - i * 0.05, 0.02, -0.36)
		_asta(bac, "Chiave", [p, p + Vector3(-0.06 + i * 0.03, -0.34 - (i % 3) * 0.07, -0.03)], [0.018, 0.028], OTTONE, 5)
	for i in 9:
		var a := TAU * i / 9.0
		_straccio(bac, Vector3(cos(a) * 0.25, 0.02, sin(a) * 0.34), 1.0 + (i * 5 % 7) * 0.09, 0.21, PANNO if i % 3 else PANNO_2)
	for lato in [["D", 1.0], ["S", -1.0]]:
		var z: float = lato[1]
		var cs := _nodo(bac, "Coscia" + lato[0], Vector3(0, -0.04, 0.24 * z))
		_asta(cs, "Femore", [Vector3.ZERO, Vector3(0.05, -0.5, 0.03 * z), Vector3(0, -1.2, 0)], [0.21, 0.17, 0.12], PANNO_2, 10, 0.08)
		_straccio(cs, Vector3(0.05, -0.55, 0.14 * z), 0.6, 0.09, PANNO)
		var sti := _nodo(cs, "Stinco", Vector3(0, -1.2, 0))
		_grumo(sti, "Ginocchio", Vector3(0.02, 0, 0), Vector3(0.11, 0.12, 0.11), LIVIDO)
		_asta(sti, "Tibia", [Vector3.ZERO, Vector3(-0.04, -0.45, 0), Vector3(0, -0.8, 0)], [0.13, 0.11, 0.09], PANNO, 9)
		_asta(sti, "Stivale", [Vector3(0, -0.66, 0), Vector3(0.01, -0.95, 0), Vector3(0, -1.18, 0)], [0.18, 0.14, 0.15], CUOIO, 10, 0.08)
		for k in 3:
			_asta(sti, "Fascia", [Vector3(-0.11, -0.72 - k * 0.14, -0.04), Vector3(0.01, -0.77 - k * 0.14, -0.13), Vector3(0.12, -0.7 - k * 0.14, 0)], [0.022, 0.028, 0.022], PANNO_2, 4)
		_gambe_cyber(sti, z)
		var pie := _nodo(sti, "Piede", Vector3(0, -1.18, 0))
		_asta(pie, "Scarpa", [Vector3(-0.14, 0.03, 0), Vector3(0.12, 0.02, 0), Vector3(0.36, -0.03, 0.02 * z), Vector3(0.5, 0.05, 0.05 * z)], [0.08, 0.12, 0.075, 0.012], CUOIO, 8, 0.14)

	# la schiena in due tratti: la vita scarnita e il torace con la gobba
	var vita := _nodo(bac, "Vita", Vector3(0, 0.12, 0))
	_asta(vita, "Addome", [Vector3(0, 0, 0), Vector3(-0.1, 0.4, 0), Vector3(-0.04, 0.78, 0)], [0.3, 0.27, 0.33], PANNO, 14, 0.08)
	_asta(vita, "Cinturone", [Vector3(0.24, 0.22, -0.2), Vector3(0.31, 0.2, 0), Vector3(0.24, 0.22, 0.2)], [0.055, 0.065, 0.055], CUOIO, 7)
	var vc := _nodo(vita, "Cyber")
	_placca(vc, Vector3(0.33, 0.2, 0), Vector3(0.08, 0.16, 0.22), Vector3.ZERO, CROMO)
	var tor := _nodo(vita, "Torace", Vector3(0, 0.75, 0))
	_forma_libera(tor, "Cassa_toracica", [Vector3(-0.06, -0.04, 0), Vector3(-0.08, 0.3, 0), Vector3(-0.16, 0.62, 0), Vector3(-0.1, 0.9, 0), Vector3(0, 1.04, 0)],
		[Vector2(0.19, 0.25), Vector2(0.26, 0.38), Vector2(0.36, 0.5), Vector2(0.27, 0.5), Vector2(0.11, 0.18)], 14, PANNO, 0.11)
	_grumo(tor, "Gobba", Vector3(-0.36, 0.72, 0.1), Vector3(0.26, 0.32, 0.3), PANNO_2, 0.18)
	_petto(tor)
	for i in 8:
		var a2 := TAU * i / 8.0 + 0.3
		_straccio(tor, Vector3(cos(a2) * 0.27 - 0.06, 0.55 + (i % 2) * 0.2, sin(a2) * 0.46), 0.55 + (i * 3 % 5) * 0.1, 0.15, PANNO)
	_semaforo(tor)
	_testa(tor)
	for lato in [["D", 1.0], ["S", -1.0]]:
		var z2: float = lato[1]
		var bra := _nodo(tor, "Braccio" + lato[0], Vector3(-0.04, 0.82, 0.54 * z2))
		_grumo(bra, "Spalla", Vector3.ZERO, Vector3(0.17, 0.16, 0.17), PANNO_2, 0.2)
		_asta(bra, "Omero", [Vector3.ZERO, Vector3(-0.05, -0.5, 0.04 * z2), Vector3(0, -1.1, 0)], [0.18, 0.14, 0.11], PANNO, 11, 0.09)
		for k in 3:
			_straccio(bra, Vector3(-0.08, -0.35 - k * 0.22, 0.06 * z2), 0.42, 0.06, PANNO_2)
		var avb := _nodo(bra, "Avambraccio", Vector3(0, -1.1, 0))
		_grumo(avb, "Gomito", Vector3(-0.03, 0, 0), Vector3(0.09, 0.1, 0.09), LIVIDO)
		_asta(avb, "Radio", [Vector3(0.02, 0, 0.035), Vector3(0.05, -0.55, 0.06), Vector3(0, -1.08, 0.04)], [0.1, 0.085, 0.062], PELLE, 8, 0.06)
		_asta(avb, "Ulna", [Vector3(-0.04, 0, -0.035), Vector3(-0.05, -0.55, -0.06), Vector3(-0.01, -1.08, -0.04)], [0.09, 0.075, 0.056], PELLE, 8, 0.06)
		_asta(avb, "Tendine", [Vector3(0.05, -0.1, 0), Vector3(0.02, -0.55, 0), Vector3(0.04, -1.05, 0)], [0.02, 0.014, 0.018], CARNE, 4)
		_braccio_cyber(avb, z2)
		var man := _nodo(avb, "Mano", Vector3(0, -1.12, 0))
		# la destra e' un pugno chiuso sul bastone: palmo e dita stanno sotto la Sbarra e ne seguono la rotazione
		var pm: Node3D = man
		if lato[0] == "D":
			pm = _pugno_nodo(_sbarra(man))
		_grumo(pm, "Palmo", Vector3(0, -0.06, 0), Vector3(0.11, 0.14, 0.1), PELLE, 0.18, 9)
		if lato[0] == "D":
			_dita_chiuse(pm)
		else:
			for i in 4:
				var bx := -0.1 + i * 0.066
				var apre := -0.06 + i * 0.045
				var nocca := Vector3(bx + apre, -0.4, -0.03 * z2)
				var cima := Vector3(bx + apre * 2.0 + 0.09, -0.56 - (i % 2) * 0.08, -0.06 * z2)
				_asta(pm, "Dito", [Vector3(bx, -0.14, 0), nocca, cima], [0.05, 0.04, 0.03], PELLE, 7)
				_grumo(pm, "Nocca", nocca, Vector3(0.036, 0.036, 0.036), LIVIDO, 0.2, 6)
				_asta(pm, "Unghia", [cima, cima + Vector3(0.11, -0.12, 0)], [0.02, 0.002], BUIO, 4)
		if lato[0] == "D":
			_rottami(_nodo(bra, "Rottami", Vector3(0, -1.0, 0)), Vector3.ZERO, 0.2, 5)
		else:
			_cannone(avb)
	_rottami(_nodo(tor, "Rottami", Vector3(-0.3, 0.8, -0.46)), Vector3.ZERO, 0.2, 4)


## la sbarra: da uomo un bastone contorto con l'uncino; poi, un pezzo alla volta, quella del casello, innestata nella carne
func _sbarra(man: Node3D) -> Node3D:
	var s := _nodo(man, "Sbarra")
	# il bastone passa dentro il pugno, non dal polso: l'asse sta dove le dita lo avvolgono
	var asse := PRESA.rotated(Vector3.BACK, deg_to_rad(-REL_PUGNO))
	asse.y = 0.0
	_asta(s, "Impugnatura", [asse + Vector3(0, 0.4, 0), asse + Vector3(0.02, -0.1, 0), asse + Vector3(0, -0.65, 0)], [0.06, 0.065, 0.06], CUOIO, 8)
	var legno := _nodo(s, "Legno", asse)
	var strisce := _nodo(s, "Strisce", asse)
	var nodo_legno := func(i: int) -> Vector3: return Vector3(sin(i * 1.9) * 0.06, -0.65 - i * 0.4, cos(i * 1.3) * 0.045)
	for i in 8:
		var a: Vector3 = nodo_legno.call(i)
		var b: Vector3 = nodo_legno.call(i + 1)
		_asta(legno, "L%d" % i, [a, a.lerp(b, 0.5) + Vector3(sin(i * 4.1) * 0.035, 0, 0), b], [0.072 - i * 0.003, 0.055 + (i % 3) * 0.018, 0.068 - i * 0.003], LEGNO, 8, 0.22)
		var n := _nodo(strisce, "S%d" % i, Vector3(0, -0.85 - i * 0.4, 0))
		var w := 0.082 - i * 0.004
		_asta(n, "Tratto", [Vector3(0, 0.2, 0), Vector3(0, -0.2, 0)], [w, w], ROSSO if i % 2 == 0 else BIANCO, 10, 0.03)
		_asta(n, "Giunto", [Vector3(0, 0.2, 0), Vector3(0, 0.17, 0)], [w * 1.3, w * 1.3], FERRO, 8, 0.02)
		for k in 2:
			_grumo(n, "Ruggine", Vector3(rng.randf_range(-w, w), rng.randf_range(-0.16, 0.16), -w * 0.85), Vector3(0.03, rng.randf_range(0.03, 0.08), 0.025), RUGGINE, 0.4, 6)
	var fine: Vector3 = nodo_legno.call(8)
	_asta(legno, "Uncino", [fine, fine + Vector3(0.06, -0.2, 0), fine + Vector3(0.3, -0.24, 0), fine + Vector3(0.38, -0.02, 0)], [0.05, 0.045, 0.035, 0.004], FERRO, 7)
	_asta(legno, "Punta", [fine + Vector3(0, 0.1, 0), fine + Vector3(-0.2, -0.06, 0)], [0.035, 0.003], FERRO, 6)
	_grumo(strisce, "Catarifrangente", Vector3(0, -3.9, 0), Vector3(0.12, 0.1, 0.12), ROSSO, 0.04, 10)
	_cassa(strisce, "Contrappeso", Vector3(0.36, 0.46, 0.3), Vector3(0, 0.68, 0), FERRO, 0.1)
	_asta(strisce, "Perno", [Vector3(0, 0.66, -0.24), Vector3(0, 0.66, 0.24)], [0.06, 0.06], OTTONE, 8)
	var inn := _nodo(s, "Innesto", asse)
	for i in 11:
		var a2 := i * 2.4
		_grumo(inn, "Grumo", Vector3(cos(a2) * 0.07, 0.34 - i * 0.1, sin(a2) * 0.07), Vector3(0.07, 0.1 + (i % 3) * 0.03, 0.065), CARNE if i % 3 else LIVIDO, 0.35, 8)
	for i in 4:
		var a3 := i * 1.6 + 0.4
		_asta(inn, "Vena", [Vector3(cos(a3) * 0.12, 0.35, sin(a3) * 0.12), Vector3(cos(a3 + 1.3) * 0.14, -0.4, sin(a3 + 1.3) * 0.14), Vector3(cos(a3 + 2.7) * 0.08, -1.4 - i * 0.15, sin(a3 + 2.7) * 0.08)], [0.035, 0.028, 0.008], CARNE, 5)
	return s


## il pugno sta dentro la Sbarra, ruotato al contrario dell'angolo di riposo: a riposo la mano e' dritta sull'avambraccio
func _pugno_nodo(s: Node3D) -> Node3D:
	var n := _nodo(s, "Pugno")
	n.rotation_degrees = Vector3(0, 0, -REL_PUGNO)
	return n


## quattro dita che girano davanti, sotto e dietro il bastone (asse lungo x della mano) e il pollice che le blocca
func _dita_chiuse(pm: Node3D) -> void:
	for i in 4:
		var bx := -0.1 + i * 0.066
		var r := 1.0 - (i % 2) * 0.06
		_asta(pm, "Dito", [Vector3(bx, -0.15, -0.03), Vector3(bx, -0.19, -0.17), Vector3(bx, -0.27, -0.215), Vector3(bx, -0.36, -0.19), Vector3(bx, -0.4, -0.1), Vector3(bx, -0.35, -0.04)],
			[0.05 * r, 0.046 * r, 0.044 * r, 0.04 * r, 0.036 * r, 0.03 * r], PELLE, 7)
		_grumo(pm, "Nocca", Vector3(bx, -0.195, -0.17), Vector3(0.036, 0.036, 0.036), LIVIDO, 0.2, 6)
		_asta(pm, "Unghia", [Vector3(bx, -0.35, -0.04), Vector3(bx + 0.01, -0.31, -0.015)], [0.02, 0.002], BUIO, 4)
	_asta(pm, "Pollice", [Vector3(-0.1, -0.08, -0.07), Vector3(-0.15, -0.17, -0.2), Vector3(-0.1, -0.28, -0.25), Vector3(0.0, -0.33, -0.24)], [0.06, 0.05, 0.042, 0.03], PELLE, 7)


## il braccio sinistro diventa un cannone di recupero: fusto ammaccato, fascioni, tubi, e la carne che ci entra
func _cannone(avb: Node3D) -> void:
	var c := _nodo(avb, "Cannone", Vector3(0, -0.15, 0))
	_forma_libera(c, "Culatta", [Vector3(0, 0.14, 0), Vector3(0, -0.06, 0), Vector3(0.02, -0.3, 0), Vector3(0, -0.45, 0)], [Vector2(0.13, 0.13), Vector2(0.29, 0.27), Vector2(0.27, 0.29), Vector2(0.18, 0.18)], 14, FERRO, 0.13)
	_asta(c, "Fusto", [Vector3(0, -0.4, 0), Vector3(0.015, -0.9, 0.01), Vector3(0, -1.5, 0)], [0.19, 0.175, 0.21], METALLO, 14, 0.04)
	_asta(c, "Volata", [Vector3(0, -1.48, 0), Vector3(0, -1.66, 0), Vector3(0, -1.85, 0)], [0.24, 0.31, 0.25], FERRO, 12, 0.1)
	_grumo(c, "Anima", Vector3(0, -1.84, 0), Vector3(0.18, 0.05, 0.18), BUIO, 0.05, 12)
	for y: float in [-0.52, -0.92, -1.3]:
		_asta(c, "Fascione", [Vector3(0, y + 0.05, 0), Vector3(0, y - 0.05, 0)], [0.235, 0.235], RUGGINE, 12, 0.06)
		for k in 6:
			var a := k * TAU / 6.0
			_grumo(c, "Rivetto", Vector3(cos(a) * 0.25, y, sin(a) * 0.25), Vector3(0.035, 0.035, 0.035), METALLO, 0.1, 6)
	for k in 2:
		var a2 := k * 3.4 + 0.5
		var o := Vector3(cos(a2), 0, sin(a2))
		_asta(c, "Tubo", [o * 0.2 + Vector3(0, 0.1, 0), o * 0.42 + Vector3(0, -0.55, 0), o * 0.33 + Vector3(0, -1.1, 0), o * 0.22 + Vector3(0, -1.55, 0)], [0.05, 0.045, 0.04, 0.035], BUIO if k % 2 else CARNE, 7)
	for k in 9:
		var a3 := k * 2.4
		_grumo(c, "Carne", Vector3(cos(a3) * 0.17, 0.18 - (k % 4) * 0.12, sin(a3) * 0.17), Vector3(0.08, 0.12, 0.075), CARNE if k % 2 else PELLE, 0.35, 8)
	_rottami(c, Vector3(0, -0.1, 0), 0.24, 3)
	var bg := _nodo(c, "Bagliore", Vector3(0, -1.92, 0))
	_grumo(bg, "Luce", Vector3.ZERO, Vector3(0.2, 0.09, 0.2), L_AMBRA, 0.2, 10)
	_grumo(bg, "Luce", Vector3(0, -0.12, 0), Vector3(0.11, 0.18, 0.11), BIANCO, 0.25, 9)


# ------------------------------------------------------------------ pose

func _posa(cambi := {}) -> Dictionary:
	var p := BASE.duplicate()
	p.merge(cambi, true)
	return p


## da trasformato non sta piu' come un uomo: gobba spezzata, collo in avanti, testa coricata sulla spalla,
## gambe storte, il cannone che pende e pesa, la sbarra alta col gomito in fuori
const MOSTRO := {"q": 2.02, "b": -76.0, "arco": 26.0, "tw": 20.0, "fianco": 11.0, "collo": -66.0, "testa": 24.0, "tx": -72.0, "ty": 18.0, "mb": -42.0,
	"bd": -48.0, "ad": 66.0, "bdx": 52.0, "sbarra": 168.0, "bs": -16.0, "as": -4.0, "bsx": 38.0,
	"cd": 46.0, "sd": -26.0, "cs": -30.0, "ss": -62.0}


func _mostro(cambi := {}) -> Dictionary:
	var p := _posa(MOSTRO)
	p.merge(cambi, true)
	return p


## lo stinco che porta la caviglia a terra; un piede alzato apposta (piu' di mezzo metro) resta dov'e'
func _a_terra(q: float, coscia: float, stinco: float) -> float:
	var anca := q - 0.04 - 1.2 * cos(deg_to_rad(coscia))
	var caviglia := anca - 1.18 * cos(deg_to_rad(stinco))
	var c := (anca - 0.1) / 1.18
	if q < 1.6 or caviglia > 0.5 or absf(c) > 1.0:
		return stinco
	return rad_to_deg(acos(c)) * (-1.0 if stinco <= 0.0 else 1.0)


func _gradi(p: Dictionary) -> Dictionary:
	p = p.duplicate()
	p.sd = _a_terra(p.q, p.cd, p.sd)
	p.ss = _a_terra(p.q, p.cs, p.ss)
	var vita: float = p.b * 0.45 + p.arco
	return {
		B: Vector3(p.fianco, p.tw * 0.45, vita),
		T: Vector3(p.fianco * 0.7, p.tw * 0.55, p.b - vita),
		COLLO: Vector3(p.tx * 0.5, p.ty * 0.5, p.collo),
		TESTA: Vector3(p.tx * 0.5, p.ty * 0.5, p.testa - p.collo - p.b * 0.5),
		TESTA + "/Mandibola": Vector3(0, 0, p.mb),
		T + "/BraccioD": Vector3(-p.bdx, 0, p.bd - p.b), AD: Vector3(0, 0, p.ad - p.bd), SB: Vector3(0, 0, p.sbarra - p.ad),
		T + "/BraccioS": Vector3(p.bsx, 0, p.bs - p.b), AS: Vector3(0, 0, p["as"] - p.bs),
		"Bacino/CosciaD": Vector3(-3, 0, p.cd), "Bacino/CosciaD/Stinco": Vector3(0, 0, p.sd - p.cd), "Bacino/CosciaD/Stinco/Piede": Vector3(0, 0, -p.sd),
		"Bacino/CosciaS": Vector3(3, 0, p.cs), "Bacino/CosciaS/Stinco": Vector3(0, 0, p.ss - p.cs), "Bacino/CosciaS/Stinco/Piede": Vector3(0, 0, -p.ss),
	}


## dove finisce un punto di un nodo quando il corpo e' in posa p
func _punto(p: Dictionary, path: String, locale: Vector3) -> Vector3:
	var g := _gradi(p)
	for k: String in g:
		(root_n.get_node(k) as Node3D).rotation_degrees = g[k]
	(root_n.get_node("Bacino") as Node3D).position.y = p.q
	var n: Node3D = root_n.get_node(path)
	var v := locale
	while n != root_n:
		v = n.transform * v
		n = n.get_parent()
	return v


func _traccia(an: Animation, path: String) -> int:
	var i := an.add_track(Animation.TYPE_VALUE)
	an.track_set_path(i, path)
	an.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC if an.loop_mode != Animation.LOOP_NONE else Animation.INTERPOLATION_LINEAR)
	return i


func _anim(durata: float, gira: bool, chiavi: Array) -> Animation:
	var an := Animation.new()
	an.length = durata
	an.loop_mode = Animation.LOOP_LINEAR if gira else Animation.LOOP_NONE
	var tr := {}
	for path: String in _gradi(BASE):
		tr[path] = _traccia(an, path + ":rotation_degrees")
	var quota := _traccia(an, "Bacino:position")
	var luci := {}
	for q in ["Rossa", "Verde"]:
		luci[q] = an.add_track(Animation.TYPE_VALUE)
		an.track_set_path(luci[q], T + "/Semaforo/Lanterne/Accesa%s:visible" % q)
		an.value_track_set_update_mode(luci[q], Animation.UPDATE_DISCRETE)
	for k in chiavi:
		var t: float = k[0]
		var p: Dictionary = k[1]
		var g := _gradi(p)
		for path: String in tr:
			an.track_insert_key(tr[path], t, g[path])
		an.track_insert_key(quota, t, Vector3(0, p.q, 0))
		an.track_insert_key(luci.Rossa, t, p.rosso)
		an.track_insert_key(luci.Verde, t, not p.rosso)
	_val(an, TESTA + "/Moderna/Occhio:rotation_degrees", [[0.0, Vector3.ZERO], [durata * 0.3, Vector3(0, 26, -10)], [durata * 0.34, Vector3(0, -20, 14)], [durata * 0.7, Vector3(0, -14, 8)], [durata, Vector3.ZERO]])
	return an


func _vis(an: Animation, path: String, chiavi: Array) -> void:
	var i := an.find_track(path + ":visible", Animation.TYPE_VALUE)
	if i >= 0:
		an.remove_track(i)
	i = an.add_track(Animation.TYPE_VALUE)
	an.track_set_path(i, path + ":visible")
	an.value_track_set_update_mode(i, Animation.UPDATE_DISCRETE)
	for k in chiavi:
		an.track_insert_key(i, k[0], k[1])


func _val(an: Animation, path: String, chiavi: Array) -> void:
	var i := _traccia(an, path)
	for k in chiavi:
		an.track_insert_key(i, k[0], k[1])


## tutta antica o tutta moderna, fissa per la durata della mossa
func _forma(an: Animation, moderna: bool) -> void:
	_vis(an, TESTA + "/Antica", [[0.0, not moderna]])
	_vis(an, TESTA + "/Antica/Monete", [[0.0, true]])
	_vis(an, TESTA + "/Moderna", [[0.0, moderna]])
	_val(an, TESTA + "/Moderna:scale", [[0.0, Vector3.ONE]])
	_val(an, TESTA + "/Berretto:position", [[0.0, Vector3(-0.1, 1.08, 0) if moderna else Vector3(-0.12, 0.76, 0)]])
	_vis(an, TESTA + "/Schegge", [[0.0, moderna]])
	for j in 10:
		_vis(an, TESTA + "/Schegge/S%d" % j, [[0.0, j == 6 or j == 8]])
	_vis(an, TESTA + "/Rottami", [[0.0, false]])
	for q in [T + "/Rottami", T + "/BraccioD/Rottami"]:
		_vis(an, q, [[0.0, moderna]])
		_val(an, q + ":scale", [[0.0, Vector3.ONE]])
	_vis(an, T + "/Cavi", [[0.0, moderna]])
	for q in CYBER:
		_vis(an, q, [[0.0, moderna]])
	_vis(an, T + "/Semaforo", [[0.0, moderna]])
	_val(an, T + "/Semaforo:position", [[0.0, Vector3(-0.44, 0.75, 0.16)]])
	for i in 8:
		_vis(an, SB + "/Legno/L%d" % i, [[0.0, not moderna]])
		_vis(an, SB + "/Strisce/S%d" % i, [[0.0, moderna]])
	for q in ["Uncino", "Punta"]:
		_vis(an, SB + "/Legno/" + q, [[0.0, not moderna]])
	for q in ["Catarifrangente", "Contrappeso", "Perno"]:
		_vis(an, SB + "/Strisce/" + q, [[0.0, moderna]])
	_vis(an, SB + "/Innesto", [[0.0, moderna]])
	_vis(an, AS + "/Mano", [[0.0, not moderna]])
	_vis(an, AS + "/Cannone", [[0.0, moderna]])
	_val(an, AS + "/Cannone:scale", [[0.0, Vector3.ONE]])
	_vis(an, AS + "/Cannone/Bagliore", [[0.0, false]])
	for i in 2:
		_vis(an, "Caduta%d" % i, [[0.0, false]])
	_vis(an, "Palla", [[0.0, false]])
	for i in 5:
		_vis(an, "Volante%d" % i, [[0.0, false]])


# ------------------------------------------------------------------ mosse

func _mosse() -> void:
	var ap := AnimationPlayer.new()
	ap.name = "Mosse"
	root_n.add_child(ap)
	ap.owner = root_n
	var lib := AnimationLibrary.new()
	for i in 2:
		var c := _nodo(root_n, "Caduta%d" % i)
		_grumo(c, "Moneta", Vector3.ZERO, Vector3(0.07, 0.02, 0.07), OTTONE, 0.06, 10)
	var palla := _nodo(root_n, "Palla")
	_grumo(palla, "Cuore", Vector3.ZERO, Vector3(0.17, 0.17, 0.17), L_AMBRA, 0.3, 9)
	_rottami(palla, Vector3.ZERO, 0.28, 14)
	for i in 5:
		var v := _nodo(root_n, "Volante%d" % i)
		_cassa(v, "Foglio", Vector3(0.4, 0.02, 0.22), Vector3.ZERO, BIANCO, 0.03)

	# il gabelliere chiede il pedaggio, il collo sempre piu' storto
	var offre := _posa({"b": -24.0, "testa": 16.0, "tx": -22.0, "bd": 10.0, "ad": 44.0, "sbarra": 180.0, "bs": 44.0, "as": 88.0, "cd": 6.0, "sd": 0.0, "cs": -6.0, "ss": -12.0, "mb": -16.0})
	var offre2 := offre.duplicate()
	offre2.merge({"q": 2.33, "b": -30.0, "tx": -40.0, "as": 96.0, "mb": -30.0}, true)
	var antico := _anim(4.0, true, [[0.0, offre], [2.0, offre2], [4.0, offre]])
	_forma(antico, false)
	lib.add_animation("antico", antico)
	lib.add_animation("trasforma", _trasforma(offre))

	var storto := _mostro({"q": 1.94, "b": -82.0, "tx": -88.0, "testa": 30.0, "mb": -56.0, "as": 8.0})
	lib.add_animation("attesa", _anim(3.8, true, [[0.0, _mostro()], [2.0, storto], [2.55, storto], [2.65, _mostro({"tx": 56.0, "ty": -44.0, "testa": -4.0, "mb": -66.0, "b": -66.0, "tw": -8.0})], [2.95, _mostro({"tx": 50.0, "ty": -38.0, "mb": -58.0, "tw": -4.0})], [3.8, _mostro()]]))

	# cammina trascinandosi: il peso cade di lato
	var a := _mostro({"q": 2.02, "fianco": 18.0, "cd": 52.0, "sd": -4.0, "cs": -36.0, "ss": -58.0, "bs": -22.0, "as": -10.0, "tx": -76.0})
	var b := _mostro({"q": 2.2, "cd": 14.0, "sd": -18.0, "cs": 2.0, "ss": -74.0, "b": -70.0})
	var c2 := _mostro({"q": 1.98, "fianco": -6.0, "cd": -16.0, "sd": -46.0, "cs": 40.0, "ss": -12.0, "bs": 14.0, "as": 30.0, "tx": -46.0, "b": -84.0, "tw": -6.0})
	var d := _mostro({"q": 2.2, "cd": 30.0, "sd": -56.0, "cs": 4.0, "ss": -30.0, "tx": -60.0})
	lib.add_animation("cammina", _anim(2.2, true, [[0.0, a], [0.6, b], [1.1, c2], [1.7, d], [2.2, a]]))

	var carica := _posa({"q": 1.9, "b": -36.0, "tw": -30.0, "testa": 26.0, "bd": -40.0, "ad": -20.0, "sbarra": -96.0, "bs": 52.0, "as": 82.0, "cd": 48.0, "sd": -14.0, "cs": -30.0, "ss": -60.0, "mb": -34.0, "rosso": true})
	var passa := _posa({"q": 1.68, "b": -52.0, "testa": 36.0, "bd": 6.0, "ad": 14.0, "sbarra": 22.0, "bs": -10.0, "as": 20.0, "cd": 60.0, "sd": -18.0, "cs": -36.0, "ss": -68.0, "mb": -50.0, "rosso": true})
	var fine := _posa({"q": 1.74, "b": -48.0, "tw": 26.0, "testa": 30.0, "bd": 60.0, "ad": 80.0, "sbarra": 82.0, "bs": -46.0, "as": -20.0, "cd": 56.0, "sd": -18.0, "cs": -32.0, "ss": -64.0, "mb": -30.0, "rosso": true})
	var falce := [[0.0, _mostro()], [0.7, carica], [1.15, carica], [1.3, passa], [1.45, fine], [1.9, fine], [2.6, _mostro()]]
	var spa := _anim(2.6, false, falce)
	# [tempo, inclinazione dalla verticale in giu', giro: 0 = avanti, -90 = verso la camera, 180 = dietro]
	_falciata(spa, falce, [[0.0, 174.0, 0.0], [0.7, 96.0, -172.0], [1.15, 96.0, -175.0], [1.3, 88.0, -90.0], [1.45, 87.0, 8.0], [1.9, 87.0, 8.0], [2.6, 174.0, 0.0]])
	lib.add_animation("spazzata", spa)

	var su := _posa({"q": 2.44, "b": 6.0, "arco": 14.0, "testa": -18.0, "bd": 168.0, "ad": 192.0, "sbarra": 206.0, "bs": 62.0, "as": 108.0, "bsx": 30.0, "cd": 8.0, "sd": 0.0, "cs": -16.0, "ss": -18.0, "mb": -48.0, "rosso": true})
	var giu := _posa({"q": 1.86, "b": -48.0, "testa": 30.0, "bd": 60.0, "ad": 74.0, "sbarra": 76.0, "bs": -40.0, "as": -12.0, "bsx": 24.0, "cd": 54.0, "sd": -10.0, "cs": -30.0, "ss": -58.0, "mb": -20.0, "rosso": true})
	lib.add_animation("mazzata", _anim(2.8, false, [[0.0, _mostro()], [0.75, su], [1.25, su], [1.42, giu], [2.2, giu], [2.8, _mostro()]]))

	var chiede := _posa({"b": -32.0, "testa": 24.0, "tx": -30.0, "bs": 66.0, "as": 94.0, "bd": 20.0, "ad": 70.0, "sbarra": 160.0})
	var tira := _posa({"b": -2.0, "arco": 14.0, "testa": -30.0, "tx": 0.0, "mb": -8.0, "bs": 40.0, "as": 70.0, "bsx": 30.0, "rosso": true})
	var sputa := _posa({"b": -46.0, "arco": -6.0, "testa": 10.0, "tx": 0.0, "mb": -62.0, "bs": 30.0, "as": 60.0, "bsx": 40.0, "bdx": 34.0, "rosso": true})
	var ped := _anim(3.0, false, [[0.0, _mostro()], [0.6, chiede], [1.2, chiede], [1.55, tira], [1.75, sputa], [2.3, sputa], [3.0, _mostro()]])
	lib.add_animation("pedaggio", ped)
	var can := _cannonata()
	lib.add_animation("cannone", can)
	for nome in ["attesa", "cammina", "spazzata", "mazzata", "pedaggio", "cannone"]:
		_forma(lib.get_animation(nome), true)

	var bocca := _punto(sputa, TESTA, Vector3(0.45, 0.02, -0.05))
	for i in 5:
		var nome := "Volante%d" % i
		var t0 := 1.72 + i * 0.09
		_vis(ped, nome, [[0.0, false], [t0, true], [t0 + 0.75, false]])
		_val(ped, nome + ":position", [[t0, bocca], [t0 + 0.75, Vector3(bocca.x + 5.0, 0.4 + i * 0.7, bocca.z)]])
		_val(ped, nome + ":rotation_degrees", [[t0, Vector3.ZERO], [t0 + 0.75, Vector3(540, 0, -30 + i * 12)]])
	var bg := AS + "/Cannone/Bagliore"
	_vis(can, bg, [[0.0, false], [0.6, true], [1.55, false]])
	_val(can, bg + ":scale", [[0.6, Vector3.ONE * 0.25], [1.3, Vector3.ONE], [1.36, Vector3.ONE * 2.6], [1.55, Vector3.ONE * 0.4]])
	_vis(can, "Palla", [[0.0, false], [1.38, true], [1.95, false]])
	for nome: StringName in lib.get_animation_list():
		_passo_uno(lib.get_animation(nome), 12.0)      # sempre a scatti, come un film a passo uno
	ap.add_animation_library("", lib)
	_punto(offre, "Bacino", Vector3.ZERO)


## la cannonata: punta, carica (la volata si accende), spara, il rinculo lo butta indietro
func _cannonata() -> Animation:
	var punta := _posa({"q": 2.02, "b": -30.0, "testa": 10.0, "bs": 62.0, "as": 70.0, "bsx": 14.0, "bd": 16.0, "ad": 58.0, "sbarra": 176.0, "cd": 44.0, "sd": -8.0, "cs": -30.0, "ss": -52.0, "mb": -24.0, "rosso": true})
	var trema := punta.duplicate()
	trema.merge({"b": -36.0, "as": 66.0, "testa": 16.0, "mb": -40.0}, true)
	var botto := _posa({"q": 2.2, "b": 12.0, "arco": 12.0, "testa": -30.0, "bs": 100.0, "as": 128.0, "bsx": 22.0, "bd": -14.0, "ad": 26.0, "bdx": 30.0, "sbarra": 148.0, "cd": 24.0, "sd": -4.0, "cs": -40.0, "ss": -50.0, "mb": -64.0, "rosso": true})
	var an := _anim(2.8, false, [[0.0, _mostro()], [0.55, punta], [0.8, trema], [1.0, punta], [1.15, trema], [1.3, punta], [1.42, botto], [1.8, botto], [2.8, _mostro()]])
	var da := _punto(punta, AS + "/Cannone", Vector3(0, -2.0, 0))
	_val(an, "Palla:position", [[1.38, da], [1.95, Vector3(da.x + 3.8, 0.4, da.z)]])
	_val(an, "Palla:rotation_degrees", [[1.38, Vector3.ZERO], [1.95, Vector3(400, 200, 500)]])
	return an


## Nessun braccio dentro la testa o dentro il petto: a ogni ventiquattresimo si cerca lo spostamento piu' piccolo
## di spalla e gomito che li tiene fuori (le mani raschiano la faccia, non la attraversano).
const BRACCI := ["/BraccioS", "/BraccioD"]


func _xf(n: Node3D) -> Transform3D:
	var x := Transform3D.IDENTITY
	while n != root_n:
		x = n.transform * x
		n = n.get_parent()
	return x


## di quanto il braccio entra nei volumi (0 = fuori)
func _dentro(lato: String, t: float, testa: Transform3D, petto: Transform3D) -> float:
	var bra: Node3D = root_n.get_node(T + lato)
	var avb: Node3D = bra.get_node("Avambraccio")
	var punti := []      # [punto, spessore, contro il petto]
	var xb := _xf(bra)
	var xa := _xf(avb)
	for k: float in [0.55, 0.8]:
		punti.append([xb * (avb.position * k), 0.13, false])
	for k: float in [0.05, 0.3, 0.55, 0.8, 1.0]:
		punti.append([xa * Vector3(0, -1.12 * k, 0), 0.13, k > 0.2])
	if lato == "/BraccioS" and t >= 4.45:
		for y: float in [-1.35, -1.7, -2.0]:
			punti.append([xa * Vector3(0, y, 0), 0.3, true])
	else:
		for y: float in [-1.34, -1.55]:
			punti.append([xa * Vector3(0, y, 0), 0.14, true])
	var tot := 0.0
	for q: Array in punti:
		var sp: float = q[1]
		var a: Vector3 = (testa * (q[0] as Vector3)) - Vector3(0.02, 0.5, 0)
		var da := (a / Vector3(0.24 + sp, 0.34 + sp, 0.25 + sp)).length()
		tot += maxf(0.0, 1.0 - da)
		if q[2]:
			var b: Vector3 = (petto * (q[0] as Vector3)) - Vector3(0, 0.45, 0)
			var db := (b / Vector3(0.24 + sp, 0.55 + sp, 0.3 + sp)).length()
			tot += maxf(0.0, 1.0 - db)
	return tot


func _sgombra(an: Animation) -> void:
	var tracce := {}
	for path: String in _gradi(BASE):
		tracce[path] = an.find_track(NodePath(path + ":rotation_degrees"), Animation.TYPE_VALUE)
	var quota := an.find_track(^"Bacino:position", Animation.TYPE_VALUE)
	var nuove := []      # [traccia, tempo, valore]
	var prima := {"/BraccioS": Vector3.ZERO, "/BraccioD": Vector3.ZERO}
	var peggio := 0.0
	var peggio_prima := 0.0
	var passi := int(an.length * 24.0)
	for i in passi + 1:
		var t := minf(i / 24.0, an.length)
		for path: String in tracce:
			(root_n.get_node(path) as Node3D).rotation_degrees = an.value_track_interpolate(tracce[path], t)
		(root_n.get_node("Bacino") as Node3D).position = an.value_track_interpolate(quota, t)
		var testa := _xf(root_n.get_node(TESTA)).affine_inverse()
		var petto := _xf(root_n.get_node(T)).affine_inverse()
		for lato: String in BRACCI:
			var bra: Node3D = root_n.get_node(T + lato)
			var avb: Node3D = bra.get_node("Avambraccio")
			var r0 := bra.rotation_degrees
			var a0 := avb.rotation_degrees
			var fuori := 1.0 if lato == "/BraccioS" else -1.0      # verso fuori dal busto
			var meglio: Vector3 = Vector3.ZERO
			var dentro0 := _dentro(lato, t, testa, petto)
			peggio_prima = maxf(peggio_prima, dentro0)
			var costo: float = dentro0 * 40.0 + prima[lato].length() * 0.012
			var resta := dentro0
			if dentro0 > 0.0 or prima[lato] != Vector3.ZERO:
				for dx: float in [0.0, 10.0, 20.0, 32.0, 46.0, 62.0]:
					for dz: float in [-60.0, -40.0, -26.0, -12.0, 0.0, 12.0, 26.0, 40.0, 60.0]:
						for dg: float in [-72.0, -48.0, -30.0, -15.0, 0.0, 15.0, 30.0, 48.0]:
							var d := Vector3(dx, dz, dg)
							bra.rotation_degrees = r0 + Vector3(dx * fuori, 0, dz)
							avb.rotation_degrees = a0 + Vector3(0, 0, dg)
							var mosso: float = d.length() * 0.012 + (d - prima[lato]).length() * 0.02
							if mosso >= costo:
								continue
							var den := _dentro(lato, t, testa, petto)
							var c: float = den * 40.0 + mosso
							if c < costo:
								costo = c
								meglio = d
								resta = den
			bra.rotation_degrees = r0
			avb.rotation_degrees = a0
			prima[lato] = meglio
			peggio = maxf(peggio, resta)
			nuove.append([tracce[T + lato], t, r0 + Vector3(meglio.x * fuori, 0, meglio.y)])
			nuove.append([tracce[T + lato + "/Avambraccio"], t, a0 + Vector3(0, 0, meglio.z)])
	for q: Array in nuove:
		an.track_insert_key(q[0], q[1], q[2])
	print("SGOMBRA: compenetrazione massima %.2f -> %.2f" % [peggio_prima, peggio])


## LA TRASFORMAZIONE: 7,5 secondi di dolore. La scheggia, le unghie in faccia, la schiena che si spezza, in ginocchio, a terra,
## e si rialza. Il movimento va a scatti (passo uno).
func _trasforma(offre: Dictionary) -> Animation:
	var k := func(cambi: Dictionary) -> Dictionary:
		var p := _posa({"q": 1.36, "cd": 8.0, "sd": -87.0, "cs": 86.0, "ss": -3.0})
		p.merge(cambi, true)
		return p
	var chiavi := [
		[0.0, offre], [0.9, offre.duplicate()],
		# la scheggia: uno spasmo del collo, la mano va alla guancia e graffia
		[1.0, _posa({"b": -20.0, "tx": 34.0, "ty": -30.0, "testa": -8.0, "bs": 50.0, "as": 100.0, "mb": -30.0})],
		[1.45, _posa({"b": -34.0, "tx": 16.0, "testa": 26.0, "bs": 96.0, "as": 214.0, "bsx": 22.0, "mb": -26.0})],
		[1.75, _posa({"b": -44.0, "arco": -16.0, "tw": 24.0, "tx": -36.0, "ty": 26.0, "bs": 84.0, "as": 200.0, "bsx": 18.0, "bd": 40.0, "ad": 110.0, "mb": -50.0})],
		[2.0, _posa({"b": -30.0, "tw": -28.0, "tx": 40.0, "ty": -34.0, "bs": 100.0, "as": 218.0, "bsx": 24.0, "mb": -18.0, "q": 2.2, "cs": 10.0, "ss": -50.0})],
		# la schiena si spezza all'indietro, braccia spalancate
		[2.35, _posa({"q": 2.42, "b": 28.0, "arco": 34.0, "testa": -46.0, "collo": 24.0, "tx": 10.0, "bs": -64.0, "as": -30.0, "bsx": 62.0, "bd": -56.0, "ad": -20.0, "bdx": 62.0, "sbarra": 60.0, "cd": 26.0, "sd": -20.0, "cs": -24.0, "ss": -30.0, "mb": -70.0})],
		[2.6, _posa({"q": 2.3, "b": 20.0, "arco": 40.0, "testa": -54.0, "tw": 20.0, "tx": -24.0, "bs": -40.0, "as": 20.0, "bsx": 70.0, "bd": -40.0, "ad": 20.0, "bdx": 66.0, "sbarra": 80.0, "mb": -74.0})],
		# si piega in due e cade in ginocchio
		[2.95, k.call({"q": 1.7, "b": -70.0, "arco": -24.0, "testa": 20.0, "bs": 44.0, "as": 140.0, "bd": 30.0, "ad": 90.0, "mb": -40.0, "cd": 30.0, "sd": -60.0, "cs": 60.0, "ss": -30.0})],
		[3.2, k.call({"q": 1.28, "b": -82.0, "arco": -20.0, "testa": 36.0, "tx": 30.0, "bs": 56.0, "as": 150.0, "bd": 60.0, "ad": 40.0, "bdx": 30.0, "sbarra": 90.0, "mb": -22.0})],
		# in ginocchio si torce da una parte e dall'altra, strappandosi il petto
		[3.55, k.call({"b": -16.0, "arco": 24.0, "tw": 52.0, "fianco": 22.0, "tx": -44.0, "ty": 46.0, "testa": -30.0, "bs": 70.0, "as": 168.0, "bsx": 4.0, "bd": -30.0, "ad": 50.0, "bdx": 40.0, "mb": -66.0})],
		[3.9, k.call({"b": -46.0, "arco": -20.0, "tw": -54.0, "fianco": -26.0, "tx": 44.0, "ty": -48.0, "bs": 30.0, "as": 130.0, "bsx": 40.0, "bd": 80.0, "ad": 160.0, "bdx": 20.0, "sbarra": 200.0, "mb": -44.0})],
		[4.25, k.call({"b": 24.0, "arco": 36.0, "tw": 16.0, "testa": -56.0, "collo": 26.0, "tx": -12.0, "bs": 90.0, "as": 100.0, "bd": 60.0, "ad": 120.0, "sbarra": 150.0, "mb": -76.0})],
		# il braccio gli esplode: lo protende e trema
		[4.6, k.call({"b": -14.0, "arco": 6.0, "tw": 22.0, "testa": -6.0, "ty": -44.0, "tx": 24.0, "bs": 90.0, "as": 94.0, "bsx": 52.0, "bd": -34.0, "ad": 6.0, "bdx": 34.0, "sbarra": 60.0, "mb": -54.0})],
		[5.25, k.call({"b": -10.0, "arco": 8.0, "tw": 24.0, "testa": -12.0, "ty": -48.0, "tx": 28.0, "bs": 94.0, "as": 98.0, "bsx": 54.0, "bd": -38.0, "ad": 4.0, "bdx": 36.0, "sbarra": 56.0, "mb": -64.0})],
		# crolla con la faccia a terra e raspa
		[5.55, k.call({"q": 1.12, "b": -92.0, "arco": -10.0, "testa": 2.0, "tx": 36.0, "bs": 104.0, "as": 84.0, "bd": 70.0, "ad": 96.0, "bdx": 26.0, "sbarra": 92.0, "mb": -40.0, "cd": 40.0, "sd": -100.0, "cs": 70.0, "ss": -40.0})],
		[5.75, k.call({"q": 1.08, "b": -96.0, "testa": -20.0, "tx": -30.0, "ty": 30.0, "bs": 70.0, "as": 60.0, "bsx": 30.0, "bd": 96.0, "ad": 80.0, "bdx": 34.0, "sbarra": 90.0, "mb": -60.0, "cd": 40.0, "sd": -100.0, "cs": 70.0, "ss": -40.0})],
		# silenzio, fermo
		[5.9, k.call({"q": 1.1, "b": -90.0, "testa": -10.0, "tx": -40.0, "bs": 60.0, "as": 50.0, "bd": 80.0, "ad": 86.0, "sbarra": 92.0, "mb": -16.0, "cd": 40.0, "sd": -100.0, "cs": 70.0, "ss": -40.0})],
		# solleva prima la testa, poi il resto
		[6.3, k.call({"q": 1.2, "b": -74.0, "arco": -18.0, "testa": 34.0, "collo": 30.0, "tx": 8.0, "bs": 40.0, "as": 40.0, "bd": 50.0, "ad": 80.0, "sbarra": 140.0, "mb": -30.0})],
		[6.9, _posa({"q": 1.9, "b": -54.0, "arco": -16.0, "testa": 26.0, "cd": 56.0, "sd": -14.0, "cs": -30.0, "ss": -62.0, "bs": 20.0, "as": 40.0, "bd": 30.0, "ad": 76.0})],
		[7.5, _mostro({"rosso": true})],
	]
	var an := _anim(7.5, false, chiavi)
	_sgombra(an)
	_forma(an, false)
	_vis(an, TESTA + "/Schegge", [[0.0, true]])
	var quando := [0.9, 1.75, 1.95, 2.2, 2.4, 2.6, 2.85, 3.05, 3.3, 3.5]
	for j in 10:
		var t0: float = quando[j]
		_vis(an, TESTA + "/Schegge/S%d" % j, [[0.0, false], [t0, true]] if j == 6 or j == 8 else [[0.0, false], [t0, true], [5.2, false]])
		_val(an, TESTA + "/Schegge/S%d:scale" % j, [[0.0, Vector3.ONE * 0.2], [t0, Vector3.ONE * 0.2], [t0 + 0.12, Vector3.ONE * 0.55], [t0 + 0.5, Vector3.ONE]])
	var grappoli := {T + "/Rottami": 2.9, TESTA + "/Rottami": 3.55, T + "/BraccioD/Rottami": 3.9}
	for q: String in grappoli:
		var t1: float = grappoli[q]
		var vis := [[0.0, false], [t1, true]]
		if q.begins_with(TESTA):
			vis.append([5.2, false])      # la colonnina li inghiotte
		_vis(an, q, vis)
		_val(an, q + ":scale", [[0.0, Vector3.ONE * 0.2], [t1, Vector3.ONE * 0.2], [t1 + 0.15, Vector3.ONE * 1.5], [t1 + 0.35, Vector3.ONE * 0.8], [t1 + 0.6, Vector3.ONE * 1.2], [t1 + 0.9, Vector3.ONE]])
	var sfarfalla := func(path: String, t: float) -> void:
		_vis(an, path, [[0.0, false], [t, true], [t + 0.05, false], [t + 0.1, true]])
	var quando_cy := [2.55, 3.45, 2.75, 4.4, 3.75, 4.05]
	for i in CYBER.size():
		sfarfalla.call(CYBER[i], quando_cy[i])
	# il petto: i cavi entrano, il palo esce dalla schiena
	sfarfalla.call(T + "/Cavi", 2.45)
	sfarfalla.call(T + "/Semaforo", 2.35)
	_val(an, T + "/Semaforo:position", [[0.0, Vector3(-0.1, -1.2, 0.16)], [2.35, Vector3(-0.1, -1.2, 0.16)], [2.65, Vector3(-0.3, -0.2, 0.16)], [3.0, Vector3(-0.3, -0.2, 0.16)], [3.25, Vector3(-0.44, 0.75, 0.16)]])
	sfarfalla.call(SB + "/Innesto", 2.7)
	for i in 8:
		var t2 := 2.95 + i * 0.13
		sfarfalla.call(SB + "/Strisce/S%d" % i, t2)
		_vis(an, SB + "/Legno/L%d" % i, [[0.0, true], [t2, false]])
	for q in ["Uncino", "Punta"]:
		_vis(an, SB + "/Legno/" + q, [[0.0, true], [3.95, false]])
	sfarfalla.call(SB + "/Strisce/Catarifrangente", 4.0)
	sfarfalla.call(SB + "/Strisce/Contrappeso", 2.9)
	sfarfalla.call(SB + "/Strisce/Perno", 2.9)
	# il braccio diventa cannone
	_vis(an, AS + "/Mano", [[0.0, true], [4.45, false]])
	_vis(an, AS + "/Cannone", [[0.0, false], [4.45, true]])
	_val(an, AS + "/Cannone:scale", [[0.0, Vector3.ONE * 0.3], [4.45, Vector3(0.7, 0.3, 0.7)], [4.65, Vector3(1.5, 0.6, 1.5)], [4.85, Vector3(0.85, 1.25, 0.85)], [5.15, Vector3.ONE]])
	# la colonnina cresce dentro il cranio e le monete saltano via dagli occhi
	_vis(an, TESTA + "/Moderna", [[0.0, false], [4.2, true]])
	_val(an, TESTA + "/Moderna:scale", [[0.0, Vector3(0.45, 0.3, 0.45)], [4.2, Vector3(0.45, 0.3, 0.45)], [4.6, Vector3(0.85, 0.8, 0.85)], [5.1, Vector3.ONE]])
	_vis(an, TESTA + "/Antica", [[0.0, true], [4.75, false]])
	_vis(an, TESTA + "/Antica/Monete", [[0.0, true], [4.25, false]])
	_val(an, TESTA + "/Berretto:position", [[0.0, Vector3(-0.12, 0.76, 0)], [4.2, Vector3(-0.12, 0.76, 0)], [5.1, Vector3(-0.1, 1.08, 0)]])
	var occhi := _punto(chiavi[12][1], TESTA, Vector3(0.2, 0.47, -0.1))
	for i in 2:
		var nome := "Caduta%d" % i
		_vis(an, nome, [[0.0, false], [4.25, true]])
		_val(an, nome + ":position", [[4.25, occhi], [4.45, occhi + Vector3(0.4 + i * 0.2, 0.3, -0.2 - i * 0.3)], [4.85, Vector3(occhi.x + 0.8 + i * 0.5, 0.03, -0.5 - i * 0.6)],
			[5.05, Vector3(occhi.x + 1.0 + i * 0.5, 0.3, -0.6 - i * 0.7)], [5.25, Vector3(occhi.x + 1.15 + i * 0.5, 0.03, -0.7 - i * 0.7)]])
		_val(an, nome + ":rotation_degrees", [[4.25, Vector3.ZERO], [5.25, Vector3(720, 200 * i, 360)]])
	_distendi(an)
	_passo_uno(an, 12.0, true)
	return an


## la trasformazione e' scritta in 7,5 s e poi distesa: piu' lenta, con una pausa sui momenti che vanno letti
const LENTO := 1.35
const PAUSA := 0.6
const PAUSE := [1.6, 2.45, 3.3, 4.0, 5.15, 6.6]


static func tempo(t: float) -> float:
	var out := t * LENTO
	for h: float in PAUSE:
		if t > h:
			out += PAUSA
	return out


func _distendi(an: Animation) -> void:
	for tr in an.get_track_count():
		var chiavi := []
		for k in an.track_get_key_count(tr):
			chiavi.append([an.track_get_key_time(tr, k), an.track_get_key_value(tr, k)])
		var nuove := []
		for q: Array in chiavi:
			nuove.append([tempo(q[0]), q[1]])
		if an.value_track_get_update_mode(tr) != Animation.UPDATE_DISCRETE and chiavi.size() > 1:
			for h: float in PAUSE:
				if h > float(chiavi[0][0]) and h < float(chiavi[-1][0]):
					var v: Variant = an.value_track_interpolate(tr, h)
					nuove.append([tempo(h), v])
					nuove.append([tempo(h) + PAUSA, v])
		while an.track_get_key_count(tr) > 0:
			an.track_remove_key(tr, 0)
		an.length = maxf(an.length, tempo(7.5))
		for q: Array in nuove:
			an.track_insert_key(tr, q[0], q[1])
	an.length = tempo(7.5)


## come un film girato a passo uno: ogni cosa resta ferma per un fotogramma, poi scatta; il corpo trema
func _passo_uno(an: Animation, fps: float, tremore := false) -> void:
	for tr in an.get_track_count():
		if an.value_track_get_update_mode(tr) == Animation.UPDATE_DISCRETE:
			continue
		var tempi := []
		var t := 0.0
		while t < an.length:
			tempi.append(t)
			t += 1.0 / fps
		tempi.append(an.length)
		var path := str(an.track_get_path(tr))
		var trema := 0.0
		for q: Array in [[B, 2.5], [T, 3.5], [COLLO, 6.0], [AD, 4.0], [AS, 6.0]]:
			if path == q[0] + ":rotation_degrees":
				trema = q[1]
		var valori := []
		for i in tempi.size():
			var v: Variant = an.value_track_interpolate(tr, tempi[i])
			var quieto: bool = tempi[i] > tempo(5.6) and tempi[i] < tempo(5.9)
			if tremore and trema > 0.0 and tempi[i] > tempo(1.0) and tempi[i] < tempo(5.6) and not quieto:
				v += Vector3(0.0, 0, trema * (0.4 if (i / 3) % 2 == 0 else -0.4))
			valori.append(v)
		while an.track_get_key_count(tr) > 0:
			an.track_remove_key(tr, 0)
		an.value_track_set_update_mode(tr, Animation.UPDATE_DISCRETE)
		for i in tempi.size():
			an.track_insert_key(tr, tempi[i], valori[i])


## la sbarra che gira in orizzontale: esce dal piano del braccio, quindi si cuoce a 30 fotogrammi al secondo
func _falciata(an: Animation, pose: Array, giri: Array) -> void:
	an.remove_track(an.find_track(SB + ":rotation_degrees", Animation.TYPE_VALUE))
	var tr := an.add_track(Animation.TYPE_VALUE)
	an.track_set_path(tr, SB + ":quaternion")
	for i in int(an.length * 30.0) + 1:
		var t := minf(i / 30.0, an.length)
		var a := _tra(giri, t)
		var p := deg_to_rad(lerpf(a[0][1], a[1][1], a[2]))
		var y := deg_to_rad(lerpf(a[0][2], a[1][2], a[2]))
		var b := _tra(pose, t)
		var ad := deg_to_rad(lerpf(b[0][1]["ad"], b[1][1]["ad"], b[2]))
		var d := Vector3(sin(p) * cos(y), -cos(p), sin(p) * sin(y))
		an.track_insert_key(tr, t, Quaternion(Vector3.BACK, -ad) * Quaternion(Vector3.DOWN, d))


func _tra(chiavi: Array, t: float) -> Array:
	var i := 0
	while i + 2 < chiavi.size() and t > float(chiavi[i + 1][0]):
		i += 1
	var k := clampf((t - float(chiavi[i][0])) / (float(chiavi[i + 1][0]) - float(chiavi[i][0])), 0.0, 1.0)
	return [chiavi[i], chiavi[i + 1], smoothstep(0.0, 1.0, k)]


func _mat(tipo: String, c := Color.WHITE) -> ShaderMaterial:
	var chiave := tipo + (c.to_html() if tipo == "acceso" else "")
	if not mats.has(chiave):
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("colori_vertici", true)
		m.set_shader_parameter("luce", tipo == "acceso")
		if tipo == "acceso":
			m.set_shader_parameter("col", c)      # le cose accese prendono il colore da qui, non dai vertici
		m.set_shader_parameter("trama", {"pelle": 0.6, "panno": 0.45, "ferro": 0.5, "liscio": 0.0, "acceso": 0.0}[tipo])
		m.set_shader_parameter("bordo_luce", Vector3.ZERO if tipo == "acceso" else Vector3(0.09, 0.11, 0.16))
		m.set_shader_parameter("boil", 0.004)
		# come la Cosa in gioco: luci vere con le ombre (chiaroscuro), i suoi colori appena leggibili al buio
		m.set_shader_parameter("mondo", 1.0)
		m.set_shader_parameter("luce_k", 1.9)
		m.set_shader_parameter("colori_propri", 0.05)
		m.set_shader_parameter("hero_glow", 0.0)
		mats[chiave] = m
	return mats[chiave]


func _tipo(c: Color) -> String:
	if c in [PELLE, LIVIDO, CARNE, OSSO]:
		return "pelle"
	if c in [PANNO, PANNO_2, CUOIO, LEGNO, CAPELLI]:
		return "panno"
	if c in [FERRO, METALLO, RUGGINE, LAMIERA, OTTONE, CROMO]:
		return "ferro"
	if c in [L_ROSSA, L_VERDE, L_AMBRA, N_CIANO, N_MAGENTA]:
		return "acceso"
	return "liscio"


## una riga di neon: il tubo acceso
func _neon(padre: Node3D, punti: Array, c: Color, sp := 0.034) -> void:
	var s: Array = []
	for i in punti.size():
		s.append(sp)
	_asta(padre, "Neon", punti, s, c, 5, 0.0)


## una placca di corazza, con la sua riga accesa
func _placca(padre: Node3D, pos: Vector3, dim: Vector3, giro: Vector3, c: Color, neon := Color.BLACK) -> void:
	var n := _nodo(padre, "Placca", pos)
	n.rotation_degrees = giro
	_cassa(n, "Lastra", dim, Vector3.ZERO, c, 0.05)
	for k: float in [-1.0, 1.0]:
		_grumo(n, "Vite", Vector3(dim.x * 0.5, dim.y * 0.34 * k, dim.z * 0.34 * k), Vector3(0.02, 0.025, 0.025), METALLO, 0.05, 6)
	if neon != Color.BLACK:
		_neon(n, [Vector3(dim.x * 0.56, -dim.y * 0.3, -dim.z * 0.2), Vector3(dim.x * 0.58, dim.y * 0.3, -dim.z * 0.2)], neon)


func _petto(tor: Node3D) -> void:
	# il pastrano chiuso, i risvolti, il bavero alto, la bandoliera
	for z: float in [-1.0, 1.0]:
		_asta(tor, "Risvolto", [Vector3(0.0, 1.02, 0.16 * z), Vector3(0.22, 0.72, 0.1 * z), Vector3(0.2, 0.25, 0.04 * z), Vector3(0.16, 0.0, 0.12 * z)], [0.07, 0.085, 0.06, 0.04], PANNO_2, 6, 0.12)
		_asta(tor, "Bavero", [Vector3(0.14, 0.92, 0.2 * z), Vector3(0.04, 1.14, 0.3 * z), Vector3(-0.22, 1.2, 0.22 * z)], [0.09, 0.08, 0.05], PANNO, 6, 0.16)
	_asta(tor, "Bandoliera", [Vector3(-0.02, 0.96, -0.4), Vector3(0.27, 0.56, -0.18), Vector3(0.25, 0.26, 0.14), Vector3(0.0, 0.08, 0.3)], [0.045, 0.055, 0.055, 0.045], CUOIO, 6, 0.05)
	for i in 4:
		_grumo(tor, "Borchia", Vector3(0.3, 0.6 - i * 0.12, -0.19 + i * 0.1), Vector3(0.03, 0.035, 0.035), OTTONE, 0.05, 7)
	_grumo(tor, "Strappo", Vector3(0.22, 0.4, -0.22), Vector3(0.05, 0.14, 0.09), CARNE, 0.4, 9)

	var cavi := _nodo(tor, "Cavi")
	_asta(cavi, "Cavo", [Vector3(0.1, 1.2, -0.14), Vector3(0.46, 0.95, -0.34), Vector3(0.42, 0.5, -0.32), Vector3(0.2, 0.36, -0.2)], [0.04, 0.05, 0.05, 0.06], BUIO, 7)
	_asta(cavi, "Cavo", [Vector3(0.04, 1.25, 0.14), Vector3(0.42, 0.95, 0.4), Vector3(0.34, 0.55, 0.24), Vector3(0.2, 0.5, 0.06)], [0.035, 0.042, 0.042, 0.05], BUIO, 7)

	var cy := _nodo(tor, "Cyber")
	# il petto aperto a forza, e dentro, fra i lembi, il nucleo che gli hanno piantato
	_grumo(cy, "Squarcio_petto", Vector3(0.2, 0.56, -0.14), Vector3(0.11, 0.3, 0.19), BUIO, 0.2, 13)
	for i in 14:
		var a := i * TAU / 14.0
		var p := Vector3(0.27, 0.56 + sin(a) * 0.29, -0.14 + cos(a) * 0.19)
		_grumo(cy, "Lembo_carne", p, Vector3(0.05, 0.065, 0.055), CARNE if i % 3 else LIVIDO, 0.45, 8)
		if i % 2 == 0:
			_asta(cy, "Uncino_petto", [p + Vector3(0.05, 0, 0), p + Vector3(0.1, sin(a) * 0.09, cos(a) * 0.09), p + Vector3(0.0, sin(a) * 0.17, cos(a) * 0.15)], [0.02, 0.017, 0.008], CROMO, 5, 0.03)
	_grumo(cy, "Nucleo", Vector3(0.31, 0.56, -0.14), Vector3(0.05, 0.065, 0.065), N_CIANO, 0.18, 9)
	for i in 7:
		var a2 := i * TAU / 7.0 + 0.4
		_asta(cy, "Vena_nucleo", [Vector3(0.32, 0.56 + sin(a2) * 0.05, -0.14 + cos(a2) * 0.05), Vector3(0.37, 0.56 + sin(a2 + 0.5) * 0.16, -0.14 + cos(a2 + 0.5) * 0.11), Vector3(0.27, 0.56 + sin(a2) * 0.29, -0.14 + cos(a2) * 0.19)],
			[0.022, 0.015, 0.025], CARNE if i % 2 else BUIO, 5, 0.2)
	_placca(cy, Vector3(-0.02, 0.98, -0.6), Vector3(0.46, 0.14, 0.34), Vector3(-18, 0, -10), FERRO)
	_placca(cy, Vector3(-0.04, 1.08, -0.62), Vector3(0.34, 0.1, 0.24), Vector3(-24, 0, -14), CROMO)
	for i in 5:      # la spina dorsale artificiale
		_placca(cy, Vector3(-0.5 - sin(i * 0.8) * 0.05, 0.14 + i * 0.19, 0.0), Vector3(0.1, 0.12, 0.18), Vector3(0, 180, -8 + i * 6), CROMO)


## l'innesto su un braccio: placche cromate, un pistone, un anello acceso
func _braccio_cyber(avb: Node3D, z: float) -> void:
	var cy := _nodo(avb, "Cyber")
	_forma_libera(cy, "Guaina", [Vector3(0, -0.1, 0), Vector3(0.01, -0.4, 0), Vector3(0, -0.72, 0)], [Vector2(0.11, 0.11), Vector2(0.14, 0.14), Vector2(0.09, 0.09)], 10, FERRO, 0.06, 0.5)
	for y: float in [-0.16, -0.66]:
		_asta(cy, "Anello", [Vector3(0, y + 0.035, 0), Vector3(0, y - 0.035, 0)], [0.15, 0.15], CROMO, 10, 0.03)
	_asta(cy, "Pistone", [Vector3(-0.13, 0.05, -0.08 * z), Vector3(-0.17, -0.45, -0.08 * z), Vector3(-0.08, -0.95, -0.05 * z)], [0.035, 0.028, 0.02], CROMO, 7, 0.02)
	for i in 12:
		var a := i * 2.4
		_grumo(cy, "Labbro", Vector3(cos(a) * 0.12, -0.08 if i % 2 else -0.76, sin(a) * 0.12), Vector3(0.05, 0.07, 0.05), CARNE if i % 3 else LIVIDO, 0.45, 7)


func _gambe_cyber(sti: Node3D, z: float) -> void:
	var cy := _nodo(sti, "Cyber")
	_grumo(cy, "Disco", Vector3(0.04, 0, 0.14 * z), Vector3(0.11, 0.11, 0.05), CROMO, 0.04, 12)
	_grumo(cy, "Spia", Vector3(0.04, 0, 0.19 * z), Vector3(0.035, 0.035, 0.02), METALLO, 0.02, 8)
	_forma_libera(cy, "Stinchiera", [Vector3(0.08, -0.14, 0), Vector3(0.12, -0.4, 0), Vector3(0.09, -0.74, 0)], [Vector2(0.07, 0.11), Vector2(0.1, 0.15), Vector2(0.06, 0.1)], 9, FERRO, 0.06, 0.45)
	_asta(cy, "Pistone", [Vector3(-0.13, 0.02, 0), Vector3(-0.19, -0.42, 0), Vector3(-0.1, -0.85, 0)], [0.035, 0.028, 0.022], CROMO, 7, 0.02)


## il segnale di corsia del casello: la croce rossa e la freccia verde
func _semaforo(tor: Node3D) -> void:
	var sem := _nodo(tor, "Semaforo", Vector3(-0.44, 0.75, 0.16))
	_asta(sem, "Palo", [Vector3(0.04, -0.2, 0), Vector3(-0.08, 0.6, 0.02), Vector3(-0.2, 1.15, -0.03), Vector3(-0.14, 1.45, 0)], [0.07, 0.065, 0.06, 0.055], FERRO, 9, 0.05)
	for i in 8:
		var a := i * 0.82
		_spuntone(sem, "Squarcio", Vector3(cos(a) * 0.09, 0.02, sin(a) * 0.09), Vector3(cos(a), 1.2, sin(a)), 0.22 + (i % 3) * 0.1, 0.045, CARNE if i % 3 else CROMO)
	var testa := _nodo(sem, "Lanterne", Vector3(-0.08, 1.82, 0))
	testa.rotation_degrees.z = 10.0
	# il pannello guarda avanti e un poco verso la camera
	testa.rotation_degrees.y = 34.0
	_cassa(testa, "Cassa", Vector3(0.24, 0.96, 0.56), Vector3.ZERO, FERRO, 0.04)
	for q in [["Rossa", 0.22], ["Verde", -0.22]]:
		var y: float = q[1]
		var spenta := _nodo(testa, "Spenta" + q[0])
		var accesa := _nodo(testa, "Accesa" + q[0])
		_cassa(spenta, "Vetro", Vector3(0.04, 0.38, 0.44), Vector3(0.12, y, 0), BUIO, 0.0)
		if q[0] == "Rossa":
			for k: float in [-1.0, 1.0]:
				_asta(accesa, "Croce", [Vector3(0.17, y - 0.14, -0.14 * k), Vector3(0.17, y + 0.14, 0.14 * k)], [0.04, 0.04], L_ROSSA, 6, 0.0)
		else:
			_asta(accesa, "Gambo", [Vector3(0.17, y + 0.16, 0), Vector3(0.17, y - 0.12, 0)], [0.038, 0.038], L_VERDE, 6, 0.0)
			for k: float in [-1.0, 1.0]:
				_asta(accesa, "Punta", [Vector3(0.17, y - 0.14, 0), Vector3(0.17, y + 0.02, 0.15 * k)], [0.038, 0.038], L_VERDE, 6, 0.0)
	for z: float in [-1.0, 1.0]:
		_asta(sem, "Filo", [Vector3(-0.2, 1.45, 0.14 * z), Vector3(-0.5, 0.8, 0.2 * z), Vector3(-0.08, 0.2, 0.1 * z)], [0.018, 0.018, 0.018], BUIO, 5)


## la testa. Mascella e mandibola restano sempre; il volto del gabelliere (Antica) lascia il posto alla maschera (Moderna).
func _testa(tor: Node3D) -> void:
	var col := _nodo(tor, "Collo", Vector3(0.04, 0.98, 0))
	_asta(col, "Gola", [Vector3(-0.02, -0.08, 0), Vector3(0.14, 0.24, -0.02), Vector3(0.24, 0.42, 0)], [0.17, 0.12, 0.12], PELLE, 11, 0.08)
	for z: float in [-1.0, 1.0]:
		_asta(col, "Tendine", [Vector3(0.1, -0.06, 0.18 * z), Vector3(0.22, 0.2, 0.09 * z), Vector3(0.28, 0.45, 0.11 * z)], [0.035, 0.025, 0.03], LIVIDO, 5)
	var tes := _nodo(col, "Testa", Vector3(0.26, 0.42, 0))
	tes.scale = Vector3.ONE * 1.3
	_forma_libera(tes, "Mascella", [Vector3(0.05, 0.1, 0), Vector3(0.06, 0.2, 0), Vector3(0.02, 0.3, 0)], [Vector2(0.16, 0.16), Vector2(0.19, 0.19), Vector2(0.18, 0.19)], 12, PELLE, 0.06)
	for i in 6:
		var z0 := -0.11 + i * 0.044
		var x := 0.22 - absf(z0) * 0.3
		_asta(tes, "Dente", [Vector3(x, 0.13, z0), Vector3(x + 0.01, 0.06 - (i * 3 % 4) * 0.012, z0)], [0.019, 0.006], OSSO, 5)
	var man := _nodo(tes, "Mandibola", Vector3(-0.07, 0.12, 0))
	_forma_libera(man, "Mento", [Vector3(0.0, -0.06, 0), Vector3(0.14, -0.14, 0), Vector3(0.27, -0.16, 0), Vector3(0.32, -0.14, 0)], [Vector2(0.17, 0.05), Vector2(0.17, 0.065), Vector2(0.11, 0.07), Vector2(0.05, 0.04)], 11, PELLE, 0.05)
	_asta(man, "Linguaccia", [Vector3(0.04, -0.08, 0), Vector3(0.18, -0.09, 0), Vector3(0.28, -0.12, 0.02)], [0.06, 0.05, 0.02], CARNE, 7)
	for i in 6:
		var z2 := -0.09 + i * 0.036
		var x2 := 0.29 - absf(z2) * 0.4
		_asta(man, "Dente", [Vector3(x2, -0.11, z2), Vector3(x2 + 0.005, -0.04 + (i * 5 % 3) * 0.012, z2)], [0.017, 0.006], OSSO, 5)

	# il volto di prima: pieno, scavato, con le monete sugli occhi e la bocca cucita
	var ant := _nodo(tes, "Antica")
	_forma_libera(ant, "Testa_piena", [Vector3(0.02, 0.28, 0), Vector3(0.04, 0.38, 0), Vector3(0.03, 0.5, 0), Vector3(-0.01, 0.64, 0), Vector3(-0.07, 0.76, 0), Vector3(-0.1, 0.82, 0)],
		[Vector2(0.18, 0.19), Vector2(0.21, 0.21), Vector2(0.21, 0.23), Vector2(0.22, 0.24), Vector2(0.16, 0.18), Vector2(0.05, 0.06)], 16, PELLE, 0.05)
	_asta(ant, "Naso", [Vector3(0.2, 0.52, 0), Vector3(0.29, 0.38, 0), Vector3(0.22, 0.35, 0)], [0.028, 0.05, 0.03], PELLE, 7, 0.08)
	for z3: float in [-1.0, 1.0]:
		_grumo(ant, "Occhiaia", Vector3(0.185, 0.48, 0.105 * z3), Vector3(0.045, 0.07, 0.08), LIVIDO, 0.08, 10)
		_asta(ant, "Arcata", [Vector3(0.21, 0.55, 0.02 * z3), Vector3(0.24, 0.575, 0.11 * z3), Vector3(0.16, 0.54, 0.2 * z3)], [0.03, 0.038, 0.026], PELLE, 7)
		_grumo(ant, "Orecchio", Vector3(-0.02, 0.44, 0.23 * z3), Vector3(0.045, 0.08, 0.025), PELLE, 0.2, 8)
		for i in 5:
			var zz := (0.2 + (i % 3) * 0.015) * z3
			var x0 := 0.0 - i * 0.045
			_asta(ant, "Capelli", [Vector3(x0, 0.68, zz), Vector3(x0 - 0.05, 0.46, zz * 1.2), Vector3(x0 - 0.02, 0.18 - (i % 4) * 0.06, zz * 1.15)], [0.022, 0.016, 0.003], CAPELLI, 5)
	var monete := _nodo(ant, "Monete")
	for z4: float in [-1.0, 1.0]:
		_grumo(monete, "Moneta", Vector3(0.232, 0.48, 0.105 * z4), Vector3(0.018, 0.055, 0.055), OTTONE, 0.04, 12)
		_asta(monete, "Sangue", [Vector3(0.23, 0.43, 0.105 * z4), Vector3(0.215, 0.34, 0.12 * z4), Vector3(0.2, 0.24, 0.11 * z4)], [0.015, 0.011, 0.004], CARNE, 4)
	for i in 4:
		var z6 := -0.09 + i * 0.06
		_asta(ant, "Spago", [Vector3(0.245, 0.19, z6 + 0.012), Vector3(0.265, 0.03, z6 - 0.012)], [0.008, 0.008], BUIO, 4)

	# la faccia di adesso: non una maschera pulita. Il ferro gli e' entrato nel cranio dalla parte lontana; da questa e' carne
	# viva, tirata con i fili, l'occhio senza palpebra e la guancia aperta sui denti
	var mod := _nodo(tes, "Moderna")
	_forma_libera(mod, "Volto_vivo", [Vector3(0.02, 0.27, 0), Vector3(0.05, 0.38, -0.02), Vector3(0.02, 0.5, -0.02), Vector3(-0.01, 0.64, -0.01), Vector3(-0.08, 0.76, 0), Vector3(-0.11, 0.82, 0)],
		[Vector2(0.17, 0.19), Vector2(0.2, 0.22), Vector2(0.2, 0.24), Vector2(0.21, 0.23), Vector2(0.15, 0.17), Vector2(0.05, 0.06)], 16, Color(0.27, 0.19, 0.17), 0.09)
	_forma_libera(mod, "Mezza_maschera", [Vector3(0.04, 0.26, 0.11), Vector3(0.08, 0.42, 0.12), Vector3(0.05, 0.6, 0.12), Vector3(-0.03, 0.78, 0.09), Vector3(-0.14, 0.9, 0.04)],
		[Vector2(0.18, 0.13), Vector2(0.22, 0.17), Vector2(0.23, 0.18), Vector2(0.2, 0.19), Vector2(0.07, 0.08)], 12, Color(0.055, 0.06, 0.07), 0.1, 0.55)
	_asta(mod, "Visiera_", [Vector3(0.3, 0.6, -0.02), Vector3(0.3, 0.62, 0.12), Vector3(0.2, 0.62, 0.27), Vector3(-0.02, 0.6, 0.31)], [0.04, 0.065, 0.065, 0.045], BUIO, 8, 0.05)
	_neon(mod, [Vector3(0.36, 0.605, 0.0), Vector3(0.37, 0.625, 0.13), Vector3(0.27, 0.625, 0.31), Vector3(0.05, 0.605, 0.36)], N_MAGENTA, 0.022)
	_asta(mod, "Chiodo", [Vector3(0.36, 0.63, -0.03), Vector3(0.2, 0.59, -0.03)], [0.035, 0.02], CROMO, 7, 0.03)
	_grumo(mod, "Piaga", Vector3(0.21, 0.59, -0.04), Vector3(0.05, 0.075, 0.06), CARNE, 0.4, 9)
	for i in 3:
		_asta(mod, "Colatura", [Vector3(0.245, 0.56, -0.04 + i * 0.03), Vector3(0.26, 0.4 - i * 0.05, -0.02 + i * 0.045), Vector3(0.22, 0.22 - i * 0.04, -0.01 + i * 0.05)], [0.018, 0.012, 0.003], CARNE, 4)
	for i in 6:      # le graffette lungo la giuntura fra la carne e il ferro
		var y := 0.3 + i * 0.1
		_asta(mod, "Graffetta", [Vector3(0.21 - i * 0.012, y, -0.02), Vector3(0.27 - i * 0.015, y + 0.015, 0.02), Vector3(0.22 - i * 0.012, y + 0.03, 0.07)], [0.009, 0.012, 0.009], CROMO, 4)
	# l'occhio, enorme e senza palpebra, in un'orbita scavata
	_grumo(mod, "Orbita_viva", Vector3(0.17, 0.48, -0.14), Vector3(0.07, 0.11, 0.11), CARNE, 0.25, 11)
	var occ := _nodo(mod, "Occhio", Vector3(0.23, 0.48, -0.14))
	_grumo(occ, "Bulbo", Vector3.ZERO, Vector3(0.105, 0.108, 0.108), Color(0.95, 0.92, 0.84), 0.02, 14)
	_grumo(occ, "Iride", Vector3(0.082, 0, 0), Vector3(0.016, 0.032, 0.032), LIVIDO, 0.03, 10)
	_grumo(occ, "Pupilla", Vector3(0.096, 0, 0), Vector3(0.008, 0.014, 0.014), BUIO, 0.02, 8)
	for i in 6:
		var az := i * 1.05
		_asta(occ, "Venuzza", [Vector3(0.03, sin(az) * 0.09, cos(az) * 0.09), Vector3(0.082, sin(az) * 0.045, cos(az) * 0.045)], [0.007, 0.002], CARNE, 4)
	# due ami gli tengono aperta la palpebra, un terzo gli tira l'angolo della bocca
	for f: Array in [[Vector3(0.24, 0.57, -0.17), Vector3(0.06, 0.84, -0.27)], [Vector3(0.24, 0.39, -0.17), Vector3(-0.02, 0.22, -0.3)], [Vector3(0.2, 0.18, -0.18), Vector3(-0.06, 0.46, -0.28)]]:
		_asta(mod, "Filo_amo", [f[0], f[1]], [0.007, 0.009], CROMO, 4, 0.0)
		_grumo(mod, "Amo", f[0], Vector3(0.024, 0.024, 0.024), CROMO, 0.1, 6)
		_grumo(mod, "Strappo_amo", (f[0] as Vector3) + Vector3(-0.012, 0, 0), Vector3(0.028, 0.045, 0.035), CARNE, 0.4, 7)
		_grumo(mod, "Perno_amo", f[1], Vector3(0.04, 0.04, 0.03), FERRO, 0.05, 8)
	# la guancia aperta: si vedono i denti fino in fondo
	_grumo(mod, "Guancia_aperta", Vector3(0.09, 0.21, -0.17), Vector3(0.13, 0.085, 0.05), BUIO, 0.3, 11)
	for i in 6:
		var x := 0.19 - i * 0.035
		_asta(mod, "Molare", [Vector3(x, 0.27, -0.195), Vector3(x + 0.008, 0.2 + (i % 2) * 0.012, -0.21)], [0.017, 0.006], OSSO, 5)
		_asta(mod, "Molare", [Vector3(x - 0.012, 0.14, -0.195), Vector3(x - 0.004, 0.2 - (i % 3) * 0.012, -0.21)], [0.017, 0.006], OSSO, 5)
	for i in 4:
		var x1 := 0.17 - i * 0.07
		_asta(mod, "Brandello", [Vector3(x1, 0.29, -0.2), Vector3(x1 - 0.02, 0.21, -0.23), Vector3(x1 + 0.01, 0.13, -0.2)], [0.014, 0.007, 0.012], CARNE if i % 2 else PELLE, 5, 0.3)
	for i in 5:      # i tubi piantati nel cranio, con la pelle gonfia attorno
		var z7 := -0.16 + i * 0.09
		var pts := [Vector3(-0.14, 0.76 - absf(z7) * 0.7, z7), Vector3(-0.42 - (i % 2) * 0.08, 0.52, z7 * 1.7), Vector3(-0.34, 0.08 - (i % 3) * 0.1, z7 * 2.1), Vector3(-0.2, -0.28, z7 * 1.9)]
		_asta(mod, "Treccia", pts, [0.038, 0.042, 0.034, 0.025], BUIO if i % 2 else FERRO, 7, 0.08)
		_grumo(mod, "Gonfiore", pts[0], Vector3(0.07, 0.06, 0.065), CARNE if i % 2 else LIVIDO, 0.4, 8)
	for i in 3:
		_asta(mod, "Capelli_rimasti", [Vector3(-0.02 - i * 0.05, 0.76, -0.17), Vector3(-0.08 - i * 0.05, 0.52, -0.27), Vector3(-0.05 - i * 0.05, 0.24 - i * 0.07, -0.26)], [0.016, 0.011, 0.002], CAPELLI, 4)
	var lin := _nodo(mod, "Lingua", Vector3(0.17, 0.12, 0.02))
	_asta(lin, "Radice", [Vector3.ZERO, Vector3(0.13, -0.02, 0), Vector3(0.18, -0.12, 0)], [0.06, 0.045, 0.03], CARNE, 7)
	var big := _cassa(lin, "Biglietto", Vector3(0.015, 0.3, 0.1), Vector3(0.2, -0.3, 0), Color(0.24, 0.22, 0.18), 0.02)
	big.rotation_degrees.z = 9.0
	for i in 5:
		_cassa(lin, "Riga", Vector3(0.006, 0.01, 0.065), Vector3(0.214 - i * 0.008, -0.22 - i * 0.038, 0), BUIO, 0.0)

	var ber := _nodo(tes, "Berretto", Vector3(-0.08, 0.93, 0))
	_forma_libera(ber, "Calotta", [Vector3(0, -0.02, 0), Vector3(-0.01, 0.07, 0), Vector3(-0.05, 0.19, 0.02), Vector3(-0.09, 0.21, 0.03)], [Vector2(0.21, 0.23), Vector2(0.24, 0.26), Vector2(0.28, 0.3), Vector2(0.1, 0.12)], 13, PANNO_2, 0.09)
	_asta(ber, "Visiera", [Vector3(0.12, 0.0, -0.2), Vector3(0.3, -0.02, -0.04), Vector3(0.22, -0.01, 0.17)], [0.015, 0.05, 0.012], BUIO, 6, 0.1)
	_grumo(ber, "Stemma", Vector3(0.23, 0.1, 0), Vector3(0.02, 0.055, 0.055), OTTONE, 0.05, 8)

	var sch := _nodo(tes, "Schegge")
	var punti := [[Vector3(0.19, 0.34, -0.17), Vector3(0.6, 0.1, -0.8)], [Vector3(0.22, 0.27, -0.11), Vector3(0.9, -0.2, -0.4)], [Vector3(0.12, 0.4, -0.22), Vector3(0.3, 0.3, -0.9)],
		[Vector3(0.2, 0.57, -0.07), Vector3(0.8, 0.6, -0.2)], [Vector3(0.09, 0.22, -0.19), Vector3(0.2, -0.4, -0.9)], [Vector3(0.0, 0.66, -0.23), Vector3(-0.3, 0.6, -0.7)],
		[Vector3(0.19, 0.38, 0.17), Vector3(0.7, 0.1, 0.7)], [Vector3(-0.17, 0.5, -0.19), Vector3(-0.9, 0.3, -0.4)], [Vector3(-0.04, 0.78, 0.0), Vector3(0.1, 1.0, 0.1)], [Vector3(0.16, 0.13, -0.16), Vector3(0.6, -0.6, -0.6)]]
	for i in punti.size():
		_spuntone(sch, "S%d" % i, punti[i][0], punti[i][1], 0.32 if i == 0 else 0.2 + (i % 4) * 0.08, 0.038, CROMO if i % 3 else FERRO)
	_rottami(_nodo(tes, "Rottami", Vector3(0, 0.5, 0)), Vector3.ZERO, 0.24, 4)
