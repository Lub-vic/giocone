class_name W3D
extends Node
static var gp_added := false
## Prova del motore 3D "top-down verticale, tutto poligoni": il villaggio nasce a blocchi attorno a chi cammina,
## i bordi della bolla sprofondano nel buio, il mondo si piega come un pianetino.
## Il mondo e' fatto di campi di densita' (erba, sassi, cespugli, alberi) e di lotti allineati alle strade:
## niente e' messo a caso, tutto segue le stesse regole della natura e del villaggio.
## Comandi: WASD muovi Â· F2/F3 curvatura Â· F4/F5 bolla Â· F6 filtro Â· F7 nuovo villaggio Â· F8 pixel Â· C personaggi Â· Esc esci.

const CHS := 24                 # lato di un blocco (unita' = 16 px del vecchio gioco)
const GS := 0.4                 # lato di una cella del terreno
const LC := 8.0                 # lato di un lotto (3x3 lotti per blocco)
const CAM_H := 48.0
const RES := [Vector2i(640, 360), Vector2i(960, 540), Vector2i(480, 270), Vector2i(320, 180)]
const SPEED := 9.6              # il gioco 2D va a 82 px/s = 5,1 unita/s; nel 3D sembrava al rallentatore (x1,4), e con la camera piu' lontana (x1,2) si compensa
const NPC_KINDS := ["goblin", "skeleton", "ghoul", "kobold", "orc", "wolf", "goblin_archer", "skel_archer"]
const WOOD := Color(0.17, 0.115, 0.085)
const STONE := Color(0.24, 0.235, 0.25)

var seed_v := 1337
var mega_cols: Dictionary = {}  # collisioni delle grandi strutture, per posizione
var megas: Array = []           # grandi strutture pianificate: [tipo, posizione, rotazione] (le costruisce il blocco che contiene il centro)
var clear_pts: Array = []        # Vector3(x, z, raggio): zone da tenere libere (falo', portali, oggetti di gioco)
var no_base_fires := false
var plain_size := Vector2.ZERO  # e l'ingombro a cui verra' ridotta (W3DLandmarks._scaled)
var plain_house := false        # casa senza recinto e cataste (le case dei luoghi della mappa)
var field_n := 0
var pier_n := 0
var first_pier := Vector2(-9999, -9999)
var first_field := Vector2(-9999, -9999)
var edge_fn := Callable()        # (Vector2 punto) -> true se e' fuori dalla mappa di gioco (vuoto)
var house_doors: Dictionary = {}     # chiave arrotondata -> Vector3(x, z, yaw della facciata)
var house_roofs: Dictionary = {}     # stessa chiave -> misure del tetto (servono alle insegne degli anni Ottanta)
var bio_cache: Dictionary = {}
var stream_margin := 30.0
var stream_drop := 56.0
var step_us: Dictionary = {}
var step_n: Dictionary = {}
var grid_road_fn := Callable()    # se valido: le strade vengono dalla mappa di gioco (p -> {d, nearest, tan, w})
var no_base_houses := false
var bio_fn := Callable()          # (Vector2 punto) -> indice di bioma (0 = villaggio)
var vp: SubViewport
static var aa_livello := 0       # antialias scelto nelle opzioni: 0 spento (bordi netti), 1 = 2x, 2 = 4x, 3 = 8x
var sheet := false
var extra_mats: Array = []
var shadow_disc := false
var env: Environment
var cam: Camera3D
var sun: DirectionalLight3D
var mat: ShaderMaterial
var mat_chr: ShaderMaterial
var mat_prop: ShaderMaterial
var mat_ground: ShaderMaterial     # suolo disegnato per pixel (solo nel gioco: lo crea la pelle)
var patterns := false
var post_rect: TextureRect
var tilt_rect: ColorRect          # tilt-shift (menu debug): sfocatura a fasce sopra il mondo, sotto l'interfaccia
var post_mat: ShaderMaterial
var hud: Label
var hero: Node3D
var hero_body: Node3D
var pos := Vector2.ZERO
var facing := Vector2(0, -1)
var bob_t := 0.0
var curve := 0.014
var fade_a := 54.0
var chunks: Dictionary = {}     # Vector2i -> {node, cols, lamps}
var jobs: Array = []
var job_keys: Dictionary = {}
var plans: Dictionary = {}
var zones: Dictionary = {}
var segs_a := PackedVector2Array()
var segs_b := PackedVector2Array()
var segs_w := PackedFloat32Array()
var n_soil := FastNoiseLite.new()
var n_veg := FastNoiseLite.new()
var n_veg2 := FastNoiseLite.new()
var n_shrub := FastNoiseLite.new()
var n_rock := FastNoiseLite.new()
var n_tree := FastNoiseLite.new()
var n_stain := FastNoiseLite.new()
var n_h := FastNoiseLite.new()
var lamp_t := 0.0
var shots: Array = []
var shot_i := 0
var shot_wait := 0
var nofx := false
var no_shadow := false
var gen_ms := 0.0
var res_i := 0
var npcs: Array = []
var char_style := 0
var vox_cache: Dictionary = {}
const TD_VOX := 0.0625 * 0.95
const TD_STEP := 2          # cubetti piu' grossi = personaggi meno definiti
var hero_kind := "necro"
var omni_pos: Array = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var omni_en: Array = [0.0, 0.0, 0.0]
var omnis: Array = []              # luci vere con ombre: le 3 piu' vicine tra torce, finestre e lanterna dell'eroe
var disc_mesh: ArrayMesh
var demo := true                 # demo giocabile: combattimento, nemici, boss, falo'
var combat: W3DCombat
var shake := 0.0
var bonfires: Array = []
var boss_pos := Vector2.ZERO
var lineup := false
var cam_h := CAM_H
# UFO Camera System
var ufo_cam_active := false          # true quando fase UFO attiva
var ufo_cam_target_rot_x := -90.0    # rotazione X target (gradi)
var ufo_cam_target_h := 48.0         # altezza target
var ufo_cam_target_fov := 38.6       # FOV target
var ufo_cam_transition_speed := 3.0  # velocitÃ  transizione (lerp factor)


## parametri globali degli shader: giocatore, quote del terreno (texture + scala), curvatura
static func add_globals() -> void:
	if gp_added:
		return
	if not ProjectSettings.has_setting("shader_globals/w3d_player"):    # dichiarato nel progetto (serve ai personaggi disegnati)
		RenderingServer.global_shader_parameter_add("w3d_player", RenderingServer.GLOBAL_VAR_TYPE_VEC3, Vector3.ZERO)
	var img := Image.create(1, 1, false, Image.FORMAT_RH)
	var vals := {
		"w3d_elev": [RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D, ImageTexture.create_from_image(img)],
		"w3d_elev_info": [RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(0, 0, 0, 0)],
		"w3d_curve": [RenderingServer.GLOBAL_VAR_TYPE_VEC3, Vector3(0.014, 27.0, 45.0)],
		"w3d_side_cut": [RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO],
		"w3d_trame": [RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D, _trame_tex()],
	}
	for k: String in vals:    # dichiarati nel progetto (servono agli shader nell'editor): basta impostarli
		if ProjectSettings.has_setting("shader_globals/" + k):
			RenderingServer.global_shader_parameter_set(k, vals[k][1])
		else:
			RenderingServer.global_shader_parameter_add(k, vals[k][0], vals[k][1])
	gp_added = true


## le trame dipinte degli edifici (tools/trame_mondo.py): senza compressione, con le versioni ridotte per la distanza
static func _trame_tex() -> ImageTexture:
	var img: Image = null
	if ResourceLoader.exists("res://assets/trame/mondo.png"):
		img = (load("res://assets/trame/mondo.png") as Texture2D).get_image()
	if img == null:      # manca il file: grigio neutro, le superfici restano come prima
		img = Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.502, 0.502, 0.502, 0.502))
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _ready() -> void:
	add_globals()
	# Ensure w3d_side_cut is initialized to zero to prevent black screen on startup
	RenderingServer.global_shader_parameter_set("w3d_side_cut", Vector4.ZERO)
	get_window().content_scale_size = Vector2i(960, 540)   # piu' pixel logici: meno pixellato (l'interfaccia viene scalata x2)
	for arg in OS.get_cmdline_user_args():
		if str(arg).begins_with("--shots="):
			for s in str(arg).substr(8).split(";"):
				var xy := s.split(",")
				shots.append(Vector2(float(xy[0]), float(xy[1])))
		if str(arg).begins_with("--seed="):
			seed_v = int(str(arg).substr(7))
		if str(arg).begins_with("--camh="):
			cam_h = float(str(arg).substr(7))
		if str(arg) == "--lineup":
			lineup = true
		if str(arg) == "--sheet":
			lineup = true
			sheet = true
		if str(arg) == "--nofx":
			nofx = true
		if str(arg) == "--noshadow":
			no_shadow = true
		if str(arg).begins_with("--bubble="):
			fade_a = float(str(arg).substr(9))
		if str(arg).begins_with("--style="):
			char_style = int(str(arg).substr(8))
	if sheet:
		get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		get_window().content_scale_size = Vector2i(480, 270)
		fade_a = 400.0
		curve = 0.0
	_build_view()
	if sheet:
		vp.size = Vector2i(1440, 810)
		post_mat.set_shader_parameter("px", Vector2(1440, 810))
	_new_world()
	if not lineup and shots.is_empty():
		combat = W3DCombat.new()
		combat.w = self
		add_child(combat)
		combat.setup()
	hud = Label.new()
	hud.add_theme_font_override("font", Game.font())
	hud.add_theme_font_size_override("font_size", 9)
	hud.add_theme_color_override("font_color", Color(0.9, 0.85, 0.7))
	hud.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	hud.add_theme_constant_override("shadow_offset_x", 1)
	hud.add_theme_constant_override("shadow_offset_y", 1)
	hud.position = Vector2(6, 250)
	var cl := CanvasLayer.new()
	cl.layer = 5
	cl.scale = Vector2(2, 2)
	cl.add_child(hud)
	add_child(cl)


## gli oggetti piazzati a mano sono nodi tenuti fuori dall'albero: nessuno li libera al posto nostro. Rimasti vivi, il motore
## li smontava a grafica gia' spenta e l'exe si chiudeva con la memoria corrotta (0xC0000374)
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for n in ed_scene_nodes:
			if is_instance_valid(ed_scene_nodes[n]):
				(ed_scene_nodes[n] as Node).free()
		ed_scene_nodes.clear()


func _exit_tree() -> void:
	get_window().content_scale_size = Vector2i(480, 270)


## antialias delle opzioni (MSAA sul mondo 3D); spento = bordi netti come prima
func apply_aa() -> void:
	if vp != null:
		vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_8X][clampi(aa_livello, 0, 3)]


func _build_view() -> void:
	vp = SubViewport.new()
	vp.size = RES[res_i]
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	load("res://scripts/vr_modo.gd").prepara(vp)      # VR: il mondo entra in quello del visore
	add_child(vp)
	apply_aa()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.008, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.46, 0.46, 0.5) if lineup else Color(0.42, 0.44, 0.6)
	env.ambient_light_energy = (0.85 if sheet else 1.5) if lineup else 1.35
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(0.62, 0.68, 0.98)
	sun.light_energy = (0.7 if sheet else 1.0) if lineup else 0.66
	sun.rotation_degrees = Vector3(-36, -35, 0)
	sun.shadow_enabled = not no_shadow
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	vp.add_child(sun)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 38.6
	cam.near = 2.0
	cam.far = 120.0
	cam.rotation_degrees = Vector3(-90, 0, 0)
	# Set initial camera position above ground to avoid near-plane clipping on first frame
	cam.position = Vector3(pos.x, cam_h, pos.y)
	vp.add_child(cam)
	cam.current = true
	OggettiScene.prepara()        # gli oggetti del mondo fatti come scene di Godot (prima dei blocchi in sottofondo)
	W3DLandmarks.prepara()
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/w3d.gdshader")
	mat_chr = ShaderMaterial.new()
	mat_chr.shader = mat.shader
	mat_chr.set_shader_parameter("gamma_in", 2.0 if sheet else 1.0)
	mat_chr.set_shader_parameter("boost", 1.35 if sheet else 1.9)
	mat_chr.set_shader_parameter("sat_k", 1.3 if sheet else 1.7)
	mat_chr.set_shader_parameter("side_cut_exempt", 1.0)
	mat_prop = ShaderMaterial.new()
	mat_prop.shader = mat.shader
	mat_prop.set_shader_parameter("gamma_in", 1.0)
	mat_prop.set_shader_parameter("boost", 1.7)
	mat_prop.set_shader_parameter("sat_k", 1.35)
	mat_prop.set_shader_parameter("side_cut_exempt", 1.0)
	var cl := CanvasLayer.new()
	cl.layer = 1
	add_child(cl)
	post_rect = TextureRect.new()
	post_rect.texture = vp.get_texture()
	post_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	post_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	post_rect.stretch_mode = TextureRect.STRETCH_SCALE
	post_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	post_mat = ShaderMaterial.new()
	post_mat.shader = load("res://shaders/w3d_post.gdshader")
	post_mat.set_shader_parameter("px", Vector2(RES[res_i]))
	post_rect.material = post_mat
	cl.add_child(post_rect)
	tilt_rect = ColorRect.new()
	tilt_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	tilt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tilt_rect.material = ShaderMaterial.new()
	(tilt_rect.material as ShaderMaterial).shader = load("res://shaders/w3d_tilt.gdshader")
	tilt_rect.visible = false
	cl.add_child(tilt_rect)
	load("res://scripts/vr_modo.gd").aggancia(self)      # VR: il diorama segue l'eroe


func _new_world() -> void:
	bg_sync()
	for k in chunks:
		(chunks[k]["node"] as Node3D).queue_free()
	chunks.clear()
	jobs.clear()
	job_keys.clear()
	plans.clear()
	zones.clear()
	if hero != null:
		hero.queue_free()
	for nn in [[n_soil, 0, 0.05], [n_veg, 31, 0.045], [n_veg2, 32, 0.19], [n_shrub, 41, 0.06], [n_rock, 51, 0.05], [n_tree, 61, 0.03], [n_stain, 23, 0.03], [n_h, 5, 0.11]]:
		var fn: FastNoiseLite = nn[0]
		fn.seed = seed_v + int(nn[1])
		fn.frequency = float(nn[2])
	_gen_roads()
	if OS.get_cmdline_user_args().has("--graves"):
		for gz in range(-8, 9):
			for gx in range(-8, 9):
				if _zone_grave(gx, gz):
					print("GRAVE ", (gx * 3 + 1.5) * LC, " ", (gz * 3 + 1.5) * LC)
	pos = (bonfires[1] as Vector2) + Vector2(0, 2.6)
	if sheet:
		pos = Vector2.ZERO
	_build_hero()
	if lineup:
		var gb := W3DBuilder.new()
		var gr := 45 if sheet else 20
		for gz in range(-gr, gr):
			for gx in range(-gr, gr):
				var x := pos.x + gx
				var z := pos.y + gz
				gb.quad(Vector3(x, 0, z), Vector3(x + 1, 0, z), Vector3(x + 1, 0, z + 1), Vector3(x, 0, z + 1), gb.shade(Color(0.17, 0.155, 0.14), 0.08))
		var gm := MeshInstance3D.new()
		gm.mesh = gb.mesh()
		gm.material_override = mat
		vp.add_child(gm)
	if sheet:
		_build_sheet()
	_stream(true)
	_update_cam()
	if combat != null:
		combat.reset_world()


# ------------------------------------------------------------------ strade
## VIE DEL VILLAGGIO (5 dic): scenes/mondo/vie_villaggio.tscn, un Path3D per via (coordinate del mondo 3D, meta
## "larghezza"). Se c'e', le vie vengono da li'; i falo' e il punto di partenza restano quelli del generatore (tutto il
## mondo e' allineato al falo' del villaggio)
const VIE_FILE := "res://scenes/mondo/vie_villaggio.tscn"
var vie_poly: Array = []      # [punti, larghezza] come li fa il generatore


func _gen_roads() -> void:
	segs_a.clear()
	segs_b.clear()
	segs_w.clear()
	vie_poly.clear()
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var p := Vector2(-130, r.randf_range(-14, 14))
	var hd := r.randf_range(-0.2, 0.2)
	var main_pts: Array = []
	for i in 27:
		main_pts.append(p)
		hd += r.randfn(0.0, 0.2) - hd * 0.14
		p += Vector2.from_angle(hd) * 10.0
	_add_poly(main_pts, 2.6)
	bonfires.clear()
	for bi in [4, 10, 16, 21]:
		var mp: Vector2 = main_pts[bi]
		var tn: Vector2 = ((main_pts[bi + 1] as Vector2) - mp).normalized()
		bonfires.append(mp + tn.orthogonal() * 4.2)
	boss_pos = main_pts[25]
	for b in 6:
		var base: Vector2 = main_pts[r.randi_range(5, main_pts.size() - 6)]
		var h2 := (1.0 if r.randf() < 0.5 else -1.0) * r.randf_range(0.8, 2.2)
		var pts: Array = []
		var q := base
		for i in 6:
			pts.append(q)
			h2 += r.randfn(0.0, 0.22)
			q += Vector2.from_angle(h2) * 10.0
		_add_poly(pts, 1.9)
	_vie_da_scena()


func _vie_da_scena() -> void:
	if not ResourceLoader.exists(VIE_FILE):
		return
	var ps := ResourceLoader.load(VIE_FILE) as PackedScene
	if ps == null:
		return
	var root := ps.instantiate()
	segs_a.clear()
	segs_b.clear()
	segs_w.clear()
	for ch in root.get_children():
		if not (ch is Path3D) or (ch as Path3D).curve == null or not (ch as Node3D).visible:
			continue
		var pt := ch as Path3D
		var w := float(pt.get_meta("larghezza", 2.0))
		var line := pt.curve.tessellate(4, 4.0)
		for i in line.size() - 1:
			var a3: Vector3 = pt.transform * line[i]
			var b3: Vector3 = pt.transform * line[i + 1]
			segs_a.append(Vector2(a3.x, a3.z))
			segs_b.append(Vector2(b3.x, b3.z))
			segs_w.append(w)
	root.free()


func _add_poly(pts: Array, w: float) -> void:
	vie_poly.append([pts.duplicate(), w])
	for i in pts.size() - 1:
		segs_a.append(pts[i])
		segs_b.append(pts[i + 1])
		segs_w.append(w)


func _road_near(p: Vector2) -> Dictionary:
	if grid_road_fn.is_valid():
		return grid_road_fn.call(p)
	var best := 1e9
	var bn := p
	var bt := Vector2.RIGHT
	var bw := 2.0
	for i in segs_a.size():
		var a := segs_a[i]
		var ab := segs_b[i] - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var q := a + ab * t
		var d := p.distance_to(q)
		if d < best:
			best = d
			bn = q
			bt = ab.normalized()
			bw = segs_w[i]
	return {"d": best, "nearest": bn, "tan": bt, "w": bw}


func _road_dist_sub(p: Vector2, sub: Array) -> Vector2:
	if grid_road_fn.is_valid():
		var gd: Dictionary = grid_road_fn.call(p)
		return Vector2(gd["d"], gd["w"])
	var best := 1e9
	var bw := 2.0
	for s in sub:
		var a: Vector2 = s[0]
		var ab: Vector2 = s[1]
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		if d < best:
			best = d
			bw = s[2]
	return Vector2(best, bw)


# ------------------------------------------------------------------ blocchi (generati a fette di tempo)
var pins: Array = []            # Vector2 (coordinate del generatore): zone da tenere caricate (percorso di una cutscene)
const PIN_R := 40.0


## paesaggio VASTO da costruire in anticipo, a poco a poco mentre si gioca (la cutscene della campana): x, y = centro in
## coordinate del generatore, z = raggio (0 = niente). Serve a non fermare il gioco quando la scena parte.
var vasto := Vector3.ZERO
const VASTO_CODA := 3      # blocchi lontani in coda insieme: quelli vicini all'eroe non aspettano mai dietro a questi


func _vasto_enqueue() -> void:
	if vasto.z <= 0.0 or jobs.size() >= VASTO_CODA:
		return
	var c := Vector2(vasto.x, vasto.y)
	var pc := Vector2i(floori(c.x / CHS), floori(c.y / CHS))
	var rad := int(ceil(vasto.z / CHS))
	var want: Array = []
	for dz in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			var k := pc + Vector2i(dx, dz)
			var d := Vector2((k.x + 0.5) * CHS, (k.y + 0.5) * CHS).distance_to(c)
			if d < vasto.z and not chunks.has(k) and not job_keys.has(k):
				want.append([d, k])
	want.sort_custom(func(a, b): return a[0] < b[0])
	for i in mini(want.size(), VASTO_CODA - jobs.size()):
		_enqueue(want[i][1])


func _pinned(c: Vector2) -> bool:
	if vasto.z > 0.0 and c.distance_to(Vector2(vasto.x, vasto.y)) < vasto.z + CHS * 0.7:
		return true
	for p in pins:
		if c.distance_to(p) < PIN_R + CHS * 0.7:
			return true
	return false


func _stream(all: bool) -> void:
	if lineup:
		return
	var pc := Vector2i(floori(pos.x / CHS), floori(pos.y / CHS))
	var want: Array = []
	var rad := int(ceil((fade_a + stream_margin) / CHS))
	for dz in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			var k := pc + Vector2i(dx, dz)
			var ctr := Vector2((k.x + 0.5) * CHS, (k.y + 0.5) * CHS)
			var d := ctr.distance_to(pos)
			if d < fade_a + stream_margin and not chunks.has(k) and not job_keys.has(k):
				want.append([d, k])
	for pn in pins:
		var pk := Vector2i(floori(pn.x / CHS), floori(pn.y / CHS))
		var pr := int(ceil(PIN_R / CHS)) + 1
		for dz in range(-pr, pr + 1):
			for dx in range(-pr, pr + 1):
				var k2 := pk + Vector2i(dx, dz)
				var c2 := Vector2((k2.x + 0.5) * CHS, (k2.y + 0.5) * CHS)
				if c2.distance_to(pn) < PIN_R and not chunks.has(k2) and not job_keys.has(k2):
					want.append([1000.0 + c2.distance_to(pn), k2])
	want.sort_custom(func(a, b): return a[0] < b[0])
	for w in want:
		if not chunks.has(w[1]) and not job_keys.has(w[1]):
			_enqueue(w[1])
	if all:
		_run_jobs(1e9)
	else:
		_vasto_enqueue()
	for k in chunks.keys():
		var ctr2 := Vector2((k.x + 0.5) * CHS, (k.y + 0.5) * CHS)
		if ctr2.distance_to(pos) > fade_a + stream_drop and not _pinned(ctr2):
			(chunks[k]["node"] as Node3D).queue_free()
			chunks.erase(k)
	for i in range(jobs.size() - 1, -1, -1):
		var jk: Vector2i = jobs[i]["k"]
		var jc := Vector2((jk.x + 0.5) * CHS, (jk.y + 0.5) * CHS)
		if jc.distance_to(pos) > fade_a + stream_drop and not _pinned(jc) and not (cuoci_on and cuoci_solo.has(jk)):
			job_keys.erase(jk)
			jobs.remove_at(i)


func _enqueue(k: Vector2i) -> void:
	var x0 := float(k.x * CHS)
	var z0 := float(k.y * CHS)
	var sub: Array = []
	for i in segs_a.size():
		var a := segs_a[i]
		var b := segs_b[i]
		if maxf(a.x, b.x) < x0 - 12.0 or minf(a.x, b.x) > x0 + CHS + 12.0 or maxf(a.y, b.y) < z0 - 12.0 or minf(a.y, b.y) > z0 + CHS + 12.0:
			continue
		sub.append([a, b - a, segs_w[i]])
	var g := W3DBuilder.new()
	var o := W3DBuilder.new()
	var v := W3DBuilder.new()
	g.rn.seed = hash(Vector3i(k.x, k.y, seed_v))
	o.rn.seed = hash(Vector3i(k.x, k.y, seed_v + 1))
	v.rn.seed = hash(Vector3i(k.x, k.y, seed_v + 2))
	o.sat = 1.55
	o.con = 1.45
	o.auto_mat = true      # edifici e oggetti: trame dipinte secondo il materiale (terreno ed erba restano lisci)
	v.sat = 1.3
	v.con = 1.2
	g.gain = 0.82
	jobs.append({"k": k, "x0": x0, "z0": z0, "g": g, "o": o, "v": v, "cols": [], "lamps": [], "sub": sub, "hs": [], "step": 0, "us": 0})
	job_keys[k] = true
	var bf := blocco_file(k)
	if no_blocchi:
		blocchi_dati[k] = []
	if not blocchi_dati.has(k) and not blocchi_attesa.has(k) and ResourceLoader.exists(bf):
		if ResourceLoader.load_threaded_request(bf, "PackedScene", false, ResourceLoader.CACHE_MODE_IGNORE) == OK:
			blocchi_attesa[k] = bf


# ------------------------------------------------------------------ blocchi cotti in scene di Godot
## IL MONDO NELLE SCENE (5 dic, prova sul villaggio): un blocco di terreno (CHS x CHS) puo' avere la sua scena
## scenes/mondo/blocchi/blocco_<x>_<z>.tscn, scritta una volta dal gioco (--cuoci) con gli oggetti che il codice ci
## mette: un nodo per oggetto, istanza della sua scena in scenes/oggetti/, coordinate = mondo 3D. Da li' in poi e' la scena
## che comanda: un nodo spostato, girato, scalato o cambiato (anche con "Figli modificabili") si vede cosi' nel gioco, un
## nodo cancellato sparisce, un nodo aggiunto compare. Il codice genera ancora il blocco (terreno, edifici, regole di gioco)
## ma, dove mette un oggetto-scena, usa il nodo che ha la stessa meta "gen" (tipo e punto in cui lo metteva).
const BLOCCHI := "res://scenes/mondo/blocchi/"
var blocchi_dati: Dictionary = {}       # Vector2i -> Array di voci {key, d, t, tinta} ([] = il blocco non ha scena)
var blocchi_attesa: Dictionary = {}     # Vector2i -> percorso in caricamento (in sottofondo)
var blocchi_tipi: Dictionary = {}       # Vector2i -> i tipi che esistevano quando il blocco e' stato cotto
var cuoci_on := false                   # --cuoci: i blocchi rigenerati senza scena scrivono la loro
var cuoci_fatti: Array = []
var cuoci_solo: Dictionary = {}         # i blocchi da cuocere (vuoto = tutti quelli che si costruiscono)
var cotto_us := 0                       # tempo speso a leggere le scene dei blocchi (prestazioni)
var cotto_n := 0
var cotto_attesa_us := 0                # di cui: attesa del caricamento in sottofondo
var no_blocchi := OS.get_cmdline_user_args().has("--noblocchi")


func blocco_file(k: Vector2i) -> String:
	return BLOCCHI + "blocco_%d_%d.tscn" % [k.x, k.y]


## le voci della scena del blocco (una volta sola per partita: poi restano in memoria)
func _blocco_dati(k: Vector2i) -> Array:
	if blocchi_dati.has(k):
		return blocchi_dati[k]
	var t0 := Time.get_ticks_usec()
	var ps: PackedScene = null
	if blocchi_attesa.has(k):
		ps = ResourceLoader.load_threaded_get(blocchi_attesa[k]) as PackedScene
		blocchi_attesa.erase(k)
		cotto_attesa_us += Time.get_ticks_usec() - t0
	elif ResourceLoader.exists(blocco_file(k)):
		ps = ResourceLoader.load(blocco_file(k), "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	var out: Array = []
	if ps != null:
		var tipi := {}
		out = _blocco_leggi(ps, tipi)
		blocchi_tipi[k] = tipi
	blocchi_dati[k] = out
	cotto_us += Time.get_ticks_usec() - t0
	cotto_n += 1
	return out


## legge i nodi della scena senza costruirla (veloce): solo quelli con figli cambiati in Godot, o che non sono istanze
## di una scena, si costruiscono davvero
static func _blocco_leggi(ps: PackedScene, tipi: Dictionary) -> Array:
	var st := ps.get_state()
	var elenco: Array = OggettiScene.TIPI_PRIMI_BLOCCHI
	for q in st.get_node_property_count(0):
		if str(st.get_node_property_name(0, q)) == "metadata/tipi":
			elenco = st.get_node_property_value(0, q)
	for tp in elenco:
		tipi[str(tp)] = true
	var lenti := {}
	for i in range(1, st.get_node_count()):
		var pp := str(st.get_node_path(i, true))
		if pp != ".":
			lenti[pp.trim_prefix("./").get_slice("/", 0)] = true
	var out: Array = []
	var root: Node = null
	for i in range(1, st.get_node_count()):
		if str(st.get_node_path(i, true)) != ".":
			continue
		var nome := str(st.get_node_name(i))
		var inst := st.get_node_instance(i)
		var t := Transform3D.IDENTITY
		var vis := true
		var gen := ""
		var tinta := Color(1, 1, 1)
		var pezzo := {}
		var bb := "o"
		var porta = null
		for q in st.get_node_property_count(i):
			match str(st.get_node_property_name(i, q)):
				"transform": t = st.get_node_property_value(i, q)
				"visible": vis = bool(st.get_node_property_value(i, q))
				"metadata/gen": gen = str(st.get_node_property_value(i, q))
				"metadata/tinta": tinta = st.get_node_property_value(i, q)
				"metadata/pezzo": pezzo = st.get_node_property_value(i, q)
				"metadata/b": bb = str(st.get_node_property_value(i, q))
				"metadata/porta": porta = st.get_node_property_value(i, q)
		if not vis:
			continue
		var d := {}
		if inst != null and not lenti.has(nome):
			d = OggettiScene.dati_di(inst.resource_path)
		if d.is_empty():
			if root == null:
				root = ps.instantiate()
			var n3 := root.get_node_or_null(NodePath(nome)) as Node3D
			if n3 == null:
				continue
			d = OggettiScene.appiattisci(n3)
			if inst != null and inst.resource_path.get_base_dir().get_file() in AlberiNuovi.TIPI:
				d["path"] = inst.resource_path      # ritoccato a mano nel blocco: con la grafica nuova vale comunque il modello rifatto
		out.append({"key": gen, "d": d, "t": t, "tinta": tinta, "pezzo": pezzo, "b": bb, "porta": porta})
	if root != null:
		root.free()
	return out


## prima che il blocco metta oggetti: se ha la sua scena, ci mette TUTTI i suoi nodi (con collisioni, luci, pezzi che si
## distruggono e cose che si rompono, dalla meta "pezzo") e il codice non mette piu' gli oggetti di quei tipi; senza scena,
## cuocendo, annota gli oggetti per scriverla
## in mezzo a uno specchio d'acqua (lontano dalla riva): niente erba ne' sassi. Lo sa il mondo di gioco (w3d_skin.gd)
func _in_mezzo_acqua(_p: Vector2) -> bool:
	return false


## il punto cade nel paese sulle palafitte (lo sa il mondo di gioco: w3d_skin.gd)
func _nel_paese(_p: Vector2) -> bool:
	return false


## Mette nel blocco gli oggetti della sua scena cotta, A FETTE: tutti insieme fermavano il gioco per un istante
## (un blocco di bosco o di paese ne ha centinaia). Vero quando ha finito; si richiama finche' e' falso.
func _cotto_prepara(j: Dictionary) -> bool:
	var k: Vector2i = j["k"]
	var o: W3DBuilder = j["o"]
	var v: W3DBuilder = j["v"]
	var voci := _blocco_dati(k)
	if voci.is_empty():
		if cuoci_on and (cuoci_solo.is_empty() or cuoci_solo.has(k)) and not ResourceLoader.exists(blocco_file(k)):
			var reg: Array = []
			for b: W3DBuilder in [o, v]:
				b.registra = true
				b.registro = reg
			j["registro"] = reg
		j["cotto_ok"] = true
		return true
	for b: W3DBuilder in [o, v]:
		b.cotto_on = true
		b.cotto_tipi = blocchi_tipi.get(k, {})
	# i nodi dello stesso pezzo (un recinto: pali e assi) si mettono uno dopo l'altro: il pezzo e' una fetta sola
	var gruppi: Dictionary = j.get("cp_gruppi", {})
	var ordine: Array = j.get("cp_ordine", [])
	for e: Dictionary in (voci if not j.has("cp_i") else []):
		var pz: Dictionary = e.get("pezzo", {})
		var gid := str(pz.get("id", "")) if not pz.is_empty() else ""
		if gid == "":
			gid = "#%d" % ordine.size()
		if not gruppi.has(gid):
			gruppi[gid] = []
			ordine.append(gid)
		(gruppi[gid] as Array).append(e)
	var cols: Array = j["cols"]
	var lamps: Array = j["lamps"]
	j["cp_gruppi"] = gruppi
	j["cp_ordine"] = ordine
	var i: int = j.get("cp_i", 0)
	var t0 := Time.get_ticks_usec()
	while i < ordine.size():
		if Time.get_ticks_usec() - t0 > 4000:
			j["cp_i"] = i
			return false
		var gid: String = ordine[i]
		i += 1
		var lst: Array = gruppi[gid]
		var e0: Dictionary = lst[0]
		var pz: Dictionary = e0.get("pezzo", {})
		var b: W3DBuilder = v if str(e0.get("b", "o")) == "v" else o
		var d0 := (e0["t"] as Transform3D).origin
		var at0 := Vector2(d0.x, d0.z)
		var p := at0 + (pz.get("dp", Vector2.ZERO) as Vector2)
		if _nel_paese(at0):
			continue          # dove ora c'e' il paese sulle palafitte
		if not pz.is_empty() and ed_hide_keys.has(Vector2i(roundi(p.x * 100.0), roundi(p.y * 100.0))):
			continue          # rotto dal giocatore o nascosto con F12
		var mk := _mark(b, cols, lamps)
		var s0 := b.smokes.size()
		var porte: Array = []
		for e: Dictionary in lst:
			OggettiScene._aggiungi(b, e["d"], e["t"], cols, lamps, e["tinta"])
			if e.get("porta") is Vector2 and not (e["d"].get("casa", {}) as Dictionary).is_empty():
				porte.append(_registra_porta(e["t"], e["d"]["casa"], e["porta"]))
		if pz.is_empty():
			continue
		var off := at0 - (pz.get("o0", at0) as Vector2)      # quanto e' stato spostato in Godot
		var piece := {"id": str(pz["id"]), "kind": str(pz["kind"]), "p": p, "r": float(pz.get("r", 0.0)),
			"v0": int(mk[0]), "v1": b.v.size(), "cols": cols.slice(mk[1]), "lamps": lamps.slice(mk[2]),
			"smokes": b.smokes.slice(s0), "doors": porte}
		if pz.has("a"):
			piece["a"] = (pz["a"] as Vector2) + off
			piece["b"] = (pz["b"] as Vector2) + off
		var rompe := str(pz.get("rompe", ""))
		if rompe != "":
			var br := {"kind": rompe, "pos": p}
			if rompe == "fence" and piece.has("a"):
				br["a"] = piece["a"]
				br["b"] = piece["b"]
			b.breakables.append(br)
			piece["breakables"] = [br]
		b.pieces.append(piece)
	j["cotto_ok"] = true
	return true


## da qui in poi (fine del blocco, modifiche del json dell'editor F12) il codice mette di nuovo gli oggetti come sempre
func _cotto_liberi(j: Dictionary) -> void:
	for b: W3DBuilder in [j["o"], j["v"]]:
		b.cotto_on = false
		b.registra = false


## cuocendo: a quale pezzo (distruttibile) appartiene ogni oggetto annotato, e se si rompe; il pezzo piu' piccolo che lo
## contiene (gli oggetti del cortile stanno dentro il pezzo della casa, ma hanno il loro)
func _cuoci_pezzi(j: Dictionary) -> void:
	var reg: Array = j["registro"]
	# cio' che il blocco toglie perche' copre una porta (sempre, non per un evento) non va nella scena
	var tagli := _door_blockers(j)
	for e: Dictionary in reg:
		var b: W3DBuilder = e["b"]
		for piece: Dictionary in b.pieces:
			if tagli.has(piece["id"]) and int(piece["v0"]) <= int(e["v0"]) and int(piece["v1"]) >= int(e["v1"]):
				e["tolto"] = true
				break
		var best := {}
		var span := 1 << 30
		for piece: Dictionary in b.pieces:
			if int(piece["v0"]) <= int(e["v0"]) and int(piece["v1"]) >= int(e["v1"]) and int(piece["v1"]) - int(piece["v0"]) < span:
				span = int(piece["v1"]) - int(piece["v0"])
				best = piece
		if best.is_empty():
			continue
		var o0 := Vector2((e["t"] as Transform3D).origin.x, (e["t"] as Transform3D).origin.z)
		var pz := {"id": str(best["id"]), "kind": str(best["kind"]), "r": float(best["r"]), "dp": (best["p"] as Vector2) - o0, "o0": o0}
		if best.has("a"):
			pz["a"] = best["a"]
			pz["b"] = best["b"]
		if str(best["kind"]) == "fence":
			pz["rompe"] = "fence"
		for br: Dictionary in best.get("breakables", []):
			if str(br["kind"]) in ["barrel", "crate", "hay"]:
				pz["rompe"] = str(br["kind"])
		e["pezzo"] = pz


## scrive la scena del blocco con gli oggetti annotati (mai sopra una che c'e' gia')
func _cuoci_scrivi(j: Dictionary) -> void:
	var k: Vector2i = j["k"]
	var reg: Array = j["registro"]
	var dir := ProjectSettings.globalize_path(BLOCCHI)
	var fname := dir.path_join("blocco_%d_%d.tscn" % [k.x, k.y])
	if FileAccess.file_exists(fname) or reg.is_empty():
		return
	var root := Node3D.new()
	root.name = "Blocco_%d_%d" % [k.x, k.y]
	root.set_meta("blocco", k)
	root.set_meta("tipi", OggettiScene.TIPI.keys())     # gli oggetti di tipi venuti dopo li mette ancora il codice
	root.set_meta("nota", "Oggetti del blocco %d,%d del mondo (coordinate = mondo 3D). Spostali, cancellali, duplicali, aggiungine: il gioco li prende da qui. 'pezzo' dice se si distrugge o si rompe (barili, casse, recinti): lasciala com'e'." % [k.x, k.y])
	var conta := {}
	for e: Dictionary in reg:
		var path := str(e["path"])
		if path == "" or not ResourceLoader.exists(path) or e.get("tolto", false):
			continue
		var node := (load(path) as PackedScene).instantiate() as Node3D
		var tipo := str(e["tipo"])
		conta[tipo] = int(conta.get(tipo, 0)) + 1
		node.name = "%s_%d" % [tipo, conta[tipo]]
		node.transform = e["t"]
		node.set_meta("gen", e["key"])
		if e.has("pezzo"):
			node.set_meta("pezzo", e["pezzo"])
		if e.has("porta"):
			node.set_meta("porta", e["porta"])
		if is_same(e["b"], j["v"]):
			node.set_meta("b", "v")
		if e["tinta"] != Color(1, 1, 1):
			node.set_meta("tinta", e["tinta"])
		root.add_child(node)
		node.owner = root
	var ps := PackedScene.new()
	if ps.pack(root) == OK:
		DirAccess.make_dir_recursive_absolute(dir)
		ResourceSaver.save(ps, fname)
		cuoci_fatti.append(k)
	root.free()


# ------------------------------------------------------------------ secondo core
## Terreno, erba e mappa dei sentieri (circa tre quarti del lavoro di un blocco) si calcolano su un altro core, cosi'
## non rubano tempo ai fotogrammi. Regole: UN solo lavoro alla volta; il blocco in lavorazione e' suo (il gioco non lo
## tocca); quelle funzioni non scrivono nulla di condiviso e leggono la mappa da una copia (vedi _bg_snapshot). Chi
## cambia strade, rumori o mondo deve prima chiamare bg_sync(). Si spegne con --nothreads.
var bg_enabled := not OS.get_cmdline_user_args().has("--nothreads")
var bg_task := -1
var bg_job: Dictionary = {}
var bg_tid := -1                 # identificativo del thread mentre lavora (-1 = nessuno)
const BG_LOOKAHEAD := 5          # quanti blocchi in coda si guardano per tenere occupati i due core


## quale parte del blocco, adesso, puo' andare sull'altro core ("" = tocca al gioco)
func _bg_phase(j: Dictionary) -> String:
	if grid_road_fn.is_valid():
		return ""
	var s: int = j["step"]
	if s <= 1:
		return "terra"
	if s == 5 or s == 6:
		return "erba"
	return ""


## copia dei dati di gioco che il secondo core puo' leggere (la riempie la pelle)
func _bg_snapshot() -> void:
	pass


## riporta nel gioco cio' che non si puo' scrivere dall'altro core
func _bg_apply(_j: Dictionary) -> void:
	pass


func _bg_work(j: Dictionary, phase: String) -> void:
	bg_tid = OS.get_thread_caller_id()
	if phase == "terra":
		while int(j["step"]) <= 1:
			_job_step(j)
	elif phase == "erba":
		while int(j["step"]) == 5 or int(j["step"]) == 6:
			_job_step(j)
	else:
		_gmap_fill(j)
		j["gmap_done"] = true
	bg_tid = -1


func _bg_queued(j: Dictionary) -> bool:
	for q in jobs:
		if is_same(q, j):
			return true
	return false


func _bg_finish() -> void:
	WorkerThreadPool.wait_for_task_completion(bg_task)
	bg_task = -1
	var j := bg_job
	bg_job = {}
	if _bg_queued(j):      # se nel frattempo il blocco e' stato scartato, il risultato si butta
		_bg_apply(j)


## aspetta il lavoro in corso: obbligatorio prima di cambiare strade, rumori, area o mondo
func bg_sync() -> void:
	if bg_task != -1:
		_bg_finish()


func _bg_pump() -> void:
	if bg_task != -1:
		if not WorkerThreadPool.is_task_completed(bg_task):
			return
		_bg_finish()
	for i in mini(jobs.size(), BG_LOOKAHEAD):
		var j: Dictionary = jobs[i]
		var phase := _bg_phase(j)
		if phase != "":
			_bg_snapshot()
			bg_job = j
			bg_task = WorkerThreadPool.add_task(_bg_work.bind(j, phase), true, "blocco 3D")
			return


## il primo blocco in coda su cui il gioco puo' lavorare adesso (-1: sono tutti dall'altra parte)
func _bg_next(threaded: bool) -> int:
	if not threaded:
		return 0
	for i in mini(jobs.size(), BG_LOOKAHEAD):
		if not is_same(jobs[i], bg_job) and _bg_phase(jobs[i]) == "" and not _in_lettura(jobs[i]):
			return i
	return -1


## il blocco ha una scena cotta che sta ancora arrivando dal disco: usarla adesso fermerebbe il gioco finche' non c'e'
## (nel gioco si passa al blocco dopo; nei caricamenti, dove tutto va fatto subito, si aspetta)
func _in_lettura(j: Dictionary) -> bool:
	if int(j["step"]) < 2 or j.has("cotto_ok") or not blocchi_attesa.has(j["k"]) or blocchi_dati.has(j["k"]):
		return false
	return ResourceLoader.load_threaded_get_status(blocchi_attesa[j["k"]]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS


func _run_jobs(budget_ms: float) -> void:
	var t0 := Time.get_ticks_usec()
	# nei caricamenti (tutto subito) si lavora in fila come sempre
	var threaded := bg_enabled and budget_ms < 40.0
	if not threaded:
		bg_sync()
	while not jobs.is_empty():
		if threaded:
			_bg_pump()
		var at := _bg_next(threaded)
		if at < 0:
			break
		var j: Dictionary = jobs[at]
		var t1 := Time.get_ticks_usec()
		var st: int = j["step"]
		var done := _job_step(j)
		var dus := Time.get_ticks_usec() - t1
		j["us"] = int(j["us"]) + dus
		step_us[st] = int(step_us.get(st, 0)) + dus
		step_n[st] = int(step_n.get(st, 0)) + 1
		if done:
			gen_ms = lerpf(gen_ms, float(j["us"]) / 1000.0, 0.2)
			jobs.remove_at(at)
			job_keys.erase(j["k"])
		if threaded:
			_bg_pump()
		var spent := (Time.get_ticks_usec() - t0) / 1000.0
		if spent > budget_ms:
			break
		if budget_ms < 40.0 and not jobs.is_empty():      # nel gioco: se il prossimo non ci sta, al fotogramma dopo
			var nx: int = jobs[0]["step"]
			if int(step_n.get(nx, 0)) > 0 and spent + float(step_us[nx]) / float(step_n[nx]) / 1000.0 > budget_ms * 1.3:
				break


func _job_step(j: Dictionary) -> bool:
	var s: int = j["step"]
	var n := int(CHS / GS)
	if s >= 2 and not j.has("cotto_ok") and not _cotto_prepara(j):
		return false
	if s == 0:
		# altezze del terreno ai vertici, a fette di 8 righe
		if not j.has("vc"):
			j["vc"] = 0
			j["hs"] = []
		var hs: Array = j["hs"]
		var cur: int = j["vc"]
		for jj in range(cur, mini(cur + 4, n + 1)):
			for ii in n + 1:
				var p := Vector2(float(j["x0"]) + ii * GS, float(j["z0"]) + jj * GS)
				var rdv := _road_dist_sub(p, j["sub"])
				hs.append(_height(p, maxf(rdv.x - rdv.y * 0.5, 0.0) + 1.5))
		j["vc"] = cur + 4
		if cur + 4 <= n:
			return false
		j["gc"] = 0
	elif s == 1:
		var gc: int = j["gc"]
		_ground_rows(j, gc, mini(gc + 2, n))      # sempre righe a coppie: la seconda riusa i conti della prima
		j["gc"] = gc + 2
		if gc + 2 < n:
			return false
	elif s <= 4:
		var k: Vector2i = j["k"]
		var q: int = j.get("lot_q", 0)      # un lotto per volta
		var li := (s - 2) * 3 + q
		_lot(j, k.x * 3 + li % 3, k.y * 3 + li / 3)
		j["lot_q"] = (q + 1) % 3
		if q < 2:
			return false
	elif s <= 6:
		var part: int = j.get("grass_q", 0)
		_grass(j, s - 5, part)
		j["grass_q"] = (part + 1) % 3
		if part < 2:
			return false
	elif s == 7:
		_big_things(j)
	else:
		_finalize(j)
		return true
	j["step"] = s + 1
	return false


## mappa globale delle distanze dai sentieri (la riempie la pelle: serve al suolo disegnato per pixel)
func _gmap_fill(_j: Dictionary) -> void:
	pass


# ------------------------------------------------------------------ oggetti distruttibili
## Cio' che non passa da _obj (cespugli, carri, recinti, tombe, sassi, oggetti della mappa) annota quale fetta di
## geometria e quali ostacoli ha creato. Chi lo distrugge segna il suo id in ufo_cut: il blocco si rigenera identico
## e alla fine si taglia via solo quella fetta, quindi nient'altro nel mondo cambia.
var piece_lock := 0               # > 0: si sta costruendo un oggetto piu' grande, che conta come un pezzo solo
var ufo_cut: Dictionary = {}      # id del pezzo -> true
var ufo_holes: Dictionary = {}    # id -> {chunk, p, r}: squarci nelle grandi strutture
var few_graves := false           # mondo di gioco: i cimiteri veri li disegna la mappa, qui restano poche tombe sparse


## un oggetto dalle sue scene di Godot (OggettiScene): nel punto p, girato di yaw (e a caso se `gira`); `solido` lo rende
## un pezzo che si puo' togliere o rompere (come faceva il suo codice). false = il tipo non ha scene: lo fa il codice
func _scena(tipo: String, o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array, lamps: Array, gira: bool, solido := "", raggio := 0.0) -> bool:
	if not OggettiScene.ha(tipo):
		return false
	var mk := _mark(o, cols, lamps)
	OggettiScene.metti(o, tipo, Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, 0.0, p.y)), p, r, cols, lamps, gira)
	if solido != "":
		_solid(solido, p, mk, o, cols, lamps, raggio)
	return true


func _mark(o: W3DBuilder, cols: Array, lamps: Array) -> Array:
	return [o.v.size(), cols.size(), lamps.size()]


func _solid(kind: String, p: Vector2, mk: Array, o: W3DBuilder, cols: Array, lamps: Array, size: float, extra := {}) -> void:
	if (piece_lock > 0 and not extra.has("reg")) or o.v.size() <= int(mk[0]):
		return
	var piece := {"id": "s%d,%d,%s" % [roundi(p.x * 100.0), roundi(p.y * 100.0), kind], "kind": kind, "p": p, "r": size,
		"v0": int(mk[0]), "v1": o.v.size(), "cols": cols.slice(mk[1]), "lamps": lamps.slice(mk[2])}
	piece.merge(extra, true)
	o.pieces.append(piece)


## pezzi da togliere perche' stanno davanti a una porta (lo decide il mondo di gioco)
func _door_blockers(_j: Dictionary) -> Dictionary:
	return {}


func _cut_pieces(o: W3DBuilder, cols: Array, lamps: Array, extra := {}) -> void:
	if extra.is_empty():
		return
	var spans: Array = []
	for piece: Dictionary in o.pieces:
		if not extra.has(piece["id"]):
			continue
		spans.append(Vector2i(piece["v0"], piece["v1"]))
		for cl in piece["cols"]:
			for i in range(cols.size() - 1, -1, -1):
				if is_same(cols[i], cl):
					cols.remove_at(i)
		for l in piece["lamps"]:
			lamps.erase(l)
		for smoke in piece.get("smokes", []):
			o.smokes.erase(smoke)
		for broken in piece.get("breakables", []):
			o.breakables.erase(broken)
		for key in piece.get("doors", []):
			house_doors.erase(key)
	if spans.is_empty():
		return
	# cio' che e' stato tolto davanti a una porta non esiste: esce anche dagli elenchi (non e' un bersaglio)
	for i in range(o.reg.size() - 1, -1, -1):
		var at: Vector2 = o.reg[i][1]
		if extra.has("g%d,%d" % [roundi(at.x * 100.0), roundi(at.y * 100.0)]):
			o.reg.remove_at(i)
	for i in range(o.pieces.size() - 1, -1, -1):
		if extra.has(o.pieces[i]["id"]):
			o.pieces.remove_at(i)
	_scala_pezzi(o, spans)
	spans.sort_custom(func(a, b): return a.x < b.x)
	var nv := PackedVector3Array()
	var nc := PackedColorArray()
	var nm := PackedFloat32Array()
	var om := o.mats() if o.tagged else PackedFloat32Array()
	var from := 0
	for span: Vector2i in spans:
		if span.x > from:
			nv.append_array(o.v.slice(from, span.x))
			nc.append_array(o.c.slice(from, span.x))
			if o.tagged:
				nm.append_array(om.slice(from * 4, span.x * 4))
		from = maxi(from, span.y)
	if from < o.v.size():
		nv.append_array(o.v.slice(from))
		nc.append_array(o.c.slice(from))
		if o.tagged:
			nm.append_array(om.slice(from * 4))
	o.v = nv
	o.c = nc
	o.mt = nm


## dopo aver tolto dei vertici (tratti [da, a)) i pezzi rimasti tengono gli indici giusti
func _scala_pezzi(o: W3DBuilder, tolti: Array) -> void:
	var spans: Array = tolti.duplicate()
	spans.sort_custom(func(a, b): return a.x < b.x)
	var uniti: Array = []
	for sp: Vector2i in spans:
		if not uniti.is_empty() and sp.x <= (uniti[-1] as Vector2i).y:
			uniti[-1] = Vector2i(uniti[-1].x, maxi(uniti[-1].y, sp.y))
		else:
			uniti.append(sp)
	for elenco: Array in [o.pieces, o.luoghi]:
		for piece: Dictionary in elenco:
			for nome: String in ["v0", "v1"]:
				var i: int = piece[nome]
				var n := 0
				for sp: Vector2i in uniti:
					if sp.x >= i:
						break
					n += mini(i, sp.y) - sp.x
				piece[nome] = i - n


func _finalize(j: Dictionary) -> void:
	var k: Vector2i = j["k"]
	var x0: float = j["x0"]
	var z0: float = j["z0"]
	var lamps: Array = j["lamps"]
	var cols: Array = j["cols"]
	var o: W3DBuilder = j["o"]
	for i in segs_a.size():
		var mid := (segs_a[i] + segs_b[i]) * 0.5
		if mid.x < x0 or mid.x >= x0 + CHS or mid.y < z0 or mid.y >= z0 + CHS:
			continue
		var hh := fposmod(sin(float(i) * 12.9898 + float(seed_v) * 0.37) * 43758.5453, 1.0)
		if hh < 0.8 and mid.length() < 170.0 and not grid_road_fn.is_valid():
			var tn := (segs_b[i] - segs_a[i]).normalized().orthogonal()
			var lp := mid + tn * (segs_w[i] * 0.5 + 1.0) * (1.0 if hh < 0.4 else -1.0)
			if edge_fn.is_valid() and bool(edge_fn.call(lp)):
				continue
			_obj("lamp", o, lp, 0.0, o.rn, cols, lamps)
	for bp in ([] if no_base_fires else bonfires):
		var bv: Vector2 = bp
		if edge_fn.is_valid() and bool(edge_fn.call(bv)):
			continue
		if bv.x >= x0 and bv.x < x0 + CHS and bv.y >= z0 and bv.y < z0 + CHS:
			_obj("pyre", o, bv, 0.0, o.rn, cols, lamps)
			for q in 5:
				var a := TAU * q / 5.0
				o.rock(Vector3(bv.x + cos(a) * 1.0, 0.18, bv.y + sin(a) * 1.0), Vector3(0.5, 0.36, 0.5), Color(0.22, 0.22, 0.24), 0.14, 0.4, a)
	for mg in megas:
		var mp: Vector2 = mg[1]
		if mp.x >= x0 and mp.x < x0 + CHS and mp.y >= z0 and mp.y < z0 + CHS:
			var c0 := cols.size()
			_obj(str(mg[0]), o, mp, float(mg[2]), o.rn, cols, lamps)
			mega_cols[str(mp)] = {"c": mp, "r": W3DStructs.radius(str(mg[0])), "cols": cols.slice(c0)}
	if j.has("registro"):
		_cuoci_pezzi(j)
	# togliere un oggetto rotto dal blocco senza rigenerarlo e' possibile solo se gli indici dei pezzi restano quelli giusti:
	# niente cancellazioni dell'editor ne' blocchi che si stanno cuocendo (cio' che distruggono ufo e auto: W3DVivo)
	var slice_ok := not j.has("registro") and ed_erase.is_empty()
	_cut_pieces(o, cols, lamps, _door_blockers(j))
	_cotto_liberi(j)          # da qui in poi (modifiche del json dell'editor F12) gli oggetti non vengono dalla scena del blocco
	_ed_apply(j)
	if j.has("registro"):
		_cuoci_scrivi(j)
	if not j.get("gmap_done", false):
		_gmap_fill(j)
	var node := Node3D.new()
	node.name = "C%d_%d" % [k.x, k.y]
	var parts := [["g", false], ["v", false], ["o", true]]
	var ground_mesh: Mesh = null
	var omi: MeshInstance3D = null
	for pt in parts:
		var bld: W3DBuilder = j[pt[0]]
		var kept: Mesh = j.get("gmesh") if pt[0] == "g" else null
		if bld.v.size() == 0 and kept == null:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = kept if kept != null else bld.mesh()
		if pt[0] == "g":
			ground_mesh = mi.mesh
		mi.material_override = mat_ground if (pt[0] == "g" and mat_ground != null) else mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if pt[1] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mi)
		if pt[0] == "o":
			omi = mi
	var fumi: Array = []
	for sp in o.smokes:
		var fumo := _make_smoke(sp)
		node.add_child(fumo)
		fumi.append([sp, fumo])
	if chunks.has(k):
		(chunks[k]["node"] as Node3D).queue_free()    # blocco rigenerato (editor): il vecchio resta visibile fino a questo momento
	vp.add_child(node)
	chunks[k] = {"node": node, "cols": cols, "lamps": lamps, "reg": o.reg, "pieces": o.pieces, "breakables": o.breakables, "gmesh": ground_mesh, "hs": j["hs"],
			"o": o, "omi": omi, "slice": slice_ok and omi != null, "luoghi": o.luoghi, "fumi": fumi}


# ------------------------------------------------------------------ terreno
func _height(p: Vector2, rd: float) -> float:
	if edge_fn.is_valid() and bool(edge_fn.call(p)):
		return -0.5
	return n_h.get_noise_2d(p.x, p.y) * 0.2 * smoothstep(1.4, 3.4, rd)


func _bio_at(p: Vector2) -> int:
	return int(bio_fn.call(p)) if bio_fn.is_valid() else 0


## aspetto del suolo di ogni bioma: tinta di base + disegno (muschio, lettiera, fango, lastricato, neve, lava)
func _bio_pattern(p: Vector2, bio: int, c: Color) -> Color:
	var a := n_soil.get_noise_2d(p.x * 1.3, p.y * 1.3)
	var v := n_veg.get_noise_2d(p.x, p.y)
	var s := n_stain.get_noise_2d(p.x + 400.0, p.y - 300.0)
	var out := c
	match bio:
		1:        # cimitero: terra grigio-blu, muschio e licheni pallidi
			out = Color(0.10, 0.115, 0.15)
			if v > 0.22:
				out = out.lerp(Color(0.085, 0.15, 0.11), 0.7)
			if a > 0.42:
				out = out.lerp(Color(0.2, 0.22, 0.25), 0.6)
		2:        # foresta: sottobosco scuro, lettiera di aghi e muschio
			out = Color(0.055, 0.1, 0.05)
			if a < -0.1:
				out = out.lerp(Color(0.13, 0.09, 0.055), 0.8)
			if v > 0.3:
				out = out.lerp(Color(0.035, 0.15, 0.06), 0.7)
		3:        # palude: fango verdastro e pozze scure
			out = Color(0.055, 0.1, 0.085)
			if a < -0.15:
				out = out.lerp(Color(0.085, 0.065, 0.05), 0.8)
			if s > 0.45 or n_veg2.get_noise_2d(p.x, p.y) > 0.5:
				out = Color(0.03, 0.08, 0.1)
		4:        # cattedrale: altopiano di terra grigia e roccia, erba magra
			out = Color(0.105, 0.095, 0.1).lerp(Color(0.185, 0.178, 0.2), clampf(0.5 + a * 0.9, 0.0, 1.0))
			if v > 0.28:
				out = out.lerp(Color(0.07, 0.11, 0.06), 0.75)
		5:        # vetta: neve con ombre azzurre e chiazze di ghiaccio
			out = Color(0.78, 0.84, 0.91)
			if a < -0.2:
				out = out.lerp(Color(0.6, 0.7, 0.84), 0.7)
			if s > 0.42:
				out = out.lerp(Color(0.5, 0.74, 0.9), 0.7)
		6:        # fonderie: cenere nera, lastroni di roccia e crepe di lava
			out = Color(0.065, 0.055, 0.06)
			if a > 0.3:
				out = out.lerp(Color(0.11, 0.09, 0.095), 0.8)
			if absf(n_h.get_noise_2d(p.x * 1.6 + 70.0, p.y * 1.6)) < 0.045:
				out = Color(0.95, 0.32, 0.06)
	return c.lerp(out, 0.92)


func _rock_col(bio: int) -> Color:
	match bio:
		1:
			return Color(0.2, 0.21, 0.25)
		2:
			return Color(0.13, 0.17, 0.12)
		3:
			return Color(0.12, 0.16, 0.14)
		4:
			return Color(0.36, 0.34, 0.4)
		5:
			return Color(0.6, 0.7, 0.82)
		6:
			return Color(0.065, 0.055, 0.065)
	return Color(0.19, 0.19, 0.21)


const BIO_GROUND := [Color(0, 0, 0, 0), Color(0.10, 0.12, 0.17, 0.55), Color(0.05, 0.12, 0.06, 0.6), Color(0.06, 0.14, 0.12, 0.65),
		Color(0.20, 0.18, 0.25, 0.5), Color(0.50, 0.58, 0.68, 0.75), Color(0.16, 0.06, 0.04, 0.6)]


var river_fn := Callable()      # il mondo di gioco dice dove passa il fiume


func _near_edge(p: Vector2, d: float) -> bool:
	return bool(edge_fn.call(p + Vector2(d, 0))) or bool(edge_fn.call(p - Vector2(d, 0))) or bool(edge_fn.call(p + Vector2(0, d))) or bool(edge_fn.call(p - Vector2(0, d)))


func _ground_col(p: Vector2, rd: float, rw: float) -> Color:
	var flat := mat_ground == null      # col suolo per pixel acqua e riva le disegna lo shader (bordo curvo)
	if flat and edge_fn.is_valid() and not bool(edge_fn.call(p)) and _near_edge(p, 1.3):
		# riva: sabbia scura e ciottoli bagnati
		var sn := n_soil.get_noise_2d(p.x * 3.0, p.y * 3.0) * 0.5 + 0.5
		return Color(0.2, 0.18, 0.15).lerp(Color(0.12, 0.11, 0.1), sn)
	if flat and edge_fn.is_valid() and bool(edge_fn.call(p)):
		# oltre la costa dell'isola: acqua scura
		var wn := n_soil.get_noise_2d(p.x * 2.0, p.y * 2.0) * 0.5 + 0.5
		var wv := sin(p.x * 3.1 + p.y * 1.7) * sin(p.y * 2.3 - p.x * 1.1) * 0.5 + 0.5
		if river_fn.is_valid() and bool(river_fn.call(p)):      # il fiume ferma l'eroe: piu' chiaro del mare, si riconosce subito
			return Color(0.06, 0.17, 0.27).lerp(Color(0.22, 0.45, 0.58), smoothstep(0.35, 0.85, wn * 0.45 + wv * 0.55))
		return Color(0.02, 0.05, 0.08).lerp(Color(0.06, 0.12, 0.17), wn * 0.6 + wv * 0.4)
	var c0 := _ground_col0(p, rd, rw)
	if bio_fn.is_valid() and rd > rw * 0.5 + 0.6:
		# il bioma cambia con un confine netto ma irregolare (deformato dal rumore): niente sfumature
		var wp := Vector2(n_soil.get_noise_2d(p.x * 0.7 + 300.0, p.y * 0.7), n_soil.get_noise_2d(p.x * 0.7, p.y * 0.7 - 300.0)) * 2.2
		var bi2 := clampi(_bio_at(p + wp), 0, 6)
		var bg: Color = BIO_GROUND[bi2]
		if bg.a > 0.0:
			c0 = c0.lerp(Color(bg.r, bg.g, bg.b), bg.a)
		if bi2 > 0:
			c0 = _bio_pattern(p, bi2, c0)
	return c0


func _ground_col0(p: Vector2, rd: float, rw: float) -> Color:
	var a := n_soil.get_noise_2d(p.x, p.y)
	var col := Color(0.115, 0.1, 0.092)
	# macchie di terreno a gradini: bordi netti (come pixel art) invece di sfumature
	var dk := 0.6 if a < -0.42 else (0.3 if a < -0.18 else 0.0)
	if dk > 0.0:
		col = col.lerp(Color(0.06, 0.05, 0.05), dk)
	var lt := 0.4 if a > 0.5 else (0.22 if a > 0.3 else 0.0)
	if lt > 0.0:
		col = col.lerp(Color(0.16, 0.14, 0.12), lt)
	var vg := n_veg.get_noise_2d(p.x, p.y)
	var vl := 0.75 if vg > 0.4 else (0.35 if vg > 0.12 else 0.0)
	if vl > 0.0:
		col = col.lerp(Color(0.08, 0.105, 0.07), vl)
	var st := n_stain.get_noise_2d(p.x + 400.0, p.y - 300.0)
	if st > 0.62:
		col = col.lerp(Color(0.11, 0.05, 0.045), 0.3)
	# sentiero: bordo netto leggermente irregolare, con un orlo scuro definito
	var edge := rw * 0.5
	var wob := n_soil.get_noise_2d(p.x * 5.0 + 90.0, p.y * 5.0) * 0.09
	if rd < edge + wob:
		var tone := n_soil.get_noise_2d(p.x * 8.0, p.y * 8.0)
		col = Color(0.185, 0.16, 0.14) if tone > 0.15 else (Color(0.15, 0.13, 0.115) if tone < -0.25 else Color(0.17, 0.15, 0.135))
	elif rd < edge + wob + 0.12:
		col = col.lerp(Color(0.045, 0.04, 0.036), 0.65)
	return col


func _edge_col(g: W3DBuilder, sub: Array, px: float, pz: float) -> Color:
	var pp := Vector2(px, pz)
	var rd := _road_dist_sub(pp, sub)
	var col := _ground_col(pp, rd.x, rd.y)
	var ed := rd.x - rd.y * 0.5
	var bump := clampf(1.0 - absf(ed - 0.1) / 0.28, 0.0, 1.0)
	col = Color(col.r * (1.0 - 0.35 * bump), col.g * (1.0 - 0.35 * bump), col.b * (1.0 - 0.35 * bump), col.a)
	return g.shade(col, 0.06)


func _hbil(h00: float, h10: float, h11: float, h01: float, u: float, w: float) -> float:
	return lerpf(lerpf(h00, h10, u), lerpf(h01, h11, u), w)


func _ground_rows(j: Dictionary, r0: int, r1: int) -> void:
	var g: W3DBuilder = j["g"]
	var sub: Array = j["sub"]
	var hs: Array = j["hs"]
	var x0: float = j["x0"]
	var z0: float = j["z0"]
	var n := int(CHS / GS)
	var rrow: Array = []
	rrow.resize(n)
	for jj in range(r0, r1):
		for ii in n:
			var p := Vector2(x0 + (ii + 0.5) * GS, z0 + (jj + 0.5) * GS)
			# distanza dalla strada calcolata a blocchi 2x2 (varia lentamente): molto piu' veloce
			if (jj & 1) == 0 and (ii & 1) == 0:
				var pc := Vector2(x0 + (ii + 1.0) * GS, z0 + (jj + 1.0) * GS)
				rrow[ii] = _road_dist_sub(pc, sub)
			elif (ii & 1) == 1:
				rrow[ii] = rrow[ii - 1]
			var rdv: Vector2 = rrow[ii]
			# il colore base non conosce i sentieri: li disegna lo shader per pixel (bordo netto e curvo)
			var col: Color = _ground_col(p, 99.0, 2.0) if mat_ground == null else Color.WHITE      # col suolo per pixel i colori li fa tutti lo shader
			var h00: float = hs[jj * (n + 1) + ii]
			var h10: float = hs[jj * (n + 1) + ii + 1]
			var h11: float = hs[(jj + 1) * (n + 1) + ii + 1]
			var h01: float = hs[(jj + 1) * (n + 1) + ii]
			var a := Vector3(x0 + ii * GS, h00, z0 + jj * GS)
			var b := Vector3(x0 + (ii + 1) * GS, h10, z0 + jj * GS)
			var d := Vector3(x0 + (ii + 1) * GS, h11, z0 + (jj + 1) * GS)
			var e := Vector3(x0 + ii * GS, h01, z0 + (jj + 1) * GS)
			if (ii + jj) % 2 == 0:
				g.tri(a, b, d, g.shade(col, 0.04))
				g.tri(a, d, e, g.shade(col, 0.04))
			else:
				g.tri(a, b, e, g.shade(col, 0.04))
				g.tri(b, d, e, g.shade(col, 0.04))
			# ciottoli della strada principale: un sasso piatto per cella
			if mat_ground == null and rdv.x < rdv.y * 0.5 + 0.1 and rdv.y > 2.3 and (p.length() < 130.0 or grid_road_fn.is_valid()) and g.rn.randf() < 0.92 and not (edge_fn.is_valid() and bool(edge_fn.call(p))):
				var sp := Vector3(p.x + g.rn.randf_range(-0.1, 0.1), _height(p, 3.0) + 0.03, p.y + g.rn.randf_range(-0.15, 0.15))
				# ciottolo: un rombo piatto (2 triangoli) invece di un sasso intero
				var cw := g.rn.randf_range(0.12, 0.2)
				var cd := g.rn.randf_range(0.1, 0.18)
				var cy := g.rn.randf() * TAU
				var cx := Vector3(cos(cy) * cw, 0.0, sin(cy) * cw)
				var cz := Vector3(-sin(cy) * cd, 0.0, cos(cy) * cd)
				var ccol := g.shade(Color(0.19, 0.19, 0.2), 0.25)
				g.quad(sp - cx - cz, sp + cx - cz, sp + cx + cz, sp - cx + cz, ccol)


var pestato := Vector3.ZERO      # x, z, raggio: davanti al fienile, dove la cutscene del rampino ha la camera a terra, niente ciuffi alti


## erba secca: ciuffi di lame lungo un campo di densita', piu' fitti e alti dove l'erba e' folta
func _grass(j: Dictionary, half: int, part: int) -> void:
	var v: W3DBuilder = j["v"]
	var sub: Array = j["sub"]
	var x0: float = j["x0"]
	var z0: float = j["z0"]
	var st := 0.55
	var n := int(CHS / st)
	var rows := n / 2
	var r0 := half * rows
	for jj in range(r0 + rows * part / 3, r0 + rows * (part + 1) / 3):
		for ii in n:
			var p := Vector2(x0 + (ii + v.rn.randf()) * st, z0 + (jj + v.rn.randf()) * st)
			var rdv := _road_dist_sub(p, sub)
			var rdd: float = rdv.x - rdv.y * 0.5
			if rdd < 0.3 or _in_mezzo_acqua(p):
				continue
			var vg := n_veg.get_noise_2d(p.x, p.y) * 0.5 + 0.5
			var dens := smoothstep(0.32, 0.78, vg + n_veg2.get_noise_2d(p.x, p.y) * 0.12)
			dens *= smoothstep(0.3, 2.2, rdd)
			dens *= [1.0, 0.85, 1.25, 1.4, 0.15, 0.4, 0.1][clampi(_bio_at(p), 0, 6)]
			if v.rn.randf() > dens or p.distance_squared_to(Vector2(pestato.x, pestato.y)) < pestato.z * pestato.z:
				continue
			_tuft(v, Vector3(p.x, _height(p, 3.0), p.y), dens, n_veg2.get_noise_2d(p.x + 50.0, p.y) * 0.5 + 0.5)


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _tuft(o: W3DBuilder, p: Vector3, dens: float, tone: float) -> void:
	var n0 := o.v.size()
	_tuft_d(o, p, dens, tone)
	o.segna_disegno(n0)


func _tuft_d(o: W3DBuilder, p: Vector3, dens: float, tone: float) -> void:
	var pal := [Color(0.07, 0.10, 0.055), Color(0.10, 0.13, 0.07), Color(0.17, 0.15, 0.09), Color(0.13, 0.09, 0.06), Color(0.09, 0.11, 0.10), Color(0.20, 0.17, 0.10)]
	var tb := _bio_at(Vector2(p.x, p.z)) if bio_fn.is_valid() else 0
	if tb == 1:
		pal = [Color(0.10, 0.13, 0.13), Color(0.14, 0.17, 0.15), Color(0.2, 0.2, 0.2), Color(0.08, 0.1, 0.12), Color(0.16, 0.18, 0.2), Color(0.12, 0.14, 0.1)]
	elif tb == 2:
		pal = [Color(0.04, 0.12, 0.05), Color(0.06, 0.17, 0.07), Color(0.10, 0.2, 0.08), Color(0.05, 0.1, 0.06), Color(0.08, 0.15, 0.09), Color(0.12, 0.2, 0.1)]
	elif tb == 3:
		pal = [Color(0.05, 0.14, 0.10), Color(0.08, 0.18, 0.13), Color(0.12, 0.22, 0.12), Color(0.06, 0.1, 0.09), Color(0.1, 0.2, 0.16), Color(0.16, 0.24, 0.12)]
	elif tb == 5:
		pal = [Color(0.6, 0.7, 0.8), Color(0.7, 0.78, 0.86), Color(0.5, 0.62, 0.74), Color(0.8, 0.86, 0.9), Color(0.55, 0.7, 0.8), Color(0.65, 0.75, 0.85)]
	elif tb == 6:
		pal = [Color(0.2, 0.08, 0.05), Color(0.28, 0.1, 0.06), Color(0.14, 0.07, 0.06), Color(0.3, 0.16, 0.08), Color(0.18, 0.1, 0.1), Color(0.35, 0.12, 0.06)]
	var i0 := int(tone * 5.99)
	var col: Color = (pal[i0] as Color).lerp(pal[(i0 + 1 + o.rn.randi() % 2) % 6], o.rn.randf_range(0.0, 0.6))
	col.a = 0.9
	var nb := 3 + int(dens * 2.5)
	var h0 := lerpf(0.4, 1.1, dens) * o.rn.randf_range(0.65, 1.3)
	var lean := o.rn.randf() * TAU
	for i in nb:
		var a := lean + o.rn.randf_range(-1.2, 1.2) + i * 2.1
		var dir := Vector3(cos(a), 0, sin(a))
		var side := dir.cross(Vector3.UP) * 0.075
		var hgt := h0 * o.rn.randf_range(0.6, 1.1)
		o.tri(p - side, p + side, p + dir * (0.1 + hgt * 0.35) + Vector3(0, hgt, 0), o.shade(col, 0.3))


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _bone(o: W3DBuilder, p: Vector3) -> void:
	var n0 := o.v.size()
	_bone_d(o, p)
	o.segna_disegno(n0)


func _bone_d(o: W3DBuilder, p: Vector3) -> void:
	var yaw := o.rn.randf() * TAU
	o.box(Transform3D(Basis(Vector3.UP, yaw), p), Vector3(0.5, 0.07, 0.09), Color(0.62, 0.59, 0.5), 0.1)
	if o.rn.randf() < 0.4:
		o.rock(p + Vector3(0.3, 0.1, 0.1), Vector3(0.2, 0.2, 0.2), Color(0.66, 0.63, 0.55), 0.08, 0.2, yaw)


func _clear_at(p: Vector2, r: float) -> bool:
	for cp in clear_pts:
		var cv: Vector3 = cp
		if p.distance_to(Vector2(cv.x, cv.y)) < cv.z + r:
			return true
	return false


func _free(p: Vector2, r: float, cols: Array) -> bool:
	if not clear_pts.is_empty() and _clear_at(p, r):
		return false
	if edge_fn.is_valid() and bool(edge_fn.call(p)):
		return false
	for cl in cols:
		if cl[0] == "c":
			if p.distance_to(cl[1]) < cl[2] + r:
				return false
		else:
			var c: Vector2 = cl[1]
			var half: Vector2 = cl[2]
			var yw: float = cl[3]
			var dx := p.x - c.x
			var dz := p.y - c.y
			var lx := dx * cos(yw) - dz * sin(yw)
			var lz := dx * sin(yw) + dz * cos(yw)
			if absf(lx) < half.x + r and absf(lz) < half.y + r:
				return false
	return true


## sassi, cespugli e alberi morti secondo campi di densita': a gruppi, mai isolati a caso
func _big_things(j: Dictionary) -> void:
	var o: W3DBuilder = j["o"]
	var v: W3DBuilder = j["v"]
	var sub: Array = j["sub"]
	var cols: Array = j["cols"]
	var x0: float = j["x0"]
	var z0: float = j["z0"]
	var rr: RandomNumberGenerator = o.rn
	var st := 1.25
	for jj in int(CHS / st):
		for ii in int(CHS / st):
			var p := Vector2(x0 + (ii + rr.randf()) * st, z0 + (jj + rr.randf()) * st)
			var rf := n_rock.get_noise_2d(p.x, p.y) * 0.5 + 0.5
			if rf < 0.5 or rr.randf() > (rf - 0.45) * 1.4:
				continue
			var rdv := _road_dist_sub(p, sub)
			if rdv.x - rdv.y * 0.5 < 0.5 or _in_mezzo_acqua(p):
				continue
			v.rock(Vector3(p.x, 0.07, p.y), Vector3(rr.randf_range(0.14, 0.4), rr.randf_range(0.1, 0.24), rr.randf_range(0.14, 0.4)), _rock_col(_bio_at(p)).lerp(Color.WHITE, 0.05), 0.14, 0.4, rr.randf() * TAU)
	st = 5.5
	for jj in int(ceil(CHS / st)):
		for ii in int(ceil(CHS / st)):
			var p2 := Vector2(x0 + (ii + rr.randf()) * st, z0 + (jj + rr.randf()) * st)
			var rf2 := n_rock.get_noise_2d(p2.x, p2.y) * 0.5 + 0.5
			if rf2 < 0.55 or rr.randf() > (rf2 - 0.5) * 2.2:
				continue
			var rdv2 := _road_dist_sub(p2, sub)
			if rdv2.x - rdv2.y * 0.5 < 2.2 or not _free(p2, 1.4, cols) or _in_mezzo_acqua(p2):
				continue
			var s := rr.randf_range(0.9, 2.1)
			var rc2 := _rock_col(_bio_at(p2))
			var rock_mk := _mark(o, cols, [])
			if OggettiScene.metti(o, "masso", Transform3D(Basis.from_scale(Vector3(s, s, s)), Vector3(p2.x, 0.0, p2.y)), p2, rr, cols, [], true, Color(rc2.r * 2.0, rc2.g * 2.0, rc2.b * 2.0)):
				_solid("rock", p2, rock_mk, o, cols, [], s * 0.75)
				continue
			o.rock(Vector3(p2.x, s * 0.4, p2.y), Vector3(s * 1.3, s * 0.85, s * 1.1), rc2, 0.14, 0.45, rr.randf() * TAU)
			cols.append(["c", p2, s * 0.62])
			for q in rr.randi_range(3, 7):
				var a := rr.randf() * TAU
				var rad2 := s * rr.randf_range(0.8, 1.7)
				o.rock(Vector3(p2.x + cos(a) * rad2, 0.1, p2.y + sin(a) * rad2), Vector3(rr.randf_range(0.18, 0.5), rr.randf_range(0.14, 0.3), rr.randf_range(0.18, 0.5)), rc2.lerp(Color.WHITE, 0.04), 0.14, 0.45, rr.randf() * TAU)
			_solid("rock", p2, rock_mk, o, cols, [], s * 0.75)
	st = 3.0
	for jj in int(CHS / st):
		for ii in int(CHS / st):
			var p3 := Vector2(x0 + (ii + rr.randf()) * st, z0 + (jj + rr.randf()) * st)
			var sf := n_shrub.get_noise_2d(p3.x, p3.y) * 0.5 + 0.5
			if sf < 0.5 or rr.randf() > (sf - 0.42) * 2.4:
				continue
			var rdv3 := _road_dist_sub(p3, sub)
			if rdv3.x - rdv3.y * 0.5 < 1.8 or not _free(p3, 0.9, cols):
				continue
			var bb := _bio_at(p3)
			if bb == 3 and rr.randf() < 0.6:
				_obj("reed_clump", o, p3, rr.randf() * TAU, rr, cols, [])
			elif bb == 4 or bb == 6 or bb == 5:
				continue
			else:
				_bush(o, p3, rr, cols)
	st = 7.0
	for jj in int(ceil(CHS / st)):
		for ii in int(ceil(CHS / st)):
			var p4 := Vector2(x0 + (ii + rr.randf()) * st, z0 + (jj + rr.randf()) * st)
			var core := clampf(1.0 - p4.length() / 150.0, 0.0, 1.0)
			var tf := n_tree.get_noise_2d(p4.x, p4.y) * 0.5 + 0.5
			var tb := _bio_at(p4)
			var dmul: float = [1.0, 0.45, 2.3, 0.95, 0.12, 0.95, 0.3][clampi(tb, 0, 6)]
			if rr.randf() > (0.15 + 0.7 * (1.0 - core)) * smoothstep(0.25, 0.6, tf) * dmul:
				continue
			var rdv4 := _road_dist_sub(p4, sub)
			if rdv4.x - rdv4.y * 0.5 < 2.4 or not _free(p4, 1.0, cols):
				continue
			var tkind := "tree"
			var tr := rr.randf()
			match tb:
				2:      # foresta fitta e rigogliosa: querce dalla chioma larga, pini appuntiti, cipressi, qualche albero morto
					tkind = "oak" if tr < 0.42 else ("pine" if tr < 0.78 else ("cypress" if tr < 0.9 else "tree"))
				3:      # palude: salici, mangrovie, alberi spogli
					tkind = "willow" if tr < 0.4 else ("mangrove" if tr < 0.72 else "tree")
				4:      # cattedrale: solo qualche cipresso, come in un giardino abbandonato
					tkind = "cypress"
				5:      # vetta: pini innevati, ogni tanto un albero spoglio
					tkind = "snow_pine" if tr < 0.85 else "tree"
				6:      # fonderie: tronchi carbonizzati
					tkind = "charred_tree"
			_obj(tkind, o, p4, rr.randf() * TAU, rr, cols, [])
			if tb <= 3:
				for q in rr.randi_range(0, 2):
					var a2 := rr.randf() * TAU
					var q2 := p4 + Vector2.from_angle(a2) * rr.randf_range(1.3, 2.6)
					if _free(q2, 0.6, cols):
						_bush(o, q2, rr, cols)
				if rr.randf() < 0.4:
					_fallen_log(o, p4 + Vector2.from_angle(rr.randf() * TAU) * rr.randf_range(2.0, 3.4), rr)
	# elementi tipici dove gli alberi mancano: rovine di marmo, guglie di basalto, blocchi di ghiaccio, pozze di fango
	st = 9.0
	for jj in int(ceil(CHS / st)):
		for ii in int(ceil(CHS / st)):
			var pf := Vector2(x0 + (ii + rr.randf()) * st, z0 + (jj + rr.randf()) * st)
			var fb := _bio_at(pf)
			var fkind := ""
			var fch := 0.0
			match fb:
				3:
					fkind = "mud_pool"
					fch = 0.35
				4:
					fkind = "marble_rubble"
					fch = 0.45
				5:
					fkind = "ice_boulder"
					fch = 0.3
				6:
					fkind = "basalt_spire" if rr.randf() < 0.6 else "ash_mound"
					fch = 0.5
			if fkind == "" or rr.randf() > fch:
				continue
			var rdv5 := _road_dist_sub(pf, sub)
			if rdv5.x - rdv5.y * 0.5 < 2.6 or not _free(pf, 1.8, cols):
				continue
			_obj(fkind, o, pf, rr.randf() * TAU, rr, cols, [])
	for q in 6:
		var pb := Vector2(x0 + rr.randf() * CHS, z0 + rr.randf() * CHS)
		if n_stain.get_noise_2d(pb.x + 400.0, pb.y - 300.0) > 0.42:
			_bone(v, Vector3(pb.x, 0.05, pb.y))


## dalle scene di Godot (scenes/oggetti/cespuglio/, OggettiScene); senza scene, dal codice
func _bush(o: W3DBuilder, p: Vector2, r: RandomNumberGenerator, cols: Array) -> void:
	var mk := _mark(o, cols, [])
	if OggettiScene.metti(o, "cespuglio", Transform3D(Basis.IDENTITY, Vector3(p.x, 0.0, p.y)), p, r, cols):
		_solid("bush", p, mk, o, cols, [], 0.8)
		return
	_bush_codice(o, p, r, cols)


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno. Serve a fare varianti nuove
func _bush_codice(o: W3DBuilder, p: Vector2, r: RandomNumberGenerator, cols: Array) -> void:
	var n0 := o.v.size()
	_bush_d(o, p, r, cols)
	o.segna_disegno(n0)


func _bush_d(o: W3DBuilder, p: Vector2, r: RandomNumberGenerator, cols: Array) -> void:
	# cespuglio disegnato (5 dic): poche palle di foglie tonde, basse, e qualche rametto storto che ne esce
	var mk := _mark(o, cols, [])
	var dry := r.randf() < 0.45
	var base := Color(0.20, 0.17, 0.10) if dry else Color(0.10, 0.15, 0.085)
	for i in r.randi_range(3, 5):
		var q := p + Vector2(r.randf_range(-0.6, 0.6), r.randf_range(-0.6, 0.6))
		var s := r.randf_range(0.55, 0.9)
		o.parte("foglie")
		o.palla(Vector3(q.x, s * 0.5, q.y), Vector3(s * 0.95, s * 0.72, s * 0.95), base.lerp(base.lightened(0.3), r.randf() * 0.5), 7, 4, 0.06)
	for i in 3:
		var a := r.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		o.parte("rametto")
		o.tubo([Vector3(p.x, 0.3, p.y), Vector3(p.x, 0.75, p.y) + d * 0.5, Vector3(p.x, 1.05 + r.randf() * 0.3, p.y) + d * 0.95], [0.04, 0.03, 0.0], 3, Color(0.2, 0.15, 0.1), 0.1)
	if r.randf() < 0.5:
		cols.append(["c", p, 0.55])
	_solid("bush", p, mk, o, cols, [], 0.8)


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _fallen_log(o: W3DBuilder, p: Vector2, r: RandomNumberGenerator) -> void:
	if _scena("tronco_caduto", o, p, 0.0, r, [], [], true, "log", 1.0):
		return
	var n0 := o.v.size()
	_fallen_log_d(o, p, r)
	o.segna_disegno(n0)


func _fallen_log_d(o: W3DBuilder, p: Vector2, r: RandomNumberGenerator) -> void:
	var t := Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.FORWARD, PI * 0.5), Vector3(p.x, 0.22, p.y))
	var mk := _mark(o, [], [])
	o.cyl(t, 0.24, 0.17, r.randf_range(1.8, 3.2), 5, Color(0.16, 0.115, 0.09), 0.14)
	_solid("log", p, mk, o, [], [], 1.0)


# ------------------------------------------------------------------ lotti
## piano di un lotto (stesso risultato ovunque venga chiesto): tipo, orientamento rispetto alla strada
func _plan(ix: int, iz: int) -> Dictionary:
	var key := Vector2i(ix, iz)
	if plans.has(key):
		return plans[key]
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector3i(ix, iz, seed_v * 7 + 3))
	var cp := Vector2((ix + 0.5 + r.randf_range(-0.12, 0.12)) * LC, (iz + 0.5 + r.randf_range(-0.12, 0.12)) * LC)
	var rn_ := _road_near(cp)
	var d: float = rn_["d"]
	var rw: float = rn_["w"]
	var core := clampf(1.0 - cp.length() / 150.0, 0.0, 1.0)
	var roll := r.randf()
	var kind := "wild"
	if d < rw * 0.5 + 2.0:
		kind = "road"
	elif _zone_grave(floori(float(ix) / 3.0), floori(float(iz) / 3.0)):
		kind = "grave"
	elif d < rw * 0.5 + 3.4:
		kind = "edge"
	elif d < 11.5 and roll < 0.1 + 0.9 * core:
		kind = "house"
	elif d < 14.0 and roll < 0.62 + 0.2 * core:
		kind = "yard"
	var pl := {"cp": cp, "d": d, "rw": rw, "kind": kind, "seed": r.randi(), "road": rn_, "core": core}
	plans[key] = pl
	return pl


func _zone_grave(gx: int, gz: int) -> bool:
	var key := Vector2i(gx, gz)
	if zones.has(key):
		return zones[key]
	var h := fposmod(sin(float(gx) * 12.9898 + float(gz) * 78.233 + float(seed_v)) * 43758.5453, 1.0)
	var res := false
	var gthr := 0.13
	if bio_fn.is_valid() and _bio_at(Vector2((gx * 3 + 1.5) * LC, (gz * 3 + 1.5) * LC)) == 1:
		gthr = 0.55
	if few_graves:
		gthr *= 0.45
	if h < gthr:
		var ctr := Vector2((gx * 3 + 1.5) * LC, (gz * 3 + 1.5) * LC)
		res = float(_road_near(ctr)["d"]) > 13.0
	zones[key] = res
	return res


func _lot(j: Dictionary, ix: int, iz: int) -> void:
	var o: W3DBuilder = j["o"]
	var cols: Array = j["cols"]
	var lamps: Array = j["lamps"]
	var pl := _plan(ix, iz)
	var r := RandomNumberGenerator.new()
	r.seed = int(pl["seed"])
	o.rn.seed = r.randi()
	var cp: Vector2 = pl["cp"]
	var kind: String = pl["kind"]
	if kind != "road" and not clear_pts.is_empty() and _clear_at(cp, 3.0):
		return
	if edge_fn.is_valid() and bool(edge_fn.call(cp)):
		return
	if edge_fn.is_valid() and kind != "road":
		var wdr := _water_dir(cp)
		if wdr.z > 0.0 and r.randf() < 0.55 and _water_wide(cp, wdr):
			_pier(o, cp, wdr, r, cols, lamps)
	if no_base_houses and kind == "house":
		kind = "yard"
	var rn_: Dictionary = pl["road"]
	var tan_: Vector2 = rn_["tan"]
	var toward: Vector2 = (rn_["nearest"] - cp).normalized()
	if kind == "house":
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				if dx == 0 and dz == 0:
					continue
				var np := _plan(ix + dx, iz + dz)
				if np["kind"] == "house" and hash(Vector2i(ix + dx, iz + dz)) < hash(Vector2i(ix, iz)) and cp.distance_to(np["cp"]) < 7.6:
					kind = "yard"
		if kind == "house":
			var yaw := atan2(-toward.y, toward.x) + r.randf_range(-0.2, 0.2)
			_obj("house", o, cp, yaw, r, cols, lamps)
			return
	match kind:
		"edge":
			_roadside(o, cp, tan_, toward, r, cols, float(pl["rw"]))
		"yard":
			_yard(o, cp, tan_, toward, r, cols, float(pl["core"]))
		"grave":
			_grave_lot(o, ix, iz, r, cols, lamps)
		"wild":
			# strutture e meraviglie naturali del bioma, isolate: sempre qualcosa di nuovo da scoprire
			var sr := RandomNumberGenerator.new()
			sr.seed = hash(Vector3i(ix, iz, seed_v + 99))
			if sr.randf() < 0.045 and float(pl["d"]) > 10.0:
				var nk := W3DStructs.pick(_bio_at(cp), sr)
				if nk != "" and _free(cp, W3DStructs.radius(nk), cols):
					_obj(nk, o, cp, sr.randf() * TAU, r, cols, lamps)
					return
			var roll := r.randf()
			if roll > 0.985:
				_obj("gallows", o, cp, 0.0, r, cols, lamps)
			elif roll > 0.955:
				_obj("pyre", o, cp, 0.0, r, cols, lamps)
			elif roll > 0.9:
				if not _nel_paese(cp):
					_obj("ruin", o, cp, 0.0, r, cols, lamps)


func _offset_from_road(p: Vector2, dist: float) -> Vector2:
	var rn_ := _road_near(p)
	var nr: Vector2 = rn_["nearest"]
	return nr + (p - nr).normalized() * dist


func _roadside(o: W3DBuilder, cp: Vector2, tan_: Vector2, toward: Vector2, r: RandomNumberGenerator, cols: Array, rw: float) -> void:
	var yaw := atan2(-tan_.y, tan_.x)
	var roll := r.randf()
	if roll < 0.35:
		var fa := _offset_from_road(cp - tan_ * 3.4, rw * 0.5 + 2.1)
		var fb := _offset_from_road(cp + tan_ * 3.4, rw * 0.5 + 2.1)
		_fence_run(o, fa, fb, r, cols, false)
	elif roll < 0.55:
		_cart(o, cp, yaw + r.randf_range(-0.2, 0.2), r, cols)
	elif roll < 0.7:
		_bench(o, cp, yaw, r, cols)
	elif roll < 0.85:
		for i in r.randi_range(2, 4):
			var q := cp + tan_ * (i * 0.9 - 1.2) + toward * r.randf_range(-0.3, 0.3)
			if r.randf() < 0.55:
				_obj("barrel", o, q, 0.0, r, cols, [])
			else:
				_obj("crate", o, q, 0.0, r, cols, [])
	else:
		_sign(o, cp, yaw, r, cols)



## campo di grano: file di spighe dorate su terra arata, con staccionata e spaventapasseri
## direzione (e distanza) dell'acqua piu' vicina entro 7 unita'; Vector3(dx, dz, dist) oppure z = -1 se non c'e'
func _water_dir(cp: Vector2) -> Vector3:
	var best := Vector3(0, 0, -1)
	var bd := 99.0
	for k in 12:
		var a := TAU * k / 12.0
		var dv := Vector2(cos(a), sin(a))
		for dist in [1.5, 2.5, 3.5, 4.5, 5.5, 6.5]:
			if bool(edge_fn.call(cp + dv * dist)):
				if dist < bd:
					bd = dist
					best = Vector3(dv.x, dv.y, dist)
				break
	return best


## un costruttore a perdere che tira gli stessi numeri a caso di quello vero
func _a_vuoto(o: W3DBuilder) -> W3DBuilder:
	var b := W3DBuilder.new()
	b.rn = o.rn
	return b


## molo di assi con pali, lanterna in fondo e una barca ormeggiata
func _pier(o: W3DBuilder, cp: Vector2, wd: Vector3, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	pier_n += 1
	if OS.get_cmdline_user_args().has("--hold"):
		print("PIER ", cp)
	if first_pier.x < -9000.0 or cp.length() < first_pier.length():
		first_pier = cp
	var dv := Vector2(wd.x, wd.y)
	var sp := cp + dv * maxf(wd.z - 0.9, 0.0)
	var ang := -atan2(dv.y, dv.x)
	var t := Transform3D(Basis(Vector3.UP, ang), Vector3(sp.x, 0, sp.y))
	var ln := r.randf_range(4.5, 6.5)
	var wood := Color(0.26, 0.17, 0.1)
	var vero := o
	if RovineVere.nuova:
		o = _a_vuoto(o)
	var n := int((ln + 1.8) / 0.38)
	for i in n:
		var x := -1.8 + i * 0.38
		o.box(t * Transform3D(Basis.IDENTITY, Vector3(x, 0.1, 0)), Vector3(0.34, 0.07, 1.25), wood.lerp(Color(0.34, 0.22, 0.12), r.randf()), 0.1, 8)
	for sz in [-1, 1]:
		o.box(t * Transform3D(Basis.IDENTITY, Vector3(ln * 0.5 - 0.9, 0.04, sz * 0.58)), Vector3(ln + 1.8, 0.08, 0.1), Color(0.18, 0.11, 0.07), 0.08, 8)
		for q in range(1, 4):
			o.cyl(t * Transform3D(Basis.IDENTITY, Vector3(q * ln / 3.5, -0.7, sz * 0.58)), 0.1, 0.09, 0.95, 5, Color(0.15, 0.1, 0.07), 0.1)
	var lpv: Vector3 = t * Vector3(ln, 0.0, -0.55)
	o.cyl(t * Transform3D(Basis.IDENTITY, Vector3(ln, 0.1, -0.55)), 0.06, 0.05, 1.3, 5, Color(0.14, 0.1, 0.07), 0.08)
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(ln, 1.5, -0.55)), Vector3(0.24, 0.3, 0.24), Color(0.95, 0.8, 0.6, 0.15), 0.0, 8)
	lamps.append(Vector4(lpv.x, 1.6, lpv.z, 1.1))
	var side := 1.0 if r.randf() < 0.5 else -1.0
	var bt := t * Transform3D(Basis(Vector3.UP, r.randf_range(-0.1, 0.1)), Vector3(ln * 0.55, -0.3, side * 1.45))
	o.box(bt * Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0)), Vector3(2.3, 0.28, 0.95), Color(0.22, 0.14, 0.09), 0.1, 8)
	o.box(bt * Transform3D(Basis.IDENTITY, Vector3(0, 0.26, 0.4)), Vector3(2.1, 0.12, 0.1), Color(0.3, 0.2, 0.12), 0.08, 8)
	o.box(bt * Transform3D(Basis.IDENTITY, Vector3(0, 0.26, -0.4)), Vector3(2.1, 0.12, 0.1), Color(0.3, 0.2, 0.12), 0.08, 8)
	o.box(bt * Transform3D(Basis.IDENTITY, Vector3(1.2, 0.2, 0.0)), Vector3(0.1, 0.1, 0.8), Color(0.3, 0.2, 0.12), 0.08, 8)
	o.box(bt * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.16, 0.0)), Vector3(1.5, 0.05, 0.7), Color(0.1, 0.07, 0.05), 0.0, 8)
	o.shard(bt * Vector3(-0.8, 0.1, 0.0), bt * Vector3(-1.5, 0.35, 0.0), 0.2, 0.05, Color(0.22, 0.14, 0.09), 0.3, 0.05, 0.03)
	o.shard(bt * Vector3(1.0, 0.1, 0.0), bt * Vector3(1.7, 0.45, 0.0), 0.2, 0.04, Color(0.22, 0.14, 0.09), 0.3, 0.05, 0.03)
	o = vero
	if RovineVere.nuova:
		var np := o.v.size()
		NaturaGotica.posa("pontile", o, t * Transform3D(Basis.from_scale(Vector3((ln + 1.8) / 7.3, 1.0, 1.0)), Vector3((ln + 1.8) / 7.3 * 1.8 - 1.8, 0.0, 0.0)), pier_n)
		NaturaGotica.posa("barca", o, bt * Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0)), pier_n)
		o.segna_disegno(np)
	for k in 6:
		var qp := sp + Vector2(-dv.y, dv.x) * r.randf_range(-3.5, 3.5) - dv * r.randf_range(0.3, 1.2)
		if bool(edge_fn.call(qp)):
			continue
		for j in 4:
			var b0 := Vector3(qp.x + r.randf_range(-0.15, 0.15), 0.0, qp.y + r.randf_range(-0.15, 0.15))
			o.shard(b0, b0 + Vector3(r.randf_range(-0.1, 0.1), r.randf_range(0.5, 0.9), r.randf_range(-0.1, 0.1)), 0.06, 0.01, Color(0.12, 0.2, 0.1).lerp(Color(0.25, 0.25, 0.12), r.randf()), 0.3, 0.1, 0.05)


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _wheat_field(o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array) -> void:
	var n0 := o.v.size()
	_wheat_field_d(o, p, yaw, r, cols)
	o.segna_disegno(n0)


func _wheat_field_d(o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array) -> void:
	field_n += 1
	if field_n == 1:
		first_field = p
	if field_n == 1 and OS.get_cmdline_user_args().has("--hold"):
		print("FIELD at ", p, " off=", house_doors.size())
	var w := r.randf_range(5.2, 6.6)
	var d := r.randf_range(4.2, 5.4)
	var t := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, 0, p.y))
	var rows := int(d / 0.5)
	var crop_mk := _mark(o, cols, [])
	var vero := o
	if RovineVere.nuova:      # il grano marcio della grafica nuova; il vecchio si costruisce a vuoto, cosi' i numeri a caso restano gli stessi
		NaturaGotica.posa("solchi", o, t * Transform3D(Basis.from_scale(Vector3(w / 6.0, 1.0, d / 4.8)), Vector3.ZERO), field_n)
		o = _a_vuoto(o)
	for i in rows:
		var z := -d * 0.5 + (i + 0.5) * 0.5
		o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.02, z)), Vector3(w, 0.05, 0.3), Color(0.12, 0.085, 0.055), 0.12, 8)
		var n := int(w / 0.3)
		for j in n:
			var x := -w * 0.5 + (j + r.randf()) * 0.3
			var base: Vector3 = t * Vector3(x, 0.0, z + r.randf_range(-0.05, 0.05))
			var tip: Vector3 = t * Vector3(x + r.randf_range(-0.08, 0.08), 0.65 + r.randf() * 0.4, z + r.randf_range(-0.08, 0.08))
			var wc := Color(0.66, 0.5, 0.16).lerp(Color(0.82, 0.66, 0.26), r.randf())
			o.shard(base, tip, 0.13, 0.02, wc, 0.35, 0.12, 0.06)
			# la spiga: un grano piu' chiaro in punta
			o.shard(tip - (tip - base) * 0.25, tip + Vector3(0, 0.1, 0), 0.08, 0.015, Color(0.92, 0.76, 0.32), 0.3, 0.05, 0.03)
	o = vero
	_solid("field", p, crop_mk, o, cols, [], 2.6)
	var hx := w * 0.5 + 0.5
	var hz := d * 0.5 + 0.5
	var cs := [Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, hz)]
	var wc2: Array = []
	for c2 in cs:
		var wv: Vector3 = t * Vector3(c2.x, 0, c2.y)
		wc2.append(Vector2(wv.x, wv.z))
	if _fence_ok(p):
		for si in 4:
			_fence_run(o, wc2[si], wc2[(si + 1) % 4], r, cols, si == 1)
	if r.randf() < 0.7:
		_scarecrow(o, p + Vector2(r.randf_range(-1.0, 1.0), r.randf_range(-0.8, 0.8)), r, cols)


## orto: aiuole di cavoli e zucche con un cespuglio di bacche
## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _veg_patch(o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array) -> void:
	var n0 := o.v.size()
	_veg_patch_d(o, p, yaw, r, cols)
	o.segna_disegno(n0)


func _veg_patch_d(o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array) -> void:
	var t := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, 0, p.y))
	var crop_mk := _mark(o, cols, [])
	var vero := o
	if RovineVere.nuova:
		NaturaGotica.posa("orto", o, t, int(absf(p.x * 7.0 + p.y)))
		o = _a_vuoto(o)
	for i in 4:
		var z := -1.6 + i * 1.05
		o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.07, z)), Vector3(4.6, 0.14, 0.7), Color(0.14, 0.09, 0.06), 0.12, 8)
		for j in 7:
			var x := -2.0 + j * 0.66 + r.randf_range(-0.08, 0.08)
			var q: Vector3 = t * Vector3(x, 0.2, z)
			if i % 2 == 0:
				o.blob(q, Vector3(0.24, 0.2, 0.24), Color(0.18, 0.3, 0.12).lerp(Color(0.26, 0.38, 0.16), r.randf()), 6, 3, 0.12, 0.05)
			else:
				o.blob(q + Vector3(0, 0.05, 0), Vector3(0.22, 0.18, 0.22), Color(0.7, 0.32, 0.08).lerp(Color(0.8, 0.45, 0.1), r.randf()), 6, 3, 0.1, 0.04)
	o = vero
	_solid("veg", p, crop_mk, o, cols, [], 2.2)
	var a := cp_corner(t, -2.7, -2.4)
	var b := cp_corner(t, 2.7, -2.4)
	var c := cp_corner(t, 2.7, 2.0)
	var d := cp_corner(t, -2.7, 2.0)
	if _fence_ok(p):
		_fence_run(o, a, b, r, cols, false)
		_fence_run(o, b, c, r, cols, false)
		_fence_run(o, c, d, r, cols, true)
		_fence_run(o, d, a, r, cols, false)


func cp_corner(t: Transform3D, x: float, z: float) -> Vector2:
	var v: Vector3 = t * Vector3(x, 0, z)
	return Vector2(v.x, v.z)


func _yard(o: W3DBuilder, cp: Vector2, tan_: Vector2, toward: Vector2, r: RandomNumberGenerator, cols: Array, core: float) -> void:
	var roll := r.randf()
	var yaw := atan2(-tan_.y, tan_.x)
	# vicino al paese: campi di grano e orti
	if core > 0.12 and roll < 0.34:
		_wheat_field(o, cp, yaw, r, cols)
		return
	if core > 0.12 and roll < 0.46:
		_veg_patch(o, cp, yaw, r, cols)
		return
	if roll < 0.2 and core > 0.15:
		_obj("well", o, cp, 0.0, r, cols, [])
	elif roll < 0.42:
		_obj("hay", o, cp, 0.0, r, cols, [])
		for i in r.randi_range(0, 2):
			_obj("hay", o, cp + Vector2(r.randf_range(-2.5, 2.5), r.randf_range(-2.5, 2.5)), 0.0, r, cols, [])
	elif roll < 0.62:
		_woodpile(o, cp, yaw, r, cols)
		for i in r.randi_range(1, 3):
			_obj("barrel", o, cp + Vector2(r.randf_range(-2.5, 2.5), r.randf_range(-2.5, 2.5)), 0.0, r, cols, [])
	elif roll < 0.78:
		var a := cp - tan_ * 2.6 - toward * 2.6
		var b := cp + tan_ * 2.6 - toward * 2.6
		var c := cp + tan_ * 2.6 + toward * 2.6
		var d := cp - tan_ * 2.6 + toward * 2.6
		if _fence_ok(cp):
			_fence_run(o, a, b, r, cols, false)
			_fence_run(o, b, c, r, cols, false)
			_fence_run(o, c, d, r, cols, true)
			_fence_run(o, d, a, r, cols, false)
		_obj("hay", o, cp, 0.0, r, cols, [])
		_bone(o, Vector3(cp.x + 1.0, 0.05, cp.y - 0.8))
	elif roll < 0.9 and core < 0.5:
		_scarecrow(o, cp, r, cols)
	else:
		for i in r.randi_range(2, 5):
			var q := cp + Vector2(r.randf_range(-3, 3), r.randf_range(-3, 3))
			if r.randf() < 0.5:
				_obj("crate", o, q, 0.0, r, cols, [])
			else:
				_obj("barrel", o, q, 0.0, r, cols, [])


## cimitero: caotico e vissuto. Lapidi grandi e storte, croci enormi, obelischi, sarcofagi, tombe aperte, tumuli, ossa;
## al centro una cappella o un mausoleo, a volte un secondo mausoleo. Cancellata rotta e piena di buchi, alberi morti.
func _grave_lot(o: W3DBuilder, ix: int, iz: int, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	var ox := ix * LC
	var oz := iz * LC
	var zx := posmod(ix, 3)
	var zz := posmod(iz, 3)
	var gx := floori(float(ix) / 3.0)
	var gz := floori(float(iz) / 3.0)
	var hz := fposmod(sin(float(gx) * 7.13 + float(gz) * 31.7 + float(seed_v) * 0.7) * 43758.5453, 1.0)
	var hz2 := fposmod(sin(float(gx) * 3.9 + float(gz) * 17.3 + float(seed_v) * 0.31) * 43758.5453, 1.0)
	var center := Vector2(ox + LC * 0.5, oz + LC * 0.5)
	var built := false
	if few_graves:
		# solo qualche tomba abbandonata fra la vegetazione: niente cappelle, mausolei o cancellate
		for i in r.randi_range(0, 2):
			var spot := Vector2(ox + r.randf_range(1.0, LC - 1.0), oz + r.randf_range(1.0, LC - 1.0))
			if float(_road_near(spot)["d"]) >= 2.4 and _free(spot, 0.9, cols):
				_grave_item(o, spot, r, cols, lamps)
		if r.randf() < 0.25:
			_obj("tree", o, center, 0.0, r, cols, lamps)
		for i in r.randi_range(0, 2):
			_bush(o, Vector2(ox + r.randf_range(1, LC - 1), oz + r.randf_range(1, LC - 1)), r, cols)
		if r.randf() < 0.3:
			_bone(o, Vector3(ox + r.randf_range(0.5, LC - 0.5), 0.05, oz + r.randf_range(0.5, LC - 0.5)))
		return
	if zx == 1 and zz == 1:
		if hz > 0.38:
			_obj("chapel", o, center + Vector2(r.randf_range(-0.6, 0.6), 0), r.randf_range(-0.12, 0.12), r, cols, lamps)
		else:
			_obj("mausoleum", o, center, r.randf_range(-0.1, 0.1), r, cols, lamps)
		built = true
	elif ((zx == 0 and zz == 2) or (zx == 2 and zz == 0)) and hz2 > 0.55 and ((zx == 0) == (hz2 > 0.78)):
		_obj("mausoleum", o, center + Vector2(r.randf_range(-0.8, 0.8), r.randf_range(-0.8, 0.8)), r.randf_range(-0.7, 0.7), r, cols, lamps)
		built = true
	# lapidi: gruppi disordinati, raggruppate attorno a 1-2 centri (famiglie), qualche isolata
	var clusters: Array = []
	for i in r.randi_range(1, 2):
		clusters.append(Vector2(ox + r.randf_range(1.5, LC - 1.5), oz + r.randf_range(1.5, LC - 1.5)))
	var n := r.randi_range(3, 6) if built else r.randi_range(5, 9)
	for i in n:
		var q: Vector2
		if r.randf() < 0.7:
			var cc: Vector2 = clusters[r.randi() % clusters.size()]
			q = cc + Vector2(r.randfn(0.0, 1.5), r.randfn(0.0, 1.5))
		else:
			q = Vector2(ox + r.randf_range(0.6, LC - 0.6), oz + r.randf_range(0.6, LC - 0.6))
		if float(_road_near(q)["d"]) < 2.4 or not _free(q, 0.9, cols):
			continue
		_grave_item(o, q, r, cols, lamps)
	# cancellata rotta lungo il perimetro: pezzi con molti buchi, qualche palo piegato
	var edges: Array = []
	if zx == 0:
		edges.append([Vector2(ox + 0.1, oz), Vector2(ox + 0.1, oz + LC)])
	if zx == 2:
		edges.append([Vector2(ox + LC - 0.1, oz), Vector2(ox + LC - 0.1, oz + LC)])
	if zz == 0:
		edges.append([Vector2(ox, oz + 0.1), Vector2(ox + LC, oz + 0.1)])
	if zz == 2:
		edges.append([Vector2(ox, oz + LC - 0.1), Vector2(ox + LC, oz + LC - 0.1)])
	for ed in edges:
		var a: Vector2 = ed[0]
		var b2: Vector2 = ed[1]
		var parts := 4
		for pi in parts:
			if r.randf() < 0.32:
				continue
			var pa := a.lerp(b2, float(pi) / parts)
			var pb := a.lerp(b2, float(pi + 1) / parts - r.randf_range(0.0, 0.07))
			_fence_run(o, pa, pb, r, cols, false)
	if (zx == 0 or zx == 2) and (zz == 0 or zz == 2) and r.randf() < 0.8:
		_obj("tree", o, Vector2(ox + (1.4 if zx == 0 else LC - 1.4), oz + (1.4 if zz == 0 else LC - 1.4)), 0.0, r, cols, lamps)
	for i in r.randi_range(0, 2):
		_bush(o, Vector2(ox + r.randf_range(1, LC - 1), oz + r.randf_range(1, LC - 1)), r, cols)
	for i in r.randi_range(1, 4):
		_bone(o, Vector3(ox + r.randf_range(0.5, LC - 0.5), 0.05, oz + r.randf_range(0.5, LC - 0.5)))


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _grave_item(o: W3DBuilder, q: Vector2, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	if OggettiScene.ha("lapide"):
		# le tombe sono scene (scenes/oggetti/lapide, croce, obelisco...): si sceglie il tipo come prima, poi la variante
		var mk := _mark(o, cols, lamps)
		var tinta := Color(1, 1, 1).lerp(Color(0.8, 1.0, 0.82), r.randf() * 0.5)
		var yaw := r.randf() * TAU if r.randf() < 0.3 else r.randf_range(-0.6, 0.6)
		var lean := Basis(Vector3.FORWARD, r.randf_range(-0.28, 0.28)) * Basis(Vector3.RIGHT, r.randf_range(-0.2, 0.2))
		var kind := r.randf()
		var tipo := "lapide"
		for tb: Array in OggettiScene.TOMBE:
			if kind < float(tb[0]):
				tipo = str(tb[1])
				break
		if tipo in ["sarcofago", "tomba_aperta", "tumulo"]:
			lean = Basis.IDENTITY          # cio' che sta disteso non pende
		if OggettiScene.metti(o, tipo, Transform3D(Basis(Vector3.UP, yaw) * lean, Vector3(q.x, 0.0, q.y)), q, r, cols, lamps, false, tinta):
			_solid("grave", q, mk, o, cols, lamps, 0.7)
			return
	var n0 := o.v.size()
	_grave_item_d(o, q, r, cols, lamps)
	o.segna_disegno(n0)


func _grave_item_d(o: W3DBuilder, q: Vector2, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	var mk := _mark(o, cols, lamps)
	var stone := Color(0.30, 0.30, 0.32).lerp(Color(0.24, 0.30, 0.25), r.randf() * 0.5)
	var yaw := r.randf() * TAU if r.randf() < 0.3 else r.randf_range(-0.6, 0.6)
	var lean := Basis(Vector3.FORWARD, r.randf_range(-0.28, 0.28)) * Basis(Vector3.RIGHT, r.randf_range(-0.2, 0.2))
	var t := Transform3D(Basis(Vector3.UP, yaw) * lean, Vector3(q.x, 0, q.y))
	var kind := r.randf()
	if kind < 0.28:
		# lapide alta con cima arrotondata o a punta
		var h := r.randf_range(1.5, 2.3)
		o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, h * 0.5, 0)), Vector3(r.randf_range(0.95, 1.3), h, 0.3), stone, 0.16, 8)
		o.box(t * Transform3D(Basis(Vector3.FORWARD, 0.785), Vector3(0, h + 0.05, 0)), Vector3(0.78, 0.78, 0.3), stone, 0.16, 8)
		o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, h * 0.55, -0.17)), Vector3(0.5, 0.09, 0.06), stone * 0.6, 0.1, 8)
		o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, h * 0.38, -0.17)), Vector3(0.36, 0.07, 0.06), stone * 0.6, 0.1, 8)
		cols.append(["c", q, 0.6])
	elif kind < 0.5:
		# croce grande, di pietra o di legno
		var wood := r.randf() < 0.4
		var cc := Color(0.27, 0.19, 0.14) if wood else stone * 1.08
		var h2 := r.randf_range(2.0, 3.0)
		o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, h2 * 0.5, 0)), Vector3(0.28, h2, 0.28), cc, 0.15, 8)
		o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, h2 * 0.72, 0)), Vector3(1.35, 0.26, 0.26), cc, 0.15, 8)
		o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.17, 0)), Vector3(0.9, 0.34, 0.9), stone * 0.8, 0.15, 8)
		cols.append(["c", q, 0.55])
	elif kind < 0.62:
		# obelisco
		var h3 := r.randf_range(2.6, 3.8)
		o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.28, 0)), Vector3(1.2, 0.56, 1.2), stone * 0.85, 0.15, 8)
		o.cyl(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.55, 0)), 0.5, 0.17, h3, 4, stone * 1.1, 0.16)
		o.cyl(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.55 + h3, 0)), 0.17, 0.0, 0.5, 4, stone * 1.2, 0.16, false)
		cols.append(["c", q, 0.7])
	elif kind < 0.74:
		# sarcofago con coperchio storto
		o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.4, 0)), Vector3(1.3, 0.8, 2.5), stone * 0.9, 0.16, 8)
		o.box(t * Transform3D(Basis(Vector3.UP, r.randf_range(-0.1, 0.1)), Vector3(0.12, 0.88, 0.1)), Vector3(1.45, 0.2, 2.65), stone * 1.12, 0.16, 8)
		cols.append(["b", q, Vector2(0.78, 1.38), yaw])
	elif kind < 0.84:
		# tomba aperta: buca scura, terra smossa, assi
		o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.03, 0)), Vector3(1.15, 0.06, 2.3), Color(0.015, 0.012, 0.02), 0.0, 8)
		for si in 2:
			var sd := -1.0 if si == 0 else 1.0
			o.rock(t * Vector3(sd * 0.95, 0.2, r.randf_range(-0.5, 0.5)), Vector3(0.7, 0.42, 1.8), Color(0.19, 0.14, 0.11), 0.16, 0.35, yaw)
		o.box(t * Transform3D(Basis(Vector3.FORWARD, r.randf_range(0.3, 0.5)), Vector3(0.1, 0.35, 0.3)), Vector3(0.14, 0.05, 1.5), WOOD, 0.14, 8)
		o.box(t * Transform3D(Basis(Vector3.UP, 0.2) * Basis(Vector3.FORWARD, -0.2), Vector3(0.3, 0.15, -0.5)), Vector3(0.14, 0.05, 1.2), WOOD, 0.14, 8)
		cols.append(["b", q, Vector2(0.6, 1.2), yaw])
	elif kind < 0.93:
		# tumulo di terra con piccola croce e fiori secchi
		o.rock(Vector3(q.x, 0.25, q.y), Vector3(1.0, 0.5, 2.0), Color(0.2, 0.15, 0.11), 0.16, 0.3, yaw)
		o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.75, -1.0)), Vector3(0.1, 1.0, 0.1), WOOD, 0.15, 8)
		o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 1.0, -1.0)), Vector3(0.55, 0.1, 0.1), WOOD, 0.15, 8)
		if r.randf() < 0.5:
			o.box(Transform3D(Basis.IDENTITY, Vector3(q.x + 0.4, 0.14, q.y - 0.7)), Vector3(0.1, 0.2, 0.1), Color(0.95, 0.82, 0.55, 0.15), 0.0, 8)
			lamps.append(Vector4(q.x + 0.4, 0.4, q.y - 0.7, 0.45))
		cols.append(["b", q, Vector2(0.55, 1.0), yaw])
	else:
		# lapide spezzata e frammenti
		o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.55, 0)), Vector3(1.0, 1.1, 0.3), stone, 0.16, 8)
		o.rock(t * Vector3(0.9, 0.2, 0.5), Vector3(0.6, 0.4, 0.5), stone * 0.9, 0.16, 0.4, yaw)
		o.rock(t * Vector3(-0.7, 0.15, 0.9), Vector3(0.5, 0.3, 0.4), stone * 0.85, 0.16, 0.4, yaw)
		cols.append(["c", q, 0.6])
	_solid("grave", q, mk, o, cols, lamps, 0.7)


## mausoleo e cappella (5 dic): dalle scene di Godot (scenes/oggetti/mausoleo/, cappella/), una variante scelta dal punto
## (non dal generatore del mondo: il resto non cambia). Le porte le mette la logica della mappa
func _mausoleum(o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	if not _scena("mausoleo", o, p, yaw, _rng_punto(p), cols, lamps, false):
		_mausoleum_codice(o, p, yaw, r, cols, lamps)


func _chapel(o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	if not _scena("cappella", o, p, yaw, _rng_punto(p), cols, lamps, false):
		_chapel_codice(o, p, yaw, r, cols, lamps)


func _rng_punto(p: Vector2) -> RandomNumberGenerator:
	var rv := RandomNumberGenerator.new()
	rv.seed = hash(Vector2i(roundi(p.x * 10.0), roundi(p.y * 10.0)))
	return rv


func _mausoleum_codice(o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	var stone := Color(0.30, 0.30, 0.33)
	var t := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, 0, p.y))
	var w := 4.6
	var d := 4.2
	var h := 3.4
	o.parte("scalini")
	for i in 3:
		o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.15 + i * 0.0, d * 0.5 + 0.5 + i * 0.5)), Vector3(w + 0.4, 0.3 - 0.0, 0.6), stone * (0.8 + 0.06 * i), 0.14, 8)
	o.parte("corpo")
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, h * 0.5, 0)), Vector3(w, h, d), stone, 0.16, 8)
	o.parte("cornice")
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, h * 0.5 + 0.05, 0)), Vector3(w + 0.25, 0.22, d + 0.25), stone * 0.75, 0.12, 8)
	# frontone triangolare e tetto
	var a: Vector3 = t * Vector3(-w * 0.5 - 0.3, h + 0.1, d * 0.5 + 0.3)
	var b: Vector3 = t * Vector3(w * 0.5 + 0.3, h + 0.1, d * 0.5 + 0.3)
	var c: Vector3 = t * Vector3(0, h + 1.5, d * 0.5 + 0.3)
	o.parte("frontone")
	o.tri(a, b, c, o.shade(stone * 1.05, 0.15))
	o.tri(b, a, c, o.shade(stone * 0.8, 0.15))
	var e0: Vector3 = t * Vector3(-w * 0.5 - 0.3, h + 0.1, -d * 0.5 - 0.3)
	var e1: Vector3 = t * Vector3(w * 0.5 + 0.3, h + 0.1, -d * 0.5 - 0.3)
	var rf0: Vector3 = t * Vector3(0, h + 1.5, -d * 0.5 - 0.3)
	o.parte("tetto")
	o.mat = W3DBuilder.M_TILE
	o.lattice(a, a + (e0 - a), c, rf0, 1, 1, stone * 0.7, 0.05, 0.0, Vector3.UP)
	o.lattice(b, e1, c, rf0, 1, 1, stone * 0.75, 0.05, 0.0, Vector3.UP)
	o.mat = W3DBuilder.M_NONE
	# colonne davanti, porta scura, cancelletto, statue e croce
	o.parte("colonne")
	for sx in [-1.7, -0.6, 0.6, 1.7]:
		o.cyl(t * Transform3D(Basis.IDENTITY, Vector3(sx, 0.3, d * 0.5 + 0.55)), 0.26, 0.22, h - 0.3, 6, stone * 1.1, 0.14)
	o.parte("porta")
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 1.25, d * 0.5 + 0.06)), Vector3(1.5, 2.5, 0.2), Color(0.02, 0.015, 0.025), 0.0, 8)
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 1.0, d * 0.5 + 0.2)), Vector3(1.0, 2.0, 0.07), Color(0.12, 0.1, 0.1), 0.1, 8)
	o.parte("croce")
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, h + 1.9, d * 0.5 + 0.3)), Vector3(0.18, 0.9, 0.18), stone * 1.1, 0.14, 8)
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, h + 2.1, d * 0.5 + 0.3)), Vector3(0.7, 0.16, 0.18), stone * 1.1, 0.14, 8)
	o.parte("statue")
	for sx in [-1.0, 1.0]:
		o.cyl(t * Transform3D(Basis.IDENTITY, Vector3(sx * 3.2, 0.0, d * 0.5 + 0.6)), 0.4, 0.3, 1.3, 5, stone * 0.9, 0.14)
		o.rock(t * Vector3(sx * 3.2, 1.7, d * 0.5 + 0.6), Vector3(0.55, 0.8, 0.55), stone * 1.1, 0.14, 0.3, 0.0)
	o.parte("lanterna")
	var lp: Vector3 = t * Vector3(-1.2, 1.6, d * 0.5 + 0.9)
	o.box(Transform3D(Basis.IDENTITY, lp), Vector3(0.22, 0.34, 0.22), Color(0.9, 0.85, 0.6, 0.15), 0.0, 8)
	lamps.append(Vector4(lp.x, lp.y, lp.z, 0.9))
	cols.append(["b", p, Vector2(w * 0.5 + 0.3, d * 0.5 + 0.3), yaw])
	cols.append(["b", p + Vector2(sin(yaw), cos(yaw)) * (d * 0.5 + 0.9), Vector2(w * 0.5, 0.35), yaw])


func _chapel_codice(o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	var wall := Color(0.27, 0.26, 0.28)
	var slate := Color(0.14, 0.15, 0.19)
	var t := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, 0, p.y))
	var w := 4.4
	var d := 6.6
	var h := 3.0
	o.parte("basamento")
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0)), Vector3(w + 0.5, 0.4, d + 0.5), wall * 0.75, 0.12, 8)
	o.parte("muri")
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, h * 0.5, 0)), Vector3(w, h, d), wall, 0.16, 8)
	# tetto a falde (con buchi) e frontone
	o.parte("tetto")
	var ov := 0.5
	for sgn in [1.0, -1.0]:
		var e0: Vector3 = t * Vector3(sgn * (w * 0.5 + ov), h - 0.1, -(d * 0.5 + ov))
		var e1: Vector3 = t * Vector3(sgn * (w * 0.5 + ov), h - 0.1, d * 0.5 + ov)
		var rr0: Vector3 = t * Vector3(0, h + 2.0, -(d * 0.5 + ov))
		var rr1: Vector3 = t * Vector3(0, h + 2.0, d * 0.5 + ov)
		var nrm: Vector3 = (t.basis * Vector3(sgn * 2.0, w * 0.5 + ov, 0)).normalized()
		o.mat = W3DBuilder.M_TILE
		o.lattice(e0, e1, rr0, rr1, 1, 1, slate, 0.05, 0.0, nrm, 0.0, 0.0)
		o.mat = W3DBuilder.M_NONE
		o.quad(e0 - nrm * 0.18, e1 - nrm * 0.18, rr1 - nrm * 0.18, rr0 - nrm * 0.18, Color(0.04, 0.035, 0.04))
	o.parte("frontone")
	var fa: Vector3 = t * Vector3(-w * 0.5, h, d * 0.5)
	var fb: Vector3 = t * Vector3(w * 0.5, h, d * 0.5)
	var fc: Vector3 = t * Vector3(0, h + 2.0, d * 0.5)
	o.tri(fa, fb, fc, o.shade(wall * 1.05, 0.15))
	o.tri(fb, fa, fc, o.shade(wall * 0.8, 0.15))
	# campanile
	o.parte("campanile")
	var tw := Transform3D(t.basis, t * Vector3(0, 0, -d * 0.5 - 0.6))
	o.box(tw * Transform3D(Basis.IDENTITY, Vector3(0, 3.0, 0)), Vector3(2.0, 6.0, 2.0), wall * 1.05, 0.16, 8)
	o.box(tw * Transform3D(Basis.IDENTITY, Vector3(0, 6.1, 0)), Vector3(2.3, 0.3, 2.3), wall * 0.7, 0.12, 8)
	o.mat = W3DBuilder.M_TILE
	o.cyl(tw * Transform3D(Basis(Vector3.UP, 0.785), Vector3(0, 6.25, 0)), 1.6, 0.0, 2.6, 4, slate * 1.2, 0.2, false)
	o.mat = W3DBuilder.M_NONE
	o.box(tw * Transform3D(Basis.IDENTITY, Vector3(0, 5.2, 1.02)), Vector3(0.7, 1.1, 0.1), Color(0.02, 0.015, 0.025), 0.0, 8)
	o.box(tw * Transform3D(Basis.IDENTITY, Vector3(0, 8.9, 0)), Vector3(0.14, 0.8, 0.14), wall * 1.2, 0.14, 8)
	o.box(tw * Transform3D(Basis.IDENTITY, Vector3(0, 9.0, 0)), Vector3(0.55, 0.14, 0.14), wall * 1.2, 0.14, 8)
	# porta ad arco, vetrate accese, scalini
	o.parte("porta")
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 1.1, d * 0.5 + 0.06)), Vector3(1.4, 2.2, 0.16), Color(0.03, 0.02, 0.03), 0.0, 8)
	o.box(t * Transform3D(Basis(Vector3.FORWARD, 0.785), Vector3(0, 2.25, d * 0.5 + 0.06)), Vector3(1.0, 1.0, 0.16), Color(0.03, 0.02, 0.03), 0.0, 8)
	o.parte("scalini")
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.12, d * 0.5 + 0.6)), Vector3(2.4, 0.24, 1.0), wall * 0.8, 0.12, 8)
	o.parte("vetrate")
	for sz in [-1.7, 0.2, 2.0]:
		for sd in [-1.0, 1.0]:
			var wp: Vector3 = t * Vector3(sd * (w * 0.5 + 0.05), 1.7, sz)
			o.box(Transform3D(t.basis * Basis(Vector3.UP, 0.0), wp), Vector3(0.14, 1.3, 0.6), Color(0.95, 0.8, 0.5, 0.2), 0.0, 8)
			lamps.append(Vector4(wp.x + sd * t.basis.x.x * 0.7, 1.7, wp.z + sd * t.basis.x.z * 0.7, 0.5))
	cols.append(["b", p, Vector2(w * 0.5 + 0.3, d * 0.5 + 0.3), yaw])
	cols.append(["b", p + Vector2(sin(yaw), cos(yaw)) * (-d * 0.5 - 0.6), Vector2(1.2, 1.2), yaw])


# ------------------------------------------------------------------ casa
## CASE (5 dic): il corpo viene dalle scene di Godot (scenes/oggetti/casa/, una variante per scena, i pezzi sono nodi;
## nella meta "casa" le misure: porta, tetto per le insegne). Il codice decide ancora dove stanno (porte e interni sono
## legati al punto), sceglie la variante dello stesso stile e di misure piu' vicine e ci costruisce il contorno.
func _house(o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	if not OggettiScene.ha("casa") or OggettiScene.casa_vicina(0, 4.0, 5.0).is_empty():
		_house_contorno(o, p, yaw, r, cols, _house_corpo(o, p, yaw, r, lamps))
		return
	# il corpo del codice si fa a vuoto: consuma gli stessi numeri a caso, cosi' il contorno e il resto del mondo non cambiano
	var scarto := W3DBuilder.new()
	scarto.rn = o.rn
	var hd := house_doors.duplicate()
	var hr := house_roofs.duplicate()
	var info := _house_corpo(scarto, p, yaw, r, [])
	house_doors = hd
	house_roofs = hr
	var dv := OggettiScene.casa_vicina(int(info["style"]), float(info["w"]), float(info["d"]))
	var t := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, 0.0, p.y))
	var mc: Dictionary = dv["casa"]
	var w := float(mc["w"])
	var d := float(mc["d"])
	var dz := float(mc["dz"])
	var cotta := o.cotto_on and o.cotto_tipi.has("casa")
	if not cotta:
		var dwp: Vector3 = t * Vector3(w * 0.5 + 0.8, 0, dz)
		if o.registra:      # cuocendo: la casa diventa un nodo del blocco, con la sua porta (meta "porta": l'interno la segue)
			o.registro.append({"tipo": "casa", "path": str(dv.get("path", "")), "t": t, "tinta": Color(1, 1, 1),
				"key": OggettiScene.chiave("casa", t.origin), "b": o, "v0": o.v.size(), "v1": o.v.size() + (dv["v"] as PackedVector3Array).size(),
				"porta": Vector2(dwp.x, dwp.z)})
		var c0 := cols.size()
		OggettiScene._aggiungi(o, dv, t, cols, lamps)
		cols.resize(c0)       # il collisore del corpo lo mette il contorno
		_registra_porta(t, mc, Vector2(dwp.x, dwp.z))
	_house_contorno(o, p, yaw, r, cols, {"t": t, "w": w, "d": d, "dz": dz}, not cotta)


var house_door_orig: Dictionary = {}     # chiave della porta -> punto dove il codice l'aveva messa (da li' il nome dell'interno)


## porta e tetto di una casa-scena messa in `t`; `orig` = dove il codice metteva la porta: decide quale interno apre,
## cosi' una casa spostata in Godot si porta dietro il suo interno
func _registra_porta(t: Transform3D, mc: Dictionary, orig: Vector2) -> Vector2i:
	var w := float(mc["w"])
	var dz := float(mc["dz"])
	var dwp: Vector3 = t * Vector3(w * 0.5 + 0.8, 0, dz)
	var key := Vector2i(roundi(dwp.x * 2.0), roundi(dwp.z * 2.0))
	var yaw := t.basis.orthonormalized().get_euler().y
	house_doors[key] = Vector3(dwp.x, dwp.z, yaw)
	house_door_orig[key] = orig
	house_roofs[key] = {"t": Transform3D(t.basis.orthonormalized(), t.origin), "w": w, "d": float(mc["d"]), "wh": float(mc["wh"]),
		"rh": float(mc["rh"]), "ov": float(mc["ov"]), "dz": dz, "busy": (mc.get("busy", []) as Array).duplicate()}
	return key


## il corpo della casa (muri, tetto, camino, porta, finestre, facciata, abbaino, insegna): registra porta e tetto e da'
## le misure che servono al contorno
func _house_corpo(o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, lamps: Array, dseed := 0) -> Dictionary:
	var w := r.randf_range(3.6, 4.9)
	var d := r.randf_range(4.2, 6.0)
	var wh := r.randf_range(2.1, 2.9)
	var rh := w * r.randf_range(0.45, 0.7)
	var dr := RandomNumberGenerator.new()      # dettagli: generatore a parte, cosi' la forma delle case non cambia
	dr.seed = hash(Vector2i(roundi(p.x * 8.0), roundi(p.y * 8.0)))
	if dseed != 0:
		dr.seed = dseed
	var style := r.randi() % 3
	var base_col: Color = [Color(0.25, 0.235, 0.235), Color(0.21, 0.15, 0.11), Color(0.30, 0.27, 0.24)][style]
	var roof_col: Color = [Color(0.22, 0.14, 0.12), Color(0.15, 0.155, 0.17), Color(0.19, 0.16, 0.13), Color(0.15, 0.18, 0.145)][r.randi() % 4]
	var lean := Basis.from_euler(Vector3(r.randf_range(-0.05, 0.05), 0, r.randf_range(-0.05, 0.05)))
	var t0 := Transform3D(Basis(Vector3.UP, yaw) * lean, Vector3(p.x, 0, p.y))
	var sx := [-1.0, 1.0, 1.0, -1.0]
	var sz := [-1.0, -1.0, 1.0, 1.0]
	var bc: Array = []
	var tc: Array = []
	for i in 4:
		var bx: float = sx[i] * w * 0.5 + r.randf_range(-0.3, 0.3)
		var bz: float = sz[i] * d * 0.5 + r.randf_range(-0.3, 0.3)
		bc.append(t0 * Vector3(bx, 0, bz))
		tc.append(t0 * Vector3(bx * 0.96, wh + r.randf_range(-0.3, 0.3), bz * 0.96))
	# anima scura che chiude le fessure. Gli angoli rientrano fino a 0.3 (e in cima di un altro 4%): deve restarci
	# dentro, altrimenti buca le pareti e in prima persona si vedono grandi macchie nere.
	o.parte("anima")
	o.box(t0 * Transform3D(Basis.IDENTITY, Vector3(0, (wh - 0.36) * 0.5, 0)), Vector3(w - 0.86, wh - 0.36, d - 0.9), Color(0.04, 0.035, 0.04), 0.0, 0)
	var apex_a: Vector3 = t0 * Vector3(0, wh + rh, -d * 0.5)
	var apex_b: Vector3 = t0 * Vector3(0, wh + rh, d * 0.5)
	# il materiale dei muri segue lo stile: pietra, assi verticali (come quelle della facciata), intonaco
	o.parte("muri")
	var wall_mat: int = [W3DBuilder.M_STONE, W3DBuilder.M_WOOD, W3DBuilder.M_PLASTER][style]
	o.mat = wall_mat
	o.grain = Vector3.UP if style == 1 else Vector3.ZERO
	for i in 4:
		var j2 := (i + 1) % 4
		var nrm := Vector3.UP.cross((bc[j2] - bc[i]).normalized()).normalized()
		var ln: float = (bc[i] - bc[j2]).length()
		o.lattice(bc[i], bc[j2], tc[i], tc[j2], 1, 1, base_col, 0.06, 0.0, nrm)
		if i == 0 or i == 2:
			var ap: Vector3 = apex_a if i == 0 else apex_b
			var cen: Vector3 = (tc[i] + tc[j2] + ap) / 3.0
			o.tri(tc[i], tc[j2], cen, o.shade(base_col, 0.2))
			o.tri(tc[j2], ap, cen, o.shade(base_col, 0.2))
			o.tri(ap, tc[i], cen, o.shade(base_col, 0.2))
	o.grain = Vector3.ZERO
	o.parte("tetto")
	o.mat = W3DBuilder.M_TILE
	var ov := 0.6
	var holes := r.randf_range(0.0, 0.14)
	for sgn in [1.0, -1.0]:
		var e0: Vector3 = t0 * Vector3(sgn * (w * 0.5 + ov), wh - 0.1, -(d * 0.5 + ov))
		var e1: Vector3 = t0 * Vector3(sgn * (w * 0.5 + ov), wh - 0.1, d * 0.5 + ov)
		var r0: Vector3 = t0 * Vector3(0, wh + rh + 0.06, -(d * 0.5 + ov))
		var r1: Vector3 = t0 * Vector3(0, wh + rh + 0.06, d * 0.5 + ov)
		var nrm2: Vector3 = (t0.basis * Vector3(sgn * rh, w * 0.5 + ov, 0)).normalized()
		o.lattice(e0, e1, r0, r1, 1, 1, roof_col, 0.05, 0.0, nrm2, 0.0, 0.0)
		o.quad(e0 - nrm2 * 0.18, e1 - nrm2 * 0.18, r1 - nrm2 * 0.18, r0 - nrm2 * 0.18, Color(0.04, 0.035, 0.04))
		# file di tegole scure e chiazze (muschio, tegole nuove, buchi): il tetto non e' piu' una superficie uniforme
		var ridge_dir: Vector3 = (e1 - e0).normalized()
		var slope_dir: Vector3 = (r0 - e0).normalized()
		var lift: Vector3 = nrm2 * 0.05
		for rowv in [0.34, 0.67]:
			var q0: Vector3 = e0.lerp(r0, rowv) + lift
			var q1: Vector3 = e1.lerp(r1, rowv) + lift
			o.quad(q0, q1, q1 + slope_dir * 0.08, q0 + slope_dir * 0.08, roof_col * 0.55)
		for pq in dr.randi_range(1, 2):
			var pu := dr.randf_range(0.15, 0.85)
			var pv := dr.randf_range(0.2, 0.8)
			var pc: Vector3 = e0.lerp(e1, pu).lerp(r0.lerp(r1, pu), pv) + lift * 1.5
			var ph := dr.randf_range(0.2, 0.4)
			var pcol: Color = roof_col * (0.62 if dr.randf() < 0.5 else 1.35)       # tegole piu' scure o piu' chiare, poco contrasto
			var pax: Vector3 = ridge_dir * ph * 1.4
			var pay: Vector3 = slope_dir * ph * 0.6
			o.quad(pc - pax - pay, pc + pax - pay, pc + pax + pay, pc - pax + pay, o.shade(pcol, 0.08))
	o.parte("colmo")
	o.box(t0 * Transform3D(Basis.IDENTITY, Vector3(0, wh + rh + 0.06, 0)), Vector3(0.34, 0.26, d + 2.0 * ov), roof_col * 0.7, 0.12, 8)
	o.mat = W3DBuilder.M_NONE
	var cxl := r.randf_range(-w * 0.22, w * 0.22)
	var czl := r.randf_range(-d * 0.3, d * 0.3)
	var roof_y := wh + rh * (1.0 - absf(cxl) / (w * 0.5 + ov))
	o.parte("camino")
	o.cyl(t0 * Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(cxl, wh * 0.4, czl)), 0.5, 0.42, roof_y + 1.0 - wh * 0.4, 5, Color(0.22, 0.2, 0.2), 0.16)
	# camino: cappello, brace accesa e fumo (particelle animate, vedi _make_smoke)
	var chy := roof_y + 1.0
	o.box(t0 * Transform3D(Basis.IDENTITY, Vector3(cxl, chy + 0.06, czl)), Vector3(0.95, 0.14, 0.95), Color(0.12, 0.11, 0.11), 0.1, 8)
	o.box(t0 * Transform3D(Basis.IDENTITY, Vector3(cxl, chy + 0.14, czl)), Vector3(0.5, 0.05, 0.5), Color(0.02, 0.02, 0.02), 0.0, 8)
	if dr.randf() < 0.7:
		var cpw: Vector3 = t0 * Vector3(cxl, chy + 0.2, czl)
		lamps.append(Vector4(cpw.x, cpw.y + 0.3, cpw.z, 0.5))
		o.smokes.append(Vector3(cpw.x, cpw.y + 0.25, cpw.z))
	var dz := r.randf_range(-d * 0.5 + 1.3, d * 0.5 - 1.3)
	var ab := t0.basis
	var dwp: Vector3 = t0 * Vector3(w * 0.5 + 0.8, 0, dz)
	house_doors[Vector2i(roundi(dwp.x * 2.0), roundi(dwp.z * 2.0))] = Vector3(dwp.x, dwp.z, yaw)
	house_roofs[Vector2i(roundi(dwp.x * 2.0), roundi(dwp.z * 2.0))] = {"t": t0, "w": w, "d": d, "wh": wh, "rh": rh, "ov": ov, "dz": dz, "busy": ([czl] if cxl > -0.2 else [])}
	o.parte("porta")
	o.box(Transform3D(ab, t0 * Vector3(w * 0.5 + 0.1, 1.0, dz)), Vector3(0.42, 2.1, 1.2), Color(0.05, 0.035, 0.035), 0.1, 8)
	o.box(Transform3D(ab, t0 * Vector3(w * 0.5 + 0.55, 0.12, dz)), Vector3(0.9, 0.24, 1.6), Color(0.24, 0.23, 0.23), 0.12, 8)
	o.parte("lanterna")
	if r.randf() < 0.85:
		var lp := t0 * Vector3(w * 0.5 + 0.5, 2.3, dz + 0.95)
		o.box(Transform3D(ab, lp), Vector3(0.24, 0.36, 0.24), Color(0.95, 0.8, 0.55, 0.2), 0.0, 8)
		lamps.append(Vector4(lp.x, lp.y, lp.z, 1.0))
	var lit := r.randf() < 0.6
	var front_windows: Array = []
	for k in 2:
		var wz := (-d * 0.25 if k == 0 else d * 0.25)
		if absf(wz - dz) < 1.5:
			continue
		var on := lit and r.randf() < 0.8
		front_windows.append([wz, on])
		# la vecchia finestra si disegna a vuoto: consuma le stesse estrazioni, quindi tutto il resto del mondo resta identico
		var discard := W3DBuilder.new()
		discard.rn = o.rn
		_window(discard, t0, Vector3(w * 0.5, wh * 0.58, wz), 0, on, r)
		if on:
			var wp := t0 * Vector3(w * 0.5 + 0.9, 1.4, wz)
			lamps.append(Vector4(wp.x, wp.y, wp.z, 0.55))
	o.parte("facciata")
	W3DFacade.decorate(o, bc, tc, [apex_a, apex_b], d, dz, front_windows, style, base_col, roof_col, dr.seed + 977)
	# abbaino con finestra, vialetto di lastre dalla porta e insegna appesa
	o.parte("abbaino")
	if dr.randf() < 0.65:
		var ds := -1.0 if dr.randf() < 0.5 else 1.0
		var dvv := 0.4
		var dzc := dr.randf_range(-d * 0.25, d * 0.25)
		if ds > 0.0:
			var rk := Vector2i(roundi(dwp.x * 2.0), roundi(dwp.z * 2.0))
			if house_roofs.has(rk):
				(house_roofs[rk]["busy"] as Array).append(dzc)
		var dxl: float = ds * (w * 0.5 + ov) * (1.0 - dvv)
		var dyl: float = wh - 0.1 + (rh + 0.16) * dvv
		o.mat = wall_mat
		o.box(t0 * Transform3D(Basis.IDENTITY, Vector3(dxl, dyl + 0.5, dzc)), Vector3(0.95, 1.0, 1.0), base_col * 1.1, 0.1, 8)
		o.mat = W3DBuilder.M_TILE
		for sg2 in [-1.0, 1.0]:
			o.box(t0 * Transform3D(Basis(Vector3.RIGHT, sg2 * 0.6), Vector3(dxl, dyl + 1.2, dzc + sg2 * 0.3)), Vector3(1.2, 0.1, 0.8), roof_col * 1.3, 0.1, 8)
		o.mat = W3DBuilder.M_NONE
		var dlit := dr.randf() < 0.6
		o.box(t0 * Transform3D(Basis.IDENTITY, Vector3(dxl + ds * 0.5, dyl + 0.5, dzc)), Vector3(0.1, 0.5, 0.5), Color(0.95, 0.82, 0.58, 0.2) if dlit else Color(0.03, 0.03, 0.05), 0.0, 8)
		if dlit:
			var dwq: Vector3 = t0 * Vector3(dxl + ds * 0.9, dyl + 0.5, dzc)
			lamps.append(Vector4(dwq.x, dwq.y, dwq.z, 0.45))
	o.parte("insegna")
	if dr.randf() < 0.35:
		var sx0 := w * 0.5
		var sz0 := clampf(dz - 1.15 if dz > 0.0 else dz + 1.15, -d * 0.5 + 0.3, d * 0.5 - 0.3)
		o.box(Transform3D(ab, t0 * Vector3(sx0 + 0.55, 2.5, sz0)), Vector3(1.1, 0.07, 0.07), WOOD, 0.1, 8)
		o.box(Transform3D(ab, t0 * Vector3(sx0 + 1.0, 2.1, sz0)), Vector3(0.07, 0.55, 0.7), Color(0.30, 0.2, 0.12), 0.1, 8)
		o.box(Transform3D(ab, t0 * Vector3(sx0 + 1.0, 2.1, sz0)), Vector3(0.09, 0.3, 0.4), [Color(0.6, 0.15, 0.1), Color(0.65, 0.5, 0.15), Color(0.15, 0.35, 0.5)][dr.randi() % 3], 0.05, 8)
	var rk2 := Vector2i(roundi(dwp.x * 2.0), roundi(dwp.z * 2.0))
	return {"t": t0, "w": w, "d": d, "wh": wh, "rh": rh, "ov": ov, "dz": dz, "style": style,
		"busy": (house_roofs[rk2]["busy"] as Array).duplicate() if house_roofs.has(rk2) else []}


## il mondo di gioco ha strade sue, che il motore non conosce (w3d_skin.gd)
func _lastra_in_strada(_p: Vector2) -> bool:
	return false


## attorno alla casa: vialetto fino alla strada, recinto, barili, casse e cataste; il collisore del corpo (resta l'ultimo)
func _house_contorno(o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array, info: Dictionary, col_corpo := true) -> void:
	var t0: Transform3D = info["t"]
	var ab := t0.basis
	var w: float = info["w"]
	var dz: float = info["dz"]
	var dr := RandomNumberGenerator.new()
	dr.seed = hash(Vector2i(roundi(p.x * 8.0), roundi(p.y * 8.0))) + 31
	for si in 5:
		var spl := Vector3(w * 0.5 + 1.3 + si * 0.8, 0.07, dz + sin(float(si) * 1.9) * 0.18)
		var swp: Vector3 = t0 * spl
		var srd := _road_near(Vector2(swp.x, swp.z))
		if float(srd["d"]) < float(srd["w"]) * 0.5 + 1.2:     # il vialetto finisce prima della strada, mai sopra
			break
		var vero := Vector2(swp.x, swp.z)      # dove cadra' la lastra: le case dei luoghi si rimpiccioliscono dopo
		if plain_house:
			vero = p + (vero - p) * Vector2(plain_size.x * 0.5 / (float(info["d"]) * 0.5 + 0.4), plain_size.y * 0.5 / (w * 0.5 + 0.4))
		if _lastra_in_strada(vero):
			break
		var lz := 0.5 + dr.randf() * 0.15
		if not OggettiScene.metti(o, "lastra", Transform3D(ab * Basis.from_scale(Vector3(1.0, 1.0, lz / 0.5)), Vector3(swp.x, 0.0, swp.z)), Vector2(swp.x, swp.z), dr, [], [], false):
			o.box(Transform3D(ab, swp), Vector3(0.55, 0.12, lz), Color(0.27, 0.26, 0.26), 0.14, 8)
	var d: float = info["d"]
	if not plain_house and r.randf() < 0.5 and _fence_ok(p):
		var m := r.randf_range(1.4, 2.4)
		var hx := w * 0.5 + m
		var hz := d * 0.5 + m
		var cs := [Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, hz)]
		var wc: Array = []
		for c2 in cs:
			var wv: Vector3 = t0 * Vector3(c2.x, 0, c2.y)
			wc.append(Vector2(wv.x, wv.z))
		for si in 4:
			_fence_run(o, wc[si], wc[(si + 1) % 4], r, cols, si == 1)
	for i in (0 if plain_house else r.randi_range(0, 3)):
		var q := Vector2(p.x, p.y) + Vector2(cos(yaw) * (w * 0.5 + 1.4), -sin(yaw) * (w * 0.5 + 1.4)) + Vector2(sin(yaw), cos(yaw)) * r.randf_range(-d * 0.45, d * 0.45) + Vector2(r.randf_range(-0.8, 0.8), r.randf_range(-0.8, 0.8))
		var kk := r.randf()
		if kk < 0.4:
			_obj("barrel", o, q, 0.0, r, cols, [])
		elif kk < 0.7:
			_obj("crate", o, q, 0.0, r, cols, [])
		else:
			_woodpile(o, q, yaw, r, cols)
	if col_corpo:
		cols.append(["b", p, Vector2(w * 0.5 + 0.4, d * 0.5 + 0.4), yaw])


func _window(o: W3DBuilder, t0: Transform3D, lp: Vector3, face: int, lit: bool, r: RandomNumberGenerator) -> void:
	var bas := t0.basis
	if face == 1:
		bas = bas * Basis(Vector3.UP, PI * 0.5)
	elif face == 2:
		bas = bas * Basis(Vector3.UP, PI)
	var wp: Vector3 = t0 * lp
	o.box(Transform3D(bas, wp), Vector3(0.2, 0.95, 0.85), Color(0.10, 0.075, 0.06), 0.1, 8)
	var pane := Color(0.95, 0.82, 0.58, 0.2) if lit else Color(0.03, 0.03, 0.05)
	o.box(Transform3D(bas, wp + bas * Vector3(0.07, 0, 0)), Vector3(0.12, 0.65, 0.55), pane, 0.0, 8)
	if r.randf() < 0.55:
		var tilt := Basis(Vector3.FORWARD, r.randf_range(-0.35, 0.35))
		o.box(Transform3D(bas * tilt, wp + bas * Vector3(0.12, 0, 0.5)), Vector3(0.07, 0.9, 0.3), Color(0.18, 0.12, 0.08), 0.1, 8)


# ------------------------------------------------------------------ alberi morti e oggetti del villaggio
## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
## dalle scene di Godot (scenes/oggetti/albero_secco/, OggettiScene); senza scene, dal codice
func _dead_tree(o: W3DBuilder, p: Vector2, r: RandomNumberGenerator, cols: Array) -> void:
	if not OggettiScene.metti(o, "albero_secco", Transform3D(Basis.IDENTITY, Vector3(p.x, 0.0, p.y)), p, r, cols):
		_dead_tree_codice(o, p, r, cols)


func _dead_tree_codice(o: W3DBuilder, p: Vector2, r: RandomNumberGenerator, cols: Array) -> void:
	var n0 := o.v.size()
	_dead_tree_d(o, p, r, cols)
	o.segna_disegno(n0)


func _dead_tree_d(o: W3DBuilder, p: Vector2, r: RandomNumberGenerator, cols: Array) -> void:
	# albero secco disegnato (5 dic): tronco storto che si assottiglia, radici a terra, rami piegati che si dividono
	var h := r.randf_range(3.2, 5.6)
	var base := Vector3(p.x, 0, p.y)
	var bark := Color(0.15, 0.11, 0.09)
	var lean := Vector3(r.randf_range(-0.5, 0.5), 0, r.randf_range(-0.5, 0.5))
	var trunk: Array = [base, base + Vector3(0, h * 0.3, 0) + lean * 0.3 + _jit(r, 0.15), base + Vector3(0, h * 0.62, 0) + lean * 0.75 + _jit(r, 0.2), base + Vector3(0, h, 0) + lean + _jit(r, 0.25)]
	o.parte("tronco")
	o.tubo(trunk, [0.5, 0.36, 0.24, 0.08], 5, bark, 0.14)
	for i in 3:
		var a := TAU * i / 3.0 + r.randf()
		var dir := Vector3(cos(a), 0, sin(a))
		o.parte("radice")
		o.tubo([base + Vector3(0, 0.4, 0), base + dir * 0.55 + Vector3(0, 0.12, 0), base + dir * r.randf_range(0.9, 1.2) + Vector3(0, -0.05, 0)], [0.24, 0.14, 0.03], 4, bark, 0.1)
	for k in 3:
		var t0: float = r.randf_range(0.5, 0.92)
		var from: Vector3 = (trunk[1] as Vector3).lerp(trunk[3], (t0 - 0.3) / 0.7)
		var a2 := r.randf() * TAU
		o.parte("ramo")
		_ramo_disegnato(o, from, Vector3(cos(a2), r.randf_range(0.5, 1.1), sin(a2)).normalized(), r.randf_range(1.6, 2.7), 0.15, 2, r, bark)
	cols.append(["c", p, 0.5])


func _jit(r: RandomNumberGenerator, k: float) -> Vector3:
	return Vector3(r.randf_range(-k, k), r.randf_range(-k, k) * 0.3, r.randf_range(-k, k))


## un ramo storto (tre punti) che alla fine si divide in due o tre rami piu' corti
func _ramo_disegnato(o: W3DBuilder, from: Vector3, dir: Vector3, len: float, rad: float, depth: int, r: RandomNumberGenerator, col: Color) -> void:
	var bend := _jit(r, len * 0.18)
	var mid := from + dir * len * 0.5 + bend
	var end := from + dir * len + bend * 0.5 + Vector3(0, len * 0.08, 0)
	o.tubo([from, mid, end], [rad, rad * 0.75, rad * (0.5 if depth > 0 else 0.0)], 4, col, 0.12)
	if depth <= 0:
		return
	for k in r.randi_range(2, 3):
		var a := r.randf() * TAU
		var nd := (dir + Vector3(cos(a), r.randf_range(0.1, 0.6), sin(a)) * 0.8).normalized()
		_ramo_disegnato(o, mid.lerp(end, r.randf_range(0.4, 1.0)), nd, len * 0.62, rad * 0.55, depth - 1, r, col)


func _branch(o: W3DBuilder, t: Transform3D, len: float, rad: float, depth: int, r: RandomNumberGenerator, col: Color) -> void:
	o.cyl(t, rad, rad * 0.5, len, 4, col, 0.12, false)
	if depth <= 0:
		return
	for k in r.randi_range(2, 3):
		var ct := t * Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randf_range(0.5, 1.1)), Vector3(0, len * r.randf_range(0.55, 1.0), 0))
		_branch(o, ct, len * 0.66, rad * 0.58, depth - 1, r, col)


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _fence_run(o: W3DBuilder, a: Vector2, b: Vector2, r: RandomNumberGenerator, cols: Array, gate: bool) -> void:
	var n0 := o.v.size()
	_fence_run_d(o, a, b, r, cols, gate)
	o.segna_disegno(n0)


func _fence_run_d(o: W3DBuilder, a: Vector2, b: Vector2, r: RandomNumberGenerator, cols: Array, gate: bool) -> void:
	var ln := a.distance_to(b)
	if ln < 0.6:
		return
	for si in 5:
		var rn2 := _road_near(a + (b - a) * float(si) / 4.0)
		if float(rn2["d"]) - float(rn2["w"]) * 0.5 < 0.9:
			return   # una staccionata non attraversa mai la strada
		if edge_fn.is_valid() and bool(edge_fn.call(a + (b - a) * float(si) / 4.0)):
			return   # niente recinti nel vuoto fuori dall'isola
	var center := (a + b) * 0.5
	var hide_key := Vector2i(roundi(center.x * 100.0), roundi(center.y * 100.0))
	if ed_hide_keys.has(hide_key):
		var tmp := W3DBuilder.new()
		tmp.rn = o.rn
		tmp.sat = o.sat
		tmp.con = o.con
		tmp.gain = o.gain
		_fence_build(tmp, a, b, r, [], gate, ln)
		return
	o.breakables.append({"kind": "fence", "a": a, "b": b, "pos": center})
	var mk := _mark(o, cols, [])
	_fence_build(o, a, b, r, cols, gate, ln)
	if o.cotto_on and o.v.size() == int(mk[0]):
		o.breakables.resize(o.breakables.size() - 1)      # blocco cotto: il recinto e' nei nodi della scena
	_solid("fence", center, mk, o, cols, [], 0.5, {"a": a, "b": b})


func _fence_build(o: W3DBuilder, a: Vector2, b: Vector2, r: RandomNumberGenerator, cols: Array, gate: bool, ln: float) -> void:
	if OggettiScene.ha("palo_recinto") and OggettiScene.ha("assi_recinto"):
		# pali e assi sono scene (scenes/oggetti/palo_recinto, assi_recinto): le assi si allungano fra un palo e l'altro
		var dir0 := (b - a) / ln
		var yaw0 := atan2(-dir0.y, dir0.x)
		var n0 := maxi(1, int(ln / 1.6))
		var g0 := n0 / 2
		for i in n0 + 1:
			var q := a + dir0 * ln * float(i) / n0
			OggettiScene.metti(o, "palo_recinto", Transform3D(Basis.IDENTITY, Vector3(q.x, 0.0, q.y)), q, r, [], [], true)
		for i in n0:
			if gate and i == g0:
				continue
			var mid := a + dir0 * ln * (float(i) + 0.5) / n0
			var tb := Transform3D(Basis(Vector3.UP, yaw0) * Basis.from_scale(Vector3(ln / n0 / 1.6, 1.0, 1.0)), Vector3(mid.x, 0.0, mid.y))
			OggettiScene.metti(o, "assi_recinto", tb, mid, r, [], [], false)
		if o.cotto_on and o.cotto_tipi.has("assi_recinto"):
			return      # blocco cotto: le collisioni le hanno le assi della scena (si spostano e si cancellano con loro)
		if gate and n0 >= 2:
			var l1 := ln * float(g0) / n0
			var l2 := ln * float(n0 - g0 - 1) / n0
			cols.append(["b", a + dir0 * l1 * 0.5, Vector2(maxf(l1 * 0.5, 0.2), 0.15), yaw0])
			cols.append(["b", b - dir0 * l2 * 0.5, Vector2(maxf(l2 * 0.5, 0.2), 0.15), yaw0])
		else:
			cols.append(["b", (a + b) * 0.5, Vector2(ln * 0.5, 0.15), yaw0])
		return
	var dir := (b - a) / ln
	var yaw := atan2(-dir.y, dir.x)
	var n := maxi(1, int(ln / 1.6))
	var gate_i := n / 2
	for i in n + 1:
		var q := a + dir * ln * float(i) / n
		var hgt := r.randf_range(1.2, 1.8)
		var tl := Basis(Vector3.FORWARD, r.randf_range(-0.1, 0.1)) * Basis(Vector3.RIGHT, r.randf_range(-0.1, 0.1))
		o.box(Transform3D(Basis(Vector3.UP, yaw) * tl, Vector3(q.x, hgt * 0.5, q.y)), Vector3(0.22, hgt, 0.22), Color(0.29, 0.2, 0.15), 0.14, 8)
	var seg := ln / n
	for i in n:
		if gate and i == gate_i:
			continue
		var mid := a + dir * ln * (float(i) + 0.5) / n
		for yy in [0.5, 0.95]:
			if r.randf() < 0.14:
				continue
			var tl2 := Basis(Vector3(0, 0, 1), r.randf_range(-0.07, 0.07))
			o.box(Transform3D(Basis(Vector3.UP, yaw) * tl2, Vector3(mid.x, yy, mid.y)), Vector3(seg, 0.13, 0.1), Color(0.33, 0.23, 0.17), 0.14, 8)
	if gate and n >= 2:
		var l1 := ln * float(gate_i) / n
		var l2 := ln * float(n - gate_i - 1) / n
		cols.append(["b", a + dir * l1 * 0.5, Vector2(maxf(l1 * 0.5, 0.2), 0.15), yaw])
		cols.append(["b", b - dir * l2 * 0.5, Vector2(maxf(l2 * 0.5, 0.2), 0.15), yaw])
	else:
		cols.append(["b", (a + b) * 0.5, Vector2(ln * 0.5, 0.15), yaw])


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _barrel(o: W3DBuilder, p: Vector2, r: RandomNumberGenerator, cols: Array) -> void:
	if _scena("barile", o, p, 0.0, r, cols, [], true):
		return
	var n0 := o.v.size()
	_barrel_d(o, p, r, cols)
	o.segna_disegno(n0)


func _barrel_d(o: W3DBuilder, p: Vector2, r: RandomNumberGenerator, cols: Array) -> void:
	# barile disegnato (5 dic): botte panciuta un poco storta, due cerchi di ferro, coperchio di assi
	var t := Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.FORWARD, r.randf_range(-0.06, 0.06)), Vector3(p.x, 0, p.y))
	var legno := Color(0.27, 0.18, 0.11).lerp(Color(0.32, 0.2, 0.12), r.randf())
	o.parte("botte")
	o.tubo([t * Vector3.ZERO, t * Vector3(0, 0.48, 0), t * Vector3(0, 0.95, 0)], [0.38, 0.46, 0.38], 8, legno, 0.04, true, 0.0)
	for y in [0.22, 0.73]:
		o.parte("cerchio")
		o.tubo([t * Vector3(0, y - 0.045, 0), t * Vector3(0, y + 0.045, 0)], [0.445, 0.445], 8, Color(0.13, 0.12, 0.13), 0.02, false, 0.0)
	o.parte("coperchio")
	o.box(t * Transform3D(Basis(Vector3.UP, r.randf_range(-0.2, 0.2)), Vector3(0, 0.97, 0)), Vector3(0.62, 0.04, 0.12), Color(0.2, 0.13, 0.08), 0.0, 8)
	o.box(t * Transform3D(Basis(Vector3.UP, 1.57 + r.randf_range(-0.2, 0.2)), Vector3(0, 0.98, 0)), Vector3(0.5, 0.04, 0.1), Color(0.2, 0.13, 0.08), 0.0, 8)
	cols.append(["c", p, 0.45])


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _crate(o: W3DBuilder, p: Vector2, r: RandomNumberGenerator, cols: Array) -> void:
	if _scena("cassa", o, p, 0.0, r, cols, [], true):
		return
	var n0 := o.v.size()
	_crate_d(o, p, r, cols)
	o.segna_disegno(n0)


func _crate_d(o: W3DBuilder, p: Vector2, r: RandomNumberGenerator, cols: Array) -> void:
	# cassa disegnata (5 dic): un poco storta, coperchio di tre assi chiare con le fessure, traverse in diagonale
	var s := r.randf_range(0.7, 1.1)
	var t := Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.FORWARD, r.randf_range(-0.05, 0.05)), Vector3(p.x, 0, p.y))
	var legno := Color(0.28, 0.2, 0.13)
	o.parte("cassa")
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, s * 0.5, 0)), Vector3(s, s, s), legno, 0.0, 8)
	for k in 3:
		o.parte("asse")
		o.box(t * Transform3D(Basis(Vector3.UP, r.randf_range(-0.05, 0.05)), Vector3(0, s + 0.02, (k - 1) * s * 0.33)), Vector3(s * 1.04, 0.05, s * 0.29), legno.lightened(0.15 + r.randf() * 0.1), 0.0, 8)
	for sz in [-1.0, 1.0]:
		o.parte("traversa")
		o.box(t * Transform3D(Basis(Vector3.BACK, 0.785 * sz), Vector3(0, s * 0.5, sz * (s * 0.5 + 0.03))), Vector3(s * 1.25, 0.1, 0.05), Color(0.17, 0.12, 0.085), 0.0, 8)
	cols.append(["c", p, s * 0.7])


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _hay(o: W3DBuilder, p: Vector2, r: RandomNumberGenerator, cols: Array) -> void:
	if _scena("fieno", o, p, 0.0, r, cols, [], true):
		return
	var n0 := o.v.size()
	_hay_d(o, p, r, cols)
	o.segna_disegno(n0)


func _hay_d(o: W3DBuilder, p: Vector2, r: RandomNumberGenerator, cols: Array) -> void:
	var t := Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(p.x, 0, p.y))
	o.cyl(t, 1.0, 0.25, 1.35, 6, Color(0.34, 0.28, 0.14), 0.16)
	o.cyl(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)), 1.03, 1.03, 0.07, 6, Color(0.2, 0.15, 0.1), 0.1, false)
	cols.append(["c", p, 1.0])


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _woodpile(o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array) -> void:
	if _scena("legnaia", o, p, yaw, r, cols, [], false, "woodpile", 0.9):
		return
	var n0 := o.v.size()
	_woodpile_d(o, p, yaw, r, cols)
	o.segna_disegno(n0)


func _woodpile_d(o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array) -> void:
	var mk := _mark(o, cols, [])
	for row in 3:
		for i in 4 - row:
			var q := Vector3(p.x + (i - (3 - row) * 0.5 + 0.5) * 0.36, 0.18 + row * 0.3, p.y)
			var t := Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5), q)
			o.cyl(t, 0.17, 0.15, 1.5, 5, Color(0.2, 0.14, 0.1), 0.16)
	cols.append(["c", p, 0.9])
	_solid("woodpile", p, mk, o, cols, [], 0.9)


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _cart(o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array) -> void:
	if _scena("carro", o, p, yaw, r, cols, [], false, "cart", 1.1):
		return
	var n0 := o.v.size()
	_cart_d(o, p, yaw, r, cols)
	o.segna_disegno(n0)


func _cart_d(o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array) -> void:
	var mk := _mark(o, cols, [])
	var t := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, 0, p.y))
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.75, 0)), Vector3(2.2, 0.5, 1.3), Color(0.22, 0.15, 0.1), 0.14, 8)
	for sz in [-0.75, 0.75]:
		o.cyl(t * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.2, 0.5, sz - 0.07)), 0.5, 0.5, 0.14, 6, Color(0.14, 0.1, 0.07), 0.1)
	o.box(t * Transform3D(Basis(Vector3.FORWARD, 0.2), Vector3(1.9, 0.65, 0)), Vector3(1.6, 0.1, 0.12), Color(0.2, 0.14, 0.09), 0.1, 8)
	var ch := hash(Vector2i(roundi(p.x * 8.0), roundi(p.y * 8.0)))
	for cs in 3:
		var csf := float(cs)
		o.rock(t * Vector3(-0.6 + csf * 0.55, 1.15, sin(csf * 2.3) * 0.25), Vector3(0.55, 0.45, 0.5), Color(0.36, 0.31, 0.2) * (0.85 + 0.1 * csf), 0.14, 0.3, csf * 1.3)
	if ch % 2 == 0:
		o.box(t * Transform3D(Basis.IDENTITY, Vector3(0.55, 1.36, 0)), Vector3(1.0, 0.08, 1.1), Color(0.32, 0.14, 0.11), 0.1, 8)
	cols.append(["b", p, Vector2(1.3, 0.8), yaw])
	_solid("cart", p, mk, o, cols, [], 1.1)


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _bench(o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array) -> void:
	if _scena("panca", o, p, yaw, r, cols, [], false, "bench", 0.8):
		return
	var n0 := o.v.size()
	_bench_d(o, p, yaw, r, cols)
	o.segna_disegno(n0)


func _bench_d(o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array) -> void:
	var mk := _mark(o, cols, [])
	var t := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, 0, p.y))
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)), Vector3(1.8, 0.1, 0.5), WOOD * 1.2, 0.12, 8)
	for sx in [-0.7, 0.7]:
		o.box(t * Transform3D(Basis.IDENTITY, Vector3(sx, 0.25, 0)), Vector3(0.1, 0.5, 0.4), WOOD, 0.12, 8)
	cols.append(["b", p, Vector2(0.95, 0.3), yaw])
	_solid("bench", p, mk, o, cols, [], 0.8)


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _sign(o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array) -> void:
	if _scena("cartello", o, p, yaw, r, cols, [], false, "sign", 0.5):
		return
	var n0 := o.v.size()
	_sign_d(o, p, yaw, r, cols)
	o.segna_disegno(n0)


func _sign_d(o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array) -> void:
	var mk := _mark(o, cols, [])
	var t := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, 0, p.y))
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 1.1, 0)), Vector3(0.14, 2.2, 0.14), WOOD, 0.12, 8)
	o.box(t * Transform3D(Basis(Vector3.FORWARD, r.randf_range(-0.15, 0.15)), Vector3(0.45, 1.9, 0)), Vector3(1.1, 0.4, 0.08), WOOD * 1.3, 0.12, 8)
	cols.append(["c", p, 0.3])
	_solid("sign", p, mk, o, cols, [], 0.5)


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _scarecrow(o: W3DBuilder, p: Vector2, r: RandomNumberGenerator, cols: Array) -> void:
	if _scena("spaventapasseri", o, p, 0.0, r, cols, [], true, "scarecrow", 0.6):
		return
	var n0 := o.v.size()
	_scarecrow_d(o, p, r, cols)
	o.segna_disegno(n0)


func _scarecrow_d(o: W3DBuilder, p: Vector2, r: RandomNumberGenerator, cols: Array) -> void:
	var mk := _mark(o, cols, [])
	var t := Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randf_range(-0.1, 0.1)), Vector3(p.x, 0, p.y))
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 1.0, 0)), Vector3(0.12, 2.0, 0.12), WOOD, 0.1, 8)
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 1.55, 0)), Vector3(1.6, 0.1, 0.1), WOOD, 0.1, 8)
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 1.3, 0)), Vector3(0.5, 0.7, 0.3), Color(0.2, 0.13, 0.1), 0.2, 8)
	o.rock(Vector3(p.x, 2.2, p.y), Vector3(0.45, 0.45, 0.45), Color(0.45, 0.4, 0.3), 0.12, 0.25)
	cols.append(["c", p, 0.4])
	_solid("scarecrow", p, mk, o, cols, [], 0.6)


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _well(o: W3DBuilder, p: Vector2, r: RandomNumberGenerator, cols: Array) -> void:
	if _scena("pozzo", o, p, 0.0, r, cols, [], true):
		return
	var n0 := o.v.size()
	_well_d(o, p, r, cols)
	o.segna_disegno(n0)


func _well_d(o: W3DBuilder, p: Vector2, r: RandomNumberGenerator, cols: Array) -> void:
	for i in 10:
		var a := TAU * i / 10.0
		var q := Vector3(p.x + cos(a) * 0.95, 0.4, p.y + sin(a) * 0.95)
		o.box(Transform3D(Basis(Vector3.UP, -a), q), Vector3(0.5, 0.8, 0.7), Color(0.27, 0.265, 0.28), 0.16, 8)
	o.cyl(Transform3D(Basis.IDENTITY, Vector3(p.x, 0.5, p.y)), 0.8, 0.8, 0.02, 8, Color(0.02, 0.03, 0.05), 0.0)
	for sx in [-1.0, 1.0]:
		o.box(Transform3D(Basis.IDENTITY, Vector3(p.x + sx * 1.0, 1.3, p.y)), Vector3(0.14, 2.6, 0.14), WOOD, 0.1, 8)
	o.box(Transform3D(Basis.IDENTITY, Vector3(p.x, 2.55, p.y)), Vector3(2.3, 0.14, 0.14), WOOD, 0.1, 8)
	for sg in [-1.0, 1.0]:
		o.box(Transform3D(Basis(Vector3.RIGHT, sg * 0.55), Vector3(p.x, 2.95, p.y + sg * 0.5)), Vector3(2.8, 0.1, 1.2), Color(0.2, 0.13, 0.1), 0.12, 8)
	o.box(Transform3D(Basis.IDENTITY, Vector3(p.x, 3.3, p.y)), Vector3(2.8, 0.1, 0.1), Color(0.14, 0.1, 0.08), 0.08, 8)
	o.cyl(Transform3D(Basis.IDENTITY, Vector3(p.x + 1.5, 0.0, p.y + 1.0)), 0.22, 0.17, 0.32, 6, Color(0.3, 0.21, 0.13), 0.12)
	cols.append(["c", p, 1.25])


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _gallows(o: W3DBuilder, p: Vector2, r: RandomNumberGenerator, cols: Array) -> void:
	if _scena("forca", o, p, 0.0, r, cols, [], true):
		return
	var n0 := o.v.size()
	_gallows_d(o, p, r, cols)
	o.segna_disegno(n0)


func _gallows_d(o: W3DBuilder, p: Vector2, r: RandomNumberGenerator, cols: Array) -> void:
	var t := Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(p.x, 0, p.y))
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.25, 0)), Vector3(3.2, 0.5, 2.4), Color(0.2, 0.14, 0.1), 0.1, 8)
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(-1.2, 2.2, 0)), Vector3(0.28, 4.0, 0.28), WOOD, 0.1, 8)
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(-0.1, 4.05, 0)), Vector3(2.6, 0.26, 0.26), WOOD, 0.1, 8)
	o.box(t * Transform3D(Basis.IDENTITY, Vector3(0.7, 3.2, 0)), Vector3(0.05, 1.6, 0.05), Color(0.4, 0.35, 0.26), 0.1, 8)
	o.box(t * Transform3D(Basis(Vector3.FORWARD, 0.15), Vector3(0.7, 2.2, 0)), Vector3(0.4, 0.9, 0.25), Color(0.24, 0.2, 0.18), 0.14, 8)
	cols.append(["b", p, Vector2(1.7, 1.3), 0.0])


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _pyre(o: W3DBuilder, p: Vector2, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	if _scena("pira", o, p, 0.0, r, cols, lamps, true):
		return
	var n0 := o.v.size()
	_pyre_d(o, p, r, cols, lamps)
	o.segna_disegno(n0)


func _pyre_d(o: W3DBuilder, p: Vector2, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	for i in 7:
		var t := Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.FORWARD, r.randf_range(0.4, 1.2)), Vector3(p.x, 0.2, p.y))
		o.cyl(t, 0.12, 0.1, 1.7, 4, Color(0.13, 0.09, 0.07), 0.15)
	# la fiamma e' viva (fiamma.gd, la anima W3DSkin._live_flames): qui solo una brace
	o.cyl(Transform3D(Basis.IDENTITY, Vector3(p.x, 0.12, p.y)), 0.5, 0.4, 0.14, 6, Color(1.0, 0.36, 0.06, 0.1), 0.2)
	lamps.append(Vector4(p.x, 1.0, p.y, 1.9))
	cols.append(["c", p, 0.9])


func _ruin(o: W3DBuilder, p: Vector2, r: RandomNumberGenerator, cols: Array) -> void:
	var yaw := r.randf() * TAU
	var t := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, 0, p.y))
	for i in r.randi_range(2, 4):
		var len := r.randf_range(2.0, 4.2)
		var hh := r.randf_range(0.9, 2.8)
		var off := Vector3(r.randf_range(-3, 3), 0, r.randf_range(-3, 3))
		var rot := Basis(Vector3.UP, r.randf_range(0, PI))
		var y := 0.0
		while y < hh:
			var lw := len * (1.0 - y / (hh + 1.0)) * r.randf_range(0.7, 1.0)
			o.box(t * Transform3D(rot, off + Vector3(r.randf_range(-0.2, 0.2), y + 0.2, 0)), Vector3(lw, 0.4, 0.55), Color(0.28, 0.27, 0.27), 0.16, 8)
			y += 0.4
		cols.append(["b", p + Vector2(off.x, off.z).rotated(-yaw), Vector2(len * 0.5, 0.35), yaw + rot.get_euler().y])


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _lamp_post(o: W3DBuilder, p: Vector2, lamps: Array, cols: Array) -> void:
	var rl := RandomNumberGenerator.new()
	rl.seed = hash(Vector2i(roundi(p.x * 10.0), roundi(p.y * 10.0)))
	if _scena("lampione", o, p, 0.0, rl, cols, lamps, true):
		return
	var n0 := o.v.size()
	_lamp_post_d(o, p, lamps, cols)
	o.segna_disegno(n0)


func _lamp_post_d(o: W3DBuilder, p: Vector2, lamps: Array, cols: Array) -> void:
	# torcia su palo (7 dic): palo di legno, cesto di ferro e fiamma in cima. Niente braccio: dall'alto sembrava
	# un lampione stradale
	var rl := RandomNumberGenerator.new()
	rl.seed = hash(Vector2i(roundi(p.x * 10.0), roundi(p.y * 10.0))) ^ o.rn.randi()
	var b := Vector3(p.x, 0, p.y)
	var lean := Vector3(rl.randf_range(-0.08, 0.08), 0, rl.randf_range(-0.08, 0.08))
	var legno := Color(0.3, 0.19, 0.11)
	var ferro := Color(0.12, 0.1, 0.08)
	o.parte("piede")
	o.tubo([b, b + Vector3(0, 0.3, 0)], [0.32, 0.22], 6, Color(0.27, 0.25, 0.24), 0.1)
	o.parte("palo")
	var top := b + Vector3(0, 2.0, 0) + lean
	o.tubo([b, b + Vector3(0, 1.0, 0) + lean * 0.4, top], [0.15, 0.13, 0.11], 5, legno, 0.14)
	o.parte("cesto")
	o.tubo([top, top + Vector3(0, 0.28, 0)], [0.12, 0.27], 6, ferro, 0.08)
	var giro := rl.randf() * TAU
	for k in 4:
		var d := Vector3(1, 0, 0).rotated(Vector3.UP, giro + TAU * k / 4.0)
		o.tubo([top + Vector3(0, 0.22, 0) + d * 0.25, top + Vector3(0, 0.56, 0) + d * 0.33], [0.04, 0.015], 4, ferro, 0.06)
	o.parte("fiamma")
	var f0 := top + Vector3(0, 0.28, 0)
	o.tubo([f0, f0 + Vector3(0, 0.18, 0), f0 + Vector3(rl.randf_range(-0.08, 0.08), 0.62, rl.randf_range(-0.08, 0.08))], [0.2, 0.17, 0.0], 5, Color(1.0, 0.45, 0.08, 0.15), 0.12)
	for k in 3:
		var d2 := Vector3(1, 0, 0).rotated(Vector3.UP, giro + 0.6 + TAU * k / 3.0)
		o.tubo([f0 + d2 * 0.13, f0 + d2 * 0.22 + Vector3(0, rl.randf_range(0.3, 0.45), 0)], [0.09, 0.0], 4, Color(0.95, 0.28, 0.05, 0.15), 0.1)
	o.tubo([f0 + Vector3(0, 0.1, 0), f0 + Vector3(0, 0.5, 0)], [0.1, 0.0], 4, Color(1.0, 0.85, 0.35, 0.15), 0.0)
	lamps.append(Vector4(top.x, top.y + 0.5, top.z, 1.5))
	cols.append(["c", p, 0.3])


## pali e assi dei recinti (scene: palo_recinto, assi_recinto): disegnati, storti, nell'origine
## lastra di pietra del vialetto delle case (nell'origine)
func _lastra_d(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	o.parte("lastra")
	o.box(Transform3D(Basis(Vector3.UP, r.randf_range(-0.15, 0.15)), Vector3(0, 0.07, 0)), Vector3(0.55, 0.12, 0.5), Color(0.27, 0.26, 0.26).lerp(Color(0.3, 0.29, 0.27), r.randf()), 0.14, 8)


func _palo_recinto_d(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var h := r.randf_range(1.2, 1.8)
	var lean := Vector3(r.randf_range(-0.12, 0.12), 0, r.randf_range(-0.12, 0.12))
	o.parte("palo")
	o.tubo([Vector3.ZERO, Vector3(0, h * 0.5, 0) + lean * 0.5 + _jit(r, 0.04), Vector3(0, h, 0) + lean], [0.12, 0.1, 0.06], 5, Color(0.29, 0.2, 0.15).lerp(Color(0.24, 0.18, 0.14), r.randf()), 0.12)
	o.segna_disegno(0)


## due assi lunghe 1,6 lungo x (il recinto le allunga fino al palo dopo); ogni tanto una manca
func _assi_recinto_d(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var manca := r.randi_range(-2, 1)
	for k in 2:
		if k == manca:
			continue
		var y := 0.5 + k * 0.45
		var col := Color(0.33, 0.23, 0.17).lerp(Color(0.27, 0.19, 0.14), r.randf())
		o.parte("asse")
		o.tubo([Vector3(-0.85, y + r.randf_range(-0.05, 0.05), 0), Vector3(0, y - r.randf_range(0.0, 0.07), r.randf_range(-0.03, 0.03)), Vector3(0.85, y + r.randf_range(-0.05, 0.05), 0)], [0.065, 0.06, 0.065], 4, col, 0.12)
	o.segna_disegno(0)


## masso disegnato con i suoi sassi (scena masso): grigio medio, il gioco lo tinge col colore delle rocce del bioma
## e lo scala; nell'origine
func _masso_d(o: W3DBuilder, r: RandomNumberGenerator, cols: Array) -> void:
	var g := Color(0.5, 0.5, 0.5)
	o.parte("masso")
	o.palla(Vector3(0, 0.3, 0), Vector3(1.3, 0.85, 1.1) * r.randf_range(0.85, 1.1), g, 7, 4, 0.12)
	if r.randf() < 0.6:
		var a := r.randf() * TAU
		o.parte("masso")
		o.palla(Vector3(cos(a) * 0.8, 0.15, sin(a) * 0.8), Vector3(0.7, 0.5, 0.6), g.darkened(0.08), 6, 3, 0.12)
	for q in r.randi_range(3, 6):
		var a2 := r.randf() * TAU
		var d := r.randf_range(1.0, 1.8)
		var sz := r.randf_range(0.16, 0.4)
		o.parte("sasso")
		o.palla(Vector3(cos(a2) * d, sz * 0.25, sin(a2) * d), Vector3(sz, sz * 0.6, sz * 0.9), g.lightened(0.04), 5, 3, 0.15)
	cols.append(["c", Vector2.ZERO, 0.62])
	o.segna_disegno(0)


## le tombe del cimitero, disegnate (scene: lapide, croce, obelisco, sarcofago, tomba_aperta, tumulo, lapide_spezzata).
## Nell'origine, dritte: il cimitero le gira, le inclina e le tinge
func _tomba_d(o: W3DBuilder, tipo: String, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	var stone := Color(0.30, 0.30, 0.32)
	var t := Transform3D.IDENTITY
	match tipo:
		"lapide":
			var h := r.randf_range(1.5, 2.3)
			var w := r.randf_range(0.95, 1.3)
			var ct: Array = [Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0), Vector2(w * 0.5 + r.randf_range(-0.04, 0.04), h - w * 0.5)]
			for k in range(1, 6):
				var a := PI * k / 6.0
				ct.append(Vector2(cos(a) * w * 0.5, h - w * 0.5 + sin(a) * w * 0.5 * r.randf_range(0.9, 1.1)))
			ct.append(Vector2(-w * 0.5 + r.randf_range(-0.04, 0.04), h - w * 0.5))
			o.parte("lastra")
			o.lastra(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)), ct, 0.3, stone)
			o.parte("base")
			o.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0.05)), Vector3(w * 1.25, 0.2, 0.6), stone * 0.8, 0.0, 8)
			o.parte("incisioni")
			o.box(Transform3D(Basis.IDENTITY, Vector3(0, h * 0.55, -0.16)), Vector3(w * 0.45, 0.08, 0.04), stone * 0.55, 0.0, 8)
			o.box(Transform3D(Basis.IDENTITY, Vector3(0, h * 0.4, -0.16)), Vector3(w * 0.32, 0.07, 0.04), stone * 0.55, 0.0, 8)
			cols.append(["c", Vector2.ZERO, 0.6])
		"croce":
			var wood := r.randf() < 0.4
			var cc := Color(0.27, 0.19, 0.14) if wood else stone * 1.08
			var h2 := r.randf_range(2.0, 3.0)
			var y2 := h2 * 0.72
			o.parte("base")
			o.box(Transform3D(Basis(Vector3.UP, r.randf_range(-0.1, 0.1)), Vector3(0, 0.17, 0)), Vector3(0.9, 0.34, 0.9), stone * 0.8, 0.0, 8)
			o.parte("fusto")
			o.tubo([Vector3(0, 0.2, 0), Vector3(r.randf_range(-0.05, 0.05), h2 * 0.5, 0), Vector3(r.randf_range(-0.08, 0.08), h2, 0)], [0.16, 0.15, 0.13], 4, cc, 0.08)
			o.parte("braccio")
			o.tubo([Vector3(-0.68, y2 + r.randf_range(-0.06, 0.06), 0), Vector3(0, y2 + 0.03, 0), Vector3(0.68, y2 + r.randf_range(-0.06, 0.06), 0)], [0.13, 0.14, 0.13], 4, cc, 0.08)
			cols.append(["c", Vector2.ZERO, 0.55])
		"obelisco":
			var h3 := r.randf_range(2.6, 3.8)
			o.parte("base")
			o.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.28, 0)), Vector3(1.2, 0.56, 1.2), stone * 0.85, 0.0, 8)
			o.parte("fusto")
			o.tubo([Vector3(0, 0.55, 0), Vector3(r.randf_range(-0.06, 0.06), 0.55 + h3 * 0.5, 0), Vector3(r.randf_range(-0.1, 0.1), 0.55 + h3, 0), Vector3(r.randf_range(-0.1, 0.1), 1.05 + h3, 0)], [0.48, 0.32, 0.17, 0.0], 4, stone * 1.1, 0.06)
			cols.append(["c", Vector2.ZERO, 0.7])
		"sarcofago":
			o.parte("cassa")
			o.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.4, 0)), Vector3(1.3, 0.8, 2.5), stone * 0.9, 0.0, 8)
			o.parte("coperchio")
			o.box(Transform3D(Basis(Vector3.UP, r.randf_range(-0.12, 0.12)) * Basis(Vector3.FORWARD, r.randf_range(-0.06, 0.06)), Vector3(0.12, 0.9, 0.1)), Vector3(1.45, 0.2, 2.65), stone * 1.12, 0.0, 8)
			cols.append(["b", Vector2.ZERO, Vector2(0.78, 1.38), 0.0])
		"tomba_aperta":
			o.parte("buca")
			o.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.03, 0)), Vector3(1.15, 0.06, 2.3), Color(0.015, 0.012, 0.02), 0.0, 8)
			for sd in [-1.0, 1.0]:
				o.parte("terra")
				o.palla(Vector3(sd * 0.95, 0.12, r.randf_range(-0.4, 0.4)), Vector3(0.6, 0.4, 1.4), Color(0.19, 0.14, 0.11), 6, 3, 0.1)
			o.parte("asse")
			o.box(Transform3D(Basis(Vector3.FORWARD, r.randf_range(0.3, 0.5)), Vector3(0.1, 0.35, 0.3)), Vector3(0.14, 0.05, 1.5), WOOD, 0.0, 8)
			o.parte("asse")
			o.box(Transform3D(Basis(Vector3.UP, 0.2) * Basis(Vector3.FORWARD, -0.2), Vector3(0.3, 0.15, -0.5)), Vector3(0.14, 0.05, 1.2), WOOD, 0.0, 8)
			cols.append(["b", Vector2.ZERO, Vector2(0.6, 1.2), 0.0])
		"tumulo":
			o.parte("terra")
			o.palla(Vector3(0, 0.1, 0), Vector3(1.0, 0.45, 2.0), Color(0.2, 0.15, 0.11), 7, 4, 0.08)
			o.parte("croce")
			o.tubo([Vector3(0, 0.2, -1.0), Vector3(r.randf_range(-0.05, 0.05), 1.3, -1.0)], [0.06, 0.05], 4, WOOD, 0.08)
			o.tubo([Vector3(-0.28, 1.0, -1.0), Vector3(0.28, 1.0 + r.randf_range(-0.06, 0.06), -1.0)], [0.05, 0.05], 4, WOOD, 0.08)
			if r.randf() < 0.5:
				o.parte("lume")
				o.box(Transform3D(Basis.IDENTITY, Vector3(0.4, 0.14, -0.7)), Vector3(0.1, 0.2, 0.1), Color(0.95, 0.82, 0.55, 0.15), 0.0, 8)
				lamps.append(Vector4(0.4, 0.4, -0.7, 0.45))
			cols.append(["b", Vector2.ZERO, Vector2(0.55, 1.0), 0.0])
		"lapide_spezzata":
			var ct2: Array = [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 0.75 + r.randf() * 0.2), Vector2(0.25, 1.0 + r.randf() * 0.15),
				Vector2(0.05, 0.8), Vector2(-0.2, 1.05 + r.randf() * 0.1), Vector2(-0.5, 0.85)]
			o.parte("lastra")
			o.lastra(t, ct2, 0.3, stone)
			o.parte("pezzo")
			o.lastra(Transform3D(Basis(Vector3.RIGHT, -1.45) * Basis(Vector3.FORWARD, 0.3), Vector3(0.7, 0.12, 0.7)), [Vector2(-0.3, 0), Vector2(0.35, 0), Vector2(0.25, 0.5), Vector2(-0.2, 0.55)], 0.22, stone * 0.9)
			o.parte("sassi")
			o.palla(Vector3(-0.7, 0.08, 0.9), Vector3(0.35, 0.22, 0.3), stone * 0.85, 5, 3, 0.15)
			cols.append(["c", Vector2.ZERO, 0.6])
	o.segna_disegno(0)


# ------------------------------------------------------------------ personaggi: schegge taglienti, vista dall'alto
# Ogni personaggio e' un gruppo di schegge triangolari (come intagliate nel vetro o nella carta): silhouette espressiva,
# occhi che brillano, e una parte "fluente" (mantello, orecchie, coda, stracci) che ondeggia mentre cammina.
# Davanti = -Z (su, sullo schermo). Unita' = 16 px.
func _sh(b: W3DBuilder, a: Array, c: Array, w1: float, w2: float, col: Color, t := 0.4) -> void:
	b.shard(Vector3(a[0], a[1], a[2]), Vector3(c[0], c[1], c[2]), w1, w2, col, t)


func _shm(b: W3DBuilder, a: Array, c: Array, w1: float, w2: float, col: Color, t := 0.4) -> void:
	_sh(b, a, c, w1, w2, col, t)
	_sh(b, [-a[0], a[1], a[2]], [-c[0], c[1], c[2]], w1, w2, col, t)


func _glow(b: W3DBuilder, x: float, y: float, z: float, s: float, col: Color) -> void:
	b.shard(Vector3(x, y, z + 0.06), Vector3(x, y + 0.02, z - 0.1), s, s * 0.5, col, 0.5, 0.0, 0.0)


func _sword(b: W3DBuilder, x: float, y: float, blade: Color) -> void:
	_sh(b, [x, y, -0.35], [x + 0.06, y, -2.3], 0.1, 0.035, blade, 0.12)
	_sh(b, [x - 0.4, y, -0.35], [x + 0.4, y, -0.35], 0.07, 0.04, Color(0.55, 0.45, 0.2), 0.5)
	_sh(b, [x, y, -0.3], [x, y, 0.45], 0.06, 0.06, Color(0.25, 0.17, 0.1), 0.5)


func _sword_side(b: W3DBuilder, x: float, y: float, blade: Color) -> void:
	_sh(b, [x - 0.1, y, 0.0], [x + 1.9, y, 0.5], 0.1, 0.035, blade, 0.12)
	_sh(b, [x + 0.18, y, -0.38], [x + 0.3, y, 0.42], 0.07, 0.04, Color(0.55, 0.45, 0.2), 0.5)
	_sh(b, [x - 0.1, y, 0.0], [x - 0.65, y, -0.05], 0.06, 0.06, Color(0.25, 0.17, 0.1), 0.5)


func _bow(b: W3DBuilder, x: float, col: Color) -> void:
	for i in 4:
		var z0 := -1.2 + i * 0.6
		var z1 := z0 + 0.6
		var o0 := (1.0 - pow(z0 / 1.2, 2.0)) * 0.45
		var o1 := (1.0 - pow(z1 / 1.2, 2.0)) * 0.45
		_sh(b, [x - o0, 0.85, z0], [x - o1, 0.85, z1], 0.05, 0.05, col, 0.5)
	_sh(b, [x + 0.02, 0.85, -1.2], [x + 0.02, 0.85, 1.2], 0.012, 0.012, Color(0.8, 0.76, 0.65, 0.5), 0.5)


func _m_hero(b: W3DBuilder, f: W3DBuilder) -> void:
	var steel := Color(0.46, 0.47, 0.52)
	var hood := Color(0.36, 0.36, 0.40)
	_sh(b, [0, 0.1, 0.05], [0, 1.2, 0.0], 0.46, 0.36, Color(0.17, 0.16, 0.19), 0.55)
	_sh(b, [0, 0.95, 0.0], [0.12, 2.35, 0.18], 0.5, 0.5, hood, 0.3)
	_sh(b, [0, 1.25, -0.1], [0, 1.4, -0.7], 0.24, 0.22, Color(0.04, 0.04, 0.05), 0.5)
	_glow(b, -0.1, 1.38, -0.55, 0.06, Color(0.95, 0.8, 0.55, 0.2))
	_glow(b, 0.1, 1.38, -0.55, 0.06, Color(0.95, 0.8, 0.55, 0.2))
	_shm(b, [0.15, 1.12, 0.0], [0.82, 0.98, -0.02], 0.22, 0.17, steel, 0.5)
	_sh(b, [-0.7, 1.0, 0.0], [-0.55, 0.78, -0.55], 0.12, 0.1, steel * 0.8, 0.4)
	_sh(b, [0.7, 1.0, 0.0], [0.82, 0.92, -0.5], 0.13, 0.1, steel * 0.8, 0.4)
	_sword_side(b, 0.78, 0.92, Color(0.72, 0.74, 0.82, 0.8))
	# mantello e sciarpa: parte fluente
	_sh(f, [0, 1.15, 0.12], [0, 0.35, 2.0], 0.85, 0.05, Color(0.27, 0.08, 0.09), 0.3)
	_sh(f, [-0.3, 1.1, 0.12], [-1.0, 0.3, 1.55], 0.32, 0.04, Color(0.2, 0.07, 0.08), 0.35)
	_sh(f, [0.3, 1.1, 0.12], [1.0, 0.3, 1.55], 0.32, 0.04, Color(0.2, 0.07, 0.08), 0.35)
	_sh(f, [0.0, 1.2, 0.0], [0.3, 0.8, 1.1], 0.14, 0.03, Color(0.5, 0.11, 0.11), 0.4)


func _m_goblin(b: W3DBuilder, f: W3DBuilder, archer: bool) -> void:
	var skin := Color(0.40, 0.46, 0.31)
	var leather := Color(0.2, 0.16, 0.12)
	_sh(b, [0, 0.15, 0.15], [0, 1.0, -0.1], 0.42, 0.32, leather, 0.5)
	_sh(b, [0, 0.95, 0.05], [0, 1.6, -0.15], 0.66, 0.54, skin, 0.45)
	_sh(b, [0, 1.2, -0.3], [0, 1.12, -0.85], 0.1, 0.1, skin * 0.85, 0.4)
	_glow(b, -0.24, 1.4, -0.4, 0.1, Color(0.95, 0.82, 0.2, 0.2))
	_glow(b, 0.22, 1.4, -0.4, 0.08, Color(0.95, 0.82, 0.2, 0.2))
	for i in 3:
		_sh(b, [-0.16 + i * 0.16, 1.02, -0.45], [-0.16 + i * 0.16, 0.98, -0.62], 0.04, 0.03, Color(0.9, 0.87, 0.75), 0.5)
	_shm(b, [0.3, 0.85, 0.0], [0.58, 0.6, -0.5], 0.1, 0.08, skin, 0.4)
	_shm(b, [0.18, 0.0, 0.0], [0.2, 0.12, -0.6], 0.13, 0.08, skin * 0.8, 0.4)
	if archer:
		_bow(b, -0.7, Color(0.34, 0.26, 0.17))
		_sh(b, [0.15, 0.9, 0.3], [0.35, 1.55, 0.65], 0.16, 0.13, Color(0.28, 0.2, 0.13), 0.4)
		_sh(b, [0.3, 1.5, 0.6], [0.4, 1.75, 0.7], 0.05, 0.03, Color(0.72, 0.7, 0.62), 0.5)
	else:
		_sh(b, [0.58, 0.66, -0.45], [0.64, 0.72, -1.25], 0.07, 0.03, Color(0.66, 0.68, 0.72, 0.85), 0.2)
	# orecchie enormi e perizoma: parti fluenti
	_sh(f, [0.4, 1.38, 0.0], [1.9, 1.15, 0.35], 0.3, 0.05, skin, 0.35)
	_sh(f, [-0.4, 1.38, 0.0], [-1.9, 1.15, 0.35], 0.3, 0.05, skin, 0.35)
	_sh(f, [0, 0.5, 0.15], [0, 0.05, 0.65], 0.24, 0.03, leather, 0.4)


func _m_skel(b: W3DBuilder, f: W3DBuilder, archer: bool) -> void:
	var bone := Color(0.76, 0.74, 0.68)
	_sh(b, [0, 0.1, 0.1], [0, 1.25, 0.1], 0.07, 0.07, bone * 0.8, 0.5)
	for i in 4:
		_sh(b, [-0.5 + i * 0.03, 0.55 + i * 0.16, 0.05], [0.5 - i * 0.03, 0.55 + i * 0.16, 0.05], 0.24, 0.035, bone, 0.5)
	_sh(b, [0, 1.18, 0.0], [0, 1.85, -0.2], 0.52, 0.46, bone, 0.45)
	_sh(b, [0, 1.05, -0.15], [0, 1.0, -0.62], 0.26, 0.08, bone * 0.88, 0.5)
	_shm(b, [0.18, 1.58, -0.2], [0.18, 1.62, -0.55], 0.13, 0.09, Color(0.04, 0.03, 0.04), 0.5)
	_glow(b, -0.18, 1.62, -0.45, 0.05, Color(0.7, 0.88, 0.98, 0.2))
	_glow(b, 0.18, 1.62, -0.45, 0.05, Color(0.7, 0.88, 0.98, 0.2))
	_shm(b, [0.5, 1.05, 0.0], [0.62, 0.72, -0.55], 0.06, 0.06, bone, 0.4)
	_shm(b, [0.16, 0.0, 0.0], [0.18, 0.1, -0.55], 0.1, 0.06, bone * 0.85, 0.4)
	if archer:
		_bow(b, -0.8, Color(0.4, 0.34, 0.26))
		_sh(b, [0.2, 0.9, 0.3], [0.4, 1.6, 0.7], 0.17, 0.14, Color(0.42, 0.13, 0.13), 0.4)
	else:
		_sh(b, [-0.9, 0.8, -0.2], [-0.9, 0.98, -0.2], 0.6, 0.6, Color(0.54, 0.47, 0.32), 0.5)
		_sh(b, [-0.9, 0.95, -0.2], [-0.9, 1.15, -0.2], 0.12, 0.12, Color(0.4, 0.34, 0.22), 0.5)
		_sword(b, 0.82, 0.92, Color(0.55, 0.57, 0.63, 0.9))
	_sh(f, [0, 1.3, 0.12], [0, 0.2, 1.5], 0.55, 0.04, Color(0.17, 0.16, 0.2), 0.3)
	_sh(f, [-0.3, 1.2, 0.12], [-0.95, 0.15, 1.1], 0.25, 0.03, Color(0.15, 0.14, 0.18), 0.35)
	_sh(f, [0.3, 1.2, 0.12], [0.95, 0.15, 1.1], 0.25, 0.03, Color(0.15, 0.14, 0.18), 0.35)


func _m_ghoul(b: W3DBuilder, f: W3DBuilder) -> void:
	var skin := Color(0.5, 0.5, 0.49)
	_sh(b, [0, 0.2, 0.55], [0, 1.45, -0.05], 0.78, 0.66, skin * 0.85, 0.45)
	_sh(b, [0, 0.85, -0.2], [0, 1.05, -1.0], 0.46, 0.4, skin * 1.1, 0.45)
	_sh(b, [0, 0.88, -0.55], [0, 0.75, -1.0], 0.24, 0.08, Color(0.05, 0.03, 0.03), 0.5)
	for i in 5:
		_sh(b, [-0.2 + i * 0.1, 0.92, -0.8], [-0.2 + i * 0.1, 0.8, -1.02], 0.035, 0.03, Color(0.9, 0.88, 0.8), 0.5)
	_glow(b, -0.2, 1.08, -0.78, 0.08, Color(0.95, 0.85, 0.35, 0.2))
	_glow(b, 0.2, 1.08, -0.78, 0.08, Color(0.95, 0.85, 0.35, 0.2))
	_shm(b, [0.5, 0.95, 0.0], [0.85, 0.4, -1.5], 0.13, 0.1, skin * 0.9, 0.4)
	for sx in [-1.0, 1.0]:
		for k in 3:
			_sh(b, [sx * (0.85 + k * 0.08), 0.4, -1.45], [sx * (0.95 + k * 0.12), 0.3, -1.9], 0.04, 0.03, Color(0.82, 0.8, 0.72), 0.4)
	_shm(b, [0.25, 0.0, 0.2], [0.28, 0.14, -0.5], 0.16, 0.1, skin * 0.7, 0.4)
	_sh(f, [0, 1.2, 0.5], [0, 0.2, 1.7], 0.6, 0.04, Color(0.26, 0.26, 0.27), 0.3)
	_sh(f, [-0.4, 1.1, 0.4], [-1.1, 0.2, 1.3], 0.26, 0.03, Color(0.22, 0.22, 0.23), 0.35)
	_sh(f, [0.4, 1.1, 0.4], [1.1, 0.2, 1.3], 0.26, 0.03, Color(0.22, 0.22, 0.23), 0.35)


func _m_kobold(b: W3DBuilder, f: W3DBuilder) -> void:
	var skin := Color(0.38, 0.28, 0.2)
	_sh(b, [0, 0.1, 0.1], [0, 0.85, -0.05], 0.34, 0.28, Color(0.3, 0.22, 0.17), 0.5)
	_sh(b, [0, 0.8, 0.0], [0, 1.4, -0.1], 0.55, 0.46, skin, 0.45)
	_sh(b, [0, 0.98, -0.25], [0, 0.9, -0.8], 0.22, 0.16, skin * 1.15, 0.4)
	_shm(b, [0.2, 1.3, 0.0], [0.5, 2.05, 0.35], 0.09, 0.09, Color(0.84, 0.8, 0.68), 0.25)
	_glow(b, -0.22, 1.2, -0.38, 0.09, Color(0.95, 0.82, 0.25, 0.2))
	_glow(b, 0.2, 1.2, -0.38, 0.07, Color(0.95, 0.82, 0.25, 0.2))
	_shm(b, [0.35, 0.7, 0.0], [0.5, 0.5, -0.45], 0.08, 0.07, skin, 0.4)
	_shm(b, [0.14, 0.0, 0.0], [0.15, 0.1, -0.45], 0.1, 0.06, skin * 0.8, 0.4)
	_sh(b, [-0.55, 0.75, 0.5], [-0.6, 0.85, -2.3], 0.05, 0.05, Color(0.36, 0.26, 0.16), 0.5)
	_sh(b, [-0.6, 0.85, -2.1], [-0.62, 0.85, -2.7], 0.11, 0.04, Color(0.7, 0.72, 0.78, 0.9), 0.2)
	_sh(f, [0, 0.4, 0.2], [0.4, 0.15, 1.6], 0.14, 0.1, skin * 0.9, 0.3)
	_sh(f, [0, 0.5, 0.2], [-0.3, 0.3, 1.0], 0.1, 0.08, skin * 0.8, 0.4)


func _m_orc(b: W3DBuilder, f: W3DBuilder) -> void:
	var skin := Color(0.33, 0.40, 0.28)
	_sh(b, [0, 0.1, 0.1], [0, 1.45, -0.05], 0.92, 0.62, Color(0.2, 0.17, 0.14), 0.5)
	_sh(b, [0, 0.9, -0.2], [0, 1.1, -0.55], 0.5, 0.3, Color(0.32, 0.32, 0.28), 0.5)
	_sh(b, [0, 1.3, -0.05], [0, 1.75, -0.65], 0.42, 0.42, skin, 0.4)
	_glow(b, -0.17, 1.58, -0.45, 0.07, Color(0.95, 0.85, 0.3, 0.2))
	_glow(b, 0.17, 1.58, -0.45, 0.07, Color(0.95, 0.85, 0.3, 0.2))
	_shm(b, [0.17, 1.35, -0.45], [0.2, 1.82, -0.5], 0.06, 0.05, Color(0.92, 0.9, 0.82), 0.3)
	_shm(b, [0.8, 1.2, 0.0], [1.5, 1.75, -0.15], 0.17, 0.13, skin * 0.75, 0.25)
	_shm(b, [0.85, 1.0, 0.0], [1.0, 0.7, -0.7], 0.2, 0.17, skin, 0.4)
	_sh(b, [-1.15, 0.85, -0.3], [-1.15, 1.05, -0.3], 0.65, 0.65, Color(0.5, 0.5, 0.52), 0.5)
	for i in 6:
		var a := TAU * i / 6.0
		_sh(b, [-1.15 + cos(a) * 0.5, 1.0, -0.3 + sin(a) * 0.5], [-1.15 + cos(a) * 0.85, 1.12, -0.3 + sin(a) * 0.85], 0.07, 0.06, Color(0.6, 0.6, 0.62), 0.4)
	_sh(b, [1.1, 0.95, 0.4], [1.12, 0.98, -1.5], 0.07, 0.07, Color(0.3, 0.22, 0.14), 0.5)
	_sh(b, [1.1, 0.98, -1.2], [1.14, 0.98, -1.95], 0.5, 0.05, Color(0.6, 0.62, 0.67), 0.4)
	_shm(b, [0.3, 0.0, 0.0], [0.32, 0.15, -0.7], 0.22, 0.12, Color(0.12, 0.11, 0.1), 0.4)
	_sh(f, [0, 1.1, 0.4], [0, 0.4, 1.6], 0.5, 0.05, Color(0.18, 0.14, 0.12), 0.3)


func _m_wolf(b: W3DBuilder, f: W3DBuilder) -> void:
	var fur := Color(0.40, 0.40, 0.43)
	_sh(b, [0, 0.7, 1.0], [0, 0.78, -0.55], 0.4, 0.38, fur, 0.5)
	_sh(b, [0, 0.8, -0.4], [0, 0.62, -1.45], 0.32, 0.28, fur * 1.1, 0.4)
	_sh(b, [0, 0.62, -1.3], [0, 0.6, -1.75], 0.14, 0.1, Color(0.08, 0.07, 0.07), 0.5)
	_shm(b, [0.17, 0.95, -0.7], [0.3, 1.6, -0.6], 0.1, 0.05, fur * 0.8, 0.3)
	_glow(b, -0.14, 0.9, -1.15, 0.06, Color(0.95, 0.72, 0.4, 0.2))
	_glow(b, 0.14, 0.9, -1.15, 0.06, Color(0.95, 0.72, 0.4, 0.2))
	for i in 5:
		_sh(b, [0, 0.95, 0.7 - i * 0.28], [0, 1.4, 0.55 - i * 0.28], 0.06, 0.05, fur * 0.7, 0.3)
	for sx in [-0.28, 0.28]:
		_sh(b, [sx, 0.0, -0.55], [sx, 0.65, -0.5], 0.1, 0.08, fur * 0.7, 0.5)
		_sh(b, [sx, 0.0, 0.75], [sx, 0.65, 0.7], 0.1, 0.08, fur * 0.7, 0.5)
	_sh(f, [0, 0.8, 0.85], [0, 1.2, 2.4], 0.2, 0.12, fur * 0.85, 0.35)
	_sh(f, [0, 0.7, 0.85], [0.35, 0.85, 2.0], 0.12, 0.08, fur * 0.7, 0.4)


func _m_necro(b: W3DBuilder, f: W3DBuilder) -> void:
	var robe := Color(0.20, 0.15, 0.27)
	var trim := Color(0.34, 0.28, 0.42)
	_sh(b, [0, 0.1, 0.1], [0, 1.25, 0.0], 0.5, 0.4, robe, 0.55)
	_sh(b, [0, 0.95, 0.0], [0.1, 2.3, 0.15], 0.5, 0.5, Color(0.16, 0.12, 0.22), 0.3)
	_sh(b, [0, 1.25, -0.1], [0, 1.4, -0.72], 0.24, 0.22, Color(0.03, 0.03, 0.05), 0.5)
	_glow(b, -0.1, 1.38, -0.58, 0.07, Color(0.55, 0.95, 0.65, 0.2))
	_glow(b, 0.1, 1.38, -0.58, 0.07, Color(0.55, 0.95, 0.65, 0.2))
	_shm(b, [0.15, 1.1, 0.0], [0.78, 0.95, -0.1], 0.2, 0.15, trim, 0.5)
	_sh(b, [0.7, 0.95, 0.0], [0.8, 0.9, -0.55], 0.1, 0.08, Color(0.8, 0.78, 0.7), 0.4)
	# bastone con teschio
	_sh(b, [0.82, 0.9, 1.1], [0.84, 0.95, -1.6], 0.06, 0.05, Color(0.28, 0.2, 0.14), 0.5)
	_sh(b, [0.84, 1.0, -1.45], [0.86, 1.2, -2.1], 0.22, 0.2, Color(0.8, 0.78, 0.68), 0.45)
	_glow(b, 0.78, 1.28, -1.9, 0.05, Color(0.55, 0.95, 0.65, 0.2))
	_glow(b, 0.94, 1.28, -1.9, 0.05, Color(0.55, 0.95, 0.65, 0.2))
	_sh(b, [0.85, 1.1, -2.0], [0.85, 1.4, -2.6], 0.12, 0.12, Color(0.45, 0.95, 0.6, 0.15), 0.4)
	_sh(f, [0, 1.15, 0.12], [0, 0.3, 2.1], 0.9, 0.05, Color(0.16, 0.11, 0.23), 0.3)
	_sh(f, [-0.3, 1.1, 0.12], [-1.1, 0.25, 1.6], 0.34, 0.04, Color(0.13, 0.09, 0.19), 0.35)
	_sh(f, [0.3, 1.1, 0.12], [1.1, 0.25, 1.6], 0.34, 0.04, Color(0.13, 0.09, 0.19), 0.35)
	_sh(f, [0, 0.9, 0.2], [0.3, 0.5, 1.2], 0.12, 0.03, Color(0.4, 0.8, 0.5, 0.3), 0.4)


func _char_mesh(kind: String) -> ArrayMesh:
	var key := "model_" + kind
	if vox_cache.has(key):
		return vox_cache[key]
	_char_build(kind)
	return vox_cache[key]


func _char_flow(kind: String) -> ArrayMesh:
	_char_mesh(kind)
	return vox_cache["flow_" + kind]


func _char_build(kind: String) -> void:
	if W3DChars.has(kind):
		var mm: Array = W3DChars.build(kind)
		vox_cache["model_" + kind] = mm[0]
		vox_cache["flow_" + kind] = mm[1]
		return
	var b := W3DBuilder.new()
	var f := W3DBuilder.new()
	b.rn.seed = hash(kind)
	f.rn.seed = hash(kind) + 7
	match kind:
		"hero":
			_m_hero(b, f)
		"necro":
			_m_necro(b, f)
		"goblin":
			_m_goblin(b, f, false)
		"goblin_archer":
			_m_goblin(b, f, true)
		"skeleton":
			_m_skel(b, f, false)
		"skel_archer":
			_m_skel(b, f, true)
		"ghoul":
			_m_ghoul(b, f)
		"kobold":
			_m_kobold(b, f)
		"orc":
			_m_orc(b, f)
		"wolf":
			_m_wolf(b, f)
		_:
			_m_goblin(b, f, false)
	f.shift(-_pivot(kind))
	vox_cache["model_" + kind] = b.mesh()
	vox_cache["flow_" + kind] = f.mesh()


func _pivot(kind: String) -> Vector3:
	if W3DChars.has(kind):
		return W3DChars.pivot(kind)
	return Vector3(0, 0.8, 0.8) if kind == "wolf" else Vector3(0, 1.0, 0.1)


func _flow_anim(nd: Node3D, speed01: float, t: float) -> void:
	if not nd.has_meta("flow"):
		return
	var fl: Node3D = nd.get_meta("flow")
	fl.rotation.x = -0.32 * speed01 + sin(t * 6.0) * 0.1 * speed01 + sin(t * 1.7) * 0.05
	fl.rotation.y = sin(t * 4.3) * 0.14 * (0.3 + speed01)
	fl.rotation.z = sin(t * 5.1) * 0.06 * speed01


func _vox_mesh(sname: String, vox: float) -> ArrayMesh:
	if char_style == 0:
		return _char_mesh(sname)
	var key := "%s_%d" % [sname, char_style]
	if vox_cache.has(key):
		return vox_cache[key]
	var img: Image = Game.tex(sname).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var b := W3DBuilder.new()
	if char_style == 1:
		b.inflate(img, vox)
	else:
		b.voxel(img, vox)
	var m := b.mesh()
	vox_cache[key] = m
	return m


func _disc() -> ArrayMesh:
	if disc_mesh == null:
		var b := W3DBuilder.new()
		for i in 10:
			var a0 := TAU * i / 10.0
			var a1 := TAU * (i + 1) / 10.0
			b.tri(Vector3(0, 0.04, 0), Vector3(cos(a0) * 0.9, 0.04, sin(a0) * 0.8), Vector3(cos(a1) * 0.9, 0.04, sin(a1) * 0.8), Color(0.012, 0.01, 0.018))
		disc_mesh = b.mesh()
	return disc_mesh


func _vox_node(sname: String, vox: float) -> Node3D:
	var n := Node3D.new()
	var sd := MeshInstance3D.new()
	sd.visible = shadow_disc
	sd.mesh = _disc()
	sd.material_override = mat_chr
	sd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body := Node3D.new()
	n.add_child(body)
	var mi := MeshInstance3D.new()
	mi.mesh = _vox_mesh(sname, vox)
	mi.material_override = mat_chr
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	body.add_child(mi)
	if char_style == 0:
		var fm := _char_flow(sname)
		if fm.get_surface_count() > 0:
			var fl := Node3D.new()
			fl.position = _pivot(sname)
			var fi := MeshInstance3D.new()
			fi.mesh = fm
			fi.material_override = mat_chr
			fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			fl.add_child(fi)
			body.add_child(fl)
			n.set_meta("flow", fl)
	n.add_child(sd)
	vp.add_child(n)
	return n


func _build_hero() -> void:
	if hero != null and is_instance_valid(hero):
		hero.queue_free()
	hero = _vox_node(hero_kind, 0.075)
	hero_body = hero.get_child(0)
	for n in npcs:
		(n["node"] as Node3D).queue_free()
	npcs.clear()
	var rr := RandomNumberGenerator.new()
	rr.seed = seed_v + 99
	if lineup and not sheet:
		var kinds := ["hero", "goblin", "goblin_archer", "skeleton", "skel_archer", "ghoul", "kobold", "orc", "wolf"]
		for i in kinds.size():
			var nd := _vox_node(kinds[i], 0.075)
			var q := pos + Vector2(-6.6 + i * 1.65, 1.2)
			nd.position = Vector3(q.x, 0, q.y)
			npcs.append({"node": nd, "pos": q, "dir": Vector2.ZERO, "t": 999.0, "spd": 0.0, "ph": 0.0})
		return
	if not demo:
		for i in 14:
			_spawn_npc(rr)


func _spawn_npc(rr: RandomNumberGenerator) -> void:
	var ang := rr.randf() * TAU
	var rad := rr.randf_range(10.0, fade_a - 8.0)
	var q := pos + Vector2.from_angle(ang) * rad
	if _blocked(q, 0.5):
		return
	var kind: String = NPC_KINDS[rr.randi() % NPC_KINDS.size()]
	var nd := _vox_node(kind, 0.075)
	npcs.append({"node": nd, "pos": q, "dir": Vector2.from_angle(rr.randf() * TAU), "t": rr.randf_range(0.5, 3.0), "spd": rr.randf_range(1.4, 3.2), "ph": rr.randf() * 6.0})


func _face(nd: Node3D, dv: Vector2, dt: float, moving: bool) -> void:
	if char_style == 0:
		if moving:
			if nd == hero:
				nd.rotation.y = atan2(-dv.x, -dv.y)   # l'eroe gira all'istante
			else:
				nd.rotation.y = lerp_angle(nd.rotation.y, atan2(-dv.x, -dv.y), 1.0 - exp(-12.0 * dt))
	elif absf(dv.x) > 0.2:
		nd.scale.x = -1.0 if dv.x < 0.0 else 1.0
		nd.rotation.y = 0.0


func _npc_update(dt: float) -> void:
	var rr := RandomNumberGenerator.new()
	rr.randomize()
	for i in range(npcs.size() - 1, -1, -1):
		var n: Dictionary = npcs[i]
		n["t"] = float(n["t"]) - dt
		if float(n["t"]) <= 0.0:
			n["t"] = rr.randf_range(0.8, 3.0)
			n["dir"] = Vector2.from_angle(rr.randf() * TAU) if rr.randf() < 0.75 else Vector2.ZERO
		var dv: Vector2 = n["dir"]
		var np: Vector2 = n["pos"]
		if dv.length() > 0.1:
			var st := dv * float(n["spd"]) * dt
			if not _blocked(np + Vector2(st.x, 0), 0.4):
				np.x += st.x
			else:
				n["t"] = 0.0
			if not _blocked(np + Vector2(0, st.y), 0.4):
				np.y += st.y
			n["pos"] = np
			n["ph"] = float(n["ph"]) + dt * 9.0
		var nd: Node3D = n["node"]
		nd.position = Vector3(np.x, _height(np, 3.0), np.y)
		_face(nd, dv, dt, dv.length() > 0.1)
		_flow_anim(nd, 1.0 if dv.length() > 0.1 else 0.0, lamp_t + float(n["ph"]))
		(nd.get_child(0) as Node3D).position.y = absf(sin(float(n["ph"]))) * 0.06 if dv.length() > 0.1 else 0.0
		if np.distance_to(pos) > fade_a + 6.0:
			nd.queue_free()
			npcs.remove_at(i)
	if not lineup and npcs.size() < 14 and rr.randf() < 0.05:
		_spawn_npc(rr)


# ------------------------------------------------------------------ sprite dall'alto (assets/topdown)
var td_cells: Dictionary = {}


func td_has(name: String) -> bool:
	return ResourceLoader.exists("res://assets/topdown/%s.png" % name) and ResourceLoader.exists("res://assets/topdown/%s_h.png" % name)


func td_get(name: String) -> Dictionary:
	if td_cells.has(name):
		return td_cells[name]
	var im: Image = (load("res://assets/topdown/%s.png" % name) as Texture2D).get_image()
	var hm: Image = (load("res://assets/topdown/%s_h.png" % name) as Texture2D).get_image()
	for q in [im, hm]:
		if (q as Image).is_compressed():
			(q as Image).decompress()
		(q as Image).convert(Image.FORMAT_RGBA8)
	var b := W3DBuilder.new()
	var cells := b.hcells(im, hm, TD_STEP)
	var res := {"cells": cells, "w": im.get_width() / TD_STEP}
	td_cells[name] = res
	return res


func td_mesh(name: String) -> ArrayMesh:
	var key := "tdm_" + name
	if vox_cache.has(key):
		return vox_cache[key]
	var d := td_get(name)
	var b := W3DBuilder.new()
	b.build_cells(d["cells"], int(d["w"]), TD_VOX * TD_STEP)
	var m := b.mesh()
	vox_cache[key] = m
	return m


# ------------------------------------------------------------------ mockup: sprite originale | 3D esatto | modello stilizzato
func _exact_mesh(kind: String) -> ArrayMesh:
	var key := "exact_" + kind
	if vox_cache.has(key):
		return vox_cache[key]
	var img: Image = Game.tex(kind).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var b := W3DBuilder.new()
	b.voxel(img, 0.078, 2, 3)
	var m := b.mesh()
	vox_cache[key] = m
	return m


func _topdown_mesh(kind: String) -> ArrayMesh:
	var key := "td_" + kind
	if vox_cache.has(key):
		return vox_cache[key]
	var img: Image = Game.tex(kind).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var b := W3DBuilder.new()
	b.topdown(img, 1.0 / 16.0 * 1.1)
	var m := b.mesh()
	vox_cache[key] = m
	return m


func _build_sheet() -> void:
	var kinds: Array = W3DChars.KINDS
	for i in kinds.size():
		var kind: String = kinds[i]
		var col := i % 3
		var row := i / 3
		var x0 := col * 9.4 - 9.4
		var z0 := row * 4.4
		# sprite originale, disteso a terra
		var sp := Sprite3D.new()
		sp.texture = Game.tex(kind)
		sp.pixel_size = 0.078
		sp.rotation_degrees = Vector3(-90, 0, 0)
		sp.position = Vector3(x0 - 3.3, 0.06, z0 - 0.5)
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sp.shaded = false
		vp.add_child(sp)
		# 3D esatto: ogni pixel un cubetto
		var ex := Node3D.new()
		var mi := MeshInstance3D.new()
		mi.mesh = _exact_mesh(kind)
		mi.material_override = mat_chr
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		ex.add_child(mi)
		ex.position = Vector3(x0 - 1.1, 0, z0 - 0.5)
		vp.add_child(ex)
		# 3D esatto DALL'ALTO: lo stesso sprite ricostruito come solido e letto dall'alto
		var td := Node3D.new()
		var tmi := MeshInstance3D.new()
		tmi.mesh = td_mesh(kind) if td_has(kind) else _topdown_mesh(kind)
		tmi.material_override = mat_chr
		tmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		td.add_child(tmi)
		td.position = Vector3(x0 + 1.1, 0, z0)
		vp.add_child(td)
		# modello stilizzato
		var nd := _vox_node(kind, 0.075)
		nd.position = Vector3(x0 + 3.3, 0, z0)
		nd.scale = Vector3.ONE * 0.8
		# etichetta
		var lb := Label3D.new()
		lb.text = kind.to_upper()
		lb.font = Game.font()
		lb.font_size = 36
		lb.pixel_size = 0.016
		lb.rotation_degrees = Vector3(-90, 0, 0)
		lb.modulate = Color(1, 0.9, 0.5)
		lb.outline_size = 8
		lb.no_depth_test = true
		lb.position = Vector3(x0, 0.2, z0 + 1.8)
		vp.add_child(lb)
	hero.visible = false


# ------------------------------------------------------------------ gioco
func _col_hit(cl: Array, p: Vector2, rr: float) -> bool:
	if cl[0] == "c":
		return p.distance_to(cl[1]) < cl[2] + rr
	var c: Vector2 = cl[1]
	var half: Vector2 = cl[2]
	var yw: float = cl[3]
	var dx2 := p.x - c.x
	var dz2 := p.y - c.y
	var lx := dx2 * cos(yw) - dz2 * sin(yw)
	var lz := dx2 * sin(yw) + dz2 * cos(yw)
	var qx := clampf(lx, -half.x, half.x)
	var qz := clampf(lz, -half.y, half.y)
	return Vector2(lx - qx, lz - qz).length() < rr


## gli ostacoli di un blocco (o di una grande struttura) divisi a caselle: si controllano solo quelli accanto al punto
## invece di tutti (28-31 dic: con molti che camminano vicino alle case era la spesa piu' grossa). La griglia si fa al
## primo controllo e sta dentro il blocco; chi toglie o rimette ostacoli la butta con `colli_cambiati`
const CASELLA := 2.0


static func colli_cambiati(d: Dictionary) -> void:
	d.erase("griglia")


func _griglia(d: Dictionary) -> Dictionary:
	var cols: Array = d["cols"]
	var g: Variant = d.get("griglia")
	if g != null and int(g["n"]) == cols.size():
		return g
	var caselle := {}
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for cl: Array in cols:
		var c: Vector2 = cl[1]
		var e: Vector2
		if cl[0] == "c":
			e = Vector2(float(cl[2]), float(cl[2]))
		else:
			var h: Vector2 = cl[2]
			var ca := absf(cos(float(cl[3])))
			var sa := absf(sin(float(cl[3])))
			e = Vector2(ca * h.x + sa * h.y, sa * h.x + ca * h.y)
		lo = lo.min(c - e)
		hi = hi.max(c + e)
		for z in range(floori((c.y - e.y) / CASELLA), floori((c.y + e.y) / CASELLA) + 1):
			for x in range(floori((c.x - e.x) / CASELLA), floori((c.x + e.x) / CASELLA) + 1):
				var k := Vector2i(x, z)
				if not caselle.has(k):
					caselle[k] = []
				(caselle[k] as Array).append(cl)
	var nuova := {"n": cols.size(), "caselle": caselle, "lo": lo, "hi": hi}
	d["griglia"] = nuova
	return nuova


func _urta(d: Dictionary, p: Vector2, rr: float) -> bool:
	var g := _griglia(d)
	var lo: Vector2 = g["lo"]
	var hi: Vector2 = g["hi"]
	if p.x + rr < lo.x or p.y + rr < lo.y or p.x - rr > hi.x or p.y - rr > hi.y:
		return false
	var caselle: Dictionary = g["caselle"]
	for z in range(floori((p.y - rr) / CASELLA), floori((p.y + rr) / CASELLA) + 1):
		for x in range(floori((p.x - rr) / CASELLA), floori((p.x + rr) / CASELLA) + 1):
			var k := Vector2i(x, z)
			if caselle.has(k):
				for cl: Array in caselle[k]:
					if _col_hit(cl, p, rr):
						return true
	return false


func _blocked(p: Vector2, rr: float) -> bool:
	var pc := Vector2i(floori(p.x / CHS), floori(p.y / CHS))
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var k := pc + Vector2i(dx, dz)
			if chunks.has(k) and _urta(chunks[k], p, rr):
				return true
	# grandi strutture: le collisioni stanno in una lista a parte, perche' si estendono oltre i blocchi vicini
	for mc in mega_cols.values():
		if p.distance_to(mc["c"]) > float(mc["r"]) + 4.0:
			continue
		if _urta(mc, p, rr):
			return true
	return false


func _process(dt: float) -> void:
	var dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1
	var moving := dir.length() > 0.1
	if moving:
		dir = dir.normalized()
	var step := dir * SPEED * dt
	if combat != null:
		combat.w_dir = dir
		step = combat.hero_step(dir, dt)
	if moving and (combat == null or combat.free_turn()):
		facing = dir
	if step.length() > 0.0001:
		if not _blocked(pos + Vector2(step.x, 0), 0.34):
			pos.x += step.x
		if not _blocked(pos + Vector2(0, step.y), 0.34):
			pos.y += step.y
	if moving:
		bob_t += dt * 11.0
	if combat != null:
		combat.update(dt)
	hero.position = Vector3(pos.x, _height(pos, 3.0), pos.y)
	if sheet:
		hero.visible = false
	_face(hero, facing, dt, moving or (combat != null and not combat.free_turn()))
	if combat != null and char_style == 0:
		hero.rotation.y += combat.swing_offset()
	hero_body.position.y = absf(sin(bob_t)) * 0.07 if moving else 0.0
	hero_body.rotation.z = sin(bob_t) * 0.05 if moving else 0.0
	_flow_anim(hero, 1.0 if moving else 0.0, lamp_t)
	_npc_update(dt)
	_update_cam()
	RenderingServer.global_shader_parameter_set("w3d_player", Vector3(pos.x, 0, pos.y))
	if shots.is_empty():
		if Engine.get_process_frames() % 2 == 0:
			_stream(false)
		_run_jobs(5.0)
	lamp_t += dt
	if Engine.get_process_frames() % 90 == 0:
		print("W3D fps=", Engine.get_frames_per_second(), " blocchi=", chunks.size(), " coda=", jobs.size(), " gen_ms=", snappedf(gen_ms, 0.1))
	_update_lamps()
	_mp("curve", curve)
	_mp("fade_a", fade_a)
	_mp("fade_b", fade_a + 18.0)
	_mp("hero_glow", 0.0 if lineup else 1.0)
	mat.set_shader_parameter("patt", 1.0 if patterns else 0.0)
	mat_chr.set_shader_parameter("patt", 0.0)
	post_rect.material = null if nofx else post_mat
	hud.text = Loc.t("WASD muovi  SPAZIO colpo  L pesante  SHIFT rotolata  Q fiala  E falo'  ESC esci   |   F2/F3 curva %.3f  F4/F5 bolla  F6 filtro  F7 nuovo  F8 pixel  F9 UFO-cam  T trame  C personaggi   %d FPS") % [curve, Engine.get_frames_per_second()]
	if not shots.is_empty():
		_shot_step()


## i materiali dei personaggi disegnati (scenes/personaggi) che sono nel mondo: prendono la stessa luce dei personaggi
var disegno_mats := {}
const DISEGNO_LUCE := ["lamps", "lamp_col", "hero_glow", "floor_min", "lamp_cap", "fade_a", "fade_b"]


func _mp(k: String, v: Variant) -> void:
	if k in DISEGNO_LUCE:
		for dm in disegno_mats.values():
			if k != "lamp_cap":       # i personaggi hanno il loro tetto (CHAR_LAMP_CAP)
				(dm as ShaderMaterial).set_shader_parameter(k, v)
	mat.set_shader_parameter(k, v)
	mat_chr.set_shader_parameter(k, v)
	mat_prop.set_shader_parameter(k, v)
	if mat_ground != null:
		mat_ground.set_shader_parameter(k, v)
	if k in ["curve", "fade_a", "fade_b"]:
		for om in extra_mats:
			(om as ShaderMaterial).set_shader_parameter(k, v)


var vr_tavolo := false     # VR: il mondo e' in miniatura sul tavolo (vr_modo.gd): piano, senza curvatura
var vr_raggio := 0.0       # VR: fin dove deve essere costruito il mondo per riempire il tavolo
var elev_y := 0.0          # quota del terreno sotto il giocatore (la camera la segue)

# prova della camera inclinata (F4): gradi sull'orizzonte, 90 = dall'alto a piombo
const TILTS := [90.0, 72.0, 60.0, 48.0]
var tilt_i := 0
var cam_off := Vector2.ZERO     # la camera guarda piu' in la' dell'eroe (scontri coi colossi: tutti e due in quadro)
var tilt_gradi := 0.0         # > 0: inclinazione decisa da chi la chiede (la conca della Cosa: quasi isometrica), al posto di TILTS
var fov_forzato := 0.0        # > 0: obiettivo diverso dal solito (stretto = piu' isometrico)


func _update_cam() -> void:
	# UFO Camera Transition System
	if ufo_cam_active:
		ufo_cam_target_rot_x = -75.0
		ufo_cam_target_h = 55.0
		ufo_cam_target_fov = 45.0
	else:
		var ang := tilt_gradi if tilt_gradi > 0.0 else float(TILTS[tilt_i])
		ufo_cam_target_rot_x = -ang
		ufo_cam_target_h = cam_h * sin(deg_to_rad(ang))      # l'eroe resta alla stessa distanza
		ufo_cam_target_fov = fov_forzato if fov_forzato > 0.0 else 38.6

	# Smooth interpolation
	cam.rotation_degrees.x = lerp(cam.rotation_degrees.x, ufo_cam_target_rot_x, 1.0 - exp(-get_process_delta_time() * ufo_cam_transition_speed))
	cam.position.y = lerp(cam.position.y, ufo_cam_target_h + elev_y, 1.0 - exp(-get_process_delta_time() * ufo_cam_transition_speed))
	cam.fov = lerp(cam.fov, ufo_cam_target_fov, 1.0 - exp(-get_process_delta_time() * ufo_cam_transition_speed))

	cam.position.x = pos.x + cam_off.x + randf_range(-shake, shake) * 0.25

	cam.position.z = pos.y + cam_off.y + randf_range(-shake, shake) * 0.25
	if not ufo_cam_active:
		# arretra verso sud di quanto serve a tenere l'eroe al centro (a 90 gradi e' zero)
		cam.position.z += cam_h * maxf(cos(deg_to_rad(-cam.rotation_degrees.x)), 0.0)


func _update_lamps() -> void:
	var cand: Array = []
	for k in chunks:
		for l in chunks[k]["lamps"]:
			var lv: Vector4 = l
			cand.append([Vector2(lv.x, lv.z).distance_squared_to(pos), lv])
	cand.sort_custom(func(a, b): return a[0] < b[0])
	var arr := PackedVector4Array()
	for i in 16:
		if i < cand.size():
			var lv: Vector4 = cand[i][1]
			var fl := 1.0 + sin(lamp_t * 11.0 + lv.x * 3.1) * 0.09 + sin(lamp_t * 23.0 + lv.z) * 0.05
			arr.append(Vector4(lv.x, lv.y, lv.z, lv.w * fl))
		else:
			arr.append(Vector4(0, 0, 0, 0))
	_mp("lamps", arr)


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.keycode:
			KEY_ESCAPE:
				get_tree().change_scene_to_file("res://scenes/main.tscn")
			KEY_F2:
				curve = minf(curve + 0.002, 0.04)
			KEY_F3:
				curve = maxf(curve - 0.002, 0.0)
			KEY_F4:
				fade_a = minf(fade_a + 6.0, 90.0)
			KEY_F5:
				fade_a = maxf(fade_a - 6.0, 24.0)
			KEY_F6:
				nofx = not nofx
			KEY_F7:
				seed_v = randi() % 100000
				_new_world()
			KEY_F8:
				res_i = (res_i + 1) % RES.size()
				vp.size = RES[res_i]
				post_mat.set_shader_parameter("px", Vector2(RES[res_i]))
			KEY_F9:
				ufo_cam_active = not ufo_cam_active
				print("UFO Camera Mode: ", "ON" if ufo_cam_active else "OFF")
			KEY_F10:
				if combat and not combat.ufo_wave_active:
					combat.start_ufo_wave()
				elif combat and combat.ufo_wave_active:
					combat._end_ufo_wave()
			KEY_T:
				patterns = not patterns
			KEY_C:
				char_style = (char_style + 1) % 3
				_build_hero()


func _shot_step() -> void:
	if shot_i >= shots.size():
		get_tree().quit()
		return
	shot_wait += 1
	if shot_wait == 1:
		if not lineup or sheet:
			pos = shots[shot_i]
		_stream(true)
		_update_cam()
	elif shot_wait == 8:
		get_viewport().get_texture().get_image().save_png("user://w3d_%d.png" % shot_i)
		shot_i += 1
		shot_wait = 0


# ------------------------------------------------------------------ editor del mondo (F12 nel gioco)
## Le modifiche sono in coordinate del mondo 3D (non cambiano se si sposta world_off) e si applicano a ogni blocco quando nasce:
## prima la gomma toglie i triangoli, le collisioni, le luci e le porte generate nelle zone cancellate, poi si aggiungono gli oggetti piazzati.
const ED_CAT := [["house", "Casa", true], ["chapel", "Cappella", true], ["mausoleum", "Mausoleo", true], ["tree", "Albero morto", false],
		["bush", "Cespuglio", false], ["rock", "Masso", true], ["log", "Tronco caduto", false], ["barrel", "Botte", false],
		["crate", "Cassa", false], ["hay", "Fieno", false], ["woodpile", "Legna", true], ["cart", "Carro", true], ["bench", "Panca", true],
		["sign", "Cartello", true], ["scarecrow", "Spaventapasseri", false], ["well", "Pozzo", false], ["gallows", "Forca", false],
		["pyre", "Pira", false], ["ruin", "Rovina", false], ["lamp", "Lampione", false], ["grave", "Tomba", false],
		["field", "Campo di grano", true], ["veg", "Vegetazione", true]]
var ed_adds: Array = []      # {k, x, z, yaw, s}
var ed_erase: Array = []     # [x, z, raggio]
var ed_hide: Array = []      # oggetti del gioco nascosti: [x*100, z*100] arrotondati
var ed_hide_keys: Dictionary = {}
var ed_props: Array = []     # oggetti-nodo dei dungeon/case: {t:"mv",k,ox,oy,dx,dy} sposta, {t:"del",k,ox,oy} nasconde, {t:"add",k,cx,cy} aggiunge
var ed_loaded := false
var ed_areas: Dictionary = {}
## OGGETTI PIAZZATI COME SCENE DI GODOT (5 dic): gli oggetti di OggettiScene messi a mano (editor F12) stanno in
## scenes/mondo/piazzati/<area>.tscn, un nodo per oggetto (un'istanza della sua scena in scenes/oggetti/): in Godot si
## spostano, girano, scalano, cancellano, duplicano; con "Figli modificabili" si cambia anche un oggetto solo.
## Coordinate del nodo = coordinate del mondo 3D (x, z). Nelle modifiche dell'editor sono {"k": "scena:#<n>"}.
const ED_PIAZZATI := "res://scenes/mondo/piazzati/"
var ed_scene_nodes: Dictionary = {}      # n -> il nodo letto dalla scena (fuori dall'albero)
var ed_scene_flat: Dictionary = {}       # "#n" -> l'oggetto appiattito (vertici, colori, collisioni, luci)
var ed_scene_edit: Dictionary = {}       # n -> true se in Godot ha i figli modificabili
var ed_scene_next := 1
var ed_area_key := ""


func ed_load() -> void:
	if ed_loaded:
		return
	ed_loaded = true
	ed_areas.clear()
	_ed_load_piazzati()


## legge gli oggetti piazzati (scene di Godot) e li aggiunge alle modifiche della loro area
func _ed_load_piazzati() -> void:
	var files := {}           # area -> percorso (quelli in user:// vincono: scritti dall'exe)
	var dirs: Array = [ED_PIAZZATI]
	if not OS.has_feature("editor"):
		dirs.append("user://piazzati/")
	for dir: String in dirs:
		if not DirAccess.dir_exists_absolute(dir):
			continue
		for f in DirAccess.get_files_at(dir):
			var ff := f.trim_suffix(".remap")
			if ff.ends_with(".tscn"):
				files[ff.get_basename()] = dir + ff
	for key: String in files:
		var ps := ResourceLoader.load(files[key], "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		if ps == null:
			continue
		var root := ps.instantiate()
		var area := str(root.get_meta("area", key))
		if not ed_areas.has(area):
			ed_areas[area] = {"add": [], "erase": [], "hide": [], "props": []}
		var adds: Array = ed_areas[area].get("add", [])
		for ch in root.get_children():
			if not (ch is Node3D):
				continue
			var n3 := ch as Node3D
			var n := ed_scene_next
			ed_scene_next += 1
			ed_scene_edit[n] = root.is_editable_instance(n3)
			root.remove_child(n3)
			ed_scene_nodes[n] = n3
			var piatto := OggettiScene.appiattisci(n3)
			if n3.scene_file_path.get_base_dir().get_file() in AlberiNuovi.TIPI:
				piatto["path"] = n3.scene_file_path      # con la grafica nuova anche gli oggetti piazzati a mano usano il modello rifatto
			ed_scene_flat["#%d" % n] = piatto
			adds.append({"k": "scena:#%d" % n, "x": snappedf(n3.position.x, 0.001), "z": snappedf(n3.position.z, 0.001),
				"yaw": n3.rotation.y, "sc": n3.scale.x, "s": 0})
		ed_areas[area]["add"] = adds
		root.free()


## salva gli oggetti piazzati di ogni area come scena; dal gioco lanciato da Godot nel progetto, dall'exe in user:// e,
## se la trova, anche nella cartella del progetto (come w3d_edits.json)
func _ed_save_piazzati() -> void:
	var dirs: Array = []
	if OS.has_feature("editor"):
		dirs.append(ProjectSettings.globalize_path(ED_PIAZZATI))
	else:
		dirs.append(ProjectSettings.globalize_path("user://piazzati/"))
		var proj := OS.get_executable_path().get_base_dir().path_join("../godot").simplify_path()
		if FileAccess.file_exists(proj.path_join("project.godot")):
			dirs.append(proj.path_join("scenes/mondo/piazzati"))
	for area: String in ed_areas:
		var adds: Array = ed_areas[area].get("add", [])
		var mine: Array = adds.filter(func(a: Dictionary) -> bool: return str(a["k"]).begins_with("scena:"))
		var fname := area.replace("|", "_").replace(":", "_") + ".tscn"
		var had := false
		for dir: String in dirs:
			had = had or FileAccess.file_exists(dir.path_join(fname))
		if mine.is_empty() and not had:
			continue
		var root := Node3D.new()
		root.name = "Piazzati"
		root.set_meta("area", area)
		root.set_meta("nota", "Oggetti piazzati a mano nell'area %s: coordinate = mondo 3D. Si modificano qui o con F12 nel gioco." % area)
		var conta := {}
		for a: Dictionary in mine:
			var ref := str(a["k"]).substr(6)
			var node: Node3D = null
			var editable := false
			if ref.begins_with("#") and ed_scene_nodes.has(int(ref.substr(1))):
				node = (ed_scene_nodes[int(ref.substr(1))] as Node3D).duplicate()
				editable = bool(ed_scene_edit.get(int(ref.substr(1)), false))
			elif ref.begins_with("res://") and ResourceLoader.exists(ref):
				node = (load(ref) as PackedScene).instantiate() as Node3D
			if node == null:
				continue
			var tipo := (node.scene_file_path.get_base_dir().get_file() if node.scene_file_path != "" else "oggetto")
			conta[tipo] = int(conta.get(tipo, 0)) + 1
			node.name = "%s_%d" % [tipo, conta[tipo]]
			node.transform = Transform3D(Basis(Vector3.UP, float(a["yaw"])) * Basis.from_scale(Vector3.ONE * float(a.get("sc", 1.0))), Vector3(float(a["x"]), 0.0, float(a["z"])))
			root.add_child(node)
			node.owner = root
			if editable:
				root.set_editable_instance(node, true)
		var ps := PackedScene.new()
		if ps.pack(root) == OK:
			for dir: String in dirs:
				DirAccess.make_dir_recursive_absolute(dir)
				ResourceSaver.save(ps, dir.path_join(fname))
		root.free()


## le modifiche da scrivere nel json: senza gli oggetti piazzati come scene (stanno nei loro .tscn)
func _ed_areas_json() -> Dictionary:
	var out := {}
	for area: String in ed_areas:
		var d: Dictionary = (ed_areas[area] as Dictionary).duplicate()
		d["add"] = (d.get("add", []) as Array).filter(func(a: Dictionary) -> bool: return not str(a["k"]).begins_with("scena:"))
		out[area] = d
	return out


func ed_set_area(area_key: String) -> void:
	if not ed_loaded:
		ed_load()
	if ed_area_key == area_key:
		return
	ed_area_key = area_key
	var d: Dictionary = ed_areas.get(area_key, {})
	ed_adds = (d.get("add", []) as Array).duplicate(true)
	ed_erase = (d.get("erase", []) as Array).duplicate(true)
	ed_hide = (d.get("hide", []) as Array).duplicate(true)
	ed_props = (d.get("props", []) as Array).duplicate(true)
	ed_hide_sync()


## il vecchio editor in-game non scrive piu': si modifica solo in Godot
func ed_save() -> String:
	return ""


const ED_NATIVE_YAW := ["house", "chapel", "mausoleum", "woodpile", "cart", "bench", "sign", "field", "veg", "dec:sarc", "dec:coffin", "dec:altar", "dec:rack",
		"dec:chest", "dec:statue", "dec:barrels", "dec:beam", "dec:w_pillar", "dec:w_skulls", "dec:w_niche", "dec:w_banner", "dec:w_chains", "dec:w_web"]
const ED_NATIVE_SC := ["dec:sarc", "dec:coffin", "dec:altar", "dec:rack", "dec:chest", "dec:statue", "dec:barrels", "dec:brazier", "dec:cage", "house", "chapel", "mausoleum"]


## costruisce un oggetto piazzato/adottato: rotazione e scala valgono per qualsiasi tipo (quelli che non le gestiscono da soli vengono trasformati dopo la costruzione)
## y0 = rotazione con cui il gioco aveva generato l'oggetto (per gli oggetti adottati dall'editor)
func _ed_place(k: String, o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array, lamps: Array, sc := 1.0, y0 := 0.0) -> void:
	if k.begins_with("model:"):
		_ed_make(k, o, p, yaw, r, cols, lamps, sc)
		return
	var scena := k.begins_with("scena:")       # le scene girano e scalano da se'
	var native := ED_NATIVE_YAW.has(k) or W3DStructs.KINDS.has(k) or scena
	var extra := 0.0 if native else yaw - y0
	var post_sc := 1.0 if (ED_NATIVE_SC.has(k) or scena) else sc
	if absf(extra) < 0.0001 and absf(post_sc - 1.0) < 0.0001:
		_ed_make(k, o, p, yaw if native else y0, r, cols, lamps, sc if (ED_NATIVE_SC.has(k) or scena) else 1.0)
		return
	var n0 := o.v.size()
	var c0 := cols.size()
	_ed_make(k, o, p, yaw if native else y0, r, cols, lamps, sc if ED_NATIVE_SC.has(k) else 1.0)
	var rot := Basis(Vector3.UP, extra)
	for i in range(n0, o.v.size()):
		var q: Vector3 = o.v[i]
		var rel: Vector3 = (rot * Vector3(q.x - p.x, q.y, q.z - p.y)) * post_sc
		o.v[i] = Vector3(p.x + rel.x, rel.y, p.y + rel.z)
	if o.tagged:      # anche le venature del legno girano con l'oggetto
		var om := o.mats()
		for i in range(n0, o.v.size()):
			var g := rot * Vector3(om[i * 4], om[i * 4 + 1], om[i * 4 + 2])
			om[i * 4] = g.x
			om[i * 4 + 1] = g.y
			om[i * 4 + 2] = g.z
		o.mt = om
	for i in range(c0, cols.size()):
		var cc: Array = cols[i]
		var cp: Vector2 = cc[1]
		var rp: Vector3 = (rot * Vector3(cp.x - p.x, 0.0, cp.y - p.y)) * post_sc
		cc[1] = Vector2(p.x + rp.x, p.y + rp.z)
		if str(cc[0]) == "c":
			cc[2] = float(cc[2]) * post_sc
		elif str(cc[0]) == "b":
			cc[2] = (cc[2] as Vector2) * post_sc
			cc[3] = float(cc[3]) + extra


func _ed_make(k: String, o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array, lamps: Array, sc := 1.0) -> void:
	if k.begins_with("scena:"):
		_ed_make_scena(k.substr(6), o, p, yaw, r, cols, lamps, sc)
		return
	if k.begins_with("model:"):
		_ed_make_model(k.substr(6), o, p, yaw, sc, cols)
		return
	if k.begins_with("dec:"):
		_ed_decor(k.substr(4), o, p, yaw, r, sc, lamps)
		return
	match k:
		"house":
			_house(o, p, yaw, r, cols, lamps)
		"chapel":
			_chapel(o, p, yaw, r, cols, lamps)
		"mausoleum":
			_mausoleum(o, p, yaw, r, cols, lamps)
		"tree":
			_dead_tree(o, p, r, cols)
		"bush":
			_bush(o, p, r, cols)
		"rock":
			if not OggettiScene.metti(o, "masso", Transform3D(Basis.from_scale(Vector3(0.8, 0.8, 0.8)), Vector3(p.x, 0.0, p.y)), p, r, cols, [], true, Color(0.44, 0.44, 0.48)):
				o.rock(Vector3(p.x, 0.32, p.y), Vector3(1.3, 0.75, 1.0), Color(0.22, 0.22, 0.24), 0.14, 0.4, yaw)
				cols.append(["c", p, 0.6])
		"log":
			_fallen_log(o, p, r)
		"barrel":
			_barrel(o, p, r, cols)
		"crate":
			_crate(o, p, r, cols)
		"hay":
			_hay(o, p, r, cols)
		"woodpile":
			_woodpile(o, p, yaw, r, cols)
		"cart":
			_cart(o, p, yaw, r, cols)
		"bench":
			_bench(o, p, yaw, r, cols)
		"sign":
			_sign(o, p, yaw, r, cols)
		"scarecrow":
			_scarecrow(o, p, r, cols)
		"well":
			_well(o, p, r, cols)
		"gallows":
			_gallows(o, p, r, cols)
		"pyre":
			_pyre(o, p, r, cols, lamps)
		"ruin":
			_ruin(o, p, r, cols)
		"lamp":
			_lamp_post(o, p, lamps, cols)
		"grave":
			_grave_item(o, p, r, cols, lamps)
		"field":
			_wheat_field(o, p, yaw, r, cols)
		"veg":
			_veg_patch(o, p, yaw, r, cols)
		_:
			W3DStructs.build(k, o, p, yaw, r, cols, lamps)


func _ed_cut(b: W3DBuilder, ex: float, ez: float, er: float) -> void:
	var nv := PackedVector3Array()
	var nc := PackedColorArray()
	var nm := PackedFloat32Array()
	var bm := b.mats() if b.tagged else PackedFloat32Array()
	var e2 := er * er
	var tolti: Array = []
	for i in range(0, b.v.size() - 2, 3):
		var a := b.v[i]
		var bb := b.v[i + 1]
		var d := b.v[i + 2]
		var cx := (a.x + bb.x + d.x) / 3.0 - ex
		var cz := (a.z + bb.z + d.z) / 3.0 - ez
		if cx * cx + cz * cz < e2:
			tolti.append(Vector2i(i, i + 3))
			continue
		nv.append(a)
		nv.append(bb)
		nv.append(d)
		nc.append(b.c[i])
		nc.append(b.c[i + 1])
		nc.append(b.c[i + 2])
		if b.tagged:
			nm.append_array(bm.slice(i * 4, i * 4 + 12))
	b.v = nv
	b.c = nc
	b.mt = nm
	if not tolti.is_empty():
		_scala_pezzi(b, tolti)


func _ed_apply(j: Dictionary) -> void:
	if ed_adds.is_empty() and ed_erase.is_empty():
		return
	var x0: float = j["x0"]
	var z0: float = j["z0"]
	var o: W3DBuilder = j["o"]
	var cols: Array = j["cols"]
	var lamps: Array = j["lamps"]
	for e in ed_erase:
		var ex := float(e[0])
		var ez := float(e[1])
		var er := float(e[2])
		if ex + er < x0 or ex - er > x0 + CHS or ez + er < z0 or ez - er > z0 + CHS:
			continue
		_ed_cut(o, ex, ez, er)
		_ed_cut(j["v"], ex, ez, er)
		var ec := Vector2(ex, ez)
		for i in range(cols.size() - 1, -1, -1):
			if (cols[i][1] as Vector2).distance_to(ec) < er:
				cols.remove_at(i)
		for i in range(lamps.size() - 1, -1, -1):
			var lv: Vector4 = lamps[i]
			if Vector2(lv.x, lv.z).distance_to(ec) < er:
				lamps.remove_at(i)
		for key in house_doors.keys():
			var dv: Vector3 = house_doors[key]
			if Vector2(dv.x, dv.y).distance_to(ec) < er:
				house_doors.erase(key)
		for i in range(o.reg.size() - 1, -1, -1):
			if (o.reg[i][1] as Vector2).distance_to(ec) < er:
				o.reg.remove_at(i)
		for i in range(o.breakables.size() - 1, -1, -1):
			if (o.breakables[i]["pos"] as Vector2).distance_to(ec) < er:
				o.breakables.remove_at(i)
		for i in range(o.smokes.size() - 1, -1, -1):
			var sv: Vector3 = o.smokes[i]
			if Vector2(sv.x, sv.z).distance_to(ec) < er:
				o.smokes.remove_at(i)
	fence_rule = false       # gli oggetti piazzati a mano non seguono il vincolo dei recinti
	for a in ed_adds:
		var ax := float(a["x"])
		var az := float(a["z"])
		if ax < x0 or ax >= x0 + CHS or az < z0 or az >= z0 + CHS:
			continue
		var r := RandomNumberGenerator.new()
		if a.has("st"):         # oggetto generato dal gioco e poi adottato: stessa forma di prima
			r.state = int(str(a["st"]))
			o.rn.state = int(str(a["os"]))
		else:
			r.seed = int(a["s"])
			o.rn.seed = r.randi()
		var added_kind := str(a["k"])
		var added_pos := Vector2(ax, az)
		if ed_hide_keys.has(Vector2i(roundi(ax * 100.0), roundi(az * 100.0))):
			continue
		var added_br = null
		if added_kind in ["barrel", "crate", "hay"]:
			added_br = {"kind": added_kind, "pos": added_pos}
			o.breakables.append(added_br)
		var added_mk := _mark(o, cols, lamps)
		_ed_place(added_kind, o, added_pos, float(a["yaw"]), r, cols, lamps, float(a.get("sc", 1.0)), float(a.get("y0", float(a["yaw"]) if a.has("st") else 0.0)))
		if added_br != null:      # un pezzo anche lui: rotto, le sue facce si tolgono dalla mesh senza rifare il blocco
			_solid(added_kind, added_pos, added_mk, o, cols, lamps, 0.0, {"id": "a%d,%d" % [roundi(ax * 100.0), roundi(az * 100.0)], "breakables": [added_br]})
	fence_rule = true


## un oggetto-scena piazzato: "#n" = un nodo di scenes/mondo/piazzati (anche modificato da solo), "res://..." = una
## variante precisa, altrimenti un tipo (variante a caso)
func _ed_make_scena(ref: String, o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array, lamps: Array, sc: float) -> void:
	var t := Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * sc), Vector3(p.x, 0.0, p.y))
	if ref.begins_with("#"):
		if ed_scene_flat.has(ref):
			OggettiScene.metti_dati(o, ed_scene_flat[ref], t, cols, lamps)
	elif ref.begins_with("res://"):
		var d := OggettiScene.dati_di(ref)
		if not d.is_empty():
			OggettiScene.metti_dati(o, d, t, cols, lamps)
	else:
		OggettiScene.metti(o, ref, t, p, r, cols, lamps, false)


## editor degli interni: le geometrie statiche vengono ricostruite quando si salva o si cambia oggetto
func _ed_decor(_item: String, _o: W3DBuilder, _p: Vector2, _yaw: float, _r: RandomNumberGenerator, _sc: float, _lamps: Array) -> void:
	pass


func _ed_apply_static(builders: Array, target: W3DBuilder, lamps := []) -> void:
	if ed_adds.is_empty() and ed_erase.is_empty():
		return
	for e in ed_erase:
		for b in builders:
			_ed_cut(b, float(e[0]), float(e[1]), float(e[2]))
	var saved_house_doors := house_doors.duplicate(true)
	var saved_fence_rule := fence_rule
	fence_rule = false
	for a in ed_adds:
		var added := W3DBuilder.new()
		added.sat = 1.55
		added.con = 1.45
		var r := RandomNumberGenerator.new()
		if a.has("st"):
			r.state = int(str(a["st"]))
			added.rn.state = int(str(a["os"]))
		else:
			r.seed = int(a["s"])
			added.rn.seed = r.randi()
		_ed_place(str(a["k"]), added, Vector2(float(a["x"]), float(a["z"])), float(a["yaw"]), r, [], lamps, float(a.get("sc", 1.0)), float(a.get("y0", float(a["yaw"]) if a.has("st") else 0.0)))
		var at0 := target.v.size()
		target.v.append_array(added.v)
		target.c.append_array(added.c)
		target.take_mats(added, at0)
	fence_rule = saved_fence_rule
	house_doors = saved_house_doors


# ------------------------------------------------------------------ modelli 3D importati (.glb / .gltf in res://assets/models)
## Ogni triangolo prende un solo colore (colore del materiale x colore dei vertici x texture nel centro del triangolo),
## cosi' il modello si comporta come gli altri oggetti del mondo: luci finte, ombre, nebbia e bolla di visibilita'.
const ED_MODEL_DIR := "res://assets/models"
const ED_USER_MODELS := "user://models"       # modelli importati dall'editor: funzionano anche dall'exe, senza reimportare il progetto
var ed_model_cache: Dictionary = {}


func ed_model_names() -> Array:
	var out: Array = []
	var seen := {}
	for dir in [ED_MODEL_DIR, ED_USER_MODELS]:
		for f in DirAccess.get_files_at(dir):
			var n := f.trim_suffix(".import").trim_suffix(".remap")
			var ext := n.get_extension().to_lower()
			if (ext == "glb" or ext == "gltf") and not seen.has(n):
				seen[n] = true
				out.append(n)
	out.sort()
	return out


func ed_model(name: String) -> Dictionary:
	if ed_model_cache.has(name):
		return ed_model_cache[name]
	var res := {}
	var path := ED_MODEL_DIR + "/" + name
	var ps = load(path) if ResourceLoader.exists(path) else null
	var user_path := ED_USER_MODELS + "/" + name
	if ps == null and FileAccess.file_exists(user_path):
		# file .glb/.gltf copiato in user://models: si legge a runtime, senza passare dall'importazione di Godot
		var doc := GLTFDocument.new()
		var gst := GLTFState.new()
		if doc.append_from_file(ProjectSettings.globalize_path(user_path), gst) == OK:
			ps = doc.generate_scene(gst)
	if ps is Node:
		var rn: Node = ps
		var vs0 := PackedVector3Array()
		var cs0 := PackedColorArray()
		_ed_collect(rn, Transform3D.IDENTITY, vs0, cs0)
		rn.free()
		if vs0.size() >= 3:
			var miny0 := 1e9
			for q0 in vs0:
				miny0 = minf(miny0, q0.y)
			for i0 in vs0.size():
				vs0[i0] = Vector3(vs0[i0].x, vs0[i0].y - miny0, vs0[i0].z)
			res = {"v": vs0, "c": cs0}
	elif ps is PackedScene:
		var root: Node = (ps as PackedScene).instantiate()
		var vs := PackedVector3Array()
		var cs := PackedColorArray()
		_ed_collect(root, Transform3D.IDENTITY, vs, cs)
		root.free()
		if vs.size() >= 3:
			var miny := 1e9
			for q in vs:
				miny = minf(miny, q.y)
			for i in vs.size():
				vs[i] = Vector3(vs[i].x, vs[i].y - miny, vs[i].z)    # il modello poggia sul terreno
			res = {"v": vs, "c": cs}
	else:
		print("MODELLO non caricabile: ", path)
	ed_model_cache[name] = res
	return res


func _ed_collect(n: Node, parent_t: Transform3D, vs: PackedVector3Array, cs: PackedColorArray) -> void:
	var t := parent_t
	if n is Node3D:
		t = parent_t * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var mi := n as MeshInstance3D
		var m: Mesh = mi.mesh
		for sidx in m.get_surface_count():
			var arr := m.surface_get_arrays(sidx)
			var pv = arr[Mesh.ARRAY_VERTEX]
			if pv == null:
				continue
			var pp: PackedVector3Array = pv
			var idx = arr[Mesh.ARRAY_INDEX]
			var col = arr[Mesh.ARRAY_COLOR]
			var uv = arr[Mesh.ARRAY_TEX_UV]
			var base := Color.WHITE
			var img: Image = null
			var mat: Material = mi.get_active_material(sidx)
			if mat is BaseMaterial3D:
				var bm := mat as BaseMaterial3D
				base = bm.albedo_color
				if bm.albedo_texture != null:
					img = bm.albedo_texture.get_image()
					if img != null:
						if img.is_compressed():
							img.decompress()
						img.convert(Image.FORMAT_RGBA8)
			var has_idx: bool = idx != null and (idx as PackedInt32Array).size() > 0
			var ntri: int = ((idx as PackedInt32Array).size() if has_idx else pp.size()) / 3
			var has_col: bool = col != null and (col as PackedColorArray).size() == pp.size()
			var has_uv: bool = img != null and uv != null and (uv as PackedVector2Array).size() == pp.size()
			for ti in ntri:
				var i0: int = idx[ti * 3] if has_idx else ti * 3
				var i1: int = idx[ti * 3 + 1] if has_idx else ti * 3 + 1
				var i2: int = idx[ti * 3 + 2] if has_idx else ti * 3 + 2
				var c := base
				if has_col:
					var cc: PackedColorArray = col
					c = Color((cc[i0].r + cc[i1].r + cc[i2].r) / 3.0, (cc[i0].g + cc[i1].g + cc[i2].g) / 3.0, (cc[i0].b + cc[i1].b + cc[i2].b) / 3.0) * base
				if has_uv:
					var uu: PackedVector2Array = uv
					var uc := (uu[i0] + uu[i1] + uu[i2]) / 3.0
					var px := clampi(int(fposmod(uc.x, 1.0) * img.get_width()), 0, img.get_width() - 1)
					var py := clampi(int(fposmod(uc.y, 1.0) * img.get_height()), 0, img.get_height() - 1)
					c = c * img.get_pixel(px, py)
				c.a = 1.0
				vs.append(t * pp[i0])
				vs.append(t * pp[i1])
				vs.append(t * pp[i2])
				cs.append(c)
				cs.append(c)
				cs.append(c)
	for ch in n.get_children():
		_ed_collect(ch, t, vs, cs)


## copia un modello (.glb/.gltf) scelto dall'utente tra quelli dell'editor: in user://models (subito utilizzabile) e, se trova il progetto
## accanto all'exe, anche in godot/assets/models (cosi' finisce nelle prossime compilazioni). Ritorna il nome o "" se non riesce.
func ed_import_model(src: String) -> String:
	var ext := src.get_extension().to_lower()
	if ext != "glb" and ext != "gltf":
		return ""
	var name := src.get_file()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ED_USER_MODELS))
	if DirAccess.copy_absolute(src, ProjectSettings.globalize_path(ED_USER_MODELS) + "/" + name) != OK:
		return ""
	if ext == "gltf":      # i .gltf hanno file accanto (.bin e texture): si copiano anche quelli
		for f in DirAccess.get_files_at(src.get_base_dir()):
			if f.get_basename() == name.get_basename() and f != name:
				DirAccess.copy_absolute(src.get_base_dir() + "/" + f, ProjectSettings.globalize_path(ED_USER_MODELS) + "/" + f)
	if not OS.has_feature("editor"):
		var pd := OS.get_executable_path().get_base_dir().path_join("../godot/assets/models").simplify_path()
		if DirAccess.dir_exists_absolute(pd):
			DirAccess.copy_absolute(src, pd + "/" + name)
	else:
		DirAccess.copy_absolute(src, ProjectSettings.globalize_path(ED_MODEL_DIR) + "/" + name)
	ed_model_cache.erase(name)
	return name


## ingombro per la collisione: scatola orientata sulla parte bassa del modello (sotto 1 unita'), cosi' la chioma di un albero non blocca ma il tronco si'
func _ed_make_model(name: String, o: W3DBuilder, p: Vector2, yaw: float, sc: float, cols: Array) -> void:
	var m := ed_model(name)
	if m.is_empty():
		return
	var vs: PackedVector3Array = m["v"]
	var cs: PackedColorArray = m["c"]
	var rot := Basis(Vector3.UP, yaw)
	var bs := rot * Basis.from_scale(Vector3(sc, sc, sc))
	var org := Vector3(p.x, 0.0, p.y)
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for i in vs.size():
		var q := vs[i]
		o.v.append(bs * q + org)
		o.c.append(o.shade(cs[i], 0.0))
		if q.y * sc < 1.0:
			lo = Vector2(minf(lo.x, q.x * sc), minf(lo.y, q.z * sc))
			hi = Vector2(maxf(hi.x, q.x * sc), maxf(hi.y, q.z * sc))
	if hi.x > lo.x:
		var half := Vector2(maxf((hi.x - lo.x) * 0.5, 0.2), maxf((hi.y - lo.y) * 0.5, 0.2))
		var cw: Vector3 = rot * Vector3((lo.x + hi.x) * 0.5, 0.0, (lo.y + hi.y) * 0.5)
		cols.append(["b", Vector2(p.x + cw.x, p.y + cw.z), half, yaw])


func ed_hide_sync() -> void:
	ed_hide_keys.clear()
	for h in ed_hide:
		ed_hide_keys[Vector2i(int(h[0]), int(h[1]))] = true


## ogni oggetto principale generato passa da qui: viene registrato (cosi' l'editor lo puo' selezionare) oppure, se l'utente
## l'ha nascosto o sostituito, generato in un contenitore di scarto: i generatori casuali avanzano come prima e il resto non cambia
func _obj(k: String, o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	var st := r.state
	var ost := o.rn.state
	if not ed_hide_keys.is_empty() and ed_hide_keys.has(Vector2i(roundi(p.x * 100.0), roundi(p.y * 100.0))):
		var tmp := W3DBuilder.new()
		tmp.rn = o.rn
		tmp.sat = o.sat
		tmp.con = o.con
		tmp.gain = o.gain
		var hd := house_doors.duplicate()
		piece_lock += 1
		_ed_make(k, tmp, p, yaw, r, [], [])
		piece_lock -= 1
		house_doors = hd
		return
	o.reg.append([k, p, yaw, st, ost])
	if k in ["barrel", "crate", "hay"]:
		o.breakables.append({"kind": k, "pos": p})
	# ogni oggetto e' anche un pezzo: distruggendolo si taglia a blocco finito, cosi' chi viene dopo non ne occupa il posto
	var mk := _mark(o, cols, lamps)
	var smoke0 := o.smokes.size()
	var breakable0 := o.breakables.size() - (1 if k in ["barrel", "crate", "hay"] else 0)
	var doors_before: Array = house_doors.keys()
	piece_lock += 1
	_ed_make(k, o, p, yaw, r, cols, lamps)
	piece_lock -= 1
	if o.cotto_on and o.v.size() == int(mk[0]):
		# blocco cotto: l'oggetto e' un nodo della sua scena (gia' messo, coi suoi dati): qui non resta niente
		o.reg.resize(o.reg.size() - 1)
		if k in ["barrel", "crate", "hay"]:
			o.breakables.resize(breakable0)
		return
	o.mat = W3DBuilder.M_NONE      # un materiale dimenticato non passa all'oggetto dopo
	o.grain = Vector3.ZERO
	_solid(k, p, mk, o, cols, lamps, 0.0, {"id": "g%d,%d" % [roundi(p.x * 100.0), roundi(p.y * 100.0)], "reg": true,
		"smokes": o.smokes.slice(smoke0), "breakables": o.breakables.slice(breakable0),
		"doors": house_doors.keys().filter(func(key): return not doors_before.has(key))})


# ------------------------------------------------------------------ fumo dei camini
var smoke_mat: ShaderMaterial
var smoke_mesh: PlaneMesh
var smoke_curve: Curve
var smoke_ramp: Gradient


func _make_smoke(p: Vector3, one_shot: bool = false) -> CPUParticles3D:
	if smoke_mat == null:
		smoke_mat = ShaderMaterial.new()
		smoke_mat.shader = load("res://shaders/w3d_smoke.gdshader")
		extra_mats.append(smoke_mat)
		smoke_mesh = PlaneMesh.new()
		smoke_mesh.size = Vector2(1.0, 1.0)
		smoke_mesh.material = smoke_mat
		smoke_curve = Curve.new()
		smoke_curve.add_point(Vector2(0.0, 0.4))
		smoke_curve.add_point(Vector2(1.0, 1.7))
		smoke_ramp = Gradient.new()
		smoke_ramp.offsets = PackedFloat32Array([0.0, 0.18, 0.7, 1.0])
		smoke_ramp.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.0)])
	var ps := CPUParticles3D.new()
	ps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ps.mesh = smoke_mesh
	ps.amount = 6 if one_shot else 9
	ps.lifetime = 1.8 if one_shot else 4.5
	ps.preprocess = 0.0 if one_shot else 4.5
	ps.one_shot = one_shot
	ps.local_coords = true
	ps.randomness = 0.6
	ps.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	ps.emission_sphere_radius = 0.18
	ps.direction = Vector3(0.3, 1.0, 0.1)
	ps.spread = 14.0
	ps.initial_velocity_min = 0.8
	ps.initial_velocity_max = 1.3
	ps.gravity = Vector3(0.22, 0.05, 0.03)           # vento: il fumo si piega
	ps.damping_min = 0.15
	ps.damping_max = 0.3
	ps.scale_amount_min = 0.9
	ps.scale_amount_max = 1.5
	ps.scale_amount_curve = smoke_curve
	ps.color_ramp = smoke_ramp
	ps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ps.position = p
	ps.emitting = true
	return ps


# ------------------------------------------------------------------ vincoli
var fence_rule := true


## c'e' acqua vera davanti alla riva: il molo (fino a 6,5 + barca) e i lati devono stare su uno specchio abbastanza grande, non in una pozza
func _water_wide(cp: Vector2, wd: Vector3) -> bool:
	var dv := Vector2(wd.x, wd.y)
	var sd := Vector2(-dv.y, dv.x)
	var hits := 0
	var tot := 0
	for k in 7:
		var dist := wd.z + 1.0 + k * 1.4
		for lat in [-4.0, 0.0, 4.0]:
			tot += 1
			if bool(edge_fn.call(cp + dv * dist + sd * lat)):
				hits += 1
	return hits >= tot - 1


func _lot_fence_flag(ix: int, iz: int) -> bool:
	return posmod(hash(Vector3i(ix, iz, seed_v + 99)), 100) < 65


## i recinti di lotti vicini non si compenetrano: fra due lotti vicini che vorrebbero un recinto vince quello con l'hash piu' basso
## (la scelta dipende solo dai piani dei lotti, quindi e' identica in qualsiasi ordine di generazione dei blocchi)
func _fence_ok(cp: Vector2) -> bool:
	if not fence_rule:
		return true
	var ix := floori(cp.x / LC)
	var iz := floori(cp.y / LC)
	if not _lot_fence_flag(ix, iz):
		return false
	var h := hash(Vector2i(ix, iz))
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			if dx == 0 and dz == 0:
				continue
			var np := _plan(ix + dx, iz + dz)
			if np["kind"] != "house" and np["kind"] != "yard":
				continue
			if cp.distance_to(np["cp"]) > 11.5:
				continue
			if _lot_fence_flag(ix + dx, iz + dz) and hash(Vector2i(ix + dx, iz + dz)) < h:
				return false
	return true
