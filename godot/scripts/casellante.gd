class_name Casellante
extends RefCounted
## IL CASELLANTE, a due terzi della Via della Cenere (Atto III). Un gabelliere medievale che il tempo sostituisce davanti a
## Kilgore (in futuro la Via e' un'autostrada), alla Tetsuo: lo scontro e' tutto in bianco e nero, i colori tornano quando
## muore. La figura e' scenes/casellante/casellante.tscn; la regia della trasformazione si legge dalla timeline di
## scenes/casellante/cutscene.tscn (la camera si ritocca li', nell'editor).

const FIGURA := "res://scenes/casellante/casellante.tscn"
const REGIA := "res://scenes/casellante/cutscene.tscn"
const STRADA := "res://scenes/casellante/autostrada.tscn"      # il casello moderno: si ritocca nell editor
const COMPARE := Vector2(4.2, 12.6)      # fra quali secondi della trasformazione prende il posto del paese
const SPARISCE := Vector2(6.9, 8.9)      # e fra quali secondi della morte il paese torna
const SCALA := 0.85                # nella via e' alto circa tre volte Kilgore
const VOLTA := 0.55                # di quanto si gira verso la camera (come nella cutscene)
const DISTANZA := 5.6              # dove sta Kilgore durante la trasformazione (nella scena della cutscene)
const PARTE := 0.66                # dove sta lungo la via (a meta' c'e' lo stormo)
const ARENA := 17.0
const SPAZIO := 10.5               # quante celle lascia sempre fra se' e il fondo: chi e' spalle al muro deve poter uscire dai colpi
const LONTANO := 6.5               # oltre questa distanza i colpi gli fanno meno (vedi _colpo)
const COLPI := 33.0                # quanti colpi leggeri regge
## le tre fasi dello scontro (cambia a due terzi e a un terzo della vita): quanto va svelto, quanto respira fra un attacco e
## l'altro, quanti attacchi infila di seguito, quante cannonate, quante sbarre cadono col pedaggio
const FURIA := [1.15, 1.32, 1.5]
const RESPIRO := [Vector2(0.45, 0.9), Vector2(0.3, 0.65), Vector2(0.15, 0.45)]
const CATENA := [1, 2, 3]
const CANNONATE := [1, 2, 3]
const SBARRE := [2, 3, 4]
const FIATO := 1.7                # dopo una catena si ferma: e' il momento di colpirlo
const FINE_COLPO := {"spazzata": 1.75, "mazzata": 1.8, "pedaggio": 2.3, "cannone": 1.75}      # da qui puo' infilarne un altro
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
var fase := 0
var in_fila := 0                   # quanti attacchi gli restano da infilare
var arretra := false               # dopo una serie, se ha chiuso l'eroe in fondo, gli rende terreno
var carica := false                # corre addosso a chi sta lontano
var cannonate := 0
var lontano_t := 0.0               # da quanto l'eroe se ne sta alla larga
var alto := false                  # la prossima cannonata: alta (ci si abbassa) o bassa (si salta)
var onde := 0
var cadono: Array = []             # le sbarre del casello che piombano: {x, t, segno, nodo, colpito}
var segnali: Array = []            # i marcatori della timeline: [tempo, nome]
var segnale := 0
var hp := 0.0
var max_hp := 0.0
var ferito := 0.0
var visto := false                 # la trasformazione si vede una volta: dopo una caduta si ricomincia a combattere
var regia: Animation
var scena := "trasforma"         # quale cutscene si vede: trasforma, morte (tutt'e due nella timeline di REGIA)
var regie: Dictionary = {}
var luci: Array = []
var velo: CanvasLayer
var bn: ShaderMaterial
var pagato := false                # il premio si prende una volta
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
	_fonde()


## fra una mossa e l'altra la figura passa in FUSIONE secondi dalla posa che aveva a quella nuova, sempre a passo uno
const FUSIONE := 0.34
const GIUNTI := ["Bacino", "Bacino/Vita", "Bacino/Vita/Torace", "Bacino/Vita/Torace/Collo", "Bacino/Vita/Torace/Collo/Testa", "Bacino/Vita/Torace/BraccioD",
	"Bacino/Vita/Torace/BraccioD/Avambraccio", "Bacino/Vita/Torace/BraccioD/Avambraccio/Mano/Sbarra", "Bacino/Vita/Torace/BraccioS", "Bacino/Vita/Torace/BraccioS/Avambraccio",
	"Bacino/CosciaD", "Bacino/CosciaD/Stinco", "Bacino/CosciaD/Stinco/Piede", "Bacino/CosciaS", "Bacino/CosciaS/Stinco", "Bacino/CosciaS/Stinco/Piede"]
var fusa: Array = []             # la posa di partenza
var fusa_t := 1.0


func _fonde() -> void:
	if stato != "lotta" or fusa.is_empty() or fusa_t >= FUSIONE:
		return
	var k := smoothstep(0.0, 1.0, floorf(fusa_t * 12.0 + 1.0) / 12.0 / FUSIONE)
	for i in GIUNTI.size():
		var n: Node3D = figura.get_node(GIUNTI[i])
		n.quaternion = (fusa[i] as Quaternion).slerp(n.quaternion, k)
	var b: Node3D = figura.get_node("Bacino")
	b.position = (fusa[-1] as Vector3).lerp(b.position, k)


func _uomo() -> void:
	stato = "uomo"
	t = 0.0
	bx = at
	fase = 0
	lontano_t = 0.0
	in_fila = 0
	carica = false
	mossa = ""
	velo.visible = false
	_moderno(0.0)
	_piazza()
	_posa("antico", 0.0)


## dopo una caduta si ricomincia da capo
func reset() -> void:
	if stato == "finito" or stato == "muore" or (stato == "cine" and scena == "morte"):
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
	for c: Dictionary in cadono:
		for k in ["segno", "nodo"]:
			if c[k] != null and is_instance_valid(c[k]):
				play._free(c[k])
	cadono = []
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
	return stato in ["cine", "lotta", "muore"]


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
	_scegli_scena("trasforma")
	stato = "cine"
	t = 0.0


func _cine() -> void:
	var lung := regia.length
	var q := floorf(minf(t, lung) * 12.0) / 12.0
	_posa(scena, q)
	if scena == "morte":
		_moderno(clampf(1.0 - (q - SPARISCE.x) / (SPARISCE.y - SPARISCE.x), 0.0, 1.0))
	else:
		_moderno(clampf((q - COMPARE.x) / (COMPARE.y - COMPARE.x), 0.0, 1.0))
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
	_moderno(1.0)
	stato = "lotta"
	t = 0.0
	velo.visible = true
	Coinop.dice(play.main, "INSERT COIN", {"dur": 2.0, "dopo": 0.2, "blink": true, "snd": "buy"})      # il pedaggio
	bn.set_shader_parameter("bn", 1.0)
	max_hp = maxf(400.0, play.main.player.dmg() * COLPI)
	hp = max_hp
	fase = 0
	in_fila = 0
	_mossa("attesa")
	pausa = 0.6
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
	# da lontano la pietra e il ferro tengono: chi non rischia ci mette di piu'
	hp -= p.dmg() * (2.0 if heavy else 1.0) * (0.85 if bx - play.x > LONTANO else 1.0)
	play.burst(bx - 1.0, 2.4, Color(0.7, 0.72, 0.75), 9, 0.8, 0.1)
	play.main.snd2("colpo_casellante", "colpo_default")
	if hp <= 0.0:
		stato = "muore"
		t = 0.0
		_togli_bersagli()
		play.shake = 1.0
		play.main.snd2("morte_casellante", "boom_big")


func _mossa(nome: String) -> void:
	onde = 0
	if nome == "cannone":
		var via := bx - play.x > LONTANO
		cannonate = int(CANNONATE[fase]) + (1 if via and fase == 0 else 0)
		alto = via and play.rng.randf() < 0.5      # da vicino sempre bassa, alta, bassa: si impara; da lontano no
	arretra = false
	if nome != "cammina":
		carica = false
	fusa.clear()
	if stato == "lotta" and mossa != "":
		for g: String in GIUNTI:
			fusa.append((figura.get_node(g) as Node3D).quaternion)
		fusa.append((figura.get_node("Bacino") as Node3D).position)
	fusa_t = 0.0
	mossa = nome
	mossa_t = 0.0
	colpito = false
	sparato = false
	biglietti = [false, false, false, false, false]


func _lotta(dt: float) -> void:
	_nuova_fase()
	_cade(dt)
	if play.over != "":
		return
	var furia: float = FURIA[fase]
	var passo := 1.0
	if mossa == "cammina":
		passo = 2.9 if carica else 1.45
	mossa_t += dt * furia * passo
	fusa_t += dt
	var an := ap.get_animation(mossa)
	var gira := an.loop_mode != Animation.LOOP_NONE
	var dist := bx - play.x
	# restare lontani a tirare non e' un riparo: ogni pochi secondi due sbarre, dove sei e dove stai andando, senza che
	# lui debba fermarsi
	lontano_t = lontano_t + dt if dist > LONTANO else maxf(0.0, lontano_t - dt * 2.0)
	if lontano_t > float(PAZIENZA[fase]) and cadono.is_empty() and mossa != "cannone" and play.bolts.is_empty():      # mai insieme alle cannonate
		lontano_t = 0.0
		for i in 2:
			cadono.append({"x": 0.0, "t": -i * 0.55, "segno": null, "nodo": null, "colpito": false})
	_posa(mossa, fposmod(-mossa_t if arretra else mossa_t, an.length) if gira else minf(mossa_t, an.length))
	if mossa == "cammina":
		bx = clampf(bx + (2.4 if arretra else -1.7 * furia * passo) * dt, at - ARENA + SPAZIO, at + 4.0)
		_piazza()
	if gira:
		pausa -= dt
		if play.main.player.drink_t > 0.0 and in_fila <= 0 and fase > 0:      # chi beve davanti a lui paga
			pausa = minf(pausa, 0.1)
		if arretra and bx >= at - 2.0:
			arretra = false
			pausa = 0.0
		elif mossa == "cammina" and not arretra and (dist <= 4.4 or bx <= at - ARENA + SPAZIO + 0.01):
			pausa = 0.0
		if pausa <= 0.0:
			_scegli(dist)
		return
	_ferisci(dist)
	if play.over != "":
		return
	if in_fila > 0 and mossa_t >= float(FINE_COLPO.get(mossa, 99.0)) and cannonate <= 0:
		_attacca(dist)      # ne infila un altro senza riprendere la guardia
	elif mossa_t >= an.length:
		var lunga := in_fila < 0
		in_fila = 0
		if bx < at - 3.5:      # l'eroe ha poco spazio alle spalle: indietreggia, a guardia bassa
			_mossa("cammina")
			arretra = true
			pausa = 1.6
			return
		_mossa("attesa")
		var r: Vector2 = RESPIRO[fase]
		pausa = play.rng.randf_range(r.x, r.y) + (FIATO if lunga else 0.0)


## a due terzi e a un terzo della vita: urla e fa piovere le sbarre
func _nuova_fase() -> void:
	var f := 0 if hp > max_hp * 0.66 else (1 if hp > max_hp * 0.33 else 2)
	if f <= fase:
		return
	fase = f
	in_fila = 0
	_mossa("pedaggio")
	play.affondo(2.4)
	play.main.snd2("casellante_fase", "roar")


func _scegli(dist: float) -> void:
	in_fila = play.rng.randi_range(maxi(0, CATENA[fase] - 2), CATENA[fase] - 1)
	_attacca(dist)


func _attacca(dist: float) -> void:
	var r := play.rng.randf()
	var prima := mossa
	in_fila = in_fila - 1 if in_fila > 1 else (-1 if in_fila == 1 else 0)      # -1 = era l'ultimo di una catena
	if dist > 6.0:
		var fermo := bx <= at - ARENA + SPAZIO + 0.5      # piu' avanti non va: da li' attacca solo di lontano
		if r < (0.5 if fermo else 0.4):
			_mossa("cannone")
		elif r < (0.75 if fermo else 0.58) and cadono.is_empty():
			_mossa("pedaggio")
		elif fermo or r < 0.72:      # batte a terra, e l'onda arriva fin laggiu'
			_mossa("mazzata")
		else:      # gli corre addosso, poi colpisce
			_mossa("cammina")
			carica = true
			pausa = 3.0
			in_fila = 0
			play.main.snd2("casellante_carica", "aracron_tubo_carica")
			return
	elif dist > 4.4:
		_mossa("mazzata" if r < 0.45 else ("cannone" if r < 0.65 and cadono.is_empty() else ("pedaggio" if r < 0.8 and cadono.is_empty() else "spazzata")))
	elif dist > 3.0:
		_mossa("spazzata" if r < 0.42 else ("mazzata" if r < 0.86 else "pedaggio"))
	else:
		_mossa("spazzata" if r < 0.75 else ("pedaggio" if cadono.is_empty() else "mazzata"))
	if mossa == prima and play.rng.randf() < 0.6:      # di rado due volte lo stesso colpo
		_mossa("mazzata" if prima == "spazzata" else "spazzata")
	play.main.snd2("casellante_" + mossa, "swing")


# ------------------------------------------------------------------ le sbarre del casello
const SBARRA_AVVISO := 0.85
const SBARRA_RESTA := 0.7
const SBARRA_R := 0.95
const PAZIENZA := [3.2, 2.8, 2.4]          # quanti secondi si puo' stare lontani prima che le sbarre piovano da sole


## chi non paga: le sbarre cadono dove sta Kilgore, una dopo l'altra
func _chiama_sbarre() -> void:
	for i in int(SBARRE[fase]):
		cadono.append({"x": 0.0, "t": -i * (0.85 if fase < 2 else 0.72), "segno": null, "nodo": null, "colpito": false})


func _cade(dt: float) -> void:
	for i in range(cadono.size() - 1, -1, -1):
		var c: Dictionary = cadono[i]
		var prima := float(c["t"])
		c["t"] = prima + dt
		var q := float(c["t"])
		if q < 0.0:
			continue
		if c["segno"] == null:      # si decide adesso: dove sta lui, o dove sta andando
			c["x"] = clampf(play.x + play.vx * (0.0 if i % 2 == 0 else (0.8 if bx - play.x > LONTANO else 0.45)), at - ARENA + 0.5, bx - 1.6)
			c["segno"] = _segno(c["x"])
			c["nodo"] = _sbarra_nuova()
			(c["nodo"] as Node3D).visible = false
		var m := ((c["segno"] as Node3D).get_child(0) as MeshInstance3D).material_override as ShaderMaterial
		m.set_shader_parameter("avanti", clampf(q / SBARRA_AVVISO, 0.0, 1.0))
		var n: Node3D = c["nodo"]
		var giu := clampf((q - SBARRA_AVVISO + 0.16) / 0.16, 0.0, 1.0)
		n.visible = giu > 0.0
		n.position = play.node_pos(c["x"], lerpf(11.0, 0.0, floorf(giu * 4.0) / 4.0))
		if q >= SBARRA_AVVISO:
			m.set_shader_parameter("colpo", clampf((q - SBARRA_AVVISO) / 0.35, 0.0, 1.0))
			if prima < SBARRA_AVVISO:
				play.affondo(1.2)
				play.burst(c["x"], 0.15, Color(0.35, 0.34, 0.33), 10, 0.8, 0.11)
				play.main.snd2("casellante_sbarra", "urto_metallo")
			if not c["colpito"] and q < SBARRA_AVVISO + 0.12 and absf(play.x - float(c["x"])) < SBARRA_R and play.h < 3.0:
				c["colpito"] = play.strike_hero(play.main.player.max_hp * 0.12, signf(play.x - float(c["x"])))
				if play.over != "":
					return
		if q >= SBARRA_AVVISO + SBARRA_RESTA:
			play.burst(c["x"], 1.2, Color(0.5, 0.5, 0.52), 6, 0.6, 0.1)
			play._free(c["segno"])
			play._free(n)
			cadono.remove_at(i)


## l'avviso a terra di sempre (zona_rossa), nel magenta che il suo bianco e nero lascia passare
func _segno(cella: float) -> Node3D:
	var vs := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var c := play.node_pos(cella, 0.0)
	for i in 25:
		for j in 5:
			var q := Vector2.from_angle(TAU * i / 24.0) * (j / 4.0)
			var p := c + Vector3(q.x, 0.0, q.y) * SBARRA_R
			vs.append(Vector3(p.x, maxf(play.sk.elev_at(p.x, p.z), c.y) + 0.16, p.z))
			uv.append(q)
			if i < 24 and j < 4:
				var k := i * 5 + j
				idx.append_array(PackedInt32Array([k, k + 5, k + 6, k, k + 6, k + 1]))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = vs
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/zona_rossa.gdshader")
	m.set_shader_parameter("acceso", Vector3(1.6, 0.15, 1.3))
	m.render_priority = 2
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var n := Node3D.new()
	n.add_child(mi)
	play.sk.vp.add_child(n)
	play.nodes.append(n)
	return n


## una sbarra a strisce, copiata da quella che ha in mano: cade di punta e resta piantata
func _sbarra_nuova() -> Node3D:
	var n := Node3D.new()
	var sua: Node3D = figura.get_node("Bacino/Vita/Torace/BraccioD/Avambraccio/Mano/Sbarra/Strisce").duplicate()
	n.add_child(sua)
	for f: Node3D in sua.get_children():
		f.visible = true
	sua.transform = Transform3D(Basis(Vector3.BACK, 0.07), Vector3(0, 3.75, 0))
	play.sk.vp.add_child(n)
	play.nodes.append(n)
	return n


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
			colpito = play.strike_hero(vita * 0.17, -1.0)
	elif mossa == "mazzata" and mossa_t >= 1.38:
		# cade davanti a lui, e l'asfalto si solleva in un'onda che corre: ci si sposta e poi si salta
		if not colpito and mossa_t <= 1.65 and dist < 5.3 and play.h < 1.6:
			colpito = play.strike_hero(vita * 0.24, -1.0)
		if not sparato:
			sparato = true
			play.affondo(2.6)
			play.burst(bx - 4.0, 0.15, Color(0.35, 0.33, 0.32), 22, 1.0, 0.13)
			play.main.snd("slam")
		if play.over == "" and onde < (1 if fase < 2 else 2) and mossa_t >= 1.68 + onde * 0.6:
			onde += 1
			play._shoot("wave", Vector2(bx - 4.6, 0.35), Vector2(-8.5 - fase, 0.0), 0.0, vita * 0.14)
	elif mossa == "pedaggio":
		if not sparato and mossa_t >= 0.62:      # tende la mano: chi non paga...
			sparato = true
			_chiama_sbarre()
		if mossa_t < 1.72:
			return
		for i in 5:
			var n: Node3D = figura.get_node("Volante%d" % i)
			if biglietti[i] or not n.visible:
				continue
			var q := _dove("Volante%d" % i)
			if absf(dist - q.x) < 0.55 and q.y > play.h - 0.1 and q.y < play._hero_top():
				biglietti[i] = play.strike_hero(vita * 0.08, -1.0)
				if play.over != "":
					return
	elif mossa == "cannone":
		if not sparato and mossa_t >= 1.42:
			sparato = true
			cannonate -= 1
			play.affondo(1.8)
			var bocca := _dove("Bacino/Vita/Torace/BraccioS/Avambraccio/Cannone", Vector3(0, -2.0, 0))
			play._shoot("sguardo", Vector2(bx - maxf(2.0, bocca.x), 1.45 if alto else 0.55), Vector2(-(16.0 if dist > LONTANO else 13.0) - fase, 0.0), 0.0, vita * 0.11)
			play.main.snd("boom_big")
			alto = play.rng.randf() < 0.5 if dist > LONTANO else not alto
		elif sparato and cannonate > 0 and mossa_t >= 1.7:      # ricarica: il rinculo non e' finito e ha gia' puntato
			sparato = false
			fusa.clear()
			for g: String in GIUNTI:
				fusa.append((figura.get_node(g) as Node3D).quaternion)
			fusa.append((figura.get_node("Bacino") as Node3D).position)
			fusa_t = 0.0
			mossa_t = 0.72


## l'ultimo colpo: un attimo di gelo, bloccato dov'e', poi lo stacco sulla cutscene della morte
func _muore() -> void:
	if not pagato:
		pagato = true
		Coinop.via(play.main)
		play._clear_enemies()
		play.earned += PREMIO
		play.main.player.add_souls(PREMIO)
		play.main.persist["casellante"] = true
	play.main.player.inv = 1.0
	if t < 0.45:
		if int(t * 12.0) % 2 == 0:
			play.burst(bx - 0.6 + play.rng.randf_range(-0.8, 0.8), play.rng.randf_range(1.0, 3.6), Color(0.45, 0.47, 0.5), 3, 0.8, 0.14)
		return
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


## le prove (--siderun --sidecasellante, piu' una fra --cine, --mosse, --partita; senza, la fine e le regole di base)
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
	p._restart_at(c.at - 9.0)
	p.checkpoint = p.x
	if arg.has("--partita"):
		await _partita(p, c)
		SideTest._end(m)
		return
	m.ensure_area(m.player.position, 2)
	SideTest.steps(p, 2)
	await SideTest.frames(m, 150)
	for i in 600:
		if c.stato != "uomo":
			break
		SideTest.steps(p, 1, {"dir": 1.0})
	SideTest.check(c.stato == "cine", "avvicinandosi parte la trasformazione")
	if arg.has("--cine"):
		await _foglio_cine(m, p, c)
		SideTest._end(m)
		return
	c.t = c.regia.length + 0.7
	c.segnale = c.segnali.size()
	SideTest.steps(p, 5)
	SideTest.check(c.stato == "lotta", "dopo la trasformazione si combatte")
	if arg.has("--mosse"):
		await _foglio_mosse(m, p, c)
		SideTest._end(m)
		return
	p.main.player.hp = p.main.player.max_hp
	var prima := c.hp
	p.x = c.bx - 3.0
	p._slash(40.0, 1.2, 10.0, false)
	SideTest.check(c.hp < prima, "la lama lo ferisce")
	p.main.player.inv = 99.0
	c.hp = c.max_hp * 0.6
	SideTest.steps(p, 2)
	SideTest.check(c.fase == 1 and c.mossa == "pedaggio", "a due terzi della vita cambia fase")
	SideTest.steps(p, 60)
	SideTest.check(not c.cadono.is_empty(), "e chiama le sbarre")
	for i in 400:
		c.ferito = 0.0
		c._colpo(true)
	SideTest.check(c.stato == "muore" and c.cadono.is_empty(), "muore, e le sbarre spariscono")
	SideTest.steps(p, 20)
	var lento := 0
	for i in 40:      # lo stacco non deve bloccare il gioco: il fotogramma piu' lungo
		var u0 := Time.get_ticks_msec()
		SideTest.steps(p, 1)
		await m.get_tree().process_frame
		lento = maxi(lento, Time.get_ticks_msec() - u0)
	print("CASELLANTE stacco sulla morte: fotogramma piu' lungo ms ", lento)
	SideTest.steps(p, 1)
	SideTest.check(c.locked() and c.scena == "morte", "parte la cutscene della morte")
	await _foglio_cine(m, p, c, "casellante_morte_gioco")
	await SideTest.shot(m, "casellante_4_fine")
	SideTest.check(c.stato == "finito" and bool(m.persist.get("casellante", false)), "resta battuto")
	SideTest._end(m)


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


static func _foglio_mosse(m, p: SidePlay, c: Casellante) -> void:
	var foglio := Image.create(480 * 4, 270 * 5, false, Image.FORMAT_RGBA8)
	var i := 0
	c.fase = 2
	c.hp = c.max_hp * 0.3
	for q: Array in [["spazzata", 4.0], ["mazzata", 5.2], ["pedaggio", 6.0], ["cannone", 8.0], ["cammina", 10.0]]:
		p.main.player.inv = 99.0
		c._togli_bersagli()
		c.bx = c.at
		p.x = c.bx - float(q[1])
		c._mossa(q[0])
		c.carica = q[0] == "cammina"
		c.pausa = 9.0
		c.in_fila = 0
		for k in 4:
			SideTest.steps(p, 14 if q[0] == "cammina" else [50, 14, 14, 18][k])
			await SideTest.frames(m, 4)
			await _aggiungi(m, foglio, i, 4)
			i += 1
	foglio.save_png("user://casellante_mosse_gioco.png")


## quanto e' difficile: un giocatore finto, a tre livelli di bravura, combatte da solo (senza immagini). Vede il colpo
## arrivare e lo schiva con probabilita' "bravura"; per il resto si avvicina, colpisce quando ha fiato e beve quando sta male
static func _partita(p: SidePlay, c: Casellante) -> void:
	var pl: Player = p.main.player
	for tipo: String in (["lontano"] if OS.get_cmdline_user_args().has("--lontano") else ["vicino"]):
		pl.forced_w = Rpg.make_weapon(2, "staff" if tipo == "lontano" else "sword")
		for bravura: float in [0.55, 0.8, 0.95]:
			var vinte := 0
			var tempo := 0.0
			var perse := 0.0
			var fiale := 0
			var vita_boss := 0.0
			var presi := {}
			const PROVE := 3
			for g in PROVE:
				p.over = ""
				p.rng.seed = 100 + g
				p.bolts.clear()
				p.knock_t = 0.0
				pl.hp = pl.max_hp
				pl.st = pl.max_st
				pl.inv = 0.0
				pl.flasks = 3
				pl.pietra_cd = 0.0
				c.reset()
				c.visto = true
				p._restart_at(c.at - 9.0)
				for i in 600:
					if c.stato == "lotta":
						break
					SideTest.steps(p, 1, {"dir": 1.0})
				var t := 0.0
				var deciso := {}
				var hp0 := pl.hp
				while t < 240.0 and c.stato == "lotta" and p.over == "":
					var inp := _finto(p, c, bravura, tipo == "lontano", deciso)
					SideTest.steps(p, 1, inp)
					t += SideTest.DT
					if pl.hp < hp0:
						perse += hp0 - pl.hp
						var chi := "%s dist %.0f %s" % [c.mossa, c.bx - p.x, "onda/palla" if not p.bolts.is_empty() else ("sbarre" if not c.cadono.is_empty() else "")]
						presi[chi] = int(presi.get(chi, 0)) + 1
					hp0 = pl.hp
				tempo += t
				fiale += 3 - pl.flasks
				vita_boss += c.hp / c.max_hp if c.stato == "lotta" else 0.0
				if c.stato == "muore":
					vinte += 1
					p.main.persist.erase("casellante")
					c.stato = "lotta"
				c._togli_bersagli()
				await SideTest.frames(p.main, 1)
			print("PARTITA %s bravura %.2f: vinte %d/%d, durata media %.0f s, vita persa %.0f%%, fiale %.1f, vita rimasta a lui %.0f%%" % [tipo, bravura, vinte, PROVE, tempo / PROVE, perse / PROVE / pl.max_hp * 100.0, float(fiale) / PROVE, vita_boss / PROVE * 100.0], "  colpi: ", presi)


static func _finto(p: SidePlay, c: Casellante, bravura: float, lontano: bool, deciso: Dictionary) -> Dictionary:
	var dist := c.bx - p.x
	var inp := {"aim": Vector2.RIGHT}
	var pericolo := ""
	var chi := ""
	for b: Dictionary in p.bolts:
		var d := (b["p"] as Vector2).x - p.x
		if d > 0.0 and d < 3.2:
			pericolo = "salta" if b["kind"] == "wave" or (b["p"] as Vector2).y < 1.0 else "giu"
			chi = "b%d" % (b["node"] as Node3D).get_instance_id()
	for s: Dictionary in c.cadono:
		if float(s["t"]) > SBARRA_AVVISO - 0.42 and float(s["t"]) < SBARRA_AVVISO + 0.1 and absf(p.x - float(s["x"])) < SBARRA_R + 0.2:
			pericolo = "schiva"
			chi = "s%d" % (s["nodo"] as Node3D).get_instance_id()
	if c.mossa == "spazzata" and c.mossa_t > 0.98 and c.mossa_t < 1.5 and dist < 6.2:
		pericolo = "salta"
		chi = "spazzata%d" % int(p.clock - c.mossa_t / FURIA[c.fase])
	elif c.mossa == "mazzata" and c.mossa_t > 1.2 and c.mossa_t < 1.6 and dist < 6.0:
		pericolo = "schiva"
		chi = "mazzata%d" % int(p.clock - c.mossa_t / FURIA[c.fase])
	if pericolo == "" and c.mossa == "pedaggio" and c.mossa_t > 1.68 and c.mossa_t < 2.0 and dist < 6.0:
		pericolo = "schiva"
		chi = "biglietti%d" % int(p.clock - c.mossa_t / FURIA[c.fase])
	if pericolo != "":
		if not deciso.has(chi):
			deciso[chi] = randf() < bravura
		if deciso[chi]:
			match pericolo:
				"salta":
					inp["jump"] = p.grounded
				"giu":
					inp["down"] = 1.0
				"schiva":
					inp["roll"] = true
					inp["dir"] = 1.0 if p.x < c.indietro() + 3.4 else -1.0      # col fondo dell arena alle spalle si schiva in avanti
			return inp
	var pl: Player = p.main.player
	if pl.hp < pl.max_hp * 0.4 and pl.flasks > 0 and pl.drink_t <= 0.0:
		inp["flask"] = true
	var bene := (12.0 if OS.get_cmdline_user_args().has("--lontanissimo") else 9.0) if lontano else 2.9
	inp["dir"] = 1.0 if dist > bene + 0.4 else (-1.0 if dist < bene - 1.0 and lontano else 0.0)
	if (lontano or dist < 3.6) and pl.st > 25.0:
		inp["attack"] = true
	return inp
