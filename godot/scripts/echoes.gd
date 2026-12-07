class_name Echoes
extends RefCounted
## ECHI DEL CRONOTONE: ogni tanto, al posto dell'oggetto, l'evocazione riporta indietro un personaggio (tute alla Tron,
## Marvin, un Vogon). Restano per sempre nel mondo aperto, dove sono comparsi: sono paesani (Villager con echo = true) che
## non rientrano a casa la sera e dicono sempre battute nuove. Ne esce uno per tipo; il registro e' in persist["echoes"]
## (si salva con la partita). Le figure sono in scenes/personaggi/eco_*.tscn (ricette in data/personaggi.json).

const CHANCE := 0.06            # probabilita' per evocazione (finche' ne mancano)
const WANDER := 30.0            # quanto si allontanano dal punto in cui sono comparsi

## id -> ruolo del paesano (Villager.ROLES), nome, immagine nella bolla (ch_<tex>), colore dello scoppio, frase d'arrivo
const DEFS := {
	"tron": {"role": "eco_tron", "n": "PROGRAMMA", "tex": "batteria", "col": Color(0.23, 0.85, 1.0),
		"arrive": "UN PROGRAMMA SI MATERIALIZZA DAL NULLA: 'COMBATTO PER GLI UTENTI.'"},
	"tron_r": {"role": "eco_tron_r", "n": "PROGRAMMA ROSSO", "tex": "batteria", "col": Color(1.0, 0.48, 0.1),
		"arrive": "UN PROGRAMMA ARANCIO ESCE DAL CIRCUITO: NON SI FIDA DI NESSUNO."},
	"tron_g": {"role": "eco_tron_g", "n": "PROGRAMMA GIALLO", "tex": "batteria", "col": Color(1.0, 0.88, 0.29),
		"arrive": "UN PROGRAMMA GIALLO APPARE, GUARDA IL CIELO E CHIEDE: 'DOV'E' IL MIO DISCO?'"},
	"marvin": {"role": "eco_marvin", "n": "MARVIN", "tex": "aspirapolvere", "col": Color(0.8, 0.85, 0.9),
		"arrive": "MARVIN: 'NON DITE NIENTE. SO GIA' CHE E' DEPRIMENTE.'"},
	"vogon": {"role": "eco_vogon", "n": "GUARDIA VOGON", "tex": "secchio", "col": Color(0.55, 0.75, 0.3),
		"arrive": "UN VOGON SI SCHIARISCE LA GOLA. STA PER LEGGERE UNA POESIA. RESISTERE E' INUTILE."},
}


static func registry(m) -> Array:
	if not m.persist.has("echoes"):
		m.persist["echoes"] = []
	return m.persist["echoes"]


static func has(m, id: String) -> bool:
	for e in registry(m):
		if str((e as Dictionary).get("id", "")) == id:
			return true
	return false


## chiamata a ogni evocazione: a volte l'oggetto estratto diventa un eco (solo nel mondo aperto, uno per tipo)
static func maybe(m, r: Dictionary) -> Dictionary:
	if m.area != "world" or Chrono.singularity or randf() >= CHANCE:
		return r
	var free: Array = []
	for id in DEFS:
		if not has(m, str(id)):
			free.append(str(id))
	if free.is_empty():
		return r
	var id: String = free.pick_random()
	return {"cls": "echo", "id": id, "tex": str(DEFS[id]["tex"])}


## l'eco compare (o, se il punto non e' libero, nel posto libero piu' vicino) e resta registrato
static func arrive(m, id: String, near: Vector2) -> void:
	if not DEFS.has(id) or has(m, id) or m.area != "world":
		return
	var pos := near
	if not m.free_at(pos, 8.0):
		pos = ChronoBubble.pick_pos(m)
	var d: Dictionary = DEFS[id]
	registry(m).append({"id": id, "x": snappedf(pos.x, 0.1), "y": snappedf(pos.y, 0.1)})
	var v := _make(m, id, pos)
	var col: Color = d["col"]
	m.burst(pos, col, 44, 80.0, 0.7)
	m.player.shock(pos, 40, col)
	m.shake(3.0)
	m.snd2("evento_eco", "level")
	m.popup(pos + Vector2(0, -26), str(d["n"]), col)
	m.say(str(d["arrive"]))
	v.spr.flip_h = m.player.position.x < pos.x
	m.save_game()


## alla costruzione del mondo (anche da un salvataggio): gli echi tornano dove erano
static func restore(m) -> void:
	for e in registry(m):
		var id := str((e as Dictionary).get("id", ""))
		if not DEFS.has(id):
			continue
		var pos := Vector2(float(e.get("x", 0.0)), float(e.get("y", 0.0)))
		if not m.free_at(pos, 6.0):
			continue
		_make(m, id, pos)


static func _make(m, id: String, pos: Vector2) -> Villager:
	var d: Dictionary = DEFS[id]
	var pts: Array = [pos]
	for i in 6:
		var p: Vector2 = pos + Vector2.from_angle(randf() * TAU) * randf_range(8.0, WANDER)
		if m.free_at(p, 6.0):
			pts.append(p)
	var v := Villager.new()
	v.setup(m, str(d["role"]), pos, pos, pts, 0)
	v.nm = str(d["n"])
	v.echo = true
	m.ents.add_child(v)
	m.villagers.append(v)
	return v
