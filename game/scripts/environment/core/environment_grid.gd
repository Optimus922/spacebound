extends RefCounted

const Planet = preload("res://scripts/planet.gd")
const ChunkLayout = preload("res://scripts/world/chunk_layout.gd")

enum Status { OUTSIDE, UNLOADED, LOADED }

var _planet: Planet
var _layout: ChunkLayout
var _chunk_loaded: Callable

# The current Planet is resident. A world owner may supply a chunk availability
# query without giving the grid a second set of loading or simulation state.
func _init(planet: Planet, layout: ChunkLayout = ChunkLayout.new(), chunk_loaded: Callable = Callable()) -> void:
	_planet = planet
	_layout = layout
	_chunk_loaded = chunk_loaded

func chunk_bounds(chunk: Vector2i) -> Rect2i:
	return _layout.bounds(chunk, Vector2i(_planet.cols, _planet.rows))

# Only return scalar values from the current world. Missing data has no tile ID.
func sample(tile: Vector2i) -> Dictionary:
	var result := _sample(tile)
	result.make_read_only()
	return result

func _sample(tile: Vector2i) -> Dictionary:
	var x := tile.x
	var y := tile.y
	if x < 0 or y < 0 or x >= _planet.cols or y >= _planet.rows:
		return {status = Status.OUTSIDE}
	if not _chunk_loaded.is_null() and (not _chunk_loaded.is_valid() or not _chunk_loaded.call(_layout.chunk_of(tile))):
		return {status = Status.UNLOADED}
	var size := _planet.cols * _planet.rows
	if _planet.cells.size() != size or _planet.liquid_amount.size() != size or _planet.walls.size() != size:
		return {status = Status.UNLOADED}
	# Planet.wall() assumes the expanded world's stride, even for legacy maps.
	var index := y * _planet.cols + x
	return {
		status = Status.LOADED,
		foreground = _planet.at(x, y),
		liquid_id = _planet.liquid_at(x, y),
		amount = _planet.liquid_amount[index],
		wall = _planet.walls[index],
		solid = _planet.solid(x, y),
		protected = _planet.protected(x, y),
		source_id = _planet.infinite_source_id(x, y),
	}
