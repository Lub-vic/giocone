extends RefCounted
## Variante MINIATURA ("mondo delle pulci"): il mondo scalato a pochi punti, tutto minuscolo.
## PROGETTO MESSO DA PARTE: resta solo il mockup (--miniatura, con --miniextra=N e --miniris=LARGHEZZA per variare).
## La versione normale non cambia.

static func attiva() -> bool:
	return OS.has_feature("miniatura") or OS.get_cmdline_user_args().has("--miniatura")


static func _arg(nome: String, base: float) -> float:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with(nome + "="):
			return float(str(a).substr(nome.length() + 1))
	return base


## di quanto sale la camera oltre l'altezza normale del mondo (28)
static func extra() -> float:
	return _arg("--miniextra", 100.0)


static func risoluzione() -> Vector2i:
	var w := int(_arg("--miniris", 480.0))
	return Vector2i(w, int(round(w * 9.0 / 16.0)))
