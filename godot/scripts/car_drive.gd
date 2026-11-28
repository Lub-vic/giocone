extends "res://scripts/ufo_flight.gd"
## GUIDA IN AUTO (prova dal menu debug): stesso motore del volo in ufo (mirino, laser, oggetti del Cronotone, cose che
## si distruggono, riavvolgimento, tutto temporaneo), ma a terra e vista dall'alto. RT accelera, LT frena e poi va in
## retromarcia (W / S), la levetta sinistra (A / D) sterza soltanto. L'auto urta muri, case e fiume, travolge
## mostri, recinti, barili e alberi; negli scontri forti danneggia anche gli edifici.

const CAR_SPEED := 17.0
const CAR_TURBO := 27.0
const CAR_REVERSE := 7.0
const CAR_ACCEL := 17.0
const CAR_BRAKE := 34.0
const CAR_STEER := 3.0          # radianti al secondo a piena sterzata
const CAR_COAST := 10.0         # rallentamento a pedali lasciati
const CAR_VIEW := 38.0
const CAR_MODEL := "auto1"      # la berlina anni '80 del villaggio (blu)
const CRUSH := ["fence", "barrel", "crate", "hay", "tree", "lamp", "sign", "bush", "bench", "cart", "woodpile"]
const CRUSH_SPEED := 5.0        # sotto questa velocita' si resta bloccati
const CRASH_SPEED := 9.0        # sopra questa velocita' l'urto danneggia gli edifici

var heading := 0.0              # angolo del muso sul piano
var speed := 0.0
var car_y := 0.0
var crash_cd := 0.0


func setup(m, with_device: bool) -> void:
	super(m, with_device)
	view_radius = CAR_VIEW
	aim_max = 14.0
	bomb_arc = 4.5
	aim = Vector2(8, 0)
	intro = "AL VOLANTE: LASER E OGGETTI DEL CRONOTONE"


func _ready() -> void:
	super()
	at = _start_spot(at)
	car_y = sk.elev_at(at.x, at.y)
	ground = car_y


## il punto piu' vicino con spazio per l'auto e un tratto libero davanti: verso est se si puo', se no nelle altre
## direzioni. Si pretende poco: nel villaggio, fra lampioni e casse, i lunghi rettilinei liberi non sempre ci sono.
func _start_spot(p: Vector2) -> Vector2:
	for need: int in [10, 6, 2, 0]:      # passi liberi richiesti davanti (di mezza unita')
		for ring in 20:
			for a in (1 if ring == 0 else 16):
				var q := p + Vector2.from_angle(TAU * a / 16.0) * (ring * 0.7)
				for turn: float in [0.0, PI, PI * 0.5, -PI * 0.5, PI * 0.25, -PI * 0.25, PI * 0.75, -PI * 0.75]:
					var clear := true
					for i in need + 1:
						if not _free_car(q + Vector2.from_angle(turn) * (i * 0.5), turn):
							clear = false
							break
					if clear:
						heading = turn
						return q
	return p


func _free_car(p: Vector2, angle: float) -> bool:
	var fwd := Vector2.from_angle(angle)
	for off: float in [1.35, 0.0, -1.35]:
		if not sk.world_free((p + fwd * off) * 16.0, 15.0):
			return false
	return true


func _build_models() -> void:
	super()
	ship.mesh = sk.era80._mesh(CAR_MODEL)
	ship.scale = Vector3.ONE
	shadow.visible = false


## le armi stanno sul tetto
func _ship3() -> Vector3:
	return Vector3(at.x, car_y + 2.3, at.y)


# ------------------------------------------------------------------ guida
func _fly(dt: float) -> void:
	crash_cd -= dt
	var gas := Input.get_action_strength("car_gas")
	var brake := Input.get_action_strength("car_brake")
	var top := CAR_TURBO if Input.is_action_pressed("dash") else CAR_SPEED
	if brake > 0.05:
		if speed > 0.4:      # prima si frena, poi (continuando a premere) si va indietro
			speed = move_toward(speed, 0.0, CAR_BRAKE * brake * dt)
		else:
			speed = move_toward(speed, -CAR_REVERSE * brake, CAR_ACCEL * dt)
	elif gas > 0.05:
		var want := top * gas
		var rate := CAR_BRAKE if speed < -0.4 else (CAR_ACCEL if want > speed else CAR_COAST)
		speed = move_toward(speed, want, rate * dt)
	else:
		speed = move_toward(speed, 0.0, CAR_COAST * dt)
	# lo sterzo serve solo se l'auto si muove; in retromarcia il muso gira al contrario, come in un'auto vera
	var steer := Input.get_axis("move_left", "move_right")
	var grip := clampf(absf(speed) / 6.0, 0.0, 1.0) * (1.0 - 0.28 * clampf(absf(speed) / CAR_TURBO, 0.0, 1.0))
	heading = wrapf(heading + steer * CAR_STEER * grip * signf(speed) * dt, -PI, PI)
	var fwd := Vector2.from_angle(heading)
	vel = fwd * speed
	_ram(fwd)
	var step := vel * dt
	if step == Vector2.ZERO:
		return
	var next := (at + step).clamp(Vector2(16, 16), Vector2(Game.MW - 16, Game.MH - 16))
	if _free_car(next, heading) or not _free_car(at, heading):      # se si e' gia' incastrati si puo' uscire
		at = next
		return
	_crash(fwd)
	# contro un muro di striscio si scivola lungo il lato libero
	for slide: Vector2 in [Vector2(step.x, 0), Vector2(0, step.y)]:
		if slide.length() > step.length() * 0.35 and _free_car(at + slide, heading):
			at += slide
			speed *= 0.94
			return
	speed = -speed * 0.22


## il muso travolge mostri e cose leggere
func _ram(fwd: Vector2) -> void:
	var force := absf(speed)
	var nose := at + fwd * (2.1 if speed >= 0.0 else -2.1)
	if force >= CRUSH_SPEED:
		for t in targets_near(nose, 0.9):
			if CRUSH.has(t["kind"]):
				_damage(t, 999.0)
				speed *= 0.9
	for e in main.enemies.duplicate():
		if not is_instance_valid(e) or e.dying:
			continue
		var q: Vector2 = e.position / 16.0
		var d := q.distance_to(nose)
		if force > 3.0 and d < 7.0:      # chi vede arrivare l'auto scappa di lato
			var mood := _mood(e)
			mood["dir"] = (q - at).normalized()
			mood["t"] = 1.2
			mood["flee"] = true
		if force >= CRUSH_SPEED and (d < 1.7 or q.distance_to(at) < 1.7):
			_damage_monster(e, force * 14.0)
			if is_instance_valid(e) and e.is_inside_tree():
				e.position += fwd * signf(speed) * 28.0      # sopravvissuto: sbalzato via
			speed *= 0.93


## urto contro qualcosa di solido
func _crash(fwd: Vector2) -> void:
	var force := absf(speed)
	if force < CRASH_SPEED or crash_cd > 0.0:
		return
	crash_cd = 0.35
	var nose := at + fwd * (2.3 if speed >= 0.0 else -2.3)
	for t in targets_near(nose, 0.7):
		if BUILDINGS.has(t["kind"]):
			_damage(t, force * 2.4)
	sk.burst3d(nose * 16.0, Color(1.0, 0.75, 0.3), 14, force * 4.0, 0.35)
	main.shake(minf(6.0, force * 0.25))
	main.snd("slam")


## ai bersagli del volo si aggiungono i recinti, che a terra contano
func targets_near(p: Vector2, radius: float) -> Array:
	var out := super(p, radius)
	var off: Vector2 = sk.world_off
	var local_p := p - off
	for ck in sk.chunks:
		if Vector2((ck.x + 0.5) * sk.CHS, (ck.y + 0.5) * sk.CHS).distance_to(local_p) > radius + sk.CHS:
			continue
		for item in sk.chunks[ck].get("breakables", []):
			if str(item["kind"]) != "fence":
				continue
			var a: Vector2 = item["a"]
			var ab: Vector2 = (item["b"] as Vector2) - a
			var near := a + ab * clampf((local_p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
			if near.distance_to(local_p) > radius + 0.5:
				continue
			var local: Vector2 = item["pos"]
			var key := Vector2i(roundi(local.x * 100.0), roundi(local.y * 100.0))
			var id := "g%d,%d" % [key.x, key.y]
			if not gone.has(id):
				out.append({"id": id, "kind": "fence", "p": near + off, "local": local, "hit": near, "r": 0.5, "chunk": ck, "key": key})
	return out


## cio' che si distrugge smette subito di fermare l'auto (il blocco si ridisegna qualche istante dopo)
func _break(t: Dictionary) -> void:
	super(t)
	if not sk.chunks.has(t["chunk"]):
		return
	var cols: Array = sk.chunks[t["chunk"]]["cols"]
	var centre: Vector2 = t.get("hit", (t["p"] as Vector2) - sk.world_off)
	var size := float(t["r"])
	for i in range(cols.size() - 1, -1, -1):
		var cl: Array = cols[i]
		var gap := (cl[1] as Vector2).distance_to(centre)
		var mine := false
		if BUILDINGS.has(t["kind"]):
			mine = gap < size * 0.8
		elif t["kind"] == "fence":      # il tratto di recinto: un ostacolo sottile che passa di li'
			mine = _thin(cl) and sk._col_hit(cl, centre, 0.3)
		else:      # solo l'ingombro piccolo dell'oggetto travolto: mai quello di una casa a ridosso
			mine = gap < size * 0.8 and _extent(cl) <= size + 0.5
		if mine:
			cols.remove_at(i)


## mezza dimensione piu' lunga di un ostacolo
func _extent(cl: Array) -> float:
	return float(cl[2]) if cl[0] == "c" else maxf((cl[2] as Vector2).x, (cl[2] as Vector2).y)


func _thin(cl: Array) -> bool:
	return float(cl[2]) <= 0.35 if cl[0] == "c" else minf((cl[2] as Vector2).x, (cl[2] as Vector2).y) <= 0.3


# ------------------------------------------------------------------ vista e modello
## l'auto poggia sul terreno e si inclina con la pendenza, restando rigida
func _animate_body(dt: float) -> void:
	var fwd := Vector2.from_angle(heading)
	var side := Vector2(-fwd.y, fwd.x)
	var front := at + fwd * 1.28
	var back := at - fwd * 1.28
	var yf := sk.elev_at(front.x, front.y)
	var yb := sk.elev_at(back.x, back.y)
	var yl := sk.elev_at(at.x - side.x, at.y - side.y)
	var yr := sk.elev_at(at.x + side.x, at.y + side.y)
	car_y = lerpf(car_y, (yf + yb) * 0.5, 1.0 - exp(-dt * 16.0))
	var z := Vector3(fwd.x * 2.56, yf - yb, fwd.y * 2.56).normalized()
	var across := Vector3(side.x * 2.0, yr - yl, side.y * 2.0).normalized()
	var up := across.cross(z).normalized()
	if up.y < 0.0:
		up = -up
	var x := up.cross(z).normalized()
	var want := Basis(x, up, z).orthonormalized()
	ship.transform = Transform3D(Basis(ship.transform.basis.get_rotation_quaternion().slerp(want.get_rotation_quaternion(), 1.0 - exp(-dt * 14.0))), Vector3(at.x, car_y + 0.04, at.y))


func camera(_dt: float) -> void:
	sk.curve = 0.0
	var focus := at + vel * 0.3 + aim * 0.2      # si guarda un po' avanti
	var shake := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.0) * sk.shake * 0.12
	sk.cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	sk.cam.fov = 44.0
	sk.cam.near = 1.0
	sk.cam.far = 200.0
	sk.cam.position = Vector3(focus.x, ground + 29.0, focus.y + 16.0) + shake
	sk.cam.look_at(Vector3(focus.x, ground + 1.0, focus.y), Vector3.UP)


func _ground_target() -> float:
	return car_y


# ------------------------------------------------------------------ tempo
func _record() -> void:
	super()
	if not history.is_empty():
		(history[history.size() - 1] as Array).append(heading)


func _rewind(dt: float) -> void:
	super(dt)
	speed = 0.0
	if not history.is_empty() and (history[history.size() - 1] as Array).size() > 3:
		heading = history[history.size() - 1][3]


func _fly_hints(pad: bool) -> Array:
	if pad:
		return [["LS", "STERZA"], ["RT", "GAS"], ["LT", "FRENO/RETRO"], [Keybinds.pad_text("dash"), "TURBO"], ["RS", "MIRINO"]]
	return [["A D", "STERZA"], ["W", "GAS"], ["S", "FRENO/RETRO"], [Keybinds.key_text("dash"), "TURBO"], ["MOUSE", "MIRINO"]]


func _laser_pressed() -> bool:
	return Input.is_action_pressed("car_laser")


func _laser_key(pad: bool) -> String:
	return "LB" if pad else "CLICK DX"
