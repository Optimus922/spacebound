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

const CORE_IDS := [Planet.MAGMA,Planet.NITROGEN,Planet.BRINE,Planet.PLASMA,Planet.INK]
const DAMAGE := {Planet.WATER_LIQUID:0,Planet.MAGMA:28,Planet.NITROGEN:12,
	Planet.BRINE:20,Planet.PLASMA:22,Planet.INK:16}

# Flood across all touching liquids, even different types. Never split a
# component at a depth threshold or at the boundary of a proposed pool.
func components(world: Planet) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var w := world.cols
	var seen := PackedByteArray()
	seen.resize(world.cells.size())
	var steps := [-1,1,-w,w]
	var first := world.liquid_amount.find(255)
	while first>=0 and first<Planet.CORE_TOP*w:
		if not seen[first]:
			var queue := PackedInt32Array([first])
			seen[first] = 1
			var head := 0
			var id := world.cells[first]
			var left := first%w
			var right := left
			var top := first/w
			var bottom := top
			var full := true
			while head<queue.size():
				var i := queue[head]
				head += 1
				left = mini(left,i%w)
				right = maxi(right,i%w)
				bottom = maxi(bottom,i/w)
				if world.cells[i]!=id or world.liquid_amount[i]!=255:
					full = false
				for step: int in steps:
					var j := i+step
					if not seen[j] and world.liquid_amount[j]>0:
						queue.append(j)
						seen[j] = 1
			if queue.size()>=72:
				result.append({area=queue.size(),id=id,x=(left+right)/2,y=top,
					width=right-left+1,height=bottom-top+1,full=full})
		first = world.liquid_amount.find(255,first+1)
	return result

func accessible(world: Planet, pool: Dictionary, deep: bool) -> bool:
	# Check all three columns all the way from the actual liquid to the
	# surface, including the mineable seal below the sea.
	for x in range(pool.x-1,pool.x+2):
		if world.liquid_at(x,pool.y)!=pool.id:
			return false
		var start: int = world.surface[x] if deep else pool.y-4
		if deep and world.ocean:
			if not world.solid(x,start) or world.protected(x,start) or world.at(x,start)==Planet.BEDROCK:
				return false
			if world.liquid_at(x,start-1)!=Planet.WATER_LIQUID:
				return false
			start += 1
		for y in range(start,pool.y):
			if world.at(x,y)!=Planet.AIR:
				return false
	return true

func site_clear(world: Planet, site: Vector2i) -> bool:
	for x in range(site.x-1,site.x+2):
		if not world.solid(x,site.y):
			return false
		for y in range(site.y-3,site.y):
			if world.at(x,y) not in [Planet.AIR,Planet.WATER_LIQUID]:
				return false
	return true

func inspect_world(world: Planet, samples: Dictionary) -> void:
	var tag := "kind=%d seed=%d"%[world.kind,world.world_seed]
	var before := components(world)
	for pool in before:
		for tick in range(3,39,3):
			world.simulate_liquids(tick,pool.x,pool.y)
	var after := components(world)
	check(before==after,"Pools remain full and stable after simulation "+tag)
	var surface := []
	var underground := []
	var oceans := 0
	for pool in after:
		if world.ocean and pool.width>=Planet.W/2:
			oceans += 1
			check(pool.id==Planet.WATER_LIQUID and pool.y==Planet.WATER and pool.width==Planet.W-2 and pool.full,"Continuous sea "+tag)
			continue
		var deep: bool = pool.y>world.surface[pool.x]+12
		var peers := underground if deep else surface
		check(pool.full and pool.width>=13 and pool.height>=(8 if deep else 6) and pool.area>=(96 if deep else 72),"Pool dimensions "+tag+str(pool))
		check(pool.y<Planet.CORE_TOP-20 and pool.y+pool.height<Planet.CORE_TOP and absi(pool.x-Planet.HOME)>180,"Avoid core and landing district "+tag)
		if not deep:
			check(pool.y==world.surface[pool.x] and (not world.ocean or pool.y+pool.height<Planet.WATER),"Exposed independent shore "+tag)
		for peer in peers:
			check(absi(pool.x-peer.x)>=120,"Separated pools "+tag)
		check(accessible(world,pool,deep),"Clear route into actual pool "+tag+str(pool))
		peers.append(pool)
		if not samples.has(pool.id):
			samples[pool.id] = [world,Vector2i(pool.x,pool.y)]
	check(oceans==int(world.ocean) and surface.size()==3 and underground.size()==5,"Independent pools "+tag)
	check(core_tile(world,CORE_IDS[world.kind]).x>=0 and site_clear(world,Planet.HEART),"Core and sanctuary "+tag)
	check(site_clear(world,Vector2i(Planet.HOME,Planet.SEA)) and site_clear(world,Planet.cell(Planet.LANDER)),"Spawn and lander "+tag)
	if world.kind==Planet.FOREST:
		check(site_clear(world,Planet.cell(Planet.BEACON)),"Beacon "+tag)
	check(world.vaults.size()==3,"All sites present "+tag)
	for site in world.vaults:
		check(site_clear(world,site),"Accessible site "+str(site)+" "+tag)
	print("POOLS ",tag," surface=",surface," underground=",underground," oceans=",oceans)

func test_swim(game: Game, world: Planet, top: Vector2i, id: int) -> void:
	var p := game.pilot
	var dt := 1.0/60
	p.reset_dive()
	p.position = Planet.center(top)+Vector2(0,18-Planet.T)
	p.velocity = Vector2.ZERO
	p.hurt_time = 0
	p.hp = 100
	game.planet = world
	game._bind_world()
	for frame in 40:
		p.step(dt,world,0,false,false,true)
		if p.swimming:
			break
	check(p.swimming and p.motion_mode==CharacterBody2D.MOTION_MODE_FLOATING,"Entered liquid %d"%id)
	var start := p.position
	for frame in 16:
		p.step(dt,world,0,false,false,true)
	check(p.swimming and p.position.y>start.y+Planet.T,"Dove in liquid %d"%id)
	game.toast = ""
	p.energy = 100
	game._exposure(dt)
	check(p.hp==100-DAMAGE[id],"Contact damage %d"%id)
	check((p.energy<100)==(id in [Planet.NITROGEN,Planet.PLASMA]),"Energy drain %d"%id)
	var warnings := ["HAZARD_HEAT","HAZARD_COLD","HAZARD_BRINE","GRID_POOL","RUNE_POOL"]
	check(game.toast==("" if id==Planet.WATER_LIQUID else game.tr(warnings[CORE_IDS.find(id)])),"Hazard warning %d"%id)
	var hp := p.hp
	game._exposure(dt)
	check(p.hp==hp,"Contact cooldown %d"%id)
	for frame in 90:
		p.step(dt,world,0,false,true,false)
		if not p.swimming:
			break
	check(not p.swimming and p.motion_mode==CharacterBody2D.MOTION_MODE_GROUNDED and p.core().y<top.y*Planet.T and p.breach>0,"Swam out of liquid %d"%id)
	print("SWIM id=",id," hp=",p.hp," position=",p.position," breach=",p.breach)
	# Also exercise first foot contact with exposure active on every step,
	# just as in the game. Strong recoil must not prevent a deliberate dive.
	p.reset_dive()
	p.position = Planet.center(top)-Vector2(0,10)
	p.velocity = Vector2.ZERO
	p.hurt_time = 0
	p.hp = 100
	game.ground.follow(p.position)
	for frame in 60:
		p.step(dt,world,0,false,false,true)
		game._exposure(dt,true)
		if p.swimming and p.core().y>=top.y*Planet.T+24:
			break
	check(p.swimming and p.core().y>=top.y*Planet.T+24 and p.hp==100-DAMAGE[id],"Dive through contact recoil %d"%id)
	for frame in 90:
		p.step(dt,world,0,false,true,false)
		game._exposure(dt)
		if not p.swimming:
			break
	check(not p.swimming and p.breach>0 and p.core().y<top.y*Planet.T and p.hp>0,"Breach with continuous exposure %d"%id)

func test_access_and_flow(game: Game, worlds: Array[Planet]) -> void:
	var sea := worlds[Planet.OCEAN]
	game.planet = sea
	game.slot = 0
	game._bind_world()
	for pool in components(sea):
		if pool.y<=sea.surface[pool.x]+12:
			continue
		var hatch := Vector2i(pool.x,sea.surface[pool.x])
		game.pilot.position = Planet.center(hatch)-Vector2(0,12)
		game.ground.follow(game.pilot.position)
		game.view.snap()
		for dx in range(-1,2):
			var tile := hatch+Vector2i(dx,0)
			game.pointer = Planet.center(tile)-game.view.cam
			game.work.update(1.0,true,false,true)
			check(sea.at(tile.x,tile.y)==Planet.AIR,"Mine seabed hatch "+str(tile))
	var forest := worlds[Planet.FOREST]
	var x := Planet.HOME+120
	var y := forest.surface[x]
	check(forest.liquid_at(x,y)==Planet.WATER_LIQUID,"Starter pond contains fresh water")
	game.planet = forest
	game._bind_world()
	game.pilot.position = Planet.center(Vector2i(x,y))
	game.view.snap()
	game.pointer = game.pilot.position-game.view.cam
	var item := int(Planet.LIQUIDS[Planet.WATER_LIQUID].item)
	var before := game.bag.counts[item]
	game.liquid_action(false)
	check(game.bag.counts[item]==before+1 and forest.at(x,y)==Planet.AIR,"Collect fresh water")
	game.liquid_kind = Planet.LIQUIDS.keys().find(Planet.WATER_LIQUID)
	game.liquid_action(true)
	check(game.bag.counts[item]==before and forest.liquid_at(x,y)==Planet.WATER_LIQUID,"Place fresh water")
	forest.write(x,y+1,Planet.AIR)
	for tick in range(3,60,3):
		forest.simulate_liquids(tick,x,y)
	check(forest.liquid_at(x,y+1)==Planet.WATER_LIQUID,"Pond water flows into opened cavity")

func test_save(game: Game, worlds: Array[Planet]) -> void:
	var store := SaveData.new()
	game.planet = worlds[Planet.ARCANE]
	game.visited.clear()
	for world in worlds:
		if world!=game.planet:
			game.visited[world.kind] = world
	var tile := core_tile(game.planet,Planet.INK)
	game.pilot.position = Planet.center(tile)+Vector2(0,18)
	game.planet.liquid_amount[tile.y*Planet.W+tile.x] = 127
	game.bag.counts[Planet.LIQUIDS[Planet.INK].item] += 1
	store.file = "user://liquid-test-%d.sav"%Time.get_ticks_usec()
	check(store.commit(game),"Commit five planets")
	var loaded := store.read()
	check(not loaded.is_empty() and not store.recovered and not store.blocked,"Read current save")
	if not loaded.is_empty():
		var clone := Game.new()
		store.restore(clone,loaded)
		check(clone.planet.kind==Planet.ARCANE and clone.pilot.swimming and clone.planet.liquid_at(tile.x,tile.y)==Planet.INK,"Resume in ink")
		check(clone.bag.counts==game.bag.counts,"Liquid inventory survives save restore")
		for world in worlds:
			var copy: Planet = clone.planet if world.kind==clone.planet.kind else clone.visited[world.kind]
			check(copy.cells==world.cells and copy.liquid_amount==world.liquid_amount and copy.surface==world.surface,"Exact terrain and liquid volumes for planet %d"%world.kind)
		for node in [clone.pilot,clone.ground,clone.view,clone.hud,clone]:
			node.free()
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(store.file+suffix):
			DirAccess.remove_absolute(store.file+suffix)

func run() -> void:
	var samples := {}
	var worlds: Array[Planet] = []
	for seed_offset in [0,193,817]:
		for kind in Planet.TITLES.size():
			var world := Planet.new()
			world.generate((Planet.DEFAULT_SEED+seed_offset) ^ Planet.SEED_MASK[kind],kind)
			if seed_offset==0:
				worlds.append(world)
				var repeat := Planet.new()
				repeat.generate(world.world_seed,kind)
				check(repeat.cells==world.cells and repeat.liquid_amount==world.liquid_amount,"Reproducible planet %d"%kind)
			inspect_world(world,samples)
	check(samples.size()==Planet.LIQUIDS.size(),"Every liquid occurs in the generated pools")
	var game := Game.new()
	game.isolated = true
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	for id: int in Planet.LIQUIDS:
		if samples.has(id):
			test_swim(game,samples[id][0],samples[id][1],id)
	for world in worlds:
		game.planet = world
		game._bind_world()
		var id: int = CORE_IDS[world.kind]
		var tile := core_tile(world,id)
		game.pilot.position = Planet.center(tile)
		game.view.snap()
		game.pointer = Planet.center(tile)-game.view.cam
		var item := int(Planet.LIQUIDS[id].item)
		var before := game.bag.counts[item]
		game.liquid_action(false)
		check(game.bag.counts[item]==before+1 and world.at(tile.x,tile.y)==Planet.AIR,"Collect core liquid %d"%id)
		game.liquid_kind = Planet.LIQUIDS.keys().find(id)
		game.liquid_action(true)
		check(world.liquid_at(tile.x,tile.y)==id and game.bag.counts[item]==before,"Place core liquid %d"%id)
	test_access_and_flow(game,worlds)
	test_save(game,worlds)
	print("LIQUID: %d/%d checks passed"%[checks-failures,checks])
	game.finish(int(failures>0))
