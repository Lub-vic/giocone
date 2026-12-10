class_name LoggiaCine
extends Node3D
## IL TELEVISORE E LA STANZA ROSSA (Atto II, nella palude): un televisore a tubo che respira, solo, lontano da tutto; poi
## lo schermo diventa bianco e si e' nella Loggia Nera (tende rosse, pavimento a zigzag, l'omino che balla). Il giocatore
## non fa nulla: guarda. La regia sta in scenes/loggia/cutscene.tscn (nodi e tracce dell'AnimationPlayer "Regia", da
## spostare in Godot; F6 la fa vedere da sola). Qui ci sono solo l'aggancio al gioco e il tremolio dello schermo.

const SCENA := "res://scenes/loggia/cutscene.tscn"
const FLAG := "loggia_vista"
const TAPPA := "a2_palude"
const DISTANZA := 14.0      # celle: a quanto dal giocatore sta il televisore, nella direzione in cui guarda
const SALTO := 17.0

var gm                       # Main (nullo con F6)
var _t := 0.0
var _prima := {}


## chiamata a ogni fotogramma della campagna: nella palude, dopo la prima esplorazione, il televisore e' li' davanti
static func forse(m, tappa: String) -> bool:
	if tappa != TAPPA or Story.flags(m).has(FLAG) or m.state != "play" or m.area != "world" or not m.loading_enabled() or not (m.skin is W3DSkin):
		return false
	var pc := Vector2i((m.player.position / 16.0).floor())
	if m.biome_at(pc.x, pc.y) != 3 or Campaign.explored(m, 3, 2).x < 1:
		return false
	Story.flags(m)[FLAG] = true
	play(m)
	return true


static func play(m) -> LoggiaCine:
	var sk: W3DSkin = m.skin
	var c: LoggiaCine = (load(SCENA) as PackedScene).instantiate()
	c.gm = m
	for nome: String in ["Cielo", "Luna", "Suolo"]:      # in gioco il cielo, la luna e il terreno sono quelli veri
		c.get_node(nome).free()
	var da: Vector2 = m.player.position / 16.0
	var verso := Vector2.from_angle(0.45)
	var at: Vector2 = da + verso * DISTANZA + sk.world_off
	c.position = Vector3(at.x, sk.elev_at(at.x, at.y), at.y)
	c.rotation.y = atan2(-verso.x, -verso.y)      # lo schermo guarda chi gioca
	c._prima = {"curve": sk.curve, "hud": m.hud.visible, "pos": m.player.position}
	m.player.position = (da + verso * (DISTANZA * 0.5)) * 16.0      # il mondo si carica attorno alla scena
	m.state = "fade"
	m.hud.visible = false
	sk.curve = 0.0
	sk.vp.add_child(c)
	return c


func _enter_tree() -> void:
	if gm == null:
		VistaMondo.prova = true


func _ready() -> void:
	# le figure seguono solo la regia, non le loro mosse di riposo (a scatti)
	for ap: AnimationPlayer in find_children("Mosse", "AnimationPlayer", true, false):
		ap.autoplay = ""
		ap.stop()
		ap.active = false
	_chiaroscuro()
	var regia: AnimationPlayer = $Regia
	regia.animation_finished.connect(func(_n): _chiudi())
	($Camera as Camera3D).make_current()
	if gm != null:
		process_priority = 1000
		($Schermo/NeroSchermo as Control).modulate.a = 1.0
		for i in 8:      # nero finche' il mondo attorno non e' pronto
			await get_tree().process_frame
	regia.play("entrata")


func _process(dt: float) -> void:
	_t += dt
	var sm := get_node("Televisore/Respiro/Schermo") as MeshInstance3D
	if sm != null and sm.material_override is ShaderMaterial:
		(sm.material_override as ShaderMaterial).set_shader_parameter("tempo", _t)
	if gm == null or is_queued_for_deletion():
		return
	gm.state = "fade"
	gm.skin.curve = 0.0
	($Camera as Camera3D).make_current()
	_attori(false)
	if _t > 2.0 and (Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("ui_accept")):
		_chiudi()


## chiamata dalle tracce della regia
func suono(nome: String) -> void:
	if gm != null:
		gm.snd(nome)


func _attori(si: bool) -> void:
	for id in gm.skin.dyn:
		var n: Variant = gm.skin.dyn[id].get("node")
		if is_instance_valid(n):
			(n as Node3D).visible = si


func _chiudi() -> void:
	if gm == null or is_queued_for_deletion():
		return
	var sk: W3DSkin = gm.skin
	_attori(true)
	gm.player.position = _prima["pos"]
	sk.curve = _prima["curve"]
	sk.cam.make_current()
	gm.hud.visible = _prima["hud"]
	gm.fade.color.a = 1.0
	gm.state = "play"
	gm.create_tween().tween_property(gm.fade, "color:a", 0.0, 0.6)
	queue_free()


## le figure della stanza hanno ombre da cinema: controluce rosso e luce dura da un lato
func _chiaroscuro() -> void:
	var fili := {"Kilgore": Color(1.0, 0.25, 0.18), "Omino": Color(1.0, 0.3, 0.2), "Venere": Color(1.0, 0.2, 0.15)}
	var chiaro := {"Kilgore": 0.8, "Omino": 0.7, "Venere": 0.4}      # quanto sono illuminate: la statua quasi al buio
	for nome: String in fili:
		var n := get_node_or_null("Stanza/" + nome)
		if n == null:
			continue
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var m := mi.material_override as ShaderMaterial
			if m == null:
				continue
			m = m.duplicate()
			mi.material_override = m
			m.set_shader_parameter("filo", fili[nome])
			m.set_shader_parameter("chiave", Vector3(0.8, 0.5, 0.65))
			m.set_shader_parameter("dramma", 0.9)
			m.set_shader_parameter("luce_k", chiaro[nome])
