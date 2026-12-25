class_name Tratto
extends Node
## MOCKUP (spento nel gioco): ridisegna le figure a mano, con lo stile scelto (shaders/tratto.gdshader).
## monta(vista, camera) una volta; vesti(figura) per ogni figura; il resto va da solo.
## Le figure stanno su un livello loro: la camera del gioco non le vede, le vedono quattro viste che danno al foglio
## la figura illuminata, il colore delle parti, la forma e la posizione sulla parte.

const NOMI := ["ADESSO", "1  CONTORNO TREMOLANTE", "2  SEGNO NERVOSO", "3  PUNTASECCA", "4  GRAFFITO", "5  COLATO", "BOZZA A TEMPERA", "BOZZA INCISA", "BOZZA NUDA"]
const FIG := 1 << 10
const LUCI := 1 << 11      # le luci che la vista illuminata deve vedere
const USCITE := [0, 1 << 16, 1 << 17, 1 << 18]
const NOMI_TEX := ["t_luce", "t_parte", "t_forma", "t_posto"]

static var _shader: Shader

var stile := 1:
	set(v):
		stile = v
		if foglio != null:
			foglio.set_shader_parameter("stile", v)
var scatti := 7.0
var vista: SubViewport
var cam: Camera3D
var foglio: ShaderMaterial
var viste: Array[SubViewport] = []
var camere: Array[Camera3D] = []
var _t := 0.0
var bozza: TrattoBozza
var _s := -1
var quadro: MeshInstance3D


## lo shader dei personaggi del gioco, piu' le tre uscite per il disegno
static func shader() -> Shader:
	if _shader == null:
		var c := (load("res://shaders/disegno.gdshader") as Shader).code
		c = c.replace("void vertex() {", "varying vec3 tr_loc;\nvarying flat float tr_id;\nvoid vertex() {\n\ttr_loc = VERTEX;\n\ttr_id = floor(fract(sin(dot(MODEL_MATRIX[3].xyz, vec3(12.9, 78.2, 37.7))) * 4375.5) * 15.0);")
		var fine := "\tEMISSION += glow;\n}"
		assert(c.contains(fine))
		c = c.replace(fine, "\tEMISSION += glow;\n\tif ((CAMERA_VISIBLE_LAYERS & uint(1)) == uint(0) && (CAMERA_VISIBLE_LAYERS & uint(%d)) != uint(0)) { ALBEDO = vec3(0.0); EMISSION = min(cl, vec3(1.0)) + vec3(tr_id * 2.0 + (luce ? 64.0 : 0.0), 0.0, 0.0); }\n\tif ((CAMERA_VISIBLE_LAYERS & uint(1)) == uint(0) && (CAMERA_VISIBLE_LAYERS & uint(%d)) != uint(0)) { ALBEDO = vec3(0.0); EMISSION = vec3(n.xy * 0.5 + 0.5, -VERTEX.z); }\n\tif ((CAMERA_VISIBLE_LAYERS & uint(1)) == uint(0) && (CAMERA_VISIBLE_LAYERS & uint(%d)) != uint(0)) { ALBEDO = vec3(0.0); EMISSION = tr_loc * 0.25 + 0.5; }\n}" % [USCITE[1], USCITE[2], USCITE[3]])
		_shader = Shader.new()
		_shader.code = c
	return _shader


func monta(v: SubViewport, c: Camera3D) -> void:
	vista = v
	v.set_meta("tratto", self)
	cam = c
	v.add_child(self)
	cam.cull_mask &= ~FIG
	for u in USCITE:
		cam.cull_mask &= ~u
	foglio = ShaderMaterial.new()
	foglio.shader = load("res://shaders/tratto.gdshader")
	foglio.render_priority = -100
	for i in 4:
		var s := SubViewport.new()
		s.size = v.size
		s.transparent_bg = true
		s.use_hdr_2d = true
		s.world_3d = v.find_world_3d()
		s.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(s)
		var k := Camera3D.new()
		k.cull_mask = FIG | (LUCI if i == 0 else USCITE[i])
		if i > 0:
			var e := Environment.new()
			e.background_mode = Environment.BG_COLOR
			e.background_color = Color.BLACK
			e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
			k.environment = e
		s.add_child(k)
		k.current = true
		viste.append(s)
		camere.append(k)
		foglio.set_shader_parameter(NOMI_TEX[i], s.get_texture())
	foglio.set_shader_parameter("stile", stile)
	var q := MeshInstance3D.new()
	q.mesh = QuadMesh.new()
	q.material_override = foglio
	q.extra_cull_margin = 16384.0
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.ignore_occlusion_culling = true
	cam.add_child(q)
	quadro = q
	q.position.z = -cam.near - 1.0
	bozza = TrattoBozza.new()
	bozza.cam = cam
	var mb := ShaderMaterial.new()
	mb.shader = load("res://shaders/tratto_bozza.gdshader")
	mb.set_shader_parameter("t_forma", viste[2].get_texture())
	mb.set_shader_parameter("t_luce", viste[0].get_texture())
	mb.set_shader_parameter("t_parte", viste[1].get_texture())
	mb.render_priority = -99
	bozza.material_override = mb
	vista.add_child(bozza)
	process_priority = 1000
	segui()


func vesti(fig: Node) -> void:
	for n in fig.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var m := mi.material_override as ShaderMaterial
		if m == null or m.shader == null:
			continue
		if m.shader.resource_path == "res://shaders/disegno.gdshader":
			m.shader = shader()
			m.next_pass = null
		if m.shader == _shader:
			mi.layers = FIG


## da chiamare dopo aver messo la figura al suo posto
func schizza(fig: Node) -> void:
	bozza.aggiungi(fig)


func segui() -> void:
	for i in 4:
		if viste[i].size != vista.size:
			viste[i].size = vista.size
		var k := camere[i]
		k.global_transform = cam.global_transform
		k.projection = cam.projection
		k.fov = cam.fov
		k.near = cam.near
		k.far = cam.far
		k.keep_aspect = cam.keep_aspect
	var ppm := vista.size.y * 0.5 / tan(deg_to_rad(cam.fov) * 0.5)
	foglio.set_shader_parameter("ppm", ppm)
	(bozza.material_override as ShaderMaterial).set_shader_parameter("ppm", ppm)


func _process(dt: float) -> void:
	_t += dt
	segui()
	var n := int(_t * scatti) % 512
	foglio.set_shader_parameter("scatto", float(n / 2 if scatti > 10.0 else n))
	bozza.visible = stile >= 6
	if bozza.visible:
		(bozza.material_override as ShaderMaterial).set_shader_parameter("dietro", 0.5 if stile == 8 else 0.14)
		if n != _s:
			_s = n
			bozza.ridisegna(n / 2 if scatti > 10.0 else n)


## GIOCO: attacca il tratto alla vista di W3DSkin (menu debug "TRATTO A BOZZA" o --tratto=6/7/8); 0 = come sempre
static func nel_gioco(sk: Node, st: int) -> void:
	var t: Tratto = sk.get_meta("tratto") if sk.has_meta("tratto") else null
	if t == null:
		if st <= 0:
			return
		t = Tratto.new()
		t.stile = st
		t.monta(sk.vp, sk.cam)
		sk.set_meta("tratto", t)
		(t.bozza.material_override as ShaderMaterial).set_shader_parameter("nel_mondo", 1.0)
		(sk.sun as Light3D).layers |= LUCI
	elif t.stile == st:
		return
	t.stile = st
	for v in t.viste:
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS if st > 0 else SubViewport.UPDATE_DISABLED
	t.quadro.visible = st > 0
	t.bozza.parti.clear()
	for id in sk.dyn.keys():
		sk._drop_dyn(id)


static func figura_del_gioco(sk: Node, fig: Node) -> void:
	if not sk.has_meta("tratto"):
		return
	var t: Tratto = sk.get_meta("tratto")
	if t.stile > 0:
		t.vesti(fig)
		t.schizza(fig)
	else:
		for n in fig.find_children("*", "MeshInstance3D", true, false):
			var m := (n as MeshInstance3D).material_override as ShaderMaterial
			if m != null and _shader != null and m.shader == _shader:
				m.shader = load("res://shaders/disegno.gdshader")
