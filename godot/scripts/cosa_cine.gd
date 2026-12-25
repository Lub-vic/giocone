extends Node3D
## LA COSA SI MOSTRA: Kilgore entra nella tana fra le radici, il fango ribolle, ne escono le braccia e tornano giu', la testa
## sfonda le radici e grida nel lampo rosa del cielo. Non si vede mai tutta: poi comincia lo scontro.
## La regia sta in scenes/cosa/cutscene.tscn (AnimationPlayer "Regia", animazione "entrata"): si modifica in Godot,
## F6 la fa vedere da sola. Qui c'e' solo l'aggancio al gioco. La scena ha la sua tana, le sue luci e il suo cielo:
## in gioco viene messa lontano dall'arena (QUOTA) e prende il posto dell'ambiente dell'arena finche' dura.

const SCENA := "res://scenes/cosa/cutscene.tscn"
const FLAG := "cosa_vista"
const QUOTA := -400.0

var gm                                 # Main (nullo con F6)
var fine := Callable()
var _prima := {}
var _t := 0.0
var _chiusa := false


## null se qui non si puo' mostrare: il chiamante va avanti da solo
static func play(m, done: Callable) -> Node3D:
	if not (m.skin is W3DSkin):
		return null
	var sk: W3DSkin = m.skin
	var c: Node3D = (load(SCENA) as PackedScene).instantiate()
	c.gm = m
	c.fine = done
	c.position = Vector3(0, QUOTA, 0)
	var we: WorldEnvironment = null
	for n in sk.vp.get_children():
		if n is WorldEnvironment:
			we = n
			break
	c._prima = {"hud": m.hud.visible, "we": we, "env": we.environment if we != null else null, "sole": sk.sun.visible}
	var mio := c.get_node_or_null("Cielo") as WorldEnvironment
	if mio != null and we != null:
		we.environment = mio.environment      # un solo ambiente per mondo: si presta quello della scena
		mio.free()
	Story.flags(m)[FLAG] = true
	m.state = "fade"
	m.hud.visible = false
	sk.vp.add_child(c)
	return c


func _ready() -> void:
	var regia: AnimationPlayer = $Regia
	($Rig/Camera as Camera3D).make_current()
	if gm == null:
		regia.play("entrata")
		return
	regia.animation_finished.connect(func(_n): _chiudi())
	($Schermo/NeroSchermo as CanvasItem).modulate.a = 1.0
	await CutSalta.calma(self)
	if not is_inside_tree() or _chiusa:
		return
	regia.play("entrata")


func _process(dt: float) -> void:
	if gm == null or _chiusa:
		return
	_t += dt
	var sk: W3DSkin = gm.skin
	sk.sun.visible = false      # la luna e' quella della scena
	gm.state = "fade"
	($Rig/Camera as Camera3D).make_current()
	if _t > 1.0 and CutSalta.chiesto():
		_chiudi()


## chiamata dalle tracce della regia
func suono(nome: String) -> void:
	if gm != null:
		gm.snd(nome)


func scossa(forza: float) -> void:
	if gm != null:
		gm.shake(forza)


func _chiudi() -> void:
	if gm == null or _chiusa:
		return
	_chiusa = true
	var sk: W3DSkin = gm.skin
	var we = _prima["we"]
	if we != null and is_instance_valid(we):
		(we as WorldEnvironment).environment = _prima["env"]
	sk.sun.visible = _prima["sole"]
	sk.cam.make_current()
	gm.hud.visible = _prima["hud"]
	gm.state = "play"
	queue_free()
	if fine.is_valid():
		fine.call()
