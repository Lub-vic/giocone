extends SceneTree
## Le capsule (copertine) del gioco: un set apposta coi modelli veri, senza caricare il mondo. Il viandante contro una luna che
## si sta sfaldando in strisce al neon, il villaggio sotto, Kilgore di spalle.
## godot --path godot --script res://scripts/capsule.gd -- C:/cartella [nome ...]

# nome: misura, camera (posizione, verso dove guarda, obiettivo), luna (centro e raggio in altezze di schermo, dal centro), logo (centro 0..1, larghezza 0..1), viandante, Kilgore
const FORMATI := {
	"studio_1920x1080": {"m": Vector2i(1920, 1080), "cam": Vector3(0, 2.2, 31), "guarda": Vector3(0, 7.2, 0), "fov": 34.0, "luna": Vector3(0.20, -0.13, 0.35), "logo": Vector3(0.5, 0.80, 0.70), "via": Vector3(1.5, 0, 0), "k": Vector3(-6.4, 3.1, 15), "studio": 0.135},
	"principale_1232x706": {"m": Vector2i(1232, 706), "cam": Vector3(0, 2.2, 31), "guarda": Vector3(0, 7.6, 0), "fov": 34.0, "luna": Vector3(0.20, -0.10, 0.36), "logo": Vector3(0.5, 0.845, 0.86), "via": Vector3(1.5, 0, 0), "k": Vector3(-5.4, 2.75, 15)},
	"orizzontale_920x430": {"m": Vector2i(920, 430), "cam": Vector3(0, 2.2, 31), "guarda": Vector3(0, 7.9, 0), "fov": 31.0, "luna": Vector3(0.62, -0.08, 0.40), "logo": Vector3(0.315, 0.40, 0.57), "via": Vector3(9.8, 0, 0), "k": Vector3(-4.2, 1.95, 17)},
	"piccola_462x174": {"m": Vector2i(462, 174), "cam": Vector3(0, 3.5, 31), "guarda": Vector3(0, 8.6, 0), "fov": 26.0, "luna": Vector3(0.80, -0.04, 0.44), "logo": Vector3(0.315, 0.46, 0.60), "via": Vector3(10.6, 0, 0), "k": Vector3(-40, 0, 14)},
	"verticale_748x896": {"m": Vector2i(748, 896), "cam": Vector3(0, 2.2, 31), "guarda": Vector3(0, 8.0, 0), "fov": 40.0, "luna": Vector3(0.03, -0.13, 0.30), "logo": Vector3(0.5, 0.865, 0.92), "via": Vector3(-0.8, 0, 0), "k": Vector3(-3.3, 2.9, 15)},
	"itch_630x500": {"m": Vector2i(630, 500), "cam": Vector3(0, 2.2, 31), "guarda": Vector3(0, 7.4, 0), "fov": 36.0, "luna": Vector3(0.10, -0.12, 0.33), "logo": Vector3(0.5, 0.86, 0.92), "via": Vector3(0.0, 0, 0), "k": Vector3(-4.4, 2.8, 15)},
}

const CIELO := "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 luna; uniform float ratio;
float h(vec2 p){ vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x), mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x), f.y); }
float fb(vec2 p){ return n(p)*0.5 + n(p*2.1)*0.27 + n(p*4.3)*0.15 + n(p*8.7)*0.08; }
void fragment(){
	vec2 p = (SCREEN_UV - 0.5) * vec2(ratio, 1.0);
	float y = SCREEN_UV.y;
	vec3 c = mix(vec3(0.008,0.012,0.040), vec3(0.030,0.045,0.130), smoothstep(0.0,0.45,y));
	c = mix(c, vec3(0.150,0.040,0.190), smoothstep(0.40,0.70,y));
	c = mix(c, vec3(0.520,0.085,0.200), smoothstep(0.64,0.86,y));
	c = mix(c, vec3(0.80,0.26,0.13), smoothstep(0.80,0.97,y));
	float nu = fb(vec2(p.x*2.2, p.y*6.5) + 3.0);
	c *= 0.62 + 0.75 * smoothstep(0.30, 0.70, nu);
	c *= 0.34;
	vec2 sp = floor(p * 170.0 + 400.0); float st = h(sp);
	c += vec3(0.40,0.50,0.7) * step(0.9965, st) * (1.0 - smoothstep(0.25, 0.62, y));
	vec2 d = p - luna.xy; float r = length(d) / luna.z;
	c += vec3(0.20,0.34,0.62) * exp(-max(r-1.0,0.0) * 3.4) * 0.30;
	float v = d.y / luna.z;                                   // -1 in alto, 1 in basso
	float sfalda = smoothstep(-0.15, 1.0, v);
	float riga = fract(v * 7.0);
	float taglio = step(sfalda * 0.62, riga);                 // le strisce si aprono verso il basso
	float fila = floor(v * 7.0);
	float scarto = (v > -0.05 ? (h(vec2(fila, 4.0)) - 0.5) * 0.34 * sfalda : 0.0);
	float disco = smoothstep(1.0, 0.985, length(vec2(d.x / luna.z - scarto, v)));
	vec3 lc = mix(vec3(0.80,0.90,1.0), vec3(1.0,0.30,0.62), smoothstep(-0.10, 0.45, v));
	lc = mix(lc, vec3(1.0,0.62,0.22), smoothstep(0.45, 1.0, v));
	lc *= 1.0 - 0.34 * smoothstep(0.50, 0.66, fb(d / luna.z * 1.7 + 11.0)) * (1.0 - smoothstep(0.0, 0.5, v));
	c = mix(c, lc, disco * (v > -0.05 ? taglio : 1.0));
	ALBEDO = c;
}"

var mat: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _pezzo(padre: Node3D, nome: String, tr := Transform3D.IDENTITY) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = SorpreseModelli.maglia(nome)
	mi.material_override = mat
	mi.transform = tr
	padre.add_child(mi)
	return mi


func _oggetto(padre: Node3D, nome: String, p: Vector3, giro: float, sc := 1.0) -> void:
	var o: Node3D = load("res://scenes/oggetti/%s.tscn" % nome).instantiate()
	padre.add_child(o)
	o.position = p
	o.rotation.y = giro
	o.scale = Vector3.ONE * sc
	for x in o.find_children("*", "MeshInstance3D", true, false):
		(x as MeshInstance3D).material_override = mat


## il viandante in posa: un passo lungo, la zampa davanti sollevata, la testa che guarda in giu'
func _viandante(padre: Node3D) -> void:
	var y := 10.4
	var corpo := Transform3D(Basis(Vector3.RIGHT, -0.04) * Basis(Vector3.BACK, 0.05), Vector3(0, y, 0))
	_pezzo(padre, "viandante", corpo)
	_pezzo(padre, "viandante_testa", corpo * Transform3D(Basis(Vector3.UP, 0.42) * Basis(Vector3.RIGHT, 0.62), SorpreseViandante.NUCA))
	_pezzo(padre, "viandante_coda", corpo * Transform3D(Basis(Vector3.RIGHT, 0.12), SorpreseViandante.CODA))
	_pezzo(padre, "viandante_campana", corpo * Transform3D(Basis(Vector3.RIGHT, 0.12), SorpreseViandante.GANCIO))
	for i in 14:
		_pezzo(padre, "viandante_brandello_%d" % i, corpo * Transform3D(Basis(Vector3.RIGHT, 0.10 + 0.12 * sin(i * 2.0)), SorpreseForme.brandello(i)[0]))
	for i in 3:
		var r: Array = SorpreseViandante.CORDE[i]
		var a: Vector3 = corpo * (r[0] as Vector3)
		var b := a + Vector3(0.10, -float(r[1]), 0.55 - 0.25 * i)
		Sorpresa._osso(_pezzo(padre, "viandante_corda"), a, b)
		_pezzo(padre, "viandante_croce", Transform3D(Basis(Vector3.UP, 1.1) * Basis(Vector3.RIGHT, 0.12), b)).scale = Vector3.ONE * 1.35
	for z: Array in [[2.6, -2.3, Vector3(-2.4, 0, 1.2), 0.0], [2.6, 2.3, Vector3(2.5, 3.4, 5.2), 1.0], [-2.6, -2.3, Vector3(-2.5, 0, -4.2), 0.0], [-2.6, 2.3, Vector3(2.4, 0, -1.6), 0.0]]:
		var anca := corpo * Vector3(float(z[1]) * 0.45, 0.6, float(z[0]) * 0.55)
		var piede: Vector3 = z[2]
		var gin := anca.lerp(piede, 0.46) + Vector3(signf(z[1]) * 1.9, 1.5 + float(z[3]) * 1.0, signf(z[0]))
		Sorpresa._osso(_pezzo(padre, "coscia"), anca, gin)
		Sorpresa._osso(_pezzo(padre, "stinco"), gin, piede + Vector3(0, 0.3, 0))
		_pezzo(padre, "piede", Transform3D(Basis(Vector3.RIGHT, 0.7 * float(z[3])), piede))


func _run() -> void:
	var arg := OS.get_cmdline_user_args()
	W3D.add_globals()
	RenderingServer.global_shader_parameter_set("w3d_player", Vector3(0, 0, 500))
	RenderingServer.global_shader_parameter_set("w3d_elev_info", Vector4.ZERO)
	mat = LabOggetti.materiale()
	for k: Array in [["curve", 0.0], ["fade_a", 90000.0], ["fade_b", 99000.0], ["hero_see", 0.0], ["ground_follow", 0.0], ["hero_glow", 0.0], ["floor_min", 0.08]]:
		mat.set_shader_parameter(k[0], k[1])
	for nome: String in FORMATI:
		if arg.size() > 1 and not arg.slice(1).has(nome):
			continue
		var f: Dictionary = FORMATI[nome]
		var m: Vector2i = f["m"]
		var piu := 2 if m.x > 700 else 4
		var vp := SubViewport.new()
		vp.size = m * piu
		vp.own_world_3d = true
		vp.msaa_3d = Viewport.MSAA_4X
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		_scena(vp, f, float(m.x) / m.y)
		var tx: Texture2D = load("res://assets/ui/titolo.png")
		var lg: Vector3 = f["logo"]
		var larga := lg.z * m.x * piu
		var alone := TextureRect.new()      # un'ombra morbida: il nome si legge su qualunque fondo
		var gr := GradientTexture2D.new()
		gr.fill = GradientTexture2D.FILL_RADIAL
		gr.fill_from = Vector2(0.5, 0.5)
		gr.fill_to = Vector2(1.0, 0.5)
		gr.gradient = Gradient.new()
		gr.gradient.set_color(0, Color(0.01, 0.0, 0.03, 0.80))
		gr.gradient.set_color(1, Color(0.01, 0.0, 0.03, 0.0))
		alone.texture = gr
		alone.stretch_mode = TextureRect.STRETCH_SCALE
		alone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var alta := larga * tx.get_height() / tx.get_width()
		var centro := Vector2(lg.x, lg.y) * Vector2(m * piu)
		alone.size = Vector2(larga * 1.35, alta * 2.8)
		alone.position = centro - alone.size * 0.5
		vp.add_child(alone)
		var t := TextureRect.new()
		t.texture = tx
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.size = Vector2(larga, alta)
		t.position = centro - t.size * 0.5
		vp.add_child(t)
		if f.has("studio"):      # il marchio dello studio, piccolo, in alto a sinistra, sul cielo
			var st := TextureRect.new()
			st.texture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://").path_join("../promozione/capsule/nuclear_studio_logo.png")))
			st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			st.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			st.size = Vector2(1.0, float(st.texture.get_height()) / st.texture.get_width()) * float(f["studio"]) * m.x * piu
			st.position = Vector2(44, 38) * piu
			st.modulate.a = 0.88
			vp.add_child(st)
		for k in 12:
			await process_frame
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(m.x, m.y, Image.INTERPOLATE_LANCZOS)
		im.save_png("%s/%s.png" % [arg[0], nome])
		print("CAPSULA ", nome)
		vp.queue_free()
	quit()


func _scena(vp: SubViewport, f: Dictionary, ratio: float) -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.42, 0.40, 0.85)
	e.ambient_light_energy = 0.12
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_bloom = 0.04
	e.fog_enabled = true
	e.fog_light_color = Color(0.36, 0.07, 0.20)
	e.fog_density = 0.0
	we.environment = e
	vp.add_child(we)
	var cam := Camera3D.new()
	cam.fov = f["fov"]
	cam.far = 500.0
	vp.add_child(cam)
	cam.look_at_from_position(f["cam"], f["guarda"], Vector3.UP)
	var cielo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1200, 1200)
	cielo.mesh = q
	var ms := ShaderMaterial.new()
	ms.shader = Shader.new()
	ms.shader.code = CIELO
	ms.set_shader_parameter("luna", f["luna"])
	ms.set_shader_parameter("ratio", ratio)
	cielo.material_override = ms
	cielo.position = Vector3(0, 0, -400)
	cam.add_child(cielo)
	# luci: la luna dietro stacca la sagoma, il neon morde da destra, il fuoco del villaggio da sotto
	for l: Array in [[Vector3(-0.35, PI + 0.35, 0), Color(0.55, 0.72, 1.0), 1.5], [Vector3(-0.15, 1.25, 0), Color(1.0, 0.25, 0.60), 0.24], [Vector3(-0.35, -0.85, 0), Color(0.45, 0.55, 1.0), 0.14]]:
		var s := DirectionalLight3D.new()
		s.rotation = l[0]
		s.light_color = l[1]
		s.light_energy = l[2]
		s.shadow_enabled = l == null
		vp.add_child(s)
	var fuoco := OmniLight3D.new()
	fuoco.light_color = Color(1.0, 0.50, 0.18)
	fuoco.light_energy = 2.2
	fuoco.omni_range = 16.0
	fuoco.position = (f["via"] as Vector3) + Vector3(0, 3.0, 5)
	vp.add_child(fuoco)
	var v := Node3D.new()
	v.position = f["via"]
	v.rotation.y = 1.02
	vp.add_child(v)
	_viandante(v)
	var paese := Node3D.new()
	vp.add_child(paese)
	var rn := RandomNumberGenerator.new()
	rn.seed = 12
	var suolo := MeshInstance3D.new()      # il colle davanti, quasi nero
	var pm := SphereMesh.new()
	pm.radius = 60.0
	pm.height = 120.0
	pm.radial_segments = 96
	pm.rings = 64
	suolo.mesh = pm
	suolo.position = Vector3(0, -60.05, 6)
	var ns := StandardMaterial3D.new()
	ns.albedo_color = Color(0.016, 0.012, 0.030)
	ns.roughness = 1.0
	ns.metallic_specular = 0.0
	suolo.material_override = ns
	vp.add_child(suolo)
	for i in 11:
		_oggetto(paese, "casa/casa_%d" % (1 + (i * 7) % 20), Vector3(-25 + i * 5.0 + rn.randf_range(-0.8, 0.8), -0.9 - absf(i - 5) * 0.35, -7.0 + rn.randf_range(-3, 2)), rn.randf_range(-0.7, 0.7))
	for i in 7:
		_oggetto(paese, "albero_secco/albero_secco_%d" % (1 + i % 5), Vector3(-19 + i * 6.3, -0.8, 3.0 + rn.randf_range(-2, 3)), rn.randf() * TAU, 1.0)
	for i in 6:
		_oggetto(paese, "croce/croce_%d" % (1 + i % 5), Vector3(-9 + i * 3.6, -0.6, 11.0 + rn.randf_range(-1, 2)), rn.randf_range(-0.4, 0.4))
	var k: Node3D = load("res://scenes/personaggi/%seroe.tscn" % ("inquieti/" if ResourceLoader.exists("res://scenes/personaggi/inquieti/eroe.tscn") else "")).instantiate()
	k.position = f["k"]
	for n in 26:      # lo sperone di roccia su cui sta: massi storti, piu' larghi in basso
		var giu := n / 26.0
		var bm := BoxMesh.new()
		bm.size = Vector3(rn.randf_range(0.8, 1.3), rn.randf_range(0.7, 1.5), rn.randf_range(0.8, 1.3)) * (1.0 + giu * 1.3)
		var sper := MeshInstance3D.new()
		sper.mesh = bm
		sper.material_override = ns
		var a := rn.randf() * TAU
		sper.position = k.position + Vector3(cos(a) * giu * 1.9, -0.62 - giu * 5.0, sin(a) * giu * 1.6)
		sper.rotation = Vector3(rn.randf_range(-0.5, 0.5), rn.randf() * TAU, rn.randf_range(-0.5, 0.5)) * (0.25 if n < 3 else 1.0)
		vp.add_child(sper)
	k.rotation.y = PI + 0.25      # di spalle, verso la cosa
	k.scale = Vector3.ONE * 1.25
	vp.add_child(k)
	var ap := k.find_child("Mosse", true, false) as AnimationPlayer
	if ap != null:
		print("MOSSE ", ap.get_animation_list())
		if ap.has_animation("fermo"):
			ap.play("fermo")
	var verga := OmniLight3D.new()
	verga.light_color = Color(0.45, 0.60, 1.0)
	verga.light_energy = 0.7
	verga.omni_range = 5.0
	verga.position = k.position + Vector3(0.7, 1.9, 0)
	vp.add_child(verga)
