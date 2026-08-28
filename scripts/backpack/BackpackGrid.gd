extends RefCounted

const WIDTH := 6
const HEIGHT := 5


func index_to_pos(index: int) -> Vector2i:
	return Vector2i(index % WIDTH, index / WIDTH)


func pos_to_index(pos: Vector2i) -> int:
	return pos.y * WIDTH + pos.x

