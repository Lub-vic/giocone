class_name CutsceneBake
extends RefCounted
## FOTOGRAFIA DELLE CUTSCENE PER L'ANTEPRIMA NELL'EDITOR (5 dic). Avvia una partita vera, fa partire le cutscene del
## mondo aperto (liberazione, entrata nella Radura, rapimento) come le fa partire il gioco e salva:
##  - le ancore che il gioco calcola davvero -> i Marker3D in Anteprima/Ancore di ogni scena di cutscene (CineRegia.PATHS);
##  - il pezzo di mondo attorno (terreno con le colline, villaggio, alberi) -> scenes/anteprima/mondo/<id>.scn;
##  - le figure degli attori costruite dal gioco (eroe, ufo, apparecchio, Kilgore del rituale...) -> scenes/anteprima/attori/.
## Sono solo per l'anteprima: il gioco non li legge. Si rifanno quando il mondo o le figure cambiano.
## Uso: Godot --path godot -- --cutscenebake --ufoshow

const OUT := "res://scenes/anteprima/"
const WORLD_R := 80.0          # celle di mondo attorno alla camera che si salvano
const NO_CURVE := {"curve": 0.0, "fade_a": 100000.0, "fade_b": 200000.0, "near_cut": 0.0}

static var mats := {}          # materiale del gioco -> copia per l'editor (senza curvatura del mondo)


static func run(m) -> void:
	await MissionTest.frames(m, 20)
	m.auto_doors = false
	m.build_area("world")
	m.persist["bosses"]["boss_jailer"] = true
	Story.flags(m)[Story.ESCAPE_INTRO] = true
	Story.flags(m)["inv_shown"] = true
	m.state = "play"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "mondo"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "attori"))
	var sk: W3DSkin = m.skin
	_save_elev(sk)
	# 1. la liberazione: l'eroe nel villaggio
	await MissionTest.go(m, m.cell_pos(m.SEEDS[0] + Vector2i(0, 6)), 120)
	await _bake_cine(m, "liberazione", func(): return sk.start_cine("liberazione"), ["liberazione"])
	# 2. il rapimento: lontano dal villaggio, come nella prova delle missioni
	await MissionTest.go(m, m.cell_pos(m.SEEDS[0] + Vector2i(60, 0)), 200)
	m.state = "play"
	await _bake_cine(m, "ufo", func(): return sk.start_cine("ufo"), ["ufo"])
	# 3. il rituale: le figure (Kilgore, mani, libro) si costruiscono solo durante la scena
	if W3DRitual.start(m, Callable()):
		await MissionTest.frames(m, 30)
		if sk.cine != null:
			for name: String in sk.cine.acts:
				_save_actor(str(sk.cine.cut["actors"].get(name, name)), sk.cine.acts[name])
		if sk.cine != null and sk.cine.active:      # il rituale aspetta le parole dal giocatore: si chiude qui
			sk.cine.finish(false)
			await MissionTest.frames(m, 10)
	else:
		print("BAKE rituale: non parte")
	# 4. la Radura Temporale: come la prova --ufoshow --ufomovie (per ultima: lo scontro resta aperto)
	var spot: Vector2i = Missions.radura_cell(m)
	await MissionTest.go(m, m.cell_pos(spot + Vector2i(-3, 9)), 300)
	m.state = "play"
	await _bake_cine(m, "ufo_entrata", func():
		m._side_scroll_start("temporal_clearing")
		return sk.cine != null and sk.cine.active, ["ufo_entrata", "ufo_uscita"])
	print("BAKE fine")
	m.get_tree().quit()


## fa partire una cutscene, ne salva ancore, figure e mondo mentre si svolge
static func _bake_cine(m, id: String, starter: Callable, scenes: Array) -> void:
	var sk: W3DSkin = m.skin
	if not bool(starter.call()) or sk.cine == null:
		print("BAKE ", id, ": non parte")
		return
	var c: W3DCine = sk.cine
	await m.get_tree().process_frame
	print("BAKE ", id, ": ancore ", c.anchors.keys())
	for sid: String in scenes:
		_write_anchors(sid, c.anchors, "res://scenes/anteprima/mondo/%s.scn" % id)
	for name: String in c.acts:
		_save_actor(str(c.cut["actors"].get(name, name)), c.acts[name])
	var world := Node3D.new()
	world.name = "Mondo_" + id
	var seen := {}
	var t0 := Time.get_ticks_msec()
	var f := 0
	while c.active and Time.get_ticks_msec() - t0 < 90000:
		if f % 12 == 0:
			_grab(sk, world, seen, sk.cam.global_position)
		f += 1
		m.player.hp = m.player.max_hp
		await m.get_tree().process_frame
	_grab(sk, world, seen, sk.cam.global_position)
	world.set_meta("quote", "res://scenes/anteprima/mondo/quote.res")
	world.set_meta("quote_info", Vector4(1.0 / maxf(sk.elev_tw * W3DSkin.ET, 1.0), 1.0 / maxf(sk.elev_th * W3DSkin.ET, 1.0), 1.0, 0.0))
	for ch in world.get_children():
		ch.owner = world
	var packed := PackedScene.new()
	var err := packed.pack(world)
	if err == OK:
		err = ResourceSaver.save(packed, "res://scenes/anteprima/mondo/%s.scn" % id)
	print("BAKE ", id, ": mondo ", world.get_child_count(), " pezzi, ", error_string(err))
	world.free()
	m.state = "play"
	await MissionTest.frames(m, 30)


## la mappa delle quote: lo shader del mondo alza i vertici leggendo questa (anche nell'editor)
static func _save_elev(sk: W3DSkin) -> void:
	if sk.elev_tex != null:
		print("BAKE quote: ", error_string(ResourceSaver.save(sk.elev_tex, OUT + "mondo/quote.res")))


## i pezzi di mondo vicini a "at": i blocchi del terreno (suolo, case, alberi) e gli oggetti fissi
static func _grab(sk: W3DSkin, world: Node3D, seen: Dictionary, at: Vector3) -> void:
	for k in sk.chunks:
		if seen.has(k) or sk.job_keys.has(k):
			continue
		var nd = sk.chunks[k].get("node")
		if not (nd is Node3D) or not is_instance_valid(nd):
			continue
		var pieces: Array = []
		_collect(nd, pieces)
		if pieces.is_empty():
			continue
		var box: AABB = (pieces[0] as GeometryInstance3D).global_transform * (pieces[0] as GeometryInstance3D).get_aabb()
		for p: GeometryInstance3D in pieces:
			box = box.merge(p.global_transform * p.get_aabb())
		var c := box.get_center()
		if Vector2(c.x - at.x, c.z - at.z).length() > WORLD_R + box.size.length() * 0.5:
			continue
		seen[k] = true
		var holder := Node3D.new()
		holder.name = "Blocco_%d_%d" % [k.x, k.y]
		world.add_child(holder)
		for p: GeometryInstance3D in pieces:
			var cp := _copy(p)
			if cp != null:
				holder.add_child(cp)
				cp.owner = world
		holder.owner = world


static func _collect(n: Node, out: Array) -> void:
	if n is Node3D and not (n as Node3D).visible:
		return
	if (n is MeshInstance3D and (n as MeshInstance3D).mesh != null) or (n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null):
		out.append(n)
	for ch in n.get_children():
		_collect(ch, out)


## una copia ferma del pezzo, con il materiale del gioco senza curvatura (la si guarda da ogni lato nell'editor)
static func _copy(p: GeometryInstance3D) -> GeometryInstance3D:
	var cp: GeometryInstance3D
	if p is MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = (p as MeshInstance3D).mesh
		for s in mi.mesh.get_surface_count():
			var sm := (p as MeshInstance3D).get_surface_override_material(s)
			if sm != null:
				mi.set_surface_override_material(s, _mat(sm))
		cp = mi
	else:
		var mm := MultiMeshInstance3D.new()
		mm.multimesh = (p as MultiMeshInstance3D).multimesh
		cp = mm
	cp.material_override = _mat(p.material_override)
	cp.cast_shadow = p.cast_shadow
	cp.transform = p.global_transform
	return cp


static func _mat(m: Material) -> Material:
	if m == null:
		return null
	if mats.has(m):
		return mats[m]
	var out := m
	if m is ShaderMaterial:
		out = m.duplicate()
		for k in NO_CURVE:
			if (out as ShaderMaterial).get_shader_parameter(k) != null:
				(out as ShaderMaterial).set_shader_parameter(k, NO_CURVE[k])
	mats[m] = out
	return out


## la figura di un attore come la costruisce il gioco, salvata una volta per tipo
static func _save_actor(kind: String, n: Node3D) -> void:
	if not is_instance_valid(n) or kind in ["cart", "ufo_scena", "bolla", "anelli", "vortice", "bagliore", "luce", "faro"]:
		return
	var path := OUT + "attori/%s.scn" % kind
	var copy := Node3D.new()
	copy.name = kind
	for ch in n.get_children():
		var d := ch.duplicate()
		if kind == "hero" and d is Node3D:
			(d as Node3D).position = Vector3.ZERO      # la quota del suolo gliela rimette l'anteprima
		copy.add_child(d)
	_fix(copy, copy)
	var pieces: Array = []
	_collect(copy, pieces)
	if pieces.is_empty() and not _has_light(copy):
		copy.free()
		return
	var packed := PackedScene.new()
	var err := packed.pack(copy)
	if err == OK:
		err = ResourceSaver.save(packed, path)
	print("BAKE attore ", kind, ": ", pieces.size(), " pezzi, ", error_string(err))
	copy.free()


static func _has_light(n: Node) -> bool:
	if n is Light3D or n is GPUParticles3D or n is CPUParticles3D:
		return true
	for ch in n.get_children():
		if _has_light(ch):
			return true
	return false


static func _fix(n: Node, root: Node) -> void:
	n.scene_file_path = ""      # le figure disegnate sono scene: senza questo i pezzi si salvano due volte
	if n != root:
		n.owner = root
	if n.get_script() != null:
		n.set_script(null)
	if n is Node3D and (n == root or n.get_parent() == root):      # piu' dentro restano spente le armi che non impugna
		(n as Node3D).visible = true
	if n is GeometryInstance3D:
		var g := n as GeometryInstance3D
		g.material_override = _mat(g.material_override)
		if g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
			for s in (g as MeshInstance3D).mesh.get_surface_count():
				var sm := (g as MeshInstance3D).get_surface_override_material(s)
				if sm != null:
					(g as MeshInstance3D).set_surface_override_material(s, _mat(sm))
	for ch in n.get_children():
		_fix(ch, root)


## le ancore vere nei Marker3D dell'anteprima, e il mondo salvato come scenografia
static func _write_anchors(sid: String, anchors: Dictionary, world_path: String) -> void:
	var path := CineRegia.path_of(sid)
	if not ResourceLoader.exists(path):
		return
	var root: Node = (ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE) as PackedScene).instantiate()
	var prev: Node = root.get_node_or_null(CineRegia.PREVIEW)
	if prev == null:
		root.free()
		return
	prev.set("scenografia", world_path)
	prev.set("terreno", false)
	var group: Node = prev.get_node("Ancore")
	for ch in group.get_children():
		group.remove_child(ch)
		ch.free()
	for name: String in anchors:
		var a: Dictionary = anchors[name]
		var mk := Marker3D.new()
		mk.name = name
		mk.position = a["p"]
		if a.has("fov"):
			mk.rotation = a.get("rot", Vector3.ZERO)
			mk.set_meta("fov", float(a["fov"]))
		else:
			mk.rotation.y = float(a.get("yaw", 0.0))
		mk.gizmo_extents = 0.6
		group.add_child(mk)
		mk.owner = root
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, path)
	print("BAKE ancore ", sid, ": ", anchors.size(), " ", error_string(err))
	root.free()
