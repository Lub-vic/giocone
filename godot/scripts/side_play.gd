class_name SidePlay
extends RefCounted
## IL GIOCO DELLO SCORRIMENTO LATERALE. Si svolge nel mondo vero, sulla strada di SideRoad, in due misure: x = celle
## percorse lungo la strada, h = altezza sopra il suolo. Le regole sono QUELLE DEL RESTO DEL GIOCO: energia, stamina,
## mana, fiale, arma impugnata con le sue ricariche, colpo leggero e pesante, magie, schivata, danni dei nemici, anime
## lasciate dove si cade e riprese tornandoci. In piu' ci sono il salto e la mira in ogni direzione.

const JUMP := 9.2
const JUMP_AGAIN := 8.0
const JUMP_AGAIN_COST := 12.0
const GRAVITY := 24.0
const HERO_H := 1.95
const CROUCH_H := 1.15
const ROLL_SPEED := 11.5
const PX := 16.0                    # pixel del gioco per cella
const SIGHT := 19.0                 # celle: gli incontri compaiono appena fuori dall'inquadratura
const FIRE_EVERY := 125.0           # celle fra un falo' e l'altro (tratti brevi)
const MAX_ALIVE := 9
const DEATH_TIME := 2.6             # come nel resto del gioco

## nemici (vita e danni sono quelli del gioco): mezza larghezza, fascia colpibile sopra h, colore dei pezzi
const FOES := {
	"zombie": {"half": 0.55, "low": 0.0, "high": 1.9, "col": Color(0.27, 0.31, 0.24)},
	"ghoul": {"half": 0.6, "low": 0.0, "high": 1.7, "col": Color(0.33, 0.33, 0.36)},
	"skeleton": {"half": 0.55, "low": 0.0, "high": 2.1, "col": Color(0.55, 0.52, 0.42)},
	"skel_archer": {"half": 0.55, "low": 0.0, "high": 2.1, "col": Color(0.55, 0.52, 0.42)},
	"wolf": {"half": 0.8, "low": 0.0, "high": 1.3, "col": Color(0.2, 0.2, 0.23)},
	"spider": {"half": 0.8, "low": 0.0, "high": 1.0, "col": Color(0.14, 0.13, 0.17)},
	"cultist": {"half": 0.55, "low": 0.0, "high": 2.1, "col": Color(0.25, 0.09, 0.09)},
	"wraith": {"half": 0.6, "low": 0.1, "high": 2.2, "col": Color(0.25, 0.33, 0.42)},
	"bat": {"half": 0.65, "low": 0.3, "high": 1.4, "col": Color(0.19, 0.16, 0.23)},
	"crow": {"half": 0.65, "low": 0.4, "high": 1.7, "col": Color(0.08, 0.09, 0.12)},
	"harpy": {"half": 0.7, "low": 0.1, "high": 1.9, "col": Color(0.25, 0.2, 0.23)},
	"gargoyle": {"half": 0.8, "low": 0.0, "high": 2.0, "col": Color(0.24, 0.24, 0.26)},
	"knight_fallen": {"half": 0.75, "low": 0.0, "high": 2.4, "col": Color(0.25, 0.1, 0.12)},
	"occhio": {"half": 0.6, "low": 0.2, "high": 1.7, "col": Color(0.75, 0.72, 0.66)},
	"occhio_grosso": {"half": 0.95, "low": 0.0, "high": 2.1, "col": Color(0.75, 0.72, 0.66)},
	"teschio": {"half": 0.7, "low": 0.0, "high": 1.9, "col": Color(0.7, 0.66, 0.52)},
}
## le creature dello stormo prendono vita e danni da quelle del gioco: [quale, vita per, danni per]
const LIKE := {"occhio": ["bat", 1.0, 1.0], "occhio_grosso": ["harpy", 0.8, 1.0], "teschio": ["harpy", 3.5, 1.3]}
const FLYERS := ["bat", "crow", "harpy", "gargoyle"]

## cosa si incontra nei tre tratti della strada: gli incontri di terra...
const GROUPS := [
	[["wolf"], ["wolf", "wolf"], ["skeleton"], ["skeleton", "skel_archer"], ["ghoul", "ghoul"], ["skel_archer", "wolf"], ["ghoul", "skeleton"]],
	[["zombie", "zombie", "zombie"], ["spider", "spider"], ["cultist", "zombie"], ["ghoul", "spider"], ["cultist", "spider", "zombie"], ["zombie", "ghoul"]],
	[["skeleton", "skeleton", "skel_archer"], ["skel_archer", "skeleton"], ["wraith", "zombie"], ["cultist", "skel_archer", "skeleton"], ["wraith", "wraith"], ["ghoul", "wraith"]],
]
## ...e, di rado, una creatura volante: sempre UNA sola, mai stormi, e mai due in aria insieme
const AIR_GROUPS := [["crow"], ["bat", "harpy"], ["gargoyle", "harpy"]]
const AIR_EVERY := 65.0             # celle almeno fra un incontro volante e il successivo
const BAT_TIME := 8.0
const FLAT_RISE := 0.18             # dislivello massimo (celle) sotto un oggetto: sui pendii non si mette nulla

var road: SideRoad
var main: Node2D
var sk: W3DSkin
var rng := RandomNumberGenerator.new()
var clock := 0.0
var length := 0.0                  # in celle

var x := 0.0
var h := 0.0
var vx := 0.0
var vh := 0.0
var grounded := true
var jumps := 0
var crouch := false
var face := 1.0
var aim := Vector2.RIGHT
var walk_t := 0.0
var knock_t := 0.0
var roll_way := 1.0
var over := ""                     # "", "dead", "won"
var over_t := 0.0
var start_x := 0.0
var checkpoint := 0.0
var earned := 0
var falls := 0                     # quante volte si e' caduti in questa corsa
var shake := 0.0
var botto := 0.0                    # contraccolpo della camera: un solo affondo morbido che torna su, senza tremolio (Aracron)
var botto_v := 0.0
var stain := {}                    # le anime lasciate dove si e' caduti: {x, souls, node}

var shots: Array = []              # i tiri dell'eroe
var bolts: Array = []              # i tiri nemici
var foes: Array = []
var blocks: Array = []             # ostacoli: {kind: "tomb" | "wall" | "pit", a, b, top}
var urns: Array = []
var fires: Array = []              # i falo' lungo la strada: {x, node, lit}
var flashes: Array = []            # fendenti, fulmini, esplosioni: durano un attimo
var debris: Array = []
var meetings: Array = []           # incontri fissi lungo la strada: sempre negli stessi posti, si imparano
var stormo: Stormo = null          # lo stormo a meta' della Via (stormo.gd): una volta sola
var duello: Duello = null          # il picchiaduro in fondo alla pista della ruota (duello.gd)
var custode: GargoyleAnteprima = null   # il Gargoyle in fondo alla via (atto III)
var casellante: Casellante = null    # il gabelliere a due terzi della via (casellante.gd)
var tuono: Tuono = null            # le fonderie col cuore sul carretto (tuono.gd)
var knights_down := {}
var looks_made := {}                # per alternare le due figure approvate di lupo e scheletro
var quiet := false                 # nelle prove: nessun incontro
var nodes: Array = []              # tutto cio' che va tolto uscendo
var bersagli: Array = []           # punti colpibili dei boss colossali: {pos: Callable -> Vector2(x, quota), r, hit: Callable(heavy)}
var reticle: Node3D

var use_auto := false              # le prove guidano coi comandi qui sotto
var auto := {}
var auto_bubble := Vector2.ZERO     # nelle prove: dove va la bolla dello stormo
var mouse_t := 0.0
var _jump_held := false


func setup(r: SideRoad) -> void:
	road = r
	main = r.main
	sk = main.skin as W3DSkin
	rng.seed = int(main.world_seed) + 6007
	length = road.length / Game.TS
	start_x = road.s / Game.TS
	x = start_x
	checkpoint = x
	if road.spec.get("rissa", false):
		reticle = _cube_node(Vector3(0.14, 0.14, 0.14), Color(1.0, 0.95, 0.6, 0.15))
		tuono = Tuono.new()
		tuono.setup(self)
		return
	_lay_fires()
	_lay_blocks()
	_lay_urns()
	ViaSegni.posa(self)
	_plan_meetings()
	if not road.spec.has("tratte") and not bool(main.persist.get("stormo", false)):
		stormo = Stormo.new()
		stormo.setup(self)
		stormo.clear_ground()
	if str(road.spec.get("premio", "")) == "ruota":
		_lay_wheel(length - 1.2)
		if not bool(main.persist.get("duello_pioggia", false)):
			duello = Duello.new()
			duello.setup(self)
	reticle = _cube_node(Vector3(0.14, 0.14, 0.14), Color(1.0, 0.95, 0.6, 0.15))
	if str(road.spec.get("custode", "")) == "gargoyle" and not quiet and not use_auto:
		custode = GargoyleAnteprima.metti(self, length - 10.0 - x)
	if Casellante.vuole(self):
		casellante = Casellante.new()
		casellante.setup(self)


const WHEEL := 0.65      # la ruota in fondo alla via: grande quanto una ruota di carro accanto a Kilgore


## in fondo alla via, piantata nel fango, la ruota da recuperare
func _lay_wheel(at: float) -> void:
	var node := _prop("ruota")
	node.scale = Vector3.ONE * WHEEL
	node.position = node_pos(at, 0.62 * WHEEL + 0.12)
	var way := road.heading(at * PX)
	node.rotation = Vector3(0.18, atan2(-way.x, -way.y) + 0.35, 0.12)      # di tre quarti, un po' affondata e storta


# ------------------------------------------------------------------ dove si sta nel mondo
func cell(at: float) -> Vector2:
	return road.point(at * Game.TS) / Game.TS


## per i nodi rigidi (figure, tiri, urne, pezzi): una sola quota, quella del terreno nel punto in cui stanno
func node_pos(at: float, up: float, aside := 0.0) -> Vector3:
	var c := cell(at) + road.heading(at * Game.TS).orthogonal() * aside
	return Vector3(c.x, sk.elev_at(c.x, c.y) + up, c.y)


## per cio' che deve appoggiarsi al terreno (fosse, muri, sarcofagi): la quota la aggiunge lo shader
func ground_pos(at: float) -> Vector3:
	var c := cell(at)
	return Vector3(c.x, 0.0, c.y)


## per la camera e per la mira: con la quota del terreno
func eye_pos(at: float, up: float) -> Vector3:
	var c := cell(at)
	return Vector3(c.x, sk.elev_at(c.x, c.y) + up, c.y)


## orientamento di un oggetto lungo la strada: la sua x locale segue la via
func _along(at: float) -> Basis:
	var way := road.heading(at * Game.TS)
	return Basis(Vector3.UP, atan2(-way.y, way.x))


func _dir3(at: float, v: Vector2) -> Vector3:
	var way := road.heading(at * Game.TS)
	return Vector3(way.x * v.x, v.y, way.y * v.x)


# ------------------------------------------------------------------ linee dritte sul terreno che sale e scende
## il vettore vero da "from" a "to" (x lungo la strada, y sopra il suolo di quel punto): il dislivello e' compreso
func straight(from: Vector2, to: Vector2) -> Vector2:
	return Vector2(to.x - from.x, to.y + ground_at(to.x) - from.y - ground_at(from.x))


## avanza un tiro in linea retta: "y" e' la sua quota vera; "p" resta altezza sopra il suolo, per i bersagli
func _fly(s: Dictionary, dt: float) -> Vector2:
	var v: Vector2 = s["v"]
	var at := (s["p"] as Vector2).x + v.x * dt
	s["y"] = float(s["y"]) + v.y * dt
	var p := Vector2(at, float(s["y"]) - ground_at(at))
	s["p"] = p
	return p


# ------------------------------------------------------------------ nodi
func _mesh_node(o: W3DBuilder, mat: Material = null) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = o.mesh()
	mi.material_override = mat if mat != null else sk.stand_material()
	n.add_child(mi)
	sk.vp.add_child(n)
	nodes.append(n)
	return n


func _cube_node(size: Vector3, col: Color) -> Node3D:
	var o := W3DBuilder.new()
	o.box(Transform3D.IDENTITY, size, col, 0.06, 8)
	return _mesh_node(o)


## gli oggetti lungo la via sono scene di Godot (scenes/scorrimento/, da modificare nell'editor): qui si mettono al
## loro posto; i pezzi segnati con la meta "mat" prendono il materiale vivo (figure e oggetti, o ostacoli)
const PROPS := "res://scenes/scorrimento/%s.tscn"


func _prop(name: String) -> Node3D:
	var n: Node3D = (load(PROPS % name) as PackedScene).instantiate()
	SceneBake.live_materials(n, {"stand": sk.stand_material(), "prop": sk.mat_prop})
	sk.vp.add_child(n)
	nodes.append(n)
	return n


func _free(n: Node3D) -> void:
	nodes.erase(n)
	if is_instance_valid(n):
		n.queue_free()


func shutdown() -> void:
	if casellante != null:
		casellante.shutdown()
	if tuono != null:
		tuono.shutdown()
	if duello != null:
		duello.shutdown()
	if stormo != null:
		stormo.shutdown()
	# uscendo a meta' le anime rimaste in terra tornano in tasca
	if not stain.is_empty():
		main.player.souls += int(stain["souls"])
		stain = {}
	for n in nodes:
		if is_instance_valid(n):
			n.queue_free()
	nodes.clear()
	for list in [shots, bolts, foes, blocks, urns, fires, flashes, debris, bersagli]:
		list.clear()


## cubetti che saltano via e ricadono sul terreno
func burst(at: float, up: float, col: Color, n: int, force := 1.0, size := 0.12) -> void:
	for i in n:
		var s := rng.randf_range(0.7, 1.4) * size
		var k := rng.randf_range(0.8, 1.15)
		var node := _cube_node(Vector3(s, s, s), Color(col.r * k, col.g * k, col.b * k, col.a))
		debris.append({"node": node, "x": at + rng.randf_range(-0.3, 0.3), "h": up + rng.randf_range(-0.3, 0.5), "z": rng.randf_range(-0.4, 0.4),
				"vx": rng.randf_range(-3.5, 3.5) * force, "vh": rng.randf_range(0.5, 6.5) * force, "vz": rng.randf_range(-1.6, 1.6),
				"t": rng.randf_range(0.5, 1.2)})


func _update_debris(dt: float) -> void:
	for i in range(debris.size() - 1, -1, -1):
		var d: Dictionary = debris[i]
		d["t"] = float(d["t"]) - dt
		d["vh"] = float(d["vh"]) - 18.0 * dt
		d["x"] = float(d["x"]) + float(d["vx"]) * dt
		d["h"] = float(d["h"]) + float(d["vh"]) * dt
		d["z"] = float(d["z"]) + float(d["vz"]) * dt
		if float(d["h"]) < 0.06:
			d["h"] = 0.06
			d["vh"] = absf(float(d["vh"])) * 0.3
			d["vx"] = float(d["vx"]) * 0.7
		var node: Node3D = d["node"]
		node.position = node_pos(d["x"], d["h"], d["z"])
		node.rotation += Vector3(7.0, 5.0, 3.0) * dt
		if float(d["t"]) <= 0.0:
			_free(node)
			debris.remove_at(i)


## segni brevi (fendente, fulmine, onda): cubi messi in fila che svaniscono. Le altezze si contano tutte dal suolo di
## "from_x", cosi' il disegno resta dritto anche sui pendii invece di copiarne il profilo.
func _flash_cubes(points: Array, col: Color, size: float, time: float, from_x: float) -> void:
	var base := ground_at(from_x)
	for p: Vector2 in points:
		var node := _cube_node(Vector3(size, size, size), col)
		var c := cell(p.x)
		node.position = Vector3(c.x, base + p.y, c.y)
		flashes.append({"node": node, "t": time, "full": time})


func _update_flashes(dt: float) -> void:
	for i in range(flashes.size() - 1, -1, -1):
		var f: Dictionary = flashes[i]
		f["t"] = float(f["t"]) - dt
		(f["node"] as Node3D).scale = Vector3.ONE * clampf(float(f["t"]) / float(f["full"]), 0.15, 1.0)
		if float(f["t"]) <= 0.0:
			_free(f["node"])
			flashes.remove_at(i)


# ------------------------------------------------------------------ falo', ostacoli, urne
## la strada va dritta abbastanza da metterci qualcosa
func _straight(at: float) -> bool:
	return absf(road.heading((at - 2.0) * Game.TS).angle_to(road.heading((at + 2.0) * Game.TS))) < 0.42


## quota del terreno sotto un punto della strada
func ground_at(at: float) -> float:
	var c := cell(at)
	return sk.elev_at(c.x, c.y)


## il terreno e' in piano per "half" celle da una parte e dall'altra?
func flat(at: float, half: float) -> bool:
	var low := 1e9
	var high := -1e9
	var count := int(ceil((half + 1.0) * 2.0))
	for i in range(-count, count + 1):
		var g := ground_at(at + (half + 1.0) * i / count)
		low = minf(low, g)
		high = maxf(high, g)
	return high - low <= FLAT_RISE


func _fire_node(at: float, lit: bool) -> Node3D:
	var node := _prop("falo_acceso" if lit else "falo_spento")
	node.position = node_pos(at, 0.0, -1.7)      # di fianco alla via, dalla parte lontana
	if lit:
		_flame(node)
	return node


## la fiamma del falo': lingue sottili e luminose che ondeggiano, una luce calda che sfarfalla, ogni tanto una scintilla
var flames: Array = []


func _flame(node: Node3D) -> void:
	var tongues: Array = []
	for k in 9:
		var a := TAU * k / 9.0 + rng.randf() * 0.5
		var r := 0.0 if k == 0 else rng.randf_range(0.1, 0.3)
		var top := 1.5 if k == 0 else rng.randf_range(0.7, 1.25)
		var o := W3DBuilder.new()
		var cols := [Color(1.0, 0.6, 0.16, 0.5), Color(1.0, 0.4, 0.08, 0.6), Color(0.9, 0.22, 0.05, 0.72)]
		var wides := [0.2, 0.14, 0.08]
		for sg in 3:
			var seg := top / 3.0
			o.box(Transform3D(Basis(Vector3.UP, a + sg * 0.4), Vector3(0, seg * (sg + 0.5), 0)), Vector3(wides[sg], seg, wides[sg]), cols[sg], 0.05, 8)
		var mi := MeshInstance3D.new()
		mi.mesh = o.mesh()
		mi.material_override = sk.stand_material()
		mi.position = Vector3(cos(a) * r, 0.18, sin(a) * r)
		node.add_child(mi)
		tongues.append({"mi": mi, "ph": rng.randf() * TAU, "sp": rng.randf_range(5.0, 9.0), "base": mi.position})
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.58, 0.22)
	l.omni_range = 12.0
	l.position = Vector3(0, 1.9, 0.9)
	l.shadow_enabled = false
	node.add_child(l)
	flames.append({"node": node, "tongues": tongues, "light": l, "ph": rng.randf() * TAU})


func _update_flames(_dt: float) -> void:
	for i in range(flames.size() - 1, -1, -1):
		var f: Dictionary = flames[i]
		if not is_instance_valid(f["node"]) or not nodes.has(f["node"]):
			flames.remove_at(i)
			continue
		var t := Time.get_ticks_msec() / 1000.0
		for tg: Dictionary in f["tongues"]:
			var mi: MeshInstance3D = tg["mi"]
			var w := 0.75 + 0.35 * sin(t * float(tg["sp"]) + float(tg["ph"])) + 0.15 * sin(t * 17.0 + float(tg["ph"]) * 2.0)
			mi.scale = Vector3(1.0 - 0.25 * (w - 0.75), w, 1.0 - 0.25 * (w - 0.75))
			mi.position = Vector3(tg["base"]) + Vector3(0.05 * sin(t * 3.1 + float(tg["ph"])), 0.0, 0.05 * cos(t * 2.7 + float(tg["ph"])))
		var l: OmniLight3D = f["light"]
		l.light_energy = 60.0 + 16.0 * sin(t * 9.0 + float(f["ph"])) + 4.0 * sin(t * 23.0 + float(f["ph"]))


## sulla Via della Cenere due soli falo' (8 dic): il primo salva soltanto, il secondo salva e ristora
func _lay_fires() -> void:
	fires.append({"x": start_x, "node": _fire_node(start_x + 1.5, true), "lit": true, "rest": true})
	if not road.spec.has("tratte"):
		var run := length - start_x
		_add_fire(start_x + run * 0.25, false)
		_add_fire(start_x + run * 0.73, true)
		return
	var at := start_x + FIRE_EVERY
	while at < length - 50.0:
		at = maxf(at, _add_fire(at, true) - 14.0) + FIRE_EVERY


## un falo' spento vicino a "at"; restituisce dove e' finito
func _add_fire(at: float, rest: bool) -> float:
	var spot := at
	# in piano: si cerca un poco piu' avanti
	while not (_straight(spot) and flat(spot, 1.0)) and spot < minf(at + 60.0, length - 12.0):
		spot += 1.0
	if flat(spot, 1.0):
		fires.append({"x": spot, "node": _fire_node(spot, false), "lit": false, "rest": rest})
	return spot


func near_fire(at: float, margin: float) -> bool:
	return fires.any(func(f): return absf(float(f["x"]) - at) < margin)


func _update_fires() -> void:
	for f: Dictionary in fires:
		if not f["lit"] and grounded and absf(x - float(f["x"])) < 1.4:
			f["lit"] = true
			_free(f["node"])
			f["node"] = _fire_node(f["x"], true)
			checkpoint = f["x"]
			if f["rest"]:
				_rest()
				main.say("FALO' ACCESO")
			else:
				main.say("FALO' ACCESO: SALVA, MA NON RISTORA")
			main.snd("bonfire")


## al falo' che ristora, come nel resto del gioco: energia e fiale tornano piene
func _rest() -> void:
	var p: Player = main.player
	p.hp = p.max_hp
	p.st = p.max_st
	p.mana = p.max_mana
	p.flasks = p.max_flasks


func _lay_blocks() -> void:
	var at := start_x + 28.0
	var order := ["tomb", "pit", "wall", "pit", "tomb"]
	var n := 0
	while at < length - 26.0:
		if _straight(at) and flat(at, 1.8) and not near_fire(at, 9.0):
			_add_block(order[n % order.size()], at)
			n += 1
			at += rng.randf_range(24.0, 40.0)
		else:
			at += 3.0


func _add_block(kind: String, at: float) -> void:
	var wide: float = {"tomb": 2.4, "wall": 0.8, "pit": 1.9}[kind]
	var top: float = {"tomb": 1.05, "wall": 1.15, "pit": 0.0}[kind]
	# (le estrazioni a caso che faceva il vecchio muro e la vecchia fossa: le vie e gli incontri restano gli stessi)
	for i in {"wall": 54, "pit": 24}.get(kind, 0):
		rng.randf()
	var node := _prop({"tomb": "sarcofago", "wall": "muro_%d" % (int(at) % 3), "pit": "fossa"}[kind])
	node.transform = Transform3D(_along(at), ground_pos(at))
	blocks.append({"kind": kind, "a": at - wide * 0.5, "b": at + wide * 0.5, "top": top, "node": node})


func block_at(at: float, margin := 0.0) -> Dictionary:
	for b: Dictionary in blocks:
		if at > float(b["a"]) - margin and at < float(b["b"]) + margin:
			return b
	return {}


func _lay_urns() -> void:
	var at := start_x + 40.0
	while at < length - 20.0:
		if block_at(at, 1.5).is_empty() and flat(at, 0.6) and not near_fire(at, 6.0):
			_add_urn(at)
			at += rng.randf_range(62.0, 90.0)
		else:
			at += 2.0


func _add_urn(at: float) -> void:
	var node := _prop("urna")
	node.transform = Transform3D(_along(at), node_pos(at, 0.0))
	urns.append({"x": at, "node": node})


## un'urna rotta lascia anime, oppure ridà una fiala se ne manca
func _break_urn(u: Dictionary) -> void:
	var at: float = u["x"]
	burst(at, 0.7, Color(0.4, 0.25, 0.15), 14)
	main.snd("slam")
	_free(u["node"])
	urns.erase(u)
	var p: Player = main.player
	if p.flasks < p.max_flasks and rng.randf() < 0.5:
		p.flasks += 1
		main.say("UNA FIALA")
	else:
		var got := 30 + rng.randi() % 40
		earned += got
		p.add_souls(got)
		main.say("%d ISTANTI" % got)


# ------------------------------------------------------------------ gli incontri
func part_at(at: float) -> float:
	return clampf((at - start_x) / maxf(length - start_x, 1.0), 0.0, 1.0)


func _plan_meetings() -> void:
	meetings.clear()
	var at := start_x + 20.0
	var last := -1
	var air_at := at                   # dove si e' incontrato l'ultimo volante
	var air_seen := [0, 0, 0]
	while at < length - 30.0:
		var part := part_at(at)
		var zone := int(road.spec["tema"]) if road.spec.has("tema") else (0 if part < 0.34 else (1 if part < 0.67 else 2))
		if near_fire(at, 9.0):
			at += 4.0
			continue
		var group: Array
		if at - air_at >= AIR_EVERY:
			var air: Array = AIR_GROUPS[zone]
			group = [air[int(air_seen[zone]) % air.size()]]
			air_seen[zone] = int(air_seen[zone]) + 1
			air_at = at
		else:
			var list: Array = GROUPS[zone]
			var pick := rng.randi() % list.size()
			if pick == last:
				pick = (pick + 1) % list.size()
			last = pick
			group = list[pick]
		meetings.append({"x": at, "group": group, "done": false, "id": meetings.size()})
		# piu' ci si avvicina alla cattedrale, piu' fitti
		at += rng.randf_range(11.0, 17.0) * lerpf(1.1, 0.85, part)
	for part in [0.31, 0.975]:
		var spot: float = start_x + (length - start_x) * float(part)
		meetings = meetings.filter(func(m): return absf(float(m["x"]) - spot) > 14.0 or m.has("knight"))
		meetings.append({"x": spot, "group": ["knight_fallen"], "done": false, "id": 900 + int(part * 10), "knight": true, "last": part > 0.9})


## quanto picchiano e quanto reggono: i numeri del gioco, un poco piu' duri verso la fine
func hardness(at: float) -> float:
	return lerpf(0.85, 1.15, part_at(at))


func add_foe(kind: String, at: float, up := 0.0) -> Dictionary:
	var node := SideRigs.make(sk, _look_of(kind))
	nodes.append(node)
	var mult := hardness(at)
	var hp := 0.0
	var dmg := 0.0
	var souls := 0
	if Enemy.CHAMPS.has(kind):
		var c: Dictionary = Enemy.CHAMPS[kind]
		hp = float(c["hp"]) * mult * 1.6
		dmg = float(c["dmg"]) * 1.2 * mult
		souls = int(c["souls"])
	else:
		var like: Array = LIKE.get(kind, [kind, 1.0, 1.0])
		var d: Array = Enemy.DEFS[like[0]]
		hp = float(d[1]) * mult * 1.2 * float(like[1])
		dmg = float(d[6]) * 1.3 * mult * float(like[2])
		souls = int(d[5])
	var f := {"kind": kind, "x": at, "h": up, "vx": 0.0, "vh": 0.0, "hp": hp, "max": hp, "dmg": dmg, "souls": souls, "t": 0.0,
			"life": 0.0, "state": "idle", "face": -1.0, "flash": 0.0, "slow": 0.0, "node": node, "home": up, "cd": rng.randf_range(0.3, 1.0), "hit_once": false}
	match kind:
		"zombie":
			if rng.randf() < 0.3:      # qualcuno sta ancora sotto terra
				f["state"] = "rise"
				burst(at, 0.1, Color(0.2, 0.14, 0.09), 8, 0.6)
		"spider":
			f["state"] = "hang"
			f["h"] = 3.9
		"gargoyle":
			f["state"] = "perch"
	foes.append(f)
	return f


## lupi e scheletri hanno due figure ciascuno: si alternano
func _look_of(kind: String) -> String:
	var other: String = {"wolf": "wolf_shadow", "skeleton": "skeleton_rags"}.get(kind, "")
	if other == "":
		return kind
	var n: int = looks_made.get(kind, 0)
	looks_made[kind] = n + 1
	return other if n % 2 == 1 else kind


func _meet(m: Dictionary) -> void:
	if m.has("knight") and knights_down.has(m["id"]):
		return
	var i := 0
	for kind: String in m["group"]:
		if FLYERS.has(kind) and foes.any(func(o): return FLYERS.has(o["kind"]) and absf(float(o["x"]) - x) < SIGHT):
			continue
		var at := float(m["x"]) + i * 2.4
		if not block_at(at, 1.0).is_empty():
			at += 2.8
		var up := 0.0
		if kind == "bat":
			up = rng.randf_range(0.8, 2.6)
		elif kind == "crow":
			up = rng.randf_range(2.2, 3.4)
		elif kind == "harpy":
			up = 4.4
		var b := block_at(at, 2.5)
		if kind in ["skel_archer", "gargoyle"] and not b.is_empty() and b["kind"] == "tomb":
			at = (float(b["a"]) + float(b["b"])) * 0.5
			up = float(b["top"])
		var f := add_foe(kind, at, up)
		f["home"] = up
		if kind == "bat":
			f["vx"] = -rng.randf_range(3.6, 5.2)
		elif kind == "crow":
			f["vx"] = -rng.randf_range(3.0, 4.2)
		if m.has("knight"):
			f["meeting"] = m["id"]
			f["last"] = m["last"]
			main.say("CAVALIERE CADUTO" if not m["last"] else "L'ULTIMO CUSTODE DELLA STRADA")
			main.snd("roar")
		i += 1


func _spawn() -> void:
	if quiet or (stormo != null and stormo.active()) or (casellante != null and casellante.active()):
		return
	for m: Dictionary in meetings:
		if not m["done"] and x + SIGHT >= float(m["x"]) and x < float(m["x"]) + 6.0:
			if foes.size() >= MAX_ALIVE and not m.has("knight"):
				continue
			m["done"] = true
			_meet(m)


## il cavaliere in campo, per la sua barra della vita
func boss_foe() -> Dictionary:
	if casellante != null and not casellante.barra().is_empty():
		return casellante.barra()
	if custode != null and is_instance_valid(custode) and not custode.barra().is_empty():
		return custode.barra()
	for f: Dictionary in foes:
		if f.has("meeting") and absf(float(f["x"]) - x) < 24.0:
			return f
	return {}


# ------------------------------------------------------------------ comandi
func _jump_pressed() -> bool:
	var held := Input.is_physical_key_pressed(KEY_SPACE)
	for pad in Input.get_connected_joypads():
		held = held or Input.is_joy_button_pressed(pad, JOY_BUTTON_A)
	var edge := held and not _jump_held
	_jump_held = held
	return edge


## il tasto del salto tenuto premuto (i trampolini dello stormo)
func jump_held() -> bool:
	return bool(auto.get("hold", false)) if use_auto else _jump_held


func _input_now(dt: float) -> Dictionary:
	if use_auto:
		var out := {"dir": 0.0, "up": 0.0, "down": 0.0, "jump": false, "roll": false, "attack": false, "heavy": false,
				"spell1": false, "spell2": false, "aim": Vector2.ZERO}
		out.merge(auto, true)
		for k in ["jump", "roll", "heavy", "spell1", "spell2"]:
			auto[k] = false
		return out
	var p: Player = main.player
	var click := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	# la barra spaziatrice qui salta: non deve anche colpire
	var fire := p.act_held("attack") and (click or not Input.is_physical_key_pressed(KEY_SPACE))
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	mouse_t = maxf(0.0, mouse_t - dt)
	if click or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.get_last_mouse_velocity().length() > 20.0:
		mouse_t = 2.0
	var pointed := Vector2.ZERO
	if stick.length() > 0.4:
		pointed = Vector2(stick.x, -stick.y).normalized()
		mouse_t = 0.0
	elif mouse_t > 0.0:
		var screen := main.get_viewport().get_visible_rect().size
		pointed = screen_aim(main.get_viewport().get_mouse_position() / screen)
	return {"dir": Input.get_axis("move_left", "move_right"), "up": Input.get_action_strength("move_up"),
			"down": Input.get_action_strength("move_down"), "jump": _jump_pressed(), "roll": p.act("dash"), "attack": fire,
			"heavy": p.act("heavy"), "spell1": p.act("spell1"), "spell2": p.act("spell2"), "aim": pointed}


## la direzione dal petto dell'eroe al punto indicato sullo schermo (0..1)
func screen_aim(at: Vector2) -> Vector2:
	var view := Vector2(sk.vp.size)
	var chest := sk.cam.unproject_position(eye_pos(x, h + 1.2))
	var d := at * view - chest
	return Vector2(d.x, -d.y).normalized() if d.length() > 4.0 else Vector2(face, 0.0)


## stick o mouse hanno la precedenza; altrimenti i tasti: otto direzioni
func aim_from(inp: Dictionary) -> Vector2:
	var out: Vector2 = inp["aim"]
	if out.length() < 0.1:
		var up: float = float(inp["up"]) - float(inp["down"])
		var side: float = inp["dir"]
		if absf(up) > 0.35:
			out = Vector2(signf(side) if absf(side) > 0.35 else 0.0, signf(up)).normalized()
		else:
			out = Vector2(signf(side) if absf(side) > 0.35 else face, 0.0)
	# coi piedi a terra non si colpisce dentro il terreno; in discesa pero' si puo' mirare lungo il pendio
	if grounded and out.y < -0.15:
		var side := signf(out.x) if absf(out.x) > 0.2 else face
		var drop := minf(0.0, ground_at(x + side * 5.0) - ground_at(x)) / 5.0
		var want := out.y / maxf(absf(out.x), 0.2)
		out = Vector2(side, maxf(want, drop) if drop < -0.08 else 0.0).normalized()
	return out


func _duel_input() -> Dictionary:
	if use_auto:
		var out := {"dir": 0.0, "down": 0.0, "jump": false, "punch": false, "kick": false, "block": false, "chrono": false,
				"spell1": false, "spell2": false}
		out.merge(auto, true)
		for k in ["jump", "punch", "kick", "chrono", "spell1", "spell2"]:
			auto[k] = false
		return out
	var p: Player = main.player
	# la barra spaziatrice qui salta: non deve anche colpire
	var punch := p.act("attack") and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or not Input.is_physical_key_pressed(KEY_SPACE))
	return {"dir": Input.get_axis("move_left", "move_right"), "down": Input.get_action_strength("move_down"),
			"jump": _jump_pressed(), "punch": punch, "kick": p.act("heavy"),
			"block": Input.is_action_pressed("parry") or Input.is_action_pressed("dash"), "chrono": p.act("summon"),
			"spell1": p.act("spell1"), "spell2": p.act("spell2")}


# ------------------------------------------------------------------ il passo
func _smorza(dt: float) -> void:
	shake = lerpf(shake, 0.0, 1.0 - exp(-dt * 6.0))
	for i in 4:
		botto_v += (-botto * 170.0 - botto_v * 19.0) * dt * 0.25
		botto += botto_v * dt * 0.25


## la camera accusa un peso che cade; "forza" sono le celle al secondo verso il basso
func affondo(forza: float) -> void:
	botto_v = minf(botto_v, -forza)


func step(dt: float) -> void:
	clock += dt
	_smorza(dt)
	var p: Player = main.player
	p.t += dt
	if over != "":
		over_t -= dt
		_update_debris(dt)
		_update_flashes(dt)
		if over_t <= 0.0:
			if over == "won":
				main.side_run_stop(true)
				return
			_back_to_checkpoint()
		_place_hero()
		return
	p.tick_vitals(dt)
	if casellante != null and casellante.locked():      # la trasformazione e il derby: la corsa sta ferma
		casellante.step(dt)
		_update_debris(dt)
		if casellante.derby == null or over != "":      # nel derby Kilgore lo sposta lui
			_place_hero()
		return
	if tuono != null:
		tuono.step(dt)
		_update_flashes(dt)
		_update_debris(dt)
		return
	# durante il duello valgono solo le sue regole
	if duello != null:
		if duello.active():
			duello.step(dt, _duel_input())
			_update_flashes(dt)
			_update_debris(dt)
			return
		duello.step(dt, {})
	var inp := _input_now(dt)
	if use_auto and p.drink_t <= 0.0:
		if inp.get("flask", false) and p.flasks > 0 and p.hp < p.max_hp and p.idle():
			p.drink_t = 0.85
			auto["flask"] = false
	p.tick_flask(dt)
	_move(inp, dt)
	_fight(inp, dt)
	_update_shots(dt)
	_spawn()
	if stormo != null and over == "":
		stormo.step(dt)
	if casellante != null and over == "":
		casellante.step(dt)
	_update_foes(dt)
	if over == "":
		_update_bolts(dt)
	_update_flashes(dt)
	_update_debris(dt)
	if over == "":
		_update_fires()
		_update_flames(dt)
		_update_stain()
	if over == "" and x >= length - 2.0:
		over = "won"
		over_t = 2.5
		main.say(str(road.spec.get("fine", "LA VIA DELLA CENERE E' PERCORSA")))
		main.snd("level")
	_place_hero()


## la superficie piu' alta sotto i piedi, non sopra "from"
func floor_under(at: float, from: float) -> float:
	var best := -1e9
	var b := block_at(at, 0.12)
	if b.is_empty() or b["kind"] != "pit":
		best = 0.0
	else:
		var inner := at > float(b["a"]) + 0.1 and at < float(b["b"]) - 0.1
		best = -1.4 if inner else 0.0
	if not b.is_empty() and b["kind"] != "pit" and float(b["top"]) <= from + 0.28:
		best = maxf(best, float(b["top"]))
	return best


## un muro o un sarcofago fermano chi non e' abbastanza alto
func _blocked_x(from: float, to: float, up: float) -> float:
	for b: Dictionary in blocks:
		if b["kind"] == "pit" or up > float(b["top"]) - 0.28:
			continue
		if from <= float(b["a"]) - 0.25 and to > float(b["a"]) - 0.25:
			return float(b["a"]) - 0.25
		if from >= float(b["b"]) + 0.25 and to < float(b["b"]) + 0.25:
			return float(b["b"]) + 0.25
	return to


## finche' l'ultimo custode e' in piedi la strada finisce davanti a lui
func _limit() -> float:
	if custode != null and is_instance_valid(custode) and not custode.fine:
		return length - 15.0
	for f: Dictionary in foes:
		if f.get("last", false):
			return length - 5.0
	return length


func rolling() -> bool:
	return main.player.dash_t > 0.0


func _pace() -> float:
	var p: Player = main.player
	var slow := 1.0
	if p.atk_t > 0.0 or p.heavy_t > 0.0:
		slow = 0.4
	if p.drink_t > 0.0:
		slow = 0.35
	if p.slow_t > 0.0:
		slow *= 0.55
	return clampf(p.speed / PX, 4.6, 6.4) * slow * (1.0 + p.bv("b_mv"))


func _move(inp: Dictionary, dt: float) -> void:
	var p: Player = main.player
	knock_t = maxf(0.0, knock_t - dt)
	var dir: float = inp["dir"] if absf(float(inp["dir"])) > 0.25 else 0.0
	crouch = grounded and float(inp["down"]) > 0.4 and not rolling()
	aim = aim_from(inp)
	var attacking: bool = inp["attack"] or inp["heavy"] or inp["spell1"] or inp["spell2"] or p.atk_t > 0.0 or p.heavy_t > 0.0
	# nello stormo mouse e levetta destra muovono la bolla: Kilgore guarda dove cammina
	if stormo != null and stormo.active():
		attacking = false
		inp = inp.duplicate()
		inp["aim"] = Vector2.ZERO
	if absf(aim.x) > 0.25 and (attacking or (inp["aim"] as Vector2).length() > 0.1):
		face = signf(aim.x)
	elif dir != 0.0:
		face = signf(dir)
	# la schivata, come nel resto del gioco: costa stamina e per un attimo non si viene colpiti
	if inp["roll"] and p.dash_cd <= 0.0 and p.dash_t <= 0.0 and p.drink_t <= 0.0 and p.spend(22.0):
		p.dash_t = 0.28
		p.dash_cd = 0.35
		p.heavy_t = 0.0
		roll_way = signf(dir) if dir != 0.0 else face
		p.inv = maxf(p.inv, 0.22 + 0.03 * p.r("agile") + 0.004 * p.a("des"))
		main.snd("roll")
		burst(x, h + 0.3, Color(0.4, 0.38, 0.5), 6, 0.35, 0.08)
	if rolling():
		p.dash_t -= dt
		vx = roll_way * ROLL_SPEED
	elif knock_t <= 0.0:
		var want := 0.0 if crouch else dir * _pace()
		vx = want if grounded else move_toward(vx, want, 24.0 * dt)
	if inp["jump"] and not crouch and knock_t <= 0.0:
		if grounded:
			vh = JUMP
			grounded = false
			jumps = 1
			main.snd("roll")
		elif jumps < 2 and p.spend(JUMP_AGAIN_COST):
			vh = JUMP_AGAIN
			jumps = 2
			burst(x, h + 0.1, Color(0.5, 0.55, 0.65, 0.7), 6, 0.35, 0.08)
			main.snd("swing")
	var before := h
	var back := start_x
	var far := _limit()
	# lo scontro col boss si svolge in un'arena piana: entrati, non si torna indietro sulla collina
	if custode != null and is_instance_valid(custode) and not custode.fine and x >= length - GargoyleAnteprima.ARENA_DA:
		back = maxf(back, length - GargoyleAnteprima.ARENA_DA)
	if stormo != null and stormo.penned():
		back = stormo.center - Stormo.HALF
		far = stormo.center + Stormo.HALF
	if casellante != null and casellante.active():
		back = maxf(back, casellante.indietro())
		far = minf(far, casellante.avanti())
	x = clampf(_blocked_x(x, x + vx * dt, h), back, far)
	if grounded:
		var under := floor_under(x, h + 0.3)
		if under > -0.5 and h - under < 0.4:
			h = under
		else:
			grounded = false
			jumps = maxi(jumps, 1)
	if not grounded:
		vh -= GRAVITY * dt
		h += vh * dt
		if vh <= 0.0:
			var land := floor_under(x, before + 0.1)
			if land > -0.5 and h <= land:
				h = land
				vh = 0.0
				grounded = true
				jumps = 0
	if h < -0.9:
		_fell_in_pit()
	if grounded:
		walk_t += dt * absf(vx) * 1.7


func _fell_in_pit() -> void:
	var b := block_at(x, 0.3)
	var back := x - 1.2 if b.is_empty() else (float(b["a"]) - 0.8 if vx >= 0.0 else float(b["b"]) + 0.8)
	burst(x, 0.2, Color(0.2, 0.14, 0.08), 10, 0.7)
	var p: Player = main.player
	p.inv = 0.0
	strike_hero(p.max_hp * 0.2, 0.0)
	if over == "":
		x = back
		h = 0.0
		vh = 0.0
		vx = 0.0
		grounded = true
	else:
		h = -0.9


# ------------------------------------------------------------------ i colpi dell'eroe: le regole dell'arma impugnata
func _fight(inp: Dictionary, dt: float) -> void:
	var p: Player = main.player
	# nello stormo non si colpisce: l'arma e' la bolla
	if stormo != null and stormo.active():
		p.heavy_t = 0.0
		return
	for i in 2:
		if inp["spell%d" % (i + 1)]:
			cast(i)
	var w := p.weapon()
	var f: Dictionary = Rpg.FAM[w["f"]]
	var ranged := bool(f["ranged"])
	if inp["heavy"] and p.idle() and p.st > 0.0 and p.spend(float(f["hc"]) * Rpg.st_mult(w)):
		p.heavy_t = float(f["hw"])
	elif inp["attack"] and p.atk_cd <= 0.0 and p.idle() and p.st > 0.0:
		_attack(w, f, ranged)
	if p.heavy_t > 0.0:
		p.heavy_t -= dt
		if p.heavy_t <= 0.0:
			main.snd("slam")
			p.atk_dur = 0.3
			p.atk_t = 0.3
			p.atk_cd = float(f["hcd"]) * Rpg.cd_mult(w)
			if ranged:
				_fire(w, f, true)
			else:
				_slash(float(f["reach"]) + Rpg.reach_add(w), float(f["arc"]) + 0.2, p.dmg() * float(f["hm"]), true)


## il colpo leggero: stessa spesa di stamina, stessa ricarica e stessa serie di tre del resto del gioco
func _attack(w: Dictionary, f: Dictionary, ranged: bool) -> void:
	var p: Player = main.player
	if not p.spend(float(f["lc"]) * Rpg.st_mult(w)):
		return
	main.snd("swing")
	var cdm := Rpg.cd_mult(w) / (1.0 + 0.07 * p.rl("corvo"))
	if ranged:
		p.atk_dur = 0.18
		p.atk_t = 0.18
		p.atk_cd = float(f["lcd"]) * cdm
		_fire(w, f, false)
		return
	p.combo = p.combo + 1 if p.combo_t > 0.0 else 1
	p.combo_t = 0.7
	var big := p.combo >= 3
	if big:
		p.combo = 0
	p.atk_dur = 0.26 if big else 0.2
	p.atk_t = p.atk_dur
	p.atk_cd = float(f["lcd"]) * (1.45 if big else 1.0) * cdm
	_slash(float(f["reach"]) * (1.28 if big else 1.0) + Rpg.reach_add(w), float(f["arc"]) * (1.4 if big else 1.0),
			p.dmg() * float(f["lm"]) * (1.7 if big else 1.0), big)


func chest_height() -> float:
	return 0.65 if crouch else 1.15


## il fendente: un arco attorno alla mira, lungo quanto l'arma
func _slash(reach_px: float, arc: float, dmg: float, heavy: bool) -> void:
	var p: Player = main.player
	var reach := (reach_px + 3.0 * p.r("lama")) / PX + 0.55
	var from := Vector2(x, h + chest_height())
	var points: Array = []
	for i in 9:
		var a := aim.angle() + lerpf(-arc, arc, i / 8.0) * 0.85
		points.append(from + Vector2.from_angle(a) * reach * 0.92)
	_flash_cubes(points, Color(0.85, 0.9, 1.0, 0.25), 0.2 if heavy else 0.13, 0.16, from.x)
	for f: Dictionary in foes.duplicate():
		if not _targetable(f):
			continue
		var spec: Dictionary = FOES[f["kind"]]
		for up in [float(spec["low"]) + 0.2, (float(spec["low"]) + float(spec["high"])) * 0.5, float(spec["high"]) - 0.2]:
			var d := straight(from, Vector2(float(f["x"]), float(f["h"]) + up))
			if d.length() < reach + float(spec["half"]) and (absf(angle_difference(aim.angle(), d.angle())) < arc or d.length() < 0.7):
				hurt_foe(f, dmg, heavy)
				p.mana = minf(p.max_mana, p.mana + 0.7)
				break
	for b: Dictionary in bersagli.duplicate():
		var bp: Vector2 = (b["pos"] as Callable).call()
		var bd := straight(from, bp)
		if bd.length() < reach + float(b["r"]) and (absf(angle_difference(aim.angle(), bd.angle())) < arc or bd.length() < 0.9):
			(b["hit"] as Callable).call(heavy)
	for u: Dictionary in urns.duplicate():
		if straight(from, Vector2(float(u["x"]), 0.6)).length() < reach + 0.4:
			_break_urn(u)
	for b: Dictionary in bolts:      # la lama taglia frecce e malefici
		if b["kind"] != "wave" and straight(from, b["p"]).length() < reach:
			b["t"] = 0.0


## il tiro delle armi a distanza: gli stessi colpi del resto del gioco, ma nella direzione della mira
func _fire(w: Dictionary, f: Dictionary, heavy: bool) -> void:
	var p: Player = main.player
	var fam := str(w["f"])
	var dmg: float = p.dmg() * (float(f["hm"]) if heavy else float(f["lm"]))
	match fam:
		"staff":
			_add_shot(aim, 270.0 if heavy else 230.0, dmg, 0.9, 0, 26.0 / PX if heavy else 0.0, Color(0.7, 0.45, 1.0, 0.2), "orb")
		"pistol":
			_add_shot(aim.rotated(rng.randf_range(-0.03, 0.03)), 340.0, dmg, 0.8, 1 if heavy else 0, 0.0, Color(1.0, 0.9, 0.55, 0.2), "round")
		"smg":
			for i in (6 if heavy else 1):
				_add_shot(aim.rotated(rng.randf_range(-0.12, 0.12)), 330.0, dmg / (3.0 if heavy else 1.0), 0.7, 0, 0.0, Color(1.0, 0.85, 0.45, 0.2), "round")
		"shotgun":
			for i in (9 if heavy else 6):
				_add_shot(aim.rotated(rng.randf_range(-0.30, 0.30)), rng.randf_range(240.0, 300.0), dmg / 3.0, 0.32, 1, 0.0, Color(1.0, 0.8, 0.4, 0.2), "round")
			main.snd("slam")
		"laserpistol":
			var n := 3 if heavy else 1
			for i in n:
				_add_shot(aim.rotated((i - (n - 1) * 0.5) * 0.12), 380.0, dmg / (1.5 if heavy else 1.0), 0.8, 2 if heavy else 0, 0.0, Color(0.4, 0.95, 1.0, 0.1), "beam")
		"rocket":
			_add_shot(aim, 190.0, dmg, 1.4, 0, (44.0 if heavy else 34.0) / PX, Color(1.0, 0.55, 0.2, 0.2), "orb")
			main.snd("slam")
		"plasma":
			_add_shot(aim, 250.0, dmg, 1.0, 3 if heavy else 1, (18.0 if heavy else 12.0) / PX, Color(0.55, 1.0, 0.5, 0.1), "orb")
		_:
			_add_shot(aim, 270.0 if heavy else 230.0, dmg, 0.9, 5 if heavy else 0, 0.0, Color(0.95, 0.88, 0.6, 0.6), "arrow")


func _add_shot(way: Vector2, speed_px: float, dmg: float, time: float, pierce: int, blast: float, col: Color, look: String) -> void:
	var o := W3DBuilder.new()
	match look:
		"orb":
			var big := 0.34 if blast > 0.0 else 0.24
			o.box(Transform3D.IDENTITY, Vector3(big, big, big), col, 0.1, 8)
			for k in 3:
				var s := big * (0.7 - k * 0.2)
				o.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.24 + k * 0.2)), Vector3(s, s, s), Color(col.r * 0.6, col.g * 0.5, col.b * 0.8, 0.4), 0.1, 8)
		"arrow":
			o.box(Transform3D.IDENTITY, Vector3(0.07, 0.07, 0.75), Color(0.6, 0.5, 0.35), 0.05, 8)
			o.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.4)), Vector3(0.15, 0.15, 0.14), col, 0.05, 8)
		"beam":
			o.box(Transform3D.IDENTITY, Vector3(0.09, 0.09, 0.9), col, 0.02, 8)
		_:
			o.box(Transform3D.IDENTITY, Vector3(0.11, 0.11, 0.3), col, 0.05, 8)
	var node := _mesh_node(o)
	var from := Vector2(x, h + chest_height()) + way * 0.75
	var v := way * speed_px / PX
	shots.append({"p": from, "y": ground_at(x) + from.y, "v": v, "t": time, "node": node, "dmg": dmg, "pierce": pierce, "blast": blast, "col": col, "hit": []})
	_aim_node(node, from, v, 0.0)


func _aim_node(node: Node3D, p: Vector2, v: Vector2, spin: float) -> void:
	node.position = node_pos(p.x, p.y)
	var d := _dir3(p.x, v.normalized())
	if d.length_squared() > 0.01:
		node.basis = Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.BACK)
		if spin != 0.0:
			node.basis = node.basis * Basis(Vector3.RIGHT, spin)


func _update_shots(dt: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		if i >= shots.size():
			continue
		var s: Dictionary = shots[i]
		s["t"] = float(s["t"]) - dt
		var gone := false
		for part in 3:      # a passi: un tiro veloce non deve attraversare nessuno
			_fly(s, dt / 3.0)
			if _shot_hits(s):
				gone = true
				break
			var q: Vector2 = s["p"]
			var wall := block_at(q.x)
			var solid: float = 0.0 if wall.is_empty() or wall["kind"] == "pit" else float(wall["top"])
			if q.y < solid:
				gone = true
				burst(q.x, maxf(q.y, 0.1), Color(0.5, 0.5, 0.55), 3, 0.3, 0.07)
				break
		var p: Vector2 = s["p"]
		_aim_node(s["node"], p, s["v"], 0.0)
		if gone or float(s["t"]) <= 0.0 or absf(p.x - x) > 24.0 or p.y > 14.0:
			if float(s["blast"]) > 0.0:
				_explode(p, float(s["blast"]), float(s["dmg"]) * 0.7, s["col"], s["hit"])
			_free(s["node"])
			shots.remove_at(i)


func _explode(at: Vector2, radius: float, dmg: float, col: Color, skip: Array) -> void:
	var points: Array = []
	for k in 10:
		points.append(at + Vector2.from_angle(TAU * k / 10.0) * radius * 0.8)
	_flash_cubes(points, col, 0.24, 0.22, at.x)
	for f: Dictionary in foes.duplicate():
		if _targetable(f) and not skip.has(f["node"]) and straight(at, Vector2(float(f["x"]), float(f["h"]) + 0.9)).length() < radius + 0.4:
			hurt_foe(f, dmg, false)
	for b: Dictionary in bersagli.duplicate():
		if straight(at, (b["pos"] as Callable).call()).length() < radius + float(b["r"]):
			(b["hit"] as Callable).call(false)


func _targetable(f: Dictionary) -> bool:
	return foes.has(f) and not (f["state"] in ["rise", "gone"])


func _inside(f: Dictionary, p: Vector2, pad := 0.0) -> bool:
	var spec: Dictionary = FOES[f["kind"]]
	return absf(p.x - float(f["x"])) < float(spec["half"]) + pad and p.y > float(f["h"]) + float(spec["low"]) - pad - 0.1 \
			and p.y < float(f["h"]) + float(spec["high"]) + pad


## ritorna true se il tiro si consuma
func _shot_hits(s: Dictionary) -> bool:
	var p: Vector2 = s["p"]
	for f: Dictionary in foes:
		if not _targetable(f) or (s["hit"] as Array).has(f["node"]):
			continue
		if _inside(f, p, 0.08):
			(s["hit"] as Array).append(f["node"])
			# lo scheletro con lo scudo para spesso cio' che gli arriva di fronte
			if f["kind"] == "skeleton" and f["state"] == "idle" and signf(float(f["face"])) != signf((s["v"] as Vector2).x) and rng.randf() < 0.45:
				burst(p.x, p.y, Color(0.8, 0.7, 0.4, 0.5), 5, 0.5, 0.08)
				main.snd("hit")
				return true
			hurt_foe(f, float(s["dmg"]), false)
			var mp: Player = main.player
			mp.mana = minf(mp.max_mana, mp.mana + 0.7)
			s["pierce"] = int(s["pierce"]) - 1
			return int(s["pierce"]) < 0
	for b: Dictionary in bersagli.duplicate():
		if (s["hit"] as Array).has(b):
			continue
		if ((b["pos"] as Callable).call() as Vector2).distance_to(p) < float(b["r"]) + 0.1:
			(s["hit"] as Array).append(b)
			(b["hit"] as Callable).call(false)
			s["pierce"] = int(s["pierce"]) - 1
			return int(s["pierce"]) < 0
	for u: Dictionary in urns:
		if absf(p.x - float(u["x"])) < 0.65 and p.y < 1.35:
			_break_urn(u)
			return true
	for b: Dictionary in bolts:
		if b["kind"] == "curse" and (b["p"] as Vector2).distance_to(p) < 0.55:
			burst(p.x, p.y, Color(0.4, 0.7, 0.35, 0.4), 8, 0.5, 0.09)
			b["t"] = 0.0
			return true
	return false


# ------------------------------------------------------------------ magie: stesse spese, ricariche e forze
func cast(slot: int) -> void:
	var p: Player = main.player
	var id: String = p.spells[slot]
	if id in ["cura", "rigenera", "scudo"]:
		p.cast(slot)
		return
	if id == "" or p.spell_cd[slot] > 0.0 or p.drink_t > 0.0 or rolling() or p.heavy_t > 0.0:
		return
	var sd: Dictionary = Rpg.SPELLS[id]
	if p.mana < float(sd["cost"]):
		main.say("MANA INSUFFICIENTE")
		return
	p.mana -= float(sd["cost"])
	p.spell_cd[slot] = float(sd["cd"])
	p.cast_t = 0.3
	var power := p.bd() * p.spell_pow()
	var from := Vector2(x, h + chest_height())
	match id:
		"dardo":
			_add_shot(aim, 210.0, power * 2.0, 0.9, 3, 0.0, Color(0.7, 0.4, 1.0, 0.1), "orb")
			main.snd2("incantesimo_dardo", "swing")
		"nova":
			_explode(from, 58.0 / PX, power * 2.2, Color(1.0, 0.55, 0.15, 0.15), [])
			shake = maxf(shake, 0.35)
			main.snd2("incantesimo_nova", "slam")
		"fulmine":
			var near := foes.filter(func(f): return _targetable(f) and Vector2(float(f["x"]) - x, float(f["h"]) - h).length() < 150.0 / PX)
			near.sort_custom(func(a, b): return absf(float(a["x"]) - x) < absf(float(b["x"]) - x))
			var left := maxi(1, int(p.run_w.get("catena", 0)))
			for f: Dictionary in near.slice(0, left):
				var to := from + straight(from, Vector2(float(f["x"]), float(f["h"]) + 1.0))
				var points: Array = []
				for k in 12:
					var t := (k + 1) / 12.0
					points.append(from.lerp(to, t) + Vector2(0.0, rng.randf_range(-0.28, 0.28) * (1.0 - t * t)))
				_flash_cubes(points, Color(0.75, 0.9, 1.0, 0.05), 0.13, 0.18, from.x)
				hurt_foe(f, power * 1.8, false)
			main.snd2("incantesimo_fulmine", "roar" if not near.is_empty() else "swing")
		"gelo":
			var points: Array = []
			for k in 18:
				points.append(from + aim.rotated(rng.randf_range(-0.65, 0.65)) * rng.randf_range(0.8, 72.0 / PX))
			_flash_cubes(points, Color(0.65, 0.9, 1.0, 0.2), 0.18, 0.3, from.x)
			for f: Dictionary in foes.duplicate():
				var d := straight(from, Vector2(float(f["x"]), float(f["h"]) + 0.9))
				if _targetable(f) and d.length() < 72.0 / PX and absf(angle_difference(aim.angle(), d.angle())) < 0.7:
					f["slow"] = 3.5
					hurt_foe(f, power * 1.2, false)
			main.snd2("incantesimo_gelo", "swing")


func hurt_foe(f: Dictionary, dmg: float, heavy: bool) -> void:
	if not foes.has(f):
		return
	f["hp"] = float(f["hp"]) - dmg
	f["flash"] = 0.14
	if f["state"] == "perch":
		f["state"] = "idle"
	# un colpo pesante interrompe chi sta per colpire (non il cavaliere)
	if heavy and f["kind"] != "knight_fallen" and f["state"] == "windup":
		f["state"] = "idle"
		f["cd"] = 0.8
	if float(f["hp"]) > 0.0:
		main.snd2("colpo_" + str(f["kind"]), "colpo_default")
		return
	var spec: Dictionary = FOES[f["kind"]]
	burst(f["x"], float(f["h"]) + 0.9, spec["col"], 40 if f["kind"] == "knight_fallen" else 16, 1.0, 0.14)
	main.snd2("morte_" + str(f["kind"]), "morte_default")
	earned += int(f["souls"])
	main.player.add_souls(int(f["souls"]))
	if f.has("meeting"):
		knights_down[f["meeting"]] = true
		shake = 0.8
	_free(f["node"])
	foes.erase(f)


# ------------------------------------------------------------------ danni e morte, come nel resto del gioco
## "way": da che parte spinge il colpo (lungo la strada). Armatura, scudo e invulnerabilita' li conta il gioco.
func strike_hero(dmg: float, way: float) -> bool:
	var p: Player = main.player
	if p.inv > 0.0 or over != "":
		return false
	var before := p.hp + p.shield
	p.hurt(dmg, road.heading(x * Game.TS) * way)
	if p.hp + p.shield >= before:
		return false
	shake = 0.5
	if over == "" and way != 0.0:
		knock_t = 0.2
		vx = way * 4.2
		if grounded:
			grounded = false
			vh = 3.2
			jumps = 1
	burst(x, h + 1.1, Color(0.5, 0.05, 0.07), 7, 0.55, 0.1)
	return true


## si cade: le anime restano a terra in quel punto, e si riparte dall'ultimo falo'
func die() -> void:
	if over != "":
		return
	var p: Player = main.player
	falls += 1
	shake = 0.8
	p.hp = 0.0
	if not stain.is_empty():      # una macchia sola: quella vecchia si perde
		_free(stain["node"])
		stain = {}
	if p.souls > 0:
		var o := W3DBuilder.new()
		for k in 5:
			var s := 0.42 - k * 0.07
			o.box(Transform3D(Basis(Vector3.UP, k * 0.6), Vector3(0, 0.2 + k * 0.24, 0)), Vector3(s, 0.2, s), Color(0.25, 1.0, 0.65, 0.12 - k * 0.015), 0.1, 8)
		var at := clampf(x, start_x, length - 3.0)
		if not block_at(at, 0.6).is_empty():
			at = float(block_at(at, 0.6)["a"]) - 0.9
		var node := _mesh_node(o)
		node.position = node_pos(at, 0.0)
		stain = {"x": at, "souls": p.souls, "node": node}
		p.souls = 0
	over = "dead"
	over_t = DEATH_TIME
	main.snd("death")
	burst(x, h + 0.9, Color(0.45, 0.03, 0.08), 30, 1.0, 0.13)


func _update_stain() -> void:
	if stain.is_empty():
		return
	var node: Node3D = stain["node"]
	node.rotation.y += 0.03
	if absf(x - float(stain["x"])) < 0.9 and h < 1.6:
		var got := int(stain["souls"])
		main.player.souls += got
		burst(stain["x"], 1.0, Color(0.25, 1.0, 0.65, 0.2), 20, 0.7, 0.1)
		main.say("ISTANTI RIPRESI: %d" % got)
		main.snd("level")
		_free(node)
		stain = {}


func _clear_enemies() -> void:
	for list in [foes, bolts, shots]:
		for e: Dictionary in list:
			_free(e["node"])
		list.clear()


## si riparte da un falo': gli incontri piu' avanti tornano al loro posto
func _restart_at(at: float) -> void:
	_clear_enemies()
	if stormo != null:
		stormo.reset()
	if casellante != null:
		casellante.reset()
	if custode != null and is_instance_valid(custode):
		custode.reset()
	over = ""
	x = at
	h = 0.0
	vx = 0.0
	vh = 0.0
	grounded = true
	jumps = 0
	face = 1.0
	knock_t = 0.0
	var p: Player = main.player
	_rest()
	p.inv = 1.5
	p.slow_t = 0.0
	p.dash_t = 0.0
	p.heavy_t = 0.0
	p.atk_t = 0.0
	p.atk_cd = 0.0
	p.drink_t = 0.0
	for m: Dictionary in meetings:
		m["done"] = float(m["x"]) < at + 4.0 or (m.has("knight") and knights_down.has(m["id"]))
	road.cam_ready = false
	# si torna lontano: il terreno sotto i piedi va costruito subito, il resto arriva camminando
	var seen := sk.pos
	sk.pos = road.point(x * Game.TS) / Game.TS - sk.world_off
	sk._stream_near()
	sk.pos = seen


func _back_to_checkpoint() -> void:
	_restart_at(checkpoint)
	main.say("TI RIALZI AL FALO'")


# ------------------------------------------------------------------ nemici
func _hero_top() -> float:
	return h + (CROUCH_H if crouch or rolling() else HERO_H)


## l'eroe e' dentro il raggio davanti al nemico? (reach = celle dal centro)
func _in_reach(f: Dictionary, reach: float, low := 0.0, high := 2.0) -> bool:
	var dx := x - float(f["x"])
	return absf(dx) < reach and (signf(dx) == signf(float(f["face"])) or absf(dx) < 0.7) and _hero_top() > float(f["h"]) + low and h < float(f["h"]) + high


func _touching(f: Dictionary) -> bool:
	var spec: Dictionary = FOES[f["kind"]]
	var shrink := 0.15
	return absf(x - float(f["x"])) < float(spec["half"]) + 0.3 - shrink and _hero_top() > float(f["h"]) + float(spec["low"]) + shrink \
			and h < float(f["h"]) + float(spec["high"]) - shrink


func _bite(f: Dictionary, mult := 1.0) -> void:
	var way := signf(x - float(f["x"]))
	if strike_hero(float(f["dmg"]) * mult, way if way != 0.0 else 1.0):
		f["hit_once"] = true


func _begin(f: Dictionary, state: String) -> void:
	f["state"] = state
	f["t"] = 0.0
	f["hit_once"] = false


## cammina nel verso in cui guarda, fermandosi davanti a muri e fosse
func _walk_foe(f: Dictionary, speed: float, dt: float) -> bool:
	var to := float(f["x"]) + float(f["face"]) * speed * dt
	if not block_at(to, 0.35).is_empty() and block_at(float(f["x"]), 0.35).is_empty():
		return false
	f["x"] = to
	return true


func _update_foes(dt: float) -> void:
	for i in range(foes.size() - 1, -1, -1):
		if i >= foes.size():
			continue
		var f: Dictionary = foes[i]
		var dx := x - float(f["x"])
		if absf(dx) > 34.0 and not f.has("meeting"):
			_free(f["node"])
			foes.remove_at(i)
			continue
		f["slow"] = maxf(0.0, float(f["slow"]) - dt)
		var sdt := dt * (0.45 if float(f["slow"]) > 0.0 else 1.0)
		f["t"] = float(f["t"]) + sdt
		f["life"] = float(f["life"]) + sdt
		f["cd"] = maxf(0.0, float(f["cd"]) - sdt)
		f["flash"] = maxf(0.0, float(f["flash"]) - dt)
		var keep := true
		match str(f["kind"]):
			"zombie":
				_brawler(f, dx, sdt, 1.35, 1.25, 0.65, 1.7, 1.6)
			"skeleton":
				_brawler(f, dx, sdt, 2.3, 1.8, 0.45, 2.3, 1.2)
			"ghoul":
				_leaper(f, dx, sdt, 0.85, 6.4, 7.4)
			"wolf":
				_wolf(f, dx, sdt)
			"spider":
				_spider(f, dx, sdt)
			"skel_archer":
				_archer(f, dx, sdt)
			"cultist":
				_caster(f, dx, sdt)
			"wraith":
				_wraith(f, dx, sdt)
			"bat":
				f["x"] = float(f["x"]) + float(f["vx"]) * sdt
				# cala verso l'eroe mentre passa
				f["home"] = move_toward(float(f["home"]), h + 0.3, sdt * 0.9)
				f["h"] = maxf(0.1, float(f["home"]) + sin(float(f["life"]) * 4.4) * 0.9)
				f["face"] = signf(float(f["vx"]))
				if _touching(f):
					_bite(f)
				if dx > 9.0 and float(f["vx"]) < 0.0 or dx < -9.0 and float(f["vx"]) > 0.0:
					f["vx"] = -float(f["vx"])      # torna indietro: non basta lasciarlo passare
				keep = float(f["life"]) < BAT_TIME
			"crow":
				keep = _crow(f, dx, sdt)
			"harpy":
				_harpy(f, dx, sdt)
			"gargoyle":
				_gargoyle(f, dx, sdt)
			"knight_fallen":
				_knight(f, dx, sdt)
		if over != "":
			return
		if not foes.has(f):
			continue
		if not keep:
			_free(f["node"])
			foes.erase(f)
			continue
		_pose_foe(f)


## chi combatte da vicino: avanza, carica il colpo (si vede), colpisce, riprende fiato
func _brawler(f: Dictionary, dx: float, dt: float, speed: float, start: float, windup: float, reach: float, rest: float) -> void:
	match str(f["state"]):
		"rise":
			if float(f["life"]) >= 1.0:
				_begin(f, "idle")
		"idle":
			if absf(dx) > 0.1:
				f["face"] = signf(dx)
			if absf(dx) < start and float(f["cd"]) <= 0.0:
				_begin(f, "windup")
			elif absf(dx) < 15.0 and absf(dx) > start * 0.8:
				_walk_foe(f, speed, dt)
		"windup":
			if float(f["t"]) >= windup:
				_begin(f, "swing")
				main.snd("swing")
		"swing":
			if f["kind"] == "zombie":
				_walk_foe(f, 4.0, dt)      # si avventa
			if not f["hit_once"] and _in_reach(f, reach):
				_bite(f)
			if float(f["t"]) >= 0.2:
				_begin(f, "idle")
				f["cd"] = rest * rng.randf_range(0.8, 1.2)


func _leaper(f: Dictionary, dx: float, dt: float, wait: float, reach_max: float, up: float) -> void:
	if f["state"] == "idle":
		f["h"] = maxf(0.0, floor_under(f["x"], float(f["h"]) + 0.3))
		if absf(dx) > 0.1:
			f["face"] = signf(dx)
		if absf(dx) < 10.0 and float(f["t"]) > wait:
			var reach := clampf(dx * 1.35, -reach_max, reach_max)
			if block_at(float(f["x"]) + reach * 0.65, 0.4).is_empty():
				_begin(f, "windup")
				f["vx"] = reach
			f["t"] = 0.0
		elif absf(dx) > 3.0 and absf(dx) < 15.0:
			_walk_foe(f, 1.6, dt)
		if _touching(f):
			_bite(f, 0.7)
		return
	if f["state"] == "windup":
		if float(f["t"]) > 0.28:
			_begin(f, "leap")
			f["vh"] = up
		return
	f["vh"] = float(f["vh"]) - GRAVITY * dt
	f["x"] = _blocked_x(f["x"], float(f["x"]) + float(f["vx"]) * 1.25 * dt, f["h"])
	f["h"] = float(f["h"]) + float(f["vh"]) * dt
	if not f["hit_once"] and _touching(f):
		_bite(f)
	if float(f["vh"]) < 0.0 and float(f["h"]) <= 0.0:
		f["h"] = 0.0
		_begin(f, "idle")


## il lupo corre addosso, salta basso e passa oltre; poi si volta e ritorna
func _wolf(f: Dictionary, dx: float, dt: float) -> void:
	match str(f["state"]):
		"idle":
			if absf(dx) > 0.1:
				f["face"] = signf(dx)
			if absf(dx) < 15.0:
				if not _walk_foe(f, 5.8, dt):
					_begin(f, "leap")
					f["vx"] = float(f["face"]) * 6.0
					f["vh"] = 8.0
				elif absf(dx) < 3.6 and float(f["cd"]) <= 0.0:
					_begin(f, "windup")
		"windup":
			if float(f["t"]) > 0.22:
				_begin(f, "leap")
				f["vx"] = float(f["face"]) * 9.0
				f["vh"] = 5.4
		"leap":
			f["vh"] = float(f["vh"]) - GRAVITY * dt
			f["x"] = float(f["x"]) + float(f["vx"]) * dt
			f["h"] = float(f["h"]) + float(f["vh"]) * dt
			if not f["hit_once"] and _touching(f):
				_bite(f)
			if float(f["vh"]) < 0.0 and float(f["h"]) <= 0.0:
				f["h"] = 0.0
				_begin(f, "run_off")
		"run_off":
			_walk_foe(f, 5.0, dt)
			if float(f["t"]) > 0.55:
				_begin(f, "idle")
				f["cd"] = rng.randf_range(0.6, 1.2)


## il ragno pende da un filo, cade quando passi sotto e poi saltella addosso
func _spider(f: Dictionary, dx: float, dt: float) -> void:
	if f["state"] == "hang":
		f["h"] = 3.9 + sin(float(f["life"]) * 2.0) * 0.12
		if absf(dx) < 4.2:
			_begin(f, "drop")
		return
	if f["state"] == "drop":
		f["vh"] = float(f["vh"]) - GRAVITY * dt
		f["h"] = float(f["h"]) + float(f["vh"]) * dt
		if _touching(f) and not f["hit_once"]:
			_bite(f)
		if float(f["h"]) <= 0.0:
			f["h"] = 0.0
			_begin(f, "idle")
		return
	_leaper(f, dx, dt, 0.65, 4.4, 5.6)


## l'arciere tiene le distanze e mira anche in alto, dove stai andando
func _archer(f: Dictionary, dx: float, dt: float) -> void:
	if absf(dx) > 16.0:
		return
	f["face"] = signf(dx) if dx != 0.0 else -1.0
	if f["state"] == "idle":
		if absf(dx) < 3.6 and float(f["h"]) < 0.2:      # troppo vicino: indietreggia
			var to := float(f["x"]) - signf(dx) * 2.0 * dt
			if block_at(to, 0.4).is_empty():
				f["x"] = to
		if float(f["cd"]) <= 0.0:
			_begin(f, "windup")
	elif float(f["t"]) > 0.55:
		var from := Vector2(float(f["x"]) + signf(dx) * 0.5, float(f["h"]) + 1.25)
		var lead := straight(from, Vector2(x + vx * absf(dx) / 12.0 * 0.5, h + 1.1))
		var way := Vector2(signf(lead.x), clampf(lead.y / maxf(absf(lead.x), 1.0), -0.7, 0.8)).normalized()
		_shoot("arrow", from, way * 11.0, 0.0, f["dmg"])
		_begin(f, "idle")
		f["cd"] = rng.randf_range(1.1, 1.7)


## l'incappucciato lancia un maleficio che ti insegue piano: ferisce, rallenta e toglie il fiato
func _caster(f: Dictionary, dx: float, dt: float) -> void:
	if absf(dx) > 15.0:
		return
	f["face"] = signf(dx) if dx != 0.0 else -1.0
	if f["state"] == "idle":
		if absf(dx) < 4.5:
			var to := float(f["x"]) - signf(dx) * 1.6 * dt
			if block_at(to, 0.4).is_empty():
				f["x"] = to
		if float(f["cd"]) <= 0.0:
			_begin(f, "windup")
	elif float(f["t"]) > 0.7:
		var from := Vector2(float(f["x"]) + signf(dx) * 0.7, float(f["h"]) + 1.7)
		_shoot("curse", from, straight(from, Vector2(x, h + 1.0)).normalized() * 4.6, 0.0, f["dmg"])
		_begin(f, "idle")
		f["cd"] = rng.randf_range(2.2, 3.0)


## lo spettro svanisce (e non si puo' colpire), ricompare vicino e falcia
func _wraith(f: Dictionary, dx: float, dt: float) -> void:
	match str(f["state"]):
		"idle":
			if absf(dx) > 0.1:
				f["face"] = signf(dx)
			if absf(dx) < 15.0:
				f["x"] = float(f["x"]) + signf(dx) * 1.7 * dt
			f["h"] = 0.25 + sin(float(f["life"]) * 2.4) * 0.18
			if absf(dx) < 2.0 and float(f["cd"]) <= 0.0:
				_begin(f, "windup")
			elif absf(dx) < 11.0 and float(f["t"]) > 2.6:
				_begin(f, "gone")
				burst(f["x"], 1.2, Color(0.4, 0.6, 0.8, 0.5), 10, 0.5, 0.1)
		"gone":
			if float(f["t"]) > 0.8:
				var side := -signf(dx) if rng.randf() < 0.6 else signf(dx)
				f["x"] = clampf(x + (side if side != 0.0 else 1.0) * 1.9, start_x + 1.0, length - 1.0)
				f["face"] = signf(x - float(f["x"]))
				burst(f["x"], 1.2, Color(0.4, 0.6, 0.8, 0.5), 10, 0.5, 0.1)
				_begin(f, "windup")
		"windup":
			if float(f["t"]) > 0.5:
				_begin(f, "swing")
				main.snd("swing")
		"swing":
			if not f["hit_once"] and _in_reach(f, 2.4, 0.0, 2.3):
				_bite(f)
			if float(f["t"]) > 0.22:
				_begin(f, "idle")
				f["cd"] = 1.4


## i corvi passano alti e si tuffano uno alla volta
func _crow(f: Dictionary, dx: float, dt: float) -> bool:
	if f["state"] == "idle":
		f["x"] = float(f["x"]) + float(f["vx"]) * dt
		f["h"] = float(f["home"]) + sin(float(f["life"]) * 2.6) * 0.4
		f["face"] = signf(float(f["vx"]))
		if absf(dx) < 5.5 and signf(dx) == signf(float(f["vx"])) and float(f["cd"]) <= 0.0:
			var d := (Vector2(x, h + 0.8) - Vector2(f["x"], f["h"])).normalized() * 10.0
			f["vx"] = d.x
			f["vh"] = d.y
			_begin(f, "dive")
	elif f["state"] == "dive":
		f["x"] = float(f["x"]) + float(f["vx"]) * dt
		f["h"] = maxf(0.1, float(f["h"]) + float(f["vh"]) * dt)
		if not f["hit_once"] and _touching(f):
			_bite(f)
		if float(f["t"]) > 0.7 or float(f["h"]) <= 0.15:
			_begin(f, "rise_up")
	else:
		f["x"] = float(f["x"]) + float(f["vx"]) * 0.6 * dt
		f["h"] = move_toward(float(f["h"]), float(f["home"]), dt * 4.0)
		if absf(float(f["h"]) - float(f["home"])) < 0.2:
			f["vx"] = signf(dx) * 3.6 if dx != 0.0 else -3.6
			f["cd"] = rng.randf_range(0.8, 1.6)
			_begin(f, "idle")
	return float(f["life"]) < 16.0


## l'arpia gira alta, poi si getta in picchiata dov'eri
func _harpy(f: Dictionary, dx: float, dt: float) -> void:
	f["face"] = signf(dx) if dx != 0.0 else -1.0
	if f["state"] == "idle":
		f["x"] = move_toward(float(f["x"]), x + 3.8 * -signf(dx), dt * 3.6)
		f["h"] = move_toward(float(f["h"]), 3.5 + sin(float(f["life"]) * 2.2) * 0.5, dt * 3.0)
		if float(f["t"]) > 1.9 and absf(dx) < 7.5:
			_begin(f, "windup")
	elif f["state"] == "windup":
		if float(f["t"]) > 0.35:
			var d := (Vector2(x, h + 0.2) - Vector2(f["x"], f["h"])).normalized() * 10.5
			f["vx"] = d.x
			f["vh"] = d.y
			_begin(f, "dive")
			main.snd("roar")
	elif f["state"] == "dive":
		f["x"] = float(f["x"]) + float(f["vx"]) * dt
		f["h"] = float(f["h"]) + float(f["vh"]) * dt
		if not f["hit_once"] and _touching(f):
			_bite(f)
		if float(f["h"]) <= 0.25 or float(f["t"]) > 1.1:
			f["h"] = maxf(float(f["h"]), 0.25)
			_begin(f, "rise_up")
	else:
		f["x"] = float(f["x"]) + float(f["vx"]) * 0.5 * dt
		f["h"] = move_toward(float(f["h"]), 3.5, dt * 3.8)
		if float(f["h"]) > 3.3:
			_begin(f, "idle")


## il gargoyle sta immobile come pietra; quando si stacca vola basso e si schianta, alzando un'onda da saltare
func _gargoyle(f: Dictionary, dx: float, dt: float) -> void:
	f["face"] = signf(dx) if dx != 0.0 else -1.0
	match str(f["state"]):
		"perch":
			if absf(dx) < 6.5:
				_begin(f, "rise_up")
				main.snd("roar")
		"rise_up":
			f["h"] = move_toward(float(f["h"]), 3.1, dt * 3.5)
			if float(f["h"]) > 3.0:
				_begin(f, "idle")
		"idle":
			f["x"] = move_toward(float(f["x"]), x, dt * 2.6)
			f["h"] = move_toward(float(f["h"]), 3.1 + sin(float(f["life"]) * 2.8) * 0.3, dt * 2.0)
			if float(f["t"]) > 1.6 and absf(x - float(f["x"])) < 2.2:
				_begin(f, "windup")
		"windup":
			if float(f["t"]) > 0.5:
				_begin(f, "dive")
		"dive":
			f["h"] = float(f["h"]) - 13.0 * dt
			if not f["hit_once"] and _touching(f):
				_bite(f)
			if float(f["h"]) <= 0.0:
				f["h"] = 0.0
				shake = 0.7
				main.snd("slam")
				burst(f["x"], 0.2, Color(0.3, 0.3, 0.34), 14, 0.8)
				for side in [-1.0, 1.0]:
					_shoot("wave", Vector2(float(f["x"]) + side * 1.2, 0.35), Vector2(side * 7.5, 0.0), 0.0, float(f["dmg"]) * 0.6)
				_begin(f, "stunned")
		"stunned":      # il momento per colpirlo
			if float(f["t"]) > 1.2:
				_begin(f, "rise_up")


## il cavaliere caduto: avanza, carica, e colpisce a terra alzando un'onda
func _knight(f: Dictionary, dx: float, dt: float) -> void:
	var angry := float(f["hp"]) < float(f["max"]) * 0.45
	var rush := 1.3 if angry else 1.0
	match str(f["state"]):
		"idle":
			if absf(dx) > 0.1:
				f["face"] = signf(dx)
			if float(f["cd"]) <= 0.0 and absf(dx) < 2.6:
				_begin(f, "windup")
			elif float(f["cd"]) <= 0.0 and absf(dx) > 4.5 and absf(dx) < 13.0:
				_begin(f, "charge_up" if rng.randf() < 0.6 else "slam_up")
			elif absf(dx) > 2.0 and absf(dx) < 20.0:
				_walk_foe(f, 2.4 * rush, dt)
		"windup":
			if float(f["t"]) > 0.55 / rush:
				_begin(f, "swing")
				main.snd("swing")
		"swing":
			if not f["hit_once"] and _in_reach(f, 3.0, 0.0, 2.6):
				_bite(f)
			if float(f["t"]) > 0.25:
				_begin(f, "idle")
				f["cd"] = 1.1 / rush
		"charge_up":
			if float(f["t"]) > 0.6 / rush:
				_begin(f, "charge")
				main.snd("roar")
		"charge":
			if not _walk_foe(f, 11.0, dt) or float(f["t"]) > 0.85:
				_begin(f, "idle")
				f["cd"] = 1.3 / rush
			elif not f["hit_once"] and _touching(f):
				_bite(f, 1.15)
		"slam_up":
			if float(f["t"]) > 0.7 / rush:
				shake = 0.8
				main.snd("slam")
				var way := float(f["face"])
				for k in (2 if angry else 1):
					_shoot("wave", Vector2(float(f["x"]) + way * (1.4 + k * 2.2), 0.35), Vector2(way * (8.5 - k), 0.0), 0.0, float(f["dmg"]) * 0.75)
				_begin(f, "idle")
				f["cd"] = 1.5 / rush


func _pose_foe(f: Dictionary) -> void:
	var node: SideRigs.Rig = f["node"]
	var kind: String = f["kind"]
	var state: String = f["state"]
	var sink := 0.0
	if state == "rise":
		sink = -2.0 * clampf(1.0 - float(f["life"]) / 1.0, 0.0, 1.0)
	node.position = node_pos(f["x"], float(f["h"]) + sink)
	var way := road.heading(float(f["x"]) * Game.TS) * float(f["face"])
	# a terra si sta di tre quarti verso chi gioca; chi vola si vede DI PROFILO, rispetto a come guarda la camera
	var look := (way + road.toward() * 0.6).normalized()
	if FLYERS.has(kind):
		var level := road.cam_dir if road.cam_dir != Vector2.ZERO else road.heading(float(f["x"]) * Game.TS)
		look = level * float(f["face"])
	node.basis = Basis(Vector3.UP, atan2(-look.x, -look.y))
	node.visible = state != "gone" and (float(f["flash"]) <= 0.0 or fmod(clock, 0.07) < 0.035)
	# la figura fa il resto: passo, colpo, ali (side_rigs.gd)
	node.drive({"x": f["x"], "t": f["life"], "face": f["face"], "state": state, "vh": f["vh"],
			"aim": _archer_aim(f) if kind == "skel_archer" else Vector2.RIGHT})


## dove punta l'arco, nelle coordinate della figura (x = davanti a lei)
func _archer_aim(f: Dictionary) -> Vector2:
	var d := straight(Vector2(float(f["x"]), float(f["h"]) + 1.25), Vector2(x, h + 1.1))
	return Vector2(1.0, clampf(d.y / maxf(absf(d.x), 1.0), -0.7, 0.8)).normalized()


# ------------------------------------------------------------------ tiri nemici
func _shoot(kind: String, p: Vector2, v: Vector2, g: float, dmg: float) -> void:
	var o := W3DBuilder.new()
	match kind:
		"arrow":
			o.box(Transform3D.IDENTITY, Vector3(0.08, 0.08, 0.8), Color(0.5, 0.44, 0.32), 0.05, 8)
			o.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.42)), Vector3(0.17, 0.17, 0.16), Color(0.75, 0.78, 0.85, 0.5), 0.05, 8)
			o.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.36)), Vector3(0.05, 0.22, 0.18), Color(0.4, 0.1, 0.09), 0.05, 8)
		"curse":
			for k in 6:
				var a := TAU * k / 6.0
				o.box(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.26, sin(a) * 0.26, 0)), Vector3(0.15, 0.15, 0.15), Color(0.4, 0.75, 0.3, 0.2), 0.08, 8)
			o.box(Transform3D.IDENTITY, Vector3(0.22, 0.22, 0.22), Color(0.65, 0.9, 0.5, 0.1), 0.05, 8)
		"sguardo":
			o.box(Transform3D.IDENTITY, Vector3(0.3, 0.3, 0.3), Color(0.86, 0.82, 0.74, 0.3), 0.1, 8)
			o.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.18)), Vector3(0.15, 0.15, 0.1), Color(0.8, 0.15, 0.1, 0.1), 0.05, 8)
		"lacrima":
			o.box(Transform3D.IDENTITY, Vector3(0.24, 0.28, 0.24), Color(0.45, 0.85, 0.8, 0.2), 0.1, 8)
			o.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.22, 0)), Vector3(0.12, 0.18, 0.12), Color(0.45, 0.85, 0.8, 0.3), 0.05, 8)
		"wave":
			for k in 5:
				o.shard(Vector3(-0.4 + k * 0.2, -0.35, 0), Vector3(-0.55 + k * 0.2, 0.35 - 0.04 * k, 0), 0.22, 0.02, Color(0.8, 0.25, 0.15, 0.25), 0.3, 0.1, 0.05)
	var node := _mesh_node(o)
	bolts.append({"kind": kind, "p": p, "y": ground_at(p.x) + p.y, "v": v, "g": g, "node": node, "t": 4.0 if kind != "wave" else 1.3, "dmg": dmg})
	_aim_node(node, p, v, 0.0)
	main.snd("shot")


func _update_bolts(dt: float) -> void:
	for i in range(bolts.size() - 1, -1, -1):
		if i >= bolts.size():
			continue
		var b: Dictionary = bolts[i]
		var v: Vector2 = b["v"]
		v.y -= float(b["g"]) * dt
		if b["kind"] == "curse":      # il maleficio cerca, ma piano
			var want := straight(b["p"], Vector2(x, h + 1.0)).normalized() * 4.6
			v = v.lerp(want, 1.0 - exp(-dt * 1.5))
		b["v"] = v
		var p: Vector2
		if b["kind"] == "wave":      # l'onda d'urto e' l'unica che corre SUL terreno: e' fatta per essere saltata
			p = (b["p"] as Vector2) + v * dt
			b["p"] = p
		else:
			p = _fly(b, dt)
		b["t"] = float(b["t"]) - dt
		_aim_node(b["node"], p, v, clock * 9.0 if b["kind"] == "curse" else 0.0)
		var struck := absf(x - p.x) < (0.55 if b["kind"] == "wave" else 0.42) and p.y > h - 0.05 and p.y < _hero_top()
		var landed := false
		if struck and float(b["t"]) > 0.0:
			landed = strike_hero(float(b["dmg"]), signf(v.x))
			if landed and b["kind"] == "curse":
				main.player.slow_t = 2.5
				main.player.st = maxf(0.0, main.player.st - 40.0)
		if over != "":
			return
		var wall := block_at(p.x)
		var solid: float = 0.0 if wall.is_empty() or wall["kind"] == "pit" else float(wall["top"])
		if landed or float(b["t"]) <= 0.0 or (b["kind"] != "wave" and (p.y < solid or p.y < -0.5)):
			_free(b["node"])
			bolts.remove_at(i)


# ------------------------------------------------------------------ l'eroe
func _place_hero() -> void:
	var p: Player = main.player
	road.s = x * Game.TS
	road.facing = face
	p.position = road.point(road.s)
	p.face = road.heading(road.s) * face
	p.aim_world = p.position + p.face * 80.0
	p.kb = Vector2.ZERO
	p.spr.visible = over != "dead" and not (p.inv > 0.0 and p.inv < 0.4 and int(clock * 20.0) % 2 == 0 and not rolling())
	reticle.visible = false      # niente mirino giallo nello scorrimento
	reticle.position = node_pos(x, h + chest_height()) + _dir3(x, aim) * 2.4
	reticle.rotation.y += 0.06


func objective() -> String:
	return "%s (%d M)" % [str(road.spec.get("meta", "ARRIVA ALLA CATTEDRALE")), tuono.left() if tuono != null else int(maxf(0.0, length - x))]
