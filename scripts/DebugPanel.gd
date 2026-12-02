extends CanvasLayer

var activo: bool = false
var indice_tp: int = 0
const PUNTOS_TP := [
	{"nombre": "SALA DE INICIO", "pos": Vector3(0, 1.5, 2)},
	{"nombre": "SALA DEL REACTOR", "pos": Vector3(0, 1.5, -33)},
	{"nombre": "PUENTE DE LA FORJA (2° PISO)", "pos": Vector3(0, 5.5, 34)},
	{"nombre": "ARMERÍA ESTE (2° PISO)", "pos": Vector3(48, 5.5, 0)}
]

var panel: PanelContainer
var lbl_info: Label
var lbl_feedback: Label
var feedback_timer: float = 0.0


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_construir_ui()
	panel.visible = activo


func _construir_ui() -> void:
	panel = PanelContainer.new()
	panel.position = Vector2(16, 16)
	panel.custom_minimum_size = Vector2(370, 0)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.05, 0.08, 0.92)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.2, 0.95, 0.55, 0.9)
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	panel.add_child(vbox)

	var titulo := Label.new()
	titulo.text = "=== MODO DEPURADOR [Tecla B o F3] ==="
	titulo.add_theme_font_size_override("font_size", 15)
	titulo.add_theme_color_override("font_color", Color(0.2, 0.95, 0.55))
	vbox.add_child(titulo)

	lbl_info = Label.new()
	lbl_info.add_theme_font_size_override("font_size", 13)
	lbl_info.add_theme_color_override("font_color", Color(0.90, 0.94, 0.98))
	vbox.add_child(lbl_info)

	lbl_feedback = Label.new()
	lbl_feedback.text = "Listo — Usa teclas H, N, P, O, K, T o TAB + Clic"
	lbl_feedback.add_theme_font_size_override("font_size", 13)
	lbl_feedback.add_theme_color_override("font_color", Color(0.3, 1.0, 0.45))
	vbox.add_child(lbl_feedback)

	var ayuda := Label.new()
	ayuda.text = "[TAB] Liberar/Capturar Mouse | [B] Ocultar/Mostrar:"
	ayuda.add_theme_font_size_override("font_size", 12)
	ayuda.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	vbox.add_child(ayuda)

	_agregar_boton(vbox, "[H] Alternar Modo Dios (Invulnerable)", _toggle_god_mode)
	_agregar_boton(vbox, "[N] Alternar Noclip (Vuelo Libre)", _toggle_noclip)
	_agregar_boton(vbox, "[P] +5000 PTS + Todas las Armas", _dar_puntos_y_armas)
	_agregar_boton(vbox, "[O] Abrir Todas las Puertas del Mapa", _abrir_puertas)
	_agregar_boton(vbox, "[K] Matar Zombies Activos", _matar_zombies)
	_agregar_boton(vbox, "[T] Teletransportar Zona", _teletransportar)


func _agregar_boton(parent: VBoxContainer, texto: String, callback: Callable) -> void:
	var btn := Button.new()
	btn.text = texto
	btn.focus_mode = Control.FOCUS_NONE
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.add_theme_font_size_override("font_size", 12)
	btn.pressed.connect(callback)
	parent.add_child(btn)


func _mostrar_feedback(msg: String) -> void:
	if lbl_feedback:
		lbl_feedback.text = ">> " + msg
		lbl_feedback.add_theme_color_override("font_color", Color(1.0, 0.95, 0.3))
		feedback_timer = 2.5


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_B or event.keycode == KEY_F3 or event.keycode == KEY_F1 or event.keycode == KEY_QUOTELEFT:
			activo = not activo
			panel.visible = activo
			return

		if not activo:
			return

		match event.keycode:
			KEY_TAB:
				if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
					Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
					_mostrar_feedback("MOUSE LIBERADO (Haz clic en los botones)")
				else:
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
					_mostrar_feedback("MOUSE CAPTURADO")
			KEY_H:
				_toggle_god_mode()
			KEY_N:
				_toggle_noclip()
			KEY_P:
				_dar_puntos_y_armas()
			KEY_O:
				_abrir_puertas()
			KEY_K:
				_matar_zombies()
			KEY_T:
				_teletransportar()


func _process(delta: float) -> void:
	if feedback_timer > 0.0:
		feedback_timer -= delta
		if feedback_timer <= 0.0 and lbl_feedback:
			lbl_feedback.add_theme_color_override("font_color", Color(0.3, 1.0, 0.45))

	if not activo or not lbl_info:
		return

	var fps := Engine.get_frames_per_second()
	var frame_ms := 1000.0 / maxf(1.0, fps)
	var ram_mb := float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)

	var player := get_tree().get_first_node_in_group("player")
	var pos_str := "(0, 0, 0)"
	var vel_str := "0.0 m/s"
	var god_str := "OFF"
	var noclip_str := "OFF"

	if player and player is CharacterBody3D:
		var p: Vector3 = player.global_position
		pos_str = "(%.1f, %.1f, %.1f)" % [p.x, p.y, p.z]
		vel_str = "%.1f m/s" % player.velocity.length()
		if "god_mode" in player and player.god_mode:
			god_str = "ON"
		if "noclip" in player and player.noclip:
			noclip_str = "ON"

	var zombies_vivos := get_tree().get_nodes_in_group("enemies").size()
	var wave_num := 0
	var wm := get_parent().get_node_or_null("ControladorOleadas")
	if wm and "current_wave" in wm:
		wave_num = wm.current_wave

	var temp_str := "N/A"
	var reactor := get_parent().get_node_or_null("MundoReactor")
	if reactor and "temperatura" in reactor:
		temp_str = "%d °C" % reactor.temperatura

	var zonas_str := "spawn"
	var mapa := get_tree().get_first_node_in_group("mapa_zombies")
	if mapa and "zonas_desbloqueadas" in mapa:
		var activas: Array[String] = []
		for k in mapa.zonas_desbloqueadas.keys():
			if mapa.zonas_desbloqueadas[k]:
				activas.append(str(k))
		zonas_str = ", ".join(activas)

	lbl_info.text = (
		"FPS: %d (%.2f ms) | RAM: %.1f MB\n" % [fps, frame_ms, ram_mb] +
		"Pos: %s | Vel: %s\n" % [pos_str, vel_str] +
		"Oleada: %d | Zombies en escena: %d\n" % [wave_num, zombies_vivos] +
		"Zonas abiertas: %s\n" % zonas_str +
		"Reactor: %s\n" % temp_str +
		"GOD MODE [H]: %s | NOCLIP [N]: %s" % [god_str, noclip_str]
	)


func _toggle_god_mode() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player and "god_mode" in player:
		player.god_mode = not player.god_mode
		if player.god_mode:
			player.hp = player.max_hp
			player.emit_signal("health_changed", player.hp, player.max_hp)
		_mostrar_feedback("MODO DIOS: " + ("ACTIVADO" if player.god_mode else "DESACTIVADO"))


func _toggle_noclip() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player and player.has_method("set_noclip"):
		player.set_noclip(not player.noclip)
		_mostrar_feedback("NOCLIP VUELO: " + ("ACTIVADO" if player.noclip else "DESACTIVADO"))


func _dar_puntos_y_armas() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player:
		if player.has_method("add_score"):
			player.add_score(5000)
		if player.has_method("aplicar_mejora"):
			player.aplicar_mejora("unlock_rifle")
			player.aplicar_mejora("unlock_shotgun")
			player.aplicar_mejora("unlock_shockwave")
		_mostrar_feedback("+5000 PTS Y ARMAS DESBLOQUEADAS")


func _abrir_puertas() -> void:
	var mapa := get_tree().get_first_node_in_group("mapa_zombies")
	if mapa and mapa.has_method("abrir_todas_las_puertas"):
		mapa.abrir_todas_las_puertas()
		_mostrar_feedback("TODAS LAS PUERTAS Y ZONAS ABIERTAS")


func _matar_zombies() -> void:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e.has_method("die"):
			e.die()
			n += 1
	_mostrar_feedback("ELIMINADOS %d ZOMBIES" % n)


func _teletransportar() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player:
		var destino: Dictionary = PUNTOS_TP[indice_tp % PUNTOS_TP.size()]
		player.global_position = destino["pos"]
		indice_tp += 1
		_mostrar_feedback("TP -> " + str(destino["nombre"]))
