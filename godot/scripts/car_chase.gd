class_name CarChase
extends "res://scripts/car_trip.gd"
## L'INSEGUIMENTO (fine Atto II): il Carro d'Argento, travestito da carro corazzato, torna a Vespra mentre tutti cercano
## di fermarlo. Negromanti (sfere che inseguono: si schivano sterzando o si abbattono col laser), arcieri (dardi dritti
## verso dove il carro sta per essere), catapulte (il cerchio rosso a terra dice dove cade il masso) e quattro barricate
## da bruciare. Una barricata resiste al fuoco finche' resta in piedi uno dei suoi difensori, e non la si aggira.
## Nell'ultimo tratto arriva LAMPO: il carro tiene la strada da solo, chi gioca scarta di lato per uscire dai cerchi
## rossi e col laser lo colpisce quando si scopre. A Vespra non si entra finche' non e' caduto.
## Ogni colpo strappa un pezzo del travestimento; a Vespra cade l'ultimo e si vede che e' un'automobile.
## Se il carro si ferma si riparte dall'ultima barricata. Nemici veri (quelli del gioco) e si possono abbattere.

const HULL := 100.0
const PIECE_EVERY := 16.0       # danni (in tutto) fra un pezzo che cade e il successivo
const REPAIR := 40.0            # quanto si rimette in sesto abbattendo una barricata
const BLOCKS := [0.09, 0.2, 0.32, 0.44, 0.56]      # dove stanno le barricate, in frazione di percorso
const BLOCK_HP := 135.0
const BLOCK_BURN := 27.0        # al secondo di laser
const BLOCK_HALF := 4.4         # mezza larghezza
## i difensori di ogni barricata: [ruolo, celle lungo la strada, lato (1 o -1, alternato), celle di fianco, dalla barricata n.]
const GARRISON := [["arciere", 1.0, 1.0, 5.5, 0], ["arciere", 2.0, -1.0, 5.5, 0], ["mago", 5.0, 1.0, 4.0, 0], ["catapulta", 3.0, -1.0, 7.0, 1],
		["arciere", -3.0, 1.0, 6.5, 3], ["mago", 4.0, -1.0, 6.0, 2]]
const GUARD_REACH := 10.0       # mai piu' lontani di cosi' dalla barricata: il laser deve arrivarci stando fermi
const WALL := 24.0              # quanto si allarga ai lati lo sbarramento tenuto dai difensori
const STOP_BEFORE := 1.9        # il carro non va oltre questa distanza dalla linea di una barricata in piedi
const CATA_HP := 60.0
const CATA_BURN := 34.0
const SPAWN_AHEAD := 52.0       # celle di strada: a che distanza compaiono gli agguati
const SKIRMISH_EVERY := 42.0
## travestito il carro e' pesante: la velocita' massima cresce a ogni pezzo che perde
const HEAVY_TOP := 10.0
const HEAVY_TURBO := 25.0      # col turbo si puo' superare le 88 mph: per questo si sale piano (TURBO_RATE)
const LIGHTER := 0.5
## 88 MPH (Ritorno al futuro): oltre questa velocita' il carro sparisce lasciando due strisce di fuoco e riappare indietro nel tempo
## (all'ultima barricata) o, fra l'ultima barricata e Lampo, avanti nel tempo
const MPH_K := 4.4              # mph per cella al secondo: 88 mph = 20 celle al secondo
const MPH_LIMIT := 88.0
const MPH_SPARKS := 70.0        # da qui le ruote sprizzano scintille
const TURBO_RATE := 6.0         # celle al secondo^2 oltre la velocita' normale col turbo
const OVER_COAST := 12.0        # a turbo lasciato si rallenta piano: il tempo di rientrare sotto le 88
const JUMP_CHARGE := 0.45       # secondi sopra le 88 prima del salto
const JUMP_WAIT := 2.4          # secondi di fuoco sulla strada prima di riapparire
const JUMP_AHEAD := 32.0        # celle guadagnate col salto avanti

const ARROW := {"dmg": 4.0, "speed": 25.0, "life": 1.5, "range": 25.0, "wait": Vector2(2.2, 3.4)}
const BOLT := {"dmg": 7.0, "speed": 13.0, "turn": 1.7, "life": 3.2, "range": 24.0, "wait": Vector2(3.4, 4.8)}
const ROCK := {"dmg": 18.0, "radius": 2.8, "flight": 2.1, "near": 9.0, "range": 40.0, "wait": Vector2(3.8, 5.4)}
const TELL := 0.55              # preavviso prima del tiro
const HIT := 1.55               # quanto vicino deve passare un dardo o una sfera
## Lampo
const LAMPO_FROM := 0.66        # frazione di percorso dove piomba addosso
const LAMPO_SPEED := 8.0        # la guida assistita
const LAMPO_LANE := 3.6         # quanto si scarta di lato dal centro della strada
const LAMPO_SLIDE := 9.0        # celle al secondo di scarto
const LAMPO_HP := 200.0
const LAMPO_BURN := 14.0        # al secondo di laser, solo da scoperto
const LAMPO_HIDDEN := 6.5       # secondi fra una scoperta e la successiva
const LAMPO_OPEN := 3.2         # quanto resta scoperto
const LAMPO_HOLD := 40.0        # celle prima dell'arrivo: se e' ancora in volo il carro si ferma li'
const LAMPO_FIGURE := "res://scenes/personaggi/inquieti/furia_lampo.tscn"
const BOLT_STRIKE := {"dmg": 13.0, "radius": 2.1, "warn": 1.15, "every": 1.7}

var cum := PackedFloat32Array()      # strada percorsa fino a ogni punto
var length := 0.0
var hull := HULL
var taken := 0.0                # danni presi in tutto: dicono quanti pezzi sono caduti
var shield_t := 0.0
var progress := 0.0             # quanta strada si e' fatta (non torna indietro)
var plan: Array = []            # agguati ancora da far comparire: {d, tipo, ...}
var attackers: Array = []       # {e, role, post, wait, tell}
var catapults: Array = []       # {p, hp, node, arm, wait, swing}
var blocks: Array = []          # {d, p, way, hp, node, down}
var shots: Array = []           # {kind, p, v, y, left, node}
var strikes: Array = []         # {from, to, t, node, ring, mats}
var pieces := {}                # nome -> nodo
var falling: Array = []         # {node, v, spin, t}
var chevrons: Array = []
var checkpoint := {}
var reveal_t := -1.0            # arrivo: i pezzi cadono, poi la missione si chiude
var reveal_done := false
var stall_t := 0.0              # il carro e' fermo dopo l'ultimo colpo
var salto := ""                 # "" oppure "indietro"/"avanti": il carro e' sparito oltre le 88 mph
var jump_charge := 0.0
var spark_t := 0.0
var told_88 := false
var fire: Array = []            # le strisce di fuoco lasciate dal salto
var counts := {"dardi": 0, "sfere": 0, "massi": 0, "colpi": 0, "ripartenze": 0, "fulmini": 0, "scoperte": 0}

var lampo := ""                 # "" non ancora arrivato, "caccia", "scoperto", "caduto"
var lampo_hp := LAMPO_HP
var lampo_t := 0.0              # tempo nella fase in corso
var lampo_next := 0.0           # al prossimo fulmine
var lampo_p := Vector2.ZERO     # dove sta (a terra, in celle)
var lampo_y := 6.0              # quanto sta alto
var lampo_node: Node3D
var lampo_body: Node3D
var lampo_aura: Node3D
var aura_arcs: Array = []
var aura_t := 0.0
var lampo_goal := Vector2.ZERO     # dove sta fermo fra uno scatto e il successivo
var dash_cd := 0.0
var lampo_light: OmniLight3D
var lane := 0.0                 # scarto di lato dal centro della strada
var lightnings: Array = []      # {to, t, ring, fill, closing, flash}
var held_say := 0.0             # per non ripetere l'avviso dei difensori a ogni scintilla

## per le prove: il carro percorre da solo il tracciato e il laser segue il bersaglio scelto
var autopilot := false
var auto_fire := false
var auto_target := Vector2.ZERO
var gates_smashed := 0
var borrowed: Array = []         # cancelli sigillati dalla storia, sfondati solo per questa corsa: {p, cells}
var invincible := false


func setup(m, with_device: bool) -> void:
	super(m, with_device)
	intro = "VOGLIONO FERMARE IL CARRO: PORTALO A VESPRA"


func _ready() -> void:
	super()
	_measure()
	_plan_road()
	_build_chevrons()
	checkpoint = {"progress": 0.0, "pos": at, "heading": heading, "taken": 0.0}


func shutdown() -> void:
	super()
	_close_gates()
	# gli agguati spariscono con la missione, vivi o abbattuti
	for a in attackers:
		var e = a["e"]
		if is_instance_valid(e):
			main.enemies.erase(e)
			e.queue_free()
	attackers.clear()
	Campaign.foes.clear()


# ------------------------------------------------------------------ il percorso
func _measure() -> void:
	cum.clear()
	length = 0.0
	for i in route.size():
		if i > 0:
			length += (route[i] as Vector2).distance_to(route[i - 1])
		cum.append(length)


func point_at(d: float) -> Vector2:
	if route.size() < 2:
		return at
	var i := clampi(cum.bsearch(clampf(d, 0.0, length)) - 1, 0, route.size() - 2)
	var span := maxf(cum[i + 1] - cum[i], 0.001)
	return (route[i] as Vector2).lerp(route[i + 1], clampf((d - cum[i]) / span, 0.0, 1.0))


func way_at(d: float) -> Vector2:
	var v := point_at(d + 3.0) - point_at(d - 3.0)
	return v.normalized() if v.length() > 0.01 else Vector2.RIGHT


## il punto della strada piu' vicino, cercato solo poco indietro e avanti: due tratti vicini non si confondono
func waypoint() -> Vector2:
	if route.is_empty():
		return at
	var best := INF
	var from := maxi(0, here - 14)
	for i in range(from, mini(route.size(), here + 70)):
		var d: float = at.distance_squared_to(route[i])
		if d < best:
			best = d
			here = i
	if best < 144.0:
		var reached := cum[here]
		for b in blocks:      # oltre una barricata in piedi la strada non conta: aggirandola da lontano non si arriva
			if not bool(b["down"]):
				reached = minf(reached, float(b["d"]))
		progress = maxf(progress, reached)
	return route[mini(here + 14, route.size() - 1)]


## la missione si chiude solo dopo che l'ultimo pezzo e' caduto
func arrived() -> bool:
	return reveal_done


func _at_goal() -> bool:
	return not route.is_empty() and at.distance_to(route[route.size() - 1]) < ARRIVE and progress > length - 40.0


func _plan_road() -> void:
	plan.clear()
	var n := 0
	for k in BLOCKS.size():
		var d: float = length * float(BLOCKS[k])
		plan.append({"d": d, "tipo": "barricata", "k": k})
	var d2 := 34.0
	while d2 < length - 30.0:
		var clear := true
		for f: float in BLOCKS:
			if absf(d2 - length * f) < 22.0:
				clear = false
		if clear and d2 < length * LAMPO_FROM - 20.0:      # nel tratto di Lampo c'e' solo lui
			plan.append({"d": d2, "tipo": "agguato", "k": n})
			n += 1
		d2 += SKIRMISH_EVERY
	plan.sort_custom(func(a, b): return float(a["d"]) < float(b["d"]))


# ------------------------------------------------------------------ allestimento
func _build_models() -> void:
	super()
	for name: String in ChaseModels.PIECES:
		var mi := _mesh(ship, ChaseModels.piece(name), _prop_material())
		mi.transform = ChaseModels.piece_xf(name)
		pieces[name] = mi


func _build_chevrons() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tri: Array in [[Vector3(0, 0, 0.7), Vector3(-0.75, 0, -0.15), Vector3(-0.75, 0, -0.62)], [Vector3(0, 0, 0.7), Vector3(-0.75, 0, -0.62), Vector3(0, 0, 0.2)],
			[Vector3(0, 0, 0.7), Vector3(0, 0, 0.2), Vector3(0.75, 0, -0.62)], [Vector3(0, 0, 0.7), Vector3(0.75, 0, -0.62), Vector3(0.75, 0, -0.15)]]:
		for v: Vector3 in tri:
			st.add_vertex(v)
	var mesh := st.commit()
	for i in 12:
		var mat0 := _glow(Color(1.0, 0.82, 0.25, 0.5))
		mat0.cull_mode = BaseMaterial3D.CULL_DISABLED
		chevrons.append([_mesh(root, mesh, mat0), mat0])


func _update_chevrons() -> void:
	var step := 3.6
	var start := floorf((progress + 6.0) / step) * step
	for i in chevrons.size():
		var d := start + i * step
		var n: Node3D = chevrons[i][0]
		n.visible = d < length - 3.0 and reveal_t < 0.0
		if not n.visible:
			continue
		var p := point_at(d)
		var w := way_at(d)
		n.position = Vector3(p.x, sk.elev_at(p.x, p.y) + 0.12, p.y)
		n.rotation = Vector3(0, atan2(w.x, w.y), 0)
		var fade := clampf(1.0 - float(i) / chevrons.size(), 0.15, 1.0)
		(chevrons[i][1] as StandardMaterial3D).albedo_color = Color(1.0, 0.82, 0.25, fade * (0.42 + 0.16 * sin(clock * 6.0 - i * 0.7)))


# ------------------------------------------------------------------ ciclo
func _process(dt: float) -> void:
	super(dt)
	if main.state != "play" or main.ufo != self:
		return
	chase(minf(dt, 0.05))


## un passo dell'inseguimento (le prove lo possono chiamare da sole)
func chase(dt: float) -> void:
	shield_t -= dt
	_update_88(dt)
	_hold_line()
	waypoint()
	_smash_gates()
	_clear_road()
	_update_lampo(dt)
	_spawn_ahead()
	_update_attackers(dt)
	_update_catapults(dt)
	_update_shots(dt)
	_update_strikes(dt)
	_update_blocks(dt)
	_update_falling(dt)
	_update_chevrons()
	if stall_t > 0.0:
		stall_t -= dt
		speed = 0.0
		if stall_t <= 0.0:
			if salto != "":
				_salto_end()
			else:
				_restart()
	elif reveal_t < 0.0 and _at_goal() and (lampo == "caduto" or lampo == ""):
		reveal_t = 0.0
		_say("IL CARRO E' A VESPRA")
	if reveal_t >= 0.0 and not reveal_done:
		_reveal(dt)


## a Vespra cade quel che resta del travestimento, un pezzo alla volta: sotto c'e' un'automobile
func _reveal(dt: float) -> void:
	var before := int(reveal_t / 0.32)
	reveal_t += dt
	speed = move_toward(speed, 0.0, CAR_BRAKE * dt)
	shots.map(func(s): _free(s["node"]))
	shots.clear()
	for s in strikes:
		_free(s["node"])
		_free(s["ring"])
	strikes.clear()
	if int(reveal_t / 0.32) != before:
		for name: String in ChaseModels.PIECES:
			if pieces.has(name) and (pieces[name] as Node3D).visible:
				_drop_piece(name)
				break
	if reveal_t > 4.2:
		reveal_done = true


func _fly(dt: float) -> void:
	if stall_t > 0.0 or reveal_t >= 0.0:
		speed = move_toward(speed, 0.0, CAR_BRAKE * dt)
		vel = Vector2.from_angle(heading) * speed
		if _free_car(at + vel * dt, heading):
			at += vel * dt
		return
	if assisted():
		_assisted_drive(dt)
		return
	if autopilot:
		_auto_drive(dt)
		return
	var prev := speed
	super(dt)
	var normal := top_speed(false)
	var turbo := Input.is_action_pressed("dash") and Input.get_action_strength("car_gas") > 0.05
	if speed > normal:
		if turbo:      # il turbo sale piano, per poter lasciare in tempo prima delle 88
			speed = minf(minf(speed, maxf(prev, normal) + TURBO_RATE * dt), top_speed(true))
		else:
			speed = move_toward(speed, normal, OVER_COAST * dt)


func top_speed(turbo := false) -> float:
	return (HEAVY_TURBO if turbo else HEAVY_TOP) + lost_pieces() * LIGHTER


## il carro corazzato sfonda i cancelli che trova sulla strada (e restano sfondati)
func _smash_gates() -> void:
	for p in main.props.duplicate():
		if not str(p.get("dest")).begins_with("g_") or not p.item.has("cells") or (p.position / 16.0).distance_to(at) > 8.0:
			continue
		for cc in p.item["cells"]:
			main.block.erase(cc)
		var sealed := _sealed(str(p.dest))
		if not sealed:
			main.persist["opened"]["gate:" + str(p.dest)] = true
		main.props.erase(p)
		sk.burst3d(p.position, Color(0.8, 0.55, 0.3), 40, 120.0, 0.9)
		main.shake(6.0)
		main.snd("slam")
		_say("CANCELLO SFONDATO")
		gates_smashed += 1
		if sealed:      # il sigillo serve ancora alla storia: si rimette a posto alla fine
			borrowed.append({"p": p, "cells": p.item["cells"]})
			p.get_parent().remove_child(p)
		else:
			p.queue_free()


## il cancello che si apre solo battendo un custode non ancora battuto
func _sealed(gid: String) -> bool:
	for gd: Dictionary in main.GATE_DEF:
		if str(gd["id"]) == gid:
			var req := str(gd.get("req", ""))
			return req != "" and not main.persist["bosses"].has(req)
	return false


func _close_gates() -> void:
	for g: Dictionary in borrowed:
		var p = g["p"]
		if not is_instance_valid(p):
			continue
		for cc in g["cells"]:
			main.block[cc] = true
		main.ents.add_child(p)
		main.props.append(p)
	borrowed.clear()


## il carro corazzato travolge qualunque cosa gli sbarri la strada (sassi, tronchi, cataste): le case no
func _clear_road() -> void:
	var fwd := Vector2.from_angle(heading) * (-1.0 if speed < -0.4 else 1.0)
	for t in targets_near(at + fwd * 2.4, 1.6):
		if not BUILDINGS.has(t["kind"]) and _near_road(t.get("hit", (t["p"] as Vector2) - sk.world_off) + sk.world_off, 5.0):
			_damage(t, 999.0)
			speed *= 0.96


func _near_road(p: Vector2, reach: float) -> bool:
	for i in range(maxi(0, here - 12), mini(route.size(), here + 24)):
		if p.distance_squared_to(route[i]) < reach * reach:
			return true
	return false


func _aim(dt: float) -> void:
	if autopilot:
		aim = auto_target - at if auto_target != Vector2.ZERO else Vector2.from_angle(heading) * 8.0
		return
	super(dt)


func _auto_drive(dt: float) -> void:
	var want := top_speed()
	for b in blocks:
		if not bool(b["down"]) and float(b["d"]) - progress < 5.0 and float(b["d"]) > progress - 2.0:
			want = 0.0
	speed = move_toward(speed, want, 30.0 * dt)
	var d := minf(progress + maxf(speed, 0.0) * dt, length)
	var p := point_at(d)
	var w := way_at(d)
	progress = d
	here = clampi(cum.bsearch(d), 0, route.size() - 1)
	at = p
	heading = w.angle()
	vel = w * speed


func _laser_pressed() -> bool:
	return auto_fire if autopilot else super()


# ------------------------------------------------------------------ agguati
func _roadside(d: float, side: float, out: float) -> Vector2:
	var w := way_at(d)
	return point_at(d) + Vector2(-w.y, w.x) * side * out


func _add_attacker(role: String, p: Vector2) -> Dictionary:
	var c: Vector2i = main.free_near(Vector2i(p.floor()))
	var info: Dictionary = main.event_pool(c)
	var kind: String = "cultist" if role == "mago" else ("skel_archer" if (attackers.size() % 3) != 0 else "goblin_archer")
	var e: Enemy = main.spawn_enemy(kind, main.cell_pos(c), float(info["mult"]), false, info["tint"])
	e.set_meta("inseguimento", true)
	var wait: Vector2 = BOLT["wait"] if role == "mago" else ARROW["wait"]
	var a := {"e": e, "role": role, "post": e.position, "wait": randf_range(0.8, wait.y), "tell": 0.0}
	attackers.append(a)
	return a


func _add_catapult(p: Vector2) -> Dictionary:
	var c: Vector2i = main.free_near(Vector2i(p.floor()))
	var q := Vector2(c) + Vector2(0.5, 0.5)
	var node := Node3D.new()
	root.add_child(node)
	_mesh(node, ChaseModels.catapult_frame(), _prop_material())
	var arm := _mesh(node, ChaseModels.catapult_arm(), _prop_material())
	arm.transform = ChaseModels.catapult_arm_xf()
	_place(node, q, sk.elev_at(q.x, q.y))
	var made := {"p": q, "hp": CATA_HP, "node": node, "arm": arm, "wait": randf_range(0.6, 1.8), "swing": 0.0}
	catapults.append(made)
	return made


func _add_block(d: float, k: int) -> void:
	var p := point_at(d)
	var w := way_at(d)
	var node := Node3D.new()
	root.add_child(node)
	_mesh(node, ChaseModels.barricade(), _prop_material())
	_place(node, p, sk.elev_at(p.x, p.y))
	node.rotation.y = atan2(w.x, w.y)
	# lo sbarramento si vede anche ai lati
	for off: float in [-8.6, 8.6]:
		var wing := Node3D.new()
		node.add_child(wing)
		_mesh(wing, ChaseModels.barricade(), _prop_material())
		var q := p + Vector2(-w.y, w.x) * off
		wing.position = Vector3(-off, sk.elev_at(q.x, q.y) - sk.elev_at(p.x, p.y), 0.0)
	var guards: Array = []
	var flip := 1.0 if k % 2 == 0 else -1.0
	for row: Array in GARRISON:
		if k < int(row[4]):
			continue
		var spot := _roadside(d + float(row[1]), float(row[2]) * flip, float(row[3]))
		var made: Dictionary = _add_catapult(spot) if str(row[0]) == "catapulta" else _add_attacker(str(row[0]), spot)
		_keep_close(made, p, spot)
		guards.append(made)
	blocks.append({"d": d, "p": p, "way": w, "hp": BLOCK_HP, "node": node, "down": false, "k": k, "guards": guards, "told": false, "open": false})


## dove sta un difensore, in celle
func guard_at(g: Dictionary) -> Vector2:
	return g["p"] if g.has("arm") else (g["post"] as Vector2) / 16.0


## il terreno libero piu' vicino puo' essere lontano: un difensore fuori tiro bloccherebbe la corsa per sempre
func _keep_close(g: Dictionary, centre: Vector2, wanted: Vector2) -> void:
	var tries := 0
	var spot := wanted
	while guard_at(g).distance_to(centre) > GUARD_REACH and tries < 4:
		tries += 1
		spot = centre.lerp(wanted, 1.0 - tries * 0.25)
		var c: Vector2i = main.free_near(Vector2i(spot.floor()))
		_move_guard(g, Vector2(c) + Vector2(0.5, 0.5))
	if guard_at(g).distance_to(centre) > GUARD_REACH:
		_move_guard(g, centre + (wanted - centre).limit_length(GUARD_REACH * 0.5))


func _move_guard(g: Dictionary, q: Vector2) -> void:
	if g.has("arm"):
		g["p"] = q
		_place(g["node"], q, sk.elev_at(q.x, q.y))
	else:
		g["post"] = q * 16.0
		(g["e"] as Node2D).position = q * 16.0


## i difensori ancora in piedi di una barricata
func guards_left(b: Dictionary) -> Array:
	return (b["guards"] as Array).filter(func(g): return catapults.any(func(c): return is_same(c, g)) if g.has("arm") else standing(g))


## finche' i difensori la tengono, la barricata non si supera: ne' attraverso ne' passando per i campi
func _hold_line() -> void:
	for b in blocks:
		if bool(b["down"]) or progress < float(b["d"]) - 32.0:
			continue
		var w: Vector2 = b["way"]
		var off: Vector2 = at - (b["p"] as Vector2)
		var along := off.dot(w)
		if along > -STOP_BEFORE and along < 14.0 and absf(off.dot(Vector2(-w.y, w.x))) < WALL:
			at -= w * (along + STOP_BEFORE)
			speed = minf(speed, 0.0)
			vel = Vector2.ZERO


func _spawn_ahead() -> void:
	while not plan.is_empty() and float(plan[0]["d"]) < progress + SPAWN_AHEAD:
		var row: Dictionary = plan.pop_front()
		var d := float(row["d"])
		var k := int(row["k"])
		main.ensure_area(point_at(d) * 16.0, 1)
		if str(row["tipo"]) == "barricata":
			_add_block(d, k)
			continue
		var side := 1.0 if k % 2 == 0 else -1.0
		match k % 3:
			0:
				_add_attacker("arciere", _roadside(d, side, 5.5))
				_add_attacker("arciere", _roadside(d + 5.0, -side, 6.0))
			1:
				_add_attacker("mago", _roadside(d, side, 5.0))
				_add_attacker("arciere", _roadside(d + 6.0, -side, 5.5))
			2:
				_add_catapult(_roadside(d + 4.0, side, 8.5))
				_add_attacker("arciere", _roadside(d, -side, 5.5))


func standing(a: Dictionary) -> bool:
	var e = a["e"]
	return is_instance_valid(e) and e.is_inside_tree() and not e.dying and main.enemies.has(e)


## nella guida gli altri mostri scappano; chi tende l'agguato resta al suo posto e guarda il carro
func _monsters(dt: float) -> void:
	super(dt)
	for a in attackers:
		if standing(a):
			a["e"].position = a["post"]
			var to: Vector2 = at * 16.0 - (a["post"] as Vector2)
			if a["e"].get("face") != null and to.length() > 1.0:
				a["e"].face = to.normalized()


func _update_attackers(dt: float) -> void:
	if reveal_t >= 0.0 or stall_t > 0.0 or rewinding:
		return
	for a in attackers:
		if not standing(a):
			continue
		var e = a["e"]
		var from: Vector2 = (a["post"] as Vector2) / 16.0
		var spec: Dictionary = BOLT if str(a["role"]) == "mago" else ARROW
		e.touch_cd = maxf(0.0, e.touch_cd - dt)      # il gesto del tiro (il nemico qui non si muove da solo)
		if float(a["tell"]) > 0.0:
			a["tell"] = float(a["tell"]) - dt
			e.tel = maxf(float(a["tell"]), 0.0)
			if float(a["tell"]) <= 0.0:
				e.touch_cd = 0.75
				_shoot(str(a["role"]), from)
				a["wait"] = randf_range((spec["wait"] as Vector2).x, (spec["wait"] as Vector2).y)
			continue
		a["wait"] = float(a["wait"]) - dt
		var far := from.distance_to(at)
		if float(a["wait"]) <= 0.0 and far < float(spec["range"]) and far > 3.0:
			a["tell"] = TELL
			e.tel = TELL
			sk.burst3d(from * 16.0, Color(0.8, 0.35, 1.0) if str(a["role"]) == "mago" else Color(1.0, 0.75, 0.3), 8, 30.0, TELL)


func _shoot(role: String, from: Vector2) -> void:
	var y := sk.elev_at(from.x, from.y) + 2.0
	if role == "mago":
		counts["sfere"] += 1
		var node := Node3D.new()
		root.add_child(node)
		var ball := SphereMesh.new()
		ball.radius = 0.42
		ball.height = 0.84
		ball.radial_segments = 8
		ball.rings = 4
		_mesh(node, ball, _glow(Color(0.95, 0.75, 1.0)))
		var halo := SphereMesh.new()
		halo.radius = 0.85
		halo.height = 1.7
		halo.radial_segments = 10
		halo.rings = 5
		_mesh(node, halo, _glow(Color(0.6, 0.2, 0.95, 0.32)))
		var v := (at - from).normalized() * float(BOLT["speed"])
		shots.append({"kind": "sfera", "p": from, "v": v, "y": y, "left": float(BOLT["life"]), "node": node})
		main.snd("laser")
	else:
		counts["dardi"] += 1
		# si mira dove il carro sta per essere, con un poco di errore
		var lead := (at - from).length() / float(ARROW["speed"])
		var aim_at := at + vel * lead + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 1.3)
		var node2 := Node3D.new()
		root.add_child(node2)
		var shaft := BoxMesh.new()
		shaft.size = Vector3(0.09, 0.09, 1.6)
		_mesh(node2, shaft, _glow(Color(0.85, 0.7, 0.45)))
		var tip := BoxMesh.new()
		tip.size = Vector3(0.22, 0.22, 0.28)
		var head := _mesh(node2, tip, _glow(Color(1.0, 0.55, 0.2)))
		head.position = Vector3(0, 0, 0.85)
		shots.append({"kind": "dardo", "p": from, "v": (aim_at - from).normalized() * float(ARROW["speed"]), "y": y, "left": float(ARROW["life"]), "node": node2})


func _update_shots(dt: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var s: Dictionary = shots[i]
		var p: Vector2 = s["p"]
		var v: Vector2 = s["v"]
		var bolt := str(s["kind"]) == "sfera"
		if bolt:
			var want := (at - p).angle()
			v = Vector2.from_angle(rotate_toward(v.angle(), want, float(BOLT["turn"]) * dt)) * float(BOLT["speed"])
			s["v"] = v
		p += v * dt
		s["p"] = p
		s["left"] = float(s["left"]) - dt
		var goal := car_y + 1.2
		s["y"] = move_toward(float(s["y"]), goal, dt * 4.0)
		var node: Node3D = s["node"]
		node.position = Vector3(p.x, float(s["y"]), p.y)
		node.rotation.y = atan2(v.x, v.y)
		var gone_now := float(s["left"]) <= 0.0
		if bolt and laser_on and aim_point().distance_to(p) < 1.7:
			gone_now = true      # la sfera si abbatte col laser
			sk.burst3d(p * 16.0, Color(0.7, 0.4, 1.0), 16, 60.0, 0.4)
		elif p.distance_to(at) < HIT:
			gone_now = true
			sk.burst3d(p * 16.0, Color(0.8, 0.4, 1.0) if bolt else Color(1.0, 0.7, 0.3), 18, 70.0, 0.45)
			hurt(float((BOLT if bolt else ARROW)["dmg"]))
		if gone_now:
			_free(node)
			shots.remove_at(i)


# ------------------------------------------------------------------ catapulte
func _update_catapults(dt: float) -> void:
	for i in range(catapults.size() - 1, -1, -1):
		var c: Dictionary = catapults[i]
		var p: Vector2 = c["p"]
		var node: Node3D = c["node"]
		var to := at - p
		node.rotation.y = lerp_angle(node.rotation.y, atan2(to.x, to.y), 1.0 - exp(-dt * 2.0))
		# il braccio: a riposo tirato giu', allo scatto in alto, poi si ricarica piano
		c["swing"] = maxf(0.0, float(c["swing"]) - dt * 0.55)
		var up := smoothstep(0.82, 1.0, float(c["swing"])) + (1.0 - smoothstep(0.0, 0.82, 1.0 - float(c["swing"]))) * 0.0
		(c["arm"] as Node3D).rotation.x = -0.35 + 1.45 * (up if float(c["swing"]) > 0.82 else float(c["swing"]) / 0.82)
		if laser_on and not rewinding and aim_point().distance_to(p) < 2.2:
			c["hp"] = float(c["hp"]) - CATA_BURN * dt
		if float(c["hp"]) <= 0.0:
			sk.burst3d(p * 16.0, Color(0.9, 0.6, 0.3), 40, 100.0, 0.8)
			main.shake(4.0)
			main.snd("slam")
			_free(node)
			catapults.remove_at(i)
			_say("CATAPULTA DISTRUTTA")
			continue
		if reveal_t >= 0.0 or stall_t > 0.0 or rewinding:
			continue
		c["wait"] = float(c["wait"]) - dt
		var far := to.length()
		if float(c["wait"]) <= 0.0 and far < float(ROCK["range"]) and far > float(ROCK["near"]):
			c["wait"] = randf_range((ROCK["wait"] as Vector2).x, (ROCK["wait"] as Vector2).y)
			c["swing"] = 1.0
			_launch(p)


## il masso: il cerchio rosso compare subito dove cadra' (dove il carro sta andando)
func _launch(from: Vector2) -> void:
	counts["massi"] += 1
	var target := at + vel * float(ROCK["flight"]) * 0.8 + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 2.2)
	var node := _mesh(root, ChaseModels.boulder(), _prop_material())
	var mark := _warning(target, float(ROCK["radius"]))
	strikes.append({"from": from, "to": target, "t": 0.0, "node": node, "ring": mark["ring"], "fill": mark["fill"], "closing": mark["closing"]})
	main.snd("slam")


## il cerchio rosso che dice dove sta per cadere qualcosa
func _warning(target: Vector2, radius: float) -> Dictionary:
	var ring := Node3D.new()
	root.add_child(ring)
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.03
	disc.radial_segments = 48
	var fill := _glow(Color(1.0, 0.14, 0.1, 0.16))
	fill.no_depth_test = true
	_mesh(ring, disc, fill)
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.22
	torus.outer_radius = radius
	torus.rings = 56
	torus.ring_segments = 5
	var edge := _glow(Color(1.0, 0.2, 0.12, 0.85))
	edge.no_depth_test = true
	_mesh(ring, torus, edge)
	var closing := _mesh(ring, torus, edge.duplicate() as StandardMaterial3D)
	ring.position = Vector3(target.x, sk.elev_at(target.x, target.y) + 0.14, target.y)
	return {"ring": ring, "fill": fill, "closing": closing}


# ------------------------------------------------------------------ Lampo
## il carro tiene la strada da solo finche' Lampo e' in volo
func assisted() -> bool:
	return lampo == "caccia" or lampo == "scoperto"


func _assisted_drive(dt: float) -> void:
	var want := LAMPO_SPEED
	if progress >= length - LAMPO_HOLD:
		want = 0.0
	speed = move_toward(speed, want, 16.0 * dt)
	var d := minf(progress + maxf(speed, 0.0) * dt, length)
	var w := way_at(d)
	var side := Vector2(-w.y, w.x)
	# si spinge la levetta (o i tasti) verso dove si vuole andare sullo schermo
	var push := auto_lane(side) if autopilot else Input.get_vector("move_left", "move_right", "move_up", "move_down").dot(side)
	lane = clampf(lane + clampf(push, -1.0, 1.0) * LAMPO_SLIDE * dt, -LAMPO_LANE, LAMPO_LANE)
	progress = d
	here = clampi(cum.bsearch(d), 0, route.size() - 1)
	var next := point_at(d) + side * lane
	vel = (next - at) / maxf(dt, 0.001)
	at = at.lerp(next, 1.0 - exp(-dt * 12.0))
	heading = lerp_angle(heading, (w * 4.0 + side * clampf(push, -1.0, 1.0)).angle(), 1.0 - exp(-dt * 8.0))


## per le prove: scarta lontano dal primo cerchio che sta per colpire
func auto_lane(side: Vector2) -> float:
	for l in lightnings:
		var off: float = ((l["to"] as Vector2) - at).dot(side)
		if at.distance_to(l["to"]) < float(BOLT_STRIKE["radius"]) + 2.5:
			return -1.0 if off > 0.0 or lane < -LAMPO_LANE + 0.5 else 1.0
	return -signf(lane) if absf(lane) > 0.6 else 0.0


func _lampo_start() -> void:
	lampo = "caccia"
	lampo_hp = LAMPO_HP
	lampo_t = 0.0
	lampo_next = 2.2
	lane = 0.0
	# se si cade qui si ricomincia dallo scontro, non da tutta la strada
	checkpoint = {"progress": progress, "pos": at, "heading": way_at(progress).angle(), "taken": taken}
	var w := way_at(progress)
	lampo_p = at - w * 18.0
	lampo_y = 11.0
	lampo_goal = lampo_p
	if lampo_node == null or not is_instance_valid(lampo_node):
		lampo_node = Node3D.new()
		root.add_child(lampo_node)
		# coricato verso chi guarda: dall'alto si vedono corpo e braccia, non solo il cappello
		var lean := Node3D.new()
		lean.rotation.x = -0.85
		lampo_node.add_child(lean)
		lampo_body = Node3D.new()
		lean.add_child(lampo_body)
		var figure := (load(LAMPO_FIGURE) as PackedScene).instantiate() as Node3D
		figure.scale = Vector3.ONE * 3.4
		lampo_body.add_child(figure)
		var skin_mat := _prop_material()
		skin_mat.set_shader_parameter("boost", 1.5)
		SceneBake.live_materials(figure, {"prop": skin_mat})
		# la corona di saette che gli gira intorno
		lampo_aura = Node3D.new()
		lampo_aura.position = Vector3(0, 2.6, 0)
		lampo_node.add_child(lampo_aura)
		for k in 8:      # scariche vere, come la magia del Fulmine: si rifanno di continuo
			aura_arcs.append(W3DFx._inst(W3DFx.bolt_mesh(Vector3.ZERO, Vector3(0, 0, 3), Color(0.62, 0.8, 1.0), k), lampo_aura))
		lampo_light = OmniLight3D.new()
		lampo_light.light_color = Color(0.7, 0.82, 1.0)
		lampo_light.omni_range = 11.0
		lampo_light.position = Vector3(0, 2.5, 0)
		lampo_node.add_child(lampo_light)
	lampo_node.visible = true
	main.snd("roar")
	main.shake(7.0)
	_say("LAMPO! IL CARRO TIENE LA STRADA: SCARTA DAI FULMINI E SPARA QUANDO SI SCOPRE")


func _update_lampo(dt: float) -> void:
	if lampo == "" and reveal_t < 0.0 and stall_t <= 0.0 and progress >= length * LAMPO_FROM:
		_lampo_start()
	_update_lightnings(dt)
	if not assisted() or rewinding or stall_t > 0.0:
		return
	lampo_t += dt
	var w := way_at(progress)
	var side := Vector2(-w.y, w.x)
	var holding := progress >= length - LAMPO_HOLD
	var want := Vector2.ZERO
	var high := 6.5
	if lampo == "caccia":
		want = at - w * 7.0 + side * sin(clock * 1.3) * 6.0
		if lampo_t > (LAMPO_HIDDEN * 0.45 if holding else LAMPO_HIDDEN):
			lampo = "scoperto"
			lampo_t = 0.0
			counts["scoperte"] += 1
			_say("E' SCOPERTO: SPARA!")
			main.snd("level")
	else:
		want = at + w * 8.0 + side * sin(clock * 2.1) * 1.6
		high = 1.2
		if laser_on and aim_point().distance_to(lampo_p) < 2.6:
			lampo_hp = maxf(0.0, lampo_hp - LAMPO_BURN * dt)
			if Engine.get_process_frames() % 5 == 0:
				sk.burst3d(lampo_p * 16.0, Color(0.8, 0.9, 1.0), 10, 60.0, 0.3)
			if lampo_hp <= 0.0:
				_lampo_fall()
				return
		if lampo_t > LAMPO_OPEN:
			lampo = "caccia"
			lampo_t = 0.0
			lampo_next = 0.8
	# Lampo non scivola: scatta da un punto all'altro con una scarica orizzontale, poi resta fermo a mezz'aria
	dash_cd -= dt
	if dash_cd <= 0.0 and lampo_goal.distance_to(want) > (6.5 if lampo == "caccia" else 3.0):
		dash_cd = 0.55
		var from3 := Vector3(lampo_p.x, lampo_node.position.y - sk.elev_at(lampo_p.x, lampo_p.y), lampo_p.y)
		var to3 := Vector3(want.x, 2.6 + high, want.y)
		lampo_goal = want
		var bolt := W3DFx.BoltFx.new(from3, to3, Color(0.62, 0.8, 1.0), sk.elev_at(want.x, want.y) + to3.y)
		root.add_child(bolt)
		main.snd("slam")
	lampo_p = lampo_p.lerp(lampo_goal, 1.0 - exp(-dt * 16.0))
	lampo_y = lerpf(lampo_y, high, 1.0 - exp(-dt * 4.0))
	var node := lampo_node
	node.position = Vector3(lampo_p.x, sk.elev_at(lampo_p.x, lampo_p.y) + lampo_y + sin(clock * 5.0) * 0.25, lampo_p.y)
	var to := at - lampo_p
	lampo_body.rotation.y = atan2(to.x, to.y)
	_aura(dt)
	lampo_light.light_energy = (6.0 if lampo == "scoperto" else 2.0) + randf() * 1.5
	if Engine.get_process_frames() % 9 == 0:
		sk.burst3d(lampo_p * 16.0, Color(0.65, 0.8, 1.0), 4, 30.0, 0.35)
	if lampo != "caccia":
		return
	lampo_next -= dt
	if lampo_next > 0.0:
		return
	lampo_next = float(BOLT_STRIKE["every"])
	var ahead := float(BOLT_STRIKE["warn"]) * maxf(speed, 0.0)
	var here_now := lane
	if randi() % 3 == 0:      # due insieme: resta libero un lato solo
		var free_side := 1.0 if randf() < 0.5 else -1.0
		_lightning(point_at(progress + ahead) - side * free_side * 0.4)
		_lightning(point_at(progress + ahead) - side * free_side * LAMPO_LANE)
	else:
		_lightning(point_at(progress + ahead) + side * here_now)


func _lightning(target: Vector2) -> void:
	counts["fulmini"] += 1
	var mark := _warning(target, float(BOLT_STRIKE["radius"]))
	lightnings.append({"to": target, "t": 0.0, "ring": mark["ring"], "fill": mark["fill"], "closing": mark["closing"], "flash": null})


func _update_lightnings(dt: float) -> void:
	for i in range(lightnings.size() - 1, -1, -1):
		var l: Dictionary = lightnings[i]
		if not rewinding:
			l["t"] = float(l["t"]) + dt
		var k := clampf(float(l["t"]) / float(BOLT_STRIKE["warn"]), 0.0, 1.0)
		var to: Vector2 = l["to"]
		if l["flash"] == null:
			(l["closing"] as Node3D).scale = Vector3.ONE * lerpf(1.0, 0.08, k)
			(l["fill"] as StandardMaterial3D).albedo_color.a = 0.12 + 0.24 * k
			if k < 1.0:
				continue
			l["flash"] = _thunderbolt(to)
			sk.burst3d(to * 16.0, Color(0.8, 0.9, 1.0), 34, 120.0, 0.6)
			main.shake(5.0)
			main.snd("slam")
			if at.distance_to(to) < float(BOLT_STRIKE["radius"]) + 0.5:
				hurt(float(BOLT_STRIKE["dmg"]))
			(l["ring"] as Node3D).visible = false
		elif float(l["t"]) > float(BOLT_STRIKE["warn"]) + 0.36:
			_free(l["flash"])
			_free(l["ring"])
			lightnings.remove_at(i)


## la saetta e' la stessa scarica della magia del Fulmine (W3DFx.BoltFx): parte da Lampo e colpisce il cerchio
func _thunderbolt(to: Vector2) -> Node3D:
	var ground_y := sk.elev_at(to.x, to.y)
	# i materiali di W3DFx seguono il terreno: le quote vanno date rispetto al suolo, non assolute
	var src := Vector3(to.x, 6.0, to.y - 6.0)
	if lampo_node != null and is_instance_valid(lampo_node):
		src = Vector3(lampo_node.position.x, lampo_node.position.y - sk.elev_at(lampo_node.position.x, lampo_node.position.z), lampo_node.position.z)
	var fx := W3DFx.BoltFx.new(src, Vector3(to.x, 0.5, to.y), Color(0.62, 0.8, 1.0), ground_y + 1.6)
	root.add_child(fx)
	var fx2 := W3DFx.BoltFx.new(src + Vector3(0, -0.3, 0), Vector3(to.x + randf_range(-0.5, 0.5), 0.5, to.y + randf_range(-0.5, 0.5)), Color(0.75, 0.88, 1.0), ground_y + 1.6)
	fx.add_child(fx2)
	return fx


func _lampo_fall() -> void:
	lampo = "caduto"
	for k in 3:
		sk.burst3d((lampo_p + Vector2(k - 1, 0) * 1.4) * 16.0, Color(0.8, 0.9, 1.0), 60, 150.0, 1.2)
	main.shake(10.0)
	main.snd("roar")
	lampo_node.visible = false
	_clear_lightnings()
	checkpoint = {"progress": progress, "pos": at, "heading": way_at(progress).angle(), "taken": taken}
	hull = minf(HULL, hull + REPAIR)
	_say("LAMPO E' CADUTO: VESPRA E' VICINA")


func _clear_lightnings() -> void:
	for l in lightnings:
		_free(l["flash"])
		_free(l["ring"])
	lightnings.clear()


func _update_strikes(dt: float) -> void:
	for i in range(strikes.size() - 1, -1, -1):
		var s: Dictionary = strikes[i]
		if not rewinding:
			s["t"] = float(s["t"]) + dt
		var k := clampf(float(s["t"]) / float(ROCK["flight"]), 0.0, 1.0)
		var from: Vector2 = s["from"]
		var to: Vector2 = s["to"]
		var p := from.lerp(to, k)
		var node: Node3D = s["node"]
		node.position = Vector3(p.x, lerpf(sk.elev_at(from.x, from.y) + 2.6, sk.elev_at(to.x, to.y) + 0.4, k) + sin(k * PI) * 11.0, p.y)
		node.rotate(Vector3(0.7, 0.2, 0.7).normalized(), dt * 5.0)
		# un secondo cerchio si stringe: quando arriva al centro il masso e' a terra
		(s["closing"] as Node3D).scale = Vector3.ONE * lerpf(1.0, 0.08, k)
		(s["fill"] as StandardMaterial3D).albedo_color.a = 0.12 + 0.22 * k + 0.06 * sin(clock * 14.0)
		if k >= 1.0:
			sk.burst3d(to * 16.0, Color(0.6, 0.5, 0.45), 34, 110.0, 0.8)
			sk.burst3d(to * 16.0, Color(1.0, 0.4, 0.2), 16, 70.0, 0.4)
			main.shake(5.0)
			main.snd("slam")
			if at.distance_to(to) < float(ROCK["radius"]) + 0.7:
				hurt(float(ROCK["dmg"]))
			_free(node)
			_free(s["ring"])
			strikes.remove_at(i)


# ------------------------------------------------------------------ barricate
## il carro non passa attraverso una barricata in piedi
func _blocked(p: Vector2) -> bool:
	for b in blocks:
		if bool(b["down"]):
			continue
		var off: Vector2 = p - (b["p"] as Vector2)
		var w: Vector2 = b["way"]
		if absf(off.dot(w)) < 0.75 and absf(off.dot(Vector2(-w.y, w.x))) < BLOCK_HALF:
			return true
	return false


func _free_car(p: Vector2, angle: float) -> bool:
	var fwd := Vector2.from_angle(angle)
	for off: float in [1.35, 0.0, -1.35]:
		if _blocked(p + fwd * off):
			return false
	if _near_road(p, 1.4):      # in mezzo alla strada non ci si incastra mai
		return true
	return super(p, angle)


func burn_block(b: Dictionary, amount: float) -> void:
	if bool(b["down"]):
		return
	if not guards_left(b).is_empty():
		if clock > held_say:
			held_say = clock + 2.5
			_say("NON BRUCIA: PRIMA ABBATTI I DIFENSORI SEGNATI IN ROSSO")
			sk.burst3d((b["p"] as Vector2) * 16.0, Color(0.5, 0.55, 0.65), 14, 50.0, 0.4)
		return
	b["hp"] = float(b["hp"]) - amount
	var node: Node3D = b["node"]
	node.scale.y = 0.65 + 0.35 * clampf(float(b["hp"]) / BLOCK_HP, 0.0, 1.0)
	if float(b["hp"]) > 0.0:
		return
	b["down"] = true
	node.visible = false
	var p: Vector2 = b["p"]
	var across := Vector2(-(b["way"] as Vector2).y, (b["way"] as Vector2).x)
	for k in [-2.6, 0.0, 2.6]:
		sk.burst3d((p + across * k) * 16.0, Color(1.0, 0.55, 0.2), 30, 110.0, 0.9)
	main.shake(7.0)
	main.snd("slam")
	hull = minf(HULL, hull + REPAIR)
	checkpoint = {"progress": float(b["d"]), "pos": p, "heading": (b["way"] as Vector2).angle(), "taken": taken}
	var left := blocks_left()
	_say("BARRICATA SFONDATA" if left > 0 else "ULTIMA BARRICATA: VESPRA E' VICINA")


## barricate ancora in piedi, contando quelle non ancora comparse
func blocks_left() -> int:
	var down := 0
	for b in blocks:
		if bool(b["down"]):
			down += 1
	return BLOCKS.size() - down


func _update_blocks(dt: float) -> void:
	for b0 in blocks:
		if bool(b0["down"]) or at.distance_to(b0["p"]) > 16.0:
			continue
		if not bool(b0["told"]):
			b0["told"] = true
			_say("I DIFENSORI TENGONO LA BARRICATA: ABBATTILI TUTTI")
		if not bool(b0["open"]) and guards_left(b0).is_empty():
			b0["open"] = true
			_say("DIFENSORI ABBATTUTI: BRUCIA LA BARRICATA")
			main.snd("level")
	for b in blocks:
		if bool(b["down"]) or not laser_on or rewinding:
			continue
		var off: Vector2 = aim_point() - (b["p"] as Vector2)
		var w: Vector2 = b["way"]
		if absf(off.dot(w)) < 2.0 and absf(off.dot(Vector2(-w.y, w.x))) < BLOCK_HALF + 0.8:
			burn_block(b, BLOCK_BURN * dt)


## anche gli oggetti buttati dal Cronotone fanno la loro parte
func _boom(p: Vector2, radius: float) -> void:
	super(p, radius)
	for b in blocks:
		if p.distance_to(b["p"]) < radius + 1.5:
			burn_block(b, 55.0)
	for c in catapults:
		if p.distance_to(c["p"]) < radius + 0.8:
			c["hp"] = float(c["hp"]) - 60.0


# ------------------------------------------------------------------ danni e travestimento
func hurt(amount: float) -> void:
	if shield_t > 0.0 or reveal_t >= 0.0 or stall_t > 0.0:
		return
	shield_t = 0.45
	counts["colpi"] += 1
	main.shake(4.0)
	main.snd("hurt")
	taken += amount
	if not invincible:
		hull = maxf(0.0, hull - amount)
	_shed()
	if hull <= 0.0:
		stall_t = 2.6
		_say("IL CARRO SI E' FERMATO: SI RIPARTE DALL'ULTIMA BARRICATA")


## quanti pezzi devono essere gia' caduti per i danni presi (l'ultimo aspetta Vespra)
func due_pieces() -> int:
	return mini(ChaseModels.PIECES.size() - 1, int(taken / PIECE_EVERY))


func lost_pieces() -> int:
	return pieces.values().filter(func(n): return not (n as Node3D).visible).size()


func _shed() -> void:
	for i in due_pieces():
		var name: String = ChaseModels.PIECES[i]
		if pieces.has(name) and (pieces[name] as Node3D).visible:
			_drop_piece(name)


## il pezzo si stacca: ne vola via una copia, che ruota, rimbalza e resta indietro
func _drop_piece(name: String) -> void:
	var mine: MeshInstance3D = pieces[name]
	var free_piece := _mesh(root, mine.mesh, mine.material_override)
	free_piece.global_transform = mine.global_transform
	mine.visible = false
	var out := Vector3(free_piece.position.x - at.x, 0.0, free_piece.position.z - at.y).normalized()
	falling.append({"node": free_piece, "v": out * randf_range(3.0, 6.0) + Vector3(vel.x, 0, vel.y) * 0.35 + Vector3(0, randf_range(4.0, 7.5), 0),
			"spin": Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized(), "t": 0.0})
	sk.burst3d(Vector2(free_piece.position.x, free_piece.position.z) * 16.0, Color(0.75, 0.55, 0.35), 14, 55.0, 0.45)
	main.snd("slam")


func _update_falling(dt: float) -> void:
	for i in range(falling.size() - 1, -1, -1):
		var f: Dictionary = falling[i]
		var node: Node3D = f["node"]
		var v: Vector3 = f["v"]
		v.y -= 18.0 * dt
		node.position += v * dt
		var floor_y := sk.elev_at(node.position.x, node.position.z) + 0.2
		if node.position.y < floor_y:
			node.position.y = floor_y
			v = Vector3(v.x * 0.55, -v.y * 0.3, v.z * 0.55)
		f["v"] = v
		f["t"] = float(f["t"]) + dt
		if v.length() > 0.8:
			node.rotate(f["spin"], dt * 7.0)
		if float(f["t"]) > 6.0:
			_free(node)
			falling.remove_at(i)


## si riparte dall'ultima barricata sfondata, con il travestimento che si aveva allora
func _restart() -> void:
	counts["ripartenze"] += 1
	hull = HULL
	taken = float(checkpoint["taken"])
	for i in ChaseModels.PIECES.size():
		(pieces[ChaseModels.PIECES[i]] as Node3D).visible = i >= due_pieces()
	for s in shots:
		_free(s["node"])
	shots.clear()
	for s2 in strikes:
		_free(s2["node"])
		_free(s2["ring"])
	strikes.clear()
	_clear_lightnings()
	if lampo != "caduto":      # Lampo torna ad aspettare piu' avanti
		lampo = ""
		if lampo_node != null and is_instance_valid(lampo_node):
			lampo_node.visible = false
	progress = float(checkpoint["progress"])
	here = clampi(cum.bsearch(progress), 0, route.size() - 1)
	speed = 0.0
	vel = Vector2.ZERO
	main.ensure_area((checkpoint["pos"] as Vector2) * 16.0, 2)
	at = _start_spot(point_at(progress + 3.0))
	heading = way_at(progress + 3.0).angle()
	car_y = sk.elev_at(at.x, at.y)
	for a in attackers:
		a["wait"] = maxf(float(a["wait"]), 2.0)
		a["tell"] = 0.0
		if is_instance_valid(a["e"]):
			a["e"].tel = 0.0
	for c in catapults:
		c["wait"] = maxf(float(c["wait"]), 2.5)


# ------------------------------------------------------------------ 88 miglia all'ora
func mph() -> float:
	return maxf(speed, 0.0) * MPH_K


## sopra le 88 mph il carro sparisce lasciando due strisce di fuoco, e riappare nel tempo: indietro, all'ultima barricata
## sfondata, oppure avanti se ha gia' passato l'ultima barricata e Lampo e' ancora lontano
func _update_88(dt: float) -> void:
	_update_fire(dt)
	if not told_88 and reveal_t < 0.0:
		told_88 = true
		_say("NON SUPERARE LE 88 MPH")
	if salto != "" or stall_t > 0.0 or reveal_t >= 0.0 or assisted() or rewinding:
		jump_charge = 0.0
		return
	var m := mph()
	spark_t -= dt
	if m >= MPH_SPARKS and spark_t <= 0.0:
		var k := clampf((m - MPH_SPARKS) / (MPH_LIMIT - MPH_SPARKS), 0.0, 1.2)
		spark_t = lerpf(0.16, 0.04, clampf(k, 0.0, 1.0))
		var fwd := Vector2.from_angle(heading)
		var side := Vector2(-fwd.y, fwd.x)
		for sd in [-1.0, 1.0]:
			sk.burst3d((at - fwd * 1.1 + side * float(sd) * 0.95) * 16.0, Color(0.6, 0.82, 1.0).lerp(Color(1.0, 0.85, 0.5), clampf(k - 0.6, 0.0, 1.0)), 2 + int(k * 4.0), 45.0 + k * 40.0, 0.28)
	if m >= MPH_LIMIT:
		jump_charge += dt
		if jump_charge >= JUMP_CHARGE:
			_salto_start()
	else:
		jump_charge = maxf(0.0, jump_charge - dt * 2.0)


func _salto_start() -> void:
	var ahead: bool = (lampo == "" and progress > length * float(BLOCKS[BLOCKS.size() - 1]) + 6.0
		and progress + JUMP_AHEAD < length * LAMPO_FROM - 20.0)
	salto = "avanti" if ahead else "indietro"
	if ahead:      # intanto che e' sparito il mondo piu' avanti si prepara
		main.ensure_area(point_at(progress + JUMP_AHEAD) * 16.0, 2)
	jump_charge = 0.0
	counts["salti"] = int(counts.get("salti", 0)) + 1
	stall_t = JUMP_WAIT
	main.snd("level")
	# le due strisce di fuoco: dalle ruote, lungo la strada appena fatta
	var fwd := Vector2.from_angle(heading)
	var side := Vector2(-fwd.y, fwd.x)
	for sd in [-1.0, 1.0]:
		var base := at + side * float(sd) * 0.95
		var strip := _fire_strip(base, -fwd, atan2(-fwd.y, fwd.x) + PI * 0.5)
		fire.append({"node": strip, "t": 0.0, "from": base, "back": -fwd})
	for k in 14:
		sk.burst3d((at - fwd * float(k) * 1.1) * 16.0, Color(1.0, 0.5, 0.1), 8, 60.0, 1.1)
	sk.burst3d(at * 16.0, Color(0.7, 0.85, 1.0), 60, 160.0, 0.8)
	ship.visible = false
	speed = 0.0
	vel = Vector2.ZERO


func _salto_end() -> void:
	var dir := salto
	salto = ""
	if dir == "avanti":
		for s in shots:
			_free(s["node"])
		shots.clear()
		for s2 in strikes:
			_free(s2["node"])
			_free(s2["ring"])
		strikes.clear()
		_clear_lightnings()
		progress += JUMP_AHEAD
		while not plan.is_empty() and float(plan[0]["d"]) < progress:
			plan.pop_front()
		here = clampi(cum.bsearch(progress), 0, route.size() - 1)
		main.ensure_area(point_at(progress) * 16.0, 2)
		at = _start_spot(point_at(progress + 3.0))
		heading = way_at(progress + 3.0).angle()
		car_y = sk.elev_at(at.x, at.y)
		_say("AVANTI NEL TEMPO")
	else:
		_restart()
		_say("INDIETRO NEL TEMPO")
	ship.visible = true
	speed = 0.0
	vel = Vector2.ZERO
	sk.burst3d(at * 16.0, Color(0.7, 0.85, 1.0), 50, 140.0, 0.7)
	shield_t = 2.0


## le strisce di fuoco: due file di fiamme vere (particelle che salgono e si consumano), un nucleo rovente a terra e il terreno annerito
func _fire_strip(base: Vector2, back: Vector2, heading_y: float) -> Node3D:
	var strip := Node3D.new()
	root.add_child(strip)
	strip.position = Vector3(base.x, car_y + 0.06, base.y)
	strip.rotation.y = heading_y
	var burn := BoxMesh.new()
	burn.size = Vector3(0.9, 0.02, 16.0)
	var burn_mat := StandardMaterial3D.new()
	burn_mat.albedo_color = Color(0.02, 0.012, 0.01, 0.85)
	burn_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	burn_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var scorch := _mesh(strip, burn, burn_mat)
	scorch.position = Vector3(0, 0, -8.0)
	var core := BoxMesh.new()
	core.size = Vector3(0.3, 0.06, 16.0)
	var core_mat := _glow(Color(1.0, 0.7, 0.25, 0.95))
	var coal := _mesh(strip, core, core_mat)
	coal.position = Vector3(0, 0.05, -8.0)
	var tex_mat := StandardMaterial3D.new()
	tex_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tex_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tex_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tex_mat.vertex_color_use_as_albedo = true
	tex_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	tex_mat.albedo_texture = W3DFx.halo_tex()
	tex_mat.no_depth_test = false
	var flames := CPUParticles3D.new()
	flames.amount = 170
	flames.lifetime = 1.1
	flames.preprocess = 0.6
	flames.local_coords = true
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flames.emission_box_extents = Vector3(0.3, 0.05, 8.0)
	flames.direction = Vector3(0, 1, 0)
	flames.spread = 22.0
	flames.initial_velocity_min = 1.2
	flames.initial_velocity_max = 3.4
	flames.gravity = Vector3(0, 1.4, 0)
	flames.scale_amount_min = 0.7
	flames.scale_amount_max = 1.7
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 0.5))
	sc.add_point(Vector2(0.25, 1.0))
	sc.add_point(Vector2(1.0, 0.1))
	flames.scale_amount_curve = sc
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	ramp.colors = PackedColorArray([Color(1.0, 0.9, 0.55, 0.9), Color(1.0, 0.5, 0.1, 0.8), Color(0.7, 0.14, 0.04, 0.45), Color(0.1, 0.03, 0.02, 0.0)])
	flames.color_ramp = ramp
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	quad.material = tex_mat
	flames.mesh = quad
	flames.position = Vector3(0, 0.25, -8.0)
	strip.add_child(flames)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.5, 0.15)
	light.omni_range = 13.0
	light.light_energy = 3.2
	light.position = Vector3(0, 1.2, -8.0)
	strip.add_child(light)
	strip.set_meta("fx", {"scorch": burn_mat, "coal": core_mat, "flames": flames, "light": light})
	return strip


## le strisce di fuoco restano qualche secondo e si spengono
func _update_fire(dt: float) -> void:
	for i in range(fire.size() - 1, -1, -1):
		var f: Dictionary = fire[i]
		f["t"] = float(f["t"]) + dt
		var life := 7.0
		var k := clampf(float(f["t"]) / life, 0.0, 1.0)
		var fx: Dictionary = (f["node"] as Node3D).get_meta("fx")
		var flick := 0.85 + 0.15 * sin(float(f["t"]) * 19.0)
		var fade := 1.0 - smoothstep(0.55, 1.0, k)
		(fx["coal"] as StandardMaterial3D).albedo_color = Color(1.0, lerpf(0.7, 0.3, k), 0.2, fade * flick)
		(fx["scorch"] as StandardMaterial3D).albedo_color.a = 0.85 * (1.0 - smoothstep(0.8, 1.0, k))
		(fx["light"] as OmniLight3D).light_energy = 3.2 * fade * flick
		var fl := fx["flames"] as CPUParticles3D
		fl.emitting = k < 0.6
		if k >= 1.0:
			_free(f["node"])
			fire.remove_at(i)


# ------------------------------------------------------------------ interfaccia
func _fly_hints(pad: bool) -> Array:
	if assisted():      # niente gas e freno: si scarta e si mira
		return [["LS" if pad else "WASD", "SCARTA"], ["RS" if pad else "MOUSE", "MIRINO"]]
	return super(pad)


func _draw_hud() -> void:
	super()
	var size: Vector2 = ctl.size
	var frac := hull / HULL
	_meter(8.0, 34.0, "CARRO", frac, Color(0.4, 0.85, 0.35).lerp(Color(1.0, 0.28, 0.2), clampf((0.65 - frac) * 2.2, 0.0, 1.0)))
	# il tachimetro: 88 mph e' il limite, oltre il carro salta nel tempo
	var mp := mph()
	var hot := clampf((mp - MPH_SPARKS) / (MPH_LIMIT - MPH_SPARKS), 0.0, 1.0)
	var tcol := Color(0.85, 0.9, 0.95).lerp(Color(1.0, 0.25, 0.15), hot)
	if mp >= MPH_LIMIT and int(clock * 10.0) % 2 == 0:
		tcol = Color.WHITE
	_text("%d MPH" % int(mp), Vector2(8.0, 58.0), tcol)
	ctl.draw_rect(Rect2(8.0, 63.0, 74.0, 5.0), Color(0, 0, 0, 0.75))
	ctl.draw_rect(Rect2(9.0, 64.0, 72.0 * clampf(mp / (MPH_LIMIT * 1.25), 0.0, 1.0), 3.0), tcol)
	ctl.draw_rect(Rect2(9.0 + 72.0 / 1.25 - 1.0, 62.0, 2.0, 8.0), Color(1.0, 0.2, 0.15))
	if assisted():
		_meter(size.x * 0.5 - 37.0, 40.0, "LAMPO", lampo_hp / LAMPO_HP, Color(0.6, 0.78, 1.0))
		if lampo == "scoperto":
			var mark := _screen(Vector3(lampo_p.x, sk.elev_at(lampo_p.x, lampo_p.y) + lampo_y + 4.5, lampo_p.y)) + Vector2(0, sin(clock * 9.0) * 2.0)
			ctl.draw_colored_polygon(PackedVector2Array([mark + Vector2(-6, -8), mark + Vector2(6, -8), mark + Vector2(0, 1)]), Color(0.75, 0.9, 1.0))
	# la mappa del percorso: dove si e', le barricate e Vespra
	if route.size() < 2:
		return
	var lo: Vector2 = route[0]
	var hi: Vector2 = route[0]
	for p: Vector2 in route:
		lo = lo.min(p)
		hi = hi.max(p)
	var box := Rect2(size.x - 104.0, 40.0, 96.0, 72.0)
	var scale := minf((box.size.x - 10.0) / maxf(hi.x - lo.x, 1.0), (box.size.y - 10.0) / maxf(hi.y - lo.y, 1.0))
	var shift := box.position + (box.size - (hi - lo) * scale) * 0.5
	var map := func(p: Vector2) -> Vector2: return (shift + (p - lo) * scale).floor()
	ctl.draw_rect(box, Color(0.02, 0.02, 0.05, 0.78))
	ctl.draw_rect(box, Color(0.75, 0.58, 0.25, 0.9), false, 1.0)
	var done := PackedVector2Array()
	var todo := PackedVector2Array()
	for i in range(0, route.size(), 3):
		var q: Vector2 = map.call(route[i])
		if cum[i] <= progress:
			done.append(q)
		todo.append(q)
	if todo.size() > 1:
		ctl.draw_polyline(todo, Color(0.85, 0.78, 0.55), 1.0)
	if done.size() > 1:
		ctl.draw_polyline(done, Color(0.4, 0.42, 0.5), 1.0)
	for k in BLOCKS.size():
		var bp: Vector2 = map.call(point_at(length * float(BLOCKS[k])))
		var down := false
		for b in blocks:
			if int(b["k"]) == k and bool(b["down"]):
				down = true
		var col := Color(0.4, 0.42, 0.5) if down else Color(1.0, 0.3, 0.22)
		ctl.draw_line(bp + Vector2(-3, -3), bp + Vector2(3, 3), col, 1.5)
		ctl.draw_line(bp + Vector2(-3, 3), bp + Vector2(3, -3), col, 1.5)
	var home: Vector2 = map.call(route[route.size() - 1])
	ctl.draw_rect(Rect2(home - Vector2(3, 3), Vector2(6, 6)), Color(0.4, 1.0, 0.55))
	var car: Vector2 = map.call(at)
	ctl.draw_circle(car, 3.0, Color(0, 0, 0))
	ctl.draw_circle(car, 2.0, Color.WHITE if fmod(clock, 0.6) < 0.42 else Color(1.0, 0.85, 0.25))
	_text("BARRICATE %d/%d" % [BLOCKS.size() - blocks_left(), BLOCKS.size()], Vector2(box.position.x, box.end.y + 10.0), Color(1.0, 0.9, 0.55), box.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	# la barricata che sbarra la strada: quanto resiste
	for b2 in blocks:
		if bool(b2["down"]) or at.distance_to(b2["p"]) > 20.0:
			continue
		var s := _screen(Vector3((b2["p"] as Vector2).x, sk.elev_at((b2["p"] as Vector2).x, (b2["p"] as Vector2).y) + 3.0, (b2["p"] as Vector2).y))
		var left_now := guards_left(b2)
		if not left_now.is_empty():
			_text("DIFENSORI: %d" % left_now.size(), Vector2(0, 40.0), Color(1.0, 0.45, 0.35), size.x, HORIZONTAL_ALIGNMENT_CENTER)
			for g in left_now:      # un segno rosso sopra ognuno di loro
				var gp := guard_at(g)
				var mark := _screen(Vector3(gp.x, sk.elev_at(gp.x, gp.y) + 3.9, gp.y)) + Vector2(0, sin(clock * 7.0) * 2.0)
				ctl.draw_colored_polygon(PackedVector2Array([mark + Vector2(-5, -7), mark + Vector2(5, -7), mark + Vector2(0, 1)]), Color(1.0, 0.3, 0.22))
			continue
		ctl.draw_rect(Rect2(s.x - 31.0, s.y, 62.0, 5.0), Color(0, 0, 0, 0.8))
		ctl.draw_rect(Rect2(s.x - 30.0, s.y + 1.0, 60.0 * float(b2["hp"]) / BLOCK_HP, 3.0), Color(1.0, 0.65, 0.2))
		_text("BRUCIALA COL LASER", Vector2(0, s.y - 4.0), Color(1.0, 0.85, 0.35), size.x, HORIZONTAL_ALIGNMENT_CENTER)
	for c in catapults:
		if float(c["hp"]) >= CATA_HP:
			continue
		var cp: Vector2 = c["p"]
		var s2 := _screen(Vector3(cp.x, sk.elev_at(cp.x, cp.y) + 3.4, cp.y))
		ctl.draw_rect(Rect2(s2.x - 14.0, s2.y, 28.0, 4.0), Color(0, 0, 0, 0.8))
		ctl.draw_rect(Rect2(s2.x - 13.0, s2.y + 1.0, 26.0 * float(c["hp"]) / CATA_HP, 2.0), Color(1.0, 0.65, 0.2))


## le scariche attorno a Lampo: archi di fulmine che nascono dal suo corpo e cercano un punto vicino; piu' fitti quando caccia,
## radi quando e' scoperto
func _aura(dt: float) -> void:
	lampo_aura.position.y = 2.6 - sk.elev_at(lampo_p.x, lampo_p.y)      # gli archi usano il materiale che segue il terreno: si toglie la quota che aggiunge
	aura_t -= dt
	var hunting := lampo == "caccia"
	if aura_t <= 0.0:
		aura_t = 0.07 if hunting else 0.13
		for i in aura_arcs.size():
			var arc := aura_arcs[i] as MeshInstance3D
			arc.visible = hunting or i < 2 or i >= 6
			if not arc.visible:
				continue
			var ang := randf() * TAU
			var reach := randf_range(2.4, 4.6) if hunting else randf_range(1.6, 2.8)
			var end := Vector3(cos(ang) * reach, randf_range(-1.4, 0.8), sin(ang) * reach)
			if i >= 6:      # una serie di scariche sotto di lui, fino a terra
				var drop := (lampo_node.position.y - sk.elev_at(lampo_p.x, lampo_p.y)) if lampo_node != null else 4.0
				end = Vector3(cos(ang) * randf_range(0.4, 1.5), -(drop + 2.4), sin(ang) * randf_range(0.4, 1.5))
			arc.mesh = W3DFx.bolt_mesh(Vector3(0, randf_range(-0.4, 0.4), 0), end, Color(0.62, 0.8, 1.0).lerp(Color.WHITE, randf() * 0.35), randi())
	for arc: MeshInstance3D in aura_arcs:
		W3DFx.set_fade(arc, 0.55 + randf() * 0.45)
