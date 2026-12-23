class_name AtmosphereFactory
extends RefCounted
# v8.7: облака над городом и трава на газонах. Обе вещи — по одному вызову отрисовки, поэтому подходят и для телефонов.

const CLOUD_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 shade : source_color = vec4(0.8, 0.84, 0.9, 1.0);
uniform float coverage = 0.48;
uniform float speed = 0.004;
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 uv = wpos.xz * 0.00055 + vec2(TIME * speed, TIME * speed * 0.35);
	float n = texture(noise_tex, uv).r;
	float n2 = texture(noise_tex, uv * 2.7 + vec2(0.37, 0.11)).r;
	float v = n * 0.72 + n2 * 0.28;
	float c = smoothstep(coverage, coverage + 0.22, v);
	float d = length(wpos.xz - CAMERA_POSITION_WORLD.xz);
	float fade = 1.0 - smoothstep(1100.0, 2300.0, d);
	ALBEDO = mix(shade.rgb, tint.rgb, smoothstep(0.35, 0.85, n2));
	ALPHA = c * fade * tint.a;
}
"""

static func add_clouds(parent: Node3D) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 77
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.006
	noise.fractal_octaves = 5
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.generate_mipmaps = true
	tex.noise = noise
	var sh := Shader.new()
	sh.code = CLOUD_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("noise_tex", tex)
	var dark := GameSettings.is_dark_time()
	var tint := Color(1.0, 1.0, 1.0, 0.92)
	var shade := Color(0.78, 0.82, 0.9)
	var coverage := 0.5
	match GameSettings.time_of_day:
		GameSettings.TimeOfDay.MORNING:
			tint = Color(1.0, 0.9, 0.82, 0.9)
			shade = Color(0.85, 0.72, 0.7)
		GameSettings.TimeOfDay.DUSK:
			tint = Color(1.0, 0.62, 0.42, 0.85)
			shade = Color(0.42, 0.32, 0.42)
	if dark:
		tint = Color(0.16, 0.18, 0.24, 0.7)
		shade = Color(0.08, 0.09, 0.13)
	if GameSettings.weather_mode == GameSettings.WeatherMode.RAIN:
		coverage = 0.3
		tint = Color(0.62, 0.65, 0.7, 0.95) if not dark else Color(0.1, 0.1, 0.13, 0.9)
		shade = Color(0.42, 0.45, 0.5) if not dark else Color(0.05, 0.05, 0.07)
	elif GameSettings.is_winter_season():
		coverage = 0.4
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("shade", shade)
	m.set_shader_parameter("coverage", coverage)
	var plane := PlaneMesh.new()
	plane.size = Vector2(5000.0, 5000.0)
	var mi := MeshInstance3D.new()
	mi.name = "CloudLayer"
	mi.mesh = plane
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(50.0, 260.0, 0.0)
	mi.set_meta("no_merge", true)
	parent.add_child(mi)

# --- Трава: пучки из двух скрещённых полупрозрачных плоскостей, все пучки квартала — один MultiMesh ---
static var _tuft_mesh: ArrayMesh = null

static func _grass_texture() -> ImageTexture:
	var w := 64
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.8, 0.85, 0.7, 0))  # светлый фон без альфы: нет тёмной каймы на мипмапах
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for b in range(16):
		var x0 := rng.randf_range(6.0, 58.0)
		var top := rng.randf_range(4.0, 26.0)
		var lean := rng.randf_range(-10.0, 10.0)
		var shade := rng.randf_range(0.85, 1.0)
		for y in range(int(top), h):
			var t := (float(y) - top) / (float(h) - top)
			var half := lerpf(0.4, 2.3, t)
			var cx := x0 + lean * (1.0 - t)
			for x in range(int(cx - half), int(cx + half) + 1):
				if x >= 0 and x < w:
					var g := shade * lerpf(1.0, 0.78, t)
					img.set_pixel(x, y, Color(g, g, g, 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func _tuft() -> ArrayMesh:
	if _tuft_mesh:
		return _tuft_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for a in [0.0, PI / 2.0]:
		var dx := Vector3(cos(a), 0, sin(a)) * 0.35
		var p0 := -dx
		var p1 := dx
		var up := Vector3(0, 0.34, 0)
		st.set_normal(Vector3.UP)
		var q := [[p0, Vector2(0, 1)], [p1, Vector2(1, 1)], [p1 + up, Vector2(1, 0)], [p0, Vector2(0, 1)], [p1 + up, Vector2(1, 0)], [p0 + up, Vector2(0, 0)]]
		# обе стороны отдельными треугольниками: иначе изнанка освещается снизу и чернеет
		for i in [0, 1, 2, 3, 4, 5, 2, 1, 0, 5, 4, 3]:
			st.set_uv(q[i][1])
			st.add_vertex(q[i][0])
	_tuft_mesh = st.commit()
	return _tuft_mesh

static var _grass_mat: StandardMaterial3D = null

static func _grass_material() -> StandardMaterial3D:
	if _grass_mat:
		return _grass_mat
	var m := StandardMaterial3D.new()
	m.albedo_texture = _grass_texture()
	var g := AlmatyArchitectureFactory._season_ground_color()
	m.albedo_color = g.lightened(0.28).lerp(Color(0.5, 0.6, 0.22), 0.2)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_BACK
	m.roughness = 0.95
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_grass_mat = m
	return m

# Разбрасывает пучки по газону узла root (локальные координаты), обходя здания (по их коллизиям) и запретные прямоугольники.
static func scatter_grass(root: Node3D, half_x: float, z_min: float, z_max: float, count: int) -> void:
	if GameSettings.is_winter_season():
		return
	if not VisualMaterials._is_hq():
		count = count / 2
	var blocks: Array[Rect2] = []
	for c in root.get_children():
		var cs := c as CollisionShape3D
		if cs and cs.shape is BoxShape3D:
			var sz := (cs.shape as BoxShape3D).size
			if sz.y < 0.5:
				continue  # земля и плиты
			var center := cs.transform.origin
			var ext := Vector2(sz.x, sz.z) * 0.5
			# учитываем поворот вокруг Y (коробки бывают повернуты вместе с узлом)
			var bx := cs.transform.basis
			var ex := absf(bx.x.x) * ext.x + absf(bx.z.x) * ext.y
			var ez := absf(bx.x.z) * ext.x + absf(bx.z.z) * ext.y
			blocks.append(Rect2(center.x - ex - 0.6, center.z - ez - 0.6, (ex + 0.6) * 2.0, (ez + 0.6) * 2.0))
	for r in root.get_meta("no_grass", []):
		blocks.append(r)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(root.position.x * 13.0 + root.position.z * 7.0)) + 3
	var base := AlmatyArchitectureFactory._season_ground_color()
	var xfs: Array[Transform3D] = []
	var cols: Array[Color] = []
	var tries := 0
	while xfs.size() < count and tries < count * 6:
		tries += 1
		var p := Vector2(rng.randf_range(-half_x, half_x), rng.randf_range(z_min, z_max))
		var bad := false
		for r in blocks:
			if r.has_point(p):
				bad = true
				break
		if bad:
			continue
		var s := rng.randf_range(0.7, 1.35)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.3), s))
		xfs.append(Transform3D(b, Vector3(p.x, 0.1, p.y)))
		cols.append(base.lightened(rng.randf_range(0.2, 0.45)).lerp(Color(0.55, 0.62, 0.22), rng.randf_range(0.0, 0.3)))
	if xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _tuft()
	mm.instance_count = xfs.size()
	for i in range(xfs.size()):
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "GrassTufts"
	mmi.multimesh = mm
	mmi.material_override = _grass_material()
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 120.0
	mmi.visibility_range_end_margin = 15.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	root.add_child(mmi)
