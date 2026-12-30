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

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	g = Game.new()
	g.trial_demo = true
	root.add_child(g)
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	expect(g.isolated and not g.shaking,"Default calm camera")
	var planet := g.planet
	var chest := Vector2i.ZERO
	var clean := true
	for pt in planet.caches:
		g.bag.hybrids = true
		var roll := g.bag.contents(planet,pt)
		g.bag.hybrids = false
		if roll.weapon>=5:
			chest = pt
			clean = clean and g.bag.contents(planet,pt).weapon==0
	expect(clean and chest!=Vector2i.ZERO,"All hybrids blocked in chests")
	var before := g.bag.counts.duplicate()
	for id in range(5,9):
		expect(not g.bag.equip(id) and before==g.bag.counts,"Blocked recipe")
	key(KEY_G)
	g.hud.choice = 7
	await snap("locked")
	key(KEY_ESCAPE)
	var prev := 0.0
	var smooth := true
	for i in 1920:
		g.elapsed = i*.1
		smooth = smooth and absf(g.storm()-prev)<.021
		prev = g.storm()
	expect(smooth,"No abrupt rain transitions")
	g.elapsed = 36
	for x in range(Planet.HOME+22,Planet.HOME+160):
		g.pilot.position = Vector2(x*16+8,planet.surface[x]*16)
		g._encounters()
		if g.rain_foe:
			break
	expect(g.rain_foe!=null,"Storm spawns a rainfin")
	await snap("front")
	expect(g.panels==1 and g.hud._panel_at(Vector2(570,43))==3,"Only radar visible")
	click(g.hud._toggle_rect(0).get_center()+g.hud.PANELS)
	expect(g.panels==0 and g.hud._panel_at(Vector2(570,43))==-1,"Hidden map releases aim")
	key(KEY_U)
	key(KEY_J)
	expect(g.panels==6,"Independent region and objective")
	await snap("panels")
	key(KEY_U)
	key(KEY_J)
	key(KEY_Y)
	g.elapsed = 94
	g._encounters()
	expect(g.rain_foe==null and g.storm()==0,"Rainfin leaves")
	key(KEY_M)
	key(KEY_K)
	key(KEY_E)
	expect(planet.attuned and g.trial_ready(),"Link core")
	planet.opened[1] = false
	g.interact()
	expect(not g.warden,"Missing pod blocks boss")
	planet.opened[1] = true
	g.interact()
	if not g.warden:
		expect(false,"Start trial")
		g.finish(1)
		return
	g.warden.cooldown = 1.1
	g.warden.step(.016,g.pilot,g.sound,planet)
	expect(g.warden.warning,"Charge telegraphed")
	await snap("warden")
	var boss := g.warden
	boss.hp = 750
	g.work.shoot(boss.core())
	expect(boss.exposed and boss.hit_amount==53 and not boss.warning,"Laser cracks shell and cancels dash")
	await snap("impact")
	g.work.bullets(.2)
	boss.cooldown = 1.1
	boss.step(.016,g.pilot,g.sound,planet)
	expect(boss.warning and boss.fan().size()==5,"Fan preview")
	await snap("fan")
	boss.cooldown = .551
	boss.step(.016,g.pilot,g.sound,planet)
	expect(boss.bolts.size()==5 and not boss.warning,"Fire five shots")
	g.pilot.hurt_time = 0
	for i in 32:
		boss.step(1.0/60,g.pilot,g.sound,planet)
	await snap("salvo")
	for i in 32:
		boss.step(1.0/60,g.pilot,g.sound,planet)
	expect(g.pilot.hp==79 and boss.fan().size()==6,"Direct hit and staggered follow-up")
	g.home()
	expect(not g.warden and not g.bag.hybrids,"Retreat resets trial")
	key(KEY_M)
	key(KEY_K)
	g.interact()
	for i in 35:
		if not g.warden:
			break
		g.pilot.energy = 100
		g.work.shoot(g.warden.core())
	expect(not g.warden and not g.bag.hybrids and not g.trial_ready(),"Kill does not grant weapons or allow another fight")
	var floor_tile := planet.prize
	expect(floor_tile!=Vector2i.ZERO and planet.protected(floor_tile.x,floor_tile.y),"Protected prize floor")
	g.shots.clear()
	g.dust.clear()
	g._encounters(.4)
	await snap("fall")
	g.pilot.position = g.prize_floor()-Vector2(35,0)
	expect(g.nearby().get("type")!="prize","Wait for landing")
	g._encounters(.6)
	expect(g.nearby().get("type")=="prize","Reach chest from ledge")
	await snap("land")
	var pending := SaveData.new()
	pending.file = "user://pending-%s.sav"%Time.get_ticks_usec()
	expect(pending.commit(g),"Save unclaimed chest")
	var saved := pending.read()
	var restored := Game.new()
	pending.restore(restored,saved)
	expect(restored.planet.prize==floor_tile and not restored.bag.hybrids and not restored.trial_ready(),"Pending chest survives reload")
	for node in [restored.pilot,restored.ground,restored.view,restored.hud,restored]:
		node.free()
	DirAccess.remove_absolute(pending.file)
	var old := g.bag.counts.duplicate()
	key(KEY_E)
	expect(g.menu=="loot" and g.loot.get("boss",false) and g.bag.hybrids and g.bag.weapons[5] and planet.prize==Vector2i.ZERO,"Open chest to unlock")
	await snap("prize")
	key(KEY_ENTER)
	key(KEY_E)
	expect(g.bag.equipped==5 and g.bag.counts[20]==old[20]+6 and g.bag.counts[19]==old[19]+4 and g.bag.counts[11]==old[11]+8,"Equip and no double claim")
	expect(g.bag.collect(planet,chest).weapon>=5 and g.bag.equip(7),"Drops and crafting unlocked")
	g._prepare(Planet.ICE)
	g._arrive()
	g.planet.opened.fill(true)
	g.planet.attuned = true
	g.pilot.position = Planet.center(Planet.HEART)-Vector2(0,8)
	expect(g.bag.hybrids and g.trial_ready(),"Frost boss remains available after hybrid unlock")
	g.interact()
	expect(g.warden and g.warden.sentinel and g.boss_kind==Planet.ICE,"Frost boss summons")
	var frost_boss := g.warden
	g.warden = null
	g.drop_prize(frost_boss.core())
	expect(g.planet.prize!=Vector2i.ZERO and not g.planet.prize_claimed,"Frost boss drops a local chest")
	g.pilot.position = g.prize_floor()-Vector2(35,0)
	g._encounters(.9)
	expect(g.nearby().get("type")=="prize","Frost chest is interactable")
	g.interact()
	expect(g.loot.get("boss",false) and g.loot.items.has(21) and g.bag.hybrids,"Frost chest gives frost loot without changing hybrid unlock")
	g.show_menu("")
	g.home()
	g._prepare(Planet.OCEAN)
	g._arrive()
	g.planet.opened.fill(true)
	g.planet.attuned = true
	g.pilot.position = Planet.center(Planet.HEART)-Vector2(0,8)
	expect(g.bag.hybrids and g.trial_ready(),"Ocean boss remains available after hybrid unlock")
	g.interact()
	expect(g.warden and g.warden.sentinel and g.boss_kind==Planet.OCEAN,"Ocean boss summons")
	var ocean_boss := g.warden
	g.warden = null
	g.drop_prize(ocean_boss.core())
	expect(g.planet.prize!=Vector2i.ZERO and not g.planet.prize_claimed,"Ocean boss drops a local chest")
	g.pilot.position = g.prize_floor()-Vector2(35,0)
	g._encounters(.9)
	expect(g.nearby().get("type")=="prize","Ocean chest is interactable")
	g.interact()
	expect(g.loot.get("boss",false) and g.loot.items.has(Inventory.ELECTROCYTE) and g.bag.hybrids,"Ocean chest gives sea loot without changing hybrid unlock")
	g.show_menu("")
	g.home()
	g._prepare(Planet.ICE)
	g._arrive()
	var store := SaveData.new()
	store.file = "user://trial-test-%s.sav"%Time.get_ticks_usec()
	g.panels = 4
	g.shaking = true
	expect(store.commit(g),"Save victory")
	var state := store.read()
	var clone := Game.new()
	store.restore(clone,state)
	expect(clone.panels==4 and clone.shaking and clone.bag.hybrids and clone.planet.frost,"Persist opt-in and unlock across planets")
	state.erase("shake_opt_in")
	state.erase("hybrids")
	store.restore(clone,state)
	expect(not clone.shaking and not clone.bag.hybrids and clone.bag.equip(7),"Keep legacy guns and turn off old default")
	for node in [clone.pilot,clone.ground,clone.view,clone.hud,clone]:
		node.free()
	DirAccess.remove_absolute(store.file)
	g.bag.hybrids = false
	g.planet.prize_claimed = false
	var void_at := Planet.HEART+Vector2i(12,-7)
	for x in range(void_at.x-11,void_at.x+12):
		for y in range(void_at.y-3,Planet.POOL):
			g.planet.write(x,y,Planet.AIR)
	g.drop_prize(Planet.center(void_at))
	var ledge := g.planet.prize
	for dx in [-1,0,1]:
		expect(g.planet.at(ledge.x+dx,ledge.y)==Planet.ALLOY,"Automatic platform over void")
	print("TRIAL: %d/%d checks passed"%[checks-errors,checks])
	g.finish(int(errors>0))
