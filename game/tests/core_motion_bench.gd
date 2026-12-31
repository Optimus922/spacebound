extends SceneTree

# Run headless at --fixed-fps 60. The intervals include instrumentation and
# overlap (e.g. tick is part of physics). No GPU or present time is measured.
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
	var liquid_count := 0
	var frames := 0
	var post_frames := 0
	var post := 0
	var live := 0

	func _prize() -> void:
		post = Time.get_ticks_usec()
		super()

	func _particles() -> void:
		super()
		post = Time.get_ticks_usec()-post
		post_frames += 1

	func _weather() -> void:
		var start := Time.get_ticks_usec()
		super()
		live = Time.get_ticks_usec()-start

	func tick(dt: float) -> void:
		var start := Time.get_ticks_usec()
		super(dt)
		lights = Time.get_ticks_usec()-start

	func _draw() -> void:
		var start := Time.get_ticks_usec()
		flora = 0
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
		super(x,y,p)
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

# Render-loop intervals can span zero or several physics ticks. Sample the
# process signal separately and never infer FPS from fixed simulation steps.
var realtime := false
var measuring := false
var last_process := 0
var intervals: Array[int] = []

func sample_process() -> void:
	if not measuring:
		return
	var now := Time.get_ticks_usec()
	if last_process:
		intervals.append(now-last_process)
	last_process = now

func run() -> void:
	var headless := DisplayServer.get_name()=="headless"
	var args := OS.get_cmdline_user_args()
	realtime = "--window-bench" in args or "--interval-check" in args
	if realtime:
		if ("--window-bench" in args)==headless or ("--interval-check" in args)!=headless:
			push_error("Use --window-bench with a window or --interval-check headless, without --fixed-fps")
			quit(1)
			return
		process_frame.connect(sample_process)
		print("mode=", "HEADLESS INTERVAL CHECK ONLY" if headless else "WINDOW PROCESS INTERVALS",
			" display=",DisplayServer.get_name()," logical=",View.VIEW_SIZE,
			" physics_hz=",Engine.physics_ticks_per_second," max_fps=",Engine.max_fps)
	elif not headless:
		push_error("Use --window-bench for real-time measurements")
		quit(1)
		return
	seed(73109)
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
	var ok := w.world_seed == 73109
	var routes := ["core","cross","surface","edit"] if View.VIEW_WIDTH == 1280 else ["core","cross"]
	for route in routes:
		if not await sweep(g,v,w,ground,route):
			ok = false
			break
	if not realtime:
		var probe := {}
		ok = refill_probe(w,probe) and ok
		report(probe)
	if not ok:
		push_error("Seed, draw, crossing, edit, simulation or refill mismatch")
	else:
		print("MOTION PASS")
	g.finish(int(not ok))

func sweep(g: TimedGame, v: TimedView, w: TimedPlanet, ground: TimedGround, route: String) -> bool:
	var anchor := Planet.center(Planet.HEART)-Vector2(0,8)
	if route=="cross":
		anchor = Planet.center(Vector2i(Planet.HOME+170,230))
	elif route=="surface" or route=="edit":
		anchor = Planet.ORIGIN-Vector2(0,16)
	g.pilot.hurt_time = 100
	g.pilot.position = anchor
	var samples := {}
	var count := 0
	var frames := v.frames
	var posts := v.post_frames
	var separate := "foreground" in v
	var previous := Vector2i.ZERO
	var coverage := 0
	var rebuilds := 0
	var peak := 0
	var trace := 0
	intervals.clear()
	last_process = 0
	for i in range(-60,600):
		if realtime and i==0:
			measuring = true
		var start := Time.get_ticks_usec()
		w.simulation = 0
		ground.follow_us = 0
		var offset := 300-absi(posmod(i*2,1200)-600)
		g.pilot.position = anchor+Vector2(offset,0)
		if route=="cross":
			g.pilot.position = anchor+Vector2(i*4,160-absi(posmod(i*2,640)-320))
		g.pilot.velocity = Vector2.ZERO
		if i==-60:
			v.snap()
		var changed := route=="edit" and i>=0 and i%6==0
		if changed:
			# Exercise the same packed world and collision refresh as local building,
			# independent of inventory, reach and input timing.
			var x := Planet.HOME
			var y := Planet.SEA-5
			w.write(x,y,Planet.CRYSTAL if i%12==0 else Planet.AIR)
			w.walls[y*w.cols+x] = Planet.GLASS if i%12==0 else 0
			ground.refresh(y)
		await physics_frame
		var elapsed := Time.get_ticks_usec()-start
		if realtime:
			if i<0:
				frames = v.frames
				posts = v.post_frames
			continue
		var block := Vector2i(v.cam/512.0)
		if i==-60:
			print("cold ",route," frame_us=",elapsed," draw_us=",v.draw_us+(v.post if separate else 0)," terrain_us=",v.terrain)
		if i<0:
			frames = v.frames
			posts = v.post_frames
			previous = block
			continue
		count += v.liquid_count
		coverage += (v.last_x-v.first_x)*(v.last_y-v.first_y)
		trace = hash([trace,v.cam,v.liquid_count])
		var results := {"frame":elapsed,"physics":g.physics,"save":g.save_us,"ground":ground.follow_us,
			"lights":v.lights,"draw":v.draw_us+(v.post if separate else 0),"post":v.post,"weather":v.live,"terrain":v.terrain,
			"caves":v.caves,"walls":v.walls,"flora":v.flora}
		if block!=previous:
			results.boundary = elapsed
		previous = block
		if changed:
			results.edit = elapsed
		if w.simulation:
			results.simulation = w.simulation
		if "rebuilt_rows" in v:
			rebuilds += v.get("rebuilt_rows")
			peak = maxi(peak,v.get("rebuilt_rows"))
			if v.get("rebuilt_rows")>0:
				results.rebuild = elapsed
		for key in results:
			if not samples.has(key):
				samples[key] = []
			samples[key].append(results[key])
	if realtime:
		measuring = false
		if intervals.is_empty():
			return false
		var elapsed_us := 0
		for us in intervals:
			elapsed_us += us
		# The engine consumes --fixed-fps before OS.get_cmdline_args().
		# Reject runs where simulated time overtakes the wall clock.
		if elapsed_us < 9500000:
			push_error("Invalid real-time sample. Run without --fixed-fps at 60 physics ticks/s.")
			return false
		print("route=",route," seed=",w.world_seed," warmup_ticks=60 ticks=600 draws=",v.frames-frames,
			" edits=",100 if route=="edit" else 0," window=",root.size," viewport=",root.get_visible_rect().size,
			" vsync=",DisplayServer.window_get_vsync_mode()," refresh_hz=",DisplayServer.screen_get_refresh_rate(root.current_screen),
			" elapsed_ms=%.3f process_fps=%.2f"%[elapsed_us*.001,intervals.size()*1e6/elapsed_us])
		report({"process_interval":intervals})
		return v.frames>frames and v.post_frames-posts==v.frames-frames
	print("route=",route," width=",View.VIEW_WIDTH," seed=",w.world_seed," draws=",v.frames-frames,
		" liquid=",count," coverage=",coverage," trace=",trace," rows=",rebuilds," peak=",peak)
	report(samples)
	return v.post_frames-posts==600 and v.frames-frames==600 and samples.get("simulation",[]).size()==200 \
		and (route!="core" or count>0) and (route!="cross" or samples.has("boundary")) \
		and (route!="edit" or samples.get("edit",[]).size()==100)

func report(samples: Dictionary) -> void:
	for key in samples:
		var times: Array = samples[key]
		times.sort()
		var total := 0
		var over := 0
		for us in times:
			total += us
			over += int(us>16670)
		var n := times.size()
		print("%s n=%d mean=%.3f p95=%.3f p99=%.3f max=%.3f over=%d (%.2f%%) ms" % [
			key,n,total*.001/n,times[ceili(.95*n)-1]*.001,times[ceili(.99*n)-1]*.001,
			times[-1]*.001,over,100.0*over/n])
		if key=="frame":
			print("sorted_us=",JSON.stringify(times))
