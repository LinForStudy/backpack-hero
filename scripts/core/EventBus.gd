extends Node

signal damage_dealt(amount: int, target: String, source: String)
signal damage_taken(amount: int, source: String)
signal armor_gained(amount: int, owner: String, source: String)
signal burn_applied(amount: int, target: String, source: String)
signal poison_applied(amount: int, target: String, source: String)
signal item_triggered(item_name: String, text: String, grid_pos: Vector2i)
signal synergy_triggered(text: String, from_pos: Vector2i, to_pos: Vector2i)
signal turn_started(turn: int)
signal turn_ended(turn: int)
signal battle_won(enemy_name: String)
signal battle_lost(enemy_name: String)
signal run_changed()
signal backpack_changed()
signal item_crafted(output_item_id: String, consumed_instance_ids: Array)
signal toast(text: String)


func announce(text: String) -> void:
	toast.emit(text)

