class_name LoggiaCine
extends Node3D
## IL TELEVISORE E LA STANZA ROSSA: i messaggi nel sonno. Riposando, Kilgore vede un televisore a tubo che respira, solo,
## ogni volta in un posto piu' vicino a Vespra (vetta, bosco, palude, margini del villaggio, piazza, in casa), e dietro lo
## schermo un pezzo in piu' della Loggia Nera. Quando arrivano e quando no lo decide ancora W3DDream (stesse condizioni).
## La regia sta in scenes/loggia/cutscene.tscn: "puntata_1".."puntata_6" (e "entrata", tutta intera) nell'AnimationPlayer
## "Regia", da modificare in Godot. Qui ci sono solo i posti, l'aggancio al gioco e il tremolio dello schermo.

const SCENA := "res://scenes/loggia/cutscene.tscn"
## dove sta il televisore in ogni puntata: [bioma (indice di Main.SEEDS), celle di scarto]; "strada": su una via, perche'
## nel bosco l'erba alta lo coprirebbe
const LUOGHI := [[5, Vector2i(0, 6)], [2, Vector2i(5, -4), "strada"], [3, Vector2i(-4, 3)], [0, Vector2i(-26, 16)], [0, Vector2i(0, 5)], [0, Vector2i(0, 5)]]
const IN_CASA := 6            # l'ultima si gira in una stanza costruita nella scena, alta sopra il mondo
const VERSO := 0.45           # verso dove, dal posto scelto, sta chi guarda

@export var ambiente_stanza: Environment      # ambiente della camera dentro la stanza rossa (si ritocca in Godot)
var gm                       # Main (nullo con F6)
var _ambiente_notte: Environment      # il cielo e le nebbie del mondo, con in piu' nebbia volumetrica, ombre di contatto e bagliore
var anim := "entrata"
var posto := -1              # riga di LUOGHI (-1: in casa, o la scena aperta da sola)
var fatto := Callable()
var _t := 0.0
var _prima := {}


## la puntata n al posto del messaggio nel sonno; "intera" per chi ha ancora arretrati prima dell'ultima discesa.
## False se qui non si puo' mostrare (resta per il prossimo riposo)
static func play(m, n: int, on_done: Callable, intera := false) -> LoggiaCine:
	if not (m.skin is W3DSkin) or m.area != "world":
		return null
	var sk: W3DSkin = m.skin
	var c: LoggiaCine = (load(SCENA) as PackedScene).instantiate()
	c.gm = m
	c.fatto = on_done
	var i := clampi(n, 1, LUOGHI.size()) - 1
	if not intera:
		c.anim = "puntata_%d" % (i + 1)
	for nome: String in ["Cielo", "Luna", "Suolo"]:      # in gioco il cielo, la luna e il terreno sono quelli veri
		c.get_node(nome).free()
	c.posto = i if i + 1 != IN_CASA or intera else -1
	var cella: Vector2i = m.SEEDS[LUOGHI[i][0]] + LUOGHI[i][1]
	var at: Vector2 = Vector2(cella) + Vector2(0.5, 0.5)      # nel mondo unico le celle di gioco sono gia' le coordinate 3D
	c.position = Vector3(at.x, sk.elev_at(at.x, at.y) + (300.0 if i + 1 == IN_CASA and not intera else 0.0), at.y)
	var verso := Vector2.from_angle(VERSO)
	c.rotation.y = atan2(verso.x, verso.y)      # lo schermo guarda chi gioca
	c._prima = {"curve": sk.curve, "hud": m.hud.visible, "pos": m.player.position, "state": m.state}
	m.player.position = (Vector2(cella) + verso * 6.0) * 16.0      # il mondo si carica attorno alla scena
	m.state = "fade"
	m.hud.visible = false
	sk.curve = 0.0
	W3DWeather.gira(m)      # ora e meteo della scena, uguali per tutti
	if RovineVere.nuova:
		c._sassi_veri(sk)
		if i + 1 != IN_CASA:      # niente ciuffi alti davanti all'obiettivo
			ErbaMondo.calpestata = Vector3(at.x + verso.x * 5.0, at.y + verso.y * 5.0, 3.6)
	sk.vp.add_child(c)
	return c


## grafica nuova: al posto delle scatole della scena, nello stesso punto, sassi veri che prendono la neve o il muschio del luogo
func _sassi_veri(sk: W3DSkin) -> void:
	var g := get_node_or_null("Sassi") as Node3D
	if g == null:
		return
	var o := W3DBuilder.new()
	o.mat = 15
	var r := RandomNumberGenerator.new()
	r.seed = 1990
	for n in g.get_children():
		var mi := n as MeshInstance3D
		if mi != null and mi.mesh is BoxMesh:
			var s: Vector3 = (mi.mesh as BoxMesh).size * 0.62
			var pz := PackedVector2Array()
			for q in RocceNuove.contorno(r, 7):
				pz.append(q * Vector2(s.x, s.z))
			var t := mi.transform
			t.origin.y = 0.0
			RocceNuove.blocco(o, t, pz, s.y * r.randf_range(0.7, 1.3), Color(0.150, 0.150, 0.165), r, 2)
		n.free()
	if o.v.is_empty():
		return
	o.segna_disegno(0)
	var m := MeshInstance3D.new()
	m.mesh = o.mesh()
	var mt: ShaderMaterial = sk.mat_prop.duplicate()
	mt.set_shader_parameter("ground_follow", 0.0)
	mt.set_shader_parameter("curve", 0.0)
	mt.set_shader_parameter("base_y", position.y)
	mt.set_shader_parameter("hero_glow", 0.0)
	mt.set_shader_parameter("hero_see", 0.0)
	var bio: int = LUOGHI[posto][0] if posto >= 0 else 0
	mt.set_shader_parameter("patina", Vector3(1, 0, 0) if bio == 5 else (Vector3(0, 0, 0.7) if bio in [2, 3] else Vector3.ZERO))
	m.material_override = mt
	g.add_child(m)


func _enter_tree() -> void:
	if gm == null:
		VistaMondo.prova = true


func _ready() -> void:
	# le figure seguono solo la regia, non le loro mosse di riposo (a scatti)
	for ap: AnimationPlayer in find_children("Mosse", "AnimationPlayer", true, false):
		ap.autoplay = ""
		ap.stop()
		ap.active = false
	_chiaroscuro()
	_atmosfera_notte()
	var regia: AnimationPlayer = $Regia
	regia.animation_finished.connect(func(_n): _chiudi())
	($Camera as Camera3D).make_current()
	if gm != null:
		process_priority = 1000
		($Schermo/NeroSchermo as Control).modulate.a = 1.0
		for i in 240:      # nero finche' il mondo attorno non e' pronto
			await get_tree().process_frame
			if i > 20 and gm.skin.job_keys.is_empty():
				break
		if posto >= 0 and _sgombra():      # spostato: si aspetta il mondo attorno al nuovo posto
			for i2 in 40:
				await get_tree().process_frame
		gm.skin.attori_fermi = true
		await CutSalta.calma(self, 4)
		if not is_inside_tree() or is_queued_for_deletion():
			return
	regia.play(anim)


func _process(dt: float) -> void:
	_t += dt
	# nella stanza rossa la camera ha il suo ambiente (ombre, nebbia volumetrica, riflessi: il mondo aperto non li ha)
	var st := get_node_or_null("Stanza") as Node3D
	var cam := get_node_or_null("Camera") as Camera3D
	if st != null and cam != null:
		cam.environment = ambiente_stanza if st.is_visible_in_tree() else _ambiente_notte
	var sm := get_node("Televisore/Respiro/Schermo") as MeshInstance3D
	if sm != null and sm.material_override is ShaderMaterial:
		(sm.material_override as ShaderMaterial).set_shader_parameter("tempo", _t)
	if gm == null or is_queued_for_deletion():
		return
	gm.state = "fade"
	gm.skin.curve = 0.0
	($Camera as Camera3D).make_current()
	_attori(false)
	if _t > 2.0 and Input.is_action_just_pressed("ui_cancel"):
		_chiudi()


## fra la camera e il televisore non devono esserci muri, alberi o massi: se serve si cerca li' attorno il punto e il verso
## liberi. Vero se la scena si e' spostata
func _sgombra() -> bool:
	var sk: W3DSkin = gm.skin
	var cella := Vector2(gm.SEEDS[LUOGHI[posto][0]] + LUOGHI[posto][1]) + Vector2(0.5, 0.5)
	var strada: bool = (LUOGHI[posto] as Array).size() > 2
	for ring in (40 if strada else 15):
		for k in (1 if ring == 0 else 16):
			var q := cella + Vector2.from_angle(TAU * k / 16.0) * float(ring)
			for giro in 16:
				var verso := Vector2.from_angle(VERSO + TAU * giro / 16.0)
				if strada and not (gm.on_main_road(Vector2i(q.floor())) and gm.on_main_road(Vector2i((q + verso * 5.0).floor()))):
					continue
				if not _libero(sk, q, verso):
					continue
				if ring == 0 and giro == 0:
					return false
				position = Vector3(q.x, sk.elev_at(q.x, q.y), q.y)
				rotation.y = atan2(verso.x, verso.y)
				gm.player.position = (q + verso * 6.0) * 16.0
				return true
	return false


func _libero(sk: W3DSkin, q: Vector2, verso: Vector2) -> bool:
	if not sk.world_free(q * 16.0, 28.0):
		return false
	var lato := verso.orthogonal()
	var passo := 1.0
	while passo <= 11.0:
		for l: float in [-1.0, 0.0, 1.0]:
			var p := q + verso * passo + lato * l * (0.4 + passo * 0.1)
			if not sk.world_free(p * 16.0, 12.0) or sk.elev_at(p.x, p.y) > sk.elev_at(q.x, q.y) + 0.6:
				return false
		passo += 1.0
	return true


## chiamata dalle tracce della regia
func suono(nome: String) -> void:
	if gm != null:
		gm.snd(nome)
	else:
		load("res://scripts/suono_prova.gd").suona(self, nome, ($Regia as AnimationPlayer).current_animation_position)


func _attori(si: bool) -> void:
	for id in gm.skin.dyn:
		var n: Variant = gm.skin.dyn[id].get("node")
		if is_instance_valid(n):
			(n as Node3D).visible = si


func _chiudi() -> void:
	if gm == null or is_queued_for_deletion():
		return
	gm.skin.attori_fermi = false
	ErbaMondo.calpestata = Vector3.ZERO
	var sk: W3DSkin = gm.skin
	_attori(true)
	gm.player.position = _prima["pos"]
	W3DWeather.gira_fine(gm)
	sk.curve = _prima["curve"]
	sk.cam.make_current()
	gm.hud.visible = _prima["hud"]
	gm.fade.color.a = 1.0
	gm.state = "play"
	queue_free()
	if fatto.is_valid():      # dal riposo: ci si sveglia
		fatto.call()
	else:
		gm.create_tween().tween_property(gm.fade, "color:a", 0.0, 0.6)


## le figure della stanza hanno ombre da cinema: controluce rosso e luce dura da un lato
func _chiaroscuro() -> void:
	var fili := {"Kilgore": Color(1.0, 0.25, 0.18), "Omino": Color(1.0, 0.3, 0.2), "Venere": Color(1.0, 0.2, 0.15)}
	var chiaro := {"Kilgore": 0.8, "Omino": 0.7, "Venere": 0.4}      # quanto sono illuminate: la statua quasi al buio
	for nome: String in fili:
		var n := get_node_or_null("Stanza/" + nome)
		if n == null:
			continue
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var m := mi.material_override as ShaderMaterial
			if m == null:
				continue
			m = m.duplicate()
			mi.material_override = m
			m.set_shader_parameter("filo", fili[nome])
			m.set_shader_parameter("chiave", Vector3(0.8, 0.5, 0.65))
			m.set_shader_parameter("dramma", 0.9)
			m.set_shader_parameter("luce_k", chiaro[nome])


## la notte del televisore nel mondo aperto: il mondo non ha nebbia volumetrica ne' SSAO, quindi la scena si prende una copia
## dell'ambiente del mondo (cielo e colori identici) e ci accende questi effetti: il bagliore dello schermo si vede nell'aria
## e le cose attorno hanno ombra
func _atmosfera_notte() -> void:
	if gm == null or not (gm.skin is W3DSkin):
		return
	var e: Environment = (gm.skin as W3DSkin).env
	if e == null:
		return
	e = e.duplicate()
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = 0.035
	e.volumetric_fog_albedo = Color(0.55, 0.62, 0.78)
	e.volumetric_fog_emission = Color(0.006, 0.008, 0.014)
	e.volumetric_fog_anisotropy = 0.45
	e.volumetric_fog_length = 40.0
	e.ssao_enabled = true
	e.ssao_radius = 1.0
	e.ssao_intensity = 2.6
	e.glow_enabled = true
	e.glow_intensity = 0.7
	e.glow_bloom = 0.06
	e.glow_hdr_threshold = 1.0
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.25
	e.adjustment_saturation = 0.85
	# piu' buio: poca luce di ambiente, esposizione bassa; restano la luce dello schermo e quella radente
	e.ambient_light_energy *= 0.35
	e.tonemap_exposure = 0.72
	e.fog_light_color = e.fog_light_color.darkened(0.5)
	_ambiente_notte = e
	var bag := get_node_or_null("Televisore/Bagliore") as OmniLight3D
	if bag != null:
		bag.light_volumetric_fog_energy = 3.0
		bag.omni_range = 18.0
		bag.shadow_enabled = true
		bag.shadow_blur = 1.2
	# controluce freddo da dietro il televisore: stacca la sagoma e allunga le ombre di alberi e sassi verso chi guarda
	var tv := get_node_or_null("Televisore") as Node3D
	if tv != null and tv.get_node_or_null("Controluce") == null:
		var cl := SpotLight3D.new()
		cl.name = "Controluce"
		cl.light_color = Color("7fa4ff")
		cl.light_energy = 5.0
		cl.spot_range = 22.0
		cl.spot_angle = 38.0
		cl.spot_angle_attenuation = 0.7
		cl.shadow_enabled = true
		cl.light_volumetric_fog_energy = 2.0
		tv.add_child(cl)
		cl.position = Vector3(2.2, 4.5, -4.5)
		cl.look_at_from_position(cl.position, Vector3(0, 0.4, 1.5), Vector3.UP)
		# e un'ambra fioca e bassa dal lato opposto, lontana: due colori, due direzioni d'ombra
		var am := OmniLight3D.new()
		am.name = "Ambra"
		am.light_color = Color("ff9a52")
		am.light_energy = 1.4
		am.omni_range = 12.0
		am.shadow_enabled = true
		tv.add_child(am)
		am.position = Vector3(-5.0, 0.8, 3.5)
