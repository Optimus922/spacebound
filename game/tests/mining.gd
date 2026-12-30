extends SceneTree

const Game = preload("res://scripts/game.gd")
const Planet = preload("res://scripts/planet.gd")
const Inventory = preload("res://scripts/inventory.gd")
const Store = preload("res://scripts/save.gd")
const HOME = Planet.HOME
const SEA = Planet.SEA
var g: Game
var out := ""
var checks := 0
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error(label)

func press(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	g._input(e)

func click(where: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.position = where+g.hud.position
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	g._input(e)
	e.pressed = false
	g._input(e)

func aim(point: Vector2i, offset := Vector2.ZERO) -> void:
	g.pointer = Planet.center(point)+offset-g.view.cam
	g.mouse_active = true
	g.work.update(0,false,false,false)

func snap(label: String) -> void:
	if out.is_empty():
		return
	g.toast_time = 0
	g.label_time = 0
	g.view.tick(0)
	for locale in ["zh_CN","en"]:
		TranslationServer.set_locale(locale)
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		expect(image.get_size()==Vector2i(1280,720) and image.save_png(out.path_join(label+"-"+locale+".png"))==OK,label)
	TranslationServer.set_locale("zh_CN")

func upgrade() -> void:
	var ore := Vector2i(HOME+4,SEA+2)
	press(KEY_X)
	aim(ore)
	expect(g.work.targets==[ore] and g.bag.pick_width==1,"Starter cannot widen")
	g.work.update(.21,true,false,true)
	await snap("pulse")
	g.work.update(.24,true,false,false)
	expect(g.bag.counts[10]==1 and g.planet.at(ore.x+1,ore.y)==Planet.COPPER,"Starter removes exactly one block")
	g.planet.write(ore.x,ore.y,Planet.COPPER)
	g.bag.counts[10] = 3
	g.bag.counts[16] = 5
	press(KEY_2)
	press(KEY_B)
	click(g.hud._recipe(7).get_center())
	press(KEY_ENTER)
	expect(g.bag.pick_width==1 and g.bag.counts[10]==3,"No upgrade without enough iron")
	g.bag.counts[16] += 1
	g.mouse_active = false
	await snap("alloy-recipe")
	click(g.hud.MAKE.get_center())
	press(KEY_B)
	expect(g.slot==0 and g.bag.pick_width==2 and g.bag.counts[10]==0 and g.bag.counts[16]==0,"Forge and auto-equip alloy")
	press(KEY_X)
	expect(g.bag.pick_width==1,"Alloy cycles down instead of unlocking phase")
	click(g.hud.WIDTH_BUTTON.get_center()+g.hud.BAR)
	expect(g.bag.pick_width==2 and not g.primary,"Click to resize without digging")
	aim(ore,Vector2(5,5))
	g.work.update(.10,true,false,true)
	g.pointer += Vector2(6,6)
	g.work.update(.05,true,false,false)
	expect(g.work.targets.size()==4 and g.work.progress>.5,"Same 2x2 footprint across tile boundary keeps progress")
	await snap("alloy")
	g.work.update(.13,true,false,false)
	expect(g.bag.counts[10]+g.bag.counts[2]==16,"Alloy yields all four tiles")
	g.bag.counts[18] = 6
	g.bag.counts[19] = 4
	press(KEY_B)
	click(g.hud._recipe(8).get_center())
	g.mouse_active = false
	await snap("phase-recipe")
	press(KEY_ENTER)
	press(KEY_B)
	expect(g.bag.pick_width==3 and not g.bag.counts[22] and not g.bag.counts[19],"Phase upgrade consumes lower tier and titanium")

func tunnel() -> void:
	var p := g.planet
	var at := Vector2i(HOME+3,SEA-2)
	for y in range(at.y-1,at.y+2):
		for x in range(at.x-1,at.x+2):
			p.write(x,y,Planet.ROCK if x<at.x else Planet.IRON if x==at.x else Planet.TITANIUM)
		g.ground.refresh(y)
	await physics_frame
	expect(g.pilot.test_move(g.pilot.global_transform,Vector2(58,0)),"Blocked before mining")
	var old := g.bag.counts.duplicate()
	aim(at)
	g.dust.clear()
	g.work.update(.13,true,false,true)
	expect(g.work.targets.size()==9 and g.beam and g.bag.counts==old,"Mixed rock waits for hardest ore")
	await snap("phase")
	g.work.update(.1,true,false,false)
	await physics_frame
	expect(not g.pilot.test_move(g.pilot.global_transform,Vector2(58,0)),"Walk through all three rows after one cut")
	expect(g.bag.counts[3]==old[3]+3 and g.bag.counts[16]==old[16]+3 and g.bag.counts[19]==old[19]+3,"All nine payouts")
	expect(g.toast.contains(g.tr("ITEM_IRON")) and g.toast.contains(g.tr("ITEM_TITANIUM")),"Both ore names visible")
	old = g.bag.counts.duplicate()
	g.work.update(1,true,false,false)
	expect(not g.beam and g.bag.counts==old,"No repeated payment on empty tiles")
	await snap("cut")

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	g = Game.new()
	g.isolated = true
	root.add_child(g)
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.shaking = false
	g.elapsed = 62
	g.view.snap()
	await upgrade()
	await tunnel()
	await check_edges()
	check_saves()
	print("MINING: %d/%d checks passed"%[checks-errors,checks])
	g.finish(int(errors>0))

func check_edges() -> void:
	var p := g.planet
	var center := Vector2i(HOME+2,SEA+1)
	aim(center)
	expect(not g.work.targets.has(Vector2i(HOME+1,SEA)),"Protected pad excluded from preview")
	g.work.update(.03,true,false,true)
	press(KEY_X)
	expect(g.bag.pick_width==1 and g.work.progress==0 and not g.beam,"Resize cancels pending stroke")
	g.work.update(.03,true,false,false)
	expect(g.work.targets==[center] and p.at(center.x,center.y)!=Planet.AIR,"Precision mode restarts progress")
	press(KEY_X)
	press(KEY_X)
	g.work.update(1,true,false,true)
	expect(p.at(HOME+1,SEA)==Planet.EARTH and p.at(center.x,center.y)==Planet.AIR,"Mine next to protected landing site")
	var target := Vector2i(HOME-4,SEA+2)
	var materials := [Planet.MAGMA,Planet.BEDROCK,Planet.WOOD,Planet.LAMP,Planet.SILVER,Planet.ALLOY,Planet.GLASS,Planet.PAD,Planet.BASALT]
	for i in 9:
		p.write(target.x+i%3-1,target.y+floori(i/3.0)-1,materials[i])
	var b := target.y*Planet.W+target.x
	p.walls[b] = Planet.WOOD
	p.walls[b+1] = Planet.WOOD
	aim(target)
	expect(g.work.targets==[target,target+Vector2i.ONE],"Ignore hazards, bedrock and fixtures")
	var old := g.bag.counts.duplicate()
	g.work.update(1,true,false,true)
	expect(g.bag.counts[17]==old[17]+1 and g.bag.counts[Inventory.BASALT]==old[Inventory.BASALT]+1 and p.at(target.x-1,target.y)==Planet.LAMP and p.walls[b]==Planet.WOOD,"Filter payouts and keep wall")
	g.work.background = true
	g.work.update(1,true,false,true)
	expect(p.walls[b]==0 and p.walls[b+1]==Planet.WOOD,"Background stays precise")
	g.work.background = false
	aim(target+Vector2i.RIGHT)
	expect(g.work.targets==[target+Vector2i.RIGHT],"Direct fixture dismantling stays precise")
	p.write(target.x-1,target.y-1,Planet.ROCK)
	var origin := Vector2i(HOME,SEA+45)
	g.pilot.position = Planet.center(origin)+Vector2(0,18)
	g.view.snap()
	g.ground.follow(g.pilot.position)
	for y in range(-3,4):
		for x in range(-4,10):
			p.write(origin.x+x,origin.y+y,Planet.AIR if x<=2 and y<2 else Planet.ROCK)
	for y in range(-1,2):
		p.write(origin.x+4,origin.y+y,Planet.CRYSTAL)
	g.dust.clear()
	aim(origin+Vector2i(4,0))
	g.work.update(.13,true,false,true)
	await snap("cave")
	g.work.update(.2,true,false,false)
	expect(g.bag.counts[11]==old[11]+3,"Three crystals mined together underground")
	await snap("cave-after")
	aim(origin+Vector2i(7,0))
	g.work.update(1,true,false,true)
	expect(p.at(origin.x+7,origin.y)==Planet.AIR and p.at(origin.x+8,origin.y)==Planet.ROCK,"Test reach of each tile independently")
	var chest: Vector2i = p.caches.keys()[0]
	g.pilot.position = Planet.center(chest)-Vector2(0,8)
	g.view.snap()
	g.ground.follow(g.pilot.position)
	var floor_id := p.at(chest.x,chest.y)
	aim(chest+Vector2i.DOWN)
	g.work.update(1,true,false,true)
	expect(p.at(chest.x,chest.y)==floor_id and not p.caches[chest].opened,"An unopened cache retains its support")

func check_saves() -> void:
	var store := Store.new()
	store.file = "user://mining-test-%s.sav"%Time.get_ticks_usec()
	press(KEY_X)
	press(KEY_X)
	expect(g.bag.pick_width==2 and store.commit(g),"Save a smaller selected size")
	var state := store.read()
	if state.is_empty():
		expect(false,"Read isolated save")
		DirAccess.remove_absolute(store.file)
		return
	var copy := Game.new()
	store.restore(copy,state)
	expect(copy.bag.pick_width==2 and copy.bag.tier()==2 and copy.planet.cells==g.planet.cells,"Remember preferred size and excavations")
	state.pick_width = 4
	expect(not store.valid(state),"Reject unauthorized width")
	state.erase("pick_width")
	expect(store.valid(state),"Accept a pre-upgrade v6 file")
	store.restore(copy,state)
	expect(copy.bag.pick_width==3,"Older phase pick gains maximum area")
	for node in [copy.pilot,copy.ground,copy.view,copy.hud,copy]:
		node.free()
	DirAccess.remove_absolute(store.file)
