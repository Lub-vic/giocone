extends Node3D
## LE LUCI SUL VILLAGGIO (Atto I): appena fuori dalle celle Kilgore vede, lontano, bagliori, fumo e lampi sul villaggio
## assaltato, e in alto tre luci ferme. Prende il posto del paesano che gli correva incontro (che non poteva sapere
## che proprio in quel momento stava uscendo). Finita la scena si segue la freccia verso il villaggio e, strada
## facendo, arriva il rapimento dell'ufo (story.gd).
## La regia sta in scenes/luci/cutscene.tscn (AnimationPlayer "Regia", animazione "entrata"): si modifica in Godot,
## F6 la fa vedere da sola. Qui c'e' solo l'aggancio al gioco.

const SCENA := "res://scenes/luci/cutscene.tscn"
const VISTA := 56.0        # fin dove si disegna il mondo durante la scena: come il gioco normale, cosi i blocchi gia' pronti bastano (a 95 il caricamento durava 14 s)
const FALO := Vector2(3.5, 0.5)      # il villaggio: dal punto di SEEDS[0] al suo falo'

var gm                       # Main (nullo con F6)
var fine := Callable()
var _t := 0.0
var _prima := {}
var _pronta := false


## False se qui non si puo' mostrare (senza mondo 3D): il chiamante va avanti da solo
static func play(m, done: Callable) -> Node3D:
	if not (m.skin is W3DSkin) or m.area != "world" or not (m.skin as W3DSkin).world_on:
		return null
	var sk: W3DSkin = m.skin
	var c: Node3D = (load(SCENA) as PackedScene).instantiate()
	c.gm = m
	c.fine = done
	var v: Vector2 = Vector2(m.SEEDS[0]) + FALO      # nel mondo unico le celle di gioco sono gia' le coordinate 3D
	c.position = Vector3(v.x, sk.elev_at(v.x, v.y), v.y)
	c._prima = {"curve": sk.curve, "hud": m.hud.visible, "ora": m.day_t, "meteo": m.weather, "meteo_t": m.weather_t}
	m.state = "fade"
	m.sfx_node.tieni(true)      # uscendo dalla prigione la musica si interrompe: durante le luci c'e' solo il rombo lontano
	m.hud.visible = false
	m.day_t = 0.02      # la notte: i bagliori si vedono
	m.set_weather("")
	m.weather_t = 9999.0
	sk.curve = 0.0
	if sk.weather3d != null:
		sk.weather3d.subito()      # la pioggia di prima non resta nei primi secondi
	sk.vp.add_child(c)
	return c


func _ready() -> void:
	var regia: AnimationPlayer = $Regia
	if gm == null:
		($Quota/Camera as Camera3D).make_current()
		regia.play("entrata")
		return
	regia.animation_finished.connect(func(_n): _chiudi())
	for nome: String in ["Cielo", "Suolo"]:      # in gioco il cielo e il terreno sono quelli veri
		get_node(nome).free()
	($Schermo/NeroSchermo as Control).modulate.a = 1.0
	var sk: W3DSkin = gm.skin
	# la camera sta dietro l'eroe e guarda verso il villaggio
	var h: Vector2 = gm.player.position / 16.0
	var verso := Vector2(position.x, position.z) - h
	var q := $Quota as Node3D
	q.global_position = Vector3(h.x, sk.elev_at(h.x, h.y), h.y)
	q.rotation.y = atan2(-verso.x, -verso.y)
	# dietro il nero si carica il paesaggio fino al villaggio
	for i in 3:
		await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	gm.ensure_area(gm.player.position, 3)
	print("LUCI ensure_area ms=", Time.get_ticks_msec() - t0)
	sk.fade_a = 20.0      # in modo sincrono solo il paesaggio vicino: il resto arriva a poco a poco durante la scena
	var qui: Vector2 = sk.pos
	sk.pos = gm.player.position / 16.0 - sk.world_off      # il caricamento ragiona in coordinate del mondo 3D
	sk._stream(true)
	print("LUCI stream ms=", Time.get_ticks_msec() - t0)
	sk.pos = qui
	for i in 20:
		await get_tree().process_frame
	print("LUCI pronta ms=", Time.get_ticks_msec() - t0)
	_pronta = true
	($Quota/Camera as Camera3D).make_current()
	regia.play("entrata")


func _process(dt: float) -> void:
	if gm == null or is_queued_for_deletion():
		return
	var sk: W3DSkin = gm.skin
	sk.curve = 0.0
	sk.fade_a = VISTA
	gm.state = "fade"
	($Quota/Camera as Camera3D).make_current()
	if _pronta:
		_t += dt
		if _t > 1.5 and CutSalta.chiesto():
			_chiudi()


## chiamata dalle tracce della regia
func suono(nome: String) -> void:
	if gm != null:
		gm.snd(nome)
	else:
		load("res://scripts/suono_prova.gd").suona(self, nome, ($Regia as AnimationPlayer).current_animation_position)


func _chiudi() -> void:
	if gm == null or is_queued_for_deletion():
		return
	var sk: W3DSkin = gm.skin
	gm.day_t = _prima["ora"]
	gm.set_weather(_prima["meteo"])
	gm.weather_t = _prima["meteo_t"]
	sk.curve = _prima["curve"]
	sk.cam.make_current()
	gm.hud.visible = _prima["hud"]
	gm.sfx_node.tieni(false)      # la musica del mondo riparte a scena finita
	gm.state = "play"
	queue_free()
	if fine.is_valid():
		fine.call()
