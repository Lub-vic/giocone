class_name GargoyleAnteprima
extends Node
## ANTEPRIMA DEL GARGOYLE NEL GIOCO (Atto III, 11 dic): la scultura (tools/gargoyle_scultura.py ->
## assets/boss/gargoyle_scolpito.glb) in una posa ferma in fondo alla Via della Cenere, con la camera, la nebbia e il
## meteo veri. Non e' lo scontro. Dal menu debug, o con --siderun --sidegargoyle (scatti in user://strada_gargoyle_*.png).

const MODELLO := "res://assets/boss/gargoyle_lowpoly.glb"
const SCALA := 3.5
const SVEGLIA := 38.0      # celle: da qui in poi si muove verso l'eroe
const VISTA := 60.0
const LAYER := 2

var figura: Node3D
var play: SidePlay
var at := 0.0                      # la cella del custode lungo la via
var t := 0.0
var perni: Dictionary = {}
var testa: Node3D
var collo := Vector3.ZERO
var tubi: Array = []               # per ogni tubo: i quattro perni a catena
var occhi_mat: ShaderMaterial
var luci: Array = []               # le luci seguono il custode quando cammina
var luci_pos: Array = []
var base0 := Vector3.ZERO
var start_at := 0.0
var stato := "riposo"
var stato_t := 0.0
var attivo := -1                   # il tubo che sta colpendo
var colpito := false
var battuto := false               # la mazzata ha gia' toccato terra
var pausa := 1.6
# LA LOTTA (24 dic: era troppo facile): i due occhi spenti (o tutti i tubi tagliati) lo stordiscono per poco e la testa si
# apre; ogni apertura vale al piu' un terzo della vita, poi si rialza riacceso, piu' veloce e con attacchi in fila. Le vite
# sono in colpi leggeri (il pesante vale due), i danni una parte della vita dell'eroe: cosi' tiene a qualunque livello
const TUBO_PV := 3.0
const OCCHIO_PV := 4.0
const TUBI_STORDITO := 3                   # tanti tubi tagliati e crolla: la strada di chi combatte da terra
const TESTA_PV := 28.0
const STORDITO_T := 9.0
const RITMO := [1.0, 1.08, 1.16]           # per fase: quanto svelto carica e torna indietro
const FILA := [1, 1, 2]                    # quanti colpi di tubo uno dietro l'altro
const PAUSA := [1.7, 1.45, 1.25]            # e il respiro dopo la fila
const SPUTI := [1, 1, 3]                   # palle per bordata
const RAFFICHE := [1, 1, 1]                # bordate di fila
const ONDE := [1, 1, 2]
const DANNO := {"mazzata": 0.14, "spazzata": 0.12, "sputo": 0.08, "onda": 0.09}
var fase := 0
var spia := OS.get_cmdline_user_args().has("--spia")
var stordito_t := 0.0
var fila := 0
var raffica := 0
var onde := 0
var ferito := [0.0, 0.0, 0.0]              # tubi, occhi, testa: un fendente solo non vale per due
var tubo_pv: Array = [TUBO_PV, TUBO_PV, TUBO_PV, TUBO_PV, TUBO_PV, TUBO_PV, TUBO_PV, TUBO_PV]
var occhio_pv: Array = [OCCHIO_PV, OCCHIO_PV]
var occhio_mesh: Array = [null, null]
var testa_pv := TESTA_PV
var morti: Array = [false, false, false, false, false, false, false, false]
var duck := 0.0                    # quanto si abbassa la testa (unita' del modello)
var fine := false
var acqua: AcquaViva               # getti, schizzi, bordate e onde
var mossa_w: Array = []
var bocca_w: Array = []            # le bocche dei tubi al passo prima: l'acqua eredita il loro movimento
var rotto_t: Array = [9.0, 9.0, 9.0, 9.0, 9.0, 9.0, 9.0, 9.0]      # da quanto il tubo e' spezzato
var fine_t := 0.0
const ARENA_DA := 28.0             # l'arena comincia a tante celle dalla fine della via; dentro non si torna indietro
var segno: MeshInstance3D = null   # l'avviso rosso a terra (zona_rossa, lo stesso della Cosa)
var segno_da := Vector3.INF        # dove stava la mira quando e' stato steso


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
	pietra.shader = load("res://shaders/gargoyle_pietra_cel.gdshader")
	var occhi := ShaderMaterial.new()
	occhi.shader = load("res://shaders/gargoyle_pietra_cel.gdshader")
	occhi.set_shader_parameter("luce_propria", 3.0)
	occhi.set_shader_parameter("forza_filo", 0.0)
	for mi: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
		var nm := String(mi.name)
		mi.material_override = occhi if nm.begins_with("occhi") else pietra
		CelColossi.pietra_liscia(mi)
		mi.layers = 1 | LAYER
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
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
	DebugKit.tappa(m, Campaign.list().find(Campaign.find("a3_via")))      # oggetti e livello di chi ci arriva
	m.persist["casellante"] = true
	if not m.side_run_start(0.0, Campaign.find("a3_via")):
		return
	var p: SidePlay = m.side_road.play
	p._restart_at(p.length - 26.0)
	p.checkpoint = p.x
	m.say("IL BARONE ARACRON: COLPISCI LE BOCCHE DEI TUBI E GLI OCCHI")


## gli scatti: da lontano, e da vicino sul volto
static func scatti(m) -> void:
	if OS.get_cmdline_user_args().has("--partita"):
		await _partita(m)
		return
	m.side_run_start(0.0, Campaign.find("a3_via"))
	var p: SidePlay = m.side_road.play
	m.side_road.frozen = true
	p.use_auto = true
	await SideTest.put(m, p.length - 20.0)
	m.player.inv = 999.0      # sta fermo davanti al boss: se morisse la strada si chiuderebbe a meta' prova
	m.ensure_area(m.player.position, 2)
	await SideTest.frames(m, 220)
	var n: GargoyleAnteprima = p.custode
	p._place_hero()
	await SideTest.shot(m, "gargoyle_1_lontano")
	print("SCATTO lontano")
	if OS.get_cmdline_user_args().has("--continua"):      # il conto sotto GAME OVER
		m.side_road.frozen = false
		p.die()
		await m.get_tree().create_timer(1.5).timeout
		await SideTest.shot(m, "gargoyle_continua")
		m.get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--aracronfilm"):      # ripresa: fotogrammi in user://aracron_film, con --fixed-fps 30
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://aracron_film"))
		if OS.get_cmdline_user_args().has("--cel"):      # la prova del cell shading, in movimento
			CelColossi.metti(m, true)
			await SideTest.frames(m, 4)
		var prima: Array = []
		var salto := [0.0, ""]
		var lungo := 0.0
		var camera_y: Array = []
		var breve := OS.get_cmdline_user_args().has("--breve")      # solo l'acqua: bordata, onda e i due colpi, 10 secondi
		for k in (260 if breve else 750):
			if breve:
				if k == 10 or k == 95:
					n.stato = "riposo"
					n.pausa = 3.0
					n.sputo_pre = 0.8 if k == 10 else -1.0
					n.onda_pre = 0.8 if k == 95 else -1.0
					n.sputo_t = 99.0
					n.onda_t = 99.0
				if k == 180:
					n.pausa = 0.0
			if k == 510:      # si taglia un tubo d'appoggio
				n.tubo_pv[4] = 1.0
				n._colpo_tubo(4, true)
			if k == 585:      # un occhio, poi l'altro: stordito, la testa crolla
				n.occhio_pv = [1.0, 1.0]
				for q in 2:
					n.ferito = [0.0, 0.0, 0.0]
					n._colpo_occhio(q, true)
			if k == 660:
				n.fase = 2
				n.testa_pv = 1.0
				n._colpo_testa(true)
			p._smorza(1.0 / 30.0)      # la strada e' ferma: camera e detriti vanno mandati avanti da qui
			p._update_debris(1.0 / 30.0)
			camera_y.append(p.sk.cam.position)
			await RenderingServer.frame_post_draw
			if not breve or k % 2 == 0:
				m.get_viewport().get_texture().get_image().save_jpg("user://aracron_film/f_%04d.jpg" % k, 0.92)
			for i in 8:
				for q in 5:
					var w: Vector3 = n.punti[i][q]
					if not prima.is_empty() and n.stato != "colpo" and not (n.stato == "appoggio" and n.stato_t < 0.05):
						var s: float = w.distance_to(prima[i * 5 + q])
						if s > salto[0]:
							salto = [s, "tubo %d punto %d %s %s fotogramma %d" % [i, q, n.tipo, n.stato, k]]
					if q < 4:
						lungo = maxf(lungo, absf(w.distance_to(n.punti[i][q + 1]) - float(n.lung[i][q])))
			prima = []
			for i in 8:
				prima.append_array(n.punti[i])
			await m.get_tree().process_frame
		var vibra := 0      # quante volte la camera inverte di netto la direzione da un fotogramma all'altro
		var ampia := 0.0
		for k in range(2, camera_y.size()):
			var d1: Vector3 = camera_y[k - 1] - camera_y[k - 2]
			var d2: Vector3 = camera_y[k] - camera_y[k - 1]
			ampia = maxf(ampia, d2.length())
			if d1.dot(d2) < 0.0 and minf(d1.length(), d2.length()) > 0.01:
				vibra += 1
		print("ARACRON camera: inversioni ", vibra, " su ", camera_y.size(), " fotogrammi, spostamento massimo ", snappedf(ampia, 0.001))
		print("ARACRON salto massimo fuori dal colpo ", snappedf(salto[0], 0.01), " celle: ", salto[1], "  allungamento massimo ", snappedf(lungo, 0.01))
		m.get_tree().quit()
		return
	for k in 2:
		await m.get_tree().create_timer(0.45).timeout
		await SideTest.shot(m, "gargoyle_a%d" % k)
	# prova del combattimento: colpi veri attraverso l'esplosione del gioco, sui punti colpibili
	# (il personaggio e' fermo e i tempi sono veri: fra un colpo e l'altro si azzera l'attesa)
	var batti := func(dove: Callable, volte: int) -> void:
		for k in volte:
			n.ferito = [0.0, 0.0, 0.0]
			p._explode(dove.call(), 0.3, 1.0, Color.WHITE, [])
	var occhio := func(e: int) -> Vector2: return n._quota(n.testa.to_global(_v(n.perni["occhi"][e]) - n.collo))
	var centro := func() -> Vector2: return n._quota(n.testa.to_global(_v(n.perni["centro"]) - n.collo))
	for i in 3:
		batti.call(func() -> Vector2: return n._quota(n._punta(i)), int(TUBO_PV))
	SideTest.check(n.morti.count(true) >= 3 and n._stordito(), "tre tubi tagliati e crolla: " + str(n.tubo_pv))
	await SideTest.shot(m, "gargoyle_b0")
	n.reset()
	for giro in 3:
		n.ferito = [0.0, 0.0, 0.0]
		n._colpo_testa(true)
		SideTest.check(n.testa_pv == TESTA_PV * (3 - giro) / 3.0, "con gli occhi accesi la testa non si ferisce")
		for e in 2:
			for k in int(OCCHIO_PV):
				n.ferito = [0.0, 0.0, 0.0]
				n._colpo_occhio(e, false)
		SideTest.check(n._stordito(), "spenti gli occhi resta stordito")
		await m.get_tree().create_timer(1.6).timeout
		await SideTest.shot(m, "gargoyle_b%d" % (1 + giro))
		batti.call(centro, int(TESTA_PV))
		if giro < 2:
			SideTest.check(not n._stordito() and n.fase == giro + 1 and not n.morti.has(true), "a un terzo si rialza intero, fase %d" % n.fase)
			await m.get_tree().create_timer(1.2).timeout
			await SideTest.shot(m, "gargoyle_f%d" % n.fase)
		if giro == 0:      # se l'eroe cade si ricomincia da capo
			n.reset()
			SideTest.check(n.testa_pv == TESTA_PV and n.fase == 0, "dopo una caduta torna intero")
			n.testa_pv = TESTA_PV * 2.0 / 3.0
			n.fase = 1
	SideTest.check(n.fine, "alla terza apertura muore")
	await m.get_tree().create_timer(1.5).timeout
	await SideTest.shot(m, "gargoyle_b4")
	if OS.get_cmdline_user_args().has("--coinscatti"):
		await m.get_tree().create_timer(1.5).timeout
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
	_registra()


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func _process(dt: float) -> void:
	_muovi(minf(dt, 0.05))
	if acqua != null and is_instance_valid(acqua):
		acqua.passo(minf(dt, 0.05))


func _muovi(dt: float) -> void:
	if figura == null or not is_instance_valid(figura) or play == null or tubi.is_empty():
		return
	t += dt
	if riposo.is_empty():
		ancora = figura.position
		volta = figura.rotation.y
		_prepara_tubi()
		acqua = AcquaViva.crea(figura.get_parent(), play.sk.elev_at, play.sk.cam)
	var in_vista: bool = at - play.x < VISTA and not (play.casellante != null and play.casellante.active())
	figura.visible = in_vista
	for l in luci:
		if is_instance_valid(l):
			(l as Node3D).visible = in_vista
	_cammina(dt)
	_corpo(dt)
	_testa(dt)
	_tubi(dt)
	_acqua(dt)
	if occhi_mat:
		occhi_mat.set_shader_parameter("luce_propria", 2.6 + 1.2 * sin(t * 3.1) + 0.6 * sin(t * 11.0))
	if play.over != "":
		return
	if fine:
		return
	var vicino := absf(play.x - at) < 24.0
	_distanza(dt, absf(play.x - at) < 38.0)
	for k in 3:
		ferito[k] = maxf(0.0, float(ferito[k]) - dt)
	if stordito_t > 0.0:
		stordito_t -= dt
		if stordito_t <= 0.0:
			_si_rialza()
		return
	stato_t += dt * (float(RITMO[fase]) if stato == "carica" or stato == "ritorno" else 1.0)
	match stato:
		"riposo":
			pausa -= dt
			if pausa <= 0.0 and vicino:
				_scegli()
		"carica":
			# la mira insegue l'eroe e si blocca solo nell'ultimo istante: stare fermi o scappare in linea retta non basta
			if stato_t < 0.5:
				var h2 := _mirato(play.node_pos(play.x + play.vx * 0.25, 0.0))
				mira_w = mira_w.lerp(h2, clampf(dt * 7.0, 0.0, 1.0))
				if tipo == "spazzata":
					arco_r = _raggio()
			_segna()
			if stato_t >= (CARICA_SPAZZATA if tipo == "spazzata" else 0.85):
				_stato("colpo")
				play.main.snd2("aracron_tubo_colpo", "swing")
		"colpo":
			if tipo == "spazzata":
				_verifica_spazzata()
				if stato_t >= SPAZZA_T * 0.6:
					_segno_svanisce()
				if stato_t >= SPAZZA_T:
					_stato("appoggio")
			elif stato_t >= 0.16:
				_stato("appoggio")
				battuto = false
		"appoggio":
			if tipo == "mazzata" and not battuto:      # adesso il tubo e' a terra: prima sarebbe ancora per aria
				battuto = true
				_verifica()
				_segno_svanisce()
				acqua.corona(punti[attivo][4] if attivo >= 0 else mira_w, Vector3.ZERO, 3.4, 8)
			if stato_t >= (0.25 if tipo == "spazzata" else 0.95):      # la mazzata resta a terra: e' il momento di colpire il tubo
				_togli_segno()
				_stato("ritorno")
		"ritorno":
			if stato_t >= RITORNO:
				var s := attivo
				attivo = -1
				if not PENSILI.has(s):      # torna a reggere il corpo
					piede[s]["a"] = _casa(s)
					piede[s]["t"] = -1.0
				bocca_v[s] = Vector3.ZERO
				stato = "riposo"
				fila -= 1
				pausa = 0.12 if fila > 0 else float(PAUSA[fase]) * randf_range(0.85, 1.2)


const CARICA_SPAZZATA := 1.0
const SPAZZA_T := 0.42
const RITORNO := 0.7
var mira_w := Vector3.ZERO      # il punto della via dove colpisce, nel mondo
var errore := Vector3.ZERO      # da cieco sbaglia


func _mirato(p: Vector3) -> Vector3:
	return p + errore


## la spazzata passa poco oltre l'eroe
func _raggio() -> float:
	return clampf(Vector2(mira_w.x - ancora.x, mira_w.z - ancora.z).length() + 0.7, 3.5, 10.0)


## mentre la bocca attraversa la via, chi sta nella striscia e non e' in aria viene falciato
func _verifica_spazzata() -> void:
	if colpito or attivo < 0:
		return
	var q := _quota(punti[attivo][4])
	var way := play.road.heading(at * Game.TS)
	var fuori := absf(Vector2((punti[attivo][4] as Vector3).x - ancora.x, (punti[attivo][4] as Vector3).z - ancora.z).dot(way.orthogonal()))
	if fuori < 1.5 and play.h < 0.7 and play.x > q.x - 0.7 and play.x < q.x + 2.6:
		colpito = true
		_ferisce("spazzata")


## l'avviso a terra, lo stesso di ASSIMILAZIONE: un disco dove batte la mazzata, una falce dove passa la spazzata. Si
## riempie fino al momento del colpo (la falce dalla parte da cui arriva il tubo), poi lampeggia e svanisce
func _segna() -> void:
	if segno == null or not is_instance_valid(segno):
		segno = MeshInstance3D.new()
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/zona_rossa.gdshader")
		m.set_shader_parameter("scia", 1 if tipo == "spazzata" else 0)
		m.render_priority = 2
		segno.material_override = m
		segno.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		play.sk.vp.add_child(segno)
		segno_da = Vector3.INF
	var dove := mira_w if tipo == "mazzata" else Vector3(arco_r, 0.0, spazza)
	if segno_da.distance_to(dove) > 0.03:
		segno_da = dove
		segno.mesh = _stendi()
	(segno.material_override as ShaderMaterial).set_shader_parameter("avanti", clampf(stato_t / (CARICA_SPAZZATA if tipo == "spazzata" else 0.85), 0.0, 1.0))


const SEGNO_R := 1.5


func _stendi() -> ArrayMesh:
	var nu := 20
	var nv := 8
	var way := play.road.heading(at * Game.TS)
	var verso := -Vector3(way.x, 0, way.y)
	var ap := asin(clampf(2.5 / maxf(arco_r - 0.9, 2.6), 0.0, 0.95))
	var vs := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in nu + 1:
		for j in nv + 1:
			var u := float(i) / nu
			var v := float(j) / nv * 2.0 - 1.0
			var p: Vector3
			if tipo == "spazzata":
				p = ancora + verso.rotated(Vector3.UP, lerpf(ap, -ap, u) * spazza) * (arco_r - 0.9 + v * 1.6)
				uv.append(Vector2(u, v))
			else:      # cerchi concentrici: il bordo resta tondo
				var a := TAU * u
				var q := Vector2(cos(a), sin(a)) * (v * 0.5 + 0.5)
				p = mira_w + Vector3(q.x, 0, q.y) * SEGNO_R
				uv.append(q)
			vs.append(Vector3(p.x, play.sk.elev_at(p.x, p.z) + 0.11, p.z))
			if i < nu and j < nv:
				var k := i * (nv + 1) + j
				idx.append_array(PackedInt32Array([k, k + nv + 1, k + nv + 2, k, k + nv + 2, k + 1]))
	var m := []
	m.resize(Mesh.ARRAY_MAX)
	m[Mesh.ARRAY_VERTEX] = vs
	m[Mesh.ARRAY_TEX_UV] = uv
	m[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m)
	return am


## dopo il colpo l'avviso fa il suo lampo e svanisce da solo, anche se il tubo intanto torna indietro
func _segno_svanisce() -> void:
	if segno == null or not is_instance_valid(segno):
		return
	var s := segno
	segno = null
	var m := s.material_override as ShaderMaterial
	m.set_shader_parameter("avanti", 1.0)
	var tw := s.create_tween()
	tw.tween_method(func(k: float) -> void: m.set_shader_parameter("colpo", k), 0.0, 1.0, 0.4)
	tw.tween_callback(s.queue_free)


func _togli_segno() -> void:
	if segno != null and is_instance_valid(segno):
		segno.queue_free()
	segno = null


## cammina come un ragno sui tubi che gli escono dalla schiena: avanza verso l'eroe fino a tenerlo a tiro, indietreggia se gli si sta addosso
func _cammina(dt: float) -> void:
	var mv := 0.0
	if not fine and play.over == "":
		var dist := at - play.x
		if dist > SVEGLIA:      # lontano dorme: prima percorreva tutta la Via, e arrivava nel piazzale del Casellante
			dist = 7.0
		var lento := 0.35 if (stato == "colpo" or stato == "appoggio") else 1.0
		if dist > 8.5:
			mv = -1.0
		elif dist < 5.5:
			mv = 1.0
		mv *= lento
		if mv != 0.0:
			var sp := 3.2 if mv < 0.0 else 2.4
			at = clampf(at + mv * sp * dt, play.x + 4.0, maxf(start_at, play.x + 4.0))
	cammino = lerpf(cammino, signf(mv), 1.0 - exp(-dt * 4.0))
	ancora = play.node_pos(at, 0.0)
	var d := ancora - base0
	for i in luci.size():
		if is_instance_valid(luci[i]):
			(luci[i] as Node3D).position = (luci_pos[i] as Vector3) + d


func _ferisce(chi: String) -> void:
	var smorza := 0.75 if at - play.x > 6.2 else 1.0      # da lontano i colpi arrivano piu' deboli
	play.strike_hero(play.main.player.max_hp * float(DANNO[chi]) * smorza, -1.0)


## sputo d'acqua dalla bocca (si schiva saltando o con la schivata) e onda di urto sul selciato (si salta):
## cosi' tenersi lontani non basta, e dalla distanza dei tubi si resta sotto tiro
var sputo_t := 2.2
var sputo_pre := -1.0
var onda_t := 5.0
var onda_pre := -1.0
var proiettili: Array = []         # {tipo, x, h, vx, vh, node, t}


func _distanza(dt: float, vicino: bool) -> void:
	_proiettili(dt)
	if fine or not vicino or stordito_t > 0.0:
		return
	# un attacco alla volta: sputo e onda partono solo quando i tubi sono a riposo, cosi' si capisce cosa arriva
	sputo_t -= dt
	if sputo_pre < 0.0 and sputo_t <= 0.0 and stato == "riposo" and onda_pre < 0.0 and pausa > 0.4:
		sputo_pre = 0.8
		raffica = int(RAFFICHE[fase])
		sputo_t = randf_range(3.4, 4.6) - 0.5 * fase
	if sputo_pre >= 0.0:
		sputo_pre -= dt
		if occhi_mat:
			occhi_mat.set_shader_parameter("luce_propria", 7.0)
		if sputo_pre < 0.0:
			_sputa()
			raffica -= 1
			if raffica > 0:
				sputo_pre = 0.6
	onda_t -= dt
	if onda_pre < 0.0 and onda_t <= 0.0 and stato == "riposo" and sputo_pre < 0.0 and pausa > 0.4:
		onda_pre = 0.8
		onde = int(ONDE[fase])
		onda_t = randf_range(6.0, 7.5) - 0.7 * fase
	if onda_pre >= 0.0:
		onda_pre -= dt
		if onda_pre < 0.0:
			_onda()
			onde -= 1
			if onde > 0:
				onda_pre = 0.75
	# il tubo aspetta che la bocca abbia finito: carica mentre l'acqua e' in volo, mai due colpi nello stesso istante
	pausa = maxf(pausa, maxf(sputo_pre, onda_pre))
	for q: Dictionary in proiettili:
		var arriva := (play.x - float(q["x"])) / float(q["vx"]) if absf(float(q["vx"])) > 0.5 else 0.0
		pausa = maxf(pausa, arriva - 0.3)


func _bocca() -> Vector2:
	return _quota(testa.to_global(_v(perni["bocca"][0]) - collo))


## una velocita' lungo la via (celle al secondo) nel mondo
func _nel_mondo(vx: float, vh: float) -> Vector3:
	var way := play.road.heading(at * Game.TS)
	return Vector3(way.x * vx, vh, way.y * vx)


func _sputa() -> void:
	var m := _bocca()
	var n := int(SPUTI[fase])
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
		proiettili.append({"tipo": "sputo", "x": m.x, "h": m.y, "vx": d.x, "vh": d.y, "t": 0.0, "seme": randf() * 9.0, "chi": "coda%d_%d" % [k, Time.get_ticks_usec()]})
		acqua.schizzo(play.node_pos(m.x, m.y), _nel_mondo(d.x, d.y) * 0.45, 9, 1.5, 0.07)
	play.main.snd2("aracron_sputo", "hit")
	c_vang.x += 1.6      # il getto parte con un colpo di tutto il corpo
	c_vpos.z += 1.8


func _onda() -> void:
	var m := _bocca()
	var verso := signf(play.x - at)
	if verso == 0.0:
		verso = -1.0
	play.affondo(3.2)
	play.burst(at, 0.3, Color(0.4, 0.38, 0.42), 14, 1.4, 0.2)
	acqua.corona(play.node_pos(at + verso * 2.4, 0.2), _nel_mondo(verso * 3.0, 0.0), 3.6, 11)
	proiettili.append({"tipo": "onda", "x": at + verso * 3.0, "h": 0.3, "vx": verso * 9.5, "vh": 0.0, "t": 0.0, "seme": randf() * 9.0})
	play.main.snd2("aracron_onda", "hit")
	tonfo = 0.45


func _proiettili(dt: float) -> void:
	for i in range(proiettili.size() - 1, -1, -1):
		var q: Dictionary = proiettili[i]
		q["t"] = float(q["t"]) + dt
		q["x"] = float(q["x"]) + float(q["vx"]) * dt
		q["h"] = float(q["h"]) + float(q["vh"]) * dt
		var gone := fine or play.over != "" or float(q["t"]) > 4.5
		var sputo: bool = q["tipo"] == "sputo"
		var w := play.node_pos(float(q["x"]), float(q["h"]))
		var vw := _nel_mondo(float(q["vx"]), float(q["vh"]))
		var hx := absf(float(q["x"]) - play.x)
		if sputo:
			acqua.palla(w, vw, 0.56 * smoothstep(-0.05, 0.08, float(q["t"])), float(q["seme"]))
			# dietro si sfila una coda che resta indietro e cade
			acqua.getto(q["chi"], w - vw.normalized() * 0.55, vw * 0.62, 0.24 + 0.06 * sin(float(q["t"]) * 40.0), dt)
			if randf() < 0.35:
				acqua.schizzo(w - vw.normalized() * 0.4, vw * 0.5, 1, 0.9, 0.06)
			if hx < 0.8 and absf(float(q["h"]) - (play.h + 0.9)) < 1.0:
				_ferisce("sputo")
				acqua.corona(w, vw * 0.12, 2.8, 9)
				gone = true
			elif float(q["h"]) < 0.1:
				acqua.corona(w, Vector3(vw.x, 0.0, vw.z) * 0.18, 2.8, 9)
				gone = true
			if gone:
				acqua.getto(q["chi"], w, vw, 0.0, dt)
		else:
			var viva := smoothstep(0.0, 0.18, float(q["t"])) * (1.0 - smoothstep(4.0, 4.5, float(q["t"])))
			acqua.onda(w, _nel_mondo(signf(float(q["vx"])), 0.0), 0.92 * viva, 1.5, float(q["seme"]))
			var lato := _nel_mondo(1.0, 0.0).cross(Vector3.UP) * randf_range(-1.2, 1.2)
			if randf() < 0.5:      # la cresta spruzza
				acqua.schizzo(w + lato + Vector3(0, 0.5 * viva, 0), vw * 0.75, 1, 1.0, 0.055)
			if randf() < 0.3:
				acqua.cerchio(w + lato - vw.normalized() * 1.2, 0.6, 0.8)
			if hx < 0.9 and play.h < 0.6:
				_ferisce("onda")
				gone = true
			if gone:
				acqua.corona(w, vw * 0.3, 2.6, 10)
		if gone:
			proiettili.remove_at(i)


func _stato(n: String) -> void:
	stato = n
	stato_t = 0.0


## sceglie il colpo e il tubo: la mazzata dall'alto (ci si sposta) o la spazzata rasoterra (si salta), mai due volte lo
## stesso tubo; la mira parte da dove sta l'eroe
var ultimo := -1
var di_fila := 0
var pronti := false


func _scegli() -> void:
	if not pronti:
		pronti = true
		Coinop.dice(play.main, "READY!", {"dur": 1.0})
	var hero := play.node_pos(play.x, 0.0)
	var nuovo := "spazzata" if randf() < 0.42 else "mazzata"
	if nuovo == tipo and di_fila >= 2:
		nuovo = "mazzata" if tipo == "spazzata" else "spazzata"
	var best := -1
	var bd := 1e9
	for i in 8:
		if morti[i] or (not PENSILI.has(i) and float(piede[i]["t"]) >= 0.0):
			continue
		var b := figura.transform * (riposo[i][0] as Vector3)
		var dd: float = maxf(0.0, b.distance_to(hero) - _tutto(i) * 0.93) * 6.0 + (punti[i][4] as Vector3).distance_to(hero) * 0.3 + randf() * 1.6
		if i == ultimo:
			dd += 5.0
		if PENSILI.has(i) == (nuovo == "mazzata"):      # dall'alto colpiscono quelli gia' alti, rasoterra quelli bassi
			dd -= 1.2
		if dd < bd:
			bd = dd
			best = i
	if best < 0:
		return
	di_fila = di_fila + 1 if nuovo == tipo else 1
	tipo = nuovo
	ultimo = best
	attivo = best
	if spia:
		print("SPIA scelto ", nuovo, " ", best, " eroe a ", snappedf(at - play.x, 0.1))
	if fila <= 0:
		fila = int(FILA[fase])
	var ciechi := int(occhio_pv[0] <= 0) + int(occhio_pv[1] <= 0)
	errore = Vector3.ZERO
	if ciechi > 0:
		var way := play.road.heading(at * Game.TS)
		errore = Vector3(way.x, 0, way.y) * randf_range(-1.0, 1.0) * (0.5 if ciechi == 1 else 3.6) * SCALA * 0.5
	mira_w = _mirato(hero)
	spazza = 1.0 if randf() < 0.65 else -1.0
	arco_r = _raggio()
	parte = punti[best][4]
	colpito = false
	_stato("carica")
	play.main.snd2("aracron_tubo_carica", "")


var testa_r := Vector3.ZERO      # molla della testa: angoli e spostamento, con le loro velocita'
var testa_vr := Vector3.ZERO
var testa_p := Vector3.ZERO
var testa_vp := Vector3.ZERO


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
	# la testa tira il colpo con tutto il collo: si ritrae dalla parte opposta al tubo, poi ci si butta dietro e il peso la
	# porta un po' oltre; quando il tubo torna su, si raddrizza per ultima
	var rollio := 0.03 * sin(t * 0.5)
	var spinta := Vector3.ZERO
	if attivo >= 0 and not fine and not _stordito():
		var lato := clampf((_v(perni[str(attivo)]["p"][0]).x - collo.x) / 1.5, -1.0, 1.0)
		match stato:
			"carica":
				var k := smoothstep(0.0, 0.7, stato_t)
				pitch -= 0.2 * k
				yaw -= 0.16 * lato * k
				rollio += 0.14 * lato * k
				spinta = Vector3(-0.16 * lato, 0.1, -0.22) * k
			"colpo", "appoggio":
				pitch += 0.26
				yaw += 0.2 * lato
				rollio -= 0.16 * lato
				spinta = Vector3(0.2 * lato, -0.05, 0.24)
			"ritorno":
				var k := 1.0 - smoothstep(0.0, 0.6, stato_t)
				pitch += 0.12 * k
				rollio -= 0.06 * lato * k
				spinta = Vector3(0.08 * lato, 0.0, 0.1) * k
	var w := 15.0 if stato == "colpo" or stato == "appoggio" else 7.0      # pesante: lenta a caricare, veloce a cadere
	var passi := maxi(1, int(ceilf(dt / 0.008)))
	var h := dt / passi
	var meta_r := Vector3(pitch, yaw, rollio)
	for i in passi:
		testa_vr += ((meta_r - testa_r) * w * w - testa_vr * 2.0 * 0.62 * w) * h
		testa_r += testa_vr * h
		testa_vp += ((spinta - testa_p) * w * w - testa_vp * 2.0 * 0.62 * w) * h
		testa_p += testa_vp * h
	testa.basis = Basis.from_euler(testa_r)
	testa.position = collo + testa_p + Vector3(0, 0.02 * sin(t * 1.3) - duck, 0.7 * duck)


## il tubo e' arrivato: se la bocca e' vicina all'eroe lo colpisce
func _verifica() -> void:
	if colpito or attivo < 0:
		return
	var punta: Vector3 = punti[attivo][4]
	var hero := play.node_pos(play.x, 0.9)
	if spia:
		print("SPIA mazzata dist ", snappedf(punta.distance_to(hero), 0.1), " mira-eroe ", snappedf(mira_w.distance_to(play.node_pos(play.x, 0.0)), 0.1), " punta-mira ", snappedf(punta.distance_to(mira_w), 0.1), " inv ", snappedf(play.main.player.inv, 0.1), " tubo ", attivo)
	if punta.distance_to(hero) < 1.7:
		colpito = true
		_ferisce("mazzata")
	play.affondo(1.4)
	play.burst(_quota(punta).x, 0.2, Color(0.42, 0.4, 0.44), 10, 1.1, 0.15)


## ---------------------------------------------------------------- il corpo: pietra pesante appesa ai suoi tubi
const PERNO := Vector3(0, 0.7, -0.15)      # attorno a cui il corpo si inclina
const SU := 0.15                           # quanto sta sollevato da terra quando tutti i tubi lo reggono
var ancora := Vector3.ZERO                 # il punto della via dove sta (la figura gli oscilla attorno)
var volta := 0.0                           # il verso della figura, di tre quarti
var c_ang := Vector3.ZERO                  # inclinazione, torsione, rollio
var c_vang := Vector3.ZERO
var c_pos := Vector3(0, 0.0, 0)            # spostamento nel locale della figura
var c_vpos := Vector3.ZERO
var tonfo := 0.0                           # si lascia cadere a terra (onda d'urto)
var spazza := 1.0                          # verso della spazzata
var tipo := "mazzata"


## chi lo regge: quanto (0..1) e da che parte cede
func _regge() -> Vector2:
	var n := 0.0
	var storto := 0.0
	for i in 8:
		if not PENSILI.has(i) and not morti[i]:
			var peso := 0.35 if (piede[i]["t"] >= 0.0 or i == attivo) else 1.0
			n += peso
			storto += peso * signf(_v(perni[str(i)]["p"][0]).x)
	return Vector2(clampf(n / 4.5, 0.0, 1.0), storto)


func _corpo(dt: float) -> void:
	var regge := _regge()
	var ang := Vector3(0.03 * sin(t * 0.9), 0.05 * sin(t * 0.37), 0.028 * sin(t * 0.61 + 1.0))
	var pos := Vector3(0.05 * sin(t * 0.53), SU * regge.x + 0.028 * sin(t * 1.25), 0.05 * sin(t * 0.71))
	# ogni tanto si sporge piano verso l'eroe, come se lo annusasse
	var incombe := pow(maxf(0.0, sin(t * 0.55)), 3.0)
	ang.x += 0.075 * incombe
	pos += Vector3(0, -0.05, 0.16) * incombe
	# il lato senza appoggi cede
	ang.z -= clampf(regge.y, -3.0, 3.0) * 0.022
	if cammino != 0.0:      # verso l'eroe si protende, indietro si ritrae
		ang.x += -0.07 * cammino
		pos.z += -0.08 * cammino
	var w := 5.5
	var sm := 0.7
	if fine:
		ang = Vector3(0.12, 0.05, 0.17)
		pos = Vector3(0.06, -0.03, 0.1)
		w = 7.0
	elif _stordito():
		ang = Vector3(0.1 + 0.03 * sin(t * 1.7), 0.06 * sin(t * 1.1), 0.07 * sin(t * 1.4))
		pos = Vector3(0.05 * sin(t * 1.2), 0.02, 0.08)
		w = 4.5
	elif attivo >= 0:
		var lato := clampf(_v(perni[str(attivo)]["p"][0]).x / 0.5, -1.0, 1.0)
		if tipo == "spazzata":
			match stato:
				"carica":      # si acquatta e si avvita, tutto il corpo e' una molla
					var k := smoothstep(0.0, 0.75, stato_t)
					ang = ang.lerp(Vector3(0.07, 0.3 * spazza, -0.09 * spazza), k)
					pos = pos.lerp(Vector3(0.12 * spazza, 0.02, -0.12), k)
				"colpo", "appoggio":
					ang = Vector3(0.09, -0.36 * spazza, 0.1 * spazza)
					pos = Vector3(-0.16 * spazza, 0.05, 0.16)
					w = 9.0
				"ritorno":
					w = 4.5
		else:
			match stato:
				"carica":      # si alza sui tubi e si tira indietro, col fianco del tubo che sale
					var k := smoothstep(0.0, 0.7, stato_t)
					ang = ang.lerp(Vector3(-0.15, -0.13 * lato, 0.12 * lato), k)
					pos = pos.lerp(Vector3(-0.1 * lato, SU + 0.13, -0.2), k)
				"colpo", "appoggio":      # ci mette tutto il peso
					ang = Vector3(0.17, 0.16 * lato, -0.12 * lato)
					pos = Vector3(0.12 * lato, 0.05, 0.27)
					w = 13.0
				"ritorno":
					w = 4.5
	elif sputo_pre >= 0.0:      # si gonfia e porta indietro la testa
		var k := smoothstep(0.0, 1.0, 1.0 - sputo_pre / 0.8)
		ang.x -= 0.16 * k
		pos += Vector3(0, 0.08, -0.14) * k
	elif onda_pre >= 0.0:      # si solleva piu' che puo': poi molla tutto
		var k := smoothstep(0.0, 0.85, 1.0 - onda_pre / 0.8)
		ang.x -= 0.09 * k
		pos.y += 0.42 * k
		pos.x += 0.012 * sin(t * 43.0) * k
	if tonfo > 0.0:
		tonfo -= dt
		ang.x = 0.06
		pos.y = -0.02
		w = 17.0
	var passi := maxi(1, int(ceilf(dt / 0.008)))
	var h := dt / passi
	for s in passi:
		c_vang += ((ang - c_ang) * w * w - c_vang * 2.0 * sm * w) * h
		c_ang += c_vang * h
		c_vpos += ((pos - c_pos) * w * w - c_vpos * 2.0 * sm * w) * h
		c_pos += c_vpos * h
		if c_pos.y < -0.03:      # la pietra batte sul selciato
			if c_vpos.y < -1.0:
				play.affondo(1.8)
				play.burst(at, 0.2, Color(0.4, 0.38, 0.42), 8, 1.0, 0.16)
			c_pos.y = -0.03
			c_vpos.y = maxf(0.0, -c_vpos.y * 0.18)
	var giro := Basis.from_euler(c_ang)
	var base := Basis(Vector3.UP, volta).scaled(Vector3.ONE * SCALA)
	figura.transform = Transform3D(base * giro, ancora + base * (c_pos + PERNO - giro * PERNO))


## ---------------------------------------------------------------- i tubi: tentacoli di piombo con dentro l'acqua
## Quelli che toccano terra lo reggono: la bocca resta piantata dove si posa finche' il corpo non se ne allontana, poi fa un
## passo. Gli altri (PENSILI) stanno alti e cercano l'eroe come serpenti. Ogni tubo e' una catena di quattro pezzi rigidi:
## la forma nasce da quella scolpita, piegata verso dove deve arrivare la bocca, e i pezzi in mezzo arrivano dopo
const PENSILI := [3, 6, 7]
const PASSO := 1.15           # quanto (celle) il corpo si allontana prima che un tubo faccia il passo
var riposo: Array = []        # per tubo: i cinque punti scolpiti, nel locale della figura
var lung: Array = []          # e la lunghezza dei quattro pezzi, in celle
var punti: Array = []         # i cinque punti adesso, nel mondo
var vel: Array = []           # le velocita', per i tubi morti
var piede: Array = []         # {"a": dove sta piantato, "da", "verso", "t": -1 a terra o 0..1 in volo, "attesa"}
var cammino := 0.0
var parte := Vector3.ZERO     # da dove parte la bocca del tubo che colpisce
var alto := Vector3.ZERO      # e dove l'ha caricata
var arco_r := 6.0             # la spazzata: raggio
var bocca_v: Array = []       # la bocca dei pensili, con la sua inerzia


func _terra(p: Vector3) -> float:
	return play.sk.elev_at(p.x, p.z)


## dove il tubo i vorrebbe appoggiarsi, senza contare le oscillazioni del corpo
func _casa(i: int) -> Vector3:
	var base := Basis(Vector3.UP, volta).scaled(Vector3.ONE * SCALA)
	var p := ancora + base * (riposo[i][4] as Vector3)
	p.y = _terra(p) + 0.12 * SCALA
	return p


func _prepara_tubi() -> void:
	for i in 8:
		var d: Dictionary = perni[str(i)]
		var r: Array = []
		for j in 4:
			r.append(_v(d["p"][j]))
		r.append(_v(d["tip"]))
		riposo.append(r)
		var l: Array = []
		var w: Array = []
		for j in 4:
			l.append((r[j] as Vector3).distance_to(r[j + 1]) * SCALA)
		for j in 5:
			w.append(figura.transform * (r[j] as Vector3))
		lung.append(l)
		punti.append(w)
		vel.append([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
		bocca_v.append(Vector3.ZERO)
		piede.append({"a": _casa(i), "da": Vector3.ZERO, "verso": Vector3.ZERO, "t": -1.0, "attesa": 1.0 + i * 0.7})


func _tubi(dt: float) -> void:
	for i in 8:
		if morti[i] or fine:
			_cade(i, dt)
		elif i == attivo:
			_colpisce(i, dt)
		elif PENSILI.has(i):
			_serpente(i, dt)
		else:
			_regge_terra(i, dt)
		_applica(i)


## un tubo d'appoggio: piantato, oppure a meta' di un passo
func _regge_terra(i: int, dt: float) -> void:
	var f: Dictionary = piede[i]
	var casa := _casa(i)
	if float(f["t"]) < 0.0:
		f["attesa"] = float(f["attesa"]) - dt
		var via := (f["a"] as Vector3).distance_to(casa)
		var in_volo := 0
		for k in 8:
			if k != i and not PENSILI.has(k) and float(piede[k]["t"]) >= 0.0:
				in_volo += 1
		var vicini := false      # mai due vicini insieme: il corpo cadrebbe
		for k in [i - 1, i + 1]:
			if k >= 0 and k < 8 and float(piede[k]["t"]) >= 0.0:
				vicini = true
		var fermo := stato == "riposo" and onda_pre < 0.0 and sputo_pre < 0.0
		if (via > PASSO and in_volo < 2 and not vicini) or via > PASSO * 2.2 or (fermo and float(f["attesa"]) <= 0.0 and in_volo == 0):
			f["t"] = 0.0
			f["da"] = f["a"]
			f["lento"] = via < PASSO
			f["attesa"] = randf_range(2.5, 6.0)
			# va oltre casa nel verso in cui cammina; da fermo tasta il terreno poco piu' in la'
			var oltre := (casa - (f["a"] as Vector3)) * 0.35 if via >= PASSO else Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.5, 0.5))
			var m := casa + oltre
			m.y = _terra(m) + 0.12 * SCALA
			f["verso"] = m
	var bocca: Vector3 = f["a"]
	if float(f["t"]) >= 0.0:
		f["t"] = float(f["t"]) + dt / (0.55 if bool(f.get("lento", false)) else 0.3)
		var u := minf(float(f["t"]), 1.0)
		# si stacca piano, passa alto e si pianta di colpo
		var s := smoothstep(0.0, 1.0, u)
		bocca = (f["da"] as Vector3).lerp(f["verso"], s) + Vector3(0, (0.7 if bool(f.get("lento", false)) else 1.3) * sin(PI * pow(u, 0.75)), 0)
		if u >= 1.0:
			f["t"] = -1.0
			f["a"] = f["verso"]
			bocca = f["a"]
			var q := _quota(bocca)
			play.burst(q.x, 0.1, Color(0.4, 0.38, 0.42), 2, 0.5, 0.09)
			c_vpos.y -= 0.12
			c_vang.z -= 0.05 * signf((riposo[i][0] as Vector3).x)
	_forma(i, bocca, 9.0, 0.05, dt)


## un tubo libero: sospeso, sinuoso, con la bocca che cerca l'eroe; si ritrae quando il corpo carica, scatta avanti quando colpisce
func _serpente(i: int, dt: float) -> void:
	var r: Vector3 = riposo[i][4]
	var lato := signf(r.x)
	var eroe := figura.to_local(play.node_pos(play.x, 1.2))
	var f := i * 2.1
	var casa := r + Vector3(0.12 * lato, 0.2 if i != 6 else 0.75, 0.12 if i != 6 else 0.5)
	var verso := (eroe - casa).normalized()
	var guarda := 0.32 + 0.16 * sin(t * 0.6 + f)
	var m := casa + verso * guarda
	m += Vector3(0.24 * sin(t * 1.13 + f) + 0.09 * sin(t * 2.3 + f), 0.18 * sin(t * 0.83 + f * 1.7), 0.18 * sin(t * 0.97 + f * 0.6))
	var svelto := 5.0
	if _stordito():
		m = casa + Vector3(0.1 * sin(t * 1.1 + f), -0.75, 0.1)
		svelto = 3.0
	elif stato == "carica" or onda_pre >= 0.0 or sputo_pre >= 0.0:      # si rizzano tutti insieme, tremando appena
		m = casa - verso * 0.22 + Vector3(0.012 * sin(t * 31.0 + f), 0.34 + 0.012 * sin(t * 37.0), 0)
		svelto = 6.0
	elif stato == "colpo" or stato == "appoggio":
		m = casa + verso * 0.75 + Vector3(0, -0.1, 0)
		svelto = 10.0
	var meta := figura.transform * m
	var ora: Vector3 = punti[i][4]
	var v: Vector3 = bocca_v[i]
	var passi := maxi(1, int(ceilf(dt / 0.008)))
	for s in passi:
		v += ((meta - ora) * svelto * svelto - v * 2.0 * 0.6 * svelto) * dt / passi
		ora += v * dt / passi
	bocca_v[i] = v
	ora.y = maxf(ora.y, _terra(ora) + 0.5)
	_forma(i, ora, 7.0, 0.13, dt)


## il tubo che colpisce: la bocca segue la traiettoria del colpo, il resto della catena la insegue
func _colpisce(i: int, dt: float) -> void:
	var bocca: Vector3 = punti[i][4]
	var m := _a_segno(i)
	var svelto := 9.0
	if tipo == "spazzata":
		match stato:
			"carica":
				var k := smoothstep(0.0, 0.7, stato_t)
				alto = _sull_arco(1.0 + 0.12 * smoothstep(0.6, 0.95, stato_t)) + Vector3(0, 0.35, 0)
				bocca = parte.lerp(alto, k) + Vector3(0, 2.0 * sin(PI * k), 0)
				if stato_t > 0.6:
					bocca += Vector3(0, 0.05 * sin(t * 47.0), 0)
			"colpo":
				var u := minf(stato_t / SPAZZA_T, 1.0)
				u = u * u * (2.2 - 1.2 * u)
				bocca = _sull_arco(lerpf(1.12, -1.0, u))
				svelto = 22.0
				if int(stato_t * 60.0) % 3 == 0:
					var q := _quota(bocca)
					play.burst(q.x, 0.15, Color(0.45, 0.42, 0.45), 1, 0.7, 0.12)
			"appoggio":      # l'inerzia la porta ancora un poco, rasoterra
				bocca = _sull_arco(-1.0 - 0.14 * (1.0 - exp(-stato_t * 9.0)))
				svelto = 14.0
			"ritorno":
				bocca = _torna(i, _sull_arco(-1.14))
	else:
		match stato:
			"carica":
				var k := smoothstep(0.0, 0.62, stato_t)
				var verso := figura.to_local(m) - (riposo[i][0] as Vector3)
				verso.y = 0.0
				verso = verso.normalized()
				var su: Vector3 = (riposo[i][0] as Vector3) + verso * lerpf(0.75, 0.35, smoothstep(0.55, 0.85, stato_t)) + Vector3(0, 1.45, 0)
				alto = figura.transform * su
				alto += Vector3(sin(t * 41.0), sin(t * 47.0), 0) * 0.05 * smoothstep(0.4, 0.8, stato_t)
				var via := parte.lerp(alto, 0.5) + Vector3(0, 1.0, 0) - figura.basis.z.normalized() * 0.6
				bocca = parte.lerp(via, k).lerp(via.lerp(alto, k), k)
			"colpo":      # cade ad arco da sopra, sempre piu' in fretta
				var k := minf(stato_t / 0.16, 1.0)
				k = k * k
				var via := alto.lerp(m, 0.55)
				via.y = alto.y + 1.4
				bocca = alto.lerp(via, k).lerp(via.lerp(m, k), k)
				svelto = 30.0
			"appoggio":
				bocca = m + Vector3(0, 0.45 * exp(-stato_t * 9.0) * absf(sin(stato_t * 17.0)), 0)
				svelto = 16.0
			"ritorno":
				bocca = _torna(i, m)
	_forma(i, bocca, svelto, 0.03, dt)


## si trascina indietro sulla pietra, poi si solleva e torna al suo posto
func _torna(i: int, da: Vector3) -> Vector3:
	var u := minf(stato_t / RITORNO, 1.0)
	var casa := _casa(i) if not PENSILI.has(i) else figura.transform * ((riposo[i][4] as Vector3) + Vector3(0, 0.2, 0.2))
	var s := smoothstep(0.0, 1.0, u)
	var p := da.lerp(casa, s)
	p.y += 1.3 * sin(PI * smoothstep(0.25, 1.0, u))
	return p


## dove batte la mazzata: sul punto mirato, se ci arriva
func _a_segno(i: int) -> Vector3:
	var b: Vector3 = figura.transform * (riposo[i][0] as Vector3)
	var m := mira_w
	m.y = _terra(m) + 0.3
	var d := m - b
	var max_l := _tutto(i) * 0.95
	if d.length() > max_l:
		m = b + d.normalized() * max_l
		m.y = maxf(m.y, _terra(m) + 0.3)
	return m


func _tutto(i: int) -> float:
	return float(lung[i][0]) + float(lung[i][1]) + float(lung[i][2]) + float(lung[i][3])


## la spazzata: un arco rasoterra attorno al corpo, da +1 (dietro la via) a -1 (verso la camera); a zero e' sulla via
func _sull_arco(k: float) -> Vector3:
	var way := play.road.heading(at * Game.TS)
	var verso := -Vector3(way.x, 0, way.y)
	var p := ancora + verso.rotated(Vector3.UP, k * spazza * 1.05) * arco_r
	p.y = _terra(p) + 0.4
	return p


## mette i cinque punti: la forma scolpita girata e piegata perche' la bocca arrivi, i pezzi in mezzo in ritardo e con
## un'onda che corre lungo il tubo, poi le lunghezze tornano esatte
func _forma(i: int, bocca: Vector3, svelto: float, onda: float, dt: float) -> void:
	var r: Array = riposo[i]
	var p: Array = punti[i]
	var b: Vector3 = figura.transform * (r[0] as Vector3)
	var tot := _tutto(i)
	var d := bocca - b
	if d.length() > tot * 0.985:
		bocca = b + d.normalized() * tot * 0.985
		d = bocca - b
	var d0 := figura.basis * ((r[4] as Vector3) - (r[0] as Vector3))
	var gobba0 := figura.basis * (((r[1] as Vector3) + (r[2] as Vector3)) * 0.5 - ((r[0] as Vector3) + (r[4] as Vector3)) * 0.5)
	var arco := (gobba0.normalized() + Vector3.UP * 0.7).normalized()
	if absf(arco.dot(d.normalized())) > 0.97:
		arco = (arco + figura.basis.x.normalized() * 0.3).normalized()
	var gira := _telaio(d, arco) * _telaio(d0, gobba0).inverse()
	var lungo := d.length() / d0.length()
	var largo := clampf(sqrt(maxf(tot * tot - d.length_squared(), 0.04) / maxf(tot * tot - d0.length_squared(), 0.04)), 0.15, 1.7)
	var asse := d.normalized()
	var fianco := asse.cross(arco).normalized()
	for j in range(1, 4):
		var o: Vector3 = gira * (figura.basis * ((r[j] as Vector3) - (r[0] as Vector3)))
		var lungo_v := asse * o.dot(asse)
		var meta := b + lungo_v * lungo + (o - lungo_v) * largo
		var fase := t * 1.9 - j * 1.25 + i * 1.7
		meta += (fianco * sin(fase) + arco * 0.6 * sin(fase * 0.71 + 1.0)) * onda * SCALA * (0.6 + 0.2 * j)
		p[j] = (p[j] as Vector3).lerp(meta, 1.0 - exp(-dt * svelto * (1.25 - 0.18 * j)))
	p[0] = b
	p[4] = bocca
	for giro in 8:
		_tendi(i, true)
	p[4] = (p[3] as Vector3) + (bocca - (p[3] as Vector3)).normalized() * float(lung[i][3])


func _telaio(a: Vector3, b: Vector3) -> Basis:
	var x := a.normalized()
	var y := (b - x * b.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


## riporta i pezzi alla loro lunghezza, sopra il selciato; la base e' fissa, la bocca anche se "tiene"
func _tendi(i: int, tiene: bool) -> void:
	var p: Array = punti[i]
	var l: Array = lung[i]
	for j in range(3, -1, -1):
		var v: Vector3 = (p[j + 1] as Vector3) - (p[j] as Vector3)
		var err := v.normalized() * (v.length() - float(l[j]))
		var a := 0.0 if j == 0 else (1.0 if (j == 3 and tiene) else 0.5)
		p[j] = (p[j] as Vector3) + err * a
		p[j + 1] = (p[j + 1] as Vector3) - err * (0.0 if (j == 3 and tiene) else 1.0 - a)
	for j in range(1, 5):
		if j < 4 or not tiene:
			var q: Vector3 = p[j]
			q.y = maxf(q.y, _terra(q) + (0.55 if j < 4 else 0.3))
			p[j] = q


## tagliato, o morto il boss: il tubo cade col suo peso, batte e resta a terra
func _cade(i: int, dt: float) -> void:
	var p: Array = punti[i]
	var v: Array = vel[i]
	var prima := p.duplicate()
	p[0] = figura.transform * (riposo[i][0] as Vector3)
	for j in range(1, 5):
		v[j] = ((v[j] as Vector3) + Vector3(0, -26.0, 0) * dt) * exp(-dt * 1.4)
		p[j] = (p[j] as Vector3) + (v[j] as Vector3) * dt
	for giro in 10:
		_tendi(i, false)
	# il piombo non si piega ad angolo vivo: ogni punto resta vicino alla linea fra i suoi vicini
	for j in range(1, 4):
		var mezzo: Vector3 = ((p[j - 1] as Vector3) + (p[j + 1] as Vector3)) * 0.5
		var lim := float(lung[i][j]) * 0.62
		if (p[j] as Vector3).distance_to(mezzo) > lim:
			p[j] = (p[j] as Vector3).lerp(mezzo + ((p[j] as Vector3) - mezzo).normalized() * lim, 0.3)
	_tendi(i, false)
	for j in range(1, 5):
		v[j] = ((p[j] as Vector3) - (prima[j] as Vector3)) / maxf(dt, 0.001)
		if (p[j] as Vector3).y < _terra(p[j]) + 0.6:      # striscia e si ferma
			v[j] = (v[j] as Vector3) * exp(-dt * 7.0)


## dai punti alle rotazioni dei quattro pezzi, senza mai torcerli
func _applica(i: int) -> void:
	var inv := figura.basis.orthonormalized().inverse()
	var c: Array = tubi[i]
	var sopra := Basis.IDENTITY
	for j in 4:
		var d0: Vector3 = ((riposo[i][j + 1] as Vector3) - (riposo[i][j] as Vector3)).normalized()
		var d1: Vector3 = (inv * ((punti[i][j + 1] as Vector3) - (punti[i][j] as Vector3))).normalized()
		var ora := (sopra * d0).normalized()
		var q := Basis(Quaternion(ora, d1)) if ora.dot(d1) > -0.999 else Basis.IDENTITY
		var tutto := (q * sopra).orthonormalized()
		(c[j] as Node3D).quaternion = (sopra.inverse() * tutto).orthonormalized().get_rotation_quaternion()
		sopra = tutto


## ---------------------------------------------------------------- i punti colpibili: bocche dei tubi, occhi, testa (solo se stordito)
func _quota(w: Vector3) -> Vector2:
	var way := play.road.heading(at * Game.TS)
	var qui := figura.position if riposo.is_empty() else ancora
	var dw := Vector2(w.x - qui.x, w.z - qui.z)
	return Vector2(at + dw.dot(way), w.y - play.sk.elev_at(w.x, w.z))


const NIENTE := Vector2(0, -9999)      # cio' che e' gia' rotto non ferma piu' i colpi


func _registra() -> void:
	for i in 8:
		var k := i
		play.bersagli.append({"pos": func() -> Vector2: return NIENTE if morti[k] else _quota(_punta(k)), "r": 0.9, "hit": func(h: bool) -> void: _colpo_tubo(k, h)})
	for e in 2:
		var k := e
		play.bersagli.append({"pos": func() -> Vector2: return NIENTE if occhio_pv[k] <= 0 else _quota(testa.to_global(_v(perni["occhi"][k]) - collo)), "r": 0.95, "hit": func(h: bool) -> void: _colpo_occhio(k, h)})
	play.bersagli.append({"pos": func() -> Vector2: return _quota(testa.to_global(_v(perni["centro"]) - collo)), "r": 1.6, "hit": func(h: bool) -> void: _colpo_testa(h)})


func _punta(i: int) -> Vector3:
	var d: Dictionary = perni[str(i)]
	return (tubi[i][3] as Node3D).to_global(_v(d["tip"]) - _v(d["p"][3]))


func _scintilla(w: Vector3, col: Color, n := 6) -> void:
	var q := _quota(w)
	play.burst(q.x, q.y, col, n, 0.8, 0.1)
	play.main.snd2("aracron_colpito", "hit")


func _colpo_tubo(i: int, heavy: bool) -> void:
	if spia:
		print("COLPO tubo ", i, " ", tubo_pv[i], " a ", _quota(_punta(i)) - Vector2(play.x, play.h))
	if morti[i] or fine or float(ferito[0]) > 0.0:
		return
	ferito[0] = 0.12
	tubo_pv[i] -= 2.0 if heavy else 1.0
	_scintilla(_punta(i), Color(0.55, 0.4, 0.3))
	if tubo_pv[i] <= 0:
		morti[i] = true
		_scintilla(_punta(i), Color(0.35, 0.4, 0.5), 18)
		play.main.snd2("aracron_tubo_rotto", "slam")
		rotto_t[i] = 0.0
		acqua.schizzo(punti[i][4], Vector3.ZERO, 14, 2.6, 0.08)
		play.affondo(1.4)
		vel[i] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
		c_vang += Vector3(-0.7, 0.0, 0.9 * signf((riposo[i][0] as Vector3).x))      # il corpo incassa
		if attivo == i:
			_togli_segno()
			attivo = -1
			stato = "riposo"
			fila = 0
			pausa = 0.9
		if morti.count(true) >= TUBI_STORDITO:
			_si_stordisce()


func _colpo_occhio(e: int, heavy: bool) -> void:
	if spia:
		print("COLPO occhio ", e, " ", occhio_pv[e])
	if occhio_pv[e] <= 0 or fine or float(ferito[1]) > 0.0:
		return
	ferito[1] = 0.12
	occhio_pv[e] -= 2.0 if heavy else 1.0
	var w := testa.to_global(_v(perni["occhi"][e]) - collo)
	_scintilla(w, Color(1.0, 0.8, 0.5))
	if occhio_pv[e] <= 0:
		_scintilla(w, Color(1.0, 0.9, 0.6), 16)
		play.main.snd2("aracron_occhio_spento", "slam")
		play.affondo(1.4)
		if occhio_mesh[e]:
			(occhio_mesh[e] as Node3D).visible = false
		if occhio_pv[0] <= 0 and occhio_pv[1] <= 0:
			_si_stordisce()


func _colpo_testa(heavy: bool) -> void:
	if spia:
		print("COLPO testa ", _quota(testa.to_global(_v(perni["centro"]) - collo)) - Vector2(play.x, play.h), " occhi ", _quota(testa.to_global(_v(perni["occhi"][0]) - collo)) - Vector2(play.x, play.h), " ", _quota(testa.to_global(_v(perni["occhi"][1]) - collo)) - Vector2(play.x, play.h))
	if fine or float(ferito[2]) > 0.0:
		return
	ferito[2] = 0.12
	if not _stordito():
		_scintilla(testa.to_global(_v(perni["centro"]) - collo), Color(0.6, 0.6, 0.65), 3)
		return
	var soglia := TESTA_PV * (2 - fase) / 3.0
	testa_pv = maxf(soglia, testa_pv - (2.0 if heavy else 1.0))
	_scintilla(testa.to_global(_v(perni["centro"]) - collo), Color(0.7, 0.7, 0.75), 8)
	if testa_pv <= 0.0:
		_muori()
	elif testa_pv <= soglia:      # un terzo e' andato: si rialza subito, piu' cattivo
		fase += 1
		stordito_t = 0.0
		_si_rialza()


func _stordito() -> bool:
	return stordito_t > 0.0


func _si_stordisce() -> void:
	if stordito_t > 0.0 or fine:
		return
	stordito_t = STORDITO_T
	_ferma()
	play.affondo(2.2)


## lascia a meta' quello che stava facendo
func _ferma() -> void:
	_togli_segno()
	if attivo >= 0 and not morti[attivo]:
		_ripianta(attivo)
	attivo = -1
	stato = "riposo"
	fila = 0
	raffica = 0
	onde = 0
	sputo_pre = -1.0
	onda_pre = -1.0


## un tubo torna a reggere il corpo con un passo, da dove si trova
func _ripianta(i: int) -> void:
	bocca_v[i] = Vector3.ZERO
	if not PENSILI.has(i):
		piede[i]["da"] = punti[i][4]
		piede[i]["verso"] = _casa(i)
		piede[i]["lento"] = true
		piede[i]["t"] = 0.0


## gli occhi si riaccendono, ricrescono i tubi tagliati e risponde con le onde
func _si_rialza() -> void:
	_riaccendi()
	pausa = 1.0
	sputo_t = 2.4
	onda_t = 0.0
	c_vpos.y += 1.2
	play.affondo(2.6)
	play.main.snd2("aracron_tubo_carica", "slam")


func _riaccendi() -> void:
	occhio_pv = [OCCHIO_PV, OCCHIO_PV]
	for e in 2:
		if occhio_mesh[e]:
			(occhio_mesh[e] as Node3D).visible = true
	for i in 8:
		tubo_pv[i] = TUBO_PV
		if morti[i]:
			morti[i] = false
			rotto_t[i] = 9.0
			if not punti.is_empty():
				_ripianta(i)


## l'eroe e' caduto: si ricomincia da capo, lui intero e al suo posto
func reset() -> void:
	if fine:
		return
	if not punti.is_empty():
		_ferma()
	for q: Dictionary in proiettili:
		if q["tipo"] == "sputo" and acqua != null:
			acqua.getto(q["chi"], play.node_pos(float(q["x"]), float(q["h"])), Vector3.ZERO, 0.0, 0.01)
	proiettili.clear()
	_riaccendi()
	testa_pv = TESTA_PV
	fase = 0
	stordito_t = 0.0
	at = start_at
	pausa = 1.6
	sputo_t = 2.2
	onda_t = 5.0
	pronti = false


## quanto manca a stordirlo per la via piu' breve: i due occhi o i tre tubi piu' rovinati
func _guardia() -> float:
	var vivi := tubo_pv.map(func(v: float) -> float: return maxf(v, 0.0))
	vivi.sort()
	var somma := 0.0
	for i in TUBI_STORDITO:
		somma += float(vivi[i])
	return minf((maxf(occhio_pv[0], 0.0) + maxf(occhio_pv[1], 0.0)) / (OCCHIO_PV * 2.0), somma / (TUBO_PV * TUBI_STORDITO))


## per la barra in alto: la vita, e sotto quanto reggono gli occhi (o quanto resta aperta la testa)
func barra() -> Dictionary:
	if fine or not pronti:
		return {}
	var g: float = stordito_t / STORDITO_T if stordito_t > 0.0 else _guardia()
	return {"nome": "IL BARONE ARACRON", "hp": testa_pv, "max": TESTA_PV, "guardia": g, "aperto": stordito_t > 0.0}


func _muori() -> void:
	fine = true
	Coinop.via(play.main)
	Coinop.dice(play.main, "CONGRATURATION", {"dur": 2.4, "dopo": 1.6, "wide": 0.42})      # scritto cosi' apposta: omaggio
	_togli_segno()
	attivo = -1
	stato = "morto"
	play.main.snd2("aracron_morte", "boom_big")
	play.affondo(4.0)
	c_vpos.y += 1.4      # un ultimo sussulto, poi crolla
	c_vang.x -= 1.5
	for q: Dictionary in proiettili:      # l'acqua in volo si disfa
		acqua.schizzo(play.node_pos(float(q["x"]), float(q["h"])), Vector3.ZERO, 12, 1.6, 0.08)
	proiettili.clear()
	_scintilla(testa.to_global(_v(perni["centro"]) - collo), Color(0.6, 0.6, 0.7), 40)
	play.main.player.add_souls(600)
	play.bersagli.clear()


## ---------------------------------------------------------------- l'acqua dei tubi e della bocca (la muove AcquaViva)
func _acqua(dt: float) -> void:
	if bocca_w.is_empty():
		for i in 8:
			bocca_w.append(punti[i][4])
			mossa_w.append(Vector3.ZERO)
	if fine:
		fine_t += dt
	for i in 8:
		var p: Vector3 = punti[i][4]
		var mossa := (mossa_w[i] as Vector3).lerp(((p - (bocca_w[i] as Vector3)) / maxf(dt, 0.001)).limit_length(14.0), minf(dt * 9.0, 1.0))
		mossa_w[i] = mossa
		bocca_w[i] = p
		var esce := (p - (punti[i][3] as Vector3)).normalized()
		var alta := p.y - _terra(p)
		# la portata va a ondate, come da una grondaia: mai uguale, ogni tubo per conto suo
		var portata := 0.75 + 0.3 * sin(t * 1.3 + i * 2.1) + 0.2 * sin(t * 3.7 + i * 5.3)
		if morti[i]:      # spezzato: un fiotto, poi gocciola
			rotto_t[i] = float(rotto_t[i]) + dt
			portata = maxf(1.7 - 1.1 * float(rotto_t[i]), 0.35 if sin(t * 2.3 + i) > 0.75 else 0.0)
		elif i == attivo:
			match stato:
				"carica":      # trattiene l'acqua, sgocciola appena
					portata = lerpf(portata, 0.22, smoothstep(0.0, 0.35, stato_t))
				"colpo":
					portata = 1.6
				"appoggio":
					portata = 1.2
		if fine:
			portata *= maxf(0.0, 1.0 - fine_t * 0.8)
		if alta < 0.45 and not (i == attivo and stato == "colpo"):      # piantato: l'acqua esce da sotto e si allarga
			acqua.getto("tubo%d" % i, p, Vector3.ZERO, 0.0, dt)
			if randf() < dt * 1.6 * portata:
				acqua.cerchio(p + Vector3(randf() - 0.5, 0, randf() - 0.5) * 0.5, randf_range(0.6, 1.0), 1.1)
			if randf() < dt * 1.2 * portata:
				acqua.schizzo(Vector3(p.x, _terra(p) + 0.1, p.z), Vector3.ZERO, 2, 1.0, 0.045)
		else:
			acqua.getto("tubo%d" % i, p, esce * (1.0 + 1.4 * portata) + mossa * 0.55, 0.3 * sqrt(portata) if portata > 0.05 else 0.0, dt)
	_bava(dt)


## dalla bocca: un filo denso in mezzo che va e viene, due bave sottili ai lati. Prima della bordata l'acqua gli si
## raccoglie fra i denti
func _bava(dt: float) -> void:
	var giu := Vector3(0, -0.5, 0) + figura.basis.z.normalized() * 0.35
	for k in 4:
		var w := testa.to_global(_v(perni["bocca"][k]) - collo)
		var r := 0.0
		if not fine and sputo_pre < 0.0:
			if k == 0:
				r = 0.17 * smoothstep(-0.25, 0.5, sin(t * 0.9) + 0.5 * sin(t * 2.3))
			else:
				r = 0.07 * smoothstep(0.0, 0.25, sin(t * (0.8 + 0.23 * k) + k * 1.9))
		elif fine and fine_t < 2.2:      # l'ultima acqua che aveva dentro
			r = (0.26 if k == 0 else 0.1) * (1.0 - fine_t / 2.2)
		acqua.getto("bocca%d" % k, w, giu, r if r > 0.03 else 0.0, dt)
	if sputo_pre >= 0.0 and not fine:
		var c := testa.to_global(_v(perni["bocca"][0]) - collo) + figura.basis.z.normalized() * 0.4
		var u := 1.0 - clampf(sputo_pre / 0.8, 0.0, 1.0)
		acqua.palla(c, Vector3.ZERO, 0.1 + 0.48 * u * (1.0 + 0.07 * sin(t * 38.0)), 2.0)
		if randf() < 0.6:
			acqua.schizzo(c + Vector3(randf() - 0.5, -0.4, randf() - 0.5) * 0.7, Vector3.ZERO, 1, 0.7, 0.045)


func _exit_tree() -> void:
	if segno != null and is_instance_valid(segno):
		segno.queue_free()
	if acqua != null and is_instance_valid(acqua):
		acqua.queue_free()


## l'acqua che non si vede: nelle partite finte conta solo il gioco
class AcquaMuta extends AcquaViva:
	func getto(_c: String, _p: Vector3, _v3: Vector3, _r: float, _dt: float) -> void: pass
	func schizzo(_p: Vector3, _v3: Vector3, _q: int, _f: float, _r := 0.06) -> void: pass
	func corona(_p: Vector3, _s: Vector3, _f: float, _d := 9) -> void: pass
	func cerchio(_p: Vector3, _r: float, _d := 0.6) -> void: pass
	func palla(_p: Vector3, _v3: Vector3, _r: float, _s: float) -> void: pass
	func onda(_p: Vector3, _d: Vector3, _a: float, _m: float, _s: float) -> void: pass
	func passo(_dt: float) -> void: pass


## ---------------------------------------------------------------- partite finte: --siderun --sidegargoyle --partita [--lontano]
const PASSO_FINTO := 1.0 / 30.0


static func _partita(m) -> void:
	DebugKit.tappa(m, Campaign.list().find(Campaign.find("a3_via")))
	m.persist["casellante"] = true
	m.side_run_start(0.0, Campaign.find("a3_via"))
	var p: SidePlay = m.side_road.play
	m.side_road.frozen = true
	p.use_auto = true
	p.quiet = true
	var n: GargoyleAnteprima = p.custode
	n.set_process(false)
	SideTest.steps(p, 1)
	n._muovi(SideTest.DT)
	n.acqua.queue_free()
	n.acqua = AcquaMuta.new()
	m.add_child(n.acqua)
	var pl: Player = m.player
	var lontano := OS.get_cmdline_user_args().has("--lontano")
	pl.forced_w = Rpg.make_weapon(2, "staff" if lontano else "sword")
	print("VITA ", pl.max_hp, " DANNO ", pl.dmg())
	var bravure := [0.55, 0.8, 0.95]
	for a: String in OS.get_cmdline_user_args():      # una sola per volta: --bravura=0.8
		if a.begins_with("--bravura="):
			bravure = [float(a.substr(10))]
	for bravura: float in bravure:
		var ms := Time.get_ticks_msec()
		var conti := [0, 0, 0]
		var vinte := 0
		var tempo := 0.0
		var perse := 0.0
		var resta := 0.0
		var presi := {}
		for g in 3:
			seed(100 + g)
			p.rng.seed = 100 + g
			pl.flasks = 3
			pl.st = pl.max_st
			p._restart_at(p.length - 26.0)
			pl.hp = pl.max_hp
			pl.flasks = 3
			pl.inv = 0.0
			pl.pietra_cd = 0.0
			var t := 0.0
			var deciso := {}
			var hp0 := pl.hp
			while t < 240.0 and not n.fine and p.over == "":
				var u0 := Time.get_ticks_usec()
				var inp := n._finto(bravura, lontano, deciso)
				var u1 := Time.get_ticks_usec()
				m.state = "play"
				p.auto = inp
				p.step(PASSO_FINTO)
				var u2 := Time.get_ticks_usec()
				n._muovi(PASSO_FINTO)
				conti[0] += u1 - u0
				conti[1] += u2 - u1
				conti[2] += Time.get_ticks_usec() - u2
				t += PASSO_FINTO
				if pl.hp < hp0:
					perse += hp0 - pl.hp
					var chi := n.tipo + "/" + n.stato if n.stato in ["colpo", "appoggio"] else "acqua"
					presi[chi] = int(presi.get(chi, 0)) + 1
				hp0 = pl.hp
			tempo += t
			print("  scontro ", g, " durata ", snappedf(t, 0.1), " s, lui ", n.testa_pv, " fase ", n.fase, " occhi alti ", snappedf(float(deciso.get("quota", 0.0)), 0.1), "  ms ", conti.map(func(c: int) -> int: return c / 1000), " da ", Time.get_ticks_msec())
			resta += n.testa_pv / TESTA_PV
			if n.fine:
				vinte += 1
				n.fine = false
				n.fine_t = 0.0
				n._registra()
			await SideTest.frames(m, 1)
		print("ARACRON %s bravura %.2f: vinte %d/3, durata %.0f s, vita persa %.0f%%, vita rimasta a lui %.0f%%" % ["lontano" if lontano else "vicino", bravura, vinte, tempo / 3.0, perse / 3.0 / pl.max_hp * 100.0, resta / 3.0 * 100.0], "  colpi: ", presi, "  (", Time.get_ticks_msec() - ms, " ms)")
	SideTest._end(m)


func _finto(bravura: float, lontano: bool, deciso: Dictionary) -> Dictionary:
	var p := play
	var inp := {"aim": Vector2.RIGHT}
	var pericolo := ""
	var chi := ""
	for q: Dictionary in proiettili:
		var d := float(q["x"]) - p.x
		if d > 0.0 and d < (3.0 if q["tipo"] == "onda" else 2.6):
			pericolo = "salta" if q["tipo"] == "onda" else "schiva"
			chi = "p%s" % str(q["seme"])
	if attivo >= 0 and pericolo == "":
		if tipo == "spazzata" and stato == "carica" and stato_t > 0.9:
			pericolo = "salta"
			chi = "s%d" % int(parte.x * 1000.0)
		elif tipo == "mazzata" and ((stato == "carica" and stato_t > 0.8) or stato == "colpo") and absf(_quota(mira_w).x - p.x) < 2.2:
			pericolo = "schiva"
			chi = "m%d" % int(parte.x * 1000.0)
	if attivo >= 0 and tipo == "spazzata" and stato == "colpo":      # il salto si tiene premuto
		inp["hold"] = true
	if pericolo != "":
		if not deciso.has(chi):
			deciso[chi] = randf() < bravura
		if deciso[chi]:
			if pericolo == "salta":
				inp["jump"] = p.grounded
				inp["hold"] = true
			else:
				inp["roll"] = true
				inp["dir"] = -1.0 if p.x > p._limit() - 3.0 and pericolo == "schiva" and not chi.begins_with("p") else 1.0
			return inp
	var pl: Player = p.main.player
	if pl.hp < pl.max_hp * 0.4 and pl.flasks > 0 and pl.drink_t <= 0.0:
		inp["flask"] = true
	# il punto che conta: la testa quando e' aperta, se no l'occhio acceso (il tubo piu' vicino se non ci si arriva)
	var qui := Vector2(p.x, p.h + 1.15)
	var meta := _quota(testa.to_global(_v(perni["centro"]) - collo))
	if not _stordito():
		meta = _quota(testa.to_global(_v(perni["occhi"][0 if occhio_pv[0] > 0 else 1]) - collo))
	if not lontano and not _stordito():      # con la spada si resta a terra e si va sul tubo piu' vicino
		var vicino := 1e9
		for i in 8:
			var q := _quota(_punta(i))
			if not morti[i] and qui.distance_to(q) < vicino:
				vicino = qui.distance_to(q)
				meta = q
	deciso["quota"] = maxf(float(deciso.get("quota", 0.0)), meta.y)
	var dist := meta.x - p.x
	inp["aim"] = (meta - qui).normalized()
	if lontano:
		inp["dir"] = 1.0 if dist > (4.0 if _stordito() else 8.0) else (-1.0 if dist < 5.5 and not _stordito() else 0.0)
		inp["attack"] = pl.st > 25.0
	else:
		inp["dir"] = 1.0 if dist > 1.2 else 0.0
		if qui.distance_to(meta) < 3.6 and pl.st > 25.0:
			inp["attack"] = true
		elif _stordito() and dist < 2.5 and p.grounded and meta.y - qui.y > 2.2 and pl.st > 25.0:
			inp["jump"] = true
			inp["hold"] = true
	return inp
