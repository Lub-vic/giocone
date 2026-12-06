@tool
class_name VistaMondo
extends Node3D
## VISTA DEL MONDO (solo nell'editor di Godot; nel gioco non fa niente).
## Mette sotto le scene del mondo (strade, fiumi, luoghi, rilievi, vie del villaggio, nemici) il terreno di tutta la
## mappa coi suoi colori, gli oggetti veri dei blocchi attorno alla telecamera, i nastri colorati di strade, fiumi e vie
## e i nomi dei luoghi. Niente di quello che mostra viene salvato: e' solo un riferimento per lavorare.
## Il terreno lo scrive il gioco (--scrivifiumi): scenes/mondo/terreno_colori.png, terreno_quote.res, terreno_info.json.

@export var oggetti := true:            ## gli oggetti dei blocchi attorno alla telecamera
	set(v):
		oggetti = v
		_svuota_blocchi()
@export_range(1, 8) var raggio_blocchi := 3:     ## quanti blocchi (24 unita') attorno alla telecamera
	set(v):
		raggio_blocchi = v
		_svuota_blocchi()
@export var rilievo := false:           ## colline e valli vere (spento: tutto in piano, piu' comodo per spostare le cose)
	set(v):
		rilievo = v
		_ricostruisci()
@export var nastri := false:             ## strade, fiumi e vie disegnati sul terreno
	set(v):
		nastri = v
		_t_segni = 0.0
@export var nomi := true:               ## i nomi dei luoghi
	set(v):
		nomi = v
		_t_segni = 0.0

const DIR := "res://scenes/mondo/"
const CHS := 24.0
var _info := {}
var _quote: Image
var _terra: MeshInstance3D
var _blocchi := {}
var _segni: Node3D
var _mat_mondo: ShaderMaterial
var _t_blocchi := 0.0
var _t_segni := 0.0
static var prova := false        # solo per le prove automatiche: fa girare la vista anche fuori dall'editor


func _ed() -> bool:
	return Engine.is_editor_hint() or prova


func _ready() -> void:
	if not _ed():
		set_process(false)
		return
	top_level = true
	# solo nella scena aperta: se la scena che la contiene sta dentro un'altra (mondo.tscn), basta la vista di quella
	if get_parent() != null and get_parent().owner != null:
		set_process(false)
		return
	_ricostruisci()


func _ricostruisci() -> void:
	if not is_inside_tree() or not _ed():
		return
	if _terra != null:
		_terra.queue_free()
		_terra = null
	_svuota_blocchi()
	_t_segni = 0.0
	if not FileAccess.file_exists(DIR + "terreno_info.json"):
		return
	_info = JSON.parse_string(FileAccess.get_file_as_string(DIR + "terreno_info.json"))
	var col := Image.load_from_file(ProjectSettings.globalize_path(DIR + "terreno_colori.png"))
	_quote = null
	if rilievo and ResourceLoader.exists(DIR + "terreno_quote.res"):
		_quote = load(DIR + "terreno_quote.res") as Image
	_globali()
	if col == null:
		return
	var off := Vector2(float(_info["off"][0]), float(_info["off"][1]))
	var mw := int(_info["mw"])
	var mh := int(_info["mh"])
	# il suolo come nel gioco: punti in celle della mappa (il nodo sta a -world_off), shader del suolo 3D
	var passo := 2
	var nx := mw / passo + 1
	var nz := mh / passo + 1
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	v.resize(nx * nz)
	for j in nz:
		for i in nx:
			v[j * nx + i] = Vector3(i * passo, 0.0, j * passo)
	for j in nz - 1:
		for i in nx - 1:
			var a := j * nx + i
			idx.append_array([a, a + 1, a + nx, a + 1, a + nx + 1, a + nx])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var sh := Shader.new()
	var code := (load("res://shaders/w3d_ground.gdshader") as Shader).code
	code = code.replace("uniform sampler2D gmap :", "uniform sampler2D vista_colori : filter_linear, repeat_disable;
uniform sampler2D gmap :")
	code = code.replace("vec3 col = vcol.rgb;", "vec3 col = texture(vista_colori, w * gmap_inv).rgb;")
	sh.code = code
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("vista_colori", ImageTexture.create_from_image(col))
	if ResourceLoader.exists(DIR + "terreno_strade.res"):
		mat.set_shader_parameter("gmap", ImageTexture.create_from_image(load(DIR + "terreno_strade.res") as Image))
	mat.set_shader_parameter("gmap_inv", Vector2(1.0 / mw, 1.0 / mh))
	mat.set_shader_parameter("boost", 0.27)
	mat.set_shader_parameter("sat_k", 1.25)
	mat.set_shader_parameter("curve", 0.0)
	mat.set_shader_parameter("fade_a", 100000.0)
	mat.set_shader_parameter("fade_b", 200000.0)
	mat.set_shader_parameter("hero_glow", 0.0)
	_terra = MeshInstance3D.new()
	_terra.mesh = m
	_terra.material_override = mat
	_terra.position = Vector3(-off.x, 0.0, -off.y)
	_terra.custom_aabb = AABB(Vector3(0, -50, 0), Vector3(mw, 150, mh))
	add_child(_terra)


## i valori globali che gli shader degli oggetti leggono (nel gioco li mette W3D.add_globals): senza, tetti e chiome
## escono neri. Niente curvatura, trame dipinte vere, quote solo col rilievo acceso
func _globali() -> void:
	var trame: Texture2D = null
	if ResourceLoader.exists("res://assets/trame/mondo.png"):
		trame = load("res://assets/trame/mondo.png")
	if trame == null:
		var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.502, 0.502, 0.502, 0.502))
		trame = ImageTexture.create_from_image(img)
	var q := Image.create(1, 1, false, Image.FORMAT_RH)
	var info := Vector4.ZERO
	if _quote != null:       # colline vere: le alzano gli shader, come nel gioco (suolo e oggetti in celle della mappa)
		q = _quote.duplicate()
		q.convert(Image.FORMAT_RH)
		var et := float(_info.get("et", 4))
		info = Vector4(1.0 / (q.get_width() * et), 1.0 / (q.get_height() * et), 1.0, 0.0)
	var vals := {
		"w3d_player": [RenderingServer.GLOBAL_VAR_TYPE_VEC3, Vector3.ZERO],
		"w3d_elev": [RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D, ImageTexture.create_from_image(q)],
		"w3d_elev_info": [RenderingServer.GLOBAL_VAR_TYPE_VEC4, info],
		"w3d_curve": [RenderingServer.GLOBAL_VAR_TYPE_VEC3, Vector3(0.0, 100000.0, 200000.0)],
		"w3d_side_cut": [RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO],
		"w3d_trame": [RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D, trame],
	}
	var have: Array = Array(RenderingServer.global_shader_parameter_get_list()).map(func(x): return str(x))
	for k: String in vals:
		if have.has(k) or ProjectSettings.has_setting("shader_globals/" + k):
			RenderingServer.global_shader_parameter_set(k, vals[k][1])
		else:
			RenderingServer.global_shader_parameter_add(k, vals[k][0], vals[k][1])


## quota del terreno nel punto (celle della mappa); 0 se il rilievo e' spento
func _h(cx: float, cz: float) -> float:
	if _quote == null:
		return 0.0
	var et := float(_info.get("et", 4))
	var x := clampi(int(cx / et), 0, _quote.get_width() - 1)
	var z := clampi(int(cz / et), 0, _quote.get_height() - 1)
	return _quote.get_pixel(x, z).r


func _hw(p: Vector3) -> float:      # quota in coordinate del mondo 3D
	if _quote == null or _info.is_empty():
		return 0.0
	return _h(p.x + float(_info["off"][0]), p.z + float(_info["off"][1]))


func _svuota_blocchi() -> void:
	for k in _blocchi:
		if is_instance_valid(_blocchi[k]):
			(_blocchi[k] as Node).queue_free()
	_blocchi.clear()
	_t_blocchi = 0.0


func _camera() -> Camera3D:
	if prova:
		return get_viewport().get_camera_3d()
	var ei = Engine.get_singleton("EditorInterface")
	if ei == null:
		return null
	var vp = ei.get_editor_viewport_3d(0)
	return vp.get_camera_3d() if vp != null else null


func _process(delta: float) -> void:
	if not _ed() or _info.is_empty():
		return
	_t_blocchi -= delta
	_t_segni -= delta
	if _t_blocchi <= 0.0:
		_t_blocchi = 0.6
		_aggiorna_blocchi()
	if _t_segni <= 0.0:
		_t_segni = 1.0
		_aggiorna_segni()


## gli oggetti dei blocchi attorno al punto della mappa che la telecamera guarda
func _aggiorna_blocchi() -> void:
	var cam := _camera()
	if cam == null or not oggetti:
		return
	var p := cam.global_position
	var fw := -cam.global_basis.z
	if fw.y < -0.05:      # il punto del terreno al centro della vista
		var t := -p.y / fw.y
		p += fw * minf(t, 400.0)
	var k0 := Vector2i(floori(p.x / CHS), floori(p.z / CHS))
	var voluti := {}
	for dz in range(-raggio_blocchi, raggio_blocchi + 1):
		for dx in range(-raggio_blocchi, raggio_blocchi + 1):
			voluti[k0 + Vector2i(dx, dz)] = true
	for k in _blocchi.keys():
		if not voluti.has(k):
			if is_instance_valid(_blocchi[k]):
				(_blocchi[k] as Node).queue_free()
			_blocchi.erase(k)
	var nuovi := 0
	for k: Vector2i in voluti:
		if _blocchi.has(k) or nuovi >= 4:       # pochi per volta: l'editor resta fluido
			continue
		var path := DIR + "blocchi/blocco_%d_%d.tscn" % [k.x, k.y]
		if not ResourceLoader.exists(path):
			_blocchi[k] = null
			continue
		# come nel gioco: i pezzi del blocco uniti in una mesh sola col materiale del mondo (shaders/w3d.gdshader)
		var n := (load(path) as PackedScene).instantiate() as Node3D
		var d := OggettiScene.appiattisci(n)
		n.free()
		var vv: PackedVector3Array = d["v"]
		if vv.is_empty():
			_blocchi[k] = null
			continue
		var o3 := Vector3(float(_info["off"][0]), 0.0, float(_info["off"][1]))
		for i in vv.size():       # in celle della mappa, come il suolo: gli shader li alzano sulle colline
			vv[i] += o3
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = vv
		arr[Mesh.ARRAY_COLOR] = d["c"]
		arr[Mesh.ARRAY_CUSTOM0] = d["mt"]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		var mi := MeshInstance3D.new()
		mi.mesh = m
		if _mat_mondo == null:
			_mat_mondo = ShaderMaterial.new()
			_mat_mondo.shader = load("res://shaders/w3d.gdshader")
			_mat_mondo.set_shader_parameter("curve", 0.0)          # nel gioco il mondo si piega e sparisce lontano dall'eroe
			_mat_mondo.set_shader_parameter("fade_a", 100000.0)
			_mat_mondo.set_shader_parameter("fade_b", 200000.0)
			_mat_mondo.set_shader_parameter("hero_glow", 0.0)
		mi.material_override = _mat_mondo
		mi.position = -o3
		add_child(mi)
		_blocchi[k] = mi
		nuovi += 1


## nastri sulle curve della scena (strade, fiumi, vie) e nomi sui segnaposto dei luoghi
func _aggiorna_segni() -> void:
	if _segni != null:
		_segni.queue_free()
	_segni = Node3D.new()
	add_child(_segni)
	var root := get_parent()
	if root == null:
		return
	for n in root.find_children("*", "Path3D", true, false):
		if nastri and (n as Node3D).is_visible_in_tree():
			_nastro(n as Path3D)
	if nomi:
		for n in root.find_children("*", "Marker3D", true, false):
			if n.has_meta("tpl") and (n as Node3D).is_visible_in_tree():
				var l := Label3D.new()
				l.text = str(n.name)
				l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				l.no_depth_test = true
				l.pixel_size = 0.08          # grandi come un edificio: da lontano spariscono, non si accavallano
				l.font_size = 64
				l.outline_size = 10
				l.modulate = Color(1.0, 0.85, 0.4)
				var gp := (n as Node3D).global_position
				l.position = Vector3(gp.x, _hw(gp) + 3.0, gp.z)
				_segni.add_child(l)
			elif n.get_parent() == root and not n.has_meta("tpl") and not n.has_meta("k") and (n as Node3D).is_visible_in_tree():
				_anello(n as Marker3D)       # i ritocchi del terreno: un anello grande quanto il raggio


func _nastro(pt: Path3D) -> void:
	if pt.curve == null or pt.curve.point_count < 2:
		return
	var w := 0.8
	var col := Color(0.85, 0.7, 0.35)          # strade
	if pt.has_meta("larghezza"):
		w = float(pt.get_meta("larghezza")) * 0.5
		col = Color(0.75, 0.75, 0.78)           # vie del villaggio
	elif not pt.has_meta("gruppo"):
		col = Color(0.3, 0.6, 1.0)              # fiumi: larghi quanto il tilt
	var pts := pt.curve.get_baked_points()
	var tilts := pt.curve.get_baked_tilts()
	var v := PackedVector3Array()
	for i in pts.size():
		var a: Vector3 = pt.global_transform * pts[i]
		var b: Vector3 = pt.global_transform * pts[mini(i + 1, pts.size() - 1)] if i + 1 < pts.size() else a + (a - (pt.global_transform * pts[i - 1]))
		var d := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		var s := Vector3(-d.z, 0, d.x) * (w if col != Color(0.3, 0.6, 1.0) else maxf(1.0, tilts[i] if i < tilts.size() else 3.0))
		var y := _hw(a) + 0.12
		v.append(Vector3(a.x, y, a.z) + s)
		v.append(Vector3(a.x, y, a.z) - s)
	var idx := PackedInt32Array()
	for i in pts.size() - 1:
		var q := i * 2
		idx.append_array([q, q + 2, q + 1, q + 1, q + 2, q + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(col, 0.5)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	_segni.add_child(mi)


func _anello(mk: Marker3D) -> void:
	var r := maxf(mk.gizmo_extents, 0.5)
	var gp := mk.global_position
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i in 41:
		var a := TAU * i / 40.0
		var q := gp + Vector3(cos(a) * r, 0, sin(a) * r)
		im.surface_add_vertex(Vector3(q.x, _hw(q) + 0.2, q.z))
	im.surface_end()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.4, 0.3) if str(mk.get_meta("modo", "spiana")) == "alza" else Color(0.4, 1.0, 0.5)
	var mi := MeshInstance3D.new()
	mi.mesh = im
	mi.material_override = mat
	_segni.add_child(mi)
