extends SceneTree
# Большая карта: дорожный граф связан, машины сами проезжают перекрёстки и не прыгают на глазах,
# по каждой улице можно ехать в обе стороны, а езда по встречной по-прежнему нарушение.
#   godot --headless --path . -s res://tests/city_test.gd

const SIM_S := 60.0

var scn: Node
var car
var fails := 0
var t := 0.0
var phase := 0
var last_pos := {}
var still := {}
var passed := {}      # бот → сколько перекрёстков проехал
var last_lane := {}
var jumps := 0
var codes := []
var worst_still := 0.0

func _fail(msg: String) -> void:
	fails += 1
	printerr("FAIL ", msg)

func _initialize() -> void:
	var gs := root.get_node("GameSettings")
	gs.current_mode = gs.GameMode.FREE_DRIVE
	seed(7)
	scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
	car = scn.get_node("PlayerCar")

func _lanes() -> Array:
	var out: Array = []
	for l in scn.find_children("*", "Path3D", true, false):
		if "lane_id" in l and not l.has_meta("link") and l.lane_id.begins_with("Road_"):
			out.append(l)
	return out

func _check_graph() -> void:
	var lanes := _lanes()
	var want := CityMap.segments().size() * 4
	if lanes.size() != want:
		_fail("lanes %d, expected %d" % [lanes.size(), want])
	for start in [lanes[0], lanes[lanes.size() / 2]]:
		var seen := {start: true}
		var queue: Array = [start]
		while not queue.is_empty():
			for n in queue.pop_back().next_lanes + []:
				if not seen.has(n):
					seen[n] = true
					queue.append(n)
				for p in n.parallel_lanes:
					if not seen.has(p):
						seen[p] = true
						queue.append(p)
		for l in lanes:
			if not seen.has(l):
				_fail("unreachable lane %s from %s" % [l.lane_id, start.lane_id])
	for l in lanes:
		if l.next_lanes.is_empty():
			_fail("dead end %s" % l.lane_id)
	print("graph: %d lanes" % lanes.size())

func _put(pos: Vector3, yaw: float, speed: float) -> void:
	car.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), pos)
	car.linear_velocity = car.global_transform.basis.z * speed
	car.angular_velocity = Vector3.ZERO

func _physics_process(delta: float) -> bool:
	t += delta
	match phase:
		0:
			if t > 0.3:
				_check_graph()
				root.get_node("PddManager").violation_recorded.connect(func(code, _a, _b, _c, _d): codes.append(code))
				phase = 1
				t = 0.0
		1:
			_watch_bots(delta)
			if t > SIM_S:
				var through := 0
				for b in passed:
					if passed[b] > 0: through += 1
				print("bots=%d crossed a junction=%d jumps=%d longest stop=%.0f s" % [last_pos.size(), through, jumps, worst_still])
				if jumps > 0: _fail("bots jump in view")
				if through < last_pos.size() * 0.6: _fail("too few bots get through junctions")
				if worst_still > 48.0: _fail("a bot is stuck")
				phase = 2
				t = 0.0
				codes.clear()
				# на юг по пр. Сейфуллина: правая половина для едущего на юг — западная
				_put(Vector3(-190.0 - 1.875, 0.5, -80.0), 0.0, 11.0)
		2:
			car.linear_velocity = Vector3(0, car.linear_velocity.y, 11.0)
			if t > 3.5:
				if "ONCOMING_LANE" in codes: _fail("southbound lane counts as oncoming")
				phase = 3
				t = 0.0
				codes.clear()
				_put(Vector3(-190.0 + 1.875, 0.5, -80.0), 0.0, 11.0)
		3:
			car.linear_velocity = Vector3(0, car.linear_velocity.y, 11.0)
			if t > 3.5:
				if not "ONCOMING_LANE" in codes: _fail("wrong-way driving is not reported: %s" % [codes])
				print("city_test: %s (%d failures)" % ["OK" if fails == 0 else "FAILED", fails])
				quit(1 if fails > 0 else 0)
				return true
	return false

func _watch_bots(delta: float) -> void:
	for b in get_nodes_in_group("city_bots"):
		var p: Vector3 = b.global_position
		if last_pos.has(b):
			var step: float = p.distance_to(last_pos[b])
			if step > 2.5 and p.distance_to(car.global_position) < 60.0:
				jumps += 1
				print("jump %.1f m: %s at %s" % [step, b.name, p])
			still[b] = still[b] + delta if step < 0.01 else 0.0
			worst_still = maxf(worst_still, still[b])
			if b.get_parent() != last_lane[b]:
				if b.get_parent().has_meta("link"):
					passed[b] = passed.get(b, 0) + 1
				last_lane[b] = b.get_parent()
		else:
			still[b] = 0.0
			last_lane[b] = b.get_parent()
		last_pos[b] = p
