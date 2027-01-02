class_name Sorpresa
extends Node3D
## UN evento a sorpresa in corso (lo sceglie Sorprese). Sta nel mondo 3D, dura poco e si toglie da solo. Mai una scritta che
## lo annuncia. Ogni evento ha _nasce_<tipo>() e _passo_<tipo>(dt). Le misure sono in celle (1 cella = 16 pixel).
## Gli SQUARCI aprono un buco nel presente: case basse, alberi ed erba li' dentro non si disegnano (w3d_squarcio in
## w3d.gdshader), i pezzi moderni spuntano a scatti dal centro verso fuori, e alla fine rientrano.

const M := preload("res://scripts/sorprese_modelli.gd")

var m
var sk: W3DSkin
var tipo := ""
var p := Vector2.ZERO            # il posto (celle)
var dir := Vector2.RIGHT         # il verso
var t := 0.0
var dur := 20.0
var finita := false
var mat: ShaderMaterial          # come mat_prop, ma non tagliato dallo squarcio
var volo: ShaderMaterial         # per cio' che sta in aria: non segue il terreno vertice per vertice
var raggio := 0.0                # squarcio: quanto si apre
var mezza := 0.0                 # squarcio a striscia: mezza larghezza (0 = tondo)
var aperto := 0.0
var radura := false              # gia' li' quando ci si arriva: niente apertura, si sgombra solo un poco di terreno
var pezzi: Array = []            # [nodo, quota, quando (0..1)]
var vista := false               # Kilgore ci e' arrivato vicino: solo allora un evento unico e' speso
var solidi: Array = []           # [centro, mezze misure] in celle: non ci si passa
var figure: Array = []           # {n, ap, q, v, ...}
var luci: Array = []             # [luce, posizione]
var stato := {}
var _attorno: Array = []
var _visti := 0
var rng := RandomNumberGenerator.new()


## i gruppi che attraversano: [da dove, fin dove (celle lungo il verso), mezza larghezza, raggio di chi cammina]
const IN_MARCIA := {"esercito": [-35.0, 30.0, 15.0, 0.35], "cervi": [-33.0, 50.0, 15.0, 0.55], "processione": [-19.0, 34.0, 13.0, 0.4],
	"fermo": [-4.0, 30.0, 12.0, 0.35]}
var rotta: Rotta = null          # la loro strada attorno agli ostacoli

var costo := 0      # microsecondi dell'ultimo passo (per la prova)


func avvia(main, quale: String, dove: Vector2, verso: Vector2) -> void:
	m = main
	sk = m.skin as W3DSkin
	tipo = quale
	p = dove
	dir = verso.normalized()
	rng.randomize()
	mat = sk.mat_prop.duplicate() as ShaderMaterial
	mat.set_shader_parameter("squarcio_fuori", 1.0)
	volo = mat.duplicate() as ShaderMaterial
	volo.set_shader_parameter("ground_follow", 0.0)
	volo.set_shader_parameter("hero_see", 0.0)
	for x: ShaderMaterial in [sk.mat_chr, sk.mat_stand]:
		if x != null:
			x.set_shader_parameter("squarcio_fuori", 1.0)
	sk.vp.add_child(self)
	call("_nasce_" + tipo)
	if IN_MARCIA.has(tipo) and not OS.get_cmdline_user_args().has("--senzarotta"):
		var z: Array = IN_MARCIA[tipo]
		rotta = Rotta.new(sk, p, -dir if tipo == "fermo" else dir, z[0], z[1], z[2], float(z[3]) + 0.12)      # un po' piu' larga di chi cammina: non si strofina sui massi


func _process(dt: float) -> void:
	if finita or m == null:
		return
	if not is_instance_valid(sk) or m.area != "world" or m.side_scroll_active or m.ufo != null:
		chiudi()
		return
	if m.state != "play":      # menu, dialoghi: il tempo dell'evento sta fermo
		return
	dt = minf(dt, 0.1)
	var c0 := Time.get_ticks_usec()
	if rotta != null and not rotta.pronta:      # sono ancora tutti fuori dallo schermo: prima si cerca la strada
		if rotta.avanza(4.0) and tipo != "fermo":
			if rotta.lunga + float(IN_MARCIA[tipo][0]) < 9.0:      # la strada finisce prima di passare di qui: sara' per un'altra volta
				finita = true
				Sorprese.finita(m, self)
				queue_free()
				return
			for f: Dictionary in figure:
				posa(f, rotta.r)
		if tipo != "fermo":      # lui compare dopo quattro secondi: la strada si cerca intanto
			costo = Time.get_ticks_usec() - c0
			return
	t += dt
	Ingombri.prepara(sk, p, 34.0)
	if radura:
		aperto = 1.0
		RenderingServer.global_shader_parameter_set("w3d_squarcio", Vector4(p.x, p.y, raggio, 0.0))
	elif raggio > 0.0:
		_squarcio()
	if not vista and p.distance_to(sk.pos) < 14.0:      # anche solo intravisto e' gia' successo: non deve tornare
		vista = true
		Sorprese.segna(m, tipo)
	call("_passo_" + tipo, dt)
	costo = Time.get_ticks_usec() - c0
	for f: Dictionary in figure:
		_metti_figura(f)
	for l: Array in luci:
		if is_instance_valid(l[0]):
			var q: Vector3 = l[1]
			(l[0] as Node3D).position = q + Vector3(0, sk.era80.world_lift(q), 0)
	if t < dur - 1.6 and p.distance_to(sk.pos) > 46.0:      # se ne va lontano: si richiude
		t = dur - 1.6
	if t >= dur:
		chiudi()


func chiudi() -> void:
	if finita:
		return
	finita = true
	if raggio > 0.0:
		RenderingServer.global_shader_parameter_set("w3d_squarcio", Vector4.ZERO)
		RenderingServer.global_shader_parameter_set("w3d_squarcio_via", Vector4.ZERO)
	if has_method("_fine_" + tipo):
		call("_fine_" + tipo)
	Sorprese.finita(m, self)
	queue_free()


# ------------------------------------------------------------------ attrezzi
func lato() -> Vector2:
	return Vector2(-dir.y, dir.x)


## da coordinate dell'evento (x lungo il verso, y di lato) a celle del mondo
func qui(q: Vector2) -> Vector2:
	return p + dir * q.x + lato() * q.y


## la rotazione che porta il +Z di un modello verso `v`
static func gira(v: Vector2) -> float:
	return atan2(v.x, v.y)


func pezzo(nome: String, q: Vector2, verso: Vector2, y := 0.0, quando := 0.0, materiale: ShaderMaterial = null) -> MeshInstance3D:
	return pezzo_di(M.maglia(nome, sk), q, verso, y, quando, materiale)


func pezzo_di(mesh: Mesh, q: Vector2, verso: Vector2, y := 0.0, quando := 0.0, materiale: ShaderMaterial = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = materiale if materiale != null else mat
	mi.extra_cull_margin = 60.0
	mi.position = Vector3(q.x, y, q.y)
	mi.rotation.y = gira(verso)
	add_child(mi)
	pezzi.append([mi, y, quando])
	return mi


func luce(at: Vector3, col: Color, forza: float, r: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = forza
	l.omni_range = r
	l.position = at
	add_child(l)
	luci.append([l, at])
	return l


func solido(q: Vector2, mezze: Vector2, verso := Vector2(0, 1)) -> void:
	solidi.append([q, sk.era80._aabb(gira(verso), mezze)])


## una figura del gioco (scenes/personaggi): sta sul terreno e guarda dove va
func figura(nome: String, q: Vector2, verso: Vector2, mossa := "cammina") -> Dictionary:
	var n := Node3D.new()
	n.add_child(sk.disegno_figura(nome))
	add_child(n)
	var f := {"n": n, "ap": n.find_child("Mosse", true, false) as AnimationPlayer, "q": q, "v": verso, "g": gira(-verso), "y": 0.0, "id": figure.size()}
	mossa_di(f, mossa)
	var ap: AnimationPlayer = f["ap"]
	if ap != null and ap.is_playing():
		ap.seek(rng.randf() * ap.current_animation_length, true)
	figure.append(f)
	_metti_figura(f)
	return f


## un passo verso `verso` girando attorno a case, alberi, oggetti e agli altri: prova prima dritto, poi sempre piu' di lato.
## Chi resta chiuso senza via d'uscita svanisce.
func cammina(f: Dictionary, verso: Vector2, vel: float, dt: float, r := 0.35) -> void:
	if f.has("andata"):
		return
	var q: Vector2 = f["q"]
	if not Ingombri.libero(sk, q, 0.15):      # il mondo gli e' arrivato attorno dopo (blocchi lontani): si sposta finche' non lo vede nessuno
		if q.distance_to(eroe()) > 15.0:
			posa(f, r)
		else:
			via_figura(f)
		return
	var via_nota: Array = f.get("strada", [])
	if not via_nota.is_empty():
		_conta(f, "uscita")      # e' in un vicolo cieco e sta seguendo la via d'uscita trovata
		var qui0: Vector2 = q.move_toward(via_nota[0], vel * dt)
		if qui0.distance_to(q) > 0.0001:
			f["v"] = (via_nota[0] as Vector2) - q
		f["q"] = qui0
		if qui0.distance_to(via_nota[0]) < 0.02:
			via_nota.pop_front()
		return
	var largo := Vector2.ZERO      # non si sale addosso agli altri
	for g: Dictionary in figure:
		if g != f and not g.has("andata") and (g["n"] as Node3D).visible:
			var via: Vector2 = q - (g["q"] as Vector2)
			var l := via.length()
			if l > 0.001 and l < r * 2.6:
				largo += via / l * (1.0 - l / (r * 2.6))
	var meta := (verso.normalized() + largo * 0.8).normalized()
	var guarda := clampf(vel * 0.32, 0.6, 2.6)
	if rotta != null and rotta.pronta:
		if (q - rotta.o).dot(rotta.ex) > rotta.lunga - 1.5 and q.distance_to(eroe()) > 11.0:      # arrivato in fondo
			via_figura(f, q.distance_to(eroe()) < 17.0)
			return
		var la := rotta.verso_da(q, verso, clampf(vel * 1.6, 7.0, 11.0))
		largo -= la * minf(largo.dot(la), 0.0)      # chi e' davanti sposta di lato, non ricaccia indietro
		meta = (la + largo * 0.6).normalized()
		guarda = 0.5
		for g: Dictionary in figure:      # nelle strettoie si da' la precedenza a chi e' davanti
			if g != f and not g.has("andata") and (g["n"] as Node3D).visible:
				var li: Vector2 = (g["q"] as Vector2) - q
				if li.length() < r * 2.2 and li.dot(la) > 0.75 * li.length():
					vel *= 0.6
					_conta(f, "precedenza")
					break
	var mano: float = f.get("mano", 1.0 if int(f["id"]) % 2 else -1.0)
	for i in 13:
		var a := 0.30 * ceilf(i / 2.0) * (mano if i % 2 else -mano)
		var v := meta.rotated(a)
		var buona := Ingombri.libero(sk, q + v * vel * dt, r)
		for k: float in [0.5, 1.0]:
			buona = buona and Ingombri.libero(sk, q + v * guarda * k, r)
		if buona:
			if i > 0:
				f["mano"] = signf(a)      # finche' gira attorno a una cosa resta dalla stessa parte
			f["q"] = q + v * vel * dt
			f["v"] = (f["v"] as Vector2).normalized().slerp(v, minf(dt * 9.0, 1.0)) if (f["v"] as Vector2).dot(v) > -0.9 * (f["v"] as Vector2).length() else v
			f["chiuso"] = 0.0
			return
	_conta(f, "chiuso")
	f["mano"] = -mano
	f["chiuso"] = float(f.get("chiuso", 0.0)) + dt
	if float(f["chiuso"]) > 0.25:
		f["chiuso"] = 0.0
		f["strada"] = Ingombri.uscita(sk, q, verso, r)
		if (f["strada"] as Array).is_empty():
			via_figura(f)


## per la prova: che cosa ha rallentato qualcuno
func _conta(f: Dictionary, che: String) -> void:
	if m.debug_prova:
		f["perche"] = f.get("perche", {})
		f["perche"][che] = int(f["perche"].get(che, 0)) + 1


## toglie chi nascerebbe dentro qualcosa, o lo sposta nel posto libero li' accanto
func posa(f: Dictionary, r := 0.35) -> bool:
	var q := Vector2.INF
	if rotta != null and rotta.pronta:      # dove nasce deve esserci una strada, non una sacca fra i tronchi
		q = rotta.posto(f["q"], 9.0, figure.filter(func(g: Dictionary) -> bool: return g != f and not g.has("andata")).map(func(g: Dictionary) -> Vector2: return g["q"]), r * 2.2)
	if q == Vector2.INF:
		q = Ingombri.vicino(sk, f["q"], r, 3.0)
	if q == Vector2.INF:
		via_figura(f, false)
		return false
	f["q"] = q
	_metti_figura(f)
	return true


## quanto deve stare in alto chi vola con la pancia a `sotto` celle dalla sua quota
func quota_volo(q: Vector2, r: float, sotto: float) -> float:
	return sk.elev_at(q.x, q.y) + Ingombri.alto(sk, q, r) + sotto


func mossa_di(f: Dictionary, mossa: String) -> void:
	var ap: AnimationPlayer = f["ap"]
	if ap != null and ap.has_animation(mossa) and ap.current_animation != mossa:
		ap.play(mossa)


func _metti_figura(f: Dictionary) -> void:
	if not is_instance_valid(f["n"]):
		return
	var n := f["n"] as Node3D
	var q: Vector2 = f["q"]
	n.position = Vector3(q.x, sk._disegno_y(q.x, q.y) + float(f["y"]), q.y)
	f["g"] = lerp_angle(float(f["g"]), gira(-(f["v"] as Vector2)), 0.12)
	n.rotation.y = f["g"]


func via_figura(f: Dictionary, fumo := true) -> void:
	if is_instance_valid(f["n"]):
		(f["n"] as Node).queue_free()
	if fumo:
		m.burst((f["q"] as Vector2) * 16.0, Color(0.20, 0.19, 0.22), 9, 26.0, 0.7)
	f["andata"] = true


## chi si trova addosso a qualcosa che corre: i nemici volano via, Kilgore si fa male
func travolge(q: Vector2, r: float, verso: Vector2, forza: float) -> void:
	if Engine.get_process_frames() > _visti:      # i nemici del mondo sono centinaia: si cercano una volta ogni tanto, solo qui attorno
		_visti = Engine.get_process_frames() + 8
		_attorno = m.enemies.filter(func(e): return is_instance_valid(e) and (e.position / 16.0).distance_to(p) < 45.0)
	for e in _attorno:
		if is_instance_valid(e) and not e.dying and (e.position / 16.0).distance_to(q) < r + 0.4:
			e.hurt(maxf(30.0, e.max_hp * (0.25 if e.is_boss else 1.2)), verso, 420.0, true)
			_morte(e)
	if (m.player.position / 16.0).distance_to(q) < r and m.player.inv <= 0.0:
		m.player.hurt(m.player.max_hp * forza, verso)
		m.player.kb = verso * 260.0
		m.shake(3.0)


func _morte(e) -> void:
	if e.hp <= 0.0 and not e.dying:
		e.dying = true
		m.enemy_died(e)


func esplode(q: Vector2, r: float) -> void:
	Sorprese.esplode(m, q * 16.0, r * 16.0)


func eroe() -> Vector2:
	return m.player.position / 16.0


# ------------------------------------------------------------------ lo squarcio
func _squarcio() -> void:
	var a := clampf(t / 1.7, 0.0, 1.0)
	var b := clampf((dur - t) / 1.7, 0.0, 1.0)
	aperto = minf(a, b)
	aperto = aperto * aperto * (3.0 - 2.0 * aperto)
	RenderingServer.global_shader_parameter_set("w3d_squarcio", Vector4(p.x, p.y, raggio * aperto, 0.0))
	RenderingServer.global_shader_parameter_set("w3d_squarcio_via", Vector4(dir.x, dir.y, mezza * minf(aperto * 3.0, 1.0), 0.0))
	for z: Array in pezzi:
		if not is_instance_valid(z[0]) or float(z[2]) < 0.0:
			continue
		var n := z[0] as Node3D
		var su := clampf((aperto - float(z[2])) / 0.12, 0.0, 1.0)
		n.visible = su > 0.0
		if su < 1.0 or absf(n.position.y - float(z[1])) > 0.001:
			var alto := ((n as MeshInstance3D).mesh.get_aabb().size.y + 0.4) if n is MeshInstance3D else 3.0
			n.position.y = float(z[1]) - (1.0 - floorf(su * 5.0) / 5.0) * alto
	if t < 0.12 and not stato.has("rombo"):
		stato["rombo"] = true
		m.snd2("squarcio_apre", "time_open")
		m.shake(2.2)
	if t > dur - 1.7 and not stato.has("chiude"):
		stato["chiude"] = true
		m.snd2("squarcio_chiude", "time_suck")
		m.shake(1.6)


# ------------------------------------------------------------------ squarcio: l'autostrada
func _nasce_autostrada() -> void:
	dur = 34.0
	raggio = 27.0
	mezza = 5.8
	pezzo_di(M.strada(54.0, 9.0), p, lato(), 0.0, 0.0)
	pezzi[0][0].rotation.y = -dir.angle()
	for i in range(-8, 9):
		for e: float in [-1.0, 1.0]:
			if absi(i) == 8 and e > 0:
				continue
			var q := qui(Vector2(i * 3.3, e * 5.0))
			var r := pezzo_di(DerbyModelli.maglia("rail"), q, lato() * e, 0.0, absf(i) / 9.0 * 0.8)
			r.scale.y = 0.62      # il cemento sotto il guardrail resta sepolto
	for i in range(-2, 3):
		var e := 1.0 if i % 2 == 0 else -1.0
		var q := qui(Vector2(i * 9.5, e * 5.4))
		pezzo_di(DerbyModelli.maglia("lampione"), q, lato() * e, 0.0, 0.1 + absf(i) * 0.3)
		solido(q, Vector2(0.25, 0.25))
		var sotto := qui(Vector2(i * 9.5, e * 3.6))
		luce(Vector3(sotto.x, 5.6, sotto.y), Color(0.95, 0.78, 0.52), 1.5, 9.0)
	stato["prossima"] = 1.4
	stato["auto"] = []


func _passo_autostrada(dt: float) -> void:
	_traffico(dt, [[-3.3, 1.0], [-1.25, 1.0], [1.25, -1.0], [3.3, -1.0]], 25.0, 0.35, 1.15)


## auto che passano: corsie = [spostamento di lato, senso]
func _traffico(dt: float, corsie: Array, fin: float, ogni0: float, ogni1: float, verso := Vector2.ZERO) -> void:
	var d := dir if verso == Vector2.ZERO else verso
	var l := Vector2(-d.y, d.x)
	stato["prossima"] = float(stato["prossima"]) - dt
	if float(stato["prossima"]) <= 0.0 and t < dur - 4.0 and not stato.get("ferme", false):
		stato["prossima"] = rng.randf_range(ogni0, ogni1)
		var c: Array = corsie[rng.randi() % corsie.size()]
		var tipi := ["auto0", "auto1", "auto2", "auto3", "auto0", "auto2", "camion", "moto"]
		var nome: String = tipi[rng.randi() % tipi.size()]
		var n := pezzo(nome, p, d * float(c[1]), 0.18, -1.0)
		n.visible = false
		var rec := {"n": n, "s": -fin, "c": c, "h": 3.4 if nome == "camion" else 2.3, "v": rng.randf_range(15.0, 22.0), "r": 1.9 if nome == "camion" else (0.8 if nome == "moto" else 1.35)}
		if (stato["auto"] as Array).filter(func(x): return x.get("l") != null).size() < 4:
			var f := OmniLight3D.new()
			f.light_color = Color(1.0, 0.92, 0.74)
			f.light_energy = 2.2
			f.omni_range = 6.5
			f.position = Vector3(0, 1.1, 4.4)
			n.add_child(f)
			rec["l"] = f
		(stato["auto"] as Array).append(rec)
	for a: Dictionary in (stato["auto"] as Array).duplicate():
		var s0: float = a["s"]
		for b: Dictionary in stato["auto"]:      # chi raggiunge un altro sulla sua corsia gli resta dietro
			if b != a and b["c"] == a["c"] and float(b["s"]) > s0 and float(b["s"]) - s0 < float(a["h"]) + float(b["h"]) + 2.0:
				a["v"] = minf(float(a["v"]), float(b["v"]) - 0.3)
		a["s"] = s0 + float(a["v"]) * dt
		var c: Array = a["c"]
		var q := p + d * float(a["s"]) * float(c[1]) + l * float(c[0])
		var n := a["n"] as Node3D
		n.visible = absf(float(a["s"])) < minf(fin, raggio * aperto - float(a["h"]))      # mai oltre il bordo dello squarcio: di la' c'e' il paese
		n.position = Vector3(q.x, 0.18, q.y)
		if a.get("l") != null:      # la luce non passa dallo shader: la quota del terreno si aggiunge qui
			(a["l"] as Node3D).position.y = 1.1 + sk.era80.world_lift(n.position)
		if s0 < 0.0 and float(a["s"]) >= 0.0 and q.distance_to(eroe()) < 14.0:
			m.snd2("auto_passa", "swing")
		if n.visible:
			travolge(q, float(a["r"]), d * float(c[1]), 0.22)
		if float(a["s"]) > fin:
			n.queue_free()
			(stato["auto"] as Array).erase(a)
			pezzi = pezzi.filter(func(z): return z[0] != n)


func _fine_autostrada() -> void:
	FuturoMondo.lascia(m, "lampione", qui(Vector2(9.5, 5.4)))
	if rng.randf() < 0.6:
		FuturoMondo.lascia(m, "auto_morta", qui(Vector2(-8.0, 4.0)))


# ------------------------------------------------------------------ squarcio: l'incrocio col semaforo
func _nasce_incrocio() -> void:
	dur = 44.0
	raggio = 16.0
	var a := pezzo_di(M.strada(30.0, 6.0), p, dir, 0.0, 0.0)
	a.rotation.y = -dir.angle()
	var b := pezzo_di(M.strada(30.0, 6.0, false), p, dir, 0.012, 0.0)
	b.rotation.y = -lato().angle()
	for s in 4:
		var d := dir.rotated(s * PI * 0.5)
		var l := Vector2(-d.y, d.x)
		var strisce := W3DBuilder.new()
		for i in 6:
			M._riga(strisce, -0.75, -2.3 + i * 0.92, 1.5, 0.46, Color(0.36, 0.35, 0.31))
		var z := pezzo_di(strisce.mesh(), p + d * 4.3, d, 0.03, 0.1)
		z.rotation.y = -d.angle()
		var q := p + d * 3.8 + l * 3.8
		pezzo("semaforo", q, d, 0.0, 0.2)
		solido(q, Vector2(0.3, 0.3))
		stato["r%d" % s] = pezzo("semaforo_rosso", q, d, 0.0, -1.0)
		stato["v%d" % s] = pezzo("semaforo_verde", q, d, 0.0, -1.0)
		stato["l%d" % s] = luce(Vector3(q.x + d.x, 2.9, q.y + d.y), Color(1, 0.1, 0.07), 1.3, 5.5)
	stato["prossima"] = 1.0
	stato["auto"] = []


## col rosso i nemici si fermano (nessuno sa perche'); intanto passano le macchine
func _passo_incrocio(dt: float) -> void:
	var rosso := fposmod(t, 9.0) < 5.0
	if rosso != bool(stato.get("rosso", not rosso)):
		m.snd2("semaforo", "cock")
	stato["rosso"] = rosso
	for s in 4:
		(stato["r%d" % s] as Node3D).visible = rosso and aperto > 0.5
		(stato["v%d" % s] as Node3D).visible = not rosso and aperto > 0.5
		(stato["l%d" % s] as OmniLight3D).light_color = Color(1.0, 0.10, 0.07) if rosso else Color(0.12, 0.85, 0.42)
		(stato["l%d" % s] as OmniLight3D).light_energy = 1.3 * aperto
	stato["ferme"] = not rosso
	_traffico(dt, [[-1.5, 1.0], [1.5, -1.0]], 13.0, 0.7, 1.5)
	if rosso and aperto > 0.8:
		for e in m.enemies:
			if is_instance_valid(e) and not e.is_boss and (e.position / 16.0).distance_to(p) < raggio:
				e.stun = maxf(e.stun, 0.15)


func _fine_incrocio() -> void:
	FuturoMondo.lascia(m, "semaforo", qui(Vector2(3.8, 3.8)))


# ------------------------------------------------------------------ squarcio: il palazzo
func _nasce_palazzo() -> void:
	dur = 38.0
	raggio = 10.5
	var asf := pezzo_di(M.strada(16.0, 14.0, false, 9), p, Vector2(0, 1), 0.0, 0.0)
	asf.rotation.y = 0.0
	pezzo("palazzo", p - Vector2(0, 1.2), Vector2(0, 1), 0.0, 0.15)
	solido(p - Vector2(0, 1.2), Vector2(4.6, 3.6))
	pezzo("auto1", p + Vector2(-4.6, 4.4), Vector2(1, 0.12), 0.18, 0.3)
	solido(p + Vector2(-4.6, 4.4), Vector2(2.0, 1.0))
	pezzo("distributori", p + Vector2(4.4, 3.2), Vector2(0, 1), 0.16, 0.35)
	solido(p + Vector2(4.4, 3.2), Vector2(1.3, 0.5))
	luce(Vector3(p.x, 2.6, p.y + 4.0), Color(0.95, 0.74, 0.42), 1.9, 8.0)
	luce(Vector3(p.x + 4.4, 1.6, p.y + 4.4), Color(0.7, 0.85, 0.9), 1.2, 5.0)


func _passo_palazzo(_dt: float) -> void:
	if t > 14.0 and not stato.has("chi"):      # qualcuno esce dal portone, guarda, rientra
		stato["chi"] = figura("contadina", p + Vector2(0, 2.8), Vector2(0, 1))
	if stato.has("chi"):
		var f: Dictionary = stato["chi"]
		var k := t - 14.0
		if k < 1.4:
			f["q"] = (p + Vector2(0, 2.8)).lerp(p + Vector2(0, 4.4), k / 1.4)
		elif k < 8.0:
			f["v"] = eroe() - (f["q"] as Vector2)
			mossa_di(f, "fermo")
		elif k < 9.6:
			f["v"] = Vector2(0, -1)
			mossa_di(f, "cammina")
			f["q"] = (p + Vector2(0, 4.4)).lerp(p + Vector2(0, 2.6), (k - 8.0) / 1.6)
		elif not f.has("andata"):
			via_figura(f, false)
			m.snd("porta_chiude")
	(luci[0][0] as OmniLight3D).light_energy = 1.9 * aperto * (0.25 if fposmod(t * 1.3, 7.0) < 0.12 else 1.0)


func _fine_palazzo() -> void:
	FuturoMondo.lascia(m, "distributori", p + Vector2(4.4, 3.2))
	FuturoMondo.lascia(m, "antenna", p + Vector2(-2.0, -1.0))


# ------------------------------------------------------------------ squarcio: il distributore (le pompe scoppiano)
func _nasce_benzinaio() -> void:
	dur = 48.0
	raggio = 11.0
	pezzo_di(M.strada(18.0, 14.0, false, 5), p, Vector2(0, 1), 0.0, 0.0).rotation.y = 0.0
	pezzo("tettoia", p + Vector2(0, 1.2), Vector2(0, 1), 0.0, 0.2)
	pezzo("negozio", p + Vector2(0, -4.6), Vector2(0, 1), 0.0, 0.3)
	solido(p + Vector2(0, -4.6), Vector2(2.9, 1.7))
	for x: float in [-1.7, 1.7]:
		pezzo("pompa", p + Vector2(x, 1.2), Vector2(0, 1), 0.36, 0.25)
		solido(p + Vector2(x, 1.2), Vector2(0.5, 0.4))
		for z: float in [-1.7, 1.7]:
			solido(p + Vector2(x * 2.0, 1.2 + z), Vector2(0.2, 0.2))
	pezzo("auto2", p + Vector2(-0.5, 3.0), Vector2(1, 0), 0.18, 0.4)      # fra i pilastri, davanti alle pompe
	solido(p + Vector2(-0.5, 3.0), Vector2(2.2, 0.95))
	pezzo("insegna_2", p + Vector2(6.4, 3.8), Vector2(0, 1), 0.0, 0.5)
	luce(Vector3(p.x, 3.0, p.y + 1.4), Color(0.70, 0.84, 0.88), 2.0, 8.5)
	luce(Vector3(p.x, 2.0, p.y - 2.2), Color(0.95, 0.74, 0.42), 1.2, 6.0)
	stato["arma"] = false


func _passo_benzinaio(dt: float) -> void:
	if aperto > 0.95 and not stato["arma"]:
		stato["arma"] = true
		Sorprese.lascia_arma(m, (p + Vector2(4.2, 4.0)) * 16.0)
	if stato.has("scoppio"):
		stato["scoppio"] = float(stato["scoppio"]) - dt
		if float(stato["scoppio"]) <= 0.0 and int(stato["botti"]) > 0:
			stato["botti"] = int(stato["botti"]) - 1
			stato["scoppio"] = rng.randf_range(0.18, 0.42)
			esplode(p + Vector2(rng.randf_range(-3.6, 3.6), rng.randf_range(-1.0, 3.2)), 3.4)
			if int(stato["botti"]) == 0:
				for z: Array in pezzi:
					if z[0] is MeshInstance3D and (z[0] as MeshInstance3D).mesh in [M.maglia("pompa"), M.maglia("tettoia"), M.maglia("auto2", sk)]:
						(z[0] as MeshInstance3D).mesh = DerbyModelli.relitto((z[0] as MeshInstance3D).mesh, "benz%d" % (z[0] as Node).get_instance_id())
				for l: Array in luci:
					(l[0] as OmniLight3D).light_color = Color(1.0, 0.45, 0.14)
				t = maxf(t, dur - 12.0)
		return
	if aperto < 0.9:
		return
	# un colpo, una magia o un fuoco accanto alle pompe
	var q := p + Vector2(0, 1.2)
	var via: bool = m.player.atk_t > 0.0 and eroe().distance_to(q) < 2.9
	for z in Reazioni.zone(m):
		via = via or (z.tipo in ["fuoco", "elettricita", "scossa"] and z.position.distance_to(q * 16.0) < z.radius + 28.0)
	for f in m.fx.get_children():
		via = via or (f is Projectile and f.position.distance_to(q * 16.0) < 34.0)
	if via:
		stato["scoppio"] = 0.9
		stato["botti"] = 7
		m.snd("alarm")


func _fine_benzinaio() -> void:
	FuturoMondo.lascia(m, "pompa" if not stato.has("scoppio") else "auto_morta", p + Vector2(1.7, 1.2))


# ------------------------------------------------------------------ squarcio: il treno senza binari
func _nasce_treno() -> void:
	dur = 9.5
	mezza = 2.3
	raggio = 34.0
	stato["s"] = -86.0
	stato["v"] = []
	for i in 7:
		var n := pezzo("locomotiva" if i == 0 else "vagone", p, dir, 0.05, -1.0)
		(stato["v"] as Array).append(n)
	var f := luce(Vector3(p.x, 2.0, p.y), Color(1.0, 0.90, 0.68), 4.0, 14.0)
	stato["f"] = f
	for i in 2:
		luce(Vector3(p.x, 2.0, p.y), Color(0.95, 0.72, 0.38), 1.6, 7.0)
	m.snd2("treno_arriva", "rumble")


func _passo_treno(dt: float) -> void:
	stato["s"] = float(stato["s"]) + 25.0 * dt
	var s: float = stato["s"]
	m.shake(clampf(2.4 - absf(s - 28.0) * 0.03, 0.0, 1.6))
	for i in 7:
		var n := (stato["v"] as Array)[i] as Node3D
		var q := p + dir * (s - i * 8.9)
		n.position = Vector3(q.x, 0.05, q.y)
		n.visible = absf(s - i * 8.9) < raggio * aperto - 4.5
		if n.visible:
			for k: float in [-2.8, 0.0, 2.8]:
				travolge(q + dir * k, 1.7, (dir + lato() * (1.0 if (eroe() - q).dot(lato()) > 0 else -1.0)).normalized(), 0.35)
	var qf := p + dir * (s + 8.0)
	luci[0][1] = Vector3(qf.x, 2.0, qf.y)
	for i in 2:
		var qv := p + dir * (s - 16.0 - i * 22.0)
		luci[i + 1][1] = Vector3(qv.x, 2.2, qv.y)
	if fposmod(t, 0.22) < dt and absf(s) < 34.0:
		m.burst((p + dir * (s - rng.randf_range(0.0, 40.0)) + lato() * 1.0) * 16.0, Color(1.0, 0.62, 0.22), 4, 60.0, 0.3)
	if s > -34.0 and not stato.has("tromba"):
		stato["tromba"] = true
		m.snd2("treno_tromba", "roar")


func _fine_treno() -> void:
	pass


# ------------------------------------------------------------------ squarcio: la giostra
func _nasce_giostra() -> void:
	dur = 42.0
	raggio = 6.6
	var perno := Node3D.new()
	add_child(perno)
	perno.position = Vector3(p.x, 0, p.y)
	stato["perno"] = perno
	pezzo("base_giostra", p, Vector2(0, 1), 0.0, 0.1)
	stato["tenda"] = pezzo("tenda_giostra", p, Vector2(0, 1), 0.0, 0.3)
	stato["cavalli"] = []
	for i in 8:
		(stato["cavalli"] as Array).append(pezzo("cavallo", p, Vector2(0, 1), 0.4, 0.25))
	for h: Vector2 in [Vector2(4.1, 1.8), Vector2(1.8, 4.1), Vector2(3.1, 3.1)]:      # nessuno passa in mezzo ai cavalli
		solido(p, h)
	stato["b"] = figura("bambino", p, Vector2(0, 1), "fermo")      # uno solo ha un cavaliere, e gira guardando sempre te
	luce(Vector3(p.x, 3.0, p.y), Color(0.95, 0.70, 0.36), 2.4, 9.0)
	stato["g"] = 0.0
	m.snd2("giostra", "wiwando")


func _passo_giostra(dt: float) -> void:
	var v := 0.75 * smoothstep(1.0, 6.0, t) * (1.0 - smoothstep(dur - 7.0, dur - 2.0, t))
	stato["g"] = float(stato["g"]) + v * dt
	(stato["tenda"] as Node3D).rotation.y = stato["g"]
	for i in 8:
		var a := float(stato["g"]) + TAU * i / 8.0
		var q := p + Vector2(sin(a), cos(a)) * 3.05
		var n := (stato["cavalli"] as Array)[i] as Node3D
		var su := 0.32 * sin(float(stato["g"]) * 4.0 + i * 1.7)
		n.position = Vector3(q.x, n.position.y, q.y)
		pezzi[2 + i][1] = 0.25 + su
		n.rotation.y = a + PI * 0.5
		if i == 0:
			var f: Dictionary = stato["b"]
			f["q"] = q
			f["y"] = 1.35 + su
			f["v"] = eroe() - q
			(f["n"] as Node3D).visible = aperto > 0.95 and t < dur - 9.0
	(luci[0][0] as OmniLight3D).light_energy = 2.4 * aperto


func _fine_giostra() -> void:
	FuturoMondo.lascia(m, "cavallo", p)


# ------------------------------------------------------------------ squarcio: la piscina accesa
func _nasce_piscina() -> void:
	dur = 40.0
	raggio = 8.0
	pezzo("piscina", p, Vector2(0, 1), 0.0, 0.05)
	luce(Vector3(p.x - 2.0, 1.4, p.y), Color(0.16, 0.72, 0.76), 2.0, 7.0)
	luce(Vector3(p.x + 2.4, 1.4, p.y), Color(0.16, 0.72, 0.76), 2.0, 7.0)
	var f := figura("eroe", p + Vector2(0.4, 0.3), Vector2(1, 0.3), "fermo")      # chi galleggia a faccia in giu' ha il tuo mantello
	var fig := (f["n"] as Node3D).get_child(0) as Node3D
	fig.rotation.x = PI * 0.5
	fig.position.y = 0.42
	(f["ap"] as AnimationPlayer).pause()
	stato["f"] = f


func _passo_piscina(dt: float) -> void:
	var f: Dictionary = stato["f"]
	(f["n"] as Node3D).visible = aperto > 0.6
	f["q"] = p + Vector2(0.4 + sin(t * 0.23) * 1.2, 0.3 + sin(t * 0.31) * 0.6)
	f["v"] = (f["v"] as Vector2).rotated(dt * 0.10)
	for i in 2:
		(luci[i][0] as OmniLight3D).light_energy = aperto * (2.0 + 0.35 * sin(t * 2.3 + i * 2.0))


func _fine_piscina() -> void:
	pass


# ------------------------------------------------------------------ nel cielo: l'aereo, l'elicottero
func _nasce_aereo() -> void:
	dur = 11.0
	stato["n"] = pezzo("aereo", p, dir, 12.0, 0.0, volo)
	stato["l"] = luce(Vector3(p.x, 9.0, p.y), Color(0.85, 0.88, 1.0), 0.0, 16.0)
	m.snd2("aereo_passa", "rumble")


func _passo_aereo(_dt: float) -> void:
	var s := (t - dur * 0.5) * 13.0
	var q := p + dir * s
	var n := stato["n"] as Node3D
	if not stato.has("su"):      # una quota sola per tutto il passaggio, sopra il tetto piu' alto della rotta: a rincorrere i tetti saliva a scatti
		var su := 10.5 + sk.elev_at(p.x, p.y)
		for a in range(-36, 37, 6):
			for b: float in [-9.0, -3.0, 3.0, 9.0]:
				su = maxf(su, quota_volo(p + dir * a + lato() * b, 3.0, 3.6))
		stato["su"] = su
	n.position = Vector3(q.x, float(stato["su"]) + s * s * 0.0004, q.y)
	n.rotation.z = sin(t * 0.9) * 0.05
	m.shake(clampf(2.2 - absf(s) * 0.05, 0.0, 1.5))
	var lamp := fposmod(t, 1.1) < 0.09
	(stato["l"] as OmniLight3D).light_energy = 3.2 if lamp else 0.0
	luci[0][1] = Vector3(q.x, 7.5, q.y)
	if absf(s) < 18.0 and fposmod(t, 0.3) < 0.03:      # l'aria che sposta
		m.burst(q * 16.0 + Vector2(rng.randf_range(-90, 90), rng.randf_range(-60, 60)), Color(0.16, 0.15, 0.12), 6, 70.0, 0.6)


func _nasce_elicottero() -> void:
	dur = 26.0
	stato["n"] = pezzo("elicottero", p, dir, 10.0, 0.0, volo)
	stato["r"] = pezzo("rotore", p, dir, 11.7, 0.0, volo)
	var s := SpotLight3D.new()
	s.light_color = Color(0.86, 0.92, 1.0)
	s.light_energy = 26.0
	s.spot_range = 26.0
	s.spot_angle = 13.0
	s.spot_attenuation = 0.7
	s.shadow_enabled = true
	add_child(s)
	stato["s"] = s
	stato["q"] = p - dir * 34.0
	stato["mira"] = eroe() + Vector2(6, -3)
	m.snd2("elicottero", "searchlight")


## il faro cerca, trova Kilgore, lo tiene un poco, poi si spegne: i nemici illuminati scappano accecati
func _passo_elicottero(dt: float) -> void:
	var q: Vector2 = stato["q"]
	var meta := eroe() + Vector2(cos(t * 0.45), sin(t * 0.45)) * 7.0 if t < dur - 6.0 else q + dir * 30.0
	q = q.move_toward(meta, dt * clampf(q.distance_to(meta) * 1.1, 3.0, 11.0))
	var v := q - (stato["q"] as Vector2)
	stato["q"] = q
	var su := maxf(9.5 + sk.elev_at(q.x, q.y), maxf(quota_volo(q, 4.6, 2.0), quota_volo(q + v.normalized() * 4.0, 4.6, 2.0)))
	stato["su"] = move_toward(float(stato.get("su", su)), su, dt * 7.0)
	var y := float(stato["su"]) + sin(t * 1.7) * 0.25
	var n := stato["n"] as Node3D
	n.position = Vector3(q.x, y, q.y)
	if v.length() > 0.005:
		n.rotation.y = lerp_angle(n.rotation.y, gira(v), minf(dt * 2.0, 1.0))
	n.rotation.x = 0.14
	var r := stato["r"] as Node3D
	r.position = n.position + Vector3(0, 1.7, 0)
	r.rotation.y += dt * 23.0
	var cerca: Vector2 = eroe() + (Vector2(sin(t * 1.1) * 7.0, cos(t * 0.8) * 5.0) if t < 9.0 else Vector2(sin(t * 3.0), cos(t * 2.3)) * 0.25)
	stato["mira"] = (stato["mira"] as Vector2).lerp(cerca, minf(dt * 2.6, 1.0))
	var a: Vector2 = stato["mira"]
	var s := stato["s"] as SpotLight3D
	s.position = Vector3(q.x, sk._disegno_y(q.x, q.y) + 8.6, q.y)
	s.look_at(Vector3(a.x, sk._disegno_y(a.x, a.y), a.y), Vector3.UP if absf(a.distance_to(q)) > 0.4 else Vector3.RIGHT)
	s.light_energy = 44.0 * smoothstep(1.0, 2.0, t) * (1.0 if t < dur - 7.0 else 0.0)
	for e in m.enemies:
		if is_instance_valid(e) and not e.is_boss and s.light_energy > 1.0 and (e.position / 16.0).distance_to(a) < 2.2:
			e.stun = maxf(e.stun, 0.25)


# ------------------------------------------------------------------ unici: la tomba col tuo nome
func _nasce_tomba() -> void:
	dur = 120.0
	radura = true
	raggio = 3.0
	var o := W3DBuilder.new()
	OggettiScene.metti_variante(o, "tomba_aperta", 1, Transform3D(Basis.IDENTITY.scaled(Vector3(1.35, 1.0, 1.25)), Vector3.ZERO))
	pezzo_di(o.mesh(), p, Vector2(0, 1))
	var l := W3DBuilder.new()
	OggettiScene.metti_variante(l, "lapide", 1, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.5), Vector3(0, 0, -2.1)))
	pezzo_di(l.mesh(), p, Vector2(0, 1))
	solido(p + Vector2(0, -2.1), Vector2(0.8, 0.35))
	solido(p, Vector2(0.75, 1.15))
	for i in 5:
		var q := p + Vector2.from_angle(TAU * i / 5.0 + 0.3) * 1.9
		pezzo("cero", q, Vector2(0, 1), 0.0)
	luce(Vector3(p.x, 1.1, p.y), Color(1.0, 0.62, 0.28), 1.5, 5.5)


func _passo_tomba(_dt: float) -> void:
	(luci[0][0] as OmniLight3D).light_energy = 1.4 + 0.25 * sin(t * 9.0) * sin(t * 5.3)
	var d := eroe().distance_to(p)
	if d < 3.4 and not stato.has("letta"):
		stato["letta"] = true
		m.snd2("tomba_nome", "campana")
		m.say("KILGORE. LA TERRA E' FRESCA. LA DATA E' DI DOMANI.")
		m.msg_t = 6.0
		Journal.note(m, "UNA TOMBA FRESCA", "SULLA PIETRA C'E' IL MIO NOME. DENTRO C'ERO GIA' IO.")


# ------------------------------------------------------------------ unici: il minuto in cui si muove solo Kilgore
func _nasce_fermo() -> void:
	dur = 24.0
	stato["f"] = figura("signore", p, -dir)
	posa(stato["f"])
	(stato["f"]["n"] as Node3D).visible = false
	stato["goccia"] = []
	m.snd2("tempo_si_ferma", "time_suck")
	_velo_fermo()
	# le cose sospese a mezz'aria: foglie, cenere, sassi
	var o := W3DBuilder.new()
	for i in 170:
		var q := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 19.0
		var c := [Color(0.24, 0.20, 0.13), Color(0.20, 0.20, 0.21), Color(0.13, 0.12, 0.11)][i % 3] as Color
		o.box(Transform3D(Basis.from_euler(Vector3(rng.randf() * 6.0, rng.randf() * 6.0, 0)), Vector3(q.x, rng.randf_range(0.5, 3.4), q.y)), Vector3(0.30, 0.05, 0.19) if i % 3 == 0 else Vector3.ONE * rng.randf_range(0.08, 0.18), c, 0.0, 8)
	stato["polvere"] = pezzo_di(o.mesh(), eroe(), Vector2(0, 1), 0.0)


func _passo_fermo(_dt: float) -> void:
	(stato["bn"] as ShaderMaterial).set_shader_parameter("bn", minf(clampf(t / 0.5, 0.0, 1.0), clampf((dur - t) / 0.4, 0.0, 1.0)))
	for e in m.enemies:
		if is_instance_valid(e) and (e.position / 16.0).distance_to(eroe()) < 40.0:
			e.stun = maxf(e.stun, 0.2)
	for id in sk.dyn:      # anche i gesti si fermano a meta'
		var ap = sk.dyn[id].get("ap")
		if ap is AnimationPlayer and is_instance_valid(ap) and not (sk.dyn[id]["node"] as Node).is_ancestor_of(m.player):
			(ap as AnimationPlayer).speed_scale = 0.0
	var mio = sk.dyn.get(m.player.get_instance_id(), {})
	if mio is Dictionary and mio.get("ap") is AnimationPlayer:
		(mio["ap"] as AnimationPlayer).speed_scale = 1.0
	var f: Dictionary = stato["f"]
	if f.has("andata"):
		return
	(f["n"] as Node3D).visible = t > 4.0
	var k := t - 4.0
	if k < 0.0:
		return
	if k < 6.5:
		cammina(f, -dir, 1.5, _dt)
	elif k < 13.0:      # si ferma e guarda chi non dovrebbe muoversi
		mossa_di(f, "fermo")
		f["v"] = eroe() - (f["q"] as Vector2)
	else:
		mossa_di(f, "cammina")
		cammina(f, -dir, 1.5, _dt)


func _fine_fermo() -> void:
	for id in sk.dyn:
		var ap = sk.dyn[id].get("ap")
		if ap is AnimationPlayer and is_instance_valid(ap):
			(ap as AnimationPlayer).speed_scale = 1.0
	m.snd("time_open")
	m.shake(2.0)


func _velo_fermo() -> void:
	var velo := CanvasLayer.new()      # il colore se ne va col tempo
	velo.layer = 1
	add_child(velo)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bn := ShaderMaterial.new()
	bn.shader = load("res://shaders/bn_neon.gdshader")
	bn.set_shader_parameter("chiaro", 1.12)
	bn.set_shader_parameter("contrasto", 1.05)
	bn.set_shader_parameter("bn", 0.0)
	r.material = bn
	velo.add_child(r)
	stato["bn"] = bn


# ------------------------------------------------------------------ nello scontro: il CRONOSISMA (da "Cronosisma" di Vonnegut)
## Un'onda parte da un punto e dove passa il tempo si ferma: nemici, colpi in volo, cerchi a terra, pioggia. Non per Kilgore:
## si muove, colpisce da vicino, e quello che lancia resta sospeso appena fuori dalla mano. Alla fine l'onda torna indietro e
## arriva tutto insieme.
const FERMO_DURA := 7.0
const ONDA_VEL := 20.0           # celle al secondo
const ONDA_RITORNO := 0.45


func _nasce_fermo_lotta() -> void:
	dur = FERMO_DURA
	stato["fermi"] = {}      # numero del nodo -> da quanto lo teniamo d'occhio. MAI i nodi come chiavi: quelli cancellati bloccano il gioco
	stato["pioggia"] = {}    # gocce, scintille e polvere: numero del nodo -> velocita' di prima
	stato["centro"] = p
	m.snd2("cronosisma", "time_suck")
	m.shake(3.0)
	var velo := CanvasLayer.new()
	velo.layer = 1
	add_child(velo)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var onda := ShaderMaterial.new()
	onda.shader = load("res://shaders/cronosisma.gdshader")
	onda.set_shader_parameter("chiaro", lerpf(2.6, 1.5, m.day_light()))      # si combatte: i nemici si devono distinguere
	r.material = onda
	velo.add_child(r)
	stato["onda"] = onda


## fin dove e' arrivata l'onda (celle)
func fronte() -> float:
	if t > dur - ONDA_RITORNO:
		return 45.0 * maxf(0.0, dur - t) / ONDA_RITORNO
	return t * ONDA_VEL


func _passo_fermo_lotta(dt: float) -> void:
	p = eroe()      # lo segue: non si chiude se corre via
	var c: Vector2 = stato["centro"]
	var f := fronte()
	var onda: ShaderMaterial = stato["onda"]
	var qc := Vector3(c.x, sk.elev_at(c.x, c.y), c.y)
	var su := sk.cam.unproject_position(qc)
	var schermo := Vector2(sk.vp.size)
	onda.set_shader_parameter("centro", su / schermo)
	onda.set_shader_parameter("raggio", su.distance_to(sk.cam.unproject_position(qc + Vector3(1, 0, 0))) * f / schermo.y)
	if not stato.has("arrivata") and p.distance_to(c) < f:
		stato["arrivata"] = true
		m.shake(4.0)
	if t > dur - ONDA_RITORNO:
		f = 999.0      # sta tornando indietro: si riparte tutti insieme, alla fine
	for e in m.enemies:
		if is_instance_valid(e) and not e.dying and (e.position / 16.0).distance_to(c) < minf(f, 60.0):
			e.stun = maxf(e.stun, 0.2)
	for id in sk.dyn:
		var ap = sk.dyn[id].get("ap")
		var n = sk.dyn[id]["node"]
		if ap is AnimationPlayer and is_instance_valid(ap) and n is Node3D and not (n as Node).is_ancestor_of(m.player):
			if Vector2((n as Node3D).position.x, (n as Node3D).position.z).distance_to(c) < f:
				(ap as AnimationPlayer).speed_scale = 0.0
	var mio = sk.dyn.get(m.player.get_instance_id(), {})
	if mio is Dictionary and mio.get("ap") is AnimationPlayer:
		(mio["ap"] as AnimationPlayer).speed_scale = 1.0
	if stato.has("arrivata") and fposmod(t, 0.2) < dt:
		for g: CPUParticles3D in sk.vp.find_children("*", "CPUParticles3D", true, false):
			if g.speed_scale > 0.0:
				stato["pioggia"][g.get_instance_id()] = g.speed_scale
				g.speed_scale = 0.0
	var fermi: Dictionary = stato["fermi"]
	for n in m.fx.get_children():
		if not (n is Projectile or n is PArrow or n is Hazard) or ((n as Node2D).position / 16.0).distance_to(c) > f:
			continue
		var chi: int = n.get_instance_id()
		fermi[chi] = float(fermi.get(chi, 0.0)) + dt
		if n.is_processing() and (not n is PArrow or float(fermi[chi]) > 0.13 or (n as PArrow).position.distance_to(m.player.position) > 20.0):
			n.set_process(false)


func _fine_fermo_lotta() -> void:
	for chi: int in (stato["pioggia"] as Dictionary):
		var g := instance_from_id(chi) as CPUParticles3D
		if g != null:
			g.speed_scale = stato["pioggia"][chi]
	for chi: int in (stato["fermi"] as Dictionary):
		var n := instance_from_id(chi) as Node
		if n != null:
			n.set_process(true)
	for e in m.enemies:      # ripartono prima i colpi: chi era sotto tiro non fa in tempo a scansarsi
		if is_instance_valid(e) and not e.dying and (e.position / 16.0).distance_to(eroe()) < 40.0:
			e.stun = maxf(e.stun, 0.7)
	_fine_fermo()


# ------------------------------------------------------------------ nello scontro, Atto III: il BLACKOUT
## Salta la luce. Si vede solo a pochi passi; dei nemici restano il mirino rosso e i colpi in volo, che dicono dove sono.
const BUIO_DURA := 10.0


func _nasce_blackout() -> void:
	dur = BUIO_DURA
	m.snd2("blackout", "time_suck")
	m.shake(3.0)
	var velo := CanvasLayer.new()
	velo.layer = 1
	add_child(velo)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var buio := ShaderMaterial.new()
	buio.shader = load("res://shaders/blackout.gdshader")
	r.material = buio
	velo.add_child(r)
	stato["buio"] = buio


func _passo_blackout(_dt: float) -> void:
	p = eroe()
	var buio: ShaderMaterial = stato["buio"]
	var schermo := Vector2(sk.vp.size)
	var su := func(c: Vector2, alto: float) -> Vector2:
		return sk.cam.unproject_position(Vector3(c.x, sk.elev_at(c.x, c.y) + alto, c.y)) / schermo
	var k := clampf(t / 0.6, 0.0, 1.0) * clampf((dur - t) / 0.8, 0.0, 1.0)
	if t < 0.6 and fposmod(t, 0.16) < 0.07:      # la luce sfarfalla prima di andarsene
		k *= 0.25
	buio.set_shader_parameter("buio", k)
	buio.set_shader_parameter("centro", su.call(p, 0.9))
	var loro := PackedVector2Array()
	for e in m.enemies:
		if loro.size() < 24 and is_instance_valid(e) and e.awake and not e.dying and (e.position / 16.0).distance_to(p) < 24.0:
			loro.append(su.call(e.position / 16.0, 1.2))
	var colpi := PackedVector2Array()
	for n in m.fx.get_children():
		if colpi.size() < 24 and (n is Projectile or n is PArrow):
			colpi.append(su.call((n as Node2D).position / 16.0, 0.9))
	buio.set_shader_parameter("quanti", loro.size())
	buio.set_shader_parameter("volanti", colpi.size())
	loro.resize(24)
	colpi.resize(24)
	buio.set_shader_parameter("nemici", loro)
	buio.set_shader_parameter("colpi", colpi)


func _fine_blackout() -> void:
	m.snd("time_open")


# ------------------------------------------------------------------ nello scontro, Atto IV: la GRAVITA' ROVESCIATA
## I nemici si staccano da terra, girano tutti verso lo stesso punto senza poter colpire, poi ricadono insieme e si fanno male.
const PESO_DURA := 8.0
const PESO_CADE := 6.6           # quando tornano giu'
const PESO_DANNO := 0.22         # quota della vita piena che si perde cadendo


func _nasce_gravita() -> void:
	dur = PESO_DURA
	process_priority = 200      # dopo il disegno del mondo, che rimette le figure a terra a ogni fotogramma
	var c := Vector2.ZERO
	var loro := Sorprese.addosso(m)
	for e in loro:
		c += e.position / loro.size()
	stato["centro"] = c if not loro.is_empty() else m.player.position
	stato["presi"] = {}      # numero del nodo -> quando e' stato preso. MAI i nodi come chiavi
	stato["ombre"] = {}
	var ombra := StandardMaterial3D.new()
	ombra.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ombra.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ombra.albedo_color = Color(0.0, 0.0, 0.0, 0.7)
	var disco := CylinderMesh.new()
	disco.top_radius = 0.55
	disco.bottom_radius = 0.55
	disco.height = 0.04
	disco.radial_segments = 14
	for e in loro:
		stato["presi"][e.get_instance_id()] = 0.0
		var o2 := MeshInstance3D.new()
		o2.mesh = disco
		o2.material_override = ombra
		add_child(o2)
		stato["ombre"][e.get_instance_id()] = o2
	stato["luce"] = luce(Vector3((stato["centro"] as Vector2).x / 16.0, sk.elev_at((stato["centro"] as Vector2).x / 16.0, (stato["centro"] as Vector2).y / 16.0) + 2.0, (stato["centro"] as Vector2).y / 16.0), Color(0.55, 0.3, 1.0), 4.0, 7.0)
	m.snd2("gravita", "rewind")
	m.shake(3.0)
	var o := W3DBuilder.new()      # sassi e terra che salgono con loro
	for i in 130:
		var q := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 12.0
		var col := [Color(0.20, 0.17, 0.13), Color(0.16, 0.16, 0.18), Color(0.11, 0.10, 0.09)][i % 3] as Color
		o.box(Transform3D(Basis.from_euler(Vector3(rng.randf() * 6.0, rng.randf() * 6.0, 0)), Vector3(q.x, rng.randf_range(-0.4, 1.6), q.y)), Vector3.ONE * rng.randf_range(0.08, 0.26), col, 0.0, 8)
	stato["sassi"] = pezzo_di(o.mesh(), (stato["centro"] as Vector2) / 16.0, Vector2(0, 1), 0.0)


func _passo_gravita(dt: float) -> void:
	p = eroe()
	var c: Vector2 = stato["centro"]
	var sassi: Node3D = stato["sassi"]
	var su := smoothstep(0.0, 1.2, t) * (1.0 - smoothstep(PESO_CADE, PESO_CADE + 0.25, t))
	sassi.position.y = sk.elev_at(c.x / 16.0, c.y / 16.0) + su * 2.2 - 0.4 * (1.0 - su)
	sassi.rotation.y += dt * 0.35
	var caduti := stato.has("caduti")
	for chi: int in (stato["presi"] as Dictionary):
		var e := instance_from_id(chi) as Enemy
		var om: MeshInstance3D = stato["ombre"][chi]
		om.visible = e != null and not e.dying and su > 0.05
		if e == null or e.dying:
			continue
		om.position = Vector3(e.position.x / 16.0, sk.elev_at(e.position.x / 16.0, e.position.y / 16.0) + 0.06, e.position.y / 16.0)
		om.scale = Vector3.ONE * lerpf(0.4, 1.0, su)
		if t < PESO_CADE:
			e.stun = maxf(e.stun, 0.25)
			var via: Vector2 = c - e.position
			if via.length() > 26.0:
				m.move_body(e, (via.normalized() + via.orthogonal().normalized() * 0.7) * 34.0 * dt, 4.0)
		var d = sk.dyn.get(chi, {})
		if d is Dictionary and d.has("node") and is_instance_valid(d["node"]):
			var n3: Node3D = d["node"]
			n3.position.y += su * (1.9 + 0.35 * sin(t * 3.0 + float(chi % 7)))
			n3.position.z -= su * 1.1      # dall'alto si vede che si stacca dall'ombra
			n3.scale *= 1.0 + 0.45 * su
			n3.rotation.x = su * 1.1 * sin(t * 2.3 + float(chi % 5))
			n3.rotation.z = su * 1.1 * cos(t * 1.7 + float(chi % 3))
	if not caduti and t >= PESO_CADE + 0.25:
		stato["caduti"] = true
		m.shake(7.0)
		m.snd("boom")
		for chi: int in (stato["presi"] as Dictionary):
			var e := instance_from_id(chi) as Enemy
			if e != null and not e.dying:
				e.stun = maxf(e.stun, 1.0)
				e.hurt(e.max_hp * PESO_DANNO, Vector2.DOWN, 0.0, true)


func _fine_gravita() -> void:
	for chi: int in (stato["presi"] as Dictionary):
		var d = sk.dyn.get(chi, {})
		if d is Dictionary and d.has("node") and is_instance_valid(d["node"]):
			(d["node"] as Node3D).rotation.x = 0.0
			(d["node"] as Node3D).rotation.z = 0.0


# ------------------------------------------------------------------ nello scontro, Atto V: il TUO ECO
## Un Kilgore di un secondo e mezzo fa: rifa' la tua strada e colpisce chi gli capita sotto.
const ECO_DURA := 12.0
const ECO_RITARDO := 1.5
const ECO_DANNO := 0.14          # quota della vita piena, a colpo


func _nasce_eco_lotta() -> void:
	dur = ECO_DURA
	stato["f"] = figura("eroe", eroe() - Vector2(1.2, 0.0), dir)
	var spettro := StandardMaterial3D.new()      # si deve capire a colpo d'occhio qual e' l'eco
	spettro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spettro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spettro.albedo_color = Color(0.35, 0.85, 1.0, 0.62)
	for mi in (stato["f"]["n"] as Node3D).find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = spettro
	stato["strada"] = []      # [quando, dove]
	stato["colpo"] = 0.6
	stato["luce"] = luce(Vector3(p.x, sk.elev_at(p.x, p.y) + 1.4, p.y), Color(0.35, 0.75, 1.0), 3.2, 4.5)
	m.snd2("eco_lotta", "evento_eco")


func _passo_eco_lotta(dt: float) -> void:
	p = eroe()
	var f: Dictionary = stato["f"]
	var strada: Array = stato["strada"]
	strada.append([t, p])
	while strada.size() > 1 and float(strada[1][0]) <= t - ECO_RITARDO:
		strada.pop_front()
	var q: Vector2 = strada[0][1]
	var v := q - (f["q"] as Vector2)
	f["q"] = (f["q"] as Vector2).lerp(q, minf(dt * 6.0, 1.0))
	var qui_eco: Vector2 = f["q"]
	if v.length() > 0.03:
		f["v"] = v
	mossa_di(f, "cammina" if v.length() > 0.08 else "fermo")
	var lume: Vector3 = Vector3(qui_eco.x, sk.elev_at(qui_eco.x, qui_eco.y) + 1.4, qui_eco.y)
	for l: Array in luci:
		if l[0] == stato["luce"]:
			l[1] = lume
	stato["colpo"] = float(stato["colpo"]) - dt
	if float(stato["colpo"]) > 0.0:
		return
	var preso: Enemy = null
	for e in m.enemies:
		if is_instance_valid(e) and not e.dying and e.awake and (e.position / 16.0).distance_to(qui_eco) < 2.4 and (preso == null or (e.position / 16.0).distance_to(qui_eco) < (preso.position / 16.0).distance_to(qui_eco)):
			preso = e
	if preso != null:
		stato["colpo"] = 0.55
		f["v"] = preso.position / 16.0 - qui_eco
		m.snd("swing")
		preso.hurt(preso.max_hp * ECO_DANNO, (preso.position / 16.0 - qui_eco).normalized(), 90.0)


func _fine_eco_lotta() -> void:
	m.snd("time_suck")


# ------------------------------------------------------------------ unici: gli impiccati che si voltano
func _nasce_impiccati() -> void:
	dur = 110.0
	radura = true
	raggio = 4.4
	for i in 9:
		var q := p + Vector2(((i % 3) - 1) * 2.7 + rng.randf_range(-0.5, 0.5), (i / 3 - 1) * 2.2 + rng.randf_range(-0.4, 0.4))
		var f := figura("impiccato" if i % 2 == 0 else "contadino", q, p - eroe(), "fermo")
		f["y"] = 0.75
		(f["ap"] as AnimationPlayer).pause()
		var corda := W3DBuilder.new()
		corda.box(Transform3D(Basis.IDENTITY, Vector3(0, 6.2, 0)), Vector3(0.07, 8.4, 0.07), Color(0.20, 0.16, 0.10), 0.0, 8)
		pezzo_di(corda.mesh(), q, Vector2(0, 1), 0.0)      # corde che salgono nel buio: non si vede a cosa sono legate
	stato["n"] = 0
	stato["w"] = 0.0
	m.snd("corda_cigola")


func _passo_impiccati(dt: float) -> void:
	for f: Dictionary in figure:
		((f["n"] as Node3D).get_child(0) as Node3D).rotation.z = sin(t * 1.1 + int(f["id"]) * 1.9) * 0.07
	var d := eroe().distance_to(p)
	if d < 8.0:
		stato["w"] = float(stato["w"]) - dt
		if int(stato["n"]) < 9 and float(stato["w"]) <= 0.0:      # uno alla volta, verso di te
			figure[int(stato["n"])]["seg"] = true
			stato["n"] = int(stato["n"]) + 1
			stato["w"] = 0.55
			m.snd("corda_cigola")
	for f: Dictionary in figure:
		if f.has("seg"):
			f["v"] = eroe() - (f["q"] as Vector2)
	if int(stato["n"]) >= 9 and (d < 3.2 or float(stato["w"]) < -7.0) and not stato.has("giu"):
		stato["giu"] = t
		m.snd("rottura_legno")
	if stato.has("giu"):
		var k := t - float(stato["giu"])
		for f: Dictionary in figure:
			f["y"] = maxf(0.0, 0.75 - k * 5.0 - 0.0)
		for z: Array in pezzi:
			(z[0] as Node3D).visible = false
		if k > 0.7:
			for f: Dictionary in figure:
				via_figura(f)
			t = dur


# ------------------------------------------------------------------ unici: la processione, l'esercito, i cervi
func _nasce_processione() -> void:
	dur = 34.0
	for i in 11:
		var f := figura("monaco" if i < 10 else "eroe", p - dir * 16.0, dir)
		posa(f)
		f["c"] = pezzo("cero", f["q"], dir, 0.85)
	for i in 3:
		luce(Vector3(p.x, 1.6, p.y), Color(1.0, 0.64, 0.30), 6.0, 9.0)
	m.snd2("processione", "campana")


func _passo_processione(dt: float) -> void:
	# il primo cerca la strada; gli altri mettono i piedi nelle sue orme, ognuno alla sua distanza
	var capo: Dictionary = figure[0]
	if not stato.has("orma"):
		stato["orma"] = [capo["q"]]
		stato["passi"] = 0.0
	var orma: Array = stato["orma"]
	if capo.has("andata"):      # senza chi li guida si spengono i ceri e se ne vanno
		t = maxf(t, dur - 1.0)
	else:
		var fuori: float = ((capo["q"] as Vector2) - p).dot(lato())
		cammina(capo, dir - lato() * clampf(fuori * 0.12, -0.6, 0.6), 1.45, dt, 0.4)
	while (capo["q"] as Vector2).distance_to(orma[-1]) >= 0.1:
		orma.append((orma[-1] as Vector2).move_toward(capo["q"], 0.1))
	for f: Dictionary in figure:
		var i := int(f["id"])
		if i > 0 and not f.has("andata"):
			var mio := orma.size() - 1 - int((i * 1.25 + (3.0 if i == 10 else 0.0)) * 10.0)      # l'ultimo, col tuo mantello, sta indietro
			(f["n"] as Node3D).visible = mio >= 0      # escono uno dopo l'altro da dove e' uscito il primo
			var ferma := i == 10 and mio >= 0 and (f["q"] as Vector2).distance_to(eroe()) < 6.5 and float(stato.get("sosta", 0.0)) < 3.5
			if ferma:
				stato["sosta"] = float(stato.get("sosta", 0.0)) + dt      # si ferma e ti guarda
				stato["perso"] = mio - int(f.get("k", mio))
				f["v"] = eroe() - (f["q"] as Vector2)
				mossa_di(f, "fermo")
			elif mio >= 0:
				if i == 10:
					mio = maxi(0, mio - int(stato.get("perso", 0)))
				f["k"] = mio
				var meta: Vector2 = orma[mio]
				f["q"] = (f["q"] as Vector2).lerp(meta, minf(dt * 10.0, 1.0)) if (f["q"] as Vector2).distance_to(meta) < 1.0 else meta
				f["v"] = (orma[mini(mio + 5, orma.size() - 1)] as Vector2) - meta if mio < orma.size() - 1 else f["v"]
				mossa_di(f, "cammina")
		var c := f["c"] as Node3D
		c.visible = not f.has("andata") and (f["n"] as Node3D).visible
		var av := (f["v"] as Vector2).normalized()
		var q := (f["q"] as Vector2) + av * 0.42 + av.rotated(PI * 0.5) * 0.12
		c.position = Vector3(q.x, 0.62, q.y)
		if not f.has("pugno"):      # il cero sta nel pugno destro (il sinistro porta gia' la lanterna), non a mezz'aria davanti al viso
			var av_dx := (f["n"] as Node3D).find_child("Avambraccio_dx", true, false) as Node3D
			f["pugno"] = av_dx.find_child("Carne_*", false, false) if av_dx != null else null
		var mano := f["pugno"] as MeshInstance3D
		if mano != null and mano.is_visible_in_tree():
			c.position = mano.global_transform * mano.get_aabb().get_center() - Vector3(0, 0.10, 0)
	for i in 3:
		var q: Vector2 = figure[1 + i * 4]["q"]
		luci[i][1] = Vector3(q.x, 1.6, q.y)


func _fine_processione() -> void:
	for f: Dictionary in figure:
		via_figura(f)


func _nasce_esercito() -> void:
	dur = 26.0
	stato["righe"] = 0


func _passo_esercito(dt: float) -> void:
	while int(stato["righe"]) < 7 and t > int(stato["righe"]) * 0.10:      # poche figure per fotogramma
		var r := int(stato["righe"])
		stato["righe"] = r + 1
		for c in 4:
			figura("cavaliere_caduto" if r == 0 else ("scheletro_arciere" if r > 4 else "scheletro"), p - dir * (17.0 + r * 1.9) + lato() * (c - 1.5) * 1.6, dir)
			figure[-1]["corsia"] = (c - 1.5) * 1.6
			posa(figure[-1])
	if fposmod(t, 0.62) < dt and t < dur - 3.0:
		m.snd2("esercito_passo", "slam" if fposmod(t, 1.24) < 0.62 else "step")
		m.shake(0.7)
	for f: Dictionary in figure:      # marciano dritti e non ti vedono: ti marciano addosso
		if f.has("andata"):
			continue
		var fuori: float = ((f["q"] as Vector2) - p).dot(lato()) - float(f["corsia"])      # girato attorno a un ostacolo, torna in riga
		cammina(f, dir - lato() * clampf(fuori * 0.35, -0.8, 0.8), 1.75, dt)
		if (f["q"] as Vector2).distance_to(eroe()) < 0.7 and not f.has("dentro"):
			f["dentro"] = true
			m.burst(m.player.position, Color(0.35, 0.40, 0.46), 6, 24.0, 0.6)


func _fine_esercito() -> void:
	for f: Dictionary in figure:
		via_figura(f)


func _nasce_cervi() -> void:
	dur = 9.0
	for i in 15:
		var q0 := p - dir * (18.0 + rng.randf() * 9.0) + lato() * rng.randf_range(-6.5, 6.5)
		var f: Dictionary
		if i % 5:
			var n := Node3D.new()
			add_child(n)
			var c := SorpreseCervo.new()
			n.add_child(c)
			c.prepara(volo)
			c.scale = Vector3.ONE * rng.randf_range(0.88, 1.08)
			f = {"n": n, "ap": null, "q": q0, "v": dir, "g": gira(-dir), "y": 0.0, "id": figure.size(), "cervo": c, "fase": rng.randf() * TAU}
			figure.append(f)
		else:
			f = figura("volpe", q0, dir, "corre")
		f["vel"] = rng.randf_range(7.5, 9.5)
		posa(f, 0.6)
	m.snd2("branco", "rumble")


func _passo_cervi(dt: float) -> void:
	for f: Dictionary in figure:
		if f.has("andata"):
			continue
		var via: Vector2 = (f["q"] as Vector2) - eroe()
		var scarto := via.normalized() * 5.0 * (1.0 - smoothstep(1.0, 3.0, via.length()))      # si aprono attorno a Kilgore
		var v: Vector2 = dir * float(f["vel"]) + scarto
		cammina(f, v, float(f["vel"]), dt, 0.55)
		if f.has("cervo") and not f.has("andata"):
			f["fase"] = float(f["fase"]) + dt * float(f["vel"]) * 1.55
			(f["cervo"] as SorpreseCervo).galoppa(f["fase"])
	if t < 6.0:
		m.shake(0.6)


func _fine_cervi() -> void:
	Sorprese.dopo("viandante", 2.5)      # scappavano da qualcosa


# ------------------------------------------------------------------ unici: il viandante, alto come un campanile
func _nasce_viandante() -> void:
	dur = 34.0
	SorpreseViandante.nasce(self)


func _passo_viandante(dt: float) -> void:
	SorpreseViandante.passo(self, dt)
	if absf(float(stato["s"])) < 1.0 and not stato.has("verso"):
		stato["verso"] = true
		m.snd2("viandante_verso", "ufo_colpito")


func _zampa0(q: Vector2) -> Vector2:
	var c := _appoggio(q)
	return q if c == Vector2.INF else c


## dove mettere la zampa: per terra, lontano da muri, tronchi e tetti. INF = li' attorno non c'e' posto, la zampa aspetta
func _appoggio(q: Vector2) -> Vector2:
	for i in 34:
		var c := q + Vector2.from_angle(i * 2.4) * 3.6 * sqrt(i / 34.0)
		if Ingombri.libero(sk, c, 0.8) and Ingombri.alto(sk, c, 1.3) < 1.6:
			return c
	return Vector2.INF


static func _osso(n: Node3D, a: Vector3, b: Vector3) -> void:
	var y := b - a
	var x := y.cross(Vector3(0.2, 0.1, 1.0)).normalized()
	n.transform = Transform3D(Basis(x, y, x.cross(y).normalized()), a)


# ------------------------------------------------------------------ unici: chi rifa' i tuoi ultimi passi
func _nasce_eco() -> void:
	dur = 24.0
	stato["f"] = figura("eroe", Sorprese.orme[0] if not Sorprese.orme.is_empty() else p, dir)
	stato["i"] = 0.0
	m.snd("evento_eco")


func _passo_eco(dt: float) -> void:
	var f: Dictionary = stato["f"]
	if t < 13.0 and not Sorprese.orme.is_empty():
		var q: Vector2 = Sorprese.orme[0]      # la piu' vecchia: sei secondi fa
		var v := q - (f["q"] as Vector2)
		f["q"] = (f["q"] as Vector2).lerp(q, minf(dt * 24.0, 1.0))
		if v.length() > 0.03:
			f["v"] = v
		mossa_di(f, "cammina" if v.length() > 0.03 else "fermo")
	elif t < 18.0:      # poi fa una cosa che tu non hai fatto: viene verso di te
		var v := eroe() - (f["q"] as Vector2)
		if v.length() > 1.5:
			cammina(f, v, 2.6, dt, 0.3)
			mossa_di(f, "cammina")
		else:
			mossa_di(f, "fermo")
	elif not f.has("andata"):
		m.snd("time_suck")
		via_figura(f)
		dur = t + 0.5


# ------------------------------------------------------------------ unici: un giorno in dodici secondi
func _nasce_giorno() -> void:
	dur = 13.0
	stato["da"] = m.day_t
	m.snd("rewind")


func _passo_giorno(dt: float) -> void:
	var k := clampf(t / (dur - 0.8), 0.0, 1.0)
	m.day_t = fposmod(float(stato["da"]) + smoothstep(0.0, 1.0, k), 1.0)
	if fposmod(t, 1.0) < dt:
		m.snd("cock")


func _fine_giorno() -> void:
	m.day_t = stato["da"]


# ------------------------------------------------------------------ unici: i televisori nel bosco
func _nasce_televisori() -> void:
	dur = 120.0
	radura = true
	raggio = 5.0
	for i in 9:
		var d := Vector2.from_angle(TAU * i / 9.0 + 0.2)
		var q := p + d * 3.6
		var tv := pezzo("tele", q, -d, 0.30)      # rovesciati all'indietro: gli schermi guardano il cielo
		tv.scale = Vector3.ONE * 1.35
		tv.rotation.x = -0.95
		solido(q, Vector2(0.6, 0.5))
	for i in 3:
		var d := Vector2.from_angle(TAU * i / 3.0 + 0.5) * 2.0
		luce(Vector3(p.x + d.x, 1.2, p.y + d.y), Color(0.60, 0.76, 0.84), 1.7, 5.0)
	m.snd2("televisori", "searchlight")


func _passo_televisori(_dt: float) -> void:
	if stato.has("spenti"):
		return
	for i in 3:
		(luci[i][0] as OmniLight3D).light_energy = 1.7 * (0.65 + 0.35 * sin(floorf(t * 14.0) * (3.7 + i)))
	if eroe().distance_to(p) < 1.6:      # in mezzo al cerchio: si spengono tutti insieme
		stato["spenti"] = true
		for z: Array in pezzi:
			(z[0] as MeshInstance3D).mesh = M.maglia("tele_spento")
		for l: Array in luci:
			(l[0] as OmniLight3D).light_energy = 0.0
		m.snd("zap")
		m.day_t = fposmod(m.day_t + 0.5, 1.0)      # ed e' passata mezza giornata
		m.shake(2.0)
		dur = t + 14.0


func _fine_televisori() -> void:
	FuturoMondo.lascia(m, "tele_spento", p + Vector2(3.6, 0))


# ------------------------------------------------------------------ unici: il telefono che squilla nel nulla
func _nasce_telefono() -> void:
	dur = 120.0
	radura = true
	raggio = 1.8
	pezzo("cabina", p, Vector2(0, 1))
	solido(p, Vector2(0.6, 0.6))
	luce(Vector3(p.x, 2.2, p.y + 0.7), Color(0.95, 0.86, 0.62), 1.7, 6.0)


const TELEFONATA := ["PRONTO? NON RIATTACCARE. SONO TE.", "NON HO MOLTO TEMPO. TU NE HAI TROPPO.", "QUANDO IL SIGNORE SI TOGLIERA' IL CAPPUCCIO, NON GUARDARE."]


func _passo_telefono(dt: float) -> void:
	if not stato.has("su"):
		if fposmod(t, 3.2) < 1.2 and fposmod(t, 0.4) < dt:
			m.snd2("telefono", "cock")
		(luci[0][0] as OmniLight3D).light_energy = 1.7 if fposmod(t, 3.2) > 1.2 or fposmod(t, 0.2) < 0.1 else 0.8
		if eroe().distance_to(p) < 1.9:
			stato["su"] = t
			stato["r"] = 0
	elif int(stato["r"]) < 3 and t - float(stato["su"]) > int(stato["r"]) * 4.2:
		m.say(TELEFONATA[int(stato["r"])])
		m.msg_t = 4.0
		m.snd("cock")
		stato["r"] = int(stato["r"]) + 1
	elif int(stato["r"]) >= 3 and t - float(stato["su"]) > 13.0:
		Journal.note(m, "UNA CABINA NEL NULLA", "HA SQUILLATO E HO RISPOSTO. DALL'ALTRA PARTE C'ERO IO, PIU' STANCO.")
		(luci[0][0] as OmniLight3D).light_energy = 0.0
		m.snd("zap")
		dur = t


func _fine_telefono() -> void:
	FuturoMondo.lascia(m, "cabina", p)


# ------------------------------------------------------------------ unici: i corvi in cerchio
func _nasce_corvi() -> void:
	dur = 45.0
	stato["c"] = []
	for i in 34:
		var a := TAU * i / 34.0 + rng.randf_range(-0.05, 0.05)
		var r := 5.0 + (i % 3) * 0.9 + rng.randf_range(-0.2, 0.2)
		stato["c"].append([rng.randf_range(0.2, 3.0), Vector2(cos(a), sin(a)) * r])


## atterrano attorno a Kilgore e restano voltati verso di lui; al primo passo se ne vanno tutti insieme
func _passo_corvi(_dt: float) -> void:
	for c: Array in (stato["c"] as Array).duplicate():
		if t > float(c[0]):
			(stato["c"] as Array).erase(c)
			var q := p + (c[1] as Vector2)
			if not Ingombri.libero(sk, q, 0.35):
				continue
			var prima := Corvi.vivi.size()
			var v := p - q
			Corvi._nasce(sk, self, Vector3(q.x - sk.world_off.x, sk._disegno_y(q.x, q.y), q.y - sk.world_off.y), atan2(v.x, v.y))
			var d: Dictionary = Corvi.vivi[prima]
			(d["n"] as Node3D).position = Vector3(q.x, 0.0, q.y)
			Corvi.vivi.erase(d)      # questi li muove l'evento
			(d["n"] as Node3D).scale = Vector3.ONE * 2.7
			var occhi := MeshInstance3D.new()
			occhi.mesh = M.maglia("occhi")
			occhi.material_override = mat
			(d["n"] as Node3D).add_child(occhi)
			figure.append({"n": d["n"], "q": q, "v": -v, "y": 0.0, "g": gira(v), "id": 0, "corvo": d})
			m.burst(q * 16.0, Color(0.06, 0.06, 0.08), 3, 30.0, 0.3)
			if rng.randf() < 0.2:
				m.snd("corvo_%d" % rng.randi_range(1, 4))
	if (stato["c"] as Array).is_empty() and (eroe().distance_to(p) > 1.6 or t > 20.0) and not stato.has("via"):
		stato["via"] = true
		m.snd("corvi_fienile_volo")
		for f: Dictionary in figure:
			var q: Vector2 = f["q"]
			f["vola"] = (q - eroe()).normalized().rotated(rng.randf_range(-0.7, 0.7)) * rng.randf_range(5.0, 8.0)
		dur = t + 6.0
	for f: Dictionary in figure:
		if f.has("vola"):
			var ostacolo := Ingombri.alto(sk, (f["q"] as Vector2) + (f["vola"] as Vector2) * 0.25, 0.6) + 0.5      # prima su, poi via
			f["q"] = (f["q"] as Vector2) + (f["vola"] as Vector2) * _dt * (1.0 if float(f["y"]) > ostacolo else 0.0)
			f["y"] = float(f["y"]) + _dt * (4.0 if float(f["y"]) > ostacolo else 9.0)
			f["v"] = -(f["vola"] as Vector2)
			var ali: Array = f["corvo"]["ali"]
			for e in 2:
				(ali[e] as Node3D).visible = true
				(ali[e] as Node3D).rotation.z = (-1.0 if e == 0 else 1.0) * (sin(t * 26.0 + float(f["g"])) * 0.85 + 0.15)


# ------------------------------------------------------------------ unici: la pioggia che risale
func _nasce_pioggia_su() -> void:
	dur = 22.0
	var pr := CPUParticles3D.new()
	pr.amount = 260
	pr.lifetime = 1.5
	pr.preprocess = 0.0
	pr.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	pr.emission_box_extents = Vector3(19, 0.1, 12)
	pr.direction = Vector3.UP
	pr.spread = 1.0
	pr.gravity = Vector3(0, 5.0, 0)
	pr.initial_velocity_min = 5.0
	pr.initial_velocity_max = 8.0
	var bm := BoxMesh.new()
	bm.size = Vector3(0.045, 0.55, 0.045)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(0.60, 0.68, 0.76, 0.30)
	bm.material = sm
	pr.mesh = bm
	pr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pr)
	stato["pr"] = pr
	m.snd2("pioggia_risale", "pioggia")


func _passo_pioggia_su(_dt: float) -> void:
	var q := eroe()
	var pr := stato["pr"] as CPUParticles3D
	pr.position = Vector3(q.x, sk.elev_at(q.x, q.y) - 0.3, q.y)
	pr.emitting = t < dur - 1.8


# ------------------------------------------------------------------ unici: qualcosa cade dal cielo
func _nasce_satellite() -> void:
	dur = 16.0
	stato["n"] = pezzo("satellite", p, dir, 40.0, 0.0, volo)
	stato["l"] = luce(Vector3(p.x, 6, p.y), Color(1.0, 0.55, 0.20), 0.0, 13.0)
	m.snd("ufo_carica_laser")


func _passo_satellite(dt: float) -> void:
	var n := stato["n"] as Node3D
	if t < 2.6:
		var k := t / 2.6
		var y := 26.0 * (1.0 - k * k)
		var q := p - dir * 22.0 * (1.0 - k)
		n.position = Vector3(q.x, sk.elev_at(p.x, p.y) + y, q.y)
		n.rotation += Vector3(3.0, 2.0, 1.3) * dt
		luci[0][1] = Vector3(q.x, maxf(y * 0.5, 1.0), q.y)
		(stato["l"] as OmniLight3D).light_energy = 1.0 + 5.0 * k
		if fposmod(t, 0.05) < dt:
			m.burst(q * 16.0, Color(1.0, 0.55, 0.2), 5, 45.0, 0.5)
	elif not stato.has("giu"):
		stato["giu"] = true
		n.rotation = Vector3(0.1, 0.7, 0.0)
		n.position = Vector3(p.x, sk.elev_at(p.x, p.y) - 0.1, p.y)
		solido(p, Vector2(1.5, 1.2))
		m.snd("big_boom")
		m.shake(5.0)
		esplode(p, 5.0)
		m.drop_relic(p * 16.0 + Vector2(0, 26))
		Sorprese.lascia_arma(m, p * 16.0 + Vector2(34, 10))
	else:
		(stato["l"] as OmniLight3D).light_energy = maxf(0.0, 4.0 - (t - 2.6) * 0.35)
		luci[0][1] = Vector3(p.x, 1.6, p.y)


func _fine_satellite() -> void:
	FuturoMondo.lascia(m, "satellite", p)


# ------------------------------------------------------------------ unici: una porta in mezzo al prato
func _nasce_porta() -> void:
	dur = 120.0
	radura = true
	raggio = 2.2
	pezzo("porta", p, Vector2(0, 1))
	solido(p, Vector2(1.0, 0.25))
	stato["anta"] = pezzo("anta", p + Vector2(-0.64, 0), Vector2(0, 1), 0.12)
	stato["l"] = luce(Vector3(p.x, 1.4, p.y + 0.8), Color(0.95, 0.80, 0.52), 0.0, 7.0)
	m.snd("bussano")


## bussano da dentro. Se ci si avvicina si apre: dentro c'e' luce, e qualcuno di piccolo ti guarda. Poi si richiude
func _passo_porta(dt: float) -> void:
	if not stato.has("apre"):
		if fposmod(t, 5.0) < dt and eroe().distance_to(p) < 20.0:
			m.snd("bussano")
		if eroe().distance_to(p) < 4.2:
			stato["apre"] = t
			m.snd("porta_apre")
			stato["b"] = figura("bambino", p + Vector2(0, -0.35), Vector2(0, 1), "fermo")
		return
	var k := t - float(stato["apre"])
	var a := smoothstep(0.0, 1.5, k) * (1.0 - smoothstep(9.0, 9.35, k))
	(stato["anta"] as Node3D).rotation.y = -a * 1.9
	(stato["l"] as OmniLight3D).light_energy = a * 3.4
	var f: Dictionary = stato["b"]
	(f["n"] as Node3D).visible = a > 0.3
	if k > 5.0 and k < 9.0:      # alza gli occhi, fa un passo indietro
		f["q"] = p + Vector2(0, -0.35 - (k - 5.0) * 0.12)
	if k > 9.3 and not stato.has("chiusa"):
		stato["chiusa"] = true
		m.snd("porta_chiude")
		m.shake(1.5)
		dur = t + 2.5


func _fine_porta() -> void:
	m.burst(p * 16.0, Color(0.20, 0.18, 0.16), 16, 34.0, 0.8)


# ------------------------------------------------------------------ unici: al fuoco c'e' gia' qualcuno
func _nasce_gemello() -> void:
	dur = 120.0
	radura = true
	raggio = 3.0
	for i in 6:
		var a := TAU * i / 6.0
		var o := W3DBuilder.new()
		o.rock(Vector3(0, 0.14, 0), Vector3(0.42, 0.30, 0.36), Color(0.15, 0.15, 0.16))
		pezzo_di(o.mesh(), p + Vector2(cos(a), sin(a)) * 0.75, Vector2(cos(a), sin(a)))
	solido(p, Vector2(0.9, 0.9))
	var fuoco := pezzo_di(W3DBuilder.new().mesh(), p, Vector2(0, 1), 0.0)
	stato["lingue"] = Fiamma.lingue(fuoco, mat, rng, 0.85)
	luce(Vector3(p.x, 1.2, p.y), Color(1.0, 0.58, 0.24), 2.2, 7.0)
	stato["f"] = figura("eroe", p + Vector2(0, -1.7), Vector2(0, 1), "fermo")
	stato["g"] = figura("husky", p + Vector2(-1.7, -0.6), Vector2(1, 0.4), "fermo")


func _passo_gemello(_dt: float) -> void:
	(luci[0][0] as OmniLight3D).light_energy = 2.0 + 0.4 * sin(t * 11.0) * sin(t * 6.1)
	Fiamma.anima(stato["lingue"], t)
	if stato.has("via"):
		return
	var f: Dictionary = stato["f"]
	var d := eroe().distance_to(p)
	if d < 9.0:
		f["v"] = eroe() - (f["q"] as Vector2)
	if d < 3.0:      # si alza lo sguardo: non c'e' piu' nessuno, il fuoco e' caldo e ha lasciato qualcosa
		stato["via"] = true
		via_figura(f)
		via_figura(stato["g"])
		m.snd("soul")
		m.drop_relic((p + Vector2(0, -1.4)) * 16.0)
		m.player.hp = minf(m.player.max_hp, m.player.hp + m.player.max_hp * 0.35)
		dur = t + 12.0
