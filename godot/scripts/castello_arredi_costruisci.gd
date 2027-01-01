extends SceneTree
## Salva gli arredi di Castel Malora della grafica nuova (CastelloInciso) in scenes/oggetti_nuovi/. ATTENZIONE: sovrascrive.
##   Godot --headless --path godot --script res://scripts/castello_arredi_costruisci.gd [-- tipo ...]


func _init() -> void:
	var arg := Array(OS.get_cmdline_user_args())
	var somma := 0
	for tipo: String in (arg if arg.size() > 0 else CastelloPezzi.NUOVI):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/oggetti_nuovi/" + tipo))
		var i := 0
		for path: String in OggettiScene.varianti(tipo) + (["res://scenes/oggetti/scritta_dorme/scritta_dorme_1_en.tscn"] if tipo == "scritta_dorme" else []):      # le scritte anche in inglese
			var o := CastelloInciso.new()
			var r := RandomNumberGenerator.new()
			var seme := hash(tipo) % 100000 + i * 101      # lo stesso di interni_rifai.gd: stesse varianti
			r.seed = seme
			o.rn.seed = seme
			o.pietre = tipo in CastelloInciso.DI_PIETRA
			i += 1
			InterniPezzi._luci = []
			Callable(CastelloPezzi, "_" + tipo).callv([o, r, W3DEighties.INGLESE["DORME"]] if path.ends_with("_en.tscn") else [o, r])
			var mt := o.mats()
			var c := o.c
			var piatto := tipo in CastelloPezzi.PIATTI
			if piatto:
				for q in range(3, mt.size(), 4):
					mt[q] = 8.0
			for q in range(0, o.v.size(), 3):      # il piede e' piu' sporco: polvere, umido, il segno dello straccio
				var ce := (o.v[q] + o.v[q + 1] + o.v[q + 2]) / 3.0
				var f := (1.0 if piatto else lerpf(0.70, 1.0, smoothstep(0.0, 0.55, ce.y))) * (0.93 + 0.14 * InterniStile.nz(ce.x * 5.0 + 9.0, ce.z * 5.0 + ce.y * 4.0, 3))
				for z in 3:
					if c[q + z].a > 0.99:
						c[q + z] = CastelloInciso.k(c[q + z], f)
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = o.v
			a[Mesh.ARRAY_COLOR] = c
			a[Mesh.ARRAY_CUSTOM0] = mt
			var no := PackedVector3Array()
			no.resize(o.v.size())
			for q in range(0, o.v.size(), 3):
				var n := (o.v[q + 2] - o.v[q]).cross(o.v[q + 1] - o.v[q]).normalized()
				for z in 3:
					no[q + z] = n
			a[Mesh.ARRAY_NORMAL] = no
			var me := ArrayMesh.new()
			me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
			var root := Node3D.new()
			root.name = tipo.to_pascal_case()
			var mi := MeshInstance3D.new()
			mi.name = "Arredo"
			var fm := path.replace("scenes/oggetti/", "scenes/oggetti_nuovi/").replace(".tscn", ".res")      # la forma a parte, in binario: il castello si apre tre volte piu' in fretta
			ResourceSaver.save(me, fm, ResourceSaver.FLAG_COMPRESS)
			mi.mesh = ResourceLoader.load(fm, "", ResourceLoader.CACHE_MODE_REPLACE)
			var sm := StandardMaterial3D.new()
			sm.vertex_color_use_as_albedo = true
			mi.material_override = sm
			root.add_child(mi)
			mi.owner = root
			var ps := PackedScene.new()
			ps.pack(root)
			var err := ResourceSaver.save(ps, path.replace("scenes/oggetti/", "scenes/oggetti_nuovi/"))
			somma += o.v.size()
			print("CASTELLO %s_%d vertici %d err=%d" % [tipo, i, o.v.size(), err])
			root.free()
	print("CASTELLO in tutto ", somma)
	quit()
