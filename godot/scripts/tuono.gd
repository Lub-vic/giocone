class_name Tuono
extends RefCounted
## TUONO NELLE FONDERIE (11 dic, dal mockup tools/mockup_tuono.html): il cuore del motore va al ponte su un carretto e le
## fonderie non lo lasciano andare. Di lato, nella strada vera, muovendosi anche in profondita': tre piazze a ondate, il
## cuore da difendere, e in fondo la terza Furia. Si appoggia allo scorrimento (side_road.gd: strada e camera) e alle
## figure snodate del duello (duello.gd: pose in data/duello.json). Unita': celle e secondi; "x" lungo la via, "z" verso
## chi guarda.

const DEEP := 1.6                    # celle di profondita' da una parte e dall'altra della mezzeria
const WALK := 5.0
const JUMP := 9.4
const GRAVITY := 27.0
const ROLL := 9.0
const ARENE := [
	{"at": 14.0, "gruppi": [["fabbro", "fabbro", "mantice", "mantice"], ["mantice", "mantice", "fabbro", "fabbro", "fonditore"]]},
	{"at": 32.0, "gruppi": [["fabbro", "fabbro", "fonditore", "mantice"], ["mantice", "mantice", "mantice", "fabbro", "fabbro"], ["fabbro", "fabbro", "fonditore", "fonditore"]]},
	{"at": 50.0, "gruppi": [["fabbro", "fabbro", "fabbro", "mantice", "mantice"], ["fonditore", "fonditore", "mantice", "fabbro", "fabbro"], ["fabbro", "fabbro", "fabbro", "fonditore", "mantice"]]},
	{"at": 67.0, "gruppi": [], "boss": true},
]
const HALF := 9.5                    # mezza piazza: finche' si combatte non se ne esce
const TIPI := {
	"fabbro": {"fig": "fabbro", "hp": 55.0, "vel": 2.1, "danno": 13.0, "reach": 1.4, "carica": 0.45, "pausa": 0.9, "size": 1.0},
	"mantice": {"fig": "coboldo", "hp": 30.0, "vel": 3.5, "danno": 9.0, "reach": 1.2, "carica": 0.28, "pausa": 0.6, "size": 0.9},
	"fonditore": {"fig": "adepto", "hp": 34.0, "vel": 1.7, "danno": 11.0, "reach": 7.0, "carica": 0.65, "pausa": 1.7, "size": 1.0},
}
const BOSS_HP := 760.0
const POISE := 75.0                  # quanto danno regge prima di scomporsi
const SPELL_COST := 0.3              # frazione del mana
const DOWN_TIME := 2.6
const META := "PORTA IL CUORE AL PONTE"
const SPAN := 90                     # celle di strada che servono


class Foe:
	var f: Duello.Fighter
	var kind := ""
	var z := 0.0
	var state := "va"
	var t := 0.0
	var vx := 0.0
	var at_heart := false
	var hurt_sum := 0.0
	var hits_left := 0
	var angry := false
	var land := Vector2.ZERO          # dove atterra (x, z)
	var struck := false
	var spin := 0.0


var play: SidePlay
var fx: TuonoFx                      # gli effetti delle mosse di Tuono
var rig := Duello.new()              # le figure snodate e le loro pose
var hero: Duello.Fighter
var z := 0.0
var foes: Array = []                 # di Foe
var things: Array = []               # tizzoni, onde, anelli, fiale
var arena := 0
var group := -1                      # -1: si cammina; da 0: l'ondata in corso
var wait := 0.0
var start := 0.0
var heart: Node3D
var core: Node3D
var heart_mat: ShaderMaterial
var heart_x := 0.0
var heart_hp := 100.0
var fine := ""                       # "", "giu", "rotto", "vinto"
var fine_t := 0.0
var hit_stop := 0.0
var spell := ""
var spell_t := 0.0
var spell_done := true
var clock := 0.0


## la strada: nelle fonderie il tratto in cui le quattro piazze sono in piano (non si combatte in salita) e la camera di
## fianco le vede senza colline davanti; a parita', quello che porta verso il punto di consegna
static func road_spec(m) -> Dictionary:
	var goal := Cargo.goal_cell(m, Campaign.find("a2_motore"))
	var sk: W3DSkin = m.skin
	var best: Array = []
	var best_score := 1e9
	for id in m.road_paths:
		var path: Array = m.road_paths[id]
		for from in range(0, path.size() - SPAN + 1, 4):
			var cells: Array = path.slice(from, from + SPAN)
			var mid: Vector2i = cells[SPAN / 2]
			if m.biome_at(mid.x, mid.y) != 6:
				continue
			# nei due versi: cambia il lato da cui guarda la camera
			for turn in 2:
				var way_cells: Array = cells.duplicate()
				if turn == 1:
					way_cells.reverse()
				var score := Vector2(way_cells[SPAN - 1] - goal).length() * 0.004 + _view_cost(sk, way_cells)
				if score < best_score:
					best_score = score
					best = way_cells
	if best.is_empty():
		return {}
	return {"lista": best, "rissa": true, "nome": "LE FONDERIE NON LASCIANO ANDARE IL CUORE", "meta": META,
			"fine": "TUONO SI DISSOLVE NEL FRAGORE: IL CUORE E' AL PONTE"}


## quanto un tratto e' scomodo: dislivelli nelle piazze e terreno che si mette fra la camera e la strada
static func _view_cost(sk: W3DSkin, cells: Array) -> float:
	var axis: PackedVector2Array = sk._road_axis(cells, W3DSkin.MAIN_WOBBLE)      # la linea che usera' lo scorrimento
	var cum := PackedFloat32Array([0.0])
	for i in range(1, axis.size()):
		cum.append(cum[i - 1] + axis[i].distance_to(axis[i - 1]))
	var total: float = cum[cum.size() - 1]
	var at_point := func(d: float) -> Vector2:
		var i := clampi(cum.bsearch(d) - 1, 0, axis.size() - 2)
		return axis[i].lerp(axis[i + 1], clampf((d - cum[i]) / maxf(cum[i + 1] - cum[i], 0.001), 0.0, 1.0))
	var cost := 0.0
	for a: Dictionary in ARENE:
		var c := minf(SideRoad.FIRST_CELL + float(a["at"]), total - HALF)
		var here: Vector2 = at_point.call(c)
		var way: Vector2 = (at_point.call(minf(c + SideRoad.TURN_SPAN, total)) - at_point.call(maxf(c - SideRoad.TURN_SPAN, 0.0))).normalized()
		var eye := here + Vector2(-way.y, way.x) * SideRoad.CAM_DIST
		var level: float = sk.elev_at(here.x, here.y)
		var high := level + SideRoad.CAM_HIGH
		var flat := 0.0
		var hidden := 0.0
		var covered := 0
		for k in [-12.0, -HALF, -6.0, -3.0, 0.0, 3.0, 6.0, HALF, 12.0]:
			var spot: Vector2 = at_point.call(clampf(c + k, 0.0, total))
			var ground: float = sk.elev_at(spot.x, spot.y)
			flat = maxf(flat, absf(ground - level))
			var cut := false
			for i in range(1, 24):
				var u := i / 24.0
				var q := eye.lerp(spot, u)
				var soil: float = sk.elev_at(q.x, q.y)
				# il suolo non deve arrivare vicino alla linea di vista, ne' fare da quinta in primo piano
				hidden = maxf(hidden, soil - lerpf(high, ground, u) * 0.5 - (level + 0.5) * 0.5)
				cut = cut or (u < 0.95 and soil > lerpf(high, ground + 0.4, u))
			if cut and absf(k) <= HALF:
				covered += 1
		# un punto della piazza che non si vede conta piu' di ogni altra cosa
		cost += flat * 1.5 + maxf(0.0, hidden) + covered * 4.0
	return cost


static func begin(m) -> bool:
	var spec := road_spec(m)
	return not spec.is_empty() and m.side_run_start(0.0, spec)


func setup(p: SidePlay) -> void:
	play = p
	fx = TuonoFx.new(p)
	rig.play = p
	rig.center = p.x
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/duello.json"))
	for key: String in raw:
		rig.poses[key] = rig._compile(raw[key])
	start = p.x
	hero = _figure(str(Disegni.CLASSI.get(str(p.main.player.cls), "eroe")), "KILGORE")
	hero.x = start
	_build_heart()
	_build_lights()
	heart_x = start - 2.0
	_place(0.0)


func _figure(scene: String, nm: String) -> Duello.Fighter:
	rig.center = start
	var f := rig._fighter(scene, nm)
	# di notte le figure si perdono: la luce da cinema dei disegni, ma calda e tenue, col riverbero dei forni
	for mi: MeshInstance3D in f.meshes:
		var mat := mi.material_override as ShaderMaterial
		if mat != null and mat.shader != null and mat.shader.resource_path.ends_with("disegno.gdshader"):
			mat.set_shader_parameter("dramma", 1.25 if nm == "KILGORE" else 0.85)
			mat.set_shader_parameter("filo", Vector3(4.0, 1.7, 0.5))
	return f


## chiaroscuro delle fonderie: piu' contrasto, meno luce ambiente e pozze di luce di forno che sfarfallano lungo la strada
const FORGE_STEP := 15.0
var forge_lights: Array[OmniLight3D] = []


func _build_lights() -> void:
	play.sk.photo(1.5, 0.78)
	for i in 4:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.5, 0.16) if i % 2 == 0 else Color(1.0, 0.38, 0.1)
		l.light_energy = 33.0
		l.omni_range = 13.0
		l.shadow_enabled = i < 2
		l.shadow_normal_bias = 2.0
		l.shadow_bias = 0.3
		play.sk.vp.add_child(l)
		forge_lights.append(l)


func _step_lights() -> void:
	if forge_lights.is_empty():
		return
	var base := floorf(hero.x / FORGE_STEP)
	for i in forge_lights.size():
		var slot := (base + float(i) - 1.0) * FORGE_STEP + 7.0 + (i % 2) * 3.0
		var l := forge_lights[i]
		l.position = play.node_pos(slot, 2.4 + float(i % 3) * 0.8, 1.6)
		l.light_energy = 28.0 + 10.0 * sin(clock * (7.0 + i * 1.7) + slot) + 4.0 * sin(clock * 23.0 + i)
	# un freddo da dietro l'eroe, per staccarlo dal fondo rosso
	var rim := forge_lights[0]
	rim.light_color = Color(1.0, 0.5, 0.16)


## il carretto (scenes/scorrimento/carretto.tscn) col cuore del motore sopra (scenes/carico/cuore.tscn)
func _build_heart() -> void:
	heart = play._prop("carretto")
	# il materiale degli oggetti, fermo alla sua quota (quello delle figure muoverebbe i pezzi come arti)
	heart_mat = play.sk.mat_prop.duplicate() as ShaderMaterial
	heart_mat.set_shader_parameter("ground_follow", 0.0)
	heart_mat.set_shader_parameter("floor_min", 0.3)
	heart_mat.set_shader_parameter("side_cut_exempt", 1.0)
	SceneBake.live_materials(heart, {"prop": heart_mat})
	var h: Node3D = (load(Cargo.SCENE) as PackedScene).instantiate()
	SceneBake.live_materials(h, {"prop": heart_mat})
	(h.get_node("Luce") as OmniLight3D).light_energy *= 0.35
	h.position = Vector3(0, 1.05, 0)
	h.scale = Vector3.ONE * 0.8
	heart.add_child(h)
	core = h.get_node("Nucleo")


func shutdown() -> void:
	play.sk.photo(1.0, 1.0)
	for l: OmniLight3D in forge_lights:
		if is_instance_valid(l):
			l.queue_free()
	forge_lights.clear()
	foes.clear()
	things.clear()
	fx.shutdown()


## quanto manca: per l'obiettivo
func left() -> int:
	return int(maxf(0.0, start + float(ARENE[ARENE.size() - 1]["at"]) - hero.x))


func locked() -> bool:
	return group >= 0 and arena < ARENE.size()


func arena_x() -> float:
	return minf(start + float(ARENE[mini(arena, ARENE.size() - 1)]["at"]), play.length - HALF)


func boss() -> Foe:
	for e: Foe in foes:
		if e.kind == "tuono":
			return e
	return null


# ------------------------------------------------------------------ i comandi
func _input() -> Dictionary:
	var out := {"x": 0.0, "z": 0.0, "jump": false, "attack": false, "heavy": false, "dodge": false, "spell1": false, "spell2": false}
	if play.use_auto:
		out.merge(play.auto, true)
		for k in ["jump", "attack", "heavy", "dodge", "spell1", "spell2"]:
			play.auto[k] = false
		return out
	var p: Player = play.main.player
	# la barra spaziatrice qui salta: non deve anche colpire
	out["attack"] = p.act("attack") and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or not Input.is_physical_key_pressed(KEY_SPACE))
	out["heavy"] = p.act("heavy")
	out["x"] = Input.get_axis("move_left", "move_right")
	out["z"] = Input.get_axis("move_up", "move_down")
	out["jump"] = play._jump_pressed()
	out["dodge"] = p.act("dash")
	out["spell1"] = p.act("spell1")
	out["spell2"] = p.act("spell2")
	return out


# ------------------------------------------------------------------ il passo
func step(dt: float) -> void:
	clock += dt
	rig.clock = clock
	_step_lights()
	var p: Player = play.main.player
	if fine != "":
		fine_t -= dt
		if fine_t <= 0.0:
			if fine == "vinto":
				play.over = "won"
				play.over_t = 0.1
				return
			_again()
	if hit_stop > 0.0:
		hit_stop -= dt
		_place(0.0)
		return
	var inp := _input() if fine == "" or fine == "vinto" else {}
	if fine == "" and p.drink_t <= 0.0 and not play.use_auto:
		p.tick_flask(dt)
	elif p.drink_t > 0.0:
		p.tick_flask(dt)
	_step_hero(dt, inp)
	_step_spell(dt)
	if fine == "":
		_step_arena(dt)
		for e: Foe in foes.duplicate():
			_step_foe(e, dt)
		_step_things(dt)
	_step_heart(dt)
	_place(dt)
	fx.step(dt)


func _step_hero(dt: float, inp: Dictionary) -> void:
	var f := hero
	var p: Player = play.main.player
	f.flash = maxf(0.0, f.flash - dt)
	var air := f.h > 0.0 or f.vh > 0.0
	if air:
		f.vh -= GRAVITY * dt
		if f.move == "schianto":
			f.vh = 0.0 if f.t < 0.14 else minf(f.vh, float(Duello.MOVES["schianto"]["drop"]))
		f.h = maxf(0.0, f.h + f.vh * dt)
		if f.h <= 0.0:
			f.vh = 0.0
			if f.move == "volo":
				f.move = ""
			elif f.move == "schianto":
				_hero_slam()
				f.move = ""
	f.vx = 0.0
	if fine == "giu":
		f.down = 1.0
		return
	if f.stun > 0.0:
		f.stun -= dt
		return
	if f.move != "":
		var m: Dictionary = Duello.MOVES[f.move]
		f.t += dt
		if f.move == "scivola":
			f.x += f.face * ROLL * dt * clampf(1.4 - f.t * 2.6, 0.2, 1.0)
		elif m.has("hit"):
			_hero_hits(m)
		if f.move == "presa":
			_hero_grab()
		if inp.get("attack", false) and m.has("next") and f.t >= float(m.get("from", 0.1)):
			_start(f, str(m["next"]))
			play.main.snd("swing")
			fx.slash(f.x, z, f.face, f.move == "pugno2")
		elif inp.get("heavy", false) and f.move == "calcio" and f.t >= 0.13:
			_start(f, "montante")          # calcio e subito il montante
			play.main.snd("swing")
			fx.slash(f.x, z, f.face, true)
		elif f.t >= float((m["k"] as Array).back()[0]) and f.move != "schianto":
			f.move = ""
	var free := f.move == "" or f.move == "volo"
	if free:
		var mx := clampf(float(inp.get("x", 0.0)), -1.0, 1.0)
		var mz := clampf(float(inp.get("z", 0.0)), -1.0, 1.0)
		if p.drink_t > 0.0:
			mx *= 0.35
			mz *= 0.35
		f.x += mx * WALK * dt
		z += mz * WALK * 0.6 * dt
		if absf(mx) > 0.2 and f.move == "":
			f.face = signf(mx)
		var pace := maxf(absf(mx), absf(mz))
		if pace > 0.2 and f.h <= 0.0:
			f.vx = pace * WALK
			f.walk += dt * 11.0
	if f.move == "" and inp.get("jump", false) and f.h <= 0.0:
		f.vh = JUMP
		play.main.snd("roll")
	elif inp.get("dodge", false) and f.h <= 0.0 and f.move != "scivola":
		_start(f, "scivola")
		p.inv = maxf(p.inv, 0.38)
		play.main.snd("roll")
	elif f.move == "" or (f.move == "volo" and f.h > 0.4):
		var att: bool = inp.get("attack", false)
		var hvy: bool = inp.get("heavy", false)
		if f.h > 0.0:
			if hvy:
				_start(f, "schianto")      # dall'alto: sospeso, poi giu' come un maglio
				play.main.snd("swing")
			elif att and f.move == "":
				_start(f, "volo")
				play.main.snd("swing")
		elif att and hvy:
			_start(f, "presa")
			play.main.snd("swing")
		elif att:
			_start(f, "pugno1")
			play.main.snd("swing")
			fx.slash(f.x, z, f.face, false)
		elif hvy:
			_start(f, "calcio")
			play.main.snd("swing")
	for slot in 2:
		if inp.get("spell%d" % (slot + 1), false):
			_cast(slot)
	# dentro la strada e, se si combatte, dentro la piazza
	var lo := maxf(start - 2.0, play.road.start_s / Game.TS - 2.0)
	var hi := play.length - 1.5
	if locked():
		lo = arena_x() - HALF
		hi = arena_x() + HALF
	f.x = clampf(f.x, lo, hi)
	z = clampf(z, -DEEP, DEEP)


func _start(f: Duello.Fighter, move: String) -> void:
	f.move = move
	f.t = 0.0
	f.hits = {}


const HERO_DMG := {"pugno1": 11.0, "pugno2": 12.0, "bastone": 20.0, "calcio": 15.0, "montante": 17.0, "volo": 13.0, "schianto": 22.0}
const HERO_KNOCK := ["bastone", "montante", "schianto"]       # mandano a terra gli scagnozzi


func _hero_hits(m: Dictionary) -> void:
	if m.get("grab", false):
		return
	var live := false
	for w: Array in m["hit"]:
		if hero.t >= float(w[0]) and hero.t <= float(w[1]):
			live = true
	if not live:
		return
	var move := hero.move
	var heavy: bool = HERO_KNOCK.has(move)
	var dmg: float = HERO_DMG.get(move, 10.0)
	for e: Foe in foes:
		if hero.hits.has(e):
			continue
		var dx := (e.f.x - hero.x) * hero.face
		var reach: float = float(m["reach"]) + (0.35 if e.kind == "tuono" else 0.1)
		if dx > -0.3 and dx < reach and absf(e.z - z) < 0.6 and absf(e.f.h - hero.h) < 1.7:
			hero.hits[e] = true
			if _hurt_foe(e, dmg, hero.face * float(m.get("push", 4.0)), heavy):
				hit_stop = float(m.get("stop", 0.06))
				play.shake = maxf(play.shake, 0.55 if heavy else 0.22)
				var p: Player = play.main.player
				p.mana = minf(p.max_mana, p.mana + p.max_mana * 0.03)
				if e.state == "giu" and e.kind != "tuono":
					# i colpi pesanti mandano lo scagnozzo in aria e lo fanno strisciare: il montante lo lancia in alto
					e.f.vh = 12.5 if move == "montante" else (9.0 if move == "schianto" else 7.5)
					e.vx = hero.face * (1.2 if move == "montante" else 5.5)
					play.burst(e.f.x, 1.0, Color(0.9, 0.85, 0.75, 0.3), 5, 0.8, 0.1)
				elif move == "calcio" or move == "pugno2":
					play.burst(e.f.x, 1.2, Color(0.9, 0.85, 0.75, 0.3), 4, 0.7, 0.09)


## la presa: chi sta davanti e' afferrato e scagliato lontano (Tuono regge e non si lascia prendere)
func _hero_grab() -> void:
	if hero.t < 0.07 or hero.t > 0.13:
		return
	for e: Foe in foes:
		if hero.hits.has(e) or e.kind == "tuono" or e.state in ["giu", "morto", "entra"]:
			continue
		var dx := (e.f.x - hero.x) * hero.face
		if dx > -0.3 and dx < 1.5 and absf(e.z - z) < 0.6 and e.f.h < 1.0:
			hero.hits[e] = true
			_hurt_foe(e, 18.0, hero.face * 9.0, true)
			e.f.vh = 8.5
			e.vx = hero.face * 9.0
			hit_stop = 0.12
			play.shake = maxf(play.shake, 0.9)
			play.burst(e.f.x, 1.0, Color(0.9, 0.85, 0.75, 0.3), 8, 1.0, 0.12)
			return


## lo schianto tocca terra: un'onda attorno all'eroe che scaglia via chi e' vicino
func _hero_slam() -> void:
	play.shake = maxf(play.shake, 1.1)
	play.main.snd("slam")
	play.burst(hero.x, 0.3, Color(0.7, 0.65, 0.6, 0.3), 10, 1.2, 0.14)
	play.burst(hero.x, 0.2, Color(0.4, 0.3, 0.22), 10, 1.2, 0.16)
	for e: Foe in foes:
		if e.state in ["giu", "morto", "entra", "salto"]:
			continue
		if absf(e.f.x - hero.x) < 2.3 and absf(e.z - z) < 1.0 and e.f.h < 0.8:
			var away := 1.0 if e.f.x >= hero.x else -1.0
			_hurt_foe(e, 14.0 if e.kind != "tuono" else 12.0, away * 6.0, e.kind != "tuono")
			if e.state == "giu":
				e.f.vh = 9.0
				e.vx = away * 5.0


func _hurt_foe(e: Foe, dmg: float, push: float, knock: bool) -> bool:
	if e.state in ["giu", "morto", "entra"] or (e.kind == "tuono" and e.state == "salto"):
		return false
	var f := e.f
	f.hp -= dmg
	f.flash = 0.12
	play.burst(f.x, f.h + 1.2, Color(1.0, 0.9, 0.6, 0.3), 4, 0.7, 0.09)
	play.main.snd("hit")
	if e.kind == "tuono":
		e.hurt_sum += dmg * (1.4 if knock else 1.0)
		if f.hp > 0.0 and e.hurt_sum < POISE:
			return true                      # regge: si scompone solo dopo una serie di colpi
		e.hurt_sum = 0.0
		if f.hp > 0.0:
			_rest_move(e)
			e.state = "male"
			e.t = 0.4
			f.stun = 0.4
			return true
	_rest_move(e)
	if f.hp <= 0.0 or knock:
		e.state = "giu"
		e.t = 0.9 if e.kind == "tuono" else 1.1
		e.vx = push
		f.vh = 5.0 if e.kind == "tuono" else 7.0
		f.h = maxf(f.h, 0.01)
		f.down = 9.0
	else:
		e.state = "male"
		e.t = 0.3
		f.stun = 0.3
		f.react = "colpito"
		f.x += push * 0.06
	return true


func _rest_move(e: Foe) -> void:
	e.f.move = ""
	e.spin = 0.0


static var hits_taken := 0


func _hurt_hero(dmg: float, from_x: float) -> void:
	var p: Player = play.main.player
	if p.inv > 0.0 or fine != "":
		return
	hits_taken += 1
	p.hp = maxf(1.0 if p.hp > dmg * p.max_hp / 100.0 else 0.0, p.hp - dmg * p.max_hp / 100.0)
	p.inv = 0.6
	p.drink_t = 0.0
	hero.flash = 0.25
	hero.stun = 0.34
	hero.react = "colpito"
	_rest_move_hero()
	hero.x += -0.5 if hero.x < from_x else 0.5
	play.shake = maxf(play.shake, 0.8)
	play.main.snd("hurt")
	if p.hp <= 0.0:
		fine = "giu"
		fine_t = DOWN_TIME
		play.main.say("KILGORE E' A TERRA")


func _rest_move_hero() -> void:
	hero.move = ""
	spell = ""


# ------------------------------------------------------------------ le magie: grandi, a tutto campo, costano
func _spell_kind(slot: int) -> String:
	var id := str(play.main.player.spells[slot])
	if id in ["nova", "gelo", "fulmine"]:
		return id
	return "fulmine" if slot == 0 else "nova"


func _cast(slot: int) -> void:
	var p: Player = play.main.player
	if spell != "" or hero.h > 0.0 or hero.move == "scivola" or fine != "":
		return
	var cost: float = p.max_mana * SPELL_COST
	if p.mana < cost:
		play.main.say("MANA INSUFFICIENTE")
		return
	p.mana -= cost
	spell = _spell_kind(slot)
	spell_t = 0.0
	spell_done = false
	p.inv = maxf(p.inv, 1.0)
	_start(hero, spell)
	play.main.snd("laser_charge")


func _step_spell(dt: float) -> void:
	if spell == "":
		return
	spell_t += dt
	if not spell_done and spell_t > 0.28:
		spell_done = true
		play.shake = maxf(play.shake, 1.2)
		for e: Foe in foes:
			if absf(e.f.x - hero.x) > 13.0:
				continue
			var way := signf(e.f.x - hero.x)
			match spell:
				"fulmine":
					_bolt(e.f.x, e.z)
					_hurt_foe(e, 45.0 if e.kind == "tuono" else 60.0, way * 4.0, true)
				"nova":
					if absf(e.f.x - hero.x) < 6.0:
						_hurt_foe(e, 60.0 if e.kind == "tuono" else 44.0, way * 8.0, true)
				"gelo":
					if e.state != "entra":
						e.f.frozen = 1.4 if e.kind == "tuono" else 3.0
						e.f.hp -= 6.0
		if spell == "nova":
			things.append({"kind": "fuoco", "x": hero.x, "z": z, "r": 0.5})
		elif spell == "gelo":
			for i in 40:
				play.burst(hero.x + randf_range(-9.0, 9.0), randf_range(1.0, 4.0), Color(0.75, 0.9, 1.0, 0.4), 1, 0.3, 0.1)
		play.main.snd("boom_big" if spell == "nova" else "thunder")
	if spell_t > 0.7:
		spell = ""


func _bolt(at: float, depth: float) -> void:
	var y := 0.4
	var shift := 0.0
	while y < 9.0:
		var n := play._cube_node(Vector3(0.17, 0.34, 0.17), Color(0.9, 0.96, 1.0, 0.1))
		n.position = play.node_pos(at + shift, y, -depth)
		play.flashes.append({"node": n, "t": 0.22, "full": 0.22})
		y += 0.3
		shift = clampf(shift + randf_range(-0.28, 0.28), -0.7, 0.7)


# ------------------------------------------------------------------ le piazze
func _step_arena(dt: float) -> void:
	if arena >= ARENE.size():
		return
	var a: Dictionary = ARENE[arena]
	if group == -1:
		if hero.x > arena_x() - HALF * 0.35:
			group = 0
			wait = 0.4
		return
	wait -= dt
	if not foes.is_empty() or wait > 0.0:
		return
	if a.get("boss", false):
		if group == 0:
			_spawn_boss()
			group = 1
	elif group < (a["gruppi"] as Array).size():
		var list: Array = a["gruppi"][group]
		for i in list.size():
			_spawn(str(list[i]), -1.0 if i % 2 == 1 else 1.0, i)
		group += 1
		wait = 0.7
	else:
		arena += 1
		group = -1
		play.main.snd("page")


func _spawn(kind: String, side: float, i: int) -> void:
	var d: Dictionary = TIPI[kind]
	var e := Foe.new()
	e.kind = kind
	e.f = _figure(str(d["fig"]), kind)
	e.f.hp = d["hp"]
	e.f.max_hp = d["hp"]
	e.f.x = clampf(arena_x() + side * (HALF + 2.0 + float(i) * 0.9), 1.0, play.length - 1.0)
	e.f.face = -side
	e.z = randf_range(-DEEP, DEEP)
	e.t = randf()
	e.at_heart = i % 4 == 3
	foes.append(e)


func _spawn_boss() -> void:
	var e := Foe.new()
	e.kind = "tuono"
	e.f = _figure("furia_tuono", "TUONO")
	e.f.hp = BOSS_HP
	e.f.max_hp = BOSS_HP
	e.f.x = minf(arena_x() + 5.0, play.length - 2.0)
	e.f.face = -1.0
	e.f.h = 8.0
	e.state = "entra"
	e.t = 2.0
	foes.append(e)
	play.shake = 1.5
	play.main.snd("roar")
	fx.strike(e.f.x, e.z)
	fx.strike(e.f.x - 2.6, e.z - 0.8, 0.22)
	fx.strike(e.f.x + 2.2, e.z + 0.6, 0.4)


func _again() -> void:
	for e: Foe in foes:
		play._free(e.f.node)
	foes.clear()
	for t: Dictionary in things:
		if t.has("node"):
			play._free(t["node"])
	things.clear()
	fx.clear()
	var p: Player = play.main.player
	p.hp = p.max_hp
	p.mana = p.max_mana
	p.flasks = p.max_flasks
	p.inv = 1.5
	heart_hp = 100.0
	hero.x = maxf(start, arena_x() - HALF - 3.0)
	hero.down = 0.0
	hero.stun = 0.0
	hero.move = ""
	hero.h = 0.0
	z = 0.0
	heart_x = hero.x - 2.0
	group = -1
	fine = ""


# ------------------------------------------------------------------ i nemici
func _step_foe(e: Foe, dt: float) -> void:
	var f := e.f
	f.flash = maxf(0.0, f.flash - dt)
	if f.frozen > 0.0:
		f.frozen -= dt
		return
	e.t -= dt
	f.vx = 0.0
	if f.h > 0.0 or f.vh > 0.0:
		f.vh -= GRAVITY * 0.75 * dt
		f.h = maxf(0.0, f.h + f.vh * dt)
		if e.state == "giu":
			f.x += e.vx * dt
		elif e.state == "salto":
			f.x += e.vx * dt
			e.z = move_toward(e.z, e.land.y, 3.0 * dt)
		if f.h <= 0.0:
			f.vh = 0.0
			if e.state == "salto":
				_land(e)
	if e.state == "giu":
		if e.t <= 0.0 and f.h <= 0.0:
			f.down = 0.0
			if f.hp <= 0.0:
				e.state = "morto"
				e.t = 0.7
				f.down = 9.0
				if e.kind == "tuono":
					_boss_falls(e)
				elif randf() < 0.3:
					_drop_flask(f.x, e.z)
			else:
				e.state = "va"
				e.t = 0.5
		return
	if e.state == "morto":
		f.down = 9.0
		f.gone = 1.0 if int(e.t * 16.0) % 2 == 0 else 0.0
		if e.t <= 0.0:
			play.burst(f.x, 0.4, Color(0.18, 0.12, 0.1), 8, 0.8)
			play._free(f.node)
			foes.erase(e)
		return
	if e.state == "male":
		if e.t <= 0.0:
			e.state = "va"
			f.stun = 0.0
		return
	if e.kind == "tuono":
		_step_boss(e, dt)
	else:
		_step_grunt(e, dt)
	f.x = clampf(f.x, 0.5, play.length - 0.5)
	e.z = clampf(e.z, -DEEP, DEEP)


func _walk_to(e: Foe, tx: float, tz: float, speed: float, dt: float) -> void:
	var way := Vector2(tx - e.f.x, tz - e.z)
	if way.length() < 0.12:
		return
	var step_v := way.normalized() * speed * dt
	e.f.x += step_v.x
	e.z += step_v.y * 0.7
	e.f.vx = speed
	e.f.walk += dt * (6.0 + speed * 1.6)


func _step_grunt(e: Foe, dt: float) -> void:
	var f := e.f
	var d: Dictionary = TIPI[e.kind]
	var heart_target: bool = e.at_heart and heart_hp > 0.0
	var bx: float = heart_x if heart_target else hero.x
	var bz: float = 0.0 if heart_target else z
	var dx := bx - f.x
	var thrower := e.kind == "fonditore"
	if e.state == "carica":
		# il colpo caricato: il braccio resta indietro, poi parte
		var move := "lame" if thrower else "taglio"
		var hold: float = 0.38 if thrower else 0.24
		if e.t > 0.0:
			f.t = hold * clampf(1.0 - e.t / float(d["carica"]), 0.0, 1.0)
			return
		f.move = move
		f.t += dt
		if not e.struck and f.t >= (0.46 if thrower else 0.29):
			e.struck = true
			if thrower:
				_throw(f.x, e.z, f.face)
			elif absf(dx) < float(d["reach"]) + 0.2 and absf(e.z - bz) < 0.55:
				if heart_target:
					heart_hp = maxf(0.0, heart_hp - float(d["danno"]) * 0.7)
					play.shake = maxf(play.shake, 0.4)
					play.main.snd("hit")
				elif hero.h < 1.0:
					_hurt_hero(float(d["danno"]), f.x)
		if f.t >= (0.9 if thrower else 0.5):
			f.move = ""
			e.state = "va"
			e.t = float(d["pausa"]) * randf_range(0.6, 1.3)
		return
	f.face = 1.0 if dx > 0.0 else -1.0
	var busy := 0
	for o: Foe in foes:
		if o != e and o.kind != "tuono" and o.state == "carica":
			busy += 1
	var tx: float = bx - f.face * (6.0 if thrower else float(d["reach"]) - 0.2)
	var tz := bz
	# pochi alla volta addosso: gli altri girano attorno
	if busy >= 3 and not thrower:
		tx = bx - f.face * 3.0
		tz = bz + (1.1 if e.get_instance_id() % 2 == 0 else -1.1)
	# mai fuori dalla piazza: la' non lo si potrebbe raggiungere
	tx = clampf(tx, arena_x() - HALF + 0.6, arena_x() + HALF - 0.6)
	_walk_to(e, tx, tz, float(d["vel"]), dt)
	if e.t <= 0.0 and absf(e.z - bz) < 0.45 and absf(dx) < float(d["reach"]) + 0.1 and (busy < 3 or thrower):
		e.state = "carica"
		e.t = d["carica"]
		e.struck = false
		_start(f, "lame" if thrower else "taglio")


# ------------------------------------------------------------------ Tuono
## lama curva (due colpi, tre se infuriato), capriola con l'onda d'urto (si salta), urlo di tuono lungo la sua riga
## (ci si sposta in profondita')
func _step_boss(e: Foe, dt: float) -> void:
	var f := e.f
	var dx := hero.x - f.x
	var angry := f.hp < f.max_hp * 0.6
	if angry and not e.angry:
		e.angry = true
		play.shake = 1.4
		play.main.snd2("tuono_furia", "roar")
		fx.shock(f.x, e.z, 0.7)
		fx.strike(f.x, e.z)
		_spawn("fabbro", 1.0, 0)
		_spawn("fabbro", -1.0, 1)
		_spawn("mantice", 1.0, 2)
	if e.state == "entra":
		e.spin += dt * 13.0 if f.h > 0.0 else 0.0
		if f.h <= 0.0:
			if e.spin > 0.0:
				fx.shock(f.x, e.z)          # tocca terra: solo scena, non colpisce
				play.shake = 1.5
				play.main.snd2("tuono_entrata", "slam")
			e.spin = 0.0
		if e.t <= 0.0 and f.h <= 0.0:
			e.state = "va"
			e.t = 0.8
		return
	if e.state == "salto":
		e.spin += dt * 14.0
		return
	f.x = clampf(f.x, arena_x() - HALF, arena_x() + HALF)
	match e.state:
		"va":
			f.face = 1.0 if dx > 0.0 else -1.0
			_walk_to(e, hero.x - f.face * 1.4, z, 3.4 if angry else 2.7, dt)
			if e.t > 0.0:
				return
			var r := randf()
			if absf(dx) < 2.0 and absf(e.z - z) < 0.6 and r < 0.6:
				e.state = "lama"
				e.t = 0.3 if angry else 0.42
				e.hits_left = 4 if angry else 3
				e.struck = false
				_start(f, "taglio")
			elif r < 0.8:
				e.state = "salto"
				e.struck = false
				f.vh = 10.5
				f.h = 0.01
				var air := 2.0 * 10.5 / (GRAVITY * 0.75)
				e.land = Vector2(clampf(hero.x, arena_x() - HALF, arena_x() + HALF), z)
				e.vx = (e.land.x - f.x) / air
				fx.landing(e.land.x, e.land.y, air)
				fx.spin(e)
				play.main.snd2("tuono_salto", "roll")
			else:
				e.state = "urlo"
				e.t = 0.6 if angry else 0.8
				_start(f, "lame")
				fx.charge(e, e.t)
				play.main.snd2("tuono_carica_onda", "laser_charge")
		"lama":
			var hold := 0.24 if f.move == "taglio" else 0.13
			if e.t > 0.0:
				f.t = hold * clampf(1.0 - e.t / 0.45, 0.0, 1.0)
				return
			f.t += dt
			if not e.struck and f.t >= hold + 0.05:
				e.struck = true
				play.main.snd2("tuono_fendente", "swing")
				fx.slash(f.x, e.z, f.face, f.move == "rovescio")
				if absf(dx) < 2.2 and dx * f.face > -0.3 and absf(e.z - z) < 0.65 and hero.h < 1.3:
					_hurt_hero(17.0 if angry else 14.0, f.x)
			if f.t >= hold + 0.16:
				e.hits_left -= 1
				if e.hits_left > 0:
					_start(f, "rovescio" if f.move == "taglio" else "taglio")
					e.struck = false
					e.t = 0.22
					f.x += f.face * 0.6
				else:
					f.move = ""
					e.state = "fiato"
					e.t = 0.4 if angry else 0.6
					if randf() < 0.4:
						e.t = 0.05          # a volte nessuna pausa: dal fendente subito alla capriola
		"urlo":
			if e.t > 0.0:
				f.t = 0.38
				return
			f.t += dt
			if f.move != "" and f.t >= 0.46:
				var wave := {"kind": "onda", "x": f.x + f.face * 0.8, "z": e.z, "v": f.face * 13.0, "from": f.x, "done": false}
				things.append(wave)
				fx.wave(wave, f.face)
				play.shake = 1.2
				play.main.snd2("tuono_onda", "boom_big")
				f.move = ""
				e.state = "fiato"
				e.t = 0.75
		"fiato":
			if e.t <= 0.0:
				e.state = "va"
				e.t = 0.2 if angry else 0.45


func _land(e: Foe) -> void:
	e.spin = 0.0
	e.state = "fiato"
	e.t = 0.9
	play.shake = 1.5
	play.main.snd2("tuono_atterraggio", "slam")
	play.burst(e.f.x, 0.2, Color(0.2, 0.16, 0.13), 8, 1.2, 0.16)
	fx.shock(e.f.x, e.z)
	things.append({"kind": "anello", "x": e.f.x, "z": e.z, "r": 0.5, "done": false})


func _boss_falls(e: Foe) -> void:
	fine = "vinto"
	fine_t = 3.2
	play.shake = 2.0
	play.main.snd2("tuono_morte", "boom_big")
	fx.shock(e.f.x, e.z, 1.2)
	for i in 5:
		fx.strike(e.f.x + randf_range(-1.2, 1.2), e.z, i * 0.28)
	play._free(e.f.node)
	for o: Foe in foes:
		play.burst(o.f.x, 0.6, Color(0.2, 0.14, 0.1), 8)
		play._free(o.f.node)
	foes.clear()
	for t: Dictionary in things:
		if t.has("node"):
			play._free(t["node"])
	things.clear()
	play.main.say("TUONO SI DISSOLVE NEL FRAGORE: IL CUORE E' SALVO")
	play.main.snd("level")


# ------------------------------------------------------------------ cio' che vola
func _throw(at: float, depth: float, way: float) -> void:
	var n := play._cube_node(Vector3(0.38, 0.32, 0.32), Color(1.0, 0.55, 0.15, 0.2))
	things.append({"kind": "tizzone", "x": at, "z": depth, "v": way * 6.5, "from": at, "node": n})
	play.main.snd("swing")


func _drop_flask(at: float, depth: float) -> void:
	var n := play._cube_node(Vector3(0.28, 0.42, 0.28), Color(0.35, 0.8, 1.0, 0.45))
	things.append({"kind": "fiala", "x": at, "z": depth, "node": n})


func _step_things(dt: float) -> void:
	var p: Player = play.main.player
	for t: Dictionary in things.duplicate():
		var gone := false
		match str(t["kind"]):
			"tizzone", "onda":
				t["x"] = float(t["x"]) + float(t["v"]) * dt
				var wave: bool = t["kind"] == "onda"
				var high := 1.1 if wave else 1.3
				if not wave:
					var node: Node3D = t["node"]
					node.position = play.node_pos(t["x"], high, -float(t["z"]))
					node.rotation.y = atan2(-play.road.heading(float(t["x"]) * Game.TS).y, play.road.heading(float(t["x"]) * Game.TS).x)
					node.rotation.z += dt * 9.0
					if randf() < dt * 14.0:
						play.burst(t["x"], high, Color(1.0, 0.4, 0.1, 0.3), 1, 0.2, 0.09)
				elif randf() < dt * 16.0:
					play.burst(t["x"], 0.15, Color(0.2, 0.16, 0.13), 1, 0.9, 0.14)
				if not t.get("done", false) and absf(float(t["x"]) - hero.x) < 0.6 and absf(float(t["z"]) - z) < (0.75 if wave else 0.45) and (wave or hero.h < 1.2):
					t["done"] = true
					_hurt_hero(18.0 if wave else 8.0, t["from"])
					gone = not wave
				if absf(float(t["x"]) - float(t["from"])) > (15.0 if wave else 10.0):
					gone = true
			"anello", "fuoco":
				var fire: bool = t["kind"] == "fuoco"
				t["r"] = float(t["r"]) + (11.0 if fire else 7.0) * dt
				var r: float = t["r"]
				# l'anello di Tuono lo disegna tuono_fx.gd; qui restano le fiamme della nova di Kilgore
				for i in (9 if fire else 0):
					var a := randf() * TAU
					play.burst(float(t["x"]) + cos(a) * r, 0.7, Color(1.0, 0.5, 0.12, 0.25), 1, 0.15, 0.2)
				if not fire and not t["done"] and absf(Vector2(hero.x - float(t["x"]), (z - float(t["z"])) * 2.2).length() - r) < 0.45 and hero.h < 0.55:
					t["done"] = true
					_hurt_hero(14.0, t["x"])
				if r > (6.0 if fire else 4.4):
					gone = true
			"fiala":
				var n: Node3D = t["node"]
				n.position = play.node_pos(t["x"], 0.45 + sin(clock * 4.0) * 0.1, -float(t["z"]))
				n.rotation.y += dt * 2.0
				if absf(float(t["x"]) - hero.x) < 0.7 and absf(float(t["z"]) - z) < 0.5:
					p.mana = minf(p.max_mana, p.mana + p.max_mana * 0.25)
					p.hp = minf(p.max_hp, p.hp + p.max_hp * 0.12)
					play.main.snd("drink")
					gone = true
		if gone:
			t["spenta"] = true
			if t.has("node"):
				play._free(t["node"])
			things.erase(t)


# ------------------------------------------------------------------ il cuore e il disegno
func _step_heart(dt: float) -> void:
	# segue Kilgore sul carretto; nelle piazze entra, si ferma dove si vede e va difeso
	if fine == "":
		var to := maxf(heart_x, hero.x - 2.4)
		if group >= 0:
			to = arena_x() - HALF * 0.55
		heart_x = move_toward(heart_x, to, (WALK + 1.0) * dt)
	if heart_hp <= 0.0 and fine == "":
		fine = "rotto"
		fine_t = DOWN_TIME
		play.main.say("IL CUORE DEL CARRO E' SPEZZATO")
		play.main.snd("boom_big")


func _place(dt: float) -> void:
	var p: Player = play.main.player
	var road := play.road
	play.x = hero.x
	play.h = hero.h
	play.face = hero.face
	road.s = hero.x * Game.TS
	road.facing = hero.face
	p.position = road.point(road.s)
	p.face = road.heading(road.s) * hero.face
	p.aim_world = p.position + p.face * 80.0
	p.kb = Vector2.ZERO
	p.spr.visible = false
	play.reticle.visible = false
	hero.gone = 1.0 if p.inv > 0.0 and hero.flash > 0.0 and int(clock * 20.0) % 2 == 0 else 0.0
	_draw(hero, z, 1.0, 0.0, dt)
	for e: Foe in foes:
		_draw(e.f, e.z, 1.2 if e.kind == "tuono" else float(TIPI[e.kind]["size"]), e.spin, dt)
	for key: String in ["curve", "fade_a", "fade_b", "boost", "sat_k", "patt"]:
		var value: Variant = play.sk.mat_prop.get_shader_parameter(key)
		if value != null:
			heart_mat.set_shader_parameter(key, value)
	var beat := 1.0 + 0.16 * pow(absf(sin(clock * 4.2)), 6.0)
	core.scale = Vector3.ONE * beat
	var way := road.heading(heart_x * Game.TS)
	heart.position = play.node_pos(heart_x, 0.0, 0.2)
	heart.rotation.y = atan2(-way.y, way.x)


func _draw(f: Duello.Fighter, depth: float, size: float, spin: float, dt: float) -> void:
	rig.center = f.x
	rig._pose(f, dt)
	f.node.position = play.node_pos(f.x, f.h, -depth)
	if size != 1.0:
		f.node.basis = f.node.basis.scaled(Vector3.ONE * size)
	if spin != 0.0:
		# la capriola gira attorno alla pancia, non ai piedi
		f.fig.rotation.x = spin
		var c := Vector3(0, 0.8, 0)
		f.fig.position = c - Basis.from_euler(f.fig.rotation) * c
	else:
		f.fig.position.x = 0.0
		f.fig.position.z = 0.0
	# gelati o appena colpiti: un velo sopra
	var veil := Color(0, 0, 0, 0)
	if f.frozen > 0.0:
		veil = Color(0.45, 0.75, 1.0, 0.45)
	elif f.flash > 0.0:
		veil = Color(1.0, 0.9, 0.7, 0.5)
	f.overlay.albedo_color = veil
	for mi: MeshInstance3D in f.meshes:
		mi.material_overlay = f.overlay if veil.a > 0.0 else null
