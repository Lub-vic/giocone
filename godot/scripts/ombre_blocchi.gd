class_name OmbreBlocchi
extends RefCounted
## Le ombre dello scenario le proietta una sagoma alleggerita. Ogni blocco del mondo sono 30-60 mila triangoli in una maglia sola,
## ridisegnata per il sole e per ogni fiamma vicina: qui se ne prepara (in un filo a parte) una copia che fa solo ombra, senza le
## schegge troppo piccole per vedersi a terra e divisa in quattro, cosi' una fiamma ridisegna solo il quarto che ha accanto.
## Finche' la copia non e' pronta, o appena il blocco cambia (un crollo, un incendio), l'ombra torna alla maglia intera.

const LATO := 0.24            # si scarta solo cio' che sta tutto sotto questa lunghezza...
const AREA := 0.010           # ...e sotto quest'area
const MINIMO := 4000          # triangoli: sotto non conviene

static var spenta := false    # solo per le prove
static var conti := [0, 0]    # triangoli prima e dopo (prove)
static var _lavoro := -1
static var _corrente := {}


## a ogni fotogramma nel mondo: raccoglie il lavoro finito, ne avvia uno nuovo
static func giro(sk: W3DSkin) -> void:
	if _lavoro >= 0:
		if not WorkerThreadPool.is_task_completed(_lavoro):
			return
		WorkerThreadPool.wait_for_task_completion(_lavoro)
		_lavoro = -1
		_posa(_corrente)
		_corrente = {}
		return
	if Engine.get_process_frames() % 6 != 0:
		return
	var meglio := INF
	var scelto: Dictionary = {}
	for k in sk.chunks:
		var ch: Dictionary = sk.chunks[k]
		var omi = ch.get("omi")
		if omi == null or not is_instance_valid(omi) or (omi as MeshInstance3D).mesh == null or not (omi as MeshInstance3D).is_inside_tree():
			continue
		var mi := omi as MeshInstance3D
		var id := mi.mesh.get_instance_id()
		if spenta:
			if mi.has_meta("sagoma"):
				_togli(mi)
			continue
		if int(mi.get_meta("sagoma", 0)) == id:
			continue
		_togli(mi)
		var o: W3DBuilder = ch["o"]
		if o == null or o.v.size() < MINIMO * 3 or not o.tagged:
			mi.set_meta("sagoma", id)
			continue
		var c := mi.mesh.get_aabb().get_center()
		var d := Vector2(c.x, c.z).distance_squared_to(sk.pos)
		if d < meglio:
			meglio = d
			scelto = {"mi": mi, "id": id, "v": o.v, "c": o.c, "mt": o.mats(), "centro": Vector2(c.x, c.z), "o": o}
	if scelto.is_empty():
		return
	_corrente = scelto
	_lavoro = WorkerThreadPool.add_task(_alleggerisci.bind(_corrente), false, "ombre dei blocchi")


static func _togli(mi: MeshInstance3D) -> void:
	for x: Node in mi.get_children():
		if x.has_meta("ombra_blocco"):
			x.queue_free()
	if mi.has_meta("sagoma"):
		mi.remove_meta("sagoma")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


static func _alleggerisci(d: Dictionary) -> void:
	var v: PackedVector3Array = d["v"]
	var c: PackedColorArray = d["c"]
	var mt: PackedFloat32Array = d["mt"]
	var ce: Vector2 = d["centro"]
	var vv: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	var cc: Array[PackedColorArray] = [PackedColorArray(), PackedColorArray(), PackedColorArray(), PackedColorArray()]
	var mm: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	var l2 := LATO * LATO
	var a2 := AREA * AREA * 4.0
	var da := -1            # triangoli di fila nello stesso quarto si copiano insieme
	var q0 := 0
	var n := v.size() - v.size() % 3
	for i in range(0, n + 3, 3):
		var q := -1
		if i < n:
			var a := v[i]
			var e1 := v[i + 1] - a
			var e2 := v[i + 2] - a
			if e1.length_squared() > l2 or e2.length_squared() > l2 or e1.distance_squared_to(e2) > l2 or e1.cross(e2).length_squared() > a2:
				q = (1 if a.x > ce.x else 0) + (2 if a.z > ce.y else 0)
		if q == q0 and da >= 0:
			continue
		if da >= 0:
			vv[q0].append_array(v.slice(da, i))
			cc[q0].append_array(c.slice(da, i))
			mm[q0].append_array(mt.slice(da * 4, i * 4))
		da = i if q >= 0 else -1
		q0 = q
	var maglie: Array = []
	for q in 4:
		if vv[q].is_empty():
			continue
		var ar: Array = []
		ar.resize(Mesh.ARRAY_MAX)
		ar[Mesh.ARRAY_VERTEX] = vv[q]
		ar[Mesh.ARRAY_COLOR] = cc[q]
		ar[Mesh.ARRAY_CUSTOM0] = mm[q]
		maglie.append(ar)
	d["maglie"] = maglie


static func _posa(d: Dictionary) -> void:
	var mi = d["mi"]
	if not is_instance_valid(mi) or not (mi as MeshInstance3D).is_inside_tree() or (mi as MeshInstance3D).mesh.get_instance_id() != int(d["id"]):
		return
	var m := mi as MeshInstance3D
	var dopo := 0
	for ar: Array in d["maglie"]:
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		dopo += (ar[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		var s := MeshInstance3D.new()
		s.mesh = am
		s.material_override = m.material_override
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		s.set_meta("ombra_blocco", true)
		m.add_child(s)
		var bb := am.get_aabb()      # lo stesso ingombro dei blocchi (W3DSkin._riquadri): le quote sono nello shader
		s.custom_aabb = AABB(bb.position - Vector3(1.5, W3DSkin.RIQ_GIU, 1.5), bb.size + Vector3(3.0, W3DSkin.RIQ_GIU + W3DSkin.RIQ_SU, 3.0))
		s.extra_cull_margin = 0.0
		s.set_meta("riquadro", am.get_instance_id())
	conti[0] += (d["v"] as PackedVector3Array).size() / 3
	conti[1] += dopo
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.set_meta("sagoma", int(d["id"]))
