extends SceneTree

const Planet = preload("res://scripts/planet.gd")
const Layout = preload("res://scripts/world/chunk_layout.gd")
const Grid = preload("res://scripts/environment/core/environment_grid.gd")

var checks := 0
var failures := 0
var compared := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func test_coordinates(layout: Layout, cases: Array[Vector3i]) -> void:
	# Explicit global, chunk and local triples are independent of the inverse.
	for a in cases:
		for b in cases:
			var tile := Vector2i(a.x, b.x)
			var chunk := Vector2i(a.y, b.y)
			var local := Vector2i(a.z, b.z)
			check(layout.chunk_of(tile) == chunk, "Chunk of " + str(tile))
			check(layout.local_of(tile) == local, "Local of " + str(tile))
			check(layout.global_tile(chunk, local) == tile, "Recompose " + str(tile))

func test_availability() -> bool:
	var world := Planet.new()
	var grid := Grid.new(world)
	check(grid.sample(Vector2i.ZERO) == {status = Grid.Status.UNLOADED}, "No resident arrays")
	world.generate(Planet.DEFAULT_SEED, Planet.FOREST, 1)
	var resident := {Vector2i.ZERO: true}
	var partial := Grid.new(world, Layout.new(7), func(chunk: Vector2i) -> bool: return resident.has(chunk))
	check(partial.chunk_bounds(Vector2i(73, 20)) == Rect2i(511, 140, 1, 4), "Legacy edge clip")
	check(partial.chunk_bounds(Vector2i(74, 20)) == Rect2i(), "Beyond legacy edge")
	for tile in [Vector2i(-1, 2), Vector2i(2, -1), Vector2i(512, 1), Vector2i(1, 144)]:
		check(partial.sample(tile) == {status = Grid.Status.OUTSIDE}, "Outside precedes residency " + str(tile))
	var p := Vector2i(8, 2)
	world.write(p.x, p.y, Planet.AIR)
	var missing := partial.sample(p)
	check(missing.is_read_only() and missing == {status = Grid.Status.UNLOADED}, "Unavailable chunk has no air")
	resident[Vector2i(1, 0)] = true
	var air := partial.sample(p)
	check(air.status == Grid.Status.LOADED and air.foreground == Planet.AIR and not air.solid, "Resident air")
	# Distinct values at the legacy and expanded offsets catch a fixed W stride.
	world.write(p.x, p.y, Planet.INK)
	world.liquid_amount[2 * 512 + 8] = 73
	world.walls[2 * 512 + 8] = Planet.GLASS
	world.walls[2 * Planet.W + 8] = Planet.WOOD
	var ink := partial.sample(p)
	check(ink.is_read_only() and ink.foreground == Planet.INK and ink.liquid_id == Planet.INK
			and ink.amount == 73 and ink.wall == Planet.GLASS, "Legacy row stride and partial liquid")
	check(air.foreground == Planet.AIR and air.amount == 0, "Previous result stays independent")
	resident.clear()
	check(partial.sample(p) == missing, "Owner can withdraw residency")
	return true

# Serialize before constructing the grid so that changes cannot alias the baseline.
func snapshot(world: Planet) -> PackedByteArray:
	return var_to_bytes([world.cols, world.rows, world.kind, world.world_seed, world.generation,
		world.mid, world.heritage, world.currents, world.rune_order,
		world.cells, world.walls, world.liquid_amount, world.surface, world.biomes.ids,
		world.biomes.land, world.biomes.sky, world.biomes.upper, world.biomes.lower,
		world.biomes.mantle, world.biomes.rng.state,
		world._core_sources, world._sea_sources, world._sea_floor, world._basin_bounds,
		world.caches, world.prize, world.vaults, world.opened, world.trees, world.herbs,
		world.defeated, world.nests, world.attuned, world.prize_claimed])

func test_planet(kind: int) -> bool:
	var world := Planet.new()
	world.generate(Planet.DEFAULT_SEED ^ Planet.SEED_MASK[kind], kind)
	var before := snapshot(world)
	var grid := Grid.new(world)
	check(grid.chunk_bounds(Vector2i(127, 13)) == Rect2i(4064, 416, 32, 16), "Last half chunk")
	check(grid.chunk_bounds(Vector2i(0, 14)) == Rect2i(), "No extra bottom row")
	var surface_types := {}
	var deep_types := {}
	var core_count := 0
	var ocean_count := 0
	var protected_count := 0
	var source_tile := Vector2i.ZERO
	var started := Time.get_ticks_usec()
	# Walk the actual planet in row order, without using the grid's chunk math
	# or any of its answers to select the reference cells.
	for y in world.rows:
		for x in world.cols:
			var index := y * world.cols + x
			var id := world.at(x, y)
			var liquid := world.liquid_at(x, y)
			var amount := world.liquid_amount[index]
			var wall := world.wall(x, y)
			var solid := world.solid(x, y)
			var protected_cell := world.protected(x, y)
			var source := world.infinite_source_id(x, y)
			var sample := grid.sample(Vector2i(x, y))
			if sample.status != Grid.Status.LOADED or not sample.is_read_only() or sample.foreground != id \
					or sample.liquid_id != liquid or sample.amount != amount or sample.wall != wall \
					or sample.solid != solid or sample.protected != protected_cell or sample.source_id != source:
				check(false, "Planet %d mismatch at (%d,%d): %s" % [kind, x, y, sample])
				return false
			compared += 1
			if protected_cell:
				protected_count += 1
			if source != Planet.AIR:
				if source_tile == Vector2i.ZERO:
					source_tile = Vector2i(x, y)
				if y >= Planet.POOL:
					core_count += 1
				else:
					ocean_count += 1
			elif liquid != Planet.AIR:
				if y == world.surface[x]:
					surface_types[liquid] = true
				elif y >= Planet.SEA + 78:
					deep_types[liquid] = true
	var elapsed := Time.get_ticks_usec() - started
	check(snapshot(world) == before, "World unchanged after sampling planet %d" % kind)
	check(core_count > 0 and (ocean_count > 0) == world.ocean, "Core and ocean sources")
	check(protected_count > 0 and protected_count < world.cells.size(), "Both protection states")
	check(surface_types.size() >= 3 and deep_types.size() == 5, "Surface and underground pools")
	surface_types.merge(deep_types)
	check(surface_types.size() == 8, "All eight finite liquid types")
	print("planet=%d cells=%d core=%d ocean=%d protected=%d comparison_ms=%.1f" %
			[kind, world.cells.size(), core_count, ocean_count, protected_count, elapsed / 1000.0])
	# Pristine maps have empty walls and full liquid cells. Edit through Planet
	# between reads so these fields and the persistent source are distinguishable.
	var source_id := world.infinite_source_id(source_tile.x, source_tile.y)
	var offset := source_tile.y * world.cols + source_tile.x
	world.write(source_tile.x, source_tile.y, Planet.ROCK)
	world.walls[offset] = Planet.WOOD
	before = snapshot(world)
	var blocked := grid.sample(source_tile)
	check(blocked.foreground == Planet.ROCK and blocked.solid and blocked.liquid_id == Planet.AIR
			and blocked.amount == 0 and blocked.source_id == source_id and blocked.wall == Planet.WOOD,
			"Covered natural source and background wall")
	check(snapshot(world) == before, "Blocked source unchanged")
	world.write(source_tile.x, source_tile.y, Planet.BRINE)
	world.liquid_amount[offset] = 87
	before = snapshot(world)
	var partial := grid.sample(source_tile)
	check(partial.liquid_id == Planet.BRINE and partial.amount == 87 and partial.source_id == source_id,
			"Edited liquid amount independent of source")
	check(snapshot(world) == before, "Edited liquid unchanged")
	return true

func _initialize() -> void:
	test_coordinates(Layout.new(), [
		Vector3i(-65, -3, 31), Vector3i(-64, -2, 0), Vector3i(-33, -2, 31),
		Vector3i(-32, -1, 0), Vector3i(-31, -1, 1), Vector3i(-1, -1, 31),
		Vector3i(0, 0, 0), Vector3i(31, 0, 31), Vector3i(32, 1, 0), Vector3i(33, 1, 1)])
	test_coordinates(Layout.new(7), [
		Vector3i(-15, -3, 6), Vector3i(-14, -2, 0), Vector3i(-8, -2, 6),
		Vector3i(-7, -1, 0), Vector3i(-1, -1, 6), Vector3i(0, 0, 0),
		Vector3i(6, 0, 6), Vector3i(7, 1, 0), Vector3i(15, 2, 1)])
	check(test_availability(), "Availability checks completed")
	for kind in Planet.TITLES.size():
		check(test_planet(kind), "Completed comparison for planet %d" % kind)
	check(compared == 5 * 4096 * 432, "Complete five-planet comparison")
	print("Environment grid: %d/%d checks, %d tiles compared" % [checks - failures, checks, compared])
	quit(int(failures > 0))
