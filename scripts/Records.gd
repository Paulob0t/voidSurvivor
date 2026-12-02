class_name Records
extends RefCounted

# Guarda y lee el récord del jugador en disco (user://records.cfg).
# En Windows: %APPDATA%/Godot/app_userdata/VoidSurvivor/
# En Linux: ~/.local/share/godot/app_userdata/VoidSurvivor/

const RUTA := "user://records.cfg"


static func cargar() -> Dictionary:
	var cfg := ConfigFile.new()
	var datos := {"mejor_puntaje": 0, "mejor_oleada": 0, "partidas": 0}
	if cfg.load(RUTA) == OK:
		datos["mejor_puntaje"] = int(cfg.get_value("record", "mejor_puntaje", 0))
		datos["mejor_oleada"] = int(cfg.get_value("record", "mejor_oleada", 0))
		datos["partidas"] = int(cfg.get_value("record", "partidas", 0))
	return datos


# Registra una partida terminada. Devuelve true si se superó el récord de puntaje.
static func registrar_partida(puntaje: int, oleada: int) -> bool:
	var datos := cargar()
	var nuevo_record: bool = puntaje > int(datos["mejor_puntaje"])
	var cfg := ConfigFile.new()
	cfg.set_value("record", "mejor_puntaje", max(puntaje, int(datos["mejor_puntaje"])))
	cfg.set_value("record", "mejor_oleada", max(oleada, int(datos["mejor_oleada"])))
	cfg.set_value("record", "partidas", int(datos["partidas"]) + 1)
	cfg.save(RUTA)
	return nuevo_record
