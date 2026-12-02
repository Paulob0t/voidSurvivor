extends Node3D

@onready var player: CharacterBody3D = $Jugador
@onready var wave_manager: Node = $ControladorOleadas

# Panel de Estado Inferior Izquierdo
@onready var stats_panel: PanelContainer = $HUD/PanelEstado
@onready var hp_bar: ProgressBar = $HUD/PanelEstado/VBox/BarraSalud
@onready var lbl_hp_val: Label = $HUD/PanelEstado.find_child("ValorSalud", true, false)
@onready var magic_bar: ProgressBar = $HUD/PanelEstado/VBox/BarraMagia
@onready var lbl_magic_val: Label = $HUD/PanelEstado.find_child("ValorMagia", true, false)
@onready var lbl_gun: Label = $HUD/PanelEstado.find_child("EtiquetaArma", true, false)

# Tarjeta Compacta Superior Derecha
@onready var lbl_score: Label = $HUD/TarjetaSuperior.find_child("EtiquetaPuntaje", true, false)
@onready var lbl_wave: Label = $HUD/TarjetaSuperior.find_child("EtiquetaOleada", true, false)
@onready var lbl_enemies: Label = $HUD/TarjetaSuperior.find_child("EtiquetaEnemigos", true, false)
@onready var lbl_lives: Label = $HUD/TarjetaSuperior.find_child("EtiquetaVidas", true, false)

# Banners y Paneles
@onready var banner_wave: Label = $HUD/AnuncioOleada
@onready var damage_flash: ColorRect = $HUD/DamageFlash
@onready var game_over_panel: PanelContainer = $HUD/PanelFinPartida
@onready var lbl_final_score: Label = $HUD/PanelFinPartida/VBox/EtiquetaPuntajeFinal

# Menú de Pausa
@onready var menu_pausa: PanelContainer = $HUD/MenuPausa
@onready var btn_reanudar: Button = $HUD/MenuPausa.find_child("BotonReanudar", true, false)
@onready var btn_reiniciar: Button = $HUD/MenuPausa.find_child("BotonReiniciar", true, false)
@onready var btn_salir: Button = $HUD/MenuPausa.find_child("BotonSalir", true, false)

# Modal de Elección de Habilidades / Mejoras
@onready var modal_upgrades: Control = $HUD/MenuEleccionHabilidades
@onready var upgrade_cards_container: HBoxContainer = $HUD/MenuEleccionHabilidades.find_child("ContenedorOpciones", true, false)

var banner_timer := 0.0
var flash_alpha := 0.0
var current_offered_upgrades := []

const ESCENA_MENU := "res://scenes/MenuPrincipal.tscn"
# Duplicar nodos sin copiar sus conexiones de señales
const SIN_SENALES := Node.DUPLICATE_GROUPS | Node.DUPLICATE_SCRIPTS | Node.DUPLICATE_USE_INSTANTIATION

# Hitmarker (marca en la mira al acertar un disparo)
var hitmarker: Control
var hitmarker_lineas: Array[Line2D] = []
var hitmarker_alpha := 0.0
var hit_sound_cooldown := 0.0

# Pulso rojo con vida baja
var vida_baja := false
var tiempo_pulso := 0.0

# Fin de partida
var lbl_detalle_final: Label
var lbl_nuevo_record: Label
var partida_terminada := false

# Banco de Mejoras y Habilidades posibles (Roguelite Survivor Perks)
var all_perks = [
	{"id": "dmg_up", "title": "BALAS PERFORANTES", "desc": "+25% de daño con todas las armas."},
	{"id": "speed_up", "title": "BOTAS CINÉTICAS", "desc": "+20% de velocidad de movimiento y carrera."},
	{"id": "heal_max", "title": "INFUSIÓN CELULAR", "desc": "+30 Salud Máxima y curación completa."},
	{"id": "extra_life", "title": "BATERÍA DE CLONACIÓN", "desc": "+1 Vida extra inmediata para el superviviente."},
	{"id": "multishot", "title": "CANALIZADOR DOBLE", "desc": "+1 proyectil adicional por cada disparo."},
	{"id": "rocket_cool", "title": "SOBRECARGA DE SALTO", "desc": "-25% tiempo de recarga del Rocket Jump."},
	{"id": "unlock_shockwave", "title": "ONDA DE CHOQUE [Q]", "desc": "Habilidad activa: empuja y daña a los enemigos a 12 m."},
	{"id": "unlock_rifle", "title": "FUSIL TÁCTICO [2]", "desc": "Arma automática de alta cadencia."},
	{"id": "unlock_shotgun", "title": "ESCOPETA DE TRINCHERA [3]", "desc": "7 perdigones por disparo. Letal a corta distancia."}
]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("juego")
	get_tree().paused = false
	if game_over_panel:
		game_over_panel.visible = false
	if menu_pausa:
		menu_pausa.visible = false
	if modal_upgrades:
		modal_upgrades.visible = false
	# Reemplaza el panel de mejoras anterior por el modal animado (ModalMejoras.gd)
	var modal_nuevo := ModalMejoras.new()
	modal_nuevo.name = "ModalMejoras"
	$HUD.add_child(modal_nuevo)
	modal_nuevo.mejora_elegida.connect(_on_perk_chosen)
	modal_upgrades = modal_nuevo
	upgrade_cards_container = null
	if damage_flash:
		damage_flash.visible = true
		damage_flash.color = Color(1.0, 0.0, 0.0, 0.0)

	if banner_wave:
		banner_wave.visible = true
		banner_wave.text = "SISTEMA ACTIVO — SOBREVIVE AL VACÍO"
		banner_timer = 2.5

	# Conexiones con Jugador
	if player:
		player.health_changed.connect(_on_health_changed)
		player.lives_changed.connect(_on_lives_changed)
		player.score_changed.connect(_on_score_changed)
		player.magic_cooldown_changed.connect(_on_magic_cooldown_changed)
		player.weapon_changed.connect(_on_weapon_changed)
		player.weapon_unlocked.connect(_on_weapon_unlocked)
		player.ability_unlocked.connect(_on_ability_unlocked)
		player.player_died.connect(_on_player_died)
		# El jugador emite sus valores iniciales antes de que Main conecte las señales; sincronizar el HUD aquí.
		_on_health_changed(player.hp, player.max_hp)
		_on_lives_changed(player.lives)
		_on_score_changed(player.score)
		_on_weapon_changed(player.current_weapon, player.weapon_stats[player.current_weapon]["name"], true)

	# Conexiones con Controlador de Oleadas
	if wave_manager:
		wave_manager.wave_started.connect(_on_wave_started)
		wave_manager.wave_completed.connect(_on_wave_completed)
		wave_manager.enemies_remaining_updated.connect(_on_enemies_remaining_updated)

	# Conexiones Menú de Pausa
	if btn_reanudar:
		btn_reanudar.pressed.connect(toggle_pause)
	if btn_reiniciar:
		btn_reiniciar.pressed.connect(restart_game)
	if btn_salir:
		btn_salir.pressed.connect(_on_salir_pressed)
		var btn_menu := btn_salir.duplicate(SIN_SENALES) as Button
		btn_menu.name = "BotonMenu"
		btn_menu.text = "Menú Principal"
		btn_salir.get_parent().add_child(btn_menu)
		btn_salir.get_parent().move_child(btn_menu, btn_salir.get_index())
		btn_menu.pressed.connect(ir_al_menu)

	_construir_hitmarker()
	_construir_fin_partida()

	# Conectar botones de las tarjetas de mejoras
	if upgrade_cards_container:
		for i in range(3):
			var card = upgrade_cards_container.get_node_or_null("Opcion%d" % (i + 1))
			if card:
				var btn = card.find_child("BotonElegir", true, false) as Button
				if btn:
					btn.pressed.connect(_on_perk_chosen.bind(i))

	# Panel de depuración: oculto por defecto, se abre con B / F3.
	var DebugPanelScript = load("res://scripts/DebugPanel.gd")
	if DebugPanelScript:
		add_child(DebugPanelScript.new())

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if partida_terminada:
			if event.keycode == KEY_R or event.keycode == KEY_ENTER:
				restart_game()
			elif event.keycode == KEY_ESCAPE:
				ir_al_menu()
			return
		if event.keycode == KEY_ESCAPE and not modal_upgrades.visible:
			toggle_pause()
		elif modal_upgrades.visible:
			if event.keycode == KEY_1: modal_upgrades.elegir(0)
			elif event.keycode == KEY_2: modal_upgrades.elegir(1)
			elif event.keycode == KEY_3: modal_upgrades.elegir(2)

func toggle_pause() -> void:
	var is_paused = not get_tree().paused
	get_tree().paused = is_paused
	if menu_pausa:
		menu_pausa.visible = is_paused
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if is_paused else Input.MOUSE_MODE_CAPTURED








func _process(delta: float) -> void:
	if banner_timer > 0.0:
		banner_timer -= delta
		if banner_timer <= 0.0 and banner_wave:
			banner_wave.visible = false

	if flash_alpha > 0.0:
		flash_alpha = move_toward(flash_alpha, 0.0, delta * 3.0)

	# Pulso rojo tipo latido cuando la vida está por debajo del 30%
	var pulso := 0.0
	if vida_baja and not get_tree().paused:
		tiempo_pulso += delta
		pulso = (0.5 + 0.5 * sin(tiempo_pulso * 6.0)) * 0.22
	if damage_flash and not partida_terminada:
		damage_flash.color.a = max(flash_alpha, pulso)

	if hit_sound_cooldown > 0.0:
		hit_sound_cooldown -= delta
	if hitmarker_alpha > 0.0:
		hitmarker_alpha = move_toward(hitmarker_alpha, 0.0, delta * 4.5)
		if hitmarker:
			hitmarker.modulate.a = hitmarker_alpha
			var s := 1.0 + hitmarker_alpha * 0.35
			hitmarker.scale = Vector2(s, s)

func restart_game() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func ir_al_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(ESCENA_MENU)

func _on_salir_pressed() -> void:
	get_tree().quit()

func _on_health_changed(current: float, max_val: float) -> void:
	if hp_bar:
		hp_bar.max_value = max_val
		hp_bar.value = current
	if lbl_hp_val:
		lbl_hp_val.text = "%d%%" % int((current / max(1.0, max_val)) * 100.0)
	vida_baja = current < max_val * 0.3

func _on_lives_changed(lives: int) -> void:
	if lbl_lives:
		lbl_lives.text = "●".repeat(max(0, lives))

func _on_score_changed(new_score: int) -> void:
	if lbl_score:
		lbl_score.text = "%06d" % new_score

func _on_magic_cooldown_changed(remaining: float, total: float) -> void:
	if magic_bar:
		magic_bar.max_value = total
		magic_bar.value = total - remaining
	if lbl_magic_val:
		lbl_magic_val.text = "LISTO" if remaining <= 0.05 else "%.1fs" % remaining

func _on_weapon_changed(_weapon_index: int, weapon_name: String, _is_unlocked: bool) -> void:
	if lbl_gun:
		lbl_gun.text = weapon_name

func _on_weapon_unlocked(weapon_name: String) -> void:
	_mostrar_banner("ARMA DESBLOQUEADA: %s" % weapon_name, 2.0)

func _on_ability_unlocked(ability_name: String) -> void:
	_mostrar_banner("HABILIDAD: %s" % ability_name, 2.0)

func _mostrar_banner(texto: String, duracion: float) -> void:
	if banner_wave:
		banner_wave.text = texto
		banner_wave.visible = true
		banner_timer = duracion

# Llamado por el jugador al recibir daño
func flash_danio(intensidad: float) -> void:
	flash_alpha = max(flash_alpha, intensidad)

# Llamado por los enemigos (call_group "juego") al recibir un impacto
func mostrar_hitmarker(es_muerte: bool) -> void:
	hitmarker_alpha = 1.0
	var col := Color(1.0, 0.25, 0.2) if es_muerte else Color(1, 1, 1)
	for l in hitmarker_lineas:
		l.default_color = col
	if hit_sound_cooldown <= 0.0 or es_muerte:
		hit_sound_cooldown = 0.05
		SoundFX.play_oneshot(self, "kill" if es_muerte else "hitmarker", -4.0 if es_muerte else -10.0, randf_range(0.92, 1.08))

func _construir_hitmarker() -> void:
	var cont := $HUD.get_node_or_null("MiraContenedor")
	hitmarker = Control.new()
	hitmarker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hitmarker.modulate.a = 0.0
	hitmarker.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	$HUD.add_child(hitmarker)
	if cont:
		$HUD.move_child(hitmarker, cont.get_index() + 1)
	for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var l := Line2D.new()
		l.width = 2.5
		l.points = PackedVector2Array([d * 7.0, d * 15.0])
		l.default_color = Color.WHITE
		hitmarker.add_child(l)
		hitmarker_lineas.append(l)

func _construir_fin_partida() -> void:
	if not game_over_panel:
		return
	game_over_panel.offset_left = -240
	game_over_panel.offset_right = 240
	game_over_panel.offset_top = -150
	game_over_panel.offset_bottom = 150
	var sb := game_over_panel.get_theme_stylebox("panel").duplicate() as StyleBox
	if sb is StyleBoxFlat:
		(sb as StyleBoxFlat).bg_color.a = 0.96
		(sb as StyleBoxFlat).border_color = Color(0.95, 0.3, 0.3, 0.9)
		(sb as StyleBoxFlat).set_border_width_all(2)
		sb.content_margin_left = 24
		sb.content_margin_right = 24
		sb.content_margin_top = 18
		sb.content_margin_bottom = 18
	game_over_panel.add_theme_stylebox_override("panel", sb)
	var vbox := game_over_panel.get_node("VBox") as VBoxContainer
	vbox.add_theme_constant_override("separation", 10)
	var fuente = lbl_final_score.get_theme_font("font")

	lbl_detalle_final = Label.new()
	lbl_detalle_final.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_detalle_final.add_theme_font_override("font", fuente)
	lbl_detalle_final.add_theme_font_size_override("font_size", 14)
	lbl_detalle_final.add_theme_color_override("font_color", Color(0.65, 0.7, 0.78))
	vbox.add_child(lbl_detalle_final)

	lbl_nuevo_record = Label.new()
	lbl_nuevo_record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_nuevo_record.add_theme_font_override("font", fuente)
	lbl_nuevo_record.add_theme_font_size_override("font_size", 18)
	lbl_nuevo_record.add_theme_color_override("font_color", Color(1.0, 0.75, 0.2))
	lbl_nuevo_record.text = "¡NUEVO RÉCORD!"
	lbl_nuevo_record.visible = false
	vbox.add_child(lbl_nuevo_record)

	var plantilla := btn_reiniciar if btn_reiniciar else null
	var b1: Button = plantilla.duplicate(SIN_SENALES) if plantilla else Button.new()
	b1.text = "Reintentar  [R]"
	b1.pressed.connect(restart_game)
	vbox.add_child(b1)
	var b2: Button = plantilla.duplicate(SIN_SENALES) if plantilla else Button.new()
	b2.text = "Menú Principal  [ESC]"
	b2.pressed.connect(ir_al_menu)
	vbox.add_child(b2)

func _on_player_died() -> void:
	if partida_terminada:
		return
	partida_terminada = true
	vida_baja = false
	flash_alpha = 0.0
	if damage_flash:
		damage_flash.color = Color(0.0, 0.0, 0.0, 0.55)
	if banner_wave:
		banner_wave.visible = false
	banner_timer = 0.0
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if menu_pausa:
		menu_pausa.visible = false
	if modal_upgrades:
		modal_upgrades.visible = false
	SoundFX.play_oneshot(self, "gameover", -4.0)
	var oleada: int = wave_manager.current_wave if wave_manager else 0
	var puntaje: int = player.score if player else 0
	var record_previo := Records.cargar()
	var es_record := Records.registrar_partida(puntaje, oleada)
	if game_over_panel:
		game_over_panel.visible = true
	if lbl_final_score:
		lbl_final_score.text = "PUNTUACIÓN FINAL: %06d" % puntaje
	if lbl_detalle_final:
		lbl_detalle_final.text = "Llegaste a la oleada %02d  ·  Récord: %06d" % [oleada, max(puntaje, int(record_previo["mejor_puntaje"]))]
	if lbl_nuevo_record:
		lbl_nuevo_record.visible = es_record

func _on_wave_started(wave_num: int) -> void:
	if lbl_wave:
		lbl_wave.text = "OLEADA %02d" % wave_num
	_mostrar_banner("OLEADA %02d INICIADA" % wave_num, 2.5)
	SoundFX.play_oneshot(self, "wave", -6.0)

func _on_enemies_remaining_updated(count: int) -> void:
	if lbl_enemies:
		lbl_enemies.text = "%02d" % count

func _on_wave_completed(_wave_num: int) -> void:
	if partida_terminada:
		return
	_show_upgrade_modal()

func _show_upgrade_modal() -> void:
	if not modal_upgrades:
		return
	# No ofrecer desbloqueos que el jugador ya tiene
	var pool := []
	for perk in all_perks:
		match perk["id"]:
			"unlock_rifle":
				if player.unlocked_weapons[1]: continue
			"unlock_shotgun":
				if player.unlocked_weapons[2]: continue
			"unlock_shockwave":
				if player.unlocked_shockwave: continue
		pool.append(perk)
	pool.shuffle()
	current_offered_upgrades = pool.slice(0, 3)

	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var oleada: int = wave_manager.current_wave if wave_manager else 0
	modal_upgrades.mostrar(current_offered_upgrades, oleada, player)

func _on_perk_chosen(index: int) -> void:
	if index < 0 or index >= current_offered_upgrades.size():
		return
	var perk_id = current_offered_upgrades[index]["id"]
	if player and player.has_method("aplicar_mejora"):
		player.aplicar_mejora(perk_id)
	if modal_upgrades:
		modal_upgrades.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
