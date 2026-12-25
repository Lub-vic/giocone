@tool
class_name SvoltaCine
extends Node3D
## LA SVOLTA DELL'ATTO II (STORIA.md): Kilgore rialza i caduti per rimediare, Kurt chiede se allora si puo' non
## morire, Kilgore risponde distratto e se ne va col Carro. La regia sta in scenes/svolta/cutscene.tscn: figure, camera,
## carro, luci e parole sono nodi e tracce dell'AnimationPlayer "Regia", da spostare in Godot (F6 la fa vedere da sola).
## Qui ci sono l'aggancio al gioco e quello che Kurt dice in paese, prima e dopo.

const SCENA := "res://scenes/svolta/cutscene.tscn"
const FLAG := "svolta_vista"
const MET := "kurt_incontrato"
const VICINO := 45.0        # celle dalla scena: parte quando, chiusa la fuga, si e' in paese
const SALUTO := 3.0         # celle: la prima volta che gli si passa accanto e' Kurt ad attaccare discorso
const LINEE := [
	"PREPARO SCIROPPI PER LA TOSSE DI CENERE. NON GUARISCONO NESSUNO: FANNO SOLO ASPETTARE MEGLIO.",
	"MIA MADRE, MIO FRATELLO, IL FORNAIO. LI HO CURATI TUTTI. DOVE HO SBAGLIATO?",
]
const DOPO := "CON LE PAROLE GIUSTE. COSI' HAI DETTO."

var gm                       # Main (nullo con F6 e nell'editor)
var _t := 0.0
var _prima := {}


# ------------------------------------------------------------------ Kurt in paese
static func parla(m) -> void:
	if Story.flags(m).has(FLAG):
		StoryBeats.speak(m, "KURT, LO SPEZIALE", DOPO)
		return
	var detto := int(Story.flags(m).get(MET, 0))
	Story.flags(m)[MET] = detto + 1
	StoryBeats.speak(m, "KURT, LO SPEZIALE", LINEE[detto % LINEE.size()])


## nessuno deve arrivare alla svolta senza averlo mai visto: la prima volta parla lui
static func incontra(m) -> void:
	if m.state != "play" or m.area != "world" or not m.loading_enabled() or Story.flags(m).has(MET) or Story.flags(m).has(FLAG):
		return
	if Story.urgent(m) or Campaign.sheltering(m) or not Story.village_free(m):
		return
	for p in m.props:
		if p.kind == "npc" and p.npc_id == "kurt" and p.visible and p.position.distance_to(m.player.position) < SALUTO * 16.0:
			for e in m.enemies:
				if is_instance_valid(e) and e.awake and e.position.distance_to(m.player.position) < 12.0 * 16.0:
					return
			parla(m)
			return


# ------------------------------------------------------------------ la scena
## chiamata a ogni fotogramma della campagna; vero se la scena e' partita
static func forse(m, tappa: String) -> bool:
	if tappa != "a3_anziano" or Story.flags(m).has(FLAG) or m.state != "play" or m.area != "world" or not m.loading_enabled() or not (m.skin is W3DSkin):
		return false
	if (m.player.position / 16.0).distance_to(BufereCine.ORIGINE + (m.skin as W3DSkin).world_off) > VICINO:
		return false
	Story.flags(m)[FLAG] = true
	m.save_game()
	play(m)
	return true


static func play(m) -> SvoltaCine:
	var sk: W3DSkin = m.skin
	var c: SvoltaCine = (load(SCENA) as PackedScene).instantiate()
	c.gm = m
	# in gioco la via, il cielo e la luna sono quelli veri
	for nome: String in ["Anteprima", "Cielo", "Luna"]:
		c.get_node(nome).free()
	var at: Vector2 = BufereCine.ORIGINE + sk.world_off
	c.position = Vector3(at.x, sk.elev_at(at.x, at.y), at.y)
	c.rotation.y = BufereCine.GIRO
	c._prima = {"curve": sk.curve, "hud": m.hud.visible, "pos": m.player.position}
	m.player.position = at * 16.0      # il mondo si carica e si illumina attorno a chi gioca
	m.state = "fade"
	m.hud.visible = false
	sk.curve = 0.0
	W3DWeather.gira(m)      # ora e meteo della scena, uguali per tutti
	sk.vp.add_child(c)
	return c


func _enter_tree() -> void:
	if gm == null and not Engine.is_editor_hint():
		VistaMondo.prova = true      # con F6 la via si vede anche fuori dall'editor


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	Sottotitolo.veste($Schermo/Parole as Label)
	if gm != null:
		# Kilgore e' quello della classe scelta
		var scena := "res://scenes/personaggi/%s.tscn" % str(Disegni.CLASSI.get(str(gm.player.cls), "eroe"))
		var inq := scena.replace("personaggi/", "personaggi/inquieti/")
		if gm.skin.inquieto and ResourceLoader.exists(inq):
			scena = inq
		if ResourceLoader.exists(scena):
			$Eroe/Corpo.free()
			var corpo: Node = (load(scena) as PackedScene).instantiate()
			corpo.name = "Corpo"
			$Eroe.add_child(corpo)
		for gruppo: Node in [$Eroe, $Kurt, $Caduti]:
			gm.skin._disegno_luce(gruppo)
		# il carro prende la luce del mondo
		var mat := gm.skin.mat_prop.duplicate() as ShaderMaterial
		mat.set_shader_parameter("ground_follow", 0.0)
		mat.set_shader_parameter("curve", 0.0)      # nella scena la via e' piatta: con la curvatura vecchia la scocca finiva sotto terra, i fanalini no
		mat.set_shader_parameter("floor_min", 0.12)
		mat.set_shader_parameter("side_cut_exempt", 1.0)
		($Carro/Scocca as MeshInstance3D).material_override = mat
	_chiaroscuro()
	# le figure seguono solo la regia, non le loro mosse di riposo
	for ap: AnimationPlayer in find_children("Mosse", "AnimationPlayer", true, false):
		ap.stop()
		ap.active = false
	# legge il libro a mani libere
	for arma: Node3D in $Eroe.find_children("Arma*", "Node3D", true, false):
		arma.visible = false
	var regia: AnimationPlayer = $Regia
	regia.animation_finished.connect(func(_n): _chiudi())
	($Camera as Camera3D).make_current()
	if gm == null:
		for i in 10:      # i blocchi subito tutti, non pochi per volta
			($Anteprima as VistaMondo)._aggiorna_blocchi()
	else:
		process_priority = 1000      # dopo il motore del mondo, che riaccenderebbe eroe e nemici
		# schermo nero finche' il mondo attorno non ha finito di caricarsi
		($Schermo/Nero as Control).modulate.a = 1.0
		gm.skin.attori_fermi = true
		await CutSalta.calma(self)
		if not is_inside_tree() or is_queued_for_deletion():
			return
	regia.play("domanda")


func _process(dt: float) -> void:
	if Engine.is_editor_hint() or gm == null or is_queued_for_deletion():
		return
	_t += dt
	gm.state = "fade"
	gm.skin.curve = 0.0
	($Camera as Camera3D).make_current()
	_attori(false)
	_luce_figure()
	_aloni_anima()
	_carro_a_terra()
	var sk2: W3DSkin = gm.skin
	sk2.env.ambient_light_energy = float(_ambiente_prima["amb"]) * 0.08
	sk2.sun.light_energy = float(_ambiente_prima["sole"]) * 0.1
	sk2.hero_light.light_energy *= 0.2
	_magia_anima()
	_spegni_luci_mondo()
	if _t > 1.5 and CutSalta.chiesto():
		_chiudi()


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
	gm.skin.attori_fermi = false
	var sk: W3DSkin = gm.skin
	_attori(true)
	_chiaroscuro_ripristina()
	gm.player.position = _prima["pos"]
	W3DWeather.gira_fine(gm)
	sk.curve = _prima["curve"]
	sk.cam.make_current()
	gm.hud.visible = _prima["hud"]
	gm.fade.color.a = 1.0
	gm.state = "play"
	gm.create_tween().tween_property(gm.fade, "color:a", 0.0, 0.6)
	var tappa := Campaign.step(gm)
	if tappa.has("atto"):
		gm.say(str(tappa["atto"]))      # il titolo dell'atto nuovo, che la scena ha coperto
	queue_free()


# ------------------------------------------------------------------ luci e ombre da cinema (solo in gioco)
var _mat_ombre: Array = []        # materiali delle figure col chiaroscuro
var _ombre_prima: Array = []      # [mesh, impostazione originale]
var _luci_mondo: Array = []       # [luce, energia originale]
var _ambiente_prima := {}
var _controluce: OmniLight3D


## ombre per tutti, luce dura da un lato e filo freddo dall'altro, controluce, mondo attorno piu scuro
func _chiaroscuro() -> void:
	if gm == null:
		return
	var fili := {"Eroe": Color(0.5, 0.6, 0.9), "Kurt": Color(0.9, 0.55, 0.3), "Caduti": Color(0.3, 0.7, 0.4)}
	for nome: String in fili:
		for mi: MeshInstance3D in get_node(nome).find_children("*", "MeshInstance3D", true, false):
			var m := mi.material_override as ShaderMaterial
			if m == null or m.shader == null or not m.shader.code.contains("dramma"):
				continue
			m = m.duplicate()
			mi.material_override = m
			m.set_shader_parameter("filo", fili[nome])
			_mat_ombre.append(m)
	# ogni oggetto della scena e del mondo attorno proietta ombra
	var radici: Array = [gm.skin.static_root]
	for ch in get_children():
		if not ["Schermo", "Camera", "Regia"].has(str(ch.name)):
			radici.append(ch)
	for r: Node in radici:
		if r == null:
			continue
		for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
			if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and m.get_aabb().size.length() > 0.15:
				_ombre_prima.append([m, m.cast_shadow])
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# le luci della scena (libro, Kurt, fanali) proiettano ombre nette
	for l: Light3D in find_children("Luce*", "Light3D", true, false):
		l.shadow_enabled = true
	# controluce freddo dietro le figure: le stacca dal buio
	_controluce = OmniLight3D.new()
	_controluce.name = "Controluce"
	_controluce.light_color = Color(0.45, 0.6, 1.0)
	_controluce.light_energy = 0.5
	_controluce.omni_range = 14.0
	_controluce.shadow_enabled = true
	add_child(_controluce)
	_controluce.position = Vector3(0.0, 3.5, -5.0)
	# luna fredda e ombre piu profonde
	var sk: W3DSkin = gm.skin
	_ambiente_prima = {"amb": sk.env.ambient_light_energy, "amb_col": sk.env.ambient_light_color,
		"sole": sk.sun.light_energy, "sole_col": sk.sun.light_color}
	sk.env.ambient_light_energy *= 0.12
	sk.env.ambient_light_color = sk.env.ambient_light_color.lerp(Color(0.34, 0.4, 0.62), 0.5)
	sk.sun.light_energy *= 0.12
	sk.sun.light_color = sk.sun.light_color.lerp(Color(0.55, 0.65, 1.0), 0.5)
	sk.sun.shadow_enabled = true
	sk.photo(1.6, 0.5)
	_magia_crea()
	_aloni()
	_luce_figure()


## la luce segue la camera: di lato e un po' dall'alto, dal basso quando e' un primo piano
func _luce_figure() -> void:
	if _mat_ombre.is_empty():
		return
	var cam: Camera3D = $Camera
	var vicino := minf(cam.global_position.distance_to($Eroe.global_position + Vector3(0, 1.2, 0)),
		cam.global_position.distance_to($Kurt.global_position + Vector3(0, 1.2, 0)))
	var primo_piano := vicino < 1.8
	var chiave := cam.global_basis.x * 0.8 + cam.global_basis.z * 0.65 + Vector3.UP * (-0.15 if primo_piano else 0.5)
	for m: ShaderMaterial in _mat_ombre:
		m.set_shader_parameter("chiave", chiave)
		m.set_shader_parameter("dramma", 0.8 if primo_piano else 0.72)


## le luci del villaggio (torce, lanterne) sono le fonti della notte: piu forti
func _spegni_luci_mondo() -> void:
	if _luci_mondo.is_empty() or Engine.get_process_frames() % 60 == 0:
		for l: Light3D in gm.skin.vp.find_children("*", "Light3D", true, false):
			if l is DirectionalLight3D or is_ancestor_of(l):
				continue
			var visto := false
			for r: Array in _luci_mondo:
				if r[0] == l:
					visto = true
			if not visto:
				_luci_mondo.append([l, l.light_energy])
	for r: Array in _luci_mondo:
		if is_instance_valid(r[0]):
			(r[0] as Light3D).light_energy = float(r[1]) * 0.5


func _chiaroscuro_ripristina() -> void:
	for n: Node in _magia_nodi:
		if is_instance_valid(n):
			n.queue_free()
	_magia_nodi.clear()
	for a: Array in _aloni_nodi:
		if is_instance_valid(a[0]):
			(a[0] as Node).queue_free()
	_aloni_nodi.clear()
	for r: Array in _ombre_prima:
		if is_instance_valid(r[0]):
			(r[0] as MeshInstance3D).cast_shadow = r[1]
	_ombre_prima.clear()
	for r: Array in _luci_mondo:
		if is_instance_valid(r[0]):
			(r[0] as Light3D).light_energy = float(r[1])
	_luci_mondo.clear()
	if not _ambiente_prima.is_empty():
		var sk: W3DSkin = gm.skin
		sk.env.ambient_light_energy = _ambiente_prima["amb"]
		sk.env.ambient_light_color = _ambiente_prima["amb_col"]
		sk.sun.light_energy = _ambiente_prima["sole"]
		sk.sun.light_color = _ambiente_prima["sole_col"]
		sk.photo(1.0, 1.0)
		_ambiente_prima.clear()


## aloni morbidi intorno a finestre, torce e lanterne vicine: la notte si legge dalle sue luci
var _aloni_nodi: Array = []      # [nodo, base, fase]


func _aloni() -> void:
	var sk: W3DSkin = gm.skin
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(0, 0, 0, 1))
	gr.set_offset(1, 1.0)
	gr.add_point(0.2, Color(0.35, 0.35, 0.35, 1))
	gr.add_point(0.55, Color(0.04, 0.04, 0.04, 1))
	gr.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_LINEAR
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
	mat.disable_fog = true      # con la foschia si vedrebbe il riquadro
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.albedo_texture = tex
	mat.albedo_color = Color(1.0, 0.66, 0.34, 1.0)
	mat.albedo_color *= 1.2
	mat.disable_receive_shadows = true
	mat.no_depth_test = false
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE
	var centro := Vector2(global_position.x, global_position.z)
	for k in sk.chunks:
		for l in sk.chunks[k]["lamps"]:
			var lv: Vector4 = l
			var wp := Vector2(lv.x, lv.z) + sk.world_off
			if wp.distance_to(centro) > 32.0:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = qm
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.top_level = true
			add_child(mi)
			mi.global_position = Vector3(wp.x, sk.elev_at(wp.x, wp.y) + lv.y, wp.y)
			var base := clampf(2.2 + lv.w * 1.8, 2.8, 6.0)
			mi.scale = Vector3(base, base, 1.0)
			_aloni_nodi.append([mi, base, wp.x * 3.1])


func _aloni_anima() -> void:
	var t := Time.get_ticks_msec() * 0.001
	for a: Array in _aloni_nodi:
		var f := 1.0 + sin(t * 11.0 + float(a[2])) * 0.05 + sin(t * 23.0 + float(a[2])) * 0.03
		(a[0] as Node3D).scale = Vector3(float(a[1]) * f, float(a[1]) * f, 1.0)


# ------------------------------------------------------------------ la magia del libro, piu' impressionante
const MAGIA_DA := 7.6
const MAGIA_A := 17.6
var _magia_nodi: Array = []
var _m_pilastro: MeshInstance3D
var _m_anelli: Array = []
var _m_alone: MeshInstance3D
var _m_luce: OmniLight3D
var _m_particelle: CPUParticles3D


func _tex_radiale() -> GradientTexture2D:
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
	return tex


func _mat_luce(col: Color, tex: Texture2D = null, billboard := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true      # con la foschia si vedrebbe il riquadro
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = col
	m.albedo_texture = tex
	m.disable_receive_shadows = true
	if billboard:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
	return m


func _magia_crea() -> void:
	var centro := Vector3(0.0, 0.0, -0.4)
	var viola := Color(0.55, 0.3, 1.0)
	var tex := _tex_radiale()
	# colonna di luce che sale dal cerchio
	_m_pilastro = MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.2
	cil.bottom_radius = 0.75
	cil.height = 10.0
	cil.radial_segments = 24
	cil.material = _mat_luce(viola * 0.5)
	_m_pilastro.mesh = cil
	_m_pilastro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_m_pilastro)
	_m_pilastro.position = centro + Vector3(0, 5.0, 0)
	_m_pilastro.visible = false
	# onde runiche che si allargano a ripetizione
	for i in 3:
		var a := MeshInstance3D.new()
		var toro := TorusMesh.new()
		toro.inner_radius = 0.93
		toro.outer_radius = 1.0
		toro.rings = 48
		toro.ring_segments = 6
		toro.material = _mat_luce(viola)
		a.mesh = toro
		a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(a)
		a.position = centro + Vector3(0, 0.1, 0)
		a.visible = false
		_m_anelli.append(a)
	# alone grande sul libro
	_m_alone = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.material = _mat_luce(Color(0.6, 0.4, 1.0) * 1.3, tex, true)
	_m_alone.mesh = q
	_m_alone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_m_alone)
	_m_alone.position = centro + Vector3(0, 1.1, 0.55)
	_m_alone.visible = false
	# luce viola che proietta le ombre delle figure tutto attorno
	_m_luce = OmniLight3D.new()
	_m_luce.light_color = Color(0.6, 0.35, 1.0)
	_m_luce.light_energy = 0.0
	_m_luce.omni_range = 24.0
	_m_luce.omni_attenuation = 0.9
	_m_luce.shadow_enabled = true
	add_child(_m_luce)
	_m_luce.position = centro + Vector3(0, 1.8, 0.3)
	# scintille che salgono dal cerchio
	_m_particelle = CPUParticles3D.new()
	_m_particelle.amount = 140
	_m_particelle.lifetime = 2.6
	_m_particelle.emitting = false
	_m_particelle.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_m_particelle.emission_ring_axis = Vector3.UP
	_m_particelle.emission_ring_radius = 2.6
	_m_particelle.emission_ring_inner_radius = 0.6
	_m_particelle.emission_ring_height = 0.1
	_m_particelle.direction = Vector3.UP
	_m_particelle.spread = 8.0
	_m_particelle.initial_velocity_min = 1.2
	_m_particelle.initial_velocity_max = 3.2
	_m_particelle.gravity = Vector3.ZERO
	_m_particelle.scale_amount_min = 0.5
	_m_particelle.scale_amount_max = 1.2
	var pm := QuadMesh.new()
	pm.size = Vector2(0.14, 0.14)
	pm.material = _mat_luce(Color(0.75, 0.55, 1.0) * 1.6, tex, true)
	_m_particelle.mesh = pm
	_m_particelle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_m_particelle)
	_m_particelle.position = centro + Vector3(0, 0.05, 0)
	_magia_nodi = [_m_pilastro, _m_alone, _m_luce, _m_particelle] + _m_anelli


## intensita' della magia: sale con la voce di Kilgore, un lampo a 8,2 s, poi si spegne
func _magia_forza(t: float) -> float:
	if t < MAGIA_DA or t > MAGIA_A:
		return 0.0
	var su := smoothstep(MAGIA_DA, MAGIA_DA + 1.0, t)
	var giu := 1.0 - smoothstep(13.5, MAGIA_A, t)
	var lampo := exp(-absf(t - 8.2) * 3.0) * 1.2
	return clampf(su * giu + lampo, 0.0, 2.0)


func _magia_anima() -> void:
	if _m_luce == null:
		return
	var regia: AnimationPlayer = $Regia
	var t: float = regia.current_animation_position if regia.is_playing() else 0.0
	var f := _magia_forza(t)
	var puls := 1.0 + sin(t * 9.0) * 0.12
	var on := f > 0.02
	_m_pilastro.visible = on
	_m_alone.visible = on
	_m_particelle.emitting = f > 0.1
	if on:
		_m_pilastro.scale = Vector3(1.0 + sin(t * 7.0) * 0.08, 1.0, 1.0 + sin(t * 7.0) * 0.08) * (0.4 + 0.6 * minf(f, 1.0))
		(_m_pilastro.mesh as CylinderMesh).material.set("albedo_color", Color(0.55, 0.3, 1.0) * (0.28 * f))
		var s := (3.0 + 6.0 * f) * puls
		_m_alone.scale = Vector3(s, s, 1.0)
		(_m_alone.mesh as QuadMesh).material.set("albedo_color", Color(0.6, 0.4, 1.0) * (0.9 * minf(f, 1.4)))
	for i in _m_anelli.size():
		var a: MeshInstance3D = _m_anelli[i]
		var fase := fposmod(t * 0.55 + i / 3.0, 1.0)
		a.visible = on
		if on:
			var r := 0.4 + fase * 5.5
			a.scale = Vector3(r, 0.3, r)
			((a.mesh as TorusMesh).material as StandardMaterial3D).albedo_color = Color(0.55, 0.3, 1.0) * ((1.0 - fase) * 1.3 * minf(f, 1.2))
	_m_luce.light_energy = 14.0 * f * puls
	for m: ShaderMaterial in _mat_ombre:
		m.set_shader_parameter("magia", Vector4(_m_luce.global_position.x, _m_luce.global_position.y, _m_luce.global_position.z, f))
	var sk3: W3DSkin = gm.skin
	sk3.env.ambient_light_color = Color(0.34, 0.4, 0.62).lerp(Color(0.5, 0.25, 1.0), minf(f, 1.0))
	sk3.env.ambient_light_energy = float(_ambiente_prima["amb"]) * (0.08 + 0.9 * minf(f, 1.0))
	# le luci del libro e della terra, comandate dalla regia, crescono con la magia
	for nome: String in ["LuceLibro", "LuceTerra"]:
		var l: OmniLight3D = get_node(nome)
		l.light_energy *= 1.0 + 1.5 * f
		l.shadow_enabled = true


## il carro segue il suolo: la via non e' in piano e restava mezzo sotto terra
func _carro_a_terra() -> void:
	var c: Node3D = $Carro
	var g := c.global_position
	g.y = gm.skin.elev_at(g.x, g.z) + 0.08
	c.global_position = g
