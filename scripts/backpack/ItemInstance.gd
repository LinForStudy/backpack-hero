extends RefCounted


static func create(instance_id: String, item_id: String, x: int, y: int) -> Dictionary:
	return {"instance_id": instance_id, "item_id": item_id, "x": x, "y": y}

