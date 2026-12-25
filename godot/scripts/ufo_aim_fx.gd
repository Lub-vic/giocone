class_name UfoAimFx
extends CanvasLayer
## Radura, quando si ha un'arma contro l'ufo: scritta cafona anni '80 che lampeggia (stesso stile di "POWER UP!")
## con in piccolo il tasto da premere. Dall'alto invita a passare in prima persona; in prima persona sta sotto al mirino per non
## coprire il mirino. Poche: una all'arma e una a ogni colpo a segno. In piu' l'avviso "SPOSTATI!" quando qualcosa sta per colpire l'eroe (mirando non si guarda a terra).

const WORDS := ["SHOOT HIM!", "FIRE!!!!", "GET HIM!", "BLAST IT!", "KILL THAT THING!", "NOW OR NEVER!", "BOOM BOOM BOOM!", "TAKE HIM DOWN!"]
const WORD_TIME := 0.85            # una parola sola, quando si prende l'arma e quando un colpo va a segno
const HINT_TIME := 4.0             # i tasti: solo all'inizio, poi un promemoria ogni tanto se non si usa l'arma
# colori che si alternano: riempimento, ombra vicina, ombra lontana
const PALETTES := [
	[Color(1.0, 0.93, 0.35), Color(0.9, 0.1, 0.75), Color(0.1, 0.9, 1.0)],
	[Color(1.0, 0.35, 0.18), Color(1.0, 0.92, 0.3), Color(0.55, 0.1, 0.9)],
	[Color(0.45, 1.0, 0.95), Color(0.15, 0.25, 1.0), Color(1.0, 0.2, 0.7)],
	[Color(1.0, 0.45, 0.85), Color(0.35, 0.05, 0.6), Color(1.0, 0.85, 0.2)],
]

var main
var ctl: Control
var t := 0.0
var word_n := -1
var word_t := 9.0
var hint_t := 0.0
var armed_was := false
var hits_was := 0
var fps_was := false
var danger := false
var danger_was := false


func _ready() -> void:
	layer = 80
	ctl = Control.new()
	ctl.set_anchors_preset(Control.PRESET_FULL_RECT)
	ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ctl.draw.connect(_draw_fx)
	add_child(ctl)


func _process(dt: float) -> void:
	t += dt
	var playing: bool = main != null and str(main.state) == "play"
	visible = playing
	danger = playing and main.side_scroll_danger()
	if danger and not danger_was:
		main.snd("cock")
	danger_was = danger
	if playing:
		_eventi(dt)
	ctl.queue_redraw()


func _eventi(dt: float) -> void:
	word_t += dt
	hint_t += dt
	var armed: bool = main.side_scroll_weapon_t > 0.0 and main.side_scroll_shots_left > 0
	var fps: bool = main.skin is W3DSkin and (main.skin as W3DSkin).fpv
	var hits: int = main.side_scroll_ufo_hits
	if (armed and not armed_was) or hits > hits_was:
		word_n += 1
		word_t = 0.0
	if armed and (not armed_was or fps != fps_was):
		hint_t = 0.0
	armed_was = armed
	hits_was = hits
	fps_was = fps


func _chrome(txt: String, org: Vector2, wide: float, pal: Array, pulse: float, tilt: float) -> void:
	Coinop.chrome(ctl, txt, org, wide, pal, pulse, tilt)


func _small(txt: String, center_x: float, y: float, wide: float, col: Color) -> void:
	var f: Font = Game.font()
	txt = Loc.t(txt)
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var k := maxf(1.0, floorf(wide / maxf(w, 1.0)))
	ctl.draw_set_transform_matrix(Transform2D(Vector2(k, 0.0), Vector2(0.0, k), Vector2(center_x - w * k * 0.5, y)))
	ctl.draw_rect(Rect2(-3.0, -8.0, w + 6.0, 11.0), Color(0.02, 0.0, 0.06, 0.62))
	ctl.draw_string(f, Vector2.ZERO, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col)
	ctl.draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_fx() -> void:
	if main == null:
		return
	var vs: Vector2 = ctl.size
	var fps: bool = main.skin is W3DSkin and (main.skin as W3DSkin).fpv
	var armed: bool = main.side_scroll_weapon_t > 0.0 and main.side_scroll_shots_left > 0
	if word_n >= 0 and word_t < WORD_TIME and not danger:
		var local := word_t / WORD_TIME
		var pal: Array = PALETTES[word_n % PALETTES.size()]
		var punch := 1.0 + 0.35 * maxf(0.0, 1.0 - local * 5.0)      # entra di botto
		if local < 0.8 or fposmod(t * 24.0, 1.0) < 0.5:
			_chrome(WORDS[word_n % WORDS.size()], Vector2(vs.x * 0.5, vs.y * (0.7 if fps else 0.38)), vs.x * 0.22, pal, punch, -0.05 if word_n % 2 == 0 else 0.04)
	if armed:
		if fps:
			if hint_t < HINT_TIME:
				var fire: String = Keybinds.pad_text("attack") if main.use_pad else "CLICK O " + Keybinds.key_text("attack")
				_small("%s: SPARA    COLPI: %d" % [fire, main.side_scroll_shots_left], vs.x * 0.5, vs.y * 0.88, vs.x * 0.26, Color(0.75, 1.0, 1.0))
		elif fposmod(hint_t, 9.0) < HINT_TIME:      # dall'alto non si spara: se si resta su, ogni tanto lo si ricorda
			_small("PREMI %s: PRIMA PERSONA" % main.view_key(), vs.x * 0.5, vs.y * 0.88, vs.x * 0.26, Color(0.75, 1.0, 1.0))
	if danger and fposmod(t * 5.0, 1.0) < 0.65:
		_chrome("SPOSTATI!", Vector2(vs.x * 0.5, vs.y * 0.72), vs.x * 0.2, [Color(1.0, 0.18, 0.1), Color(0.35, 0.0, 0.0), Color(1.0, 0.85, 0.2)], 1.0, 0.0)
		ctl.draw_rect(Rect2(Vector2(2, 2), vs - Vector2(4, 4)), Color(1.0, 0.1, 0.05, 0.55), false, 4.0)
