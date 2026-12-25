class_name Sottotitolo
extends Hud
## I testi delle cutscene, disegnati come i dialoghi del gioco: stesso carattere a pixel, stessa cornice, nome in oro.
## Si attacca a un Label (veste): il Label resta quello che la regia anima (testo, trasparenza), qui lo si disegna.
## "KURT: ..." all'inizio della riga diventa il nome in testa al riquadro. Con cornice = false resta solo la scritta col contorno.

const LARGO := 66            # caratteri per riga, come in Hud._dialog
const FONDO := 254.0         # dove finisce il riquadro dei dialoghi, su 270

var voce: Label
var cornice := true
var alto := false            # scritta in alto a sinistra (gli aiuti) invece che in basso al centro
var lettere := -1            # quante lettere mostrare (-1: tutte)
var _visto := ""


static func veste(l: Label, con_cornice := true) -> Sottotitolo:
	for c in ["font_color", "font_outline_color", "font_shadow_color"]:
		l.add_theme_color_override(c, Color(0, 0, 0, 0))
	l.clip_contents = false
	var s := Sottotitolo.new()
	s.name = "ComeDialogo"
	s.voce = l
	s.cornice = con_cornice
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# le scene del mondo stanno dentro la vista 3D: li' il testo prenderebbe il contrasto e il buio della scena e verrebbe
	# ingrandito con lei (sgranato). Si disegna nella finestra, sullo stesso piano dei dialoghi
	var piano := PianoTesti.new()
	piano.layer = 91
	piano.add_child(s)
	l.add_child(piano)
	return s


## il piano dei testi vale per la finestra intera, ovunque stia il Label
class PianoTesti extends CanvasLayer:
	func _enter_tree() -> void:
		custom_viewport = get_tree().root


func _schermo() -> Vector2:
	return get_tree().root.get_visible_rect().size


func _process(_dt: float) -> void:
	if voce == null:
		return
	var segno := "%s|%d|%s|%s" % [voce.text, lettere, voce.is_visible_in_tree(), _schermo()]
	modulate = voce.modulate
	if segno != _visto:
		_visto = segno
		queue_redraw()


func _draw() -> void:
	_gia.clear()
	if voce == null or voce.text == "" or not voce.is_visible_in_tree():
		return
	# lo schermo del gioco e' alto 270; dove la vista e' piu' grande si ingrandisce di un numero intero
	var vista := _schermo()
	var k := maxf(1.0, floorf(vista.y / 270.0))
	draw_set_transform(Vector2(roundf((vista.x - vista.x / k * k) * 0.5), 0.0), 0.0, Vector2(k, k))
	size = vista / k
	var tutto := Loc.t(voce.text)
	_gia[tutto] = true
	if not cornice:
		_txt(tutto, Vector2(14, 20) if alto else Vector2(0, size.y - 16.0), Color(0.9, 0.88, 0.98), 9, HORIZONTAL_ALIGNMENT_LEFT if alto else HORIZONTAL_ALIGNMENT_CENTER, size.x)
		return
	var chi := ""
	var frase := tutto
	var due := tutto.find(": ")
	if due > 0 and due <= 24 and tutto.left(due) == tutto.left(due).to_upper():
		chi = tutto.left(due)
		frase = tutto.substr(due + 2)
	var righe := _righe(frase)
	var lungo := 0.0
	for r: String in righe:
		lungo = maxf(lungo, font.get_string_size(r.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x)
	# una frase corta non apre un riquadro largo quanto lo schermo
	var w := clampf(roundf(lungo) + 24.0, 120.0 if chi != "" else 60.0, size.x - 40.0)
	var h := 10.0 * righe.size() + (32.0 if chi != "" else 14.0)
	var fondo := size.y - (270.0 - FONDO)
	var box := Rect2(roundf((size.x - w) * 0.5), fondo - h, w, h)
	_frame(box, true, 0.97)
	var y := box.position.y + 14.0
	if chi != "":
		_rombo(box.position.x + 14, box.position.y + 11, GOLD_L)
		_gia[chi] = true
		_txt(chi, Vector2(box.position.x + 22, box.position.y + 15), Color(1, 0.82, 0.4))
		draw_rect(Rect2(box.position.x + 10, box.position.y + 20, box.size.x - 20, 1), GOLD_D)
		y = box.position.y + 32.0
	var resta := lettere if lettere >= 0 else 100000
	for r: String in righe:
		var pezzo := r.left(resta)
		resta = maxi(0, resta - r.length())
		_gia[pezzo] = true
		_txt(pezzo, Vector2(box.position.x + 12, y), Color(0.9, 0.88, 0.98))
		y += 10.0


## a capo a parole intere; il testo e' gia' tradotto
func _righe(s: String) -> Array:
	var out: Array = []
	var cur := ""
	for wd in s.split(" "):
		if cur != "" and (cur + " " + wd).length() > LARGO:
			out.append(cur)
			cur = wd
		else:
			cur = wd if cur == "" else cur + " " + wd
	if cur != "":
		out.append(cur)
	return out
