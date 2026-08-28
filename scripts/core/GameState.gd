extends Node

const MAX_FLOOR := 5

var hero: Dictionary = {}
var backpack: Dictionary = {}
var current_enemy: Dictionary = {}
var current_enemy_tier: String = "normal"
var reward_choices: Array = []
var defeated_count: int = 0
var run_active: bool = false
var run_result: String = ""
var last_message: String = ""


func reset() -> void:
	hero.clear()
	backpack.clear()
	current_enemy.clear()
	reward_choices.clear()
	current_enemy_tier = "normal"
	defeated_count = 0
	run_active = false
	run_result = ""
	last_message = ""
	EventBus.run_changed.emit()


func set_message(text: String) -> void:
	last_message = text
	EventBus.toast.emit(text)


func is_boss_floor() -> bool:
	return int(hero.get("floor", 1)) >= MAX_FLOOR


func get_floor() -> int:
	return int(hero.get("floor", 1))


func add_gold(amount: int) -> void:
	hero["gold"] = int(hero.get("gold", 0)) + amount
	EventBus.run_changed.emit()


func heal_hero(amount: int) -> void:
	hero["hp"] = mini(int(hero.get("max_hp", 1)), int(hero.get("hp", 0)) + amount)
	EventBus.run_changed.emit()


func damage_hero(amount: int) -> void:
	hero["hp"] = maxi(0, int(hero.get("hp", 0)) - amount)
	EventBus.run_changed.emit()


func advance_floor() -> void:
	hero["floor"] = int(hero.get("floor", 1)) + 1
	EventBus.run_changed.emit()

