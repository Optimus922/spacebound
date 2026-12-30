extends SceneTree

const Game = preload("res://scripts/game.gd")
const Planet = preload("res://scripts/planet.gd")
const Inventory = preload("res://scripts/inventory.gd")
const Foe = preload("res://scripts/foe.gd")
const SaveData = preload("res://scripts/save.gd")
var g: Game
var checks := 0
var errors := 0
var out := ""

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error(label)

func key(k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	g._input(e)

func click(position: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.position = position+g.hud.position
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	g._input(e)
	e.pressed = false
	g._input(e)

func snap(label: String) -> void:
	if out.is_empty():
		return
	g.toast_time = 0
	g.mouse_active = false
	g.view.snap()
	for locale in ["zh_CN","en"]:
		TranslationServer.set_locale(locale)
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		expect(im.get_size()==Vector2i(1280,720) and im.save_png(out.path_join(label+"-"+locale+".png"))==OK,label)
	TranslationServer.set_locale("zh_CN")

func check_planet(p: Planet) -> void:
	var guns := {}
	var styles := {}
	var surface := 0
	var deep := 0
	var safe := true
	var bays := 0
	for pt: Vector2i in p.caches:
		var loot := g.bag.contents(p,pt)
		guns[loot.weapon] = true
		styles[p.caches[pt].style] = true
		bays += int(p.caches[pt].style>0)
		surface += int(pt.y==p.surface[pt.x])
		deep += int(pt.y>255)
		safe = safe and p.solid(pt.x,pt.y) and p.clear_above(pt.x,pt.y) and pt.y<Planet.CORE_TOP
		for vault in p.vaults:
			safe = safe and pt.distance_to(vault)>16
	print(p.title()," caches=",p.caches.size()," bays=",bays," surface=",surface," deep=",deep," guns=",guns.keys())
	expect(safe and surface>0 and deep>0,"Clear floors away from objectives")
	expect(styles.size()==3 and guns.has(0) and guns.has(5) and guns.has(6) and guns.has(7) and guns.has(8),"Wilderness, two bay designs and all hybrids")

func check_bench() -> void:
	g.arm(0)
	key(KEY_B)
	await snap("bag")
	click(g.hud.WORK_TAB.get_center())
	expect(g.menu=="arsenal","Mouse switches from bag to armory")
	key(KEY_UP)
	expect(g.hud.choice==Inventory.GUNS.size()-1,"Keyboard wraps to last weapon")
	for i in range(Inventory.GUNS.size()-9):
		key(KEY_UP)
	expect(g.hud.choice==8,"Return to Orbit ray")
	await snap("orbit-ray")
	key(KEY_UP)
	await snap("veil-dart")
	key(KEY_UP)
	await snap("rift")
	var old := g.bag.counts.duplicate()
	g.bag.counts[Inventory.ELECTROCYTE] = 0
	key(KEY_ENTER)
	expect(g.menu=="arsenal" and not g.bag.weapons[6] and g.bag.counts[19]==old[19],"Insufficient parts do not consume ore")
	g.bag.counts = old.duplicate()
	click(g.hud._gun_row(5).get_center())
	await snap("bench")
	click(g.hud.ARM_ACTION.get_center())
	expect(g.slot==1 and g.bag.equipped==5 and g.bag.counts[19]==old[19]-5 and g.bag.counts[14]==old[14]-5 and g.bag.counts[24]==old[24]-4,"Forge with ore, plant and monster drops")
	old = g.bag.counts.duplicate()
	key(KEY_Q)
	expect(g.bag.equipped==0,"Cycle skips locked weapons")
	key(KEY_G)
	for i in range(Inventory.GUNS.size()-5):
		key(KEY_UP)
	key(KEY_ENTER)
	expect(g.menu=="" and g.bag.equipped==5 and old==g.bag.counts,"Reequip for free")
	for i in range(1,Inventory.GUNS.size()):
		g.arm(i)
		expect(g.bag.equipped==i and g.bag.weapons[i],"Equip gun %d"%i)

func check_box() -> Vector2i:
	var target := g.nearby()
	expect(target.get("type")=="cache","Demo starts at a real chest")
	if not target.has("id"):
		return Vector2i.ZERO
	var point: Vector2i = target.id
	var roll := g.bag.contents(g.planet,point)
	expect(roll.weapon>0 and g.planet.caches[point].style>0,"Demo uses a populated weapon bay")
	await snap("cache")
	key(KEY_M)
	key(KEY_Z)
	await snap("chart")
	key(KEY_M)
	var before := g.bag.counts.duplicate()
	key(KEY_E)
	expect(g.menu=="loot" and g.planet.caches[point].opened and g.planet.opened.count(true)==0,"Loot is separate from quest progress")
	await snap("loot")
	for item in roll.items:
		expect(g.bag.counts[item]==before[item]+roll.items[item],"Cache material deposited")
	click(g.hud.TAKE.get_center())
	expect(g.menu=="" and g.bag.equipped==roll.weapon,"Equip chest weapon immediately")
	before = g.bag.counts.duplicate()
	key(KEY_E)
	expect(before==g.bag.counts and g.menu=="","No duplicate payout")
	return point

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	g = Game.new()
	g.arsenal_demo = true
	root.add_child(g)
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.pilot.hurt_time = 0
	g.elapsed = 62
	g.pointer = Vector2(500,184)
	expect(g.isolated,"Demo isolated")
	check_planet(g.planet)
	var first := await check_box()
	expect(first!=Vector2i.ZERO,"Real cache position")
	await check_bench()
	await check_combat()
	await check_saves(first)
	print("ARSENAL: %d/%d checks passed"%[checks-errors,checks])
	g.finish(int(errors>0))

func target_at(id: int, species: int, offset: Vector2, health := 400) -> Foe:
	var foe := Foe.new()
	foe.start(id,Vector3i(Planet.HOME,Planet.SEA,species),2)
	foe.position = g.pilot.core()+offset+Vector2(0,11)
	foe.max_hp = health
	foe.hp = health
	g.foes.append(foe)
	g.add_child(foe)
	return foe

func fire(id: int, delta := Vector2(180,0)) -> void:
	g.shots.clear()
	g.arm(id)
	g.pilot.energy = 100
	g.pointer = g.pilot.core()+delta-g.view.cam
	g.work.shoot(g.pilot.core()+delta)

func check_combat() -> void:
	g.home()
	g.shaking = false
	g.pilot.hurt_time = 0
	g.dust.clear()
	var wall := Planet.cell(g.pilot.core()+Vector2(70,0))
	var behind := target_at(8001,Foe.WALKER,Vector2(128,0))
	var far := target_at(8002,Foe.GLIDER,Vector2(206,0))
	var jelly := target_at(8003,Foe.JELLY,Vector2(161,0))
	g.planet.write(wall.x,wall.y,Planet.ROCK)
	fire(0)
	g.work.bullets(.5)
	expect(g.shots.is_empty() and behind.hp==400,"No tunnelling on long frames")
	fire(2)
	expect(behind.hp==400 and g.shots[0].pos.x==wall.x*16,"Beam stops at rock face")
	fire(4)
	g.work.bullets(.4)
	expect(behind.hp==346 and far.hp==400,"Phase bullet through rock hits first foe only")
	fire(6)
	expect(behind.hp==247 and far.hp==301 and jelly.hp==400,"Phase laser through terrain and enemies; jelly untouched")
	await snap("beam")
	g.work.bullets(.2)
	expect(g.shots.is_empty() and far.hp==301 and g.planet.at(wall.x,wall.y)==Planet.ROCK,"Laser trace expires without extra damage")
	behind.position.y -= 42
	far.position.x += 500
	for y in range(wall.y-3,wall.y):
		g.planet.write(wall.x,y,Planet.ROCK)
	fire(8)
	expect(behind.hp==247 and g.shots[0].pos.y==g.pilot.core().y,"Orbit cannot acquire through rock")
	fire(7)
	g.work.bullets(1.0/60)
	expect(g.shots[0].dir.y<0,"Dart turns before entering wall")
	for i in 35:
		g.work.bullets(1.0/60)
	expect(behind.hp==183 and g.shots.is_empty(),"Dart crosses wall and hits off-axis foe once")
	for y in range(wall.y-3,wall.y+1):
		g.planet.write(wall.x,y,Planet.AIR)
	fire(8)
	expect(behind.hp==115 and g.pilot.energy==83,"Beam acquires visible off-axis foe")
	behind.position.y += 42
	far.position.x -= 500
	fire(8,Vector2(180,-45))
	expect(behind.hp==47 and far.hp==233 and jelly.hp==400,"Pulse reacquires and pierces enemies only")
	behind.hp = 247
	far.hp = 301
	fire(2)
	expect(behind.hp==194 and far.hp==248,"Unobstructed laser pierces")
	fire(1,Vector2(200,-100))
	expect(g.shots.size()==5 and g.shots[0].dir!=g.shots[4].dir and g.pilot.energy==87,"Single cost for a spread")
	g.work.bullets(.34)
	await snap("spread")
	behind.position.y -= 75
	far.position.x += 240
	fire(3)
	for i in 35:
		g.work.bullets(1.0/60)
	expect(behind.hp==159,"Seeker bends to an off-axis foe")
	fire(5)
	g.arm(0)
	for i in 45:
		g.work.bullets(1.0/60)
	expect(behind.hp<=107,"Multiple pellets track independently after switching guns")
	g.pilot.energy = 3
	g.work.shoot(behind.core())
	expect(g.shots.is_empty() and g.pilot.energy==3,"No energy, no shot")
	behind.position.x += 600
	for kind in [Foe.WALKER,Foe.GLIDER,Foe.EEL]:
		var enemy := target_at(8010+kind,kind,Vector2(60,0),10)
		enemy.depth_rank = 4 if kind==Foe.EEL else 0
		var before := g.bag.counts.duplicate()
		fire(1)
		g.work.bullets(.25)
		expect(g.planet.defeated.has(8010+kind) and g.bag.counts[11]==before[11]+1 and g.bag.counts[24+kind]==before[24+kind]+(3 if kind==Foe.EEL else 1),"One loot payout per kill, species %d"%kind)

func check_saves(first: Vector2i) -> void:
	var store := SaveData.new()
	store.file = "user://arsenal-check-%s.sav"%Time.get_ticks_usec()
	g.arm(6)
	var p := g.planet
	for pt: Vector2i in p.caches:
		var roll := g.bag.contents(p,pt)
		if not p.caches[pt].opened and roll.weapon:
			var before := g.bag.counts[11]
			var result := g.bag.collect(p,pt)
			expect(result.salvaged and g.bag.counts[11]==before+5+roll.items.get(11,0),"Duplicate gun salvage")
			break
	for id in [Planet.ICE,Planet.OCEAN]:
		g._prepare(id)
		check_planet(g.visited[id])
		var point: Vector2i = g.visited[id].caches.keys()[0]
		g.bag.collect(g.visited[id],point)
	g.visited[Planet.ICE].opened.fill(true)
	expect(g.bag.energy_cost(6,g.harmonic())==18,"Ice reward applies to advanced guns")
	expect(store.commit(g),"Commit arsenal and three worlds")
	var state := store.read()
	var clone := Game.new()
	store.restore(clone,state)
	expect(clone.bag.weapons==g.bag.weapons and clone.bag.equipped==6 and clone.bag.counts==g.bag.counts,"Restore gear and materials")
	expect(clone.planet.caches==p.caches and clone.bag.collect(clone.planet,first).is_empty(),"No reroll on reload")
	for id in g.visited:
		expect(clone.visited[id].caches==g.visited[id].caches,"Restore offworld chests")
	state.version = 6
	state.counts = state.counts.slice(0,27)
	state.weapons = state.weapons.slice(0,9)
	expect(store.valid(state),"Accept nine-gun v6 save")
	store.restore(clone,state)
	expect(clone.bag.counts.size()==Inventory.NAMES.size() and clone.bag.weapons.slice(0,9)==state.weapons and not clone.bag.weapons[9],"Preserve nine guns and expand inventory")
	state.weapons = state.weapons.slice(0,7)
	expect(store.valid(state),"Accept seven-gun v6 save")
	store.restore(clone,state)
	expect(clone.bag.equipped==6 and clone.bag.weapons.size()==Inventory.GUNS.size() and not clone.bag.weapons[7] and not clone.bag.weapons[8],"Keep old gun and lock additions")
	state.equipped = 8
	expect(not store.valid(state),"Reject missing gun in legacy array")
	state.equipped = 6
	state.weapons[6] = false
	expect(not store.valid(state),"Reject equipped weapon not owned")
	state.version = 5
	state.counts = state.counts.slice(0,24)
	for k in ["weapons","equipped","caches"]:
		state.erase(k)
	for other in state.visited.values():
		other.erase("caches")
	state.cells[250*Planet.W+15] = Planet.GLASS
	state.walls[251*Planet.W+15] = Planet.WOOD
	var cells: PackedByteArray = state.cells.duplicate()
	var walls: PackedByteArray = state.walls.duplicate()
	expect(store.valid(state),"Read v5 with original 24 slots")
	store.restore(clone,state)
	expect(clone.planet.cells==cells and clone.planet.walls==walls and clone.planet.caches.size()>0,"Populate legacy maps without changing tiles or walls")
	expect(clone.bag.equipped==0 and clone.bag.weapons.count(true)==1 and clone.bag.counts[24]==0 and clone.visited.size()==2,"Legacy defaults, all planets retained")
	for node in [clone.pilot,clone.ground,clone.view,clone.hud,clone]:
		node.free()
	DirAccess.remove_absolute(store.file)
