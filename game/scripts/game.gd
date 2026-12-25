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
var sound: Sound
var tune := Tuner.new()
var other: Planet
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
var shaking := true
var repaired := false
var slot := 0
var beam := false
var beam_end := Vector2.ZERO
var pointer := Vector2(360,218)
var dust := []
var shots := []
var capture := ""
var ticks := 0
var isolated := false
var menu := ""
var toast := ""
var toast_time := 0.0
var label_time := 0.0
var saving_time := 0.0
var save_timer := 0.0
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
	for arg in OS.get_cmdline_user_args():
		if arg == "--voyage":
			demo = true
		if arg.begins_with("--capture="):
			capture = arg.trim_prefix("--capture=")
		if arg == "--isolated":
			isolated = true
	isolated = isolated or capture != "" or demo
	get_tree().auto_accept_quit = false
	get_window().title = "潮汐信标  /  TIDEWAKE"
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	storage.restore(self,{} if isolated else storage.read())
	if demo:
		repaired = true
		pilot.boosted = true
		bag.counts[13] = 1
		pilot.position = Planet.LANDER + Vector2(35,0)
		note("试航模式   /   进度不会写入正式存档",4)
	sound = Sound.new()
	add_child(sound)
	sound.bind(self)
	add_child(ground)
	add_child(pilot)
	add_child(view)
	add_child(hud)
	_bind_world()
	if storage.blocked:
		note("存档不可读，已停止自动保存", 10)
	elif storage.recovered:
		note("已从备份恢复进度")

func _bind_world() -> void:
	ground.build(planet)
	for foe in foes:
		remove_child(foe)
		foe.queue_free()
	foes.clear()
	for i in planet.nests.size():
		if planet.defeated.has(i):
			continue
		var foe := Foe.new()
		foe.start(i, planet.nests[i])
		foes.append(foe)
		add_child(foe)
	view.bind(self)
	work.bind(self)
	hud.bind(self)

func harmonic() -> bool:
	var ice := planet if planet.frost else other
	return ice != null and ice.opened.count(true) == 3

func storm_id() -> int:
	return floori((elapsed + (13.0 if planet.frost else 0.0))/96.0)*2 + int(planet.frost)

func storm() -> float:
	var phase := fposmod(elapsed + (13.0 if planet.frost else 0.0),96.0)
	return smoothstep(22,29,phase)*(1.0-smoothstep(45,54,phase))

func depart() -> void:
	if menu != "orbit" or not repaired or pilot.position.distance_to(Planet.LANDER) >= 58:
		sound.play("deny")
		note("航线离线，请先修复霁潮星信标")
		return
	if not save_game():
		return
	if other == null:
		other = Planet.new()
		other.generate(planet.world_seed ^ 0x3ab1,true)
	flight = 0
	toast_time = 0
	show_menu("flight")
	sound.play("launch",Vector2.INF,-5)

func _arrive() -> void:
	var from := planet
	planet = other
	other = from
	shots.clear()
	dust.clear()
	pilot.position = Planet.ORIGIN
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
	note("已抵达  %s   /   %.2f g" % [planet.title(),planet.gravity()],3)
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

func save_game(manual := false) -> bool:
	if isolated:
		return true
	var success := storage.commit(self)
	save_timer = 0
	if success:
		saving_time = 1.25
		if manual:
			note("进度已保存")
	else:
		note("保存失败，原存档已保留", 4)
	return success

func quit_game() -> void:
	if closing:
		return
	if save_game() or storage.blocked:
		finish()
	else:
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
	var previous_other := other
	other = null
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
	if save_game():
		get_tree().reload_current_scene()
	else:
		other = previous_other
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

func burst(at: Vector2, color: Color, count: int, speed: float) -> void:
	for i in count:
		var impulse := Vector2.UP.rotated(randf_range(-1.98,1.98))*randf_range(12,speed)
		dust.append({"pos":at,"v":impulse,"life":randf_range(.18,.54),"color":color,
				"size":randi_range(1,3)})

func _particles(dt: float) -> void:
	for i in range(dust.size()-1,-1,-1):
		var p: Dictionary = dust[i]
		p.life -= dt
		p.v.y += dt * 206
		p.pos += p.v * dt
		if p.life <= 0:
			dust.remove_at(i)

func home() -> void:
	sound.play("recall")
	pilot.position = Planet.ORIGIN
	pilot.velocity = Vector2.ZERO
	pilot.hurt_time = 1
	pilot.hp = 100
	pilot.energy = 100
	view.snap()
	burst(pilot.core(),Color("61ffed"),35,106)
	recall = 0.0
	recall_lock = true
	note("已返回登陆点")

func show_menu(id: String) -> void:
	if id not in ["flight","tune","complete","resonance"] and menu != "flight":
		sound.play("switch",Vector2.INF,-15)
	menu = id
	beam = false
	work.progress = 0
	recall = 0
	jump_tap = false
	primary = false
	secondary = false
	click_left = false
	click_right = false
	hud.reset_focus()
	hud.queue_redraw()

func fullscreen() -> void:
	var win := get_window()
	win.mode = Window.MODE_WINDOWED if win.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

func nearby() -> Dictionary:
	var pos := pilot.position
	for i in planet.vaults.size():
		var at := Planet.center(planet.vaults[i]) - Vector2(0,8)
		if not planet.opened[i] and at.distance_to(pos) < 53:
			if planet.frost:
				return {"type":"fork","id":i,"text":"校准音叉  %d" % (i+1),"at":at-Vector2(0,112)}
			return {"type":"vault","id":i,"text":"解码信号舱","at":at-Vector2(0,116)}
	if not planet.frost and pos.distance_to(Planet.BEACON) < 57:
		return {"type":"beacon","text":"查看信标" if repaired else "修复信标",
			"at":Planet.BEACON-Vector2(0,110)}
	if pos.distance_to(Planet.LANDER) < 58:
		return {"type":"ship","text":"补给与航图","at":Planet.LANDER-Vector2(0,104)}
	var x := Planet.cell(pos).x
	for tx in range(x-2,x+3):
		if planet.herbs.has(tx):
			var at := Vector2(tx*16+8,planet.surface[tx]*16)
			if at.distance_to(pos) < 38:
				return {"type":"herb","id":tx,"text":"采集焰果","at":at-Vector2(0,56)}
	return {}

func interact() -> void:
	var target := nearby()
	if target.is_empty():
		note("附近没有可交互目标")
		return
	match target.type:
		"fork":
			show_menu("tune")
			tune.begin(target.id,planet.world_seed)
		"herb":
			sound.play("craft",Vector2.INF,-10,1.3)
			planet.herbs.erase(target.id)
			bag.counts[14] += 2
			burst(target.at+Vector2(0,38),Color("ff8863"),8,60)
			note("焰果 +2")
		"ship":
			show_menu("orbit")
			sound.play("heal",Vector2.INF,-11)
			pilot.hp = 100
			pilot.energy = 100
			burst(pilot.core(),Color("96fff3"),12,67)
			note("生命和能量已恢复")
			save_game()
		"beacon":
			if repaired:
				show_menu("map")
			elif bag.counts[12] < 1:
				show_menu("bag")
				note("信标缺少共振芯")
			else:
				bag.counts[12] -= 1
				repaired = true
				sound.play("signal")
				burst(Planet.BEACON-Vector2(0,75),Color("90ffef"),55,135)
				view.shake = 5
				note("信标已接通   /   登陆艇航线与地下信号已解锁",4)
				save_game()
		"vault":
			if not repaired:
				note("信号舱离线，请先修复地表信标")
				return
			planet.opened[target.id] = true
			sound.play("reward")
			bag.counts[15] += 1
			bag.counts[10] += 4
			bag.counts[11] += 3
			bag.counts[6] += 1
			burst(target.at+Vector2(0,32),Color("ffbd52"),32,96)
			note("透镜 +1   铜矿 +4   潮晶 +3   急救包 +1",3)
			if planet.opened.count(true) == 3:
				show_menu("complete")
			save_game()

func craft(idx: int) -> void:
	if not bag.make(idx,repaired):
		sound.play("deny")
		note("已经装配" if bag.locked(idx,repaired) else "材料不足")
		return
	var recipe: Dictionary = Inventory.RECIPES[idx]
	sound.play("craft")
	note(Inventory.NAMES[recipe.id] + " +" + str(recipe.count))
	if recipe.id == 13:
		pilot.boosted = true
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
		if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			hud.dragging = -1
		if menu != "":
			if event.pressed:
				hud.click(event.button_index)
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			work.select(slot-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			work.select(slot+1)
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
	elif key == KEY_ESCAPE:
		show_menu("pause" if menu in ["","reset","save_error","audio"] else "")
	elif key in [KEY_TAB, KEY_B, KEY_C, KEY_I] and menu in ["","bag"]:
		show_menu("bag" if menu == "" else "")
	elif key == KEY_M and menu in ["","map"]:
		show_menu("map" if menu == "" else "")
	elif menu != "":
		hud.key(key)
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

func _physics_process(dt: float) -> void:
	ticks += 1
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
	if respawn_time > 0:
		respawn_time -= dt
		if respawn_time <= 0:
			home()
		return
	elapsed += dt
	var axis := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))
	axis -= float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var jump := Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var grounded := pilot.is_on_floor()
	pilot.step(dt,planet,axis if capture == "" else 0.0,jump_tap,jump)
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
	work.bullets(dt)
	for foe in foes:
		if foe.step(dt,pilot,sound,planet.gravity()):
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
	save_timer += dt
	if save_timer > 30 and not storage.blocked:
		save_game()

func _capture() -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.resize(1280,720,Image.INTERPOLATE_NEAREST)
	var error := image.save_png(capture)
	print("Capture: ",error_string(error)," ",pilot.position," floor=",pilot.is_on_floor())
	if error == OK:
		finish()
	else:
		get_tree().quit(error)
