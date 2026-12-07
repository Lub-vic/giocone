extends SceneTree
## crea scenes/rampino/cutscene.tscn (rilanciarlo cancella i ritocchi fatti in Godot)
## coordinate: attorno al centro del fienile, col timpano verso +z

var radice: Node3D
var anim := Animation.new()


func _initialize() -> void:
	_run.call_deferred()


func _metti(n: Node, padre: Node, nome: String) -> Node:
	n.name = nome
	padre.add_child(n)
	n.owner = radice
	return n


func _figura(tipo: String, padre: Node, nome: String, p: Vector3, guarda: Vector3, k := 0.85) -> Node3D:
	var n: Node3D = (load("res://scenes/personaggi/%s.tscn" % tipo) as PackedScene).instantiate()
	_metti(n, padre, nome)
	n.scale = Vector3.ONE * k
	n.position = p
	n.rotation.y = atan2(guarda.x - p.x, guarda.z - p.z)
	return n


## chiavi [[tempo, valore], ...]; con "scatto" il valore salta senza passaggi intermedi
func _traccia(percorso: String, chiavi: Array, scatto := false) -> void:
	var t := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(t, NodePath(percorso))
	anim.value_track_set_update_mode(t, Animation.UPDATE_DISCRETE if scatto else Animation.UPDATE_CONTINUOUS)
	for k: Array in chiavi:
		anim.track_insert_key(t, k[0], k[1])


func _luce(nome: String, p: Vector3, col: Color, forza: float, raggio: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = forza
	l.omni_range = raggio
	_metti(l, radice, nome)
	l.position = p


func _run() -> void:
	radice = Node3D.new()
	radice.name = "Rampino"
	root.add_child(radice)
	radice.set_script(load("res://scripts/rampino_cine.gd"))
	radice.set_process(false)
	# l'angolo del fienile nel mondo quando la scena e' stata composta: se cambia, la scena gira con lui
	radice.set_meta("yaw", -1.52134)

	var giu := Vector3(0, 0, 9)
	var tetto := Vector3(0.2, 5.5, 2.6)
	var orda: Node3D = _metti(Node3D.new(), radice, "Orda")
	var tipi := ["zombi", "ghoul", "goblin", "scheletro", "zombi", "bestia", "goblin", "scheletro", "zombi", "ghoul", "zombi"]
	var nomi: Array = []
	for i in tipi.size():
		var a := i * TAU / tipi.size() + 0.2
		if absf(angle_difference(a, 1.05)) < 0.75:
			continue
		var r := 2.1 + 0.63 * (i % 3)
		var p := giu + Vector3(cos(a) * r, 0, sin(a) * r)
		var nome := "Nemico%d" % i
		_figura(tipi[i], orda, nome, p, giu)
		nomi.append([nome, p])

	var eroe: Node3D = _metti(Node3D.new(), radice, "Eroe")
	_figura("eroe", eroe, "Corpo", Vector3.ZERO, Vector3(0, 0, 1), 1.0)
	var figura := _figura("monaco", radice, "Figura", tetto, giu, 1.0)

	var capo: Marker3D = _metti(Marker3D.new(), radice, "Capo")
	capo.position = tetto + Vector3(0.25, 1.0, 0.35)
	_metti(Marker3D.new(), radice, "Punta")
	var filo := CylinderMesh.new()
	filo.top_radius = 0.035
	filo.bottom_radius = 0.035
	filo.height = 1.0
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Color(0.75, 0.66, 0.45)
	var corda := MeshInstance3D.new()
	corda.mesh = filo
	corda.material_override = mt
	_metti(corda, radice, "Corda")

	_luce("LuceCalda", Vector3(1.5, 3.0, 11.0), Color(1.0, 0.62, 0.3), 0.7, 6.0)
	_luce("LuceLuna", Vector3(-3.0, 8.0, 2.0), Color(0.55, 0.7, 1.0), 3.0, 9.0)
	_luce("LuceEroe", giu + Vector3(0.4, 2.2, 0.8), Color(0.6, 0.72, 1.0), 2.6, 3.2)

	var cam: Camera3D = _metti(Camera3D.new(), radice, "Camera")
	var schermo: CanvasLayer = _metti(CanvasLayer.new(), radice, "Schermo")
	schermo.layer = 90
	for i in 2:
		var barra := ColorRect.new()
		barra.color = Color.BLACK
		_metti(barra, schermo, "Barra%d" % i)
		barra.set_anchors_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE)
		barra.anchor_left = 0.0
		barra.anchor_right = 1.0
		barra.offset_left = 0.0
		barra.offset_right = 0.0
		barra.offset_top = 0.0 if i == 0 else -64.0
		barra.offset_bottom = 64.0 if i == 0 else 0.0
	var nero := ColorRect.new()
	nero.color = Color.BLACK
	_metti(nero, schermo, "Nero")
	nero.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# ---- la regia (12 secondi)
	anim.length = 12.0
	_traccia("Schermo/Nero:modulate:a", [[0.0, 1.0], [0.6, 0.0], [6.1, 0.0], [10.9, 0.0], [11.7, 1.0]])

	# camera: stretta su chi sta per cadere, poi larga per il lancio, poi dal basso sul tetto
	var stacchi := [
		[0.0, Vector3(3.4, 3.4, 15.0), Vector3(0, 0.8, 9), 40.0],
		[2.99, Vector3(2.3, 2.5, 13.0), Vector3(0, 0.7, 9), 38.0],
		[3.0, Vector3(5.0, 5.2, 18.0), Vector3(0, 2.8, 7), 46.0],
		[4.4, Vector3(5.0, 5.2, 18.0), Vector3(0, 3.2, 7), 46.0],
		[6.09, Vector3(5.0, 5.0, 17.0), Vector3(0, 4.6, 5), 46.0],
		[6.1, Vector3(3.4, 3.4, 11.5), Vector3(0.6, 6.1, 2.6), 36.0],
		[12.0, Vector3(2.7, 3.4, 10.6), Vector3(0.5, 6.2, 2.6), 33.0],
	]
	var dove: Array = []
	var verso: Array = []
	var campo: Array = []
	for s: Array in stacchi:
		dove.append([s[0], s[1]])
		verso.append([s[0], Transform3D(Basis.IDENTITY, s[1]).looking_at(s[2], Vector3.UP).basis.get_euler()])
		campo.append([s[0], s[3]])
	_traccia("Camera:position", dove)
	_traccia("Camera:rotation", verso)
	_traccia("Camera:fov", campo)
	cam.position = stacchi[0][1]
	cam.rotation = verso[0][1]
	cam.fov = stacchi[0][3]

	# l'orda stringe, poi si accalca dove l'eroe non c'e' piu'
	for v: Array in nomi:
		var p: Vector3 = v[1]
		var chiavi := [[0.0, p.lerp(giu, -0.35)], [3.0, p], [4.4, p.lerp(giu, 0.12)], [6.0, p.lerp(giu, 0.55)]]
		_traccia("Orda/%s:position" % v[0], chiavi)

	# l'eroe: in ginocchio, agganciato, strappato via, posato sul tetto
	var sul_tetto := tetto + Vector3(1.1, -0.75, 0.15)
	_traccia("Eroe:position", [[0.0, giu], [4.4, giu], [4.8, Vector3(0, 1.9, 8.4)], [5.3, Vector3(0.1, 4.4, 6.6)], [5.7, Vector3(0.6, 6.0, 4.3)], [6.09, sul_tetto]])
	_traccia("Eroe:scale", [[0.0, Vector3(0.85, 0.85, 0.85)], [1.4, Vector3(0.85, 0.85, 0.85)], [2.2, Vector3(0.85, 0.58, 0.85)],
		[4.3, Vector3(0.85, 0.58, 0.85)], [4.7, Vector3(0.85, 0.9, 0.85)], [6.1, Vector3(0.85, 0.6, 0.85)]])
	_traccia("Eroe:rotation", [[0.0, Vector3(0, 0.55, 0)], [1.4, Vector3(0, 0.55, 0)], [2.2, Vector3(0.22, 0.55, 0)],
		[4.3, Vector3(0.22, 0.55, 0)], [4.8, Vector3(-0.45, 0.4, 0.3)], [5.7, Vector3(-0.25, 0.2, -0.15)], [6.1, Vector3(0.25, -0.9, 0)]])
	_traccia("LuceEroe:position", [[0.0, giu + Vector3(0.4, 2.2, 0.8)], [4.4, giu + Vector3(0.4, 2.2, 0.8)], [5.7, Vector3(1.0, 7.0, 4.8)]])

	# la figura compare sul colmo, lancia, guarda altrove e non c'e' piu'
	_traccia("Figura:visible", [[0.0, false], [3.0, true], [9.4, false]], true)
	_traccia("Figura:rotation", [[0.0, figura.rotation], [6.1, figura.rotation], [7.6, figura.rotation], [8.6, Vector3(0, 0.5, 0)]])
	var mano: Vector3 = capo.position
	_traccia("Punta:position", [[0.0, mano], [3.45, mano], [3.9, giu + Vector3(0, 0.8, 0)], [4.4, giu + Vector3(0, 0.8, 0)],
		[4.8, Vector3(0, 2.8, 8.4)], [5.3, Vector3(0.1, 5.2, 6.6)], [5.7, Vector3(0.6, 6.6, 4.3)]])
	_traccia("Corda:visible", [[0.0, false], [3.45, true], [6.1, false]], true)

	var met := anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(met, NodePath("."))
	for s: Array in [[1.5, "hurt"], [3.45, "shot"], [3.9, "hit"], [4.4, "roll"], [9.4, "page"]]:
		anim.track_insert_key(met, s[0], {"method": &"suono", "args": [s[1]]})

	var lib := AnimationLibrary.new()
	lib.add_animation("salvataggio", anim)
	var regia: AnimationPlayer = _metti(AnimationPlayer.new(), radice, "Regia")
	regia.add_animation_library("", lib)

	var ps := PackedScene.new()
	ps.pack(radice)
	DirAccess.make_dir_recursive_absolute("res://scenes/rampino")
	print("RAMPINO ", ResourceSaver.save(ps, "res://scenes/rampino/cutscene.tscn"))
	quit()
