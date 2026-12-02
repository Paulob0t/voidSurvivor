extends CharacterBody3D

signal health_changed(current_hp, max_hp)
signal lives_changed(current_lives)
signal score_changed(new_score)
signal magic_cooldown_changed(current, max_time)
signal weapon_changed(weapon_index, weapon_name, is_unlocked)
signal weapon_unlocked(weapon_name)
signal ability_unlocked(ability_name)
signal player_died()

const WALK_SPEED := 8.8
const SPRINT_SPEED := 13.8
const CROUCH_SPEED := 5.2
const SLIDE_SPEED := 19.5
const JUMP_VELOCITY := 9.2
const GRAVITY := 24.0
const MOUSE_SENSITIVITY := 0.0022

const STAND_CAM_Y := 1.55
const CROUCH_CAM_Y := 0.92
const SLIDE_DURATION := 0.65

const MAGIC_MAX_COOLDOWN := 3.5

enum WeaponType { PISTOL = 0, RIFLE = 1, SHOTGUN = 2 }
var current_weapon: int = WeaponType.PISTOL
var unlocked_weapons = [true, false, false]

var unlocked_shockwave := false
var shockwave_cooldown := 5.0
var shockwave_timer := 0.0

var weapon_stats = {
	WeaponType.PISTOL: {"cooldown": 0.17, "damage": 35.0, "pellets": 1, "spread": 0.01, "name": "M1911 BLASTER"},
	WeaponType.RIFLE: {"cooldown": 0.085, "damage": 24.0, "pellets": 1, "spread": 0.025, "name": "FUSIL TÁCTICO"},
	WeaponType.SHOTGUN: {"cooldown": 0.60, "damage": 30.0, "pellets": 7, "spread": 0.075, "name": "ESCOPETA DE TRINCHERA"}
}

var max_hp := 100.0
var hp := 100.0
var lives := 3
var score := 500

var magic_timer := 0.0
var shoot_timer := 0.0
var invulnerable_timer := 0.0

# Regeneración de salud tras unos segundos sin recibir daño
const REGEN_DELAY := 4.0
const REGEN_RATE := 14.0
var regen_timer := 0.0

# Sacudida de cámara (screen shake)
var shake_intensidad := 0.0

var is_crouching := false
var is_sliding := false
var slide_timer := 0.0
var slide_dir := Vector3.ZERO
var is_ads := false
var third_person := false
var god_mode := false
var noclip := false

var bob_time := 0.0
var sway_offset := Vector2.ZERO
var mouse_input := Vector2.ZERO

var damage_multiplier := 1.0
var speed_multiplier := 1.0
var cooldown_reduction := 1.0
var extra_projectiles := 0

@onready var camera_pivot: Node3D = $PivoteCamara
@onready var camera: Camera3D = $PivoteCamara/Camara3D
@onready var gun_container: Node3D = $PivoteCamara/ContenedorArma
@onready var sfx_player: AudioStreamPlayer = $SFXPlayer
@onready var cuerpo_superviviente: Node3D = get_node_or_null("CuerpoSuperviviente")

var weapon_nodes = []
var muzzle_nodes = []
var flash_nodes = []
var hip_gun_pos := Vector3(0.28, -0.22, -0.45)
var ads_gun_pos := Vector3(0.0, -0.13, -0.34)
var projectile_scene: PackedScene


func aplicar_mejora(id_mejora: String) -> void:
	match id_mejora:
		"dmg_up":
			damage_multiplier += 0.25
		"speed_up":
			speed_multiplier += 0.20
		"heal_max":
			max_hp += 30.0
			hp = max_hp
			emit_signal("health_changed", hp, max_hp)
		"extra_life":
			lives += 1
			emit_signal("lives_changed", lives)
		"rocket_cool":
			cooldown_reduction *= 0.75
		"multishot":
			extra_projectiles += 1
		"unlock_shockwave":
			unlocked_shockwave = true
			emit_signal("ability_unlocked", "ONDA DE CHOQUE [Q]")
		"unlock_rifle":
			unlocked_weapons[1] = true
			emit_signal("weapon_unlocked", "FUSIL TÁCTICO")
		"unlock_shotgun":
			unlocked_weapons[2] = true
			emit_signal("weapon_unlocked", "ESCOPETA DE TRINCHERA")


func _ready() -> void:
	add_to_group("player")
	collision_mask = 3
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.35
	call_deferred("_capture_mouse")
	projectile_scene = load("res://scenes/Projectile.tscn")

	if gun_container:
		var w0 = gun_container.get_node_or_null("Arma0_Pistola")
		var w1 = gun_container.get_node_or_null("Arma1_Rifle")
		var w2 = gun_container.get_node_or_null("Arma2_Escopeta")
		weapon_nodes = [w0, w1, w2]
		for w in weapon_nodes:
			if w:
				muzzle_nodes.append(w.get_node_or_null("PuntoDisparo"))
				var flash = w.get_node_or_null("PuntoDisparo/DestelloDisparo")
				if flash:
					flash.visible = false
				flash_nodes.append(flash)
			else:
				muzzle_nodes.append(null)
				flash_nodes.append(null)

	_actualizar_visibilidad_arma()

	if cuerpo_superviviente:
		var mesh_sup = cuerpo_superviviente.find_child("characterMedium", true, false) as MeshInstance3D
		if mesh_sup:
			var mat = StandardMaterial3D.new()
			mat.albedo_texture = load("res://assets/characters/Skins/survivorMaleB.png")
			mat.roughness = 0.8
			mesh_sup.set_surface_override_material(0, mat)
		cuerpo_superviviente.visible = third_person

	emit_signal("health_changed", hp, max_hp)
	emit_signal("lives_changed", lives)
	emit_signal("score_changed", score)
	emit_signal("weapon_changed", current_weapon, weapon_stats[current_weapon]["name"], true)


func _capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		mouse_input = event.relative
		var sens := MOUSE_SENSITIVITY * (0.65 if is_ads else 1.0)
		rotate_y(-event.relative.x * sens)
		if camera_pivot:
			camera_pivot.rotate_x(-event.relative.y * sens)
			camera_pivot.rotation.x = clamp(camera_pivot.rotation.x, deg_to_rad(-85.0), deg_to_rad(85.0))

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1 and unlocked_weapons[0]:
			seleccionar_arma(0)
		elif event.keycode == KEY_2 and unlocked_weapons[1]:
			seleccionar_arma(1)
		elif event.keycode == KEY_3 and unlocked_weapons[2]:
			seleccionar_arma(2)
		elif event.keycode == KEY_Q:
			cast_shockwave()
		elif event.keycode == KEY_G:
			if magic_timer <= 0.0:
				cast_rocket_jump()
		elif event.keycode == KEY_V:
			third_person = not third_person
			if cuerpo_superviviente:
				cuerpo_superviviente.visible = third_person
		elif event.keycode == KEY_C or event.keycode == KEY_CTRL:
			_intentar_slide_o_agacharse()

	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cambiar_arma_ciclica(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cambiar_arma_ciclica(-1)


func _intentar_slide_o_agacharse() -> void:
	var vel_horiz := Vector3(velocity.x, 0, velocity.z)
	if is_on_floor() and Input.is_key_pressed(KEY_SHIFT) and vel_horiz.length() > 9.0 and not is_sliding:
		is_sliding = true
		is_crouching = true
		slide_timer = SLIDE_DURATION
		slide_dir = vel_horiz.normalized()
	else:
		is_crouching = not is_crouching
		is_sliding = false


func cambiar_arma_ciclica(step: int) -> void:
	var next = current_weapon
	for i in range(3):
		next = (next + step + 3) % 3
		if unlocked_weapons[next]:
			seleccionar_arma(next)
			break


func seleccionar_arma(idx: int) -> void:
	if idx < 0 or idx >= 3 or not unlocked_weapons[idx]:
		return
	current_weapon = idx
	_actualizar_visibilidad_arma()
	emit_signal("weapon_changed", current_weapon, weapon_stats[current_weapon]["name"], true)


func _actualizar_visibilidad_arma() -> void:
	for i in range(weapon_nodes.size()):
		if weapon_nodes[i]:
			weapon_nodes[i].visible = (i == current_weapon)


func set_noclip(enable: bool) -> void:
	noclip = enable
	if has_node("Colision"):
		$Colision.disabled = noclip
	velocity = Vector3.ZERO


func _physics_process(delta: float) -> void:
	if shoot_timer > 0.0:
		shoot_timer -= delta
		if shoot_timer <= 0.05:
			for flash in flash_nodes:
				if flash:
					flash.visible = false

	if magic_timer > 0.0:
		magic_timer -= delta
		emit_signal("magic_cooldown_changed", magic_timer, MAGIC_MAX_COOLDOWN)
	else:
		emit_signal("magic_cooldown_changed", 0.0, MAGIC_MAX_COOLDOWN)

	if shockwave_timer > 0.0:
		shockwave_timer -= delta

	if invulnerable_timer > 0.0:
		invulnerable_timer -= delta

	_procesar_regeneracion(delta)
	_procesar_sacudida(delta)

	if not is_on_floor() and not noclip:
		velocity.y -= GRAVITY * delta

	if noclip:
		var fly_dir := Vector3.ZERO
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): fly_dir -= camera.global_transform.basis.z
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): fly_dir += camera.global_transform.basis.z
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): fly_dir -= camera.global_transform.basis.x
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): fly_dir += camera.global_transform.basis.x
		if Input.is_key_pressed(KEY_SPACE): fly_dir.y += 1.0
		if Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_C): fly_dir.y -= 1.0
		var fly_spd := 26.0 if Input.is_key_pressed(KEY_SHIFT) else 15.0
		global_position += fly_dir.normalized() * fly_spd * delta
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var shoot_pressed = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_key_pressed(KEY_J)
			if shoot_pressed and shoot_timer <= 0.0:
				shoot()
		return

	if is_on_floor() and Input.is_key_pressed(KEY_SPACE):
		velocity.y = JUMP_VELOCITY
		is_crouching = false
		is_sliding = false

	var input_dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): input_dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): input_dir.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): input_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): input_dir.x += 1.0
	input_dir = input_dir.normalized()

	is_ads = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var is_sprinting = Input.is_key_pressed(KEY_SHIFT) and input_dir.y < 0 and not is_ads and not is_crouching

	if is_sliding:
		slide_timer -= delta
		var slide_spd := lerpf(CROUCH_SPEED, SLIDE_SPEED, clampf(slide_timer / SLIDE_DURATION, 0.0, 1.0)) * speed_multiplier
		velocity.x = slide_dir.x * slide_spd
		velocity.z = slide_dir.z * slide_spd
		if slide_timer <= 0.0 or not is_on_floor():
			is_sliding = false
			is_crouching = false
	else:
		var base_spd := WALK_SPEED
		if is_sprinting:
			base_spd = SPRINT_SPEED
		elif is_crouching or is_ads:
			base_spd = CROUCH_SPEED
		var speed := base_spd * speed_multiplier
		var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

		if direction:
			velocity.x = lerpf(velocity.x, direction.x * speed, delta * 14.0)
			velocity.z = lerpf(velocity.z, direction.z * speed, delta * 14.0)
		else:
			velocity.x = move_toward(velocity.x, 0, speed * delta * 16.0)
			velocity.z = move_toward(velocity.z, 0, speed * delta * 16.0)

	move_and_slide()

	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var shoot_pressed = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_key_pressed(KEY_J)
		if shoot_pressed and shoot_timer <= 0.0:
			shoot()

	if global_position.y < -12.0:
		perder_vida_por_caida()

	_actualizar_efectos_cineticos(delta, input_dir, is_sprinting)


func _procesar_regeneracion(delta: float) -> void:
	if regen_timer > 0.0:
		regen_timer -= delta
		return
	if hp < max_hp and hp > 0.0:
		hp = min(max_hp, hp + REGEN_RATE * delta)
		emit_signal("health_changed", hp, max_hp)


func sacudir_camara(intensidad: float) -> void:
	shake_intensidad = max(shake_intensidad, intensidad)


func _procesar_sacudida(delta: float) -> void:
	if not camera:
		return
	if shake_intensidad > 0.0:
		shake_intensidad = move_toward(shake_intensidad, 0.0, delta * 2.5)
		var s := shake_intensidad * shake_intensidad * 0.12
		camera.h_offset = randf_range(-s, s)
		camera.v_offset = randf_range(-s, s)
	elif camera.h_offset != 0.0 or camera.v_offset != 0.0:
		camera.h_offset = 0.0
		camera.v_offset = 0.0


func _actualizar_efectos_cineticos(delta: float, input_dir: Vector2, is_sprinting: bool) -> void:
	var target_cam_y := CROUCH_CAM_Y if (is_crouching or is_sliding) else STAND_CAM_Y
	if camera_pivot:
		camera_pivot.position.y = lerpf(camera_pivot.position.y, target_cam_y, delta * 14.0)
		var target_roll := deg_to_rad(-3.5) if is_sliding else deg_to_rad(-input_dir.x * 1.4)
		camera_pivot.rotation.z = lerpf(camera_pivot.rotation.z, target_roll, delta * 10.0)

	if camera:
		var desired_fov := 75.0
		if is_ads:
			desired_fov = 56.0
		elif is_sprinting or is_sliding:
			desired_fov = 85.0
		camera.fov = lerpf(camera.fov, desired_fov, delta * 12.0)

		var target_cam_pos := Vector3(0.55, 0.35, 2.7) if third_person else Vector3.ZERO
		camera.position = camera.position.lerp(target_cam_pos, delta * 14.0)

	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and horiz_speed > 0.6 and not is_sliding:
		bob_time += delta * (13.5 if is_sprinting else 9.0)
	else:
		bob_time = move_toward(bob_time, 0.0, delta * 6.0)

	sway_offset = sway_offset.lerp(Vector2(-mouse_input.x, mouse_input.y) * 0.0014, delta * 12.0)
	mouse_input = Vector2.ZERO

	var current_node = weapon_nodes[current_weapon] if current_weapon < weapon_nodes.size() else null
	if current_node:
		var base_target := ads_gun_pos if is_ads else hip_gun_pos
		var bob_amp := 0.005 if is_ads else (0.028 if is_sprinting else 0.016)
		var bob_vec := Vector3(
			cos(bob_time * 0.5) * bob_amp + clampf(sway_offset.x, -0.03, 0.03),
			abs(sin(bob_time)) * bob_amp + clampf(sway_offset.y, -0.03, 0.03),
			0.0
		)
		current_node.position = current_node.position.lerp(base_target + bob_vec, delta * 14.0)

	if cuerpo_superviviente and third_person:
		cuerpo_superviviente.scale.y = lerpf(cuerpo_superviviente.scale.y, 0.65 if is_crouching else 1.0, delta * 14.0)
		cuerpo_superviviente.position.y = abs(sin(bob_time)) * 0.08 if horiz_speed > 0.6 else 0.0


func shoot() -> void:
	var stats = weapon_stats[current_weapon]
	shoot_timer = stats["cooldown"]

	var tono := 1.0
	match current_weapon:
		WeaponType.RIFLE: tono = 1.25
		WeaponType.SHOTGUN: tono = 0.6
	SoundFX.play_oneshot(self, "pew", -8.0 if current_weapon == WeaponType.RIFLE else -5.0, tono * randf_range(0.95, 1.05))
	sacudir_camara(0.9 if current_weapon == WeaponType.SHOTGUN else 0.25)

	var current_node = weapon_nodes[current_weapon] if current_weapon < weapon_nodes.size() else null
	if current_node:
		current_node.position.z += 0.07 if is_ads else 0.12
		current_node.position.y += 0.012 if is_ads else 0.02
	if current_weapon < flash_nodes.size() and flash_nodes[current_weapon]:
		flash_nodes[current_weapon].visible = true

	if camera_pivot:
		var recoil_deg := 0.55 if is_ads else (0.95 if current_weapon != WeaponType.SHOTGUN else 2.2)
		camera_pivot.rotation.x = clamp(camera_pivot.rotation.x + deg_to_rad(recoil_deg), deg_to_rad(-85.0), deg_to_rad(85.0))

	var muzzle = muzzle_nodes[current_weapon] if current_weapon < muzzle_nodes.size() else null
	if projectile_scene and muzzle and camera:
		var forward = -camera.global_transform.basis.z
		var pellets = stats["pellets"] + extra_projectiles
		var spread_amt = stats["spread"] * (0.3 if is_ads else 1.0)

		for p in range(pellets):
			var proj = projectile_scene.instantiate()
			get_parent().add_child(proj)
			proj.global_position = muzzle.global_position

			var dir = forward
			if spread_amt > 0.0:
				var spread_x = randf_range(-spread_amt, spread_amt)
				var spread_y = randf_range(-spread_amt, spread_amt)
				dir = (dir + camera.global_transform.basis.x * spread_x + camera.global_transform.basis.y * spread_y).normalized()

			proj.direction = dir
			proj.damage = stats["damage"] * damage_multiplier
			proj.look_at(proj.global_position + dir, Vector3.UP)


func cast_rocket_jump() -> void:
	magic_timer = MAGIC_MAX_COOLDOWN * cooldown_reduction
	SoundFX.play_oneshot(self, "rocket", -4.0)
	sacudir_camara(0.6)

	velocity.y = 18.0
	var fwd = -global_transform.basis.z
	velocity.x += fwd.x * 8.5
	velocity.z += fwd.z * 8.5


func cast_shockwave() -> void:
	if not unlocked_shockwave or shockwave_timer > 0.0:
		return
	shockwave_timer = shockwave_cooldown
	SoundFX.play_oneshot(self, "rocket", -2.0, 0.6)
	sacudir_camara(1.2)

	var enemies = get_tree().get_nodes_in_group("enemies")
	for e in enemies:
		if is_instance_valid(e) and e is CharacterBody3D:
			var diff = e.global_position - global_position
			var dist = diff.length()
			if dist < 12.0:
				var push_dir = diff.normalized()
				push_dir.y = 0.5
				e.velocity += push_dir * 25.0
				if e.has_method("take_damage"):
					e.take_damage(40.0)


func verificar_desbloqueos(wave_num: int) -> void:
	if wave_num >= 2 and not unlocked_weapons[1]:
		unlocked_weapons[1] = true
		emit_signal("weapon_unlocked", "FUSIL TÁCTICO")
	if wave_num >= 3 and not unlocked_shockwave:
		unlocked_shockwave = true
		emit_signal("ability_unlocked", "ONDA DE CHOQUE [Q]")
	if wave_num >= 4 and not unlocked_weapons[2]:
		unlocked_weapons[2] = true
		emit_signal("weapon_unlocked", "ESCOPETA DE TRINCHERA")


func take_damage(amount: float) -> void:
	if god_mode or invulnerable_timer > 0.0:
		return

	invulnerable_timer = 0.3
	regen_timer = REGEN_DELAY
	hp -= amount
	SoundFX.play_oneshot(self, "hurt", -2.0, randf_range(0.85, 1.0))
	sacudir_camara(clampf(amount / 25.0, 0.4, 1.3))
	get_tree().call_group("juego", "flash_danio", clampf(amount / 60.0, 0.2, 0.55))

	if hp <= 0.0:
		perder_vida()
	else:
		emit_signal("health_changed", hp, max_hp)


func perder_vida() -> void:
	lives -= 1
	emit_signal("lives_changed", lives)
	if lives <= 0:
		hp = 0.0
		emit_signal("health_changed", hp, max_hp)
		emit_signal("player_died")
	else:
		_reaparecer()


func perder_vida_por_caida() -> void:
	perder_vida()


# Reaparece en la sala de inicio con 2 s de invulnerabilidad y empuja a los enemigos cercanos.
func _reaparecer() -> void:
	hp = max_hp
	emit_signal("health_changed", hp, max_hp)
	global_position = Vector3(0, 3, 2)
	velocity = Vector3.ZERO
	invulnerable_timer = 2.0
	regen_timer = 0.0
	sacudir_camara(1.5)
	get_tree().call_group("juego", "flash_danio", 0.8)
	get_tree().call_group("juego", "_mostrar_banner", "VIDA PERDIDA — QUEDAN %d" % lives, 2.0)
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is CharacterBody3D:
			var diff: Vector3 = e.global_position - global_position
			if diff.length() < 6.0:
				var dir := Vector3(diff.x, 0.0, diff.z).normalized()
				e.velocity += dir * 14.0 + Vector3.UP * 4.0


func add_score(pts: int) -> void:
	score += pts
	emit_signal("score_changed", score)
