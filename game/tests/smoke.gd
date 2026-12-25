extends SceneTree

const Game = preload("res://scripts/game.gd")
const Planet = preload("res://scripts/planet.gd")
const SaveData = preload("res://scripts/save.gd")
var g: Game
var failed := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(label)

func press(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	g._input(ev)

func aim(tile: Vector2i) -> void:
	g.pointer = Planet.center(tile)-g.view.cam
	g.work.cooldown = 0

func dig(tile: Vector2i) -> void:
	aim(tile)
	g.work.select(0)
	for i in 42:
		g.work.update(1.0/60,true,false,i==0)
		var id := g.planet.wall(tile.x,tile.y) if g.work.background else g.planet.at(tile.x,tile.y)
		if id == 0:
			break
	g.work.update(1.0/60,false,false,false)

func gather(id: int, need: int) -> void:
	for x in range(Planet.HOME-16, Planet.HOME+14):
		for y in range(Planet.SEA+1,Planet.SEA+7):
			if g.planet.at(x,y) != id or g.planet.protected(x,y):
				continue
			g.pilot.position = Vector2(x*16+8,g.planet.surface[x]*16)
			g.view.snap()
			dig(Vector2i(x,y))
			if g.bag.counts[Planet.DROPS[id]]>=need:
				return

func test_persistence() -> void:
	var data := SaveData.new()
	data.file = "user://tidewake-test-%s.sav" % Time.get_ticks_usec()
	check(data.read().is_empty(),"Empty save")
	check(data.commit(g),"First save")
	var loaded := data.read()
	check(not loaded.is_empty(),"State is valid")
	if not loaded.is_empty():
		var clone := Game.new()
		data.restore(clone,loaded)
		check(clone.planet.cells == g.planet.cells,"Modified terrain restored")
		check(clone.planet.walls == g.planet.walls,"Background walls restored")
		check(clone.bag.counts == g.bag.counts,"Inventory restored")
		check(clone.planet.opened == g.planet.opened and clone.repaired,"Mission progress restored")
		check(clone.pilot.position == g.pilot.position and clone.pilot.boosted,"Pilot restored")
		check(clone.planet.defeated == g.planet.defeated,"Enemy state restored")
		for node in [clone.pilot,clone.ground,clone.view,clone.hud,clone]:
			node.free()
	check(data.commit(g),"Second save")
	var bad := FileAccess.open(data.file,FileAccess.WRITE)
	bad.store_string("broken")
	bad.close()
	check(not data.read().is_empty() and data.recovered,"Corrupt primary recovers from backup")
	check(data.commit(g) and not data.read().is_empty(),"Recovered save can be committed")
	var dir := DirAccess.open("user://")
	for suffix in ["",".bak",".tmp"]:
		if dir.file_exists(data.file+suffix):
			dir.remove(data.file+suffix)

func walk_descent() -> void:
	g.set_physics_process(false)
	var destination := Planet.center(g.planet.vaults[0])-Vector2(0,8)
	for i in 445:
		g.pilot.step(1.0/60,g.planet,1,false,false)
		await physics_frame
		if g.pilot.position.distance_to(destination) < 26:
			break
	var reached := g.pilot.position.distance_to(destination)<26
	check(reached,"Descent walk without mining, stopped at %s" % Planet.cell(g.pilot.position))
	for i in 68:
		g.pilot.step(1.0/60,g.planet,-1,false,false)
		await physics_frame
		if i==15:
			g.pilot.step(1.0/60,g.planet,-1,true,true)
	g.home()
	for i in 151:
		g.pilot.step(1.0/60,g.planet,-1,false,false)
		await physics_frame
	check(g.pilot.position.x < Planet.ORIGIN.x-300,"Auto-step on one tile ledges")
	g.home()
	g.set_physics_process(true)

func run() -> void:
	g = Game.new()
	g.isolated = true
	root.add_child(g)
	for i in 6:
		await physics_frame
	check(g.pilot.is_on_floor(),"Spawn lands on ground")
	check(g.pilot.position.distance_to(Planet.ORIGIN)<1,"Safe spawn")
	var another := Planet.new()
	another.generate(Planet.DEFAULT_SEED)
	check(another.cells==g.planet.cells,"Seed repeatability")
	press(KEY_SPACE)
	for i in 11:
		await physics_frame
	check(g.pilot.position.y < Planet.ORIGIN.y-20,"Jump")
	for i in 50:
		await physics_frame
	check(g.pilot.is_on_floor(),"Landing")
	await walk_descent()
	press(KEY_B)
	check(g.menu=="bag","Backpack opens")
	press(KEY_ENTER)
	check(g.bag.counts[12]==0,"Crafting without resources rejected")
	press(KEY_ESCAPE)
	var left := Vector2i(Planet.HOME-3,Planet.SEA-1)
	g.work.select(4)
	aim(left)
	g.work.update(.016,true,false,true)
	check(g.planet.at(left.x,left.y)==Planet.WOOD and g.bag.counts[4]==9,"Build and debit")
	await physics_frame
	var across := Vector2(-42,0)
	check(g.pilot.test_move(g.pilot.global_transform,across),"New terrain collides")
	dig(left)
	await physics_frame
	check(not g.pilot.test_move(g.pilot.global_transform,across),"Mined terrain no longer collides")
	check(g.bag.counts[4]==10,"Recover building block")
	g.work.background = true
	g.work.select(4)
	aim(left)
	g.work.update(.016,true,false,true)
	check(g.planet.wall(left.x,left.y)==Planet.WOOD and g.bag.counts[4]==9,"Back wall placed")
	check(not g.pilot.test_move(g.pilot.global_transform,across),"Walk through back wall")
	dig(left)
	check(g.planet.wall(left.x,left.y)==0 and g.bag.counts[4]==10,"Back wall dismantled")
	g.work.select(4)
	aim(left)
	g.work.update(.016,true,false,true)
	g.work.background = false
	dig(Vector2i(Planet.HOME,Planet.SEA))
	check(g.planet.at(Planet.HOME,Planet.SEA)==Planet.EARTH,"Landing pad protected")
	gather(Planet.COPPER,6)
	gather(Planet.CRYSTAL,4)
	check(g.bag.counts[10]==6 and g.bag.counts[11]==4,"First veins yield mission ingredients")
	press(KEY_B)
	press(KEY_ENTER)
	check(g.bag.counts[12]==1 and g.bag.counts[10]==0 and g.bag.counts[11]==0,"Craft and debit")
	press(KEY_B)
	g.pilot.position = Planet.BEACON
	press(KEY_E)
	check(g.repaired and g.bag.counts[12]==0,"Activate signal")
	press(KEY_M)
	check(g.menu=="map" and g.hud.chart!=null,"Map and landmarks")
	press(KEY_M)
	for i in 3:
		g.pilot.position = Planet.center(g.planet.vaults[i])-Vector2(0,8)
		press(KEY_E)
		check(g.planet.opened[i],"Vault %s" % i)
	check(g.menu=="complete" and g.bag.counts[15]==3,"Mission complete")
	press(KEY_ENTER)
	g.craft(6)
	check(g.pilot.boosted,"Jetpack installed")
	g.home()
	g.pilot.hp = 58
	press(KEY_F)
	check(g.pilot.hp==98,"Healing")
	var enemy := g.foes[0]
	enemy.position = g.pilot.position + Vector2(70,-7)
	for i in 3:
		g.work.shoot(enemy.core())
		for j in 12:
			g.work.bullets(1.0/60)
	check(g.planet.defeated.has(0) and g.foes.size()==g.planet.nests.size()-1,"Projectile hits and drops")
	check(g.pilot.energy==79,"Gun uses energy")
	g.pilot.hp = 0
	for i in 104:
		await physics_frame
	check(g.pilot.hp==100 and g.pilot.position.distance_to(Planet.ORIGIN)<1,"Death and recovery")
	test_persistence()
	press(KEY_ESCAPE)
	var before := g.elapsed
	for i in 5:
		await physics_frame
	check(g.menu=="pause" and before==g.elapsed,"Pause stops time")
	print("TIDEWAKE: ",checks-failed,"/",checks," checks passed")
	g.finish(1 if failed else 0)
