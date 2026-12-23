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
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				groups[key] = {"st": st, "mat": mat, "shadow": mi.cast_shadow, "detail": detail}
				order.append(key)
			(groups[key]["st"] as SurfaceTool).append_from(_colored(mesh, s, tint, _uses_vertex_color(mat)), 0, xf)
		merged.append(mi)
	if merged.size() < 2:
		return 0
	# Отдельные экземпляры: с тенями и без, крупное и мелочь
	for detail in [false, true]:
		for shadow in [true, false]:
			var am := ArrayMesh.new()
			for key in order:
				var g: Dictionary = groups[key]
				if g["detail"] != detail or (g["shadow"] != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF) != shadow:
					continue
				(g["st"] as SurfaceTool).commit(am)
				am.surface_set_material(am.get_surface_count() - 1, g["mat"])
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
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				groups[key] = {"st": st, "mat": mat}
				order.append(key)
			(groups[key]["st"] as SurfaceTool).append_from(_colored(mi.mesh, s, tint, _uses_vertex_color(mat)), 0, mi.transform)
		merged.append(mi)
	if merged.size() < 2:
		return 0
	var am := ArrayMesh.new()
	for key in order:
		(groups[key]["st"] as SurfaceTool).commit(am)
		am.surface_set_material(am.get_surface_count() - 1, groups[key]["mat"])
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
static var _color_cache := {}

static func _colored(mesh: Mesh, surface: int, tint: Color, keep_colors: bool = false) -> ArrayMesh:
	var key := "%d_%d_%s_%s" % [mesh.get_rid().get_id(), surface, tint.to_html(), keep_colors]
	if _color_cache.has(key):
		return _color_cache[key]
	var arrays := mesh.surface_get_arrays(surface)
	var n: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	# Уже слитая сетка (например, припаркованная машина) несёт свои цвета вершин — их не затираем
	if arrays[Mesh.ARRAY_COLOR] == null or not keep_colors:
		var cols := PackedColorArray()
		cols.resize(n)
		cols.fill(tint)
		arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_TANGENT] = null
	if arrays[Mesh.ARRAY_TEX_UV] == null:
		var uvs := PackedVector2Array()
		uvs.resize(n)
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	# SurfaceTool теряет сетки без индексов, если в той же группе есть сетки с индексами
	if arrays[Mesh.ARRAY_INDEX] == null:
		var idx := PackedInt32Array()
		idx.resize(n)
		for i in range(n):
			idx[i] = i
		arrays[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_color_cache[key] = am
	return am

static func _uses_vertex_color(mat: Material) -> bool:
	return mat is StandardMaterial3D and (mat as StandardMaterial3D).vertex_color_use_as_albedo

static func clear_cache() -> void:
	_color_cache.clear()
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
static func merge_city(city: Node3D) -> Dictionary:
	clear_cache()
	var total := 0
	var roots := 0
	for c in city.get_children():
		if not (c is Node3D) or c.get_script() != null:
			continue
		if c is Camera3D or c is Light3D or c is WorldEnvironment:
			continue
		var n := merge_tree(c, _ranges())
		if n > 0:
			roots += 1
			total += n
	_color_cache.clear()
	return {"roots": roots, "meshes": total}
