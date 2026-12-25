class_name PiazzalePedaggio
extends RefCounted
## IL VECCHIO PIAZZALE DEL PEDAGGIO, accanto alla Via della Cenere: l'arena del Casellante, che sta nel mondo anche prima
## dello scontro. Lo comanda scenes/mondo/piazzale_pedaggio.tscn: il Marker3D "Piazzale" e' il centro (celle della mappa),
## la sua scala x e' il raggio; i Marker3D "Sgombro..." tengono liberi gli ingressi. Dentro il cerchio il suolo e' terra battuta e non nascono alberi, massi o canne: spostando
## il marker si sposta tutto lo spiazzo. Muretti, sbarra, casotto e carri sono oggetti di scenes/mondo/piazzati/world.tscn.

const FILE := "res://scenes/mondo/piazzale_pedaggio.tscn"

static var _letto := false
static var centro := Vector2.ZERO
static var raggio := 0.0
static var sgombri: Array = []      # Vector3(x, z, raggio): altri punti tenuti liberi (gli ingressi)


static func leggi() -> void:
	if _letto:
		return
	_letto = true
	if not ResourceLoader.exists(FILE):
		return
	var root: Node = (load(FILE) as PackedScene).instantiate()
	var n := root.get_node_or_null("Piazzale") as Node3D
	if n != null and n.visible:
		centro = Vector2(n.position.x, n.position.z)
		raggio = n.scale.x
	for q in root.get_children():
		if q is Node3D and q.visible and str(q.name).begins_with("Sgombro"):
			sgombri.append(Vector3(q.position.x, q.position.z, q.scale.x))
	root.free()


## distanza con segno dal bordo della terra battuta (negativa = dentro); il bordo e' irregolare. Punto in celle della mappa
static func bordo(p: Vector2) -> float:
	leggi()
	if raggio <= 0.0:
		return 1e9
	var q := p - centro
	var d := q.length()
	if d > raggio + 14.0:
		return d - raggio
	var a := q.angle()
	return d - raggio - sin(a * 5.0 + 0.7) * 0.7 - sin(a * 13.0) * 0.35


## qui non si mettono alberi, massi, canne o altri oggetti del mondo
static func copre(c: Vector2i) -> bool:
	var p := Vector2(c) + Vector2(0.5, 0.5)
	if bordo(p) < 1.0:
		return true
	for s: Vector3 in sgombri:
		if p.distance_to(Vector2(s.x, s.y)) < s.z:
			return true
	return false


## tutto lo spiazzo si cammina (prima di generare il terreno)
static func spiana(m) -> void:
	leggi()
	var r := ceili(raggio) + 2
	for y in range(floori(centro.y) - r, floori(centro.y) + r + 1):
		for x in range(floori(centro.x) - r, floori(centro.x) + r + 1):
			var c := Vector2i(x, y)
			if raggio > 0.0 and copre(c) and m.inb(c):
				var i: int = m.idx(c)
				m.grid[i] = 1
				m.ovr[i] = 1
				m.water[i] = 0


## --piazzale: si gioca partendo dall'ingresso ovest dello spiazzo (la partita salvata non si tocca)
static func gioca(m) -> void:
	m.debug_prova = true
	for i in 30:
		await m.get_tree().process_frame
	await DebugFasi.vai(m, "arena", "pedaggio")
	print("PIAZZALE si gioca: cella ", (m.player.position / Game.TS).snapped(Vector2(0.1, 0.1)), " area ", m.area, " stato ", m.state)


## prova (--piazzaletest): nello spiazzo non deve esserci niente di estraneo, e la Via deve attraversarlo a piedi
static func prova(m) -> void:
	m.player.max_hp = 99999.0
	m.player.position = centro * Game.TS
	for i in 260:
		m.player.hp = m.player.max_hp
		await m.get_tree().process_frame
	var estranei := 0
	var sk: W3DSkin = m.skin
	for e: Dictionary in m.landmarks:
		if bordo(Vector2(e["c"] as Vector2i) + Vector2(e["f"] as Vector2i) * 0.5) < -1.0:
			estranei += 1
			print("PIAZZALE struttura ", e)
	if sk != null:
		for v in sk.get("megas"):
			if bordo((v[1] as Vector2) + sk.world_off) < 4.0:
				print("PIAZZALE grande oggetto ", v)
		for k in sk.chunks:
			for v in sk.chunks[k].get("reg", []):
				var p: Vector2 = (v[1] as Vector2) + sk.world_off
				if bordo(p) < 0.0:
					estranei += 1
					print("PIAZZALE oggetto 3D ", v[0], " cella ", p.snapped(Vector2(0.1, 0.1)))
	# a piedi dall'ingresso ovest a quello est, senza uscire dallo spiazzo
	var da := Vector2i((centro + Vector2(-19, 17)).floor())
	var fino := Vector2i((centro + Vector2(19, 17)).floor())
	var viste := {da: true}
	var coda: Array[Vector2i] = [da]
	while not coda.is_empty():
		var c: Vector2i = coda.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := c + d
			if not viste.has(n) and bordo(Vector2(n)) < 1.0 and m.is_floor(n) and not m.block.has(n):
				viste[n] = true
				coda.append(n)
	var tutte := PI * raggio * raggio
	var ok: bool = estranei == 0 and viste.has(fino) and viste.has(Vector2i(centro)) and viste.size() > tutte * 0.85
	print("PIAZZALE ESITO=", "OK" if ok else "ERRORI", " estranei=", estranei, " celle libere=", viste.size(), " su ", roundi(tutte), " passaggio=", viste.has(fino))
	m.get_tree().quit(0 if ok else 1)
