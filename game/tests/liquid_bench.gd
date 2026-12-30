extends SceneTree

# Headless CPU and save benchmark. Also runs against the pre-reservoir game.
const Game = preload("res://scripts/game.gd")
const Planet = preload("res://scripts/planet.gd")
const Inventory = preload("res://scripts/inventory.gd")
const DT := 1.0/60.0
const FRAMES := 240

class BenchGame extends Game:
	var commits := 0
	var write_us := 0
	var failed := false
	var async_start := 0

	func pump() -> void:
		if not has_method("_tick_autosave"):
			return
		var start := Time.get_ticks_usec()
		call("_tick_autosave",DT)
		if async_start==0 and storage.call("saving"):
			commits += 1
			async_start = start

	func save_game(_manual := false) -> bool:
		var start := Time.get_ticks_usec()
		var ok := storage.commit(self)
		write_us += Time.get_ticks_usec()-start
		commits += 1
		failed = failed or not ok
		return ok

func _initialize() -> void:
	call_deferred("run")

func report(label: String, samples: Array[int]) -> void:
	samples.sort()
	var total := 0
	for us in samples:
		total += us
	print("%s n=%d mean=%.3f p95=%.3f max=%.3f ms" % [label,samples.size(),
		total*.001/samples.size(),samples[ceili(.95*samples.size())-1]*.001,samples[-1]*.001])

func run() -> void:
	var game := BenchGame.new()
	game.isolated = true
	game.storage.file = "user://core-bench-%d.sav"%Time.get_ticks_usec()
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	# Only enable writes after the isolated game has initialized its own slot.
	game.isolated = false
	var args := OS.get_cmdline_user_args()
	if "--five" in args:
		for id in range(1,Planet.TITLES.size()):
			game._prepare(id)
	var width := 3 if "--held3" in args else 2 if "--held2" in args else 1
	print("worlds=%d width=%d" % [1+game.visited.size(),width])
	var world := game.planet
	var tile := Vector2i(Planet.HOME+11,Planet.POOL+1)
	game.pilot.position = Planet.center(tile)+Vector2(-54,-35)
	game.view.snap()
	game.pointer = Planet.center(tile)-game.view.cam
	game.bag.counts[Inventory.LIQUID_MODULE] = 1
	if width>1:
		game.bag.counts[20+width] = 1
		game.bag.pick_width = width
		if width==2:
			game.pointer = Vector2(tile*Planet.T)-game.view.cam
	game.slot = 0
	var center := Planet.cell(game.pilot.position)
	var idle: Array[int] = []
	var active: Array[int] = []
	var actions: Array[int] = []
	var frames: Array[int] = []
	var item: int = Planet.LIQUIDS[Planet.MAGMA].item
	var before := game.bag.counts[item]
	for i in 90:
		var start := Time.get_ticks_usec()
		world.simulate_liquids(3*i,center.x,center.y)
		if i>=10:
			idle.append(Time.get_ticks_usec()-start)
	for i in FRAMES:
		# Same 30 successful single-cell strokes in both versions. Restore
		# the test target before each stroke, outside the timed interval.
		var strike := i%8==0
		# Wide picks use held input and only the natural supply from the core.
		if strike and width==1:
			world.write(tile.x,tile.y,Planet.MAGMA)
		var start := Time.get_ticks_usec()
		game.pump()
		game.work.update(DT,strike or width>1,false,strike if width==1 else i==0)
		if strike:
			actions.append(Time.get_ticks_usec()-start)
		if i%3==0:
			var step := Time.get_ticks_usec()
			world.simulate_liquids(i,center.x,center.y)
			active.append(Time.get_ticks_usec()-step)
		frames.append(Time.get_ticks_usec()-start)
		if width>1 and game.bag.counts[item]-before!=(i/8+1)*width*width:
			if not game.failed:
				push_error("Incorrect held yield at frame %d: %d" % [i,game.bag.counts[item]-before])
			game.failed = true
		game.dust.clear()
	var release: Array[int] = []
	for i in 65:
		var start := Time.get_ticks_usec()
		game.pump()
		game.work.update(DT,false,false,false)
		release.append(Time.get_ticks_usec()-start)
	if game.async_start>0:
		if not game.storage.call("finish_autosave"):
			game.failed = true
		game.write_us += Time.get_ticks_usec()-game.async_start
	var units := game.bag.counts[item]-before
	report("idle simulation",idle)
	report("mining simulation",active)
	report("stroke incl. save",actions)
	report("work + simulation",frames)
	report("release",release)
	var saved := game.storage.read()
	var persisted: int = -1 if saved.is_empty() else saved.counts[item]-before
	print("units=%d persisted=%d writes=%d save_elapsed=%.3f ms" % [
		units,persisted,game.commits,game.write_us*.001])
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(game.storage.file+suffix):
			DirAccess.remove_absolute(game.storage.file+suffix)
	var expected_writes := 1 if game.has_method("_tick_autosave") else FRAMES/8
	game.finish(int(game.failed or units!=(FRAMES/8)*width*width or units!=persisted or game.commits!=expected_writes))
