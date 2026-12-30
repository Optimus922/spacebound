extends SceneTree

const Game = preload("res://scripts/game.gd")
const Planet = preload("res://scripts/planet.gd")
const Foe = preload("res://scripts/foe.gd")
const Store = preload("res://scripts/save.gd")
var g: Game
var checks := 0
var errors := 0
var out := ""

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error(label)

func press(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	g._input(event)

func snap(label: String) -> void:
	if out.is_empty():
		return
	g.toast_time = 0
	g.mouse_active = false
	g.view.snap()
	for locale in ["zh_CN","en"]:
		TranslationServer.set_locale(locale)
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		expect(im.get_size()==Vector2i(1280,720) and im.save_png(out.path_join(label+"-"+locale+".png"))==OK,label)
	TranslationServer.set_locale("zh_CN")

func swim(n: int, dx: float, dy: float) -> void:
	for frame in n:
		var before := g.pilot.swimming
		g.ground.follow(g.pilot.position)
		g.pilot.step(1.0/60,g.planet,dx,false,dy<0,dy>0)
		g._breathe(1.0/60,before)
		g.elapsed += 1.0/60

func first_dive() -> void:
	var p := g.pilot
	var sea := g.planet
	p.boosted = false
	await snap("pier")
	swim(108,1,0)
	expect(p.swimming and not p.thrust,"Walk off the pier into water")
	swim(43,0,1)
	expect(p.position.y>Planet.WATER*Planet.T+75 and p.oxygen<100,"Dive consumes air")
	await snap("swim")
	swim(45,0,-1)
	swim(60,-1,-1)
	swim(44,0,0)
	expect(not p.swimming and p.is_on_floor() and absf(p.position.y-Planet.ORIGIN.y)<1,"Return to dock without jetpack: "+str(p.position))
	p.position = Planet.center(Vector2i(Planet.HOME-19,Planet.WATER+3))
	p.velocity = Vector2.ZERO
	swim(68,1,-1)
	swim(45,0,0)
	expect(not p.swimming and p.is_on_floor() and absf(p.position.y-Planet.ORIGIN.y)<1,"Return from west: "+str(p.position))
	g.home()
	var target := Planet.center(sea.vaults[0])-Vector2(0,60)
	for i in 260:
		if p.position.x>=target.x-10:
			break
		swim(1,1,0)
	swim(122,0,1)
	expect(sea.shelter(p.core())==0 and g.nearby().get("type")=="dome","Swim through the roof to the first terminal: "+str(p.position))
	p.oxygen = 18
	swim(30,0,0)
	expect(p.oxygen>35,"Oxygen restored by dome")
	await snap("nursery")
	press(KEY_E)
	press(KEY_E)
	expect(sea.opened[0] and g.bag.counts[11]==4,"First site pays exactly once")
	await snap("online")
	p.position = Planet.center(Vector2i(Planet.HOME+16,Planet.WATER+9))
	p.oxygen = .01
	p.hurt_time = 0
	swim(2,0,0)
	expect(p.hp==92 and p.oxygen==0,"Suffocation damage")
	for foe in g.foes:
		if foe.species==Foe.JELLY and absf(foe.nest.x-Planet.ORIGIN.x)<400:
			p.position = foe.nest
			foe.step(1.0/60,p,g.sound,sea)
			break
	expect(p.oxygen==30,"Jelly releases oxygen")
	for foe in g.foes:
		if foe.species==Foe.EEL:
			p.position = foe.nest+Vector2(8,0)
			p.hurt_time = 0
			g.ground.follow(p.position)
			expect(foe.step(1.0/60,p,g.sound,sea) and p.hp<92,"Eel can hit a swimmer")
			break

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	g = Game.new()
	g.ocean_demo = true
	root.add_child(g)
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.elapsed = 64
	var sea := g.planet
	expect(g.isolated and sea.ocean and sea.level==4,"Isolated ocean start")
	expect(g.sound.loops.blue_current.stream.get_length()>95 and g.sound.loops.surf.playing,"Sea audio decoded")
	await first_dive()
	g.home()
	press(KEY_M)
	await snap("atlas")
	press(KEY_Z)
	await snap("local")
	for i in [1,2]:
		if g.menu!="map":
			press(KEY_M)
		press(KEY_1+i)
		g.pilot.hurt_time = 0
		g.pilot.position.y -= 40
		expect(sea.shelter(g.pilot.core())==i,"Shortcut enters station %d"%i)
		await snap("tower" if i==1 else "archive")
		press(KEY_E)
	expect(g.menu=="breather" and g.bag.counts[11]==12,"Three sites unlock rebreather")
	await snap("breather")
	press(KEY_ENTER)
	press(KEY_M)
	press(KEY_K)
	g.pilot.hurt_time = 0
	await snap("core")
	press(KEY_E)
	expect(sea.attuned and g.bag.counts[11]==18,"Sea heart reward")
	g.pilot.position = Planet.center(Vector2i(Planet.HOME+10,Planet.POOL))
	g._exposure(.1)
	expect(g.pilot.hp==90,"Linked salt bath damage")
	g.pilot.position = Planet.center(Vector2i(Planet.HOME+15,Planet.WATER+8))
	swim(60,0,0)
	expect(g.pilot.oxygen==100,"Rebreather works in open water")
	await check_flights()
	print("OCEAN: %d/%d checks passed"%[checks-errors,checks])
	g.finish(int(errors>0))

func check_flights() -> void:
	var store := Store.new()
	store.file = "user://sea-check-%d.sav"%Time.get_ticks_usec()
	var sea := g.planet
	sea.write(8,207,Planet.GLASS)
	g.home()
	g.pilot.position = Planet.LANDER
	press(KEY_E)
	press(KEY_ENTER)
	expect(g.menu=="flight","Leave Thalune")
	g._arrive()
	expect(g.planet.kind==Planet.FOREST and g.planet.world_seed==Planet.DEFAULT_SEED,"Return to original planet")
	g.planet.write(26,141,Planet.ALLOY)
	g.pilot.position = Planet.LANDER
	press(KEY_E)
	press(KEY_ENTER)
	g._arrive()
	expect(g.planet.frost,"Flight to ice")
	g.planet.opened.fill(true)
	g.pilot.position = Planet.LANDER
	press(KEY_E)
	press(KEY_RIGHT)
	await snap("orbit")
	press(KEY_ENTER)
	await snap("flight")
	g._arrive()
	expect(g.planet==sea and g.harmonic() and sea.at(8,207)==Planet.GLASS,"Return to Thalune with resonator")
	g.pilot.position = Planet.center(Vector2i(Planet.HOME+13,Planet.WATER+8))
	g.pilot.oxygen = 67
	expect(store.commit(g),"Commit three planets")
	var state := store.read()
	expect(state.get("visited",{}).size()==2,"Three worlds readable")
	var clone := Game.new()
	store.restore(clone,state)
	expect(clone.planet.ocean and clone.planet.attuned and clone.pilot.oxygen==67 and clone.pilot.swimming,"Resume underwater")
	expect(clone.harmonic() and clone.visited[Planet.FOREST].at(26,141)==Planet.ALLOY and clone.planet.opened.count(true)==3,"All worlds retained")
	var older := state.duplicate()
	older.merge(state.visited[Planet.FOREST],true)
	older.version = 4
	older.counts = older.counts.slice(0,24)
	older.frost = false
	older.other = state.visited[Planet.ICE]
	older.pos = Planet.LANDER
	for k in ["world_id","visited","oxygen"]:
		older.erase(k)
	expect(store.valid(older),"Accept v4 pair")
	store.restore(clone,older)
	expect(clone.harmonic() and clone.planet.at(26,141)==Planet.ALLOY and clone.visited.size()==1,"Migrate both old worlds")
	clone._prepare(Planet.OCEAN)
	expect(clone.visited[Planet.OCEAN].world_seed==sea.world_seed and not clone.visited[Planet.OCEAN].attuned,"Fresh third world from old seed")
	for node in [clone.pilot,clone.ground,clone.view,clone.hud,clone]:
		node.free()
	DirAccess.remove_absolute(store.file)
