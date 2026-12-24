class_name StaticMeshMerger
extends RefCounted
# v8.7: город собран из тысяч мелких коробок, сфер и цилиндров — это тысячи вызовов отрисовки,
# с которыми телефон не справляется. После постройки сливаем неподвижные детали каждого квартала
# и каждой улицы в одну сетку с поверхностью на каждый материал. Картинка та же, вызовов в десятки раз меньше.
#
# Не трогаем: узлы со скриптом и всё внутри них (светофоры, переезд, машины, пешеходы, триггеры),
# сетки с material_override (их цвет меняют на ходу), скрытые узлы.

# v8.11: город вчетверо больше, поэтому мелочь (скамейки, знаки, урны, тонкие детали) собирается в отдельную сетку
# и вдали не рисуется, а совсем далёкие кварталы на слабых телефонах скрыты за ближними домами и дымкой.
const DETAIL_SIZE := 3.6

# [дальность мелочи, дальность крупных частей] от границы квартала; 0 — без ограничения
static func _ranges() -> Array:
	match GameSettings.graphics_quality:
		GameSettings.GraphicsQuality.LOW: return [55.0, 220.0]
		GameSettings.GraphicsQuality.MEDIUM: return [95.0, 300.0]
	return [210.0, 0.0]

# v8.12.1: накопитель слитой поверхности. Раньше это делал SurfaceTool.append_from(), но он каждую деталь
# заново читает из видеопамяти: на телефоне (Vulkan) это десятки секунд ожидания видеочипа и чёрный экран
# вместо города. Здесь всё считается из массивов в обычной памяти, в видеопамять уходит только готовая сетка.
class Batch:
	var mat: Material
	var shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var detail := false
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	func append(src: Array, tint: Color, keep_colors: bool, xf: Transform3D) -> void:
		var base := verts.size()
		var v: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		verts.append_array(xf * v)
		normals.append_array(Transform3D(xf.basis, Vector3.ZERO) * (src[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		uvs.append_array(src[Mesh.ARRAY_TEX_UV])
		# Уже слитая сетка (например, припаркованная машина) несёт свои цвета вершин — их не затираем
		if keep_colors and src[Mesh.ARRAY_COLOR] != null:
			colors.append_array(src[Mesh.ARRAY_COLOR])
		else:
			var c := PackedColorArray()
			c.resize(v.size())
			c.fill(tint)
			colors.append_array(c)
		var idx := (src[Mesh.ARRAY_INDEX] as PackedInt32Array).duplicate() # общий массив из кэша не трогаем
		if base > 0:
			for i in range(idx.size()):
				idx[i] += base
		indices.append_array(idx)

	func commit(am: ArrayMesh) -> void:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = indices
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		am.surface_set_material(am.get_surface_count() - 1, mat)

static func merge_tree(root: Node3D, ranges: Array = [0.0, 0.0]) -> int:
	if root == null or not root.is_inside_tree():
		return 0
	var inv := root.global_transform.affine_inverse()
	var groups := {}
	var order: Array[String] = []
	var merged: Array[MeshInstance3D] = []
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not _eligible(mi, root):
			continue
		var mesh := mi.mesh
		var xf := inv * mi.global_transform
		var detail: bool = ranges[0] > 0.0 and (xf * mi.get_aabb()).get_longest_axis_size() < DETAIL_SIZE
		for s in range(mesh.get_surface_count()):
			if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var mat := mi.get_active_material(s)
			var tint := Color.WHITE
			var key: String
			if _can_tint(mat):
				var sm := mat as StandardMaterial3D
				tint = sm.albedo_color
				key = "T|" + _mat_key(mat, true)
				mat = _tinted_shared(sm, key)
			else:
				key = _mat_key(mat)
			key += "|s" if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else "|n"
			if detail:
				key += "|d"
			if not groups.has(key):
				var fresh := Batch.new()
				fresh.mat = mat
				fresh.shadow = mi.cast_shadow
				fresh.detail = detail
				groups[key] = fresh
				order.append(key)
			(groups[key] as Batch).append(_arrays(mesh, s), tint, _uses_vertex_color(mat), xf)
		merged.append(mi)
	if merged.size() < 2:
		return 0
	# Отдельные экземпляры: с тенями и без, крупное и мелочь
	for detail in [false, true]:
		for shadow in [true, false]:
			var am := ArrayMesh.new()
			for key in order:
				var g: Batch = groups[key]
				if g.detail != detail or (g.shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF) != shadow:
					continue
				g.commit(am)
			if am.get_surface_count() == 0:
				continue
			var out := MeshInstance3D.new()
			out.name = "MergedDetail" if detail else "MergedStatic"
			out.mesh = am
			out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var bb := am.get_aabb()
			var reach: float = ranges[1 if not detail else 0]
			# расстояние считается до середины сетки; горы, ограда и дальний фон видны всегда
			if reach > 0.0 and maxf(bb.size.x, bb.size.z) < 170.0:
				out.visibility_range_end = reach + maxf(bb.size.x, bb.size.z) * 0.5
				out.visibility_range_end_margin = 6.0
			root.add_child(out)
	for mi in merged:
		mi.get_parent().remove_child(mi)
		mi.queue_free()
	return merged.size()

# Сливает только прямых детей-сеток узла (по локальным трансформам; дерево сцены не нужно).
# Для машин трафика и пешеходов: подвижные части (ноги, руки, поворотники) лежат в своих узлах и не трогаются.
static func merge_direct(parent: Node3D, vis_range: float = 0.0) -> int:
	var groups := {}
	var order: Array[String] = []
	var merged: Array[MeshInstance3D] = []
	for c in parent.get_children():
		var mi := c as MeshInstance3D
		if mi == null or mi.mesh == null or mi.material_override != null or not mi.visible \
				or mi.get_child_count() > 0 or mi.get_script() != null or mi.has_meta("no_merge"):
			continue
		for s in range(mi.mesh.get_surface_count()):
			var mat := mi.get_active_material(s)
			var tint := Color.WHITE
			var key: String
			if _can_tint(mat):
				tint = (mat as StandardMaterial3D).albedo_color
				key = "T|" + _mat_key(mat, true)
				mat = _tinted_shared(mat as StandardMaterial3D, key)
			else:
				key = _mat_key(mat) + "#%d" % mat.get_instance_id() if mat else "null"
			if not groups.has(key):
				var fresh := Batch.new()
				fresh.mat = mat
				groups[key] = fresh
				order.append(key)
			(groups[key] as Batch).append(_arrays(mi.mesh, s), tint, _uses_vertex_color(mat), mi.transform)
		merged.append(mi)
	if merged.size() < 2:
		return 0
	var am := ArrayMesh.new()
	for key in order:
		(groups[key] as Batch).commit(am)
	var out := MeshInstance3D.new()
	out.name = "Merged"
	out.mesh = am
	if vis_range > 0.0:
		out.visibility_range_end = vis_range
		out.visibility_range_end_margin = 8.0
	parent.add_child(out)
	for mi in merged:
		parent.remove_child(mi)
		mi.free()
	return merged.size()

# То же для всех вложенных узлов (кроме самих сеток)
static func merge_levels(root: Node3D, vis_range: float = 0.0) -> void:
	var nodes: Array[Node3D] = [root]
	for n in root.find_children("*", "Node3D", true, false):
		if not (n is MeshInstance3D) and not (n is CollisionShape3D):
			nodes.append(n)
	for n in nodes:
		merge_direct(n, vis_range)
	if vis_range > 0.0:
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).visibility_range_end <= 0.0:
				(mi as MeshInstance3D).visibility_range_end = vis_range

# Сетка-источник с цветом вершин (кэш: одна и та же коробка одного цвета встречается сотни раз)
static var _shape_cache := {}

# Массивы поверхности с нормалями, UV и индексами. Чтение сетки из видеопамяти останавливает игру, пока видеочип
# не закончит всю работу, поэтому одинаковые формы читаются один раз на весь город: коробки, плоскости и ровные
# цилиндры получаются из единичной формы масштабом, остальные ищутся в кэше по размерам.
static func _arrays(mesh: Mesh, surface: int) -> Array:
	if mesh is BoxMesh:
		var b := mesh as BoxMesh
		if b.subdivide_width + b.subdivide_height + b.subdivide_depth == 0:
			return _scaled("box", BoxMesh.new(), b.size)
	elif mesh is PlaneMesh:
		var p := mesh as PlaneMesh
		if p.subdivide_width + p.subdivide_depth == 0 and p.center_offset == Vector3.ZERO:
			var unit := PlaneMesh.new()
			unit.size = Vector2.ONE
			unit.orientation = p.orientation
			var size := Vector3(p.size.x, 1.0, p.size.y)
			if p.orientation == PlaneMesh.FACE_X:
				size = Vector3(1.0, p.size.y, p.size.x)
			elif p.orientation == PlaneMesh.FACE_Z:
				size = Vector3(p.size.x, p.size.y, 1.0)
			return _scaled("plane%d" % p.orientation, unit, size)
	elif mesh is CylinderMesh:
		var c := mesh as CylinderMesh
		if is_equal_approx(c.top_radius, c.bottom_radius):
			var unit := CylinderMesh.new()
			unit.top_radius = 1.0
			unit.bottom_radius = 1.0
			unit.height = 1.0
			unit.radial_segments = c.radial_segments
			unit.rings = c.rings
			unit.cap_top = c.cap_top
			unit.cap_bottom = c.cap_bottom
			return _scaled("cyl%d_%d_%s_%s" % [c.radial_segments, c.rings, c.cap_top, c.cap_bottom], unit, Vector3(c.top_radius, c.height, c.top_radius))
	return _read(_shape_key(mesh, surface), mesh, surface)

# Нормали и UV единичной формы при таком масштабе не меняются
static func _scaled(key: String, unit: PrimitiveMesh, size: Vector3) -> Array:
	var out := _read(key, unit, 0).duplicate()
	out[Mesh.ARRAY_VERTEX] = Transform3D(Basis.from_scale(size), Vector3.ZERO) * (out[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	return out

static func _shape_key(mesh: Mesh, surface: int) -> String:
	if mesh is CylinderMesh:
		var c := mesh as CylinderMesh
		return "c%.4f_%.4f_%.4f_%d_%d_%s_%s" % [c.top_radius, c.bottom_radius, c.height, c.radial_segments, c.rings, c.cap_top, c.cap_bottom]
	if mesh is SphereMesh:
		var s := mesh as SphereMesh
		return "s%.4f_%.4f_%d_%d_%s" % [s.radius, s.height, s.radial_segments, s.rings, s.is_hemisphere]
	if mesh is CapsuleMesh:
		var k := mesh as CapsuleMesh
		return "k%.4f_%.4f_%d_%d" % [k.radius, k.height, k.radial_segments, k.rings]
	if mesh is PrismMesh:
		var r := mesh as PrismMesh
		return "r%s_%.4f_%d_%d_%d" % [r.size, r.left_to_right, r.subdivide_width, r.subdivide_height, r.subdivide_depth]
	if mesh is TorusMesh:
		var t := mesh as TorusMesh
		return "t%.4f_%.4f_%d_%d" % [t.inner_radius, t.outer_radius, t.rings, t.ring_segments]
	return "%d_%d" % [mesh.get_rid().get_id(), surface]

static func _read(key: String, mesh: Mesh, surface: int) -> Array:
	if _shape_cache.has(key):
		return _shape_cache[key]
	var arrays := mesh.surface_get_arrays(surface)
	var n: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	if arrays[Mesh.ARRAY_NORMAL] == null:
		var normals := PackedVector3Array()
		normals.resize(n)
		normals.fill(Vector3.UP)
		arrays[Mesh.ARRAY_NORMAL] = normals
	if arrays[Mesh.ARRAY_TEX_UV] == null:
		var uvs := PackedVector2Array()
		uvs.resize(n)
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	if arrays[Mesh.ARRAY_INDEX] == null:
		var idx := PackedInt32Array()
		idx.resize(n)
		for i in range(n):
			idx[i] = i
		arrays[Mesh.ARRAY_INDEX] = idx
	_shape_cache[key] = arrays
	return arrays

static func _uses_vertex_color(mat: Material) -> bool:
	return mat is StandardMaterial3D and (mat as StandardMaterial3D).vertex_color_use_as_albedo

static func clear_cache() -> void:
	_shape_cache.clear()
	_shared.clear()

# Простые непрозрачные материалы без свечения отличаются только цветом — красим вершины и берём общий материал
static func _can_tint(mat: Material) -> bool:
	if not (mat is StandardMaterial3D):
		return false
	var m := mat as StandardMaterial3D
	return not m.emission_enabled and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
		and not m.vertex_color_use_as_albedo and m.albedo_color.a > 0.99

static var _shared := {}

# v8.10: шероховатость 0.80, 0.85 и 0.90 на глаз не отличить, а каждая — отдельный вызов отрисовки.
# При слиянии округляем до трёх ступеней.
const ROUGH_STEPS := [0.25, 0.55, 0.87]
const METAL_STEPS := [0.0, 0.45]

static func _step(v: float, steps: Array) -> float:
	var best: float = steps[0]
	for s in steps:
		if absf(s - v) < absf(best - v):
			best = s
	return best

static func _tinted_shared(src: StandardMaterial3D, key: String) -> StandardMaterial3D:
	if _shared.has(key):
		return _shared[key]
	var m := src.duplicate() as StandardMaterial3D
	m.albedo_color = Color.WHITE
	m.roughness = _step(m.roughness, ROUGH_STEPS)
	m.metallic = _step(m.metallic, METAL_STEPS)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	_shared[key] = m
	return m

static func _eligible(mi: MeshInstance3D, root: Node3D) -> bool:
	if mi.mesh == null or mi.material_override != null or mi.get_script() != null or mi.has_meta("no_merge"):
		return false
	if not mi.is_visible_in_tree():
		return false
	if mi.get_child_count() > 0:
		return false
	var n: Node = mi.get_parent()
	while n != null and n != root:
		if n.get_script() != null:
			return false
		n = n.get_parent()
	return n == root

static func _mat_key(mat: Material, ignore_color: bool = false) -> String:
	if mat == null:
		return "null"
	if mat is StandardMaterial3D:
		var m := mat as StandardMaterial3D
		return "|".join([
			"" if ignore_color else m.albedo_color.to_html(), str(m.albedo_texture.get_rid().get_id() if m.albedo_texture else 0),
			"%.2f" % (_step(m.roughness, ROUGH_STEPS) if ignore_color else m.roughness), "%.2f" % (_step(m.metallic, METAL_STEPS) if ignore_color else m.metallic),
			str(m.emission_enabled), m.emission.to_html(), "%.2f" % m.emission_energy_multiplier,
			str(m.emission_texture.get_rid().get_id() if m.emission_texture else 0),
			str(m.transparency), str(m.uv1_triplanar), str(m.uv1_world_triplanar), str(m.uv1_scale),
			str(m.cull_mode), str(m.vertex_color_use_as_albedo), str(m.shading_mode),
			str(m.normal_texture.get_rid().get_id() if m.normal_texture else 0), str(m.normal_enabled), "%.2f" % m.normal_scale,
		])
	return "id%d" % mat.get_instance_id()

# Сливает все неподвижные части города: кварталы, улицы, подъём, ограду
# v8.12.1: вызывается после каждой улицы и квартала, а не один раз в конце: временные детали сразу освобождают память.
# Уже слитое второй раз не трогаем. После последнего вызова нужен finish().
static func merge_city(city: Node3D) -> Dictionary:
	var total := 0
	var roots := 0
	for c in city.get_children():
		if not (c is Node3D) or c.get_script() != null:
			continue
		if c is Camera3D or c is Light3D or c is WorldEnvironment or c.has_meta("merged"):
			continue
		c.set_meta("merged", true)
		var n := merge_tree(c, _ranges())
		if n > 0:
			roots += 1
			total += n
	return {"roots": roots, "meshes": total}

static func finish() -> void:
	clear_cache()
	SharedMeshes.clear()
