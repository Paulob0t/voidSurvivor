class_name ModalMejoras
extends Control

# Pantalla de elección de mejora al terminar cada oleada.
# Tres tarjetas animadas con ícono, categoría, descripción y el cambio de estadística.

signal mejora_elegida(indice: int)

const ANCHO_TARJETA := 250.0
const ALTO_TARJETA := 360.0

const CATEGORIAS := {
	"dmg_up": ["OFENSIVA", Color(1.0, 0.4, 0.28)],
	"multishot": ["OFENSIVA", Color(1.0, 0.4, 0.28)],
	"heal_max": ["SUPERVIVENCIA", Color(0.35, 0.9, 0.5)],
	"extra_life": ["SUPERVIVENCIA", Color(0.35, 0.9, 0.5)],
	"speed_up": ["MOVILIDAD", Color(0.3, 0.8, 1.0)],
	"rocket_cool": ["MOVILIDAD", Color(0.3, 0.8, 1.0)],
	"unlock_rifle": ["NUEVA ARMA", Color(1.0, 0.68, 0.22)],
	"unlock_shotgun": ["NUEVA ARMA", Color(1.0, 0.68, 0.22)],
	"unlock_shockwave": ["HABILIDAD", Color(0.72, 0.45, 1.0)],
}

var fuente: Font
var fondo: ColorRect
var titulo: Label
var subtitulo: Label
var fila: HBoxContainer
var tarjetas: Array[PanelContainer] = []
var estilos: Array[StyleBoxFlat] = []
var colores: Array[Color] = []
var bloqueado := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	fuente = load("res://assets/fonts/Primary.ttf")

	fondo = ColorRect.new()
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.color = Color(0.01, 0.015, 0.03, 0.78)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centro.add_child(v)

	titulo = _label("OLEADA SUPERADA", 38, Color(1.0, 0.68, 0.22))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_color_override("font_outline_color", Color(0.6, 0.2, 0.0, 0.6))
	titulo.add_theme_constant_override("outline_size", 10)
	v.add_child(titulo)

	subtitulo = _label("ELIGE UNA MEJORA  ·  CLIC O TECLAS 1  2  3", 14, Color(0.65, 0.7, 0.78))
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(subtitulo)

	var espacio := Control.new()
	espacio.custom_minimum_size = Vector2(0, 14)
	v.add_child(espacio)

	fila = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 26)
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fila)


func _label(texto: String, tam: int, color: Color) -> Label:
	var l := Label.new()
	l.text = texto
	if fuente:
		l.add_theme_font_override("font", fuente)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# Muestra las tarjetas. `mejoras` = lista de diccionarios {id, title, desc}.
func mostrar(mejoras: Array, oleada: int, jugador: Node) -> void:
	bloqueado = false
	titulo.text = "OLEADA %02d SUPERADA" % oleada
	for h in fila.get_children():
		h.queue_free()
	tarjetas.clear()
	estilos.clear()
	colores.clear()

	for i in range(mejoras.size()):
		var soporte := Control.new()
		soporte.custom_minimum_size = Vector2(ANCHO_TARJETA, ALTO_TARJETA)
		soporte.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fila.add_child(soporte)
		var t := _crear_tarjeta(mejoras[i], i, jugador)
		soporte.add_child(t)
		tarjetas.append(t)

	visible = true
	# Animación de entrada: fondo, título y tarjetas escalonadas desde abajo.
	fondo.modulate.a = 0.0
	titulo.modulate.a = 0.0
	subtitulo.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(fondo, "modulate:a", 1.0, 0.25)
	tw.tween_property(titulo, "modulate:a", 1.0, 0.3).set_delay(0.05)
	tw.tween_property(subtitulo, "modulate:a", 1.0, 0.3).set_delay(0.15)
	for i in range(tarjetas.size()):
		var t := tarjetas[i]
		t.position = Vector2(0, 70)
		t.modulate.a = 0.0
		t.scale = Vector2(0.92, 0.92)
		var d := 0.12 + i * 0.09
		tw.tween_property(t, "position:y", 0.0, 0.45).set_delay(d).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(t, "modulate:a", 1.0, 0.3).set_delay(d)
		tw.tween_property(t, "scale", Vector2.ONE, 0.45).set_delay(d).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _crear_tarjeta(m: Dictionary, indice: int, jugador: Node) -> PanelContainer:
	var id: String = m["id"]
	var cat: Array = CATEGORIAS.get(id, ["MEJORA", Color(0.8, 0.85, 0.9)])
	var col: Color = cat[1]

	var t := PanelContainer.new()
	t.size = Vector2(ANCHO_TARJETA, ALTO_TARJETA)
	t.pivot_offset = Vector2(ANCHO_TARJETA, ALTO_TARJETA) / 2.0
	t.mouse_filter = Control.MOUSE_FILTER_STOP
	t.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.045, 0.05, 0.075, 0.97)
	sb.border_color = Color(col.r, col.g, col.b, 0.45)
	sb.set_border_width_all(2)
	sb.border_width_top = 5
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(col.r, col.g, col.b, 0.0)
	sb.shadow_size = 18
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	t.add_theme_stylebox_override("panel", sb)
	estilos.append(sb)
	colores.append(col)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_child(v)

	var etiqueta := _label(cat[0], 12, col)
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(etiqueta)

	var icono := IconoMejora.new()
	icono.custom_minimum_size = Vector2(0, 116)
	icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icono.configurar(id, col)
	v.add_child(icono)

	var nombre := _label(m["title"], 19, Color(0.95, 0.96, 0.98))
	nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nombre.custom_minimum_size = Vector2(ANCHO_TARJETA - 40.0, 0)
	v.add_child(nombre)

	var linea := ColorRect.new()
	linea.custom_minimum_size = Vector2(0, 1)
	linea.color = Color(col.r, col.g, col.b, 0.3)
	linea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(linea)

	var desc := _label(m["desc"], 14, Color(0.72, 0.77, 0.84))
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(ANCHO_TARJETA - 40.0, 0)
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(desc)

	var stat := _label(_texto_estadistica(id, jugador), 15, col)
	stat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(stat)

	var tecla := _label("[ %d ]" % (indice + 1), 13, Color(0.55, 0.6, 0.68))
	tecla.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tecla)

	t.mouse_entered.connect(_resaltar.bind(indice, true))
	t.mouse_exited.connect(_resaltar.bind(indice, false))
	t.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			elegir(indice))
	return t


func _texto_estadistica(id: String, j: Node) -> String:
	if j == null:
		return ""
	match id:
		"dmg_up": return "DAÑO  x%.2f  →  x%.2f" % [j.damage_multiplier, j.damage_multiplier + 0.25]
		"multishot": return "PROYECTILES  +%d  →  +%d" % [j.extra_projectiles, j.extra_projectiles + 1]
		"speed_up": return "VELOCIDAD  %d%%  →  %d%%" % [round(j.speed_multiplier * 100.0), round((j.speed_multiplier + 0.2) * 100.0)]
		"heal_max": return "VIDA MÁX  %d  →  %d" % [j.max_hp, j.max_hp + 30]
		"extra_life": return "VIDAS  %d  →  %d" % [j.lives, j.lives + 1]
		"rocket_cool":
			var base: float = j.MAGIC_MAX_COOLDOWN * j.cooldown_reduction
			return "RECARGA  %.1fs  →  %.1fs" % [base, base * 0.75]
		"unlock_rifle", "unlock_shotgun", "unlock_shockwave": return "★  DESBLOQUEO  ★"
	return ""


func _resaltar(indice: int, activo: bool) -> void:
	if bloqueado or indice >= tarjetas.size():
		return
	var t := tarjetas[indice]
	var sb := estilos[indice]
	var col := colores[indice]
	sb.border_color = Color(col.r, col.g, col.b, 1.0 if activo else 0.45)
	sb.shadow_color = Color(col.r, col.g, col.b, 0.35 if activo else 0.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(t, "scale", Vector2(1.06, 1.06) if activo else Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(t, "position:y", -10.0 if activo else 0.0, 0.14)
	if activo:
		SoundFX.play_oneshot(self, "ui", -14.0, 1.5)


func elegir(indice: int) -> void:
	if bloqueado or not visible or indice < 0 or indice >= tarjetas.size():
		return
	bloqueado = true
	SoundFX.play_oneshot(self, "wave", -6.0, 1.4)
	var tw := create_tween().set_parallel(true)
	for i in range(tarjetas.size()):
		var t := tarjetas[i]
		if i == indice:
			estilos[i].border_color = colores[i]
			estilos[i].shadow_color = Color(colores[i].r, colores[i].g, colores[i].b, 0.6)
			tw.tween_property(t, "scale", Vector2(1.12, 1.12), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(t, "modulate", Color(1.6, 1.6, 1.6, 1.0), 0.08)
			tw.tween_property(t, "modulate", Color(1, 1, 1, 0.0), 0.25).set_delay(0.3)
		else:
			tw.tween_property(t, "modulate:a", 0.0, 0.2)
			tw.tween_property(t, "position:y", 40.0, 0.2)
	tw.tween_property(fondo, "modulate:a", 0.0, 0.25).set_delay(0.3)
	tw.tween_property(titulo, "modulate:a", 0.0, 0.2).set_delay(0.2)
	tw.tween_property(subtitulo, "modulate:a", 0.0, 0.2).set_delay(0.2)
	tw.chain().tween_callback(func():
		visible = false
		mejora_elegida.emit(indice))
