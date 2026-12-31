extends SceneTree

# Offline: --headless --fixed-fps 60. Live: -- --window-bench, or headless
# -- --interval-check. CPU timings overlap and don't measure GPU completion.
const Game = preload("res://scripts/game.gd")
const Planet = preload("res://scripts/planet.gd")
const View = preload("res://scripts/view.gd")
const INTERVAL_BUDGET_US := 16670

class Cycle:
	var steps := 0
	var physics_us := 0
	var draws := 0
	var foregrounds := 0
	var hud_draws := 0
	var world_us := 0
	var hud_us := 0
	var last_tick := -1
	var first_tick := -1
	var drawn_tick := -1
	var terrain_us := 0
	var weather_us := 0
	var simulation_us := 0
	var rebuilt_rows := 0

class RunStats:
	var cycles: Dictionary[int,Cycle] = {}
	var intervals: Array[int] = []
	var frame_ids: Array[int] = []
	var frame_prev_ids: Array[int] = []
	var previous_frame_id := -1
	var physics_ticks: Array[int] = []
	var simulation: Array[int] = []
	var last_process := 0
	var render_start := 0
	var calls := 0
	var edits := 0

	func cycle() -> Cycle:
		var id := Engine.get_process_frames()
		if not cycles.has(id):
			cycles[id] = Cycle.new()
		return cycles[id]

	func sample_process() -> void:
		# An interval ends before this process cycle draws. Link its start cycle
		# to rendering and its end cycle to the physics already completed.
		var now := Time.get_ticks_usec()
		var frame_id := Engine.get_process_frames()
		if last_process:
			intervals.append(now-last_process)
			calls += int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			frame_ids.append(frame_id)
			frame_prev_ids.append(previous_frame_id)
		else:
			render_start = Engine.get_frames_drawn()
		previous_frame_id = frame_id
		last_process = now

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
	var stats: RunStats
	var draw_us := 0
	var terrain := 0
	var caves := 0
	var flora := 0
	var walls := 0
	var tick_us := 0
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
		if stats:
			var cycle := stats.cycle()
			cycle.foregrounds += 1
			cycle.world_us += post

	func _weather() -> void:
		var start := Time.get_ticks_usec()
		super()
		live = Time.get_ticks_usec()-start
		if stats:
			stats.cycle().weather_us += live

	func tick(dt: float) -> void:
		var start := Time.get_ticks_usec()
		super(dt)
		tick_us = Time.get_ticks_usec()-start

	func _draw() -> void:
		var start := Time.get_ticks_usec()
		flora = 0
		liquid_count = 0
		super()
		draw_us = Time.get_ticks_usec()-start
		frames += 1
		if stats:
			var cycle := stats.cycle()
			cycle.draws += 1
			cycle.drawn_tick = game.ticks
			cycle.world_us += draw_us
			cycle.terrain_us = terrain
			cycle.rebuilt_rows = rebuilt_rows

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

class OfflineView extends TimedView:
	func _liquid(x: int, y: int, p: Vector2) -> void:
		super(x,y,p)
		liquid_count += 1

class TimedHud extends Game.Hud:
	var stats: RunStats
	func _draw() -> void:
		var start := Time.get_ticks_usec()
		super()
		if stats:
			var cycle := stats.cycle()
			cycle.hud_draws += 1
			cycle.hud_us += Time.get_ticks_usec()-start

class TimedGround extends Game.Ground:
	var follow_us := 0
	func follow(p: Vector2, force := false) -> void:
		var start := Time.get_ticks_usec()
		super(p,force)
		follow_us += Time.get_ticks_usec()-start

class TimedGame extends Game:
	var physics := 0
	var save_us := 0
	var stats: RunStats
	var stop_tick := -1
	func _physics_process(dt: float) -> void:
		var start := Time.get_ticks_usec()
		super(dt)
		physics = Time.get_ticks_usec()-start
		if stats:
			stats.physics_ticks.append(physics)
			var cycle := stats.cycle()
			cycle.steps += 1
			if cycle.first_tick<0:
				cycle.first_tick = ticks
			cycle.last_tick = ticks
			cycle.physics_us += physics
			var world: TimedPlanet = planet
			if world.simulation:
				stats.simulation.append(world.simulation)
				cycle.simulation_us += world.simulation
			if ticks == stop_tick:
				set_physics_process(false)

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
var headless := false
var budget := ProcessBudget.new()

class ProcessBudget:
	var rate_missed := false
	var interval_missed := false

	# Judge each route independently, before rounding process_fps for display.
	func record(n: int, elapsed_us: int, peak_us: int) -> void:
		rate_missed = rate_missed or n*1000000 < elapsed_us*60
		interval_missed = interval_missed or peak_us>INTERVAL_BUDGET_US

	func summary(headless_check: bool) -> String:
		var rate := "NOT_MEASURED" if headless_check else ("MISSED" if rate_missed else "PASS")
		var interval := "NOT_MEASURED" if headless_check else ("MISSED" if interval_missed else "WITHIN")
		return "process_rate=%s process_interval_budget=%s display_fps=UNVERIFIED" % [rate,interval]

func empty_window() -> void:
	# Same viewport and swap settings, before constructing the game.
	for i in 15:
		await process_frame
	var stats := RunStats.new()
	stats.sample_process()
	for i in 120:
		await process_frame
		stats.sample_process()
	print("control=empty window=",root.size," viewport=",root.get_visible_rect().size)
	report_intervals(stats)

func run() -> void:
	headless = DisplayServer.get_name()=="headless"
	var args := OS.get_cmdline_user_args()
	realtime = "--window-bench" in args or "--interval-check" in args
	if realtime:
		if ("--window-bench" in args)==headless or ("--interval-check" in args)!=headless:
			push_error("Use --window-bench with a window or --interval-check headless, without --fixed-fps")
			quit(1)
			return
		print("mode=", "HEADLESS INTERVAL CHECK ONLY" if headless else "WINDOW PROCESS INTERVALS",
			" display=",DisplayServer.get_name()," logical=",View.VIEW_SIZE,
			" physics_hz=",Engine.physics_ticks_per_second," max_fps=",Engine.max_fps)
		if not headless:
			await empty_window()
	elif not headless:
		push_error("Use --window-bench for real-time measurements")
		quit(1)
		return
	seed(73109)
	var g := TimedGame.new()
	g.isolated = true
	var v := TimedView.new() if realtime else OfflineView.new()
	if realtime:
		g.hud.free()
		g.hud = TimedHud.new()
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
	var routes := ["core","cross","surface","edit"] if realtime or View.VIEW_WIDTH == 1280 else ["core","cross"]
	for route in routes:
		if realtime and not g.is_physics_processing():
			await physics_frame
			g.set_physics_process(true)
		if not await sweep(g,v,w,ground,route):
			ok = false
	if not realtime:
		var probe := {}
		ok = refill_probe(w,probe) and ok
		report(probe)
	if not ok:
		push_error("Seed, draw, crossing, edit, simulation or refill mismatch")
	elif realtime:
		print("MOTION COMPLETE routes=",routes.size()," ",budget.summary(headless))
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
	var stats := RunStats.new()
	var initial_ticks := g.ticks
	var initial_liquid := g.liquid_tick
	for i in range(-60,600):
		if realtime and i==0:
			g.stats = stats
			g.stop_tick = g.ticks+600
			v.stats = stats
			(g.hud as TimedHud).stats = stats
			process_frame.connect(stats.sample_process)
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
			stats.edits += 1
			# Exercise the same packed world and collision refresh as local building,
			# independent of inventory, reach and input timing.
			var x := Planet.HOME
			var y := Planet.SEA-5
			w.write(x,y,Planet.CRYSTAL if i%12==0 else Planet.AIR)
			w.walls[y*w.cols+x] = Planet.GLASS if i%12==0 else 0
			ground.refresh(y)
		if realtime and i==599:
			# Finish this physics step, its idle redraw and the engine frame.
			# Don't advance game simulation or change routes mid-catch-up.
			await process_frame
			await process_frame
		else:
			await physics_frame
		var elapsed := Time.get_ticks_usec()-start
		if realtime:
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
			"view_tick":v.tick_us,"draw":v.draw_us+(v.post if separate else 0),"post":v.post,"weather":v.live,"terrain":v.terrain,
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
		process_frame.disconnect(stats.sample_process)
		g.stats = null
		v.stats = null
		(g.hud as TimedHud).stats = null
		return report_live(route,w.world_seed,stats) and g.ticks-initial_ticks==660 and g.liquid_tick-initial_liquid==660
	print("route=",route," width=",View.VIEW_WIDTH," seed=",w.world_seed," draws=",v.frames-frames,
		" liquid=",count," coverage=",coverage," trace=",trace," rows=",rebuilds," peak=",peak)
	report(samples)
	return v.post_frames-posts==600 and v.frames-frames==600 and samples.get("simulation",[]).size()==200 \
		and (route!="core" or count>0) and (route!="cross" or samples.has("boundary")) \
		and (route!="edit" or samples.get("edit",[]).size()==100)

func report_intervals(stats: RunStats) -> int:
	var elapsed_us := 0
	for us in stats.intervals:
		elapsed_us += us
	if elapsed_us == 0:
		return 0
	var n := stats.intervals.size()
	var rendered := Engine.get_frames_drawn()-stats.render_start
	print("elapsed_ms=%.3f process_fps=%.2f"%[elapsed_us*.001,n*1e6/elapsed_us],
		" render_frames=",rendered,
		" draw_calls_mean=","N/A" if headless or rendered==0 else "%.2f"%(float(stats.calls)/n))
	if stats.frame_ids.size()!=stats.intervals.size() or stats.frame_prev_ids.size()!=stats.intervals.size():
		push_error("Process interval and frame-cycle trace lengths differ")
		return elapsed_us
	var over_16_67 := 0
	var over_25 := 0
	var over_33 := 0
	var adjacent_25 := 0
	var run_25 := 0
	var peak_run_25 := 0
	var zero_step_intervals := 0
	var single_step_intervals := 0
	var multi_step_intervals := 0
	var candidates: Array[Dictionary] = []
	var catchups: Array[Dictionary] = []
	for i in stats.intervals.size():
		var us := stats.intervals[i]
		over_16_67 += int(us>INTERVAL_BUDGET_US)
		over_25 += int(us>25000)
		over_33 += int(us>33334)
		run_25 = run_25+1 if us>25000 else 0
		peak_run_25 = maxi(peak_run_25,run_25)
		if i>0 and stats.intervals[i-1]>25000 and us>25000:
			adjacent_25 += 1
		var from: Cycle = stats.cycles.get(stats.frame_prev_ids[i],Cycle.new())
		var to: Cycle = stats.cycles.get(stats.frame_ids[i],Cycle.new())
		zero_step_intervals += int(to.steps==0)
		single_step_intervals += int(to.steps==1)
		multi_step_intervals += int(to.steps>1)
		var sample := {"render_cycle":stats.frame_prev_ids[i],"physics_cycle":stats.frame_ids[i],
			"interval_ms":us*.001,"physics_steps":to.steps,"physics_ms":to.physics_us*.001,
			"simulation_ms":to.simulation_us*.001,"world_ms":from.world_us*.001,
			"terrain_ms":from.terrain_us*.001,"weather_ms":from.weather_us*.001,
			"rebuild_rows":from.rebuilt_rows,"hud_ms":from.hud_us*.001,
			"render_delta":from.draws,"foreground_delta":from.foregrounds,"hud_draw_delta":from.hud_draws,
			"physics_first_tick":to.first_tick,"physics_last_tick":to.last_tick}
		if us>25000:
			candidates.append(sample)
		if to.steps>1:
			catchups.append(sample)
	candidates.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.interval_ms>b.interval_ms)
	catchups.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.interval_ms>b.interval_ms)
	print("timing_counts=",{"over_16_67":over_16_67,"over_25":over_25,"over_33_33":over_33,
		"adjacent_over_25":adjacent_25,"longest_over_25_run":peak_run_25,
		"zero_step_intervals":zero_step_intervals,"single_step_intervals":single_step_intervals,
		"multi_step_intervals":multi_step_intervals},
		" slow_samples=",JSON.stringify(candidates.slice(0,mini(3,candidates.size()))),
		" catchup_samples=",JSON.stringify(catchups.slice(0,mini(2,catchups.size()))))
	report({"process_interval":stats.intervals})
	return elapsed_us

func report_live(route: String, world_seed: int, stats: RunStats) -> bool:
	var physics := []
	var world := []
	var hud := []
	var ticks := 0
	var draws := 0
	var posts := 0
	var hud_draws := 0
	var catchups := 0
	var peak_steps := 0
	var peak_draws := 0
	var peak_hud := 0
	var active_cycles := 0
	var mismatches := 0
	for cycle: Cycle in stats.cycles.values():
		ticks += cycle.steps
		draws += cycle.draws
		posts += cycle.foregrounds
		hud_draws += cycle.hud_draws
		catchups += int(cycle.steps>1)
		peak_steps = maxi(peak_steps,cycle.steps)
		peak_draws = maxi(peak_draws,cycle.draws)
		peak_hud = maxi(peak_hud,cycle.hud_draws)
		# Mouse input can update the HUD even on a zero-step cycle.
		if cycle.hud_draws:
			hud.append(cycle.hud_us)
		if cycle.steps==0 and cycle.draws==0 and cycle.foregrounds==0:
			continue
		active_cycles += 1
		if cycle.draws!=1 or cycle.foregrounds!=1 or cycle.drawn_tick!=cycle.last_tick or cycle.hud_draws!=1:
			mismatches += 1
		physics.append(cycle.physics_us)
		world.append(cycle.world_us)
	print("route=",route," seed=",world_seed," warmup_ticks=60 ticks=",ticks," draws=",draws,
		" foregrounds=",posts," hud_draws=",hud_draws," edits=",stats.edits,
		" window=",root.size," viewport=",root.get_visible_rect().size,
		" vsync=",DisplayServer.window_get_vsync_mode()," refresh_hz=",DisplayServer.screen_get_refresh_rate(root.current_screen))
	print("active_cycles=",active_cycles," catchup_cycles=",catchups," peak_steps=",peak_steps,
		" peak_draws=",peak_draws," peak_hud=",peak_hud," mismatches=",mismatches)
	var elapsed := report_intervals(stats)
	report({"physics_tick":stats.physics_ticks,"physics_cycle":physics,"world_cycle":world,
		"hud_cycle":hud,"simulation":stats.simulation})
	# The engine consumes --fixed-fps before OS.get_cmdline_args().
	if elapsed<9500000:
		push_error("Invalid real-time sample. Run without --fixed-fps at 60 physics ticks/s.")
		return false
	budget.record(stats.intervals.size(),elapsed,stats.intervals.max())
	return ticks==600 and stats.simulation.size()==200 and mismatches==0 and draws>0 \
		and stats.edits==(100 if route=="edit" else 0)

func report(samples: Dictionary) -> void:
	for key in samples:
		var times: Array = samples[key]
		if times.is_empty():
			continue
		times.sort()
		var total := 0
		var over := 0
		for us in times:
			total += us
			over += int(us>INTERVAL_BUDGET_US)
		var n := times.size()
		print("%s n=%d mean=%.3f p95=%.3f p99=%.3f max=%.3f over=%d (%.2f%%) ms" % [
			key,n,total*.001/n,times[ceili(.95*n)-1]*.001,times[ceili(.99*n)-1]*.001,
			times[-1]*.001,over,100.0*over/n])
		if key=="frame":
			print("sorted_us=",JSON.stringify(times))
