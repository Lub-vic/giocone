extends RefCounted
## Il Debito, boss colossale delle Forge profonde (STORIA.md): un endoscheletro d'acciaio, il Campanaro del Campanile fatto a
## scheletro (forge_debito_gobbo.gd) con il cranio del T-800 e addosso tutto il futuro che Kilgore ha evocato, legato da cavi che
## escono dalla lava. Tre tempi, tutti nel gioco vero:
##  1. dall'alto: lancia grappoli di rottami dove Kilgore sta andando (gli aloni rossi avvisano) e batte i pugni sul bordo
##     facendo correre la lava a strisce sul pavimento. Va raffreddato aprendo le tre valvole: si tiene premuto, un colpo
##     subito fa ricominciare, e dopo ognuna le altre scottano per un po';
##  2. in prima persona: sputa rottami (si fermano col rampino, o si schivano rotolando), poi la bocca si spalanca per
##     qualche secondo e in fondo brucia il cuore: rampino. Sei colpi, sempre piu' svelto;
##     al terzo si riscalda e si torna alle valvole (due) prima degli ultimi tre (_riscalda).
##  3. il finale, di nuovo dall'alto: la lava sale sul pavimento (_lava_sale) e a ogni colpo ne mangia ancora. Picchia coi
##     pugni a passate e solo dopo l'ultima, con le mani piantate, il cuore resta scoperto un paio di secondi: rampino da
##     vicino, sette volte (_finale). Chi cade qui ricomincia da qui.
## I colpi tolgono vita davvero (QUOTA_*, parti della vita di Kilgore); chi cade ricomincia lo scontro (o il finale), non le Forge
## (ricomincia(), da main.game_over). Difficolta' misurata con --bilancia=debito (bilancia_test.gd).
## Lo comanda ForgeColpo (fase "debito"); qui sta solo il combattimento. Il movimento e' a pose chiave lente, tutto qui.

const Gobbo := preload("res://scripts/forge_debito_misto.gd")
const FONDO := -16.0           # quota (celle) del Debito nella colata, prima di salire
const ALTO := -1.2             # in piedi nella colata, con le mani sul bordo
const SALITA := 6.0            # secondi per tirarsi su dalla colata
const RAGGIO_VALVOLA := 1.6    # celle
const AREA_X := Vector2(29.5, 48.5)
const AREA_Y := Vector2(51.5, 60.5)
const VOLO := 0.8              # secondi di volo di un rottame
const T_LANCIO := 3.2          # durata del gesto di lancio
const RILASCIO := 1.75         # istante del gesto in cui la mano molla il rottame
const COLPI := 6
const RISCALDA := 3            # dopo questi colpi si riscalda: due valvole si richiudono, poi il cuore si riscopre
const TIENI := 2.6             # secondi col tasto premuto per aprire una valvola
const SCOTTA := 10.0            # secondi in cui, aperta una valvola, le altre non si toccano
const QUOTA_ROTTAME := 0.19    # parte della vita di Kilgore tolta da ogni colpo
const QUOTA_LAVA := 0.175
const QUOTA_SPUTO := 0.165
const COLPI_FINALE := 7
const SCOPERTO := 2.3          # secondi in cui il cuore resta scoperto dopo i pugni, al primo colpo; poi sempre meno
const QUOTA_BAGNO := 0.11      # quanto toglie stare nella lava che sale, ogni BAGNO secondi
const BAGNO := 0.7
const STANZA := Rect2(29.0, 51.0, 20.0, 10.0)      # il pavimento, in celle
const ASCIUTTO := [Vector2(8.6, 60.2), Vector2(7.6, 59.4), Vector2(6.7, 58.6), Vector2(5.8, 57.8), Vector2(5.0, 57.2)]      # mezza larghezza e bordo sud all'asciutto, dopo ogni colpo
const PUGNO := 1.35            # secondi fra quando alza i pugni e la lava che corre
const LARGA := 1.15            # celle: mezza larghezza di una striscia
const SPUTO_FERMA := 0.95      # celle: quanto vicino allo sguardo deve passare un rottame per fermarlo
const V := 0.056               # celle per unita' del modello
const PROF := 0.4              # schiacciato in profondita': la fossa e' di 4 celle, il resto del corpo non puo' stare nel muro
const DZ := 0.9                # quanto sta piu' a sud del segnaposto
const LAVA_Y := -0.25
const ATTESA := 2.2           # secondi in cui il muro dietro la colata crolla, prima che il Debito salga
const RAGGIO_CUORE := 0.75      # celle: quanto vicino al raggio dello sguardo deve passare il cuore
const TIRATE := 3.0            # quanti strattoni per uscire dalla colata
const RIPOSO := [Vector3(-62, 18.5, -10), Vector3(62, 46.5, -10)]      # i polsi in appoggio sul bordo, unita' del modello

var f                          # ForgeColpo
var main
var gb                         # forge_debito_gobbo.gd
var nodo: Node3D
var cuore: Node3D
var stato := "sale"            # sale, lotta, cuore, finale, muore, fine
var t := 0.0
var quota := FONDO
var bersaglio := ALTO
var aperte: Array = [false, false, false]
var valvole: Array = []        # [punto, nodo del vapore]
var lanci: Array = []          # {nodo, alone, da, a, t, mano, rilasciato}
var prossimo := 2.5
var colpi := 0
var gancio_cd := 0.0
var corda: MeshInstance3D
var corda_t := 0.0
var az_lato := -1              # il braccio che sta lanciando (0 sinistro, 1 destro), -1 nessuno
var az_t := 0.0
var colpito_t := 0.0           # secondi che restano al contraccolpo
var muro: Node3D               # il muro dietro la colata: lo abbatte salendo
var breccia: Array = []        # le macerie, la parete di brace e le cascate di lava dietro il muro crollato
var tieni := 0.0               # quanto e' stato tenuto il tasto sulla valvola
var scotta := 0.0              # secondi che mancano perche' le altre valvole si possano toccare
var pugno_t := -1.0            # il gesto dei due pugni (-1: niente)
var pugni := 0                 # quante passate di lava restano da fare
var _pari := 0
var _ultimo := ""
var _hp := 0.0
var colpi_fin := 0             # colpi al cuore nel finale
var scoperto := 0.0            # secondi che restano al cuore scoperto
var asciutto := Vector2(10.2, 61.2)      # com'e' adesso il pavimento all'asciutto (insegue ASCIUTTO)
var marea: MeshInstance3D      # la lava salita sul pavimento
var luce_cuore: OmniLight3D
var _bagno_t := 0.0
var _marea_era := Vector2.ZERO
var bocca := "chiusa"          # secondo tempo: chiusa (sputa) o aperta (il cuore)
var bocca_t := 0.0
var sputi: Array = []          # {nodo, t, dur, da}
var _da_sputare := 0
var _sputo_t := 0.0
var _fine_t := 0.0
var _muore_t := 0.0
var _morte_slam := false
var _morte_fine_slam := false
var _fx_getto1 := false
var _fx_getto2 := false
var _fx_getto3 := false


func _init(forge) -> void:
	f = forge
	main = forge.main


func start(dal_finale := false) -> void:
	var sk = main.skin
	var d := ForgeColpo.punto("Debito")
	var s := ForgeColpo.punto("InizioDebito")
	if not sk is W3DSkin or d.is_empty() or s.is_empty():
		return
	main.fade.color.a = 1.0
	main.create_tween().tween_property(main.fade, "color:a", 0.0, 0.8)
	f.fase = "debito"
	f.piano = 3
	f.scia.clear()
	main.player.position = s["pos"]
	main.player.cam.reset_smoothing()
	f.sicuro = s["pos"]
	gb = Gobbo.new()
	nodo = gb.build(f.vista, V)
	nodo.position = Vector3(d["pos"].x / 16.0, FONDO, d["pos"].y / 16.0 + DZ)
	nodo.scale = Vector3(1.0, 1.0, PROF)
	cuore = gb.cuore
	for mi: Node in nodo.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).layers = 2      # fuori dal livello 1: la luce dall'alto della Forge non lo tocca, lo illuminano la lava da sotto e le luci locali
	for mt: ShaderMaterial in gb.solid_mats:      # la gobba e le braccia piu' scure, cosi' il muso si stacca
		mt.set_shader_parameter("tinta", Vector3(0.62, 0.6, 0.6))
	_caverna()
	# la lava illumina di giallo tutto cio' che guarda in basso: pance, mandibole e sporgenze del Debito (luce che va verso l'alto, niente ombre)
	var calore := DirectionalLight3D.new()
	calore.light_color = Color(1.0, 0.72, 0.18)
	calore.light_energy = 2.2
	calore.rotation_degrees = Vector3(68, 15, 0)
	calore.shadow_enabled = false
	f.vista.add_child(calore)
	breccia.append(calore)
	muro = (sk as W3DSkin).static_root.get_node_or_null("MuroDebito") as Node3D
	_cavi()
	var cm := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 0.05, 1.0)
	cm.mesh = bm
	cm.material_override = (sk as W3DSkin).mat
	cm.visible = false
	f.vista.add_child(cm)
	corda = cm
	for p: Dictionary in ForgeColpo.carica()["punti"]:
		if p["k"] != "valvola" or int(p["cella"].y) < 44:      # solo quelle dell'arena
			continue
		var vn := Node3D.new()
		vn.position = Vector3(p["pos"].x / 16.0, 0.95, p["pos"].y / 16.0)
		f.vista.add_child(vn)
		var gas: CPUParticles3D = f._vapore(vn, false)
		gas.direction = Vector3(0, 1.0, 0.15)
		gas.amount = 22
		gas.initial_velocity_min = 0.8
		gas.initial_velocity_max = 1.5
		valvole.append([p, gas])
	main.snd("slam")
	main.shake(9.0)
	if dal_finale:      # e' gia' fuori dalla colata, il muro e' gia' crollato
		if muro != null:
			muro.visible = false
		_breccia()
		quota = ALTO
		_finale()
		return
	Coinop.dice(main, "WARNING!!", {"dur": 3.2, "dopo": 0.7, "y": 0.4, "banda": true, "pal": Coinop.ROSSO, "sub": "A HUGE DEBT IS APPROACHING FAST", "snd": "alarm"})


## i cavi che escono dalla lava e lo tengono: ai polsi, alla testa, alla gobba e alle spalle
func _cavi() -> void:
	var specs: Array = []
	for a: Array in [[31.5, 47.6], [33.5, 48.9], [35.5, 47.4]]:
		specs.append([Vector3(a[0], LAVA_Y, a[1]), gb.arms[0]["hand"], Vector3.ZERO, 0.5])
	for a: Array in [[47.5, 47.6], [45.5, 48.9], [43.5, 47.4]]:
		specs.append([Vector3(a[0], LAVA_Y, a[1]), gb.arms[1]["hand"], Vector3.ZERO, 0.5])
	for a: Array in [[31.0, 46.8], [39.5, 46.4], [48.0, 46.8]]:
		specs.append([Vector3(a[0], LAVA_Y, a[1]), gb.head, Vector3(0, 1.4, -0.8), 0.7])
	for k in 2:
		var sx := -1.0 if k == 0 else 1.0
		specs.append([Vector3(39.5 + sx * 9.5, LAVA_Y, 47.9), gb.body, Vector3(-12, 104, -100) * V, 0.9])
		specs.append([Vector3(39.5 + sx * 6.0, LAVA_Y, 46.6), gb.body, Vector3(sx * 58, 78, -108) * V, 0.8])
	gb.crea_cavi(specs, nodo)


func pulisci() -> void:
	if main.skin is W3DSkin:
		(main.skin as W3DSkin).colosso_fuoco = Vector2.INF
	for n3 in breccia:
		if is_instance_valid(n3):
			(n3 as Node).queue_free()
	breccia.clear()
	_fx_libera()
	if muro != null and is_instance_valid(muro):
		muro.visible = true
		muro.position = Vector3.ZERO
	for l: Dictionary in lanci:
		_libera(l)
	lanci.clear()
	_via_sputi()
	_via_lava()
	for n in [nodo, corda, marea, luce_cuore]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	for vv: Array in valvole:
		if is_instance_valid(vv[1]):
			(vv[1] as Node).get_parent().queue_free()
	valvole.clear()


func n_aperte() -> int:
	var n := 0
	for a in aperte:
		if a:
			n += 1
	return n


func testo() -> String:
	if stato == "cuore":
		if bocca == "aperta":
			return "LANCIA IL RAMPINO AL CUORE"
		return "FERMA I ROTTAMI COL RAMPINO" if not sputi.is_empty() else ""
	if stato == "finale":
		return "LANCIA IL RAMPINO AL CUORE" if cuore_a_tiro() else ""
	if stato == "lotta" and _valvola_vicina() >= 0:
		if scotta > 0.0:
			return "LA VALVOLA SCOTTA: ASPETTA"
		return "TIENI PREMUTO: APRI LA VALVOLA" if tieni <= 0.0 else Loc.t("APRI LA VALVOLA") + "  " + "|".repeat(1 + int(tieni / TIENI * 12.0))
	return ""


func _valvola_vicina() -> int:
	var pl: Vector2 = main.player.position
	for i in valvole.size():
		if not aperte[i] and pl.distance_to(valvole[i][0]["pos"]) < RAGGIO_VALVOLA * 16.0:
			return i
	return -1


func step(dt: float) -> void:
	if nodo == null or not is_instance_valid(nodo):
		return
	t += dt
	var vel := (ALTO - FONDO) / SALITA if stato == "sale" else (2.2 if stato == "muore" else 1.8)
	if stato == "sale" and t < ATTESA:
		_crollo()
		vel = 0.0
	elif stato == "sale":      # si issa a strattoni: tira con le braccia, si ferma a riprendere, tira ancora (la durata resta la stessa)
		vel *= 1.0 - cos(TAU * TIRATE * clampf((t - ATTESA) / SALITA, 0.0, 1.0))
	quota = move_toward(quota, bersaglio, dt * vel)
	nodo.position.y = quota
	colpito_t = maxf(0.0, colpito_t - dt)
	match stato:
		"sale":
			if int(t * 5.0) % 3 == 0:
				main.shake(2.0)
			if quota >= ALTO - 0.01:
				stato = "lotta"
				prossimo = 2.5
		"lotta":
			_lotta(dt)
		"cuore":
			_cuore(dt)
		"finale":
			_finale_step(dt)
		"muore":
			_muore(dt)
		"fine":
			_fine_t += dt
			if _fine_t > 2.6 and main.state == "play":
				main.change_area("world")
				stato = "uscito"
	(main.skin as W3DSkin).colosso_fuoco = Vector2(nodo.position.x, nodo.position.z - 4.0) * 16.0 if stato in ["sale", "lotta", "finale"] else Vector2.INF
	_marea(dt)
	_anima(dt)
	_fx_step(dt)
	_lanci(dt)
	if corda != null:
		corda_t = maxf(0.0, corda_t - dt)
		corda.visible = corda_t > 0.0 and stato in ["cuore", "finale"]
	for i in valvole.size():
		(valvole[i][1] as CPUParticles3D).emitting = aperte[i]


# ------------------------------------------------------------------ il movimento: pose chiave, tutto lento e pesante
## interpola fra pose chiave [tempo, Vector3] con curva morbida
static func _kf(keys: Array, tt: float) -> Vector3:
	if tt <= float(keys[0][0]):
		return keys[0][1]
	for i in range(1, keys.size()):
		if tt <= float(keys[i][0]):
			var a: Array = keys[i - 1]
			var b: Array = keys[i]
			# curva di Catmull-Rom: la velocita' non si azzera a ogni posa chiave, il gesto scorre e supera un poco la posa (seguito del movimento)
			var p0: Vector3 = keys[maxi(i - 2, 0)][1]
			var p3: Vector3 = keys[mini(i + 1, keys.size() - 1)][1]
			var ta := float(a[0])
			var tb := float(b[0])
			var kk := clampf((tt - ta) / maxf(tb - ta, 0.001), 0.0, 1.0)
			var d0 := maxf(ta - float(keys[maxi(i - 2, 0)][0]), 0.001) if i >= 2 else maxf(tb - ta, 0.001)
			var d1 := maxf(float(keys[mini(i + 1, keys.size() - 1)][0]) - tb, 0.001) if i + 1 < keys.size() else maxf(tb - ta, 0.001)
			return (a[1] as Vector3).cubic_interpolate_in_time(b[1], p0, p3, kk, maxf(tb - ta, 0.001), -d0, maxf(tb - ta, 0.001) + d1)
	return keys[keys.size() - 1][1]


var _filtro := false
var _f_lean := Vector3.ZERO
var _f_head := Vector3.ZERO
var _f_nod := Vector3.ZERO
var _f_open := 0.0
var _f_tilt := Vector3.ZERO
var _f_polsi: Array = []
var _sub_prima := 0.0
var _v_lean := Vector3.ZERO
var _v_tilt := Vector3.ZERO
var _v_head := Vector3.ZERO


func _anima(dt: float) -> void:
	var sub := (ALTO - quota) / V      # quanto e' sotto la quota di riposo: i polsi restano sul bordo, le ossa fanno quel che possono
	var polsi: Array = []
	for i in 2:
		polsi.append((RIPOSO[i] as Vector3) + Vector3(0, sub, 0))      # le mani restano piantate sul bordo: e' il corpo che si sposta sopra di loro
	# il peso passa da un braccio all'altro: il corpo si inclina e scende un poco dalla parte che regge
	var carico := sin(t * 0.62) + 0.35 * sin(t * 1.07 + 1.0)
	var lean := Vector3(carico * 7.0, -absf(carico) * 2.5 + sin(t * 1.5) * 1.5, sin(t * 0.41) * 4.0)
	var head := Vector3(carico * 4.0 + sin(t * 0.45) * 5.0, sin(t * 0.33) * 3.0, 0.0)
	var look := clampf((float(main.player.position.x) / 16.0 - nodo.position.x) / 25.0, -0.3, 0.3)
	var nod := Vector3(-0.3, look, 0.0)
	var open := 0.0
	var tilt := Vector3(sin(t * 0.41) * 0.012, carico * 0.02, -carico * 0.026)
	gb.mano_su = [0.0, 0.0]
	match stato:
		"sale":
			# ogni strattone: prima si abbassa e carica, poi si tira su con la testa che va indietro, e ricade sulle braccia
			var giro := TIRATE * clampf((t - ATTESA) / SALITA, 0.0, 1.0)
			var tira := sin(TAU * (fposmod(giro, 1.0) - 0.25))
			var lato := -1.0 if int(giro) % 2 == 0 else 1.0
			lean = Vector3(lato * 10.0 * tira, -5.0 * (1.0 - tira) + sin(t * 23.0) * 0.8 * maxf(0.0, tira), -14.0 + 12.0 * tira)
			head += Vector3(lato * 6.0 * tira, 6.0 * tira, 6.0 * (1.0 - tira))
			nod.x = 0.25 - 0.32 * tira
			tilt = Vector3(-0.05 * tira, lato * 0.05 * tira, -lato * 0.06 * tira)
		"cuore":
			var vel := 1.2 * pow(1.17, colpi)
			# il cranio dondola come un peso in fondo al collo: il busto lo tira e arriva prima di lui, e la testa cala agli estremi
			head.x = sin(t * vel) * 24.0
			head.y = 6.0 - 3.0 * absf(sin(t * vel))
			lean = Vector3(sin(t * vel + 0.7) * 11.0, -2.0 + 2.0 * cos(2.0 * t * vel), 5.0)
			tilt = Vector3(0.03, 0.0, -0.045 * sin(t * vel + 0.7))
			nod = Vector3(0.12 + 0.05 * cos(2.0 * t * vel), look * 0.4, sin(t * vel - 0.5) * -0.16)
			open = 0.92 + 0.05 * sin(t * 5.0) if bocca == "aperta" else (0.0 if sputi.is_empty() else 0.04)
		"finale":
			# rovente e furioso: respira forte; col cuore scoperto si piega sulle mani piantate e il cranio pende spalancato
			lean += Vector3(sin(t * 3.1) * 2.0, sin(t * 3.1) * 1.5, 4.0)
			nod.x += 0.1
			open = 0.12 + 0.08 * sin(t * 6.0)
			if scoperto > 0.0:
				lean = Vector3(carico * 3.0, -13.0 + sin(t * 9.0) * 1.2, 26.0)
				head = Vector3(sin(t * 1.6) * 5.0, -9.0, 12.0)
				nod = Vector3(-0.12, look * 0.3, sin(t * 1.6) * 0.08)
				tilt = Vector3(0.07, 0.0, 0.0)
				open = 0.95
		"muore":
			# tutto il corpo partecipa: rinculo con la bocca spalancata e le braccia aperte, poi cede in avanti e di lato,
			# convulsioni che si spengono, il corpo si inclina e cala; un braccio ricade subito, l'altro si alza fuori dalla lava,
			# la mano si gira verso il cielo e trema: e' l'ultima cosa che scompare
			var mt := _muore_t
			var rinculo := smoothstep(0.0, 0.5, mt) * (1.0 - smoothstep(0.9, 1.7, mt))
			var cede := smoothstep(1.0, 2.6, mt)
			var fall := clampf((mt - 1.8) / 5.2, 0.0, 1.0)
			var conv := clampf(1.0 - (mt - 0.3) / 4.2, 0.0, 1.0)
			lean = Vector3(sin(mt * 23.0) * 3.0 * conv, -240.0 * fall * fall - 25.0 * cede, -20.0 * rinculo + 28.0 * cede * (1.0 - fall) - 40.0 * fall + sin(mt * 31.0) * 4.0 * conv)
			head += Vector3(sin(mt * 17.0) * 6.0 * conv, 12.0 * rinculo - 18.0 * cede * (1.0 - fall) - 8.0 * fall, -14.0 * rinculo + 10.0 * cede)
			nod = Vector3(-0.75 * rinculo + 0.5 * cede - 0.25 * fall, 0.25 * cede + sin(mt * 13.0) * 0.1 * conv, 0.4 * cede + sin(mt * 19.0) * 0.1 * conv)
			open = 1.0
			tilt = Vector3(-0.07 * rinculo + 0.12 * cede * (1.0 - fall) + 0.1 * fall, 0.0, -0.1 * cede - 0.12 * fall + sin(mt * 29.0) * 0.02 * conv)
			var alza := smoothstep(1.4, 3.6, mt)
			var va := smoothstep(5.8, 8.0, mt)
			var largo := rinculo
			polsi[0] = (RIPOSO[0] as Vector3) + Vector3(-30.0 * largo - 25.0 * cede, sub * (1.0 - cede) + 35.0 * largo - 20.0 * cede, -10.0 * largo - 45.0 * cede)
			polsi[1] = (RIPOSO[1] as Vector3) + Vector3(30.0 * largo + 10.0 * alza + sin(mt * 13.0) * 4.0 * alza, sub * (1.0 - va) + 35.0 * largo * (1.0 - alza) + 125.0 * alza * (1.0 - 0.6 * va), -10.0 * largo - 60.0 * alza + sin(mt * 11.0) * 4.0 * alza)
			gb.mano_su = [0.0, smoothstep(2.6, 4.2, mt) + sin(mt * 9.0) * 0.05 * alza]
	# il lancio: il braccio che lancia si alza dietro la spalla, resta sospeso, frusta in avanti, ricade; il corpo lo segue
	if az_lato >= 0:
		az_t += dt
		var i2 := az_lato
		var way := -1.0 if i2 == 0 else 1.0
		var rest: Vector3 = polsi[i2]
		polsi[i2] = _kf([[0.0, rest], [1.0, Vector3(way * 70.0, 140.0 + sub, -100.0)], [1.5, Vector3(way * 72.0, 185.0 + sub, -85.0)],
			[RILASCIO, Vector3(way * 55.0, 150.0 + sub, 60.0)], [2.1, Vector3(way * 40.0, 70.0 + sub, 130.0)], [T_LANCIO, rest]], az_t)
		# il lancio parte dal busto: si carica sull'altro braccio, si torce indietro, e quando frusta e' gia' avanti da un attimo
		lean = _kf([[0.0, lean], [0.45, Vector3(-way * 9.0, -7.0, 5.0)], [1.4, Vector3(way * 17.0, 7.0, -24.0)], [1.7, Vector3(-way * 4.0, -2.0, 18.0)], [2.05, Vector3(-way * 20.0, -11.0, 32.0)], [2.5, Vector3(-way * 13.0, -8.0, 20.0)], [T_LANCIO, lean]], az_t)
		tilt = _kf([[0.0, tilt], [0.45, Vector3(0.03, way * 0.04, way * 0.03)], [1.4, Vector3(-0.07, -way * 0.16, -way * 0.09)], [1.7, Vector3(0.05, way * 0.06, way * 0.02)], [2.05, Vector3(0.11, way * 0.17, way * 0.1)], [2.5, Vector3(0.06, way * 0.1, way * 0.06)], [T_LANCIO, tilt]], az_t)
		head += _kf([[0.0, Vector3.ZERO], [1.4, Vector3(way * 7.0, 6.0, -5.0)], [2.05, Vector3(-way * 9.0, -9.0, 10.0)], [T_LANCIO, Vector3.ZERO]], az_t)
		nod.x += _kf([[0.0, Vector3.ZERO], [1.5, Vector3(-0.1, 0, 0)], [1.9, Vector3(0.22, 0, 0)], [T_LANCIO, Vector3.ZERO]], az_t).x
		nod.y += way * _kf([[0.0, Vector3.ZERO], [1.4, Vector3(0.3, 0, 0)], [T_LANCIO, Vector3.ZERO]], az_t).x
		if az_t >= T_LANCIO:
			az_lato = -1
	# i pugni: tutte e due le mani in alto, un attimo sospese, poi giu' sul bordo insieme al busto
	if pugno_t >= 0.0:
		for i3 in 2:
			var w3 := -1.0 if i3 == 0 else 1.0
			var fermo: Vector3 = polsi[i3]
			polsi[i3] = _kf([[0.0, fermo], [0.8, Vector3(w3 * 60.0, 150.0 + sub, -30.0)], [1.12, Vector3(w3 * 58.0, 165.0 + sub, -25.0)], [PUGNO, fermo + Vector3(0, -4, 12)], [2.0, fermo]], pugno_t)
		lean += _kf([[0.0, Vector3.ZERO], [1.0, Vector3(0, 10, -22)], [PUGNO, Vector3(0, -14, 24)], [2.0, Vector3.ZERO]], pugno_t)
		nod.x += _kf([[0.0, Vector3.ZERO], [1.0, Vector3(-0.25, 0, 0)], [PUGNO, Vector3(0.3, 0, 0)], [2.0, Vector3.ZERO]], pugno_t).x
	# colpito al cuore: la testa scatta all'indietro, il cranio si apre di scatto, il corpo si piega
	if colpito_t > 0.0:
		var e := colpito_t / 1.6
		var dopo := 1.6 - colpito_t      # prima la frustata all'indietro, poi si accascia in avanti, poi si riprende
		var crolla := smoothstep(0.35, 0.75, dopo) * (1.0 - smoothstep(0.95, 1.6, dopo))
		e *= 1.0 - smoothstep(0.3, 0.7, dopo)
		lean += Vector3(8.0 * e, 5.0 * e - 12.0 * crolla, -26.0 * e + 14.0 * crolla)
		head += Vector3(0, 9.0 * e - 9.0 * crolla, -12.0 * e + 6.0 * crolla)
		nod.x += -0.65 * e + 0.32 * crolla
		tilt += Vector3(-0.1 * e + 0.07 * crolla, 0.05 * e, 0.06 * e - 0.05 * crolla)
		open = maxf(open, 0.75 * colpito_t / 1.6)
	# morbidezza: ogni valore insegue il suo obiettivo con un ritardo (peso e inerzia), cosi' i cambi di stato non scattano; nella morte, con le convulsioni, passa tutto diretto
	if stato == "muore" or not _filtro:
		_f_lean = lean
		_f_head = head
		_f_nod = nod
		_f_open = open
		_f_tilt = tilt
		_f_polsi = polsi.duplicate()
		_v_lean = Vector3.ZERO
		_v_tilt = Vector3.ZERO
		_v_head = Vector3.ZERO
		_filtro = true
	else:
		var kf := 1.0 - exp(-dt * 6.5)
		# busto e collo sono masse: accelerano piano, superano appena la posa e ci tornano
		var passi := clampi(ceili(dt / 0.012), 1, 8)
		var h := dt / passi
		for _k in passi:
			_v_lean += ((lean - _f_lean) * 64.0 - _v_lean * 10.4) * h
			_f_lean += _v_lean * h
			_v_tilt += ((tilt - _f_tilt) * 64.0 - _v_tilt * 10.4) * h
			_f_tilt += _v_tilt * h
			_v_head += ((head - _f_head) * 81.0 - _v_head * 9.5) * h
			_f_head += _v_head * h
		_f_nod = _f_nod.lerp(nod, kf)
		_f_open = lerpf(_f_open, open, 1.0 - exp(-dt * 9.0))
		# i polsi inseguono la posa nel mondo (la quota si aggiunge dopo): in appoggio restano fermi anche mentre il corpo sale
		var su := Vector3(0, sub - _sub_prima, 0)
		for pi in polsi.size():
			_f_polsi[pi] = (_f_polsi[pi] as Vector3 + su).lerp(polsi[pi], 1.0 - exp(-dt * 8.0))
	_sub_prima = sub
	nodo.rotation = _f_tilt
	# il corpo si inclina, le mani no: si toglie l'inclinazione dai bersagli dei polsi
	var piatto := Basis.from_scale(nodo.scale)
	var fermi: Array = []
	for q: Vector3 in _f_polsi:
		fermi.append(piatto.inverse() * (Basis.from_euler(_f_tilt).inverse() * (piatto * q)))
	gb.anima(t, dt, {"lean": _f_lean, "head": _f_head, "nod": _f_nod, "open": _f_open, "polsi": fermi, "direct": false})
	gb.aggiorna_cavi(t)


# ------------------------------------------------------------------ primo tempo: rottami e valvole
func _lotta(dt: float) -> void:
	bersaglio = ALTO - 0.9 * n_aperte()
	_valvole(dt)
	if n_aperte() >= 3:
		_secondo_tempo()
		return
	if pugno_t >= 0.0:
		_pugno_step(dt)
		return
	prossimo -= dt
	if prossimo > 0.0 or not lanci.is_empty() or az_lato >= 0:
		return
	prossimo = [1.5, 1.1, 0.8][mini(n_aperte(), 2)]
	if _ultimo == "pugno" or randf() < 0.55:
		_ultimo = "lancio"
		_lancia()
	else:
		_ultimo = "pugno"
		pugni = 1 + n_aperte()
		_pugno()


## la valvola si apre tenendo premuto; chi viene colpito perde la presa e ricomincia da capo
func _valvole(dt: float) -> void:
	scotta = maxf(0.0, scotta - dt)
	var hp := float(main.player.hp)
	if hp < _hp or f.indietro:
		tieni = 0.0
	_hp = hp
	if _valvola_vicina() < 0 or scotta > 0.0 or not Input.is_action_pressed("interact") or float(main.player.dash_t) > 0.0:
		tieni = maxf(0.0, tieni - dt * 2.0)
		return
	if int(tieni * 3.0) != int((tieni + dt) * 3.0):
		main.snd("hit")
	tieni += dt
	if tieni >= TIENI:
		apri_vicina()


## il gesto dei pugni va avanti; vero nel fotogramma in cui battono sul bordo
func _pugno_step(dt: float) -> bool:
	var prima := pugno_t
	pugno_t += dt
	var batte := prima < PUGNO and pugno_t >= PUGNO
	if batte:
		main.snd("slam")
		main.shake(9.0)
	if pugno_t >= 2.0:
		pugno_t = -1.0
		if pugni > 0:
			_pugno()
	return batte


## i pugni sul bordo: la lava corre dal bordo verso sud a strisce, una si' e una no; alla passata dopo tocca alle altre
func _pugno() -> void:
	pugni -= 1
	_pari = 1 - _pari
	pugno_t = 0.0
	main.snd("laser_charge")
	var passo := LARGA * 2.0
	var x := AREA_X.x + LARGA + passo * _pari
	while x < AREA_X.y + 0.5:
		main.spawn_hazard(Vector2(x, AREA_Y.x - 1.0) * 16.0, LARGA * 16.0 - 3.0, PUGNO, 0.25, main.player.max_hp * QUOTA_LAVA, 0.0, Color(1.0, 0.35, 0.1))
		var h := main.fx.get_child(main.fx.get_child_count() - 1) as Hazard
		h.forma = 2
		h.punta = Vector2(x, AREA_Y.y + 1.0) * 16.0
		x += passo * 2.0


func _via_lava() -> void:
	for h in main.fx.get_children():
		if h is Hazard:
			h.queue_free()


func apri_vicina() -> void:
	var i := _valvola_vicina()
	if i < 0:
		return
	aperte[i] = true
	tieni = 0.0
	scotta = SCOTTA
	prossimo = minf(prossimo, 0.6)
	main.snd("slam")
	main.shake(5.0)
	main.say("VALVOLA %d / 3: SHAI-HULUD SI RAFFREDDA" % n_aperte())
	colpito_t = 1.6


## un grappolo di rottami dalla stessa mano: uno dove Kilgore sta andando, gli altri attorno; la mira si blocca al rilascio
func _lancia() -> void:
	az_lato = 1 if float(main.player.position.x) / 16.0 >= nodo.position.x else 0
	az_t = 0.0
	var man: Node3D = gb.arms[az_lato]["hand"]
	var giro := randf() * TAU
	var quanti := (3 if colpi_fin < 3 else 4) if stato == "finale" else 2 + n_aperte()
	for j in quanti:
		var rotta := _rottame()
		var alone := W3DFx.halo(Color(1.0, 0.18, 0.1), 2.2)
		f.vista.add_child(alone)
		var fuori := Vector2.ZERO if j == 0 else Vector2.from_angle(giro + TAU * j / float(quanti - 1)) * 2.7
		var l := {"nodo": rotta, "alone": alone, "a": Vector3.ZERO, "t": 0.0, "mano": man, "rilasciato": false, "da": Vector3.ZERO, "fuori": fuori}
		_mira(l)
		lanci.append(l)
	main.snd("laser_charge")


func _mira(l: Dictionary) -> void:
	var pl = main.player
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var dove: Vector2 = pl.position / 16.0 + dir * float(pl.speed) / 16.0 * VOLO * 0.75 + (l["fuori"] as Vector2)
	dove = Vector2(clampf(dove.x, AREA_X.x, AREA_X.y), clampf(dove.y, AREA_Y.x, AREA_Y.y))
	l["a"] = Vector3(dove.x, 0.3, dove.y)
	(l["alone"] as Node3D).position = Vector3(dove.x, 0.08, dove.y)


func _rottame() -> Node3D:
	var rotta := Node3D.new()
	var b: W3DBuilder = f._bld()
	b.box(Transform3D.IDENTITY, Vector3(0.7, 0.55, 0.6), Color(0.22, 0.2, 0.19), 0.06, 8)
	b.box(Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.1, 0.3, 0.0)), Vector3(0.4, 0.3, 0.5), Color(0.34, 0.15, 0.07), 0.06, 8)
	b.box(Transform3D(Basis(Vector3.FORWARD, 0.4), Vector3(-0.15, 0.1, 0.1)), Vector3(0.12, 0.7, 0.12), Color(0.5, 0.5, 0.52), 0.05, 8)
	rotta.add_child(f._mesh(b, main.skin))
	SceneBake.live_materials(rotta, {"forgia": (main.skin as W3DSkin).mat})
	f.vista.add_child(rotta)
	return rotta


func _libera(l: Dictionary) -> void:
	for k in ["nodo", "alone"]:
		if l[k] != null and is_instance_valid(l[k]):
			(l[k] as Node).queue_free()


func _lanci(dt: float) -> void:
	for i in range(lanci.size() - 1, -1, -1):
		var l: Dictionary = lanci[i]
		var rotta := l["nodo"] as Node3D
		l["t"] = float(l["t"]) + dt
		(l["alone"] as MeshInstance3D).scale = Vector3.ONE * (0.8 + 0.25 * sin(t * 14.0))
		if not l["rilasciato"]:
			var m := l["mano"] as Node3D
			if m != null and is_instance_valid(m):
				rotta.global_position = m.global_position + Vector3(0, 0.35, 0.2)
			if az_t < RILASCIO - 0.05:
				_mira(l)
			if az_t >= RILASCIO or az_lato < 0:
				l["rilasciato"] = true
				l["da"] = rotta.global_position
				l["t"] = 0.0
				main.snd("whoosh")
		else:
			var k := minf(1.0, float(l["t"]) / VOLO)
			var da: Vector3 = l["da"]
			var a: Vector3 = l["a"]
			var p := da.lerp(a, k)
			p.y += sin(k * PI) * 1.6
			rotta.global_position = p
			rotta.rotation += Vector3(3.0, 2.0, 1.0) * dt
			if k >= 1.0:
				_impatto(a)
				_libera(l)
				lanci.remove_at(i)


func _impatto(a: Vector3) -> void:
	var px := Vector2(a.x, a.z) * 16.0
	main.shake(6.0)
	main.snd("slam")
	main.burst(px, Color(1.0, 0.45, 0.12), 16, 70.0, 0.6)
	if main.player.position.distance_to(px) < 1.2 * 16.0:
		main.player.hurt(main.player.max_hp * QUOTA_ROTTAME, (main.player.position - px).normalized())


# ------------------------------------------------------------------ secondo tempo: il cuore nel cranio, in prima persona
func _secondo_tempo() -> void:
	var sk = main.skin
	if not sk is W3DSkin:
		return
	for l: Dictionary in lanci:
		_libera(l)
	lanci.clear()
	_via_lava()
	az_lato = -1
	pugno_t = -1.0
	_prima_persona()
	stato = "cuore"
	bersaglio = ALTO
	_chiudi_bocca(2.0)
	t = 0.0
	main.snd("slam")
	main.shake(8.0)
	main.say("SPUTA ROTTAMI: FERMALI COL RAMPINO FINCHE' NON SPALANCA LA BOCCA")


## dietro il nero si passa davanti al cranio, in prima persona
func _prima_persona() -> void:
	main.fade.color.a = 1.0
	main.create_tween().tween_property(main.fade, "color:a", 0.0, 0.7)
	f.modo = "debito"
	f.indietro = false
	main.player.position = ForgeColpo.punto("InizioDebito")["pos"]
	main.player.cam.reset_smoothing()
	var sk := main.skin as W3DSkin
	sk.fpv_set(true)
	sk.fpv_yaw = 0.0
	sk.fpv_pitch = 0.3


func _cuore(dt: float) -> void:
	main.player.position = ForgeColpo.punto("InizioDebito")["pos"]
	gancio_cd = maxf(0.0, gancio_cd - dt)
	if quota <= ALTO - 0.15:
		return
	if _gancio_premuto() and gancio_cd <= 0.0:
		lancia_gancio()
	if stato != "cuore":
		return
	_sputi(dt)
	bocca_t -= dt
	if bocca == "aperta":
		if bocca_t <= 0.0:      # occasione persa: ricomincia a sputare
			_chiudi_bocca(0.8)
		return
	if _da_sputare > 0:
		_sputo_t -= dt
		if _sputo_t <= 0.0:
			_da_sputare -= 1
			_sputo_t = 0.95 - 0.07 * colpi
			_sputa()
	elif sputi.is_empty() and bocca_t <= 0.0:
		bocca = "aperta"
		bocca_t = 3.4 - 0.25 * colpi
		main.snd("roar")


## a meta' strada torna rovente: si esce dalla prima persona, le due valvole piu' lontane si richiudono
func _riscalda() -> void:
	main.fade.color.a = 1.0
	main.create_tween().tween_property(main.fade, "color:a", 0.0, 0.7)
	f._esci_fpv()
	stato = "lotta"
	_filtro = false
	aperte = [false, true, false]
	scotta = 4.0
	prossimo = 1.8
	tieni = 0.0
	main.player.inv = maxf(float(main.player.inv), 1.5)
	main.snd("roar")
	main.shake(9.0)
	main.say("SHAI-HULUD SI RISCALDA: DUE VALVOLE SI SONO RICHIUSE")


func _chiudi_bocca(fra: float) -> void:
	bocca = "chiusa"
	bocca_t = 0.0
	_da_sputare = 2 + (colpi + 1) / 2
	_sputo_t = fra


func _bocca_pos() -> Vector3:
	return cuore.global_position if cuore != null else nodo.position + Vector3(0, 4, 0)


## un rottame dalla bocca dritto in faccia a Kilgore: arriva dalla parte da cui parte la testa, un po' storto
func _sputa() -> void:
	var n := _rottame()
	n.add_child(W3DFx.halo(Color(1.0, 0.25, 0.1), 1.6))
	n.global_position = _bocca_pos()
	sputi.append({"nodo": n, "t": 0.0, "dur": 1.9 - 0.11 * colpi, "da": _bocca_pos(), "lato": randf_range(-3.0, 3.0), "su": randf_range(0.4, 2.2)})
	main.snd("whoosh")


func _sputi(dt: float) -> void:
	var sk := main.skin as W3DSkin
	for i in range(sputi.size() - 1, -1, -1):
		var q: Dictionary = sputi[i]
		var n := q["nodo"] as Node3D
		q["t"] = float(q["t"]) + dt
		var k := float(q["t"]) / float(q["dur"])
		var a := sk.cam.global_position + Vector3(0, -0.25, -0.4)
		n.global_position = (q["da"] as Vector3).lerp(a, k) + Vector3(float(q["lato"]), float(q["su"]), 0) * sin(k * PI)
		n.rotation += Vector3(3.0, 2.0, 1.0) * dt
		if k >= 1.0:
			n.queue_free()
			sputi.remove_at(i)
			main.player.hurt(main.player.max_hp * QUOTA_SPUTO, Vector2.DOWN)


func _via_sputi() -> void:
	for q: Dictionary in sputi:
		if is_instance_valid(q["nodo"]):
			(q["nodo"] as Node).queue_free()
	sputi.clear()


## il rottame in volo sotto il mirino, il piu' vicino (-1 se nessuno)
func punta_sputo() -> int:
	var sk := main.skin as W3DSkin
	var meglio := -1
	var vicino := 1e9
	for i in sputi.size():
		var d := _dallo_sguardo((sputi[i]["nodo"] as Node3D).global_position)
		var lontano := sk.cam.global_position.distance_to((sputi[i]["nodo"] as Node3D).global_position)
		if d < SPUTO_FERMA * clampf(lontano / 6.0, 0.45, 1.0) and lontano < vicino:
			vicino = lontano
			meglio = i
	return meglio


## quanto passa lontano dal raggio dello sguardo (celle); enorme se sta dietro
func _dallo_sguardo(p: Vector3) -> float:
	var sk := main.skin as W3DSkin
	if sk == null or sk.cam == null:
		return 1e9
	var dir := -sk.cam.global_transform.basis.z
	var vv := p - sk.cam.global_position
	var lungo := vv.dot(dir)
	return (vv - dir * lungo).length() if lungo > 0.0 else 1e9


func punta_cuore() -> bool:
	return cuore != null and bocca == "aperta" and _dallo_sguardo(cuore.global_position) < RAGGIO_CUORE


## il rampino parte coi tasti d'attacco (dorsale o grilletto destro, clic): il pollice destro sta mirando e non puo' lasciare
## la levetta per premere A. L'azione di sempre resta valida
func _gancio_premuto() -> bool:
	return Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("heavy") or Input.is_action_just_pressed("interact")


## il rampino al cuore: se lo sguardo e' sul cuore lo colpisce
func lancia_gancio(sicuro := false) -> void:
	gancio_cd = 0.55
	var sk := main.skin as W3DSkin
	var colpito := sicuro or punta_cuore()
	var fermato := -1 if colpito else punta_sputo()
	if sk != null and sk.cam != null and cuore != null:
		var o := sk.cam.global_position + Vector3(0, -0.45, 0) + sk.cam.global_transform.basis.x * 0.3
		var b: Vector3 = cuore.global_position if colpito else (sputi[fermato]["nodo"] as Node3D).global_position if fermato >= 0 else sk.cam.global_position - sk.cam.global_transform.basis.z * 14.0
		corda.position = (o + b) * 0.5
		corda.look_at_from_position(corda.position, b, Vector3.UP)
		corda.scale = Vector3(1, 1, o.distance_to(b))
		corda_t = 0.3
	main.snd2("rampino_lancio", "swing")
	if fermato >= 0:      # il rottame va in pezzi a mezz'aria
		var p3 := (sputi[fermato]["nodo"] as Node3D).global_position
		(sputi[fermato]["nodo"] as Node).queue_free()
		sputi.remove_at(fermato)
		main.snd("hit")
		main.shake(3.0)
		main.burst(Vector2(p3.x, p3.z) * 16.0, Color(1.0, 0.45, 0.12), 14, 70.0, 0.5)
	if not colpito:
		return
	colpi += 1
	_via_sputi()
	_chiudi_bocca(1.9)
	main.snd("slam")
	main.shake(8.0)
	colpito_t = 1.6
	if colpi == RISCALDA and not sicuro:
		_riscalda()
	elif colpi >= COLPI:
		if sicuro:
			_crolla()
		else:
			_finale()
	else:
		main.say("CUORE COLPITO  %d / %d" % [colpi, COLPI])


func _crolla() -> void:
	stato = "muore"
	_muore_t = 0.0
	main.say("SHAI-HULUD CROLLA")


# ------------------------------------------------------------------ terzo tempo: la lava sale, il cuore si scopre dopo i pugni
## si comincia da qui dopo i sei colpi, quando si ricomincia dopo una caduta e dal menu debug
func _finale() -> void:
	main.fade.color.a = 1.0
	main.create_tween().tween_property(main.fade, "color:a", 0.0, 0.7)
	if f.modo == "debito":
		f._esci_fpv()
	for l: Dictionary in lanci:
		_libera(l)
	lanci.clear()
	_via_sputi()
	_via_lava()
	stato = "finale"
	bersaglio = ALTO
	aperte = [true, true, true]
	_filtro = false
	az_lato = -1
	pugno_t = -1.0
	colpi_fin = 0
	scoperto = 0.0
	prossimo = 3.0
	_ultimo = "pugno"
	var pl = main.player
	pl.position = Vector2(39.3, 56.0) * 16.0
	pl.cam.reset_smoothing()
	pl.inv = maxf(float(pl.inv), 2.0)
	pl.flasks = mini(int(pl.max_flasks), int(pl.flasks) + 2)
	f.sicuro = pl.position
	f.scia.clear()
	f.indietro = false
	if luce_cuore == null:
		luce_cuore = OmniLight3D.new()
		luce_cuore.light_color = Color(1.0, 0.25, 0.1)
		luce_cuore.omni_range = 7.0
		luce_cuore.light_energy = 0.0
		f.vista.add_child(luce_cuore)
		luce_cuore.add_child(W3DFx.halo(Color(1.0, 0.3, 0.12), 3.0))
		luce_cuore.visible = false
	main.snd("roar")
	main.shake(10.0)
	main.say("LA LAVA SALE! DOPO I PUGNI IL CUORE RESTA SCOPERTO: RAMPINO, DA VICINO")


func _finale_step(dt: float) -> void:
	gancio_cd = maxf(0.0, gancio_cd - dt)
	if scoperto > 0.0:
		scoperto -= dt
		if _gancio_premuto() and gancio_cd <= 0.0 and float(main.player.dash_t) <= 0.0:
			gancio_cd = 0.55
			main.snd2("rampino_lancio", "swing")
			if cuore_a_tiro():
				colpo_finale()
				return
		if scoperto <= 0.0:
			main.snd("roar")
			prossimo = 0.7
		return
	if pugno_t >= 0.0:
		if _pugno_step(dt) and pugni <= 0:      # l'ultima passata: resta con le mani piantate e il cuore di fuori
			pugno_t = -1.0
			scoperto = SCOPERTO - 0.15 * colpi_fin
		return
	prossimo -= dt
	if prossimo > 0.0 or not lanci.is_empty() or az_lato >= 0:
		return
	prossimo = 0.6
	if _ultimo == "pugno":
		_ultimo = "lancio"
		_lancia()
	else:
		_ultimo = "pugno"
		pugni = 2 + (1 if colpi_fin >= 3 else 0)
		_pugno()


## il cuore e' scoperto e Kilgore ci sta sotto, a portata di rampino
func cuore_a_tiro() -> bool:
	if stato != "finale" or scoperto <= 0.0:
		return false
	var p: Vector2 = main.player.position / 16.0
	return absf(p.x - nodo.position.x) < 3.4 and p.y < 55.6


func colpo_finale() -> void:
	var p: Vector2 = main.player.position / 16.0
	var o := Vector3(p.x, 1.0, p.y)
	var b: Vector3 = cuore.global_position
	corda.position = (o + b) * 0.5
	corda.look_at_from_position(corda.position, b, Vector3.UP)
	corda.scale = Vector3(1.6, 1.6, o.distance_to(b))
	corda_t = 0.4
	colpi_fin += 1
	scoperto = 0.0
	prossimo = 1.9
	colpito_t = 1.6
	main.snd("slam")
	main.shake(9.0)
	main.player.inv = maxf(float(main.player.inv), 0.6)
	if colpi_fin >= COLPI_FINALE:
		_via_lava()
		_prima_persona()
		_crolla()
		return
	main.say("CUORE COLPITO  %d / %d" % [colpi_fin, COLPI_FINALE])


## la lava sale sul pavimento dai lati e da sud, col bordo mosso; alla morte si ritira
func _marea(dt: float) -> void:
	if luce_cuore != null:
		luce_cuore.visible = stato == "finale" and scoperto > 0.0
		if luce_cuore.visible:
			luce_cuore.global_position = _bocca_pos() + Vector3(0, 0.2, 0.5)
			luce_cuore.light_energy = 4.0 + 1.5 * sin(t * 12.0)
	if not stato in ["finale", "muore", "fine"]:
		return
	var via := stato != "finale"
	var meta: Vector2 = Vector2(10.6, 61.6) if via else ASCIUTTO[mini(colpi_fin, ASCIUTTO.size() - 1)]
	asciutto = asciutto.move_toward(meta, dt * (2.2 if via else 0.55))
	if marea == null:
		marea = MeshInstance3D.new()
		marea.material_override = ForgeColpo.materiale_lava()
		marea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.vista.add_child(marea)
	if asciutto.distance_to(_marea_era) > 0.03:
		_marea_era = asciutto
		marea.mesh = _marea_malla()
	if via or f.indietro or main.state != "play":
		return
	_bagno_t = maxf(0.0, _bagno_t - dt)
	if _nella_marea(main.player.position / 16.0, 0.3) and _bagno_t <= 0.0 and float(main.player.inv) <= 0.0:
		_bagno_t = BAGNO
		var p: Vector2 = main.player.position / 16.0
		main.burst(main.player.position, Color(1.0, 0.45, 0.12), 10, 50.0, 0.5)
		main.player.hurt(main.player.max_hp * QUOTA_BAGNO, (Vector2(nodo.position.x, 55.0) - p).normalized())


## quanto si sposta il bordo lungo la riva, in celle: onde larghe, mai a gradini
static func _riva(s: float) -> float:
	return 0.32 * sin(s * 0.9) + 0.18 * sin(s * 2.1 + 1.3) + 0.08 * sin(s * 4.7 + 0.4)


func _nella_marea(p: Vector2, dentro := 0.0) -> bool:
	var cx := nodo.position.x
	return p.x < cx - asciutto.x + _riva(p.y) - dentro or p.x > cx + asciutto.x + _riva(p.y + 9.0) + dentro or p.y > asciutto.y + _riva(p.x) + dentro


func _marea_malla() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cx := nodo.position.x
	var y := 0.07
	var fuori := STANZA.end
	var quadro := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		for q: Vector3 in [a, b, c, a, c, d]:
			st.set_normal(Vector3.UP)
			st.add_vertex(q)
	var passi := 40
	for lato in 2:
		for i in passi:      # fitta quanto basta perche' segua la curvatura del mondo e la riva resti morbida
			var za := lerpf(STANZA.position.y, fuori.y, float(i) / passi)
			var zb := lerpf(STANZA.position.y, fuori.y, float(i + 1) / passi)
			for k in 8:
				var x := func(z: float, kk: int) -> float:
					if lato == 0:
						return lerpf(STANZA.position.x, maxf(STANZA.position.x, cx - asciutto.x + _riva(z)), kk / 8.0)
					return lerpf(minf(fuori.x, cx + asciutto.x + _riva(z + 9.0)), fuori.x, kk / 8.0)
				quadro.call(Vector3(x.call(za, k), y, za), Vector3(x.call(za, k + 1), y, za), Vector3(x.call(zb, k + 1), y, zb), Vector3(x.call(zb, k), y, zb))
	for i in 60:
		var xa := lerpf(STANZA.position.x, fuori.x, i / 60.0)
		var xb := lerpf(STANZA.position.x, fuori.x, (i + 1) / 60.0)
		for k in 5:
			var z := func(xx: float, kk: int) -> float:
				return lerpf(minf(fuori.y, asciutto.y + _riva(xx)), fuori.y, kk / 5.0)
			quadro.call(Vector3(xa, y + 0.006, z.call(xa, k)), Vector3(xb, y + 0.006, z.call(xb, k)), Vector3(xb, y + 0.006, z.call(xb, k + 1)), Vector3(xa, y + 0.006, z.call(xa, k + 1)))
	return st.commit()


func _muore(dt: float) -> void:
	_muore_t += dt
	main.player.position = ForgeColpo.punto("InizioDebito")["pos"]
	if _muore_t < 3.0 and int(_muore_t * 5.0) % 2 == 0:
		main.shake(4.0)
	if not _morte_slam and _muore_t > 1.0:
		_morte_slam = true
		main.snd("slam")
		main.shake(9.0)
	if _muore_t > 2.6:
		bersaglio = FONDO
		# spruzzi di lava dove il corpo si inabissa
		if int(_muore_t * 4.0) != int((_muore_t - dt) * 4.0):
			main.shake(2.5)
			main.burst(Vector2(nodo.position.x + randf_range(-3.0, 3.0), nodo.position.z + randf_range(-1.5, 1.5)) * 16.0, Color(1.0, 0.5, 0.1), 12, 70.0, 0.8)
	if _muore_t > 0.9 and not _fx_getto1:
		_fx_getto1 = true
		_fx_getto(5)
	if _muore_t > 2.6:
		_fx_bolla_t -= dt
		if _fx_bolla_t <= 0.0 and _muore_t < 8.0:
			_fx_bolla_t = randf_range(0.7, 1.3)
			var c := _fx_centro()
			_fx_bolla(c + Vector3(randf_range(-3.2, 3.2), 0.0, randf_range(-1.8, 1.8)), randf_range(0.55, 1.3), randf_range(1.6, 2.4))
		_fx_onda_t -= dt
		if _fx_onda_t <= 0.0 and _muore_t < 8.0:
			_fx_onda_t = 1.5
			_fx_onda(_fx_centro(), 1.6, 6.5)
	if _muore_t > 3.4 and not _fx_getto2:
		_fx_getto2 = true
		_fx_getto(6)
		var c2 := _fx_centro()
		for ci in 7:
			var ac := TAU * float(ci) / 7.0 + 0.3
			_fx_bolla(c2 + Vector3(cos(ac) * 2.6, 0.0, sin(ac) * 1.3), randf_range(1.1, 1.7), 4.5, "cresta")
	if _muore_t > 5.6 and not _fx_getto3:
		_fx_getto3 = true
		_fx_getto(4)
	if not _morte_fine_slam and _muore_t > 5.6:
		_morte_fine_slam = true
		main.snd("slam")
	if _muore_t > 8.8:
		_fine()


func _fine() -> void:
	stato = "fine"
	f.fase = "fine"
	f._esci_fpv()
	PlayLog.note(main, "custode_sconfitto", "boss_forge")
	main.persist["bosses"]["boss_forge"] = true
	main.guardians += 1
	main.say("CUSTODE SCONFITTO  %d / 3" % main.guardians)
	if main.guardians >= 3:
		main.say("I TRE SIGILLI SI SPEZZANO: LA CRIPTA E' APERTA")
	main.save_game()


## Kilgore e' caduto: il tempo torna a quando il Debito e' uscito dalla colata (main.game_over); vero se ci ha pensato lui
static func ricomincia(m) -> bool:
	var fo = ForgeColpo.istanza
	if fo == null or not is_instance_valid(fo) or m.area != ForgeColpo.AREA or fo.fase != "debito" or fo.deb == null:
		return false
	var dal_finale: bool = fo.deb.stato == "finale"
	fo._esci_fpv()
	fo.deb.pulisci()
	fo.indietro = false
	var pl = m.player
	pl.hp = pl.max_hp
	pl.st = pl.max_st
	pl.flasks = pl.max_flasks
	pl.inv = 2.0
	pl.kb = Vector2.ZERO
	fo.deb = fo.deb.get_script().new(fo)      # lo stesso scontro che si stava giocando
	fo.deb.start(dal_finale)
	if not dal_finale:
		m.say("IL TEMPO TORNA INDIETRO: SHAI-HULUD RISALE DALLA COLATA")
	return true


## il muro dietro la colata si sbriciola: scosse, calcinacci, poi affonda e sparisce
func _crollo() -> void:
	if muro == null or not is_instance_valid(muro):
		return
	var k := clampf((t - 0.5) / (ATTESA - 0.9), 0.0, 1.0)
	muro.position = Vector3(randf_range(-0.04, 0.04) * (1.0 - k), -4.5 * k * k, 0.0)
	if t > 0.4 and int(t * 9.0) != int((t - 0.016) * 9.0):
		main.shake(6.0)
		main.burst(Vector2(randf_range(AREA_X.x, AREA_X.y), randf_range(45.5, 47.0)) * 16.0, Color(0.5, 0.25, 0.14), 10, 60.0, 0.7)
	if k >= 1.0 and muro.visible:
		muro.visible = false
		main.snd("slam")
		_breccia()


## quello che resta dopo il crollo: monconi di muro, macerie, la parete di brace dietro e la lava che cola nella colata
func _breccia() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var b: W3DBuilder = f._bld()
	for xi in range(30, 49):      # i monconi: corsi di pietre rotte, piu' alti dove il muro ha tenuto
		var h := rng.randf_range(0.3, 1.5) + (0.9 if xi % 5 == 2 else 0.0)
		var y := 0.0
		var corso := 0
		while y < h:
			var ah := rng.randf_range(0.24, 0.36)
			for q in 2:
				if y > h * 0.55 and rng.randf() < 0.45:      # verso la cima mancano pietre
					continue
				var c := Color(0.17, 0.095, 0.072).lerp(Color(0.29, 0.155, 0.11), rng.randf())
				b.box(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.04, 0.04), rng.randf_range(-0.12, 0.12), rng.randf_range(-0.06, 0.06))), Vector3(xi + 0.25 + q * 0.5 + (0.12 if corso % 2 == 0 else -0.12), y + ah * 0.5, 46.4 + rng.randf_range(-0.12, 0.12))), Vector3(rng.randf_range(0.40, 0.54), ah * 0.95, rng.randf_range(0.5, 0.8)), c, 0.06, 8)
			y += ah
			corso += 1
	for i in 44:
		var s := rng.randf_range(0.12, 0.42)
		var c2 := Color(0.18, 0.10, 0.078).lerp(Color(0.32, 0.175, 0.12), rng.randf())
		FabbricaOggetti.roccia(b, Vector3(rng.randf_range(29.8, 48.2), s * 0.35, rng.randf_range(45.6, 47.6)), Vector3(s, s * rng.randf_range(0.5, 0.8), s * 0.85), c2, 7, 4)
	var r1 := f._mesh(b, main.skin) as MeshInstance3D
	f.vista.add_child(r1)
	breccia.append(r1)
	# dietro la breccia la colata continua: la lava dei forni cola dentro a chiazze irregolari che si allargano e si fondono
	var lm := ForgeColpo.materiale_lava()
	for i in 10:
		var cx := lerpf(29.5, 48.5, (i + 0.5) / 10.0) + rng.randf_range(-1.0, 1.0)
		var cz := 47.3 - rng.randf_range(0.0, 0.8)
		var raggio := rng.randf_range(4.5, 9.0)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var lati := 16
		var ring: Array = []
		for k in lati:
			var an := TAU * k / lati
			var rr := raggio * rng.randf_range(0.55, 1.15)
			ring.append(Vector3(cos(an) * rr, 0.0, sin(an) * rr * 0.85))
		for k in lati:
			for pt: Vector3 in [Vector3.ZERO, ring[(k + 1) % lati], ring[k]]:
				st.set_normal(Vector3.UP)
				st.add_vertex(pt)
		var lobo := MeshInstance3D.new()
		lobo.mesh = st.commit()
		lobo.material_override = lm
		lobo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lobo.position = Vector3(cx, -0.25 + i * 0.002, cz)
		lobo.scale = Vector3(0.02, 1.0, 0.02)
		f.vista.add_child(lobo)
		breccia.append(lobo)
		var tw := lobo.create_tween()
		tw.tween_interval(rng.randf_range(0.0, 2.2))
		tw.tween_property(lobo, "scale", Vector3(1, 1, 1), rng.randf_range(3.5, 6.0)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var luce := OmniLight3D.new()
	luce.light_color = Color(1.0, 0.4, 0.1)
	luce.light_energy = 0.0
	luce.omni_range = 28.0
	luce.position = Vector3(39.5, 4.0, 45.0)
	luce.shadow_enabled = true
	luce.shadow_bias = 0.1
	f.vista.add_child(luce)
	luce.create_tween().tween_property(luce, "light_energy", 3.0, 5.0)
	breccia.append(luce)


## la voragine dietro il muro: una parete curva che sale e si perde nel buio, con un chiarore di brace in basso, e davanti in
## controluce i pilastri e gli archi della fonderia sepolta. Esiste dall'inizio, nascosta dal muro: quando cade non c'e' mai vuoto
func _caverna() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var cx := 39.5
	var zn := 48.2
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var passi := 28
	var orlo: Array = []
	for i in passi + 1:
		var a := PI * i / passi
		orlo.append(Vector2(cx - cos(a) * 23.0, zn - sin(a) * 18.0 + rng.randf_range(-0.5, 0.5)))
	for i in passi:
		for e: Array in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 0], [i + 1, 1], [i, 1]]:
			var o: Vector2 = orlo[e[0]]
			st.set_uv(Vector2(float(e[0]) / passi, e[1]))
			st.add_vertex(Vector3(o.x, -4.0 + 56.0 * e[1], o.y))
	var parete := MeshInstance3D.new()
	parete.mesh = st.commit()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://scripts/forge_voragine.gdshader")
	parete.material_override = sm
	parete.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.vista.add_child(parete)
	breccia.append(parete)
	var cv: W3DBuilder = f._bld()
	var nera := Color(0.050, 0.036, 0.033)
	_qq(cv, Vector3(cx - 23.0, -0.5, 30.0), Vector3(cx + 23.0, -0.5, 30.0), Vector3(cx + 23.0, -0.5, 47.6), Vector3(cx - 23.0, -0.5, 47.6), Color(0.02, 0.013, 0.011))
	# i pilastri a fascio, in semicerchio; uno e' spezzato. Fra l'uno e l'altro un arco a sesto acuto
	var piedi: Array = []
	for i in 8:
		var a := PI * (0.10 + 0.80 * i / 7.0)
		piedi.append(Vector3(cx - cos(a) * 19.5, 0.0, zn - 0.5 - sin(a) * 14.0))
	for i in 8:
		var b: Vector3 = piedi[i]
		var rotto := i == 5
		var alto := 11.5 if rotto else 40.0
		var r0 := rng.randf_range(0.85, 1.05)
		var pts: Array = []
		var ra: Array = []
		var tratti := 6 if rotto else 11
		for q in tratti + 1:
			var y := alto * q / tratti
			pts.append(b + Vector3(rng.randf_range(-0.06, 0.06), y - 1.0, rng.randf_range(-0.06, 0.06)))
			ra.append(r0 * (1.5 if q == 0 else (0.55 if rotto and q == tratti else 1.0)))
		NaturaNuova.fusto(cv, rng, pts, ra, nera, 12, 4, 0.0)
		for y: float in ([1.6] if rotto else [1.6, 13.0]):      # la base e il capitello
			cv.cyl(Transform3D(Basis(Vector3.UP, i * 0.7), b + Vector3(0, y, 0)), r0 * 1.15, r0 * 1.5, 0.5, 10, nera, 0.05, true)
		if i == 7 or rotto:
			continue
		var c: Vector3 = piedi[i + 1]
		for lato in 2:      # le due meta' dell'arco: quella che poggiava sul pilastro spezzato pende tronca
			var da: Vector3 = b if lato == 0 else c
			var verso: Vector3 = c if lato == 0 else b
			var tronca := i + 1 == 5 and lato == 1
			if tronca:
				continue
			var ap: Array = []
			var ar: Array = []
			for q in 9:
				var s := q / 8.0
				ap.append(da.lerp(verso, 1.0 - cos(s * PI / 3.0)) + Vector3(0, 13.4 + 9.2 * sin(s * PI / 3.0), 0))
				ar.append(0.46 - 0.10 * s)
			cv.tubo(ap, ar, 7, nera, 0.08, true, 0.0)
	# le catene dei crogioli, che scendono dal buio
	for d: Array in [[29.5, 40.5, 10.0], [44.0, 37.5, 13.0], [51.0, 42.0, 8.0]]:
		var base := Vector3(d[0], d[2], d[1])
		for q in 26:
			var g := Basis(Vector3.UP, PI * 0.5 * (q % 2) + 0.3)
			cv.box(Transform3D(g, base + Vector3(0, 1.5 + q * 1.05, 0)), Vector3(0.34, 0.9, 0.12), nera, 0.05, 0)
		cv.cyl(Transform3D(Basis(Vector3.FORWARD, 0.12), base + Vector3(0, -1.3, 0)), 0.75, 1.15, 2.0, 10, nera, 0.06, true)
		cv.tubo([base + Vector3(-1.1, 0.5, 0), base + Vector3(-0.6, 1.4, 0), base + Vector3(0, 1.7, 0), base + Vector3(0.6, 1.4, 0), base + Vector3(1.1, 0.5, 0)], [0.09, 0.09, 0.1, 0.09, 0.09], 5, nera, 0.0)
	# gli scogli ai piedi dei pilastri
	for i in 30:
		var a := PI * rng.randf_range(0.03, 0.97)
		var s := rng.randf_range(0.7, 2.2)
		var k := rng.randf_range(0.80, 1.05)
		FabbricaOggetti.roccia(cv, Vector3(cx - cos(a) * 20.0 * k, s * 0.2 - 0.4, zn - 1.0 - sin(a) * 14.0 * k), Vector3(s, s * rng.randf_range(0.6, 1.3), s * 0.9), nera.lerp(Color(0.11, 0.065, 0.052), rng.randf()), 8, 5)
	# la cresta di frana: copre i pezzi degli altri piani della forgia (muri e scale), che stanno proprio li' dietro
	for i in 34:
		var s := rng.randf_range(1.5, 2.4)
		var fila := i % 2
		FabbricaOggetti.roccia(cv, Vector3(lerpf(22.0, 57.0, (i + rng.randf_range(0.0, 0.8)) / 34.0), 0.5 + 0.9 * fila + rng.randf_range(-0.3, 0.5), 43.4 - fila * 0.9), Vector3(s, rng.randf_range(2.1, 3.4), s * 0.8), nera.lerp(Color(0.10, 0.060, 0.050), rng.randf()), 9, 6)
	for d: Array in [[32.4, 2.6], [36.1, 3.0], [46.0, 2.2]]:      # tre denti piu' alti: li' dietro ci sono un camino e la cima di una scala
		FabbricaOggetti.roccia(cv, Vector3(d[0], d[1], 43.0), Vector3(1.5, 3.6, 1.3), nera, 10, 7)
	var rc := f._mesh(cv, main.skin) as MeshInstance3D
	rc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.vista.add_child(rc)
	breccia.append(rc)


## un quadrilatero visibile da tutte e due le parti
static func _qq(b: W3DBuilder, a: Vector3, c: Vector3, d: Vector3, e: Vector3, col: Color) -> void:
	b.quad(a, c, d, e, col)
	b.quad(e, d, c, a, col)


# ------------------------------------------------------------------ la lava e' densa: bolle che si gonfiano piano e scoppiano, onde basse e lente,
# grumi pesanti che saltano e ricadono come chiazze, una cresta che si chiude sopra il corpo che affonda
var _fx: Array = []            # {n, tipo, t, dur, ...}
var _fx_bolla_t := 0.0
var _fx_onda_t := 0.0
var _fx_sfera: SphereMesh
var _fx_mesh: Array = []       # volumi irregolari per bolle e chiazze
var _fx_gocce: Array = []      # gocce con la coda
var _fx_toro: TorusMesh
var _fx_lava: ShaderMaterial
var _fx_grumo: StandardMaterial3D


func _fx_pronto() -> void:
	if _fx_sfera != null:
		return
	_fx_sfera = SphereMesh.new()
	_fx_sfera.radius = 1.0
	_fx_sfera.height = 2.0
	_fx_sfera.radial_segments = 14
	_fx_sfera.rings = 7
	for sm in 5:
		_fx_mesh.append(_fx_malla(11 + sm * 7, 0.0))
		_fx_gocce.append(_fx_malla(101 + sm * 13, 0.3))
	_fx_toro = TorusMesh.new()
	_fx_toro.inner_radius = 0.82
	_fx_toro.outer_radius = 1.0
	_fx_toro.rings = 18
	_fx_toro.ring_segments = 6
	_fx_lava = ForgeColpo.materiale_lava()
	_fx_grumo = StandardMaterial3D.new()
	_fx_grumo.albedo_color = Color(0.2, 0.06, 0.03)
	_fx_grumo.emission_enabled = true
	_fx_grumo.emission = Color(0.9, 0.28, 0.04)
	_fx_grumo.emission_energy_multiplier = 0.7
	_fx_grumo.roughness = 0.9


func _fx_nodo(mesh: Mesh, mat: Material, pos: Vector3, sc: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.scale = sc
	f.vista.add_child(m)
	return m


func _fx_centro() -> Vector3:
	return Vector3(nodo.position.x + 0.5, LAVA_Y, nodo.position.z - 1.5)


## una bolla di lava densa: si gonfia lentamente e scoppia
func _fx_bolla(pos: Vector3, r: float, dur: float, tipo := "bolla") -> void:
	_fx_pronto()
	var nb := _fx_nodo(_fx_mesh[randi() % _fx_mesh.size()] as Mesh, _fx_lava, pos, Vector3.ONE * 0.01)
	nb.rotation.y = randf() * TAU
	_fx.append({"n": nb, "tipo": tipo, "t": 0.0, "dur": dur, "r": r})


## un'onda bassa e lenta che si allarga dal corpo
func _fx_onda(pos: Vector3, r0: float, r1: float) -> void:
	_fx_pronto()
	_fx.append({"n": _fx_nodo(_fx_toro, _fx_lava, pos, Vector3.ONE * r0), "tipo": "onda", "t": 0.0, "dur": 3.6, "r0": r0, "r1": r1})


## grumi pesanti: salgono, rallentano, ricadono nella lava e restano come chiazze
func _fx_getto(n: int) -> void:
	return      # schizzi di lava tolti su richiesta
	_fx_pronto()
	for i in n:
		var r := randf_range(0.3, 0.7)
		var orig := _fx_centro() + Vector3(randf_range(-2.0, 2.0), 0.0, randf_range(-1.0, 1.0))
		var vel := Vector3(randf_range(-2.0, 2.0), randf_range(4.0, 7.0), randf_range(-0.8, 1.4))
		var nb := _fx_nodo(_fx_gocce[randi() % _fx_gocce.size()] as Mesh, _fx_grumo, orig + Vector3(0, 0.2, 0), Vector3(r, r, r))
		# il filo: la lava e' densa, la goccia resta attaccata alla superficie finche' il filo si assottiglia e si spezza
		var filo := _fx_nodo(_fx_toro, _fx_grumo, orig, Vector3.ONE * 0.01)
		filo.mesh = CylinderMesh.new()
		(filo.mesh as CylinderMesh).top_radius = 0.5
		(filo.mesh as CylinderMesh).bottom_radius = 0.9
		(filo.mesh as CylinderMesh).height = 1.0
		(filo.mesh as CylinderMesh).radial_segments = 5
		_fx.append({"n": nb, "tipo": "grumo", "t": 0.0, "dur": 99.0, "r": r, "vel": vel, "orig": orig, "filo": filo})




func _fx_step(dt: float) -> void:
	var i := _fx.size() - 1
	while i >= 0:
		var e: Dictionary = _fx[i]
		var n: MeshInstance3D = e["n"]
		if not is_instance_valid(n):
			_fx.remove_at(i)
			i -= 1
			continue
		e["t"] = float(e["t"]) + dt
		var k := float(e["t"]) / float(e["dur"])
		var fine := false
		match str(e["tipo"]):
			"bolla":
				var r := float(e["r"])
				var g := smoothstep(0.0, 0.75, k)
				n.scale = Vector3(r * g, r * g * (0.5 + 0.06 * sin(float(e["t"]) * 7.0)), r * g)
				if k >= 1.0:
					main.burst(Vector2(n.position.x, n.position.z) * 16.0, Color(1.0, 0.5, 0.1), 8, 40.0, 0.7)
					fine = true
			"cresta":
				var r2 := float(e["r"])
				var g2 := smoothstep(0.0, 1.0, minf(k, 1.0))
				n.scale = Vector3(r2 * g2, r2 * g2 * (0.55 + 0.05 * sin(float(e["t"]) * 3.0)), r2 * g2)
			"onda":
				var rr := lerpf(float(e["r0"]), float(e["r1"]), smoothstep(0.0, 1.0, k))
				n.scale = Vector3(rr, 0.5 * (1.0 - k) + 0.02, rr)
				fine = k >= 1.0
			"grumo":
				var vel: Vector3 = e["vel"]
				vel.y -= 8.0 * dt
				e["vel"] = vel
				n.position += vel * dt
				var rg := float(e["r"])
				# la goccia si allunga nel verso del moto, con la coda dietro
				var sp := vel.length()
				var dirv := vel / maxf(sp, 0.001)
				var stira := 1.0 + 0.045 * sp
				n.basis = Basis(Quaternion(Vector3.UP, dirv)) * Basis.from_scale(Vector3(rg / sqrt(stira), rg * stira, rg / sqrt(stira)))
				var filo: MeshInstance3D = e["filo"]
				if is_instance_valid(filo):
					var o: Vector3 = e["orig"]
					var d := n.position - o
					var lung := d.length()
					var sp2 := maxf(0.02, 0.14 * rg * 10.0 * (1.0 - lung / 5.5))
					if lung > 5.5 or vel.y < 0.0:
						filo.queue_free()
						e["filo"] = null
					else:
						filo.position = (o + n.position) * 0.5
						filo.basis = Basis(Quaternion(Vector3.UP, d / maxf(lung, 0.001))) * Basis.from_scale(Vector3(sp2 * 0.1, lung, sp2 * 0.1))
				if n.position.y < LAVA_Y and vel.y < 0.0:
					n.position.y = LAVA_Y
					n.rotation = Vector3(0.0, randf() * TAU, 0.0)
					n.mesh = _fx_mesh[randi() % _fx_mesh.size()] as Mesh
					n.material_override = _fx_lava
					e["tipo"] = "chiazza"
					e["t"] = 0.0
					e["dur"] = 2.4
					main.burst(Vector2(n.position.x, n.position.z) * 16.0, Color(1.0, 0.45, 0.1), 5, 30.0, 0.6)
			"chiazza":
				var r3 := float(e["r"])
				n.scale = Vector3(r3 * (1.2 + 1.3 * k), r3 * 0.35 * (1.0 - k) + 0.01, r3 * (1.2 + 1.3 * k))
				fine = k >= 1.0
		if fine:
			n.queue_free()
			_fx.remove_at(i)
		i -= 1


func _fx_libera() -> void:
	for e: Dictionary in _fx:
		if is_instance_valid(e["n"]):
			(e["n"] as Node).queue_free()
		if e.has("filo") and e["filo"] != null and is_instance_valid(e["filo"]):
			(e["filo"] as Node).queue_free()
	_fx.clear()
	_fx_bolla_t = 0.0
	_fx_onda_t = 0.0


## un volume irregolare a facce piatte: la sfera schiacciata e bitorzoluta; con "coda" > 0 e' una goccia con la coda verso il basso (-y)
func _fx_malla(seme: int, coda: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seme
	var lat := 7
	var lon := 11
	var ph := rng.randf() * 10.0
	var rows: Array = []
	for i in lat + 1:
		var a := PI * float(i) / lat - PI * 0.5
		var row: Array = []
		for j in lon:
			var b := TAU * float(j) / lon
			var u := Vector3(cos(a) * sin(b), sin(a), cos(a) * cos(b))
			var k := 1.0 + 0.28 * sin(b * 2.0 + ph) * cos(a * 1.5) + 0.2 * sin(b * 3.0 - ph * 2.0 + a * 2.0) + 0.14 * (rng.randf() - 0.5)
			var t := smoothstep(0.0, 1.0, -u.y)
			var p := Vector3(u.x * k * (1.0 - 0.5 * t * coda), u.y * k * (1.0 + 1.5 * t * coda), u.z * k * (1.0 - 0.5 * t * coda))
			row.append(p)
		rows.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in lat:
		for j in lon:
			var j2 := (j + 1) % lon
			var p00: Vector3 = rows[i][j]
			var p01: Vector3 = rows[i][j2]
			var p10: Vector3 = rows[i + 1][j]
			var p11: Vector3 = rows[i + 1][j2]
			for tri: Array in [[p00, p10, p11], [p00, p11, p01]]:
				for pt: Vector3 in tri:
					st.add_vertex(pt)
	st.generate_normals()
	return st.commit()
