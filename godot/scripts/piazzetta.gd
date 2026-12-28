extends Node3D
# La piazzetta col falo': il campione del salto grafico, fuori dal gioco. Pixel piu' grossi di oggi (640x360) e stessa
# camera dall'alto. WASD o levetta: cammina. MAIUSC: corri. F4: inclina la camera. F3: risoluzione.
# Prove: -- --scatti=cartella (fotografa da solo ed esce), -- --misura (fluidita').

const TILTS: Array[float] = [90.0, 72.0, 60.0]
const MISURE: Array[Vector2i] = [Vector2i(640, 360), Vector2i(480, 270), Vector2i(960, 540)]     # F3 le scorre
const GRANA: Array[float] = [0.75, 0.5, 1.0]             # la grana dipinta segue i pixel dello schermo
const NC := 7                          # il mantello: colonne e righe di punti
const NR := 8
const MATERIE := {"viola": "fig_viola", "nero": "fig_nero", "rosso": "fig_rosso", "legno": "fig_legno", "acciaio": "fig_ferro",
	"oro": "fig_oro", "cuoio": "fig_cuoio", "occhi": "fig_occhi", "carne": "fig_pelle", "pelle": "fig_pelle"}

var tilt := 0
var mis := 0
var grane := {}                        # materiale -> texel per cella a grana piena
var vel := Vector3.ZERO
var giro := PI
var auto := Vector3.ZERO               # cammino comandato dalle prove
var libera := true
var cam_p := Vector3.ZERO
var p := PackedVector3Array()
var pv := PackedVector3Array()
var riposo: Array[float] = []
var telo := ArrayMesh.new()
var usati := {}
@onready var k: CharacterBody3D = $Kilgore
@onready var eroe: Node3D = $Kilgore/Eroe
@onready var corpo: Node3D = $Kilgore/Eroe/Verso/Corpo
@onready var mosse: AnimationPlayer = $Kilgore/Eroe/Mosse
@onready var cam: Camera3D = $Camera
@onready var falo: OmniLight3D = $Falo/LuceFalo

func _ready() -> void:
	var w := get_window()
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	w.title = "Temporama - La piazzetta"
	for f: Node3D in [eroe, $AnzianoCorpo/Anziano, $ContadinaCorpo/Contadina]:
		vesti(f)
	for a in corpo.get_node("Braccio_dx").get_children():
		if str(a.name).begins_with("Arma_"):
			a.visible = str(a.name) == "Arma_bastone"
	(corpo.get_node("Mantello") as Node3D).visible = false
	rifinisci()
	for q: String in ["AnzianoCorpo/Anziano", "ContadinaCorpo/Contadina"]:
		var m := get_node(q + "/Mosse") as AnimationPlayer
		if m.has_animation("fermo"):
			m.play("fermo")
	var mi := MeshInstance3D.new()
	mi.name = "MantelloVivo"
	mi.mesh = telo
	mi.material_override = load("res://scenes/piazzetta/materiali/mantello.tres")
	mi.top_level = true
	mi.extra_cull_margin = 4.0
	add_child(mi)
	k.rotation.y = giro
	mosse.play("fermo")
	mantello_nuovo()
	cam_p = k.position
	misure(0)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scatti="):
			scatti(a.trim_prefix("--scatti="))
		elif a == "--misura":
			misura()

# ogni pezzo della figura prende la materia vera al posto della tinta piatta
func vesti(f: Node3D) -> void:
	for m: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		var o: Material = m.material_override
		if o == null and m.mesh != null and m.mesh.get_surface_count() > 0:
			o = m.get_active_material(0)
		if not o is ShaderMaterial:
			continue
		var nome := str(o.resource_name)
		if nome == "":
			nome = str(m.name).get_slice("_", 0).to_lower()
		var dove := "res://scenes/piazzetta/materiali/%s.tres" % MATERIE.get(nome, "")
		if str(f.get_path_to(m)).contains("Testa") and nome == "nero" and f == eroe:
			dove = "res://scenes/piazzetta/materiali/fig_buio.tres"
		if MATERIE.has(nome):
			m.material_override = load(dove)
			continue
		if not usati.has(nome):
			var c = (o as ShaderMaterial).get_shader_parameter("col")
			var n := (load("res://scenes/piazzetta/materiali/fig_viola.tres") as ShaderMaterial).duplicate() as ShaderMaterial
			n.set_shader_parameter("tinta", c if c != null else Color(0.4, 0.35, 0.3))
			usati[nome] = n
		m.material_override = usati[nome]

func pezzo(padre: Node3D, me: Mesh, mat: String, pos: Vector3, rot := Vector3.ZERO, sc := Vector3.ONE) -> void:
	var m := MeshInstance3D.new()
	m.mesh = me
	m.material_override = load("res://scenes/piazzetta/materiali/%s.tres" % mat)
	m.position = pos
	m.rotation = rot
	m.scale = sc
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	padre.add_child(m)

# Kilgore rifinito: fermaglio e catena sulle spalle, cintura con borse, dita vere sulle mani, spallacci
func rifinisci() -> void:
	var bx := BoxMesh.new()
	bx.size = Vector3.ONE
	var sf := SphereMesh.new()
	sf.radius = 0.5; sf.height = 1.0; sf.radial_segments = 6; sf.rings = 3
	var an := TorusMesh.new()
	an.inner_radius = 0.23; an.outer_radius = 0.275; an.rings = 10; an.ring_segments = 4
	pezzo(corpo, an, "fig_cuoio", Vector3(0, 0.34, 0), Vector3.ZERO, Vector3(1.0, 1.5, 0.92))
	pezzo(corpo, bx, "fig_oro", Vector3(0, 0.34, 0.25), Vector3.ZERO, Vector3(0.10, 0.09, 0.03))
	pezzo(corpo, bx, "fig_cuoio", Vector3(0.21, 0.27, 0.15), Vector3(0, 0.9, 0.1), Vector3(0.11, 0.13, 0.08))
	pezzo(corpo, bx, "fig_cuoio", Vector3(-0.22, 0.28, 0.10), Vector3(0, -1.1, 0), Vector3(0.09, 0.11, 0.07))
	for s: float in [-1.0, 1.0]:
		pezzo(corpo, sf, "fig_rosso", Vector3(s * 0.24, 0.80, -0.03), Vector3(0, 0, -s * 0.5), Vector3(0.24, 0.11, 0.27))
		pezzo(corpo, sf, "fig_oro", Vector3(s * 0.17, 0.82, 0.11), Vector3.ZERO, Vector3(0.065, 0.05, 0.065))
	for lato: String in ["Braccio_sx", "Braccio_dx"]:
		var br := corpo.get_node(lato) as Node3D
		for m in br.get_children():
			if m is MeshInstance3D and str(m.name).begins_with("Nero"):
				for i in 4:
					pezzo(m, bx, "fig_cuoio", Vector3(-0.036 + i * 0.024, -0.035, 0.035), Vector3(0.7, 0, (i - 1.5) * 0.12), Vector3(0.018, 0.018, 0.075))

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	var d := auto
	if libera and auto == Vector3.ZERO:
		var gx := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
		var gy := Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
		d = Vector3(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)), 0,
			float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
		if Vector2(gx, gy).length() > 0.25:
			d = Vector3(gx, 0, gy)
	var corre := Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0, JOY_BUTTON_B)
	vel = vel.lerp(d.limit_length() * (7.5 if corre else 4.6), 1.0 - exp(-dt * 11.0))
	k.velocity = vel
	k.move_and_slide()
	k.position = Vector3(clampf(k.position.x, -17.0, 17.0), 0.06, clampf(k.position.z, -10.0, 10.5))
	var passo := k.get_real_velocity().length()
	if d.length() > 0.1:
		giro = lerp_angle(giro, atan2(d.x, d.z), 1.0 - exp(-dt * 12.0))
	k.rotation.y = giro
	var an := "cammina" if passo > 0.5 else "fermo"
	if mosse.current_animation != an:
		mosse.play(an, 0.12)
	mosse.speed_scale = clampf(passo / 3.6, 0.8, 2.2) if an == "cammina" else 1.0
	mantello(dt)
	# il fuoco respira: forza e posizione della luce si muovono, e con loro tutte le ombre
	var t := Time.get_ticks_msec() * 0.001
	var f := 0.86 + 0.10 * sin(t * 7.3) + 0.07 * sin(t * 13.1 + 1.0) + 0.05 * sin(t * 23.7)
	falo.light_energy = 9.0 * f
	falo.position = Vector3(sin(t * 5.1) * 0.10 + sin(t * 11.3) * 0.05, 1.35 + sin(t * 8.7) * 0.10, cos(t * 6.3) * 0.10)
	for m: String in ["acqua", "erba"]:
		var sm := load("res://scenes/piazzetta/materiali/%s.tres" % m) as ShaderMaterial
		sm.set_shader_parameter("passo", k.position)
		if m == "acqua":
			sm.set_shader_parameter("passo_k", clampf(passo / 4.0, 0.0, 1.0))
			sm.set_shader_parameter("fuoco_k", f)
	# i paesani girano la testa verso Kilgore quando si avvicina
	for q: String in ["AnzianoCorpo/Anziano", "ContadinaCorpo/Contadina"]:
		var te := get_node_or_null(q + "/Verso/Corpo/Testa") as Node3D
		if te:
			var di := te.get_parent_node_3d().global_transform.affine_inverse() * (k.global_position + Vector3.UP * 1.8)
			var ang := clampf(atan2(di.x, di.z), -1.1, 1.1) if k.position.distance_to(te.global_position) < 5.5 else 0.0
			te.rotation.y = lerp_angle(te.rotation.y, ang, 1.0 - exp(-dt * 5.0))
	camera(dt)

# cambia insieme i pixel dello schermo e quelli dipinti sulle superfici
func misure(i: int) -> void:
	mis = i
	get_window().content_scale_size = MISURE[i]
	for m: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		var sm := m.material_override as ShaderMaterial
		if sm == null or sm.shader == null:
			continue
		if sm.shader.resource_path.ends_with("piazzetta_materia.gdshader"):
			if not grane.has(sm):
				var t = sm.get_shader_parameter("texel")
				grane[sm] = t if t != null else 16.0
			sm.set_shader_parameter("texel", grane[sm] * GRANA[i])
		elif sm.shader.resource_path.ends_with("piazzetta_acqua.gdshader"):
			sm.set_shader_parameter("grana", GRANA[i])

func camera(dt: float) -> void:
	cam_p = cam_p.lerp(Vector3(clampf(k.position.x, -4.5, 4.5), 0, clampf(k.position.z, -3.5, 3.5)), 1.0 - exp(-dt * 5.0))
	var a := deg_to_rad(TILTS[tilt])
	var px := 19.6 / MISURE[mis].y
	var c := Vector3(snappedf(cam_p.x, px), 0, snappedf(cam_p.z, px))
	cam.position = c + Vector3(0, sin(a), cos(a)) * 28.0
	cam.rotation = Vector3(-a, 0, 0)

func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and not e.is_echo():
		match (e as InputEventKey).physical_keycode:
			KEY_F3:
				misure((mis + 1) % MISURE.size())
			KEY_F4:
				tilt = (tilt + 1) % TILTS.size()
			KEY_ESCAPE:
				get_tree().quit()

# ---------------------------------------------------------------- mantello: una stoffa vera, legata alle spalle

func attacco(i: int) -> Vector3:
	var a := (float(i) / (NC - 1) - 0.5) * 2.0
	return corpo.global_transform * Vector3(a * 0.30, 0.83 - absf(a) * 0.05, -0.13 + absf(a) * 0.10)

func mantello_nuovo() -> void:
	p.resize(NC * NR)
	riposo.clear()
	var dietro := -k.global_transform.basis.z
	for r in NR:
		for i in NC:
			p[r * NC + i] = attacco(i) + Vector3.DOWN * r * 0.17 + dietro * r * 0.07
	pv = p.duplicate()

func mantello(dt: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var ce := k.global_position
	var lat := k.global_transform.basis.x
	for r in NR:
		for i in NC:
			var q := r * NC + i
			if r == 0:
				p[q] = attacco(i)
				continue
			var o := p[q]
			var v := (o - pv[q]) * 0.94
			var raf := 0.5 + 0.5 * sin(t * 0.8 - o.x * 0.35)
			v += Vector3(1.6 + 1.9 * raf + sin(t * 5.0 + i * 0.9) * 1.3, -7.5, sin(t * 4.1 + r + i * 0.6) * 1.8) * dt * dt
			pv[q] = o
			p[q] = o + v
	for giro_v in 5:
		for r in NR:
			for i in NC:
				var q := r * NC + i
				var lar := 0.135 * (1.0 + r * 0.085)
				if i < NC - 1:
					lega(q, q + 1, lar, r == 0, r == 0)
				if r < NR - 1:
					lega(q, q + NC, 0.175, r == 0, false)
				if r < NR - 2:
					lega(q, q + NC * 2, 0.33, r == 0, false)
		for q in range(NC, NC * NR):              # non entra nel corpo ne' nel suolo
			var o := p[q]
			var h := o.y - ce.y
			var rg := 0.34 if h > 0.9 else 0.42
			var dd := Vector2(o.x - ce.x, o.z - ce.z)
			if h < 1.5 and dd.length() < rg:
				dd = (dd if dd.length() > 0.01 else Vector2(-k.global_transform.basis.z.x, -k.global_transform.basis.z.z)).normalized() * rg
				o.x = ce.x + dd.x
				o.z = ce.z + dd.y
			o.y = maxf(o.y, 0.09)
			p[q] = o
	var vv := PackedVector3Array()
	var uu := PackedVector2Array()
	for r in NR - 1:
		for i in NC - 1:
			for e: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				vv.append(p[(r + e.y) * NC + i + e.x])
				uu.append(Vector2((i + e.x) * 0.14, (r + e.y) * 0.17))
	var nn := PackedVector3Array()
	for i in range(0, vv.size(), 3):
		var no := (vv[i + 2] - vv[i]).cross(vv[i + 1] - vv[i]).normalized()
		nn.append_array([no, no, no])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = vv
	a[Mesh.ARRAY_NORMAL] = nn
	a[Mesh.ARRAY_TEX_UV] = uu
	telo.clear_surfaces()
	telo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)

func lega(a: int, b: int, l: float, fa: bool, fb: bool) -> void:
	if fa and fb:
		return
	var d := p[b] - p[a]
	var lu := maxf(d.length(), 0.0001)
	d *= (lu - l) / lu
	if fa:
		p[b] -= d
	elif fb:
		p[a] += d
	else:
		p[a] += d * 0.5
		p[b] -= d * 0.5

# ---------------------------------------------------------------- prove

func aspetta(s: float) -> void:
	await get_tree().create_timer(s).timeout

func scatto(dove: String, nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dove + "/" + nome + ".png")

func scatti(dove: String) -> void:
	libera = false
	await aspetta(2.5)
	await scatto(dove, "1_fermo")
	auto = Vector3(-1, 0, 0.12)
	await aspetta(1.0)
	await scatto(dove, "2_cammina")
	await aspetta(0.6)
	auto = Vector3(-0.7, 0, -0.7)
	await aspetta(0.8)
	await scatto(dove, "3_ovest")
	auto = Vector3.ZERO
	k.position = Vector3(3.6, 0.06, -3.0)
	mantello_nuovo()
	await aspetta(1.5)
	await scatto(dove, "4_nord")
	tilt = 1
	await aspetta(0.6)
	await scatto(dove, "5_inclinata")
	misure(1)
	await aspetta(0.4)
	await scatto(dove, "6_inclinata_480")
	tilt = 0
	await aspetta(0.4)
	await scatto(dove, "7_alto_480")
	get_tree().quit()

func misura() -> void:
	libera = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var env: Environment = $Aria.environment
	await aspetta(3.0)
	for c: String in ["tutto", "senza rimbalzo", "senza nebbia", "senza occlusione", "senza ombra del fuoco", "senza luna"]:
		match c:
			"senza rimbalzo": env.sdfgi_enabled = false
			"senza nebbia": env.volumetric_fog_enabled = false
			"senza occlusione": env.ssao_enabled = false
			"senza ombra del fuoco": falo.shadow_enabled = false
			"senza luna": ($Luna as DirectionalLight3D).shadow_enabled = false
		await aspetta(0.7)
		var t0 := Time.get_ticks_usec()
		for i in 120:
			await get_tree().process_frame
		print("MISURA %-24s %6.1f fps" % [c, 120.0e6 / (Time.get_ticks_usec() - t0)])
	get_tree().quit()
