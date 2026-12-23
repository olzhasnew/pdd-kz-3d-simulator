extends SceneTree
# Ученик стоит на прямой полосе (по центру и со смещением). Бот сзади: тормозит, сигналит, объезжает. Без касаний.
var scn
var car
var t := 0.0
var case_i := 0
var bot = null
var lanes := []
var min_gap := 99.0
var hits := 0
var bad := 0
var bypassed := false
const OFFSETS := [0.0, 0.9, -0.9, 0.0, 0.5]
const DYN := [true, true, true, false, false]
func _initialize() -> void:
	root.get_node("GameSettings").current_mode = 7
	scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
	car = scn.get_node("PlayerCar")
func _collect(n: Node) -> void:
	if n is Path3D and "lane_type" in n and n.curve and n.curve.get_baked_length() > 75.0 and int(n.lane_type) == 0 and not n.parallel_lanes.is_empty() and not String(n.name).contains("Railway"):
		lanes.append(n)
	for c in n.get_children(): _collect(c)
func _place() -> bool:
	if lanes.is_empty():
		_collect(scn)
		print("lanes: ", lanes.map(func(l): return l.name))
	var lane = lanes[case_i % lanes.size()]
	# убираем других ботов с этой полосы, берём любого бота и ставим его на 40 м
	for b in get_nodes_in_group("traffic"):
		if b is PathFollow3D and b.get_parent() == lane: b.progress = lane.curve.get_baked_length() - 1.0
	for b in get_nodes_in_group("traffic"):
		if b is PathFollow3D and not b.is_emergency and not b.get_meta("used", false):
			bot = b; break
	bot.set_meta("used", true)
	bot.reparent(lane, false); bot.progress = 6.0; bot.h_offset = 0.0; bot._current_speed_ms = 9.0
	var off := 46.0
	var p: Vector3 = lane.to_global(lane.curve.sample_baked(off))
	var p2: Vector3 = lane.to_global(lane.curve.sample_baked(off + 2.0))
	var fwd := (p2 - p).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var pos: Vector3 = p + right * OFFSETS[case_i] + Vector3.UP * 0.5
	car.global_transform = Transform3D(Basis.looking_at(-fwd, Vector3.UP), pos)
	car.linear_velocity = Vector3.ZERO; car.angular_velocity = Vector3.ZERO
	car.sleeping = false; car.handbrake_engaged = true
	min_gap = 99.0; hits = 0; bypassed = false
	root.get_node("GameSettings").enable_dynamic_overtaking = DYN[case_i]
	print("CASE %d dyn=%s offset=%.1f lane=%s len=%.0f type=%d" % [case_i, DYN[case_i], OFFSETS[case_i], lane.name, lane.curve.get_baked_length(), int(lane.lane_type)])
	return true
func _physics_process(d: float) -> bool:
	t += d
	if case_i == 0 and t < 1.0: return false
	if bot == null:
		if case_i >= OFFSETS.size():
			print("RESULT ", "OK" if bad == 0 else "FAILED %d" % bad); return true
		_place(); t = 1.0
		return false
	var rel: Vector3 = car.global_position - bot.global_position
	var f: Vector3 = -bot.global_transform.basis.z.normalized()
	var r: Vector3 = bot.global_transform.basis.x.normalized()
	var ahead := rel.dot(f)
	if absf(rel.dot(r)) < 1.9 and ahead > -1.0:
		min_gap = minf(min_gap, ahead - 4.6)
		if ahead < 4.4: hits += 1
	if bot._bypass_phase != 0 or bot._lc_state != 0: bypassed = true
	if int(t) != int(t - d) and int(t) % 2 == 0:
		print("   t=%.0f v=%.1f h=%.1f byp=%d lc=%d blocked=%.1f ahead=%.1f" % [t, bot._current_speed_ms, bot.h_offset, bot._bypass_phase, bot._lc_state, bot._blocked_by_player_time, ahead])
	if t > 20.0:
		var passed: bool = ahead < -3.0 or bot.get_parent() != lanes[case_i % lanes.size()]
		print("  min_gap=%.1f hit_frames=%d went_around=%s passed=%s" % [min_gap, hits, bypassed, passed])
		if hits > 0 or not bypassed: bad += 1
		case_i += 1; bot = null
	return false
