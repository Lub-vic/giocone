extends Node3D
## La trasformazione del Casellante con la regia: scenes/casellante/cutscene.tscn (F6).
## La camera sta tutta nella timeline "Regia" (animazione "trasforma"): si ritocca nell'editor.
## E la morte (animazione "morte"): tasto M, o -- --morte. Qui la si fa solo avanzare a passo uno. Spazio = da capo. Con -- --foglio salva user://casellante_regia.png.

const PASSO := 12.0
const ISTANTI := [1.9, 2.4, 2.9, 3.35, 5.0, 6.2, 8.3, 8.8, 9.5, 10.2, 11.5, 13.6]

@onready var regia: AnimationPlayer = $Regia
@onready var mosse: AnimationPlayer = $Casellante/Mosse
var t := 0.0
var scena := "trasforma"


func _ready() -> void:
	if OS.get_cmdline_user_args().has("--morte"):
		scena = "morte"
	if OS.get_cmdline_user_args().has("--foglio"):
		set_process(false)
		_foglio()
	else:
		_mostra(0.0)


func _mostra(a: float) -> void:
	regia.play(scena)
	regia.seek(a, true)
	regia.pause()
	mosse.play(scena)
	mosse.seek(a, true)
	mosse.pause()


func _process(dt: float) -> void:
	t += dt
	var lung := regia.get_animation(scena).length
	if t > lung + 1.5:
		t = 0.0
	_mostra(floorf(minf(t, lung) * PASSO) / PASSO)


func _unhandled_key_input(ev: InputEvent) -> void:
	if ev.pressed and (ev as InputEventKey).keycode == KEY_SPACE:
		t = 0.0
	if ev.pressed and (ev as InputEventKey).keycode == KEY_M:
		scena = "trasforma" if scena == "morte" else "morte"
		t = 0.0


func _foglio() -> void:
	var foglio: Image = null
	for i in ISTANTI.size():
		_mostra(ISTANTI[i])
		for k in 5:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.resize(480, 480 * img.get_height() / img.get_width())
		img.convert(Image.FORMAT_RGBA8)
		if foglio == null:
			foglio = Image.create(img.get_width() * 3, img.get_height() * 4, false, Image.FORMAT_RGBA8)
		foglio.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i((i % 3) * img.get_width(), (i / 3) * img.get_height()))
	foglio.save_png("user://casellante_regia.png")
	print("CASELLANTE REGIA OK")
	get_tree().quit()
