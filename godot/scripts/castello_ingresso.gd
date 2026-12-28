class_name CastelloIngresso
extends RefCounted
## La porta di Castel Malora nel mondo: sul davanti del mastio del castello in rovina, l'unica finestra accesa del rudere.
## Dentro c'e' la scena scenes/aree/castello.tscn (castello.gd). Il castello sta dove lo mette il piano del mondo (cambia col seme).

const VEDE := 46.0 * 16.0          # da quanto si nota la finestra accesa
const DAVANTI := Vector2(0.0, -7.2)      # in celle, nelle misure del castello: davanti all'apertura del mastio

static var _p := Vector2.INF
static var _seme := -1
static var _libero := false
static var porta: Node3D
static var luce: OmniLight3D


## la posizione della porta (pixel), o INF se nel mondo non c'e' un castello
static func posto(m) -> Vector2:
	if _seme == int(m.world_seed) and _p != Vector2.INF:
		return _p
	_seme = int(m.world_seed)
	_p = Vector2.INF
	_libero = false
	for big: Dictionary in m.world_plan.get("large", []):
		if str(big["kind"]) == "castle_ruin":
			_p = (Vector2(big["pos"] as Vector2i) + Vector2(0.5, 0.5) + _gira(big, DAVANTI)) * 16.0
			break
	return _p


static func _gira(big: Dictionary, q: Vector2) -> Vector2:
	var v := Basis(Vector3.UP, float(big.get("yaw", 0.0))) * Vector3(q.x, 0.0, q.y)
	return Vector2(v.x, v.z)


static func aperto(m) -> bool:
	return not m.run_mode and Story.village_free(m) and ResourceLoader.exists(CastelMalora.SCENA)


## la missione si conosce passando vicino al castello
static func noto(m) -> bool:
	return m.persist.has(CastelMalora.KEY) and (m.persist[CastelMalora.KEY]["fatti"] as Dictionary).has("noto")


static var _riguarda := 0      # chi e' lontano ricontrolla ogni venti fotogrammi


static func step(m, _dt: float) -> void:
	if m.area == "world" and Engine.get_process_frames() < _riguarda:
		return
	if m.area != "world" or not aperto(m) or not (m.skin is W3DSkin):
		_via()
		return
	var p := posto(m)
	if p == Vector2.INF:
		return
	_manda(m)
	var d: float = m.player.position.distance_to(p)
	if d > VEDE:
		_riguarda = Engine.get_process_frames() + 20
		_via()
		return
	if not _libero and d < 30.0 * 16.0:      # adesso il castello e' costruito: ci si mette dove si puo' stare
		_libero = true
		_p = m.safe_spot(p)
		p = _p
		_via()
	if not noto(m) and m.state == "play" and not Story.urgent(m):
		CastelMalora.stato(m)["fatti"]["noto"] = true
		m.snd("evento_eco")
		m.say("NEL MASTIO DEL CASTELLO IN ROVINA C'E' UNA FINESTRA ACCESA")
		Journal.note(m, "CASTEL MALORA", "UN RUDERE SENZA TETTO, E DENTRO IL MASTIO UNA FINESTRA ACCESA. A VESPRA DICONO CHE LA FESTA DEL BARONE NON E' MAI FINITA.")
	_mostra(m, p)


## Atto III: dopo i tre sigilli l'anziano ne parla da se' (facoltativa: chi c'e' gia' stato non se lo sente dire)
static func _manda(m) -> void:
	if m.state != "play" or not Campaign.on(m) or Story.urgent(m) or m.persist.has("malora_mandato") or CastelMalora.fatto(m, "fine"):
		return
	var tappe: Array = Campaign.list()
	var i := Campaign.index(m)
	if i <= tappe.find(Campaign.find("a3_anziano")) or i > tappe.find(Campaign.find("a3_sanatorio")):
		return
	m.persist["malora_mandato"] = true
	CastelMalora.stato(m)["fatti"]["noto"] = true
	Campaign._elder_comes(m)
	StoryBeats.speak(m, "L'ANZIANO", "UN'ALTRA COSA, E POI TI LASCIO ANDARE. LO SPEZIALE CONTINUA A CHIEDERE SE SI PUO' NON MORIRE. A CASTEL MALORA UN BARONE HA FATTO LA STESSA DOMANDA, E QUALCUNO GLI HA RISPOSTO. NON SEI OBBLIGATO. MA SE CI VAI, GUARDA CHE COSA GLI E' COSTATO.")


static func azione(m) -> String:
	if _p == Vector2.INF or m.state != "play" or m.player.position.distance_to(_p) > 26.0 or not aperto(m):
		return ""
	if Story.urgent(m):
		return ""
	if Input.is_action_just_pressed("interact"):
		entra(m)
	return "ENTRA A CASTEL MALORA"


static func entra(m) -> void:
	m.returns[CastelMalora.AREA] = Vector2i((_p / 16.0).floor())
	m.snd("porta_apre")
	m.change_area(CastelMalora.AREA)


static func _via() -> void:
	if is_instance_valid(porta):
		porta.queue_free()
	porta = null


## un arco di pietra con la porta socchiusa e la luce della festa che esce
static func _mostra(m, p: Vector2) -> void:
	var sk: W3DSkin = m.skin
	if not is_instance_valid(porta):
		porta = Node3D.new()
		sk.vp.add_child(porta)
		var b := W3DBuilder.new()
		b.mat = W3DBuilder.M_ROCK
		var pt := Color(0.3, 0.29, 0.3)
		for s in [-1.0, 1.0]:
			for i in 5:
				b.box(Transform3D(Basis(Vector3.UP, 0.05 * (i % 2)), Vector3(s * 1.05, 0.28 + i * 0.54, 0)), Vector3(0.6 - 0.05 * (i % 2), 0.52, 0.8), pt * (0.85 + 0.08 * (i % 3)), 0.08)
		for i in 5:
			var a := PI * (i + 0.5) / 5.0
			b.box(Transform3D(Basis(Vector3.BACK, a - PI * 0.5), Vector3(cos(a) * 1.05, 2.75 + sin(a) * 0.7, 0)), Vector3(0.72, 0.5, 0.8), pt * (0.9 + 0.1 * (i % 2)), 0.08)
		b.mat = 0
		b.box(Transform3D(Basis.IDENTITY, Vector3(0, 1.45, -0.25)), Vector3(1.6, 2.9, 0.06), Color(1.0, 0.62, 0.26, 0.3), 0.0)
		b.mat = W3DBuilder.M_WOOD
		b.box(Transform3D(Basis(Vector3.UP, 0.9), Vector3(-0.55, 1.35, 0.35)), Vector3(0.95, 2.7, 0.14), Color(0.2, 0.11, 0.07), 0.08)
		b.box(Transform3D(Basis(Vector3.UP, -0.25), Vector3(0.45, 1.35, 0.05)), Vector3(0.85, 2.7, 0.14), Color(0.2, 0.11, 0.07), 0.08)
		var mi := MeshInstance3D.new()
		mi.mesh = b.mesh()
		mi.material_override = sk.mat
		porta.add_child(mi)
		luce = OmniLight3D.new()
		luce.light_color = Color(1.0, 0.66, 0.32)
		luce.light_energy = 3.2
		luce.omni_range = 7.0
		luce.position = Vector3(0, 1.6, 1.3)
		porta.add_child(luce)
	porta.position = Vector3(p.x / 16.0, 0.0, p.y / 16.0 - 1.1)
