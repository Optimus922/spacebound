extends SceneTree

const Game = preload("res://scripts/game.gd")
const Planet = preload("res://scripts/planet.gd")
const SaveData = preload("res://scripts/save.gd")
var g: Game
var failures := 0
var checks := 0
var gallery := ""

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func press(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	g._input(event)

func click(pos: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.position = pos+g.hud.position
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	g._input(event)
	event.pressed = false
	g._input(event)
	g.mouse_active = false

func snap(label: String) -> void:
	if gallery.is_empty():
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.resize(1600,1200,Image.INTERPOLATE_NEAREST)
	expect(image.save_png(gallery.path_join(label+".png")) == OK,"Capture "+label)

func test_save() -> void:
	var data := SaveData.new()
	data.file = "user://voyage-check-%s.sav" % Time.get_ticks_usec()
	expect(data.commit(g),"Save two worlds")
	var saved := data.read()
	if saved.is_empty():
		expect(false,"Read two worlds")
		return
	var clone := Game.new()
	data.restore(clone,saved)
	var home := clone.visited[Planet.FOREST]
	expect(clone.planet.frost and not home.frost and clone.harmonic(),"Active world, tuning and reward restored")
	expect(clone.planet.cells == g.planet.cells and home.cells == g.visited[Planet.FOREST].cells,"Terrain stays separate")
	expect(home.walls == g.visited[Planet.FOREST].walls and clone.planet.defeated == g.planet.defeated,"Walls and enemies survive travel")
	var old := Planet.new()
	old.generate(Planet.DEFAULT_SEED,Planet.FOREST,0)
	var legacy := data._snapshot(old)
	for k in ["counts","pos","hp","energy","time","repaired","shake","slot"]:
		legacy[k] = saved[k]
	legacy.version = 1
	legacy.pos = Planet.ORIGIN-Vector2(Planet.SHIFT*Planet.T,0)
	legacy.counts = legacy.counts.slice(0,16)
	legacy.erase("generation")
	legacy.erase("walls")
	expect(data.valid(legacy),"Version 1 without walls accepted")
	data.restore(clone,legacy)
	expect(not clone.planet.frost and clone.visited.is_empty() and clone.repaired and clone.planet.heritage==0 and clone.pilot.position==Planet.ORIGIN,"Legacy progress migrated")
	for n in [clone.pilot,clone.ground,clone.view,clone.hud,clone]:
		n.free()
	saved.visited[Planet.FOREST].cells = PackedByteArray([0])
	expect(not data.valid(saved),"Corrupt inactive planet rejected")
	DirAccess.remove_absolute(data.file)

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			gallery = arg.trim_prefix("--out=")
	g = Game.new()
	g.isolated = true
	root.add_child(g)
	await frames(9)
	for bus in g.sound.BUSES:
		expect(AudioServer.get_bus_index(bus)>0,"Audio bus: "+bus)
	for stream in g.sound.cues.values():
		if stream == null or stream.get_length()<=0:
			expect(false,"Short audio failed to decode")
	expect(g.sound.cues.size()==53 and g.sound.loops.size()==12,"Sound bank complete")
	expect(g.sound.loops.red_canopy.playing and not g.sound.loops.glass_orbit.playing,"Forest score")
	g.elapsed = 32
	await frames(15)
	expect(g.sound.loops.rain.playing and g.storm()>.9,"Rain responds to the weather")
	await snap("rain")
	press(KEY_ESCAPE)
	for i in 4:
		press(KEY_DOWN)
	press(KEY_ENTER)
	expect(g.menu=="audio","Audio menu reachable")
	await snap("mixer")
	click(Vector2(200,126))
	expect(AudioServer.is_bus_mute(AudioServer.get_bus_index("Score")) and not AudioServer.is_bus_mute(AudioServer.get_bus_index("Foley")),"Mute music separately")
	press(KEY_RIGHT)
	expect(g.sound.levels[0]==5 and not AudioServer.is_bus_mute(AudioServer.get_bus_index("Score")),"Keyboard unmute")
	click(Vector2(368,126))
	press(KEY_ESCAPE)
	press(KEY_ESCAPE)
	g.pilot.position = Planet.LANDER
	press(KEY_E)
	press(KEY_ENTER)
	expect(g.menu=="orbit" and g.visited.is_empty(),"Locked route before beacon repair")
	press(KEY_ESCAPE)
	g.pilot.position = Planet.BEACON
	g.bag.counts[12] = 1
	press(KEY_E)
	g.planet.write(5,90,Planet.GLASS)
	g.planet.walls[84*Planet.W+40] = Planet.WOOD
	g.pilot.position = Planet.LANDER
	press(KEY_E)
	g.toast_time = 0
	await snap("orbit")
	click(g.hud.DEPART.get_center())
	press(KEY_ESCAPE)
	expect(g.menu=="flight","Flight cannot be cancelled mid-transfer")
	await frames(65)
	await snap("flight")
	await frames(96)
	expect(g.planet.frost and g.pilot.is_on_floor() and g.pilot.position.distance_to(Planet.ORIGIN)<1,"Safe landing on ice")
	if not g.planet.frost:
		g.finish(1)
		return
	expect(g.work.world==g.planet and g.ground.planet==g.planet and g.view.planet==g.planet and g.hud.planet==g.planet,"All systems switched together")
	g.elapsed = 64
	g.toast_time = 0
	await frames(20)
	await snap("frost")
	press(KEY_SPACE)
	await frames(33)
	expect(g.pilot.position.y<Planet.ORIGIN.y-90,"Extra lift from low gravity")
	await frames(92)
	expect(g.sound.loops.glass_orbit.playing,"Ice score")
	g.elapsed = 22
	await frames(20)
	expect(g.sound.loops.sleet.playing and not g.sound.loops.rain.playing and g.sound.storm_player.stream == g.sound.cues.shard,"Ice storm uses its own wind and crystal crack")
	g.elapsed = 64
	press(KEY_M)
	await snap("frost-map")
	press(KEY_M)
	g.planet.write(6,80,Planet.GLASS)
	g.planet.defeated[0] = true
	var crystals := g.bag.counts[11]
	for i in 3:
		g.pilot.position = Planet.center(g.planet.vaults[i])-Vector2(0,8)
		g.view.snap()
		press(KEY_E)
		expect(g.menu=="tune" and g.tune.station==i,"Fork %d reachable"%i)
		var pattern := g.tune.notes.duplicate()
		await frames(268)
		if i == 0:
			press(KEY_1+((pattern[0]+1)%4))
			expect(g.tune.listening and not g.planet.opened[i],"Mistake initiates replay without reward")
			await frames(175)
			await snap("tuner")
		if i == 1:
			click(g.hud.REPLAY.get_center())
			expect(g.tune.shown==0 and g.tune.listening,"Manual replay")
			await frames(230)
		for key in pattern:
			if i == 1:
				click(g.hud._note_box(key).get_center())
			else:
				press(KEY_1+key)
			await frames(6)
		expect(g.planet.opened[i],"Fork %s solved"%i)
	expect(g.menu=="resonance" and g.harmonic() and g.bag.counts[11]==crystals+15,"Three distinct rewards")
	press(KEY_ENTER)
	press(KEY_E)
	expect(g.menu=="" and g.bag.counts[11]==crystals+15,"No double collection")
	g.pilot.energy = 100
	g.work.shoot(g.pilot.core()+Vector2.RIGHT*100)
	expect(g.pilot.energy==96,"Resonance reduces weapon drain")
	test_save()
	g.home()
	g.pilot.position = Planet.LANDER
	press(KEY_E)
	press(KEY_ENTER)
	await frames(161)
	expect(not g.planet.frost and g.planet.at(5,90)==Planet.GLASS and g.visited[Planet.ICE].at(6,80)==Planet.GLASS,"Round trip preserves both edits")
	expect(g.harmonic() and g.bag.counts[11]==crystals+15 and g.shots.is_empty(),"Shared equipment, no stale shots")
	print("VOYAGE: ",checks-failures,"/",checks," checks passed")
	g.finish(1 if failures else 0)
