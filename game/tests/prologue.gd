extends SceneTree

const Game = preload("res://scripts/game.gd")
const Planet = preload("res://scripts/planet.gd")
var g: Game
var out := ""
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func press(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	g._input(e)

func snap(name: String) -> void:
	if out.is_empty():
		return
	for locale in ["zh_CN","en"]:
		TranslationServer.set_locale(locale)
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		expect(image.get_size()==Vector2i(1280,720),"Expected base viewport")
		expect(image.save_png(out.path_join(name+"-"+locale+".png"))==OK,"Capture failed")
	TranslationServer.set_locale("zh_CN")

func test_campaign() -> void:
	# Use the normal startup and save paths with a unique disposable slot.
	var file := "user://prologue-test-%d.sav"%Time.get_ticks_usec()
	var first := Game.new()
	first.storage.file = file
	root.add_child(first)
	expect(first.menu=="intro","Blank slot starts the film")
	expect(first.save_game() and first.storage.read().intro_pending,"Interrupted film stays pending")
	click_intro(first,first.intro.SKIP)
	expect(first.menu=="" and not first.storage.read().intro_pending,"Skip commits first landing")
	first.guide.toggle(first)
	var state := first.storage.read()
	expect(not state.guide_enabled,"Guide opt-out survives a save")
	first.queue_free()
	await process_frame
	var loaded := Game.new()
	loaded.storage.file = file
	root.add_child(loaded)
	expect(loaded.menu=="" and not loaded.guide.enabled,"Resume without replay or guide")
	for key in ["intro_pending","guide_enabled","guide_moved"]:
		state.erase(key)
	loaded.storage.restore(loaded,state)
	expect(not loaded.intro_pending and loaded.guide.moved,"Existing v2 save skips film and movement")
	loaded.queue_free()
	await process_frame
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(file+suffix):
			DirAccess.remove_absolute(file+suffix)

func click_intro(game: Game, rect: Rect2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = game.hud.position+rect.get_center()
	e.pressed = true
	game._input(e)
	e.pressed = false
	game._input(e)

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	await test_campaign()
	g = Game.new()
	g.isolated = true
	g.prologue_demo = true
	root.add_child(g)
	g.focused = true
	await physics_frame
	expect(g.menu=="intro" and g.intro_pending,"A new game plays the prologue")
	g.view.snap()
	var p: Vector2 = g.intro.landing_point(g.hud)
	var overlay_top: Vector2 = g.hud.position+p-Vector2(68,44)
	var world_top: Vector2 = Planet.LANDER-g.view.cam-Vector2(68,88)
	expect(overlay_top==world_top and g.view.LANDER.get_size()==Vector2(136,88),"Prologue landing matches world sprite")
	click_intro(g,g.intro.LANGUAGE)
	expect(g.tr("INT_TITLE")=="TIDEWAKE","Scaled language button changes locale")
	click_intro(g,g.intro.LANGUAGE)
	click_intro(g,g.intro.PAUSE)
	expect(g.intro.paused,"Scaled pause button pauses film")
	click_intro(g,g.intro.PAUSE)
	expect(not g.intro.paused,"Scaled pause button resumes film")
	press(KEY_P)
	var before := g.intro.time
	press(KEY_E)
	press(KEY_B)
	press(KEY_2)
	for i in 10:
		await physics_frame
	expect(g.menu=="intro" and g.intro.time==before and g.slot==0 and g.elapsed==0,"Pause freezes the film and world")
	press(KEY_L)
	expect(g.tr("INT_TITLE")=="TIDEWAKE","English captions selectable")
	press(KEY_L)
	expect(g.tr("INT_TITLE")=="潮汐信标","Chinese captions selectable")
	press(KEY_SPACE)
	expect(g.intro.line==1,"Manual advance")
	g.intro.advance(g,6.0)
	await snap("shot06")
	click_intro(g,g.intro.NEXT)
	expect(g.intro.line==2,"Scaled next button advances film")
	for t in [11.0,19.0,29.2,32.0,36.0,41.0]:
		g.intro.advance(g,t)
		await snap("shot%02d"%int(t))
	g.intro.advance(g,g.intro.END-.05)
	await snap("landing")
	press(KEY_P)
	g.intro.advance(g,g.intro.END-.02)
	for i in 8:
		await physics_frame
	expect(g.menu=="" and not g.intro_pending and g.view.visible and g.guide.stage=="move","Land in playable world")
	await snap("move")
	press(KEY_ESCAPE)
	await snap("pause")
	for i in 5:
		press(KEY_DOWN)
	press(KEY_ENTER)
	expect(g.menu=="intro" and g.intro.replay,"Pause menu replay")
	var pos := g.pilot.position
	press(KEY_ESCAPE)
	expect(g.menu=="pause" and g.view.visible and g.pilot.position==pos,"Replay restores pause and position")
	press(KEY_ESCAPE)
	press(KEY_H)
	expect(not g.guide.active(),"Guide can be dismissed")
	press(KEY_H)
	g.pilot.position.x += 32
	g.guide.tick(g,0)
	expect(g.guide.stage=="copper" and g.guide.target.is_finite(),"Reachable first ore marked")
	await snap("copper")
	var old := g.guide.target
	var tile := Planet.cell(old)
	g.planet.write(tile.x,tile.y,Planet.AIR)
	g.bag.counts[10]=1
	g.guide.tick(g,0)
	expect(g.guide.target!=old,"Marker moves after mining")
	g.bag.counts[10]=6
	g.guide.tick(g,0)
	expect(g.guide.stage=="crystal" and g.guide.target.is_finite(),"Next material")
	await snap("crystal")
	g.bag.counts[11]=4
	g.guide.tick(g,0)
	expect(g.guide.stage=="core","Recipe available")
	press(KEY_B)
	await snap("bag")
	press(KEY_ENTER)
	press(KEY_B)
	g.guide.tick(g,0)
	expect(g.guide.stage=="beacon" and g.bag.counts[12]==1,"Core assembled")
	g.pilot.position=Planet.BEACON-Vector2(40,0)
	g.view.snap()
	await snap("beacon")
	press(KEY_E)
	g.guide.tick(g,0)
	expect(g.repaired and g.guide.stage=="sent" and g.bag.counts[12]==0,"Photo delivered with repair")
	await snap("reply")
	g.guide.tick(g,14)
	expect(not g.guide.active(),"Guide releases the player")
	g.intro.begin(g,false)
	click_intro(g,g.intro.SKIP)
	expect(g.menu=="" and not g.intro_pending,"Scaled skip button returns to game")
	print("PROLOGUE: %d/%d checks passed"%[checks-failures,checks])
	g.finish(int(failures>0))
