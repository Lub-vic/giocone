class_name CutSalta
extends RefCounted
## IL COMANDO PER SALTARE UNA CUTSCENE. Prima bastava "ui_accept" o "ui_cancel", ma sono gli stessi tasti di rotolata,
## interazione e attacco: chi combatteva e premeva un tasto al momento sbagliato si vedeva tagliare la scena.
## Ora si salta solo con ESC o START (premuti apposta, uno alla volta), mai con i tasti di gioco.

static var _prima := false


## vero nel fotogramma in cui ESC o START passano da non premuto a premuto; da chiamare a ogni fotogramma della scena
static func chiesto() -> bool:
	var giu := Input.is_key_pressed(KEY_ESCAPE)
	for pad in Input.get_connected_joypads():
		giu = giu or Input.is_joy_button_pressed(pad, JOY_BUTTON_START)
	var ora := giu and not _prima
	_prima = giu
	return ora


## Prima di far partire una regia: aspetta (dietro il nero) che i fotogrammi tornino regolari. Montare la scena blocca il gioco
## per un attimo, e la timeline partita nello stesso istante riprenderebbe gia' avanti, mangiandosi l'inizio.
static func calma(n: Node, almeno := 8, al_massimo := 60) -> void:
	var buoni := 0
	var media := 0.0
	for i in al_massimo:
		var t0 := Time.get_ticks_usec()
		await n.get_tree().process_frame
		if not is_instance_valid(n) or not n.is_inside_tree():
			return
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		buoni = buoni + 1 if ms < maxf(40.0, media * 1.3) else 0
		media = ms if i == 0 else minf(lerpf(media, ms, 0.3), 60.0)
		if i + 1 >= almeno and buoni >= 4:
			return
