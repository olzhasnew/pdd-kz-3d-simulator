class_name TheoryQuizPanel
extends PanelContainer

signal quiz_closed

@export var article_label: Label
@export var question_label: Label
@export var answers_box: VBoxContainer
@export var feedback_label: Label
@export var continue_button: Button

var _current_question: Dictionary = {}
var _pending_refund: int = 0
var _drill_mode: bool = false
var _drill_index: int = 0
var _drill_score: int = 0

func _ready() -> void:
	visible = false
	# Opaque card so the question stays readable over the menu or the 3D scene
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.07, 0.10, 0.16, 0.97)
	bg.border_color = Color(0.20, 0.55, 0.35)
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(10)
	add_theme_stylebox_override("panel", bg)
	if continue_button:
		continue_button.pressed.connect(_on_continue_pressed)

func open_for_violation(code: String, penalty_points: int) -> void:
	_drill_mode = false
	_pending_refund = int(penalty_points / 2)
	PddManager.is_paused_for_quiz = true
	var q := TheoryQuizDB.get_question_for_code(code)
	_display_question(q)
	visible = true

func start_theory_drill() -> void:
	_drill_mode = true
	_drill_index = 0
	_drill_score = 0
	_pending_refund = 0
	var all_q := TheoryQuizDB.get_all_questions()
	_display_question(all_q[_drill_index])
	visible = true

func _display_question(q: Dictionary) -> void:
	_current_question = q
	if article_label:
		if _drill_mode:
			var total := TheoryQuizDB.get_all_questions().size()
			article_label.text = tr("ТРЕНАЖЕР БИЛЕТОВ ПДД РК • Вопрос %d из %d (%s)") % [_drill_index + 1, total, tr(q["article"])]
		else:
			article_label.text = tr("РАЗБОР НАРУШЕНИЯ ПО БИЛЕТУ ПДД РК • %s") % tr(q["article"])

	if question_label:
		question_label.text = tr(q["question"])

	if feedback_label:
		feedback_label.text = ""
	if continue_button:
		continue_button.visible = false

	if answers_box:
		for child in answers_box.get_children():
			child.queue_free()

		var options: Array = q["options"]
		for i in range(options.size()):
			var btn := Button.new()
			btn.text = "%d. %s" % [i + 1, tr(options[i])]
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			# Godot 4.3 sizes a wrapped Button for zero width (one word per line, thousands of px tall)
			# unless it is given a width up front, which pushed the whole quiz off screen.
			btn.custom_minimum_size.x = maxf(answers_box.size.x, 640.0)
			btn.pressed.connect(_on_answer_selected.bind(i))
			answers_box.add_child(btn)

func _on_answer_selected(chosen_idx: int) -> void:
	var correct_idx: int = _current_question.get("correct", 0)
	var is_right := (chosen_idx == correct_idx)

	if answers_box:
		for child in answers_box.get_children():
			if child is Button:
				child.disabled = true

	if is_right:
		_drill_score += 1
		if not _drill_mode and _pending_refund > 0:
			PddManager.refund_points(_pending_refund)
			feedback_label.text = tr("ВЕРНО! Списано %d штрафных баллов за знание правил.\n%s") % [_pending_refund, tr(_current_question["explanation"])]
		else:
			feedback_label.text = tr("ВЕРНО!\n%s") % tr(_current_question["explanation"])
	else:
		feedback_label.text = tr("НЕВЕРНО (правильный ответ №%d).\n%s") % [correct_idx + 1, tr(_current_question["explanation"])]

	if continue_button:
		continue_button.visible = true

func _on_continue_pressed() -> void:
	if _drill_mode:
		var all_q := TheoryQuizDB.get_all_questions()
		_drill_index += 1
		if _drill_index < all_q.size():
			_display_question(all_q[_drill_index])
			return
		else:
			_drill_mode = false
			visible = false
			emit_signal("quiz_closed")
			return

	visible = false
	PddManager.is_paused_for_quiz = false
	emit_signal("quiz_closed")
