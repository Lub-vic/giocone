class_name Modelli
extends RefCounted
## I MODELLI MODIFICABILI FUORI DAL GIOCO (Blender). Dal menu debug si esportano in .glb, a pezzi con un nome; il file
## modificato, con lo stesso nome, si mette nella cartella "modificati" e il gioco usa quello al posto del suo.
## Le animazioni restano del gioco: muove i pezzi come prima. Per tornare all'originale basta togliere il file.
##
## Regole del file: i pezzi si riconoscono dal NOME dell'oggetto; dove stanno nel file e' la posa di partenza (si
## possono modificare i vertici o anche spostare e scalare l'oggetto, il gioco tiene conto di tutto). I colori stanno
## sui vertici (o nel colore del materiale). Un materiale che si chiama "luce_NN" fa brillare quelle facce.

const EXPORT_DIR := "user://modelli/originali"
const USER_DIR := "user://modelli/modificati"
const BUILTIN_DIR := "res://assets/personaggi"      # cio' che si vuole distribuire con il gioco

static var _cache := {}


static func folder() -> String:
	return ProjectSettings.globalize_path("user://modelli")


static func make_folders() -> void:
	DirAccess.make_dir_recursive_absolute(EXPORT_DIR)
	DirAccess.make_dir_recursive_absolute(USER_DIR)


static func forget() -> void:
	_cache.clear()


static func has_file(name: String) -> bool:
	return FileAccess.file_exists(USER_DIR + "/" + name + ".glb") or ResourceLoader.exists(BUILTIN_DIR + "/" + name + ".glb")


# ------------------------------------------------------------------ tutto insieme, dal menu debug
## ritorna [quanti file scritti, quanti falliti]
static func export_all(m) -> Array:
	var sk: W3DSkin = m.skin
	make_folders()
	var done := 0
	var failed := 0
	# Gigowatt: se ne costruisce uno apposta, senza i pezzi modificati
	var holder := Node3D.new()
	sk.vp.add_child(holder)
	var figure = load("res://scripts/climb_gigowatt.gd").new()
	figure.build(holder, ClimbSet.V)
	if export_glb(figure.model_name, figure.export_parts()) == OK:
		done += 1
	else:
		failed += 1
	holder.free()
	for kind: String in SideRigs.exportable():
		var bind := SideRigs.bind_parts(sk, kind)
		var parts: Array = []
		for key: String in bind:
			parts.append(_figure_part(key, bind[key]))
		if parts.is_empty():
			continue
		if export_glb("fig_" + kind, parts) == OK:
			done += 1
		else:
			failed += 1
	_write_readme()
	return [done, failed]


## un pezzo di una figura a cubi: le facce che brillano vanno in materiali a parte, "luce_NN"
static func _figure_part(name: String, piece: Dictionary) -> Dictionary:
	var by := {}
	var verts: PackedVector3Array = piece["verts"]
	var colors: PackedColorArray = piece["colors"]
	for i in range(0, verts.size() - 2, 3):
		var a := colors[i].a
		var key := "colore" if a > 0.99 else "luce_%02d" % int(round(a * 100.0))
		if not by.has(key):
			by[key] = {"material": key, "verts": PackedVector3Array(), "colors": PackedColorArray()}
		for k in 3:
			var v: PackedVector3Array = by[key]["verts"]
			v.append(verts[i + k])
			by[key]["verts"] = v
			var c: PackedColorArray = by[key]["colors"]
			c.append(Color(colors[i + k].r, colors[i + k].g, colors[i + k].b, 1.0))
			by[key]["colors"] = c
	return {"name": name, "xf": piece["frame"], "surfaces": by.values()}


static func _write_readme() -> void:
	var f := FileAccess.open("user://modelli/LEGGIMI.txt", FileAccess.WRITE)
	if f == null:
		return
	f.store_string("""MODIFICARE I MODELLI CON BLENDER

1. In "originali" ci sono i modelli del gioco. Non modificarli li': ogni esportazione li riscrive.
2. In Blender: File > Importa > glTF 2.0 (.glb), apri un file di "originali".
3. Modifica. Poi File > Esporta > glTF 2.0, formato "glTF Binary (.glb)", con LO STESSO NOME, nella cartella "modificati".
4. Nel gioco: menu debug > Modelli > Ricarica (per Gigowatt vale dal duello successivo).
Per tornare all'originale basta togliere il file da "modificati".

REGOLE
- I pezzi si riconoscono dal NOME dell'oggetto (testa, coscia_davanti, omero_0__robe...): non cambiarli.
- Il gioco muove i pezzi attorno alle giunture: puoi cambiare forma, dimensione e posizione dei vertici.
  Le animazioni restano quelle del gioco.
- Un pezzo che togli resta quello originale. Un oggetto con un nome nuovo viene ignorato.
- Colori: sui vertici, oppure il colore base del materiale. Le texture diventano un colore per faccia.
  Nell'esportazione da Blender lascia attivi i colori dei vertici.
- Nelle figure, un materiale "luce_NN" fa brillare quelle facce (occhi, fiammelle).
- In Gigowatt il nome del materiale (robe, bone, bronze, mask, iron...) decide come reagisce alla luce.
  Gli occhi accesi non si esportano. Se allunghi molto le braccia, le zone che colpiscono non cambiano.
- Arco, stoffe che ondeggiano e tuniche lunghe restano disegnati dal gioco.

Per includere un modello nel gioco che distribuisci: copialo in godot/assets/personaggi e rifai l'exe.
""")


# ------------------------------------------------------------------ esportazione
## "parts": [{name, xf: Transform3D, surfaces: [{material, verts: PackedVector3Array, colors: PackedColorArray,
## rough, metal}]}] - vertici nel sistema del pezzo, colori come li usa il gioco (sRGB)
static func export_glb(name: String, parts: Array) -> int:
	make_folders()
	var root := Node3D.new()
	root.name = name
	var mats := {}
	for part: Dictionary in parts:
		var mesh := ArrayMesh.new()
		for s: Dictionary in part["surfaces"]:
			var verts: PackedVector3Array = s["verts"]
			if verts.is_empty():
				continue
			var normals := PackedVector3Array()
			normals.resize(verts.size())
			for i in range(0, verts.size() - 2, 3):
				var n := (verts[i + 2] - verts[i]).cross(verts[i + 1] - verts[i]).normalized()
				for k in 3:
					normals[i + k] = n
			var arrays: Array = []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = verts
			arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_COLOR] = s["colors"]
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var key: String = s["material"]
			if not mats.has(key):
				var m := StandardMaterial3D.new()
				m.resource_name = key
				m.vertex_color_use_as_albedo = true
				m.vertex_color_is_srgb = true
				m.roughness = s.get("rough", 0.9)
				m.metallic = s.get("metal", 0.0)
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				mats[key] = m
			mesh.surface_set_material(mesh.get_surface_count() - 1, mats[key])
		if mesh.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.name = part["name"]
		mi.mesh = mesh
		mi.transform = part["xf"]
		root.add_child(mi)
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_scene(root, state)
	if err == OK:
		err = doc.write_to_filesystem(state, EXPORT_DIR + "/" + name + ".glb")
	root.free()
	return err


# ------------------------------------------------------------------ importazione
## {nome del pezzo: [{xf (nel sistema del file), material, verts, colors}]}; {} se non c'e' un file modificato
static func load_parts(name: String) -> Dictionary:
	if _cache.has(name):
		return _cache[name]
	var out := {}
	var scene: Node = null
	var user := USER_DIR + "/" + name + ".glb"
	if FileAccess.file_exists(user):
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file(ProjectSettings.globalize_path(user), state) == OK:
			scene = doc.generate_scene(state)
		else:
			push_warning("MODELLI: non riesco a leggere " + user)
	elif ResourceLoader.exists(BUILTIN_DIR + "/" + name + ".glb"):
		var packed = load(BUILTIN_DIR + "/" + name + ".glb")
		if packed is PackedScene:
			scene = (packed as PackedScene).instantiate()
	if scene != null:
		_walk(scene, Transform3D.IDENTITY, out, true)
		scene.free()
	_cache[name] = out
	return out


static func _clean_name(raw: String) -> String:
	var re := RegEx.new()
	re.compile("[._ ]\\d{3}$")       # i doppioni di Blender: ".001"
	return re.sub(raw, "")


static func _walk(node: Node, parent_xf: Transform3D, out: Dictionary, is_root: bool) -> void:
	var xf := parent_xf
	if node is Node3D and not is_root:
		xf = parent_xf * (node as Node3D).transform
	var mesh: Mesh = null
	if node is MeshInstance3D:
		mesh = (node as MeshInstance3D).mesh
	elif node is ImporterMeshInstance3D and (node as ImporterMeshInstance3D).mesh != null:
		mesh = (node as ImporterMeshInstance3D).mesh.get_mesh()
	if mesh != null:
		var key := _clean_name(str(node.name))
		if not out.has(key):
			out[key] = []
		for i in mesh.get_surface_count():
			var s := _surface(mesh, i)
			if not s.is_empty():
				s["xf"] = xf
				(out[key] as Array).append(s)
	for child in node.get_children():
		_walk(child, xf, out, false)


static func _surface(mesh: Mesh, i: int) -> Dictionary:
	var a: Array = mesh.surface_get_arrays(i)
	var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	if verts.is_empty():
		return {}
	var colors = a[Mesh.ARRAY_COLOR]
	var index = a[Mesh.ARRAY_INDEX]
	var uvs = a[Mesh.ARRAY_TEX_UV]
	var mat := mesh.surface_get_material(i)
	var mname := ""
	var albedo := Color.WHITE
	var img: Image = null
	if mat != null:
		mname = _clean_name(mat.resource_name)
		if mat is BaseMaterial3D:
			albedo = (mat as BaseMaterial3D).albedo_color
			var tex := (mat as BaseMaterial3D).albedo_texture
			if tex != null:
				img = tex.get_image()
				if img != null and img.is_compressed():
					img.decompress()
	var alpha := 1.0
	if mname.begins_with("luce_"):
		alpha = clampf(float(mname.substr(5)) / 100.0, 0.05, 0.95)
	var order: PackedInt32Array = index if index != null and (index as PackedInt32Array).size() > 0 else PackedInt32Array(range(verts.size()))
	var out_v := PackedVector3Array()
	var out_c := PackedColorArray()
	for t in range(0, order.size() - 2, 3):
		# un colore per triangolo, come tutto il resto del gioco
		var col := Color.BLACK
		for k in 3:
			var c: Color = Color.WHITE
			if colors != null and (colors as PackedColorArray).size() > order[t + k]:
				c = colors[order[t + k]]
			col += Color(c.r / 3.0, c.g / 3.0, c.b / 3.0, 0.0)
		col = Color(col.r * albedo.r, col.g * albedo.g, col.b * albedo.b, alpha)
		if img != null and uvs != null:
			var uv: Vector2 = (uvs[order[t]] + uvs[order[t + 1]] + uvs[order[t + 2]]) / 3.0
			var px := img.get_pixel(posmod(int(uv.x * img.get_width()), img.get_width()), posmod(int(uv.y * img.get_height()), img.get_height()))
			col = Color(col.r * px.r, col.g * px.g, col.b * px.b, alpha)
		for k in 3:
			out_v.append(verts[order[t + k]])
			out_c.append(col)
	return {"material": mname, "verts": out_v, "colors": out_c}


## la maglia di un pezzo del file riportata nel sistema in cui il gioco lo muove: "bind" e' dove il gioco mette quel
## pezzo nella posa di partenza
static func part_mesh(surfaces: Array, bind: Transform3D) -> ArrayMesh:
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var back := bind.affine_inverse()
	for s: Dictionary in surfaces:
		var to: Transform3D = back * (s["xf"] as Transform3D)
		for p: Vector3 in s["verts"]:
			verts.append(to * p)
		cols.append_array(s["colors"])
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for i in range(0, verts.size() - 2, 3):
		var n := (verts[i + 2] - verts[i]).cross(verts[i + 1] - verts[i]).normalized()
		for k in 3:
			normals[i + k] = n
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = cols
	var m := ArrayMesh.new()
	if not verts.is_empty():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m
