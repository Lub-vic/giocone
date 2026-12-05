class_name W3DCineEdit
extends RefCounted
## EDITOR DI CUTSCENE (F6 nel mondo aperto). Lavora su W3DCine. TUTTE le modifiche si salvano da sole nella scena di Godot
## della cutscene (CineRegia.PATHS, la stessa timeline che si modifica nell'editor di Godot); nel gioco
## esportato in user://cutscenes.json.
## Timeline in basso: una riga per traccia (cam, ufo, hero...), i quadratini sono i KEYFRAME (chiavi), la barra rossa e' il tempo attuale.
## Pannello a sinistra: i valori della chiave scelta. Aiuto in alto a destra.

const HELP := ["TIMELINE: ogni BARRA e' quanto una cosa resta in scena; i rombi sono i keyframe.",
	"CLIC su una barra = sceglila (MAIUSC = piu' barre). TRASCINALA per spostarla",
	"I ROMBI si prendono al centro della riga; sopra o sotto prendi la barra",
	"TRASCINA I BORDI per allungarla o accorciarla (ALT = senza aggancio)",
	"CLIC sul righello = sposta la linea rossa | CLIC DESTRO = menu",
	"S = TAGLIA le barre scelte sulla linea rossa (camera: nuova ripresa)",
	"CANC = elimina la barra scelta (o il keyframe, se hai scelto un rombo)",
	"CTRL+Z annulla | CTRL+Y ripeti",
	"CTRL+C copia | CTRL+X taglia | CTRL+V incolla sulla linea | CTRL+D duplica",
	"ROTELLA = scorri le righe | CTRL+ROTELLA = zoom | MAIUSC+ROTELLA = avanti/indietro",
	"Trascina il bordo in alto della timeline per ingrandirla",
	"VALORI a sinistra: clic su una riga, poi ROTELLA (o - e +); MAIUSC x10, CTRL /10",
	"K nuovo keyframe | M sposta il keyframe sulla linea | , e . keyframe prima/dopo",
	"Z inquadra l'oggetto | X portalo davanti alla camera | TAB cambia riga",
	"SPAZIO play/pausa | P anteprima | F camera libera (WASD QE, tasto dx) | C cattura",
	"PAG SU/GIU' velocita' | H aiuto | V valori | ESC esci | CTRL+Backspace originale"]
const LBL := {"mira": "GUARDA VERSO", "chiarore": "CHIARORE (0-1)", "t": "TEMPO (s)", "a": "RIFERIMENTO", "f": "ZOOM (fov)", "m": "MODO (0 alto, 1 libera)", "e": "CURVA (0-3)",
	"cut": "TAGLIO (1 = secco)", "v": "VISIBILE (1/0)", "s": "SCALA", "al": "INTENSITA' (0-1)", "giro": "ROTAZIONE (rad)", "forza": "ENERGIA BOLLA", "alto": "ALLUNGAMENTO",
	"taglio": "DISSOLVI DAVANTI (dist.)", "auto": "CAMERA DEL GIOCO (1/0)", "vol": "VOLUME (dB)", "g": "SPESSORE", "raggio": "RAGGIO", "dove": "DOVE",
	"tempesta": "TEMPESTA (0-1)", "tempo_fermo": "TEMPO FERMO (0-1)", "lente": "LENTE (0-1)", "pietre": "PIETRE IN ARIA (0-1)", "caduta": "PIETRE CADONO (0-1)",
	"risucchio": "PIETRE RISUCCHIATE", "impronta": "IMPRONTA A TERRA", "terra": "FULMINI A TERRA /s", "dal_cielo": "SAETTE DAL CIELO /s",
	"di_lato": "SCARICHE DI LATO /s", "sulla_bolla": "ARCHI SULLA BOLLA", "nel_punto": "SCINTILLE NEL PUNTO /s", "sullo_scafo": "ARCHI SULLO SCAFO /s",
	"sull_impronta": "ARCHI A TERRA /s", "echi": "ECHI DELL'UFO (0-1)", "eco_scala": "ECHI CHE SI ALLARGANO", "sfarfallio": "SFARFALLIO (0-1)",
	"tremito": "TREMITO", "fumo": "FUMO (1/0)", "fuoco": "FUOCO (1/0)", "luce_risucchiata": "LUCE RISUCCHIATA (1/0)", "braci": "BRACI (1/0)", "w": "PESO (0-1)",
	"braccia": "BRACCIA AL CIELO (0-1)", "bocca": "MANO ALLA BOCCA (0-1)", "stretta": "LIBRO AL PETTO (0-1)", "presa": "MANI CHE AFFERRANO (0-1)", "testa": "TESTA IN SU (rad)", "occhi": "OCCHI (0 stretti, 2 sbarrati)", "sguardo": "SGUARDO (-1..1)", "portale": "LUCE DEL DOLMEN", "morti": "MORTI CHE SI ALZANO (0-1)", "crepe": "CREPE ACCESE (0-1)", "disturbo": "DISTURBO (0-1)", "sfocatura": "SFOCATURA", "velo": "NEVE (0-1)", "buio": "BUIO (0-1)", "mano": "CAMERA A MANO", "strappo": "STRAPPI (0-1)", "luce": "LUCE DELLA PORTA", "sun": "LUCE SOLE", "fog": "NEBBIA", "k": "TIPO", "n": "NUMERO", "d": "DURATA (s)", "x": "TESTO", "grande": "GRANDE (1) O PICCOLO (0)", "da": "DAL NERO (1) O AL NERO (0)"}
const L3 := {"mira_o": ["MIRA SPOSTATA X", "MIRA ALTEZZA", "MIRA SPOSTATA Z"], "o": ["POSIZIONE X", "ALTEZZA", "POSIZIONE Z"], "r": ["PITCH su/giu", "YAW gira", "ROLLIO"], "c": ["COLORE R", "COLORE G", "COLORE B"]}
const TOP := 11.0
const COL_W := 158.0

var c: W3DCine
var tr := 0                     # traccia selezionata
var ki := 0                     # chiave selezionata
var fi := 0                     # campo selezionato
var fly := false
var fp := Vector3.ZERO
var fr := Vector3.ZERO
var layer: CanvasLayer
var pn: Control
var hp: Control
var tl: Control
var hdr := ""
var fy0 := 0.0
var f0 := 0                    # primo valore visibile nel pannello (scorre col valore scelto)
var msg := ""
var drag := false
var preview := false
var ui_hp := false
# timeline a barre
const BAR_H := 13.0            # la fila dei pulsanti
const RULER_H := 9.0
const HEAD_W := 70.0           # la colonna dei nomi
const ROW_H := 10.0
const EDGE := 3.0              # quanto vicino a un bordo lo si afferra
const END_PAD := 9.0           # margine a destra: anche il bordo di chi arriva in fondo si deve poter afferrare
const EV_ROWS := 4             # quante righe al massimo per un genere di eventi, per non sovrapporli
var history := CineClips.History.new()
var sel: Array = []            # chiavi iniziali delle barre scelte, con la riga: {track, key}
var key_mode := false          # e' scelto un singolo keyframe (rombo): CANC toglie quello
var view_t0 := 0.0
var view_span := 10.0
var scroll := 0
var tl_h := 120.0
var grab := {}                 # trascinamento in corso
var clipboard: Array = []
var snap_on := true
var menu: PopupMenu
var lengths := {}              # durata dei file audio, letta una volta
var merge_key := ""
var merge_at := 0


func setup(cine: W3DCine) -> void:
	c = cine
	layer = CanvasLayer.new()
	layer.layer = 95
	c.gm.add_child(layer)
	var vs: Vector2 = c.gm.get_viewport().get_visible_rect().size
	pn = Control.new()
	pn.position = Vector2(3, 3)
	tl_h = clampf(vs.y * 0.47, 90.0, vs.y - 90.0)
	view_span = float(c.cut["dur"])
	history.start(c.cut)
	pn.size = Vector2(COL_W * 2.0 + 4.0, vs.y - tl_h - 6.0)      # i valori stanno su due colonne
	pn.mouse_filter = Control.MOUSE_FILTER_STOP
	pn.draw.connect(_draw_pn)
	pn.gui_input.connect(_pn_input)
	layer.add_child(pn)
	hp = Control.new()
	hp.size = Vector2(vs.x - 205, HELP.size() * 9.0 + 8.0)
	hp.position = Vector2(202, 3)
	hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp.visible = false
	hp.draw.connect(_draw_hp)
	layer.add_child(hp)
	tl = Control.new()
	tl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tl.offset_top = -tl_h
	tl.mouse_filter = Control.MOUSE_FILTER_STOP
	tl.draw.connect(_draw_tl)
	tl.gui_input.connect(_tl_input)
	tl.clip_contents = true
	layer.add_child(tl)
	menu = PopupMenu.new()
	menu.add_theme_font_size_override("font_size", 8)
	menu.add_theme_constant_override("v_separation", 1)
	menu.id_pressed.connect(_menu_pick)
	layer.add_child(menu)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if layer != null and is_instance_valid(layer):
		layer.queue_free()


func names() -> Array:
	return c._tracks().keys()


func keys() -> Array:
	return c._tracks()[names()[tr]]


func cur() -> Variant:
	var k := keys()
	return k[ki] if ki >= 0 and ki < k.size() else null


## rimette in ordine di tempo le righe senza scambiare cio' che cade nello stesso istante (annullando torna identico)
func _sort() -> void:
	for arr: Array in c._tracks().values():
		CineClips.sort_keys(arr)


## modifica fatta: salva subito e ricorda il passo (per annullare). "merge" = e' la stessa modifica di un attimo fa
func _touch(merge := false) -> void:
	history.push(c.cut, merge)
	_save()
	msg = "SALVATO (CTRL+Z PER ANNULLARE)"


func _save() -> void:
	W3DCine.save_all({c.id: c.cut})      # la scena di Godot della cutscene (CineRegia.PATHS)


func _undo(way: int) -> void:
	if not history.step(c.cut, way):
		msg = "NIENTE DA ANNULLARE" if way < 0 else "NIENTE DA RIPETERE"
		return
	sel.clear()
	merge_key = ""
	_sort()
	tr = clampi(tr, 0, names().size() - 1)
	ki = clampi(ki, 0, maxi(keys().size() - 1, 0))
	_save()
	c.seek(minf(c.t, float(c.cut["dur"])))
	msg = ("ANNULLATO" if way < 0 else "RIPETUTO") + "  (%d/%d)" % [history.at, history.states.size() - 1]


func fields() -> Array:
	var out: Array = []
	var k: Variant = cur()
	if k == null:
		return out
	var ks: Array = (k as Dictionary).keys()
	ks.sort()
	ks.erase("t")
	ks.erase(CineClips.CUT_MARK)
	ks.push_front("t")
	if names()[tr] == "cam" and int(k.get("m", 0)) == 1 and not k.has("mira"):
		ks.append("mira")    # ogni inquadratura libera puo' puntare un bersaglio (si scrive solo se la si cambia)
	for n in ks:
		var v: Variant = k.get(n, "")
		if v is Array:
			for i in (v as Array).size():
				out.append([n, i])
		elif v is float or v is int or (n == "a" and v is String) or (n == "f" and v is String) or (n == "x" and v is String) or (n == "n" and v is String) or (n == "mira" and v is String):
			out.append([n, -1])
	return out


func _label(n: String, i: int) -> String:
	if names()[tr] == "musica":
		return {"f": "FILE AUDIO", "vol": "VOLUME (0-100 %)", "from": "PARTI DAL SECONDO (brano)", "fade": "DISSOLVENZA (s)"}.get(n, LBL.get(n, n))
	if i >= 0 and n == "c":
		return L3["c"][i]
	if n == "a" and cur() != null and str((cur() as Dictionary).get("k", "")) == "flash":
		return "FORZA DEL LAMPO"
	if n == "n" and cur() != null and str((cur() as Dictionary).get("k", "")) == "snd":
		return "SUONO"
	if i >= 0 and L3.has(n):
		return L3[n][i]
	if n == "e" and names()[tr] == "env":
		return "LUCE AMBIENTE"
	return LBL.get(n, n)


func _adjust(dir: float, mult: float) -> void:
	var fl := fields()
	if fl.is_empty():
		return
	fi = clampi(fi, 0, fl.size() - 1)
	var k: Dictionary = cur()
	var n: String = fl[fi][0]
	var i: int = fl[fi][1]
	if n == "mira":
		var tg: Array = [""] + c.anchors.keys() + c.acts.keys()
		k["mira"] = tg[(tg.find(str(k.get("mira", ""))) + int(dir) + tg.size()) % tg.size()]
		if str(k["mira"]) != "" and not k.has("mira_o"):
			k["mira_o"] = [0.0, 0.0, 0.0]
	elif n == "n" and k[n] is String:
		var snds: Array = c.gm.sfx_node.cache.keys()
		snds.sort()
		k[n] = snds[(snds.find(str(k[n])) + int(dir) + snds.size()) % snds.size()]
	elif n == "x" and k[n] is String and str(k.get("k", "")) == "cartello":
		var sg: Array = ["WARNING", "OVERLOAD", "DANGER", "CRITICAL", "FIGHT!"]
		k["x"] = sg[(sg.find(str(k["x"])) + int(dir) + sg.size()) % sg.size()]
	elif n == "x" and k[n] is String:
		var tx: Array = ["????", "?!", "...", "!!!", "??"]
		var jx: int = tx.find(str(k["x"]))
		k["x"] = tx[(jx + int(dir) + tx.size()) % tx.size()]
	elif n == "f" and k[n] is String:
		var opts2: Array = []
		for fn in DirAccess.get_files_at("res://audio"):
			if fn.get_extension() in ["mp3", "ogg", "wav"]:
				opts2.append("res://audio/" + fn)
		if not opts2.is_empty():
			var j2: int = opts2.find(str(k["f"]))
			k["f"] = opts2[(j2 + int(dir) + opts2.size()) % opts2.size()]
	elif n == "a":
		var opts: Array = c.anchors.keys() + c.acts.keys()
		var j: int = opts.find(str(k["a"]))
		k["a"] = opts[(j + int(dir) + opts.size()) % opts.size()]
	else:
		var stp := 0.1
		if names()[tr] == "musica" and n in ["vol", "from", "fade"]:
			stp = 5.0 if n == "vol" else (1.0 if n == "from" else 0.5)
		elif n in ["m", "v", "e", "cut", "on", "auto", "fumo", "fuoco", "braci", "luce_risucchiata"] and not (n == "e" and names()[tr] == "env"):
			stp = 1.0
		elif n in ["terra", "dal_cielo", "di_lato", "sulla_bolla", "nel_punto", "sullo_scafo", "sull_impronta", "taglio", "raggio"]:
			stp = 1.0
		elif n in ["o", "mira_o"]:
			stp = 0.5
		elif n in ["r", "c"]:
			stp = 0.05
		elif n == "f":
			stp = 2.0
		var cv: float = float(k[n][i]) if i >= 0 else float(k[n])
		var nv := snappedf(cv + dir * stp * mult, 0.001)
		if n in ["m", "v", "cut", "on"]:
			nv = maxf(nv, 0.0)
		if names()[tr] == "musica":
			nv = maxf(nv, 0.0)
			if n == "vol":
				nv = minf(nv, 100.0)
		if i >= 0:
			k[n][i] = nv
		else:
			k[n] = nv
	if n == "t":
		_sort()
		ki = CineClips.index_of(keys(), k)
	# una serie di rotellate sullo stesso valore e' un solo passo da annullare
	var id := "%d/%d/%s/%d" % [tr, ki, n, i]
	var again := id == merge_key and Time.get_ticks_msec() - merge_at < 900
	merge_key = id
	merge_at = Time.get_ticks_msec()
	_touch(again)


func input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion and fly and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		var m := ev as InputEventMouseMotion
		fr.y -= m.relative.x * 0.003
		fr.x = clampf(fr.x - m.relative.y * 0.003, -1.55, 1.55)
		return
	if ev is InputEventMouseButton and fly and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if ev.pressed else Input.MOUSE_MODE_VISIBLE
		return
	if not (ev is InputEventKey) or not ev.pressed:
		return
	if preview:
		_stop_preview()
		return
	var sh: float = 10.0 if ev.shift_pressed else (0.1 if ev.ctrl_pressed else 1.0)
	var key: int = ev.keycode
	if ev.ctrl_pressed:
		var done := true
		match key:
			KEY_Z:
				_undo(1 if ev.shift_pressed else -1)
			KEY_Y:
				_undo(1)
			KEY_C:
				_copy()
			KEY_X:
				_cut_out()
			KEY_V:
				_paste(c.t)
			KEY_D:
				_duplicate()
			KEY_A:
				if ev.shift_pressed:
					_select_all()
				else:
					_select_track()
			_:
				done = false
		if done:
			return
	if key == KEY_S and not fly and not ev.echo:
		_split()
		return
	match key:
		KEY_PAGEUP, KEY_PAGEDOWN:
			c.cut["velocita"] = snappedf(clampf(c.rate() + (0.05 if key == KEY_PAGEUP else -0.05), 0.3, 2.0), 0.01)
			_touch()
		KEY_ESCAPE:
			c.finish(false)
		KEY_BACKSPACE:
			if ev.ctrl_pressed:
				DirAccess.remove_absolute(ProjectSettings.globalize_path(W3DCine.USER_FILE))
				c.finish(false)
				c.gm.say("TOLTE LE MODIFICHE FATTE NEL GIOCO ESPORTATO: RIAPRI L'EDITOR")
		KEY_SPACE:
			if c.t >= float(c.cut["dur"]) - 0.01:
				c.seek(0.0)
			c.playing = not c.playing
			if c.playing and c.t > 0.01:
				c.music_sync(c.t)
			elif not c.playing:
				c._music_stop(0.2)
		KEY_P:
			_start_preview()
		KEY_Z:
			_frame_actor()
		KEY_X:
			_bring_actor()
		KEY_LEFT:
			c.seek(c.t - 0.1 * (1.0 if ev.ctrl_pressed else sh))
		KEY_RIGHT:
			c.seek(c.t + 0.1 * (1.0 if ev.ctrl_pressed else sh))
		KEY_HOME:
			c.seek(0.0)
		KEY_END:
			c.seek(float(c.cut["dur"]))
		KEY_TAB:
			tr = (tr + (-1 if ev.shift_pressed else 1) + names().size()) % names().size()
			ki = 0
			fi = 0
		KEY_COMMA, KEY_PERIOD:
			ki = clampi(ki + (-1 if key == KEY_COMMA else 1), 0, maxi(keys().size() - 1, 0))
			if cur() != null:
				c.seek(float((cur() as Dictionary)["t"]))
		KEY_UP:
			fi = maxi(fi - 1, 0)
		KEY_DOWN:
			fi = mini(fi + 1, maxi(fields().size() - 1, 0))
		KEY_MINUS, KEY_KP_SUBTRACT:
			_adjust(-1.0, sh)
		KEY_EQUAL, KEY_KP_ADD:
			_adjust(1.0, sh)
		KEY_K:
			_add_key()
		KEY_M:
			if cur() != null:
				var k: Dictionary = cur()
				k["t"] = snappedf(c.t, 0.01)
				_sort()
				ki = CineClips.index_of(keys(), k)
				_touch()
		KEY_DELETE:
			_delete()
		KEY_F:
			fly = not fly
			if fly:
				fp = c.sk.cam.position
				fr = c.sk.cam.rotation
		KEY_C:
			_capture()
		KEY_H:
			hp.visible = not hp.visible
		KEY_V:
			pn.visible = not pn.visible


func _start_preview() -> void:
	preview = true
	c.preview = true
	ui_hp = hp.visible
	pn.visible = false
	hp.visible = false
	tl.visible = false
	fly = false
	c.seek(0.0)
	c.playing = true


func _stop_preview() -> void:
	preview = false
	c.preview = false
	c.playing = false
	c._music_stop(0.3)
	pn.visible = true
	tl.visible = true
	hp.visible = ui_hp


func _cam_xf() -> Transform3D:
	if fly:
		return Transform3D(Basis.from_euler(fr), fp)
	return c.sk.cam.global_transform


func _actor_sel() -> Variant:
	var nm: String = names()[tr]
	return c.acts[nm] if c.acts.has(nm) else null


## Z: la camera libera si mette davanti all'oggetto della riga scelta, guardandolo
func _frame_actor() -> void:
	var n: Variant = _actor_sel()
	if n == null:
		msg = "Z/X: scegli con TAB la riga di un attore (ufo, hero...)"
		return
	var xf := _cam_xf()
	var target: Vector3 = (n as Node3D).position + Vector3(0, 1.5, 0)
	fly = true
	fr = xf.basis.get_euler()
	fp = target + xf.basis.z * 16.0
	msg = "OGGETTO INQUADRATO" + ("" if (n as Node3D).visible else " (ma a questo tempo e' invisibile: usa X)")


## X: il keyframe scelto dell'attore viene spostato 14 unita' davanti alla camera attuale (e reso visibile)
func _bring_actor() -> void:
	var n: Variant = _actor_sel()
	if n == null or cur() == null:
		msg = "Z/X: scegli con TAB la riga di un attore e un keyframe"
		return
	var xf := _cam_xf()
	var target: Vector3 = xf.origin - xf.basis.z * 14.0
	var k: Dictionary = cur()
	var rf := c.ref(str(k.get("a", "P0")))
	var off := Basis(Vector3.UP, float(rf["yaw"])).inverse() * (target - (rf["p"] as Vector3))
	k["o"] = [snappedf(off.x, 0.01), snappedf(off.y, 0.01), snappedf(off.z, 0.01)]
	k["v"] = 1
	_touch()
	msg = "OGGETTO PORTATO DAVANTI ALLA CAMERA"


func _add_key() -> void:
	var nm: String = names()[tr]
	var arr := keys()
	var k: Dictionary = {}
	if nm == "cam":
		var ev := c.eval_cam(c.t)
		var src: Dictionary = c.seg(arr, c.t)[0] if not arr.is_empty() else {"a": "P0", "m": 0}
		var rf := c.ref(str(src.get("a", "P0")))
		var pp: Vector3 = ev["p"]
		var off := Basis(Vector3.UP, float(rf["yaw"])).inverse() * (pp - (rf["p"] as Vector3))
		if int(ev["m"]) == 0:
			off = Vector3(off.x, float(ev["oy"]), off.z)
		var rr: Vector3 = ev["rot"]
		k = {"t": snappedf(c.t, 0.01), "m": int(ev["m"]), "a": src.get("a", "P0"), "o": [off.x, off.y, off.z], "r": [rr.x, rr.y - float(rf["yaw"]), rr.z], "f": float(ev["f"])}
	elif (c.stage != null or c.fxs != null or c.dream != null) and nm != "env" and nm != "ev" and nm != "musica":
		k = _copy_key(arr, c.t)
	elif nm == "env":
		k = {"t": snappedf(c.t, 0.01), "w": 1.0, "c": [0.5, 0.5, 0.7], "e": 0.2}
	elif nm == "musica":
		k = {"t": snappedf(c.t, 0.01), "k": "music", "f": "res://audio/Midnight_Landing.mp3", "vol": 70.0, "from": 0.0, "fade": 2.0}
		if cur() != null:
			k = (cur() as Dictionary).duplicate(true)
			k["t"] = snappedf(c.t, 0.01)
	elif nm == "ev":
		k = {"t": snappedf(c.t, 0.01), "k": "shake", "v": 2.0}
		if cur() != null:
			k = (cur() as Dictionary).duplicate(true)
			k["t"] = snappedf(c.t, 0.01)
	else:
		var node: Node3D = c.acts[nm]
		var src2: Dictionary = c.seg(arr, c.t)[0] if not arr.is_empty() else {"a": "P0"}
		var rf2 := c.ref(str(src2.get("a", "P0")))
		var off2 := Basis(Vector3.UP, float(rf2["yaw"])).inverse() * (node.position - (rf2["p"] as Vector3))
		k = {"t": snappedf(c.t, 0.01), "a": src2.get("a", "P0"), "o": [off2.x, off2.y, off2.z],
			"r": [node.rotation.x, node.rotation.y - float(rf2["yaw"]), node.rotation.z], "v": 1 if node.visible else 0}
	arr.append(k)
	_sort()
	ki = arr.find(k)
	_touch()


## il nuovo keyframe e' lo stato della traccia all'istante "at" (tutti i valori interpolati)
func _copy_key(arr: Array, at: float) -> Dictionary:
	var s: Array = c.seg(arr, at)
	if s[0] == null:
		return {"t": snappedf(at, 0.01), "a": "T", "o": [0, 0, 0], "r": [0, 0, 0], "s": 1.0, "v": 1}
	var a: Dictionary = s[0]
	var k := a.duplicate(true)
	k["t"] = snappedf(at, 0.01)
	k.erase("cut")
	k.erase(CineClips.CUT_MARK)
	if s[1] != null:
		var b: Dictionary = s[1]
		var w: float = s[2]
		for n in k:
			if n in ["t", "e", "v", "m", "auto"] or not b.has(n):
				continue
			if k[n] is float or k[n] is int:
				k[n] = snappedf(lerpf(float(a[n]), float(b[n]), w), 0.001)
			elif k[n] is Array and n == "r":
				k[n] = [lerpf(a[n][0], b[n][0], w), lerpf(a[n][1], b[n][1], w), lerpf(a[n][2], b[n][2], w)]
			elif k[n] is Array and n == "o":
				# la posizione si interpola fra le due ancore e si riporta in quella della chiave precedente
				var rf := c.ref(str(a.get("a", "P0")))
				var p: Vector3 = (c.kpos(a)["p"] as Vector3).lerp(c.kpos(b)["p"], w)
				var off := Basis(Vector3.UP, float(rf["yaw"])).inverse() * (p - (rf["p"] as Vector3))
				k[n] = [snappedf(off.x, 0.01), snappedf(off.y, 0.01), snappedf(off.z, 0.01)]
	return k


func _capture() -> void:
	if names()[tr] != "cam" or cur() == null or not fly:
		msg = "C: scegli la riga cam, un keyframe e attiva F"
		return
	var k: Dictionary = cur()
	if int(k.get("auto", 0)) == 1:       # la chiave smette di seguire la camera del gioco
		k["auto"] = 0
		k["a"] = "C"
	var rf := c.ref(str(k.get("a", "P0")))
	var off := Basis(Vector3.UP, float(rf["yaw"])).inverse() * (fp - (rf["p"] as Vector3))
	if int(k.get("m", 0)) == 0:
		off = Vector3(off.x, fp.y - c.sk.elev_y, off.z)
	else:
		k["r"] = [fr.x, fr.y - float(rf["yaw"]), fr.z]
	k["o"] = [snappedf(off.x, 0.01), snappedf(off.y, 0.01), snappedf(off.z, 0.01)]
	_touch()


func update() -> void:
	if preview and not c.playing:
		_stop_preview()
	if c.playing:      # la vista segue la linea rossa
		if c.t > view_t0 + view_span * 0.92 or c.t < view_t0:
			_set_view(c.t - view_span * 0.08, view_span)
	if fly:
		var d := Vector3.ZERO
		var b := Basis.from_euler(fr)
		if Input.is_key_pressed(KEY_W):
			d -= b.z
		if Input.is_key_pressed(KEY_S) and not Input.is_key_pressed(KEY_CTRL):
			d += b.z
		if Input.is_key_pressed(KEY_A):
			d -= b.x
		if Input.is_key_pressed(KEY_D):
			d += b.x
		if Input.is_key_pressed(KEY_E):
			d.y += 1.0
		if Input.is_key_pressed(KEY_Q):
			d.y -= 1.0
		fp += d * (30.0 if Input.is_key_pressed(KEY_SHIFT) else 8.0) / 60.0
		c.sk.cam.position = fp
		c.sk.cam.rotation = fr
		c.sk.cam.fov = 80.0
		c.sk.cam.near = 0.12
		c.sk.cam.far = 260.0
		c.sk.curve = 0.0
		if c.stage == null:
			c.gm.player.position = Vector2(fp.x, fp.z) * 16.0
		else:
			c.sk._mp("near_cut", 0.0)
	var nm: String = names()[tr]
	hdr = "CUTSCENE '%s'   tempo %.2f / %.1f s\nVELOCITA' %d%% (Pag su/giu): dura %.1f s\n%s%s\nRIGA: %s   KEYFRAME %d di %d
H = aiuto | V = nascondi valori | CTRL+Z annulla" % [c.id, c.t, float(c.cut["dur"]), int(round(c.rate() * 100.0)), float(c.cut["dur"]) / c.rate(), "PLAY" if c.playing else "PAUSA", "   CAMERA LIBERA" if fly else "", nm, ki + 1, keys().size()]
	fi = clampi(fi, 0, maxi(fields().size() - 1, 0))
	pn.queue_redraw()
	hp.queue_redraw()
	tl.queue_redraw()


func _rows() -> int:
	return maxi(int((pn.size.y - fy0 - 14.0) / 10.0), 3)


func _draw_pn() -> void:
	var f := ThemeDB.fallback_font
	pn.draw_rect(Rect2(Vector2.ZERO, pn.size), Color(0, 0, 0, 0.6))
	var y := 10.0
	for line in hdr.split("\n"):
		pn.draw_string(f, Vector2(4, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 0.65))
		y += 10.0
	y += 3.0
	pn.draw_string(f, Vector2(4, y), "VALORI DEL KEYFRAME (click riga + ROTELLA)", HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(0.7, 0.7, 0.7))
	y += 10.0
	fy0 = y
	var fl := fields()
	var k: Variant = cur()
	var rows := _rows()
	var shown := rows * 2
	f0 = clampi(f0, maxi(fi - shown + 1, 0), mini(fi, maxi(fl.size() - shown, 0)))
	if fl.size() > shown:
		pn.draw_string(f, Vector2(pn.size.x - 62, fy0 - 10.0), "su/giu: altri", HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(1, 0.8, 0.4))
	for i in range(f0, mini(fl.size(), f0 + shown)):
		var n: String = fl[i][0]
		var j: int = fl[i][1]
		var val: Variant = k[n][j] if j >= 0 else k.get(n, "")
		var x := COL_W * float((i - f0) / rows)
		var ry := y + 10.0 * float((i - f0) % rows)
		if i == fi:
			pn.draw_rect(Rect2(x + 2, ry - 8, COL_W - 4, 10), Color(0.9, 0.7, 0.1, 0.45))
		pn.draw_string(f, Vector2(x + 5, ry), _label(n, j), HORIZONTAL_ALIGNMENT_LEFT, 104, 6, Color.WHITE)
		pn.draw_string(f, Vector2(x + 112, ry), ("%.2f" % float(val)) if (val is float or val is int) else str(val), HORIZONTAL_ALIGNMENT_LEFT, 44, 7, Color(0.6, 1, 0.7))
	if k != null and (k as Dictionary).has("k"):
		pn.draw_string(f, Vector2(5, pn.size.y - 15), "evento: " + str((k as Dictionary)["k"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 0.8, 0.6))
	pn.draw_string(f, Vector2(4, pn.size.y - 5), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.5, 1, 0.6))


func _draw_hp() -> void:
	hp.draw_rect(Rect2(Vector2.ZERO, hp.size), Color(0, 0, 0, 0.72))
	var hy := 10.0
	for h in HELP:
		hp.draw_string(ThemeDB.fallback_font, Vector2(4, hy), h, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(0.88, 0.88, 0.88))
		hy += 9.0


func _pn_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		var b: int = ev.button_index
		if b == MOUSE_BUTTON_LEFT:
			var row := int((ev.position.y - fy0 + 8.0) / 10.0)
			var idx := f0 + row + (_rows() if ev.position.x >= COL_W else 0)
			if row >= 0 and row < _rows() and idx < fields().size():
				fi = idx
		elif b == MOUSE_BUTTON_WHEEL_UP or b == MOUSE_BUTTON_WHEEL_DOWN:
			_adjust(1.0 if b == MOUSE_BUTTON_WHEEL_UP else -1.0, 10.0 if ev.shift_pressed else (0.1 if ev.ctrl_pressed else 1.0))


# ------------------------------------------------------------------ la timeline a barre
func _length_of(k: Dictionary) -> float:
	match str(k.get("k", "")):
		"sottotitolo", "text":
			return float(k.get("d", 3.0))
		"anello":
			return float(k.get("d", 1.4))
		"snd":
			var stream: Variant = c.gm.sfx_node.cache.get(str(k.get("n", "")))
			return (stream as AudioStream).get_length() if stream is AudioStream else 0.6
		"audio", "music":
			var path := str(k.get("f", ""))
			if not lengths.has(path):
				var res: Variant = load(path) if ResourceLoader.exists(path) else null
				lengths[path] = (res as AudioStream).get_length() if res is AudioStream else 0.0
			var total: float = lengths[path]
			if total <= 0.0:
				return 1.0 if str(k["k"]) == "audio" else 0.0
			return maxf(0.2, total - float(k.get("from", 0.0)))
		"flash":
			return 0.6
		"onda":
			return 1.0
		"shake":
			return 0.8
		"esplosione":
			return 1.2
	return float(k.get("d", 0.5))      # le schermate di titolo e' tutte a durata (campo "d")


func _items(track: String) -> Array:
	return CineClips.items(c.cut, track, c._tracks()[track], float(c.cut["dur"]), _length_of)


## le righe visibili: una per traccia; gli eventi divisi per genere
func _lanes() -> Array:
	var out: Array = []
	for i in names().size():
		var n: String = names()[i]
		if n != "ev":
			out.append({"track": n, "tr": i, "lane": -1, "label": n})
			continue
		var all := _items("ev")
		all.sort_custom(func(a, b): return float(a["t0"]) < float(b["t0"]))
		var shortest := view_span / maxf(1.0, tl.size.x - HEAD_W - END_PAD) * 6.0      # una barra corta occupa comunque un po' di posto
		for li in CineClips.EV_LANES.size():
			var rows: Array = []      # per riga: [fine dell'ultima barra, chiavi]
			for it: Dictionary in all:
				if CineClips.event_lane(it["keys"][0]) != li:
					continue
				var row := -1
				for r in rows.size():
					if float(it["t0"]) >= float(rows[r][0]) - 0.001:
						row = r
						break
				if row < 0 and rows.size() < EV_ROWS:
					rows.append([0.0, []])
					row = rows.size() - 1
				if row < 0:      # righe finite: va dove si libera prima
					row = 0
					for r2 in rows.size():
						if float(rows[r2][0]) < float(rows[row][0]):
							row = r2
				rows[row][0] = maxf(float(it["t1"]), float(it["t0"]) + shortest)
				(rows[row][1] as Array).append(it["keys"][0])
			if rows.is_empty() and all.is_empty() and li == CineClips.EV_LANES.size() - 1:
				rows.append([0.0, []])
			for r3 in rows.size():
				out.append({"track": n, "tr": i, "lane": li, "label": CineClips.EV_LANES[li][0] if r3 == 0 else "", "keys": rows[r3][1]})
	return out


func _lane_items(lane: Dictionary) -> Array:
	var all := _items(lane["track"])
	if int(lane["lane"]) < 0:
		return all
	return all.filter(func(it): return (lane["keys"] as Array).any(func(k): return is_same(k, it["keys"][0])))


func _rows_shown() -> int:
	return maxi(1, int((tl.size.y - BAR_H - RULER_H) / ROW_H))


func _set_view(t0: float, span: float) -> void:
	var dur := float(c.cut["dur"])
	view_span = clampf(span, minf(1.0, dur), dur)
	view_t0 = clampf(t0, 0.0, maxf(0.0, dur - view_span))


func _x(time: float) -> float:
	return HEAD_W + (time - view_t0) / view_span * (tl.size.x - HEAD_W - END_PAD)


func _t_at(x: float) -> float:
	return clampf(view_t0 + (x - HEAD_W) / (tl.size.x - HEAD_W - END_PAD) * view_span, 0.0, float(c.cut["dur"]))


func _zoom(k: float, around: float) -> void:
	var span := clampf(view_span * k, 1.0, float(c.cut["dur"]))
	_set_view(around - (around - view_t0) * span / view_span, span)


func _selected(item: Dictionary) -> bool:
	for row: Dictionary in sel:
		if row["track"] == item["track"] and is_same(row["key"], item["keys"][0]):
			return true
	return false


## le barre scelte, cosi' come sono adesso
func _chosen() -> Array:
	var out: Array = []
	for row: Dictionary in sel:
		if not c._tracks().has(row["track"]):
			continue
		for it: Dictionary in _items(row["track"]):
			if is_same(it["keys"][0], row["key"]):
				out.append(it)
				break
	return out


func _sample(track: String, at: float) -> Dictionary:
	if track != "cam":
		return _copy_key(c._tracks()[track], at)
	var arr: Array = c.cut["cam"]
	var ev := c.eval_cam(at)
	var src: Dictionary = c.seg(arr, at)[0]
	var rf := c.ref(str(src.get("a", "P0")))
	var off := Basis(Vector3.UP, float(rf["yaw"])).inverse() * ((ev["p"] as Vector3) - (rf["p"] as Vector3))
	if int(ev["m"]) == 0:
		off = Vector3(off.x, float(ev["oy"]), off.z)
	var rr: Vector3 = ev["rot"]
	var made := src.duplicate(true)
	made.merge({"t": snappedf(at, 0.001), "m": int(ev["m"]), "a": src.get("a", "P0"), "o": [off.x, off.y, off.z], "r": [rr.x, rr.y - float(rf["yaw"]), rr.z], "f": float(ev["f"]), "auto": 0}, true)
	made.erase("cut")
	return made


func _pick_key(track: String, key: Variant) -> void:
	tr = maxi(0, names().find(track))
	ki = maxi(0, CineClips.index_of(keys(), key))


func _after_edit(text: String) -> void:
	_sort()
	tr = clampi(tr, 0, names().size() - 1)
	ki = clampi(ki, 0, maxi(keys().size() - 1, 0))
	merge_key = ""
	_touch()
	c.seek(c.t)
	msg = text


# ------------------------------------------------------------------ le azioni
## TAGLIA: le barre scelte che passano sotto la linea rossa; senza scelta, quelle della riga attiva
func _split() -> void:
	var targets := _chosen().filter(func(it): return c.t > float(it["t0"]) + 0.05 and c.t < float(it["t1"]) - 0.05)
	if targets.is_empty():
		targets = _items(names()[tr]).filter(func(it): return c.t > float(it["t0"]) + 0.05 and c.t < float(it["t1"]) - 0.05)
	if targets.is_empty():
		msg = "METTI LA LINEA ROSSA DENTRO UNA BARRA DELLA RIGA SCELTA"
		return
	var done := 0
	var why := ""
	for it: Dictionary in targets:
		var track: String = it["track"]
		var res := CineClips.split(c.cut, c._tracks()[track], it, c.t, float(c.cut["dur"]), func(at): return _sample(track, at))
		if res == "":
			done += 1
		else:
			why = res
		if track == "ev" and done >= 1:
			break
	if done == 0:
		msg = why
		return
	sel.clear()
	_after_edit("TAGLIATO A %.2f s" % c.t)


func _delete() -> void:
	var targets := _chosen()
	if targets.is_empty() or key_mode:
		if cur() != null and keys().size() > 1:
			keys().remove_at(ki)
			sel.clear()
			_after_edit("KEYFRAME ELIMINATO")
		else:
			msg = "SCEGLI UNA BARRA O UN KEYFRAME DA ELIMINARE"
		return
	var done := 0
	var why := ""
	for it: Dictionary in targets:
		var res := CineClips.remove(c.cut, c._tracks()[it["track"]], it, float(c.cut["dur"]))
		if res == "":
			done += 1
		else:
			why = res
	sel.clear()
	if done == 0:
		msg = why
		return
	_after_edit("ELIMINATE %d BARRE" % done if done > 1 else "BARRA ELIMINATA")


## le barre su cui agire: quelle scelte, o quella che contiene il keyframe scelto
func _targets() -> Array:
	var out := _chosen()
	if out.is_empty() and cur() != null:
		for it: Dictionary in _items(names()[tr]):
			if (it["keys"] as Array).any(func(k): return is_same(k, cur())):
				out.append(it)
				sel = [{"track": it["track"], "key": it["keys"][0]}]
				break
	return out


func _copy() -> bool:
	var targets := _targets()
	if targets.is_empty():
		msg = "SCEGLI PRIMA UNA BARRA"
		return false
	var first := 1e9
	for it: Dictionary in targets:
		first = minf(first, float(it["t0"]))
	clipboard.clear()
	for it2: Dictionary in targets:
		var clip := CineClips.copy(it2)
		clip["delay"] = float(it2["t0"]) - first
		clipboard.append(clip)
	msg = "COPIATE %d BARRE" % clipboard.size()
	return true


func _cut_out() -> void:
	if _copy():
		key_mode = false
		_delete()
		msg = "TAGLIATE: CTRL+V PER INCOLLARE SULLA LINEA ROSSA"


func _paste(at: float) -> void:
	if clipboard.is_empty():
		msg = "NIENTE DA INCOLLARE (CTRL+C SU UNA BARRA)"
		return
	var made: Array = []
	for clip: Dictionary in clipboard:
		var track: String = clip["track"]
		if not c._tracks().has(track):
			continue
		var when := minf(float(c.cut["dur"]) - 0.05, at + float(clip.get("delay", 0.0)))
		var key: Variant = CineClips.paste(c.cut, c._tracks()[track], clip, when, float(c.cut["dur"]), func(t_): return _sample(track, t_))
		if key != null:
			made.append({"track": track, "key": key})
	sel = made
	key_mode = false
	if not made.is_empty():
		_pick_key(made[0]["track"], made[0]["key"])
	_after_edit("INCOLLATO A %.2f s" % at)


func _duplicate() -> void:
	var targets := _targets()
	if targets.is_empty():
		msg = "SCEGLI PRIMA UNA BARRA"
		return
	var end := 0.0
	for it: Dictionary in targets:
		end = maxf(end, float(it["t1"]))
	var keep := clipboard.duplicate(true)
	_copy()
	if end >= float(c.cut["dur"]) - 0.05:
		msg = "DOPO LA BARRA NON C'E' POSTO: COPIA E INCOLLA DOVE VUOI"
	else:
		_paste(end)
	clipboard = keep if not keep.is_empty() else clipboard


## Ctrl+Maiusc+A: tutte le barre di tutte le righe, da trascinare insieme
func _select_all() -> void:
	sel.clear()
	for n: String in names():
		for it: Dictionary in _items(n):
			sel.append({"track": it["track"], "key": it["keys"][0]})
	key_mode = false
	msg = "SCELTE TUTTE LE BARRE: TRASCINALE INSIEME"


## allungando o accorciando una barra tutto quello che viene dopo la sua fine scorre di conseguenza (Alt: no)
func _ripple(item: Dictionary, old_end: float, delta: float) -> void:
	if absf(delta) < 0.001:
		return
	var own: Array = item["keys"]
	for tn: String in c._tracks().keys():
		var arr: Array = c._tracks()[tn]
		for k: Dictionary in arr:
			var mine := false
			for o: Dictionary in own:
				if is_same(o, k):
					mine = true
			if not mine and float(k["t"]) >= old_end - 0.001:
				k["t"] = maxf(0.0, snappedf(float(k["t"]) + delta, 0.001))
		CineClips.sort_keys(arr)
	c.cut["dur"] = maxf(1.0, snappedf(float(c.cut["dur"]) + delta, 0.001))


func _select_track() -> void:
	sel.clear()
	for it: Dictionary in _items(names()[tr]):
		sel.append({"track": it["track"], "key": it["keys"][0]})
	key_mode = false
	msg = "SCELTE TUTTE LE BARRE DELLA RIGA %s" % names()[tr]


func _toggle_play() -> void:
	if c.t >= float(c.cut["dur"]) - 0.01:
		c.seek(0.0)
	c.playing = not c.playing
	if c.playing and c.t > 0.01:
		c.music_sync(c.t)
	elif not c.playing:
		c._music_stop(0.2)


# ------------------------------------------------------------------ pulsanti e menu
func _buttons() -> Array:
	return [["|<", "start", true], ["PAUSA" if c.playing else "PLAY", "play", true], ["ANNULLA", "undo", history.can_undo()], ["RIPETI", "redo", history.can_redo()],
			["TAGLIA", "split", true], ["ELIMINA", "delete", not sel.is_empty() or cur() != null], ["COPIA", "copy", not sel.is_empty() or cur() != null],
			["INCOLLA", "paste", not clipboard.is_empty()], ["DUPLICA", "dup", not sel.is_empty() or cur() != null], ["ZOOM -", "out", true], ["ZOOM +", "in", true],
			["TUTTO", "fit", true], ["AGGANCIO %s" % ("SI" if snap_on else "NO"), "snap", true], ["?", "help", true]]


func _button_rects() -> Array:
	var f := ThemeDB.fallback_font
	var x := 2.0
	var out: Array = []
	for b: Array in _buttons():
		var w := f.get_string_size(str(b[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x + 7.0
		out.append([Rect2(x, 1.5, w, BAR_H - 3.0), b])
		x += w + 2.0
	return out


func _action(what: String) -> void:
	match what:
		"start":
			c.seek(0.0)
		"play":
			_toggle_play()
		"undo":
			_undo(-1)
		"redo":
			_undo(1)
		"split":
			_split()
		"delete":
			_delete()
		"copy":
			_copy()
		"cut":
			_cut_out()
		"paste":
			_paste(c.t)
		"dup":
			_duplicate()
		"in":
			_zoom(0.65, c.t)
		"out":
			_zoom(1.5, c.t)
		"fit":
			_set_view(0.0, float(c.cut["dur"]))
		"snap":
			snap_on = not snap_on
		"help":
			hp.visible = not hp.visible
		"key":
			_add_key()


const MENU := [["Taglia qui (S)", "split"], ["Elimina (CANC)", "delete"], ["Copia (CTRL+C)", "copy"], ["Taglia e copia (CTRL+X)", "cut"],
		["Incolla qui (CTRL+V)", "paste"], ["Duplica (CTRL+D)", "dup"], ["Nuovo keyframe qui (K)", "key"], ["Annulla (CTRL+Z)", "undo"], ["Ripeti (CTRL+Y)", "redo"]]


func _menu_pick(id: int) -> void:
	_action(MENU[id][1])


# ------------------------------------------------------------------ disegno
func _lane_color(lane: Dictionary) -> Color:
	var track: String = lane["track"]
	if track == "cam":
		return Color(0.82, 0.6, 0.22)
	if track == "ev":
		return [Color(0.3, 0.62, 0.78), Color(0.62, 0.5, 0.8), Color(0.78, 0.45, 0.4), Color(0.8, 0.62, 0.25), Color(0.45, 0.66, 0.5)][int(lane["lane"])]
	if track == "musica":
		return Color(0.76, 0.42, 0.62)
	match CineClips.family(c.cut, track):
		"effetto":
			return Color(0.38, 0.52, 0.82)
		"luce":
			return Color(0.45, 0.62, 0.66)
	return Color(0.36, 0.64, 0.36)


func _draw_tl() -> void:
	var f := ThemeDB.fallback_font
	var w := tl.size.x
	var dur := float(c.cut["dur"])
	tl.draw_rect(Rect2(0, 0, w, tl.size.y), Color(0.055, 0.055, 0.075, 0.95))
	tl.draw_rect(Rect2(0, 0, w, 1.5), Color(0.5, 0.5, 0.65))       # si trascina per ingrandire
	var lanes := _lanes()
	scroll = clampi(scroll, 0, maxi(0, lanes.size() - _rows_shown()))
	var top := BAR_H + RULER_H
	# il righello: tacche piu' fitte quando si ingrandisce
	var step := 0.5
	for option: float in [0.5, 1.0, 2.0, 5.0, 10.0]:
		step = option
		if view_span / option <= 14.0:
			break
	var mark := ceilf(view_t0 / step) * step
	while mark <= view_t0 + view_span + 0.001:
		var gx := _x(mark)
		tl.draw_line(Vector2(gx, BAR_H + 4.0), Vector2(gx, tl.size.y), Color(1, 1, 1, 0.08))
		tl.draw_string(f, Vector2(gx + 1.5, BAR_H + 7.0), ("%.1fs" if step < 1.0 else "%.0fs") % mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(1, 1, 1, 0.6))
		mark += step
	for row in range(scroll, mini(lanes.size(), scroll + _rows_shown())):
		var lane: Dictionary = lanes[row]
		var y := top + (row - scroll) * ROW_H
		var active: bool = int(lane["tr"]) == tr
		tl.draw_rect(Rect2(0, y, w, ROW_H - 1.0), Color(1, 1, 0.6, 0.09) if active else Color(1, 1, 1, 0.025 if row % 2 else 0.05))
		var base := _lane_color(lane)
		for it: Dictionary in _lane_items(lane):
			var x0 := _x(it["t0"])
			var x1 := _x(it["t1"])
			if x1 < HEAD_W or x0 > w:
				continue
			var chosen := _selected(it)
			var r := Rect2(maxf(x0, HEAD_W), y + 0.8, maxf(2.0, x1 - maxf(x0, HEAD_W) - 1.2), ROW_H - 2.6)
			tl.draw_rect(r, base.lightened(0.28) if chosen else base.darkened(0.12))
			tl.draw_rect(r, Color(1, 0.95, 0.5) if chosen else base.lightened(0.35), false, 1.0 if chosen else 0.5)
			if it["type"] == "ripresa" and bool(it.get("cut", false)):
				tl.draw_rect(Rect2(x0, y, 1.6, ROW_H - 1.0), Color.WHITE)      # stacco secco
			if r.size.x > 14.0 and it["type"] != "barra":
				tl.draw_string(f, Vector2(r.position.x + 2.0, y + ROW_H - 3.2), str(it["label"]), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 3.0, 6, Color.BLACK if chosen else Color(1, 1, 1, 0.95))
		# i keyframe: rombi sopra le barre
		if int(lane["lane"]) < 0 and lane["track"] != "musica":
			var arr: Array = c._tracks()[lane["track"]]
			for j in arr.size():
				var kx := _x(float(arr[j]["t"]))
				if kx < HEAD_W - 2.0 or kx > w + 2.0:
					continue
				var is_cur: bool = active and j == ki
				var rad := 2.9 if is_cur and key_mode else 2.1
				var mid := Vector2(kx, y + ROW_H * 0.5 - 0.5)
				tl.draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -rad), mid + Vector2(rad, 0), mid + Vector2(0, rad), mid + Vector2(-rad, 0)]),
						Color(1.0, 0.25, 0.2) if is_cur else Color(1, 1, 1, 0.85))
		tl.draw_rect(Rect2(0, y, HEAD_W - 1.0, ROW_H - 1.0), Color(0.12, 0.12, 0.16))
		tl.draw_rect(Rect2(0, y, 2.5, ROW_H - 1.0), base)
		tl.draw_string(f, Vector2(5, y + ROW_H - 3.2), str(lane["label"]), HORIZONTAL_ALIGNMENT_LEFT, HEAD_W - 7.0, 6, Color(1, 0.95, 0.6) if active else Color(1, 1, 1, 0.8))
	if lanes.size() > _rows_shown():
		var track_h := tl.size.y - top
		var h := track_h * _rows_shown() / lanes.size()
		tl.draw_rect(Rect2(w - 2.5, top + (track_h - h) * scroll / maxf(1.0, lanes.size() - _rows_shown()), 2.5, h), Color(1, 1, 1, 0.4))
	# la fine della cutscene e la linea del tempo
	var ex := _x(dur)
	if ex <= w:
		tl.draw_line(Vector2(ex, BAR_H), Vector2(ex, tl.size.y), Color(1, 1, 1, 0.45), 1.0)
	var px := _x(c.t)
	if px >= HEAD_W - 1.0:
		tl.draw_line(Vector2(px, BAR_H), Vector2(px, tl.size.y), Color(1, 0.2, 0.2), 1.2)
		tl.draw_colored_polygon(PackedVector2Array([Vector2(px - 3.5, BAR_H), Vector2(px + 3.5, BAR_H), Vector2(px, BAR_H + 5.0)]), Color(1, 0.2, 0.2))
	if grab.has("tip"):
		tl.draw_string(f, Vector2(clampf(float(grab["x"]) + 5.0, HEAD_W, w - 90.0), BAR_H + 7.0), str(grab["tip"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1, 0.9, 0.4))
	tl.draw_rect(Rect2(0, 1.5, w, BAR_H - 1.5), Color(0.1, 0.1, 0.14))
	for row2: Array in _button_rects():
		var rect: Rect2 = row2[0]
		var b: Array = row2[1]
		var on: bool = b[2]
		tl.draw_rect(rect, Color(0.24, 0.24, 0.32) if on else Color(0.15, 0.15, 0.19))
		tl.draw_rect(rect, Color(0.55, 0.55, 0.7, 0.7 if on else 0.25), false, 0.5)
		tl.draw_string(f, rect.position + Vector2(3.5, rect.size.y - 2.5), str(b[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1, 1, 1, 0.95 if on else 0.35))
	tl.draw_string(f, Vector2(4.0, BAR_H + 7.0), "%.2f / %.1f s" % [c.t, dur], HORIZONTAL_ALIGNMENT_LEFT, HEAD_W - 6.0, 7, Color(1, 1, 0.65))


# ------------------------------------------------------------------ mouse
## l'aggancio: la linea rossa, l'inizio, la fine e i bordi delle altre barre
func _snap(time: float, skip: Array, alt: bool) -> float:
	if not snap_on or alt:
		return snappedf(time, 0.01)
	var best := time
	var reach := view_span / maxf(1.0, tl.size.x - HEAD_W) * 3.5
	var points: Array = [0.0, c.t, float(c.cut["dur"])]
	for track: String in names():
		var items_ := _items(track)
		for i in items_.size():
			if not [track, i] in skip:
				points.append(items_[i]["t0"])
				points.append(items_[i]["t1"])
	for point: float in points:
		if absf(point - time) < reach:
			reach = absf(point - time)
			best = point
	return snappedf(best, 0.001)


func _lane_at(y: float) -> Variant:
	var lanes := _lanes()
	var row := scroll + int(floorf((y - BAR_H - RULER_H) / ROW_H))
	return lanes[row] if row >= 0 and row < lanes.size() and y >= BAR_H + RULER_H else null


## dove si trova una barra nella sua riga (serve a ritrovarla dopo ogni passo del trascinamento)
func _spot(item: Dictionary) -> Array:
	var items_ := _items(item["track"])
	for i in items_.size():
		if is_same(items_[i]["keys"][0], item["keys"][0]):
			return [item["track"], i]
	return [item["track"], -1]


func _press(pos: Vector2, shift: bool) -> void:
	if pos.y <= 4.0:
		grab = {"mode": "resize", "x": pos.x}
		return
	if pos.y <= BAR_H:
		for row: Array in _button_rects():
			if (row[0] as Rect2).has_point(pos) and bool(row[1][2]):
				_action(row[1][1])
		return
	var lane: Variant = _lane_at(pos.y)
	if lane == null or pos.x < HEAD_W:
		if lane != null:
			tr = lane["tr"]
			ki = 0
			fi = 0
		else:
			grab = {"mode": "scrub", "x": pos.x}
			c.seek(_t_at(pos.x))
		return
	var track: String = lane["track"]
	var items_ := _lane_items(lane)
	# 1) i bordi delle barre
	var edge_item: Variant = null
	var side := ""
	var near := EDGE
	for it: Dictionary in items_:
		var right_ok: bool = it["type"] == "barra" or it["keys"][0].has("d") or it["type"] == "ripresa" or it["type"] == "musica"
		if right_ok and absf(pos.x - _x(it["t1"])) <= near:
			near = absf(pos.x - _x(it["t1"]))
			edge_item = it
			side = "right"
		if it["type"] != "evento" and absf(pos.x - _x(it["t0"])) < near:
			near = absf(pos.x - _x(it["t0"]))
			edge_item = it
			side = "left"
	# 2) i rombi
	var key_i := -1
	var row_y: float = BAR_H + RULER_H + floorf((pos.y - BAR_H - RULER_H) / ROW_H) * ROW_H + ROW_H * 0.5 - 0.5
	# il rombo si prende solo al centro della riga: sopra e sotto si prende la barra
	if int(lane["lane"]) < 0 and track != "musica" and absf(pos.y - row_y) <= 2.4:
		var arr: Array = c._tracks()[track]
		var kd := 2.6
		for j in arr.size():
			var d := absf(pos.x - _x(float(arr[j]["t"])))
			if d < kd:
				kd = d
				key_i = j
	if edge_item != null and (key_i < 0 or near <= 1.2):
		sel = [{"track": track, "key": edge_item["keys"][0]}]
		key_mode = false
		_pick_key(track, edge_item["keys"][0])
		grab = {"mode": side, "x": pos.x, "spots": [_spot(edge_item)], "base": JSON.stringify(c.cut), "from": _t_at(pos.x), "moved": false, "t": edge_item["t1"] if side == "right" else edge_item["t0"]}
		return
	if key_i >= 0:
		sel.clear()
		key_mode = true
		tr = lane["tr"]
		ki = key_i
		fi = 0
		c.seek(float(keys()[ki]["t"]))
		grab = {"mode": "key", "x": pos.x, "base": JSON.stringify(c.cut), "spot": [track, key_i], "from": _t_at(pos.x), "moved": false, "t": float(keys()[key_i]["t"])}
		return
	var when := _t_at(pos.x)
	for it2: Dictionary in items_:
		if pos.x >= _x(it2["t0"]) and pos.x <= maxf(_x(it2["t1"]), _x(it2["t0"]) + 2.5):
			var already := _selected(it2)
			if shift:
				if already:
					sel = sel.filter(func(row_): return not is_same(row_["key"], it2["keys"][0]))
				else:
					sel.append({"track": track, "key": it2["keys"][0]})
			elif not already:
				sel = [{"track": track, "key": it2["keys"][0]}]
			key_mode = false
			_pick_key(track, it2["keys"][0])
			fi = 0
			var spots: Array = []
			for chosen: Dictionary in _chosen():
				spots.append(_spot(chosen))
			grab = {"mode": "move", "x": pos.x, "spots": spots, "base": JSON.stringify(c.cut), "from": when, "moved": false, "t": it2["t0"]}
			return
	sel.clear()
	key_mode = false
	tr = lane["tr"]
	ki = clampi(ki, 0, maxi(keys().size() - 1, 0))
	grab = {"mode": "scrub", "x": pos.x}
	c.seek(when)


func _drag(pos: Vector2, alt: bool) -> void:
	var mode: String = grab["mode"]
	grab["x"] = pos.x
	if mode == "scrub":
		c.seek(_t_at(pos.x))
		return
	if mode == "resize":
		var vs := tl.get_viewport_rect().size
		tl_h = clampf(tl_h - pos.y, 70.0, vs.y - 60.0)
		tl.offset_top = -tl_h
		pn.size.y = vs.y - tl_h - 6.0
		return
	if not bool(grab["moved"]) and absf(_t_at(pos.x) - float(grab["from"])) < view_span / maxf(1.0, tl.size.x - HEAD_W) * 2.0:
		return
	grab["moved"] = true
	# ogni passo riparte da com'era prima del trascinamento: si puo' tornare indietro senza lasciare resti
	CineClips.History.restore_dict(c.cut, JSON.parse_string(grab["base"]))
	var delta := _t_at(pos.x) - float(grab["from"])
	var dur := float(c.cut["dur"])
	var skip: Array = grab.get("spots", [])
	var target := _snap(float(grab["t"]) + delta, skip, alt)
	if mode == "key":
		var spot: Array = grab["spot"]
		var arr: Array = c._tracks()[spot[0]]
		var k: Dictionary = arr[spot[1]]
		k["t"] = clampf(target, 0.0, dur)
		CineClips.sort_keys(arr)
		_pick_key(spot[0], k)
		grab["tip"] = "%.2f s" % float(k["t"])
		c.seek(float(k["t"]))
		return
	var targets: Array = []
	for spot2: Array in grab["spots"]:
		var items_ := _items(spot2[0])
		if int(spot2[1]) >= 0 and int(spot2[1]) < items_.size():
			targets.append(items_[int(spot2[1])])
	if targets.is_empty():
		return
	sel.clear()
	if mode == "move":
		var shift_by := target - float(grab["t"])
		targets.sort_custom(func(a, b): return float(a["t0"]) > float(b["t0"]) if shift_by > 0.0 else float(a["t0"]) < float(b["t0"]))
		for it: Dictionary in targets:
			CineClips.move(c.cut, c._tracks()[it["track"]], it, shift_by, dur)
		grab["tip"] = "%.2f s (%+.2f)" % [float(targets[0]["t0"]), float(targets[0]["t0"]) - float(grab["t"])]
	else:
		var it2: Dictionary = targets[0]
		var track: String = it2["track"]
		if mode == "right":
			var old_end := float(it2["t1"])
			CineClips.trim_end(c.cut, c._tracks()[track], it2, target, dur)
			# l'ultima ripresa arriva alla fine della cutscene: accorciarla accorcia la cutscene
			if it2["type"] == "ripresa":
				var carr: Array = c._tracks()[track]
				if CineClips.index_of(carr, it2["keys"][0]) + 1 >= carr.size():
					c.cut["dur"] = snappedf(maxf(target, float(it2["keys"][0]["t"]) + 0.2), 0.001)
			if not alt and (it2["type"] == "evento" or it2["type"] == "barra"):
				_ripple(it2, old_end, maxf(target, float(it2["t0"]) + 0.1) - old_end)
		else:
			CineClips.trim_start(c.cut, c._tracks()[track], it2, target, dur, func(at): return _sample(track, at))
		grab["tip"] = "%.2f s" % target
	_sort()
	for it3: Dictionary in targets:
		sel.append({"track": it3["track"], "key": it3["keys"][0]})
	_pick_key(targets[0]["track"], targets[0]["keys"][0])
	c.seek(c.t)


func _release() -> void:
	var changed: bool = grab.has("base") and bool(grab.get("moved", false))
	grab = {}
	if changed:
		merge_key = ""
		_touch()


func _tl_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_press(mb.position, mb.shift_pressed)
			else:
				_release()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			var lane: Variant = _lane_at(mb.position.y)
			if lane == null:
				return
			c.seek(_t_at(mb.position.x))
			var hit := false
			for it: Dictionary in _lane_items(lane):
				if mb.position.x >= _x(it["t0"]) and mb.position.x <= _x(it["t1"]):
					if not _selected(it):
						sel = [{"track": it["track"], "key": it["keys"][0]}]
					key_mode = false
					_pick_key(it["track"], it["keys"][0])
					hit = true
					break
			if not hit:
				tr = lane["tr"]
				ki = clampi(ki, 0, maxi(keys().size() - 1, 0))
			menu.clear()
			for i in MENU.size():
				menu.add_item(MENU[i][0], i)
			var vs := tl.get_viewport_rect().size
			var at := tl.position + mb.position
			menu.reset_size()
			menu.position = Vector2i(int(minf(at.x, vs.x - 120.0)), int(minf(at.y, vs.y - 110.0)))
			menu.popup()
		elif mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var way := -1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1
			if mb.ctrl_pressed:
				_zoom(0.8 if way < 0 else 1.25, _t_at(mb.position.x))
			elif mb.shift_pressed:
				_set_view(view_t0 + view_span * 0.1 * way, view_span)
			else:
				scroll = clampi(scroll + way, 0, maxi(0, _lanes().size() - _rows_shown()))
	elif ev is InputEventMouseMotion:
		var mm := ev as InputEventMouseMotion
		if not grab.is_empty() and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_drag(mm.position, mm.alt_pressed)
		elif (mm.button_mask & MOUSE_BUTTON_MASK_MIDDLE) != 0:
			_set_view(view_t0 - mm.relative.x / maxf(1.0, tl.size.x - HEAD_W) * view_span, view_span)
		else:
			var shape := Control.CURSOR_ARROW
			if mm.position.y <= 4.0:
				shape = Control.CURSOR_VSIZE
			else:
				var lane2: Variant = _lane_at(mm.position.y)
				if lane2 != null:
					for it4: Dictionary in _lane_items(lane2):
						if absf(mm.position.x - _x(it4["t1"])) <= EDGE or (it4["type"] != "evento" and absf(mm.position.x - _x(it4["t0"])) <= EDGE):
							shape = Control.CURSOR_HSIZE
							break
			tl.mouse_default_cursor_shape = shape
