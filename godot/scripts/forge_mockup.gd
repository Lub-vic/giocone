extends Node3D
## MOCKUP del terzo sigillo, IL COLPO AL DEPOSITO: scenes/forge/mockup.tscn, F6. Non e' collegato al gioco.
## Tre piani in discesa: la colata (rampino), le presse (magli a tempo, nastri verso la lava, manometri), il deposito
## (il tubo da seguire, il carburante). Poi la fuga in risalita per gli stessi piani, cambiati: la colata sale, le presse
## battono piu' svelte, il corridoio e' crollato e si passa col rampino da un gancio caduto. In cima il Debito: prima
## dall'alto (lancia rottami, si aprono tre valvole del vapore), poi il cuore in prima persona. Prima persona solo in tre
## momenti: manometri, tubo, cuore. Se ti prendono, il riavvolgimento torna indietro di qualche secondo da solo.
## WASD/frecce, SPAZIO (o A), R ricomincia. Con -- --foglio salva user://forge_mockup.png ed esce.

const PASSO := 4.2
const GANCIO := 7.0                # da quanto lontano si aggancia
const PARTENZA := Vector3(0, 0, 9.0)
# i piani: quota, fondo della sala (da dove sale la colata nella fuga) e velocita' della colata
const PIANI := [{"y": 0.0, "z0": -30.0, "vel": 2.3}, {"y": -8.0, "z0": -81.0, "vel": 1.6}, {"y": -16.0, "z0": -120.0, "vel": 2.0}]
const SCALE := {"Scala01": "Scala10", "Scala10": "Scala01", "Scala12": "Scala21", "Scala21": "Scala12"}
const BATTUTA := 2.4               # secondi fra due colpi di maglio (nella fuga 1.45)
const TIRO := 1.25                 # quanto vola un rottame del Debito

var fase := "andata"               # andata, manometri, tubo, fuga, debito_su, debito, fine
var piano := 0
var pos := PARTENZA
var verso := PI                    # dove guarda l'eroe (PI = verso il fondo)
var saracinesca := false
var aghi := 0                      # manometri fermati
var colpi := 0
var clock := 0.0
var colata := -30.0                # fin dove e' salita la colata durante la fuga, nel piano dove si e'
var volo := 0.0                    # > 0: appeso al rampino
var volo_da := Vector3.ZERO
var volo_a := Vector3.ZERO
var volo_g := Vector3.ZERO         # il palo a cui si e' agganciati
var scia: Array = []               # [posizione, colata, piano] per il riavvolgimento
var indietro := false
var mira := Vector2.ZERO           # contro il Debito
var lancio := 0.0
var _sale := 0.0                   # il Debito che emerge (prima persona)
var su := 0.0                      # il Debito che emerge (dall'alto)
var _scia_t := 0.0
var scala_via := ""                # la scala dove si e' appena arrivati: non riparte finche' non ci si allontana
var buio := 0.0                    # passaggio da un piano all'altro
var aperte := {}                   # valvole aperte contro il Debito
var tiri: Array = []               # rottami in volo: {"a", "da", "t", "n", "o"}
var tiro_t := 1.5

var muri: Array[Rect2] = []
var lave: Array[Rect2] = []
var magli: Array[Node3D] = []
var nastri: Array[Node3D] = []
var eroe: Node3D
var cam: Camera3D
var fune: MeshInstance3D
var uncino: Node3D
var onda: MeshInstance3D
var scritta: Label
var velo: ColorRect
var nebbia: Array[MeshInstance3D] = []
var ronde: Array = []
var bombola: MeshInstance3D
var rosso: StandardMaterial3D


func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.015, 0.015)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.4, 0.42)
	e.ambient_light_energy = 0.95
	e.glow_enabled = true
	env.environment = e
	add_child(env)
	eroe = (load("res://scenes/personaggi/eroe.tscn") as PackedScene).instantiate()
	add_child(eroe)
	var torcia := OmniLight3D.new()
	torcia.light_color = Color(1.0, 0.85, 0.65)
	torcia.omni_range = 4.0
	torcia.light_energy = 0.9
	torcia.position = Vector3(0, 2.0, 0)
	eroe.add_child(torcia)
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.62, 0.5, 0.32)
	fune = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.035
	c.bottom_radius = 0.035
	c.height = 1.0
	fune.mesh = c
	fune.material_override = mt
	add_child(fune)
	uncino = (load(RampinoUncino.SCENA) as PackedScene).instantiate()
	add_child(uncino)
	onda = MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(18, 0.5, 1)
	onda.mesh = b
	onda.material_override = ($Canale as MeshInstance3D).material_override
	add_child(onda)
	bombola = MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.17
	bm.bottom_radius = 0.17
	bm.height = 0.6
	bombola.mesh = bm
	bombola.material_override = ($Deposito/Carburante as MeshInstance3D).material_override
	add_child(bombola)
	rosso = StandardMaterial3D.new()
	rosso.albedo_color = Color(1.0, 0.12, 0.08)
	rosso.emission_enabled = true
	rosso.emission = rosso.albedo_color
	rosso.emission_energy_multiplier = 1.5
	for i in 16:      # gli sbuffi di brina che corrono sul tubo vero
		var n := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.11
		s.height = 0.22
		n.mesh = s
		n.material_override = ($Deposito/Carburante as MeshInstance3D).material_override
		add_child(n)
		nebbia.append(n)
	# i fonditori di ronda (segnaposto): due al primo piano, tre alle presse, uno al deposito
	for via in [[Vector3(-7, 0, -4), Vector3(6, 0, -4)], [Vector3(7, 0, -11), Vector3(-7, 0, -11)],
			[Vector3(-8, -8, -43), Vector3(8, -8, -43)], [Vector3(-7, -8, -69.5), Vector3(7, -8, -69.5)], [Vector3(7, -8, -73.5), Vector3(-7, -8, -73.5)],
			[Vector3(7, -16, -118), Vector3(-7, -16, -118)]]:
		var g: Node3D = (load("res://scenes/personaggi/ghoul.tscn") as PackedScene).instantiate()
		add_child(g)
		ronde.append({"n": g, "a": via[0], "b": via[1]})
	for n in get_children():
		if str(n.name).begins_with("Maglio"):
			magli.append(n)
		elif str(n.name).begins_with("Nastro"):
			nastri.append(n)
	var cl := CanvasLayer.new()
	add_child(cl)
	velo = ColorRect.new()
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	velo.color = Color(0.35, 0.6, 0.9, 0.0)
	cl.add_child(velo)
	scritta = Label.new()
	scritta.position = Vector2(12, 8)
	cl.add_child(scritta)
	_muri()
	_mostra()
	if OS.get_cmdline_user_args().has("--foglio"):
		set_process(false)
		_foglio()


# ------------------------------------------------------------------ piani, muri, lava
func _piano_di(y: float) -> int:
	var best := 0
	for i in PIANI.size():
		if absf(float(PIANI[i]["y"]) - y) < absf(float(PIANI[best]["y"]) - y):
			best = i
	return best


func _qui(n: Node3D) -> bool:
	return _piano_di(n.position.y) == piano


## alcune cose esistono solo all'andata o solo nella fuga (il crollo, i ganci caduti)
func _esiste(n: Node) -> bool:
	var in_fuga := fase == "fuga"
	if n.has_meta("solo_fuga") and not in_fuga:
		return false
	if n.has_meta("solo_andata") and in_fuga:
		return false
	return true


func _rett(n: MeshInstance3D, cresci: float) -> Rect2:
	var s: Vector3 = (n.mesh as BoxMesh).size
	return Rect2(n.position.x - s.x * 0.5, n.position.z - s.z * 0.5, s.x, s.z).grow(cresci)


func _muri() -> void:
	muri.clear()
	lave.clear()
	for n in get_children():
		if n.has_meta("solo_fuga") or n.has_meta("solo_andata"):
			(n as Node3D).visible = _esiste(n)
		if not (n is MeshInstance3D and (n.mesh is BoxMesh)) or not _qui(n) or not _esiste(n):
			continue
		var nome := str(n.name)
		if nome.begins_with("Muro") and not (saracinesca and nome.begins_with("MuroSaracinesca")):
			muri.append(_rett(n, 0.3))
		elif nome.begins_with("Canale"):
			lave.append(_rett(n, 0.05))


func _in_lava(p: Vector3) -> bool:
	for l in lave:
		if l.has_point(Vector2(p.x, p.z)):
			return true
	return false


func _libero(p: Vector3) -> bool:
	if _in_lava(p):           # la colata: si passa solo col rampino
		return false
	for m in muri:
		if m.has_point(Vector2(p.x, p.z)):
			return false
	return true


func _piatta(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _lava_fra(a: Vector3, b: Vector3) -> bool:
	for i in range(1, 10):
		if _in_lava(a.lerp(b, i / 10.0)):
			return true
	return false


func _y() -> float:
	return float(PIANI[piano]["y"])


# ------------------------------------------------------------------ il giro
func _asse(neg: Key, piu: Key, a: String, b: String) -> float:
	var v := Input.get_axis(a, b)
	if Input.is_physical_key_pressed(neg):
		v = -1.0
	elif Input.is_physical_key_pressed(piu):
		v = 1.0
	return v


func _process(dt: float) -> void:
	clock += dt
	buio = maxf(0.0, buio - dt * 1.6)
	if Input.is_physical_key_pressed(KEY_R):
		get_tree().reload_current_scene()
		return
	var lato := _asse(KEY_A, KEY_D, "ui_left", "ui_right")
	var avanti := _asse(KEY_S, KEY_W, "ui_down", "ui_up")
	var tasto := Input.is_action_just_pressed("ui_accept")
	if indietro:
		_riavvolgi(dt)
	elif volo > 0.0:
		volo = maxf(0.0, volo - dt * 1.7)
		var k := 1.0 - volo
		pos = volo_da.lerp(volo_a, k) + Vector3(0, sin(k * PI) * 1.6, 0)
		if volo <= 0.0:
			pos.y = _y()
	else:
		match fase:
			"andata", "fuga":
				_cammina(Vector3(lato, 0, -avanti), dt)
				_nastri(dt)
				_presse()
				_ronde_e_colata(dt)
				_scale()
				if tasto:
					_azione()
			"manometri":
				if tasto:
					_ferma_ago()
				elif avanti < 0.0:
					fase = "andata"
			"tubo":
				verso -= lato * 2.2 * dt
				_passo(Vector3(sin(verso), 0, cos(verso)) * avanti * PASSO * 0.7 * dt)
				if _piatta(pos, ($Deposito as Node3D).position + Vector3(0, 0, 1.4)) < 2.0:
					fase = "andata"
					verso = PI
			"debito_su":
				_cammina(Vector3(lato, 0, -avanti), dt)
				_registra(dt)
				_contro_il_debito_su(dt)
				if tasto:
					_azione()
			"debito":
				_contro_il_debito(lato, avanti, tasto, dt)
	_mostra()


func _passo(d: Vector3) -> void:
	for asse in [Vector3(d.x, 0, 0), Vector3(0, 0, d.z)]:
		if _libero(pos + asse):
			pos += asse


func _cammina(d: Vector3, dt: float) -> void:
	if d.length() > 0.1:
		d = d.normalized()
		verso = atan2(d.x, d.z)
		_passo(d * PASSO * dt)


## cio' che SPAZIO fa da dove si e'
func _cosa() -> String:
	if fase == "debito_su":
		for i in 3:
			var v := get_node("Valvola%d" % i) as Node3D
			if not aperte.has(v.name) and _piatta(pos, v.position) < 1.5:
				return "valvola " + str(v.name)
		return ""
	var meglio := ""
	var vicino := GANCIO
	for g in get_children():
		if not str(g.name).begins_with("Gancio") or not _qui(g) or not _esiste(g):
			continue
		var d := _piatta(pos, g.position)
		if d < vicino and _lava_fra(pos, g.position):
			vicino = d
			meglio = "gancio " + str(g.name)
	if meglio != "":
		return meglio
	if fase == "andata":
		var quadro := $Manometri as Node3D
		if not saracinesca and _qui(quadro) and _piatta(pos, quadro.position) < 2.4:
			return "manometri"
		var inizio: Vector3 = ($Tubo as Path3D).curve.get_point_position(0)
		if piano == 2 and _piatta(pos, inizio) < 1.6:
			return "tubo"
		var dep := $Deposito as Node3D
		if _qui(dep) and _piatta(pos, dep.position) < 3.0:
			return "ruba"
	return ""


func _azione() -> void:
	var cosa := _cosa()
	if cosa.begins_with("gancio"):
		var g := get_node(cosa.get_slice(" ", 1)) as Node3D
		var dir := Vector3(g.position.x - pos.x, 0, g.position.z - pos.z).normalized()
		volo = 1.0
		volo_da = pos
		volo_g = g.position
		volo_a = Vector3(g.position.x, _y(), g.position.z) + dir * 0.9
		if not _libero(volo_a):
			volo_a = Vector3(g.position.x, _y(), g.position.z)
		verso = atan2(dir.x, dir.z)
	elif cosa.begins_with("valvola"):
		var v := get_node(cosa.get_slice(" ", 1)) as Node3D
		aperte[v.name] = true
		if aperte.size() >= 3:
			_svuota_tiri()
			fase = "debito"
			colpi = 0
			_sale = 0.0
	elif cosa == "manometri":
		fase = "manometri"
	elif cosa == "tubo":
		fase = "tubo"
		verso = PI
	elif cosa == "ruba":
		fase = "fuga"
		colata = float(PIANI[piano]["z0"]) - 3.0
		scia.clear()
		_muri()


## le scale: nella fuga si puo' solo salire
func _scale() -> void:
	if scala_via != "" and _piatta(pos, (get_node(scala_via) as Node3D).position) > 1.6:
		scala_via = ""
	for nome: String in SCALE:
		var s := get_node(nome) as Node3D
		if nome == scala_via or not _qui(s) or _piatta(pos, s.position) > 0.9:
			continue
		var dove := get_node(SCALE[nome]) as Node3D
		var verso_piano := _piano_di(dove.position.y)
		if fase == "fuga" and verso_piano > piano:
			continue
		piano = verso_piano
		pos = dove.position + (dove.get_meta("uscita", Vector3.ZERO) as Vector3)
		pos.y = _y()
		scala_via = str(dove.name)
		buio = 0.8
		if fase == "fuga":
			colata = float(PIANI[piano]["z0"]) - 3.0
		_muri()
		return


func _ago(i: int) -> float:
	return sin(clock * (1.6 + 0.55 * i) + i * 2.0) * 2.2


func _ferma_ago() -> void:
	if absf(_ago(aghi)) < 0.32:
		aghi += 1
		if aghi >= 3:
			saracinesca = true
			var s := $MuroSaracinesca as Node3D
			s.position.y = float(PIANI[_piano_di(s.position.y)]["y"]) - 1.6
			_muri()
			fase = "andata"
	else:
		aghi = 0          # la pressione scappa: da capo


# ------------------------------------------------------------------ presse e nastri
## a che punto e' il maglio i: 0 alzato, 1 battuto (e pericoloso)
func _maglio(i: int) -> float:
	var per := 1.45 if fase == "fuga" else BATTUTA
	var k := fposmod(clock / per + i * 0.33, 1.0)
	if k < 0.5:
		return 0.0
	if k < 0.56:
		return (k - 0.5) / 0.06
	if k < 0.75:
		return 1.0
	return 1.0 - (k - 0.75) / 0.25


func _presse() -> void:
	for i in magli.size():
		var m := magli[i]
		if not _qui(m) or _maglio(i) < 0.85:
			continue
		var p: Vector2 = m.get_meta("pianta", Vector2(6, 2))
		if Rect2(m.position.x - p.x * 0.5, m.position.z - p.y * 0.5, p.x, p.y).grow(0.25).has_point(Vector2(pos.x, pos.z)):
			indietro = true


func _nastri(dt: float) -> void:
	for n in nastri:
		if not _qui(n):
			continue
		var p: Vector2 = n.get_meta("pianta", Vector2(15, 3))
		if not Rect2(n.position.x - p.x * 0.5, n.position.z - p.y * 0.5, p.x, p.y).has_point(Vector2(pos.x, pos.z)):
			continue
		var dopo := pos + (n.get_meta("spinta", Vector3.ZERO) as Vector3) * dt * (1.4 if fase == "fuga" else 1.0)
		if _in_lava(dopo):
			indietro = true
		elif _libero(dopo):
			pos = dopo


# ------------------------------------------------------------------ ronde, colata, riavvolgimento
func _ronde_e_colata(dt: float) -> void:
	var lento := 0.24 if fase == "fuga" else 0.17
	for r in ronde:
		var k := pingpong(clock * lento, 1.0)
		var n: Node3D = r["n"]
		n.position = (r["a"] as Vector3).lerp(r["b"], k)
		var dove: Vector3 = (r["b"] as Vector3) - (r["a"] as Vector3)
		n.rotation.y = atan2(dove.x, dove.z) + (0.0 if fposmod(clock * lento, 2.0) < 1.0 else PI)
		if _qui(n) and _piatta(n.position, pos) < 0.9:
			indietro = true
	if fase == "fuga":
		colata += dt * float(PIANI[piano]["vel"])
		if pos.z < colata + 0.5:
			indietro = true
		if piano == 0 and pos.z > 8.0:
			fase = "debito_su"
			su = 0.0
			tiro_t = 1.5
			aperte.clear()
			_muri()
			return
	_registra(dt)


func _registra(dt: float) -> void:
	_scia_t += dt
	if _scia_t > 0.1:
		_scia_t = 0.0
		scia.append([pos, colata, piano])
		if scia.size() > 45:
			scia.pop_front()


## visto, schiacciato o raggiunto: il tempo torna indietro da solo
func _riavvolgi(_dt: float) -> void:
	velo.color = Color(0.35, 0.6, 0.9, 0.3)
	_svuota_tiri()
	for i in 2:
		if scia.size() > 1:
			var s: Array = scia.pop_back()
			pos = s[0]
			colata = s[1]
			if int(s[2]) != piano:
				piano = int(s[2])
				_muri()
	if scia.size() <= 1:
		indietro = false
		velo.color.a = 0.0
		scia.clear()
		if fase == "fuga":
			colata -= 6.0
		clock += 2.5          # le ronde e le presse sono altrove


# ------------------------------------------------------------------ il Debito
## dall'alto: emerge dalla colata e lancia rottami dove stai andando; le valvole aperte lo fanno sprofondare
func _contro_il_debito_su(dt: float) -> void:
	su = minf(su + dt * 0.5, 1.0)
	tiro_t -= dt
	if tiro_t <= 0.0 and su >= 1.0:
		tiro_t = 1.9 - aperte.size() * 0.3
		var a := pos + Vector3(sin(verso), 0, cos(verso)) * 1.2
		a.x = clampf(a.x, -8.5, 8.5)
		a.z = clampf(a.z, 4.6, 11.6)
		_lancia(a)
	for t in tiri.duplicate():
		t["t"] = float(t["t"]) + dt
		var k := float(t["t"]) / TIRO
		(t["n"] as Node3D).position = (t["da"] as Vector3).lerp(t["a"], k) + Vector3(0, sin(k * PI) * 4.0, 0)
		(t["n"] as Node3D).rotation = Vector3(k * 9.0, k * 5.0, 0)
		(t["o"] as Node3D).scale = Vector3.ONE * lerpf(1.6, 1.0, k)
		if k >= 1.0:
			if _piatta(pos, t["a"]) < 1.2:
				indietro = true
			(t["n"] as Node).queue_free()
			(t["o"] as Node).queue_free()
			tiri.erase(t)


func _lancia(a: Vector3) -> void:
	var o := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 1.0
	tor.outer_radius = 1.2
	o.mesh = tor
	o.material_override = rosso
	o.position = a + Vector3(0, 0.05, 0)
	add_child(o)
	var n := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(0.9, 0.25, 0.4)
	n.mesh = bx
	n.material_override = ($Debito/Rottame0 as MeshInstance3D).material_override
	add_child(n)
	var mano := ($Debito as Node3D).position + Vector3(2.5 if a.x > 0.0 else -2.5, 4.0, 0.5)
	tiri.append({"a": a, "da": mano, "t": 0.0, "n": n, "o": o})


func _svuota_tiri() -> void:
	for t in tiri:
		(t["n"] as Node).queue_free()
		(t["o"] as Node).queue_free()
	tiri.clear()


func _contro_il_debito(lato: float, avanti: float, tasto: bool, dt: float) -> void:
	_sale = minf(_sale + dt * 0.5, 1.0)
	mira = (mira + Vector2(lato, avanti) * 1.1 * dt).clamp(Vector2(-0.9, -0.6), Vector2(0.9, 0.9))
	lancio = maxf(0.0, lancio - dt * 2.5)
	if tasto and _sale >= 1.0 and lancio <= 0.0:
		lancio = 1.0
		var cuore: Vector3 = ($Debito/Cuore as Node3D).global_position
		var da := cam.global_position
		var d := -cam.global_basis.z
		if (da + d * da.distance_to(cuore)).distance_to(cuore) < 0.65:
			colpi += 1
			if colpi >= 3:
				fase = "fine"


# ------------------------------------------------------------------ la vista
func _mostra() -> void:
	eroe.position = pos
	eroe.rotation.y = verso
	var fp := fase in ["manometri", "tubo", "debito"]
	eroe.visible = not fp
	var debito: Node3D = $Debito
	debito.visible = fase in ["debito_su", "debito"]
	var alto := lerpf(-7.0, -0.6, _sale) if fase == "debito" else lerpf(-7.0, -2.2, su) - aperte.size() * 0.8
	debito.position = Vector3(sin(clock * 0.7) * 0.7, alto, 2.0)
	debito.rotation.z = sin(clock * 1.1) * 0.05
	var cuore: Node3D = $Debito/Cuore
	cuore.position.x = sin(clock * 1.7) * 0.8
	cuore.scale = Vector3.ONE * (1.0 + 0.15 * sin(clock * 5.0))
	cam.fov = 50.0
	match fase:
		"manometri":
			var q := ($Manometri as Node3D).position
			cam.look_at_from_position(q + Vector3(0, 1.3, 2.7), q + Vector3(0, 1.15, 0))
		"tubo":
			cam.fov = 70.0
			var occhi := pos + Vector3(0, 1.25, 0)
			cam.look_at_from_position(occhi, occhi + Vector3(sin(verso), -0.3, cos(verso)))
		"debito":
			cam.fov = 62.0
			var occhi := pos + Vector3(0, 1.4, 0)
			cam.look_at_from_position(occhi, Vector3(mira.x * 3.0, 2.6 + mira.y * 3.0, 2.0))
		"debito_su":
			cam.look_at_from_position(pos + Vector3(0, 14.0, 9.0), Vector3(pos.x * 0.5, 0.0, 5.0))
		_:
			cam.look_at_from_position(pos + Vector3(0, 11.0, 6.5), pos + Vector3(0, 0, -1.2))
	for i in 3:
		var g := get_node("Manometri/Orologio%d" % i)
		(g.get_node("Ago") as Node3D).rotation.z = 0.0 if i < aghi or saracinesca else (_ago(i) if i == aghi else _ago(i) * 0.3 + 1.6)
		var acceso := i < aghi or saracinesca
		var spia := g.get_node("Spia") as MeshInstance3D
		spia.scale = Vector3.ONE * (1.6 if acceso else (1.0 + 0.3 * sin(clock * 6.0) if i == aghi else 1.0))
		spia.material_override = _spia(acceso)
	for i in 3:
		var v := get_node("Valvola%d" % i) as Node3D
		var aperta := aperte.has(v.name)
		(v.get_node("Spia") as MeshInstance3D).material_override = _spia(aperta)
		(v.get_node("Volano") as Node3D).rotation.y = clock * 6.0 if aperta else 0.0
	for i in magli.size():
		(magli[i].get_node("Testa") as Node3D).position.y = lerpf(2.8, 0.65, _maglio(i))
	for n in nastri:
		var spinta: float = (n.get_meta("spinta", Vector3.ZERO) as Vector3).x
		for k in 12:
			var riga := n.get_node("Riga%d" % k) as Node3D
			riga.position.x = fposmod(k * 1.25 + clock * spinta, 15.0) - 7.5
	# la brina corre verso il deposito
	var curva: Curve3D = ($Tubo as Path3D).curve
	for i in nebbia.size():
		var d := fposmod(clock * 2.0 + curva.get_baked_length() * i / nebbia.size(), curva.get_baked_length())
		nebbia[i].position = curva.sample_baked(d) + Vector3(0, 0.14 + 0.05 * sin(clock * 8.0 + i), 0)
		nebbia[i].scale = Vector3.ONE * (0.6 + 0.4 * sin(clock * 5.0 + i * 2.0))
	onda.visible = fase == "fuga"
	var z0 := float(PIANI[piano]["z0"])
	onda.scale.z = maxf(colata - z0, 0.01)
	onda.position = Vector3(0, _y() - 0.02, (colata + z0) * 0.5)
	var preso := fase in ["fuga", "debito_su", "debito", "fine"]
	($Deposito/Carburante as Node3D).visible = not preso
	bombola.visible = preso and not fp
	bombola.position = pos + Vector3(-sin(verso) * 0.35, 0.8, -cos(verso) * 0.35)
	for r in ronde:
		(r["n"] as Node3D).visible = not fase in ["debito_su", "debito", "fine"]
	# il rampino: teso verso il palo, o lanciato al cuore
	var teso := volo > 0.0 or lancio > 0.0
	fune.visible = teso
	uncino.visible = teso
	if teso:
		var da := pos + Vector3(0, 0.9, 0)
		var a := volo_g + Vector3(0, 2.3, 0)
		if volo <= 0.0:
			var dritto := -cam.global_basis.z
			da = cam.global_position + Vector3(0.25, -0.35, -0.3)
			a = da.lerp(cam.global_position + dritto * 7.5, sin(lancio * PI * 0.5))
		var t := RampinoUncino.verso(da, a)
		fune.transform = Transform3D(t.basis.scaled_local(Vector3(1, da.distance_to(a), 1)), t.origin)
		uncino.transform = Transform3D(t.basis, a)
	if not indietro:
		velo.color = Color(0, 0, 0, buio)
	var cosa := _cosa() if not fp and volo <= 0.0 else ""
	var testi := {"andata": "Piano %d di 3. Rubare il carburante del tempo. (R ricomincia)" % (piano + 1),
		"manometri": "SPAZIO: ferma l'ago sul verde. S: lascia.",
		"tubo": "Segui il tubo con la brina. A/D gira, W avanti.",
		"fuga": "LA COLATA SALE. Risali fino all'ingresso. Piano %d di 3." % (piano + 1),
		"debito_su": "IL DEBITO SI ALZA. Apri le tre valvole del vapore, evita i rottami.  %d / 3" % aperte.size(),
		"debito": "Mira al cuore, SPAZIO lancia.  %d / 3" % colpi, "fine": "Sigillo rotto. R ricomincia."}
	var aiuto := str(testi[fase])
	if cosa != "":
		var nomi := {"manometri": "manometri", "tubo": "segui il tubo", "ruba": "stacca la bombola"}
		aiuto += "\nSPAZIO: " + ("rampino" if cosa.begins_with("gancio") else ("apri la valvola" if cosa.begins_with("valvola") else str(nomi[cosa])))
	scritta.text = "TORNI INDIETRO..." if indietro else aiuto


func _spia(acceso: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 1.0, 0.4) if acceso else Color(0.25, 0.04, 0.03)
	m.emission_enabled = acceso
	m.emission = m.albedo_color
	return m


# ------------------------------------------------------------------ il foglio degli scatti
func _vai(f: String, p: int, dove: Vector3) -> void:
	fase = f
	piano = p
	pos = dove
	pos.y = _y()
	_muri()


func _foglio() -> void:
	var scatti := [
		func(): _vai("andata", 0, Vector3(0, 0, 5.6)),
		func():
			_vai("andata", 1, Vector3(-3.45, 0, -44.2))
			clock = BATTUTA * 0.6,          # il primo maglio ha appena battuto
		func(): _vai("andata", 1, Vector3(1.0, 0, -59.0)),
		func():
			_vai("manometri", 1, Vector3(-6, 0, -74.5))
			aghi = 1,
		func():
			saracinesca = true
			($MuroSaracinesca as Node3D).position.y = -8.0 - 1.6
			_vai("tubo", 2, Vector3(-3, 0, -102.0))
			verso = PI,
		func():
			_vai("fuga", 2, Vector3(1.5, 0, -112.0))
			colata = -117.5,
		func():
			_vai("fuga", 1, Vector3(4.5, 0, -54.2))
			colata = -62.0,
		func():
			_vai("debito_su", 0, Vector3(2.0, 0, 8.5))
			su = 1.0
			aperte = {"Valvola0": true}
			_lancia(Vector3(3.0, 0, 9.0))
			tiri[0]["t"] = TIRO * 0.55
			_contro_il_debito_su(0.0),
		func():
			_svuota_tiri()
			_vai("debito", 0, Vector3(0, 0, 9.5))
			_sale = 1.0
			mira = Vector2(0.0, 0.1),
	]
	var out := Image.create(1280, 1800, false, Image.FORMAT_RGBA8)
	for i in scatti.size():
		clock = 1.0 + i
		(scatti[i] as Callable).call()
		_mostra()
		for k in 6:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.resize(640, 360)
		img.convert(Image.FORMAT_RGBA8)
		out.blit_rect(img, Rect2i(0, 0, 640, 360), Vector2i((i % 2) * 640, (i / 2) * 360))
	out.save_png("user://forge_mockup.png")
	print("FORGE FOGLI OK")
	get_tree().quit()
