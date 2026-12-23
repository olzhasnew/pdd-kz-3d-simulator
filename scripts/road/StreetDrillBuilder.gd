class_name StreetDrillBuilder
extends RefCounted
# v8.12: ставит на участок улицы дорожную ситуацию для проверки из CityMap.NS_DRILLS / EW_DRILLS.
# half_main и half_back — половины улицы: движение к локальной −Z, правая полоса на +X.

const Sign := RoadSignFactory.SignType
const SIGN_Z := 28.0     # знаки ситуации — в начале участка
const OBSTACLE_Z := -2.0
const BUMP_Z := 6.0

# Возвращает «зебру» между перекрёстками, если она есть
static func build(half_main: Node3D, half_back: Node3D, drill: String, road_w: float) -> CrosswalkTrigger:
	var edge := road_w * 0.5 + 0.95
	var right_lane := road_w * 0.375
	match drill:
		"crossing":
			var z := CityMap.MID_CROSSING_Z
			var cw := RoadTileGenerator._create_crosswalk(half_main, Vector3(0.0, 0.018, z), road_w, false)
			StreetDetailFactory._tactile(half_main, road_w, z)
			RoadSignFactory.spawn_sign(half_main, Vector3(edge, 0.0, z + 1.9), Sign.CROSSWALK_5_19)
			RoadSignFactory.spawn_sign(half_back, Vector3(edge, 0.0, -z + 1.9), Sign.CROSSWALK_5_19)
			return cw
		"school":
			for half in [half_main, half_back]:
				RoadSignFactory.spawn_sign(half, Vector3(edge, 0.0, SIGN_Z), Sign.CHILDREN_1_21)
			RoadHazardFactory.spawn_speed_bump(half_main, Vector3(0.0, 0.0, BUMP_Z), road_w)
		"no_stopping":
			for half in [half_main, half_back]:
				RoadSignFactory.spawn_sign(half, Vector3(edge, 0.0, SIGN_Z), Sign.NO_STOPPING_3_27)
		"obstacle":
			# в одну сторону — ремонт дороги, в другую — заглохшая машина
			RoadHazardFactory.spawn_roadworks_zone(half_main, Vector3(right_lane, 0.0, OBSTACLE_Z))
			RoadHazardFactory.spawn_broken_car(half_back, Vector3(right_lane, 0.0, OBSTACLE_Z))
	return null
