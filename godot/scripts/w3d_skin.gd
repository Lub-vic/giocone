class_name W3DSkin
extends W3D
## "Pelle 3D" del gioco vero: la logica, i nemici, le collisioni, i colpi, la vita, le missioni restano quelli del gioco 2D.
## Questo nodo legge lo stato del gioco ogni fotogramma e lo disegna con il motore 3D (muri e pavimenti dal reticolo del dungeon,
## oggetti e personaggi dai loro sprite, piu' i modelli a schegge per eroe e nemici noti).
## 1 unita' 3D = 16 pixel del gioco 2D.

const FLOOR_COL := [Color(0.20, 0.19, 0.20), Color(0.17, 0.19, 0.14), Color(0.14, 0.17, 0.14), Color(0.14, 0.17, 0.15), Color(0.23, 0.22, 0.24), Color(0.40, 0.45, 0.52), Color(0.20, 0.10, 0.09)]
const WALL_COL := [Color(0.20, 0.19, 0.22), Color(0.17, 0.19, 0.15), Color(0.14, 0.17, 0.14), Color(0.14, 0.18, 0.16), Color(0.22, 0.21, 0.25), Color(0.38, 0.42, 0.50), Color(0.22, 0.11, 0.10)]
const KNOWN := ["goblin", "goblin_archer", "skeleton", "skel_archer", "ghoul", "kobold", "orc", "wolf"]
const CAM_H_ROOM := 22.0
const TOP_TILT := 0.0                  # le figure stanno dritte sul terreno: l'utente non le vuole inclinate
const STAND_H := 22                    # altezza in cubi delle fette delle figure in piedi
const STAND_BIG := {"troll": 1.35, "ogre": 1.42, "abomination": 1.35, "vampire": 1.18, "knight_fallen": 1.15, "reaper": 1.15, "bat": 0.82, "rat": 0.8, "crow": 0.78, "harpy": 1.05, "gargoyle": 1.15}
var stand_cache: Dictionary = {}
var mat_stand: ShaderMaterial          # figure della vista di fianco: rigide, con una sola quota sotto i piedi
const CAM_H_WORLD := 28.0
const CAM_H_WORLD_FAR := 36.0
const TEMPORAL_UFO_HEIGHT := 12.0
const TEMPORAL_FISHEYE := 0.14

var gm                           # Main
var static_root: Node3D
var built_area := ""
var built_grid_id := 0
var dyn: Dictionary = {}         # id istanza -> {node, kind, last}
var tex_mesh: Dictionary = {}
var active := false
var prev_atk := 0.0
var crescent: ArrayMesh
var ring_m: ArrayMesh
var shard_m: ArrayMesh
var shot_t := 0.0
var fx_step := 0
var fx_last := -1
var shot_n := 0
var want_shot := false
var char_mode := 3               # 0 cubetti dall'alto, 1 cubetti piatti, 2 modelli stilizzati, 3 disegnati (default dal 5 dic; F8 cicla)
var exact_chars := false
var killed_test := false
var fwd := false
var hero_light: OmniLight3D
var room_lamps: Array = []
var decor_lights: Array = []
var dust: CPUParticles3D
var side_scroll_prop_changes: Dictionary = {}
var side_scroll_dirty_chunks: Dictionary = {}


func _ready() -> void:
	W3D.add_globals()
	# Ensure w3d_side_cut is initialized to zero to prevent black screen on startup
	RenderingServer.global_shader_parameter_set("w3d_side_cut", Vector4.ZERO)
	# Ensure elevation starts flat (z=0) until _world_init() builds real terrain
	RenderingServer.global_shader_parameter_set("w3d_elev_info", Vector4(0, 0, 0, 0))
	want_shot = OS.get_cmdline_user_args().has("--skinshot")
	ed = W3DEdit.new()
	ed.sk = self
	add_child(ed)
	fut = W3DFuture.new()
	fut.sk = self
	add_child(fut)
	era80 = W3DEighties.new()
	era80.sk = self
	add_child(era80)
	if OS.get_cmdline_user_args().has("--anni80"):
		Chrono.preview80 = true
	var w := get_window()
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS   # il 3D si vede alla risoluzione reale, non a 480x270
	w.content_scale_size = Vector2i(480, 270)
	res_i = 0
	fade_a = 48.0
	cam_h = CAM_H_ROOM
	_build_view()
	# Position camera at player spawn to avoid black screen (camera starts at 0,0 inside terrain)
	if gm != null and gm.player != null:
		var player_position: Vector2 = gm.player.position
		var p3d: Vector2 = player_position / Game.TS
		cam.position = Vector3(p3d.x, cam_h + 10.0, p3d.y)  # well above ground
	var mini: bool = load("res://scripts/miniatura.gd").attiva()
	var ris := Vector2i(960, 540)
	if mini:
		ris = load("res://scripts/miniatura.gd").risoluzione()
		cam_extra = load("res://scripts/miniatura.gd").extra()
		cam.far = 700.0
	vp.size = ris
	post_mat.set_shader_parameter("px", Vector2(ris))
	apply_contour()
	static_root = Node3D.new()
	vp.add_child(static_root)
	vp.child_entered_tree.connect(func(n: Node) -> void:      # le cutscene portano le loro figure
		CineSet.su(n, self)
		if n.get_script() != null:
			_linee_via(n))
	_make_fx_meshes()
	post_rect.visible = false
	sharp_layer = CanvasLayer.new()
	sharp_layer.layer = 128
	var sr := ColorRect.new()
	sr.set_anchors_preset(Control.PRESET_FULL_RECT)
	sr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/w3d_sharpen.gdshader")
	sm.set_shader_parameter("amount", 1.35)
	sr.material = sm
	sharp_layer.add_child(sr)
	sharp_layer.visible = false
	add_child(sharp_layer)
	fwd = RenderingServer.get_current_rendering_method() == "forward_plus"
	shadow_disc = not fwd
	if fwd:
		sun.visible = false
		_make_pool()
		env.glow_enabled = false
		env.glow_intensity = 0.8
		env.glow_bloom = 0.08
		env.glow_hdr_threshold = 0.9
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.tonemap_exposure = 0.9
		env.ssao_enabled = true
		env.ssao_radius = 1.2
		env.ssao_intensity = 3.2
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.016
		env.volumetric_fog_albedo = Color(0.7, 0.66, 0.62)
		env.volumetric_fog_emission = Color(0.02, 0.014, 0.012)
		env.volumetric_fog_length = 30.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.05, 0.08)
	env.fog_density = 0.012
	env.ambient_light_color = Color(0.36, 0.38, 0.52)
	env.ambient_light_energy = 0.62 if not fwd else 0.16
	env.background_color = Color(0.012, 0.01, 0.02)
	dust = CPUParticles3D.new()
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.amount = 60
	dust.lifetime = 9.0
	dust.preprocess = 9.0
	dust.local_coords = false
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(15, 3.0, 10)
	dust.direction = Vector3(0.3, 0.1, 0.2)
	dust.spread = 180.0
	dust.gravity = Vector3.ZERO
	dust.initial_velocity_min = 0.1
	dust.initial_velocity_max = 0.45
	var qm := QuadMesh.new()
	qm.size = Vector2(0.0022, 0.0022)      # misura fissa sullo schermo: un pixel o due a ogni distanza (prima da vicino erano quadratoni)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dm.fixed_size = true
	dm.albedo_color = Color(0.9, 0.85, 0.7, 0.16)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA      # in prima persona, a un passo dall'occhio, erano quadrati enormi
	dm.distance_fade_min_distance = 2.5
	dm.distance_fade_max_distance = 6.0
	qm.material = dm
	dust.mesh = qm
	vp.add_child(dust)


func _exit_tree() -> void:
	bg_sync()
	if _mm_lavoro >= 0:      # la minimappa in lavorazione su un altro thread
		WorkerThreadPool.wait_for_task_completion(_mm_lavoro)
		_mm_lavoro = -1
	var w := get_window()
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	w.content_scale_size = Vector2i(480, 270)
	_show_2d(true)


func _make_fx_meshes() -> void:
	var s := W3DBuilder.new()
	for i in 14:
		var u0 := -1.0 + 2.0 * i / 14.0
		var u1 := -1.0 + 2.0 * (i + 1) / 14.0
		var a0 := u0 * 0.75
		var a1 := u1 * 0.75
		var t0 := 0.34 * (1.0 - u0 * u0)
		var t1 := 0.34 * (1.0 - u1 * u1)
		s.quad(Vector3(sin(a0) * (1.0 - t0), 0.95, -cos(a0) * (1.0 - t0)), Vector3(sin(a0), 0.95, -cos(a0)), Vector3(sin(a1), 0.95, -cos(a1)), Vector3(sin(a1) * (1.0 - t1), 0.95, -cos(a1) * (1.0 - t1)), Color(0.7, 0.8, 1.0, 0.05))
	crescent = s.mesh()
	var r := W3DBuilder.new()
	for i in 24:
		var a0 := TAU * i / 24.0
		var a1 := TAU * (i + 1) / 24.0
		r.quad(Vector3(cos(a0) * 0.9, 0.06, sin(a0) * 0.9), Vector3(cos(a0), 0.06, sin(a0)), Vector3(cos(a1), 0.06, sin(a1)), Vector3(cos(a1) * 0.9, 0.06, sin(a1) * 0.9), Color(0.95, 0.3, 0.25, 0.1))
	ring_m = r.mesh()
	var sh := W3DBuilder.new()
	sh.shard(Vector3(0, 0, 0.4), Vector3(0, 0, -0.4), 0.13, 0.1, Color(1.0, 0.6, 0.4, 0.05), 0.55, 0.0, 0.0)
	shard_m = sh.mesh()


# ------------------------------------------------------------------ nascondere / mostrare la grafica 2D
func _show_2d(on: bool) -> void:
	if gm == null:
		return
	if gm.ents != null:
		gm.ents.visible = on
	if gm.fx != null:
		gm.fx.visible = on
	if gm.fog_rect != null and on:
		gm.fog_rect.visible = true
	elif gm.fog_rect != null:
		gm.fog_rect.visible = false
	for n in gm.area_nodes:
		if is_instance_valid(n) and n is CanvasItem:
			(n as CanvasItem).visible = on


# ------------------------------------------------------------------ temi di stanza: ognuna con aspetto, luce e arredo suoi
## 0 cripta (fredda, azzurra) - 1 tesoro (oro caldo) - 2 prigione (ruggine e sangue) - 3 santuario (viola, runico) - 4 magazzino (legno)
const TH_TINT := [Vector3(0.82, 0.95, 1.3), Vector3(1.4, 1.1, 0.62), Vector3(1.2, 0.86, 0.78), Vector3(1.15, 0.8, 1.45), Vector3(1.15, 0.98, 0.78)]
const TH_PRIGIONE := Vector3(1.0, 0.97, 0.93)      # le Celle del Risveglio: pietra scura e bagnata, fredda
const TH_PRIGIONE_LUCE := Color(0.5, 0.68, 0.72)
const TH_LIGHT := [Color(0.45, 0.6, 1.0), Color(1.0, 0.72, 0.3), Color(1.0, 0.35, 0.22), Color(0.7, 0.4, 1.0), Color(0.95, 0.7, 0.4)]
var room_theme: Dictionary = {}


func _theme_of(room: Rect2i) -> int:
	if not (gm.area_temi as Array).is_empty() and gm.rooms is Array:
		var ri: int = gm.rooms.find(room)
		if ri >= 0 and ri < gm.area_temi.size():
			return clampi(int(gm.area_temi[ri]), 0, 4)      # dalla scena dell'area
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector3i(room.position.x, room.position.y, int(gm.world_seed)))
	var t := r.randi() % 5
	if room.size.x < 7 or room.size.y < 6:
		t = 4
	return t


func _tint(c: Color, t: Vector3) -> Color:
	return Color(clampf(c.r * t.x, 0.0, 1.0), clampf(c.g * t.y, 0.0, 1.0), clampf(c.b * t.z, 0.0, 1.0), 1.0)


# ------------------------------------------------------------------ geometria statica: muri, pavimenti, dettagli
func _k(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k, 1.0)   # scurisce senza toccare l'alfa (alfa < 1 = emissivo)


func _hash2(x: int, y: int, s := 0) -> float:
	return fposmod(sin(float(x) * 12.9898 + float(y) * 78.233 + float(s) * 37.719) * 43758.5453, 1.0)


func ci_is_stone(_c: Vector2i) -> bool:
	return false


func _rebuild_static() -> void:
	ed_set_area(str(gm.area))
	ed_apply_props()
	for c in static_root.get_children():
		static_root.remove_child(c)      # subito: i nodi nuovi con lo stesso nome (Gabbia, Monconi) non vengono rinominati
		c.queue_free()
	for k in dyn.keys():
		_drop_dyn(k)
	built_area = gm.area
	built_grid_id = gm.grid.size()
	RovineVere.nuova = fwd and int(gm.settings.get("materia", 0)) == 1      # subito: gli arredi della prima stanza nascono qui
	CasaNuova.accesa = Materia.interno(self)      # le case dentro a pezzi veri (grafica nuova)
	room_lamps.clear()
	reg_static.clear()      # prima di muri, travi e candele: anche loro sono arredi registrati (scena dell'area, F12)
	room_theme.clear()
	for ri2 in gm.rooms.size():
		room_theme[ri2] = _theme_of(gm.rooms[ri2])
	var bio := clampi(int(gm.dun.get("bio", 0)) if gm.dun is Dictionary else 0, 0, 6)
	var fc: Color = gm.area_look.get("colore_pavimento", FLOOR_COL[bio] * (0.8 if fwd else 1.0)) as Color
	var wc: Color = gm.area_look.get("colore_muri_base", WALL_COL[bio] * (0.95 if fwd else 1.0)) as Color
	fc.a = 1.0
	wc.a = 1.0
	var fb := W3DBuilder.new()
	var wb := W3DBuilder.new()
	var ob := W3DBuilder.new()      # dettagli piccoli (ossa, macerie, catene)
	fb.rn.seed = 11
	wb.rn.seed = 12
	ob.rn.seed = 13
	wb.sat = 1.3
	wb.con = 1.25
	ob.sat = 1.2
	ob.con = 1.2
	if str(gm.area) == CosaBoss.AREA:
		# la conca della Cosa: niente muri ne' pavimenti di pietra, la palude della scena dell'arena
		CosaBoss.disegna_arena(self, fb, ob)
		for pr in [[fb, false], [ob, true]]:
			var bld0: W3DBuilder = pr[0]
			if bld0.v.size() == 0:
				continue
			var mi0 := MeshInstance3D.new()
			mi0.mesh = bld0.mesh()
			mi0.material_override = mat
			mi0.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if pr[1] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			static_root.add_child(mi0)
		return
	if str(gm.area) == ForgeColpo.AREA:
		# le Forge del colpo: pavimento di ghisa, muri di mattone, forni e lava tutti loro (forge_colpo.gd)
		ForgeColpo.disegna(self, fb, wb, ob)
		for pr in [[fb, false], [wb, true], [ob, true]]:
			var bld1: W3DBuilder = pr[0]
			if bld1.v.size() == 0:
				continue
			var mi1 := MeshInstance3D.new()
			mi1.mesh = bld1.mesh()
			mi1.material_override = mat
			mi1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if pr[1] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			static_root.add_child(mi1)
		return
	var mw: int = Game.MW
	var mh: int = Game.MH
	var celle: bool = bool(gm.area_look.get("prigione", false))
	# interruttori per area (metadati look_* della scena): il valore di partenza e' quello dello stile dell'area
	var l_mattoni: bool = bool(gm.area_look.get("mattoni", celle))
	var l_filari: bool = bool(gm.area_look.get("filari", celle))
	var l_ciottoli: bool = bool(gm.area_look.get("ciottoli", celle))
	var l_macerie: bool = bool(gm.area_look.get("macerie", not celle))
	var l_muschio: bool = bool(gm.area_look.get("muschio", not celle))
	var dark := _k(fc, 0.42)
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var wood: bool = str(gm.dun.get("type", "")) == "house" if gm.dun is Dictionary else false
	# ogni luogo col suo pavimento, i suoi muri e la sua luce (interni_stile.gd): lo dice look_pavimento nella scena dell'area
	var stile: bool = InterniStile.attivo(gm.area_look)
	var stile_luci: Array = []
	if stile:
		stile_luci = _stile_interno(fb, wb, ob, mw, mh)
	for y in (0 if stile else mh):
		for x in mw:
			var c := Vector2i(x, y)
			var hv := _hash2(x, y)
			var hv2 := _hash2(x, y, 5)
			if wood:
				if gm.is_floor(c):
					# pavimento di assi: tre strisce per cella, un po' diverse una dall'altra, con fessure scure
					var big := _hash2(x >> 1, y >> 1, 3)
					var base_wood := Color(0.42, 0.28, 0.16).lerp(Color(0.32, 0.21, 0.12), big)
					if (x + y) % 5 == 0 and ci_is_stone(c):
						base_wood = Color(0.26, 0.25, 0.26)
					for sj in 3:
						var pc := base_wood.lerp(_k(base_wood, 1.35), _hash2(x * 3 + sj, y, 7) * 0.7)
						var z0 := y + sj / 3.0
						fb.quad(Vector3(x, 0.0, z0), Vector3(x + 1, 0.0, z0), Vector3(x + 1, 0.0, z0 + 1.0 / 3.0), Vector3(x, 0.0, z0 + 1.0 / 3.0), _k(base_wood, 0.35))
						fb.quad(Vector3(x, 0.012, z0 + 0.012), Vector3(x + 1, 0.012, z0 + 0.012), Vector3(x + 1, 0.012, z0 + 0.32), Vector3(x, 0.012, z0 + 0.32), fb.shade(pc, 0.05))
				else:
					var near_w := false
					for dy2 in range(-1, 2):
						for dx2 in range(-1, 2):
							if gm.is_floor(Vector2i(x + dx2, y + dy2)):
								near_w = true
					if near_w:
						var wh := 2.7
						var wcol := Color(0.24, 0.15, 0.09).lerp(Color(0.18, 0.11, 0.07), hv)
						wb.box(Transform3D(Basis.IDENTITY, Vector3(x + 0.5, wh * 0.5, y + 0.5)), Vector3(1.0, wh, 1.0), wcol, 0.08, 8)
						# travi di legno orizzontali a due altezze lungo le pareti
						for hy in [0.55, 1.5]:
							wb.box(Transform3D(Basis.IDENTITY, Vector3(x + 0.5, hy, y + 0.5)), Vector3(1.04, 0.1, 1.04), _k(wcol, 0.68), 0.05, 8)
				continue
			if gm.is_floor(c):
				# fondo scuro (le fughe) e lastra leggermente rialzata, con tono diverso per ogni lastra
				fb.quad(Vector3(x, 0, y), Vector3(x + 1, 0, y), Vector3(x + 1, 0, y + 1), Vector3(x, 0, y + 1), _k(fc, float(gm.area_look.get("fuga_scurezza", 0.3))) if celle else dark)
				var ci: int = gm.room_of[gm.idx(c)]
				var th: int = room_theme.get(ci, -1)
				var fbase: Color = fc if th < 0 else _tint(fc, _look_v3("tinta_pavimento", TH_PRIGIONE) if celle else _tema_tinta(th))
				if celle:
					fbase = fbase * float(gm.area_look.get("luminosita_pavimento", 0.92))
				var col := fbase.lerp(_k(fbase, 1.55), hv * 0.65)
				if hv2 < 0.12:
					col = col.lerp(Color(0.12, 0.2, 0.12), 0.45)      # lastra muschiosa
				if gm.has_carpet(c):
					col = Color(0.36, 0.09, 0.11).lerp(col, 0.18 + hv * 0.15)
				var e := 0.03
				var yy := 0.012 + hv2 * 0.02
				if l_mattoni:
					# mattoni di pietra scura a corsi sfalsati, fughe sottili e scure: si legge ogni riga come nelle piante di prigione
					e = float(gm.area_look.get("mattoni_fuga", 0.02))
					var corsi := maxi(1, int(gm.area_look.get("mattoni_corsi", 2)))
					var sa := 0.3 + _hash2(x, y, 61) * 0.4
					var t_min := float(gm.area_look.get("mattoni_tono_min", 0.78))
					var t_var := float(gm.area_look.get("mattoni_tono_var", 0.5))
					for row in corsi:
						var z0 := float(row) / float(corsi)
						var sp := clampf(fposmod(sa + 0.5 * row, 1.0), 0.2, 0.8)
						for blk in 2:
							var xa := 0.0 if blk == 0 else sp
							var xb := sp if blk == 0 else 1.0
							var tone := t_min + _hash2(x * 4 + row * 2 + blk, y, 63) * t_var
							var bc := _k(col, tone)
							fb.quad(Vector3(x + xa + e, yy, y + z0 + e), Vector3(x + xb - e, yy, y + z0 + e), Vector3(x + xb - e, yy, y + z0 + 1.0 / corsi - e), Vector3(x + xa + e, yy, y + z0 + 1.0 / corsi - e), fb.shade(bc, 0.08))
				else:
					fb.quad(Vector3(x + e, yy, y + e), Vector3(x + 1 - e, yy, y + e), Vector3(x + 1 - e, yy, y + 1 - e), Vector3(x + e, yy, y + 1 - e), fb.shade(col, 0.07))
				# crepe
				if hv < 0.1:
					var a := hv2 * TAU
					ob.box(Transform3D(Basis(Vector3.UP, a), Vector3(x + 0.5, 0.03, y + 0.5)), Vector3(0.9, 0.012, 0.045), Color(0.03, 0.025, 0.03), 0.0, 8)
					ob.box(Transform3D(Basis(Vector3.UP, a + 0.9), Vector3(x + 0.5 + cos(a) * 0.3, 0.03, y + 0.5 + sin(a) * 0.3)), Vector3(0.5, 0.012, 0.04), Color(0.03, 0.025, 0.03), 0.0, 8)
				# pozze d'acqua scura
				elif hv > (0.9 if celle else 0.965):
					fb.quad(Vector3(x + 0.12, 0.03, y + 0.2), Vector3(x + 0.85, 0.03, y + 0.1), Vector3(x + 0.9, 0.03, y + 0.8), Vector3(x + 0.1, 0.03, y + 0.75), Color(0.03, 0.045, 0.05, 0.9) if celle else Color(0.12, 0.2, 0.3, 0.86))
				# ossa, macerie, teschi sparsi
				elif hv > 0.92:
					ob.box(Transform3D(Basis(Vector3.UP, hv2 * TAU), Vector3(x + 0.3 + hv2 * 0.4, 0.05, y + 0.4)), Vector3(0.5, 0.08, 0.09), Color(0.68, 0.65, 0.55), 0.1, 8)
					if hv2 > 0.5:
						ob.rock(Vector3(x + 0.7, 0.1, y + 0.6), Vector3(0.22, 0.2, 0.22), Color(0.74, 0.7, 0.6), 0.08, 0.2, hv)
				elif hv > 0.86:
					for q in 3:
						ob.rock(Vector3(x + 0.2 + hv2 * 0.6 + q * 0.1, 0.1, y + 0.3 + q * 0.2), Vector3(0.28, 0.2, 0.26), Color(0.30, 0.29, 0.31), 0.14, 0.45, hv * 9.0 + q)
				# macerie addossate ai muri
				var nw := 0
				for d in dirs:
					if not gm.is_floor(c + d) and gm.inb(c + d):
						nw += 1
				if l_ciottoli and nw > 0:
					for d in dirs:
						if not gm.is_floor(c + d) and gm.inb(c + d):
							var pe := Vector2(d.y, d.x)
							for q in 3:
								var t := (float(q) + 0.5) / 3.0 - 0.5
								var cc := Vector2(x + 0.5, y + 0.5) + Vector2(d) * 0.4 + pe * t * 0.95
								ob.rock(Vector3(cc.x, 0.07, cc.y), gm.area_look.get("ciottoli_dim", Vector3(0.36, 0.14, 0.3)) as Vector3, _k(gm.area_look.get("ciottoli_colore", Color(0.40, 0.39, 0.36)) as Color, 0.8 + _hash2(x * 3 + q, y, 70) * 0.5), 0.16, 0.3, _hash2(x, y * 3 + q, 71) * TAU)
				if nw > 0 and hv2 > 0.62 and l_macerie:
					ob.rock(Vector3(x + 0.5, 0.18, y + 0.5), Vector3(0.7, 0.34, 0.6), Color(0.28, 0.27, 0.29), 0.14, 0.4, hv * 7.0)
				if nw > 0 and hv2 < 0.18 and l_muschio:
					ob.rock(Vector3(x + 0.5, 0.1, y + 0.5), Vector3(0.6, 0.18, 0.5), Color(0.12, 0.2, 0.1), 0.18, 0.35, hv * 5.0)   # muschio
			else:
				var near := false
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						if gm.is_floor(Vector2i(x + dx, y + dy)):
							near = true
				if not near:
					continue
				var h := 2.8 + hv * 1.0
				var wcc := _k(gm.area_look.get("colore_muri", Color(0.30, 0.29, 0.28)) as Color, 0.9 + hv2 * 0.3) if celle else _k(wc, 0.7)
				wb.box(Transform3D(Basis.IDENTITY, Vector3(x + 0.5, h * 0.5, y + 0.5)), Vector3(1.0, h, 1.0), wcc, 0.1, 8)
				if l_filari:
					for hy: float in (gm.area_look.get("muro_filari", PackedFloat32Array([0.5, 1.0, 1.5, 2.0, 2.5])) as PackedFloat32Array):      # filari di pietra: giunti di malta scuri lungo le facce
						wb.box(Transform3D(Basis.IDENTITY, Vector3(x + 0.5, hy + _hash2(x, y, 80) * 0.1, y + 0.5)), Vector3(1.035, float(gm.area_look.get("filare_spessore", 0.05)), 1.035), _k(wcc, float(gm.area_look.get("filare_scurezza", 0.5))), 0.0, 8)
				_wall_faces(wb, ob, x, y, h, wc, c)
				# merlatura rotta sulla cima
				for q in 3:
					if _hash2(x, y, 20 + q) > 0.45:
						wb.box(Transform3D(Basis(Vector3.UP, hv2 * 0.5), Vector3(x + 0.2 + q * 0.3, h + 0.12, y + 0.2 + _hash2(x, y, 30 + q) * 0.6)), Vector3(0.26, 0.28 + _hash2(x, y, 40 + q) * 0.3, 0.3), _k(wc, 1.15), 0.2, 8)
	# luci soffuse: un bagliore freddo al centro di ogni stanza (si somma alle torce calde)
	if gm.rooms is Array:
		for ri4 in gm.rooms.size():
			var r4: Rect2i = gm.rooms[ri4]
			var rc: Vector2 = Vector2(r4.position) + Vector2(r4.size) * 0.5
			if not bool(gm.area_look.get("prigione", false)):
					var tinte_luce: Array = gm.area_look.get("luci_stanze", [])      # facoltativo: una luce d'ambiente per stanza
					room_lamps.append([rc, tinte_luce[ri4] if ri4 < tinte_luce.size() else gm.area_look.get("luce_stanze", _tema_luce(int(room_theme.get(ri4, 4))))])
	StanzaViva.nuova(self)
	_extras(fb, ob, wb, mw, mh)
	decor_lights.clear()
	_reg_props()
	if decor_blk != null and is_same(decor_blk, gm.block) and decor_area == str(gm.area) and decor_seed == str(gm.world_seed):
		for dc in decor_cells:
			gm.block.erase(dc)
	decor_cells.clear()
	decor_blk = gm.block
	decor_area = str(gm.area)
	decor_seed = str(gm.world_seed)
	var pb := W3DBuilder.new()
	pb.rn.seed = 14
	pb.sat = 1.75
	pb.con = 1.4
	pb.gain = 1.3
	if stile:      # luoghi con un aspetto proprio: colori degli arredi come sono, e niente ossa, paglia e monete del vecchio sotterraneo
		pb.sat = 1.08
		pb.con = 1.05
		pb.gain = 1.0
	elif gm.rooms is Array and gm.rooms.size() > 0 and not wood and str(gm.area) != Voce.AREA:
		_build_decor(pb, decor_lights)
	if wood and gm.rooms is Array:
		# case: una lampada a olio al centro di ogni stanza, luce calda e bassa
		for rw3 in gm.rooms:
			var rc3: Rect2i = rw3
			var cc3 := Vector2(rc3.position) + Vector2(rc3.size) * 0.5
			if not _dec_nascosto(Vector2i(roundi(cc3.x * 100.0), roundi(cc3.y * 100.0))):
				reg_static.append(["dec:hlamp", cc3, 0.0, 0, 0])
				_hlamp_make(ob, cc3, decor_lights)
	if gm.area_arredi_on:
		_arredi_scena(wb, ob, pb, decor_lights)
	for sl: Array in stile_luci:
		_luce_propria(sl[0], float(sl[1]), sl[2])
	_ed_apply_static([wb, ob, pb], ob, decor_lights)
	_ed_block_adds()
	if gm.area_arredi_on:
		_arredi_blocca()
	for pr in [[fb, false], [wb, true], [ob, true], [pb, true]]:
		var bld: W3DBuilder = pr[0]
		if bld.v.size() == 0:
			continue
		# grafica nuova: a riquadri, cosi' la scheda video disegna solo cio' che si inquadra
		for pezzo: W3DBuilder in (SotterraneiNuovi.a_riquadri(bld) if CasaNuova.accesa else [bld]):
			var mi := MeshInstance3D.new()
			mi.mesh = pezzo.mesh()
			mi.material_override = mat
			mi.extra_cull_margin = 3.0      # lo shader curva il mondo: il riquadro vero e' un poco piu' grande
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if pr[1] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			static_root.add_child(mi)


# ------------------------------------------------------------------ editor: oggetti-nodo (colonne, statue, tombe, tavoli...) dei dungeon e delle case
const ED_DEC_CAT := [["dec:sarc", "Sarcofago (interno)", true], ["dec:coffin", "Bara decorativa (interno)", true], ["dec:altar", "Altare con luce (interno)", true],
		["dec:statue", "Statua su piedistallo (interno)", true], ["dec:brazier", "Braciere con luce (interno)", true], ["dec:chest", "Scrigno decorativo (interno)", true],
		["dec:barrels", "Barili (interno)", true], ["dec:rack", "Cavalletto (interno)", true], ["dec:cage", "Gabbia appesa (interno)", true],
		["dec:torch", "Torcia a muro con luce (interno)", true], ["dec:beam", "Trave con lanterna (interno)", true], ["dec:candles", "Candele (interno)", true],
		["dec:hlamp", "Lampada a olio (casa)", true], ["dec:w_pillar", "Pilastro a muro (interno)", true], ["dec:w_skulls", "Fila di teschi (interno)", true],
		["dec:w_niche", "Nicchia con teschio (interno)", true], ["dec:w_banner", "Stendardo (interno)", true], ["dec:w_chains", "Catene (interno)", true],
		["dec:w_web", "Ragnatela (interno)", true]]
const ED_PROP_CAT := [["column_top", "Colonna"], ["statue_top", "Statua"], ["tomb", "Tomba"], ["skullpile", "Mucchio di teschi"], ["coffin", "Bara (rompibile)"],
		["barrel_top", "Botte"], ["crate_top", "Cassa"], ["sack_top", "Sacchi"], ["table_top", "Tavolo"], ["chair_top", "Sedia"], ["bed_top", "Letto"],
		["hearth_top", "Camino"], ["cauldron_top", "Calderone"], ["rack_top", "Rastrelliera"], ["shelf_top", "Scaffale"], ["anvil_top", "Incudine"],
		["pew_top", "Panca da chiesa"], ["lamp_top", "Lampione"], ["candelabra", "Candelabro"], ["brazier", "Braciere (prop)"], ["chest", "Scrigno (apribile)"]]
const ED_PROP_1X1 := ["chest", "brazier", "candelabra"]
var ed_made: Array = []        # props creati dall'editor


func ed_prop_names() -> Array:
	var out: Array = []
	for pc in ED_PROP_CAT:
		if ResourceLoader.exists("res://assets/sprites/%s.png" % str(pc[0])):
			out.append(["prop:" + str(pc[0]), str(pc[1]) + " (oggetto)", true])
	return out


func ed_prop_mesh(kind: String) -> ArrayMesh:
	if not W3DProps.ok(kind):
		return null
	var t := Game.tex(kind)
	var tw := float(t.get_width()) / 16.0
	var th := float(t.get_height()) / 16.0
	var m := _base_prop(kind, tw, th, hash(kind))
	if m == null:
		m = W3DProps.build(kind, tw, th, Color(0.45, 0.42, 0.4), hash(kind))
	return m


func _pfp(p: Prop) -> Vector2i:
	if not p.scene or p.spr == null or p.spr.texture == null:
		return Vector2i.ONE
	var t := p.spr.texture
	return Vector2i(maxi(1, ceili((t.get_width() - 4) / 16.0)), maxi(1, ceili((t.get_height() - 4) / 16.0)))


func _pcells(p: Prop, c: Vector2i) -> Array:
	var f := _pfp(p)
	var out: Array = []
	for dy in f.y:
		for dx in f.x:
			out.append(Vector2i(c.x + dx, c.y + dy))
	return out


func _pblock(p: Prop, c: Vector2i, on: bool) -> void:
	for cc in _pcells(p, c):
		if on:
			gm.block[cc] = true
		else:
			gm.block.erase(cc)


func _pset(p: Prop, c: Vector2i) -> void:
	var oc: Vector2i = p.get_meta("ed_c")
	var o: Vector2 = p.get_meta("ed_o")
	p.cell = c
	p.position = o + Vector2(c - oc) * 16.0
	for fe in gm.furn:
		if fe[0] == p:
			fe[1] = _pcells(p, c)


## applica le modifiche agli oggetti-nodo dell'area (spostamenti, nascosti, aggiunti); ritorna quante aggiunte non hanno trovato posto
func ed_apply_props() -> int:
	if world_on or gm.ents == null:
		return 0
	for n in ed_made:
		if is_instance_valid(n):
			var np: Prop = n
			_pblock(np, np.cell, false)
			gm.props.erase(np)
			for fi in range(gm.furn.size() - 1, -1, -1):
				if gm.furn[fi][0] == np:
					gm.furn.remove_at(fi)
			np.queue_free()
	ed_made.clear()
	var all: Array = gm.ents.get_children()
	for n in all:
		if not is_instance_valid(n) or not (n is Prop) or (n as Prop).spr == null or n.is_queued_for_deletion():
			continue
		var p: Prop = n
		if not p.has_meta("ed_o"):
			p.set_meta("ed_o", p.position)
			p.set_meta("ed_c", p.cell)
			p.set_meta("ed_bl", gm.block.has(p.cell))
			p.set_meta("ed_st", 0)
			p.set_meta("ed_ip", gm.props.has(p))
		var st := int(p.get_meta("ed_st"))
		var bl := bool(p.get_meta("ed_bl"))
		var oc: Vector2i = p.get_meta("ed_c")
		var o: Vector2 = p.get_meta("ed_o")
		var want := 0
		var wd := Vector2i.ZERO
		var wyaw := 0.0
		var wsc := 1.0
		for e in ed_props:
			if str(e.get("t", "")) != "add" and str(e.get("k", "")) == p.kind and int(e.get("ox", 0)) == roundi(o.x) and int(e.get("oy", 0)) == roundi(o.y):
				want = 2 if str(e["t"]) == "del" else 1
				wd = Vector2i(int(e.get("dx", 0)), int(e.get("dy", 0)))
				wyaw = float(e.get("yaw", 0.0))
				wsc = float(e.get("sc", 1.0))
		if wyaw != 0.0 or wsc != 1.0:
			p.set_meta("ed_yaw", wyaw)
			p.set_meta("ed_sc", wsc)
		elif p.has_meta("ed_yaw"):
			p.remove_meta("ed_yaw")
			p.remove_meta("ed_sc")
		if want == 0 and st == 0:
			continue
		if bl:
			_pblock(p, p.cell, false)
		p.visible = true
		if bool(p.get_meta("ed_ip")) and not gm.props.has(p):
			gm.props.append(p)
		_pset(p, oc)
		if want == 2:
			p.visible = false
			gm.props.erase(p)
		else:
			_pset(p, oc + wd)
			if bl:
				_pblock(p, p.cell, true)
		p.set_meta("ed_st", want)
	var failed := 0
	for e in ed_props.duplicate():
		if str(e.get("t", "")) != "add":
			continue
		var c := Vector2i(int(e["cx"]), int(e["cy"]))
		var kd := str(e["k"])
		var made: Prop = _ed_spawn_prop(kd, c)
		if made == null:
			failed += 1
			continue
		if float(e.get("yaw", 0.0)) != 0.0 or float(e.get("sc", 1.0)) != 1.0:
			made.set_meta("ed_yaw", float(e.get("yaw", 0.0)))
			made.set_meta("ed_sc", float(e.get("sc", 1.0)))
		made.set_meta("ed_entry", e)
		made.set_meta("ed_o", made.position)
		made.set_meta("ed_c", made.cell)
		made.set_meta("ed_bl", true)
		made.set_meta("ed_st", 0)
		ed_made.append(made)
	_reg_props()
	return failed


## crea un oggetto-nodo dell'editor: l'utente decide dove metterlo, quindi niente vincoli di spazio libero (serve solo che sia pavimento)
func _ed_spawn_prop(kd: String, c: Vector2i) -> Prop:
	if not gm.is_floor(c):
		return null
	if kd in ED_PROP_1X1:
		var had: bool = gm.block.has(c)
		gm.block.erase(c)
		var np: Prop = gm.add_prop(kd, c)
		if np == null and had:
			gm.block[c] = true
		return np
	var f: Vector2i = gm.tex_fp(kd)
	var p := Prop.new()
	p.setup_top(kd, c, f)
	var cells: Array = []
	for dy in f.y:
		for dx in f.x:
			var cc := Vector2i(c.x + dx, c.y + dy)
			gm.block[cc] = true
			cells.append(cc)
	gm.ents.add_child(p)
	if str(gm.area).begins_with("int|"):
		gm.furn.append([p, cells])
	gm.add_fx(p, kd, f, false)
	return p


func ed_entry_ok(e: Dictionary) -> bool:
	for n in ed_made:
		if is_instance_valid(n) and (n as Node).has_meta("ed_entry") and is_same((n as Node).get_meta("ed_entry"), e):
			return true
	return false


## registra i props vivi (visibili) cosi' l'editor li puo' selezionare: [tipo, centro, 0, nodo, raggio]
func _reg_props() -> void:
	for i in range(reg_static.size() - 1, -1, -1):
		if str(reg_static[i][0]).begins_with("prop:"):
			reg_static.remove_at(i)
	if world_on or gm.ents == null:
		return
	for n in gm.ents.get_children():
		if not is_instance_valid(n) or not (n is Prop) or n.is_queued_for_deletion():
			continue
		var p: Prop = n
		if p.kind == "" or p.spr == null or p.spr.texture == null or not p.visible:
			continue
		var f := _pfp(p)
		reg_static.append(["prop:" + p.kind, _sprite_center(p, p.spr) / 16.0, 0.0, p, maxf(1.0, float(maxi(f.x, f.y)) * 0.5 + 0.4)])


func _prop_entry(p: Prop, create: bool) -> Dictionary:
	var o: Vector2 = p.get_meta("ed_o")
	for e in ed_props:
		if str(e.get("t", "")) != "add" and str(e.get("k", "")) == p.kind and int(e.get("ox", 0)) == roundi(o.x) and int(e.get("oy", 0)) == roundi(o.y):
			return e
	if not create:
		return {}
	var ne := {"t": "mv", "k": p.kind, "ox": roundi(o.x), "oy": roundi(o.y), "dx": 0, "dy": 0}
	ed_props.append(ne)
	return ne


func ed_prop_move(p: Prop, d: Vector2i) -> bool:
	if p.has_meta("ed_entry"):
		var e: Dictionary = p.get_meta("ed_entry")
		var ox := int(e["cx"])
		var oy := int(e["cy"])
		e["cx"] = ox + d.x
		e["cy"] = oy + d.y
		ed_apply_props()
		if not ed_entry_ok(e):          # posto non valido: l'oggetto torna dov'era
			e["cx"] = ox
			e["cy"] = oy
			ed_apply_props()
			return false
		return true
	var e2 := _prop_entry(p, true)
	e2["t"] = "mv"
	e2["dx"] = int(e2.get("dx", 0)) + d.x
	e2["dy"] = int(e2.get("dy", 0)) + d.y
	ed_apply_props()
	return true


func ed_prop_turn(p: Prop, d_yaw: float, factor: float) -> Dictionary:
	var e: Dictionary
	if p.has_meta("ed_entry"):
		e = p.get_meta("ed_entry")
	else:
		e = _prop_entry(p, true)
	e["yaw"] = fposmod(float(e.get("yaw", 0.0)) + d_yaw, TAU)
	e["sc"] = clampf(float(e.get("sc", 1.0)) * factor, 0.3, 4.0)
	ed_apply_props()
	return e


func ed_prop_delete(p: Prop) -> void:
	if p.has_meta("ed_entry"):
		ed_props.erase(p.get_meta("ed_entry"))
	else:
		var e := _prop_entry(p, true)
		e["t"] = "del"
	ed_apply_props()


## pavimento, muri e manto dell'area secondo i metadati look_* della sua scena; ritorna le luci dei muri (vetrate, vene di lava)
func _stile_interno(fb: W3DBuilder, wb: W3DBuilder, ob: W3DBuilder, mw: int, mh: int) -> Array:
	var celle := {}
	for y in mh:
		for x in mw:
			if gm.is_floor(Vector2i(x, y)):
				celle[Vector2i(x, y)] = true
	if gm.area_look.has("malora"):
		gm.area_look["_stanze"] = gm.rooms
	CasaNuova.celle = celle
	CasaNuova.occupate = gm.block.duplicate()
	for fk in gm.flick:      # le lanterne appese al muro
		if is_instance_valid(fk[0]):
			CasaNuova.occupate[Vector2i(((fk[0] as Node2D).global_position / 16.0).floor())] = true
	var d := InterniStile.costruisci(gm.area_look, celle, func(c: Vector2i) -> int: return int(gm.room_of[gm.idx(c)]), fb, wb, ob)
	if d["manto"] != null:
		static_root.add_child(d["manto"])
	if bool(gm.area_look.get("tappeto", false)):      # la guida rossa col bordo d'oro (solo dove c'e' qualcuno da onorare)
		for c: Vector2i in celle:
			if not gm.has_carpet(c):
				continue
			fb.mat = W3DBuilder.M_PLAIN
			InterniStile._q(fb, c.x, c.y, c.x + 1, c.y + 1, 0.037, Color(0.2, 0.025, 0.035) * (0.9 + 0.2 * InterniStile.nz(c.x * 0.7, c.y * 0.7)) + Color(0, 0, 0, 1))
			var lato := 0.0 if not gm.has_carpet(c + Vector2i(-1, 0)) else 0.88
			InterniStile._q(fb, c.x + lato, c.y, c.x + lato + 0.12, c.y + 1, 0.04, gm.area_look.get("colore_accento", GOLD))
			fb.mat = 0
	return d["luci"]


## una luce con intensita' e colore suoi (non quelli delle torce dell'area)
func _luce_propria(p: Vector3, en: float, col: Color) -> void:
	decor_lights.append(p)
	decor_light_par[Vector2i(roundi(p.x * 100.0), roundi(p.z * 100.0))] = [en, col]


## elementi d'atmosfera: torce con fiamma, travi con lanterne sui corridoi, cerchi runici, candele
func _extras(fb: W3DBuilder, ob: W3DBuilder, wb: W3DBuilder, mw: int, mh: int) -> void:
	# torce: staffa di ferro, fiamma emissiva a schegge, anello di bagliore
	for f in gm.flick:
		var l = f[0]
		if not is_instance_valid(l) or not (l as CanvasItem).visible:
			continue
		# il disegno 2D della torcia viene nascosto dopo il primo giro: ricostruendo l'area non vuol dire che sia spenta
		if not (l as CanvasItem).is_visible_in_tree() and not (l as Node).get_parent().has_meta("torcia"):
			continue
		var gp: Vector2 = (l as Node2D).global_position / 16.0
		if ed_hide_keys.has(Vector2i(roundi(gp.x * 100.0), roundi(gp.y * 100.0))):
			continue
		if InterniStile.attivo(gm.area_look):
			# solo le torce dei muri (le lampade hanno il loro arredo), appoggiate alla parete
			var tn: Node = (l as Node).get_parent()
			if tn != null and tn.has_meta("torcia"):
				var tc: Vector2i = tn.get_meta("torcia")
				InterniStile.torcia(str(gm.area_look.get("torcia", "")), ob, Vector2(tc.x + 0.5, tc.y + 1.16), gm.area_look.get("colore_accento", GOLD))
			continue
		reg_static.append(["dec:torch", gp, 0.0, 0, 0])
		_torch_make(ob, gp)
	# travi di legno sopra i corridoi stretti, con anelli e lanterne appese
	for y in range(1, mh - 1):
		for x in range(1, mw - 1):
			var c := Vector2i(x, y)
			if not gm.is_floor(c):
				continue
			var wl: bool = not gm.is_floor(Vector2i(x - 1, y))
			var wr: bool = not gm.is_floor(Vector2i(x + 1, y))
			var wu: bool = not gm.is_floor(Vector2i(x, y - 1))
			var wd: bool = not gm.is_floor(Vector2i(x, y + 1))
			var bkey := Vector2i(roundi((x + 0.5) * 100.0), roundi((y + 0.5) * 100.0))
			if wl and wr and (y % 5 == 0):
				if not _dec_nascosto(bkey):
					var lant := 1 if _hash2(x, y, 90) < 0.5 else 0
					reg_static.append(["dec:beam", Vector2(x + 0.5, y + 0.5), 0.0, lant, 0])
					_beam_make(wb, ob, Vector2(x + 0.5, y + 0.5), 0.0, lant == 1)
			elif wu and wd and (x % 5 == 0):
				if not _dec_nascosto(bkey):
					reg_static.append(["dec:beam", Vector2(x + 0.5, y + 0.5), PI * 0.5, 0, 0])
					_beam_make(wb, ob, Vector2(x + 0.5, y + 0.5), PI * 0.5, false)
	# cerchi runici luminosi al centro delle stanze grandi
	if gm.rooms is Array:
		for ri3 in gm.rooms.size():
			var r: Rect2i = gm.rooms[ri3]
			if r.size.x < 9 or r.size.y < 7 or int(room_theme.get(ri3, 4)) != 3 or bool(gm.area_look.get("prigione", false)) or InterniStile.attivo(gm.area_look):
				continue
			var cc := Vector2(r.position) + Vector2(r.size) * 0.5
			var rad := minf(3.0, minf(r.size.x, r.size.y) * 0.33)
			var col := Color(0.42, 0.22, 1.0, 0.5)
			for i in 28:
				var a0 := TAU * i / 28.0
				var a1 := TAU * (i + 0.7) / 28.0
				fb.quad(Vector3(cc.x + cos(a0) * rad, 0.034, cc.y + sin(a0) * rad), Vector3(cc.x + cos(a0) * (rad - 0.12), 0.034, cc.y + sin(a0) * (rad - 0.12)), Vector3(cc.x + cos(a1) * (rad - 0.12), 0.034, cc.y + sin(a1) * (rad - 0.12)), Vector3(cc.x + cos(a1) * rad, 0.034, cc.y + sin(a1) * rad), col)
			for i in 5:
				var a2 := TAU * i / 5.0 + 0.3
				var a3 := a2 + TAU * 2.0 / 5.0
				var p0 := Vector3(cc.x + cos(a2) * (rad - 0.2), 0.034, cc.y + sin(a2) * (rad - 0.2))
				var p1 := Vector3(cc.x + cos(a3) * (rad - 0.2), 0.034, cc.y + sin(a3) * (rad - 0.2))
				ob.box(Transform3D(Basis(Vector3.UP, -atan2(p1.z - p0.z, p1.x - p0.x)), (p0 + p1) * 0.5 + Vector3(0, 0.02, 0)), Vector3(p0.distance_to(p1), 0.012, 0.07), col, 0.0, 8)
	if InterniStile.attivo(gm.area_look):      # le candele sparse sono del vecchio sotterraneo
		return
	# candele sparse sul pavimento vicino ai muri
	for y in range(1, mh - 1):
		for x in range(1, mw - 1):
			if gm.is_floor(Vector2i(x, y)) and _hash2(x, y, 55) > 0.985 and not bool(gm.area_look.get("prigione", false)):
				if not _dec_nascosto(Vector2i(roundi((x + 0.5) * 100.0), roundi((y + 0.5) * 100.0))):
					reg_static.append(["dec:candles", Vector2(x + 0.5, y + 0.5), 0.0, 0, 0])
					_candles_make(ob, Vector2(x + 0.5, y + 0.5))


# ------------------------------------------------------------------ arredi del dungeon (modelli poligonali)
const WOOD_D := Color(0.24, 0.15, 0.09)
const IRON := Color(0.17, 0.17, 0.19)
const GOLD := Color(0.78, 0.6, 0.2)
const BONE := Color(0.78, 0.74, 0.64)
const CLOTH_R := Color(0.38, 0.06, 0.09)


var dscale := 1.0


func _tr(p: Vector3, yaw: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * dscale), p)


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _m_chest(b: W3DBuilder, p: Vector3, yaw: float, open: bool) -> void:
	var n0 := b.v.size()
	_m_chest_d(b, p, yaw, open)
	b.segna_disegno(n0)


func _m_chest_d(b: W3DBuilder, p: Vector3, yaw: float, open: bool) -> void:
	var t := _tr(p, yaw)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.28, 0)), Vector3(0.92, 0.56, 0.64), WOOD_D, 0.14, 8)
	b.cyl(t * Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(0.46, 0.56, 0)), 0.32, 0.32, 0.92, 8, Color(0.3, 0.19, 0.11), 0.14)
	for x in [-0.3, 0.0, 0.3]:
		b.box(t * Transform3D(Basis.IDENTITY, Vector3(x, 0.4, 0)), Vector3(0.07, 0.8, 0.7), IRON, 0.1, 8)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.5, 0.34)), Vector3(0.14, 0.18, 0.05), GOLD, 0.1, 8)
	for sx in [-0.4, 0.4]:
		b.box(t * Transform3D(Basis.IDENTITY, Vector3(sx, 0.05, 0.3)), Vector3(0.12, 0.1, 0.12), IRON, 0.1, 8)
	if open:
		b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.62, 0)), Vector3(0.7, 0.04, 0.4), Color(0.9, 0.7, 0.2, 0.2), 0.0, 8)


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _m_sarcophagus(b: W3DBuilder, p: Vector3, yaw: float, broken: bool) -> void:
	var n0 := b.v.size()
	_m_sarcophagus_d(b, p, yaw, broken)
	b.segna_disegno(n0)


func _m_sarcophagus_d(b: W3DBuilder, p: Vector3, yaw: float, broken: bool) -> void:
	var t := _tr(p, yaw)
	var st := Color(0.34, 0.33, 0.35)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.25, 0)), Vector3(2.0, 0.5, 0.92), _k(st, 0.85), 0.16, 8)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.07, 0)), Vector3(2.2, 0.14, 1.05), _k(st, 0.65), 0.12, 8)
	var off := Vector3(0.45, 0, 0.1) if broken else Vector3.ZERO
	var rot := Basis(Vector3.UP, 0.18 if broken else 0.0)
	b.box(t * Transform3D(rot, Vector3(0, 0.61, 0) + off), Vector3(2.05, 0.22, 1.0), st, 0.16, 8)
	b.box(t * Transform3D(rot, Vector3(0, 0.78, 0) + off), Vector3(1.8, 0.14, 0.56), _k(st, 1.12), 0.16, 8)
	b.rock(t * Vector3(-0.78, 0.88, 0) + off, Vector3(0.42, 0.28, 0.4), _k(st, 1.1), 0.14, 0.2, 0.0)
	b.box(t * Transform3D(rot, Vector3(0.1, 0.87, 0) + off), Vector3(0.1, 0.05, 0.5), _k(st, 0.6), 0.1, 8)
	b.box(t * Transform3D(rot, Vector3(0.1, 0.87, 0) + off), Vector3(0.7, 0.05, 0.09), _k(st, 0.6), 0.1, 8)
	if broken:
		b.box(t * Transform3D(Basis.IDENTITY, Vector3(-0.6, 0.52, 0)), Vector3(0.7, 0.02, 0.6), Color(0.01, 0.01, 0.015), 0.0, 8)
		b.box(t * Transform3D(Basis(Vector3.UP, 0.6), Vector3(-0.55, 0.56, 0.1)), Vector3(0.45, 0.07, 0.09), BONE, 0.1, 8)


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _m_coffin(b: W3DBuilder, p: Vector3, yaw: float, ajar: bool) -> void:
	var n0 := b.v.size()
	_m_coffin_d(b, p, yaw, ajar)
	b.segna_disegno(n0)


func _m_coffin_d(b: W3DBuilder, p: Vector3, yaw: float, ajar: bool) -> void:
	var t := _tr(p, yaw)
	var wd := WOOD_D
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0.1, 0.2, 0)), Vector3(1.5, 0.4, 0.58), wd, 0.14, 8)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(-0.72, 0.2, 0)), Vector3(0.52, 0.4, 0.78), _k(wd, 1.05), 0.14, 8)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0.98, 0.2, 0)), Vector3(0.34, 0.4, 0.4), _k(wd, 0.95), 0.14, 8)
	var rot := Basis(Vector3.UP, 0.22) if ajar else Basis.IDENTITY
	var off := Vector3(0.0, 0.0, 0.2) if ajar else Vector3.ZERO
	b.box(t * Transform3D(rot, Vector3(0.1, 0.43, 0) + off), Vector3(1.55, 0.07, 0.6), _k(wd, 1.2), 0.14, 8)
	b.box(t * Transform3D(rot, Vector3(-0.72, 0.43, 0) + off), Vector3(0.55, 0.07, 0.8), _k(wd, 1.15), 0.14, 8)
	b.box(t * Transform3D(rot, Vector3(-0.1, 0.48, 0) + off), Vector3(0.7, 0.04, 0.07), Color(0.4, 0.34, 0.28), 0.1, 8)
	b.box(t * Transform3D(rot, Vector3(0.0, 0.48, 0) + off), Vector3(0.07, 0.04, 0.35), Color(0.4, 0.34, 0.28), 0.1, 8)
	if ajar:
		b.box(t * Transform3D(Basis.IDENTITY, Vector3(0.3, 0.3, -0.34)), Vector3(0.3, 0.05, 0.08), BONE, 0.1, 8)
		b.box(t * Transform3D(Basis.IDENTITY, Vector3(0.5, 0.3, -0.38)), Vector3(0.06, 0.05, 0.2), BONE, 0.1, 8)


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _m_altar(b: W3DBuilder, p: Vector3, yaw: float, lamps: Array) -> void:
	var n0 := b.v.size()
	_m_altar_d(b, p, yaw, lamps)
	b.segna_disegno(n0)


func _m_altar_d(b: W3DBuilder, p: Vector3, yaw: float, lamps: Array) -> void:
	var t := _tr(p, yaw)
	var st := Color(0.30, 0.28, 0.31)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.09, 0)), Vector3(2.4, 0.18, 1.5), _k(st, 0.8), 0.14, 8)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.27, 0)), Vector3(2.1, 0.18, 1.2), _k(st, 0.9), 0.14, 8)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.66, 0)), Vector3(1.8, 0.6, 0.8), st, 0.16, 8)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.99, 0)), Vector3(1.95, 0.08, 0.92), _k(st, 1.15), 0.14, 8)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 1.04, 0)), Vector3(1.3, 0.03, 0.8), CLOTH_R, 0.1, 8)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 1.01, 0.46)), Vector3(1.3, 0.3, 0.03), _k(CLOTH_R, 0.85), 0.1, 8)
	b.rock(t * Vector3(0.1, 1.2, 0), Vector3(0.3, 0.26, 0.28), BONE, 0.08, 0.2, 0.0)
	b.cyl(t * Transform3D(Basis.IDENTITY, Vector3(-0.5, 1.06, 0.05)), 0.09, 0.06, 0.2, 6, GOLD, 0.1)
	for cx in [-0.8, 0.75, 0.5]:
		b.cyl(t * Transform3D(Basis.IDENTITY, Vector3(cx, 1.06, -0.2)), 0.045, 0.04, 0.22, 5, Color(0.82, 0.78, 0.66), 0.1)
		b.shard(t * Vector3(cx, 1.3, -0.2), t * Vector3(cx, 1.5, -0.2), 0.045, 0.035, Color(1.0, 0.75, 0.35, 0.0), 0.4, 0.0, 0.0)
	var lp: Vector3 = t * Vector3(0, 1.6, 0)
	lamps.append(lp)
	for q in 5:
		var a := TAU * q / 5.0
		b.box(t * Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * 1.5, 0.02, sin(a) * 1.15)), Vector3(0.5, 0.012, 0.06), Color(0.42, 0.2, 1.0, 0.55), 0.0, 8)


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _m_brazier(b: W3DBuilder, p: Vector3, lamps: Array) -> void:
	var n0 := b.v.size()
	_m_brazier_d(b, p, lamps)
	b.segna_disegno(n0)


func _m_brazier_d(b: W3DBuilder, p: Vector3, lamps: Array) -> void:
	var t := _tr(p, 0.0)
	for q in 3:
		var a := TAU * q / 3.0
		b.box(t * Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3(0, 0, 1), 0.28), Vector3(cos(a) * 0.2, 0.42, sin(a) * 0.2)), Vector3(0.06, 0.9, 0.06), IRON, 0.1, 8)
	b.cyl(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.78, 0)), 0.3, 0.44, 0.26, 8, Color(0.22, 0.2, 0.2), 0.12)
	b.cyl(t * Transform3D(Basis.IDENTITY, Vector3(0, 1.0, 0)), 0.34, 0.2, 0.06, 8, Color(1.0, 0.4, 0.12, 0.5), 0.2)
	b.shard(t * Vector3(0, 1.0, 0), t * Vector3(0, 1.7, 0), 0.2, 0.17, Color(1.0, 0.45, 0.12, 0.45), 0.4, 0.0, 0.1)
	b.shard(t * Vector3(0.05, 1.05, 0), t * Vector3(0.05, 1.45, 0), 0.09, 0.07, Color(1.0, 0.8, 0.4, 0.3), 0.4, 0.0, 0.1)
	lamps.append(t * Vector3(0, 1.9, 0))


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _m_statue(b: W3DBuilder, p: Vector3, yaw: float) -> void:
	var n0 := b.v.size()
	_m_statue_d(b, p, yaw)
	b.segna_disegno(n0)


func _m_statue_d(b: W3DBuilder, p: Vector3, yaw: float) -> void:
	var t := _tr(p, yaw)
	var st := Color(0.33, 0.33, 0.36)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.22, 0)), Vector3(0.95, 0.44, 0.95), _k(st, 0.8), 0.14, 8)
	b.cyl(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.44, 0)), 0.36, 0.2, 1.15, 6, st, 0.16)
	b.rock(t * Vector3(0, 1.75, 0), Vector3(0.36, 0.4, 0.36), _k(st, 1.1), 0.14, 0.2, 0.0)
	b.cyl(t * Transform3D(Basis(Vector3(0, 0, 1), 0.5), Vector3(0.18, 1.5, 0)), 0.08, 0.06, 0.55, 5, _k(st, 0.9), 0.14)
	b.cyl(t * Transform3D(Basis(Vector3(0, 0, 1), -0.5), Vector3(-0.18, 1.5, 0)), 0.08, 0.06, 0.55, 5, _k(st, 0.9), 0.14)
	b.box(t * Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0, 1.72, -0.2)), Vector3(0.5, 0.2, 0.12), _k(st, 0.7), 0.14, 8)


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _m_barrels(b: W3DBuilder, p: Vector3, yaw: float, r: RandomNumberGenerator) -> void:
	var n0 := b.v.size()
	_m_barrels_d(b, p, yaw, r)
	b.segna_disegno(n0)


func _m_barrels_d(b: W3DBuilder, p: Vector3, yaw: float, r: RandomNumberGenerator) -> void:
	var t := _tr(p, yaw)
	for q in 3:
		var o := Vector3(-0.25 + q * 0.27, 0, r.randf_range(-0.2, 0.2))
		b.cyl(t * Transform3D(Basis.IDENTITY, o), 0.26, 0.26, 0.78, 7, _k(WOOD_D, 1.1), 0.14)
		b.cyl(t * Transform3D(Basis.IDENTITY, o + Vector3(0, 0.2, 0)), 0.275, 0.275, 0.05, 7, IRON, 0.05, false)
		b.cyl(t * Transform3D(Basis.IDENTITY, o + Vector3(0, 0.55, 0)), 0.275, 0.275, 0.05, 7, IRON, 0.05, false)
	b.box(t * Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.0, 0.2, 0.42)), Vector3(0.55, 0.4, 0.5), WOOD_D, 0.14, 8)
	b.box(t * Transform3D(Basis(Vector3.UP, 0.1), Vector3(0.05, 0.6, 0.4)), Vector3(0.4, 0.34, 0.4), _k(WOOD_D, 1.1), 0.14, 8)


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _m_rack(b: W3DBuilder, p: Vector3, yaw: float) -> void:
	var n0 := b.v.size()
	_m_rack_d(b, p, yaw)
	b.segna_disegno(n0)


func _m_rack_d(b: W3DBuilder, p: Vector3, yaw: float) -> void:
	# cavalletto di tortura / rastrelliera di legno con ferri
	var t := _tr(p, yaw)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.45, 0)), Vector3(1.9, 0.12, 0.7), WOOD_D, 0.14, 8)
	for sx in [-0.9, 0.9]:
		for sz in [-0.3, 0.3]:
			b.box(t * Transform3D(Basis.IDENTITY, Vector3(sx, 0.22, sz)), Vector3(0.12, 0.44, 0.12), _k(WOOD_D, 0.85), 0.12, 8)
	b.cyl(t * Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(1.05, 0.65, 0)), 0.1, 0.1, 0.2, 6, _k(WOOD_D, 1.2), 0.12)
	b.cyl(t * Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(-0.85, 0.65, 0)), 0.1, 0.1, 0.2, 6, _k(WOOD_D, 1.2), 0.12)
	for sx in [-0.5, 0.2]:
		b.box(t * Transform3D(Basis(Vector3.UP, 0.3), Vector3(sx, 0.55, 0.0)), Vector3(0.5, 0.08, 0.1), IRON, 0.1, 8)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0.45, 0.53, 0.0)), Vector3(0.55, 0.05, 0.12), BONE, 0.1, 8)


## (disegno) cio' che costruisce si disegna come i personaggi: W3DBuilder.segna_disegno
func _m_cage(b: W3DBuilder, p: Vector3, lamps: Array) -> void:
	var n0 := b.v.size()
	_m_cage_d(b, p, lamps)
	b.segna_disegno(n0)


func _m_cage_d(b: W3DBuilder, p: Vector3, lamps: Array) -> void:
	# gabbia sospesa con scheletro, appesa a una catena (sopra la testa: nessuna collisione)
	var t := _tr(p, 0.0)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 3.0, 0)), Vector3(0.04, 1.6, 0.04), IRON, 0.1, 8)
	b.cyl(t * Transform3D(Basis.IDENTITY, Vector3(0, 2.2, 0)), 0.5, 0.5, 0.06, 8, IRON, 0.1)
	b.cyl(t * Transform3D(Basis.IDENTITY, Vector3(0, 1.1, 0)), 0.5, 0.5, 0.06, 8, IRON, 0.1)
	for q in 8:
		var a := TAU * q / 8.0
		b.box(t * Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.48, 1.65, sin(a) * 0.48)), Vector3(0.04, 1.1, 0.04), IRON, 0.1, 8)
	b.rock(t * Vector3(0, 1.3, 0), Vector3(0.28, 0.26, 0.28), BONE, 0.08, 0.2, 0.0)
	b.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 1.18, 0)), Vector3(0.22, 0.2, 0.12), _k(BONE, 0.9), 0.1, 8)


var decor_cells: Array = []     # celle bloccate dagli arredi generati (si ricalcolano a ogni ricostruzione, cosi' spostare o togliere un arredo libera il passaggio)
var decor_area := ""
var decor_seed := ""
var decor_blk = null
const DEC_HALF := {"sarc": Vector2(1.5, 1.0), "coffin": Vector2(1.5, 0.5), "altar": Vector2(2.0, 1.5), "rack": Vector2(1.5, 0.5), "chest": Vector2(1.0, 0.5),
		"barrels": Vector2(0.5, 1.0), "statue": Vector2(0.5, 0.5), "brazier": Vector2(0.5, 0.5)}


func _ed_erased(c0: Vector2i, fw: int, fh: int) -> bool:
	for e in ed_erase:
		var ep := Vector2(float(e[0]), float(e[1]))
		for dy in fh:
			for dx in fw:
				if Vector2(c0.x + dx + 0.5, c0.y + dy + 0.5).distance_to(ep) < float(e[2]):
					return true
	return false


## arredo generato da non fare: nascosto con F12, o l'area ha i suoi arredi nella scena (scenes/aree/, nodo Arredi3D)
func _dec_nascosto(k: Vector2i) -> bool:
	return gm.area_arredi_on or ed_hide_keys.has(k)


## gli arredi 3D della scena dell'area: fatti come li faceva il codice (stessi numeri casuali, stessi costruttori)
## prigionieri incatenati: personaggi disegnati (laboratorio), seduti contro il muro con le braccia legate in alto
var fig_fisse: Array = []
var decor_light_par: Dictionary = {}      # luci delle torce con intensita' e colore propri (metadati "en" e "col" del segnaposto in Godot)


var world_look: Dictionary = {}
var world_look_ok := false


## aspetto del mondo aperto: i metadati look_* della radice di scenes/mondo/mondo.tscn (si modificano in Godot)
func _world_look_load() -> void:
	world_look_ok = true
	var ps := load("res://scenes/mondo/mondo.tscn") as PackedScene
	if ps == null:
		return
	var st := ps.get_state()
	for i in st.get_node_property_count(0):
		var pn := str(st.get_node_property_name(0, i))
		if pn.begins_with("metadata/look_"):
			world_look[pn.substr(14)] = st.get_node_property_value(0, i)


## un parametro d'aspetto: dalla scena dell'area, o dal mondo aperto quando si e' fuori; il valore del codice e' solo l'ultima rete
func _L(key: String, def: Variant) -> Variant:
	if world_on:
		if not world_look_ok:
			_world_look_load()
		return world_look.get(key, def)
	return gm.area_look.get(key, def)


func _tema_tinta(th: int) -> Vector3:
	var a = gm.area_look.get("temi_tinte", null)
	if a is Array and th >= 0 and th < (a as Array).size():
		var c: Color = a[th]
		return Vector3(c.r, c.g, c.b)
	return TH_TINT[th]


func _tema_luce(th: int) -> Color:
	var a = gm.area_look.get("temi_luci", null)
	if a is Array and th >= 0 and th < (a as Array).size():
		return a[th]
	return TH_LIGHT[th]


func _look_v3(k: String, d: Vector3) -> Vector3:
	var c = gm.area_look.get(k, null)
	if c is Color:
		return Vector3(c.r, c.g, c.b)
	return d


func _prigioniero(vivo: bool, p: Vector2, yaw: float, seme: int, par: Dictionary = {}) -> void:
	var nm := "contadino" if vivo else "scheletro"
	if not ResourceLoader.exists("res://scenes/personaggi/%s.tscn" % nm):
		return
	var holder := Node3D.new()
	holder.position = Vector3(p.x, 0.0, p.y)
	holder.rotation.y = yaw + PI
	var fig := disegno_figura(nm)
	fig.rotation.y = 0.0
	holder.add_child(fig)
	var mosse := fig.get_node_or_null("Mosse")
	if mosse != null:
		mosse.queue_free()       # posa fissa: niente animazione che la sovrascrive
	var verso := fig.get_node_or_null("Verso") as Node3D
	if verso != null:
		var gs := fig.find_children("Gamba_*", "Node3D", true, false)
		var py := 0.5
		for g in gs:
			(g as Node3D).rotation = Vector3(float(par.get("gambe", 1.4)) + (seme % 3) * 0.08, 0.0, ((seme % 5) - 2) * 0.07 * (1.0 if g.name.ends_with("sx") else -1.0))
			py = (g as Node3D).position.y
		verso.position.y = -(py - 0.14)
		var corpo := verso.get_node_or_null("Corpo") as Node3D
		if corpo != null:
			corpo.rotation.x = 0.1 if vivo else 0.28
			var testa := corpo.get_node_or_null("Testa") as Node3D
			if testa != null:
				testa.rotation = Vector3(float(par.get("testa", 0.45 if vivo else 0.6)), 0.0, ((seme % 4) - 1.5) * 0.14)
			var bs := corpo.get_node_or_null("Braccio_sx") as Node3D
			var bd := corpo.get_node_or_null("Braccio_dx") as Node3D
			if bs != null:
				bs.rotation.z = -(PI - float(par.get("braccia", 0.45)) - (seme % 3) * 0.1)
			if bd != null:
				bd.rotation.z = PI - float(par.get("braccia", 0.45)) + 0.05 - (seme % 4) * 0.08
	vp.add_child(holder)
	for mi in holder.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).set_instance_shader_parameter("curva_i", 1.0)
	fig_fisse.append(holder)


func _arredi_scena(wb: W3DBuilder, ob: W3DBuilder, pb: W3DBuilder, lamps: Array) -> void:
	for f in fig_fisse:
		if is_instance_valid(f):
			(f as Node).queue_free()
	fig_fisse.clear()
	decor_light_par.clear()
	for a: Dictionary in gm.area_arredi:
		var pv := Vector2(float(a["x"]), float(a["z"]))
		if ed_hide_keys.has(Vector2i(roundi(pv.x * 100.0), roundi(pv.y * 100.0))):
			continue
		var kk := str(a["k"])
		if kk == "dec:prigioniero" or kk == "dec:prigioniero_morto":
			_prigioniero(kk == "dec:prigioniero", pv, float(a["yaw"]), int(str(a["st"])), a.get("par", {}))
			continue
		var item := kk.substr(4)
		if StanzaViva.prende(gm, item) and not StanzaViva.rotto(gm, pv):      # si rompe e brucia: una mesh per conto suo
			var vb := W3DBuilder.new()
			vb.sat = pb.sat
			vb.con = pb.con
			vb.gain = pb.gain
			vb.rn.state = int(str(a["os"]))
			var vr := RandomNumberGenerator.new()
			vr.state = int(str(a["st"]))
			_ed_decor(item, vb, pv, float(a["yaw"]), vr, 1.0, lamps)
			StanzaViva.aggiungi(self, item, pv, float(a["yaw"]), vb)
			reg_static.append([kk, pv, float(a["yaw"]), int(str(a["st"])), int(str(a["os"]))])
			continue
		if StanzaViva.rotto(gm, pv):
			continue
		var r := RandomNumberGenerator.new()
		r.state = int(str(a["st"]))
		var tb: W3DBuilder = pb
		if item.begins_with("w_") or item == "beam":
			tb = wb
		elif item in ["candles", "hlamp", "torch"]:
			tb = ob
		var os0 := tb.rn.state
		tb.rn.state = int(str(a["os"]))
		if item == "torch" and (a.get("par", {}) as Dictionary).has("en"):
			decor_light_par[Vector2i(roundi(pv.x * 100.0), roundi(pv.y * 100.0))] = [float(a["par"]["en"]), a["par"].get("col", Color(1.0, 0.56, 0.26))]
		_ed_decor(item, tb, pv, float(a["yaw"]), r, 1.0, lamps)
		tb.rn.state = os0
		reg_static.append([kk, pv, float(a["yaw"]), int(str(a["st"])), int(str(a["os"]))])


## pezzi sottili (celle della prigione): occupano una fila di celle lunga come il pezzo, lungo il suo asse X
const PEZZI_BLOCCA := {"cella_sbarre": 3, "muro_cella": 3}


func _arredi_blocca() -> void:
	for a: Dictionary in gm.area_arredi:
		var item := str(a["k"]).substr(4)
		if PEZZI_BLOCCA.has(item):
			var pp := Vector2(float(a["x"]), float(a["z"]))
			if ed_hide_keys.has(Vector2i(roundi(pp.x * 100.0), roundi(pp.y * 100.0))):
				continue
			var len_c := int(PEZZI_BLOCCA[item])
			var vert := absf(sin(float(a["yaw"]))) > 0.7
			var a0 := (pp.y if vert else pp.x) - len_c * 0.5
			var fila := floori(pp.x if vert else pp.y)
			for i in len_c:
				if item == "cella_sbarre" and i == 1:
					continue      # la porta e' aperta: la cella di mezzo si attraversa
				var cc := Vector2i(fila, floori(a0 + 0.01) + i) if vert else Vector2i(floori(a0 + 0.01) + i, fila)
				gm.block[cc] = true
				decor_cells.append(cc)
			continue
		if not DEC_HALF.has(item) and not InterniPezzi.TIPI.has(item):
			continue
		var pv := Vector2(float(a["x"]), float(a["z"]))
		if ed_hide_keys.has(Vector2i(roundi(pv.x * 100.0), roundi(pv.y * 100.0))):
			continue
		if StanzaViva.rotto(gm, pv):
			continue
		# lo stesso ingombro del codice (_wall_spot): misure lungo il muro, centrate sul punto
		var d := _dec_dims(item, "N" if absf(sin(float(a["yaw"]))) < 0.7 else "W")
		if InterniPezzi.TIPI.has(item):
			d = InterniPezzi.TIPI[item][1]
			if absf(sin(float(a["yaw"]))) > 0.7:
				d = Vector2i(d.y, d.x)
		var x0 := roundi(pv.x - d.x * 0.5)
		var y0 := roundi(pv.y - d.y * 0.5)
		for dy in d.y:
			for dx in d.x:
				gm.block[Vector2i(x0 + dx, y0 + dy)] = true
				decor_cells.append(Vector2i(x0 + dx, y0 + dy))


## gli arredi piazzati dall'editor bloccano il passaggio come quelli generati
func _ed_block_adds() -> void:
	for a in ed_adds:
		var kk := str(a["k"])
		if not kk.begins_with("dec:") or not DEC_HALF.has(kk.substr(4)):
			continue
		var h: Vector2 = DEC_HALF[kk.substr(4)] * float(a.get("sc", 1.0))
		if absf(sin(float(a["yaw"]))) > 0.7:
			h = Vector2(h.y, h.x)
		var px := float(a["x"])
		var pz := float(a["z"])
		for cy in range(floori(pz - h.y + 0.01), ceili(pz + h.y - 0.01)):
			for cx in range(floori(px - h.x + 0.01), ceili(px + h.x - 0.01)):
				gm.block[Vector2i(cx, cy)] = true
				decor_cells.append(Vector2i(cx, cy))


const DEC_SC := {"sarc": 1.5, "coffin": 1.5, "rack": 1.5, "altar": 1.5, "chest": 1.4, "barrels": 1.3, "brazier": 1.3, "statue": 1.35, "cage": 1.3}
var reg_static: Array = []      # arredi generati dell'interno: [tipo, posizione, rotazione, stato rng, 0]; l'editor li rende selezionabili


## costruisce un arredo dell'interno; i numeri casuali si consumano sempre nello stesso ordine
func _decor_make(item: String, b: W3DBuilder, p: Vector3, yaw: float, lamps: Array, r: RandomNumberGenerator, sc: float) -> void:
	var old_sz := b.sz
	dscale = sc
	b.sz = sc
	match item:
		"sarc":
			_m_sarcophagus(b, p, yaw, r.randf() < 0.35)
		"coffin":
			_m_coffin(b, p, yaw, r.randf() < 0.5)
		"altar":
			_m_altar(b, p, yaw, lamps)
		"statue":
			_m_statue(b, p, yaw + r.randf_range(-0.25, 0.25))
		"brazier":
			_m_brazier(b, p, lamps)
		"chest":
			_m_chest(b, p, r.randf_range(-0.08, 0.08) + yaw, r.randf() < 0.2)
		"barrels":
			_m_barrels(b, p, yaw + r.randf_range(-0.4, 0.4), r)
		"rack":
			_m_rack(b, p, yaw)
		"cage":
			_m_cage(b, p, lamps)
		_:
			OggettiScene.assicura(item)
			if OggettiScene.ha(item):      # pezzi del kit (scenes/oggetti): la stessa forma del mondo, dentro la stanza
				var cc: Array = []
				var ll: Array = []
				OggettiScene.metti(b, item, Transform3D(Basis(Vector3.UP, yaw), p), Vector2(p.x, p.z), r, cc, ll, false)
				for e in ll:
					var lp := Vector3(e.x, e.y, e.z)
					if InterniPezzi.LUCI.has(item):
						_luce_propria(lp, float(InterniPezzi.LUCI[item][0]), InterniPezzi.LUCI[item][1])
					else:
						lamps.append(lp)
	dscale = 1.0
	b.sz = old_sz


func _torch_make(ob: W3DBuilder, gp: Vector2) -> void:
	ob.box(Transform3D(Basis.IDENTITY, Vector3(gp.x, 1.2, gp.y)), Vector3(0.1, 0.9, 0.1), Color(0.18, 0.15, 0.13), 0.1, 8)
	ob.cyl(Transform3D(Basis.IDENTITY, Vector3(gp.x, 1.62, gp.y)), 0.13, 0.17, 0.2, 6, Color(0.2, 0.17, 0.15), 0.1)
	var piccola: bool = bool(gm.area_look.get("prigione", false))      # nelle celle la fiamma e' piccola: dall'alto non deve sembrare un braciere
	ob.shard(Vector3(gp.x, 1.7, gp.y), Vector3(gp.x, 2.2 if piccola else 2.45, gp.y), 0.08 if piccola else 0.17, 0.07 if piccola else 0.15, Color(1.0, 0.55, 0.18, 0.08), 0.35, 0.0, 0.1)
	ob.shard(Vector3(gp.x, 1.75, gp.y), Vector3(gp.x + 0.02, 2.05 if piccola else 2.2, gp.y), 0.04 if piccola else 0.09, 0.04 if piccola else 0.08, Color(1.0, 0.9, 0.55, 0.0), 0.4, 0.0, 0.1)


func _beam_make(wb: W3DBuilder, ob: W3DBuilder, p: Vector2, yaw: float, lantern: bool) -> void:
	var t := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, 0.0, p.y))
	wb.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 3.15, 0)), Vector3(1.9, 0.3, 0.3), Color(0.20, 0.13, 0.09), 0.14, 8)
	wb.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 3.05, 0)), Vector3(0.3, 0.12, 0.5), Color(0.15, 0.1, 0.07), 0.1, 8)
	if lantern:
		ob.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 2.65, 0)), Vector3(0.04, 0.8, 0.04), Color(0.2, 0.2, 0.22), 0.1, 8)
		ob.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 2.15, 0)), Vector3(0.26, 0.34, 0.26), Color(1.0, 0.72, 0.4, 0.22), 0.0, 8)


func _candles_make(ob: W3DBuilder, p: Vector2) -> void:
	var x := floori(p.x)
	var y := floori(p.y)
	for q in 3:
		var ox := p.x - x - 0.5 + 0.3 + _hash2(x, y, 60 + q) * 0.4
		var oz := p.y - y - 0.5 + 0.3 + _hash2(x, y, 70 + q) * 0.4
		ob.cyl(Transform3D(Basis.IDENTITY, Vector3(x + ox, 0.0, y + oz)), 0.05, 0.045, 0.16 + q * 0.04, 5, Color(0.8, 0.76, 0.65), 0.1)
		ob.shard(Vector3(x + ox, 0.2 + q * 0.04, y + oz), Vector3(x + ox, 0.34 + q * 0.04, y + oz), 0.04, 0.03, Color(1.0, 0.8, 0.4, 0.0), 0.4, 0.0, 0.0)


func _hlamp_make(ob: W3DBuilder, c: Vector2, lamps: Array) -> void:
	lamps.append(Vector3(c.x, 1.7, c.y))
	if InterniStile.attivo(gm.area_look):      # nelle case il lume pende dalla trave: ci si passa sotto
		ob.box(Transform3D(Basis.IDENTITY, Vector3(c.x, 2.9, c.y)), Vector3(0.03, 0.7, 0.03), IRON, 0.0, 8)
		for ly: float in [2.2, 2.55]:
			ob.box(Transform3D(Basis.IDENTITY, Vector3(c.x, ly, c.y)), Vector3(0.3, 0.05, 0.3), IRON, 0.05, 8)
		ob.box(Transform3D(Basis.IDENTITY, Vector3(c.x, 2.37, c.y)), Vector3(0.2, 0.28, 0.2), Color(1.0, 0.75, 0.4, 0.35), 0.0, 8)
		return
	ob.cyl(Transform3D(Basis.IDENTITY, Vector3(c.x, 0.0, c.y)), 0.18, 0.12, 0.5, 6, Color(0.2, 0.12, 0.07), 0.08)
	ob.box(Transform3D(Basis.IDENTITY, Vector3(c.x, 0.62, c.y)), Vector3(0.16, 0.2, 0.16), Color(1.0, 0.75, 0.4, 0.15), 0.0, 8)


func _wall_col() -> Color:
	var bio := clampi(int(gm.dun.get("bio", 0)) if gm.dun is Dictionary else 0, 0, 6)
	return gm.area_look.get("colore_muri_base", WALL_COL[bio] * (0.95 if fwd else 1.0)) as Color


## hook dell'editor: arredo dell'interno piazzato o spostato
func _ed_decor(item: String, o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, sc: float, lamps: Array) -> void:
	match item:
		"torch":
			_torch_make(o, p)
			lamps.append(Vector3(p.x, 1.9, p.y))
			return
		"beam":
			_beam_make(o, o, p, yaw, r.state % 2 == 1)
			return
		"candles":
			_candles_make(o, p)
			return
		"hlamp":
			_hlamp_make(o, p, lamps)
			return
		"w_pillar", "w_skulls", "w_niche", "w_banner", "w_chains", "w_web":
			var hv := float(r.state / 2) / 100.0
			if hv < 2.0 or hv > 4.0:
				hv = 3.0
			_wall_deco(item, o, o, Vector3(p.x, 0.0, p.y), yaw, hv, int(r.state % 2), _wall_col())
			return
	_decor_make(item, o, Vector3(p.x, 0.0, p.y), yaw, lamps, r, float(DEC_SC.get(item, 1.4)) * sc)


const DEC_FACE := {"N": 0.0, "S": PI, "W": PI * 0.5, "E": -PI * 0.5}      # rotazione che rivolge l'oggetto verso la stanza


## ingombro (in celle) di un arredo addossato a un muro: la lunghezza corre lungo il muro
func _dec_dims(item: String, side: String) -> Vector2i:
	var horiz := side == "N" or side == "S"
	var d := Vector2i(1, 1)
	match item:
		"sarc":
			d = Vector2i(3, 2)
		"coffin", "rack":
			d = Vector2i(3, 1)
		"altar":
			d = Vector2i(4, 3)
		"chest", "barrels":
			d = Vector2i(2, 1)
	return d if horiz else Vector2i(d.y, d.x)


## spazio libero per un arredo contro un muro: pavimento, niente altro sopra, e mai davanti a una porta o a un corridoio
func _dec_free(room: Rect2i, cx: int, cy: int, fw: int, fh: int, occ: Dictionary) -> bool:
	for dy in fh:
		for dx in fw:
			var c := Vector2i(cx + dx, cy + dy)
			if occ.has(c) or gm.block.has(c) or gm.reserved.has(c) or not gm.is_floor(c) or gm.has_carpet(c):
				return false
			for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = c + dv
				if gm.is_floor(n) and not room.has_point(n):
					return false      # apertura verso un altro locale
	if Vector2(cx + fw * 0.5, cy + fh * 0.5).distance_to(gm.player.position / 16.0) < 3.0:
		return false
	return true


## posto contro il muro `side`, a `frac` (0..1) della lunghezza; se occupato prova poco piu' in la
func _wall_spot(room: Rect2i, item: String, side: String, frac: float, occ: Dictionary) -> Dictionary:
	var d := _dec_dims(item, side)
	var horiz := side == "N" or side == "S"
	var span := (room.size.x - d.x) if horiz else (room.size.y - d.y)
	if span < 0:
		return {}
	var base := roundi(frac * span)
	for sh in [0, 1, -1, 2, -2, 3, -3]:
		var a := clampi(base + sh, 0, span)
		var cx := room.position.x + a if horiz else (room.position.x if side == "W" else room.end.x - d.x)
		var cy := (room.position.y if side == "N" else room.end.y - d.y) if horiz else room.position.y + a
		if _dec_free(room, cx, cy, d.x, d.y, occ):
			for dy in d.y:
				for dx in d.x:
					occ[Vector2i(cx + dx, cy + dy)] = true
					gm.block[Vector2i(cx + dx, cy + dy)] = true
					decor_cells.append(Vector2i(cx + dx, cy + dy))
			return {"x": cx, "y": cy, "w": d.x, "h": d.y}
	return {}


## piano di una stanza: [arredo, muro, posizione lungo il muro]; coppie e file simmetriche
func _decor_plan(theme: int, room: Rect2i) -> Array:
	var tall := room.size.y >= 9
	var wide := room.size.x >= 9
	match theme:
		0:   # cripta: sarcofagi in fila lungo i lati, statua in fondo fra due bracieri
			var p0: Array = [["statue", "N", 0.5], ["brazier", "N", 0.12], ["brazier", "N", 0.88], ["sarc", "W", 0.2 if tall else 0.5], ["sarc", "E", 0.2 if tall else 0.5]]
			if tall:
				p0.append(["sarc", "W", 0.8])
				p0.append(["sarc", "E", 0.8])
			return p0
		1:   # tesoro: scrigni in fila contro il muro, bracieri ai lati
			return [["chest", "N", 0.3], ["chest", "N", 0.5], ["chest", "N", 0.7], ["brazier", "N", 0.0], ["brazier", "N", 1.0]]
		2:   # prigione: cavalletti lungo i lati, barili in un angolo
			var p2: Array = [["rack", "W", 0.25], ["rack", "E", 0.25], ["barrels", "S", 1.0]]
			if tall:
				p2.append(["rack", "W", 0.8])
				p2.append(["rack", "E", 0.8])
			return p2
		3:   # santuario: altare in fondo, due bracieri ai lati, due statue davanti
			var p3: Array = [["altar", "N", 0.5], ["brazier", "N", 0.0], ["brazier", "N", 1.0]]
			if wide:
				p3.append(["statue", "S", 0.1])
				p3.append(["statue", "S", 0.9])
			return p3
		_:   # magazzino: barili e casse raggruppati negli angoli
			return [["barrels", "N", 0.0], ["barrels", "S", 1.0], ["chest", "E", 0.5], ["barrels", "N", 1.0]]


## un punto a pochi passi da un muro: il disordine (ossa, paglia, macchie) sta lungo i muri, non in mezzo alla stanza
func _edge_point(room: Rect2i, r: RandomNumberGenerator, depth: float) -> Vector3:
	var side := r.randi() % 4
	var t := r.randf()
	match side:
		0:
			return Vector3(room.position.x + 0.8 + t * (room.size.x - 1.6), 0, room.position.y + depth)
		1:
			return Vector3(room.position.x + 0.8 + t * (room.size.x - 1.6), 0, room.end.y - depth)
		2:
			return Vector3(room.position.x + depth, 0, room.position.y + 0.8 + t * (room.size.y - 1.6))
	return Vector3(room.end.x - depth, 0, room.position.y + 0.8 + t * (room.size.y - 1.6))


func _build_decor(b: W3DBuilder, lamps: Array) -> void:
	var occ: Dictionary = {}
	for room in gm.rooms:
		var r := RandomNumberGenerator.new()
		r.seed = hash(Vector3i(room.position.x, room.position.y, int(gm.world_seed)))
		var theme := _theme_of(room)
		for entry in _decor_plan(theme, room):
			var item := str(entry[0])
			var side := str(entry[1])
			var sc := float(DEC_SC.get(item, 1.4))
			var spot := _wall_spot(room, item, side, float(entry[2]), occ)
			if spot.is_empty():
				continue
			var fw: int = spot["w"]
			var fh: int = spot["h"]
			var cx: float = float(spot["x"]) + fw * 0.5
			var cz: float = float(spot["y"]) + fh * 0.5
			var base_yaw: float = DEC_FACE[side] if item != "brazier" else 0.0
			var pv := Vector2(cx, cz)
			var st := r.state
			if _dec_nascosto(Vector2i(roundi(cx * 100.0), roundi(cz * 100.0))) or _ed_erased(Vector2i(int(spot["x"]), int(spot["y"])), fw, fh):
				# nascosto o spostato dall'editor: si genera in un contenitore di scarto (i numeri casuali avanzano uguale) e si libera lo spazio
				var tmp := W3DBuilder.new()
				_decor_make(item, tmp, Vector3(cx, 0, cz), base_yaw, [], r, sc)
				for dy3 in fh:
					for dx3 in fw:
						gm.block.erase(Vector2i(int(spot["x"]) + dx3, int(spot["y"]) + dy3))
			else:
				reg_static.append(["dec:" + item, pv, base_yaw, st, 0])
				_decor_make(item, b, Vector3(cx, 0, cz), base_yaw, lamps, r, sc)
		# gabbie appese in fila lungo il muro nord
		if theme == 2:
			for q in 2:
				var cx2: float = room.position.x + room.size.x * (0.3 + 0.4 * q)
				var cz2: float = room.position.y + 1.6
				if _dec_nascosto(Vector2i(roundi(cx2 * 100.0), roundi(cz2 * 100.0))):
					continue
				reg_static.append(["dec:cage", Vector2(cx2, cz2), 0.0, r.state, 0])
				_decor_make("cage", b, Vector3(cx2, 0, cz2), 0.0, lamps, r, 1.3)
		dscale = 1.0
		b.sz = 1.3
		if theme == 2:
			for q in 4:
				var bp := _edge_point(room, r, 1.5)
				var rs := r.randf_range(0.5, 0.9)
				b.quad(Vector3(bp.x - rs, 0.026, bp.z - rs * 0.7), Vector3(bp.x + rs, 0.026, bp.z - rs * 0.5), Vector3(bp.x + rs * 0.8, 0.026, bp.z + rs), Vector3(bp.x - rs, 0.026, bp.z + rs * 0.6), Color(0.28, 0.03, 0.04))
		elif theme == 1:
			for q in 14:
				var cp := _edge_point(room, r, 1.7)
				b.box(Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(cp.x, 0.04, cp.z)), Vector3(0.14, 0.03, 0.14), Color(1.0, 0.78, 0.25, 0.3), 0.0, 8)
		elif theme == 4:
			for q in 6:
				var sp2 := _edge_point(room, r, 1.2)
				b.box(Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(sp2.x, 0.03, sp2.z)), Vector3(0.9, 0.04, 0.12), Color(0.42, 0.34, 0.15), 0.18, 8)
		for q in r.randi_range(0, 2):
			var sp := _edge_point(room, r, 0.9)
			for k in 5:
				b.rock(sp + Vector3(r.randf_range(-0.3, 0.3), 0.12 + k * 0.03, r.randf_range(-0.3, 0.3)), Vector3(0.24, 0.2, 0.24), BONE * r.randf_range(0.8, 1.05), 0.1, 0.25, r.randf() * TAU)
	b.sz = 1.0
	dscale = 1.0


## dettagli sulle facce dei muri rivolte verso le stanze: blocchi di pietra, zoccolo, cornice, nicchie, stendardi, catene
func _wall_faces(wb: W3DBuilder, ob: W3DBuilder, x: int, y: int, h: float, wc: Color, c: Vector2i) -> void:
	var sides := [[Vector2i(1, 0), 0.0], [Vector2i(-1, 0), PI], [Vector2i(0, 1), -PI * 0.5], [Vector2i(0, -1), PI * 0.5]]
	var k := 0
	for sd in sides:
		var d: Vector2i = sd[0]
		k += 1
		if not gm.is_floor(c + d):
			continue
		var yaw: float = sd[1]
		var nrm := Vector3(d.x, 0, d.y)
		var tan := Vector3(-d.y, 0, d.x)
		var base := Vector3(x + 0.5, 0, y + 0.5) + nrm * 0.5
		var hh := _hash2(x, y, 100 + k)
		# zoccolo e cornice
		wb.box(Transform3D(Basis(Vector3.UP, yaw), base + nrm * 0.07 + Vector3(0, 0.22, 0)), Vector3(0.16, 0.44, 1.06), _k(wc, 0.72), 0.12, 8)
		wb.box(Transform3D(Basis(Vector3.UP, yaw), base + nrm * 0.05 + Vector3(0, h - 0.18, 0)), Vector3(0.12, 0.26, 1.04), _k(wc, 0.8), 0.12, 8)
		# blocchi di pietra in due file, sfalsati e di tonalita' diversa
		for row in 2:
			var yy := 0.72 + row * 0.8
			for q in 3:
				var off := (q - 1.0 + (0.18 if row == 1 else -0.18)) * 0.33
				var bh := _hash2(x * 3 + q, y * 5 + row, 200 + k)
				wb.rock(base + nrm * (0.05 + bh * 0.04) + tan * off + Vector3(0, yy, 0), Vector3(0.3 + bh * 0.1, 0.5, 0.2 + bh * 0.06), _k(wc, (0.85 + bh * 0.5)), 0.2, 0.28, yaw + bh)
		var dk := ""
		if hh > 0.3 and hh < 0.44:
			dk = "w_pillar"
		elif hh > 0.44 and hh < 0.5:
			dk = "w_skulls"
		elif hh < 0.05:
			dk = "w_niche"
		elif hh < 0.1:
			dk = "w_banner"
		elif hh < 0.16:
			dk = "w_chains"
		elif hh < 0.22:
			dk = "w_web"
		if dk != "":
			var bx := roundi(base.x * 100.0)
			var bz := roundi(base.z * 100.0)
			var extra := 1 if _hash2(x, y, 7) > 0.5 else 0
			if _dec_nascosto(Vector2i(bx, bz)):
				pass
			else:
				reg_static.append(["dec:" + dk, Vector2(base.x, base.z), yaw, int(h * 100.0) * 2 + extra, 0])
				_wall_deco(dk, wb, ob, base, yaw, h, extra, wc)


## decorazioni appese ai muri (registrate: l'editor le sposta); base = centro della faccia del muro, yaw = direzione verso la stanza
func _wall_deco(kind: String, wb: W3DBuilder, ob: W3DBuilder, base: Vector3, yaw: float, h: float, extra: int, wc: Color) -> void:
	var nrm := Vector3(cos(yaw), 0, -sin(yaw))
	var tan := Vector3(-nrm.z, 0, nrm.x)
	match kind:
		"w_pillar":
			# pilastro addossato: base, fusto a sei lati, capitello (sporge solo 0.3: dentro la fascia dove il giocatore non arriva)
			var pb := base + nrm * 0.15
			wb.box(Transform3D(Basis(Vector3.UP, yaw), pb + Vector3(0, 0.15, 0)), Vector3(0.34, 0.3, 0.5), _k(wc, 0.8), 0.12, 8)
			wb.cyl(Transform3D(Basis.IDENTITY, pb + Vector3(0, 0.3, 0)), 0.2, 0.17, h - 0.8, 6, _k(wc, 1.2), 0.14)
			wb.box(Transform3D(Basis(Vector3.UP, yaw), pb + Vector3(0, h - 0.4, 0)), Vector3(0.36, 0.3, 0.5), _k(wc, 0.85), 0.12, 8)
		"w_skulls":
			for q in 5:
				ob.rock(base + nrm * 0.1 + tan * (q - 2) * 0.18 + Vector3(0, 0.95, 0), Vector3(0.17, 0.17, 0.17), Color(0.8, 0.76, 0.66), 0.08, 0.2, 17.0 + q)
				ob.box(Transform3D(Basis(Vector3.UP, yaw), base + nrm * 0.1 + tan * (q - 2) * 0.18 + Vector3(0, 0.85, 0)), Vector3(0.1, 0.06, 0.1), Color(0.05, 0.04, 0.05), 0.0, 8)
		"w_niche":
			wb.box(Transform3D(Basis(Vector3.UP, yaw), base + nrm * 0.02 + Vector3(0, 1.4, 0)), Vector3(0.1, 0.8, 0.55), Color(0.02, 0.015, 0.02), 0.0, 8)
			ob.rock(base + nrm * 0.12 + Vector3(0, 1.2, 0), Vector3(0.3, 0.3, 0.3), Color(0.8, 0.76, 0.65), 0.08, 0.2, 3.0)
			ob.box(Transform3D(Basis(Vector3.UP, yaw), base + nrm * 0.12 + tan * 0.18 + Vector3(0, 1.1, 0)), Vector3(0.07, 0.12, 0.07), Color(1.0, 0.85, 0.5, 0.15), 0.0, 8)
		"w_banner":
			var cc := Color(0.45, 0.08, 0.1) if extra == 1 else Color(0.12, 0.17, 0.4)
			ob.box(Transform3D(Basis(Vector3.UP, yaw), base + nrm * 0.06 + Vector3(0, h - 0.5, 0)), Vector3(0.05, 0.08, 0.9), Color(0.2, 0.15, 0.1), 0.1, 8)
			var t0 := base + nrm * 0.08 + tan * -0.34 + Vector3(0, h - 0.55, 0)
			var t1 := base + nrm * 0.08 + tan * 0.34 + Vector3(0, h - 0.55, 0)
			ob.quad(t0, t1, t1 + Vector3(0, -1.5, 0), t0 + Vector3(0, -1.5, 0), cc)
			ob.tri(t0 + Vector3(0, -1.5, 0), t1 + Vector3(0, -1.5, 0), (t0 + t1) * 0.5 + Vector3(0, -1.95, 0), _k(cc, 0.8))
		"w_chains":
			for q in 3:
				ob.box(Transform3D(Basis(Vector3.UP, yaw), base + nrm * 0.07 + tan * (q - 1) * 0.28 + Vector3(0, h - 0.9, 0)), Vector3(0.05, 1.5 - q * 0.3, 0.05), Color(0.2, 0.2, 0.22), 0.1, 8)
				ob.box(Transform3D(Basis(Vector3.UP, yaw), base + nrm * 0.08 + tan * (q - 1) * 0.28 + Vector3(0, h - 1.7 + q * 0.3, 0)), Vector3(0.14, 0.14, 0.14), Color(0.28, 0.28, 0.3), 0.1, 8)
		"w_web":
			var a0 := base + nrm * 0.04 + tan * -0.5 + Vector3(0, h - 0.1, 0)
			var a1 := base + nrm * 0.04 + tan * 0.0 + Vector3(0, h - 0.1, 0)
			ob.tri(a0, a1, a0 + Vector3(0, -1.0, 0) + nrm * 0.02, Color(0.7, 0.7, 0.75, 0.9))


# ------------------------------------------------------------------ luci vere (Forward+): torce con ombre portate
var pool: Array = []
var pool_pos: Array = []
var pool_en: Array = []
var luci_giu := 0.0             # quanto piu' basse stanno le fiamme (grafica nuova, scripts/materia.gd)
var sost_luci: Array = []      # [nodo, energia, colore] delle lampade sostituite (look_sostituti)
const POOL_N := 10
var magia: LuciMagiche          # le luci degli incantesimi (scripts/luci_magiche.gd)
const SHADOWED := 3


func _make_pool() -> void:
	for i in POOL_N:
		var ol := OmniLight3D.new()
		ol.light_color = Color(0.96, 0.77, 0.62)
		ol.omni_range = 12.0
		ol.omni_attenuation = 1.35
		ol.shadow_enabled = i < SHADOWED
		ol.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		ol.shadow_bias = 0.06
		ol.shadow_blur = 1.6
		ol.light_energy = 0.0
		ol.visible = false
		vp.add_child(ol)
		pool.append(ol)
		pool_pos.append(Vector3.ZERO)
		pool_en.append(0.0)
		ombra_q.append(1.0)
	hero_light = OmniLight3D.new()
	hero_light.light_color = Color(0.95, 0.85, 0.74)
	hero_light.omni_range = 9.0
	hero_light.omni_attenuation = 1.5
	hero_light.light_energy = 0.7
	hero_light.shadow_enabled = false
	vp.add_child(hero_light)
	magia = LuciMagiche.new(self)


func _real_lights(dt: float) -> void:
	var cand: Array = []
	for f in gm.flick:
		var l = f[0]
		if not is_instance_valid(l):
			continue
		if CasaNuova.accesa and (l as CanvasItem).visible and (l as Node).get_parent().has_meta("torcia") and not str(gm.area).begins_with("int|house"):
			var tm: Vector2i = (l as Node).get_parent().get_meta("torcia")      # grafica nuova: le fiamme a muro fanno luce davvero
			var tp := Vector2(tm.x + 0.5, tm.y + 1.7)
			if not ed_hide_keys.has(Vector2i(roundi((l as Node2D).global_position.x / 16.0 * 100.0), roundi((l as Node2D).global_position.y / 16.0 * 100.0))):
				cand.append([tp.distance_squared_to(pos) * 1.3, Vector3(tp.x, 1.9, tp.y), float(gm.area_look.get("energia_torce", 1.6)) * 0.75, gm.area_look.get("colore_torce", Color(1.0, 0.68, 0.36)) as Color])
			continue
		if not (l as CanvasItem).is_visible_in_tree():
			continue
		var gp: Vector2 = (l as Node2D).global_position / 16.0
		if not world_on and ed_hide_keys.has(Vector2i(roundi(gp.x * 100.0), roundi(gp.y * 100.0))):
			continue
		cand.append([gp.distance_squared_to(pos), Vector3(gp.x, 1.9, gp.y), minf(float(gm.area_look.get("tetto_luci_2d", 4.2)), float(f[1]) * 3.4 * float(gm.area_look.get("molt_luci_2d", 1.0))) * (0.55 if world_on else 1.0), gm.area_look.get("colore_torce_2d", Color(0.96, 0.76, 0.62)) as Color])
	for dl in decor_lights:
		var dv: Vector3 = dl
		var dpar: Array = decor_light_par.get(Vector2i(roundi(dv.x * 100.0), roundi(dv.z * 100.0)), [])
		var d_en := float(gm.area_look.get("energia_torce", 3.0))
		var d_col: Color = gm.area_look.get("colore_torce", Color(0.96, 0.72, 0.56)) as Color
		if dpar.size() == 2:
			d_en = float(dpar[0])
			d_col = dpar[1]
		cand.append([Vector2(dv.x, dv.z).distance_squared_to(pos), dv, d_en, d_col])
	for sl: Array in sost_luci:      # lampade e bracieri che hanno preso la forma del luogo: fanno la sua luce
		if is_instance_valid(sl[0]) and (sl[0] as Node2D).is_inside_tree():
			var sp: Vector2 = (sl[0] as Node2D).global_position / 16.0
			cand.append([sp.distance_squared_to(pos), Vector3(sp.x, 1.3, sp.y), sl[1], sl[2]])
	for rl in room_lamps:
		var rp: Vector2 = rl[0]
		cand.append([rp.distance_squared_to(pos) * 1.6, Vector3(rp.x, 3.6, rp.y), float(gm.area_look.get("energia_stanze", 0.55)), rl[1]])
	cand.sort_custom(func(a, b): return a[0] < b[0])
	var ease := 1.0 - exp(-dt * 6.0)
	for i in POOL_N:
		var ol: OmniLight3D = pool[i]
		var want_pos := Vector3.ZERO
		var te := 0.0
		if i < cand.size():
			want_pos = cand[i][1]
			te = cand[i][2]
			ol.light_color = cand[i][3]
		var cur: Vector3 = pool_pos[i]
		var ce: float = pool_en[i]
		if te > 0.0 and cur.distance_to(want_pos) > 1.2:
			ce = lerpf(ce, 0.0, 1.0 - exp(-dt * 12.0))
			if ce < 0.05:
				cur = want_pos
		else:
			cur = cur.lerp(want_pos, ease)
			ce = lerpf(ce, te, ease)
		pool_pos[i] = cur
		pool_en[i] = ce
		ol.position = cur - Vector3(0, luci_giu, 0)      # una volta sola per fotogramma: spostarla dopo fa ridisegnare le ombre ogni volta
		var fl := 1.0 + sin(lamp_t * 11.0 + cur.x * 3.1) * 0.07 + sin(lamp_t * 23.0 + cur.z) * 0.04
		ol.light_energy = ce * fl
		ol.visible = ce > 0.02
		if ol.shadow_enabled != (i < SHADOWED) or ol.shadow_opacity < 0.6:      # all'aperto le ombre girano fra i fuochi: qui tornano alle prime
			ol.shadow_enabled = i < SHADOWED
			ol.shadow_opacity = 1.0
	hero_light.position = Vector3(pos.x, 3.0 + elev_y, pos.y)
	# nella Forge la luce dell'eroe e' spostata in alto di lato e proietta ombre: Kilgore e i blocchi hanno la loro ombra sul pavimento
	var forgia_om := str(gm.area) == "forge"
	if forgia_om:
		hero_light.position += Vector3(-1.5, 1.5, 1.7)
		hero_light.shadow_bias = 0.08
		hero_light.shadow_normal_bias = 1.0
		hero_light.omni_range = 7.0
	var celle_om := str(gm.area) == Voce.AREA      # la cella dell'inizio: le sbarre fanno ombra
	if celle_om:
		hero_light.position.y += 0.7
	hero_light.shadow_enabled = (forgia_om or celle_om) and not OS.get_cmdline_user_args().has("--noshadow")
	# nel mondo aperto: luce piu' fredda e desaturata, lampade piu' piccole (niente dominante arancione)
	hero_light.light_color = _L("colore_eroe", Color(0.78, 0.84, 1.0) if world_on else Color(0.95, 0.85, 0.74)) as Color
	var kamb := 1.0 if world_on else cupo_ambiente_k()      # fuori dal mondo aperto (dungeon, prigione) il meteo non lo fa
	hero_light.light_energy = float(_L("luce_eroe", 0.55 if world_on else 0.7)) * (1.0 if world_on else cupo_eroe_k())
	env.ambient_light_energy = float(_L("luce_ambiente", 0.30 if world_on else 0.16)) * kamb
	env.ambient_light_color = _L("colore_ambiente", Color(0.40, 0.44, 0.58) if world_on else Color(0.36, 0.38, 0.52)) as Color


# ------------------------------------------------------------------ bolla spazio-temporale (Cronotone) in 3D
var bub_nodes: Dictionary = {}
var bub_meshes: Dictionary = {}


func _bub_mesh(key: String) -> ArrayMesh:
	if bub_meshes.has(key):
		return bub_meshes[key]
	var b := W3DBuilder.new()
	b.rn.seed = 77
	match key:
		"disc":
			b.cyl(Transform3D(Basis.IDENTITY, Vector3.ZERO), 1.0, 1.0, 0.02, 24, Color(0.02, 0.015, 0.05), 0.0)
		"ring":
			for i in 36:
				var a0 := TAU * i / 36.0
				var a1 := TAU * (i + 1) / 36.0
				var p0 := Vector3(cos(a0), 0, sin(a0))
				var p1 := Vector3(cos(a1), 0, sin(a1))
				b.quad(p0 * 0.96, p1 * 0.96, p1 * 1.04, p0 * 1.04, Color(1, 1, 1, 0.0))
		"arc":
			for i in 14:
				var a0 := i * 0.3
				var a1 := a0 + 0.3
				var p0 := Vector3(cos(a0), 0, sin(a0))
				var p1 := Vector3(cos(a1), 0, sin(a1))
				b.quad(p0 * 0.95, p1 * 0.95, p1 * 1.03, p0 * 1.03, Color(1, 1, 1, 0.0))
		"arms":
			for arm in 3:
				for i in 13:
					var u0 := i / 13.0
					var u1 := (i + 1) / 13.0
					var a0 := arm * TAU / 3.0 + u0 * 3.2
					var a1 := arm * TAU / 3.0 + u1 * 3.2
					var r0 := 0.18 + 0.78 * u0
					var r1 := 0.18 + 0.78 * u1
					var p0 := Vector3(cos(a0), 0, sin(a0)) * r0
					var p1 := Vector3(cos(a1), 0, sin(a1)) * r1
					b.quad(p0, p1, p1 + Vector3(0.03, 0.0, 0.03), p0 + Vector3(0.03, 0.0, 0.03), Color(1, 1, 1, 0.05))
		"hand":
			b.box(Transform3D(Basis.IDENTITY, Vector3(0.45, 0.0, 0)), Vector3(0.9, 0.02, 0.05), Color(1, 1, 1, 0.0), 0.0, 0)
		"tick":
			b.box(Transform3D(Basis.IDENTITY, Vector3.ZERO), Vector3(0.1, 0.03, 0.04), Color(1, 1, 1, 0.0), 0.0, 0)
		"spark":
			b.blob(Vector3.ZERO, Vector3(0.07, 0.07, 0.07), Color(1, 1, 1, 0.0), 5, 3, 0.0, 0.0)
	var m: ArrayMesh = b.mesh()
	bub_meshes[key] = m
	return m


var bub_mats := {}
var drop_fill_mesh: CylinderMesh = null
var drop_ring_mesh: TorusMesh = null


func _bub_mi(parent: Node3D, key: String, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _bub_mesh(key)
	# i materiali sono condivisi: crearne 26 per ogni oggetto che cade dava un micro-blocco a ogni ondata della Radura
	var mkey := key + col.to_html()
	var mt: StandardMaterial3D = bub_mats.get(mkey)
	if mt == null:
		mt = StandardMaterial3D.new()
		mt.albedo_color = col if key != "disc" else Color(0.03, 0.02, 0.08)
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bub_mats[mkey] = mt
	mi.material_override = mt
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _make_bubble_rig(parent: Node3D, col: Color) -> Dictionary:
	var d := {}
	d["disc"] = _bub_mi(parent, "disc", col)
	d["ring"] = _bub_mi(parent, "ring", col)
	d["ring2"] = _bub_mi(parent, "arc", Color(1, 1, 1))
	d["ring3"] = _bub_mi(parent, "arc", col)
	d["arms"] = _bub_mi(parent, "arms", col)
	d["hand"] = _bub_mi(parent, "hand", Color(1, 1, 1))
	d["hand2"] = _bub_mi(parent, "hand", col)
	var ticks: Array = []
	for i in 12:
		ticks.append(_bub_mi(parent, "tick", Color(1, 1, 1)))
	d["ticks"] = ticks
	var sparks: Array = []
	for i in 6:
		sparks.append(_bub_mi(parent, "spark", Color(1, 1, 1)))
	d["sparks"] = sparks
	return d


func _animate_bubble_rig(d: Dictionary, r: float, t: float, fw: float) -> void:
	(d["disc"] as Node3D).scale = Vector3(r, 1, r)
	(d["ring"] as Node3D).scale = Vector3(r, 1, r)
	(d["ring"] as Node3D).position.y = 0.04
	(d["arms"] as Node3D).scale = Vector3(r, 1, r)
	(d["arms"] as Node3D).rotation.y = fw * t * 3.2
	(d["arms"] as Node3D).position.y = 0.05
	(d["ring2"] as Node3D).scale = Vector3(r * 0.82, 1, r * 0.82)
	(d["ring2"] as Node3D).rotation.y = fw * t * 2.0
	(d["ring2"] as Node3D).position.y = 0.06
	(d["ring3"] as Node3D).scale = Vector3(r * 1.18, 1, r * 1.18)
	(d["ring3"] as Node3D).rotation.y = -fw * t * 1.5
	(d["ring3"] as Node3D).position.y = 0.06
	var hand := fw * t * 4.0
	(d["hand"] as Node3D).scale = Vector3(r, 1, r)
	(d["hand"] as Node3D).rotation.y = -hand
	(d["hand"] as Node3D).position.y = 0.07
	(d["hand2"] as Node3D).scale = Vector3(r * 0.65, 1, r * 0.65)
	(d["hand2"] as Node3D).rotation.y = -hand * 0.25
	(d["hand2"] as Node3D).position.y = 0.07
	var tks: Array = d["ticks"]
	for i in tks.size():
		var a := i * TAU / 12.0
		var tk: Node3D = tks[i]
		tk.position = Vector3(cos(a), 0.06, sin(a)) * r * 1.08
		tk.rotation.y = -a
		tk.scale = Vector3(1.0 if i % 3 == 0 else 0.6, 1, 1)
	var sps: Array = d["sparks"]
	for i in sps.size():
		var a2 := fw * t * 2.4 + i * TAU / 6.0
		var rr := r * (1.15 + 0.2 * sin(t * 3.0 + i))
		(sps[i] as Node3D).position = Vector3(cos(a2) * rr, 0.3 + 0.25 * sin(t * 4.0 + i), sin(a2) * rr)


func _sync_bubble(n: ChronoBubble) -> void:
	var id: int = n.get_instance_id()
	if not bub_nodes.has(id):
		var root := Node3D.new()
		vp.add_child(root)
		var col: Color = n.col
		var nd := _make_bubble_rig(root, col)
		nd["root"] = root
		nd["seen"] = 0.0
		nd["src"] = weakref(n)
		var item := Node3D.new()
		var imi := MeshInstance3D.new()
		var iid := str(n.res["id"])
		imi.mesh = W3DChrono.mesh(iid) if W3DChrono.has(iid) else W3DChrono.mesh("generic")
		imi.material_override = mat_prop
		item.add_child(imi)
		root.add_child(item)
		nd["item"] = item
		bub_nodes[id] = nd
	var d: Dictionary = bub_nodes[id]
	d["seen"] = lamp_t
	var root3: Node3D = d["root"]
	root3.position = Vector3(n.position.x / 16.0, 0.12, n.position.y / 16.0)
	var item3: Node3D = d["item"]
	if n.impacting:
		var impact_k := clampf(n.impact_t / ChronoBubble.IMPACT_DURATION, 0.0, 1.0)
		var impact_r := Chrono.THROW_RADIUS / 16.0 * (0.25 + 0.75 * impact_k) * (1.0 - 0.12 * impact_k)
		root3.visible = impact_r > 0.03
		_animate_bubble_rig(d, impact_r, n.impact_t, n.fwd)
		item3.visible = false
		return
	var t: float = n.t
	var grow := 1.0 - pow(1.0 - clampf(t / ChronoBubble.T_OPEN, 0.0, 1.0), 3.0)
	var tf := t - ChronoBubble.T_OPEN - ChronoBubble.T_HOLD
	var kfly := clampf(tf / ChronoBubble.T_FLY, 0.0, 1.0)
	var r := n.radius / 16.0 * grow * (1.0 - 0.85 * kfly * kfly) * 1.15
	var fw: float = n.fwd
	root3.visible = r > 0.03
	_animate_bubble_rig(d, r, t, fw)
	item3.visible = n.thrown or t > ChronoBubble.T_OPEN * 0.6
	var k := float(n.spr.get_meta("k")) * 16.0 / 22.0 * 1.15
	var appear := clampf((t - ChronoBubble.T_OPEN * 0.6) / 0.4, 0.0, 1.0)
	if n.thrown:
		var flight := clampf(n.throw_t / n.throw_duration, 0.0, 1.0)
		var rel: Vector2 = n.throw_world_position - n.position
		item3.position = Vector3(rel.x / 16.0, 0.6 + 0.4 * sin(flight * PI), rel.y / 16.0)
		item3.scale = Vector3.ONE * k * (1.0 - 0.25 * flight)
	elif tf <= 0.0:
		item3.position = Vector3(0, 0.6 + sin(t * 5.0) * 0.08, 0)
		item3.scale = Vector3.ONE * k * appear
	else:
		var tgt := Vector3((gm.player.position.x - n.position.x) / 16.0, 0.9, (gm.player.position.y - n.position.y) / 16.0)
		item3.position = Vector3(0, 0.6, 0).lerp(tgt, kfly * kfly)
		item3.scale = Vector3.ONE * k * (1.0 - 0.5 * kfly)
	item3.rotation.y = t * 1.6 * fw


func _bubbles_cleanup() -> void:
	for id in bub_nodes.keys():
		var d: Dictionary = bub_nodes[id]
		var sr = (d["src"] as WeakRef).get_ref()
		if sr == null or not is_instance_valid(sr) or float(d["seen"]) < lamp_t - 0.2:
			(d["root"] as Node3D).queue_free()
			bub_nodes.erase(id)


# ------------------------------------------------------------------ effetti 3D: scintille, impatti, lampi di colpo, contorni
var out_mats: Dictionary = {}
var flash_mat: ShaderMaterial
var bursts_live := 0
var burst_meshes: Dictionary = {}      # un cubetto per colore, riusato: crearne uno a ogni scoppio costava millisecondi


func _outline_mat(key: String) -> ShaderMaterial:
	if out_mats.has(key):
		return out_mats[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/w3d_outline.gdshader")
	var col := Color(0.42, 0.05, 0.04)
	if key == "hero":
		col = Color(0.5, 0.33, 0.07)
	elif key == "ally":
		col = Color(0.08, 0.38, 0.2)
	elif key == "npc":
		col = Color(0.38, 0.34, 0.18)
	m.set_shader_parameter("color", col)
	extra_mats.append(m)
	out_mats[key] = m
	return m


func _add_outline(node: Node3D, key: String) -> void:
	if OS.get_cmdline_user_args().has("--nooutline"):
		return
	for c in node.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.mesh == disc_mesh:
			continue
		var ol := MeshInstance3D.new()
		ol.mesh = mi.mesh
		ol.material_override = _outline_mat(key)
		ol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(ol)


func _flash(node: Node3D, on: bool) -> void:
	if flash_mat == null:
		flash_mat = ShaderMaterial.new()
		flash_mat.shader = load("res://shaders/colpito.gdshader")
	for c in node.find_children("*", "GeometryInstance3D", true, false):
		var mi := c as GeometryInstance3D
		if mi.material_override is ShaderMaterial and (mi.material_override as ShaderMaterial).shader.resource_path.ends_with("w3d_outline.gdshader"):
			continue
		mi.material_overlay = flash_mat if on else (node.get_meta("velo") if node.has_meta("velo") else null)


func burst3d(p2: Vector2, col: Color, n: int, speed: float, life: float) -> void:
	if not active or bursts_live > 16 or OS.get_cmdline_user_args().has("--noburst"):
		return
	var pr := CPUParticles3D.new()
	pr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pr.one_shot = true
	pr.explosiveness = 1.0
	pr.amount = clampi(n, 4, 28)
	pr.lifetime = clampf(life * 1.2, 0.25, 0.9)
	pr.direction = Vector3.UP
	pr.spread = 180.0
	pr.gravity = Vector3(0, -5.0, 0)
	pr.initial_velocity_min = speed / 16.0 * 0.5
	pr.initial_velocity_max = speed / 16.0 * 1.4
	pr.scale_amount_min = 0.6
	pr.scale_amount_max = 1.4
	if not burst_meshes.has(col):
		var bm := SphereMesh.new()      # una scheggia a otto facce, non un cubetto: da vicino non fa un quadrato
		bm.radial_segments = 4
		bm.rings = 1
		bm.radius = 0.055
		bm.height = 0.17
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = col.lightened(0.25 if col.get_luminance() > 0.17 else 0.0)      # il sangue resta scuro
		bm.material = m
		burst_meshes[col] = bm
	pr.mesh = burst_meshes[col]
	pr.position = Vector3(p2.x / 16.0, 0.9 + elev_at(p2.x / 16.0, p2.y / 16.0), p2.y / 16.0)
	vp.add_child(pr)
	pr.emitting = true
	bursts_live += 1
	var tm := get_tree().create_timer(pr.lifetime + 0.2)
	tm.timeout.connect(func():
		bursts_live -= 1
		if is_instance_valid(pr):
			pr.queue_free())


# ------------------------------------------------------------------ morte: i cubetti si scompongono
var booms: Array = []
var cell_cache: Dictionary = {}


func _explode(spr: Sprite2D, base: Vector3, scl: float, tdn := "") -> void:
	if tdn != "":
		_explode_td(tdn, base, scl)
		return
	var tex := spr.texture
	var key := tex.get_rid().get_id()
	var cells: Dictionary
	if cell_cache.has(key):
		cells = cell_cache[key]
	else:
		var img: Image = tex.get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		var tb := W3DBuilder.new()
		cells = tb.topcells(img)
		cell_cache[key] = cells
	if cells.is_empty() or booms.size() > 6:
		return
	var vox := 1.0 / 16.0 * 1.1 * scl
	var keys := cells.keys()
	var step := 1 if keys.size() <= 230 else 2
	var items: Array = []
	for i in range(0, keys.size(), step):
		items.append(keys[i])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var bm := BoxMesh.new()
	bm.size = Vector3(vox, vox, vox) * 1.15
	var mt := StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = mt
	mm.mesh = bm
	mm.instance_count = items.size()
	var w := float(spr.texture.get_width())
	var pos: Array = []
	var vel: Array = []
	var spin: Array = []
	for i in items.size():
		var k: Vector2i = items[i]
		var c: Color = cells[k]["c"]
		c = Color(minf(c.r * 1.5 + 0.05, 1.0), minf(c.g * 1.5 + 0.05, 1.0), minf(c.b * 1.5 + 0.05, 1.0), 1.0)
		mm.set_instance_color(i, c)
		var p := base + Vector3((k.x - w * 0.5) * vox, int(cells[k]["h"]) * vox, k.y * vox)
		var out := Vector3(p.x - base.x, 0.0, p.z - base.z)
		var dirv := out.normalized() if out.length() > 0.01 else Vector3(randf() - 0.5, 0, randf() - 0.5).normalized()
		pos.append(p)
		vel.append(dirv * randf_range(1.8, 5.5) + Vector3(0, randf_range(2.5, 7.0), 0))
		spin.append(Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)))
		mm.set_instance_transform(i, Transform3D(Basis(), p))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vp.add_child(mi)
	booms.append({"mi": mi, "mm": mm, "pos": pos, "vel": vel, "spin": spin, "rot": items.map(func(_i): return Vector3.ZERO), "t": 0.0, "vox": vox})


func _explode_td(name: String, base: Vector3, scl: float) -> void:
	if name.begins_with("ch:"):
		burst3d(Vector2(base.x, base.z) * 16.0, Color(1.0, 0.7, 0.3), 26, 90.0, 0.7)
		return
	var d := td_get(name)
	var cells: Dictionary = d["cells"]
	if cells.is_empty() or booms.size() > 6:
		return
	var vox := TD_VOX * TD_STEP * scl
	var keys := cells.keys()
	var step := 1
	var items: Array = []
	for i in range(0, keys.size(), step):
		items.append(keys[i])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var bm := BoxMesh.new()
	bm.size = Vector3(vox, vox, vox) * 1.15
	var mt := StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = mt
	mm.mesh = bm
	mm.instance_count = items.size()
	var w := float(d["w"])
	var pos: Array = []
	var vel: Array = []
	var spin: Array = []
	for i in items.size():
		var k: Vector2i = items[i]
		var c: Color = cells[k]["c"]
		mm.set_instance_color(i, Color(minf(c.r * 1.5 + 0.05, 1.0), minf(c.g * 1.5 + 0.05, 1.0), minf(c.b * 1.5 + 0.05, 1.0), 1.0))
		var p := base + Vector3((k.x - w * 0.5 + 0.5) * vox, int(cells[k]["h"]) * vox, (k.y + 0.5) * vox)
		var out := Vector3(p.x - base.x, 0.0, p.z - base.z)
		var dirv := out.normalized() if out.length() > 0.01 else Vector3(randf() - 0.5, 0, randf() - 0.5).normalized()
		pos.append(p)
		vel.append(dirv * randf_range(1.8, 5.8) + Vector3(0, randf_range(2.8, 7.5), 0))
		spin.append(Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)))
		mm.set_instance_transform(i, Transform3D(Basis(), p))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vp.add_child(mi)
	booms.append({"mi": mi, "mm": mm, "pos": pos, "vel": vel, "spin": spin, "rot": items.map(func(_i): return Vector3.ZERO), "t": 0.0, "vox": vox})


func _booms_update(dt: float) -> void:
	for bm in booms.duplicate():
		bm["t"] = float(bm["t"]) + dt
		var t: float = bm["t"]
		var mm: MultiMesh = bm["mm"]
		var pos: Array = bm["pos"]
		var vel: Array = bm["vel"]
		var spin: Array = bm["spin"]
		var rot: Array = bm["rot"]
		var vox: float = bm["vox"]
		var sc := clampf((1.6 - t) / 0.5, 0.0, 1.0)
		for i in pos.size():
			var v: Vector3 = vel[i]
			v.y -= 16.0 * dt
			var p: Vector3 = (pos[i] as Vector3) + v * dt
			if p.y < vox * 0.6:
				p.y = vox * 0.6
				v.y = absf(v.y) * 0.32
				v.x *= 0.72
				v.z *= 0.72
				if absf(v.y) < 0.6:
					v.y = 0.0
			vel[i] = v
			pos[i] = p
			var r: Vector3 = (rot[i] as Vector3) + (spin[i] as Vector3) * dt * (1.0 if p.y > vox else 0.15)
			rot[i] = r
			mm.set_instance_transform(i, Transform3D(Basis.from_euler(r).scaled(Vector3.ONE * sc), p))
		if t > 1.7:
			(bm["mi"] as Node).queue_free()
			booms.erase(bm)


# ------------------------------------------------------------------ oggetti dinamici
## nemico armato: pistola nel modello e raggio di puntamento mentre mira
func _sync_gun(e: Enemy, d: Dictionary, node3: Node3D) -> void:
	if not d.has("gun"):
		var gun := Node3D.new()
		var body := StandardMaterial3D.new()
		body.albedo_color = Color(0.5, 0.53, 0.6)
		body.metallic = 0.4
		body.roughness = 0.35
		for part in [[Vector3(0.18, 0.2, 0.85), Vector3(0, 0, -0.2)], [Vector3(0.14, 0.34, 0.2), Vector3(0, -0.2, 0.12)]]:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = part[0]
			mi.mesh = bm
			mi.material_override = body
			mi.position = part[1]
			gun.add_child(mi)
		vp.add_child(gun)
		var laser := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.07, 0.07, 1.0)
		laser.mesh = lm
		var red := StandardMaterial3D.new()
		red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		red.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		red.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		red.albedo_color = Color(1.0, 0.12, 0.08, 0.7)
		laser.material_override = red
		laser.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vp.add_child(laser)
		d["gun"] = gun
		d["laser"] = laser
		d["gun_body"] = body
		d["laser_material"] = red
	var future := e.future_armed
	var body_mat: StandardMaterial3D = d["gun_body"]
	body_mat.albedo_color = Color(0.24, 0.48, 0.62) if future else Color(0.5, 0.53, 0.6)
	var laser_mat: StandardMaterial3D = d["laser_material"]
	laser_mat.albedo_color = Color(0.18, 0.82, 1.0, 0.8) if future else Color(1.0, 0.12, 0.08, 0.7)
	var dirv: Vector2 = e.gun_dir if (e.gun_aim > 0.0 or e.gun_burst > 0) else (gm.player.position - e.position).normalized()
	var dir3 := Vector3(dirv.x, 0.0, dirv.y)
	var base := Vector3(node3.position.x, node3.position.y, node3.position.z)
	base.y += era80.world_lift(base)       # come il modello: terreno e curvatura del mondo
	var side3 := Vector3(-dirv.y, 0.0, dirv.x)
	var gun3: Node3D = d["gun"]
	gun3.position = base + Vector3(0, 1.05, 0) + dir3 * 0.65 + side3 * 0.35
	gun3.basis = Basis.looking_at(dir3, Vector3.UP)
	gun3.visible = node3.visible
	var laser3: MeshInstance3D = d["laser"]
	laser3.visible = node3.visible and e.gun_aim > 0.0
	if laser3.visible:
		var reach := Enemy.GUN_MAX / 16.0
		laser3.position = gun3.position + dir3 * (reach * 0.5 + 0.5)
		laser3.basis = Basis.looking_at(dir3, Vector3.UP) * Basis.from_scale(Vector3(1.0 if e.gun_aim > 0.18 else 2.2, 1.0, reach))


func _drop_dyn(id) -> void:
	if dyn.has(id):
		for extra in ["gun", "laser"]:
			if dyn[id].has(extra) and is_instance_valid(dyn[id][extra]):
				(dyn[id][extra] as Node).queue_free()
		if dyn[id].has("trail"):
			(dyn[id]["trail"] as W3DFx.Trail).release()
		var n: Node3D = dyn[id]["node"]
		if is_instance_valid(n):
			n.queue_free()
		dyn.erase(id)


func _tex_mesh(tex: Texture2D, k: float) -> ArrayMesh:
	var key := "%d_%.2f" % [tex.get_rid().get_id(), k]
	if tex_mesh.has(key):
		return tex_mesh[key]
	var img: Image = tex.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var b := W3DBuilder.new()
	b.inflate(img, 1.0 / 16.0, k)
	var m := b.mesh()
	tex_mesh[key] = m
	return m


func _sprite_center(n: Node2D, spr: Sprite2D) -> Vector2:
	var t := spr.texture
	var sz := Vector2(t.get_width(), t.get_height())
	var off := spr.position + spr.offset
	if spr.centered:
		return n.position + off
	return n.position + off + sz * 0.5


func _make_generic(n: Node2D, spr: Sprite2D, is_player := false) -> Node3D:
	var pk := str(n.get("kind")) if n.get("kind") != null else ""
	if pk == "bell" and not is_player and world_on:      # la Campana dei Condannati: la torre grande, da scenes/campana/
		var torre: Node3D = (load(CampanaCine.TORRE) as PackedScene).instantiate()
		for tm: MeshInstance3D in torre.find_children("*", "MeshInstance3D"):
			tm.material_override = mat
			tm.extra_cull_margin = 60.0
		CampanaCine.veste(torre)
		torre.add_to_group("torre_campana")
		_ingombri_torre(torre, n.position / 16.0)
		vp.add_child(torre)
		return torre
	# negli interni con un aspetto proprio la lampada, il letto, la colonna, la bara... sono quelli del luogo (look_sostituti)
	var sost := str((gm.area_look.get("sostituti", {}) as Dictionary).get(pk, "")) if pk != "" and not world_on else ""
	if pk == "altar" and sost == "" and CasaNuova.accesa and not str(gm.area).begins_with("int|house"):      # grafica nuova: l'altare e' gotico anche lui
		sost = "altare_gotico"
	if pk != "" and not is_player and not (n is Enemy or n is Villager or n is Ally or n is Critter) and (W3DProps.ok(pk) or InterniPezzi.TIPI.has(sost)):
		var tw := float(spr.texture.get_width()) / 16.0
		var th := float(spr.texture.get_height()) / 16.0
		if sost != "":
			OggettiScene.assicura(sost)
			if InterniPezzi.LUCI.has(sost):
				sost_luci = sost_luci.filter(func(e: Array) -> bool: return is_instance_valid(e[0]) and e[0] != n)
				sost_luci.append([n, float(InterniPezzi.LUCI[sost][0]), InterniPezzi.LUCI[sost][1]])
		var mkey := "p3_%s%s_%d%s" % [pk, sost, n.get_instance_id() % 3, "n" if sost != "" and RovineVere.nuova else ""]
		var pmesh: ArrayMesh
		var from_base := false
		if vox_cache.has(mkey):
			pmesh = vox_cache[mkey]
			from_base = bool(vox_cache.get(mkey + "_b", false))
		else:
			if sost != "" and OggettiScene.ha(sost):
				var sb := W3DBuilder.new()
				sb.sat = 1.08
				sb.con = 1.05
				sb.gain = 1.0
				var sr0 := RandomNumberGenerator.new()
				sr0.seed = hash(mkey)
				OggettiScene.metti(sb, sost, Transform3D.IDENTITY, Vector2.ZERO, sr0, [], [], false)
				pmesh = sb.mesh()
			else:
				pmesh = _base_prop(pk, tw, th, hash(mkey))
			if pmesh != null:
				from_base = true
				vox_cache[mkey] = pmesh
				vox_cache[mkey + "_b"] = true
		if pmesh == null:
			var im: Image = spr.texture.get_image()
			if im.is_compressed():
				im.decompress()
			im.convert(Image.FORMAT_RGBA8)
			var sr := 0.0
			var sg := 0.0
			var sb := 0.0
			var cnt := 0
			for yy in range(0, im.get_height(), 2):
				for xx in range(0, im.get_width(), 2):
					var pc := im.get_pixel(xx, yy)
					if pc.a > 0.5:
						sr += pc.r
						sg += pc.g
						sb += pc.b
						cnt += 1
			var av := Color(sr / maxf(cnt, 1), sg / maxf(cnt, 1), sb / maxf(cnt, 1))
			pmesh = W3DProps.build(pk, tw, th, av, hash(mkey))
			vox_cache[mkey] = pmesh
		var proot := Node3D.new()
		var pmi := MeshInstance3D.new()
		pmi.mesh = pmesh
		pmi.material_override = mat if from_base else mat_prop
		pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		proot.add_child(pmi)
		vp.add_child(proot)
		return proot
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = _tex_mesh(spr.texture, 0.12)
	mi.material_override = mat_chr if (is_player or n is Enemy or n is Villager or n is Ally or n is Critter) else mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mi)
	vp.add_child(root)
	return root


## personaggio "esatto": lo sprite originale, ogni pixel un cubetto (stessi colori e stessa silhouette)
func _td_name(n: Node, is_player: bool) -> String:
	var nm := ""
	if is_player and not (gm.player.veh as Dictionary).is_empty():
		return "ch:" + str(gm.player.veh["id"])
	if is_player:
		nm = {"cavaliere": "hero", "cacciatore": "hunter", "negromante": "necro", "chierico": "cleric"}.get(str(gm.player.cls), "")
	elif n is Enemy and n == NightDebt.eco:
		nm = "necro"
	elif n is Enemy:
		var k := str((n as Enemy).kind)
		if Enemy.CHAMPS.has(k):
			nm = str(Enemy.CHAMPS[k]["spr"])
		elif Enemy.DEFS.has(k):
			nm = str(Enemy.DEFS[k][0])
		else:
			nm = k
	elif n is Prop and str((n as Prop).kind) == "elder":
		nm = "necro"
	elif n is Prop and str((n as Prop).kind) == "npc" and gm.NPCS.has((n as Prop).npc_id):
		nm = str(gm.NPCS[(n as Prop).npc_id]["spr"])        # il fuggiasco e gli altri personaggi fissi: modello visto dall'alto
	elif n is Ally:
		nm = "skeleton"
		if str((n as Ally).kind) != "":
			return "ch:" + str((n as Ally).kind)
	elif n is Villager:
		var rid := str((n as Villager).role)
		if Villager.ROLES.has(rid):
			nm = str(Villager.ROLES[rid]["spr"])
	elif n is Critter:
		nm = str(Critter.KINDS[(n as Critter).kind]["spr"])
	if nm != "" and td_has(nm):
		return nm
	return ""


func _make_td(name: String) -> Node3D:
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	if name.begins_with("ch:"):
		mi.mesh = W3DChrono.mesh(name.substr(3))
		mi.material_override = mat_prop
		mi.rotation.y = PI * 0.5
	else:
		mi.mesh = td_mesh(name)
		mi.material_override = mat_chr
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mi)
	vp.add_child(root)
	return root


func _stand_has(name: String) -> bool:
	return name != "" and ResourceLoader.exists("res://assets/standing/%s.png" % name)


## Il mondo viene alzato sulle colline vertice per vertice: va bene per suolo e case, ma una figura vista di fianco su un
## pendio si storcerebbe (come accadeva all'ufo). Questo materiale non segue il terreno: chi lo usa va messo alla quota
## giusta, una sola per tutta la figura. Luci e resa restano quelle dei personaggi.
var weather3d: W3DWeather
const CHAR_LAMP_CAP := 0.5      # quanta luce di falo' e lanterne possono raccogliere i personaggi


func stand_material() -> ShaderMaterial:
	if mat_stand == null:
		mat_stand = mat_chr.duplicate() as ShaderMaterial
		stand_material_sync()
		mat_stand.set_shader_parameter("ground_follow", 0.0)
		mat_stand.set_shader_parameter("side_cut_exempt", 1.0)
	return mat_stand


func stand_material_sync() -> void:
	if mat_stand == null:
		return
	for k in ["lamps", "lamp_col", "boost", "sat_k", "floor_min", "hero_glow", "lamp_cap", "fade_a", "fade_b", "curve", "gamma_in", "patt"]:
		mat_stand.set_shader_parameter(k, mat_chr.get_shader_parameter(k))


## figura a cubi IN PIEDI per la vista di fianco (assets/standing, tools/standing_chars.py): stesso stile e stesso cubo
## dei modelli dall'alto. Il corpo e' un pezzo; gambe e braccio dell'arma sono pezzi a parte, per muoverli.
func _make_stand(name: String) -> Node3D:
	if not stand_cache.has(name):
		stand_cache[name] = _stand_parts(name)
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	body.scale = Vector3.ONE * float(STAND_BIG.get(name, 1.0))
	var limbs := {}
	for part: Dictionary in stand_cache[name]:
		var pivot := Node3D.new()
		pivot.position = part["pivot"]
		body.add_child(pivot)
		var mi := MeshInstance3D.new()
		mi.mesh = part["mesh"]
		mi.position = -(part["pivot"] as Vector3)
		mi.material_override = stand_material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		pivot.add_child(mi)
		limbs[int(part["id"])] = pivot
	root.set_meta("limbs", limbs)
	vp.add_child(root)
	return root


## legge le fette (una sotto l'altra) e fa di ogni pezzo una maglia di cubi senza le facce nascoste
func _stand_parts(name: String) -> Array:
	var img: Image = (load("res://assets/standing/%s.png" % name) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var wide := img.get_width()
	var tall := STAND_H
	var deep := img.get_height() / tall
	var parts := {}      # alfa -> {cella: colore}
	for z in deep:
		for row in tall:
			for x in wide:
				var col := img.get_pixel(x, z * tall + row)
				if col.a8 == 0:
					continue
				if not parts.has(col.a8):
					parts[col.a8] = {}
				parts[col.a8][Vector3i(x, tall - 1 - row, z)] = Color(col.r, col.g, col.b, 1.0)
	var v := TD_VOX * TD_STEP
	var out: Array = []
	for id: int in parts:
		var cells: Dictionary = parts[id]
		var b := W3DBuilder.new()
		var top := 0
		var inner := -1 if id == 251 else 9999
		var mid := 0.0
		for k: Vector3i in cells:
			top = maxi(top, k.y)
			inner = maxi(inner, k.x) if id == 251 else mini(inner, k.x)
			mid += k.y
		mid /= cells.size()
		for k: Vector3i in cells:
			var col: Color = cells[k]
			var a := Vector3((k.x - wide * 0.5) * v, k.y * v, (k.z - deep * 0.5) * v)
			var o := a + Vector3.ONE * v
			if not cells.has(k + Vector3i(1, 0, 0)):
				b.quad(Vector3(o.x, a.y, a.z), Vector3(o.x, a.y, o.z), Vector3(o.x, o.y, o.z), Vector3(o.x, o.y, a.z), col)
			if not cells.has(k + Vector3i(-1, 0, 0)):
				b.quad(Vector3(a.x, a.y, o.z), Vector3(a.x, a.y, a.z), Vector3(a.x, o.y, a.z), Vector3(a.x, o.y, o.z), col)
			if not cells.has(k + Vector3i(0, 1, 0)):
				b.quad(Vector3(a.x, o.y, a.z), Vector3(o.x, o.y, a.z), Vector3(o.x, o.y, o.z), Vector3(a.x, o.y, o.z), col)
			if not cells.has(k + Vector3i(0, -1, 0)):
				b.quad(Vector3(a.x, a.y, o.z), Vector3(o.x, a.y, o.z), Vector3(o.x, a.y, a.z), Vector3(a.x, a.y, a.z), col)
			if not cells.has(k + Vector3i(0, 0, 1)):
				b.quad(Vector3(o.x, a.y, o.z), Vector3(a.x, a.y, o.z), Vector3(a.x, o.y, o.z), Vector3(o.x, o.y, o.z), col)
			if not cells.has(k + Vector3i(0, 0, -1)):
				b.quad(Vector3(a.x, a.y, a.z), Vector3(o.x, a.y, a.z), Vector3(o.x, o.y, a.z), Vector3(a.x, o.y, a.z), col)
		# le gambe girano all'anca, il braccio alla spalla
		var pivot := Vector3.ZERO
		if id == 254 or id == 253:
			pivot = Vector3(0.0, (top + 1) * v, 0.0)
		elif id == 252:
			pivot = Vector3(0.0, 10.0 * v, 0.0)
		elif id == 249 or id == 248:      # ali di profilo: la radice e' in basso, dove si attaccano al dorso
			var low := 9999
			for k: Vector3i in cells:
				low = mini(low, k.y)
			var sum := 0.0
			var many := 0
			for k: Vector3i in cells:
				if k.y <= low + 2:
					sum += k.z + 0.5
					many += 1
			pivot = Vector3(0.0, (low + 1.0) * v, (sum / many - deep * 0.5) * v)
		elif id == 251 or id == 250:      # le ali girano dove si attaccano
			pivot = Vector3((inner + (1 if id == 251 else 0) - wide * 0.5) * v, mid * v, 1.0 * v)
		out.append({"id": id, "mesh": b.mesh(), "pivot": pivot})
	return out


## la figura snodata di chi sta nel mondo. Lupi e scheletri hanno due vesti, scelte una volta per ciascuno.
func _rig_name(n: Node, model: String) -> String:
	if model == "" or model.begins_with("ch:"):
		return ""
	if n is Critter:
		var beast := str((n as Critter).kind)
		if beast == "fox":
			return "fox"
	var name_ := SideRigs.rig_for(model)
	if n.get_instance_id() % 2 == 1:
		name_ = {"wolf": "wolf_shadow", "skeleton": "skeleton_rags"}.get(name_, name_)
	return name_


## in che modo Kilgore impugna cio' che ha in mano
func _held() -> String:
	var family := str(gm.player.weapon()["f"])
	if family == "staff":
		return "staff"
	if family in ["pistol", "smg", "shotgun", "laserpistol", "rocket", "plasma"]:
		return "gun"
	return "bow" if bool(Rpg.FAM[family]["ranged"]) else "sword"


var rig_frame := -1
var rig_spent := 0                  # microsecondi spesi in questo fotogramma a ridisegnare figure
const RIG_BUDGET := 5000            # oltre, chi e' lontano aspetta il fotogramma dopo
const RIG_SKIPS := 7                # ...ma al piu' tanti fotogrammi di fila: nessuno resta fermo
var rigs_count := 0                 # figure snodate guidate in questo fotogramma
var rigs_drawn := 0                 # ...e nel precedente


## guida una figura nel mondo: passo da quanto si e' spostata, colpo dai tempi del gioco. Chi e' lontano si ridisegna
## di rado, cosi' una folla non pesa.
func _drive_actor(n: Node, rig: SideRigs.Rig, d: Dictionary, is_player: bool, stepped: float) -> void:
	if rig_frame != Engine.get_process_frames():
		rig_frame = Engine.get_process_frames()
		rig_spent = 0
		rigs_drawn = rigs_count
		rigs_count = 0
		stand_material_sync()
	rigs_count += 1
	var dt := get_process_delta_time()
	var size := maxf(rig.scale.x, 0.1)
	d["odo"] = float(d.get("odo", 0.0)) + stepped / size
	d["rt"] = float(d.get("rt", randf() * 9.0)) + dt
	d["wait"] = float(d.get("wait", 0.0)) - dt
	var flyer := rig.kind in ["bat", "crow", "harpy", "gargoyle", "wisp"]
	# quota del terreno: la figura e' rigida, sul pendio non si storce
	rig.position.y = elev_at(rig.position.x, rig.position.z)
	# dall'alto si inclina un poco verso lo schermo, come nel mockup: si vedono busto, braccia e passo
	rig.set_tilt(0.0 if (fpv or flyer) else TOP_TILT)
	if float(d["wait"]) > 0.0:
		return
	var far := Vector2(rig.position.x, rig.position.z).distance_to(pos)
	if not is_player and rig_spent > RIG_BUDGET and int(d.get("skips", RIG_SKIPS)) < (1 if far < 6.0 else RIG_SKIPS):
		d["skips"] = int(d["skips"]) + 1
		return
	d["skips"] = 0
	var wait := 0.0 if (is_player or far < 8.0) else (0.033 if far < 17.0 else 0.14)
	if fpv and not is_player and far > 4.0:
		# in prima persona chi sta alle spalle non si vede: basta aggiornarlo di rado
		var to := rig.position - cam.position
		if to.dot(-cam.global_transform.basis.z) < 0.0:
			wait = 0.3
	# quando sono in tanti si allunga l'intervallo anche per i vicini
	if not is_player and rigs_drawn > 22:
		wait = maxf(wait * 1.5, 0.033)
	d["wait"] = wait * randf_range(0.85, 1.15)      # sfalsati: non si ridisegnano tutti nello stesso fotogramma
	var s := {"x": float(d["odo"]), "t": float(d["rt"]), "face": 1.0, "state": "idle", "aim": Vector2.RIGHT}
	if is_player:
		var p: Player = gm.player
		s["weapon"] = _held()
		var wind := 0.0
		var strike := 0.0
		if p.heavy_t > 0.0:
			wind = 1.0
		elif p.atk_t > 0.0 and p.atk_dur > 0.0:
			var k := 1.0 - p.atk_t / p.atk_dur
			wind = 1.0 - clampf((k - 0.2) / 0.25, 0.0, 1.0) if k > 0.2 else k / 0.2
			strike = clampf((k - 0.2) / 0.3, 0.0, 1.0) * (1.0 - clampf((k - 0.8) / 0.2, 0.0, 1.0))
		elif p.cast_t > 0.0:
			strike = 1.0
		s["wind"] = wind
		s["strike"] = strike
	elif n is Enemy:
		var e: Enemy = n
		if e.tel > 0.0:
			s["state"] = "windup"
		elif e.lunge > 0.0:
			d["lunge_full"] = maxf(float(d.get("lunge_full", 0.0)), e.lunge)
			if flyer:
				s["state"] = "dive"
			elif rig.kind in ["wolf", "wolf_shadow", "spider", "toad", "ghoul"]:
				s["state"] = "leap"
				s["air_u"] = clampf(1.0 - e.lunge / maxf(float(d["lunge_full"]), 0.01), 0.0, 1.0)
			else:
				s["state"] = "swing"
		elif e.touch_cd > 0.35:
			s["state"] = "swing"
		if e.lunge <= 0.0:
			d["lunge_full"] = 0.0
	elif n is Critter and rig.kind == "crow" and stepped < 0.002:
		s["state"] = "perch"      # il corvo a terra tiene le ali chiuse
	var started := Time.get_ticks_usec()
	rig.drive(s)
	rig_spent += Time.get_ticks_usec() - started
	if n is Critter and rig.kind == "crow" and str(s["state"]) == "perch":
		rig.position.y -= 0.55 * size


## Kilgore nello scorrimento: figura snodata, guidata dallo stato del gioco (salto, colpo, mira, arma impugnata)
func _drive_hero(rig: SideRigs.Rig) -> void:
	var sp: SidePlay = gm.side_road.play
	var p: Player = gm.player
	rig.position.y = elev_at(rig.position.x, rig.position.z) + sp.h
	rig.scale.y *= 0.66 if sp.crouch else (0.6 if sp.rolling() else 1.0)
	var wind := 0.0
	var strike := 0.0
	if p.heavy_t > 0.0:
		wind = 1.0
	elif p.atk_t > 0.0 and p.atk_dur > 0.0:
		var k := 1.0 - p.atk_t / p.atk_dur
		wind = 1.0 - clampf((k - 0.2) / 0.25, 0.0, 1.0) if k > 0.2 else k / 0.2
		strike = clampf((k - 0.2) / 0.3, 0.0, 1.0) * (1.0 - clampf((k - 0.8) / 0.2, 0.0, 1.0))
	elif p.cast_t > 0.0:
		strike = 1.0
	rig.drive({"x": sp.x, "t": sp.clock, "face": sp.face, "state": "idle", "air": not sp.grounded, "weapon": _held(),
			"aim": Vector2(absf(sp.aim.x), sp.aim.y), "wind": wind, "strike": strike})


## passo (gambe opposte) e colpo (il braccio con l'arma scatta in avanti)
func _stand_anim(node: Node3D, phase: float, walking: float, hit: float, airborne := false, beat := 0.0) -> void:
	var limbs: Dictionary = node.get_meta("limbs")
	var swing := sin(phase * 1.15) * 0.62 * walking
	if limbs.has(254):
		(limbs[254] as Node3D).rotation.x = 0.75 if airborne else swing
	if limbs.has(253):
		(limbs[253] as Node3D).rotation.x = -0.4 if airborne else -swing
	# di profilo "beat" e' l'angolo dell'ala: 0 alzata, circa 2 abbassata dietro al corpo
	if limbs.has(249):
		(limbs[249] as Node3D).rotation.x = beat
	if limbs.has(248):
		(limbs[248] as Node3D).rotation.x = beat * 0.88 - 0.1
	if limbs.has(251):
		(limbs[251] as Node3D).rotation.z = -beat * 0.62
	if limbs.has(250):
		(limbs[250] as Node3D).rotation.z = beat * 0.62
	if limbs.has(252):
		(limbs[252] as Node3D).rotation.x = -1.25 * sin(clampf(hit, 0.0, 1.0) * PI) if hit > 0.0 else -swing * 0.25


func _make_exact(spr: Sprite2D) -> Node3D:
	var key := ("exsolid_%d" if fpv else "exflat_%d") % spr.texture.get_rid().get_id()
	var mesh: ArrayMesh
	if vox_cache.has(key):
		mesh = vox_cache[key]
	else:
		var img: Image = spr.texture.get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		var b := W3DBuilder.new()
		var iw := img.get_width()
		if fpv:
			# retro: lo sprite posteriore (nome_b.png) se esiste
			var back: Image = null
			var tp := spr.texture.resource_path
			if tp.ends_with(".png"):
				var bp := tp.trim_suffix(".png") + "_b.png"
				if not ResourceLoader.exists(bp):
					bp = "res://assets/back/" + tp.get_file().get_basename() + "_b.png"      # retri derivati o generati, per i personaggi senza sprite posteriore
				if ResourceLoader.exists(bp):
					back = (load(bp) as Texture2D).get_image()
					if back.is_compressed():
						back.decompress()
					back.convert(Image.FORMAT_RGBA8)
			# vista dall'alto (colori + altezze) se disponibile: da lì vengono impronta e sagome laterali
			var tdn2 := tp.get_file().get_basename()
			if tp.begins_with("res://assets/sprites/") and td_has(tdn2):
				var tci: Image = (load("res://assets/topdown/%s.png" % tdn2) as Texture2D).get_image()
				var thi: Image = (load("res://assets/topdown/%s_h.png" % tdn2) as Texture2D).get_image()
				for q in [tci, thi]:
					if (q as Image).is_compressed():
						(q as Image).decompress()
					(q as Image).convert(Image.FORMAT_RGBA8)
				var sidei: Image = null
				var sp2 := "res://assets/side/" + tdn2 + "_s.png"
				if ResourceLoader.exists(sp2):
					sidei = (load(sp2) as Texture2D).get_image()
					if sidei.is_compressed():
						sidei.decompress()
					sidei.convert(Image.FORMAT_RGBA8)
				b.hull(img, back, tci, thi, 1.0 / 16.0 * 1.1, sidei)
			else:
				b.solid(img, back, 1.0 / 16.0 * 1.1)
		elif iw >= 48:
			b.voxel(img, 1.0 / 16.0 * 1.1, 24, 7)      # edifici: blocchi alti con tetto a scalini
		elif iw >= 26:
			b.voxel(img, 1.0 / 16.0 * 1.1, 7, 4)
		else:
			b.voxel(img, 1.0 / 16.0 * 1.1, 4, 3)
		mesh = b.mesh()
		vox_cache[key] = mesh
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat_chr
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mi)
	vp.add_child(root)
	return root


func _make_char(kind: String) -> Node3D:
	var nd := _vox_node(kind, 0.075)
	return nd


var macchia: Node3D = null


## le anime (e le reliquie) lasciate dove si e' caduti: una fiamma verde che galleggia
func _sync_macchia() -> void:
	if gm.stain == null or not is_instance_valid(gm.stain):
		if macchia != null:
			macchia.queue_free()
			macchia = null
		return
	if macchia == null:
		macchia = Node3D.new()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.45, 1.0, 0.7)
		var palla := SphereMesh.new()
		palla.radius = 0.28
		palla.height = 0.56
		palla.material = mat
		var mi := MeshInstance3D.new()
		mi.mesh = palla
		macchia.add_child(mi)
		var luce := OmniLight3D.new()
		luce.light_color = Color(0.35, 1.0, 0.65)
		luce.light_energy = 2.5
		luce.omni_range = 4.5
		macchia.add_child(luce)
		vp.add_child(macchia)
	var p: Vector2 = gm.stain.position / 16.0
	macchia.position = Vector3(p.x, _disegno_y(p.x, p.y) + 0.7 + 0.15 * sin(Time.get_ticks_msec() * 0.004), p.y)


func _sync_node2d(n: Node, is_player := false) -> void:
	if not (n is Node2D) or not is_instance_valid(n) or not (n as Node2D).visible:
		return
	var id := n.get_instance_id()
	# nella radura si vede solo lo scontro; lungo la strada il mondo resta, spariscono solo le creature ferme
	var out_of_scene: bool = gm.side_scroll_active and not is_player and not gm.side_scroll_enemies.has(n)
	if out_of_scene and gm.side_road != null:
		out_of_scene = n is Enemy or n is Villager or n is Ally or n is Critter
	if out_of_scene:
		if dyn.has(id):
			_drop_dyn(id)
		return
	var spr: Sprite2D = null
	if n.get("spr") != null:
		spr = n.get("spr")
	if spr == null or spr.texture == null:
		return
	if n is Enemy and is_instance_valid((n as Enemy).col) and (n as Enemy).col is CosaBoss:      # corpo e testa colpibili della Cosa: si vede solo il colosso (sotto spuntava la melma)
		return
	var n2 := n as Node2D
	if n is Pickup:
		if world_on and (n2.position / 16.0).distance_squared_to(pos) > 54.0 * 54.0:
			if dyn.has(id):
				_drop_dyn(id)
			return
		_sync_pickup(n as Pickup, id)
		return
	# pagine, bottino e cancelli sono creati come arredo (setup_top) ma servono al gioco: vanno disegnati
	var func_prop: bool = n is Prop and _is_game_prop(n as Prop)
	if world_on and not (is_player or func_prop or n is Enemy or n is Villager or n is Ally or n is Spirit or n is Critter or n is Pickup):
		if dyn.has(id):
			_drop_dyn(id)
		return
	if not is_player and world_on and (n2.position / 16.0).distance_squared_to(pos) > 54.0 * 54.0:
		if dyn.has(id):
			_drop_dyn(id)
		return
	if not dyn.has(id):
		var node: Node3D
		var kind := ""
		var model := false
		if is_player:
			var pc: String = str(gm.player.cls)
			if pc == "cavaliere":
				kind = "hero"
			elif pc == "negromante":
				kind = "necro"
		elif n is Enemy:
			var ek := str((n as Enemy).kind)
			if KNOWN.has(ek) and (n as Enemy).scl <= 1.01:
				kind = ek
		var chr := n is Enemy or n is Villager or n is Ally or n is Spirit or n is Critter or is_player or (n is Prop and str((n as Prop).kind) in ["elder", "npc"])
		var tdn := ""
		# i personaggi disegnati (scenes/personaggi): chi non ce l'ha ancora resta com'era nella modalita' 0
		var dname := ""
		if char_mode == 3 and chr:          # anche nello scorrimento laterale (5 dic)
			dname = _disegno_name(n, is_player)
			if dname != "" and not is_player and world_on and not in_cine and str(gm.state) == "play" and not _figura_pronta(dname):
				return      # arriva fra qualche fotogramma
		var cm0 := char_mode == 0 or (char_mode == 3 and dname == "" and not fpv)
		var blocchi := char_mode == 1 or (char_mode == 3 and fpv)
		# di fianco i modelli "dall'alto" sono macchie schiacciate: gli stessi disegni, composti a cubi in piedi
		var stand := ""
		if gm.side_road != null and chr:
			stand = _td_name(n, is_player)

			if stand.begins_with("ch:") or not _stand_has(stand):
				stand = ""
		if cm0 and chr and stand == "" and dname == "":
			tdn = _td_name(n, is_player)
		# le figure snodate: nella vista dall'alto e in prima persona
		var rig_name := ""
		if chr and gm.side_road == null and dname == "" and (cm0 or fpv):
			rig_name = _rig_name(n, tdn if tdn != "" else _td_name(n, is_player))
		if dname != "":
			kind = ""
			node = _make_disegno(dname)
			model = true
			if n is Spirit:      # le anime legate sono spettri azzurri, per non confonderle coi nemici
				var velo := StandardMaterial3D.new()
				velo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				velo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				velo.albedo_color = Color(0.45, 0.75, 1.0, 0.55)
				for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
					mi.material_overlay = velo
		elif stand != "" and is_player:
			kind = ""
			node = SideRigs.make(self, "hero_" + stand)
			model = true
		elif stand != "":
			kind = ""
			node = _make_stand(stand)
			model = true
		elif rig_name != "":
			kind = ""
			node = SideRigs.make(self, rig_name)
			model = true
		elif tdn != "":
			kind = ""
			node = _make_td(tdn)
			model = true
		elif (char_mode < 2 or blocchi) and chr:
			kind = ""
			node = _make_exact(spr)
		elif kind != "":
			node = _make_char(kind)
			model = true
		elif world_on and n is Prop and not W3DProps.ok(str((n as Prop).kind)):
			node = _make_exact(spr)
		else:
			node = _make_generic(n2, spr, is_player)
		var okey := ""
		if is_player:
			okey = "hero"
		elif n is Enemy:
			okey = "enemy"
		elif n is Ally:
			okey = "ally"
		elif n is Villager:
			okey = "npc"
		if okey != "" and tdn == "" and char_mode == 2:      # i personaggi a blocchi (cubetti) non hanno contorno nero
			_add_outline(node, okey)
		if n is Enemy and n == NightDebt.eco:      # spettro viola, per non confonderlo col Kilgore vero
			var spettro := StandardMaterial3D.new()
			spettro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			spettro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			spettro.albedo_color = Color(0.36, 0.22, 0.62, 0.45)
			for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
				mi.material_overlay = spettro
			node.set_meta("velo", spettro)
		dyn[id] = {"node": node, "kind": kind, "model": model, "last": n2.position, "ph": randf() * 6.0, "flow": 0.0, "td": tdn, "road": gm.side_road != null, "disegno": dname}
	var d: Dictionary = dyn[id]
	if bool(d.get("road", false)) != (gm.side_road != null) or (gm.side_road == null and is_player and char_mode == 0 and str(d.get("td", "")) != _td_name(n, true)):
		_drop_dyn(id)       # sceso o salito da un mezzo, o cambiata la vista: il modello cambia
		return
	var node3: Node3D = d["node"]
	var c := _sprite_center(n2, spr)
	var is_model: bool = d["model"]
	var moving := (n2.position - (d["last"] as Vector2)).length() > 0.05
	var dirv: Vector2 = n2.position - (d["last"] as Vector2)
	d["last"] = n2.position
	if is_model:
		# i modelli stanno in piedi sul punto di terra (position), non al centro dello sprite
		node3.position = Vector3(n2.position.x / 16.0, 0.0, n2.position.y / 16.0)
		if str(d.get("disegno", "")) != "":
			node3.position.y = _disegno_y(node3.position.x, node3.position.z)
			if n is Villager:
				node3.position.y += (n as Villager).rialzo
			if is_player and gm.side_road != null:     # di fianco: salti, accucciata e rotolata
				var spd: SidePlay = gm.side_road.play
				node3.position.y += spd.h
		var face := Vector2.ZERO
		if is_player:
			face = gm.player.face
		elif n is Enemy and n.has_meta("guarda"):
			face = n.get_meta("guarda")      # di ronda: guarda dove punta la lanterna
		elif n is Enemy:
			var tp: Vector2 = gm.player.position - n2.position
			face = tp if tp.length() > 1.0 else dirv
		elif n is CaneAlleato and (n as CaneAlleato).fissa > 0.0:
			face = (n as CaneAlleato).fissa_dir     # fermo a fissare il buio (cane_alleato.gd)
		elif moving and str(d.get("disegno", "")) != "":
			face = dirv           # paesani, animali e alleati disegnati guardano dove vanno
		elif n is Villager:
			face = (n as Villager).guarda
		if gm.side_road != null and face.length() > 0.1:
			# di tre quarti: guarda dove va, ma mostra un poco il davanti a chi gioca
			face = (face.normalized() + gm.side_road.toward() * 0.6).normalized()
		if face.length() > 0.1:
			var yaw := atan2(-face.x, -face.y)
			node3.rotation.y = yaw if is_player else lerp_angle(node3.rotation.y, yaw, 0.35)
		var sc := 1.0
		if n is Enemy:
			sc = (n as Enemy).scl
			if n.has_meta("debito") and not d.has("velo_debito"):
				Necro.veil(node3)        # i morti rialzati tornano col velo di quando stavano con Kilgore (debito.gd)
				d["velo_debito"] = true
		elif n is Ally:
			sc = (n as Ally).scl
			if n.has_meta("risorto"):
				if not d.has("velo"):
					Necro.veil(node3)
					d["velo"] = Necro.mark(node3)
				(d["velo"] as Node3D).global_position = Vector3(node3.position.x, 0.12, node3.position.z)
				var left := (n as Ally).ttl
				(d["velo"] as Node3D).visible = left > 4.0 or int(left * 6.0) % 2 == 0      # sta per ricadere
				# si rimette in piedi ruotando sui talloni, da come era caduto
				var up := clampf((Time.get_ticks_msec() - int(n.get_meta("sorge"))) / (Necro.RISE * 1000.0), 0.0, 1.0)
				node3.rotation.x = -PI * 0.5 * pow(1.0 - up, 2.0)
		node3.scale = Vector3.ONE * sc * (1.0 if (str(d.get("td", "")) != "" or (node3 is SideRigs.Rig and gm.side_road == null)) else (DISEGNO_SCALA if str(d.get("disegno", "")) != "" else 0.8)) * (1.0 + (0.1 if (n is Enemy and float((n as Enemy).flash) > 0.0) else 0.0))
		d["flow"] = lerpf(float(d["flow"]), 1.0 if moving else 0.0, 0.2)
		d["ph"] = float(d["ph"]) + (0.15 if moving else 0.02)
		if node3 is SideRigs.Rig:
			if gm.side_road != null:
				_drive_hero(node3 as SideRigs.Rig)
			else:
				_drive_actor(n, node3 as SideRigs.Rig, d, is_player, dirv.length() / 16.0)
		elif str(d.get("disegno", "")) != "":
			_drive_disegno(n, d, is_player)
			if n is CaneAlleato and (n as CaneAlleato).scossa > 0.0:
				# la scossa: qualcosa sotto la pelle che non e' un cane
				var k := (n as CaneAlleato).scossa
				node3.scale *= Vector3(1.0 + randf_range(-0.09, 0.12) * minf(k, 1.0), 1.0 + randf_range(-0.12, 0.08) * minf(k, 1.0), 1.0)
				node3.rotation.z = randf_range(-0.12, 0.12) * minf(k, 1.0)
			elif n is CaneAlleato:
				node3.rotation.z = 0.0
			if is_player and gm.side_road != null:
				var spd2: SidePlay = gm.side_road.play
				node3.scale.y *= 0.66 if spd2.crouch else (0.6 if spd2.rolling() else 1.0)
		else:
			(node3.get_child(0) as Node3D).position.y = absf(sin(float(d["ph"]))) * 0.06 if moving else 0.0
			_flow_anim(node3, float(d["flow"]), lamp_t + float(d["ph"]))
		if node3.has_meta("limbs"):
			var hit := 0.0
			if is_player and gm.player.atk_t > 0.0 and gm.player.atk_dur > 0.0:
				hit = 1.0 - gm.player.atk_t / gm.player.atk_dur
			var air := false
			if is_player and gm.side_road != null:
				var sp: SidePlay = gm.side_road.play
				air = not sp.grounded
				node3.position.y = elev_at(node3.position.x, node3.position.z) + sp.h
				node3.scale.y *= 0.66 if sp.crouch else (0.6 if sp.rolling() else 1.0)
			_stand_anim(node3, float(d["ph"]), float(d["flow"]), hit, air)
		if is_player:
			var p: Player = gm.player
			node3.visible = (p.spr.visible or not (p.veh as Dictionary).is_empty()) and not fpv and gm.ufo == null and not (cine != null and cine.active and cine.stage == null) and not Stealth.boxed
			if gm.side_road == null and not (node3 is SideRigs.Rig) and str(d.get("disegno", "")) == "" and p.atk_t > 0.0 and p.atk_dur > 0.0 and str(Rpg.FAM[p.weapon()["f"]]["ranged"]) == "false":
				var k := 1.0 - p.atk_t / p.atk_dur
				node3.rotation.y += lerpf(-0.9, 0.9, k * k * (3.0 - 2.0 * k))
	else:
		node3.position = Vector3(c.x / 16.0, 0.0, c.y / 16.0)
		var sc2 := spr.scale
		node3.scale = Vector3(sc2.x * (-1.0 if spr.flip_h else 1.0), (sc2.x + sc2.y) * 0.5, sc2.y)
		if (char_mode == 1 or (char_mode == 3 and fpv)) and (n is Enemy or n is Villager or n is Ally or n is Critter or is_player):
			var bob := absf(sin(float(d["ph"]))) * 0.05 if moving else 0.0
			node3.position.y = bob
			d["ph"] = float(d["ph"]) + (0.2 if moving else 0.02)
		elif n is Enemy or n is Villager or n is Ally:
			node3.scale *= 0.9
			node3.scale *= 1.0 + (0.12 if (n is Enemy and float((n as Enemy).flash) > 0.0) else 0.0)
		node3.visible = spr.visible and n2.visible
		if fpv and (char_mode == 1 or char_mode == 3) and (n is Enemy or n is Villager or n is Ally or n is Critter):
			# prima persona: personaggio a blocchi completo che guarda dove si muove (i nemici verso di te): si vedono fianchi e schiena
			node3.position = Vector3(n2.position.x / 16.0, node3.position.y, n2.position.y / 16.0)
			var fdir := Vector2.ZERO
			if n is Enemy:
				fdir = gm.player.position - n2.position
			elif moving:
				fdir = dirv
			if fdir.length() > 0.5:
				var want := atan2(-fdir.x, -fdir.y)
				node3.rotation.y = lerp_angle(node3.rotation.y, want, 0.25)
		if n is Prop and n.has_meta("ed_yaw"):
			node3.rotation.y = float(n.get_meta("ed_yaw"))
			node3.scale *= float(n.get_meta("ed_sc", 1.0))
	if n is Enemy and (n as Enemy).armed:
		_sync_gun(n as Enemy, d, node3)
	elif d.has("gun"):      # gli e' caduta di mano (o scoppiata)
		(d["gun"] as Node).queue_free()
		(d["laser"] as Node).queue_free()
		d.erase("gun")
		d.erase("laser")
	var hit := false
	if n is Enemy:
		hit = float((n as Enemy).flash) > 0.0
	elif is_player:
		hit = float(gm.player.flash) > 0.0
	if hit != bool(d.get("hit", false)):
		d["hit"] = hit
		_flash(node3, hit)
	if n is Enemy and bool((n as Enemy).dying) and not bool(d.get("boom", false)):
		d["boom"] = true
		if _cade_boss(n as Enemy, d, node3):
			return
		var esc := float((n as Enemy).scl)
		var bw := Vector3(n2.position.x / 16.0, 0.0, n2.position.y / 16.0)
		if not n.has_meta("resta"):      # chi puo' essere rialzato non va in pezzi: resta a terra (necro.gd)
			_explode(spr, bw, maxf(esc, 0.6), str(d.get("td", "")))
		node3.visible = false
		gm.burst(n2.position, Color(1.0, 0.75, 0.4), 10, 60.0, 0.3)
	if bool(d.get("boom", false)):
		node3.visible = false
	if not is_player and cine != null and cine.active and cine.stage == null and cine.id == "ufo":
		node3.visible = false      # nel rapimento in scena c'e' solo la regia: niente ratti o paesani fermi accanto al raggio
		d["cine_nascosto"] = true
	elif bool(d.get("cine_nascosto", false)):
		# finito il rapimento le figure disegnate tornano (prima restavano invisibili fino al cambio d'area)
		d["cine_nascosto"] = false
		if not bool(d.get("boom", false)):
			node3.visible = true
	d["seen"] = lamp_t


func _sync_scudi() -> void:
	for e in gm.enemies:
		if not is_instance_valid(e) or e.shield_state != 1 or not e.visible:
			continue
		var id: int = e.get_instance_id() + 7
		if not dyn.has(id):
			var mi := MeshInstance3D.new()
			mi.mesh = _quadro_mesh()
			var ms := ShaderMaterial.new()
			ms.shader = load("res://shaders/reazione.gdshader")
			ms.set_shader_parameter("tipo", 7)
			ms.render_priority = 2
			mi.extra_cull_margin = 60.0
			mi.material_override = ms
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			vp.add_child(mi)
			dyn[id] = {"node": mi, "model": false, "seen": 0.0, "last": Vector2.ZERO, "ph": 0.0, "flow": 0.0, "kind": "zona"}
		var nodo := dyn[id]["node"] as Node3D
		var x: float = e.position.x / 16.0
		var z: float = e.position.y / 16.0
		var r: float = (e.radius + 15.0) / 16.0 * (1.0 + 0.07 * sin(lamp_t * 5.0))
		nodo.position = Vector3(x, _quota_in_piu(x, z) + 0.2, z)
		nodo.scale = Vector3(r, 1.0, r)
		((nodo as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("t", lamp_t)
		dyn[id]["seen"] = lamp_t


## quadrato a griglia con UV da -1 a 1, per i dischi che si spostano: lo shader lo stende sul terreno
func _quadro_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 6
	for i in N:
		for j in N:
			for k: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var uv := Vector2(k) / float(N) * 2.0 - Vector2.ONE
				st.set_uv(uv)
				st.add_vertex(Vector3(uv.x, 0.0, uv.y))
	return st.commit()


func _sync_fx() -> void:
	_sync_scudi()
	for n in gm.fx.get_children():
		if not is_instance_valid(n):
			continue
		if n is ChronoBubble:
			_sync_bubble(n)
			continue
		var id: int = n.get_instance_id()
		if n is Reazioni:
			_reazione(n, id)
			continue
		if n is Hazard:
			var h: Hazard = n
			if h.forma > 0:
				if h.nascosto:
					continue
				_zona_rossa(h, id)
				continue
			if not dyn.has(id):
				var hfx := W3DFx.HazardFx.new(h.col)
				vp.add_child(hfx)
				dyn[id] = {"node": hfx, "model": false, "seen": 0.0, "last": Vector2.ZERO, "ph": 0.0, "flow": 0.0, "kind": "hazard", "struck": false}
			var rn3: W3DFx.HazardFx = dyn[id]["node"]
			rn3.position = Vector3(h.position.x / 16.0, 0.04, h.position.y / 16.0)
			rn3.update_fx(h.t, h.delay, h.life, h.tick, h.radius / 16.0, get_process_delta_time(), elev_at(h.position.x / 16.0, h.position.y / 16.0))
			var hp := h.position / 16.0
			var hr := h.radius / 16.0
			if h.t < h.delay:      # si carica: la luce cresce finche' scoppia
				magia.tieni("h%d" % id, hp, 1.0, h.col, 0.8 + 2.4 * h.t / maxf(h.delay, 0.01), hr + 3.5)
			elif h.tick > 0.0:
				magia.tieni("h%d" % id, hp, 1.0, h.col, 3.0, hr + 4.0)
			elif not bool(dyn[id]["struck"]):
				magia.lampo(hp, 2.0, h.col, 12.0, hr + 6.5, 0.45)
			if h.t >= h.delay and h.tick <= 0.0 and not bool(dyn[id]["struck"]):
				dyn[id]["struck"] = true
				gm.shake(clampf(h.radius / 20.0, 1.0, 3.5))
			dyn[id]["seen"] = lamp_t
		elif n is Hazard.Shock:
			var sh := n as Hazard.Shock
			if not dyn.has(id):
				var rmi := MeshInstance3D.new()
				rmi.mesh = _ring_mesh(sh.c)
				rmi.material_override = mat_chr
				rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				vp.add_child(rmi)
				dyn[id] = {"node": rmi, "model": false, "seen": 0.0, "last": Vector2.ZERO, "ph": 0.0, "flow": 0.0, "kind": "fxm", "src": weakref(n), "lp": sh.position, "imp": false}
				magia.lampo(sh.position / 16.0, 2.0, sh.c, 9.0, float(sh.r) / 16.0 + 5.5, 0.45)
			var rn4: Node3D = dyn[id]["node"]
			var kk := clampf(sh.tt / 0.36, 0.0, 1.0)
			var rr := float(sh.r) / 16.0 * (0.25 + 0.75 * (1.0 - pow(1.0 - kk, 2.0)))
			rn4.position = Vector3(sh.position.x / 16.0, 0.2, sh.position.y / 16.0)
			rn4.scale = Vector3(rr, 1.0, rr)
			dyn[id]["seen"] = lamp_t
		elif n is Line2D:
			var ln := n as Line2D
			if not dyn.has(id):
				var lmi := MeshInstance3D.new()
				lmi.mesh = _ribbon_mesh(ln)
				lmi.material_override = mat_chr
				lmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				vp.add_child(lmi)
				dyn[id] = {"node": lmi, "model": false, "seen": 0.0, "last": Vector2.ZERO, "ph": 0.0, "flow": 0.0, "kind": "fxm", "src": weakref(n), "lp": ln.position, "imp": false}
			var rn5: Node3D = dyn[id]["node"]
			rn5.position = Vector3(ln.position.x / 16.0, 0.85, ln.position.y / 16.0)
			rn5.scale = Vector3(ln.scale.x, 1.0, ln.scale.y)
			rn5.visible = ln.modulate.a > 0.5 or randf() < 0.55       # dissolvenza a scatti, come una scarica
			dyn[id]["seen"] = lamp_t
		elif n is Projectile or n is PArrow or n is Pickup:
			if not dyn.has(id):
				var pm := MeshInstance3D.new()
				var lcol: Variant = _light_proj_col(n)
				if lcol != null:
					pm.mesh = null
					pm.add_child(W3DFx.DartVisual.new(lcol as Color))
				else:
					pm.mesh = _proj_mesh(n)
				pm.material_override = mat_chr
				var sc := 1.0
				if n is Pickup:
					sc = 0.6
				pm.scale = Vector3.ONE * sc
				vp.add_child(pm)
				dyn[id] = {"node": pm, "model": false, "seen": 0.0, "last": Vector2.ZERO, "ph": 0.0, "flow": 0.0, "kind": "fxm", "src": weakref(n), "lp": (n as Node2D).position, "imp": not (n is Pickup)}
				if lcol != null:
					dyn[id]["trail"] = W3DFx.Trail.new(vp, lcol as Color)
					dyn[id]["luce"] = lcol
			var pn: Node3D = dyn[id]["node"]
			var n2 := n as Node2D
			pn.position = Vector3(n2.position.x / 16.0, 0.9, n2.position.y / 16.0)
			if n is PArrow and (n as PArrow).aimed3d:      # colpo in 3D: sale e scende davvero
				pn.position.y = (n as PArrow).height
				pn.rotation.x = (n as PArrow).pitch
			if n is Projectile or n is PArrow:
				pn.rotation.y = atan2(-(n as Node2D).transform.x.x, (n as Node2D).transform.x.y) if false else -n2.rotation - PI * 0.5
			else:
				pn.rotation.y += 0.2
				pn.position.y = 0.6 + sin(lamp_t * 6.0 + float(id % 7)) * 0.1
			if dyn[id].has("trail"):
				(dyn[id]["trail"] as W3DFx.Trail).push(pn.position)
				magia.tieni("p%d" % id, n2.position / 16.0, pn.position.y + 0.35, dyn[id]["luce"], 3.8, 8.0)
			dyn[id]["seen"] = lamp_t
			dyn[id]["lp"] = n2.position
		elif n is Label:
			_sync_popup(n as Label)


## scritte fluttuanti (danni, popup): restano le etichette 2D del gioco (stesso font nitido dell'interfaccia),
## ma vengono posizionate sullo schermo proiettando il punto del mondo 3D
var pop_layer: CanvasLayer
var pop_nodes: Dictionary = {}


func _sync_popup(lb: Label) -> void:
	if pop_layer == null:
		pop_layer = CanvasLayer.new()
		pop_layer.layer = 6
		add_child(pop_layer)
	var id := lb.get_instance_id()
	var ov: Label
	if pop_nodes.has(id):
		ov = pop_nodes[id]["l"]
	else:
		ov = Label.new()
		ov.text = lb.text
		ov.theme = lb.theme
		ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for th in ["font", "font_size", "font_color", "font_outline_color", "outline_size", "line_spacing"]:
			pass
		ov.add_theme_font_override("font", lb.get_theme_font("font"))
		ov.add_theme_font_size_override("font_size", lb.get_theme_font_size("font_size"))
		ov.add_theme_color_override("font_color", lb.get_theme_color("font_color"))
		ov.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		ov.add_theme_constant_override("outline_size", 2)
		ov.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pop_layer.add_child(ov)
		pop_nodes[id] = {"l": ov, "src": weakref(lb)}
	var wp := Vector3(lb.position.x / 16.0 + 0.5, 1.6 + elev_at(lb.position.x / 16.0, lb.position.y / 16.0), lb.position.y / 16.0)
	var sp: Vector2 = cam.unproject_position(wp)
	# lo schermo dei livelli canvas e' 480x270 (scala del contenuto), non la risoluzione del 3D
	var k := pop_layer.get_viewport().get_visible_rect().size / Vector2(vp.size)
	ov.position = (sp * k - ov.size * 0.5).floor()
	ov.modulate.a = lb.modulate.a
	ov.visible = not cam.is_position_behind(wp)


func _popups_cleanup() -> void:
	for id in pop_nodes.keys():
		var d: Dictionary = pop_nodes[id]
		var sr = (d["src"] as WeakRef).get_ref()
		if sr == null or not is_instance_valid(sr):
			(d["l"] as Label).queue_free()
			pop_nodes.erase(id)


func _sync_slash() -> void:
	var p: Player = gm.player
	if p.atk_t > 0.0 and prev_atk <= 0.0 and p.atk_dur > 0.0:
		if not bool(Rpg.FAM[p.weapon()["f"]]["ranged"]):
			var reach := p.cur_reach / 16.0
			var arc := p.cur_arc
			var yaw := atan2(-p.face.x, -p.face.y)
			var sweep := maxf(0.2, arc * 0.9 - 0.2)
			for q in 2:
				var mi := MeshInstance3D.new()
				mi.mesh = crescent
				mi.material_override = mat_chr
				var sc := reach * (1.0 if q == 0 else 0.82)
				mi.scale = Vector3(sc, 1.0, sc)
				mi.position = Vector3(p.position.x / 16.0, 0.0, p.position.y / 16.0)
				mi.rotation.y = yaw - sweep
				vp.add_child(mi)
				var tw := create_tween()
				tw.tween_interval(0.0 if q == 0 else 0.04)
				tw.tween_property(mi, "rotation:y", yaw + sweep, 0.16)
				tw.parallel().tween_property(mi, "scale", Vector3(sc * 1.1, 0.0, sc * 1.1), 0.18)
				tw.tween_callback(mi.queue_free)
	prev_atk = p.atk_t


# ------------------------------------------------------------------ ciclo principale
## oggetti costruiti con le stesse funzioni del motore 3D originale (stesso stile del mondo che piaceva)
func _base_prop(kind: String, tw: float, th: float, sd: int) -> ArrayMesh:
	var o := W3DBuilder.new()
	var r := RandomNumberGenerator.new()
	r.seed = sd
	o.rn.seed = sd
	o.sat = 1.55
	o.con = 1.45
	o.auto_mat = true
	var cols: Array = []
	var lamps: Array = []
	var z := Vector2.ZERO
	var sx := 1.0
	var sz2 := 1.0
	if kind.begins_with("roof_") or kind.begins_with("chapel_top") or kind.begins_with("smithy_top") or kind.begins_with("archive_top") 			or kind.begins_with("sanatorium_top") or kind.begins_with("mill_top") or kind.begins_with("cathedral_top"):
		_house(o, z, 0.0, r, cols, lamps)
		sx = tw / 4.5
		sz2 = th / 5.1
		if kind.begins_with("cathedral_top"):
			for q in 2:
				o.box(Transform3D(Basis.IDENTITY, Vector3((q * 2 - 1) * 2.2, 3.4, 2.6)), Vector3(1.2, 6.8, 1.2), Color(0.2, 0.19, 0.22), 0.1, 0)
				o.cyl(Transform3D(Basis.IDENTITY, Vector3((q * 2 - 1) * 2.2, 6.8, 2.6)), 0.9, 0.0, 2.2, 4, Color(0.12, 0.11, 0.14), 0.1)
	elif kind.begins_with("top_dead") or kind.begins_with("top_sick") or kind.begins_with("tbig_"):
		_dead_tree(o, z, r, cols)
		if kind.begins_with("tbig_"):
			sx = 1.35
			sz2 = 1.35
	elif kind.begins_with("barrel"):
		_barrel(o, z, r, cols)
	elif kind.begins_with("crate"):
		_crate(o, z, r, cols)
	elif kind.begins_with("hay_top"):
		_hay(o, z, r, cols)
	elif kind.begins_with("woodpile"):
		_woodpile(o, z, 0.0, r, cols)
	elif kind.begins_with("cart_top"):
		_cart(o, z, 0.0, r, cols)
	elif kind.begins_with("well_top"):
		_well(o, z, r, cols)
	elif kind.begins_with("lamp_top"):
		_lamp_post(o, z, lamps, cols)
	elif kind.begins_with("bonfire"):
		_pyre(o, z, r, cols, lamps)
	elif kind.begins_with("signpost"):
		_sign(o, z, 0.0, r, cols)
	elif kind.begins_with("bush_"):
		_bush(o, z, r, cols)
	elif kind.begins_with("log_top"):
		_fallen_log(o, z, r)
	elif kind.begins_with("ruin_tower"):
		_ruin(o, z, r, cols)
	elif kind.begins_with("mausoleum_top"):
		_mausoleum(o, z, 0.0, r, cols, lamps)
	elif kind.begins_with("grave_"):
		_grave_item(o, z, r, cols, lamps)
	else:
		return null
	if o.v.size() == 0:
		return null
	if sx != 1.0 or sz2 != 1.0:
		o.scale_xz(sx, sz2)
	return o.mesh()


# ------------------------------------------------------------------ mondo aperto: blocchi da 16x16 creati attorno al giocatore
const WSC := 16
var world_on := false
var world_zoom_far := false


func toggle_world_zoom() -> void:
	world_zoom_far = not world_zoom_far
	gm.say("VISUALE AMPIA" if world_zoom_far else "VISUALE VICINA")


## ------------------------------------------------------------------ quote del terreno
## Il suolo ha vere altezze: ogni bioma ha una quota di base (il cimitero e' su una collina, la cattedrale su un altopiano...), sfumata
## fra una regione e l'altra, con ondulazioni; piatta (a quota fissa) per villaggi e ingressi, scavata a valle lungo i fiumi.
## La mappa delle quote va alla GPU: lo shader solleva ogni vertice (terreno, case, alberi, personaggi) in base alla sua posizione.
const ELEV_BASE := [0.0, 1.6, 1.0, 0.0, 2.0, 5.0, 1.0]       # quota di base di ogni regione (sfumata)
const ELEV_ROUGH := [1.6, 7.5, 8.0, 0.8, 9.0, 17.0, 10.0]     # altezza dei rilievi (colline) di ogni regione
const EG := 8                      # passo della griglia grossa (celle)
const ET := 4                      # passo dei texel della mappa delle quote (celle)
var elev := PackedFloat32Array()
var elev_tw := 0
var elev_th := 0
var elev_ok := false
var elev_barn := Vector2(-1, -1)
var mega_reach: Dictionary = {}      # posizione della grande struttura -> fin dove arriva davvero
var elev_seed := -1
var elev_tex: ImageTexture
var g_w := 0
var g_h := 0
var g_base := PackedFloat32Array()
var g_rough := PackedFloat32Array()
var g_river := PackedFloat32Array()
var g_coast := PackedFloat32Array()
var elev_sites: Array = []
var n_elev := FastNoiseLite.new()


func _blur_grid(src: PackedFloat32Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(src.size())
	for j in g_h:
		for i in g_w:
			var s := 0.0
			var wsum := 0.0
			for dj in range(-1, 2):
				for di in range(-1, 2):
					var qi := i + di
					var qj := j + dj
					if qi < 0 or qj < 0 or qi >= g_w or qj >= g_h:
						continue
					var wt := (2.0 - absf(di)) * (2.0 - absf(dj))
					s += src[qj * g_w + qi] * wt
					wsum += wt
			out[j * g_w + i] = s / wsum
	return out


func _gs(arr: PackedFloat32Array, cx: float, cz: float) -> float:
	var fx := clampf(cx / EG, 0.0, g_w - 1.001)
	var fz := clampf(cz / EG, 0.0, g_h - 1.001)
	var i0 := floori(fx)
	var j0 := floori(fz)
	var tx := smoothstep(0.0, 1.0, fx - i0)
	var tz := smoothstep(0.0, 1.0, fz - j0)
	var a := lerpf(arr[j0 * g_w + i0], arr[j0 * g_w + i0 + 1], tx)
	var b := lerpf(arr[(j0 + 1) * g_w + i0], arr[(j0 + 1) * g_w + i0 + 1], tx)
	return lerpf(a, b, tz)


func _elev_flatten_h(cx: float, cz: float) -> float:
	var rough := _gs(g_rough, cx, cz)
	# colline: cupole dove il rumore e' alto (a bassa frequenza: 25-40 celle di diametro), pianura altrove
	var shape := smoothstep(-0.05, 0.7, n_elev.get_noise_2d(cx, cz))
	var h := _gs(g_base, cx, cz) + shape * rough
	h *= _gs(g_river, cx, cz) * _gs(g_coast, cx, cz)
	return h


func _elev_build() -> void:
	if elev_ok and elev_seed == int(gm.world_seed):
		return
	var t0 := Time.get_ticks_msec()
	var W := Game.MW
	var H := Game.MH
	g_w = ceili(float(W) / EG) + 2
	g_h = ceili(float(H) / EG) + 2
	g_base.resize(g_w * g_h)
	g_rough.resize(g_w * g_h)
	g_river.resize(g_w * g_h)
	g_coast.resize(g_w * g_h)
	n_elev.seed = int(gm.world_seed) + 77
	n_elev.frequency = 0.03
	n_elev.fractal_octaves = 2
	n_elev.fractal_gain = 0.4
	# fiumi: la valle segue il corso vero (gm.river_courses, dalla scena fiumi.tscn): distanza fino a 24 celle, per tratti
	var dmap := PackedFloat32Array()
	dmap.resize(g_w * g_h)
	dmap.fill(999.0)
	for cr: Array in gm.river_courses:
		var cp: PackedVector2Array = cr[0]
		var k := 0
		while k < cp.size() - 1:
			var a: Vector2 = cp[k]
			var k2 := mini(k + 6, cp.size() - 1)
			var bb: Vector2 = cp[k2]
			var ab := bb - a
			var i0 := maxi(floori((minf(a.x, bb.x) - 24.0) / EG), 0)
			var i1 := mini(ceili((maxf(a.x, bb.x) + 24.0) / EG), g_w - 1)
			var j0 := maxi(floori((minf(a.y, bb.y) - 24.0) / EG), 0)
			var j1 := mini(ceili((maxf(a.y, bb.y) + 24.0) / EG), g_h - 1)
			for j in range(j0, j1 + 1):
				for i in range(i0, i1 + 1):
					var p := Vector2(i * EG, j * EG)
					var tt := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
					dmap[j * g_w + i] = minf(dmap[j * g_w + i], p.distance_to(a + ab * tt))
			k = k2
	for j in g_h:
		for i in g_w:
			var cx := i * EG
			var cz := j * EG
			var b := clampi(gm.biome_at(mini(cx, W - 1), mini(cz, H - 1)), 0, ELEV_BASE.size() - 1)
			g_base[j * g_w + i] = ELEV_BASE[b]
			g_rough[j * g_w + i] = ELEV_ROUGH[b]
			# fiumi: a valle (quota 0) con sponde che salgono dolcemente
			g_river[j * g_w + i] = smoothstep(8.0, 24.0, dmap[j * g_w + i])
			# costa: l'isola scende a livello del mare
			var nxc := (cx - 480.0) / 538.0
			var nyc := (cz - 352.0) / 397.0
			g_coast[j * g_w + i] = 1.0 - smoothstep(0.78, 0.93, sqrt(nxc * nxc + nyc * nyc))
	for pass_i in 2:
		g_base = _blur_grid(g_base)
		g_rough = _blur_grid(g_rough)
	g_river = _blur_grid(g_river)
	elev_sites.clear()
	for site: Array in WorldPlan.terraces(gm):
		_add_site(site)
	elev_tw = ceili(float(W) / ET)
	elev_th = ceili(float(H) / ET)
	elev.resize(elev_tw * elev_th)
	for tj in elev_th:
		for ti in elev_tw:
			var cx2 := (ti + 0.5) * ET
			var cz2 := (tj + 0.5) * ET
			elev[tj * elev_tw + ti] = _elev_flatten_h(cx2, cz2)
	for st: Array in elev_sites:
		_blend_site(st)
	_level_sites(Rect2i(0, 0, elev_tw, elev_th))
	elev_barn = gm.barn_pos
	if gm.barn_pos.x >= 0.0:
		_add_barn_site()
	rilievi_fatti = false
	if world_off != Vector2.ZERO:
		_rilievi_applica()
	_elev_upload()
	elev_ok = true
	elev_seed = int(gm.world_seed)
	var mx := -99.0
	var mn := 99.0
	for hv in elev:
		mx = maxf(mx, hv)
		mn = minf(mn, hv)
	print("QUOTE: mappa %dx%d, quota %.2f..%.2f, calcolata in %d ms" % [elev_tw, elev_th, mn, mx, Time.get_ticks_msec() - t0])


## due terrazzamenti che si toccano stanno alla stessa quota
func _add_site(site: Array) -> void:
	var sc: Vector2 = site[0]
	var level := _elev_flatten_h(sc.x, sc.y)
	for st in elev_sites:
		if sc.distance_to(st[0]) < float(site[1]) + float(st[1]):
			level = st[3]
			break
	elev_sites.append([sc, float(site[1]), float(site[2]), level])


## i texel della mappa delle quote che un cerchio puo' toccare
func _site_texels(centre: Vector2, radius: float) -> Rect2i:
	var lo := Vector2i(((centre - Vector2(radius, radius)) / ET).floor())
	var hi := Vector2i(((centre + Vector2(radius, radius)) / ET).ceil())
	return Rect2i(lo, hi - lo + Vector2i.ONE).intersection(Rect2i(0, 0, elev_tw, elev_th))


func _blend_site(st: Array) -> void:
	var centre: Vector2 = st[0]
	var box := _site_texels(centre, st[2])
	for tj in range(box.position.y, box.end.y):
		for ti in range(box.position.x, box.end.x):
			var d := Vector2((ti + 0.5) * ET, (tj + 0.5) * ET).distance_to(centre)
			var f := 1.0 - smoothstep(float(st[1]), float(st[2]), d)
			if f > 0.0:
				elev[tj * elev_tw + ti] = lerpf(elev[tj * elev_tw + ti], float(st[3]), f)


## dentro un terrazzamento il piano e' esatto: il raccordo di un vicino non lo inclina (fra due vale il primo)
func _level_sites(within: Rect2i) -> void:
	for n in range(elev_sites.size() - 1, -1, -1):
		var st: Array = elev_sites[n]
		var centre: Vector2 = st[0]
		var box := _site_texels(centre, st[1]).intersection(within)
		for tj in range(box.position.y, box.end.y):
			for ti in range(box.position.x, box.end.x):
				if Vector2((ti + 0.5) * ET, (tj + 0.5) * ET).distance_to(centre) <= float(st[1]):
					elev[tj * elev_tw + ti] = float(st[3])


## anche il fienile sta in piano; il suo posto si sceglie dopo: si ritocca solo quella zona
func _add_barn_site() -> void:
	_add_site([gm.barn_pos, 12.0, 24.0])
	_blend_site(elev_sites[elev_sites.size() - 1])
	_level_sites(_site_texels(gm.barn_pos, 24.0))


## RILIEVI (5 dic): scenes/mondo/rilievi.tscn, ritocchi del terreno messi in Godot nelle coordinate dei blocchi del mondo.
## Ogni Marker3D visibile e' un ritocco; il raggio e' la sua "Gizmo Extents" (celle) e la meta dice cosa fa:
##   modo = "spiana" (default): il terreno va alla quota del nodo (la sua y)
##   modo = "alza": alza (o abbassa, se negativo) il terreno di meta "di"
##   bordo = celle di raccordo oltre il raggio (default meta' del raggio)
const RILIEVI_FILE := "res://scenes/mondo/rilievi.tscn"
var rilievi_fatti := false


func _rilievi_applica() -> void:
	if rilievi_fatti or not ResourceLoader.exists(RILIEVI_FILE):
		return
	rilievi_fatti = true
	var ps := ResourceLoader.load(RILIEVI_FILE) as PackedScene
	if ps == null:
		return
	var root := ps.instantiate()
	var n := 0
	for ch in root.get_children():
		if not (ch is Marker3D) or not (ch as Node3D).visible:
			continue
		var mk := ch as Marker3D
		var c := Vector2(mk.position.x, mk.position.z) + world_off
		var raggio := maxf(mk.gizmo_extents, 0.5)
		var bordo := float(mk.get_meta("bordo", raggio * 0.5))
		var alza := str(mk.get_meta("modo", "spiana")) == "alza"
		var di := float(mk.get_meta("di", 0.0))
		var box := _site_texels(c, raggio + bordo)
		for tj in range(box.position.y, box.end.y):
			for ti in range(box.position.x, box.end.x):
				var d := Vector2((ti + 0.5) * ET, (tj + 0.5) * ET).distance_to(c)
				var f := 1.0 - smoothstep(raggio, raggio + maxf(bordo, 0.01), d)
				if f <= 0.0:
					continue
				var h := elev[tj * elev_tw + ti]
				elev[tj * elev_tw + ti] = maxf(0.0, h + di * f) if alza else lerpf(h, mk.position.y, f)
		n += 1
	root.free()
	print("QUOTE: rilievi da Godot=", n)


## prove: il 3D dell'area (arredi registrati e vertici), senza le modifiche F12
func _firma_3d(a: String) -> String:
	ed_area_key = a
	ed_adds = []
	ed_erase = []
	ed_hide = []
	ed_props = []
	ed_hide_sync()
	_rebuild_static()
	var ks: Array = []
	for g: Array in reg_static:
		if str(g[0]).begins_with("dec:"):
			ks.append("%s@%.2f,%.2f" % [g[0], (g[1] as Vector2).x, (g[1] as Vector2).y])
	ks.sort()
	if OS.get_cmdline_user_args().has("--firmadbg"):
		print("DBGK ", a, " ", ks)
	var nv := 0
	for c in static_root.get_children():
		if c is MeshInstance3D and not c.is_queued_for_deletion():
			nv += (c as MeshInstance3D).mesh.get_faces().size()
	var nb := 0
	for c in gm.block:
		nb += 1
	ed_area_key = ""
	return "3d:%d:%d:%d" % [hash(ks), nv, nb]


## prova --casestrada: genera tutta la mappa ed elenca gli edifici che stanno sulla strada disegnata
func _case_sulla_strada() -> void:
	for cy in ceili(float(Game.MH) / gm.CH) + 1:
		for cx in ceili(float(Game.MW) / gm.CH) + 1:
			gm.gen_chunk(cx, cy)
	for cy in ceili(float(Game.MH) / gm.CH):
		for cx in ceili(float(Game.MW) / gm.CH):
			gm.finalize_chunk(Vector2i(cx, cy))
	_index_landmarks()
	var tutti := 0
	var male := 0
	for e: Dictionary in gm.landmarks:
		if e["ghost"] or not W3DLandmarks._starts(str(e["n"]), W3DLandmarks.DOORED):
			continue
		tutti += 1
		var dentro := _nella_strada(e)
		if dentro > 0.0:
			male += 1
			print("SULLA STRADA %s cella %s ingombro %s di %.1f" % [e["n"], e["c"], e["f"], dentro])
	print("CASE E STRADE: edifici %d, sulla strada %d" % [tutti, male])
	for arg in OS.get_cmdline_user_args():      # --pianta=x,y: la zona vista dall'alto (# edificio, o strada, + asse)
		if arg.begins_with("--pianta="):
			var q := arg.trim_prefix("--pianta=").split(",")
			_pianta(Vector2i(int(q[0]), int(q[1])))


func _pianta(centro: Vector2i) -> void:
	var case_ := {}
	for e: Dictionary in gm.landmarks:
		if not e["ghost"] and W3DLandmarks._starts(str(e["n"]), W3DLandmarks.DOORED):
			for y in (e["f"] as Vector2i).y:
				for x in (e["f"] as Vector2i).x:
					case_[(e["c"] as Vector2i) + Vector2i(x, y)] = true
	for y in range(centro.y - 18, centro.y + 19):
		var riga := "PIANTA %d " % y
		for x in range(centro.x - 40, centro.x + 41):
			var c := Vector2i(x, y)
			var d := _game_road_dist(Vector2(c) + Vector2(0.5, 0.5) - world_off)
			riga += "#" if case_.has(c) else ("+" if d < -0.7 else ("o" if d < 0.0 else ("~" if gm.water[gm.idx(c)] == 1 else ".")))
		print(riga)


## di quanto la strada disegnata entra nell'edificio (celle; 0 = non lo tocca)
func _nella_strada(e: Dictionary) -> float:
	var r := Rect2(Vector2(e["c"] as Vector2i), Vector2(e["f"] as Vector2i)).grow(-0.25)
	var minimo := 0.0
	var nx := ceili(r.size.x * 2.0)
	var ny := ceili(r.size.y * 2.0)
	for y in ny + 1:
		for x in nx + 1:
			minimo = minf(minimo, _game_road_dist(r.position + r.size * Vector2(float(x) / nx, float(y) / ny) - world_off))
	return -minimo


## per la VISTA DEL MONDO nell'editor (scripts/vista_mondo.gd): colori della mappa di tutte le celle, quote, world_off.
## Solo un riferimento: si riscrive ogni volta con --scrivifiumi, il gioco non lo legge
func _scrivi_terreno_vista() -> void:
	var t0 := Time.get_ticks_msec()
	# prima la logica completa ogni zona, o biomi e costa restano a rettangoli dove l'eroe non e' passato
	for cy in ceili(float(Game.MH) / gm.CH) + 1:
		for cx in ceili(float(Game.MW) / gm.CH) + 1:
			gm.gen_chunk(cx, cy)
	for cy in ceili(float(Game.MH) / gm.CH):
		for cx in ceili(float(Game.MW) / gm.CH):
			gm.finalize_chunk(Vector2i(cx, cy))
	# strade e selciato di tutto il mondo, come nel gioco (la mappa che il suolo 3D legge per pixel)
	if gmap_img == null:
		_gmap_init()
	for kz in range(floori(-world_off.y / CHS) - 1, ceili((Game.MH - world_off.y) / CHS) + 1):
		for kx in range(floori(-world_off.x / CHS) - 1, ceili((Game.MW - world_off.x) / CHS) + 1):
			var x0 := float(kx * CHS)
			var z0 := float(kz * CHS)
			var sub: Array = []
			for i in segs_a.size():
				var a := segs_a[i]
				var b := segs_b[i]
				if maxf(a.x, b.x) < x0 - 12.0 or minf(a.x, b.x) > x0 + CHS + 12.0 or maxf(a.y, b.y) < z0 - 12.0 or minf(a.y, b.y) > z0 + CHS + 12.0:
					continue
				sub.append([a, b - a, segs_w[i]])
			_gmap_fill({"x0": x0, "z0": z0, "sub": sub})
	ResourceSaver.save(gmap_img.duplicate(), ProjectSettings.globalize_path("res://scenes/mondo/terreno_strade.res"))
	ResourceSaver.save(nmap_img.duplicate(), ProjectSettings.globalize_path("res://scenes/mondo/terreno_suolo.res"))
	if elev_tw > 0:
		var q := Image.create_from_data(elev_tw, elev_th, false, Image.FORMAT_RF, elev.to_byte_array())
		ResourceSaver.save(q, ProjectSettings.globalize_path("res://scenes/mondo/terreno_quote.res"))
	var f := FileAccess.open("res://scenes/mondo/terreno_info.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"off": [world_off.x, world_off.y], "mw": Game.MW, "mh": Game.MH, "et": ET}))
	f.close()
	print("TERRENO per la vista scritto ", Game.MW, "x", Game.MH, " in ", Time.get_ticks_msec() - t0, " ms")


## --cuociaree: ogni dungeon e ogni interno del mondo (porte della logica e case dei blocchi) diventa una scena in scenes/aree/
func _cuoci_aree() -> void:
	var t0 := Time.get_ticks_msec()
	var nx := ceili(float(Game.MW) / gm.CH)
	var ny := ceili(float(Game.MH) / gm.CH)
	for cy in ny + 1:
		for cx in nx + 1:
			gm.gen_chunk(cx, cy)
	for cy in ny:
		for cx in nx:
			gm.finalize_chunk(Vector2i(cx, cy))
	var aree := {}
	for a in gm.DUNS:
		aree[str(a)] = true
	for d: Dictionary in gm.doors:
		if str(d["dest"]).begins_with("int|"):
			aree[str(d["dest"])] = true
	for d: Dictionary in gm.map_doors:
		if str(d.get("dest", "")).begins_with("int|"):
			aree[str(d["dest"])] = true
	# le case dei blocchi: la meta "porta" e' il punto da cui prende il nome l'interno
	var rx := RegEx.create_from_string("metadata/porta = Vector2\\(([-0-9.e]+), ([-0-9.e]+)\\)")
	var dir := DirAccess.open("res://scenes/mondo/blocchi")
	if dir != null:
		for f in dir.get_files():
			if not f.ends_with(".tscn"):
				continue
			var txt := FileAccess.get_file_as_string("res://scenes/mondo/blocchi/" + f)
			for m in rx.search_all(txt):
				var og := Vector2(float(m.get_string(1)), float(m.get_string(2))) + world_off
				aree["int|house|%d|%d" % [roundi(og.x), roundi(og.y)]] = true
	# persist pulito: niente oggetti rotti, scrigni aperti o fuochi accesi del giocatore nelle scene
	var salva := {}
	for k in ["broken", "opened", "fires", "bosses"]:
		salva[k] = gm.persist.get(k, {})
		gm.persist[k] = {}
	var scritte := 0
	var nomi: Array = aree.keys()
	nomi.sort()
	if OS.get_cmdline_user_args().has("--areeconfronto"):
		for ua in OS.get_cmdline_user_args():
			if ua.begins_with("--soloarea="):
				nomi = [ua.substr(11)]
		var diversi := 0
		for a: String in nomi:
			gm.aree_spente = true
			gm.build_area(a)
			var f1: String = gm.area_firma() + "|" + _firma_3d(a)
			gm.aree_spente = false
			gm.build_area(a)
			var f2: String = gm.area_firma() + "|" + _firma_3d(a)
			if f1 != f2:
				diversi += 1
				print("AREA DIVERSA ", a, "
  gen=", f1, "
  scn=", f2)
		print("AREE confronto: ", nomi.size(), " diverse=", diversi)
		nomi = []
	for a: String in nomi:
		if ResourceLoader.exists(gm.area_file(a)):
			continue
		gm.build_area(a)
		# il 3D dell'area senza le modifiche F12 (restano nel json e si applicano sopra la scena)
		ed_area_key = a
		ed_adds = []
		ed_erase = []
		ed_hide = []
		ed_props = []
		ed_hide_sync()
		_rebuild_static()
		var arredi: Array = []
		for g: Array in reg_static:
			if str(g[0]).begins_with("dec:") and str(g[0]) != "dec:torch":
				arredi.append(g)
		var temi: Array = []
		for ri in gm.rooms.size():
			temi.append(int(room_theme.get(ri, 4)))
		if gm.area_scrivi(a, arredi, temi):
			scritte += 1
	for k in salva:
		gm.persist[k] = salva[k]
	ed_area_key = ""
	print("AREE trovate=%d scritte=%d in %d ms" % [aree.size(), scritte, Time.get_ticks_msec() - t0])


## scrive (se mancano) scenes/mondo/fiumi.tscn dal corso attuale dei fiumi e il modello vuoto di scenes/mondo/rilievi.tscn.
## Le radici sono spostate di -world_off: aperte in Godot accanto ai blocchi del mondo, combaciano
func _scrivi_fiumi_e_rilievi() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/mondo"))
	_scrivi_terreno_vista()
	if not ResourceLoader.exists(gm.FIUMI_FILE):
		var root := Node3D.new()
		root.name = "Fiumi"
		root.position = Vector3(-world_off.x, 0.0, -world_off.y)
		root.set_meta("nota", "Un Path3D per fiume, punti in celle della mappa. Tilt di un punto = raggio dell'acqua (celle). Spostando i punti cambia dove scorre l'acqua: gli oggetti dei blocchi non si spostano da soli.")
		var n := 0
		for cr: Array in gm.river_courses:
			var pts: PackedVector2Array = cr[0]
			var rs: PackedFloat32Array = cr[1]
			var cv := Curve3D.new()
			cv.bake_interval = 1.0
			var k := 0
			while k < pts.size():
				cv.add_point(Vector3(pts[k].x, 0.0, pts[k].y))
				cv.set_point_tilt(cv.point_count - 1, rs[k])
				if k == pts.size() - 1:
					break
				k = mini(k + 4, pts.size() - 1)
			n += 1
			var pt := Path3D.new()
			pt.name = "Fiume%d" % n
			pt.curve = cv
			root.add_child(pt)
			pt.owner = root
		var ps := PackedScene.new()
		if ps.pack(root) == OK:
			ResourceSaver.save(ps, ProjectSettings.globalize_path(gm.FIUMI_FILE))
		root.free()
		print("FIUMI scritti=", n)
	if not ResourceLoader.exists(gm.STRADE_FILE):
		var r3 := Node3D.new()
		r3.name = "Strade"
		r3.position = Vector3(-world_off.x, 0.0, -world_off.y)
		r3.set_meta("nota", "Un Path3D per strada (gruppo road_paths: vie principali con id numero, collegamenti ai luoghi con id testo; gruppo trails: sentieri verso gli ingressi). Punti in celle della mappa. Sposta i punti per cambiare il tracciato, nascondi o cancella per toglierla, aggiungi un Path3D per una strada nuova. Non cambiare le meta id, gruppo, orig.")
		var ids: Array = []
		var rows: Array = []
		for id in gm.road_paths:
			rows.append(["road_paths", id, gm.road_paths[id]])
		for ti in gm.trails.size():
			rows.append(["trails", ti, gm.trails[ti]])
		for row: Array in rows:
			var cells: Array = row[2]
			if cells.size() < 2:
				continue
			var pts := _rdp(cells, 0.75)
			var cv := Curve3D.new()
			var orig := PackedVector2Array()
			for q: Vector2 in pts:
				cv.add_point(Vector3(q.x, 0.0, q.y))
				orig.append(q)
			var pt := Path3D.new()
			pt.name = ("%s_%s" % [row[0], str(row[1])]).replace(":", "_").replace("/", "_")
			pt.curve = cv
			pt.set_meta("gruppo", row[0])
			pt.set_meta("id", row[1])
			pt.set_meta("orig", orig)
			r3.add_child(pt)
			pt.owner = r3
			ids.append("%s|%s" % [row[0], str(row[1])])
		r3.set_meta("ids", ids)
		var ps3 := PackedScene.new()
		if ps3.pack(r3) == OK:
			ResourceSaver.save(ps3, ProjectSettings.globalize_path(gm.STRADE_FILE))
		r3.free()
		print("STRADE scritte=", ids.size())
	if not ResourceLoader.exists(gm.LUOGHI_FILE):
		var r4 := Node3D.new()
		r4.name = "Luoghi"
		r4.position = Vector3(-world_off.x, 0.0, -world_off.y)
		r4.set_meta("nota", "Un Marker3D per luogo d'interesse, in celle della mappa. Sposta, nascondi, o duplica e cambia tpl (togliendo id) per aggiungerne uno. tpl validi: vedi data dei luoghi (PoiData).")
		var ids: Array = []
		for po: Dictionary in gm.pois:
			var mk := Marker3D.new()
			mk.name = str(po["n"]).capitalize().replace(" ", "")
			mk.position = Vector3((po["cell"] as Vector2i).x, 0.0, (po["cell"] as Vector2i).y)
			mk.gizmo_extents = 6.0
			mk.set_meta("id", int(po["id"]))
			mk.set_meta("tpl", str(po["tpl"]))
			r4.add_child(mk, true)
			mk.owner = r4
			ids.append(int(po["id"]))
		r4.set_meta("ids", ids)
		var ps4 := PackedScene.new()
		if ps4.pack(r4) == OK:
			ResourceSaver.save(ps4, ProjectSettings.globalize_path(gm.LUOGHI_FILE))
		r4.free()
		print("LUOGHI scritti=", ids.size())
	if not ResourceLoader.exists(gm.NEMICI_FILE):
		var nx := ceili(float(Game.MW) / gm.CH)
		var ny := ceili(float(Game.MH) / gm.CH)
		for cy in ny + 1:
			for cx in nx + 1:
				gm.gen_chunk(cx, cy)
		for cy in ny:
			for cx in nx:
				gm.finalize_chunk(Vector2i(cx, cy))
		var r5 := Node3D.new()
		r5.name = "Nemici"
		r5.position = Vector3(-world_off.x, 0.0, -world_off.y)
		r5.set_meta("nota", "Un Marker3D per nemico (celle della mappa), meta k (tipo), mult (forza), elite, tint. I gruppi sono le zone della logica, solo per ordine: un nemico spostato vale dove sta.")
		var gruppi := {}
		var n5 := 0
		for e: Dictionary in gm.spawns:
			if not e.has("fz"):
				continue
			var kz: Vector2i = e["fz"]
			if not gruppi.has(kz):
				var g := Node3D.new()
				g.name = "zona_%d_%d" % [kz.x, kz.y]
				r5.add_child(g)
				g.owner = r5
				gruppi[kz] = g
			var mk := Marker3D.new()
			mk.name = str(e["k"])
			mk.position = Vector3((e["pos"] as Vector2).x / Game.TS, 0.0, (e["pos"] as Vector2).y / Game.TS)
			mk.set_meta("k", str(e["k"]))
			mk.set_meta("mult", float(e["mult"]))
			if bool(e["elite"]):
				mk.set_meta("elite", true)
			if e["tint"] != Color.WHITE:
				mk.set_meta("tint", e["tint"])
			(gruppi[kz] as Node3D).add_child(mk, true)
			mk.owner = r5
			n5 += 1
		var ps5 := PackedScene.new()
		if ps5.pack(r5) == OK:
			ResourceSaver.save(ps5, ProjectSettings.globalize_path(gm.NEMICI_FILE))
		r5.free()
		print("NEMICI scritti=", n5)
	if not ResourceLoader.exists(VIE_FILE):
		var r6 := Node3D.new()
		r6.name = "ViaDelVillaggio"
		r6.set_meta("nota", "Le vie del villaggio del motore 3D (coordinate del mondo 3D, come i blocchi). Un Path3D per via; meta larghezza = mezza larghezza. Spostare i punti sposta la via (le case dei blocchi restano dove sono).")
		var n6 := 0
		for pl: Array in vie_poly:
			var cv := Curve3D.new()
			for q: Vector2 in pl[0]:
				cv.add_point(Vector3(q.x, 0.0, q.y))
			var pt := Path3D.new()
			n6 += 1
			pt.name = "Via%d" % n6
			pt.curve = cv
			pt.set_meta("larghezza", float(pl[1]))
			r6.add_child(pt)
			pt.owner = r6
		var ps6 := PackedScene.new()
		if ps6.pack(r6) == OK:
			ResourceSaver.save(ps6, ProjectSettings.globalize_path(VIE_FILE))
		r6.free()
		print("VIE del villaggio scritte=", n6)
	if not ResourceLoader.exists(RILIEVI_FILE):
		var r2 := Node3D.new()
		r2.name = "Rilievi"
		r2.set_meta("nota", "Ogni Marker3D visibile ritocca il terreno. Raggio = Gizmo Extents. meta modo: spiana (alla y del nodo) o alza (di meta 'di'). meta bordo: raccordo. Questi due esempi sono nascosti.")
		for e in [["EsempioSpiana", "spiana", 0.0], ["EsempioAlza", "alza", 3.0]]:
			var mk := Marker3D.new()
			mk.name = e[0]
			mk.gizmo_extents = 8.0
			mk.position = Vector3(-30.0 if e[1] == "spiana" else -10.0, 1.0, 10.0)
			mk.visible = false
			mk.set_meta("modo", e[1])
			mk.set_meta("bordo", 4.0)
			if e[1] == "alza":
				mk.set_meta("di", e[2])
			r2.add_child(mk)
			mk.owner = r2
		var ps2 := PackedScene.new()
		if ps2.pack(r2) == OK:
			ResourceSaver.save(ps2, ProjectSettings.globalize_path(RILIEVI_FILE))
		r2.free()
		print("RILIEVI modello scritto")


## semplifica un tracciato di celle (Ramer-Douglas-Peucker): i punti che restano sono celle del tracciato
static func _rdp(cells: Array, tol: float) -> Array:
	var pts: Array = []
	for c: Vector2i in cells:
		pts.append(Vector2(c))
	var keep := PackedByteArray()
	keep.resize(pts.size())
	keep.fill(0)
	keep[0] = 1
	keep[pts.size() - 1] = 1
	var stack: Array = [[0, pts.size() - 1]]
	while not stack.is_empty():
		var seg: Array = stack.pop_back()
		var a: int = seg[0]
		var b: int = seg[1]
		var best := -1
		var bd := tol
		for i in range(a + 1, b):
			var d := Geometry2D.get_closest_point_to_segment(pts[i], pts[a], pts[b]).distance_to(pts[i])
			if d > bd:
				bd = d
				best = i
		if best >= 0:
			keep[best] = 1
			stack.append([a, best])
			stack.append([best, b])
	var out: Array = []
	for i in pts.size():
		if keep[i] == 1:
			out.append(pts[i])
	return out


func _elev_upload() -> void:
	var img := Image.create_from_data(elev_tw, elev_th, false, Image.FORMAT_RF, elev.to_byte_array())
	img.convert(Image.FORMAT_RH)
	elev_tex = ImageTexture.create_from_image(img)
	RenderingServer.global_shader_parameter_set("w3d_elev", elev_tex)


## accende/spegne le quote negli shader (spente negli interni)
func _elev_set(on: bool) -> void:
	var s := 1.0 if (on and elev_ok) else 0.0
	RenderingServer.global_shader_parameter_set("w3d_elev_info", Vector4(1.0 / maxf(elev_tw * ET, 1.0), 1.0 / maxf(elev_th * ET, 1.0), s, 0.0))


## quota del terreno nel punto (coordinate in celle; 0 negli interni)
func elev_at(cx: float, cz: float) -> float:
	if not elev_ok or not world_on:
		return 0.0
	var h := _elev_raw(cx, cz)
	if gm.world_has_rito:      # la scalinata della collina del rito si sale davvero: la quota non e' quella del suolo piatto
		var q := W3DLandmarks.rito_quota(cx - rito_c.x, cz - rito_c.y)
		if q > 0.0:      # la scena sta sopra il terreno, che li' non e' a zero: senza sommarlo si camminava dentro la pietra
			h += q
	return h


## la cima della collina del rito in coordinate di cella (quelle di elev_at)
var _rito_c := Vector2(1e9, 1e9)
var rito_c: Vector2:
	get:
		if _rito_c.x > 1e8:
			_rito_c = Vector2(gm.rito_rect().position + gm.RITO_CIMA)      # coordinate di cella, come elev_at
		return _rito_c


## la quota dalla mappa, anche mentre il mondo si sta ancora preparando
func _elev_raw(cx: float, cz: float) -> float:
	var fx := clampf(cx / ET - 0.5, 0.0, elev_tw - 1.001)
	var fz := clampf(cz / ET - 0.5, 0.0, elev_th - 1.001)
	var i0 := floori(fx)
	var j0 := floori(fz)
	var tx := fx - i0
	var tz := fz - j0
	var a := lerpf(elev[j0 * elev_tw + i0], elev[j0 * elev_tw + i0 + 1], tx)
	var b := lerpf(elev[(j0 + 1) * elev_tw + i0], elev[(j0 + 1) * elev_tw + i0 + 1], tx)
	return lerpf(a, b, tz)


## ------------------------------------------------------------------ suolo per pixel: mappa globale delle distanze dai sentieri
const GRES := 2                    # texel per cella
const GAME_ROAD_W := 1.9           # larghezza dichiarata al 3D: sotto 2.3, quindi senza i ciottoli della via principale
const GAME_ROAD_RANGE := 2.5       # oltre questa distanza dal bordo la strada non influisce piu' su suolo e natura
# aspetto delle vie: semilarghezza media, ondulazione laterale (celle) e pavimentazione
# (0 terra battuta, 0.6 selciato vecchio a chiazze, 1 selciato pieno: solo nel villaggio)
const MAIN_HALF := 1.2
const MAIN_WOBBLE := 0.3
const MAIN_PAVED := 0.6
const TRAIL_HALF := 0.74
const TRAIL_WOBBLE := 0.55
const VILLAGE_PAVED := 1.0
const PAVED_FADE := 6.0            # celle in cui il selciato del villaggio sfuma nella via che lo continua
var game_road_sd := PackedFloat32Array()    # per texel: distanza con segno dal bordo delle strade della mappa di gioco
var game_road_paved := PackedByteArray()     # per texel: pavimentazione della via piu' vicina (0-255)
var n_road := FastNoiseLite.new()


## ------------------------------------------------------------------ oggetti 3D e strade della mappa
## Il motore 3D non conosce le strade di gioco quando dispone case e arredi. Le collisioni 3D sono quelle che fermano
## il giocatore: un oggetto che copre una cella stradale viene annullato per intero (mai visibile ma attraversabile).
## Il generatore casuale avanza comunque, quindi tutto il resto del mondo resta identico.
const GAME_ROAD_CLEAR := 0.4       # spazio libero attorno al centro di una cella strada (il giocatore ha raggio 0.25)
var road_guard := true
const LOGIC_PROBE := 0.15               # lo stesso raggio con cui il movimento saggia il centro di una cella
var landmarks_seen := 0                  # quanti oggetti della logica sono gia' noti al 3D
const RELOCATE_STEPS := [2.0, 3.5, 5.0]     # di quanto si prova a spostare un oggetto che copre una strada o un luogo (celle)
var relocated_count := 0
var removed_count := 0
var landmarks_ref: Array = []            # la lista indicizzata: se il mondo viene rigenerato ne arriva un'altra
var landmarks_by_chunk: Dictionary = {}  # blocco 3D -> oggetti della logica che vi ricadono
var map_mesh_cache: Dictionary = {}
var landmarks_dirty: Dictionary = {}     # blocchi 3D da rifare perche' la logica vi ha aggiunto qualcosa dopo


## nelle aree riservate alla mappa il motore non mette lotti, alberi, cespugli o massi suoi
func _in_reserved(p: Vector2, margin := 0) -> bool:
	return world_on and not grid_road_fn.is_valid() and W3DLandmarks.reserved_for_map(gm, Vector2i((p + world_off).floor()), margin)


## le collisioni del blocco appena costruito valgono anche per la logica (nemici, oggetti, percorsi)
func _mirror_into_logic(k: Vector2i) -> void:
	_index_landmarks()
	for entry: Dictionary in landmarks_by_chunk.get(k, []):
		_reconcile(entry)
	if not chunks.has(k):
		return
	for cl: Array in chunks[k]["cols"]:
		var center: Vector2 = cl[1]
		var reach: float = (float(cl[2]) if cl[0] == "c" else (cl[2] as Vector2).length()) + LOGIC_PROBE
		var gc := center + world_off
		for y in range(floori(gc.y - reach), floori(gc.y + reach) + 1):
			for x in range(floori(gc.x - reach), floori(gc.x + reach) + 1):
				var cell := Vector2i(x, y)
				if gm.inb(cell) and not gm.block.has(cell) and _col_hit(cl, Vector2(x + 0.5, y + 0.5) - world_off, LOGIC_PROBE):
					gm.block[cell] = true


## dei "fantasmi" (e delle sagome scavalcabili) resta occupato solo cio' che in 3D ferma davvero
func _reconcile(entry: Dictionary) -> void:
	var footprint: Vector2i = entry["f"]
	for dy in footprint.y:
		for dx in footprint.x:
			var covered: Vector2i = (entry["c"] as Vector2i) + Vector2i(dx, dy)
			if gm.block.has(covered) and not _blocked(Vector2(covered) + Vector2(0.5, 0.5) - world_off, LOGIC_PROBE):
				gm.block.erase(covered)


## distribuisce nei blocchi 3D gli oggetti che la logica ha aggiunto; quelli gia' costruiti che ne ricevono uno
## visibile vengono segnati da rifare
func _index_landmarks() -> void:
	if not is_same(landmarks_ref, gm.landmarks):
		# mondo nuovo (per esempio un nuovo ciclo) con la vista gia' all'aperto: si riparte e si rifanno i blocchi
		landmarks_ref = gm.landmarks
		landmarks_seen = 0
		landmarks_by_chunk.clear()
		landmarks_dirty.clear()
		for key: Vector2i in chunks:
			landmarks_dirty[key] = true
	for i in range(landmarks_seen, gm.landmarks.size()):
		var entry: Dictionary = gm.landmarks[i]
		if not entry["ghost"] and (_touches_village_link(entry) or _unfit_landmark(entry)):
			# raccordi col villaggio, grandi strutture, pendii: l'oggetto non si disegna e non occupa
			entry["ghost"] = true
			_drop_map_door(entry)
			var size: Vector2i = entry["f"]
			for dy in size.y:
				for dx in size.x:
					gm.landmark_cells.erase((entry["c"] as Vector2i) + Vector2i(dx, dy))
		var at := W3DLandmarks.anchor(entry, world_off)
		var key := Vector2i(floori(at.x / CHS), floori(at.y / CHS))
		if not landmarks_by_chunk.has(key):
			landmarks_by_chunk[key] = []
		(landmarks_by_chunk[key] as Array).append(entry)
		if chunks.has(key):
			if entry["ghost"]:
				_reconcile(entry)      # il blocco c'e' gia' e non va rifatto: si allinea subito la logica
			else:
				landmarks_dirty[key] = true
	landmarks_seen = gm.landmarks.size()


## un oggetto della mappa dentro una grande struttura, o un edificio che starebbe in pendio
func _unfit_landmark(entry: Dictionary) -> bool:
	var rect := Rect2(Vector2(entry["c"] as Vector2i), Vector2(entry["f"] as Vector2i))
	var centre := rect.get_center()
	for big: Dictionary in gm.world_plan.get("large", []):
		if centre.distance_to(Vector2(big["pos"] as Vector2i)) < float(big["r"]):
			return true
	var name := str(entry["n"])
	if name.begins_with("roof_") and _house_in_a_doorway(entry):
		return true
	if not elev_ok or name.begins_with("cathedral_top") or not W3DLandmarks._starts(name, W3DLandmarks.DOORED):
		return false
	var lo := 1e9
	var hi := -1e9
	for q in WorldPlan.samples(centre, rect.size * 0.5, 0.0, WorldPlan.SLOPE_MARGIN):
		var h := _elev_raw(q.x, q.y)
		lo = minf(lo, h)
		hi = maxf(hi, h)
	return hi - lo > WorldPlan.MAX_SLOPE


## una casa comune che occupa la soglia di un altro edificio cede il posto (le botteghe e i luoghi restano)
func _house_in_a_doorway(house: Dictionary) -> bool:
	_soglie_aggiorna()
	var rect := Rect2i(house["c"], house["f"])
	var door := Vector2i(rect.position.x + rect.size.x / 2, rect.end.y)
	var io := int(_soglie_posto.get(house["c"], -1))
	while io >= 0 and io < gm.landmarks.size() and not is_same(gm.landmarks[io], house):      # due oggetti sulla stessa cella
		io += 1
	var visti := {}
	for by in range(floori(rect.position.y / 16.0), floori(rect.end.y / 16.0) + 1):
		for bx in range(floori(rect.position.x / 16.0), floori(rect.end.x / 16.0) + 1):
			for i: int in _soglie.get(Vector2i(bx, by), []):
				if i == io or visti.has(i):
					continue
				visti[i] = true
				var other: Dictionary = gm.landmarks[i]
				if other["ghost"]:
					continue
				var theirs := Rect2i(other["c"], other["f"])
				if rect.has_point(Vector2i(theirs.position.x + theirs.size.x / 2, theirs.end.y)):
					return true
				# la soglia della casa dentro un altro edificio: fra due case cede la seconda
				if theirs.has_point(door) and (i < io or not str(other["n"]).begins_with("roof_")):
					return true
	return false


## gli edifici con una porta, divisi per zone di 16 celle: scorrerli tutti a ogni casa nuova fermava il gioco anche per un secondo
var _soglie := {}            # zona -> indici in gm.landmarks
var _soglie_posto := {}      # cella -> primo indice
var _soglie_fino := 0
var _soglie_di: Array = []


func _soglie_aggiorna() -> void:
	if not is_same(_soglie_di, gm.landmarks) or _soglie_fino > gm.landmarks.size():
		_soglie_di = gm.landmarks
		_soglie_fino = 0
		_soglie.clear()
		_soglie_posto.clear()
	for i in range(_soglie_fino, gm.landmarks.size()):
		var e: Dictionary = gm.landmarks[i]
		if not _soglie_posto.has(e["c"]):
			_soglie_posto[e["c"]] = i
		if not W3DLandmarks._starts(str(e["n"]), W3DLandmarks.DOORED):
			continue
		var r := Rect2i(e["c"], e["f"])
		for by in range(floori(r.position.y / 16.0), floori(r.end.y / 16.0) + 1):
			for bx in range(floori(r.position.x / 16.0), floori(r.end.x / 16.0) + 1):
				var z := Vector2i(bx, by)
				if not _soglie.has(z):
					_soglie[z] = []
				(_soglie[z] as Array).append(i)
	_soglie_fino = gm.landmarks.size()


## l'edificio che non si disegna non lascia una porta nel vuoto
func _drop_map_door(entry: Dictionary) -> void:
	if not W3DLandmarks._starts(str(entry["n"]), W3DLandmarks.DOORED):
		return
	var rect := Rect2i(entry["c"], entry["f"])
	for list: Array in [gm.map_doors, gm.doors]:
		for i in range(list.size() - 1, -1, -1):
			var cell: Vector2i = list[i]["cell"]
			if cell.x >= rect.position.x and cell.x < rect.end.x and cell.y >= rect.end.y and cell.y <= rect.end.y + 1:
				list.remove_at(i)


func _touches_village_link(entry: Dictionary) -> bool:
	var area_rect := Rect2i(entry["c"], entry["f"]).grow(1)
	for cell in village_links:
		if area_rect.has_point(cell):
			return true
	return false


## l'oggetto del motore finirebbe dentro qualcosa che la mappa disegna
func _covers_map_object(cl: Array) -> bool:
	if gm.landmark_cells.is_empty():
		return false
	var reach: float = (float(cl[2]) if cl[0] == "c" else (cl[2] as Vector2).length()) + 0.3
	var gc: Vector2 = (cl[1] as Vector2) + world_off
	for y in range(floori(gc.y - reach), floori(gc.y + reach) + 1):
		for x in range(floori(gc.x - reach), floori(gc.x + reach) + 1):
			if gm.landmark_cells.has(Vector2i(x, y)) and _col_hit(cl, Vector2(x + 0.5, y + 0.5) - world_off, 0.3):
				return true
	return false


func _free(p: Vector2, r: float, cols: Array) -> bool:
	if _in_reserved(p, 1):
		return false
	if world_on and not grid_road_fn.is_valid() and not gm.landmark_cells.is_empty():
		var gc := p + world_off
		var margin := minf(r, 1.4)
		for y in range(floori(gc.y - margin), floori(gc.y + margin) + 1):
			for x in range(floori(gc.x - margin), floori(gc.x + margin) + 1):
				if gm.landmark_cells.has(Vector2i(x, y)):
					return false
	return super(p, r, cols)


## aggiunge al blocco in costruzione gli oggetti della logica che vi ricadono
const FINAL_STEP := 8
var bg_map: Dictionary = {}      # copia della mappa per il secondo core: costa, biomi, zone generate


func _bg_snapshot() -> void:
	bg_map = {"outside": gm.outside.duplicate(), "grid": gm.grid.duplicate(), "biome": gm.biome.duplicate(), "gen": gm.gen_chunks.duplicate()}


func _bg_phase(j: Dictionary) -> String:
	if not world_on:
		return ""
	if int(j["step"]) == FINAL_STEP and j.get("lm_done", false) and not j.get("gmap_done", false) and gmap_img != null:
		return "mappa"
	return super(j)


func _bg_apply(j: Dictionary) -> void:
	if j.has("gm_tile") and gmap_img != null:
		var tile: Image = j["gm_tile"]
		gmap_img.blit_rect(tile, Rect2i(Vector2i.ZERO, tile.get_size()), j["gm_at"])
		nmap_img.blit_rect(j["nm_tile"], Rect2i(Vector2i.ZERO, tile.get_size()), j["gm_at"])
		j.erase("nm_tile")
		j.erase("gm_tile")
		gmap_dirty = true


func _job_step(j: Dictionary) -> bool:
	if int(j["step"]) == FINAL_STEP:
		if _landmarks_slice(j):
			return false
		if not j.get("gmap_done", false):
			j["gm_sliced"] = true
			_gmap_fill(j)
			j["gmap_done"] = j.get("gm_end", false) or gmap_img == null
			return false
	return super(j)


## costruisce i luoghi della mappa del blocco un pezzo alla volta; vero finche' ne restano
func _landmarks_slice(j: Dictionary) -> bool:
	if not world_on or grid_road_fn.is_valid() or j.get("lm_done", false):
		return false
	var o: W3DBuilder = j["o"]
	if not j.has("lm_list"):
		_index_landmarks()
		landmarks_dirty.erase(j["k"])
		j["lm_list"] = (landmarks_by_chunk.get(j["k"], []) as Array).duplicate()
		j["lm_i"] = 0
		j["lm_colour"] = o.rn.state
	else:
		o.rn.state = j["lm_state"]
	var list: Array = j["lm_list"]
	var i: int = j["lm_i"]
	var was_guarding := road_guard
	road_guard = false
	var t0 := Time.get_ticks_usec()
	while i < list.size() and Time.get_ticks_usec() - t0 < 3000:
		var entry: Dictionary = list[i]
		if not entry["ghost"]:
			var fumi0 := o.smokes.size()
			var mk := _mark(o, j["cols"], j["lamps"])
			piece_lock += 1
			# gli oggetti della logica (mappa di gioco) non stanno nelle scene dei blocchi: li mette dove dice la logica
			var was_cotto := o.cotto_on
			var was_reg := o.registra
			o.cotto_on = false
			o.registra = false
			W3DLandmarks.build(self, entry, o, j["cols"], j["lamps"])
			o.cotto_on = was_cotto
			o.registra = was_reg
			piece_lock -= 1
			var piece_kind := W3DLandmarks.piece_kind(str(entry["n"]))
			if piece_kind != "":
				var foot: Vector2i = entry["f"]
				_solid(piece_kind, W3DLandmarks.anchor(entry, world_off), mk, o, j["cols"], j["lamps"], maxf(foot.x, foot.y) * 0.5)
			else:      # case, cappelle e mausolei: ufo e auto li tolgono interi
				o.luoghi.append({"id": "m%d,%d" % [entry["c"].x, entry["c"].y], "cella": entry["c"], "p": W3DLandmarks.anchor(entry, world_off), "v0": int(mk[0]), "v1": o.v.size(),
					"cols": (j["cols"] as Array).slice(mk[1]), "lamps": (j["lamps"] as Array).slice(mk[2]), "smokes": o.smokes.slice(fumi0)})
		i += 1
	road_guard = was_guarding
	j["lm_i"] = i
	j["lm_state"] = o.rn.state
	if i < list.size():
		return true
	o.rn.state = j["lm_colour"]
	j["lm_done"] = true
	return true


func _finalize(j: Dictionary) -> void:
	var built: Vector2i = j["k"]
	super(j)
	W3DVivo.riapplica(self, built)
	if world_on and not grid_road_fn.is_valid():
		_mirror_into_logic(built)


## la logica completa le zone mentre si gioca: i blocchi 3D gia' costruiti vengono rifatti, uno per fotogramma
func _landmarks_update() -> void:
	if gm.landmarks.size() != landmarks_seen or not is_same(landmarks_ref, gm.landmarks):
		_index_landmarks()
	for key: Vector2i in landmarks_dirty.keys():
		if job_keys.has(key):
			continue
		landmarks_dirty.erase(key)
		if chunks.has(key):
			_enqueue(key)
			break


## un oggetto spostato non deve compenetrare quelli gia' costruiti nello stesso blocco
func _overlaps_earlier(cols: Array, from: int) -> bool:
	for i in range(from, cols.size()):
		var center: Vector2 = cols[i][1]
		for j in from:
			if _col_hit(cols[j], center, 0.35):
				return true
	return false
const PLAYABLE_SCENE_PROPS := ["page", "loot", "gate_top"]


## oggetti di gioco da disegnare in 3D; pagine, bottino e cancelli sono creati come arredo (setup_top) ma servono al gioco
func _is_game_prop(p: Prop) -> bool:
	return not bool(p.scene) or str(p.kind) in PLAYABLE_SCENE_PROPS
## Il villaggio e' quello disegnato dal motore 3D, con le sue vie: qui dentro le strade della mappa (che seguono il
## vecchio schema 2D a croce) non vengono disegnate e non tolgono oggetti. Semiassi della cinta, in celle.
const VILLAGE_KEEP := Vector2i(28, 22)


## L'uscita dalle celle resta una collina senza strade. Oltre il raggio la strada della mappa affiora a tratti,
## sempre piu' fitta, come un sentiero che si perde.
const EXIT_KEEP := 24.0
const EXIT_FADE := 10.0


## celle in cui il 3D resta com'e': le strade della mappa non si vedono e non tolgono oggetti
func _road_hidden(cell: Vector2i) -> bool:
	if _in_village(cell):
		return true
	var from_exit := Vector2(cell - (gm.ENTR["d0"] as Vector2i)).length()
	if from_exit >= EXIT_KEEP + EXIT_FADE:
		return false
	return from_exit < EXIT_KEEP or _hash2(cell.x / 2, cell.y / 2, 91) > (from_exit - EXIT_KEEP) / EXIT_FADE


## selciato del villaggio nel punto: pieno dentro, poi le pietre si diradano per qualche passo (mai un taglio netto)
func _village_paving(at: Vector2) -> float:
	if gm.SEEDS.is_empty():      # il mondo si sta ricostruendo
		return 0.0
	var out := ((at - Vector2(gm.SEEDS[0]) - Vector2(0.5, 0.5)).abs() - Vector2(VILLAGE_KEEP) - Vector2(0.5, 0.5)).max(Vector2.ZERO)
	return VILLAGE_PAVED * clampf(1.0 - out.length() / PAVED_FADE, 0.0, 1.0)


func _in_village(cell: Vector2i) -> bool:
	if gm.SEEDS.is_empty():
		return false
	var d: Vector2i = cell - gm.SEEDS[0]
	return absi(d.x) <= VILLAGE_KEEP.x and absi(d.y) <= VILLAGE_KEEP.y


func _covers_game_road(cols: Array, from: int) -> bool:
	for i in range(from, cols.size()):
		var cl: Array = cols[i]
		if _covers_map_object(cl):
			return true
		var center: Vector2 = cl[1]
		var reach: float = (float(cl[2]) if cl[0] == "c" else (cl[2] as Vector2).length()) + GAME_ROAD_CLEAR
		var gc := center + world_off
		for y in range(floori(gc.y - reach), floori(gc.y + reach) + 1):
			for x in range(floori(gc.x - reach), floori(gc.x + reach) + 1):
				var cell := Vector2i(x, y)
				if not gm.inb(cell):
					continue
				var on_road: bool = gm.road[y * Game.MW + x] == 1 and gm.bridge[y * Game.MW + x] == 0 and not _road_hidden(cell)
				if not on_road and not village_links.has(cell):      # i raccordi col villaggio non sono celle strada
					continue
				if _col_hit(cl, Vector2(x + 0.5, y + 0.5) - world_off, GAME_ROAD_CLEAR):
					return true
	return false


func _build_mark(builders: Array, cols: Array, lamps: Array) -> Dictionary:
	var sizes: Array = []
	for b: W3DBuilder in builders:
		sizes.append([b.v.size(), b.reg.size(), b.breakables.size(), b.smokes.size(), b.pieces.size(), b.bodies.size()])
	var regs: Array = []
	for b: W3DBuilder in builders:
		regs.append(b.registro.size() if b.registra and b.registro != null else -1)
	return {"builders": sizes, "cols": cols.size(), "lamps": lamps.size(), "doors": house_doors.keys(), "registro": regs}


func _build_rollback(mark: Dictionary, builders: Array, cols: Array, lamps: Array) -> void:
	for n in builders.size():
		var b: W3DBuilder = builders[n]
		var sizes: Array = mark["builders"][n]
		b.v.resize(sizes[0])
		b.c.resize(sizes[0])
		b.reg.resize(sizes[1])
		b.breakables.resize(sizes[2])
		b.smokes.resize(sizes[3])
		b.pieces.resize(sizes[4])
		b.bodies.resize(sizes[5])
		var rs: int = (mark.get("registro", []) as Array)[n] if n < (mark.get("registro", []) as Array).size() else -1
		if rs >= 0 and b.registro != null and b.registro.size() > rs:
			b.registro.resize(rs)      # cuocendo: cio' che il codice ha tolto non finisce nella scena del blocco
	cols.resize(mark["cols"])
	lamps.resize(mark["lamps"])
	var before: Array = mark["doors"]
	for key in house_doors.keys():
		if not before.has(key):
			house_doors.erase(key)
			house_door_orig.erase(key)
			house_roofs.erase(key)


func _guarding_roads() -> bool:
	return road_guard and world_on and not grid_road_fn.is_valid()


func _obj(k: String, o: W3DBuilder, p: Vector2, yaw: float, r: RandomNumberGenerator, cols: Array, lamps: Array) -> void:
	# le grandi strutture si vedono sempre (le strade girano gia' attorno), e il fienile serve alla storia
	if not _guarding_roads() or W3DBig.KINDS.has(k) or k == "barn":
		super(k, o, p, yaw, r, cols, lamps)
		return
	var building := WorldPlan.BUILDING_KINDS.has(k)
	var mark := _build_mark([o], cols, lamps)
	var state_before := r.state
	var colour_before := o.rn.state
	super(k, o, p, yaw, r, cols, lamps)
	# in pendio o sull'acqua un edificio non si costruisce
	var unfit := building and _bad_ground(cols, mark["cols"])
	if not unfit and not _covers_game_road(cols, mark["cols"]) and not (building and _building_clash(o, cols, mark)):
		_keep_body(building, o, cols, mark["cols"])
		return
	# le estrazioni successive devono restare quelle della prima costruzione, ovunque finisca l'oggetto
	var state_after := r.state
	var colour_after := o.rn.state
	var first: Array = cols.slice(mark["cols"])      # l'ingombro e' lo stesso ovunque: basta spostarlo
	_build_rollback(mark, [o], cols, lamps)
	if not unfit:
		for shift: float in RELOCATE_STEPS:
			for a in 8:
				var q := p + Vector2.from_angle(TAU * a / 8.0) * shift
				if (edge_fn.is_valid() and bool(edge_fn.call(q))) or _clear_at(q, 1.0):
					continue
				# ricostruire un oggetto costa fino a 14 ms: farlo per ogni posto scartato dava scatti di oltre 200 ms
				if _spot_taken(first, q - p, cols) or (building and _bad_ground(_shifted(first, q - p), 0)):
					continue
				r.state = state_before
				o.rn.state = colour_before
				super(k, o, q, yaw, r, cols, lamps)
				if not _covers_game_road(cols, mark["cols"]) and not _overlaps_earlier(cols, mark["cols"]) and not (building and (_bad_ground(cols, mark["cols"]) or _building_clash(o, cols, mark))):
					r.state = state_after
					o.rn.state = colour_after
					relocated_count += 1
					_keep_body(building, o, cols, mark["cols"])
					return
				_build_rollback(mark, [o], cols, lamps)
	r.state = state_after
	o.rn.state = colour_after
	removed_count += 1


func _shifted(shape: Array, delta: Vector2) -> Array:
	var out: Array = []
	for cl: Array in shape:
		var moved := cl.duplicate()
		moved[1] = (cl[1] as Vector2) + delta
		out.append(moved)
	return out


## il corpo di un edificio e' il suo ostacolo piu' grande: {centro (celle di gioco), mezze misure, rotazione}
func _body_of(cols: Array, from: int) -> Dictionary:
	var out := {}
	var best := 0.0
	for i in range(from, cols.size()):
		var cl: Array = cols[i]
		var area := PI * float(cl[2]) * float(cl[2]) if cl[0] == "c" else 4.0 * (cl[2] as Vector2).x * (cl[2] as Vector2).y
		if area > best:
			best = area
			out = {"p": (cl[1] as Vector2) + world_off, "half": Vector2.ONE * float(cl[2]) if cl[0] == "c" else cl[2], "yaw": 0.0 if cl[0] == "c" else float(cl[3])}
	return out


func _bad_ground(cols: Array, from: int) -> bool:
	var body := _body_of(cols, from)
	if body.is_empty() or not elev_ok:
		return false
	var lo := 1e9
	var hi := -1e9
	for q in WorldPlan.samples(body["p"], body["half"], body["yaw"], WorldPlan.SLOPE_MARGIN):
		var h := _elev_raw(q.x, q.y)
		lo = minf(lo, h)
		hi = maxf(hi, h)
		if hi - lo > WorldPlan.MAX_SLOPE:
			return true
	for q in WorldPlan.samples(body["p"], body["half"], body["yaw"], 0.0):
		var c := Vector2i(q.floor())
		if gm.inb(c) and gm.water.size() > gm.idx(c) and gm.water[gm.idx(c)] == 1:
			return true
	return false


func _body_poly(body: Dictionary) -> PackedVector2Array:
	var half: Vector2 = (body["half"] as Vector2) - Vector2.ONE * 0.2
	var cs := cos(float(body["yaw"]))
	var sn := sin(float(body["yaw"]))
	var out := PackedVector2Array()
	for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var l := k * half
		out.append((body["p"] as Vector2) + Vector2(l.x * cs + l.y * sn, -l.x * sn + l.y * cs))
	return out


## un edificio non si compenetra con un altro e non nasce con la porta ostruita
func _building_clash(o: W3DBuilder, cols: Array, mark: Dictionary) -> bool:
	var body := _body_of(cols, mark["cols"])
	if not body.is_empty():
		var poly := _body_poly(body)
		for other: PackedVector2Array in o.bodies:
			if not Geometry2D.intersect_polygons(poly, other).is_empty():
				return true
	var before: Array = mark["doors"]
	for key in house_doors:
		if before.has(key):
			continue
		var front := _door_front(house_doors[key])
		var c := Vector2i((front + world_off).floor())
		if gm.inb(c) and gm.water.size() > gm.idx(c) and gm.water[gm.idx(c)] == 1:
			return true
		for i in int(mark["cols"]):
			if _col_hit(cols[i], front, 0.35):
				return true
	return false


func _keep_body(building: bool, o: W3DBuilder, cols: Array, from: int) -> void:
	var body := _body_of(cols, from) if building else {}
	if not body.is_empty():
		o.bodies.append(_body_poly(body))


## il punto davanti a una porta, lo stesso da cui si entra (coordinate del motore)
func _door_front(door: Vector3) -> Vector2:
	return Vector2(door.x, door.y) + Vector2(cos(door.z), -sin(door.z)) * 2.4


## cespugli, cataste, recinti e arredi finiti davanti a una porta si tolgono
func _door_blockers(j: Dictionary) -> Dictionary:
	var out := {}
	if not world_on or grid_road_fn.is_valid():
		return out
	var box := Rect2(float(j["x0"]), float(j["z0"]), CHS, CHS).grow(4.0)
	var fronts: Array = []
	for key in house_doors:
		var front := _door_front(house_doors[key])
		if box.has_point(front):
			fronts.append(front)
	for door: Dictionary in gm.map_doors:
		var front2: Vector2 = Vector2(door["cell"] as Vector2i) + Vector2(0.5, 0.5) - world_off
		if box.has_point(front2):
			fronts.append(front2)
	if fronts.is_empty():
		return out
	for piece: Dictionary in (j["o"] as W3DBuilder).pieces:
		var kind: String = piece["kind"]
		if WorldPlan.BUILDING_KINDS.has(kind) or W3DBig.KINDS.has(kind) or kind == "cathedral":
			continue
		for cl: Array in piece["cols"]:
			if fronts.any(func(f): return _col_hit(cl, f, 0.45)):
				out[piece["id"]] = true
				break
	return out


## il CORPO dell'oggetto (l'ingombro piu' grande), spostato di "delta", coprirebbe una strada o un oggetto gia'
## costruito? Solo il corpo: ha la stessa forma ovunque, mentre recinti e cataste cambiano da posto a posto. Se non
## ci sta lui, quel posto sarebbe stato scartato comunque: il mondo resta identico.
func _spot_taken(shape: Array, delta: Vector2, cols: Array) -> bool:
	var body: Array = []
	var best := 0.0
	for cl: Array in shape:
		var area := PI * float(cl[2]) * float(cl[2]) if cl[0] == "c" else 4.0 * (cl[2] as Vector2).x * (cl[2] as Vector2).y
		if area > best:
			best = area
			body = cl.duplicate()
	if body.is_empty() or best < 2.0:
		return false
	body[1] = (body[1] as Vector2) + delta
	if _covers_game_road([body], 0):
		return true
	var all := cols.duplicate()
	all.append(body)
	return _overlaps_earlier(all, cols.size())


## recinti, cataste e campi non passano da _obj: se coprono una strada si rinuncia all'intero lotto
func _lot(j: Dictionary, ix: int, iz: int) -> void:
	if _in_reserved(Vector2((ix + 0.5) * LC, (iz + 0.5) * LC), 3):
		return
	if not _guarding_roads():
		super(j, ix, iz)
		return
	var builders: Array = [j["o"], j["v"]]
	var cols: Array = j["cols"]
	var mark := _build_mark(builders, cols, j["lamps"])
	super(j, ix, iz)
	if _covers_game_road(cols, mark["cols"]):
		_build_rollback(mark, builders, cols, j["lamps"])


func _in_mezzo_acqua(p: Vector2) -> bool:
	if not world_on:
		return false
	if edge_fn.is_valid() and bool(edge_fn.call(p)):      # fiumi e laghi: solo dove l'acqua e' anche tutt'attorno, a riva l'erba resta
		var dentro := true
		for d: Vector2 in [Vector2(1.1, 0), Vector2(-1.1, 0), Vector2(0, 1.1), Vector2(0, -1.1)]:
			if not bool(edge_fn.call(p + d)):
				dentro = false
				break
		if dentro:
			return true
	return PaesePalude.in_mezzo(p + world_off)


func _nel_paese(p: Vector2) -> bool:
	if not world_on:
		return false
	var r := p + world_off - rito_c      # la collina del rito sta sopra il bosco cotto prima: querce e cespugli ne bucavano i fianchi e coprivano il dolmen
	if absf(r.x) < 14.0 and r.y > -14.0 and r.y < 21.0 and W3DLandmarks.RITO_CIMA_Y + W3DRitual.ground_y(r.x, r.y) > 0.45:
		return true
	return PaesePalude.copre(Vector2i((p + world_off).floor())) or PiazzalePedaggio.copre(Vector2i((p + world_off).floor()))


func _ed_apply(j: Dictionary) -> void:
	if world_on:
		PaesePalude.costruisci(j["o"], float(j["x0"]), float(j["z0"]), float(CHS), world_off, j["lamps"])
	road_guard = false      # gli oggetti messi a mano con l'editor restano dove sono
	super(j)
	road_guard = true


var village_links: Array[Vector2i] = []     # celle dei raccordi fra le strade della mappa e le vie del villaggio


## le strade della mappa si fermano alla cinta: da li' un breve raccordo raggiunge la via del villaggio piu' vicina
func _village_link_paths() -> Array:
	var out: Array = []
	for id in gm.road_paths:
		if id is String:
			continue                # solo le vie principali (indici di ROADS)
		var path: Array = gm.road_paths[id]
		if path.is_empty():
			continue
		if _in_village(path[path.size() - 1]):
			path = path.duplicate()
			path.reverse()
		if not _in_village(path[0]):
			continue
		for cell: Vector2i in path:
			if _in_village(cell):
				continue
			var from := Vector2(cell) + Vector2(0.5, 0.5) - world_off
			var target := from
			var best := INF
			for n in segs_a.size():
				var point := Geometry2D.get_closest_point_to_segment(from, segs_a[n], segs_b[n])
				if from.distance_squared_to(point) < best:
					best = from.distance_squared_to(point)
					target = point
			var end := Vector2i((target + world_off).floor())
			var link: Array = [cell]
			link.append_array(gm.carve_path_peek(cell, end))
			out.append(link)
			break
	return out


## strade e sentieri della mappa di gioco, calcolati una volta sola. Si disegnano dagli ASSI delle vie, lisciati e resi
## irregolari: le celle della logica (a scalini, con celle sparse ai lati) darebbero bordi a quadretti.
func _game_roads_build() -> void:
	var t0 := Time.get_ticks_msec()
	var texels: int = Game.MW * GRES * Game.MH * GRES
	game_road_sd.resize(texels)
	game_road_sd.fill(99.0)
	game_road_paved.resize(texels)
	game_road_paved.fill(0)
	n_road.seed = int(gm.world_seed) + 211
	n_road.frequency = 0.09
	n_road.fractal_octaves = 2
	_case_segna()
	var links := _village_link_paths()
	village_links = []
	for link in links:
		village_links.append_array(link)
	var count := 0
	# prima i sentieri, poi le vie principali: agli incroci la pavimentazione e' quella della via principale
	for id in gm.road_paths:
		if id is String:
			count += _road_ribbon(gm.road_paths[id], TRAIL_HALF, TRAIL_WOBBLE, 0.0)
	for trail: Array in gm.trails:
		count += _road_ribbon(trail, TRAIL_HALF * 1.1, TRAIL_WOBBLE, 0.0)
	for id in gm.road_paths:
		if id is int:
			count += _road_ribbon(gm.road_paths[id], MAIN_HALF, MAIN_WOBBLE, MAIN_PAVED)
	for link: Array in links:
		count += _road_ribbon(link, MAIN_HALF * 0.9, MAIN_WOBBLE, MAIN_PAVED)
	if gm.testing:
		print("W3D strade della mappa: tratti=", count, " ms=", Time.get_ticks_msec() - t0)


## LA STRADA GIRA ATTORNO AGLI EDIFICI: le vie principali puntano dritte al centro dei quartieri e le case ci nascono sopra
## (gli edifici con la porta non si spostano mai). La logica resta com'e': cambia solo dove la via si disegna.
var case_chiuse := {}      # celle degli edifici con una di margine: li' l'asse della via non passa
var case_vicine := {}      # celle a tre passi da un edificio


func _case_segna() -> void:
	case_chiuse = {}
	case_vicine = {}
	var rr: Array = []
	for e: Dictionary in gm.landmarks:
		if not e["ghost"] and W3DLandmarks._starts(str(e["n"]), W3DLandmarks.DOORED):
			rr.append(Rect2i(e["c"], e["f"]))
	for po: Dictionary in gm.pois:      # la cappella dei luoghi nasce solo quando l'eroe si avvicina (main.gd, legacy_build)
		if str(po["type"]) == "church" and PoiData.by_id(str(po.get("tpl", ""))).is_empty():
			rr.append(Rect2i((po["cell"] as Vector2i) + Vector2i(-2, -7), gm.tex_fp("chapel_top_ash")))
	for r: Rect2i in rr:
		for giro in [[3, case_vicine], [1, case_chiuse]]:
			var g := r.grow(int(giro[0]))
			for y in range(g.position.y, g.end.y):
				for x in range(g.position.x, g.end.x):
					(giro[1] as Dictionary)[Vector2i(x, y)] = true


## le celle di una via, con i tratti che attraversano un edificio sostituiti dal giro piu' corto che lo evita
func _gira_le_case(cells: Array) -> Array:
	var out: Array = []
	var i := 0
	var n := cells.size()
	while i < n:
		if not case_chiuse.has(cells[i]):
			out.append(cells[i])
			i += 1
			continue
		var j := i
		var box := Rect2i(cells[i], Vector2i.ONE)
		while j < n and case_chiuse.has(cells[j]):
			box = box.expand(cells[j])
			j += 1
		if j >= n:
			break                  # la via finisce contro l'edificio: si ferma prima
		if out.is_empty():
			i = j                  # la via comincia dentro l'edificio: parte da fuori
			continue
		var da: Vector2i = out[out.size() - 1]
		var giro := _giro(da, cells[j], box.expand(da).expand(cells[j]).grow(16))
		if giro.is_empty():        # nessun passaggio: resta com'era
			for k in range(i, j):
				out.append(cells[k])
		else:
			for k in range(1, giro.size() - 1):
				out.append(giro[k])
		i = j
	return out


func _giro(da: Vector2i, a: Vector2i, zona: Rect2i) -> Array:
	var g := AStarGrid2D.new()
	g.region = zona
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			var c := Vector2i(x, y)
			if not gm.inb(c) or case_chiuse.has(c) or gm.water[gm.idx(c)] == 1:
				g.set_point_solid(c, true)
			elif case_vicine.has(c):
				g.set_point_weight_scale(c, 1.3)
	g.set_point_solid(da, false)
	g.set_point_solid(a, false)
	return g.get_id_path(da, a)


## asse morbido di una via: media mobile sugli scalini, un punto ogni tre celle, ondulazione e angoli arrotondati
func _road_axis(cells: Array, wobble: float) -> PackedVector2Array:
	var n := cells.size()
	var coarse := PackedVector2Array()
	var i := 0
	while true:
		var stretta: bool = case_vicine.has(cells[i])      # fra le case la via segue il passaggio, senza tagliare gli angoli
		var reach := mini(1 if stretta else 4, mini(i, n - 1 - i))
		var total := Vector2.ZERO
		for d in range(-reach, reach + 1):
			total += Vector2(cells[i + d])
		coarse.append(total / (reach * 2 + 1) + Vector2(0.5, 0.5))
		if i == n - 1:
			break
		i = mini(i + (2 if stretta else 3), n - 1)
	for k in range(1, coarse.size() - 1):
		if case_vicine.has(Vector2i(coarse[k].floor())):
			continue
		var side := (coarse[k + 1] - coarse[k - 1]).orthogonal().normalized()
		coarse[k] += side * n_road.get_noise_2d(coarse[k].x * 1.7, coarse[k].y * 1.7) * wobble * 2.0
	if coarse.size() < 3:
		return coarse
	var out := PackedVector2Array([coarse[0]])
	for k in coarse.size() - 1:
		out.append(coarse[k].lerp(coarse[k + 1], 0.25))
		out.append(coarse[k].lerp(coarse[k + 1], 0.75))
	out.append(coarse[coarse.size() - 1])
	return out


## stampa una via nel campo delle distanze; la larghezza varia lungo il percorso
func _road_ribbon(cells: Array, half: float, wobble: float, paved: float) -> int:
	if cells.size() < 2:
		return 0
	var axis := _road_axis(_gira_le_case(cells), wobble)
	var w: int = Game.MW
	var tw := w * GRES
	var th: int = Game.MH * GRES
	var paint := int(paved * 255.0)
	var stamped := 0
	for s in axis.size() - 1:
		var a := axis[s]
		var b := axis[s + 1]
		var mid := Vector2i(((a + b) * 0.5).floor())
		# sui ponti e sull'acqua non si disegna (i ponti hanno le loro assi); villaggio e collina restano del 3D
		if not gm.inb(mid) or gm.water[gm.idx(mid)] == 1 or gm.bridge[gm.idx(mid)] == 1 or _road_hidden(mid):
			continue
		var wide_a := half * (1.0 + 0.45 * n_road.get_noise_2d(a.x * 2.3 + 90.0, a.y * 2.3))
		var wide_b := half * (1.0 + 0.45 * n_road.get_noise_2d(b.x * 2.3 + 90.0, b.y * 2.3))
		var reach := maxf(wide_a, wide_b) + GAME_ROAD_RANGE
		var ab := b - a
		var len2 := maxf(ab.length_squared(), 0.0001)
		var x0 := maxi(0, floori((minf(a.x, b.x) - reach) * GRES))
		var x1 := mini(tw - 1, ceili((maxf(a.x, b.x) + reach) * GRES))
		var z0 := maxi(0, floori((minf(a.y, b.y) - reach) * GRES))
		var z1 := mini(th - 1, ceili((maxf(a.y, b.y) + reach) * GRES))
		for tz in range(z0, z1 + 1):
			var row := tz * tw
			for tx in range(x0, x1 + 1):
				var q := Vector2((tx + 0.5) / GRES, (tz + 0.5) / GRES)
				var t := clampf((q - a).dot(ab) / len2, 0.0, 1.0)
				var sd := q.distance_to(a + ab * t) - lerpf(wide_a, wide_b, t)
				if sd >= GAME_ROAD_RANGE:
					continue
				var ti := row + tx
				if sd < game_road_sd[ti]:
					game_road_sd[ti] = sd
					game_road_paved[ti] = paint
				elif paint > game_road_paved[ti] and sd < 0.2:
					game_road_paved[ti] = paint
		stamped += 1
	return stamped


## distanza con segno dal bordo della strada di gioco piu' vicina (99 se lontana); p in coordinate del motore 3D
func _game_road_dist(p: Vector2) -> float:
	var tx := floori((p.x + world_off.x) * GRES)
	var tz := floori((p.y + world_off.y) * GRES)
	var tw: int = Game.MW * GRES
	if tx < 0 or tz < 0 or tx >= tw or tz >= Game.MH * GRES or game_road_sd.is_empty():
		return 99.0
	return game_road_sd[tz * tw + tx]


## le lastre davanti alle porte si fermano prima della strada della mappa (vedi _house_contorno)
func _lastra_in_strada(p: Vector2) -> bool:
	return world_on and _game_road_dist(p) < 0.5


## suolo, erba, sassi, alberi e rilievi evitano sia le vie del motore 3D sia le strade della mappa di gioco.
## Case e lotti usano _road_near e restano disposti come prima.
func _road_dist_sub(p: Vector2, sub: Array) -> Vector2:
	var base := super(p, sub)
	if not world_on or grid_road_fn.is_valid():
		return base
	if base.y > 2.3 and not _in_village(Vector2i((p + world_off).floor())):
		base = Vector2(base.x - base.y * 0.5 + 1.125, 2.25)      # stesso bordo, senza i ciottoli in rilievo
	var sd := minf(_game_road_dist(p), PiazzalePedaggio.bordo(p + world_off))      # lo spiazzo del pedaggio e' la stessa terra delle strade
	if sd < base.x - base.y * 0.5:
		return Vector2(sd + GAME_ROAD_W * 0.5, GAME_ROAD_W)
	return base
var gmap_img: Image
var gmap_tex: ImageTexture
var gmap_w := 0
var gmap_h := 0
var gmap_dirty := false
var nmap_img: Image          # rumori del suolo e bioma, stessa griglia di gmap: i colori li compone lo shader per pixel
var nmap_tex: ImageTexture


func _gmap_init() -> void:
	gmap_w = Game.MW * GRES
	gmap_h = Game.MH * GRES
	gmap_img = Image.create(gmap_w, gmap_h, false, Image.FORMAT_RGBA8)
	gmap_img.fill(Color(1, 0, 0, 0))
	gmap_tex = ImageTexture.create_from_image(gmap_img)
	nmap_img = Image.create(gmap_w, gmap_h, false, Image.FORMAT_RGBA8)
	nmap_img.fill(Color(0.5, 0.5, 0.5, 0.0))
	nmap_tex = ImageTexture.create_from_image(nmap_img)
	if mat_ground == null:
		mat_ground = ShaderMaterial.new()
		mat_ground.shader = load("res://shaders/w3d_ground.gdshader")
	mat_ground.set_shader_parameter("gmap", gmap_tex)
	mat_ground.set_shader_parameter("nmap", nmap_tex)
	mat_ground.set_shader_parameter("gmap_inv", Vector2(1.0 / Game.MW, 1.0 / Game.MH))
	mat_ground.set_shader_parameter("boost", 0.27)
	mat_ground.set_shader_parameter("sat_k", 1.25)


## L'acqua e' segnata a caselle: sfumata solo sulla casella accanto, la riva restava a scalini con gli angoli retti.
## Qui si sfuma su RIVA_R caselle per lato (pesi binomiali), prima in riga e poi in colonna. minimo: 1 tutta l'acqua, 2 solo i fiumi
const RIVA_R := 4
const RIVA_PESI := [70.0 / 256.0, 56.0 / 256.0, 28.0 / 256.0, 8.0 / 256.0, 1.0 / 256.0]


func _riva_morbida(wet: PackedByteArray, cw: int, ch: int, minimo: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(cw * ch)
	var righe := PackedFloat32Array()
	righe.resize(cw * ch)
	var bagnato := false
	for i in cw * ch:
		if wet[i] >= minimo:
			bagnato = true
			var x := i % cw
			for d in range(maxi(-RIVA_R, -x), mini(RIVA_R, cw - 1 - x) + 1):
				righe[i + d] += RIVA_PESI[absi(d)]
	if not bagnato:
		return out
	for z in ch:
		for x in cw:
			var v := righe[z * cw + x]
			if v > 0.0:
				for d in range(maxi(-RIVA_R, -z), mini(RIVA_R, ch - 1 - z) + 1):
					out[(z + d) * cw + x] += v * RIVA_PESI[absi(d)]
	return out


func _gmap_fill(j: Dictionary) -> void:
	if gmap_img == null or not world_on:
		return
	var x0: float = j["x0"]
	var z0: float = j["z0"]
	var sub: Array = j["sub"]
	var tx0 := ceili((x0 + world_off.x) * GRES - 0.5)
	var tx1 := ceili((x0 + CHS + world_off.x) * GRES - 0.5)
	var tz0 := ceili((z0 + world_off.y) * GRES - 0.5)
	var tz1 := ceili((z0 + CHS + world_off.y) * GRES - 0.5)
	var in_bg: bool = bg_tid != -1 and OS.get_thread_caller_id() == bg_tid
	var img: Image = gmap_img
	var nimg: Image = nmap_img
	var shift := Vector2i.ZERO
	if in_bg:
		var lo := Vector2i(clampi(tx0, 0, gmap_w), clampi(tz0, 0, gmap_h))
		var hi := Vector2i(clampi(tx1, 0, gmap_w), clampi(tz1, 0, gmap_h))
		if hi.x <= lo.x or hi.y <= lo.y:
			j["gm_end"] = true
			return
		img = Image.create(hi.x - lo.x, hi.y - lo.y, false, gmap_img.get_format())
		shift = lo
		tx0 = lo.x
		tx1 = hi.x
		tz0 = lo.y
		tz1 = hi.y
		j.erase("gm_row")
		j["gm_tile"] = img
		nimg = Image.create(hi.x - lo.x, hi.y - lo.y, false, nmap_img.get_format())
		j["nm_tile"] = nimg
		j["gm_at"] = lo
	var sliced: bool = j.get("gm_sliced", false) and not in_bg
	# celle d'acqua del blocco (col margine che serve a smussare), lette una volta sola: servono a smussare la riva
	var cx0 := floori(float(tx0) / GRES) - 1 - RIVA_R
	var cz0 := floori(float(tz0) / GRES) - 1 - RIVA_R
	var cw := floori(float(tx1) / GRES) + 2 + RIVA_R - cx0
	var ch := floori(float(tz1) / GRES) + 2 + RIVA_R - cz0
	var wet := PackedByteArray()      # 0 terra, 1 mare, 2 fiume
	wet.resize(cw * ch)
	if edge_fn.is_valid():
		for cz in ch:
			for cx in cw:
				var cp := Vector2(cx0 + cx + 0.5, cz0 + cz + 0.5) - world_off
				if bool(edge_fn.call(cp)):
					wet[cz * cw + cx] = 2 if river_fn.is_valid() and bool(river_fn.call(cp)) else 1
	var mari := _riva_morbida(wet, cw, ch, 1)
	var fiumi := _riva_morbida(wet, cw, ch, 2)
	var t_in := Time.get_ticks_usec()
	for tz in range(maxi(tz0, int(j.get("gm_row", tz0))), tz1):
		if sliced and Time.get_ticks_usec() - t_in > 3000:
			j["gm_row"] = tz      # il resto al prossimo passaggio
			gmap_dirty = true
			return
		if tz < 0 or tz >= gmap_h:
			continue
		for tx in range(tx0, tx1):
			if tx < 0 or tx >= gmap_w:
				continue
			var pe := Vector2((tx + 0.5) / GRES - world_off.x, (tz + 0.5) / GRES - world_off.y)
			nimg.set_pixel(tx - shift.x, tz - shift.y, Color(0.5 + 0.5 * n_soil.get_noise_2d(pe.x, pe.y), 0.5 + 0.5 * n_veg.get_noise_2d(pe.x, pe.y),
				0.5 + 0.5 * n_stain.get_noise_2d(pe.x + 400.0, pe.y - 300.0), clampi(_bio_at(pe), 0, 6) / 255.0))
			# acqua e fiume sfumati fra le celle (peso quadratico 3x3): la soglia 0.5 nello shader da' una riva curva, non a scalini
			var gx := (tx + 0.5) / GRES
			var gz := (tz + 0.5) / GRES
			var ix := floori(gx)
			var iz := floori(gz)
			var fx := gx - ix
			var fz := gz - iz
			var wx: Array[float] = [0.5 * (1.0 - fx) * (1.0 - fx), 0.5 + fx * (1.0 - fx), 0.5 * fx * fx]
			var wz: Array[float] = [0.5 * (1.0 - fz) * (1.0 - fz), 0.5 + fz * (1.0 - fz), 0.5 * fz * fz]
			var sea := 0.0
			var river := 0.0
			for oz in 3:
				for ox in 3:
					var ki := (iz - 1 + oz - cz0) * cw + ix - 1 + ox - cx0
					sea += mari[ki] * wx[ox] * wz[oz]
					river += fiumi[ki] * wx[ox] * wz[oz]
			var flow := river / sea if sea > 0.001 else 0.0
			sea = clampf(0.5 + (sea - 0.5) * 2.6, 0.0, 1.0)      # la sfumatura larga raddrizza gli scalini; cosi' la riva resta stretta
			if edge_fn.is_valid() and bool(edge_fn.call(pe)):
				img.set_pixel(tx - shift.x, tz - shift.y, Color(1.0, 0, sea, flow))      # in acqua: niente sentiero
				continue
			var rdv := _road_dist_sub(pe, sub)
			var sd: float = rdv.x - rdv.y * 0.5
			var village_paved := _village_paving(Vector2(gx, gz))
			var paved := village_paved
			var ti := tz * gmap_w + tx
			if not game_road_sd.is_empty() and game_road_sd[ti] <= sd + 0.001:
				paved = maxf(game_road_paved[ti] / 255.0, village_paved)
			img.set_pixel(tx - shift.x, tz - shift.y, Color(clampf(sd / 8.0 + 0.5, 0.0, 1.0), paved, sea, flow))
	j["gm_end"] = true
	if not in_bg:
		gmap_dirty = true


func _world_clear() -> void:
	for c in static_root.get_children():
		c.queue_free()


var world_off := Vector2.ZERO
var fixed_cam := false
var ed: W3DEdit                  # editor del mondo (F12)
var fut: W3DFuture               # intrusioni del futuro (cambiano con Chrono.tech)
var era80: W3DEighties           # anni Ottanta: sostituzioni nel villaggio
var story_marks: W3DStoryMarks   # segni della storia nel mondo (tracce, incendio, ufo sulla radura)
var near_props: Array = []       # prop funzionali vicini al giocatore (ricalcolati ogni pochi fotogrammi)
var near_props_t := 0
# volo in ufo (ufo_flight.gd): macerie al posto degli edifici bombardati, luoghi della mappa non piu' costruiti
var ufo_rubble: Dictionary = {}      # id -> {chunk, p (coordinate del motore), r}
var ufo_gone_cells: Dictionary = {}  # cella del luogo di mappa -> true
var side_scroll_temporal_root: Node3D
var side_scroll_temporal_ufo: Node3D
var side_scroll_temporal_bubble: Node3D
var side_scroll_temporal_drops: Array[Node3D] = []
var side_scroll_temporal_center := Vector2.ZERO
var side_scroll_temporal_ground := 0.0
var side_scroll_temporal_smoke_next := 0.0
var side_scroll_temporal_laser_root: Node3D
var side_scroll_temporal_laser_parts: Dictionary = {}
var perf_on := OS.get_cmdline_user_args().has("--perf")
var perf_n := 0
var lamp_n := 0.0
var perf_proc := 0.0
var steady_clock := 0.0
var steady_n := 0
var steady_sum := 0.0
var perf_phys := 0.0
var no2d_done := false
var sharp_layer: CanvasLayer
var tilt_liv := 0


## IL CONTORNO SCURO (shaders/w3d_post.gdshader): di norma e' SPENTO (scelta dell'utente, 1 dic); si riaccende dal
## menu debug. Nelle scene notturne ha una soglia adattata al buio ("notte"), che vale solo se il contorno e' acceso
const CONTOUR := 0.32
var night_k := 0.0


func night_contour(k: float) -> void:
	night_k = k
	apply_contour()


## contrasto ed esposizione di una scena a se' (la scalata); photo(1.0, 1.0) rimette tutto com'era
## Il contrasto del mondo cupo (W3DWeather.CUPO) vale in tutto il gioco: la fotografia propria di una scena si somma
## prendendo il contrasto piu' forte e la luce piu' bassa fra le due.
var foto_own := Vector2(1.0, 1.0)
var _foto_ult := Vector2(-1.0, -1.0)
var foto_fissa := Vector2.ZERO      # la fotografia di una scena che non vuole il contrasto del mondo cupo (il rituale); zero = nessuna


func photo_fissa(contrast := 0.0, light := 0.0) -> void:
	foto_fissa = Vector2(contrast, light)
	foto_mostra()


func photo(contrast: float, light: float) -> void:
	foto_own = Vector2(contrast, light)
	foto_mostra()


func foto_mostra() -> void:
	if post_mat == null:
		return
	var cu: Array = W3DWeather.CUPO[W3DWeather.livello()]
	var v := Vector2(maxf(foto_own.x, float(cu[2])), minf(foto_own.y, float(cu[3])))
	if foto_fissa != Vector2.ZERO:
		v = foto_fissa
	if v == _foto_ult:
		return
	_foto_ult = v
	post_mat.set_shader_parameter("foto_contrasto", v.x)
	post_mat.set_shader_parameter("foto_luce", v.y)


## fattori del mondo cupo per le luci delle aree chiuse (dungeon, prigione): piu' scuro, ma senza spegnere le torce
func cupo_ambiente_k() -> float:
	return lerpf(1.0, float(W3DWeather.CUPO[W3DWeather.livello()][1]), 0.6)


func cupo_eroe_k() -> float:
	return lerpf(1.0, float(W3DWeather.CUPO[W3DWeather.livello()][4]), 0.5)


func apply_contour() -> void:
	if post_mat == null:
		return
	var on: bool = gm != null and bool(gm.settings.get("contorno", false))
	post_mat.set_shader_parameter("outline", CONTOUR if on else 0.0)
	post_mat.set_shader_parameter("notte", night_k if on else 0.0)
	var pen: int = int(gm.settings.get("pennellata", 0)) if gm != null else 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pennellata="):
			pen = int(a.substr(13))
	if load("res://scripts/miniatura.gd").attiva():
		pen = 5
	post_mat.set_shader_parameter("pennellata", pen)
	var tl: int = int(gm.settings.get("tiltshift", 0)) if gm != null else 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tiltshift="):
			tl = int(a.substr(12))
	if load("res://scripts/miniatura.gd").attiva():
		tl = 0
	tilt_liv = tl
	(tilt_rect.material as ShaderMaterial).set_shader_parameter("amount", [0.0, 0.5, 0.8, 1.0][clampi(tl, 0, 3)])
	(tilt_rect.material as ShaderMaterial).set_shader_parameter("raggio", [0.0, 3.5, 5.5, 8.0][clampi(tl, 0, 3)])
	tilt_rect.visible = active and tl > 0
	_apply_cel()
	_apply_inquieto()
	var trt: int = int(gm.settings.get("tratto", 0)) if gm != null else 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tratto="):
			trt = int(a.substr(9))
	Tratto.nel_gioco(self, trt)


## cell shading (menu debug): parametro globale letto dagli shader di personaggi e oggetti, dove si calcola la luce
## (prima di luci finte ed effetti). Col cell shading il contorno dei personaggi e' acceso.
var cel_attivo := false


var inquieto := false
var fade_cine := 0.0      # > 0: una cutscene allarga la visibilita del mondo (celle)


## le figure inquietanti (menu debug): shader senza contorno e le scene di scenes/personaggi/inquieti
func _apply_inquieto() -> void:
	var on: bool = gm != null and bool(gm.settings.get("inquieto", true))
	if on == inquieto:
		return
	inquieto = on
	Disegni.inquieto = on
	RenderingServer.global_shader_parameter_set("disegno_inquieto", 1.0 if on else 0.0)
	_contorno(cel_attivo)
	for id in dyn.keys():      # le figure gia in scena si rifanno
		_drop_dyn(id)


## Il contorno nero dei personaggi disegnati sono due passate in piu' su ogni pezzo: spento, restavano invisibili ma si disegnavano
## lo stesso (tre volte il lavoro per ogni figura). Qui si staccano dai materiali, e si riattaccano se il contorno si accende.
var _linee := {}      # id del materiale -> [materiale, passata del contorno]
var contorno_on := false


func _contorno(on: bool) -> void:
	contorno_on = on
	RenderingServer.global_shader_parameter_set("disegno_contorno", 1.0 if on else 0.0)
	for r: Array in _linee.values():
		(r[0] as ShaderMaterial).next_pass = r[1] if on else null


func _linee_via(radice: Node) -> void:
	for mi in radice.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).material_override as ShaderMaterial
		if m == null or m.next_pass == null or _linee.has(m.get_instance_id()):
			continue
		var linea := m.next_pass as ShaderMaterial
		if linea != null and linea.shader != null and linea.shader.resource_path.ends_with("disegno_linea.gdshader"):
			_linee[m.get_instance_id()] = [m, linea]
			if not contorno_on:
				m.next_pass = null


func _apply_cel() -> void:
	var on: bool = gm != null and int(gm.settings.get("stile", 0)) == 1
	var era := cel_attivo
	if on == era:
		return
	cel_attivo = on
	RenderingServer.global_shader_parameter_set("cel_shading", 1.0 if on else 0.0)
	if on:
		_contorno(true)
	else:
		_contorno(false)      # di base spento (Impostazioni progetto)


var test_done := false
var bub_shot_t := -1.0
var bub_shot_n := 0
var perf_t := 0.0
var perf_max := 0.0
var wframe := 0


## il mondo aperto e' generato dal motore 3D originale (stesse strade, case, cimiteri, erba), spostato sul mondo di gioco
var doors_seen: Dictionary = {}
var mm_t := 0.0


## true se il punto (coordinate del motore 3D) cade fuori dall'isola di gioco
func _edge_game(p: Vector2) -> bool:
	var c := Vector2i(floori(p.x + world_off.x), floori(p.y + world_off.y))
	if not gm.inb(c):
		return true
	var ei: int = gm.idx(c)
	# il fiume e' acqua come quella della costa (riva, niente piante sopra): la logica ferma li' l'eroe, quindi si deve vedere
	if (gm.water.size() > ei and gm.water[ei] == 1 and gm.bridge[ei] == 0) or PaesePalude.acqua(c):
		return true
	if bg_tid != -1 and OS.get_thread_caller_id() == bg_tid:
		return bg_map["outside"][ei] == 1 and bg_map["grid"][ei] == 0 and (bg_map["gen"] as Dictionary).has(Vector2i(c.x / gm.CH, c.y / gm.CH))
	return gm.outside[ei] == 1 and gm.grid[ei] == 0 and gm.gen_chunks.has(Vector2i(c.x / gm.CH, c.y / gm.CH))


func _river_game(p: Vector2) -> bool:
	var c := Vector2i(floori(p.x + world_off.x), floori(p.y + world_off.y))
	if PaesePalude.copre(c):
		return false
	return gm.inb(c) and gm.water.size() > gm.idx(c) and gm.water[gm.idx(c)] == 1 and gm.bridge[gm.idx(c)] == 0


## minimappa del mondo 3D: strade, case e bordo dell'isola nella finestra di 70x50 celle attorno al giocatore
## la minimappa si disegna su un altro thread: tremilacinquecento celle rilette tre volte al secondo davano ogni volta uno scatto
var _mm_lavoro := -1
var _mm_fatta: Array = []      # [immagine] appena il thread finisce


func _update_minimap() -> void:
	if _mm_lavoro >= 0:
		if not WorkerThreadPool.is_task_completed(_mm_lavoro):
			return
		WorkerThreadPool.wait_for_task_completion(_mm_lavoro)
		_mm_lavoro = -1
		if world_on and not _mm_fatta.is_empty():
			gm.mm3d = ImageTexture.create_from_image(_mm_fatta[0])
	if gm.SEEDS.is_empty() or gm.outside.size() != Game.MW * Game.MH or gm.water.size() != gm.outside.size():
		return
	var pc := Vector2i(floori(gm.player.position.x / 16.0), floori(gm.player.position.y / 16.0))
	# copie: le liste si condividono finche' nessuno le cambia, i dizionari sono piccoli
	var d := {"pc": pc, "fuori": gm.outside, "grid": gm.grid, "acqua": gm.water, "ponte": gm.bridge, "strada": gm.road, "gen": gm.gen_chunks.duplicate(),
		"a": segs_a, "b": segs_b, "w": segs_w, "porte": house_doors.values(), "off": world_off, "ch": gm.CH}
	_mm_fatta = []
	_mm_lavoro = WorkerThreadPool.add_task(_minimappa.bind(d, _mm_fatta))


func _minimappa(d: Dictionary, esito: Array) -> void:
	var W: int = Game.MW
	var H: int = Game.MH
	var cw := mini(70, W)
	var ch := mini(50, H)
	var pc: Vector2i = d["pc"]
	var ox := clampi(pc.x - cw / 2, 0, W - cw)
	var oy := clampi(pc.y - ch / 2, 0, H - ch)
	var fuori: PackedByteArray = d["fuori"]
	var grid: PackedByteArray = d["grid"]
	var acqua: PackedByteArray = d["acqua"]
	var ponte: PackedByteArray = d["ponte"]
	var strada: PackedByteArray = d["strada"]
	var gen: Dictionary = d["gen"]
	var lato: int = d["ch"]
	var off: Vector2 = d["off"]
	var im := Image.create(cw, ch, false, Image.FORMAT_RGBA8)
	im.fill(Color(0.07, 0.065, 0.07))
	for y in ch:
		for x in cw:
			var i := (oy + y) * W + ox + x
			if acqua[i] == 1 and ponte[i] == 0:
				im.set_pixel(x, y, Color(0.13, 0.3, 0.48))
			elif fuori[i] == 1 and grid[i] == 0 and gen.has(Vector2i((ox + x) / lato, (oy + y) / lato)):
				im.set_pixel(x, y, Color(0.02, 0.05, 0.08))
	var sa: PackedVector2Array = d["a"]
	var sb: PackedVector2Array = d["b"]
	var sw: PackedFloat32Array = d["w"]
	for i in sa.size():
		var a: Vector2 = sa[i] + off - Vector2(ox, oy)
		var b: Vector2 = sb[i] + off - Vector2(ox, oy)
		if maxf(a.x, b.x) < -2 or minf(a.x, b.x) > cw + 2 or maxf(a.y, b.y) < -2 or minf(a.y, b.y) > ch + 2:
			continue
		var steps := int(a.distance_to(b) * 1.5) + 1
		var hw := maxi(0, int(sw[i] * 0.5))
		for q in steps + 1:
			var pt := a.lerp(b, float(q) / steps)
			for dy in range(-hw, hw + 1):
				for dx in range(-hw, hw + 1):
					var px := int(pt.x) + dx
					var py := int(pt.y) + dy
					if px >= 0 and py >= 0 and px < cw and py < ch:
						var ci := (oy + py) * W + ox + px
						if not (fuori[ci] == 1 and grid[ci] == 0):
							im.set_pixel(px, py, Color(0.5, 0.45, 0.36))
	for y in ch:
		for x in cw:
			var ri := (oy + y) * W + ox + x
			if strada[ri] == 1 and acqua[ri] == 0 and not _road_hidden(Vector2i(ox + x, oy + y)):
				im.set_pixel(x, y, Color(0.5, 0.45, 0.36))
	for dv: Vector3 in d["porte"]:
		var hp := Vector2(dv.x, dv.y) + off - Vector2(ox, oy)
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var px2 := int(hp.x) + dx
				var py2 := int(hp.y) + dy
				if px2 >= 0 and py2 >= 0 and px2 < cw and py2 < ch:
					im.set_pixel(px2, py2, Color(0.55, 0.32, 0.2))
	esito.append(im)


## le figure disegnate si leggono dal disco in sottofondo, una alla volta: la prima comparsa di un mostro nuovo fermava il gioco
## anche mezzo secondo. Chi serve subito passa davanti; finche' non e' pronta la figura non si vede (succede a cinquanta celle)
var _fig_coda: Array = []
var _fig_ora := ""
var _fig_avviata := false


func _figure_in_arrivo() -> void:
	if not _fig_avviata:
		_fig_avviata = true
		for f in ResourceLoader.list_directory("res://scenes/personaggi"):
			if f.ends_with(".tscn"):
				_fig_coda.append(_fig_nome(f.trim_suffix(".tscn")))
	if _fig_ora != "":
		var path := "res://scenes/personaggi/%s.tscn" % _fig_ora
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		if st == ResourceLoader.THREAD_LOAD_LOADED and not disegno_scene.has(_fig_ora):
			disegno_scene[_fig_ora] = ResourceLoader.load_threaded_get(path)
		_fig_ora = ""
	while _fig_ora == "" and not _fig_coda.is_empty():
		var nm: String = _fig_coda.pop_front()
		if not disegno_scene.has(nm) and ResourceLoader.load_threaded_request("res://scenes/personaggi/%s.tscn" % nm, "PackedScene") == OK:
			_fig_ora = nm


func _fig_nome(nm: String) -> String:
	return "inquieti/" + nm if inquieto and ResourceLoader.exists("res://scenes/personaggi/inquieti/%s.tscn" % nm.get_file()) else nm


## la figura e' gia' in memoria? Se no la mette in cima alla coda
func _figura_pronta(nome: String) -> bool:
	var nm := _fig_nome(nome)
	if disegno_scene.has(nm):
		return true
	if nm != _fig_ora and (_fig_coda.is_empty() or _fig_coda[0] != nm):
		_fig_coda.erase(nm)
		_fig_coda.push_front(nm)
	return false


## al posto di un edificio bombardato: travi annerite, pietre, mozziconi di muro, braci e fumo
func ufo_make_rubble(o: W3DBuilder, p: Vector2, radius: float, lamps: Array) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector2i(roundi(p.x * 10.0), roundi(p.y * 10.0)))
	var colour_state := o.rn.state
	for i in int(radius * 9.0):
		var q := p + Vector2.from_angle(r.randf() * TAU) * sqrt(r.randf()) * radius
		var s := r.randf_range(0.25, 0.75)
		o.rock(Vector3(q.x, s * 0.3, q.y), Vector3(s * 1.4, s * 0.75, s * 1.2), Color(0.17, 0.15, 0.14) * r.randf_range(0.6, 1.5), 0.18, 0.45, r.randf() * TAU)
	for i in int(radius * 2.2):
		var q2 := p + Vector2.from_angle(r.randf() * TAU) * r.randf() * radius * 0.8
		var turn := Basis.from_euler(Vector3(r.randf_range(-0.5, 0.5), r.randf() * TAU, r.randf_range(-0.25, 0.25)))
		o.box(Transform3D(turn, Vector3(q2.x, r.randf_range(0.3, 0.9), q2.y)), Vector3(r.randf_range(1.4, 2.8), 0.2, 0.22), Color(0.09, 0.055, 0.04), 0.1, 8)
	for i in 3:
		var a := TAU * i / 3.0 + r.randf()
		var q3 := p + Vector2.from_angle(a) * radius * 0.75
		var tall := r.randf_range(0.5, 1.6)
		o.box(Transform3D(Basis(Vector3.UP, -a), Vector3(q3.x, tall * 0.5, q3.y)), Vector3(0.4, tall, r.randf_range(0.9, 1.8)), Color(0.16, 0.14, 0.13), 0.16, 8)
	for i in 4:
		var q4 := p + Vector2.from_angle(r.randf() * TAU) * r.randf() * radius * 0.6
		o.box(Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(q4.x, 0.42, q4.y)), Vector3(0.22, 0.14, 0.22), Color(1.0, 0.38, 0.08, 0.2), 0.0, 8)
	lamps.append(Vector4(p.x, 0.9, p.y, 1.3))
	o.smokes.append(Vector3(p.x, 0.8, p.y))
	o.rn.state = colour_state


## la porta di una casa distrutta non porta piu' da nessuna parte (W3DVivo la rida' quando la casa torna)
func ufo_drop_door(key) -> void:
	var dv: Vector3 = house_doors[key]
	house_doors.erase(key)
	doors_seen.erase(key)
	var gp := (house_door_orig.get(key, Vector2(dv.x, dv.y)) as Vector2) + world_off
	var dest := "int|house|%d|%d" % [roundi(gp.x), roundi(gp.y)]
	for i in range(gm.doors.size() - 1, -1, -1):
		if str(gm.doors[i]["dest"]) == dest:
			gm.doors.remove_at(i)


## le case generate dal motore 3D hanno una porta vera: diventa un ingresso per l'interno
var _porte_di: Array = []      # l'elenco della mappa per cui le porte sono state date


func _sync_doors() -> void:
	if not is_same(_porte_di, gm.map_doors):      # la logica ha rifatto il mondo e svuotato l'elenco: le porte si ridanno tutte
		_porte_di = gm.map_doors
		doors_seen.clear()
		for i in range(gm.doors.size() - 1, -1, -1):
			if gm.doors[i].has("r"):
				gm.doors.remove_at(i)
	for key in house_doors:
		if doors_seen.has(key):
			continue
		doors_seen[key] = true
		var dv: Vector3 = house_doors[key]
		var gp := Vector2(dv.x, dv.y) + world_off
		var og: Vector2 = (house_door_orig.get(key, Vector2(dv.x, dv.y)) as Vector2) + world_off      # casa spostata: stesso interno
		var dest := "int|house|%d|%d" % [roundi(og.x), roundi(og.y)]
		var out := gp + Vector2(cos(dv.z), -sin(dv.z)) * 2.4
		gm.doors.append({"pos": gp * 16.0, "hw": 0.0, "dest": dest, "cell": Vector2i(floori(out.x), floori(out.y)), "r": true})


func _world_update() -> void:
	_landmarks_update()
	if gmap_dirty and gmap_tex != null:
		gmap_tex.update(gmap_img)
		nmap_tex.update(nmap_img)
		gmap_dirty = false
	_sync_doors()
	var sp := pos
	pos = sp - world_off
	wframe += 1
	if wframe % 5 == 1:
		_stream(false)
	_flush_rebuilds(get_process_delta_time())
	if not ufo_holes.is_empty():
		W3DVivo.aggiorna(self)
	_run_jobs(45.0 if job_boost else (12.0 if fpv else (7.0 if gm.ufo != null else (6.0 if not pins.is_empty() or vasto.z > 0.0 else 3.5))))
	pos = sp
	for k in chunks:
		var nd: Node3D = chunks[k]["node"]
		if not nd.has_meta("off"):
			nd.position = Vector3(world_off.x, 0.0, world_off.y)
			nd.set_meta("off", true)


func _world_prop_key(p: Vector2) -> String:
	return "w3d:%d,%d" % [roundi(p.x * 100.0), roundi(p.y * 100.0)]


# ------------------------------------------------------------------ dalla vista dall'alto a quella di fianco, e ritorno
## La camera non stacca: scende girando attorno a Kilgore (niente rollio: solo inclinazione e giro) fino alla vista di
## fianco, e alla fine della strada risale. Intanto luce, curvatura e taglio degli oggetti davanti cambiano con lei.
const PASS_GIU := 2.3
const PASS_SU := 1.9
const PASS_TAGLIO := 30.0           # celle: da dove parte il taglio, oltre la camera, prima di arrivare alla strada

var pass_t := -1.0                  # negativo: nessun passaggio in corso
var pass_dur := PASS_GIU
var _pass_road: SideRoad = null     # solo in risalita: la strada appena lasciata
var _pass_lato := Vector2.ZERO
var _pass_da := {}                  # la posa di partenza, attorno all'eroe
var _pass_eroe := Vector2.ZERO
var _pass_meta := Transform3D.IDENTITY      # la camera d'arrivo, com'e' senza il passaggio
var _pass_prima := true


func passaggio_in_corso() -> bool:
	return pass_t >= 0.0


## "eroe": dove sta Kilgore in questo momento; "strada": quella che si lascia, nullo quando si entra
func passaggio_inizia(eroe: Vector2, strada: SideRoad) -> void:
	_passaggio_fine()
	if fpv or vr_tavolo or not world_on or cam.projection != Camera3D.PROJECTION_PERSPECTIVE or not cam.current:
		return
	pass_t = 0.0
	pass_dur = PASS_SU if strada != null else PASS_GIU
	_pass_road = strada
	_pass_lato = strada.toward() if strada != null else Vector2.ZERO
	_pass_eroe = eroe
	_pass_prima = true
	_pass_da = _posa_attorno(cam.transform, eroe / Game.TS)
	_pass_da["fov"] = cam.fov
	if (_pass_da["scarto"] as Vector3).length() > 14.0:      # la camera non era ancora su di lui (teletrasporto)
		pass_t = -1.0
		_pass_road = null


func _passaggio_fine() -> void:
	if pass_t < 0.0:
		return
	pass_t = -1.0
	if _pass_road != null:
		_pass_road.stringi()
		_pass_road = null
		mat_prop.set_shader_parameter("side_cut_exempt", 1.0)
		if not _pass_prima:
			cam.transform = _pass_meta
		cam.near = 2.0


## quanto si e' di fianco: 0 dall'alto, 1 di lato
func lato_k() -> float:
	var lato: bool = gm.side_road != null
	if pass_t < 0.0:
		return 1.0 if lato else 0.0
	var t := clampf(pass_t / pass_dur, 0.0, 1.0)
	var k := t * t * t * (t * (t * 6.0 - 15.0) + 10.0)
	return k if lato else 1.0 - k


## risalendo la curvatura del mondo torna a poco a poco (scendendo ci pensa "curve")
func _curva_k() -> float:
	return 1.0 - lato_k() if pass_t >= 0.0 and gm.side_road == null else 1.0


## una camera detta come inclinazione, giro, distanza e scarto dall'eroe
func _posa_attorno(tr: Transform3D, cella: Vector2) -> Dictionary:
	var avanti := -tr.basis.z.normalized()
	var piano := Vector2(avanti.x, avanti.z)
	if piano.length() < 0.05:      # a piombo il giro si legge dall'alto dello schermo
		piano = Vector2(tr.basis.y.x, tr.basis.y.z)
	var centro := Vector3(cella.x, elev_at(cella.x, cella.y), cella.y)
	var dist := maxf((centro - tr.origin).dot(avanti), 1.0)
	return {"incl": asin(clampf(avanti.y, -1.0, 1.0)), "giro": atan2(-piano.x, -piano.y), "dist": dist, "scarto": tr.origin + avanti * dist - centro}


## prima che la camera d'arrivo si aggiorni: le si rende la sua posa, non quella mostrata
func _passaggio_prima(dt: float) -> void:
	if pass_t < 0.0:
		return
	if gm.player.position.distance_to(_pass_eroe) > 12.0 * Game.TS:      # spostato altrove (menu debug, uscita da una prova): si stacca
		_passaggio_fine()
		return
	if gm.side_road == null and _pass_prima:      # se all'uscita Kilgore e' stato spostato un poco, la camera non scatta con lui
		var q0 := _pass_eroe / Game.TS
		var q1: Vector2 = gm.player.position / Game.TS
		_pass_da["scarto"] += Vector3(q0.x - q1.x, elev_at(q0.x, q0.y) - elev_at(q1.x, q1.y), q0.y - q1.y)
	_pass_eroe = gm.player.position
	if gm.side_road != null:
		if gm.state == "play":
			pass_t += minf(dt, 0.034)      # un fotogramma lungo non deve mangiarsi la discesa
	else:
		pass_t += minf(dt, 0.034)
		if _pass_prima:
			var ang := deg_to_rad(float(TILTS[tilt_i]))
			cam.rotation = Vector3(-ang, 0.0, 0.0)
			cam.position.y = cam_h * sin(ang) + elev_y
		else:
			cam.transform = _pass_meta
	if pass_t >= pass_dur:
		_passaggio_fine()


func _passaggio_dopo() -> void:
	if pass_t < 0.0:
		return
	_pass_meta = cam.transform
	_pass_prima = false
	var k := lato_k()
	if gm.side_road != null:
		_pass_lato = gm.side_road.toward()
	else:
		k = 1.0 - k
	var cella: Vector2 = gm.player.position / Game.TS
	var a := _pass_da
	var b := _posa_attorno(cam.transform, cella)
	cam.rotation = Vector3(lerpf(a["incl"], b["incl"], k), lerp_angle(a["giro"], b["giro"], k), 0.0)
	var centro := Vector3(cella.x, elev_at(cella.x, cella.y), cella.y) + (a["scarto"] as Vector3).lerp(b["scarto"], k)
	cam.position = centro + cam.basis.z * lerpf(a["dist"], b["dist"], k)
	# mai sotto una collina, ma senza toccare gli estremi
	var sotto := elev_at(cam.position.x, cam.position.z) + 1.5
	cam.position.y = maxf(cam.position.y, sotto)
	cam.fov = lerpf(a["fov"], cam.fov, k)
	cam.near = 0.3
	# cio' che sta fra la camera e la strada sparisce a partire dalla camera, non tutto insieme
	var lato := lato_k()
	mat_chr.set_shader_parameter("side_cut_exempt", 1.0)
	mat_prop.set_shader_parameter("side_cut_exempt", 0.0)
	if lato > 0.06:
		var q := cella + _pass_lato * PASS_TAGLIO * (1.0 - smoothstep(0.06, 0.7, lato))
		RenderingServer.global_shader_parameter_set("w3d_side_cut", Vector4(q.x, q.y, _pass_lato.x, _pass_lato.y))
	else:
		RenderingServer.global_shader_parameter_set("w3d_side_cut", Vector4.ZERO)


func side_scroll_props_begin() -> void:
	if side_scroll_saved_curve < 0.0:
		side_scroll_saved_curve = fpv_curve_saved if fpv else curve
	side_scroll_prop_changes.clear()
	side_scroll_dirty_chunks.clear()


func side_scroll_props_restore() -> void:
	if side_scroll_saved_curve >= 0.0:
		curve = side_scroll_saved_curve
		side_scroll_saved_curve = -1.0
	if side_scroll_prop_changes.is_empty():
		return
	var broken: Dictionary = gm.persist.get("broken", {})
	var hp_map: Dictionary = gm.persist.get("w3d_hp", {})
	for key in side_scroll_prop_changes:
		var saved: Dictionary = side_scroll_prop_changes[key]
		if bool(saved["broken"]):
			broken[key] = true
		else:
			broken.erase(key)
		if bool(saved["has_hp"]):
			hp_map[key] = saved["hp"]
		else:
			hp_map.erase(key)
		var hidden_key: Vector2i = saved["hidden_key"]
		if bool(saved["hidden"]):
			ed_hide_keys[hidden_key] = true
		else:
			ed_hide_keys.erase(hidden_key)
	gm.persist["broken"] = broken
	gm.persist["w3d_hp"] = hp_map
	for ck in side_scroll_dirty_chunks:
		_rebuild_world_chunk(ck)
	if not side_scroll_dirty_chunks.is_empty():
		_run_jobs(3.0)
	side_scroll_prop_changes.clear()
	side_scroll_dirty_chunks.clear()


func side_scroll_temporal_begin(center: Vector2) -> void:
	side_scroll_temporal_clear()
	side_scroll_temporal_center = center
	side_scroll_temporal_ground = elev_at(center.x, center.y)
	side_scroll_temporal_root = Node3D.new()
	side_scroll_temporal_root.name = "TemporalClearing"
	vp.add_child(side_scroll_temporal_root)
	side_scroll_temporal_bubble = null
	side_scroll_temporal_smoke_next = 0.0
	post_mat.set_shader_parameter("fisheye", TEMPORAL_FISHEYE)
	var ufo_mesh_instance := MeshInstance3D.new()
	ufo_mesh_instance.mesh = W3DCine.ufo_mesh()
	var ufo_material := _side_scroll_temporal_material(mat_prop) as ShaderMaterial
	ufo_material.set_shader_parameter("curve", 0.0)
	ufo_material.set_shader_parameter("fade_a", 90.0)
	ufo_material.set_shader_parameter("fade_b", 110.0)
	ufo_mesh_instance.material_override = ufo_material
	ufo_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	ufo_mesh_instance.scale = Vector3.ONE * 0.8
	ufo_mesh_instance.position = Vector3(center.x, side_scroll_temporal_ground + TEMPORAL_UFO_HEIGHT, center.y)
	side_scroll_temporal_root.add_child(ufo_mesh_instance)
	side_scroll_temporal_ufo = ufo_mesh_instance


func _side_scroll_temporal_material(source: ShaderMaterial) -> ShaderMaterial:
	var material := source.duplicate() as ShaderMaterial
	material.set_shader_parameter("side_cut_exempt", 1.0)
	return material


func side_scroll_temporal_add_drop(kind: String, target: Vector2, is_weapon: bool) -> Dictionary:
	if side_scroll_temporal_root == null or not W3DChrono.has(kind):
		return {}
	var visual := Node3D.new()
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = W3DChrono.mesh(kind)
	mesh_instance.material_override = _side_scroll_temporal_material(mat_prop)
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.add_child(mesh_instance)
	visual.position = Vector3(side_scroll_temporal_center.x, 8.2, side_scroll_temporal_center.y)
	side_scroll_temporal_root.add_child(visual)
	side_scroll_temporal_drops.append(visual)
	# bolla e ombra si riciclano: crearle (una trentina di nodi e di materiali) a ogni oggetto dava un micro-blocco a ogni ondata
	var bubble: Node3D = null
	while bubble == null and not drop_bubble_pool.is_empty():
		var pb = drop_bubble_pool.pop_back()
		if is_instance_valid(pb) and (pb as Node).get_parent() == side_scroll_temporal_root:
			bubble = pb
	if bubble != null:
		bubble.position = visual.position
		bubble.visible = false
		side_scroll_temporal_drops.append(bubble)
	else:
		bubble = Node3D.new()
		bubble.name = "TemporalDropBubble"
		bubble.position = visual.position
		bubble.visible = false
		bubble.set_meta("rig", _make_bubble_rig(bubble, Color(0.5, 0.85, 1.0)))
		side_scroll_temporal_root.add_child(bubble)
		side_scroll_temporal_drops.append(bubble)
	var spool: Array = drop_shadow_pool_w if is_weapon else drop_shadow_pool_n
	while not spool.is_empty():
		var ps = spool.pop_back()
		if is_instance_valid(ps) and (ps as Node).get_parent() == side_scroll_temporal_root:
			(ps as Node3D).position = Vector3(target.x, elev_at(target.x, target.y) + 0.05, target.y)
			(ps as Node3D).visible = false
			side_scroll_temporal_drops.append(ps)
			return {"visual": visual, "shadow": ps, "bubble": bubble}
	var shadow := Node3D.new()
	var shadow_color := Color(0.25, 1.0, 0.5) if is_weapon else Color(1.0, 0.14, 0.1)
	if drop_fill_mesh == null:
		drop_fill_mesh = CylinderMesh.new()
		drop_fill_mesh.top_radius = 1.6
		drop_fill_mesh.bottom_radius = 1.6
		drop_fill_mesh.height = 0.025
		drop_fill_mesh.radial_segments = 64
		drop_ring_mesh = TorusMesh.new()
		drop_ring_mesh.inner_radius = 0.08
		drop_ring_mesh.outer_radius = 2.25
		drop_ring_mesh.rings = 24
		drop_ring_mesh.ring_segments = 48
	var fill_mesh := drop_fill_mesh
	var fill := MeshInstance3D.new()
	fill.mesh = fill_mesh
	var fill_material := StandardMaterial3D.new()
	fill_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fill_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	fill_material.albedo_color = Color(shadow_color.r, shadow_color.g, shadow_color.b, 0.035)
	fill_material.emission_enabled = true
	fill_material.emission = shadow_color
	fill_material.emission_energy_multiplier = 0.08
	fill.material_override = fill_material
	fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.add_child(fill)
	var ring_mesh := drop_ring_mesh
	var ring := MeshInstance3D.new()
	ring.mesh = ring_mesh
	var ring_material := fill_material.duplicate() as StandardMaterial3D
	ring_material.albedo_color = Color(shadow_color.r, shadow_color.g, shadow_color.b, 0.16)
	ring_material.emission_energy_multiplier = 0.18
	ring.material_override = ring_material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.add_child(ring)
	shadow.set_meta("fill_material", fill_material)
	shadow.set_meta("ring_material", ring_material)
	shadow.set_meta("is_weapon", is_weapon)
	shadow.position = Vector3(target.x, elev_at(target.x, target.y) + 0.05, target.y)
	shadow.visible = false
	side_scroll_temporal_root.add_child(shadow)
	side_scroll_temporal_drops.append(shadow)
	return {"visual": visual, "shadow": shadow, "bubble": bubble}


func side_scroll_temporal_update_bubble(bubble: Node3D, at: Vector3, radius: float, time: float, shown: bool) -> void:
	if not is_instance_valid(bubble):
		return
	bubble.position = at
	bubble.visible = shown and radius > 0.03
	var rig: Dictionary = bubble.get_meta("rig", {})
	if not rig.is_empty():
		_animate_bubble_rig(rig, radius, time, 1.0)


var drop_bubble_pool: Array = []
var drop_shadow_pool_w: Array = []
var drop_shadow_pool_n: Array = []


func side_scroll_temporal_remove_drop(visual: Node3D, shadow: Node3D, bubble: Node3D = null) -> void:
	for node in [visual, shadow, bubble]:
		side_scroll_temporal_drops.erase(node)
	if is_instance_valid(visual):
		visual.queue_free()
	if is_instance_valid(bubble):
		bubble.visible = false
		drop_bubble_pool.append(bubble)
	if is_instance_valid(shadow):
		shadow.visible = false
		if bool(shadow.get_meta("is_weapon", false)):
			drop_shadow_pool_w.append(shadow)
		else:
			drop_shadow_pool_n.append(shadow)


func side_scroll_temporal_update_shadow(shadow: Node3D, target: Vector2, warning: float, time: float) -> void:
	if not is_instance_valid(shadow):
		return
	shadow.position = Vector3(target.x, elev_at(target.x, target.y) + 0.05, target.y)
	shadow.visible = warning >= 0.3
	var pulse := 0.55 + absf(sin(time * 8.0)) * 0.45
	var alpha := lerpf(0.03, 0.22, warning) * pulse
	var fill_material := shadow.get_meta("fill_material") as StandardMaterial3D
	var ring_material := shadow.get_meta("ring_material") as StandardMaterial3D
	var color := Color(0.25, 1.0, 0.5) if bool(shadow.get_meta("is_weapon")) else Color(1.0, 0.14, 0.1)
	fill_material.albedo_color = Color(color.r, color.g, color.b, alpha * 0.2)
	ring_material.albedo_color = Color(color.r, color.g, color.b, alpha)
	shadow.scale = Vector3.ONE * (1.05 + pulse * 0.15)


func side_scroll_temporal_add_shot(family: String, start: Vector3) -> Node3D:
	if side_scroll_temporal_root == null:
		return null
	var shot := Node3D.new()
	shot.position = start
	var body_material := _temporal_projectile_material(Color(0.24, 0.29, 0.22), Color(0.0, 0.0, 0.0))
	var metal_material := _temporal_projectile_material(Color(0.75, 0.7, 0.47), Color(0.0, 0.0, 0.0))
	match family:
		"rocket":
			_temporal_projectile_piece(shot, _temporal_cylinder(0.18, 0.9), Vector3.ZERO, Vector3(-PI * 0.5, 0.0, 0.0), body_material)
			_temporal_projectile_piece(shot, _temporal_cone(0.19, 0.35), Vector3(0.0, 0.0, -0.61), Vector3(-PI * 0.5, 0.0, 0.0), metal_material)
			_temporal_projectile_piece(shot, _temporal_cone(0.11, 0.42), Vector3(0.0, 0.0, 0.62), Vector3(PI * 0.5, 0.0, 0.0), _temporal_projectile_material(Color(1.0, 0.34, 0.08), Color(1.0, 0.16, 0.025)))
			for side in [-1.0, 1.0]:
				_temporal_projectile_piece(shot, _temporal_box(Vector3(0.32, 0.035, 0.22)), Vector3(side * 0.18, 0.0, 0.28), Vector3.ZERO, body_material)
		"shotgun":
			_temporal_projectile_piece(shot, _temporal_cylinder(0.13, 0.52), Vector3.ZERO, Vector3(-PI * 0.5, 0.0, 0.0), _temporal_projectile_material(Color(0.68, 0.12, 0.08), Color(0.32, 0.025, 0.01)))
			_temporal_projectile_piece(shot, _temporal_cylinder(0.14, 0.12), Vector3(0.0, 0.0, -0.24), Vector3(-PI * 0.5, 0.0, 0.0), metal_material)
			_temporal_projectile_piece(shot, _temporal_cylinder(0.11, 0.09), Vector3(0.0, 0.0, 0.29), Vector3(-PI * 0.5, 0.0, 0.0), metal_material)
		"pistol":
			_temporal_projectile_piece(shot, _temporal_cylinder(0.1, 0.28), Vector3.ZERO, Vector3(-PI * 0.5, 0.0, 0.0), _temporal_projectile_material(Color(0.86, 0.68, 0.24), Color(0.45, 0.28, 0.05)))
			_temporal_projectile_piece(shot, _temporal_cone(0.1, 0.18), Vector3(0.0, 0.0, -0.23), Vector3(-PI * 0.5, 0.0, 0.0), metal_material)
		"laserpistol":
			var red_material := _temporal_projectile_material(Color(1.0, 0.18, 0.12), Color(1.0, 0.05, 0.02))
			_temporal_projectile_piece(shot, _temporal_cylinder(0.08, 1.1), Vector3.ZERO, Vector3(-PI * 0.5, 0.0, 0.0), red_material)
			_temporal_projectile_piece(shot, _temporal_cylinder(0.035, 1.2), Vector3.ZERO, Vector3(-PI * 0.5, 0.0, 0.0), _temporal_projectile_material(Color(1.0, 0.85, 0.8), Color(1.0, 0.6, 0.5)))
		"plasma":
			var plasma_material := _temporal_projectile_material(Color(0.28, 0.24, 0.72), Color(0.28, 0.12, 1.0))
			var core_material := _temporal_projectile_material(Color(0.75, 0.96, 1.0), Color(0.24, 0.9, 1.0))
			_temporal_projectile_piece(shot, _temporal_cylinder(0.16, 0.72), Vector3.ZERO, Vector3(-PI * 0.5, 0.0, 0.0), plasma_material)
			_temporal_projectile_piece(shot, _temporal_cone(0.2, 0.38), Vector3(0.0, 0.0, -0.48), Vector3(-PI * 0.5, 0.0, 0.0), core_material)
			_temporal_projectile_piece(shot, _temporal_box(Vector3(0.56, 0.045, 0.055)), Vector3.ZERO, Vector3.ZERO, core_material)
			_temporal_projectile_piece(shot, _temporal_box(Vector3(0.045, 0.56, 0.055)), Vector3.ZERO, Vector3.ZERO, core_material)
		_:
			return null
	side_scroll_temporal_root.add_child(shot)
	side_scroll_temporal_drops.append(shot)
	return shot


func _temporal_projectile_piece(parent: Node3D, mesh: Mesh, position: Vector3, rotation: Vector3, material: StandardMaterial3D) -> void:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.position = position
	piece.rotation = rotation
	piece.material_override = material
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)


func _temporal_projectile_material(color: Color, emission: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	if emission != Color(0.0, 0.0, 0.0):
		material.emission_enabled = true
		material.emission = emission
		material.emission_energy_multiplier = 1.7
	return material


func _temporal_cylinder(radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	return mesh


func _temporal_cone(radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = 0.0
	mesh.height = height
	mesh.radial_segments = 8
	return mesh


func _temporal_box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


func side_scroll_temporal_update_shot(shot: Node3D, position: Vector3, direction: Vector3) -> void:
	if is_instance_valid(shot):
		shot.position = position
		if direction.length_squared() > 0.001:
			var up := Vector3.FORWARD if absf(direction.normalized().dot(Vector3.UP)) > 0.95 else Vector3.UP
			shot.look_at(position + direction, up)


func side_scroll_temporal_remove_shot(shot: Node3D) -> void:
	side_scroll_temporal_drops.erase(shot)
	if is_instance_valid(shot):
		shot.queue_free()


func _temporal_laser_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = Color(color.r, color.g, color.b)
	material.emission_energy_multiplier = 1.8
	return material


func side_scroll_temporal_update_laser(start: Vector3, end: Vector3, time: float, charge: float, active: bool) -> void:
	if not is_instance_valid(side_scroll_temporal_root):
		return
	if not is_instance_valid(side_scroll_temporal_laser_root):
		side_scroll_temporal_laser_root = Node3D.new()
		side_scroll_temporal_laser_root.name = "TemporalLaser"
		side_scroll_temporal_root.add_child(side_scroll_temporal_laser_root)
		var unit_beam := CylinderMesh.new()
		unit_beam.top_radius = 1.0
		unit_beam.bottom_radius = 1.0
		unit_beam.height = 1.0
		unit_beam.radial_segments = 48
		for key in ["outer", "core"]:
			var beam := MeshInstance3D.new()
			beam.mesh = unit_beam
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var material := _temporal_laser_material(Color(0.3, 0.85, 1.0, 0.7))
			beam.material_override = material
			side_scroll_temporal_laser_root.add_child(beam)
			side_scroll_temporal_laser_parts[key] = beam
			side_scroll_temporal_laser_parts[key + "_material"] = material
		var impact := Node3D.new()
		side_scroll_temporal_laser_root.add_child(impact)
		side_scroll_temporal_laser_parts["impact"] = impact
		var impact_material := _temporal_laser_material(Color(0.3, 0.85, 1.0, 0.35))
		side_scroll_temporal_laser_parts["impact_material"] = impact_material
		var disc_mesh := CylinderMesh.new()
		disc_mesh.top_radius = 0.75
		disc_mesh.bottom_radius = 0.75
		disc_mesh.height = 0.025
		disc_mesh.radial_segments = 48
		var disc := MeshInstance3D.new()
		disc.mesh = disc_mesh
		disc.material_override = impact_material
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		impact.add_child(disc)
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 0.06
		ring_mesh.outer_radius = 1.1
		ring_mesh.rings = 32
		ring_mesh.ring_segments = 64
		var ring := MeshInstance3D.new()
		ring.mesh = ring_mesh
		ring.material_override = impact_material
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		impact.add_child(ring)
		var light := OmniLight3D.new()
		light.omni_range = 4.0
		impact.add_child(light)
		side_scroll_temporal_laser_parts["light"] = light
	side_scroll_temporal_laser_root.visible = true
	var direction := end - start
	var length := direction.length()
	if length < 0.05:
		side_scroll_temporal_laser_root.visible = false
		return
	var pulse := 0.9 + sin(time * 31.0) * 0.1
	var outer_width := (0.20 * pulse) if active else lerpf(0.018, 0.045, charge)
	var core_width := (0.065 * pulse) if active else lerpf(0.006, 0.014, charge)
	var beam_color := Color(0.25, 0.85, 1.0) if active else Color(1.0, 0.38, 0.10)
	for key in ["outer", "core"]:
		var beam := side_scroll_temporal_laser_parts[key] as MeshInstance3D
		beam.position = (start + end) * 0.5
		beam.quaternion = Quaternion(Vector3.UP, direction / length)
		var width := outer_width if key == "outer" else core_width
		beam.scale = Vector3(width, length, width)
		var material := side_scroll_temporal_laser_parts[key + "_material"] as StandardMaterial3D
		var color := beam_color if key == "outer" or not active else Color(0.82, 0.98, 1.0)
		material.albedo_color = Color(color.r, color.g, color.b, (0.28 if key == "outer" else 0.5) if active else 0.12 + charge * 0.28)
		material.emission = color
	var impact := side_scroll_temporal_laser_parts["impact"] as Node3D
	impact.position = end
	impact.scale = Vector3.ONE * ((0.55 + charge * 0.45) if not active else 1.0 + sin(time * 18.0) * 0.12)
	var impact_material := side_scroll_temporal_laser_parts["impact_material"] as StandardMaterial3D
	impact_material.albedo_color = Color(beam_color.r, beam_color.g, beam_color.b, 0.35 if active else 0.12 + charge * 0.3)
	impact_material.emission = beam_color
	var light := side_scroll_temporal_laser_parts["light"] as OmniLight3D
	light.light_color = beam_color
	light.light_energy = 2.2 * pulse if active else 0.3 + charge * 0.7


func side_scroll_temporal_hide_laser() -> void:
	if is_instance_valid(side_scroll_temporal_laser_root):
		side_scroll_temporal_laser_root.visible = false


func side_scroll_temporal_impact(position: Vector3, size_scale: float = 1.0) -> void:
	if not is_instance_valid(side_scroll_temporal_root):
		return
	var explosion := W3DCine.new()
	explosion.sk = self
	explosion.explosion3d(position, 100, "TemporalUfoImpact", size_scale)
	if gm != null:
		gm.shake(2.5)


## spostamento dell'ufo che volteggia (serve anche per sapere dove sara' fra un attimo)
static func ufo_flight_offset(phase: float) -> Vector3:
	return Vector3(sin(phase * 0.62) * 6.4 + sin(phase * 1.57) * 1.5, sin(phase * 0.93) * 1.7, cos(phase * 0.47) * 5.2 + sin(phase * 1.21) * 1.3)


var side_scroll_ufo_hurt_t := 0.0
var side_scroll_saved_curve := -1.0


## colpito: sbanda e perde un filo di fumo
func side_scroll_temporal_ufo_hurt() -> void:
	side_scroll_ufo_hurt_t = 1.0
	if is_instance_valid(side_scroll_temporal_ufo) and is_instance_valid(side_scroll_temporal_root):
		var smoke := _make_smoke(Vector3.ZERO, true)
		smoke.position = side_scroll_temporal_ufo.position
		side_scroll_temporal_root.add_child(smoke)
		smoke.finished.connect(smoke.queue_free)


func side_scroll_temporal_update(time: float, escaping := false, escape_progress := 0.0, flight := 0.0, phase := 0.0) -> void:
	if is_instance_valid(side_scroll_temporal_ufo) and not escaping:
		side_scroll_ufo_hurt_t = maxf(0.0, side_scroll_ufo_hurt_t - get_process_delta_time())
		var off := ufo_flight_offset(phase) * flight
		var vel := (ufo_flight_offset(phase + 0.12) - ufo_flight_offset(phase - 0.12)) * flight / 0.24
		var jolt := side_scroll_ufo_hurt_t * side_scroll_ufo_hurt_t
		side_scroll_temporal_ufo.position = Vector3(side_scroll_temporal_center.x, side_scroll_temporal_ground + TEMPORAL_UFO_HEIGHT, side_scroll_temporal_center.y) + off + Vector3(sin(time * 40.0), cos(time * 33.0), sin(time * 29.0)) * jolt * 0.5
		side_scroll_temporal_ufo.rotation = Vector3(vel.z * 0.045 + sin(time * 22.0) * jolt * 0.4, time * 0.3, -vel.x * 0.045 + cos(time * 19.0) * jolt * 0.4)
		side_scroll_temporal_ufo.scale = Vector3.ONE * 0.8
		return
	if is_instance_valid(side_scroll_temporal_ufo):
		var progress := clampf(escape_progress, 0.0, 1.0) if escaping else 0.0
		side_scroll_temporal_ufo.position = Vector3(
			side_scroll_temporal_center.x + sin(time * 7.0) * progress * 3.2,
			side_scroll_temporal_ground + TEMPORAL_UFO_HEIGHT + progress * 20.0 + sin(time * 9.0) * progress * 0.7,
			side_scroll_temporal_center.y + progress * 12.0 + cos(time * 6.0) * progress * 1.8
		)
		side_scroll_temporal_ufo.rotation = Vector3(
			cos(time * 5.0) * progress * 0.16,
			time * 0.3 + progress * TAU,
			sin(time * 7.0) * progress * 0.2
		)
		side_scroll_temporal_ufo.scale = Vector3.ONE * 0.8 * (1.0 - progress * 0.75)
		if escaping and time >= side_scroll_temporal_smoke_next:
			side_scroll_temporal_smoke_next = time + 0.2
			var smoke := _make_smoke(Vector3.ZERO, true)
			smoke.name = "TemporalEscapeSmoke"
			smoke.position = side_scroll_temporal_ufo.position + Vector3(randf_range(-0.2, 0.2), -0.5, -0.7)
			side_scroll_temporal_root.add_child(smoke)
			smoke.finished.connect(smoke.queue_free)


func side_scroll_temporal_clear() -> void:
	if ufo_show_active() and not cine.own_stage:
		cine.finish(false)
	if is_instance_valid(side_scroll_temporal_root):
		side_scroll_temporal_root.queue_free()
	side_scroll_temporal_root = null
	side_scroll_temporal_ufo = null
	side_scroll_temporal_bubble = null
	side_scroll_temporal_drops.clear()
	drop_bubble_pool.clear()
	drop_shadow_pool_w.clear()
	drop_shadow_pool_n.clear()
	side_scroll_temporal_center = Vector2.ZERO
	side_scroll_temporal_ground = 0.0
	side_scroll_temporal_smoke_next = 0.0
	side_scroll_temporal_laser_root = null
	side_scroll_temporal_laser_parts.clear()
	post_mat.set_shader_parameter("fisheye", 0.0)
	if mat_chr != null:
		mat_chr.set_shader_parameter("side_cut_exempt", 0.0)


## Distruggere un oggetto lo toglie dalla mesh del suo blocco: niente rigenerazione del mondo, solo le facce di quell'oggetto
## spariscono dalla mesh degli oggetti (e la sua collisione). Piu' oggetti rotti nello stesso blocco = un solo aggiornamento.
## Dove non e' possibile (blocchi con squarci, pezzi tolti, modifiche dell'editor) si rifa il blocco, come prima.
var pending_cut: Dictionary = {}      # blocco -> [pezzi da togliere]
var pending_rebuild: Dictionary = {}


func _queue_cut(k: Vector2i, kind: String, key_pos: Vector2) -> void:
	var ch: Dictionary = chunks.get(k, {})
	if ch.is_empty() or not bool(ch.get("slice", false)):
		pending_rebuild[k] = true
		return
	var found = null
	for piece: Dictionary in ch["pieces"]:
		if str(piece["kind"]) == kind and (piece["p"] as Vector2).distance_to(key_pos) < 0.01:
			found = piece
			break
	if found == null:
		pending_rebuild[k] = true
		return
	var items: Array = ch["breakables"]
	for i in range(items.size() - 1, -1, -1):
		if (items[i]["pos"] as Vector2).distance_to(key_pos) < 0.01 and str(items[i]["kind"]) == kind:
			items.remove_at(i)
	if not pending_cut.has(k):
		pending_cut[k] = []
	(pending_cut[k] as Array).append(found)


func _flush_rebuilds(_dt: float) -> void:
	if not pending_cut.is_empty():
		var k: Vector2i = pending_cut.keys()[0]
		var list: Array = pending_cut[k]
		pending_cut.erase(k)
		_cut_now(k, list)
	elif not pending_rebuild.is_empty():
		var k2: Vector2i = pending_rebuild.keys()[0]
		pending_rebuild.erase(k2)
		_rebuild_world_chunk(k2)


## toglie dalla mesh degli oggetti di un blocco le facce dei pezzi rotti e aggiorna gli indici degli altri pezzi
func _cut_now(k: Vector2i, list: Array) -> void:
	var ch: Dictionary = chunks.get(k, {})
	if ch.is_empty():
		return
	W3DVivo._rimetti_blocco(self, ch)      # gli indici stanno per cambiare
	var o: W3DBuilder = ch["o"]
	var spans: Array = []
	for piece: Dictionary in list:
		if not (ch["pieces"] as Array).has(piece):
			continue
		spans.append(Vector2i(int(piece["v0"]), int(piece["v1"])))
		for cl in piece["cols"]:
			for i in range((ch["cols"] as Array).size() - 1, -1, -1):
				if is_same((ch["cols"] as Array)[i], cl):
					(ch["cols"] as Array).remove_at(i)
		colli_cambiati(ch)
		(ch["pieces"] as Array).erase(piece)
	if spans.is_empty():
		return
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
	_scala_pezzi(o, spans)      # gli altri pezzi: i loro indici scalano di quanto e' stato tolto prima di loro
	o.v = nv
	o.c = nc
	o.mt = nm
	(ch["omi"] as MeshInstance3D).mesh = o.mesh()
	W3DVivo.riapplica(self, k)


var blocchi_nuovi := false      # con quale grafica sono costruiti i blocchi del mondo


func _lontano(k: Vector2i) -> float:
	var n: Node3D = chunks[k].get("node")
	return Vector2(n.position.x, n.position.z).distance_to(pos) if n != null else INF


func _rebuild_world_chunk(k: Vector2i) -> void:
	if not chunks.has(k):
		return
	for i in range(jobs.size() - 1, -1, -1):
		if jobs[i]["k"] == k:
			jobs.remove_at(i)
	job_keys.erase(k)
	_enqueue(k)
	var old: Dictionary = chunks[k]
	if old.get("gmesh") != null:
		# il terreno non cambia: si saltano quote e suolo (circa meta' del lavoro)
		var j: Dictionary = jobs[jobs.size() - 1]
		j["gmesh"] = old["gmesh"]
		j["hs"] = old["hs"]
		j["step"] = 2
		j["gmap_done"] = true


## materiale, resistenza e se e' "leggero" (cede al primo colpo con qualsiasi arma) di ogni pezzo del mondo: TUTTO si distrugge.
## Case con porta (si entra) e campi (piatti) no. Materiali e efficienza delle armi: Destruct.
const ROMPE := {
	"fence": ["molle", 16.0, true], "barrel": ["molle", 16.0, true], "crate": ["molle", 16.0, true], "hay": ["molle", 16.0, true],
	"bush": ["molle", 12.0, true], "veg": ["molle", 10.0, true], "scarecrow": ["molle", 20.0, false], "sign": ["legno", 24.0, false],
	"woodpile": ["legno", 40.0, false], "log": ["legno", 45.0, false], "pyre": ["legno", 45.0, false], "cart": ["legno", 70.0, false],
	"tree": ["legno", 90.0, false], "thing": ["legno", 40.0, false], "lamp": ["metallo", 80.0, false], "grave": ["pietra", 90.0, false],
	"rock": ["pietra", 160.0, false], "ruin": ["pietra", 600.0, false], "house": ["legno", 400.0, false],
}
const NON_ROMPE := ["field"]
# colpi che bastano a chi non ha l'arma giusta: una bacchetta o un arco non sono inutili contro un albero, solo lenti
const DANNO_MIN := 4.0


func hit_world_prop(hit_pos: Vector2, face: Vector2, reach: float, arc: float, mult: float, fam: String, rolling: bool) -> bool:
	if not world_on:
		return false
	var player_pos := hit_pos / Game.TS - world_off
	var max_dist := reach / Game.TS + 7.0 / Game.TS
	var best := INF
	var target_pos := Vector2.ZERO
	var target_key_pos := Vector2.ZERO
	var target_chunk := Vector2i.ZERO
	var target_kind := ""
	var a0 := face.angle()
	var broken: Dictionary = gm.persist.get("broken", {})
	for ck in chunks:
		for item: Dictionary in chunks[ck].get("pieces", []):
			var kind := str(item["kind"])
			if kind in NON_ROMPE or not (item.get("doors", []) as Array).is_empty():
				continue
			if rolling and not bool((ROMPE.get(kind, ["legno", 60.0, false]) as Array)[2]):
				continue      # rotolando si travolge solo cio' che e' leggero
			var key_pos: Vector2 = item["p"]
			if broken.has(_world_prop_key(key_pos)):
				continue
			var p := key_pos
			var ingombro := 0.0
			if kind == "fence" and item.has("a"):
				var a: Vector2 = item["a"]
				var b: Vector2 = item["b"]
				var ab := b - a
				var t := clampf((player_pos - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
				p = a + ab * t
			else:
				ingombro = clampf(float(item.get("r", 0.0)), 0.0, 3.0)
			var v := p - player_pos
			var d := maxf(v.length() - ingombro, 0.0)
			if d > max_dist or d >= best or (ingombro < 0.01 and absf(angle_difference(a0, v.angle())) > arc + 0.2):
				continue
			if ingombro >= 0.01 and d > 0.05 and absf(angle_difference(a0, v.angle())) > arc + 0.6:
				continue
			best = d
			target_pos = p
			target_key_pos = key_pos
			target_chunk = ck
			target_kind = kind
	if target_kind.is_empty():
		return false
	var info: Array = ROMPE.get(target_kind, ["legno", 60.0, false])
	var mat: String = info[0]
	var hp_tot: float = info[1]
	var key := _world_prop_key(target_key_pos)
	var hp_map: Dictionary = gm.persist.get("w3d_hp", {})
	var hide_key := Vector2i(roundi(target_key_pos.x * 100.0), roundi(target_key_pos.y * 100.0))
	if gm.side_scroll_active and not side_scroll_prop_changes.has(key):
		side_scroll_prop_changes[key] = {
			"broken": broken.has(key),
			"has_hp": hp_map.has(key),
			"hp": hp_map.get(key, 0.0),
			"hidden_key": hide_key,
			"hidden": ed_hide_keys.has(hide_key),
		}
	var left := float(hp_map.get(key, hp_tot))
	if rolling:
		left = 0.0
	else:
		var colpo: float = 10.0 * mult * Destruct.eff(fam, mat) * (1.0 + 0.04 * gm.player.a("for"))
		if bool(info[2]):
			colpo = maxf(colpo, 16.0)      # gli oggetti leggeri cedono al primo colpo con qualsiasi arma
		left -= maxf(colpo, DANNO_MIN)
	var cp := (target_pos + world_off) * Game.TS + Vector2(8, 8)
	gm.burst(cp, Destruct.COL[mat], 6, 38.0, 0.35)
	gm.snd2("urto_" + mat, "hit")
	gm.shake(1.2)
	if left <= 0.0:
		_crolla(target_chunk, target_kind, target_key_pos, mat, cp)
	else:
		hp_map[key] = left
		gm.persist["w3d_hp"] = hp_map
		gm.popup(cp + Vector2(0, -14), "%d%%" % int(ceil(100.0 * left / hp_tot)), Color(1.0, 0.9, 0.7))
	return true


func _crolla(chunk: Vector2i, kind: String, key_pos: Vector2, mat: String, cp: Vector2) -> void:
	var key := _world_prop_key(key_pos)
	var hp_map: Dictionary = gm.persist.get("w3d_hp", {})
	var hide_key := Vector2i(roundi(key_pos.x * 100.0), roundi(key_pos.y * 100.0))
	gm.persist["broken"][key] = true
	hp_map.erase(key)
	gm.persist["w3d_hp"] = hp_map
	ed_hide_keys[hide_key] = true
	if gm.side_scroll_active:
		side_scroll_dirty_chunks[chunk] = true
	var a_pezzi: bool = not gm.side_scroll_active and Rottami.rompi(self, chunk, kind, key_pos)      # grafica nuova: si rompe nei suoi pezzi veri
	_queue_cut(chunk, kind, key_pos)
	gm.burst(cp, Destruct.COL[mat].darkened(0.55) if a_pezzi else Destruct.COL[mat], 7 if a_pezzi else 18, 42.0 if a_pezzi else 70.0, 0.55)
	VillageMind.disastro(cp, 70.0)
	if a_pezzi:
		Vita.ratti(gm, cp, kind)
	if kind == "lamp" and a_pezzi and not Gesti.e_spenta(cp / Game.TS):      # la torcia rovesciata cade accesa
		if Incendio.pronto(gm):      # l'olio brucia anche sulla strada
			Incendio.erba_prende(self, Vector2i((cp / Game.TS).floor()), 0, true)
		Incendio.accendi(gm, cp, 30.0, 1.0)
	gm.snd("kill")
	gm.shake(2.5)
	if randf() < 0.35:
		gm.add_mat("erba" if (kind == "hay" or mat == "molle") else ("minerale" if mat in ["pietra", "metallo"] else "legna"), 1)


## pezzi del mondo 3D di certi materiali entro un raggio (px di gioco): per le reazioni del Cronotone (reazioni.gd).
## Ogni voce: {chunk, kind, p (chiave del pezzo), px (posizione in px di gioco), mat, hp}
func pezzi_vicini(pos: Vector2, raggio: float, materiali: Array, tutti := false) -> Array:      # tutti: anche campi e case con la porta
	var out: Array = []
	if not world_on:
		return out
	var centro := pos / Game.TS - world_off
	var r := raggio / Game.TS
	var broken: Dictionary = gm.persist.get("broken", {})
	for ck in chunks:
		for item: Dictionary in chunks[ck].get("pieces", []):
			var kind := str(item["kind"])
			var porte := not (item.get("doors", []) as Array).is_empty()
			if not tutti and (kind in NON_ROMPE or porte):
				continue
			var key_pos: Vector2 = item["p"]
			var p := key_pos
			if kind == "fence" and item.has("a"):
				p = Geometry2D.get_closest_point_to_segment(centro, item["a"], item["b"])
			if p.distance_to(centro) > r + clampf(float(item.get("r", 0.0)), 0.0, 9.0 if tutti else 3.0) or broken.has(_world_prop_key(key_pos)):
				continue
			var info: Array = ROMPE.get(kind, ["legno", 60.0, false])
			if str(info[0]) in materiali:
				out.append({"chunk": ck, "kind": kind, "p": key_pos, "px": (p + world_off) * Game.TS, "mat": str(info[0]), "hp": float(info[1]), "r": float(item.get("r", 0.0)), "porte": porte})
	return out


## il fuoco consuma un pezzo; true quando crolla
func danneggia_pezzo(v: Dictionary, danno: float) -> bool:
	var key := _world_prop_key(v["p"])
	var hp_map: Dictionary = gm.persist.get("w3d_hp", {})
	var left := float(hp_map.get(key, v["hp"])) - danno
	if left <= 0.0:
		_crolla(v["chunk"], v["kind"], v["p"], v["mat"], v["px"])
		return true
	hp_map[key] = left
	gm.persist["w3d_hp"] = hp_map
	return false


func _world_init() -> void:
	bg_sync()
	_elev_build()
	_gmap_init()
	ed_load()
	ed_set_area("world")
	ed_hide_sync()
	for k in chunks:
		(chunks[k]["node"] as Node3D).queue_free()
	chunks.clear()
	jobs.clear()
	job_keys.clear()
	plans.clear()
	zones.clear()
	seed_v = 1337
	for nn in [[n_soil, 0, 0.05], [n_veg, 31, 0.045], [n_veg2, 32, 0.19], [n_shrub, 41, 0.06], [n_rock, 51, 0.05], [n_tree, 61, 0.03], [n_stain, 23, 0.03], [n_h, 5, 0.11]]:
		var fn: FastNoiseLite = nn[0]
		fn.seed = seed_v + int(nn[1])
		fn.frequency = float(nn[2])
	_gen_roads()
	# il falo' del villaggio di gioco coincide con il primo falo' del motore: stesse strade organiche, stessa partenza
	world_off = Vector2(gm.SEEDS[0]) + Vector2(3.5, 0.5) - (bonfires[1] as Vector2)
	if not rilievi_fatti and ResourceLoader.exists(RILIEVI_FILE):
		_rilievi_applica()
		_elev_upload()
	_clip_engine_roads()
	_game_roads_build()
	_merge_broken_keys()
	if OS.get_cmdline_user_args().has("--listkinds"):
		var cnt := {}
		for g in gm.ents.get_children():
			if g is Prop and g.spr != null and g.spr.texture != null and g.spr.texture.get_width() >= 40:
				cnt[g.kind] = int(cnt.get(g.kind, 0)) + 1
		print("KINDS ", cnt)
	no_base_fires = false
	edge_fn = Callable(self, "_edge_game")
	river_fn = Callable(self, "_river_game")
	house_doors.clear()
	doors_seen.clear()
	gm.doors.clear()
	gm.doors.append_array(gm.map_doors)
	landmarks_seen = 0
	landmarks_by_chunk.clear()
	landmarks_dirty.clear()
	stream_margin = 14.0
	stream_drop = 40.0
	seed_v = 1337
	no_base_houses = false
	grid_road_fn = Callable()
	bio_fn = Callable(self, "_bio_game")
	megas.clear()
	few_graves = true
	_rebuild_clear_pts()
	_plan_megas()
	if gm.barn_pos != elev_barn and gm.barn_pos.x >= 0.0:
		elev_barn = gm.barn_pos
		_add_barn_site()
		_elev_upload()
	pos = gm.player.position / 16.0      # la posizione dell'ultimo fotogramma e' ancora quella dell'interno
	fade_a = 27.0       # visibilita' del mondo aperto (negli interni e' piu' ampia: costruire quell'anello sarebbe 3 volte piu' lento)
	var sp := pos
	pos = sp - world_off
	_stream(true)
	pos = sp
	_world_update()


## le vie proprie del motore servono solo dentro il villaggio, dove quelle della mappa sono nascoste. Fuori sarebbero
## strade fantasma che la logica non conosce: la principale correva a est fin dentro il fiume, coprendolo, e chi la
## seguiva urtava una barriera invisibile
const ENGINE_ROAD_MARGIN := 6      # celle oltre la cinta, perche' i raccordi le raggiungano


func _clip_engine_roads() -> void:
	var half := Vector2(VILLAGE_KEEP + Vector2i(ENGINE_ROAD_MARGIN, ENGINE_ROAD_MARGIN))
	var mid := Vector2(gm.SEEDS[0]) + Vector2(0.5, 0.5) - world_off
	var keep := Rect2(mid - half, half * 2.0)
	var from := PackedVector2Array()
	var to := PackedVector2Array()
	var wide := PackedFloat32Array()
	for i in segs_a.size():
		var a: Vector2 = segs_a[i]
		var d: Vector2 = segs_b[i] - a
		var t0 := 0.0
		var t1 := 1.0
		for axis in 2:
			if absf(d[axis]) < 0.0001:
				if a[axis] < keep.position[axis] or a[axis] > keep.end[axis]:
					t1 = -1.0
				continue
			var u := (keep.position[axis] - a[axis]) / d[axis]
			var v := (keep.end[axis] - a[axis]) / d[axis]
			t0 = maxf(t0, minf(u, v))
			t1 = minf(t1, maxf(u, v))
		if t1 - t0 <= 0.01:
			continue
		from.append(a + d * t0)
		to.append(a + d * t1)
		wide.append(segs_w[i])
	segs_a.clear()
	segs_a.append_array(from)
	segs_b.clear()
	segs_b.append_array(to)
	segs_w.clear()
	for w in wide:
		segs_w.append(w)


## le cose distrutte dal giocatore nel mondo restano nascoste
func _merge_broken_keys() -> void:
	for key in gm.persist.get("broken", {}):
		var broken_key := str(key)
		if not broken_key.begins_with("w3d:"):
			continue
		var coords := broken_key.substr(4).split(",")
		if coords.size() == 2:
			ed_hide_keys[Vector2i(int(coords[0]), int(coords[1]))] = true


## zone da tenere libere nei blocchi nuovi: falo', portali, anziano, grandi strutture. Sono tutti punti fissi: la posizione
## del giocatore non deve entrarci, altrimenti la casa da cui si e' appena usciti non verrebbe ricostruita (la porta si').
func _rebuild_clear_pts() -> void:
	clear_pts.clear()
	for g in gm.props:
		# anche pagine di diario, oggetti delle missioni e abitanti: una casa non deve coprirli (non si raggiungerebbero)
		if not is_instance_valid(g) or bool(g.scene) or not (str(g.kind) in ["portal", "bonfire", "elder", "page", "qitem", "npc"]):
			continue
		var gc := Vector2(g.cell) + Vector2(0.5, 0.5) - world_off
		clear_pts.append(Vector3(gc.x, gc.y, 4.5 if g.kind == "portal" else (2.4 if g.kind in ["bonfire", "elder"] else 1.4)))
	for mg in megas:
		clear_pts.append(Vector3((mg[1] as Vector2).x, (mg[1] as Vector2).y, float(mega_reach.get(str(mg[1]), W3DStructs.radius(str(mg[0]))))))


var world_stashed := false
var world_stash_seed := -1


## accoda i blocchi mancanti e costruisce subito solo quelli sotto i piedi del giocatore: gli altri arrivano a poco a poco durante il gioco
func _stream_near() -> void:
	_stream(false)
	var guard := 0
	while not jobs.is_empty() and guard < 80:
		var jk: Vector2i = jobs[0]["k"]
		var ctr := Vector2((jk.x + 0.5) * CHS, (jk.y + 0.5) * CHS)
		if ctr.distance_to(pos) > CHS * 0.95:
			break
		_run_jobs(0.0)
		guard += 1


## uscendo nel mondo verso un interno i blocchi gia' costruiti non si buttano: si nascondono, cosi' al ritorno il mondo e' li' subito
func _world_stash() -> void:
	bg_sync()
	_world_clear()
	for k in chunks:
		var nd := chunks[k]["node"] as Node3D
		nd.visible = false
		nd.process_mode = Node.PROCESS_MODE_DISABLED
	jobs.clear()
	job_keys.clear()
	world_stashed = true
	world_stash_seed = int(gm.world_seed)


func _world_unstash() -> void:
	bg_sync()
	world_stashed = false
	for c in static_root.get_children():
		c.queue_free()
	for k in dyn.keys():
		_drop_dyn(k)
	room_lamps.clear()
	decor_lights.clear()
	room_theme.clear()
	built_area = "world"
	world_on = true
	W3DCine.precarica()
	_elev_set(true)
	vp.size = Vector2i(960, 540)
	post_mat.set_shader_parameter("px", Vector2(960, 540))
	edge_fn = Callable(self, "_edge_game")
	river_fn = Callable(self, "_river_game")
	bio_fn = Callable(self, "_bio_game")
	grid_road_fn = Callable()
	ed_set_area("world")
	ed_hide_sync()
	_merge_broken_keys()
	_rebuild_clear_pts()
	for k in chunks:
		var nd := chunks[k]["node"] as Node3D
		nd.visible = true
		nd.process_mode = Node.PROCESS_MODE_INHERIT
	pos = gm.player.position / 16.0
	fade_a = 27.0
	var sp := pos
	pos = sp - world_off
	_stream_near()
	pos = sp
	_world_update()


var mega_seed := -1


## pianifica le grandi strutture del mondo: una zona di 5x5 blocchi su ~2.4 ne ha una, lontana da villaggi, ingressi, luoghi del gioco, strade, acqua e dal bordo.
## Dentro ci sono guardiani e un tesoro (aggiunti una volta sola per partita).
func _plan_megas() -> void:
	megas.clear()
	var W := float(Game.MW)
	var H := float(Game.MH)
	var add_ents: bool = mega_seed != int(gm.world_seed)
	# le grandi strutture le decide il piano del mondo (world_plan.gd), prima di strade secondarie e luoghi
	for big: Dictionary in gm.world_plan.get("large", []):
		var kind: String = big["kind"]
		var mg := Vector2(big["pos"] as Vector2i) + Vector2(0.5, 0.5)
		var mp := mg - world_off
		var yaw: float = big["yaw"]
		megas.append([kind, mp, yaw])
		clear_pts.append(Vector3(mp.x, mp.y, float(big["r"])))
		mega_reach[str(mp)] = float(big["r"])
		if add_ents:
			var zr := RandomNumberGenerator.new()
			zr.seed = hash(Vector3i(int(mg.x), int(mg.y), seed_v + 4242))
			_mega_guardians(kind, mg, yaw, zr)
	# il granaio del villaggio: fuori dalle case, verso l'interno dell'isola, sempre nello stesso posto
	var vc := Vector2(gm.SEEDS[0])
	var inward := (Vector2(W, H) * 0.5 - vc).normalized()
	gm.barn_pos = Vector2(-1, -1)
	var best_bg := Vector2(-1, -1)
	var best_score := 1e9
	for k in 30:
		var ang := inward.angle() + ceili(k / 2.0) * 0.25 * (1.0 if k % 2 == 1 else -1.0)
		var dist := 38.0 + float(k / 6) * 7.0
		var bg := vc + Vector2.from_angle(ang) * dist
		var bmp := bg - world_off
		var ok2 := true
		for pt in [Vector2.ZERO, Vector2(5.5, 0.0), Vector2(-5.5, 0.0), Vector2(0.0, 5.5), Vector2(0.0, -5.5)]:
			var c2 := Vector2i(floori(bg.x + pt.x), floori(bg.y + pt.y))
			if not gm.inb(c2) or bool(edge_fn.call(bmp + pt)) or gm.water[gm.idx(c2)] == 1:
				ok2 = false
		if not ok2 or float(_road_near(bmp)["d"]) < 2.5:
			continue
		var lx := floori(bmp.x / LC)
		var lz := floori(bmp.y / LC)
		var bad := 0
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				if str(_plan(lx + dx, lz + dz).get("kind", "")) in ["house", "yard"]:
					bad += 1
		var score := float(bad) * 20.0 + dist       # poche case attorno, e il piu' vicino possibile al villaggio
		if score < best_score:
			best_score = score
			best_bg = bg
	if best_bg.x >= 0.0:
		var toward := (vc - best_bg).normalized()
		var bmp2 := best_bg - world_off
		megas.append(["barn", bmp2, atan2(-toward.y, toward.x)])
		var mischia := Basis(Vector3.UP, atan2(-toward.y, toward.x) - RampinoStoria.verso()) * Vector3(1.4, 0.0, 7.2)
		pestato = Vector3(bmp2.x + mischia.x, bmp2.y + mischia.z, 2.3)
		gm.barn_pos = best_bg
		gm.clear_barn()      # cio' che la logica aveva messo dove ora c'e' il fienile esce fuori
		_rebuild_clear_pts()      # le zone libere seguono gli oggetti spostati (il fienile e' fra le grandi strutture)
	mega_seed = int(gm.world_seed)


func _mega_guardians(kind: String, mg: Vector2, yaw: float, r: RandomNumberGenerator) -> void:
	var bi := int(gm.biome[gm.idx(Vector2i(floori(mg.x), floori(mg.y)))])
	var pool: Array = Game.BIO[bi]["pool"]
	var tint: Color = Game.BIO[bi]["tint"]
	var rad := W3DStructs.radius(kind)
	var n: int = {"castle_ruin": 12, "monastery_ruin": 5, "palisade_fort": 5, "arena_ruin": 6, "ghost_village": 5, "mine_entrance": 4, "ice_temple": 4, "bandit_camp": 6}.get(kind, 4)
	var mult := (1.0 + int(Game.BIO[bi]["tier"]) * 0.2) * 1.15
	for i in n:
		var a := r.randf() * TAU
		var c := Vector2i(floori(mg.x + cos(a) * rad * 0.45 * r.randf()), floori(mg.y + sin(a) * rad * 0.45 * r.randf()))
		var cc: Vector2i = gm.free_near(c)
		gm.spawns.append({"k": pool[r.randi() % pool.size()], "pos": gm.cell_pos(cc), "mult": mult, "elite": r.randf() < 0.15, "tint": tint})
	for i in 1 + int(n >= 6) + int(n >= 12) * 2:
		gm.add_champion(Vector2i(floori(mg.x), floori(mg.y)) + Vector2i(r.randi_range(-3, 3), r.randi_range(-3, 3)), 1.2)
	var spot: Vector2 = W3DBig.tesoro(kind, mg - world_off)
	var wl := Basis(Vector3.UP, yaw) * Vector3(spot.x, 0, spot.y)
	var lc: Vector2i = gm.free_near(Vector2i(floori(mg.x + wl.x), floori(mg.y + wl.z)))
	gm.add_prop("chest", lc)
	gm.index_spawns()


## collisione del mondo aperto: i solidi sono quelli visibili in 3D
## i cancelli sigillati occupano celle di ponte nella logica (block): in 3D devono fermare allo stesso modo
func _sealed_gate_hit(p: Vector2, r: float) -> bool:
	for off in [Vector2(-r, 0.0), Vector2(r, 0.0), Vector2(0.0, -r), Vector2(0.0, r), Vector2.ZERO]:
		var c := Vector2i(((p + off) / 16.0).floor())
		if gm.inb(c) and gm.bridge.size() > gm.idx(c) and gm.bridge[gm.idx(c)] == 1 and gm.block.has(c):
			return true
	return false


func world_free(p: Vector2, r: float) -> bool:
	var c := Vector2i(floori(p.x / 16.0), floori(p.y / 16.0))
	if gm.outside.size() != Game.MW * Game.MH:
		return gm.is_floor(c)      # dati di un interno: vale il suo reticolo
	if not gm.inb(c) or (gm.outside[gm.idx(c)] == 1 and gm.grid[gm.idx(c)] == 0):
		return false
	var sq := Sorprese.passo(p / 16.0, r / 16.0 * 0.8)      # dentro uno squarcio temporale contano i suoi pezzi, non quelli di prima
	if sq == 2:
		return false
	if sq == 1 and not (gm.water.size() > gm.idx(c) and gm.water[gm.idx(c)] == 1 and gm.bridge[gm.idx(c)] == 0):
		return true
	if _gcol_hit(p / 16.0, r / 16.0 * 0.8):
		return false
	if _sealed_gate_hit(p, r):
		return false
	if gm.water.size() > gm.idx(c) and gm.water[gm.idx(c)] == 1 and gm.bridge[gm.idx(c)] == 0:
		return false      # il fiume si passa solo sui ponti (e dai passaggi sotterranei): altrimenti i cancelli non servono
	return not _blocked(p / 16.0 - world_off, r / 16.0 * 0.8)


var gcols: Dictionary = {}


## la torre e il suo bosco non si attraversano: gli ingombri sono scritti nella scena (meta "cols")
func _ingombri_torre(torre: Node3D, porta: Vector2) -> void:
	for e: Array in torre.get_meta("cols", []):
		var dove: Vector2 = porta + (e[0] as Vector2)
		var k := Vector2i(floori(dove.x / 8.0), floori(dove.y / 8.0))
		if not gcols.has(k):
			gcols[k] = []
		var voce := [dove, e[1]]
		if not (gcols[k] as Array).has(voce):
			(gcols[k] as Array).append(voce)


func _bio_game(p: Vector2) -> int:
	var c := Vector2i(floori(p.x + world_off.x), floori(p.y + world_off.y))
	if not gm.inb(c):
		return 0
	var in_bg: bool = bg_tid != -1 and OS.get_thread_caller_id() == bg_tid
	var b := int(bg_map["biome"][gm.idx(c)] if in_bg else gm.biome[gm.idx(c)])
	var made: Dictionary = bg_map["gen"] if in_bg else gm.gen_chunks
	if b == 0 and not made.has(Vector2i(c.x / gm.CH, c.y / gm.CH)):
		return 0
	return b


func _gcol_hit(p: Vector2, r: float) -> bool:
	var k := Vector2i(floori(p.x / 8.0), floori(p.y / 8.0))
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var kk := k + Vector2i(dx, dz)
			if not gcols.has(kk):
				continue
			for e in gcols[kk]:
				var c: Vector2 = e[0]
				var hs: Vector2 = e[1]
				if absf(p.x - c.x) < hs.x + r and absf(p.y - c.y) < hs.y + r:
					return true
	return false


var unstick_t := 0.0
var _forge_hero_see := false
var _luna_forge := false
var world_real := 0 if OS.get_cmdline_user_args().has("--noreal") else 4
var world_light_k := 30.0


## i nemici nati dentro un edificio 3D vengono spostati sul punto libero piu' vicino
func _unstick(dt: float) -> void:
	if gm.ufo != null:
		return      # in volo non si urta niente
	if gm.side_scroll_active:
		return
	unstick_t -= dt
	if unstick_t > 0.0:
		return
	unstick_t = 0.8
	# una partita salvata (o un vecchio mondo) puo' lasciare il giocatore in acqua: lo si riporta sulla riva
	var pc: Vector2i = Vector2i((gm.player.position / 16.0).floor())
	if gm.inb(pc) and gm.water.size() > gm.idx(pc) and gm.water[gm.idx(pc)] == 1 and gm.bridge[gm.idx(pc)] == 0:
		for step in 240:
			var bank: Vector2 = gm.player.position + Vector2.from_angle(TAU * (step % 12) / 12.0) * (step / 12 + 1) * 16.0
			if world_free(bank, 5.0):
				gm.player.position = bank
				break
	for pr in gm.props:
		if not is_instance_valid(pr) or not (str(pr.kind) in ["page", "loot", "qitem", "dig", "shrine"] or str(pr.kind).begins_with("res_")):
			continue
		var centre: Vector2 = (pr as Node2D).position + Vector2(8, -8)
		if centre.distance_to(gm.player.position) > 500.0 or world_free(centre, 4.0):
			continue
		for step in 96:
			var shift := Vector2.from_angle(TAU * (step % 12) / 12.0) * (step / 12 + 1) * 16.0
			if world_free(centre + shift, 4.0):
				(pr as Node2D).position += shift
				_drop_dyn((pr as Node2D).get_instance_id())
				break
	for e in gm.enemies:
		if not is_instance_valid(e):
			continue
		var ep: Vector2 = (e as Node2D).position
		if ep.distance_to(gm.player.position) > 900.0 or world_free(ep, 5.0):
			continue
		var done := false
		for ring in range(1, 9):
			for a in 12:
				var q := ep + Vector2.from_angle(TAU * a / 12.0) * ring * 16.0
				if world_free(q, 5.0):
					(e as Node2D).position = q
					done = true
					break
			if done:
				break


## le pire del mondo (luce 1,9 a quota 1): una fiamma viva su ognuna delle tre piu' vicine
var flame_pool: Array = []         # {node, tongues}
var _fiamme_nuove := false
var _radura_k := 0.0


func _live_flames() -> void:
	if OS.get_cmdline_user_args().has("--nolive"):
		return
	var cand: Array = []
	for k in chunks:
		for l in chunks[k]["lamps"]:
			var lv: Vector4 = l
			if absf(lv.w - 1.9) > 0.01 or absf(lv.y - 1.0) > 0.01:
				continue
			var wp := Vector2(lv.x, lv.z) + world_off
			if Gesti.e_spenta(wp):
				continue
			var d2 := wp.distance_squared_to(pos)
			if d2 < 60.0 * 60.0:
				cand.append([d2, wp])
	cand.sort_custom(func(a, b): return a[0] < b[0])
	if _fiamme_nuove != Materia.voluta(self):      # si cambia grafica: si rifanno le lingue
		_fiamme_nuove = not _fiamme_nuove
		for e: Dictionary in flame_pool:
			(e["node"] as Node3D).queue_free()
		flame_pool.clear()
	while flame_pool.size() < 3:
		var n := Node3D.new()
		vp.add_child(n)
		var rg := RandomNumberGenerator.new()
		rg.seed = 4400 + flame_pool.size()
		flame_pool.append({"node": n, "tongues": Fiamma.lingue(n, stand_material(), rg, 1.15) if _fiamme_nuove else Fiamma.make(n, stand_material(), rg, 1.15)})
	var t := lamp_t
	for i in flame_pool.size():
		var e: Dictionary = flame_pool[i]
		var n: Node3D = e["node"]
		if i < cand.size():
			var wp: Vector2 = cand[i][1]
			n.position = Vector3(wp.x, elev_at(wp.x, wp.y), wp.y)
			n.visible = true
			Fiamma.anima(e["tongues"], t + i * 1.7)
		else:
			n.visible = false


var _lam_cand: Array = []      # [distanza, luce, nodo o null]: la classifica si rifa' ogni sei fotogrammi, le posizioni sempre
var _lam_quando := -1
var _lam_dove := Vector2.INF


func _world_lamps() -> void:
	if Engine.get_process_frames() >= _lam_quando or _lam_dove.distance_squared_to(pos) > 4.0:
		_lam_quando = Engine.get_process_frames() + 6
		_lam_dove = pos
		_lam_cand = []
		for k in chunks:
			for l in chunks[k]["lamps"]:
				var lv: Vector4 = l
				var wp := Vector2(lv.x, lv.z) + world_off
				if Gesti.e_spenta(wp):
					continue
				_lam_cand.append([wp.distance_squared_to(pos), Vector4(wp.x, lv.y, wp.y, lv.w), null, 0.0])
		for f in gm.flick:
			if is_instance_valid(f[0]):
				var fp0: Vector2 = (f[0] as Node2D).global_position / 16.0
				_lam_cand.append([fp0.distance_squared_to(pos), Vector4(fp0.x, 1.6, fp0.y, minf(1.4, float(f[1]) * 0.6)), f[0], 1.0])
		_lam_cand.sort_custom(func(a, b): return a[0] < b[0])
		_lam_cand = _lam_cand.slice(0, 16 + world_real + 4)      # oltre non ne servono
	var cand: Array = []
	for q in _lam_cand:
		if q[3] > 0.0:
			if not is_instance_valid(q[2]):
				continue
			var fp: Vector2 = (q[2] as Node2D).global_position / 16.0
			q[1] = Vector4(fp.x, 1.6, fp.y, (q[1] as Vector4).w)
		cand.append(q)
	if luci_giu > 0.0 and not Materia.di_fianco(self):
		_fuochi_veri(cand)
		return
	ombra_q.fill(1.0)
	# le luci piu' vicine sono vere (con ombre proiettate da case, alberi e personaggi); le altre restano finte
	var nreal := mini(world_real, cand.size())
	for ri in pool.size():
		var rl: OmniLight3D = pool[ri]
		if ri < nreal:
			var rv: Vector4 = cand[ri][1]
			var rfl := 1.0 + sin(lamp_t * 11.0 + rv.x * 3.1) * 0.07 + sin(lamp_t * 23.0 + rv.z) * 0.04
			rl.position = Vector3(rv.x, 7.5 + elev_at(rv.x, rv.z), rv.z)      # sopra lanterne e fiamme: la luce non nasce dentro la geometria che la copre
			rl.shadow_normal_bias = 2.0
			rl.shadow_bias = 0.3
			rl.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
			rl.shadow_enabled = ri < 2 and gm.ufo == null and not OS.get_cmdline_user_args().has("--noshadow")
			rl.light_color = Color(0.96, 0.76, 0.62)
			rl.omni_range = 14.0
			rl.light_energy = rv.w * world_light_k * rfl
			rl.visible = true
		else:
			rl.visible = false
	_luci_finte(cand.slice(nreal))


func _luci_finte(cand: Array) -> void:
	var arr := PackedVector4Array()
	var lc := PackedVector3Array()
	for i in 16:
		if i < cand.size():
			var lv2: Vector4 = cand[i][1]
			var fl := 1.0 + sin(lamp_t * 11.0 + lv2.x * 3.1) * 0.09 + sin(lamp_t * 23.0 + lv2.z) * 0.05
			arr.append(Vector4(lv2.x, lv2.y + elev_at(lv2.x, lv2.z), lv2.z, lv2.w * fl))
			lc.append(Vector3(0.92, 0.74, 0.60))
		else:
			arr.append(Vector4(0, 0, 0, 0))
			lc.append(Vector3(0, 0, 0))
	_mp("lamps", arr)
	_mp("lamp_col", lc)


var _posti: Array = []      # per ogni luce vera: [fuoco che tiene, quanto e' accesa 0..1, x z e forza]
var ombra_q := PackedFloat32Array()      # per ogni luce vera: quanto e' piena la sua ombra 0..1 (la legge Materia.giro)


## GRAFICA NUOVA (2 gen): le luci vere vanno ai fuochi che contano (torce, falo'), non alla finestra piu' vicina; stanno all'altezza
## della fiamma, cosi' le ombre si allungano. Chi cambia posto si spegne e si riaccende piano: camminando niente scatti.
## Le ombre spettano ai tre fuochi che contano di piu', ma si velano man mano che il quarto li raggiunge: quando l'ombra passa
## dall'uno all'altro e' gia' invisibile, e la luce non cambia posto ne' si spegne
func _fuochi_veri(cand: Array) -> void:
	var l: Dictionary = Materia.luci
	var ombre: int = int(l["ombre"]) if gm.ufo == null and not OS.get_cmdline_user_args().has("--noshadow") else 0
	while _posti.size() < pool.size():
		_posti.append(["", 0.0, Vector4.ZERO])
	var per := {}
	var voti: Array = []
	var netti: Array = []      # senza il favore a chi ha gia' il posto: le ombre seguono solo la distanza
	for q: Array in cand:
		var v: Vector4 = q[1]
		var k := str((q[2] as Object).get_instance_id()) if q[2] != null else "%d,%d" % [roundi(v.x * 10.0), roundi(v.z * 10.0)]
		per[k] = v
		var d := Vector2(v.x, v.z).distance_squared_to(pos) / (v.w * v.w)
		netti.append([d, k])
		for p: Array in _posti:
			if p[0] == k:
				d *= 0.75      # chi ha gia' la luce la tiene finche' un altro non conta di piu' davvero
		voti.append([d, k])
	voti.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var n := mini(world_real, voti.size())
	var miei: Array = []
	for i in n:
		miei.append(voti[i][1])
	netti.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var piena := {}
	for i in mini(ombre, netti.size()):
		var quarto: float = netti[ombre][0] if netti.size() > ombre else INF
		piena[netti[i][1]] = 1.0 if quarto == INF else clampf((quarto - float(netti[i][0])) / maxf(quarto * 0.35, 0.01), 0.0, 1.0)
	var passo := get_process_delta_time() * 2.5
	var veri := {}
	for ri in pool.size():
		var p: Array = _posti[ri]
		if p[0] != "" and p[0] in miei:
			p[1] = minf(float(p[1]) + passo, 1.0)
			miei.erase(p[0])
		elif p[0] != "":
			p[1] = float(p[1]) - passo
			if float(p[1]) <= 0.0:
				p[0] = ""
	for ri in pool.size():
		var p: Array = _posti[ri]
		var rl: OmniLight3D = pool[ri]
		if p[0] == "" and ri < world_real:
			if not miei.is_empty():
				p[0] = miei.pop_front()
				p[1] = 0.0
				ombra_q[ri] = float(piena.get(p[0], 0.0))      # la luce nasce spenta: l'ombra puo' esserci subito
		if p[0] == "":
			rl.visible = false
			continue
		if per.has(p[0]):
			p[2] = per[p[0]]
		var v: Vector4 = p[2]
		veri[p[0]] = maxf(float(veri.get(p[0], 0.0)), float(p[1]))
		var su := clampf(v.y + 1.4, 2.4, float(l["fuoco"]))
		rl.position = Vector3(v.x, su + elev_at(v.x, v.z), v.z)
		rl.shadow_normal_bias = 1.4
		rl.shadow_bias = 0.15
		rl.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		ombra_q[ri] = move_toward(ombra_q[ri], float(piena.get(p[0], 0.0)), passo)
		rl.shadow_enabled = ombra_q[ri] > 0.02
		rl.light_color = Color(0.96, 0.76, 0.62)
		var fl := 1.0 + sin(lamp_t * 11.0 + v.x * 3.1) * 0.07 + sin(lamp_t * 23.0 + v.z) * 0.04
		rl.light_energy = v.w * world_light_k * fl * float(l["forza"]) * lerpf(float(l["fioche"]), 1.0, ombra_q[ri]) * float(p[1])
		rl.visible = true
	var resto: Array = []      # gli altri restano luci finte: entrano mentre quelle vere escono
	for q: Array in cand:
		var v: Vector4 = q[1]
		var k := str((q[2] as Object).get_instance_id()) if q[2] != null else "%d,%d" % [roundi(v.x * 10.0), roundi(v.z * 10.0)]
		var x := 1.0 - float(veri.get(k, 0.0)) * (1.0 - float(l["riverbero"]))      # un poco di riverbero resta: il cesto non fa nero ai piedi della torcia
		if x > 0.02:
			resto.append([q[0], Vector4(v.x, v.y, v.z, v.w * x)])
	_luci_finte(resto)


var skin_us := 0
var wu_us := 0
var fx_us := 0
var lamp_us := 0
var sync_us := 0


func _process(dt: float) -> void:
	var tt := Time.get_ticks_usec()
	_process_inner(dt)
	skin_us += Time.get_ticks_usec() - tt


var skinpos_done := false
## una cutscene in corso tiene nascosti paesani e nemici: finche' e' vero non si aggiornano (con l'orda erano meta' del lavoro)
var attori_fermi := false
var in_cine := false            # una cutscene sta inquadrando il mondo con la sua camera
var hud_spento := false


var campioni_cerca := 0
var campioni_studio := false


## prova della fase 3: porta l'eroe in un prato piano e vuoto, lontano da paesi, strade e acqua (scelto una volta guardandolo)
const RADURA_CAMPIONI := Vector2i(190, 661)


func _campioni_radura() -> bool:
	if campioni_cerca > 0:
		campioni_cerca -= 1
		return campioni_cerca == 0
	gm.player.position = Vector2(RADURA_CAMPIONI) * 16.0 + Vector2(8, 8)
	campioni_cerca = 240
	return false


func _process_inner(dt: float) -> void:
	if gm == null or gm.player == null:
		return
	if want_shot and str(gm.state) == "story":
		gm.state = "play"
	if want_shot and not skinpos_done:
		for ua in OS.get_cmdline_user_args():
			if str(ua).begins_with("--skinpos="):
				var sp := str(ua).substr(10).split("/")
				gm.player.position = Vector2(float(sp[0]), float(sp[1])) * 16.0
			if str(ua).begins_with("--tilt="):
				gm.settings["tilt"] = int(str(ua).substr(7))
		skinpos_done = true
	if OS.get_cmdline_user_args().has("--skinitems") and lamp_t > 1.0 and not test_done:
		test_done = true
		var ids: Array = W3DChrono.MODELS.keys()
		for i in ids.size():
			var mi3 := MeshInstance3D.new()
			mi3.mesh = W3DChrono.mesh(str(ids[i]))
			mi3.material_override = mat_prop
			mi3.position = Vector3(pos.x - 11.0 + (i % 9) * 2.9, 0.0, pos.y - 7.5 + (i / 9) * 3.0)
			vp.add_child(mi3)
		bub_shot_t = lamp_t + 1.0
	if OS.get_cmdline_user_args().has("--skinvedi") and lamp_t > 1.0 and not test_done:
		test_done = true          # prova: uno scatto attorno al primo oggetto piazzato come scena (o all'eroe)
		for a in ed_adds:
			if str(a["k"]).begins_with("scena:"):
				gm.player.position = (Vector2(float(a["x"]) + 1.0, float(a["z"]) - 2.0) + world_off) * 16.0
				print("VEDI vado a ", a["x"], ",", a["z"])
				break
		bub_shot_t = lamp_t + 4.0
	if OS.get_cmdline_user_args().has("--skinpiazza") and lamp_t > 1.0 and not test_done:
		# prova: piazza come l'editor F12 due oggetti-scena davanti all'eroe e salva (scenes/mondo/piazzati)
		test_done = true
		ed_set_area("world")
		var gp := pos
		ed_adds.append({"k": "scena:res://scenes/oggetti/barile/barile_2.tscn", "sc": 1.5, "x": gp.x + 3.0, "z": gp.y + 2.0, "yaw": 0.5, "s": 1})
		ed_adds.append({"k": "scena:" + OggettiScene.variante_da_seme("lampione", 3), "sc": 1.0, "x": gp.x - 3.0, "z": gp.y + 2.0, "yaw": 0.0, "s": 3})
		print("PIAZZA salvato ", ed_save(), " pos ", gp)
		bub_shot_t = lamp_t + 1.0
	if campioni_studio:
		gm.player.hp = gm.player.max_hp      # il paese e' invaso: durante la prova l'eroe non muore
		# solo il terreno attorno ai campioni: case, alberi, erba e fumi del mondo si nascondono
		for k in chunks:
			var nd: Node3D = chunks[k]["node"]
			for ch in nd.find_children("*", "GeometryInstance3D", true, false):
				if not (ch is MeshInstance3D and (ch as MeshInstance3D).material_override == mat_ground):
					(ch as GeometryInstance3D).visible = false
	if OS.get_cmdline_user_args().has("--casenuove") and not test_done:
		# fase 3: le forme nuove diventano varianti di scenes/oggetti/casa (due per forma), poi esce
		test_done = true
		for f in CaseCampioni.FORME:
			for k in 2:
				OggettiScene.forma_casa = str(f)
				print("CASANUOVA ", f, " ", OggettiScene.nuova_variante("casa", 300 + k * 17 + CaseCampioni.FORME.find(f) * 5))
		OggettiScene.forma_casa = ""
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--casecampioni") and lamp_t > 1.0 and not test_done:
		# prova della fase 3: la casa di oggi e le forme nuove in fila davanti all'eroe, porte verso la camera
		if not _campioni_radura():
			return
		test_done = true
		campioni_studio = true
		var fila: Array = ["oggi"] + CaseCampioni.FORME
		for i in fila.size():
			var o := W3DBuilder.new()
			o.auto_mat = true
			var x := pos.x - 19.0 + i * 9.5
			var z := pos.y - 6.0
			var t := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(x, 0.0, z))
			var luci: Array = []
			if fila[i] == "oggi":
				var r := RandomNumberGenerator.new()
				r.seed = 11
				_house_corpo(o, Vector2(x, z), -PI * 0.5, r, luci)
			else:
				CaseCampioni.costruisci(o, str(fila[i]), t, 7 + i, luci)
			var mi3 := MeshInstance3D.new()
			mi3.mesh = o.mesh()
			mi3.material_override = mat
			mi3.extra_cull_margin = 30.0
			vp.add_child(mi3)
		for ua in OS.get_cmdline_user_args():
			if str(ua).begins_with("--campione="):      # da vicino davanti a una sola casa
				gm.player.position = Vector2(pos.x - 19.0 + int(str(ua).substr(11)) * 9.5, pos.y + 1.0) * 16.0
		bub_shot_t = lamp_t + 1.0
	if OS.get_cmdline_user_args().has("--skinalberi") and lamp_t > 1.0 and not test_done:
		# prova: gli alberi del mondo in fila davanti all'eroe
		test_done = true
		if OS.get_cmdline_user_args().has("--nodis"):
			RenderingServer.global_shader_parameter_set("disegno_oggetti", 0.0)
		var fila := ["pino", "quercia", "cipresso", "bruciato", "salice", "secco", "cespuglio"]
		for i in fila.size():
			var o := W3DBuilder.new()
			var r := RandomNumberGenerator.new()
			r.seed = 7 + i
			var x := pos.x - 13.5 + i * 4.5
			var z := pos.y + 1.5
			var t := Transform3D(Basis.IDENTITY, Vector3(x, 0.0, z))
			match fila[i]:
				"pino": W3DStructs._pine(o, t, Vector2(x, z), r, [], false)
				"quercia": W3DStructs._oak(o, t, Vector2(x, z), r, [])
				"cipresso": W3DStructs._cypress(o, t, Vector2(x, z), r, [])
				"bruciato": W3DStructs._charred(o, t, Vector2(x, z), r, [])
				"salice": W3DStructs._willow(o, t, Vector2(x, z), r, [])
				"secco": _dead_tree(o, Vector2(x, z), r, [])
				"cespuglio": _bush(o, Vector2(x, z), r, [])
			var mi3 := MeshInstance3D.new()
			mi3.mesh = o.mesh()
			mi3.material_override = mat
			vp.add_child(mi3)
		bub_shot_t = lamp_t + 1.0
	for ua in OS.get_cmdline_user_args():
		if str(ua).begins_with("--skinui=") and lamp_t > 1.5 and not test_done:
			test_done = true
			if str(ua).substr(9) == "bestiary":
				for be in Bestiary.ENTRIES:
					if not gm.persist.has("bestiary"):
						gm.persist["bestiary"] = {}
					gm.persist["bestiary"][be[0]] = 3
				gm.beast_sel = 4
				gm.open_bestiary()
			else:
				gm.inv_toggle()
			bub_shot_t = lamp_t + 0.8
	if OS.get_cmdline_user_args().has("--skindoor") and world_on and lamp_t > 4.0 and not test_done and gm.doors.size() > 0:
		test_done = true
		var dd0: Dictionary = gm.doors[0]
		print("DOOR n=", gm.doors.size(), " dest=", dd0["dest"], " pos=", dd0["pos"])
		gm.player.position = (dd0["pos"] as Vector2) + Vector2(3, 3)
		bub_shot_t = lamp_t + 6.0
	if OS.get_cmdline_user_args().has("--skindoor") and test_done and lamp_t > 6.0 and lamp_t < 6.05:
		print("DOOR area now=", gm.area)
	if OS.get_cmdline_user_args().has("--dbgmenu") and lamp_t > 2.0 and not test_done:
		test_done = true
		var ke := InputEventKey.new()
		ke.keycode = KEY_F2
		ke.ctrl_pressed = true
		ke.shift_pressed = true
		ke.alt_pressed = true
		ke.pressed = true
		Input.parse_input_event(ke)
		bub_shot_t = lamp_t + 0.8
		print("DBG state before=", gm.state)
	if OS.get_cmdline_user_args().has("--skinfield") and world_on and lamp_t > 3.0 and not test_done and first_field.x > -9000.0:
		test_done = true
		gm.player.position = (first_field + Vector2(0, 3.0) + world_off) * 16.0
		bub_shot_t = lamp_t + 3.0
	if OS.get_cmdline_user_args().has("--pierdbg") and world_on and lamp_t > 3.0 and not test_done:
		test_done = true
		var cnt := 0
		var wat := 0
		for lz in range(-8, 9):
			for lx in range(-20, 3):
				var q := Vector2(lx * 8.0 + 4.0, lz * 8.0 + 4.0)
				var wdv := _water_dir(q)
				var ed: bool = _edge_game(q)
				if ed:
					wat += 1
				elif wdv.z > 0.0:
					cnt += 1
		print("PIERDBG water_lots=", wat, " lots_near_water=", cnt, " off=", world_off)
	if OS.get_cmdline_user_args().has("--skinpier") and world_on and lamp_t > 3.0 and not test_done:
		test_done = true
		var target := Vector2(-9999, -9999)
		for lx in range(-3, 3):
			for lz in range(-8, 9):
				var q := Vector2(lx * 8.0 + 4.0, lz * 8.0 + 4.0)
				if not _edge_game(q) and _water_dir(q).z > 0.0 and target.x < -9000.0:
					target = q
		if target.x < -9000.0:
			for lx in range(-24, -3):
				for lz in range(-8, 9):
					var q2 := Vector2(lx * 8.0 + 4.0, lz * 8.0 + 4.0)
					if not _edge_game(q2) and _water_dir(q2).z > 0.0 and target.x < -9000.0:
						target = q2
		print("PIERTARGET ", target)
		gm.player.position = (target + world_off) * 16.0
		gm.ensure_area(gm.player.position, 3)
		var sp0 := target
		pos = sp0
		_stream(true)
		pos = target + world_off
		bub_shot_t = lamp_t + 2.0
	if OS.get_cmdline_user_args().has("--skinedge") and world_on and lamp_t > 3.0 and not test_done:
		test_done = true
		var ex := 60
		while ex < 400 and gm.outside[gm.idx(Vector2i(ex, 592))] == 1:
			ex += 2
		gm.player.position = Vector2(float(ex + 4), 592.0) * 16.0
		print("EDGE first inside x=", ex)
		bub_shot_t = lamp_t + 3.0
	if OS.get_cmdline_user_args().has("--cuociaree") and world_on and lamp_t > 1.0 and not test_done:
		test_done = true
		_cuoci_aree()
		get_tree().quit()
	if OS.get_cmdline_user_args().has("--casestrada") and world_on and lamp_t > 1.0 and not test_done:
		test_done = true
		_case_sulla_strada()
		get_tree().quit()
	if OS.get_cmdline_user_args().has("--scrivifiumi") and world_on and lamp_t > 1.0 and not test_done:
		test_done = true
		_scrivi_fiumi_e_rilievi()
		get_tree().quit()
	if OS.get_cmdline_user_args().has("--cuoci") and world_on and lamp_t > 1.0 and not test_done:
		# cuoce in scene di Godot (scenes/mondo/blocchi/) i blocchi attorno all'eroe che non ne hanno gia' una
		test_done = true
		cuoci_on = true
		job_boost = true
		var lp := pos - world_off       # coordinate dei blocchi (il mondo di gioco e' spostato di world_off)
		var pc := Vector2i(floori(lp.x / CHS), floori(lp.y / CHS))
		var rg := 2
		for ta in OS.get_cmdline_user_args():
			if str(ta).begins_with("--cuociraggio="):
				rg = int(str(ta).substr(14))
		var k0 := pc - Vector2i(rg, rg)
		var k1 := pc + Vector2i(rg, rg)
		if OS.get_cmdline_user_args().has("--cuocitutto"):
			# tutta la mappa: prima la logica completa ogni zona (decide dove il 3D non sparge oggetti)
			var t0 := Time.get_ticks_msec()
			var nx := ceili(float(Game.MW) / gm.CH)
			var ny := ceili(float(Game.MH) / gm.CH)
			for cy in ny + 1:
				for cx in nx + 1:
					gm.gen_chunk(cx, cy)
			for cy in ny:
				for cx in nx:
					gm.finalize_chunk(Vector2i(cx, cy))
			print("CUOCI logica completata in %d ms" % (Time.get_ticks_msec() - t0))
			k0 = Vector2i(floori(-world_off.x / CHS), floori(-world_off.y / CHS))
			k1 = Vector2i(floori((Game.MW - world_off.x) / CHS), floori((Game.MH - world_off.y) / CHS))
		for kz in range(k0.y, k1.y + 1):
			for kx in range(k0.x, k1.x + 1):
				var kk := Vector2i(kx, kz)
				cuoci_solo[kk] = true
				if not job_keys.has(kk):
					blocchi_dati.erase(kk)
					_enqueue(kk)
		print("CUOCI blocchi=", cuoci_solo.size(), " attorno a ", pc, " pos ", pos)
	if OS.get_cmdline_user_args().has("--blocchivedi") and world_on and lamp_t > 1.0 and not test_done:
		test_done = true          # prova dei blocchi cotti: uno scatto all'avvio (o in --blocchivai=x,y, celle) e i conti
		for mg in megas:
			print("MEGA ", mg[0], " cella ", (mg[1] as Vector2) + world_off)
		bub_shot_t = lamp_t + 3.0
		for ta in OS.get_cmdline_user_args():
			if str(ta).begins_with("--blocchivai="):
				var xy := str(ta).substr(13).split(",")
				gm.player.position = Vector2(float(xy[0]), float(xy[1])) * 16.0
				bub_shot_t = lamp_t + 8.0
	if OS.get_cmdline_user_args().has("--blocchivedi") and test_done and bub_shot_n >= 1:
		print("BLOCCHI attesa %d ms" % [cotto_attesa_us / 1000])
		var nv := 0
		var np := 0
		var nb := 0
		for kc in chunks:
			nv += blocchi_dati.get(kc, []).size()
			np += (chunks[kc].get("pieces", []) as Array).size()
			nb += (chunks[kc].get("breakables", []) as Array).size()
		print("BLOCCHI letti=%d in %d ms; nei blocchi visibili: nodi=%d pezzi=%d rompibili=%d, blocchi=%d, eroe=%s" % [cotto_n, cotto_us / 1000, nv, np, nb, chunks.size(), pos - world_off])
		get_tree().quit()
	if cuoci_on and test_done and Engine.get_process_frames() % 120 == 0:
		print("CUOCI in coda=%d scritti=%d" % [jobs.size(), cuoci_fatti.size()])
	if cuoci_on and test_done and jobs.is_empty():
		cuoci_on = false
		print("CUOCI scritti=", cuoci_fatti.size(), " ", cuoci_fatti)
		get_tree().quit()
	if bub_shot_t > 0.0 and lamp_t > bub_shot_t:
		get_viewport().get_texture().get_image().save_png("user://bub_%d.png" % bub_shot_n)
		bub_shot_n += 1
		bub_shot_t = lamp_t + 0.25 if bub_shot_n < 3 else -1.0
	for ta in OS.get_cmdline_user_args():
		if str(ta).begins_with("--skinbubble=") and lamp_t > 1.2 and not test_done:
			test_done = true
			var tid := str(ta).substr(13)
			var cls := "jackpot" if Chrono.JACKPOT.has(tid) else ("gun" if Chrono.GUN.has(tid) else ("use" if Chrono.USE.has(tid) else "junk"))
			ChronoBubble.spawn(gm, {"id": tid, "cls": cls}, false)
			bub_shot_t = lamp_t + 0.95
		if str(ta).begins_with("--skinveh=") and lamp_t > 2.0 and not test_done:
			test_done = true
			gm.player.board(str(ta).substr(10))
	if OS.get_cmdline_user_args().has("--noshadow"):
		sun.shadow_enabled = false
	if OS.get_cmdline_user_args().has("--no2d") and world_on and not no2d_done:
		no2d_done = true
		for g in gm.ents.get_children():
			if g is Prop and bool(g.scene):
				g.process_mode = Node.PROCESS_MODE_DISABLED
		print("NO2D done")
	if (perf_on or OS.get_cmdline_user_args().has("--hold")) and (str(gm.state) == "story" or str(gm.state) == "title"):
		gm.state = "play"
	var want: bool = str(gm.area) != "" and gm.state != "title"
	if want != active:
		active = want
		post_rect.visible = active
		tilt_rect.visible = active and tilt_liv > 0
		sharp_layer.visible = active
		_show_2d(not active)
		if not active:
			for k in dyn.keys():
				_drop_dyn(k)
	if not active:
		return
	if bg_task != -1 and (str(gm.area) != "world" or not world_on or built_area != "world"):
		bg_sync()
	if str(gm.area) == "world":
		if not world_on and built_area != "world" and world_stashed and world_stash_seed == int(gm.world_seed) and not chunks.is_empty() and not OS.get_cmdline_user_args().has("--nocache"):
			_world_unstash()
		elif not world_on or built_area != "world":
			_world_clear()
			for k in dyn.keys():
				_drop_dyn(k)
			room_lamps.clear()
			decor_lights.clear()
			room_theme.clear()
			built_area = "world"
			world_on = true
			W3DCine.precarica()
			_elev_build()
			_elev_set(true)
			vp.size = Vector2i(960, 540)      # stessa risoluzione degli interni: stesso aspetto grafico
			post_mat.set_shader_parameter("px", Vector2(960, 540))
			_world_clear()
			_world_init()
	elif built_area != str(gm.area) or built_grid_id != gm.grid.size() or world_on or CasaNuova.accesa != Materia.interno(self):
		if world_on:
			if OS.get_cmdline_user_args().has("--nocache"):
				_world_clear()
				for k in chunks:
					(chunks[k]["node"] as Node3D).queue_free()
				chunks.clear()
				jobs.clear()
				job_keys.clear()
			else:
				_world_stash()
		world_on = false
		_elev_set(false)
		gm.mm3d = null
		edge_fn = Callable()
		river_fn = Callable()
		grid_road_fn = Callable()
		vp.size = Vector2i(960, 540)
		post_mat.set_shader_parameter("px", Vector2(960, 540))
		_rebuild_static()
		for l in gm.fx.get_children():
			if l is Label:
				l.set_meta("tracked", true)
	lamp_t += dt
	lamp_n += 1.0
	if perf_on:
		if int(lamp_t * 2.0) != int((lamp_t - dt) * 2.0):
			print("T ", snappedf(lamp_t, 0.1), " fps=", Engine.get_frames_per_second(), " chunks=", chunks.size(), " jobs=", jobs.size(), " pos=", pos, " fade=", snappedf(fade_a, 0.1))
		if jobs.is_empty() and chunks.size() >= 6:
			steady_clock += dt
		else:
			steady_clock = 0.0
		if steady_clock > 2.0:
			steady_n += 1
			steady_sum += dt
			if steady_sum >= 6.0:
				print("STEADY fps=", snappedf(steady_n / steady_sum, 0.1), " frame_ms=", snappedf(steady_sum / steady_n * 1000.0, 0.1), " chunks=", chunks.size(), " lamp_t=", snappedf(lamp_t, 0.1))
				get_tree().quit()
		if lamp_t > 90.0:
			print("STEADY non raggiunto, chunks=", chunks.size(), " jobs=", jobs.size())
			get_tree().quit()
		if lamp_t > 6.0:
			perf_n += 1
			perf_t += dt
			perf_max = maxf(perf_max, dt)
			perf_proc += Performance.get_monitor(Performance.TIME_PROCESS)
			perf_phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
			if dt > 0.07:
				print("HITCH ", snappedf(lamp_t, 0.1), " ", snappedf(dt * 1000.0, 1.0), "ms jobs=", jobs.size(), " chunks=", chunks.size())
		if lamp_t > 200.0:
			var tot := {}
			for kk in step_us:
				tot[kk] = [int(step_us[kk]) / 1000, step_n[kk]]
			print("STEPS(ms,n) ", tot)
			print("SKIN ms/frame=", snappedf(float(skin_us) / 1000.0 / maxf(lamp_n, 1.0), 0.1), " world_update=", snappedf(float(wu_us) / 1000.0 / maxf(lamp_n, 1.0), 0.1), " sync=", snappedf(float(sync_us) / 1000.0 / maxf(lamp_n, 1.0), 0.1), " fx=", snappedf(float(fx_us) / 1000.0 / maxf(lamp_n, 1.0), 0.1), " lamps=", snappedf(float(lamp_us) / 1000.0 / maxf(lamp_n, 1.0), 0.1))
			print("PROC ms/frame=", snappedf(perf_proc / maxf(perf_n, 1) * 1000.0, 0.1), " phys=", snappedf(perf_phys / maxf(perf_n, 1) * 1000.0, 0.1), " draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " prims=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " nodes=", Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
			print("PERF fps=", snappedf(perf_n / maxf(perf_t, 0.001), 0.1), " worst_ms=", snappedf(perf_max * 1000.0, 1.0), " chunks=", chunks.size(), " jobs=", jobs.size(), " gen_ms=", snappedf(gen_ms, 1.0), " fade_a=", snappedf(fade_a, 0.1), " state=", gm.state, " world=", world_on, " area=", gm.area)
			get_tree().quit()
	_show_2d(false)
	tilt_i = clampi(int(gm.settings.get("tilt", 0)), 0, TILTS.size() - 1)
	if not world_on:
		tilt_i = mini(tilt_i, 1)      # dentro case e sotterranei: dall'alto o al massimo il primo livello, mai di piu'
	var in_conca := str(gm.area) == CosaBoss.AREA      # la conca della Cosa: sempre inclinata, come la vetta di Gigowatt
	var fcam := CosaBoss.fase_camera()
	tilt_gradi = float(CosaBoss.CAMERA_GRADI_FASE[fcam]) if in_conca else 0.0      # quasi isometrica: bassa e con l'obiettivo stretto
	fov_forzato = float(CosaBoss.CAMERA_FOV_FASE[fcam]) if in_conca else 0.0
	if in_conca:
		tilt_i = maxi(int(gm.settings.get("tilt", 0)), 2)
	var colosso := (world_on or in_conca or str(gm.area) == "forge") and colosso_fuoco != Vector2.INF and gm.ufo == null and not fpv
	_colosso_k = move_toward(_colosso_k, 1.0 if colosso else 0.0, dt * 0.6)
	if colosso:
		tilt_i = maxi(tilt_i, colosso_tilt)
		var lato := float(CosaBoss.CAMERA_LATO_FASE[fcam]) if in_conca else 0.0
		cam_off = cam_off.lerp((colosso_fuoco - gm.player.position) / 16.0 * 0.5 + Vector2(lato, -2.0), 1.0 - exp(-dt * 2.0))      # il colosso e' alto: la camera guarda un po' piu' in la'
	else:
		cam_off = cam_off.lerp(Vector2.ZERO, 1.0 - exp(-dt * 2.0))
	pos = ed.pos if (ed != null and ed.on) else gm.player.position / 16.0
	if world_on:
		var tw := Time.get_ticks_usec()
		_world_update()
		_unstick(dt)
		_figure_in_arrivo()
		mm_t -= dt
		if mm_t <= 0.0:
			mm_t = 0.35
			_update_minimap()
		wu_us += Time.get_ticks_usec() - tw
	Vento.giro(self, dt)
	if world_on:
		OmbreBlocchi.giro(self)
	if attori_fermi and str(gm.state) == "play":
		attori_fermi = false      # rete di sicurezza: si gioca, quindi tutti si muovono
	# una cutscene inquadra il mondo da terra: le quote stanno nello shader, e senza margine il motore scarta il suolo (buchi neri)
	var occhio := vp.get_camera_3d()
	in_cine = str(gm.state) == "fade" and occhio != null and occhio != cam
	if in_cine and world_on and Engine.get_process_frames() % 15 == 0:
		_tilt_cull(vp)
	# barre, mappa e obiettivo mai sopra una cutscene, chiunque li riaccenda; tornano quando si gioca
	if in_cine and gm.hud.visible:
		gm.hud.visible = false
		hud_spento = true
	elif hud_spento and str(gm.state) == "play":
		gm.hud.visible = true
		hud_spento = false
	# aggiorna gli oggetti del gioco
	var ts0 := Time.get_ticks_usec()
	if world_on:
		_sync_node2d(gm.player, true)
		var ppx: Vector2 = gm.player.position
		if Engine.get_process_frames() % 60 == 0:
			gm.pickups = gm.pickups.filter(func(x): return is_instance_valid(x))
		near_props_t -= 1
		if near_props_t <= 0:
			near_props_t = 12
			near_props.clear()
			for gp in gm.props:
				if is_instance_valid(gp) and _is_game_prop(gp) and (gp as Node2D).position.distance_squared_to(ppx) <= 640000.0:
					near_props.append(gp)
		for lst in [] if attori_fermi else [gm.enemies, gm.villagers, gm.allies, gm.spirit_nodes, gm.critters, near_props, gm.pickups]:
			for n in lst:
				if not is_instance_valid(n):
					continue
				var np2: Vector2 = (n as Node2D).position
				if np2.distance_squared_to(ppx) > 640000.0:      # oltre ~50 unita': non serve nemmeno controllarlo
					var nid: int = n.get_instance_id()
					if dyn.has(nid):
						_drop_dyn(nid)
					continue
				if lst == gm.props and bool(n.scene):
					continue
				_sync_node2d(n, false)
	else:
		for n in gm.ents.get_children():
			_sync_node2d(n, n == gm.player)
	_sync_macchia()
	sync_us += Time.get_ticks_usec() - ts0
	var tf0 := Time.get_ticks_usec()
	_sync_fx()
	_bubbles_cleanup()
	_popups_cleanup()
	_sync_slash()
	fx_us += Time.get_ticks_usec() - tf0
	# elimina cio' che non esiste piu'; i proiettili spariscono subito e lasciano scintille d'impatto
	for id in ([] if attori_fermi else dyn.keys()):
		var dd: Dictionary = dyn[id]
		if dd.has("src"):
			var sr = (dd["src"] as WeakRef).get_ref()
			if sr == null or not is_instance_valid(sr):
				if bool(dd.get("imp", false)):
					burst3d(dd["lp"], Color(1.0, 0.75, 0.4), 8, 55.0, 0.3)
				if dd.has("luce"):      # il dardo scoppia: un lampo del suo colore
					magia.lampo((dd["lp"] as Vector2) / 16.0, 1.2, dd["luce"], 8.0, 8.5, 0.30)
				_drop_dyn(id)
				continue
		if float(dd.get("seen", 0.0)) < lamp_t - 0.12:
			_drop_dyn(id)
	magia.giro(dt)
	shake = float(gm.shake_v) * 0.45
	_booms_update(dt)
	if world_on:
		# la camera sale un po' quando davanti c'e' un rilievo molto piu' alto, cosi' le montagne non ti finiscono addosso
		var e0 := elev_at(pos.x, pos.y)
		var ahead := e0
		for q in 6:
			ahead = maxf(ahead, elev_at(pos.x + cos(q * PI / 3.0) * 13.0, pos.y + sin(q * PI / 3.0) * 13.0))
		elev_y = lerpf(elev_y, e0 + minf(ahead - e0, 22.0) * 0.7, 0.12)
	else:
		elev_y = 0.0
	_passaggio_prima(dt)
	if gm.side_road != null:
		curve = maxf(side_scroll_saved_curve, 0.0) * (1.0 - lato_k())
		mat_chr.set_shader_parameter("side_cut_exempt", 1.0)
		mat_prop.set_shader_parameter("side_cut_exempt", 0.0)      # di fianco anche gli arredi davanti alla strada si tolgono
		gm.side_road.camera(self, dt)
	elif gm.side_scroll_active:
		# la radura temporale: inquadratura fissa di tre quarti fra il centro e l'eroe
		curve = 0.0
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.size = 10.0
		cam.fov = 38.6
		cam.near = 0.1
		cam.far = 120.0
		var center: Vector2 = gm.side_scroll_temporal_center
		var player_center: Vector2 = gm.player.position / Game.TS
		var focus := center.lerp(player_center, 0.5)
		var side_ground := elev_at(focus.x, focus.y)
		mat_chr.set_shader_parameter("side_cut_exempt", 1.0)
		RenderingServer.global_shader_parameter_set("w3d_side_cut", Vector4.ZERO)
		cam.position = Vector3(focus.x, side_ground + 20.0, focus.y + 24.0)
		cam.look_at(Vector3(focus.x, side_ground + 3.5, focus.y), Vector3.UP)
	else:
		mat_chr.set_shader_parameter("side_cut_exempt", 0.0)
		RenderingServer.global_shader_parameter_set("w3d_side_cut", Vector4.ZERO)
		if cam.projection == Camera3D.PROJECTION_ORTHOGONAL:
			cam.projection = Camera3D.PROJECTION_PERSPECTIVE
			cam.rotation_degrees = Vector3(-90, 0, 0)
			cam.near = 2.0
			cam.far = 120.0
		if gm.ufo != null and world_on:
			gm.ufo.camera(dt)
		else:
			_update_cam()
			if str(gm.area) == Voce.AREA and not fpv:
				Voce.camera(self, dt)
			elif str(gm.area) == CosaBoss.AREA and not fpv:
				_cam_cosa(dt)
			else:
				if _cine_fase >= 0:      # uscendo dalla conca la camera torna quella di sempre
					_cine_fase = -1
					cam.near = 2.0
				cine_giro = 0.0
			if world_on and not vr_tavolo and Engine.get_process_frames() % 10 == 5:
				_ombre_figure()
			if (tilt_i > 0 or vr_tavolo) and world_on and Engine.get_process_frames() % 20 == 0:
				_tilt_cull(vp)
	_passaggio_dopo()
	if fpv:
		_fpv_look(dt)
		_fpv_cam()
	_fp_gun_update()
	if gm.side_scroll_active and str(gm.side_scroll_mode) == "temporal_clearing" and not ufo_show_active():
		post_mat.set_shader_parameter("fisheye", 0.0 if fpv else TEMPORAL_FISHEYE)
	if OS.get_cmdline_user_args().has("--skintilt"):      # prova: camera inclinata per vedere il rilievo
		cam.rotation_degrees = Vector3(-42, 0, 0)
		cam.position.z += cam.position.y * 0.95
	dust.position = Vector3(pos.x, 3.0 + elev_y, pos.y)
	dust.visible = str(gm.area) != CosaBoss.AREA      # nella tana della Cosa niente pulviscolo bianco: solo buio e miasmi
	RenderingServer.global_shader_parameter_set("w3d_player", Vector3(pos.x, 0, pos.y))
	if world_on and elev_ok:      # sulla scalinata del rito il buco attorno all eroe parte dai suoi piedi, o si mangia i gradini
		_mp("hero_su", elev_at(pos.x, pos.y) - _elev_raw(pos.x, pos.y))
	else:
		_mp("hero_su", 0.0)
	if str(gm.area) == ForgeColpo.AREA or (cine != null and cine.active and cine.dream == null):      # nelle cutscene la camera e' della regia: una casa davanti all'eroe non si buca; nelle Forge i muri non si bucano attorno all'eroe: il buco a puntini sembrava un difetto
		_mp("hero_see", 0.0)
		_forge_hero_see = true
	elif _forge_hero_see:
		_mp("hero_see", 1.0)
		_forge_hero_see = false
	if vr_tavolo:
		fade_a = maxf(fade_a, vr_raggio)
	fade_a = lerpf(fade_a, vr_raggio if vr_tavolo else fade_cine if fade_cine > 0.0 else ed.fade if (ed != null and ed.on) else ((gm.ufo.view_radius if gm.ufo != null else (46.0 if fpv or gm.side_road != null else 27.0 + (cam_extra + colosso_alto * _colosso_k) * 0.9 + (90.0 - float(TILTS[tilt_i])) * 0.25)) if world_on else (70.0 if str(gm.area) == CosaBoss.AREA else 48.0)), 0.15)
	if not fixed_cam:
		var target_cam_h := (CAM_H_ROOM * CosaBoss.CAMERA_LONTANA + colosso_alto * _colosso_k) if str(gm.area) == CosaBoss.AREA else CAM_H_ROOM
		if world_on:
			target_cam_h = (CAM_H_WORLD_FAR if world_zoom_far else CAM_H_WORLD) + cam_extra + cam_promo + colosso_alto * _colosso_k
		cam_h = lerpf(cam_h, target_cam_h, 0.08)
	if fwd:
		env.ssao_enabled = not world_on
		env.volumetric_fog_enabled = not world_on and str(gm.area) != "forge"      # nella Forge la foschia volumetrica lavava i contrasti (lava e torce la illuminano)
		env.glow_enabled = false   # niente alone sfumato
		# nel mondo aperto: luce del motore originale (sole freddo con ombre + ambiente), niente tonemapping cinematografico
		sun.visible = world_on or str(gm.area) == CosaBoss.AREA      # la conca della Cosa e' all'aperto: luna con le ombre
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR if world_on else Environment.TONE_MAPPER_FILMIC
		env.tonemap_exposure = lerpf(float(_L("esposizione", 1.0)), float(_L("esposizione_scorrimento", 1.25)), lato_k()) if world_on else float(_L("esposizione", 0.9))
		env.fog_enabled = true
		env.fog_density = float(_L("fog_densita", 0.0035 if world_on else 0.012))
		env.fog_light_color = _L("fog_colore", Color(0.10, 0.11, 0.14) if world_on else Color(0.05, 0.05, 0.08)) as Color
	if world_on:
		# mondo aperto: stesse luci finte del motore originale (pozze calde sotto lampioni e falo')
		hero_light.visible = false
		var tl0 := Time.get_ticks_usec()
		_world_lamps()
		_live_flames()
		lamp_us += Time.get_ticks_usec() - tl0
		_mp("hero_glow", float(_L("bagliore_eroe", 0.34)))
		env.ambient_light_energy = float(_L("luce_ambiente_fwd", 0.07))
		sun.light_energy = float(_L("sole_energia", 0.14))
		env.ambient_light_color = (_L("colore_ambiente_fwd", Color(0.42, 0.44, 0.6)) as Color) * Chrono.world_tint()
	elif fwd:
		hero_light.visible = true
		_real_lights(dt)
		var zl := PackedVector4Array()
		zl.resize(16)
		_mp("lamps", zl)
		_mp("hero_glow", 0.0)
	else:
		_skin_lamps()
	if weather3d == null and world_on:
		weather3d = W3DWeather.new()
		weather3d.setup(self)
	if weather3d != null:
		weather3d.update(dt)      # cielo, pioggia, neve, nebbia e fulmini
	foto_mostra()      # il contrasto del mondo cupo anche dove il meteo non gira (prigione, dungeon)
	if str(gm.area) == CosaBoss.AREA:
		# la conca della Cosa: luna bassa e di lato dietro la frattura, ombre lunghe; il resto lo fa il buio
		sun.visible = true
		_luna_conca = true
		env.volumetric_fog_enabled = false      # la foschia schiariva tutto: qui buio vero
		env.ssao_enabled = true
		_cielo_conca(true)
		_luci_conca(dt)
		_luce_frattura()
	elif str(gm.area) == "forge" and not OS.get_cmdline_user_args().has("--noshadow"):
		# la Forge: una luce rossastra dall'alto e di lato con le ombre vere, cosi' Kilgore, i muri e i pezzi proiettano ombre sul ferro
		sun.visible = true
		sun.rotation_degrees = Vector3(-62, 28, 0)
		sun.light_color = Color(0.62, 0.66, 0.85)      # la fornace e' buia (1 gen): dall'alto solo un filo freddo, il caldo viene da lava e forni
		sun.light_energy = 0.11
		sun.shadow_enabled = true
		sun.shadow_bias = 0.06
		sun.shadow_normal_bias = 1.2
		_luna_forge = true
	elif _luna_forge:
		_luna_forge = false
		sun.light_cull_mask = 0xFFFFF
		sun.rotation_degrees = Vector3(-36, -35, 0)
	elif _luna_conca:
		_luna_conca = false
		sun.rotation_degrees = Vector3(-36, -35, 0)      # fuori dalla conca la luna torna dov'era
		_cielo_conca(false)
	_cine_tick(dt)
	if world_on:
		if story_marks == null:
			story_marks = W3DStoryMarks.new()
			story_marks.setup(self)
	if story_marks != null:
		story_marks.update(gm, dt)
	var curva := curve * _curva_k() * tilt_curve() * (0.3 if str(gm.area) == CosaBoss.AREA else 1.0)      # la conca e' larga: poca curvatura
	_mp("curve", curva)
	_mp("fade_a", fade_a)
	_mp("fade_b", fade_a + 18.0)
	RenderingServer.global_shader_parameter_set("w3d_curve", Vector3(curva, fade_a, fade_a + 18.0))
	RenderingServer.global_shader_parameter_set("disegno_scena", 1.0 if gm.state == "cine" or gm.state == "fade" or (cine != null and cine.active) else 0.0)      # cutscene: figure con le luci e la grana del mondo
	_mp("floor_min", (0.04 if world_on or str(gm.area) == CosaBoss.AREA else 0.34) if (not fwd or world_on) else 0.0)
	mat_chr.set_shader_parameter("gamma_in", 2.0)
	mat_chr.set_shader_parameter("boost", 1.8)
	mat_chr.set_shader_parameter("sat_k", 1.35)
	mat_chr.set_shader_parameter("lamp_cap", CHAR_LAMP_CAP if world_on else 0.0)
	if not fwd and not world_on:
		_mp("hero_glow", 0.55)
	mat.set_shader_parameter("patt", 1.0 if world_on or str(gm.area) == CosaBoss.AREA or str(gm.area) == ForgeColpo.AREA else 0.0)      # le Forge del colpo: ghisa e mattoni con le trame dipinte del gioco
	mat.set_shader_parameter("boost", 0.27 if world_on else 1.0)
	mat.set_shader_parameter("sat_k", 1.25 if world_on else 1.0)
	if mat_ground != null:
		mat_ground.set_shader_parameter("boost", 0.27)
		mat_ground.set_shader_parameter("sat_k", 1.25)
	mat_chr.set_shader_parameter("patt", 0.0)
	mat_prop.set_shader_parameter("patt", 0.0)
	mat_prop.set_shader_parameter("boost", 0.42 if world_on else 0.9)
	mat_prop.set_shader_parameter("sat_k", 1.1)
	mat_prop.set_shader_parameter("floor_min", (0.04 if world_on or str(gm.area) == CosaBoss.AREA else 0.34) if (not fwd or world_on) else 0.0)
	RovineVere.nuova = fwd and int(gm.settings.get("materia", 0)) == 1
	if world_on and RovineVere.nuova != blocchi_nuovi:      # cambiata la grafica: i blocchi gia' in piedi si rifanno, dal piu' vicino
		blocchi_nuovi = RovineVere.nuova
		for torre: Node3D in get_tree().get_nodes_in_group("torre_campana"):
			CampanaCine.veste(torre)
		var da_rifare := chunks.keys()
		da_rifare.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _lontano(a) < _lontano(b))
		pending_rebuild.clear()
		for k: Vector2i in da_rifare:
			pending_rebuild[k] = true
	Materia.giro(self, dt)      # la grafica nuova (Impostazioni > GRAFICA): dopo meteo e luci, li regola
	var in_radura: bool = gm.side_scroll_active and str(gm.side_scroll_mode) == "temporal_clearing" and not ufo_show_active()
	_radura_k = move_toward(_radura_k, 1.0, dt / 1.5) if in_radura else 0.0      # si schiarisce piano: niente scatto uscendo dalla cutscene
	if in_radura:
		# la radura di notte era troppo buia (28 dic): il chiarore freddo della tempesta temporale, qualunque ora sia
		env.ambient_light_color = env.ambient_light_color.lerp(Color(0.50, 0.55, 0.78), 0.7 * _radura_k)
		env.ambient_light_energy = lerpf(env.ambient_light_energy, maxf(env.ambient_light_energy, 0.85), _radura_k)
		env.tonemap_exposure = lerpf(env.tonemap_exposure, maxf(env.tonemap_exposure, 1.9), _radura_k)
		sun.light_color = sun.light_color.lerp(Color(0.66, 0.72, 1.0), 0.7 * _radura_k)
		sun.light_energy = lerpf(sun.light_energy, maxf(sun.light_energy, 0.85), _radura_k)
	elif Materia.accesa and gm.ufo is CarChase:
		# l'inseguimento e' di notte sotto la pioggia: a quella velocita' la strada e le barricate si devono leggere (28 dic)
		env.ambient_light_energy = maxf(env.ambient_light_energy, 0.5)
		env.tonemap_exposure = maxf(env.tonemap_exposure, 1.4)
		sun.light_color = sun.light_color.lerp(Color(0.66, 0.72, 1.0), 0.4)
		sun.light_energy = maxf(sun.light_energy, 0.5)
	if want_shot:
		_shot(dt)


func _skin_lamps() -> void:
	var cand: Array = []
	for f in gm.flick:
		var l = f[0]
		if not is_instance_valid(l):
			continue
		var gp: Vector2 = (l as Node2D).global_position / 16.0
		cand.append([gp.distance_squared_to(pos), Vector4(gp.x, 1.8, gp.y, minf(2.4, float(f[1]) * 1.6)), Vector3(0.92, 0.74, 0.60)])
	for dl in decor_lights:
		var dv: Vector3 = dl
		cand.append([Vector2(dv.x, dv.z).distance_squared_to(pos), Vector4(dv.x, dv.y, dv.z, 1.6), Vector3(0.92, 0.74, 0.60)])
	for rl in room_lamps:
		var rp: Vector2 = rl[0]
		var lc: Color = rl[1]
		cand.append([rp.distance_squared_to(pos) * 1.4, Vector4(rp.x, 4.0, rp.y, 0.5), Vector3(lc.r, lc.g, lc.b)])
	cand.sort_custom(func(a, b): return a[0] < b[0])
	var arr := PackedVector4Array()
	var cols := PackedVector3Array()
	for i in 16:
		if i < cand.size():
			var lv: Vector4 = cand[i][1]
			var fl := 1.0 + sin(lamp_t * 11.0 + lv.x * 3.1) * 0.09 + sin(lamp_t * 23.0 + lv.z) * 0.05
			if (cand[i][2] as Vector3).z > 0.9:
				fl = 1.0 + sin(lamp_t * 1.3 + lv.x) * 0.06     # il bagliore freddo respira lentamente
			arr.append(Vector4(lv.x, lv.y, lv.z, lv.w * fl))
			cols.append(cand[i][2])
		else:
			arr.append(Vector4(0, 0, 0, 0))
			cols.append(Vector3(0, 0, 0))
	_mp("lamps", arr)
	_mp("lamp_col", cols)


func _shot(dt: float) -> void:
	shot_t += dt
	if OS.get_cmdline_user_args().has("--skinkill") and shot_t > 2.6 and not killed_test:
		killed_test = true
		for e in gm.enemies.duplicate():
			if e.position.distance_to(gm.player.position) < 260.0:
				e.hurt(99999.0, Vector2.RIGHT, 0.0, false)
	if OS.get_cmdline_user_args().has("--elevslope"):
		gm.player.hp = gm.player.max_hp
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--elevxy=") and shot_t > 0.5 and shot_t < 0.6 and world_on:
			var xy := str(a).substr(9).split(",")
			gm.player.position = Vector2(float(xy[0]), float(xy[1])) * 16.0
			print("QUOTA nel punto: ", elev_at(float(xy[0]), float(xy[1])))
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--elevseed=") and shot_t > 0.5 and shot_t < 0.6 and world_on:
			var sv: Vector2i = gm.SEEDS[int(str(a).substr(11))]
			var off := Vector2.ZERO
			if OS.get_cmdline_user_args().has("--elevoff"):
				off = Vector2(22, 0)
			if OS.get_cmdline_user_args().has("--elevslope"):
				var bestg := 0.0
				for dz in range(-60, 61, 2):
					for dx in range(-60, 61, 2):
						var qx := sv.x + dx
						var qz := sv.y + dz
						if not gm.inb(Vector2i(qx, qz)) or gm.grid[gm.idx(Vector2i(qx, qz))] == 0 or gm.road[gm.idx(Vector2i(qx, qz))] == 1:
							continue
						var gr := absf(elev_at(qx + 1.0, qz) - elev_at(qx - 1.0, qz)) + absf(elev_at(qx, qz + 1.0) - elev_at(qx, qz - 1.0))
						if gr > bestg:
							bestg = gr
							off = Vector2(dx, dz)
				print("PENDIO max=", bestg / 4.0, " a ", off)
			gm.player.position = (Vector2(sv) + off) * 16.0
			print("QUOTA nel punto: ", elev_at(sv.x + off.x, sv.y + off.y))
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--skinroom=") and shot_t > 0.5 and shot_t < 0.6:
			var ri := int(str(a).substr(11))
			if ri < gm.rooms.size():
				var rr: Rect2i = gm.rooms[ri]
				gm.player.position = (Vector2(rr.position) + Vector2(rr.size) * 0.5) * 16.0
		if str(a).begins_with("--skincam="):
			cam_h = float(str(a).substr(10))
			fixed_cam = true
	if OS.get_cmdline_user_args().has("--fxtest"):
		var pp: Vector2 = gm.player.position
		if fx_step == 0 and shot_t > 1.0:
			fx_step = 1
			gm.spawn_hazard(pp + Vector2(-70, -20), 40.0, 3.9, 0.3, 0.0, 0.0, Color(1.0, 0.3, 0.2))
			gm.spawn_hazard(pp + Vector2(60, -30), 30.0, 0.8, 9.0, 0.0, 0.5, Color(0.55, 0.9, 0.3))
			gm.spawn_hazard(pp + Vector2(0, -75), 34.0, 2.4, 0.3, 0.0, 0.0, Color(0.7, 0.35, 1.0))
		if shot_t > 2.4 + fx_step * 0.0 and fx_step >= 1 and int(shot_t * 2.0) != fx_last:
			fx_last = int(shot_t * 2.0)
			if shot_t < 8.0:
				gm.spawn_parrow(pp + Vector2(-20, 30), Vector2.from_angle(-0.9 + randf() * 0.3), 70.0, 1.0, 2.5, 3, Color(0.7, 0.4, 1.0), {}, 0.0, true)
				gm.spawn_parrow(pp + Vector2(20, 40), Vector2.from_angle(-2.2 + randf() * 0.3), 70.0, 1.0, 2.5, 3, Color(0.5, 0.8, 1.0), {"f": "staff", "a": ["gelo"]}, 0.0, true)
	if shot_t > 3.0 + shot_n * 2.0 and shot_n < 3:
		get_viewport().get_texture().get_image().save_png("user://skin_%d.png" % shot_n)
		shot_n += 1
	if shot_n >= 3:
		print("SKIN fps=", Engine.get_frames_per_second(), " dyn=", dyn.size(), " area=", gm.area, " enemies=", gm.enemies.size(), " props=", gm.props.size())
		get_tree().quit()


# ------------------------------------------------------------------ prima persona (prova): F7 nel mondo aperto
var fpv := false
var fpv_yaw := 0.0
var fpv_pitch := -0.04
var fpv_curve_saved := 0.017
var fpv_char_saved := 0


func fpv_set(on: bool) -> void:
	if on == fpv:
		return
	if on and (not (world_on or str(gm.area) == ForgeColpo.AREA) or (ed != null and ed.on) or str(gm.state) != "play"):      # nelle Forge del colpo la prima persona la comanda forge_colpo.gd
		return
	fpv = on
	RenderingServer.global_shader_parameter_set("w3d_sporco", 1.0 if on else 0.0)
	if on:
		var fc: Vector2 = gm.player.face
		fpv_yaw = atan2(-fc.x, -fc.y)
		fpv_pitch = -0.04
		if gm.side_scroll_active and is_instance_valid(side_scroll_temporal_ufo):
			var to_ufo := Vector2(side_scroll_temporal_ufo.position.x, side_scroll_temporal_ufo.position.z) - (gm.player.position as Vector2) / 16.0
			if to_ufo.length() > 1.0:
				fpv_yaw = atan2(-to_ufo.x, -to_ufo.y)
			fpv_pitch = 0.3          # un invito ad alzare lo sguardo: la mira la fa il giocatore
		fpv_curve_saved = curve
		fpv_char_saved = char_mode
		if char_mode != 3:
			char_mode = 1            # in prima persona i personaggi sono a blocchi (pixel dello sprite -> cubi), in piedi e di fronte
			exact_chars = true       # (i disegnati restano disegnati; chi non ha ancora la sua scena va a blocchi)
		for k in dyn.keys():
			_drop_dyn(k)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if str(gm.area) != ForgeColpo.AREA:
			gm.say("PRIMA PERSONA (%s PER TORNARE)" % gm.view_key())
	else:
		curve = fpv_curve_saved
		char_mode = fpv_char_saved
		exact_chars = char_mode < 2
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if gm.use_pad else Input.MOUSE_MODE_VISIBLE
		cam.fov = 38.6
		cam.near = 2.0
		cam.far = 120.0
		cam.rotation_degrees = Vector3(-90, 0, 0)
		for k in dyn.keys():
			_drop_dyn(k)


## la camera diventa gli occhi dell'eroe: altezza 1.75, direzione dal mouse, niente curvatura del mondo
func _fpv_cam() -> void:
	var forgia := str(gm.area) == ForgeColpo.AREA
	if not (world_on or forgia) or str(gm.state) != "play" or (ed != null and ed.on):
		fpv_set(false)
		return
	curve = 0.0
	cam.fov = 78.0
	cam.near = 0.12
	cam.far = 260.0
	cam.position = Vector3(pos.x, (elev_at(pos.x, pos.y) if world_on else 0.0) + 1.75, pos.y)
	cam.rotation = Vector3(fpv_pitch, fpv_yaw, 0.0)
	env.fog_density = 0.03 if forgia else 0.011
	env.fog_light_color = Color(0.12, 0.07, 0.05) if forgia else Color(0.07, 0.08, 0.12)


# ------------------------------------------------------------------ arma in mano in prima persona
const FP_GUNS := {"rocket": "bazooka", "shotgun": "pompa", "plasma": "fucileplasma", "pistol": "pistola", "laserpistol": "laserpistol"}
const FP_GUN_POS := Vector3(0.46, -0.42, -1.15)      # rispetto alla camera
const FP_GUN_LEN := 1.15
const FP_PISTOL_LEN := 0.62


func fp_gun_len(family: String) -> float:
	return FP_PISTOL_LEN if family in ["pistol", "laserpistol"] else FP_GUN_LEN
var fp_gun: MeshInstance3D
var fp_gun_kind := ""


## nella radura, con un'arma temporale raccolta, in mano si vede QUELLA (in 3D), non l'arma di tutti i giorni
func fp_temporal_family() -> String:
	if fpv and gm.side_scroll_active and str(gm.side_scroll_mode) == "temporal_clearing" and float(gm.side_scroll_weapon_t) > 0.0:
		return str(gm.side_scroll_weapon_family)
	return ""


func _fp_gun_update() -> void:
	var family := fp_temporal_family()
	if family == "" or not FP_GUNS.has(family):
		if fp_gun != null:
			fp_gun.visible = false
		return
	if fp_gun == null:
		fp_gun = MeshInstance3D.new()
		var m := mat_prop.duplicate() as ShaderMaterial
		m.set_shader_parameter("curve", 0.0)
		m.set_shader_parameter("fade_a", 90.0)
		m.set_shader_parameter("fade_b", 110.0)
		m.set_shader_parameter("floor_min", 0.75)
		m.set_shader_parameter("boost", 0.75)
		fp_gun.material_override = m
		fp_gun.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vp.add_child(fp_gun)
		fp_gun_kind = ""
	if fp_gun_kind != family:
		fp_gun_kind = family
		fp_gun.mesh = W3DChrono.mesh(str(FP_GUNS[family]))
	fp_gun.visible = true
	var box := fp_gun.mesh.get_aabb()
	var k := fp_gun_len(family) / maxf(box.size.x, 0.1)
	var kick := clampf(float(gm.side_scroll_weapon_cd) / 0.35, 0.0, 1.0)      # rinculo
	var bob := sin(lamp_t * 2.1) * 0.008
	# i modelli sono lunghi lungo +X: girati di un quarto, la canna guarda avanti
	var turn := Basis(Vector3.RIGHT, kick * 0.22) * Basis(Vector3.UP, PI * 0.5)
	var local := Transform3D(turn * Basis.from_scale(Vector3.ONE * k), FP_GUN_POS + Vector3(0.0, bob, kick * 0.16))
	local.origin -= local.basis * box.get_center()
	var world: Transform3D = cam.transform * local
	world.origin.y -= elev_at(world.origin.x, world.origin.z)      # lo shader del mondo riaggiunge la quota
	fp_gun.transform = world


## punta dell'arma in mano, in coordinate 3D (quota assoluta)
func fp_muzzle() -> Vector3:
	if fp_temporal_family() != "":
		return cam.transform * (FP_GUN_POS + Vector3(0.0, 0.06, -fp_gun_len(fp_temporal_family()) * 0.5))
	# l'arma di tutti i giorni e' disegnata dall'interfaccia in basso a destra: si parte dalla sua punta
	var size_ui: Vector2 = gm.hud.get_viewport_rect().size
	var tip_h := 40.0
	if gm.player.wspr != null and gm.player.wspr.texture != null:
		tip_h = float(gm.player.wspr.texture.get_height()) * 3.0
	var tip := Vector2(size_ui.x * 0.82, size_ui.y + 3.0) + Vector2(sin(0.18), -cos(0.18)) * tip_h
	var on_vp := tip * Vector2(vp.size) / size_ui
	return cam.project_position(on_vp, 1.25)


## dove punta il mirino: alla distanza di cio' che si sta guardando, cosi' il colpo (che parte di lato) ci arriva
func fp_aim_point() -> Vector3:
	var eye: Vector3 = cam.position
	var fwd_dir: Vector3 = -cam.global_transform.basis.z
	var reach := 11.0
	if gm.side_scroll_active and is_instance_valid(side_scroll_temporal_ufo):
		var u := side_scroll_temporal_ufo.position
		reach = clampf(eye.distance_to(u + Vector3(0.0, elev_at(u.x, u.z), 0.0)), 6.0, 45.0)
	else:
		var best := 0.975      # entro una decina di gradi dal centro dello schermo
		for e in gm.enemies:
			var q: Vector2 = e.position / Game.TS
			var to := Vector3(q.x, elev_at(q.x, q.y) + 0.9, q.y) - eye
			var dist := to.length()
			if dist < 18.0 and dist > 0.6 and fwd_dir.dot(to / dist) > best:
				best = fwd_dir.dot(to / dist)
				reach = dist
	return eye + fwd_dir * reach


func fpv_pitch_max() -> float:
	return 1.5 if gm.side_scroll_active else 1.2


func _fpv_look(dt: float) -> void:
	var aim := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	var target: Enemy = gm.player.lock
	if target != null and is_instance_valid(target) and not target.dying and aim.length() <= 0.25:
		var delta: Vector2 = target.position - gm.player.position
		var target_yaw := atan2(-delta.x, -delta.y)
		fpv_yaw += clampf(angle_difference(fpv_yaw, target_yaw), -5.0 * dt, 5.0 * dt)
		var target_pos := target.position / Game.TS
		var target_height := elev_at(target_pos.x, target_pos.y) + 0.9
		var eye_height := elev_at(pos.x, pos.y) + 1.75
		var target_pitch := atan2(target_height - eye_height, delta.length() / Game.TS)
		fpv_pitch = move_toward(fpv_pitch, clampf(target_pitch, -1.2, 1.2), 5.0 * dt)
		return
	if target != null and aim.length() > 0.25:
		gm.player.lock = null
	if aim.length() <= 0.25:
		return
	fpv_yaw -= aim.x * 2.4 * dt
	fpv_pitch = clampf(fpv_pitch - aim.y * 1.8 * dt, -1.2, fpv_pitch_max())


func _unhandled_input(ev: InputEvent) -> void:
	if cine != null and cine.active:
		get_viewport().set_input_as_handled()
		if cine.edit:
			if cine.ed != null:
				cine.ed.input(ev)
		elif cine.dream != null:
			pass      # il messaggio nel sonno si salta solo tenendo premuto (w3d_dream.gd)
		elif ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode in [KEY_ENTER, KEY_SPACE, KEY_ESCAPE] and not (cine.stage != null and ev.keycode == KEY_SPACE):
			cine.skip()
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F10 and world_on and str(gm.state) == "play":
		start_cine("liberazione" if ev.shift_pressed else "ufo")      # scorciatoia per rivedere la sequenza dell'ufo (Shift = la liberazione) da qualunque partita (non serve rigiocare dall'inizio)
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F7 and ev.shift_pressed:
		gm._debug_activate_function("morbida:%d" % (int(gm.settings.get("morbida", 0)) + 1))
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F7 and ev.alt_pressed:
		gm._debug_activate_function("pixel:%d" % (int(gm.settings.get("grana", 2)) + 1))
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F7 and (fpv or gm.fpv_choice()):
		fpv_set(not fpv)
		return
	if fpv and ev is InputEventMouseMotion:
		var mm := ev as InputEventMouseMotion
		fpv_yaw -= mm.relative.x * 0.0026
		fpv_pitch = clampf(fpv_pitch - mm.relative.y * 0.0026, -1.2, fpv_pitch_max())
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F4 and not ev.alt_pressed:
		cycle_tilt()
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F8:
		if ev.alt_pressed:
			if weather3d != null:
				weather3d.cycle_cupo()
		elif ev.ctrl_pressed:
			cycle_disegno_contorno()
		elif ev.shift_pressed:
			cycle_disegno_stile()
		else:
			cycle_char_mode()


## quanta curvatura del mondo resta con la camera inclinata: 1 dall'alto, poi cala (le cutscene hanno la loro camera)
func tilt_curve() -> float:
	if vr_tavolo:
		return 0.0
	if tilt_i == 0 or not world_on or fpv or (cine != null and cine.active):
		return 1.0
	return clampf((float(TILTS[tilt_i]) - 40.0) / 50.0, 0.0, 1.0)


func cycle_tilt() -> void:
	tilt_i = (tilt_i + 1) % TILTS.size()
	gm.settings["tilt"] = tilt_i
	gm.save_settings()
	gm.say("CAMERA DALL'ALTO" if tilt_i == 0 else "CAMERA INCLINATA %d GRADI" % int(TILTS[tilt_i]))


## dove si mira su un nemico, nel mondo 3D: il petto; della Cosa il pezzo che si vede (CosaBoss.punto_mira)
func punto_nemico(e: Enemy) -> Vector3:
	if e.col is CosaBoss:
		return (e.col as CosaBoss).punto_mira()
	var q := e.position / float(Game.TS)
	return Vector3(q.x, _disegno_y(q.x, q.y) + 0.8 * maxf(e.scl, 0.6), q.y)


## con la camera inclinata il mouse del 2D non corrisponde piu' al suolo: si tira il raggio dalla camera
## fino all'altezza del petto dell'eroe. Ritorna la posizione in pixel di gioco.
func mouse_aim() -> Vector2:
	var screen := get_viewport().get_visible_rect().size
	var at: Vector2 = get_viewport().get_mouse_position() * Vector2(vp.size) / screen
	var from := cam.project_ray_origin(at)
	var way := cam.project_ray_normal(at)
	var cs := CosaBoss.istanza
	if str(gm.area) == CosaBoss.AREA and cs != null and is_instance_valid(cs) and CosaBoss.fase_camera() < 2:
		# camera rasoterra: si mira a cio' che sta sotto il puntatore, alla distanza della Cosa (il suolo quasi non si vede)
		var tz := (cs.position.y / 16.0 - from.z) / minf(way.z, -0.05)
		if way.y < -0.01:
			tz = minf(tz, (elev_at(pos.x, pos.y) + 0.7 - from.y) / way.y)
		var q := from + way * maxf(tz, 1.0)
		return Vector2(q.x, q.z) * Game.TS
	if way.y > -0.01:
		return gm.player.get_global_mouse_position()
	var hit := from + way * ((elev_at(pos.x, pos.y) + 0.7 - from.y) / way.y)
	return Vector2(hit.x, hit.z) * Game.TS


## le quote sono aggiunte nello shader: da inclinata il motore scarterebbe cose che invece si vedono
## I blocchi del mondo hanno un ingombro su misura: alto quanto colline e curvatura, stretto ai lati. Col margine largo in
## tutte le direzioni ogni pezzo di mondo, anche lontano, veniva ridisegnato nelle ombre di ogni fiamma (28 dic).
const RIQ_SU := 32.0
const RIQ_GIU := 90.0


## una figura e' fatta di 40-65 pezzi e ognuno si ridisegna in ogni ombra: oltre questa distanza l'ombra non si vede, si spegne
const OMBRA_FIG := 24.0
## occhi, denti, dita, fibbie: pezzi piu' corti di cosi' (in celle) a terra non si distinguono, ma ognuno era un disegno per ogni ombra
const OMBRA_MINUTA := 0.30


func _ombre_minute(nd: Node3D) -> void:
	nd.set_meta("ombre_minute", true)
	for x: Node in nd.find_children("*", "MeshInstance3D", true, false):
		var g := x as MeshInstance3D
		if g.mesh == null or g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			continue
		var lato := g.mesh.get_aabb().size * g.global_transform.basis.get_scale()
		if maxf(lato.x, maxf(lato.y, lato.z)) < OMBRA_MINUTA:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _ombre_figure() -> void:
	for id in dyn:
		var nd := dyn[id].get("node") as Node3D
		if nd == null or not is_instance_valid(nd):
			continue
		if not nd.has_meta("ombre_minute") and not "minute" in Materia.prova_senza:
			_ombre_minute(nd)
		var dist := Vector2(nd.global_position.x, nd.global_position.z).distance_to(pos)
		var spenta := bool(nd.get_meta("senza_ombra", false))
		var vuole := dist > OMBRA_FIG + (-2.0 if spenta else 2.0)
		if vuole == spenta or "figure" in Materia.prova_senza:
			continue
		nd.set_meta("senza_ombra", vuole)
		for x: Node in nd.find_children("*", "GeometryInstance3D", true, false):
			var g := x as GeometryInstance3D
			if vuole and g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				g.set_meta("ombra_tolta", true)
			elif not vuole and g.has_meta("ombra_tolta"):
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				g.remove_meta("ombra_tolta")


func _riquadri_blocchi() -> void:
	for k in chunks:
		var nd := chunks[k]["node"] as Node3D
		if nd != null and is_instance_valid(nd):
			_riquadri(nd)


func _riquadri(node: Node) -> void:
	for child in node.get_children():
		var mi := child as MeshInstance3D
		if mi != null and mi.mesh != null and int(mi.get_meta("riquadro", 0)) != mi.mesh.get_instance_id():
			var b := mi.global_transform.basis
			if b.is_equal_approx(Basis.IDENTITY):
				var a := mi.mesh.get_aabb()
				mi.custom_aabb = AABB(a.position - Vector3(1.5, RIQ_GIU, 1.5), a.size + Vector3(3.0, RIQ_GIU + RIQ_SU, 3.0))
				mi.extra_cull_margin = 0.0
				mi.set_meta("riquadro", mi.mesh.get_instance_id())
		_riquadri(child)


func _tilt_cull(node: Node) -> void:
	if node == vp and world_on and not "riquadri" in Materia.prova_senza:
		_riquadri_blocchi()
	for child in node.get_children():
		if child.has_meta("riquadro"):
			continue
		if child is GeometryInstance3D and (child as GeometryInstance3D).extra_cull_margin < SideRoad.CULL_MARGIN:
			(child as GeometryInstance3D).extra_cull_margin = SideRoad.CULL_MARGIN
		_tilt_cull(child)


func cycle_char_mode() -> void:
	char_mode = (char_mode + 1) % 4
	exact_chars = char_mode < 2
	for k in dyn.keys():
		_drop_dyn(k)
	gm.say(["CUBETTI DALL'ALTO", "CUBETTI PIATTI (SPRITE ESATTI)", "PERSONAGGI STILIZZATI", "PERSONAGGI DISEGNATI (MAIUSC+F8: STILE)"][char_mode])


# ------------------------------------------------------------------ personaggi disegnati (scenes/personaggi)
## quale scena disegnata usa chi: l'eroe e i mostri che ce l'hanno (gli altri restano come nella modalita' 0)
## quale scena usa chi: Disegni (scripts/disegni.gd)
const DISEGNO_STILI := ["A PENNARELLO", "C PASTELLO A CERA", "A+C CERA NELLE OMBRE"]
const DISEGNO_SCALA := 1.4      # le scene sono alte circa 1,4: cosi' sono grandi come i personaggi a cubetti
var disegno_scene := {}
var disegno_stile := 0


## il contorno nero dei personaggi disegnati, acceso o spento (parametro globale disegno_contorno)
func cycle_disegno_contorno() -> void:
	var on := float(RenderingServer.global_shader_parameter_get("disegno_contorno")) < 0.5
	_contorno(on)
	gm.say("CONTORNO DEI PERSONAGGI: " + ("ACCESO" if on else "SPENTO"))


## lo stile vale per tutti i personaggi disegnati: e' il parametro globale disegno_stile degli shader
func cycle_disegno_stile() -> void:
	disegno_stile = (disegno_stile + 1) % 3
	RenderingServer.global_shader_parameter_set("disegno_stile", float(disegno_stile))
	gm.say("STILE DISEGNO: " + str(DISEGNO_STILI[disegno_stile]))


## la scena disegnata di chiunque (Disegni): giocatore per classe, nemici e custodi, paesani, animali, personaggi fissi, alleati
func _disegno_name(n: Node, is_player: bool) -> String:
	var nm := ""
	if is_player:
		nm = str(Disegni.CLASSI.get(str(gm.player.cls), "eroe")) if (gm.player.veh as Dictionary).is_empty() else ""
	elif n is Enemy and n == NightDebt.eco:      # l'eco e' Kilgore di una partita fa
		nm = str(Disegni.CLASSI.get(str(gm.player.cls), "eroe"))
	elif n is Enemy:
		nm = str(n.get_meta("figura")) if n.has_meta("figura") else Disegni.scena_nemico(str((n as Enemy).kind))
		if str(gm.area) == CastelMalora.AREA:      # gli invitati e la servitu' di Castel Malora
			var vs := CastelMalora.veste(n as Enemy)
			if vs != "":
				nm = vs
	elif n is Villager:
		nm = str(Disegni.PAESANI.get(str((n as Villager).role), ""))
	elif n is Critter:
		nm = str(Disegni.ANIMALI.get(str((n as Critter).kind), ""))
	elif n is Ally:
		nm = "scheletro" if str((n as Ally).kind) == "" else ""
		if str((n as Ally).figura) != "":
			nm = str((n as Ally).figura)
	elif n is Spirit:
		nm = Disegni.scena_nemico(str((n as Spirit).kind))
		if nm == "":
			nm = "scheletro"
	elif n is Prop:
		var pr := n as Prop
		nm = str(Disegni.FISSI.get("elder" if str(pr.kind) == "elder" else str(pr.npc_id), ""))
	if nm != "" and not disegno_scene.has(nm) and not ResourceLoader.exists("res://scenes/personaggi/%s.tscn" % nm):
		return ""
	return nm


func _make_disegno(nm: String) -> Node3D:
	var holder := Node3D.new()
	holder.add_child(disegno_figura(nm))
	vp.add_child(holder)
	return holder


## un personaggio disegnato girato come i modelli del gioco (guarda il -Z), con l'epoca e la luce del mondo;
## da mettere dove serve (anche nelle figure snodate: SideRigs.Rig)
func disegno_figura(nm: String) -> Node3D:
	if inquieto and ResourceLoader.exists("res://scenes/personaggi/inquieti/%s.tscn" % nm.get_file()):
		nm = "inquieti/" + nm
	if not disegno_scene.has(nm):
		disegno_scene[nm] = load("res://scenes/personaggi/%s.tscn" % nm)
	var fig: Node3D = (disegno_scene[nm] as PackedScene).instantiate()
	fig.rotation.y = PI       # le scene guardano verso +Z, i modelli del gioco verso -Z
	if not (nm.get_file() in Disegni.SENZA_ALTEZZA):
		fig.scale.y = Disegni.ALTEZZA      # piu' bassi del 15%, larghezza e profondita' invariate
	_disegno_epoca(fig)
	_disegno_luce(fig)
	Tratto.figura_del_gioco(self, fig)
	return fig


## i materiali della figura prendono la luce del mondo (fuochi, lanterne, alone, buio lontano) come i personaggi del mondo;
## le scene sono condivise fra le copie: ogni materiale si registra una volta, poi _mp lo tiene aggiornato
func _disegno_luce(fig: Node) -> void:
	_linee_via(fig)
	for mi in fig.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).material_override as ShaderMaterial
		if m == null or disegno_mats.has(m.get_instance_id()):
			continue
		disegno_mats[m.get_instance_id()] = m
		m.set_shader_parameter("mondo", 1.0)
		for k: String in DISEGNO_LUCE:
			m.set_shader_parameter(k, mat_chr.get_shader_parameter(k))
		m.set_shader_parameter("lamp_cap", CHAR_LAMP_CAP)
		m.set_shader_parameter("luce_k", 1.0)


## le zone delle reazioni del Cronotone (reazioni.gd): un disco steso sul terreno, col fuoco che fa anche luce
const REAZIONE_TIPI := ["fuoco", "acqua", "elettricita", "vento", "magnete", "vapore", "scossa"]


func _reazione(z: Reazioni, id: int) -> void:
	if not dyn.has(id):
		var mi := MeshInstance3D.new()
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/reazione.gdshader")
		m.set_shader_parameter("tipo", REAZIONE_TIPI.find(z.tipo))
		m.render_priority = 1
		mi.extra_cull_margin = 60.0      # la quota la mette lo shader
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vp.add_child(mi)
		if z.tipo == "fuoco" or z.tipo == "scossa" or z.tipo == "elettricita":
			var luce := OmniLight3D.new()
			luce.light_color = Reazioni.COLORI[z.tipo]
			mi.add_child(luce)
		dyn[id] = {"node": mi, "model": false, "seen": 0.0, "last": Vector2.ZERO, "ph": 0.0, "flow": 0.0, "kind": "zona", "r": -1.0}
	var d: Dictionary = dyn[id]
	var nodo := d["node"] as MeshInstance3D
	if not is_equal_approx(float(d["r"]), z.radius):      # il vento la allarga: si rifa' la griglia
		d["r"] = z.radius
		nodo.mesh = _disco_mesh(z.position / 16.0, z.radius / 16.0)
	var alfa := clampf(z.t * 5.0, 0.0, 1.0) * clampf((z.life - z.t) * 1.5, 0.0, 1.0)
	var mat_r := nodo.material_override as ShaderMaterial
	mat_r.set_shader_parameter("alfa", alfa)
	mat_r.set_shader_parameter("t", z.t)
	if nodo.get_child_count() > 0:
		var luce := nodo.get_child(0) as OmniLight3D
		var c := z.position / 16.0
		luce.position = Vector3(c.x, _disegno_y(c.x, c.y) + 0.8, c.y)
		luce.omni_range = z.radius / 16.0 * 2.2
		luce.light_energy = alfa * (1.1 + 0.35 * sin(z.t * 23.0))
	d["seen"] = lamp_t


## le zone a terra prendono quota e curvatura dallo shader (reazione, zona_rossa): qui resta solo quel che la mappa delle quote non sa
## (la scalinata del rito)
func _quota_in_piu(x: float, z: float) -> float:
	return elev_at(x, z) - _elev_raw(x, z) if elev_ok and world_on else 0.0


## disco a griglia che segue il terreno; UV da -1 a 1 dal centro
func _disco_mesh(a: Vector2, r: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 14
	for i in N:
		for j in N:
			for k: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var uv := (Vector2(k) / float(N) * 2.0 - Vector2.ONE) * 1.25      # piu' largo della zona: il bordo frastagliato non si taglia dritto
				var p := a + uv * r
				st.set_uv(uv)
				st.add_vertex(Vector3(p.x, _quota_in_piu(p.x, p.y) + 0.07, p.y))
	return st.commit()


## l avviso rosso a terra della Cosa (disco o scia), steso sul terreno
func _zona_rossa(h: Hazard, id: int) -> void:
	if not dyn.has(id):
		var mi := MeshInstance3D.new()
		mi.mesh = _zona_mesh(h)
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/zona_rossa.gdshader")
		m.set_shader_parameter("scia", 1 if h.forma == 2 else 0)
		m.set_shader_parameter("segue", true)
		mi.extra_cull_margin = 60.0
		m.render_priority = 2
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vp.add_child(mi)
		dyn[id] = {"node": mi, "model": false, "seen": 0.0, "last": Vector2.ZERO, "ph": 0.0, "flow": 0.0, "kind": "zona", "struck": false}
	var mat_z := (dyn[id]["node"] as MeshInstance3D).material_override as ShaderMaterial
	mat_z.set_shader_parameter("avanti", clampf(h.t / maxf(h.delay, 0.01), 0.0, 1.0))
	mat_z.set_shader_parameter("colpo", clampf((h.t - h.delay) / (h.life + 0.25), 0.0, 1.0))
	if h.t >= h.delay and not bool(dyn[id]["struck"]):
		dyn[id]["struck"] = true
		gm.shake(clampf(h.radius / 20.0, 1.0, 3.5))
	dyn[id]["seen"] = lamp_t


func _zona_mesh(h: Hazard) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := h.position / 16.0
	var r := h.radius / 16.0
	var punti: Array = []      # griglia di [posizione sul piano, uv]
	var nu := 24
	var nv := 8
	for i in nu + 1:
		var riga: Array = []
		for j in nv + 1:
			var u := float(i) / nu
			var v := float(j) / nv * 2.0 - 1.0
			if h.forma == 2:
				var b := h.punta / 16.0
				var lato := (b - a).normalized().orthogonal()
				riga.append([a.lerp(b, u) + lato * v * r * (1.0 - 0.35 * u), Vector2(u, v)])
			else:
				var q := Vector2(u * 2.0 - 1.0, v)
				riga.append([a + q * r, q])
		punti.append(riga)
	for i in nu:
		for j in nv:
			for k: Array in [punti[i][j], punti[i + 1][j], punti[i + 1][j + 1], punti[i][j], punti[i + 1][j + 1], punti[i][j + 1]]:
				var p: Vector2 = k[0]
				st.set_uv(k[1])
				st.add_vertex(Vector3(p.x, _quota_in_piu(p.x, p.y) + 0.09, p.y))
	return st.commit()


## gli oggetti moderni (nodi "Moderno") solo quando le anomalie temporali sono cominciate; prima quelli "Antico"
func _disegno_epoca(fig: Node) -> void:
	var modern := Chrono.eighties() >= 0.3
	for c in fig.find_children("Moderno*", "Node3D", true, false):
		(c as Node3D).visible = modern
	for c in fig.find_children("Antico*", "Node3D", true, false):
		(c as Node3D).visible = not modern


## i personaggi disegnati non usano lo shader del mondo: la quota e la curvatura dell'orizzonte si aggiungono qui
func _disegno_y(x: float, z: float) -> float:
	var dd := Vector2(x - pos.x, z - pos.y).length()
	return elev_at(x, z) - curve * _curva_k() * tilt_curve() * (0.3 if str(gm.area) == CosaBoss.AREA else 1.0) * dd * dd - smoothstep(fade_a, fade_a + 18.0, dd) * 18.0


## le mosse dei boss (scenes/personaggi/mosse_boss, si cambiano nell'editor; le crea boss_mosse_costruisci.gd):
## una per ogni attacco di Enemy, aggiunte alla figura come libreria "boss"
const MOSSE_BOSS := ["anello", "ventaglio", "scatto", "pioggia", "richiamo", "doppio_ventaglio", "firma"]


func _mosse_boss(ap: AnimationPlayer) -> void:
	var scena: String = ap.owner.scene_file_path if ap.owner != null else ""
	var pth := "res://scenes/personaggi/mosse_boss/%s%s.tres" % ["inq_" if scena.contains("/inquieti/") else "", scena.get_file().get_basename()]
	if scena != "" and ResourceLoader.exists(pth) and not ap.has_animation_library("boss"):
		ap.add_animation_library("boss", load(pth))


## il colpo dell'animazione cade quando l'attacco parte davvero (tel = 0); poi il boss resta nel recupero finche' non si muove
func _drive_boss(e: Enemy, d: Dictionary, ap: AnimationPlayer) -> void:
	if e.furia_t > 0.0 and ap.has_animation("boss/furia"):
		if ap.current_animation != "boss/furia":
			ap.play("boss/furia", 0.1)
			ap.speed_scale = 1.0
		return
	var tel := float(e.tel)
	if tel > float(d.get("tel_prima", 0.0)) + 0.01:      # e' cominciato un attacco
		var an := "boss/" + str(MOSSE_BOSS[clampi(e.pattern, 0, MOSSE_BOSS.size() - 1)])
		var impatto := float(ap.get_animation(an).get_meta("impatto", 0.6))
		if ap.current_animation == an:
			ap.stop(true)
		ap.play(an, 0.12)
		ap.seek(0.0, false)
		ap.speed_scale = impatto / maxf(tel, 0.1)
	d["tel_prima"] = tel
	var ora := ap.current_animation
	var in_mossa := ap.is_playing() and ora.begins_with("boss/") and ora != "boss/fermo" and ora != "boss/cammina"
	if in_mossa and tel <= 0.0:
		ap.speed_scale = 1.0
	if in_mossa and (tel > 0.0 or float(e.lunge) > 0.0 or float(e.recover_t) > 0.0 or float(d["flow"]) < 0.3):
		return
	var want := "boss/cammina" if float(d["flow"]) > 0.4 else "boss/fermo"
	if ora != want:
		ap.play(want, 0.35 if in_mossa else 0.25)
		ap.speed_scale = 1.0
	if want == "boss/cammina":      # il passo va quanto il boss si sposta davvero: i piedi non pattinano
		var v := float(ap.get_animation(want).get_meta("velocita", 0.0))
		var passo := v * absf((ap.get_parent() as Node3D).global_basis.z.length())
		if passo > 0.01:
			var dt := maxf(lamp_t - float(d.get("passo_t", lamp_t)), 0.001)
			var q: Vector2 = e.position / 16.0
			if d.has("passo_q") and dt < 0.2:
				d["passo_v"] = lerpf(float(d.get("passo_v", passo)), minf(q.distance_to(d["passo_q"]) / dt, 8.0), 0.15)
			d["passo_q"] = q
			ap.speed_scale = clampf(float(d.get("passo_v", passo)) / passo, 0.5, 2.4)
		else:
			ap.speed_scale = 1.0
	d["passo_t"] = lamp_t


## chi ha la mossa "morte" non va in pezzi: la figura si stacca dal nemico (che il gioco toglie subito), cade e resta a terra
## finche' si cambia zona. Vive fra le altre figure (dyn) con un numero suo, cosi' la pulizia di sempre toglie anche lei.
var _caduti := 0
func _cade_boss(e: Enemy, d: Dictionary, node3: Node3D) -> bool:
	var ap := d.get("ap") as AnimationPlayer
	if not e.is_boss or ap == null or not is_instance_valid(ap) or not ap.has_animation("boss/morte"):
		return false
	_flash(node3, false)
	ap.speed_scale = 1.0
	ap.play("boss/morte", 0.08)
	var vuoto := Node3D.new()      # al suo posto, finche' il nemico c'e' ancora
	vp.add_child(vuoto)
	d["node"] = vuoto
	_caduti += 1
	dyn["caduto_%d" % _caduti] = {"node": node3, "model": true, "seen": INF, "last": Vector2.ZERO, "ph": 0.0, "flow": 0.0, "kind": "caduto"}
	var qui := node3.position
	# cade in avanti per quasi due celle: mentre barcolla si gira quanto basta per non finire addosso a Kilgore o dentro un muro
	var gira := 0.0
	var meglio := INF
	for a: float in [0.0, 1.1, -1.1, 1.8, -1.8, 2.5, -2.5]:
		var av := Vector2(-sin(node3.rotation.y + a), -cos(node3.rotation.y + a))
		var male := absf(a) * 0.1
		for q: float in [0.8, 1.4, 2.0, 2.6]:
			var li := Vector2(qui.x, qui.z) + av * q
			male += (0.0 if gm.free_at(li * 16.0, 7.0) else 3.0) + (2.0 if li.distance_to(gm.player.position / 16.0) < 1.1 else 0.0)
		if male < meglio:
			meglio = male
			gira = a
	if gira != 0.0:
		var tw := node3.create_tween()
		tw.tween_interval(0.3)
		tw.tween_property(node3, "rotation:y", node3.rotation.y + gira, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for passo: Array in [[1.22, 14, 3.0], [3.02, 40, 6.0]]:      # le ginocchia, poi tutto il peso
		gm.get_tree().create_timer(passo[0], false).timeout.connect(func() -> void:
			if is_instance_valid(node3) and node3.is_inside_tree():
				gm.burst(Vector2(qui.x, qui.z) * 16.0, Color(0.42, 0.38, 0.33), passo[1], 45.0, 0.6)
				gm.snd("slam")
				gm.shake(passo[2]))
	return true


func _drive_disegno(n: Node, d: Dictionary, is_player: bool) -> void:
	var ap: AnimationPlayer = d.get("ap")
	if ap == null or not is_instance_valid(ap):
		ap = (d["node"] as Node3D).find_child("Mosse", true, false) as AnimationPlayer
		d["ap"] = ap
		if ap != null and n is Enemy and (n as Enemy).ai == "boss":
			_mosse_boss(ap)
	if ap == null:
		return
	if n is Enemy and ap.has_animation_library("boss"):
		_drive_boss(n as Enemy, d, ap)
		return
	var atk := false
	var atk_anim := "attacco"
	if is_player:
		atk = gm.player.atk_t > 0.0
		var arma := "" if gm.player.disarmed else Disegni.arma_di(str(gm.player.weapon()["f"]))
		if str(d.get("arma", "-")) != arma:
			d["arma"] = arma
			var fig := d["node"] as Node3D
			if arma == "" or fig.find_child("Arma_" + arma, true, false) != null:
				for c in fig.find_children("Arma_*", "Node3D", true, false):
					(c as Node3D).visible = c.name == "Arma_" + arma
		if ap.has_animation("attacco_" + arma):
			atk_anim = "attacco_" + arma
	elif n is Enemy:
		atk = float((n as Enemy).tel) > 0.0 or float((n as Enemy).lunge) > 0.0
	elif n is CaneAlleato:
		atk = (n as CaneAlleato).morde > 0.0
	if atk and not bool(d.get("atk_on", false)):
		d["atk_on"] = true
		ap.play(atk_anim)
		return
	if not atk:
		d["atk_on"] = false
	if ap.current_animation.begins_with("attacco") and ap.is_playing():
		return
	var want := "cammina" if float(d["flow"]) > 0.5 else "fermo"
	if want == "cammina" and n is CaneAlleato and ap.has_animation("corre"):
		# al galoppo quando deve recuperare terreno o va addosso a un nemico, al trotto accanto a Kilgore
		var gap := (n as Node2D).position.distance_to(gm.player.position)
		if gap > 60.0 or (n as CaneAlleato).cd > -2.0:
			want = "corre"
	elif want == "fermo" and n is CaneAlleato and (n as CaneAlleato).fissa > 0.0 and ap.has_animation("ringhio"):
		want = "ringhio"      # si pianta basso e fissa il buio
	elif n is Critter and want == "cammina" and ap.has_animation("corre") and str((n as Critter).state) == "flee":
		want = "corre"
	if ap.current_animation != want:
		ap.play(want, 0.2 if n is Critter else -1.0)
		if n is Critter and want == "fermo":      # non tutti con la testa giu' nello stesso momento
			ap.seek(randf() * ap.current_animation_length)
	if n is Critter:      # le zampe vanno quanto l'animale si sposta davvero: gli zoccoli non pattinano
		var va := float(ap.get_animation(want).get_meta("velocita", 0.0)) * (ap.get_parent() as Node3D).global_basis.z.length()
		ap.speed_scale = clampf((n as Critter).vel.length() / 16.0 / va, 0.4, 2.2) if va > 0.01 else 1.0


## anime e monete a terra: prismi luminosi che ruotano e ondeggiano (colore dal tipo, emissivi: non dipendono dalle luci)
var pick_mesh: Dictionary = {}


func _pickup_mesh(kind: String) -> ArrayMesh:
	if pick_mesh.has(kind):
		return pick_mesh[kind]
	var col := Color(0.9, 0.9, 0.9)
	if kind == "soul":
		col = Color(0.35, 1.0, 0.7)
	elif kind == "coin":
		col = Color(1.0, 0.82, 0.3)
	else:
		var tx = Game.tex(kind)
		if tx != null:
			var img: Image = (tx as Texture2D).get_image()
			if img != null:
				if img.is_compressed():
					img.decompress()
				var acc := Color(0, 0, 0, 0)
				var cnt := 0
				for yy in range(0, img.get_height(), 2):
					for xx in range(0, img.get_width(), 2):
						var px := img.get_pixel(xx, yy)
						if px.a > 0.5:
							acc += px
							cnt += 1
				if cnt > 0:
					col = Color(acc.r / cnt, acc.g / cnt, acc.b / cnt)
	var b := W3DBuilder.new()
	var top := Vector3(0, 0.5, 0)
	var bot := Vector3(0, -0.34, 0)
	for i in 4:
		var a0 := TAU * i / 4.0 + 0.4
		var a1 := a0 + TAU / 4.0
		var p0 := Vector3(cos(a0) * 0.26, 0.0, sin(a0) * 0.26)
		var p1 := Vector3(cos(a1) * 0.26, 0.0, sin(a1) * 0.26)
		var kt := 1.25 if i % 2 == 0 else 0.95
		b.tri(top, p0, p1, Color(minf(col.r * kt, 1.0), minf(col.g * kt, 1.0), minf(col.b * kt, 1.0), 0.05))
		b.tri(bot, p1, p0, Color(col.r * 0.65, col.g * 0.65, col.b * 0.65, 0.05))
	var m := b.mesh()
	pick_mesh[kind] = m
	return m


func _sync_pickup(n: Pickup, id: int) -> void:
	if not dyn.has(id):
		var pm := MeshInstance3D.new()
		pm.mesh = _pickup_mesh(n.kind)
		pm.material_override = mat_chr
		pm.scale = Vector3.ONE * 1.5
		pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vp.add_child(pm)
		dyn[id] = {"node": pm, "model": false, "seen": 0.0, "last": Vector2.ZERO, "ph": 0.0, "flow": 0.0, "kind": "fxm", "src": weakref(n), "lp": n.position, "imp": false}
	var pn: Node3D = dyn[id]["node"]
	pn.position = Vector3(n.position.x / 16.0, 0.65 + sin(lamp_t * 5.0 + float(id % 7)) * 0.12, n.position.y / 16.0)
	pn.rotation.y = lamp_t * 2.5 + float(id % 7)
	dyn[id]["seen"] = lamp_t
	dyn[id]["lp"] = n.position


# ------------------------------------------------------------------ effetti di magie e armi in 3D
var fx_cache: Dictionary = {}


func _emis(c: Color, k := 1.0) -> Color:
	return Color(minf(c.r * k, 1.0), minf(c.g * k, 1.0), minf(c.b * k, 1.0), 0.05)


## anello piatto (onde d'urto degli incantesimi): raggio 1, si scala col raggio dell'effetto
func _ring_mesh(col: Color) -> ArrayMesh:
	var key := "ring|" + col.to_html(false)
	if fx_cache.has(key):
		return fx_cache[key]
	var b := W3DBuilder.new()
	var n := 40
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var o0 := Vector3(cos(a0), 0, sin(a0))
		var o1 := Vector3(cos(a1), 0, sin(a1))
		b.quad(o0, o1, o1 * 0.93, o0 * 0.93, _emis(col, 1.2))
		b.quad(o0 * 0.93, o1 * 0.93, o1 * 0.8, o0 * 0.8, _emis(col, 0.5))
	var m := b.mesh()
	fx_cache[key] = m
	return m


## nastro piatto lungo i punti di una linea 2D (fulmini, anelli): nucleo chiaro e alone piu' largo
func _ribbon_mesh(ln: Line2D) -> ArrayMesh:
	var b := W3DBuilder.new()
	var pts := ln.points
	var col := ln.default_color
	for pass_i in 2:
		var hw := 0.2 if pass_i == 0 else 0.07
		var c := _emis(col, 0.6) if pass_i == 0 else _emis(Color(1, 1, 1).lerp(col, 0.25), 1.0)
		var y := 0.0 if pass_i == 0 else 0.03
		for i in pts.size() - 1:
			var a := pts[i] / 16.0
			var d := pts[i + 1] / 16.0
			var dir := d - a
			if dir.length() < 0.001:
				continue
			var nrm := Vector2(-dir.y, dir.x).normalized() * hw
			b.quad(Vector3(a.x - nrm.x, y, a.y - nrm.y), Vector3(a.x + nrm.x, y, a.y + nrm.y), Vector3(d.x + nrm.x, y, d.y + nrm.y), Vector3(d.x - nrm.x, y, d.y - nrm.y), c)
	return b.mesh()


## proiettili fatti di luce (magie, bastoni, incantesimi nemici): niente coda a triangolo, ma nucleo + alone + scia luminosa
func _light_proj_col(n: Node) -> Variant:
	if n is PArrow:
		var pa := n as PArrow
		var fam := str(pa.weapon.get("f", ""))
		if not (pa.magic or fam == "staff"):
			return null
		for a in pa.weapon.get("a", []):
			match str(a):
				"fuoco": return Color(1.0, 0.5, 0.15)
				"gelo": return Color(0.6, 0.9, 1.0)
				"tuono": return Color(0.75, 0.88, 1.0)
				"veleno": return Color(0.45, 0.95, 0.3)
				"sangue": return Color(0.95, 0.12, 0.2)
		return pa.col
	if n is Projectile:
		var st := (n as Projectile).style
		if st in ["fire", "dark", "ice", "poison", "soul", "blood"]:
			return Projectile.LIGHT[st]
	return null


func _core_mesh() -> ArrayMesh:
	if fx_cache.has("core"):
		return fx_cache["core"]
	var b := W3DBuilder.new()
	b.blob(Vector3.ZERO, Vector3(0.13, 0.13, 0.13), _emis(Color(1, 1, 1), 1.0), 6, 3, 0.0, 0.0)
	var m := b.mesh()
	fx_cache["core"] = m
	return m


## ogni arma e ogni nemico ha il suo proiettile: asse lungo Z, la punta guarda verso -Z
func _proj_mesh(n: Node) -> ArrayMesh:
	var key := ""
	var col := Color(1.0, 0.8, 0.4)
	var fam := ""
	var aff := ""
	var magic := false
	if n is PArrow:
		var pa := n as PArrow
		col = pa.col
		magic = pa.magic
		fam = str(pa.weapon.get("f", ""))
		for a in pa.weapon.get("a", []):
			if str(a) in ["fuoco", "gelo", "tuono", "veleno", "sangue"]:
				aff = str(a)
				break
		key = "p|%s|%s|%s|%s" % [fam, aff, str(magic), col.to_html(false)]
	elif n is Projectile:
		var pj := n as Projectile
		col = Projectile.LIGHT[pj.style]
		fam = "e_" + pj.style
		key = "e|" + pj.style
	if fx_cache.has(key):
		return fx_cache[key]
	var b := W3DBuilder.new()
	var steel := Color(0.78, 0.8, 0.86)
	match fam:
		"bow":      # freccia: asta di legno, punta d'acciaio, impennaggio
			b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.35)), Vector3(0.05, 0.05, 0.95), Color(0.42, 0.3, 0.18), 0.05, 8)
			b.shard(Vector3(0, 0, -0.1), Vector3(0, 0, -0.42), 0.14, 0.0, steel, 0.5, 0.0, 0.0)
			b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.78)), Vector3(0.22, 0.02, 0.18), Color(0.9, 0.85, 0.75), 0.05, 8)
			b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.78)), Vector3(0.02, 0.22, 0.18), Color(0.9, 0.85, 0.75), 0.05, 8)
		"pistol", "smg", "e_bullet":     # proiettile con scia incandescente
			b.shard(Vector3(0, 0, 0.55), Vector3(0, 0, -0.3), 0.07, 0.0, _emis(Color(1.0, 0.85, 0.4), 1.0), 0.5, 0.0, 0.0)
			b.shard(Vector3(0, 0, 0.1), Vector3(0, 0, -0.25), 0.04, 0.0, _emis(Color(1, 1, 0.9), 1.0), 0.5, 0.0, 0.0)
		"shotgun":      # pallini
			b.blob(Vector3.ZERO, Vector3(0.09, 0.09, 0.09), _emis(Color(1.0, 0.7, 0.3), 1.0), 5, 3, 0.0, 0.0)
		"laserpistol":    # raggio sottile
			b.shard(Vector3(0, 0, 1.0), Vector3(0, 0, -0.7), 0.1, 0.1, _emis(col, 0.9), 0.5, 0.0, 0.0)
			b.shard(Vector3(0, 0, 0.9), Vector3(0, 0, -0.6), 0.04, 0.04, _emis(Color(1, 1, 1), 1.0), 0.5, 0.0, 0.0)
		"rocket":      # razzo con fiamma di scarico
			b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0)), Vector3(0.2, 0.2, 0.7), Color(0.5, 0.52, 0.56), 0.05, 8)
			b.shard(Vector3(0, 0, -0.3), Vector3(0, 0, -0.65), 0.2, 0.0, Color(0.85, 0.2, 0.15), 0.5, 0.0, 0.0)
			b.shard(Vector3(0, 0, 0.35), Vector3(0, 0, 1.5), 0.26, 0.0, _emis(Color(1.0, 0.6, 0.2), 1.0), 0.5, 0.0, 0.0)
			b.shard(Vector3(0, 0, 0.35), Vector3(0, 0, 1.0), 0.13, 0.0, _emis(Color(1.0, 0.95, 0.6), 1.0), 0.5, 0.0, 0.0)
		"plasma":      # globo di plasma
			b.blob(Vector3.ZERO, Vector3(0.36, 0.36, 0.36), _emis(col, 0.8), 7, 4, 0.0, 0.04)
			b.blob(Vector3.ZERO, Vector3(0.2, 0.2, 0.2), _emis(Color(1, 1, 1).lerp(col, 0.3), 1.0), 6, 3, 0.0, 0.0)
		"staff":
			match aff:
				"fuoco":      # lingua di fuoco
					b.shard(Vector3(0, 0, 0.9), Vector3(0, 0, -0.45), 0.4, 0.05, _emis(Color(1.0, 0.45, 0.12), 1.0), 0.45, 0.0, 0.05)
					b.shard(Vector3(0, 0, 0.7), Vector3(0, 0, -0.3), 0.24, 0.02, _emis(Color(1.0, 0.8, 0.3), 1.0), 0.45, 0.0, 0.05)
					b.blob(Vector3(0, 0, -0.05), Vector3(0.14, 0.14, 0.2), _emis(Color(1.0, 0.95, 0.7), 1.0), 5, 3, 0.0, 0.0)
				"gelo":      # cristallo di ghiaccio
					b.shard(Vector3(0, 0, 0.5), Vector3(0, 0, -0.55), 0.26, 0.0, _emis(Color(0.7, 0.95, 1.0), 1.0), 0.6, 0.0, 0.0)
					b.shard(Vector3(0.12, 0, 0.3), Vector3(0.2, 0, -0.1), 0.1, 0.0, _emis(Color(0.5, 0.85, 1.0), 1.0), 0.6, 0.0, 0.0)
					b.shard(Vector3(-0.12, 0, 0.3), Vector3(-0.2, 0, -0.1), 0.1, 0.0, _emis(Color(0.5, 0.85, 1.0), 1.0), 0.6, 0.0, 0.0)
				"tuono":      # sfera elettrica con scintille
					b.blob(Vector3.ZERO, Vector3(0.22, 0.22, 0.22), _emis(Color(0.85, 0.92, 1.0), 1.0), 6, 3, 0.0, 0.0)
					for q in 5:
						var qa := TAU * q / 5.0
						b.shard(Vector3(0, 0, 0), Vector3(cos(qa) * 0.45, 0, sin(qa) * 0.45), 0.06, 0.0, _emis(Color(0.7, 0.85, 1.0), 1.0), 0.5, 0.0, 0.0)
				"veleno":      # goccia verde e velenosa
					b.blob(Vector3.ZERO, Vector3(0.24, 0.24, 0.3), _emis(Color(0.45, 0.95, 0.3), 0.9), 6, 4, 0.0, 0.05)
					b.shard(Vector3(0, 0, 0.2), Vector3(0, 0, 0.8), 0.18, 0.0, _emis(Color(0.35, 0.7, 0.2), 0.8), 0.5, 0.0, 0.0)
				"sangue":      # sfera rossa
					b.blob(Vector3.ZERO, Vector3(0.26, 0.26, 0.26), _emis(Color(0.85, 0.1, 0.15), 1.0), 6, 4, 0.0, 0.04)
					b.shard(Vector3(0, 0, 0.2), Vector3(0, 0, 0.8), 0.16, 0.0, _emis(Color(0.55, 0.05, 0.1), 1.0), 0.5, 0.0, 0.0)
				_:      # sfera d'ombra viola con coda
					b.blob(Vector3.ZERO, Vector3(0.26, 0.26, 0.26), _emis(col, 1.0), 6, 4, 0.0, 0.04)
					b.shard(Vector3(0, 0, 0.15), Vector3(0, 0, 0.95), 0.2, 0.0, _emis(col, 0.55), 0.5, 0.0, 0.0)
		"e_arrow":
			b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.3)), Vector3(0.05, 0.05, 0.8), Color(0.45, 0.32, 0.2), 0.05, 8)
			b.shard(Vector3(0, 0, -0.1), Vector3(0, 0, -0.38), 0.13, 0.0, steel, 0.5, 0.0, 0.0)
		"e_knife":
			b.shard(Vector3(0, 0, 0.3), Vector3(0, 0, -0.4), 0.16, 0.0, steel, 0.4, 0.0, 0.0)
			b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.4)), Vector3(0.07, 0.07, 0.25), Color(0.4, 0.28, 0.16), 0.05, 8)
		"e_fire":
			b.shard(Vector3(0, 0, 0.7), Vector3(0, 0, -0.3), 0.3, 0.0, _emis(Color(1.0, 0.4, 0.12), 1.0), 0.45, 0.0, 0.05)
			b.blob(Vector3.ZERO, Vector3(0.14, 0.14, 0.14), _emis(Color(1.0, 0.85, 0.4), 1.0), 5, 3, 0.0, 0.0)
		"e_ice":
			b.shard(Vector3(0, 0, 0.4), Vector3(0, 0, -0.5), 0.2, 0.0, _emis(Color(0.7, 0.95, 1.0), 1.0), 0.6, 0.0, 0.0)
		_:      # magia generica: sfera luminosa con coda nel colore dell'effetto
			b.blob(Vector3.ZERO, Vector3(0.22, 0.22, 0.22), _emis(col, 1.0), 6, 3, 0.0, 0.03)
			b.shard(Vector3(0, 0, 0.1), Vector3(0, 0, 0.8), 0.16, 0.0, _emis(col, 0.55), 0.5, 0.0, 0.0)
	var m := b.mesh()
	fx_cache[key] = m
	return m


# ------------------------------------------------------------------ cinematica dell'ufo (w3d_cine.gd)
var cine: W3DCine
var job_boost := false
var cine_t0 := 0.0
var cam_extra := 0.0            # vista piu' alta (assalto al fienile)
var cam_promo := 0.0            # vista piu' vicina, solo nelle riprese del trailer (promo_regia.gd)
## scontro con un colosso nel mondo (cosa_boss.gd): punto in px da tenere in quadro con l'eroe, INF = nessuno.
## Intanto la camera si inclina almeno a 60 gradi e si alza di colosso_alto
var colosso_fuoco := Vector2.INF
var colosso_alto := 0.0
var colosso_tilt := 2           # quanto si inclina la camera col colosso (TILTS): l'esattore delle Forge la vuole meno bassa
var _colosso_k := 0.0
var _luna_conca := false        # la luna e' girata per la conca della Cosa: uscendo torna com'era
var _cielo_prima = null          # lo sfondo di prima, finche' si e' nella conca


## il cielo della conca: notte blu cupa, foschia verdastra sull'orizzonte (la frattura), la luna; gli alberi morti
## attorno (CosaBoss.disegna_arena) ci si stagliano contro. Uscendo torna lo sfondo di prima.
func _cielo_conca(si: bool) -> void:
	if si:
		if _cielo_prima != null:
			return
		_cielo_prima = [env.background_mode, env.sky, env.reflected_light_source, env.fog_sky_affect]
		env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED      # il cielo non deve riflettersi: sembrava metallo
		env.fog_sky_affect = 0.15      # la nebbia copriva il cielo e lo rendeva nero
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/cielo_conca.gdshader")
		var s := Sky.new()
		s.sky_material = m
		s.process_mode = Sky.PROCESS_MODE_REALTIME      # si muove (nuvole, vene, battito)
		env.sky = s
		env.background_mode = Environment.BG_SKY
		_cielo_mat = m
		var f := DirectionalLight3D.new()      # riempimento freddo dal lato di Kilgore: senza, la Cosa era una macchia
		f.name = "RiempimentoConca"
		f.shadow_enabled = false
		f.rotation_degrees = Vector3(-38, 0, 0)
		vp.add_child(f)
		_riempimento = f
	elif _cielo_prima != null:
		if is_instance_valid(_riempimento):
			_riempimento.queue_free()
		_riempimento = null
		_cielo_mat = null
		env.background_mode = _cielo_prima[0]
		env.sky = _cielo_prima[1]
		env.reflected_light_source = _cielo_prima[2]
		env.fog_sky_affect = _cielo_prima[3]
		_cielo_prima = null
var _cielo_mat: ShaderMaterial
var _riempimento: DirectionalLight3D
var _lampo := 0.0


## la luce della conca segue il cielo scelto (CosaBoss.CIELO / LUCI_CIELO): da dove viene, di che colore, quanto forte;
## con la tempesta (la luna, tipo 2) ogni tanto un lampo schiarisce tutto
func _luci_conca(dt: float) -> void:
	var tipo: int = clampi(CosaBoss.cielo, 0, CosaBoss.LUCI_CIELO.size() - 1)
	var l: Array = CosaBoss.LUCI_CIELO[tipo]
	if tipo >= 2:
		if _lampo <= 0.01 and randf() < dt * 0.15:
			_lampo = 1.0
		_lampo = move_toward(_lampo, 0.0, dt * (5.0 if _lampo > 0.5 else 1.6))
	else:
		_lampo = 0.0
	sun.rotation_degrees = Vector3(float(l[0]), float(l[1]), 0)
	sun.light_color = l[2] as Color
	sun.light_energy = float(l[3]) * (1.0 + _lampo * 2.5)
	if CosaBoss.morente > 0.0:      # muore la Cosa: la luce torna di luna fredda
		sun.light_color = (l[2] as Color).lerp(Color(0.5, 0.62, 1.0), CosaBoss.morente)
		sun.light_energy *= 1.0 - 0.4 * CosaBoss.morente
	if is_instance_valid(_riempimento):
		_riempimento.light_color = l[4] as Color
		_riempimento.light_energy = float(l[5]) * (1.0 + _lampo)
	if _cielo_mat != null:
		_cielo_mat.set_shader_parameter("tipo", tipo)
		_cielo_mat.set_shader_parameter("lampo", _lampo)
		_cielo_mat.set_shader_parameter("morente", CosaBoss.morente)
		_cielo_mat.set_shader_parameter("alto", l[6] as Color)
		_cielo_mat.set_shader_parameter("orizzonte", l[7] as Color)


var cine_giro := 0.0            # di quanto e' girata la camera dello scontro con la Cosa (radianti): i comandi la seguono
var _cine_fase := -1
var _cine_spalla := 0.0        # seconda fase della Cosa: da che spalla guarda la camera (-1 sinistra, 1 destra)
var _cine_lato := 0.0
var _cine_mira := Vector3.ZERO
var _cine_occhio := Vector3.ZERO
var cine_test := 0


## la frattura nella tana della Cosa: respira piano e ogni 5-8 secondi lampeggia due o tre volte (vedo/non vedo)
func _luce_frattura() -> void:
	var l := static_root.get_node_or_null("LuceFrattura") as OmniLight3D if static_root != null else null
	if l == null:
		return
	var ciclo := fmod(lamp_t, 6.5)
	var e := 0.35 + 0.3 * (0.5 + 0.5 * sin(lamp_t * 1.3))
	for lampo in [0.0, 0.22, 0.5]:
		var dd: float = ciclo - float(lampo)
		if dd >= 0.0 and dd < 0.12:
			e = maxf(e, 6.0 * (1.0 - dd / 0.12))
	l.light_energy = e


## la camera dello scontro con la Cosa: una delle tre inquadrature (CosaBoss.INQUADRATURE), sghemba e bassa, che guarda
## fra Kilgore e la Cosa. Al cambio di fase stacco netto; dentro la fase segue morbida.
func _cam_cosa(dt: float) -> void:
	var f := CosaBoss.fase_camera()
	var c: Array = CosaBoss.INQUADRATURE[f]
	var pl := Vector3(pos.x, elev_y, pos.y)
	var co := pl + Vector3(0, 0, -8)
	var cs := CosaBoss.istanza
	if cs != null and is_instance_valid(cs):
		var d: Vector2 = (cs.position - gm.player.position) / 16.0
		co = pl + Vector3(d.x, 0, d.y)
	var asse := Vector2(pl.x - co.x, pl.z - co.z)      # dalla Cosa verso Kilgore
	var sep := asse.length()
	if sep < 0.1:
		asse = Vector2(0, 1)
	if f < 2 and cs != null and is_instance_valid(cs):
		# prima e seconda fase: camera fissa davanti al nido, guarda sempre a nord; di lato segue Kilgore solo un poco
		var nido := Vector3(cs.nido.x / 16.0, pl.y, cs.nido.y / 16.0)
		asse = Vector2(0, 1)
		pl = Vector3(nido.x + (pl.x - nido.x) * CosaBoss.CAM_LATO, pl.y, pl.z)
		co = Vector3(pl.x, co.y, nido.z + (co.z - nido.z))
		sep = absf(pl.z - co.z)
	var g := atan2(asse.x, asse.y) + deg_to_rad(float(c[0]))
	var el := deg_to_rad(float(c[1]))
	var dist := float(c[2]) + (sep * 0.3 if float(c[5]) > 0.0 else 0.0)
	var occhio := pl.lerp(co, float(c[5])) + Vector3(sin(g) * cos(el), sin(el), cos(g) * cos(el)) * dist + Vector3(0, 0.9, 0)
	occhio.y = maxf(occhio.y, elev_y + 0.6)
	var mira := pl.lerp(co, float(c[6])) + Vector3(0, float(c[7]), 0)
	var stacco := f != _cine_fase
	_cine_fase = f
	var rollio := float(c[4])
	var fov := float(c[3])
	var svelta := 3.0
	if f < 2 and cs != null and is_instance_valid(cs):      # addosso a Kilgore, da dietro una spalla (CosaBoss.SPALLA)
		var sp: Array = CosaBoss.SPALLA[f]
		var vero := Vector3(pos.x, elev_y, pos.y)
		var lato := float(sp[0])
		if f == 1:      # sempre la spalla che lascia vedere la testa: cambia lato quando Kilgore passa dall altra parte
			var dx := vero.x - cs.nido.x / 16.0
			if stacco or _cine_spalla == 0.0:
				_cine_spalla = -1.0 if dx > -1.5 else 1.0
			elif dx < -2.5:
				_cine_spalla = 1.0
			elif dx > 1.0:
				_cine_spalla = -1.0
			_cine_lato = _cine_spalla if stacco else lerpf(_cine_lato, _cine_spalla, 1.0 - exp(-dt * 2.2))
			lato = absf(lato) * _cine_lato
		occhio = vero + Vector3(lato, float(sp[1]), float(sp[2]))
		occhio.y = maxf(occhio.y, elev_at(occhio.x, occhio.z) + 0.45)
		mira = Vector3(lerpf(vero.x + lato, cs.nido.x / 16.0, float(sp[5])), elev_y + float(sp[6]), vero.z - float(sp[7]))
		fov = float(sp[3])
		rollio = float(sp[4]) * (-_cine_lato if f == 1 else 1.0) + sin(lamp_t * 0.4) * 0.8      # respira, non sta mai del tutto ferma
		svelta = 6.0
	var k := 1.0 if stacco else 1.0 - exp(-dt * svelta)
	_cine_mira = _cine_mira.lerp(mira, k)
	_cine_occhio = _cine_occhio.lerp(occhio, k)
	cine_giro = atan2(_cine_occhio.x - _cine_mira.x, _cine_occhio.z - _cine_mira.z)
	var scossa := Vector3(randf_range(-shake, shake), randf_range(-shake, shake), 0.0) * 0.25
	cam.position = _cine_occhio + scossa
	cam.look_at(_cine_mira)
	cam.rotate_object_local(Vector3(0, 0, 1), deg_to_rad(rollio))
	cam.fov = fov
	cam.near = 0.15 if f < 2 else 2.0


var sing_stage := 0


func _sing_test() -> void:
	if cine_test != 2 or not world_on or lamp_t < 5.0:
		if sing_stage == 0:
			return
	var f: Dictionary = Story.flags(gm)
	match sing_stage:
		0:
			sing_stage = 1
			f[W3DCine.FLAG] = true
			gm.player.position = gm.cell_pos(gm.free_near(Vector2i(gm.SEEDS[0]) + Vector2i(8, 0)))
			f["dev_x"] = gm.player.position.x / 16.0
			f["dev_y"] = gm.player.position.y / 16.0
			gm.add_npc("fuggiasco", Vector2i(gm.player.position / 16.0) + Vector2i(3, 1))
			cine_t0 = lamp_t + 3.0
			print("SING: flag ufo ok, eroe al villaggio, hp max prima=", gm.player.max_hp)
		1:
			if lamp_t > cine_t0:
				sing_stage = 2
				Story.update(gm, 0.1)
				print("SING dopo il recupero: sing=", Story.sing(gm), " chrono=", Story.is_done(gm, Story.CHRONO), " glitch=", snappedf(Story.glitch_level(gm), 0.01))
				cine_t0 = lamp_t + 3.0
		2:
			if lamp_t > cine_t0:
				sing_stage = 3
				Story.update(gm, 0.1)
				get_viewport().get_texture().get_image().save_png("user://sing_title.png")
				gm.summon()
				print("SING dopo il tasto: sing=", Story.sing(gm))
				Story.update(gm, 0.1)
				print("SING potenziato: boost=", gm.player.boost, " hp max=", gm.player.max_hp, " danno=", snappedf(gm.player.dmg(), 0.1), " vel=", snappedf(gm.player.speed, 0.1))
				cine_t0 = lamp_t + 12.0
		3:
			if lamp_t > cine_t0:
				sing_stage = 4
				print("SING oggetti nel villaggio: ", fut.props.get(W3DFuture.SK, []).size(), " glitch=", snappedf(Story.glitch_level(gm), 0.01))
				get_viewport().get_texture().get_image().save_png("user://sing_power.png")
				Story.complete_invasion(gm)
				Story.update(gm, 0.1)
				cine_t0 = lamp_t + 2.0
		4:
			if lamp_t > cine_t0:
				get_viewport().get_texture().get_image().save_png("user://sing_end.png")
				print("SING dopo la liberazione: sing=", Story.sing(gm), " boost=", gm.player.boost, " hp max=", gm.player.max_hp, " oggetti=", fut.props.get(W3DFuture.SK, []).size(), " glitch=", snappedf(Story.glitch_level(gm), 0.01))
				get_tree().quit()


var wreck_cine: W3DCine
var edit_id := "ufo"


## true mentre e' in corso una cutscene della Radura (entrata o uscita dell'ufo)
func ufo_show_active() -> bool:
	return cine != null and cine.active and cine.stage != null


## avvia "ufo_entrata" / "ufo_uscita" durante lo scontro; on_done viene chiamata alla fine (anche se saltata)
func ufo_show_start(show_id: String, on_done: Callable = Callable()) -> bool:
	if cine != null and cine.active:
		return false
	var c := W3DCine.new()
	c.on_done = on_done
	if not c.start(self, show_id):
		return false
	cine = c
	return true


func _edit_next(shift: bool) -> String:
	var ids: Array = W3DCine.load_all().keys()
	if ids.is_empty():
		return "ufo"
	if shift or not ids.has(edit_id):
		edit_id = ids[(ids.find(edit_id) + 1) % ids.size()]
	return edit_id


func open_cine_editor(next := false, which := "") -> bool:
	if cine != null and cine.active:
		if cine.edit:
			cine.finish(false)
			return true
		return false
	if not world_on or str(gm.state) != "play":
		return false
	if which != "":
		edit_id = which
	return start_cine(which if which != "" else _edit_next(next), true)


func cine_prewarm() -> void:
	var c := W3DCine.new()
	c.prewarm(self)


## avvia una cutscene (id in CineRegia.PATHS); i resti dell'ufo vivono nella loro istanza (wreck_cine)
func start_cine(cid := "ufo", editing := false) -> bool:
	if cine != null and cine.active:
		return false
	var c := W3DCine.new()
	if not c.start(self, cid, editing):
		return false
	cine = c
	if cid == "ufo":
		wreck_cine = c
	return true


func _cine_tick(dt: float) -> void:
	for c: W3DCine in [cine, wreck_cine]:
		if c != null:
			c.sync_ufo_mat()
	if (cine == null or not cine.active) and str(gm.state) == "cine":
		gm.state = "play"      # rete di sicurezza: mai restare bloccati nello stato della sequenza
	if (cine == null or not cine.active) and world_on and Story.is_done(gm, W3DCine.FLAG) and (wreck_cine == null or not wreck_cine.wreck_alive()):
		if wreck_cine == null:
			wreck_cine = W3DCine.new()
		wreck_cine.restore_wreck(self)      # i resti ricompaiono se il mondo viene ricostruito (morte, cambio zona, nuova partita)
	var trame_test := OS.get_cmdline_user_args().has("--trameshot") or OS.get_cmdline_user_args().has("--disegnoshot") or OS.get_cmdline_user_args().has("--torrescatti")
	if cine == null and not (OS.get_cmdline_user_args().has("--cinetest") or OS.get_cmdline_user_args().has("--cinereal") or OS.get_cmdline_user_args().has("--cineedit") or OS.get_cmdline_user_args().has("--singtest") or OS.get_cmdline_user_args().has("--barnshot") or trame_test):
		return
	var real := OS.get_cmdline_user_args().has("--cinereal")
	var test := OS.get_cmdline_user_args().has("--cinetest") or OS.get_cmdline_user_args().has("--singtest") or OS.get_cmdline_user_args().has("--barnshot") or real or OS.get_cmdline_user_args().has("--cineedit") or trame_test
	if test and (cine == null or not cine.active) and cine_test == 0 and lamp_t > 2.0:
		# prova: porta l'eroe lontano dal villaggio, nel mondo, e lancia la sequenza
		cine_test = 1
		DirAccess.make_dir_recursive_absolute("user://cine")
		if gm.area != "world":
			gm.persist["bosses"]["boss_jailer"] = true
			gm._do_change("world")
		var v: Vector2i = gm.SEEDS[0]
		gm.player.position = gm.cell_pos(gm.free_near(v + Vector2i(-100, 30)))
		gm.state = "play"
		cine = W3DCine.new()
		cine_test = 2
		return
	if real and cine_test == 2 and world_on and lamp_t > 5.0:
		# prova del trigger REALE: 70 s di cammino simulato verso il villaggio, attraverso Story.update
		cine_test = 3
		Story.flags(gm)[Story.ESCAPE_INTRO] = true
		var vp2: Vector2 = gm.cell_pos(gm.SEEDS[0])
		var steps := 0
		while steps < 1200 and not (cine != null and cine.active):
			gm.player.position += (vp2 - gm.player.position).normalized() * 4.0
			Story.update(gm, 0.1)
			steps += 1
		print("CINE reale: partita dopo ", steps * 0.1, " s di cammino simulato; attiva=", cine != null and cine.active, " distanza dal villaggio=", int(gm.player.position.distance_to(vp2) / 16.0))
	if OS.get_cmdline_user_args().has("--singtest"):
		_sing_test()
		return
	if trame_test and cine_test >= 2 and world_on and lamp_t > 5.0:
		if OS.get_cmdline_user_args().has("--torrescatti"):
			_torre_scatti()
			return
		if OS.get_cmdline_user_args().has("--disegnoshot"):
			_disegno_shot()
		else:
			_trame_shot()
		return
	if OS.get_cmdline_user_args().has("--barnshot") and cine_test >= 2 and world_on and lamp_t > 5.0:
		if cine_test == 2:
			cine_test = 8
			print("BARN granaio a ", gm.barn_pos, " villaggio ", gm.SEEDS[0], " distanza ", snappedf(gm.barn_pos.distance_to(Vector2(gm.SEEDS[0])), 0.1))
			gm.player.max_hp = 99999.0
			gm.player.hp = 99999.0
			gm.player.position = (gm.barn_pos + Vector2(0.0, 9.0)) * 16.0
			cine_t0 = lamp_t + 7.0
		elif cine_test == 8 and lamp_t > cine_t0:
			get_viewport().get_texture().get_image().save_png("user://barn.png")
			get_tree().quit()
		return
	if test and cine_test == 2 and world_on and lamp_t > 5.0:
		cine_test = 6
		cine_prewarm()          # come nel gioco: il precarico parte ~30 s prima dell'ufo
		cine_t0 = lamp_t + 30.0
	if OS.get_cmdline_user_args().has("--cineedit") and cine_test == 6 and lamp_t > cine_t0 - 25.0:
		cine_test = 7
		cine.start(self, "ufo", true)
		cine.seek(8.5)
		cine_t0 = lamp_t + 5.0
	if cine_test == 7 and lamp_t > cine_t0:
		get_viewport().get_texture().get_image().save_png("user://cine_edit.png")
		get_tree().quit()
	if test and cine_test == 6 and lamp_t > cine_t0:
		cine_test = 3
		var tid := "ufo"
		for ua in OS.get_cmdline_user_args():
			if str(ua).begins_with("--cineid="):
				tid = str(ua).substr(9)
		start_cine(tid)
		print("CINE partenza: fotogramma ", Engine.get_process_frames())
	if cine != null and cine.active:
		var movie := OS.get_cmdline_user_args().has("--noframes")
		var shots := OS.get_cmdline_user_args().has("--shots")      # prova col tempo vero: un fotogramma ogni 8, a risoluzione piena
		var step := 1.0 / 15.0 if test and not movie and not shots else dt
		cine.update(step)
		if shots and cine.active and Engine.get_process_frames() % 8 == 0:
			get_viewport().get_texture().get_image().save_png("user://cine/r_%05d.png" % cine.frame_n)
			cine.frame_n += 1
		if test and not real and not movie and not shots and cine.active:
			var img := get_viewport().get_texture().get_image()
			img.resize(640, 360)
			img.save_png("user://cine/f_%05d.png" % cine.frame_n)
			cine.frame_n += 1
	elif test and cine_test == 3:
		print("CINE fine: fotogramma ", Engine.get_process_frames())
		print("CINE finita: frames=", cine.frame_n, " stato=", gm.state, " eroe=", gm.player.position / 16.0)
		if real:
			# senza apparecchio niente Cronotone; poi l'eroe lo raccoglie
			gm.summon()
			print("CINE senza apparecchio: ", gm.msg, " | obiettivo: ", gm.objective(), " | frecce: ", gm.obj_targets().map(func(q): return q["n"]))
			var dv: Variant = Story.device_cell(gm)
			gm.player.position = (dv as Vector2) * 16.0 + Vector2(40, 0)
			Story.update(gm, 0.1)
			print("CINE lontano (2.5 celle): chrono=", Story.is_done(gm, Story.CHRONO))
			gm.player.position = (dv as Vector2) * 16.0 + Vector2(10, 0)
			Story.update(gm, 0.1)
			print("CINE vicino: chrono=", Story.is_done(gm, Story.CHRONO), " msg=", gm.msg, " obiettivo=", gm.objective().substr(0, 40))
			cine_test = 4
			gm.persist["chrono"] = {}
			gm.summon()
			print("CINE evocazione dopo il recupero: energia=", gm.player.chrono)
		get_tree().quit()


## prova dei personaggi disegnati (--disegnoshot): l'eroe e sei mostri vicino al villaggio; scatti in user://disegno_*.png
## (gli stili A, C, A+C sullo stesso istante, poi una sequenza dello scontro per vedere le mosse)
var dis_step := 0
var dis_t := 0.0
var dis_f := 0
func _disegno_shot() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var v: Vector2 = Vector2(gm.SEEDS[0]) + Vector2(0.0, 4.0)
	match dis_step:
		0:
			char_mode = 2
			cycle_char_mode()
			gm.player.max_hp = 99999.0
			gm.player.hp = 99999.0
			gm.player.position = v * 16.0
			var ks := ["skeleton", "troll", "ooze", "bat", "wolf", "skel_archer"]
			for i in ks.size():
				var a := TAU * i / ks.size()
				var e: Enemy = gm.spawn_enemy(ks[i], (v + Vector2(cos(a), sin(a)) * 3.2) * 16.0)
				e.awake = true
			dis_t = now + 10.0
			dis_step = 1
		1:
			if now > dis_t:
				Engine.time_scale = 0.0001
				if now > dis_t + 0.3:
					for st in 3:
						RenderingServer.global_shader_parameter_set("disegno_stile", float(st))
						RenderingServer.force_draw(false)
						get_viewport().get_texture().get_image().save_png("user://disegno_stile_%d.png" % st)
					RenderingServer.global_shader_parameter_set("disegno_stile", 0.0)
					if weather3d != null:          # la prova "cupo" sullo stesso istante
						var cu0 := W3DWeather.cupo
						for c in W3DWeather.CUPO.size():
							W3DWeather.cupo = c
							weather3d.update(0.0)
							RenderingServer.force_draw(false)
							RenderingServer.force_draw(false)
							get_viewport().get_texture().get_image().save_png("user://cupo_%d.png" % c)
						W3DWeather.cupo = cu0
						weather3d.update(0.0)
					for ov in 2:                    # oggetti del mondo: com'erano / disegnati
						RenderingServer.global_shader_parameter_set("disegno_oggetti", float(ov))
						RenderingServer.force_draw(false)
						get_viewport().get_texture().get_image().save_png("user://oggetti_%d.png" % ov)
					RenderingServer.global_shader_parameter_set("disegno_oggetti", 1.0)
					Engine.time_scale = 1.0
					if OS.get_cmdline_user_args().has("--fpv"):
						fpv_set(true)
					dis_t = now
					dis_step = 2
		2:
			if not fpv:
				gm.player.position += Vector2(cos(now * 1.5), sin(now * 1.5)) * 0.7
			else:
				fpv_yaw += 0.02
			if int(now * 2.0) % 3 == 0 and gm.player.atk_t <= 0.0:
				gm.player.atk_dur = 0.4
				gm.player.atk_t = 0.4
			if now > dis_t + 0.1:
				get_viewport().get_texture().get_image().save_png("user://disegno_mossa_%02d.png" % dis_f)
				dis_f += 1
				dis_t = now
				if dis_f >= 30:
					print("DISEGNO fatto")
					get_tree().quit()


## prova delle trame dipinte (--trameshot, con --skintilt per la camera inclinata): in tre punti del villaggio
## due scatti dello stesso fotogramma, con le trame e senza, in user://trame_<punto>_on.png / _off.png
var trame_step := 0
var trame_t := 0.0
func _trame_shot() -> void:
	var v: Vector2 = Vector2(gm.SEEDS[0])
	var spots: Array = [v + Vector2(0.0, 4.0), v + Vector2(9.0, -6.0), gm.barn_pos + Vector2(0.0, 9.0)]
	var spot := trame_step / 3
	if spot >= spots.size():
		get_tree().quit()
		return
	var now := Time.get_ticks_msec() / 1000.0
	match trame_step % 3:
		0:
			gm.player.max_hp = 99999.0
			gm.player.hp = 99999.0
			gm.player.position = (spots[spot] as Vector2) * 16.0
			trame_t = now + 6.0
			trame_step += 1
		1:
			if now > trame_t:
				Engine.time_scale = 0.0 if now > trame_t + 0.4 else 0.0001      # il mondo si ferma: i due scatti sono lo stesso istante
				if now > trame_t + 0.4:
					get_viewport().get_texture().get_image().save_png("user://trame_%d_on.png" % spot)
					mat.set_shader_parameter("trame", 0.0)
					trame_t = now
					trame_step += 1
		2:
			if now > trame_t + 0.3:
				get_viewport().get_texture().get_image().save_png("user://trame_%d_off.png" % spot)
				mat.set_shader_parameter("trame", 1.0)
				Engine.time_scale = 1.0
				print("TRAME punto ", spot, " a ", spots[spot])
				trame_step += 1


## incantesimi del giocatore: la Nova (centro, raggio in pixel) e la scarica del Fulmine (da punto a punto)
func nova_fx(p2: Vector2, r_px: float, gr: int) -> void:
	var f := W3DFx.NovaFx.new(r_px / 16.0, gr)
	f.position = Vector3(p2.x / 16.0, elev_at(p2.x / 16.0, p2.y / 16.0) + 0.06, p2.y / 16.0)
	vp.add_child(f)
	magia.lampo(p2 / 16.0, 3.6, Color(1.0, 0.48, 0.16), 22.0, r_px / 16.0 + 7.0, 0.6)


func bolt_fx(a2: Vector2, b2: Vector2) -> void:
	var f := W3DFx.BoltFx.new(Vector3(a2.x / 16.0, 0.95, a2.y / 16.0), Vector3(b2.x / 16.0, 0.85, b2.y / 16.0), Color(0.62, 0.8, 1.0), 1.3 + elev_at(b2.x / 16.0, b2.y / 16.0))
	vp.add_child(f)
	magia.lampo(b2 / 16.0, 2.2, Color(0.62, 0.8, 1.0), 14.0, 11.0, 0.35)


## prova (--torrescatti): foto del campanile alto e della scalinata del rito, per controllare a occhio come si vedono nel gioco
## (cartella in --scatti=<percorso>)
var torre_step := 0
var torre_t := 0.0
func _torre_scatti() -> void:
	var dir := "user://"
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--scatti="):
			dir = str(a).substr(9) + "/"
	var t0: Vector2i = gm.torre_rect().position
	var cima: Vector2i = gm.rito_rect().position + gm.RITO_CIMA
	var spots: Array = [Vector2(t0) + Vector2(4.5, 17.0), Vector2(t0) + Vector2(4.5, 12.0), Vector2(cima) + Vector2(0.5, 18.5), Vector2(cima) + Vector2(0.5, 12.5), Vector2(cima) + Vector2(0.5, 6.5), Vector2(cima) + Vector2(0.5, 1.5)]
	for a in OS.get_cmdline_user_args():      # --punti=x,y;struttura;...: celle, o tipi di W3DBig (l'eroe si mette davanti)
		if str(a).begins_with("--punti="):
			spots = []
			for q in str(a).substr(8).split(";"):
				if q == "granaio":
					spots.append(gm.barn_pos + Vector2(0.0, 7.0))
					continue
				if q.begins_with("seme"):      # seme1, seme1:dx:dy = i centri dei biomi
					spots.append(Vector2(gm.SEEDS[int(q.substr(4, 1))]) + Vector2(float(q.get_slice(":", 1)) if ":" in q else 0.0, float(q.get_slice(":", 2)) if ":" in q else 5.0))
					continue
				if "," in q:
					spots.append(Vector2(float(q.get_slice(",", 0)), float(q.get_slice(",", 1))))
					continue
				for big: Dictionary in gm.world_plan["large"]:
					if big["kind"] == q:
						spots.append(Vector2(big["pos"] as Vector2i) + Vector2(sin(float(big["yaw"])), cos(float(big["yaw"]))) * minf(float(big["r"]) * 0.45, 8.0))
						break
	var spot := torre_step / 2
	if spot >= spots.size():
		get_tree().quit()
		return
	var now := Time.get_ticks_msec() / 1000.0
	if torre_step % 2 == 0:
		gm.player.max_hp = 99999.0
		gm.player.hp = 99999.0
		gm.player.position = (spots[spot] as Vector2) * 16.0
		torre_t = now + 5.0
		torre_step += 1
	elif now > torre_t:
		get_viewport().get_texture().get_image().save_png("%storre_%d.png" % [dir, spot])
		print("TORRESCATTI ", spot, " a ", spots[spot], " fps=", Engine.get_frames_per_second(), " ", " quota=", snappedf(elev_at(gm.player.position.x / 16.0, gm.player.position.y / 16.0), 0.01))
		torre_step += 1
