@tool
class_name VoceCutscene
extends Node3D
## LA REGIA DELLE CELLE (scenes/voce/cutscene.tscn): si ritocca dalla timeline del nodo "Regia".
##   risveglio   buio, l'ombra oltre le sbarre, il nome; poi la camera sale
##   passaggio   dopo il ritorno: a terra nel corridoio accanto, e oltre le sbarre c'e' lui stesso sdraiato
##   saluto      battuto il Carceriere, qualcuno lo chiama dal buio e se ne va
## Camera e Ombra si spostano nella vista 3D (stesse coordinate di scenes/aree/voce.tscn); il resto sono le proprieta'
## qui sotto, animabili. Il gioco (voce.gd) legge tutto da qui a ogni fotogramma. Il nodo "Mondo" serve solo da sfondo.

## 1 = si guarda dalla camera di questa scena, 0 = dall'alto come quando si gioca
@export_range(0, 1) var camera_peso := 0.0
## quanto e' nero lo schermo
@export_range(0, 1) var nero := 0.0
## 1 = l'altro Kilgore e' disteso sulla paglia, 0 = in piedi
@export_range(0, 1) var sdraiato := 0.0:
	set(v):
		sdraiato = v
		var k := get_node_or_null("Kilgore") as Node3D
		if k != null and Engine.is_editor_hint():
			var s := smoothstep(0.0, 1.0, v)
			k.rotation = Vector3(-PI * 0.5 * s, -PI * 0.5, 0.0)
## 0 = lo sguardo sta sulla cella, 1 = nel corridoio accanto (solo "passaggio")
@export_range(0, 1) var scivola := 0.0
## il Kilgore che si gioca si vede (solo "passaggio")
@export var eroe_visibile := false
## quanto la vista dall'alto si sposta verso l'ombra (solo "saluto")
@export_range(0, 1) var verso_ombra := 0.0
@export var testo := ""
@export var ombra_mossa := "fermo":
	set(v):
		ombra_mossa = v
		var o := get_node_or_null("Ombra")
		var ap: AnimationPlayer = o.find_child("Mosse", true, false) if o != null else null
		if Engine.is_editor_hint() and ap != null and ap.has_animation(v):
			ap.play(v)
