extends RefCounted

# Logical tiles only. A layout never loads or owns a chunk.
const DEFAULT_SIDE := 32
var _side: int

func _init(side: int = DEFAULT_SIDE) -> void:
	assert(side > 0, "Chunk side must be positive")
	_side = maxi(1, side)

func chunk_of(tile: Vector2i) -> Vector2i:
	return Vector2i(floori(float(tile.x) / _side), floori(float(tile.y) / _side))

func local_of(tile: Vector2i) -> Vector2i:
	return Vector2i(posmod(tile.x, _side), posmod(tile.y, _side))

func global_tile(chunk: Vector2i, local: Vector2i) -> Vector2i:
	return Vector2i(chunk.x * _side + local.x, chunk.y * _side + local.y)

# Clip partial edge chunks to the actual planet dimensions.
func bounds(chunk: Vector2i, size: Vector2i) -> Rect2i:
	if chunk.x < 0 or chunk.y < 0 or chunk.x * _side >= size.x or chunk.y * _side >= size.y:
		return Rect2i()
	var origin := global_tile(chunk, Vector2i.ZERO)
	return Rect2i(origin, (size - origin).min(Vector2i(_side, _side)))
