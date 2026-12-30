extends SceneTree

const Game = preload("res://scripts/game.gd")
const Planet = preload("res://scripts/planet.gd")
const WATER := 29
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func run() -> void:
	var game := Game.new()
	game.isolated = true
	var store := game.storage
	var path := "user://autosave-test-%d.sav"%Time.get_ticks_usec()
	store.file = path
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	game.save_timer = 30
	game._tick_autosave(.1)
	check(not store.saving() and not FileAccess.file_exists(path),"Temporary mode never writes")
	game.isolated = false
	var world := game.planet
	var point := Vector2i(Planet.HOME+40,100)
	var index := point.y*world.cols+point.x
	world.write(point.x,point.y,Planet.WATER_LIQUID)
	world.walls[index] = Planet.WOOD
	world.opened[0] = false
	game.bag.counts[WATER] = 4
	game.cabin.visits[0] = 1
	game.liquid_save_delay = 1
	game._tick_autosave(.9)
	check(not store.saving(),"Collection waits for a quiet interval")
	game._tick_autosave(.2)
	check(store.saving() and not store.start_autosave(game),"Only one writer can own the slot")
	# Mutate every kind of mutable container immediately after the snapshot.
	world.write(point.x,point.y,Planet.AIR)
	world.walls[index] = Planet.AIR
	world.opened[0] = true
	game.bag.counts[WATER] += 9
	game.cabin.visits[0] = 3
	var first := store.read()
	check(not store.saving() and not first.is_empty(),"Read joins the writer")
	if not first.is_empty():
		check(first.cells[index]==Planet.WATER_LIQUID and first.liquid_amount[index]==255 and first.walls[index]==Planet.WOOD,"Terrain and fill belong to the same instant")
		check(not first.opened[0] and first.counts[WATER]==4 and first.cabin.visits[0]==1,"World, bag and cabin are frozen")
	game.save_timer = 30
	game.liquid_save_delay = .8
	game._tick_autosave(.1)
	check(store.saving(),"Long holds cannot postpone the periodic save")
	game.bag.counts[WATER] += 4
	game.liquid_save_delay = .8
	check(game.save_game(true) and not store.saving() and game.liquid_save_delay<0,"Manual save supersedes a running autosave")
	var latest := store.read()
	check(not latest.is_empty() and latest.counts[WATER]==17 and latest.cells[index]==Planet.AIR,"Newest progress is primary")
	var backup := FileAccess.open(path+".bak",FileAccess.READ)
	if backup:
		var previous = backup.get_var(false)
		backup.close()
		check(previous is Dictionary and previous.counts[WATER]==13,"Backup contains the older snapshot")
	else:
		check(false,"Expected a backup")
	store.file = path+"/missing.sav"
	check(store.start_autosave(game) and not store.finish_autosave(),"Failed write reported to caller")
	store.file = path
	check(store.start_autosave(game) and store.finish_autosave(),"Slot can retry after failure")
	game.repaired = true
	game.pilot.position = Planet.LANDER
	game.show_menu("orbit")
	game.destination = Planet.ICE
	check(store.start_autosave(game),"Start a save before departure")
	game.bag.counts[WATER] += 1
	game.depart()
	check(not store.saving() and game.menu=="flight" and game.visited.has(Planet.ICE),"Departure joins older writes before switching")
	game._arrive()
	var away := store.read()
	check(not away.is_empty() and away.world_id==Planet.ICE and away.counts[WATER]==18 and away.visited[Planet.FOREST].opened[0],"Arrival persists both worlds and latest inventory")
	game.planet.opened[1] = true
	game.pilot.position = Planet.LANDER
	game.show_menu("orbit")
	game.destination = Planet.FOREST
	game.depart()
	check(store.start_autosave(game),"Autosave before returning to a visited world")
	game._arrive()
	game.bag.counts[WATER] += 9
	game.planet.opened[2] = true
	check(not store.saving() and game.planet==world and store.start_autosave(game),"Reactivated planet accepts new edits")
	var home := store.read()
	check(not home.is_empty() and home.world_id==Planet.FOREST and home.counts[WATER]==27 and home.opened[2] and home.visited[Planet.ICE].opened[1],"Return trip keeps edits on both worlds")
	var damaged := FileAccess.open(path,FileAccess.WRITE)
	damaged.store_8(1)
	damaged.close()
	var fallback := store.read()
	check(store.recovered and not fallback.is_empty() and fallback.counts[WATER]==18,"Damaged primary falls back to pre-edit arrival")
	check(store.start_autosave(game) and store.finish_autosave() and not store.recovered,"Saving after recovery repairs primary")
	var repaired := store.read()
	check(not repaired.is_empty() and repaired.counts[WATER]==27 and not store.recovered,"Repaired primary has the newest edits")
	backup = FileAccess.open(path+".bak",FileAccess.READ)
	if backup:
		var preserved = backup.get_var(false)
		backup.close()
		check(preserved is Dictionary and preserved.counts[WATER]==18,"Repair preserves the readable backup")
	else:
		check(false,"Readable backup still present after repair")
	store.blocked = true
	check(not store.start_autosave(game) and not store.commit(game),"Unreadable slot is protected")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(path+suffix)
	print("AUTOSAVE: %d/%d checks passed"%[checks-failures,checks])
	game.finish(int(failures>0))
