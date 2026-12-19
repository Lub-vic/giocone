extends SceneTree
## crea scenes/torre/arrivo.tscn (rilanciarlo cancella i ritocchi fatti in Godot):
##   Godot --headless --path godot --script res://scripts/torre_costruisci.gd
## L'ARRIVO AL CAMPANILE ALTO: l'origine e' il centro della torre (a terra), la porta guarda a sud (+Z). La torre e il cielo
## sono quelli del mondo vero: qui ci sono solo la camera, il lampo e il nero. Camera e schermo sono tracce di "Regia".

const DURATA := 11.5

var radice: Node3D
var anim := Animation.new()
var chiavi := {}


func _initialize() -> void:
	_run.call_deferred()


func _metti(n: Node, padre: Node, nome: String) -> Node:
	n.name = nome
	padre.add_child(n, true)
	n.owner = radice
	return n


func _k(nodo: Node, prop: String, t: float, v: Variant) -> void:
	var path := "%s:%s" % [radice.get_path_to(nodo), prop]
	if not chiavi.has(path):
		chiavi[path] = []
	(chiavi[path] as Array).append([t, v])


## il cielo, la luna e il mondo attorno, per l'editor e per F6 (in gioco si tolgono: ci sono il mondo vero e la torre vera)
func _anteprima() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("1c1b24")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("8a8698")
	e.ambient_light_energy = 0.7
	e.fog_enabled = true
	e.fog_light_color = Color("23222d")
	e.fog_density = 0.012
	we.environment = e
	_metti(we, radice, "Cielo")
	var sole := DirectionalLight3D.new()
	sole.light_energy = 0.7
	_metti(sole, radice, "Luna")
	sole.rotation = Vector3(-0.8, 0.5, 0)
	var vista := VistaMondo.new()
	vista.raggio_blocchi = 2
	vista.nomi = false
	_metti(vista, radice, "Anteprima")
	# il campanile non e nei blocchi cotti: qui lo si ricostruisce solo per guardarlo (la stessa funzione del mondo)
	var b := W3DBuilder.new()
	W3DLandmarks._torre(b, Vector2(-4.5, -4.5), [], [])
	var mi := MeshInstance3D.new()
	mi.mesh = b.mesh()
	var mt := StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mt.roughness = 1.0
	mi.material_override = mt
	_metti(mi, radice, "AnteprimaTorre")

func _run() -> void:
	radice = Node3D.new()
	radice.name = "Arrivo"
	radice.set_script(load("res://scripts/torre_cine.gd"))
	# [da, a, posizione e mira all'inizio, fov, posizione e mira alla fine, fov]
	var scatti := [
		[0.0, 3.4, Vector3(4.0, 1.3, 11.0), Vector3(0, 2.0, 3.0), 58.0, Vector3(1.6, 1.4, 8.0), Vector3(0, 2.2, 3.0), 56.0],
		[3.4, 7.2, Vector3(2.6, 1.0, 6.4), Vector3(0, 3.0, 3.0), 68.0, Vector3(3.2, 1.2, 7.0), Vector3(0, 30.0, 0.0), 74.0],
		[7.2, 11.5, Vector3(4.5, 15.0, 9.0), Vector3(0, 30.0, 0.0), 66.0, Vector3(3.4, 24.0, 6.4), Vector3(0, 36.0, 0.0), 60.0],
	]
	var cam: Camera3D = _metti(Camera3D.new(), radice, "Camera")
	for s: Array in scatti:
		for fine in 2:
			var t: float = s[1] - 0.01 if fine == 1 else s[0]
			var p: Vector3 = s[5] if fine == 1 else s[2]
			var mira: Vector3 = s[6] if fine == 1 else s[3]
			_k(cam, "position", t, p)
			_k(cam, "rotation", t, Transform3D(Basis.IDENTITY, p).looking_at(mira, Vector3.UP).basis.get_euler())
			_k(cam, "fov", t, s[7] if fine == 1 else s[4])
	cam.position = scatti[0][2]
	cam.look_at(scatti[0][3])
	_anteprima()
	var schermo: CanvasLayer = _metti(CanvasLayer.new(), radice, "Schermo")
	for v: Array in [["Lampo", Color(0.85, 0.92, 1.0)], ["Nero", Color.BLACK]]:
		var r := ColorRect.new()
		r.color = v[1]
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_metti(r, schermo, v[0] + "Schermo")
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		r.modulate.a = 0.0
	var nero := schermo.get_node("NeroSchermo")
	for s: Array in [[0.0, 1.0], [0.6, 0.0], [10.6, 0.0], [11.4, 1.0]]:
		_k(nero, "modulate:a", s[0], s[1])
	var lampo := schermo.get_node("LampoSchermo")
	for s: Array in [[0.0, 0.0], [5.4, 0.0], [5.44, 0.55], [5.9, 0.0], [8.6, 0.0], [8.64, 0.85], [9.3, 0.0]]:
		_k(lampo, "modulate:a", s[0], s[1])

	anim.length = DURATA
	for path: String in chiavi:
		var t := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(t, NodePath(path))
		anim.value_track_set_update_mode(t, Animation.UPDATE_CONTINUOUS)
		for k: Array in chiavi[path]:
			anim.track_insert_key(t, k[0], k[1])
	var met := anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(met, NodePath("."))
	for s: Array in [[5.4, "zap"], [8.6, "zap"]]:
		anim.track_insert_key(met, s[0], {"method": &"suono", "args": [s[1]]})
	var lib := AnimationLibrary.new()
	lib.add_animation("arrivo", anim)
	var regia: AnimationPlayer = _metti(AnimationPlayer.new(), radice, "Regia")
	regia.add_animation_library("", lib)

	# nel mondo vero la torre sta a ovest della cattedrale: centro (378.5, 557.5) meno lo scarto del mondo (179.07, 600.39)
	radice.position = Vector3(199.43, 0.0, -42.89)

	var ps := PackedScene.new()
	ps.pack(radice)
	DirAccess.make_dir_recursive_absolute("res://scenes/torre")
	print("TORRE ", ResourceSaver.save(ps, "res://scenes/torre/arrivo.tscn"))
	quit()
