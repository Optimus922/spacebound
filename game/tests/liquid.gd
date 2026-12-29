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
	for x in range(2,world.cols-2):
		var end_y := Planet.CORE_TOP if underground else mini(Planet.CORE_TOP,world.surface[x]+20)
		for y in range(Planet.SEA,end_y):
			var is_underground := y>world.surface[x]+12
			var is_surface := y>=world.surface[x] and y<=world.surface[x]+10
			if (is_underground if underground else is_surface) and world.liquid_at(x,y)>=Planet.MAGMA:
				return Vector2i(x,y)
	return Vector2i(-1,-1)

func pool_area(world: Planet, center: Vector2i, underground: bool) -> int:
	var liquid := world.liquid_at(center.x,center.y)
	var count := 0
	for x in range(maxi(1,center.x-32),mini(world.cols-1,center.x+33)):
		var top := maxi(1,center.y-7) if underground else maxi(1,center.y-1)
		var bottom := mini(Planet.CORE_TOP,center.y+8) if underground else mini(Planet.CORE_TOP,center.y+1)
		for y in range(top,bottom):
			if world.liquid_at(x,y)==liquid:
				count+=1
	return count

func run() -> void:
	var core_ids := [Planet.MAGMA,Planet.NITROGEN,Planet.BRINE,Planet.PLASMA,Planet.INK]
	var all_liquids := {}
	for seed_offset in [0,193,817]:
		for kind in Planet.TITLES.size():
			var world := Planet.new()
			world.generate((Planet.DEFAULT_SEED+seed_offset) ^ Planet.SEED_MASK[kind],kind)
			var core := core_tile(world,core_ids[kind])
			check(core.x>=0,"Core liquid generated for planet %d"%kind)
			var surface := water_tile(world,false)
			check(surface.x>=0,"Surface liquid generated for planet %d seed %d"%[kind,seed_offset])
			if surface.x>=0:
				check(pool_area(world,surface,false)>=72,"Surface basin exceeds 12x6 threshold")
				all_liquids[world.liquid_at(surface.x,surface.y)]=true
			var underground := water_tile(world,true)
			check(underground.x>=0,"Underground liquid generated for planet %d seed %d"%[kind,seed_offset])
			if underground.x>=0:
				check(pool_area(world,underground,true)>=96,"Underground basin exceeds 12x8 threshold")
				check(underground.y<Planet.CORE_TOP-20,"Underground basin clears core")
				all_liquids[world.liquid_at(underground.x,underground.y)]=true
				var entrance_x := underground.x+8
				check(world.at(entrance_x,world.surface[entrance_x]+1)==Planet.AIR,"Underground basin has an open shaft")
				check(world.liquid_at(Planet.HEART.x,Planet.HEART.y)==Planet.AIR,"Underground basin avoids core")
	check(all_liquids.size()==Planet.LIQUIDS.size(),"All liquid types assigned across seeded basins")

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

	# Every type supports swimming. Water is harmless and each other type hurts.
	for id in Planet.LIQUIDS:
		game.planet = Planet.new()
		game.planet.generate(Planet.DEFAULT_SEED,Planet.FOREST)
		game._bind_world()
		var tile := Vector2i(Planet.HOME+30,Planet.SEA+100)
		game.planet.write(tile.x,tile.y,id)
		check(game.planet.submerged(Planet.center(tile)),"Swimming in liquid %d"%id)
		var nearby := tile+Vector2i(0,1)
		game.planet.write(nearby.x,nearby.y,id)
		game.pilot.position = Planet.center(tile)+Vector2(0,18)
		game.pilot.hp = 100
		game.pilot.hurt_time = 0
		game._exposure(.1)
		check(game.pilot.hp==100-int(Planet.LIQUIDS[id].damage),"Liquid damage policy %d"%id)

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
