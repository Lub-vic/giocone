class_name CarTrip
extends "res://scripts/car_drive.gd"
## LA GUIDA COME MISSIONE (Atto II): la stessa auto della prova, senza apparecchio, con una meta. La freccia segue le
## strade vere, perche' in linea d'aria ci sono fiumi. Cio' che si distrugge torna com'era scendendo.

const AHEAD := 24           # punti della strada: la freccia guarda avanti
const ARRIVE := 9.0         # celle dalla fine del percorso

var route: Array = []       # punti in celle, dalla partenza al villaggio
var start_pos := Vector2.ZERO
var here := 0               # punto del percorso piu' vicino, non torna indietro


func setup(m, _with_device: bool) -> void:
	super(m, false)
	start_pos = m.player.position
	intro = "PORTA IL CARRO A VESPRA: SEGUI LA FRECCIA"


func _build_models() -> void:
	super()
	ship.mesh = sk.era80._mesh("auto_argento")


## il punto della strada verso cui andare
func waypoint() -> Vector2:
	if route.is_empty():
		return at
	var best := INF
	for i in route.size():
		var d: float = at.distance_squared_to(route[i])
		if d < best:
			best = d
			here = i
	return route[mini(here + AHEAD, route.size() - 1)]


func arrived() -> bool:
	return not route.is_empty() and at.distance_to(route[route.size() - 1]) < ARRIVE


func _process(dt: float) -> void:
	super(dt)
	if main.state == "play" and main.ufo == self and arrived():
		set_process(false)
		Campaign.trip_won.call_deferred(main)


func _draw_hud() -> void:
	super()
	if route.is_empty():
		return
	draw_arrow(waypoint(), "VESPRA %d M" % int(at.distance_to(route[route.size() - 1])))


## freccia attorno al mezzo verso un punto del mondo
func draw_arrow(to: Vector2, label: String) -> void:
	var dir := to - at
	if dir.length() < 1.0:
		return
	dir = dir.normalized()
	var mid: Vector2 = ctl.size * 0.5
	var tip := mid + dir * 74.0
	var side := Vector2(-dir.y, dir.x)
	ctl.draw_colored_polygon(PackedVector2Array([tip + dir * 9.0, tip - dir * 5.0 + side * 7.0, tip - dir * 5.0 - side * 7.0]), Color(1.0, 0.85, 0.25))
	_text(label, Vector2(0, 28.0), Color(1.0, 0.85, 0.25), ctl.size.x, HORIZONTAL_ALIGNMENT_CENTER)
