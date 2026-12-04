extends SceneTree
## Costruisce UNA VOLTA la scena degli effetti delle cutscene dell'ufo (4 dic): scenes/ufo_show/effetti.tscn con
## bolla, nucleo, vortice, i tre quadranti d'orologio, gli echi dell'ufo, gli aloni, i lampi, il faro e le particelle
## (fumo, fuoco, braci, afflusso). Da qui in poi si modificano nell'editor di Godot (materiali, colori, particelle);
## W3DUfoShow la carica e la muove secondo la regia. Le pietre che si staccano da terra restano nel codice (seguono il
## terreno della radura). Non sovrascrive: per rifarla cancellare il file.
## Uso: Godot --headless --path godot --script res://scripts/ufo_show_costruisci.gd

const PATH := "res://scenes/ufo_show/effetti.tscn"
const C_CYAN := Color(0.35, 0.85, 1.0)
const C_VIOLET := Color(0.62, 0.38, 1.0)
const C_GOLD := Color(1.0, 0.78, 0.35)

var rig: Node3D
var halo_tex: GradientTexture2D
var puff_tex: GradientTexture2D
var fx_helper := W3DCine.new()


func _init() -> void:
	if FileAccess.file_exists(PATH):
		print("UFOSHOW: ", PATH, " esiste gia', non lo tocco")
		quit(0)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/ufo_show/"))
	rig = Node3D.new()
	rig.name = "UfoShow"
	_build()
	_own(rig)
	var ps := PackedScene.new()
	var err := ps.pack(rig)
	if err == OK:
		err = ResourceSaver.save(ps, PATH)
	print("UFOSHOW: ", PATH, " ", "salvata" if err == OK else "errore %d" % err)
	rig.free()
	quit(0)


## ogni nodo appartiene alla scena; i materiali sono "locali alla scena": ogni volta che la si carica ne ha di suoi,
## perche' la regia ne cambia trasparenza e parametri a ogni fotogramma
func _own(n: Node) -> void:
	for c in n.get_children():
		c.owner = rig
		if c is GeometryInstance3D and (c as GeometryInstance3D).material_override != null:
			(c as GeometryInstance3D).material_override.resource_local_to_scene = true
		_own(c)


func _add_mat(col: Color, tex: Texture2D = null, billboard := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = col
	m.disable_fog = true
	if tex != null:
		m.albedo_texture = tex
	if billboard:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
	return m


func _mi(name: String, mesh: Mesh, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else rig).add_child(mi)
	return mi


func _halo(name: String, col: Color) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	return _mi(name, q, _add_mat(col, halo_tex, true))


func _light(name: String, col: Color, rng_m: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = name
	l.light_color = col
	l.omni_range = rng_m
	l.omni_attenuation = 0.8
	l.light_energy = 0.0
	rig.add_child(l)
	return l


func _shader_mat(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	return m


func _build() -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.22, 0.55, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.0)])
	halo_tex = GradientTexture2D.new()
	halo_tex.gradient = g
	halo_tex.fill = GradientTexture2D.FILL_RADIAL
	halo_tex.fill_from = Vector2(0.5, 0.5)
	halo_tex.fill_to = Vector2(1.0, 0.5)
	halo_tex.width = 128
	halo_tex.height = 128

	var sph := SphereMesh.new()
	sph.radius = 1.0
	sph.height = 2.0
	sph.radial_segments = 64
	sph.rings = 40
	_mi("Nucleo", sph, _shader_mat("res://shaders/w3d_time_core.gdshader"))
	_mi("Bolla", sph, _shader_mat("res://shaders/w3d_time_bubble.gdshader"))
	var vq := QuadMesh.new()
	vq.size = Vector2(1, 1)
	_mi("Vortice", vq, _shader_mat("res://shaders/w3d_time_vortex.gdshader"))

	# tre quadranti d'orologio che ruotano su assi diversi (le tacche sono un pezzo solo per quadrante)
	for i in 3:
		var holder := Node3D.new()
		holder.name = "Quadrante%d" % i
		rig.add_child(holder)
		var col: Color = [C_CYAN, C_GOLD, C_VIOLET][i]
		var mat := _add_mat(Color(col.r, col.g, col.b, 0.75))
		var tor := TorusMesh.new()
		tor.inner_radius = 0.986
		tor.outer_radius = 1.0
		tor.rings = 128
		tor.ring_segments = 6
		_mi("Anello", tor, mat, holder)
		var tor2 := TorusMesh.new()
		tor2.inner_radius = 0.912
		tor2.outer_radius = 0.918
		tor2.rings = 128
		tor2.ring_segments = 4
		_mi("AnelloInterno", tor2, mat, holder)
		var st := SurfaceTool.new()
		var n := 60
		for k in n:
			var a := TAU * k / n
			var bm := BoxMesh.new()
			var big := k % 5 == 0
			bm.size = Vector3(0.085 if big else 0.04, 0.006, 0.016 if big else 0.007)
			st.append_from(bm, 0, Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 0.95, 0.0, sin(a) * 0.95)))
		_mi("Tacche", st.commit(), mat, holder)

	# echi: copie spettrali dell'ufo, sfasate nel tempo (la forma la rimette il gioco: e' quella dell'ufo vero)
	for i in 4:
		var gm2 := _add_mat(Color(0.3, 0.75, 1.0, 0.0) if i % 2 == 0 else Color(0.65, 0.35, 1.0, 0.0))
		gm2.vertex_color_use_as_albedo = false
		gm2.cull_mode = BaseMaterial3D.CULL_BACK
		var gh := _mi("Eco%d" % i, W3DCine.ufo_mesh(), gm2)
		gh.visible = false

	_halo("AloneLargo", Color(0.3, 0.45, 1.0, 0.0))
	_halo("AloneNucleo", Color(0.75, 0.95, 1.0, 0.0))
	_mi("Fulmini", null, _add_mat(Color.WHITE))
	for i in 6:
		_light("Lampo%d" % i, C_CYAN, 13.0)
		_halo("Bagliore%d" % i, Color(0.55, 0.85, 1.0, 0.0))
	_light("LuceNucleo", C_CYAN, 30.0)

	var bc := CylinderMesh.new()
	bc.top_radius = 0.18
	bc.bottom_radius = 1.0
	bc.height = 1.0
	bc.radial_segments = 32
	bc.cap_top = false
	bc.cap_bottom = false
	_mi("Faro", bc, _add_mat(Color(0.55, 0.9, 1.0, 0.0))).visible = false
	_halo("FaroMacchia", Color(0.55, 0.9, 1.0, 0.0)).visible = false

	var pg := Gradient.new()
	pg.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	pg.colors = PackedColorArray([Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0)])
	puff_tex = halo_tex.duplicate()
	puff_tex.gradient = pg
	_puffs("Fumo", Color(0.07, 0.065, 0.09, 0.6), Color(0.16, 0.16, 0.2, 0.0), 90, 2.2, 0.6, 2.2, 1.4, 3.4, false, 1.2)
	_puffs("Fuoco", Color(1.0, 0.72, 0.28, 0.75), Color(0.9, 0.18, 0.03, 0.0), 70, 0.55, 0.8, 3.0, 0.7, 1.6, true, 1.5)
	var embers := fx_helper._emitter(Color(0.7, 0.95, 1.0, 0.9), Color(0.5, 0.3, 1.0, 0.0), 160, 3.4, 0.1, 1.2, 0.05, 0.14, true, -0.9)
	embers.name = "Braci"
	embers.spread = 180.0
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	embers.emission_sphere_radius = 8.0
	rig.add_child(embers)
	var inflow := fx_helper._emitter(Color(0.5, 0.75, 1.0, 0.0), Color(0.85, 0.97, 1.0, 0.95), 240, 0.8, 0.0, 0.0, 0.06, 0.16, true, 0.0)
	inflow.name = "Afflusso"
	inflow.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	inflow.emission_sphere_radius = 11.0
	inflow.radial_accel_min = -34.0
	inflow.radial_accel_max = -24.0
	inflow.local_coords = true
	rig.add_child(inflow)


## particelle morbide sempre rivolte alla camera (fumo e fiamme)
func _puffs(name: String, col0: Color, col1: Color, amount: int, life: float, vmin: float, vmax: float, s0: float, s1: float, add: bool, grav: float) -> CPUParticles3D:
	var e := fx_helper._emitter(col0, col1, amount, life, vmin, vmax, s0, s1, add, grav)
	e.name = name
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var m := _add_mat(Color.WHITE, puff_tex)
	if not add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.particles_anim_h_frames = 1
	m.particles_anim_v_frames = 1
	q.material = m
	e.mesh = q
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(e)
	return e
