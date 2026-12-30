extends SceneTree

const Game = preload("res://scripts/game.gd")
const Planet = preload("res://scripts/planet.gd")
var g: Game
var checks := 0
var errors := 0
var out := ""

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error(label)

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	g._input(event)

func capture(label: String) -> void:
	if out.is_empty():
		return
	g.mouse_active = false
	g.toast_time = 0
	g.view.snap()
	for i in 2:
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var path := out.path_join(label+"-"+TranslationServer.get_locale()+".png")
		check(image.get_size()==Vector2i(1280,720) and image.save_png(path)==OK,path)
		key(KEY_L)

func locate(tile: Vector2i) -> void:
	var pos := g.pilot.position
	key(KEY_M)
	key(KEY_T)
	var hud := g.hud
	check(hud.objective(g.planet).tile==tile and hud.CHART.has_point(hud.chart_point(tile)) and not hud.overview,"Show target %s"%tile)
	var locale := TranslationServer.get_locale()
	key(KEY_L)
	check(TranslationServer.get_locale()!=locale and hud.tracking,"Language switch keeps focus")
	key(KEY_L)
	g.pointer = hud.LOCATE.get_center()+hud.position
	hud.click(MOUSE_BUTTON_LEFT)
	check(not hud.tracking and hud.CHART.has_point(hud.chart_point(Planet.cell(pos))),"Return to pilot")
	check(g.menu=="map" and g.pilot.position==pos,"Navigation never moves the pilot")
	key(KEY_M)

func check_text(world: Planet) -> void:
	for locale in ["zh_CN","en"]:
		TranslationServer.set_locale(locale)
		var goal := g.hud.objective(world)
		var line := g.hud.directions(goal)
		check(not line.contains("{") and not line.contains("NAV_") and not goal.status.begins_with("NAV_"),line)
		check(g.hud.FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x<=g.hud.LOCATE.position.x-78,line)
		check(g.hud.FONT.get_string_size(goal.status,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x<=93,goal.status)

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
	locate(Planet.cell(Planet.BEACON))
	g.repaired = true
	g.pilot.position = Planet.LANDER
	key(KEY_E)
	key(KEY_RIGHT)
	key(KEY_L)
	await capture("first")
	check(g.menu=="orbit" and g.destination==Planet.OCEAN and g.visited.is_empty(),"Preview does not visit or change course")
	key(KEY_ESCAPE)
	for id in Planet.TITLES.size():
		if id!=Planet.FOREST:
			g._prepare(id)
			g._arrive()
		var world := g.planet
		if world.arcane:
			world.rune_order.assign([0,2,1])
		world.attuned = true
		for n in 3:
			var i := world.rune_order[n] if world.arcane else n
			check_text(world)
			if n==1:
				locate(world.vaults[i])
				if world.arcane:
					key(KEY_M)
					key(KEY_T)
					await capture("rune")
					key(KEY_M)
			world.opened[i] = true
		world.attuned = false
		locate(Planet.HEART)
		check_text(world)
		world.attuned = true
		check(g.boss_ready() and g.hud.objective(world).action==g.tr(world.trial.call_key),"Local challenge available")
		check_text(world)
		world.prize = Planet.HEART+Vector2i(11,0)
		check_text(world)
		locate(world.prize)
		if world.forge:
			key(KEY_M)
			key(KEY_T)
			await capture("chest")
			key(KEY_M)
		world.prize = Vector2i.ZERO
		world.prize_claimed = true
		check_text(world)
		locate(Planet.cell(Planet.LANDER))
	# Assemble a mixed chart for visual review, including a remote unclaimed chest.
	g.visited[Planet.FORGE].prize_claimed = false
	g.visited[Planet.FORGE].prize = Planet.HEART+Vector2i(11,0)
	g.visited[Planet.ICE].prize_claimed = false
	g.visited[Planet.OCEAN].prize_claimed = false
	g.visited[Planet.OCEAN].attuned = false
	g.planet.prize_claimed = false
	g.planet.opened.assign([true,false,false])
	g.pilot.position = Planet.LANDER
	key(KEY_E)
	key(KEY_LEFT)
	check(g.destination==Planet.FORGE and g.hud.objective(g.visited[g.destination]).tile==Planet.HEART+Vector2i(11,0),"Chart selects remote prize")
	await capture("routes")
	g.biome_demo = true
	key(KEY_ESCAPE)
	key(KEY_M)
	key(KEY_T)
	key(KEY_Z)
	check(g.hud.overview and not g.hud.tracking and g.pilot.position==Planet.LANDER,"Survey zoom leaves tracking without landing")
	print("Routes: ",checks-errors,"/",checks)
	g.finish(1 if errors else 0)
