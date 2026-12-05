class_name StatsDani
extends Resource

const SKILL_MAX := 100
const ENERGY_MAX := 10
const MOOD_MAX := 10
const INTEGRITY_MAX := 100
const TRUST_MAX := 100
const LOW_ENERGY_THRESHOLD := 2
const BURNOUT_MOOD_THRESHOLD := 2
const CLOSE_TRUST_THRESHOLD := 50

@export_category("Main Category")

@export var Skill_Matematika: int = 20
@export var Energy: int = 8
@export var Mood: int = 6
@export var Integrity: int = 80
@export var Trust: int = 40

@export var Burnout: bool = false
@export var Gantung: bool = false
@export var Jalan: bool = false


func reset() -> void:
	Skill_Matematika = 20
	Energy = 8
	Mood = 6
	Integrity = 80
	Trust = 40
	Burnout = false
	Gantung = false
	Jalan = false


func add_skill(amount: int) -> void:
	Skill_Matematika = clampi(Skill_Matematika + amount, 0, SKILL_MAX)


func add_energy(amount: int) -> void:
	Energy = clampi(Energy + amount, 0, ENERGY_MAX)


func add_mood(amount: int) -> void:
	Mood = clampi(Mood + amount, 0, MOOD_MAX)
	Burnout = Mood <= BURNOUT_MOOD_THRESHOLD


func add_integrity(amount: int) -> void:
	Integrity = clampi(Integrity + amount, 0, INTEGRITY_MAX)


func add_trust(amount: int) -> void:
	Trust = clampi(Trust + amount, 0, TRUST_MAX)


# Low Energy and Burnout each halve learning gains, but the penalties never stack.
func is_study_penalized() -> bool:
	return Energy <= LOW_ENERGY_THRESHOLD or Burnout


func study_multiplier() -> float:
	return 0.5 if is_study_penalized() else 1.0


func is_close_to_rakha() -> bool:
	return Trust >= CLOSE_TRUST_THRESHOLD


func to_dict() -> Dictionary:
	return {
		"skill": Skill_Matematika,
		"energy": Energy,
		"mood": Mood,
		"integrity": Integrity,
		"trust": Trust,
	}


func from_dict(data: Dictionary) -> void:
	Skill_Matematika = int(data.get("skill", 20))
	Energy = int(data.get("energy", 8))
	Mood = int(data.get("mood", 6))
	Integrity = int(data.get("integrity", 80))
	Trust = int(data.get("trust", 40))
	Burnout = Mood <= BURNOUT_MOOD_THRESHOLD
