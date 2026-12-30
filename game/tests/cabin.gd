extends SceneTree

const Game = preload("res://scripts/game.gd")
const Planet = preload("res://scripts/planet.gd")
const Cabin = preload("res://scripts/cabin.gd")
const Deck = preload("res://scripts/deck.gd")
const Store = preload("res://scripts/save.gd")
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

func key(code: Key, shift := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	event.shift_pressed = shift
	g._input(event)

func click(pos: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.position = pos+g.hud.position
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	g._input(event)
	event.pressed = false
	g._input(event)
	g.mouse_active = false

func scene_click(pos: Vector2) -> void:
	click(g.hud.SCENE*pos)

func capture(label: String) -> void:
	if out.is_empty():
		return
	g.toast_time = 0
	g.view.snap()
	for i in 2:
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var path := out.path_join(label+"-"+TranslationServer.get_locale()+".png")
		check(image.get_size()==Vector2i(1280,720) and image.save_png(path)==OK,label)
		key(KEY_L)

func go(i: int) -> void:
	for n in 650:
		if absf(g.cabin.x-Cabin.center(i))<=1.3:
			break
		g.deck.step(1.0/60,signf(Cabin.center(i)-g.cabin.x))
	check(g.cabin.station()==i,"Walk to bay %d"%i)
	g.deck.step(.016,0)

func furniture() -> void:
	var c := g.cabin
	var bag := g.bag
	go(1)
	key(KEY_C)
	check(g.menu=="","Fixed cargo station protected")
	key(KEY_E)
	key(KEY_RIGHT)
	var n := bag.counts[2]
	check(c.cargo[2]==1,"Store one")
	key(KEY_RIGHT,true)
	check(c.cargo[2]==n+1 and bag.counts[2]==0,"Store stack")
	await capture("hold")
	key(KEY_LEFT)
	click(g.deck._transfer_box(2).get_center())
	check(c.cargo[2]==0 and bag.counts[2]==n+1,"Return entire stack")
	click(g.deck._page_box(false).get_center())
	key(KEY_RIGHT)
	check(c.cargo[26]==1,"Third cargo page")
	check(not c.transfer(bag,13,1) and not c.transfer(bag,0,1),"No equipment deposits")
	key(KEY_ESCAPE)
	go(4)
	key(KEY_E)
	check(c.crop==0,"Plant seed")
	var supply := bag.counts[14]
	key(KEY_E)
	check(bag.counts[14]==supply,"No early yield")
	key(KEY_C)
	click(g.deck._row(9).get_center())
	click(Deck.ACTION.get_center())
	check(c.slots[4]==Cabin.EMPTY and c.stock[Cabin.GARDEN]==1,"Pack planted garden")
	c.advance(65)
	check(c.crop==0,"Growth pauses while packed")
	go(6)
	key(KEY_E)
	click(g.deck._row(4).get_center())
	click(Deck.ACTION.get_center())
	c.advance(60)
	key(KEY_E)
	check(c.crop<0 and bag.counts[14]==supply+3,"Replant in another bay and harvest once")
	go(7)
	key(KEY_E)
	await capture("extend")
	var plates := bag.counts[8]
	bag.counts[8] = 0
	var before := bag.counts.duplicate()
	key(KEY_ENTER)
	check(c.level()==0 and bag.counts==before,"Expansion is atomic")
	bag.counts[8] = plates
	key(KEY_ENTER)
	check(c.level()==1 and c.slots[7]==0,"First expansion")
	go(11)
	key(KEY_E)
	click(Deck.ACTION.get_center())
	check(c.level()==2 and not c.expand(bag) and c.slots.size()==16,"Both hull extensions")
	go(15)
	check(g.deck.scroll()==8*Cabin.STEP,"Expanded cabin scrolls to its right edge")
	scene_click(Vector2(639,210))
	check(g.deck.walk_to==-1,"Right bulkhead is outside the last bay")
	scene_click(Vector2(607,210))
	check(g.deck.walk_to==15,"Rightmost visible pixel in last bay")
	scene_click(Vector2(32,210))
	check(g.deck.walk_to==8,"First complete bay after scrolling")
	g.deck.walk_to = -1
	for i in [7,8,9,10,11,12]:
		go(i)
		key(KEY_C)
		click(g.deck._row(i-6).get_center())
		if i==8:
			await capture("furnish")
		click(Deck.ACTION.get_center())
		check(c.slots[i]==i and g.menu=="","Place furniture %d"%i)
	go(8)
	key(KEY_E)
	check(g.menu=="arsenal","Armory linked")
	key(KEY_ESCAPE)
	go(9)
	var meds := bag.counts[6]
	key(KEY_E)
	check(bag.counts[6]==meds+2,"Med bay conversion")
	go(12)
	key(KEY_E)
	check(not c.lamp_on,"Toggle light")
	key(KEY_E)
	go(11)
	key(KEY_E)
	check(not g.deck._claimed(0),"No trophy for an unclaimed chest")
	await capture("gallery")
	key(KEY_ESCAPE)

func merchant() -> void:
	var id := g.planet.kind
	g.pilot.position = g.deck.post
	key(KEY_E)
	check(g.menu=="crew" and g.deck.crew_id==id,"Talk at local stall")
	if not id:
		await capture("request")
	if id%2:
		click(Deck.STREET.get_center())
	else:
		key(KEY_V)
	check(g.deck.street and not g.cabin.inside,"Enter district")
	scene_click(Vector2(0,190))
	check(g.deck.walk_to==0,"Left edge targets street exit")
	scene_click(Vector2(639,190))
	check(g.deck.walk_to==3,"Right edge targets last landmark")
	for j in [2,3]:
		scene_click(Vector2(Deck.STREET_STOPS[j],190))
		for frame in 90:
			g.deck.town_step(1.0/60,0)
		check(g.deck.local_stop==j-2,"Inspect landmark")
	await capture("district-%d"%id)
	check(g.cabin.visits[id]==3,"Both local stories collected")
	click(Vector2(554,404))
	check(g.deck.street and g.deck.local_stop==1,"Blank footer does not move player")
	click(Deck.EXIT.get_center())
	check(not g.deck.street and g.pilot.position==g.deck.post,"District exit button returns to stall")
	key(KEY_E)
	var job: Dictionary = Cabin.CONTRACTS[id]
	var before := g.bag.counts[job.give]
	key(KEY_ENTER)
	check(g.cabin.crew[id]==1 and g.bag.counts[job.give]==before+job.quantity,"Complete local request")
	check(not g.cabin.exchange(g.bag,id,true),"No duplicate job reward")
	key(KEY_DOWN)
	var trade: Dictionary = Cabin.BARTER[id]
	var qty := g.bag.counts[trade.give]
	key(KEY_ENTER)
	check(g.bag.counts[trade.give]==qty+trade.quantity,"Trade")
	key(KEY_UP)
	key(KEY_ENTER)
	check(g.menu=="" and g.cabin.crew[id]==2,"Recruit once")
	key(KEY_E)
	qty = g.bag.counts[trade.give]
	key(KEY_ENTER)
	check(g.bag.counts[trade.give]==qty+trade.quantity and g.cabin.crew[id]==2,"Unattended market still trades after recruiting")
	key(KEY_ESCAPE)
	g.pilot.position = Planet.LANDER

func travel(id: int) -> void:
	g.pilot.position = Planet.LANDER
	key(KEY_E)
	click(g.hud._orbit_box(id).get_center())
	key(KEY_ENTER)
	check(g.menu=="flight","Depart")
	g._arrive()
	check(g.planet.kind==id and not g.cabin.inside,"Arrive outside")

func chapter() -> void:
	go(3)
	key(KEY_E)
	await capture("photo")
	key(KEY_ENTER)
	check(g.cabin.chapter==Cabin.UNREAD,"Wrong star keeps puzzle open")
	click(Vector2(440,138)+Deck.EXTRA)
	check(g.cabin.chapter==Cabin.FORK,"Identify the extra star")
	key(KEY_M)
	await capture("orbit")
	key(KEY_ENTER)
	check(g.menu=="flight","Use cabin chart")
	g._arrive()
	check(g.planet.frost and not g.cabin.inside,"Leave cabin on arrival")
	await merchant()
	key(KEY_M)
	key(KEY_J)
	check(g.hud._map_objective().tile==g.planet.vaults[0],"Find first fork")
	await capture("ice-map")
	key(KEY_1)
	key(KEY_E)
	check(g.menu=="tune","Story respects tuning requirement")
	for i in 6:
		g.tune.tick(g,1)
	for note in g.tune.notes:
		key(KEY_1+note)
	check(g.planet.opened[0] and g.cabin.chapter==Cabin.FORK,"Tune without skipping clue")
	var crystals := g.bag.counts[11]
	key(KEY_E)
	await capture("echo")
	key(KEY_ENTER)
	check(g.cabin.chapter==Cabin.ARCHIVE and g.bag.counts[11]==crystals,"Record once, no duplicate fork loot")
	travel(Planet.OCEAN)
	await merchant()
	key(KEY_M)
	key(KEY_J)
	key(KEY_3)
	key(KEY_E)
	check(g.planet.opened[2] and g.cabin.chapter==Cabin.ARCHIVE and g.menu=="","Power archive before investigating")
	key(KEY_M)
	key(KEY_J)
	await capture("sea-map")
	key(KEY_M)
	key(KEY_E)
	check(g.menu=="story","Already powered archive remains usable")
	key(KEY_ENTER)
	check(g.cabin.chapter==Cabin.COMPARE,"Retrieve history")
	for world in [Planet.FORGE,Planet.ARCANE]:
		travel(world)
		await merchant()
	key(KEY_N)
	go(3)
	key(KEY_E)
	await capture("compare")
	key(KEY_ENTER)
	check(g.cabin.chapter==Cabin.COMPLETE and g.cabin.stock[Cabin.PROJECTOR]==1,"Unique reward")
	await capture("ending")
	key(KEY_ENTER)
	go(4)
	key(KEY_C)
	click(g.deck._row(8).get_center())
	key(KEY_ENTER)
	check(g.cabin.slots[4]==Cabin.PROJECTOR,"Place star projector")
	key(KEY_E)
	key(KEY_ENTER)
	check(g.cabin.stock[Cabin.PROJECTOR]==0 and not g.cabin.install(g.bag,13,Cabin.PROJECTOR),"Replay cannot duplicate reward")
	await capture("home")
	go(11)
	for id in 5:
		var w: Planet = g.planet if g.planet.kind==id else g.visited[id]
		w.prize_claimed = true
		check(g.deck._claimed(id),"Show each local trophy")
	key(KEY_E)
	await capture("trophies")
	key(KEY_ESCAPE)
	for id in 5:
		var w: Planet = g.planet if g.planet.kind==id else g.visited[id]
		w.prize_claimed = false
	go(4)
	key(KEY_P)
	key(KEY_P)
	check(g.deck.crew_id==1,"Cycle crew")
	await capture("crew")
	key(KEY_ESCAPE)
	key(KEY_J)
	await capture("log")
	key(KEY_ESCAPE)

func save_check() -> void:
	var store := Store.new()
	store.file = "user://cabin-check-%s.sav"%Time.get_ticks_usec()
	check(store.commit(g),"Save aboard")
	var data := store.read()
	check(not data.is_empty(),"Read current cabin")
	if data.is_empty():
		return
	var previous := data.duplicate()
	previous.version = 8
	previous.counts = data.counts.slice(0,41)
	previous.cabin = data.cabin.duplicate()
	previous.cabin.cargo = data.cabin.cargo.slice(0,41)
	check(store.valid(previous),"Accept v8 backpack and cabin with 41 slots")
	store.restore(g,previous)
	g._bind_world()
	check(g.bag.counts.size()==43 and g.cabin.cargo.size()==43 and g.cabin.cargo[26]==1 and g.bag.counts[41]==0 and g.cabin.cargo[42]==0,"Expand v8 cargo without changing stock")
	var old := data.duplicate()
	old.version = 7
	old.erase("cabin")
	check(store.valid(old),"Accept pre-cabin five-world save")
	for key_name in ["stock","slots","crew","cargo","crop","chapter","x","lamp_on"]:
		var broken: Dictionary = data.cabin.duplicate(true)
		broken[key_name] = -5
		check(not Cabin.valid(broken),"Reject corrupted "+key_name)
	var moved := data.duplicate()
	moved.pos = Planet.ORIGIN
	check(not store.valid(moved),"Do not resume aboard far from the lander")
	store.restore(g,data)
	g._bind_world()
	check(g.cabin.inside and g.cabin.chapter==Cabin.COMPLETE and g.cabin.slots[4]==Cabin.PROJECTOR and g.cabin.cargo[26]==1 and g.cabin.crew.count(2)==5 and g.cabin.visits.count(3)==5,"Restore crew, discoveries, prize, position and cargo")
	store.restore(g,old)
	g._bind_world()
	check(not g.cabin.inside and g.cabin.chapter==0 and g.cabin.level()==0 and g.visited.size()==4 and g.planet.arcane,"Upgrade v7 with starter cabin")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.file))

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	g = Game.new()
	g.cabin_demo = true
	root.add_child(g)
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	check(g.cabin.inside and g.isolated and g.sound.loops.windowlight.playing,"Cabin demo and score")
	var t := g.elapsed
	var pilot := g.pilot.position
	for i in 4:
		g._physics_process(.016)
	check(g.elapsed==t and g.pilot.position==pilot,"Outdoor simulation frozen")
	await capture("start")
	scene_click(Vector2(Cabin.center(1),212))
	for frame in 80:
		g._physics_process(.016)
	check(g.cabin.station()==1 and g.menu=="hold","Click to walk to a station and open it")
	key(KEY_ESCAPE)
	click(Deck.USE.get_center())
	check(g.menu=="hold","Cabin action button")
	key(KEY_ESCAPE)
	click(Deck.LOG.get_center())
	check(g.menu=="journal","Cabin log button")
	key(KEY_ESCAPE)
	await furniture()
	click(Deck.EXIT.get_center())
	g.pilot.position = Planet.ORIGIN
	key(KEY_N)
	check(not g.cabin.inside,"Board only near lander")
	await capture("post")
	var pier := Planet.cell(g.deck.post)
	var tile := g.planet.at(pier.x,pier.y)
	g.planet.write(pier.x,pier.y,Planet.AIR)
	g.deck.place_post(g.planet)
	check(Planet.cell(g.deck.post)!=pier,"Relocate after mining the stall floor")
	g.planet.write(pier.x,pier.y,tile)
	g.deck.place_post(g.planet)
	await merchant()
	key(KEY_E)
	click(Deck.BOARD.get_center())
	check(g.cabin.inside,"Board from orbit")
	await chapter()
	save_check()
	print("Cabin: ",checks-errors,"/",checks)
	g.finish(1 if errors else 0)
