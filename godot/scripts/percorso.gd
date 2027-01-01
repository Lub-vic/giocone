class_name Percorso
extends RefCounted
## La freccia segue la strada: se la via dritta verso una meta passa da un cancello chiuso, indica il cammino che lo aggira
## invece di portare davanti al cancello. Il campo dei passi (dalla meta a tutto il mondo) si calcola in un altro filo, una
## volta per meta: finche' non e' pronto la freccia punta dritta.

const AVANTI := 28        # quanti passi (di 2 celle) piu' avanti lungo la strada guarda la freccia
const ZONA := 16          # una meta che si muove (un paesano) non rifa' il conto a ogni passo

static var _campi := {}      # zona della meta + cancelli -> {"c": passi coi cancelli chiusi, "o": coi cancelli aperti}
static var _lavoro := {}     # il conto in corso: {"k", "id", "r"}


## il punto verso cui deve guardare la freccia per andare a "meta" (pixel di gioco)
static func verso(m, meta: Vector2, avanti := AVANTI) -> Vector2:
	if m.area != "world" or m.run_mode or Campaign.has_grapple(m):
		return meta
	var chiusi := StoryBeats.cancelli_chiusi(m)
	if chiusi.is_empty() or not StoryBeats.pronto(m):
		return meta
	_raccogli()
	var c := Vector2i((meta / 16.0).floor())
	var k := "%d,%d,%s,%d" % [c.x / ZONA, c.y / ZONA, StoryBeats._reach_key, chiusi.size()]
	if not _campi.has(k):
		if _lavoro.is_empty():
			var r := {}
			var griglia: PackedByteArray = m.grid
			var muri := StoryBeats.muri(chiusi)
			var mw: int = Game.MW
			var mh: int = Game.MH
			_lavoro = {"k": k, "r": r, "id": WorkerThreadPool.add_task(func():
				for g in 49:      # il centro di un luogo puo' essere murato: si parte dalla cella libera li' accanto
					var da := c + Vector2i((Vector2.from_angle(g * 2.4) * sqrt(g) * 1.6).round())
					r["c"] = StoryBeats.passi(griglia, da, muri, mw, mh)
					if (r["c"] as PackedInt32Array).count(0) < (r["c"] as PackedInt32Array).size() - 2000:
						r["o"] = StoryBeats.passi(griglia, da, {}, mw, mh)
						return
				r["o"] = r["c"])}
		return meta
	var campo: Dictionary = _campi[k]
	var w: int = Game.MW / 2
	var passi: PackedInt32Array = campo["c"]
	var qui := _vicina(passi, Vector2i((m.player.position / 32.0).floor()), w)
	if qui.x < 0 or passi[qui.y * w + qui.x] - (campo["o"] as PackedInt32Array)[qui.y * w + qui.x] <= StoryBeats.GIRO:
		return meta
	for i in avanti:      # giu' per il campo: ogni passo e' uno piu' vicino alla meta
		var ora := passi[qui.y * w + qui.x]
		if ora <= 1:
			return meta
		for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var n := qui + d
			if n.x >= 0 and n.y >= 0 and n.x < w and n.y < Game.MH / 2 and passi[n.y * w + n.x] == ora - 1 and StoryBeats.contigue(m.grid, qui, n):
				qui = n
				break
	return Vector2(qui * 2) * 16.0 + Vector2(8, 8)


static func _raccogli() -> void:
	if _lavoro.is_empty() or not WorkerThreadPool.is_task_completed(_lavoro["id"]):
		return
	WorkerThreadPool.wait_for_task_completion(_lavoro["id"])
	if _campi.size() > 12:
		_campi.clear()
	_campi[_lavoro["k"]] = _lavoro["r"]
	_lavoro = {}


## la cella camminabile piu' vicina (l'eroe puo' stare a cavallo di una cella che nel conto e' muro)
static func _vicina(passi: PackedInt32Array, c: Vector2i, w: int) -> Vector2i:
	for r in 4:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var n := c + Vector2i(dx, dy)
				if n.x >= 0 and n.y >= 0 and n.x < w and n.y < Game.MH / 2 and passi[n.y * w + n.x] > 0:
					return n
	return Vector2i(-1, -1)
