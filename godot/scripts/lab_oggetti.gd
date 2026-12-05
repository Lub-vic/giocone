class_name LabOggetti
## Gli oggetti del mondo nel laboratorio, col materiale del mondo (shaders/w3d.gdshader), cosi' come sono accanto all'eroe.
## I tipi di OggettiScene.TIPI sono scene di Godot (scenes/oggetti/<tipo>/): il laboratorio le mostra, VARIA passa alla
## variante dopo, NUOVA VARIANTE ne aggiunge una. Quelli di ELENCO sono ancora nel codice (VARIA cambia il seme) e
## diventeranno scene uno alla volta.

const ELENCO: Array = []      # tutti gli oggetti sono ormai scene (OggettiScene.TIPI)

static var _w3d: W3D = null


## costruisce l'oggetto `nm` col seme `seme` (centrato nell'origine) e da' la mesh
static func costruisci(nm: String, seme: int) -> ArrayMesh:
	if _w3d == null:
		_w3d = (load("res://scripts/w3d.gd") as GDScript).new() as W3D
	var o := W3DBuilder.new()
	o.rn.seed = seme
	var r := RandomNumberGenerator.new()
	r.seed = seme
	var t := Transform3D.IDENTITY
	var p := Vector2.ZERO
	var c: Array = []
	var l: Array = []
	match nm:
		"albero: mangrovia": W3DStructs._mangrove(o, t, p, r, c)
		"albero: gigante": W3DStructs._giant_tree(o, t, p, r, c)
		"tronco caduto": _w3d._fallen_log(o, p, r)
		"barile": _w3d._barrel(o, p, r, c)
		"cassa": _w3d._crate(o, p, r, c)
		"fieno": _w3d._hay(o, p, r, c)
		"legnaia": _w3d._woodpile(o, p, 0.0, r, c)
		"carro": _w3d._cart(o, p, 0.0, r, c)
		"panca": _w3d._bench(o, p, 0.0, r, c)
		"cartello": _w3d._sign(o, p, 0.0, r, c)
		"spaventapasseri": _w3d._scarecrow(o, p, r, c)
		"pozzo": _w3d._well(o, p, r, c)
		"forca": _w3d._gallows(o, p, r, c)
		"pira": _w3d._pyre(o, p, r, c, l)
		"lampione": _w3d._lamp_post(o, p, l, c)
		"recinto": _w3d._fence_run(o, Vector2(-3, 0), Vector2(3, 0), r, c, false)
		"lapide": _w3d._grave_item(o, p, r, c, l)
		"roccia":
			o.rock(Vector3(0, 0.5, 0), Vector3(1.4, 1.0, 1.2), Color(0.3, 0.29, 0.28), 0.2, 0.3, r.randf() * TAU)
		"tumulo": W3DStructs._cairn(o, t, p, r, c)
		"canne": W3DStructs._reeds(o, t, r)
		"funghi giganti": W3DStructs._giant_mushrooms(o, t, p, r, c, l)
	if o.v.is_empty():
		return null
	return o.mesh()


## il materiale del mondo, come quello dei pezzi del gioco
static func materiale() -> ShaderMaterial:
	W3D.add_globals()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/w3d.gdshader")
	return m
