class_name BufereCine
extends Node3D
## L'ENTRATA DELLE TRE BUFERE in una via di Vespra (Atto II, prima del cimitero), dentro il mondo vero. La regia sta in
## scenes/bufere/cutscene.tscn: figure, camera, lame ed effetti sono nodi e tracce dell'AnimationPlayer "Regia", da
## spostare in Godot (F6 la fa vedere da sola). Qui ci sono solo l'aggancio al gioco, la pioggia e il tremolio dei
## fulmini.

const SCENA := "res://scenes/bufere/cutscene.tscn"
const FLAG := "bufere_viste"
const ORIGINE := Vector2(-32.0, -3.6)      # il punto della via principale (coordinate del mondo 3D)
const GIRO := -PI / 2.0 + 0.18      # il fondo della scena guarda lungo la via, verso est
## le tappe in cui puo' partire: la sua e, per chi l'ha saltata, quelle dopo, prima di incontrare Pioggia nella palude
const TAPPE := ["a2_cimitero", "a2_fulmine", "a2_palude"]
const ATTESA_MS := 9000       # millisecondi di cielo che si chiude prima che le tre entrino
static var _attesa_da := 0
static var prova := false     # le prove automatiche la vogliono (di norma li' le scene non partono)
static var pura := false      # prova: la scena senza cielo, orizzonte e luci aggiunti dopo
static var _lampo_t := 0

var gm                       # Main (nullo con F6)
var _t := 0.0
var _prima := {}
var _ombre := []            # [materiale, e' un discepolo]


## la scena deve ancora partire: finche' e' cosi' il cimitero non si chiude, neanche se i suoi luoghi erano gia' visti
static func dovuta(m, tappa: String) -> bool:
	return TAPPE.has(tappa) and not Story.flags(m).has(FLAG) and (m.loading_enabled() or prova) and m.skin is W3DSkin


## chiamata a ogni fotogramma della campagna; vero se la scena e' partita. Parte ovunque ci si trovi (1 gen): prima
## valeva solo vicino a Vespra, e chi correva via nei secondi di attesa la perdeva.
static func forse(m, tappa: String) -> bool:
	if not dovuta(m, tappa) or m.state != "play" or m.area != "world":
		return false
	# la scena non arriva a freddo: dopo le parole dell'Anziano il cielo si chiude, lampi e tuoni si fanno piu' vicini,
	# e solo allora si vedono le tre
	var ora := Time.get_ticks_msec()
	var sk: W3DSkin = m.skin
	if _attesa_da == 0:
		_attesa_da = ora
		_lampo_t = ora + 1500
		m.weather = "storm"
		m.weather_forced = true
		m.weather_t = 600.0
	if ora >= _lampo_t and sk.weather3d != null:
		sk.weather3d.strike()
		_lampo_t = ora + int(2200 - mini(ora - _attesa_da, 6000) * 0.25)
	if ora - _attesa_da < ATTESA_MS or Vita._combatte(m):      # mai nel mezzo di un combattimento
		return false
	_attesa_da = 0
	Story.flags(m)[FLAG] = true
	play(m)
	return true


static func play(m) -> BufereCine:
	var sk: W3DSkin = m.skin
	var c: BufereCine = (load(SCENA) as PackedScene).instantiate()
	c.gm = m
	# in gioco la via, il cielo e la luna sono quelli veri
	for nome: String in ["Anteprima", "Cielo", "Luna"]:
		c.get_node(nome).free()
	for v in sk.vp.get_children():      # la scena delle luci sul villaggio (cielo rosso, fuochi arancioni) non deve restare accesa sotto la bufera
		if v.get_script() != null and str((v.get_script() as Script).resource_path).ends_with("luci_cine.gd"):
			v.queue_free()
	var at: Vector2 = ORIGINE + sk.world_off
	c.position = Vector3(at.x, sk.elev_at(at.x, at.y), at.y)
	c.rotation.y = GIRO
	c._prima = {"curve": sk.curve, "hud": m.hud.visible, "pos": m.player.position}
	m.player.position = at * 16.0      # il mondo si carica e si illumina attorno a chi gioca
	m.state = "fade"
	m.hud.visible = false
	sk.curve = 0.0
	W3DWeather.gira(m, "storm")      # ora e meteo della scena, uguali per tutti
	sk.vp.add_child(c)
	return c


func _enter_tree() -> void:
	if gm == null:
		VistaMondo.prova = true      # con F6 la via si vede anche fuori dall'editor


func _ready() -> void:
	if has_node("Schermo/Grido"):      # il grido delle tre, col carattere del gioco
		Sottotitolo.veste($Schermo/Grido as Label)
	# le figure seguono solo la regia, non le loro mosse di riposo
	for ap: AnimationPlayer in find_children("Mosse", "AnimationPlayer", true, false):
		ap.autoplay = ""
		ap.stop()
		ap.active = false
	var regia: AnimationPlayer = $Regia
	regia.animation_finished.connect(func(_n): _chiudi())
	($Camera as Camera3D).make_current()
	if gm == null:
		for i in 10:      # i blocchi subito tutti, non pochi per volta
			($Anteprima as VistaMondo)._aggiorna_blocchi()
	else:
		process_priority = 1000      # dopo il motore del mondo, che riaccenderebbe eroe e nemici
	_chiaroscuro()
	if not pura:
		_cielo_e_orizzonte()
	_trova_gomiti()
	_trova_lancio()
	($Regia as AnimationPlayer).mixer_applied.connect(_lame_in_pugno)
	_trova_discepoli()
	_ombre_tutto()
	for l: Light3D in find_children("Bagliore", "Light3D", true, false):
		l.shadow_enabled = true      # il bagliore del fulmine proietta ombre nette sulle figure
	if has_node("Schermo/Pellicola"):      # aloni freddi: col lampo lo schermo quasi bianco virava all arancione, come un incendio
		var film := ($Schermo/Pellicola as ColorRect).material as ShaderMaterial
		film.set_shader_parameter("tinta_alone", Vector3(0.75, 0.9, 1.3))
		film.set_shader_parameter("ingiallisci", 0.0)
	if gm != null:
		# schermo nero finche' il mondo attorno non ha finito di caricarsi: uno scatto lento non deve mangiare l'inizio
		($Schermo/NeroSchermo as Control).modulate.a = 1.0
		gm.skin.attori_fermi = true
		await CutSalta.calma(self)
		if not is_inside_tree() or is_queued_for_deletion():
			return
	regia.play("entrata")


## a che punto e' la regia (zero finche' aspetta dietro il nero)
func _ora() -> float:
	var r: AnimationPlayer = $Regia
	return r.current_animation_position if r.is_playing() else 0.0


func _process(dt: float) -> void:
	_t += dt
	_piega_gomiti(dt)
	_fuga_varia()
	if has_node("Schermo/LampoSchermo"):
		($Schermo/LampoSchermo as Control).modulate.a *= 0.3      # il lampo non schiarisce tutto lo schermo
	_luce_figure()
	for g: Node3D in $Pioggia_gocce.get_children():
		g.position.y -= dt * 17.0
		if g.position.y < 0.0:
			g.position.y += 5.0
	for b: MeshInstance3D in $Foschia.get_children():
		(b.material_override as ShaderMaterial).set_shader_parameter("tempo", _t)
	# i fulmini hanno due disegni, che si alternano
	var primo := int(_t * 14.0) % 2 == 0
	for nome: String in ["Fulmine", "Scariche"]:
		(get_node(nome + "/A") as Node3D).visible = primo
		(get_node(nome + "/B") as Node3D).visible = not primo
	if gm == null or is_queued_for_deletion():
		return
	gm.state = "fade"
	gm.skin.curve = 0.0
	($Camera as Camera3D).make_current()
	_attori(false)
	if not pura and not OS.get_cmdline_user_args().has("--senzatempesta"):
		_tempesta()
	_prova()
	_prova_nodi()
	if _t > 1.5 and CutSalta.chiesto():
		_chiudi()


## le figure della scena hanno materiali loro, con le ombre da cinema (gli altri personaggi non cambiano)
func _chiaroscuro() -> void:
	var fili := {"Tuono": Color(0.25, 0.75, 0.2), "Pioggia": Color(0.25, 0.4, 0.85), "Lampo": Color(0.2, 0.7, 0.9),
		"Rissa": Color(0.3, 0.26, 0.42), "Lame": Color(0.5, 0.6, 0.8)}
	for nome: String in fili:
		for mi: MeshInstance3D in get_node(nome).find_children("*", "MeshInstance3D", true, false):
			var m := mi.material_override as ShaderMaterial
			if m == null:
				continue
			m = m.duplicate()
			mi.material_override = m
			m.set_shader_parameter("filo", fili[nome])
			_ombre.append(m)
	_luce_figure()


## la luce segue la camera: sempre di lato, e dal basso quando e' un primo piano
func _luce_figure() -> void:
	var cam: Camera3D = $Camera
	var vicino := 99.0
	for nome: String in ["Tuono", "Pioggia", "Lampo"]:
		var f: Node3D = get_node(nome)
		if f.visible:
			vicino = minf(vicino, cam.global_position.distance_to(f.global_position + Vector3(0, 1.2, 0)))
	var primo_piano := vicino < 1.8
	var lato := cam.global_basis.x
	var avanti := cam.global_basis.z
	var chiave := lato * 0.8 + avanti * 0.65 + Vector3.UP * (-0.15 if primo_piano else 0.5)
	for m: ShaderMaterial in _ombre:
		m.set_shader_parameter("chiave", chiave)
		m.set_shader_parameter("dramma", (0.95 if primo_piano else 0.9) * (1.0 if gm == null else 0.8))


## chiamata dalle tracce della regia
func suono(nome: String) -> void:
	if gm == null:
		load("res://scripts/suono_prova.gd").suona(self, nome, ($Regia as AnimationPlayer).current_animation_position)
		return
	if nome == "uemando":      # il grido: il file audio/sfx/uemando.* se c'e', altrimenti il ruggito
		gm.snd2(nome, "roar")
	else:
		gm.snd(nome)


## personaggi e nemici veri non si vedono durante la scena
func _attori(si: bool) -> void:
	for id in gm.skin.dyn:
		var n: Variant = gm.skin.dyn[id].get("node")
		if is_instance_valid(n):
			(n as Node3D).visible = si


func _chiudi() -> void:
	if gm == null or is_queued_for_deletion():
		return
	gm.skin.attori_fermi = false
	var sk: W3DSkin = gm.skin
	_attori(true)
	sk.fade_cine = 0.0
	_ombre_ripristina()
	if sk.weather3d != null:
		sk.weather3d.sky_mat.set_shader_parameter("tempesta", 0.0)
		sk.env.fog_sky_affect = W3DWeather.SKY_FOG
		sk.env.background_energy_multiplier = 1.0
	gm.player.position = _prima["pos"]
	gm.ensure_area(gm.player.position, 2)      # si puo' essere partiti da lontano
	gm.player.cam.reset_smoothing()
	W3DWeather.gira_fine(gm)
	sk.curve = _prima["curve"]
	sk.cam.make_current()
	gm.hud.visible = _prima["hud"]
	gm.fade.color.a = 1.0
	gm.state = "play"
	gm.create_tween().tween_property(gm.fade, "color:a", 0.0, 0.6)
	queue_free()


# ------------------------------------------------------------------ cielo, orizzonte e luci della tempesta
var _lampo_luce: OmniLight3D
var _sfondo_lontano: Array = []


## cielo coperto e minaccioso, colline scure oltre il villaggio con qualche luce lontana, luci cariche di temporale
func _cielo_e_orizzonte() -> void:
	if gm == null:
		RenderingServer.global_shader_parameter_set("disegno_inquieto", 1.0)      # con F6 le figure sono comunque quelle inquietanti
	else:
		(gm.skin as W3DSkin).fade_cine = 75.0      # il villaggio si vede lontano, non sprofonda a pochi passi
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var o := Node3D.new()
	o.name = "Orizzonte"
	add_child(o)
	# due file di colline: la piu' lontana alta e piu' chiara nella foschia, la vicina bassa e nera
	for fila: Array in [[150.0, 34.0, Color(0.055, 0.07, 0.12), 0.9], [105.0, 17.0, Color(0.02, 0.025, 0.045), 1.7]]:
		var raggio: float = fila[0]
		var alto: float = fila[1]
		var n := 120
		var v := PackedVector3Array()
		var cols := PackedColorArray()
		var h: Array = []
		for i in n + 1:
			var a := float(i % n) / float(n) * TAU
			h.append(alto * (0.25 + 0.75 * (0.5 + 0.5 * sin(a * 3.0 + fila[3] * 7.0) * 0.6 + 0.4 * sin(a * 8.0 + 2.0))) * rng.randf_range(0.7, 1.15))
		for i in n:
			var a0 := float(i) / float(n) * TAU
			var a1 := float(i + 1) / float(n) * TAU
			var p0 := Vector3(cos(a0) * raggio, 0, sin(a0) * raggio)
			var p1 := Vector3(cos(a1) * raggio, 0, sin(a1) * raggio)
			var t0 := p0 + Vector3(0, h[i], 0)
			var t1 := p1 + Vector3(0, h[i + 1], 0)
			var b0 := p0 + Vector3(0, -45.0, 0)
			var b1 := p1 + Vector3(0, -45.0, 0)
			var chiaro: Color = (fila[2] as Color) * 1.5
			for q: Array in [[b0, t0, t1, b0, t1, b1]]:
				for pt: Vector3 in q:
					v.append(pt)
					cols.append(chiaro if pt.y > -1.0 else fila[2])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_COLOR] = cols
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.disable_fog = true
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.add_child(mi)
	# finestre e torce lontane: il mondo continua oltre le case
	var lume := StandardMaterial3D.new()
	lume.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lume.albedo_color = Color(1.0, 0.66, 0.3)
	lume.disable_fog = true
	var bx := BoxMesh.new()
	bx.size = Vector3(0.7, 0.55, 0.2)
	for i in 70:
		var a := rng.randf() * TAU
		var r := rng.randf_range(62.0, 98.0)
		var mi2 := MeshInstance3D.new()
		mi2.mesh = bx
		mi2.material_override = lume
		mi2.position = Vector3(cos(a) * r, rng.randf_range(0.2, 3.5), sin(a) * r)
		mi2.rotation.y = -a + PI / 2.0
		mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.add_child(mi2)
		_sfondo_lontano.append(mi2)
	# controluce freddo dietro le tre: le stacca dal buio e porta le ombre verso la camera
	var dietro := OmniLight3D.new()
	dietro.name = "Controluce"
	dietro.light_color = Color(0.72, 0.74, 0.8)
	dietro.light_energy = 0.15
	dietro.omni_range = 16.0
	dietro.shadow_enabled = true
	add_child(dietro)
	dietro.position = Vector3(0, 4.0, -5.0)
	_lampo_luce = OmniLight3D.new()
	_lampo_luce.omni_range = 6.5      # luce del fulmine: estrema ma solo vicino a lui, sui fianchi delle figure
	_lampo_luce.omni_attenuation = 2.2
	_lampo_luce.name = "LuceLampo"
	_lampo_luce.light_color = Color(0.75, 0.85, 1.0)
	_lampo_luce.shadow_opacity = 1.0
	_lampo_luce.light_energy = 0.0
	_lampo_luce.shadow_enabled = true
	add_child(_lampo_luce)


## a ogni fotogramma: il cielo si carica, la luce segue i lampi del meteo
func _tempesta() -> void:
	var sk: W3DSkin = gm.skin
	if sk.weather3d == null:
		return
	var w: W3DWeather = sk.weather3d
	if not OS.get_cmdline_user_args().has("--noA"):
		w.sky_mat.set_shader_parameter("tempesta", 0.35)
	if not OS.get_cmdline_user_args().has("--noA"):
		w.sky_mat.set_shader_parameter("nuvole", 1.0)
	if not OS.get_cmdline_user_args().has("--noB"):
		sk.env.fog_sky_affect = 0.06
	# qualunque ora sia nel gioco, qui e notte di tempesta: niente brace dell alba ne sole caldo (sembrava un incendio)
	if not OS.get_cmdline_user_args().has("--noA"):
		w.sky_mat.set_shader_parameter("crepuscolo", 0.0)
	if not OS.get_cmdline_user_args().has("--noA"):
		w.sky_mat.set_shader_parameter("giorno", 0.0)
	if not OS.get_cmdline_user_args().has("--noB"):
		pass      # la nebbia e le luci restano dei colori del mondo
	if not OS.get_cmdline_user_args().has("--noC1"):
		pass
	if not OS.get_cmdline_user_args().has("--noC2"):
		pass
	sk.env.background_energy_multiplier = 1.0      # il cielo resta ben visibile anche con la scena scura
	sk.env.ambient_light_energy *= 1.0      # la luce del mondo, senza oscurare
	sk.sun.light_energy *= 1.0
	if not OS.get_cmdline_user_args().has("--noC3"):
		sk.env.tonemap_exposure = 1.0      # il lampo del meteo moltiplica l esposizione fino a 2.6 volte: le pareti calde virano all arancione
	if not OS.get_cmdline_user_args().has("--noD"):
		w.haze_col = Color(0.3, 0.31, 0.36)      # i banchi di nebbia del meteo hanno la tinta del bioma (qui arancione): erano loro il rosso alle spalle
	if _lampo_luce != null:
		var bolt := 1.0 if has_node("Fulmine") and (get_node("Fulmine") as Node3D).visible else 0.0
		_lampo_luce.light_energy = bolt * 60.0
		if has_node("Fulmine"):      # la luce viene dal fulmine: illumina solo il lato delle figure rivolto verso di lui
			var da: Vector3 = (get_node("Fulmine") as Node3D).global_position + Vector3(0, 5.0, 0)
			var a: Vector3 = Vector3.ZERO
			var n := 0
			for nome: String in ["Tuono", "Pioggia", "Lampo"]:
				if has_node(nome):
					a += (get_node(nome) as Node3D).global_position
					n += 1
			if n > 0 and da.distance_to(a / n) > 0.5:
				_lampo_luce.global_position = (get_node("Fulmine") as Node3D).global_position + Vector3(0, 2.2, 0)
	for i in _sfondo_lontano.size():      # le luci lontane tremano appena
		(_sfondo_lontano[i] as Node3D).visible = fposmod(_t * 0.7 + float(i) * 1.37, 9.0) > 0.25


# ------------------------------------------------------------------ gomiti
var _gomiti: Array = []      # [braccio, avambraccio]


func _trova_gomiti() -> void:
	for lato: String in ["sx", "dx"]:
		for b: Node3D in find_children("Braccio_" + lato, "Node3D", true, false):
			var av := b.get_node_or_null("Avambraccio_" + lato) as Node3D
			if av != null:
				_gomiti.append([b, av])


## la regia muove solo le spalle: il gomito si piega da solo, poco a braccio disteso lungo il fianco e molto quando
## la spalla alza il braccio (come chi si protegge, chi carica un pugno, chi lancia le braccia al cielo)
func _piega_gomiti(dt: float) -> void:
	var k := 1.0 - exp(-dt * 14.0)
	for g: Array in _gomiti:
		var b: Node3D = g[0]
		var av: Node3D = g[1]
		var alzato := clampf(-b.rotation.x, 0.0, 3.2)
		var voluto := -(0.28 + alzato * 0.34)      # rotazione negativa = l'avambraccio sale verso il braccio
		if av.has_meta("presa"):      # chi impugna qualcosa ha l'avambraccio gia' piegato
			voluto = minf(voluto + float(av.get_meta("presa")["piega"]), 0.0)
		av.rotation.x = lerpf(av.rotation.x, voluto, k)


## le lame del grido (Lame/Lama0..2) nella regia stanno sospese davanti alla camera: qui, appena la regia ha mosso tutto,
## finiscono nel pugno di chi le tiene, e il pugno si chiude attorno al manico. Al lancio partono dalla mano
const LAME_DI := ["Pioggia", "Tuono", "Lampo"]
var _lancio := INF      # quando le lame partono: l'ultima volta che la regia accende Lama0 (si legge dalla timeline, che si puo' spostare)
var _da_mano := {}


func _trova_lancio() -> void:
	var regia: AnimationPlayer = $Regia
	for nome in regia.get_animation_list():
		var a := regia.get_animation(nome)
		var tr := a.find_track(^"Lame/Lama0:visible", Animation.TYPE_VALUE)
		if tr < 0 or a.length < 1.0:
			continue
		for k in a.track_get_key_count(tr):
			if bool(a.track_get_key_value(tr, k)):
				_lancio = a.track_get_key_time(tr, k)


func _lame_in_pugno() -> void:
	var ora := _ora()
	for i in LAME_DI.size():
		var lama := get_node_or_null("Lame/Lama%d" % i) as Node3D
		var av := get_node_or_null("%s/Giro/Figura/Verso/Corpo/Braccio_dx/Avambraccio_dx" % LAME_DI[i]) as Node3D
		if lama == null or av == null or not av.has_meta("presa"):
			continue
		var pugno := av.get_node_or_null("Pugno_dx") as Node3D
		if pugno == null:
			continue
		if ora >= _lancio:
			pugno.basis = Basis.IDENTITY
			if _da_mano.has(i) and ora < _lancio + 0.22:
				lama.global_position = (_da_mano[i] as Vector3).lerp(lama.global_position, smoothstep(0.0, 1.0, (ora - _lancio) / 0.22))
			continue
		_da_mano[i] = pugno.global_position
		if not lama.visible:
			pugno.basis = Basis.IDENTITY
			continue
		var pr: Dictionary = av.get_meta("presa")
		var e: Vector3 = -(pr["verso"] as Vector3)
		var u: Vector3 = pr["asse"]
		var gira := av.global_basis.orthonormalized()
		var manico := (lama.global_basis.orthonormalized() * (Basis.from_euler(Vector3(0.55, 0.15, -0.25)) * Vector3.UP)).normalized()
		var d := (gira.inverse() * manico).normalized()
		var ang := e.angle_to(d)
		var giusto := clampf(ang, 1.0, 2.1)      # un polso non tiene la lama in fila col braccio
		if e.cross(d).length() > 0.01 and giusto != ang:
			d = e.rotated(e.cross(d).normalized(), giusto)
			lama.global_basis = Basis(Quaternion(manico, (gira * d).normalized())) * lama.global_basis
		lama.global_position = pugno.global_position
		pugno.basis = _telaio_presa(d, e) * _telaio_presa(u, e).inverse()


func _telaio_presa(a: Vector3, b: Vector3) -> Basis:
	var x := a.normalized()
	var y := (b - x * b.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


## prova (solo da riga di comando): spegne un elemento alla volta per capire cosa colora la scena
func _prova() -> void:
	var a := OS.get_cmdline_user_args()
	if a.has("--v_luci"):
		for l: Light3D in find_children("*", "Light3D", true, false):
			if l.name != "LuceLampo":
				l.visible = false
	if a.has("--v_fulmine"):
		$Fulmine.visible = false
		$Scariche.visible = false
	if a.has("--v_film"):
		$Schermo/Pellicola.visible = false
	if a.has("--v_lamposchermo"):
		$Schermo/LampoSchermo.visible = false
	if a.has("--v_sole"):
		gm.skin.sun.visible = false
	if a.has("--v_mondoluci"):
		for l: Light3D in gm.skin.vp.find_children("*", "Light3D", true, false):
			if not is_ancestor_of(l):
				l.visible = false
	if a.has("--v_cielo"):
		gm.skin.env.background_mode = Environment.BG_COLOR
		gm.skin.env.background_color = Color(0.05, 0.06, 0.12)


## le luci arancioni del mondo (torce e lanterne del villaggio fuori dalla prigione) coloravano tutta la scena di rosso:
## durante la cutscene si abbassano, alla fine tornano come prima
var _luci_mondo: Array = []      # [luce, energia originale]


func _spegni_luci_mondo() -> void:
	if _luci_mondo.is_empty() or Engine.get_process_frames() % 60 == 0:
		for l: Light3D in gm.skin.vp.find_children("*", "Light3D", true, false):
			if l is DirectionalLight3D or is_ancestor_of(l) or l.name == "LuceLampo":
				continue
			var visto := false
			for r: Array in _luci_mondo:
				if r[0] == l:
					visto = true
			if not visto:
				_luci_mondo.append([l, l.light_energy])
	for r: Array in _luci_mondo:
		if is_instance_valid(r[0]):
			(r[0] as Light3D).light_energy = float(r[1]) * 1.0


func _ripristina_luci_mondo() -> void:
	for r: Array in _luci_mondo:
		if is_instance_valid(r[0]):
			(r[0] as Light3D).light_energy = float(r[1])
	_luci_mondo.clear()


func _prova_nodi() -> void:
	var a := OS.get_cmdline_user_args()
	for k: String in ["Foschia", "FumoVerde", "FumoGrigio", "Polvere", "Crepa", "Sporco", "Orizzonte", "Pioggia_gocce"]:
		if a.has("--n_" + k) and has_node(k):
			get_node(k).visible = false


# ------------------------------------------------------------------ ombre per tutti, fuga dei paesani
var _ombre_prima: Array = []      # [mesh, impostazione originale]


## ogni oggetto della scena e del mondo attorno riceve luce e proietta ombra (a scena finita tutto torna com'era)
func _ombre_tutto() -> void:
	var escludi := ["Fulmine", "Scariche", "Pioggia_gocce", "Foschia", "FumoVerde", "FumoGrigio", "Orizzonte", "Polvere", "Sporco", "Schermo"]
	var radici: Array = [gm.skin.static_root] if gm != null else []
	for ch in get_children():
		if not escludi.has(str(ch.name)):
			radici.append(ch)
	for r: Node in radici:
		if r == null:
			continue
		for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
			if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and m.get_aabb().size.length() > 0.15:
				_ombre_prima.append([m, m.cast_shadow])
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _ombre_ripristina() -> void:
	for r: Array in _ombre_prima:
		if is_instance_valid(r[0]):
			(r[0] as MeshInstance3D).cast_shadow = r[1]
	_ombre_prima.clear()


var _disc: Array = []      # [verso, braccio sinistro, stile, fase]


func _trova_discepoli() -> void:
	if not has_node("Rissa"):
		return
	var i := 0
	for n: Node3D in $Rissa.get_children():
		var v := n.get_node_or_null("Verso") as Node3D
		if v != null:
			_disc.append([v, n.find_child("Braccio_sx", true, false), i % 4, float(i) * 1.37])
			i += 1


## chi scappa lo fa a modo suo: zigzag, saltelli, corsa china con le braccia a pompare, barcollando con le braccia al cielo
func _fuga_varia() -> void:
	var T: float = _ora()
	var u := T - 21.15
	for d: Array in _disc:
		var v: Node3D = d[0]
		var bs := d[1] as Node3D
		var s: float = d[3]
		if u < 0.0:
			v.position = Vector3.ZERO
			v.rotation = Vector3.ZERO
			continue
		var k := minf(u * 3.0, 1.0)
		match int(d[2]):
			0:
				v.position = Vector3(sin(u * 7.0 + s) * 0.7, 0, 0.5 * u) * k
				v.rotation = Vector3(0, 0, cos(u * 7.0 + s) * 0.22) * k
				if bs != null:
					bs.rotation.x = (-2.3 + sin(u * 9.0 + s) * 0.5) * k
			1:
				v.position = Vector3(sin(u * 2.0 + s) * 0.5, absf(sin(u * 9.0 + s)) * 0.4, -0.6 * u) * k
				v.rotation = Vector3(0, sin(u * 2.0 + s) * 0.6, 0) * k
				if bs != null:
					bs.rotation.x = (-1.2 + sin(u * 11.0) * 0.9) * k
			2:
				v.rotation = Vector3(-0.35, 0, sin(u * 12.0 + s) * 0.08) * k
				v.position = Vector3(0, absf(sin(u * 12.0 + s)) * 0.1, 1.2 * u) * k
				if bs != null:
					bs.rotation.x = sin(u * 12.0 + s) * 1.3 * k
			_:
				v.rotation = Vector3(0, 0, sin(u * 5.0 + s) * 0.38) * k
				v.position = Vector3(sin(u * 3.0 + s) * 0.6, 0, -1.0 * u) * k
				if bs != null:
					bs.rotation.x = (-2.7 + sin(u * 10.0) * 0.35) * k
