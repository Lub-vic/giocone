extends Control
## IL LABORATORIO DELLE FIGURE INQUIETANTI: schiena, braccia, testa, naso, occhi e sagoma di ogni figura, con la luce
## del gioco. SALVA scrive data/inquieti.json e rifa' scenes/personaggi/inquieti/<nome>.tscn, che il gioco usa dal
## prossimo avvio. Colori, cappelli e armi si cambiano nel laboratorio normale (che aggiorna anche queste).
## Si avvia con Laboratorio_Inquieti.bat o, nell'editor, aprendo scenes/laboratorio/laboratorio_inquieti.tscn (F6).
## Mouse: trascina sulla figura per girarla, rotella per avvicinarti. Ctrl+Z annulla, Ctrl+S salva.

const FONDO := Color(0.2, 0.21, 0.24)
## chiave, etichetta, minimo, massimo, passo
const CURSORI := [
	["curva", "SCHIENA CURVA", 0.0, 0.5, 0.01], ["gobba", "GOBBA", 0.0, 0.3, 0.01], ["sbieco", "PENDE DI LATO", -0.2, 0.2, 0.01],
	["alto", "BUSTO ALLUNGATO", 0.8, 1.5, 0.01], ["w", "LARGHEZZA", 0.4, 2.4, 0.02], ["braccia", "BRACCIA LUNGHE", 1.0, 2.0, 0.05],
	["collo", "TESTA PROTESA", 0.0, 0.2, 0.005], ["testa_avanti", "TESTA CHINATA", -0.4, 0.6, 0.01], ["testa_storta", "TESTA PIEGATA", -0.6, 0.6, 0.01],
	["occhio_sx", "ORBITA GRANDE", 0.8, 3.2, 0.05], ["occhio_dx", "ORBITA PICCOLA", 0.8, 3.2, 0.05], ["luce", "PUNTINO DI LUCE", 0.0, 2.0, 0.05],
	["tronco_orlo", "TRONCO: ORLO", 0.4, 2.0, 0.02], ["tronco_pancia", "TRONCO: PANCIA", 0.4, 2.0, 0.02], ["tronco_spalle", "TRONCO: SPALLE", 0.4, 2.4, 0.02],
]
const VISTE := ["DI TRE QUARTI", "DI PROFILO", "DI FRONTE", "DALL'ALTO"]

var fab = load("res://scripts/fabbrica_inquieta.gd").new()
var ricette := {}
var nome := ""
var mie := {}              # le regolazioni del personaggio scelto (solo le voci toccate)
var storia: Array = []
var cambiato := false
var originale := false
var riempio := false       # sto scrivendo nei controlli: non sono modifiche

var lista: ItemList
var filtro: LineEdit
var titolo: Label
var stato: Label
var cursori := {}
var numeri := {}
var naso: OptionButton
var mento: CheckBox
var vp: SubViewport
var stage: Node3D
var fig: Node3D
var cam: Camera3D
var yaw := 0.6
var zoom := 1.0
var vista := 0
var mossa := "fermo"
var trascina := false
var rifai_t := -1.0


func _ready() -> void:
	ricette = FabbricaPersonaggi.ricette()
	RenderingServer.global_shader_parameter_set("disegno_inquieto", 1.0)
	RenderingServer.global_shader_parameter_set("disegno_contorno", 0.0)
	# il gioco disegna a 480x270 e ingrandisce: il laboratorio no, usa la finestra vera
	var win := get_window()
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	if win.mode == Window.MODE_WINDOWED:
		win.size = Vector2i(1400, 820)
		win.move_to_center()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	win.title = "Temporama - Laboratorio delle figure inquietanti"
	_costruisci_ui()
	_riempi_lista("")
	if lista.item_count > 0:
		lista.select(0)
		_scegli(lista.get_item_text(0))


func _bottone(t: String, dove: Control, fn: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.pressed.connect(fn)
	dove.add_child(b)
	return b


func _costruisci_ui() -> void:
	var sfondo := ColorRect.new()
	sfondo.color = FONDO
	sfondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(sfondo)
	var riga := HBoxContainer.new()
	riga.set_anchors_preset(Control.PRESET_FULL_RECT)
	riga.offset_left = 8
	riga.offset_top = 8
	riga.offset_right = -8
	riga.offset_bottom = -8
	add_child(riga)
	# elenco
	var sx := VBoxContainer.new()
	sx.custom_minimum_size.x = 210
	riga.add_child(sx)
	filtro = LineEdit.new()
	filtro.placeholder_text = "cerca..."
	filtro.text_changed.connect(_riempi_lista)
	sx.add_child(filtro)
	lista = ItemList.new()
	lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lista.item_selected.connect(func(i: int) -> void: _scegli(lista.get_item_text(i)))
	sx.add_child(lista)
	# figura
	var centro := VBoxContainer.new()
	centro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(centro)
	titolo = Label.new()
	centro.add_child(titolo)
	var vpc := SubViewportContainer.new()
	vpc.stretch = true
	vpc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vpc.gui_input.connect(_su_figura)
	centro.add_child(vpc)
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vpc.add_child(vp)
	stage = Node3D.new()
	vp.add_child(stage)
	cam = Camera3D.new()
	cam.fov = 28
	vp.add_child(cam)
	cam.current = true
	var sotto := HBoxContainer.new()
	centro.add_child(sotto)
	var vm := OptionButton.new()
	for v: String in VISTE:
		vm.add_item(v)
	vm.item_selected.connect(func(i: int) -> void:
		vista = i
		yaw = [0.6, PI / 2.0, 0.0, 0.6][i]
		_inquadra())
	sotto.add_child(vm)
	for m: String in ["fermo", "cammina", "attacco"]:
		_bottone(m.to_upper(), sotto, func() -> void:
			mossa = m
			_muovi())
	var cf := CheckBox.new()
	cf.text = "MOSTRA L'ORIGINALE"
	cf.toggled.connect(func(on: bool) -> void:
		originale = on
		_rifai())
	sotto.add_child(cf)
	stato = Label.new()
	centro.add_child(stato)
	# parametri
	var scorri := ScrollContainer.new()
	scorri.custom_minimum_size.x = 390
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	riga.add_child(scorri)
	var dx := VBoxContainer.new()
	dx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scorri.add_child(dx)
	for c: Array in CURSORI:
		var r := HBoxContainer.new()
		dx.add_child(r)
		var l := Label.new()
		l.text = c[1]
		l.custom_minimum_size.x = 160
		r.add_child(l)
		var s := HSlider.new()
		s.min_value = c[2]
		s.max_value = c[3]
		s.step = c[4]
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s.scrollable = false
		var k: String = c[0]
		s.value_changed.connect(func(v: float) -> void: _cambia(k, v))
		r.add_child(s)
		var n := Label.new()
		n.custom_minimum_size.x = 46
		r.add_child(n)
		cursori[k] = s
		numeri[k] = n
	var rn := HBoxContainer.new()
	dx.add_child(rn)
	var ln := Label.new()
	ln.text = "NASO"
	ln.custom_minimum_size.x = 160
	rn.add_child(ln)
	naso = OptionButton.new()
	for v: String in fab.NASI:
		naso.add_item(v)
	naso.item_selected.connect(func(i: int) -> void: _cambia("naso", naso.get_item_text(i)))
	rn.add_child(naso)
	mento = CheckBox.new()
	mento.text = "MENTO A PUNTA"
	mento.toggled.connect(func(on: bool) -> void: _cambia("mento", on))
	rn.add_child(mento)
	dx.add_child(HSeparator.new())
	var b1 := HBoxContainer.new()
	dx.add_child(b1)
	_bottone("SALVA (Ctrl+S)", b1, _salva)
	_bottone("ANNULLA (Ctrl+Z)", b1, _annulla)
	var b2 := HBoxContainer.new()
	dx.add_child(b2)
	_bottone("SORTEGGIA", b2, _sorteggia)
	_bottone("RIMETTI DI SERIE", b2, _di_serie)


func _riempi_lista(testo: String) -> void:
	lista.clear()
	var nomi: Array = []
	for nm: String in ricette:
		if str(ricette[nm]["base"]) == "umano" and (testo == "" or nm.contains(testo.to_lower())):
			nomi.append(nm)
	nomi.sort()
	for nm: String in nomi:
		lista.add_item(nm)
		if nm == nome:
			lista.select(lista.item_count - 1)


func _scegli(nm: String) -> void:
	if cambiato:
		stato.text = "%s NON SALVATO: LE MODIFICHE SONO ANDATE" % nome.to_upper()
	else:
		stato.text = ""
	nome = nm
	mie = (fab.regolazioni().get(nm, {}) as Dictionary).duplicate()
	storia.clear()
	cambiato = false
	_scrivi_controlli()
	_rifai()


## i valori in vigore: di serie piu' le regolazioni
func _valori() -> Dictionary:
	fab.chi = nome
	var out: Dictionary = fab.di_serie(ricette[nome]["param"])
	out.merge(mie, true)
	return out


func _scrivi_controlli() -> void:
	riempio = true
	var v := _valori()
	for k: String in cursori:
		(cursori[k] as HSlider).value = float(v[k])
		(numeri[k] as Label).text = "%.2f" % float(v[k])
	for i in naso.item_count:
		if naso.get_item_text(i) == str(v["naso"]):
			naso.select(i)
	mento.button_pressed = bool(v["mento"])
	titolo.text = nome.to_upper() + (" *" if cambiato else "")
	riempio = false


func _ricorda() -> void:
	if storia.is_empty() or storia.back() != mie:
		storia.append(mie.duplicate())
	cambiato = true


func _cambia(k: String, v: Variant) -> void:
	if riempio or nome == "":
		return
	_ricorda()
	mie[k] = v
	if numeri.has(k):
		(numeri[k] as Label).text = "%.2f" % float(v)
	titolo.text = nome.to_upper() + " *"
	rifai_t = 0.12


func _annulla() -> void:
	if storia.is_empty():
		return
	mie = storia.pop_back()
	cambiato = true
	_scrivi_controlli()
	_rifai()


func _di_serie() -> void:
	_ricorda()
	mie = {}
	_scrivi_controlli()
	_rifai()


func _sorteggia() -> void:
	_ricorda()
	for c: Array in CURSORI:
		if not str(c[0]).begins_with("tronco") and c[0] != "w" and c[0] != "alto":
			mie[c[0]] = snappedf(randf_range(lerpf(c[2], c[3], 0.15), lerpf(c[2], c[3], 0.8)), c[4])
	mie["naso"] = fab.NASI[randi() % fab.NASI.size()]
	mie["mento"] = randf() < 0.4
	_scrivi_controlli()
	_rifai()


func _rifai() -> void:
	rifai_t = -1.0
	if nome == "":
		return
	if fig != null:
		fig.free()
	if originale:
		fig = (load(FabbricaPersonaggi.DIR + nome + ".tscn") as PackedScene).instantiate()
	else:
		fab.prova = mie
		fig = fab.costruisci(nome, "umano", ricette[nome]["param"])
		fab.prova = null
	RenderingServer.global_shader_parameter_set("disegno_inquieto", 0.0 if originale else 1.0)
	for c in fig.find_children("Moderno*", "Node3D", true, false):
		(c as Node3D).visible = false
	stage.add_child(fig)
	_muovi()
	_inquadra()


func _muovi() -> void:
	if fig == null:
		return
	var ap := fig.find_child("Mosse", true, false) as AnimationPlayer
	if ap != null and ap.has_animation(mossa):
		ap.stop()
		ap.play(mossa)


func _inquadra() -> void:
	if fig != null:
		fig.rotation.y = yaw
	var su := 1.5 if vista == 3 else 0.15
	var ctr := Vector3(0, 0.82, 0)
	cam.position = ctr + Vector3(0, sin(su), cos(su)) * (1.2 * zoom / tan(deg_to_rad(14.0)))
	cam.look_at(ctr)


func _su_figura(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var b := e as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_LEFT:
			trascina = b.pressed
		elif b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = maxf(0.4, zoom * 0.9)
			_inquadra()
		elif b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = minf(2.5, zoom * 1.1)
			_inquadra()
	elif e is InputEventMouseMotion and trascina:
		yaw += (e as InputEventMouseMotion).relative.x * 0.01
		_inquadra()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k != null and k.pressed and k.ctrl_pressed:
		if k.keycode == KEY_S:
			_salva()
		elif k.keycode == KEY_Z:
			_annulla()


func _process(dt: float) -> void:
	if rifai_t >= 0.0:      # mentre si trascina un cursore si rifa' poco dopo, non a ogni scatto
		rifai_t -= dt
		if rifai_t < 0.0:
			_rifai()
	if fig != null and mossa == "attacco":
		var ap := fig.find_child("Mosse", true, false) as AnimationPlayer
		if ap != null and not ap.is_playing():
			ap.play(mossa)


func _salva() -> void:
	if nome == "":
		return
	var tutte: Dictionary = fab.regolazioni()
	if mie.is_empty():
		tutte.erase(nome)
	else:
		tutte[nome] = mie
	var f := FileAccess.open(fab.REGOLAZIONI, FileAccess.WRITE)
	if f == null:
		stato.text = "ERRORE: NON RIESCO A SCRIVERE " + fab.REGOLAZIONI
		return
	f.store_string(JSON.stringify(tutte, "	", false))
	f.close()
	var err: int = fab.salva_inquieta(nome, "umano", ricette[nome]["param"])
	if err != OK:
		stato.text = "ERRORE NEL SALVARE LA SCENA (%d)" % err
		return
	cambiato = false
	titolo.text = nome.to_upper()
	stato.text = "SALVATO %s: IL GIOCO LO USA DAL PROSSIMO AVVIO" % nome.to_upper()
