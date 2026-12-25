extends Node2D
## PROTOTIPO GREZZO della notte che si ripete: aprire scenes/notte/prototipo.tscn e premere F6. Serve a capire se
## l'enigma diverte e quanto dura, prima della radura vera. Le regole stanno in notte_impiccato.gd.
## Tastiera: WASD o frecce, E interagisce e conferma, SPAZIO scaccia i corvi, TAB diario, F9 ricomincia da capo.
## Pad: levetta, A interagisce, X scaccia i corvi, Y diario.
## Salva in user://notte_prototipo.json (non tocca il salvataggio del gioco).

const Notte := preload("res://scripts/notte_impiccato.gd")
const SAVE := "user://notte_prototipo.json"
const PASSO := 82.0
const VICINO := 34.0
const BOIA_VEDE := 62.0            # avvicinandosi alla torre sorvegliata: avviso, poi il colpo
const BOIA_TEMPO := 1.6
const POSTI := {
	"patibolo": Vector2(480, 270), "torre": Vector2(480, 95), "banco": Vector2(700, 200), "gabbia": Vector2(690, 370),
	"quercia": Vector2(215, 330), "lupi": Vector2(200, 130), "panchina": Vector2(480, 400), "bosco": Vector2(900, 290),
}
const POZZO := Vector2(850, 130)
const NOMI := {"patibolo": "PATIBOLO", "torre": "TORRE", "banco": "BANCO DEL GIUDICE", "gabbia": "GABBIA", "quercia": "QUERCIA",
	"lupi": "MARGINE DEL BOSCO", "panchina": "PANCHINA", "bosco": "SENTIERO"}

var n                              # le regole
var eroe := Vector2(480, 480)
var modo := "gioco"                # gioco, scelta, lavoro, diario
var scelte: Array = []
var scelta := 0
var luogo := ""
var buio := 0.0
var allerta := 0.0
var avvisato := false
var tempo_vero := 0.0              # secondi reali, dialoghi compresi: e' la durata da misurare
var gente := {"giudice": POSTI["banco"], "boia": POSTI["torre"], "orologiaio": POSTI["gabbia"], "boscaiolo": POSTI["quercia"]}
var font: Font


func _ready() -> void:
	font = ThemeDB.fallback_font
	var w := get_tree().root
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_size = Vector2i(960, 540)
	var d := {}
	if FileAccess.file_exists(SAVE):
		var letto = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if letto is Dictionary:
			d = letto
	tempo_vero = float(d.get("tempo", 0.0))
	n = Notte.new(d)


func _salva() -> void:
	var d: Dictionary = n.salva()
	d["tempo"] = tempo_vero
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))


func _da_capo() -> void:
	tempo_vero = 0.0
	n = Notte.new()
	_nuova_notte()


func _nuova_notte() -> void:
	eroe = Vector2(480, 480)
	modo = "gioco"
	allerta = 0.0
	avvisato = false
	buio = 1.0
	_salva()


func _vicino() -> String:
	var best := ""
	var bd := VICINO
	for k: String in POSTI:
		var d := eroe.distance_to(POSTI[k])
		if d < bd and not n.azioni(k).is_empty():
			bd = d
			best = k
	return best


func _process(dt: float) -> void:
	buio = maxf(0.0, buio - dt * 1.2)
	if not (n.vinta and n.eventi.is_empty()):
		tempo_vero += dt
	luogo = _vicino() if modo == "gioco" else luogo
	if n.eventi.is_empty() and n.finita == "":
		if modo == "gioco":
			_cammina(dt)
			_guardia(dt)
			n.passa(dt)
		elif modo == "lavoro":
			_lavora(dt)
	_muovi_gente(dt)
	queue_redraw()


func _cammina(dt: float) -> void:
	var v := Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	var s := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if s.length() > 0.25:
		v = s
	eroe = (eroe + v.limit_length() * PASSO * dt).clamp(Vector2(30, 60), Vector2(930, 505))
	if eroe.distance_to(POSTI["banco"]) < 90.0:
		n.visto_banco()


## alla torre sorvegliata: prima l'avviso, poi il colpo
func _guardia(dt: float) -> void:
	if n.boia() != "torre" or eroe.distance_to(POSTI["torre"]) > BOIA_VEDE:
		allerta = 0.0
		avvisato = false
		return
	if not avvisato:
		avvisato = true
		n._di("boia_avviso")
		return
	allerta += dt
	if allerta >= BOIA_TEMPO:
		n.preso_dal_boia()


func _lavora(dt: float) -> void:
	n.passa(dt)
	if n.finita != "":
		return
	if not n.lavora(dt):
		modo = "gioco"
		eroe = POSTI["torre"] + Vector2(0, BOIA_VEDE + 20.0)


func _muovi_gente(dt: float) -> void:
	var dove := {"giudice": POZZO if n.giudice() == "pozzo" else POSTI[n.giudice()] + Vector2(24, -14),
		"boia": POSTI[n.boia()] + Vector2(-16, 14),
		"orologiaio": Vector2(1040, 290) if n.orologiaio() == "fuggito" else POSTI[n.orologiaio()] + Vector2(0, -8),
		"boscaiolo": POSTI["quercia"] + (Vector2(110, 40) if n.boscaiolo == "salvo" else Vector2(18, 10))}
	for k: String in dove:
		gente[k] = dove[k] if buio > 0.5 else (gente[k] as Vector2).move_toward(dove[k], 110.0 * dt)


# ------------------------------------------------------------------ comandi
func _unhandled_input(ev: InputEvent) -> void:
	if not ev.is_pressed() or ev.is_echo():
		return
	var k := (ev as InputEventKey).physical_keycode if ev is InputEventKey else KEY_NONE
	var b := (ev as InputEventJoypadButton).button_index if ev is InputEventJoypadButton else JOY_BUTTON_INVALID
	if k == KEY_F9:
		_da_capo()
	elif k in [KEY_E, KEY_ENTER] or b == JOY_BUTTON_A:
		conferma()
	elif k == KEY_SPACE or b == JOY_BUTTON_X:
		if modo == "lavoro":
			n.scaccia()
	elif (k == KEY_TAB or b == JOY_BUTTON_Y) and modo in ["gioco", "diario"]:
		modo = "diario" if modo == "gioco" else "gioco"
	elif modo == "scelta" and (k in [KEY_W, KEY_UP] or b == JOY_BUTTON_DPAD_UP):
		scelta = posmod(scelta - 1, scelte.size())
	elif modo == "scelta" and (k in [KEY_S, KEY_DOWN] or b == JOY_BUTTON_DPAD_DOWN):
		scelta = posmod(scelta + 1, scelte.size())


func conferma() -> void:
	if not n.eventi.is_empty():
		n.eventi.pop_front()
		if n.eventi.is_empty() and n.finita != "":
			if n.vinta:
				_salva()
			else:
				n.ricomincia()
				_nuova_notte()
		return
	if modo == "diario":
		modo = "gioco"
	elif modo == "scelta":
		var id := str(scelte[scelta][0])
		modo = "gioco"
		if id != "" and n.fai(id, luogo):
			modo = "lavoro"
	elif modo == "gioco" and n.finita == "" and luogo != "":
		scelte = n.azioni(luogo) + [["", "LASCIA STARE"]]
		scelta = 0
		modo = "scelta"


# ------------------------------------------------------------------ disegno
func _scritta(p: Vector2, s: String, c := Color(0.85, 0.85, 0.9), g := 12, centro := true) -> void:
	var l := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, g).x
	draw_string(font, p - Vector2(l * 0.5 if centro else 0.0, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, g, c)


func _omino(p: Vector2, c: Color, nome: String) -> void:
	draw_circle(p + Vector2(0, -14), 5, c.lightened(0.3))
	draw_rect(Rect2(p + Vector2(-5, -9), Vector2(10, 15)), c)
	_scritta(p + Vector2(0, 18), nome, c.lightened(0.4), 10)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, 540), Color(0.05, 0.05, 0.09))
	draw_set_transform(Vector2(480, 280), 0, Vector2(1.75, 1.0))
	draw_circle(Vector2.ZERO, 235, Color(0.10, 0.13, 0.11))
	draw_set_transform(Vector2.ZERO)
	for k: String in POSTI:
		var p: Vector2 = POSTI[k]
		draw_arc(p, 24, 0, TAU, 24, Color(0.9, 0.8, 0.4) if k == luogo else Color(0.3, 0.32, 0.36), 2.0)
		_scritta(p + Vector2(0, -30), NOMI[k], Color(0.6, 0.62, 0.68), 11)
	draw_rect(Rect2(POSTI["torre"] + Vector2(-12, -18), Vector2(24, 40)), Color(0.35, 0.35, 0.42))
	draw_rect(Rect2(POSTI["patibolo"] + Vector2(-16, -20), Vector2(4, 36)), Color(0.45, 0.3, 0.2))
	draw_rect(Rect2(POSTI["patibolo"] + Vector2(-16, -20), Vector2(28, 4)), Color(0.45, 0.3, 0.2))
	draw_circle(POZZO, 9, Color(0.25, 0.3, 0.4))
	_scritta(POZZO + Vector2(0, -14), "POZZO", Color(0.5, 0.52, 0.58), 10)
	if n.t < n.ora("fulmine"):
		draw_circle(POSTI["quercia"] + Vector2(-8, -8), 17, Color(0.16, 0.32, 0.18))
	else:
		draw_line(POSTI["quercia"] + Vector2(-22, 8), POSTI["quercia"] + Vector2(22, -6), Color(0.35, 0.22, 0.14), 8)
	if n.t >= n.ora("lupi") and n.t < n.ora("boia_torna"):
		for i in 3:
			_omino(POSTI["lupi"] + Vector2(-46 + i * 16, 6 + 6 * sin(n.t * 5.0 + i)), Color(0.5, 0.5, 0.55), "")
	_omino(gente["giudice"], Color(0.55, 0.2, 0.25), "GIUDICE")
	_omino(gente["boia"], Color(0.2, 0.2, 0.25), "BOIA")
	_omino(gente["orologiaio"], Color(0.65, 0.6, 0.35), "OROLOGIAIO")
	if n.boscaiolo != "morto":
		_omino(gente["boscaiolo"], Color(0.3, 0.5, 0.3), "BOSCAIOLO")
	if modo != "lavoro":
		_omino(eroe, Color(0.35, 0.55, 0.9), "KILGORE")
	if allerta > 0.0:
		draw_arc(POSTI["torre"], BOIA_VEDE, 0, TAU * allerta / BOIA_TEMPO, 40, Color(1, 0.25, 0.2), 3.0)
	_quadrante()
	_scritta(Vector2(16, 24), "NOTTE %d" % n.notte, Color.WHITE, 16, false)
	var ho := ("LANCETTA  " if n.lancetta else "") + ("CHIAVE" if n.chiave else "")
	if ho != "":
		_scritta(Vector2(16, 44), ho, Color(1, 0.85, 0.4), 13, false)
	_scritta(Vector2(944 - 150, 528), "TAB / Y: DIARIO", Color(0.5, 0.5, 0.56), 11, false)
	if modo == "gioco" and luogo != "" and n.eventi.is_empty():
		_scritta(eroe + Vector2(0, -28), "E / A", Color(1, 0.85, 0.4), 12)
	if modo == "lavoro" and n.eventi.is_empty():
		_disegna_lavoro()
	if modo == "scelta":
		draw_rect(Rect2(180, 400, 600, 22 + 22 * scelte.size()), Color(0, 0, 0, 0.88))
		for i in scelte.size():
			_scritta(Vector2(200, 424 + 22 * i), ("> " if i == scelta else "   ") + str(scelte[i][1]), Color(1, 0.85, 0.4) if i == scelta else Color(0.8, 0.8, 0.85), 14, false)
	if modo == "diario":
		draw_rect(Rect2(110, 70, 740, 380), Color(0, 0, 0, 0.92))
		_scritta(Vector2(480, 100), "COSE IMPARATE", Color(1, 0.85, 0.4), 16)
		var righe: Array = n.diario()
		for i in righe.size():
			_scritta(Vector2(130, 140 + 30 * i), str(righe[i]), Color(0.85, 0.85, 0.9), 14, false)
	if buio > 0.0:
		draw_rect(Rect2(0, 0, 960, 540), Color(0, 0, 0, buio))
	if not n.eventi.is_empty():
		var b: Array = n.eventi[0]
		draw_rect(Rect2(90, 420, 780, 100), Color(0, 0, 0, 0.94))
		_scritta(Vector2(110, 443), str(b[0]), Color(1, 0.85, 0.4), 13, false)
		draw_multiline_string(font, Vector2(110, 465), str(b[1]), HORIZONTAL_ALIGNMENT_LEFT, 740, 15, 3, Color.WHITE)
	elif n.vinta:
		draw_rect(Rect2(0, 0, 960, 540), Color(0, 0, 0, 0.85))
		_scritta(Vector2(480, 240), "QUI COMINCIA IL DUELLO CON L'IMPICCATO", Color(1, 0.85, 0.4), 22)
		_scritta(Vector2(480, 280), "RISOLTO ALLA NOTTE %d, IN %d MINUTI E %d SECONDI" % [n.notte, int(tempo_vero) / 60, int(tempo_vero) % 60], Color.WHITE, 16)
		_scritta(Vector2(480, 312), "F9: DA CAPO", Color(0.6, 0.6, 0.65), 13)


func _quadrante() -> void:
	var c := Vector2(480, 34)
	draw_circle(c, 24, Color(0.85, 0.82, 0.7))
	var a := TAU * minf(n.t / n.ora("mezzanotte"), 1.0) - PI * 0.5
	draw_line(c, c + Vector2.from_angle(a) * 19, Color(0.1, 0.1, 0.1), 2.5)
	draw_line(c, c + Vector2.from_angle(lerpf(-PI * 0.5 - TAU / 12.0, -PI * 0.5, n.t / n.ora("mezzanotte"))) * 12, Color(0.1, 0.1, 0.1), 3.5)
	_scritta(c + Vector2(56, 6), n.quadrante(), Color(0.85, 0.82, 0.7), 15)


func _disegna_lavoro() -> void:
	draw_rect(Rect2(250, 420, 460, 84), Color(0, 0, 0, 0.88))
	_scritta(Vector2(480, 442), "MONTI LA LANCETTA E CARICHI L'OROLOGIO", Color.WHITE, 14)
	draw_rect(Rect2(280, 452, 400, 12), Color(0.2, 0.2, 0.25))
	draw_rect(Rect2(280, 452, 400.0 * n.lavoro / float(n.dati["orologio"]["secondi_lavoro"]), 12), Color(1, 0.85, 0.4))
	if n.corvo >= 0.0:
		_scritta(Vector2(480, 490), "UN CORVO!  SPAZIO / X", Color(1, 0.35, 0.3), 18)
