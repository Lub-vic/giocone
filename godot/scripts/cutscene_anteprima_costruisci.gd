extends SceneTree
## Aggiunge UNA VOLTA il nodo "Anteprima" (cine_anteprima.gd) alle scene delle cutscene (5 dic): le ancore di prova come
## Marker3D, messe come le calcola il gioco in un caso tipico, la camera "Inquadratura" e la scenografia da mostrare.
## Se una scena ha gia' l'anteprima non la tocca. Poi si sposta tutto nell'editor di Godot.
## Uso: Godot --headless --path godot --script res://scripts/cutscene_anteprima_costruisci.gd

const V := 0.11875                  # unita' della vetta (ClimbSet.V)
const SUMMIT_EYE := Vector3(0.0, 140.0, 340.0)     # Summit.CAM_EYE / CAM_LOOK
const SUMMIT_LOOK := Vector3(0.0, 128.0, -60.0)
const TOP := Vector3(-PI * 0.5, 0.0, 0.0)

## per ogni cutscene: scenografia, seconda scenografia, terreno, ancore [nome, posizione, yaw | [rotazione, fov]]
var plans := {
	"sogno": ["res://scenes/sogno/scenario.tscn", "", false, [["S", Vector3.ZERO, 0.0]]],
	"rituale": ["res://scenes/rituale/scenario.tscn", "", false, [["S", Vector3.ZERO, 0.0], ["ALTARE", Vector3(1.45, 1.05, 0.25), 0.0],
			["KILGORE", Vector3(-1.0, 0.0, 0.6), 0.0], ["PORTALE", Vector3(0.6, 1.4, -2.7), 0.0], ["SCALE", Vector3(0.3, -1.4, 9.0), 0.0]]],
	"gigowatt_intro": ["res://scenes/vetta/scenario.tscn", "res://scenes/gigowatt/gigowatt.tscn", false, [["S", Vector3.ZERO, 0.0],
			["CAMPANA", Vector3(160, 96, -66) * V, 0.0], ["BOSS", Vector3(0, 62, -40) * V, 0.0], ["ALTO", Vector3(60, 170, -100) * V, 0.0],
			["KIL", Vector3(-34, 18, 76) * V, 0.0], ["G", SUMMIT_EYE * V, [_look(SUMMIT_EYE * V, SUMMIT_LOOK * V), 44.0]]]],
	"ufo_entrata": ["", "", true, _radura()],
	"ufo_uscita": ["", "", true, _radura()],
	# il rapimento: il villaggio in V, il bordo dell'isola a nord, l'eroe rapito a sud-est (come in W3DCine._plan)
	"ufo": ["", "", true, [["V", Vector3.ZERO, 0.0], ["Bw", Vector3(0, 0, -38.5), 0.0], ["H", Vector3(0, 0, -28), 0.0],
			["Dv", Vector3(3.5, 0, -29.5), 0.0], ["M", Vector3(0, 0, -33.25), 0.0], ["F1", Vector3(0, 0, -22.5), 0.0],
			["F0", Vector3(0, 0, 39.5), 0.0], ["VOLO", Vector3(0, 0, 77.5), 0.0], ["P0", Vector3(30, 0, 60), 0.0],
			["G", Vector3(30, 28, 60), [TOP, 38.6]]]],
	"liberazione": ["", "", true, [["P0", Vector3.ZERO, 0.0]]],
}


static func _look(eye: Vector3, at: Vector3) -> Vector3:
	return Basis.looking_at((at - eye).normalized(), Vector3.UP).get_euler()


## la Radura Temporale: il centro, l'ufo in cielo, l'eroe, e le inquadrature del gioco (come W3DUfoShow.setup)
static func _radura() -> Array:
	var hero := Vector3(0, 0, 14)
	var focus := Vector3(0, 0, 7)
	var fight := focus + Vector3(0, 20, 24)
	return [["C", Vector3.ZERO, 0.0], ["E", hero, 0.0], ["T", Vector3(0, 12, 0), 0.0],
			["G", hero + Vector3(0, 28, 0), [TOP, 38.6]], ["L", fight, [_look(fight, focus + Vector3(0, 3.5, 0)), 38.6]],
			["R", hero + Vector3(0, 28, 0), [TOP, 38.6]]]


func _init() -> void:
	for id: String in plans:
		var path := CineRegia.path_of(id)
		if not ResourceLoader.exists(path):
			continue
		var root: Node = (load(path) as PackedScene).instantiate()
		if root.has_node(CineRegia.PREVIEW):
			print("ANTEPRIMA ", id, ": c'e' gia'")
			root.free()
			continue
		var plan: Array = plans[id]
		var prev := Node3D.new()
		prev.name = CineRegia.PREVIEW
		prev.set_script(load("res://scripts/cine_anteprima.gd"))
		prev.set("scenografia", plan[0])
		prev.set("scenografia_2", plan[1])
		prev.set("terreno", plan[2])
		root.add_child(prev)
		prev.owner = root
		var group := Node3D.new()
		group.name = "Ancore"
		prev.add_child(group)
		group.owner = root
		for row: Array in plan[3]:
			var mk := Marker3D.new()
			mk.name = row[0]
			mk.position = row[1]
			if row[2] is Array:
				mk.rotation = row[2][0]
				mk.set_meta("fov", row[2][1])
			else:
				mk.rotation.y = float(row[2])
			mk.gizmo_extents = 0.6
			group.add_child(mk)
			mk.owner = root
		var cam := Camera3D.new()
		cam.name = "Inquadratura"
		cam.current = false
		prev.add_child(cam)
		cam.owner = root
		var packed := PackedScene.new()
		var err := packed.pack(root)
		if err == OK:
			err = ResourceSaver.save(packed, path)
		print("ANTEPRIMA ", id, ": ", error_string(err))
		root.free()
	quit(0)
