class_name ErbaMondo
extends MultiMeshInstance3D
## Il tappeto d'erba della grafica nuova: ciuffi tutti uguali, posto e colore li decide shaders/erba_mondo.gdshader.

const NX := 170
const NZ := 126

static var calpestata := Vector3.ZERO      # x, z, raggio: dove una cutscene vuole l'erba pestata (zero: da nessuna parte)


func _init() -> void:
	name = "ErbaMondo"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var a := TAU * i / 6.0 + i * 0.7
		var d := Vector3(cos(a), 0, sin(a))
		var l := Vector3(-d.z, 0, d.x) * 0.034
		var o := d * 0.04
		for v: Array in [[o - l, 0.0], [o + l, 0.0], [o + d * (0.15 + 0.022 * i) + Vector3.UP * (0.30 + 0.04 * i), 1.0]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0, v[1]))
			st.add_vertex(v[0])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = NX * NZ
	var b := PackedFloat32Array()
	b.resize(NX * NZ * 12)
	for i in NX * NZ:
		b[i * 12] = 1.0
		b[i * 12 + 5] = 1.0
		b[i * 12 + 10] = 1.0
	mm.buffer = b
	multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/erba_mondo.gdshader")
	m.set_shader_parameter("griglia", Vector2i(NX, NZ))
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-1e5, -1e3, -1e5), Vector3(2e5, 2e3, 2e5))


var _da := Vector2i(1 << 20, 0)
var _tex: ImageTexture
const OCC := Vector2i(88, 72)


## dove stanno case e muri, attorno all'eroe: si rilegge solo quando si e' spostato di otto celle
func _occupato(gm: Node, p: Vector2) -> void:
	var da := Vector2i((p / 8.0).floor()) * 8 - OCC / 2 + Vector2i(4, 4)
	if da == _da:
		return
	_da = da
	var b := PackedByteArray()
	b.resize(OCC.x * OCC.y)
	var bl: Dictionary = gm.block
	# i muri della collina del rito sono rettangoli: l'erba li' non si toglie (la collina la copre), o finirebbe a righe dritte
	var rito := Rect2i()
	if str(gm.area) == "world" and gm.world_has_rito:
		rito = Rect2i((gm.rito_rect() as Rect2i).position + (gm.RITO_CIMA as Vector2i) - Vector2i(9, 9), Vector2i(18, 17))
	var navata := Rect2i()      # la cattedrale ha il suo pavimento: niente erba fra le colonne
	if str(gm.area) == "world" and gm.world_has_cathedral:
		navata = gm.cathedral_rect()
	for y in OCC.y:
		for x in OCC.x:
			if navata.has_point(da + Vector2i(x, y)) or (bl.has(da + Vector2i(x, y)) and not rito.has_point(da + Vector2i(x, y))):
				b[y * OCC.x + x] = 255
	if str(gm.area) == "world" and RovineVere.nuova:      # il lastricato del castello, la terra battuta del forte
		for big: Dictionary in gm.world_plan.get("large", []):
			var ce := Vector2(big["pos"] as Vector2i)
			if not str(big["kind"]) in ["castle_ruin", "palisade_fort"] or not Rect2(Vector2(da), Vector2(OCC)).grow(40.0).has_point(ce):
				continue
			var forte := str(big["kind"]) == "palisade_fort"
			var gi := Basis(Vector3.UP, -float(big.get("yaw", 0.0)))
			for y in OCC.y:
				for x in OCC.x:
					var q := gi * Vector3(da.x + x - ce.x, 0.0, da.y + y - ce.y)
					if (forte and Vector2(q.x, q.z).length() < 11.0) or (not forte and absf(q.x) < 29.0 and absf(q.z) < 23.0):
						b[y * OCC.x + x] = 255
	if gm.side_road != null and gm.side_road.play != null and gm.side_road.play.duello != null:      # lo specchio d'acqua del duello nella palude
		var sp: SidePlay = gm.side_road.play
		var c0: float = sp.duello.center
		var c3 := sp.node_pos(c0, 0.0)
		var lu := (sp.node_pos(c0 + 1.0, 0.0) - sp.node_pos(c0 - 1.0, 0.0)).normalized()
		for y in OCC.y:
			for x in OCC.x:
				var q := Vector2(da.x + x + 0.5 - c3.x, da.y + y + 0.5 - c3.z)
				var lungo := q.dot(Vector2(lu.x, lu.z).normalized())
				var largo := q.dot(Vector2(-lu.z, lu.x).normalized())
				if (Vector2(lungo / 11.0, largo / 5.4)).length() < 1.0:
					b[y * OCC.x + x] = 255
	var im := Image.create_from_data(OCC.x, OCC.y, false, Image.FORMAT_R8, b)
	if _tex == null:
		_tex = ImageTexture.create_from_image(im)
	else:
		_tex.update(im)
	(material_override as ShaderMaterial).set_shader_parameter("occupato", _tex)
	(material_override as ShaderMaterial).set_shader_parameter("occ_da", Vector2(da))


func segui(suolo: ShaderMaterial, gm: Node, p: Vector2) -> void:
	_occupato(gm, p)
	var m := material_override as ShaderMaterial
	m.set_shader_parameter("calpestata", calpestata)
	for k in ["gmap", "nmap", "gmap_inv", "curve", "neve", "piazza"]:
		var v: Variant = suolo.get_shader_parameter(k)
		if v != null:
			m.set_shader_parameter(k, v)
