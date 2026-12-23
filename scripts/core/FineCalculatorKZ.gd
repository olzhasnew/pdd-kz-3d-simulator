class_name FineCalculatorKZ
extends RefCounted

# Официальный МРП в Республике Казахстан на 2026 год = 4 325 тенге (с 1 января 2027 = 4 693 тг)
const MRP_2026_KZT := 4325
const MRP_2027_KZT := 4693

static func get_active_mrp_kzt() -> int:
	var dt := Time.get_date_dict_from_system()
	return MRP_2027_KZT if int(dt.get("year", 2026)) >= 2027 else MRP_2026_KZT

static func get_fine_info(code: String) -> Dictionary:
	var mrp_val := get_active_mrp_kzt()
	var table := {
		"NO_SEATBELT":                {"koap": "ст. 593 ч.2 КоАП РК", "mrp": 5},
		"NO_HEADLIGHTS":              {"koap": "ст. 602 ч.1 КоАП РК", "mrp": 3},
		"NO_HEADLIGHTS_NIGHT":        {"koap": "ст. 602 ч.1 КоАП РК", "mrp": 3},
		"HIGH_BEAM_DAZZLE":           {"koap": "ст. 602 ч.1 КоАП РК", "mrp": 3},
		"ILLEGAL_HORN_IN_CITY":       {"koap": "ст. 602 ч.1 КоАП РК", "mrp": 3},
		"NO_WIPERS_IN_RAIN":          {"koap": "ст. 590 ч.5 КоАП РК", "mrp": 5},
		"MISUSE_HAZARD_LIGHTS":       {"koap": "ст. 602 ч.1 КоАП РК", "mrp": 3},
		"NO_BLINKER_LANE_CHANGE":     {"koap": "ст. 595 ч.1 КоАП РК", "mrp": 5},
		"NO_RIGHT_BLINKER":           {"koap": "ст. 595 ч.1 КоАП РК", "mrp": 5},
		"NO_LEFT_BLINKER":            {"koap": "ст. 595 ч.1 КоАП РК", "mrp": 5},
		"FORGOT_BLINKER_OFF":         {"koap": "ст. 595 ч.1 КоАП РК", "mrp": 5},
		"WRONG_TURN_LANE":            {"koap": "ст. 595 ч.2 КоАП РК", "mrp": 5},
		# ст. 592 КоАП РК (2026): +10..20 км/ч — 5 МРП, +20..40 — 10 МРП, свыше +40 — 20 МРП
		"SPEEDING":                   {"koap": "ст. 592 ч.1 КоАП РК", "mrp": 5},
		"SPEEDING_20":                {"koap": "ст. 592 ч.2 КоАП РК", "mrp": 10},
		"SPEEDING_40":                {"koap": "ст. 592 ч.3 КоАП РК", "mrp": 20},
		"SERGEK_SPEEDING":            {"koap": "ст. 592 ч.1 КоАП РК (Сергек)", "mrp": 5},
		"SERGEK_SPEEDING_20":         {"koap": "ст. 592 ч.2 КоАП РК (Сергек)", "mrp": 10},
		"SERGEK_SPEEDING_40":         {"koap": "ст. 592 ч.3 КоАП РК (Сергек)", "mrp": 20},
		"BUS_LANE":                   {"koap": "ст. 601 ч.1 КоАП РК", "mrp": 3},
		"SERGEK_BUS_LANE":            {"koap": "ст. 601 ч.1 КоАП РК (Сергек)", "mrp": 3},
		"STOP_ON_BUS_LANE":           {"koap": "ст. 597 ч.1 КоАП РК", "mrp": 5},
		"STOP_NOT_AT_CURB":           {"koap": "ст. 597 ч.1 КоАП РК", "mrp": 5},
		"PARALLEL_PARKING_CURB":      {"koap": "ст. 597 ч.1 КоАП РК", "mrp": 5},
		"PARALLEL_PARKING_ANGLE":     {"koap": "ст. 597 ч.1 КоАП РК", "mrp": 5},
		"STOP_ON_CROSSWALK":          {"koap": "ст. 597 ч.1 КоАП РК", "mrp": 5},
		"STOP_AT_BUS_STOP":           {"koap": "ст. 597 ч.1 КоАП РК", "mrp": 5},
		"STOP_UNDER_SIGN":            {"koap": "ст. 597 ч.1 КоАП РК", "mrp": 5},
		"STOP_NEAR_JUNCTION":         {"koap": "ст. 597 ч.1 КоАП РК", "mrp": 5},
		"STOP_IN_LEFT_LANE":          {"koap": "ст. 597 ч.1 КоАП РК", "mrp": 5},
		"CROSSWALK_JAM":              {"koap": "ст. 594 ч.1 КоАП РК", "mrp": 3},
		"U_TURN_CROSSWALK":           {"koap": "ст. 595 ч.2 КоАП РК", "mrp": 10},
		"U_TURN_BUS_STOP":            {"koap": "ст. 595 ч.2 КоАП РК", "mrp": 10},
		"U_TURN_SOLID":               {"koap": "ст. 596 ч.3 КоАП РК (Лишение 6 мес.)", "mrp": 15},
		"REVERSE_FORBIDDEN":          {"koap": "ст. 595 ч.2 КоАП РК", "mrp": 10},
		"LEFT_TURN_YIELD":            {"koap": "ст. 594 ч.2 КоАП РК", "mrp": 15},
		"SIDEWALK_DRIVE":             {"koap": "ст. 596 ч.1 КоАП РК", "mrp": 15},
		"UNSAFE_FOLLOWING_DISTANCE":  {"koap": "ст. 596 ч.1 КоАП РК", "mrp": 5},
		"RED_LIGHT":                  {"koap": "ст. 599 ч.1 КоАП РК", "mrp": 10},
		"REGULATOR_DISOBEY":          {"koap": "ст. 599 ч.1 КоАП РК", "mrp": 10},
		"REGULATOR_WRONG_DIRECTION":  {"koap": "ст. 599 ч.1 КоАП РК", "mrp": 10},
		"STOP_SIGN_IGNORED":          {"koap": "ст. 601 ч.1 КоАП РК", "mrp": 3},
		"WAFFLE_BOX_BLOCK":           {"koap": "ст. 594 ч.1 КоАП РК", "mrp": 3},
		"FAILED_GIVE_WAY":            {"koap": "ст. 594 ч.2 КоАП РК", "mrp": 15},
		"RIGHT_HAND_RULE":            {"koap": "ст. 594 ч.2 КоАП РК", "mrp": 15},
		"ROUNDABOUT_YIELD":           {"koap": "ст. 594 ч.2 КоАП РК", "mrp": 15},
		"PEDESTRIAN_YIELD":           {"koap": "ст. 600 ч.1 КоАП РК", "mrp": 10},
		"BLIND_PEDESTRIAN_YIELD":     {"koap": "ст. 600 ч.1 КоАП РК", "mrp": 10},
		"EMERGENCY_YIELD":            {"koap": "ст. 598 ч.1 КоАП РК", "mrp": 7},
		"ONCOMING_LANE":              {"koap": "ст. 596 ч.3 КоАП РК (Лишение 6 мес.)", "mrp": 15},
		"RAILWAY_RED_OR_BARRIER":     {"koap": "ст. 607 ч.1 КоАП РК", "mrp": 10},
		"RAILWAY_STOP_ON_TRACKS":     {"koap": "ст. 607 ч.1 КоАП РК", "mrp": 10},
		"RAILWAY_ONCOMING_BYPASS":    {"koap": "ст. 607 ч.1 / 596 ч.3 КоАП РК", "mrp": 15},
		"CURB_HIT":                   {"koap": "Регламент СпецЦОН (без штрафа КоАП)", "mrp": 0},
		"COLLISION":                  {"koap": "ст. 610 ч.1 КоАП РК (ДТП)", "mrp": 20}
	}

	if table.has(code):
		var item: Dictionary = table[code]
		var mrp: int = int(item["mrp"])
		var full_kzt := mrp * mrp_val
		return {
			"koap": str(item["koap"]),
			"mrp": mrp,
			"kzt": full_kzt,
			"kzt_50": int(full_kzt / 2)
		}

	return {"koap": "Регламент СпецЦОН РК", "mrp": 0, "kzt": 0, "kzt_50": 0}

# Код нарушения скорости по величине превышения (полосы штрафов ст. 592 КоАП РК)
static func speeding_code(prefix: String, excess_kmh: float) -> String:
	if excess_kmh > 40.0:
		return prefix + "_40"
	if excess_kmh > 20.0:
		return prefix + "_20"
	return prefix

static func sum_violations_kzt(violation_list: Array) -> Dictionary:
	var total_mrp := 0
	var total_kzt := 0
	for v in violation_list:
		if v is Dictionary:
			if v.has("fine_kzt"):
				total_mrp += int(v.get("fine_mrp", 0))
				total_kzt += int(v.get("fine_kzt", 0))
			else:
				var info := get_fine_info(str(v.get("code", "")))
				total_mrp += int(info["mrp"])
				total_kzt += int(info["kzt"])
	return {
		"mrp": total_mrp,
		"kzt": total_kzt,
		"kzt_50": int(total_kzt / 2)
	}

static func format_kzt(amount: int) -> String:
	var s := str(amount)
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = " " + out
		out = s[i] + out
		count += 1
	return out + " ₸"
