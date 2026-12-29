class_name Stealth
extends RefCounted
## LA FURTIVITA' DEL SANATORIO (Atto III, primo sigillo; STORIA.md e PIANO dell'11 dic). Notte senza luna: a occhio nudo
## si vede a due passi, col visore notturno tutto si fa verde in un cerchio largo. I medici della peste fanno la ronda con
## una lanterna: vedono solo dentro il loro cono (la luce della lanterna lo disegna a terra), se nessun muro si mette in
## mezzo. Restandoci dentro cresce il sospetto (si fermano e si girano); pieno il sospetto scatta l'ALLARME: escono i
## rinforzi e poco dopo si riparte dal cancello. Nella CASSA DI CARTONE, fermi, non si e' visti;
## muovendosi dentro un cono il sospetto sale forte (scelta dell'utente).
## Unita': pixel del mondo 2D (16 per cella) come main.gd, secondi.

const VIEW := 6.5 * 16.0         # quanto lontano vede una ronda
const HALF := 0.55               # mezza apertura del cono (radianti, circa 31 gradi)
const CLOSE := 1.3 * 16.0        # cosi' vicino ti sente anche alle spalle
const FILL := 1.1                # secondi di vista piena per l'allarme
const DRAIN := 0.45              # quanto cala il sospetto al secondo, fuori dal cono
const DOUBT := 0.3               # da qui la ronda si ferma e si gira verso di te
const WALK := 26.0               # passo di ronda (l'eroe fa 82)
const PAUSE := 1.6               # sosta agli angoli, guardandosi attorno
const BOX_SLOW := 0.45           # nella cassa si va piano
const BOX_MOVE := 0.8            # nella cassa, muovendosi dentro un cono: sospetto forte, quasi come allo scoperto (11 dic)
const RESTART := 3.2             # secondi fra l'allarme e la ripartenza dal cancello
const KIND := "plague_doc"
const LANTERN := Color(1.0, 0.78, 0.42)

static var on := false
static var guards: Array = []    # {e, path, i, wait, face, sus, home, light, cone, cmat, said}
static var routes: Array = []    # le ronde di partenza: [[punti], sfasamento], per rifarle uguali
static var gate := Vector2.ZERO  # dove si riparte
static var center := Vector2.ZERO
static var radius := 0.0         # fuori da qui la missione non c'e'
static var where := ""           # l'area in cui e' cominciata (il mondo o l'interno del Sanatorio)
static var has_box := false
static var boxed := false
static var visor := false
static var alarm_t := -1.0
static var fade := 0.0
static var _moved := false
static var _last := Vector2.ZERO
static var _rect: ColorRect
static var _mat: ShaderMaterial
static var _box: MeshInstance3D
static var _reinf: Array = []


static func reset() -> void:
	for g: Dictionary in guards:
		_free_guard(g)
	guards.clear()
	for e in _reinf:
		if is_instance_valid(e):
			e.main.enemies.erase(e)
			e.queue_free()
	_reinf.clear()
	on = false
	boxed = false
	alarm_t = -1.0
	fade = 0.0
	if is_instance_valid(_box):
		_box.queue_free()
	_box = null
	if is_instance_valid(_rect):
		_rect.queue_free()
	_rect = null


## comincia: ronde attorno a `c` (pixel), ripartenza da `start`; `paths` = [[punti in pixel], sfasamento 0..1]
static func begin(m, c: Vector2, start: Vector2, paths: Array, zone := 46.0 * 16.0) -> void:
	reset()
	on = true
	where = m.area
	center = c
	gate = start
	radius = zone
	routes = paths
	_spawn_all(m)
	_overlay(m)


## le ronde attorno al Sanatorio: un anello vicino ai muri (due medici in versi opposti), un viavai piu' largo davanti,
## una sentinella alla porta che scruta il viale
static func sanatorium_routes(m, top_left: Vector2i, fp: Vector2i, door: Vector2i) -> Array:
	var a := Vector2(top_left) * 16.0
	var b := Vector2(top_left + fp) * 16.0
	var k := 4.0 * 16.0
	var ring := [Vector2(a.x - k, a.y - k), Vector2(b.x + k, a.y - k), Vector2(b.x + k, b.y + k), Vector2(a.x - k, b.y + k)]
	var back := ring.duplicate()
	back.reverse()
	var far := 10.0 * 16.0
	var front := [Vector2(a.x - k * 1.5, b.y + far), Vector2(b.x + k * 1.5, b.y + far)]
	var dp := (Vector2(door) + Vector2(0.5, 2.5)) * 16.0
	var out: Array = []
	for p in [[ring, 0.0], [back, 0.5], [front, 0.0]]:
		out.append([_free_path(m, p[0]), p[1]])
	out.append([[_free_spot(m, dp)], 0.0])       # un solo punto: sta ferma e si guarda attorno
	return out


static func _free_path(m, pts: Array) -> Array:
	var r: Array = []
	for p: Vector2 in pts:
		r.append(_free_spot(m, p))
	return r


static func _free_spot(m, p: Vector2) -> Vector2:
	if m.free_at(p, 7.0):
		return p
	for ring in range(1, 7):
		for i in 12:
			var q := p + Vector2.from_angle(TAU * i / 12.0) * ring * 12.0
			if m.free_at(q, 7.0):
				return q
	return p


static func _spawn_all(m) -> void:
	for r: Array in routes:
		var path: Array = r[0]
		if path.is_empty():
			continue
		var e: Enemy = m.spawn_enemy(KIND, path[0], 1.0, false, Color.WHITE)
		e.set_meta("ronda", true)
		e.set_meta("sorvegliante", true)      # main.gd non la toglie quando e' lontana
		e.awake = false
		var g := {"e": e, "path": path, "i": 0, "wait": 0.0, "face": PI * 0.5, "sus": 0.0, "said": false, "hp0": e.hp}
		# sfasati lungo il giro: due ronde sullo stesso anello non camminano appaiate
		if path.size() > 1:
			var at := int(float(r[1]) * path.size()) % path.size()
			e.position = path[at]
			g["i"] = (at + 1) % path.size()
			g["face"] = ((path[g["i"]] as Vector2) - e.position).angle()
		else:
			g["face"] = PI * 0.5
		e.set_meta("guarda", Vector2.from_angle(float(g["face"])))
		_lantern(m, g)
		guards.append(g)


## la lanterna: una luce a cono che illumina davvero il terreno davanti alla ronda, e un ventaglio tenue che ne segna il
## bordo, cosi' il cono si legge anche dove non c'e' niente da illuminare
static func _lantern(m, g: Dictionary) -> void:
	if not (m.skin is W3DSkin):
		return
	var sk: W3DSkin = m.skin
	var sp := SpotLight3D.new()
	sp.light_color = LANTERN
	sp.light_energy = 6.0
	sp.spot_range = VIEW / 16.0 + 2.5
	sp.spot_angle = rad_to_deg(HALF) + 4.0
	sp.spot_attenuation = 0.6
	sp.shadow_enabled = true
	sk.vp.add_child(sp)
	g["light"] = sp
	var halo := OmniLight3D.new()       # la lanterna stessa: si vede da lontano anche al buio
	halo.light_color = LANTERN
	halo.light_energy = 2.4
	halo.omni_range = 2.6
	sk.vp.add_child(halo)
	g["halo"] = halo
	var cone := MeshInstance3D.new()
	cone.mesh = _fan()
	var mat := W3DFx.glow_mat().duplicate() as ShaderMaterial
	mat.set_shader_parameter("tint", Color(LANTERN.r, LANTERN.g * 0.9, LANTERN.b * 0.7, 1.0))
	mat.set_shader_parameter("fade", 0.22)
	cone.material_override = mat
	cone.extra_cull_margin = 40.0
	sk.vp.add_child(cone)
	g["cone"] = cone
	g["cmat"] = mat


## il ventaglio: piatto sul piano, apice nell'origine, apertura verso +X; piu' chiaro sui bordi e vicino alla ronda
static func _fan() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 18
	var rr := VIEW / 16.0
	for i in n:
		var a0 := -HALF + 2.0 * HALF * i / n
		var a1 := -HALF + 2.0 * HALF * (i + 1) / n
		var e0 := 1.0 if i == 0 else 0.35
		var e1 := 1.0 if i == n - 1 else 0.35
		st.set_color(Color(0.9, 0.9, 0.9, 1.0))
		st.add_vertex(Vector3(0.4, 0.0, 0.0))
		st.set_color(Color(e1, e1, e1, 1.0) * 0.5)
		st.add_vertex(Vector3(cos(a1) * rr, 0.0, sin(a1) * rr))
		st.set_color(Color(e0, e0, e0, 1.0) * 0.5)
		st.add_vertex(Vector3(cos(a0) * rr, 0.0, sin(a0) * rr))
	return st.commit()


static func _free_guard(g: Dictionary) -> void:
	for k in ["light", "halo", "cone"]:
		if g.has(k) and is_instance_valid(g[k]):
			(g[k] as Node).queue_free()
	var e = g.get("e")
	if is_instance_valid(e) and not e.is_queued_for_deletion():
		e.main.enemies.erase(e)      # main.gd scorre la sua lista ogni fotogramma
		e.queue_free()


## il velo del buio: sopra la vista 3D, sotto l'HUD (primo figlio del livello dell'HUD)
static func _overlay(m) -> void:
	if m.hud == null or not (m.skin is W3DSkin):
		return
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/furtivo_buio.gdshader")
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _mat
	var cl: Node = m.hud.get_parent()
	cl.add_child(_rect)
	cl.move_child(_rect, 0)


## nel parco del Sanatorio, di notte, la prima persona e' concessa (main.fpv_choice): davanti si vede molto piu' lontano
static func fpv_ok(m) -> bool:
	return on and alarm_t < 0.0 and fade > 0.5 and m.area == "world" and where == "world"


# ------------------------------------------------------------------ ogni fotogramma
static func step(m, dt: float) -> void:
	if not on or m.player == null:
		return
	var inside: bool = m.area == where and m.player.position.distance_to(center) < radius
	if inside:
		m.day_t = 0.0                            # mezzanotte, finche' si e' qui
	fade = move_toward(fade, 1.0 if inside else 0.0, dt * 1.5)
	_moved = m.player.position.distance_to(_last) > 0.2
	_last = m.player.position
	_view(m)
	_box_step(m, dt)
	if alarm_t >= 0.0:
		alarm_t += dt
		if alarm_t >= RESTART:
			_restart(m)
		_lanterns(m)
		return
	for i in range(guards.size() - 1, -1, -1):
		var g: Dictionary = guards[i]
		var e = g["e"]
		if not is_instance_valid(e) or e.dying or e.is_queued_for_deletion():
			_free_guard(g)
			guards.remove_at(i)
			continue
		if e.hp < float(g.get("hp0", e.hp)) - 0.01 or e.awake:      # colpita, o svegliata in altro modo: tutti sanno
			alarm(m, e.position)
			return
		_patrol(m, g, dt)
		if _watch(m, g, dt):
			return
	_lanterns(m)


static func _patrol(m, g: Dictionary, dt: float) -> void:
	var e: Enemy = g["e"]
	var path: Array = g["path"]
	if float(g["sus"]) >= DOUBT:                  # ha sentito qualcosa: si ferma e guarda verso di te
		var to: Vector2 = m.player.position - e.position
		g["face"] = lerp_angle(float(g["face"]), to.angle(), minf(1.0, dt * 3.0))
		e.set_meta("guarda", Vector2.from_angle(float(g["face"])))
		return
	if float(g["wait"]) > 0.0:
		g["wait"] = float(g["wait"]) - dt
		# si guarda attorno: a destra e a sinistra della direzione in cui andra'
		var nxt: Vector2 = path[int(g["i"])] if path.size() > 1 else e.position + Vector2.DOWN
		var base := (nxt - e.position).angle() if path.size() > 1 else PI * 0.5
		var sweep := sin((PAUSE - float(g["wait"])) / PAUSE * TAU) * (0.9 if path.size() > 1 else 1.3)
		g["face"] = lerp_angle(float(g["face"]), base + sweep, minf(1.0, dt * 4.0))
		if path.size() == 1 and float(g["wait"]) <= 0.0:
			g["wait"] = PAUSE * 2.5
		e.set_meta("guarda", Vector2.from_angle(float(g["face"])))
		return
	if path.size() <= 1:
		g["wait"] = PAUSE * 2.5
		return
	var target: Vector2 = path[int(g["i"])]
	var to2 := target - e.position
	if to2.length() < 4.0:
		g["i"] = (int(g["i"]) + 1) % path.size()
		g["wait"] = PAUSE
		return
	var before := e.position
	m.move_body(e, to2.normalized() * WALK * dt, e.radius)
	if e.position.distance_to(before) < WALK * dt * 0.2:     # bloccata (un albero, un carro): passa al punto dopo
		g["stuck"] = float(g.get("stuck", 0.0)) + dt
		if float(g["stuck"]) > 1.5:
			g["stuck"] = 0.0
			g["i"] = (int(g["i"]) + 1) % path.size()
	g["face"] = lerp_angle(float(g["face"]), to2.angle(), minf(1.0, dt * 5.0))
	e.set_meta("guarda", Vector2.from_angle(float(g["face"])))


## true se e' scattato l'allarme
static func _watch(m, g: Dictionary, dt: float) -> bool:
	var e: Enemy = g["e"]
	var seen := exposure(m, e.position, float(g["face"]))
	if seen > 0.0:
		g["sus"] = float(g["sus"]) + seen * dt / FILL
		if float(g["sus"]) >= DOUBT and not bool(g["said"]):
			g["said"] = true
			m.popup(e.position + Vector2(0, -26), "?", Color(1.0, 0.85, 0.3))
			m.snd("laser_charge")
	else:
		g["sus"] = maxf(0.0, float(g["sus"]) - DRAIN * dt)
		if float(g["sus"]) <= 0.0:
			g["said"] = false
	if float(g["sus"]) >= 1.0:
		alarm(m, e.position)
		return true
	return false


## quanto ti vede una ronda in questo istante (0 niente, 1 in pieno)
static func exposure(m, at: Vector2, face: float) -> float:
	var p: Vector2 = m.player.position
	var to := p - at
	var d := to.length()
	if boxed and not _moved:
		return 0.0
	var hide := BOX_MOVE if boxed else 1.0
	if d < CLOSE:
		return hide * 1.6
	if d > VIEW or absf(angle_difference(face, to.angle())) > HALF:
		return 0.0
	if not _clear(m, at, p):
		return 0.0
	return hide * lerpf(1.6, 0.45, d / VIEW)      # da vicino ti riconosce subito, in fondo al cono ci mette di piu'


static func _clear(m, a: Vector2, b: Vector2) -> bool:
	var d := a.distance_to(b)
	var u := (b - a) / maxf(d, 0.001)
	var k := 10.0
	while k < d - 6.0:
		if m.solid_at(a + u * k):
			return false
		k += 6.0
	return true


static func alarm(m, at: Vector2) -> void:
	if alarm_t >= 0.0:
		return
	if Rewind.use(m, "TI AVEVANO VISTO: L'APPARECCHIO RIAVVOLGE"):
		_restart(m, false)      # le ronde tornano al loro giro, l'eroe a qualche secondo prima
		return
	alarm_t = 0.0
	boxed = false
	m.say("TI HANNO VISTO!")
	m.popup(at + Vector2(0, -26), "!", Color(1.0, 0.25, 0.2))
	m.snd("roar")
	m.shake(3.0)
	for g: Dictionary in guards:
		var e = g["e"]
		if is_instance_valid(e):
			e.remove_meta("ronda")
			e.remove_meta("guarda")
			Campaign.rouse(e)
	# i rinforzi escono dal Sanatorio
	for i in 2:
		var r: Enemy = m.spawn_enemy("zombie", _free_spot(m, center + Vector2(randf_range(-30, 30), 40)), 1.0, false, Color.WHITE)
		Campaign.rouse(r)
		_reinf.append(r)


## si riparte dal cancello, con le ronde rifatte da capo
static func _restart(m, to_gate := true) -> void:
	var keep := {"c": center, "g": gate, "r": routes, "z": radius, "b": has_box, "v": visor}
	reset()
	has_box = keep["b"]
	visor = keep["v"]
	begin(m, keep["c"], keep["g"], keep["r"], keep["z"])
	if not to_gate:
		return
	m.player.position = gate
	m.player.hp = maxf(m.player.hp, m.player.max_hp * 0.5)
	m.player.cam.reset_smoothing()
	m.say("DI NUOVO AL CANCELLO" if m.area == "world" else "DI NUOVO ALL'INGRESSO")


# ------------------------------------------------------------------ cassa, lanterne, buio
static func _box_step(m, _dt: float) -> void:
	if alarm_t >= 0.0 or not has_box:
		_show_box(m, false)
		return
	if m.prompt == "" and m.near_obj == null and m.state == "play" and (boxed or _guard_near(m)):
		var key: String = Keybinds.pad_text("interact") if m.use_pad else Keybinds.key_text("interact")
		m.prompt = "%s  %s" % [key, "ESCI DALLA CASSA" if boxed else "NASCONDITI NELLA CASSA"]
		if Input.is_action_just_pressed("interact"):
			boxed = not boxed
			m.snd("step")
	_show_box(m, boxed)


## la cassa si offre solo quando serve: una ronda a portata di cono (o ci si e' gia' dentro)
static func _guard_near(m) -> bool:
	for g: Dictionary in guards:
		if is_instance_valid(g["e"]) and (g["e"] as Enemy).position.distance_to(m.player.position) < VIEW * 1.6:
			return true
	return false


static func _show_box(m, show: bool) -> void:
	if not (m.skin is W3DSkin):
		return
	var sk: W3DSkin = m.skin
	if show and not is_instance_valid(_box):
		_box = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.15, 0.95, 0.9)
		_box.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.62, 0.48, 0.3)
		mat.roughness = 1.0
		mat.emission_enabled = true          # al buio resta appena leggibile: cartone, non un buco nero
		mat.emission = Color(0.16, 0.12, 0.07)
		_box.material_override = mat
		var tape := MeshInstance3D.new()       # il nastro sul coperchio
		var tm := BoxMesh.new()
		tm.size = Vector3(1.17, 0.02, 0.18)
		tape.mesh = tm
		var tmat := StandardMaterial3D.new()
		tmat.albedo_color = Color(0.68, 0.6, 0.45)
		tape.material_override = tmat
		tape.position.y = 0.48
		_box.add_child(tape)
		sk.vp.add_child(_box)
	if is_instance_valid(_box):
		_box.visible = show
		if show:
			var p: Vector2 = m.player.position / 16.0
			_box.position = Vector3(p.x, sk._disegno_y(p.x, p.y) + 0.47, p.y)
			_box.rotation.y = atan2(-m.player.face.x, -m.player.face.y) if m.player.face.length() > 0.1 else _box.rotation.y


static func _lanterns(m) -> void:
	if not (m.skin is W3DSkin):
		return
	var sk: W3DSkin = m.skin
	for g: Dictionary in guards:
		var e = g["e"]
		if not is_instance_valid(e) or not g.has("light"):
			continue
		var p: Vector2 = e.position / 16.0
		var face := float(g["face"])
		var y: float = sk._disegno_y(p.x, p.y)
		var hand := Vector3(p.x + cos(face) * 0.35, y + 1.5, p.y + sin(face) * 0.35)
		var sp: SpotLight3D = g["light"]
		sp.position = hand
		if not sp.has_meta("e0"):
			sp.set_meta("e0", sp.light_energy)
		sp.light_energy = float(sp.get_meta("e0")) * (2.6 if Materia.accesa else 1.0)      # nella grafica nuova il terreno e' piu' scuro: il cono deve leggersi
		var aim := Vector3(p.x + cos(face) * 4.0, y, p.y + sin(face) * 4.0)
		if hand.distance_to(aim) > 0.1:
			sp.look_at(aim, Vector3.UP)
		(g["halo"] as OmniLight3D).position = hand
		var cone: MeshInstance3D = g["cone"]
		cone.position = Vector3(p.x, 0.06, p.y)
		cone.rotation.y = -face
		cone.visible = alarm_t < 0.0
		# il cono si scalda col sospetto
		var s := clampf(float(g["sus"]), 0.0, 1.0)
		(g["cmat"] as ShaderMaterial).set_shader_parameter("tint", Color(1.0, lerpf(0.7, 0.2, s), lerpf(0.3, 0.12, s), 1.0))
		(g["cmat"] as ShaderMaterial).set_shader_parameter("fade", (0.12 if visor else 0.3) + 0.25 * s)      # a occhio nudo il bordo del cono serve di piu'


static func _view(m) -> void:
	if _mat == null or not (m.skin is W3DSkin):
		return
	var sk: W3DSkin = m.skin
	var p: Vector2 = m.player.position / 16.0
	var wp := Vector3(p.x, sk._disegno_y(p.x, p.y) + 0.8, p.y)
	var uv := Vector2(0.5, 0.5)
	if sk.cam != null and not sk.cam.is_position_behind(wp):
		uv = sk.cam.unproject_position(wp) / Vector2(sk.vp.size)
	var vs := Vector2(sk.vp.size)
	if sk.fpv:            # in prima persona si guarda avanti: il cerchio sta al centro ed e' molto piu' largo
		uv = Vector2(0.5, 0.55)
	_mat.set_shader_parameter("eroe", uv)
	_mat.set_shader_parameter("aspetto", vs.x / maxf(vs.y, 1.0))
	_mat.set_shader_parameter("raggio", 0.42 if sk.fpv else 0.11)
	_mat.set_shader_parameter("raggio_visore", 1.05 if sk.fpv else 0.42)
	_mat.set_shader_parameter("visore", 1.0 if visor else 0.0)
	_mat.set_shader_parameter("forza", fade)
	_rect.visible = fade > 0.0
