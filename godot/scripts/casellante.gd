class_name Casellante
extends RefCounted
## IL CASELLANTE, a due terzi della Via della Cenere (Atto III). Un gabelliere medievale che il tempo sostituisce davanti a
## Kilgore (in futuro la Via e' un'autostrada), alla Tetsuo: lo scontro e' tutto in bianco e nero, i colori tornano quando
## muore. La figura e' scenes/casellante/casellante.tscn; la regia della trasformazione si legge dalla timeline di
## scenes/casellante/cutscene.tscn (la camera si ritocca li', nell'editor).

const FIGURA := "res://scenes/casellante/casellante.tscn"
const REGIA := "res://scenes/casellante/cutscene.tscn"
const STRADA := "res://scenes/casellante/autostrada.tscn"      # il casello moderno: si ritocca nell editor
const COMPARE := Vector2(2.0, 8.5)      # fra quali secondi della trasformazione prende il posto del paese
const SCALA := 0.85                # nella via e' alto circa tre volte Kilgore
const VOLTA := 0.55                # di quanto si gira verso la camera (come nella cutscene)
const DISTANZA := 5.6              # dove sta Kilgore durante la trasformazione (nella scena della cutscene)
const PARTE := 0.66                # dove sta lungo la via (a meta' c'e' lo stormo)
const ARENA := 17.0
const COLPI := 30.0                # quanti colpi leggeri regge
const PREMIO := 400

var play: SidePlay
var at := 0.0                      # la sua cella di partenza
var bx := 0.0
var stato := "uomo"                # uomo, cine, lotta, muore, finito
var t := 0.0                       # tempo nello stato
var clock := 0.0
var figura: Node3D
var ap: AnimationPlayer
var mossa := ""
var mossa_t := 0.0
var pausa := 1.0
var colpito := false
var sparato := false
var biglietti: Array = [false, false, false, false, false]
var hp := 0.0
var max_hp := 0.0
var ferito := 0.0
var visto := false                 # la trasformazione si vede una volta: dopo una caduta si ricomincia a combattere
var regia: Animation
var luci: Array = []
var velo: CanvasLayer
var bn: ShaderMaterial
var avanzi: Array = []             # moneta e biglietto lasciati dall'uomo
var miei: Array = []               # i suoi punti colpibili: si tolgono solo quelli (ci sono anche quelli del Barone)
var strada: Array = []             # i pezzi dell autostrada: [nodo, posto, quando compare (0..1)]
var filo: Array = []               # i materiali di Kilgore: un filo di luce, o sul nero dell asfalto non si vede


static func vuole(p: SidePlay) -> bool:
	return str(p.road.spec.get("id", "")) == "a3_via" and not bool(p.main.persist.get("casellante", false)) and not p.quiet


func setup(p: SidePlay) -> void:
	play = p
	at = p.start_x + (p.length - p.start_x) * PARTE
	for i in 30:      # un tratto piano e dritto
		if p._straight(at) and p.flat(at, 4.0):
			break
		at += 1.0
	bx = at
	_sgombra_terreno()
	var scena: Node = (load(REGIA) as PackedScene).instantiate()
	regia = (scena.get_node("Regia") as AnimationPlayer).get_animation("trasforma")
	scena.free()
	velo = CanvasLayer.new()
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bn = ShaderMaterial.new()
	bn.shader = load("res://shaders/bn_neon.gdshader")
	bn.set_shader_parameter("chiaro", 1.0)
	bn.set_shader_parameter("contrasto", 1.3)
	bn.set_shader_parameter("bn", 0.0)
	rect.material = bn
	velo.add_child(rect)
	velo.visible = false
	play.sk.vp.add_child(velo)      # dentro la vista 3D: l'HUD resta a colori
	play.nodes.append(velo)
	_nuova_figura()
	_luci()
	_autostrada()
	var kilgore: Node3D = play.sk.disegno_figura("eroe")
	for mi: MeshInstance3D in kilgore.find_children("*", "MeshInstance3D", true, false):
		var m := mi.material_override as ShaderMaterial
		if m != null:
			filo.append(m)
	kilgore.free()
	_uomo()


func _nuova_figura() -> void:
	if figura != null:
		play._free(figura)
	figura = (load(FIGURA) as PackedScene).instantiate()
	play.sk.vp.add_child(figura)
	play.nodes.append(figura)
	ap = figura.get_node("Mosse")
	# sullo strato delle sue luci, con un filo chiaro sul bordo: si stacca dal paese in bianco e nero
	var fatti := {}
	for mi: MeshInstance3D in figura.find_children("*", "MeshInstance3D", true, false):
		mi.layers |= GargoyleAnteprima.LAYER
		var m := mi.material_override as ShaderMaterial
		if m == null:
			continue
		if not fatti.has(m):
			var copia := m.duplicate() as ShaderMaterial
			copia.set_shader_parameter("bordo_luce", Vector3(0.34, 0.36, 0.42))
			fatti[m] = copia
		mi.material_override = fatti[m]
	_piazza()


## il posto cambia col tempo: l'autostrada del futuro, portata sulla curva della via
func _autostrada() -> void:
	var scena: Node3D = (load(STRADA) as PackedScene).instantiate()
	SceneBake.live_materials(scena, {"stand": play.sk.stand_material(), "prop": play.sk.mat_prop})
	for n: Node3D in scena.get_children():
		var locale := n.transform
		scena.remove_child(n)
		n.owner = null
		play.sk.vp.add_child(n)
		play.nodes.append(n)
		var cella := at + locale.origin.x
		var b := _terna(cella)
		var posto := Transform3D(b * locale.basis, play.node_pos(cella, locale.origin.y) + b.z * locale.origin.z)
		n.transform = posto
		# si allarga da lui verso fuori, l'asfalto per primo
		var quando := clampf(absf(locale.origin.x) / 34.0 * 0.8 + (0.0 if n.name.begins_with("Asfalto") else 0.15), 0.0, 0.95)
		strada.append([n, posto, quando])
	scena.free()


## quanto del presente e' gia' sostituito (0..1); ogni pezzo spunta da terra a scatti
func _moderno(k: float) -> void:
	for m: ShaderMaterial in filo:
		m.set_shader_parameter("bordo_luce", Vector3(0.85, 0.88, 0.95) * clampf(k * 2.0, 0.0, 1.0))
	# il presente sparisce insieme: la zona tagliata si allarga con i pezzi
	var qui := play.node_pos(at, 0.0)
	var via := play.road.heading((at - 6.0) * Game.TS) * k
	RenderingServer.global_shader_parameter_set("w3d_arena", Vector4(qui.x, qui.z, via.x, via.y))
	for q: Array in strada:
		var n: Node3D = q[0]
		var su := clampf((k - float(q[2])) / 0.05, 0.0, 1.0)
		n.visible = k > float(q[2])
		if n.visible:
			var posto: Transform3D = q[1]
			var sotto := 0.0 if n.name.begins_with("Asfalto") else (1.0 - floorf(su * 3.0) / 3.0) * 4.0
			n.transform = Transform3D(posto.basis, posto.origin - Vector3(0, sotto, 0))


func _sgombra_terreno() -> void:
	for b: Dictionary in play.blocks.duplicate():
		var c := (float(b["a"]) + float(b["b"])) * 0.5
		if c > at - ARENA - 2.0 and c < at + 7.0:
			play._free(b["node"])
			play.blocks.erase(b)
	for u: Dictionary in play.urns.duplicate():
		if float(u["x"]) > at - ARENA - 2.0 and float(u["x"]) < at + 7.0:
			play._free(u["node"])
			play.urns.erase(u)
	play.meetings = play.meetings.filter(func(m): return float(m["x"]) < at - ARENA - 8.0 or float(m["x"]) > at + 12.0 or m.has("knight"))


## la terna della scena nel mondo: x avanti lungo la via, z verso la camera
func _terna(cella: float) -> Basis:
	var way := play.road.heading(cella * Game.TS)
	var x := Vector3(way.x, 0.0, way.y).normalized()
	return Basis(x, Vector3.UP, x.cross(Vector3.UP))


func _piazza() -> void:
	var b := _terna(bx) * Basis(Vector3.UP, PI + VOLTA)
	figura.transform = Transform3D(b.scaled(Vector3.ONE * SCALA), play.node_pos(bx, 0.0))


func _luci() -> void:
	var here := play.node_pos(at, 0.0)
	var b := _terna(at)
	luci.append(GargoyleAnteprima._luce(play.sk.vp, here + b * Vector3(-7.0, 9.0, 9.0), here + Vector3(0, 2.5, 0), Color(0.75, 0.8, 1.0), 4.0, true))
	luci.append(GargoyleAnteprima._luce(play.sk.vp, here + b * Vector3(6.0, 7.0, -7.0), here + Vector3(0, 3.0, 0), Color(0.75, 0.62, 0.55), 5.0, false))
	for l: Node in luci:
		play.nodes.append(l)


func _posa(nome: String, quando: float) -> void:
	ap.play(nome)
	ap.seek(quando, true)
	ap.pause()


func _uomo() -> void:
	stato = "uomo"
	t = 0.0
	bx = at
	mossa = ""
	velo.visible = false
	_moderno(0.0)
	_piazza()
	_posa("antico", 0.0)


## dopo una caduta si ricomincia da capo
func reset() -> void:
	if stato == "finito" or stato == "muore":
		return
	_togli_bersagli()
	_nuova_figura()
	_uomo()


func shutdown() -> void:
	for m: ShaderMaterial in filo:
		m.set_shader_parameter("bordo_luce", Vector3.ZERO)
	RenderingServer.global_shader_parameter_set("w3d_arena", Vector4.ZERO)
	_togli_bersagli()


func _togli_bersagli() -> void:
	for b: Dictionary in miei:
		play.bersagli.erase(b)
	miei = []


## la trasformazione: il gioco sta fermo
func locked() -> bool:
	return stato == "cine" and over_libero()


func over_libero() -> bool:
	return play.over == ""


## si combatte: l'arena si chiude
func active() -> bool:
	return stato == "cine" or stato == "lotta" or (stato == "muore" and t < 2.5)


func indietro() -> float:
	return at - ARENA


func avanti() -> float:
	return bx - 2.2


func barra() -> Dictionary:
	if stato != "lotta":
		return {}
	return {"nome": "IL CASELLANTE", "hp": hp, "max": max_hp}


func step(dt: float) -> void:
	clock += dt
	t += dt
	ferito = maxf(0.0, ferito - dt)
	match stato:
		"uomo":
			_posa("antico", fposmod(clock, ap.get_animation("antico").length))
			if absf(play.x - at) < ARENA and play.x >= at - DISTANZA * SCALA - 0.6 and play.over == "":
				_comincia()
		"cine":
			_cine()
		"lotta":
			_lotta(dt)
		"muore":
			_muore()


func _comincia() -> void:
	play.x = at - DISTANZA * SCALA
	play.h = 0.0
	play.vx = 0.0
	play.vh = 0.0
	play.grounded = true
	play.face = 1.0
	play.aim = Vector2.RIGHT
	play._clear_enemies()
	play._place_hero()
	velo.visible = true
	if visto:
		_lotta_inizia()
		return
	stato = "cine"
	t = 0.0
	play.main.snd("roar")


func _cine() -> void:
	var lung := regia.length
	var q := floorf(minf(t, lung) * 12.0) / 12.0
	_posa("trasforma", q)
	_moderno(clampf((q - COMPARE.x) / (COMPARE.y - COMPARE.x), 0.0, 1.0))
	bn.set_shader_parameter("bn", float(_valore("Filtro/Velo:material:shader_parameter/bn", q, 1.0)))
	if t >= lung + 0.6:
		visto = true
		_lotta_inizia()


func _valore(path: String, quando: float, se_manca: Variant) -> Variant:
	var tr := regia.find_track(NodePath(path), Animation.TYPE_VALUE)
	return se_manca if tr < 0 else regia.value_track_interpolate(tr, quando)


## la camera della cutscene, portata nel mondo (la chiama side_road.camera)
func camera(cam: Camera3D) -> void:
	if stato != "cine":
		return
	var q := floorf(minf(t, regia.length) * 12.0) / 12.0
	var b := _terna(at)
	var pos: Vector3 = _valore("Camera:position", q, Vector3(-2.3, 3.0, 12.0))
	var rot: Vector3 = _valore("Camera:rotation_degrees", q, Vector3.ZERO)
	var local := Basis.from_euler(Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z)))
	cam.fov = float(_valore("Camera:fov", q, 38.0))
	cam.global_transform = Transform3D(b * local, play.node_pos(at, 0.0) + b * (pos * SCALA))
	cam.h_offset = float(_valore("Camera:h_offset", q, 0.0)) * SCALA
	cam.v_offset = float(_valore("Camera:v_offset", q, 0.0)) * SCALA


func _lotta_inizia() -> void:
	_moderno(1.0)
	stato = "lotta"
	t = 0.0
	velo.visible = true
	bn.set_shader_parameter("bn", 1.0)
	max_hp = maxf(200.0, play.main.player.dmg() * COLPI)
	hp = max_hp
	_mossa("attesa")
	pausa = 0.8
	_togli_bersagli()
	# il petto aperto e le gambe: i due punti che si possono colpire
	miei = [{"pos": func() -> Vector2: return Vector2(bx - 0.9, 2.4), "r": 1.1, "hit": _colpo},
			{"pos": func() -> Vector2: return Vector2(bx - 0.4, 0.8), "r": 0.9, "hit": _colpo}]
	play.bersagli.append_array(miei)


func _colpo(heavy: bool) -> void:
	if stato != "lotta" or ferito > 0.0:
		return
	ferito = 0.15
	var p: Player = play.main.player
	hp -= p.dmg() * (2.0 if heavy else 1.0)
	play.burst(bx - 1.0, 2.4, Color(0.7, 0.72, 0.75), 9, 0.8, 0.1)
	play.main.snd2("colpo_casellante", "colpo_default")
	if hp <= 0.0:
		stato = "muore"
		t = 0.0
		_togli_bersagli()
		play.shake = 1.0
		play.main.snd2("morte_casellante", "boom_big")


func _mossa(nome: String) -> void:
	mossa = nome
	mossa_t = 0.0
	colpito = false
	sparato = false
	biglietti = [false, false, false, false, false]


func _lotta(dt: float) -> void:
	var furia := 1.25 if hp < max_hp * 0.5 else 1.0
	mossa_t += dt * furia
	var an := ap.get_animation(mossa)
	var gira := an.loop_mode != Animation.LOOP_NONE
	var dist := bx - play.x
	_posa(mossa, fposmod(mossa_t, an.length) if gira else minf(mossa_t, an.length))
	if mossa == "cammina":
		bx = clampf(bx - 1.7 * furia * dt, at - ARENA + 7.0, at + 4.0)
		_piazza()
	if gira:
		pausa -= dt * furia
		if pausa <= 0.0 or (mossa == "cammina" and dist <= 4.5):
			_scegli(dist)
	else:
		_ferisci(dist)
		if play.over != "":
			return
		if mossa_t >= an.length:
			_mossa("attesa")
			pausa = play.rng.randf_range(0.5, 1.2)


func _scegli(dist: float) -> void:
	var r := play.rng.randf()
	if dist > 6.5:
		_mossa("cannone" if r < 0.55 else "cammina")
	elif dist > 4.6:
		_mossa("pedaggio" if r < 0.4 else ("cannone" if r < 0.55 else "cammina"))
	else:
		_mossa("spazzata" if r < 0.45 else ("mazzata" if r < 0.85 else "pedaggio"))
	if mossa == "cammina":
		pausa = 1.6
	else:
		play.main.snd2("casellante_" + mossa, "swing")


## dove arriva un punto della figura, in celle davanti a lui e in quota
func _dove(path: String, locale := Vector3.ZERO) -> Vector2:
	var p: Vector3 = (figura.get_node(path) as Node3D).to_global(locale)
	var d := p - play.node_pos(bx, 0.0)
	var way := play.road.heading(bx * Game.TS)
	return Vector2(-(d.x * way.x + d.z * way.y), d.y)


func _ferisci(dist: float) -> void:
	var vita: float = play.main.player.max_hp
	const SBARRA := "Bacino/Vita/Torace/BraccioD/Avambraccio/Mano/Sbarra"
	if mossa == "spazzata" and not colpito and mossa_t >= 1.25 and mossa_t <= 1.55:
		# la falciata bassa copre tutto il davanti: si salta
		if dist < _dove(SBARRA, Vector3(0, -3.9, 0)).length() + 1.6 and dist < 6.0 and play.h < 0.9:
			colpito = play.strike_hero(vita * 0.16, -1.0)
	elif mossa == "mazzata" and not colpito and mossa_t >= 1.38 and mossa_t <= 1.65:
		# cade davanti a lui: ci si sposta, o si sta sotto
		if dist > 2.3 and dist < 5.6 and play.h < 1.6:
			colpito = play.strike_hero(vita * 0.24, -1.0)
		if not sparato:
			sparato = true
			play.shake = 0.7
			play.burst(bx - 4.0, 0.15, Color(0.35, 0.33, 0.32), 22, 1.0, 0.13)
			play.main.snd("slam")
	elif mossa == "pedaggio" and mossa_t >= 1.72:
		for i in 5:
			var n: Node3D = figura.get_node("Volante%d" % i)
			if biglietti[i] or not n.visible:
				continue
			var q := _dove("Volante%d" % i)
			if absf(dist - q.x) < 0.55 and q.y > play.h - 0.1 and q.y < play._hero_top():
				biglietti[i] = play.strike_hero(vita * 0.07, -1.0)
	elif mossa == "cannone" and not sparato and mossa_t >= 1.42:
		sparato = true
		play.shake = 0.8
		var bocca := _dove("Bacino/Vita/Torace/BraccioS/Avambraccio/Cannone", Vector3(0, -2.0, 0))
		var su := clampf(bocca.y, 0.6, 1.3)
		play._shoot("sguardo", Vector2(bx - maxf(2.0, bocca.x), su), Vector2(-11.0, 0.0), 0.0, vita * 0.18)
		play.main.snd("boom_big")


func _muore() -> void:
	if t < 1.4:
		# si blocca e va in pezzi a scatti
		_posa("attesa", floorf(t * 12.0) / 12.0 * 4.0)
		if int(t * 12.0) % 3 == 0:
			play.burst(bx - 0.6 + play.rng.randf_range(-0.8, 0.8), play.rng.randf_range(1.0, 3.6), Color(0.45, 0.47, 0.5), 3, 0.8, 0.14)
		return
	if not colpito or mossa != "uomo":
		# torna l'uomo di prima
		mossa = "uomo"
		colpito = true
		play.burst(bx, 2.5, Color(0.6, 0.62, 0.65), 40, 1.2, 0.16)
		_nuova_figura()
		_posa("antico", 0.0)
		play.earned += PREMIO
		play.main.player.add_souls(PREMIO)
		play.main.persist["casellante"] = true
	bn.set_shader_parameter("bn", clampf(1.0 - (t - 1.4) / 1.4, 0.0, 1.0))
	_moderno(clampf(1.0 - (t - 1.4) / 1.5, 0.0, 1.0))      # e con i colori torna il paese
	# si accascia di schiena, verso la strada che ha sorvegliato
	var k := clampf((t - 2.0) / 1.1, 0.0, 1.0)
	_piazza()
	var way := _terna(bx)
	figura.global_transform.basis = Basis(way.z, -1.45 * k * k) * figura.global_transform.basis
	figura.global_position.y += 0.25 * k
	if k >= 1.0:
		_avanzi()
		velo.visible = false
		stato = "finito"


func _avanzi() -> void:
	var moneta := play._cube_node(Vector3(0.3, 0.06, 0.3), Color(0.75, 0.55, 0.2, 0.5))
	moneta.position = play.node_pos(bx - 2.4, 0.05)
	var biglietto := play._cube_node(Vector3(0.5, 0.03, 0.26), Color(0.75, 0.72, 0.62, 0.6))
	biglietto.position = play.node_pos(bx - 1.6, 0.04, 0.3)
	play.main.snd("level")
	avanzi = [moneta, biglietto]


## dal menu debug: la Via, a pochi passi dal Casellante, senza averlo gia' battuto
static func prova(m) -> void:
	m.persist.erase("casellante")
	if not m.side_run_start(0.0, Campaign.find("a3_via")):
		return
	var p: SidePlay = m.side_road.play
	if p.casellante == null:
		return
	p._restart_at(p.casellante.at - 12.0)
	p.checkpoint = p.x


## gli scatti (--siderun --sidecasellante): l'uomo, la trasformazione, le mosse, la fine; e le regole di base
static func scatti(m) -> void:
	m.persist.erase("casellante")
	m.side_run_start(0.0, Campaign.find("a3_via"))
	var p: SidePlay = m.side_road.play
	m.side_road.frozen = true
	p.use_auto = true
	var c: Casellante = p.casellante
	SideTest.check(c != null, "il Casellante e' sulla Via dell'Atto III")
	p._restart_at(c.at - 9.0)
	p.checkpoint = p.x
	m.ensure_area(m.player.position, 2)
	SideTest.steps(p, 2)
	await SideTest.frames(m, 200)
	await SideTest.shot(m, "casellante_0_uomo")
	for i in 600:
		if c.stato != "uomo":
			break
		SideTest.steps(p, 1, {"dir": 1.0})
	SideTest.check(c.stato == "cine", "avvicinandosi parte la trasformazione")
	var fatti := 0.0
	for q: float in [0.5, 2.0, 5.0, 9.0, 13.0]:
		SideTest.steps(p, int((q - fatti) * 60.0))
		fatti = q
		await SideTest.shot(m, "casellante_1_cine_%d" % int(q))
	SideTest.steps(p, 200)
	SideTest.check(c.stato == "lotta", "dopo la trasformazione si combatte")
	var viste := {}
	var persa := 0.0
	for i in 2400:
		persa += p.main.player.max_hp - p.main.player.hp
		p.main.player.hp = p.main.player.max_hp
		p.main.player.inv = 0.0
		SideTest.steps(p, 1)
		if c.mossa != "" and c.ap.get_animation(c.mossa).loop_mode == Animation.LOOP_NONE and not viste.has(c.mossa) and c.mossa_t > 1.45:
			viste[c.mossa] = true
			await SideTest.shot(m, "casellante_2_%s" % c.mossa)
		p.x = c.bx - (7.5 if i % 900 > 600 else 3.6)
	print("MOSSE VISTE ", viste.keys(), "  VITA EROE PERSA ", snappedf(persa, 1.0), "  stato ", c.stato)
	SideTest.check(persa > 0.0, "le mosse fanno danno")
	p.main.player.hp = p.main.player.max_hp
	var prima := c.hp
	p.x = c.bx - 3.0
	p._slash(40.0, 1.2, 10.0, false)
	SideTest.check(c.hp < prima, "la lama lo ferisce")
	for i in 400:
		c.ferito = 0.0
		c._colpo(true)
	SideTest.check(c.stato == "muore", "muore")
	SideTest.steps(p, 110)
	await SideTest.shot(m, "casellante_3_uomo_torna")
	SideTest.steps(p, 200)
	await SideTest.shot(m, "casellante_4_fine")
	SideTest.check(c.stato == "finito" and bool(m.persist.get("casellante", false)), "resta battuto")
	SideTest._end(m)
