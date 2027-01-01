class_name FinaliCine
extends Node3D
## I TRE FINALI (STORIA.md). La regia e' nelle scene scenes/finali/*.tscn: figure, camera, luci e parole sono nodi e tracce
## dell'AnimationPlayer "Regia", da spostare in Godot. Qui ci sono solo l'ordine delle scene, la scelta (la fa il debito,
## nessun menu) e quello che serve per girarle nel mondo vero.
##   cripta   inizio comune, poi "spezza" (gli sfila il Cronotone) oppure "colpisce"
##   alba     1. l'anello si rompe      vespra   2. l'anello continua      trono    3. Kilgore diventa il Signore
##   domani   Ottavia, prima dello scontro, solo per chi ha il suo minuto intatto
## Nei nodi, i valori fra i metadati si cambiano dall'ispettore: "chiave", "filo", "dramma", "luce" (chiaroscuro di una
## figura), "strati" (le luci riservate a lei), "terra" (segue il suolo), "oggetto" [tipo, variante], "fiamma" (grandezza).

const POCHI := 5            # fino a qui l'anello si rompe
const TRONO := Vector3(10.5, 0, 43.0)      # nella Cripta (area dF)
const OTTAVIA := "ottavia_domani"          # persist: e' gia' apparsa
const CANCELLA := 8                        # quanti morti toglie dal debito
const VICINO := 11.0                       # celle dal Signore: qui si ferma l'ora

@export var ora := 0.0                     ## ora del giorno (0 = non la tocca)
@export var ambiente := 1.0                ## luce d'ambiente rispetto al gioco
@export var sole := 1.0                    ## sole o luna del gioco
@export var foto := Vector2(1.4, 0.8)      ## contrasto e saturazione
@export var alba := false                  ## il cielo dell'alba
@export_range(0.0, 1.0) var cenere := 0.0  ## quanto del Signore e' gia' cenere (la anima la regia)

var gm
var fatto := Callable()
var quali: Array = []        # le animazioni da far scorrere, in fila
var _t := 0.0
var _prima := {}
var _corpo_cenere: Array = []
var _fiamme: Array = []
var _partita := false

static var corrente: FinaliCine
static var ultimo := -1      # il finale appena visto


# ------------------------------------------------------------------ quale finale
static func esito(m) -> int:
	var n: int = (m.persist.get("debito_morti", []) as Array).size()
	return 0 if n <= POCHI else (1 if n < Debito.MAX else 2)


## il Signore e' caduto: vero se la scena parte (senza mondo 3D resta la schermata di sempre)
static func parti(m, forzato := -1) -> bool:
	if not (m.skin is W3DSkin) or m.area != "dF":
		return false
	var e := esito(m) if forzato < 0 else forzato
	ultimo = e
	_gira.call_deferred(m, e)
	return true


static func _gira(m, e: int) -> void:
	for n in m.enemies.duplicate():
		if is_instance_valid(n):
			n.queue_free()
	m.enemies.clear()
	m.boss = null
	await _scena(m, "cripta", ["inizio", "spezza" if e == 0 else "colpisce"])
	if e == 2:
		await _scena(m, "trono", ["trono"])
	else:
		m.fade.color.a = 1.0
		m.state = "fade"
		m.build_area("world")
		await _scena(m, "alba" if e == 0 else "vespra", ["alba" if e == 0 else "vespra"])
	m.fade.color.a = 0.0
	m.state = "win"
	m.over_t = 1.5


static func _scena(m, nome: String, anim: Array) -> void:
	var fine := [false]
	play(m, nome, anim, func() -> void: fine[0] = true)
	while not fine[0]:
		await m.get_tree().process_frame


static func play(m, nome: String, anim: Array, on_done := Callable()) -> FinaliCine:
	var sk: W3DSkin = m.skin
	var c: FinaliCine = (load("res://scenes/finali/%s.tscn" % nome) as PackedScene).instantiate()
	c.gm = m
	c.fatto = on_done
	c.quali = anim.duplicate()
	var ant := c.get_node_or_null("Anteprima")
	if ant != null:
		ant.free()
	c._prima = {"curve": sk.curve, "hud": m.hud.visible, "pos": m.player.position, "polvere": sk.dust.visible}
	var at := TRONO
	if nome == "alba" or nome == "vespra":
		var v := Vector2(m.SEEDS[0]) + (Vector2(17.6, -67.6) if nome == "alba" else Vector2(7.0, 5.0))      # le celle del gioco sono gia' le coordinate 3D
		at = Vector3(v.x, sk.elev_at(v.x, v.y), v.y)
		m.player.position = (v + Vector2(-12, 0)) * 16.0      # il mondo si carica attorno alla scena; chi gioca sta alle spalle della camera
		m.ensure_area(v * 16.0, 2)      # alberi, massi e rovine ci sono sempre, anche se chi gioca non e' mai passato di qui
	elif nome != "domani":
		m.player.position = Vector2(at.x, at.z + 12.0) * 16.0
	c.position = at
	m.state = "fade"
	m.hud.visible = false
	sk.curve = 0.0
	if c.ora > 0.0:
		W3DWeather.gira(m, "", c.ora)
	corrente = c
	sk.vp.add_child(c)
	return c


## chi ha speso il minuto trova nella Cripta una poltrona vuota, con la vestaglia rossa del barone. Nessuna spiegazione
static var _posto: Node3D


static func poltrona(m) -> void:
	var serve: bool = m.area == "dF" and m.skin is W3DSkin and m.persist.has(MinutoOttavia.USATO)
	if is_instance_valid(_posto):
		if not serve:
			_posto.queue_free()
			_posto = null
		return
	if not serve:
		return
	var sk: W3DSkin = m.skin
	_posto = (load("res://scenes/finali/poltrona_barone.tscn") as PackedScene).instantiate()
	_posto.get_node("Vista").free()
	OggettiScene.assicura("poltrona_orecchie")
	var o := W3DBuilder.new()
	OggettiScene.costruttore_mondo(o)
	OggettiScene.metti_variante(o, "poltrona_orecchie", 0, Transform3D.IDENTITY)
	var mi := MeshInstance3D.new()
	mi.mesh = o.mesh()
	mi.material_override = sk.mat
	_posto.add_child(mi)
	sk.vp.add_child(_posto)
	sk._disegno_luce(_posto)
	_posto.position = Vector3(6.7, 0, 43.0)      # l'angolo accanto al trono
	_posto.rotation.y = 0.05


## Ottavia, prima dello scontro: a ogni fotogramma di gioco (main.gd)
## Una luce fredda che segue il Signore nello scontro: scuro su pavimento scuro non si leggeva.
static var _luce: OmniLight3D = null

static func lume(m) -> void:
	var serve: bool = m.area == "dF" and m.state == "play" and m.skin is W3DSkin and is_instance_valid(m.boss) and str(m.boss.kind) == Debito.BOSS and not m.boss.dying
	if not serve:
		if is_instance_valid(_luce):
			_luce.visible = false
		return
	if not is_instance_valid(_luce):
		_luce = OmniLight3D.new()
		_luce.light_color = Color(0.66, 0.72, 0.92)
		_luce.light_energy = 2.4
		_luce.omni_range = 7.5
		_luce.omni_attenuation = 1.1
		_luce.light_specular = 0.0
		_luce.shadow_enabled = false
		(m.skin as W3DSkin).vp.add_child(_luce)
	_luce.visible = true
	_luce.position = Vector3(m.boss.position.x / 16.0, 3.6, m.boss.position.y / 16.0 - 1.4)


static func ottavia(m) -> void:
	poltrona(m)
	lume(m)
	if m.area != "dF" or m.state != "play" or m.run_mode or not (m.skin is W3DSkin) or not bool(m.persist.get(MinutoOttavia.KEY, false)) or m.persist.has(OTTAVIA):
		return
	if m.boss == null or not is_instance_valid(m.boss) or str(m.boss.kind) != Debito.BOSS or m.boss.dying:
		return
	if m.player.position.distance_to(m.boss.position) > VICINO * 16.0:
		return
	m.persist[OTTAVIA] = true
	m.boss.awake = false
	play(m, "domani", ["domani"], func() -> void:
		var debito: Array = m.persist.get("debito_morti", [])
		m.persist["debito_morti"] = debito.slice(0, maxi(0, debito.size() - CANCELLA))
		m.persist.erase(MinutoOttavia.KEY)      # il minuto l'ha speso lei
		m.state = "play"
		m.save_game())


# ------------------------------------------------------------------ la scena
func _enter_tree() -> void:
	if gm == null:
		VistaMondo.prova = true


func _ready() -> void:
	if not has_node("Regia"):      # mentre la si costruisce
		return
	for ap: AnimationPlayer in find_children("Mosse", "AnimationPlayer", true, false):
		ap.autoplay = ""
		ap.stop()
		ap.active = false
	for arma: Node3D in find_children("Arma*", "Node3D", true, false):
		arma.visible = false
	Sottotitolo.veste($Schermo/Parole as Label)
	($Camera as Camera3D).make_current()
	var regia: AnimationPlayer = $Regia
	if gm == null:
		regia.play(regia.get_animation_list()[0])
		return
	process_priority = 1001      # dopo il motore del mondo, che rimette le sue luci
	_veste()
	var sk: W3DSkin = gm.skin
	_prima["amb"] = sk.env.ambient_light_energy
	sk._mp("hero_see", 0.0)
	sk.photo(foto.x, foto.y)
	($Schermo/Nero as Control).modulate.a = 1.0
	for i in 900:      # nero finche' il mondo attorno non e' pronto
		await get_tree().process_frame
		if not is_inside_tree() or is_queued_for_deletion():
			return
		if gm.area != "world" or (i > 90 and sk.world_on and sk.jobs.is_empty() and sk.pending_rebuild.is_empty()):
			break
	for f: Node3D in find_children("*", "Node3D", true, false):
		if f.has_meta("terra"):
			_a_terra(f)
	sk.attori_fermi = true      # solo adesso: prima il mondo attorno deve potersi costruire
	await CutSalta.calma(self)
	if not is_inside_tree() or is_queued_for_deletion():
		return
	gm.fade.color.a = 0.0
	_partita = true
	regia.animation_finished.connect(func(_n: StringName) -> void: _avanti())
	_avanti()


func _avanti() -> void:
	if quali.is_empty():
		_chiudi()
	else:
		($Regia as AnimationPlayer).play(str(quali.pop_front()))


## luci tagliate sulle figure, materiali del mondo agli oggetti, fuoco vivo
func _veste() -> void:
	var sk: W3DSkin = gm.skin
	var mt := sk.mat.duplicate() as ShaderMaterial      # gli oggetti stanno dove la scena li mette: niente quota ne' curvatura
	mt.set_shader_parameter("ground_follow", 0.0)
	mt.set_shader_parameter("curve", 0.0)
	mt.set_shader_parameter("hero_see", 0.0)
	for v: Node in find_children("Vista", "Node3D", true, false):
		v.free()
	for n: Node3D in find_children("*", "Node3D", true, false):
		if n.has_meta("dramma"):
			sk._disegno_luce(n)
			for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				for s: int in n.get_meta("strati", []):
					mi.set_layer_mask_value(s, true)
				var q := mi.material_override as ShaderMaterial
				if q == null:
					continue
				q = q.duplicate()
				mi.material_override = q
				q.set_shader_parameter("dramma", float(n.get_meta("dramma")))
				q.set_shader_parameter("chiave", (n.get_meta("chiave", Vector3(0.5, 0.6, 0.6)) as Vector3).normalized())
				q.set_shader_parameter("filo", n.get_meta("filo", Color(0.4, 0.45, 0.7)))
				q.set_shader_parameter("luce_k", float(n.get_meta("luce", 1.0)))
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				if n.name == "Signore":
					_incenerisce(q)
		elif n.has_meta("oggetto"):
			var og: Array = n.get_meta("oggetto")
			OggettiScene.assicura(str(og[0]))
			var o := W3DBuilder.new()
			OggettiScene.costruttore_mondo(o)
			OggettiScene.metti_variante(o, str(og[0]), int(og[1]), Transform3D.IDENTITY)
			var mi := MeshInstance3D.new()
			mi.mesh = o.mesh()
			mi.material_override = mt
			n.add_child(mi)
		elif n.has_meta("fiamma"):
			var rf := RandomNumberGenerator.new()
			rf.seed = 5
			_fiamme.append(Fiamma.lingue(n, mt, rf, float(n.get_meta("fiamma"))))
	# la stanza rossa e' quella del televisore (scenes/loggia/cutscene.tscn): si prende da li' com'e' adesso
	var posto := get_node_or_null("Stanza") as Node3D
	if posto != null:
		var l := (load("res://scenes/loggia/cutscene.tscn") as PackedScene).instantiate()
		var st := l.get_node("Stanza") as Node3D
		var amb: Environment = l.get("ambiente_stanza")
		l.remove_child(st)
		_senza_padrone(st)
		l.free()
		posto.add_child(st)
		st.position = Vector3.ZERO
		st.visible = true
		posto.set_meta("ambiente", amb)
		(st.get_node("Omino") as Node3D).visible = false
		for arma: Node3D in st.find_children("Arma*", "Node3D", true, false):
			arma.visible = false
		for ap: AnimationPlayer in st.find_children("Mosse", "AnimationPlayer", true, false):
			ap.active = false


static func _senza_padrone(n: Node) -> void:
	n.owner = null
	for ch in n.get_children():
		_senza_padrone(ch)


## lo stesso disegno del personaggio, che pero' si consuma dal basso: le mani, la veste, il volto per ultimo
func _incenerisce(q: ShaderMaterial) -> void:
	var sh := Shader.new()
	sh.code = q.shader.code.replace("void fragment() {", "uniform float cenere = 0.0;\nuniform vec2 cenere_y = vec2(0.0, 1.6);\nvoid fragment() {\n\tif (cenere > 0.001 && vn3(wpos * 26.0) * 0.45 + vn3(wpos * 9.0) * 0.25 + clamp((wpos.y - cenere_y.x) / cenere_y.y, 0.0, 1.0) * 0.6 < cenere * 1.35) discard;")
	q.shader = sh
	q.set_shader_parameter("cenere_y", Vector2(global_position.y if is_inside_tree() else 0.0, 1.7))
	_corpo_cenere.append(q)


func _a_terra(f: Node3D) -> void:
	var g := f.global_position
	g.y = gm.skin.elev_at(g.x, g.z) + float(f.get_meta("terra"))
	f.global_position = g


func _process(dt: float) -> void:
	for q: ShaderMaterial in _corpo_cenere:
		q.set_shader_parameter("cenere", cenere)
	if gm == null or is_queued_for_deletion():
		return
	_t += dt
	var sk: W3DSkin = gm.skin
	gm.state = "fade"
	gm.player.hp = gm.player.max_hp
	sk.curve = 0.0
	var cam: Camera3D = $Camera
	cam.make_current()
	var st := get_node_or_null("Stanza") as Node3D
	if st != null:      # la stanza sta molto piu' in alto: la camera ci va con uno stacco, e prende il suo ambiente
		cam.environment = st.get_meta("ambiente", null) if cam.position.y > 100.0 else null
	for id in sk.dyn:
		var n: Variant = sk.dyn[id].get("node")
		if is_instance_valid(n):
			(n as Node3D).visible = false
	sk.env.ambient_light_energy = float(_prima["amb"]) * ambiente
	sk.sun.light_energy *= sole
	sk.hero_light.light_energy = 0.0
	sk.dust.visible = false
	if sk.weather3d != null:
		for w: Array in sk.weather3d.wisps:
			(w[0] as Node3D).scale = Vector3.ONE * 0.001
	if ora > 0.0:
		gm.day_t = ora
	if alba and sk.weather3d != null:
		var ci: ShaderMaterial = sk.weather3d.sky_mat
		ci.set_shader_parameter("crepuscolo", 1.0)
		ci.set_shader_parameter("giorno", 0.55)
		ci.set_shader_parameter("nuvole", 0.42)
		ci.set_shader_parameter("brace_orizzonte", Color(0.74, 0.44, 0.27))
		ci.set_shader_parameter("brace_alto", Color(0.20, 0.17, 0.25))
	for i in _fiamme.size():
		Fiamma.anima(_fiamme[i], _t + i * 1.7)
	for f: Node in get_children():
		if f.has_meta("terra"):
			_a_terra(f as Node3D)
	if _partita and _t > 1.5 and CutSalta.chiesto():
		_chiudi()


## chiamata dalle tracce della regia
func suono(nome: String) -> void:
	if gm != null:
		gm.snd(nome)


## chiamata dalla regia: Kilgore tira fuori l'arma con cui ha giocato
func impugna(si := true) -> void:
	var qual := "spada"
	if gm != null and not gm.player.disarmed:
		qual = Disegni.arma_di(str(gm.player.weapon()["f"]))
	var a := get_node("Kilgore").find_child("Arma_" + qual, true, false) as Node3D
	if a != null:
		a.visible = si


func _chiudi() -> void:
	if gm == null or is_queued_for_deletion():
		return
	var sk: W3DSkin = gm.skin
	corrente = null
	sk.attori_fermi = false
	for id in sk.dyn:
		var n: Variant = sk.dyn[id].get("node")
		if is_instance_valid(n):
			(n as Node3D).visible = true
	sk._mp("hero_see", 1.0)
	sk.photo(1.0, 1.0)
	sk.env.ambient_light_energy = _prima["amb"]
	sk.dust.visible = _prima["polvere"]
	if ora > 0.0:
		W3DWeather.gira_fine(gm)
	sk.curve = _prima["curve"]
	gm.player.position = _prima["pos"]
	sk.cam.make_current()
	gm.hud.visible = _prima["hud"]
	queue_free()
	if fatto.is_valid():
		fatto.call()
