class_name CelColossi
## Cell shading dei boss colossali. Il Barone Aracron lo ha sempre (pietra_liscia); per gli altri e' una prova: metti(m, true) scambia gli shader dei colossi in scena con i loro gemelli
## "_cel" e liscia le normali (gli originali non le usano: le ricavano dalle facce). Con --celcoppia ogni scatto delle prove
## viene salvato due volte, senza e con, sullo stesso identico fotogramma; --celfine=<scatto> chiude dopo quello.

const ARACRON := "res://assets/boss/aracron_liscio/"
const GEMELLI := {
	"res://shaders/summit_boss.gdshader": "res://shaders/summit_boss_cel.gdshader",
}


static func metti(m, on: bool) -> void:
	RenderingServer.global_shader_parameter_set("cel_colossi", 1.0 if on else 0.0)
	for mi: MeshInstance3D in m.get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var mats: Array = [mi.material_override]
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				mats.append(mi.get_surface_override_material(i))
				mats.append(mi.mesh.surface_get_material(i))
		for mat in mats:
			if not mat is ShaderMaterial or (mat as ShaderMaterial).shader == null:
				continue
			var via: String = (mat as ShaderMaterial).shader.resource_path
			for k: String in GEMELLI:
				if via == (k if on else GEMELLI[k]) or (on and via == GEMELLI[k] and not mi.has_meta("liscia")):
					(mat as ShaderMaterial).shader = load(GEMELLI[k] if on else k)
					if on and mi.mesh is ArrayMesh and not mi.has_meta("liscia"):
						mi.set_meta("liscia", true)
						mi.mesh = liscia(mi.mesh)



## un pezzo del Barone Aracron: la forma lisciata, gia' pronta su file (calcolarla all'inizio dello scontro lo rallenterebbe),
## e la tinta della parte: 1 = testa, -1 = tubi, 0 = corpo. Se cambia il .glb: godot --headless --path . -s tools/liscia_aracron.gd
static func pietra_liscia(mi: MeshInstance3D) -> void:
	var nm := String(mi.name)
	var file := ARACRON + nm + ".res"
	if ResourceLoader.exists(file):
		mi.mesh = load(file)
	elif mi.mesh is ArrayMesh:
		mi.mesh = liscia(mi.mesh, 3)
	if nm.ends_with("_t") or nm.ends_with("_e0") or nm.ends_with("_e1"):
		mi.set_instance_shader_parameter("testa", 1.0)
	elif nm.begins_with("tubi"):
		mi.set_instance_shader_parameter("testa", -1.0)


## normali medie fra le facce che si toccano, tranne sugli spigoli vivi: le fasce seguono le masse e non le faccette
## "giri" > 0: si sfumano anche fra punti vicini, normali e colore, finche' le facce non si leggono piu' (la pietra)
static func liscia(me: ArrayMesh, giri := 0) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in me.get_surface_count():
		var a := me.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		if me.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			return me
		var idx := PackedInt32Array()
		if a[Mesh.ARRAY_INDEX] != null:
			idx = a[Mesh.ARRAY_INDEX]
		if idx.is_empty():
			for i in v.size():
				idx.append(i)
		var passo := maxf(me.get_aabb().get_longest_axis_size() * 0.0005, 0.00001)
		var facce := {}      # punto -> normali (pesate con l'area) delle facce che lo toccano
		var nf := PackedVector3Array()
		nf.resize(v.size())
		for i in range(0, idx.size(), 3):
			var n := (v[idx[i + 2]] - v[idx[i]]).cross(v[idx[i + 1]] - v[idx[i]])
			for q in 3:
				var j := idx[i + q]
				nf[j] += n
				var k := Vector3i((v[j] / passo).round())
				if not facce.has(k):
					facce[k] = []
				(facce[k] as Array).append(n)
		var nn := PackedVector3Array()
		nn.resize(v.size())
		for j in v.size():
			var mia := nf[j].normalized()
			var tot := Vector3.ZERO
			for n: Vector3 in facce.get(Vector3i((v[j] / passo).round()), []):
				if n.normalized().dot(mia) > 0.25:
					tot += n
			nn[j] = tot.normalized() if tot.length_squared() > 0.0 else mia
		if giri > 0:
			var col: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
			var punto := PackedInt32Array()      # ogni vertice -> il suo gruppo: stesso punto, stesso lato dello spigolo, stessa tinta
			punto.resize(v.size())
			var gruppi := {}
			var gn: Array[Vector3] = []
			var gc: Array[Color] = []
			var quanti: Array[int] = []
			for j in v.size():
				var k := Vector3i((v[j] / passo).round())
				var c := col[j] if not col.is_empty() else Color.GRAY
				var preso := -1
				if not gruppi.has(k):
					gruppi[k] = []
				for g: int in gruppi[k]:
					if gn[g].normalized().dot(nn[j]) > 0.2 and _simili(gc[g] / quanti[g], c):
						preso = g
						break
				if preso < 0:
					preso = gn.size()
					gn.append(Vector3.ZERO)
					gc.append(Color(0, 0, 0, 0))
					quanti.append(0)
					(gruppi[k] as Array).append(preso)
				gn[preso] += nn[j]
				gc[preso] += c
				quanti[preso] += 1
				punto[j] = preso
			for g in gn.size():
				gn[g] = gn[g].normalized()
				gc[g] = gc[g] / quanti[g]
			for giro in giri:
				var sn := gn.duplicate()
				var sc := gc.duplicate()
				var peso: Array[float] = []
				peso.resize(gn.size())
				peso.fill(1.0)
				for i in range(0, idx.size(), 3):
					for q in 3:
						var x := punto[idx[i + q]]
						var y := punto[idx[i + (q + 1) % 3]]
						if x != y and gn[x].dot(gn[y]) > 0.35 and _simili(gc[x], gc[y]):
							sn[x] += gn[y] * 0.5
							sn[y] += gn[x] * 0.5
							sc[x] += gc[y] * 0.5
							sc[y] += gc[x] * 0.5
							peso[x] += 0.5
							peso[y] += 0.5
				for g in gn.size():
					gn[g] = (sn[g] as Vector3).normalized()
					gc[g] = (sc[g] as Color) / peso[g]
			for j in v.size():
				nn[j] = gn[punto[j]]
				if not col.is_empty():
					col[j] = gc[punto[j]]
			if not col.is_empty():
				a[Mesh.ARRAY_COLOR] = col
		a[Mesh.ARRAY_NORMAL] = nn
		a[Mesh.ARRAY_TANGENT] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(s, me.surface_get_material(s))
	return out


## stessa materia? La pietra chiara e quella scura si sfumano fra loro, la pietra con la ruggine o i denti no
static func _simili(a: Color, b: Color) -> bool:
	var ma := maxf(a.r, maxf(a.g, a.b)) + 0.02
	var mb := maxf(b.r, maxf(b.g, b.b)) + 0.02
	return absf(a.r / ma - b.r / mb) + absf(a.b / ma - b.b / mb) < 0.32 and absf(ma - mb) < 0.35


static func coppia(m, file: String) -> void:
	if not OS.get_cmdline_user_args().has("--celcoppia"):
		return
	var era := Engine.time_scale
	Engine.time_scale = 0.0
	for on: bool in [false, true]:
		metti(m, on)
		for i in 2:
			await m.get_tree().process_frame
		await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png("user://celc_%s_%d.png" % [file, int(on)])
	metti(m, false)
	Engine.time_scale = era
	if OS.get_cmdline_user_args().has("--celfine=" + file):      # ci sono le foto che servivano
		m.get_tree().quit()
