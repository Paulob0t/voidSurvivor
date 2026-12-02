class_name IconoMejora
extends Control

# Ícono vectorial de una mejora, dibujado por código (sin imágenes).
# Se dibuja centrado en un lienzo de 100 x 100 y se escala al tamaño del control.

var id_mejora := ""
var color := Color.WHITE
var brillo := 1.0


func configurar(id: String, c: Color) -> void:
	id_mejora = id
	color = c
	queue_redraw()


func _draw() -> void:
	var lado: float = min(size.x, size.y)
	var k := lado / 100.0
	var origen := (size - Vector2(lado, lado)) / 2.0
	draw_set_transform(origen, 0.0, Vector2(k, k))

	# Halo circular detrás del ícono
	for i in range(6):
		var r := 48.0 - i * 5.0
		draw_circle(Vector2(50, 50), r, Color(color.r, color.g, color.b, 0.035 * brillo * (i + 1)))
	draw_arc(Vector2(50, 50), 46.0, 0.0, TAU, 64, Color(color.r, color.g, color.b, 0.55), 2.0, true)

	var c := color.lightened(0.15)
	match id_mejora:
		"dmg_up": _bala(Vector2(50, 50), 1.0, c)
		"multishot":
			_bala(Vector2(38, 52), 0.85, c)
			_bala(Vector2(62, 48), 0.85, c)
		"speed_up":
			for i in range(3):
				var y := 34.0 + i * 14.0
				draw_polyline(PackedVector2Array([Vector2(32, y + 12), Vector2(50, y), Vector2(68, y + 12)]), c, 6.0, true)
		"heal_max":
			draw_rect(Rect2(43, 26, 14, 48), c)
			draw_rect(Rect2(26, 43, 48, 14), c)
		"extra_life": _corazon(c)
		"rocket_cool":
			draw_arc(Vector2(50, 50), 30.0, -PI * 0.5, PI * 1.1, 40, c, 5.0, true)
			draw_colored_polygon(PackedVector2Array([Vector2(50, 26), Vector2(60, 46), Vector2(55, 46), Vector2(55, 62), Vector2(45, 62), Vector2(45, 46), Vector2(40, 46)]), c)
			draw_colored_polygon(PackedVector2Array([Vector2(45, 64), Vector2(55, 64), Vector2(50, 76)]), Color(1.0, 0.75, 0.3))
		"unlock_shockwave":
			draw_circle(Vector2(50, 50), 7.0, c)
			for r in [16.0, 25.0, 34.0]:
				draw_arc(Vector2(50, 50), r, 0.0, TAU, 48, Color(c.r, c.g, c.b, 1.2 - r / 40.0), 4.0, true)
		"unlock_rifle": _rifle(c)
		"unlock_shotgun": _escopeta(c)
		_:
			draw_circle(Vector2(50, 50), 14.0, c)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _bala(centro: Vector2, s: float, c: Color) -> void:
	var w := 14.0 * s
	var h := 40.0 * s
	var x0 := centro.x - w / 2.0
	var y0 := centro.y - h / 2.0 + 8.0 * s
	draw_rect(Rect2(x0, y0, w, h), c)
	draw_colored_polygon(PackedVector2Array([Vector2(x0, y0), Vector2(x0 + w, y0), Vector2(centro.x, y0 - 16.0 * s)]), c)
	draw_rect(Rect2(x0 - 2.0 * s, y0 + h - 6.0 * s, w + 4.0 * s, 6.0 * s), c.darkened(0.25))


func _corazon(c: Color) -> void:
	draw_circle(Vector2(39, 42), 13.0, c)
	draw_circle(Vector2(61, 42), 13.0, c)
	draw_colored_polygon(PackedVector2Array([Vector2(26.5, 46), Vector2(73.5, 46), Vector2(50, 74)]), c)


func _rifle(c: Color) -> void:
	# Silueta lateral de un fusil
	draw_rect(Rect2(20, 44, 52, 10), c)                       # cuerpo
	draw_rect(Rect2(72, 46, 14, 4), c)                        # cañón
	draw_colored_polygon(PackedVector2Array([Vector2(20, 44), Vector2(10, 50), Vector2(10, 62), Vector2(20, 54)]), c)  # culata
	draw_colored_polygon(PackedVector2Array([Vector2(44, 54), Vector2(52, 54), Vector2(48, 68), Vector2(41, 68)]), c)  # cargador
	draw_colored_polygon(PackedVector2Array([Vector2(30, 54), Vector2(37, 54), Vector2(34, 64), Vector2(28, 64)]), c)  # empuñadura
	draw_rect(Rect2(40, 39, 16, 5), c.darkened(0.2))          # mira


func _escopeta(c: Color) -> void:
	draw_rect(Rect2(28, 46, 44, 8), c)
	draw_rect(Rect2(30, 54, 30, 5), c.darkened(0.2))
	draw_colored_polygon(PackedVector2Array([Vector2(28, 46), Vector2(12, 52), Vector2(12, 62), Vector2(28, 56)]), c)
	draw_colored_polygon(PackedVector2Array([Vector2(36, 59), Vector2(42, 59), Vector2(39, 68), Vector2(33, 68)]), c)
	# Dispersión de perdigones
	for d in [Vector2(84, 40), Vector2(88, 50), Vector2(84, 60)]:
		draw_line(Vector2(74, 50), d, Color(c.r, c.g, c.b, 0.7), 2.5, true)
		draw_circle(d, 2.5, c)
