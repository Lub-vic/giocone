extends Node3D
## L'OSPITE DELLA VETTA (STORIA.md, omaggio a La Cosa): alla vetta innevata un uomo in cappotto di pelliccia e occhiali da neve
## spara a un husky che fugge; poi si volta verso Kilgore. Da li' si passa in PRIMA PERSONA e bisogna sparargli (tre colpi,
## la testa ne vale due). Se i colpi dell'uomo arrivano troppo vicini si ricomincia dalla mira, senza morire.
## Prima della mira il cane, scappato alle spalle di Kilgore, torna e si ferma accanto a lui, girato contro l'uomo: da li' in poi
## lo si difende. Un grilletto (LT, tasto destro) mira e stringe l'inquadratura, l'altro (RT, tasto sinistro) spara; senza mirare
## i colpi si allargano. Ucciso l'uomo il cane si volta verso Kilgore e diventa l'alleato.
## La regia della cutscene sta in scenes/cane/cutscene.tscn (AnimationPlayer "Regia", animazioni "entrata" e "arriva"): si modifica
## in Godot, F6 la fa vedere da sola. Qui ci sono l'aggancio al gioco e il minigioco di tiro.

const SCENA := "res://scenes/cane/cutscene.tscn"
const FLAG := "cane_vetta"            # "visto" a scena partita, "salvato" a uomo ucciso
const VICINO := 30.0                  # celle dal cuore della vetta gelata (SEEDS[5]) a cui parte la scena
const VISTA := 56.0
const VITE_UOMO := 3
const COLPI_PER_PERDERE := 6          # colpi vicini dell'uomo prima che il colpo vada a segno e si ricominci
const CADENZA_UOMO := 2.4
const CADENZA_ARMA := 0.45
const SENSO := 0.0026
const FOV_LIBERO := 78.0
const FOV_MIRA := 40.0
const ROSA := 0.06                    # quanto si allargano i colpi sparati senza mirare (radianti)

var gm                                 # Main (nullo con F6)
var fine := Callable()
var fase := "scena"                    # scena -> tiro -> caduto -> cane -> fine
var yaw := 0.0
var pitch := 0.0
var vita := VITE_UOMO
var colpi_subiti := 0
var tentativi := 1
var _prima := {}
var _t := 0.0
var _arma_t := 0.0
var _uomo_t := CADENZA_UOMO
var _base_uomo := Vector3.ZERO
var _pronta := false
var _mirino: CanvasLayer
var _rosso: ColorRect
var _pistola: Node3D
var _croce: Control
var _aiuto: Label
var mira := 0.0                        # 0 = braccio basso, 1 = mira piena
var mira_forzata := false              # per la prova
var _rt_prima := false
var _ha_mirato := false
var _ha_sparato := false
var _caduto_t := 0.0
var _mouse_prima := Input.MOUSE_MODE_VISIBLE
var log_colpi: Array = []              # per la prova: [dove, vita rimasta]


# ------------------------------------------------------------------ aggancio al gioco
## vero se la scena e' partita (chiamata a ogni fotogramma)
static func forse(m) -> bool:
	if Story.flags(m).has(FLAG) or m.state != "play" or m.area != "world" or not m.loading_enabled() or not (m.skin is W3DSkin):
		return false
	if not (m.skin as W3DSkin).world_on or Story.urgent(m) or Campaign.sheltering(m):
		return false
	if (m.player.position / 16.0).distance_to(Vector2(m.SEEDS[5])) > VICINO:
		return false
	for e in m.enemies:
		if is_instance_valid(e) and e.awake and e.position.distance_to(m.player.position) < 12.0 * 16.0:
			return false
	return play(m, Callable()) != null


## il punto piu' piatto davanti a Kilgore (rotazione della scena attorno a lui) per l'uomo e il cane
static func _giro(sk: W3DSkin, at: Vector2, verso: Vector2) -> float:
	var base := atan2(-verso.x, -verso.y)
	var best := base
	var best_p := INF
	for k in [0, -1, 1, -2, 2, -3, 3, 4]:
		var th: float = base + float(k) * PI / 4.0
		var lo := INF
		var hi := -INF
		for x in [-6.0, 0.0, 6.0, 12.0]:
			for z in [-22.0, -16.0, -10.0, -4.0, 2.0]:
				var q: Vector2 = at + Vector2(x, z).rotated(-th)
				var e := sk.elev_at(q.x, q.y)
				lo = minf(lo, e)
				hi = maxf(hi, e)
		var pena := (hi - lo) + absf(float(k)) * 0.35
		if pena < best_p:
			best_p = pena
			best = th
	return best


## False se qui non si puo' mostrare (senza mondo 3D): il chiamante va avanti da solo
static func play(m, done: Callable) -> Node3D:
	if not (m.skin is W3DSkin) or m.area != "world" or not (m.skin as W3DSkin).world_on:
		return null
	var sk: W3DSkin = m.skin
	var c: Node3D = (load(SCENA) as PackedScene).instantiate()
	c.gm = m
	c.fine = done
	var at: Vector2 = m.player.position / 16.0      # nel mondo unico le celle di gioco sono gia' le coordinate 3D
	var face: Vector2 = m.player.face if (m.player.face as Vector2).length() > 0.1 else Vector2(0, -1)
	c.position = Vector3(at.x, sk.elev_at(at.x, at.y), at.y)
	c.rotation.y = _giro(sk, at, face)
	c._prima = {"curve": sk.curve, "hud": m.hud.visible, "mouse": Input.mouse_mode, "ora": m.day_t, "meteo": m.weather, "meteo_t": m.weather_t}
	m.day_t = 0.42      # mattina fredda: dalla vetta si deve vedere quello che succede
	m.set_weather("snow")
	m.weather_t = 9999.0
	Story.flags(m)[FLAG] = "visto"
	m.state = "fade"
	m.hud.visible = false
	sk.curve = 0.0
	sk.vp.add_child(c)
	return c


func _ready() -> void:
	var riposo := get_node_or_null("Uomo/Fig/Mosse")      # la posa di riposo (a scatti) sovrascriverebbe braccia e fucile della regia
	if riposo != null:
		riposo.free()
	var regia: AnimationPlayer = $Regia
	if gm == null and has_node("Sole"):
		($Sole as DirectionalLight3D).shadow_enabled = true
	if gm == null:
		_ombre_tutto()
	if gm == null:
		($Rig/Camera as Camera3D).make_current()
		regia.play("entrata")
		if regia.has_animation("arriva"):
			regia.queue("arriva")
		return
	process_priority = 1000      # dopo il motore del mondo, che riaccenderebbe eroe, paesani e nemici
	regia.animation_finished.connect(func(n: StringName):
		if n == &"entrata":
			_cane_arriva()
		else:
			_inizia_tiro())
	if has_node("Sole"):
		($Sole as DirectionalLight3D).shadow_enabled = true
	for nome: String in ["Cielo", "Suolo", "Sole"]:      # in gioco il cielo, il sole e il terreno sono quelli veri
		get_node(nome).free()
	($Schermo/NeroSchermo as Control).modulate.a = 1.0
	var sk: W3DSkin = gm.skin
	sk._disegno_luce($Uomo)
	sk._disegno_luce($Husky)
	($Rig/Camera as Camera3D).far = 260.0
	for i in 3:
		await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	gm.ensure_area(gm.player.position, 3)
	sk.fade_a = 20.0      # in modo sincrono solo il paesaggio vicino: il resto arriva a poco a poco durante la scena
	var qui: Vector2 = sk.pos
	sk.pos = gm.player.position / 16.0 - sk.world_off
	sk._stream(true)
	sk.pos = qui
	for i in 20:
		await get_tree().process_frame
	# con il paesaggio vicino pronto si cerca il punto piu' piano e libero attorno alla vetta gelata, e li' si porta la scena
	var luogo := _trova_luogo(sk)
	if not luogo.is_empty():
		await _porta_scena(sk, luogo, qui)
		_pulisci_sentiero(true)
		for i in 30:
			await get_tree().process_frame
	print("CANE luogo: ", luogo)
	print("CANE pronta ms=", Time.get_ticks_msec() - t0)
	_base_uomo = ($Uomo as Node3D).position
	_pronta = true
	_ombre_tutto()
	($Rig/Camera as Camera3D).make_current()
	regia.play("entrata")


func _process(dt: float) -> void:
	_orme(dt)
	if gm == null or is_queued_for_deletion():
		return
	var sk: W3DSkin = gm.skin
	gm.hud.visible = false
	sk._mp("hero_see", 0.0)
	# in prima persona il corpo di Kilgore starebbe davanti all'obiettivo
	_attori(false, fase == "scena" and ($Regia as AnimationPlayer).current_animation != "arriva")
	sk.curve = 0.0
	sk.fade_a = VISTA
	gm.state = "fade"
	($Rig/Camera as Camera3D).make_current()
	_suolo(sk)
	if not _pronta:
		return
	_t += dt
	match fase:
		"scena":
			if _t > 1.5 and (Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("ui_accept")):
				var regia: AnimationPlayer = $Regia
				var era := regia.current_animation
				regia.seek(regia.current_animation_length - 0.02, true)
				if era == "entrata":
					_t = 0.0
					_cane_arriva()
				else:
					_inizia_tiro()
		"tiro":
			_tiro(dt)
		"caduto":
			_caduto_t += dt
			if _caduto_t > 1.4:
				_cane_torna()
		"cane":
			_caduto_t += dt
			_guarda(dt)
			if _caduto_t > 6.1:
				_chiudi()


## alla vetta ci sono solo loro tre: paesani, nemici e animali del mondo non si vedono finche' dura la scena
func _attori(si: bool, eroe: bool) -> void:
	var sk: W3DSkin = gm.skin
	var io: int = gm.player.get_instance_id()
	for id in sk.dyn:
		var n: Variant = sk.dyn[id].get("node")
		if is_instance_valid(n):
			(n as Node3D).visible = eroe if id == io else si


## chiamata dalle tracce della regia
func suono(nome: String) -> void:
	if gm != null:
		gm.snd(nome)
	else:
		load("res://scripts/suono_prova.gd").suona(self, nome, ($Regia as AnimationPlayer).current_animation_position)


## un verso del cane: il suo suono se c'e', altrimenti quello di ripiego
func verso(nome: String, ripiego: String) -> void:
	if gm != null:
		gm.snd2(nome, ripiego)


## il cane torna da Kilgore PRIMA dello scontro (animazione "arriva" della regia)
func _cane_arriva() -> void:
	var regia: AnimationPlayer = $Regia
	if regia.has_animation("arriva"):
		regia.play("arriva")
	else:
		_inizia_tiro()


# ------------------------------------------------------------------ la mira
func _inizia_tiro() -> void:
	if fase != "scena":
		return
	fase = "tiro"
	var cam: Camera3D = $Rig/Camera
	yaw = cam.rotation.y
	pitch = cam.rotation.x
	_uomo_t = CADENZA_UOMO
	_mouse_prima = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	($Schermo/NeroSchermo as Control).modulate.a = 0.0
	if _mirino == null:
		_costruisci_mirino()
	_mirino.visible = true
	_pistola.visible = true
	gm.snd("cock")


func _costruisci_mirino() -> void:
	_mirino = CanvasLayer.new()
	_mirino.name = "Mirino"
	add_child(_mirino)
	var croce := Control.new()
	_croce = croce
	croce.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	croce.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mirino.add_child(croce)
	for r: Rect2 in [Rect2(-9, -1, 6, 2), Rect2(3, -1, 6, 2), Rect2(-1, -9, 2, 6), Rect2(-1, 3, 2, 6)]:
		var b := ColorRect.new()
		b.color = Color(0.95, 0.95, 0.9, 0.85)
		b.position = r.position
		b.size = r.size
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		croce.add_child(b)
	_rosso = ColorRect.new()
	_rosso.color = Color(0.7, 0.0, 0.0, 0.0)
	_rosso.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rosso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mirino.add_child(_rosso)
	# i comandi, finche' non si e' mirato e sparato
	_aiuto = Label.new()
	_aiuto.add_theme_font_override("font", Game.font())
	_aiuto.add_theme_font_size_override("font_size", 16)
	_aiuto.add_theme_color_override("font_color", Color(0.92, 0.9, 0.82))
	_aiuto.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_aiuto.add_theme_constant_override("outline_size", 4)
	_aiuto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aiuto.anchor_left = 0.0
	_aiuto.anchor_right = 1.0
	_aiuto.anchor_top = 0.88
	_aiuto.anchor_bottom = 0.95
	_aiuto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mirino.add_child(_aiuto)
	# l'arma vera del giocatore in mano, in basso a destra
	_pistola = Node3D.new()
	_pistola.name = "ArmaInMano"
	($Rig/Camera as Camera3D).add_child(_pistola)
	_pistola.position = Vector3(0.2, -0.17, -0.5)
	_pistola.scale = Vector3.ONE * 0.62
	_arma_vera(_pistola)
	_pistola.rotation = Vector3(0.05, 0.12, 0)


## copia dalla scena del giocatore il modello dell'arma che ha equipaggiata (Disegni.arma_di) e lo orienta in avanti
func _arma_vera(dove: Node3D) -> void:
	var cls := "negromante"
	var fam := "pistol"
	if gm != null and gm.player != null:
		cls = str(gm.player.cls)
		fam = str(gm.player.weapon()["f"])
	var scena := load("res://scenes/personaggi/%s.tscn" % str(Disegni.CLASSI.get(cls, "eroe"))) as PackedScene
	if scena == null:
		return
	var fig := scena.instantiate()
	var nome := Disegni.arma_di(fam)
	var src := fig.find_child("Arma_" + nome, true, false) as Node3D
	if src != null:
		var copia := src.duplicate() as Node3D
		copia.visible = true
		copia.position = Vector3.ZERO
		copia.rotation = Vector3.ZERO
		copia.scale = Vector3.ONE
		if nome in ["pistola", "fucile"]:
			copia.rotation.y = PI          # la canna guarda +Z nel braccio, in camera va verso -Z
		else:
			copia.rotation.x = PI * 0.5    # lame e aste partono dalla mano verso il basso: si portano in avanti
			copia.scale = Vector3.ONE * 0.45
			copia.position = Vector3(0.0, -0.05, 0.1)
			var punta := _verso_punta(copia)
			if nome != "arco" and punta != Vector3.ZERO:      # la punta (o la pietra del bastone) va avanti e un po' in alto
				copia.basis = Basis(Quaternion(punta, Vector3(-0.12, 0.38, -1.0).normalized())).scaled(Vector3.ONE * 0.62)
		dove.add_child(copia)
		for mi in copia.find_children("*", "GeometryInstance3D", true, false):
			(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fig.queue_free()


## dal manico (legno o cuoio) alla punta dell'arma (metallo o pietra), nello spazio del suo nodo
func _verso_punta(arma: Node3D) -> Vector3:
	var manico := Vector3.ZERO
	var punta := Vector3.ZERO
	var nm := 0
	var np := 0
	for mi: MeshInstance3D in arma.find_children("*", "MeshInstance3D", false, false):
		var centro: Vector3 = (mi.transform * mi.get_aabb()).get_center()
		var n := str(mi.name)
		if n.begins_with("Legno") or n.begins_with("Cuoio"):
			manico += centro
			nm += 1
		elif not n.begins_with("Oro"):
			punta += centro
			np += 1
	if nm == 0 or np == 0:
		return Vector3.ZERO
	return (punta / np - manico / nm).normalized()


## la scia del colpo: una riga di luce che dura un istante, dall'arma a dove e' arrivato
func _scia(da: Vector3, a: Vector3) -> void:
	var l := (a - da).length()
	if l < 0.1:
		return
	var bx := BoxMesh.new()
	bx.size = Vector3(0.025, 0.025, l)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.albedo_color = Color(1.0, 0.86, 0.5, 0.9)
	var mi := MeshInstance3D.new()
	mi.mesh = bx
	mi.material_override = mt
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.look_at_from_position((da + a) * 0.5, a, Vector3.UP)
	var luce := OmniLight3D.new()
	luce.light_color = Color(1.0, 0.8, 0.5)
	luce.light_energy = 3.0
	luce.omni_range = 5.0
	add_child(luce)
	luce.global_position = da
	var tw := create_tween()
	tw.tween_property(mt, "albedo_color:a", 0.0, 0.14)
	tw.parallel().tween_property(luce, "light_energy", 0.0, 0.1)
	tw.tween_callback(mi.queue_free)
	tw.tween_callback(luce.queue_free)


func _input(ev: InputEvent) -> void:
	if fase != "tiro" and fase != "caduto" and fase != "cane":
		return
	if ev is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := ev as InputEventMouseMotion
		var fine_mira := lerpf(1.0, FOV_MIRA / FOV_LIBERO, mira)      # mirando la mano e' piu' ferma
		yaw -= mm.relative.x * SENSO * fine_mira
		pitch = clampf(pitch - mm.relative.y * SENSO * fine_mira, -1.2, 1.2)
	elif fase == "tiro" and ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		spara()


func _tiro(dt: float) -> void:
	var cam: Camera3D = $Rig/Camera
	var aim := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	mira = move_toward(mira, 1.0 if _vuole_mirare() else 0.0, dt * 4.5)
	var m := smoothstep(0.0, 1.0, mira)
	if aim.length() > 0.25:
		var piano := lerpf(1.0, 0.4, m)
		yaw -= aim.x * 2.4 * piano * dt
		pitch = clampf(pitch - aim.y * 1.8 * piano * dt, -1.2, 1.2)
	cam.position = Vector3(0, 1.7, 0)
	cam.rotation = Vector3(pitch, yaw, 0)
	cam.fov = lerpf(FOV_LIBERO, FOV_MIRA, m)
	_croce.modulate.a = lerpf(0.35, 1.0, m)
	_croce.scale = Vector2.ONE * lerpf(2.6, 1.0, m)
	_ha_mirato = _ha_mirato or mira > 0.9
	_aiuto.text = "LT  MIRA     RT  SPARA" if gm.use_pad else "TASTO DESTRO  MIRA     TASTO SINISTRO  SPARA"
	if _ha_mirato and _ha_sparato:
		_aiuto.modulate.a = maxf(0.0, _aiuto.modulate.a - dt * 0.8)
	_arma_t = maxf(0.0, _arma_t - dt)
	_pistola.position = Vector3(0.2, -0.17 + _arma_t * 0.04, -0.5 + _arma_t * 0.14).lerp(Vector3(0.12, -0.17 + _arma_t * 0.03, -0.9 + _arma_t * 0.12), m)
	_pistola.rotation.x = 0.05 + _arma_t * 0.5
	var rt := false
	for pad in Input.get_connected_joypads():
		rt = rt or Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_RIGHT) > 0.5
	if Input.is_action_just_pressed("attack") or (rt and not _rt_prima):
		spara()
	_rt_prima = rt
	_rosso.color.a = maxf(0.0, _rosso.color.a - dt * 1.4)
	# l'uomo si sposta di lato e ti punta; ogni tanto spara, e il colpo arriva vicino
	var uomo: Node3D = $Uomo
	uomo.position = _base_uomo + Vector3.RIGHT * sin(_t * 0.8) * 0.5
	uomo.rotation.y = _verso_locale(uomo.position, Vector3.ZERO)
	_uomo_t -= dt
	if _uomo_t <= 0.0:
		_uomo_t = CADENZA_UOMO
		_uomo_spara()


## il grilletto sinistro, il tasto destro del mouse o il tasto della parata
func _vuole_mirare() -> bool:
	if mira_forzata or Input.is_action_pressed("parry") or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		return true
	for pad in Input.get_connected_joypads():
		if Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_LEFT) > 0.4:
			return true
	return false


func _verso_locale(da: Vector3, a: Vector3) -> float:
	return atan2(a.x - da.x, a.z - da.z)


## a ogni sparo il cane si schiaccia a terra e gira il muso, poi torna a ringhiare contro l'uomo
func _cane_sussulta() -> void:
	var mosse := $Husky/Fig/Mosse as AnimationPlayer
	if fase != "tiro" or not mosse.has_animation(&"sussulto"):
		return
	mosse.play(&"sussulto", 0.05)
	mosse.seek(0.0)
	mosse.clear_queue()
	mosse.queue(&"ringhio")


func _uomo_spara() -> void:
	colpi_subiti += 1
	_cane_sussulta()
	var lampo: OmniLight3D = $Uomo/Lampo
	lampo.light_energy = 7.0
	get_tree().create_timer(0.09).timeout.connect(func():
		if is_instance_valid(lampo):
			lampo.light_energy = 0.0)
	gm.snd("shot")
	gm.shake(1.8)
	if colpi_subiti >= COLPI_PER_PERDERE:
		_rosso.color.a = 1.0
		gm.snd("hurt")
		_riprova()
	else:
		_rosso.color.a = 0.28
		gm.snd("hit")


## troppi colpi vicini: nero, e si ricomincia dalla mira (l'uomo torna intero, niente morte vera)
func _riprova() -> void:
	tentativi += 1
	colpi_subiti = 0
	vita = VITE_UOMO
	_uomo_t = CADENZA_UOMO * 1.6
	_t = 0.0


## il colpo di Kilgore: dal centro dello schermo dritto davanti; il corpo dell'uomo e' una capsula, la testa una sfera
func spara() -> bool:
	if fase != "tiro" or _arma_t > 0.0:
		return false
	_arma_t = CADENZA_ARMA
	_ha_sparato = true
	_cane_sussulta()
	if gm != null and gm.player != null:
		_arma_t = clampf(float(Rpg.FAM[str(gm.player.weapon()["f"])]["lcd"]) * 1.4, 0.3, 0.9)
	gm.snd("shot")
	gm.shake(1.2)
	var largo := ROSA * (1.0 - smoothstep(0.0, 1.0, mira))
	var storto := Vector3(randf_range(-largo, largo), randf_range(-largo, largo), 0.0)
	var origine := global_transform * Vector3(0, 1.7, 0)
	var dir: Vector3 = global_basis * (Basis.from_euler(Vector3(pitch, yaw, 0) + storto) * Vector3(0, 0, -1))
	var uomo: Node3D = $Uomo
	var piedi := uomo.global_position
	var dove := ""
	var testa := _dist_raggio(origine, dir, piedi + Vector3(0, 1.62, 0), piedi + Vector3(0, 1.62, 0)) < 0.26
	if testa:
		dove = "testa"
	elif _dist_raggio(origine, dir, piedi + Vector3(0, 0.15, 0), piedi + Vector3(0, 1.4, 0)) < 0.46:
		dove = "corpo"
	var arriva := origine + dir * (origine.distance_to(piedi) if dove != "" else 45.0)
	_scia(($Rig/Camera as Camera3D).global_transform * Vector3(0.16, -0.12, -1.1), arriva)
	if dove == "":
		log_colpi.append(["fuori", vita])
		return false
	vita -= 2 if dove == "testa" else 1
	log_colpi.append([dove, vita])
	gm.snd("kill" if vita <= 0 else "hit")
	var corpo := $Uomo/Fig/Verso/Corpo as Node3D
	if vita > 0:
		var tw := create_tween()      # il contraccolpo
		tw.tween_property(corpo, "rotation:x", -0.3, 0.07)
		tw.tween_property(corpo, "rotation:x", 0.0, 0.25)
	else:
		_uomo_cade()
	return true


## distanza del segmento [a, b] dal raggio (solo davanti all'origine)
func _dist_raggio(o: Vector3, d: Vector3, a: Vector3, b: Vector3) -> float:
	var best := INF
	for i in 9:
		var p := a.lerp(b, i / 8.0) - o
		var t := p.dot(d)
		if t > 0.0:
			best = minf(best, (p - d * t).length())
	return best


func _uomo_cade() -> void:
	fase = "caduto"
	_caduto_t = 0.0
	var uomo: Node3D = $Uomo
	uomo.rotation.y = _verso_locale(uomo.position, Vector3.ZERO)
	var tw := create_tween()
	tw.tween_property(uomo, "rotation:x", -PI / 2.0, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property($Uomo/Fig/Verso/Corpo/Braccio_dx, "rotation:x", -0.2, 0.5)
	tw.parallel().tween_property($Uomo/Fig/Verso/Corpo/Braccio_sx, "rotation:x", -0.2, 0.5)
	_pistola.visible = false
	_mirino.visible = false
	Story.flags(gm)[FLAG] = "salvato"
	cam_libera()


func cam_libera() -> void:
	var cam: Camera3D = $Rig/Camera
	cam.rotation = Vector3(pitch, yaw, 0)


# ------------------------------------------------------------------ il cane si volta
## e' gia' accanto a Kilgore: caduto l'uomo smette di puntarlo, si gira e gli viene vicino
func _cane_torna() -> void:
	fase = "cane"
	_caduto_t = 0.0
	var cane: Node3D = $Husky
	($Regia as AnimationPlayer).stop(true)      # senza riavvolgerla: il primo fotogramma e' nero
	var da := cane.position
	var a := Vector3(-0.95, 0, -1.75)
	cane.visible = true
	var mosse := $Husky/Fig/Mosse as AnimationPlayer
	mosse.clear_queue()
	mosse.play(&"cammina", 0.15)
	var tw := create_tween()
	tw.tween_property(cane, "rotation:y", cane.rotation.y - angle_difference(_verso_locale(a, Vector3.ZERO), cane.rotation.y), 1.5).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(cane, "position", da.lerp(a, 0.5) + Vector3(-0.35, 0, -0.25), 0.8).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(cane, "position", a, 0.9).set_delay(0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): mosse.play(&"guarda", 0.2))


## si puo' ancora guardare intorno, ma la camera cerca da sola il cane
func _guarda(dt: float) -> void:
	var cam: Camera3D = $Rig/Camera
	var aim := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if aim.length() > 0.25:
		yaw -= aim.x * 2.4 * dt
		pitch = clampf(pitch - aim.y * 1.8 * dt, -1.2, 1.2)
	cam.fov = lerpf(cam.fov, 62.0, minf(1.0, dt * 2.0))
	if _caduto_t > 0.5:
		var cane: Vector3 = ($Husky as Node3D).position + Vector3(0, 0.45, 0)
		var d := cane - Vector3(0, 1.7, 0)
		yaw = lerp_angle(yaw, atan2(-d.x, -d.z), minf(1.0, dt * 1.4))
		pitch = lerpf(pitch, atan2(d.y, Vector2(d.x, d.z).length()), minf(1.0, dt * 1.4))
	cam.rotation = Vector3(pitch, yaw, 0)
	if _caduto_t > 5.0:
		($Schermo/NeroSchermo as Control).modulate.a = clampf((_caduto_t - 5.0) / 1.0, 0.0, 1.0)


func _chiudi() -> void:
	_ombre_ripristina()
	if gm != null:
		_pulisci_sentiero(false)
	if gm == null or is_queued_for_deletion():
		return
	fase = "fine"
	var sk: W3DSkin = gm.skin
	if str(Story.flags(gm).get(FLAG, "")) == "salvato":
		var dove := ($Husky as Node3D).global_position
		CaneAlleato.dopo_la_scena(gm, Vector2(dove.x, dove.z) * 16.0)      # da qui segue Kilgore (cane_alleato.gd)
	sk.curve = _prima["curve"]
	sk._mp("hero_see", 1.0)
	_attori(true, true)
	gm.day_t = _prima["ora"]
	gm.set_weather(_prima["meteo"])
	gm.weather_t = _prima["meteo_t"]
	sk.cam.make_current()
	Input.mouse_mode = _mouse_prima if _mouse_prima != Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_VISIBLE
	gm.hud.visible = _prima["hud"]
	gm.state = "play"
	gm.save_game()
	queue_free()
	if fine.is_valid():
		fine.call()


## La vetta gelata e' un bosco fitto: la scena si gira su un SENTIERO, che e' l'unico tratto libero. Si cerca, nei
## dintorni del cuore della vetta, il punto dove Kilgore ha davanti 14 m di sentiero dritto (le strade della mappa di
## gioco sono note ovunque, anche dove il paesaggio non e' ancora caricato). Vuoto se non c'e'.
func _trova_luogo(sk: W3DSkin) -> Dictionary:
	var centro := Vector2(gm.SEEDS[5]) + Vector2(2, 2)
	var qui: Vector2 = gm.player.position / 16.0
	var migliore := {}
	var pena_min := INF
	for dx in range(-44, 45, 2):
		for dz in range(-44, 45, 2):
			var at := centro + Vector2(dx, dz)
			if sk._game_road_dist(at - sk.world_off) > -0.2:
				continue
			for k in 16:
				var th := TAU * k / 16.0
				var fuori := 0
				var cattivi := 0.0
				var lo := INF
				var hi := -INF
				for z in range(0, -15, -1):
					var q: Vector2 = at + Vector2(0, z).rotated(-th)
					if sk._game_road_dist(q - sk.world_off) > -0.2:
						fuori += 1
					if gm.block.has(Vector2i(q.floor())):
						cattivi += 1.0
					var e := sk.elev_at(q.x, q.y)
					lo = minf(lo, e)
					hi = maxf(hi, e)
				var pena := float(fuori) * 4.0 + cattivi * 6.0 + (hi - lo) * 1.2 + qui.distance_to(at) * 0.12
				if pena < pena_min:
					pena_min = pena
					migliore = {"at": at, "giro": th, "pena": snappedf(pena, 0.01), "fuori": fuori, "dislivello": snappedf(hi - lo, 0.01)}
	return migliore


func _porta_scena(sk: W3DSkin, luogo: Dictionary, qui: Vector2) -> void:
	var at: Vector2 = luogo["at"]
	position = Vector3(at.x, sk.elev_at(at.x, at.y), at.y)
	rotation.y = luogo["giro"]
	gm.player.position = at * 16.0
	gm.player.face = Vector2(-sin(float(luogo["giro"])), -cos(float(luogo["giro"])))
	gm.ensure_area(gm.player.position, 3)
	sk.pos = gm.player.position / 16.0 - sk.world_off
	sk._stream(true)
	sk.pos = qui
	for i in 20:
		await get_tree().process_frame


## il terreno non e' piano: l'uomo e il cane poggiano sul suolo vero, e la camera non finisce mai sotto la neve
func _suolo(sk: W3DSkin) -> void:
	for nome: String in ["Uomo", "Husky"]:
		if fase == "caduto" and nome == "Uomo":
			continue
		var a := get_node(nome) as Node3D
		var fig := a.get_node("Fig") as Node3D
		var g := a.global_position
		fig.position.y = (sk.elev_at(g.x, g.z) - g.y) / a.scale.y
	var rig := $Rig as Node3D
	rig.position.y = 0.0
	var cg: Vector3 = ($Rig/Camera as Camera3D).global_position
	rig.position.y = maxf(0.0, sk.elev_at(cg.x, cg.z) + 0.9 - cg.y)


# ------------------------------------------------------------------ ombre per tutti e orme del cane
var _ombre_prima: Array = []      # [mesh, impostazione originale]
var _orma_ultima := Vector3(1e9, 0, 0)
var _orma_lato := 1.0
var _orma_mat: StandardMaterial3D
var _orme_nodo: Node3D


## figure, oggetti della scena e mondo attorno proiettano e ricevono ombre (a scena finita tutto torna com'era)
func _ombre_tutto() -> void:
	var radici: Array = []
	if gm != null:
		radici.append(gm.skin.static_root)
	for nome: String in ["Uomo", "Husky", "Suolo"]:
		if has_node(nome):
			radici.append(get_node(nome))
	for r: Node in radici:
		if r == null:
			continue
		for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
			if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and m.get_aabb().size.length() > 0.12:
				_ombre_prima.append([m, m.cast_shadow])
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if has_node("Uomo/Lampo"):
		($Uomo/Lampo as OmniLight3D).shadow_enabled = true      # il lampo dello sparo proietta ombre


func _ombre_ripristina() -> void:
	for r: Array in _ombre_prima:
		if is_instance_valid(r[0]):
			(r[0] as MeshInstance3D).cast_shadow = r[1]
	_ombre_prima.clear()


## il cane lascia nella neve piccoli avvallamenti, a coppie sui due lati: ovali morbidi, solo piu scuri della neve, di
## piu dal lato in ombra (decalcomanie sul suolo, nessuna forma di zampa)
var _orma_tex: ImageTexture


func _orma_texture() -> ImageTexture:
	if _orma_tex != null:
		return _orma_tex
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var u := (float(x) + 0.5) / n * 2.0 - 1.0
			var v := (float(y) + 0.5) / n * 2.0 - 1.0
			var r := sqrt(u * u + v * v * 0.75)
			var fondo := smoothstep(1.0, 0.25, r)      # la conca
			var ombra := clampf(0.5 + 0.5 * (-u * 0.7 - v * 0.7) / maxf(r, 0.2), 0.0, 1.0)      # luce da un lato: l'altro e' in ombra
			var scuro := fondo * (0.35 + 0.45 * ombra)
			img.set_pixel(x, y, Color(0.2, 0.23, 0.32, scuro * 0.8))
	_orma_tex = ImageTexture.create_from_image(img)
	return _orma_tex


func _orme(_dt: float) -> void:
	if not has_node("Husky") or is_queued_for_deletion():
		return
	var h := $Husky as Node3D
	var p := h.global_position
	if gm != null and not _pronta:
		return
	if _orma_ultima.x > 1e8:
		_orma_ultima = p
		return
	var d := Vector3(p.x - _orma_ultima.x, 0, p.z - _orma_ultima.z)
	if d.length() < 0.42:
		return
	if _orme_nodo == null:
		_orme_nodo = Node3D.new()
		_orme_nodo.name = "Orme"
		add_child(_orme_nodo)
	var dir := d.normalized()
	var lat := Vector3(-dir.z, 0, dir.x) * 0.09 * _orma_lato
	var qui := p + lat
	var dc := Decal.new()
	dc.texture_albedo = _orma_texture()
	dc.size = Vector3(0.2, 0.6, 0.27)
	dc.upper_fade = 0.2
	dc.lower_fade = 0.2
	_orme_nodo.add_child(dc)
	dc.global_position = Vector3(qui.x, p.y + 0.05, qui.z)
	dc.rotation.y = atan2(dir.x, dir.z)
	_orma_ultima = p
	_orma_lato = -_orma_lato






var _zone_tolte: Array = []      # zone cancellate attorno al sentiero durante la scena (come quelle dell'editor F12)


## ai lati del sentiero si tolgono colonne, pilastri e altri ingombri: resta spazio libero attorno al cane e all'uomo.
## Sono zone cancellate in memoria: a scena finita si tolgono e il blocco si ricostruisce com'era.
func _pulisci_sentiero(togli: bool) -> void:
	var sk: W3DSkin = gm.skin
	var chiavi := {}
	if togli:
		for lz in [-1.0, -6.0, -11.0, -16.0]:
			for lx in [-6.0, 6.0]:
				var g := to_global(Vector3(lx, 0, lz))
				var zona := [snappedf(g.x - sk.world_off.x, 0.01), snappedf(g.z - sk.world_off.y, 0.01), 5.0]      # coordinate dei blocchi: cella meno world_off
				_zone_tolte.append(zona)
				sk.ed_erase.append(zona)
	for z: Array in _zone_tolte:
		for kx in range(floori((float(z[0]) - 6.0) / W3D.CHS), floori((float(z[0]) + 6.0) / W3D.CHS) + 1):
			for kz in range(floori((float(z[1]) - 6.0) / W3D.CHS), floori((float(z[1]) + 6.0) / W3D.CHS) + 1):
				chiavi[Vector2i(kx, kz)] = true
	if not togli:
		for z: Array in _zone_tolte:
			sk.ed_erase.erase(z)
		_zone_tolte.clear()
	for k: Vector2i in chiavi:
		if sk.chunks.has(k) and not sk.job_keys.has(k):
			sk._enqueue(k)
