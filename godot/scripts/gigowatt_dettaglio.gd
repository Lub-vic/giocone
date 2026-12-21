class_name GigowattDettaglio
extends RefCounted
## Gigowatt con piu' poligoni (mockup tools/mockup_gigowatt_dettaglio.png, approvato il 22 dic: una sola passata, solo dove si vede).
## Le mesh raffinate stanno in scenes/gigowatt/dettaglio/ (una per pezzo, nome = percorso del nodo): la scena gigowatt.tscn e le
## mosse restano quelle di prima, e il gioco scambia le mesh al caricamento. Si riscrivono con:
##   godot --headless --path godot --script res://scripts/gigowatt_dettaglio.gd -- --scrivi
## (dopo aver cambiato la forma dei pezzi nella scena)

const SCENA := "res://scenes/gigowatt/gigowatt.tscn"
const CARTELLA := "res://scenes/gigowatt/dettaglio/"
const ANGOLO := 65.0      # gli spigoli piu' vivi (gradi) restano taglienti: zanne, bordi, piastre
# pezzi che si raffinano (percorsi dalla radice); il resto (isolatori, gabbia, occhi, crepe) resta com'era
const SI := ["corpo/mira/campana/torace/", "corpo/mira/campana/zanne/", "/omero_", "/coscia_"]
const NO := ["/isolatore_", "/base_isolatore", "/moncone_"]


static func _chiave(radice: Node, n: Node) -> String:
	return str(radice.get_path_to(n)).replace("/", "__").replace("@", "_")


static func _tocca(percorso: String) -> bool:
	for no in NO:
		if percorso.contains(no):
			return false
	for si in SI:
		if percorso.contains(si):
			return true
	return false


static func _pezzi(n: Node, radice: Node, out: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh is ArrayMesh and _tocca("/" + str(radice.get_path_to(n)) + "/"):
		out.append(n)
	for c in n.get_children():
		_pezzi(c, radice, out)


## nel gioco: scambia le mesh dei pezzi con quelle raffinate, se ci sono
static func applica(radice: Node) -> int:
	var elenco: Array = []
	_pezzi(radice, radice, elenco)
	var fatti := 0
	for n: MeshInstance3D in elenco:
		var f := CARTELLA + _chiave(radice, n) + ".res"
		if ResourceLoader.exists(f):
			n.mesh = load(f) as Mesh
			fatti += 1
	return fatti


## strumento: riscrive le mesh raffinate (da riga di comando)
static func scrivi() -> void:
	var radice: Node = (load(SCENA) as PackedScene).instantiate()
	var elenco: Array = []
	_pezzi(radice, radice, elenco)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CARTELLA))
	var tris := 0
	var vecchi := 0
	for n: MeshInstance3D in elenco:
		var m := MeshDettaglio.raffina(n.mesh as ArrayMesh, ANGOLO, 1)
		for s in m.get_surface_count():
			tris += (m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		for s in (n.mesh as ArrayMesh).get_surface_count():
			vecchi += (n.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		ResourceSaver.save(m, CARTELLA + _chiave(radice, n) + ".res")
	print("DETTAGLIO pezzi=", elenco.size(), " triangoli dei pezzi ", vecchi, " -> ", tris)
	radice.free()
