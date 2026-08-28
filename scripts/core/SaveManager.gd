extends Node

const SAVE_PATH := "user://backpack_hero_save.json"


func save_run() -> void:
	if not GameState.run_active:
		return
	var payload = {
		"hero": GameState.hero,
		"backpack": GameState.backpack,
		"defeated_count": GameState.defeated_count,
		"run_active": GameState.run_active,
		"run_result": GameState.run_result
	}
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		EventBus.announce("存档失败。")
		return
	file.store_string(JSON.stringify(payload, "\t"))


func load_run() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	GameState.hero = parsed.get("hero", {})
	GameState.backpack = parsed.get("backpack", {})
	GameState.defeated_count = int(parsed.get("defeated_count", 0))
	GameState.run_active = bool(parsed.get("run_active", false))
	GameState.run_result = str(parsed.get("run_result", ""))
	EventBus.run_changed.emit()
	EventBus.backpack_changed.emit()
	return GameState.run_active


func clear_run() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

