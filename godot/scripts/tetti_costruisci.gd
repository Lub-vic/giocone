extends SceneTree
## I TETTI VERI delle case: sopra ogni falda di scenes/oggetti/casa/*.tscn mette le tegole una per una (nodo "Tegole", figlio
## della casa, da spostare o cancellare nell'editor). La falda di prima resta sotto, scura, come tavolato.
## Rifare tutto: Godot --headless --path godot -s scripts/tetti_costruisci.gd   (solo qualcuna: -- 14,20). Cancella e rifa'
## soltanto i nodi "Tegole*"; gli altri pezzi della casa non si toccano.

const Forme := preload("res://scripts/piazzetta_forme.gd")
# materiale nei vertici (w3d.gdshader): 8 = pezzo vero di coccio o pietra, 9 = pezzo vero di legno. Solo grana, niente disegni

var rn := RandomNumberGenerator.new()
var no := FastNoiseLite.new()


func _initialize() -> void:
	var quali := range(1, 21)
	if OS.get_cmdline_user_args().size() > 0:
		quali = Array(OS.get_cmdline_user_args()[0].split(",")).map(func(x): return int(x))
	no.frequency = 0.25
	for i: int in quali:
		_casa(i)
	quit()


func _casa(i: int) -> void:
	var p := "res://scenes/oggetti/casa/casa_%d.tscn" % i
	var root := (load(p) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN) as Node3D
	rn.seed = 700 + i
	no.seed = i
	for n in root.get_children():
		if str(n.name).begins_with("Tegole"):
			root.remove_child(n)
			n.free()
	var tot := 0
	var tipi := []
	for n in root.get_children():
		if not str(n.name).begins_with("Tetto"):
			continue
		var mi := n as MeshInstance3D
		var colmo := root.get_node_or_null(str(n.name).replace("Tetto", "Colmo")) as MeshInstance3D
		var falde := _falde(mi)
		var tinta: Color = mi.get_meta("tinta", _media(mi))
		if not mi.has_meta("tinta"):
			mi.set_meta("tinta", tinta)
			_scurisci(mi)
		var tipo := _tipo(tinta)
		tipi.append("%s x%d" % [tipo, falde.size()])
		var b: RefCounted = Forme.new()
		(b.rn as RandomNumberGenerator).seed = rn.randi()
		for f: Dictionary in falde:
			_copri(b, f, tipo, 0.8 if tinta.h > 0.2 and tinta.h < 0.5 else 0.0)
		if falde.size() == 2:
			_colmo(b, falde, tipo)
			if colmo != null:
				colmo.visible = false
		var nuovo := MeshInstance3D.new()
		nuovo.name = str(n.name).replace("Tetto", "Tegole")
		nuovo.mesh = _mesh(b, 8.0 if tipo == "coccio" else 9.0)
		nuovo.material_override = mi.material_override
		root.add_child(nuovo)
		nuovo.owner = root
		tot += (b.v as PackedVector3Array).size()
	_comignolo(root)
	var ab := root.get_node_or_null("Abbaino") as Node3D
	if ab != null:
		ab.visible = false
	var ps := PackedScene.new()
	var ok := ps.pack(root) == OK and ResourceSaver.save(ps, p) == OK
	print("CASA %d %s vertici %d %s" % [i, tipi, tot, "OK" if ok else "ERRORE"])
	root.free()


func _tipo(c: Color) -> String:
	return "coccio" if c.h < 0.06 or c.h > 0.9 else "scandola"


func _media(mi: MeshInstance3D) -> Color:
	var s := Vector3.ZERO
	var k := 0
	for f in mi.mesh.get_surface_count():
		for c: Color in mi.mesh.surface_get_arrays(f)[Mesh.ARRAY_COLOR]:
			if c.r + c.g + c.b > 0.12:        # senza il buio di sotto
				s += Vector3(c.r, c.g, c.b)
				k += 1
	s /= maxf(k, 1)
	return Color(s.x, s.y, s.z)


## la falda di prima diventa il tavolato: le sole due falde (via strisce e toppe dipinte), scure
func _scurisci(mi: MeshInstance3D) -> void:
	var me := mi.mesh as ArrayMesh
	var a := me.surface_get_arrays(0)
	var fmt := me.surface_get_format(0) & ~0x1FFF
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	for t in range(0, v.size(), 3):
		if (v[t + 1] - v[t]).cross(v[t + 2] - v[t]).length() * 0.5 < 0.8:
			for k in 3:
				v[t + k] = v[t]
		for k in 3:
			c[t + k] = Color(c[t + k].r * 0.3, c[t + k].g * 0.3, c[t + k].b * 0.3, c[t + k].a)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_COLOR] = c
	me.clear_surfaces()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, fmt)


## le falde: triangoli grandi rivolti in su, raggruppati per verso. Di ognuna: il piano, i suoi assi e il rettangolo
func _falde(mi: MeshInstance3D) -> Array:
	var out: Array = []
	for s in mi.mesh.get_surface_count():
		var v: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		for t in range(0, v.size(), 3):
			var a := mi.transform * v[t]
			var b := mi.transform * v[t + 1]
			var c := mi.transform * v[t + 2]
			var x := (c - a).cross(b - a)
			if x.length() * 0.5 < 0.8:
				continue
			var nr := x.normalized()
			if nr.y < 0.0:
				nr = -nr
			var g: Dictionary = {}
			for q: Dictionary in out:
				if (q["n"] as Vector3).dot(nr) > 0.95:
					g = q
			if g.is_empty():
				g = {"n": nr, "p": PackedVector3Array()}
				out.append(g)
			g["p"].append_array(PackedVector3Array([a, b, c]))
	for g: Dictionary in out:
		var nr: Vector3 = g["n"]
		var lat := Vector3.UP.cross(nr).normalized()
		var giu := lat.cross(nr).normalized()
		if giu.y > 0.0:
			giu = -giu
			lat = -lat
		var alto := -INF
		var r := [INF, -INF, INF, -INF]
		for q: Vector3 in g["p"]:
			alto = maxf(alto, q.dot(nr))
			r = [minf(r[0], q.dot(lat)), maxf(r[1], q.dot(lat)), minf(r[2], q.dot(giu)), maxf(r[3], q.dot(giu))]
		g.merge({"lat": lat, "giu": giu, "alto": alto, "r": r})
	return out


func _vario(c: Color, k: float) -> Color:
	var l := 1.0 + rn.randf_range(-k, k)
	return Color(c.r * l * (1.0 + rn.randf_range(-0.05, 0.05)), c.g * l, c.b * l * (1.0 + rn.randf_range(-0.08, 0.08)))


## la copertura della piazzetta (piazzetta_costruisci.gd, copertura): stesse misure, stessi colori, stesse sorti
func _copri(b: RefCounted, f: Dictionary, tipo: String, muschio: float) -> void:
	var su: Vector3 = f["n"]
	var lat: Vector3 = f["lat"]
	var giu: Vector3 = f["giu"]
	var r: Array = f["r"]
	var lun: float = r[1] - r[0]
	var L: float = r[3] - r[2]
	var esp: float = {"coccio": 0.62, "scandola": 0.66}[tipo]
	var lar: float = {"coccio": 0.52, "scandola": 0.50}[tipo]
	var bas := Basis(su.cross(giu), su, giu)
	var cima: Vector3 = giu * float(r[2]) + su * float(f["alto"])
	var file := int(ceil(L / esp))
	for q in range(file - 1, -1, -1):
		var nc := maxi(int(lun / lar), 3)
		for k in nc:
			if rn.randf() < 0.012:
				continue            # una che manca: si vede il tavolato
			var x := -lun * 0.5 + (k + 0.5 + (0.5 if (q % 2 and tipo != "coccio") else 0.0)) * lun / nc
			if x > lun * 0.5:
				continue
			var y := (q + 0.5) * L / file
			var cede := sin((x / lun + 0.5) * PI) * 0.10 * (1.0 - y / L * 0.6) + no.get_noise_2d(x * 5.0, y * 5.0 + su.x * 40.0) * 0.07
			var sto := 0.05 if rn.randf() > 0.06 else 0.28
			b.t = Transform3D(bas * Basis(Vector3.RIGHT, 0.10) * Basis(Vector3.UP, rn.randf_range(-sto, sto)), cima + lat * (float(r[0]) + lun * 0.5 + x) + giu * y + su * (0.17 - cede))
			var mu := smoothstep(0.05, 0.4, no.get_noise_2d(x * 3.0 + su.x * 60.0, y * 3.5)) * 0.65
			var lu := esp * 1.35
			if tipo == "coccio":
				var cc := _vario(Color(0.36, 0.135, 0.075).lerp(Color(0.26, 0.15, 0.11), rn.randf()), 0.24).lerp(Color(0.10, 0.125, 0.05), mu * 0.6)
				_coppo(b, lun / nc * 0.62, lu, cc)
			else:
				var cs := _vario(Color(0.20, 0.155, 0.115), 0.32).lerp(Color(0.11, 0.135, 0.06), clampf(mu * 0.7 + muschio * rn.randf_range(0.3, 1.0), 0.0, 0.9))
				b.cassa(Vector3(lun / nc * rn.randf_range(0.86, 0.97), 0.055, lu * rn.randf_range(0.92, 1.12)), cs, 0.012, 0.015, Vector3.BACK)


func _colmo(b: RefCounted, falde: Array, tipo: String) -> void:
	var f: Dictionary = falde[0]
	var lat: Vector3 = f["lat"]
	var r: Array = f["r"]
	var lun: float = r[1] - r[0]
	var n0: Vector3 = f["n"]
	var n1: Vector3 = falde[1]["n"]
	var u := (n0 + n1).normalized()
	var oriz := lat.cross(Vector3.UP).normalized()
	var m := Transform3D(Basis(Vector3(n0.dot(oriz), n1.dot(oriz), 0), Vector3(n0.y, n1.y, 0), Vector3(0, 0, 1)), Vector3.ZERO)
	var sol := m.affine_inverse() * Vector3(float(f["alto"]), float(falde[1]["alto"]), 0)      # dove le due falde si incontrano
	var ce := oriz * sol.x + Vector3.UP * sol.y
	var nk := maxi(int(lun / 0.5), 3)
	for k in nk:
		var x := (k + 0.5) * lun / nk
		var cede := sin(x / lun * PI) * 0.10
		b.t = Transform3D(Basis(u.cross(lat).normalized(), u, lat) * Basis(Vector3.UP, rn.randf_range(-0.07, 0.07)) * Basis(Vector3.RIGHT, 0.05), ce + lat * (float(r[0]) + x) + u * (0.17 - cede))
		if tipo == "coccio":
			_coppo(b, 0.30, 0.62, _vario(Color(0.34, 0.14, 0.085), 0.25))
		else:
			b.cassa(Vector3(0.42, 0.10, 0.54), _vario(Color(0.19, 0.14, 0.10), 0.25), 0.04, 0.02)


func _coppo(b: RefCounted, r: float, l: float, col: Color) -> void:
	var s := rn.randf()
	var p: Array[Vector2] = []
	for i in 5:
		var a := PI * i / 4.0
		p.append(Vector2(-cos(a) * r, sin(a) * r * 0.62))
	for i in 4:
		var a := p[i]
		var c := p[i + 1]
		var fianco := 1.12 if i == 1 or i == 2 else 0.50      # il fianco sta nell'ombra del coppo accanto
		b.faccia(PackedVector3Array([Vector3(a.x * 0.8, a.y * 0.8, -l * 0.5), Vector3(c.x * 0.8, c.y * 0.8, -l * 0.5), Vector3(c.x, c.y, l * 0.5), Vector3(a.x, a.y, l * 0.5)]), Vector3(0, -0.5, 0), Vector3.BACK, Color(col.r * fianco, col.g * fianco, col.b * fianco), s)
		b.faccia(PackedVector3Array([Vector3(a.x, a.y, l * 0.5), Vector3(c.x, c.y, l * 0.5), Vector3(c.x * 0.8, c.y * 0.72, l * 0.5), Vector3(a.x * 0.8, a.y * 0.72, l * 0.5)]), Vector3.ZERO, Vector3.RIGHT, Color(col.r * 0.8, col.g * 0.8, col.b * 0.8), s)


## il comignolo di pietre della piazzetta, al posto del cilindro liscio
func _comignolo(root: Node3D) -> void:
	var ca := root.get_node_or_null("Camino") as MeshInstance3D
	if ca == null:
		return
	ca.visible = false
	var bx := ca.transform * ca.get_aabb()
	var ce := bx.get_center()
	var b: RefCounted = Forme.new()
	(b.rn as RandomNumberGenerator).seed = rn.randi()
	for i in 7:
		var y := bx.end.y - 0.15 - i * 0.30
		for s in 4:
			var an := s * PI * 0.5
			b.t = Transform3D(Basis(Vector3.UP, an + rn.randf_range(-0.05, 0.05)), Vector3(ce.x, y, ce.z) + Vector3(sin(an), 0, cos(an)) * 0.34 + Vector3(cos(an), 0, -sin(an)) * (0.12 if i % 2 else -0.12))
			b.cassa(Vector3(0.62, 0.29, 0.30), _vario(Color(0.215, 0.18, 0.16), 0.28), 0.045, 0.03)
	b.t = Transform3D(Basis.IDENTITY, Vector3(ce.x, bx.end.y - 0.45, ce.z))      # la gola nera
	b.cassa(Vector3(0.5, 0.1, 0.5), Color(0.012, 0.010, 0.010))
	var mi := MeshInstance3D.new()
	mi.name = "TegoleComignolo"
	mi.mesh = _mesh(b, 8.0)
	mi.material_override = ca.material_override
	root.add_child(mi)
	mi.owner = root


func _mesh(b: RefCounted, materiale: float) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var mt := PackedFloat32Array()
	mt.resize((b.v as PackedVector3Array).size() * 4)
	for i in range(3, mt.size(), 4):
		mt[i] = materiale
	a[Mesh.ARRAY_VERTEX] = b.v
	a[Mesh.ARRAY_NORMAL] = b.n
	a[Mesh.ARRAY_COLOR] = b.c
	a[Mesh.ARRAY_CUSTOM0] = mt
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m
