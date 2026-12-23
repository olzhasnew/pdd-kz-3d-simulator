class_name TrafficSignal3D
extends Node3D
# v8.10: настоящий светофор вместо одного цветного кубика.
# Три секции (красный сверху, жёлтый, зелёный снизу) с козырьками и щитом с белой каймой,
# табло с обратным отсчётом, вторая голова над полосой, дублёр за перекрёстком
# (его видно, когда стоишь у самой стоп-линии) и пешеходные светофоры с человечками.
# Узел стоит у стоп-линии справа от дороги; локальная +Z смотрит на подъезжающего водителя.

const COLORS := [Color(1.0, 0.03, 0.05), Color(1.0, 0.66, 0.02), Color(0.05, 1.0, 0.42)]
const DIM := [Color(0.17, 0.03, 0.03), Color(0.17, 0.11, 0.02), Color(0.02, 0.14, 0.07)]
# на телефоне перекрёстков в кадре много, а сигнал дальше 150 м всё равно не разобрать
static func vis_range() -> float:
	return 150.0 if GameSettings.graphics_quality == GameSettings.GraphicsQuality.LOW else 260.0

var _lit: Array[Node3D] = [null, null, null]
var _timers: Array[Label3D] = []
var _ped_red: Node3D
var _ped_green: Node3D
var _shown_secs := -1
var _shown_color := -1

static var _res := {}

# far_z — где стоит дублёр за перекрёстком (0 — без него); road_w — ширина дороги для пешеходных стоек (0 — без них)
static func create(parent: Node3D, pos: Vector3, yaw_deg: float, far_z: float, road_w: float) -> TrafficSignal3D:
	var s := TrafficSignal3D.new()
	s.name = "TrafficSignal"
	s.position = pos
	s.rotation_degrees.y = yaw_deg
	parent.add_child(s)
	s._build(far_z, road_w)
	s.set_signal([true, false, false], 0, 0, false)
	return s

# lights: [красный, жёлтый, зелёный]; secs — секунд до смены (0 — табло погашено); timer_color — индекс цвета табло
func set_signal(lights: Array, secs: int, timer_color: int, ped_go: bool, ped_dark: bool = false) -> void:
	for i in range(3):
		if _lit[i]:
			_lit[i].visible = lights[i]
	if _ped_green:
		_ped_green.visible = ped_go and not ped_dark
		_ped_red.visible = not ped_go
	# v8.11: цифры видно с 75 м; перерисовывать их каждую секунду у девяноста светофоров по всему городу — рывок кадра
	var player := PddManager.player_node as Node3D
	if player and is_instance_valid(player) and global_position.distance_to(player.global_position) > 110.0:
		return
	if secs != _shown_secs or timer_color != _shown_color:
		_shown_secs = secs
		_shown_color = timer_color
		for t in _timers:
			t.text = str(secs) if secs > 0 else ""
			t.modulate = COLORS[timer_color]

func _build(far_z: float, road_w: float) -> void:
	var fixed := Node3D.new()
	add_child(fixed)
	for i in range(3):
		_lit[i] = Node3D.new()
		add_child(_lit[i])
	var steel := _mat(Color(0.42, 0.45, 0.48), 0.45, 0.5)
	# Стойка с вылетом над полосами
	_cyl(fixed, Vector3(0, 3.05, 0), 0.075, 0.12, 6.1, steel)
	_cyl(fixed, Vector3(0, 0.18, 0), 0.19, 0.22, 0.36, steel)
	_box(fixed, Vector3(0.0, 1.15, 0.14), Vector3(0.26, 0.42, 0.12), _mat(Color(0.62, 0.64, 0.66), 0.5))
	_box(fixed, Vector3(-2.45, 5.95, 0), Vector3(4.9, 0.11, 0.11), steel)
	var brace := _box(fixed, Vector3(-0.75, 5.55, 0), Vector3(1.7, 0.07, 0.07), steel)
	brace.rotation_degrees.z = -28.0
	_head(fixed, Vector3(-0.42, 3.15, 0.05), 1.0, true)
	_box(fixed, Vector3(-0.16, 3.15, -0.06), Vector3(0.34, 0.07, 0.07), steel)
	_head(fixed, Vector3(-4.2, 5.75, 0.12), 1.15, true)
	if far_z != 0.0:
		_cyl(fixed, Vector3(0, 2.0, far_z), 0.07, 0.10, 4.0, steel)
		_cyl(fixed, Vector3(0, 0.16, far_z), 0.17, 0.20, 0.32, steel)
		_head(fixed, Vector3(-0.42, 3.3, far_z + 0.05), 1.1, true)
		_box(fixed, Vector3(-0.16, 3.3, far_z - 0.06), Vector3(0.34, 0.07, 0.07), steel)
	if road_w > 0.0:
		_ped_red = Node3D.new()
		add_child(_ped_red)
		_ped_green = Node3D.new()
		add_child(_ped_green)
		var z := -4.05
		_ped_post(fixed, Vector3(0.0, 0, z), -90.0, steel)
		_ped_post(fixed, Vector3(-road_w - 2.6, 0, z), 90.0, steel)
	StaticMeshMerger.merge_direct(fixed, vis_range())
	for n in _lit + [_ped_red, _ped_green]:
		if n:
			StaticMeshMerger.merge_direct(n, vis_range())
			for c in n.get_children():
				(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _head(fixed: Node3D, c: Vector3, k: float, with_timer: bool) -> void:
	var black := _mat(Color(0.035, 0.038, 0.042), 0.6)
	var white := _mat(Color(0.94, 0.95, 0.96), 0.5)
	# Щит: белая кайма и чёрное поле — светофор читается на фоне неба, домов и деревьев
	_box(fixed, c + Vector3(0, 0, -0.045) * k, Vector3(0.74, 1.46, 0.02) * k, white)
	_box(fixed, c + Vector3(0, 0, -0.062) * k, Vector3(0.74, 1.46, 0.016) * k, _mat(Color(0.20, 0.21, 0.23), 0.7))
	_box(fixed, c + Vector3(0, 0, -0.03) * k, Vector3(0.66, 1.38, 0.025) * k, black)
	_box(fixed, c + Vector3(0, 0, 0.05) * k, Vector3(0.42, 1.22, 0.16) * k, black)
	for i in range(3):
		var lc := c + Vector3(0, 0.39 - 0.39 * i, 0.14) * k
		_disc(fixed, lc, 0.158 * k, _mat(DIM[i], 0.25))
		var vis := MeshInstance3D.new()
		vis.mesh = _visor_mesh()
		vis.position = lc
		vis.scale = Vector3.ONE * k
		fixed.add_child(vis)
		_disc(_lit[i], lc + Vector3(0, 0, 0.012), 0.158 * k, _glow(COLORS[i]))
		var halo := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 0.95 * k
		q.material = _halo(i)
		halo.mesh = q
		halo.position = lc + Vector3(0, 0, 0.24 * k)
		_lit[i].add_child(halo)
	if with_timer:
		var tc := c + Vector3(0, 0.95, 0.0) * k
		_box(fixed, tc, Vector3(0.52, 0.42, 0.10) * k, black)
		var l := Label3D.new()
		l.font_size = 96
		l.pixel_size = 0.0036 * k
		l.outline_size = 0
		l.position = tc + Vector3(0, 0, 0.056) * k
		l.double_sided = false
		l.visibility_range_end = 75.0
		add_child(l)
		_timers.append(l)

func _ped_post(fixed: Node3D, p: Vector3, yaw: float, steel: Material) -> void:
	_cyl(fixed, p + Vector3(0, 1.45, 0), 0.05, 0.06, 2.9, steel)
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var black := _mat(Color(0.035, 0.038, 0.042), 0.6)
	var hc := p + Vector3(0, 2.5, 0) + b * Vector3(0, 0, 0.14)
	var bx := _box(fixed, hc, Vector3(0.36, 0.72, 0.16), black)
	bx.basis = b
	for i in range(2):
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.31, 0.31)
		qm.material = _man_mat(i == 1)
		q.mesh = qm
		q.basis = b
		q.position = hc + b * Vector3(0, 0.17 - 0.34 * i, 0.085)
		(_ped_green if i == 1 else _ped_red).add_child(q)
		var roof := _box(fixed, hc + b * Vector3(0, 0.345 - 0.34 * i, 0.13), Vector3(0.36, 0.02, 0.12), black)
		roof.basis = b

# --- материалы и сетки (общие для всех светофоров) ---
static func _mat(c: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

static func _glow(c: Color) -> StandardMaterial3D:
	var key := "g" + c.to_html()
	if not _res.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.4
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 2.0 if GameSettings.is_dark_time() else 1.1
		m.disable_fog = true
		_res[key] = m
	(_res[key] as StandardMaterial3D).emission_energy_multiplier = 2.0 if GameSettings.is_dark_time() else 1.1
	return _res[key]

static func _halo(i: int) -> StandardMaterial3D:
	var key := "h%d" % i
	if not _res.has(key):
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.75))
		g.set_color(1, Color(1, 1, 1, 0.0))
		g.add_point(0.35, Color(1, 1, 1, 0.22))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_texture = t
		m.disable_fog = true
		m.disable_receive_shadows = true
		_res[key] = m
	var c: Color = COLORS[i]
	c.a = 0.75 if GameSettings.is_dark_time() else 0.4
	(_res[key] as StandardMaterial3D).albedo_color = c
	return _res[key]

const MAN_STAND := "<circle cx='32' cy='11' r='6'/><path d='M22 20h20v20h-4v18h-5V42h-2v16h-5V40h-4z'/>"
const MAN_WALK := "<circle cx='34' cy='10' r='6'/><path d='M28 18l10 1 4 9 8 4-2 4-10-5-2-5-2 9 7 9 3 14h-6l-3-12-7-8-3 9-9 11-4-4 8-10 4-20-5 3-3 8-4-2 4-10z'/>"

static func _man_mat(go: bool) -> StandardMaterial3D:
	var key := "man%s" % go
	if not _res.has(key):
		var col: Color = COLORS[2] if go else COLORS[0]
		var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='64' height='64'><rect width='64' height='64' fill='#0a0a0b'/><g fill='#%s'>%s</g></svg>" % [col.to_html(false), MAN_WALK if go else MAN_STAND]
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_texture = RoadSignFactory.svg_texture(svg, 2.0)
		_res[key] = m
	return _res[key]

static func _visor_mesh() -> ArrayMesh:
	if _res.has("visor"):
		return _res["visor"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := 0.178
	var n := 10
	for i in range(n):
		var a0 := lerpf(-0.12, PI + 0.12, float(i) / n)
		var a1 := lerpf(-0.12, PI + 0.12, float(i + 1) / n)
		# сверху козырёк длиннее, к бокам короче
		var l0 := 0.10 + 0.13 * maxf(0.0, sin(a0))
		var l1 := 0.10 + 0.13 * maxf(0.0, sin(a1))
		var p0 := Vector3(cos(a0) * r, sin(a0) * r, -0.02)
		var p1 := Vector3(cos(a1) * r, sin(a1) * r, -0.02)
		var q0 := Vector3(p0.x, p0.y, l0)
		var q1 := Vector3(p1.x, p1.y, l1)
		for v in [p0, q1, q0, p0, p1, q1]:
			st.set_normal(Vector3(v.x, v.y, 0).normalized())
			st.add_vertex(v)
	var m := _mat(Color(0.03, 0.032, 0.036), 0.7)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	_res["visor"] = st.commit()
	return _res["visor"]

static func _disc(parent: Node3D, pos: Vector3, r: float, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.02
	cm.radial_segments = 20
	cm.rings = 1
	cm.cap_bottom = false
	cm.material = m
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees.x = 90.0
	parent.add_child(mi)

static func _cyl(parent: Node3D, pos: Vector3, rt: float, rb: float, h: float, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rt
	cm.bottom_radius = rb
	cm.height = h
	cm.radial_segments = 10
	cm.rings = 1
	cm.material = m
	mi.mesh = cm
	mi.position = pos
	parent.add_child(mi)

static func _box(parent: Node3D, pos: Vector3, sz: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	bm.material = m
	mi.mesh = bm
	mi.position = pos
	parent.add_child(mi)
	return mi
