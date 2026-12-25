class_name InterniTest
extends RefCounted
## Prova degli interni (--internitest). Per ogni area di --aree=d1,d2,int_house_180_595 (o "tutte"): la carica dal gioco e controlla che
## stanze, boss, nemici, forzieri e uscita siano raggiungibili a piedi con gli arredi al loro posto.
## Con --foto=<nome> salva anche una tavola per area in user://interni/<nome>_<area>.png (una stanza per riquadro, HUD spento).
## Con --stanze=0,3 solo quelle stanze. Non salva la partita.


static func _arg(nome: String, def := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + nome + "="):
			return a.substr(nome.length() + 3)
	return def


static func _frames(m, n: int) -> void:
	for i in n:
		m.player.hp = m.player.max_hp
		await m.get_tree().process_frame


static func aree() -> Array:
	var a := _arg("aree", "d1,d2,d3,d4,d5,d6,dF")
	if a != "tutte":
		return Array(a.split(","))
	var out: Array = []
	for f in DirAccess.get_files_at("res://scenes/aree"):
		var n := f.trim_suffix(".remap")
		if n.ends_with(".tscn") and not n in ["forge.tscn", "d7.tscn"]:
			out.append(n.trim_suffix(".tscn"))
	return out


static func run(m) -> void:
	m.auto_doors = false
	await _frames(m, 20)
	var sk: W3DSkin = m.skin
	var foto := _arg("foto")
	DirAccess.make_dir_recursive_absolute("user://interni")
	var errori := 0
	for nome: String in aree():
		var a := nome.replace("_", "|") if nome.begins_with("int_") else nome
		m.build_area(a)
		m.state = "play"
		m.player.position = m.cell_pos(m.center(m.rooms[0]))
		m.player.cam.reset_smoothing()
		await _frames(m, 6)
		errori += _raggiungibile(m, nome)
		if OS.get_cmdline_user_args().has("--chi"):      # cosa c'e' nella prima stanza (per capire un oggetto visto in foto)
			for n in m.find_children("*", "Node2D", true, false):
				var dv: Vector2 = (n.global_position - m.player.global_position) / 16.0
				if dv.length() < 7.0 and n.get_parent() == m:
					print("CHI ", dv.snapped(Vector2(0.1, 0.1)), " ", n.get("kind") if "kind" in n else n.get_class(), " ", n.name)
			for n in sk.vp.find_children("*", "Node3D", true, false):
				var d3: Vector2 = Vector2(n.global_position.x, n.global_position.z) - m.player.global_position / 16.0
				if d3.length() < 7.0 and n.visible:
					print("CHI 3D ", d3.snapped(Vector2(0.1, 0.1)), " ", n.get_class(), " ", n.name, " di ", n.get_parent().name, " ", (n.get_script() as Script).resource_path if n.get_script() != null else "")
			for q in sk.reg_static:
				if (q[1] as Vector2).distance_to(m.player.position / 16.0) < 7.0:
					print("CHI statico ", q)
		if foto != "":
			await _tavola(m, sk, foto, nome)
	print("INTERNI ESITO=", "OK" if errori == 0 else "ERRORI %d" % errori)
	m.get_tree().quit(0 if errori == 0 else 1)


## a piedi dall'inizio: quante celle libere si toccano, e se ci sono tutte le cose che servono
static func _raggiungibile(m, nome: String) -> int:
	var start: Vector2i = m.exit_cell + Vector2i(0, -1) if nome.begins_with("int_") else m.center(m.rooms[0])
	var visti := {start: true}
	var q: Array = [start]
	var i := 0
	while i < q.size():
		var c: Vector2i = q[i]
		i += 1
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if m.is_floor(n) and not m.block.has(n) and not visti.has(n):
				visti[n] = true
				q.append(n)
	var libere := 0
	for y in Game.MH:
		for x in Game.MW:
			if m.is_floor(Vector2i(x, y)) and not m.block.has(Vector2i(x, y)):
				libere += 1
	var no: Array = []
	for ri in m.rooms.size():
		var r: Rect2i = m.rooms[ri]
		var ok := false
		for c: Vector2i in visti:
			if r.has_point(c):
				ok = true
				break
		if not ok:
			no.append("stanza %d" % ri)
	var tocca := func(c: Vector2i) -> bool:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if visti.has(c + Vector2i(dx, dy)):
					return true
		return false
	for p in m.props:
		if is_instance_valid(p) and p.kind in ["chest", "exit", "portal", "bonfire", "stairs_top", "bed_top"] and not tocca.call(p.cell):
			no.append("%s %s" % [p.kind, p.cell])
	for e in m.enemies:
		if is_instance_valid(e) and not tocca.call(Vector2i((e.position / 16.0).floor())):
			no.append("nemico %s" % e.kind)
	print("INTERNI %s %s celle %d/%d%s" % ["ok     " if no.is_empty() else "ERRORE ", nome, visti.size(), libere, "" if no.is_empty() else " irraggiungibili: " + str(no)])
	return 0 if no.is_empty() else 1


static func _tavola(m, sk: W3DSkin, foto: String, nome: String) -> void:
	var quali: Array = []
	var s := _arg("stanze")
	if s != "":
		for x in s.split(","):
			if int(x) < m.rooms.size():
				quali.append(int(x))
	else:
		quali = range(m.rooms.size())
	for e in m.enemies:
		if is_instance_valid(e):
			e.set_process(false)
			e.set_physics_process(false)
	for ch in m.get_children():
		if ch is CanvasLayer:
			ch.visible = false
	var col := 1 if quali.size() == 1 else (2 if quali.size() <= 4 else 4)
	var w := 1440 if col == 1 else (960 if col == 2 else 640)
	var h := w * 9 / 16
	var righe := ceili(quali.size() / float(col))
	var tav := Image.create(w * col, h * righe, false, Image.FORMAT_RGB8)
	for k in quali.size():
		var r: Rect2i = m.rooms[quali[k]]
		var c: Vector2i = m.center(r)
		for d in 6:      # il primo posto libero vicino al centro
			var t: Vector2i = c + Vector2i(0, d)
			if m.is_floor(t) and not m.block.has(t):
				c = t
				break
		m.player.position = m.cell_pos(c)
		m.player.cam.reset_smoothing()
		await _frames(m, 45)
		await RenderingServer.frame_post_draw
		var im: Image = m.get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(w, h, Image.INTERPOLATE_LANCZOS)
		tav.blit_rect(im, Rect2i(0, 0, w, h), Vector2i((k % col) * w, (k / col) * h))
	tav.save_png("user://interni/%s_%s.png" % [foto, nome])
	print("INTERNI foto ", nome, " stanze ", quali.size())
