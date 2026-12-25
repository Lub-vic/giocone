class_name RampinoStoria
extends CanvasLayer
## ATTO III, dopo il Barone: "il dente di ferro" (STORIA.md). Il rampino scheggiato -> il tetto del fienile, giocato
## (scenes/rampino/tetto.tscn) -> il cappuccio che cade. Ogni parte gira in un mondo suo, sopra il gioco fermo.

const DOVUTO := "rampino_dovuto"
const PARTI := ["res://scenes/rampino/dente.tscn", "res://scenes/rampino/tetto.tscn", "res://scenes/rampino/rivelazione.tscn"]

static var corrente: RampinoStoria = null
static var _detto := false

var gm
var vista: SubViewport
var parte := -1
var _hud := true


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
	var box := SubViewportContainer.new()
	box.stretch = true
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(box)
	vista = SubViewport.new()
	vista.own_world_3d = true
	box.add_child(vista)
	_hud = gm.hud.visible
	gm.hud.visible = false
	gm.state = "fade"
	_avanti()


func _process(_dt: float) -> void:
	gm.state = "fade"


func _avanti() -> void:
	for c in vista.get_children():
		c.queue_free()
	parte += 1
	if parte >= PARTI.size():
		_fine()
		return
	var n: Node = (load(PARTI[parte]) as PackedScene).instantiate()
	n.set("gm", gm)
	n.connect("finito", _avanti, CONNECT_DEFERRED)
	vista.add_child(n)


func _fine() -> void:
	corrente = null
	_detto = false
	var era := bool(gm.persist.get(DOVUTO, false))
	gm.persist.erase(DOVUTO)
	gm.hud.visible = _hud
	gm.fade.color.a = 1.0
	gm.state = "play"
	gm.create_tween().tween_property(gm.fade, "color:a", 0.0, 0.8)
	Story.say_line(gm, "KILGORE", "QUELLA NOTTE NESSUNO E' VENUTO A SALVARMI. SONO VENUTO IO.")
	if era:
		gm.save_game()
	queue_free()
