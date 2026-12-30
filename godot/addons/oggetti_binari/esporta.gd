@tool
extends EditorExportPlugin
## Le scene degli oggetti sono testo, e leggerle all'avvio costava decine di secondi. Qui, SOLO nell'export, ognuna
## diventa binaria dietro lo stesso percorso .tscn (remap). La conversione generale di Godot
## (convert_text_resources_to_binary) resta spenta: senza schermo perde i parametri degli ShaderMaterial e i personaggi
## diventano bianchi. Per lo stesso motivo una scena con uno ShaderMaterial qui resta testo.

const CARTELLE := ["res://scenes/oggetti/", "res://scenes/oggetti_nuovi/"]
const CACHE := "res://.godot/oggetti_binari/"      # una scena non cambiata non si riconverte
const DESTINAZIONE := "res://.godot/exported/oggetti_binari/"      # fuori dalle cartelle degli oggetti, o le varianti raddoppiano

var _pronti := {}      # percorso .tscn -> file binario nella cache


func _get_name() -> String:
	return "OggettiBinari"


func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
	_pronti.clear()
	DirAccess.make_dir_recursive_absolute(CACHE)
	var mancano := {}
	for cartella: String in CARTELLE:
		for tipo in DirAccess.get_directories_at(cartella):
			for f in DirAccess.get_files_at(cartella + tipo):
				if not f.ends_with(".tscn"):
					continue
				var p := cartella + tipo + "/" + f
				var bin := CACHE + (p + FileAccess.get_md5(p)).md5_text() + ".scn"
				if FileAccess.file_exists(bin):
					_pronti[p] = bin
				elif not FileAccess.get_file_as_string(p).contains("type=\"ShaderMaterial\""):
					mancano[p] = bin
	for p: String in mancano:
		ResourceLoader.load_threaded_request(p, "PackedScene", false, ResourceLoader.CACHE_MODE_IGNORE)
	for p: String in mancano:
		var ps := ResourceLoader.load_threaded_get(p) as PackedScene
		if ps != null and ResourceSaver.save(ps, mancano[p]) == OK:
			_pronti[p] = mancano[p]
		else:
			push_warning("Oggetti binari: resta in testo " + p)
	print("OGGETTI BINARI: %d scene, %d convertite adesso" % [_pronti.size(), mancano.size()])


func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
	if _pronti.has(path):
		add_file(DESTINAZIONE + (_pronti[path] as String).get_file(), FileAccess.get_file_as_bytes(_pronti[path]), true)
