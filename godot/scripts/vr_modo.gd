extends Node
## VR (Meta Quest 3 collegato al PC con Link / Air Link / Steam Link). Si accende dalle impostazioni (MODALITA VR):
## il gioco si rilancia con --xr-mode on, perche' OpenXR va acceso all'avvio del motore.
##
## E' lo stesso gioco e lo stesso exe della versione normale: qui sta tutto cio' che cambia col visore.
##  - la stanza: scenes/vr/stanza.tscn (si modifica nell'editor). Il giocatore ci sta dentro, davanti a un tavolo;
##  - la vasca del tavolo: ci entra il mondo di gioco, piano e tagliato netto sul bordo. Gli shader del mondo vengono
##    adattati solo qui, in memoria, quando la VR parte: i file e il gioco normale restano identici;
##  - il cartellone: titolo, menu, mappa e borsa, con la cornice, dentro la stanza. Mentre si gioca la cornice sparisce e
##    resta la sola interfaccia dietro il mondo. Lo sfondo e' trasparente davvero (finestra trasparente, niente colore chiave);
##  - lo schermo: cutscene, prima persona, volo e scorrimento hanno una camera loro: si guardano sul cartellone grande.
##
## Mani: grip destro = afferra il tavolo (sposta il punto di vista); i due grip insieme = ruota e ingrandisce il mondo.
## Punto di vista: all'avvio ci si ritrova davanti al tavolo (Posti/Testa), ovunque si stia nella stanza vera. Per tornarci:
## grip sinistro + levetta destra premuta (HOME da tastiera), oppure la ricentratura del visore.
## Grip sinistro + levetta sinistra premuta (F6 da tastiera) = luce della stanza: accesa, bassa, bassissima, spenta (resta solo il tavolo).
## Nei menu si punta con la mano destra e si sceglie col grilletto. Pad e tastiera funzionano sempre.
## Prova senza visore: --vrprova (stanza vista da una camera normale, scatti in user://vr_*.png)

const STANZA := "res://scenes/vr/stanza.tscn"
const SCALA_BASE := 30.0      # unita' del mondo per metro: Kilgore e' una miniatura di circa 6 cm
const SCALA_VICINA := 18.0
const SCALA_LONTANA := 42.0
const GIOCO_LIBERO := 0.12      # metri: l'eroe si muove di tanto prima che il mondo scorra sul tavolo
const LONTANO := Vector3(0.0, -4000.0, 0.0)      # la stanza quando non c'e' il mondo sul tavolo: fuori dalle altre camere
## gli shader del mondo che si tagliano sul bordo della vasca
const TAGLIATI := ["w3d", "w3d_ground", "w3d_outline", "w3d_glow", "w3d_stain", "w3d_smoke", "disegno", "disegno_linea", "fumo_forgia",
	"lava_forgia", "gobbo_forgia", "fumo_banco", "miasma", "acqua_viva", "acqua_solida", "zona_rossa", "gargoyle_pietra", "gargoyle_pietra_cel"]
const TAGLIO := """
global uniform vec4 w3d_tavolo;
bool fuori_tavolo(vec3 v_mondo) {
	return w3d_tavolo.z > 0.0 && (abs(v_mondo.x - w3d_tavolo.x) > w3d_tavolo.z || abs(v_mondo.z - w3d_tavolo.y) > w3d_tavolo.w);
}
void fragment() {
	if (fuori_tavolo((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)) {
		discard;
	}
"""
enum { TITOLO, MENU, GIOCO, CINEMA }

var w                        # il W3D di gioco, quando esiste
var gm
var xr_vp: SubViewport
var mondo: World3D
var origine: Node3D          # XROrigin3D col visore, un nodo qualsiasi nella prova
var testa: Camera3D
var mano_sx: XRController3D
var mano_dx: XRController3D
var stanza: Node3D
var cartellone: Node3D
var cornice: Node3D
var schermo: MeshInstance3D
var mat_ui: ShaderMaterial
var terra: MeshInstance3D
var lastra: MeshInstance3D   # il fondo di pietra sotto i sotterranei (non hanno terreno attorno)
var velo: MeshInstance3D
var segnali: Node3D          # frecce, mirini, numeri: vr_segnali.gd
var raggio: MeshInstance3D
var tagliati: Array = []     # gli shader adattati (tenuti, o verrebbero ricaricati dal file)
var attivo := false
var finto := false           # --vrprova: senza visore

var modo := TITOLO
var buio := 0.0              # 1 = stanza spenta, si vede solo il tavolo (impostazione "vr_luce")
var modo_t := 0.0
var cambio := 0.0            # quanto manca al nero fra una vista e l'altra
var fuoco := Vector2.ZERO    # il punto del mondo al centro del tavolo
var quota := 0.0
var apertura := 0.0         # 0 = coperchio chiuso (il mondo si sta costruendo), 1 = il mondo riempie la vasca
var attesa := 0.0
var scala := SCALA_BASE
var occhi := Vector3.ZERO    # dove sta il giocatore rispetto alla stanza (metri) e come e' girato
var giro := 0.0
var presa := {}
var da_ricentrare := true    # appena il visore e' tracciato, si va davanti al tavolo
var tracciato_t := 0.0
var assi := {}
var tasti := {}


static func _trova() -> Node:
	return (Engine.get_main_loop() as SceneTree).get_first_node_in_group("vr_modo")


## chiamato da W3D quando costruisce il suo viewport, prima di aggiungerlo all'albero
static func prepara(vp: SubViewport) -> void:
	var v = _trova()
	if v != null and v.attivo:
		vp.own_world_3d = false
		vp.world_3d = v.mondo
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


## chiamato da W3D a fine costruzione
static func aggancia(skin) -> void:
	var v = _trova()
	if v != null and v.attivo:
		v.w = skin
		for n in skin.vp.find_children("*", "GeometryInstance3D", true, false):
			v._da_vedere.append(n)


func _ready() -> void:
	add_to_group("vr_modo")
	process_priority = 100      # dopo il gioco: legge le posizioni gia' aggiornate
	gm = get_parent()
	finto = OS.get_cmdline_user_args().has("--vrprova")
	if not finto:
		var xr := XRServer.find_interface("OpenXR")
		if xr == null:
			print("VR: interfaccia OpenXR assente (avvia con --xr-mode on)")
			return
		if not xr.is_initialized() and not xr.initialize():
			_non_disponibile()
			return
		# il visore indossato dopo l'avvio, o ricentrato dal suo menu: si rifa' il posto davanti al tavolo
		xr.connect("session_focussed", ricentra_presto, CONNECT_ONE_SHOT)
		xr.connect("pose_recentered", ricentra_presto)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)   # il ritmo lo da' il visore
		Engine.max_fps = 0
	W3D.add_globals()
	if not ProjectSettings.has_setting("shader_globals/vr_buio"):
		RenderingServer.global_shader_parameter_add("vr_buio", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0)
	if not ProjectSettings.has_setting("shader_globals/vr_stanza"):
		RenderingServer.global_shader_parameter_add("vr_stanza", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(0, 0, 0, 1))
	RenderingServer.global_shader_parameter_add("w3d_tavolo", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO)
	RenderingServer.global_shader_parameter_add("w3d_tavolo_alto", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0)
	_adatta_shader()
	_costruisci()
	get_tree().node_added.connect(_nodo_entrato)
	get_tree().root.transparent_bg = true      # dove l'interfaccia non disegna, il cartellone lascia vedere la stanza
	attivo = true
	print("VR: attivo, tavolo in scala 1:", scala)
	if finto:
		load("res://scripts/vr_prova.gd").run.call_deferred(self)


## aggiunge il taglio sul bordo del tavolo agli shader del mondo: solo nella memoria di questo avvio
func _adatta_shader() -> void:
	for nome: String in TAGLIATI:
		var sh := load("res://shaders/%s.gdshader" % nome) as Shader
		if sh == null:
			continue
		if not sh.code.contains("void fragment() {"):
			push_warning("VR: %s non si taglia sul tavolo" % nome)
			continue
		sh.code = sh.code.replace("void fragment() {", TAGLIO)
		tagliati.append(sh)


func _costruisci() -> void:
	xr_vp = SubViewport.new()
	xr_vp.own_world_3d = true
	xr_vp.use_xr = not finto
	xr_vp.size = Vector2i(1440, 1080) if finto else Vector2i(1920, 1080)
	xr_vp.msaa_3d = Viewport.MSAA_4X
	xr_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(xr_vp)
	mondo = xr_vp.find_world_3d()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.008, 0.015)
	mondo.environment = env          # il mondo di gioco, quando arriva, mette il suo
	stanza = (load(STANZA) as PackedScene).instantiate()
	xr_vp.add_child(stanza)
	cartellone = stanza.get_node("Cartellone")
	cornice = cartellone.get_node("Cornice")
	schermo = cartellone.get_node("Schermo")
	if finto:
		origine = Node3D.new()
		testa = Camera3D.new()
		testa.fov = 78.0
	else:
		origine = XROrigin3D.new()
		testa = XRCamera3D.new()
	xr_vp.add_child(origine)
	testa.near = 1.5
	testa.far = 600.0
	origine.add_child(testa)
	testa.current = true
	mano_sx = _mano("left_hand")
	mano_dx = _mano("right_hand")
	raggio = _semplice(BoxMesh.new(), Color(1.0, 0.75, 0.4, 0.55))
	(raggio.mesh as BoxMesh).size = Vector3(0.003, 0.003, 1.0)
	mano_dx.add_child(raggio)
	segnali = load("res://scripts/vr_segnali.gd").new(self)
	xr_vp.add_child(segnali)
	# il nero davanti agli occhi: dissolvenze del gioco e passaggi fra una vista e l'altra
	velo = _semplice(QuadMesh.new(), Color.BLACK)
	(velo.mesh as QuadMesh).size = Vector2(60, 60)
	var mv := velo.material_override as StandardMaterial3D
	mv.no_depth_test = true
	mv.render_priority = 127
	velo.position.z = -3.0
	testa.add_child(velo)
	_schermo_mat()
	_terra_mesh()


func _mano(quale: String) -> XRController3D:
	var m := XRController3D.new()
	m.tracker = quale
	m.pose = "aim"
	m.show_when_tracked = true
	origine.add_child(m)
	var g := _semplice(BoxMesh.new(), Color(0.30, 0.22, 0.18, 1.0))
	(g.mesh as BoxMesh).size = Vector3(0.035, 0.035, 0.11)
	g.position.z = 0.055
	m.add_child(g)
	return m


func _semplice(mesh: Mesh, col: Color) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.disable_fog = true
	if col.a < 1.0 or mesh is QuadMesh:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## l'interfaccia 2D (titolo, menu, HUD, dialoghi, mappa) si disegna nella finestra: qui diventa lo schermo del cartellone
func _schermo_mat() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D ui : filter_linear, repeat_disable;
uniform float ombra = 0.0;      // in gioco, senza cornice: un alone scuro dietro le scritte, cosi' si leggono sulla stanza
void fragment() {
	vec4 t = texture(ui, UV);
	vec3 c = t.rgb / max(t.a, 0.004);      // la finestra trasparente tiene i colori gia' moltiplicati per l'opacita'
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ALPHA = clamp(t.a, 0.0, 1.0);
	if (ombra > 0.0) {
		float s = 0.0;
		for (int i = 0; i < 12; i++) {
			float an = float(i) * 0.5236;
			s += texture(ui, UV + vec2(cos(an), sin(an) * 1.78) * (i % 2 == 0 ? 0.0035 : 0.007)).a;
		}
		s = clamp(s / 12.0 * 1.8, 0.0, 1.0) * ombra;
		float a = ALPHA + s * (1.0 - ALPHA);
		ALBEDO *= ALPHA / max(a, 0.001);
		ALPHA = a;
	}
}
"""
	mat_ui = ShaderMaterial.new()
	mat_ui.shader = sh
	mat_ui.render_priority = 20
	mat_ui.set_shader_parameter("ui", get_tree().root.get_texture())
	schermo.material_override = mat_ui


## la fetta di terra lungo il bordo della vasca: VERTEX.xz da -1 a 1, VERTEX.y 1 = superficie, 0 = fondo
func _terra_mesh() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var giro_p: Array = []
	for lato in 4:
		for i in 64:
			var t := -1.0 + 2.0 * i / 64.0
			giro_p.append([Vector2(t, 1), Vector2(1, -t), Vector2(-t, -1), Vector2(-1, t)][lato])
	for i in giro_p.size():
		var a: Vector2 = giro_p[i]
		var b: Vector2 = giro_p[(i + 1) % giro_p.size()]
		for v in [Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, 1, b.y), Vector3(a.x, 0, a.y), Vector3(b.x, 1, b.y), Vector3(a.x, 1, a.y)]:
			st.add_vertex(v)
	terra = MeshInstance3D.new()
	terra.name = "Terra"
	terra.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/vr_terra.gdshader")
	terra.material_override = m
	terra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terra.custom_aabb = AABB(Vector3(-1e5, -1e5, -1e5), Vector3(2e5, 2e5, 2e5))      # i vertici li mette lo shader
	terra.visible = false
	xr_vp.add_child(terra)
	lastra = _semplice(PlaneMesh.new(), Color(0.10, 0.085, 0.085))
	(lastra.mesh as PlaneMesh).size = Vector2(2, 2)
	lastra.visible = false
	xr_vp.add_child(lastra)


# ------------------------------------------------------------------ ogni fotogramma
func _process(dt: float) -> void:
	if not attivo:
		return
	var gioco: bool = w != null and is_instance_valid(w)
	var vuole := _quale_modo(gioco)
	if vuole != modo:
		modo_t += dt
		# titolo e cutscene stanno in una vista diversa: si passa dal nero, mai uno scatto davanti agli occhi
		var salto := (vuole in [TITOLO, CINEMA]) != (modo in [TITOLO, CINEMA])
		if not salto or modo_t > 0.18:
			modo = vuole
			modo_t = 0.0
			cambio = 0.35 if salto else 0.0
	else:
		modo_t = 0.0
		cambio = maxf(cambio - dt, 0.0)
	_comandi(dt)
	_ricentra_se_serve(dt)
	# prima di giocare la stanza e' sempre accesa; in partita (pause e cutscene comprese) vale l'impostazione.
	# Dal titolo, col cursore sulla voce della luce, si vede in anteprima il livello scelto
	var menu: bool = str(gm.state) == "options" and str(gm.OPTIONS[gm.opt_sel]["k"]) == "vr_luce"
	var prima: bool = modo == TITOLO
	var meta: float = 0.0 if prima and not menu else [0.0, 0.65, 0.88, 1.0][clampi(int(gm.settings.get("vr_luce", 1)), 0, 3)]
	buio = move_toward(buio, meta, dt / 0.8)
	RenderingServer.global_shader_parameter_set("vr_buio", buio)
	_tavolo(dt, gioco)
	_cartello(dt)
	_finestra(gioco)
	if gioco:
		_effetti()
		segnali.aggiorna()


## che cosa si guarda adesso
func _quale_modo(gioco: bool) -> int:
	var s := str(gm.state)
	if not gioco or not bool(w.active) or s == "title" or bool(gm.in_title_menu):      # prima di giocare: tavolo chiuso, stanza accesa
		return TITOLO
	if s in ["play", "dialog", "fade", "cine", "dying"] and not bool(gm.inv_open):
		if _camera_propria():
			return CINEMA
		return MENU if s == "dying" else GIOCO      # il GAME OVER scurisce tutto lo schermo: vuole la cornice
	return MENU


## la scena in corso ha la sua inquadratura (cutscene, prima persona, scorrimento, volo, scontri visti da terra)
func _camera_propria() -> bool:
	if gm.side_road != null or gm.side_scroll_active or gm.ufo != null or bool(w.fpv):
		return true
	var c: Camera3D = w.vp.get_camera_3d()
	if c == null:
		return false
	return c != w.cam or c.global_basis.z.y < 0.6      # non guarda piu' dall'alto


func _tavolo(dt: float, gioco: bool) -> void:
	var sul_tavolo := gioco and modo in [GIOCO, MENU]
	var mezza: Vector2 = (stanza.mezza_vasca - Vector2(0.006, 0.006)) * scala      # un filo dentro la cornice
	if gioco:
		w.vr_tavolo = sul_tavolo
		w.vr_raggio = minf(mezza.length() + GIOCO_LIBERO * scala, 50.0)
	var base := LONTANO
	if sul_tavolo:
		var c: Vector2 = w.pos + w.cam_off
		var q: float = w.elev_at(w.pos.x, w.pos.y) if w.world_on else 0.0
		if fuoco.distance_to(c) > mezza.x:      # portali, viaggi, inizio partita
			fuoco = c
			quota = q
			apertura = 0.0
			attesa = 0.0
		# il mondo scorre solo quando l'eroe si allontana dal centro del tavolo
		var via := c - fuoco
		var libero := GIOCO_LIBERO * scala
		if via.length() > libero:
			fuoco += via.normalized() * (via.length() - libero)
		quota = lerpf(quota, q, 1.0 - exp(-dt * 1.6))
		base = Vector3(fuoco.x, quota - stanza.alto_tavolo * scala, fuoco.y)
		if apertura <= 0.0:      # nuovo posto: il coperchio resta chiuso finche' il mondo sotto non c'e' tutto
			attesa += dt
			w.job_boost = true      # a coperchio chiuso si costruisce piu' in fretta
			if attesa > 0.3 and (_costruito(mezza) or attesa > 12.0):
				w.job_boost = false
				apertura = 0.001
		else:
			apertura = minf(apertura + dt / 0.9, 1.0)
		mezza *= maxf(smoothstep(0.0, 1.0, apertura), 0.0001)      # si allarga dal centro fino ai bordi
		RenderingServer.global_shader_parameter_set("w3d_tavolo", Vector4(fuoco.x, fuoco.y, mezza.x, mezza.y))
		var m := terra.material_override as ShaderMaterial
		m.set_shader_parameter("zona", Vector4(fuoco.x, fuoco.y, mezza.x, mezza.y))
		m.set_shader_parameter("fondo", quota - 0.46 * scala)
		lastra.position = Vector3(fuoco.x, -0.12, fuoco.y)
		lastra.scale = Vector3(mezza.x, 1.0, mezza.y)
		RenderingServer.global_shader_parameter_set("w3d_tavolo_alto", quota + 0.62 * scala)
		w.env.fog_density *= 0.3      # qui si guarda da vicino: la foschia pensata per la camera alta ingrigiva tutto
		w.sun.directional_shadow_max_distance = 100.0
	else:
		RenderingServer.global_shader_parameter_set("w3d_tavolo", Vector4.ZERO)
		if modo == TITOLO:
			fuoco = Vector2(-1e6, -1e6)      # la prossima partita riapre il coperchio
	terra.visible = sul_tavolo and apertura > 0.0
	lastra.visible = terra.visible and not w.world_on
	stanza.get_node("Tavolo/Coperchio").visible = not terra.visible
	stanza.position = base
	stanza.scale = Vector3.ONE * scala
	RenderingServer.global_shader_parameter_set("vr_stanza", Vector4(base.x, base.y, base.z, scala))
	origine.position = base + occhi * scala
	origine.rotation.y = giro
	for m2: XRController3D in [mano_sx, mano_dx]:
		for c2: Node3D in m2.get_children():
			c2.scale = Vector3.ONE * scala
			if c2 != raggio:
				c2.position.z = 0.055 * scala
	if origine is XROrigin3D:
		(origine as XROrigin3D).world_scale = scala
	else:
		var p: Marker3D = stanza.get_node("Posti/Testa")
		testa.position = p.position * scala


# ------------------------------------------------------------------ cio' che non usa gli shader del mondo
var _da_vedere: Array = []      # nodi appena entrati nel mondo di gioco
var _copie := {}                # materiale vero -> [materiale vero, copia che si taglia]
var _pezzi: Array = []          # non si possono tagliare: si nascondono interi quando il loro centro esce dal tavolo
var _mescole := {}


func _nodo_entrato(n: Node) -> void:
	if n is GeometryInstance3D and gioco_pronto() and w.vp.is_ancestor_of(n):
		_da_vedere.append(n)


func gioco_pronto() -> bool:
	return w != null and is_instance_valid(w) and w.get("vp") != null


func _effetti() -> void:
	for n in _da_vedere:
		if is_instance_valid(n):
			_adatta_nodo(n)
	_da_vedere.clear()
	for k in _copie.keys():
		var vero: BaseMaterial3D = _copie[k][0]
		var copia: ShaderMaterial = _copie[k][1]
		if vero.get_reference_count() <= 1:      # non lo usa piu' nessuno
			_copie.erase(k)
			continue
		copia.set_shader_parameter("tinta", vero.albedo_color)
		copia.set_shader_parameter("uv_sposta", vero.uv1_offset)
	var i := _pezzi.size() - 1
	var mezza: Vector2 = stanza.mezza_vasca * scala * apertura
	var sul_tavolo: bool = w.vr_tavolo
	while i >= 0:
		var n = _pezzi[i][0]
		if not is_instance_valid(n):
			_pezzi.remove_at(i)
		elif n.is_inside_tree():
			var p: Vector3 = n.global_position
			n.layers = 0 if sul_tavolo and (absf(p.x - fuoco.x) > mezza.x or absf(p.z - fuoco.y) > mezza.y) else int(_pezzi[i][1])
		i -= 1


func _adatta_nodo(n: GeometryInstance3D) -> void:
	if n.material_override != null:
		if not (n.material_override is ShaderMaterial and tagliati.has((n.material_override as ShaderMaterial).shader)):
			_pezzi.append([n, n.layers])
		return
	var mesh: Mesh = n.get("mesh") if n is MeshInstance3D or n is CPUParticles3D else null
	if mesh == null or mesh.get_surface_count() == 0:
		return
	var m: Material = (n as MeshInstance3D).get_active_material(0) if n is MeshInstance3D else mesh.surface_get_material(0)
	if m is ShaderMaterial and tagliati.has((m as ShaderMaterial).shader):
		return
	var b := m as BaseMaterial3D
	if b != null and mesh.get_surface_count() == 1 and b.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		n.material_override = _copia(b)
	else:
		_pezzi.append([n, n.layers])


func _copia(b: BaseMaterial3D) -> ShaderMaterial:
	var id := b.get_instance_id()
	if _copie.has(id):
		return _copie[id][1]
	var mescola := "blend_add" if b.blend_mode == BaseMaterial3D.BLEND_MODE_ADD else "blend_mix"
	mescola += ", fog_disabled" if b.disable_fog else ""
	mescola += ", depth_test_disabled" if b.no_depth_test else ""
	if not _mescole.has(mescola):
		var sh := Shader.new()
		sh.code = (load("res://shaders/vr_effetto.gdshader") as Shader).code.replace("unshaded, MESCOLA,", "unshaded, %s," % mescola)
		_mescole[mescola] = sh
	var c := ShaderMaterial.new()
	c.shader = _mescole[mescola]
	c.render_priority = b.render_priority
	c.set_shader_parameter("tinta", b.albedo_color)
	if b.albedo_texture != null:
		c.set_shader_parameter("tex", b.albedo_texture)
	c.set_shader_parameter("usa_vertici", b.vertex_color_use_as_albedo)
	c.set_shader_parameter("vertici_srgb", b.vertex_color_is_srgb)
	c.set_shader_parameter("gira", int(b.billboard_mode))
	c.set_shader_parameter("tieni_scala", b.billboard_keep_scale)
	c.set_shader_parameter("uv_scala", b.uv1_scale)
	c.set_shader_parameter("uv_sposta", b.uv1_offset)
	_copie[id] = [b, c]
	return c


## tutti i blocchi del mondo che cadono nella vasca sono pronti?
func _costruito(mezza: Vector2) -> bool:
	if not w.world_on:
		return true
	var a := Vector2i(((fuoco - w.world_off - mezza) / W3D.CHS).floor())
	var b := Vector2i(((fuoco - w.world_off + mezza) / W3D.CHS).floor())
	for z in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			if not w.chunks.has(Vector2i(x, z)):
				return false
	return true


func _cartello(dt: float) -> void:
	var posto: Marker3D = stanza.get_node("Posti/" + ["Titolo", "Menu", "Gioco", "Cinema"][modo])
	var k := 1.0 if cambio > 0.0 else 1.0 - exp(-dt * 9.0)
	cartellone.transform = cartellone.transform.interpolate_with(posto.transform, k)
	cornice.visible = modo != GIOCO
	mat_ui.set_shader_parameter("ombra", 0.8 if modo == GIOCO else 0.0)
	var f: ColorRect = gm.fade
	var nero := 0.0
	if f != null:
		f.visible = modo != GIOCO      # sul tavolo la dissolvenza e' il nero davanti agli occhi, non un rettangolo nero
		if modo == GIOCO:
			nero = f.color.a
	if cambio > 0.0:
		nero = maxf(nero, minf(cambio / 0.25, 1.0))
	velo.visible = nero > 0.01
	(velo.material_override as StandardMaterial3D).albedo_color = Color(0, 0, 0, nero)


## la finestra del PC: cosa c'e' sotto l'interfaccia
func _finestra(gioco: bool) -> void:
	var cinema := modo == CINEMA
	var vignetta := gm.hud.get_parent().get_child(0) as CanvasItem if gm.hud != null else null
	if vignetta != null and vignetta != gm.hud:
		vignetta.visible = cinema or modo == TITOLO
	if not gioco:
		return
	# in CINEMA il gioco disegna come sempre, nella finestra; sul tavolo il mondo e' gia' nel visore
	w.post_rect.visible = cinema
	w.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if cinema else SubViewport.UPDATE_DISABLED
	if w.get("sharp_layer") != null:
		w.sharp_layer.visible = cinema
	if w.tilt_rect != null and not cinema:
		w.tilt_rect.visible = false
	if w.get("pop_layer") != null:
		w.pop_layer.visible = cinema


# ------------------------------------------------------------------ mani
func ricentra_presto() -> void:
	da_ricentrare = true
	tracciato_t = 0.0


## aspetta che il visore sia tracciato da un momento (nei primi fotogrammi la posizione non c'e' o salta)
func _ricentra_se_serve(dt: float) -> void:
	if finto or not da_ricentrare:
		return
	var t := XRServer.get_tracker("head") as XRPositionalTracker
	var posa: XRPose = t.get_pose("default") if t != null else null
	if posa == null or not posa.has_tracking_data:
		tracciato_t = 0.0
		return
	tracciato_t += dt
	if tracciato_t >= 0.5:
		ricentra(testa.position / scala, testa.basis)


## porta la testa in Posti/Testa, rivolta al tavolo. Posizione (metri) e orientamento della testa nell'area di gioco vera
func ricentra(p: Vector3, b: Basis) -> void:
	da_ricentrare = false
	presa = {}
	giro = -atan2(b.z.x, b.z.z)      # solo la direzione in orizzontale: il tavolo resta in piano
	var meta: Vector3 = (stanza.get_node("Posti/Testa") as Marker3D).position
	occhi = meta - Basis(Vector3.UP, giro) * p


func _comandi(_dt: float) -> void:
	raggio.visible = false
	if finto or not mano_dx.get_has_tracking_data():
		return
	var sx := mano_sx.get_float("grip") > 0.6
	var dx := mano_dx.get_float("grip") > 0.6
	afferra(mano_sx.position / scala, mano_dx.position / scala, sx, dx)
	var in_menu := modo in [TITOLO, MENU] or str(gm.state) == "dialog"
	if in_menu:
		_punta()
	else:
		_tasto("clic", false, func(_g: bool) -> void: pass)
	# il giocatore ha girato attorno al tavolo: "avanti" resta quello che ha davanti
	var l := mano_sx.get_vector2("primary").rotated(0.0 if in_menu else -giro)
	var r := mano_dx.get_vector2("primary").rotated(0.0 if in_menu else -giro)
	_asse(JOY_AXIS_LEFT_X, l.x)
	_asse(JOY_AXIS_LEFT_Y, -l.y)
	_asse(JOY_AXIS_RIGHT_X, r.x)
	_asse(JOY_AXIS_RIGHT_Y, -r.y)
	# col grip sinistro tenuto i tasti fanno la seconda cosa
	var due := sx and not dx
	var gr := mano_dx.get_float("trigger") if not in_menu else 0.0
	var gl := mano_sx.get_float("trigger") if not in_menu else 0.0
	_pad(JOY_BUTTON_RIGHT_SHOULDER, gr > 0.5 and not due)      # attacco
	_asse(JOY_AXIS_TRIGGER_RIGHT, gr if due else 0.0)      # colpo pesante
	_pad(JOY_BUTTON_LEFT_SHOULDER, gl > 0.5 and not due)      # prima magia
	_asse(JOY_AXIS_TRIGGER_LEFT, gl if due else 0.0)      # parata
	var a := mano_dx.is_button_pressed("ax_button")
	var b := mano_dx.is_button_pressed("by_button")
	var x := mano_sx.is_button_pressed("ax_button")
	var y := mano_sx.is_button_pressed("by_button")
	_pad(JOY_BUTTON_A, a and not due)
	_pad(JOY_BUTTON_B, b and not due)
	_pad(JOY_BUTTON_X, x and not due)
	_pad(JOY_BUTTON_Y, y and not due)
	_pad(JOY_BUTTON_BACK, a and due)      # cambia arma, tenuto: borsa
	_pad(JOY_BUTTON_DPAD_DOWN, b and due)      # terza magia
	_pad(JOY_BUTTON_DPAD_RIGHT, x and due)      # usa l'oggetto
	_pad(JOY_BUTTON_DPAD_UP, y and due)      # seconda magia
	_pad(JOY_BUTTON_RIGHT_STICK, mano_dx.is_button_pressed("primary_click") and not due)
	var centra_giu := due and mano_dx.is_button_pressed("primary_click")
	if centra_giu and not _centra_prima:
		ricentra(testa.position / scala, testa.basis)
	_centra_prima = centra_giu
	_pad(JOY_BUTTON_LEFT_STICK, mano_sx.is_button_pressed("primary_click") and not due)
	var luce_giu := due and mano_sx.is_button_pressed("primary_click")
	if luce_giu and not _luce_prima:
		cambia_luce()
	_luce_prima = luce_giu
	_pad(JOY_BUTTON_START, mano_sx.is_button_pressed("menu_button"))


var _luce_prima := false
var _centra_prima := false


func cambia_luce() -> void:
	gm.settings["vr_luce"] = (int(gm.settings.get("vr_luce", 1)) + 1) % 4
	gm.save_settings()
	gm.snd("page")


func _unhandled_key_input(ev: InputEvent) -> void:
	if not attivo or not (ev is InputEventKey and ev.pressed and not ev.echo):
		return
	if ev.keycode == KEY_F6:
		cambia_luce()
	elif ev.keycode == KEY_HOME:
		ricentra_presto()


## il tavolo si afferra: con la destra ci si sposta, con le due mani si gira e si ingrandisce. Posizioni in metri.
func afferra(ps: Vector3, pd: Vector3, sx: bool, dx: bool) -> void:
	var come := "due" if sx and dx else ("una" if dx else "")
	if come == "":
		presa = {}
		return
	var b := Basis(Vector3.UP, giro)
	var m := (ps + pd) * 0.5 if come == "due" else pd
	if str(presa.get("come", "")) != come:
		presa = {"come": come, "punto": occhi + b * m}
		if come == "due":
			var v0 := b * (pd - ps)
			presa["ang"] = atan2(v0.x, v0.z)
			presa["dist"] = maxf(Vector2(v0.x, v0.z).length(), 0.08)
			presa["scala"] = scala
		return
	if come == "due":
		var v := pd - ps
		giro = wrapf(float(presa["ang"]) - atan2(v.x, v.z), -PI, PI)
		b = Basis(Vector3.UP, giro)
		scala = clampf(float(presa["scala"]) * float(presa["dist"]) / maxf(Vector2(v.x, v.z).length(), 0.08), SCALA_VICINA, SCALA_LONTANA)
	occhi = (presa["punto"] as Vector3) - b * m
	# larghi: dopo la ricentratura 'occhi' compensa anche dove si sta nella stanza vera (e l'altezza, da seduti)
	occhi = Vector3(clampf(occhi.x, -4.0, 4.0), clampf(occhi.y, -1.5, 2.0), clampf(occhi.z, -4.0, 4.0))


## la mano destra come un mouse sul cartellone
func _punta() -> void:
	var t := schermo.global_transform
	var inv := t.affine_inverse()
	var da := inv * mano_dx.global_position
	var verso := inv.basis * (-mano_dx.global_basis.z)
	if absf(verso.z) < 0.0001:
		return
	var k := -da.z / verso.z
	var q := da + verso * k
	var mis := (schermo.mesh as QuadMesh).size
	if k <= 0.0 or absf(q.x) > mis.x * 0.5 or absf(q.y) > mis.y * 0.5:
		return
	var lungo := mano_dx.global_position.distance_to(t * q)
	raggio.visible = true
	raggio.scale = Vector3(scala, scala, lungo)
	raggio.position.z = -lungo * 0.5
	var at := punto_schermo(q, mis)
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	get_tree().root.push_input(mv, true)
	_tasto("clic", mano_dx.get_float("trigger") > 0.6, func(giu: bool) -> void:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = giu
		e.position = at
		e.global_position = at
		get_tree().root.push_input(e, true))


func punto_schermo(q: Vector3, mis: Vector2) -> Vector2:
	return Vector2(q.x / mis.x + 0.5, 0.5 - q.y / mis.y) * get_tree().root.get_visible_rect().size


func _tasto(nome: String, giu: bool, fai: Callable) -> void:
	if bool(tasti.get(nome, false)) != giu:
		tasti[nome] = giu
		fai.call(giu)


func _pad(b: JoyButton, giu: bool) -> void:
	_tasto("pad%d" % b, giu, func(g: bool) -> void:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = g
		e.pressure = 1.0 if g else 0.0
		Input.parse_input_event(e))


func _asse(a: JoyAxis, v: float) -> void:
	if absf(v) < 0.12:
		v = 0.0
	if absf(float(assi.get(a, 0.0)) - v) < 0.01 and not (v == 0.0 and float(assi.get(a, 0.0)) != 0.0):
		return
	assi[a] = v
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)


## niente visore o runtime: si torna al gioco normale e la voce nelle impostazioni si spegne da sola
func _non_disponibile() -> void:
	print("VR: nessun visore o runtime OpenXR attivo (Meta Link / SteamVR)")
	if gm != null and gm.get("settings") != null:
		gm.settings["vr"] = false
		gm.OPTIONS = gm.VOCI_OPZIONI.filter(func(o: Dictionary) -> bool: return o["k"] != "vr_luce")
		gm.save_settings()
		gm.say("VR NON DISPONIBILE: ACCENDI IL VISORE E COLLEGALO AL PC")
