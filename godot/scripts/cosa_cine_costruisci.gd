extends SceneTree
## crea scenes/cosa/cutscene.tscn (rilanciarlo cancella i ritocchi fatti in Godot: senza "-- --forza" non sovrascrive):
##   Godot --headless --path godot --script res://scripts/cosa_cine_costruisci.gd -- --forza
## LA COSA SI ANNUNCIA (vedi cosa_cine.gd): la tana fra le radici, Kilgore entra, il fango ribolle, un tentacolo
## spezza una radice, altri escono dalle radici verso Kilgore; grida dal fondo nel lampo rosa. Lei non si vede mai.
## Coordinate come nel foglio delle fasi (cosa_fasi.gd): tana di raggio ~13 attorno all'origine, la frattura a nord-ovest.
## Ogni inquadratura e' uno stacco netto, bassa e con l'orizzonte storto (rollio).

const SCENA := "res://scenes/cosa/cutscene.tscn"
const DURATA := 15.0
const SCALA := 2.0
const EROE := Vector3(1.0, 0, 5.5)
const EROE_DA := Vector3(2.2, 0, 10.0)
const FANGO := Vector3(0.5, 0, 1.0)       # dove escono le braccia
const RADICI := Vector3(-11.0, -0.8, -11.0)       # dove sporge la testa
const SFONDA := Vector3(-8.6, -0.4, -8.6)       # dove grida

const SCHIOCCO := 9.8                         # la radice si spezza
const PRESA := 8.8                            # la mano stringe la radice
const RAD_A := Vector3(-2.1, 0, -0.5)         # la radice bassa sopra il fango: i due attacchi a terra
const RAD_B := Vector3(3.3, 0, 0.1)
const RAD_ALTA := 1.0                         # quanto si alza a meta'
# camere della mano: scatto 4 (occhio, mira, occhio finale, mira finale), poi scatto 5
const MANO_CAM := [Vector3(-2.6, 0.9, 3.6), Vector3(0.5, 0.7, 0.4), Vector3(-2.1, 0.85, 3.0), Vector3(0.5, 0.95, 0.3),
		Vector3(3.0, 1.0, 3.6), Vector3(0.2, 1.3, 0.2), Vector3(2.7, 1.0, 3.2), Vector3(0.1, 1.5, 0.2)]

var radice: Node3D
var anim := Animation.new()
var chiavi := {}
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	_run.call_deferred()


func _metti(n: Node, padre: Node, nome: String) -> Node:
	n.name = nome
	padre.add_child(n, true)
	n.owner = radice
	return n


func _k(nodo: Node, prop: String, t: float, v: Variant) -> void:
	var path := "%s:%s" % [radice.get_path_to(nodo), prop]
	if not chiavi.has(path):
		chiavi[path] = []
	(chiavi[path] as Array).append([t, v])


func _verso(da: Vector3, a: Vector3) -> float:
	return atan2(a.x - da.x, a.z - da.z)


## la mesh del costruttore con le normali di faccia: nel gioco le calcola lo shader, qui la luce ne ha bisogno
func _liscia(b: W3DBuilder) -> ArrayMesh:
	var m := b.mesh()
	if m.get_surface_count() == 0:
		return m
	var st := SurfaceTool.new()
	st.create_from(m, 0)
	st.generate_normals()
	return st.commit()


func _mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.metallic_specular = 0.0      # niente riflessi: sul fango e sulla carne scura sembravano metallo
	return m


## un argine basso di zolle ai piedi delle radici: la tana e' chiusa fino a terra
func _argine(b: W3DBuilder) -> void:
	var r2 := RandomNumberGenerator.new()
	r2.seed = 12
	for i in 64:
		var a := TAU * (float(i) + r2.randf_range(-0.3, 0.3)) / 64.0
		var p := Vector3(cos(a), 0.0, sin(a)) * r2.randf_range(12.4, 13.6)
		b.palla(p, Vector3(r2.randf_range(0.9, 1.6), r2.randf_range(0.4, 0.9), r2.randf_range(0.9, 1.5)), Color(0.08, 0.065, 0.045), 6, 3)


## un tentacolo esce dal fango, si avvolge attorno alla radice bassa e la piega attorno ai due attacchi finche' si spezza;
## poi tutto fermo. La radice e' due meta' che girano sulla linea fra gli attacchi (restano unite finche' non si
## spezza); il tentacolo stringe la meta' A.
func _mano_e_radice() -> void:
	var x := (RAD_B - RAD_A).normalized()
	var z := x.cross(Vector3.UP).normalized()      # verso Kilgore (sud)
	var y := z.cross(x).normalized()
	var perno := Transform3D(Basis(x, y, z), RAD_A)
	var lun := RAD_A.distance_to(RAD_B)
	var m0 := Vector3(lun * 0.5, RAD_ALTA, 0)
	var legno := Color(0.2, 0.11, 0.05)
	var vivo := Color(0.55, 0.4, 0.2)      # il legno chiaro sul taglio
	var meta := {}
	for lato in ["A", "B"]:
		var base := Node3D.new()
		_metti(base, radice, "Radice" + lato)
		base.transform = perno
		var piega := Node3D.new()
		_metti(piega, base, "Piega")
		var b := W3DBuilder.new()
		var pts: Array
		if lato == "A":
			pts = [Vector3(-0.4, -0.7, 0.05), Vector3(0.0, 0.0, 0.0), Vector3(lun * 0.22, RAD_ALTA * 0.78, 0.08), m0]
		else:
			pts = [m0, Vector3(lun * 0.78, RAD_ALTA * 0.72, -0.08), Vector3(lun, 0.0, 0.0), Vector3(lun + 0.4, -0.7, -0.05)]
		b.tubo(pts, [0.42, 0.4, 0.33, 0.3] if lato == "A" else [0.3, 0.33, 0.4, 0.42], 7, legno, 0.14)
		var mi := MeshInstance3D.new()
		mi.mesh = _liscia(b)
		mi.material_override = _mat()
		_metti(mi, piega, "Legno")
		var sb := W3DBuilder.new()      # le schegge del taglio: compaiono quando si spezza
		var verso := Vector3(1, 0, 0) if lato == "A" else Vector3(-1, 0, 0)
		for k in 5:
			var off := Vector3(0, rng.randf_range(-0.2, 0.2), rng.randf_range(-0.2, 0.2))
			sb.shard(m0 + off - verso * 0.1, m0 + off + verso * rng.randf_range(0.25, 0.55) + Vector3(0, rng.randf_range(-0.1, 0.15), 0), rng.randf_range(0.08, 0.14), 0.02, vivo)
		var sch := MeshInstance3D.new()
		sch.mesh = _liscia(sb)
		sch.material_override = _mat()
		_metti(sch, piega, "Schegge")
		_k(sch, "visible", 0.0, false)
		_k(sch, "visible", SCHIOCCO, true)
		meta[lato] = piega

	# la piega: lenta, a strattoni piccoli; poi lo schiocco. A resta in mano, B frusta indietro e si ferma
	# [t, verso la mano (giro sulla linea degli attacchi), alzata (la meta' spezzata si solleva sul suo attacco)]
	var piega_a: Array = [[0.0, 0.0, 0.0], [PRESA, 0.0, 0.0]]
	var caso := RandomNumberGenerator.new()
	caso.seed = 3
	var t := PRESA + 0.12
	while t < SCHIOCCO - 0.05:
		var f := (t - PRESA) / (SCHIOCCO - PRESA)
		piega_a.append([t, 0.5 * f * f * (3.0 - 2.0 * f) + caso.randf_range(-0.018, 0.018), 0.0])
		t += 0.12
	piega_a.append([SCHIOCCO, 0.5, 0.0])
	var dopo_a := [[SCHIOCCO + 0.1, 0.42, 0.45], [SCHIOCCO + 0.25, 0.38, 0.6], [SCHIOCCO + 0.4, 0.4, 0.57], [DURATA, 0.4, 0.57]]
	var dopo_b := [[SCHIOCCO + 0.08, -0.22, 0.0], [SCHIOCCO + 0.2, 0.1, 0.0], [SCHIOCCO + 0.32, -0.05, 0.0], [SCHIOCCO + 0.45, 0.0, 0.0], [DURATA, 0.0, 0.0]]
	for s: Array in piega_a + dopo_a:
		_k(meta["A"], "rotation", s[0], Vector3(float(s[1]), 0, float(s[2])))
	for s: Array in piega_a + dopo_b:
		_k(meta["B"], "rotation", s[0], Vector3(float(s[1]), 0, -float(s[2])))

	# il tentacolo: esce dal fango davanti alla radice, la cerca, ci si avvolge e stringe; tira finche' si spezza e
	# tiene in alto il pezzo strappato. Segue la meta' A: il punto dove la stringe gira con lei.
	var ten := CosaTentacolo.new()
	ten.lunghezza = 7.5
	ten.spessore = 0.3
	_metti(ten, radice, "TentacoloRadice")
	var base := perno * Vector3(lun * 0.36, -0.4, 1.5)
	ten.position = base
	var c_loc := Vector3(lun * 0.36, RAD_ALTA * 0.9, 0.04)      # dove stringe, sulla meta' A
	var a_loc := Vector3(1.0, 0.16, 0.0).normalized()
	var stringe := func(giro: float, alza: float) -> Array:
		var r := perno * Transform3D(Basis.from_euler(Vector3(giro, 0, alza)), Vector3.ZERO)
		return [r * c_loc - base, (r.basis * a_loc).normalized()]
	var c0: Array = stringe.call(0.0, 0.0)
	var cerca: Vector3 = c0[0]
	# [t, punta, uscita, arco, ondula]: prima di avvolgersi
	for s: Array in [[0.0, Vector3(0, 0.05, 0), Vector3(0, 0.3, 0), Vector3.ZERO, 0.1], [6.3, Vector3(0, 0.2, 0), Vector3(0, 0.4, 0), Vector3.ZERO, 0.1],
			[6.9, Vector3(0.25, 1.5, 0.15), Vector3(0, 0.9, 0.1), Vector3(0, 0.3, 0), 0.25], [7.5, Vector3(-0.5, 2.7, -0.2), Vector3(0, 1.2, 0.2), Vector3(0, 0.6, 0.3), 0.4],
			[8.0, cerca + Vector3(0.2, 1.0, 0.1), Vector3(0, 1.3, 0.1), Vector3(0, 0.9, 0.2), 0.3], [8.25, cerca + Vector3(0, 0.62, 0), Vector3(0, 1.2, 0), Vector3(0, 0.5, 0.2), 0.15]]:
		_k(ten, "punta", s[0], s[1])
		_k(ten, "uscita", s[0], s[2])
		_k(ten, "arco", s[0], s[3])
		_k(ten, "ondula", s[0], s[4])
	_k(ten, "visible", 0.0, false)
	_k(ten, "visible", 6.3, true)
	_k(ten, "giri", 0.0, 0.0)
	_k(ten, "giri", 8.25, 0.0)
	_k(ten, "giri", 8.4, 0.35)
	_k(ten, "giri", PRESA, 1.6)
	_k(ten, "giri", SCHIOCCO, 1.9)
	_k(ten, "raggio_giro", 0.0, 0.62)
	_k(ten, "raggio_giro", PRESA, 0.52)
	_k(ten, "raggio_giro", SCHIOCCO, 0.42)      # stringe mentre tira
	for s: Array in [[0.0, 0.0, 0.0], [8.25, 0.0, 0.0]] + piega_a + dopo_a:
		if float(s[0]) > 0.0 and float(s[0]) < 8.25:
			continue
		var c: Array = stringe.call(float(s[1]), float(s[2]))
		_k(ten, "avvolge", s[0], c[0])
		_k(ten, "asse", s[0], c[1])
	_k(ten, "uscita", SCHIOCCO, Vector3(0, 1.0, 0.5))
	_k(ten, "uscita", SCHIOCCO + 0.3, Vector3(0, 1.6, 0.3))
	_k(ten, "ondula", SCHIOCCO, 0.08)


## dopo lo schiocco: dalle radici i tentacoli STRISCIANO bassi nel fango, da piu' lati, a strappi. Poi tutto si ferma
## e uno solo si alza piano davanti al viso di Kilgore; un unico scatto. La Cosa non si vede.
func _tentacoli_verso_kilgore() -> void:
	var avanti := Vector3(-0.43, 0.0, -0.9).normalized()      # dove guarda Kilgore
	var fianco := Vector3(0.9, 0.0, -0.43).normalized()
	var viso := EROE + Vector3(0, 1.3, 0)
	# [base, dove si ferma la punta nel fango (rispetto a Kilgore), spessore]
	var basi := [
		[Vector3(-6.2, 0.15, -5.8), Vector3(-2.4, 0, -0.9), 0.46],
		[Vector3(-2.4, 0.2, -8.2), Vector3(-0.8, 0, -1.9), 0.5],      # questo si alza
		[Vector3(3.2, 0.15, -7.8), Vector3(0.9, 0, -2.2), 0.42],
		[Vector3(-8.2, 0.15, -1.8), Vector3(-1.9, 0, 0.7), 0.38],
		[Vector3(7.2, 0.15, -3.6), Vector3(2.1, 0, -0.4), 0.44]]
	for i in basi.size():
		var base: Vector3 = basi[i][0]
		var meta: Vector3 = EROE + (basi[i][1] as Vector3) - base
		meta.y = 0.0
		var dir := meta.normalized()
		var perp := dir.cross(Vector3.UP).normalized()
		var ten := CosaTentacolo.new()
		ten.lunghezza = meta.length() + 3.0
		ten.spessore = basi[i][2]
		ten.colore_base = Color(0.34, 0.06, 0.09)
		ten.colore_punta = Color(0.55, 0.18, 0.18)
		_metti(ten, radice, "Tentacolo%d" % i)
		ten.position = base
		var lato := (1.0 if i % 2 == 0 else -1.0) * rng.randf_range(1.6, 2.6)
		# [t, punta, uscita, arco, ondula]: avanza a strappi, con le anse che passano da un lato all'altro
		var chiavi_t: Array = []
		var tappe := [[0.0, 0.42], [10.4, 0.45], [10.8, 0.6], [11.05, 0.61], [11.45, 0.78], [11.7, 0.8], [12.15, 1.0]]
		for w in tappe.size():
			var t: float = tappe[w][0]
			if t > 0.0 and t < 12.15:
				t += 0.07 * i
			var f: float = tappe[w][1]
			var ansa := lato * (1.0 if w % 2 == 0 else -0.7)
			chiavi_t.append([t, meta * f + Vector3(0, 0.16, 0), meta * f * 0.33 + perp * ansa, -dir * meta.length() * f * 0.3 - perp * ansa * 0.8, 0.07])
		var ferma: Array = chiavi_t[-1]
		chiavi_t.append([12.35, ferma[1], ferma[2], ferma[3], 0.0])      # immobili
		if i == 1:
			var davanti := viso + avanti * 0.75 + Vector3(0, 0.05, 0) - base
			var sotto := -dir * 0.9 + Vector3(0, -1.5, 0)
			chiavi_t.append([12.55, meta + Vector3(0, 0.35, 0), meta * 0.33 + perp * lato, sotto * 0.4, 0.0])
			chiavi_t.append([13.05, davanti, meta * 0.45 + perp * lato * 0.5, sotto, 0.025])
			chiavi_t.append([13.22, davanti, meta * 0.45 + perp * lato * 0.5, sotto, 0.0])
			chiavi_t.append([13.34, davanti + avanti * 0.55, meta * 0.45 + perp * lato * 0.5, sotto + avanti * 0.8, 0.0])      # si carica
			var colpo := viso - avanti * 0.55 + fianco * 0.3 - base
			chiavi_t.append([13.46, colpo, meta * 0.5, Vector3(0, 1.3, 0) + avanti * 1.2, 0.0])
			chiavi_t.append([13.75, colpo + fianco * 0.1, meta * 0.5, Vector3(0, 1.3, 0) + avanti * 1.2, 0.03])
		else:
			chiavi_t.append([13.4, ferma[1], ferma[2], ferma[3], 0.0])
		chiavi_t.append([14.4, dir * 0.3, dir * 0.6, Vector3.ZERO, 0.1])
		for s: Array in chiavi_t:
			_k(ten, "punta", s[0], s[1])
			_k(ten, "uscita", s[0], s[2])
			_k(ten, "arco", s[0], s[3])
			_k(ten, "ondula", s[0], s[4])
		_k(ten, "visible", 0.0, false)
		_k(ten, "visible", 10.4, true)
		_k(ten, "visible", 14.45, false)
	var radente := OmniLight3D.new()      # luce rasente sul fango: si devono leggere le schiene che strisciano
	radente.light_color = Color(1.0, 0.34, 0.55)
	radente.omni_range = 14.0
	radente.shadow_enabled = true
	_metti(radente, radice, "Radente")
	radente.position = Vector3(-1.5, 2.6, 0.5)
	for s: Array in [[0.0, 0.0], [10.39, 0.0], [10.4, 5.0], [12.2, 4.0], [12.25, 1.2], [13.3, 1.2], [13.4, 1.6], [14.0, 0.0]]:
		_k(radente, "light_energy", s[0], s[1])


func _run() -> void:
	if FileAccess.file_exists(SCENA) and not OS.get_cmdline_user_args().has("--forza"):
		print("COSA CINE: la scena esiste gia' (forse ritoccata in Godot). Per rifarla: -- --forza")
		quit()
		return
	rng.seed = 7
	radice = Node3D.new()
	radice.name = "CosaCine"
	root.add_child(radice)
	radice.set_script(load("res://scripts/cosa_cine.gd"))
	radice.set_process(false)

	# ------------------------------------------------------------ buio, luna, frattura
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var tinte: Array = CosaBoss.LUCI_CIELO[CosaBoss.cielo]      # lo stesso cielo dello scontro: niente verde
	var cielo := ShaderMaterial.new()
	cielo.shader = load("res://shaders/cielo_conca.gdshader")
	cielo.set_shader_parameter("tipo", CosaBoss.cielo)
	cielo.set_shader_parameter("alto", tinte[6])
	cielo.set_shader_parameter("orizzonte", tinte[7])
	var sky := Sky.new()
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	sky.sky_material = cielo
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.32, 0.5)
	e.ambient_light_energy = 0.1
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	_metti(we, radice, "Cielo")
	var luna := DirectionalLight3D.new()
	luna.light_color = Color(1.0, 0.45, 0.62)      # la luce del cielo infetto, di controluce da dietro la tana
	luna.shadow_enabled = true
	_metti(luna, radice, "Luna")
	luna.rotation = Vector3(deg_to_rad(-26), deg_to_rad(165.0), 0)
	for s: Array in [[0.0, 0.2], [10.2, 0.2], [10.6, 0.08], [11.9, 0.08], [12.0, 0.15]]:      # poca luna: le cose si intuiscono
		_k(luna, "light_energy", s[0], s[1])
	var bagliore := OmniLight3D.new()      # il cuore dell infezione: spenta, poi pulsa, poi i lampi dell'urlo
	bagliore.light_color = Color(1.0, 0.3, 0.55)
	bagliore.omni_range = 16.0
	_metti(bagliore, radice, "Frattura")
	bagliore.position = Vector3(-6, 0.8, -9)
	for s: Array in [[0.0, 0.0], [10.3, 0.0], [10.8, 1.6], [11.2, 0.6], [11.6, 1.8], [12.6, 0.4], [12.9, 7.0], [13.1, 1.2], [13.35, 6.0], [13.6, 0.8], [13.9, 5.0], [14.0, 0.0]]:
		_k(bagliore, "light_energy", s[0], s[1])

	# ------------------------------------------------------------ la tana (come nel foglio delle fasi)
	var fango := MeshInstance3D.new()      # spesso: sotto si nasconde la Cosa
	var cm := CylinderMesh.new()
	cm.top_radius = 90.0
	cm.bottom_radius = 90.0
	cm.height = 12.0
	cm.radial_segments = 40
	fango.mesh = cm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.09, 0.1, 0.05)
	fm.roughness = 1.0
	fm.metallic_specular = 0.0
	fango.material_override = fm
	_metti(fango, radice, "Fango")
	fango.position = Vector3(0, -6.0, 0)
	var b := W3DBuilder.new()
	var legno := Color(0.2, 0.11, 0.05)
	for i in 50:
		var a := TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / 50.0
		var basse := sin(a + deg_to_rad(45.0)) > 0.3      # verso le camere le radici sono basse
		var R := rng.randf_range(11.5, 14.0)
		var h := rng.randf_range(1.0, 2.2) if basse else rng.randf_range(4.0, 8.5)
		var dentro := rng.randf_range(0.55, 0.75) if not basse else 0.85
		var a2 := a + rng.randf_range(-0.35, 0.35)
		var pts: Array = []
		var rr: Array = []
		var g := rng.randf_range(0.35, 0.85)
		for q in 7:
			var f := float(q) / 6.0
			var aa := lerpf(a, a2, f)
			var rad := R * lerpf(1.0, dentro, sin(f * PI) * 0.9 + f * 0.1)
			var y := h * sin(f * PI) + rng.randf_range(-0.3, 0.3)
			pts.append(Vector3(cos(aa) * rad + rng.randf_range(-0.3, 0.3), -0.7 if q == 0 or q == 6 else maxf(y, 0.0), sin(aa) * rad + rng.randf_range(-0.3, 0.3)))      # i piedi dentro il fango
			rr.append(g * lerpf(1.3, 0.5, f))
		b.tubo(pts, rr, 7, legno.lightened(rng.randf_range(0.0, 0.06)), 0.18)
	_argine(b)
	for i in 9:       # monconi spezzati
		var p := Vector3(rng.randf_range(-8, 2), 0, rng.randf_range(-7, -1))
		var top := p + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(0.8, 2.4), rng.randf_range(-0.6, 0.6))
		b.tubo([p, top], [0.45, 0.3], 6, legno)
		b.shard(top, top + Vector3(0.1, 0.6, 0.05), 0.25, 0.04, Color(0.3, 0.24, 0.17))
	for i in 6:       # i corpi presi dal cane
		var a := rng.randf_range(-PI * 0.95, -PI * 0.05)
		var p := Vector3(cos(a) * 11.0, rng.randf_range(0.5, 2.0), sin(a) * 9.0)
		b.palla(p, Vector3(0.55, 0.4, 0.45), Color(0.45, 0.41, 0.36))
		b.tubo([p, p + Vector3(rng.randf_range(-0.8, 0.8), 0.5, 0.6)], [0.13, 0.08], 5, Color(0.43, 0.4, 0.34))
	for k in 9:       # fango smosso dove esce la mano
		var a := rng.randf() * TAU
		b.palla(FANGO + Vector3(cos(a) * 1.4, 0.05, sin(a) * 1.4), Vector3(0.35, 0.12, 0.3), Color(0.08, 0.07, 0.05))
	var tana := MeshInstance3D.new()
	tana.mesh = _liscia(b)
	tana.material_override = _mat()
	_metti(tana, radice, "Tana")
	# le bolle: il fango ribolle prima che esca la mano; cupole a facce piatte, opache come il fango
	var bb := W3DBuilder.new()
	bb.palla(Vector3.ZERO, Vector3(0.26, 0.2, 0.26), Color(0.12, 0.12, 0.05), 6, 3)
	var bm := _liscia(bb)
	for i in 6:
		var bolla := MeshInstance3D.new()
		bolla.mesh = bm
		bolla.material_override = _mat()
		_metti(bolla, radice, "Bolla%d" % i)
		var a := rng.randf() * TAU
		bolla.position = FANGO + Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(0.2, 1.4)
		var t0 := 3.0 + float(i) * 0.45 + rng.randf_range(0.0, 0.3)
		for s: Array in [[0.0, 0.01], [t0, 0.01], [t0 + 0.5, rng.randf_range(0.8, 1.4)], [t0 + 0.6, 0.01]]:
			_k(bolla, "scale", s[0], Vector3.ONE * float(s[1]))
	_mano_e_radice()

	# ------------------------------------------------------------ Kilgore
	var kil := Node3D.new()
	_metti(kil, radice, "Kilgore")
	var fig: Node3D = (load("res://scenes/personaggi/eroe.tscn") as PackedScene).instantiate()
	_metti(fig, kil, "Fig")
	fig.scale = Vector3(1.0, Disegni.ALTEZZA, 1.0) * 1.4
	var alone := OmniLight3D.new()      # la luce attorno a Kilgore
	alone.light_color = Color(1.0, 0.82, 0.6)
	alone.light_energy = 1.3
	alone.omni_range = 6.5
	alone.shadow_enabled = true
	_metti(alone, kil, "Alone")
	alone.position = Vector3(0, 2.2, 0)
	_k(kil, "position", 0.0, EROE_DA)
	_k(kil, "position", 3.4, EROE)
	_k(kil, "rotation", 0.0, Vector3(0, _verso(EROE_DA, EROE), 0))
	_k(kil, "rotation", 3.4, Vector3(0, _verso(EROE_DA, EROE), 0))
	_k(kil, "rotation", 6.4, Vector3(0, _verso(EROE, FANGO), 0))
	_k(kil, "rotation", 10.3, Vector3(0, _verso(EROE, FANGO), 0))
	_k(kil, "rotation", 11.0, Vector3(0, _verso(EROE, Vector3(-5, 0, -7)), 0))
	_k(kil, "rotation", 13.0, Vector3(0, _verso(EROE, Vector3(-5, 0, -7)), 0))

	# ------------------------------------------------------------ la Cosa: non si vede, solo i suoi tentacoli
	_tentacoli_verso_kilgore()
	# Kilgore indietreggia quando gli arrivano addosso
	_k(kil, "position", 13.34, EROE)
	_k(kil, "position", 13.7, EROE + Vector3(0.43, 0, 0.9))

	# ------------------------------------------------------------ camera
	var rig := Node3D.new()
	_metti(rig, radice, "Rig")
	var cam := Camera3D.new()
	_metti(cam, rig, "Camera")
	cam.far = 120.0
	var scatti := [
		# [da, a, occhio, mira, fov, occhio finale, mira finale, fov finale, rollio, rollio finale, tremore]
		# 1 rasoterra alle spalle: Kilgore entra nella tana, le radici in alto, il fango davanti
		[0.0, 3.2, Vector3(3.6, 2.6, 11.6), Vector3(0.6, 0.6, 1.5), 44.0, Vector3(3.2, 2.3, 10.6), Vector3(0.6, 0.6, 1.0), 38.0, 8.0, 6.0, 0.0],
		# 2 dettaglio: il fango ribolle
		[3.2, 4.6, Vector3(2.6, 0.35, 4.2), Vector3(0.4, 0.0, 0.8), 30.0, Vector3(2.3, 0.32, 3.7), Vector3(0.4, 0.0, 0.8), 24.0, -7.0, -9.0, 0.006],
		# 3 Kilgore dal basso: la terra trema
		[4.6, 6.0, Vector3(1.9, 0.7, 3.6), Vector3(1.0, 1.25, 5.5), 30.0, Vector3(1.85, 0.7, 3.8), Vector3(1.0, 1.25, 5.5), 24.0, 11.0, 13.0, 0.02],
		# 4 una mano sola esce piano dal fango accanto alla radice bassa, e la afferra
		[6.0, 8.4, MANO_CAM[0], MANO_CAM[1], 36.0, MANO_CAM[2], MANO_CAM[3], 32.0, 9.0, 11.0, 0.006],
		# 5 da vicino: la piega, la spezza; poi tutto fermo
		[8.4, 10.4, MANO_CAM[4], MANO_CAM[5], 42.0, MANO_CAM[6], MANO_CAM[7], 40.0, -9.0, -10.0, 0.0],
		# 6 dall'alto davanti a Kilgore: strisciano verso di lui nel fango
		[10.4, 12.2, Vector3(2.2, 3.1, 6.6), Vector3(-0.9, 0.0, 0.2), 58.0, Vector3(1.9, 2.5, 6.2), Vector3(-0.8, 0.0, 1.2), 52.0, -7.0, -10.0, 0.0],
		# 7 di profilo, fermo: la punta si alza davanti al suo viso
		[12.2, 13.3, Vector3(3.2, 1.25, 4.0), Vector3(0.7, 1.15, 4.9), 34.0, Vector3(2.8, 1.3, 4.15), Vector3(0.75, 1.3, 4.95), 28.0, 4.0, 6.0, 0.0],
		# 8 il colpo
		[13.3, 14.0, Vector3(3.2, 1.2, 4.0), Vector3(0.9, 1.25, 5.2), 38.0, Vector3(3.4, 1.2, 3.9), Vector3(1.0, 1.2, 5.4), 42.0, -9.0, -13.0, 0.05],
	]
	var caso := RandomNumberGenerator.new()
	caso.seed = 1985
	for s: Array in scatti:
		var dur: float = s[1] - s[0]
		var passi := maxi(1, int(dur / 0.2)) if float(s[10]) > 0.0 else 1      # a mano: la camera trema un poco
		for i in passi + 1:
			var f := float(i) / float(passi)
			var tt: float = s[0] + dur * f if i < passi else s[1] - 0.01
			var p: Vector3 = (s[2] as Vector3).lerp(s[5], f)
			var mira: Vector3 = (s[3] as Vector3).lerp(s[6], f)
			var tr: float = s[10]
			if tr > 0.0 and i > 0 and i < passi:
				p += Vector3(caso.randf_range(-tr, tr), caso.randf_range(-tr, tr), caso.randf_range(-tr, tr))
				mira += Vector3(caso.randf_range(-tr, tr), caso.randf_range(-tr, tr), 0.0) * 3.0
			var bas := Transform3D(Basis.IDENTITY, p).looking_at(mira, Vector3.UP).basis
			bas = bas * Basis(Vector3(0, 0, 1), deg_to_rad(lerpf(float(s[8]), float(s[9]), f)))      # orizzonte storto
			_k(cam, "position", tt, p)
			_k(cam, "rotation", tt, bas.get_euler())
			_k(cam, "fov", tt, lerpf(float(s[4]), float(s[7]), f))
	cam.position = scatti[0][2]
	cam.look_at(scatti[0][3])

	# ------------------------------------------------------------ schermo: dal nero, e stacco nero alla fine
	var schermo := CanvasLayer.new()
	_metti(schermo, radice, "Schermo")
	var nero := ColorRect.new()
	nero.color = Color.BLACK
	_metti(nero, schermo, "NeroSchermo")
	nero.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	nero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s: Array in [[0.0, 1.0], [1.0, 0.0], [13.99, 0.0], [14.0, 1.0]]:
		_k(nero, "modulate:a", s[0], s[1])

	# ------------------------------------------------------------ tracce
	anim.length = DURATA
	for path: String in chiavi:
		var tr := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(tr, NodePath(path))
		var discreta := path.ends_with(":visible")
		anim.value_track_set_update_mode(tr, Animation.UPDATE_DISCRETE if discreta else Animation.UPDATE_CONTINUOUS)
		for k: Array in chiavi[path]:
			anim.track_insert_key(tr, k[0], k[1])
	var met := anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(met, NodePath("."))
	anim.track_insert_key(met, 4.7, {"method": &"suono", "args": ["rumble"]})
	anim.track_insert_key(met, 4.8, {"method": &"scossa", "args": [3.0]})
	anim.track_insert_key(met, SCHIOCCO, {"method": &"suono", "args": ["rottura_legno"]})
	anim.track_insert_key(met, SCHIOCCO, {"method": &"scossa", "args": [4.0]})
	anim.track_insert_key(met, 12.9, {"method": &"suono", "args": ["roar"]})
	anim.track_insert_key(met, 12.9, {"method": &"scossa", "args": [10.0]})
	var mk := anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(mk, NodePath("Kilgore/Fig/Mosse"))
	anim.track_insert_key(mk, 0.0, {"method": &"play", "args": [&"cammina"]})
	anim.track_insert_key(mk, 3.4, {"method": &"play", "args": [&"fermo"]})

	var lib := AnimationLibrary.new()
	lib.add_animation("entrata", anim)
	var regia := AnimationPlayer.new()
	_metti(regia, radice, "Regia")
	regia.add_animation_library("", lib)

	var ps := PackedScene.new()
	ps.pack(radice)
	print("COSA CINE ", ResourceSaver.save(ps, SCENA))
	quit()
