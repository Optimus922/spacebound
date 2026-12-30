extends SceneTree

const Game = preload("res://scripts/game.gd")
const Planet = preload("res://scripts/planet.gd")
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
	var kit := g.bag.gear
	press(KEY_B)
	click(Vector2(320,46))
	expect(g.menu=="gear","Open via bag")
	g.bag.counts[16] = 3
	press(KEY_ENTER)
	expect(kit.owned==0 and g.bag.counts[16]==3,"No partial payment")
	for id in [10,11,16,17,18,19,24,25,26]:
		g.bag.counts[id] = 20
	await snap("Gear")
	for i in 3:
		press(KEY_ENTER)
		expect(kit.worn[i]==i,"Equip iron")
		press(KEY_DOWN)
	expect(g.bag.counts[16]==7 and kit.defense()==40,"Iron cost and set bonus")
	g.pilot.hurt_time = 0
	g.pilot.hp = 100
	expect(g.pilot.contact_hit(20,Vector2.ZERO) and g.pilot.hp==88,"Combat mitigation")
	await snap("Iron")
	press(KEY_ENTER)
	expect(kit.defense()==28 and kit.air_rate()==2,"Mixed loadout")
	for i in [4,5,6]:
		click(g.hud._gear_row(i).get_center())
		click(g.hud.ARM_ACTION.get_center())
	expect(kit.air_rate()==1 and kit.defense()==22 and kit.worn[3]==6,"Dive and coil")
	press(KEY_DOWN)
	press(KEY_ENTER)
	expect(kit.pool_damage(14)==7 and kit.worn[3]==7,"Replace charm")
	await snap("Dive")
	var before := g.bag.counts.duplicate()
	press(KEY_ENTER)
	expect(kit.pool_damage(14)==14,"Remove charm")
	press(KEY_ENTER)
	expect(before==g.bag.counts,"Free re-equip")
	press(KEY_V)
	expect(g.menu=="","Close")
	var store := Store.new()
	store.file = "user://gear-test-%s.sav"%Time.get_ticks_usec()
	expect(store.commit(g),"Write gear")
	var state := store.read()
	if not state.is_empty():
		var copy := Game.new()
		store.restore(copy,state)
		expect(copy.pilot.gear.worn==[3,4,5,7] and copy.bag.gear.owned==255,"Restore gear")
		state.gear.worn[0] = 2
		expect(not store.valid(state),"Reject mismatched slot")
		state.gear.worn[0] = 0
		state.gear.owned = 0
		expect(not store.valid(state),"Reject unowned gear")
		state.erase("gear")
		expect(store.valid(state),"Older v6")
		store.restore(copy,state)
		expect(copy.pilot.gear.defense()==0 and copy.bag.counts==before,"Restore old inventory")
		for node in [copy.pilot,copy.ground,copy.view,copy.hud,copy]:
			node.free()
	else:
		expect(false,"Read gear")
	DirAccess.remove_absolute(store.file)
	print("GEAR: %d/%d checks passed"%[checks-errors,checks])
	g.finish(int(errors>0))
