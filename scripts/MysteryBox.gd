extends StaticBody3D

signal box_relocated(new_pos)

@export var cost := 950
@export var is_open := false
@export var is_rolling := false
@export var player_in_range := false

var roll_timer := 0.0
var roll_duration := 4.2
var switch_timer := 0.0
var current_weapon_idx := 0
var won_weapon_id := ""

var weapons_pool = [
	{"id": "rifle", "name": "Fusil de Asalto", "model_idx": 0},
	{"id": "shotgun", "name": "Escopeta Táctica", "model_idx": 1},
	{"id": "blaster", "name": "Blaster Plasma", "model_idx": 2},
	{"id": "teddy", "name": "Oso Maldito", "model_idx": 3}
]

var spawn_locations = [
	Vector3(0, 0, -8),
	Vector3(-35, 0, -25),
	Vector3(35, 0, -25),
	Vector3(-25, 0, 35),
	Vector3(25, 0, 35)
]

@onready var anim_player = get_node_or_null("AnimationPlayer")
@onready var arm_models = get_node_or_null("PivoteFlotante")
@onready var interaction_label = get_node_or_null("TextoInteraccion")
@onready var omni_light = get_node_or_null("LuzInterior")

func _ready() -> void:
	if interaction_label:
		interaction_label.text = "Presiona [E] para Abrir Caja Misteriosa [Coste: 950]"
		interaction_label.visible = false
	_hide_all_weapons()

func _process(delta: float) -> void:
	if is_rolling:
		roll_timer -= delta
		switch_timer -= delta
		
		# Rotate floating weapon 360 deg
		if arm_models:
			arm_models.rotation.y += 10.0 * delta
		
		if switch_timer <= 0.0:
			switch_timer = max(0.08, (roll_duration - roll_timer) * 0.08)
			current_weapon_idx = (current_weapon_idx + 1) % weapons_pool.size()
			_show_weapon_by_idx(current_weapon_idx)
		
		if roll_timer <= 0.0:
			_finish_roll()

func _input(event: InputEvent) -> void:
	# Tecla E directa: el proyecto no define acciones en el Input Map.
	var presiono_e: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E
	if presiono_e and player_in_range and not is_rolling:
		var player = get_tree().get_first_node_in_group("player")
		if player and not is_open:
			if player.score >= cost:
				player.score -= cost
				if player.has_signal("score_changed"):
					player.emit_signal("score_changed", player.score)
				start_roll()
			else:
				if interaction_label:
					interaction_label.text = "Puntos insuficientes [Necesitas 950]"
		elif player and is_open and won_weapon_id != "":
			_take_weapon(player)

func start_roll() -> void:
	is_open = true
	is_rolling = true
	roll_timer = roll_duration
	switch_timer = 0.08
	if anim_player:
		anim_player.play("abrir")
	if interaction_label:
		interaction_label.text = "Girando..."

func _finish_roll() -> void:
	is_rolling = false
	# 20% teddy bear roll (relocation)
	if randf() < 0.22:
		won_weapon_id = "teddy"
		_show_weapon_by_idx(3)
		if interaction_label:
			interaction_label.text = "¡Oso Maldito! La caja cambia de lugar..."
		await get_tree().create_timer(2.0).timeout
		relocate_box()
	else:
		var chosen_idx = randi() % 3
		var chosen = weapons_pool[chosen_idx]
		won_weapon_id = chosen["id"]
		_show_weapon_by_idx(chosen_idx)
		if interaction_label:
			interaction_label.text = "Presiona [E] para Recoger: " + chosen["name"]
		# Auto close after 10s if not picked up
		await get_tree().create_timer(10.0).timeout
		if is_open:
			_close_box()

func _take_weapon(player: Node) -> void:
	if won_weapon_id == "rifle":
		if player.has_method("aplicar_mejora"):
			player.aplicar_mejora("unlock_rifle")
			player.seleccionar_arma(1)
	elif won_weapon_id == "shotgun":
		if player.has_method("aplicar_mejora"):
			player.aplicar_mejora("unlock_shotgun")
			player.seleccionar_arma(2)
	elif won_weapon_id == "blaster":
		if "damage_multiplier" in player:
			player.damage_multiplier += 0.35
	_close_box()

func _close_box() -> void:
	is_open = false
	won_weapon_id = ""
	_hide_all_weapons()
	if anim_player:
		anim_player.play("cerrar")
	if interaction_label:
		interaction_label.text = "Presiona [E] para Abrir Caja Misteriosa [Coste: 950]"

func relocate_box() -> void:
	_close_box()
	var new_pos = spawn_locations[randi() % spawn_locations.size()]
	while new_pos.distance_to(global_position) < 5.0:
		new_pos = spawn_locations[randi() % spawn_locations.size()]
	global_position = new_pos
	emit_signal("box_relocated", global_position)

func _show_weapon_by_idx(idx: int) -> void:
	if not arm_models: return
	for i in range(arm_models.get_child_count()):
		arm_models.get_child(i).visible = (i == idx)

func _hide_all_weapons() -> void:
	if not arm_models: return
	for child in arm_models.get_children():
		child.visible = false

func _on_area_deteccion_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_in_range = true
		if interaction_label:
			interaction_label.visible = true

func _on_area_deteccion_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_in_range = false
		if interaction_label:
			interaction_label.visible = false