class_name RoadSignFactory
extends RefCounted

enum SignType {
	SPEED_40,
	SPEED_60,
	STOP_2_5,
	GIVE_WAY_2_4,
	ROUNDABOUT_4_3,
	BUS_LANE_5_9,
	CROSSWALK_5_19,
	STEEP_HILL_1_14,
	PARKING_5_15,
	ROADWORKS_1_23,
	CHILDREN_1_21,
	RAILWAY_BARRIER_1_1,
	RAILWAY_SINGLE_TRACK_1_3_1
}

static var _texture_cache: Dictionary = {}

static func spawn_sign(parent: Node3D, pos: Vector3, sign_type: SignType, add_bus_time_plate: bool = false) -> void:
	var holder := Node3D.new()
	holder.position = pos
	parent.add_child(holder)

	var pole := MeshInstance3D.new()
	var p_mesh := CylinderMesh.new()
	p_mesh.top_radius = 0.045
	p_mesh.bottom_radius = 0.05
	p_mesh.height = 3.0
	var p_mat := StandardMaterial3D.new()
	p_mat.albedo_color = Color(0.68, 0.71, 0.74)
	p_mat.metallic = 0.6
	p_mesh.material = p_mat
	pole.mesh = p_mesh
	pole.position.y = 1.5
	holder.add_child(pole)

	var plate := MeshInstance3D.new()
	var q_mesh := BoxMesh.new()
	q_mesh.size = Vector3(0.78, 0.78, 0.04)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _get_sign_texture(sign_type)
	mat.roughness = 0.35
	plate.material_override = mat
	plate.mesh = q_mesh
	plate.position = Vector3(0.0, 2.65, 0.0)
	holder.add_child(plate)

	if add_bus_time_plate:
		var sub := MeshInstance3D.new()
		var s_mesh := BoxMesh.new()
		s_mesh.size = Vector3(0.78, 0.34, 0.04)
		var s_mat := StandardMaterial3D.new()
		s_mat.albedo_texture = _create_time_plate_texture()
		sub.material_override = s_mat
		sub.mesh = s_mesh
		sub.position = Vector3(0.0, 2.02, 0.0)
		holder.add_child(sub)

static func _get_sign_texture(sign_type: SignType) -> ImageTexture:
	if _texture_cache.has(sign_type):
		return _texture_cache[sign_type]

	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var center := Vector2(64, 64)

	match sign_type:
		SignType.SPEED_40, SignType.SPEED_60:
			_draw_circle(img, center, 60.0, Color(0.88, 0.1, 0.1))
			_draw_circle(img, center, 46.0, Color.WHITE)
			if sign_type == SignType.SPEED_40:
				_draw_digit_4(img, 30, 44, Color.BLACK)
				_draw_digit_0(img, 68, 44, Color.BLACK)
			else:
				_draw_digit_6(img, 30, 44, Color.BLACK)
				_draw_digit_0(img, 68, 44, Color.BLACK)

		SignType.STOP_2_5:
			_draw_octagon(img, center, 60.0, Color(0.86, 0.08, 0.08))
			_draw_octagon(img, center, 53.0, Color.WHITE)
			_draw_octagon(img, center, 49.0, Color(0.86, 0.08, 0.08))
			_draw_rect(img, 24, 52, 80, 24, Color.WHITE)
			_draw_rect(img, 28, 56, 72, 16, Color(0.86, 0.08, 0.08))

		SignType.GIVE_WAY_2_4:
			_draw_inverted_triangle(img, 60.0, Color(0.88, 0.1, 0.1))
			_draw_inverted_triangle(img, 42.0, Color.WHITE)

		SignType.ROUNDABOUT_4_3:
			_draw_circle(img, center, 60.0, Color(0.08, 0.42, 0.88))
			_draw_circle(img, center, 38.0, Color.WHITE)
			_draw_circle(img, center, 24.0, Color(0.08, 0.42, 0.88))

		SignType.BUS_LANE_5_9:
			_draw_rect(img, 12, 8, 104, 112, Color(0.08, 0.42, 0.88))
			_draw_rect(img, 16, 12, 96, 104, Color.WHITE)
			_draw_rect(img, 20, 16, 88, 96, Color(0.08, 0.42, 0.88))
			_draw_letter_A(img, 42, 34, Color.WHITE)

		SignType.CROSSWALK_5_19:
			_draw_rect(img, 10, 10, 108, 108, Color(0.08, 0.42, 0.88))
			_draw_inverted_triangle(img, 44.0, Color.WHITE)
			_draw_rect(img, 40, 74, 48, 8, Color(0.08, 0.42, 0.88))

		SignType.STEEP_HILL_1_14:
			# Предупреждающий треугольник «Крутой подъем» (знак 1.14)
			_draw_circle(img, center, 58.0, Color(0.88, 0.1, 0.1))
			_draw_circle(img, center, 46.0, Color.WHITE)
			# Восходящий склон внутри знака
			for x in range(28, 100):
				var h_y := int(92.0 - float(x - 28) * 0.65)
				for y in range(h_y, 94):
					img.set_pixel(x, y, Color.BLACK)

		SignType.PARKING_5_15:
			# Знак 5.15 «Место стоянки» (синий квадрат с белой P)
			_draw_rect(img, 10, 10, 108, 108, Color(0.08, 0.42, 0.88))
			_draw_rect(img, 16, 16, 96, 96, Color.WHITE)
			_draw_rect(img, 20, 20, 88, 88, Color(0.08, 0.42, 0.88))
			_draw_rect(img, 42, 34, 12, 60, Color.WHITE)
			_draw_rect(img, 42, 34, 36, 12, Color.WHITE)
			_draw_rect(img, 42, 58, 36, 12, Color.WHITE)
			_draw_rect(img, 68, 34, 12, 36, Color.WHITE)

		SignType.ROADWORKS_1_23:
			# Знак 1.23 «Дорожные работы» (желтый временный щит с красной каймой)
			_draw_circle(img, center, 58.0, Color(0.88, 0.1, 0.1))
			_draw_circle(img, center, 45.0, Color(0.98, 0.84, 0.10))
			_draw_rect(img, 54, 42, 16, 44, Color.BLACK)
			_draw_rect(img, 42, 74, 44, 14, Color.BLACK)

		SignType.CHILDREN_1_21:
			# Знак 1.21 «Дети» возле школы (красная кайма + желто-белый фон)
			_draw_circle(img, center, 58.0, Color(0.88, 0.1, 0.1))
			_draw_circle(img, center, 45.0, Color(0.98, 0.94, 0.35))
			_draw_rect(img, 42, 46, 12, 36, Color.BLACK)
			_draw_rect(img, 68, 52, 12, 30, Color.BLACK)

		SignType.RAILWAY_BARRIER_1_1:
			# Знак 1.1 «Железнодорожный переезд со шлагбаумом» (красный обод + черный заборчик)
			_draw_circle(img, center, 58.0, Color(0.88, 0.1, 0.1))
			_draw_circle(img, center, 45.0, Color.WHITE)
			_draw_rect(img, 32, 54, 64, 7, Color.BLACK)
			_draw_rect(img, 32, 70, 64, 7, Color.BLACK)
			for fx in [36, 48, 60, 72, 84]:
				_draw_rect(img, fx, 44, 6, 40, Color.BLACK)

		SignType.RAILWAY_SINGLE_TRACK_1_3_1:
			# Знак 1.3.1 «Однопутная железная дорога» (Андреевский крест)
			for y in range(16, 112):
				for x in range(16, 112):
					var d1 := absf(float(x - y))
					var d2 := absf(float((x + y) - 128))
					if d1 < 13.0 or d2 < 13.0:
						var is_red := (d1 > 8.5 and d1 < 13.0) or (d2 > 8.5 and d2 < 13.0) or ((x < 28 or x > 100) and (y < 28 or y > 100))
						img.set_pixel(x, y, Color(0.88, 0.10, 0.10) if is_red else Color.WHITE)

	var tex := ImageTexture.create_from_image(img)
	_texture_cache[sign_type] = tex
	return tex

static func _create_time_plate_texture() -> ImageTexture:
	var img := Image.create(128, 56, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	_draw_rect(img, 0, 0, 128, 4, Color.BLACK)
	_draw_rect(img, 0, 52, 128, 4, Color.BLACK)
	_draw_rect(img, 0, 0, 4, 56, Color.BLACK)
	_draw_rect(img, 124, 0, 4, 56, Color.BLACK)
	_draw_rect(img, 18, 16, 92, 6, Color.BLACK)
	_draw_rect(img, 18, 34, 92, 6, Color.BLACK)
	return ImageTexture.create_from_image(img)

static func _draw_circle(img: Image, center: Vector2, radius: float, col: Color) -> void:
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			if Vector2(x, y).distance_to(center) <= radius:
				img.set_pixel(x, y, col)

static func _draw_octagon(img: Image, center: Vector2, radius: float, col: Color) -> void:
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var dx := absf(float(x) - center.x)
			var dy := absf(float(y) - center.y)
			if maxf(dx, dy) <= radius and (dx + dy) <= radius * 1.41:
				img.set_pixel(x, y, col)

static func _draw_inverted_triangle(img: Image, size: float, col: Color) -> void:
	var cx := 64.0
	var top_y := 64.0 - size * 0.75
	var bot_y := 64.0 + size * 0.85
	for y in range(int(top_y), int(bot_y)):
		var t := (float(y) - top_y) / maxf(1.0, (bot_y - top_y))
		var half_w := size * 0.9 * (1.0 - t)
		for x in range(int(cx - half_w), int(cx + half_w)):
			if x >= 0 and x < img.get_width() and y >= 0 and y < img.get_height():
				img.set_pixel(x, y, col)

static func _draw_rect(img: Image, x0: int, y0: int, w: int, h: int, col: Color) -> void:
	for y in range(maxi(0, y0), mini(img.get_height(), y0 + h)):
		for x in range(maxi(0, x0), mini(img.get_width(), x0 + w)):
			img.set_pixel(x, y, col)

static func _draw_digit_0(img: Image, x: int, y: int, col: Color) -> void:
	_draw_rect(img, x, y, 26, 6, col)
	_draw_rect(img, x, y + 34, 26, 6, col)
	_draw_rect(img, x, y, 6, 40, col)
	_draw_rect(img, x + 20, y, 6, 40, col)

static func _draw_digit_4(img: Image, x: int, y: int, col: Color) -> void:
	_draw_rect(img, x, y, 6, 22, col)
	_draw_rect(img, x, y + 18, 26, 6, col)
	_draw_rect(img, x + 18, y, 6, 40, col)

static func _draw_digit_6(img: Image, x: int, y: int, col: Color) -> void:
	_draw_rect(img, x, y, 26, 6, col)
	_draw_rect(img, x, y, 6, 40, col)
	_draw_rect(img, x, y + 17, 26, 6, col)
	_draw_rect(img, x, y + 34, 26, 6, col)
	_draw_rect(img, x + 20, y + 17, 6, 23, col)

static func _draw_letter_A(img: Image, x: int, y: int, col: Color) -> void:
	_draw_rect(img, x + 6, y, 32, 8, col)
	_draw_rect(img, x, y + 8, 8, 52, col)
	_draw_rect(img, x + 36, y + 8, 8, 52, col)
	_draw_rect(img, x, y + 32, 44, 8, col)
