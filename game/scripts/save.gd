extends RefCounted

const Planet = preload("res://scripts/planet.gd")
const Inventory = preload("res://scripts/inventory.gd")
const Cabin = preload("res://scripts/cabin.gd")
const VERSION = 9
const MAIN = "user://tidewake_01.sav"
var file := MAIN
var recovered := false
var blocked := false
var _writer := Thread.new()

func read() -> Dictionary:
	finish_autosave()
	var found := false
	for suffix in ["", ".bak", ".tmp"]:
		if not FileAccess.file_exists(file + suffix):
			continue
		found = true
		var handle := FileAccess.open(file + suffix, FileAccess.READ)
		if not handle:
			continue
		# Three byte planes per world: terrain, walls and liquid volume.
		if handle.get_length() < 20 or handle.get_length() > 3*Planet.TITLES.size()*Planet.W*Planet.H+2000000:
			continue
		var state = handle.get_var(false)
		handle.close()
		if valid(state):
			recovered = suffix != ""
			return state
	blocked = found
	return {}

func valid(state) -> bool:
	if not state is Dictionary or state.get("version") not in [1,2,3,4,5,6,7,8,VERSION]:
		return false
	if state.version>=8 and not Cabin.valid(state.get("cabin")):
		return false
	for key in ["intro_pending","guide_enabled","guide_moved"]:
		if state.has(key) and not state[key] is bool:
			return false
	if state.version>=5:
		if not state.get("world_id") is int or state.world_id not in range(Planet.TITLES.size()):
			return false
		if not state.get("visited") is Dictionary or state.visited.has(state.world_id):
			return false
		if state.world_id!=Planet.FOREST and not state.visited.has(Planet.FOREST):
			return false
		if not state.get("oxygen") is float or not is_finite(state.oxygen) or state.oxygen<0 or state.oxygen>100:
			return false
		for id in state.visited:
			if not id is int or id not in range(Planet.TITLES.size()) or not state.visited[id] is Dictionary:
				return false
			if not _valid_world(state.visited[id],state.version,id):
				return false
	elif state.version >= 2:
		if not state.get("frost") is bool or not state.get("other") is Dictionary:
			return false
		if state.frost and state.other.is_empty():
			return false
		if not state.other.is_empty() and not _valid_world(state.other,state.version):
			return false
	var types := {"counts":TYPE_PACKED_INT32_ARRAY, "pos":TYPE_VECTOR2, "hp":TYPE_INT, "time":TYPE_FLOAT,
		"energy":TYPE_FLOAT, "repaired":TYPE_BOOL, "shake":TYPE_BOOL, "slot":TYPE_INT}
	for key in types:
		if typeof(state.get(key)) != types[key]:
			return false
	if state.version>=8 and state.cabin.inside and (state.hp<=0 or state.pos.distance_to(Planet.LANDER)>=58):
		return false
	var expected_slots := Inventory.NAMES.size() if state.version>=7 else 27 if state.version>=6 else 24 if state.version>=4 else 16
	var slots_ok: bool = state.counts.size()==expected_slots or \
		(state.version>=7 and state.counts.size() in [29,35,36,41])
	if state.version>=6:
		var sizes := [Inventory.GUNS.size()] if state.version>=7 else [7,9]
		if not state.get("weapons") is Array or state.weapons.size() not in sizes:
			return false
		for owned in state.weapons:
			if not owned is bool:
				return false
		if not state.get("equipped") is int or state.equipped not in range(state.weapons.size()):
			return false
		if not state.weapons[0] or not state.weapons[state.equipped]:
			return false
	if not slots_ok or state.slot not in range(Inventory.NAMES.size()):
		return false
	if not state.get("panels",1) is int or state.get("panels",1) not in range(8):
		return false
	if not state.get("hybrids",false) is bool or not state.get("shake_opt_in",false) is bool:
		return false
	if state.version>=6 and state.has("gear") and not Inventory.Gear.valid(state.gear):
		return false
	if state.version>=6 and state.has("pick_width"):
		var widest := Inventory.pick_tier(state.counts)+1
		if not state.pick_width is int or state.pick_width<1 or state.pick_width>widest:
			return false
	if not is_finite(state.time) or state.time < 0 or not is_finite(state.energy):
		return false
	var size := Vector2(Planet.W,Planet.H) if state.version>=4 else Vector2(Planet.OLD_W,Planet.OLD_H)
	if not Rect2(Vector2.ZERO,size*Planet.T).has_point(state.pos):
		return false
	for n in state.counts:
		if n < 0 or n > 10000000:
			return false
	return _valid_world(state,state.version,state.world_id if state.version>=5 else Planet.FOREST)

func _valid_world(state: Dictionary, version: int, world_id := Planet.FOREST) -> bool:
	var current := version>=4
	var width := Planet.W if current else Planet.OLD_W
	var height := Planet.H if current else Planet.OLD_H
	if current and (state.get("generation")!=Planet.GENERATOR or state.get("heritage") not in [-1,0,1] or not state.get("attuned") is bool):
		return false
	if version==3 and state.get("generation") not in [0,1]:
		return false
	if world_id>=Planet.FORGE and version<7:
		return false
	if world_id>=Planet.OCEAN and state.get("heritage")!=-1:
		return false
	var types := {"seed":TYPE_INT, "cells":TYPE_PACKED_BYTE_ARRAY, "trees":TYPE_DICTIONARY,
		"herbs":TYPE_DICTIONARY, "opened":TYPE_ARRAY, "defeated":TYPE_DICTIONARY}
	for key in types:
		if typeof(state.get(key)) != types[key]:
			return false
	if version>=6:
		var prize = state.get("prize",Vector2i.ZERO)
		var claimed = state.get("prize_claimed",false)
		if not prize is Vector2i or not claimed is bool:
			return false
		if prize!=Vector2i.ZERO and (claimed or prize.x<2 or prize.x>=width-2 or prize.y<Planet.CORE_TOP or prize.y>=Planet.POOL):
			return false
		if not state.get("caches") is Dictionary or state.caches.size()>512:
			return false
		for p in state.caches:
			if not p is Vector2i or p.x<5 or p.x>=width-5 or p.y<8 or p.y>=Planet.CORE_TOP:
				return false
			var entry = state.caches[p]
			if not entry is Dictionary or not entry.get("opened") is bool:
				return false
			for key in ["style","tier"]:
				if not entry.get(key) is int or entry[key] not in range(3):
					return false
	if state.cells.size() != width * height or state.opened.size() != 3:
		return false
	if state.has("liquid_amount") and (not state.liquid_amount is PackedByteArray or state.liquid_amount.size()!=width*height):
		return false
	var amounts: PackedByteArray = state.get("liquid_amount",PackedByteArray())
	for i in state.cells.size():
		var id: int = state.cells[i]
		if id>Planet.PETROLEUM:
			return false
		if not current and id>Planet.PAD:
			return false
		if not amounts.is_empty() and (amounts[i]>0)!=Planet.LIQUIDS.has(id):
			return false

	if state.has("walls"):
		if not state.walls is PackedByteArray or state.walls.size() != width * height:
			return false
		for id in state.walls:
			if id and not Planet.terrain(id) and id not in [Planet.WOOD,Planet.GLASS,Planet.ALLOY]:
				return false
	for x in state.trees:
		if not x is int or x < 0 or x >= width or state.trees[x] not in range(6):
			return false
	for item in state.opened:
		if not item is bool:
			return false
	return true

func _restore_world(state: Dictionary, world_id: int, version: int) -> Planet:
	var world := Planet.new()
	world.generate(state.get("seed",Planet.DEFAULT_SEED),world_id,Planet.GENERATOR,state.is_empty())
	if state.is_empty():
		return world
	var small := version < 4
	var heritage: int = 0 if version<3 else state.generation if small else state.heritage
	if heritage>=0:
		var district := Planet.new()
		district.generate(world.world_seed,world_id,heritage)
		if small:
			district.cells = state.cells
			district.walls = state.get("walls",district.walls)
			district.trees = state.trees
			district.herbs = state.herbs
		world.inherit_district(district)
	world.opened = state.opened
	world.defeated = state.defeated
	world.attuned = not small and state.attuned
	world.prize = state.get("prize",Vector2i.ZERO) if version>=6 else Vector2i.ZERO
	world.prize_claimed = version>=6 and state.get("prize_claimed",false)
	if not small:
		world.cells = state.cells
		if state.has("liquid_amount"):
			world.liquid_amount = state.liquid_amount
		else:
			for i in world.cells.size():
				world.liquid_amount[i] = 255 if Planet.LIQUIDS.has(int(world.cells[i])) else 0
		world.walls = state.get("walls",world.walls)
		world.trees = state.trees
		world.herbs = state.herbs
	if version>=6:
		world.caches = state.caches.duplicate(true)
	else:
		# Survey only after restoring all edits. Never excavate an existing save.
		world.scatter_caches(false)
	return world

func restore(game, state: Dictionary) -> void:
	var version: int = state.get("version",1)
	game.cabin = Cabin.new()
	if version>=8:
		game.cabin.restore(state.cabin)
	var id: int = state.world_id if version>=5 else int(version>=2 and state.get("frost",false))
	game.planet = _restore_world(state,id,version)
	game.visited.clear()
	game.pilot.reset_dive()
	game.pilot.position = Planet.ORIGIN
	game.intro_pending = state.get("intro_pending",false) and id==Planet.FOREST and not state.get("repaired",false)
	game.guide.enabled = state.get("guide_enabled",true)
	game.guide.moved = state.get("guide_moved",not state.is_empty())
	if state.is_empty():
		return
	if version>=5:
		for key in state.visited:
			game.visited[key] = _restore_world(state.visited[key],key,version)
	elif version>=2 and not state.other.is_empty():
		game.visited[1-id] = _restore_world(state.other,1-id,version)
	game.bag.gear = Inventory.Gear.new()
	if version>=6 and state.has("gear"):
		game.bag.gear.owned = state.gear.owned
		game.bag.gear.worn = state.gear.worn.duplicate()
	game.pilot.gear = game.bag.gear
	game.bag.weapons = state.weapons.duplicate() if version>=6 else Inventory.new().weapons
	while game.bag.weapons.size()<Inventory.GUNS.size():
		game.bag.weapons.append(false)
	game.bag.equipped = state.equipped if version>=6 else 0
	game.bag.counts = state.counts.duplicate()
	game.bag.counts.resize(Inventory.NAMES.size())
	# Original saves already record the pick. Grant its full footprint on first load.
	game.bag.pick_width = state.get("pick_width",game.bag.max_width()) if version>=6 else game.bag.max_width()
	game.repaired = state.repaired
	game.panels = state.get("panels",1)
	game.shaking = state.shake and state.get("shake_opt_in",false)
	game.bag.hybrids = version>=6 and state.get("hybrids",false)
	var forge: Planet = game.planet if id==Planet.FORGE else game.visited.get(Planet.FORGE)
	var arcane: Planet = game.planet if id==Planet.ARCANE else game.visited.get(Planet.ARCANE)
	game.bag.forge_print = forge!=null and forge.prize_claimed
	game.bag.arcane_print = arcane!=null and arcane.prize_claimed
	# Older v6 saves only tracked the Warden reward in the shared inventory.
	if game.bag.hybrids:
		var forest: Planet = game.planet if id==Planet.FOREST else game.visited[Planet.FOREST]
		var record: Dictionary = state if id==Planet.FOREST else state.visited[Planet.FOREST]
		if not record.has("prize_claimed") and forest.prize==Vector2i.ZERO and forest.attuned and not forest.opened.has(false):
			forest.prize_claimed = true
	game.elapsed = state.time
	game.slot = state.slot
	if state.hp > 0:
		game.pilot.position = state.pos
		if state.version < 4:
			game.pilot.position.x += Planet.SHIFT*Planet.T
		game.pilot.hp = mini(100,state.hp)
		game.pilot.energy = clampf(state.energy,0,100)
		if version>=5:
			game.pilot.oxygen = state.oxygen
			game.pilot.swimming = game.planet.submerged(game.pilot.core())
	game.pilot.boosted = state.counts[13] > 0

func _snapshot(w: Planet) -> Dictionary:
	return {"prize":w.prize,"prize_claimed":w.prize_claimed,"attuned":w.attuned,"heritage":w.heritage,"seed":w.world_seed,"generation":w.generation,"cells":w.cells,"liquid_amount":w.liquid_amount,"walls":w.walls,"trees":w.trees,
		"herbs":w.herbs,"caches":w.caches,"opened":w.opened,"defeated":w.defeated}

func _state(game, freeze := false) -> Dictionary:
	var state := _snapshot(game.planet)
	state.merge({"version":VERSION,"world_id":game.planet.kind,"oxygen":game.pilot.oxygen,
		"cabin":game.cabin.snapshot(),
		"intro_pending":game.intro_pending,"guide_enabled":game.guide.enabled,"guide_moved":game.guide.moved,
		"pick_width":game.bag.pick_width,"gear":{"owned":game.bag.gear.owned,"worn":game.bag.gear.worn},
		"counts":game.bag.counts,"weapons":game.bag.weapons,"equipped":game.bag.equipped,
		"panels":game.panels,"hybrids":game.bag.hybrids,"shake_opt_in":true,
		"repaired":game.repaired,"shake":game.shaking,"time":game.elapsed,"slot":game.slot,
		"pos":game.pilot.position,"hp":game.pilot.hp,"energy":game.pilot.energy})
	if freeze:
		state = state.duplicate(true)
	# Inactive planets are read-only until travel joins the writer.
	var visited := {}
	for id in game.visited:
		visited[id] = _snapshot(game.visited[id])
	state.visited = visited
	return state

func saving() -> bool:
	return _writer.is_started()

func save_ready() -> bool:
	return saving() and not _writer.is_alive()

func start_autosave(game) -> bool:
	if blocked or saving():
		return false
	var snapshot := _state(game,true)
	return _writer.start(_write.bind(snapshot,file,recovered))==OK

func finish_autosave() -> bool:
	if not saving():
		return true
	var success := bool(_writer.wait_to_finish())
	if success:
		recovered = false
	return success

func commit(game) -> bool:
	# Manual saves, travel and exit must supersede any older snapshot.
	finish_autosave()
	if blocked or not _write(_state(game),file,recovered):
		return false
	recovered = false
	return true

static func _write(state: Dictionary, path: String, from_backup: bool) -> bool:
	var temp := path + ".tmp"
	var handle := FileAccess.open(temp,FileAccess.WRITE)
	if not handle:
		return false
	handle.store_var(state, false)
	handle.flush()
	var status := handle.get_error()
	handle.close()
	if status != OK:
		return false
	# Never replace the last readable backup with a damaged primary.
	var dir := DirAccess.open("user://")
	if dir.file_exists(path):
		if from_backup:
			if dir.remove(path) != OK:
				return false
		else:
			if dir.file_exists(path + ".bak") and dir.remove(path + ".bak") != OK:
				return false
			if dir.rename(path,path + ".bak") != OK:
				return false
	if dir.rename(temp,path) != OK:
		return false
	return true
