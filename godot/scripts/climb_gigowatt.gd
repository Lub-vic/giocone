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
const UPPER := 104.0
const FORE := 110.0
const HIP := [Vector3(-26.0, 8.0, 4.0), Vector3(26.0, 8.0, 4.0)]
const SHOULDER := [Vector3(-82.0, 98.0, 0.0), Vector3(82.0, 98.0, 0.0)]
const PLANT := [Vector3(-46.0, 3.0, -76.0), Vector3(46.0, 3.0, -76.0)]      # dove poggiano i piedi, sul bordo lontano
const ANCHORS := [Vector3(-100.0, 336.0, -80.0), Vector3(100.0, 336.0, -80.0), Vector3(-44.0, 336.0, -80.0), Vector3(44.0, 336.0, -80.0)]
const LINK_K := 2.4             # le maglie delle catene, ingrandite
const LINK_STEP := 15.0
const PER_CHAIN := 18
const ARC_BITS := 28
const FLOOR_CLEARANCE := 0.04       # margine in unita' mondo fra artigli e pavimento
const ARM_SAFE_X := 110.0          # zona centrale: evita anche la sovrapposizione prospettica con le colonne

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
var smooth_arm := [Vector3.ZERO, Vector3.ZERO]
var smooth_foot := [Vector3.ZERO, Vector3.ZERO]
var arm_vel := [Vector3.ZERO, Vector3.ZERO]
var foot_vel := [Vector3.ZERO, Vector3.ZERO]
var tilt := Vector3.ZERO        # quanto il corpo si inclina in piu' delle regole (attorno alla corona): teatro, non gioco
var tilt_vel := Vector3.ZERO
var rod_tip_at := Vector3.ZERO
var collision_xf := Transform3D.IDENTITY     # trasformazione usata nel frame corrente (prove collisioni)


## IL PASSAGGIO A GODOT (4 dic): il modello e le mosse stanno nella scena SCENE, da aprire nell'editor di Godot; ogni
## mossa e' un'animazione di TUTTO il modello nella timeline (nodo "Mosse", libreria MOSSE: corpo-campana, batacchio,
## gambe, braccia, occhi, cuore), registrata dai movimenti calcolati (scripts/gigowatt_registra.gd). Nel codice resta il
## gameplay e cio' che dipende dal duello: catene e isolatori (si rompono), asta che si carica, lampi, segno del bersaglio.
const SCENE := "res://scenes/gigowatt/gigowatt.tscn"
const MOSSE := "res://scenes/gigowatt/mosse.tres"
const ARM_BLEND := 0.25          # secondi di dissolvenza fra una mossa e l'altra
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
var use_scene := true            # false solo per la registrazione: la figura costruita dal codice
var from_scene := false
var mosse: AnimationPlayer
var arm_clip := ""


func build(parent: Node3D, scale_v: float) -> Node3D:
	v = scale_v
	model_name = "gigowatt_campana"
	if use_scene and ResourceLoader.exists(SCENE):
		return _load_scene(parent)
	var root := Node3D.new()
	root.name = "Gigowatt"
	parent.add_child(root)
	rig_root = root
	torus(Vector3.ZERO, Basis.IDENTITY, 5.0, 1.6, "iron", 9, 5)
	var sample := _flush(root, "maglia")
	link_mesh = (sample.get_child(0) as MeshInstance3D).mesh
	sample.queue_free()
	_bell_body(root)
	legs.clear()
	for i in 2:
		_leg(root, i)
	arms.clear()
	for i in 2:
		_arm_new(root, i)
	_chains(root)
	_lights_new(root)
	# compatibilita' con chi conosceva il vecchio custode: la campana di lato non c'e' piu' (la campana e' lui)
	big_bell = Node3D.new()
	big_bell.name = "campana_grande"
	root.add_child(big_bell)
	body = bell_node
	head = bell_node
	inner_eyes = []
	_weak_ring(root)
	return root


## il modello dalla scena di Godot: si ritrovano i pezzi per nome, i materiali vivi, e si aggiungono le parti mobili
func _load_scene(parent: Node3D) -> Node3D:
	from_scene = true
	var root: Node3D = (load(SCENE) as PackedScene).instantiate()
	root.name = "Gigowatt"
	parent.add_child(root)
	rig_root = root
	var live := {}
	var queue: Array = [root]
	while not queue.is_empty():
		var n: Node = queue.pop_back()
		queue.append_array(n.get_children())
		if n is MeshInstance3D and n.has_meta("mat"):
			var key := str(n.get_meta("mat"))
			live[key] = materials[_material(key.get_slice("|", 0), int(key.get_slice("|", 1)))]
	SceneBake.live_materials(root, live)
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
		foot_support[i] = support
		legs.append(made)
		var upper: Node3D = bell_node.get_node("omero_%d" % i)
		var fore: Node3D = upper.get_node("avambraccio_%d" % i)
		arms.append({"upper": upper, "fore": fore, "hand": fore.get_node("mano_%d" % i), "links": []})
	foot_targets = [root.get_node(FOOT_TARGET % 0), root.get_node(FOOT_TARGET % 1)]
	mosse = root.get_node("Mosse")
	mosse.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_chains(root)
	big_bell = Node3D.new()
	big_bell.name = "campana_grande"
	root.add_child(big_bell)
	body = bell_node
	head = bell_node
	inner_eyes = []
	_weak_ring(root)
	return root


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
	elif name != arm_clip and not (arm_clip == name + "_ciclo"):
		mosse.play(name, ARM_BLEND)
		if at > 0.1:      # cambio di lato a meta' mossa: si riprende dallo stesso istante
			mosse.seek(at)
		arm_clip = name
	elif arm_clip == name and clip.loop_mode == Animation.LOOP_NONE and mosse.current_animation_position >= clip.length - 0.001 and mosse.has_animation(name + "_ciclo"):
		mosse.play(name + "_ciclo", ARM_BLEND)
		arm_clip = name + "_ciclo"
	mosse.speed_scale = ratio
	mosse.advance(dt)


## LE GAMBE: attaccate al corpo, e i piedi sui loro bersagli della timeline (piede_bersaglio_0/1): anca, ginocchio e
## piede si piegano da soli per arrivarci (il ginocchio va dalla parte dove lo mette l'animazione)
func _plant_legs() -> void:
	var bell_w := corpo.transform * mira.transform * bell_node.transform
	for i in 2:
		var made: Dictionary = legs[i]
		var thigh: Node3D = made["thigh"]
		var shin: Node3D = made["shin"]
		var foot: Node3D = made["foot"]
		var thigh_w := bell_w * thigh.transform
		var shin_w := thigh_w * shin.transform
		var hip := thigh_w.origin / v
		var target: Transform3D = (foot_targets[i] as Node3D).transform
		var bones := _two_bone(hip, target.origin / v, THIGH, SHIN, shin_w.origin / v - hip)
		var knee: Vector3 = bones[0]
		var ankle: Vector3 = bones[1]
		var thigh_new := Transform3D(_bone_basis((knee - hip).normalized(), thigh_w.basis.z), hip * v)
		var shin_new := Transform3D(_bone_basis((ankle - knee).normalized(), shin_w.basis.z), knee * v)
		thigh.transform = bell_w.affine_inverse() * thigh_new
		shin.transform = thigh_new.affine_inverse() * shin_new
		foot.transform = shin_new.affine_inverse() * Transform3D(target.basis, ankle * v)


## IL BRACCIO CHE INDICA (gameplay): il braccio dalla parte del bersaglio del fulmine (che insegue Kilgore) si tende
## in avanti, davanti alla campana, e il dito punta proprio li'. Il peso cresce mentre alza il braccio per indicare;
## la mano e il resto del corpo restano quelli della timeline.
const POINT_LIFT := 0.8          # quanto l'omero sta piu' alto della retta spalla-bersaglio (gomito appena piegato)
func _aim_arm(b: ClimbBoss, whole: Transform3D) -> void:
	var w := 0.0
	if b.state == "slam_tel":
		w = smoothstep(0.3, 0.55, b.state_t / (ClimbBoss.SLAM_TEL / b._speed()))
	elif b.state in ["slam", "stuck"]:
		w = 1.0
	if w > 0.0:
		var made: Dictionary = arms[0 if b.target.x < 0.0 else 1]
		var upper: Node3D = made["upper"]
		var fore: Node3D = made["fore"]
		var spot := whole.affine_inverse() * (Vector3(b.target.x, 0.0, b.target.y) * v)      # nella campana
		var to_spot := (spot - upper.position).normalized()
		var up_dir := (to_spot + Vector3.UP * POINT_LIFT).normalized()
		var want_upper := _bone_basis(up_dir, upper.basis.z)
		upper.quaternion = upper.quaternion.slerp(want_upper.get_rotation_quaternion(), w).normalized()
		var elbow := upper.position + upper.basis * fore.position
		var want_fore := _bone_basis((spot - elbow).normalized(), (upper.basis * fore.basis).z)
		fore.quaternion = fore.quaternion.slerp((upper.basis.inverse() * want_fore).get_rotation_quaternion(), w).normalized()
	for i in 2:
		var made: Dictionary = arms[i]
		var pts: Array = []
		for key: String in ["upper", "fore", "hand"]:
			pts.append(rig_root.to_local((made[key] as Node3D).global_position) / v)
		arm_pts[i] = pts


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
func _bell_body(root: Node3D) -> void:
	bell_node = Node3D.new()
	bell_node.name = "campana"
	root.add_child(bell_node)
	# il profilo della campana: labbro largo in basso, spalla, corona
	var profile := [Vector2(71, -8), Vector2(70, -2), Vector2(64, 8), Vector2(57, 30), Vector2(52, 52), Vector2(47, 74), Vector2(41, 90),
			Vector2(32, 102), Vector2(18, 110), Vector2(0, 113)]
	var sides := 18
	var rows: Array = []
	for pt: Vector2 in profile:
		var row: Array = []
		for j in sides:
			var a := TAU * j / sides
			var dent := 1.0 + (noise(j * 0.7, pt.y * 0.06, 3.0) - 0.5) * 0.06      # bronzo martellato, non tornito
			row.append(Vector3(sin(a) * pt.x * dent, pt.y, cos(a) * pt.x * dent))
		rows.append(row)
	for i in rows.size() - 1:
		for j in sides:
			var k := (j + 1) % sides
			# colature di verderame: strisce verticali che scendono dalla spalla
			var green := noise(j * 1.3, 0.5, 9.0) > 0.6 and i >= 1
			var kind := "gverd" if green else "gbronze"
			_tri(kind, rows[i][j], rows[i + 1][j], rows[i + 1][k], 0.05)
			_tri(kind, rows[i][j], rows[i + 1][k], rows[i][k], 0.05)
	# la bocca: dentro e' buio
	var mouth: Array = []
	for j in sides:
		mouth.append(rows[0][j] + Vector3(0, 6.0, 0))
	for j in sides:
		_tri("dark", Vector3(0, 8.0, 0), mouth[(j + 1) % sides], mouth[j], 0.1)
	var flat := Basis(Vector3.RIGHT, PI * 0.5)
	torus(Vector3(0, 0, 0), flat, 69.0, 3.2, "iron", 18, 4)
	torus(Vector3(0, 86, 0), flat, 44.0, 2.6, "iron", 16, 4)
	# la corona: anse rotte e il giogo di ferro che fa da spalle
	for s: float in [-1.0, 1.0]:
		torus(Vector3(s * 12.0, 118.0, 0), Basis(Vector3.UP, PI * 0.5), 12.0, 3.4, "gbronze", 10, 4)
	tube([Vector3(-86, 104, 0), Vector3(0, 112, -6), Vector3(86, 104, 0)], [8.0, 10.0, 8.0], "iron", 8, 0.1)
	for s2: float in [-1.0, 1.0]:
		blob(Vector3(s2 * 82.0, 99.0, 0), Vector3(17, 15, 16), "gbronze", 0.3, 1)
		# placche chiodate sulle spalle
		for q in 5:
			blob(Vector3(s2 * (70.0 + q * 4.0), 108.0 - q * 2.0, 12.0 - q * 3.0), Vector3.ONE * 2.6, "iron", 0.1, 0)
	# l'asta del parafulmine, in avanti fra le catene
	tube([Vector3(0, 108, 8), Vector3(0, 160, 10), Vector3(0, ClimbBoss.ROD_TIP.y, ClimbBoss.ROD_TIP.z)], [5.0, 4.0, 2.6], "iron", 6, 0.08)
	blob(ClimbBoss.ROD_TIP + Vector3(0, 4.0, 0), Vector3(6, 8, 6), "iron", 0.2, 0)
	_flush(bell_node, "torace")
	# la bocca: zanne d'osso lunghe e storte lungo tutto il labbro, qualcuna spezzata
	var rng := RandomNumberGenerator.new()
	rng.seed = 1221
	for j in 28:
		var a := TAU * j / 28.0 + rng.randf_range(-0.05, 0.05)
		var long := rng.randf_range(16.0, 38.0) * (0.35 if rng.randf() < 0.18 else 1.0) * (1.25 if absf(sin(a * 0.5)) < 0.3 else 1.0)
		var root_at := Vector3(sin(a) * 66.0, -6.0, cos(a) * 66.0)
		var bend := Vector3(sin(a) * -6.0, -long * 0.55, cos(a) * -6.0)
		tube([root_at, root_at + bend, root_at + Vector3(sin(a) * -10.0 + rng.randf_range(-3, 3), -long, cos(a) * -10.0)], [4.8, 3.0, 0.3], "bone", 5, 0.15)
	_flush(bell_node, "zanne")
	# le crepe nel bronzo, e due solchi sopra gli occhi che lo fanno accigliato
	for c in 8:
		var th := rng.randf_range(-PI, PI)
		var y := rng.randf_range(24.0, 100.0)
		var pts: Array = []
		for k in 7:
			pts.append(_on_bell(th, y, 0.8))
			th += rng.randf_range(-0.12, 0.12)
			y -= rng.randf_range(5.0, 11.0)
			if y < 2.0:
				break
		if pts.size() > 1:
			tube(pts, [1.8, 1.2, 0.3], "dark", 4, 0.0)
	for s3: float in [-1.0, 1.0]:
		tube([_on_bell(s3 * 0.62, 86.0, 1.0), _on_bell(s3 * 0.36, 80.0, 1.5), _on_bell(s3 * 0.12, 74.0, 1.2)], [1.4, 3.2, 1.0], "dark", 4, 0.0)
	_flush(bell_node, "crepe")
	# i dischi di vetro dell'asta: si accendono quando carica
	for y: float in [140.0, 158.0, 176.0]:
		torus(Vector3(0, y, 10.0), flat, 9.0, 3.0, "glass", 10, 4)
	var rod_glass := _flush(bell_node, "asta_vetri")
	rod_mat = _glow_mat(Color(0.55, 0.9, 1.0), 0.0)
	for c in rod_glass.get_children():
		(c as MeshInstance3D).material_override = rod_mat
	# gli occhi: due grandi fessure storte nel bronzo, e altri piu' piccoli sparsi, come crepe che guardano
	var big := _eyes(bell_node, [_on_bell(-0.33, 69.0, 1.5), _on_bell(0.33, 69.0, 1.5)], 10.0, 0.26, Color(0.95, 0.93, 0.72), 1.6)
	big[0].rotation.z = -0.34
	big[1].rotation.z = 0.34
	var small := _eyes(bell_node, [_on_bell(-0.85, 52.0, 1.0), _on_bell(0.78, 84.0, 1.0), _on_bell(0.05, 92.0, 1.0), _on_bell(0.98, 40.0, 1.0), _on_bell(-0.62, 90.0, 1.0)],
			3.6, 0.6, Color(0.92, 0.9, 0.66), 0.5)
	mask_eyes = big + small
	for n3 in mask_eyes.size():
		(mask_eyes[n3] as Node3D).name = "occhio_%d" % n3
	for e: MeshInstance3D in mask_eyes:
		e.set_meta("sq", 0.26 if big.has(e) else 0.6)
	eye_mats.clear()
	for e2: MeshInstance3D in mask_eyes:
		eye_mats.append(e2.material_override)
	# il batacchio: pende dalla bocca, e il cuore in fondo pulsa
	clapper = Node3D.new()
	clapper.name = "batacchio"
	bell_node.add_child(clapper)
	tube([Vector3(0, 30, 0), Vector3(0, 0, 2), Vector3(0, -22, 8)], [5.0, 4.0, 4.0], "iron", 6, 0.1)
	torus(Vector3(0, 32, 0), Basis.IDENTITY, 7.0, 2.0, "iron", 8, 4)
	_flush(clapper, "asta_batacchio")
	blob(ClimbBoss.HEART, Vector3(9, 11, 9), "gbronze", 0.35, 1)
	var heart := _flush(clapper, "cuore")
	heart_mat = _glow_mat(Color(0.85, 0.16, 0.07), 0.6)
	# la gabbia di ferro attorno al cuore: la luce esce a strisce
	for k2 in 4:
		torus(ClimbBoss.HEART, Basis(Vector3.UP, k2 * PI * 0.25), 12.0, 1.6, "iron", 12, 4)
	_flush(clapper, "gabbia")
	for c2 in heart.get_children():
		(c2 as MeshInstance3D).material_override = heart_mat
	heart_light = _lamp(clapper, ClimbBoss.HEART + Vector3(0, 0, 14), Color(1.0, 0.3, 0.14), 2.0, 120.0)
	heart_light.name = "luce_cuore"
	heart_light.light_cull_mask = 0xFFFFF      # il cuore rischiara anche il tetto sotto di lui
	# i quattro isolatori che reggono le catene: interi, e il moncone che resta quando saltano
	insulators.clear()
	for i in ClimbBoss.INS_N:
		var at: Vector3 = ClimbBoss.INS[i]
		blob(at + Vector3(0, -4, 0), Vector3(9, 4, 9), "iron", 0.1, 0)
		_flush(bell_node, "base_isolatore_%d" % i)
		for k in 4:
			torus(at + Vector3(0, 2.0 + k * 6.0, 0), flat, 10.0 - k * 1.2, 3.2, "glass", 10, 4)
		blob(at + Vector3(0, 28.0, 0), Vector3(5, 4, 5), "iron", 0.1, 0)
		var whole := _flush(bell_node, "isolatore_%d" % i)
		var m := _glow_mat(Color(0.42, 0.55, 0.55), 0.0)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.albedo_color = Color.WHITE
		m.emission = Color(0.45, 0.92, 1.0)
		for c3 in whole.get_children():
			(c3 as MeshInstance3D).material_override = m
		for q in 5:
			blob(at + Vector3(randf_range(-5, 5), 3.0 + q * 1.5, randf_range(-5, 5)), Vector3(3, 2, 3), "glass", 0.4, 0)
		var stub := _flush(bell_node, "moncone_%d" % i)
		stub.visible = false
		insulators.append({"whole": whole, "stub": stub, "mat": m})


## un punto sulla superficie della campana (angolo attorno, altezza), un po' fuori
static func _on_bell(th: float, y: float, out: float) -> Vector3:
	var prof := [Vector2(70, -2), Vector2(64, 8), Vector2(57, 30), Vector2(52, 52), Vector2(47, 74), Vector2(41, 90), Vector2(32, 102), Vector2(18, 110)]
	var r := 70.0
	for i in prof.size() - 1:
		var a: Vector2 = prof[i]
		var b: Vector2 = prof[i + 1]
		if y >= a.y and y <= b.y:
			r = lerpf(a.x, b.x, (y - a.y) / (b.y - a.y))
	r += out
	return Vector3(sin(th) * r, y, cos(th) * r)


# ------------------------------------------------------------------ gambe e braccia: ossa lunghe uguali, costruite lungo +x
func _leg(root: Node3D, i: int) -> void:
	var made := {}
	tube([p(0, 0, 0), p(THIGH * 0.5, 3, 0), p(THIGH, 0, 0)], [14.0, 10.0, 9.0], "limb", 9, 0.2)
	blob(p(THIGH, 0, 0), Vector3(15, 14, 14), "gbronze", 0.35, 1)       # la rotula di bronzo
	made["thigh"] = _flush(root, "coscia_%d" % i)
	tube([p(0, 0, 0), p(SHIN * 0.5, -2, 0), p(SHIN, 0, 0)], [9.0, 6.4, 5.4], "limb", 8, 0.22)
	for q in 3:
		torus(p(16.0 + q * 26.0, 0, 0), Basis(Vector3.UP, PI * 0.5), 8.0 - q * 0.8, 1.8, "iron", 8, 4)
	made["shin"] = _flush(root, "stinco_%d" % i)
	# il piede: tre dita lunghe ad artiglio, rivolte in avanti
	blob(p(4, 0, 0), Vector3(9, 7, 9), "limb", 0.3, 1)
	for d: float in [-1.0, 0.0, 1.0]:
		var a := p(6, -2, d * 6.0)
		var b := p(26, -8, d * 13.0)
		var c := p(44, -10, d * 19.0)
		tube([a, b], [4.2, 3.2], "limb", 6)
		tube([b, c, c + p(10, -6, d * 2.0)], [3.0, 2.0, 0.2], "claw", 5, 0.0)
	made["foot"] = _flush(root, "piede_%d" % i)
	var support := PackedVector3Array()
	for child in (made["foot"] as Node3D).get_children():
		if child is MeshInstance3D:
			var arrays: Array = (child as MeshInstance3D).mesh.surface_get_arrays(0)
			support.append_array(arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	foot_support[i] = support
	legs.append(made)


func _arm_new(root: Node3D, i: int) -> void:
	var made := {}
	tube([p(0, 0, 0), p(UPPER * 0.5, 4, 0), p(UPPER, 0, 0)], [14.0, 10.0, 9.0], "limb", 9, 0.2)
	blob(p(UPPER, 0, 0), Vector3.ONE * 11.0, "gbronze", 0.4, 1)
	made["upper"] = _flush(root, "omero_%d" % i)
	tube([p(0, 0, 0), p(FORE * 0.5, 2, 0), p(FORE, 0, 0)], [9.0, 6.0, 5.0], "limb", 8, 0.22)
	for q in 4:      # le spire di rame: lo tengono in vita
		torus(p(18.0 + q * 20.0, 0, 0), Basis(Vector3.UP, PI * 0.5), 7.4 - q * 0.5, 1.6, "gbronze", 8, 4)
	made["fore"] = _flush(root, "avambraccio_%d" % i)
	# la mano: palmo stretto e tre dita lunghissime ad artiglio
	blob(p(8, 0, 0), Vector3(12, 6, 10), "limb", 0.3, 1)
	for d: float in [-1.0, 0.0, 1.0]:
		var a := p(16, 0, d * 5.0)
		var b := p(38, -4 - absf(d) * 3.0, d * 11.0)
		var c := p(60, -14, d * 15.0)
		tube([a, b], [4.0, 3.0], "limb", 6)
		blob(b, Vector3.ONE * 3.6, "gbronze", 0.2, 0)
		tube([b, c, c + p(12, -10, d * 2.0)], [2.8, 2.0, 0.2], "claw", 5, 0.0)
	# Il piano della mano e' gia' specchiato dal rig: il pollice resta sullo
	# stesso lato locale per entrambe le mani, cosi' risulta specchiato una sola volta.
	tube([p(10, 2, 8.0), p(24, 6, 16.0), p(34, 2, 22.0)], [3.4, 2.4, 0.3], "claw", 5, 0.0)
	made["hand"] = _flush(root, "mano_%d" % i)
	made["links"] = []
	arms.append(made)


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


## luci solo sue: un taglio freddo da dietro che stacca la sagoma dal cielo, e il lampo
func _lights_new(root: Node3D) -> void:
	for row: Array in [[p(0, 330, -300), Color(0.45, 0.58, 1.0), 9.0, 520.0], [p(-220, 200, -160), Color(0.55, 0.45, 1.0), 4.0, 360.0],
			[p(220, 120, -120), Color(0.4, 0.55, 0.9), 3.0, 320.0], [p(0, 60, 140), Color(0.6, 0.62, 0.8), 0.9, 300.0]]:
		_lamp(root, row[0], row[1], row[2], row[3]).omni_attenuation = 0.7
	flash_light = _lamp(root, p(-60, 420, 60), Color(0.78, 0.86, 1.0), 0.0, 900.0)
	flash_light.name = "lampo"
	flash_light.omni_attenuation = 0.4
	flash_light.light_cull_mask = 0xFFFFF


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


## cio' che e' solido per le sue braccia: i due pilastri della cella e la campana stessa (il suo corpo)
func _solid(q: Vector3, r: float, xf: Transform3D) -> bool:
	var ax := absf(q.x)
	if ax > PILLAR_IN - r and ax < PILLAR_OUT + r and q.z > PILLAR_Z.x - r and q.z < PILLAR_Z.y + r and q.y < PILLAR_TOP:
		return true
	var l := xf.affine_inverse() * q      # nel corpo: la campana va da poco sotto la bocca alla corona
	if l.y > -6.0 and l.y < 112.0:
		var rad := lerpf(72.0, 30.0, clampf(l.y / 110.0, 0.0, 1.0))
		if Vector2(l.x, l.z).length() < rad + r * 0.5:
			return true
	return false


## solo i pilastri (per le prove): un osso che ci entra
static func in_pillar(a: Vector3, b: Vector3) -> bool:
	for k in 9:
		var q := a.lerp(b, k / 8.0)
		var ax := absf(q.x)
		if ax > PILLAR_IN + 1.0 and ax < PILLAR_OUT and q.z > PILLAR_Z.x and q.z < PILLAR_Z.y and q.y < PILLAR_TOP:
			return true
	return false


## quanto un osso (da a a b) entra nei solidi: punti lungo l'osso, saltando l'attacco (la spalla sta sulla campana)
func _hits(a: Vector3, b: Vector3, r: float, xf: Transform3D, skip_start: float) -> int:
	var n := 0
	for k in 9:
		var t := lerpf(skip_start, 1.0, k / 8.0)
		if _solid(a.lerp(b, t), r, xf):
			n += 1
	return n


## due ossa dalla spalla alla mano con il gomito scelto sul suo cerchio: libero dai solidi e vicino a "pref"
func _arm_ik(root_at: Vector3, want: Vector3, a: float, b: float, pref: Vector3, xf: Transform3D) -> Array:
	var d := want - root_at
	var length := maxf(d.length(), 1.0)
	var reach := (a + b) * 0.94
	if length > reach:
		want = root_at + d / length * reach
		length = reach
	var u := (want - root_at) / length
	var x := (a * a - b * b + length * length) / (2.0 * length)
	var h := sqrt(maxf(0.0, a * a - x * x))
	var centre := root_at + u * x
	var e1 := (pref - u * pref.dot(u))
	if e1.length() < 0.05:
		e1 = u.cross(Vector3.UP)
	e1 = e1.normalized()
	var e2 := u.cross(e1)
	var best_ang := 0.0
	var best_cost := INF
	for k in 36:
		var ang := wrapf(TAU * k / 36.0, -PI, PI)
		var elbow := centre + (e1 * cos(ang) + e2 * sin(ang)) * h
		var cost := absf(ang) + float(_hits(root_at, elbow, 14.0, xf, 0.35) + _hits(elbow, want, 11.0, xf, 0.0)) * 4.0
		if cost < best_cost:
			best_cost = cost
			best_ang = ang
	# il gomito resta vicino al piano preferito: evita che il vincolo alterni
	# due soluzioni opposte da un fotogramma all'altro
	best_ang = clampf(best_ang, -ELBOW_STEP, ELBOW_STEP)
	return [centre + (e1 * cos(best_ang) + e2 * sin(best_ang)) * h, want]


const ELBOW_STEP := 0.1         # radianti per fotogramma (circa 6 gradi)


func _place(node: Node3D, from: Vector3, to: Vector3) -> void:
	node.transform = Transform3D(_along(to - from), from * v)


## un osso orientato sul piano dell'arto (radice, giunto, punta): "side" e' la normale di quel piano, la stessa per le
## due ossa e la mano. Non dipende dall'alto e dal basso, quindi l'osso non gira mai su se stesso (niente "elica")
func _bone(node: Node3D, from: Vector3, to: Vector3, side: Vector3) -> void:
	var x := (to - from).normalized()
	var z := (side - x * side.dot(x)).normalized()
	if z.length() < 0.5:
		z = x.cross(Vector3.UP).normalized()
	# La direzione dell'osso resta esatta; solo il rollio viene limitato per
	# evitare il colpo di rotazione quando cambia il piano del gomito/polso.
	if node.has_meta("bone_ready"):
		var previous_z := node.transform.basis.z.normalized()
		var flat := (previous_z - x * previous_z.dot(x)).normalized()
		if flat.length() > 0.5 and z.length() > 0.5:
			var angle := atan2(x.dot(flat.cross(z)), clampf(flat.dot(z), -1.0, 1.0))
			var limit := deg_to_rad(8.0)
			if absf(angle) > limit:
				z = flat.slerp(z, limit / absf(angle)).normalized()
	else:
		node.set_meta("bone_ready", true)
	node.transform = Transform3D(Basis(x, z.cross(x), z), from * v)


## la normale del piano di un arto, tenuta continua fra un fotogramma e l'altro (non si ribalta)
var limb_side := {}
var arm_pts := [[], []]          # spalla, gomito, mano dell'ultimo fotogramma (per le prove)
func _side_of(key: String, root_at: Vector3, joint: Vector3, tip: Vector3, fallback: Vector3) -> Vector3:
	var n := (joint - root_at).cross(tip - joint)
	if n.length_squared() < 0.000001:      # solo se il piano non esiste davvero
		n = fallback
	n = n.normalized()
	if limb_side.has(key):
		var last: Vector3 = limb_side[key]
		if n.dot(last) < 0.0:
			n = -n
		n = last.lerp(n, 0.35).normalized()
	limb_side[key] = n
	return n


func pose(b: ClimbBoss, t: float, dt: float) -> void:
	if from_scene:
		_pose_from_scene(b, t, dt)
		return
	var o := b.body_origin()
	var bs := b.body_basis()
	var lit := 1.0
	var shown := true
	match b.state:
		"rise":
			lit = 0.0 if b.state_t < 1.0 else smoothstep(0.0, 1.0, (b.state_t - 5.0) / 1.4)
		"dead":
			var fall := clampf(b.dead_t / 1.8, 0.0, 1.0)
			# precipita all'indietro, oltre il bordo lontano: non sul tetto
			o += Vector3(0, -40.0 * fall - 300.0 * fall * fall, -230.0 * fall)
			bs = bs * Basis(Vector3.RIGHT, -0.8 * fall) * Basis(Vector3.FORWARD, 0.3 * fall)
			lit = 0.0
			shown = b.dead_t < 2.4
	var hurt := Vector3(randf_range(-2.0, 2.0), randf_range(-1.2, 1.2), 0) if b.hurt_flash > 0.0 else Vector3.ZERO
	var twitch := Vector3.ZERO
	if b.state == "fury":
		twitch = Vector3(sin(t * 41.0), sin(t * 37.0 + 1.0), 0) * 3.6
	elif b.state == "collapse" or (b.state == "open" and b.state_t > 3.4):
		twitch = Vector3(sin(t * 53.0), sin(t * 47.0 + 1.0), 0) * 2.4
	o += hurt + twitch + Vector3(0, sin(t * 0.8) * 1.5, 0)
	var lean := _body_lean(b, o, t)
	_spring_look(look_of(b, o), dt)
	if dt >= 0.5:
		tilt = lean
		tilt_vel = Vector3.ZERO
	else:
		for _k in clampi(ceili(dt / 0.016), 1, 8):
			var h := dt / clampi(ceili(dt / 0.016), 1, 8)
			tilt_vel += ((lean - tilt) * 38.0 - tilt_vel * 7.5) * h
			tilt += tilt_vel * h
	var crown := Vector3(0.0, 120.0, 0.0)
	var xf := Transform3D(bs, o) * Transform3D(Basis.IDENTITY, crown) * Transform3D(Basis.from_euler(tilt), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -crown)
	bs = xf.basis
	o = xf.origin
	collision_xf = xf
	bell_node.transform = Transform3D(bs, o * v)
	bell_node.visible = shown
	# il batacchio pende verso il basso e resta indietro quando oscilla
	clapper.rotation = Vector3(b.swing * 0.9 + sin(t * 1.3) * 0.05, 0.0, sin(t * 0.9) * 0.05)
	var beat := pow(maxf(0.0, sin(t * (8.0 if b.state == "fury" else (3.2 if b.state != "open" else 6.0)))), 6.0)
	heart_mat.emission_energy_multiplier = lit * (0.35 + 1.6 * beat)
	heart_light.light_energy = lit * (0.5 + 2.0 * beat)
	# gli occhi: spenti, poi si aprono uno alla volta; alla fine lampeggiano e si spengono
	for n in mask_eyes.size():
		var on := lit
		if b.state == "rise":
			on = clampf((b.state_t - 5.0 - n * 0.22) / 0.18, 0.0, 1.0)
		elif b.state == "collapse":
			on = 1.0 if randf() < 0.6 - b.state_t * 0.15 else 0.15
		var e: MeshInstance3D = mask_eyes[n]
		e.visible = shown and on > 0.05
		e.scale = Vector3(1.0, float(e.get_meta("sq", 0.5)) * (0.25 + 0.75 * on), 0.6) * (1.0 + 0.06 * sin(t * 7.0 + n))
	_pose_legs(b, xf, t, dt)
	_pose_arms(b, xf, t, dt)
	_pose_duel(b, xf, t, dt, shown)


## con la scena di Godot: tutto il modello segue la mossa della timeline; qui solo cio' che dipende dal duello
func _pose_from_scene(b: ClimbBoss, t: float, dt: float) -> void:
	var body := rules_xf(b)
	_spring_look(look_of(b, body.origin), dt)
	corpo.transform = scaled(body, v)
	mira.transform = scaled(aim_xf(), v)
	_play_moves(b, dt)
	var whole := corpo.transform * mira.transform * bell_node.transform
	_aim_arm(b, whole)
	var xf := scaled(whole, 1.0 / v)
	collision_xf = xf
	if b.hurt_flash > 0.0:      # il sussulto quando e' colpito
		bell_node.position += Vector3(randf_range(-2.0, 2.0), randf_range(-1.2, 1.2), 0) * v
	_plant_legs()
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
	_pose_chains(b, xf, t, shown)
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


## quanto si inclina il corpo, oltre a cio' che dicono le regole: si gira verso Kilgore, carica all'indietro prima dei
## colpi, rincula al tuono, trema quando suona. Gira attorno alla corona: gli isolatori (i bersagli) si spostano poco
func _body_lean(b: ClimbBoss, o: Vector3, t: float) -> Vector3:
	var look := look_of(b, o)
	var breathe := sin(t * 0.8) * 0.015 + sin(t * 0.33) * 0.01
	var lean := Vector3(breathe, look, sin(t * 0.47) * 0.02)
	match b.state:
		"slam_tel":
			var k := b.state_t / ClimbBoss.SLAM_TEL
			var side := clampf((b.target.x - o.x) / 120.0, -1.0, 1.0)
			if k < 0.4:      # si tira indietro e su, come chi prende la mira
				lean += Vector3(-0.12, side * 0.1, -side * 0.06)
			else:            # poi si sporge verso di lui
				lean += Vector3(0.09, side * 0.22, side * 0.05)
		"slam", "stuck":
			lean += Vector3(-0.1, 0.0, 0.0)      # il tuono lo fa rinculare
		"sweep_tel":
			lean += Vector3(-0.08, 0.0, sin(t * 3.0) * 0.03)
		"sweep":
			lean += Vector3(0.0, 0.0, sin(t * 2.2) * 0.05)
		"toll_tel":
			lean += Vector3(-0.16 * minf(1.0, b.state_t / ClimbBoss.TOLL_TEL), 0.0, 0.0)      # carica il rintocco
		"toll":
			lean += Vector3(0.12, 0.0, sin(t * 38.0) * 0.04)
		"open":
			lean += Vector3(0.03, 0.0, sin(t * 9.0) * 0.02 * minf(1.0, b.state_t))
		"fury":
			lean += Vector3(-0.12 + sin(t * 15.0) * 0.04, sin(t * 5.0) * 0.08, sin(t * 19.0) * 0.06)
		"collapse":
			lean += Vector3(sin(t * 6.1) * 0.08, sin(t * 4.3) * 0.12, sin(t * 7.7) * 0.1)
	return lean


## i pilastri della cella campanaria e i parapetti sono solidi per lui: mani e gomiti si fermano sulla superficie
const PILLAR_IN := 147.0        # faccia interna dei pilastri (x): la cella e' larga 1,35 volte (scena della vetta)
const PILLAR_OUT := 193.0
const PILLAR_Z := Vector2(-97.0, -63.0)
const PILLAR_TOP := 350.0
const PARAPET_X := 108.0
const PARAPET_TOP := 34.0


static func _push_out(q: Vector3, margin := 6.0) -> Vector3:
	var ax := absf(q.x)
	if ax > PILLAR_IN - margin and ax < PILLAR_OUT + margin and q.z > PILLAR_Z.x - margin and q.z < PILLAR_Z.y + margin and q.y < PILLAR_TOP:
		# esce dalla faccia piu' vicina: dentro la cella, davanti o dietro
		var to_in := ax - (PILLAR_IN - margin)
		var to_front := (PILLAR_Z.y + margin) - q.z
		var to_back := q.z - (PILLAR_Z.x - margin)
		var least := minf(to_in, minf(to_front, to_back))
		if least == to_in:
			q.x = signf(q.x) * (PILLAR_IN - margin)
		elif least == to_front:
			q.z = PILLAR_Z.y + margin
		else:
			q.z = PILLAR_Z.x - margin
	if absf(q.x) > PARAPET_X - margin and q.y < PARAPET_TOP and q.z > -86.0 and q.z < 88.0:
		q.x = signf(q.x) * (PARAPET_X - margin)
	return q


## dove si aggrappa: lo spigolo interno e davanti di ciascun pilastro, a meta' altezza del corpo
static func _grip_spot(i: int, sh_y: float, t: float) -> Vector3:
	var way := -1.0 if i == 0 else 1.0
	# la mano poggia sulla faccia interna del pilastro (da dentro la cella), poco sotto la spalla e un po' in avanti
	return Vector3(way * (PILLAR_IN - 5.0), sh_y - 95.0 + sin(t * 0.37 + i * 2.0) * 3.0, PILLAR_Z.y - 6.0)


## una molla un po' morbida: arriva con slancio e si assesta (niente movimenti "su binari")
func _spring(store: Array, vel: Array, i: int, want: Vector3, dt: float, stiff: float, damp: float, top_speed := INF) -> Vector3:
	if store[i] == Vector3.ZERO or dt >= 0.5:
		store[i] = want
		vel[i] = Vector3.ZERO
		return want
	var steps := clampi(ceili(dt / 0.016), 1, 8)
	var h := dt / steps
	for _k in steps:
		vel[i] = (vel[i] as Vector3) + ((want - (store[i] as Vector3)) * stiff - (vel[i] as Vector3) * damp) * h
		if (vel[i] as Vector3).length() > top_speed:      # un arto colossale ha un peso: non schizza
			vel[i] = (vel[i] as Vector3).normalized() * top_speed
		store[i] = (store[i] as Vector3) + (vel[i] as Vector3) * h
	return store[i]


## rumore morbido a piu' ritmi, diverso per ogni arto: il colosso non sta mai fermo uguale
static func _drift(t: float, seed_: float) -> Vector3:
	return Vector3(sin(t * 0.71 + seed_) + 0.5 * sin(t * 1.93 + seed_ * 2.1), sin(t * 0.53 + seed_ * 1.3) + 0.4 * sin(t * 2.3 + seed_), sin(t * 0.61 + seed_ * 0.7) + 0.5 * sin(t * 1.7 + seed_ * 1.9))


## quota minima del piede orientato, in unita' locali dell'osso. I vertici sono gia' in scala v.
func _foot_low_offset(i: int, basis: Basis) -> float:
	var low := INF
	for vertex: Vector3 in foot_support[i]:
		low = minf(low, (basis * vertex).y)
	return low if is_finite(low) else 0.0


## solleva il bersaglio della gamba finche' il punto piu' basso degli artigli non tocca il pavimento.
func _floor_safe_leg(i: int, hip: Vector3, foot: Vector3, pole: Vector3, toes: Vector3) -> Array:
	var bones := _two_bone(hip, foot, THIGH, SHIN, pole)
	var foot_basis := _along(toes)
	for _iteration in 4:
		var low := (bones[1] as Vector3).y + _foot_low_offset(i, foot_basis) / v
		var lift := maxf(0.0, FLOOR_CLEARANCE / v - low)
		if lift < 0.001:
			break
		foot.y += lift
		bones = _two_bone(hip, foot, THIGH, SHIN, pole)
	bones[0] = _push_out(bones[0], 8.0)
	return bones


func _pose_legs(b: ClimbBoss, xf: Transform3D, t: float, dt: float) -> void:
	var sweep_k := b.state_t / (ClimbBoss.SWEEP_TIME / b._speed()) if b.state == "sweep" else 0.0
	for i in 2:
		var way := -1.0 if i == 0 else 1.0
		var hip: Vector3 = xf * (HIP[i] as Vector3)
		# fermo: sposta il peso da un piede all'altro e ogni tanto alza un piede e gratta il bordo
		var step := pow(maxf(0.0, sin(t * 0.6 + i * PI)), 10.0)
		var want: Vector3 = PLANT[i] + Vector3(sin(t * 0.4 + i * PI) * 5.0, 2.0 + step * 16.0, step * 9.0)
		var pole: Vector3 = xf.basis * Vector3(way * 0.7, 0.2, 1.0)        # le ginocchia sempre in fuori e in avanti, come un ragno
		var stiff := 26.0
		match b.state:
			"rise":
				var unfold := smoothstep(0.0, 1.0, (b.state_t - ClimbBoss.PULL_AT) / 2.4)
				var tucked: Vector3 = xf * (HIP[i] + Vector3(way * 30.0, -60.0, 50.0))
				want = tucked.lerp(PLANT[i], unfold)
			"sweep_tel":      # per prendere lo slancio ritrae le gambe sotto la campana
				want = xf * (HIP[i] + Vector3(way * 26.0, -66.0, 34.0))
				stiff = 34.0
			"sweep":
				if sweep_k < ClimbBoss.FORTH:      # all'andata le stende e spazza il tetto
					want = Vector3(b.band_x + way * 24.0, 4.0, b.feet_z() + (6.0 if i == 1 else -6.0))
					stiff = 90.0
				else:                              # al ritorno le ritrae di nuovo
					want = xf * (HIP[i] + Vector3(way * 28.0, -70.0, -26.0))
					stiff = 30.0
			"toll", "open":
				want = PLANT[i] + Vector3(sin(t * 11.0 + i) * 3.0, 0.0, 0.0)      # si pianta per suonare
			"collapse", "dead":
				want = hip + Vector3(way * 30.0, -170.0, 40.0) + _drift(t * 4.0, i * 3.0) * 14.0
		var foot := _spring(smooth_foot, foot_vel, i, _push_out(want, 4.0), dt, stiff, 2.0 * sqrt(stiff) * 0.6)
		var toes := Vector3(way * 0.25, -0.35 - step * 0.3, 1.0)
		var bones: Array
		var on_floor: bool = foot.x * v > -39.0 and foot.x * v < 39.0 and foot.z * v > -46.0 and foot.z * v < 28.0
		if on_floor:
			bones = _floor_safe_leg(i, hip, foot, pole, toes)
		else:
			bones = _two_bone(hip, foot, THIGH, SHIN, pole)
			bones[0] = _push_out(bones[0], 8.0)
		var laxis := ((bones[1] as Vector3) - hip).normalized()
		var lside := _side_of("leg%d" % i, Vector3.ZERO, laxis, laxis + (pole - laxis * pole.dot(laxis)).normalized(), xf.basis * Vector3(way, 0, 0))
		var made: Dictionary = legs[i]
		_bone(made["thigh"], hip, bones[0], lside)
		_bone(made["shin"], bones[0], bones[1], lside)
		(made["foot"] as Node3D).transform = Transform3D(_along(toes), (bones[1] as Vector3) * v)
		for key: String in ["thigh", "shin", "foot"]:
			(made[key] as Node3D).visible = bell_node.visible


## LE BRACCIA A POSE (3 dic): ogni posa e' fatta di angoli (spalla in avanti, spalla in su, piano del gomito, piega
## del gomito) del braccio destro; il sinistro e' a specchio. Il movimento passa da una posa all'altra sugli angoli:
## nessun bersaglio da inseguire, quindi niente eliche ne' gomiti che saltano. Le pose sono calcolate con le ossa fuori
## da pilastri e campana (tools/pose_gigowatt.py) e si cambiano qui.
const POSES := {
	"aggrappato": Vector4(40, -48, -96, 114),     # mano sul bordo anteriore del pilastro, senza intersecarlo
	"evoca": Vector4(55, 50, 0, 35),              # alta a V verso il temporale
	"punta": Vector4(65, -40, 15, 30),            # tesa verso Kilgore, senza toccare terra
	"tuono": Vector4(70, -30, -30, 10),           # il colpo secco
	"catene": Vector4(105, 10, 0, 140),           # stretta alla catena
	"trascinato": Vector4(70, 45, 0, 100),       # pendolo: mani e artigli dentro la cella per tutto l'arco
}
var arm_par := [Vector4.ZERO, Vector4.ZERO]
var arm_par_vel := [Vector4.ZERO, Vector4.ZERO]
var arm_ready := false
var pose_override := ""          # per l'anteprima delle pose (--gigopose)
const GRIP_TRANSITION := 0.65    # secondi per passare dal vincolo libero alla presa della colonna
const ARM_JOINT_STEP := 0.087    # circa 5 gradi per frame a 60 Hz
var grip_blend := [0.0, 0.0]
var arm_joint_world: Array = [{}, {}]


## angoli -> gomito e mano nel corpo (braccio destro; il sinistro si specchia in x)
static func fk_local(par: Vector4, way: float) -> Array:
	var y := deg_to_rad(par.x)
	var e := deg_to_rad(par.y)
	var tw := deg_to_rad(par.z)
	var bend := deg_to_rad(par.w)
	var a := Vector3(cos(e) * cos(y), sin(e), cos(e) * sin(y))
	var side := a.cross(Vector3.UP).normalized()
	var up2 := side.cross(a)
	var bdir := up2 * cos(tw) + side * sin(tw)
	var f := a * cos(bend) + bdir * sin(bend)
	var mirror := Vector3(way, 1.0, 1.0)
	return [a * mirror, f * mirror]


## la posa voluta in ogni momento del duello (destra, sinistra)
func _wanted_poses(b: ClimbBoss) -> Array:
	if pose_override != "":
		return [POSES[pose_override], POSES[pose_override]]
	var grip: Vector4 = POSES["aggrappato"]
	match b.state:
		"rise":
			return [POSES["catene"], POSES["catene"]] if b.state_t < ClimbBoss.ROAR_AT else [grip, grip]
		"slam_tel", "slam", "stuck":
			var pointing := 0 if b.target.x < 0.0 else 1
			var k := b.state_t / ClimbBoss.SLAM_TEL if b.state == "slam_tel" else 1.0
			var out: Array = [POSES["evoca"], POSES["evoca"]]
			if k >= 0.38:
				out[pointing] = POSES["tuono"] if b.state != "slam_tel" else POSES["punta"]
			return out
		"sweep_tel", "toll_tel", "toll", "open":
			return [POSES["catene"], POSES["catene"]]
		"fury":
			return [POSES["evoca"], POSES["evoca"]]
		"sweep":
			return [POSES["trascinato"], POSES["trascinato"]] if absf(b.swing_v) > 0.25 else [POSES["catene"], POSES["catene"]]
		"collapse", "dead":
			return [POSES["evoca"], POSES["evoca"]]
	return [grip, grip]


func _arm_has_collision(sh: Vector3, elbow: Vector3, hand: Vector3, direction: Vector3, xf: Transform3D) -> bool:
	return _hits(sh, elbow, 24.0, xf, 0.28) > 0 or _hits(elbow, hand, 21.0, xf, 0.0) > 0 or _hits(hand, hand + direction * 72.0, 30.0, xf, 0.0) > 0


## vincolo applicato DOPO l'interpolazione delle pose: due transizioni sicure possono
## attraversare un pilastro a meta' strada, quindi il risultato va risolto nello spazio cartesiano.
func _constrain_arm(way: float, sh: Vector3, elbow: Vector3, hand: Vector3, direction: Vector3, xf: Transform3D, grip := 0.0) -> Array:
	var safe_x := lerpf(ARM_SAFE_X, PILLAR_IN + 6.0, grip)
	var safe_z := lerpf(PILLAR_Z.y + 80.0, PILLAR_Z.x - 17.0, grip)
	var grip_direction := Vector3(way * 0.16, -1.0, -0.30).normalized()
	if not _arm_has_collision(sh, elbow, hand, direction, xf) and absf(hand.x) <= safe_x:
		return [elbow, hand, direction.slerp(grip_direction, grip).normalized()]
	var safe_hand := hand
	safe_hand.x = way * minf(absf(safe_hand.x), safe_x)
	# Il confine si apre gradualmente verso la faccia posteriore della colonna.
	safe_hand.z = maxf(safe_hand.z, safe_z)
	safe_hand.y = maxf(safe_hand.y, 24.0)
	var bones := _arm_ik(sh, safe_hand, UPPER, FORE, elbow - sh, xf)
	var new_elbow: Vector3 = bones[0]
	var new_hand: Vector3 = bones[1]
	var new_direction := (new_hand - new_elbow).normalized()
	if _arm_has_collision(sh, new_elbow, new_hand, new_direction, xf):
		var free_rescue := Vector3(way * 70.0, sh.y + 35.0, PILLAR_Z.y + 110.0)
		var grip_rescue := Vector3(way * (PILLAR_IN + 6.0), sh.y - 105.0, PILLAR_Z.x - 17.0)
		bones = _arm_ik(sh, free_rescue.lerp(grip_rescue, grip), UPPER, FORE, Vector3(way, 0.4, 0.2).lerp(Vector3(-way * 0.4, -0.2, -1.0), grip), xf)
		new_elbow = bones[0]
		new_hand = bones[1]
		new_direction = (new_hand - new_elbow).normalized()
	return [new_elbow, new_hand, new_direction.slerp(grip_direction, grip).normalized()]


## Appoggio speciale per il fulmine: il braccio aggira lo spigolo interno e
## il palmo si appoggia sulla faccia posteriore della colonna. Non usiamo il
## vincolo che mantiene le mani al centro: qui il contatto con la pietra e' voluto.
func _column_grip_arm(way: float, sh: Vector3, xf: Transform3D) -> Array:
	# Il braccio aggira lo spigolo interno e appoggia il palmo sulla faccia
	# posteriore: il gomito resta dentro la cella e dietro la colonna.
	var hand := Vector3(way * (PILLAR_IN + 6.0), sh.y - 105.0, PILLAR_Z.x - 17.0)
	var pole := Vector3(-way * 0.4, -0.2, -1.0)
	var bones := _arm_ik(sh, hand, UPPER, FORE, pole, xf)
	# Dita verso il basso e appena verso il retro: la curvatura degli artigli
	# non deve attraversare la faccia posteriore quando si chiudono.
	var direction := Vector3(way * 0.16, -1.0, -0.30).normalized()
	return [bones[0], bones[1], direction]


## Conversione inversa della presa negli stessi quattro angoli di fk_local.
## Cosi' anche il contatto con la colonna passa dalla stessa molla delle altre pose.
static func _angles_from_arm(sh: Vector3, elbow: Vector3, hand: Vector3, way: float, xf: Transform3D) -> Vector4:
	var inverse := xf.basis.inverse()
	var a := (inverse * (elbow - sh)).normalized()
	var f := (inverse * (hand - elbow)).normalized()
	a.x *= way
	f.x *= way
	var side := a.cross(Vector3.UP)
	if side.length() < 0.001:
		side = Vector3.BACK
	side = side.normalized()
	var up2 := side.cross(a)
	var bend := acos(clampf(a.dot(f), -1.0, 1.0))
	var bdir := (f - a * cos(bend)) / maxf(sin(bend), 0.0001)
	return Vector4(
		rad_to_deg(atan2(a.z, a.x)),
		rad_to_deg(atan2(a.y, Vector2(a.x, a.z).length())),
		rad_to_deg(atan2(bdir.dot(side), bdir.dot(up2))),
		rad_to_deg(bend)
	)


static func _turn_toward(from: Vector3, target: Vector3, max_angle: float) -> Vector3:
	var angle := acos(clampf(from.dot(target), -1.0, 1.0))
	if angle <= max_angle or angle < 0.00001:
		return target
	return from.slerp(target, max_angle / angle).normalized()


func _pose_arms(b: ClimbBoss, xf: Transform3D, t: float, dt: float) -> void:
	var wanted := _wanted_poses(b)
	var snap := dt >= 0.5 or not arm_ready
	arm_ready = true
	for i in 2:
		var way := -1.0 if i == 0 else 1.0
		var sh: Vector3 = xf * (SHOULDER[i] as Vector3)
		var pointing := 0 if b.target.x < 0.0 else 1
		var gripping := b.state in ["slam_tel", "slam", "stuck"] and i != pointing
		if snap:
			grip_blend[i] = 1.0 if gripping else 0.0
		else:
			grip_blend[i] = move_toward(float(grip_blend[i]), 1.0 if gripping else 0.0, dt / GRIP_TRANSITION)
		var grip := smoothstep(0.0, 1.0, float(grip_blend[i]))
		var grip_pose := _column_grip_arm(way, sh, xf)
		var want: Vector4 = wanted[i]
		if gripping:
			# Anche la presa passa dalla stessa molla angolare delle altre pose.
			want = _angles_from_arm(sh, grip_pose[0], grip_pose[1], way, xf)
		else:
			want += Vector4(sin(t * 0.7 + i) * 2.0, sin(t * 0.5 + i * 2.0) * 2.0, 0.0, sin(t * 0.9 + i) * 3.0)
		if b.state == "collapse":
			want += Vector4(sin(t * 9.0 + i) * 12.0, sin(t * 7.0) * 15.0, 0.0, sin(t * 11.0 + i) * 20.0)
		if not gripping and b.state == "slam_tel" and b.state_t >= ClimbBoss.SLAM_LOCK:
			want += Vector4(sin(t * 31.0), sin(t * 27.0), 0.0, 0.0) * 1.5
		var cur: Vector4 = arm_par[i]
		want.z = cur.z + wrapf(want.z - cur.z, -180.0, 180.0)
		if snap:
			arm_par[i] = want
			arm_par_vel[i] = Vector4.ZERO
		else:
			var stiff := 55.0 if b.state in ["slam", "stuck"] else 18.0
			var damp := 2.0 * sqrt(stiff) * 0.95
			var steps := clampi(ceili(dt / 0.016), 1, 8)
			var h := dt / steps
			for _k in steps:
				arm_par_vel[i] = (arm_par_vel[i] as Vector4) + ((want - (arm_par[i] as Vector4)) * stiff - (arm_par_vel[i] as Vector4) * damp) * h
				arm_par[i] = (arm_par[i] as Vector4) + (arm_par_vel[i] as Vector4) * h
		var dirs := fk_local(arm_par[i], way)
		var a: Vector3 = xf.basis * (dirs[0] as Vector3)
		var f: Vector3 = xf.basis * (dirs[1] as Vector3)
		var elbow := sh + a.normalized() * UPPER
		var hand := elbow + f.normalized() * FORE
		var safe: Array
		if gripping and grip >= 0.999:
			safe = grip_pose
		else:
			safe = _constrain_arm(way, sh, elbow, hand, f.normalized(), xf, grip)
		var desired_a := ((safe[0] as Vector3) - sh).normalized()
		var desired_fore := ((safe[1] as Vector3) - (safe[0] as Vector3)).normalized()
		var desired_f := (safe[2] as Vector3).normalized()
		var desired_side := desired_a.cross(desired_f)
		desired_side = desired_side.normalized() if desired_side.length() > 0.01 else xf.basis * Vector3(0, 0, way)
		var desired := {
			"upper": desired_a,
			"fore": desired_fore,
			"hand_dir": desired_f,
			"hand_side": desired_side.slerp(Vector3(-way, 0.0, 0.0), grip).normalized(),
		}
		var previous: Dictionary = arm_joint_world[i]
		var current: Dictionary = desired
		if not snap and not previous.is_empty():
			var max_turn := ARM_JOINT_STEP * dt * 60.0
			current = {
				"upper": _turn_toward(previous["upper"], desired["upper"], max_turn),
				"fore": _turn_toward(previous["fore"], desired["fore"], max_turn),
				"hand_dir": _turn_toward(previous["hand_dir"], desired["hand_dir"], max_turn),
				"hand_side": _turn_toward(previous["hand_side"], desired["hand_side"], max_turn),
			}
		a = current["upper"]
		var fore_direction: Vector3 = current["fore"]
		elbow = sh + a * UPPER
		hand = elbow + fore_direction * FORE
		f = current["hand_dir"]
		var collision := _hits(sh, elbow, 48.0, xf, 0.28) > 0 or _hits(elbow, hand, 26.0, xf, 0.0) > 0
		if grip < 0.99:
			collision = collision or _hits(hand, hand + f * 72.0, 36.0, xf, 0.0) > 0
		if collision and not previous.is_empty():
			# L'ultima posa libera resta nello spazio mondo: non viene ruotata
			# dentro un pilastro dal movimento della campana.
			current = previous
			a = current["upper"]
			fore_direction = current["fore"]
			elbow = sh + a * UPPER
			hand = elbow + fore_direction * FORE
			f = current["hand_dir"]
		arm_joint_world[i] = current
		arm_pts[i] = [sh, elbow, hand]
		var bend_side := a.cross(fore_direction)
		var side := _side_of("arm%d" % i, Vector3.ZERO, a, a + (fore_direction - a * fore_direction.dot(a)).normalized(), xf.basis * Vector3(0, 0, way)) if bend_side.length() > 0.01 else xf.basis * Vector3(0, 0, way)
		var hand_side: Vector3 = current["hand_side"]
		var made: Dictionary = arms[i]
		_bone(made["upper"], sh, elbow, side)
		_bone(made["fore"], elbow, hand, side)
		_bone(made["hand"], hand, hand + f.normalized() * 10.0, hand_side)
		for key: String in ["upper", "fore", "hand"]:
			(made[key] as Node3D).visible = bell_node.visible


func _pose_chains(b: ClimbBoss, xf: Transform3D, t: float, shown: bool) -> void:
	var arcing := b.state in ["collapse", "fury"]
	for i in ClimbBoss.INS_N:
		var links: Array = chains[i]
		var anchor: Vector3 = ANCHORS[i]
		var whole := b.insulator_whole(i) and b.state != "dead"
		var top: Vector3 = xf * ((ClimbBoss.INS[i] as Vector3) + Vector3(0, 30.0, 0))
		# intera: tesa dalla trave all'isolatore; spezzata: pende dalla trave e dondola
		var end := top if whole else anchor + Vector3(sin(t * 1.1 + i) * 14.0, -150.0, cos(t * 0.8 + i) * 10.0)
		var count := clampi(int(anchor.distance_to(end) / LINK_STEP) + 1, 2, PER_CHAIN)
		for n in links.size():
			var link: MeshInstance3D = links[n]
			link.visible = n < count and (shown or not whole)
			if not link.visible:
				continue
			var k := float(n) / (count - 1)
			var sag := 0.0 if whole else 6.0
			var at := anchor.lerp(end, k) + Vector3(0, -sin(k * PI) * sag, 0)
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
