class_name LanePath
extends Path3D

enum LaneType {
	REGULAR,
	BUS_LANE,
	ONCOMING,
	ROUNDABOUT
}

enum TurnDirection {
	STRAIGHT = 1,
	LEFT = 2,
	RIGHT = 4,
	U_TURN = 8,
	PULL_OVER = 16
}

@export var lane_id: String = "lane_01"
@export var street_name: String = "пр. Абая"
@export var lane_type: LaneType = LaneType.REGULAR
@export var speed_limit_kmh: float = 60.0
@export_flags("Straight:1", "Left:2", "Right:4", "U-Turn:8", "PullOver:16") var allowed_turns: int = 1
@export var bus_lane_active_always: bool = false
@export var is_rightmost_curb_lane: bool = false
@export var next_lanes: Array[LanePath] = []
@export var parallel_lanes: Array[LanePath] = []

func is_bus_lane_restricted_now() -> bool:
	if lane_type != LaneType.BUS_LANE:
		return false
	return bus_lane_active_always or GameSettings.is_rush_hour_bus_lane

func is_turn_allowed(direction: TurnDirection) -> bool:
	return (allowed_turns & direction) != 0

func get_lane_direction_at(world_pos: Vector3) -> Vector3:
	if not curve or curve.get_baked_length() < 0.1:
		return Vector3.FORWARD
	var local_pos := to_local(world_pos)
	var offset := curve.get_closest_offset(local_pos)
	var length := curve.get_baked_length()
	var a := clampf(offset, 0.0, maxf(0.0, length - 0.5))
	var b := minf(a + 0.5, length)
	var p1 := curve.sample_baked(a)
	var p2 := curve.sample_baked(b)
	return (to_global(p2) - to_global(p1)).normalized()

# --- v8.11: проезд перекрёстков -----------------------------------------------------------
# Раньше машина трафика в конце полосы «перепрыгивала» на 15 м в начало следующей.
# Теперь между полосами есть соединительная кривая: прямо, плавный поворот или дуга по кольцу.
var next_is_left: Dictionary = {} # полоса → true, если это левый поворот
var end_node_center: Vector3 = Vector3.INF # центр перекрёстка, куда приводит полоса
var end_is_roundabout: bool = false
var end_must_yield: bool = false # второстепенная дорога под знаком STOP или «Уступите дорогу»
var end_full_stop: bool = false # знак STOP: сначала полная остановка
var end_equal: bool = false # равнозначные дороги: уступить тому, кто справа
var _links: Dictionary = {}

# {path, exit_at, enter_at}: свернуть с полосы на exit_at метров, выехать на следующую на enter_at метров
func link_to(next: LanePath) -> Dictionary:
	if _links.has(next):
		return _links[next]
	var len_a := curve.get_baked_length()
	var da := (to_global(curve.sample_baked(len_a)) - to_global(curve.sample_baked(len_a - 1.0))).normalized()
	var db := (next.to_global(next.curve.sample_baked(1.0)) - next.to_global(next.curve.sample_baked(0.0))).normalized()
	var turn := da.cross(db).y
	var circle := end_is_roundabout and turn > -0.5 and to_global(curve.sample_baked(len_a)).distance_to(end_node_center) < 8.6
	# правый поворот тесный: начинаем его чуть раньше конца полосы
	var trim := 2.6 if turn < -0.5 else 0.0
	var p0 := to_global(curve.sample_baked(len_a - trim))
	var p1 := next.to_global(next.curve.sample_baked(trim))
	var c := Curve3D.new()
	if circle:
		_ring_curve(c, p0, da, p1, db)
	else:
		var k := p0.distance_to(p1) * (0.39 if absf(turn) > 0.5 else 0.33)
		c.add_point(p0, Vector3.ZERO, da * k)
		c.add_point(p1, -db * k, Vector3.ZERO)
	var link := LanePath.new()
	link.name = "Link"
	link.top_level = true
	link.lane_id = lane_id + "_link"
	link.street_name = street_name
	link.speed_limit_kmh = minf(speed_limit_kmh, 24.0 if absf(turn) > 0.5 or circle else 60.0)
	link.curve = c
	link.set_meta("link", true)
	link.next_lanes = [next]
	add_child(link)
	link.global_transform = Transform3D.IDENTITY
	_links[next] = {"path": link, "exit_at": len_a - trim, "enter_at": trim}
	return _links[next]

# Движение по кольцу — против часовой стрелки вокруг островка
func _ring_curve(c: Curve3D, p0: Vector3, da: Vector3, p1: Vector3, db: Vector3) -> void:
	const R := 5.7
	var y := Vector3(0, p0.y, 0)
	var o := Vector3(end_node_center.x, 0, end_node_center.z)
	var a0 := atan2(p0.z - o.z, p0.x - o.x)
	var a1 := atan2(p1.z - o.z, p1.x - o.x)
	# на плане X вправо, Z вниз: против часовой стрелки — это убывание угла
	while a1 > a0 - 0.2:
		a1 -= TAU
	a0 -= 0.45
	a1 += 0.45
	c.add_point(p0, Vector3.ZERO, da * 2.0)
	var n := maxi(1, int(ceil((a0 - a1) / 0.5)))
	for i in range(n + 1):
		var a := lerpf(a0, a1, float(i) / n)
		var t := Vector3(sin(a), 0, -cos(a)) * R * 0.5 * 0.33
		c.add_point(o + y + Vector3(cos(a), 0, sin(a)) * R, -t, t)
	c.add_point(p1, -db * 2.0, Vector3.ZERO)
