class_name Duello
extends RefCounted
## IL DUELLO NELLA PALUDE contro Pioggia, in fondo alla pista della ruota (10 dic, mockup approvato:
## tools/mockup_duello_palude.html). Di lato, due barre, al meglio dei tre; la camera resta quella di sempre.
## Kilgore: raffica, montante, calcio, scivolata, colpo in volo, schianto, presa, parata e il riavvolgimento (parata
## all'ultimo istante), le due magie equipaggiate e il Cronotone a barra piena. La bufera e' la vita di lei.
## I tre round: temporale; fulmini nel buio; pioggia ferma sotto la luna. Vinto il duello la pioggia torna su.
## Le pose stanno in data/duello.json; cio' che si vede in duello_vista.gd. Unita': celle e secondi.

const HALF := 6.2                   # celle: mezza larghezza del ring
const CLEAR := 14.0                 # la palude: qui la via e' sgombra
const SEEN := 50.0                  # da quanto lontano si comincia a vederla
const JUMP := 10.6
const GRAVITY := 28.0
const WALK := 5.0
const FOE_WALK := 3.9
const FOE := "furia_pioggia"
const FOE_HP := 130.0
const FOE_BITE := 0.85              # quanto pesano i colpi di lei
const FOE_CHAIN := 4                # al quarto colpo di fila si scioglie e torna alle spalle
const ARMORED := ["ciclone"]     # mentre mena, i colpi leggeri non la fermano
const GAP := 1.15                   # i due non si attraversano
const PARRY := 0.17                 # la parata "all'ultimo istante"

## k: [istante, posa]; hit: finestre del colpo; reach e hy: portata e altezza; push e lift: spinta; stop: fermo
const MOVES := {
	"pugno1": {"k": [[0.0, "guardia"], [0.045, "pugno_carica"], [0.085, "pugno"], [0.16, "pugno"], [0.24, "guardia"]], "hit": [[0.07, 0.14]], "dmg": 4.0, "reach": 1.5, "hy": 1.5, "push": 1.8, "stop": 0.045, "trail": "mano", "next": "pugno2", "from": 0.1, "react": "colpito"},
	"pugno2": {"k": [[0.0, "pugno"], [0.05, "pugno2_carica"], [0.095, "pugno2"], [0.18, "pugno2"], [0.26, "guardia"]], "hit": [[0.08, 0.15]], "dmg": 5.0, "reach": 1.55, "hy": 1.3, "push": 2.0, "stop": 0.055, "trail": "mano2", "next": "bastone", "from": 0.11, "react": "pancia"},
	"bastone": {"k": [[0.0, "pugno2"], [0.12, "bastone_carica"], [0.18, "bastone"], [0.32, "bastone"], [0.45, "guardia"]], "hit": [[0.15, 0.23]], "dmg": 11.0, "reach": 2.05, "hy": 1.2, "push": 6.5, "lift": 5.5, "stop": 0.13, "trail": "punta", "heavy": true},
	"montante": {"k": [[0.0, "guardia"], [0.08, "montante_carica"], [0.14, "montante"], [0.3, "montante"], [0.42, "guardia"]], "hit": [[0.1, 0.19]], "dmg": 9.0, "reach": 1.65, "hy": 1.6, "tall": 1.1, "push": 0.8, "lift": 11.5, "stop": 0.11, "trail": "punta", "column": true},
	"calcio": {"k": [[0.0, "guardia"], [0.1, "calcio_carica"], [0.16, "calcio"], [0.27, "calcio"], [0.38, "guardia"]], "hit": [[0.13, 0.22]], "dmg": 9.0, "reach": 1.75, "hy": 1.2, "push": 4.6, "stop": 0.085, "trail": "piede", "react": "pancia"},
	"scivola": {"k": [[0.0, "guardia"], [0.07, "scivola"], [0.4, "scivola"], [0.52, "basso"]], "hit": [[0.06, 0.38]], "dmg": 9.0, "reach": 1.5, "hy": 0.3, "push": 2.0, "lift": 7.5, "stop": 0.09, "slide": 10.5, "trail": "piede"},
	"volo": {"k": [[0.0, "salto"], [0.06, "volo"], [0.6, "volo"]], "hit": [[0.07, 0.6]], "dmg": 9.0, "reach": 1.55, "hy": 0.75, "push": 3.8, "stop": 0.085, "trail": "piede", "air": true, "react": "colpito"},
	"schianto": {"k": [[0.0, "salto"], [0.12, "schianto_carica"], [0.17, "schianto"], [2.0, "schianto"]], "hit": [[0.14, 2.0]], "dmg": 14.0, "reach": 1.3, "hy": 0.3, "push": 5.2, "lift": 8.0, "stop": 0.17, "trail": "punta", "air": true, "drop": -19.0, "heavy": true},
	"presa": {"k": [[0.0, "guardia"], [0.09, "presa"], [0.44, "presa"], [0.54, "lancio"], [0.74, "guardia"]], "hit": [[0.07, 0.13]], "dmg": 0.0, "reach": 1.4, "hy": 1.2, "grab": true},
	# le magie
	"dardo": {"k": [[0.0, "guardia"], [0.1, "magia_carica"], [0.15, "magia"], [0.27, "magia"], [0.36, "guardia"]], "cast": 0.14},
	"nova": {"k": [[0.0, "guardia"], [0.19, "esplode_carica"], [0.25, "esplode"], [0.46, "esplode"], [0.58, "guardia"]], "cast": 0.23},
	"fulmine": {"k": [[0.0, "guardia"], [0.2, "alza"], [0.27, "magia"], [0.46, "magia"], [0.56, "guardia"]], "cast": 0.26},
	"gelo": {"k": [[0.0, "guardia"], [0.15, "magia_carica"], [0.21, "magia"], [0.55, "magia"], [0.66, "guardia"]], "cast": 0.2},
	"aiuto": {"k": [[0.0, "guardia"], [0.15, "alza"], [0.4, "alza"], [0.5, "guardia"]], "cast": 0.18},
	"crono": {"k": [[0.0, "guardia"], [0.18, "alza"], [0.42, "alza"], [0.55, "guardia"]], "cast": 0.3},
	# Pioggia
	"taglio": {"k": [[0.0, "guardia"], [0.24, "taglio_carica"], [0.3, "taglio"], [0.42, "taglio"], [0.5, "guardia"]], "hit": [[0.27, 0.35]], "dmg": 8.0, "reach": 1.9, "hy": 1.3, "push": 2.6, "stop": 0.08, "trail": "punta", "next": "rovescio", "from": 0.38, "react": "colpito"},
	"rovescio": {"k": [[0.0, "taglio"], [0.13, "rovescio_carica"], [0.19, "rovescio"], [0.32, "rovescio"], [0.44, "guardia"]], "hit": [[0.16, 0.24]], "dmg": 10.0, "reach": 1.9, "hy": 1.25, "push": 6.0, "lift": 6.0, "stop": 0.11, "trail": "punta"},
	"ciclone": {"k": [[0.0, "guardia"], [0.4, "taglio_carica"], [0.5, "giro"], [1.35, "giro"], [1.6, "pancia"]], "hit": [[0.5, 0.6], [0.78, 0.88], [1.08, 1.18]], "dmg": 5.0, "reach": 1.7, "hy": 1.1, "push": 1.2, "stop": 0.05, "trail": "punta", "spin": true, "slide": 2.8, "react": "pancia", "both": true},
	"svanisce": {"k": [[0.0, "guardia"], [0.24, "basso"], [0.64, "taglio_carica"], [0.78, "taglio_carica"], [0.85, "taglio"], [1.0, "taglio"], [1.16, "guardia"]], "hit": [[0.83, 0.91]], "dmg": 11.0, "reach": 1.9, "hy": 1.3, "push": 4.8, "stop": 0.1, "trail": "punta"},
	"colonna": {"k": [[0.0, "guardia"], [0.35, "alza"], [0.75, "alza"], [0.9, "guardia"]], "cast": 0.3},
	"lame": {"k": [[0.0, "guardia"], [0.38, "alza"], [0.5, "scaglia"], [0.72, "scaglia"], [0.9, "guardia"]], "cast": 0.46},
}

const PARTS := ["Braccio_dx", "Braccio_sx", "Testa", "Gamba_dx", "Gamba_sx", "Piede_dx", "Piede_sx", "Mantello"]
const PIEGA := 48
const GIU := 49
const SCHIENA := 50
const PLEN := 51


class Fighter:
	var name := ""
	var x := 0.0
	var h := 0.0
	var vx := 0.0
	var vh := 0.0
	var face := 1.0
	var hp := 100.0
	var max_hp := 100.0
	var shown := 100.0
	var move := ""
	var t := 0.0
	var hits := {}
	var stun := 0.0
	var react := "colpito"
	var down := 0.0
	var block := false
	var block_t := 9.0
	var low := false
	var walk := 0.0
	var slow := 0.0
	var para := 0.0
	var frozen := 0.0
	var rewind := 0.0
	var gone := 0.0
	var held := 0.0
	var wins := 0
	var chain := 0                     # colpi presi di fila
	var chain_at := -9.0
	var escape := false
	var counter := false               # ha parato: risponde
	var power := 0.0
	var flash := 0.0
	var shield := 0.0
	var regen := 0.0
	var zapped := false
	var spin := 0.0
	# la figura
	var node: Node3D
	var fig: Node3D
	var parts := {}
	var rest := {}
	var limbs := {}
	var torso: Array = []
	var waist := 0.4
	var bent := 99.0
	var pose := PackedFloat32Array()
	var head := Vector3.ZERO
	var cape := Vector3.ZERO
	var meshes: Array = []
	var overlay: StandardMaterial3D
	var tip := Vector3.ZERO           # la punta dell'arma, nel suo nodo
	var weapon: Node3D = null


var play: SidePlay
var view: DuelloVista = null
var center := 0.0
var state := ""                     # "", "intro", "fight", "ko", "finale", "done"
var t := 0.0
var round_n := 1
var hero := Fighter.new()
var rival := Fighter.new()
var blades: Array = []              # {x, h, stuck, node}
var shots: Array = []               # i dardi: {x, h, v, life}
var columns: Array = []             # {x, t, done}
var summoned: Array = []            # le cose del Cronotone: {kind, x, h, vx, vh, a, node, done}
var freeze := 0.0
var poses := {}
var ui: CanvasLayer = null
var ai := {}
var buffer := {"punch": 0.0, "kick": 0.0}
var clock := 0.0
var shown_t := 0.0                  # da quanto si gioca (per i comandi a schermo)
var stats := {"moves": {}, "hits": 0}


func setup(p: SidePlay) -> void:
	play = p
	center = _flat_spot()
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/duello.json"))
	for key: String in raw:
		poses[key] = _compile(raw[key])
	# nessun incontro addosso al ring: l'avversaria di fine pista e' lei
	p.meetings = p.meetings.filter(func(m): return absf(float(m["x"]) - center) > CLEAR + 3.0)
	for b: Dictionary in p.blocks.duplicate():
		if absf((float(b["a"]) + float(b["b"])) * 0.5 - center) < CLEAR:
			p._free(b["node"])
			p.blocks.erase(b)
	for u: Dictionary in p.urns.duplicate():
		if absf(float(u["x"]) - center) < CLEAR:
			p._free(u["node"])
			p.urns.erase(u)
	for f: Dictionary in p.fires.duplicate():
		if absf(float(f["x"]) - center) < CLEAR:
			p._free(f["node"])
			p.fires.erase(f)
	# Pioggia aspetta in mezzo all'acqua, e si vede da lontano
	hero = _fighter(str(Disegni.CLASSI.get(str(p.main.player.cls), "eroe")), "KILGORE")
	hero.node.visible = false
	hero.x = p.x
	rival = _fighter(FOE, "PIOGGIA")
	rival.x = center + 3.2
	rival.face = -1.0
	rival.max_hp = FOE_HP
	rival.hp = FOE_HP
	view = DuelloVista.new()
	view.setup(self)


## l'acqua sta solo in piano: il tratto lungo piu' piatto (e dritto) della pista
func _flat_spot() -> float:
	var best := 1e9
	var spot := play.length - 13.0
	var at := play.start_x + 34.0
	while at <= play.length - 18.0:
		var low := 1e9
		var high := -1e9
		for k in range(-12, 13):
			var g := play.ground_at(at + k)
			low = minf(low, g)
			high = maxf(high, g)
		var turn := absf(play.road.heading((at - HALF) * Game.TS).angle_to(play.road.heading((at + HALF) * Game.TS)))
		var score := high - low + turn * 0.5
		if score < best - 0.01:
			best = score
			spot = at
		at += 1.0
	return spot


func _compile(spec: Dictionary) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(PLEN)
	for i in PARTS.size():
		var part: Dictionary = spec.get(PARTS[i], {})
		var r: Array = part.get("r", [0, 0, 0])
		var o: Array = part.get("p", [0, 0, 0])
		for k in 3:
			out[i * 6 + k] = deg_to_rad(r[k])
			out[i * 6 + 3 + k] = o[k]
	var body: Dictionary = spec.get("figura", {})
	out[PIEGA] = -deg_to_rad(float(body.get("piega", 0.0)))
	out[GIU] = float(body.get("giu", 0.0))
	out[SCHIENA] = deg_to_rad(float(spec.get("schiena", 0.0)))
	return out


## dal ring verso la camera. Dalla strada e non dalla camera: la palude si prepara prima che la camera ci sia
func toward() -> Vector2:
	var way := play.road.heading(center * Game.TS)
	return Vector2(-way.y, way.x)


func start_x() -> float:
	return center - 4.0


func active() -> bool:
	return state != "" and state != "done"


## quanta bufera c'e' (0..1): cala con la sua vita
func storm() -> float:
	return 0.15 + 0.85 * clampf(rival.hp / rival.max_hp, 0.0, 1.0)


func _begin() -> void:
	state = "intro"
	round_n = 1
	shown_t = 0.0
	play._clear_enemies()
	hero.x = clampf(play.x, center - HALF, center + HALF)
	hero.h = maxf(0.0, play.h)
	hero.node.visible = true
	hero.wins = 0
	rival.wins = 0
	view.show_all(true)
	view.near = 1.0
	ui = CanvasLayer.new()
	ui.layer = 30
	var panel := DuelloBarre.new()
	panel.duel = self
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(panel)
	play.main.add_child(ui)
	play.main.hud.visible = false
	play.reticle.visible = false
	_new_round(true)


func _fighter(scene: String, nm: String, cinema := true) -> Fighter:
	var f := Fighter.new()
	f.name = nm
	f.node = play._mesh_node(W3DBuilder.new())
	f.fig = play.sk.disegno_figura(scene)
	var ap := f.fig.find_child("Mosse", true, false) as AnimationPlayer
	if ap != null:
		ap.autoplay = ""
		ap.stop()
	for w in f.fig.find_children("Arma_*", "Node3D", true, false):
		(w as Node3D).visible = false
	# Kilgore si batte col bastone
	f.weapon = f.fig.find_child("Arma_bastone", true, false) as Node3D
	if f.weapon == null:
		f.weapon = f.fig.find_child("Arma", true, false) as Node3D
	if f.weapon != null:
		f.weapon.visible = true
		var best := Vector3.ZERO
		for mi in f.weapon.find_children("*", "MeshInstance3D", true, false):
			var box: AABB = (mi as MeshInstance3D).transform * (mi as MeshInstance3D).get_aabb()
			for i in 8:
				if box.get_endpoint(i).length() > best.length():
					best = box.get_endpoint(i)
		f.tip = best
	f.node.add_child(f.fig)
	for part: String in ["Corpo"] + PARTS:
		var n := f.fig.find_child(part, true, false) as Node3D
		if n != null:
			f.parts[part] = n
			f.rest[part] = [n.position, n.rotation]
	# lo snodo della schiena: il busto e' un pezzo unico, si piega deformandolo attorno alla vita
	var body := f.parts["Corpo"] as Node3D
	var legs := f.parts.has("Gamba_dx")
	f.waist = 0.06 if legs else 0.4        # nello spazio di Corpo
	for c in body.get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			var arrays: Array = mi.mesh.surface_get_arrays(0)
			var own := ArrayMesh.new()
			own.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			if mi.material_override == null:
				mi.material_override = mi.mesh.surface_get_material(0)
			mi.mesh = own
			f.torso.append({"mi": mi, "arrays": arrays, "mesh": own, "xf": mi.transform})
	# chi porta la veste non ha gambe: quando il piede si alza ne spunta una da sotto
	if not legs and not f.torso.is_empty():
		for foot: String in ["Piede_dx", "Piede_sx"]:
			if not f.parts.has(foot):
				continue
			var tube := CylinderMesh.new()
			tube.height = 1.0
			tube.top_radius = 0.085
			tube.bottom_radius = 0.055
			tube.radial_segments = 5
			tube.rings = 1
			var mi := MeshInstance3D.new()
			mi.mesh = tube
			mi.material_override = (f.torso[0]["mi"] as MeshInstance3D).material_override
			mi.visible = false
			(f.parts[foot] as Node3D).get_parent().add_child(mi)
			f.limbs[foot] = mi
	f.overlay = StandardMaterial3D.new()
	f.overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	f.overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	f.overlay.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	f.overlay.grow = true              # i vertici dei disegni tremano: il velo sta appena fuori
	f.overlay.grow_amount = 0.016
	f.overlay.disable_fog = true
	f.meshes = f.fig.find_children("*", "MeshInstance3D", true, false)
	f.pose = (poses["guardia"] as PackedFloat32Array).duplicate()
	if cinema:
		_cinema_light(f, nm == "KILGORE")
	return f


## nel buio della palude le due figure prendono la luce da cinema dei disegni: dura da un lato, un filo colorato
## dall'altro. Su copie dei materiali, il resto del gioco non cambia
func _cinema_light(f: Fighter, mine: bool) -> void:
	var front := toward()
	var way := play.road.heading(center * Game.TS) * (1.0 if mine else -1.0)
	var key := Vector3(front.x * 0.7 + way.x * 0.5, 0.65, front.y * 0.7 + way.y * 0.5)
	for mi: MeshInstance3D in f.meshes:
		var mat := mi.material_override as ShaderMaterial
		if mat == null or mat.shader == null or not mat.shader.resource_path.ends_with("disegno.gdshader"):
			continue
		var own := mat.duplicate() as ShaderMaterial
		own.set_shader_parameter("dramma", 2.3 if mine else 1.15)
		own.set_shader_parameter("chiave", key)
		own.set_shader_parameter("filo", Vector3(3.2, 1.8, 7.0) if mine else Vector3(1.2, 3.4, 5.0))
		mi.material_override = own


func _new_round(walked_in := false) -> void:
	for f: Fighter in [hero, rival]:
		if not walked_in:
			f.x = center + (-3.2 if f == hero else 3.2)
		f.h = 0.0
		f.vx = 0.0
		f.vh = 0.0
		f.face = 1.0 if f == hero else -1.0
		f.max_hp = 100.0 if f == hero else FOE_HP
		f.hp = f.max_hp
		f.shown = f.hp
		f.move = ""
		f.t = 0.0
		f.stun = 0.0
		f.down = 0.0
		f.block = false
		f.low = false
		f.slow = 0.0
		f.para = 0.0
		f.frozen = 0.0
		f.rewind = 0.0
		f.gone = 0.0
		f.held = 0.0
		f.chain = 0
		f.chain_at = -9.0
		f.escape = false
		f.counter = false
		f.shield = 0.0
		f.regen = 0.0
	_clear_things()
	var p: Player = play.main.player
	p.mana = p.max_mana
	p.spell_cd = [0.0, 0.0, 0.0]
	ai = {"think": 0.5, "go": 0.0, "hold": 0.0, "blades": 3.5, "column": 6.0, "vanish": 5.0}
	state = "intro"
	t = 0.0
	freeze = 0.0
	Coinop.via(play.main)
	Coinop.dice(play.main, "ROUND %d" % clampi(round_n, 1, 3), {"dur": 0.9 if round_n == 1 else 0.7, "dopo": 0.35 if round_n == 1 else 0.05, "snd": ["conto_1", "conto_2", "conto_3"][clampi(round_n, 1, 3) - 1]})
	view.ice = 0.0
	view.charged = 0.0
	if round_n >= 3:
		view.drops.clear()
	# si comincia con un fulmine fra i due
	view.lightning(center, 0.2, -1.0)
	view.splash(center, 40, 7.0)
	view.ripple(center, 8.0, 0.8)
	play.shake = 0.5
	play.main.snd("bonfire")


func _clear_things() -> void:
	for b: Dictionary in blades:
		play._free(b["node"])
	blades.clear()
	for s: Dictionary in summoned:
		play._free(s["node"])
	summoned.clear()
	shots.clear()
	columns.clear()


func _start_move(f: Fighter, m: String) -> bool:
	if f.stun > 0.0 or f.down > 0.0 or f.rewind > 0.0 or f.frozen > 0.0 or f.held > 0.0 or state != "fight":
		return false
	f.move = m
	f.t = 0.0
	f.hits = {}
	stats["moves"][m] = int(stats["moves"].get(m, 0)) + 1
	if MOVES[m].has("hit"):
		play.main.snd("swing")
	return true


# ------------------------------------------------------------------ i colpi
func _hurt(who: Fighter, by: Fighter, m: Dictionary, hx: float, hh: float) -> bool:
	if state != "fight" or (who.down > 0.25 and who.h <= 0.0) or who.gone > 0.0:
		return false
	var way := signf(who.x - by.x)
	if way == 0.0:
		way = by.face
	var mine := who == rival
	var col := Color(0.75, 0.6, 1.0) if mine else Color(0.6, 0.85, 1.0)
	# il riavvolgimento: parata all'ultimo istante contro un colpo da vicino
	if who == hero and who.block and who.block_t < PARRY and who.face == -way and m.has("hit"):
		by.rewind = 0.55
		who.flash = 0.35
		freeze = 0.14
		view.white = 0.4
		view.shock(who.x, who.h + 1.2, Color(0.6, 0.45, 1.0), 14.0, 0.45)
		view.ripple(who.x, 6.0, 0.55, Color(0.7, 0.55, 1.0), 1.2, false)
		view.glow(who.x, 1.2, 2.2, Color(0.6, 0.45, 1.0, 0.8), 0.5, 3.0)
		who.power = minf(100.0, who.power + 20.0)
		play.main.snd("level")
		return false
	var dmg: float = m.get("dmg", 6.0)
	if by == rival:
		dmg *= FOE_BITE
	if who.block and who.face == -way and not m.get("both", false):
		who.hp -= dmg * 0.12
		who.vx = way * 2.4
		freeze = 0.035
		view.spark(hx - way * 0.2, hh, 12, 7.0, Color(0.85, 0.9, 1.0))
		view.glow(hx - way * 0.2, hh, 0.7, Color(0.8, 0.9, 1.0, 0.8), 0.12)
		play.main.snd("hit")
		by.power = minf(100.0, by.power + 3.0)
		if who == rival:
			who.counter = true
			ai["hold"] = minf(float(ai["hold"]), 0.14)
	else:
		if who.shield > 0.0:
			var soak := minf(who.shield, dmg)
			who.shield -= soak
			dmg -= soak
			view.ripple(who.x, 4.0, 0.4, Color(0.8, 0.9, 1.0), 1.2, false)
		who.hp -= dmg
		stats["hits"] = int(stats["hits"]) + 1
		var armored: bool = who == rival and who.move in ARMORED and who.t > 0.1 and who.h <= 0.0 and who.frozen <= 0.0 and who.para <= 0.0 and dmg < 9.0 and float(m.get("lift", 0.0)) <= 0.0
		if armored:
			freeze = 0.03
			view.glow(who.x, who.h + 1.2, 1.4, Color(0.55, 0.8, 1.0, 0.7), 0.16)
		else:
			who.move = ""
			who.rewind = 0.0
			who.vx = way * float(m.get("push", 1.5))
			freeze = m.get("stop", 0.05)
			play.shake = maxf(play.shake, 0.15 + dmg * 0.045)
			if m.get("heavy", false):
				view.shadow = 0.12
				freeze = maxf(freeze, 0.15)
			var lift: float = m.get("lift", 0.0)
			if lift > 0.0:
				who.vh = lift
				who.h = maxf(who.h, 0.02)
				who.down = 0.55
				who.stun = 0.0
			elif who.h > 0.0:
				who.vh = 3.4
				who.down = maxf(who.down, 0.35)
			else:
				who.stun = 0.2 + dmg * 0.011
				who.react = m.get("react", "colpito")
			if who == rival:
				who.chain = who.chain + 1 if clock - who.chain_at < 1.2 else 1
				who.chain_at = clock
				if who.chain >= FOE_CHAIN:
					who.escape = true
		view.spark(hx, hh, 12 + int(dmg * 2.0), 8.0 + dmg * 0.4, col)
		view.splash(hx, 8 + int(dmg), 4.5, hh)
		view.glow(hx, hh, 0.7 + dmg * 0.06, Color(col, 0.9), 0.14, 2.0)
		if dmg >= 9.0:
			view.shock(hx, hh, col, 12.0 + dmg * 0.4, 0.28)
			view.ripple(who.x, 7.0, 0.6)
		play.main.snd("slam" if dmg >= 11.0 else "hit")
		who.power = minf(100.0, who.power + dmg * 0.5)
		by.power = minf(100.0, by.power + dmg * 0.85)
		if by == hero:
			var p: Player = play.main.player
			p.mana = minf(p.max_mana, p.mana + p.max_mana * 0.06)
	if who.hp <= 0.0:
		_knock_out(who)
	return true


func _knock_out(who: Fighter) -> void:
	if state != "fight":
		return
	var other: Fighter = rival if who == hero else hero
	who.hp = 0.0
	who.down = 99.0
	who.stun = 0.0
	who.move = ""
	who.vh = 6.5
	who.h = maxf(who.h, 0.02)
	who.vx = signf(who.x - other.x) * 3.6
	other.wins += 1
	state = "ko"
	t = 0.0
	Coinop.via(play.main)
	Coinop.dice(play.main, "K.O.", {"dur": 1.0, "dopo": 0.15, "wide": 0.2, "pal": Coinop.ROSSO})
	if other == hero and hero.hp >= hero.max_hp:
		Coinop.dice(play.main, "PERFECT", {"dur": 0.9})
	if rival.wins >= 2:      # sfida persa: il conto del gettone, poi si ricomincia da capo
		for i in 3:
			Coinop.dice(play.main, "CONTINUE? %d" % (3 - i), {"dur": 0.8, "pal": Coinop.GELO, "snd": "page"})
	freeze = 0.4
	view.shadow = 0.4
	play.shake = 1.1
	view.lightning(who.x, 0.5, -1.5)
	view.splash(who.x, 50, 8.0)
	play.main.snd("death")


# ------------------------------------------------------------------ le magie e gli aiuti
func _spell(slot: int) -> void:
	var p: Player = play.main.player
	var id: String = p.spells[slot]
	if id == "" or p.spell_cd[slot] > 0.0 or hero.move == "crono":
		return
	var sd: Dictionary = Rpg.SPELLS[id]
	var move := id if MOVES.has(id) else "aiuto"
	if hero.h > 0.0 and not (id in ["dardo", "fulmine"]):
		return
	if p.mana < float(sd["cost"]):
		view.puff(hero.x + hero.face * 0.7, hero.h + 1.4, 6, 0.6, 1.2, Color(0.4, 0.35, 0.55, 0.5), 0.3, 0.4)
		return
	# una magia si lancia anche a meta' di un colpo: si concatenano
	if hero.move != "" and MOVES[hero.move].has("hit"):
		hero.move = ""
	if _start_move(hero, move):
		p.mana -= float(sd["cost"])
		p.spell_cd[slot] = float(sd["cd"])
		ai["spell"] = id


func _cast(f: Fighter, move: String) -> void:
	var hx := f.x + f.face * 0.8
	var hh := f.h + 1.35
	var foe: Fighter = rival if f == hero else hero
	match move:
		"dardo":
			shots.append({"x": hx, "h": hh, "v": f.face * 15.0, "life": 1.1})
			view.spark(hx, hh, 18, 6.0, Color(0.75, 0.55, 1.0))
			view.glow(hx, hh, 1.2, Color(0.65, 0.4, 1.0), 0.2, 3.0)
			play.main.snd2("incantesimo_dardo", "swing")
		"nova":
			play.shake = 0.9
			view.shadow = 0.07
			for i in 110:
				var a := play.rng.randf_range(0.05, PI - 0.05)
				var s := play.rng.randf_range(3.0, 12.0)
				var life := play.rng.randf_range(0.3, 0.75)
				view.bits.append({"p": Vector3(f.x, 0.3, play.rng.randf_range(-0.6, 0.8)), "v": Vector3(cos(a) * s, sin(a) * s * 0.65, 0.0), "life": life, "max": life,
						"col": Color(1.0, 0.55, 0.12) if i % 2 == 0 else Color(1.0, 0.85, 0.45), "size": play.rng.randf_range(0.06, 0.12), "g": 5.0, "line": true})
			view.glow(f.x, 0.8, 1.5, Color(1.0, 0.5, 0.1, 0.8), 0.4, 3.0)
			view.shock(f.x, 0.8, Color(1.0, 0.55, 0.2), 16.0, 0.4)
			view.ripple(f.x, 11.0, 0.5, Color(1.0, 0.65, 0.25))
			view.puff(f.x, 0.3, 22, 4.0, 2.6, Color(0.35, 0.38, 0.42, 0.18), 0.8, 1.4)
			if absf(foe.x - f.x) < 3.0 and foe.h < 2.2:
				_hurt(foe, f, {"dmg": 16.0, "push": 7.5, "lift": 6.5, "stop": 0.13, "heavy": true, "both": true}, foe.x, foe.h + 1.2)
			play.main.snd2("incantesimo_nova", "slam")
		"fulmine":
			view.white = 0.25
			play.shake = 0.7
			view.arc(Vector3(hx, hh, 0.3), Vector3(foe.x, foe.h + 1.2, 0.3), 0.09, 0.35)
			view.arc(Vector3(foe.x + play.rng.randf_range(-1.0, 1.0), 14.0, 0.0), Vector3(foe.x, foe.h + 1.3, 0.3), 0.12, 0.3)
			view.glow(foe.x, foe.h + 1.2, 2.0, Color(0.65, 0.85, 1.0), 0.35)
			if absf(foe.x - f.x) < 8.5 and _hurt(foe, f, {"dmg": 10.0, "push": 1.0, "stop": 0.1}, foe.x, foe.h + 1.3) and foe.h <= 0.0 and not foe.block:
				foe.para = 1.1
				foe.stun = maxf(foe.stun, 0.2)
			view.charged = 0.7          # la scarica corre sull'acqua: chi ha i piedi dentro la prende
			hero.zapped = false
			play.main.snd2("incantesimo_fulmine", "roar")
		"gelo":
			view.ice = 1.0
			for i in 90:
				var a := play.rng.randf_range(-0.38, 0.38)
				var s := play.rng.randf_range(7.0, 16.0)
				var life := play.rng.randf_range(0.2, 0.46)
				view.bits.append({"p": Vector3(hx, hh, play.rng.randf_range(-0.2, 0.6)), "v": Vector3(f.face * cos(a) * s, sin(a) * s, 0.0), "life": life, "max": life,
						"col": Color(0.75, 0.92, 1.0), "size": play.rng.randf_range(0.05, 0.11), "g": 2.0, "line": true})
			view.puff(f.x + f.face * 3.0, 1.0, 14, 3.0, 0.8, Color(0.35, 0.55, 0.7, 0.16), 0.6, 0.8)
			var ahead := (foe.x - f.x) * f.face
			if ahead > 0.0 and ahead < 5.6 and foe.gone <= 0.0:
				var air := foe.h > 0.3
				if _hurt(foe, f, {"dmg": 13.0 if air else 7.0, "push": 0.6, "stop": 0.1}, foe.x, foe.h + 1.2):
					foe.slow = 4.0
					if air:
						foe.vh = -15.0
						foe.down = 0.8
					elif not foe.block:
						foe.frozen = 0.9
						foe.stun = 0.0
			play.main.snd2("incantesimo_gelo", "swing")
		"aiuto":
			match str(ai.get("spell", "cura")):
				"cura":
					f.hp = minf(f.max_hp, f.hp + 24.0)
					view.puff(f.x, 0.4, 30, 1.0, 3.0, Color(0.3, 1.0, 0.5, 0.8), 0.28, 0.8)
				"rigenera":
					f.regen = 8.0
					view.puff(f.x, 0.4, 20, 1.2, 2.0, Color(0.4, 1.0, 0.6, 0.7), 0.25, 0.9)
				_:
					f.shield = 32.0
					view.ripple(f.x, 3.0, 0.6, Color(0.9, 0.95, 1.0), 1.2, false)
					view.glow(f.x, 1.2, 1.8, Color(0.75, 0.85, 1.0), 0.5)
			play.main.snd2("incantesimo_" + str(ai.get("spell", "cura")), "bonfire")
		"crono":
			_chrono()
		"colonna":
			columns.append({"x": hero.x, "t": 0.0, "done": false})
		"lame":
			for i in 7:
				var o := W3DBuilder.new()
				o.box(Transform3D.IDENTITY, Vector3(0.11, 0.75, 0.05), Color(0.82, 0.92, 1.0, 0.25), 0.05, 8)
				o.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.46, 0)), Vector3(0.2, 0.16, 0.09), Color(0.3, 0.2, 0.12), 0.05, 8)
				var x := clampf(hero.x + (i - 3) * 1.15 + play.rng.randf_range(-0.2, 0.2), center - HALF, center + HALF)
				blades.append({"x": x, "h": 9.0 + play.rng.randf() * 3.5, "stuck": -1.0, "node": play._mesh_node(o)})
			play.main.snd("swing")


# ------------------------------------------------------------------ il Cronotone: esce una cosa a caso e fa da sola
func _chrono() -> void:
	play.main.snd("level")
	view.shock(hero.x, 1.4, Color(0.55, 0.4, 1.0), 20.0, 0.6)
	view.glow(hero.x, 1.4, 2.6, Color(0.6, 0.45, 1.0), 0.5, 4.0)
	var kinds := ["televisore", "distributori", "auto", "bibita", "videocassetta"]
	_summon(kinds[play.rng.randi() % kinds.size()])


func _summon(kind: String) -> void:
	if kind == "bibita":
		hero.hp = minf(hero.max_hp, hero.hp + 30.0)
		view.puff(hero.x, 0.5, 40, 1.4, 3.5, Color(0.35, 1.0, 0.6, 0.8), 0.26, 0.9)
		return
	if kind == "videocassetta":
		rival.slow = 5.0
		view.white = 0.3
		for i in 6:
			view.ripple(rival.x, 1.5 + i * 0.7, 0.8, Color(0.5, 1.0, 0.9), 0.3 + i * 0.35, false)
		return
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.material_override = play.sk.stand_material()
	if kind == "televisore":
		var o := W3DBuilder.new()
		o.box(Transform3D.IDENTITY, Vector3(1.2, 0.9, 0.8), Color(0.28, 0.18, 0.11), 0.1, 8)
		o.box(Transform3D(Basis.IDENTITY, Vector3(-0.16, 0.0, 0.42)), Vector3(0.74, 0.66, 0.05), Color(0.65, 0.85, 0.9, 0.15), 0.05, 8)
		mi.mesh = o.mesh()
	else:
		var old := W3DEighties.new()
		mi.mesh = old._mesh("auto0" if kind == "auto" else kind)
		old.free()
		var turn := Basis(Vector3.UP, PI * 0.5) if kind == "auto" else Basis.IDENTITY
		mi.transform = Transform3D(turn * Basis.from_scale(Vector3.ONE * 0.8), Vector3(0.0, -0.65 if kind == "auto" else -0.98, 0.0))
	root.add_child(mi)
	play.sk.vp.add_child(root)
	play.nodes.append(root)
	var s := {"kind": kind, "x": rival.x, "h": 11.0, "vx": 0.0, "vh": -4.0, "a": play.rng.randf_range(-0.4, 0.4), "va": play.rng.randf_range(-2.0, 2.0),
			"node": root, "done": false, "life": 2.2}
	if kind == "auto":
		# l'auto attraversa la palude alle spalle di Kilgore
		var from := center - 14.0 if rival.x > hero.x else center + 14.0
		s.merge({"x": from, "h": 0.75, "vx": signf(center - from) * 21.0, "vh": 0.0, "a": 0.0, "va": 0.0, "life": 1.5}, true)
	summoned.append(s)


func _step_summoned(dt: float) -> void:
	for i in range(summoned.size() - 1, -1, -1):
		var s: Dictionary = summoned[i]
		var car: bool = s["kind"] == "auto"
		s["life"] = float(s["life"]) - dt
		if not car:
			s["vh"] = float(s["vh"]) - GRAVITY * dt
		s["x"] = float(s["x"]) + float(s["vx"]) * dt
		s["h"] = float(s["h"]) + float(s["vh"]) * dt
		s["a"] = float(s["a"]) + float(s["va"]) * dt
		var x: float = s["x"]
		var h: float = s["h"]
		if car:
			view.splash(x - signf(s["vx"]) * 1.2, 5, 5.0)
			view.glow(x + signf(s["vx"]) * 1.8, 0.8, 0.8, Color(1.0, 0.9, 0.6, 0.7), 0.1)
		var struck: bool = not s["done"] and absf(x - rival.x) < (1.8 if car else 0.9) and h < rival.h + (2.0 if car else 2.6) and (not car or rival.h < 1.7)
		if struck:
			s["done"] = true
			rival.block = false
			rival.down = 0.0
			rival.gone = 0.0
			_hurt(rival, hero, {"dmg": 24.0 if car else (26.0 if s["kind"] == "distributori" else 20.0), "push": 8.0 if car else 3.0,
					"lift": 9.0 if car else 4.0, "stop": 0.15, "heavy": true, "both": true}, rival.x, rival.h + 1.2)
		var floor_h: float = {"televisore": 0.45, "distributori": 0.98}.get(s["kind"], 0.0)
		if not car and h < floor_h:
			s["h"] = floor_h
			if absf(float(s["vh"])) > 5.0:
				view.splash(x, 45, 8.0)
				view.ripple(x, 8.0, 0.8)
				view.spark(x, 0.4, 20, 7.0, Color(0.7, 0.95, 1.0))
				play.shake = maxf(play.shake, 0.6)
				play.main.snd("slam")
			s["vh"] = -float(s["vh"]) * 0.18 if absf(float(s["vh"])) > 5.0 else 0.0
			s["va"] = float(s["va"]) * 0.3
			s["a"] = lerpf(float(s["a"]), 0.0, minf(1.0, dt * 6.0))
		var node: Node3D = s["node"]
		node.transform = Transform3D(play._along(clampf(x, center - 10.0, center + 10.0)) * Basis(Vector3.BACK, s["a"]), view.at(x, s["h"], -1.4 if car else 0.0))
		if car:
			node.position = view.at(x, s["h"], -0.9) + play._along(center).x * (x - clampf(x, center - DuelloVista.REACH, center + DuelloVista.REACH))
		if float(s["life"]) <= 0.0:
			view.puff(x, h, 18, 1.5, 2.0, Color(0.5, 0.4, 1.0, 0.7), 0.5, 0.5)
			play._free(node)
			summoned.remove_at(i)


# ------------------------------------------------------------------ comandi
func _drive_hero(dt: float, inp: Dictionary) -> void:
	var f := hero
	var press_block: bool = inp.get("block", false) and not ai.get("held_block", false)
	ai["held_block"] = inp.get("block", false)
	buffer["punch"] = 0.18 if inp.get("punch", false) else float(buffer["punch"]) - dt
	buffer["kick"] = 0.18 if inp.get("kick", false) else float(buffer["kick"]) - dt
	f.block_t = 0.0 if press_block else f.block_t + dt
	f.block = false
	f.low = false
	if f.stun > 0.0 or f.down > 0.0 or f.frozen > 0.0:
		return
	if inp.get("spell1", false):
		_spell(0)
	if inp.get("spell2", false):
		_spell(1)
	var dir: float = inp.get("dir", 0.0)
	var down := float(inp.get("down", 0.0)) > 0.45
	if f.move != "":
		var m: Dictionary = MOVES[f.move]
		# la raffica: premendo ancora si passa al colpo seguente
		if m.has("next") and float(buffer["punch"]) > 0.0 and f.t >= float(m["from"]):
			buffer["punch"] = 0.0
			_start_move(f, m["next"])
		return
	var ground := f.h <= 0.0
	if ground:
		f.low = down
		f.block = inp.get("block", false) and not down
		var want := 0.0 if f.low or f.block else dir * (WALK if signf(dir) == f.face else WALK * 0.82)
		f.vx = lerpf(f.vx, want, minf(1.0, dt * (2.5 if view.ice > 0.0 else 18.0)))
		if inp.get("jump", false) and not f.block:
			f.vh = JUMP
			f.h = 0.02
			f.vx = dir * WALK
			view.splash(f.x, 16, 5.0)
			view.ripple(f.x, 5.0, 0.6)
			play.main.snd("roll")
	if inp.get("chrono", false) and f.power >= 100.0 and ground:
		if _start_move(f, "crono"):
			f.power = 0.0
			f.vx = 0.0
		return
	var punch := float(buffer["punch"])
	var kick := float(buffer["kick"])
	if punch > 0.0 and kick > 0.0 and ground:
		buffer = {"punch": 0.0, "kick": 0.0}
		_start_move(f, "presa")
	# un istante di attesa per capire se arriva anche l'altro tasto (la presa)
	elif punch > 0.0 and punch < 0.15:
		buffer["punch"] = 0.0
		_start_move(f, ("montante" if down else "pugno1") if ground else "volo")
	elif kick > 0.0 and kick < 0.15:
		buffer["kick"] = 0.0
		if not ground:
			_start_move(f, "schianto" if down else "volo")
		elif absf(dir) > 0.3 and signf(dir) == f.face:
			_start_move(f, "scivola")
		else:
			_start_move(f, "calcio")


## si avvicina, picchia a coppie, para, scansa le magie, sparisce e ricompare; ferita diventa piu' cattiva
func _drive_rival(dt: float) -> void:
	var f := rival
	var rng := play.rng
	for k: String in ["blades", "column", "vanish", "think", "hold"]:
		ai[k] = float(ai[k]) - dt
	f.block = f.block and float(ai["hold"]) > 0.0
	# troppi colpi di fila: si scioglie in acqua, riappare dietro e colpisce
	if f.escape and f.down <= 0.0 and f.h <= 0.0 and f.frozen <= 0.0 and f.para <= 0.0 and f.held <= 0.0 and f.rewind <= 0.0:
		f.escape = false
		f.chain = 0
		f.stun = 0.0
		f.block = false
		f.vx = 0.0
		if _start_move(f, "svanisce"):
			f.t = 0.2
			f.gone = 0.05
		return
	if f.stun > 0.0 or f.down > 0.0 or f.frozen > 0.0 or f.para > 0.0 or f.rewind > 0.0:
		f.block = false
		return
	var d := absf(hero.x - f.x)
	var fury := (1.2 if f.hp < f.max_hp * 0.5 else 1.0) + 0.07 * hero.wins
	if f.move != "":
		var m: Dictionary = MOVES[f.move]
		if m.has("next") and f.t >= float(m["from"]) and d < 2.6:
			_start_move(f, m["next"])
		return
	if f.h > 0.0:
		if d < 2.2 and f.vh > -3.0:
			_start_move(f, "volo")
		return
	var danger: bool = (not shots.is_empty() and absf(float(shots[0]["x"]) - f.x) < 3.5) or (hero.move != "" and MOVES[hero.move].has("hit") and hero.t < 0.05 and d < 2.4)
	if danger and rng.randf() < 0.12 * fury:
		f.block = true
		ai["hold"] = 0.3
	if f.block:
		f.vx = 0.0
		return
	if f.counter:
		f.counter = false
		if d < 2.4 and rng.randf() < 0.3:
			_start_move(f, "taglio")
			return
	if float(ai["think"]) <= 0.0:
		ai["think"] = rng.randf_range(0.24, 0.48) / fury
		var r := rng.randf()
		if float(ai["vanish"]) <= 0.0 and (d > 4.2 or hero.move in ["nova", "fulmine", "crono"]):
			ai["vanish"] = rng.randf_range(6.5, 9.0) / fury
			f.vx = 0.0
			_start_move(f, "svanisce")
		elif float(ai["column"]) <= 0.0 and d > 2.6:
			ai["column"] = rng.randf_range(5.5, 7.5) / fury
			f.vx = 0.0
			_start_move(f, "colonna")
		elif float(ai["blades"]) <= 0.0 and d > 3.4:
			ai["blades"] = rng.randf_range(6.0, 8.5) / fury
			f.vx = 0.0
			_start_move(f, "lame")
		elif d < 2.1:
			if r < 0.66:
				_start_move(f, "taglio")
			elif r < 0.86:
				_start_move(f, "ciclone")
			else:
				ai["go"] = -1.0 if r < 0.95 else 0.0
		else:
			ai["go"] = 1.0 if r < 0.86 else 0.0
			if d < 5.0 and rng.randf() < 0.16:
				f.vh = 10.0
				f.h = 0.02
				f.vx = f.face * 5.0
				view.splash(f.x, 14, 5.0)
				return
	if f.move == "":
		f.vx = float(ai["go"]) * f.face * FOE_WALK


# ------------------------------------------------------------------ il passo di un lottatore
func _move_fighter(f: Fighter, o: Fighter, dt: float) -> void:
	var d := dt * (0.5 if f.slow > 0.0 else 1.0)
	f.slow -= dt
	f.para -= dt
	f.flash -= dt
	f.gone -= dt
	f.frozen -= dt
	if f.regen > 0.0:
		f.regen -= dt
		f.hp = minf(f.max_hp, f.hp + 4.0 * dt) if f.hp > 0.0 else 0.0
	if f.para > 0.0:
		f.vx = 0.0
		if play.rng.randf() < 0.35:
			view.arc(Vector3(f.x + play.rng.randf_range(-0.6, 0.6), f.h + play.rng.randf_range(0.2, 2.0), 0.4), Vector3(f.x, f.h + play.rng.randf_range(0.4, 1.8), 0.4), 0.025, 0.07)
	if f.frozen <= 0.0 and f.para <= 0.0:
		f.stun -= d
	if f.down > 0.0 and f.down < 90.0 and f.h <= 0.0:
		f.down -= d
	var before := f.h
	if f.h > 0.0 or f.vh > 0.0:
		f.vh -= GRAVITY * d * (0.12 if f.move == "schianto" and f.t < 0.12 else 1.0)
		f.h += f.vh * d
	if f.move == "schianto" and f.t > 0.12 and f.h > 0.0:
		f.vh = minf(f.vh, MOVES["schianto"]["drop"])
	f.x = clampf(f.x + f.vx * d, center - HALF, center + HALF)
	if f.h <= 0.0:
		if before > 0.0:
			var hard := -f.vh
			view.splash(f.x, 8 + int(hard * 1.4), 2.5 + hard * 0.32)
			view.ripple(f.x, 3.0 + hard * 0.35, 0.7)
			if f.down > 0.0 and hard > 9.0:
				f.vh = hard * 0.3
				f.h = 0.02
				play.shake = maxf(play.shake, 0.35)
				play.main.snd("slam")
			else:
				f.vh = 0.0
				if f.move == "schianto":
					_slam(f, o)
				elif f.move == "volo":
					f.move = ""
		if f.vh <= 0.0:
			f.h = 0.0
		if f.move == "" or not MOVES[f.move].has("slide"):
			if f.stun > 0.0 or f.down > 0.0 or f.move != "":
				f.vx *= pow(0.15 if view.ice > 0.0 else 0.001, d)
	if f.move == "" and f.stun <= 0.0 and f.down <= 0.0 and f.h <= 0.0 and f.frozen <= 0.0 and f.held <= 0.0:
		f.face = 1.0 if o.x >= f.x else -1.0
	if f.h <= 0.0 and absf(f.vx) > 0.5:
		var old := f.walk
		f.walk += absf(f.vx) * d * 2.6
		if int(old / PI) != int(f.walk / PI):
			view.splash(f.x, 7, 3.0)
			view.ripple(f.x, 2.4, 0.5)
	if f.rewind > 0.0:
		# il tempo le torna indietro: rifa' il colpo al contrario, poi resta scoperta
		f.rewind -= dt
		f.t = maxf(0.0, f.t - dt * 0.9)
		if play.rng.randf() < 0.45:
			view.ghost(f.node, Color(0.55, 0.4, 1.0, 0.45), 0.35)
		if f.rewind <= 0.0:
			f.move = ""
			f.stun = 0.85
			f.react = "colpito"
	elif f.move != "":
		_act(f, o, d)
	_carry(f, o, dt)


## lo schianto: l'onda che butta giu' chi e' vicino
func _slam(f: Fighter, o: Fighter) -> void:
	play.shake = 1.0
	view.splash(f.x, 70, 11.0)
	view.ripple(f.x, 12.0, 0.7, Color(0.9, 0.95, 1.0))
	view.ripple(f.x, 7.0, 0.9)
	view.shock(f.x, 0.3, Color(0.7, 0.6, 1.0), 15.0, 0.4)
	view.glow(f.x, 0.4, 2.0, Color(0.65, 0.5, 1.0), 0.3, 6.0)
	if absf(o.x - f.x) < 2.5 and o.h < 0.5:
		_hurt(o, f, MOVES["schianto"], o.x, 0.4)
	f.move = ""
	f.stun = 0.15
	f.react = "pancia"
	play.main.snd("slam")


func _act(f: Fighter, o: Fighter, d: float) -> void:
	var name := f.move
	var m: Dictionary = MOVES[name]
	var t0 := f.t
	f.t += d
	var keys: Array = m["k"]
	if m.has("slide") and f.t > 0.07 and f.t < float(keys[keys.size() - 2][0]):
		f.vx = f.face * float(m["slide"])
		if name == "scivola":
			view.splash(f.x - f.face * 0.3, 4, 5.5)
			if play.rng.randf() < 0.3:
				view.ripple(f.x, 2.5, 0.45)
		if m.get("spin", false):
			f.vx = signf(o.x - f.x) * float(m["slide"])
			view.splash(f.x + play.rng.randf_range(-1.2, 1.2), 3, 5.0)
			if play.rng.randf() < 0.5:
				view.ripple(f.x, 6.0, 0.3, Color(0.6, 0.85, 1.0), play.rng.randf_range(0.3, 1.9))
			if absf(f.x - o.x) < 4.5:
				o.x = clampf(o.x + signf(f.x - o.x) * 1.8 * d, center - HALF, center + HALF)
	if name == "svanisce":
		if t0 < 0.22 and f.t >= 0.22:
			view.splash(f.x, 60, 5.0, 1.0)
			view.glow(f.x, 1.1, 1.5, Color(0.5, 0.8, 1.0), 0.3)
		if f.t > 0.22 and f.t < 0.64:
			f.gone = 0.05
		if t0 < 0.64 and f.t >= 0.64:
			f.x = clampf(o.x - o.face * 1.6, center - HALF, center + HALF)
			f.face = 1.0 if o.x >= f.x else -1.0
			f.gone = 0.0
			view.splash(f.x, 50, 7.5)
			view.ripple(f.x, 6.0, 0.6)
	if m.has("cast") and t0 < float(m["cast"]) and f.t >= float(m["cast"]):
		_cast(f, name)
	if f.move == name and m.has("hit"):
		for i in (m["hit"] as Array).size():
			var window: Array = m["hit"][i]
			if f.t < float(window[0]) or t0 > float(window[1]) or f.hits.has(i):
				continue
			var ahead := (o.x - f.x) * f.face
			var reach: float = m["reach"]
			var up := f.h + float(m["hy"])
			var top := o.h + (1.2 if o.low else 2.1)
			var low := o.h - 0.3
			if ahead < (-reach if m.get("both", false) else -0.3) or ahead > reach or up + float(m.get("tall", 0.35)) < low or up - 0.4 > top:
				continue
			f.hits[i] = true
			if m.get("grab", false):
				if o.h <= 0.0 and o.down <= 0.0 and o.gone <= 0.0 and not (o == rival and o.move in ARMORED):
					o.held = 0.55
					o.move = ""
					o.stun = 0.6
					o.block = false
					o.react = "pancia"
					play.main.snd("hit")
				else:
					f.hits.erase(i)
				continue
			if _hurt(o, f, m, o.x - f.face * 0.3, clampf(up, low + 0.4, top - 0.2)) and m.get("column", false):
				columns.append({"x": o.x, "t": 0.55, "done": true})
				view.splash(o.x, 50, 12.0)
	if f.move == name and f.t >= float(keys[keys.size() - 1][0]) and not m.get("air", false):
		f.move = ""


## la presa: la solleva, la fa roteare e la scaglia
func _carry(f: Fighter, o: Fighter, dt: float) -> void:
	if o.held <= 0.0:
		return
	if f.move != "presa":
		o.held = 0.0
		return
	o.held -= dt
	o.stun = 0.3
	var a := clampf((f.t - 0.1) / 0.4, 0.0, 1.0)
	o.x = clampf(f.x + f.face * cos(a * PI * 1.5) * 1.3, center - HALF, center + HALF)
	o.h = sin(a * PI) * 2.6 + 0.02
	o.vh = 0.0
	o.vx = 0.0
	if f.t >= 0.51:
		o.held = 0.0
		o.vx = f.face * 11.0
		o.vh = 4.5
		o.down = 0.9
		o.stun = 0.0
		o.hp -= 16.0
		stats["hits"] = int(stats["hits"]) + 1
		play.shake = 0.8
		freeze = 0.12
		view.shadow = 0.09
		view.spark(o.x, o.h + 1.0, 36, 12.0, Color(0.75, 0.6, 1.0))
		view.shock(o.x, o.h + 1.0, Color(0.65, 0.5, 1.0), 15.0, 0.35)
		f.power = minf(100.0, f.power + 20.0)
		play.main.snd("slam")
		if o.hp <= 0.0:
			_knock_out(o)


# ------------------------------------------------------------------ dardi, colonne e lame
func _step_dangers(dt: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var s: Dictionary = shots[i]
		s["x"] = float(s["x"]) + float(s["v"]) * dt
		s["life"] = float(s["life"]) - dt
		var x: float = s["x"]
		var h: float = s["h"]
		view.spark(x, h, 2, 2.5, Color(0.7, 0.5, 1.0))
		# apre un varco nella pioggia
		view.drops = view.drops.filter(func(d): return absf((d["p"] as Vector3).x - x) > 0.7 or absf((d["p"] as Vector3).y - h) > 0.7)
		for k in range(blades.size() - 1, -1, -1):
			var b: Dictionary = blades[k]
			if absf(float(b["x"]) - x) < 0.45 and absf(float(b["h"]) - h) < 1.0:
				view.spark(b["x"], h, 12, 6.0, Color(0.8, 0.9, 1.0))
				play._free(b["node"])
				blades.remove_at(k)
		if rival.gone <= 0.0 and absf(rival.x - x) < 0.55 and h > rival.h - 0.2 and h < rival.h + (1.2 if rival.low else 2.2):
			if _hurt(rival, hero, {"dmg": 7.0, "push": 2.0, "stop": 0.065}, x, h):
				s["life"] = 0.0
				view.shock(x, h, Color(0.65, 0.45, 1.0), 9.0, 0.25)
		if float(s["life"]) <= 0.0 or absf(x - center) > 14.0:
			shots.remove_at(i)
	for i in range(columns.size() - 1, -1, -1):
		var c: Dictionary = columns[i]
		c["t"] = float(c["t"]) + dt
		var x: float = c["x"]
		if not c["done"]:
			if play.rng.randf() < 0.6:
				view.splash(x + play.rng.randf_range(-0.7, 0.7), 1, 3.0)
			if float(c["t"]) > 0.65:
				c["done"] = true
				c["t"] = 0.55
				play.shake = maxf(play.shake, 0.55)
				view.splash(x, 70, 13.0)
				view.ripple(x, 7.0, 0.7)
				play.main.snd("slam")
				if absf(hero.x - x) < 1.0 and hero.h < 1.8:
					_hurt(hero, rival, {"dmg": 13.0, "push": 0.6, "lift": 13.0, "stop": 0.11, "both": true}, hero.x, 0.8)
		if float(c["t"]) > 1.2:
			columns.remove_at(i)
	for i in range(blades.size() - 1, -1, -1):
		var b: Dictionary = blades[i]
		var x: float = b["x"]
		var stuck: float = b["stuck"]
		if stuck >= 0.0:
			b["stuck"] = stuck - dt
			# piantate sbarrano il passo: si saltano, o le spezza la scivolata
			if hero.move == "scivola" and absf(hero.x - x) < 0.6:
				view.spark(x, 0.4, 18, 8.0, Color(0.85, 0.95, 1.0))
				b["stuck"] = -9.0
			elif hero.h < 0.6 and absf(hero.x - x) < 0.35 and hero.held <= 0.0:
				hero.x = x + (-0.35 if hero.x < x else 0.35)
			if float(b["stuck"]) < 0.0:
				play._free(b["node"])
				blades.remove_at(i)
				continue
		else:
			b["h"] = float(b["h"]) - 13.0 * dt
			var h: float = b["h"]
			if absf(x - hero.x) < 0.45 and h < hero.h + (1.3 if hero.low else 2.1) and h > hero.h:
				_hurt(hero, rival, {"dmg": 6.0, "push": 0.8, "stop": 0.04}, x, h)
				play._free(b["node"])
				blades.remove_at(i)
				continue
			if h < 0.45:
				b["h"] = 0.45
				b["stuck"] = 3.5
				view.splash(x, 10, 3.5)
				view.ripple(x, 2.5, 0.45)
		var node: Node3D = b["node"]
		node.position = view.at(x, b["h"])
	_step_summoned(dt)
	# la scarica sull'acqua tocca anche Kilgore, se resta coi piedi dentro
	if view.charged > 0.0 and view.charged < 0.5 and not hero.zapped and state == "fight":
		hero.zapped = true
		if hero.h <= 0.0:
			hero.hp = maxf(1.0, hero.hp - 6.0)
			hero.move = ""
			hero.stun = 0.35
			hero.react = "colpito"
			view.spark(hero.x, 0.4, 24, 5.0, Color(0.75, 0.88, 1.0))


# ------------------------------------------------------------------ il passo
func step(dt: float, inp: Dictionary) -> void:
	if state == "":
		if not play.quiet and play.x >= start_x():
			_begin()
		else:
			_around(dt)
		return
	if state == "done":
		_around(dt)
		return
	t += dt
	clock += dt
	shown_t += dt
	for f: Fighter in [hero, rival]:
		f.shown = lerpf(f.shown, f.hp, minf(1.0, dt * 4.0))
	view.step(dt)
	if freeze > 0.0:
		freeze -= dt
		view.draw()
		return
	var p: Player = play.main.player
	if state == "intro" and t >= (1.4 if round_n == 1 else 0.8):
		state = "fight"
		Coinop.dice(play.main, "FIGHT!", {"dur": 0.6, "pal": Coinop.ROSSO, "snd": "conto_fight"})
	if state == "fight":
		p.mana = minf(p.max_mana, p.mana + p.max_mana * 0.05 * dt)
		_drive_hero(dt, inp)
		_drive_rival(dt * (0.5 if rival.slow > 0.0 else 1.0))
	_move_fighter(hero, rival, dt)
	_move_fighter(rival, hero, dt)
	# i due non si attraversano (ma la scivolata passa sotto a chi e' in aria)
	var gap := rival.x - hero.x
	if absf(gap) < GAP and absf(hero.h - rival.h) < 1.2 and hero.down <= 0.0 and rival.down <= 0.0 and hero.held <= 0.0 and rival.held <= 0.0 and rival.gone <= 0.0 and rival.move != "ciclone":
		var s := (GAP - absf(gap)) * 0.5 * (1.0 if gap >= 0.0 else -1.0)
		hero.x = clampf(hero.x - s, center - HALF, center + HALF)
		rival.x = clampf(rival.x + s, center - HALF, center + HALF)
	_step_dangers(dt)
	if state == "ko" and t > (4.0 if rival.wins >= 2 else 2.4):
		if hero.wins >= 2:
			state = "finale"
			t = 0.0
			_clear_things()
			play.main.snd("level")
		else:
			if rival.wins >= 2:
				# si ricomincia la sfida da capo
				hero.wins = 0
				rival.wins = 0
				hero.power = 0.0
				rival.power = 0.0
				round_n = 0
				view.drops.clear()
			round_n += 1
			_new_round()
	if state == "finale":
		if play.rng.randf() < 0.08 and t > 1.6 and t < 4.0:      # qualche increspatura dove affonda
			view.splash(rival.x, 2, 1.5)
		if t > 5.0:
			if play.main.testing:      # le prove tirano dritto
				_victory()
				return
			_acclaim_start()
	if state == "acclama":
		_acclaim_step(dt)
		if state == "done":
			return
	_pose(hero, dt)
	_pose(rival, dt)
	_effects(dt)
	view.draw()
	# l'eroe "vero" segue il lottatore: la camera guarda la via in mezzo ai due
	play.x = hero.x
	play.h = 0.0
	play.road.s = (hero.x + rival.x) * 0.5 * Game.TS
	p.position = play.road.point(hero.x * Game.TS)
	p.spr.visible = false


## la palude quando non si combatte: Pioggia chiama l'acqua, e il buio e la pioggia crescono avvicinandosi
func _around(dt: float) -> void:
	var seen := absf(play.x - center) < SEEN
	view.show_all(seen)
	if not seen:
		return
	clock += dt
	var waiting := state == ""
	view.near = clampf((play.x - (center - 36.0)) / 28.0, 0.0, 1.0) if waiting else maxf(0.0, view.near - dt * 0.25)
	hero.x = play.x
	hero.h = maxf(0.0, play.h)
	if waiting:
		_pose(rival, dt)
		if play.grounded and absf(play.vx) > 1.0 and absf(play.x - center) < CLEAR - 3.0 and int(clock * 5.0) != int((clock - dt) * 5.0):
			view.splash(play.x, 8, 3.2)
			view.ripple(play.x, 2.6, 0.55)
	view.step(dt)
	view.draw()


## scie delle armi, sagome fantasma e il velo di gelo o di riavvolgimento sulle figure
func _effects(dt: float) -> void:
	var ghostly := int(clock * 20.0) != int((clock - dt) * 20.0)
	for f: Fighter in [hero, rival]:
		var key := "hero" if f == hero else "rival"
		if f.move != "" and MOVES[f.move].has("trail") and f.rewind <= 0.0:
			view.trail(key, _limb_end(f, MOVES[f.move]["trail"]))
		if ghostly and (f.move in ["scivola", "schianto", "ciclone"] or (f.down > 0.0 and absf(f.vx) > 7.0)):
			view.ghost(f.node, Color(0.5, 0.35, 1.0, 0.32) if f == hero else Color(0.35, 0.65, 1.0, 0.32))
		var tint := Color(0, 0, 0, 0)
		if f.frozen > 0.0:
			tint = Color(0.7, 0.9, 1.0, 0.55)
		elif f.flash > 0.0:
			tint = Color(0.7, 0.55, 1.0, f.flash * 1.8)
		elif f.shield > 0.0:
			tint = Color(0.8, 0.9, 1.0, 0.12 + 0.06 * sin(clock * 8.0))
		f.overlay.albedo_color = tint
		for mi: MeshInstance3D in f.meshes:
			mi.material_overlay = f.overlay if tint.a > 0.0 else null
	# la punta del bastone brilla
	if hero.weapon != null:
		var casting: bool = hero.move != "" and MOVES[hero.move].has("cast")
		view.glow(hero.x + hero.face * 0.7, hero.h + 1.4, 1.1 if casting else 0.0, Color(0.6, 0.4, 1.0, 0.5), 0.05, 0.0, 0.5)


func _limb_end(f: Fighter, which: String) -> Vector3:
	match which:
		"punta":
			if f.weapon != null:
				return f.weapon.global_transform * f.tip
		"mano2":
			var arm: Node3D = f.parts["Braccio_sx"]
			return arm.global_transform * Vector3(-0.2, -0.4, 0.14)
		"piede":
			if f.parts.has("Gamba_dx"):
				return (f.parts["Gamba_dx"] as Node3D).global_transform * Vector3(0.0, -0.55, 0.06)
			return (f.parts["Piede_dx"] as Node3D).global_position
	var hand: Node3D = f.parts["Braccio_dx"]
	return hand.global_transform * Vector3(0.2, -0.4, 0.14)


# ------------------------------------------------------------------ le pose
func _key_pose(m: Dictionary, time: float) -> PackedFloat32Array:
	var k: Array = m["k"]
	if time <= float(k[0][0]):
		return poses[k[0][1]]
	for i in range(1, k.size()):
		if time <= float(k[i][0]):
			var u := (time - float(k[i - 1][0])) / (float(k[i][0]) - float(k[i - 1][0]))
			u = 1.0 - pow(1.0 - u, 3.0)
			var a: PackedFloat32Array = poses[k[i - 1][1]]
			var b: PackedFloat32Array = poses[k[i][1]]
			var out := a.duplicate()
			for n in PLEN:
				out[n] = lerpf(a[n], b[n], u)
			return out
	return poses[k[k.size() - 1][1]]


## quanto un punto del corpo segue la schiena: niente sotto la vita, tutto dalle spalle in su, a curva in mezzo
func _follow(f: Fighter, y: float) -> float:
	return smoothstep(f.waist - 0.14, f.waist + 0.3, y)


func _turned(f: Fighter, v: Vector3, angle: float) -> Vector3:
	var pivot := Vector3(0, f.waist, 0)
	return pivot + (v - pivot).rotated(Vector3.RIGHT, angle * _follow(f, v.y))


func _bend(f: Fighter, angle: float) -> void:
	if absf(angle - f.bent) < 0.012:
		return
	f.bent = angle
	for piece: Dictionary in f.torso:
		var base: Array = piece["arrays"]
		var out := base.duplicate()
		var xf: Transform3D = piece["xf"]
		var back := xf.affine_inverse()
		var verts: PackedVector3Array = (base[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
		var normals: Variant = base[Mesh.ARRAY_NORMAL]
		var turned: PackedVector3Array = PackedVector3Array() if normals == null else (normals as PackedVector3Array).duplicate()
		for i in verts.size():
			var at := xf * verts[i]
			if not turned.is_empty():
				turned[i] = turned[i].rotated(Vector3.RIGHT, angle * _follow(f, at.y))
			verts[i] = back * _turned(f, at, angle)
		out[Mesh.ARRAY_VERTEX] = verts
		if not turned.is_empty():
			out[Mesh.ARRAY_NORMAL] = turned
		var mesh: ArrayMesh = piece["mesh"]
		mesh.clear_surfaces()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)


## la posa: quella chiave della mossa, o quella dello stato, raggiunta in fretta
func _pose(f: Fighter, dt: float) -> void:
	var d := dt * (0.5 if f.slow > 0.0 else 1.0)
	var want: PackedFloat32Array
	var walking := f.h <= 0.0 and absf(f.vx) > 0.5 and f.move == "" and f.stun <= 0.0 and f.down <= 0.0
	if f.down > 0.0:
		want = poses["vola" if f.h > 0.0 else "terra"]
	elif f.stun > 0.0:
		want = poses[f.react]
	elif f.move != "":
		want = _key_pose(MOVES[f.move], f.t)
	elif (state == "ko" and t > 1.2 and f.hp > 0.0) or (f == rival and (state == "intro" and round_n == 1 and t > 0.4 or state == "" and play.x < center - 11.0)):
		want = poses["alza"]
	elif f.h > 0.0:
		want = poses["salto"]
	elif f.block:
		want = poses["parata"]
	elif f.low:
		want = poses["basso"]
	else:
		want = poses["guardia"]
	var k := minf(1.0, d * (45.0 if f.move != "" else 20.0))
	if f.frozen <= 0.0:
		for i in PLEN:
			f.pose[i] = lerpf(f.pose[i], want[i], k)
	var step_s := sin(f.walk) if walking else 0.0
	var breathe := sin(clock * 4.6 + (0.0 if f == hero else 2.0)) if f.move == "" and f.down <= 0.0 and f.frozen <= 0.0 else 0.0
	var back_a := f.pose[SCHIENA] + breathe * 0.045 + absf(step_s) * 0.09
	_bend(f, back_a)
	for i in PARTS.size():
		var part: String = PARTS[i]
		if not f.parts.has(part):
			continue
		var n: Node3D = f.parts[part]
		var rest: Array = f.rest[part]
		var rot: Vector3 = (rest[1] as Vector3) + Vector3(f.pose[i * 6], f.pose[i * 6 + 1], f.pose[i * 6 + 2])
		var at: Vector3 = (rest[0] as Vector3) + Vector3(f.pose[i * 6 + 3], f.pose[i * 6 + 4], f.pose[i * 6 + 5])
		var side := 1.0 if part.ends_with("_sx") else -1.0
		if part.begins_with("Gamba"):
			rot.x += step_s * side * 0.65
		elif part.begins_with("Piede"):
			at.z += step_s * side * 0.26
			at.y += maxf(0.0, step_s * side) * 0.12
		# testa e mantello seguono un poco in ritardo
		if part == "Mantello":
			f.cape = f.cape.lerp(rot + Vector3(clampf(absf(f.vx) * 0.09 + absf(f.vh) * 0.045, 0.0, 0.9) + sin(clock * 11.0) * 0.04, 0, 0), minf(1.0, d * 11.0))
			rot = f.cape
		elif part == "Testa":
			f.head = f.head.lerp(rot, minf(1.0, d * 14.0))
			rot = f.head
		# chi sta sul busto (testa, braccia, mantello) lo segue nella piega
		if part.begins_with("Braccio") or part in ["Testa", "Mantello"]:
			rot.x += back_a * _follow(f, at.y) * (0.45 if part == "Testa" else 1.0)
			at = _turned(f, at, back_a)
		n.rotation = rot
		n.position = at
		if f.limbs.has(part):
			var leg: MeshInstance3D = f.limbs[part]
			var hip := Vector3((rest[0] as Vector3).x * 0.6, 0.38, 0.0)
			var run := hip - at
			leg.visible = at.y > (rest[0] as Vector3).y + 0.09 and run.length() > 0.05
			if leg.visible:
				var y := run.normalized()
				var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
				leg.transform = Transform3D(Basis(x, y * run.length(), x.cross(y)), (hip + at) * 0.5)
	f.fig.rotation.x = f.pose[PIEGA]
	f.fig.position.y = f.pose[GIU]
	f.spin = f.spin + d * 24.0 if f.move == "ciclone" and f.t > 0.4 and f.t < 1.35 else 0.0
	f.node.position = play.node_pos(f.x, f.h)
	var way := play.road.heading(f.x * Game.TS) * f.face
	var look := (way + toward() * 0.4).normalized()
	var size := Vector3.ONE * W3DSkin.DISEGNO_SCALA
	var lift := 0.0
	if (state == "finale" or state == "acclama") and f == rival:
		# sconfitta, resta distesa e affonda piano nell'acqua della palude: non torna piu' (niente vapore)
		var u := 1.0 if state == "acclama" else clampf((t - 1.6) / 2.6, 0.0, 1.0)
		lift = -u * 1.1
		f.node.visible = u < 0.99
	else:
		f.node.visible = f.gone <= 0.0
	f.node.basis = Basis(Vector3.UP, atan2(-look.x, -look.y) + f.spin) * Basis.from_scale(size)
	f.node.position.y += lift


func _victory() -> void:
	play.main.persist["duello_pioggia"] = true
	play.main.snd("level")
	var at := hero.x
	_clear_things()
	_close_fight()
	hero.node.visible = false
	rival.node.visible = false
	state = "done"
	play.checkpoint = at
	play.x = at
	play.h = 0.0
	play.vx = 0.0
	play.vh = 0.0
	play.grounded = true


## vinta la Pioggia, i discepoli con le torce si inginocchiano e lo acclamano; lui non ne vuole sapere. Si guarda
## nell'inquadratura del duello, con le battute in basso: [secondi, chi, cosa]
const ACCLAMA := [[0.8, "I DISCEPOLI", "LA PIOGGIA SI E' INCHINATA! E' LUI: IL PRESCELTO!"],
		[4.2, "KILGORE", "NON SONO IL PRESCELTO. CERCO UNA RUOTA."],
		[7.4, "I DISCEPOLI", "IL PRESCELTO CERCA UNA RUOTA! SIA LODATA LA RUOTA!"]]
const ACCLAMA_FINE := 11.0
var voci: CanvasLayer


func _acclaim_start() -> void:
	state = "acclama"
	t = 0.0
	_clear_things()
	_close_fight()
	play.main.hud.visible = false
	rival.node.visible = false
	voci = CanvasLayer.new()
	voci.layer = 60
	var l := Label.new()
	l.name = "Battuta"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Game.font())
	l.add_theme_font_size_override("font_size", int(play.main.get_viewport().get_visible_rect().size.y / 30.0))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", Color(0.95, 0.92, 0.84))
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04))
	l.add_theme_constant_override("outline_size", 8)
	l.anchor_right = 1.0
	l.anchor_top = 0.84
	l.anchor_bottom = 0.98
	voci.add_child(l)
	play.main.add_child(voci)


func _acclaim_step(dt: float) -> void:
	var l := voci.get_node("Battuta") as Label
	var testo := ""
	for r: Array in ACCLAMA:
		if t >= r[0] and t < r[0] + 3.0:
			testo = "%s: %s" % [Loc.t(r[1]), Loc.t(r[2])]
			if t - dt < r[0]:
				play.main.snd("page")
	l.text = testo
	if t > ACCLAMA_FINE or (t > 1.5 and Input.is_action_just_pressed("ui_cancel")):
		_victory()


func _close_fight() -> void:
	if voci != null:
		voci.queue_free()
		voci = null
	if ui != null:
		ui.queue_free()
		ui = null
	if play.main.hud != null:
		play.main.hud.visible = true


func shutdown() -> void:
	if view == null:
		return
	_clear_things()
	_close_fight()
	for f: Fighter in [hero, rival]:
		if f.node != null:
			play._free(f.node)
			f.node = null
	view.close()
	view = null
