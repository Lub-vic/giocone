extends Node3D
## Le due scene brevi del rampino (dente.tscn, rivelazione.tscn): tutta la regia sta nella timeline "scena"
## dell'AnimationPlayer "Regia" (F6 le fa vedere da sole). Qui: avvio, suoni, salto e fine.

signal finito

var gm                  # Main (nullo quando la scena gira da sola)
var nel_mondo := false  # girata al fienile vero (RampinoStoria)
var _t := 0.0
var _chiusa := false


func _ready() -> void:
	var mosse := get_node_or_null("Figura/Mosse") as AnimationPlayer
	if mosse != null:
		mosse.stop()
		mosse.active = false
	# il volto sotto il cappuccio e' quello della classe scelta
	var volto := get_node_or_null("Volto")
	if volto != null and gm != null:
		var scena := Disegni.file(str(Disegni.CLASSI.get(str(gm.player.cls), "eroe")))
		if ResourceLoader.exists(scena):
			var corpo: Node = (load(scena) as PackedScene).instantiate()
			var testa := corpo.get_node_or_null("Verso/Corpo/Testa")
			if testa != null:
				for c in volto.get_children():
					c.free()
				for c in testa.get_children():
					volto.add_child(c.duplicate())
			corpo.free()
	var regia: AnimationPlayer = $Regia
	regia.animation_finished.connect(func(_n): _chiudi())
	regia.play("scena")


func _process(dt: float) -> void:
	_t += dt
	if gm != null and _t > 1.5 and (Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("ui_accept")):
		_chiudi()


## chiamata dalle tracce della regia
func suono(nome: String) -> void:
	if gm != null:
		gm.snd(nome)


func _chiudi() -> void:
	if _chiusa:
		return
	_chiusa = true
	finito.emit()
