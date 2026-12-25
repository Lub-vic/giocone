class_name CosaMano
extends Node3D
## La mano che esce dal fango sotto Kilgore (prima e seconda fase della Cosa): l'avviso e' lei stessa. Il fango si gonfia
## e trema, spuntano le dita, poi l'avambraccio scatta fuori; resta un momento e rientra. Niente segni a terra: con la
## camera bassa non si leggerebbero.
## Con `sasso` = true e' invece un blocco strappato al nido, che vola ad arco da `da` ad `a`.

const SCATTO := 0.13
const RESTA := 0.55
const RIENTRA := 0.7

static var _braccio: ArrayMesh
static var _zolle: ArrayMesh
static var _blocchi: Array = []

var avviso := 1.2
var materiale: Material
var sasso := false
var da := Vector3.ZERO
var a := Vector3.ZERO
var arco := 5.0
var t := 0.0
var _mano: MeshInstance3D
var _fango: MeshInstance3D
var _giro := Vector3.ZERO


static func _scultore(seme: int) -> CosaCarne:
	var c := CosaCarne.new()
	c.base = CosaPezzi.new()      # serve solo per le curve e il rumore
	c.rng.seed = seme
	return c


static func prepara() -> void:
	if _braccio != null:
		return
	var c := _scultore(5)
	c.materia = CosaCarne.PELLE
	c.loft([Vector3(0.1, -2.4, 0), Vector3(-0.06, -1.2, 0.05), Vector3(0, 0, 0)], func(u: float, an: float) -> float:
		return lerpf(0.26, 0.13, u) + 0.05 * exp(-pow((u - 0.45) / 0.2, 2.0)) * (1.0 + 0.4 * cos(an * 2.0)), 7, 8, CosaPezzi.DEAD * 1.5, Vector3.BACK)
	c.mano(Vector3.ZERO, Vector3(0.05, 1, 0.12), 1.15, CosaPezzi.DEAD * 1.5)
	_braccio = c.mesh()
	c = _scultore(8)      # le zolle: un cerchio di fango spaccato
	c.materia = CosaCarne.NIENTE
	for i in 9:
		var g := i * TAU / 9.0 + c.rng.randf_range(-0.2, 0.2)
		var r := c.rng.randf_range(0.5, 1.05)
		c.massa(Vector3(cos(g) * r, 0.02, sin(g) * r), Vector3(0.34, c.rng.randf_range(0.16, 0.34), 0.28), Color(0.085, 0.07, 0.055) * c.rng.randf_range(0.8, 1.5), Basis.from_euler(Vector3(c.rng.randf_range(-0.5, 0.5), -g, c.rng.randf_range(-0.3, 0.3))), 6, 4, 0.35)
	_zolle = c.mesh()
	for k in 3:
		c = _scultore(20 + k)
		c.massa(Vector3.ZERO, Vector3(0.62, 0.48, 0.55), Color(0.13, 0.085, 0.06), Basis.IDENTITY, 8, 5, 0.4)
		for j in 4:      # radici e carne che spuntano dal blocco
			var d := Vector3(c.rng.randf_range(-1, 1), c.rng.randf_range(-1, 1), c.rng.randf_range(-1, 1)).normalized()
			c.punta(d * 0.35, d * c.rng.randf_range(0.8, 1.25), 0.13, CosaPezzi.FLESH if j % 2 else Color(0.17, 0.12, 0.08), Vector3(0.1, 0.05, 0))
		_blocchi.append(c.mesh())


func _ready() -> void:
	prepara()
	_mano = MeshInstance3D.new()
	_mano.material_override = materiale
	add_child(_mano)
	if sasso:
		_mano.mesh = _blocchi.pick_random()
		_mano.scale = Vector3.ONE * 1.25
		_giro = Vector3(randf_range(2, 5), randf_range(-3, 3), randf_range(-4, 4))
	else:
		_mano.mesh = _braccio
		_mano.rotation.y = randf_range(-0.5, 0.5)
		_fango = MeshInstance3D.new()
		_fango.mesh = _zolle
		_fango.material_override = materiale
		add_child(_fango)
	avanza(0.0)


## lo muove il boss (cosi' si ferma quando si ferma il gioco); vero finche' serve
func avanza(dt: float) -> bool:
	t += dt
	if sasso:
		var f := clampf(t / avviso, 0.0, 1.0)
		position = da.lerp(a, f) + Vector3(0, arco * 4.0 * f * (1.0 - f), 0)
		_mano.rotation += _giro * dt
		return t < avviso
	var y := -1.75      # tutta sotto
	var gonfio := 1.0
	if t < avviso:
		var f := t / avviso
		gonfio = smoothstep(0.0, 0.55, f)
		y = lerpf(-1.75, -0.62, smoothstep(0.35, 0.85, f))      # le dita, che cercano
		var trema := 0.05 * smoothstep(0.1, 0.9, f)
		_fango.position = Vector3(randf_range(-trema, trema), 0, randf_range(-trema, trema))
		_mano.rotation.x = 0.12 * sin(t * 9.0)
	elif t < avviso + SCATTO:
		y = lerpf(-0.62, 1.35, sqrt((t - avviso) / SCATTO))
	elif t < avviso + SCATTO + RESTA:
		y = 1.35
		_mano.rotation.z = 0.16 * sin((t - avviso) * 14.0) * exp(-(t - avviso) * 3.0)
	else:
		var f := (t - avviso - SCATTO - RESTA) / RIENTRA
		y = lerpf(1.35, -1.9, smoothstep(0.0, 1.0, f))
		gonfio = 1.0 - smoothstep(0.5, 1.0, f)
	_mano.position.y = y
	_fango.scale = Vector3(0.6 + 0.4 * gonfio, maxf(gonfio * (1.6 if t > avviso else 1.15), 0.01), 0.6 + 0.4 * gonfio)
	return t < avviso + SCATTO + RESTA + RIENTRA
