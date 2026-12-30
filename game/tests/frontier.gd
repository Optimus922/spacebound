extends SceneTree

const Game = preload("res://scripts/game.gd")
const Planet = preload("res://scripts/planet.gd")
const Bag = preload("res://scripts/inventory.gd")
const Foe = preload("res://scripts/foe.gd")
const Save = preload("res://scripts/save.gd")
var g: Game
var checks := 0
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		push_error(text)

func travel(id: int) -> void:
	g.pilot.position = Planet.LANDER
	g.interact()
	check(g.menu=="orbit","Open chart at lander")
	g.pointer = g.hud._orbit_box(id).get_center()+g.hud.position
	g.hud.click(MOUSE_BUTTON_LEFT)
	check(g.destination==id,"Select globe %d"%id)
	g.depart()
	check(g.menu=="flight","Start flight")
	g._arrive()
	check(g.planet.kind==id and not g.visited.has(id),"Activate planet")

func land(tile: Vector2i) -> void:
	g.show_menu("map")
	g.survey_land(tile)
	check(g.pilot.position==Planet.center(tile)-Vector2(0,8),"Land at %s"%tile)

func draw_frame() -> void:
	g.view.snap()
	g.hud.queue_redraw()
	await process_frame
	await process_frame

func survey() -> void:
	await draw_frame()
	var w := g.planet
	var kinds := {}
	for zone in w.biomes.regions:
		kinds[zone.kind] = true
	check(kinds.size()==7 and w.biomes.regions.size()<256,"Local ecologies")
	check(w.vaults.size()==3 and not w.opened.has(true) and not w.attuned,"Fresh missions")
	check(w.at(Planet.HOME+11,Planet.POOL)==(Planet.PLASMA if w.forge else Planet.INK),"Unique liquid")
	var species := {}
	for n in w.nests:
		species[n.z] = true
	check(species.size()==2 and species.has(Foe.RAM if w.forge else Foe.SCRIBE) and species.has(Foe.DRONE if w.forge else Foe.MOTH),"Local fauna only")
	var sealed := true
	for point: Vector2i in w.caches:
		var weapon: int = g.bag.contents(w,point).weapon
		if weapon and weapon!=(Bag.ARC_GUN if w.forge else Bag.INK_GUN):
			sealed = false
	check(sealed and w.caches.size()>30,"Cache loot excludes hybrids")
	g.pilot.position = Planet.center(w.currents[0])-Vector2(0,8)
	g.pilot.hurt_time = 0
	g.elapsed = 3.3
	g._frontier(.016)
	check(g.pilot.hp<100 if w.forge else g.pilot.velocity.y<0,"Environmental interaction")
	if w.forge:
		land(w.vaults[0])
		g.interact()
		g.pilot.position.x += 105
		g._frontier(5.1)
		check(g.charging<0 and not w.opened[0],"Interrupted defense pays nothing")
	else:
		land(w.vaults[w.rune_order[2]])
		g.interact()
		check(not w.opened.has(true),"Cannot skip a seal")
	for j in 3:
		var i := j if w.forge else w.next_rune()
		land(w.vaults[i])
		g.interact()
		await draw_frame()
		if w.forge:
			check(g.charging==i and not w.opened[i],"Start and defend relay")
			g._frontier(5.01)
		check(w.opened[i] and not g.boss_ready(),"Site %d completed, heart still required"%i)
	check(g.bag.counts[Bag.COIL if w.forge else Bag.SIGIL]==6,"Site material rewards")

func duel() -> void:
	land(Planet.HEART)
	g.interact()
	check(g.boss_ready(),"Local heart unlocks boss")
	g.interact()
	var b := g.warden
	check(b!=null and b.apex!=null,"Summon boss through interaction")
	if not b:
		return
	var a := b.apex
	g.pilot.hp = 100
	g.pilot.hurt_time = 0
	b.step(.016,g.pilot,g.sound,g.planet)
	await draw_frame()
	check(not a.active and g.pilot.hp==100,"Telegraph before damage")
	b.step(1.24 if a.forge else 2.0,g.pilot,g.sound,g.planet)
	check(a.active and g.pilot.hp<100,"First form hits marked player")
	g.bag.weapons[2] = true
	g.arm(2)
	for i in 21:
		g.pilot.energy = 100
		g.work.shoot(b.core())
		if b.exposed:
			break
	check(b.exposed and b.hit_amount>0 and b.hp>0,"Shots open phase two")
	b.step(.016,g.pilot,g.sound,g.planet)
	await draw_frame()
	check(a.split and not a.active,"New form resets warning window")
	g.pilot.hurt_time = 0
	g.pilot.hp = 100
	if a.forge:
		b.step(2.26,g.pilot,g.sound,g.planet)
		check(g.pilot.hp<100,"Low fence hits a standing pilot")
		b.step(1.8,g.pilot,g.sound,g.planet)
		g.pilot.hurt_time = 0
		g.pilot.hp = 100
		b.step(2.26,g.pilot,g.sound,g.planet)
		check(a.active and g.pilot.hp==100,"High fence clears a grounded pilot")
	else:
		g.pilot.position = a.target+Vector2(0,16)
		b.step(1.93,g.pilot,g.sound,g.planet)
		check(a.active and g.pilot.hp==100,"Protected inside ward")
		g.pilot.position.x -= 100
		b.step(.02,g.pilot,g.sound,g.planet)
		check(g.pilot.hp<100,"Outside ward takes damage")
	for i in 25:
		if not g.warden:
			break
		g.pilot.energy = 100
		g.work.shoot(b.core())
	check(not g.warden and g.planet.prize!=Vector2i.ZERO and not g.planet.prize_claimed,"Real weapon kill drops physical chest")
	check(not g.boss_ready() and g.prize_fall>0,"No duplicate challenge during drop")
	g._encounters(.99)
	var p := g.planet.prize
	check(g.planet.solid(p.x,p.y) and g.planet.clear_above(p.x,p.y),"Accessible reward platform")

func claim() -> void:
	g.pilot.position = g.prize_floor()
	g.interact()
	check(g.menu=="loot" and g.planet.prize_claimed and not g.boss_ready(),"Manual local chest claim")
	g.show_menu("")
	var before := g.bag.counts.duplicate()
	g.interact()
	check(g.bag.counts==before,"No repeat payout")

func guns() -> void:
	g.show_menu("arsenal")
	g.pointer = g.hud.NEXT_GUN.get_center()+g.hud.position
	g.hud.click(MOUSE_BUTTON_LEFT)
	g.pointer = g.hud._gun_row(Bag.CONFLUENCE).get_center()+g.hud.position
	g.hud.click(MOUSE_BUTTON_LEFT)
	check(g.hud.choice==Bag.CONFLUENCE,"Mouse selects final gun on page two")
	g.show_menu("")
	for item: int in Bag.GUNS[Bag.CONFLUENCE].cost:
		g.bag.counts[item] = 100
	check(g.bag.equip(Bag.CONFLUENCE),"Forge a two-world hybrid")
	g.shots.clear()
	var group: Array[Foe] = []
	for i in 3:
		var enemy := Foe.new()
		enemy.start(10000+i,Vector3i(Planet.HOME,Planet.SEA,Foe.MOTH),5)
		enemy.hp = 500
		enemy.position = g.pilot.core()+Vector2(63+65*i,11)
		g.add_child(enemy)
		g.foes.append(enemy)
		group.append(enemy)
	g.pilot.energy = 100
	g.work.shoot(group[0].core())
	g.work.bullets(.16)
	check(group[0].hp==427 and group[1].hp<500 and group[2].hp<500,"Two separate arc jumps")
	g.work.bullets(.45)
	check(group[0].hp==354 and g.shots.is_empty(),"Delayed blast resolves once")
	for i in 3:
		group[i].hp = 1
	var before := g.bag.counts[Bag.SIGIL]
	g.work.shoot(group[0].core())
	g.work.bullets(.16)
	check(g.bag.counts[Bag.SIGIL]==before+3,"Eliminate three rune enemies with one shot")

func map_key(k: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = k
	event.pressed = true
	g._input(event)

func run() -> void:
	g = Game.new()
	g.biome_demo = true
	root.add_child(g)
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	check(g.isolated and g.hud.GLOBES.size()==5,"Five routes in isolated save")
	for locale in ["zh_CN","en"]:
		TranslationServer.set_locale(locale)
		for id in Planet.TITLES.size():
			var label := str(TranslationServer.translate(Planet.TITLES[id]))
			check(label!=Planet.TITLES[id] and g.hud.FONT.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x<=95,"Planet label fits: "+label)
		for gun: Dictionary in Bag.GUNS.slice(Bag.ARC_GUN):
			var label := str(TranslationServer.translate(gun.info))
			check(label!=gun.info and g.hud.FONT.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x<=284,"Gun info fits: "+label)
	travel(Planet.ICE)
	travel(Planet.OCEAN)
	travel(Planet.FORGE)
	await survey()
	await duel()
	var forge_prize := g.planet.prize
	travel(Planet.ARCANE)
	await survey()
	await duel()
	await draw_frame()
	claim()
	check(g.bag.arcane_print and not g.bag.forge_print and g.bag.sealed(Bag.PHASE_INK),"Warden gate applies when visiting Vellora first")
	var store := Save.new()
	store.file = "user://frontier-%s.sav"%Time.get_ticks_usec()
	check(store.commit(g),"Write all five worlds")
	var state := store.read()
	check(not state.is_empty() and state.visited.size()==4,"Five-world save under file cap")
	if not state.is_empty():
		store.restore(g,state)
		g._bind_world()
		check(g.bag.arcane_print and g.planet.prize_claimed and not g.bag.forge_print,"Restore claimed print")
		check(g.hud.objective(g.visited[Planet.FORGE]).tile==forge_prize and g.hud.objective(g.planet).tile==Planet.cell(Planet.LANDER),"Route to saved chest only on the unclaimed world")
		travel(Planet.FORGE)
		check(g.planet.prize==forge_prize and not g.boss_ready(),"Unopened prize survives travel and reload")
		claim()
		check(g.bag.forge_print and g.bag.sealed(Bag.CONFLUENCE),"Both local blueprints still require Warden")
		travel(Planet.FOREST)
		g.bag.boss_loot(Planet.FOREST)
		g.pilot.position = Planet.ORIGIN
		guns()
	map_key(KEY_M)
	map_key(KEY_4)
	check(g.menu=="map" and g.planet.forge,"Map shortcut to Kilnaxis")
	map_key(KEY_4)
	check(not g.visited.has(Planet.FORGE),"Repeated shortcut keeps active world out of history")
	map_key(KEY_5)
	check(g.menu=="map" and g.planet.arcane,"Map shortcut to Vellora")
	map_key(KEY_K)
	check(g.menu=="" and g.pilot.position==Planet.center(Planet.HEART)-Vector2(0,8),"Jump to core")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.file))
	print("Frontier: ",checks-errors,"/",checks)
	g.finish(1 if errors else 0)
