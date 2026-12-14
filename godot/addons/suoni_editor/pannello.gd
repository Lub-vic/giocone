@tool
extends VBoxContainer
## Pannello "Suoni": elenca tutti i suoni del gioco (data/suoni.json + i nemici di Enemy.DEFS), mostra se hanno un file in
## audio/sfx, permette di assegnarne uno (trascinandolo sulla riga o con "Scegli..."), ascoltarlo, toglierlo e regolarne il volume
## (data/volumi.json, campo "sfx"). Il file viene copiato col nome giusto e reimportato da solo.

const DIR := "res://audio/sfx"
const EXT := ["ogg", "wav", "mp3"]
const JSON_SUONI := "res://data/suoni.json"
const JSON_VOLUMI := "res://data/volumi.json"

var righe: Array = []            # {"nome","cat","nodo": Riga}
var cerca := LineEdit.new()
var filtro_cat := OptionButton.new()
var solo_vuoti := CheckBox.new()
var elenco := VBoxContainer.new()
var info := Label.new()
var anteprima := AudioStreamPlayer.new()
var dialogo := EditorFileDialog.new()
var volumi: Dictionary = {}
var nome_scelta := ""
var cat_ids: Array = []
var filtro_scena := OptionButton.new()
var usi: Dictionary = {}          # scena -> {"suoni", "musica", "metodi"} (addons/suoni_editor/usi_scene.gd)
var scene_ids: Array = []
var ascolta := Button.new()
var seq: Array = []
var seq_t := 0.0
var seq_i := 0
var seq_on := false
var ascolta := Button.new()
var registro := TextEdit.new()
var seq: Array = []
var seq_t := 0.0
var seq_i := 0
var seq_on := false


func _ready() -> void:
	custom_minimum_size = Vector2(380, 300)
	var top := HBoxContainer.new()
	cerca.placeholder_text = "Cerca..."
	cerca.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cerca.clear_button_enabled = true
	cerca.text_changed.connect(func(_t: String) -> void: _filtra())
	top.add_child(cerca)
	var ag := Button.new()
	ag.text = "Aggiorna"
	ag.pressed.connect(_ricostruisci)
	top.add_child(ag)
	add_child(top)
	var t2 := HBoxContainer.new()
	filtro_cat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filtro_cat.item_selected.connect(func(_i: int) -> void: _filtra())
	t2.add_child(filtro_cat)
	solo_vuoti.text = "Senza file"
	solo_vuoti.toggled.connect(func(_b: bool) -> void: _filtra())
	t2.add_child(solo_vuoti)
	add_child(t2)
	filtro_scena.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filtro_scena.tooltip_text = "Mostra solo i suoni usati in una cutscene (e la sua musica)"
	filtro_scena.item_selected.connect(func(_i: int) -> void: _filtra())
	add_child(filtro_scena)
	ascolta.text = "▶  Ascolta i suoni della scena in sequenza (ai loro secondi)"
	ascolta.disabled = true
	ascolta.pressed.connect(_sequenza)
	add_child(ascolta)
	ascolta.text = "▶  Ascolta i suoni della scena in sequenza (ai loro secondi)"
	ascolta.disabled = true
	ascolta.pressed.connect(_sequenza)
	add_child(ascolta)
	registro.editable = false
	registro.custom_minimum_size = Vector2(0, 170)
	registro.add_theme_font_size_override("font_size", 15)
	registro.placeholder_text = "Qui resta l'elenco dei suoni dell'ultima riproduzione (secondo, nome, file, sintetizzato o muto)."
	registro.tooltip_text = "Si puo' selezionare e copiare"
	add_child(registro)
	info.add_theme_font_size_override("font_size", 15)
	info.modulate = Color(1, 1, 1, 0.65)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(info)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	elenco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(elenco)
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(sc)
	add_child(anteprima)
	dialogo.file_mode = EditorFileDialog.FILE_MODE_OPEN_FILE
	dialogo.access = EditorFileDialog.ACCESS_FILESYSTEM
	dialogo.filters = PackedStringArray(["*.ogg, *.wav, *.mp3 ; Audio"])
	dialogo.title = "Scegli il file audio"
	dialogo.file_selected.connect(func(p: String) -> void: assegna(nome_scelta, p))
	add_child(dialogo)
	get_window().files_dropped.connect(_da_sistema)
	EditorInterface.get_resource_filesystem().filesystem_changed.connect(_ricostruisci)
	_ricostruisci()


# ---------------------------------------------------------------- elenco

func _leggi_json(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	return JSON.parse_string(f.get_as_text())


func _tipi_nemici() -> Array:
	var out: Array = []
	var sc: Script = load("res://scripts/enemy.gd")
	if sc != null:
		var m: Dictionary = sc.get_script_constant_map()
		if m.has("DEFS"):
			for k in (m["DEFS"] as Dictionary).keys():
				out.append(str(k))
	out.sort()
	return out


func _ricostruisci() -> void:
	for c in elenco.get_children():
		elenco.remove_child(c)
		c.queue_free()
	righe.clear()
	var dati: Variant = _leggi_json(JSON_SUONI)
	var v: Variant = _leggi_json(JSON_VOLUMI)
	volumi = v if v is Dictionary else {}
	if not (dati is Dictionary):
		info.text = "data/suoni.json non leggibile"
		return
	var noti := {}
	var cats: Array = []   # [id, titolo]
	var voci_cat: Array = []
	for c in (dati as Dictionary).get("categorie", []):
		cats.append([str(c["id"]), str(c["titolo"])])
		var lst: Array = []
		for vv in c["voci"]:
			lst.append([str(vv["nome"]), str(vv.get("desc", "")), str(vv.get("riserva", ""))])
		voci_cat.append(lst)
	# nemici: colpo_<tipo> e morte_<tipo> da Enemy.DEFS
	var nem: Dictionary = (dati as Dictionary).get("nemici", {})
	var tipi := _tipi_nemici()
	for chiave in ["colpo", "morte"]:
		if not nem.has(chiave):
			continue
		var cfg: Dictionary = nem[chiave]
		var lst: Array = [[str(cfg["predefinito"]), "%s: suono predefinito di tutti i nemici" % str(cfg["desc"]), ""]]
		for t in tipi:
			lst.append([str(cfg["prefisso"]) + str(t), "%s: %s" % [str(cfg["desc"]), str(t)], str(cfg["predefinito"])])
		cats.append(["nemici_" + chiave, "Nemici: " + ("colpo subito" if chiave == "colpo" else "morte")])
		voci_cat.append(lst)
	# file presenti ma non collegati a nessun nome
	for i in cats.size():
		for e in voci_cat[i]:
			noti[e[0]] = true
	var orfani: Array = []
	for f in DirAccess.get_files_at(DIR):
		if f.get_extension().to_lower() in EXT and not noti.has(f.get_basename()):
			orfani.append([f.get_basename(), "file non collegato a nessuna azione (nome sbagliato?)", ""])
	if not orfani.is_empty():
		cats.append(["orfani", "File non collegati"])
		voci_cat.append(orfani)
	# dove si usano nelle cutscene (dalle timeline Regia)
	usi = load("res://addons/suoni_editor/usi_scene.gd").leggi()
	var dove := {}      # nome -> "scena 0.4s, 7.1s; altra 2s"
	for sc: String in usi:
		var per_nome := {}
		for e in usi[sc]["suoni"]:
			if str(e[1]) == "":
				continue      # evento senza nome: non e' un suono (vedi SUONI_SCENE.md)
			if not per_nome.has(e[1]):
				per_nome[e[1]] = []
			(per_nome[e[1]] as Array).append(str(snappedf(e[0], 0.1)) + "s")
		for n: String in per_nome:
			var parti: Array = per_nome[n]
			dove[n] = str(dove.get(n, "")) + ("; " if dove.has(n) else "") + sc + " " + ", ".join(parti.slice(0, 4)) + ("…" if parti.size() > 4 else "")
	var solo_cut: Array = []
	for n: String in dove:
		if not noti.has(n):
			solo_cut.append([n, "usato solo nelle cutscene, non elencato in suoni.json", ""])
	if not solo_cut.is_empty():
		cats.append(["solo_cutscene", "Solo nelle cutscene (non elencati)"])
		voci_cat.append(solo_cut)
	var prec_scena: String = scene_ids[filtro_scena.selected] if filtro_scena.selected >= 0 and filtro_scena.selected < scene_ids.size() else ""
	filtro_scena.clear()
	scene_ids = [""]
	filtro_scena.add_item("Tutte le scene")
	for sc: String in usi:
		var tot_s: int = (usi[sc]["suoni"] as Array).size()
		var mus: int = (usi[sc]["musica"] as Array).size()
		filtro_scena.add_item("Scena: %s  (%d suoni%s)" % [sc, tot_s, ", musica" if mus > 0 else ""])
		scene_ids.append(sc)
	filtro_scena.select(maxi(scene_ids.find(prec_scena), 0))
	var prec := filtro_cat.selected
	var prec_id: String = cat_ids[prec] if prec >= 0 and prec < cat_ids.size() else ""
	filtro_cat.clear()
	cat_ids = [""]
	filtro_cat.add_item("Tutte le categorie")
	var con_file := 0
	var tot := 0
	for i in cats.size():
		filtro_cat.add_item(str(cats[i][1]))
		cat_ids.append(cats[i][0])
		var t := Label.new()
		t.text = str(cats[i][1])
		t.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
		t.set_meta("titolo_cat", cats[i][0])
		elenco.add_child(t)
		for e in voci_cat[i]:
			var r := Riga.new()
			r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			elenco.add_child(r)
			r.setup(self, str(e[0]), str(e[1]) + ((" · SCENE: " + str(dove[e[0]])) if dove.has(e[0]) else ""), str(e[2]))
			righe.append({"nome": e[0], "cat": cats[i][0], "nodo": r})
			tot += 1
			if r.file != "":
				con_file += 1
	filtro_cat.select(maxi(cat_ids.find(prec_id), 0))
	info.text = "%d suoni, %d con un file. Trascina un audio sulla riga, oppure «Scegli». Senza file suona quello sintetizzato (o di riserva)." % [tot, con_file]
	_filtra()


func _filtra() -> void:
	var q := cerca.text.strip_edges().to_lower()
	var cat: String = cat_ids[filtro_cat.selected] if filtro_cat.selected >= 0 and filtro_cat.selected < cat_ids.size() else ""
	var visibili := {}
	var scena: String = scene_ids[filtro_scena.selected] if filtro_scena.selected >= 0 and filtro_scena.selected < scene_ids.size() else ""
	var in_scena := {}
	if scena != "" and usi.has(scena):
		for e in usi[scena]["suoni"]:
			if str(e[1]) == "":
				continue
			in_scena[str(e[1])] = true
		var mus: Array = []
		for e in usi[scena]["musica"]:
			mus.append("%ss %s" % [str(snappedf(e[0], 0.1)), str(e[1]).get_file()])
		var met: Array = []
		for e in usi[scena]["metodi"]:
			if not met.has(str(e[1])):
				met.append(str(e[1]))
		info.text = "%s — musica: %s%s" % [scena, ", ".join(mus) if not mus.is_empty() else "nessuna", ("  |  il codice sceglie i suoni di: " + ", ".join(met)) if not met.is_empty() else ""]
	if ascolta != null:      # dopo un ricaricamento a caldo del plugin il pulsante non esiste finche' non lo si riattiva
		ascolta.disabled = scena == "" or not usi.has(scena)
	ascolta.disabled = scena == "" or not usi.has(scena)
	for r in righe:
		var n: Riga = r["nodo"]
		var ok: bool = (cat == "" or r["cat"] == cat) and (not solo_vuoti.button_pressed or n.file == "") and (scena == "" or in_scena.has(str(r["nome"])))
		if ok and q != "":
			ok = str(r["nome"]).to_lower().contains(q) or n.desc.to_lower().contains(q)
		n.visible = ok
		if ok:
			visibili[r["cat"]] = true
	for c in elenco.get_children():
		if c.has_meta("titolo_cat"):
			c.visible = visibili.has(c.get_meta("titolo_cat"))


# ---------------------------------------------------------------- azioni

func file_di(nome: String) -> String:
	for e in EXT:
		var p := "%s/%s.%s" % [DIR, nome, e]
		if FileAccess.file_exists(p):
			return p
	return ""


func scegli(nome: String) -> void:
	nome_scelta = nome
	dialogo.popup_file_dialog()


func assegna(nome: String, sorgente: String) -> void:
	var ext := sorgente.get_extension().to_lower()
	if not ext in EXT:
		info.text = "Formato non valido: servono .ogg, .wav o .mp3 (%s)" % sorgente.get_file()
		return
	var dest := "%s/%s.%s" % [DIR, nome, ext]
	var src_abs := ProjectSettings.globalize_path(sorgente) if sorgente.begins_with("res://") else sorgente
	var dst_abs := ProjectSettings.globalize_path(dest)
	if src_abs.simplify_path() != dst_abs.simplify_path():
		_togli_file(nome)
		var err := DirAccess.copy_absolute(src_abs, dst_abs)
		if err != OK:
			info.text = "Copia fallita (%s): %s" % [error_string(err), sorgente.get_file()]
			return
	info.text = "%s ← %s (reimporto...)" % [nome, sorgente.get_file()]
	EditorInterface.get_resource_filesystem().scan()


func _togli_file(nome: String) -> void:
	for e in EXT:
		var p := ProjectSettings.globalize_path("%s/%s.%s" % [DIR, nome, e])
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
		if FileAccess.file_exists(p + ".import"):
			DirAccess.remove_absolute(p + ".import")


func rimuovi(nome: String) -> void:
	_togli_file(nome)
	info.text = "%s: file tolto, torna il suono di riserva" % nome
	EditorInterface.get_resource_filesystem().scan()


## dove sta il suono sintetizzato di una voce (scritto da scripts/esporta_sintetici.gd), "" se non ce n'e'
func sintetico(nome: String) -> String:
	var p := ProjectSettings.globalize_path("res://").path_join("../archivio audio/sintetici/%s.wav" % nome).simplify_path()
	return p if FileAccess.file_exists(p) else ""


## cosa si sente davvero per questa voce: {"tipo": "file"|"sintetico"|"riserva"|"muto", "path": ..., "nome": nome di chi suona}
func risolvi(nome: String, riserva := "") -> Dictionary:
	var p := file_di(nome)
	if p != "":
		return {"tipo": "file", "path": p, "nome": nome}
	p = sintetico(nome)
	if p != "":
		return {"tipo": "sintetico", "path": p, "nome": nome}
	if riserva != "":
		var r := risolvi(riserva)
		if r["tipo"] != "muto":
			return {"tipo": "riserva", "path": r["path"], "nome": riserva}
	return {"tipo": "muto", "path": "", "nome": nome}


func suona(nome: String, riserva := "") -> void:
	var r := risolvi(nome, riserva)
	var p: String = r["path"]
	if p == "":
		info.text = "%s: nessun file e nessun suono sintetizzato, nel gioco non si sente niente" % nome
		return
	var st: AudioStream = null
	if p.begins_with("res://"):
		if ResourceLoader.exists(p):
			st = ResourceLoader.load(p) as AudioStream
	else:
		st = AudioStreamWAV.load_from_file(p)
	if st == null:
		info.text = "%s non ancora importato: riprova tra un attimo" % p.get_file()
		return
	if r["tipo"] == "sintetico":
		info.text = "%s: suona il SINTETIZZATO (non c'e' un file): e' questo che il tuo campione sostituira'" % nome
	elif r["tipo"] == "riserva":
		info.text = "%s: non ha file ne' sintetico, suona la riserva «%s»" % [nome, r["nome"]]
	anteprima.stream = st
	anteprima.volume_db = volume_di(nome)
	anteprima.play()


func volume_di(nome: String) -> float:
	var g: Variant = volumi.get("sfx", {})
	return float((g as Dictionary).get(nome, 0.0)) if g is Dictionary else 0.0


func imposta_volume(nome: String, db: float) -> void:
	if not (volumi.get("sfx") is Dictionary):
		volumi["sfx"] = {}
	if absf(db) < 0.05:
		(volumi["sfx"] as Dictionary).erase(nome)
	else:
		(volumi["sfx"] as Dictionary)[nome] = snappedf(db, 0.5)
	var f := FileAccess.open(JSON_VOLUMI, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(volumi, "  ") + "\n")


func _da_sistema(files: PackedStringArray) -> void:
	if not is_visible_in_tree() or files.is_empty():
		return
	var mp := get_global_mouse_position()
	for r in righe:
		var n: Riga = r["nodo"]
		if n.is_visible_in_tree() and n.get_global_rect().has_point(mp):
			assegna(str(r["nome"]), files[0])
			return
	info.text = "Rilascia il file sopra la riga del suono da assegnare."


# ---------------------------------------------------------------- riga

class Riga extends PanelContainer:
	var pan
	var nome := ""
	var desc := ""
	var riserva := ""
	var file := ""
	var stato: Label
	var slider: HSlider
	var val: Label

	func setup(p, n: String, d: String, r: String) -> void:
		pan = p
		nome = n
		desc = d
		riserva = r
		file = p.file_di(n)
		tooltip_text = "%s\n%s" % [n, d]
		var v := VBoxContainer.new()
		add_child(v)
		var h1 := HBoxContainer.new()
		v.add_child(h1)
		var et := Label.new()
		et.text = n
		et.add_theme_font_size_override("font_size", 17)
		et.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		et.clip_text = true
		et.mouse_filter = Control.MOUSE_FILTER_PASS
		h1.add_child(et)
		var b_play := Button.new()
		b_play.text = "▶"
		b_play.tooltip_text = "Anteprima"
		b_play.disabled = p.risolvi(n, r)["tipo"] == "muto"
		b_play.pressed.connect(func() -> void: pan.suona(nome, riserva))
		h1.add_child(b_play)
		var bs := Button.new()
		bs.text = "Scegli…"
		bs.pressed.connect(func() -> void: pan.scegli(nome))
		h1.add_child(bs)
		var b_rimuovi := Button.new()
		b_rimuovi.text = "✕"
		b_rimuovi.tooltip_text = "Togli il file (torna il suono di riserva)"
		b_rimuovi.disabled = file == ""
		b_rimuovi.pressed.connect(func() -> void: pan.rimuovi(nome))
		h1.add_child(b_rimuovi)
		stato = Label.new()
		stato.add_theme_font_size_override("font_size", 14)
		stato.clip_text = true
		stato.mouse_filter = Control.MOUSE_FILTER_PASS
		if file != "":
			stato.text = "● %s  —  %s" % [file.get_file(), d]
			stato.add_theme_color_override("font_color", Color(0.55, 0.9, 0.55))
		else:
			var ris: Dictionary = p.risolvi(n, r)
			var rs: String = {"sintetico": "● SINTETIZZATO (ascoltabile con ▶): sostituiscilo con un campione", "riserva": "○ riserva: " + str(ris["nome"]), "muto": "✖ MUTO: nessun file e nessun sintetico"}[ris["tipo"]]
			stato.text = "%s  —  %s" % [rs, d]
			stato.add_theme_color_override("font_color", {"sintetico": Color(0.95, 0.75, 0.35), "riserva": Color(0.62, 0.62, 0.66), "muto": Color(0.95, 0.45, 0.4)}[ris["tipo"]])
		v.add_child(stato)
		var h2 := HBoxContainer.new()
		v.add_child(h2)
		var lv := Label.new()
		lv.text = "dB"
		lv.add_theme_font_size_override("font_size", 11)
		h2.add_child(lv)
		slider = HSlider.new()
		slider.min_value = -24.0
		slider.max_value = 12.0
		slider.step = 0.5
		slider.value = p.volume_di(n)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.custom_minimum_size.x = 80
		h2.add_child(slider)
		val = Label.new()
		val.custom_minimum_size.x = 38
		val.add_theme_font_size_override("font_size", 11)
		val.text = "%+.1f" % slider.value
		h2.add_child(val)
		slider.value_changed.connect(func(x: float) -> void: val.text = "%+.1f" % x)
		slider.drag_ended.connect(func(ch: bool) -> void:
			if ch:
				pan.imposta_volume(nome, slider.value))
		var rs2 := Button.new()
		rs2.text = "0"
		rs2.tooltip_text = "Volume a 0 dB"
		rs2.pressed.connect(func() -> void:
			slider.value = 0.0
			pan.imposta_volume(nome, 0.0))
		h2.add_child(rs2)

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		if data is Dictionary and (data as Dictionary).get("type", "") == "files":
			for f in (data as Dictionary).get("files", []):
				if str(f).get_extension().to_lower() in ["ogg", "wav", "mp3"]:
					return true
		return false

	func _drop_data(_at: Vector2, data: Variant) -> void:
		for f in (data as Dictionary).get("files", []):
			if str(f).get_extension().to_lower() in ["ogg", "wav", "mp3"]:
				pan.assegna(nome, str(f))
				return


# ---------------------------------------------------------------- ascolto di una scena

## suona di seguito i suoni della scena scelta, ognuno al suo secondo; in alto si legge cosa entra e quando,
## e nel registro qui sotto resta l'elenco completo anche a riproduzione finita
func _sequenza() -> void:
	if seq_on:
		_ferma_seq("Fermato.")
		return
	var scena: String = scene_ids[filtro_scena.selected] if filtro_scena.selected >= 0 and filtro_scena.selected < scene_ids.size() else ""
	if scena == "" or not usi.has(scena):
		return
	seq = (usi[scena]["suoni"] as Array).duplicate()
	if seq.is_empty():
		info.text = "%s: nessun suono sulla timeline (solo il codice)." % scena
		return
	seq_t = 0.0
	seq_i = 0
	seq_on = true
	registro.text = "Scena: %s\n" % scena
	ascolta.text = "■  Ferma"
	set_process(true)


func _ferma_seq(msg: String) -> void:
	seq_on = false
	ascolta.text = "▶  Ascolta i suoni della scena in sequenza (ai loro secondi)"
	info.text = msg
	set_process(false)


func _process(dt: float) -> void:
	if not seq_on:
		return
	seq_t += dt
	while seq_i < seq.size() and float(seq[seq_i][0]) <= seq_t:
		var nome := str(seq[seq_i][1])
		var r := risolvi(nome)
		var stato: String = {"file": "", "sintetico": "   (sintetizzato)", "riserva": "   (riserva)", "muto": "   (MUTO)"}[r["tipo"]]
		suona(nome)
		info.text = "%.1f s  →  %s%s" % [float(seq[seq_i][0]), nome, stato]
		registro.text += "%6.1f s   %s%s\n" % [float(seq[seq_i][0]), nome, stato]
		registro.scroll_vertical = 100000
		seq_i += 1
	if seq_i >= seq.size() and seq_t > float(seq[seq.size() - 1][0]) + 3.0:
		registro.text += "— fine —\n"
		_ferma_seq("Finito: l'elenco resta qui sotto.")


# ---------------------------------------------------------------- ascolto di una scena

## suona di seguito i suoni della scena scelta, ognuno al suo secondo; in alto si legge cosa entra e quando
func _sequenza() -> void:
	if seq_on:
		_ferma_seq("Fermato.")
		return
	var scena: String = scene_ids[filtro_scena.selected] if filtro_scena.selected >= 0 and filtro_scena.selected < scene_ids.size() else ""
	if scena == "" or not usi.has(scena):
		return
	seq = (usi[scena]["suoni"] as Array).duplicate()
	if seq.is_empty():
		info.text = "%s: nessun suono sulla timeline (solo il codice)." % scena
		return
	seq_t = 0.0
	seq_i = 0
	seq_on = true
	ascolta.text = "■  Ferma"
	set_process(true)


func _ferma_seq(msg: String) -> void:
	seq_on = false
	ascolta.text = "▶  Ascolta i suoni della scena in sequenza (ai loro secondi)"
	info.text = msg
	set_process(false)


func _process(dt: float) -> void:
	if not seq_on:
		return
	seq_t += dt
	while seq_i < seq.size() and float(seq[seq_i][0]) <= seq_t:
		var nome := str(seq[seq_i][1])
		var ha := file_di(nome) != ""
		suona(nome)
		info.text = "%.1f s  →  %s%s" % [float(seq[seq_i][0]), nome, "" if ha else "   (senza file)"]
		seq_i += 1
	if seq_i >= seq.size() and seq_t > float(seq[seq.size() - 1][0]) + 3.0:
		_ferma_seq("Finito.")
