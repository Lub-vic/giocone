extends CanvasLayer
## BASE COMUNE DEI MEZZI (la guida in auto, car_drive.gd, la estende).
## VOLO IN UFO (prova dal menu debug): l'UFO siamo noi e si sorvola tutto il mondo. Levetta sinistra vola, levetta
## destra muove il mirino; laser e oggetti del Cronotone buttati giu' su case e mostri. Con l'apparecchio si puo'
## riavvolgere il tempo di qualche secondo (come entrera' nella trama si decidera'). Tutto e' temporaneo: all'uscita
## case e mostri tornano com'erano e il salvataggio non cambia.
## L'eroe resta nascosto e segue l'UFO: cosi' il mondo si carica e i mostri compaiono dove si vola.

const SPEED := 17.0            # unita' al secondo (1 unita' = 1 cella)
const TURBO := 27.0
const ALTITUDE := 10.5         # la quota delle cutscene dell'ufo
const AIM_MAX := 19.0          # distanza massima del mirino dall'ufo
const AIM_SPEED := 24.0
const FADE := 46.0             # raggio visibile del mondo mentre si vola

const LASER_DPS := 75.0
const LASER_RADIUS := 1.1
const LASER_HEAT := 0.27       # al secondo di fuoco
const LASER_COOL := 0.42
const LASER_GIRO := 2.1        # il suono dura 2,5 secondi: prima che finisca attacca l'altra voce

## i mostri sotto tiro devono morire: ogni colpo toglie almeno questa parte della loro vita
const LASER_BITE := 0.2        # ogni decimo di secondo di laser: mezzo secondo per abbatterne uno
const BOMB_BITE := 1.0         # un oggetto che li centra li abbatte
const FIRE_BITE := 0.15
const BIG_BITE := 0.2          # quanto di tutto questo vale contro custodi e campioni
const HIT_STAGGER := 0.35      # chi e' colpito barcolla, non scappa subito fuori tiro

const DROP_CD := 0.5
const DROP_TIME := 0.75
## oggetti del Cronotone usati come bombe: [id, nome, raggio, danno, ritardo, secondi di fiamme, stordisce, peso]
const BOMBS := [
	["greco", "FUOCO GRECO", 4.2, 45.0, 0.0, 4.0, 0.0, 20],
	["mina", "MINA MAGNETICA", 5.0, 150.0, 0.9, 0.0, 0.0, 16],
	["catapulta", "CATAPULTA TASCABILE", 3.0, 210.0, 0.0, 0.0, 0.0, 14],
	["fumo", "GRANATA FUMOGENA", 7.0, 8.0, 0.0, 0.0, 6.0, 10],
	["tostapane", "TOSTAPANE", 2.6, 70.0, 0.0, 0.0, 0.0, 16],
	["lampadario", "LAMPADARIO", 3.2, 95.0, 0.0, 0.0, 0.0, 14],
	["tank", "CARRARMATO", 4.6, 320.0, 0.0, 0.0, 0.0, 6],
]
## bersagli del mondo: [vita, raggio]
const TARGETS := {
	"house": [100.0, 3.0], "chapel": [220.0, 3.4], "mausoleum": [150.0, 2.0],
	"tree": [22.0, 0.8], "fence": [6.0, 0.5],
	"lamp": [10.0, 0.45], "sign": [8.0, 0.5], "bush": [8.0, 0.7], "bench": [8.0, 0.8], "cart": [18.0, 1.1], "woodpile": [14.0, 0.9], "barrel": [8.0, 0.6], "crate": [8.0, 0.6], "hay": [8.0, 0.9],
	"rock": [45.0, 1.0], "log": [12.0, 1.0], "grave": [18.0, 0.7], "scarecrow": [8.0, 0.6], "well": [60.0, 1.1], "gallows": [40.0, 1.4],
	"pyre": [25.0, 1.2], "ruin": [90.0, 2.0], "field": [14.0, 2.6], "veg": [10.0, 2.2], "cathedral": [900.0, 8.0], "reed_clump": [6.0, 0.8],
	"pine": [22.0, 0.9], "oak": [26.0, 1.2], "cypress": [18.0, 0.7], "charred_tree": [14.0, 0.8], "mangrove": [22.0, 1.1], "snow_pine": [22.0, 0.9], "willow": [24.0, 1.1],
}
const HUGE := 9.0              # le strutture piu' grandi di cosi' si sbriciolano una zona alla volta
const WALL_HP := 80.0
const WALL_HOLE := 2.4
const BUILDINGS := ["house", "chapel", "mausoleum"]

const REWIND_SPAN := 10.0      # secondi di storia che si possono ripercorrere
const REWIND_RATE := 2.0       # quanto corre il tempo all'indietro
const REWIND_FULL := 8.0       # secondi riavvolgibili con la carica piena
const REWIND_RECHARGE := 22.0

var main
var sk: W3DSkin
var view_radius := FADE          # raggio visibile del mondo
var aim_max := AIM_MAX
var bomb_arc := 0.0              # quanto salgono le bombe prima di cadere
var intro := "SORVOLA IL MONDO: LASER E OGGETTI DEL CRONOTONE"
var has_device := false
var at := Vector2.ZERO          # ufo, in unita' del mondo 3D
var vel := Vector2.ZERO
var aim := Vector2(0, 8)        # mirino rispetto all'ufo
var ground := 0.0
var clock := 0.0
var saved := {}
var root: Node3D
var ship: MeshInstance3D
var shadow: MeshInstance3D
var reticle: Node3D
var beam: Node3D
var beam_core: MeshInstance3D
var beam_glow: MeshInstance3D
var beam_halo: MeshInstance3D
var beam_spot: MeshInstance3D
var beam_beads: Array = []
var beam_light: OmniLight3D
var beam_arc_t := 0.0
var ctl: Control
var laser_on := false
var heat := 0.0
var overheated := false
var laser_tick := 0.0
var drop_cd := 0.0
var next_bomb := 0
var bombs: Array = []           # in caduta: {i, from, to, t, node}
var fires: Array = []           # zone in fiamme: {p, r, left, tick}
var damage := {}                # id bersaglio -> vita rimasta
var gone := {}                  # id bersaglio -> descrizione di cio' che e' stato distrutto
var frozen: Array = []          # oggetti a terra fermati durante il volo
var dead: Array = []            # mostri abbattuti: {e, parent}
var moods := {}                 # mostro -> {dir, t, stun}
var history: Array = []         # [tempo, ufo, mirino]
var events: Array = []          # [tempo, tipo, dati]
var energy := 1.0
var rewinding := false
var count_buildings := 0
var count_monsters := 0
var note := ""
var note_t := 0.0
var sfx_t := 0.0
var urti: UfoUrti                # le grandi strutture alla quota dell'ufo (nullo per l'auto, che ha le sue)
var urto_cd := 0.0
var voci: Array = []             # il suono del raggio: due voci che si danno il cambio finche' si spara
var voce := 0
var prepara_t := 0.0             # le grandi strutture vicine si preparano agli squarci (W3DVivo)


func setup(m, with_device: bool) -> void:
	main = m
	has_device = with_device
	sk = m.skin as W3DSkin
	layer = 70


func _ready() -> void:
	var p: Player = main.player
	saved = {"visible": p.visible, "process": p.is_processing(), "physics": p.is_physics_processing(), "curve": sk.curve, "shadows": sk.sun.shadow_enabled}
	sk.sun.shadow_enabled = false      # dall'alto si notano poco e costano un quarto dei disegni
	at = p.position / 16.0
	ground = sk.elev_at(at.x, at.y)
	p.visible = false
	p.set_process(false)
	p.set_physics_process(false)
	for n in main.fx.get_children():      # niente proiettili o pozze rimasti a meta'
		if n is PArrow or n is Hazard:
			n.queue_free()
	root = Node3D.new()
	root.name = "UfoFlight"
	sk.vp.add_child(root)
	_build_models()
	next_bomb = _roll_bomb()
	ctl = Control.new()
	ctl.set_anchors_preset(Control.PRESET_FULL_RECT)
	ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ctl.draw.connect(_draw_hud)
	add_child(ctl)
	_say(intro)


## rimette tutto com'era: case, mostri, eroe e telecamera
func shutdown() -> void:
	if urti != null:
		urti.chiudi()
		urti = null
	for b in bombs:
		_free(b["node"])
	bombs.clear()
	fires.clear()
	W3DVivo.rimetti_tutto(sk)
	gone.clear()
	count_buildings = 0
	for d in dead:
		_revive(d)
	dead.clear()
	for m in moods.values():      # ognuno torna dov'era: all'uscita non ci si ritrova circondati
		if is_instance_valid(m["e"]):
			m["e"].position = m["home"]
	moods.clear()
	for pk in frozen:
		if is_instance_valid(pk):
			pk.set_process(true)
			pk.set_physics_process(true)
	frozen.clear()
	_free(root)
	var p: Player = main.player
	p.visible = bool(saved["visible"])
	p.set_process(bool(saved["process"]))
	p.set_physics_process(bool(saved["physics"]))
	sk.curve = float(saved["curve"])
	sk.sun.shadow_enabled = bool(saved["shadows"])
	sk.cam.far = 120.0
	sk.cam.near = 2.0
	sk.cam.rotation_degrees = Vector3(-90, 0, 0)


func _free(n) -> void:
	if n != null and is_instance_valid(n):
		n.queue_free()


func _say(s: String) -> void:
	note = s
	note_t = 3.2


# ------------------------------------------------------------------ modelli
func _glow(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _mesh(parent: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _prop_material() -> ShaderMaterial:
	var m := sk.mat_prop.duplicate() as ShaderMaterial
	m.set_shader_parameter("curve", 0.0)
	m.set_shader_parameter("ground_follow", 0.0)      # ufo e bombe sono in aria: restano rigidi sopra le colline
	m.set_shader_parameter("fade_a", 150.0)
	m.set_shader_parameter("fade_b", 170.0)
	m.set_shader_parameter("floor_min", 0.65)
	m.set_shader_parameter("boost", 0.8)
	return m


## mette un oggetto a un'altezza assoluta (nessun materiale del volo segue il terreno)
func _place(n: Node3D, p: Vector2, y_abs: float) -> void:
	n.position = Vector3(p.x, y_abs, p.y)


## il punto piu' alto del terreno nel raggio: cosi' ombra e quota non finiscono dentro i pendii
func _top_ground(p: Vector2, radius: float) -> float:
	var top := sk.elev_at(p.x, p.y)
	for i in 8:
		var q := p + Vector2.from_angle(TAU * i / 8.0) * radius
		top = maxf(top, sk.elev_at(q.x, q.y))
	return top


func _build_models() -> void:
	ship = _mesh(root, W3DCine.ufo_mesh(), _prop_material())
	ship.scale = Vector3.ONE * 0.8
	var disc := CylinderMesh.new()
	disc.top_radius = 2.2
	disc.bottom_radius = 2.2
	disc.height = 0.02
	disc.radial_segments = 20
	shadow = _mesh(root, disc, _glow(Color(0.0, 0.0, 0.0, 0.4)))
	reticle = Node3D.new()
	root.add_child(reticle)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.9
	ring.outer_radius = 1.12
	ring.rings = 24
	ring.ring_segments = 4
	var red := _glow(Color(1.0, 0.25, 0.2))
	red.no_depth_test = true
	red.render_priority = 2
	_mesh(reticle, ring, red)
	var bar := BoxMesh.new()
	bar.size = Vector3(0.75, 0.05, 0.16)
	for i in 4:
		var tick := _mesh(reticle, bar, red)
		tick.position = Vector3(cos(i * PI * 0.5), 0.0, sin(i * PI * 0.5)) * 1.45
		tick.rotation.y = -i * PI * 0.5
	var dot := BoxMesh.new()
	dot.size = Vector3(0.2, 0.05, 0.2)
	_mesh(reticle, dot, red)
	beam = Node3D.new()
	root.add_child(beam)
	# un fascio con l'alone sfumato: tre cilindri senza bordo netto (l'opacita' cala dal centro verso i lati)
	beam_core = _mesh(beam, _beam_cyl(0.16), _soft_beam(Color(1.0, 1.0, 1.0), 1.6, 1.4))
	beam_glow = _mesh(beam, _beam_cyl(0.5), _soft_beam(Color(0.3, 0.9, 1.0), 1.8, 1.1))
	beam_halo = _mesh(beam, _beam_cyl(1.25), _soft_beam(Color(0.15, 0.65, 1.0), 2.2, 0.8))
	# l'alone sul bersaglio e' un quadro che guarda la camera con materiale normale: quelli del mondo seguono il terreno e sulle
	# alture si staccavano dal mirino
	var spot := QuadMesh.new()
	spot.size = Vector2(1.0, 1.0)
	var spot_mat := StandardMaterial3D.new()
	spot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spot_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	spot_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spot_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spot_mat.albedo_texture = W3DFx.halo_tex()
	spot_mat.albedo_color = Color(0.5, 0.92, 1.0, 0.9)
	spot_mat.disable_receive_shadows = true
	beam_spot = _mesh(beam, spot, spot_mat)
	var bead := SphereMesh.new()
	bead.radius = 0.26
	bead.height = 0.52
	bead.radial_segments = 8
	bead.rings = 4
	var bead_mat := _glow(Color(0.85, 1.0, 1.0, 0.9))
	for i in 6:
		beam_beads.append(_mesh(beam, bead, bead_mat))
	beam_light = OmniLight3D.new()
	beam_light.light_color = Color(0.5, 0.9, 1.0)
	beam_light.omni_range = 7.0
	beam_light.light_energy = 2.5
	beam_light.shadow_enabled = false
	beam.add_child(beam_light)
	beam.visible = false


## un tratto di raggio fra due punti (la trasformazione sta sul pezzo: il cilindro e' alto 1 lungo Y)
func _stretch(mi: MeshInstance3D, a: Vector3, b: Vector3, fat: float) -> void:
	var d := b - a
	var up := d.normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.transform = Transform3D(Basis(side * fat, up * d.length(), side.cross(up) * fat), (a + b) * 0.5)


func aim_point() -> Vector2:
	return at + aim


## posizione del mirino in coordinate 3D (quota assoluta)
func _aim3() -> Vector3:
	var p := aim_point()
	return Vector3(p.x, sk.elev_at(p.x, p.y) + 0.25, p.y)


func _ship3() -> Vector3:
	return Vector3(at.x, ground + ALTITUDE + sin(clock * 2.3) * 0.25, at.y)


# ------------------------------------------------------------------ ciclo
func _process(dt: float) -> void:
	visible = main.state == "play"
	_suono_laser(dt)
	if main.state != "play" or main.ufo != self:
		return
	note_t -= dt
	sfx_t -= dt
	rewinding = false
	if Input.is_action_pressed("flask"):
		if not has_device:
			if Input.is_action_just_pressed("flask"):
				_say("PER TORNARE INDIETRO NEL TEMPO SERVE L'APPARECCHIO")
				main.snd("hurt")
		elif energy > 0.0 and not history.is_empty():
			rewinding = true
	if rewinding:
		_rewind(dt)
	else:
		clock += dt
		energy = minf(1.0, energy + dt / REWIND_RECHARGE)
		_fly(dt)
		_aim(dt)
		_laser(dt)
		_drop(dt)
		_bombs_update(dt)
		_fires_update(dt)
		_monsters(dt)
		_record()
	prepara_t -= dt
	if prepara_t <= 0.0:
		prepara_t = 0.5
		W3DVivo.prepara_vicino(sk, at - sk.world_off, 45.0)
	ground = lerpf(ground, _ground_target(), 1.0 - exp(-dt * 2.5))
	var p: Player = main.player
	p.position = at * 16.0
	p.inv = 1.0
	p.cam.reset_smoothing()
	_animate(dt)
	ctl.queue_redraw()


## quota di riferimento del mezzo: l'ufo sale in anticipo quando davanti c'e' un rilievo
func _ground_target() -> float:
	return maxf(_top_ground(at, 3.0), sk.elev_at(at.x + vel.x * 0.5, at.y + vel.y * 0.5))


func _fly(dt: float) -> void:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var top := TURBO if Input.is_action_pressed("dash") else SPEED
	vel = vel.lerp(dir * top, 1.0 - exp(-dt * 3.2))
	var dove := (at + vel * dt).clamp(Vector2(16, 16), Vector2(Game.MW - 16, Game.MH - 16))
	if urti == null:
		urti = UfoUrti.new(sk)
	urti.prepara(at)
	urto_cd -= dt
	var r := urti.muovi(at, dove, ground + ALTITUDE)
	at = r[0]
	var n: Vector2 = r[1]
	if n != Vector2.ZERO:
		_urto(n, r[2])


## contro un muro: la spinta verso il muro si perde (con un piccolo rimbalzo), quella di fianco resta
func _urto(n: Vector2, punto: Vector2) -> void:
	var forza := -vel.dot(n)
	if forza <= 0.0:
		return
	vel += n * forza * 1.25
	if forza < 5.0 or urto_cd > 0.0:
		return
	urto_cd = 0.3
	sk.burst3d(punto * 16.0, Color(1.0, 0.8, 0.4), 16, forza * 5.0, 0.4)
	main.shake(minf(5.0, forza * 0.25))
	main.snd2("urto_metallo", "slam")


func _aim(dt: float) -> void:
	if main.use_pad or main.testing:      # nelle prove il mouse vero non deve spostare il mirino
		var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
		aim += stick * AIM_SPEED * dt
	else:
		# il mirino segue il mouse sul terreno
		var screen: Vector2 = ctl.get_local_mouse_position()
		if ctl.size.x > 0.0:
			var on_vp := screen * Vector2(sk.vp.size) / ctl.size
			var from := sk.cam.project_ray_origin(on_vp)
			var ray := sk.cam.project_ray_normal(on_vp)
			if ray.y < -0.05:
				var hit := from + ray * ((sk.elev_at(aim_point().x, aim_point().y) - from.y) / ray.y)
				aim = Vector2(hit.x, hit.z) - at
	aim = aim.limit_length(aim_max)


## il mezzo: l'ufo ondeggia, gira e si inclina nella direzione del volo
func _animate_body(dt: float) -> void:
	_place(ship, at, _ship3().y)
	ship.rotation = Vector3(vel.y * 0.011, ship.rotation.y + dt * 1.1, -vel.x * 0.011)
	_place(shadow, at, _top_ground(at, 2.0) + 0.12)


func _animate(dt: float) -> void:
	_animate_body(dt)
	var s3 := _ship3()
	var a3 := _aim3()
	_place(reticle, aim_point(), a3.y)
	reticle.rotation.y = clock * 1.6
	reticle.scale = Vector3.ONE * (1.0 + 0.06 * sin(clock * 9.0))
	beam.visible = laser_on and not rewinding
	if beam.visible:
		var from := s3 + Vector3(0, -0.7, 0)
		# il fascio sta in coordinate assolute: lo si disegna con materiali che non seguono il terreno
		_stretch(beam_core, from, a3, 1.0 + randf() * 0.3)
		_stretch(beam_glow, from, a3, 0.9 + randf() * 0.35)
		_stretch(beam_halo, from, a3, 0.9 + randf() * 0.25)
		_beam_extras(dt, from, a3)


## il raggio e' un laser vero: perline di luce che corrono verso il bersaglio, un lampo
## e una macchia incandescente (con la sua luce) dove colpisce
func _beam_extras(dt: float, from: Vector3, to: Vector3) -> void:
	for i in beam_beads.size():
		var f := fposmod(clock * 2.8 + float(i) / float(beam_beads.size()), 1.0)
		var bead := beam_beads[i] as MeshInstance3D
		bead.position = from.lerp(to, f)
		bead.scale = Vector3.ONE * (0.6 + 0.7 * sin(f * PI))
	beam_spot.position = to
	beam_spot.scale = Vector3.ONE * (3.4 + randf() * 1.4)
	beam_light.position = to + Vector3(0, 1.0, 0)
	beam_light.light_energy = 2.2 + randf() * 1.6


## chiamata dal motore 3D: telecamera alta e inclinata, fra l'ufo e il mirino
func camera(_dt: float) -> void:
	sk.curve = 0.0
	var focus := at + aim * 0.38
	var g := ground
	var shake := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.0) * sk.shake * 0.12
	sk.cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	sk.cam.fov = 44.0
	sk.cam.near = 1.0
	sk.cam.far = 220.0
	sk.cam.position = Vector3(focus.x, g + 39.0, focus.y + 27.0) + shake
	sk.cam.look_at(Vector3(focus.x, g + 3.0, focus.y), Vector3.UP)


# ------------------------------------------------------------------ armi
func _laser(dt: float) -> void:
	var want := _laser_pressed()
	if overheated and heat <= 0.3:
		overheated = false
	laser_on = want and not overheated
	if laser_on:
		heat = minf(1.0, heat + LASER_HEAT * dt)
		if heat >= 1.0:
			overheated = true
			_say("LASER SURRISCALDATO")
		laser_tick -= dt
		if laser_tick <= 0.0:
			laser_tick = 0.1
			_hit(aim_point(), LASER_RADIUS, LASER_DPS * 0.1, 0.0, LASER_BITE)
			sk.burst3d(aim_point() * 16.0, Color(0.45, 0.9, 1.0), 6, 40.0, 0.25)
	else:
		heat = maxf(0.0, heat - LASER_COOL * dt)


## lo stesso raggio dello scontro nella radura (ufo_laser): dura finche' si spara, le due voci si incrociano
func _suono_laser(dt: float) -> void:
	if main.sfx_node == null:
		return
	if voci.is_empty():
		var st: AudioStream = main.sfx_node._find("sfx", "ufo_laser")
		if st == null:
			return
		for i in 2:
			var v := AudioStreamPlayer.new()
			v.stream = st
			v.volume_db = -60.0
			add_child(v)
			voci.append(v)
	var pieno: float = -7.0 + main.sfx_node._db_di("sfx", "ufo_laser") + linear_to_db(maxf(main.sfx_node.sfx_lin, 0.0001))
	var acceso: bool = laser_on and not rewinding and main.state == "play"
	var ora: AudioStreamPlayer = voci[voce]
	if acceso and (not ora.playing or ora.get_playback_position() > LASER_GIRO):
		voce = 1 - voce
		ora = voci[voce]
		ora.volume_db = pieno
		ora.play()
	for v: AudioStreamPlayer in voci:
		if not v.playing:
			continue
		if acceso and v == ora:
			v.volume_db = pieno
		else:
			v.volume_db -= 160.0 * dt      # al rilascio si spegne in un attimo, senza schiocco
			if v.volume_db < -50.0:
				v.stop()


func _laser_pressed() -> bool:
	return Input.is_action_pressed("heavy")


func _laser_key(pad: bool) -> String:
	return Keybinds.pad_text("heavy") if pad else "CLICK DX"


func _roll_bomb() -> int:
	var total := 0
	for b in BOMBS:
		total += int(b[7])
	var pick := randi() % total
	for i in BOMBS.size():
		pick -= int(BOMBS[i][7])
		if pick < 0:
			return i
	return 0


func _drop(dt: float) -> void:
	drop_cd -= dt
	if drop_cd > 0.0 or not (Input.is_action_pressed("attack") or Input.is_action_pressed("summon")):
		return
	drop_cd = DROP_CD
	var kind: Array = BOMBS[next_bomb]
	var mi := _mesh(root, W3DChrono.mesh(str(kind[0])), _prop_material())
	var from := _ship3() + Vector3(0, -1.0, 0)
	mi.scale = Vector3.ONE * (2.2 if str(kind[0]) == "tank" else 1.7)
	_place(mi, at, from.y)
	bombs.append({"i": next_bomb, "from": from, "to": _aim3(), "t": 0.0, "node": mi, "wait": -1.0})
	next_bomb = _roll_bomb()
	main.snd("swing")


func _bombs_update(dt: float) -> void:
	for n in range(bombs.size() - 1, -1, -1):
		var b: Dictionary = bombs[n]
		var kind: Array = BOMBS[b["i"]]
		var node: Node3D = b["node"]
		var to: Vector3 = b["to"]
		if float(b["wait"]) < 0.0:
			b["t"] = float(b["t"]) + dt
			var k := clampf(float(b["t"]) / DROP_TIME, 0.0, 1.0)
			var from: Vector3 = b["from"]
			var q := from.lerp(to, k)
			q.y = lerpf(from.y, to.y, k * k) + sin(k * PI) * bomb_arc
			_place(node, Vector2(q.x, q.z), q.y)
			node.rotation += Vector3(dt * 4.0, dt * 6.0, dt * 3.0)
			if k >= 1.0:
				b["wait"] = float(kind[4])
				node.rotation = Vector3.ZERO
				main.snd("slam")
		else:
			b["wait"] = float(b["wait"]) - dt
			node.scale = Vector3.ONE * 1.7 * (1.0 + 0.25 * absf(sin(float(b["wait"]) * 14.0)))
		if float(b["wait"]) >= 0.0 and float(b["wait"]) <= dt:
			_explode(Vector2(to.x, to.z), kind)
			_free(node)
			bombs.remove_at(n)


func _boom(p: Vector2, radius: float) -> void:
	var boom := W3DCine.new()
	boom.sk = sk
	var keep: Node3D = sk.side_scroll_temporal_root
	sk.side_scroll_temporal_root = root      # l'esplosione si appoggia al nostro nodo
	boom.explosion3d(Vector3(p.x, sk.elev_at(p.x, p.y) + 0.5, p.y), 100, "UfoBomb", clampf(radius * 0.3, 0.6, 1.8))
	sk.side_scroll_temporal_root = keep


func _explode(p: Vector2, kind: Array) -> void:
	var radius: float = kind[2]
	if float(kind[6]) > 0.0:      # fumogena: nuvola, quasi niente danni, mostri storditi
		for i in 5:
			var q := p + Vector2.from_angle(TAU * i / 5.0) * radius * 0.45
			sk.burst3d(q * 16.0, Color(0.7, 0.72, 0.78), 24, 30.0, 0.9)
	else:
		_boom(p, radius)
		sk.burst3d(p * 16.0, Color(1.0, 0.55, 0.15), 28, radius * 30.0, 0.6)
		main.shake(minf(7.0, radius * 1.3))
	_hit(p, radius, float(kind[3]), float(kind[6]), 0.0 if float(kind[6]) > 0.0 else BOMB_BITE)
	if float(kind[5]) > 0.0:
		fires.append({"p": p, "r": radius * 0.8, "left": float(kind[5]), "tick": 0.0})


func _fires_update(dt: float) -> void:
	for n in range(fires.size() - 1, -1, -1):
		var f: Dictionary = fires[n]
		f["left"] = float(f["left"]) - dt
		f["tick"] = float(f["tick"]) - dt
		if float(f["tick"]) <= 0.0:
			f["tick"] = 0.25
			for i in 3:
				var q: Vector2 = (f["p"] as Vector2) + Vector2.from_angle(randf() * TAU) * randf() * float(f["r"])
				sk.burst3d(q * 16.0, Color(1.0, 0.4, 0.08), 8, 26.0, 0.55)
			_hit(f["p"], f["r"], 9.0, 0.0, FIRE_BITE)
		if float(f["left"]) <= 0.0:
			fires.remove_at(n)


# ------------------------------------------------------------------ bersagli
## tutto cio' che si puo' distruggere nel raggio: {id, kind, p (mondo), r, chunk, key | cell}
func targets_near(p: Vector2, radius: float) -> Array:
	var out: Array = []
	var off: Vector2 = sk.world_off
	for ck in sk.chunks:
		var centre := Vector2((ck.x + 0.5) * sk.CHS, (ck.y + 0.5) * sk.CHS) + off
		if centre.distance_to(p) > radius + sk.CHS:
			continue
		for item in sk.chunks[ck].get("reg", []):
			var kind := str(item[0])
			var local: Vector2 = item[1]
			var size: float = TARGETS[kind][1] if TARGETS.has(kind) else W3DStructs.radius(kind)
			if size > HUGE:
				continue
			if (local + off).distance_to(p) > radius + size:
				continue
			var key := Vector2i(roundi(local.x * 100.0), roundi(local.y * 100.0))
			var id := "g%d,%d" % [key.x, key.y]
			if not gone.has(id):
				out.append({"id": id, "kind": kind, "p": local + off, "local": local, "r": size, "chunk": ck, "key": key})
		for piece: Dictionary in sk.chunks[ck].get("pieces", []):
			if gone.has(piece["id"]) or piece.has("reg"):      # quelli di _obj sono gia' nell'elenco qui sopra
				continue
			var spot: Vector2 = piece["p"]
			var reach: float = piece["r"]
			var hit := spot
			if piece.has("a"):      # un recinto: conta il punto del tratto piu' vicino
				hit = Geometry2D.get_closest_point_to_segment(p - off, piece["a"], piece["b"])
			if (hit + off).distance_to(p) > radius + reach:
				continue
			out.append({"id": piece["id"], "kind": piece["kind"], "p": hit + off, "local": spot, "hit": hit, "r": reach, "chunk": ck, "cols": piece["cols"], "piece": true})
	out.append_array(_walls_near(p, radius))
	# case, cappelle e mausolei disegnati sulla mappa (il villaggio)
	for entry: Dictionary in _landmarks_near(p - off, radius + 8.0):
		var name := str(entry["n"])
		var kind2 := "house" if name.begins_with("roof_") else ("chapel" if name.begins_with("chapel_top") else ("mausoleum" if name.begins_with("mausoleum_top") else ""))
		if kind2 == "":
			continue
		var local2 := W3DLandmarks.anchor(entry, off)
		var foot: Vector2i = entry["f"]
		var size2 := maxf(foot.x, foot.y) * 0.5
		if (local2 + off).distance_to(p) > radius + size2:
			continue
		var cell: Vector2i = entry["c"]
		var id2 := "m%d,%d" % [cell.x, cell.y]
		if not gone.has(id2):
			var ck2 := Vector2i(floori(local2.x / sk.CHS), floori(local2.y / sk.CHS))
			out.append({"id": id2, "kind": kind2, "p": local2 + off, "local": local2, "r": size2, "chunk": ck2, "cell": cell})
	return out


## le grandi strutture (castelli, forti, villaggi abbandonati) si sfondano a zone: ogni zona con un muro e' un bersaglio
func _walls_near(p: Vector2, radius: float) -> Array:
	var out: Array = []
	var local: Vector2 = p - sk.world_off
	var reach := radius + 0.4
	for mc: Dictionary in sk.mega_cols.values():
		var centre: Vector2 = mc["c"]
		if float(mc["r"]) <= HUGE or local.distance_to(centre) > float(mc["r"]) + radius + 4.0:
			continue
		var lo := Vector2i(((local - Vector2(radius, radius)) / WALL_HOLE).floor())
		var hi := Vector2i(((local + Vector2(radius, radius)) / WALL_HOLE).floor())
		for cz in range(lo.y, hi.y + 1):
			for cx in range(lo.x, hi.x + 1):
				var mid := (Vector2(cx, cz) + Vector2(0.5, 0.5)) * WALL_HOLE
				var id := "w%d,%d" % [cx, cz]
				if gone.has(id) or mid.distance_to(local) > reach + WALL_HOLE * 0.5:
					continue
				for cl: Array in mc["cols"]:
					if sk._col_hit(cl, mid, WALL_HOLE * 0.5):
						out.append({"id": id, "kind": "wall", "p": mid + sk.world_off, "local": mid, "r": WALL_HOLE * 0.5,
							"chunk": Vector2i(floori(centre.x / sk.CHS), floori(centre.y / sk.CHS)), "wall": true})
						break
	return out


## quanta vita ha un bersaglio; per i generi senza una voce propria dipende dalla grandezza
func _toughness(t: Dictionary) -> float:
	if t.has("wall"):
		return WALL_HP
	if TARGETS.has(t["kind"]):
		return TARGETS[t["kind"]][0]
	return clampf(float(t["r"]) * float(t["r"]) * 14.0 + 8.0, 10.0, 200.0)


## i luoghi della mappa dei blocchi vicini (indice del motore 3D): scorrerli tutti a ogni colpo costava troppo
func _landmarks_near(local: Vector2, radius: float) -> Array:
	var out: Array = []
	var lo := Vector2i(floori((local.x - radius) / sk.CHS), floori((local.y - radius) / sk.CHS))
	var hi := Vector2i(floori((local.x + radius) / sk.CHS), floori((local.y + radius) / sk.CHS))
	for cz in range(lo.y, hi.y + 1):
		for cx in range(lo.x, hi.x + 1):
			for entry: Dictionary in sk.landmarks_by_chunk.get(Vector2i(cx, cz), []):
				if not entry["ghost"]:
					out.append(entry)
	return out


## danni nel raggio a cose e mostri
func _hit(p: Vector2, radius: float, amount: float, stun: float, bite := 0.0) -> void:
	for t in targets_near(p, radius):
		_damage(t, amount)
	for e in main.enemies.duplicate():
		if not is_instance_valid(e) or e.dying:
			continue
		var q: Vector2 = e.position / 16.0
		var d := q.distance_to(p)
		var mood: Dictionary = _mood(e)
		if d < radius * 2.6:      # scappano da dove si e' colpito
			mood["dir"] = (q - p).normalized() if d > 0.1 else Vector2.from_angle(randf() * TAU)
			mood["t"] = 2.5
			mood["flee"] = true
		if d > radius + maxf(0.5, float(e.radius) / 16.0):
			continue
		var big: bool = e.is_boss or e.champ
		if stun > 0.0:
			mood["stun"] = stun
		elif not big:
			mood["stun"] = maxf(float(mood["stun"]), HIT_STAGGER)
		_damage_monster(e, maxf(amount, float(e.max_hp) * bite * (BIG_BITE if big else 1.0)))


func _damage(t: Dictionary, amount: float) -> void:
	var full := _toughness(t)
	var before: float = damage.get(t["id"], {}).get("hp", full)
	var left := before - amount
	events.append([clock, "damage", {"id": t["id"], "hp": before, "had": damage.has(t["id"])}])
	if left <= 0.0:
		damage.erase(t["id"])
		_break(t)
	else:
		damage[t["id"]] = {"hp": left, "full": full, "p": t["p"], "t": clock}


func _damage_monster(e, amount: float) -> void:
	var mood := _mood(e)
	var hp_before: float = mood.get("hp", e.hp)
	mood["hp"] = hp_before - amount
	events.append([clock, "monster", {"e": e, "hp": hp_before}])
	if float(mood["hp"]) <= 0.0:
		_kill(e)


func _break(t: Dictionary) -> void:
	var building: bool = BUILDINGS.has(t["kind"])
	var info := {"kind": t["kind"], "chunk": t["chunk"], "p": t["p"]}
	if t.has("wall"):
		info["hole"] = true
		sk.ufo_holes[t["id"]] = {"chunk": t["chunk"], "p": t["local"], "r": WALL_HOLE * 0.8}
		W3DVivo.squarcio(sk, t["id"])
	elif t.has("cell"):
		info["cell"] = t["cell"]
		sk.ufo_gone_cells[t["cell"]] = true
		_togli(t, building, "luoghi")
	else:
		info["piece"] = true
		sk.ufo_cut[t["id"]] = true
		_togli(t, building, "pieces")
	if building:
		sk.ufo_rubble[t["id"]] = {"chunk": t["chunk"], "p": t["local"], "r": float(t["r"])}
		count_buildings += 1
		W3DVivo.macerie(sk, t["id"])
		_boom(t["p"], float(t["r"]))
		sk.burst3d((t["p"] as Vector2) * 16.0, Color(0.55, 0.48, 0.4), 28, 90.0, 0.9)
		main.shake(4.0)
		main.snd("kill")
	else:
		var stony: bool = t["kind"] in ["wall", "rock", "grave", "ruin", "well", "cathedral", "thing"]
		sk.burst3d((t["p"] as Vector2) * 16.0, Color(0.5, 0.48, 0.45) if stony else Color(0.55, 0.38, 0.2), 14, 60.0, 0.5)
		if float(t["r"]) >= 2.5:
			main.shake(2.5)
	gone[t["id"]] = info
	events.append([clock, "broken", {"id": t["id"]}])


## toglie dal mondo il pezzo del bersaglio, senza ricostruire il blocco
func _togli(t: Dictionary, building: bool, elenco: String) -> void:
	for piece: Dictionary in sk.chunks.get(t["chunk"], {}).get(elenco, []):
		if str(piece["id"]) == str(t["id"]):
			W3DVivo.togli(sk, t["chunk"], t["id"], piece, float(t["r"]) + 2.2 if building and elenco == "pieces" else 0.0)
			return


func _unbreak(id: String) -> void:
	if not gone.has(id):
		return
	var info: Dictionary = gone[id]
	if info.has("hole"):
		sk.ufo_holes.erase(id)
	elif info.has("piece"):
		sk.ufo_cut.erase(id)
	else:
		sk.ufo_gone_cells.erase(info["cell"])
	sk.ufo_rubble.erase(id)
	if BUILDINGS.has(info["kind"]):
		count_buildings -= 1
	W3DVivo.rimetti(sk, info["chunk"], id)
	gone.erase(id)


# ------------------------------------------------------------------ mostri: non combattono, girano e scappano
func _mood(e) -> Dictionary:
	var id: int = e.get_instance_id()
	if not moods.has(id):
		moods[id] = {"e": e, "home": e.position, "dir": Vector2.from_angle(randf() * TAU), "t": randf() * 2.0, "stun": 0.0, "flee": false}
	return moods[id]


func _monsters(dt: float) -> void:
	for pk in main.pickups:
		if is_instance_valid(pk) and pk.is_processing():
			pk.set_process(false)
			pk.set_physics_process(false)
			frozen.append(pk)
	for e in main.enemies:
		if not is_instance_valid(e) or e.dying:
			continue
		e.awake = false
		e.set_process(false)
		e.set_physics_process(false)
		if e.position.distance_squared_to(at * 16.0) > 640000.0:
			continue
		var m := _mood(e)
		if float(m["stun"]) > 0.0:
			m["stun"] = float(m["stun"]) - dt
			continue
		m["t"] = float(m["t"]) - dt
		if float(m["t"]) <= 0.0:
			m["t"] = randf_range(1.0, 3.0)
			m["flee"] = false
			m["dir"] = Vector2.from_angle(randf() * TAU) if randf() < 0.65 else Vector2.ZERO
		var speed := 62.0 if bool(m["flee"]) else 16.0
		var step: Vector2 = (m["dir"] as Vector2) * speed * dt
		if step != Vector2.ZERO:
			if main.free_at(e.position + step, 5.0):
				e.position += step
				if e.get("face") != null:
					e.face = (m["dir"] as Vector2)
			else:
				m["dir"] = (m["dir"] as Vector2).rotated(randf_range(1.2, 3.0))


func _kill(e) -> void:
	var where: Vector2 = e.position
	sk.burst3d(where, Color(0.9, 0.15, 0.2), 24, 90.0, 0.7)
	sk.burst3d(where, Color(0.55, 0.5, 0.6), 14, 50.0, 0.6)
	main.burst(where, Color(0.8, 0.2, 0.25), 14, 60.0, 0.5)
	main.snd("kill")
	count_monsters += 1
	var parent: Node = e.get_parent()
	main.enemies.erase(e)
	if parent != null:
		parent.remove_child(e)      # non viene distrutto: puo' tornare (riavvolgimento e uscita)
	var rec := {"e": e, "parent": parent}
	dead.append(rec)
	events.append([clock, "killed", rec])


func _revive(rec: Dictionary) -> void:
	var e = rec["e"]
	if not is_instance_valid(e):
		return
	var parent: Node = rec["parent"]
	if parent != null and is_instance_valid(parent) and e.get_parent() == null:
		parent.add_child(e)
		main.enemies.append(e)
		e.set_process(false)
		e.awake = false


# ------------------------------------------------------------------ tempo
func _record() -> void:
	history.append([clock, at, aim])
	while not history.is_empty() and clock - float(history[0][0]) > REWIND_SPAN:
		history.pop_front()
	while not events.is_empty() and clock - float(events[0][0]) > REWIND_SPAN:
		events.pop_front()


func _rewind(dt: float) -> void:
	laser_on = false
	for b in bombs:
		_free(b["node"])
	bombs.clear()
	fires.clear()
	vel = Vector2.ZERO
	energy = maxf(0.0, energy - dt * REWIND_RATE / REWIND_FULL)
	var target: float = maxf(clock - dt * REWIND_RATE, float(history[0][0]))
	while history.size() > 1 and float(history[history.size() - 1][0]) > target:
		history.pop_back()
	var last: Array = history[history.size() - 1]
	at = last[1]
	aim = last[2]
	clock = target
	while not events.is_empty() and float(events[events.size() - 1][0]) > clock:
		var ev: Array = events.pop_back()
		var data: Dictionary = ev[2]
		match str(ev[1]):
			"broken":
				_unbreak(str(data["id"]))
			"damage":
				if bool(data["had"]) and damage.has(data["id"]):
					damage[data["id"]]["hp"] = data["hp"]
				elif bool(data["had"]):
					pass
				else:
					damage.erase(data["id"])
			"monster":
				if is_instance_valid(data["e"]):
					_mood(data["e"])["hp"] = data["hp"]
			"killed":
				_revive(data)
				dead.erase(data)
				count_monsters -= 1
	if history.size() <= 1:
		rewinding = false


# ------------------------------------------------------------------ interfaccia
func _screen(p: Vector3) -> Vector2:
	return sk.cam.unproject_position(p) * ctl.size / Vector2(sk.vp.size)


func _text(s: String, pos: Vector2, col: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var f: Font = Game.font()
	var text := Loc.t(s).to_upper()
	var x := roundf(pos.x)
	if width > 0.0:
		var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		if align == HORIZONTAL_ALIGNMENT_CENTER:
			x += roundf((width - w) / 2.0)
		else:
			x += roundf(width - w)
	var at2 := Vector2(x, roundf(pos.y))
	for o in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		ctl.draw_string(f, at2 + o, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0, 0, 0, col.a))
	ctl.draw_string(f, at2, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, col)


## tasto in un cerchio nero con la scritta bianca accanto, come nei suggerimenti del gioco; ritorna la larghezza
func _key_hint(key: String, label: String, x: float, cy: float, dry: bool) -> float:
	var f: Font = Game.font()
	var bw := maxf(15.0, roundf(f.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x) + 8.0)
	var lw := roundf(f.get_string_size(Loc.t(label).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x)
	if not dry:
		for step in [[8.0, Color(1.0, 0.9, 0.55)], [6.8, Color.BLACK]]:
			var rr: float = step[0]
			var left := Vector2(x + 7.5, cy)
			var right := Vector2(x + bw - 7.5, cy)
			ctl.draw_circle(left, rr, step[1])
			ctl.draw_circle(right, rr, step[1])
			ctl.draw_rect(Rect2(left.x, cy - rr, right.x - left.x, rr * 2.0), step[1])
		_text(key, Vector2(x, cy + 3.0), Color.WHITE, bw, HORIZONTAL_ALIGNMENT_CENTER)
		_text(label, Vector2(x + bw + 3.0, cy + 3.0), Color.WHITE)
	return bw + 3.0 + lw + 9.0


func _hint_row(list: Array, cy: float) -> void:
	var total := -9.0
	for h in list:
		total += _key_hint(h[0], h[1], 0.0, cy, true)
	var x := roundf((ctl.size.x - total) / 2.0)
	for h in list:
		x += _key_hint(h[0], h[1], x, cy, false)


func _meter(x: float, y: float, label: String, frac: float, col: Color) -> void:
	_text(label, Vector2(x, y), Color.WHITE)
	ctl.draw_rect(Rect2(x, y + 3.0, 74.0, 5.0), Color(0, 0, 0, 0.75))
	ctl.draw_rect(Rect2(x + 1.0, y + 4.0, 72.0 * clampf(frac, 0.0, 1.0), 3.0), col)


func _fly_hints(pad: bool) -> Array:
	if pad:
		return [["LS", "VOLA"], ["RS", "MIRINO"], [Keybinds.pad_text("dash"), "TURBO"]]
	return [["WASD", "VOLA"], ["MOUSE", "MIRINO"], [Keybinds.key_text("dash"), "TURBO"]]


func _draw_hud() -> void:
	var size: Vector2 = ctl.size
	var pad: bool = main.use_pad
	if rewinding:
		ctl.draw_rect(Rect2(Vector2.ZERO, size), Color(0.15, 0.55, 1.0, 0.16))
		for i in int(size.y / 4.0):
			ctl.draw_rect(Rect2(0.0, i * 4.0 + fposmod(clock * 90.0, 4.0), size.x, 1.0), Color(0, 0, 0, 0.18))
		_text("<< RIAVVOLGIMENTO", Vector2(0, size.y * 0.3), Color(0.75, 0.95, 1.0), size.x, HORIZONTAL_ALIGNMENT_CENTER)
	# edifici colpiti: quanto resta in piedi
	for id in damage:
		var d: Dictionary = damage[id]
		if clock - float(d["t"]) > 3.0 or float(d["full"]) < 50.0:
			continue
		var wp: Vector2 = d["p"]
		var s := _screen(Vector3(wp.x, sk.elev_at(wp.x, wp.y) + 3.5, wp.y))
		ctl.draw_rect(Rect2(s.x - 16.0, s.y, 32.0, 4.0), Color(0, 0, 0, 0.8))
		ctl.draw_rect(Rect2(s.x - 15.0, s.y + 1.0, 30.0 * float(d["hp"]) / float(d["full"]), 2.0), Color(1.0, 0.65, 0.2))
	_meter(8.0, 14.0, "SURRISCALDATO" if overheated else "LASER", heat, Color(1.0, 0.25, 0.15) if overheated else Color(0.35, 0.9, 1.0))
	if has_device:
		_meter(8.0, 34.0, "RIAVVOLGI", energy, Color(0.6, 0.75, 1.0))
	_text("PROSSIMO: " + str(BOMBS[next_bomb][1]), Vector2(0, 14.0), Color(1.0, 0.9, 0.55), size.x, HORIZONTAL_ALIGNMENT_CENTER)
	_text("EDIFICI %d" % count_buildings, Vector2(0, 14.0), Color.WHITE, size.x - 8.0, HORIZONTAL_ALIGNMENT_RIGHT)
	_text("MOSTRI %d" % count_monsters, Vector2(0, 26.0), Color.WHITE, size.x - 8.0, HORIZONTAL_ALIGNMENT_RIGHT)
	if note_t > 0.0:
		_text(note, Vector2(0, size.y - 52.0), Color(1.0, 0.96, 0.75, minf(1.0, note_t)), size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var fly := _fly_hints(pad)
	var guns: Array = [[_laser_key(pad), "LASER"], [Keybinds.pad_text("attack") if pad else "CLICK", "SGANCIA"]]
	guns.append([Keybinds.pad_text("flask") if pad else Keybinds.key_text("flask"), "RIAVVOLGI" if has_device else "TEMPO (SERVE APPARECCHIO)"])
	guns.append(["START" if pad else "ESC", "ESCI"])
	_hint_row(fly, size.y - 31.0)
	_hint_row(guns, size.y - 12.0)


func _beam_cyl(r: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = 1.0
	c.radial_segments = 20
	c.cap_top = false
	c.cap_bottom = false
	return c


static var _soft_shader: Shader


## materiale additivo senza bordo: l'opacita' segue il coseno fra la normale e lo sguardo, quindi e' massima al centro del
## fascio e sfuma verso i lati (alone morbido, come un neon)
func _soft_beam(col: Color, power: float, strength: float) -> ShaderMaterial:
	if _soft_shader == null:
		_soft_shader = Shader.new()
		_soft_shader.code = "shader_type spatial;\nrender_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;\nuniform vec4 col : source_color = vec4(1.0);\nuniform float power = 2.0;\nuniform float strength = 1.0;\nvoid fragment() {\n\tfloat c = abs(dot(normalize(NORMAL), normalize(VIEW)));\n\tfloat a = pow(c, power) * strength;\n\tALBEDO = col.rgb * a;\n\tALPHA = clamp(a, 0.0, 1.0);\n}\n"
	var m := ShaderMaterial.new()
	m.shader = _soft_shader
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("power", power)
	m.set_shader_parameter("strength", strength)
	return m
