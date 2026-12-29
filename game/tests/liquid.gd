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

func core_tile(world: Planet, id: int) -> Vector2i:
	for x in range(Planet.HOME+10,Planet.HOME+13):
		for y in range(Planet.POOL,Planet.H-1):
			if world.liquid_at(x,y)==id:
				return Vector2i(x,y)
	return Vector2i(-1,-1)

func water_tile(world: Planet, underground: bool) -> Vector2i:
	var center_x := Planet.HOME+78 if not world.frontier else Planet.HOME-114
	if not underground:
		center_x = Planet.HOME+120
	for x in range(center_x-8,center_x+9):
		var start := world.surface[x]+10 if underground else world.surface[x]
		var end := mini(Planet.CORE_TOP,start+45) if underground else mini(Planet.CORE_TOP,world.surface[x]+20)
		for y in range(start,end):
			if world.liquid_at(x,y)==Planet.WATER_LIQUID:
				return Vector2i(x,y)
	return Vector2i(-1,-1)

func run() -> void:
	var core_ids := [Planet.MAGMA,Planet.NITROGEN,Planet.BRINE,Planet.PLASMA,Planet.INK]
	for kind in Planet.TITLES.size():
		var world := Planet.new()
		world.generate(Planet.DEFAULT_SEED ^ Planet.SEED_MASK[kind],kind)
		var core := core_tile(world,core_ids[kind])
		check(core.x>=0,"Core liquid generated for planet %d"%kind)
		var aquifer := water_tile(world,true)
		check(kind==Planet.OCEAN or aquifer.x>=0,"Underground water generated for planet %d"%kind)

	var forest := Planet.new()
	forest.generate(Planet.DEFAULT_SEED,Planet.FOREST)
	var surface := water_tile(forest,false)
	check(surface.x>=0,"Reachable surface water pool")
	if surface.x>=0:
		forest.write(surface.x,surface.y+1,Planet.AIR)
		for tick in range(2,20):
			forest.simulate_liquids(tick,surface.x,surface.y+1)
		check(forest.liquid_at(surface.x,surface.y+1)==Planet.WATER_LIQUID,"Water flows into opened cavity")

	var game := Game.new()
	game.isolated = true
	root.add_child(game)
	await process_frame
	var saved_tile := Vector2i(-1,-1)
	for kind in Planet.TITLES.size():
		var world := Planet.new()
		world.generate(Planet.DEFAULT_SEED ^ Planet.SEED_MASK[kind],kind)
		game.planet = world
		game._bind_world()
		var tile := core_tile(world,core_ids[kind])
		game.pilot.position = Planet.center(tile)
		game.view.snap()
		game.pointer = Planet.center(tile)-game.view.cam
		var id := world.liquid_at(tile.x,tile.y)
		var item := int(Planet.LIQUIDS[id].item)
		var before := game.bag.counts[item]
		game.liquid_action(false)
		check(game.bag.counts[item]==before+1,"Tool collects core liquid for planet %d"%kind)
		game.liquid_kind = kind+1
		game.pointer = Planet.center(tile)-game.view.cam
		game.liquid_action(true)
		check(world.liquid_at(tile.x,tile.y)==id,"Tool places core liquid for planet %d"%kind)
		if kind==Planet.ARCANE:
			saved_tile = tile

	var store := SaveData.new()
	game.visited[Planet.FOREST] = forest
	store.file = "user://liquid-test-%d.sav"%Time.get_ticks_usec()
	check(store.commit(game),"Liquid save commit")
	var raw_handle := FileAccess.open(store.file,FileAccess.READ)
	var raw = raw_handle.get_var(false) if raw_handle else {}
	if raw_handle: raw_handle.close()
	var loaded := store.read()
	var clone := Game.new()
	store.restore(clone,loaded)
	check(clone.planet.liquid_at(saved_tile.x,saved_tile.y)==Planet.INK,"Liquid survives save restore")
	check(clone.bag.counts==game.bag.counts,"Liquid inventory survives save restore")
	print("LIQUID: %d/%d checks passed"%[checks-failures,checks])
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(store.file+suffix):
			DirAccess.remove_absolute(store.file+suffix)
	game.finish(int(failures>0))
