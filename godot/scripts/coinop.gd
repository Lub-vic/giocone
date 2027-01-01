class_name Coinop
extends CanvasLayer
## Omaggi da sala giochi negli scontri coi boss: una scritta breve alla volta (stesso stile della radura), poche per
## scontro. Chi vuole dirne una chiama Coinop.dice(main, "ROUND 1", {...}); aspettano in fila e corrono solo mentre si
## gioca, quindi non finiscono mai sopra le cutscene o i menu.
##   Pioggia: ROUND / FIGHT / K.O. / PERFECT / CONTINUE   Tuono: GO (hud.gd)   Casellante: INSERT COIN
##   Aracron: READY e CONGRATURATION (lo sbaglio e' voluto)   Esattore: l'allarme WARNING   la Cosa: solo alla terza fase
##   custodi dei sotterranei: la tabella CUSTODI

const ORO := [Color(1.0, 0.93, 0.35), Color(0.9, 0.1, 0.75), Color(0.1, 0.9, 1.0)]
const ROSSO := [Color(1.0, 0.25, 0.14), Color(0.35, 0.0, 0.05), Color(1.0, 0.85, 0.2)]
const GELO := [Color(0.62, 1.0, 0.98), Color(0.15, 0.25, 1.0), Color(1.0, 0.2, 0.7)]

# specie -> [vita a cui scatta (1 = appena si sveglia), scritta, colori]
const CUSTODI := {
	"boss_jailer": [1.0, "STAGE 1", ORO],
	"boss_wraith": [0.2, "FINISH HIM!", ROSSO],
	"boss_hanged": [0.5, "HURRY UP!", ORO],
	"boss_yeti": [1.0, "BONUS STAGE", GELO],
	"vampire": [1.0, "FINAL STAGE", ROSSO],
}
const FAME := 0.25      # sotto questa vita, una volta per scontro, lo stregone "ha fame"

static var _boss_id := 0
static var _detta := false
static var _fame := false

var main
var ctl: Control
var fila: Array = []
var scatti := OS.get_cmdline_user_args().has("--coinscatti")
var t := 0.0


## o: dur (secondi), dopo (attesa), y e wide (frazioni dello schermo), pal, sub (riga piccola), snd, blink, banda (allarme)
static func dice(m, txt: String, o := {}) -> void:
	var c := m.get_node_or_null("Coinop") as Coinop
	if c == null:
		c = Coinop.new()
		c.name = "Coinop"
		c.main = m
		m.add_child(c)
	for q: Dictionary in c.fila:
		if q["txt"] == txt:
			return
	var e := {"txt": txt, "dur": 1.0, "dopo": 0.0, "y": 0.3, "wide": 0.3, "pal": ORO, "sub": "", "snd": "", "blink": false, "banda": false}
	e.merge(o, true)
	c.fila.append(e)


## via tutto quello che aspetta (lo scontro ricomincia o finisce)
static func via(m) -> void:
	var c := m.get_node_or_null("Coinop") as Coinop
	if c != null:
		c.fila.clear()
		c.t = 0.0


## i custodi dei sotterranei: chiamata dal gioco quando sa chi e' il boss in campo
static func guarda(m, e: Enemy) -> void:
	if e == null or not CUSTODI.has(e.kind) or e.max_hp <= 0.0 or str(m.area) == Voce.AREA:      # nelle Celle che si ripetono niente sala giochi
		return
	if e.get_instance_id() != _boss_id:
		_boss_id = e.get_instance_id()
		_detta = false
		_fame = false
	var riga: Array = CUSTODI[e.kind]
	if not _detta and e.hp > 0.0 and e.hp / e.max_hp <= float(riga[0]):
		_detta = true
		dice(m, riga[1], {"pal": riga[2], "dur": 1.2})
	var p: Player = m.player
	if not _fame and p.hp > 0.0 and p.hp < p.max_hp * FAME:
		_fame = true
		dice(m, "WIZARD NEEDS FOOD, BADLY!", {"dur": 1.6, "wide": 0.42, "pal": GELO})


func _ready() -> void:
	layer = 79
	ctl = Control.new()
	ctl.set_anchors_preset(Control.PRESET_FULL_RECT)
	ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ctl.draw.connect(_disegna)
	add_child(ctl)


func _process(dt: float) -> void:
	visible = str(main.state) == "play" and not fila.is_empty()
	if not visible:
		return
	var e: Dictionary = fila[0]
	var prima := t
	t += dt
	var via_a := float(e["dopo"])
	if prima <= via_a and t > via_a and e["snd"] != "":
		main.snd(e["snd"])
	if t >= via_a + float(e["dur"]):
		fila.pop_front()
		t = 0.0
	ctl.queue_redraw()
	if scatti and prima <= via_a + 0.4 and t > via_a + 0.4:      # nelle prove: uno scatto per scritta
		await RenderingServer.frame_post_draw
		var nome := str(e["txt"]).to_lower().validate_filename().replace(" ", "_").replace(".", "")
		get_viewport().get_texture().get_image().save_png("user://coin_%s.png" % nome)
		print("COINOP ", e["txt"])


func _disegna() -> void:
	if fila.is_empty():
		return
	var e: Dictionary = fila[0]
	var q := t - float(e["dopo"])
	if q < 0.0:
		return
	var vs := ctl.size
	var y := vs.y * float(e["y"])
	if e["banda"]:
		_banda(e, q, vs, y)
		return
	if e["blink"] and fposmod(q, 0.5) > 0.32:
		return
	var resta := float(e["dur"]) - q
	if resta < 0.12 and fposmod(q * 24.0, 1.0) > 0.5:
		return
	chrome(ctl, e["txt"], Vector2(vs.x * 0.5, y), vs.x * float(e["wide"]), e["pal"], 1.0 + 0.35 * maxf(0.0, 1.0 - q * 7.0), -0.04)


## l'allarme prima del colosso: due fasce a strisce che si aprono, la scritta che pulsa e una riga sotto
func _banda(e: Dictionary, q: float, vs: Vector2, y: float) -> void:
	var resta := float(e["dur"]) - q
	var k := clampf(minf(q, resta) * 5.0, 0.0, 1.0)
	var h := vs.y * 0.085 * k
	ctl.draw_rect(Rect2(0, y - h, vs.x, h * 2.0), Color(0.05, 0.0, 0.0, 0.86))
	var alto := vs.y * 0.016
	var passo := vs.y * 0.05
	for lato in [-1.0, 1.0]:
		var ly: float = y + lato * h - alto * 0.5
		var x := -passo * 2.0 + fposmod(q * lato * passo * 1.6, passo)
		while x < vs.x + passo:
			ctl.draw_colored_polygon(PackedVector2Array([Vector2(x, ly + alto), Vector2(x + alto, ly), Vector2(x + alto + passo * 0.5, ly), Vector2(x + passo * 0.5, ly + alto)]), Color(0.78, 0.1, 0.06, k))
			x += passo
	if k < 1.0:
		return
	if fposmod(q, 0.6) < 0.45:
		chrome(ctl, e["txt"], Vector2(vs.x * 0.5, y - h * 0.22), vs.x * float(e["wide"]), e["pal"], 1.0, 0.0)
	if e["sub"] != "":
		riga(ctl, e["sub"], Vector2(vs.x * 0.5, y + h * 0.72), vs.x * 0.36, Color(1.0, 0.8, 0.6))


## scritta cromata inclinata, centrata in "org", larga circa "wide" pixel
static func chrome(c: CanvasItem, txt: String, org: Vector2, wide: float, pal: Array, pulse: float, tilt: float) -> void:
	var f: Font = Game.font()
	txt = Loc.t(txt)
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	if w <= 0.0:
		return
	var k := maxf(1.0, floorf(wide / w * 2.0) / 2.0) * pulse
	var m := Transform2D(Vector2(k, 0.0), Vector2(-0.28 * k, k), Vector2.ZERO)
	c.draw_set_transform_matrix(Transform2D(tilt, org) * m)
	var p := Vector2(-w * 0.5, 3.0)
	c.draw_string(f, p + Vector2(1.1, 1.1), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, pal[2])
	c.draw_string(f, p + Vector2(0.55, 0.55), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, pal[1])
	for o in [Vector2(0, 0), Vector2(0.45, 0), Vector2(0, 0.45), Vector2(0.45, 0.45)]:
		c.draw_string(f, p + o, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, pal[0])
	for i in 10:
		c.draw_rect(Rect2(-w * 0.55, -4.0 + i * 0.95, w * 1.1, 0.2), Color(0, 0, 0, 0.26))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


static func riga(c: CanvasItem, txt: String, org: Vector2, wide: float, col: Color) -> void:
	var f: Font = Game.font()
	txt = Loc.t(txt)
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var k := maxf(1.0, floorf(wide / maxf(w, 1.0)))
	c.draw_set_transform_matrix(Transform2D(Vector2(k, 0.0), Vector2(0.0, k), Vector2(org.x - w * k * 0.5, org.y)))
	c.draw_string(f, Vector2.ZERO, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
