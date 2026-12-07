class_name CampanaCine
extends Node3D
## LA CUTSCENE FINALE DELLA FASE 1, alla Campana dei Condannati: la torre sull'altura e, a ogni rintocco, il mondo che
## per un lampo diventa un altro. La regia sta tutta in scenes/campana/cutscene.tscn: camera, stacchi, rintocchi e
## lampi sono nodi e tracce dell'AnimationPlayer "finale", da spostare in Godot (F6 la fa vedere da sola).
## Qui c'e' solo l'aggancio al gioco.

const SCENA := "res://scenes/campana/cutscene.tscn"
const TORRE := "res://scenes/campana/torre.tscn"
## dal punto dell'oggetto "campana" (la porta) al centro della torre, in celle
const CENTRO := Vector2(-0.5, -4.5)
const VISTA := 175.0       # fin dove si disegna il mondo durante la cutscene

## falso nel deserto: spariscono il terreno e il bosco, restano le dune e gli alberi secchi
@export var terreno := true

var gm                       # Main (nullo nell'editor)
var fine := Callable()
var _t := 0.0
var _prima := {}
var _pronta := false


static func play(m, done: Callable) -> CampanaCine:
	var sk: W3DSkin = m.skin
	var at: Vector2 = m.player.position / 16.0
	for a in m.arenas:
		if a["def"]["id"] == "a_vil":
			at = (a["pos"] as Vector2) / 16.0 + CENTRO
	var c: CampanaCine = (load(SCENA) as PackedScene).instantiate()
	c.gm = m
	c.fine = done
	c.position = Vector3(at.x, 0.0, at.y)
	c._prima = {"pos": m.player.position, "curve": sk.curve, "hud": m.hud.visible, "ora": m.day_t, "meteo": m.weather, "meteo_t": m.weather_t}
	m.state = "fade"
	m.hud.visible = false
	# l'eroe sta alle spalle della camera: mondo e luci si caricano attorno a lui
	var verso: Vector2 = c.get_meta("verso")
	m.player.position = (at - verso * 24.0) * 16.0
	m.day_t = 0.3
	m.set_weather("")
	m.weather_t = 9999.0
	sk.curve = 0.0
	sk.vp.add_child(c)
	return c


func _ready() -> void:
	var regia: AnimationPlayer = $Regia
	regia.animation_finished.connect(func(_n): _chiudi())
	if gm == null:
		($Quota/Camera as Camera3D).make_current()
		regia.play("finale")
		return
	var sk: W3DSkin = gm.skin
	# la torre della scena prende il posto di quella del mondo (che il gioco nasconde quando l'eroe e' lontano)
	for pezzo: MeshInstance3D in $Torre.find_children("*", "MeshInstance3D"):
		pezzo.material_override = sk.mat
	($Torre/Campana as Node3D).visible = false
	# visioni e camera seguono il terreno; gli alberi secchi li alza lo shader del gioco
	$Quota.position.y = sk.elev_at(position.x, position.z)
	($Secco as MeshInstance3D).material_override = sk.mat
	# dietro il nero si carica il paesaggio fino all'orizzonte
	for i in 3:
		await get_tree().process_frame
	gm.ensure_area(gm.player.position, 3)
	sk.fade_a = VISTA
	var qui: Vector2 = sk.pos
	sk.pos = gm.player.position / 16.0 - sk.world_off      # il caricamento ragiona in coordinate del mondo 3D
	sk._stream(true)
	sk.pos = qui
	_pronta = true
	($Quota/Camera as Camera3D).make_current()
	regia.play("finale")


func _process(dt: float) -> void:
	if gm == null:
		return
	var sk: W3DSkin = gm.skin
	sk.curve = 0.0
	sk.fade_a = VISTA
	gm.state = "fade"
	($Quota/Camera as Camera3D).make_current()
	_mondo(terreno)
	if _pronta:
		_t += dt
		if _t > 1.5 and (Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("ui_accept")):
			_chiudi()


## accende il mondo di adesso oppure quello morto
func _mondo(vivo: bool, fine_scena := false) -> void:
	for k in gm.skin.chunks:
		(gm.skin.chunks[k]["node"] as Node3D).visible = vivo
	($Torre/Bosco as Node3D).visible = vivo
	for torre in get_tree().get_nodes_in_group("torre_campana"):
		# il gioco puo' riaccendere la torre del mondo: si spengono i suoi pezzi, campana compresa
		for pezzo: Node3D in torre.get_children():
			pezzo.visible = fine_scena
	($Secco as Node3D).visible = not vivo


## chiamata dalle tracce della regia: un rintocco, piu' o meno forte
func rintocco(forza: float) -> void:
	var a: AudioStreamPlayer = $Rintocco
	a.pitch_scale = 0.72
	a.volume_db = linear_to_db(clampf(forza, 0.05, 1.0))
	a.play()
	if gm != null:
		gm.skin.shake = maxf(gm.skin.shake, forza)


## il colpo che accompagna ogni visione
func tuono(tono: float) -> void:
	var a: AudioStreamPlayer = $Tuono
	a.pitch_scale = tono
	a.play()


func _chiudi() -> void:
	if gm == null or is_queued_for_deletion():
		return
	var sk: W3DSkin = gm.skin
	_mondo(true, true)
	gm.player.position = _prima["pos"]
	gm.day_t = _prima["ora"]
	gm.set_weather(_prima["meteo"])
	gm.weather_t = _prima["meteo_t"]
	sk.curve = _prima["curve"]
	sk.cam.make_current()
	gm.hud.visible = _prima["hud"]
	gm.fade.color.a = 1.0
	gm.state = "play"
	queue_free()
	if fine.is_valid():
		fine.call()
	if gm.state == "play":
		gm.create_tween().tween_property(gm.fade, "color:a", 0.0, 0.6)
