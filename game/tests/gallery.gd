extends SceneTree

const Game = preload("res://scripts/game.gd")
const Planet = preload("res://scripts/planet.gd")
var g: Game
var path := "res://../.cache"

func _initialize() -> void:
	run.call_deferred()

func capture(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.resize(1600,1200,Image.INTERPOLATE_NEAREST)
	var result := image.save_png(ProjectSettings.globalize_path(path.path_join(label + ".png")))
	print(label,": ",error_string(result))
	if result != OK:
		quit(1)

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			path = arg.trim_prefix("--out=")
	g = Game.new()
	g.isolated = true
	root.add_child(g)
	for i in 33:
		await physics_frame
	await capture("landing")
	g.bag.counts[10] = 8
	g.bag.counts[11] = 5
	g.show_menu("bag")
	await capture("crafting")
	g.craft(0)
	g.show_menu("")
	g.pilot.position = Planet.BEACON - Vector2(45,0)
	g.interact()
	g.elapsed = 445
	g.view.snap()
	for i in 38:
		await physics_frame
	await capture("beacon")
	g.toast_time = 0
	g.show_menu("map")
	await capture("map")
	g.show_menu("pause")
	await capture("pause")
	g.show_menu("")
	g.pilot.position = Planet.center(g.planet.vaults[0])-Vector2(37,8)
	g.view.snap()
	g.work.select(1)
	g.mouse_active = true
	g.pointer = Vector2(445,191)
	g.label_time = 0
	for i in 8:
		await physics_frame
	await capture("cave")
	g.elapsed = 178
	g.mouse_active = false
	g.work.select(0)
	g.home()
	g.pilot.position = Vector2((Planet.HOME-85)*16+8,g.planet.surface[Planet.HOME-85]*16)
	g.view.snap()
	g.label_time = 0
	g.toast_time = 0
	for i in 12:
		await physics_frame
	await capture("forest")
	g.finish()
