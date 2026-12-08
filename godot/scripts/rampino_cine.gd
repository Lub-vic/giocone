@tool
class_name RampinoCine
extends Node3D
## IL SALVATAGGIO COL RAMPINO, durante l'assalto al fienile (STORIA.md: nell'Atto III si rigioca identica dall'altra
## parte). La regia sta in scenes/rampino/cutscene.tscn: figure, camera, corda e dissolvenze sono nodi e tracce
## dell'AnimationPlayer "Regia", da spostare in Godot (F6 la fa vedere da sola). Qui c'e' solo l'aggancio al gioco.

const SCENA := "res://scenes/rampino/cutscene.tscn"
const FLAG := "rampino_visto"
const TRATTI := 14           # pezzi della corda
const QUANDO := 0.7         # a che punto dell'assalto: terza ondata, prima del capobranco
const VICINO := 28.0        # celle dal fienile: la scena parte solo se si e' li' a difenderlo

## quanto e' arrivato il rampino: 0 in mano alla figura, 1 agganciato a Kilgore (traccia della regia)
@export_range(0.0, 1.0) var lancio := 0.0
## 0: l'uncino punta al nodo "Mira" (davanti alla camera); 1: e' sul busto di Kilgore
@export_range(0.0, 1.0) var aggancio := 0.0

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
	if Engine.is_editor_hint():
		return             # nell'editor si aggiorna solo la corda
	if gm != null:
		$Anteprima.free()      # fienile e terra finti servono solo nell'editor
	# l'eroe della scena e' quello della classe scelta
	if gm != null:
		var scena := "res://scenes/personaggi/%s.tscn" % str(Disegni.CLASSI.get(str(gm.player.cls), "eroe"))
		if ResourceLoader.exists(scena):
			$Eroe/Corpo.free()
			var corpo: Node = (load(scena) as PackedScene).instantiate()
			corpo.name = "Corpo"
			$Eroe.add_child(corpo)
	# i nemici hanno la luce del mondo, come in gioco, e continuano ad allungare le mani
	for gruppo: Node in [$Orda, $Sopra, $Mani, $Figura]:
		if gm != null:
			gm.skin._disegno_luce(gruppo)
	for gruppo: Node in [$Orda, $Sopra, $Mani]:
		for n in gruppo.get_children():
			var mosse := n.get_node_or_null("Mosse") as AnimationPlayer
			if mosse != null:
				mosse.speed_scale = 0.6
				mosse.play("attacco")
				mosse.animation_finished.connect(func(_n): mosse.play("attacco"))
	process_priority = 1000      # dopo il motore del mondo, che riaccenderebbe eroe e nemici
	var regia: AnimationPlayer = $Regia
	regia.animation_finished.connect(func(_n): _chiudi())
	($Camera as Camera3D).make_current()
	regia.play("salvataggio")
	_process(0.0)


func _process(dt: float) -> void:
	_corda()
	if Engine.is_editor_hint() or gm == null or is_queued_for_deletion():      # chiusa in questo stesso fotogramma: non si tocca piu' lo stato
		return
	gm.state = "fade"
	gm.skin.curve = 0.0
	($Camera as Camera3D).make_current()
	_attori(false)
	_t += dt
	if _t > 1.5 and (Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("ui_accept")):
		_chiudi()


## il busto di Kilgore, dovunque sia e comunque sia girato: il centro del suo pezzo piu' grosso (la veste, non l'arma)
func _busto() -> Vector3:
	var eroe: Node3D = $Eroe
	var meglio := Vector3(0.0, 1.0, 0.0)
	var grande := 0.0
	for mi: MeshInstance3D in eroe.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var n: Node3D = mi
		while n != eroe:
			t = n.transform * t
			n = n.get_parent()
		var box: AABB = t * mi.get_aabb()
		if box.get_volume() > grande:
			grande = box.get_volume()
			meglio = box.get_center()
	return eroe.transform * meglio


## la corda parte dalla mano della figura (Capo), fa pancia e finisce con l'uncino
func _corda() -> void:
	var da: Vector3 = ($Capo as Node3D).position
	var meta: Vector3 = ($Mira as Node3D).position.lerp(_busto(), aggancio)
	var a := da.lerp(meta, lancio)
	($Punta as Node3D).position = a
	var corda: Node3D = $Corda
	while corda.get_child_count() < TRATTI:
		var c := CylinderMesh.new()
		c.top_radius = 0.022
		c.bottom_radius = 0.022
		c.height = 1.0
		c.radial_segments = 6
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(0.62, 0.5, 0.32)
		mt.emission_enabled = true
		mt.emission = Color(0.03, 0.025, 0.016)
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.material_override = mt
		corda.add_child(mi)      # senza proprietario: non finisce nel file della scena
	var pancia := 0.35 * (1.0 - aggancio)      # agganciata, si tende
	var prima := da
	for i in TRATTI:
		var k := float(i + 1) / TRATTI
		var p := da.lerp(a, k) + Vector3(0.0, -sin(k * PI) * pancia, 0.0)
		(corda.get_child(i) as Node3D).transform = _lungo(prima, p)
		prima = p
	var u: Node3D = $Uncino
	var verso := (a - da).normalized() if a.distance_to(da) > 0.01 else Vector3.DOWN
	var lato := verso.cross(Vector3.FORWARD).normalized()
	u.transform = Transform3D(Basis(lato, verso, lato.cross(verso)), a)


## un cilindro alto 1 steso da un punto all'altro
func _lungo(a: Vector3, b: Vector3) -> Transform3D:
	var y := b - a
	if y.length() < 0.001:
		y = Vector3.UP * 0.001
	var x := y.normalized().cross(Vector3.FORWARD).normalized()
	return Transform3D(Basis(x, y, x.cross(y.normalized())), (a + b) * 0.5)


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
