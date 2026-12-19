class_name GargoyleAnteprima
extends Node
## ANTEPRIMA DEL GARGOYLE NEL GIOCO (Atto III, 11 dic): la scultura (tools/gargoyle_scultura.py ->
## assets/boss/gargoyle_scolpito.glb) in una posa ferma in fondo alla Via della Cenere, con la camera, la nebbia e il
## meteo veri. Non e' lo scontro. Dal menu debug, o con --siderun --sidegargoyle (scatti in user://strada_gargoyle_*.png).

const MODELLO := "res://assets/boss/gargoyle_lowpoly.glb"
const SCALA := 3.5
const LAYER := 2

var figura: Node3D
var play: SidePlay
var at := 0.0                      # la cella del custode lungo la via
var t := 0.0
var perni: Dictionary = {}
var testa: Node3D
var collo := Vector3.ZERO
var tubi: Array = []               # per ogni tubo: i quattro perni a catena
var acque: Array = []              # i getti d'acqua di ogni tubo (si spengono quando il tubo si muove)
var occhi_mat: ShaderMaterial
var luci: Array = []               # le luci seguono il custode quando cammina
var luci_pos: Array = []
var base0 := Vector3.ZERO
var start_at := 0.0
var gait_ph := 0.0                 # fase del passo a ragno
var gait_k := 0.0                  # 0 fermo, 1 cammina
var gait_dir := 1.0
var stato := "riposo"
var stato_t := 0.0
var attivo := -1                   # il tubo che sta colpendo
var mira := Vector3.ZERO           # il punto, nel locale del custode, dove colpisce
var colpito := false
var pausa := 1.6
var tubo_pv: Array = [3, 3, 3, 3, 3, 3, 3, 3]
var occhio_pv: Array = [4, 4]
var occhio_mesh: Array = [null, null]
var testa_pv := 8
var morti: Array = [false, false, false, false, false, false, false, false]
var duck := 0.0                    # quanto si abbassa la testa (unita' del modello)
var fine := false
var gocce: Array = []              # i rivoli in caduta: {node, top, t, dur, gy}
var gocce_mat: StandardMaterial3D
var bava_t: Array = [0.3, 0.7, 1.1, 1.5]
var scolo_t: Array = [1.0, 2.2, 3.1, 0.6, 1.8, 2.6, 3.4, 1.2]
const ARENA_DA := 28.0             # l'arena comincia a tante celle dalla fine della via; dentro non si torna indietro
var segno: Node3D = null           # il cerchio sul suolo che mostra dove sta per colpire il tubo
const RAGGIO := 2.6               # quanto arriva un tubo, nelle unita' del modello


## mette il custode "avanti" celle oltre l'eroe, di tre quarti verso la camera, con le sue luci
static func metti(p: SidePlay, avanti := 8.0) -> GargoyleAnteprima:
	var n := GargoyleAnteprima.new()
	var f: Node3D = (load(MODELLO) as PackedScene).instantiate()
	p.sk.vp.add_child(f)
	p.sk.vp.add_child(n)
	p.nodes.append(f)
	p.nodes.append(n)
	n.figura = f
	n.play = p
	n.at = p.x + avanti
	n._rig(f)
	p.road.camera(p.sk, 0.0)
	var at := p.x + avanti
	var way := p.road.heading(at * Game.TS)
	var look := (-way * 0.9 + p.road.toward() * 0.75).normalized()
	f.position = p.node_pos(at, 0.0)
	f.rotation.y = atan2(look.x, look.y)
	f.scale = Vector3.ONE * SCALA
	n.occhi_mat = _materiali(f)
	var cam: Vector3 = f.position + Vector3(p.road.toward().x, 0.0, p.road.toward().y) * 14.0
	var side := Vector3(way.x, 0.0, way.y)
	# la luce principale: fredda, alta, da davanti e da un lato, con ombre vere sulla pietra
	n.luci.append(_luce(p.sk.vp, f.position + Vector3(0, 5.0, 0) + (cam - f.position) * 0.7 - side * 8.0, f.position + Vector3(0, 4.0, 0), Color(0.70, 0.76, 1.0), 2.2, true))
	# un controluce violaceo da dietro, perche' la sagoma si stacchi dallo sfondo
	n.luci.append(_luce(p.sk.vp, f.position + Vector3(0, 8.0, 0) - (cam - f.position) * 0.6 + side * 6.0, f.position + Vector3(0, 5.0, 0), Color(0.62, 0.42, 0.85), 3.4, false))
	n.base0 = f.position
	n.start_at = at
	for l: SpotLight3D in n.luci:
		n.luci_pos.append(l.position)
	return n


static func _materiali(f: Node3D) -> ShaderMaterial:
	var pietra := ShaderMaterial.new()
	pietra.shader = load("res://shaders/gargoyle_pietra.gdshader")
	var acqua := ShaderMaterial.new()
	acqua.shader = load("res://shaders/gargoyle_acqua.gdshader")
	var occhi := ShaderMaterial.new()
	occhi.shader = load("res://shaders/gargoyle_pietra.gdshader")
	occhi.set_shader_parameter("luce_propria", 3.0)
	occhi.set_shader_parameter("forza_filo", 0.0)
	for mi: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
		var nm := String(mi.name)
		mi.material_override = acqua if nm.begins_with("acqua") else (occhi if nm.begins_with("occhi") else pietra)
		mi.layers = 1 | LAYER
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if nm.begins_with("acqua") else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return occhi


static func _luce(vp: Node, at: Vector3, target: Vector3, col: Color, energy: float, shadow: bool) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.spot_range = 60.0
	l.spot_angle = 38.0
	l.spot_attenuation = 0.5
	l.light_cull_mask = LAYER
	l.shadow_enabled = shadow
	l.shadow_bias = 0.04
	vp.add_child(l)
	l.look_at_from_position(at, target, Vector3.UP)
	l.tree_exiting.connect(func() -> void:
		if is_instance_valid(l):
			l.queue_free())
	return l


## dal menu debug: la corsa della Via, in fondo, senza nemici
static func prova(m) -> void:
	if not m.side_run_start(0.0, Campaign.find("a3_via")):
		return
	var p: SidePlay = m.side_road.play
	p._restart_at(p.length - 26.0)
	p.checkpoint = p.x
	m.say("IL BARONE ARACRON: COLPISCI LE BOCCHE DEI TUBI E GLI OCCHI")


## gli scatti: da lontano, e da vicino sul volto
static func scatti(m) -> void:
	m.side_run_start(0.0, Campaign.find("a3_via"))
	var p: SidePlay = m.side_road.play
	m.side_road.frozen = true
	p.use_auto = true
	await SideTest.put(m, p.length - 20.0, 220)
	var n: GargoyleAnteprima = p.custode
	p._place_hero()
	await SideTest.shot(m, "gargoyle_1_lontano")
	print("SCATTO lontano")
	for k in 2:
		await m.get_tree().create_timer(0.45).timeout
		await SideTest.shot(m, "gargoyle_a%d" % k)
	# prova del combattimento: colpi veri attraverso l'esplosione del gioco, sui punti colpibili
	for i in 3:
		for k in 3:
			p._explode(n._quota(n._punta(i)), 0.3, 1.0, Color.WHITE, [])
	print("TUBI PV ", n.tubo_pv)
	for k in 4:
		p._explode(n._quota(n.testa.to_global(n._v(n.perni["occhi"][1]) - n.collo)), 0.3, 1.0, Color.WHITE, [])
	print("OCCHIO PV ", n.occhio_pv)
	await m.get_tree().create_timer(0.8).timeout
	await SideTest.shot(m, "gargoyle_b0")
	for k in 4:
		p._explode(n._quota(n.testa.to_global(n._v(n.perni["occhi"][0]) - n.collo)), 0.3, 1.0, Color.WHITE, [])
	print("STORDITO ", n._stordito(), " TESTA PV ", n.testa_pv)
	await m.get_tree().create_timer(2.0).timeout
	await SideTest.shot(m, "gargoyle_b1")
	for k in 9:
		p._explode(n._quota(n.testa.to_global(n._v(n.perni["centro"]) - n.collo)), 0.3, 1.0, Color.WHITE, [])
	print("FINE ", n.fine, " TESTA PV ", n.testa_pv)
	await m.get_tree().create_timer(1.5).timeout
	await SideTest.shot(m, "gargoyle_b2")
	# il premio: la via chiude il secondo sigillo, salta il vecchio custode e lascia la Pelle di pietra
	m.persist["bosses"]["boss_jailer"] = true
	m.persist["journey"] = m.JOURNEY_N
	var i := 0
	while str(Campaign.list()[i]["id"]) != "a3_via":
		i += 1
	m.persist[Campaign.STEP] = i
	m.persist["bosses"].erase("boss_gargoyle")
	m.persist.erase("pelle_di_pietra")
	var prima: int = m.guardians
	Campaign.side_won(m)
	SideTest.check(m.guardians == prima + 1 and m.persist["bosses"].has("boss_gargoyle"), "il Barone vale il secondo sigillo")
	SideTest.check(str(Campaign.step(m).get("id", "")) == "a3_fonderie", "dopo di lui le Fonderie: " + str(Campaign.step(m).get("id", "")))
	SideTest.check(bool(m.persist.get("pelle_di_pietra", false)), "lascia la Pelle di pietra")
	var pl: Player = m.player
	m.side_run_stop(false)
	m.state = "play"
	pl.inv = 0.0
	pl.pietra_cd = 0.0
	var vita := pl.hp
	pl.hurt(20.0, Vector2.RIGHT)
	SideTest.check(pl.hp == vita and pl.pietra_cd > 0.0, "il primo colpo si rompe sulla pietra")
	pl.inv = 0.0
	pl.hurt(20.0, Vector2.RIGHT)
	SideTest.check(pl.hp < vita, "il secondo passa")
	SideTest._end(m)


## ---------------------------------------------------------------- lo scheletro: testa sul collo, otto tubi a quattro tratti
func _rig(f: Node3D) -> void:
	perni = JSON.parse_string(FileAccess.get_file_as_string("res://data/gargoyle_perni.json"))
	collo = _v(perni["collo"])
	testa = Node3D.new()
	testa.position = collo
	f.add_child(testa)
	for suf in ["_t", "_e0", "_e1"]:
		for mi: MeshInstance3D in f.find_children("*" + suf, "MeshInstance3D", false, false):
			mi.get_parent().remove_child(mi)
			testa.add_child(mi)
			mi.position = -collo
			if suf != "_t" and String(mi.name).begins_with("occhi"):
				occhio_mesh[int(suf.substr(2))] = mi
	for i in 8:
		var d: Dictionary = perni[str(i)]
		var parent: Node3D = f
		var prev := Vector3.ZERO
		var catena: Array = []
		for j in 4:
			var b := _v(d["p"][j])
			var piv := Node3D.new()
			piv.position = b - prev
			parent.add_child(piv)
			var mi := f.find_child("tubi_%d_%d" % [i, j], true, false) as Node3D
			if mi:
				mi.get_parent().remove_child(mi)
				piv.add_child(mi)
				mi.position = -b
			catena.append(piv)
			parent = piv
			prev = b
		tubi.append(catena)
		acque.append(f.find_child("acqua_%d_w" % i, true, false))
	_registra()
	gocce_mat = StandardMaterial3D.new()
	gocce_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gocce_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gocce_mat.albedo_color = Color(0.5, 0.7, 0.8, 0.4)
	gocce_mat.cull_mode = BaseMaterial3D.CULL_DISABLED


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func _process(dt: float) -> void:
	if figura == null or not is_instance_valid(figura) or play == null or tubi.is_empty():
		return
	t += dt
	_cammina(dt)
	_testa(dt)
	_acqua(dt)
	for i in 8:
		if morti[i] or fine:
			_molle(i)
		elif i != attivo:
			_riposo(i)
	if occhi_mat:
		occhi_mat.set_shader_parameter("luce_propria", 2.6 + 1.2 * sin(t * 3.1) + 0.6 * sin(t * 11.0))
	if play.over != "":
		return
	if fine:
		return
	var vicino := absf(play.x - at) < 24.0
	_distanza(dt, absf(play.x - at) < 38.0)
	stato_t += dt
	match stato:
		"riposo":
			pausa -= dt
			if pausa <= 0.0 and vicino and not _stordito_tutti():
				_scegli()
		"carica":
			# la mira insegue l'eroe e si blocca solo nell'ultimo istante: stare fermi o scappare in linea retta non basta
			if stato_t < 0.5:
				var h2 := figura.to_local(play.node_pos(play.x + play.vx * 0.25, 0.0))
				mira = mira.lerp(h2, clampf(dt * 7.0, 0.0, 1.0))
			_pose(attivo, -0.5 * minf(stato_t / 0.85, 1.0), 0.0)
			_segna()
			if stato_t >= 0.85:
				_stato("colpo")
				play.main.snd2("aracron_tubo_colpo", "swing")
		"colpo":
			var k := minf(stato_t / 0.16, 1.0)
			_pose(attivo, lerpf(-0.5, 1.0, k), 1.0)
			if k >= 1.0:
				_stato("appoggio")
				_verifica()
		"appoggio":
			_pose(attivo, 1.0, 1.0)
			if stato_t >= 0.4:
				_stato("ritorno")
		"ritorno":
			var k := 1.0 - minf(stato_t / 0.6, 1.0)
			_pose(attivo, k, 1.0)
			_togli_segno()
			if k <= 0.0:
				var s := attivo
				attivo = -1
				stato = "riposo"
				pausa = randf_range(0.7, 1.2) if _furia() else randf_range(1.1, 1.7)
				if acque[s]:
					acque[s].visible = true


## il cerchio rosso sul suolo: dove arriva il tubo. Lampeggia piu' in fretta man mano che il colpo si avvicina
func _segna() -> void:
	var p := _quota(figura.to_global(mira))
	if segno == null or not is_instance_valid(segno):
		segno = play._cube_node(Vector3(2.0, 0.06, 2.0), Color(1.0, 0.15, 0.1, 0.55))
	segno.position = play.node_pos(p.x, 0.08)
	segno.visible = int(stato_t * (6.0 + stato_t * 12.0)) % 2 == 0 or stato_t > 0.7


func _togli_segno() -> void:
	if segno != null and is_instance_valid(segno):
		play._free(segno)
	segno = null


## cammina come un ragno sui tubi che gli escono dalla schiena: avanza verso l'eroe fino a tenerlo a tiro, indietreggia se gli si sta addosso
func _cammina(dt: float) -> void:
	var mv := 0.0
	if not fine and play.over == "":
		var dist := at - play.x
		var lento := 0.35 if (stato == "colpo" or stato == "appoggio") else 1.0
		if dist > 8.5:
			mv = -1.0
		elif dist < 5.5:
			mv = 1.0
		mv *= lento
		if mv != 0.0:
			var sp := 3.2 if mv < 0.0 else 2.4
			at = clampf(at + mv * sp * dt, play.x + 4.0, maxf(start_at, play.x + 4.0))
	gait_k = move_toward(gait_k, 1.0 if absf(mv) > 0.01 else 0.0, dt * 3.0)
	if absf(mv) > 0.01:
		gait_dir = signf(mv)
	gait_ph += dt * 7.5 * maxf(gait_k, 0.2)
	var bob := 0.06 * gait_k * absf(sin(gait_ph)) * SCALA
	figura.position = play.node_pos(at, 0.0) + Vector3(0, bob, 0)
	var d := figura.position - base0
	for i in luci.size():
		if is_instance_valid(luci[i]):
			(luci[i] as Node3D).position = (luci_pos[i] as Vector3) + d


## quando restano meno di quattro tubi o un occhio e' spento si infuria: pause piu' brevi e sputi a ventaglio
func _furia() -> bool:
	var vivi := 0
	for m: bool in morti:
		if not m:
			vivi += 1
	return vivi <= 4 or occhio_pv[0] <= 0 or occhio_pv[1] <= 0


## sputo d'acqua dalla bocca (si schiva saltando o con la schivata) e onda di urto sul selciato (si salta):
## cosi' tenersi lontani non basta, e dalla distanza dei tubi si resta sotto tiro
var sputo_t := 2.2
var sputo_pre := -1.0
var onda_t := 5.0
var onda_pre := -1.0
var proiettili: Array = []         # {tipo, x, h, vx, vh, node, t}


func _distanza(dt: float, vicino: bool) -> void:
	_proiettili(dt)
	if fine or not vicino:
		return
	# un attacco alla volta: sputo e onda partono solo quando i tubi sono a riposo, cosi' si capisce cosa arriva
	sputo_t -= dt
	if sputo_pre < 0.0 and sputo_t <= 0.0 and stato == "riposo" and onda_pre < 0.0 and pausa > 0.5:
		sputo_pre = 0.8
		sputo_t = randf_range(3.0, 4.2) if _furia() else randf_range(4.2, 5.8)
	if sputo_pre >= 0.0:
		sputo_pre -= dt
		if occhi_mat:
			occhi_mat.set_shader_parameter("luce_propria", 7.0)
		if sputo_pre < 0.0:
			_sputa()
	onda_t -= dt
	if onda_pre < 0.0 and onda_t <= 0.0 and stato == "riposo" and sputo_pre < 0.0 and pausa > 0.5:
		onda_pre = 0.8
		onda_t = randf_range(5.0, 6.5) if _furia() else randf_range(7.0, 9.0)
	if onda_pre >= 0.0:
		onda_pre -= dt
		play.shake = maxf(play.shake, 0.25)
		if onda_pre < 0.0:
			_onda()


func _bocca() -> Vector2:
	return _quota(testa.to_global(_v(perni["bocca"][0]) - collo))


func _sputa() -> void:
	var m := _bocca()
	var n := 3 if _furia() else 1
	var verso := signf(play.x - m.x)
	if verso == 0.0:
		verso = -1.0
	for k in n:
		var dx := play.x + play.vx * 0.3 - m.x
		var dh := play.h + 0.9 - m.y + (k - (n - 1) * 0.5) * 2.2
		var d := Vector2(dx, dh)
		if d.length() < 0.1:
			d = Vector2(verso, 0.0)
		d = d.normalized() * 13.0
		var node := play._cube_node(Vector3(0.42, 0.42, 0.42), Color(0.25, 0.55, 1.0, 0.72))
		node.position = play.node_pos(m.x, m.y)
		proiettili.append({"tipo": "sputo", "x": m.x, "h": m.y, "vx": d.x, "vh": d.y, "node": node, "t": 0.0})
	play.main.snd2("aracron_sputo", "hit")


func _onda() -> void:
	var m := _bocca()
	var verso := signf(play.x - at)
	if verso == 0.0:
		verso = -1.0
	play.shake = maxf(play.shake, 0.7)
	play.burst(at, 0.3, Color(0.4, 0.38, 0.42), 14, 1.4, 0.2)
	var node := play._cube_node(Vector3(0.5, 0.5, 2.2), Color(0.3, 0.5, 0.85, 0.72))
	node.position = play.node_pos(at, 0.3)
	proiettili.append({"tipo": "onda", "x": at + verso * 3.0, "h": 0.3, "vx": verso * 9.5, "vh": 0.0, "node": node, "t": 0.0})
	play.main.snd2("aracron_onda", "hit")


func _proiettili(dt: float) -> void:
	for i in range(proiettili.size() - 1, -1, -1):
		var q: Dictionary = proiettili[i]
		q["t"] = float(q["t"]) + dt
		q["x"] = float(q["x"]) + float(q["vx"]) * dt
		q["h"] = float(q["h"]) + float(q["vh"]) * dt
		var node: Node3D = q["node"]
		var gone := fine or play.over != "" or float(q["t"]) > 4.5
		var sputo: bool = q["tipo"] == "sputo"
		if is_instance_valid(node):
			node.position = play.node_pos(float(q["x"]), float(q["h"]))
		var hx := absf(float(q["x"]) - play.x)
		if sputo:
			# scia di gocce blu dietro al getto, cosi' si legge che e' acqua
			play.burst(float(q["x"]), float(q["h"]), Color(0.3, 0.6, 1.0, 0.6), 2, 0.25, 0.08)
			if hx < 0.8 and absf(float(q["h"]) - (play.h + 0.9)) < 1.0:
				play.strike_hero(11.0, -1.0)
				play.burst(float(q["x"]), float(q["h"]), Color(0.3, 0.6, 1.0, 0.6), 10, 1.0, 0.1)
				gone = true
			elif float(q["h"]) < 0.1:
				play.burst(float(q["x"]), 0.15, Color(0.3, 0.6, 1.0, 0.6), 6, 0.8, 0.1)
				gone = true
		else:
			if hx < 0.9 and play.h < 0.6:
				play.strike_hero(12.0, -1.0)
				gone = true
			if int(float(q["t"]) * 20.0) % 2 == 0:
				play.burst(float(q["x"]), 0.2, Color(0.3, 0.5, 0.85, 0.6), 2, 0.5, 0.1)
		if gone:
			play._free(node)
			proiettili.remove_at(i)


func _stordito_tutti() -> bool:
	for m: bool in morti:
		if not m:
			return false
	return true


## un tubo tagliato o il boss morto: pende molle, in una curva verso il suolo
func _molle(i: int) -> void:
	var c: Array = tubi[i]
	var d: Dictionary = perni[str(i)]
	var r := _v(d["tip"]) - _v(d["p"][0])
	var ax := r.cross(Vector3.UP)
	ax = ax.normalized() if ax.length() > 0.01 else Vector3.RIGHT
	var q0 := Quaternion(ax, -0.5)
	(c[0] as Node3D).quaternion = (c[0] as Node3D).quaternion.slerp(q0, 0.05)
	for j in range(1, 4):
		(c[j] as Node3D).quaternion = (c[j] as Node3D).quaternion.slerp(Quaternion(ax, -0.45), 0.05)


func _stato(n: String) -> void:
	stato = n
	stato_t = 0.0


## sceglie un tubo, tra quelli che arrivano all'eroe, e prende la mira sul punto dove si trova ora
func _scegli() -> void:
	var hero := figura.to_local(play.node_pos(play.x, 0.0))
	var best := -1
	var bd := 1e9
	for i in 8:
		if morti[i]:
			continue
		var b := _v(perni[str(i)]["p"][0])
		var dd := Vector2(hero.x - b.x, hero.z - b.z).length()
		dd += randf() * 0.8
		if dd < bd:
			bd = dd
			best = i
	if best < 0:
		return
	attivo = best
	mira = hero
	var ciechi := int(occhio_pv[0] <= 0) + int(occhio_pv[1] <= 0)
	if ciechi > 0:
		mira.x += randf_range(-1.0, 1.0) * (1.4 if ciechi == 1 else 3.6)
	colpito = false
	if acque[best]:
		acque[best].visible = false
	_stato("carica")
	play.main.snd2("aracron_tubo_carica", "")


## carica = indietro, colpo = verso mira. k va da -0.5 (caricato) a 1 (arrivato); verso = 1 se mira, 0 se solo carica
func _pose(i: int, k: float, _verso: float) -> void:
	var d: Dictionary = perni[str(i)]
	var b := _v(d["p"][0])
	var r := (_v(d["tip"]) - b).normalized()
	var m := mira
	m.y = 0.25
	var l := m - b
	var reach := RAGGIO * 1.45
	if l.length() > reach:
		l = l.normalized() * reach
	var dir := l.normalized()
	var q := Quaternion(r, dir)
	var ax := r.cross(dir)
	if ax.length() < 0.01:
		ax = Vector3.RIGHT
	ax = ax.normalized()
	var c: Array = tubi[i]
	if k >= 0.0:
		(c[0] as Node3D).quaternion = Quaternion.IDENTITY.slerp(q, k)
	else:
		(c[0] as Node3D).quaternion = Quaternion(ax, k * 0.6)
	var fr := absf(k)
	for j in range(1, 4):
		(c[j] as Node3D).quaternion = Quaternion(ax, 0.22 * fr * sin(t * 14.0 - j * 0.9) * (0.4 if k >= 0.0 else 1.0))


func _riposo(i: int) -> void:
	var c: Array = tubi[i]
	var d: Dictionary = perni[str(i)]
	var b := _v(d["p"][0])
	var r := _v(d["tip"]) - b
	var ax := r.cross(Vector3.UP)
	ax = ax.normalized() if ax.length() > 0.01 else Vector3.RIGHT
	var ph := gait_ph + (PI if i % 2 == 1 else 0.0)
	var sweep := 0.32 * gait_k * sin(ph) * gait_dir
	var lift := 0.34 * gait_k * maxf(0.0, cos(ph))
	(c[0] as Node3D).quaternion = Quaternion(Vector3.UP, sweep) * Quaternion(ax, 0.05 * sin(t * 0.9 + i * 1.7) + lift)
	for j in range(1, 4):
		(c[j] as Node3D).quaternion = Quaternion(ax, 0.07 * sin(t * 1.4 + i * 1.3 + j * 0.8) - 0.18 * lift * (1.0 if j == 1 else 0.3))


func _testa(dt: float) -> void:
	var hero := figura.to_local(play.node_pos(play.x, 1.0))
	var yaw := clampf(atan2(hero.x - collo.x, hero.z - collo.z), -0.6, 0.6) * 0.5
	var meta := 0.0
	if fine:
		meta = 0.85
	elif _stordito():
		meta = 0.6
	elif stato == "appoggio" or stato == "colpo":
		meta = 0.4
	duck = lerpf(duck, meta, clampf(dt * 3.0, 0.0, 1.0))
	var pitch := 0.04 * sin(t * 0.7)
	if fine or _stordito():
		pitch += 0.35
	if stato == "carica":
		pitch -= 0.12
	elif stato == "colpo" or stato == "appoggio":
		pitch += 0.2
	var target := Basis.from_euler(Vector3(pitch, yaw, 0.03 * sin(t * 0.5)))
	testa.basis = testa.basis.slerp(target, clampf(dt * 5.0, 0.0, 1.0))
	testa.position = collo + Vector3(0, 0.02 * sin(t * 1.3) - duck, 0.7 * duck)


## il tubo e' arrivato: se la bocca e' vicina all'eroe lo colpisce
func _verifica() -> void:
	if colpito or attivo < 0:
		return
	var punta := (tubi[attivo][3] as Node3D).to_global(_v(perni[str(attivo)]["tip"]) - _v(perni[str(attivo)]["p"][3]))
	var hero := play.node_pos(play.x, 0.9)
	if punta.distance_to(hero) < 1.7:
		colpito = true
		play.strike_hero(13.0, -1.0)
	play.shake = maxf(play.shake, 0.35)


## ---------------------------------------------------------------- i punti colpibili: bocche dei tubi, occhi, testa (solo se stordito)
func _quota(w: Vector3) -> Vector2:
	var way := play.road.heading(at * Game.TS)
	var dw := Vector2(w.x - figura.position.x, w.z - figura.position.z)
	return Vector2(at + dw.dot(way), w.y - play.sk.elev_at(w.x, w.z))


func _registra() -> void:
	for i in 8:
		var k := i
		play.bersagli.append({"pos": func() -> Vector2: return _quota(_punta(k)), "r": 0.9, "hit": func(h: bool) -> void: _colpo_tubo(k, h)})
	for e in 2:
		var k := e
		play.bersagli.append({"pos": func() -> Vector2: return _quota(testa.to_global(_v(perni["occhi"][k]) - collo)), "r": 0.75, "hit": func(h: bool) -> void: _colpo_occhio(k, h)})
	play.bersagli.append({"pos": func() -> Vector2: return _quota(testa.to_global(_v(perni["centro"]) - collo)), "r": 1.6, "hit": func(h: bool) -> void: _colpo_testa(h)})


func _punta(i: int) -> Vector3:
	var d: Dictionary = perni[str(i)]
	return (tubi[i][3] as Node3D).to_global(_v(d["tip"]) - _v(d["p"][3]))


func _scintilla(w: Vector3, col: Color, n := 6) -> void:
	var q := _quota(w)
	play.burst(q.x, q.y, col, n, 0.8, 0.1)
	play.main.snd2("aracron_colpito", "hit")


func _colpo_tubo(i: int, heavy: bool) -> void:
	if morti[i] or fine:
		return
	tubo_pv[i] -= 2 if heavy else 1
	_scintilla(_punta(i), Color(0.55, 0.4, 0.3))
	if tubo_pv[i] <= 0:
		morti[i] = true
		_scintilla(_punta(i), Color(0.35, 0.4, 0.5), 18)
		play.main.snd2("aracron_tubo_rotto", "slam")
		if acque[i]:
			acque[i].visible = false
		play.shake = 0.5
		if attivo == i:
			_togli_segno()
			attivo = -1
			stato = "riposo"
			pausa = 1.0


func _colpo_occhio(e: int, heavy: bool) -> void:
	if occhio_pv[e] <= 0 or fine:
		return
	occhio_pv[e] -= 2 if heavy else 1
	var w := testa.to_global(_v(perni["occhi"][e]) - collo)
	_scintilla(w, Color(1.0, 0.8, 0.5))
	if occhio_pv[e] <= 0:
		_scintilla(w, Color(1.0, 0.9, 0.6), 16)
		play.main.snd2("aracron_occhio_spento", "slam")
		play.shake = 0.5
		if occhio_mesh[e]:
			(occhio_mesh[e] as Node3D).visible = false


func _colpo_testa(heavy: bool) -> void:
	if fine:
		return
	if not _stordito():
		_scintilla(testa.to_global(_v(perni["centro"]) - collo), Color(0.6, 0.6, 0.65), 3)
		return
	testa_pv -= 2 if heavy else 1
	_scintilla(testa.to_global(_v(perni["centro"]) - collo), Color(0.7, 0.7, 0.75), 8)
	if testa_pv <= 0:
		_muori()


func _stordito() -> bool:
	if occhio_pv[0] <= 0 and occhio_pv[1] <= 0:
		return true
	for m: bool in morti:
		if not m:
			return false
	return true


func _muori() -> void:
	fine = true
	_togli_segno()
	attivo = -1
	stato = "morto"
	play.main.snd2("aracron_morte", "boom_big")
	play.shake = 1.2
	for k in 8:
		if acque[k]:
			acque[k].visible = false
	_scintilla(testa.to_global(_v(perni["centro"]) - collo), Color(0.6, 0.6, 0.7), 40)
	play.main.player.add_souls(600)
	play.bersagli.clear()


## ---------------------------------------------------------------- l'acqua: rivoli sottili che cadono dritti, non seguono i tubi
func _acqua(dt: float) -> void:
	if not fine:
		for k in 4:
			bava_t[k] -= dt
			if bava_t[k] <= 0.0:
				bava_t[k] = randf_range(0.4, 1.5)
				var w := testa.to_global(_v(perni["bocca"][k]) - collo)
				if randf() < 0.6:
					_goccia(w, 0.03, randf_range(0.08, 0.22))
				else:
					_goccia(w, 0.026, randf_range(0.5, 1.2))
		for i in 8:
			scolo_t[i] -= dt
			if scolo_t[i] <= 0.0:
				scolo_t[i] = randf_range(2.0, 5.5)
				if not (i == attivo and stato != "riposo"):
					_goccia(_punta(i), 0.035, randf_range(0.5, 1.4))
	var done: Array = []
	for g: Dictionary in gocce:
		g["t"] = float(g["t"]) + dt
		var top: Vector3 = g["top"]
		var tt: float = g["t"]
		var gy: float = g["gy"]
		var dur: float = g["dur"]
		var front := maxf(gy, top.y - 5.0 * tt * tt)
		var tail := top.y if tt <= dur else top.y - 5.0 * (tt - dur) * (tt - dur)
		var node: MeshInstance3D = g["node"]
		if tail <= gy + 0.02 or tail - front < 0.02:
			if tt > dur:
				done.append(g)
				continue
		node.position = Vector3(top.x, front + (tail - front) * 0.5, top.z)
		node.scale = Vector3(1.0, maxf(tail - front, 0.02), 1.0)
	for g in done:
		(g["node"] as Node).queue_free()
		gocce.erase(g)


func _goccia(top: Vector3, r: float, dur: float) -> void:
	var mi := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = r
	cil.bottom_radius = r
	cil.height = 1.0
	cil.radial_segments = 4
	cil.rings = 0
	mi.mesh = cil
	mi.material_override = gocce_mat
	mi.layers = 1 | LAYER
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	figura.get_parent().add_child(mi)
	mi.position = top
	gocce.append({"node": mi, "top": top, "t": 0.0, "dur": dur, "gy": play.sk.elev_at(top.x, top.z)})


func _exit_tree() -> void:
	if segno != null and is_instance_valid(segno):
		segno.queue_free()
	for q: Dictionary in proiettili:
		if is_instance_valid(q["node"]):
			(q["node"] as Node).queue_free()
	for g: Dictionary in gocce:
		if is_instance_valid(g["node"]):
			(g["node"] as Node).queue_free()
