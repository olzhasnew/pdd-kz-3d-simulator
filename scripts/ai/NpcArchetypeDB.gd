class_name NpcArchetypeDB
extends RefCounted

# Каталог из 42 детализированных типажей НПС для улиц Алматы и проверки ПДД РК
static func get_all_archetypes() -> Array[Dictionary]:
	return [
		# --- 1. ДЕТИ И ШКОЛЬНИКИ (8 видов: индексы 0..7) ---
		{"id": 0,  "name": "Первоклассник с ранцем", "cat": "child", "speed": 1.60, "h": 0.68, "coat": Color(0.16, 0.45, 0.88), "pants": Color(0.15, 0.18, 0.25), "hair": Color(0.12, 0.09, 0.07), "acc": "backpack"},
		{"id": 1,  "name": "Школьница в форме", "cat": "child", "speed": 1.55, "h": 0.72, "coat": Color(0.14, 0.22, 0.38), "pants": Color(0.12, 0.16, 0.28), "hair": Color(0.18, 0.11, 0.08), "acc": "backpack"},
		{"id": 2,  "name": "Подросток в наушниках", "cat": "child", "speed": 1.85, "h": 0.88, "coat": Color(0.84, 0.22, 0.24), "pants": Color(0.18, 0.24, 0.36), "hair": Color(0.10, 0.10, 0.12), "acc": "headphones"},
		{"id": 3,  "name": "Ребенок с мячом", "cat": "child", "speed": 1.95, "h": 0.65, "coat": Color(0.95, 0.56, 0.10), "pants": Color(0.18, 0.32, 0.52), "hair": Color(0.28, 0.18, 0.10), "acc": "ball"},
		{"id": 4,  "name": "Школьник со скейтбордом", "cat": "child", "speed": 1.90, "h": 0.84, "coat": Color(0.16, 0.68, 0.42), "pants": Color(0.22, 0.22, 0.25), "hair": Color(0.16, 0.12, 0.09), "acc": "skateboard"},
		{"id": 5,  "name": "Ребенок в ярком дождевике", "cat": "child", "speed": 1.50, "h": 0.66, "coat": Color(0.98, 0.84, 0.10), "pants": Color(0.22, 0.28, 0.38), "hair": Color(0.20, 0.14, 0.10), "acc": "hood"},
		{"id": 6,  "name": "Гимназист с портфелем", "cat": "child", "speed": 1.58, "h": 0.78, "coat": Color(0.20, 0.32, 0.24), "pants": Color(0.15, 0.16, 0.18), "hair": Color(0.14, 0.10, 0.08), "acc": "briefcase"},
		{"id": 7,  "name": "Взрослый с ребенком за руку", "cat": "child", "speed": 1.25, "h": 0.98, "coat": Color(0.62, 0.34, 0.48), "pants": Color(0.18, 0.22, 0.30), "hair": Color(0.20, 0.12, 0.09), "acc": "child_pair"},

		# --- 2. ПЕШЕХОДЫ С ЖИВОТНЫМИ И СОБАКИ (6 видов: индексы 8..13) ---
		{"id": 8,  "name": "Прохожий с овчаркой", "cat": "pet", "speed": 1.48, "h": 1.00, "coat": Color(0.25, 0.44, 0.32), "pants": Color(0.18, 0.20, 0.24), "hair": Color(0.16, 0.12, 0.09), "acc": "dog_leash", "dog_col": Color(0.42, 0.28, 0.15), "dog_scale": 1.0},
		{"id": 9,  "name": "Девушка с корги", "cat": "pet", "speed": 1.35, "h": 0.94, "coat": Color(0.86, 0.45, 0.56), "pants": Color(0.20, 0.28, 0.44), "hair": Color(0.32, 0.20, 0.12), "acc": "dog_leash", "dog_col": Color(0.86, 0.58, 0.24), "dog_scale": 0.62},
		{"id": 10, "name": "Бегун с хаски", "cat": "pet", "speed": 2.05, "h": 1.02, "coat": Color(0.12, 0.64, 0.78), "pants": Color(0.12, 0.13, 0.16), "hair": Color(0.14, 0.11, 0.09), "acc": "dog_leash", "dog_col": Color(0.78, 0.82, 0.86), "dog_scale": 0.95},
		{"id": 11, "name": "Пенсионер с терьером", "cat": "pet", "speed": 0.92, "h": 0.93, "coat": Color(0.52, 0.46, 0.38), "pants": Color(0.24, 0.23, 0.22), "hair": Color(0.84, 0.84, 0.86), "acc": "dog_leash", "dog_col": Color(0.24, 0.20, 0.18), "dog_scale": 0.68},
		{"id": 12, "name": "Кинолог со служебной собакой", "cat": "pet", "speed": 1.52, "h": 1.03, "coat": Color(0.14, 0.24, 0.40), "pants": Color(0.12, 0.15, 0.22), "hair": Color(0.12, 0.10, 0.08), "acc": "dog_leash", "dog_col": Color(0.18, 0.16, 0.14), "dog_scale": 1.08},
		{"id": 13, "name": "Уличная собака у арыка", "cat": "pet", "speed": 1.75, "h": 0.85, "coat": Color(0.58, 0.42, 0.24), "pants": Color(0.58, 0.42, 0.24), "hair": Color(0.58, 0.42, 0.24), "acc": "none", "quadruped": true},

		# --- 3. ПОЖИЛЫЕ И МАЛОМОБИЛЬНЫЕ (7 видов: индексы 14..20) ---
		{"id": 14, "name": "Дедушка с тростью", "cat": "senior", "speed": 0.78, "h": 0.93, "coat": Color(0.48, 0.44, 0.38), "pants": Color(0.24, 0.23, 0.22), "hair": Color(0.85, 0.85, 0.87), "acc": "cane"},
		{"id": 15, "name": "Бабушка с сумкой-тележкой", "cat": "senior", "speed": 0.80, "h": 0.89, "coat": Color(0.54, 0.36, 0.48), "pants": Color(0.22, 0.20, 0.24), "hair": Color(0.86, 0.86, 0.88), "acc": "trolley"},
		{"id": 16, "name": "Пешеход в инвалидной коляске", "cat": "senior", "speed": 0.88, "h": 0.92, "coat": Color(0.22, 0.46, 0.68), "pants": Color(0.16, 0.18, 0.22), "hair": Color(0.32, 0.28, 0.24), "acc": "wheelchair"},
		{"id": 17, "name": "Аксакал в тюбетейке", "cat": "senior", "speed": 0.84, "h": 0.96, "coat": Color(0.24, 0.28, 0.36), "pants": Color(0.16, 0.16, 0.18), "hair": Color(0.88, 0.88, 0.90), "acc": "tubeteika"},
		{"id": 18, "name": "Пожилая женщина в платке", "cat": "senior", "speed": 0.82, "h": 0.90, "coat": Color(0.34, 0.52, 0.44), "pants": Color(0.20, 0.22, 0.24), "hair": Color(0.92, 0.90, 0.85), "acc": "shopping_bags"},
		{"id": 19, "name": "Пенсионер с ходунками", "cat": "senior", "speed": 0.68, "h": 0.91, "coat": Color(0.56, 0.50, 0.44), "pants": Color(0.26, 0.26, 0.28), "hair": Color(0.86, 0.87, 0.89), "acc": "walker"},
		{"id": 20, "name": "Незрячий пешеход с белой тростью", "cat": "senior", "speed": 0.85, "h": 0.97, "coat": Color(0.28, 0.32, 0.42), "pants": Color(0.16, 0.18, 0.22), "hair": Color(0.24, 0.20, 0.18), "acc": "white_cane", "is_blind": true},

		# --- 4. ГОРОДСКИЕ ЖИТЕЛИ И СЛУЖБЫ (15 видов: индексы 21..35) ---
		{"id": 21, "name": "Офисный сотрудник с портфелем", "cat": "city", "speed": 1.48, "h": 1.03, "coat": Color(0.14, 0.17, 0.24), "pants": Color(0.10, 0.12, 0.16), "hair": Color(0.14, 0.10, 0.08), "acc": "briefcase"},
		{"id": 22, "name": "Бизнесвумен с сумкой", "cat": "city", "speed": 1.45, "h": 0.96, "coat": Color(0.76, 0.68, 0.58), "pants": Color(0.18, 0.16, 0.18), "hair": Color(0.24, 0.14, 0.09), "acc": "handbag"},
		{"id": 23, "name": "Родитель с детской коляской", "cat": "city", "speed": 1.08, "h": 0.97, "coat": Color(0.76, 0.35, 0.52), "pants": Color(0.18, 0.20, 0.26), "hair": Color(0.18, 0.12, 0.09), "acc": "stroller"},
		{"id": 24, "name": "Дворник в жилете с метлой", "cat": "city", "speed": 1.15, "h": 0.99, "coat": Color(0.95, 0.52, 0.06), "pants": Color(0.16, 0.22, 0.34), "hair": Color(0.16, 0.14, 0.12), "acc": "broom", "hi_vis": true},
		{"id": 25, "name": "Дорожный рабочий в каске", "cat": "city", "speed": 1.28, "h": 1.02, "coat": Color(0.84, 0.94, 0.12), "pants": Color(0.18, 0.24, 0.36), "hair": Color(0.95, 0.72, 0.08), "acc": "hardhat", "hi_vis": true},
		{"id": 26, "name": "Инспектор полиции РК", "cat": "city", "speed": 1.42, "h": 1.04, "coat": Color(0.08, 0.18, 0.38), "pants": Color(0.06, 0.12, 0.26), "hair": Color(0.08, 0.14, 0.30), "acc": "police_cap", "hi_vis": true},
		{"id": 27, "name": "Врач / фельдшер", "cat": "city", "speed": 1.50, "h": 0.98, "coat": Color(0.94, 0.96, 0.98), "pants": Color(0.20, 0.48, 0.62), "hair": Color(0.16, 0.12, 0.10), "acc": "medkit"},
		{"id": 28, "name": "Студент с рюкзаком", "cat": "city", "speed": 1.65, "h": 0.98, "coat": Color(0.22, 0.58, 0.38), "pants": Color(0.18, 0.26, 0.42), "hair": Color(0.12, 0.10, 0.08), "acc": "backpack"},
		{"id": 29, "name": "Турист с чемоданом", "cat": "city", "speed": 1.18, "h": 1.00, "coat": Color(0.82, 0.34, 0.22), "pants": Color(0.32, 0.30, 0.26), "hair": Color(0.45, 0.32, 0.18), "acc": "suitcase"},
		{"id": 30, "name": "Покупатель с пакетами", "cat": "city", "speed": 1.24, "h": 0.96, "coat": Color(0.36, 0.48, 0.72), "pants": Color(0.18, 0.20, 0.25), "hair": Color(0.18, 0.13, 0.10), "acc": "shopping_bags"},
		{"id": 31, "name": "Бегун-спортсмен", "cat": "city", "speed": 2.30, "h": 1.01, "coat": Color(0.10, 0.76, 0.58), "pants": Color(0.12, 0.13, 0.16), "hair": Color(0.15, 0.12, 0.09), "acc": "headphones"},
		{"id": 32, "name": "Фотограф с камерой", "cat": "city", "speed": 1.32, "h": 0.99, "coat": Color(0.34, 0.36, 0.32), "pants": Color(0.22, 0.20, 0.18), "hair": Color(0.22, 0.16, 0.12), "acc": "camera"},
		{"id": 33, "name": "Прохожий с зонтом", "cat": "city", "speed": 1.36, "h": 0.98, "coat": Color(0.28, 0.34, 0.46), "pants": Color(0.16, 0.18, 0.22), "hair": Color(0.15, 0.12, 0.10), "acc": "umbrella"},
		{"id": 34, "name": "Уличный музыкант с гитарой", "cat": "city", "speed": 1.30, "h": 1.00, "coat": Color(0.44, 0.24, 0.18), "pants": Color(0.18, 0.22, 0.32), "hair": Color(0.26, 0.18, 0.12), "acc": "guitar"},
		{"id": 35, "name": "Мастер с ящиком инструментов", "cat": "city", "speed": 1.34, "h": 1.02, "coat": Color(0.18, 0.34, 0.56), "pants": Color(0.14, 0.20, 0.32), "hair": Color(0.16, 0.12, 0.09), "acc": "toolbox"},

		# --- 5. СРЕДСТВА ИНДИВИДУАЛЬНОЙ МОБИЛЬНОСТИ / СИМ (6 видов: индексы 36..41) ---
		{"id": 36, "name": "Курьер на электросамокате (Желтый)", "cat": "micromobility", "speed": 2.95, "h": 1.00, "coat": Color(0.96, 0.78, 0.08), "pants": Color(0.12, 0.13, 0.15), "hair": Color(0.96, 0.78, 0.08), "acc": "courier_escooter"},
		{"id": 37, "name": "Курьер на электросамокате (Бирюзовый)", "cat": "micromobility", "speed": 2.90, "h": 1.00, "coat": Color(0.06, 0.72, 0.84), "pants": Color(0.12, 0.13, 0.15), "hair": Color(0.06, 0.72, 0.84), "acc": "courier_escooter"},
		{"id": 38, "name": "Курьер на велосипеде (Зеленый)", "cat": "micromobility", "speed": 3.10, "h": 1.00, "coat": Color(0.16, 0.72, 0.28), "pants": Color(0.14, 0.15, 0.18), "hair": Color(0.16, 0.72, 0.28), "acc": "courier_bike"},
		{"id": 39, "name": "Самокатчик на арендном СИМ", "cat": "micromobility", "speed": 2.75, "h": 0.97, "coat": Color(0.32, 0.28, 0.68), "pants": Color(0.16, 0.20, 0.28), "hair": Color(0.14, 0.11, 0.09), "acc": "escooter"},
		{"id": 40, "name": "Велосипедист в шлеме", "cat": "micromobility", "speed": 3.20, "h": 1.01, "coat": Color(0.88, 0.22, 0.18), "pants": Color(0.10, 0.10, 0.12), "hair": Color(0.92, 0.92, 0.95), "acc": "bicycle", "hi_vis": true},
		{"id": 41, "name": "Подросток на самокате", "cat": "micromobility", "speed": 2.45, "h": 0.84, "coat": Color(0.18, 0.56, 0.88), "pants": Color(0.18, 0.22, 0.30), "hair": Color(0.16, 0.12, 0.10), "acc": "escooter"}
	]

static func get_by_id(id: int) -> Dictionary:
	var all := get_all_archetypes()
	return all[clampi(id, 0, all.size() - 1)]

static func get_count() -> int:
	return get_all_archetypes().size()
