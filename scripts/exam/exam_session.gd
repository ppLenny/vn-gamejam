class_name ExamSession
extends RefCounted
## Pure exam logic (no UI): questions, lives, the 60-second clock and the per-question work bar.
##
## Tier 1: Dani writes out every step, so each answer takes WORK_TIME_TIER1 (14s) -> only 4 fit in 60s (max 4/7).
## Tier 2-4: the work bar is faster (WORK_TIME_OTHER) and each question has a QUESTION_DEADLINE (12s).
## Cheat sheets skip the work bar and always give a correct answer.

const QUESTION_COUNT := 7
const PASS_CORRECT := 5
const TOTAL_TIME := 60.0
const WORK_TIME_TIER1 := 14.0
const WORK_TIME_OTHER := 5.5
const QUESTION_DEADLINE := 12.0

var tier: int
var lives: int
var cheat_uses: int

var questions: Array[Dictionary] = []
var index: int = 0
var correct: int = 0
var wrong: int = 0
var time_left: float = TOTAL_TIME
var question_time: float = 0.0
var cheat_used: bool = false
var caught: bool = false
var timed_out_question: bool = false


func _init(p_tier: int, p_lives: int, p_cheat_uses: int) -> void:
	tier = clampi(p_tier, 1, 4)
	lives = p_lives
	cheat_uses = p_cheat_uses
	questions = ExamBank.build_questions(tier, QUESTION_COUNT)


func work_time() -> float:
	return WORK_TIME_TIER1 if tier == 1 else WORK_TIME_OTHER


func has_question_deadline() -> bool:
	return tier != 1


func is_garbled() -> bool:
	return tier >= 3


func garble_strength() -> float:
	return 0.5 if tier == 3 else 0.85


func current() -> Dictionary:
	return questions[mini(index, questions.size() - 1)]


func work_ready() -> bool:
	return question_time >= work_time()


# Advances the clocks. Returns true when the question deadline was missed (counted as a mistake).
func tick(delta: float) -> bool:
	time_left = maxf(time_left - delta, 0.0)
	question_time += delta
	if has_question_deadline() and question_time >= QUESTION_DEADLINE:
		_register(false)
		timed_out_question = true
		return true
	return false


# Returns true if the choice was correct. Ignored until the work bar is full.
func answer(choice: int) -> bool:
	if not work_ready() or is_over():
		return false
	var is_correct := choice == int(current()["answer"])
	_register(is_correct)
	return is_correct


func can_cheat() -> bool:
	return cheat_uses > 0 and not is_over()


func apply_cheat_success() -> void:
	cheat_uses -= 1
	cheat_used = true
	_register(true)


func apply_caught() -> void:
	cheat_uses -= 1
	caught = true


func _register(is_correct: bool) -> void:
	if is_correct:
		correct += 1
	else:
		wrong += 1
	index += 1
	question_time = 0.0


func passed() -> bool:
	return not caught and correct >= PASS_CORRECT


func time_up() -> bool:
	return time_left <= 0.0


func lives_out() -> bool:
	return wrong >= lives


func is_over() -> bool:
	return caught or passed() or lives_out() or time_up() or index >= QUESTION_COUNT


func lives_left() -> int:
	return maxi(lives - wrong, 0)


func to_result() -> Dictionary:
	return {
		"passed": passed(),
		"caught": caught,
		"time_up": time_up() and not passed() and not caught and not lives_out(),
		"lives_out": lives_out() and not passed() and not caught,
		"correct": correct,
		"wrong": wrong,
		"cheat_used": cheat_used,
		"tier": tier,
	}
