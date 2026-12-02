extends Node

signal wave_started(wave_num)
signal wave_completed(wave_num)
signal enemies_remaining_updated(count)

@export var zombie_scene: PackedScene
@export var runner_scene: PackedScene
@export var brute_scene: PackedScene
@export var toxic_scene: PackedScene
@export var frost_scene: PackedScene

var current_wave := 0
var enemies_to_spawn := 0
var enemies_alive := 0
var is_wave_active := false
var intermission_timer := 0.0
var spawn_interval := 1.15
var spawn_timer := 0.0


func _ready() -> void:
	zombie_scene = load("res://scenes/Enemy.tscn")
	runner_scene = load("res://scenes/EnemyRunner.tscn")
	brute_scene = load("res://scenes/EnemyBrute.tscn")
	toxic_scene = load("res://scenes/EnemyToxic.tscn")
	frost_scene = load("res://scenes/EnemyFrost.tscn")
	intermission_timer = 2.0


func _process(delta: float) -> void:
	if not is_wave_active:
		if intermission_timer > 0.0:
			intermission_timer -= delta
			if intermission_timer <= 0.0:
				start_next_wave()
		return

	if enemies_to_spawn > 0:
		spawn_timer -= delta
		if spawn_timer <= 0.0:
			spawn_timer = spawn_interval
			spawn_enemy()


func start_next_wave() -> void:
	current_wave += 1
	enemies_to_spawn = 6 + (current_wave * 4)
	enemies_alive = enemies_to_spawn
	# Cada oleada aparecen más rápido (mínimo 0.4 s entre enemigos)
	spawn_interval = max(0.4, 1.15 - 0.07 * (current_wave - 1))
	spawn_timer = 0.0
	is_wave_active = true
	emit_signal("wave_started", current_wave)
	emit_signal("enemies_remaining_updated", enemies_alive)


func spawn_enemy() -> void:
	enemies_to_spawn -= 1

	var roll = randf()
	var selected_scene = zombie_scene

	if current_wave >= 4:
		if roll < 0.20 and brute_scene:
			selected_scene = brute_scene
		elif roll < 0.40 and frost_scene:
			selected_scene = frost_scene
		elif roll < 0.65 and toxic_scene:
			selected_scene = toxic_scene
		elif roll < 0.85 and runner_scene:
			selected_scene = runner_scene
		else:
			selected_scene = zombie_scene
	elif current_wave >= 3:
		if roll < 0.25 and brute_scene:
			selected_scene = brute_scene
		elif roll < 0.55 and toxic_scene:
			selected_scene = toxic_scene
		elif roll < 0.80 and runner_scene:
			selected_scene = runner_scene
		else:
			selected_scene = zombie_scene
	elif current_wave >= 2:
		if roll < 0.40 and runner_scene:
			selected_scene = runner_scene
		elif roll < 0.70 and toxic_scene:
			selected_scene = toxic_scene
		else:
			selected_scene = zombie_scene
	else:
		selected_scene = zombie_scene

	if not selected_scene:
		selected_scene = zombie_scene

	var enemy = selected_scene.instantiate()
	var mapa := get_tree().get_first_node_in_group("mapa_zombies")
	if mapa and mapa.has_method("obtener_ventana_spawn_activa"):
		var ventana: Dictionary = mapa.obtener_ventana_spawn_activa()
		if not ventana.is_empty():
			enemy.position = ventana["spawn_pos"] + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))
			if "ventana_asignada" in enemy:
				enemy.ventana_asignada = ventana
				enemy.estado_ventana = 0
		else:
			enemy.position = Vector3(0, 1.5, -18)
	else:
		enemy.position = Vector3(0, 1.5, -18)

	if enemy.has_method("escalar_por_oleada"):
		enemy.escalar_por_oleada(current_wave)
	enemy.tree_exiting.connect(_on_enemy_tree_exiting)
	get_parent().add_child(enemy)


func _on_enemy_tree_exiting() -> void:
	if not is_wave_active:
		return
	enemies_alive = max(0, enemies_alive - 1)
	emit_signal("enemies_remaining_updated", enemies_alive)

	if enemies_alive == 0 and enemies_to_spawn == 0:
		is_wave_active = false
		intermission_timer = 4.0
		emit_signal("wave_completed", current_wave)
