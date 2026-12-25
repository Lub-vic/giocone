@tool
extends Node3D
## ANTEPRIMA DI UNA CUTSCENE NELL'EDITOR DI GODOT (5 dic). Sta nel nodo "Anteprima" di ogni scena di cutscene (CineRegia.PATHS).
## Scorrendo la timeline del nodo "Regia" (o premendo play) la camera "Inquadratura" e gli attori si muovono come nel
## gioco: i conti sono quelli di W3DCine (seg, kpos, eval_cam, eval_act). Per guardare dalla camera: seleziona
## "Inquadratura" e attiva "Anteprima" in alto nella vista 3D.
## Le ancore sono i Marker3D in "Ancore" (piu' quelli della scenografia, se ne ha). Per le scene del mondo aperto sono
## quelle calcolate dal gioco in una partita vera (scripts/cutscene_bake.gd, --cutscenebake), che salva anche il mondo
## attorno (scenes/anteprima/mondo/) e le figure degli attori (scenes/anteprima/attori/); un Marker3D con la proprieta'
## "fov" e' un'inquadratura del gioco (le chiavi della camera con "auto" ne prendono angolo e zoom).
## Scenografia e figure si creano solo per l'editor (non si salvano nella scena). Nel gioco questo nodo non fa nulla:
## le scene delle cutscene si leggono solo come dati.

## la scena da mostrare attorno (la cappella del sogno, la sala del rituale, la vetta, il pezzo di mondo...)
@export_file("*.tscn", "*.scn") var scenografia := ""
## altre scene da mostrare (es. Gigowatt sulla vetta)
@export_file("*.tscn", "*.scn") var scenografia_2 := ""
## un piano a quota 0 (se manca il mondo salvato)
@export var terreno := false

## i modelli degli attori: le scene del sogno, poi le figure salvate dal gioco (cutscene_bake.gd)
const MODELS := {"hero": "res://scenes/personaggi/eroe.tscn", "sagoma": "res://scenes/sogno/sagoma.tscn", "ramo": "res://scenes/sogno/ramo.tscn", "anta": "res://scenes/sogno/anta.tscn", "anta_dx": "res://scenes/sogno/anta_dx.tscn", "ufo_scena": "res://scenes/anteprima/attori/ufo.scn"}
const BAKED := "res://scenes/anteprima/attori/%s.scn"
## nella Radura gli attori sono gli effetti dello scontro (scenes/ufo_show/effetti.tscn), come li disegna W3DUfoShow
const EFFECTS := "res://scenes/ufo_show/effetti.tscn"
const RADURA := {"bolla": ["Bolla", "Nucleo"], "anelli": ["Quadrante0", "Quadrante1", "Quadrante2"], "vortice": ["Vortice"],
		"bagliore": ["AloneNucleo", "AloneLargo"], "luce": ["LuceNucleo"], "faro": ["Faro", "FaroMacchia"]}
const RING_TILT := [1.25, 0.35, -0.85]
const RING_SIZE := [1.22, 1.42, 1.66]


## le quote del terreno, lette dalla mappa salvata con il mondo (come W3DSkin.elev_at)
class Ground:
	var img: Image
	func elev_at(x: float, z: float) -> float:
		if img == null:
			return 0.0
		var w := img.get_width()
		var h := img.get_height()
		var fx := clampf(x / 4.0 - 0.5, 0.0, w - 1.001)
		var fz := clampf(z / 4.0 - 0.5, 0.0, h - 1.001)
		var i0 := floori(fx)
		var j0 := floori(fz)
		var a := lerpf(img.get_pixel(i0, j0).r, img.get_pixel(i0 + 1, j0).r, fx - i0)
		var b := lerpf(img.get_pixel(i0, j0 + 1).r, img.get_pixel(i0 + 1, j0 + 1).r, fx - i0)
		return lerpf(a, b, fz - j0)


var _cine: W3DCine
var _anim: Animation
var _dirty := true
var _made: Node3D
var _set_anchors := {}
var _ground := Ground.new()
var _world := false
static var _globals_added := false      # fuori dall'editor (prove) i valori globali si aggiungono una volta sola


var _solo := false          # scena lanciata da sola (F6 / "Esegui scena attuale"): si guarda e si ascolta come nel gioco
var _solo_prec := 0.0
var _solo_musica: AudioStreamPlayer = null


func _ready() -> void:
	_solo = not Engine.is_editor_hint() and get_parent() != null and get_parent().get_parent() == get_tree().root and get_parent().has_node(CineRegia.PLAYER)
	set_process(Engine.is_editor_hint() or _solo)
	if _solo:
		_avvia_solo.call_deferred()


func _touch() -> void:
	_dirty = true


func _process(_dt: float) -> void:
	var root := get_parent()
	var player := root.get_node_or_null(CineRegia.PLAYER) as AnimationPlayer
	if player == null or not player.has_animation(CineRegia.ANIM):
		return
	var anim := player.get_animation(CineRegia.ANIM)
	if anim != _anim:
		if _anim != null and _anim.changed.is_connected(_touch):
			_anim.changed.disconnect(_touch)
		_anim = anim
		_anim.changed.connect(_touch)
		_dirty = true
	if _dirty or _made == null or not is_instance_valid(_made):
		_rebuild(root)
	var at := 0.0
	if player.assigned_animation == CineRegia.ANIM:
		at = player.current_animation_position
	_pose(at)
	if _solo:
		_suoni_solo(at)


func _rebuild(root: Node) -> void:
	_dirty = false
	if _made != null and is_instance_valid(_made):
		_made.queue_free()
	_made = Node3D.new()
	_made.name = "_solo_editor"
	add_child(_made)      # senza owner: non si salva
	_set_anchors.clear()
	_world = false
	_ground.img = null
	for path in [scenografia, scenografia_2]:
		if path == "" or not ResourceLoader.exists(path):
			continue
		var packed := load(path) as PackedScene
		var state := packed.get_state()
		# il mondo salvato dal gioco: prima le quote e i valori degli shader, poi i pezzi (altrimenti non compilano)
		for i in state.get_node_property_count(0):
			if state.get_node_property_name(0, i) == "metadata/quote":
				_world_globals(str(state.get_node_property_value(0, i)), _meta_of(state, "metadata/quote_info"))
		var s: Node = packed.instantiate()
		_made.add_child(s)
		if s.has_node("Ancore"):
			for mk in s.get_node("Ancore").get_children():
				if mk is Node3D:
					_set_anchors[str(mk.name)] = (mk as Node3D).position
	if terreno:
		var g := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(400, 400)
		g.mesh = pm
		var gm := StandardMaterial3D.new()
		gm.albedo_color = Color(0.16, 0.2, 0.14)
		g.material_override = gm
		_made.add_child(g)
	_cine = W3DCine.new()
	_cine.cut = CineRegia.read_node(root)
	_cine.sk = _ground
	for key in ["cam", "env", "ev"]:
		if not _cine.cut.has(key):
			_cine.cut[key] = []
	if not _cine.cut.has("act"):
		_cine.cut["act"] = {}
	if not _cine.cut.has("actors"):
		_cine.cut["actors"] = {}
	_cine._sort_all()
	_cine.acts = {}
	var fx: Node3D = null
	for name: String in _cine.cut["act"]:
		var kind := str(_cine.cut["actors"].get(name, name))
		var holder := Node3D.new()
		holder.name = name
		holder.set_meta("kind", kind)
		_made.add_child(holder)
		if RADURA.has(kind):
			if fx == null:
				fx = (load(EFFECTS) as PackedScene).instantiate()
			for part: String in RADURA[kind]:
				var n := fx.get_node_or_null(part)
				if n == null:
					continue
				fx.remove_child(n)
				_unown(n)
				_own_materials(n)
				if n is Node3D:
					(n as Node3D).transform = Transform3D.IDENTITY
				holder.add_child(n)
		else:
			holder.add_child(_figure(name, kind))
		_cine.acts[name] = holder
	if fx != null:
		fx.free()


static func _meta_of(state: SceneState, prop: String) -> Variant:
	for i in state.get_node_property_count(0):
		if state.get_node_property_name(0, i) == prop:
			return state.get_node_property_value(0, i)
	return null


## i valori globali che gli shader del mondo leggono (nel gioco li mette W3D.add_globals): quote vere, niente curvatura
func _world_globals(quote_path: String, info: Variant) -> void:
	if not ResourceLoader.exists(quote_path):
		return
	var tex := load(quote_path) as Texture2D
	_ground.img = tex.get_image()
	if _ground.img != null and _ground.img.is_compressed():
		_ground.img.decompress()
	_world = true
	var trame: Texture2D = load("res://assets/trame/mondo.png") if ResourceLoader.exists("res://assets/trame/mondo.png") else null
	if trame == null:
		var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.502, 0.502, 0.502, 0.502))
		trame = ImageTexture.create_from_image(img)
	var vals := {
		"w3d_player": [RenderingServer.GLOBAL_VAR_TYPE_VEC3, Vector3.ZERO],
		"w3d_elev": [RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D, tex],
		"w3d_elev_info": [RenderingServer.GLOBAL_VAR_TYPE_VEC4, info if info is Vector4 else Vector4(0, 0, 0, 0)],
		"w3d_curve": [RenderingServer.GLOBAL_VAR_TYPE_VEC3, Vector3(0.0, 100000.0, 200000.0)],
		"w3d_side_cut": [RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO],
		"w3d_trame": [RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D, trame],
		"disegno_scena": [RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 1.0],
	}
	var have: Array = []
	if Engine.is_editor_hint():
		have = Array(RenderingServer.global_shader_parameter_get_list()).map(func(x): return str(x))
	elif _globals_added:
		have = vals.keys()
	_globals_added = true
	for k: String in vals:
		if have.has(k) or ProjectSettings.has_setting("shader_globals/" + k):
			RenderingServer.global_shader_parameter_set(k, vals[k][1])
		else:
			RenderingServer.global_shader_parameter_add(k, vals[k][0], vals[k][1])


static func _unown(n: Node) -> void:
	n.owner = null
	for ch in n.get_children():
		_unown(ch)


## copie dei materiali, cosi' trasparenza e forza si cambiano senza toccare la scena degli effetti
static func _own_materials(n: Node) -> void:
	if n is GeometryInstance3D and (n as GeometryInstance3D).material_override != null:
		(n as GeometryInstance3D).material_override = (n as GeometryInstance3D).material_override.duplicate()
	for ch in n.get_children():
		_own_materials(ch)


## la figura di un attore: il modello se c'e' come scena, altrimenti un segnaposto col nome
func _figure(name: String, kind: String) -> Node3D:
	for path: String in [MODELS.get(kind, ""), BAKED % kind]:
		if path != "" and ResourceLoader.exists(path):
			var fig: Node3D = (load(path) as PackedScene).instantiate()
			if kind == "hero":      # la figura disegnata, grande e girata come nel gioco
				fig.rotation.y = PI
				fig.scale = Vector3(1.0, Disegni.ALTEZZA, 1.0) * W3DSkin.DISEGNO_SCALA * W3DCine.RIG_IN_SCENE
			if kind == "ufo_scena":
				fig.scale = Vector3.ONE * 0.8
			return fig
	# un punto che si muove senza figura (il carrello della camera e simili): un piccolo segno col nome
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var b := SphereMesh.new()
	b.radius = 0.25
	b.height = 0.5
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.9, 0.6, 0.2, 0.75)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	n.add_child(mi)
	var label := Label3D.new()
	label.text = name
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position.y = 0.8
	label.pixel_size = 0.01
	n.add_child(label)
	return n


func _anchors() -> Dictionary:
	var out := {}
	for k in _set_anchors:
		out[k] = {"p": _set_anchors[k], "yaw": 0.0}
	if has_node("Ancore"):
		for mk in get_node("Ancore").get_children():
			if not mk is Node3D:
				continue
			var n := mk as Node3D
			var a := {"p": n.position, "yaw": n.rotation.y}
			if n.has_meta("fov"):
				a["yaw"] = 0.0
				a["rot"] = n.rotation
				a["fov"] = float(n.get_meta("fov"))
			out[str(n.name)] = a
	return out


## un campo di un attore all'istante T (trasparenza, forza, giro...), come W3DUfoShow._actor
func _field(name: String, key: String, T: float, dflt: float) -> float:
	var s: Array = _cine.seg(_cine.cut["act"].get(name, []), T)
	if s[0] == null:
		return dflt
	var v := float((s[0] as Dictionary).get(key, dflt))
	if s[1] != null:
		v = lerpf(v, float((s[1] as Dictionary).get(key, v)), float(s[2]))
	return v


func _pose(at: float) -> void:
	if _cine == null:
		return
	_cine.anchors = _anchors()
	_cine.t = at
	var cam := get_node_or_null("Inquadratura") as Camera3D
	for name: String in _cine.acts:
		if (_cine.cut["act"][name] as Array).is_empty():
			continue
		_cine.eval_act(name, at)
		var holder: Node3D = _cine.acts[name]
		var kind := str(holder.get_meta("kind", ""))
		var on := holder.visible and at >= float((_cine.cut["act"][name] as Array)[0]["t"])
		var al := _field(name, "al", at, 0.0)
		match kind:
			"hero":     # la figura e' rigida: la quota del suolo gliela si aggiunge (come W3DCine._pose_rig)
				if holder.get_child_count() > 0 and holder.scale.x > 0.01:
					(holder.get_child(0) as Node3D).position = holder.basis.orthonormalized().inverse() * Vector3(0, _ground.elev_at(holder.position.x, holder.position.z), 0)
			"ufo_scena":
				holder.get_child(0).scale = Vector3(0.8, 0.8 * _field(name, "alto", at, 1.0), 0.8)
			"bolla":
				holder.visible = on and holder.scale.x > 0.05 and al > 0.01
				for part in holder.get_children():
					var mat := (part as GeometryInstance3D).material_override as ShaderMaterial
					if mat != null:
						mat.set_shader_parameter("alpha", al)
						mat.set_shader_parameter("power", _field(name, "forza", at, 1.0))
			"anelli":
				holder.visible = on and al > 0.01
				var spin := _field(name, "giro", at, 0.0)
				for i in holder.get_child_count():
					var h := holder.get_child(i) as Node3D
					h.basis = Basis(Vector3.UP, spin * [0.22, -0.31, 0.4][i] + i * 2.1) * Basis(Vector3.RIGHT, RING_TILT[i]) \
							* Basis(Vector3.UP, spin * [1.0, -1.5, 2.1][i]) * Basis.from_scale(Vector3.ONE * RING_SIZE[i])
					var ring := h.get_node_or_null("Anello") as GeometryInstance3D
					if ring != null and ring.material_override is StandardMaterial3D:
						(ring.material_override as StandardMaterial3D).albedo_color.a = 0.7 * al
			"vortice":
				holder.visible = on and al > 0.01
				var v := holder.get_child(0) as Node3D
				var mat2 := (v as GeometryInstance3D).material_override as ShaderMaterial
				if mat2 != null:
					mat2.set_shader_parameter("alpha", al)
					mat2.set_shader_parameter("spin", _field(name, "giro", at, 0.0))
				if cam != null:      # sempre di fronte alla camera, un po' dietro il punto
					v.global_basis = cam.global_basis.orthonormalized() * Basis.from_scale(holder.scale)
					v.global_position = holder.global_position + (holder.global_position - cam.global_position).normalized() * 9.0
			"bagliore":
				holder.visible = on
				for i in holder.get_child_count():
					var gi := holder.get_child(i) as GeometryInstance3D
					if i == 1:
						gi.scale = Vector3.ONE * 3.2
					if gi.material_override is StandardMaterial3D:
						(gi.material_override as StandardMaterial3D).albedo_color.a = clampf(al * (1.0 if i == 0 else 0.5), 0.0, 1.0)
	if cam == null or (_cine.cut["cam"] as Array).is_empty():
		return
	var c := _cine.eval_cam(at)
	if _world:
		RenderingServer.global_shader_parameter_set("w3d_player", c["p"])
	if int(c["m"]) == 1:
		var p: Vector3 = c["p"]
		if str(_cine.cut.get("scena", "")) == "radura":      # come W3DCine._apply_cam: mai sotto terra
			p.y = maxf(p.y, _ground.elev_at(p.x, p.z) + 1.6)
		cam.fov = float(c["f"])
		cam.position = p
		cam.rotation = c["rot"]
	else:      # dall'alto, come la camera di gioco
		var p2: Vector3 = c["p"]
		cam.fov = 38.6
		cam.position = Vector3(p2.x, float(c["oy"]) + _ground.elev_at(p2.x, p2.z), p2.z)
		cam.rotation = Vector3(-PI * 0.5, 0.0, (c["rot"] as Vector3).z)


# ---------------------------------------------------------------- scena lanciata da sola (F6)

## camera e cielo come nel gioco, poi parte la timeline "Regia"
func _avvia_solo() -> void:
	var root := get_parent()
	var cam := get_node_or_null("Inquadratura") as Camera3D
	if cam != null:
		cam.make_current()
	if root.get_node_or_null("WorldEnvironment") == null and get_node_or_null("_cielo") == null:
		var we := WorldEnvironment.new()
		we.name = "_cielo"
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.1, 0.12, 0.2)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.45, 0.5, 0.62)
		env.ambient_light_energy = 0.8
		we.environment = env
		add_child(we)
	var player := root.get_node(CineRegia.PLAYER) as AnimationPlayer
	player.play(CineRegia.ANIM)
	_solo_prec = -1.0
	print("ANTEPRIMA scena da sola: suoni e musica nella finestra Output, ai loro secondi")


## suoni e musica della timeline, scritti in Output (secondo, nome, file o sintetico) e suonati
func _suoni_solo(at: float) -> void:
	if _cine == null:
		return
	for ev in _cine.cut.get("ev", []):
		var te := float(ev["t"])
		if te > _solo_prec and te <= at and str(ev.get("k", "")) == "snd":
			load("res://scripts/suono_prova.gd").suona(self, str(ev.get("n", "")), te)
	for ev in _cine.cut.get("mus", []):
		var tm := float(ev["t"])
		if tm > _solo_prec and tm <= at and str(ev.get("k", "music")) in ["music", ""]:
			var f := str(ev.get("f", ""))
			print("MUSICA %5.1f s  %s" % [tm, f])
			if ResourceLoader.exists(f):
				if _solo_musica == null:
					_solo_musica = AudioStreamPlayer.new()
					add_child(_solo_musica)
				_solo_musica.stream = load(f)
				_solo_musica.volume_db = linear_to_db(float(ev.get("vol", 70.0)) / 100.0)
				_solo_musica.play(float(ev.get("from", 0.0)))
	_solo_prec = at
