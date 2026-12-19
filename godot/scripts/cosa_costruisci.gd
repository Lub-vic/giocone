extends SceneTree
## Costruisce scenes/cosa/cosa.tscn: la Cosa a pezzi netti (cosa_pezzi.gd) con lo scheletro e le mosse.
## Le pose chiave sono scritte qui UNA volta sola: dopo si cambiano nell'editor (AnimationPlayer "Mosse", ossa di "Scheletro").
## Le zampe restano piantate dove sono con un calcolo a due ossa fatto qui, nelle chiavi: in gioco non c'e' IK.
## Non sovrascrive una scena che esiste gia': per rifarla da capo  -- --forza
## Uso: godot --path godot --script res://scripts/cosa_costruisci.gd [-- --forza]

const SCENA := "res://scenes/cosa/cosa.tscn"
const MESH := "res://assets/boss/cosa_pezzi.res"

var nomi: Array = []
var genitore: Array = []
var perno: Array = []
var ix := {}


func _initialize() -> void:
	var s := CosaPezzi.crea()
	for o in s.ossa:
		nomi.append(o[0])
		genitore.append(o[1])
		perno.append(o[2])
	ix = s.ix
	var arg := OS.get_cmdline_user_args()
	var i_agg := arg.find("--aggiungi")
	if i_agg >= 0 and i_agg + 1 < arg.size():
		aggiungi(arg[i_agg + 1])
		quit()
		return
	if FileAccess.file_exists(SCENA) and not arg.has("--forza"):
		print("COSA: la scena esiste gia' e forse l'hai cambiata nell'editor; non la tocco (-- --forza per rifarla, -- --aggiungi <mossa> per una mossa sola)")
		quit()
		return
	var mesh := s.st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, mat)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/boss"))
	ResourceSaver.save(mesh, MESH)
	mesh = load(MESH)

	var root := Node3D.new()
	root.name = "Cosa"
	var sk := Skeleton3D.new()
	sk.name = "Scheletro"
	root.add_child(sk)
	sk.owner = root
	for i in nomi.size():
		sk.add_bone(nomi[i])
	for i in nomi.size():
		if genitore[i] >= 0:
			sk.set_bone_parent(i, genitore[i])
		sk.set_bone_rest(i, Transform3D(Basis(), rl(i)))
		sk.set_bone_pose_position(i, rl(i))
	var mi := MeshInstance3D.new()
	mi.name = "Carne"
	sk.add_child(mi)
	mi.owner = root
	mi.mesh = mesh
	mi.skeleton = NodePath("..")
	mi.skin = sk.create_skin_from_rest_transforms()

	var ap := AnimationPlayer.new()
	ap.name = "Mosse"
	root.add_child(ap)
	ap.owner = root
	var lib := AnimationLibrary.new()
	lib.add_animation("riposo", animazione([[0.0, nuova()]], 0.1))
	lib.add_animation("attesa", mossa("attesa"))
	for nome in ["corona", "morso", "frusta", "urlo", "impennata", "cammina", "morte"]:
		lib.add_animation(nome, mossa(nome))
	ap.add_animation_library("", lib)
	ap.autoplay = "attesa"
	root.set_meta("velocita_passo", PASSO / (APPOGGIO * CICLO))

	var ps := PackedScene.new()
	ps.pack(root)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/cosa"))
	var err := ResourceSaver.save(ps, SCENA)
	print("COSA: ossa ", nomi.size(), ", triangoli ", mesh.surface_get_array_len(0) / 3, ", salvata ", SCENA, " err=", err)
	root.free()
	quit()


func rl(i: int) -> Vector3:
	return (perno[i] as Vector3) - (perno[genitore[i]] as Vector3 if genitore[i] >= 0 else Vector3.ZERO)


# ------------------------------------------------------------------ pose
## posa: r = rotazioni locali delle ossa, p = spostamenti dal riposo
func nuova() -> Dictionary:
	return {"r": {}, "p": {}}


func rot(p: Dictionary, nome: String, gradi: Vector3) -> void:
	p.r[ix[nome]] = Quaternion.from_euler(gradi * PI / 180.0)


func sposta(p: Dictionary, nome: String, v: Vector3) -> void:
	p.p[ix[nome]] = v


func globali(p: Dictionary) -> Array:
	var g: Array = []
	for i in nomi.size():
		var t := Transform3D(Basis(p.r.get(i, Quaternion.IDENTITY)), rl(i) + p.p.get(i, Vector3.ZERO))
		g.append(t if genitore[i] < 0 else (g[genitore[i]] as Transform3D) * t)
	return g


func dove(p: Dictionary, nome: String) -> Vector3:
	return (globali(p)[ix[nome]] as Transform3D).origin


## due ossa: la punta (fine) va su meta, il gomito piega dalla parte di polo (se manca: come a riposo, piu' piega)
func due_ossa(p: Dictionary, n1: String, n2: String, n3: String, meta: Vector3, piega := Vector3.ZERO) -> void:
	var b1: int = ix[n1]
	var b2: int = ix[n2]
	p.r.erase(b1)
	p.r.erase(b2)
	var g := globali(p)
	var gp: Transform3D = g[genitore[b1]]
	var R: Vector3 = (g[b1] as Transform3D).origin
	var u1: Vector3 = (perno[b2] as Vector3) - perno[b1]
	var u2: Vector3 = (perno[ix[n3]] as Vector3) - perno[b2]
	var L1 := u1.length()
	var L2 := u2.length()
	var dv := meta - R
	var d := clampf(dv.length(), absf(L1 - L2) + 0.02, L1 + L2 - 0.02)
	var ax := dv.normalized()
	var a := (L1 * L1 - L2 * L2 + d * d) / (2.0 * d)
	var hh := sqrt(maxf(L1 * L1 - a * a, 0.0))
	var polo := gp * ((perno[b2] as Vector3) - (perno[genitore[b1]] as Vector3)) + piega
	var pd := polo - R
	pd = (pd - ax * pd.dot(ax)).normalized()
	var E := R + ax * a + pd * hh
	var T := R + ax * d
	var G1 := Basis(Quaternion((gp.basis * u1).normalized(), (E - R).normalized())) * gp.basis
	var G2 := Basis(Quaternion((G1 * u2).normalized(), (T - E).normalized())) * G1
	p.r[b1] = (gp.basis.inverse() * G1).get_rotation_quaternion()
	p.r[b2] = (G1.inverse() * G2).get_rotation_quaternion()


## l'osso tiene nel mondo l'orientamento dato (piedi e mani piatti a terra)
func orienta(p: Dictionary, nome: String, b := Basis()) -> void:
	var i: int = ix[nome]
	p.r.erase(i)
	var gp: Transform3D = globali(p)[genitore[i]]
	p.r[i] = (gp.basis.inverse() * b).get_rotation_quaternion()


## le quattro zampe ferme a terra; mete puo' spostarle: "s"/"d" le mani davanti, "cane" e "morto" i piedi dietro
## (inclina: quanto il piede si piega mentre e' in aria, in radianti)
func pianta(p: Dictionary, mete := {}, inclina := {}) -> void:
	p["mete"] = mete
	p["inclina"] = inclina
	for lato in ["s", "d"]:
		var m: String = "mano_zampa_" + lato
		due_ossa(p, "zampa_" + lato, "stinco_" + lato, m, mete.get(lato, perno[ix[m]]), Vector3(0, 0, 0.6))
		orienta(p, m, Basis(Vector3.RIGHT, inclina.get(lato, 0.0)))
	due_ossa(p, "coscia", "garretto", "piede", mete.get("cane", perno[ix["piede"]]), Vector3(0, 0, 0.5))
	orienta(p, "piede", Basis(Vector3.RIGHT, inclina.get("cane", 0.0)))
	due_ossa(p, "gamba_morto", "stinco_morto", "piede_morto", mete.get("morto", perno[ix["piede_morto"]]), Vector3(0, 0, -0.5))
	orienta(p, "piede_morto", Basis(Vector3.RIGHT, inclina.get("morto", 0.0)))
	# la coda: la mano in fondo non deve entrare nel suolo
	var y0: float = (perno[ix["mano_coda"]] as Vector3).y
	var base: Quaternion = p.r.get(ix["coda_0"], Quaternion.IDENTITY)
	for k in 25:
		if dove(p, "mano_coda").y >= y0 - 0.03:
			break
		p.r[ix["coda_0"]] = base * Quaternion.from_euler(Vector3(deg_to_rad(4.0 * (k + 1)), 0, 0))
	# il muso e la mandibola mai dentro il suolo: se serve il collo si rialza
	var hb := Basis.from_euler(Vector3(0.55, 0.3, 0.4))
	var jb := hb * Basis(Vector3.RIGHT, 0.85) * Basis(Vector3.FORWARD, 0.25)
	var muso := CosaPezzi.HC + hb * Vector3(0, -0.12, 1.0)
	var jo := CosaPezzi.HC + hb * Vector3(0, -0.22, 0.0)
	var punta_m := jo + jb * Vector3(0, 0.02, 0.9)
	var bc: Quaternion = p.r.get(ix["collo"], Quaternion.IDENTITY)
	for k in 20:
		var g := globali(p)
		var y1 := ((g[ix["testa"]] as Transform3D) * (muso - (perno[ix["testa"]] as Vector3))).y
		var y2 := ((g[ix["mandibola"]] as Transform3D) * (punta_m - (perno[ix["mandibola"]] as Vector3))).y
		if minf(y1, y2) >= 0.3:
			break
		p.r[ix["collo"]] = bc * Quaternion.from_euler(Vector3(deg_to_rad(-3.0 * (k + 1)), 0, 0))


func braccio(i: int) -> Array:
	return ["braccio_%d" % i, "avambraccio_%d" % i, "mano_%d" % i]


## direzione orizzontale "in fuori" di un braccio della corona
func fuori(i: int) -> Vector3:
	var m: Vector3 = perno[ix["mano_%d" % i]]
	return Vector3(m.x, 0, m.z - 0.2).normalized()


func lunghezza(i: int) -> float:
	var b := braccio(i)
	return ((perno[ix[b[1]]] as Vector3) - perno[ix[b[0]]]).length() + ((perno[ix[b[2]]] as Vector3) - perno[ix[b[1]]]).length()


## ogni braccio e' di un corpo diverso (assimilato): [quanto si muove rispetto agli altri, quanto devia di lato (rad),
## quanto si alza rispetto agli altri]. Cosi' nessun movimento e' uguale per tutte e sei.
const BRACCIA_VAR := [[1.0, 0.0, 1.0], [0.68, 0.38, 0.72], [0.9, -0.3, 0.93], [0.55, 0.55, 0.58], [1.1, -0.45, 1.05], [0.78, 0.2, 0.8]]


## la rotazione di un braccio, con la sua ampiezza e la sua deviazione
func rot_b(p: Dictionary, fmt: String, i: int, gradi: Vector3) -> void:
	var v: Array = BRACCIA_VAR[i]
	rot(p, fmt % i, gradi * float(v[0]) + Vector3(0, rad_to_deg(float(v[1])) * 0.25, 0))


## braccia alzate a corona, aperte in fuori come una gabbia, i gomiti in fuori e indietro; ognuna a un'altezza e
## un'apertura sua, girata un poco di lato (non tutte dritte in verticale)
func braccia_su(p: Dictionary, quanto := 0.9, largo := 0.35) -> void:
	for i in 6:
		var v: Array = BRACCIA_VAR[i]
		var b := braccio(i)
		var R := dove(p, b[0])
		var L := lunghezza(i)
		var fu := fuori(i).rotated(Vector3.UP, float(v[1]))
		var alto := quanto * float(v[2])
		var aperto := largo * (1.0 + (1.0 - float(v[2])) * 1.4)
		due_ossa(p, b[0], b[1], b[2], R + fu * L * aperto + Vector3(0, L * alto, -0.2 + float(v[1]) * 0.4), fu * 1.5 + Vector3(0, -0.3 - float(v[1]), -0.6))


## braccia abbattute: le mani a terra in cerchio attorno al corpo, i gomiti alti come zampe di ragno; ognuna a una
## distanza e a un'altezza sua
func braccia_giu(p: Dictionary, lontano := 1.0) -> void:
	for i in 6:
		var v: Array = BRACCIA_VAR[i]
		var b := braccio(i)
		var R := dove(p, b[0])
		var fu := fuori(i).rotated(Vector3.UP, float(v[1]) * 0.6)
		due_ossa(p, b[0], b[1], b[2], Vector3(R.x, 0.45 + (1.0 - float(v[2])) * 0.5, R.z) + fu * lontano * (0.8 + 0.25 * float(v[0])), fu * 1.2 + Vector3(0, 1.5, 0))


## tutti i tentacoli: gy li gira attorno alla verticale, gx li alza (negativo) o li sbatte giu' (positivo); ognuno con
## un'ampiezza sua (fra 0,65 e 1,2), cosi' non si muovono come un pettine
func tentacoli(p: Dictionary, gy: float, gx := 0.0) -> void:
	var ti := 0
	while ix.has("tent_%d_0" % ti):
		var k := 0.65 + 0.55 * fposmod(float(ti) * 0.618, 1.0)
		for j in 3:
			rot(p, "tent_%d_%d" % [ti, j], Vector3(gx * (j + 1) * 0.5 * k, gy * (1.0 + j * 0.3) * k, 0))
		ti += 1


func mete_avanti(dz: float) -> Dictionary:
	var m := {}
	for lato in ["s", "d"]:
		m[lato] = (perno[ix["mano_zampa_" + lato]] as Vector3) + Vector3(0, 0, dz)
	return m


func respiro() -> Dictionary:
	var p := nuova()
	sposta(p, "corpo", Vector3(0, -0.06, 0))
	rot(p, "corpo", Vector3(2, 0, 0))
	rot(p, "collo", Vector3(4, 3, 0))
	rot(p, "testa", Vector3(0, -6, 5))
	rot(p, "mandibola", Vector3(6, 0, 0))
	rot(p, "testa2", Vector3(0, 6, -4))
	for i in 6:
		rot_b(p, "braccio_%d", i, Vector3(5 if i % 2 else -5, 0, 4 if i % 3 else -4))
		rot_b(p, "avambraccio_%d", i, Vector3(-6 if i % 2 else 6, 0, 0))
	tentacoli(p, 10.0)
	pianta(p)
	return p


# Le pose degli attacchi sono volutamente estreme: prima si fa grande (si alza, si apre), poi crolla col peso.

func corona_carica() -> Dictionary:
	# si alza sui fianchi, le sei braccia tese al cielo e aperte, i tentacoli sollevati, la bocca spalancata
	var p := nuova()
	sposta(p, "corpo", Vector3(0, 0.35, -0.3))
	rot(p, "corpo", Vector3(-22, 0, 0))
	rot(p, "collo", Vector3(-25, 0, 0))
	rot(p, "testa", Vector3(-22, 0, 0))
	rot(p, "mandibola", Vector3(40, 0, 0))
	rot(p, "testa2", Vector3(0, 0, 25))
	p.r[ix["testa2_mascella"]] = Quaternion(_asse_faccia(), 0.5)
	tentacoli(p, 20.0, -28.0)
	pianta(p)
	braccia_su(p, 1.0, 0.5)
	return p


func corona_colpo() -> Dictionary:
	# crolla avanti con tutto il peso, le mani piantate lontano tutto attorno
	var p := nuova()
	sposta(p, "corpo", Vector3(0, -0.3, 0.25))
	rot(p, "corpo", Vector3(10, 3, -2))
	rot(p, "collo", Vector3(22, 0, 0))
	rot(p, "testa", Vector3(10, 0, 0))
	rot(p, "mandibola", Vector3(38, 0, 0))
	rot(p, "testa2", Vector3(0, 0, -15))
	tentacoli(p, -15.0, 22.0)
	pianta(p)
	braccia_giu(p, 1.35)
	return p


func morso_carica() -> Dictionary:
	# si ritira indietro e in alto come un serpente, il collo arcuato, la mandibola slogata aperta al massimo
	var p := nuova()
	sposta(p, "corpo", Vector3(0, 0.25, -0.7))
	rot(p, "corpo", Vector3(-14, -6, 0))
	rot(p, "collo", Vector3(-42, 0, 0))
	rot(p, "collo2", Vector3(-26, 0, 0))
	rot(p, "testa", Vector3(-22, 0, 0))
	rot(p, "mandibola", Vector3(48, 0, 0))
	for i in 6:
		rot_b(p, "braccio_%d", i, Vector3(-22, 0, 0))
		rot_b(p, "avambraccio_%d", i, Vector3(-15, 0, 0))
	tentacoli(p, 0.0, -22.0)
	pianta(p)
	return p


func morso_colpo() -> Dictionary:
	# si lancia avanti di tutto il corpo con un passo delle mani, il collo teso, la mandibola che si chiude di scatto
	var p := nuova()
	sposta(p, "corpo", Vector3(0, -0.4, 1.1))
	rot(p, "corpo", Vector3(14, 4, 0))
	rot(p, "collo", Vector3(12, 0, 0))
	rot(p, "collo2", Vector3(22, 0, 0))
	rot(p, "testa", Vector3(-14, 0, 0))
	rot(p, "mandibola", Vector3(-22, 0, 0))
	for i in 6:
		rot_b(p, "braccio_%d", i, Vector3(24, 0, 0))
		rot_b(p, "avambraccio_%d", i, Vector3(20, 0, 0))
	tentacoli(p, 0.0, 15.0)
	pianta(p, mete_avanti(0.8))
	return p


func frusta_carica() -> Dictionary:
	# si torce tutto da una parte, tentacoli e braccia caricati alti dietro
	# la torsione si divide lungo la schiena (corpo, collo, collo2, testa): nessun osso gira da solo di molto
	var p := nuova()
	sposta(p, "corpo", Vector3(-0.12, -0.12, -0.05))
	rot(p, "corpo", Vector3(-4, -18, 4))
	rot(p, "collo", Vector3(-6, -14, 0))
	rot(p, "collo2", Vector3(0, -12, 0))
	rot(p, "testa", Vector3(0, -10, 8))
	rot(p, "mandibola", Vector3(26, 0, 0))
	for i in 6:
		rot_b(p, "braccio_%d", i, Vector3(-10, -24, 0))
		rot_b(p, "avambraccio_%d", i, Vector3(0, -16, 0))
	tentacoli(p, 48.0, -18.0)
	pianta(p)
	return p


func frusta_colpo() -> Dictionary:
	# si svita dall'altra parte: tentacoli e braccia spazzano tutto attorno, bassi
	var p := nuova()
	sposta(p, "corpo", Vector3(0.15, -0.22, 0.05))
	rot(p, "corpo", Vector3(5, 20, -4))
	rot(p, "collo", Vector3(8, 16, 0))
	rot(p, "collo2", Vector3(0, 13, 0))
	rot(p, "testa", Vector3(0, 12, -8))
	rot(p, "mandibola", Vector3(18, 0, 0))
	for i in 6:
		rot_b(p, "braccio_%d", i, Vector3(16, 28, 0))
		rot_b(p, "avambraccio_%d", i, Vector3(10, 20, 0))
	tentacoli(p, -62.0, 14.0)
	pianta(p)
	return p


func urlo_carica() -> Dictionary:
	# si chiude su se' stessa: braccia strette attorno, la testa del cane nascosta, la testa sulla spalla ritirata
	var p := nuova()
	sposta(p, "corpo", Vector3(0, -0.3, 0))
	rot(p, "corpo", Vector3(10, 15, -10))
	rot(p, "testa2", Vector3(0, 40, 25))
	rot(p, "collo", Vector3(22, -15, 0))
	rot(p, "testa", Vector3(15, 0, 0))
	for i in 6:
		rot_b(p, "braccio_%d", i, Vector3(28, 0, 0))
		rot_b(p, "avambraccio_%d", i, Vector3(48, 0, 0))
	tentacoli(p, -10.0, 25.0)
	pianta(p)
	return p


func urlo_colpo() -> Dictionary:
	# si spalanca tutta: si alza, le braccia aperte come un fiore, la testa del cane gettata indietro,
	# la testa d'uomo sulla spalla spinta fuori con la bocca aperta oltre il possibile
	var p := nuova()
	sposta(p, "corpo", Vector3(0, 0.3, 0))
	rot(p, "corpo", Vector3(-12, -12, 12))
	rot(p, "testa2", Vector3(0, -35, -25))
	p.r[ix["testa2_mascella"]] = Quaternion(_asse_faccia(), 0.95)
	rot(p, "collo", Vector3(-22, 15, 0))
	rot(p, "testa", Vector3(-15, 0, 0))
	rot(p, "mandibola", Vector3(45, 0, 0))
	tentacoli(p, 25.0, -35.0)
	pianta(p)
	braccia_su(p, 0.45, 0.85)
	return p


## l'asse attorno a cui si apre la bocca della testa sulla spalla (il "lato" della sua faccia)
func _asse_faccia() -> Vector3:
	var zf := Vector3(1.0, -0.15, 0.55).normalized()
	var su := Vector3(0.15, -1.0, 0.0)
	var yf := (su - zf * zf.dot(su)).normalized()
	return yf.cross(zf).normalized()


func impennata_carica() -> Dictionary:
	# si drizza sulle zampe dietro, altissima, zampe davanti piegate in aria, braccia al cielo, ruggisce
	var p := nuova()
	sposta(p, "corpo", Vector3(0, 0.22, -0.2))
	rot(p, "corpo", Vector3(-34, 4, -3))      # sulle anche, un poco di traverso
	rot(p, "collo", Vector3(-14, -6, 0))
	rot(p, "collo2", Vector3(-8, 0, 0))
	rot(p, "testa", Vector3(-12, 8, 6))
	rot(p, "mandibola", Vector3(45, 0, 0))
	p.r[ix["testa2_mascella"]] = Quaternion(_asse_faccia(), 0.6)
	tentacoli(p, 15.0, -25.0)
	pianta(p)
	for lato in ["s", "d"]:          # le zampe davanti si staccano da terra, piegate
		var s := -1.0 if lato == "s" else 1.0
		rot(p, "zampa_" + lato, Vector3(-42, 0, s * 12))
		rot(p, "stinco_" + lato, Vector3(75, 0, 0))
		rot(p, "mano_zampa_" + lato, Vector3(40, 0, 0))
	braccia_su(p, 1.0, 0.45)
	return p


func impennata_colpo() -> Dictionary:
	# ricade di peso molto piu' avanti: zampe davanti piantate lontano, braccia abbattute, la testa giu' a ruggire
	var p := nuova()
	sposta(p, "corpo", Vector3(0, -0.28, 0.55))      # ricade di peso ma resta sulle zampe: non si schiaccia a terra
	rot(p, "corpo", Vector3(10, -3, 2))
	rot(p, "collo", Vector3(16, 4, 0))
	rot(p, "collo2", Vector3(6, 0, 0))
	rot(p, "testa", Vector3(4, -5, 0))
	rot(p, "mandibola", Vector3(42, 0, 0))
	tentacoli(p, -15.0, 22.0)
	pianta(p, mete_avanti(0.95))
	braccia_giu(p, 1.3)
	return p


## l'impennata (rifatta il 16 dic): si raccoglie, esplode in alto quasi verticale artigliando l'aria con le zampe
## davanti a turno, poi si schianta in avanti a zampe larghe, rimbalza e si rialza a fatica. Le zampe davanti si
## muovono con le METE (pianta le ricalcola a ogni fotogramma: ruotare le ossa non serve).
func _zampe_in(s_off: Vector3, d_off: Vector3, inclina: float) -> Array:
	return [{"s": _rest_meta("s") + s_off, "d": _rest_meta("d") + d_off}, {"s": inclina, "d": inclina}]


func _posa_impennata(corpo_p: Vector3, corpo_r: Vector3, collo: float, testa_g: Vector3, bocca: float, zampe_m: Array, braccia: float) -> Dictionary:
	var p := nuova()
	sposta(p, "corpo", corpo_p)
	rot(p, "corpo", corpo_r)
	rot(p, "collo", Vector3(collo, corpo_r.y * -0.4, 0))
	rot(p, "collo2", Vector3(collo * 0.6, 0, 0))
	rot(p, "testa", testa_g)
	rot(p, "mandibola", Vector3(bocca, 0, 0))
	tentacoli(p, braccia * 30.0, -braccia * 35.0)
	pianta(p, zampe_m[0], zampe_m[1])
	if braccia > 0.0:
		braccia_su(p, braccia, 0.6)
	elif braccia < 0.0:
		braccia_giu(p, -braccia)
	return p


func impennata() -> Animation:
	var r := nuova()
	var giu := _posa_impennata(Vector3(0, -0.45, -0.35), Vector3(14, 0, 0), 24.0, Vector3(14, 0, 0), 8.0,
		_zampe_in(Vector3(-0.35, 0, 0.35), Vector3(0.35, 0, 0.35), 0.0), 0.0)
	var su := _posa_impennata(Vector3(0, 0.5, -0.4), Vector3(-46, 7, -5), -18.0, Vector3(-22, 8, 8), 55.0,
		_zampe_in(Vector3(-0.6, 2.4, 0.2), Vector3(0.4, 1.5, 1.0), -0.9), 1.0)
	var artiglio := _posa_impennata(Vector3(0, 0.65, -0.45), Vector3(-56, -6, 5), -24.0, Vector3(-16, -14, -10), 40.0,
		_zampe_in(Vector3(-0.3, 1.3, 1.3), Vector3(0.7, 2.8, 0.0), -0.5), 0.85)
	var cima := _posa_impennata(Vector3(0, 0.7, -0.5), Vector3(-60, 5, -4), -28.0, Vector3(-30, 6, 12), 62.0,
		_zampe_in(Vector3(-0.8, 2.9, -0.1), Vector3(0.4, 1.5, 1.3), -1.1), 1.0)
	var schianto := _posa_impennata(Vector3(0, -0.6, 0.8), Vector3(25, -5, 4), 24.0, Vector3(6, -8, -6), 50.0,
		_zampe_in(Vector3(-0.8, 0, 1.6), Vector3(0.8, 0, 1.3), 0.0), -1.5)
	var rimbalzo := _posa_impennata(Vector3(0, -0.78, 0.85), Vector3(29, -3, 2), 30.0, Vector3(14, -4, -3), 30.0,
		_zampe_in(Vector3(-0.85, 0, 1.65), Vector3(0.85, 0, 1.35), 0.0), -1.55)
	var ansima := _posa_impennata(Vector3(0, -0.4, 0.65), Vector3(14, 6, -6), 10.0, Vector3(-4, 14, 10), 36.0,
		_zampe_in(Vector3(-0.8, 0, 1.6), Vector3(0.8, 0, 1.3), 0.0), -1.3)
	var chiavi := [[0.0, r], [0.75, giu, "dolce"], [1.0, giu, "dolce"], [1.55, su, "frena"], [1.95, artiglio, "dolce"],
		[2.4, cima, "dolce"], [2.72, schianto, "accelera"], [2.9, rimbalzo, "frena"], [3.2, schianto, "dolce"],
		[4.1, ansima, "dolce"], [5.5, r, "dolce"]]
	var an := viva(chiavi, 5.5)
	an.set_meta("impatto", 2.72)
	return an


## la spazzata (rifatta il 16 dic): si avvita da una parte con la zampa destra alzata altissima, poi la falcia bassa
## davanti a se' fino all'altra parte, con tutto il corpo, le braccia e i tentacoli che la seguono in ritardo
func _posa_falce(yaw: float, giu_c: float, roll: float, zampa: Vector3, braccia_y: float, braccia_x: float) -> Dictionary:
	var p := nuova()
	sposta(p, "corpo", Vector3(yaw * 0.008, -giu_c, 0.1))
	rot(p, "corpo", Vector3(giu_c * 14.0, yaw, roll))
	rot(p, "collo", Vector3(giu_c * 10.0, yaw * 0.55, 0))
	rot(p, "collo2", Vector3(0, yaw * 0.4, 0))
	rot(p, "testa", Vector3(0, yaw * 0.3, -roll * 1.6))
	rot(p, "mandibola", Vector3(28, 0, 0))
	for i in 6:
		rot_b(p, "braccio_%d", i, Vector3(braccia_x, braccia_y, 0))
		rot_b(p, "avambraccio_%d", i, Vector3(braccia_x * 0.7, braccia_y * 0.7, 0))
	tentacoli(p, -yaw * 1.7, -12.0 if giu_c < 0.3 else 18.0)
	pianta(p, {"d": _rest_meta("d") + zampa}, {"d": -0.6 if zampa.y > 1.0 else 0.0})
	return p


func spazzata() -> Animation:
	var r := nuova()
	var carica := _posa_falce(40.0, 0.2, -14.0, Vector3(1.6, 2.6, -0.5), 46.0, -24.0)
	var teso := _posa_falce(48.0, 0.3, -18.0, Vector3(1.8, 2.9, -0.8), 56.0, -30.0)
	var mezzo := _posa_falce(0.0, 0.55, 4.0, Vector3(-0.3, 0.5, 2.0), 4.0, 26.0)
	var fine_c := _posa_falce(-46.0, 0.5, 16.0, Vector3(-2.6, 0.35, 0.9), -52.0, 22.0)
	var oltre := _posa_falce(-56.0, 0.45, 19.0, Vector3(-2.8, 0.55, 0.3), -62.0, 14.0)
	var chiavi := [[0.0, r], [0.85, carica, "dolce"], [1.25, teso, "dolce"], [1.47, mezzo, "accelera"],
		[1.66, fine_c, "frena"], [1.95, oltre, "frena"], [2.5, fine_c, "dolce"], [3.8, r, "dolce"]]
	var an := viva(chiavi, 3.8)
	an.set_meta("impatto", 1.5)
	return an


## la morte (per la cutscene scenes/cosa/morte.tscn, 14 s): convulsioni, le braccia al cielo, l'ultima impennata, lo
## schianto sul fianco, un ultimo respiro, la testa che cade, un braccio che si muove ancora una volta
func morte() -> Animation:
	var r := nuova()
	var fermo_z := _zampe_in(Vector3(-0.6, 0, 0.8), Vector3(0.6, 0, 0.6), 0.0)
	var rinculo := _posa_impennata(Vector3(0, -0.2, -0.5), Vector3(-16, -14, 10), -26.0, Vector3(-30, -24, -22), 60.0, fermo_z, 0.7)
	var morso := _posa_impennata(Vector3(0.2, -0.45, 0.4), Vector3(16, 18, -10), 20.0, Vector3(8, 30, 24), 52.0, fermo_z, -0.8)
	var torce := _posa_impennata(Vector3(-0.25, -0.2, -0.2), Vector3(-8, -26, 16), -14.0, Vector3(-22, -30, -30), 64.0, fermo_z, 0.9)
	var croce := _posa_impennata(Vector3(0, -0.1, -0.1), Vector3(-14, 4, -4), -24.0, Vector3(-34, 6, 8), 66.0, fermo_z, 1.15)
	var su := _posa_impennata(Vector3(0, 0.6, -0.45), Vector3(-54, 8, -8), -26.0, Vector3(-28, 10, 14), 66.0,
		_zampe_in(Vector3(-0.8, 2.7, 0.1), Vector3(0.5, 1.6, 1.2), -1.0), 1.0)
	var schianto := _posa_impennata(Vector3(0.7, -1.15, 0.2), Vector3(14, 10, 40), 26.0, Vector3(16, 14, 34), 46.0,
		_zampe_in(Vector3(0.3, 0, 1.7), Vector3(1.7, 0, 0.4), 0.0), -1.5)
	var molla := _posa_impennata(Vector3(0.72, -1.0, 0.2), Vector3(10, 10, 34), 18.0, Vector3(6, 12, 28), 36.0,
		_zampe_in(Vector3(0.3, 0, 1.7), Vector3(1.7, 0, 0.4), 0.0), -1.45)
	var respiro_u := _posa_impennata(Vector3(0.7, -0.95, 0.2), Vector3(6, 8, 33), -18.0, Vector3(-30, 6, 16), 58.0,
		_zampe_in(Vector3(0.3, 0, 1.7), Vector3(1.7, 0, 0.4), 0.0), -1.25)
	var ferma := _posa_impennata(Vector3(0.75, -1.3, 0.2), Vector3(18, 10, 44), 32.0, Vector3(24, 16, 38), 24.0,
		_zampe_in(Vector3(0.3, 0, 1.8), Vector3(1.8, 0, 0.4), 0.0), -1.7)
	var ultimo := ferma.duplicate(true)
	ultimo.r[ix["braccio_1"]] = su.r[ix["braccio_1"]]
	ultimo.r[ix["avambraccio_1"]] = su.r[ix["avambraccio_1"]]
	var chiavi := [[0.0, r], [0.45, rinculo, "frena"], [1.0, morso, "accelera"], [1.6, torce, "dolce"], [2.2, morso, "dolce"],
		[2.7, rinculo, "dolce"], [3.2, torce, "dolce"], [3.8, croce, "frena"], [4.3, rinculo, "dolce"], [4.8, morso, "dolce"], [5.3, croce, "dolce"], [6.5, su, "frena"], [7.0, su, "dolce"],
		[7.55, schianto, "accelera"], [7.8, molla, "frena"], [8.2, schianto, "dolce"], [8.7, respiro_u, "dolce"], [9.1, molla, "dolce"], [9.5, respiro_u, "dolce"],
		[9.9, respiro_u, "dolce"], [10.7, ferma, "accelera"], [11.7, ferma, "dolce"], [12.3, ultimo, "dolce"],
		[12.9, ferma, "accelera"], [14.0, ferma, "dolce"]]
	return viva(chiavi, 14.0)


# ------------------------------------------------------------------ camminata
## passo lento e pesante: le quattro zampe a turno (gamba di morto, mano sinistra, zampa del cane, mano destra),
## ognuna a terra per APPOGGIO del giro; il corpo scende a ogni appoggio e ondeggia, il resto segue in ritardo.
## Sul posto: in gioco il nodo avanza di velocita_passo (meta della scena) * scala al secondo, cosi' i piedi non scivolano.
const PASSO := 1.0
const CICLO := 2.6
const APPOGGIO := 0.72


func cammina() -> Animation:
	var chiavi := []
	var n := 16
	for i in n:
		var t := float(i) / n
		chiavi.append([t * CICLO, posa_passo(t)])
	return animazione(chiavi, CICLO, true)


func posa_passo(t: float) -> Dictionary:
	var p := nuova()
	var w := TAU * t
	sposta(p, "corpo", Vector3(0.05 * sin(w), -0.06 + 0.06 * cos(2.0 * w), 0))
	rot(p, "corpo", Vector3(2.0 * sin(2.0 * w), 3.0 * sin(w), 3.0 * sin(w)))
	rot(p, "collo", Vector3(5.0 * sin(2.0 * w + 1.0), -5.0 * sin(w), 0))
	rot(p, "collo2", Vector3(4.0 * sin(2.0 * w + 1.6), 0, 0))
	rot(p, "testa", Vector3(3.0 * sin(2.0 * w + 2.0), 8.0 * sin(w + 0.6), 6.0 * sin(w)))
	rot(p, "mandibola", Vector3(10.0 + 8.0 * sin(2.0 * w), 0, 0))
	rot(p, "testa2", Vector3(0, 7.0 * sin(w + 2.0), 5.0 * sin(2.0 * w)))
	p.r[ix["testa2_mascella"]] = Quaternion(_asse_faccia(), 0.15 + 0.12 * sin(2.0 * w + 1.0))
	for i in 6:
		var f := w + i * 1.1
		rot_b(p, "braccio_%d", i, Vector3(7.0 * sin(f), 0, 6.0 * sin(f + 0.7)))
		rot_b(p, "avambraccio_%d", i, Vector3(10.0 * sin(f - 0.9), 0, 0))
		rot(p, "mano_%d" % i, Vector3(12.0 * sin(f - 1.6), 0, 0))
	var ti := 0
	while ix.has("tent_%d_0" % ti):
		for j in 3:
			var f := w + ti * 0.9 - j * 0.8
			rot(p, "tent_%d_%d" % [ti, j], Vector3(5.0 * sin(f + 0.5), 14.0 * (1.0 + 0.3 * j) * sin(f), 0))
		ti += 1
	for j in 3:
		rot(p, "coda_%d" % j, Vector3(0, 9.0 * sin(w - j * 0.8), 0))
	var mete := {}
	var inclina := {}
	for k in [["morto", 0.0, 0.35, "piede_morto"], ["s", 0.25, 0.5, "mano_zampa_s"], ["cane", 0.5, 0.35, "piede"], ["d", 0.75, 0.5, "mano_zampa_d"]]:
		var ph := fposmod(t - k[1], 1.0)
		var off := Vector3.ZERO
		var piega := 0.0
		if ph < APPOGGIO:
			off.z = PASSO * (0.5 - ph / APPOGGIO)
		else:
			var u := (ph - APPOGGIO) / (1.0 - APPOGGIO)
			off.z = PASSO * (-0.5 + (u * u * (3.0 - 2.0 * u)))
			off.y = k[2] * sin(PI * u)
			piega = 0.5 * sin(PI * u)
		mete[k[0]] = (perno[ix[k[3]]] as Vector3) + off
		inclina[k[0]] = piega
	pianta(p, mete, inclina)
	return p


## aggiunge (o rifa') solo le mosse nominate (separate da virgole) nella scena che c'e', senza toccare il resto
func aggiungi(quali: String) -> void:
	var root: Node3D = (load(SCENA) as PackedScene).instantiate()
	var ap: AnimationPlayer = root.get_node("Mosse")
	var lib := ap.get_animation_library("")
	for nome in quali.split(","):
		var an := mossa(nome)
		if an == null:
			print("COSA: mossa sconosciuta ", nome)
			continue
		if lib.has_animation(nome):
			lib.remove_animation(nome)
		lib.add_animation(nome, an)
		if nome == "cammina":
			root.set_meta("velocita_passo", PASSO / (APPOGGIO * CICLO))
		print("COSA: rifatta la mossa ", nome)
	var ps := PackedScene.new()
	ps.pack(root)
	var err := ResourceSaver.save(ps, SCENA)
	print("COSA: salvata ", SCENA, " err=", err)
	root.free()


func mossa(nome: String) -> Animation:
	match nome:
		"cammina":
			return cammina()
		"attesa":
			return viva([[0.0, nuova()], [2.4, respiro(), "dolce"], [4.8, nuova(), "dolce"]], 4.8, true)
		"corona":
			return attacco_vivo(corona_carica(), corona_colpo(), 1.6, 0.3, 0.45, 0.25, 1.5, 0.3)
		"morso":
			return attacco_vivo(morso_carica(), morso_colpo(), 1.25, 0.25, 0.35, 0.2, 1.3, 0.1,
				{"collo": 0.0, "collo2": 0.04, "testa": 0.08, "mandibola": 0.14})      # nel morso guida la testa
		"frusta":
			return spazzata()
		"urlo":
			return attacco_vivo(urlo_carica(), urlo_colpo(), 1.4, 0.3, 0.4, 1.0, 1.5, 0.2)
		"impennata":
			return impennata()
		"morte":
			return morte()
	return null


# ------------------------------------------------------------------ movimento organico
## Le mosse "vive" sono cotte a fotogrammi fitti (VIVO_PASSO): ogni osso segue le pose chiave col SUO ritardo
## (l'onda parte dal corpo e arriva alle punte), ogni tratto ha il suo ritmo (dolce, accelera, frena), e sopra
## tutto c'e' un ondeggiare lento diverso per ogni osso: niente si muove mai tutto insieme ne' sta mai fermo.
## Le zampe si ricalcolano a ogni fotogramma, piantate.
const VIVO_PASSO := 0.1
const CODA_RITARDO := 0.8
const ORDINE_BRACCIA := [2, 5, 0, 3, 1, 4]      # quando parte ogni braccio, rispetto agli altri


func attacco_vivo(carica: Dictionary, colpo: Dictionary, t_car: float, tensione: float, colpo_t: float,
		tieni: float, ritorno: float, arma: float, guida := {}) -> Animation:
	var r := nuova()
	var ts := t_car + tensione
	var tc := ts + colpo_t
	var chiavi := [
		[0.0, r],
		[t_car, carica, "dolce"],
		[ts, mescola(r, carica, 1.07), "dolce"],                 # in cima si tende ancora, lenta
		[tc, colpo, "accelera"],                                  # parte piano e arriva di peso
		[tc + 0.3, mescola(carica, colpo, 1.08), "frena"],       # l'impatto la spinge oltre
		[tc + 0.55, colpo, "dolce"],
		[tc + 0.55 + tieni, mescola(colpo, r, 0.15), "dolce"],
		[tc + 0.55 + tieni + ritorno, r, "dolce"],
	]
	var an := viva(chiavi, tc + 0.55 + tieni + ritorno, false, guida)
	an.set_meta("impatto", tc + arma)          # quando arriva l'arma (braccia, testa, tentacoli): scossa, polvere, danno
	return an


func _ease(f: float, tipo: String) -> float:
	match tipo:
		"accelera":
			return f * f * f
		"frena":
			return 1.0 - pow(1.0 - f, 3.0)
	return f * f * (3.0 - 2.0 * f)


func _seg(chiavi: Array, t: float) -> Array:
	if t <= chiavi[0][0]:
		return [0, 0.0]
	for i in chiavi.size() - 1:
		var t0: float = chiavi[i][0]
		var t1: float = chiavi[i + 1][0]
		if t <= t1:
			var tipo: String = chiavi[i + 1][2] if chiavi[i + 1].size() > 2 else "dolce"
			return [i, _ease((t - t0) / maxf(t1 - t0, 1e-4), tipo)]
	return [chiavi.size() - 2, 1.0]


func _gamba(nome: String) -> bool:
	for g in ["zampa_", "stinco_", "mano_zampa", "coscia", "garretto", "piede", "gamba_morto"]:
		if nome.begins_with(g):
			return true
	return nome == "radice"


func viva(chiavi: Array, durata: float, giro := false, guida := {}) -> Animation:
	var tot := durata if giro else durata + CODA_RITARDO
	var n := int(ceil(tot / VIVO_PASSO))
	var samples := []
	for s in n + 1:
		if giro and s == n:
			break
		var t := minf(s * VIVO_PASSO, tot)
		var env := 1.0 if giro else smoothstep(0.0, 0.6, t) * smoothstep(0.0, 0.6, tot - t)
		var p := nuova()
		for b in nomi.size():
			var nome: String = nomi[b]
			if _gamba(nome):
				continue
			var tb := t - ritardo_vivo(nome, guida)
			tb = fposmod(tb, durata) if giro else clampf(tb, 0.0, durata)
			var sg := _seg(chiavi, tb)
			var q := _qmix(chiavi[sg[0]][1].r.get(b, Quaternion.IDENTITY), chiavi[sg[0] + 1][1].r.get(b, Quaternion.IDENTITY), sg[1])
			var v := _vita(nome, t, durata if giro else 0.0) * env
			if v != Vector3.ZERO:
				q = q * Quaternion.from_euler(v * PI / 180.0)
			p.r[b] = q
		var sc := _seg(chiavi, minf(t, durata) if not giro else t)
		var a: Dictionary = chiavi[sc[0]][1]
		var bb: Dictionary = chiavi[sc[0] + 1][1]
		var f: float = sc[1]
		for i in [ix["corpo"]]:
			p.p[i] = (a.p.get(i, Vector3.ZERO) as Vector3).lerp(bb.p.get(i, Vector3.ZERO), f) + Vector3(0, 0.025 * sin(TAU * t / 3.2), 0) * env
		var mete := {}
		var incl := {}
		for key in ["s", "d", "cane", "morto"]:
			mete[key] = ((a.get("mete", {}) as Dictionary).get(key, _rest_meta(key)) as Vector3).lerp((bb.get("mete", {}) as Dictionary).get(key, _rest_meta(key)), f)
			incl[key] = lerpf((a.get("inclina", {}) as Dictionary).get(key, 0.0), (bb.get("inclina", {}) as Dictionary).get(key, 0.0), f)
		pianta(p, mete, incl)
		samples.append([t, p])
	return animazione(samples, tot, giro, false)


## quanto arriva tardi ogni osso dietro al corpo (secondi): l'onda va dal corpo alle punte; ogni braccio ha il suo tempo
func ritardo_vivo(nome: String, guida := {}) -> float:
	for k in guida:
		if nome == k:
			return guida[k]
	if nome.begins_with("tent_"):
		var parti := nome.split("_")
		return 0.12 + (int(parti[1]) % 5) * 0.05 + int(parti[2]) * 0.2
	if nome.begins_with("braccio_"):
		return 0.08 + ORDINE_BRACCIA[int(nome.substr(8))] * 0.09      # in ordine sparso, non in fila
	if nome.begins_with("avambraccio_"):
		return 0.28 + ORDINE_BRACCIA[int(nome.substr(12))] * 0.09
	if nome.begins_with("mano_") and not nome.begins_with("mano_coda"):
		return 0.46 + ORDINE_BRACCIA[int(nome.substr(5))] * 0.09
	var tab := {"collo": 0.12, "collo2": 0.24, "testa": 0.36, "mandibola": 0.48, "testa2": 0.2, "testa2_mascella": 0.36,
		"coda_0": 0.15, "coda_1": 0.3, "coda_2": 0.45, "mano_coda": 0.6}
	return tab.get(nome, 0.0)


## l'ondeggiare lento di ogni osso (gradi): ampiezza secondo il tipo, ritmo e fase propri (dal nome)
func _vita(nome: String, t: float, giro: float) -> Vector3:
	var amp := 0.0
	if nome.begins_with("tent_"):
		amp = 10.0 + 5.0 * int(nome.substr(nome.length() - 1))
	elif nome.begins_with("braccio_"):
		amp = 3.0
	elif nome.begins_with("avambraccio_"):
		amp = 5.0
	elif nome.begins_with("mano_"):
		amp = 8.0
	elif nome.begins_with("coda_"):
		amp = 6.0
	else:
		amp = {"corpo": 0.8, "collo": 1.5, "collo2": 2.0, "testa": 3.0, "mandibola": 5.0, "testa2": 3.0, "testa2_mascella": 4.0}.get(nome, 0.0)
	if amp == 0.0:
		return Vector3.ZERO
	var hh := absi(hash(nome))
	var ph1 := float(hh % 1000) / 1000.0 * TAU
	var ph2 := float((hh / 1000) % 1000) / 1000.0 * TAU
	var f1 := 0.16 + float((hh / 7) % 100) / 100.0 * 0.3
	var f2 := f1 * 1.37
	if giro > 0.0:          # nel giro le onde devono tornare uguali alla fine
		f1 = maxf(1.0, roundf(f1 * giro)) / giro
		f2 = maxf(1.0, roundf(f2 * giro)) / giro
	return Vector3(amp * sin(TAU * f1 * t + ph1), amp * 0.8 * sin(TAU * f2 * t + ph2), amp * 0.4 * sin(TAU * f1 * t + ph2))


# ------------------------------------------------------------------ attacchi vivi
## un attacco: carica, un attimo di tensione che spinge ancora piu' indietro, colpo che parte lento e accelera,
## rimbalzo oltre la posa all'impatto e assestamento, poi il ritorno. In animazione() le ossa lontane dal corpo
## arrivano in ritardo (collo, testa, braccia, mani, tentacoli, coda): niente si muove tutto insieme.
func attacco(carica: Dictionary, colpo: Dictionary, t_car: float, tensione: float, colpo_t: float, durata: float) -> Animation:
	var r := nuova()
	var teso := mescola(r, carica, 1.1)
	var ts := t_car + tensione
	var tc := ts + colpo_t
	var chiavi := [
		[0.0, r],
		[t_car * 0.5, mescola(r, carica, 0.55)],
		[t_car, carica],
		[t_car + tensione * 0.35, mescola(r, carica, 1.06)],      # in cima trema, tesa
		[t_car + tensione * 0.7, mescola(r, carica, 1.12)],
		[ts, teso],
		[ts + colpo_t * 0.55, mescola(teso, colpo, 0.3)],         # parte lento, poi giu' di scatto
		[tc, colpo],
		[tc + 0.08, mescola(carica, colpo, 1.14)],                # l'impatto la spinge oltre
		[tc + 0.28, mescola(carica, colpo, 0.96)],
		[tc + 0.6, colpo],
		[lerpf(tc + 0.6, durata, 0.5), mescola(colpo, r, 0.15)],
		[durata, r],
	]
	var an := animazione(chiavi, durata, false, true)
	an.set_meta("impatto", tc)          # per lo scontro: scossa, polvere, danno
	return an


func _rest_meta(k: String) -> Vector3:
	return perno[ix[{"s": "mano_zampa_s", "d": "mano_zampa_d", "cane": "piede", "morto": "piede_morto"}[k]]]


## posa a meta' strada fra a e b (k oltre 1 = oltre b); le zampe si ripiantano sulle mete mescolate
func mescola(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var p := nuova()
	var ossi := {}
	for i in a.r:
		ossi[i] = true
	for i in b.r:
		ossi[i] = true
	for i in ossi:
		p.r[i] = _qmix(a.r.get(i, Quaternion.IDENTITY), b.r.get(i, Quaternion.IDENTITY), k)
	var pos := {}
	for i in a.p:
		pos[i] = true
	for i in b.p:
		pos[i] = true
	for i in pos:
		p.p[i] = (a.p.get(i, Vector3.ZERO) as Vector3).lerp(b.p.get(i, Vector3.ZERO), k)
	var mete := {}
	var incl := {}
	var ma: Dictionary = a.get("mete", {})
	var mb: Dictionary = b.get("mete", {})
	var ia: Dictionary = a.get("inclina", {})
	var ib: Dictionary = b.get("inclina", {})
	for key in ["s", "d", "cane", "morto"]:
		mete[key] = (ma.get(key, _rest_meta(key)) as Vector3).lerp(mb.get(key, _rest_meta(key)), k)
		incl[key] = lerpf(ia.get(key, 0.0), ib.get(key, 0.0), k)
	pianta(p, mete, incl)
	return p


func _qmix(qa: Quaternion, qb: Quaternion, k: float) -> Quaternion:
	var d := (qa.inverse() * qb).normalized()
	if d.w < 0.0:
		d = -d
	var ang := d.get_angle()
	if ang < 1e-5:
		return qb
	return (qa * Quaternion(d.get_axis().normalized(), ang * k)).normalized()


## quanto ritarda ogni osso dietro al corpo (secondi): piu' e' lontano, piu' arriva tardi
func ritardo(nome: String) -> float:
	if nome.begins_with("tent_"):
		return 0.06 * (int(nome.substr(nome.length() - 1)) + 1)
	for r in [["collo2", 0.07], ["collo", 0.04], ["testa2_mascella", 0.11], ["testa2", 0.06], ["testa", 0.1], ["mandibola", 0.13],
			["avambraccio", 0.1], ["braccio", 0.05], ["mano_coda", 0.18], ["coda_0", 0.05], ["coda_1", 0.1], ["coda_2", 0.15]]:
		if nome.begins_with(r[0]):
			return r[1]
	if nome.begins_with("mano_") and not nome.begins_with("mano_zampa"):
		return 0.15
	return 0.0


# ------------------------------------------------------------------ chiavi
func animazione(chiavi: Array, durata: float, giro := false, ritardi := false) -> Animation:
	var an := Animation.new()
	an.length = durata
	an.loop_mode = Animation.LOOP_LINEAR if giro else Animation.LOOP_NONE
	var or_ := {}
	var op := {}
	for k in chiavi:
		for b in k[1].r:
			or_[b] = true
		for b in k[1].p:
			op[b] = true
	var ks := or_.keys()
	ks.sort()
	for b in ks:
		var t := an.add_track(Animation.TYPE_ROTATION_3D)
		an.track_set_path(t, NodePath("Scheletro:" + nomi[b]))
		an.track_set_interpolation_type(t, Animation.INTERPOLATION_CUBIC)
		var rit := ritardo(nomi[b]) * 0.75 if ritardi else 0.0
		var ultimo := -1.0
		for k in chiavi:
			var tk: float = k[0]
			if tk > 0.0 and tk < durata:
				tk = minf(tk + rit, durata - 0.02)
			if tk <= ultimo:
				continue
			ultimo = tk
			an.rotation_track_insert_key(t, tk, k[1].r.get(b, Quaternion.IDENTITY))
	for b in op:
		var t := an.add_track(Animation.TYPE_POSITION_3D)
		an.track_set_path(t, NodePath("Scheletro:" + nomi[b]))
		an.track_set_interpolation_type(t, Animation.INTERPOLATION_CUBIC)
		for k in chiavi:
			an.position_track_insert_key(t, k[0], rl(b) + k[1].p.get(b, Vector3.ZERO))
	return an
