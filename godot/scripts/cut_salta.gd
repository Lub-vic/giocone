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
