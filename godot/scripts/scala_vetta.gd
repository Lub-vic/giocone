extends Node
## LA SCALA DELLA VETTA: allineate le pentole, una lunga scala si srotola lungo il muro, Kilgore la sale e la scena va
## al nero prima delle schermate di Gigowatt. Qui ci sono solo i TEMPI: si cambiano nell'AnimationPlayer "Regia" di
## scenes/torre/scala_vetta.tscn; il campanile (climb_tower.gd) legge i valori e muove scala e Kilgore.

@export_range(0.0, 1.0) var caduta := 0.0      # la scala che scende (1 = arrivata a terra)
@export_range(0.0, 1.0) var passo := 0.0       # Kilgore che la raggiunge
@export_range(0.0, 1.0) var salita := 0.0      # quanto ne ha salito
@export_range(0.0, 1.0) var buio := 0.0        # il nero prima della cutscene
@export var quota_salita := 60.0               # fin dove sale (unita' della torre: Kilgore e' alto 16)
