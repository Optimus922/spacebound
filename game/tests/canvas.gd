extends SceneTree

const Game = preload("res://scripts/game.gd")
const Planet = preload("res://scripts/planet.gd")
const Deck = preload("res://scripts/deck.gd")
const Prologue = preload("res://scripts/prologue.gd")
const SIZE := Vector2(1280,720)
var game: Game
var checks := 0
var failures := 0

class CaveProbe extends Game.View:
	var rebuilt: Array[int] = []

	func _draw_cave_row(item: RID, y: int, left: int, right: int, origin: Vector2) -> void:
		rebuilt.append(y)
		super(item,y,left,right,origin)

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func click(at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	game._input(event)
	event.pressed = false
	game._input(event)

func check_cave_cache() -> void:
	var view: CaveProbe = game.view
	var world := game.planet
	var x := Planet.HOME
	var y := Planet.POOL-4
	game.pilot.position = Planet.center(Planet.HEART)
	world.write(x,y,Planet.AIR)
	view.snap()
	await physics_frame
	check(view.deep_back.visible and view.rebuilt.has(y),"Cave backing at core")
	view.rebuilt.clear()
	game.pilot.position.x += 2
	view.snap()
	await physics_frame
	check(view.rebuilt.is_empty(),"Pixel movement reuses underground rows")
	for id in [Planet.ROCK,Planet.LAMP,Planet.MAGMA,Planet.AIR]:
		world.write(x,y,id)
		view.rebuilt.clear()
		view.snap()
		await physics_frame
		check(view.rebuilt==[y,y+1],"Cell and shadow below refreshed for tile %d"%id)
	game.pilot.position = Planet.ORIGIN
	view.snap()
	await physics_frame
	check(not view.deep_back.visible,"Cached backing hidden above ground")

func check_core_rows() -> void:
	# Exercise the packed cell scans after camera and collision-window moves.
	var world := game.planet
	var row := Planet.POOL
	var space := game.get_world_2d().direct_space_state
	var query := PhysicsPointQueryParameters2D.new()
	query.collision_mask = 1
	for x in [0,Planet.HOME,Planet.W-1-Planet.PETROLEUM]:
		game.pilot.position = Planet.center(Vector2i(x,row))
		for id in range(Planet.PETROLEUM+1):
			world.write(x+id,row,id)
			world.write(x+id,row+1,Planet.ROCK)
		game.ground.follow(game.pilot.position,true)
		game.view.snap()
		await physics_frame
		for id in range(Planet.PETROLEUM+1):
			var solid := id!=Planet.AIR and id!=Planet.LAMP and not Planet.LIQUIDS.has(id)
			query.position = Planet.center(Vector2i(x+id,row))
			check(world.solid(x+id,row)==solid and space.intersect_point(query).is_empty()!=solid,
				"Core collision at x=%d for tile %d"%[x+id,id])
		check(game.view.last_y==Planet.H,"Core view reaches bottom")
	for id in Planet.LIQUIDS:
		if id!=Planet.WATER_LIQUID:
			check(Game.View.CORE_COLORS[id].size()==3,"Core palette %d"%id)

func run() -> void:
	var settings := "display/window/size/viewport_"
	check(Vector2(ProjectSettings.get_setting(settings+"width"),ProjectSettings.get_setting(settings+"height"))==SIZE,"Project viewport is 1280x720")
	check(Game._window_size(Vector2i(1280,720))==Vector2i(1280,720),"1280x720 fit")
	check(Game._window_size(Vector2i(1800,1200))==Vector2i(1280,720),"Integral scale fit")
	for room in [Vector2i(600,400),Vector2i(1280,720),Vector2i(1366,704),Vector2i(1920,1080),Vector2i(1512,930),Vector2i(3840,2080)]:
		var size := Game._window_size(room)
		check(size.x<=room.x and size.y<=room.y and size.x*9==size.y*16 and size.y>0,"Window fits "+str(room))
	game = Game.new()
	game.view.free()
	game.view = CaveProbe.new()
	game.isolated = true
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	var hud := game.hud
	var view := game.view
	check((hud.position+hud.SCENE*Vector2.ZERO)==Vector2.ZERO,"Scene transform starts below the screen edge")
	check((hud.position+hud.SCENE*Vector2(640,360))==Vector2(1280,720),"Scene transform fills 1280x720")
	var covered := false
	for child in view.get_children():
		if child is ColorRect and child.material==view.darkness:
			covered = child.size==SIZE
	check(hud.position==Vector2(320,180) and hud.SCREEN_SIZE==SIZE and covered,"Centered menu and full darkness pass")
	var far := Vector2(Planet.W,Planet.H)*Planet.T
	for point in [Vector2(8,12),Planet.ORIGIN,far-Vector2(8,8)]:
		game.pilot.position = point
		view.snap()
		check(view.cam==(point-Vector2(640,360)).clamp(Vector2.ZERO,far-SIZE),"Camera at "+str(point))
		check(view.first_x>=0 and view.first_y>=0 and view.last_x<=Planet.W and view.last_y<=Planet.H and view.last_x*Planet.T>=view.cam.x+1280 and view.last_y*Planet.T>=view.cam.y+720,"Visible tiles cover the view")
		for pixel in [Vector2(0,0),Vector2(1279,719),Vector2(443,366)]:
			var mouse := InputEventMouseMotion.new()
			mouse.position = pixel
			game._input(mouse)
			game.work.update(.1,false,false,false)
			check(game.work.tile==Planet.cell(view.cam+pixel) and hud.world_point(view.cam+pixel)+hud.position==pixel,"World pointer at "+str(pixel))
	game.pilot.position = Planet.ORIGIN
	view.snap()
	for slot in 10:
		click(Vector2(487+34*slot,692))
		check(game.slot==slot and not game.click_left,"Hotbar slot %d"%slot)
	click(Vector2(931,693))
	check(game.menu=="map","Map button at lower right")
	check(hud.chart_tile(hud.chart_point(Planet.cell(Planet.ORIGIN)))==Planet.cell(Planet.ORIGIN),"Map coordinates round-trip")
	click(Vector2(886,226))
	check(game.menu=="","Close centered map")
	click(Vector2(893,693))
	check(game.menu=="bag","Bag button at lower right")
	var items := Game.Inventory.LIQUID_BLOCKS.keys()
	for i in items.size():
		var item: int = items[i]
		var id: int = Game.Inventory.LIQUID_BLOCKS[item]
		check(Planet.LIQUIDS[id].item==item and hud._palette()[id]==Planet.LIQUIDS[id].tint,"Liquid icon and map %d"%item)
		game.bag.counts[item] = 1
		click(hud.position+hud._liquid_cargo(i).get_center())
		check(game.menu=="" and game.slot==item and not game.click_left,"Select liquid %d"%item)
		click(Vector2(893,693))
	click(Vector2(886,226))
	game.panels = 0
	click(Vector2(1164,17))
	check(game.panels==1 and not game.click_left,"Radar toggle at upper right")
	click(Vector2(1206,88))
	check(game.panels==3,"Toggle follows radar")
	game.guide.enabled = true
	game.guide.stage = "copper"
	click(Vector2(753,21))
	check(not game.guide.enabled and not game.click_left,"Guide dismiss at upper center")
	for locale in ["zh_CN","en"]:
		TranslationServer.set_locale(locale)
		for key in ["GUIDE_HIDE","MAP_HINT","PICK_SWITCH","BAG_HINT","PICK_MODULE_INSTALLED","ARM_BENCH","LIQUID_HYDROGEN","LIQUID_PETROLEUM","HAZARD_HYDROGEN","HAZARD_PETROLEUM"]:
			var label := game.tr(key)
			var limit := 72 if key=="GUIDE_HIDE" else 780
			check(label!=key and hud.FONT.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x<=limit,locale+" "+key)
			for edge in [Vector2.ZERO,SIZE-Vector2.ONE,Vector2(400,540)]:
				game.pointer = edge
				var box := hud.tag_box(label,hud.pointer)
				box.position += hud.position
				check(Rect2(Vector2.ZERO,SIZE).encloses(box) and not box.has_point(edge),"Label avoids cursor "+key)
		for i in Prologue.LINES.size():
			var caption: String = game.tr(Prologue.LINES[i])
			var source: String = game.tr(Prologue.SOURCE[i])
			check(hud.FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<=736,locale+" prologue caption "+str(i))
			check(hud.FONT.get_string_size(source,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x<=760,locale+" prologue source "+str(i))
		var intro_buttons: Array[Rect2] = []
		for entry in [[Prologue.LANGUAGE,"INT_LANG"],[Prologue.PAUSE,"INT_PAUSE"],[Prologue.NEXT,"INT_NEXT"],[Prologue.SKIP,"INT_SKIP"]]:
			var button: Rect2 = entry[0]
			var button_label: String = game.tr(entry[1])
			var screen_box := Rect2(hud.position+button.position,button.size)
			intro_buttons.append(screen_box)
			check(Rect2(Vector2.ZERO,SIZE).encloses(screen_box),locale+" prologue button bounds "+str(entry[1]))
			check(hud.FONT.get_string_size(button_label,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x<=button.size.x-8,locale+" prologue button text "+str(entry[1]))
		for i in intro_buttons.size():
			for j in range(i+1,intro_buttons.size()):
				check(not intro_buttons[i].intersects(intro_buttons[j]),locale+" prologue buttons do not overlap")
		var play_hint: String = game.tr("CAB_PLAY")
		check(hud.FONT.get_string_size(play_hint,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x<=760,locale+" cabin footer hint fits")
		for planet_id in Planet.TITLES.size():
			var planet_name: String = game.tr(Planet.TITLES[planet_id])
			var town_name: String = game.tr(Deck.TOWNS[planet_id])
			var home_title: String = game.tr("CAB_SHIP").format({"name":planet_name})
			var town_title: String = game.tr("CAB_SITE").format({"planet":planet_name,"name":town_name})
			var progress: String = game.tr("TOWN_PROGRESS").format({"n":2})
			var progress_width: float = hud.FONT.get_string_size(progress,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
			check(28+hud.FONT.get_string_size(home_title,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x<400-progress_width*.5-12,locale+" home header "+str(planet_id))
			check(28+hud.FONT.get_string_size(town_title,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x<400-progress_width*.5-12,locale+" district header "+str(planet_id))
			check(400+progress_width*.5<655-12,locale+" district progress "+str(planet_id))
			for place_key in Deck.PLACES[planet_id]:
				var place: String = game.tr(place_key)
				var action: String = game.tr("CAB_WALK").format({"name":place})
				check(hud.FONT.get_string_size(action,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x<=200,locale+" district action "+place_key)
			for voice_key in Deck.VOICES[planet_id]:
				check(hud.FONT.get_string_size(game.tr(voice_key),HORIZONTAL_ALIGNMENT_LEFT,-1,12).x<=760,locale+" district dialogue "+voice_key)
	await check_cave_cache()
	await check_core_rows()
	print("CANVAS: %d/%d checks passed"%[checks-failures,checks])
	game.finish(int(failures>0))
