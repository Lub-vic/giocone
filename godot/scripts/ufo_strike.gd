class_name UfoStrike
extends "res://scripts/ufo_flight.gd"
## IL VOLO COME MISSIONE (fine Atto IV): il relitto riparato brucia le tre radici della cenere con il laser.

const HIT := 4.5            # celle: quanto vicino deve stare il mirino
const BURN := 2.5           # secondi di laser per radice

var targets: Array = []     # punti in celle
var left: Array = []        # secondi di laser che mancano a ogni radice
var nodes: Array = []
var start_pos := Vector2.ZERO


func setup(m, _with_device: bool) -> void:
	super(m, true)
	start_pos = m.player.position
	intro = "BRUCIA LE TRE RADICI DELLA CENERE COL LASER"


func _ready() -> void:
	super()
	for t: Vector2 in targets:
		left.append(BURN)
		var n := Node3D.new()
		root.add_child(n)
		var o := W3DBuilder.new()
		var r := RandomNumberGenerator.new()
		r.seed = hash(t)
		for i in 26:
			var q := Vector3(r.randf_range(-4.0, 4.0), 0.0, r.randf_range(-4.0, 4.0))
			var tip := q * 0.35 + Vector3(0, r.randf_range(6.0, 13.0), 0)
			o.shard(q, tip, r.randf_range(1.0, 1.9), 0.12, Color(0.16, 0.08, 0.2, 0.1).lerp(Color(0.75, 0.25, 0.9, 0.2), r.randf() * 0.6), 0.2, 0.1, 0.05)
		_mesh(n, o.mesh(), _prop_material())
		_place(n, t, sk.elev_at(t.x, t.y))
		nodes.append(n)


## la radice piu' vicina ancora in piedi (-1 se non ne restano)
func next_target() -> int:
	var best := -1
	for i in targets.size():
		if left[i] > 0.0 and (best < 0 or at.distance_squared_to(targets[i]) < at.distance_squared_to(targets[best])):
			best = i
	return best


func burning(i: int, dt: float) -> void:
	left[i] -= dt
	var n: Node3D = nodes[i]
	n.scale = Vector3.ONE * (0.55 + 0.45 * clampf(left[i] / BURN, 0.0, 1.0))
	if left[i] <= 0.0:
		n.visible = false
		var t: Vector2 = targets[i]
		sk.burst3d(t * 16.0, Color(0.85, 0.4, 1.0), 60, 120.0, 0.9)
		main.shake(6.0)
		main.snd("slam")


func _process(dt: float) -> void:
	super(dt)
	if main.state != "play" or main.ufo != self:
		return
	if laser_on and not rewinding:
		for i in targets.size():
			if left[i] > 0.0 and aim_point().distance_to(targets[i]) < HIT:
				burning(i, dt)
	if not targets.is_empty() and next_target() < 0:
		set_process(false)
		Campaign.trip_won.call_deferred(main)


func _draw_hud() -> void:
	super()
	var i := next_target()
	if i < 0:
		return
	var to: Vector2 = targets[i]
	var standing: int = left.filter(func(v): return v > 0.0).size()
	var label := "RADICI %d  -  %d M" % [standing, int(at.distance_to(to))]
	_text(label, Vector2(0, 28.0), Color(1.0, 0.85, 0.25), ctl.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var dir := to - at
	if dir.length() > 24.0:
		dir = dir.normalized()
		var tip: Vector2 = ctl.size * 0.5 + dir * 74.0
		var side := Vector2(-dir.y, dir.x)
		ctl.draw_colored_polygon(PackedVector2Array([tip + dir * 9.0, tip - dir * 5.0 + side * 7.0, tip - dir * 5.0 - side * 7.0]), Color(1.0, 0.85, 0.25))
