extends SceneTree

# Drives the normal controller and UI at 30 fps. Never touches the campaign save.
const Game = preload("res://scripts/game.gd")
const Planet = preload("res://scripts/planet.gd")
var g: Game
var frame := 0
var out := ""

func _initialize() -> void:
	play.call_deferred()

func key(k: Key,down := true) -> void:
	var event := InputEventKey.new()
	event.keycode = k
	event.physical_keycode = k
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(k: Key) -> void:
	key(k)
	key(k,false)

func click(p: Vector2,down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = p
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	g._input(event)

func aim(p: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = p
	g._input(event)

func wait_frames(n: int) -> void:
	for i in n:
		await process_frame
		if out != "":
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			var error := image.save_png(out.path_join("f%05d.png"%frame))
			if error!=OK:
				push_error(error_string(error))
				quit(1)
				return
		frame += 1

func mine(tile: Vector2i) -> void:
	var p := Planet.center(tile)
	var start := g.pointer
	for i in 4:
		aim(start.lerp(p-g.view.cam,(i+1)*.25))
		await wait_frames(1)
	click(p-g.view.cam,true)
	for i in 22:
		aim(p-g.view.cam)
		await wait_frames(1)
		if not g.planet.at(tile.x,tile.y):
			break
	click(p-g.view.cam,false)

func walk_to(x: int) -> void:
	var dir := 1 if x*16+8>g.pilot.position.x else -1
	var k := KEY_D if dir>0 else KEY_A
	key(k)
	for i in 110:
		await wait_frames(1)
		if dir*(x*16+8-g.pilot.position.x) <= 5:
			break
	key(k,false)
	await wait_frames(9)

func gather(id: int,count: int) -> void:
	for y in range(Planet.SEA+1,Planet.SEA+6):
		for x in range(Planet.HOME,Planet.HOME+14):
			var tile := Vector2i(x,y)
			if g.planet.at(x,y)!=id or g.pilot.core().distance_to(Planet.center(tile))>115:
				continue
			await mine(tile)
			if g.bag.counts[Planet.DROPS[id]]>=count:
				return

func play() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--frames="):
			out = arg.trim_prefix("--frames=")
	g = Game.new()
	g.isolated = true
	root.add_child(g)
	g.focused = true
	if g.prologue_demo:
		# Let the film run on the same clock as the player's first walk.
		for i in 1320:
			if g.menu != "intro":
				break
			g.focused = true
			await wait_frames(1)
		if g.menu != "" or g.intro_pending:
			push_error("Prologue did not return control")
			g.finish(1)
			return
		await wait_frames(45)
	await wait_frames(30)
	await walk_to(Planet.HOME+4)
	print("Walk: ",g.pilot.position)
	await gather(Planet.COPPER,6)
	await walk_to(Planet.HOME+10)
	await gather(Planet.CRYSTAL,4)
	print("Resources: ",g.bag.counts)
	await wait_frames(65 if g.prologue_demo else 9)
	tap(KEY_B)
	aim(g.hud.position+g.hud.MAKE.get_center())
	await wait_frames(25)
	click(g.pointer,true)
	click(g.pointer,false)
	await wait_frames(72 if g.prologue_demo else 19)
	tap(KEY_B)
	await walk_to(Planet.HOME+5)
	tap(KEY_E)
	await wait_frames(37)
	if not g.repaired:
		push_error("The signal was not restored")
		quit(1)
		return
	if g.prologue_demo:
		await wait_frames(245)
		print("Prologue: photo sent in ",frame," frames")
		g.finish()
		return
	tap(KEY_M)
	await wait_frames(28)
	tap(KEY_M)
	aim(g.pilot.core()-g.view.cam+Vector2(130,-10))
	tap(KEY_SPACE)
	key(KEY_D)
	await wait_frames(51)
	tap(KEY_2)
	click(g.pointer,true)
	for i in 137:
		var near := 138.0
		var target := g.pilot.core()+Vector2(90,10)
		for foe in g.foes:
			var delta := foe.core()-g.pilot.core()
			if delta.length()<near:
				near = delta.length()
				target = foe.core()
		aim(target-g.view.cam)
		await wait_frames(1)
		if g.pilot.position.x > Planet.ORIGIN.x+47*16:
			break
	key(KEY_D,false)
	click(g.pointer,false)
	await wait_frames(6)
	tap(KEY_E)
	await wait_frames(32)
	print("Signal: ",g.repaired,"   Vault: ",g.planet.opened,"   At: ", Planet.cell(g.pilot.position))
	key(KEY_R)
	await wait_frames(42)
	key(KEY_R,false)
	tap(KEY_1)
	await wait_frames(30)
	print("Recording: ",frame," frames")
	g.finish()
