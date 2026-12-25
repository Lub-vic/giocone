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
	var mesh: ArrayMesh = load("res://scripts/cosa_rifai.gd").prepara(CosaCarne.crea())      # il modello rifinito, sulle stesse ossa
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
	lib.add_animation("riposo", mossa("riposo"))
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
	sposta(p, "corpo", Vector3(0, -0.92, 0.2))
	rot(p, "corpo", Vector3(8, 3, -2))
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


# ------------------------------------------------------------------ le mosse
## Una mossa = pose chiave (dove vuole andare il corpo) + passi (quando ogni zampa si stacca e dove si posa) + mani (quando
## le mani della corona toccano terra e quando se ne staccano). Il peso, l'inerzia e il ritardo li mette viva().

func _copia(p: Dictionary) -> Dictionary:
	return p.duplicate(true)


## la stessa posa con qualche osso girato in piu' (gradi)
func _con(p: Dictionary, giri: Dictionary, corpo := Vector3.ZERO) -> Dictionary:
	var q := _copia(p)
	for n in giri:
		var i: int = ix[n]
		q.r[i] = (q.r.get(i, Quaternion.IDENTITY) as Quaternion) * Quaternion.from_euler((giri[n] as Vector3) * PI / 180.0)
	q.p[ix["corpo"]] = (q.p.get(ix["corpo"], Vector3.ZERO) as Vector3) + corpo
	return q


func _raccolta() -> Dictionary:
	# prima di ogni sforzo il peso va giu' e indietro sulle anche
	var p := nuova()
	sposta(p, "corpo", Vector3(0.04, -0.26, -0.16))
	rot(p, "corpo", Vector3(5, 2, -2))
	rot(p, "collo", Vector3(9, 3, 0))
	rot(p, "collo2", Vector3(6, 0, 0))
	rot(p, "testa", Vector3(-9, -4, 3))
	rot(p, "mandibola", Vector3(-6, 0, 0))
	for i in 6:
		rot_b(p, "braccio_%d", i, Vector3(9, 0, 0))
		rot_b(p, "avambraccio_%d", i, Vector3(16, 0, 0))
	tentacoli(p, -6.0, 6.0)
	return p


## le mani della corona a terra nella posa data: braccio -> [arriva, si stacca, dove]. Ognuna si posa dove arriva
## davvero; quelle che da li' non toccano terra restano libere
func _mani_a_terra(posa: Dictionary, arriva: float, stacca: float, fra_a := 0.05, fra_s := 0.17) -> Dictionary:
	var m := {}
	var vera := _copia(posa)
	var piedi := {}
	for k in GAMBE:
		piedi[k] = [_rest_meta(k), 0.0, 1.0 if k in ["cane", "morto"] else 0.0]
	_ancora(vera, piedi)
	for i in 6:
		var spalla := dove(vera, "braccio_%d" % i)
		var vuole := dove(posa, "mano_%d" % i)
		var alto := spalla.y - 0.34
		var lung := lunghezza(i) * 0.9
		if alto > lung * 0.985:
			continue
		var fu := vuole - spalla
		fu.y = 0.0
		fu = fu.normalized() if fu.length() > 0.1 else fuori(i)
		var q := spalla + fu * sqrt(lung * lung - alto * alto)
		q.y = 0.34
		m[i] = [arriva + ORDINE_BRACCIA[i] * fra_a, stacca + ORDINE_BRACCIA[5 - i] * fra_s, q]
	print("COSA mani a terra: ", m.keys())
	return m


func corona() -> Animation:
	var r := nuova()
	var su := corona_carica()
	var giu := corona_colpo()
	var chiavi := [[0.0, r], [0.45, _raccolta()], [1.35, su], [1.9, _con(su, {"collo": Vector3(-5, 4, 0), "testa": Vector3(-6, -5, 4)}, Vector3(0.05, 0.05, -0.08))],
		[2.55, giu, "urto"], [2.82, _con(giu, {"corpo": Vector3(4, 0, 2), "collo": Vector3(5, 0, 0)}, Vector3(0.03, -0.17, 0.06))],
		[3.3, _con(giu, {"testa": Vector3(-8, 6, 0)}, Vector3(0, 0.03, 0))], [4.0, _con(giu, {"testa": Vector3(-4, -9, 5), "mandibola": Vector3(-20, 0, 0)}, Vector3(-0.05, 0.08, -0.05))], [5.4, r]]
	return viva(chiavi, 5.4, {"mani": _mani_a_terra(giu, 2.6, 3.65, 0.05, 0.1), "tremito": [1.35, 2.1, 1.3], "impatto": 2.65})


func morso() -> Animation:
	var r := nuova()
	var su := morso_carica()
	var giu := morso_colpo()
	var stringe := _con(giu, {"collo": Vector3(6, 0, 0)}, Vector3(0, -0.06, 0.05))
	var chiavi := [[0.0, r], [0.4, _raccolta()], [1.15, su], [1.5, _con(su, {"collo": Vector3(-4, 0, 0), "mandibola": Vector3(6, 0, 0)}, Vector3(0, -0.05, -0.12))],
		[1.95, giu, "urto"], [2.15, stringe],
		# la preda si scuote: il collo tira da una parte e dall'altra, il corpo lo segue poco
		[2.42, _con(stringe, {"collo": Vector3(-3, 13, 4), "collo2": Vector3(0, 9, 0), "testa": Vector3(-3, 10, 14)}, Vector3(0.07, 0, 0))],
		[2.72, _con(stringe, {"collo": Vector3(-5, -14, -4), "collo2": Vector3(0, -10, 0), "testa": Vector3(-4, -11, -15)}, Vector3(-0.08, 0.03, -0.03))],
		[3.05, _con(stringe, {"collo": Vector3(-12, 5, 0), "testa": Vector3(-6, 4, 6)}, Vector3(0, 0.08, -0.12))],
		[3.7, mescola(giu, r, 0.6)], [4.9, r]]
	var av := Vector3(0, 0, 0.8)
	return viva(chiavi, 4.9, {"passi": {
			"s": [[1.55, 1.92, _rest_meta("s") + av + Vector3(-0.1, 0, 0.05), 0.55], [3.0, 3.55, _rest_meta("s"), 0.4]],
			"d": [[1.63, 2.02, _rest_meta("d") + av + Vector3(0.1, 0, -0.1), 0.5], [3.65, 4.25, _rest_meta("d"), 0.42]]},
		"guida": {"collo": -0.03, "collo2": 0.0, "testa": 0.02, "mandibola": 0.06}, "impatto": 2.0})


## l'impennata: si raccoglie, si drizza sulle zampe dietro artigliando l'aria, resta un attimo in bilico e poi cade:
## la caduta dura quanto deve durare a quell'altezza (parte ferma e accelera), le zampe arrivano una dopo l'altra
func impennata() -> Animation:
	var r := nuova()
	var z := _zampe_in(Vector3.ZERO, Vector3.ZERO, 0.0)
	var giu := _posa_impennata(Vector3(0, -0.42, -0.3), Vector3(11, 2, -2), 22.0, Vector3(4, 0, 0), 4.0, z, 0.0)
	var su := _posa_impennata(Vector3(0, 0.12, -0.25), Vector3(-44, 6, -4), -10.0, Vector3(-14, 8, 8), 46.0, z, 0.9)
	var bilico := _posa_impennata(Vector3(0.04, 0.2, -0.3), Vector3(-54, -4, 3), -20.0, Vector3(-22, -9, -7), 58.0, z, 1.0)
	var cima := _posa_impennata(Vector3(0, 0.18, -0.22), Vector3(-53, 3, -3), -12.0, Vector3(-10, 5, 8), 50.0, z, 0.95)
	var schianto := _posa_impennata(Vector3(0, -0.88, 0.5), Vector3(11, -4, 3), 14.0, Vector3(-6, -6, -4), 50.0, z, -1.4)
	var schiaccia := _con(schianto, {"corpo": Vector3(5, 1, -2), "collo": Vector3(14, 0, 0), "testa": Vector3(8, 0, 0)}, Vector3(0, -0.16, 0.1))
	var ansima := _posa_impennata(Vector3(0.04, -0.78, 0.42), Vector3(11, 4, -4), 8.0, Vector3(-4, 12, 8), 30.0, z, -1.3)
	var chiavi := [[0.0, r], [0.75, giu], [1.0, _con(giu, {}, Vector3(0, -0.05, -0.03))], [1.75, su], [2.2, bilico], [2.45, cima],
		[3.15, schianto, "urto"], [3.45, schiaccia], [3.95, _con(schianto, {"testa": Vector3(6, 5, 0)}, Vector3(0, -0.02, 0))], [4.75, ansima], [6.4, r]]
	var rs := _rest_meta("s")
	var rd := _rest_meta("d")
	var ts := rs + Vector3(-0.4, 0, 1.15)
	var td := rd + Vector3(0.45, 0, 0.95)
	return viva(chiavi, 6.4, {"passi": {
			"s": [[1.12, 3.13, ts, 0.0, [[1.7, rs + Vector3(-0.2, 1.9, -0.1), 0.9], [2.05, rs + Vector3(-0.35, 2.7, 0.55), -0.5], [2.4, rs + Vector3(-0.2, 2.3, 0.15), 0.6], [2.75, rs + Vector3(-0.4, 1.95, 0.95), -0.5]]],
				[4.7, 5.25, rs, 0.4]],
			"d": [[1.2, 3.24, td, 0.0, [[1.75, rd + Vector3(0.3, 1.5, 0.45), -0.3], [2.1, rd + Vector3(0.15, 2.0, -0.1), 0.9], [2.45, rd + Vector3(0.35, 2.9, 0.5), -0.6], [2.8, rd + Vector3(0.45, 2.2, 0.85), -0.4]]],
				[5.35, 5.95, rd, 0.42]]},
		"mani": _mani_a_terra(schianto, 3.2, 4.2, 0.05, 0.13), "impatto": 3.18})


## la spazzata: si avvita da una parte con la zampa destra alzata, poi la falcia bassa davanti a se' fino all'altra
## parte; l'altra zampa resta piantata e fa da perno, le braccia e i tentacoli arrivano dopo, trascinati
func _posa_falce(yaw: float, giu_c: float, roll: float, braccia_y: float, braccia_x: float) -> Dictionary:
	var p := nuova()
	sposta(p, "corpo", Vector3(-0.12 + yaw * 0.004, -giu_c, 0.05))
	rot(p, "corpo", Vector3(giu_c * 10.0, yaw * 0.62, roll))
	rot(p, "collo", Vector3(giu_c * 8.0, yaw * 0.5, 0))
	rot(p, "collo2", Vector3(0, yaw * 0.4, 0))
	rot(p, "testa", Vector3(-4, yaw * 0.35, -roll * 1.2))
	rot(p, "mandibola", Vector3(26, 0, 0))
	for i in 6:
		rot_b(p, "braccio_%d", i, Vector3(braccia_x, braccia_y, 0))
		rot_b(p, "avambraccio_%d", i, Vector3(braccia_x * 0.7, braccia_y * 0.7, 0))
	tentacoli(p, -yaw * 1.5, -12.0 if giu_c < 0.36 else 18.0)
	return p


func spazzata() -> Animation:
	var r := nuova()
	var carica := _posa_falce(36.0, 0.25, -9.0, 38.0, -20.0)
	var teso := _posa_falce(43.0, 0.33, -11.0, 46.0, -25.0)
	var mezzo := _posa_falce(0.0, 0.5, 2.0, 4.0, 22.0)
	var oltre := _posa_falce(-46.0, 0.46, 10.0, -50.0, 16.0)
	var chiavi := [[0.0, r], [0.35, _con(_raccolta(), {"corpo": Vector3(0, -6, 0)})], [0.95, carica], [1.22, teso], [1.52, mezzo, "passa"], [1.88, oltre],
		[2.35, _con(oltre, {"corpo": Vector3(0, 7, -2), "testa": Vector3(0, -8, 0)}, Vector3(0.05, 0.05, 0))], [4.0, r]]
	var rd := _rest_meta("d")
	return viva(chiavi, 4.0, {"passi": {"d": [
			[0.42, 1.98, rd + Vector3(-1.15, 0, 0.5), 0.0, [[0.95, rd + Vector3(1.05, 1.75, -0.35), -0.6], [1.22, rd + Vector3(1.2, 1.9, -0.5), -0.7], [1.5, rd + Vector3(-0.1, 0.32, 1.1), 0.2], [1.72, rd + Vector3(-1.25, 0.28, 0.9), 0.3]]],
			[2.7, 3.35, rd, 0.45]]}, "impatto": 1.55})


func urlo() -> Animation:
	var r := nuova()
	var chiusa := urlo_carica()
	var aperta := urlo_colpo()
	var chiavi := [[0.0, r], [1.15, chiusa], [1.6, _con(chiusa, {"collo": Vector3(5, 0, 0)}, Vector3(0, -0.09, -0.05))], [2.2, aperta],
		[2.6, _con(aperta, {"corpo": Vector3(-3, 3, -2), "collo": Vector3(-5, -8, 0), "testa": Vector3(-5, -12, 8)}, Vector3(0, 0.04, -0.06))],
		[3.1, _con(aperta, {"collo": Vector3(0, 9, 3), "testa": Vector3(2, 14, -8)}, Vector3(0.05, 0, 0.03))],
		[3.7, _con(aperta, {"corpo": Vector3(6, 0, -4), "collo": Vector3(12, 0, 0), "testa": Vector3(8, 0, 0), "mandibola": Vector3(-14, 0, 0)}, Vector3(0, -0.15, 0.05))],
		[4.4, _con(r, {"collo": Vector3(8, -4, 0), "mandibola": Vector3(16, 0, 0)}, Vector3(0, -0.18, 0))], [5.6, r]]
	return viva(chiavi, 5.6, {"tremito": [2.1, 3.7, 1.7], "impatto": 2.3})


## la morte (per la cutscene scenes/cosa/morte.tscn, 14 s): convulsioni, le braccia al cielo, l'ultima impennata, lo
## schianto sul fianco, un ultimo respiro, la testa che cade, un braccio che si muove ancora una volta
func morte() -> Animation:
	var r := nuova()
	var z := _zampe_in(Vector3.ZERO, Vector3.ZERO, 0.0)
	var rinculo := _posa_impennata(Vector3(0, -0.2, -0.4), Vector3(-10, -12, 8), -26.0, Vector3(-26, -22, -18), 58.0, z, 0.7)
	var strazio := _posa_impennata(Vector3(0.15, -0.42, 0.3), Vector3(13, 15, -8), 18.0, Vector3(6, 26, 20), 48.0, z, 0.35)
	var torce := _posa_impennata(Vector3(-0.2, -0.28, -0.15), Vector3(-5, -22, 12), -12.0, Vector3(-18, -26, -24), 62.0, z, 0.85)
	var croce := _posa_impennata(Vector3(0, -0.12, -0.15), Vector3(-10, 4, -4), -22.0, Vector3(-30, 6, 8), 64.0, z, 1.1)
	var cede := _posa_impennata(Vector3(0.05, -0.5, -0.2), Vector3(8, 4, 4), 12.0, Vector3(4, 4, 6), 30.0, z, 0.5)
	var su := _posa_impennata(Vector3(0, 0.15, -0.3), Vector3(-50, 7, -6), -22.0, Vector3(-24, 9, 12), 62.0, z, 1.0)
	var schianto := _posa_impennata(Vector3(0.6, -1.0, 0.2), Vector3(12, 9, 34), 22.0, Vector3(12, 12, 28), 44.0, z, -1.4)
	var molla := _con(schianto, {"corpo": Vector3(-3, 0, -4), "collo": Vector3(-7, 0, 0)}, Vector3(0, 0.1, 0))
	var respiro_u := _con(schianto, {"corpo": Vector3(-5, -1, -5), "collo": Vector3(-26, -4, 0), "testa": Vector3(-24, -6, -10), "mandibola": Vector3(12, 0, 0)}, Vector3(0, 0.14, 0))
	var ferma := _con(schianto, {"corpo": Vector3(3, 0, 5), "collo": Vector3(9, 0, 0), "testa": Vector3(10, 4, 8), "mandibola": Vector3(-20, 0, 0)}, Vector3(0.04, -0.16, 0))
	var ultimo := _con(ferma, {"testa": Vector3(-5, -3, 0)}, Vector3(0, 0.03, 0))
	ultimo.r[ix["braccio_1"]] = su.r[ix["braccio_1"]]
	ultimo.r[ix["avambraccio_1"]] = su.r[ix["avambraccio_1"]]
	var chiavi := [[0.0, r], [0.45, rinculo], [1.05, strazio], [1.65, torce], [2.25, strazio],
		[2.75, rinculo], [3.25, torce], [3.85, croce], [4.35, rinculo], [4.85, strazio], [5.4, cede], [6.3, su], [6.75, _con(su, {"testa": Vector3(-6, -5, 0)}, Vector3(0.05, 0.03, 0))],
		[7.55, schianto, "urto"], [7.8, _con(schianto, {}, Vector3(0.03, -0.12, 0))], [8.15, molla], [8.45, schianto], [8.95, respiro_u], [9.35, molla], [9.8, respiro_u],
		[10.1, respiro_u], [10.8, ferma, "urto"], [11.6, ferma], [12.25, ultimo], [12.55, ultimo], [13.05, ferma, "urto"], [14.0, ferma]]
	var rs := _rest_meta("s")
	var rd := _rest_meta("d")
	var mani := _mani_a_terra(schianto, 7.68, 99.0, 0.07)
	mani[1][1] = 11.45
	return viva(chiavi, 14.0, {"passi": {
			"s": [[0.3, 0.75, rs + Vector3(-0.35, 0, 0.45), 0.35], [2.4, 2.85, rs + Vector3(-0.15, 0, 0.1), 0.35], [4.45, 4.85, rs + Vector3(-0.3, 0, 0.5), 0.3],
				[5.6, 7.53, rs + Vector3(0.75, 0, 1.15), 0.0, [[6.2, rs + Vector3(-0.3, 2.3, 0.1), 0.9], [6.7, rs + Vector3(-0.1, 2.5, 0.7), -0.4], [7.1, rs + Vector3(0.3, 1.8, 1.0), -0.3]]]],
			"d": [[0.85, 1.3, rd + Vector3(0.35, 0, 0.35), 0.35], [3.3, 3.8, rd + Vector3(0.1, 0, 0.05), 0.35],
				[5.68, 7.66, rd + Vector3(0.95, 0, 0.35), 0.0, [[6.25, rd + Vector3(0.2, 1.6, 0.7), -0.4], [6.7, rd + Vector3(0.4, 2.2, 0.2), 0.7], [7.15, rd + Vector3(0.8, 1.5, 0.5), 0.0]]]]},
		"mani": mani, "resta": true, "spegni": [10.6, 11.6]})


## l'attesa (9,6 s): due respiri lunghi e uno corto, il peso che passa da una zampa all'altra, la testa che cerca,
## si ferma, ascolta; la testa sulla spalla ha un tempo tutto suo
func attesa() -> Animation:
	var r := nuova()
	var den := respiro()
	var chiavi := [
		[0.0, _con(r, {"testa": Vector3(0, 5, 0)}, Vector3(0, -0.12, 0))],
		[1.25, _con(den, {"collo": Vector3(-5, 5, 0), "testa": Vector3(-3, 8, -3)}, Vector3(0.08, 0.0, 0))],
		[3.1, _con(r, {"corpo": Vector3(1, 1, 2), "collo": Vector3(3, 9, 0), "testa": Vector3(2, 12, -6), "testa2": Vector3(0, 9, 5)}, Vector3(0.12, -0.17, 0.02))],
		[4.4, _con(den, {"collo": Vector3(-3, 8, 0), "testa": Vector3(-4, 11, -9), "testa2": Vector3(0, 7, 6)}, Vector3(0.06, 0.0, 0))],
		[5.5, _con(den, {"corpo": Vector3(-1, -2, -2), "collo": Vector3(-6, -9, 0), "testa": Vector3(-7, -13, 7), "mandibola": Vector3(8, 0, 0)}, Vector3(-0.09, -0.03, 0))],
		[6.5, _con(r, {"corpo": Vector3(1, -2, -2), "collo": Vector3(2, -12, 0), "testa": Vector3(0, -15, 9), "testa2": Vector3(0, -8, -4)}, Vector3(-0.12, -0.16, 0))],
		[7.9, _con(den, {"collo": Vector3(-2, -5, 0), "testa": Vector3(0, -4, 3), "testa2": Vector3(0, -3, 0)}, Vector3(-0.04, 0.01, 0))]]
	return viva(chiavi, 9.6, {"giro": true})


# ------------------------------------------------------------------ camminata
## passo lento e pesante: le quattro zampe a turno (gamba di morto, mano sinistra, zampa del cane, mano destra),
## ognuna a terra per APPOGGIO del giro. Il corpo cade sulla zampa che si posa, la comprime e risale; il peso va
## dalla parte di chi regge, il bacino e le spalle si inclinano verso la zampa in aria, la testa fa da contrappeso.
## Sul posto: in gioco il nodo avanza di velocita_passo (meta della scena) * scala al secondo, cosi' i piedi non scivolano.
const PASSO := 1.0
const CICLO := 2.6
const APPOGGIO := 0.72
const ZAMPE_PASSO := [["morto", 0.0, 0.34], ["s", 0.22, 0.5], ["cane", 0.5, 0.34], ["d", 0.72, 0.5]]
const PIEDE_MEZZO := -0.18      # le zampe davanti lavorano un poco sotto il petto: tese in avanti non arriverebbero


func cammina() -> Animation:
	return _cuoci(func(t: float) -> Dictionary: return _corpo_passo(t / CICLO), CICLO, {"giro": true, "cammina": true})


func _corpo_passo(t: float) -> Dictionary:
	var p := nuova()
	var w := TAU * t
	# due cadute per giro, una per ogni zampa davanti che si posa: giu' svelto, su piano
	var cade := func(fase: float) -> float:
		var x := fposmod(t - fase, 1.0) * 2.0
		return 0.0 if x > 1.0 else sin(PI * pow(x, 0.6)) 
	var colpo_s: float = cade.call(0.22)
	var colpo_d: float = cade.call(0.72)
	var lato := sin(w + 0.35)      # da che parte sta il peso
	sposta(p, "corpo", Vector3(-0.13 * lato, -0.2 - 0.1 * (colpo_s + colpo_d), 0.05 * sin(2.0 * w + 0.6)))
	rot(p, "corpo", Vector3(1.0 + 2.6 * (colpo_s + colpo_d), 4.0 * sin(w - 0.5), 3.2 * colpo_s - 3.2 * colpo_d))
	rot(p, "collo", Vector3(5.0 * (colpo_s + colpo_d) - 2.0, -3.5 * sin(w - 0.5), -1.5 * lato))
	rot(p, "collo2", Vector3(3.0 * (colpo_s + colpo_d), -2.0 * sin(w - 0.6), 0))
	rot(p, "testa", Vector3(-5.0 * (colpo_s + colpo_d), 4.0 * sin(w + 0.6), 4.0 * lato))
	rot(p, "mandibola", Vector3(8.0 + 6.0 * (colpo_s + colpo_d), 0, 0))
	rot(p, "testa2", Vector3(0, 4.0 * sin(w + 2.0), 3.0 * sin(2.0 * w)))
	p.r[ix["testa2_mascella"]] = Quaternion(_asse_faccia(), 0.15 + 0.1 * sin(w + 1.0))
	for i in 6:
		var f := w + i * 1.9
		rot_b(p, "braccio_%d", i, Vector3(4.0 * sin(f), 0, 4.0 * sin(f + 0.7)))
		rot_b(p, "avambraccio_%d", i, Vector3(7.0 * sin(f - 0.9), 0, 0))
	for j in 3:
		rot(p, "coda_%d" % j, Vector3(0, 7.0 * sin(w - j * 0.8), 0))
	return p


## dove sta ogni zampa nel giro del passo: [punto, inclinazione, quanto pesa a terra]
func _piede_passo(k: String, t: float) -> Array:
	for z in ZAMPE_PASSO:
		if z[0] != k:
			continue
		var ph := fposmod(t - float(z[1]), 1.0)
		var base := _rest_meta(k)
		var davanti := k == "s" or k == "d"
		if davanti:
			base.z += PIEDE_MEZZO
		if ph < APPOGGIO:
			return [base + Vector3(0, 0, PASSO * (0.5 - ph / APPOGGIO)), 0.0, 1.0]
		var u := (ph - APPOGGIO) / (1.0 - APPOGGIO)
		return [base + Vector3(0, 0, PASSO * (-0.5 + _avanza(u))) + Vector3(0, _alza(u) * float(z[2]), 0), _punta(u), _peso_piede(u, 1.0 - APPOGGIO)]
	return [_rest_meta(k), 0.0, 1.0]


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
			return attesa()
		"corona":
			return corona()
		"morso":
			return morso()
		"frusta":
			return spazzata()
		"urlo":
			return urlo()
		"impennata":
			return impennata()
		"morte":
			return morte()
		"riposo":
			return viva([[0.0, nuova()], [0.1, nuova()]], 0.1, {"fermo": true})
	return null


# ------------------------------------------------------------------ peso e inerzia
## Le mosse sono simulate una volta qui e scritte nelle chiavi (in gioco non si calcola niente):
## - il corpo passa per le pose chiave con velocita' continua (niente fermate a ogni posa); una chiave "urto" si
##   raggiunge accelerando come in una caduta e ferma di colpo, una "passa" si attraversa alla massima velocita';
## - le zampe a terra non si muovono: si spostano solo con un passo (staccano, fanno un arco, si posano), e se il corpo
##   sale piu' di quanto arrivano e' il corpo che resta giu';
## - collo, teste, braccia, coda e tentacoli hanno una massa: la loro punta insegue la posa con una molla smorzata nel
##   mondo, quindi restano indietro quando il corpo parte e vanno oltre quando si ferma; i tentacoli pendono;
## - le mani che toccano terra ci restano finche' non si staccano; niente entra nel suolo.
const SIM := 1.0 / 60.0
const FOTO := 2                 # una chiave ogni due passi di simulazione (30 al secondo)
const ORDINE_BRACCIA := [2, 5, 0, 3, 1, 4]      # quando parte ogni braccio, rispetto agli altri
const TESA := 0.978             # una zampa non si stende mai del tutto (il ginocchio scatterebbe)


## quanto in anticipo o in ritardo ogni osso segue la posa (secondi): solo l'intenzione, l'inerzia fa il resto
func ritardo_vivo(nome: String, guida := {}) -> float:
	if guida.has(nome):
		return guida[nome]
	if nome.begins_with("tent_"):
		return 0.04 + (int(nome.get_slice("_", 1)) % 5) * 0.03
	if nome.begins_with("braccio_") or nome.begins_with("avambraccio_") or (nome.begins_with("mano_") and nome.substr(5).is_valid_int()):
		return 0.02 + ORDINE_BRACCIA[int(nome.get_slice("_", 1))] * 0.035
	return {"collo": 0.03, "collo2": 0.05, "testa": 0.07, "mandibola": 0.05, "testa2": 0.08, "testa2_mascella": 0.1,
		"coda_0": 0.05, "coda_1": 0.08, "coda_2": 0.1}.get(nome, 0.0)


## la molla di ogni osso che ha massa: [rapidita (rad/s), smorzamento, angolo massimo dalla posa (gradi), quanto pende]
func _molla(nome: String) -> Array:
	if nome.begins_with("tent_"):
		return [[7.5, 0.6, 40.0, 0.25], [5.5, 0.5, 60.0, 0.5], [4.5, 0.42, 75.0, 0.6]][int(nome.substr(nome.length() - 1))]
	if nome.begins_with("braccio_"):
		return [15.0, 0.85, 22.0, 0.0]
	if nome.begins_with("avambraccio_"):
		return [12.0, 0.7, 32.0, 0.0]
	if nome.begins_with("mano_") and nome.substr(5).is_valid_int():
		return [10.0, 0.55, 45.0, 0.0]
	return {"collo": [18.0, 0.95, 16.0, 0.0], "collo2": [16.0, 0.9, 18.0, 0.0], "testa": [15.0, 0.8, 22.0, 0.0], "mandibola": [15.0, 0.6, 20.0, 0.0],
		"testa2": [11.0, 0.6, 22.0, 0.0], "testa2_mascella": [10.0, 0.45, 22.0, 0.0],
		"coda_0": [9.0, 0.7, 30.0, 0.1], "coda_1": [7.5, 0.6, 40.0, 0.2], "coda_2": [6.5, 0.5, 45.0, 0.25], "mano_coda": [8.0, 0.45, 45.0, 0.2]}.get(nome, [])


func _rv(q: Quaternion) -> Vector3:
	q = q.normalized()
	if q.w < 0.0:
		q = -q
	var a := q.get_angle()
	return Vector3.ZERO if a < 1e-5 else q.get_axis().normalized() * a


func _qv(v: Vector3) -> Quaternion:
	var a := v.length()
	return Quaternion.IDENTITY if a < 1e-6 else Quaternion(v / a, a)


## la curva che passa per [tempo, vettore, tipo]: velocita' continua, senza andare oltre le chiavi. Restituisce i
## coefficienti pronti per _leggi: [tempi, valori, velocita' in arrivo, velocita' in partenza]
func _traccia(chiavi: Array) -> Array:
	var n := chiavi.size()
	var tt := []
	var vv := []
	var mi := []
	var mo := []
	for k in chiavi:
		tt.append(float(k[0]))
		vv.append(k[1])
		mi.append(Vector3.ZERO)
		mo.append(Vector3.ZERO)
	for i in range(1, n - 1):
		var h0: float = tt[i] - tt[i - 1]
		var h1: float = tt[i + 1] - tt[i]
		var d0: Vector3 = (vv[i] - vv[i - 1]) / h0
		var d1: Vector3 = (vv[i + 1] - vv[i]) / h1
		var tipo: String = chiavi[i][2] if chiavi[i].size() > 2 else ""
		var a := Vector3.ZERO
		var b := Vector3.ZERO
		for c in 3:
			if tipo == "urto":
				a[c] = d0[c] * 2.0                                             # caduta: parte ferma, arriva al doppio della media
				b[c] = clampf(a[c] * 0.3, -absf(d1[c]) * 2.5, absf(d1[c]) * 2.5) if a[c] * d1[c] > 0.0 else 0.0      # quello che resta comprime
			elif d0[c] * d1[c] > 0.0:
				a[c] = (h0 + h1) * 3.0 / ((2.0 * h1 + h0) / d0[c] + (h1 + 2.0 * h0) / d1[c])
				if tipo == "passa":
					a[c] = signf(d0[c]) * minf(maxf(absf(d0[c]), absf(d1[c])) * 1.4, 2.8 * minf(absf(d0[c]), absf(d1[c])))
				b[c] = a[c]
		mi[i] = a
		mo[i] = b
	return [tt, vv, mi, mo]


func _leggi(c: Array, t: float) -> Vector3:
	var tt: Array = c[0]
	if t <= tt[0]:
		return c[1][0]
	for i in tt.size() - 1:
		if t <= tt[i + 1]:
			var d: float = tt[i + 1] - tt[i]
			var u: float = (t - tt[i]) / d
			var u2 := u * u
			var u3 := u2 * u
			return c[1][i] * (2.0 * u3 - 3.0 * u2 + 1.0) + c[3][i] * d * (u3 - 2.0 * u2 + u) + c[1][i + 1] * (3.0 * u2 - 2.0 * u3) + c[2][i + 1] * d * (u3 - u2)
	return c[1][-1]


func _gamba(nome: String) -> bool:
	for g in ["zampa_", "stinco_", "mano_zampa", "coscia", "garretto", "piede", "gamba_morto"]:
		if nome.begins_with(g):
			return true
	return nome == "radice"


## una mossa dalle pose chiave. opz: passi, mani, guida, tremito [da, a, gradi], impatto, giro, resta (non torna a riposo)
func viva(chiavi: Array, durata: float, opz := {}) -> Animation:
	var giro: bool = opz.get("giro", false)
	var kk := chiavi
	if giro:
		kk = []
		for g in [-1, 0, 1]:
			for k in chiavi:
				var c: Array = k.duplicate()
				c[0] = float(k[0]) + g * durata
				kk.append(c)
	var tracce := {}
	for b in nomi.size():
		if _gamba(nomi[b]):
			continue
		var l := []
		for k in kk:
			var c := [k[0], _rv(k[1].r.get(b, Quaternion.IDENTITY))]
			if k.size() > 2:
				c.append(k[2])
			l.append(c)
		tracce[b] = _traccia(l)
	var lc := []
	for k in kk:
		var c := [k[0], k[1].p.get(ix["corpo"], Vector3.ZERO)]
		if k.size() > 2:
			c.append(k[2])
		lc.append(c)
	var tc := _traccia(lc)
	var guida: Dictionary = opz.get("guida", {})
	var rit := {}
	for b in tracce:
		rit[b] = ritardo_vivo(nomi[b], guida)
	return _cuoci(func(t: float) -> Dictionary:
		var p := nuova()
		for b in tracce:
			p.r[b] = _qv(_leggi(tracce[b], t - float(rit[b])))
		p.p[ix["corpo"]] = _leggi(tc, t)
		return p, durata, opz)


func _avanza(u: float) -> float:      # lo stacco e' lento, l'arrivo frena appena prima di toccare
	return u * u * u * (u * (u * 6.0 - 15.0) + 10.0) * 0.6 + u * u * (3.0 - 2.0 * u) * 0.4


func _alza(u: float) -> float:
	return pow(sin(PI * pow(u, 0.82)), 1.2)


func _punta(u: float) -> float:      # prima si solleva il tallone, poi la punta si alza per posarsi
	return 0.62 * sin(TAU * u) * (1.0 - u * 0.45)


## quanto una zampa in volo trattiene gia' il corpo: subito dopo lo stacco e subito prima di posarsi
func _peso_piede(u: float, durata: float) -> float:
	var m := minf(0.3 / maxf(durata, 0.01), 0.45)
	return maxf(1.0 - smoothstep(0.0, m, u), smoothstep(1.0 - m, 1.0, u))


var _tr_piedi := {}


## [punto, inclinazione, peso a terra] della zampa k al tempo t
func _piede(passi: Dictionary, k: String, t: float) -> Array:
	var dov := _rest_meta(k)
	for n in (passi.get(k, []) as Array).size():
		var s: Array = passi[k][n]
		if t <= s[0]:
			break
		if t < s[1]:
			var u: float = (t - s[0]) / (s[1] - s[0])
			var w := _peso_piede(u, s[1] - s[0])
			if s.size() > 4:      # in aria per punti dati
				var chiave := "%s%d" % [k, n]
				if not _tr_piedi.has(chiave):
					var a := [[s[0], dov]]
					var b := [[s[0], Vector3.ZERO]]
					for v in s[4]:
						a.append([v[0], v[1]])
						b.append([v[0], Vector3(v[2], 0, 0)])
					a.append([s[1], s[2], "urto"])
					b.append([s[1], Vector3.ZERO])
					a.append([s[1] + 1.0, s[2]])
					_tr_piedi[chiave] = [_traccia(a), _traccia(b)]
				return [_leggi(_tr_piedi[chiave][0], t), _leggi(_tr_piedi[chiave][1], t).x, w]
			return [dov.lerp(s[2], _avanza(u)) + Vector3(0, _alza(u) * float(s[3]), 0), _punta(u), w]
		dov = s[2]
	return [dov, 0.0, 1.0]


const GAMBE := {"s": ["zampa_s", "stinco_s", "mano_zampa_s"], "d": ["zampa_d", "stinco_d", "mano_zampa_d"],
	"cane": ["coscia", "garretto", "piede"], "morto": ["gamba_morto", "stinco_morto", "piede_morto"]}


## il corpo non sale oltre quello che le zampe a terra permettono
func _ancora(p: Dictionary, piedi: Dictionary) -> void:
	var c: int = ix["corpo"]
	var b := Basis(p.r.get(c, Quaternion.IDENTITY))
	var o: Vector3 = (perno[c] as Vector3) + p.p.get(c, Vector3.ZERO)
	for giro in 14:
		for k in GAMBE:
			var g: Array = GAMBE[k]
			var lung: float = ((perno[ix[g[1]]] as Vector3) - perno[ix[g[0]]]).length() + ((perno[ix[g[2]]] as Vector3) - perno[ix[g[1]]]).length()
			var v: Vector3 = o + b * ((perno[ix[g[0]]] as Vector3) - perno[c]) - piedi[k][0]
			var troppo := v.length() - lung * TESA
			if troppo > 0.0:
				o -= v.normalized() * troppo * float(piedi[k][2])
	p.p[c] = o - (perno[c] as Vector3)


## un riferimento con un asse lungo a e l'altro lungo b (la normale al piano del gomito, che non si ribalta mai)
func _telaio(a: Vector3, b: Vector3) -> Basis:
	var x := a.normalized()
	var y := (b - x * b.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


## due ossa: la punta su meta, il gomito verso pd (perpendicolare alla linea spalla-meta). Parte dall'orientamento dato
## (g1, g2) e gira ossa e piano del gomito insieme: nessun osso si attorciglia o si ribalta
func _piega(p: Dictionary, n: Array, meta: Vector3, pd: Vector3, gp: Transform3D, spalla: Vector3, g1: Basis, g2: Basis, pd0: Vector3) -> void:
	var u1: Vector3 = (perno[ix[n[1]]] as Vector3) - perno[ix[n[0]]]
	var u2: Vector3 = (perno[ix[n[2]]] as Vector3) - perno[ix[n[1]]]
	var l1 := u1.length()
	var l2 := u2.length()
	var dv := meta - spalla
	var d := clampf(dv.length(), absf(l1 - l2) + 0.05, (l1 + l2) * 0.995)
	var ax := dv.normalized()
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var e := ax * a + pd * sqrt(maxf(l1 * l1 - a * a, 0.0))
	var t := ax * d
	var no := ax.cross(pd)
	var no0 := (g1 * u1 + g2 * u2).normalized().cross(pd0)
	var n1 := _telaio(e, no) * _telaio(g1 * u1, no0).inverse() * g1
	var n2 := _telaio(t - e, no) * _telaio(g2 * u2, no0).inverse() * g2
	p.r[ix[n[0]]] = (gp.basis.inverse() * n1).get_rotation_quaternion()
	p.r[ix[n[1]]] = (n1.inverse() * n2).get_rotation_quaternion()


## una zampa: il ginocchio resta dalla sua parte rispetto al corpo (quella che ha a riposo)
func _zampa(p: Dictionary, n: Array, meta: Vector3) -> void:
	var gp: Transform3D = globali(p)[genitore[ix[n[0]]]]
	var a: Vector3 = perno[ix[n[0]]]
	var b: Vector3 = perno[ix[n[1]]]
	var c: Vector3 = perno[ix[n[2]]]
	var ax0 := (c - a).normalized()
	var pd0 := ((b - a) - ax0 * (b - a).dot(ax0)).normalized()
	var spalla := gp * (a - (perno[genitore[ix[n[0]]]] as Vector3))
	var ax := (meta - spalla).normalized()
	# il piano del ginocchio gira con la zampa (stessa rotazione che porta la linea a riposo su quella di adesso)
	var az := gp.basis * ax0
	var pd := Quaternion(az, ax) * (gp.basis * pd0)
	_piega(p, n, meta, (pd - ax * pd.dot(ax)).normalized(), gp, spalla, gp.basis, gp.basis, gp.basis * pd0)


var _giro_b := {}


## un braccio della corona verso terra: da come sta adesso (w = 0) al gomito alto da zampa di ragno (w = 1)
func _braccio_giu(p: Dictionary, i: int, meta: Vector3, w: float) -> void:
	var n := braccio(i)
	var g := globali(p)
	var gp: Transform3D = g[genitore[ix[n[0]]]]
	var g1: Transform3D = g[ix[n[0]]]
	var g2: Transform3D = g[ix[n[1]]]
	var mano0: Vector3 = (g[ix[n[2]]] as Transform3D).origin
	var ax0 := (mano0 - g1.origin).normalized()
	var pd0 := g2.origin - g1.origin
	pd0 = (pd0 - ax0 * pd0.dot(ax0)).normalized()
	var ax := (meta - g1.origin).normalized()
	var pd1 := Quaternion(ax0, ax) * pd0
	pd1 = (pd1 - ax * pd1.dot(ax)).normalized()
	var fu := meta - g1.origin
	fu.y = 0.0
	fu = fu.normalized() if fu.length() > 0.15 else fuori(i)
	var su := Vector3.UP + fu * 0.3
	su = (su - ax * su.dot(ax))
	var ang := 0.0
	if su.length() > 0.05:
		ang = pd1.signed_angle_to(su.normalized(), ax)
	if _giro_b.has(i):
		ang = float(_giro_b[i]) + clampf(wrapf(ang - float(_giro_b[i]), -PI, PI), -0.12, 0.12)
	_giro_b[i] = ang
	_piega(p, n, meta, pd1.rotated(ax, ang * w), gp, g1.origin, g1.basis, g2.basis, pd0)


## la piu' piccola rotazione (gradi attorno a X, da 0 a massimo) che soddisfa "va bene": continua, niente gradini
func _rialza(p: Dictionary, nome: String, segno: float, massimo: float, ok: Callable) -> void:
	if ok.call():
		return
	var i: int = ix[nome]
	var base: Quaternion = p.r.get(i, Quaternion.IDENTITY)
	var a := 0.0
	var b := massimo
	for k in 9:
		var m := (a + b) * 0.5
		p.r[i] = base * Quaternion(Vector3.RIGHT, deg_to_rad(m) * segno)
		if ok.call():
			b = m
		else:
			a = m
	p.r[i] = base * Quaternion(Vector3.RIGHT, deg_to_rad(b) * segno)


## quello che si aggiunge a ogni fotogramma scritto: mani a terra, muso e coda fuori dal suolo, zampe
func _appoggi(p: Dictionary, piedi: Dictionary, mani: Dictionary, t: float) -> void:
	var y0: float = (perno[ix["mano_coda"]] as Vector3).y
	_rialza(p, "coda_0", 1.0, 80.0, func() -> bool: return dove(p, "mano_coda").y >= y0 - 0.05)
	var hb := Basis.from_euler(Vector3(0.55, 0.3, 0.4))
	var jb := hb * Basis(Vector3.RIGHT, 0.85) * Basis(Vector3.FORWARD, 0.25)
	var muso := CosaPezzi.HC + hb * Vector3(0, -0.12, 1.0) - (perno[ix["testa"]] as Vector3)
	var punta_m := CosaPezzi.HC + hb * Vector3(0, -0.22, 0.0) + jb * Vector3(0, 0.02, 0.9) - (perno[ix["mandibola"]] as Vector3)
	_rialza(p, "collo", -1.0, 75.0, func() -> bool:
		var g := globali(p)
		return minf(((g[ix["testa"]] as Transform3D) * muso).y, ((g[ix["mandibola"]] as Transform3D) * punta_m).y) >= 0.22)
	for i in mani:
		var m: Array = mani[i]
		var w := smoothstep(m[0] - 0.6, m[0], t) * (1.0 - smoothstep(m[1], m[1] + 0.7, t))
		if w <= 0.0:
			continue
		var qui := dove(p, "mano_%d" % i)
		# un arco attorno alla spalla, non una linea dritta (il braccio si ripiegherebbe su se' stesso)
		var sp := dove(p, "braccio_%d" % i)
		var a0: Vector3 = qui - sp
		var a1: Vector3 = (m[2] as Vector3) - sp
		var meta: Vector3 = sp + a0.normalized().slerp(a1.normalized(), w) * lerpf(a0.length(), a1.length(), w)
		_braccio_giu(p, i, meta, w)
	for k in GAMBE:
		var g: Array = GAMBE[k]
		_zampa(p, g, piedi[k][0])
		orienta(p, g[2], Basis(Vector3.RIGHT, piedi[k][1]))


func _cuoci(bersaglio: Callable, durata: float, opz := {}) -> Animation:
	_tr_piedi.clear()
	_giro_b.clear()
	var giro: bool = opz.get("giro", false)
	var passi: Dictionary = opz.get("passi", {})
	var mani: Dictionary = opz.get("mani", {})
	var tremito: Array = opz.get("tremito", [])
	var spegni: Array = opz.get("spegni", [])      # la vita se ne va (la morte)
	var fermo: bool = opz.get("fermo", false)
	var resta: bool = opz.get("resta", false)
	# la punta di ogni osso con la molla: il figlio sulla catena, o il proseguimento dell'osso
	var punta := {}
	var molle := {}
	var terra := []      # i tentacoli che strisciano: [osso alla carne, osso a terra]
	for b in nomi.size():
		var m := _molla(nomi[b])
		if m.is_empty():
			continue
		molle[b] = m
		var figlio := -1
		for c in range(b + 1, nomi.size()):
			if genitore[c] == b and not str(nomi[c]).ends_with("mascella") and nomi[c] != "mandibola":
				figlio = c
				break
		punta[b] = (perno[figlio] as Vector3) - perno[b] if figlio >= 0 else ((perno[b] as Vector3) - perno[genitore[b]]).normalized() * 0.7
		if nomi[b] == "mandibola" or nomi[b] == "testa":
			punta[b] = Basis.from_euler(Vector3(0.55, 0.3, 0.4)) * Vector3(0, -0.1, 0.9)
		elif nomi[b] == "testa2" or nomi[b] == "testa2_mascella":
			punta[b] = Vector3(0.5, 0.1, 0.3)
		if str(nomi[b]).begins_with("tent_") and str(nomi[b]).ends_with("_1") and genitore[b] == 0:
			terra.append([b - 1, b])
			punta[b - 1] = (perno[b] as Vector3) - perno[b - 1]
	var a_terra := {}
	for z in terra:
		a_terra[z[0]] = z[1]
	var pos := {}
	var vel := {}
	var dir_p := {}
	var pos_t := {}
	var vel_t := {}
	var giri := 3 if giro else 1      # in un giro continuo si tiene il terzo: la fine torna uguale all'inizio
	var n := int(roundf(durata / SIM))
	var samples := []
	var inizio := -24 if not giro else 0      # un attimo fermo prima, che le molle siano a riposo
	for s in range(inizio, n * giri + 1):
		var t := float(s) * SIM
		var tl := fposmod(t, durata) if giro else maxf(t, 0.0)
		var p: Dictionary = bersaglio.call(tl)
		var env := 1.0 if giro else smoothstep(0.0, 0.6, tl) * (1.0 if resta else smoothstep(0.0, 0.8, durata - tl))
		if spegni.size() == 2:
			env *= 1.0 - smoothstep(spegni[0], spegni[1], tl)
		if fermo:
			env = 0.0
		for b in p.r.keys():
			var v := _vita(nomi[b], tl, durata if giro else 0.0) * env * 0.7
			if tremito.size() == 3 and (nomi[b] in ["collo", "testa", "mandibola", "testa2_mascella"] or str(nomi[b]).begins_with("avambraccio")):
				var e := smoothstep(tremito[0], tremito[0] + 0.3, tl) * (1.0 - smoothstep(tremito[1] - 0.4, tremito[1], tl))
				v += Vector3(sin(tl * 41.0 + b * 1.7), sin(tl * 33.0 + b * 2.9), sin(tl * 37.0 + b)) * float(tremito[2]) * e
			if v != Vector3.ZERO:
				p.r[b] = (p.r[b] as Quaternion) * Quaternion.from_euler(v * PI / 180.0)
		var piedi := {}
		for k in GAMBE:
			piedi[k] = _piede_passo(k, tl / durata) if opz.has("cammina") else _piede(passi, k, tl)
		_ancora(p, piedi)
		# le parti con una massa
		var g: Array = []
		for i in nomi.size():
			var gp: Transform3D = Transform3D.IDENTITY if genitore[i] < 0 else g[genitore[i]]
			var loc := Transform3D(Basis(p.r.get(i, Quaternion.IDENTITY)), rl(i) + p.p.get(i, Vector3.ZERO))
			var gt := gp * loc
			if molle.has(i) and not fermo:
				var m: Array = molle[i]
				var d: Vector3 = gt.basis * (punta[i] as Vector3)
				var lung := d.length()
				if a_terra.has(i):
					# il pezzo steso a terra: resta dov'e' finche' il tentacolo basta, poi viene trascinato (non si allunga)
					var j: int = a_terra[i]
					var riposo: Vector3 = perno[j]
					var a: Vector3 = riposo - gt.origin
					var massimo := (punta[i] as Vector3).length() * 1.06
					var meta := riposo if a.length() <= massimo else gt.origin + a.normalized() * massimo
					if not pos_t.has(j):
						pos_t[j] = meta
						vel_t[j] = Vector3.ZERO
					vel_t[j] += ((meta - pos_t[j]) * 90.0 - vel_t[j] * 15.0) * SIM
					pos_t[j] += vel_t[j] * SIM
					var e: Vector3 = pos_t[j] - gt.origin
					if e.length() > massimo:
						pos_t[j] = gt.origin + e.normalized() * massimo
					pos_t[j].y = maxf(pos_t[j].y, 0.06)
					p.p[j] = pos_t[j] - riposo
					d = (pos_t[j] - gt.origin).normalized() * lung
				elif float(m[3]) > 0.0:
					# pende: una parte della direzione resta quella del mondo, e se il corpo si alza cade verso il basso
					var fermo_d: Vector3 = (punta[i] as Vector3)
					d = (d.lerp(fermo_d, m[3])).normalized() * lung
					if genitore[i] == 0:
						d = (d + Vector3.DOWN * clampf(gt.origin.y - (perno[i] as Vector3).y, 0.0, 2.0) * lung * 0.9).normalized() * lung
				var meta_p := gt.origin + d
				if nomi[i] != "mano_coda":
					meta_p.y = maxf(meta_p.y, 0.06)
				if not pos.has(i):
					pos[i] = meta_p
					vel[i] = Vector3.ZERO
				var w: float = m[0]
				for sub in 2:
					vel[i] += ((meta_p - pos[i]) * w * w - vel[i] * 2.0 * float(m[1]) * w) * SIM * 0.5
					pos[i] += vel[i] * SIM * 0.5
				if pos[i].y < 0.06 and nomi[i] != "mano_coda":
					pos[i].y = 0.06
					vel[i] = Vector3(vel[i].x * 0.6, 0.0, vel[i].z * 0.6)
				var ds: Vector3 = (pos[i] - gt.origin).normalized()
				var dm := (meta_p - gt.origin).normalized()
				var ang := dm.angle_to(ds)
				var lim := deg_to_rad(m[2])
				if ang > 1e-4:
					# al limite si ferma in modo morbido
					var tieni := lim * tanh(ang / lim)
					ds = dm.slerp(ds, tieni / ang) if ang < 3.1 else dm
				if dir_p.has(i):      # la carne e' pesante: oltre una certa velocita' resta indietro
					var prima: Vector3 = dir_p[i]
					var fatto := prima.angle_to(ds)
					var puo := deg_to_rad(460.0) * SIM
					if fatto > puo and fatto < 3.1:
						ds = prima.slerp(ds, puo / fatto).normalized()
				dir_p[i] = ds
				pos[i] = gt.origin + ds * lung
				var orig: Vector3 = (gt.basis * (punta[i] as Vector3)).normalized()
				if orig.dot(ds) > -0.999:
					gt.basis = Basis(Quaternion(orig, ds)) * gt.basis
				p.r[i] = (gp.basis.inverse() * gt.basis).get_rotation_quaternion()
			g.append(gt)
		var da := n * (giri - 1)
		if s >= da and s >= 0 and (s - da) % FOTO == 0:
			_appoggi(p, piedi, mani, tl if not giro else fposmod(tl, durata))
			samples.append([t - da * SIM, p])
			_controlla(p, piedi, mani, tl)
	if not giro and not resta and not fermo:      # l'ultimo mezzo secondo rientra esatto nel riposo
		for sm in samples:
			var k := smoothstep(durata - 0.6, durata, sm[0])
			if k <= 0.0:
				continue
			for b in sm[1].r:
				if not _gamba(nomi[b]):
					sm[1].r[b] = (sm[1].r[b] as Quaternion).slerp(Quaternion.IDENTITY, k)
			for b in sm[1].p:
				sm[1].p[b] = (sm[1].p[b] as Vector3).lerp(Vector3.ZERO, k)
			var fermi := {}
			for q in GAMBE:
				fermi[q] = _piede(passi, q, sm[0])
			_appoggi(sm[1], fermi, {}, sm[0])
	if giro:
		samples[-1] = [durata, samples[0][1]]
	var an := animazione(samples, durata, giro)
	if opz.has("impatto"):
		an.set_meta("impatto", opz["impatto"])          # quando arriva l'arma: scossa, polvere, danno
	print("COSA cotta %.1f s: zampa a terra fuori posto max %.3f, mano a terra max %.3f, scatti: %s" % [durata, _err[0], _err[1], _err[2]])
	_err = [0.0, 0.0, {}, {}]
	return an


var _err := [0.0, 0.0, {}, {}]      # zampe, mani, ossa che girano oltre 700 gradi/s, posa di prima


## misura la mossa mentre si scrive: quanto le zampe e le mani appoggiate mancano il loro punto, e gli scatti
func _controlla(p: Dictionary, piedi: Dictionary, mani: Dictionary, t: float) -> void:
	for k in GAMBE:
		if float(piedi[k][2]) >= 1.0:
			_err[0] = maxf(_err[0], dove(p, GAMBE[k][2]).distance_to(piedi[k][0]))
	for i in mani:
		if t >= mani[i][0] and t <= mani[i][1]:
			_err[1] = maxf(_err[1], dove(p, "mano_%d" % i).distance_to(mani[i][2]))
	for b in p.r:
		if _err[3].has(b):
			var v := rad_to_deg((_err[3][b] as Quaternion).angle_to(p.r[b])) / (SIM * FOTO)
			if v > 700.0 and v > float((_err[2].get(nomi[b], [0.0]) as Array)[0]):
				_err[2][nomi[b]] = [roundf(v), snappedf(t, 0.01)]
	_err[3] = p.r.duplicate()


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


# ------------------------------------------------------------------ chiavi
## scrive i fotogrammi [tempo, posa] nelle tracce; tiene solo le chiavi che servono (le altre si ricavano dalle vicine)
func animazione(chiavi: Array, durata: float, giro := false) -> Animation:
	var an := Animation.new()
	an.length = durata
	an.loop_mode = Animation.LOOP_LINEAR if giro else Animation.LOOP_NONE
	for b in nomi.size():      # sempre tutte le ossa: passando da una mossa all'altra nessuna resta indietro
		if b == 0:
			continue
		var t := an.add_track(Animation.TYPE_ROTATION_3D)
		an.track_set_path(t, NodePath("Scheletro:" + nomi[b]))
		an.track_set_interpolation_type(t, Animation.INTERPOLATION_LINEAR)
		var q := []
		for k in chiavi:
			q.append((k[1].r.get(b, Quaternion.IDENTITY) as Quaternion).normalized())
		var tol := deg_to_rad(0.08 if _gamba(nomi[b]) or nomi[b] == "corpo" else 0.25)
		for i in _essenziali(chiavi, func(i: int, j: int, m: int, f: float) -> bool:
				return (q[i] as Quaternion).slerp(q[j], f).angle_to(q[m]) <= tol):
			an.rotation_track_insert_key(t, chiavi[i][0], q[i])
	var mobili := [ix["corpo"]]
	for b in nomi.size():
		if genitore[b] == 0 and str(nomi[b]).begins_with("tent_"):
			mobili.append(b)
	for b in mobili:
		var t := an.add_track(Animation.TYPE_POSITION_3D)
		an.track_set_path(t, NodePath("Scheletro:" + nomi[b]))
		an.track_set_interpolation_type(t, Animation.INTERPOLATION_LINEAR)
		var v := []
		for k in chiavi:
			v.append(rl(b) + k[1].p.get(b, Vector3.ZERO))
		for i in _essenziali(chiavi, func(i: int, j: int, m: int, f: float) -> bool:
				return (v[i] as Vector3).lerp(v[j], f).distance_to(v[m]) <= 0.003):
			an.position_track_insert_key(t, chiavi[i][0], v[i])
	return an


## gli indici delle chiavi da tenere: si salta avanti finche' tutte quelle in mezzo si ricostruiscono (va_bene)
func _essenziali(chiavi: Array, va_bene: Callable) -> Array:
	var tieni := [0]
	var i := 0
	var ultimo := chiavi.size() - 1
	while i < ultimo:
		var j := i + 1
		while j < ultimo and j - i < 20:
			var prova := j + 1
			var ok := true
			for m in range(i + 1, prova):
				if not va_bene.call(i, prova, m, (float(chiavi[m][0]) - float(chiavi[i][0])) / (float(chiavi[prova][0]) - float(chiavi[i][0]))):
					ok = false
					break
			if not ok:
				break
			j = prova
		tieni.append(j)
		i = j
	return tieni
