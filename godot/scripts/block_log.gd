extends RefCounted
## REGISTRO DEI BLOCCHI: se si spinge in una direzione e l'eroe resta fermo, scrive in user://blocchi.log dove si
## trova e che cosa lo ferma, con uno scatto dello schermo. Serve a trovare le barriere invisibili viste in partita.
## Non mostra niente a video e non cambia il gioco.

const PATH := "user://blocchi.log"
const AFTER := 0.8          # secondi di spinta senza muoversi
const MAX_NOTES := 8        # per avvio
const APART := 48.0         # pixel di gioco fra due segnalazioni

static var stuck_t := 0.0
static var spots: Array = []


static func watch(p, before: Vector2, want: Vector2, dt: float, force := false) -> void:
	var m = p.main
	if (m.testing and not force) or m.area != "world" or m.side_scroll_active or not (m.skin is W3DSkin):
		return
	if want.length() < 20.0 * dt or p.position.distance_to(before) > want.length() * 0.2:
		stuck_t = 0.0
		return
	stuck_t += dt
	if stuck_t < AFTER or spots.size() >= MAX_NOTES:
		return
	stuck_t = 0.0
	for s: Vector2 in spots:
		if s.distance_to(p.position) < APART:
			return
	spots.append(p.position)
	_note(m, p, want.normalized())


static func _note(m, p, dir: Vector2) -> void:
	var f := FileAccess.open(PATH, FileAccess.READ_WRITE if FileAccess.file_exists(PATH) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	var shot := "blocco_%d.png" % spots.size()
	f.store_line("%s  cella %s  spinta %s  appuntamento=%s  scatto=%s" % [Time.get_datetime_string_from_system(false, true),
		str((p.position / 16.0).snapped(Vector2(0.1, 0.1))), str(dir.snapped(Vector2(0.1, 0.1))), str(m.journey_step()), shot])
	for reach: float in [2.0, 5.0, 9.0]:
		for side: float in [-5.0, 0.0, 5.0]:
			var at: Vector2 = p.position + dir * reach + dir.orthogonal() * side
			if not (m.skin as W3DSkin).world_free(at, p.radius):
				f.store_line("    avanti %d lato %d: %s" % [int(reach), int(side), cause(m, at, p.radius)])
	f.close()
	var img: Image = m.get_viewport().get_texture().get_image()
	if img != null:
		img.save_png("user://" + shot)


## quale controllo di world_free rifiuta il punto
static func cause(m, at: Vector2, r: float) -> String:
	var sk: W3DSkin = m.skin
	var c := Vector2i((at / 16.0).floor())
	if not m.inb(c):
		return "fuori mappa"
	var info := " (cella %s grid=%d outside=%d acqua=%d ponte=%d logica=%s generata=%s)" % [str(c), m.grid[m.idx(c)], m.outside[m.idx(c)],
		m.water[m.idx(c)], m.bridge[m.idx(c)], str(m.block.has(c)), str(m.gen_chunks.has(Vector2i(c.x / m.CH, c.y / m.CH)))]
	if m.outside[m.idx(c)] == 1 and m.grid[m.idx(c)] == 0:
		return "zona esterna" + info
	if sk._gcol_hit(at / 16.0, r / 16.0 * 0.8):
		return "oggetto dal futuro o anni '80" + info
	if sk._sealed_gate_hit(at, r):
		return "cancello chiuso" + info
	if m.water[m.idx(c)] == 1 and m.bridge[m.idx(c)] == 0:
		return "acqua" + info
	var local: Vector2 = at / 16.0 - sk.world_off
	var pc := Vector2i((local / float(sk.CHS)).floor())
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var k := pc + Vector2i(dx, dz)
			if sk.chunks.has(k):
				for cl in sk.chunks[k]["cols"]:
					if sk._col_hit(cl, local, r / 16.0 * 0.8):
						return "collisione del blocco %s %s" % [str(k), str(cl)] + info
	for key in sk.mega_cols:
		for cl in sk.mega_cols[key]["cols"]:
			if sk._col_hit(cl, local, r / 16.0 * 0.8):
				return "grande struttura %s %s" % [str(key), str(cl)] + info
	return "non identificata" + info
