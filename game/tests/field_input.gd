extends SceneTree

const Game = preload("res://scripts/game.gd")
const Planet = preload("res://scripts/planet.gd")
var g: Game
var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code: Key) -> void:
	key(code,true)
	key(code,false)

func mouse(point: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	g._input(event)

func run() -> void:
	g = Game.new()
	g.biome_demo = true
	root.add_child(g)
	for i in 5:
		await physics_frame
	check(g.isolated and g.menu=="" and g.focused,"Biomes field accepts world input")
	key(KEY_R,true)
	for i in 82:
		await physics_frame
	key(KEY_R,false)
	check(g.pilot.position.distance_to(Planet.ORIGIN)<2,"Holding R recalls from the lander")
	tap(KEY_2)
	var aim := g.pilot.core()+Vector2(95,-20)-g.view.cam
	mouse(aim,true)
	await physics_frame
	mouse(aim,false)
	check(g.slot==1 and not g.shots.is_empty() and g.pilot.energy<100,"Fire after recall")
	var tile := Vector2i(Planet.HOME+4,Planet.SEA+2)
	g.planet.write(tile.x,tile.y,Planet.COPPER)
	var count := g.bag.counts[10]
	tap(KEY_1)
	var target := Planet.center(tile)-g.view.cam
	mouse(target,true)
	for i in 60:
		await physics_frame
	mouse(target,false)
	check(g.slot==0 and g.planet.at(tile.x,tile.y)==Planet.AIR and g.bag.counts[10]>count,"Mine after recall")
	tap(KEY_R)
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--out="):
			continue
		for locale in ["zh_CN","en"]:
			if TranslationServer.get_locale()!=locale:
				tap(KEY_L)
			g.hud.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			var path := arg.trim_prefix("--out=").path_join("field-"+locale+".png")
			check(image.get_size()==Vector2i(1280,720) and image.save_png(path)==OK,path)
	g.home()
	print("FIELD INPUT: %d/%d"%[checks-failures,checks])
	g.finish(int(failures>0))
