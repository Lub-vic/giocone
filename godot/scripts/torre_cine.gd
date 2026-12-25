class_name TorreCine
extends Node3D
## L'ARRIVO AL CAMPANILE ALTO (Atto II, prima della scalata), dentro il mondo vero: la regia sta in
## scenes/torre/arrivo.tscn (camera, lampo e nero sono tracce dell'AnimationPlayer "Regia", da ritoccare in Godot).
## Qui c'e' solo l'aggancio al gioco: dopo l'ultima inquadratura parte la scalata.

const SCENA := "res://scenes/torre/arrivo.tscn"
const FLAG := "torre_vista"

var gm                       # Main (nullo con F6)
var dopo: Callable
var _prima := {}
var _spente := {}


## ogni volta che si arriva alla torre c'e' la scena (si salta con invio o esc), poi parte la scalata; vero se e' partita
static func forse(m, dopo_: Callable) -> bool:
	if not (m.skin is W3DSkin):
		return false
	play(m, dopo_)
	return true


static func play(m, dopo_: Callable) -> TorreCine:
	var sk: W3DSkin = m.skin
	var c: TorreCine = (load(SCENA) as PackedScene).instantiate()
	c.gm = m
	c.dopo = dopo_
	# in gioco la torre, il cielo e la luna sono quelli veri
	for nome: String in ["Anteprima", "AnteprimaTorre", "Cielo", "Luna"]:
		if c.has_node(nome):
			c.get_node(nome).free()
	var at: Vector2 = m.torre_centro()      # le scene messe nel mondo usano le coordinate di cella (come bufere_cine)
	c.position = Vector3(at.x, sk.elev_at(at.x, at.y), at.y)
	c._prima = {"curve": sk.curve, "hud": m.hud.visible, "pos": m.player.position}
	m.player.position = m.torre_centro() * 16.0
	m.state = "fade"
	m.hud.visible = false
	sk.curve = 0.0
	W3DWeather.gira(m)      # ora e meteo della scena, uguali per tutti
	sk.vp.add_child(c)
	return c


func _enter_tree() -> void:
	if gm == null:
		VistaMondo.prova = true      # con F6 il mondo si vede anche fuori dall'editor


func _ready() -> void:
	var regia: AnimationPlayer = $Regia
	regia.animation_finished.connect(func(_n): _chiudi())
	($Camera as Camera3D).make_current()
	if gm != null:
		process_priority = 1000      # dopo il motore del mondo, che riaccenderebbe eroe e nemici
		($Schermo/NeroSchermo as Control).modulate.a = 1.0
		gm.skin._mp("torre_nube", Vector4(gm.torre_centro().x, gm.torre_centro().y, position.y + 25.0, position.y + 36.0))
		gm.skin._mp("hero_see", 0.0)      # l eroe e dentro la torre: senza, lo shader apre un buco nella porta per mostrarlo
		gm.skin.attori_fermi = true
		await CutSalta.calma(self)
		if not is_inside_tree() or is_queued_for_deletion():
			return
	regia.play("arrivo")


func _process(_dt: float) -> void:
	if gm == null or is_queued_for_deletion():
		return
	gm.state = "fade"
	gm.skin.curve = 0.0
	($Camera as Camera3D).make_current()
	_attori(false)
	for p: CPUParticles3D in gm.skin.vp.find_children("*", "CPUParticles3D", true, false):      # fiocchi e cenere davanti alla camera
		if p.visible:
			p.visible = false
			_spente[p] = true
	if CutSalta.chiesto():
		_chiudi()


## chiamata dalle tracce della regia
func suono(nome: String) -> void:
	if gm == null:
		load("res://scripts/suono_prova.gd").suona(self, nome, ($Regia as AnimationPlayer).current_animation_position)
		return
	gm.snd(nome)


func _attori(si: bool) -> void:
	for id in gm.skin.dyn:
		var n: Variant = gm.skin.dyn[id].get("node")
		if is_instance_valid(n):
			(n as Node3D).visible = si


func _chiudi() -> void:
	if gm == null or is_queued_for_deletion():
		return
	gm.skin.attori_fermi = false
	var sk: W3DSkin = gm.skin
	sk._mp("torre_nube", Vector4.ZERO)
	sk._mp("hero_see", 1.0)
	_attori(true)
	for p: Variant in _spente:
		if is_instance_valid(p):
			(p as CPUParticles3D).visible = true
	gm.player.position = _prima["pos"]
	W3DWeather.gira_fine(gm)
	sk.curve = _prima["curve"]
	sk.cam.make_current()
	gm.hud.visible = _prima["hud"]
	gm.fade.color.a = 1.0
	gm.state = "play"
	gm.create_tween().tween_property(gm.fade, "color:a", 0.0, 0.6)
	var d := dopo
	queue_free()
	if d.is_valid():
		d.call()
