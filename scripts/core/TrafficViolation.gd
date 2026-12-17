class_name TrafficViolation
extends Resource

enum Severity {
	MINOR = 25,
	MODERATE = 50,
	CRITICAL = 100
}

@export var code: String = ""
@export var pdd_article: String = ""
@export var title_ru: String = ""
@export var title_kk: String = ""
@export var penalty_points: Severity = Severity.MODERATE
