extends Control
## IL LABORATORIO DEI PERSONAGGI: si disegnano personaggi e mostri "disegnati male" cambiando pochi parametri.
## A sinistra l'elenco (data/personaggi.json), al centro la figura che si muove, a destra i parametri del suo modello
## (FabbricaPersonaggi.SCHEMA). SALVA scrive la ricetta, rifa' scenes/personaggi/<nome>.tscn e i ritratti
## (assets/ritratti): il gioco li usa subito. Si avvia con Laboratorio.bat (nella cartella del gioco) o, nell'editor,
## aprendo scenes/laboratorio/laboratorio.tscn e premendo F6.
## Mouse: trascina sulla figura per girarla, rotella per avvicinarti. Ctrl+Z annulla, Ctrl+S salva.

const FONDO := Color(0.16, 0.15, 0.2)
## i colori che la fabbrica usa quando la ricetta non li dice
const COL_PREDEFINITI := {"col": "viola", "pelle": "carne", "gambe": "nero", "piedi": "nero", "occhi": "nero", "col2": "", "pelle_q": "pelle"}

var fab := FabbricaPersonaggi.new()
var ricette := {}
var nome := ""
var base := "umano"
var prm := {}
var storia: Array = []        # le versioni precedenti dei parametri (annulla)
var cambiato := false

var lista: ItemList
var filtro: LineEdit
var params_box: VBoxContainer
var titolo: Label
var stato: Label
var base_menu: OptionButton
var vp: SubViewport
var stage: Node3D
var fig: Node3D
var cam: Camera3D
var yaw := 0.4
var zoom := 1.0
var vista := 0              # 0 di fronte, 1 dall'alto come in gioco, 2 prima persona
var mossa := "fermo"
var epoca_moderna := false
var arma_vista := ""
var gira := false
var trascina := false
var ricostruisci_t := -1.0
# OGGETTI DEL MONDO (LabOggetti): alberi, barili, lampioni... costruiti come nel gioco, col materiale del mondo
var oggetti := false
var ogg_nome := ""
var ogg_seme := 1
var ogg_var := 0             # variante mostrata (tipi fatti a scene)
var ogg: MeshInstance3D
var ogg_mat: ShaderMaterial
var ogg_alto := 3.0
var lista_titolo: Label


func _ready() -> void:
	ricette = FabbricaPersonaggi.ricette()
	# il gioco disegna a 480x270 e ingrandisce: il laboratorio no, usa la finestra vera
	var win := get_window()
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	if win.mode == Window.MODE_WINDOWED:
		win.size = Vector2i(1400, 820)
		win.move_to_center()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.09, 0.085, 0.11)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var main := HBoxContainer.new()
	main.set_anchors_preset(Control.PRESET_FULL_RECT)
	main.add_theme_constant_override("separation", 6)
	add_child(main)
	main.add_child(_colonna_sinistra())
	main.add_child(_centro())
	main.add_child(_colonna_destra())
	_riempi_lista()
	var primo: String = ricette.keys()[0] if not ricette.is_empty() else ""
	if ricette.has("eroe"):
		primo = "eroe"
	if primo != "":
		_apri(primo)
	var a := OS.get_cmdline_user_args()
	if a.size() >= 2 and a[0] == "--labshot":
		_prova(a[1])


## prova senza mani (--labshot cartella): uno scatto del laboratorio aperto, uno dopo CASUALE sul contadino
func _prova(dir: String) -> void:
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png(dir + "/lab_0.png")
	_apri("contadino")
	_mossa("attacco")
	await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png(dir + "/lab_1.png")
	_casuale()
	vista = 1
	await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png(dir + "/lab_2.png")
	get_tree().quit()


# ------------------------------------------------------------------ interfaccia
func _colonna_sinistra() -> Control:
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(210, 0)
	var hh := HBoxContainer.new()
	lista_titolo = Label.new()
	lista_titolo.text = "PERSONAGGI"
	lista_titolo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hh.add_child(lista_titolo)
	hh.add_child(_bottone("PERSONAGGI/OGGETTI", _cambia_elenco))
	v.add_child(hh)
	filtro = LineEdit.new()
	filtro.placeholder_text = "cerca..."
	filtro.text_changed.connect(func(_s: String) -> void: _riempi_lista())
	v.add_child(filtro)
	lista = ItemList.new()
	lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lista.item_selected.connect(func(i: int) -> void:
		if oggetti:
			_apri_oggetto(lista.get_item_text(i))
		else:
			_apri(lista.get_item_text(i)))
	v.add_child(lista)
	var h := HBoxContainer.new()
	h.add_child(_bottone("NUOVO", _nuovo))
	h.add_child(_bottone("COPIA", _copia))
	v.add_child(h)
	return v


func _centro() -> Control:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titolo = Label.new()
	titolo.add_theme_font_size_override("font_size", 22)
	v.add_child(titolo)
	var bar := HBoxContainer.new()
	for m: String in ["fermo", "cammina", "attacco"]:
		bar.add_child(_bottone(m.to_upper(), func() -> void: _mossa(m)))
	bar.add_child(VSeparator.new())
	bar.add_child(_bottone("VISTA", _vista))
	bar.add_child(_bottone("STILE A/C/A+C", _stile))
	bar.add_child(_bottone("CONTORNO", _contorno))
	bar.add_child(_bottone("SATURAZIONE", _saturazione))
	bar.add_child(_bottone("CONTRASTO", _contrasto))
	bar.add_child(_bottone("EPOCA", _epoca))
	bar.add_child(_bottone("ARMA", _arma))
	bar.add_child(_bottone("GIRA", func() -> void: gira = not gira))
	v.add_child(bar)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svc.gui_input.connect(_mouse)
	v.add_child(svc)
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	svc.add_child(vp)
	stage = Node3D.new()
	vp.add_child(stage)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = FONDO
	env.environment = e
	stage.add_child(env)
	var suolo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	suolo.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(0.2, 0.24, 0.17)
	suolo.material_override = sm
	stage.add_child(suolo)
	# la luce del mondo (come W3D): ai personaggi non cambia nulla, sono a colori pieni; agli oggetti si'
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.42, 0.44, 0.6)
	e.ambient_light_energy = 1.35
	var sole := DirectionalLight3D.new()
	sole.light_color = Color(0.62, 0.68, 0.98)
	sole.light_energy = 0.66
	sole.rotation_degrees = Vector3(-36, -35, 0)
	sole.shadow_enabled = true
	stage.add_child(sole)
	ogg = MeshInstance3D.new()
	ogg_mat = LabOggetti.materiale()
	ogg.material_override = ogg_mat
	stage.add_child(ogg)
	cam = Camera3D.new()
	stage.add_child(cam)
	cam.current = true
	var giu := HBoxContainer.new()
	giu.add_child(_bottone("VARIA", _varia))
	giu.add_child(_bottone("CASUALE", _casuale))
	giu.add_child(_bottone("ANNULLA", _annulla))
	giu.add_child(_bottone("SALVA", _salva))
	stato = Label.new()
	stato.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stato.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stato.clip_text = true        # i messaggi lunghi non allargano la finestra
	stato.custom_minimum_size = Vector2(100, 0)
	giu.add_child(stato)
	v.add_child(giu)
	return v


func _colonna_destra() -> Control:
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(330, 0)
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = "MODELLO"
	h.add_child(l)
	base_menu = OptionButton.new()
	for m: String in FabbricaPersonaggi.MODELLI:
		base_menu.add_item(m)
	base_menu.item_selected.connect(func(i: int) -> void:
		_ricorda()
		base = base_menu.get_item_text(i)
		_segna()
		_parametri())
	h.add_child(base_menu)
	v.add_child(h)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	params_box = VBoxContainer.new()
	params_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(params_box)
	return v


func _bottone(t: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.pressed.connect(f)
	return b


func _riempi_lista() -> void:
	lista.clear()
	var q := filtro.text.strip_edges().to_lower()
	if oggetti:
		for k: String in OggettiScene.TIPI.keys():
			if q == "" or k.contains(q):
				lista.add_item(k)
				if k == ogg_nome:
					lista.select(lista.item_count - 1)
		for k: String in LabOggetti.ELENCO:
			if q == "" or k.contains(q):
				lista.add_item(k)
				if k == ogg_nome:
					lista.select(lista.item_count - 1)
		return
	for k: String in ricette.keys():
		if q == "" or k.contains(q):
			lista.add_item(k)
			if k == nome:
				lista.select(lista.item_count - 1)


# ------------------------------------------------------------------ parametri
func _parametri() -> void:
	for c in params_box.get_children():
		c.queue_free()
	for i in base_menu.item_count:
		if base_menu.get_item_text(i) == base:
			base_menu.select(i)
	var sch: Array = FabbricaPersonaggi.SCHEMA_COMUNE.duplicate()
	sch.append_array(FabbricaPersonaggi.SCHEMA.get(base, []))
	if base in ["eroe", "bestia", "troll", "melma", "pipistrello", "scheletro"]:
		var nota := Label.new()
		nota.text = "Figura fatta a mano: si cambia nell'editor\n(scenes/personaggi/%s.tscn)." % nome
		nota.add_theme_color_override("font_color", Color(0.75, 0.7, 0.55))
		params_box.add_child(nota)
	for d: Array in sch:
		params_box.add_child(_riga(d))


func _riga(d: Array) -> Control:
	var k: String = d[0]
	var tipo: String = d[1]
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = k
	l.custom_minimum_size = Vector2(96, 0)
	h.add_child(l)
	match tipo:
		"num":
			var s := HSlider.new()
			s.min_value = float(d[2])
			s.max_value = float(d[3])
			s.step = float(d[4])
			s.value = float(prm.get(k, d[5]))
			s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var val := Label.new()
			val.custom_minimum_size = Vector2(40, 0)
			val.text = str(s.value)
			s.drag_started.connect(_ricorda)
			s.value_changed.connect(func(x: float) -> void:
				val.text = str(snappedf(x, 0.01))
				if is_equal_approx(x, float(d[5])) and k != "seme":
					prm.erase(k)
				else:
					prm[k] = int(x) if k == "seme" else snappedf(x, 0.001)
				_segna())
			h.add_child(s)
			h.add_child(val)
		"col", "col?":
			var o := OptionButton.new()
			o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var tav := FabbricaPersonaggi.tavolozza()
			var voci: Array = []
			if tipo == "col?":
				voci.append("")
				o.add_item("-")
			for c: String in tav.keys():
				voci.append(c)
				o.add_icon_item(_campione(Color(str(tav[c]))), c)
			var cur := str(prm.get(k, COL_PREDEFINITI.get(k, "")))
			if base == "quadrupede" and k == "col" and not prm.has(k):
				cur = "pelle"
			o.select(maxi(0, voci.find(cur)))
			o.item_selected.connect(func(i: int) -> void:
				_ricorda()
				if str(voci[i]) == "":
					prm.erase(k)
				else:
					prm[k] = voci[i]
				_segna())
			h.add_child(o)
		"scelta":
			var o := OptionButton.new()
			o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var voci: Array = d[2]
			for v: String in voci:
				o.add_item(v if v != "" else "-")
			o.select(maxi(0, voci.find(str(prm.get(k, voci[0])))))
			o.item_selected.connect(func(i: int) -> void:
				_ricorda()
				if str(voci[i]) == "":
					prm.erase(k)
				else:
					prm[k] = voci[i]
				_segna())
			h.add_child(o)
		"si":
			var c := CheckBox.new()
			c.text = "si'"
			c.button_pressed = bool(prm.get(k, false))
			c.toggled.connect(func(on: bool) -> void:
				_ricorda()
				if on:
					prm[k] = true
				else:
					prm.erase(k)
				_segna())
			h.add_child(c)
	return h


var _campioni := {}


func _campione(c: Color) -> Texture2D:
	var key := c.to_html()
	if not _campioni.has(key):
		var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		im.fill(c)
		_campioni[key] = ImageTexture.create_from_image(im)
	return _campioni[key]


# ------------------------------------------------------------------ figura
func _apri(nm: String) -> void:
	if not ricette.has(nm):
		return
	nome = nm
	base = str(ricette[nm]["base"])
	prm = (ricette[nm]["param"] as Dictionary).duplicate(true)
	storia.clear()
	cambiato = false
	arma_vista = ""
	_parametri()
	_ricostruisci()
	_riempi_lista()


func _segna() -> void:
	cambiato = true
	ricostruisci_t = 0.08          # si ricostruisce poco dopo: trascinare un cursore resta fluido


func _ricostruisci() -> void:
	if fig != null:
		fig.queue_free()
	fig = fab.costruisci(nome, base, prm)
	stage.add_child(fig)
	_epoca_applica()
	_arma_applica()
	_mossa(mossa)
	titolo.text = nome.to_upper() + ("  *" if cambiato else "")


func _mossa(m: String) -> void:
	mossa = m
	if fig == null:
		return
	var ap := fig.find_child("Mosse", true, false) as AnimationPlayer
	if ap == null:
		return
	var a := m
	if m == "attacco" and arma_vista != "" and ap.has_animation("attacco_" + arma_vista):
		a = "attacco_" + arma_vista
	if ap.has_animation(a):
		ap.play(a)
		if m == "attacco":
			ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR      # nel laboratorio l'attacco si ripete


func _vista() -> void:
	vista = (vista + 1) % 3
	stato.text = ["VISTA DI FRONTE", "VISTA DALL'ALTO (COME IN GIOCO)", "PRIMA PERSONA"][vista]


func _stile() -> void:
	var st := (int(round(float(RenderingServer.global_shader_parameter_get("disegno_stile")))) + 1) % 3
	RenderingServer.global_shader_parameter_set("disegno_stile", float(st))
	stato.text = "STILE " + ["A PENNARELLO", "C PASTELLO A CERA", "A+C"][st]


func _contorno() -> void:
	var on := float(RenderingServer.global_shader_parameter_get("disegno_contorno")) < 0.5
	RenderingServer.global_shader_parameter_set("disegno_contorno", 1.0 if on else 0.0)
	stato.text = "CONTORNO ACCESO" if on else "CONTORNO SPENTO"


## prova di saturazione (vale per tutti; quella del gioco e' disegno_saturazione nelle Impostazioni progetto)
func _saturazione() -> void:
	var v := float(RenderingServer.global_shader_parameter_get("disegno_saturazione"))
	var passi := [0.4, 0.5, 0.6, 0.75, 1.0]
	var i := 0
	while i < passi.size() and float(passi[i]) <= v + 0.01:
		i += 1
	v = float(passi[i % passi.size()])
	RenderingServer.global_shader_parameter_set("disegno_saturazione", v)
	stato.text = "SATURAZIONE %d%%" % int(v * 100.0)


## prova di contrasto fra luce e ombra (quello del gioco e' disegno_contrasto nelle Impostazioni progetto)
func _contrasto() -> void:
	var v := float(RenderingServer.global_shader_parameter_get("disegno_contrasto"))
	var passi := [0.4, 0.5, 0.6, 0.75, 1.0]
	var i := 0
	while i < passi.size() and float(passi[i]) <= v + 0.01:
		i += 1
	v = float(passi[i % passi.size()])
	RenderingServer.global_shader_parameter_set("disegno_contrasto", v)
	stato.text = "CONTRASTO %d%%" % int(v * 100.0)


func _epoca() -> void:
	epoca_moderna = not epoca_moderna
	_epoca_applica()
	stato.text = "CON LE ANOMALIE (OGGETTI MODERNI)" if epoca_moderna else "PRIMA DELLE ANOMALIE"


func _epoca_applica() -> void:
	for c in fig.find_children("Moderno*", "Node3D", true, false):
		(c as Node3D).visible = epoca_moderna
	for c in fig.find_children("Antico*", "Node3D", true, false):
		(c as Node3D).visible = not epoca_moderna


func _arma() -> void:
	var armi: Array = []
	for c in fig.find_children("Arma_*", "Node3D", true, false):
		armi.append(str(c.name).substr(5))
	if armi.is_empty():
		stato.text = "SOLO LE CLASSI DEL GIOCATORE CAMBIANO ARMA"
		return
	arma_vista = str(armi[(armi.find(arma_vista) + 1) % armi.size()])
	_arma_applica()
	_mossa(mossa)
	stato.text = "ARMA: " + arma_vista.to_upper()


func _arma_applica() -> void:
	if arma_vista == "":
		return
	for c in fig.find_children("Arma_*", "Node3D", true, false):
		(c as Node3D).visible = c.name == "Arma_" + arma_vista


func _mouse(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			trascina = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			zoom = maxf(0.35, zoom * 0.9)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			zoom = minf(4.0, zoom * 1.1)
	elif ev is InputEventMouseMotion and trascina:
		yaw += (ev as InputEventMouseMotion).relative.x * 0.01


func _unhandled_key_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k == null or not k.pressed or not k.ctrl_pressed:
		return
	if k.keycode == KEY_Z:
		_annulla()
	elif k.keycode == KEY_S:
		_salva()


func _process(dt: float) -> void:
	if ricostruisci_t >= 0.0:
		ricostruisci_t -= dt
		if ricostruisci_t < 0.0:
			_ricostruisci()
	if gira:
		yaw += dt * 0.6
	if oggetti:
		_camera_oggetto()
		return
	if fig == null:
		return
	fig.rotation.y = yaw
	fig.scale = Vector3.ONE * (1.4 if vista > 0 else 1.0)     # nel gioco le figure sono ingrandite di 1,4
	match vista:
		0:
			cam.fov = 32
			var d := 4.2 * zoom
			cam.position = Vector3(0, 0.75 + d * 0.25, d)
			cam.look_at(Vector3(0, 0.7, 0))
		1:
			cam.fov = 40
			var d2 := 14.0 * zoom
			cam.position = Vector3(0, d2 * sin(0.95), d2 * cos(0.95))
			cam.look_at(Vector3(0, 0.6, 0))
		2:
			cam.fov = 75
			cam.position = Vector3(0, 1.7, 2.6 * zoom)
			cam.look_at(Vector3(0, 1.2, 0))


# ------------------------------------------------------------------ modifiche
func _ricorda() -> void:
	storia.append([base, prm.duplicate(true)])
	if storia.size() > 100:
		storia.pop_front()


func _annulla() -> void:
	if _solo_personaggi():
		return
	if storia.is_empty():
		stato.text = "NIENTE DA ANNULLARE"
		return
	var s: Array = storia.pop_back()
	base = s[0]
	prm = s[1]
	_parametri()
	_segna()


## piccole variazioni: un'altra stortura e i numeri spostati di poco
func _varia() -> void:
	if oggetti:
		if OggettiScene.TIPI.has(ogg_nome):
			ogg_var += 1
		else:
			ogg_seme = randi() % 10000
		_apri_oggetto(ogg_nome)
		return
	_ricorda()
	prm["seme"] = randi() % 100
	for d: Array in FabbricaPersonaggi.SCHEMA.get(base, []):
		if str(d[1]) == "num" and randf() < 0.5:
			var cur := float(prm.get(d[0], d[5]))
			var span := float(d[3]) - float(d[2])
			prm[d[0]] = snappedf(clampf(cur + randf_range(-0.12, 0.12) * span, float(d[2]), float(d[3])), float(d[4]))
	_parametri()
	_segna()


## tutto a caso, nel modello scelto
func _casuale() -> void:
	if _solo_personaggi():
		return
	_ricorda()
	var tav: Array = FabbricaPersonaggi.tavolozza().keys()
	var nuovo := {"seme": randi() % 100}
	for d: Array in FabbricaPersonaggi.SCHEMA.get(base, []):
		var k: String = d[0]
		match str(d[1]):
			"num":
				nuovo[k] = snappedf(randf_range(float(d[2]), float(d[3])), float(d[4])) if randf() < 0.6 else d[5]
			"col":
				nuovo[k] = tav.pick_random()
			"col?":
				if randf() < 0.18:
					nuovo[k] = tav.pick_random()
			"scelta":
				if randf() < 0.45:
					var v: String = (d[2] as Array).pick_random()
					if v != "":
						nuovo[k] = v
			"si":
				if randf() < 0.12:
					nuovo[k] = true
	for k in ["armi", "fluttua", "corona"]:     # rari: solo se gia' c'erano
		if prm.has(k):
			nuovo[k] = prm[k]
		elif randf() < 0.8:
			nuovo.erase(k)
	prm = nuovo
	_parametri()
	_segna()


func _nuovo() -> void:
	if oggetti:
		_nuova_variante()
		return
	_chiedi_nome("nuovo", "umano", {})


func _copia() -> void:
	if _solo_personaggi():
		return
	_chiedi_nome(nome + "_2", base, prm.duplicate(true))


func _chiedi_nome(prop: String, b: String, p: Dictionary) -> void:
	var dlg := ConfirmationDialog.new()
	dlg.title = "Nome del personaggio (minuscole, senza spazi)"
	var le := LineEdit.new()
	le.text = prop
	dlg.add_child(le)
	add_child(dlg)
	dlg.confirmed.connect(func() -> void:
		var nm := le.text.strip_edges().to_lower().replace(" ", "_")
		if nm == "" or ricette.has(nm):
			stato.text = "NOME VUOTO O GIA' USATO"
			return
		ricette[nm] = {"base": b, "param": p}
		FabbricaPersonaggi.salva_ricette(ricette)
		_apri(nm)
		cambiato = true
		stato.text = "CREATO " + nm.to_upper() + ": SALVA PER FARE LA SCENA"
		dlg.queue_free())
	dlg.canceled.connect(dlg.queue_free)
	dlg.popup_centered(Vector2i(380, 90))
	le.grab_focus()


func _salva() -> void:
	if _solo_personaggi():
		return
	ricette[nome] = {"base": base, "param": prm.duplicate(true)}
	FabbricaPersonaggi.salva_ricette(ricette)
	var err := fab.salva(nome, base, prm)
	if err == OK and base in ["umano", "eroe"]:      # anche la versione inquietante, che e quella di base nel gioco
		err = load("res://scripts/fabbrica_inquieta.gd").new().salva_inquieta(nome, base, prm)
	if err != OK:
		stato.text = "ERRORE NEL SALVARE LA SCENA (%d)" % err
		return
	stato.text = "SALVATO: SCENA FATTA, ORA I RITRATTI..."
	await RitrattoStudio.salva_tutti(self, nome)
	cambiato = false
	titolo.text = nome.to_upper()
	stato.text = "SALVATO %s: RICETTA, SCENA E RITRATTI" % nome.to_upper()


# ------------------------------------------------------------------ oggetti del mondo
func _cambia_elenco() -> void:
	oggetti = not oggetti
	lista_titolo.text = "OGGETTI DEL MONDO" if oggetti else "PERSONAGGI"
	filtro.text = ""
	if fig != null:
		fig.visible = not oggetti
	ogg.visible = oggetti
	params_box.get_parent().visible = not oggetti
	base_menu.get_parent().visible = not oggetti
	_riempi_lista()
	if oggetti:
		_apri_oggetto(ogg_nome if ogg_nome != "" else str(OggettiScene.TIPI.keys()[0]))
	else:
		titolo.text = nome.to_upper() + ("  *" if cambiato else "")
		stato.text = ""


func _apri_oggetto(nm: String) -> void:
	if nm != ogg_nome:
		ogg_var = 0
	ogg_nome = nm
	if OggettiScene.TIPI.has(nm):
		_apri_scena(nm)
		return
	ogg.mesh = LabOggetti.costruisci(nm, ogg_seme)
	if ogg.mesh != null:
		var bb := ogg.mesh.get_aabb()
		ogg_alto = maxf(maxf(bb.size.y, bb.size.x * 0.7), maxf(bb.size.z * 0.7, 0.8))
	titolo.text = nm.to_upper()
	stato.text = "SEME %d  -  VARIA: un altro dello stesso tipo  -  VISTA: di fronte / dall'alto come in gioco" % ogg_seme
	_riempi_lista()


func _camera_oggetto() -> void:
	ogg.rotation.y = yaw
	var h := ogg_alto
	if vista == 1:      # dall'alto come in gioco: la camera guarda giu' dritta, l'oggetto e' piccolo nell'inquadratura
		cam.fov = 38.6
		cam.position = Vector3(0, 30.0 * zoom, 0.001)
		cam.look_at(Vector3.ZERO, Vector3.FORWARD)
	else:
		cam.fov = 32
		var d := h * 2.4 * zoom + 2.0
		cam.position = Vector3(0, h * 0.5 + d * 0.3, d)
		cam.look_at(Vector3(0, h * 0.45, 0))


## SALVA, CASUALE, ANNULLA, NUOVO e COPIA valgono solo per i personaggi: gli oggetti del mondo si costruiscono dal codice
func _solo_personaggi() -> bool:
	if oggetti:
		stato.text = "GLI OGGETTI DEL MONDO NON SI SALVANO: si costruiscono dal codice del gioco (per ora qui si guardano)"
	return oggetti


## un tipo fatto a scene: la variante ogg_var, riletta dal disco (cosi' si vede subito cio' che si e' cambiato in Godot)
func _apri_scena(nm: String) -> void:
	OggettiScene.ricarica(nm)
	var n := OggettiScene.quante(nm)
	var o := W3DBuilder.new()
	if n > 0:
		ogg_var = posmod(ogg_var, n)
		OggettiScene.metti_variante(o, nm, ogg_var, Transform3D.IDENTITY)
	ogg.mesh = o.mesh() if o.v.size() > 0 else null
	if ogg.mesh != null:
		var bb := ogg.mesh.get_aabb()
		ogg_alto = maxf(maxf(bb.size.y, bb.size.x * 0.7), maxf(bb.size.z * 0.7, 0.8))
	titolo.text = "%s  -  VARIANTE %d DI %d" % [nm.to_upper(), ogg_var + 1, n]
	var path: String = OggettiScene.varianti(nm)[ogg_var] if n > 0 else ""
	stato.text = "%s  -  si modifica in Godot (ogni pezzo e' un nodo)  -  VARIA: la variante dopo  -  NUOVO: una variante in piu'" % path
	_riempi_lista()


func _nuova_variante() -> void:
	if not OggettiScene.TIPI.has(ogg_nome):
		stato.text = "QUESTO OGGETTO E' ANCORA NEL CODICE: non ha varianti da salvare"
		return
	var path := OggettiScene.nuova_variante(ogg_nome, randi() % 100000)
	if path == "":
		stato.text = "NON SONO RIUSCITO A SALVARE LA VARIANTE"
		return
	OggettiScene.ricarica(ogg_nome)
	ogg_var = OggettiScene.varianti(ogg_nome).find(path)
	_apri_oggetto(ogg_nome)
