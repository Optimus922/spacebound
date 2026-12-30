extends SceneTree

const Game = preload("res://scripts/game.gd")
const Planet = preload("res://scripts/planet.gd")
const Store = preload("res://scripts/save.gd")
var g: Game
var out := ""
var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func press(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	g._input(event)

func snap(label: String, setup := Callable()) -> void:
	if out.is_empty():
		return
	for locale in ["zh_CN","en"]:
		TranslationServer.set_locale(locale)
		if setup.is_valid():
			setup.call()
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		expect(image.get_size()==Vector2i(1280,720) and image.save_png(out.path_join(label+"-"+locale+".png"))==OK,label)
	TranslationServer.set_locale("zh_CN")

func dig(tile: Vector2i) -> int:
	g.pointer = Planet.center(tile)-g.view.cam
	g.work.cooldown = 0
	g.work.update(0,false,false,false)
	for i in range(1,200):
		g.work.update(1.0/60,true,false,i==1)
		if g.planet.at(tile.x,tile.y)==Planet.AIR:
			return i
	return 0

func core() -> void:
	var p := g.planet
	var label := "nitrogen" if p.frost else "magma"
	var id := 21 if p.frost else 20
	press(KEY_M)
	await snap(label+"-map")
	press(KEY_Z)
	var seam := Vector2i(Planet.HOME+54,Planet.SEA+20)
	expect(not g.hud.overview and g.hud.chart_tile(g.hud.chart_point(seam))==seam,"Local map covers starter iron")
	g.pointer = g.hud.chart_point(seam)+g.hud.position
	g.mouse_active = true
	await snap(label+"-local")
	g.hud.click(MOUSE_BUTTON_WHEEL_DOWN)
	expect(g.hud.overview,"Scroll to planetary scale")
	g.mouse_active = false
	press(KEY_K)
	await physics_frame
	expect(Planet.cell(g.pilot.position)==Planet.HEART,"Core landing")
	expect(g.pilot.test_move(g.pilot.global_transform,Vector2(0,3)),"Core has physical sanctuary")
	g.pilot.hurt_time = 0
	g.view.snap()
	await snap(label)
	var n := g.bag.counts[id]
	if out.is_empty():
		press(KEY_E)
	else:
		# Toast text is translated at event time, before the HUD is drawn.
		await snap(label+"-linked",func():
			p.attuned = false
			g.bag.counts[id] = n
			press(KEY_E)
		)
	press(KEY_E)
	expect(p.attuned and g.bag.counts[id]==n+6,"Unique heart reward")
	var pos := g.pilot.position
	g.pilot.position = Planet.center(Vector2i(Planet.HOME+10,Planet.POOL))
	g.pilot.hp = 100
	g.pilot.energy = 100
	g._exposure(.1)
	expect(g.pilot.hp==(94 if p.frost else 86) and (not p.frost or g.pilot.energy<100),"Thermal effects and resistance")
	g.pilot.position = pos
	g.pilot.hp = 100
	g.pilot.hurt_time = 0
	g.pilot.velocity = Vector2.ZERO
	g.toast_time = 0

func mine_sample(y: int, id: int) -> int:
	var tile := Vector2i(Planet.HOME+79,y)
	g.pilot.position = Planet.center(tile)-Vector2(0,48)
	g.view.snap()
	g.ground.follow(g.pilot.position)
	g.planet.write(tile.x,y,id)
	var item: int = Planet.DROPS[id]
	var n := g.bag.counts[item]
	var ticks := dig(tile)
	expect(ticks>0 and g.bag.counts[item]==n+1,"Collect ore "+str(id))
	return ticks

func check_enemies() -> void:
	var strongest := {}
	var weakest := {}
	var strata := {}
	for foe in g.foes:
		if foe.nest.y < (Planet.SEA+24)*Planet.T:
			continue
		strata[foe.depth_rank] = true
		if foe.depth_rank==0:
			weakest[foe.flying] = foe
		elif foe.depth_rank==5:
			strongest[foe.flying] = foe
	expect(strata.size()==6,"Cave patrols span all depth ranks")
	for fly in [false,true]:
		expect(weakest.has(fly) and strongest.has(fly) and strongest[fly].hp>weakest[fly].hp and strongest[fly].damage>weakest[fly].damage,"Deep patrols stronger than shallow patrols")

func check_v3(store: Store, state: Dictionary) -> void:
	var old := Planet.new()
	old.generate(Planet.DEFAULT_SEED,Planet.FOREST,1)
	old.write(128,92,Planet.GLASS)
	old.walls[93*Planet.OLD_W+128] = Planet.WOOD
	old.defeated[3] = true
	old.opened[1] = true
	state.merge(store._snapshot(old),true)
	state.version = 3
	state.erase("attuned")
	state.erase("heritage")
	state.other = {}
	state.frost = false
	state.pos = Vector2(256*Planet.T+8,Planet.SEA*Planet.T)
	state.counts = state.counts.slice(0,16)
	state.counts[10] = 17
	expect(store.valid(state),"Accept a pre-expansion v3 save")
	var copy := Game.new()
	store.restore(copy,state)
	var p := copy.planet
	expect(p.heritage==1 and copy.pilot.position==Planet.ORIGIN and copy.bag.counts[10]==17 and copy.bag.tier()==0,"Shift player and extend old inventory")
	expect(p.at(128+Planet.SHIFT,92)==Planet.GLASS and p.wall(128+Planet.SHIFT,93)==Planet.WOOD,"Shift building and wall")
	expect(p.defeated.has(3) and p.opened[1] and p.biome(128+Planet.SHIFT,92).kind==old.biome(128,92).kind,"Remember enemies, vaults and biomes")
	expect(p.at(Planet.HOME,143)!=Planet.BEDROCK and p.at(Planet.HOME+10,Planet.POOL)==Planet.MAGMA,"Expose the new depths")
	for node in [copy.pilot,copy.ground,copy.view,copy.hud,copy]:
		node.free()

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	g = Game.new()
	g.biome_demo = true
	root.add_child(g)
	await physics_frame
	g.set_physics_process(false)
	g.toast_time = 0
	g.elapsed = 62
	var p := g.planet
	check_enemies()
	expect(p.at(Planet.SHIFT,38)!=Planet.BEDROCK and p.at(Planet.HOME,143)!=Planet.BEDROCK,"Old boundaries removed")
	for id in range(Planet.IRON,Planet.RIME):
		expect(p.cells.has(id),"World contains "+str(id))
		mine_sample(90,id)
	var shallow := mine_sample(Planet.SEA+7,Planet.IRON)
	var deep := mine_sample(330,Planet.IRON)
	g.bag.counts[16] = 6
	g.bag.counts[10] = 3
	g.craft(7)
	expect(g.bag.tier()==1 and g.bag.counts[16]==0 and not g.bag.can_make(7,true),"First upgrade")
	var alloy := mine_sample(330,Planet.IRON)
	g.bag.counts[18] = 6
	g.bag.counts[19] = 4
	g.show_menu("bag")
	g.hud.choice = 8
	g.toast_time = 0
	await snap("bag")
	press(KEY_ENTER)
	press(KEY_B)
	expect(g.bag.tier()==2 and g.bag.counts[22]==0 and g.bag.locked(7,true),"Phase pick consumes alloy pick")
	var phase := mine_sample(330,Planet.IRON)
	print("Iron frames: ",[shallow,deep,alloy,phase])
	expect(deep>alloy and alloy>phase and deep>shallow,"Depth and upgrades affect real mining")
	g.home()
	g.pilot.hurt_time = 0
	g.view.snap()
	g.mouse_active = true
	var copper := Vector2i(Planet.HOME+3,Planet.SEA+2)
	expect(dig(copper)>0 and g.toast.contains(g.tr("ITEM_COPPER")),"Mine real copper at the landing site")
	g.pointer = Planet.center(copper+Vector2i.RIGHT)-g.view.cam
	g.work.update(.05,true,false,true)
	expect(g.beam and not g.hud.tag_box(g.toast,Vector2(320,275)).grow(32).has_point(g.hud.pointer),"Ore message avoids next block")
	await snap("notice",func():
		g.note(g.tr("GET_ORE").format({"item":g.tr("ITEM_COPPER"),"total":g.bag.counts[10]}))
	)
	g.mouse_active = false
	g.toast_time = 0
	await core()
	press(KEY_M)
	press(KEY_TAB)
	press(KEY_M)
	expect(g.planet.frost and g.planet.cells.has(Planet.RIME) and not g.planet.attuned,"Distinct cold core")
	check_enemies()
	await core()
	var store := Store.new()
	store.file = "user://depths-%d.sav"%Time.get_ticks_usec()
	expect(store.commit(g),"Write two expanded worlds")
	var saved := store.read()
	expect(saved.get("attuned",false) and saved.visited[Planet.FOREST].attuned and saved.counts[23]==1,"Both cores and tool saved")
	check_v3(store,saved)
	DirAccess.remove_absolute(store.file)
	print("DEPTHS: %d/%d checks passed"%[checks-failures,checks])
	g.finish(int(failures>0))
