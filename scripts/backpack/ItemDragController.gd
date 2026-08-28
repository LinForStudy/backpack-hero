extends RefCounted


func describe_drop(can_place: bool) -> String:
	return "可放置" if can_place else "不可放置"

