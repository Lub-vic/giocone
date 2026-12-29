class_name Titolo
extends CanvasLayer
## IL MENU INIZIALE: lo splash che prende vita (29 dic, richiesta: in tema con lo splash, niente paesaggi). Lo sfondo lo
## disegna shaders/titolo_bolle.gdshader a 480x270, il vetro titolo_schermo.gdshader; logo e voci li mette hud.gd (_title),
## dentro la bolla grande. Si comincia col titolo dove sta nello splash e poi sale: dallo splash al menu non c'e' stacco.
## `giro` lo accende nel titolo e lo butta via appena comincia la partita.

const CENTRO := Vector2(240, 158)      # la bolla grande, in punti dell'interfaccia (480x270)
const SPLASH := Vector2(243.5, 139)    # dove sta nello splash
const SALITA := 1.1                    # secondi per passare dall'uno all'altro
const STRAPPI := 7.0                   # ogni quanto lo schermo si strappa

static var viva: Titolo = null

var t := 0.0
var arrivo := 0.0                      # 0 = come lo splash, 1 = menu
var strappo := 0.0
var scossa := 0.0
var scelta := Vector2(150, 130)        # la dice hud.gd: il fulmine finisce qui
var _dove := Vector2(150, 130)
var _voce := -1
var _bolle: ShaderMaterial
var _vetro: ShaderMaterial
var _m: Node


## chiamata a ogni fotogramma da main
static func giro(m: Node) -> void:
	var on: bool = (str(m.state) == "title" or bool(m.in_title_menu)) and not m.vr_in_corso()      # col visore il menu sta su un pannello: fondo pieno di hud.gd
	var c := viva != null and is_instance_valid(viva)
	if on and not c:
		viva = Titolo.new()
		viva._m = m
		m.add_child(viva)
	elif c and not on:
		viva.queue_free()
		viva = null


func _ready() -> void:
	layer = 1
	var vp := SubViewport.new()
	vp.size = Vector2i(480, 270)
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var r := ColorRect.new()
	r.size = Vector2(480, 270)
	_bolle = ShaderMaterial.new()
	_bolle.shader = load("res://shaders/titolo_bolle.gdshader")
	r.material = _bolle
	vp.add_child(r)
	var tr := TextureRect.new()
	tr.texture = vp.get_texture()
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vetro = ShaderMaterial.new()
	_vetro.shader = load("res://shaders/titolo_schermo.gdshader")
	tr.material = _vetro
	add_child(tr)
	_process(0.0)


func _process(dt: float) -> void:
	dt = minf(dt, 0.05)      # il primo fotogramma dopo l'avvio dura secondi: la salita del titolo si deve vedere
	t += dt
	arrivo = smoothstep(0.35, 0.35 + SALITA, t)
	var q := fmod(t, STRAPPI)
	strappo = 0.5 * maxf(0.0, 1.0 - absf(q - STRAPPI + 0.3) / 0.16)
	if int(_m.title_sel) != _voce:      # cambia voce: il fulmine ci salta addosso
		if _voce >= 0:
			scossa = 1.0
		_voce = int(_m.title_sel)
	scossa = maxf(0.0, scossa - dt * 3.2)
	_dove = _dove.lerp(scelta, 1.0 - exp(-dt * 22.0))
	_bolle.set_shader_parameter("t", t)
	_bolle.set_shader_parameter("centro", SPLASH.lerp(CENTRO, arrivo))
	_bolle.set_shader_parameter("scelta", _dove)
	_bolle.set_shader_parameter("scossa", scossa)
	_bolle.set_shader_parameter("velo", 1.0 if bool(_m.in_title_menu) else 0.0)
	_vetro.set_shader_parameter("t", t)
	_vetro.set_shader_parameter("strappo", strappo)
