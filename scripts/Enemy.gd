extends CharacterBody3D

signal enemy_killed(points)

@export var speed := 5.4
@export var max_health := 60.0
@export var damage := 22.0
@export var score_value := 100
@export var enemy_type := "normal"

var health := 60.0
var player: Node3D = null
var flash_timer := 0.0
var muerto := false

# Ataque cuerpo a cuerpo con tiempo de recarga (antes era daño por cuadro)
const DANIO_POR_GOLPE := 0.75
const RETARDO_PRIMER_GOLPE := 0.35
var attack_timer := RETARDO_PRIMER_GOLPE

# Sistema de Ventanas con Tablones (0 = yendo a ventana/rompiendo tablones, 1 = cruzando ventana, 2 = dentro del mapa)
var ventana_asignada: Dictionary = {}
var estado_ventana: int = 2
var timer_romper_tablon: float = 0.0

@onready var modelo_zombie = get_node_or_null("ModeloZombie")
var anim_player: AnimationPlayer = null
var mesh_zombie: MeshInstance3D = null
var base_material: StandardMaterial3D = null


# Llamado por el WaveManager antes de agregar el enemigo a la escena.
func escalar_por_oleada(oleada: int) -> void:
	var n := float(max(0, oleada - 1))
	max_health *= 1.0 + 0.12 * n
	speed *= min(1.25, 1.0 + 0.025 * n)


func _cooldown_ataque() -> float:
	match enemy_type:
		"brute": return 1.6
		"runner", "spider": return 0.8
		_: return 1.1


func _get_type_color() -> Color:
	match enemy_type:
		"brute":
			return Color(0.85, 0.35, 0.30)
		"runner":
			return Color(0.95, 0.82, 0.25)
		"toxic":
			return Color(0.25, 0.95, 0.35)
		"frost":
			return Color(0.35, 0.75, 1.0)
		_:
			return Color(0.78, 0.85, 0.82)


func _ready() -> void:
	add_to_group("enemies")
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.4
	health = max_health
	player = get_tree().get_first_node_in_group("player")

	if has_node("ModeloZombie"):
		modelo_zombie = get_node("ModeloZombie")
		anim_player = modelo_zombie.find_child("AnimationPlayer", true, false) as AnimationPlayer
		mesh_zombie = modelo_zombie.find_child("Zombie_Cylinder", true, false) as MeshInstance3D
		if not mesh_zombie:
			mesh_zombie = modelo_zombie.find_child("characterMedium", true, false) as MeshInstance3D

		if mesh_zombie:
			base_material = StandardMaterial3D.new()
			var tex = load("res://assets/zombie_quaternius/Zombie by @Quaternius/Blends/ZombieTexture.png")
			if not tex:
				tex = load("res://assets/characters/Skins/zombieA.png")
			base_material.albedo_texture = tex
			base_material.albedo_color = _get_type_color()
			base_material.roughness = 0.65

			if enemy_type == "brute":
				base_material.metallic = 0.4
			elif enemy_type == "toxic":
				base_material.emission_enabled = true
				base_material.emission = Color(0.15, 0.7, 0.2)
				base_material.emission_energy_multiplier = 0.8
			elif enemy_type == "frost":
				base_material.emission_enabled = true
				base_material.emission = Color(0.2, 0.5, 0.9)
				base_material.emission_energy_multiplier = 0.8

			mesh_zombie.set_surface_override_material(0, base_material)

	if anim_player:
		for anim_name in anim_player.get_animation_list():
			var anim = anim_player.get_animation(anim_name)
			if anim:
				anim.loop_mode = Animation.LOOP_LINEAR

		match enemy_type:
			"runner": anim_player.speed_scale = 1.9
			"toxic": anim_player.speed_scale = 1.45
			"brute": anim_player.speed_scale = 0.8
			"frost": anim_player.speed_scale = 1.05
			_: anim_player.speed_scale = 1.25

		if anim_player.has_animation("Zombie|ZombieRun"):
			anim_player.play("Zombie|ZombieRun")
		elif anim_player.has_animation("ZombieRun"):
			anim_player.play("ZombieRun")


func _calcular_direccion_evasion(dir_objetivo: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var origen := global_position + Vector3(0, 1.0, 0)
	var angulos := [0.0, 30.0, -30.0, 60.0, -60.0, 95.0, -95.0, 135.0, -135.0]

	for ang: float in angulos:
		var candidato := dir_objetivo.rotated(Vector3.UP, deg_to_rad(ang))
		var query := PhysicsRayQueryParameters3D.create(origen, origen + candidato * 2.3)
		query.exclude = [get_rid()]
		var hit := space.intersect_ray(query)
		if hit.is_empty() or (hit.get("collider") == player):
			return candidato
	return dir_objetivo


func _procesar_entrada_ventana(delta: float) -> bool:
	if ventana_asignada.is_empty() or estado_ventana == 2:
		return false

	if estado_ventana == 0:
		var atk_pos: Vector3 = ventana_asignada["attack_pos"]
		var diff := Vector3(atk_pos.x - global_position.x, 0.0, atk_pos.z - global_position.z)
		if diff.length() > 0.45:
			var dir := diff.normalized()
			velocity.x = dir.x * speed
			velocity.z = dir.z * speed
			look_at(global_position + dir, Vector3.UP)
		else:
			velocity.x = 0.0
			velocity.z = 0.0
			var inside_p: Vector3 = ventana_asignada["inside_pos"]
			look_at(Vector3(inside_p.x, global_position.y, inside_p.z), Vector3.UP)
			var tablones_activos: int = int(ventana_asignada.get("activos", 0))
			if tablones_activos > 0:
				if anim_player and anim_player.has_animation("Zombie|ZombieBite"):
					if anim_player.current_animation != "Zombie|ZombieBite":
						anim_player.play("Zombie|ZombieBite")
				timer_romper_tablon += delta
				if timer_romper_tablon >= 1.25:
					timer_romper_tablon = 0.0
					var mapa := get_tree().get_first_node_in_group("mapa_zombies")
					if mapa and mapa.has_method("dañar_tablon_ventana"):
						mapa.dañar_tablon_ventana(ventana_asignada)
			else:
				if anim_player and anim_player.has_animation("Zombie|ZombieRun"):
					anim_player.play("Zombie|ZombieRun")
				estado_ventana = 1
		move_and_slide()
		return true

	elif estado_ventana == 1:
		var in_pos: Vector3 = ventana_asignada["inside_pos"]
		var diff := Vector3(in_pos.x - global_position.x, 0.0, in_pos.z - global_position.z)
		if diff.length() > 0.45:
			var dir := diff.normalized()
			velocity.x = dir.x * speed
			velocity.z = dir.z * speed
			look_at(global_position + dir, Vector3.UP)
			move_and_slide()
			return true
		else:
			estado_ventana = 2
			return false

	return false


func _physics_process(delta: float) -> void:
	if flash_timer > 0.0:
		flash_timer -= delta
		if flash_timer <= 0.0 and base_material:
			base_material.albedo_color = _get_type_color()

	if not is_on_floor():
		velocity.y -= 24.0 * delta

	if _procesar_entrada_ventana(delta):
		return

	if not player:
		player = get_tree().get_first_node_in_group("player")

	if player:
		var target_pos = player.global_position
		var diff = target_pos - global_position
		diff.y = 0.0

		if diff.length() > 0.2:
			var dir = _calcular_direccion_evasion(diff.normalized())
			velocity.x = lerpf(velocity.x, dir.x * speed, delta * 10.0)
			velocity.z = lerpf(velocity.z, dir.z * speed, delta * 10.0)
			var look_target = global_position + Vector3(dir.x, 0.0, dir.z)
			if global_position.distance_to(look_target) > 0.05:
				look_at(look_target, Vector3.UP)
		else:
			velocity.x = 0
			velocity.z = 0

		var dist_to_player = global_position.distance_to(player.global_position)
		var attack_range = 2.4 if enemy_type == "brute" else 1.7
		if dist_to_player < attack_range and player.has_method("take_damage"):
			attack_timer -= delta
			if attack_timer <= 0.0:
				attack_timer = _cooldown_ataque()
				player.take_damage(damage * DANIO_POR_GOLPE)
			if anim_player and anim_player.has_animation("Zombie|ZombieBite"):
				if anim_player.current_animation != "Zombie|ZombieBite":
					anim_player.play("Zombie|ZombieBite")
		else:
			attack_timer = max(attack_timer, RETARDO_PRIMER_GOLPE)
		if dist_to_player >= attack_range and anim_player and anim_player.current_animation == "Zombie|ZombieBite":
			if anim_player.has_animation("Zombie|ZombieRun"):
				anim_player.play("Zombie|ZombieRun")

	move_and_slide()

	if global_position.y < -15.0:
		die()


func take_damage(amount: float) -> void:
	if muerto:
		return
	health -= amount
	_numero_flotante(str(int(round(amount))), Color(1.0, 0.92, 0.6), 1.6)
	get_tree().call_group("juego", "mostrar_hitmarker", health <= 0.0)
	flash_timer = 0.12
	if base_material:
		base_material.albedo_color = Color(3.0, 0.4, 0.4)

	if player:
		var knock_dir = (global_position - player.global_position).normalized()
		var knock_force = 2.0 if enemy_type == "brute" else 6.0
		velocity.x += knock_dir.x * knock_force
		velocity.z += knock_dir.z * knock_force

	if health <= 0.0:
		die()


func die() -> void:
	if muerto:
		return
	muerto = true
	_efecto_muerte()
	if not player:
		player = get_tree().get_first_node_in_group("player")
	if player and player.has_method("add_score"):
		player.add_score(score_value)
	emit_signal("enemy_killed", score_value)
	queue_free()


# ---------------------------------------------------------------- Efectos visuales

func _raiz_efectos() -> Node:
	var raiz := get_tree().current_scene
	return raiz if raiz else get_parent()


func _numero_flotante(texto: String, color: Color, altura: float, tam: int = 56) -> void:
	if not is_inside_tree():
		return
	var lbl := Label3D.new()
	lbl.text = texto
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.fixed_size = false
	lbl.pixel_size = 0.006
	lbl.font_size = tam
	lbl.outline_size = 12
	lbl.modulate = color
	lbl.outline_modulate = Color(0, 0, 0, 0.8)
	_raiz_efectos().add_child(lbl)
	lbl.global_position = global_position + Vector3(randf_range(-0.4, 0.4), altura, randf_range(-0.4, 0.4))
	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "global_position:y", lbl.global_position.y + 1.1, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.7).set_delay(0.25)
	tw.chain().tween_callback(lbl.queue_free)


func _efecto_muerte() -> void:
	if not is_inside_tree():
		return
	var raiz := _raiz_efectos()
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = 26
	p.lifetime = 0.9
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 9.0
	p.gravity = Vector3(0, -18, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var malla := BoxMesh.new()
	malla.size = Vector3(0.14, 0.14, 0.14)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = _get_type_color()
	mat.emission_enabled = true
	mat.emission = _get_type_color()
	mat.emission_energy_multiplier = 1.5
	malla.material = mat
	p.mesh = malla
	raiz.add_child(p)
	p.global_position = global_position + Vector3(0, 1.0, 0)
	p.emitting = true
	get_tree().create_timer(1.4).timeout.connect(p.queue_free)

	_numero_flotante("+%d" % score_value, Color(1.0, 0.7, 0.2), 2.3, 72)
