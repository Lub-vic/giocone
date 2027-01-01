extends SceneTree
## Costruisce il Signore e la bambina del secondo finale (scenes/personaggi/inquieti/signore.tscn e bambina.tscn).
##   Godot --headless --path godot --script res://scripts/signore_costruisci.gd


func _init() -> void:
	var fab = load("res://scripts/fabbrica_signore.gd").new()
	print("SIGNORE ", fab.salva_inquieta("signore", "signore", {"volto": "b"}))
	# la stessa figura anche per chi spegne le figure inquietanti, e per il ritratto del bestiario
	print("COPIA ", ResourceSaver.save(ResourceLoader.load("res://scenes/personaggi/inquieti/signore.tscn", "", ResourceLoader.CACHE_MODE_IGNORE).duplicate(true), "res://scenes/personaggi/signore.tscn"))
	# la bambina dell'ultima domanda (finale "l'anello continua")
	var fi = load("res://scripts/fabbrica_signore.gd").new()
	fi.prova = {"curva": 0.03, "gobba": 0.0, "braccia": 1.05, "collo": 0.03, "sbieco": 0.02, "w": 0.9, "naso": "niente", "mento": false, "piani": "pesante", "testa_storta": 0.08, "testa_avanti": 0.0, "capo": "mantellina"}
	print("BAMBINA ", fi.salva_inquieta("bambina", "bambina", {"h": 0.6, "w": 1.0, "col": "rosso", "veste": "rosso", "gambe": "tela", "pelle": "carne", "capelli": "stoppia", "passo": 0.4}))
	quit(0)
