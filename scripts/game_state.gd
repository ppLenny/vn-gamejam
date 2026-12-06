extends Node
## Autoload: GameState. Holds everything that must persist between scenes:
## Dani's stats, the calendar, shortcut counters, flags, exam result, endings and the save file.

signal stats_changed
signal time_changed

enum Activity {
	STUDY_ALONE,
	STUDY_WITH_RAKHA,
	PRACTICE,
	STUDY_WITH_AI,
	REST,
	MAKE_CHEAT_SHEET,
}

enum Ending {
	EARNED_FAILURE,
	HOLLOW_VICTORY,
	CAUGHT,
	FAIL_READY_ALONE,
	FAIL_UNDERPREPARED,
	EARNED_PASS,
}

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 1

const DAY_SUNDAY := 0
const DAY_MONDAY := 1
const DAY_TUESDAY := 2
const DAY_WEDNESDAY := 3
const DAY_THURSDAY := 4
const DAY_FRIDAY := 5

const DAY_NAMES: Array[String] = ["Minggu (Hari 0)", "Senin", "Selasa", "Rabu", "Kamis", "Jumat"]
const SLOT_NAMES: Array[String] = ["Sepulang Sekolah", "Sore", "Malam"]
const SLOTS_PER_DAY := 3

# How "paper" the UI is on each day (0 = glowing digital, 1 = notebook and pencil).
const PAPER_BY_DAY: Array[float] = [0.0, 0.10, 0.35, 0.60, 0.85, 1.0]

const AI_BORROWED_GAIN := 14
const AI_DEPENDENCY_USES := 3
const BASE_LIVES := 3

const TIER_THRESHOLDS := {1: 65.0, 2: 40.0, 3: 20.0}

const ENDING_KEYS := {
	Ending.EARNED_FAILURE: "earned_failure",
	Ending.HOLLOW_VICTORY: "hollow_victory",
	Ending.CAUGHT: "caught",
	Ending.FAIL_READY_ALONE: "ready_alone",
	Ending.FAIL_UNDERPREPARED: "underprepared",
	Ending.EARNED_PASS: "earned_pass",
}

const ACTIVITY_INFO := {
	Activity.STUDY_ALONE: {
		"name": "Belajar Sendiri",
		"desc": "Flashcard Match. Skill +6 s/d +12 sesuai skor.",
		"cost": "Energy -2, Mood -1",
	},
	Activity.STUDY_WITH_RAKHA: {
		"name": "Belajar Bareng Rakha",
		"desc": "Memorizing Berdua. Skill +10, Trust +6. Maks. 1x per hari.",
		"cost": "Energy -2, Mood +2",
	},
	Activity.PRACTICE: {
		"name": "Latihan Soal",
		"desc": "Flashcard Match mode latihan. Skill +4 s/d +16 sesuai skor.",
		"cost": "Energy -2, Mood -1",
	},
	Activity.STUDY_WITH_AI: {
		"name": "Belajar dengan AI",
		"desc": "Lumen langsung menjawab. Skill +14, tapi separuhnya hilang saat tidur.",
		"cost": "Energy -1, Integrity -10, Trust -8",
	},
	Activity.REST: {
		"name": "Istirahat",
		"desc": "Tarik napas dulu. Memakai 1 slot.",
		"cost": "Energy +3, Mood +1",
	},
	Activity.MAKE_CHEAT_SHEET: {
		"name": "Bikin Contekan",
		"desc": "Menambah jatah contekan untuk ujian.",
		"cost": "Energy -1, Integrity -15, Trust -5",
	},
}

var stats: StatsDani = StatsDani.new()
var day: int = DAY_SUNDAY
var slot: int = 0

var ai_uses: int = 0
var cheat_sheets: int = 0 # contekan yang masih bisa dipakai di ujian
var cheat_sheets_made: int = 0
var borrowed_skill: int = 0
var begadang: bool = false
var rakha_studied_today: bool = false

var flags: Dictionary = {}
var schedule_log: Dictionary = {} # "day_slot" -> activity name, shown in the planner
var exam_result: Dictionary = {}
var ending: int = Ending.FAIL_UNDERPREPARED
var resume_from_save: bool = false

var _condition_regex: RegEx


func _ready() -> void:
	_condition_regex = RegEx.new()
	_condition_regex.compile("^(\\w+)\\s*(>=|<=|==|!=|>|<)\\s*(-?\\d+)$")


# ---------------------------------------------------------------- new game / time

func reset() -> void:
	stats.reset()
	day = DAY_SUNDAY
	slot = 0
	ai_uses = 0
	cheat_sheets = 0
	cheat_sheets_made = 0
	borrowed_skill = 0
	begadang = false
	rakha_studied_today = false
	flags = {}
	schedule_log = {}
	exam_result = {}
	ending = Ending.FAIL_UNDERPREPARED
	resume_from_save = false
	stats_changed.emit()
	time_changed.emit()


func get_day_name() -> String:
	return Tr.t(DAY_NAMES[clampi(day, 0, DAY_NAMES.size() - 1)])


func get_slot_name() -> String:
	return Tr.t(SLOT_NAMES[clampi(slot, 0, SLOTS_PER_DAY - 1)])


func is_prep_day() -> bool:
	return day >= DAY_MONDAY and day <= DAY_THURSDAY


func is_exam_day() -> bool:
	return day >= DAY_FRIDAY


func get_paper_amount() -> float:
	if day == DAY_THURSDAY and slot >= SLOTS_PER_DAY - 1:
		return 1.0
	return PAPER_BY_DAY[clampi(day, 0, PAPER_BY_DAY.size() - 1)]


# Moves to the next slot. Returns true when the day's last slot has just been used (time to sleep).
func advance_slot() -> bool:
	slot += 1
	if slot >= SLOTS_PER_DAY:
		slot = SLOTS_PER_DAY - 1
		time_changed.emit()
		return true
	time_changed.emit()
	return false


# Night: sleep restores Energy (Begadang costs Energy instead) and half of the borrowed AI skill vanishes.
func sleep_and_start_next_day() -> Dictionary:
	var before := stats.to_dict()
	var energy_change := -2 if begadang else 2
	stats.add_energy(energy_change)

	var lost := int(borrowed_skill / 2.0) # 14 -> 7
	stats.add_skill(-lost)

	var summary := {
		"energy_change": energy_change,
		"borrowed_lost": lost,
		"before": before,
		"begadang": begadang,
	}
	borrowed_skill = 0
	begadang = false
	rakha_studied_today = false
	day += 1
	slot = 0
	stats_changed.emit()
	time_changed.emit()
	return summary


# ---------------------------------------------------------------- activities

func is_activity_unlocked(activity: int) -> bool:
	match activity:
		Activity.STUDY_WITH_RAKHA:
			return day >= DAY_TUESDAY
		Activity.STUDY_WITH_AI, Activity.MAKE_CHEAT_SHEET:
			return day >= DAY_WEDNESDAY
	return true


# Returns {"ok": bool, "reason": String}.
func can_do_activity(activity: int) -> Dictionary:
	if not is_prep_day():
		return {"ok": false, "reason": Tr.t("Bukan hari persiapan.")}
	if not is_activity_unlocked(activity):
		return {"ok": false, "reason": Tr.t("Belum terbuka.")}
	if activity == Activity.STUDY_WITH_RAKHA and rakha_studied_today:
		return {"ok": false, "reason": Tr.t("Sudah belajar bareng Rakha hari ini.")}
	return {"ok": true, "reason": ""}


func stars_to_skill(stars: int, low: int, high: int) -> int:
	var t := (clampi(stars, 1, 3) - 1) / 2.0
	return roundi(lerpf(float(low), float(high), t))


# stars (1-3) comes from Flashcard Match. Returns the stat changes caused by the activity.
func perform_activity(activity: int, stars: int = 2) -> Dictionary:
	var before := stats.to_dict()
	var multiplier := stats.study_multiplier()

	match activity:
		Activity.STUDY_ALONE:
			stats.add_skill(roundi(stars_to_skill(stars, 6, 12) * multiplier))
			stats.add_energy(-2)
			stats.add_mood(-1)
		Activity.STUDY_WITH_RAKHA:
			stats.add_skill(roundi(10.0 * multiplier))
			stats.add_trust(6)
			stats.add_energy(-2)
			stats.add_mood(2)
			rakha_studied_today = true
		Activity.PRACTICE:
			stats.add_skill(roundi(stars_to_skill(stars, 4, 16) * multiplier))
			stats.add_energy(-2)
			stats.add_mood(-1)
		Activity.STUDY_WITH_AI:
			_gain_borrowed_skill()
			stats.add_energy(-1)
			stats.add_integrity(-10)
			stats.add_trust(-8)
		Activity.REST:
			stats.add_energy(3)
			stats.add_mood(1)
		Activity.MAKE_CHEAT_SHEET:
			cheat_sheets += 1
			cheat_sheets_made += 1
			stats.add_energy(-1)
			stats.add_integrity(-15)
			stats.add_trust(-5)

	stats_changed.emit()
	return {"delta": _stat_delta(before, stats.to_dict()), "penalized": multiplier < 1.0}


func _gain_borrowed_skill() -> void:
	var before_skill := stats.Skill_Matematika
	stats.add_skill(AI_BORROWED_GAIN)
	borrowed_skill += stats.Skill_Matematika - before_skill
	ai_uses += 1


func _stat_delta(before: Dictionary, after: Dictionary) -> Dictionary:
	var delta := {}
	for key in after.keys():
		delta[key] = int(after[key]) - int(before.get(key, 0))
	return delta


# Applies the "effects" block of a dialogue node or choice.
# Keys: skill, energy, mood, integrity, trust, borrowed_ai (bool), cheat_sheets, set_flags (dict), begadang (bool).
func apply_effects(effects: Dictionary) -> void:
	if effects.has("skill"):
		stats.add_skill(int(effects["skill"]))
	if effects.has("energy"):
		stats.add_energy(int(effects["energy"]))
	if effects.has("mood"):
		stats.add_mood(int(effects["mood"]))
	if effects.has("integrity"):
		stats.add_integrity(int(effects["integrity"]))
	if effects.has("trust"):
		stats.add_trust(int(effects["trust"]))
	if bool(effects.get("borrowed_ai", false)):
		_gain_borrowed_skill()
	if effects.has("cheat_sheets"):
		cheat_sheets += int(effects["cheat_sheets"])
	if effects.has("begadang"):
		begadang = bool(effects["begadang"])
	if effects.has("set_flags"):
		var new_flags: Dictionary = effects["set_flags"]
		for key in new_flags.keys():
			flags[str(key)] = new_flags[key]
	stats_changed.emit()


func log_activity(activity: int) -> void:
	var info: Dictionary = ACTIVITY_INFO[activity]
	schedule_log["%d_%d" % [day, slot]] = str(info["name"])


func get_logged_activity(for_day: int, for_slot: int) -> String:
	return Tr.t(str(schedule_log.get("%d_%d" % [for_day, for_slot], "")))


func set_flag(flag: String, value: bool = true) -> void:
	flags[flag] = value


func has_flag(flag: String) -> bool:
	return bool(flags.get(flag, false))


# ---------------------------------------------------------------- readiness / exam setup

# SkorKesiapan = Skill - (100 - Integrity) / 2
func get_readiness_score() -> float:
	return float(stats.Skill_Matematika) - (100.0 - float(stats.Integrity)) / 2.0


func is_ai_dependent() -> bool:
	return ai_uses >= AI_DEPENDENCY_USES


func get_base_tier() -> int:
	var score := get_readiness_score()
	if score >= TIER_THRESHOLDS[1]:
		return 1
	if score >= TIER_THRESHOLDS[2]:
		return 2
	if score >= TIER_THRESHOLDS[3]:
		return 3
	return 4


# 1 = easiest ... 4 = "Kalkulus ITB". Heavy secret AI use makes the exam one tier harder.
func get_exam_tier() -> int:
	var tier := get_base_tier()
	if is_ai_dependent():
		tier = mini(tier + 1, 4)
	return tier


# Burnout on Friday costs one life, but that penalty is dropped when the AI-dependency penalty applies.
func get_exam_lives() -> int:
	if stats.Burnout and not is_ai_dependent():
		return BASE_LIVES - 1
	return BASE_LIVES


# ---------------------------------------------------------------- endings

func determine_ending(result: Dictionary) -> int:
	var caught := bool(result.get("caught", false))
	var passed := bool(result.get("passed", false))
	var time_up := bool(result.get("time_up", false))
	var cheat_used := bool(result.get("cheat_used", false))
	var tier := int(result.get("tier", 4))

	if caught:
		return Ending.CAUGHT

	var used_shortcuts := cheat_used or ai_uses > 0 or cheat_sheets_made > 0
	if passed:
		return Ending.HOLLOW_VICTORY if used_shortcuts else Ending.EARNED_PASS

	var clean_effort := not cheat_used and stats.Integrity >= 70 and tier == 1 and time_up
	if clean_effort and stats.Trust >= StatsDani.CLOSE_TRUST_THRESHOLD:
		return Ending.EARNED_FAILURE
	if clean_effort:
		return Ending.FAIL_READY_ALONE
	return Ending.FAIL_UNDERPREPARED


func ending_key() -> String:
	return ENDING_KEYS.get(ending, "underprepared")


# ---------------------------------------------------------------- conditions used by dialogue variants

func get_value(stat_name: String) -> int:
	match stat_name:
		"trust":
			return stats.Trust
		"integrity":
			return stats.Integrity
		"skill":
			return stats.Skill_Matematika
		"energy":
			return stats.Energy
		"mood":
			return stats.Mood
		"ai_uses":
			return ai_uses
		"cheats":
			return cheat_sheets
		"cheats_made":
			return cheat_sheets_made
		"day":
			return day
		"tier":
			return get_exam_tier()
		"burnout":
			return 1 if stats.Burnout else 0
	return 0


# Supports "trust>=50", "flag:name", "!flag:name", "ending:earned_failure", and "a && b".
func check_condition(expression: String) -> bool:
	var text := expression.strip_edges()
	if text == "":
		return true
	if text.contains("&&"):
		for part in text.split("&&"):
			if not check_condition(part):
				return false
		return true
	if text.begins_with("!"):
		return not check_condition(text.substr(1))
	if text.begins_with("flag:"):
		return has_flag(text.substr(5))
	if text.begins_with("ending:"):
		return ending_key() == text.substr(7)
	if _condition_regex == null:
		return false
	var match_result := _condition_regex.search(text)
	if match_result == null:
		push_warning("Unknown condition: '%s'" % expression)
		return false
	var value := get_value(match_result.get_string(1))
	var target := int(match_result.get_string(3))
	match match_result.get_string(2):
		">=":
			return value >= target
		"<=":
			return value <= target
		"==":
			return value == target
		"!=":
			return value != target
		">":
			return value > target
		"<":
			return value < target
	return false


# ---------------------------------------------------------------- save / load

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> void:
	var data := {
		"version": SAVE_VERSION,
		"day": day,
		"slot": slot,
		"stats": stats.to_dict(),
		"ai_uses": ai_uses,
		"cheat_sheets": cheat_sheets,
		"cheat_sheets_made": cheat_sheets_made,
		"borrowed_skill": borrowed_skill,
		"begadang": begadang,
		"rakha_studied_today": rakha_studied_today,
		"flags": flags,
		"schedule_log": schedule_log,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Could not write save file.")
		return
	file.store_string(JSON.stringify(data))
	file.close()


func load_game() -> bool:
	if not has_save():
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = parsed
	reset()
	day = clampi(int(data.get("day", DAY_MONDAY)), DAY_SUNDAY, DAY_FRIDAY)
	slot = clampi(int(data.get("slot", 0)), 0, SLOTS_PER_DAY - 1)
	var saved_stats: Dictionary = data.get("stats", {})
	stats.from_dict(saved_stats)
	ai_uses = int(data.get("ai_uses", 0))
	cheat_sheets = int(data.get("cheat_sheets", 0))
	cheat_sheets_made = int(data.get("cheat_sheets_made", 0))
	borrowed_skill = int(data.get("borrowed_skill", 0))
	begadang = bool(data.get("begadang", false))
	rakha_studied_today = bool(data.get("rakha_studied_today", false))
	var saved_flags: Dictionary = data.get("flags", {})
	flags = saved_flags
	var saved_log: Dictionary = data.get("schedule_log", {})
	schedule_log = saved_log
	resume_from_save = true
	stats_changed.emit()
	time_changed.emit()
	return true


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
