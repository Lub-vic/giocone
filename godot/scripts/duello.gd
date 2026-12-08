class_name Duello
extends RefCounted
## IL PICCHIADURO contro Pioggia, in fondo alla pista della ruota (mockup tools/mockup_picchiaduro.html): di lato, due
## barre di energia, al meglio dei tre. Pugno, calcio, spazzata, colpo in volo, parata; lei chiama la pioggia di lame,
## Kilgore ha il Cronotone a barra piena (esce una cosa a caso). Le pose delle due figure stanno in data/duello.json.

const HALF := 5.6                   # celle: mezza larghezza del ring
const JUMP := 9.4
const GRAVITY := 24.0
const FOE := "furia_pioggia"
## carica, colpo e ritorno in secondi; portata e altezza in celle
const MOVES := {
	"pugno": {"wind": 0.08, "hit": 0.07, "back": 0.14, "dmg": 6.0, "reach": 1.5, "high": 1.55, "push": 1.4},
	"calcio": {"wind": 0.17, "hit": 0.09, "back": 0.26, "dmg": 11.0, "reach": 1.65, "high": 1.1, "push": 2.7},
	"spazzata": {"wind": 0.13, "hit": 0.08, "back": 0.22, "dmg": 8.0, "reach": 1.6, "high": 0.3, "push": 1.3},
	"volo": {"wind": 0.08, "hit": 0.3, "back": 0.05, "dmg": 10.0, "reach": 1.5, "high": 0.75, "push": 2.5},
	"lame": {"wind": 0.55, "hit": 0.1, "back": 0.55, "dmg": 0.0, "reach": 0.0, "high": 0.0, "push": 0.0},
	"crono": {"wind": 0.35, "hit": 0.1, "back": 0.3, "dmg": 0.0, "reach": 0.0, "high": 0.0, "push": 0.0},
}

var play: SidePlay
var center := 0.0
var state := ""                     # "", "intro", "fight", "ko", "done"
var t := 0.0
var round_n := 1
var hero := {}
var rival := {}
var blades: Array = []
var tv: Node3D = null
var tv_at := Vector2.ZERO
var tv_v := 0.0
var freeze := 0.0
var shout := ""
var shout_t := 0.0
var poses := {}
var ui: CanvasLayer = null
var ai := {}


func setup(p: SidePlay) -> void:
	play = p
	center = p.length - 13.0
	var txt := FileAccess.get_file_as_string("res://data/duello.json")
	poses = JSON.parse_string(txt)
	# nessun incontro addosso al ring: l'avversaria di fine pista e' lei
	p.meetings = p.meetings.filter(func(m): return float(m["x"]) < center - 14.0)


func start_x() -> float:
	return center - 4.0


func active() -> bool:
	return state != "" and state != "done"


func _begin() -> void:
	state = "intro"
	round_n = 1
	for b: Dictionary in play.blocks.duplicate():
		if absf((float(b["a"]) + float(b["b"])) * 0.5 - center) < HALF + 3.0:
			play._free(b["node"])
			play.blocks.erase(b)
	for u: Dictionary in play.urns.duplicate():
		if absf(float(u["x"]) - center) < HALF + 3.0:
			play._free(u["node"])
			play.urns.erase(u)
	play._clear_enemies()
	hero = _fighter(_hero_scene(), "KILGORE")
	rival = _fighter(FOE, "PIOGGIA")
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
	play.road.cam_ready = false
	_new_round()


func _hero_scene() -> String:
	return str(Disegni.CLASSI.get(str(play.main.player.cls), "eroe"))


func _fighter(scene: String, nm: String) -> Dictionary:
	var holder: Node3D = play._mesh_node(W3DBuilder.new())
	var fig: Node3D = play.sk.disegno_figura(scene)
	var ap := fig.find_child("Mosse", true, false) as AnimationPlayer
	if ap != null:
		ap.autoplay = ""
		ap.stop()
	for w in fig.find_children("Arma_*", "Node3D", true, false):
		(w as Node3D).visible = false
	holder.add_child(fig)
	var parts := {}
	var rest := {}
	for part: String in ["Corpo", "Testa", "Braccio_sx", "Braccio_dx", "Gamba_sx", "Gamba_dx", "Piede_sx", "Piede_dx"]:
		var n := fig.find_child(part, true, false) as Node3D
		if n != null:
			parts[part] = n
			rest[part] = [n.position, n.rotation]
	# lo snodo della schiena: il busto e' un pezzo unico, si piega deformandolo attorno alla vita
	var body := parts["Corpo"] as Node3D
	var legs := parts.has("Gamba_dx")
	var waist := 0.06 if legs else 0.4        # nello spazio di Corpo
	var torso: Array = []
	for c in body.get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			var arrays: Array = mi.mesh.surface_get_arrays(0)
			var own := ArrayMesh.new()
			own.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			if mi.material_override == null:
				mi.material_override = mi.mesh.surface_get_material(0)
			mi.mesh = own
			torso.append({"mi": mi, "arrays": arrays, "mesh": own, "xf": mi.transform})
	var cloak := fig.find_child("Mantello", true, false) as Node3D
	if cloak != null:
		parts["Mantello"] = cloak
		rest["Mantello"] = [cloak.position, cloak.rotation]
	# chi porta la veste non ha gambe: quando il piede si alza ne spunta una da sotto
	var limbs := {}
	if not legs and not torso.is_empty():
		for foot: String in ["Piede_dx", "Piede_sx"]:
			if not parts.has(foot):
				continue
			var tube := CylinderMesh.new()
			tube.height = 1.0
			tube.top_radius = 0.085
			tube.bottom_radius = 0.055
			tube.radial_segments = 5
			tube.rings = 1
			var mi := MeshInstance3D.new()
			mi.mesh = tube
			mi.material_override = (torso[0]["mi"] as MeshInstance3D).material_override
			mi.visible = false
			(parts[foot] as Node3D).get_parent().add_child(mi)
			limbs[foot] = mi
	return {"name": nm, "node": holder, "limbs": limbs, "fig": fig, "parts": parts, "rest": rest, "wins": 0, "power": 0.0,
			"torso": torso, "waist": waist, "spring": {}, "bent": 99.0}


## una molla: arriva decisa, va un poco oltre e si assesta. "soft" per cio' che segue in ritardo (testa, mantello)
func _spring(f: Dictionary, key: String, want: Variant, dt: float, stiff := 300.0, damp := 24.0) -> Variant:
	var all: Dictionary = f["spring"]
	if not all.has(key):
		all[key] = [want, want * 0.0]
	var v: Array = all[key]
	for i in 2:
		v[1] += ((want - v[0]) * stiff - v[1] * damp) * (dt * 0.5)
		v[0] += v[1] * (dt * 0.5)
	return v[0]


## quanto un punto del corpo segue la schiena: niente sotto la vita, tutto dalle spalle in su, a curva in mezzo
func _follow(f: Dictionary, y: float) -> float:
	var w: float = f["waist"]
	return smoothstep(w - 0.14, w + 0.3, y)


func _turned(f: Dictionary, v: Vector3, angle: float) -> Vector3:
	var w: float = f["waist"]
	return Vector3(0, w, 0) + (v - Vector3(0, w, 0)).rotated(Vector3.RIGHT, angle * _follow(f, v.y))


func _bend(f: Dictionary, angle: float) -> void:
	if absf(angle - float(f["bent"])) < 0.004:
		return
	f["bent"] = angle
	for t: Dictionary in f["torso"]:
		var base: Array = t["arrays"]
		var out := base.duplicate()
		var xf: Transform3D = t["xf"]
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
		var mesh: ArrayMesh = t["mesh"]
		mesh.clear_surfaces()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)


func _new_round() -> void:
	for f: Dictionary in [hero, rival]:
		f.merge({"x": center + (-2.8 if f == hero else 2.8), "h": 0.0, "vx": 0.0, "vh": 0.0, "face": 1.0 if f == hero else -1.0,
				"hp": 100.0, "shown": 100.0, "move": "", "t": 0.0, "used": false, "stun": 0.0, "down": 0.0, "block": false,
				"low": false, "walk": 0.0, "slow": 0.0}, true)
	for b: Dictionary in blades:
		play._free(b["node"])
	blades.clear()
	_drop_tv()
	ai = {"t": 0.0, "go": 0.0, "block": 0.0, "blades": 4.0}
	state = "intro"
	t = 0.0
	freeze = 0.0
	_say("ROUND %d" % round_n, 1.3)


func _say(text: String, time := 1.2) -> void:
	shout = text
	shout_t = time


func _start_move(f: Dictionary, m: String) -> void:
	if f["move"] != "" or float(f["stun"]) > 0.0 or float(f["down"]) > 0.0:
		return
	f["move"] = m
	f["t"] = 0.0
	f["used"] = false
	if m == "lame":
		_say("PIOGGIA DI LAME", 0.9)
		play.main.snd("roar")
	elif m != "crono":
		play.main.snd("swing")


func _hurt(who: Dictionary, dmg: float, push: float, from: float, from_above := false) -> void:
	if state != "fight" or float(who["down"]) > 0.0:
		return
	var way := signf(float(who["x"]) - from)
	if way == 0.0:
		way = 1.0
	var other: Dictionary = rival if who == hero else hero
	if who["block"] and (from_above or float(who["face"]) == -way):
		who["hp"] = float(who["hp"]) - dmg * (0.4 if from_above else 0.12)
		who["vx"] = way * push * 0.6
		freeze = 0.04
		play.burst(float(who["x"]) - way * 0.4, 1.35, Color(0.8, 0.85, 0.95, 0.3), 5, 0.4, 0.07)
		play.main.snd("hit")
	else:
		who["hp"] = float(who["hp"]) - dmg
		who["stun"] = 0.25
		who["move"] = ""
		who["vx"] = way * push
		freeze = 0.07
		play.shake = 0.3 if from_above else 0.55
		play.burst(who["x"], 1.35, Color(1.0, 0.8, 0.45, 0.2), 10, 0.6, 0.09)
		play.main.snd("hit")
		if push > 2.4 and dmg >= 11.0:
			who["vh"] = 4.0
			who["h"] = maxf(float(who["h"]), 0.02)
			who["down"] = 0.9
		who["power"] = minf(100.0, float(who["power"]) + dmg * 1.1)
	other["power"] = minf(100.0, float(other["power"]) + dmg * 1.6)
	if float(who["hp"]) <= 0.0:
		who["hp"] = 0.0
		who["down"] = 99.0
		who["vh"] = 5.5
		who["h"] = maxf(float(who["h"]), 0.02)
		who["vx"] = way * 3.6
		freeze = 0.25
		play.shake = 0.9
		other["wins"] = int(other["wins"]) + 1
		state = "ko"
		t = 0.0
		_say("K.O.", 2.2)
		play.main.snd("death")


# ------------------------------------------------------------------ il Cronotone: esce una cosa a caso
func _chrono() -> void:
	play.main.snd("level")
	match play.rng.randi() % 3:
		0:
			var o := W3DBuilder.new()
			o.box(Transform3D.IDENTITY, Vector3(1.2, 0.9, 0.8), Color(0.28, 0.18, 0.11), 0.1, 8)
			o.box(Transform3D(Basis.IDENTITY, Vector3(-0.16, 0.0, 0.42)), Vector3(0.74, 0.66, 0.05), Color(0.65, 0.85, 0.9, 0.15), 0.05, 8)
			for k in 2:
				o.box(Transform3D(Basis.IDENTITY, Vector3(0.42, 0.18 - k * 0.3, 0.42)), Vector3(0.16, 0.16, 0.08), Color(0.7, 0.62, 0.45), 0.05, 8)
			tv = play._mesh_node(o)
			tv_at = Vector2(float(rival["x"]), 6.5)
			tv_v = -2.0
			_say("TELEVISORE A TUBO")
		1:
			rival["slow"] = 5.0
			_say("VIDEOCASSETTA AL RALLENTATORE")
		_:
			hero["hp"] = minf(100.0, float(hero["hp"]) + 25.0)
			play.burst(hero["x"], 1.3, Color(0.4, 1.0, 0.6, 0.2), 20, 0.5, 0.09)
			_say("BIBITA IN LATTINA")


func _drop_tv() -> void:
	if tv != null:
		play._free(tv)
		tv = null


# ------------------------------------------------------------------ comandi e avversaria
func _drive_hero(inp: Dictionary) -> void:
	var f := hero
	f["block"] = false
	f["low"] = false
	if float(f["stun"]) > 0.0 or float(f["down"]) > 0.0 or f["move"] != "":
		return
	var ground := float(f["h"]) <= 0.0
	var dir: float = inp["dir"]
	if ground:
		f["low"] = float(inp["down"]) > 0.45
		f["block"] = inp["block"]
		f["vx"] = 0.0 if f["low"] or f["block"] else dir * (3.5 if signf(dir) == float(f["face"]) else 2.8)
		if inp["jump"] and not f["block"]:
			f["vh"] = JUMP
			f["h"] = 0.02
			f["vx"] = dir * 3.5
			play.main.snd("roll")
	if inp["chrono"] and float(f["power"]) >= 100.0:
		f["power"] = 0.0
		f["vx"] = 0.0
		_start_move(f, "crono")
	elif inp["punch"]:
		_start_move(f, "volo" if float(f["h"]) > 0.0 else "pugno")
	elif inp["kick"]:
		_start_move(f, "volo" if float(f["h"]) > 0.0 else ("spazzata" if f["low"] else "calcio"))


## si avvicina, picchia, a volte para, da lontano chiama la pioggia; se sta perdendo e' piu' cattiva
func _drive_rival(dt: float) -> void:
	var f := rival
	var rng := play.rng
	var d := absf(float(hero["x"]) - float(f["x"]))
	f["block"] = false
	f["low"] = false
	ai["blades"] = float(ai["blades"]) - dt
	if float(f["stun"]) > 0.0 or float(f["down"]) > 0.0 or f["move"] != "":
		return
	ai["t"] = float(ai["t"]) - dt
	ai["block"] = float(ai["block"]) - dt
	var mean := 1.4 if int(f["wins"]) < int(hero["wins"]) else 1.0
	if hero["move"] != "" and float(hero["t"]) < 0.1 and d < 2.2 and float(ai["block"]) <= 0.0 and rng.randf() < 0.09 * mean:
		ai["block"] = 0.35
	if float(ai["block"]) > 0.0 and float(f["h"]) <= 0.0:
		f["block"] = true
		f["vx"] = 0.0
		return
	if float(ai["t"]) <= 0.0:
		ai["t"] = rng.randf_range(0.16, 0.46) / mean
		if d > 4.0 and float(ai["blades"]) <= 0.0:
			ai["blades"] = rng.randf_range(5.0, 8.0)
			f["vx"] = 0.0
			_start_move(f, "lame")
			return
		if d < 1.75:
			var r := rng.randf()
			if r < 0.34:
				_start_move(f, "pugno")
			elif r < 0.56:
				_start_move(f, "calcio")
			elif r < 0.7:
				_start_move(f, "spazzata")
			else:
				ai["go"] = -1.0 if r < 0.85 else 0.0
		else:
			ai["go"] = 1.0 if rng.randf() < 0.78 else 0.0
			if d < 3.6 and rng.randf() < 0.14 and float(f["h"]) <= 0.0:
				f["vh"] = 9.0
				f["h"] = 0.02
				f["vx"] = float(f["face"]) * 4.0
				return
	if float(f["h"]) > 0.0:
		if d < 2.1 and float(f["vh"]) > -2.0:
			_start_move(f, "volo")
	elif f["move"] == "":
		f["vx"] = float(ai["go"]) * float(f["face"]) * 2.5


func _move_fighter(f: Dictionary, other: Dictionary, dt: float) -> void:
	var d := dt * (0.45 if float(f["slow"]) > 0.0 else 1.0)
	f["slow"] = maxf(0.0, float(f["slow"]) - dt)
	f["stun"] = maxf(0.0, float(f["stun"]) - d)
	if float(f["down"]) > 0.0 and float(f["down"]) < 90.0 and float(f["h"]) <= 0.0:
		f["down"] = maxf(0.0, float(f["down"]) - d)
	if float(f["h"]) > 0.0:
		f["vh"] = float(f["vh"]) - GRAVITY * d
	f["x"] = clampf(float(f["x"]) + float(f["vx"]) * d, center - HALF, center + HALF)
	f["h"] = float(f["h"]) + float(f["vh"]) * d
	if float(f["h"]) <= 0.0:
		if float(f["vh"]) < -3.0 and float(f["down"]) > 0.0:
			play.burst(f["x"], 0.1, Color(0.25, 0.3, 0.2), 12, 0.6, 0.12)
		f["h"] = 0.0
		f["vh"] = 0.0
		if f["move"] == "volo":
			f["move"] = ""
		if float(f["stun"]) > 0.0 or float(f["down"]) > 0.0 or f["move"] != "":
			f["vx"] = float(f["vx"]) * pow(0.0005, d)
	if f["move"] == "" and float(f["stun"]) <= 0.0 and float(f["down"]) <= 0.0 and float(f["h"]) <= 0.0:
		f["face"] = 1.0 if float(other["x"]) >= float(f["x"]) else -1.0
	f["walk"] = float(f["walk"]) + absf(float(f["vx"])) * d * 3.3
	if f["move"] == "":
		return
	var m: Dictionary = MOVES[f["move"]]
	f["t"] = float(f["t"]) + d
	if float(f["t"]) >= float(m["wind"]) and not f["used"]:
		if f["move"] == "lame":
			f["used"] = true
			_rain(float(other["x"]))
		elif f["move"] == "crono":
			f["used"] = true
			_chrono()
		elif float(f["t"]) <= float(m["wind"]) + float(m["hit"]):
			var ahead := (float(other["x"]) - float(f["x"])) * float(f["face"])
			var up := float(f["h"]) + float(m["high"])
			var top := float(other["h"]) + (1.2 if other["low"] else 2.05)
			if ahead > -0.2 and ahead < float(m["reach"]) and up < top and up > float(other["h"]) - 0.05:
				f["used"] = true
				_hurt(other, m["dmg"], m["push"], f["x"])
	if f["move"] != "" and float(f["t"]) >= float(m["wind"]) + float(m["hit"]) + float(m["back"]):
		f["move"] = ""


func _rain(at: float) -> void:
	for i in 7:
		var o := W3DBuilder.new()
		o.box(Transform3D.IDENTITY, Vector3(0.1, 0.62, 0.05), Color(0.8, 0.9, 1.0, 0.25), 0.05, 8)
		o.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.4, 0)), Vector3(0.16, 0.14, 0.09), Color(0.3, 0.2, 0.12), 0.05, 8)
		var x := at + (i - 3) * 1.0 + play.rng.randf_range(-0.15, 0.15)
		blades.append({"x": x, "h": play.rng.randf_range(6.0, 9.4), "node": play._mesh_node(o)})


# ------------------------------------------------------------------ il passo
func step(dt: float, inp: Dictionary) -> void:
	if state == "":
		if not play.quiet and play.x >= start_x():
			_begin()
		return
	if state == "done":
		return
	t += dt
	shout_t -= dt
	for f: Dictionary in [hero, rival]:
		f["shown"] = lerpf(float(f["shown"]), float(f["hp"]), minf(1.0, dt * 4.0))
	if freeze > 0.0:
		freeze -= dt
		return
	if state == "intro" and t >= 1.3:
		state = "fight"
		_say("COMBATTI!", 0.8)
		play.main.snd("bonfire")
	if state == "fight":
		_drive_hero(inp)
		_drive_rival(dt * (0.45 if float(rival["slow"]) > 0.0 else 1.0))
	_move_fighter(hero, rival, dt)
	_move_fighter(rival, hero, dt)
	# i due non si attraversano
	var gap := float(rival["x"]) - float(hero["x"])
	if absf(gap) < 1.15 and absf(float(hero["h"]) - float(rival["h"])) < 1.2 and float(hero["down"]) <= 0.0 and float(rival["down"]) <= 0.0:
		var s := (1.15 - absf(gap)) * 0.5 * (1.0 if gap >= 0.0 else -1.0)
		hero["x"] = float(hero["x"]) - s
		rival["x"] = float(rival["x"]) + s
	for i in range(blades.size() - 1, -1, -1):
		var b: Dictionary = blades[i]
		b["h"] = float(b["h"]) - 8.0 * dt
		(b["node"] as Node3D).position = play.node_pos(b["x"], b["h"])
		var struck := absf(float(b["x"]) - float(hero["x"])) < 0.4 and float(b["h"]) < float(hero["h"]) + (1.3 if hero["low"] else 2.1) and float(b["h"]) > float(hero["h"])
		if struck:
			_hurt(hero, 7.0, 0.6, float(hero["x"]) + float(hero["face"]), true)
		if struck or float(b["h"]) < 0.1:
			play.burst(b["x"], maxf(0.1, float(b["h"])), Color(0.6, 0.75, 0.9), 4, 0.35, 0.07)
			play._free(b["node"])
			blades.remove_at(i)
	if tv != null:
		tv_v -= GRAVITY * dt
		tv_at.y += tv_v * dt
		tv.position = play.node_pos(tv_at.x, tv_at.y)
		tv.basis = play._along(tv_at.x)
		var on_rival := absf(tv_at.x - float(rival["x"])) < 0.8 and tv_at.y < float(rival["h"]) + 2.1
		if on_rival or tv_at.y < 0.45:
			if on_rival:
				rival["block"] = false
				_hurt(rival, 22.0, 3.0, hero["x"])
			play.burst(tv_at.x, tv_at.y, Color(0.6, 0.9, 1.0, 0.2), 28, 1.0, 0.12)
			play.main.snd("slam")
			_drop_tv()
	if state == "ko" and t > 3.0:
		if int(hero["wins"]) >= 2:
			_victory()
			return
		if int(rival["wins"]) >= 2:
			# si ricomincia la sfida da capo
			hero["wins"] = 0
			rival["wins"] = 0
			hero["power"] = 0.0
			rival["power"] = 0.0
			round_n = 0
		round_n += 1
		_new_round()
	_pose(hero, dt)
	_pose(rival, dt)
	# l'eroe "vero" segue il lottatore: la camera guarda la via in mezzo ai due
	play.x = hero["x"]
	play.h = 0.0
	var p: Player = play.main.player
	play.road.s = (float(hero["x"]) + float(rival["x"])) * 0.5 * Game.TS
	p.position = play.road.point(float(hero["x"]) * Game.TS)
	p.spr.visible = false


# ------------------------------------------------------------------ le pose (data/duello.json)
func _pose_name(f: Dictionary) -> String:
	if float(f["down"]) > 0.0:
		return "colpito" if float(f["h"]) > 0.0 else "terra"
	if float(f["stun"]) > 0.0:
		return "colpito"
	if f["move"] != "":
		var m: Dictionary = MOVES[f["move"]]
		if float(f["t"]) > float(m["wind"]) + float(m["hit"]) + float(m["back"]) * 0.55:
			return "guardia"
		var pair: Array = {"pugno": ["pugno_carica", "pugno"], "calcio": ["calcio_carica", "calcio"], "spazzata": ["spazzata_carica", "spazzata"],
				"volo": ["salto", "volo"], "lame": ["alza", "scaglia"], "crono": ["alza", "alza"]}[f["move"]]
		return pair[0] if float(f["t"]) < float(m["wind"]) else pair[1]
	if state == "ko" and t > 1.4:
		return "alza"
	if float(f["h"]) > 0.0:
		return "salto"
	if f["block"]:
		return "parata"
	if f["low"]:
		return "basso"
	return "guardia"


## ogni posa dice di quanto ruotare (gradi) o spostare i pezzi rispetto a come sta in piedi; "figura" ruota e abbassa
## tutto il corpo. Gambe per chi le ha (le Furie), piedi per chi porta la veste (Kilgore)
func _pose(f: Dictionary, dt: float) -> void:
	dt = minf(dt, 0.033) * (0.45 if float(f["slow"]) > 0.0 else 1.0)
	var pose: Dictionary = poses[_pose_name(f)]
	var parts: Dictionary = f["parts"]
	var walking: bool = float(f["h"]) <= 0.0 and absf(float(f["vx"])) > 0.2 and f["move"] == ""
	var step_s := sin(float(f["walk"])) if walking else 0.0
	# la schiena: la posa, piu' il respiro da fermo e il dondolio del passo
	var want_back := deg_to_rad(float(pose.get("schiena", 0.0)))
	if f["move"] == "" and float(f["down"]) <= 0.0:
		want_back += sin(play.clock * 4.2 + (0.0 if f == hero else 2.0)) * 0.045 + absf(step_s) * 0.09
	var back_a: float = _spring(f, "schiena", want_back, dt, 260.0, 20.0)
	_bend(f, back_a)
	for part: String in parts:
		if part == "Corpo":
			continue
		var n: Node3D = parts[part]
		var rest: Array = f["rest"][part]
		var spec: Dictionary = pose.get(part, {})
		var r: Array = spec.get("r", [0, 0, 0])
		var o: Array = spec.get("p", [0, 0, 0])
		var rot: Vector3 = (rest[1] as Vector3) + Vector3(deg_to_rad(r[0]), deg_to_rad(r[1]), deg_to_rad(r[2]))
		var at: Vector3 = (rest[0] as Vector3) + Vector3(o[0], o[1], o[2])
		var side := 1.0 if part.ends_with("_sx") else -1.0
		if part.begins_with("Gamba"):
			rot.x += step_s * side * 0.55
		elif part.begins_with("Piede"):
			at.z += step_s * side * 0.22
			at.y += maxf(0.0, step_s * side) * 0.1
		var loose := part in ["Testa", "Mantello"]
		if part == "Mantello":      # si gonfia correndo e cadendo
			rot.x += clampf(absf(float(f["vx"])) * 0.1 + absf(float(f["vh"])) * 0.05, 0.0, 0.7)
		rot = _spring(f, part + "r", rot, dt, 130.0 if loose else 300.0, 12.0 if loose else 24.0)
		at = _spring(f, part + "p", at, dt)
		# chi sta sul busto (testa, braccia, mantello) lo segue nella piega
		if part.begins_with("Braccio") or loose:
			var follow := _follow(f, at.y)
			rot.x += back_a * follow * (0.45 if part == "Testa" else 1.0)
			at = _turned(f, at, back_a)
		n.rotation = rot
		n.position = at
		var limbs: Dictionary = f["limbs"]
		if limbs.has(part):
			var leg: MeshInstance3D = limbs[part]
			var hip := Vector3((rest[0] as Vector3).x * 0.6, 0.38, 0.0)
			var run := hip - at
			leg.visible = at.y > (rest[0] as Vector3).y + 0.09 and run.length() > 0.05
			if leg.visible:
				var y := run.normalized()
				var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
				leg.transform = Transform3D(Basis(x, y * run.length(), x.cross(y)), (hip + at) * 0.5)
	var fig: Node3D = f["fig"]
	var body: Dictionary = pose.get("figura", {})
	var down: bool = float(f["down"]) > 0.0
	fig.rotation.x = _spring(f, "piega", -deg_to_rad(float(body.get("piega", 0.0))), dt, 120.0 if down else 240.0, 18.0)
	fig.position.y = _spring(f, "giu", float(body.get("giu", 0.0)), dt)
	var holder: Node3D = f["node"]
	holder.position = play.node_pos(f["x"], f["h"])
	var way := play.road.heading(float(f["x"]) * Game.TS) * float(f["face"])
	var look := (way + play.road.toward() * 0.4).normalized()
	holder.basis = Basis(Vector3.UP, atan2(-look.x, -look.y)) * Basis.from_scale(Vector3.ONE * W3DSkin.DISEGNO_SCALA)


func _victory() -> void:
	play.main.persist["duello_pioggia"] = true
	play.burst(rival["x"], 1.0, Color(0.6, 0.75, 0.9, 0.2), 50, 1.4, 0.16)
	play.main.snd("level")
	var at: float = hero["x"]
	_close()
	state = "done"
	play.x = at
	play.h = 0.0
	play.vx = 0.0
	play.vh = 0.0
	play.grounded = true
	play.road.cam_ready = false


func _close() -> void:
	for f: Dictionary in [hero, rival]:
		if f.has("node"):
			play._free(f["node"])
	for b: Dictionary in blades:
		play._free(b["node"])
	blades.clear()
	_drop_tv()
	if ui != null:
		ui.queue_free()
		ui = null
	if play.main.hud != null:
		play.main.hud.visible = true


func shutdown() -> void:
	if active():
		_close()
