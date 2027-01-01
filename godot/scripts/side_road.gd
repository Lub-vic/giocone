class_name SideRoad
extends RefCounted
## SCORRIMENTO LATERALE NEL MONDO VERO. Non e' una scena a parte: Kilgore percorre una strada vera e la camera gli sta
## di fianco, girando con le curve. Cio' che si alza fra la camera e la strada non si disegna (shader, w3d_side_cut);
## il terreno resta. Qui stanno la strada e la camera; il gioco (salti, tiri, nemici) e' in side_play.gd.

const ROUTE := [0, 1, 3]            # le vie in fila (indici in main.ROADS): dal villaggio, per la palude, alla cattedrale
const CAM_DIST := 22.5              # celle fra la camera e la strada
const CAM_HIGH := 6.2
const CAM_LOOK := 2.4
const LOOK_AHEAD := 3.4             # la camera guarda un poco avanti rispetto a dove va l'eroe
const TURN_SPAN := 13.0             # celle prese da una parte e dall'altra per decidere da che lato guardare
const CULL_MARGIN := 26.0           # piu' della quota massima del terreno
const FIRST_CELL := 11.0            # si parte appena fuori da barili e cataste del villaggio, che stanno sulla linea

var main: Node2D
## un tratto diverso dalla Via della Cenere (tappa di atti.json): tratte [via, al contrario], celle, tema degli
## incontri, testo dell'obiettivo ("meta"), frase finale ("fine"), oggetto da prendere in fondo ("premio")
var spec := {}
var over_hill := 0.0                # quanto la camera si e' alzata per vedere oltre un pendio
var widened := {}                   # maglie col riquadro allargato, da rimettere a posto uscendo
var sweep := 0
var pts := PackedVector2Array()     # la mezzeria della strada, in coordinate di gioco
var cum := PackedFloat32Array()     # strada percorsa fino a ogni punto
var length := 0.0                   # in coordinate di gioco
var s := 0.0                        # dove sta l'eroe lungo la strada
var facing := 1.0
var play: SidePlay
var frozen := false                  # le prove fanno avanzare il gioco a passi loro
var home := Vector2.ZERO
var home_face := Vector2.RIGHT
var home_vitals := {}                # vita, stamina, mana e fiale: uscendo tornano come prima
var start_s := 0.0
var far_pin := Vector2.INF          # il fondo della pista, tenuto costruito: cio' che si vede da lontano non spunta
var cam_dir := Vector2.ZERO         # verso della strada seguito (con calma) dalla camera
var cam_at := Vector2.ZERO
var cam_y := 0.0
var cam_ready := false


func setup(m: Node2D, from_cells := 0.0, wanted := {}) -> bool:
	main = m
	spec = wanted if wanted.has("tratte") or wanted.has("lista") or wanted.has("custode") else {}
	var sk := m.skin as W3DSkin
	if sk == null:
		return false
	var cells: Array = route_cells(m, spec)
	if cells.size() < 12:
		return false
	# la stessa linea con cui la strada e' dipinta sul terreno
	var axis: PackedVector2Array = sk._road_axis(cells, W3DSkin.MAIN_WOBBLE)
	pts.clear()
	cum.clear()
	length = 0.0
	for i in axis.size():
		var p := axis[i] * Game.TS
		if i > 0:
			length += p.distance_to(pts[pts.size() - 1])
		pts.append(p)
		cum.append(length)
	home = m.player.position
	home_face = m.player.face
	var p: Player = m.player
	home_vitals = {"hp": p.hp, "st": p.st, "mana": p.mana, "flasks": p.flasks}
	p.hp = p.max_hp
	p.st = p.max_st
	p.mana = p.max_mana
	p.flasks = p.max_flasks
	start_s = clampf(maxf(from_cells, FIRST_CELL) * Game.TS, 0.0, length - 4.0 * Game.TS)
	s = start_s
	m.player.position = point(s)
	m.player.face = heading(s)
	if str(spec.get("premio", "")) == "ruota":
		# la cittadella in fondo si costruisce dall'inizio, altrimenti spunta di colpo: si fissa il suo centro, non la strada
		var tip := pts[pts.size() - 1] / Game.TS - sk.world_off
		var nearest := 1e9
		for mg: Array in sk.megas:
			if (mg[1] as Vector2).distance_to(tip) < nearest:
				nearest = (mg[1] as Vector2).distance_to(tip)
				far_pin = mg[1]
		if far_pin != Vector2.INF:
			sk.pins.append(far_pin)
	play = SidePlay.new()
	play.setup(self)
	return true


## le vie del percorso in fila, senza ripetere le celle dove si congiungono
static func route_cells(m: Node2D, wanted := {}) -> Array:
	if wanted.has("lista"):      # le celle gia' in fila (tuono.gd)
		return wanted["lista"]
	var legs: Array = []
	if wanted.has("tratte"):
		legs = wanted["tratte"]
	else:
		for id0: int in ROUTE:
			legs.append([id0, 0])
	var out: Array = []
	for leg: Array in legs:
		var id := int(leg[0])
		if not m.road_paths.has(id):
			return []
		var cells: Array = (m.road_paths[id] as Array).duplicate()
		if int(leg[1]) == 1:
			cells.reverse()
		for c in cells:
			if out.is_empty() or out[out.size() - 1] != c:
				out.append(c)
	if wanted.has("celle"):
		out = out.slice(0, int(wanted["celle"]))
	return out


func _segment(at: float) -> int:
	return clampi(cum.bsearch(at) - 1, 0, pts.size() - 2)


func point(at: float) -> Vector2:
	var i := _segment(at)
	var span := maxf(cum[i + 1] - cum[i], 0.001)
	return pts[i].lerp(pts[i + 1], clampf((at - cum[i]) / span, 0.0, 1.0))


## il verso della strada in un punto, ammorbidito su un paio di celle
func heading(at: float, span := 1.6) -> Vector2:
	var way := point(minf(at + span * Game.TS, length)) - point(maxf(at - span * Game.TS, 0.0))
	return way.normalized() if way.length_squared() > 0.01 else Vector2.RIGHT


## il punto della strada piu' vicino, cercato attorno a "near"
func project(p: Vector2, near: float, reach := 24.0) -> float:
	var best := near
	var dist := INF
	var q := maxf(near - reach * Game.TS, 0.0)
	var to := minf(near + reach * Game.TS, length)
	while q <= to:
		var d := point(q).distance_squared_to(p)
		if d < dist:
			dist = d
			best = q
		q += Game.TS * 0.5
	return best


func update(dt: float) -> void:
	var sk := main.skin as W3DSkin
	if sk != null and sk.passaggio_in_corso() and absf(s - start_s) < 1.0:
		# la camera sta scendendo di lato: Kilgore raggiunge la strada coi suoi passi, poi si gioca
		var k := smoothstep(0.0, 0.85, sk.pass_t / sk.pass_dur)
		var to := point(start_s)
		main.player.position = home.lerp(to, k)
		var way := to - home
		main.player.face = way.normalized() if k < 0.8 and way.length() > Game.TS * 0.5 else heading(start_s)
		if sk.pass_t < sk.pass_dur * 0.85:
			return
	if not frozen:
		play.step(dt)


func objective() -> String:
	return play.objective()


## dalla strada verso la camera
func toward() -> Vector2:
	return Vector2(-cam_dir.y, cam_dir.x)


## la camera di fianco: perpendicolare alla strada, vista presa su un tratto lungo cosi' le curve strette non la strappano
func camera(sk: W3DSkin, dt: float) -> void:
	var want_dir := heading(s, TURN_SPAN)
	var want_at := point(s) / Game.TS + heading(s) * facing * LOOK_AHEAD
	var jolt := play.shake * 0.35 if play != null else 0.0
	var lift := maxf(0.0, play.h) * 0.35 if play != null else 0.0
	var want_y: float = sk.elev_at(point(s).x / Game.TS, point(s).y / Game.TS)
	# durante lo stormo la camera sta ferma sull'arena e guarda piu' in alto
	if play != null and play.stormo != null and play.stormo.penned():
		var mid: float = play.stormo.center * Game.TS
		want_dir = heading(mid, TURN_SPAN)
		want_at = point(mid) / Game.TS
		want_y = sk.elev_at(want_at.x, want_at.y)
		lift = 2.2
	# nel duello la camera e' quella di sempre, solo ferma sul ring: da vicino le figure perdono (8 dic)
	if play != null and play.duello != null and play.duello.active():
		var ring: float = play.duello.center * Game.TS
		want_dir = heading(ring, TURN_SPAN)
		want_at = point(ring) / Game.TS
		want_y = sk.elev_at(want_at.x, want_at.y)
		lift = 0.0
	# nelle fonderie, finche' si combatte, la camera sta ferma sulla piazza
	if play != null and play.tuono != null:
		lift = 0.0
		if play.tuono.locked():
			var square: float = play.tuono.arena_x() * Game.TS
			want_dir = heading(square, TURN_SPAN)
			want_at = point(square) / Game.TS
			want_y = sk.elev_at(want_at.x, want_at.y)
	if not cam_ready:
		cam_dir = want_dir
		cam_at = want_at
		cam_y = want_y
		cam_ready = true
	else:
		cam_dir = Vector2.from_angle(lerp_angle(cam_dir.angle(), want_dir.angle(), 1.0 - exp(-dt * 1.8)))
		cam_at = cam_at.lerp(want_at, 1.0 - exp(-dt * 4.0))
		cam_y = lerpf(cam_y, want_y, 1.0 - exp(-dt * 4.0))
	var side := toward()      # con questo verso "avanti" va a destra
	sk.stand_material_sync()
	if sweep % 4 == 0:
		_widen(sk.vp)
	sweep += 1
	var cam: Camera3D = sk.cam
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 38.0
	cam.near = 0.3
	cam.far = 160.0
	var eye := cam_at + side * CAM_DIST
	var jitter := Vector3(randf_range(-jolt, jolt), randf_range(-jolt, jolt) + (play.botto if play != null else 0.0), 0.0)
	var base := maxf(cam_y + CAM_HIGH + lift * 0.6, sk.elev_at(eye.x, eye.y) + 1.5)
	var need := maxf(0.0, _see_over(sk, eye) - base)
	# sale in fretta quando serve, ridiscende con calma
	over_hill = need if dt <= 0.0 or need > over_hill + 3.0 else lerpf(over_hill, need, 1.0 - exp(-dt * (5.0 if need > over_hill else 1.5)))
	cam.position = Vector3(eye.x, base + over_hill, eye.y) + jitter
	cam.look_at(Vector3(cam_at.x, cam_y + CAM_LOOK + lift + over_hill * 0.12, cam_at.y) + jitter, Vector3.UP)
	if play != null and play.casellante != null:
		play.casellante.camera(cam)
	var here := point(s) / Game.TS
	RenderingServer.global_shader_parameter_set("w3d_side_cut", Vector4(here.x, here.y, side.x, side.y))


## da che altezza, in "eye", si vedono Kilgore e un tratto di strada dietro e davanti senza che un pendio li copra
func _see_over(sk: W3DSkin, eye: Vector2) -> float:
	var best := -1e9
	for ahead in [-3.0, 0.0, 5.0]:
		var spot := point(s + ahead * facing * Game.TS) / Game.TS
		var goal: float = sk.elev_at(spot.x, spot.y) + 0.12      # si devono vedere i piedi
		for i in range(1, 14):
			var t := i / 15.0
			var p := eye.lerp(spot, t)
			best = maxf(best, (sk.elev_at(p.x, p.y) + 0.35 - goal * t) / (1.0 - t))
	return best


## il mondo viene alzato sulle colline dallo shader: il motore, che decide cosa e' inquadrato guardando le maglie
## a quota zero, dalla camera bassa di fianco le scarterebbe. Se ne allarga il riquadro.
func _widen(node: Node) -> void:
	for child in node.get_children():
		if child is GeometryInstance3D:
			var g := child as GeometryInstance3D
			if g.extra_cull_margin < CULL_MARGIN:
				widened[g.get_instance_id()] = g.extra_cull_margin
				g.extra_cull_margin = CULL_MARGIN
		_widen(child)


## le maglie tornano al loro riquadro
func stringi() -> void:
	for id in widened:
		if is_instance_id_valid(id):
			(instance_from_id(id) as GeometryInstance3D).extra_cull_margin = widened[id]
	widened.clear()


func shutdown(sk: W3DSkin) -> void:
	if sk == null or not sk.passaggio_in_corso():      # risalendo la camera e' ancora bassa: le stringe lei alla fine
		stringi()
	if sk != null and far_pin != Vector2.INF:
		sk.pins.erase(far_pin)
	if play != null:
		play.shutdown()
	RenderingServer.global_shader_parameter_set("w3d_side_cut", Vector4.ZERO)
	if sk != null:
		sk.mat_prop.set_shader_parameter("side_cut_exempt", 1.0)
		sk.cam.rotation_degrees = Vector3(-90, 0, 0)
		sk.cam.h_offset = 0.0
		sk.cam.v_offset = 0.0
		sk.cam.near = 2.0
		sk.cam.far = 120.0
		sk.cam.fov = 38.6
