class_name Sfx
extends Node
## Suoni sintetizzati da codice (nessun file audio): effetti e droni ambientali per regione.

const RATE := 16000
const VOCI := 16                  # effetti insieme; oltre, il nuovo prende il posto di quello piu' avanti

var cache := {}
var players: Array = []
var amb: AudioStreamPlayer
var cur_amb := ""
var rr := 0
var sfx_lin := 1.0
var amb_lin := 1.0

## FILE PRIMA DEL CODICE: un suono in godot/audio/sfx/<nome>.ogg|wav|mp3 sostituisce quello sintetizzato con lo stesso nome;
## la musica sta in godot/audio/musica/<nome>.ogg|wav|mp3 (vedi audio/LEGGIMI.txt). Il direttore e' musica.gd.
const EXT := ["ogg", "wav", "mp3"]
const MUS_DB := 0.0               # volume base della musica (poi scala con il cursore AMBIENTE delle opzioni)
const MUS_FADE := 1.6             # secondi di dissolvenza nei cambi urgenti (morte, titolo, cutscene)
const MUS_HOLD_MIN := 3.0         # un brano dura almeno tanti secondi prima di cambiare (niente rimbalzi)
var file_cache := {}              # "cartella/nome" -> AudioStream o null (anche chi non c'e': si cerca una volta sola)
var mus_a: AudioStreamPlayer
var mus_b: AudioStreamPlayer
var mus_cur: AudioStreamPlayer = null
var mus_name := ""                # brano in corso ("" = silenzio)
var mus_since := -100.0
var mus_hold := false             # una cutscene ha la sua musica: la nostra tace
var ev_name := ""
var pend_name := "-"              # brano che aspetta la fine del giro per partire ("-" = nessuno)
var pend_id := 0
var intro_fatte := {}             # brani "<nome>_intro" gia' suonati (si azzerano quando si esce dal luogo)
var ev_t := 0.0
var poll_t := 0.0


func _ready() -> void:
	if AudioServer.get_bus_effect_count(0) == 0:      # musica ed effetti sommati passavano il massimo e gracchiavano: il limitatore tocca solo quei picchi
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -0.5
		AudioServer.add_bus_effect(0, lim)
	mus_a = AudioStreamPlayer.new()
	mus_b = AudioStreamPlayer.new()
	for mp in [mus_a, mus_b]:
		(mp as AudioStreamPlayer).volume_db = -80.0
		add_child(mp)
	for i in VOCI:
		var p := AudioStreamPlayer.new()
		p.volume_db = -7.0
		add_child(p)
		players.append(p)
	amb = AudioStreamPlayer.new()
	amb.volume_db = -19.0
	add_child(amb)
	_build()


func _wav(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	var d := PackedByteArray()
	d.resize(samples.size() * 2)
	for i in samples.size():
		d.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 30000.0))
	w.data = d
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w


# wave: 0 seno, 1 dente di sega, 2 quadra
func _tone(f0: float, f1: float, dur: float, wave: int, noise: float, vol: float, attack := 0.004) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / n
		phase += lerpf(f0, f1, t) / RATE
		var s := 0.0
		if wave == 0:
			s = sin(TAU * phase)
		elif wave == 1:
			s = 2.0 * fposmod(phase, 1.0) - 1.0
		else:
			s = 1.0 if fposmod(phase, 1.0) < 0.5 else -1.0
		lp = lerpf(lp, randf() * 2.0 - 1.0, 0.35)
		s = s * (1.0 - noise) + lp * noise * 1.6
		var env := minf(i / (attack * RATE), 1.0) * pow(1.0 - t, 2.0)
		out[i] = s * env * vol
	return out


func _cat(parts: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for p in parts:
		out.append_array(p)
	return out


## somma due suoni (la durata e' quella del piu' lungo)
func _mix2(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var out := a.duplicate() if a.size() >= b.size() else b.duplicate()
	var other := b if a.size() >= b.size() else a
	for i in other.size():
		out[i] += other[i]
	return out


## tuono: schiocco secco, poi un brontolio che rotola e si spegne
func _thunder(dur: float, crack: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	var roll := 1.0
	for i in n:
		var t := float(i) / RATE
		var w := randf() * 2.0 - 1.0
		lp = lerpf(lp, w, 0.05)
		lp2 = lerpf(lp2, lp, 0.12)
		if i % 900 == 0:
			roll = randf_range(0.45, 1.0)
		var s := w * exp(-t * 28.0) * crack + lp2 * 4.2 * roll * exp(-t * 1.9) * minf(t * 30.0, 1.0)
		out[i] = s * 0.75 * minf((dur - t) * 4.0, 1.0)
	return out


## scarica elettrica: scoppiettii irregolari
func _crackle(dur: float, vol: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var gate := 0.0
	for i in n:
		if i % 90 == 0:
			gate = 1.0 if randf() < 0.55 else 0.05
		var t := float(i) / n
		out[i] = (randf() * 2.0 - 1.0) * gate * pow(1.0 - t, 1.5) * vol
	return out


## risucchio: un suono che cresce e si interrompe di colpo
func _swell(dur: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / n
		phase += lerpf(55.0, 620.0, t * t) / RATE
		lp = lerpf(lp, randf() * 2.0 - 1.0, 0.04 + 0.4 * t)
		var s := sin(TAU * phase) * 0.45 + sin(TAU * phase * 2.01) * 0.2 + lp * 0.7
		out[i] = s * pow(t, 2.2) * 0.8 * clampf((1.0 - t) * 60.0, 0.0, 1.0)
	return out


## nastro riavvolto: ticchettii di orologio sempre piu' fitti e un lamento che sale
func _rewind(dur: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var beat := 0.0
	for i in n:
		var t := float(i) / n
		phase += lerpf(210.0, 900.0, t * t) * (1.0 + 0.25 * sin(t * 90.0)) / RATE
		beat += lerpf(7.0, 34.0, t) / RATE
		var tick := (randf() * 2.0 - 1.0) * exp(-fposmod(beat, 1.0) * 22.0)
		out[i] = (sin(TAU * phase) * 0.18 + tick * 0.5) * minf(t * 12.0, 1.0) * minf((1.0 - t) * 14.0, 1.0)
	return out


func _drone(f: float, dur: float, noise: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		lp = lerpf(lp, randf() * 2.0 - 1.0, 0.04)
		var s := sin(TAU * f * t) * 0.5 + sin(TAU * f * 1.5 * t) * 0.22 + sin(TAU * f * 2.0 * t) * 0.1 + lp * noise
		out[i] = s * (0.75 + 0.25 * sin(TAU * t / dur)) * 0.55
	return out


func _build() -> void:
	cache["swing"] = _wav(_tone(0, 0, 0.13, 0, 1.0, 0.45, 0.02))
	cache["shot"] = _wav(_mix2(_crackle(0.09, 0.8), _tone(240, 60, 0.18, 0, 0.55, 0.7, 0.001)))
	cache["cock"] = _wav(_cat([_tone(0, 0, 0.03, 0, 1.0, 0.45, 0.001), _tone(0, 0, 0.05, 0, 0.0, 0.0), _tone(1500, 900, 0.04, 2, 0.5, 0.25, 0.001)]))
	# cutscene dell'ufo
	cache["thunder"] = _wav(_thunder(2.2, 1.0))
	cache["boom_big"] = _wav(_mix2(_thunder(2.6, 0.55), _tone(95, 24, 1.8, 0, 0.12, 0.9, 0.003)))
	cache["zap"] = _wav(_crackle(0.22, 0.5))
	cache["rumble"] = _wav(_mix2(_tone(38, 62, 2.6, 1, 0.3, 0.38, 0.9), _tone(57, 45, 2.6, 0, 0.2, 0.4, 1.1)))
	cache["time_open"] = _wav(_mix2(_tone(90, 780, 1.3, 0, 0.06, 0.45, 0.02), _tone(135, 1170, 1.3, 0, 0.0, 0.25, 0.05)))
	cache["time_suck"] = _wav(_swell(1.35))
	cache["rewind"] = _wav(_rewind(2.5))
	cache["searchlight"] = _wav(_mix2(_tone(300, 300, 1.2, 2, 0.05, 0.12, 0.03), _tone(1210, 1190, 1.2, 0, 0.0, 0.16, 0.2)))
	cache["alarm"] = _wav(_cat([_tone(880, 620, 0.22, 2, 0.05, 0.2), _tone(880, 620, 0.22, 2, 0.05, 0.2), _tone(880, 620, 0.22, 2, 0.05, 0.2), _tone(880, 560, 0.3, 2, 0.1, 0.2)]))
	cache["hit"] = _wav(_tone(180, 60, 0.13, 2, 0.35, 0.6))
	cache["slam"] = _wav(_tone(110, 35, 0.35, 1, 0.5, 0.8))
	cache["roll"] = _wav(_tone(0, 0, 0.22, 0, 1.0, 0.35, 0.05))
	cache["hurt"] = _wav(_tone(220, 80, 0.28, 1, 0.3, 0.7))
	cache["kill"] = _wav(_tone(140, 45, 0.4, 1, 0.55, 0.7))
	cache["soul"] = _wav(_tone(700, 1300, 0.09, 0, 0.0, 0.25))
	cache["level"] = _wav(_cat([_tone(400, 400, 0.1, 0, 0.0, 0.4), _tone(500, 500, 0.1, 0, 0.0, 0.4), _tone(650, 650, 0.1, 0, 0.0, 0.4), _tone(820, 820, 0.3, 0, 0.0, 0.45)]))
	cache["bonfire"] = _wav(_cat([_tone(220, 220, 0.5, 0, 0.1, 0.35, 0.1), _tone(330, 330, 0.5, 0, 0.1, 0.3, 0.1)]))
	cache["death"] = _wav(_tone(190, 32, 1.4, 1, 0.25, 0.7, 0.03))
	cache["battito_cuore"] = _wav(_cat([_tone(74, 38, 0.13, 0, 0.12, 0.95, 0.004), _tone(0, 0, 0.12, 0, 0.0, 0.0), _tone(62, 32, 0.2, 0, 0.08, 0.7, 0.004)]))      # il cuore del Carro
	cache["drink"] = _wav(_cat([_tone(200, 320, 0.12, 0, 0.2, 0.4), _tone(200, 320, 0.12, 0, 0.2, 0.4), _tone(200, 360, 0.15, 0, 0.2, 0.4)]))
	cache["roar"] = _wav(_tone(75, 45, 0.7, 1, 0.45, 0.8, 0.05))
	cache["laser_charge"] = _wav(_tone(180, 980, 0.75, 0, 0.08, 0.35, 0.03))
	cache["laser"] = _wav(_tone(820, 420, 2.5, 0, 0.10, 0.32, 0.04))
	cache["page"] = _wav(_tone(0, 0, 0.18, 0, 1.0, 0.25, 0.03))
	# Castel Malora: l'orologio nel taschino del maggiordomo, i suoi passi, il campanello, i vetri, la spinetta
	cache["malora_tic"] = _wav(_cat([_tone(2100, 1500, 0.02, 2, 0.4, 0.35, 0.001), _tone(0, 0, 0.22, 0, 0.0, 0.0), _tone(1500, 1100, 0.02, 2, 0.4, 0.28, 0.001)]))
	cache["malora_passo"] = _wav(_mix2(_tone(92, 48, 0.16, 0, 0.25, 0.8, 0.002), _tone(0, 0, 0.05, 0, 1.0, 0.2, 0.001)))
	cache["malora_cordone"] = _wav(_mix2(_tone(1320, 1316, 1.1, 0, 0.0, 0.3, 0.002), _tone(2790, 2780, 0.8, 0, 0.02, 0.16, 0.002)))
	cache["malora_vetro"] = _wav(_mix2(_crackle(0.55, 0.75), _tone(3100, 1700, 0.4, 0, 0.6, 0.35, 0.001)))
	cache["malora_stonato"] = _wav(_mix2(_tone(196, 190, 0.9, 1, 0.05, 0.25, 0.01), _tone(208, 201, 0.9, 1, 0.05, 0.25, 0.01)))
	for i in 4:
		var fn: float = [440.0, 523.25, 659.25, 880.0][i]
		cache["malora_nota%d" % i] = _wav(_mix2(_tone(fn, fn, 0.8, 0, 0.0, 0.34, 0.003), _tone(fn * 2.0, fn * 2.0, 0.45, 1, 0.0, 0.1, 0.002)))
	cache["buy"] = _wav(_cat([_tone(500, 500, 0.08, 2, 0.0, 0.3), _tone(750, 750, 0.18, 2, 0.0, 0.3)]))
	var f := [55.0, 48.0, 44.0, 52.0, 60.0, 70.0, 40.0]
	var nz := [0.25, 0.3, 0.35, 0.3, 0.2, 0.55, 0.4]
	for i in f.size():
		cache["amb_%d" % i] = _wav(_drone(f[i], 3.0, nz[i]), true)
	cache["amb_dun"] = _wav(_drone(46.0, 3.0, 0.3), true)


## il file audio/<dir>/<nome>.(ogg|wav|mp3) se c'e' (importato da Godot), altrimenti null
func _find(dir: String, name: String) -> AudioStream:
	var key := dir + "/" + name
	if file_cache.has(key):
		return file_cache[key]
	var st: AudioStream = null
	for e in EXT:
		var p := "res://audio/%s/%s.%s" % [dir, name, e]
		if ResourceLoader.exists(p):
			st = load(p) as AudioStream
			if st != null:
				break
	file_cache[key] = st
	return st


## durata in secondi di un file audio (0 se manca)
func durata(dir: String, name: String) -> float:
	var st := _find(dir, name)
	return st.get_length() if st != null else 0.0


func has_file(dir: String, name: String) -> bool:
	return _find(dir, name) != null


## suona un effetto: prima il file audio/sfx/<nome>, poi il suono sintetizzato, poi (se dato) quello di riserva
func play(name: String, vol := 0.0, fallback := "") -> void:
	var st: AudioStream = _find("sfx", name)
	if st == null:
		if cache.has(name):
			st = cache[name]
		elif fallback != "":
			play(fallback, vol)
			return
		else:
			return
	var p: AudioStreamPlayer = null
	for k in players.size():
		rr = (rr + 1) % players.size()
		if not (players[rr] as AudioStreamPlayer).playing:
			p = players[rr]
			break
	if p == null:      # tutti occupati: prima il suono nuovo si perdeva
		p = players[0]
		for q: AudioStreamPlayer in players:
			if q.get_playback_position() > p.get_playback_position():
				p = q
	p.stream = st
	p.volume_db = -7.0 + vol + _db_di("sfx", name) + linear_to_db(maxf(sfx_lin, 0.0001))
	p.pitch_scale = randf_range(0.92, 1.08)
	p.play()


func set_levels(sfx_v: float, amb_v: float) -> void:
	sfx_lin = sfx_v
	amb_lin = amb_v
	if amb != null:
		amb.volume_db = -19.0 + linear_to_db(maxf(amb_lin, 0.0001))
	if mus_cur != null and not mus_hold:
		mus_cur.volume_db = _mus_db()


func _mus_db() -> float:
	return MUS_DB + _db_di("musica", mus_name) + linear_to_db(maxf(amb_lin, 0.0001))


var _volumi: Dictionary = {}
var _volumi_letti := false


## data/volumi.json: {"musica": {"boss_jailer": -3.0}, "sfx": {"swing": -6.0}} = dB in piu' (o in meno) per quel brano/effetto
func _db_di(gruppo: String, nome: String) -> float:
	if not _volumi_letti:
		_volumi_letti = true
		var f := FileAccess.open("res://data/volumi.json", FileAccess.READ)
		if f != null:
			var j: Variant = JSON.parse_string(f.get_as_text())
			if j is Dictionary:
				_volumi = j
	var g: Variant = _volumi.get(gruppo, {})
	if g is Dictionary:
		return float((g as Dictionary).get(nome, 0.0))
	return 0.0


static func _no_loop(st: AudioStream) -> void:
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = false
	elif st is AudioStreamMP3:
		(st as AudioStreamMP3).loop = false


## ripete il brano all'infinito
static func _loop(st: AudioStream) -> void:
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = true
	elif st is AudioStreamMP3:
		(st as AudioStreamMP3).loop = true
	elif st is AudioStreamWAV:
		var w := st as AudioStreamWAV
		if w.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			# la fine del loop e' in campioni: con il formato compresso (QOA) i byte non sono i campioni, quindi si parte dalla durata
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(round(w.get_length() * float(w.mix_rate)))


## il primo brano della lista che ha un file (audio/musica/<nome>); se nessuno ce l'ha, silenzio.
## Il passaggio da un brano all'altro NON e' una dissolvenza: il brano in corso finisce il suo giro e il nuovo parte nello stesso
## istante, senza tagli (un'unica colonna sonora continua). Fanno eccezione i cambi urgenti (morte, titolo, vittoria, fine,
## silenzio, cutscene): quelli sono una dissolvenza veloce. Un brano resta almeno MUS_HOLD_MIN secondi.
const URGENTI := ["titolo", "morte", "vittoria", "fine", "freevillage", "radura"]


func musica(chain: Array, force := false) -> void:
	var pick := ""
	var st: AudioStream = null
	# un brano "<nome>_intro" suona UNA volta sola e poi passa a "<nome>"; esce dal luogo e si riarma
	for k in intro_fatte.keys():
		if not chain.has(k) and intro_fatte[k] == 2:
			intro_fatte.erase(k)
	for n in chain:
		if str(n).ends_with("_intro") and intro_fatte.has(str(n)):
			continue
		var s := _find("musica", str(n))
		if s != null:
			pick = str(n)
			st = s
			break
	if pick == mus_name:
		pend_id += 1                       # si e' tornati al brano in corso: nessun cambio in attesa
		pend_name = "-"
		return
	if pick == pend_name:
		return                             # il cambio e' gia' in attesa della fine del giro
	var now := Time.get_ticks_msec() / 1000.0
	if not force and now - mus_since < MUS_HOLD_MIN:
		return
	var old := mus_cur
	var urgente := force or old == null or not old.playing or st == null or mus_hold or URGENTI.has(pick) or URGENTI.has(mus_name) or mus_name.begins_with("prigione") or mus_name == "boss_jailer"      # uscendo dalla prigione il mondo parte subito
	if not urgente and pick.begins_with("boss"):
		# il boss non aspetta la fine del giro: entra alla PROSSIMA BATTUTA, di colpo e senza dissolvenza (a tempo non serve)
		var bar := _battuta()
		var pos := old.get_playback_position()
		var fino := bar - fmod(pos, bar)
		pend_name = pick
		pend_id += 1
		var mio_b := pend_id
		get_tree().create_timer(maxf(fino, 0.02)).timeout.connect(func() -> void:
			if pend_id == mio_b:
				_avvia(pick, st, false))
		return
	if not urgente:
		var resta := old.stream.get_length() - old.get_playback_position()
		if resta > 0.05:
			pend_name = pick
			pend_id += 1
			var mio := pend_id
			get_tree().create_timer(resta).timeout.connect(func() -> void:
				if pend_id == mio:
					_avvia(pick, st, false))
			return
	# freevillage e il mondo appena usciti dalla prigione entrano di colpo, senza dissolvenza
	_avvia(pick, st, pick != "freevillage" and not (mus_name.begins_with("prigione") or mus_name == "boss_jailer"))


## durata di una battuta (data/musica_tempo.json: {"bpm": 105, "battiti": 4}); i brani devono partire dall'inizio di una battuta
func _battuta() -> float:
	var bpm := 105.0
	var battiti := 4.0
	var f := FileAccess.open("res://data/musica_tempo.json", FileAccess.READ)
	if f != null:
		var j: Variant = JSON.parse_string(f.get_as_text())
		if j is Dictionary:
			bpm = maxf(float(j.get("bpm", bpm)), 20.0)
			battiti = maxf(float(j.get("battiti", battiti)), 1.0)
	return 60.0 / bpm * battiti


func _avvia(pick: String, st: AudioStream, dissolvenza: bool, fade := MUS_FADE) -> void:
	pend_name = "-"
	pend_id += 1
	mus_name = pick
	mus_since = Time.get_ticks_msec() / 1000.0
	var old := mus_cur
	if st != null:
		if pick.ends_with("_intro"):
			_no_loop(st)
			intro_fatte[pick] = 1
			var nome_intro := pick
			get_tree().create_timer(maxf(st.get_length(), 1.0)).timeout.connect(func() -> void: intro_fatte[nome_intro] = 2)
		else:
			_loop(st)
		var nxt: AudioStreamPlayer = mus_b if mus_cur == mus_a else mus_a
		nxt.stream = st
		nxt.volume_db = -60.0 if (dissolvenza or mus_hold) else _mus_db()
		nxt.play()
		if dissolvenza and not mus_hold:
			nxt.create_tween().tween_property(nxt, "volume_db", _mus_db(), fade)
		mus_cur = nxt
	else:
		mus_cur = null
	if old != null and old != mus_cur:
		if dissolvenza:
			var tw := old.create_tween()
			tw.tween_property(old, "volume_db", -60.0, fade)
			tw.tween_callback(old.stop)
		else:
			old.stop()


## una cutscene con la sua musica: la nostra si abbassa fino a tacere e torna quando finisce
func tieni(on: bool) -> void:
	if mus_hold == on:
		return
	mus_hold = on
	if mus_cur != null:
		mus_cur.create_tween().tween_property(mus_cur, "volume_db", -60.0 if on else _mus_db(), 0.6)


## un evento di gameplay chiede un brano per un po' (audio/musica/<nome>): ha la precedenza sul resto
func evento(nome: String, secondi := 60.0) -> void:
	ev_name = nome
	ev_t = secondi


func _process(dt: float) -> void:
	poll_t -= dt
	if poll_t > 0.0:
		return
	poll_t = 0.5
	var m = get_parent()
	if m == null or not ("state" in m) or m.player == null:
		return
	var ch: Variant = Musica.chain(m)
	if ch == null:
		return          # caricamento, dissolvenze, cartelli: il brano in corso continua
	var list: Array = ch
	if ev_t > 0.0:
		ev_t -= 0.5
		list = [ev_name] + list
	musica(list)


func ambient(name: String) -> void:
	if name == cur_amb or not cache.has("amb_" + name):
		return
	cur_amb = name
	amb.stream = cache["amb_" + name]
	amb.play()
