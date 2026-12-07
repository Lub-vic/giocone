@tool
class_name VistaArea
extends Node3D
## VISTA 3D DELL'AREA (solo nell'editor di Godot; nel gioco non fa niente).
## Le aree sono scene 3D: la Pianta e' una GridMap (dipingi le celle di pavimento, le vuote sono muro), Torce, Oggetti,
## Nemici e Arredi3D sono Marker3D che selezioni e sposti nella vista 3D. Questo script ci disegna sopra pavimento a
## mattoni, muri, luci e ambiente coi metadati look_* della radice, e mette l'oggetto vero (o un cubo col nome) e la
## luce DENTRO ogni segnaposto: si muovono insieme a lui. Niente di quello che disegna viene salvato.

@export var attiva := true:
	set(v):
		attiva = v
		_t = 0.0
		_firma = ""
		if not v:
			_svuota()
@export var luci := true:
	set(v):
		luci = v
		_firma = ""
@export var nomi := true:
	set(v):
		nomi = v
		_firma = ""

const TS := 16.0
var _vista: Node3D
var _firma := ""
var _t := 0.0


func _ready() -> void:
	if not Engine.is_editor_hint():
		set_process(false)
		return
	_t = 0.0


func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.5
	if not attiva:
		return
	var f := _calcola_firma()
	if f == _firma:
		return
	_firma = f
	_costruisci()


func _calcola_firma() -> String:
	var s := ""
	for m in get_meta_list():
		s += "%s=%s;" % [m, str(get_meta(m))]
	var pi := get_node_or_null("Pianta") as GridMap
	if pi != null:
		var cells := pi.get_used_cells()
		var h := 0
		for c in cells:
			h = (h * 31 + c.x * 7919 + c.z) & 0x7fffffff
		s += "%d;%d;" % [cells.size(), h]
	for g in ["Arredi3D", "Torce"]:
		var ar := get_node_or_null(g)
		if ar != null:
			for n in ar.get_children():
				s += "%s%s;" % [n.name, (n as Node3D).visible]
				for k in n.get_meta_list():
					s += str(n.get_meta(k)) + ","
	return s + str(luci) + str(nomi)


func _svuota() -> void:
	if _vista != null:
		_vista.queue_free()
		_vista = null
	for g in ["Arredi3D", "Torce", "Oggetti", "Nemici"]:
		var og := get_node_or_null(g)
		if og != null:
			for mk in og.get_children():
				for ch in mk.get_children():
					if ch.owner == null:
						ch.queue_free()


func _look(k: String, d: Variant) -> Variant:
	return get_meta("look_" + k, d)


func _costruisci() -> void:
	_svuota()
	_vista = Node3D.new()
	_vista.name = "_Vista3D"
	add_child(_vista)          # niente owner: non viene salvata
	var pi := get_node_or_null("Pianta") as GridMap
	if pi == null:
		return
	var floor_cells := {}
	for c3 in pi.get_used_cells():
		floor_cells[Vector2i(c3.x, c3.z)] = true
	var prigione := bool(_look("prigione", false))
	var fc := _look("colore_pavimento", Color(0.2, 0.2, 0.2)) as Color
	var wc: Color
	if prigione:
		wc = _look("colore_muri", Color(0.3, 0.29, 0.28)) as Color
	else:
		wc = (_look("colore_muri_base", Color(0.25, 0.25, 0.3)) as Color) * 0.7
	var corsi := maxi(1, int(_look("mattoni_corsi", 2)))
	var mattoni := bool(_look("mattoni", prigione))
	var fuga := float(_look("mattoni_fuga", 0.02))
	var t_min := float(_look("mattoni_tono_min", 0.78))
	var t_var := float(_look("mattoni_tono_var", 0.5))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Vector2i in floor_cells:
		var h := _h(c.x, c.y, 1)
		var base := fc.lerp(fc * 1.55, h * 0.65)
		if mattoni:
			var sa := 0.3 + _h(c.x, c.y, 61) * 0.4
			for row in corsi:
				var z0 := float(row) / corsi
				var sp := clampf(fposmod(sa + 0.5 * row, 1.0), 0.2, 0.8)
				for blk in 2:
					var xa := 0.0 if blk == 0 else sp
					var xb := sp if blk == 0 else 1.0
					var col := base * (t_min + _h(c.x * 4 + row * 2 + blk, c.y, 63) * t_var)
					_quad(st, c.x + xa + fuga, c.y + z0 + fuga, c.x + xb - fuga, c.y + z0 + 1.0 / corsi - fuga, 0.0, col)
		else:
			_quad(st, c.x + 0.03, c.y + 0.03, c.x + 0.97, c.y + 0.97, 0.0, base)
	# muri: una colonna piena per ogni cella vuota vicina al pavimento (anche in diagonale)
	var walls := {}
	for c: Vector2i in floor_cells:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var q := Vector2i(c.x + dx, c.y + dy)
				if not floor_cells.has(q):
					walls[q] = true
	for q: Vector2i in walls:
		var hh := 2.8 + _h(q.x, q.y, 2)
		var col := wc * (0.9 + _h(q.x, q.y, 3) * 0.3)
		_box(st, q.x, q.y, 1.0, 1.0, hh, col)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mi.material_override = mat
	mi.name = "Pianta3D"
	_vista.add_child(mi)
	_ambiente()
	_arredi()


func _h(x: int, y: int, s: int) -> float:
	return fposmod(sin(float(x) * 127.1 + float(y) * 311.7 + float(s) * 74.7) * 43758.5453, 1.0)


func _quad(st: SurfaceTool, x0: float, z0: float, x1: float, z1: float, y: float, col: Color) -> void:
	for p: Vector3 in [Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1)]:
		st.set_color(col)
		st.add_vertex(p)


func _box(st: SurfaceTool, x: float, z: float, w: float, d: float, h: float, col: Color) -> void:
	var a := Vector3(x, 0, z)
	var b := Vector3(x + w, 0, z)
	var c := Vector3(x + w, 0, z + d)
	var e := Vector3(x, 0, z + d)
	var up := Vector3(0, h, 0)
	for f: Array in [[a + up, b + up, c + up, e + up], [a, e, e + up, a + up], [b, b + up, c + up, c], [a, a + up, b + up, b], [e, c, c + up, e + up]]:
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_color(col)
			st.add_vertex(f[i])


func _ambiente() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.01, 0.015)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = _look("colore_ambiente", Color(0.36, 0.38, 0.52)) as Color
	env.ambient_light_energy = float(_look("luce_ambiente", 0.16))
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = float(_look("esposizione", 0.9))
	env.fog_enabled = true
	env.fog_density = float(_look("fog_densita", 0.012))
	env.fog_light_color = _look("fog_colore", Color(0.05, 0.05, 0.08)) as Color
	var we := WorldEnvironment.new()
	we.environment = env
	_vista.add_child(we)


func _arredi() -> void:
	var ar := get_node_or_null("Arredi3D")
	var en0 := float(_look("energia_torce", 3.0))
	var col0 := _look("colore_torce", Color(0.96, 0.72, 0.56)) as Color
	if ar != null:
		for n in ar.get_children():
			if not (n is Marker3D) or not n.has_meta("k"):
				continue
			var mk := n as Marker3D
			var k := str(n.get_meta("k"))
			if k == "dec:torch":
				if luci:
					_luce(mk, Vector3(0, 1.7, 0), float(n.get_meta("en", en0)), n.get_meta("col", col0) as Color)
				_segnaposto(mk, Vector3(0, 1.5, 0), 0.12, Color(1.0, 0.7, 0.3), "")
				continue
			var tipo := k.substr(4) if k.begins_with("dec:") else k
			var vs := OggettiScene.varianti(tipo)
			if not vs.is_empty():
				var o := (load(vs[0]) as PackedScene).instantiate() as Node3D
				mk.add_child(o)      # senza owner: non viene salvato
			else:
				_segnaposto(mk, Vector3(0, 0.5, 0), 0.4, Color(0.45, 0.5, 0.6), tipo)
	var to := get_node_or_null("Torce")
	if to != null:
		for t in to.get_children():
			if t is Marker3D:
				if luci:
					_luce(t, Vector3(0, 1.7, 0), en0, col0)
				_segnaposto(t, Vector3(0, 1.5, 0), 0.1, Color(1.0, 0.7, 0.3), "")
	for g in ["Oggetti", "Nemici"]:
		var og := get_node_or_null(g)
		if og != null:
			for t in og.get_children():
				if t is Marker3D:
					var kk := str(t.get_meta("kind", t.get_meta("k", t.name)))
					_segnaposto(t, Vector3(0, 0.4, 0), 0.3, Color(0.7, 0.35, 0.3) if g == "Nemici" else Color(0.35, 0.6, 0.45), kk)


func _luce(parent: Node3D, at: Vector3, en: float, col: Color) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = col
	l.light_energy = en
	l.omni_range = 12.0
	l.omni_attenuation = 1.35
	l.shadow_enabled = true
	parent.add_child(l)


func _segnaposto(parent: Node3D, at: Vector3, r: float, col: Color, nome: String) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(r * 2, r * 2, r * 2)
	m.mesh = b
	m.position = at
	var mt := StandardMaterial3D.new()
	mt.albedo_color = col
	if nome == "":
		mt.emission_enabled = true
		mt.emission = col
	m.material_override = mt
	parent.add_child(m)
	if nome != "" and nomi:
		var lb := Label3D.new()
		lb.text = nome
		lb.font_size = 32
		lb.pixel_size = 0.01
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.position = at + Vector3(0, r + 0.3, 0)
		parent.add_child(lb)
