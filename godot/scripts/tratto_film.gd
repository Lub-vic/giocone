extends SceneTree
## Video del tratto: godot --path godot --resolution 1920x1080 --fixed-fps 24 --script res://scripts/tratto_film.gd
## Fotogrammi in user://tratto_film, poi ffmpeg. Quattro parti da 5 secondi (com'e' adesso e i tre stili): figure in cammino, poi i volti da vicino.
const STILI := [0, 6, 7, 8]
const TITOLI := ["ADESSO", "BOZZA A TEMPERA", "BOZZA INCISA", "BOZZA NUDA"]
const CAMMINO := ["contadino", "strega", "zombi", "ghoul", "scheletro", "ogre"]
const VOLTI := ["zombi", "ghoul", "contadino"]
var vp: SubViewport
var cam: Camera3D
var tr: Tratto


func _initialize() -> void:
	_run.call_deferred()


func _fila(nomi: Array, passo: float, z: float) -> Array:
	var out := []
	for i in nomi.size():
		var f := (load("res://scenes/personaggi/inquieti/%s.tscn" % nomi[i]) as PackedScene).instantiate() as Node3D
		vp.add_child(f)
		f.position = Vector3((i - (nomi.size() - 1) * 0.5) * passo, 0, z)
		f.rotation.y = 0.4
		tr.vesti(f)
		tr.schizza(f)
		out.append(f)
	return out


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	RenderingServer.global_shader_parameter_set("disegno_inquieto", 1.0)
	vp = SubViewport.new()
	vp.size = Vector2i(1920, 1080)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.075, 0.085, 0.12)
	vp.add_child(env)
	cam = Camera3D.new()
	cam.fov = 24
	vp.add_child(cam)
	cam.current = true
	DirAccess.make_dir_recursive_absolute("user://tratto_film")
	var foto := TextureRect.new()
	foto.texture = vp.get_texture()
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(foto)
	var lb := Label.new()
	lb.position = Vector2(60, 980)
	lb.add_theme_font_size_override("font_size", 40)
	vp.add_child(lb)
	tr = Tratto.new()
	tr.monta(vp, cam)
	tr.scatti = 12.0      # i tratti seguono le mosse, che vanno a 12 scatti
	var fila := _fila(CAMMINO, 1.4, 0.0)
	var volti := _fila(VOLTI, 0.85, -40.0)
	for f: Node in fila + volti:
		var ap := f.find_children("*", "AnimationPlayer", true, false)
		if not ap.is_empty():
			var a := ap[0] as AnimationPlayer
			for nm in (["cammina", "fermo"] if f in fila else ["fermo"]):
				if a.has_animation(nm):
					a.get_animation(nm).loop_mode = Animation.LOOP_LINEAR
					a.play(nm)
					break
	await process_frame
	for i in volti.size():
		var t := volti[i].find_child("Testa", true, false) as Node3D
		volti[i].position += Vector3((i - 1) * 0.95 + 0.12, 1.3, -40.0) - t.global_position
	for k in STILI.size():
		tr.stile = STILI[k]
		lb.text = TITOLI[k]
		_mostra(fila, volti)
		for n in 60:
			for f: Node3D in fila:
				f.rotation.y = 0.75 - n * 0.018
			cam.position = Vector3(0, 1.15, 9.7 - n * 0.012)
			cam.look_at(Vector3(0, 0.95, 0))
			await _foto()
		_mostra(volti, fila)
		for n in 60:
			for f: Node3D in volti:
				f.rotation.y = 0.55 - n * 0.012
			cam.position = Vector3(0, 1.4, -40.0 + 3.5 - n * 0.008)
			cam.look_at(Vector3(0, 1.18, -40))
			await _foto()
	print("FILM OK")
	quit()


func _mostra(si: Array, no: Array) -> void:
	for f: Node3D in si:
		f.visible = true
	for f: Node3D in no:
		f.visible = false


var _n := 0


func _foto() -> void:
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_jpg("user://tratto_film/%04d.jpg" % _n, 0.95)
	_n += 1
	await process_frame
