class_name RampinoCine
extends Node3D
## IL SALVATAGGIO COL RAMPINO, durante l'assalto al fienile (STORIA.md: nell'Atto III si rigioca identica dall'altra
## parte). La regia sta in scenes/rampino/cutscene.tscn: figure, camera, corda e dissolvenze sono nodi e tracce
## dell'AnimationPlayer "Regia", da spostare in Godot (F6 la fa vedere da sola). Qui c'e' solo l'aggancio al gioco.

const SCENA := "res://scenes/rampino/cutscene.tscn"
const FLAG := "rampino_visto"
const QUANDO := 0.7         # a che punto dell'assalto: terza ondata, prima del capobranco
const VICINO := 28.0        # celle dal fienile: la scena parte solo se si e' li' a difenderlo

var gm                      # Main (nullo nell'editor)
var _prima := {}
var _t := 0.0


## chiamata a ogni fotogramma dell'assalto
static func forse(m) -> void:
	if Story.flags(m).has(FLAG) or m.state != "play" or m.area != "world" or not m.loading_enabled() or not (m.skin is W3DSkin):
		return
	if BarnMission.elapsed(m) < BarnMission.duration(m) * QUANDO or (m.player.position / 16.0).distance_to(m.barn_pos) > VICINO:
		return
	Story.flags(m)[FLAG] = true
	play(m)


static func play(m) -> RampinoCine:
	var sk: W3DSkin = m.skin
	var c: RampinoCine = (load(SCENA) as PackedScene).instantiate()
	c.gm = m
	var at: Vector2 = m.barn_pos
	c.position = Vector3(at.x, sk.elev_at(at.x, at.y), at.y)
	for mg in sk.megas:
		if str(mg[0]) == "barn":
			c.rotation.y = float(mg[2]) - float(c.get_meta("yaw"))
	c._prima = {"curve": sk.curve, "hud": m.hud.visible}
	m.state = "fade"
	m.hud.visible = false
	sk.curve = 0.0
	sk.vp.add_child(c)
	return c


func _ready() -> void:
	# l'eroe della scena e' quello della classe scelta
	if gm != null:
		var scena := "res://scenes/personaggi/%s.tscn" % str(Disegni.CLASSI.get(str(gm.player.cls), "eroe"))
		if ResourceLoader.exists(scena):
			$Eroe/Corpo.free()
			var corpo: Node = (load(scena) as PackedScene).instantiate()
			corpo.name = "Corpo"
			$Eroe.add_child(corpo)
	# l'orda resta in ombra: l'occhio va su chi viene salvato
	var velo := StandardMaterial3D.new()
	velo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	velo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	velo.albedo_color = Color(0.02, 0.03, 0.07, 0.5)
	for g: GeometryInstance3D in $Orda.find_children("*", "GeometryInstance3D", true, false):
		g.material_overlay = velo
	for n in $Orda.get_children():
		var mosse := n.get_node_or_null("Mosse") as AnimationPlayer
		if mosse != null:
			mosse.play("cammina")
	process_priority = 1000      # dopo il motore del mondo, che riaccenderebbe eroe e nemici
	var regia: AnimationPlayer = $Regia
	regia.animation_finished.connect(func(_n): _chiudi())
	($Camera as Camera3D).make_current()
	regia.play("salvataggio")
	_process(0.0)


func _process(dt: float) -> void:
	_corda()
	if gm == null or is_queued_for_deletion():      # chiusa in questo stesso fotogramma: non si tocca piu' lo stato
		return
	gm.state = "fade"
	gm.skin.curve = 0.0
	($Camera as Camera3D).make_current()
	_attori(false)
	_t += dt
	if _t > 1.5 and (Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("ui_accept")):
		_chiudi()


## la corda va dalla mano della figura (Capo) alla Punta, che la regia sposta
func _corda() -> void:
	var a: Vector3 = ($Capo as Node3D).position
	var b: Vector3 = ($Punta as Node3D).position
	var y := b - a
	if y.length() < 0.01:
		y = Vector3.UP * 0.01
	var x := y.normalized().cross(Vector3.FORWARD).normalized()
	($Corda as Node3D).transform = Transform3D(Basis(x, y, x.cross(y.normalized())), (a + b) * 0.5)


## personaggi e nemici veri non si vedono durante la scena
func _attori(si: bool) -> void:
	for id in gm.skin.dyn:
		var n: Variant = gm.skin.dyn[id].get("node")
		if is_instance_valid(n):
			(n as Node3D).visible = si


## chiamata dalle tracce della regia
func suono(nome: String) -> void:
	if gm != null:
		gm.snd(nome)


func _chiudi() -> void:
	if gm == null or is_queued_for_deletion():
		return
	var sk: W3DSkin = gm.skin
	_attori(true)
	# ci si ritrova di lato al fienile, fuori dalla mischia e con un po' di vita ripresa
	var fuori: Vector3 = transform * Vector3(-10.0, 0.0, 3.0)
	var cella: Vector2i = gm.free_near(Vector2i(floori(fuori.x), floori(fuori.z)))
	gm.player.position = gm.cell_pos(cella)
	gm.player.inv = 3.0
	gm.player.hp = maxf(gm.player.hp, gm.player.max_hp * 0.6)
	sk.curve = _prima["curve"]
	sk.cam.make_current()
	gm.hud.visible = _prima["hud"]
	gm.fade.color.a = 1.0
	gm.state = "play"
	gm.create_tween().tween_property(gm.fade, "color:a", 0.0, 0.6)
	queue_free()
