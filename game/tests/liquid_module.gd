extends SceneTree

const Game = preload("res://scripts/game.gd")
const Inventory = preload("res://scripts/inventory.gd")
const Planet = preload("res://scripts/planet.gd")

var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func point_at(game: Game, tile: Vector2i) -> void:
	game.pilot.position = Planet.center(tile)+Vector2(0,18)
	game.view.snap()
	game.pointer = Planet.center(tile)-game.view.cam
	game.work.reset_cut()

func mine(game: Game, tile: Vector2i) -> void:
	point_at(game,tile)
	game.slot = 0
	game.work.update(5.0,true,false,true)

func run() -> void:
	for locale in ["zh_CN","en"]:
		TranslationServer.set_locale(locale)
		check(tr("ITEM_LIQUID_MODULE")!="ITEM_LIQUID_MODULE" and
			tr("ITEM_SHELLSTONE")!="ITEM_SHELLSTONE" and tr("BUILD_CARGO")!="BUILD_CARGO",
			"Mining and building labels are translated in "+locale)
	var game := Game.new()
	game.biome_demo = true
	root.add_child(game)
	for i in 5:
		await physics_frame
	game.set_physics_process(false)
	var tile := Vector2i(Planet.HOME+12,Planet.SEA+4)
	game.planet.write(tile.x,tile.y,Planet.SHELLSTONE)
	var before := game.bag.counts[38]
	mine(game,tile)
	check(game.bag.counts[Inventory.LIQUID_MODULE]==0 and game.bag.counts[38]==before+1 and game.planet.at(tile.x,tile.y)==Planet.AIR,
		"Ordinary pick mines terrain and grants the corresponding buildable block without module")
	game.planet.write(tile.x,tile.y,Planet.SHELLSTONE)
	var unmodded_liquid := Vector2i(tile.x+2,tile.y)
	game.planet.write(unmodded_liquid.x,unmodded_liquid.y,Planet.WATER_LIQUID)
	var unmodded_water_before := game.bag.counts[Planet.LIQUIDS[Planet.WATER_LIQUID].item]
	point_at(game,unmodded_liquid)
	game.work.update(.1,true,false,true)
	check(game.planet.liquid_at(unmodded_liquid.x,unmodded_liquid.y)==Planet.WATER_LIQUID and
		game.bag.counts[Planet.LIQUIDS[Planet.WATER_LIQUID].item]==unmodded_water_before,
		"Liquid remains unavailable before module installation")
	for id in {16:10,18:10,11:10}:
		game.bag.counts[id]=10
	check(game.bag.make(9,game.repaired) and game.bag.counts[Inventory.LIQUID_MODULE]==1,
		"Crafting installs the liquid module")
	mine(game,tile)
	check(game.bag.counts[38]==before+2 and game.planet.at(tile.x,tile.y)==Planet.AIR,
		"Ordinary mining remains enabled with module installed")
	var place := Vector2i(tile.x+1,tile.y)
	game.planet.write(place.x,place.y,Planet.AIR)
	game.planet.write(place.x,place.y+1,Planet.ROCK)
	game.slot=38
	point_at(game,place)
	game.pilot.position=Planet.center(place)+Vector2(-48,18)
	game.view.snap()
	game.pointer=Planet.center(place)-game.view.cam
	game.work.update(.1,false,true,true)
	check(game.planet.at(place.x,place.y)==Planet.SHELLSTONE and game.bag.counts[38]==before+1,
		"Mined planet block can be selected and placed")
	var liquid := Vector2i(tile.x+2,tile.y)
	game.planet.write(liquid.x,liquid.y,Planet.WATER_LIQUID)
	var water_item: int = Planet.LIQUIDS[Planet.WATER_LIQUID].item
	var water_before := game.bag.counts[water_item]
	point_at(game,liquid)
	game.slot=0
	game.work.cooldown=0
	game.work.update(.1,true,false,true)
	check(game.bag.counts[water_item]==water_before+1 and game.planet.at(liquid.x,liquid.y)==Planet.AIR,
		"Pickaxe collects a full liquid cell with module installed")
	var partial := Vector2i(liquid.x+1,liquid.y)
	game.planet.write(partial.x,partial.y,Planet.WATER_LIQUID)
	game.planet.liquid_amount[partial.y*game.planet.cols+partial.x]=128
	point_at(game,partial)
	game.work.update(.1,true,false,true)
	check(game.bag.counts[water_item]==water_before+1 and game.planet.liquid_at(partial.x,partial.y)==Planet.WATER_LIQUID,
		"Partially filled cells are not collected")
	for kind in 5:
		var material: int = Planet.SURFACE_BLOCKS[kind]
		var item: int = Planet.DROPS[material]
		var sample := Vector2i(Planet.HOME+40+kind*2,Planet.SEA+25)
		game.planet.write(sample.x,sample.y,material)
		var stock := game.bag.counts[item]
		mine(game,sample)
		check(game.bag.counts[item]==stock+1 and Inventory.TILES.has(item) and
			Inventory.TILES[item]==material,
			"Planet %d surface block drops and places its matching material"%kind)
	game.slot=1
	game.bag.weapons[0]=true
	game.bag.equipped=0
	var energy_before := game.pilot.energy
	game.work.update(.1,true,false,true)
	check(not game.shots.is_empty() and game.pilot.energy<energy_before,
		"Weapon firing remains available after module installation")
	print("LIQUID MODULE: %d/%d checks passed" % [checks-failures,checks])
	game.finish(int(failures>0))
