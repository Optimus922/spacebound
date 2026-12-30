extends SceneTree

# Scripted listening tour. Godot Movie Maker captures both the viewport and mixer.
const Game = preload("res://scripts/game.gd")
const Planet = preload("res://scripts/planet.gd")
var g: Game

func _initialize() -> void:
	run.call_deferred()

func frames(n: int) -> void:
	for i in n:
		await process_frame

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

func run() -> void:
	g = Game.new()
	g.isolated = true
	root.add_child(g)
	g.focused = true
	g.bag.counts[12] = 1
	g.elapsed = 18
	await frames(62)
	key(KEY_D,true)
	await frames(25)
	key(KEY_D,false)
	await frames(15)
	tap(KEY_E)
	await frames(64)
	g.pointer = Planet.center(Vector2i(Planet.HOME+4,Planet.SEA+2))-g.view.cam
	g.primary = true
	await frames(23)
	g.primary = false
	tap(KEY_2)
	g.pointer = g.pilot.core()-g.view.cam+Vector2(167,53)
	await frames(10)
	g.primary = true
	await frames(17)
	g.primary = false
	await frames(20)
	tap(KEY_1)
	key(KEY_A,true)
	await frames(47)
	key(KEY_A,false)
	await frames(75)
	tap(KEY_E)
	await frames(75)
	tap(KEY_ENTER)
	await frames(171)
	if not g.planet.frost:
		push_error("Departure failed at %s" % g.pilot.position)
		g.finish(1)
		return
	key(KEY_D,true)
	await frames(24)
	key(KEY_D,false)
	await frames(18)
	tap(KEY_E)
	await frames(102)
	if g.menu != "tune":
		push_error("Station missed")
		g.finish(1)
		return
	for note in g.tune.notes:
		tap(KEY_1+note)
		await frames(14)
	await frames(31)
	key(KEY_D,true)
	tap(KEY_SPACE)
	await frames(49)
	key(KEY_D,false)
	await frames(29)
	tap(KEY_2)
	for i in 44:
		var aim := g.pilot.core()+Vector2(100,-28)
		var radius := 270.0
		for foe in g.foes:
			if foe.core().distance_to(g.pilot.core()) < radius:
				aim = foe.core()
				radius = aim.distance_to(g.pilot.core())
		g.primary = i<24
		g.pointer = aim-g.view.cam
		await frames(1)
	g.primary = false
	await frames(25)
	print("Listening tour: ",g.planet.title(),"   Tuned: ",g.planet.opened)
	if not g.planet.opened[0]:
		push_error("The first fork was not calibrated")
	g.finish(0 if g.planet.opened[0] else 1)
