class_name PedestrianWalker
extends CharacterBody3D
# v8.5: пешеход живёт по сценарию, а не ходит туда-сюда без конца.
# У перехода: ждёт, пока безопасно → переходит → уходит по тротуару → «заходит» в магазин/подъезд
# (пропадает на 15–40 с) → выходит → возвращается к переходу → снова ждёт и переходит.
# Прогулочный маршрут: идёт по тротуару до конца квартала, заходит в здание, позже выходит обратно.
# Машину он не толкает: стоящую машину обходит вокруг, перед едущей останавливается и ждёт.

@export var point_a: Vector3
@export var point_b: Vector3
@export var walk_speed: float = 1.4
@export var crosswalk: CrosswalkTrigger
@export var archetype_name: String = "Прохожий"
@export var is_blind: bool = false
@export var is_wheeled: bool = false
@export var is_quadruped: bool = false

var left_leg: Node3D
var right_leg: Node3D
var left_knee: Node3D
var right_knee: Node3D
var left_arm: Node3D
var right_arm: Node3D
var body_root: Node3D
var companion_legs: Array[Node3D] = []
var dog_tail: Node3D

enum Phase { WAIT_AT_CURB, CROSSING, PAUSE_AFTER_CROSS, LEAVING, INDOORS, RETURNING, STROLL }

var phase: Phase = Phase.WAIT_AT_CURB
var _path: Array[Vector3] = []
var _timer: float = 0.0
var _on_a_side: bool = true
var _walk_cycle: float = 0.0
var _look_t: float = 0.0
var _rng := RandomNumberGenerator.new()
var _col: CollisionShape3D

func _ready() -> void:
	add_to_group("pedestrians")
	_rng.seed = int(absf(point_a.x * 131.0 + point_a.z * 71.0 + point_b.x * 17.0)) + 7
	for c in get_children():
		if c is CollisionShape3D:
			_col = c
	begin()

# v8.11: начать маршрут заново (CityLife переносит далёких пешеходов на улицы рядом с игроком)
func assign(a: Vector3, b: Vector3, cw: CrosswalkTrigger) -> void:
	held = false
	if crosswalk:
		crosswalk._on_body_exited(self)
	point_a = a
	point_b = b
	crosswalk = cw
	_path.clear()
	begin()

# v8.12: проверка «Пешеходный переход». Человек ждёт у края, пока ученик не выедет на улицу,
# и выходит, когда до него ещё достаточно далеко, чтобы спокойно остановиться.
var held := false

func wait_for_player(at_a: bool) -> void:
	_on_a_side = at_a
	_path.clear()
	_set_present(true)
	global_position = _curb(at_a)
	look_at(global_position + _across() * (1.0 if at_a else -1.0), Vector3.UP)
	phase = Phase.WAIT_AT_CURB
	_look_t = 0.0
	held = true

func cross_now() -> void:
	held = false
	if phase != Phase.WAIT_AT_CURB:
		return
	phase = Phase.CROSSING
	_path = [_curb(not _on_a_side)]
	_on_a_side = not _on_a_side

func begin() -> void:
	global_position = point_a
	_on_a_side = true
	_set_present(true)
	if crosswalk:
		# разносим по времени: не все выходят к переходу одновременно
		phase = Phase.INDOORS
		_timer = _rng.randf_range(0.5, 10.0)
		global_position = _curb(true)
	else:
		_start_stroll()

# --- геометрия маршрута -----------------------------------------------------------
func _across() -> Vector3:
	var d := point_b - point_a
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else Vector3.FORWARD

func _curb(at_a: bool) -> Vector3:
	return point_a if at_a else point_b

func _sidewalk(at_a: bool) -> Vector3:
	# шаг от перехода на тротуар (дальше арыка и деревьев)
	var outward := -_across() if at_a else _across()
	return _curb(at_a) + outward * 3.0

func _shop(at_a: bool) -> Vector3:
	var along := Vector3.UP.cross(_across()).normalized()
	var sgn := 1.0 if _rng.randf() < 0.5 else -1.0
	return _sidewalk(at_a) + along * sgn * _rng.randf_range(10.0, 16.0)

func _set_present(on: bool) -> void:
	visible = on
	if _col:
		_col.disabled = not on

func _start_stroll() -> void:
	phase = Phase.STROLL
	_path = [point_b if _on_a_side else point_a]
	_on_a_side = not _on_a_side

# --- кадр --------------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	if PddManager.is_paused_for_quiz or PddManager.is_in_replay:
		return
	match phase:
		Phase.INDOORS:
			_timer -= delta
			if _timer <= 0.0:
				_set_present(true)
				if crosswalk:
					phase = Phase.RETURNING
					_path = [_sidewalk(_on_a_side), _curb(_on_a_side)]
				else:
					_start_stroll()
		Phase.WAIT_AT_CURB:
			_animate_idle(delta)
			_look_both_ways(delta)
			if _can_start_crossing():
				phase = Phase.CROSSING
				_path = [_curb(not _on_a_side)]
				_on_a_side = not _on_a_side
		Phase.PAUSE_AFTER_CROSS:
			_animate_idle(delta)
			_timer -= delta
			if _timer <= 0.0:
				phase = Phase.LEAVING
				_path = [_sidewalk(_on_a_side), _shop(_on_a_side)]
		_:
			_walk(delta)

# v8.11: когда две машины стоят почти вплотную, обходы вокруг каждой сменяли друг друга каждый кадр
# и пешеход замирал на дороге. Простоял 3 секунды — проходит в щель прямо поперёк улицы.
var _stuck_t := 0.0
var _squeeze_t := 0.0
var _stuck_at := Vector3.INF

func _check_stuck(delta: float) -> void:
	_squeeze_t -= delta
	if phase != Phase.CROSSING:
		_stuck_t = 0.0
		return
	if global_position.distance_to(_stuck_at) > 0.3:
		_stuck_at = global_position
		_stuck_t = 0.0
		return
	_stuck_t += delta
	if _stuck_t > 3.0:
		_stuck_t = 0.0
		_squeeze_t = 8.0
		var goal := _curb(_on_a_side)
		var dir := _across() * (-1.0 if _on_a_side else 1.0)
		_path = [global_position + dir * maxf((goal - global_position).dot(dir), 0.0), goal]

func _walk(delta: float) -> void:
	_check_stuck(delta)
	if _path.is_empty():
		_arrived()
		return
	var target := _path[0]
	var diff := target - global_position
	diff.y = 0.0
	if diff.length() < 0.3:
		_path.remove_at(0)
		if _path.is_empty():
			_arrived()
		return
	var dir := diff.normalized()
	var next := global_position + dir * walk_speed * delta
	var blocker := _blocking_vehicle(next)
	if blocker == null:
		blocker = _vehicle_on_segment(global_position, target)
		if blocker != null and _car_speed(blocker) < 1.0 and _squeeze_t <= 0.0:
			_plan_detour(blocker)
			return
		blocker = null
	if blocker != null:
		if _car_speed(blocker) < 1.0:
			_plan_detour(blocker)
		else:
			_animate_idle(delta)
		return
	global_position = next
	look_at(global_position + dir, Vector3.UP)
	_animate_walk(delta)

func _arrived() -> void:
	match phase:
		Phase.CROSSING:
			phase = Phase.PAUSE_AFTER_CROSS
			_timer = _rng.randf_range(0.3, 1.2)
		Phase.LEAVING, Phase.STROLL:
			# зашёл в магазин / подъезд
			_set_present(false)
			phase = Phase.INDOORS
			_timer = _rng.randf_range(15.0, 40.0)
		Phase.RETURNING:
			phase = Phase.WAIT_AT_CURB
			_look_t = 0.0

# --- безопасность -------------------------------------------------------------------
func _vehicles() -> Array:
	var list: Array = get_tree().get_nodes_in_group("traffic")
	list.append_array(get_tree().get_nodes_in_group("player_car"))
	return list

# Пешеход не «бульдозер»: в кузов машины он не заходит
const CAR_HALF_W := 1.5
const CAR_HALF_L := 2.8
const DETOUR_X := 2.1
const DETOUR_Z := 3.5

func _vehicle_blocks(next_pos: Vector3) -> bool:
	return _blocking_vehicle(next_pos) != null

func _blocking_vehicle(next_pos: Vector3) -> Node3D:
	for v in _vehicles():
		var car := v as Node3D
		if car == null or not is_instance_valid(car) or car is TrafficCarAI:
			continue
		var inv := car.global_transform.affine_inverse()
		var l := inv * next_pos
		var tight := 0.45 if _squeeze_t > 0.0 else 0.0
		if absf(l.x) < CAR_HALF_W - tight and absf(l.z) < CAR_HALF_L - tight and l.y > -1.5 and l.y < 2.5:
			var c := inv * global_position
			if absf(c.x) < CAR_HALF_W and absf(c.z) < CAR_HALF_L:
				continue  # машина сама наехала на место пешехода — даём ему выйти
			return car
	return null

# Стоит ли машина на ближайших метрах пути
func _vehicle_on_segment(from: Vector3, to: Vector3) -> Node3D:
	var seg := to - from
	seg.y = 0.0
	var len := minf(seg.length(), 6.0)
	if len < 0.5:
		return null
	var dir := seg.normalized()
	for v in _vehicles():
		var car := v as Node3D
		if car == null or not is_instance_valid(car) or car is TrafficCarAI:
			continue
		if car.global_position.distance_to(from) > 10.0:
			continue
		var inv := car.global_transform.affine_inverse()
		var d := 0.5
		while d <= len:
			var l := inv * (from + dir * d)
			if absf(l.x) < CAR_HALF_W + 0.3 and absf(l.z) < CAR_HALF_L + 0.3 and l.y > -1.5 and l.y < 2.5:
				return car
			d += 0.5
	return null

func _car_speed(car: Node3D) -> float:
	if car is RigidBody3D:
		return (car as RigidBody3D).linear_velocity.length()
	var n: Node = car
	while n != null:
		if n is TrafficCarAI:
			return absf(float(n.get("_current_speed_ms")))
		n = n.get_parent()
	return 0.0

# Обход стоящей машины по углам её габарита с запасом: пешеход проходит мимо, а не толкает.
# false — обход уже в пути, новых точек нет
func _plan_detour(car: Node3D) -> bool:
	if _path.is_empty():
		return false
	var xf := car.global_transform
	var inv := xf.affine_inverse()
	var p := inv * global_position
	var t := inv * _path[0]
	var corners := [Vector2(-DETOUR_X, -DETOUR_Z), Vector2(DETOUR_X, -DETOUR_Z), Vector2(DETOUR_X, DETOUR_Z), Vector2(-DETOUR_X, DETOUR_Z)]
	var pi := _nearest_corner(corners, Vector2(p.x, p.z))
	var ti := _nearest_corner(corners, Vector2(t.x, t.z))
	var route: Array[int] = [pi]
	if pi != ti:
		var cw: Array[int] = [pi]
		var ccw: Array[int] = [pi]
		var i := pi
		while i != ti:
			i = (i + 1) % 4
			cw.append(i)
		i = pi
		while i != ti:
			i = (i + 3) % 4
			ccw.append(i)
		route = cw if cw.size() <= ccw.size() else ccw
	var y := global_position.y
	var pts: Array[Vector3] = []
	for ci in route:
		var c: Vector2 = corners[ci]
		var w := xf * Vector3(c.x, p.y, c.y)
		w.y = y
		pts.append(w)
	# Не вставляем повторно тот же обход
	for q in pts:
		if _path[0].distance_to(q) < 0.5:
			return false
	for k in range(pts.size() - 1, -1, -1):
		_path.insert(0, pts[k])
	return true

func _nearest_corner(corners: Array, v: Vector2) -> int:
	var best := 0
	var bd := INF
	for i in range(corners.size()):
		var d: float = (corners[i] as Vector2).distance_squared_to(v)
		if d < bd:
			bd = d
			best = i
	return best

# Выходит на переход, только если никто не мчится прямо на него
func _can_start_crossing() -> bool:
	if held:
		return false
	if crosswalk and crosswalk.is_regulated_by_traffic_light and not crosswalk.pedestrian_light_is_green and not is_blind:
		return false
	if crosswalk and crosswalk.is_regulated_by_traffic_light and not is_blind:
		# не выходит под конец своего зелёного: сначала прикидывает, успеет ли
		var need := minf(point_a.distance_to(point_b) / maxf(walk_speed, 0.1), 13.0)
		if crosswalk.seconds_to_cars_green < need:
			return false
	if _look_t < 1.2:
		return false # сначала посмотрел налево-направо
	for v in _vehicles():
		var car := v as Node3D
		if car == null or not is_instance_valid(car):
			continue
		var to_me := global_position - car.global_position
		to_me.y = 0.0
		var dist := to_me.length()
		if dist > 35.0:
			continue
		var vel := Vector3.ZERO
		if car is RigidBody3D:
			vel = (car as RigidBody3D).linear_velocity
		elif car is TrafficCarAI:
			vel = -car.global_transform.basis.z * float(car.get("_current_speed_ms"))
		else:
			continue
		vel.y = 0.0
		var speed := vel.length()
		if dist < 6.0 and speed > 0.3:
			return false
		if speed > 1.5 and vel.normalized().dot(to_me.normalized()) > 0.35 and dist / speed < 5.0:
			return false
	return true

func _look_both_ways(delta: float) -> void:
	_look_t += delta
	if body_root:
		body_root.rotation.y = sin(_look_t * 1.8) * 0.55

# --- анимация --------------------------------------------------------------------------
func _animate_walk(delta: float) -> void:
	if body_root:
		body_root.rotation.y = move_toward(body_root.rotation.y, 0.0, 3.0 * delta)
	_walk_cycle += delta * walk_speed * (7.5 if is_quadruped else 5.2)
	var swing := sin(_walk_cycle) * 0.5
	if body_root and not is_wheeled and not is_quadruped:
		body_root.position.y = absf(sin(_walk_cycle)) * 0.03

	if not is_wheeled:
		if left_leg: left_leg.rotation.x = swing
		if right_leg: right_leg.rotation.x = -swing
		# колено сгибается, пока нога переносится вперёд
		if left_knee: left_knee.rotation.x = -maxf(0.0, cos(_walk_cycle)) * 0.75 - 0.05
		if right_knee: right_knee.rotation.x = -maxf(0.0, -cos(_walk_cycle)) * 0.75 - 0.05
		if left_arm: left_arm.rotation.x = -swing * 0.7
		if right_arm: right_arm.rotation.x = swing * 0.7

	for i in range(companion_legs.size()):
		var cl := companion_legs[i]
		if cl:
			cl.rotation.x = swing if (i % 2 == 0) else -swing

	if dog_tail:
		dog_tail.rotation.z = sin(_walk_cycle * 1.8) * 0.45

func _animate_idle(delta: float) -> void:
	if left_leg: left_leg.rotation.x = move_toward(left_leg.rotation.x, 0.0, 4.0 * delta)
	if right_leg: right_leg.rotation.x = move_toward(right_leg.rotation.x, 0.0, 4.0 * delta)
	if left_knee: left_knee.rotation.x = move_toward(left_knee.rotation.x, 0.0, 4.0 * delta)
	if right_knee: right_knee.rotation.x = move_toward(right_knee.rotation.x, 0.0, 4.0 * delta)
	if left_arm: left_arm.rotation.x = move_toward(left_arm.rotation.x, 0.0, 4.0 * delta)
	if right_arm: right_arm.rotation.x = move_toward(right_arm.rotation.x, 0.0, 4.0 * delta)
	if body_root and not is_wheeled and not is_quadruped:
		body_root.position.y = move_toward(body_root.position.y, 0.0, delta)
	if dog_tail:
		dog_tail.rotation.z = sin(Time.get_ticks_msec() * 0.01) * 0.35
