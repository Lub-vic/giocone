extends Node3D
## I PASSAGGI FRA LE FASI DELLO SCONTRO CON LA COSA (scenes/cosa/passaggio_2.tscn: sfonda le radici del nido;
## passaggio_3.tscn: esce tutta). Girano nell'arena vera, con la Cosa e le radici del gioco: la scena si mette dove sta
## la Cosa e la regia (AnimationPlayer "Regia", animazione "passaggio") muove la camera e chiama le funzioni qui sotto.
## Si modificano in Godot; con F6 si vedono da sole sull'anteprima della Cosa (il nodo "Anteprima", tolto in gioco).

var gm                                 # Main (nullo con F6)
var boss                               # CosaBoss (nullo con F6)
var fine := Callable()
var _prima := {}
var _chiusa := false
var _scossa := 0.0
var _t := 0.0
var _arrivo = null                     # dove la porta l ultimo "avanza" (se si salta la scena a meta)


## null se qui non si puo' mostrare: il chiamante va avanti da solo
static func play(m, b, scena: String, done: Callable) -> Node3D:
	if not (m.skin is W3DSkin) or not ResourceLoader.exists(scena) or b.corpo3 == null:
		return null
	var sk: W3DSkin = m.skin
	var c: Node3D = (load(scena) as PackedScene).instantiate()
	c.gm = m
	c.boss = b
	c.fine = done
	c.position = Vector3(b.corpo3.position.x, sk._disegno_y(b.corpo3.position.x, b.corpo3.position.z), b.corpo3.position.z)
	var nascosti: Array = []      # i nemici minori spariscono per la scena: passavano davanti alla camera
	for e in m.enemies:
		if is_instance_valid(e) and e != b.body and e != b.testa and (e as Node2D).visible:
			(e as Node2D).visible = false
			nascosti.append(e)
	c._prima = {"hud": m.hud.visible, "nascosti": nascosti}
	m.state = "fade"
	m.hud.visible = false
	sk.vp.add_child(c)
	return c


func _ready() -> void:
	if not has_node("Regia") or not has_node("Rig/Camera"):
		return      # mentre il costruttore la monta
	var regia: AnimationPlayer = $Regia
	if gm != null:
		var a := get_node_or_null("Anteprima")
		if a != null:
			remove_child(a)
			a.queue_free()
		regia.animation_finished.connect(func(_n): _chiudi())
		if boss != null and boss.carne_mat != null:      # i tentacoli della scena con la carne della Cosa
			for n in get_children():
				if n is CosaTentacolo:
					(n as CosaTentacolo).materiale = boss.carne_mat
	($Rig/Camera as Camera3D).make_current()
	regia.play("passaggio")


func _process(dt: float) -> void:
	_t += dt
	var rig := $Rig as Node3D
	rig.position = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _scossa * 0.012
	_scossa = move_toward(_scossa, 0.0, dt * 14.0)
	if gm == null or _chiusa:
		return
	gm.state = "fade"
	($Rig/Camera as Camera3D).make_current()
	if boss != null and boss._morte_scena:      # chiudendosi la frattura il mondo si ridisegna e il muro ricompare: via
		boss._campo_libero()
	if _t > 1.0 and CutSalta.chiesto():
		_salta()


# ------------------------------------------------------------------ chiamate dalla regia
func mossa(nome: String, fusione := 0.3) -> void:
	var ap := _mosse()
	if ap != null and ap.has_animation(nome):
		ap.play(nome, fusione)


func sfonda() -> void:
	if boss != null:
		boss._sfonda()


## avanti di tot celle nella direzione in cui guarda, in tot secondi
func avanza(celle: float, secondi: float) -> void:
	if boss != null:
		var dove: Vector2 = boss.position + Vector2(sin(boss.yaw), cos(boss.yaw)) * celle * 16.0
		_arrivo = dove
		create_tween().tween_property(boss, "position", dove, secondi).set_trans(Tween.TRANS_SINE)
	else:
		var a := get_node_or_null("Anteprima") as Node3D
		if a != null:
			create_tween().tween_property(a, "position", a.position + Vector3(0, 0, celle), secondi).set_trans(Tween.TRANS_SINE)


func scossa(forza: float) -> void:
	_scossa = forza
	if gm != null:
		gm.shake(forza)


## sprofonda di tot metri in tot secondi (la morte)
func affonda(metri: float, secondi: float) -> void:
	if boss != null:
		create_tween().tween_property(boss, "_affondo", metri, secondi).set_trans(Tween.TRANS_SINE)
	else:
		var a := get_node_or_null("Anteprima") as Node3D
		if a != null:
			create_tween().tween_property(a, "position:y", -metri, secondi)


## il contorcimento dell'agonia (CosaBraccia.agonia)
func agonia(quanto: float, secondi: float) -> void:
	var br: CosaBraccia = boss._braccia if boss != null else null
	if br != null:
		create_tween().tween_property(br, "agonia", quanto, secondi)


## le braccia sulla schiena smettono di torcersi
func braccia_ferme(secondi: float) -> void:
	if boss != null and boss._braccia != null:
		create_tween().tween_property(boss._braccia, "forza", 0.0, secondi)


## il cielo infetto si spegne
func cielo_muore(secondi: float) -> void:
	if gm != null:
		create_tween().tween_method(func(v: float): CosaBoss.morente = v, 0.0, 1.0, secondi)


## fango e sangue che schizzano: dove, in celle dalla Cosa
func schizzi(x: float, z: float, quanti: int) -> void:
	if gm != null and boss != null:
		gm.burst(boss.position + Vector2(x, z) * 16.0, Color(0.22, 0.05, 0.08), quanti, 90.0, 0.8)

func suono(nome: String) -> void:
	if gm != null:
		gm.snd(nome)


func _mosse() -> AnimationPlayer:
	if boss != null:
		return boss.ap
	var a := get_node_or_null("Anteprima")
	return a.find_child("Mosse", true, false) as AnimationPlayer if a != null else null


## saltata: le cose che la regia doveva ancora fare si fanno subito (radici sfondate, posizione d'arrivo)
func _salta() -> void:
	if not has_node("Regia") or not has_node("Rig/Camera"):
		return      # mentre il costruttore la monta
	var regia: AnimationPlayer = $Regia
	var an := regia.get_animation("passaggio")
	if _arrivo != null and boss != null:
		boss.position = _arrivo
	for tr in an.get_track_count():
		if an.track_get_type(tr) != Animation.TYPE_METHOD:
			continue
		for k in an.track_get_key_count(tr):
			if an.track_get_key_time(tr, k) < regia.current_animation_position:
				continue
			var nome: String = an.method_track_get_name(tr, k)
			var args: Array = an.method_track_get_params(tr, k)
			if nome == "sfonda":
				sfonda()
			elif nome == "avanza" and boss != null:
				boss.position += Vector2(sin(boss.yaw), cos(boss.yaw)) * float(args[0]) * 16.0
	_chiudi()


func _chiudi() -> void:
	if gm == null or _chiusa:
		return
	_chiusa = true
	var sk: W3DSkin = gm.skin
	sk.cam.make_current()
	gm.hud.visible = _prima["hud"]
	for e in _prima.get("nascosti", []):
		if is_instance_valid(e):
			(e as Node2D).visible = true
	gm.state = "play"
	queue_free()
	if fine.is_valid() and is_instance_valid(fine.get_object()):      # la Cosa puo' non esserci piu' (si e' cambiata area)
		fine.call()
