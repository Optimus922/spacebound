extends Node2D

const Planet = preload("res://scripts/planet.gd")
const Ground = preload("res://scripts/ground.gd")
const Pilot = preload("res://scripts/pilot.gd")
const Foe = preload("res://scripts/foe.gd")
const View = preload("res://scripts/view.gd")
const Inventory = preload("res://scripts/inventory.gd")
const Actions = preload("res://scripts/actions.gd")
const SaveData = preload("res://scripts/save.gd")
const Hud = preload("res://scripts/hud.gd")
const Sound = preload("res://scripts/sound.gd")
const Tuner = preload("res://scripts/tuner.gd")
const Sentinel = preload("res://scripts/sentinel.gd")
const Prologue = preload("res://scripts/prologue.gd")
const FieldGuide = preload("res://scripts/field_guide.gd")
const Cabin = preload("res://scripts/cabin.gd")
const Deck = preload("res://scripts/deck.gd")
var deck := Deck.new(self)
var cabin := Cabin.new()
var cabin_demo := OS.has_feature("cabin_demo")
const LANGUAGE_FILE = "user://tidewake_language.cfg"
var intro := Prologue.new()
var guide := FieldGuide.new()
var intro_pending := false
var prologue_demo := OS.has_feature("prologue_demo")
var biome_demo := OS.has_feature("biome_demo")
var gear_demo := OS.has_feature("gear_demo")
var mining_demo := OS.has_feature("mining_demo")
var arsenal_demo := OS.has_feature("arsenal_demo")
var loot := {}
var ocean_demo := OS.has_feature("ocean_demo")
var sound: Sound
var tune := Tuner.new()
var visited: Dictionary[int,Planet] = {}
var destination := Planet.ICE
var flight := 0.0
const TRANSIT = 2.4
var hud := Hud.new()
var work := Actions.new()
var bag := Inventory.new()
var storage := SaveData.new()
var planet := Planet.new()
var ground := Ground.new()
var pilot := Pilot.new()
var foes: Array[Foe] = []
var view := View.new()
var elapsed := 0.0
var panels := 1
var shaking := false
var prize_start := Vector2.ZERO
var prize_fall := 0.0
var warden: Foe
var boss_kind := -1
var charging := -1
var charge_time := 0.0
const GRID_TIME = 5.0
var rain_foe: Foe
var last_rain_spawn := -1
var liquid_tick := 0
var trial_demo := OS.has_feature("trial_demo")
var repaired := false
var slot := 0
var beam := false
var beam_end := Vector2.ZERO
var pointer := View.VIEW_SIZE*.5
var dust := []
var shots := []
var capture := ""
var ticks := 0
var lowres_world: SubViewport
var lowres_display: TextureRect
var isolated := false
var menu := ""
var toast := ""
var toast_time := 0.0
var label_time := 0.0
var saving_time := 0.0
var save_timer := 0.0
var liquid_save_delay := -1.0
var recall := 0.0
var recall_lock := false
var jump_tap := false
var primary := false
var secondary := false
var click_left := false
var click_right := false
var respawn_time := 0.0
var mouse_active := false
var focused := true
var closing := false

func _ready() -> void:
	var demo := false
	var language := ""
	for arg in OS.get_cmdline_user_args():
		if arg == "--voyage":
			demo = true
		if arg=="--cabin":
			cabin_demo = true
		if arg == "--biomes":
			biome_demo = true
		if arg == "--mining":
			mining_demo = true
		if arg == "--trial":
			trial_demo = true
		if arg == "--gear":
			gear_demo = true
		if arg == "--arsenal":
			arsenal_demo = true
		if arg == "--ocean":
			ocean_demo = true
		if arg.begins_with("--capture="):
			capture = arg.trim_prefix("--capture=")
		if arg == "--isolated":
			isolated = true
		if arg == "--prologue":
			prologue_demo = true
		if arg.begins_with("--lang="):
			language = arg.trim_prefix("--lang=")
	biome_demo = biome_demo or ocean_demo or arsenal_demo or mining_demo or gear_demo or trial_demo or cabin_demo
	isolated = isolated or capture != "" or demo or prologue_demo or biome_demo
	var cfg := ConfigFile.new()
	if language.is_empty() and not isolated and cfg.load(LANGUAGE_FILE)==OK:
		language = str(cfg.get_value("display","language",""))
	TranslationServer.set_locale(language if language in TranslationServer.get_loaded_locales() else "zh_CN")
	get_tree().auto_accept_quit = false
	get_window().title = tr("TITLE")
	_fit_startup_window()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	var state := {} if isolated else storage.read()
	if ocean_demo:
		planet.generate(Planet.DEFAULT_SEED ^ Planet.SEED_MASK[Planet.OCEAN],Planet.OCEAN)
	else:
		storage.restore(self,state)
	guide.enabled = guide.enabled and (not isolated or prologue_demo)
	if state.is_empty():
		intro_pending = not storage.blocked and (not isolated or prologue_demo)
	if demo or (capture != "" and not prologue_demo):
		intro_pending = false
		guide.enabled = false
	if demo or biome_demo:
		repaired = true
		pilot.boosted = true
		bag.counts[13] = 1
		pilot.position = Planet.LANDER + Vector2(35,0)
		note(tr("SURVEY_OPEN" if biome_demo else "VOYAGE"),4)
		if ocean_demo:
			pilot.position = Planet.ORIGIN
			note(tr("DIVE_HINT"),7)
	if gear_demo:
		for piece: Dictionary in Inventory.Gear.ITEMS:
			for item: int in piece.cost:
				bag.counts[item] += piece.cost[item]
		toast_time = 0
	if mining_demo:
		pilot.position = Planet.ORIGIN
		for idx in [7,8]:
			for item: int in Inventory.RECIPES[idx].cost:
				if item!=22:
					bag.counts[item] += Inventory.RECIPES[idx].cost[item]
			bag.make(idx,true)
		note(tr("MINE_DEMO"),8)
	if trial_demo:
		elapsed = 39
		bag.weapons[2] = true
		bag.equipped = 2
		slot = 1
		bag.counts[6] = 12
		note(tr("TRIAL_DEMO"),10)
	if arsenal_demo or trial_demo:
		bag.hybrids = arsenal_demo
		bag.forge_print = arsenal_demo
		bag.arcane_print = arsenal_demo
		for gun: Dictionary in Inventory.GUNS:
			for item: int in gun.cost:
				bag.counts[item] += gun.cost[item]
		slot = 1
	if arsenal_demo:
		pilot.hurt_time = 5
		# Some seeds only have above-ground weapon bays on floating islands.
		var bay := Vector2i.ZERO
		for p: Vector2i in planet.caches:
			if not planet.caches[p].style or p.y>planet.surface[p.x] or not bag.contents(planet,p).weapon:
				continue
			bay = p
			if p.y==planet.surface[p.x]:
				break
		if bay!=Vector2i.ZERO:
			pilot.position = Planet.center(bay)-Vector2(42,8)
		note(tr("ARM_DEMO"),8)
	if cabin_demo:
		cabin.inside = true
		cabin.slots[4] = Cabin.GARDEN
		cabin.stock[Cabin.SOFA] = 1
		cabin.stock[Cabin.GALLERY] = 1
		for id in Cabin.CARGO:
			bag.counts[id] += 24
		toast_time = 0
	sound = Sound.new()
	add_child(sound)
	sound.bind(self)
	add_child(ground)
	add_child(pilot)
	_setup_lowres_world()
	add_child(hud)
	_bind_world()
	if gear_demo:
		show_menu("gear")
	if intro_pending:
		intro.begin(self,false)
	if storage.blocked:
		note(tr("SAVE_BAD"), 10)
	elif storage.recovered:
		note(tr("SAVE_BACKUP"))

func _setup_lowres_world() -> void:
	# Keep the authored 1280×720 world coordinates while rasterizing the animated
	# world into a 640×360 nearest-neighbour target on graphical builds. HUD and
	# input remain on the main viewport, so existing hit rectangles and tests stay
	# in their established coordinate space.
	if DisplayServer.get_name() == "headless" or Engine.is_embedded_in_editor():
		add_child(view)
		return
	lowres_world = SubViewport.new()
	lowres_world.size = Vector2i(640,360)
	lowres_world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	lowres_world.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	lowres_world.transparent_bg = false
	add_child(lowres_world)
	lowres_display = TextureRect.new()
	lowres_display.position = Vector2.ZERO
	lowres_display.size = Vector2(1280,720)
	lowres_display.texture = lowres_world.get_texture()
	lowres_display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lowres_display.stretch_mode = TextureRect.STRETCH_SCALE
	lowres_display.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lowres_display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lowres_display)
	lowres_world.add_child(view)
	view.scale = Vector2(.5,.5)

func cycle_language() -> void:
	var languages := TranslationServer.get_loaded_locales()
	if languages.is_empty():
		return
	var locale := languages[(languages.find(TranslationServer.get_locale())+1)%languages.size()]
	TranslationServer.set_locale(locale)
	get_window().title = tr("TITLE")
	toast_time = 0
	hud.queue_redraw()
	if not isolated:
		var cfg := ConfigFile.new()
		cfg.set_value("display","language",locale)
		if cfg.save(LANGUAGE_FILE)!=OK:
			note(tr("LANG_ERROR"))

func _bind_world() -> void:
	charging = -1
	deck.street = false
	deck.place_post(planet)
	if trial_demo:
		planet.opened.fill(true)
	pilot.gear = bag.gear
	ground.build(planet,pilot.position)
	for foe in foes:
		remove_child(foe)
		foe.queue_free()
	foes.clear()
	prize_fall = 0
	warden = null
	rain_foe = null
	for i in planet.nests.size():
		if planet.defeated.has(i):
			continue
		var spawn := planet.nests[i]
		if arsenal_demo and ticks==0 and (Planet.center(Vector2i(spawn.x,spawn.y))-pilot.position).length()<230:
			continue
		var foe := Foe.new()
		foe.start(i,spawn,planet.biome(spawn.x,spawn.y).level if planet.generation else 2)
		foes.append(foe)
		add_child(foe)
	view.bind(self)
	work.bind(self)
	hud.bind(self)

func harmonic() -> bool:
	var ice := planet if planet.frost else visited.get(Planet.ICE) as Planet
	return ice != null and ice.opened.count(true) == 3

func _prepare(id: int) -> void:
	destination = id
	if not visited.has(id):
		var root_seed: int = planet.world_seed ^ Planet.SEED_MASK[planet.kind]
		var target := Planet.new()
		target.generate(root_seed ^ Planet.SEED_MASK[id],id)
		visited[id] = target

func storm_id() -> int:
	if planet.frontier:
		return -1-floori(elapsed/96.0)*2-int(planet.arcane)
	return floori((elapsed + (13.0 if planet.frost else 0.0))/96.0)*3 + planet.kind

func storm() -> float:
	var phase := fposmod(elapsed + (13.0 if planet.frost else 0.0),96.0)
	# The saved clock and seed reconstruct each front without rolling during draw.
	var roll := absi(hash(Vector2i(planet.world_seed,storm_id())))
	var start := 8.0+roll%17
	var stop := 43.0+(roll>>8)%37
	return smoothstep(start,start+8,phase)*(1.0-smoothstep(stop,stop+12,phase))

func depart() -> void:
	if menu != "orbit" or not repaired or pilot.position.distance_to(Planet.LANDER) >= 58:
		sound.play("deny")
		note(tr("ROUTE_OFF"))
		return
	if not save_game():
		return
	_prepare(destination)
	flight = 0
	toast_time = 0
	show_menu("flight")
	sound.play("launch",Vector2.INF,-5)

func survey_land(tile: Vector2i) -> void:
	if not biome_demo or menu != "map":
		return
	var point := planet.landing(tile)
	if point == Vector2i(-1,-1):
		note(tr("SURVEY_EMPTY"))
		return
	pilot.position = Planet.center(point)-Vector2(0,8)
	pilot.reset_dive()
	pilot.swimming = planet.submerged(pilot.core())
	ground.follow(pilot.position)
	pilot.velocity = Vector2.ZERO
	pilot.energy = 100
	pilot.hurt_time = 2
	pilot.jump_buffer = 0
	pilot.thrust = false
	shots.clear()
	dust.clear()
	view.snap()
	toast_time = 0
	show_menu("")

func _arrive() -> void:
	# An inactive world may still belong to the previous autosave snapshot.
	storage.finish_autosave()
	cabin.inside = false
	deck.walk_to = -1
	visited[planet.kind] = planet
	planet = visited[destination]
	visited.erase(destination)
	shots.clear()
	dust.clear()
	pilot.position = Planet.ORIGIN
	pilot.reset_dive()
	pilot.velocity = Vector2.ZERO
	pilot.jump_buffer = 0
	pilot.coyote = 0
	pilot.thrust = false
	pilot.hurt_time = 0
	work.cooldown = 0
	work.reachable = false
	view.shake = 0
	sound.flash = 0
	sound.storm_player.stop()
	_bind_world()
	show_menu("" if focused or isolated else "pause")
	burst(pilot.core(),Color("87fff4"),31,83)
	sound.play("signal")
	note(tr("ARRIVED").format({"planet":planet.title(),"gravity":"%.2f"%planet.gravity()}),3)
	if planet.ocean:
		note(tr("DIVE_HINT"),7)
	elif planet.frontier and planet.opened.has(false):
		note(tr("GRID_START") if planet.forge else rune_hint(),6)
	save_game()

func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		focused = false
		if not isolated and menu == "" and respawn_time <= 0:
			show_menu("pause")
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		focused = true

func _tick_autosave(dt: float) -> void:
	if storage.save_ready():
		if storage.finish_autosave():
			saving_time = 1.25
		else:
			note(tr("SAVE_FAIL"),4)
	if liquid_save_delay>0:
		liquid_save_delay = maxf(0,liquid_save_delay-dt)
	if (liquid_save_delay!=0 and save_timer<30) or storage.saving():
		return
	liquid_save_delay = -1
	save_timer = 0
	if not isolated and not storage.blocked and not storage.start_autosave(self):
		note(tr("SAVE_FAIL"),4)

func _exit_tree() -> void:
	storage.finish_autosave()

func save_game(manual := false) -> bool:
	if isolated:
		return true
	var success := storage.commit(self)
	save_timer = 0
	liquid_save_delay = -1
	if success:
		saving_time = 1.25
		if manual:
			note(tr("SAVE_OK"))
	else:
		note(tr("SAVE_FAIL"), 4)
	return success

func quit_game() -> void:
	if closing:
		return
	if save_game() or storage.blocked:
		finish()
	else:
		view.show()
		show_menu("save_error")

func finish(exit_code := 0) -> void:
	if closing:
		return
	closing = true
	set_physics_process(false)
	set_process_input(false)
	sound.stop_all()
	# The dummy audio driver runs on wall time even during accelerated tests.
	if DisplayServer.get_name() == "headless":
		for i in 8:
			OS.delay_msec(16)
			await get_tree().process_frame
	else:
		await get_tree().create_timer(.16).timeout
	get_tree().quit(exit_code)

func new_world() -> void:
	var previous_cabin := cabin
	cabin = Cabin.new()
	var previous_worlds := visited
	visited = {}
	var previous := [planet,bag,pilot.position,pilot.hp,pilot.energy,repaired,elapsed,slot,storage.blocked]
	var world := Planet.new()
	world.generate(randi_range(10,9999999))
	planet = world
	bag = Inventory.new()
	pilot.position = Planet.ORIGIN
	pilot.hp = 100
	pilot.energy = 100
	repaired = false
	elapsed = 0
	slot = 0
	storage.blocked = false
	var old_pending := intro_pending
	var old_guide := guide
	guide = FieldGuide.new()
	intro_pending = true
	if save_game():
		get_tree().reload_current_scene()
	else:
		intro_pending = old_pending
		guide = old_guide
		visited = previous_worlds
		cabin = previous_cabin
		planet = previous[0]
		bag = previous[1]
		pilot.position = previous[2]
		pilot.hp = previous[3]
		pilot.energy = previous[4]
		repaired = previous[5]
		elapsed = previous[6]
		slot = previous[7]
		storage.blocked = previous[8]
		show_menu("save_error")

func hour() -> float:
	return fposmod(6.5 + elapsed / 30.0, 24.0)

func note(text: String, duration := 1.8) -> void:
	toast = text
	toast_time = duration

func burst(at: Vector2, color: Color, count: int, speed: float, max_size := 3) -> void:
	for i in count:
		var impulse := Vector2.UP.rotated(randf_range(-1.98,1.98))*randf_range(12,speed)
		dust.append({"pos":at,"v":impulse,"life":randf_range(.18,.54),"color":color,
				"size":randi_range(1,max_size)})

func _particles(dt: float) -> void:
	for i in range(dust.size()-1,-1,-1):
		var p: Dictionary = dust[i]
		p.life -= dt
		p.v.y += dt * 206
		p.pos += p.v * dt
		if p.life <= 0:
			dust.remove_at(i)

func clear_mouse_actions() -> void:
	primary = false
	secondary = false
	click_left = false
	click_right = false
	beam = false
	work.reset_cut()

func home() -> void:
	clear_mouse_actions()
	_retreat(warden)
	warden = null
	sound.play("recall")
	pilot.reset_dive()
	pilot.position = Planet.ORIGIN
	ground.follow(pilot.position)
	pilot.velocity = Vector2.ZERO
	pilot.hurt_time = 1
	pilot.hp = 100
	pilot.energy = 100
	view.snap()
	burst(pilot.core(),Color("61ffed"),35,106)
	recall = 0.0
	recall_lock = true
	note(tr("HOME"))

func show_menu(id: String) -> void:
	if menu=="hold" and deck.dirty:
		deck.dirty = false
		save_game()
	deck.walk_to = -1
	if id not in ["flight","tune","complete","resonance","intro"] and menu not in ["flight","intro"]:
		sound.play("switch",Vector2.INF,-15)
	menu = id
	clear_mouse_actions()
	recall = 0
	jump_tap = false
	hud.reset_focus()
	hud.queue_redraw()

func _fit_startup_window() -> void:
	if not OS.has_feature("pc") or DisplayServer.get_name() == "headless" or Engine.is_embedded_in_editor():
		return
	var win := get_window()
	if win.mode != Window.MODE_WINDOWED or capture != "" or not Engine.get_write_movie_path().is_empty():
		return
	var args := OS.get_cmdline_args()
	if "--resolution" in args or "--position" in args or "--script" in args:
		return
	# Fit the screen's work area, leaving room for the frame and desktop.
	var area := DisplayServer.screen_get_usable_rect(win.current_screen)
	var frame := win.get_size_with_decorations() - win.size
	var target := _window_size(area.size-frame)
	if target == Vector2i.ZERO:
		return
	win.size = target
	win.move_to_center()

static func _window_size(room: Vector2i) -> Vector2i:
	# Keep integral logical-pixel scaling when possible, then fall back to a
	# proportional 16:9 window size for displays smaller than the canvas.
	var base := Vector2i(View.VIEW_SIZE)
	var scale := minf(float(room.x)/base.x,float(room.y)/base.y)
	if scale<=0:
		return Vector2i.ZERO
	var pixel_fit := base*floori(scale)
	if pixel_fit.x>0:
		return pixel_fit
	var units := floori(scale*80)
	return Vector2i(16,9)*units

func fullscreen() -> void:
	var win := get_window()
	win.mode = Window.MODE_WINDOWED if win.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

func nearby() -> Dictionary:
	var pos := pilot.position
	if repaired and pos.distance_to(deck.post)<33:
		return {"type":"crew","text":tr(Cabin.CREW[planet.kind] if cabin.crew[planet.kind]!=2 else Deck.TOWNS[planet.kind]),"at":deck.post-Vector2(0,93)}
	var story_id := deck.story_site(planet)
	if story_id>=0 and planet.opened[story_id]:
		var site_pos := Planet.center(planet.vaults[story_id])-Vector2(0,8)
		if (planet.ocean and planet.shelter(pilot.core())==story_id and absf(pos.x-site_pos.x)<65) or (planet.frost and pos.distance_to(site_pos)<53):
			return {"type":"story","text":tr("STORY_ARCHIVE" if planet.ocean else "STORY_FORK"),"at":site_pos-Vector2(0,112)}
	var heart := Planet.center(Planet.HEART)-Vector2(0,8)
	if not planet.attuned and pos.distance_to(heart)<68:
		return {"type":"heart","text":tr("HEART_LINK"),"at":heart-Vector2(0,162)}
	if planet.prize!=Vector2i.ZERO and prize_fall<=0:
		var lid := prize_floor()-Vector2(0,18)
		var offset := lid-pilot.core()
		if offset.length()<61 and (offset.length()<1 or work._trace(pilot.core(),offset.normalized(),offset.length(),0).is_equal_approx(lid)):
			return {"type":"prize","text":tr("CHEST_OPEN").format({"chest":tr(planet.trial.chest)}),"at":lid-Vector2(0,61)}
	if boss_ready() and pos.distance_to(heart)<68:
		return {"type":"trial","text":tr(planet.trial.call_key),"at":heart-Vector2(0,135)}
	for i in planet.vaults.size():
		var at := Planet.center(planet.vaults[i]) - Vector2(0,8)
		if planet.ocean:
			if not planet.opened[i] and planet.shelter(pilot.core())==i and absf(pos.x-at.x)<65:
				return {"type":"dome","id":i,"text":tr("RESTORE_SITE").format({"site":tr(Planet.SITES[i])}),"at":at-Vector2(0,140)}
			continue
		if charging==i:
			continue
		if not planet.opened[i] and at.distance_to(pos) < 53:
			if planet.frontier:
				var text := tr("GRID_ON") if planet.forge else tr("RUNE_ON").format({"rune":tr(Planet.RUNES[i])})
				return {"type":"grid" if planet.forge else "rune","id":i,"text":text,"at":at-Vector2(0,113)}
			if planet.frost:
				return {"type":"fork","id":i,"text":tr("FORK").format({"number":i+1}),"at":at-Vector2(0,112)}
			return {"type":"vault","id":i,"text":tr("DECODE"),"at":at-Vector2(0,116)}
	if planet.kind==Planet.FOREST and pos.distance_to(Planet.BEACON) < 57:
		return {"type":"beacon","text":tr("READ") if repaired else tr("FIX"),
			"at":Planet.BEACON-Vector2(0,110)}
	if pos.distance_to(Planet.LANDER) < 58:
		return {"type":"ship","text":tr("CAB_PORT"),"at":Planet.LANDER-Vector2(0,104)}
	for point: Vector2i in planet.caches:
		var at := Planet.center(point)-Vector2(0,8)
		if pos.distance_squared_to(at)>52*52 or planet.caches[point].opened:
			continue
		var offset := at-Vector2(0,14)-pilot.core()
		if offset.length()>1 and not work._trace(pilot.core(),offset.normalized(),offset.length(),0).is_equal_approx(at-Vector2(0,14)):
			continue
		return {"type":"cache","id":point,"text":tr(Planet.CACHE_NAMES[planet.caches[point].tier]),"at":at-Vector2(0,78)}
	var x := Planet.cell(pos).x
	for tx in range(x-2,x+3):
		if planet.herbs.has(tx):
			var at := Vector2(tx*16+8,planet.surface[tx]*16)
			if at.distance_to(pos) < 38:
				return {"type":"herb","id":tx,"text":tr("GATHER"),"at":at-Vector2(0,56)}
	return {}

func interact() -> void:
	var target := nearby()
	if target.is_empty():
		note(tr("NO_OBJECT"))
		return
	match target.type:
		"story": deck.panel("story")
		"crew": deck.talk()
		"prize":
			var at := prize_floor()
			planet.prize = Vector2i.ZERO
			planet.prize_claimed = true
			loot = bag.boss_loot(planet.kind)
			burst(at-Vector2(0,20),Color("ffd479"),42,110)
			toast_time = 0
			show_menu("loot")
			sound.play("reward")
			save_game()
		"trial":
			warden = Foe.new()
			warden.start(-1,Vector3i(Planet.HOME+7,Planet.HEART.y-6,Foe.GLIDER),6)
			warden.warden = true
			boss_kind = planet.kind
			if planet.frontier:
				warden.apex = Foe.Apex.new(planet.forge)
			elif planet.kind!=Planet.FOREST:
				warden.sentinel = Sentinel.new(planet.frost)
			var body := warden.get_child(0) as CollisionShape2D
			body.shape.radius = 30
			warden.elapsed = 0
			warden.max_hp = [1450,1250,1350,1720,1580][planet.kind]
			warden.hp = warden.max_hp
			foes.append(warden)
			add_child(warden)
			sound.play("ray_call",warden.core())
			note(tr(planet.trial.hint),3)
		"cache":
			loot = bag.collect(planet,target.id)
			if loot.is_empty():
				return
			loot.tier = planet.caches[target.id].tier
			burst(Planet.center(target.id)-Vector2(0,26),Planet.CACHE_COLORS[loot.tier],24,95)
			toast_time = 0
			show_menu("loot")
			sound.play("reward")
			save_game()
		"grid":
			charging = target.id
			charge_time = 0
			var v := planet.vaults[charging]
			# One temporary interceptor per relay. Retreating cannot farm parts.
			for enemy in foes.duplicate():
				if enemy.index==-3:
					_retreat(enemy)
			var guard := Foe.new()
			guard.start(-3,Vector3i(v.x+5,v.y-4,Foe.DRONE),planet.level)
			foes.append(guard)
			add_child(guard)
			sound.play("lay_metal",pilot.core())
			note(tr("GRID_HOLD"),2)
		"rune":
			if target.id!=planet.next_rune():
				sound.play("deny")
				note(rune_hint(),4)
				return
			_finish_site(target.id)
		"dome":
			planet.opened[target.id] = true
			pilot.oxygen = 100
			bag.counts[11] += 4
			sound.play("signal")
			burst(pilot.core(),Color("7efcea"),32,80)
			if planet.opened.count(true)==3:
				show_menu("breather")
			else:
				note(tr("SITE_ON").format({"site":tr(Planet.SITES[target.id])}),3)
			save_game()
		"heart":
			planet.attuned = true
			var id: int = Planet.DROPS[planet.core_ore()]
			bag.counts[id] += 6
			burst(pilot.core(),Color("73ffea") if id==11 else Planet.ORE_COLORS[id-16],42,103)
			sound.play("reward")
			note(tr("HEART_REWARD").format({"item":tr(Inventory.NAMES[id])}),4)
			save_game()
		"fork":
			show_menu("tune")
			tune.begin(target.id,planet.world_seed)
		"herb":
			sound.play("craft",Vector2.INF,-10,1.3)
			planet.herbs.erase(target.id)
			bag.counts[14] += 2
			burst(target.at+Vector2(0,38),Color("ff8863"),8,60)
			note(tr("FRUIT_DROP"))
		"ship":
			show_menu("orbit")
			sound.play("heal",Vector2.INF,-11)
			pilot.hp = 100
			pilot.energy = 100
			burst(pilot.core(),Color("96fff3"),12,67)
			note(tr("HEALED"))
			save_game()
		"beacon":
			if repaired:
				show_menu("map")
			elif bag.counts[12] < 1:
				show_menu("bag")
				note(tr("MISSING"))
			else:
				bag.counts[12] -= 1
				repaired = true
				guide.reply = 13.0
				sound.play("signal")
				burst(Planet.BEACON-Vector2(0,75),Color("90ffef"),55,135)
				view.shake = 5
				note(tr("UNLOCKED"),4)
				save_game()
		"vault":
			if not repaired:
				note(tr("OFFLINE"))
				return
			planet.opened[target.id] = true
			sound.play("reward")
			bag.counts[15] += 1
			bag.counts[10] += 4
			bag.counts[11] += 3
			bag.counts[6] += 1
			burst(target.at+Vector2(0,32),Color("ffbd52"),32,96)
			note(tr("LOOT"),3)
			if planet.opened.count(true) == 3:
				show_menu("complete")
			save_game()

func arm(id: int) -> void:
	if bag.sealed(id):
		if id>=Inventory.SEEK_ARC and bag.hybrids:
			note(tr("GRID_LOCK" if id==Inventory.SEEK_ARC else "RUNE_LOCK" if id==Inventory.PHASE_INK else "DUAL_LOCK"))
			sound.play("deny")
			return
		var forest: Planet = planet if planet.kind==Planet.FOREST else visited.get(Planet.FOREST)
		note(tr("PRIZE_DROP" if forest and forest.prize!=Vector2i.ZERO else "TRIAL_LOCK"))
		sound.play("deny")
		return
	var forging: bool = not bag.weapons[id]
	if not bag.equip(id):
		sound.play("deny")
		note(tr("SHORT"))
		return
	work.select(1)
	if menu!="":
		show_menu("")
	if forging:
		sound.play("craft")
		note(tr("ARM_BUILT").format({"weapon":tr(bag.label(1))}))
		save_game()
	else:
		toast_time = 0

func cycle_gun() -> void:
	for step in range(1,Inventory.GUNS.size()+1):
		var id := (bag.equipped+step)%Inventory.GUNS.size()
		if bag.weapons[id]:
			arm(id)
			return

func change_width() -> void:
	if bag.max_width()==1:
		note(tr("PICK_UNLOCK"))
		return
	bag.cycle_width()
	work.select(0)
	toast_time = 0

func craft(idx: int) -> void:
	if not bag.make(idx,repaired):
		sound.play("deny")
		note(tr("ALREADY") if bag.locked(idx,repaired) else tr("SHORT"))
		return
	var recipe: Dictionary = Inventory.RECIPES[idx]
	sound.play("craft")
	note(tr("GET_ITEM").format({"item":tr(Inventory.NAMES[recipe.id]),"amount":recipe.count}))
	if recipe.id == 13:
		pilot.boosted = true
	elif recipe.id in [22,23]:
		work.select(0)
		note(tr("PICK_UPGRADED").format({"pick":tr(bag.label(0)),"size":bag.pick_width}),3)
	elif recipe.id==Inventory.LIQUID_MODULE:
		work.select(0)
		note(tr("PICK_MODULE_INSTALLED"),3)
	save_game()

func _input(event: InputEvent) -> void:
	if not is_node_ready() or capture != "" or respawn_time > 0 or menu == "flight":
		return
	if event is InputEventMouse:
		pointer = event.position.floor()
		mouse_active = true
		if event is InputEventMouseMotion and menu == "audio" and hud.dragging >= 0:
			hud.slide()
		hud.queue_redraw()
	if event is InputEventMouseButton:
		if menu in Deck.PANELS or (menu=="" and (cabin.inside or deck.street)):
			if event.pressed:
				deck.click(event.button_index,pointer)
			return
		if menu == "intro":
			if event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
				intro.click(self,pointer)
			return
		if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			hud.dragging = -1
		if menu != "":
			if event.pressed:
				hud.click(event.button_index)
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			work.cycle(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			work.cycle(1)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and hud.world_click():
				return
			primary = event.pressed
			click_left = click_left or primary
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			secondary = event.pressed
			click_right = click_right or secondary
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode if event.physical_keycode else event.keycode
	if key == KEY_F11:
		fullscreen()
	elif menu == "intro":
		intro.input(self,key)
	elif key == KEY_L and (menu in Deck.PANELS or menu in ["","pause","bag","arsenal","gear","loot","map","orbit"]):
		cycle_language()
	elif key==KEY_N and menu=="" and deck.street:
		deck.toggle_town()
	elif key==KEY_N and menu=="orbit" and cabin.inside:
		show_menu("")
	elif key==KEY_N and menu in ["","orbit"]:
		deck.board()
	elif key==KEY_ESCAPE:
		show_menu("pause" if menu in ["","reset","save_error","audio"] else "")
	elif menu in Deck.PANELS or ((cabin.inside or deck.street) and menu==""):
		deck.input(key,event.shift_pressed)
	elif key == KEY_H and menu in ["","pause"]:
		guide.toggle(self)
	elif key==KEY_J and menu=="map":
		hud.toggle_story()
	elif key == KEY_K and menu == "map" and biome_demo:
		survey_land(Planet.HEART)
	elif menu=="map" and biome_demo and (planet.ocean or planet.frontier or cabin_demo) and key>=KEY_1 and key<=KEY_3:
		survey_land(planet.vaults[key-KEY_1])
	elif key in [KEY_TAB,KEY_4,KEY_5] and menu == "map" and biome_demo:
		var id := (planet.kind+1)%Planet.TITLES.size() if key==KEY_TAB else Planet.FORGE if key==KEY_4 else Planet.ARCANE
		if id==planet.kind:
			return
		_prepare(id)
		_arrive()
		toast_time = 0
		show_menu("map")
	elif key==KEY_V and menu in ["","bag","arsenal","gear"]:
		show_menu("" if menu=="gear" else "gear")
	elif key==KEY_G and menu in ["","bag","arsenal","gear","loot"]:
		show_menu("" if menu=="arsenal" else "arsenal")
	elif key==KEY_Q and menu=="":
		cycle_gun()
	elif key in [KEY_TAB, KEY_B, KEY_C, KEY_I] and menu in ["","bag","arsenal","gear"]:
		show_menu("" if menu=="bag" else "bag")
	elif key in [KEY_Y,KEY_U,KEY_J] and menu=="":
		panels ^= 1<<[KEY_Y,KEY_U,KEY_J].find(key)
	elif key == KEY_M and menu in ["","map"]:
		show_menu("map" if menu == "" else "")
	elif menu != "":
		hud.key(key)
	elif key == KEY_X and slot==0 and not work.background:
		change_width()
	elif key == KEY_F5:
		save_game(true)
	elif key == KEY_E:
		interact()
	elif key == KEY_F:
		work.heal()
	elif key in [KEY_SPACE,KEY_W,KEY_UP]:
		jump_tap = true
	elif key >= KEY_0 and key <= KEY_9:
		work.select(9 if key == KEY_0 else key-KEY_1)
	elif key==KEY_MINUS or key==KEY_EQUAL:
		work.cycle(-1 if key==KEY_MINUS else 1)

func _physics_process(dt: float) -> void:
	ticks += 1
	_tick_autosave(dt)
	if menu == "intro":
		intro.tick(self,dt)
		sound.tick(dt)
		hud.queue_redraw()
		if capture != "" and ticks == 360:
			_capture()
		return
	if capture != "" and ticks == 26:
		_capture()
	toast_time -= dt
	saving_time -= dt
	label_time -= dt
	sound.tick(dt)
	hud.queue_redraw()
	if menu == "flight":
		flight += dt
		if flight >= TRANSIT:
			_arrive()
		return
	if menu == "tune":
		tune.tick(self,dt)
	if menu != "":
		return
	if cabin.inside or deck.street:
		var walk := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))
		walk -= float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		deck.clock += dt
		if deck.street:
			deck.town_step(dt,walk)
		else:
			deck.step(dt,walk)
		cabin.advance(dt)
		save_timer += dt
		return
	if respawn_time > 0:
		respawn_time -= dt
		if respawn_time <= 0:
			home()
		return
	elapsed += dt
	cabin.advance(dt)
	var axis := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))
	axis -= float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var jump := Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	ground.follow(pilot.position)
	var grounded := pilot.is_on_floor()
	var dive := Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var was_swimming := pilot.swimming
	pilot.step(dt,planet,axis if capture == "" else 0.0,jump_tap,jump,dive)
	_breathe(dt,was_swimming)
	if planet.frontier:
		_frontier(dt)
	_exposure(dt,dive)
	sound.movement(grounded and pilot.velocity.y < -200)
	jump_tap = false
	if pilot.landing or (pilot.is_on_floor() and pilot.walked > 0 and ticks%7 == 0):
		burst(pilot.position,Color("96edff" if planet.frost else "c6d076"),6 if pilot.landing else 2,30)
	var active := not hud.over_ui() and focused
	var layer := Input.is_key_pressed(KEY_SHIFT)
	if layer != work.background:
		work.progress = 0
		work.background = layer
	work.update(dt,(primary or click_left) and active,(secondary or click_right) and active,click_left)
	click_left = false
	click_right = false
	_encounters(dt)
	liquid_tick += 1
	if liquid_tick % 3 == 0:
		var liquid_center := Planet.cell(pilot.position)
		planet.simulate_liquids(liquid_tick,liquid_center.x,liquid_center.y)
		ground.follow(pilot.position)
	work.bullets(dt)
	for foe in foes:
		if foe.step(dt,pilot,sound,planet):
			sound.play("hurt")
			view.shake = 4.3
			burst(pilot.core(),Color("ff625d"),14,80)
			recall = 0
	if pilot.hp <= 0:
		respawn_time = 1.65
		primary = false
		secondary = false
	if not Input.is_key_pressed(KEY_R):
		recall_lock = false
		recall = 0
	elif not recall_lock and respawn_time <= 0:
		recall += dt
		if recall >= 1.25:
			home()
	_particles(dt)
	view.tick(dt)
	guide.tick(self,dt)
	save_timer += dt

func _capture() -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.resize(View.VIEW_WIDTH*2,View.VIEW_HEIGHT*2,Image.INTERPOLATE_NEAREST)
	var error := image.save_png(capture)
	print("Capture: ",error_string(error)," ",pilot.position," floor=",pilot.is_on_floor())
	if error == OK:
		finish()
	else:
		get_tree().quit(error)

func _breathe(dt: float, was_swimming: bool) -> void:
	if was_swimming!=pilot.swimming:
		sound.play("splash",pilot.core())
		burst(pilot.core(),Color("87ffff"),19,97,1)
	var head := pilot.position-Vector2(0,30)
	if (planet.ocean and planet.opened.count(true)==3) or not planet.submerged(head) or planet.shelter(pilot.core())>=0:
		pilot.oxygen = minf(100,pilot.oxygen+38*dt)
		return
	var before := pilot.oxygen
	pilot.oxygen = maxf(0,before-dt*bag.gear.air_rate())
	if before>25 and pilot.oxygen<=25:
		note(tr("LOW_AIR" if planet.ocean else "LOW_AIR_POOL"),4)
	if pilot.oxygen<=0 and pilot.hit(8,Vector2.UP*67):
		sound.play("hurt")
		note(tr("NO_AIR"),1.2)

func rune_hint() -> String:
	var i := planet.next_rune()
	if i<0:
		return tr("FRONTIER_DONE")
	var v := planet.vaults[i]
	return tr("RUNE_NEXT").format({"rune":tr(Planet.RUNES[i]),"x":v.x-Planet.HOME,"height":Planet.SEA-v.y})

func _finish_site(i: int) -> void:
	planet.opened[i] = true
	charging = -1
	bag.counts[Inventory.COIL if planet.forge else Inventory.SIGIL] += 2
	pilot.energy = 100
	sound.play("signal")
	burst(pilot.core(),Color("ffc04f" if planet.forge else "ef90ff"),30,95)
	if not planet.opened.has(false):
		note(tr("FRONTIER_DONE"),6)
	else:
		note(tr("GRID_DONE").format({"count":planet.opened.count(true)}) if planet.forge else rune_hint(),5)
	save_game()

func _frontier(dt: float) -> void:
	if charging>=0:
		var base := Planet.center(planet.vaults[charging])-Vector2(0,8)
		if pilot.position.distance_to(base)>94 or pilot.hp<=0:
			charging = -1
			note(tr("GRID_STOP"))
		else:
			charge_time += dt
			if charge_time>=GRID_TIME:
				_finish_site(charging)
	var i := planet.field_at(pilot.position-Vector2(0,2))
	if i<0:
		return
	if planet.arcane:
		pilot.velocity.y = minf(pilot.velocity.y,-219)
	elif planet.field_phase(i,elapsed)>3.0 and pilot.hit(15,Vector2.UP*230):
		sound.play("hurt")
		note(tr("GRID_SHOCK"))

func _exposure(dt: float, diving := false) -> void:
	var feet := Planet.cell(pilot.position-Vector2(0,1))
	var fluid := planet.liquid_at(feet.x,feet.y)
	if not Planet.LIQUIDS.has(fluid) or not planet.submerged(pilot.position-Vector2(0,1)):
		return
	var spec: Dictionary = Planet.LIQUIDS[fluid]
	var damage := int(spec.damage)
	if damage<=0:
		return
	if fluid==Planet.NITROGEN:
		pilot.energy = maxf(0,pilot.energy-dt*42)
		pilot.regen_delay = 1.6
		pilot.velocity.x *= .75
	elif fluid==Planet.LIQUID_HYDROGEN:
		pilot.energy = maxf(0,pilot.energy-dt*34)
		pilot.regen_delay = 1.4
	elif fluid==Planet.PETROLEUM:
		pilot.velocity.x *= .86
	elif fluid==Planet.PLASMA:
		pilot.energy = maxf(0,pilot.energy-dt*60)
		pilot.regen_delay = 1.2
	var recoil := 425 if fluid==Planet.INK else 205 if fluid==Planet.PLASMA else 195
	# A full kick at first foot contact can keep the pilot bouncing above
	# low-gravity pools. Diving counters recoil, never contact damage.
	if diving:
		recoil = 32
	elif pilot.swimming:
		recoil = mini(recoil,205)
	if pilot.hit(bag.gear.pool_damage(damage>>1 if planet.attuned else damage),Vector2.UP*recoil):
		sound.play("hurt")
		note(tr(spec.hazard),1.2)
		burst(pilot.core(),spec.tint,12,48,1)

func boss_ready() -> bool:
	return (planet.kind!=Planet.FOREST or repaired) and planet.attuned and not planet.opened.has(false) \
		and not warden and not planet.prize_claimed and planet.prize==Vector2i.ZERO

func trial_ready() -> bool:
	return boss_ready()

func _retreat(enemy: Foe) -> void:
	if enemy:
		foes.erase(enemy)
		enemy.queue_free()

func _encounters(dt := 0.0) -> void:
	if prize_fall>0:
		prize_fall = maxf(0,prize_fall-dt)
		if prize_fall==0:
			burst(prize_floor(),Color("ffbc55"),18,72)
			sound.play("lay_metal",prize_floor(),-2,.78)
	if warden and pilot.position.distance_to(Planet.center(Planet.HEART))>355:
		_retreat(warden)
		warden = null
		note(tr("TRIAL_RETRY"))
	if planet.kind!=Planet.FOREST:
		return
	var wet := storm()
	var surface_player := Planet.cell(pilot.core())
	if wet>.12 and liquid_tick%18==0 and abs(surface_player.y-planet.surface[surface_player.x])<=6:
		var rain_cell := surface_player+Vector2i(0,-7)
		if rain_cell.y>0 and planet.roof(rain_cell.x,surface_player.y)==-1 \
				and planet.at(rain_cell.x,rain_cell.y)==Planet.AIR and not planet.protected(rain_cell.x,rain_cell.y):
			planet.write(rain_cell.x,rain_cell.y,Planet.WATER_LIQUID)

	if rain_foe and (wet<.18 or pilot.position.distance_to(rain_foe.position)>510):
		_retreat(rain_foe)
		rain_foe = null
	if rain_foe or wet<.65 or last_rain_spawn==storm_id():
		return
	var cell := Planet.cell(pilot.core())
	if abs(cell.y-planet.surface[cell.x])>6 or pilot.position.distance_to(Planet.ORIGIN)<260:
		return
	for side in [1,-1]:
		var x: int = cell.x+side*8
		if x<2 or x>=Planet.W-2:
			continue
		var y := mini(cell.y,planet.surface[x])-5
		if y<3 or planet.roof(x,y)!=-1 or planet.roof(cell.x,cell.y)!=-1:
			continue
		rain_foe = Foe.new()
		rain_foe.start(-2,Vector3i(x,y,Foe.GLIDER),planet.biome(x,y).level)
		rain_foe.rain_only = true
		rain_foe.max_hp = 85
		rain_foe.hp = 85
		foes.append(rain_foe)
		add_child(rain_foe)
		last_rain_spawn = storm_id()
		note(tr("RAIN_HUNT"))
		break

func prize_floor() -> Vector2:
	return Planet.center(planet.prize)-Vector2(0,8)

func _prize_site(at: Vector2i, build: bool) -> bool:
	for x in range(at.x-1,at.x+2):
		for y in range(at.y-3,at.y):
			if planet.at(x,y)!=Planet.AIR:
				return false
		if build:
			if planet.at(x,at.y)!=Planet.AIR or planet.protected(x,at.y):
				return false
		elif not planet.solid(x,at.y):
			return false
	return not build or not pilot.bounds().intersects(Rect2(Vector2(at-Vector2i.RIGHT)*Planet.T,Vector2(48,16)))

func drop_prize(origin: Vector2) -> void:
	if planet.prize!=Vector2i.ZERO or planet.prize_claimed:
		return
	# Prefer a walkable ledge below the kill, then a new shelf in empty space.
	var cell := Planet.cell(origin)
	for build in [false,true]:
		var best := INF
		for x in range(maxi(2,cell.x-9),mini(Planet.W-2,cell.x+10)):
			for y in range(maxi(Planet.CORE_TOP+3,cell.y+1),mini(Planet.POOL,cell.y+14)):
				var tile := Vector2i(x,y)
				var score := tile.distance_squared_to(cell+Vector2i(0,4))
				if score<best and _prize_site(tile,build):
					best = score
					planet.prize = tile
		if planet.prize!=Vector2i.ZERO:
			if build:
				for dx in [-1,0,1]:
					planet.write(planet.prize.x+dx,planet.prize.y,Planet.ALLOY)
				ground.refresh(planet.prize.y)
			break
	# Protected central floor remains accessible even after a kill over lava.
	if planet.prize==Vector2i.ZERO:
		planet.prize = Planet.HEART+Vector2i(2,0)
	prize_start = origin
	prize_fall = .9
	sound.play("warden_split",origin,-4,.72)
	note(tr("CHEST_DROP").format({"chest":tr(planet.trial.chest)}),3)
	save_game()
