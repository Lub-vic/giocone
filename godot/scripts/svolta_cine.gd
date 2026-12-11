@tool
class_name SvoltaCine
extends Node3D
## LA SVOLTA DELL'ATTO II (STORIA.md): Kilgore rialza i caduti per rimediare, Kurt chiede se allora si puo' non
## morire, Kilgore risponde distratto e se ne va col Carro. La regia sta in scenes/svolta/cutscene.tscn: figure, camera,
## carro, luci e parole sono nodi e tracce dell'AnimationPlayer "Regia", da spostare in Godot (F6 la fa vedere da sola).
## Qui ci sono l'aggancio al gioco e quello che Kurt dice in paese, prima e dopo.

const SCENA := "res://scenes/svolta/cutscene.tscn"
const FLAG := "svolta_vista"
const MET := "kurt_incontrato"
const VICINO := 45.0        # celle dalla scena: parte quando, chiusa la fuga, si e' in paese
const SALUTO := 3.0         # celle: la prima volta che gli si passa accanto e' Kurt ad attaccare discorso
const LINEE := [
	"PREPARO SCIROPPI PER LA TOSSE DI CENERE. NON GUARISCONO NESSUNO: FANNO SOLO ASPETTARE MEGLIO.",
	"MIA MADRE, MIO FRATELLO, IL FORNAIO. LI HO CURATI TUTTI. DOVE HO SBAGLIATO?",
]
const DOPO := "CON LE PAROLE GIUSTE. COSI' HAI DETTO."

var gm                       # Main (nullo con F6 e nell'editor)
var _t := 0.0
var _prima := {}


# ------------------------------------------------------------------ Kurt in paese
static func parla(m) -> void:
	if Story.flags(m).has(FLAG):
		StoryBeats.speak(m, "KURT, LO SPEZIALE", DOPO)
		return
	var detto := int(Story.flags(m).get(MET, 0))
	Story.flags(m)[MET] = detto + 1
	StoryBeats.speak(m, "KURT, LO SPEZIALE", LINEE[detto % LINEE.size()])


## nessuno deve arrivare alla svolta senza averlo mai visto: la prima volta parla lui
static func incontra(m) -> void:
	if m.state != "play" or m.area != "world" or not m.loading_enabled() or Story.flags(m).has(MET) or Story.flags(m).has(FLAG):
		return
	if Story.urgent(m) or Campaign.sheltering(m) or not Story.village_free(m):
		return
	for p in m.props:
		if p.kind == "npc" and p.npc_id == "kurt" and p.visible and p.position.distance_to(m.player.position) < SALUTO * 16.0:
			for e in m.enemies:
				if is_instance_valid(e) and e.awake and e.position.distance_to(m.player.position) < 12.0 * 16.0:
					return
			parla(m)
			return


# ------------------------------------------------------------------ la scena
## chiamata a ogni fotogramma della campagna; vero se la scena e' partita
static func forse(m, tappa: String) -> bool:
	if tappa != "a3_anziano" or Story.flags(m).has(FLAG) or m.state != "play" or m.area != "world" or not m.loading_enabled() or not (m.skin is W3DSkin):
		return false
	if (m.player.position / 16.0).distance_to(BufereCine.ORIGINE + (m.skin as W3DSkin).world_off) > VICINO:
		return false
	Story.flags(m)[FLAG] = true
	m.save_game()
	play(m)
	return true


static func play(m) -> SvoltaCine:
	var sk: W3DSkin = m.skin
	var c: SvoltaCine = (load(SCENA) as PackedScene).instantiate()
	c.gm = m
	# in gioco la via, il cielo e la luna sono quelli veri
	for nome: String in ["Anteprima", "Cielo", "Luna"]:
		c.get_node(nome).free()
	var at: Vector2 = BufereCine.ORIGINE + sk.world_off
	c.position = Vector3(at.x, sk.elev_at(at.x, at.y), at.y)
	c.rotation.y = BufereCine.GIRO
	c._prima = {"curve": sk.curve, "hud": m.hud.visible, "pos": m.player.position}
	m.player.position = at * 16.0      # il mondo si carica e si illumina attorno a chi gioca
	m.state = "fade"
	m.hud.visible = false
	sk.curve = 0.0
	sk.vp.add_child(c)
	return c


func _enter_tree() -> void:
	if gm == null and not Engine.is_editor_hint():
		VistaMondo.prova = true      # con F6 la via si vede anche fuori dall'editor


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	($Schermo/Parole as Label).add_theme_font_override("font", Game.font())
	if gm != null:
		# Kilgore e' quello della classe scelta
		var scena := "res://scenes/personaggi/%s.tscn" % str(Disegni.CLASSI.get(str(gm.player.cls), "eroe"))
		if ResourceLoader.exists(scena):
			$Eroe/Corpo.free()
			var corpo: Node = (load(scena) as PackedScene).instantiate()
			corpo.name = "Corpo"
			$Eroe.add_child(corpo)
		for gruppo: Node in [$Eroe, $Kurt, $Caduti]:
			gm.skin._disegno_luce(gruppo)
		# il carro prende la luce del mondo
		var mat := gm.skin.mat_prop.duplicate() as ShaderMaterial
		mat.set_shader_parameter("ground_follow", 0.0)
		mat.set_shader_parameter("floor_min", 0.12)
		mat.set_shader_parameter("side_cut_exempt", 1.0)
		($Carro/Scocca as MeshInstance3D).material_override = mat
	# le figure seguono solo la regia, non le loro mosse di riposo
	for ap: AnimationPlayer in find_children("Mosse", "AnimationPlayer", true, false):
		ap.stop()
		ap.active = false
	# legge il libro a mani libere
	for arma: Node3D in $Eroe.find_children("Arma*", "Node3D", true, false):
		arma.visible = false
	var regia: AnimationPlayer = $Regia
	regia.animation_finished.connect(func(_n): _chiudi())
	($Camera as Camera3D).make_current()
	if gm == null:
		for i in 10:      # i blocchi subito tutti, non pochi per volta
			($Anteprima as VistaMondo)._aggiorna_blocchi()
	else:
		process_priority = 1000      # dopo il motore del mondo, che riaccenderebbe eroe e nemici
		# schermo nero finche' il mondo attorno non ha finito di caricarsi
		($Schermo/Nero as Control).modulate.a = 1.0
		for i in 8:
			await get_tree().process_frame
	regia.play("domanda")


func _process(dt: float) -> void:
	if Engine.is_editor_hint() or gm == null or is_queued_for_deletion():
		return
	_t += dt
	gm.state = "fade"
	gm.skin.curve = 0.0
	($Camera as Camera3D).make_current()
	_attori(false)
	if _t > 1.5 and (Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("ui_accept")):
		_chiudi()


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
	gm.player.position = _prima["pos"]
	sk.curve = _prima["curve"]
	sk.cam.make_current()
	gm.hud.visible = _prima["hud"]
	gm.fade.color.a = 1.0
	gm.state = "play"
	gm.create_tween().tween_property(gm.fade, "color:a", 0.0, 0.6)
	var tappa := Campaign.step(gm)
	if tappa.has("atto"):
		gm.say(str(tappa["atto"]))      # il titolo dell'atto nuovo, che la scena ha coperto
	queue_free()
