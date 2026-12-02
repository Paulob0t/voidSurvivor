extends Node3D

@onready var texto_plataforma: Label = $InterfazDespliegue/TextoPlataforma
@onready var boton_salir: Button = $InterfazDespliegue/BotonSalir


func _ready() -> void:
	texto_plataforma.text = "Estás jugando desde: " + OS.get_name()

	if OS.has_feature("web"):
		boton_salir.visible = false
		texto_plataforma.text += "\n(Para salir, cierra la pestaña del navegador)"
	else:
		boton_salir.visible = true


func _on_boton_salir_pressed() -> void:
	print("Cerrando aplicación desde Terminal de Despliegue (", OS.get_name(), ")...")
	get_tree().quit()
