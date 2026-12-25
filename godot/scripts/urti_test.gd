class_name UrtiTest
extends RefCounted
## Prova degli urti fra paesani (-- --paesetest --urti, anche con --headless --fixed-fps 30). Misura a ogni fotogramma se due
## corpi si compenetrano: incontri di fronte, tutti verso lo stesso punto, vita di giorno, rientro la sera, uscita al
## mattino. Con --solo=fronte|punto|giorno|sera|mattina una parte sola
## (conviene lanciarle insieme). Con --prima gli urti sono spenti, per vedere com'era. Non salva la partita.

static var corpi := 0              # coppie-fotogramma con i corpi uno nell'altro
static var larghi := 0             # ... con le figure intere (attrezzi compresi) una nell'altra
static var coppie := 0
static var peggio := 0.0           # px di corpo nel corpo
static var nota := {}
static var solo := ""


static func run(m) -> void:
	PaesaniUrti.spento = OS.get_cmdline_user_args().has("--prima")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--solo="):
			solo = a.substr(7)
	var gente: Array = m.villagers.filter(func(v): return v.region == 0 and not v.echo)
	var errori: Array = []
	var z: Dictionary = PaeseVivo.zone[0]
	var cen: Vector2 = m.cell_pos(z["c"])
	m.player.position = cen + Vector2(0, 64)
	m.day_t = 0.45
	var posti: Array = (z["luoghi"] as Array).filter(func(p): return not PaesaniUrti.fissi.any(func(f): return (f[0] as Vector2).distance_to(p) < 62.0))
	for i in gente.size():
		PaeseVivo._in_giro(gente[i], posti[(i * 3) % posti.size()])
	await _passo(m)
	_azzera()
	if solo in ["", "fronte"]:
		await _fronte(m, gente, posti, errori)
	if solo in ["", "punto"]:
		await _punto(m, gente, posti, errori)
	if solo in ["", "giorno"]:
		await _giorno(m, gente, errori)
	if solo in ["", "sera"]:
		await _sera(m, gente, errori)
	if solo in ["", "mattina"]:
		await _mattina(m, gente, errori)
	print("URTI TUTTO OK" if errori.is_empty() else "URTI ERRORI %d: %s" % [errori.size(), "\n   ".join(errori)])
	m.get_tree().quit()


## a due a due, ognuno va dove sta l'altro
static func _fronte(m, gente: Array, posti: Array, errori: Array) -> void:
	var arrivati := 0
	var altrove := 0
	var prove := 0
	for g in 8:
		var a: Villager = gente[g]
		var b: Villager = gente[17 - g]
		var da: Vector2 = posti[(g * 7) % posti.size()]
		var dv := Vector2.INF
		for p: Vector2 in posti:
			if p.distance_to(da) > 90.0 and p.distance_to(da) < 180.0 and not PaeseVivo.strada(m, 0, da, p).is_empty():
				dv = p
				break
		if dv == Vector2.INF:
			continue
		for v in gente:      # gli altri a casa, per non disturbare
			PaeseVivo._a_casa(v, 9999.0)
		for c in [[a, da, dv], [b, dv, da]]:
			var v: Villager = c[0]
			PaeseVivo._in_giro(v, c[1])
			v.goal = c[2]
		m.player.position = (da + dv) * 0.5 + Vector2(0, 60)
		prove += 1
		var fatti := {}
		for i in 900:
			await _passo(m)
			misura(m)
			for c in [[a, dv], [b, da]]:
				if (c[0] as Villager).position.distance_to(c[1]) < 5.0:
					fatti[c[0]] = "arrivato"
				elif (c[0] as Villager).goal != c[1] and not fatti.has(c[0]):
					fatti[c[0]] = "altrove"      # di li' non si passava: ha cambiato meta
			if fatti.size() == 2:
				break
		if fatti.size() < 2:
			for c in [[a, dv, da], [b, da, dv]]:
				var v: Villager = c[0]
				print("URTI resta in giro: ", v.role, " ", v.state, " a ", int(v.position.distance_to(c[1])), " px dalla meta (percorso di ", int(da.distance_to(dv)), "), urto ", snappedf(v.urto_t, 0.1), " fermo ", snappedf(v.fermo_t, 0.1), " via ", v.via.size(), " libero ", m.free_at(v.position, v.radius), " l'altro a ", int(a.position.distance_to(b.position)))
		arrivati += fatti.size()
		altrove += fatti.values().count("altrove")
	_stampa("di fronte: %d su %d non restano bloccati (%d hanno cambiato meta)" % [arrivati, prove * 2, altrove], errori)
	if arrivati < prove * 2:
		errori.append("di fronte: se la cavano solo %d su %d" % [arrivati, prove * 2])


## tutti verso lo stesso punto
static func _punto(m, gente: Array, posti: Array, errori: Array) -> void:
	for i in gente.size():
		PaeseVivo._in_giro(gente[i], posti[(i * 3) % posti.size()])
	await _passo(m)
	var meta: Vector2 = posti[0]
	for v in gente:
		v.goal = meta
	for i in 900:
		await _passo(m)
		misura(m)
		for v in gente:
			if v.state == "work" and v.goal == Vector2.ZERO and v.position.distance_to(meta) > 60.0 and i < 600:
				v.goal = meta
	_stampa("tutti in un punto", errori)


## la giornata, con soste brevi perche' si incrocino spesso
static func _giorno(m, gente: Array, errori: Array) -> void:
	for i in 1800:
		await _passo(m)
		misura(m)
		for v in gente:
			if v.state == "work" and v.goal == Vector2.ZERO:
				v.st_t = minf(v.st_t, 2.0)
	_stampa("giorno, un minuto", errori)


## la sera, dalle porte
static func _sera(m, gente: Array, errori: Array) -> void:
	m.day_t = 0.9
	var n := 0
	while n < 2700 and gente.any(func(v): return is_instance_valid(v) and v.state != "inside"):
		n += 1
		m.day_t = 0.9
		await _passo(m)
		misura(m)
	var fuori: Array = gente.filter(func(v): return v.state != "inside")
	_stampa("sera: tutti in casa in %d secondi, fuori %d" % [n / 30, fuori.size()], errori)
	if not fuori.is_empty():
		errori.append("la sera restano fuori: %s" % str(fuori.map(func(v): return "%s %s a %d px dalla porta, urto %.1f, fermo %.1f, bloccato %.1f, via %d, libero %s, vicini %s" % [v.role, v.state, int(v.position.distance_to(v.home_door)),
			v.urto_t, v.fermo_t, v.stuck_t, v.via.size(), m.free_at(v.position, v.radius), PaesaniUrti._attorno(v, v.position)])))


## il mattino, tutti insieme
static func _mattina(m, gente: Array, errori: Array) -> void:
	for v in gente:
		PaeseVivo._a_casa(v, 0.0)
		v.st_t = 0.0
	var n := 0
	while n < 3600 and gente.any(func(v): return v.state != "work"):
		n += 1
		m.day_t = 0.45
		await _passo(m)
		misura(m)
	var dentro: Array = gente.filter(func(v): return v.state != "work")
	_stampa("mattino: tutti fuori in %d secondi, dentro %d" % [n / 30, dentro.size()], errori)
	if not dentro.is_empty():
		errori.append("al mattino restano in casa in %d" % dentro.size())


static func _passo(m) -> void:
	await PaeseTest._fermo(m)


static func _azzera() -> void:
	corpi = 0
	larghi = 0
	coppie = 0
	peggio = 0.0
	nota.clear()


static func misura(m) -> void:
	var vis: Array = m.villagers.filter(func(v): return is_instance_valid(v) and v.visible and not v.dead)
	for i in vis.size():
		var a: Villager = vis[i]
		for j in range(i + 1, vis.size()):
			var b: Villager = vis[j]
			var d := a.position.distance_to(b.position)
			coppie += 1
			var c := PaesaniUrti.raggio(a.role, true) + PaesaniUrti.raggio(b.role, true)
			if d < c - 0.1:
				corpi += 1
				peggio = maxf(peggio, c - d)
				var k := "%s/%s" % [a.state, b.state]
				nota[k] = int(nota.get(k, 0)) + 1
			if d < PaesaniUrti.raggio(a.role) + PaesaniUrti.raggio(b.role) - 0.1:
				larghi += 1
				var kl := "attrezzi %s/%s" % [a.state, b.state]
				nota[kl] = int(nota.get(kl, 0)) + 1
		for f: Array in PaesaniUrti.fissi:
			var cf := PaesaniUrti.raggio(a.role, true) + PaesaniUrti.raggio(str(f[1]), true)
			if a.position.distance_to(f[0]) < cf - 0.1:
				corpi += 1
				nota["fisso"] = int(nota.get("fisso", 0)) + 1


static func _stampa(cosa: String, errori: Array) -> void:
	print("URTI ", cosa, " | corpi compenetrati: ", corpi, " (peggio ", snappedf(peggio, 0.1), " px) ", nota, " | attrezzi: ", larghi, " | coppie viste: ", coppie)
	if corpi > 0:
		errori.append("%s: corpi compenetrati in %d coppie-fotogramma" % [cosa, corpi])
	_azzera()
