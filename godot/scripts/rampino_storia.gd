class_name RampinoStoria
extends CanvasLayer
## ATTO III, dopo il Barone: "il dente di ferro" (STORIA.md). Il rampino scheggiato -> il tetto del fienile, giocato
## (scenes/rampino/tetto.tscn) -> il cappuccio che cade. Dal 29 dicembre si gira nel mondo vero, al fienile della prima volta
## (prima ogni parte stava in un set suo, vuoto: resta cosi' solo senza la pelle 3D).

const DOVUTO := "rampino_dovuto"
const PARTI := ["res://scenes/rampino/dente.tscn", "res://scenes/rampino/tetto.tscn", "res://scenes/rampino/rivelazione.tscn"]

static var corrente: RampinoStoria = null
static var _detto := false

var gm
var vista: SubViewport
var parte := -1
var _hud := true
var luogo: Node3D             # il fienile vero: qui dentro stanno le parti (nullo nel set vuoto)
var _pezzo: Node              # la parte che gira adesso
var _prima := {}
const LUCE := [0.075, 1.0, 0.34]
const DOVE := [Vector3(1.0, 1.75, 9.0), Vector3.ZERO, Vector3(0.0, 5.45, 0.8)]      # nel sistema del fienile: davanti al portone, il tetto, il colmo


## chiamata a ogni fotogramma: aspetta che si sia nel mondo e che le parole del Barone siano finite
static func forse(m) -> void:
	if not bool(m.persist.get(DOVUTO, false)) or m.state != "play" or m.area != "world" or m.side_road != null or not m.loading_enabled():      # nelle prove non parte
		return
	if corrente != null and is_instance_valid(corrente):
		return
	if not _detto:
		_detto = true
		Story.say_line(m, "KILGORE", "L'ULTIMO COLPO DEL BARONE HA SCHEGGIATO IL RAMPINO. QUEL DENTE CHE MANCA... NE HO UNO IN TASCA DALLA NOTTE DEL FIENILE.")
		return
	avvia(m)


## `da`: da quale parte si comincia (0 il dente, 1 il tetto, 2 la rivelazione), per rivederle dal menu debug
static func avvia(m, da := 0) -> void:
	var s := RampinoStoria.new()
	s.gm = m
	s.parte = da - 1
	s.layer = 80
	corrente = s
	m.add_child(s)


func _ready() -> void:
	_hud = gm.hud.visible
	gm.hud.visible = false
	gm.state = "fade"
	process_priority = 1000      # dopo il motore del mondo, che riaccenderebbe eroe e nemici
	if gm.skin is W3DSkin and (gm.skin as W3DSkin).world_on and gm.barn_pos.x >= 0.0:
		gm.fade.color.a = 1.0
		_al_fienile()
		await CutSalta.calma(self, 20, 240)
		if not is_inside_tree() or is_queued_for_deletion():
			return
		_avanti()
		gm.fade.color.a = 0.0      # il nero, da qui, e' quello delle parti
		return
	var box := SubViewportContainer.new()
	box.stretch = true
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(box)
	vista = SubViewport.new()
	vista.own_world_3d = true
	box.add_child(vista)
	_avanti()


## ci si sposta (dietro il nero) al fienile, di notte: la scena sta dove stava quella dell'Atto I
func _al_fienile() -> void:
	var sk: W3DSkin = gm.skin
	_prima = {"pos": gm.player.position, "curve": sk.curve}
	luogo = Node3D.new()
	luogo.position = Vector3(gm.barn_pos.x, sk.elev_at(gm.barn_pos.x, gm.barn_pos.y), gm.barn_pos.y)
	for mg in sk.megas:
		if str(mg[0]) == "barn":
			luogo.rotation.y = float(mg[2]) - verso()
	sk.attori_fermi = true
	sk.curve = 0.0
	var qui: Vector3 = luogo.transform * Vector3(-10.0, 0.0, 3.0)
	gm.player.position = gm.cell_pos(gm.free_near(Vector2i(floori(qui.x), floori(qui.z))))
	gm.ensure_area(gm.player.position, 2)
	W3DWeather.gira(gm)
	sk.vp.add_child(luogo)
	var mischia := luogo.transform * Vector3(1.4, 0.0, 7.2)      # pestata come la prima volta (rampino_cine.gd)
	ErbaMondo.calpestata = Vector3(mischia.x, mischia.z, 2.3)


## com'era girato il fienile quando e' stata scritta la regia: lo dice la cutscene dell'Atto I
static func verso() -> float:
	var st := (load(RampinoCine.SCENA) as PackedScene).get_state()
	for i in st.get_node_property_count(0):
		if st.get_node_property_name(0, i) == &"metadata/yaw":
			return float(st.get_node_property_value(0, i))
	return 0.0


func _process(_dt: float) -> void:
	gm.state = "fade"
	if luogo == null:
		return
	gm.skin.curve = 0.0
	_attori(false)
	if is_instance_valid(_pezzo):
		var cam := _pezzo.get_node_or_null("Camera" if _pezzo.has_node("Camera") else "Scena/Camera") as Camera3D
		if cam != null:
			cam.make_current()


## la gente, i nemici e l'eroe del gioco non si vedono durante la scena
func _attori(si: bool) -> void:
	for id in gm.skin.dyn:
		var n: Variant = gm.skin.dyn[id].get("node")
		if is_instance_valid(n):
			(n as Node3D).visible = si


func _avanti() -> void:
	if is_queued_for_deletion():
		return
	for c in (luogo if luogo != null else vista).get_children():
		c.queue_free()
	parte += 1
	if parte >= PARTI.size():
		_fine()
		return
	var n: Node = (load(PARTI[parte]) as PackedScene).instantiate()
	n.set("gm", gm)
	n.connect("finito", _avanti, CONNECT_DEFERRED)
	_pezzo = n
	if luogo == null:
		vista.add_child(n)
		return
	# cielo, luna, terra e fienile li mette il mondo: quelli finti si tolgono prima di entrare
	n.set("nel_mondo", true)
	for finto in ["Ambiente", "Luna", "Scena/Anteprima"]:
		var f := n.get_node_or_null(finto)
		if f != null:
			f.free()
	(n as Node3D).position = DOVE[parte]
	if parte != 1:      # luci pensate per il set vuoto: qui l'esposizione e' quella del mondo
		for l: Light3D in n.find_children("*", "Light3D", true, false):
			l.light_color = l.light_color * LUCE[parte]
	CineSet.su(n, gm.skin)
	luogo.add_child(n)
	gm.skin._disegno_luce(n)


func _fine() -> void:
	corrente = null
	_detto = false
	var era := bool(gm.persist.get(DOVUTO, false))
	gm.persist.erase(DOVUTO)
	if luogo != null:
		var sk: W3DSkin = gm.skin
		_attori(true)
		ErbaMondo.calpestata = Vector3.ZERO
		luogo.queue_free()
		sk.attori_fermi = false
		sk.curve = _prima["curve"]
		gm.player.position = _prima["pos"]
		gm.ensure_area(gm.player.position, 2)
		W3DWeather.gira_fine(gm)
		sk.cam.make_current()
	gm.hud.visible = _hud
	gm.fade.color.a = 1.0
	gm.state = "play"
	gm.create_tween().tween_property(gm.fade, "color:a", 0.0, 0.8)
	Story.say_line(gm, "KILGORE", "QUELLA NOTTE NESSUNO E' VENUTO A SALVARMI. SONO VENUTO IO.")
	if era:
		gm.save_game()
	queue_free()
