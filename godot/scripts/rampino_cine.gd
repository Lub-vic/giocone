@tool
class_name RampinoCine
extends Node3D
## IL SALVATAGGIO COL RAMPINO, durante l'assalto al fienile (STORIA.md: nell'Atto III si rigioca identica dall'altra
## parte). La regia sta in scenes/rampino/cutscene.tscn: figure, camera, corda e dissolvenze sono nodi e tracce
## dell'AnimationPlayer "Regia", da spostare in Godot (F6 la fa vedere da sola). Qui c'e' solo l'aggancio al gioco.

const SCENA := "res://scenes/rampino/cutscene.tscn"
const FLAG := "rampino_visto"
const TRATTI := 28           # pezzi della corda
const QUANDO := 0.4         # da che punto dell'assalto puo' succedere: quando Kilgore sta per essere sopraffatto
const TARDI := 0.8          # se non e' mai stato in pericolo, basta che abbia dei nemici addosso
const VICINO := 11.0        # celle dal fienile: la scena e' girata li' (Kilgore vi viene portato dal rampino): parte solo se si e' a difenderlo da vicino

## quanta corda fa roteare (0: non rotea) e a che angolo e' l'uncino
@export_range(0.0, 1.0) var roteo := 0.0
@export var giro := 0.0
## quanto e' arrivato il rampino: 0 in mano alla figura, 1 agganciato a Kilgore (traccia della regia)
@export_range(0.0, 1.0) var lancio := 0.0
## 0: l'uncino punta al nodo "Mira" (davanti alla camera); 1: e' sul busto di Kilgore
@export_range(0.0, 1.0) var aggancio := 0.0

var gm                      # Main (nullo nell'editor)
var _prima := {}
var _t := 0.0
var _pronta := false
var _busto_mi: MeshInstance3D      # il pezzo piu' grosso di Kilgore: si cerca una volta sola, non a ogni fotogramma


## chiamata a ogni fotogramma dell'assalto
static func forse(m) -> void:
	if Story.flags(m).has(FLAG) or m.state != "play" or m.area != "world" or not m.loading_enabled() or not (m.skin is W3DSkin):
		return
	if BarnMission.elapsed(m) > 3.0:
		prepara(m)
	if BarnMission.elapsed(m) < BarnMission.duration(m) * QUANDO or (m.player.position / 16.0).distance_to(m.barn_pos) > VICINO:
		return
	# un salvataggio ha senso solo se c'e' da salvarsi
	var addosso := 0
	for e in m.enemies:
		if is_instance_valid(e) and e.horde and e.position.distance_to(m.player.position) < 4.5 * 16.0:
			addosso += 1
	var in_pericolo: bool = addosso >= 6 or (addosso >= 1 and m.player.hp < m.player.max_hp * 0.35)
	var tardi := BarnMission.elapsed(m) >= BarnMission.duration(m) * TARDI and addosso >= 3
	if not in_pericolo and not tardi:
		return
	Story.flags(m)[FLAG] = true
	play(m)


## la figura di Kilgore da mettere nella scena: quella della classe scelta
static func _scena_eroe(m) -> String:
	var scena := "res://scenes/personaggi/%s.tscn" % str(Disegni.CLASSI.get(str(m.player.cls), "eroe"))
	var inq := scena.replace("personaggi/", "personaggi/inquieti/")
	return inq if m.skin.inquieto and ResourceLoader.exists(inq) else scena


static var _pronte := {}      # scene gia' lette, tenute in memoria fino alla cutscene


## durante l'assalto legge scena e figure su un altro thread: caricate al momento bloccavano il gioco per piu' di un secondo
static func prepara(m) -> void:
	for p: String in [SCENA, _scena_eroe(m)]:
		if _pronte.has(p):
			continue
		match ResourceLoader.load_threaded_get_status(p):
			ResourceLoader.THREAD_LOAD_LOADED:
				_pronte[p] = ResourceLoader.load_threaded_get(p)
				return      # una per fotogramma
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				pass
			_:
				if ResourceLoader.exists(p):
					ResourceLoader.load_threaded_request(p)


static func play(m) -> RampinoCine:
	var sk: W3DSkin = m.skin
	var c: RampinoCine = (load(SCENA) as PackedScene).instantiate()
	c.gm = m
	c.get_node("Anteprima").free()      # fienile e terra finti dell'editor: tolti PRIMA di entrare nel mondo (dopo, fermavano il gioco per piu' di un secondo)
	var at: Vector2 = m.barn_pos
	c.position = Vector3(at.x, sk.elev_at(at.x, at.y), at.y)
	for mg in sk.megas:
		if str(mg[0]) == "barn":
			c.rotation.y = float(mg[2]) - float(c.get_meta("yaw"))
	c._prima = {"curve": sk.curve, "hud": m.hud.visible}
	m.state = "fade"
	m.hud.visible = false
	sk.curve = 0.0
	var mischia := c.transform * Vector3(1.4, 0.0, 7.2)      # dove si combatte l'erba e' pestata, o copre il dente che cade
	ErbaMondo.calpestata = Vector3(mischia.x, mischia.z, 2.3)
	W3DWeather.gira(m)      # ora e meteo della scena, uguali per tutti
	sk.vp.add_child(c)
	return c


func _ready() -> void:
	if Engine.is_editor_hint():
		return             # nell'editor si aggiorna solo la corda
	# l'eroe della scena e' quello della classe scelta
	if gm != null:
		var scena := _scena_eroe(gm)
		if ResourceLoader.exists(scena):
			$Eroe/Corpo.free()
			var corpo: Node = (load(scena) as PackedScene).instantiate()
			corpo.name = "Corpo"
			$Eroe.add_child(corpo)
	# i nemici hanno la luce del mondo, come in gioco, e continuano ad allungare le mani
	for gruppo: Node in [$Orda, $Sopra, $Mani, $Figura]:
		if gm != null:
			gm.skin._disegno_luce(gruppo)
	for gruppo: Node in [$Orda, $Sopra, $Mani]:
		for n in gruppo.get_children():
			var mosse := n.get_node_or_null("Mosse") as AnimationPlayer
			if mosse != null:
				mosse.speed_scale = 0.6
				mosse.play("attacco")
				mosse.animation_finished.connect(func(_n): mosse.play("attacco"))
	var riposo := $Figura/Mosse as AnimationPlayer      # le pose del lancio le da' la regia
	riposo.stop()
	riposo.active = false
	process_priority = 1000      # dopo il motore del mondo, che riaccenderebbe eroe e nemici
	_chiaroscuro()
	var regia: AnimationPlayer = $Regia
	regia.animation_finished.connect(func(_n): _chiudi())
	($Camera as Camera3D).make_current()
	_process(0.0)
	if gm != null:
		($Schermo/Nero as CanvasItem).modulate.a = 1.0      # dietro il nero, finche' il gioco non ha ripreso il passo
		gm.skin.attori_fermi = true
		await CutSalta.calma(self)
		if not is_inside_tree() or is_queued_for_deletion():
			return
	_pronta = true
	regia.play("salvataggio")


func _process(dt: float) -> void:
	_corda()
	if Engine.is_editor_hint() or gm == null or is_queued_for_deletion():      # chiusa in questo stesso fotogramma: non si tocca piu' lo stato
		return
	gm.state = "fade"
	gm.skin.curve = 0.0
	($Camera as Camera3D).make_current()
	_attori(false)
	_luce_figure()
	_sfondo_cupo()
	if _pronta:
		_t += dt
	if _t > 1.5 and (Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("ui_accept")):
		_chiudi()


## il busto di Kilgore, dovunque sia e comunque sia girato: il centro del suo pezzo piu' grosso (la veste, non l'arma)
func _busto() -> Vector3:
	var eroe: Node3D = $Eroe
	if not is_instance_valid(_busto_mi) or not eroe.is_ancestor_of(_busto_mi):
		var grande := 0.0
		for mi: MeshInstance3D in eroe.find_children("*", "MeshInstance3D", true, false):
			var box: AABB = _in_eroe(mi) * mi.get_aabb()
			if box.get_volume() > grande:
				grande = box.get_volume()
				_busto_mi = mi
	if _busto_mi == null:
		return eroe.transform * Vector3(0.0, 1.0, 0.0)
	return eroe.transform * (_in_eroe(_busto_mi) * _busto_mi.get_aabb()).get_center()


func _in_eroe(mi: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node3D = mi
	while n != $Eroe:
		t = n.transform * t
		n = n.get_parent()
	return t


## la corda parte dalla mano della figura: prima rotea tesa di fianco, poi parte secca verso Kilgore
func _corda() -> void:
	var braccio: Node3D = $Figura/Verso/Corpo/Braccio_dx
	var da: Vector3 = global_transform.affine_inverse() * (braccio.global_transform * Vector3(0.165, -0.38, 0.12))
	var punti: Array[Vector3] = [da]
	var verso := Vector3.DOWN
	var grande := 1.0
	if roteo > 0.001:
		# il peso dell'uncino tiene la corda dritta: giro verticale di fianco, in avanti quando passa in alto
		var piano := Vector3(0.6, 0.0, 0.8)
		verso = piano * cos(giro) + Vector3.UP * sin(giro)
		for i in TRATTI:
			punti.append(da + verso * 0.95 * roteo * float(i + 1) / TRATTI)
		grande = 1.3
	else:
		var meta: Vector3 = ($Mira as Node3D).position.lerp(_busto(), aggancio)
		var testa := _volo(da, meta, lancio)
		verso = (testa - _volo(da, meta, maxf(0.0, lancio - 0.04))).normalized()
		grande = lerpf(1.8, 1.0, smoothstep(0.55, 0.95, lancio))
		for i in TRATTI:
			var k := float(i + 1) / TRATTI
			var p := da.lerp(testa, k)      # la tira l'uncino: resta quasi dritta, vibra appena
			p.y += sin(k * 11.0 - lancio * 30.0) * 0.07 * sin(k * PI) * (1.0 - aggancio)
			punti.append(p)
		punti[-1] = testa
	var corda: Node3D = $Corda
	while corda.get_child_count() < TRATTI:
		var c := CylinderMesh.new()
		c.top_radius = 0.026
		c.bottom_radius = 0.026
		c.height = 1.0
		c.radial_segments = 6
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(0.62, 0.5, 0.32)
		mt.emission_enabled = true
		mt.emission = Color(0.05, 0.04, 0.026)
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.material_override = mt
		corda.add_child(mi)      # senza proprietario: non finisce nel file della scena
	for i in TRATTI:
		(corda.get_child(i) as Node3D).transform = _lungo(punti[i], punti[i + 1])
	if verso.length() < 0.5:
		verso = Vector3.DOWN
	var lato := verso.cross(Vector3.RIGHT).normalized()
	var base := Basis(lato, verso, lato.cross(verso))
	if aggancio < 0.5 and roteo <= 0.001:
		base = Basis(verso, lancio * 17.0) * base      # in volo gira su se stesso
	($Uncino as Node3D).transform = Transform3D(base.scaled_local(Vector3.ONE * grande), punti[-1])
	($Punta as Node3D).position = punti[-1]


## il punto del lancio a "k" (0 mano, 1 arrivo): scagliato con forza, la curva si vede appena
func _volo(da: Vector3, meta: Vector3, k: float) -> Vector3:
	return da.lerp(meta, k) + Vector3(0.0, 0.3, 0.0) * sin(k * PI)


## un cilindro alto 1 steso da un punto all'altro
func _lungo(a: Vector3, b: Vector3) -> Transform3D:
	var y := b - a
	if y.length() < 0.001:
		y = Vector3.UP * 0.001
	var x := y.normalized().cross(Vector3.FORWARD).normalized()
	return Transform3D(Basis(x, y, x.cross(y.normalized())), (a + b) * 0.5)


## personaggi e nemici veri non si vedono durante la scena
func _attori(si: bool) -> void:
	for id in gm.skin.dyn:
		var n: Variant = gm.skin.dyn[id].get("node")
		if is_instance_valid(n):
			(n as Node3D).visible = si


## chiamata dalle tracce della regia
func suono(nome: String) -> void:
	if gm != null:
		gm.snd(nome)


func _chiudi() -> void:
	if gm == null or is_queued_for_deletion():
		return
	var sk: W3DSkin = gm.skin
	ErbaMondo.calpestata = Vector3.ZERO
	sk.attori_fermi = false
	_pronte.clear()
	_attori(true)
	_chiaroscuro_ripristina()
	# ci si ritrova di lato al fienile, fuori dalla mischia e con un po' di vita ripresa
	var fuori: Vector3 = transform * Vector3(-10.0, 0.0, 3.0)
	var cella: Vector2i = gm.free_near(Vector2i(floori(fuori.x), floori(fuori.z)))
	gm.player.position = gm.cell_pos(cella)
	gm.player.inv = 3.0
	for e in gm.enemies.duplicate():      # dove si atterra non c'e' la mischia
		if e.horde and e.position.distance_to(gm.player.position) < 10.0 * 16.0:
			gm.enemies.erase(e)
			e.queue_free()
	gm.player.hp = maxf(gm.player.hp, gm.player.max_hp * 0.6)
	W3DWeather.gira_fine(gm)
	sk.curve = _prima["curve"]
	sk.cam.make_current()
	gm.hud.visible = _prima["hud"]
	gm.fade.color.a = 1.0
	gm.state = "play"
	gm.create_tween().tween_property(gm.fade, "color:a", 0.0, 0.6)
	Story.say_line(gm, "KILGORE", "UN RAMPINO... QUALCUNO MI HA TIRATO FUORI DALLA MISCHIA, E NON HO VISTO CHI. A TERRA C'E' UN DENTE DI FERRO, SPEZZATO DAL SUO UNCINO: LO TENGO. IL FIENILE!")
	queue_free()


# ------------------------------------------------------------------ luci e ombre da cinema (solo in gioco)
var _mat_ombre: Array = []
var _luce_bolla: OmniLight3D
var _alone_luna: MeshInstance3D
var _ombre_prima: Array = []
var _ambiente_prima := {}


## ombre per tutti, luce dura da un lato e filo freddo dall'altro, notte piu' buia; tutto torna com'era a fine scena
func _chiaroscuro() -> void:
	if gm == null:
		return
	var fili := {"Orda": Color(0.4, 0.6, 0.35), "Sopra": Color(0.4, 0.6, 0.35), "Mani": Color(0.4, 0.6, 0.35),
		"Eroe": Color(0.5, 0.6, 0.9), "Figura": Color(0.9, 0.6, 0.35)}
	for nome: String in fili:
		for mi: MeshInstance3D in get_node(nome).find_children("*", "MeshInstance3D", true, false):
			var m := mi.material_override as ShaderMaterial
			if m == null or m.shader == null or not m.shader.code.contains("dramma"):
				continue
			m = m.duplicate()
			mi.material_override = m
			m.set_shader_parameter("filo", fili[nome])
			m.set_meta("filo0", fili[nome])
			_mat_ombre.append(m)
	var sk: W3DSkin = gm.skin
	var radici: Array = [sk.static_root]
	for ch in get_children():
		if not ["Schermo", "Camera", "Regia", "Corda", "Uncino", "Luna3", "Luna6", "Bolla", "Giro0", "Giro1", "Onda"].has(str(ch.name)):
			radici.append(ch)
	for r: Node in radici:
		if r == null:
			continue
		for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
			if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and m.get_aabb().size.length() > 0.15:
				_ombre_prima.append([m, m.cast_shadow])
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for l: Light3D in find_children("*", "Light3D", true, false):
		l.shadow_enabled = true
	_ambiente_prima = {"amb": sk.env.ambient_light_energy, "amb_col": sk.env.ambient_light_color,
		"sole": sk.sun.light_energy, "sole_col": sk.sun.light_color}
	sk.env.ambient_light_color = sk.env.ambient_light_color.lerp(Color(0.34, 0.4, 0.62), 0.5)
	sk.sun.light_color = sk.sun.light_color.lerp(Color(0.55, 0.65, 1.0), 0.5)
	sk.sun.shadow_enabled = true
	sk.photo(1.75, 0.55)
	_luce_bolla = OmniLight3D.new()
	_luce_bolla.light_color = Color(0.45, 0.65, 1.0)
	_luce_bolla.light_energy = 0.0
	_luce_bolla.omni_range = 10.0
	_luce_bolla.shadow_enabled = true
	add_child(_luce_bolla)
	_alone_luna = MeshInstance3D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(0, 0, 0, 1))
	gr.add_point(0.25, Color(0.4, 0.4, 0.4, 1))
	gr.add_point(0.6, Color(0.05, 0.05, 0.05, 1))
	var tex := GradientTexture2D.new()
	tex.gradient = gr
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mt.disable_fog = true      # con la foschia si vedrebbe il riquadro
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mt.billboard_keep_scale = true
	mt.albedo_texture = tex
	mt.no_depth_test = true
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE
	qm.material = mt
	_alone_luna.mesh = qm
	_alone_luna.top_level = true
	_alone_luna.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_alone_luna.visible = false
	add_child(_alone_luna)


## il meteo del gioco rimette a posto luce ambiente e luna a ogni fotogramma: qui si riabbassano
func _sfondo_cupo() -> void:
	if _ambiente_prima.is_empty():
		return
	var sk: W3DSkin = gm.skin
	sk.env.ambient_light_energy = float(_ambiente_prima["amb"]) * 0.14
	sk.sun.light_energy = float(_ambiente_prima["sole"]) * 0.14
	sk.hero_light.light_energy *= 0.25


## la luce segue la camera: di lato e un po' dall'alto
func _luce_figure() -> void:
	var cam: Camera3D = $Camera
	var chiave := cam.global_basis.x * 0.8 + cam.global_basis.z * 0.65 + Vector3.UP * 0.4
	# controluce della luna: la camera guarda verso la luna, le figure diventano quasi sagome
	var contro := 0.0
	for nome: String in ["Luna3", "Luna6"]:
		var lu: Node3D = get_node(nome)
		if lu.visible:
			var d := (lu.global_position - cam.global_position).normalized()
			contro = maxf(contro, smoothstep(0.55, 0.9, d.dot(-cam.global_basis.z)))
	# la bolla temporale illumina di azzurro chi le sta attorno, corpi compresi
	var bolla: Node3D = $Bolla
	var forza := clampf(bolla.scale.x, 0.0, 1.3) if bolla.visible else 0.0
	_luce_bolla.light_energy = 9.0 * forza
	_luce_bolla.global_position = bolla.global_position
	# alone di luce che sborda sulle figure in controluce
	_alone_luna.visible = contro > 0.05
	if _alone_luna.visible:
		var lu2: Node3D = $Luna3 if ($Luna3 as Node3D).visible else $Luna6
		var ver := (cam.global_position - lu2.global_position).normalized()
		_alone_luna.global_position = lu2.global_position + ver * 6.0
		var dis := cam.global_position.distance_to(lu2.global_position)
		var sz := dis * 0.55
		_alone_luna.scale = Vector3(sz, sz, 1.0)
		(_alone_luna.mesh.material as StandardMaterial3D).albedo_color = Color(0.7, 0.8, 1.0) * (0.55 * contro)
	for m: ShaderMaterial in _mat_ombre:
		m.set_shader_parameter("chiave", chiave)
		m.set_shader_parameter("magia", Vector4(bolla.global_position.x, bolla.global_position.y, bolla.global_position.z, forza * 1.4))
		m.set_shader_parameter("magia_col", Vector3(0.45, 0.65, 1.0))
		m.set_shader_parameter("dramma", lerpf(0.75, 0.1, contro))
		m.set_shader_parameter("filo", Vector3(0.9, 1.0, 1.0) * (1.0 + contro * 5.0) if contro > 0.05 else (m.get_meta("filo0") as Color))


func _chiaroscuro_ripristina() -> void:
	for n: Node in [_luce_bolla, _alone_luna]:
		if is_instance_valid(n):
			n.queue_free()
	for r: Array in _ombre_prima:
		if is_instance_valid(r[0]):
			(r[0] as MeshInstance3D).cast_shadow = r[1]
	_ombre_prima.clear()
	if not _ambiente_prima.is_empty():
		var sk: W3DSkin = gm.skin
		sk.env.ambient_light_energy = _ambiente_prima["amb"]
		sk.env.ambient_light_color = _ambiente_prima["amb_col"]
		sk.sun.light_energy = _ambiente_prima["sole"]
		sk.sun.light_color = _ambiente_prima["sole_col"]
		sk.photo(1.0, 1.0)
		_ambiente_prima.clear()
