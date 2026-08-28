extends RefCounted
class_name EnemyAI


func get_current_intent(enemy: Dictionary) -> Dictionary:
	var pool: Array = enemy.get("intent_pool", [])
	if pool.is_empty():
		return {"type": "attack", "value": int(enemy.get("attack", 1)), "text": "攻击 " + str(enemy.get("attack", 1))}
	var index = int(enemy.get("intent_index", 0)) % pool.size()
	return pool[index]


func advance_intent(enemy: Dictionary) -> void:
	var pool: Array = enemy.get("intent_pool", [])
	if pool.is_empty():
		return
	enemy["intent_index"] = (int(enemy.get("intent_index", 0)) + 1) % pool.size()

