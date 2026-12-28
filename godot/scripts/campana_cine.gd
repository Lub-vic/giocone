class_name CampanaCine
extends Node3D
## LA CUTSCENE FINALE DELLA FASE 1, alla Campana dei Condannati: la torre sull'altura e, a ogni rintocco, il mondo che
## per un lampo diventa un altro. La regia sta tutta in scenes/campana/cutscene.tscn: camera, stacchi, rintocchi e
## lampi sono nodi e tracce dell'AnimationPlayer "finale", da spostare in Godot (F6 la fa vedere da sola).
## Qui c'e' solo l'aggancio al gioco.

const SCENA := "res://scenes/campana/cutscene.tscn"
const TORRE := "res://scenes/campana/torre.tscn"
## dal punto dell'oggetto "campana" (la porta) al centro della torre, in celle
const CENTRO := Vector2(-0.5, -4.5)
const VISTA := 175.0       # fin dove si disegna il mondo durante la cutscene

## falso nel deserto: spariscono il terreno e il bosco, restano le dune e gli alberi secchi
@export var terreno := true

var gm                       # Main (nullo nell'editor)
var fine := Callable()
var _t := 0.0
var _prima := {}
const ATTESA_MAX_MS := 2000      # al nero non piu' di cosi': il paesaggio lontano finisce di costruirsi durante la scena
var _pronta := false
var _gia_pronto := false     # il paesaggio era gia' costruito quando la scena e' partita


## dove sorge la torre, in celle (senza l'arena: dove si trova l'eroe)
static func centro_torre(m) -> Vector2:
	for a in m.arenas:
		if a["def"]["id"] == "a_vil":
			return (a["pos"] as Vector2) / 16.0 + CENTRO
	return m.player.position / 16.0


## con la grafica nuova la torre e il bosco attorno sono quelli gotici (campana_nuova_costruisci.gd): stessi nodi, altra mesh
static func veste(torre: Node3D) -> void:
	for q: Array in [["Pietre", "torre", "torre_gotica"], ["Bosco", "bosco", "bosco_gotico"]]:
		var mi := torre.get_node_or_null(str(q[0])) as MeshInstance3D
		if mi != null:
			mi.mesh = load("res://scenes/campana/mesh/%s.res" % q[2 if RovineVere.nuova else 1])


## chiamata mentre si va alla campana: il paesaggio fino all'orizzonte si costruisce un po' per volta, cosi' quando la
## scena parte c'e' gia' e il gioco non si ferma
static func prepara(m) -> void:
	var sk: W3DSkin = m.skin
	if sk.vasto.z > 0.0 or m.area != "world" or not sk.world_on:
		return
	var at := centro_torre(m)
	m.ensure_area(at * 16.0, 3)
	var c := at - sk.world_off
	sk.vasto = Vector3(c.x, c.y, VISTA + 55.0)


static func play(m, done: Callable) -> CampanaCine:
	var sk: W3DSkin = m.skin
	var at := centro_torre(m)
	var c: CampanaCine = (load(SCENA) as PackedScene).instantiate()
	c.gm = m
	c.fine = done
	c.position = Vector3(at.x, 0.0, at.y)
	c._prima = {"pos": m.player.position, "curve": sk.curve, "hud": m.hud.visible, "ora": m.day_t, "meteo": m.weather, "meteo_t": m.weather_t}
	m.state = "fade"
	m.hud.visible = false
	# l'eroe sta alle spalle della camera: mondo e luci si caricano attorno a lui
	var verso: Vector2 = c.get_meta("verso")
	m.player.position = (at - verso * 24.0) * 16.0
	m.day_t = 0.3
	m.set_weather("")
	m.weather_t = 9999.0
	sk.curve = 0.0
	if sk.weather3d != null:
		sk.weather3d.subito()      # la pioggia di prima non resta nei primi secondi
	# pronto = si stava costruendo in anticipo e i blocchi ci sono quasi tutti (i rifacimenti in coda non contano)
	c._gia_pronto = sk.vasto.z > 0.0 and sk.chunks.size() >= int(PI * sk.vasto.z * sk.vasto.z / (W3D.CHS * W3D.CHS) * 0.9)
	sk.vp.add_child(c)
	return c


func _ready() -> void:
	var regia: AnimationPlayer = $Regia
	regia.animation_finished.connect(func(_n): _chiudi())
	if gm == null:
		($Quota/Camera as Camera3D).make_current()
		regia.play("finale")
		return
	var sk: W3DSkin = gm.skin
	# la torre della scena prende il posto di quella del mondo (che il gioco nasconde quando l'eroe e' lontano)
	veste($Torre)
	for pezzo: MeshInstance3D in $Torre.find_children("*", "MeshInstance3D"):
		pezzo.material_override = sk.mat
	($Torre/Campana as Node3D).visible = false
	# visioni e camera seguono il terreno; gli alberi secchi li alza lo shader del gioco
	$Quota.position.y = sk.elev_at(position.x, position.z)
	($Secco as MeshInstance3D).material_override = sk.mat
	# dietro il nero si carica il paesaggio fino all'orizzonte
	for i in 3:
		await get_tree().process_frame
	gm.ensure_area(gm.player.position, 3)
	# niente costruzioni in un colpo solo (fermavano il gioco): se ci si e' arrivati camminando il paesaggio c'e' gia'
	# (vedi prepara) e si parte subito; altrimenti si aspetta dietro al nero, un po' per fotogramma
	if not _gia_pronto:
		sk.job_boost = true
		var inizio := Time.get_ticks_msec()
		for i in 8:
			await get_tree().process_frame
		while not sk.jobs.is_empty() and Time.get_ticks_msec() - inizio < ATTESA_MAX_MS:
			await get_tree().process_frame
		# la scena parte con il paesaggio vicino; il resto arriva nei fotogrammi (budget normale del paesaggio preparato)
		sk.job_boost = false
	_luci_e_ombre()
	_pronta = true
	($Quota/Camera as Camera3D).make_current()
	regia.play("finale")


func _process(dt: float) -> void:
	if gm == null:
		return
	var sk: W3DSkin = gm.skin
	sk.curve = 0.0
	sk.fade_a = VISTA
	sk.sun.shadow_normal_bias = 3.0      # le ombre arrivano lontano: di taglio sui contrafforti facevano le righe
	gm.state = "fade"
	($Quota/Camera as Camera3D).make_current()
	_mondo(terreno)
	if _pronta:
		_t += dt
		if _t > 1.5 and (Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("ui_accept")):
			_chiudi()


## accende il mondo di adesso oppure quello morto
func _mondo(vivo: bool, fine_scena := false) -> void:
	for k in gm.skin.chunks:
		(gm.skin.chunks[k]["node"] as Node3D).visible = vivo
	($Torre/Bosco as Node3D).visible = vivo
	for torre in get_tree().get_nodes_in_group("torre_campana"):
		# il gioco puo' riaccendere la torre del mondo: si spengono i suoi pezzi, campana compresa
		for pezzo: Node3D in torre.get_children():
			pezzo.visible = fine_scena
	($Secco as Node3D).visible = not vivo


## chiamata dalle tracce della regia: un rintocco, piu' o meno forte
func rintocco(forza: float) -> void:
	var a: AudioStreamPlayer = $Rintocco
	a.pitch_scale = 0.72
	a.volume_db = linear_to_db(clampf(forza, 0.05, 1.0))
	a.play()
	if gm != null:
		gm.skin.shake = maxf(gm.skin.shake, forza)


## il colpo che accompagna ogni visione
func tuono(tono: float) -> void:
	var a: AudioStreamPlayer = $Tuono
	a.pitch_scale = tono
	a.play()


func _chiudi() -> void:
	if gm == null or is_queued_for_deletion():
		return
	var sk: W3DSkin = gm.skin
	sk.photo(1.0, 1.0)
	sk.sun.shadow_normal_bias = _prima.get("bias", sk.sun.shadow_normal_bias)
	sk.vasto = Vector3.ZERO
	sk.job_boost = false
	_mondo(true, true)
	gm.player.position = _prima["pos"]
	gm.day_t = _prima["ora"]
	gm.set_weather(_prima["meteo"])
	gm.weather_t = _prima["meteo_t"]
	sk.curve = _prima["curve"]
	sk.cam.make_current()
	gm.hud.visible = _prima["hud"]
	gm.fade.color.a = 1.0
	gm.state = "play"
	queue_free()
	if fine.is_valid():
		fine.call()
	if gm.state == "play":
		gm.create_tween().tween_property(gm.fade, "color:a", 0.0, 0.6)


# ------------------------------------------------------------------ luci e ombre da cinema (solo in gioco)
## ombre vere dalla torre e dagli alberi, una luce calda dalla cella campanaria, aloni sulle finestre del paese e sulla cella
func _luci_e_ombre() -> void:
	var sk: W3DSkin = gm.skin
	sk.photo(1.35, 0.85)
	sk.sun.shadow_enabled = true
	_prima["bias"] = sk.sun.shadow_normal_bias
	for pezzo: MeshInstance3D in $Torre.find_children("*", "MeshInstance3D"):
		pezzo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var cima := Vector3(position.x, $Quota.position.y + 11.3, position.z)
	var cam: Camera3D = $Quota/Camera
	# la cella campanaria illumina la torre e il colle, con le ombre degli alberi
	var l := OmniLight3D.new()
	l.name = "LuceCella"
	l.light_color = Color(1.0, 0.72, 0.4)
	l.light_energy = 3.0
	l.omni_range = 26.0
	l.omni_attenuation = 1.2
	l.shadow_enabled = true
	l.shadow_normal_bias = 5.0
	add_child(l)
	l.global_position = cima + Vector3(0, 0.5, 0) + (cam.global_position - cima).normalized() * 3.5
	# aloni
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(0, 0, 0, 1))
	gr.add_point(0.2, Color(0.35, 0.35, 0.35, 1))
	gr.add_point(0.55, Color(0.04, 0.04, 0.04, 1))
	var tex := GradientTexture2D.new()
	tex.gradient = gr
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.albedo_texture = tex
	mat.albedo_color = Color(1.0, 0.66, 0.34) * 1.1
	mat.disable_receive_shadows = true
	mat.disable_fog = true      # la foschia colorava anche i bordi trasparenti: attorno alla torre si vedeva un quadrato
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE
	var alone := func(p: Vector3, grandezza: float) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.top_level = true
		add_child(mi)
		mi.global_position = p
		mi.scale = Vector3(grandezza, grandezza, 1.0)
	alone.call(cima + (cam.global_position - cima).normalized() * 2.5, 15.0)
	var centro := Vector2(position.x, position.z)
	for k in sk.chunks:
		for lv: Vector4 in sk.chunks[k]["lamps"]:
			var wp := Vector2(lv.x, lv.z) + sk.world_off
			var d := wp.distance_to(centro)
			if d > VISTA or d < 6.0:
				continue
			alone.call(Vector3(wp.x, sk.elev_at(wp.x, wp.y) + lv.y, wp.y), clampf(2.5 + lv.w * 1.5 + d * 0.08, 3.0, 12.0))
