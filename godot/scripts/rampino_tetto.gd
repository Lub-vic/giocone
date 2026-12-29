extends Node3D
## La seconda volta del rampino (Atto III): scenes/rampino/tetto.tscn (F6). L'incappucciato sei tu.
## Il mondo sotto E' la cutscene dell'Atto I (scenes/rampino/cutscene.tscn, stessa timeline "salvataggio"): cosi' le due
## volte non possono divergere. A/D o W/S (o levetta) camminano sul colmo, SPAZIO (o A) lancia, R ricomincia.
## Con -- --foglio salva user://rampino_tetto.png ed esce.
## In gioco lo apre RampinoStoria; la timeline qui e' spostata a mano, quindi i suoni delle sue tracce si suonano da qui.

signal finito

const PARTENZA := -3.5        # z sul colmo del tetto (x = 0, il colmo corre verso Kilgore)
const BORDO := 3.4            # il punto del lancio: quello della cutscene
const PASSO := 1.35
const GIRO := [2.3, 0.6, 1.2]      # secondi: impegnato, si ferma (preavviso), guarda in su
const STRETTA := 4.6          # quando nella timeline la figura comincia a roteare
const LENTO := 0.55           # l'accerchiamento scorre piu' piano: c'e' da scegliere il momento
const FINESTRA := Vector2(2.9, 4.2)     # prima si libera da solo, dopo cade

@onready var scena: Node3D = $Scena
@onready var regia: AnimationPlayer = $Scena/Regia

var fase := "avvicina"        # avvicina, stretta, salva, riavvolge, fine
var t := 0.0                  # tempo nella timeline
var x := PARTENZA
var giro_t := 0.0
var clock := 0.0
var back_t := 0.0
var da := {}
var faccia: OmniLight3D
var sguardo: SpotLight3D
var velo: ColorRect
var scritta: Label
var gm                        # Main (nullo quando la scena gira da sola)
var _sentito := 0.0           # fin dove sono gia' stati suonati i suoni della timeline
var _dopo := 0.0
var nel_mondo := false        # girata al fienile vero (RampinoStoria): cielo e terra ci sono gia'
var raggio: MeshInstance3D    # il fascio della lanterna: nel mondo non c'e' la foschia che lo farebbe vedere


func _ready() -> void:
	process_priority = 2000      # dopo la cutscene, che mette corda e uncino
	_veste()
	if nel_mondo:
		_fascio()
	else:
		add_child(_cielo())
	faccia = OmniLight3D.new()
	faccia.light_color = Color(1.0, 0.85, 0.5)
	faccia.omni_range = 3.2
	faccia.light_energy = 0.0
	add_child(faccia)
	sguardo = SpotLight3D.new()
	sguardo.light_color = Color(1.0, 0.82, 0.45)
	sguardo.spot_range = 14.0
	sguardo.spot_angle = 11.0
	sguardo.light_volumetric_fog_energy = 16.0
	sguardo.light_energy = 0.0
	add_child(sguardo)
	_tetto()
	for b in ["Barra0", "Barra1"]:       # bande piu' sottili: qui si gioca
		var barra := scena.get_node("Schermo/" + b) as Control
		if b == "Barra0":
			barra.offset_bottom = 26.0
		else:
			barra.offset_top = -26.0
	var cl := CanvasLayer.new()
	cl.layer = 5
	add_child(cl)
	velo = ColorRect.new()
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	velo.color = Color(0.35, 0.6, 0.9, 0.0)
	cl.add_child(velo)
	scritta = Label.new()
	scritta.position = Vector2(14, 10)
	cl.add_child(scritta)
	Sottotitolo.veste(scritta, false).alto = true
	_daccapo()
	if OS.get_cmdline_user_args().has("--foglio"):
		set_process(false)
		_foglio()


func _cielo() -> WorldEnvironment:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.035, 0.045, 0.085)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.32, 0.4, 0.62)
	e.ambient_light_energy = 0.55
	e.fog_enabled = true
	e.fog_light_color = Color(0.07, 0.08, 0.13)
	e.fog_density = 0.012
	e.glow_enabled = true
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = 0.008
	e.volumetric_fog_albedo = Color(0.12, 0.14, 0.22)
	e.volumetric_fog_ambient_inject = 0.0
	e.volumetric_fog_sky_affect = 0.0
	env.environment = e
	return env


func _fascio() -> void:
	var luna := DirectionalLight3D.new()      # il tetto e' il pavimento su cui si gioca: un filo di luna in piu', di taglio
	luna.light_color = Color(0.55, 0.66, 1.0)
	luna.light_energy = 0.55
	luna.rotation = Vector3(-0.75, -2.0, 0.0)
	add_child(luna)
	raggio = MeshInstance3D.new()
	var c := CylinderMesh.new()      # alto 1, dalla lanterna (y = -0.5) al tetto
	c.bottom_radius = 0.06
	c.top_radius = 0.75
	c.height = 1.0
	c.radial_segments = 10
	c.cap_top = false
	c.cap_bottom = false
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	raggio.mesh = c
	raggio.material_override = m
	raggio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raggio.visible = false
	add_child(raggio)


## il tetto del granaio finto e' quasi nero: nel mockup lo si schiarisce, e' il pavimento su cui si gioca
func _tetto() -> void:
	var ardesia := {"Pezzo3": Color(0.13, 0.16, 0.25), "Pezzo4": Color(0.13, 0.16, 0.25), "Pezzo5": Color(0.34, 0.38, 0.5),
		"Timpani": Color(0.2, 0.13, 0.1), "Pezzo1": Color(0.17, 0.11, 0.09)}
	for nome in ardesia:
		var mi := scena.get_node_or_null("Anteprima/Fienile/" + nome) as MeshInstance3D
		if mi == null:
			continue
		var m := StandardMaterial3D.new()
		m.albedo_color = ardesia[nome]
		m.roughness = 1.0
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m


func _daccapo() -> void:
	fase = "avvicina"
	t = 0.0
	x = PARTENZA
	giro_t = 0.0
	_dopo = 0.0
	velo.color.a = 0.0


## 0 impegnato, 1 sta per voltarsi, 2 guarda in su
func _sguardo() -> int:
	var k := fposmod(giro_t, float(GIRO[0]) + float(GIRO[1]) + float(GIRO[2]))
	return 0 if k < float(GIRO[0]) else (1 if k < float(GIRO[0]) + float(GIRO[1]) else 2)


## visto o sbagliato: il tempo torna indietro
func _riavvolgi(perche: String) -> void:
	da = {"fase": "avvicina" if fase == "avvicina" else "stretta", "x": x, "t": t}
	fase = "riavvolge"
	back_t = 1.0
	_suona("rewind")
	scritta.text = perche


## l'eroe sotto e' quello della classe scelta, come nella scena dell'Atto I
func _veste() -> void:
	if gm == null:
		return
	var file := Disegni.file(str(Disegni.CLASSI.get(str(gm.player.cls), "eroe")))
	if ResourceLoader.exists(file):
		$Scena/Eroe/Corpo.free()
		var corpo: Node = (load(file) as PackedScene).instantiate()
		corpo.name = "Corpo"
		$Scena/Eroe.add_child(corpo)


func _suona(nome: String) -> void:
	if gm != null:
		gm.snd(nome)


## i suoni delle tracce di metodo fra l'ultimo fotogramma e questo
func _suoni_regia() -> void:
	var a := regia.get_animation("salvataggio")
	for i in a.get_track_count():
		if a.track_get_type(i) != Animation.TYPE_METHOD:
			continue
		for k in a.track_get_key_count(i):
			var quando := a.track_get_key_time(i, k)
			if quando > _sentito and quando <= t:
				for v in a.method_track_get_params(i, k):
					_suona(str(v))
	_sentito = t


func _process(dt: float) -> void:
	if Input.is_physical_key_pressed(KEY_R) and gm == null:
		_daccapo()
	if Input.is_action_just_pressed("ui_accept"):
		lancia()
	clock += dt
	var dir := clampf(Input.get_axis("ui_left", "ui_right") + Input.get_axis("ui_down", "ui_up"), -1.0, 1.0)
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_S):
		dir = -1.0
	elif Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_W):
		dir = 1.0
	match fase:
		"avvicina":
			giro_t += dt
			t = fposmod(clock * 0.35, 0.9)      # combatte, senza crollare
			x = clampf(x + dir * PASSO * dt, PARTENZA, BORDO)
			if _sguardo() == 2 and absf(dir) > 0.2:
				_riavvolgi("TI HA VISTO")
			elif x >= BORDO - 0.02:
				fase = "stretta"
				t = 0.9
		"stretta":
			t += dt * LENTO
			if t > FINESTRA.y:
				_riavvolgi("TROPPO TARDI: E' CADUTO")
		"salva":
			t = minf(t + dt, regia.get_animation("salvataggio").length)
			_suoni_regia()
			if t >= regia.get_animation("salvataggio").length:
				fase = "fine"
		"fine":
			_dopo += dt
			if gm != null and _dopo > 0.4:
				_dopo = -1000.0
				finito.emit()
		"riavvolge":
			back_t -= dt * 1.4
			velo.color.a = 0.35 * sin(clampf(back_t, 0.0, 1.0) * PI)
			if da["fase"] == "avvicina":
				x = lerpf(maxf(PARTENZA, float(da["x"]) - 2.2), float(da["x"]), maxf(back_t, 0.0))
			else:
				t = lerpf(0.9, float(da["t"]), maxf(back_t, 0.0))
			if back_t <= 0.0:
				fase = da["fase"]
				giro_t = 0.0
				velo.color.a = 0.0
	_mostra()


func lancia() -> void:
	if fase != "stretta":
		return
	if t < FINESTRA.x:
		_riavvolgi("TROPPO PRESTO: SI STAVA ANCORA DIFENDENDO")
		return
	fase = "salva"
	t = STRETTA
	_sentito = STRETTA


func _mostra() -> void:
	regia.play("salvataggio")
	regia.seek(t, true)
	regia.pause()
	scena._corda()
	($Scena/Schermo/Nero as CanvasItem).modulate.a = clampf((t - 15.8) / 0.55, 0.0, 1.0) if fase == "salva" or fase == "fine" else 0.0
	($Scena/Schermo/Barra0 as CanvasItem).visible = fase == "salva" or fase == "fine"
	($Scena/Schermo/Barra1 as CanvasItem).visible = fase == "salva" or fase == "fine"
	var figura: Node3D = $Scena/Figura
	var eroe: Node3D = $Scena/Eroe
	var salva := fase == "salva" or fase == "fine"
	if not salva:
		figura.visible = true
		figura.position = Vector3(0, 5.45, x)
		figura.rotation = Vector3(0, 0.32 if x >= BORDO - 0.05 else 0.0, 0)
		figura.scale = Vector3.ONE * 1.1
		# Kilgore di allora: si volta e guarda il tetto
		var s := _sguardo() if fase == "avvicina" else 0
		if s > 0:
			eroe.rotation = Vector3(0.0 if s == 1 else -0.35, lerp_angle(eroe.rotation.y, PI, 0.6 if s == 1 else 1.0), 0)
		faccia.position = eroe.position + Vector3(0, 2.1, -0.6)
		faccia.light_energy = 2.6 if s == 2 else (0.7 if s == 1 else 0.0)
		# il segnale: alza la lanterna verso il tetto, il fascio si vede da lontano
		var da_dove := eroe.position + Vector3(0, 1.6, -0.4)
		var verso_tetto := Vector3(0, 6.2, x)
		sguardo.transform = Transform3D(Basis.looking_at(verso_tetto - da_dove), da_dove)
		sguardo.light_energy = 22.0 if s == 2 else (4.0 if s == 1 else 0.0)
		if raggio != null:
			raggio.visible = s > 0
			var lungo := verso_tetto - da_dove
			raggio.transform = Transform3D(Basis(Quaternion(Vector3.UP, lungo.normalized())).scaled_local(Vector3(1.0, lungo.length(), 1.0)), (da_dove + verso_tetto) * 0.5)
			(raggio.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.8, 0.42, 0.032 if s == 2 else 0.008)
	else:
		faccia.light_energy = 0.0
		sguardo.light_energy = 0.0
		if raggio != null:
			raggio.visible = false
	# la camera di fianco e dietro l'incappucciato: in vista lui, il colmo davanti e Kilgore di sotto
	var cam: Camera3D = $Scena/Camera
	var z: float = figura.position.z if figura.visible else BORDO
	var mez := (z + 6.0) * 0.5
	var da_qui := Vector3(-10.0, 10.4, mez + 3.6)
	var mira := Vector3(0.0, 3.0, mez + 0.5)
	if salva:
		var k := smoothstep(9.2, 11.6, t)      # tirato su: si stringe sui due
		da_qui = da_qui.lerp(Vector3(-4.8, 8.0, -0.2), k)
		mira = mira.lerp(Vector3(0.0, 6.0, 3.2), k)
	cam.fov = 50.0
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	cam.transform = Transform3D(Basis.looking_at(mira - da_qui), da_qui)      # nel sistema del fienile, ovunque sia
	cam.current = true
	if fase != "riavvolge":
		var aiuto := {"avvicina": "A / D: sul colmo. Se guarda su, fermo.",
			"stretta": "SPAZIO / A: lancia quando lo stanno sopraffacendo.", "salva": "", "fine": "" if gm != null else "R: rigioca"}
		scritta.text = str(aiuto[fase])


func _foglio() -> void:
	var scatti := [["avvicina", 0.2, PARTENZA, 0.0], ["avvicina", 0.2, 0.4, 3.2], ["stretta", 3.6, 0.0, 0.0],
		["salva", 6.42, 0.0, 0.0], ["salva", 8.7, 0.0, 0.0], ["salva", 11.0, 0.0, 0.0]]
	var out: Image = null
	for i in scatti.size():
		fase = scatti[i][0]
		t = scatti[i][1]
		x = scatti[i][2]
		giro_t = scatti[i][3]
		_mostra()
		for k in 6:
			await get_tree().process_frame
			_mostra()
		var img := get_viewport().get_texture().get_image()
		img.resize(640, 360)
		img.convert(Image.FORMAT_RGBA8)
		if out == null:
			out = Image.create(1280, 1080, false, Image.FORMAT_RGBA8)
		out.blit_rect(img, Rect2i(0, 0, 640, 360), Vector2i((i % 2) * 640, (i / 2) * 360))
	out.save_png("user://rampino_tetto.png")
	print("TETTO FOGLI OK")
	get_tree().quit()
