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

func run() -> void:
	for locale in ["zh_CN","en"]:
		TranslationServer.set_locale(locale)
		check(tr("ITEM_LIQUID_MODULE")!="ITEM_LIQUID_MODULE" and
			tr("DESC_LIQUID_MODULE")!="DESC_LIQUID_MODULE" and tr("LIQUID_CARGO")!="LIQUID_CARGO",
			"Liquid module and inventory labels are translated in "+locale)
	var game := Game.new()
	game.biome_demo = true
	root.add_child(game)
	for i in 5:
		await physics_frame
	game.set_physics_process(false)
	var tile := Vector2i(Planet.HOME+12,Planet.SEA+4)
	game.planet.write(tile.x,tile.y,Planet.COPPER)
	point_at(game,tile)
	game.slot = 0
	var copper_before := game.bag.counts[10]
	game.work.update(5.0,true,false,true)
	check(game.bag.counts[10]==copper_before+1 and game.planet.at(tile.x,tile.y)==Planet.AIR,
		"Mining still works before installing the liquid module")

	var water := Vector2i(tile.x+2,tile.y)
	game.planet.write(water.x,water.y,Planet.WATER_LIQUID)
	var water_item: int = Planet.LIQUIDS[Planet.WATER_LIQUID].item
	var water_before := game.bag.counts[water_item]
	point_at(game,water)
	game.work.update(.1,true,false,true)
	check(game.bag.counts[water_item]==water_before and game.planet.liquid_at(water.x,water.y)==Planet.WATER_LIQUID,
		"Pickaxe cannot collect liquid without the module")

	for item in {16:4,18:3,11:5}:
		game.bag.counts[item] = 10
	check(game.bag.can_make(9,game.repaired) and game.bag.make(9,game.repaired),
		"Crafting the liquid module installs it in the pickaxe")
	check(game.bag.counts[Inventory.LIQUID_MODULE]==1,"Installed module is part of saved inventory")
	point_at(game,water)
	game.work.update(.1,true,false,true)
	check(game.bag.counts[water_item]==water_before+1 and game.planet.at(water.x,water.y)==Planet.AIR,
		"Pickaxe action collects a full liquid cell with the module installed")
	var partial := Vector2i(water.x+1,water.y)
	game.planet.write(partial.x,partial.y,Planet.WATER_LIQUID)
	game.planet.liquid_amount[partial.y*game.planet.cols+partial.x] = 128
	point_at(game,partial)
	game.work.update(.1,true,false,true)
	check(game.planet.liquid_at(partial.x,partial.y)==Planet.WATER_LIQUID and game.bag.counts[water_item]==water_before+1,
		"Partially filled cells are not collected")
	game.bag.counts[water_item] = game.Cabin.MAX_COUNT
	var full := Vector2i(partial.x+1,partial.y)
	game.planet.write(full.x,full.y,Planet.WATER_LIQUID)
	point_at(game,full)
	game.work.update(.1,true,false,true)
	check(game.bag.counts[water_item]==game.Cabin.MAX_COUNT and game.planet.liquid_at(full.x,full.y)==Planet.WATER_LIQUID,
		"Inventory capacity prevents collection without deleting the liquid")

	game.slot = 1
	game.bag.weapons[0] = true
	game.bag.equipped = 0
	var energy_before := game.pilot.energy
	game.work.update(.1,true,false,true)
	check(not game.shots.is_empty() and game.pilot.energy<energy_before,
		"Weapon firing remains available after module installation")
	print("LIQUID MODULE: %d/%d checks passed" % [checks-failures,checks])
	game.finish(int(failures>0))
