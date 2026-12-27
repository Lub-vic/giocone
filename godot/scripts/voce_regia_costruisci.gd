extends SceneTree
## Scrive scenes/voce/cutscene.tscn una volta sola; poi comanda la scena (-- rifai cancella i ritocchi fatti in Godot).

const FILE := "res://scenes/voce/cutscene.tscn"
var radice: Node3D
var lib := AnimationLibrary.new()


func _initialize() -> void:
	if FileAccess.file_exists(FILE) and not OS.get_cmdline_user_args().has("rifai"):
		print("REGIA VOCE c'e' gia'")
		quit()
		return
	radice = Node3D.new()
	radice.name = "CutsceneVoce"
	radice.set_script(load("res://scripts/voce_cutscene.gd"))
	_metti((load("res://scenes/aree/voce.tscn") as PackedScene).instantiate(), "Mondo")
	for n in ["Ombra", "Kilgore"]:
		var f: Node3D = (load("res://scenes/personaggi/eroe.tscn") as PackedScene).instantiate()
		f.scale = Vector3.ONE * W3DSkin.DISEGNO_SCALA
		_metti(f, n)
	(radice.get_node("Kilgore") as Node3D).position = _punto("Risveglio")
	(radice.get_node("Ombra") as Node3D).position = Vector3(14.6, 0, 20.7)
	_metti(Camera3D.new(), "Camera")
	var ap := AnimationPlayer.new()
	_metti(ap, "Regia")
	_risveglio()
	_passaggio()
	_saluto()
	ap.add_animation_library("", lib)
	var ps := PackedScene.new()
	ps.pack(radice)
	print("REGIA VOCE scritta ", error_string(ResourceSaver.save(ps, FILE)))
	radice.free()
	quit()


func _metti(n: Node, nome: String) -> void:
	n.name = nome
	radice.add_child(n)
	n.owner = radice


func _punto(nome: String) -> Vector3:
	return (radice.get_node("Mondo/Voce/" + nome) as Node3D).position


func _t(an: Animation, dove: String, chiavi: Array, secco := false) -> void:
	var tr := an.add_track(Animation.TYPE_VALUE)
	an.track_set_path(tr, NodePath(dove))
	an.track_set_interpolation_type(tr, Animation.INTERPOLATION_NEAREST if secco else Animation.INTERPOLATION_LINEAR)
	if secco:
		an.value_track_set_update_mode(tr, Animation.UPDATE_DISCRETE)
	for k: Array in chiavi:
		an.track_insert_key(tr, k[0], k[1], k[2] if k.size() > 2 else 1.0)


## [secondi, occhio, mira, fov]
func _camera(an: Animation, viste: Array) -> void:
	var p: Array = []
	var r: Array = []
	var f: Array = []
	var prima := 0.0
	for v: Array in viste:
		var e := Basis.looking_at((v[2] as Vector3) - (v[1] as Vector3)).get_euler()
		if not r.is_empty():
			e.y = prima + wrapf(e.y - prima, -PI, PI)
		prima = e.y
		p.append([v[0], v[1], -1.6])      # parte e arriva piano
		r.append([v[0], e, -1.6])
		f.append([v[0], v[3], -1.6])
	_t(an, "Camera:position", p)
	_t(an, "Camera:rotation", r)
	_t(an, "Camera:fov", f)


func _risveglio() -> void:
	var an := Animation.new()
	an.length = 9.8
	var o := _punto("Risveglio")
	_camera(an, [[0.0, o + Vector3(0.9, 0.28, 0.35), Vector3(14.5, 1.5, 20.7), 66.0], [4.6, o + Vector3(0.9, 0.5, 0.5), Vector3(14.5, 1.15, 20.7), 60.0], [7.6, o + Vector3(0.9, 0.6, 0.5), Vector3(15.8, 1.15, 20.7), 60.0]])
	_t(an, ".:nero", [[0.0, 1.0], [1.6, 1.0, -1.6], [3.6, 0.0]])
	_t(an, ".:camera_peso", [[0.0, 1.0], [6.0, 1.0, -1.8], [9.2, 0.0]])
	_t(an, ".:sdraiato", [[0.0, 1.0], [7.4, 1.0], [9.0, 0.0]])
	_t(an, ".:testo", [[0.0, ""], [3.4, "KILGORE..."], [5.8, ""]], true)
	_t(an, "Ombra:visible", [[0.0, false], [2.0, true], [8.4, false]], true)
	_t(an, "Ombra:position", [[0.0, Vector3(14.6, 0, 20.7)], [4.6, Vector3(14.6, 0, 20.7), -1.6], [7.6, Vector3(17.5, 0, 20.7)]])
	_t(an, "Ombra:rotation", [[0.0, Vector3.ZERO], [4.6, Vector3(0, -PI * 0.5, 0)]], true)
	_t(an, ".:ombra_mossa", [[0.0, "fermo"], [4.6, "cammina"], [7.6, "fermo"]], true)
	lib.add_animation("risveglio", an)


## la stessa inquadratura dell'inizio, vista dall'altra parte: adesso l'ombra e' lui
func _passaggio() -> void:
	var an := Animation.new()
	an.length = 8.6
	var o := _punto("Risveglio")
	var qui := _punto("RisveglioAccanto")
	var mira := Vector3(o.x + 1.1, 0.3, o.z)
	_camera(an, [[0.0, Vector3(qui.x - 0.9, 2.6, qui.z + 3.0), mira, 50.0], [3.2, Vector3(qui.x - 0.9, 2.6, qui.z + 3.0), mira, 50.0], [6.6, Vector3(qui.x - 1.2, 2.5, qui.z + 2.6), mira, 38.0]])
	_t(an, ".:nero", [[0.0, 0.0]])
	_t(an, ".:sdraiato", [[0.0, 0.0], [1.0, 1.0]])
	_t(an, ".:scivola", [[0.0, 0.0], [1.3, 0.0, -1.8], [3.0, 1.0]])
	_t(an, ".:camera_peso", [[0.0, 0.0], [1.3, 0.0, -1.8], [3.4, 1.0], [6.8, 1.0, -1.8], [8.6, 0.0]])
	_t(an, ".:eroe_visibile", [[0.0, false], [1.6, true]], true)
	_t(an, ".:testo", [[0.0, ""]], true)
	_t(an, "Ombra:visible", [[0.0, false]], true)
	lib.add_animation("passaggio", an)


func _saluto() -> void:
	var an := Animation.new()
	an.length = 8.0
	_t(an, ".:nero", [[0.0, 0.0]])
	_t(an, ".:camera_peso", [[0.0, 0.0]])
	_t(an, ".:testo", [[0.0, ""], [2.4, "KILGORE..."], [5.0, ""]], true)
	_t(an, ".:verso_ombra", [[0.0, 0.0], [2.6, 0.0, -1.8], [4.2, 1.0], [7.2, 1.0]])
	_t(an, "Ombra:visible", [[0.0, false], [2.0, true]], true)
	_t(an, "Ombra:position", [[0.0, Vector3(32.4, 0, 22.3)], [5.0, Vector3(32.4, 0, 22.3), -1.6], [8.0, Vector3(24, 0, 21.6)]])
	_t(an, "Ombra:rotation", [[0.0, Vector3(0, -PI * 0.5, 0)], [5.0, Vector3(0, PI * 0.5, 0)]], true)
	_t(an, ".:ombra_mossa", [[0.0, "fermo"], [5.0, "cammina"]], true)
	lib.add_animation("saluto", an)
