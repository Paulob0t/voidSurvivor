extends Control

# Menú principal de Void Survivor: Jugar, Controles, Salir.
# Muestra el récord guardado y la plataforma donde corre el juego.

const ESCENA_JUEGO := "res://scenes/Main.tscn"
const VERSION := "v0.9 BETA"

const COLOR_ACENTO := Color(1.0, 0.66, 0.22)
const COLOR_TEXTO := Color(0.88, 0.91, 0.96)
const COLOR_TENUE := Color(0.55, 0.60, 0.68)

var fuente: Font
var layout: VBoxContainer
var centro: CenterContainer
var titulo: Label
var subtitulo: Label
var panel_botones: VBoxContainer
var panel_controles: PanelContainer
var cortina: ColorRect
var lbl_cargando: Label
var tiempo := 0.0
var cambiando := false


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fuente = load("res://assets/fonts/Primary.ttf")
	_construir_fondo()
	_construir_titulo()
	_construir_botones()
	_construir_record()
	_construir_pie()
	_construir_controles()
	_construir_cortina()

	# Entrada con fundido
	var tw := create_tween()
	tw.tween_property(cortina, "color:a", 0.0, 0.6)


func _process(delta: float) -> void:
	tiempo += delta
	if titulo:
		var pulso := 0.85 + sin(tiempo * 2.2) * 0.15
		titulo.add_theme_color_override("font_color", COLOR_ACENTO * Color(pulso, pulso, pulso, 1.0))
		titulo.add_theme_constant_override("outline_size", int(10 + sin(tiempo * 2.2) * 4))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and panel_controles.visible:
			_cerrar_controles()
		elif (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE) and not panel_controles.visible:
			_on_jugar()


# ---------------------------------------------------------------- Construcción UI

func _construir_fondo() -> void:
	var fondo := ColorRect.new()
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform vec4 c_top : source_color = vec4(0.02, 0.025, 0.05, 1.0);
uniform vec4 c_bottom : source_color = vec4(0.10, 0.05, 0.02, 1.0);
void fragment() {
	vec2 uv = UV;
	vec3 col = mix(c_top.rgb, c_bottom.rgb, smoothstep(0.2, 1.0, uv.y));
	// Rejilla en perspectiva del piso de la arena
	float horizon = 0.62;
	if (uv.y > horizon) {
		float d = (uv.y - horizon) / (1.0 - horizon);
		float z = 1.0 / max(d, 0.001);
		float gx = abs(fract((uv.x - 0.5) * z * 2.0) - 0.5);
		float gz = abs(fract(z * 0.6 - TIME * 0.35) - 0.5);
		float line = smoothstep(0.03 * z, 0.0, min(gx, gz) ) ;
		col += vec3(1.0, 0.55, 0.15) * line * d * 0.45;
	}
	// Brillo del horizonte
	col += vec3(1.0, 0.5, 0.1) * exp(-abs(uv.y - horizon) * 30.0) * 0.35;
	// Viñeta
	float v = smoothstep(1.1, 0.35, length(uv - vec2(0.5)));
	col *= v;
	// Líneas de barrido
	col *= 0.93 + 0.07 * sin(uv.y * 900.0);
	COLOR = vec4(col, 1.0);
}
"""
	mat.shader = sh
	fondo.material = mat
	add_child(fondo)

	# Partículas de ceniza flotando
	var ceniza := CPUParticles2D.new()
	ceniza.amount = 70
	ceniza.lifetime = 9.0
	ceniza.preprocess = 9.0
	ceniza.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	ceniza.emission_rect_extents = Vector2(700, 10)
	ceniza.position = Vector2(640, 740)
	ceniza.direction = Vector2(0, -1)
	ceniza.spread = 25.0
	ceniza.gravity = Vector2.ZERO
	ceniza.initial_velocity_min = 25.0
	ceniza.initial_velocity_max = 70.0
	ceniza.scale_amount_min = 1.5
	ceniza.scale_amount_max = 3.5
	ceniza.color = Color(1.0, 0.6, 0.2, 0.55)
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 0.7, 0.3, 0.0))
	grad.add_point(0.2, Color(1, 0.6, 0.2, 0.7))
	grad.set_color(grad.get_point_count() - 1, Color(1, 0.4, 0.1, 0.0))
	ceniza.color_ramp = grad
	add_child(ceniza)


func _label(texto: String, tam: int, color: Color) -> Label:
	var l := Label.new()
	l.text = texto
	if fuente:
		l.add_theme_font_override("font", fuente)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	return l


func _construir_titulo() -> void:
	layout = VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.offset_left = 24
	layout.offset_right = -24
	layout.offset_top = 56
	layout.offset_bottom = -18
	layout.add_theme_constant_override("separation", 6)
	add_child(layout)

	titulo = _label("VOID SURVIVOR", 72, COLOR_ACENTO)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_color_override("font_outline_color", Color(0.6, 0.15, 0.0, 0.55))
	layout.add_child(titulo)

	subtitulo = _label("ARENA 3D  ·  SOBREVIVE A LAS OLEADAS DEL VACÍO", 18, COLOR_TEXTO)
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(subtitulo)

	centro = CenterContainer.new()
	centro.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(centro)


func _estilo_boton(color_borde: Color, fondo_a: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.09, fondo_a)
	sb.border_color = color_borde
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


func _crear_boton(texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(320, 54)
	if fuente:
		b.add_theme_font_override("font", fuente)
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", COLOR_TEXTO)
	b.add_theme_color_override("font_hover_color", Color(0.05, 0.05, 0.07))
	b.add_theme_color_override("font_focus_color", COLOR_TEXTO)
	b.add_theme_stylebox_override("normal", _estilo_boton(Color(1, 0.66, 0.22, 0.45), 0.75))
	var hover := _estilo_boton(COLOR_ACENTO, 1.0)
	hover.bg_color = COLOR_ACENTO
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("focus", _estilo_boton(COLOR_ACENTO, 0.75))
	b.pressed.connect(accion)
	b.mouse_entered.connect(func(): SoundFX.play_oneshot(self, "ui", -14.0, 1.4))
	return b


func _construir_botones() -> void:
	panel_botones = VBoxContainer.new()
	panel_botones.add_theme_constant_override("separation", 14)
	centro.add_child(panel_botones)

	var b_jugar := _crear_boton("JUGAR", _on_jugar)
	panel_botones.add_child(b_jugar)
	panel_botones.add_child(_crear_boton("CONTROLES", _abrir_controles))
	if not OS.has_feature("web"):
		panel_botones.add_child(_crear_boton("SALIR", _on_salir))
	b_jugar.call_deferred("grab_focus")


func _construir_record() -> void:
	var datos := Records.cargar()
	var texto := "RÉCORD: %06d PTS  ·  OLEADA MÁX: %02d" % [datos["mejor_puntaje"], datos["mejor_oleada"]]
	if int(datos["partidas"]) == 0:
		texto = "SIN RÉCORD AÚN — ¡SÉ EL PRIMERO!"
	var l := _label(texto, 16, COLOR_ACENTO)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(l)


func _construir_pie() -> void:
	var pie := HBoxContainer.new()
	layout.add_child(pie)

	var plataforma := "Plataforma: %s" % OS.get_name()
	if OS.has_feature("web"):
		plataforma += " (navegador)"
	var izq := _label(plataforma, 13, COLOR_TENUE)
	izq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie.add_child(izq)

	var autor := _label("Paulo Essau Armenta Quezada  ·  UTL", 13, COLOR_TENUE)
	autor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	autor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie.add_child(autor)

	var der := _label("%s  ·  Godot %s" % [VERSION, Engine.get_version_info()["string"]], 13, COLOR_TENUE)
	der.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	der.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie.add_child(der)


func _construir_controles() -> void:
	panel_controles = PanelContainer.new()
	panel_controles.custom_minimum_size = Vector2(660, 0)
	var sb := _estilo_boton(COLOR_ACENTO, 0.96)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 22
	sb.content_margin_bottom = 22
	panel_controles.add_theme_stylebox_override("panel", sb)
	panel_controles.visible = false
	centro.add_child(panel_controles)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel_controles.add_child(v)

	var t := _label("CONTROLES", 30, COLOR_ACENTO)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)

	var filas := [
		["W A S D", "Moverse"],
		["RATÓN", "Apuntar / mirar"],
		["CLIC IZQUIERDO", "Disparar"],
		["CLIC DERECHO", "Apuntar con mira (ADS)"],
		["ESPACIO", "Saltar"],
		["SHIFT", "Correr"],
		["C / CTRL", "Agacharse  ·  Deslizarse (corriendo)"],
		["G", "Rocket Jump"],
		["Q", "Onda de choque (al desbloquearla)"],
		["1 2 3 / RUEDA", "Cambiar arma"],
		["E", "Comprar · Abrir puertas · Caja Misteriosa"],
		["MANTÉN F", "Reparar ventanas (+10 pts por tablón)"],
		["V", "Cámara en tercera persona"],
		["ESC", "Pausa"],
	]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 30)
	grid.add_theme_constant_override("v_separation", 5)
	v.add_child(grid)
	for f in filas:
		grid.add_child(_label(f[0], 16, COLOR_ACENTO))
		grid.add_child(_label(f[1], 16, COLOR_TEXTO))

	var objetivo := _label("Objetivo: sobrevive el mayor número de oleadas. Tienes 3 vidas.\nGana puntos al eliminar enemigos y gástalos en puertas, armas y mejoras.", 14, COLOR_TENUE)
	objetivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(objetivo)

	var cerrar := _crear_boton("VOLVER", _cerrar_controles)
	cerrar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(cerrar)


func _construir_cortina() -> void:
	cortina = ColorRect.new()
	cortina.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cortina.color = Color(0, 0, 0, 1)
	cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cortina)

	lbl_cargando = _label("CARGANDO ARENA...", 24, COLOR_ACENTO)
	lbl_cargando.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl_cargando.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_cargando.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_cargando.visible = false
	add_child(lbl_cargando)


# ---------------------------------------------------------------- Acciones

func _on_jugar() -> void:
	if cambiando:
		return
	cambiando = true
	SoundFX.play_oneshot(self, "wave", -6.0)
	var tw := create_tween()
	tw.tween_property(cortina, "color:a", 1.0, 0.45)
	await tw.finished
	lbl_cargando.visible = true
	# Esperar dos cuadros para que se dibuje "CARGANDO" antes de construir el mapa.
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file(ESCENA_JUEGO)


func _abrir_controles() -> void:
	SoundFX.play_oneshot(self, "ui", -8.0)
	panel_botones.visible = false
	panel_controles.visible = true


func _cerrar_controles() -> void:
	SoundFX.play_oneshot(self, "ui", -8.0)
	panel_controles.visible = false
	panel_botones.visible = true
	if panel_botones.get_child_count() > 0:
		(panel_botones.get_child(0) as Button).grab_focus()


func _on_salir() -> void:
	get_tree().quit()
