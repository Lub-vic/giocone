class_name MantelloVivo
extends RefCounted
## Il mantello di Kilgore come stoffa vera: punti legati alle spalle, col vento, il peso e il corpo che lo scosta.
## Prende il posto del pezzo "Mantello" della figura finche' la grafica nuova e' accesa.

const NC := 7
const NR := 8

var figura: Node3D
var corpo: Node3D
var vecchio: Node3D
var mi: MeshInstance3D
var p := PackedVector3Array()
var pv := PackedVector3Array()
var k := 1.0
var box := AABB()


func _init(f: Node3D, dove: Node) -> void:
	figura = f
	vecchio = f.find_child("Mantello", true, false) as Node3D
	if vecchio == null:
		return
	corpo = vecchio.get_parent_node_3d()
	var mat: Material = null
	for m: MeshInstance3D in vecchio.find_children("*", "MeshInstance3D", true, false):
		if mat == null:
			mat = m.material_override
			box = (corpo.global_transform.affine_inverse() * m.global_transform) * m.get_aabb()
	vecchio.visible = false
	mi = MeshInstance3D.new()
	mi.name = "MantelloVivo"
	mi.mesh = ArrayMesh.new()
	mi.material_override = mat
	mi.top_level = true
	mi.extra_cull_margin = 8.0
	dove.add_child(mi)
	figura.visibility_changed.connect(_vedi)      # nelle cutscene l'eroe si nasconde e muovi() non gira: il manto restava li'


func _vedi() -> void:
	if is_instance_valid(mi) and is_instance_valid(figura):
		mi.visible = figura.is_visible_in_tree()


func via() -> void:
	if is_instance_valid(vecchio):
		vecchio.visible = true
	if is_instance_valid(mi):
		mi.queue_free()


func _spalla(i: int) -> Vector3:
	var a := (float(i) / (NC - 1) - 0.5) * 2.0
	return corpo.global_transform * Vector3(a * 0.30, box.end.y - 0.05 - absf(a) * 0.05, -0.13 + absf(a) * 0.10)


func muovi(dt: float, t: float) -> void:
	if mi == null or not is_instance_valid(corpo) or not is_instance_valid(mi):
		return
	mi.visible = figura.is_visible_in_tree()
	dt = clampf(dt, 0.005, 0.033)
	k = corpo.global_transform.basis.x.length() / 1.4
	var dietro := -corpo.global_transform.basis.z.normalized()
	if p.is_empty() or p[0].distance_to(_spalla(0)) > 2.5:      # appena nato, o l'eroe e' saltato altrove
		p.resize(NC * NR)
		for r in NR:
			for i in NC:
				p[r * NC + i] = _spalla(i) + (Vector3.DOWN * r * 0.15 + dietro * r * 0.08) * k
		pv = p.duplicate()
	var ce := corpo.global_position
	var tira := clampf(Vento.forza, 0.12, 1.7)      # al chiuso resta appena un respiro
	var raf := Vento.raffica(Vector2(ce.x, ce.z))
	var terra := figura.global_position.y + 0.08
	for r in NR:
		for i in NC:
			var q := r * NC + i
			if r == 0:
				p[q] = _spalla(i)
				continue
			var o := p[q]
			var v := (o - pv[q]) * 0.94
			var aria := (0.8 + 2.9 * raf + sin(t * 5.0 + i * 0.9) * 1.3) * tira
			var tras := sin(t * 4.1 + r + i * 0.6) * 1.8 * tira
			v += Vector3(Vento.DIR.x * aria - Vento.DIR.y * tras, -7.5, Vento.DIR.y * aria + Vento.DIR.x * tras) * dt * dt
			pv[q] = o
			p[q] = o + v
	for passata in 4:
		for r in NR:
			for i in NC:
				var q := r * NC + i
				if i < NC - 1 and r > 0:
					_lega(q, q + 1, 0.135 * (1.0 + r * 0.085) * k, false)
				if r < NR - 1:
					_lega(q, q + NC, 0.155 * k, r == 0)
				if r < NR - 2:
					_lega(q, q + NC * 2, 0.29 * k, r == 0)
		for q in range(NC, NC * NR):
			var o := p[q]
			var dd := Vector2(o.x - ce.x, o.z - ce.z)
			var rg := 0.38 * k
			if dd.length() < rg:
				dd = (dd if dd.length() > 0.01 else Vector2(dietro.x, dietro.z)).normalized() * rg
				o.x = ce.x + dd.x
				o.z = ce.z + dd.y
			o.y = maxf(o.y, terra)
			p[q] = o
	var vv := PackedVector3Array()
	var nn := PackedVector3Array()
	var pieghe := PackedVector3Array()      # la luce segue la piega intera, dall'alto in basso: un telo a strisce, non un mosaico di triangoli
	pieghe.resize((NR + 1) * (NC - 1))
	for i in NC - 1:
		for r in NR - 1:
			var di := (p[(r + 1) * NC + i + 1] - p[r * NC + i]).cross(p[r * NC + i + 1] - p[(r + 1) * NC + i]).normalized()
			pieghe[r * (NC - 1) + i] += di
			pieghe[(r + 1) * (NC - 1) + i] += di
	for r in NR - 1:
		for i in NC - 1:
			var n0 := pieghe[r * (NC - 1) + i].normalized()
			var n1 := pieghe[(r + 1) * (NC - 1) + i].normalized()
			var a := p[r * NC + i]
			var b := p[r * NC + i + 1]
			var c := p[(r + 1) * NC + i + 1]
			var d := p[(r + 1) * NC + i]
			vv.append_array(PackedVector3Array([a, b, c, a, c, d]))
			nn.append_array(PackedVector3Array([n0, n0, n1, n0, n1, n1]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vv
	arr[Mesh.ARRAY_NORMAL] = nn
	var me := mi.mesh as ArrayMesh
	me.clear_surfaces()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)


func _lega(a: int, b: int, l: float, fermo: bool) -> void:
	var d := p[b] - p[a]
	var lu := maxf(d.length(), 0.0001)
	d *= (lu - l) / lu
	if fermo:
		p[b] -= d
	else:
		p[a] += d * 0.5
		p[b] -= d * 0.5
