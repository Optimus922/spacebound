extends SceneTree

const Game = preload("res://scripts/game.gd")
const Planet = preload("res://scripts/planet.gd")
const SaveData = preload("res://scripts/save.gd")

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func water_mass(world: Planet) -> int:
	var total := 0
	for amount in world.liquid_amount:
		total += int(amount) if amount > 0 else 0
	return total

func region_mass(world: Planet, x0: int, x1: int, y0: int, y1: int) -> int:
	var total := 0
	for x in range(x0,x1+1):
		for y in range(y0,y1+1):
			if world.at(x,y)==Planet.WATER_LIQUID:
				total += int(world.liquid_amount[y*world.cols+x])
	return total

func clear_cell(world: Planet, x: int, y: int) -> void:
	world.write(x,y,Planet.AIR)

func build_rain_test_world() -> Dictionary:
	var world := Planet.new()
	world.generate(Planet.DEFAULT_SEED,Planet.FOREST)
	# Keep this isolated from the generated pond and aquifer so the local
	# conservation numbers describe only the rainfall acceptance fixture.
	var x := Planet.HOME+300
	var sy := world.surface[x]
	var floor_y := sy+4
	for px in range(x-1,x+2):
		for y in range(sy,floor_y):
			clear_cell(world,px,y)
		world.write(px,floor_y,Planet.ROCK)
	# Side wall and the adjacent partition keep the open groove bounded.
	for y in range(sy,floor_y):
		world.write(x-2,y,Planet.ROCK)
		world.write(x+2,y,Planet.ROCK)
	# A three-cell room with a solid roof stays dry while rain falls in the pool.
	for px in range(x+3,x+6):
		for y in range(sy,floor_y):
			clear_cell(world,px,y)
		world.write(px,floor_y,Planet.ROCK)
		world.write(px,sy-1,Planet.ROCK)
	world.write(x+6,sy,Planet.ROCK)
	world.write(x+6,sy+1,Planet.ROCK)
	world.write(x+6,sy+2,Planet.ROCK)
	world.write(x+6,sy+3,Planet.ROCK)
	return {"world":world,"x":x,"sy":sy,"floor":floor_y}

func find_storm_time(game: Game, wet: bool) -> int:
	for t in range(96):
		game.elapsed = float(t)
		if (game.storm() > .5) == wet:
			return t
	return -1

func rain_step(game: Game, world: Planet, x: int, sy: int, tick: int) -> void:
	game.liquid_tick = tick
	game._encounters()
	world.simulate_liquids(tick,x,sy+1)

func full_water_cell(world: Planet, x0: int, x1: int, y0: int, y1: int) -> Vector2i:
	for x in range(x0,x1+1):
		for y in range(y0,y1+1):
			if world.at(x,y)==Planet.WATER_LIQUID and world.liquid_amount[y*world.cols+x]==255:
				return Vector2i(x,y)
	return Vector2i(-1,-1)

func run() -> void:
	var fixture := build_rain_test_world()
	var world: Planet = fixture.world
	var x: int = fixture.x
	var sy: int = fixture.sy
	var floor_y: int = fixture.floor
	var game := Game.new()
	game.isolated = true
	root.add_child(game)
	await process_frame
	game.planet = world
	game._bind_world()
	game.pilot.position = Planet.center(Vector2i(x,sy))+Vector2(0,18)
	game.view.cam = Vector2.ZERO
	var wet_time := find_storm_time(game,true)
	var dry_time := find_storm_time(game,false)
	check(wet_time>=0 and dry_time>=0,"Rain and dry weather phases are reachable")
	game.elapsed = float(wet_time)
	game.last_rain_spawn = game.storm_id()
	var pool_before := region_mass(world,x-1,x+1,sy,floor_y)
	var room_before := region_mass(world,x+3,x+5,sy,floor_y)
	var total_before := water_mass(world)
	for i in range(180):
		rain_step(game,world,x,sy,i)
	var pool_after_rain := region_mass(world,x-1,x+1,sy,floor_y)
	var room_after_rain := region_mass(world,x+3,x+5,sy,floor_y)
	var total_after_rain := water_mass(world)
	check(pool_after_rain>pool_before,"Rain fills the exposed dug groove")
	check(pool_after_rain>0 and world.liquid_at(x,floor_y-1)==Planet.WATER_LIQUID,"Rain produces a visible collectible water pool")
	check(room_after_rain==room_before,"Covered adjacent room stays dry during rain")
	check(total_after_rain>total_before,"Rain adds water to the world")
	# Stop the weather, then remove exactly one partition tile.
	game.elapsed = float(dry_time)
	var partition := Vector2i(x+2,floor_y-1)
	world.write(partition.x,partition.y,Planet.AIR)
	var total_before_open := water_mass(world)
	for i in range(120):
		world.simulate_liquids(2000+i,x,sy+1)
	var pool_after_open := region_mass(world,x-1,x+1,sy,floor_y)
	var room_after_open := region_mass(world,x+3,x+5,sy,floor_y)
	var total_after_open := water_mass(world)
	check(pool_after_open<pool_after_rain,"Opening the partition drains the original pool")
	check(room_after_open>room_after_rain,"Opening the partition fills the covered room")
	check(total_after_open==total_before_open,"Liquid quantity is conserved after opening the partition")
	# Collect and place one full cell from the rain-fed water, then preserve a
	# half-full cell through the normal save format.
	var source := full_water_cell(world,x-1,x+1,sy,floor_y)
	check(source.x>=0,"Rain-fed pool has a full cell for collection")
	if source.x>=0:
		var item := int(Planet.LIQUIDS[Planet.WATER_LIQUID].item)
		var bag_before := game.bag.counts[item]
		game.pilot.position = Planet.center(source)+Vector2(0,18)
		game.pointer = Planet.center(source)
		game.liquid_action(false)
		check(game.bag.counts[item]==bag_before+1 and world.liquid_at(source.x,source.y)==Planet.AIR,"Tool collects rain water")
		var target := Vector2i(x+3,sy+1)
		game.liquid_kind = 0
		game.pointer = Planet.center(target)
		game.liquid_action(true)
		check(game.bag.counts[item]==bag_before and world.liquid_at(target.x,target.y)==Planet.WATER_LIQUID,"Tool places collected rain water")
		world.liquid_amount[target.y*world.cols+target.x] = 128
		var store := SaveData.new()
		store.file = "user://rain-test-%d.sav"%Time.get_ticks_usec()
		check(store.commit(game),"Rain fixture save commit succeeds")
		var loaded := store.read()
		var clone := Game.new()
		store.restore(clone,loaded)
		check(clone.planet.liquid_at(target.x,target.y)==Planet.WATER_LIQUID,"Half-full water survives save restore")
		check(clone.planet.liquid_amount[target.y*clone.planet.cols+target.x]==128,"Half-cell liquid amount is preserved exactly")
		check(clone.bag.counts==game.bag.counts,"Collected and placed water inventory survives save restore")
		for suffix in ["",".bak",".tmp"]:
			if FileAccess.file_exists(store.file+suffix):
				DirAccess.remove_absolute(store.file+suffix)
		for node in [clone.pilot,clone.ground,clone.view,clone.hud,clone]:
			node.free()
	print("RAIN: wet_time=%d dry_time=%d pool=%d->%d room=%d->%d total=%d->%d->%d checks=%d/%d"%[wet_time,dry_time,pool_before,pool_after_rain,room_after_rain,room_after_open,total_before,total_after_rain,total_after_open,checks-failures,checks])
	game.finish(int(failures>0))
