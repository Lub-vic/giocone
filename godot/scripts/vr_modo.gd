extends Node
## VR (Meta Quest 3 collegato al PC con Link / Air Link / Steam Link). Si accende dalle impostazioni (MODALITA VR):
## il gioco si rilancia con --xr-mode on, perche' OpenXR va acceso all'avvio del motore.
##
## Questo nodo nasce subito, insieme al gioco, cosi' titolo e menu sono gia' nel visore:
##  - un SubViewport per il visore (use_xr) con un mondo 3D suo;
##  - un pannello con tutta l'interfaccia 2D della finestra (titolo, menu, HUD, dialoghi);
##  - quando parte il mondo 3D di gioco (W3D), il suo viewport entra nello stesso mondo e diventa il diorama sul tavolo.
## v1: comandi col pad/tastiera; i filtri a schermo non sono nel visore.

const SCALA := 50.0          # 1 metro vero = 50 unita' del mondo: la bolla del mondo (raggio ~60) e' un diorama di ~1,2 m
const ALTEZZA_TAVOLO := 0.9  # metri da terra
const DISTANZA := 0.7        # metri davanti a chi guarda
const PAN_LARGO := 1.6       # larghezza del pannello, metri
## pannello senza diorama (titolo, menu): davanti agli occhi; col diorama: dietro al tavolo, inclinato
const PAN_SOLO := Vector3(0.0, 1.35, -0.95)
const PAN_DIORAMA := Vector3(0.0, 1.45, -1.35)
## colore "chiave": sul fondo della finestra non c'e' mai; il pannello lo rende trasparente
const CHIAVE := Color(1.0, 0.0, 1.0)

var w                        # il W3D di gioco, quando esiste
var xr_vp: SubViewport
var mondo: World3D
var origine: XROrigin3D
var xr_cam: XRCamera3D
var mano_sx: XRController3D
var mano_dx: XRController3D
var pannello: MeshInstance3D
var attivo := false
var prova_n := 0             # --vrchiave: salva la finestra su fondo chiave (prova senza visore)


static func _trova() -> Node:
	return (Engine.get_main_loop() as SceneTree).get_first_node_in_group("vr_modo")


## chiamato da W3D quando costruisce il suo viewport, prima di aggiungerlo all'albero
static func prepara(vp: SubViewport) -> void:
	var v = _trova()
	if v != null and v.attivo:
		v.condividi(vp)


## chiamato da W3D a fine costruzione
static func aggancia(skin) -> void:
	var v = _trova()
	if v != null:
		v.w = skin


func _ready() -> void:
	add_to_group("vr_modo")
	if OS.get_cmdline_user_args().has("--vrchiave"):
		RenderingServer.set_default_clear_color(CHIAVE)
		prova_n = 1
		return
	var xr := XRServer.find_interface("OpenXR")
	if xr == null:
		print("VR: interfaccia OpenXR assente (avvia con --xr-mode on)")
		return
	if not xr.is_initialized() and not xr.initialize():
		_non_disponibile()
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)   # il ritmo lo da' il visore
	Engine.max_fps = 0
	xr_vp = SubViewport.new()
	xr_vp.own_world_3d = true
	xr_vp.use_xr = true
	xr_vp.size = Vector2i(1920, 1080)
	xr_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(xr_vp)
	mondo = xr_vp.find_world_3d()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.012, 0.025)
	mondo.environment = env          # il mondo di gioco, quando arriva, mette il suo
	origine = XROrigin3D.new()
	origine.world_scale = SCALA
	xr_vp.add_child(origine)
	xr_cam = XRCamera3D.new()
	xr_cam.near = 0.6
	xr_cam.far = 400.0
	origine.add_child(xr_cam)
	xr_cam.current = true
	mano_sx = XRController3D.new()
	mano_sx.tracker = "left_hand"
	origine.add_child(mano_sx)
	mano_dx = XRController3D.new()
	mano_dx.tracker = "right_hand"
	origine.add_child(mano_dx)
	RenderingServer.set_default_clear_color(CHIAVE)
	_pannello()
	attivo = true
	print("VR: attivo, diorama in scala 1:", SCALA)


## il viewport del mondo di gioco entra nel mondo del visore e smette di disegnare per conto suo
func condividi(vp: SubViewport) -> void:
	vp.own_world_3d = false
	vp.world_3d = mondo
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _process(_dt: float) -> void:
	var gioco: bool = w != null and is_instance_valid(w)
	if gioco:
		# il gioco riaccende questi due a ogni cambio di stato: in VR restano spenti
		# (il mondo e' gia' nel visore, e il nitidore rovinerebbe il colore chiave)
		w.post_rect.visible = false
		var nitido = w.get("sharp_layer")
		if nitido != null:
			nitido.visible = false
	if prova_n > 0:
		_prova_chiave()
		return
	if not attivo:
		return
	if gioco and bool(w.get("active")):
		# l'origine sta sotto e dietro il diorama: il suolo sotto l'eroe finisce all'altezza del tavolo
		origine.global_position = Vector3(w.pos.x, w.elev_y - ALTEZZA_TAVOLO * SCALA, w.pos.y + DISTANZA * SCALA)
		pannello.position = PAN_DIORAMA * SCALA
		pannello.rotation_degrees.x = -12.0
	else:
		origine.global_position = Vector3.ZERO
		pannello.position = PAN_SOLO * SCALA
		pannello.rotation_degrees.x = 0.0
	origine.world_scale = SCALA


## Tutta l'interfaccia 2D (titolo, menu, HUD, dialoghi, mappa) e' disegnata nella finestra: la fotografo
## e la appendo a un pannello nel mondo del visore.
func _pannello() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
uniform sampler2D ui : source_color, filter_linear;
void fragment() {
	vec4 t = texture(ui, UV);
	// magenta anche scurito dalla vignetta del gioco: verde quasi nullo, rosso e blu uguali
	if (t.g < 0.07 && abs(t.r - t.b) < 0.1 && t.r > 0.25) { discard; }
	ALBEDO = t.rgb;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("ui", get_tree().root.get_texture())
	var quad := QuadMesh.new()
	quad.size = Vector2(PAN_LARGO, PAN_LARGO * 9.0 / 16.0) * SCALA
	quad.material = m
	pannello = MeshInstance3D.new()
	pannello.mesh = quad
	pannello.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pannello.position = PAN_SOLO * SCALA
	origine.add_child(pannello)


## prova senza visore: salva come appare la finestra con lo sfondo chiave (interfaccia su magenta)
func _prova_chiave() -> void:
	prova_n += 1
	if prova_n == 90:
		get_tree().root.get_texture().get_image().save_png("user://vr_chiave.png")
		print("VR: chiave salvata")
		get_tree().quit()


## niente visore o runtime: si torna al gioco normale e la voce nelle impostazioni si spegne da sola
func _non_disponibile() -> void:
	print("VR: nessun visore o runtime OpenXR attivo (Meta Link / SteamVR)")
	var gm := get_parent()
	if gm != null and gm.get("settings") != null:
		gm.settings["vr"] = false
		gm.save_settings()
		gm.say("VR NON DISPONIBILE: ACCENDI IL VISORE E COLLEGALO AL PC")
