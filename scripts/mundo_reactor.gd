extends Node3D

signal temperatura_cambiada(nuevo_color: Color)
signal telemetria_actualizada(rpm: float, potencia_mw: int, modo: String)

var temperatura: int = 50
var _velocidad_giro: float = 1.8
var _vibracion: float = 0.0
var _tiempo: float = 0.0
var _en_arena: bool = false
var _panel_abierto: bool = false
var _jugador_cerca: bool = false
var _tick_aura: float = 0.0

@onready var nucleo: MeshInstance3D = $Nucleo
@onready var anillo_interno: MeshInstance3D = $AnilloInterno
@onready var anillo_externo: MeshInstance3D = $AnilloExterno
@onready var luz_nucleo: OmniLight3D = $LuzNucleo
@onready var interfaz_panel: CanvasLayer = $InterfazPanel
@onready var estado_texto: Label = $InterfazPanel/EstadoTexto
@onready var barra_termica: ProgressBar = $InterfazPanel/BarraTermica
@onready var texto_telemetria: Label = $InterfazPanel/TextoTelemetria


func _ready() -> void:
	temperatura_cambiada.connect(_al_cambiar_color_nucleo)
	telemetria_actualizada.connect(_al_actualizar_telemetria)
	_en_arena = get_parent() != get_tree().root

	if _en_arena:
		$Camera3D.current = false
		$DirectionalLight3D.visible = false
		$WorldEnvironment.queue_free()
		interfaz_panel.visible = false
		var lbl3d := Label3D.new()
		lbl3d.position = Vector3(0, 2.6, 0)
		lbl3d.text = "REACTOR DEL VACÍO\n[ E ] PANEL DE CONTROL"
		lbl3d.font_size = 34
		lbl3d.modulate = Color(0.2, 0.95, 0.55)
		lbl3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(lbl3d)

	_actualizar_estado()


func _process(delta: float) -> void:
	_tiempo += delta

	# Rotación orbital 3D de anillos y vibración térmica del núcleo según la temperatura
	if anillo_interno:
		anillo_interno.rotate_y(delta * _velocidad_giro)
		anillo_interno.rotate_x(delta * _velocidad_giro * 0.6)
	if anillo_externo:
		anillo_externo.rotate_z(-delta * _velocidad_giro * 0.8)
		anillo_externo.rotate_y(-delta * _velocidad_giro * 0.4)

	if nucleo:
		var offset_x := sin(_tiempo * 42.0) * _vibracion
		var offset_z := cos(_tiempo * 37.0) * _vibracion
		nucleo.position = Vector3(offset_x, 1.0 + sin(_tiempo * 2.5) * 0.04, offset_z)

	if not _en_arena:
		return

	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player:
		_jugador_cerca = global_position.distance_to(player.global_position) <= 4.5
		if _panel_abierto and not _jugador_cerca:
			_cerrar_panel()

	_tick_aura += delta
	if _tick_aura >= 1.0:
		_tick_aura = 0.0
		_aplicar_aura_termica(player)


func _unhandled_input(event: InputEvent) -> void:
	if not _en_arena:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		if _panel_abierto:
			_cerrar_panel()
		elif _jugador_cerca:
			_abrir_panel()


func _abrir_panel() -> void:
	_panel_abierto = true
	interfaz_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _cerrar_panel() -> void:
	_panel_abierto = false
	interfaz_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_boton_sobrecarga_pressed() -> void:
	temperatura = clampi(temperatura + 15, 0, 120)
	_actualizar_estado()


func _on_boton_enfriar_pressed() -> void:
	temperatura = clampi(temperatura - 15, 0, 120)
	_actualizar_estado()


func _on_boton_estabilizar_pressed() -> void:
	temperatura = 50
	_actualizar_estado()


func _actualizar_estado() -> void:
	var color_estado: Color
	var etiqueta: String
	var modo_aura: String

	if temperatura >= 80:
		color_estado = Color("#e74c3c")
		etiqueta = "CRÍTICA"
		modo_aura = "PULSO ÍGNEO (QUEMA ENEMIGOS)"
		_velocidad_giro = 6.5
		_vibracion = 0.045
	elif temperatura <= 20:
		color_estado = Color("#3498db")
		etiqueta = "CONGELADO"
		modo_aura = "CAMPO CRIOGÉNICO (RALENTIZA)"
		_velocidad_giro = 0.35
		_vibracion = 0.0
	else:
		color_estado = Color("#2ecc71")
		etiqueta = "ESTABLE"
		modo_aura = "FLUJO VITAL (REGENERA ESCUDO)"
		_velocidad_giro = 2.0
		_vibracion = 0.005

	estado_texto.text = "NÚCLEO DEL REACTOR: %d°C [%s]" % [temperatura, etiqueta]
	estado_texto.add_theme_color_override("font_color", color_estado)

	temperatura_cambiada.emit(color_estado)
	telemetria_actualizada.emit(_velocidad_giro * 120.0, temperatura * 18, modo_aura)


func _al_cambiar_color_nucleo(nuevo_color: Color) -> void:
	var mat := nucleo.get_active_material(0) as StandardMaterial3D
	if mat:
		var tw := create_tween().set_parallel(true)
		tw.tween_property(mat, "albedo_color", nuevo_color, 0.25)
		tw.tween_property(mat, "emission", nuevo_color, 0.25)

	# Escalar dinámicamente el cilindro según la presión térmica
	var escala_obj := Vector3(1.18, 1.12, 1.18) if temperatura >= 80 else (Vector3(0.88, 0.92, 0.88) if temperatura <= 20 else Vector3.ONE)
	create_tween().tween_property(nucleo, "scale", escala_obj, 0.3).set_trans(Tween.TRANS_BACK)

	# Sincronizar luz 3D, anillos orbitales y barra térmica UI con el color de la señal
	if luz_nucleo:
		luz_nucleo.light_color = nuevo_color
		luz_nucleo.light_energy = 4.2 if temperatura >= 80 else (1.5 if temperatura <= 20 else 2.6)

	for anillo in [anillo_interno, anillo_externo]:
		if anillo:
			var mat_a := anillo.get_active_material(0) as StandardMaterial3D
			if mat_a:
				mat_a.albedo_color = nuevo_color
				mat_a.emission = nuevo_color

	if barra_termica:
		create_tween().tween_property(barra_termica, "value", float(temperatura), 0.25)
		barra_termica.modulate = nuevo_color


func _al_actualizar_telemetria(rpm: float, potencia_mw: int, modo: String) -> void:
	if texto_telemetria:
		texto_telemetria.text = "GIRO ANILLOS: %d RPM   |   POTENCIA: %d MW   |   MODO: %s" % [int(rpm), potencia_mw, modo]


func _aplicar_aura_termica(player: Node3D) -> void:
	const RADIO_AURA := 10.0
	if temperatura >= 80:
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if enemy is Node3D and global_position.distance_to(enemy.global_position) <= RADIO_AURA:
				if enemy.has_method("take_damage"):
					enemy.take_damage(12)
	elif temperatura <= 20:
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if enemy is Node3D and global_position.distance_to(enemy.global_position) <= RADIO_AURA:
				if "speed" in enemy:
					enemy.speed = max(1.5, enemy.speed * 0.85)
	else:
		if player and global_position.distance_to(player.global_position) <= RADIO_AURA:
			if "hp" in player and "max_hp" in player and player.hp < player.max_hp:
				player.hp = min(player.max_hp, player.hp + 3.0)
				if player.has_signal("health_changed"):
					player.health_changed.emit(player.hp, player.max_hp)
