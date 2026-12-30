extends SceneTree

# Run headless at --fixed-fps 60. The intervals include instrumentation and
# overlap (e.g. liquid is part of terrain). No GPU or present time is measured.
const Game = preload("res://scripts/game.gd")
const Planet = preload("res://scripts/planet.gd")
const View = preload("res://scripts/view.gd")

class TimedPlanet extends Planet:
	var simulation := 0
	func simulate_liquids(tick: int, cx: int, cy: int) -> void:
		var start := Time.get_ticks_usec()
		super(tick,cx,cy)
		simulation = Time.get_ticks_usec()-start

class TimedSave extends Game.SaveData:
	func _restore_world(_state: Dictionary, world_id: int, _version: int) -> Planet:
		var w := TimedPlanet.new()
		w.generate(Planet.DEFAULT_SEED,world_id)
		return w

class TimedView extends View:
	var draw_us := 0
	var terrain := 0
	var caves := 0
	var flora := 0
	var walls := 0
	var lights := 0
	var liquids := 0
	var liquid_count := 0
	var frames := 0

	func tick(dt: float) -> void:
		var start := Time.get_ticks_usec()
		super(dt)
		lights = Time.get_ticks_usec()-start

	func _draw() -> void:
		var start := Time.get_ticks_usec()
		liquids = 0
		liquid_count = 0
		super()
		draw_us = Time.get_ticks_usec()-start
		frames += 1

	func _terrain() -> void:
		var start := Time.get_ticks_usec()
		super()
		terrain = Time.get_ticks_usec()-start

	func _caves() -> void:
		var start := Time.get_ticks_usec()
		super()
		caves = Time.get_ticks_usec()-start

	func _flora() -> void:
		var start := Time.get_ticks_usec()
		super()
		flora = Time.get_ticks_usec()-start

	func _walls() -> void:
		var start := Time.get_ticks_usec()
		super()
		walls = Time.get_ticks_usec()-start

	func _liquid(x: int, y: int, p: Vector2) -> void:
		var start := Time.get_ticks_usec()
		super(x,y,p)
		liquids += Time.get_ticks_usec()-start
		liquid_count += 1

class TimedGround extends Game.Ground:
	var follow_us := 0
	func follow(p: Vector2, force := false) -> void:
		var start := Time.get_ticks_usec()
		super(p,force)
		follow_us += Time.get_ticks_usec()-start

class TimedGame extends Game:
	var physics := 0
	var save_us := 0
	func _physics_process(dt: float) -> void:
		var start := Time.get_ticks_usec()
		super(dt)
		physics = Time.get_ticks_usec()-start

	func _tick_autosave(dt: float) -> void:
		var start := Time.get_ticks_usec()
		super(dt)
		save_us = Time.get_ticks_usec()-start

func _initialize() -> void:
	call_deferred("run")

# Pair two checkerboard passes with and without a 3x3 hole. The difference
# includes the resulting flow as well as the replenishment of source cells.
func refill_probe(w: TimedPlanet, samples: Dictionary) -> bool:
	var tile := Vector2i(Planet.HOME+11,Planet.POOL+1)
	for i in 60:
		for label in ["settled_pair","refill_pair"]:
			if label=="refill_pair":
				for y in range(tile.y-1,tile.y+2):
					for x in range(tile.x-1,tile.x+2):
						w.write(x,y,Planet.AIR)
			var start := Time.get_ticks_usec()
			w.simulate_liquids(12*i,tile.x,tile.y)
			w.simulate_liquids(12*i+3,tile.x,tile.y)
			var elapsed := Time.get_ticks_usec()-start
			if not samples.has(label):
				samples[label] = []
			samples[label].append(elapsed)
			for y in range(tile.y-1,tile.y+2):
				for x in range(tile.x-1,tile.x+2):
					if w.at(x,y)!=Planet.MAGMA or w.liquid_amount[y*w.cols+x]!=255:
						return false
	return true

func run() -> void:
	var g := TimedGame.new()
	g.isolated = true
	var v := TimedView.new()
	g.storage = TimedSave.new()
	var ground := TimedGround.new()
	g.view.free()
	g.view = v
	g.ground.free()
	g.ground = ground
	root.add_child(g)
	await physics_frame
	var w: TimedPlanet = g.planet
	g.pilot.hurt_time = 100
	g.pilot.position = Planet.center(Planet.HEART)-Vector2(0,8)
	g.view.snap()
	var samples := {}
	var count := 0
	var frames := v.frames
	var benchmark_start := Time.get_ticks_usec()
	# Repeat a fixed sweep across the sanctuary at 120 px/s. Drive position
	# directly so collisions, recoil and AI cannot change the timed route.
	for i in range(-60,600):
		var start := Time.get_ticks_usec()
		w.simulation = 0
		ground.follow_us = 0
		g.pilot.position = Planet.center(Planet.HEART)+Vector2(300-absi(posmod(i*2,1200)-600),-8)
		g.pilot.velocity = Vector2.ZERO
		await physics_frame
		var elapsed := Time.get_ticks_usec()-start
		if i<0:
			frames = v.frames
			continue
		count += v.liquid_count
		var results := {"frame":elapsed,"physics":g.physics,"save":g.save_us,"ground":ground.follow_us,
			"lights":v.lights,"draw":v.draw_us,"terrain":v.terrain,"liquid":v.liquids,
			"caves":v.caves,"walls":v.walls,"flora":v.flora}
		if w.simulation:
			results.simulation = w.simulation
		for key in results:
			if not samples.has(key):
				samples[key] = []
			samples[key].append(results[key])
	var benchmark_elapsed := Time.get_ticks_usec()-benchmark_start
	print("draws=",v.frames-frames," liquid tiles=",count," seed=",w.world_seed)
	print("elapsed_ms=%.3f total_frames=%d" % [benchmark_elapsed*.001,v.frames-frames])
	var ok: bool = v.frames-frames==600 and count>0 and samples.get("simulation",[]).size()==200
	ok = refill_probe(w,samples) and ok
	for key in samples:
		var times: Array = samples[key]
		times.sort()
		var mean: float = times.reduce(func(a,b): return a+b)*.001/times.size()
		print("%s n=%d mean=%.3f p95=%.3f max=%.3f ms" % [key,times.size(),
			mean,times[ceili(.95*times.size())-1]*.001,times[-1]*.001])
	if not ok:
		push_error("Expected 600 draws, visible liquid, 200 simulation steps and full source recovery")
	g.finish(int(not ok))
