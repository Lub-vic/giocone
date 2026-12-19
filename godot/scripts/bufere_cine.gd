class_name BufereCine
extends Node3D
## L'ENTRATA DELLE TRE BUFERE in una via di Vespra (Atto II, prima del cimitero), dentro il mondo vero. La regia sta in
## scenes/bufere/cutscene.tscn: figure, camera, lame ed effetti sono nodi e tracce dell'AnimationPlayer "Regia", da
## spostare in Godot (F6 la fa vedere da sola). Qui ci sono solo l'aggancio al gioco, la pioggia e il tremolio dei
## fulmini.

const SCENA := "res://scenes/bufere/cutscene.tscn"
const FLAG := "bufere_viste"
const ORIGINE := Vector2(-32.0, -3.6)      # il punto della via principale (coordinate del mondo 3D)
const GIRO := -PI / 2.0 + 0.18      # il fondo della scena guarda lungo la via, verso est
const VICINO := 45.0        # celle: parte quando si gira per quella parte del villaggio
const ATTESA_MS := 9000       # millisecondi di cielo che si chiude prima che le tre entrino
static var _attesa_da := 0
static var _lampo_t := 0

var gm                       # Main (nullo con F6)
var _t := 0.0
var _prima := {}
var _ombre := []            # [materiale, e' un discepolo]


## chiamata a ogni fotogramma della campagna; vero se la scena e' partita
static func forse(m, tappa: String) -> bool:
	if tappa != "a2_cimitero" or Story.flags(m).has(FLAG) or m.state != "play" or m.area != "world" or not m.loading_enabled() or not (m.skin is W3DSkin):
		return false
	if (m.player.position / 16.0).distance_to(ORIGINE + (m.skin as W3DSkin).world_off) > VICINO:
		return false
	# la scena non arriva a freddo: dopo le parole dell'Anziano il cielo si chiude, lampi e tuoni si fanno piu' vicini,
	# e solo allora si vedono le tre
	var ora := Time.get_ticks_msec()
	var sk: W3DSkin = m.skin
	if _attesa_da == 0:
		_attesa_da = ora
		_lampo_t = ora + 1500
		m.weather = "storm"
		m.weather_forced = true
		m.weather_t = 600.0
	if ora >= _lampo_t and sk.weather3d != null:
		sk.weather3d.strike()
		_lampo_t = ora + int(2200 - mini(ora - _attesa_da, 6000) * 0.25)
	if ora - _attesa_da < ATTESA_MS:
		return false
	_attesa_da = 0
	Story.flags(m)[FLAG] = true
	play(m)
	return true


static func play(m) -> BufereCine:
	var sk: W3DSkin = m.skin
	var c: BufereCine = (load(SCENA) as PackedScene).instantiate()
	c.gm = m
	# in gioco la via, il cielo e la luna sono quelli veri
	for nome: String in ["Anteprima", "Cielo", "Luna"]:
		c.get_node(nome).free()
	var at: Vector2 = ORIGINE + sk.world_off
	c.position = Vector3(at.x, sk.elev_at(at.x, at.y), at.y)
	c.rotation.y = GIRO
	c._prima = {"curve": sk.curve, "hud": m.hud.visible, "pos": m.player.position}
	m.player.position = at * 16.0      # il mondo si carica e si illumina attorno a chi gioca
	m.state = "fade"
	m.hud.visible = false
	sk.curve = 0.0
	sk.vp.add_child(c)
	return c


func _enter_tree() -> void:
	if gm == null:
		VistaMondo.prova = true      # con F6 la via si vede anche fuori dall'editor


func _ready() -> void:
	if has_node("Schermo/Grido"):      # il grido delle tre, col carattere del gioco
		($Schermo/Grido as Label).add_theme_font_override("font", Game.font())
	# le figure seguono solo la regia, non le loro mosse di riposo
	for ap: AnimationPlayer in find_children("Mosse", "AnimationPlayer", true, false):
		ap.autoplay = ""
		ap.stop()
		ap.active = false
	var regia: AnimationPlayer = $Regia
	regia.animation_finished.connect(func(_n): _chiudi())
	($Camera as Camera3D).make_current()
	if gm == null:
		for i in 10:      # i blocchi subito tutti, non pochi per volta
			($Anteprima as VistaMondo)._aggiorna_blocchi()
	else:
		process_priority = 1000      # dopo il motore del mondo, che riaccenderebbe eroe e nemici
	_chiaroscuro()
	if gm != null:
		# schermo nero finche' il mondo attorno non ha finito di caricarsi: uno scatto lento non deve mangiare l'inizio
		($Schermo/NeroSchermo as Control).modulate.a = 1.0
		for i in 8:
			await get_tree().process_frame
	regia.play("entrata")


func _process(dt: float) -> void:
	_t += dt
	_luce_figure()
	for g: Node3D in $Pioggia_gocce.get_children():
		g.position.y -= dt * 17.0
		if g.position.y < 0.0:
			g.position.y += 5.0
	for b: MeshInstance3D in $Foschia.get_children():
		(b.material_override as ShaderMaterial).set_shader_parameter("tempo", _t)
	# i fulmini hanno due disegni, che si alternano
	var primo := int(_t * 14.0) % 2 == 0
	for nome: String in ["Fulmine", "Scariche"]:
		(get_node(nome + "/A") as Node3D).visible = primo
		(get_node(nome + "/B") as Node3D).visible = not primo
	if gm == null or is_queued_for_deletion():
		return
	gm.state = "fade"
	gm.skin.curve = 0.0
	($Camera as Camera3D).make_current()
	_attori(false)
	if _t > 1.5 and (Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("ui_accept")):
		_chiudi()


## le figure della scena hanno materiali loro, con le ombre da cinema (gli altri personaggi non cambiano)
func _chiaroscuro() -> void:
	var fili := {"Tuono": Color(0.25, 0.75, 0.2), "Pioggia": Color(0.25, 0.4, 0.85), "Lampo": Color(0.2, 0.7, 0.9),
		"Rissa": Color(0.3, 0.26, 0.42), "Lame": Color(0.5, 0.6, 0.8)}
	for nome: String in fili:
		for mi: MeshInstance3D in get_node(nome).find_children("*", "MeshInstance3D", true, false):
			var m := mi.material_override as ShaderMaterial
			if m == null:
				continue
			m = m.duplicate()
			mi.material_override = m
			m.set_shader_parameter("filo", fili[nome])
			_ombre.append(m)
	_luce_figure()


## la luce segue la camera: sempre di lato, e dal basso quando e' un primo piano
func _luce_figure() -> void:
	var cam: Camera3D = $Camera
	var vicino := 99.0
	for nome: String in ["Tuono", "Pioggia", "Lampo"]:
		var f: Node3D = get_node(nome)
		if f.visible:
			vicino = minf(vicino, cam.global_position.distance_to(f.global_position + Vector3(0, 1.2, 0)))
	var primo_piano := vicino < 1.8
	var lato := cam.global_basis.x
	var avanti := cam.global_basis.z
	var chiave := lato * 0.8 + avanti * 0.65 + Vector3.UP * (-0.15 if primo_piano else 0.5)
	for m: ShaderMaterial in _ombre:
		m.set_shader_parameter("chiave", chiave)
		m.set_shader_parameter("dramma", (0.95 if primo_piano else 0.9) * (1.0 if gm == null else 0.8))


## chiamata dalle tracce della regia
func suono(nome: String) -> void:
	if gm == null:
		load("res://scripts/suono_prova.gd").suona(self, nome, ($Regia as AnimationPlayer).current_animation_position)
		return
	if nome == "uemando":      # il grido: il file audio/sfx/uemando.* se c'e', altrimenti il ruggito
		gm.snd2(nome, "roar")
	else:
		gm.snd(nome)


## personaggi e nemici veri non si vedono durante la scena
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
