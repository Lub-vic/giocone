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
var mosse: AnimationPlayer
var arm_clip := ""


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


## i pilastri della cella campanaria e i parapetti sono solidi per lui: mani e gomiti si fermano sulla superficie
const PILLAR_IN := 147.0        # faccia interna dei pilastri (x): la cella e' larga 1,35 volte (scena della vetta)
const PILLAR_OUT := 193.0
const PILLAR_Z := Vector2(-97.0, -63.0)
const PILLAR_TOP := 350.0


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
