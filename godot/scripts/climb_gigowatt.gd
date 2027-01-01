extends "res://scripts/climb_hunchback.gd"
## GIGOWATT, LA CAMPANA (2 dic): un colosso che pende con quattro catene dalla trave della cella campanaria. La campana
## annerita e' il torace; sotto, gambe lunghe e snodate con i piedi ad artigli piantati sul bordo del tetto; braccia
## sottili con mani a tre artigli che non toccano mai il tetto; il batacchio pende dalla bocca e pulsa come un cuore;
## una corona di occhi pallidi; quattro isolatori di vetro reggono le catene (i punti deboli); l'asta del parafulmine.
## Le forme e i materiali sono quelli della figura approvata (superfici sfaccettate, climb_hunchback.gd). Le ossa di
## braccia e gambe hanno lunghezza fissa: si orientano col gomito e col ginocchio, non si allungano mai.
## Unita' della vetta; le regole (dove sta il corpo, cosa fa) sono in climb_boss.gd.

const THIGH := 94.0
const SHIN := 98.0
const ANCHORS := [Vector3(-100.0, 336.0, -80.0), Vector3(100.0, 336.0, -80.0), Vector3(-44.0, 336.0, -80.0), Vector3(44.0, 336.0, -80.0)]
const LINK_K := 2.4             # le maglie delle catene, ingrandite
const LINK_STEP := 15.0
const PER_CHAIN := 18
const ARC_BITS := 28

var bell_node: Node3D
var clapper: Node3D
var legs: Array = []            # [{thigh, shin, foot}]
var foot_support: Array = [[], []] # vertici locali reali del piede per il contatto col pavimento
var insulators: Array = []      # [{whole, stub, mat}]
var chains: Array = []          # [[maglie]]
var arcs: Array = []
var heart_mat: StandardMaterial3D
var heart_light: OmniLight3D
var flash_light: OmniLight3D
var rod_mat: StandardMaterial3D
var eye_mats: Array = []
var flash := 0.0
var next_flash := 2.0
var rod_tip_at := Vector3.ZERO
var collision_xf := Transform3D.IDENTITY     # trasformazione usata nel frame corrente (prove collisioni)


## IL PASSAGGIO A GODOT (4 dic): il modello e le mosse stanno nella scena SCENE, da aprire nell'editor di Godot; ogni
## mossa e' un'animazione di TUTTO il modello nella timeline (nodo "Mosse", libreria MOSSE: corpo-campana, batacchio,
## gambe, braccia, occhi, cuore), registrata il 4 dic dai vecchi movimenti calcolati (ora tolti). Nel codice resta il
## gameplay e cio' che dipende dal duello: catene e isolatori (si rompono), asta che si carica, lampi, segno del bersaglio.
const USURA := {"iron": 1.0, "gbronze": 0.8, "gverd": 0.4, "limb": 0.4, "claw": 0.25}      # quanta ruggine e sporco (0 = nessuna)
const SCENE := "res://scenes/gigowatt/gigowatt.tscn"
const MOSSE := "res://scenes/gigowatt/mosse.tres"
const ARM_BLEND := 0.25          # secondi di dissolvenza fra una mossa e l'altra
const HOLD := 120.0              # quanto resta ferma sull'ultima posa una mossa finita (piu' di ogni stato del duello)
## le mosse che durano quanto dicono le regole: in fase 2 vanno piu' veloci
const SCALED := ["slam_tel", "sweep", "toll_tel", "open"]
## nella scena: Gigowatt > corpo (dove lo mettono le regole: e' li' che si colpisce) > mira (si gira verso Kilgore) >
## campana (la mossa della timeline, relativa al corpo). Le braccia stanno dentro la campana.
const BELL_PATH := "corpo/mira/campana"
const FOOT_TARGET := "piede_bersaglio_%d"      # i bersagli dei piedi (Marker3D animati nella timeline, sul tetto)
var foot_targets: Array = []
const CROWN := Vector3(0.0, 120.0, 0.0)      # attorno alla corona si inclina e si gira
var corpo: Node3D
var mira: Node3D
var look_f := 0.0                # lo sguardo verso Kilgore, ammorbidito come il resto dell'inclinazione
var look_v := 0.0
var mosse: AnimationPlayer
var arm_clip := ""
var blend_left := 0.0            # quanto manca alla fine della dissolvenza in corso


func build(parent: Node3D, scale_v: float) -> Node3D:
	v = scale_v
	model_name = "gigowatt_campana"
	return _load_scene(parent)


## il modello dalla scena di Godot: si ritrovano i pezzi per nome, i materiali vivi, e si aggiungono le parti mobili
func _load_scene(parent: Node3D) -> Node3D:
	var root: Node3D = (load(SCENE) as PackedScene).instantiate()
	root.name = "Gigowatt"
	parent.add_child(root)
	rig_root = root
	GigowattDettaglio.applica(root)      # mesh con piu' poligoni (scenes/gigowatt/dettaglio/), stesse ossa e stesse mosse
	var live := {}
	var queue: Array = [root]
	while not queue.is_empty():
		var n: Node = queue.pop_back()
		queue.append_array(n.get_children())
		if n is MeshInstance3D and n.has_meta("mat"):
			var key := str(n.get_meta("mat"))
			live[key] = materials[_material(key.get_slice("|", 0), int(key.get_slice("|", 1)))]
	SceneBake.live_materials(root, live)
	for key: String in materials:      # metallo vecchio: ruggine, graffi e sporco, piu' sul ferro e sul bronzo che sul cuoio
		if materials[key] is ShaderMaterial and USURA.has(key.get_slice("|", 0)):
			(materials[key] as ShaderMaterial).set_shader_parameter("usura", USURA[key.get_slice("|", 0)])
	torus(Vector3.ZERO, Basis.IDENTITY, 5.0, 1.6, "iron", 9, 5)
	var sample := _flush(root, "maglia")
	link_mesh = (sample.get_child(0) as MeshInstance3D).mesh
	sample.free()
	corpo = root.get_node("corpo")
	mira = corpo.get_node("mira")
	bell_node = root.get_node(BELL_PATH)
	clapper = bell_node.get_node("batacchio")
	rod_mat = _first_mat(bell_node.get_node("asta_vetri"))
	heart_mat = _first_mat(clapper.get_node("cuore"))
	heart_light = clapper.get_node("luce_cuore")
	flash_light = root.get_node("lampo")
	mask_eyes.clear()
	eye_mats.clear()
	var n2 := 0
	while bell_node.has_node("occhio_%d" % n2):
		var e: MeshInstance3D = bell_node.get_node("occhio_%d" % n2)
		mask_eyes.append(e)
		eye_mats.append(e.material_override)
		n2 += 1
	insulators.clear()
	for i in ClimbBoss.INS_N:
		var whole: Node3D = bell_node.get_node("isolatore_%d" % i)
		insulators.append({"whole": whole, "stub": bell_node.get_node("moncone_%d" % i), "mat": _first_mat(whole)})
	legs.clear()
	arms.clear()
	for i in 2:
		var thigh: Node3D = bell_node.get_node("coscia_%d" % i)      # le gambe sono attaccate al corpo
		var shin: Node3D = thigh.get_node("stinco_%d" % i)
		var made := {"thigh": thigh, "shin": shin, "foot": shin.get_node("piede_%d" % i)}
		var support := PackedVector3Array()
		for child in (made["foot"] as Node3D).get_children():
			if child is MeshInstance3D:
				support.append_array((child as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		foot_support[i] = _radi(support)
		legs.append(made)
		var upper: Node3D = bell_node.get_node("omero_%d" % i)
		var fore: Node3D = upper.get_node("avambraccio_%d" % i)
		arms.append({"upper": upper, "fore": fore, "hand": fore.get_node("mano_%d" % i), "links": []})
	foot_targets = [root.get_node(FOOT_TARGET % 0), root.get_node(FOOT_TARGET % 1)]
	mosse = root.get_node("Mosse")
	mosse.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	# quando una mossa finisce Godot la toglie, e la dissolvenza verso la successiva partiva da niente: il corpo saltava
	# (il fulmine dura 0,1 s, meno della dissolvenza). Qui le mosse senza "_ciclo" restano ferme sull'ultima posa finche'
	# le regole non passano alla mossa dopo (la posa e' la stessa: cambia solo quanto dura il fermo).
	for lib_name in mosse.get_animation_library_list():
		var lib := mosse.get_animation_library(lib_name)
		for clip_name in lib.get_animation_list():
			var clip := lib.get_animation(clip_name)
			if clip.loop_mode == Animation.LOOP_NONE and clip.length > 0.01 and not lib.has_animation(clip_name + "_ciclo") and not clip.has_meta("hold"):
				clip.set_meta("hold", clip.length)
				clip.length += HOLD
			for i in 2:
				_steady_roll(clip, root, "%s/omero_%d" % [BELL_PATH, i], "%s/omero_%d/avambraccio_%d" % [BELL_PATH, i, i])
			_same_hemisphere(clip, root)

	_chains(root)
	big_bell = Node3D.new()
	big_bell.name = "campana_grande"
	root.add_child(big_bell)
	body = bell_node
	head = bell_node
	inner_eyes = []
	_weak_ring(root)
	_luci(root)
	return root


## i soli vertici che possono toccare terra: i piu' bassi di ogni casella della pianta del piede
static func _radi(verts: PackedVector3Array) -> PackedVector3Array:
	var box := AABB(verts[0], Vector3.ZERO)
	for p in verts:
		box = box.expand(p)
	var best := {}
	for p in verts:
		for ax: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			var q := (p - box.position) / box.size.max(Vector3.ONE * 0.0001) * 4.0
			var key := [ax, int(q.x) if ax.x == 0.0 else -1, int(q.y) if ax.y == 0.0 else -1, int(q.z) if ax.z == 0.0 else -1]
			if not best.has(key) or p.dot(ax) > (best[key] as Vector3).dot(ax):
				best[key] = p
	var out := {}
	for key in best:
		out[best[key]] = true
	return PackedVector3Array(out.keys())


## Una rotazione q e la sua opposta -q sono la stessa posa, ma nelle dissolvenze fra due mosse si sommano: se una mossa
## ha q e l'altra -q, a meta' strada il braccio fa un giro intero (la mano descriveva un cerchio di 180 gradi all'inizio
## del fulmine). Si sceglie per ogni chiave il segno vicino alla posa ferma della scena, e fra una chiave e la
## successiva quello piu' vicino alla precedente: le pose restano identiche.
static func _same_hemisphere(clip: Animation, root: Node) -> void:
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var node := root.get_node_or_null(NodePath(str(clip.track_get_path(track)).get_slice(":", 0))) as Node3D
		var ref := node.quaternion if node != null else Quaternion.IDENTITY
		for key in clip.track_get_key_count(track):
			var q: Quaternion = clip.track_get_key_value(track, key)
			if q.dot(ref) < 0.0:
				clip.track_set_key_value(track, key, -q)
				q = -q
			ref = q


## L'omero e' un osso lungo x: girato di 180 gradi sul suo asse punta nello stesso posto. Nelle mosse del fulmine e'
## registrato cosi' rispetto all'attesa, e nella dissolvenza il braccio si avvitava (mano e avambraccio facevano mezzo
## giro). Per ogni chiave si sceglie il verso piu' vicino alla posa ferma (e poi alla chiave prima) e si compensa
## l'avambraccio nella stessa chiave: avambraccio e mano restano esattamente dove li mette la mossa.
static func _steady_roll(clip: Animation, root: Node, upper_path: String, fore_path: String) -> void:
	var up_track := clip.find_track(NodePath(upper_path), Animation.TYPE_ROTATION_3D)
	var fore_track := clip.find_track(NodePath(fore_path), Animation.TYPE_ROTATION_3D)
	if up_track < 0 or fore_track < 0:
		return
	var turn := Quaternion(Vector3.RIGHT, PI)
	var node := root.get_node_or_null(upper_path) as Node3D
	var ref := node.quaternion if node != null else Quaternion.IDENTITY
	for key in clip.track_get_key_count(up_track):
		var q: Quaternion = clip.track_get_key_value(up_track, key)
		var turned := q * turn
		if absf(turned.dot(ref)) > absf(q.dot(ref)):
			var at := clip.track_get_key_time(up_track, key)
			var fk := clip.track_find_key(fore_track, at, Animation.FIND_MODE_APPROX)
			if fk >= 0:
				clip.track_set_key_value(up_track, key, turned)
				clip.track_set_key_value(fore_track, fk, turn.inverse() * (clip.track_get_key_value(fore_track, fk) as Quaternion))
				q = turned
		ref = q


## dove le regole mettono il corpo (in unita' del duello): li' stanno isolatori, cuore e punti da colpire
static func rules_xf(b: ClimbBoss) -> Transform3D:
	return Transform3D(b.body_basis(), b.body_origin())


## lo sguardo voluto: si gira un poco verso Kilgore
static func look_of(b: ClimbBoss, o: Vector3) -> float:
	return clampf(atan2(float(b.p["x"]) - o.x, float(b.p["z"]) - o.z), -0.5, 0.5) * 0.35


## la stessa molla dell'inclinazione, solo per lo sguardo (la molla e' lineare: le due parti si sommano esatte)
func _spring_look(want: float, dt: float) -> void:
	if dt >= 0.5:
		look_f = want
		look_v = 0.0
		return
	var steps := clampi(ceili(dt / 0.016), 1, 8)
	var h := dt / steps
	for _k in steps:
		look_v += ((want - look_f) * 38.0 - look_v * 7.5) * h
		look_f += look_v * h


## la rotazione dello sguardo attorno alla corona, in unita' del duello
func aim_xf() -> Transform3D:
	var turn := Basis(Vector3.UP, look_f)
	return Transform3D(turn, CROWN - turn * CROWN)


static func scaled(xf: Transform3D, k: float) -> Transform3D:
	return Transform3D(xf.basis, xf.origin * k)


static func _first_mat(holder: Node) -> Material:
	for c in holder.get_children():
		if c is MeshInstance3D:
			return (c as MeshInstance3D).material_override
	return null


## la mossa delle braccia per lo stato del duello (le mosse col dito hanno due versioni: punta la sinistra o la destra)
static func clip_for(b: ClimbBoss) -> String:
	match b.state:
		"slam_tel", "slam", "stuck":
			return b.state + ("_sx" if b.target.x < 0.0 else "_dx")
		"sleep":
			return "rise"
	return b.state


func _play_moves(b: ClimbBoss, dt: float) -> void:
	var name := clip_for(b)
	if not mosse.has_animation(name):
		return
	var clip := mosse.get_animation(name)
	var ratio := b._speed() / float(clip.get_meta("speed", 1.0)) if b.state in SCALED else 1.0
	var at := b.state_t * ratio
	if dt >= 0.5 or arm_clip == "":
		mosse.play(name, 0.0)
		mosse.seek(at, true)
		arm_clip = name
		dt = 0.0
	elif name != arm_clip and not (arm_clip == name + "_ciclo") and blend_left <= 0.0:
		# una dissolvenza interrotta ripartirebbe dalla mossa "pura" e non da cio' che si vede (il corpo saltava dopo
		# il fulmine, che dura meno della dissolvenza): la mossa nuova aspetta che quella in corso sia finita
		mosse.play(name, ARM_BLEND)
		if at > 0.1:      # cambio di lato a meta' mossa: si riprende dallo stesso istante
			mosse.seek(at)
		arm_clip = name
		blend_left = ARM_BLEND
	elif arm_clip == name and clip.loop_mode == Animation.LOOP_NONE and mosse.current_animation_position >= clip.length - 0.001 and mosse.has_animation(name + "_ciclo"):
		mosse.play(name + "_ciclo", ARM_BLEND)
		arm_clip = name + "_ciclo"
		blend_left = ARM_BLEND
	mosse.speed_scale = ratio
	mosse.advance(dt)
	blend_left -= dt * ratio


## LE GAMBE: attaccate al corpo, e i piedi sui loro bersagli della timeline (piede_bersaglio_0/1): anca, ginocchio e
## piede si piegano da soli per arrivarci (il ginocchio va dalla parte dove lo mette l'animazione)
## Il ginocchio guarda in avanti e in fuori (direzione nella campana): quella della timeline pesa solo KNEE_ANIM e
## cambia con una molla, cosi' non gira attorno alla gamba. Il rollio di coscia e stinco viene dal piano della gamba
## (il loro z e' sempre l'opposto della normale anca-ginocchio-caviglia, come nelle pose registrate): nella timeline
## a volte e' capovolto di 180 gradi e lo stinco si avvitava su se stesso.
const KNEE_OUT := [Vector3(-0.6, 0.15, 0.78), Vector3(0.6, 0.15, 0.78)]
const KNEE_ANIM := 0.35
const KNEE_RATE := 10.0
var knee_dir: Array = [Vector3.ZERO, Vector3.ZERO]
## nella morte i piedi cadono col corpo: penzolano sotto le anche invece di restare sul tetto
const DEAD_DANGLE := Vector3(30.0, -165.0, -35.0)      # dalle anche, nel mondo: giu' e un poco all'indietro
const ROOF_BOX := Vector3(117.0, 33.0, -106.0)      # meta' larghezza, quota della caviglia, bordo lontano del tetto


func _plant_legs(b: ClimbBoss = null, dt := 0.0) -> void:
	var bell_w := corpo.transform * mira.transform * bell_node.transform
	var dead_w := smoothstep(0.0, 0.35, b.dead_t) if b != null and b.state == "dead" else 0.0
	for i in 2:
		var made: Dictionary = legs[i]
		var thigh: Node3D = made["thigh"]
		var shin: Node3D = made["shin"]
		var foot: Node3D = made["foot"]
		var thigh_w := bell_w * thigh.transform
		var shin_w := thigh_w * shin.transform
		var hip := thigh_w.origin / v
		var target: Transform3D = (foot_targets[i] as Node3D).transform
		var want := target.origin / v
		if dead_w > 0.0:
			var way := -1.0 if i == 0 else 1.0
			var hang := hip + Vector3(DEAD_DANGLE.x * way, DEAD_DANGLE.y, DEAD_DANGLE.z)
			want = want.lerp(hang, dead_w)
			if absf(want.x) < ROOF_BOX.x and want.z > ROOF_BOX.z:      # finche' e' sopra il tetto, ci scivola sopra
				want.y = maxf(want.y, ROOF_BOX.y)
		if dead_w <= 0.0:      # gli artigli non entrano nel tetto
			var basso := 0.0
			for vert in foot_support[i]:
				basso = minf(basso, target.basis.y.y * vert.y + target.basis.x.y * vert.x + target.basis.z.y * vert.z + want.y * v)
			want.y -= basso / v
		# la direzione del ginocchio, nella campana
		var axis := (want - hip).normalized()
		var anim_dir := bell_w.basis.inverse() * (shin_w.origin / v - hip)
		var goal: Vector3 = ((KNEE_OUT[i] as Vector3) * (1.0 - KNEE_ANIM) + anim_dir.normalized() * KNEE_ANIM).normalized()
		if knee_dir[i] == Vector3.ZERO or dt >= 0.5:
			knee_dir[i] = goal
		else:
			knee_dir[i] = (knee_dir[i] as Vector3).lerp(goal, 1.0 - exp(-dt * KNEE_RATE)).normalized()
		var pole: Vector3 = bell_w.basis * (knee_dir[i] as Vector3)
		var bones := _two_bone(hip, want, THIGH, SHIN, pole - axis * pole.dot(axis))
		var knee: Vector3 = bones[0]
		var ankle: Vector3 = bones[1]
		var side := -((knee - hip).cross(ankle - hip)).normalized()
		var thigh_new := Transform3D(_bone_basis((knee - hip).normalized(), side), hip * v)
		var shin_new := Transform3D(_bone_basis((ankle - knee).normalized(), side), knee * v)
		thigh.transform = bell_w.affine_inverse() * thigh_new
		shin.transform = thigh_new.affine_inverse() * shin_new
		foot.transform = shin_new.affine_inverse() * Transform3D(target.basis, ankle * v)


## IL BRACCIO CHE INDICA (gameplay): il braccio dalla parte del bersaglio del fulmine (che insegue Kilgore) si tende
## in avanti, davanti alla campana, e il dito punta proprio li'. Il peso cresce mentre alza il braccio per indicare;
## la mano e il resto del corpo restano quelli della timeline.
## Il braccio si tende verso il bersaglio: il polso sta sulla retta spalla-bersaglio, a POINT_GAP dal bersaglio (se e'
## vicino il gomito si piega in avanti invece di mandare la mano sul tetto). Prima l'omero saliva di 40 gradi e
## l'avambraccio ricadeva dritto: gomito in alto, innaturale. Ogni braccio entra ed esce dal gesto con la sua dissolvenza
## (se Kilgore passa dall'altra parte un braccio scende mentre l'altro sale); il rollio delle ossa e' quello della
## mossa, cosi' entrando e uscendo dal gesto non si avvitano.
const POINT_GAP := 110.0         # quanto la mano resta lontana dal bersaglio (il polso; gli artigli vanno oltre): mai sul tetto
const POINT_POLE := Vector3(0.35, -0.55, -0.75)  # da che parte piega il gomito: indietro e in basso, verso il fianco (come chi indica in basso)
const POINT_RATE := 3.5          # quanto in fretta un braccio entra o esce dal gesto (al secondo)
var point_w := [0.0, 0.0]
var point_sign := [0.0, 0.0, 0.0, 0.0]   # da che parte va la fusione di omero e avambraccio (0 = da decidere)


func _steady_slerp(from: Quaternion, to: Quaternion, k: float, slot: int) -> Quaternion:
	if point_sign[slot] == 0.0:
		point_sign[slot] = 1.0 if from.dot(to) >= 0.0 else -1.0
	elif from.dot(to) * float(point_sign[slot]) < -0.2:      # la mossa ha girato davvero: si riparte dalla via breve
		point_sign[slot] = -float(point_sign[slot])
	return from.slerpni(to * float(point_sign[slot]), k).normalized()


func _aim_arm(b: ClimbBoss, whole: Transform3D, dt := 0.0) -> void:
	var w := 0.0
	if b.state == "slam_tel":
		w = smoothstep(0.3, 0.55, b.state_t / (ClimbBoss.SLAM_TEL / b._speed()))
	elif b.state in ["slam", "stuck"]:
		w = 1.0
	var pointing := 0 if b.target.x < 0.0 else 1
	var spot := whole.affine_inverse() * (Vector3(b.target.x, 0.0, b.target.y) * v)      # nella campana
	for i in 2:
		var goal := w if i == pointing else 0.0
		point_w[i] = goal if dt >= 0.5 else move_toward(float(point_w[i]), goal, dt * POINT_RATE)
		var k := smoothstep(0.0, 1.0, float(point_w[i]))
		if k <= 0.0:
			point_sign[i * 2] = 0.0
			point_sign[i * 2 + 1] = 0.0
			continue
		var made: Dictionary = arms[i]
		var upper: Node3D = made["upper"]
		var fore: Node3D = made["fore"]
		var way := -1.0 if i == 0 else 1.0
		var ref_upper := upper.basis.z      # il rollio resta quello della mossa (reso costante da _steady_roll)
		var ref_fore := (upper.basis * fore.basis).z
		var shoulder := upper.position
		var to_spot := (spot - shoulder).normalized()
		var upper_len := fore.position.length()
		var fore_len := (made["hand"] as Node3D).position.length()
		var reach := upper_len + fore_len
		var hand_d := clampf(shoulder.distance_to(spot) - POINT_GAP * v, reach * 0.5, reach)
		var bones := _two_bone(shoulder, shoulder + to_spot * hand_d, upper_len, fore_len, Vector3(way * POINT_POLE.x, POINT_POLE.y, POINT_POLE.z))
		var elbow: Vector3 = bones[0]
		var want_upper := _bone_basis((elbow - shoulder).normalized(), ref_upper)
		var want_fore := _bone_basis(((bones[1] as Vector3) - elbow).normalized(), ref_fore)
		# la fusione va sempre dalla stessa parte del fotogramma prima (con pose quasi opposte la via piu' breve cambiava
		# da un fotogramma all'altro e la mano saltava)
		upper.quaternion = _steady_slerp(upper.quaternion, want_upper.get_rotation_quaternion(), k, i * 2)
		fore.quaternion = _steady_slerp(fore.quaternion, (upper.basis.inverse() * want_fore).get_rotation_quaternion(), k, i * 2 + 1)


## LA MASSA (23 dic). Le pose delle braccia restano quelle della timeline (e del gesto che indica): qui si decide solo COME
## ci arrivano. Ogni braccio e' una massa: la mano gira attorno alla spalla con accelerazione e velocita' limitate, il
## gomito e il polso la seguono un poco dopo. I pilastri sono solidi: per scavalcarli la mano passa davanti.
const MANO_W := 11.0            # richiamo verso la posa (rad/s): piu' alto = piu' svelto
const MANO_Z := 0.92            # smorzamento: sotto 1 supera appena la posa e ci torna
const MANO_V := 6.2             # velocita' massima attorno alla spalla (rad/s)
const MANO_A := 75.0            # accelerazione massima
const GOMITO_RATE := 7.5
const ROLLIO_RATE := 9.0
const POLSO_RATE := 10.0
const FUORI := 13.0             # spessore di braccio e artigli attorno all'osso, quando si scansa un pilastro
var massa: Array = [{}, {}]


func _massa_braccia(whole: Transform3D, dt: float) -> void:
	var inv := whole.affine_inverse()
	for i in 2:
		var made: Dictionary = arms[i]
		var upper: Node3D = made["upper"]
		var fore: Node3D = made["fore"]
		var hand: Node3D = made["hand"]
		var m: Dictionary = massa[i]
		var sp := upper.position
		var la := fore.position.length()
		var lb := hand.position.length()
		var elbow := upper.transform * fore.position
		var fore_b := upper.basis * fore.basis
		var wrist := elbow + fore_b * hand.position
		var to := wrist - sp
		var d_dir := to.normalized()
		var d_len := to.length()
		var d_pole := (elbow - sp) - d_dir * (elbow - sp).dot(d_dir)
		d_pole = d_pole.normalized() if d_pole.length() > 0.02 * la else (m.get("pole", Vector3.BACK) as Vector3)
		if m.is_empty() or dt >= 0.5:
			m["dir"] = d_dir
			m["w"] = Vector3.ZERO
			m["len"] = d_len
			m["pole"] = d_pole
			m["zu"] = upper.basis.z
			m["zf"] = fore_b.z
			m["hand"] = hand.quaternion
			m["lift"] = 0.0
		var steps := clampi(ceili(dt / 0.009), 1, 8)
		var h := dt / steps
		for _k in steps:
			var dir: Vector3 = m["dir"]
			var w: Vector3 = m["w"]
			var ax := dir.cross(d_dir)
			var err := Vector3.ZERO
			if ax.length() > 0.0005:
				err = ax.normalized() * dir.angle_to(d_dir)
			var acc := (err * MANO_W * MANO_W - w * 2.0 * MANO_Z * MANO_W).limit_length(MANO_A)
			w = (w + acc * h).limit_length(MANO_V)
			w -= dir * w.dot(dir)
			if w.length() > 0.0001:
				dir = dir.rotated(w.normalized(), w.length() * h).normalized()
			m["dir"] = dir
			m["w"] = w
		m["len"] = lerpf(float(m["len"]), d_len, 1.0 - exp(-dt * 9.0))
		# il gomito: gira attorno all'asse spalla-mano, senza passare per il centro
		var dir2: Vector3 = m["dir"]
		var pole: Vector3 = m["pole"]
		pole = (pole - dir2 * pole.dot(dir2)).normalized()
		var goal := (d_pole - dir2 * d_pole.dot(dir2)).normalized()
		if goal.length() > 0.5 and pole.length() > 0.5:
			var a := pole.signed_angle_to(goal, dir2)
			pole = pole.rotated(dir2, a * (1.0 - exp(-dt * GOMITO_RATE)))
		m["pole"] = pole
		var want := sp + dir2 * float(m["len"])
		# i pilastri: se un osso ci finirebbe dentro, mano e gomito passano davanti (nel mondo, verso chi gioca)
		var bones := _two_bone(sp, want, la, lb, pole)
		var need := 0.0
		for q in 14:
			if not _nel_pilastro(whole, sp, bones, need):
				break
			need += 6.0
			bones = _two_bone(sp, want + inv.basis * Vector3(0, 0, need * v), la, lb, pole + inv.basis * Vector3(0, 0, need * 0.02))
		m["lift"] = lerpf(float(m["lift"]), need, 1.0 - exp(-dt * (22.0 if need > float(m["lift"]) else 6.0)))
		var lift: float = m["lift"]
		if lift > 0.05:
			bones = _two_bone(sp, want + inv.basis * Vector3(0, 0, lift * v), la, lb, pole + inv.basis * Vector3(0, 0, lift * 0.02))
		var kr := 1.0 - exp(-dt * ROLLIO_RATE)
		m["hand"] = (m["hand"] as Quaternion).slerp(hand.quaternion, 1.0 - exp(-dt * POLSO_RATE)).normalized()
		var joint: Vector3 = bones[0]
		var up_b := _rolla(m, "u", (joint - sp).normalized(), upper.basis.z, kr, dt)
		var fo_b := _rolla(m, "f", ((bones[1] as Vector3) - joint).normalized(), fore_b.z, kr, dt)
		upper.quaternion = up_b.get_rotation_quaternion()
		fore.quaternion = (up_b.inverse() * fo_b).get_rotation_quaternion()
		hand.quaternion = m["hand"]
		var pts: Array = []
		for key: String in ["upper", "fore", "hand"]:
			pts.append(rig_root.to_local((made[key] as Node3D).global_position) / v)
		arm_pts[i] = pts


## il rollio di un osso: il verso di prima accompagna l'osso mentre si sposta, poi gira verso quello della mossa mai piu'
## in fretta di ROLLIO_MAX (l'avambraccio si avvitava di quasi 20 gradi in un fotogramma)
const ROLLIO_MAX := 3.6          # rad/s
func _rolla(m: Dictionary, osso: String, along: Vector3, verso: Vector3, k: float, dt: float) -> Basis:
	var z: Vector3 = m["z" + osso]
	var prima: Vector3 = m.get("a" + osso, along)
	var ax := prima.cross(along)
	if ax.length() > 0.0001:
		z = z.rotated(ax.normalized(), prima.angle_to(along))
	z = (z - along * z.dot(along)).normalized()
	var meta := verso - along * verso.dot(along)
	if meta.length() > 0.15:      # quasi allineato all'osso il verso non dice niente: si tiene quello che c'e'
		z = z.rotated(along, clampf(z.signed_angle_to(meta, along) * k, -ROLLIO_MAX * dt, ROLLIO_MAX * dt))
	m["z" + osso] = z
	m["a" + osso] = along
	return _bone_basis(along, z)


func _nel_pilastro(whole: Transform3D, sp: Vector3, bones: Array, _need: float) -> bool:
	var a := whole * sp / v
	var g := whole * (bones[0] as Vector3) / v
	var m := whole * (bones[1] as Vector3) / v
	var punta := m + (m - g).normalized() * 44.0      # gli artigli oltre il polso
	for seg: Array in [[a, g, FUORI], [g, m, FUORI], [m, punta, FUORI + 15.0]]:
		var fuori: float = seg[2]
		for k in range(1, 9):
			var q: Vector3 = (seg[0] as Vector3).lerp(seg[1], k / 8.0)
			var x := absf(q.x)
			if x > PILLAR_IN - fuori and x < PILLAR_OUT + fuori and q.z > PILLAR_Z.x - fuori and q.z < PILLAR_Z.y + fuori and q.y < PILLAR_TOP:
				return true
	return false


## IL PESO: la campana partecipa ai gesti. Si torce indietro mentre il braccio carica e si butta avanti quando il fulmine
## cade; sul rintocco affonda e rimbalza; quando e' colpito cede dalla parte dell'isolatore. Pochi gradi attorno alla
## corona, sopra la timeline: dove si colpisce lo decidono sempre le regole.
var peso_x := Vector3.ZERO       # beccheggio, giro, rollio (rad)
var peso_v := Vector3.ZERO
var hurt_prima := 0.0
const CEDE := 0.032              # quanto pende per una catena esterna spezzata (rad)


func _peso(b: ClimbBoss, dt: float) -> Transform3D:
	var goal := Vector3.ZERO
	var lato := -1.0 if b.target.x < 0.0 else 1.0
	var rapido := 6.0
	match b.state:
		"slam_tel":
			var k := smoothstep(0.0, 0.7, b.state_t / (ClimbBoss.SLAM_TEL / b._speed()))
			goal = Vector3(-0.07 * k, -0.13 * lato * k, 0.055 * lato * k)
		"slam", "stuck":
			goal = Vector3(0.1, 0.12 * lato, -0.05 * lato)
			rapido = 13.0
		"toll_tel":
			goal = Vector3(-0.05, 0.0, 0.0) * smoothstep(0.0, 0.8, b.state_t)
		"toll":
			goal = Vector3(0.09, 0.0, 0.0)
			rapido = 14.0
		"open":
			goal = Vector3(0.045 + 0.012 * sin(b.state_t * 2.3), 0.0, 0.02 * sin(b.state_t * 1.3))      # sfinito, pende in avanti
		"fury":
			goal = Vector3(-0.1, 0.05 * sin(b.state_t * 11.0), 0.03 * sin(b.state_t * 17.0))
			rapido = 10.0
		"idle", "back":
			goal = Vector3(0.012 * sin(b.r.t * 1.1), 0.03 * sin(b.r.t * 0.6), 0.016 * sin(b.r.t * 0.8 + 1.0))
	# ogni catena spezzata gli toglie un appoggio: la campana pende da quella parte, di piu' se e' una delle due esterne
	if b.state != "dead":
		for i in ClimbBoss.INS_N:
			if not b.insulator_whole(i):
				goal.z -= CEDE * (ClimbBoss.INS[i] as Vector3).x / 70.0
	if b.hurt_flash > hurt_prima + 0.001 and dt < 0.5:      # colpito: una spinta sola, che dondola e si spegne (prima tremava a caso)
		peso_v += Vector3(-0.55, 0.0, 0.5 * signf((ClimbBoss.INS[b.side] as Vector3).x))
	hurt_prima = b.hurt_flash
	if dt >= 0.5:
		peso_x = goal
		peso_v = Vector3.ZERO
	else:
		var steps := clampi(ceili(dt / 0.009), 1, 8)
		var h := dt / steps
		for _k in steps:
			peso_v += ((goal - peso_x) * rapido * rapido - peso_v * 2.0 * 0.55 * rapido) * h
			peso_x += peso_v * h
	var turn := Basis.from_euler(peso_x)
	return Transform3D(turn, CROWN - turn * CROWN)


## un osso lungo x che punta "along", con il rollio piu' vicino possibile a quello che aveva (z di prima)
static func _bone_basis(along: Vector3, old_z: Vector3) -> Basis:
	var z := old_z - along * old_z.dot(along)
	if z.length() < 0.01:
		z = along.cross(Vector3.UP)
	z = z.normalized()
	return Basis(along, z.cross(along), z)


static func _glow_mat(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.disable_fog = true
	return m


# ------------------------------------------------------------------ la campana: torace, corona, occhi, asta, isolatori, batacchio
# ------------------------------------------------------------------ gambe e braccia: ossa lunghe uguali, costruite lungo +x
func _chains(root: Node3D) -> void:
	chains.clear()
	for i in ClimbBoss.INS_N:
		var links: Array = []
		for n in PER_CHAIN:
			var link := MeshInstance3D.new()
			link.mesh = link_mesh
			link.material_override = materials["iron|0"]
			link.layers = 1 | LAYER
			link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(link)
			links.append(link)
		chains.append(links)
	# gli archi di corrente che, alla fine, lo reggono al posto delle catene
	arcs.clear()
	var glow := _glow_mat(Color(0.6, 0.95, 1.0), 3.0)
	for n2 in ARC_BITS:
		var bit := MeshInstance3D.new()
		var cube := BoxMesh.new()
		cube.size = Vector3(2.2, 9.0, 2.2) * v
		bit.mesh = cube
		bit.material_override = glow
		bit.visible = false
		root.add_child(bit)
		arcs.append(bit)


func _weak_ring(root: Node3D) -> void:
	var glow := _glow_mat(Color(0.55, 0.95, 1.0), 2.0)
	weak_ring.clear()
	for n in 12:
		var bit := MeshInstance3D.new()
		var cube := BoxMesh.new()
		cube.size = Vector3.ONE * 3.4 * v
		bit.mesh = cube
		bit.material_override = glow
		root.add_child(bit)
		weak_ring.append(bit)


# ------------------------------------------------------------------ il movimento
## due ossa di lunghezza fissa dalla radice verso il bersaglio; "pole" dice da che parte piega il giunto
static func _two_bone(root_at: Vector3, want: Vector3, a: float, b: float, pole: Vector3) -> Array:
	var d := want - root_at
	var length := d.length()
	var reach := (a + b) * 0.94      # mai del tutto teso: resta sempre una piega naturale (e il piano dell'arto e' definito)
	if length > reach:
		want = root_at + d / length * reach
		d = want - root_at
		length = d.length()
	var u := d / maxf(length, 0.01)
	var pl := (pole - u * pole.dot(u)).normalized()
	# il giunto: dove le due ossa si incontrano (legge del coseno)
	var x := (a * a - b * b + length * length) / (2.0 * length)
	var h := sqrt(maxf(0.0, a * a - x * x))
	var joint := root_at + u * x + pl * h
	return [joint, want]


## solo i pilastri (per le prove): un osso che ci entra
static func in_pillar(a: Vector3, b: Vector3) -> bool:
	for k in 9:
		var q := a.lerp(b, k / 8.0)
		var ax := absf(q.x)
		if ax > PILLAR_IN + 1.0 and ax < PILLAR_OUT and q.z > PILLAR_Z.x and q.z < PILLAR_Z.y and q.y < PILLAR_TOP:
			return true
	return false


var arm_pts := [[], []]          # spalla, gomito, mano dell'ultimo fotogramma (per le prove)
func pose(b: ClimbBoss, t: float, dt: float) -> void:
	_pose_from_scene(b, t, dt)


## con la scena di Godot: tutto il modello segue la mossa della timeline; qui solo cio' che dipende dal duello
func _pose_from_scene(b: ClimbBoss, t: float, dt: float) -> void:
	var body := rules_xf(b)
	_spring_look(look_of(b, body.origin), dt)
	corpo.transform = scaled(body, v)
	mira.transform = scaled(aim_xf() * _peso(b, dt), v)
	_play_moves(b, dt)
	var whole := corpo.transform * mira.transform * bell_node.transform
	_aim_arm(b, whole, dt)
	_massa_braccia(whole, dt)
	var xf := scaled(whole, 1.0 / v)
	collision_xf = xf
	_plant_legs(b, dt)
	_pose_duel(b, xf, t, dt, bell_node.visible)


func _pose_duel(b: ClimbBoss, xf: Transform3D, t: float, dt: float, shown: bool) -> void:
	# l'asta si carica prima del fulmine
	var charge := 0.0
	if b.state == "slam_tel":
		charge = clampf(b.state_t / ClimbBoss.SLAM_TEL, 0.0, 1.0)
	elif b.state in ["slam", "stuck", "fury"]:
		charge = 1.0
	rod_mat.emission_energy_multiplier = 4.0 * charge + flash * 2.0
	rod_tip_at = xf * ClimbBoss.ROD_TIP
	# gli isolatori: accesi e pulsanti solo quando si possono colpire
	for i in ClimbBoss.INS_N:
		var ins: Dictionary = insulators[i]
		var whole := b.insulator_whole(i)
		(ins["whole"] as Node3D).visible = whole
		(ins["stub"] as Node3D).visible = not whole
		var open := 1.0 if b.state == "open" else 0.0
		(ins["mat"] as StandardMaterial3D).emission_energy_multiplier = open * (1.6 + 1.4 * sin(t * 10.0 + i)) + (2.5 if b.hurt_flash > 0.0 and b.side == i else 0.0)
	_luci_anima(b, t, dt, charge)
	_pose_chains(b, xf, t, shown, dt)
	# il lampo: a caso nel temporale, e sempre quando cade un fulmine
	next_flash -= dt
	if next_flash <= 0.0:
		flash = 0.6 + randf() * 0.5
		next_flash = randf_range(3.0, 7.5)
	for s: Array in b.strikes:
		if float(s[3]) < 0.05:
			flash = 1.4
	flash = maxf(0.0, flash - dt * 4.0)
	flash_light.light_energy = flash * 9.0
	# il segno attorno al punto da colpire
	var weak := b.weak_point()
	for n2 in weak_ring.size():
		var bit: Node3D = weak_ring[n2]
		bit.visible = weak != Vector3.INF
		if bit.visible:
			var a := TAU * n2 / weak_ring.size() + t * 2.0
			var wide := 24.0 * (1.0 + 0.18 * sin(t * 12.0))
			bit.position = (weak + Vector3(cos(a) * wide, 14.0 + sin(a) * wide, 12.0)) * v
			bit.rotation = Vector3(t * 3.0, t * 2.0, 0.0)


## i pilastri della cella campanaria e i parapetti sono solidi per lui: mani e gomiti si fermano sulla superficie
const PILLAR_IN := 147.0        # faccia interna dei pilastri (x): la cella e' larga 1,35 volte (scena della vetta)
const PILLAR_OUT := 193.0
const PILLAR_Z := Vector2(-97.0, -63.0)
const PILLAR_TOP := 350.0


## le catene spezzate: una corda di maglie vera, che schiocca verso l'alto quando cede, poi ricade, dondola e si ferma
const CORDA_N := 9
const CORDA_G := 260.0
var corde: Array = [{}, {}, {}, {}]


func _corda(i: int, anchor: Vector3, top: Vector3, dt: float) -> PackedVector3Array:
	var c: Dictionary = corde[i]
	if c.is_empty():
		var p := PackedVector3Array()
		var o := PackedVector3Array()
		var lunga := minf(anchor.distance_to(top), 112.0) * 0.86      # l'ultimo pezzo se ne va con l'isolatore
		var giu := (top - anchor).normalized()
		var fuori := signf(anchor.x) * (38.0 + 9.0 * float(i % 2))
		for n in CORDA_N:
			var k := float(n) / (CORDA_N - 1)
			var q := anchor + giu * lunga * k
			p.append(q)
			o.append(q - Vector3(fuori, 105.0, 30.0) * k * k / 120.0)      # la velocita' dello strappo, piu' forte in punta
		c["p"] = p
		c["o"] = o
		c["passo"] = lunga / (CORDA_N - 1)
		c["resto"] = 0.0
	var p2: PackedVector3Array = c["p"]
	var o2: PackedVector3Array = c["o"]
	var h := 1.0 / 120.0
	c["resto"] = minf(float(c["resto"]) + dt, 0.1)
	while float(c["resto"]) >= h:
		c["resto"] = float(c["resto"]) - h
		for n in range(1, CORDA_N):
			var ora := p2[n]
			p2[n] = ora + (ora - o2[n]) * 0.9935 + Vector3(0, -CORDA_G * h * h, 0)
			o2[n] = ora
		for giro in 10:
			p2[0] = anchor
			for n in range(1, CORDA_N):
				var d := p2[n] - p2[n - 1]
				var err := d * (1.0 - float(c["passo"]) / maxf(d.length(), 0.001))
				if n == 1:
					p2[n] -= err
				else:
					p2[n - 1] += err * 0.5
					p2[n] -= err * 0.5
	c["p"] = p2
	c["o"] = o2
	return p2


func _pose_chains(b: ClimbBoss, xf: Transform3D, t: float, shown: bool, dt := 0.0) -> void:
	var arcing := b.state in ["collapse", "fury"]
	for i in ClimbBoss.INS_N:
		var links: Array = chains[i]
		var anchor: Vector3 = ANCHORS[i]
		var whole := b.insulator_whole(i) and b.state != "dead"
		var top: Vector3 = xf * ((ClimbBoss.INS[i] as Vector3) + Vector3(0, 30.0, 0))
		# intera: tesa dalla trave all'isolatore; spezzata: una corda che pende dalla trave (_corda)
		if whole:
			corde[i] = {}
		else:
			_stendi(links, _corda(i, anchor, top, dt), float(corde[i]["passo"]))
			continue
		var end := top
		var count := clampi(int(anchor.distance_to(end) / LINK_STEP) + 1, 2, PER_CHAIN)
		for n in links.size():
			var link: MeshInstance3D = links[n]
			link.visible = n < count and shown
			if not link.visible:
				continue
			var k := float(n) / (count - 1)
			var at := anchor.lerp(end, k)
			var basis := _along((end - anchor).normalized())
			if n % 2:
				basis = basis * Basis(Vector3.RIGHT, PI * 0.5)
			link.transform = Transform3D(basis.scaled(Vector3.ONE * LINK_K), at * v)
	# gli archi di corrente: alla fine lo reggono al posto delle catene
	for n2 in arcs.size():
		var bit: MeshInstance3D = arcs[n2]
		bit.visible = arcing and randf() < 0.8
		if not bit.visible:
			continue
		var which := n2 % ClimbBoss.INS_N
		var anchor2: Vector3 = ANCHORS[which]
		var low: Vector3 = xf * ((ClimbBoss.INS[which] as Vector3) + Vector3(0, 20.0, 0))
		var k2 := float(n2 / ClimbBoss.INS_N) / float(ARC_BITS / ClimbBoss.INS_N)
		var at2 := anchor2.lerp(low, k2) + Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
		bit.position = at2 * v
		bit.rotation = Vector3(randf() * 3.0, randf() * 3.0, randf() * 3.0)


func _stendi(links: Array, p: PackedVector3Array, passo: float) -> void:
	var lunga := passo * (CORDA_N - 1)
	var count := clampi(int(lunga / LINK_STEP) + 1, 2, PER_CHAIN)
	for n in links.size():
		var link: MeshInstance3D = links[n]
		link.visible = n < count
		if n >= count:
			continue
		var s := float(n) / (count - 1) * (CORDA_N - 1)
		var j := mini(int(s), CORDA_N - 2)
		var basis := _along((p[j + 1] - p[j]).normalized())
		if n % 2:
			basis = basis * Basis(Vector3.RIGHT, PI * 0.5)
		link.transform = Transform3D(basis.scaled(Vector3.ONE * LINK_K), p[j].lerp(p[j + 1], s - j) * v)


# ------------------------------------------------------------------ le luci: occhi, cuore, asta e isolatori (aloni morbidi che pulsano)
var eye_halos: Array = []        # [{node, quad, base}]
var eye_base: Array = []         # luce propria di partenza di ogni occhio
var heart_halo: Array = []
var heart_base := 1.0
var heart_light_base := 1.0
var rod_halo: Array = []
var rod_arcs: Array = []
var ins_halos: Array = []


## un alone morbido e additivo agganciato a un pezzo (segue le mosse): si accende e si spegne col pezzo
func _alone(parent: Node3D, at: Vector3, size: float, col: Color) -> Array:
	var q := ClimbSet.soft_quad(parent, Vector2.ONE * size, col, true)
	(q[0] as Node3D).position = at
	return q


func _centro(mi: Node) -> Vector3:
	var best := Vector3.ZERO
	for ch in mi.get_children():
		if ch is MeshInstance3D and (ch as MeshInstance3D).mesh != null:
			return (ch as MeshInstance3D).transform * (ch as MeshInstance3D).mesh.get_aabb().get_center()
	if mi is MeshInstance3D and (mi as MeshInstance3D).mesh != null:
		return (mi as MeshInstance3D).mesh.get_aabb().get_center()
	return best


func _luci(root: Node3D) -> void:
	eye_halos.clear()
	eye_base.clear()
	for i in mask_eyes.size():
		var e: MeshInstance3D = mask_eyes[i]
		var big := i < 2
		var m := e.material_override as StandardMaterial3D
		eye_base.append(m.emission_energy_multiplier if m != null else 1.0)
		var span := e.mesh.get_aabb().size.x * maxf(e.scale.x, 0.01) if e.mesh != null else 1.0
		var dim := span * (2.6 if big else 1.7)
		var sul := e.transform * (e.mesh.get_aabb().get_center() if e.mesh != null else Vector3.ZERO)
		var fuori := Vector3(sul.x, 0.0, sul.z).normalized()      # lo stacco dalla campana: un quadrato piatto affondato nella curva ci farebbe un taglio netto
		var q := _alone(e.get_parent() as Node3D, sul + fuori * dim * 0.55, dim, Color(1.0, 0.82, 0.35, 0.2 if big else 0.12))
		eye_halos.append({"eye": e, "quad": q[0], "mat": q[1], "base": dim})
	heart_base = heart_mat.emission_energy_multiplier
	heart_light_base = heart_light.light_energy
	var cuore: Node3D = clapper.get_node("cuore")
	heart_halo = _alone(cuore, _centro(cuore), 9.0, Color(1.0, 0.18, 0.08, 0.38))
	rod_halo = _alone(root, Vector3.ZERO, 30.0 * v, Color(0.6, 0.92, 1.0, 0.0))
	rod_arcs.clear()
	var glow := _glow_mat(Color(0.75, 0.96, 1.0), 3.0)
	for n in 6:
		var bit := MeshInstance3D.new()
		var cube := BoxMesh.new()
		cube.size = Vector3(1.1, 1.1, 1.0) * v
		bit.mesh = cube
		bit.material_override = glow
		bit.visible = false
		root.add_child(bit)
		rod_arcs.append(bit)
	ins_halos.clear()
	for i in ClimbBoss.INS_N:
		var whole: Node3D = insulators[i]["whole"]
		ins_halos.append(_alone(whole, _centro(whole), 11.0, Color(0.5, 0.95, 1.0, 0.0)))


func _luci_anima(b: ClimbBoss, t: float, dt: float, charge: float) -> void:
	var furia := 1.0 if b.state in ["collapse", "fury"] else 0.0
	# occhi: respirano piano, guizzano ogni tanto, e si accendono quando carica un fulmine
	for i in eye_halos.size():
		var row: Dictionary = eye_halos[i]
		var e: MeshInstance3D = row["eye"]
		var guizzo := 1.0 + 0.35 * maxf(0.0, sin(t * 17.0 + i * 2.3) * sin(t * 3.1 + i)) + flash * 0.5
		var forza := (0.85 + 0.15 * sin(t * 2.2 + i * 1.7)) * guizzo * (1.0 + 0.7 * charge + 0.5 * furia)
		var m := e.material_override as StandardMaterial3D
		if m != null:
			m.emission_energy_multiplier = float(eye_base[i]) * forza
		(row["quad"] as Node3D).visible = e.is_visible_in_tree()
		(row["quad"] as MeshInstance3D).mesh.set("size", Vector2.ONE * float(row["base"]) * (1.0 + 0.25 * charge))
		(row["mat"] as StandardMaterial3D).albedo_color.a = clampf(0.16 * forza, 0.0, 0.45) * (1.0 if i < 2 else 0.6)
	# cuore: lub-dub, piu' in fretta quando carica e alla fine
	var hz := 1.0 + 0.9 * charge + 0.9 * furia
	var ph := fposmod(t * hz, 1.0)
	var battito := exp(-ph * 9.0) + (0.65 * exp(-(ph - 0.27) * 11.0) if ph > 0.27 else 0.0)
	heart_mat.emission_energy_multiplier = heart_base * (0.65 + 1.5 * battito)
	heart_light.light_energy = heart_light_base * (0.6 + 1.3 * battito + 0.3 * flash)
	var hq := heart_halo[0] as MeshInstance3D
	hq.visible = clapper.visible
	(hq.mesh as QuadMesh).size = Vector2.ONE * 9.0 * (0.9 + 0.45 * battito)
	(heart_halo[1] as StandardMaterial3D).albedo_color.a = 0.22 + 0.3 * battito
	# asta: un bagliore in cima che cresce con la carica, e scintille che saltano attorno
	var tip := rod_tip_at * v
	var rq := rod_halo[0] as MeshInstance3D
	rq.position = tip
	rq.visible = charge > 0.02 and bell_node.visible
	(rq.mesh as QuadMesh).size = Vector2.ONE * 30.0 * v * (0.5 + 0.9 * charge) * (1.0 + 0.1 * sin(t * 40.0))
	(rod_halo[1] as StandardMaterial3D).albedo_color.a = clampf(charge * 0.8 + flash * 0.2, 0.0, 0.9)
	for n in rod_arcs.size():
		var bit: MeshInstance3D = rod_arcs[n]
		bit.visible = charge > 0.3 and bell_node.visible and randf() < 0.55 * charge
		if bit.visible:
			var dir := Vector3(randf_range(-1.0, 1.0), randf_range(-0.6, 1.0), randf_range(-0.5, 0.5)).normalized()
			var len := randf_range(6.0, 20.0) * charge
			var y := dir
			var x := y.cross(Vector3.BACK).normalized()
			bit.transform = Transform3D(Basis(x, y, x.cross(y)).scaled(Vector3(1.0, len, 1.0)), tip + dir * len * 0.5 * v)
	# isolatori: quando si possono colpire il vetro splende e pulsa
	for i in ins_halos.size():
		var open := 1.0 if (b.state == "open" and b.insulator_whole(i)) else 0.0
		var hit := 1.0 if (b.hurt_flash > 0.0 and b.side == i) else 0.0
		var q := ins_halos[i][0] as MeshInstance3D
		q.visible = (open + hit) > 0.0
		(ins_halos[i][1] as StandardMaterial3D).albedo_color.a = open * (0.3 + 0.2 * sin(t * 10.0 + i)) + hit * 0.6
