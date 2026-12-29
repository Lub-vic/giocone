extends SceneTree
## Costruisce coperture e dettagli gotici della grafica nuova (TettiFuori, DettagliGotici) in scenes/oggetti_nuovi/. ATTENZIONE: sovrascrive.
##   Godot --headless --path godot --script res://scripts/tetti_fuori_costruisci.gd [-- tipo ...]


func _init() -> void:
	var arg := OS.get_cmdline_user_args()
	for tipo: String in (Array(arg) if arg.size() > 0 else TettiFuori.TIPI + DettagliGotici.TIPI + ["cattedrale", "campanile_alto"] + RovineGotiche.ROVINE + ArrediGotici.ARREDI + ArrediFuori.FUORI):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/oggetti_nuovi/" + tipo))
		var i := 0
		for path: String in (OggettiScene.varianti(tipo) if tipo != "campanile_alto" else ["res://scenes/oggetti/campanile_alto/campanile_alto_1.tscn"]):
			i += 1
			var root0 := (load(path) as PackedScene).instantiate() as Node3D if tipo != "campanile_alto" else Node3D.new()
			var root := Node3D.new()
			root.name = "Tettoia"
			var tot := 0
			var pezzi := TettiFuori.costruisci(tipo, root0, hash(tipo) + i * 53) if tipo in TettiFuori.TIPI else {}
			if tipo in ["cattedrale", "campanile_alto"]:
				pezzi = CattedraleNuova.costruisci(tipo, 77, _aperture(root0))
			if tipo in RovineGotiche.ROVINE:
				pezzi = RovineGotiche.rovina(tipo, 77 + i * 31, root0.get_meta("cols", []))
			if tipo in ArrediFuori.FUORI:
				pezzi = ArrediFuori.oggetto(tipo, 77 + i * 31 + hash(tipo) % 1000, i)
				if not ArrediFuori.posati.is_empty():
					root.set_meta("corvi", ArrediFuori.posati)
			elif tipo in ArrediGotici.ARREDI:
				pezzi = ArrediGotici.arredo(tipo, 77 + i * 31 + hash(tipo) % 1000, i)
			else:
				pezzi.merge(DettagliGotici.fai(tipo, root0, hash(tipo) + i * 71))
			for nome: String in pezzi:
				var b: RefCounted = pezzi[nome][0]
				_sfoltisci(b, -0.25 if nome == "Copertura" else -0.90)
				var mt := PackedFloat32Array()
				mt.resize((b.v as PackedVector3Array).size() * 4)
				for q in range(3, mt.size(), 4):
					mt[q] = pezzi[nome][1]
					if pezzi[nome][1] in [9.0, 25.0]:      # legno e paglia: la vena, tenue, corre lungo la falda
						mt[q] = pezzi[nome][1] + 1.0
						for z in 3:
							mt[q - 3 + z] = b.tg[q - 3 + z]
				var a := []
				a.resize(Mesh.ARRAY_MAX)
				a[Mesh.ARRAY_VERTEX] = b.v
				a[Mesh.ARRAY_NORMAL] = b.n
				a[Mesh.ARRAY_COLOR] = b.c
				a[Mesh.ARRAY_CUSTOM0] = mt
				var me := ArrayMesh.new()
				me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
				var mi := MeshInstance3D.new()
				mi.name = nome
				mi.mesh = me
				mi.material_override = _materiale(root0)
				root.add_child(mi)
				mi.owner = root
				tot += mt.size() / 4
			if tipo == "cappella":
				var cu := TettiFuori.cuspide(root0.get_node("Tetto2"))
				root.add_child(cu)
				cu.owner = root
			var ps := PackedScene.new()
			ps.pack(root)
			var err := ResourceSaver.save(ps, path.replace("scenes/oggetti/", "scenes/oggetti_nuovi/"))
			print("TETTI %s_%d vertici %d err=%d" % [tipo, i, tot, err])
			root0.free()
			root.free()
	quit()


func _materiale(n: Node) -> Material:
	for c in n.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).material_override != null:
			return (c as MeshInstance3D).material_override
	return null


## via le facce che guardano in giu': il gioco si vede dall'alto, e sotto le scandole c'e' il tavolato
func _sfoltisci(b: RefCounted, soglia: float) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var tg := PackedFloat32Array()
	for i in range(0, b.v.size(), 3):
		if (b.n[i] as Vector3).y < soglia:
			continue
		for k in range(i, i + 3):
			v.append(b.v[k])
			n.append(b.n[k])
			c.append(b.c[k])
			for z in 4:
				tg.append(b.tg[k * 4 + z])
	b.v = v
	b.n = n
	b.c = c
	b.tg = tg


## le celle del transetto, dalle collisioni della cattedrale di sempre: dove i fianchi si interrompono
func _aperture(root0: Node3D) -> Array:
	var out: Array = [{}, {}]
	for lato in 2:
		var piene := {}
		for q: Array in root0.get_meta("cols", []):
			if q[0] == "b" and (q[2] as Vector2).x < 0.6 and absf((q[1] as Vector2).x - (0.5 if lato == 0 else 12.5)) < 0.1:
				for z in range(roundi(q[1].y - q[2].y), roundi(q[1].y + q[2].y)):
					piene[z] = true
		for z in range(1, 16):
			if not piene.is_empty() and not piene.has(z):
				out[lato][z] = true
	print("TETTI transetto ", out)
	return out
