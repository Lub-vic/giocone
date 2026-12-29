class_name Vento
extends RefCounted
## Un vento solo per tutto il mondo: erba, chiome, stracci, fiamme, fumo dei camini, mantello, pioggia, neve e foschia vanno
## dalla stessa parte e prendono la stessa raffica, che attraversa la scena. La forza la decide il tempo che fa.
## Gli shader lo leggono da "vento" (xy verso, z forza, w quanto ha camminato la raffica) con vento_raffica() di materia.gdshaderinc.

const DIR := Vector2(0.9292, 0.3696)
const TEMPO := {"": 0.85, "fog": 0.35, "rain": 1.25, "snow": 1.0, "storm": 1.9}

static var forza := 1.0
static var corsa := 0.0
static var _t := 0.0
static var _fumo := 0


static func giro(sk: W3DSkin, dt: float) -> void:
	_t += dt
	if not sk.world_on:
		forza = 0.0
		RenderingServer.global_shader_parameter_set("vento", Vector4(DIR.x, DIR.y, 0.0, corsa))
		return
	# non e' mai uguale: respira piano, di notte si alza un poco
	var meta: float = float(TEMPO.get(str(sk.gm.weather), 0.85)) * (0.88 + 0.22 * sin(_t * 0.061) + 0.10 * sin(_t * 0.173 + 2.0))
	forza = meta if forza <= 0.0 else move_toward(forza, meta, dt * 0.15)
	corsa = fmod(corsa + dt * (0.24 + 0.18 * forza), 4096.0)
	RenderingServer.global_shader_parameter_set("vento", Vector4(DIR.x, DIR.y, forza, corsa))
	_fumo += 1
	if _fumo % 30 == 0:      # i camini: il fumo si piega di quanto tira
		var g := Vector3(DIR.x * 0.26 * forza, 0.05, DIR.y * 0.26 * forza)
		for k in sk.chunks:
			for riga: Array in sk.chunks[k].get("fumi", []):
				if is_instance_valid(riga[1]):
					(riga[1] as CPUParticles3D).gravity = g


## la raffica in un punto, uguale a vento_raffica() degli shader (0..1)
static func raffica(p: Vector2) -> float:
	return smoothstep(0.30, 0.85, _vn(Vector2(p.dot(DIR) * 0.07 - corsa, p.dot(Vector2(-DIR.y, DIR.x)) * 0.05)))


static func _h(p: Vector2) -> float:
	var x := fposmod(p.x * 0.1031, 1.0)
	var y := fposmod(p.y * 0.1030, 1.0)
	var d := x * (y + 33.33) + y * (x + 33.33)
	return fposmod((x + d + y + d) * (x + d), 1.0)


static func _vn(p: Vector2) -> float:
	var i := p.floor()
	var f := p - i
	f = f * f * (Vector2(3, 3) - 2.0 * f)
	return lerpf(lerpf(_h(i), _h(i + Vector2(1, 0)), f.x), lerpf(_h(i + Vector2(0, 1)), _h(i + Vector2(1, 1)), f.x), f.y)
