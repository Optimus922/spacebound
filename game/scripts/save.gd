extends RefCounted

const Planet = preload("res://scripts/planet.gd")
const Inventory = preload("res://scripts/inventory.gd")
const VERSION = 1
const MAIN = "user://tidewake_01.sav"
var file := MAIN
var recovered := false
var blocked := false

func read() -> Dictionary:
	var found := false
	for suffix in ["", ".bak", ".tmp"]:
		if not FileAccess.file_exists(file + suffix):
			continue
		found = true
		var handle := FileAccess.open(file + suffix, FileAccess.READ)
		if not handle:
			continue
		if handle.get_length() < 20 or handle.get_length() > 2000000:
			continue
		var state = handle.get_var(false)
		handle.close()
		if valid(state):
			recovered = suffix != ""
			return state
	blocked = found
	return {}

func valid(state) -> bool:
	if not state is Dictionary or state.get("version") != VERSION:
		return false
	var types := {"seed":TYPE_INT, "cells":TYPE_PACKED_BYTE_ARRAY, "trees":TYPE_DICTIONARY,
		"herbs":TYPE_DICTIONARY, "opened":TYPE_ARRAY, "defeated":TYPE_DICTIONARY,
		"counts":TYPE_PACKED_INT32_ARRAY, "pos":TYPE_VECTOR2, "hp":TYPE_INT, "time":TYPE_FLOAT,
		"energy":TYPE_FLOAT, "repaired":TYPE_BOOL, "shake":TYPE_BOOL, "slot":TYPE_INT}
	for key in types:
		if typeof(state.get(key)) != types[key]:
			return false
	if state.cells.size() != Planet.W * Planet.H or state.opened.size() != 3:
		return false
	if state.counts.size() != Inventory.NAMES.size() or state.slot not in range(10):
		return false
	if not is_finite(state.time) or state.time < 0 or not is_finite(state.energy):
		return false
	if not Rect2(0,0,Planet.W*Planet.T,Planet.H*Planet.T).has_point(state.pos):
		return false
	for id in state.cells:
		if id > Planet.PAD:
			return false
	if state.has("walls"):
		if not state.walls is PackedByteArray or state.walls.size() != Planet.W * Planet.H:
			return false
		for id in state.walls:
			if id and id not in [Planet.EARTH,Planet.ROCK,Planet.WOOD,Planet.GLASS,Planet.ALLOY]:
				return false
	for n in state.counts:
		if n < 0 or n > 10000000:
			return false
	for x in state.trees:
		if not x is int or x < 0 or x >= Planet.W or state.trees[x] not in range(6):
			return false
	for item in state.opened:
		if not item is bool:
			return false
	return true

func restore(game, state: Dictionary) -> void:
	var world: Planet = game.planet
	world.generate(state.get("seed",Planet.DEFAULT_SEED))
	game.pilot.position = Planet.ORIGIN
	if state.is_empty():
		return
	world.cells = state.cells
	world.walls = state.get("walls",world.walls)
	world.trees = state.trees
	world.herbs = state.herbs
	world.opened = state.opened
	world.defeated = state.defeated
	game.bag.counts = state.counts
	game.repaired = state.repaired
	game.shaking = state.shake
	game.elapsed = state.time
	game.slot = state.slot
	if state.hp > 0:
		game.pilot.position = state.pos
		game.pilot.hp = mini(100,state.hp)
		game.pilot.energy = clampf(state.energy,0,100)
	game.pilot.boosted = state.counts[13] > 0

func commit(game) -> bool:
	if blocked:
		return false
	var w: Planet = game.planet
	var state := {"version":VERSION,"seed":w.world_seed,"cells":w.cells,"walls":w.walls,"trees":w.trees,
		"herbs":w.herbs,"opened":w.opened,"defeated":w.defeated,"counts":game.bag.counts,
		"repaired":game.repaired,"shake":game.shaking,"time":game.elapsed,"slot":game.slot,
		"pos":game.pilot.position,"hp":game.pilot.hp,"energy":game.pilot.energy}
	var temp := file + ".tmp"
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
	if dir.file_exists(file):
		if recovered:
			if dir.remove(file) != OK:
				return false
		else:
			if dir.file_exists(file + ".bak") and dir.remove(file + ".bak") != OK:
				return false
			if dir.rename(file,file + ".bak") != OK:
				return false
	if dir.rename(temp,file) != OK:
		return false
	recovered = false
	return true
