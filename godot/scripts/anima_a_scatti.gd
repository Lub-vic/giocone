extends AnimationPlayer
## Le mosse dei personaggi disegnati vanno a scatti, come un cartone fatto a mano: l'animazione avanza
## "scatti" volte al secondo invece che a ogni fotogramma. Nell'editor si vede fluida (lo script non gira li').

@export var scatti := 12.0

var _acc := 0.0


func _ready() -> void:
	callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL


func _process(dt: float) -> void:
	_acc += dt
	var st := 1.0 / maxf(scatti, 1.0)
	if _acc >= st:
		var n := floorf(_acc / st)
		_acc -= n * st
		advance(n * st)
