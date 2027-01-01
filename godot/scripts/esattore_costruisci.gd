extends SceneTree
## Costruisce le cinque taglie dell'esattore (scenes/personaggi/inquieti/esattore_1 .. 5, e la copia per le figure non inquiete).
##   Godot --headless --path godot --script res://scripts/esattore_costruisci.gd

const TAGLIE := [
	{"curva": 0.34, "gobba": 0.12, "braccia": 1.35, "w": 0.95, "capoccia": 1.34, "tronco_orlo": 1.0, "tronco_pancia": 1.0, "tronco_spalle": 0.95},
	{"curva": 0.36, "gobba": 0.14, "braccia": 1.5, "w": 1.05, "capoccia": 1.1, "tronco_orlo": 1.0, "tronco_pancia": 1.15, "tronco_spalle": 1.15},
	{"curva": 0.38, "gobba": 0.17, "braccia": 1.65, "w": 1.15, "capoccia": 0.98, "tronco_orlo": 1.0, "tronco_pancia": 1.3, "tronco_spalle": 1.25},
	{"curva": 0.42, "gobba": 0.2, "braccia": 1.75, "w": 1.2, "capoccia": 0.9, "tronco_orlo": 1.0, "tronco_pancia": 1.4, "tronco_spalle": 1.3},
	{"curva": 0.46, "gobba": 0.24, "braccia": 1.85, "w": 1.25, "capoccia": 0.84, "tronco_orlo": 1.0, "tronco_pancia": 1.45, "tronco_spalle": 1.32},
]


func _init() -> void:
	for i in 5:
		var fab = load("res://scripts/fabbrica_esattore.gd").new()
		fab.prova = (TAGLIE[i] as Dictionary).duplicate()
		fab.prova.merge({"collo": 0.09, "sbieco": 0.03, "naso": "adunco", "mento": false, "piani": "scarna", "testa_storta": 0.12, "testa_avanti": 0.0, "alto": 1.0, "capo": "niente", "gamba": "storte"})
		var nm := "esattore_%d" % (i + 1)
		print("ESATTORE ", nm, " ", fab.salva_inquieta(nm, "esattore", {"h": 1.0, "w": 1.0, "col": "panno", "gambe": "panno2", "piedi": "panno2", "pelle": "cera", "passo": 0.5 + 0.14 * i, "arma": "martello", "sx": "libro", "capoccia": TAGLIE[i]["capoccia"], "taglia": i + 1}))
		ResourceSaver.save(ResourceLoader.load("res://scenes/personaggi/inquieti/%s.tscn" % nm, "", ResourceLoader.CACHE_MODE_IGNORE).duplicate(true), "res://scenes/personaggi/%s.tscn" % nm)
	quit(0)
