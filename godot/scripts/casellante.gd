class_name Casellante
extends RefCounted
## IL CASELLANTE, dove la Via della Cenere passa accanto al vecchio piazzale del pedaggio (Atto III). Un gabelliere medievale
## che il tempo sostituisce davanti a Kilgore (in futuro la Via e' un'autostrada), alla Tetsuo. Qui stanno l'incontro sulla
## Via, la trasformazione e la morte; lo scontro e' un derby in auto nel piazzale (casellante_derby.gd), tutto in bianco e
## nero: i colori tornano quando muore. La figura e' scenes/casellante/casellante.tscn; la regia della trasformazione si legge dalla timeline di
## scenes/casellante/cutscene.tscn (la camera si ritocca li', nell'editor).

const FIGURA := "res://scenes/casellante/casellante.tscn"
const REGIA := "res://scenes/casellante/cutscene.tscn"
const STRADA := "res://scenes/casellante/autostrada.tscn"      # il casello moderno: si ritocca nell editor
const COMPARE := Vector2(4.2, 12.6)      # fra quali secondi della trasformazione prende il posto del paese
const SPARISCE := Vector2(6.9, 8.9)      # e fra quali secondi della morte il paese torna
const SCALA := 0.85                # nella via e' alto circa tre volte Kilgore
const VOLTA := 0.55                # di quanto si gira verso la camera (come nella cutscene)
const DISTANZA := 5.6              # dove sta Kilgore durante la trasformazione (nella scena della cutscene)
const PARTE := 0.66                # dove sta lungo la via, se il piazzale non c'e'
const ARENA := 17.0                # celle della via tenute libere prima di lui
const PREMIO := 400

var play: SidePlay
var at := 0.0                      # la sua cella di partenza
var bx := 0.0
var stato := "uomo"                # uomo, cine, lotta, muore, finito
var t := 0.0                       # tempo nello stato
var clock := 0.0
var figura: Node3D
var ap: AnimationPlayer
var derby: CasellanteDerby = null    # lo scontro in corso
var tolti: Array = []              # menu debug: i pezzi che il casello ha gia' perso
var cuore: CuoreCarro              # quello che resta del Carro, da raccogliere
var carro: Node3D                  # il Carro d'Argento sequestrato, in mezzo al piazzale prima dello scontro
var segnali: Array = []            # i marcatori della timeline: [tempo, nome]
var segnale := 0
var visto := false                 # la trasformazione si vede una volta: dopo una caduta si ricomincia a combattere
var regia: Animation
var scena := "trasforma"         # quale cutscene si vede: trasforma, morte (tutt'e due nella timeline di REGIA)
var regie: Dictionary = {}
var luci: Array = []
var velo: CanvasLayer
var bn: ShaderMaterial
var pagato := false                # il premio si prende una volta
var strada: Array = []             # i pezzi dell autostrada: [nodo, posto, quando compare (0..1)]
var filo: Array = []               # i materiali di Kilgore: un filo di luce, o sul nero dell asfalto non si vede


static func vuole(p: SidePlay) -> bool:
	return str(p.road.spec.get("id", "")) == "a3_via" and not bool(p.main.persist.get("casellante", false)) and not p.quiet


## la cella della via in cui aspetta: la piu' vicina al centro del piazzale, spostata al massimo di poco per stare in piano
static func posto(p: SidePlay) -> float:
	PiazzalePedaggio.leggi()
	var out := p.start_x + (p.length - p.start_x) * PARTE
	if PiazzalePedaggio.raggio > 0.0:
		var meglio := 1e9
		for i in range(int(p.start_x), int(p.length)):
			var d := p.cell(i).distance_to(PiazzalePedaggio.centro)
			if d < meglio:
				meglio = d
				out = i
	for i in 9:
		for s: float in [i, -i]:
			if p._straight(out + s) and p.flat(out + s, 4.0):
				return out + s
	return out


func setup(p: SidePlay) -> void:
	play = p
	at = posto(p)
	bx = at
	_sgombra_terreno()
	var cut: Node = (load(REGIA) as PackedScene).instantiate()
	for n in ["trasforma", "morte"]:
		regie[n] = (cut.get_node("Regia") as AnimationPlayer).get_animation(n)
	cut.free()
	_scegli_scena("trasforma")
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
	var o := CasellanteDerby.centro_mondo()
	carro = play._mesh_node(W3DBuilder.new())
	(carro.get_child(0) as MeshInstance3D).mesh = play.sk.era80._mesh("auto_argento")
	carro.position = Vector3(o.x, play.sk.elev_at(o.x, o.y - 2.0), o.y - 2.0)
	_uomo()
	(load("res://scripts/casellante_cenere.gd") as GDScript).scalda(figura, play.node_pos(play.x, 1.0))


func _scegli_scena(nome: String) -> void:
	scena = nome
	regia = regie[nome]
	segnale = 0
	segnali.clear()
	for m: StringName in regia.get_marker_names():
		segnali.append([regia.get_marker_time(m), str(m)])
	segnali.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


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
	for f: Dictionary in play.fires:      # il falo' che cadrebbe nell'arena si accende poco prima: e' da li' che si riprova
		if float(f["x"]) > at - ARENA - 2.0 and float(f["x"]) < at + 12.0:
			var q := at - ARENA - 5.0
			while q > at - ARENA - 40.0 and not (play.flat(q, 1.0) and play.block_at(q, 3.0).is_empty()):
				q -= 1.0
			f["x"] = q
			(f["node"] as Node3D).position = play.node_pos(q, 0.0)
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


## per il derby: una posa della figura, a scatti come nel resto dello scontro
func posa(nome: String, quando: float) -> void:
	var an := ap.get_animation(nome)
	var q := floorf(quando * 12.0) / 12.0
	_posa(nome, fposmod(q, an.length) if an.loop_mode != Animation.LOOP_NONE else minf(q, an.length))


## nel derby spunta dal tetto del casello: le gambe non si vedono
func gambe(si: bool) -> void:
	for n in ["CosciaD", "CosciaS"]:
		(figura.get_node("Bacino/" + n) as Node3D).visible = si
	if si:
		armi(true, true)


func armi(sbarra: bool, cannone: bool) -> void:
	(figura.get_node("Bacino/Vita/Torace/BraccioD/Avambraccio/Mano/Sbarra") as Node3D).visible = sbarra
	(figura.get_node("Bacino/Vita/Torace/BraccioS/Avambraccio/Cannone") as Node3D).visible = cannone


func _uomo() -> void:
	stato = "uomo"
	t = 0.0
	bx = at
	carro.visible = true
	velo.visible = false
	_moderno(0.0)
	_piazza()
	_posa("antico", 0.0)


## dopo una caduta si ricomincia da capo
func reset() -> void:
	if stato == "finito" or stato == "muore" or (stato == "cine" and scena == "morte"):
		return
	_via_derby()
	_nuova_figura()
	_uomo()


func shutdown() -> void:
	for m: ShaderMaterial in filo:
		m.set_shader_parameter("bordo_luce", Vector3.ZERO)
	RenderingServer.global_shader_parameter_set("w3d_arena", Vector4.ZERO)
	_via_derby()


func _via_derby() -> void:
	if derby != null:
		derby.shutdown()
		derby = null
		bn.set_shader_parameter("contrasto", 1.3)
		_moderno(0.0)


## la trasformazione e il derby: la corsa di lato sta ferma
func locked() -> bool:
	return stato in ["cine", "lotta"] and over_libero()


func over_libero() -> bool:
	return play.over == ""


## si combatte: l'arena si chiude
func active() -> bool:
	return stato in ["cine", "lotta", "muore"]


func indietro() -> float:
	return at - ARENA


func avanti() -> float:
	return bx - 2.2


func barra() -> Dictionary:
	if stato != "lotta" or (derby != null and derby.fase == "arriva"):
		return {}
	return {"nome": "IL CASELLANTE", "hp": 1.0, "max": 1.0}


func step(dt: float) -> void:
	clock += dt
	t += dt
	match stato:
		"uomo":
			_posa("antico", fposmod(clock, ap.get_animation("antico").length))
			if absf(play.x - at) < ARENA and play.x >= at - DISTANZA * SCALA - 0.6 and play.over == "":
				_comincia()
		"cine":
			_cine()
		"lotta":
			derby.step(dt)
		"muore":
			_muore()
		"finito":
			cuore.step(dt)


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
	_scegli_scena("trasforma")      # la trasformazione avviene dentro il derby, mentre la visuale sale (casellante_derby.gd)
	_lotta_inizia()
	visto = true


func _cine() -> void:
	var lung := regia.length
	var q := floorf(minf(t, lung) * 12.0) / 12.0
	_posa(scena, q)
	_moderno(0.0)      # niente tratto di autostrada sulla Via: il presente lo porta il piazzale
	while segnale < segnali.size() and float(segnali[segnale][0]) <= t:      # suoni e contraccolpi: i marcatori della timeline
		var parti: PackedStringArray = str(segnali[segnale][1]).split(" ")
		if parti[0] == "suono" and parti.size() > 1:
			play.main.snd(parti[1])
		elif parti[0] == "botto":
			play.affondo(1.6)
		segnale += 1
	bn.set_shader_parameter("bn", float(_valore("Filtro/Velo:material:shader_parameter/bn", q, 1.0)))
	bn.set_shader_parameter("verde", float(_valore("Filtro/Velo:material:shader_parameter/verde", q, 0.0)))
	if t > 1.0 and CutSalta.chiesto():      # ESC o START
		t = lung + 0.6
	if t < lung + 0.6:
		return
	if scena == "morte":
		_fine()
	else:
		visto = true
		_lotta_inizia()


func _valore(path: String, quando: float, se_manca: Variant) -> Variant:
	var tr := regia.find_track(NodePath(path), Animation.TYPE_VALUE)
	return se_manca if tr < 0 else regia.value_track_interpolate(tr, quando)


## la camera della cutscene, portata nel mondo (la chiama side_road.camera)
func camera(cam: Camera3D) -> void:
	if derby != null:
		derby.camera(cam)
		return
	if stato != "cine":
		return
	var q := floorf(minf(t, regia.length) * 12.0) / 12.0
	var b := _terna(at)
	var pos: Vector3 = _valore("Camera:position", q, Vector3(-2.3, 3.0, 12.0))
	var rot: Vector3 = _valore("Camera:rotation_degrees", q, Vector3.ZERO)
	var local := Basis.from_euler(Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z)))
	cam.fov = float(_valore("Camera:fov", q, 38.0))
	cam.global_transform = Transform3D(b * local, play.node_pos(at, 0.0) + b * (pos * SCALA) + Vector3(0, play.botto * 0.6, 0))
	cam.h_offset = float(_valore("Camera:h_offset", q, 0.0)) * SCALA
	cam.v_offset = float(_valore("Camera:v_offset", q, 0.0)) * SCALA


func _lotta_inizia() -> void:
	_moderno(0.0)      # il tratto di autostrada lascia il posto al piazzale
	carro.visible = false
	stato = "lotta"
	t = 0.0
	velo.visible = true
	bn.set_shader_parameter("bn", 1.0)
	bn.set_shader_parameter("verde", 0.0)
	bn.set_shader_parameter("contrasto", 1.05)      # dall'alto i neri pieni mangerebbero le auto
	for m: ShaderMaterial in filo:
		m.set_shader_parameter("bordo_luce", Vector3(0.85, 0.88, 0.95))
	derby = CasellanteDerby.new()
	derby.setup(self, visto and play.falls > 0, tolti)
	if derby.fase == "arriva" and derby.t < CasellanteDerby.ARRIVO:
		bn.set_shader_parameter("bn", 0.0)      # si parte a colori, dalla Via
		bn.set_shader_parameter("contrasto", 1.3)


## il casello e' smontato: il Carro e' perso, lui torna sulla Via a morire
func derby_vinto() -> void:
	_via_derby()
	play.main.player.spr.visible = true
	stato = "muore"
	t = 1.0
	_muore()


## lo stacco sulla cutscene della morte
func _muore() -> void:
	if not pagato:
		pagato = true
		Coinop.via(play.main)
		play._clear_enemies()
		play.earned += PREMIO
		play.main.player.add_souls(PREMIO)
		play.main.persist["casellante"] = true
	play.main.player.inv = 1.0
	bx = at
	_piazza()
	play.x = at - DISTANZA * SCALA
	play.h = 0.0
	play.vx = 0.0
	play.vh = 0.0
	play.grounded = true
	play.face = 1.0
	play.aim = Vector2.RIGHT
	play._place_hero()
	_scegli_scena("morte")
	stato = "cine"
	t = 0.0


## restano per terra il cappello, il bastone e le due monete; la via e' libera
func _fine() -> void:
	_posa("morte", regia.length)
	_moderno(0.0)
	bn.set_shader_parameter("bn", 0.0)
	velo.visible = false
	stato = "finito"
	carro.visible = false
	cuore = CuoreCarro.new()
	cuore.setup(play, at)
	play.main.snd("level")


## dal menu debug: la Via, a pochi passi dal Casellante, senza averlo gia' battuto e con cio' che si avrebbe arrivandoci
static func prova(m) -> void:
	DebugKit.tappa(m, Campaign.list().find(Campaign.find("a3_via")))
	m.persist.erase("casellante")
	if not m.side_run_start(0.0, Campaign.find("a3_via")):
		return
	var p: SidePlay = m.side_road.play
	if p.casellante == null:
		return
	p._restart_at(p.casellante.at - 12.0)
	p.checkpoint = p.x


## le prove (--siderun --sidecasellante). Senza altro: l'incontro, il derby e la morte. --cine: il foglio della trasformazione.
## --partita: il pilota finto gioca intere partite, senza immagini. --foto: gli scatti del derby
static func scatti(m) -> void:
	var arg := OS.get_cmdline_user_args()
	DebugKit.tappa(m, Campaign.list().find(Campaign.find("a3_via")))
	m.persist.erase("casellante")
	m.side_run_start(0.0, Campaign.find("a3_via"))
	var p: SidePlay = m.side_road.play
	m.side_road.frozen = true
	p.use_auto = true
	var c: Casellante = p.casellante
	SideTest.check(c != null, "il Casellante e' sulla Via dell'Atto III")
	SideTest.check(p.cell(c.at).distance_to(PiazzalePedaggio.centro) < PiazzalePedaggio.raggio, "sta sul piazzale del pedaggio (cella %d)" % int(c.at))
	SideTest.check(p.fires.any(func(f): return float(f["x"]) < c.at - ARENA and float(f["x"]) > c.at - ARENA - 42.0), "poco prima c'e' un falo'")
	p._restart_at(c.at - 9.0)
	p.checkpoint = p.x
	if arg.has("--partita"):
		await _partite(p, c)
		SideTest._end(m)
		return
	m.ensure_area(m.player.position, 2)
	SideTest.steps(p, 2)
	RenderingServer.render_loop_enabled = not arg.has("--foto")      # vedi _scatto
	await SideTest.frames(m, 150)
	if arg.has("--foto"):
		await _foto(m, p, c)
		SideTest._end(m)
		return
	for i in 600:
		if c.stato != "uomo":
			break
		SideTest.steps(p, 1, {"dir": 1.0})
	SideTest.check(c.stato == "lotta" and c.derby != null and c.derby.fase == "arriva", "avvicinandosi parte la scena, gia' nel derby")
	if arg.has("--cine"):
		await _foglio_cine(m, p, c)
		SideTest._end(m)
		return
	SideTest.steps(p, int(CasellanteDerby.ARRIVO * 60.0) + 5)
	SideTest.check(c.stato == "lotta" and c.derby != null and c.derby.fase == "lotta", "dopo la trasformazione si combatte")
	SideTest.steps(p, 300)
	var d := c.derby
	SideTest.check(d.fase == "lotta" and not d.piedi, "si guida")
	# le regole: la lama davanti tiene, il fianco cede, il pezzo resta a terra
	d._smonta(10.0, "f", d.bx, d.bz, true)
	SideTest.check(d.pezzi == CasellanteDerby.PEZZI, "davanti la lama para tutto")
	d._smonta(99.0, "l", d.bx, d.bz, false)
	SideTest.check(d.pezzi["sl"] <= 0.0 and d.cars.any(func(q): return q.kind == "pezzo"), "la sbarra si strappa e resta in terra")
	# a piedi, e poi su un'altra auto
	d.inv = 0.0
	d._ferito(99.0)
	SideTest.check(d.piedi, "auto distrutta: si resta a piedi")
	var vita: float = p.main.player.hp
	d.inv = 0.0
	d._ferito()
	SideTest.check(p.main.player.hp < vita, "a piedi i colpi tolgono vita")
	for i in 600:
		if not d.piedi:
			break
		p.main.player.hp = p.main.player.max_hp
		p.auto = {}
		d.auto = d.pilota(SideTest.DT)
		p.step(SideTest.DT)
	SideTest.check(not d.piedi, "e si prende un'altra auto")
	# si muore, e si riprova dal falo'
	for i in 40:
		if p.over != "":
			break
		d.piedi = true
		d.inv = 0.0
		d._ferito()
	SideTest.check(p.over == "dead", "senza vita si cade")
	SideTest.steps(p, 200)
	SideTest.check(c.derby == null and c.stato == "uomo" and p.over == "", "ci si rialza al falo' e lui e' di nuovo al suo posto")
	p._restart_at(c.at - 6.0)
	SideTest.steps(p, 120, {"dir": 1.0})
	SideTest.check(c.derby != null and c.derby.fase == "lotta", "la seconda volta si riparte subito dal derby")
	d = c.derby
	for k: String in ["l", "r", "b"]:
		d._smonta(99.0, k, d.bx, d.bz, true)
	d._smonta(99.0, "b", d.bx, d.bz, true)
	d._smonta(99.0, "b", d.bx, d.bz, true)
	SideTest.check(d.fase == "fine", "smontata la cabina e' finita")
	SideTest.steps(p, 215)
	SideTest.check(c.locked() and c.scena == "morte" and c.derby == null, "parte la cutscene della morte")
	SideTest.steps(p, int((c.regia.length + 1.0) * 60.0))
	SideTest.check(c.stato == "finito" and bool(m.persist.get("casellante", false)), "resta battuto")
	var qui := p.x
	SideTest.check(not c.cuore.preso and c.cuore.x > p.x, "il cuore del Carro resta a terra, piu' avanti")
	SideTest.steps(p, 60, {"dir": 1.0})
	SideTest.check(p.x > qui + 1.0, "la Via e' libera")
	SideTest.steps(p, 240, {"dir": 1.0})
	SideTest.check(c.cuore.preso and bool(m.persist.get(CuoreCarro.KEY, false)), "passandoci si raccoglie")
	SideTest._end(m)


## quanto e' difficile: il pilota finto gioca partite intere
static func _partite(p: SidePlay, c: Casellante) -> void:
	var vinte := 0
	const PROVE := 6
	for g in PROVE:
		c.reset()
		c.visto = true
		p.falls = 1
		p.rng.seed = 100 + g
		p.over = ""
		p.main.player.hp = p.main.player.max_hp
		p.x = c.at - 5.0
		c._comincia()
		var d := c.derby
		var t := 0.0
		while t < 240.0 and c.derby != null and d.fase != "fine" and p.over == "":
			p.auto = {}
			d.auto = d.pilota(SideTest.DT)
			p.step(SideTest.DT)
			t += SideTest.DT
		var vinta := d.fase == "fine"
		vinte += int(vinta)
		print("DERBY %d: %s in %.0f s, vita %.0f%%, " % [g, "vinta" if vinta else ("persa" if p.over != "" else "tempo scaduto"), t, p.main.player.hp / p.main.player.max_hp * 100.0], d.stat, " pezzi ", d.pezzi)
		await p.main.get_tree().process_frame
	SideTest.check(vinte >= PROVE / 2, "il pilota finto vince almeno meta' delle volte (%d su %d)" % [vinte, PROVE])


## gli scatti: l'arrivo, la guida, il rampino, la carica, a piedi, la fine
static func _foto(m, p: SidePlay, c: Casellante) -> void:
	await _scatto(m, "0_via")
	c.visto = false
	p.x = c.at - 5.0
	c._comincia()
	SideTest.steps(p, 2)
	var d := c.derby
	for q: float in ([3.6] if OS.get_cmdline_user_args().has("--breve") else [0.5, 2.2, 3.0, 3.6, 4.6, 6.3]):
		SideTest.steps(p, int((q - d.t) * 60.0))
		await _scatto(m, "1_arrivo_%.1f" % q)
	if OS.get_cmdline_user_args().has("--arrivo"):      # solo la scena d'arrivo
		return
	SideTest.steps(p, 60)
	var fatti := {}
	for i in 60 * 100:
		if d.fase == "fine" or fatti.size() >= 7:
			break
		p.main.player.hp = p.main.player.max_hp
		p.auto = {}
		d.auto = d.pilota(SideTest.DT)
		p.step(SideTest.DT)
		var nome := ""
		if d.rope != null and d.rope_t > 0.8:
			nome = "2_rampino"
		elif d.bst == "mira" and d.bt < 0.3:
			nome = "3_mira"
		elif d.bar[0]["t"] > 0.65 or d.bar[1]["t"] > 0.65:
			nome = "4_sbarra"
		elif d.piedi and d.inv < 1.0:
			nome = "5_a_piedi"
		elif not d.shots.is_empty() and float(d.shots[0]["t"]) > 0.3:
			nome = "6_cannone"
		elif d.lampo > 0.6:
			nome = "7_pezzo"
		elif d.bst == "stordito":
			nome = "8_stordito"
		if nome != "" and not fatti.has(nome):
			fatti[nome] = true
			await _scatto(m, nome)
	for k: String in ["l", "r", "b", "b", "b"]:
		if d.fase == "lotta":
			d._smonta(99.0, k, d.bx, d.bz, true)
	SideTest.steps(p, 90)
	await _scatto(m, "9_fine")


## con --fixed-fps 60 si disegna solo per lo scatto (togliere il blocco se il gioco usera' particelle GPU)
static func _scatto(m, nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	await SideTest.frames(m, 5)
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("user://derby_%s.png" % nome)
	print("DERBY scatto ", nome)
	RenderingServer.render_loop_enabled = false


static func _aggiungi(m, foglio: Image, i: int, colonne: int) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = m.get_viewport().get_texture().get_image()
	img.resize(480, 270)
	img.convert(Image.FORMAT_RGBA8)
	foglio.blit_rect(img, Rect2i(0, 0, 480, 270), Vector2i((i % colonne) * 480, (i / colonne) * 270))


static func _foglio_cine(m, p: SidePlay, c: Casellante, nome := "casellante_cine_gioco") -> void:
	var n := 32
	var foglio := Image.create(480 * 4, 270 * 8, false, Image.FORMAT_RGBA8)
	for i in n:
		var q := c.regia.length * (i + 0.5) / n
		SideTest.steps(p, maxi(0, int(roundf((q - c.t) * 60.0))))
		await SideTest.frames(m, 4)
		await _aggiungi(m, foglio, i, 4)
		if nome == "casellante_morte_gioco" and i in [1, 5, 12, 15, 23, 27]:
			await SideTest.shot(m, "casellante_morte_%d" % i)
	foglio.save_png("user://%s.png" % nome)
	SideTest.steps(p, 90)
	if c.scena == "trasforma":
		SideTest.check(c.stato == "lotta", "dopo la trasformazione si combatte")
