class_name RoadSignFactory
extends RefCounted
# v8.10: знаки перерисованы векторно по образцам ПДД РК. Раньше щит был коробкой, на лицевую
# сторону которой попадала только шестая часть картинки, поэтому знаки нельзя было прочитать.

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
	RAILWAY_SINGLE_TRACK_1_3_1,
	MAIN_ROAD_2_1,
	SPEED_80,
	SPEED_50,
	NO_STOPPING_3_27,
	EQUAL_ROADS_1_6
}

static var _texture_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}

const RED := "#d5121e"
const BLUE := "#0b55b8"
const TRI := "<path d='M50 7 95 87H5z' fill='#fff' stroke='#d5121e' stroke-width='11' stroke-linejoin='round'/>"

# Лицевая сторона знака смотрит в локальную +Z; yaw_deg поворачивает его к водителю
static func spawn_sign(parent: Node3D, pos: Vector3, sign_type: SignType, add_bus_time_plate: bool = false, yaw_deg: float = 0.0) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees.y = yaw_deg
	parent.add_child(holder)

	var pole := MeshInstance3D.new()
	var p_mesh := CylinderMesh.new()
	p_mesh.top_radius = 0.04
	p_mesh.bottom_radius = 0.045
	p_mesh.height = 3.1
	p_mesh.radial_segments = 8
	p_mesh.rings = 1
	var p_mat := StandardMaterial3D.new()
	p_mat.albedo_color = Color(0.68, 0.71, 0.74)
	p_mat.metallic = 0.6
	p_mesh.material = p_mat
	pole.mesh = p_mesh
	pole.position.y = 1.55
	holder.add_child(pole)

	_plate(holder, Vector3(0.0, 2.65, 0.055), Vector2(0.9, 0.9), "s%d" % int(sign_type), _svg_for(sign_type))
	if add_bus_time_plate:
		_plate(holder, Vector3(0.0, 2.0, 0.055), Vector2(0.9, 0.36), "time", _TIME_PLATE)

static func _plate(holder: Node3D, pos: Vector3, size: Vector2, key: String, svg: String) -> void:
	for back in [false, true]:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = size
		q.material = _plate_mat(key, svg, back)
		mi.mesh = q
		mi.position = pos + (Vector3(0, 0, -0.012) if back else Vector3.ZERO)
		if back:
			mi.rotation_degrees.y = 180.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		holder.add_child(mi)

static func _plate_mat(key: String, svg: String, back: bool) -> StandardMaterial3D:
	var k := key + ("b" if back else ("n" if GameSettings.is_dark_time() else "f"))
	if _mat_cache.has(k):
		return _mat_cache[k]
	var m := StandardMaterial3D.new()
	if not _texture_cache.has(key):
		_texture_cache[key] = svg_texture(svg, 2.56)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.roughness = 0.45
	if back:
		# изнанка: тот же контур, но серый металл
		var img := Image.new()
		img.load_svg_from_string(svg, 0.64)
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				img.set_pixel(x, y, Color(0.55, 0.57, 0.6, img.get_pixel(x, y).a))
		m.albedo_texture = ImageTexture.create_from_image(img)
	else:
		# световозвращающая плёнка: ночью знак читается в свете фар
		m.albedo_texture = _texture_cache[key]
		m.emission_enabled = true
		m.emission_texture = _texture_cache[key]
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission = Color.WHITE
		m.emission_energy_multiplier = 0.35 if GameSettings.is_dark_time() else 0.12
	_mat_cache[k] = m
	return m

static func svg_texture(svg: String, px_scale: float) -> ImageTexture:
	var img := Image.new()
	img.load_svg_from_string(svg, px_scale)
	# прозрачным точкам даём цвет соседей, чтобы на мипмапах не было тёмной каймы
	img.fix_alpha_edges()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

const _TIME_PLATE := "<svg xmlns='http://www.w3.org/2000/svg' width='100' height='40'><rect x='1.5' y='1.5' width='97' height='37' rx='4' fill='#fff' stroke='#111' stroke-width='3'/><g fill='none' stroke='#111' stroke-width='3.4'><path d='M12 13l4-3v20'/><path d='M30 10h-7v8q7-3 7 5t-7 6'/><path d='M36 20h9'/><path d='M61 10q-9 3-9 14 0 5 4.5 5t4.5-5-4.5-5-4.5 5'/><path d='M66 10h9v7M66 29h9'/><path d='M69 10v19M79 10h9l-6 19'/></g></svg>"

static func _wrap(body: String) -> String:
	return "<svg xmlns='http://www.w3.org/2000/svg' width='100' height='100'>" + body + "</svg>"

static func _svg_for(t: SignType) -> String:
	var ring := "<circle cx='50' cy='50' r='42' fill='#fff' stroke='%s' stroke-width='12'/>" % RED
	var blue_sq := "<rect x='3' y='3' width='94' height='94' rx='8' fill='#fff'/><rect x='6' y='6' width='88' height='88' rx='6' fill='%s'/>" % BLUE
	var zero := "<ellipse cx='64' cy='50' rx='8.5' ry='14.5' fill='none' stroke='#111' stroke-width='7'/>"
	match t:
		SignType.SPEED_40:
			return _wrap(ring + zero + "<path d='M41 68V32L25 57h24' fill='none' stroke='#111' stroke-width='7'/>")
		SignType.SPEED_60:
			return _wrap(ring + zero + "<circle cx='36' cy='57' r='8.5' fill='none' stroke='#111' stroke-width='7'/><path d='M28 57q0-18 14-23' fill='none' stroke='#111' stroke-width='7'/>")
		SignType.SPEED_80:
			return _wrap(ring + zero + "<circle cx='36' cy='42' r='7' fill='none' stroke='#111' stroke-width='6.5'/><circle cx='36' cy='57.5' r='8.5' fill='none' stroke='#111' stroke-width='6.5'/>")
		SignType.SPEED_50:
			return _wrap(ring + zero + "<path d='M46 35H31l-2 14q3-2 7-2 9 0 9 9t-10 9q-5 0-8-4' fill='none' stroke='#111' stroke-width='6.5'/>")
		SignType.NO_STOPPING_3_27:
			return _wrap("<circle cx='50' cy='50' r='42' fill='%s' stroke='%s' stroke-width='12'/><path d='M22 22 78 78M78 22 22 78' stroke='%s' stroke-width='11'/>" % [BLUE, RED, RED])
		SignType.EQUAL_ROADS_1_6:
			return _wrap(TRI + "<path d='M36 44 64 74M64 44 36 74' stroke='#111' stroke-width='9'/>")
		SignType.MAIN_ROAD_2_1:
			return _wrap("<path d='M50 2 98 50 50 98 2 50z' fill='#fff' stroke='#222' stroke-width='1.5'/><path d='M50 20 80 50 50 80 20 50z' fill='#f8c613'/>")
		SignType.STOP_2_5:
			return _wrap("<path d='M30 3h40l27 27v40L70 97H30L3 70V30z' fill='#fff'/><path d='M32 7h36l25 25v36L68 93H32L7 68V32z' fill='%s'/>" % RED
				+ "<g fill='none' stroke='#fff' stroke-width='5.5'><path d='M28 41q-3-4-8-3t-4 6 6 6 6 7-5 6-8-3'/><path d='M31 39.5h16M39 39v24'/><ellipse cx='58' cy='50.5' rx='6.5' ry='10.5'/><path d='M72 63V39.5h6q7 0 7 6.5t-7 6.5h-6'/></g>")
		SignType.GIVE_WAY_2_4:
			return _wrap("<path d='M7 14h86L50 91z' fill='#fff' stroke='%s' stroke-width='12' stroke-linejoin='round'/>" % RED)
		SignType.ROUNDABOUT_4_3:
			var arrows := ""
			for a in [0, 120, 240]:
				arrows += "<g transform='rotate(%d 50 50)'><path d='M31 36A24 24 0 0 1 62 29' fill='none' stroke='#fff' stroke-width='8'/><path d='M59 17l17 19-22 5z' fill='#fff'/></g>" % a
			return _wrap("<circle cx='50' cy='50' r='48' fill='#fff'/><circle cx='50' cy='50' r='45' fill='%s'/>" % BLUE + arrows)
		SignType.BUS_LANE_5_9:
			# автобус анфас и стрелка направления полосы
			return _wrap(blue_sq + "<rect x='16' y='30' width='32' height='46' rx='5' fill='#fff'/><rect x='20' y='38' width='24' height='17' fill='%s'/><rect x='24' y='32.5' width='16' height='3' fill='%s'/><circle cx='23' cy='64' r='3' fill='%s'/><circle cx='41' cy='64' r='3' fill='%s'/><rect x='19' y='76' width='6' height='6' fill='#fff'/><rect x='39' y='76' width='6' height='6' fill='#fff'/>" % [BLUE, BLUE, BLUE, BLUE]
				+ "<path d='M72 84V40' stroke='#fff' stroke-width='8'/><path d='M72 16l14 26H58z' fill='#fff'/>")
		SignType.CROSSWALK_5_19:
			return _wrap(blue_sq + "<path d='M50 12 90 84H10z' fill='#fff'/><g transform='translate(27 29) scale(.72)' fill='#111'>" + TrafficSignal3D.MAN_WALK + "</g>"
				+ "<path d='M22 80l4-7h6l-3 7zM38 80l2-7h6l-1 7zM54 80v-7h6l2 7zM70 80l-3-7h6l4 7z' fill='#111'/>")
		SignType.STEEP_HILL_1_14:
			return _wrap(TRI + "<path d='M22 78 68 52v26z' fill='#111'/><path d='M34 62 56 49' stroke='#111' stroke-width='4'/><path d='M62 45l-4 9-6-9z' fill='#111'/>")
		SignType.PARKING_5_15:
			return _wrap(blue_sq + "<path d='M37 80V23h15q17 0 17 17T52 57H37' fill='none' stroke='#fff' stroke-width='12'/>")
		SignType.ROADWORKS_1_23:
			# рабочий с лопатой, жёлтый фон — временный знак
			return _wrap(TRI.replace("#fff", "#f8c613") + "<g fill='#111'><circle cx='46' cy='38' r='4.5'/><path d='M42 44l8 1 6 9 6 4-2 3-8-4-3-4-2 8 6 7v11h-5V70l-8-6-2 8-6 7-4-3 6-8z'/><path d='M57 79q8-14 18 0z'/></g><path d='M46 52 67 71' stroke='#111' stroke-width='2.5'/>")
		SignType.CHILDREN_1_21:
			return _wrap(TRI + "<g transform='translate(22 34) scale(.62)' fill='#111'>" + TrafficSignal3D.MAN_WALK + "</g><g transform='translate(43 42) scale(.5)' fill='#111'>" + TrafficSignal3D.MAN_WALK + "</g>")
		SignType.RAILWAY_BARRIER_1_1:
			return _wrap(TRI + "<g fill='#111'><path d='M31 52l3-4 3 4v26h-6zM41 52l3-4 3 4v26h-6zM52 52l3-4 3 4v26h-6zM62 52l3-4 3 4v26h-6z'/><rect x='28' y='56' width='43' height='4.5'/><rect x='28' y='67' width='43' height='4.5'/></g>")
		SignType.RAILWAY_SINGLE_TRACK_1_3_1:
			return _wrap("<g fill='none'><path d='M8 24 92 76M92 24 8 76' stroke='%s' stroke-width='19'/><path d='M14 27.7 86 72.3M86 27.7 14 72.3' stroke='#fff' stroke-width='9'/></g>" % RED)
	return _wrap("")
