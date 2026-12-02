extends Node3D

var mat_muro: StandardMaterial3D
var mat_muro_oscuro: StandardMaterial3D
var mat_piso_sup: StandardMaterial3D
var mat_techo: StandardMaterial3D
var mat_madera: StandardMaterial3D
var mat_metal_puerta: StandardMaterial3D
var mat_marco: StandardMaterial3D

var estaciones_compra: Array[Dictionary] = []
var puertas: Array[Dictionary] = []
var ventanas: Array[Dictionary] = []
var zonas_desbloqueadas := {
	"spawn": true,
	"norte": false,
	"sur": false,
	"este": false,
	"oeste": false
}

var label_prompt: Label = null
var aviso_timer: float = 0.0
var label_ventana: Label = null
var timer_reparacion: float = 0.0


func _ready() -> void:
	add_to_group("mapa_zombies")
	_inicializar_materiales()
	_construir_estructura_completa()
	_iluminar_salas()
	_decorar_salas()
	_crear_estaciones_bo_zombies()
	_crear_hud_interaccion()


func _inicializar_materiales() -> void:
	mat_muro = StandardMaterial3D.new()
	var tex_rock = load("res://assets/textures/stone_dark/Rock030_1K-JPG_Color.jpg")
	var nrm_rock = load("res://assets/textures/stone_dark/Rock030_1K-JPG_NormalGL.jpg")
	if tex_rock:
		mat_muro.albedo_texture = tex_rock
	if nrm_rock:
		mat_muro.normal_enabled = true
		mat_muro.normal_texture = nrm_rock
	mat_muro.albedo_color = Color(0.50, 0.52, 0.57)
	mat_muro.roughness = 0.88
	mat_muro.uv1_triplanar = true
	mat_muro.uv1_scale = Vector3(0.22, 0.22, 0.22)

	mat_muro_oscuro = mat_muro.duplicate() as StandardMaterial3D
	mat_muro_oscuro.albedo_color = Color(0.28, 0.30, 0.35)

	mat_piso_sup = StandardMaterial3D.new()
	var tex_pave = load("res://assets/textures/paving/PavingStones070_1K-JPG_Color.jpg")
	if tex_pave:
		mat_piso_sup.albedo_texture = tex_pave
	mat_piso_sup.albedo_color = Color(0.45, 0.48, 0.54)
	mat_piso_sup.roughness = 0.75
	mat_piso_sup.uv1_triplanar = true
	mat_piso_sup.uv1_scale = Vector3(0.25, 0.25, 0.25)

	mat_techo = StandardMaterial3D.new()
	mat_techo.albedo_color = Color(0.16, 0.17, 0.21)
	mat_techo.roughness = 0.92

	mat_madera = StandardMaterial3D.new()
	mat_madera.albedo_color = Color(0.46, 0.30, 0.16)
	mat_madera.roughness = 0.9

	mat_metal_puerta = StandardMaterial3D.new()
	mat_metal_puerta.albedo_color = Color(0.32, 0.18, 0.14)
	mat_metal_puerta.metallic = 0.7
	mat_metal_puerta.roughness = 0.45

	mat_marco = StandardMaterial3D.new()
	mat_marco.albedo_color = Color(0.20, 0.22, 0.26)
	mat_marco.metallic = 0.5
	mat_marco.roughness = 0.5


func _agregar_bloque(pos: Vector3, tam: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, con_colision: bool = true) -> Node3D:
	if con_colision:
		var sb := StaticBody3D.new()
		sb.position = pos
		sb.rotation_degrees = rot_deg
		var col := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = tam
		col.shape = box_shape
		sb.add_child(col)
		var mi := MeshInstance3D.new()
		var box_mesh := BoxMesh.new()
		box_mesh.size = tam
		box_mesh.material = mat
		mi.mesh = box_mesh
		sb.add_child(mi)
		add_child(sb)
		return sb
	else:
		var mi := MeshInstance3D.new()
		mi.position = pos
		mi.rotation_degrees = rot_deg
		var box_mesh := BoxMesh.new()
		box_mesh.size = tam
		box_mesh.material = mat
		mi.mesh = box_mesh
		add_child(mi)
		return mi


func _agregar_luz(pos: Vector3, color: Color, energia: float = 2.0, rango: float = 15.0) -> void:
	var luz := OmniLight3D.new()
	luz.position = pos
	luz.light_color = color
	luz.light_energy = energia
	luz.omni_range = rango
	add_child(luz)


func _crear_muro_con_puerta(centro: Vector3, largo: float, alto: float, eje_z: bool, ancho_puerta: float = 4.4, alto_puerta: float = 3.8) -> void:
	var brazo: float = (largo - ancho_puerta) * 0.5
	var despl: float = (ancho_puerta + brazo) * 0.5
	var grosor := 0.8
	if not eje_z:
		_agregar_bloque(centro + Vector3(-despl, alto * 0.5, 0), Vector3(brazo, alto, grosor), mat_muro)
		_agregar_bloque(centro + Vector3(despl, alto * 0.5, 0), Vector3(brazo, alto, grosor), mat_muro)
		_agregar_bloque(centro + Vector3(0, alto_puerta + (alto - alto_puerta) * 0.5, 0), Vector3(ancho_puerta, alto - alto_puerta, grosor), mat_muro)
	else:
		_agregar_bloque(centro + Vector3(0, alto * 0.5, -despl), Vector3(grosor, alto, brazo), mat_muro)
		_agregar_bloque(centro + Vector3(0, alto * 0.5, despl), Vector3(grosor, alto, brazo), mat_muro)
		_agregar_bloque(centro + Vector3(0, alto_puerta + (alto - alto_puerta) * 0.5, 0), Vector3(grosor, alto - alto_puerta, ancho_puerta), mat_muro)


func _crear_muro_con_ventana(centro: Vector3, largo: float, alto: float, eje_z: bool, dir_normal_interior: Vector3, zona: String) -> void:
	var ancho_v := 3.2
	var brazo: float = (largo - ancho_v) * 0.5
	var despl: float = (ancho_v + brazo) * 0.5
	var grosor := 0.75
	if not eje_z:
		_agregar_bloque(centro + Vector3(-despl, alto * 0.5, 0), Vector3(brazo, alto, grosor), mat_muro)
		_agregar_bloque(centro + Vector3(despl, alto * 0.5, 0), Vector3(brazo, alto, grosor), mat_muro)
		# Antepecho (abajo de la ventana, 0.95m de alto, con colisión baja) y dintel arriba
		_agregar_bloque(centro + Vector3(0, 0.45, 0), Vector3(ancho_v, 0.9, grosor), mat_muro_oscuro, Vector3.ZERO, false)
		_agregar_bloque(centro + Vector3(0, 4.1, 0), Vector3(ancho_v, alto - 3.2, grosor), mat_muro)
	else:
		_agregar_bloque(centro + Vector3(0, alto * 0.5, -despl), Vector3(grosor, alto, brazo), mat_muro)
		_agregar_bloque(centro + Vector3(0, alto * 0.5, despl), Vector3(grosor, alto, brazo), mat_muro)
		_agregar_bloque(centro + Vector3(0, 0.45, 0), Vector3(grosor, 0.9, ancho_v), mat_muro_oscuro, Vector3.ZERO, false)
		_agregar_bloque(centro + Vector3(0, 4.1, 0), Vector3(grosor, alto - 3.2, ancho_v), mat_muro)

	_registrar_ventana_barricada(centro, eje_z, dir_normal_interior, zona)


func _registrar_ventana_barricada(centro: Vector3, eje_z: bool, normal_int: Vector3, zona: String) -> void:
	var contenedor := Node3D.new()
	contenedor.position = centro
	if eje_z:
		contenedor.rotation_degrees = Vector3(0, 90, 0)
	add_child(contenedor)

	# Marco lateral de la ventana
	var poste_izq := MeshInstance3D.new()
	var bm_poste := BoxMesh.new()
	bm_poste.size = Vector3(0.22, 2.3, 0.85)
	bm_poste.material = mat_marco
	poste_izq.mesh = bm_poste
	poste_izq.position = Vector3(-1.55, 2.05, 0)
	contenedor.add_child(poste_izq)

	var poste_der := poste_izq.duplicate() as MeshInstance3D
	poste_der.position = Vector3(1.55, 2.05, 0)
	contenedor.add_child(poste_der)

	# Barrera invisible solo para el jugador (capa 2) para que no salga por la ventana pero sí pasen balas y zombies sin tablones
	var barrera_jug := StaticBody3D.new()
	barrera_jug.collision_layer = 2
	barrera_jug.collision_mask = 0
	var col_barrera := CollisionShape3D.new()
	var shape_barrera := BoxShape3D.new()
	shape_barrera.size = Vector3(3.2, 3.2, 0.4)
	col_barrera.shape = shape_barrera
	col_barrera.position = Vector3(0, 1.6, 0)
	barrera_jug.add_child(col_barrera)
	contenedor.add_child(barrera_jug)

	# 5 Tablones de madera que los zombies arrancan y el jugador repara con [F]
	var lista_tablones: Array[MeshInstance3D] = []
	var alturas := [1.15, 1.55, 1.95, 2.35, 2.75]
	var inclinaciones := [-4.0, 3.5, -2.5, 5.0, -3.0]
	for i in range(5):
		var tab := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(3.35, 0.24, 0.16)
		bm.material = mat_madera
		tab.mesh = bm
		tab.position = Vector3(0, alturas[i], 0)
		tab.rotation_degrees = Vector3(0, 0, inclinaciones[i])
		contenedor.add_child(tab)
		lista_tablones.append(tab)

	# Luz roja exterior de ventana de zombies
	var luz := OmniLight3D.new()
	luz.position = centro - normal_int * 2.2 + Vector3(0, 2.2, 0)
	luz.light_color = Color(0.95, 0.18, 0.08)
	luz.light_energy = 2.0
	luz.omni_range = 9.0
	add_child(luz)

	# Cuarto oscuro exterior (alcoba de spawn del zombie detrás de la ventana)
	var pos_alcoba := centro - normal_int * 3.0
	_agregar_bloque(pos_alcoba + Vector3(0, 5.0, 0), Vector3(6.0, 0.4, 6.0), mat_techo)
	_agregar_bloque(centro - normal_int * 5.8 + Vector3(0, 2.5, 0), Vector3(6.0, 5.0, 0.6) if not eje_z else Vector3(0.6, 5.0, 6.0), mat_muro_oscuro)

	ventanas.append({
		"pos": centro,
		"zona": zona,
		"tablones": lista_tablones,
		"activos": 5,
		"spawn_pos": centro - normal_int * 3.8 + Vector3(0, 1.2, 0),
		"attack_pos": centro - normal_int * 0.9 + Vector3(0, 1.2, 0),
		"inside_pos": centro + normal_int * 1.6 + Vector3(0, 1.2, 0)
	})


func _registrar_puerta_comprable(pos: Vector3, eje_z: bool, costo: int, zona_destino: String, titulo: String) -> void:
	var tam := Vector3(0.45, 3.8, 4.4) if eje_z else Vector3(4.4, 3.8, 0.45)
	var nodo_puerta := _agregar_bloque(pos + Vector3(0, 1.9, 0), tam, mat_metal_puerta)

	var lbl := Label3D.new()
	lbl.position = Vector3(0, 0.3, 0)
	lbl.text = "%s\n[ E ] ABRIR PUERTA (%d PTS)" % [titulo, costo]
	lbl.font_size = 32
	lbl.modulate = Color(1.0, 0.82, 0.3)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nodo_puerta.add_child(lbl)

	puertas.append({
		"pos": pos + Vector3(0, 1.5, 0),
		"nodo": nodo_puerta,
		"costo": costo,
		"zona": zona_destino,
		"titulo": titulo,
		"abierta": false
	})


func _construir_estructura_completa() -> void:
	var h := 5.0

	# =========================================================
	# 1. SALA DE INICIO (SPAWN ROOM: x [-14..14], z [-14..14])
	# =========================================================
	# Muros Norte y Sur con puertas hacia Pasillo Norte y Pasillo Sur
	_crear_muro_con_puerta(Vector3(0, 0, -14), 28.0, h, false)
	_crear_muro_con_puerta(Vector3(0, 0, 14), 28.0, h, false)
	# Muros Este y Oeste: Puerta central + 2 Ventanas con tablones a los lados
	for lado: float in [-1.0, 1.0]:
		var x_muro: float = lado * 14.0
		var normal_int := Vector3(-lado, 0, 0)
		_crear_muro_con_ventana(Vector3(x_muro, 0, -9.0), 10.0, h, true, normal_int, "spawn")
		_crear_muro_con_puerta(Vector3(x_muro, 0, 0.0), 8.0, h, true)
		_crear_muro_con_ventana(Vector3(x_muro, 0, 9.0), 10.0, h, true, normal_int, "spawn")

	# Techo Sala de Inicio con tragaluz central y luces cálidas de búnker
	_agregar_bloque(Vector3(0, h + 0.25, -9.5), Vector3(28.0, 0.5, 9.0), mat_techo)
	_agregar_bloque(Vector3(0, h + 0.25, 9.5), Vector3(28.0, 0.5, 9.0), mat_techo)
	_agregar_bloque(Vector3(-9.5, h + 0.25, 0), Vector3(9.0, 0.5, 10.0), mat_techo)
	_agregar_bloque(Vector3(9.5, h + 0.25, 0), Vector3(9.0, 0.5, 10.0), mat_techo)
	_agregar_luz(Vector3(-7, 4.2, -7), Color(1.0, 0.78, 0.45), 1.8, 14.0)
	_agregar_luz(Vector3(7, 4.2, 7), Color(1.0, 0.78, 0.45), 1.8, 14.0)

	# Columnas y barricadas bajas interiores en Sala de Inicio
	for px: float in [-6.5, 6.5]:
		for pz: float in [-6.5, 6.5]:
			_agregar_bloque(Vector3(px, h * 0.5, pz), Vector3(1.1, h, 1.1), mat_muro_oscuro)

	# 4 Puertas comprables que conectan la Sala de Inicio con los 4 Pasillos
	_registrar_puerta_comprable(Vector3(0, 0, -14), false, 750, "norte", "SECTOR NORTE: SALA DEL REACTOR")
	_registrar_puerta_comprable(Vector3(0, 0, 14), false, 750, "sur", "SECTOR SUR: PATIO DE TRINCHERAS")
	_registrar_puerta_comprable(Vector3(14, 0, 0), true, 1000, "este", "PASILLO ESTE: ARMERÍA")
	_registrar_puerta_comprable(Vector3(-14, 0, 0), true, 1000, "oeste", "PASILLO OESTE: LABORATORIO")

	# =========================================================
	# 2. PASILLO NORTE (z [-14..-26]) Y SALA DEL REACTOR (z [-26..-50])
	# =========================================================
	# Pasillo Norte (ancho 8m: x = -4..4, con 2 ventanas en las paredes del pasillo)
	_crear_muro_con_ventana(Vector3(-4.2, 0, -20), 12.0, h, true, Vector3(1, 0, 0), "norte")
	_crear_muro_con_ventana(Vector3(4.2, 0, -20), 12.0, h, true, Vector3(-1, 0, 0), "norte")
	_agregar_bloque(Vector3(0, h + 0.25, -20), Vector3(9.2, 0.5, 12.0), mat_techo)
	_agregar_luz(Vector3(0, 4.2, -20), Color(0.95, 0.35, 0.2), 1.6, 12.0)

	# Sala del Reactor (x [-20..20], z [-26..-50])
	_agregar_bloque(Vector3(-12.2, h * 0.5, -26), Vector3(16.0, h, 0.8), mat_muro)
	_agregar_bloque(Vector3(12.2, h * 0.5, -26), Vector3(16.0, h, 0.8), mat_muro)
	_crear_muro_con_ventana(Vector3(-10, 0, -50), 20.0, h, false, Vector3(0, 0, 1), "norte")
	_crear_muro_con_ventana(Vector3(10, 0, -50), 20.0, h, false, Vector3(0, 0, 1), "norte")
	_crear_muro_con_ventana(Vector3(-20, 0, -38), 24.0, h, true, Vector3(1, 0, 0), "norte")
	_crear_muro_con_ventana(Vector3(20, 0, -38), 24.0, h, true, Vector3(-1, 0, 0), "norte")
	_agregar_bloque(Vector3(0, h + 0.25, -38), Vector3(40.8, 0.5, 24.8), mat_techo)
	_agregar_luz(Vector3(0, 4.3, -36), Color(0.2, 0.95, 0.65), 2.5, 22.0)

	# =========================================================
	# 3. PASILLOS ESTE Y OESTE (x [±14..±28]) + ALAS DE 2 PISOS (x [±28..±58])
	# =========================================================
	for lado: float in [-1.0, 1.0]:
		var nombre_zona := "este" if lado > 0.0 else "oeste"
		var x_pasillo: float = lado * 21.0
		# Paredes Norte y Sur del pasillo con ventanas de zombies
		_crear_muro_con_ventana(Vector3(x_pasillo, 0, -4.2), 14.0, h, false, Vector3(0, 0, 1), nombre_zona)
		_crear_muro_con_ventana(Vector3(x_pasillo, 0, 4.2), 14.0, h, false, Vector3(0, 0, -1), nombre_zona)
		_agregar_bloque(Vector3(x_pasillo, h + 0.25, 0), Vector3(14.0, 0.5, 9.2), mat_techo)
		_agregar_luz(Vector3(x_pasillo, 4.2, 0), Color(1.0, 0.55, 0.2), 1.7, 13.0)

		# Sala Principal del Ala (x: ±28..±58, z: -26..26, 2 pisos de altura = 9m)
		var h_ala := 9.0
		var x_ext: float = lado * 58.0
		var x_int: float = lado * 28.0
		var x_centro_ala: float = lado * 43.0

		# Muros interiores que conectan con el pasillo
		_agregar_bloque(Vector3(x_int, h_ala * 0.5, -15.0), Vector3(0.8, h_ala, 22.0), mat_muro)
		_agregar_bloque(Vector3(x_int, h_ala * 0.5, 15.0), Vector3(0.8, h_ala, 22.0), mat_muro)
		# Muro exterior con 2 ventanas en planta baja
		_crear_muro_con_ventana(Vector3(x_ext, 0, -13.0), 26.0, h_ala, true, Vector3(-lado, 0, 0), nombre_zona)
		_crear_muro_con_ventana(Vector3(x_ext, 0, 13.0), 26.0, h_ala, true, Vector3(-lado, 0, 0), nombre_zona)
		# Muro Norte cerrado con ventana y Muro Sur con paso al Patio Sur
		_crear_muro_con_ventana(Vector3(x_centro_ala, 0, -26.0), 30.0, h_ala, false, Vector3(0, 0, 1), nombre_zona)
		_crear_muro_con_puerta(Vector3(x_centro_ala, 0, 26.0), 30.0, h_ala, false, 6.0, 4.2)

		# Techo alto del Ala
		_agregar_bloque(Vector3(x_centro_ala, h_ala + 0.25, 0), Vector3(30.8, 0.5, 52.8), mat_techo)
		_agregar_luz(Vector3(x_centro_ala, 7.8, -10), Color(0.75, 0.85, 1.0), 2.2, 24.0)
		_agregar_luz(Vector3(x_centro_ala, 7.8, 10), Color(0.75, 0.85, 1.0), 2.2, 24.0)

		# 2do Piso interno (Mezzanine a y = 4.2m) + Rampa interna para subir
		_agregar_bloque(Vector3(lado * 48.0, 4.2, 0), Vector3(18.0, 0.6, 36.0), mat_piso_sup)
		_agregar_bloque(Vector3(lado * 39.2, 5.0, -9.0), Vector3(0.4, 1.1, 14.0), mat_marco)
		_agregar_bloque(Vector3(lado * 39.2, 5.0, 9.0), Vector3(0.4, 1.1, 14.0), mat_marco)
		# Rampa que sube desde z = -23 hasta z = -14 en x = ±34
		_agregar_bloque(Vector3(lado * 34.5, 2.1, -18.5), Vector3(5.5, 0.5, 13.0), mat_piso_sup, Vector3(-19.5, 0, 0))

	# =========================================================
	# 4. PASILLO SUR (z [14..26]) + GRAN PATIO SUR Y PUENTE 2DO PISO (z [26..58])
	# =========================================================
	_crear_muro_con_ventana(Vector3(-4.2, 0, 20), 12.0, h, true, Vector3(1, 0, 0), "sur")
	_crear_muro_con_ventana(Vector3(4.2, 0, 20), 12.0, h, true, Vector3(-1, 0, 0), "sur")
	_agregar_bloque(Vector3(0, h + 0.25, 20), Vector3(9.2, 0.5, 12.0), mat_techo)
	_agregar_luz(Vector3(0, 4.2, 20), Color(1.0, 0.4, 0.2), 1.6, 12.0)

	# Patio de Trincheras Sur (x [-58..58], z [26..58], rodeado de muros altos y 4 ventanas)
	var h_sur := 8.5
	_agregar_bloque(Vector3(-16.0, h_sur * 0.5, 26), Vector3(24.0, h_sur, 0.8), mat_muro)
	_agregar_bloque(Vector3(16.0, h_sur * 0.5, 26), Vector3(24.0, h_sur, 0.8), mat_muro)
	_crear_muro_con_ventana(Vector3(-35.0, 0, 58), 46.0, h_sur, false, Vector3(0, 0, -1), "sur")
	_crear_muro_con_ventana(Vector3(0.0, 0, 58), 24.0, h_sur, false, Vector3(0, 0, -1), "sur")
	_crear_muro_con_ventana(Vector3(35.0, 0, 58), 46.0, h_sur, false, Vector3(0, 0, -1), "sur")
	_crear_muro_con_ventana(Vector3(-58.0, 0, 42), 32.0, h_sur, true, Vector3(1, 0, 0), "sur")
	_crear_muro_con_ventana(Vector3(58.0, 0, 42), 32.0, h_sur, true, Vector3(-1, 0, 0), "sur")

	# Pasarela elevada (Puente de 2do piso a y = 4.2m en z = 34 que une Ala Oeste y Ala Este)
	_agregar_bloque(Vector3(0, 4.2, 34), Vector3(82.0, 0.6, 7.5), mat_piso_sup)
	_agregar_bloque(Vector3(-22, 5.0, 30.4), Vector3(30.0, 1.1, 0.4), mat_marco)
	_agregar_bloque(Vector3(22, 5.0, 30.4), Vector3(30.0, 1.1, 0.4), mat_marco)
	_agregar_bloque(Vector3(0, 5.0, 37.6), Vector3(82.0, 1.1, 0.4), mat_marco)
	# 2 Rampas en el Patio Sur para subir al Puente del Pack-a-Punch
	_agregar_bloque(Vector3(-18.0, 2.1, 44.0), Vector3(5.5, 0.5, 13.0), mat_piso_sup, Vector3(19.5, 0, 0))
	_agregar_bloque(Vector3(18.0, 2.1, 44.0), Vector3(5.5, 0.5, 13.0), mat_piso_sup, Vector3(19.5, 0, 0))

	# Coberturas y trincheras en el Patio Sur
	_agregar_bloque(Vector3(-10, 1.0, 42), Vector3(7.0, 2.0, 1.2), mat_muro_oscuro)
	_agregar_bloque(Vector3(10, 1.0, 42), Vector3(7.0, 2.0, 1.2), mat_muro_oscuro)
	_agregar_luz(Vector3(0, 7.2, 34), Color(0.75, 0.35, 1.0), 2.8, 26.0)


# =========================================================
# ILUMINACIÓN EXTRA: lámparas de techo visibles en las salas grandes
# =========================================================
func _lampara(pos: Vector3, color: Color, energia: float, rango: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.0
	_agregar_bloque(pos + Vector3(0, 0.08, 0), Vector3(1.6, 0.12, 0.45), mat, Vector3.ZERO, false)
	_agregar_bloque(pos + Vector3(0, 0.2, 0), Vector3(1.8, 0.1, 0.6), mat_marco, Vector3.ZERO, false)
	_agregar_luz(pos - Vector3(0, 0.3, 0), color, energia, rango)


func _poste_reflector(pos: Vector3, color: Color) -> void:
	_agregar_bloque(pos + Vector3(0, 3.5, 0), Vector3(0.35, 7.0, 0.35), mat_marco)
	_lampara(pos + Vector3(0, 7.1, 0), color, 4.0, 28.0)


func _iluminar_salas() -> void:
	var calida := Color(1.0, 0.82, 0.6)
	var fria := Color(0.75, 0.85, 1.0)
	# Sala de Inicio
	for x: float in [-9.0, 9.0]:
		for z: float in [-9.0, 9.0]:
			_lampara(Vector3(x, 4.85, z), calida, 2.0, 13.0)
	for lado: float in [-1.0, 1.0]:
		# Franja de doble altura de cada ala (x 28..39)
		for z: float in [-14.0, 0.0, 14.0]:
			_lampara(Vector3(lado * 33.5, 8.6, z), fria, 2.4, 16.0)
		# Bajo el entrepiso (techo a 3.9 m)
		for x: float in [44.0, 53.0]:
			for z: float in [-10.0, 10.0]:
				_lampara(Vector3(lado * x, 3.65, z), calida, 1.6, 11.0)
		# Sobre el entrepiso
		for z: float in [-12.0, 12.0]:
			_lampara(Vector3(lado * 48.0, 8.6, z), fria, 2.8, 15.0)
	# Sala del Reactor
	for x: float in [-12.0, 12.0]:
		for z: float in [-31.0, -45.0]:
			_lampara(Vector3(x, 4.85, z), Color(0.7, 1.0, 0.85), 1.8, 13.0)
	# Patio Sur: reflectores y luces bajo el puente
	for x: float in [-40.0, 40.0]:
		_poste_reflector(Vector3(x, 0, 52.0), calida)
	for x: float in [-14.0, 14.0]:
		_poste_reflector(Vector3(x, 0, 55.0), calida)
	for x: float in [-28.0, 28.0]:
		_poste_reflector(Vector3(x, 0, 40.0), calida)
	for x: float in [-30.0, -10.0, 10.0, 30.0]:
		_lampara(Vector3(x, 3.6, 34.0), calida, 1.5, 10.0)


# =========================================================
# DECORACIÓN: cajas, barriles, consolas y tuberías
# =========================================================
func _caja(pos: Vector3, lado_caja: float = 1.2, rot: float = 0.0) -> void:
	_agregar_bloque(pos + Vector3(0, lado_caja * 0.5, 0), Vector3(lado_caja, lado_caja, lado_caja), mat_madera, Vector3(0, rot, 0))
	# Franja metálica alrededor de la caja
	_agregar_bloque(pos + Vector3(0, lado_caja * 0.5, 0), Vector3(lado_caja + 0.04, 0.1, lado_caja + 0.04), mat_marco, Vector3(0, rot, 0), false)


func _pila_cajas(pos: Vector3) -> void:
	_caja(pos, 1.3, 8.0)
	_caja(pos + Vector3(1.4, 0, 0.2), 1.3, -6.0)
	_caja(pos + Vector3(0.6, 1.3, 0.1), 1.2, 20.0)


func _barril(pos: Vector3, color: Color) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos + Vector3(0, 0.6, 0)
	var col := CollisionShape3D.new()
	var forma := CylinderShape3D.new()
	forma.radius = 0.45
	forma.height = 1.2
	col.shape = forma
	sb.add_child(col)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.45
	cm.bottom_radius = 0.45
	cm.height = 1.2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = 0.6
	mat.roughness = 0.45
	cm.material = mat
	mi.mesh = cm
	sb.add_child(mi)
	add_child(sb)


func _grupo_barriles(pos: Vector3, color: Color) -> void:
	_barril(pos, color)
	_barril(pos + Vector3(1.0, 0, 0.3), color.darkened(0.2))
	_barril(pos + Vector3(0.4, 0, 1.0), color)


func _consola(pos: Vector3, rot: float, color: Color) -> void:
	var raiz := StaticBody3D.new()
	raiz.position = pos
	raiz.rotation_degrees = Vector3(0, rot, 0)
	add_child(raiz)
	var col := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(2.2, 1.1, 0.9)
	col.shape = forma
	col.position = Vector3(0, 0.55, 0)
	raiz.add_child(col)
	_malla_en(raiz, Vector3(0, 0.5, 0), Vector3(2.2, 1.0, 0.9), mat_marco)
	var pantalla := StandardMaterial3D.new()
	pantalla.albedo_color = color
	pantalla.emission_enabled = true
	pantalla.emission = color
	pantalla.emission_energy_multiplier = 1.6
	var p := _malla_en(raiz, Vector3(0, 1.35, -0.2), Vector3(1.6, 0.7, 0.06), pantalla)
	p.rotation_degrees = Vector3(-15, 0, 0)
	_malla_en(raiz, Vector3(0, 1.02, 0.1), Vector3(1.8, 0.05, 0.5), pantalla)


func _tuberia(desde: Vector3, hasta: Vector3, radio: float = 0.18) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radio
	cm.bottom_radius = radio
	cm.height = desde.distance_to(hasta)
	cm.material = mat_marco
	mi.mesh = cm
	add_child(mi)
	mi.position = (desde + hasta) * 0.5
	var dir := (hasta - desde).normalized()
	mi.basis = Basis(Quaternion(Vector3.UP, dir))


func _decorar_salas() -> void:
	var rojo := Color(0.55, 0.14, 0.1)
	var azul := Color(0.15, 0.25, 0.45)
	for lado: float in [-1.0, 1.0]:
		var pantalla := Color(1.0, 0.6, 0.2) if lado > 0.0 else Color(0.3, 0.9, 0.6)
		# Planta baja del ala
		_pila_cajas(Vector3(lado * 31.0 - 0.7, 0, 12.0))
		_grupo_barriles(Vector3(lado * 55.0, 0, -5.0), rojo)
		_grupo_barriles(Vector3(lado * 55.0, 0, 4.0), azul)
		_consola(Vector3(lado * 46.0, 0, -7.0), 0.0, pantalla)
		_consola(Vector3(lado * 46.0, 0, 7.0), 180.0, pantalla)
		# Columnas que sostienen el entrepiso
		for z: float in [-16.0, -2.0, 2.0, 16.0]:
			_agregar_bloque(Vector3(lado * 39.5, 2.0, z), Vector3(0.5, 4.0, 0.5), mat_marco)
		# Entrepiso
		_pila_cajas(Vector3(lado * 55.0 - 0.7, 4.5, -15.0))
		_pila_cajas(Vector3(lado * 55.0 - 0.7, 4.5, 14.0))
		# Tuberías a lo largo del muro exterior
		_tuberia(Vector3(lado * 57.3, 8.0, -25.0), Vector3(lado * 57.3, 8.0, 25.0))
		_tuberia(Vector3(lado * 57.3, 7.5, -25.0), Vector3(lado * 57.3, 7.5, 25.0), 0.12)

	# Sala del Reactor
	_consola(Vector3(-8.0, 0, -44.0), 35.0, Color(0.3, 1.0, 0.7))
	_consola(Vector3(8.0, 0, -44.0), -35.0, Color(0.3, 1.0, 0.7))
	_grupo_barriles(Vector3(16.5, 0, -47.5), azul)
	_grupo_barriles(Vector3(-17.5, 0, -47.5), azul)
	_tuberia(Vector3(-19.5, 4.3, -49.3), Vector3(19.5, 4.3, -49.3))
	_tuberia(Vector3(-19.5, 3.9, -49.3), Vector3(19.5, 3.9, -49.3), 0.12)

	# Patio Sur
	for lado: float in [-1.0, 1.0]:
		_pila_cajas(Vector3(lado * 50.0 - 0.7, 0, 30.0))
		_grupo_barriles(Vector3(lado * 24.0, 0, 55.0), rojo)
		_agregar_bloque(Vector3(lado * 33.0, 0.55, 44.0), Vector3(5.0, 1.1, 1.0), mat_muro_oscuro)  # sacos / cobertura
		_caja(Vector3(lado * 7.0, 0, 29.5), 1.3, 12.0)


func _crear_estaciones_bo_zombies() -> void:
	# Estaciones de compra: cada una se compra una sola vez.
	# 1. Armería Sala de Inicio: Fusil (500 PTS)
	_registrar_estacion(Vector3(6.5, 1.5, -13.2), Color(0.3, 0.8, 1.0), "ARMERÍA: FUSIL TÁCTICO", "Arma automática de alta cadencia", 500, "wall_rifle")
	# 2. Cápsula de Clonación en Sala de Inicio (500 PTS -> +1 Vida Extra)
	_registrar_estacion(Vector3(-6.5, 1.4, -13.2), Color(0.2, 0.9, 0.95), "CÁPSULA DE CLONACIÓN", "+1 vida extra", 500, "perk_revive")
	# 3. Armería Escopeta en Ala Este (1000 PTS)
	_registrar_estacion(Vector3(29.0, 1.5, -6.0), Color(1.0, 0.65, 0.2), "ARMERÍA: ESCOPETA DE TRINCHERA", "7 perdigones por disparo", 1000, "wall_shotgun", 90.0)
	# 4. Sobrecarga Arcana en Sala del Reactor Norte (1250 PTS)
	_registrar_estacion(Vector3(-14.0, 1.5, -38.0), Color(0.25, 0.95, 0.4), "SOBRECARGA ARCANA", "Onda de choque [Q] y -25% recarga del Rocket Jump", 1250, "perk_speedcola", 90.0)
	# 5. Núcleo Blindado en Patio Sur (1500 PTS)
	_registrar_estacion(Vector3(0.0, 1.5, 52.0), Color(0.95, 0.2, 0.25), "NÚCLEO BLINDADO", "+60 HP máximos y curación total", 1500, "perk_juggernog")
	# 6. Servos Cinéticos en Ala Este 2do Piso (1250 PTS)
	_registrar_estacion(Vector3(52.0, 5.7, 0.0), Color(0.95, 0.85, 0.2), "SERVOS CINÉTICOS", "+25% velocidad de movimiento", 1250, "perk_staminup", 90.0)
	# 7. Canalizador Gemelo en Ala Oeste 2do Piso (1500 PTS)
	_registrar_estacion(Vector3(-52.0, 5.7, 0.0), Color(1.0, 0.5, 0.15), "CANALIZADOR GEMELO", "+1 proyectil por disparo y +25% daño", 1500, "perk_doubletap", 90.0)
	# 8. Forja del Vacío en el Puente Superior Sur (2500 PTS)
	_registrar_estacion(Vector3(0.0, 5.7, 34.0), Color(0.7, 0.25, 1.0), "FORJA DEL VACÍO", "+45% daño y +1 proyectil", 2500, "pack_a_punch")


func _registrar_estacion(pos: Vector3, color: Color, nombre: String, desc: String, costo: int, tipo: String, rot_y: float = 0.0) -> void:
	# Máquina expendedora: gabinete oscuro, panel luminoso al frente y atrás, letrero arriba.
	var base_y := 0.0 if pos.y < 3.0 else 4.5
	var raiz := StaticBody3D.new()
	raiz.position = Vector3(pos.x, base_y, pos.z)
	raiz.rotation_degrees = Vector3(0, rot_y, 0)
	add_child(raiz)

	var col := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(1.5, 2.8, 1.0)
	col.shape = forma
	col.position = Vector3(0, 1.4, 0)
	raiz.add_child(col)

	var mat_panel := StandardMaterial3D.new()
	mat_panel.albedo_color = color
	mat_panel.emission_enabled = true
	mat_panel.emission = color
	mat_panel.emission_energy_multiplier = 2.2
	var mat_oscuro := StandardMaterial3D.new()
	mat_oscuro.albedo_color = Color(0.03, 0.03, 0.04)

	_malla_en(raiz, Vector3(0, 0.08, 0), Vector3(1.7, 0.16, 1.15), mat_marco)          # zócalo
	_malla_en(raiz, Vector3(0, 1.35, 0), Vector3(1.4, 2.4, 0.9), mat_marco)            # gabinete
	_malla_en(raiz, Vector3(0, 1.65, 0), Vector3(1.0, 1.2, 0.94), mat_panel)           # panel luminoso
	_malla_en(raiz, Vector3(0, 0.6, 0), Vector3(0.8, 0.32, 0.96), mat_oscuro)          # dispensador
	_malla_en(raiz, Vector3(0, 2.72, 0), Vector3(1.55, 0.34, 1.05), mat_panel)         # letrero superior
	for lado_x: float in [-0.66, 0.66]:
		_malla_en(raiz, Vector3(lado_x, 1.35, 0), Vector3(0.08, 2.4, 0.96), mat_oscuro)  # molduras

	var luz := OmniLight3D.new()
	luz.position = Vector3(0, 1.8, 0)
	luz.light_color = color
	luz.light_energy = 1.3
	luz.omni_range = 6.5
	raiz.add_child(luz)

	var lbl3d := Label3D.new()
	lbl3d.position = Vector3(0, 3.35, 0)
	lbl3d.text = "%s\n%d PTS" % [nombre, costo]
	lbl3d.font_size = 44
	lbl3d.pixel_size = 0.0045
	lbl3d.outline_size = 12
	lbl3d.outline_modulate = Color(0, 0, 0, 0.85)
	lbl3d.modulate = color.lightened(0.25)
	lbl3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl3d.visibility_range_end = 22.0
	var fuente = load("res://assets/fonts/Primary.ttf")
	if fuente:
		lbl3d.font = fuente
	raiz.add_child(lbl3d)

	estaciones_compra.append({
		"pos": pos,
		"nombre": nombre,
		"desc": desc,
		"costo": costo,
		"tipo": tipo,
		"comprado": false,
		"etiqueta": lbl3d,
		"material": mat_panel,
		"luz": luz
	})


func _malla_en(padre: Node3D, pos: Vector3, tam: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	padre.add_child(mi)
	return mi


# Devuelve true si la estación ya no se puede comprar (comprada, o el arma ya se tiene).
func _estacion_agotada(est: Dictionary, player: Node) -> bool:
	if est["comprado"]:
		return true
	match est["tipo"]:
		"wall_rifle": return player.unlocked_weapons[1]
		"wall_shotgun": return player.unlocked_weapons[2]
	return false


func _marcar_comprada(est: Dictionary) -> void:
	est["comprado"] = true
	var mat: StandardMaterial3D = est["material"]
	mat.emission_energy_multiplier = 0.35
	mat.albedo_color = mat.albedo_color.darkened(0.6)
	var luz: OmniLight3D = est["luz"]
	luz.light_energy = 0.4
	var lbl: Label3D = est["etiqueta"]
	lbl.text = "%s\nADQUIRIDO" % est["nombre"]
	lbl.modulate = Color(0.6, 0.65, 0.7)


func _crear_hud_interaccion() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)

	label_prompt = Label.new()
	label_prompt.anchors_preset = Control.PRESET_CENTER_BOTTOM
	label_prompt.anchor_left = 0.5
	label_prompt.anchor_top = 1.0
	label_prompt.anchor_right = 0.5
	label_prompt.anchor_bottom = 1.0
	label_prompt.offset_left = -320.0
	label_prompt.offset_top = -145.0
	label_prompt.offset_right = 320.0
	label_prompt.offset_bottom = -105.0
	label_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_prompt.add_theme_font_size_override("font_size", 20)
	var fuente_hud = load("res://assets/fonts/Primary.ttf")
	if fuente_hud:
		label_prompt.add_theme_font_override("font", fuente_hud)
	label_prompt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label_prompt.add_theme_constant_override("outline_size", 8)
	label_prompt.offset_top = -170.0
	label_prompt.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4))
	label_prompt.visible = false
	cl.add_child(label_prompt)

	label_ventana = Label.new()
	label_ventana.anchors_preset = Control.PRESET_CENTER_BOTTOM
	label_ventana.anchor_left = 0.5
	label_ventana.anchor_top = 1.0
	label_ventana.anchor_right = 0.5
	label_ventana.anchor_bottom = 1.0
	label_ventana.offset_left = -320.0
	label_ventana.offset_top = -180.0
	label_ventana.offset_right = 320.0
	label_ventana.offset_bottom = -145.0
	label_ventana.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_ventana.add_theme_font_size_override("font_size", 19)
	label_ventana.add_theme_color_override("font_color", Color(0.5, 0.95, 0.55))
	label_ventana.visible = false
	cl.add_child(label_ventana)


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if not player:
		return

	var pos_p := player.global_position

	# 1. Revisar Puertas o Estaciones con [E]
	var puerta_cercana := _obtener_puerta_cercana(pos_p)
	var est_cercana := _obtener_estacion_cercana(pos_p)
	if aviso_timer > 0.0:
		# Se está mostrando un aviso (compra o puntos insuficientes)
		aviso_timer -= delta
		if aviso_timer <= 0.0:
			label_prompt.visible = false
	elif not puerta_cercana.is_empty():
		label_prompt.visible = true
		var falta_p: int = int(puerta_cercana["costo"]) - int(player.score)
		label_prompt.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4) if falta_p <= 0 else Color(1.0, 0.5, 0.4))
		label_prompt.text = "[ E ] ABRIR %s  ·  %d PTS" % [puerta_cercana["titulo"], puerta_cercana["costo"]]
	elif not est_cercana.is_empty():
		label_prompt.visible = true
		if _estacion_agotada(est_cercana, player):
			label_prompt.add_theme_color_override("font_color", Color(0.6, 0.65, 0.7))
			label_prompt.text = "%s  ·  YA LO TIENES" % est_cercana["nombre"]
		else:
			var falta: int = int(est_cercana["costo"]) - int(player.score)
			label_prompt.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4) if falta <= 0 else Color(1.0, 0.5, 0.4))
			label_prompt.text = "[ E ] COMPRAR %s  ·  %d PTS\n%s" % [est_cercana["nombre"], est_cercana["costo"], est_cercana["desc"]]
	else:
		label_prompt.visible = false

	# 2. Revisar Ventana con tablones para reparar manteniendo [F]
	var vent := _obtener_ventana_cercana(pos_p)
	if not vent.is_empty() and int(vent["activos"]) < 5:
		label_ventana.visible = true
		label_ventana.text = "[ MANTÉN F ] REPARAR BARRICADA (%d/5 TABLONES) [+10 PTS]" % int(vent["activos"])
		if Input.is_key_pressed(KEY_F):
			timer_reparacion += delta
			if timer_reparacion >= 0.45:
				timer_reparacion = 0.0
				_reparar_tablon(vent, player)
		else:
			timer_reparacion = 0.0
	else:
		label_ventana.visible = false
		timer_reparacion = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		var player := get_tree().get_first_node_in_group("player")
		if not player:
			return
		var puerta := _obtener_puerta_cercana(player.global_position)
		if not puerta.is_empty():
			_intentar_abrir_puerta(player, puerta)
			return
		var est := _obtener_estacion_cercana(player.global_position)
		if not est.is_empty():
			_intentar_compra(player, est)


func _avisar(texto: String, color: Color, exito: bool) -> void:
	label_prompt.visible = true
	label_prompt.text = texto
	label_prompt.add_theme_color_override("font_color", color)
	aviso_timer = 1.6
	SoundFX.play_oneshot(self, "wave" if exito else "ui", -5.0 if exito else -4.0, 1.5 if exito else 0.45)


func _obtener_puerta_cercana(pos_jugador: Vector3) -> Dictionary:
	for p in puertas:
		if not p["abierta"] and pos_jugador.distance_to(p["pos"]) <= 3.8:
			return p
	return {}


func _obtener_estacion_cercana(pos_jugador: Vector3) -> Dictionary:
	for est in estaciones_compra:
		if pos_jugador.distance_to(est["pos"]) <= 3.5:
			return est
	return {}


func _obtener_ventana_cercana(pos_jugador: Vector3) -> Dictionary:
	for v in ventanas:
		if pos_jugador.distance_to(v["pos"] + Vector3(0, 1.2, 0)) <= 3.4:
			return v
	return {}


func abrir_todas_las_puertas() -> void:
	for k in zonas_desbloqueadas.keys():
		zonas_desbloqueadas[k] = true
	for p in puertas:
		p["abierta"] = true
		var nodo: Node3D = p["nodo"]
		if is_instance_valid(nodo):
			nodo.queue_free()


func _intentar_abrir_puerta(player: Node, puerta: Dictionary) -> void:
	var costo: int = puerta["costo"]
	if not ("score" in player) or player.score < costo:
		_avisar("PUNTOS INSUFICIENTES · TE FALTAN %d" % (costo - int(player.score)), Color(1.0, 0.4, 0.35), false)
		return
	_avisar("PUERTA ABIERTA: %s" % puerta["titulo"], Color(0.5, 1.0, 0.6), true)
	player.score -= costo
	player.emit_signal("score_changed", player.score)
	puerta["abierta"] = true
	var zona: String = puerta["zona"]
	zonas_desbloqueadas[zona] = true
	var nodo: Node3D = puerta["nodo"]
	if is_instance_valid(nodo):
		nodo.queue_free()


func _reparar_tablon(ventana: Dictionary, player: Node) -> void:
	var act: int = ventana["activos"]
	if act >= 5:
		return
	var tablones: Array = ventana["tablones"]
	if act < tablones.size() and is_instance_valid(tablones[act]):
		tablones[act].visible = true
	ventana["activos"] = act + 1
	if player.has_method("add_score"):
		player.add_score(10)


func dañar_tablon_ventana(ventana: Dictionary) -> bool:
	var act: int = ventana["activos"]
	if act <= 0:
		return false
	act -= 1
	ventana["activos"] = act
	var tablones: Array = ventana["tablones"]
	if act < tablones.size() and is_instance_valid(tablones[act]):
		tablones[act].visible = false
	return true


func obtener_ventana_spawn_activa() -> Dictionary:
	var activas: Array[Dictionary] = []
	for v in ventanas:
		if zonas_desbloqueadas.get(v["zona"], false):
			activas.append(v)
	if activas.is_empty():
		return ventanas[0] if not ventanas.is_empty() else {}
	return activas[randi() % activas.size()]


func _intentar_compra(player: Node, est: Dictionary) -> void:
	var costo: int = est["costo"]
	if _estacion_agotada(est, player):
		_avisar("YA TIENES %s" % est["nombre"], Color(0.7, 0.75, 0.8), false)
		return
	if not ("score" in player) or player.score < costo:
		_avisar("PUNTOS INSUFICIENTES · TE FALTAN %d" % (costo - int(player.score)), Color(1.0, 0.4, 0.35), false)
		return

	player.score -= costo
	player.emit_signal("score_changed", player.score)
	_marcar_comprada(est)
	_avisar("ADQUIRIDO: %s" % est["nombre"], Color(0.5, 1.0, 0.6), true)

	match est["tipo"]:
		"wall_rifle":
			player.aplicar_mejora("unlock_rifle")
			if player.has_method("seleccionar_arma"):
				player.seleccionar_arma(1)
			player.damage_multiplier += 0.15
		"wall_shotgun":
			player.aplicar_mejora("unlock_shotgun")
			if player.has_method("seleccionar_arma"):
				player.seleccionar_arma(2)
			player.damage_multiplier += 0.15
		"perk_revive":
			player.aplicar_mejora("extra_life")
		"perk_speedcola":
			player.aplicar_mejora("unlock_shockwave")
			player.aplicar_mejora("rocket_cool")
		"perk_juggernog":
			player.max_hp += 60.0
			player.hp = player.max_hp
			player.emit_signal("health_changed", player.hp, player.max_hp)
		"perk_staminup":
			player.speed_multiplier += 0.25
		"perk_doubletap":
			player.extra_projectiles += 1
			player.damage_multiplier += 0.25
		"pack_a_punch":
			player.damage_multiplier += 0.45
			player.extra_projectiles += 1
