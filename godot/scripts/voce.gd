class_name Voce
extends Node2D
## «LA VOCE ERI TU»: L'INIZIO DEL GIOCO (28 dic). Le vecchie Celle (d0) restano come sotterraneo in cui si puo' tornare.
## Primo giro: Kilgore si sveglia in cella, una voce lo chiama, la porta si apre da sola, qualcuno abbatte la guardia, il
## Carceriere lo uccide. Intanto si registra TUTTO quello che fa il giocatore. Il tempo torna indietro e Kilgore si sveglia
## nel corridoio accanto: oltre le sbarre c'e' lui stesso che rifa' le sue mosse vere, e tocca a lui sussurrare il nome,
## tirare la leva e colpire la guardia. Quando l'altro sparisce, il Carceriere resta di spalle e comincia lo scontro.
## La scena e' scenes/aree/voce.tscn (voce_costruisci.gd la scrive una volta).
##
## Tutto cio' che sta sopra le sbarre e' una funzione del tempo registrato (`applica(t)`): va avanti, indietro e si ferma.
## Se il giocatore tarda, il tempo registrato lo aspetta (`_trattieni`): la scena non si puo' rompere.

const AREA := "voce"
const SCENA := "res://scenes/aree/voce.tscn"
const DUN := {"n": "LE CELLE DEL RISVEGLIO", "rows": [0], "boss": "", "rooms": 2, "mult": 0.85, "bio": 0, "amb": Color(0.17, 0.15, 0.22), "mw": 60, "mh": 40}
const RIGA := 19                   # la fila di celle con le sbarre
const TELA := 0.9                  # secondi del braccio alzato della guardia
const PRIMA_PORTA := 6.0           # la cella si apre quando ci si avvicina, mai prima di tanto...
const MAI_OLTRE := 15.0            # ...e comunque dopo tanto
const FERMO := 2.0                 # chi sta fermo piu' di tanto non viene registrato: nessuno vuole rivedere un'attesa
const REGIA := "res://scenes/voce/cutscene.tscn"

enum {RISVEGLIO, PRIMO, MORTE, RITORNO, PASSAGGIO, SECONDO, SCONTRO, FINE}

static var istanza: Voce
static var velo: CanvasLayer       # il nero steso prima ancora che l'area si veda

var main
var sk: W3DSkin
var vista: Node3D
var fase := RISVEGLIO
var ft := 0.0                      # secondi nella fase
var t := 0.0                       # il tempo registrato
var nastro: Array = []             # un fotogramma per volta (vedi _registra)
var _i := 0
var punti := {}
var t_porta := INF                 # quando si apre la cella
var t_guardia := INF               # quando la guardia si sveglia
var t_cade := INF                  # quando la guardia viene abbattuta
var t_sala := INF                  # quando Kilgore entra dal Carceriere
var t_fine := INF                  # quando il Carceriere lo uccide
var guardia: Enemy
var carceriere: Enemy
var eco: Node3D                    # l'altro Kilgore
var eco_ap: AnimationPlayer
var eco_arma := "-"
var lume_eco: OmniLight3D
var ombra: Node3D                  # la sagoma oltre le sbarre, nel primo giro
var ombra_ap: AnimationPlayer
var corpo: Node3D                  # la guardia a terra
var dardo: MeshInstance3D
var colpi: Array[MeshInstance3D] = []
var sbarre: Array = []             # {"n": nodo, "x": prima cella, "rotta": secondi}
var porte := {}                    # nome -> nodo
var leva: Node3D
var leva_t := -1.0                 # quando e' stata tirata (tempo di gioco), -1 = mai
var rompe: Array = []              # {"kind", "cell", "p": Prop, "t": quando si rompe}
var corre := false                 # secondo giro: il nome e' stato sussurrato
var alza := -1.0                   # l'altro Kilgore si sta alzando
var colpita := false
var _vita_g := 0.0
var trattenuto := 0.0
var clock := 0.0
var _anima := 0                    # istanti e fiale di prima, da ridare al ritorno
var _fiale := 0
var j_passo := 0
var j_t := 0.0
var j_n := 0
var j_detto := false
var testo: Label
var scritta: Sottotitolo
var testo_t := 0.0
var lampo: ColorRect
var nero: ColorRect
var cam_x := 0.0
var cam_z := 17.0
var cam_h := 0.0
var basso := 1.0                   # 1 = camera a terra accanto a lui, 0 = dall'alto
var _curva := -1.0
var _ultimo_an := ""
var regia: VoceCutscene
var regia_ap: AnimationPlayer
var testo_regia := ""
var via_ombra := false
var t_due := INF                   # quando il Carceriere dice «siete in due»
var quieto := 0.0                  # da quanto il giocatore non fa niente
var _pos_prima := Vector2.ZERO
var passo := 1.0                   # velocita' del tempo registrato nel secondo giro


# ------------------------------------------------------------------ agganci (main.gd, w3d_skin.gd, parrow.gd)
static func genera(m) -> void:
	m.dun = DUN
	if not m.area_da_scena(AREA):
		push_error("Voce: manca " + SCENA)
	if is_instance_valid(velo):
		velo.queue_free()
	velo = CanvasLayer.new()
	velo.layer = 85
	var r := ColorRect.new()
	r.color = Color.BLACK
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	velo.add_child(r)
	velo.visible = m.state != "loading"      # durante il caricamento si deve leggere che carica
	m.add_child(velo)


static func step(m, _dt: float) -> void:
	if m.area != AREA or viva() or m.state != "play":
		return
	var v := Voce.new()
	v.main = m
	v.process_priority = 100
	istanza = v
	m.ents.add_child(v)


static func viva() -> bool:
	return istanza != null and is_instance_valid(istanza) and not istanza.is_queued_for_deletion()


static func azione(m) -> String:
	return istanza._azione() if m.area == AREA and viva() else ""


static func obiettivo() -> String:
	if not viva():
		return ""
	if istanza.fase == SCONTRO:
		return "SCONFIGGI IL CARCERIERE"
	return "F5: SALTA LE CELLE" if istanza.fase in [PRIMO, SECONDO] and not istanza.main.is_demo() and bool(istanza.main.settings.get("celle_viste", false)) else ""


## i comandi da insegnare adesso (tutorial.gd)
static func comandi(tutti: Array) -> Array:
	if not viva():
		return []
	match istanza.fase:
		PRIMO: return ["move", "aim", "attack", "spell", "heavy"]
		SCONTRO: return tutti.filter(func(x: String) -> bool: return x != "pause")
	return []


## dove si ricomincia riaprendo una partita lasciata qui
static func inizio() -> Dictionary:
	return {"area": AREA, "cell": Vector2i(13, 15)}


## i colpi passano fra le sbarre
static func passa(m, p: Vector2) -> bool:
	return m.area == AREA and floori(p.y / 16.0) == RIGA


static func camera(s: W3DSkin, dt: float) -> void:
	if viva() and istanza.vista != null:
		istanza._camera(s, dt)


# ------------------------------------------------------------------ preparazione
func _ready() -> void:
	sk = main.skin as W3DSkin
	var r := (load(SCENA) as PackedScene).instantiate()
	for n in r.get_node("Voce").get_children():
		punti[str(n.name)] = Vector2((n as Node3D).position.x, (n as Node3D).position.z)
		if n.get_meta("k") == "rompe":
			rompe.append({"kind": "barrel" if str(n.name).begins_with("Barile") else "crate", "cell": Vector2i(floori((n as Node3D).position.x), floori((n as Node3D).position.z)), "p": null, "t": INF})
	r.free()
	_anima = main.player.souls
	_fiale = main.player.flasks
	regia = (load(REGIA) as PackedScene).instantiate()
	regia.get_node("Mondo").free()
	regia.visible = false
	add_child(regia)
	regia_ap = regia.get_node("Regia")
	var piano := CanvasLayer.new()
	piano.layer = 86
	add_child(piano)
	nero = _velo(piano, Color.BLACK)
	lampo = _velo(piano, Color(1, 1, 1, 0))
	testo = Label.new()
	piano.add_child(testo)
	scritta = Sottotitolo.veste(testo, false)
	if is_instance_valid(velo):
		velo.queue_free()
	main.hud.visible = false
	main.player.set_process(false)
	main.player.spr.visible = false
	main.player.position = _px("Risveglio")
	main.player.face = Vector2.RIGHT
	main.player.cam.reset_smoothing()
	main.msg_t = 0.0
	cam_x = punti["Risveglio"].x
	for x in range(10, 46):
		main.block[Vector2i(x, RIGA)] = true
	for nome in ["PortaCella", "PortaSala"]:
		main.block[_cella(nome)] = true
	for q: Dictionary in rompe:
		_rimetti(q)
	if sk != null:
		_costruisci()
	guardia = _nemico("skeleton", "Guardia")
	guardia.set_meta("figura", "guardia")
	guardia.radius = 7.0
	guardia.hp = 9000.0
	carceriere = _nemico("boss_jailer", "Carceriere")
	carceriere.is_boss = false          # finche' e' la registrazione non deve comparire la sua barra
	_suono("urto_metallo", -8.0)


func _exit_tree() -> void:
	if is_instance_valid(vista):
		vista.queue_free()
	if is_instance_valid(velo):
		velo.queue_free()
	if main != null and is_instance_valid(main):
		if main.hud != null:
			main.hud.visible = true
		main.player.set_process(true)
		main.player.spr.visible = true
	if sk != null and is_instance_valid(sk):
		sk.cam.near = 2.0
		if _curva >= 0.0:
			sk.curve = _curva


func _velo(piano: CanvasLayer, c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	piano.add_child(r)
	return r


func _px(nome: String) -> Vector2:
	return (punti[nome] as Vector2) * 16.0


func _cella(nome: String) -> Vector2i:
	return Vector2i((punti[nome] as Vector2).floor())


func _nemico(k: String, dove: String) -> Enemy:
	var e: Enemy = main.spawn_enemy(k, _px(dove), 0.8)
	e.trait_ = ""
	e.spr.modulate = Color.WHITE
	e.awake = false
	e.set_process(false)
	e.set_meta("guarda", Vector2.RIGHT if k == "skeleton" else Vector2.LEFT)
	return e


func _suono(nome: String, _db := 0.0) -> void:
	main.snd(nome)


func _di(s: String, secondi: float, cornice := false) -> void:
	scritta.cornice = cornice
	testo.text = s
	testo_t = secondi


# ------------------------------------------------------------------ la vista 3D
func _mesh(b: W3DBuilder) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = b.mesh()
	mi.material_override = sk.mat
	return mi


## piu' chiaro o piu' scuro senza toccare l'alfa (sotto 1 lo shader lo accende di luce propria)
func _tono(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k, c.a)


const ALTE := 2.75                 # quanto sono alte le sbarre: fin quasi in cima ai muri


func _ferri(larga: float, seme: int) -> MeshInstance3D:
	var b := W3DBuilder.new()
	b.rn.seed = seme
	var r := RandomNumberGenerator.new()
	r.seed = seme
	# una grata da cella: tondini di ferro scuro alti piu' di un uomo e mezzo, che finiscono a punta; due correnti piatti
	# li tengono in basso e in alto. Niente traversa a mezza altezza: coprirebbe chi sta a terra
	var ferro := Color(0.105, 0.100, 0.108)
	for y: float in [0.24, ALTE - 0.42]:
		b.box(Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), Vector3(larga, 0.085, 0.13), _tono(ferro, 1.5 if y > 1.0 else 0.95), 0.08, 8)
	var n := roundi(larga * 3.6)
	for i in n:
		var x := -larga * 0.5 + (i + 0.5) * larga / n
		var storta := r.randf_range(-0.05, 0.05) if r.randf() < 0.22 else r.randf_range(-0.012, 0.012)      # qualcuno ci ha tirato
		var su := Basis(Vector3.BACK, storta) * Basis(Vector3.UP, PI * 0.25)
		var c := ferro.lerp(Color(0.17, 0.10, 0.07), r.randf() * 0.5)      # la ruggine
		var h := ALTE + r.randf_range(-0.05, 0.03)
		b.box(Transform3D(su, su * Vector3(0, h * 0.5, 0) + Vector3(x, 0, 0)), Vector3(0.062, h, 0.062), c, 0.08, 8)
		b.box(Transform3D(su, su * Vector3(0, h + 0.05, 0) + Vector3(x, 0, 0)), Vector3(0.095, 0.11, 0.095), _tono(c, 1.25), 0.08, 8)
		b.box(Transform3D(su, su * Vector3(0, h + 0.17, 0) + Vector3(x, 0, 0)), Vector3(0.045, 0.16, 0.045), _tono(c, 1.4), 0.08, 8)
	return _mesh(b)


func _figura(scena: String) -> Node3D:
	var h := Node3D.new()
	h.add_child(sk.disegno_figura(scena))
	h.scale = Vector3.ONE * W3DSkin.DISEGNO_SCALA
	vista.add_child(h)
	return h


func _lume(raggio: float, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = raggio
	s.height = raggio * 2.0
	s.radial_segments = 8
	s.rings = 4
	mi.mesh = s
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = 4.0
	l.light_energy = 1.2
	mi.add_child(l)
	vista.add_child(mi)
	return mi


func _costruisci() -> void:
	vista = Node3D.new()
	vista.name = "Voce"
	sk.vp.add_child(vista)
	# la fila di sbarre fra i due corridoi, a pannelli di tre celle con un pilastro fra l'uno e l'altro
	for x in range(10, 46, 3):
		var p := _ferri(2.8, 40 + x)
		p.position = Vector3(x + 1.5, 0, RIGA + 0.5)
		vista.add_child(p)
		sbarre.append({"n": p, "x": x, "rotta": -1.0})
		var b := W3DBuilder.new()
		b.box(Transform3D(Basis.IDENTITY, Vector3(x, 1.52, RIGA + 0.5)), Vector3(0.36, 3.04, 0.44), _tono(PrigionePezzi.PIETRA, 0.6), 0.1, 8)
		vista.add_child(_mesh(b))
	# il davanti della cella: due pannelli ai lati della porta
	for z: Array in [[13.5, 3.0], [17.5, 3.0]]:
		var p := _ferri(z[1], 70 + int(z[0]))
		p.position = Vector3(17.5, 0, z[0])
		p.rotation.y = PI * 0.5
		vista.add_child(p)
		for y in range(floori(z[0] - 1.5), floori(z[0] + 1.5)):
			main.block[Vector2i(17, y)] = true
	for nome in ["PortaCella", "PortaSala"]:
		var p := _ferri(1.0, hash(nome) % 1000)
		p.position = Vector3(punti[nome].x, 0, punti[nome].y)
		p.rotation.y = PI * 0.5
		vista.add_child(p)
		porte[nome] = p
	# la leva, attaccata al pilastro dal lato di sotto
	leva = Node3D.new()
	leva.position = Vector3(punti["Leva"].x, 1.0, punti["Leva"].y)
	var lb := W3DBuilder.new()
	lb.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.35)), Vector3(0.12, 0.12, 0.8), Color(0.42, 0.3, 0.2), 0.05, 8)
	lb.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.78)), Vector3(0.24, 0.24, 0.2), Color(0.62, 0.2, 0.12), 0.05, 8)
	leva.add_child(_mesh(lb))
	leva.rotation.x = -0.6
	vista.add_child(leva)
	var pb := W3DBuilder.new()
	pb.box(Transform3D(Basis.IDENTITY, Vector3(punti["Leva"].x, 0.9, RIGA + 0.78)), Vector3(0.5, 0.8, 0.14), PrigionePezzi.FERRO, 0.06, 8)
	vista.add_child(_mesh(pb))
	var chi := str(Disegni.CLASSI.get(str(main.player.cls), "eroe"))
	eco = _figura(chi)
	eco_ap = eco.find_child("Mosse", true, false) as AnimationPlayer
	var bastone := OmniLight3D.new()      # il lume che si porta dietro anche l'eroe vero
	bastone.position = Vector3(0, 1.8, 0)
	bastone.light_color = Color(0.95, 0.85, 0.74)
	bastone.light_energy = 0.9
	bastone.omni_range = 5.0
	vista.add_child(bastone)      # sopra di lui anche quando e' disteso
	bastone.shadow_enabled = true      # le sbarre e lui stesso fanno ombra
	bastone.shadow_bias = 0.06
	bastone.shadow_blur = 1.4
	lume_eco = bastone
	ombra = _figura(chi)
	ombra_ap = ombra.find_child("Mosse", true, false) as AnimationPlayer
	var buio := StandardMaterial3D.new()
	buio.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	buio.albedo_color = Color(0.012, 0.012, 0.02)
	for mi: MeshInstance3D in ombra.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = buio
	ombra.visible = false
	corpo = _figura("guardia")
	corpo.visible = false
	var fermo := corpo.find_child("Mosse", true, false) as AnimationPlayer
	if fermo != null:
		fermo.stop()
	dardo = _lume(0.16, Color(0.78, 0.6, 1.0))
	for i in 6:
		colpi.append(_lume(0.13, Color(0.78, 0.6, 1.0)))
	_sdraiato(1.0)


## l'altro Kilgore disteso sulla paglia (k = 1) che si mette in piedi (k = 0)
func _sdraiato(k: float) -> void:
	if eco == null:
		return
	eco.visible = true
	var s := smoothstep(0.0, 1.0, k)
	eco.position = Vector3(punti["Risveglio"].x, 0.12 * s, punti["Risveglio"].y)
	eco.rotation = Vector3(-PI * 0.5 * s, -PI * 0.5, 0.0)
	if eco_ap != null and eco_ap.assigned_animation != "fermo":
		eco_ap.play("fermo")


func _rimetti(q: Dictionary) -> void:
	main.persist["broken"].erase(main.key(q["cell"]))
	q["p"] = main.add_prop(q["kind"], q["cell"])


# ------------------------------------------------------------------ il ciclo
var _freddo: OmniLight3D
var _dietro: OmniLight3D           # la torcia alle spalle dell'ombra: la stacca dal muro e ne allunga la sagoma, con le sbarre, dentro la cella
var _caldo: SpotLight3D
var _luna: SpotLight3D


## grafica nuova: i muri sono piu' scuri, e nel risveglio l'ombra oltre le sbarre deve staccarsi dal fondo
func _controluce(dt: float) -> void:
	if _freddo == null:
		_freddo = OmniLight3D.new()
		_freddo.light_color = Color(0.42, 0.52, 1.0)
		_freddo.omni_range = 8.0
		_freddo.omni_attenuation = 1.1
		_freddo.light_energy = 0.0
		vista.add_child(_freddo)
		_dietro = OmniLight3D.new()
		_dietro.light_color = Color(1.0, 0.56, 0.24)
		_dietro.omni_range = 11.0
		_dietro.omni_attenuation = 1.0
		_dietro.light_energy = 0.0
		_dietro.light_specular = 0.0
		_dietro.shadow_enabled = true
		_dietro.shadow_bias = 0.05
		_dietro.shadow_blur = 0.5
		vista.add_child(_dietro)
		_luna = _fascio(Color(0.46, 0.56, 1.0))      # il freddo del corridoio: passa fra le sbarre e le stampa sul pavimento della cella
		_caldo = _fascio(Color(1.0, 0.60, 0.30))      # la torcia in fondo alla cella, quando si guarda dal corridoio
		_caldo.look_at_from_position(Vector3(14.9, 3.7, RIGA - 4.2), Vector3(14.3, 0.0, RIGA + 2.6))
	_freddo.position = Vector3(regia.get_node("Ombra").position.x + 0.6, 1.9, RIGA + 3.4)
	var su: float = regia.camera_peso if CasaNuova.accesa and fase == RISVEGLIO else 0.0      # segue la camera della scena: dall'alto non c'e'
	_freddo.light_energy = move_toward(_freddo.light_energy, 1.3 * su, dt * 8.0)
	_dietro.position = Vector3(regia.get_node("Ombra").position.x - 1.5, 1.5, RIGA + 3.9)
	_dietro.light_energy = move_toward(_dietro.light_energy, 5.5 * su * (0.90 + 0.07 * sin(clock * 9.0) + 0.05 * sin(clock * 23.0)), dt * 8.0)
	_dietro.visible = _dietro.light_energy > 0.01
	_freddo.visible = _freddo.light_energy > 0.01
	var lx: float = _freddo.position.x if fase == RISVEGLIO else 14.6
	_luna.look_at_from_position(Vector3(lx + 1.0, 4.0, RIGA + 4.6), Vector3(lx - 0.4, 0.0, RIGA - 2.4))
	_luna.light_energy = move_toward(_luna.light_energy, (lerpf(4.2, 0.0, regia.camera_peso) if fase != RISVEGLIO else 4.2 - 2.4 * su) if CasaNuova.accesa else 0.0, dt * 8.0)
	_luna.visible = _luna.light_energy > 0.01
	var giu: float = regia.camera_peso if CasaNuova.accesa and fase != RISVEGLIO else 0.0
	_caldo.light_energy = move_toward(_caldo.light_energy, 6.5 * giu, dt * 14.0)
	_caldo.visible = _caldo.light_energy > 0.01


func _fascio(tinta: Color) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = tinta
	l.light_energy = 0.0
	l.light_specular = 0.0
	l.spot_range = 15.0
	l.spot_angle = 48.0
	l.spot_attenuation = 0.7
	l.spot_angle_attenuation = 1.4
	l.shadow_enabled = true
	l.shadow_bias = 0.03
	l.shadow_normal_bias = 0.4
	l.shadow_blur = 0.6
	vista.add_child(l)
	return l


func _process(dt: float) -> void:
	if main.area != AREA or sk == null:
		return
	if fase == SCONTRO and main.state == "dying":
		_ricomincia_scontro(dt)
		return
	if main.state != "play":
		return
	clock += dt
	ft += dt
	testo_t -= dt
	if testo_t <= 0.0 and testo.text != "":
		testo.text = ""
	lampo.color.a = move_toward(lampo.color.a, 0.0, dt * 1.6)
	if fase != SCONTRO and fase != FINE:
		for e in [guardia, carceriere]:      # sono mossi da qui, non dalla loro testa
			if is_instance_valid(e):
				e.set_process(false)
				e.flash = maxf(0.0, e.flash - dt)
				e.stun = 0.0
				e.awake = e == guardia
	match fase:
		RISVEGLIO: _risveglio()
		PRIMO: _primo(dt)
		MORTE: _morte()
		RITORNO: _ritorno()
		PASSAGGIO: _passaggio()
		SECONDO: _secondo(dt)
		SCONTRO: _scontro(dt)
		FINE: _fine()
	_controluce(dt)
	_leva_posa()
	if lume_eco != null:
		lume_eco.visible = eco.visible
		lume_eco.position = Vector3(eco.position.x, 2.2, eco.position.z)


func _a(f: int) -> void:
	fase = f
	ft = 0.0


## la regia (scenes/voce/cutscene.tscn, timeline "Regia") portata al secondo q: camera, buio, ombra, testo
func _segui_regia(nome: String, q: float) -> void:
	if regia_ap.assigned_animation != nome:
		regia_ap.play(nome)
		regia_ap.pause()
	regia_ap.seek(minf(q, regia_ap.get_animation(nome).length), true)
	nero.color.a = regia.nero
	basso = regia.camera_peso
	var o: Node3D = regia.get_node("Ombra")
	ombra.visible = o.visible
	ombra.position = o.position
	ombra.rotation = o.rotation
	_mossa(ombra_ap, regia.ombra_mossa)
	if regia.testo != testo_regia:
		testo_regia = regia.testo
		if testo_regia != "":
			_suono("evento_eco")
			_di(testo_regia, 9.0)
		else:
			testo.text = ""


func _durata(nome: String) -> float:
	return regia_ap.get_animation(nome).length


## buio, catene, qualcuno che passa oltre le sbarre e lo chiama; poi la camera sale senza stacchi
func _risveglio() -> void:
	if ft > 1.0 and ft < 6.0 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("attack")):
		ft = 6.0
	_segui_regia("risveglio", ft)
	_sdraiato(regia.sdraiato)
	if ft >= _durata("risveglio"):
		nero.color.a = 0.0
		basso = 0.0
		eco.visible = false
		main.hud.visible = true
		main.player.set_process(true)
		main.player.spr.visible = true
		t = 0.0
		_a(PRIMO)


func _primo(dt: float) -> void:
	var pl: Player = main.player
	if _in_sosta(dt):
		return
	t += dt
	# 1. la cella si apre da sola
	if t_porta == INF and ((t > PRIMA_PORTA and pl.position.distance_to(_px("PortaCella")) < 42.0) or t > MAI_OLTRE):
		t_porta = t + 1.3
		_suono("urto_metallo")
	if t >= t_porta and main.block.has(_cella("PortaCella")):
		main.block.erase(_cella("PortaCella"))
		_suono("porta_apre")
	# 2. la guardia, e chi la abbatte
	_guardia(dt)
	if t >= t_cade + 1.0 and t_sala == INF and main.block.has(_cella("PortaSala")):
		main.block.erase(_cella("PortaSala"))
		_suono("porta_apre")
	# 3. il Carceriere
	if t_sala == INF and pl.position.x > 33.2 * 16.0:
		t_sala = t
		main.block[_cella("PortaSala")] = true
		_suono("porta_chiude")
	if t_sala < INF:
		_carceriere(dt)
	for q: Dictionary in rompe:
		if q["t"] == INF and not main.props.has(q["p"]):
			q["t"] = t
	_registra()
	_cose(t)
	_ombra(dt)
	if t_fine < INF:
		_muore()


## il giocatore e' fermo e non sta per succedere niente: il tempo registrato lo aspetta
func _in_sosta(dt: float) -> bool:
	var pl: Player = main.player
	var agisce: bool = pl.position.distance_to(_pos_prima) > 0.05 or pl.atk_t > 0.0 or pl.heavy_t > 0.0 or pl.dash_t > 0.0
	_pos_prima = pl.position
	for f in main.fx.get_children():
		agisce = agisce or f is PArrow
	quieto = 0.0 if agisce else quieto + dt
	var attesa := (t > t_porta + 2.0 and t_guardia == INF) or (t > t_cade + 5.0 and t_sala == INF)
	return attesa and quieto > FERMO


func _guardia(dt: float) -> void:
	guardia.hp = 9000.0      # l'armatura regge tutto: la abbatte solo il colpo da oltre le sbarre
	guardia.kb = Vector2.ZERO
	var pl: Vector2 = main.player.position
	if t_guardia == INF:
		if t_porta < INF and pl.x > 18.6 * 16.0:
			t_guardia = t
			_suono("roar")
		return
	if t >= t_cade:
		if main.enemies.has(guardia):
			main.enemies.erase(guardia)
			_abbattuta()
		return
	var d := pl - guardia.position
	guardia.set_meta("guarda", d.normalized())
	if guardia.tel > 0.0:
		guardia.tel = maxf(0.01, guardia.tel - dt)
	elif t - t_guardia > 0.7:
		if d.length() > 25.0:
			var meta := Vector2(clampf(pl.x, 18.8 * 16.0, 30.2 * 16.0), pl.y)
			main.move_body(guardia, (meta - guardia.position).limit_length(1.0) * 46.0 * dt, 5.0)
		if d.length() <= 30.0 or t - t_guardia > 14.0:
			guardia.tel = TELA
			t_cade = t + TELA


func _abbattuta() -> void:
	_suono("shot")
	_suono("kill")
	main.shake(4.0)
	main.burst(guardia.position, Color(0.75, 0.55, 1.0), 26, 80.0, 0.5)


## viene avanti, si ferma, guarda OLTRE le sbarre («siete in due»), picchia due volte, poi colpisce a morte
func _carceriere(dt: float) -> void:
	carceriere.hp = 9000.0
	carceriere.kb = Vector2.ZERO
	var pl: Player = main.player
	var d: Vector2 = pl.position - carceriere.position
	j_t += dt
	carceriere.set_meta("guarda", d.normalized())
	match j_passo:
		0:
			_insegui(d, 52.0, dt)
			if (d.length() < 66.0 and j_t > 0.8) or j_t > 5.0:
				_j(1)
		1:
			if j_t < 2.0:
				carceriere.set_meta("guarda", Vector2.DOWN)
			if j_t > 0.5 and not j_detto:
				j_detto = true
				t_due = t
				_di("IL CARCERIERE: SIETE IN DUE.", 2.6, true)
				_suono("roar")
			if j_t > 2.6:
				_j(2)
		2:
			if carceriere.tel > 0.0:
				carceriere.tel -= dt
				if carceriere.tel <= 0.0:
					carceriere.tel = 0.0
					_suono("slam")
					main.shake(4.0)
					if d.length() < 44.0:
						pl.hurt(minf(pl.max_hp * 0.28, maxf(0.0, pl.hp - 6.0)), d.normalized())
					j_n += 1
					_j(3 if j_n >= 2 else 4)
			else:
				_insegui(d, 74.0, dt)
				if d.length() < 34.0 or j_t > 2.2:
					carceriere.pattern = 0
					carceriere.tel = 0.7
		4:
			if j_t > 0.6:
				_j(2)
		3:      # l'ultimo colpo: arriva sempre
			if j_t < 0.6:
				return
			if carceriere.tel <= 0.0 and j_n < 3:
				j_n = 3
				carceriere.pattern = 2
				carceriere.tel = 0.85
				_suono("boss_jailer_scatto")
			elif carceriere.tel > 0.0:
				carceriere.tel -= dt
				if carceriere.tel <= 0.0:
					carceriere.tel = 0.0
					_j(5)
		5:
			main.hitstop_t = 0.05      # il tempo si addensa
			carceriere.lunge = 0.2
			carceriere.position = carceriere.position.move_toward(pl.position, 520.0 * dt)
			if d.length() < 17.0 or j_t > 1.2:
				t_fine = t


func _j(n: int) -> void:
	j_passo = n
	j_t = 0.0


func _insegui(d: Vector2, vel: float, dt: float) -> void:
	if d.length() > 24.0:
		main.move_body(carceriere, d.normalized() * vel * dt, 8.0)


## la sagoma del primo giro: sta alla leva, poi all'altezza della guardia, poi se ne va nel buio
func _ombra(dt: float) -> void:
	var meta_x := 17.6
	if t_guardia < INF:
		meta_x = guardia.position.x / 16.0
	elif t > t_porta + 1.0:
		meta_x = 24.0
	if t > t_cade + 0.7:
		meta_x = 47.0
	var dx := meta_x - ombra.position.x
	var va := absf(dx) > 0.15 and t < t_cade + 6.0
	ombra.visible = t < t_cade + 4.5
	if va:
		ombra.position.x = move_toward(ombra.position.x, meta_x, dt * 5.4)
		ombra.rotation.y = -PI * 0.5 * signf(dx)
	else:
		ombra.rotation.y = 0.0
	ombra.position.z = 20.7
	_mossa(ombra_ap, "cammina" if va else ("attacco" if t > t_cade - 0.35 and t < t_cade + 0.3 and ombra_ap.has_animation("attacco") else "fermo"))
	# il dardo che nessuno sa da dove venga
	var k := (t - (t_cade - 0.2)) / 0.2 if t_cade < INF else -1.0
	dardo.visible = k >= 0.0 and k < 1.0
	if dardo.visible:
		dardo.position = ombra.position.lerp(Vector3(guardia.position.x / 16.0, 0, guardia.position.y / 16.0), k) + Vector3(0, 0.9, 0)


func _mossa(ap: AnimationPlayer, nome: String) -> void:
	if ap != null and ap.has_animation(nome) and ap.assigned_animation != nome:
		ap.play(nome)


# ------------------------------------------------------------------ la registrazione
func _stato(e: Enemy) -> Array:
	return [e.position, e.get_meta("guarda", Vector2.DOWN), e.tel, e.lunge, e.pattern]


func _registra() -> void:
	var d: Dictionary = sk.dyn.get(main.player.get_instance_id(), {})
	if d.is_empty() or not is_instance_valid(d["node"]):
		return
	var n: Node3D = d["node"]
	var ap: AnimationPlayer = d.get("ap")
	var an := ""
	var pos_an := 0.0
	if ap != null and is_instance_valid(ap) and ap.is_playing():
		an = ap.current_animation
		pos_an = ap.current_animation_position
	var cp := PackedVector2Array()
	for f in main.fx.get_children():
		if f is PArrow and not f.is_queued_for_deletion():
			cp.append((f as PArrow).position)
	nastro.append({"t": t, "x": n.transform, "an": an, "ap": pos_an, "arma": str(d.get("arma", "")), "cp": cp, "p": main.player.position,
		"g": _stato(guardia), "j": _stato(carceriere)})


## rimette tutto cio' che sta sopra le sbarre com'era al tempo q (avanti, indietro, fermo)
func applica(q: float, fermo := false) -> void:
	if nastro.is_empty():
		return
	while _i < nastro.size() - 1 and float(nastro[_i + 1]["t"]) <= q:
		_i += 1
	while _i > 0 and float(nastro[_i]["t"]) > q:
		_i -= 1
	var a: Dictionary = nastro[_i]
	var b: Dictionary = nastro[mini(_i + 1, nastro.size() - 1)]
	var span := float(b["t"]) - float(a["t"])
	var k := clampf((q - float(a["t"])) / span, 0.0, 1.0) if span > 0.0 else 0.0
	eco.visible = true
	eco.transform = (a["x"] as Transform3D).interpolate_with(b["x"], k)
	if eco_ap != null and a["an"] != "" and eco_ap.has_animation(a["an"]):
		if eco_ap.assigned_animation != a["an"] or not eco_ap.is_playing():
			eco_ap.play(a["an"], 0.0)
			if str(a["an"]).begins_with("attacco") and fase == SECONDO:
				_suono("swing")
		eco_ap.speed_scale = 0.0
		if not fermo:
			eco_ap.seek(float(a["ap"]), true)
	if a["arma"] != eco_arma:
		eco_arma = a["arma"]
		if eco_arma == "" or eco.find_child("Arma_" + eco_arma, true, false) != null:
			for c in eco.find_children("Arma_*", "Node3D", true, false):
				(c as Node3D).visible = c.name == "Arma_" + eco_arma
	var cp: PackedVector2Array = a["cp"]
	for i in colpi.size():
		colpi[i].visible = i < cp.size()
		if i < cp.size():
			colpi[i].position = Vector3(cp[i].x / 16.0, 0.9, cp[i].y / 16.0)
	for c: Array in [[guardia, "g"], [carceriere, "j"]]:
		var e: Enemy = c[0]
		if not is_instance_valid(e):
			continue
		var sa: Array = a[c[1]]
		e.position = (sa[0] as Vector2).lerp(b[c[1]][0], k)
		e.set_meta("guarda", sa[1])
		e.tel = sa[2]
		e.lunge = sa[3]
		e.pattern = sa[4]
		e.kb = Vector2.ZERO
	_cose(q)


## porte, guardia a terra e cose rotte al tempo q
func _cose(q: float) -> void:
	(porte["PortaCella"] as Node3D).position.y = -1.8 * _giu(q, t_porta, 0.8)
	(porte["PortaSala"] as Node3D).position.y = -1.8 * minf(_giu(q, t_cade + 1.0, 0.8), 1.0 - _giu(q, t_sala, 0.22))
	var caduta := q >= t_cade
	guardia.visible = not caduta
	corpo.visible = caduta
	if caduta:
		var s := _giu(q, t_cade, 0.4)
		var g: Vector2 = guardia.get_meta("guarda", Vector2.LEFT)
		corpo.position = Vector3(guardia.position.x / 16.0, 0.1 * s, guardia.position.y / 16.0)
		corpo.rotation = Vector3(PI * 0.5 * s * s, atan2(-g.x, -g.y), 0.0)
	if fase == PRIMO:
		return
	for r: Dictionary in rompe:
		var c_e: bool = main.props.has(r["p"])
		if q >= float(r["t"]) and c_e:
			var p: Prop = r["p"]
			main.props.erase(p)
			main.block.erase(p.cell)
			main.burst(p.position, Color(0.45, 0.28, 0.18), 12, 55.0, 0.5)
			if fase == SECONDO:
				_suono("rottura_legno")
			p.queue_free()
		elif q < float(r["t"]) and not c_e:
			_rimetti(r)
			(r["p"] as Prop).breakable = false      # dal corridoio accanto non si rompe prima del tempo


func _giu(q: float, da: float, dura: float) -> float:
	return smoothstep(0.0, 1.0, clampf((q - da) / dura, 0.0, 1.0)) if da < INF else 0.0


# ------------------------------------------------------------------ morte e ritorno
func _muore() -> void:
	main.player.set_process(false)
	main.player.spr.visible = false
	for f in main.fx.get_children():
		if f is PArrow or f is Projectile:
			f.queue_free()
	for c in main.ents.get_children():      # gli istanti caduti dai barili non sono mai caduti
		if c is Pickup:
			c.queue_free()
	main.hud.visible = false
	ombra.visible = false
	dardo.visible = false
	testo.text = ""
	lampo.color = Color(1, 1, 1, 0.75)
	_suono("slam")
	_suono("death")
	main.shake(7.0)
	_i = nastro.size() - 1
	_a(MORTE)
	applica(t)


func _morte() -> void:
	applica(t_fine, true)
	if ft > 0.9:
		main.enemies.erase(guardia)
		_suono("rewind")
		_a(RITORNO)


func _durata_ritorno() -> float:
	return clampf(t_fine / 11.0, 4.5, 7.5)


## la partita appena giocata, al contrario
func _ritorno() -> void:
	var k := clampf(ft / _durata_ritorno(), 0.0, 1.0)
	t = t_fine * (1.0 - (k * k * (3.0 - 2.0 * k)))
	applica(t)
	main.player.position = Vector2(eco.position.x, eco.position.z) * 16.0
	if k >= 1.0:
		_suono("time_suck")
		_a(PASSAGGIO)


## torna disteso sulla paglia; la camera scende nel corridoio accanto: oltre le sbarre c'e' lui, e chi guarda e' l'ombra
func _passaggio() -> void:
	_segui_regia("passaggio", ft)
	_sdraiato(regia.sdraiato)
	main.player.position = _px("Risveglio").lerp(_px("RisveglioAccanto"), regia.scivola)
	main.player.face = Vector2.UP
	main.player.spr.visible = regia.eroe_visibile
	if ft < _durata("passaggio"):
		return
	basso = 0.0
	ombra.visible = false
	var pl: Player = main.player
	pl.position = _px("RisveglioAccanto")
	pl.face = Vector2.UP
	pl.hp = pl.max_hp
	pl.st = pl.max_st
	pl.mana = pl.max_mana
	pl.flasks = _fiale
	pl.souls = _anima
	pl.kb = Vector2.ZERO
	pl.atk_t = 0.0
	pl.heavy_t = 0.0
	pl.dash_t = 0.0
	pl.set_process(true)
	pl.spr.visible = true
	main.hud.visible = true
	if not main.enemies.has(guardia):
		main.enemies.append(guardia)
	for r: Dictionary in rompe:
		if main.props.has(r["p"]):
			(r["p"] as Prop).breakable = false
	t = 0.0
	_i = 0
	_a(SECONDO)


# ------------------------------------------------------------------ il secondo giro
func _azione() -> String:
	if fase != SECONDO:
		return ""
	var p: Vector2 = main.player.position / 16.0
	if not corre:
		return "SUSSURRA IL TUO NOME" if alza < 0.0 and p.y < 22.2 and absf(p.x - punti["Risveglio"].x) < 4.5 else ""
	if leva_t < 0.0 and p.distance_to(punti["Leva"] + Vector2(0, 0.8)) < 1.7:
		return "TIRA LA LEVA"
	return ""


func usa() -> void:
	match _azione():
		"SUSSURRA IL TUO NOME":
			_suono("evento_eco")
			_di("KILGORE...", 2.4)
			alza = 0.0
		"TIRA LA LEVA":
			leva_t = clock
			_suono("urto_metallo")
			main.shake(1.5)


func _secondo(dt: float) -> void:
	if Input.is_action_just_pressed("interact") and _azione() != "":
		usa()
	if not corre:
		if alza >= 0.0:
			alza += dt
			_sdraiato(1.0 - clampf((alza - 0.9) / 1.6, 0.0, 1.0))
			if alza > 2.6:
				corre = true
				t = 0.0
		else:
			_sdraiato(1.0)
			_cose(0.0)
			guardia.hp = 9000.0
		_vita_g = 9000.0
		return
	_colpo_alla_guardia()
	var fino := _trattieni()
	var prima := t
	# i tratti lunghi in cui non serve il giocatore corrono piu' in fretta
	passo = move_toward(passo, 1.9 if _prossimo() - t > 6.0 else 1.0, dt * 1.2)
	t = minf(t + dt * passo, maxf(fino, t))
	var fermo := t - prima < dt * 0.25
	trattenuto = trattenuto + dt if fermo else 0.0
	applica(t, fermo)
	if t > t_due - 0.6 and t < t_due + 1.6 and is_instance_valid(carceriere):      # stavolta si vede chi stava guardando
		carceriere.set_meta("guarda", (main.player.position - carceriere.position).normalized())
	if prima < t_due and t >= t_due:
		_di("IL CARCERIERE: SIETE IN DUE.", 2.6, true)
		_suono("roar")
	if prima < t_porta and t >= t_porta:
		_suono("porta_apre")
	if prima < t_cade and t >= t_cade:
		main.enemies.erase(guardia)
		_abbattuta()
	if prima < t_sala + 0.2 and t >= t_sala + 0.2:
		_suono("porta_chiude")
	if t_fine - t < 0.6 and t_fine - prima >= 0.6:
		_suono("boss_jailer_scatto")
	if t >= t_fine:
		_sparisce()


## il prossimo momento che il giocatore deve vedere a velocita' vera
func _prossimo() -> float:
	for q: float in [t_porta, t_guardia]:
		if t < q:
			return q
	if t < t_cade + 1.0:
		return t
	return t_sala if t < t_sala else t


## fin dove puo' arrivare il tempo registrato adesso
func _trattieni() -> float:
	var fino := t_fine
	if leva_t < 0.0:
		fino = minf(fino, t_porta - 0.02)
	if not colpita:
		fino = minf(fino, t_cade - 0.05)
	var dietro: float = eco.position.x - main.player.position.x / 16.0
	if dietro > 14.0 or (dietro > 8.0 and t > t_fine - 3.0):      # il giocatore e' rimasto indietro: lo si aspetta
		fino = t
	return fino


func _colpo_alla_guardia() -> void:
	if colpita or t >= t_cade:
		return
	if guardia.hp < _vita_g:
		if t > t_cade - TELA - 0.1:
			colpita = true
			_suono("hit")
		else:
			main.popup(guardia.position + Vector2(0, -22), "NON ANCORA", Color(0.8, 0.8, 0.9))
	guardia.hp = 9000.0
	_vita_g = 9000.0


## un istante prima del colpo l'altro Kilgore non c'e' piu': il Carceriere colpisce le sbarre e resta di spalle
func _sparisce() -> void:
	eco.visible = false
	for c in colpi:
		c.visible = false
	var dove := Vector2(eco.position.x, eco.position.z) * 16.0
	main.burst(dove, Color(0.6, 0.8, 1.0), 40, 60.0, 0.9)
	lampo.color = Color(0.7, 0.85, 1.0, 0.35)
	_suono("time_open")
	_suono("slam")
	main.shake(8.0)
	var vicino: Dictionary = sbarre[0]
	for s: Dictionary in sbarre:
		if s["x"] >= 32 and absf(s["x"] + 1.5 - dove.x / 16.0) < absf(vicino["x"] + 1.5 - dove.x / 16.0):
			vicino = s
	vicino["rotta"] = 0.0
	for i in 3:
		main.block.erase(Vector2i(int(vicino["x"]) + i, RIGA))
	main.burst(Vector2(vicino["x"] + 1.5, RIGA + 0.5) * 16.0, Color(0.6, 0.55, 0.5), 30, 90.0, 0.6)
	carceriere.set_meta("guarda", Vector2.UP)
	carceriere.tel = 0.0
	carceriere.lunge = 0.0
	carceriere.hp = 1.0
	for r: Dictionary in rompe:
		if main.props.has(r["p"]):
			(r["p"] as Prop).breakable = true
	var nuovo := _nemico("boss_jailer", "Carceriere")      # quello vero, con la sua vita e la sua testa
	nuovo.position = carceriere.position
	nuovo.set_meta("guarda", Vector2.UP)
	main.enemies.erase(carceriere)
	carceriere.queue_free()
	carceriere = nuovo
	_di("IL CARCERIERE: ...DOV'E'?", 2.4, true)
	_a(SCONTRO)


func _scontro(dt: float) -> void:
	for s: Dictionary in sbarre:
		if float(s["rotta"]) >= 0.0 and float(s["rotta"]) < 1.0:
			s["rotta"] = minf(1.0, float(s["rotta"]) + dt * 3.0)
			(s["n"] as Node3D).rotation.x = PI * 0.47 * float(s["rotta"]) * float(s["rotta"])
	if not is_instance_valid(carceriere) or carceriere.dying:
		main.say("LA PORTA E' APERTA")
		_a(FINE)
		return
	if carceriere.awake and carceriere.is_processing():
		return
	if ft > 3.0 or carceriere.last_hit_t > -50.0:      # tre secondi di spalle: si puo' colpire per primi
		carceriere.remove_meta("guarda")
		carceriere.awake = true
		carceriere.recover_t = maxf(carceriere.recover_t, 0.8)
		carceriere.set_process(true)


## chi cade contro il Carceriere riparte dal varco
func _ricomincia_scontro(dt: float) -> void:
	main.death_t = 9.0
	ft = ft if ft < 0.0 else -2.2
	ft = minf(ft + dt, 0.0)
	if ft < 0.0:
		return
	var pl: Player = main.player
	pl.position = Vector2(37.5, 22.0) * 16.0
	pl.hp = pl.max_hp
	pl.st = pl.max_st
	pl.flasks = pl.max_flasks
	if is_instance_valid(main.stain):      # gli istanti tornano con lui: e' lo stesso momento
		pl.souls = int(main.stain_data.get("souls", 0))
		pl.relics = main.stain_data.get("relics", {})
		main.stain.queue_free()
	main.stain = null
	main.stain_data = {}
	main.persist.erase("macchia")
	pl.kb = Vector2.ZERO
	pl.inv = 2.0
	pl.dash_t = 0.0
	pl.atk_t = 0.0
	pl.spr.visible = true
	var via := carceriere
	carceriere = _nemico("boss_jailer", "Carceriere")
	main.enemies.erase(via)
	via.queue_free()
	main.state = "play"
	_a(SCONTRO)


## vinto il Carceriere: qualcuno lo chiama dal buio, si volta e se ne va. Chi si avvicina non trova nessuno
func _fine() -> void:
	_segui_regia("saluto", ft)
	var o := Vector2(ombra.position.x, ombra.position.z)
	if o.distance_to(main.player.position / 16.0) < 3.0:
		via_ombra = true
	if via_ombra:
		ombra.visible = false
	if ft < _durata("saluto") or main.state != "play":
		return
	set_process(false)
	if not main.testing and not main.debug_prova:      # le prove non toccano le impostazioni
		main.settings["celle_viste"] = true
		main.save_settings()
	main.change_area("world")


# ------------------------------------------------------------------ camera e leva
func _leva_posa() -> void:
	var giu := 0.0
	if fase == PRIMO:
		giu = _giu(t, t_porta - 0.9, 0.5)
	elif fase in [MORTE, RITORNO]:
		giu = _giu(t, t_porta - 0.9, 0.5)
	elif leva_t >= 0.0:
		giu = _giu(clock, leva_t, 0.4)
	leva.rotation.x = lerpf(-0.6, 0.7, giu)


func _camera(s: W3DSkin, dt: float) -> void:
	var c := s.cam
	if _curva < 0.0:
		_curva = s.curve
	s.curve = 0.0
	var px: float = main.player.position.x / 16.0
	var pz: float = main.player.position.y / 16.0
	var meta_z := lerpf(17.4, pz, 0.25)
	var meta_h: float = s.cam_h
	if fase in [SECONDO, SCONTRO]:
		meta_z = lerpf(18.6, pz, 0.25)
		if fase == SECONDO and corre and eco.visible:      # tutti e due nell'inquadratura
			px = lerpf(px, clampf(eco.position.x, px - 9.0, px + 9.0), 0.5)
	elif fase == RITORNO:
		meta_h *= 1.12
	elif fase == FINE:
		px = lerpf(px, ombra.position.x, 0.6 * regia.verso_ombra)
	var k := 1.0 - exp(-dt * (9.0 if fase == RITORNO else 5.0))
	cam_x = lerpf(cam_x, px, k)
	cam_z = lerpf(cam_z, meta_z, k)
	cam_h = meta_h if cam_h <= 0.0 else lerpf(cam_h, meta_h, 1.0 - exp(-dt * 3.0))
	var alto := Transform3D(Basis.from_euler(Vector3(-PI * 0.5, 0, 0)), Vector3(cam_x, cam_h, cam_z))
	if basso > 0.0:
		var ca: Camera3D = regia.get_node("Camera")
		var q := ca.quaternion.slerp(alto.basis.get_rotation_quaternion(), smoothstep(0.0, 1.0, 1.0 - basso))
		alto = Transform3D(Basis(q), ca.position.lerp(alto.origin, pow(1.0 - basso, 1.6)))
	c.near = lerpf(2.0, 0.08, clampf(basso * 4.0, 0.0, 1.0))
	c.fov = lerpf(38.6, (regia.get_node("Camera") as Camera3D).fov, basso)
	c.transform = alto
	c.position += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * s.shake * 0.25
