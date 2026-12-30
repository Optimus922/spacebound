extends RefCounted

const Planet = preload("res://scripts/planet.gd")
const Inventory = preload("res://scripts/inventory.gd")
const Pilot = preload("res://scripts/pilot.gd")
const Foe = preload("res://scripts/foe.gd")
const REACH = 116.0
const COLORS = ["ffffff","96604d","8786a1","ffa84b","60fff2","bf7a4a","5b516d",
		"343446","c7e8ed","66d4dd","64ffed","ffa437"]
var game
var world: Planet
var pilot: Pilot
var bag: Inventory
var tile := Vector2i.ZERO
var reachable := false
var progress := 0.0
var tree := -1
var footprint := Rect2i()
var targets: Array[Vector2i] = []
var cutting_time := 0.0
var stroke_tile := Planet.AIR
var cooldown := 0.0
var last_build := 2
var last_note := ""
var note_delay := 0.0
var background := false

func bind(root) -> void:
	game = root
	pilot = game.pilot
	world = game.planet
	bag = game.bag
	reset_cut()

func hint(text: String) -> void:
	if note_delay <= 0 or text != last_note:
		game.note(text)
		last_note = text
		note_delay = .85

func cycle(step: int) -> void:
	var slots := Inventory.SELECTABLE
	select(slots[posmod(slots.find(game.slot)+step,slots.size())])

func select(slot: int) -> void:
	game.slot = slot
	game.sound.play("switch",Vector2.INF,-14)
	if Inventory.TILES.has(game.slot):
		last_build = game.slot
	reset_cut()
	game.label_time = 1.65

func update(dt: float, left: bool, right: bool, tap: bool) -> void:
	var aim: Vector2 = game.pointer + game.view.cam
	tile = Planet.cell(aim)
	reachable = Planet.inside(tile.x,tile.y) and pilot.core().distance_to(Planet.center(tile)) <= REACH
	tree = -1
	if not background and reachable and world.at(tile.x,tile.y) == Planet.AIR:
		for x in range(tile.x-1,tile.x+2):
			if world.trees.has(x) and tile.y < world.surface[x] and tile.y >= world.surface[x] - 5:
				if absf(aim.x - (x*16+8)) < 17:
					tree = x
					break
	note_delay -= dt
	cooldown -= dt
	game.beam = false
	var slot: int = game.slot
	if slot==0 and reachable and not right:
		_preview(aim)
	else:
		reset_cut()
	if not left or right or not reachable or cooldown>0:
		progress = 0.0
	if not left and not right:
		return
	if cooldown > 0:
		return
	if slot == 1 and left:
		shoot(aim)
	elif slot == 6 and left:
		if tap:
			heal()
	elif not reachable:
		hint(tr("RANGE"))
	elif Inventory.TILES.has(slot) or Inventory.LIQUID_BLOCKS.has(slot):
		build(slot)
	elif right:
		build(last_build)
	elif slot == 0:
		mine(dt)

func fell(x: int) -> void:
	world.trees.erase(x)
	bag.counts[4] += 9
	bag.counts[14] += 1
	var p := Vector2(x*16+8,world.surface[x]*16)
	game.burst(p-Vector2(0,48),Color("ff8446"),26,91)
	game.burst(p-Vector2(0,104),Color("ffd16c"),22,83)
	game.sound.terrain("break",Planet.WOOD,p,-3)
	game.note(tr("TREE_DROP"))
	game.view.shake = 3

func reset_cut() -> void:
	progress = 0.0
	footprint = Rect2i()
	targets.clear()
	game.beam = false

func _material(point: Vector2i) -> int:
	return world.wall(point.x,point.y) if background else world.at(point.x,point.y)

func _tint(id: int) -> Color:
	if Planet.LIQUIDS.has(id):
		return Planet.LIQUIDS[id].tint
	if id>=Planet.PACKED_ICE:
		return Planet.BLOCK_COLORS[id-Planet.PACKED_ICE]
	return Planet.ORE_COLORS[id-Planet.IRON] if id>=Planet.IRON else Color(COLORS[id])

func _preview(aim: Vector2) -> void:
	var id := _material(tile)
	# Only natural deposits use the wide head. Direct hits on fixtures are precise.
	var width := bag.pick_width
	if background or tree>=0 or id in [Planet.WOOD,Planet.LAMP,Planet.PAD,Planet.GLASS,Planet.ALLOY]:
		width = 1
	var start := tile
	if width==2:
		# Snap an even head to the closest grid intersection instead of biasing right.
		start = Vector2i((aim/Planet.T).round())-Vector2i.ONE
	elif width==3:
		start -= Vector2i.ONE
	var area := Rect2i(start,Vector2i.ONE*width)
	if footprint!=area:
		progress = 0.0
	footprint = area
	targets.clear()
	var duration := 0.0
	var tier := bag.tier()
	var collecting := not background and Planet.LIQUIDS.has(id)
	var space := 0
	if collecting and bag.counts[Inventory.LIQUID_MODULE]>0:
		space = game.Cabin.MAX_COUNT-bag.counts[Planet.LIQUIDS[id].item]
	for y in range(start.y,area.end.y):
		for x in range(start.x,area.end.x):
			var point := Vector2i(x,y)
			if not Planet.inside(x,y) or pilot.core().distance_squared_to(Planet.center(point))>REACH*REACH:
				continue
			var material := _material(point)
			if collecting:
				if targets.size()<space and material==id and world.liquid_amount[y*world.cols+x]==255 and not world.protected(x,y):
					targets.append(point)
				continue
			if tree<0 and (material==Planet.AIR or material==Planet.BEDROCK):
				continue
			if Planet.LIQUIDS.has(material):
				continue
			if width>1 and not Planet.terrain(material) and not Planet.mineral(material):
				continue
			if world.protected(x,y):
				continue
			targets.append(point)
			var hardness: float = .60 if tree>=0 else Planet.HARDNESS[material] if background else Planet.dig_time(material,y,tier)
			if hardness>duration:
				duration = hardness
				stroke_tile = material
	# If moving changes which edge cells are reachable, retain elapsed time only.
	if duration>0:
		progress *= cutting_time/duration
	else:
		progress = 0.0
	cutting_time = duration

func mine(dt: float) -> void:
	if not background and Planet.LIQUIDS.has(world.at(tile.x,tile.y)):
		if bag.counts[Inventory.LIQUID_MODULE] > 0:
			_collect_liquid()
		return
	if targets.is_empty():
		var id := _material(tile)
		if id==Planet.BEDROCK:
			hint(tr("BEDROCK"))
		elif world.protected(tile.x,tile.y):
			hint(tr("BASE"))
		return
	game.beam = true
	game.beam_end = Vector2(footprint.position*Planet.T)+Vector2(footprint.size)*(Planet.T*.5)
	progress += dt/cutting_time
	if randf()<.35:
		var point: Vector2i = targets.pick_random()
		game.burst(Planet.center(point),Color("f09855") if tree>=0 else _tint(_material(point)),1,35)
	if progress<1.0:
		return
	progress = 0.0
	game.beam = false
	if tree>=0:
		fell(tree)
		targets.clear()
		return
	var drops := {}
	var ores := {}
	var ore_count := 0
	var removed := 0
	var rows := {}
	for point in targets:
		var id := _material(point)
		if Planet.LIQUIDS.has(id):
			continue
		var drop: int = Planet.DROPS[id]
		if bag.counts[drop]>=game.Cabin.MAX_COUNT:
			hint(tr("BAG_FULL"))
			continue
		bag.counts[drop] += 1
		drops[drop] = drops.get(drop,0)+1
		if Planet.mineral(id):
			ores[drop] = ores.get(drop,0)+1
			ore_count += 1
		removed += 1
		if background:
			world.walls[point.y*Planet.W+point.x] = 0
		else:
			if world.surface[point.x]==point.y:
				if world.trees.has(point.x):
					fell(point.x)
				if world.herbs.has(point.x):
					world.herbs.erase(point.x)
					bag.counts[14] += 1
			world.write(point.x,point.y,Planet.AIR)
			rows[point.y] = true
		game.burst(Planet.center(point),_tint(id),10 if targets.size()==1 else 4,72)
	if removed==0:
		targets.clear()
		return
	for y: int in rows:
		game.ground.refresh(y)
	if rows.has(Planet.SEA):
		game.deck.place_post(world)
	game.sound.terrain("break",stroke_tile,game.beam_end)
	game.view.shake = 1.3
	if ores.size()==1:
		var item: int = ores.keys()[0]
		game.note(tr("GET_ITEM" if removed==1 else "MINE_BATCH").format({
			"item":tr(Inventory.NAMES[item]),"blocks":removed,"amount":drops[item]}))
	elif ores.size()==2:
		var items := ores.keys()
		game.note(tr("MINE_PAIR").format({"first":tr(Inventory.NAMES[items[0]]),"a":ores[items[0]],
			"second":tr(Inventory.NAMES[items[1]]),"b":ores[items[1]]}))
	elif ores.size()>2:
		game.note(tr("MINE_MIX").format({"blocks":removed,"ores":ore_count}))
	elif drops.size()==1:
		var item: int = drops.keys()[0]
		game.note(tr("GET_ITEM" if removed==1 else "MINE_BATCH").format({
			"item":tr(Inventory.NAMES[item]),"blocks":removed,"amount":drops[item]}))
	elif drops.size()>1:
		game.note(tr("MINE_MATERIALS").format({"blocks":removed}))
	targets.clear()

func _collect_liquid() -> void:
	var liquid := world.liquid_at(tile.x,tile.y)
	if liquid == Planet.AIR:
		return
	var item: int = int(Planet.LIQUIDS[liquid].item)
	if bag.counts[item] >= game.Cabin.MAX_COUNT:
		hint(tr("BAG_FULL"))
		return
	# The preview already selected full cells of this type within reach
	# and trimmed them to the remaining inventory capacity.
	var collected := targets.size()
	if collected==0:
		return
	bag.counts[item] += collected
	for point in targets:
		world.write(point.x,point.y,Planet.AIR)
		game.burst(Planet.center(point),Planet.LIQUIDS[liquid].tint,4,36)
	progress = 0.0
	targets.clear()
	game.sound.play("craft",Planet.center(tile),-12,1.2)
	game.note(tr("GET_ITEM").format({"item":tr(Inventory.NAMES[item]),"amount":collected}))
	cooldown = .13
	game.liquid_save_delay = 1.0

func build(slot: int) -> void:
	var liquid := Inventory.LIQUID_BLOCKS.has(slot)
	if not liquid and not Inventory.TILES.has(slot):
		return
	var x := tile.x
	var y := tile.y
	if bag.counts[slot] < 1:
		hint(tr("NEED_ITEM").format({"item":tr(Inventory.NAMES[slot])}))
		return
	if world.protected(x,y) or tree >= 0:
		return
	var id: int = Inventory.LIQUID_BLOCKS[slot] if liquid else Inventory.TILES[slot]
	if background:
		if liquid or Planet.mineral(id) or id in [Planet.LAMP,Planet.PAD]:
			hint(tr("FOREGROUND"))
			return
		if world.wall(x,y) or world.solid(x,y):
			return
		if not world.anchored(x,y):
			hint(tr("FOUNDATION"))
			return
		world.walls[y*Planet.W+x] = id
		game.sound.terrain("lay",id,Planet.center(tile))
		bag.counts[slot] -= 1
		game.burst(Planet.center(tile),_tint(id),4,36)
		cooldown = .1
		return
	if world.at(x,y) != Planet.AIR:
		return
	var rect := Rect2(Vector2(tile*16), Vector2(16,16))
	if rect.intersects(pilot.bounds()) and id != Planet.LAMP:
		return
	if not world.touches(x,y) and not world.wall(x,y) and id != Planet.LAMP:
		if not liquid or not _near_liquid():
			hint(tr("SUPPORT"))
			return
	if liquid:
		world.write(x,y,id)
		bag.counts[slot] -= 1
		game.sound.play("craft",Planet.center(tile),-12,1.2)
		game.burst(Planet.center(tile),_tint(id),7,42)
		cooldown = .13
		game.liquid_save_delay = 1.0
		return
	if id != Planet.LAMP:
		for enemy: Foe in game.foes:
			if rect.grow(30 if enemy.warden else 10).has_point(enemy.core()):
				return
	world.write(x,y,id)
	if absi(x-Planet.HOME)<=4 and y>=Planet.SEA-5 and y<=Planet.SEA:
		game.deck.place_post(world)
	game.sound.terrain("lay",id,Planet.center(tile))
	bag.counts[slot] -= 1
	game.ground.refresh(y)
	game.burst(Planet.center(tile), _tint(id), 5, 50)
	cooldown = .13

func _near_liquid() -> bool:
	for x in range(tile.x-1,tile.x+2):
		for y in range(tile.y-1,tile.y+2):
			if world.liquid_at(x,y)!=Planet.AIR:
				return true
	return false

func heal() -> void:
	if pilot.hp >= 100:
		hint(tr("FULL"))
	elif bag.counts[6] < 1:
		hint(tr("NO_MEDKIT"))
	else:
		bag.counts[6] -= 1
		pilot.hp = mini(100,pilot.hp+40)
		game.burst(pilot.core(),Color("78ffc9"),15,64)
		game.note(tr("HEAL"))
		game.sound.play("heal")

func shoot(aim: Vector2) -> void:
	var id := bag.equipped
	var gun: Dictionary = Inventory.GUNS[id]
	if not pilot.spend(bag.energy_cost(id,game.harmonic())):
		hint(tr("LOW"))
		return
	var origin := pilot.core()
	var dir := origin.direction_to(aim)
	if dir.is_zero_approx():
		dir = Vector2(pilot.facing,0)
	pilot.facing = 1 if dir.x > 0 else -1
	if gun.flags & Inventory.LASER:
		var targets := _hostiles(origin,gun.reach+58)
		if gun.flags & Inventory.SEEK:
			# Reacquire on every pulse. A narrow cone preserves deliberate manual aim.
			dir = _lock_direction(origin,dir,targets,gun.reach,.9063,false)
		var end := _trace(origin,dir,gun.reach,gun.flags & Inventory.PHASE)
		for foe in targets:
			if _contact(foe,origin,end):
				_hit(foe,dir,gun.damage,gun.hue)
		game.shots.append({"id":id,"from":origin,"pos":end,"life":.135})
		game.burst(end,gun.hue,7,56)
	else:
		for i in gun.pellets:
			var heading := dir.rotated((i-(gun.pellets-1)*.5)*.135)
			game.shots.append({"id":id,"pos":origin,"dir":heading,"life":float(gun.reach)/gun.speed})
	game.sound.play("ion",Vector2.INF,-6,gun.pitch*game.sound.rng.randf_range(.96,1.04))
	game.burst(origin+dir*18,gun.hue,3,35)
	game.view.shake = 1.6 if id==0 else 2.2
	cooldown = gun.delay

func _hostiles(origin: Vector2, radius: float) -> Array[Foe]:
	var list: Array[Foe] = []
	for foe: Foe in game.foes:
		if foe.hostile() and foe.hp>0 and origin.distance_squared_to(foe.core())<=radius*radius:
			list.append(foe)
	return list

# Visit every crossed cell in order, even for a long beam or a low frame rate.
func _trace(origin: Vector2, dir: Vector2, length: float, phase: int) -> Vector2:
	var cell := Planet.cell(origin)
	var step := Vector2i(signf(dir.x),signf(dir.y))
	var edge := Vector2(cell*Planet.T)+Vector2(Planet.T if step.x>0 else 0,Planet.T if step.y>0 else 0)
	var tx := (edge.x-origin.x)/dir.x if step.x else INF
	var ty := (edge.y-origin.y)/dir.y if step.y else INF
	var dx := absf(Planet.T/dir.x) if step.x else INF
	var dy := absf(Planet.T/dir.y) if step.y else INF
	var distance := 0.0
	while distance<length:
		if not Planet.inside(cell.x,cell.y) or (not phase and world.solid(cell.x,cell.y)):
			return origin+dir*distance
		distance = minf(tx,ty)
		if tx==distance:
			cell.x += step.x
			tx += dx
		if ty==distance:
			cell.y += step.y
			ty += dy
	return origin+dir*length

func _contact(foe: Foe, start: Vector2, end: Vector2) -> bool:
	if foe.hp<=0 or start==end:
		return false
	if foe.warden:
		var size := Vector2(58 if foe.exposed else 50,35)
		var a := (start-foe.core())/size
		var b := (end-foe.core())/size
		return Geometry2D.get_closest_point_to_segment(Vector2.ZERO,a,b).length_squared()<=1
	var closest := Geometry2D.get_closest_point_to_segment(foe.core(),start,end)
	return closest.distance_squared_to(foe.core()) < 16*16

func _lock_direction(origin: Vector2, aim: Vector2, candidates: Array[Foe], reach: float, min_dot: float, phase: bool) -> Vector2:
	var best := reach*reach
	var heading := aim
	for foe in candidates:
		var delta: Vector2 = foe.core()-origin
		var d := delta.length_squared()
		if foe.hp<=0 or d>=best or d<1 or delta.normalized().dot(aim)<min_dot:
			continue
		if not phase and not _trace(origin,delta.normalized(),delta.length(),0).is_equal_approx(foe.core()):
			continue
		heading = delta.normalized()
		best = d
	return heading

func _steer(s: Dictionary, candidates: Array[Foe], dt: float) -> void:
	var phase := bool(Inventory.GUNS[s.id].flags & Inventory.PHASE)
	var heading := _lock_direction(s.pos,s.dir,candidates,245,.2,phase)
	s.dir = s.dir.rotated(clampf(s.dir.angle_to(heading),-6.5*dt,6.5*dt))

func _hit(enemy: Foe, dir: Vector2, damage: int, hue: Color) -> void:
	enemy.hp -= damage
	if enemy.warden:
		if enemy.hit_time<.39:
			game.sound.play("warden_hit",enemy.core(),-1,.9 if enemy.exposed else 1.1)
		enemy.hit_amount = damage+(enemy.hit_amount if enemy.hit_time>.38 else 0)
		enemy.hit_time = .46
		enemy.impact = -dir*30
		game.burst(enemy.core()+enemy.impact,Color("fffab4"),10,110)
		if not enemy.exposed and enemy.hp>0 and enemy.hp*2<=enemy.max_hp:
			enemy.exposed = true
			enemy.warning = false
			enemy.cooldown = 2.8
			enemy.velocity = Vector2.ZERO
			game.sound.play("warden_split",enemy.core(),0)
			game.burst(enemy.core(),Color("ff6852"),44,170)
			game.note(tr(world.trial.warning),2.4)
	else:
		game.sound.play(("ray_" if enemy.flying else "shell_") + ("fall" if enemy.hp<=0 else "wound"),enemy.core())
		enemy.velocity = dir*168
		game.burst(enemy.core(),hue,4,55)
	enemy.flash = .13
	if enemy.hp>0:
		return
	if enemy.warden:
		game.warden = null
		game.foes.erase(enemy)
		game.burst(enemy.core(),Color("ffb85e"),46,120)
		enemy.queue_free()
		game.drop_prize(enemy.core())
		return
	if enemy.index==-3:
		game.foes.erase(enemy)
		enemy.queue_free()
		return
	if enemy.rain_only:
		game.rain_foe = null
	else:
		world.defeated[enemy.index] = true
	game.burst(enemy.core(),Color("ff8661"),15,78)
	game.foes.erase(enemy)
	var item: int
	match enemy.species:
		Foe.WALKER: item = Inventory.CARAPACE
		Foe.GLIDER: item = Inventory.FEELER
		Foe.EEL: item = Inventory.ELECTROCYTE
		Foe.RAM,Foe.DRONE: item = Inventory.COIL
		Foe.MOTH,Foe.SCRIBE: item = Inventory.SIGIL
		_: return
	var amount := 3 if enemy.rain_only else 1+floori(enemy.depth_rank/2.0)
	bag.counts[11] += 1
	bag.counts[item] += amount
	game.note(tr("FOE_LOOT").format({"item":tr(Inventory.NAMES[item]),"amount":amount}))
	enemy.queue_free()

func _impact(s: Dictionary, victim: Foe, candidates: Array[Foe]) -> void:
	var gun: Dictionary = Inventory.GUNS[s.id]
	var pos: Vector2 = s.pos
	if gun.flags & Inventory.ECHO:
		game.shots.append({"id":s.id,"pos":pos,"life":.42,"echo":true})
	if not victim or not (gun.flags & Inventory.CHAIN):
		return
	# Each link is a separate line of sight. Never bounce back to the first victim.
	var struck := [victim]
	for hop in 2:
		var nearest: Foe
		var distance := 128.0
		for target in candidates:
			if target.hp<=0 or target in struck:
				continue
			var d := pos.distance_to(target.core())
			if d<distance and _trace(pos,pos.direction_to(target.core()),d,0).is_equal_approx(target.core()):
				distance = d
				nearest = target
		if not nearest:
			break
		var end := nearest.core()
		struck.append(nearest)
		game.shots.append({"id":s.id,"from":pos,"pos":end,"life":.16,"arc":true})
		_hit(nearest,pos.direction_to(end),roundi(gun.damage*(.8 if not hop else .55)),gun.hue)
		pos = end

func _detonate(s: Dictionary, candidates: Array[Foe]) -> void:
	var gun: Dictionary = Inventory.GUNS[s.id]
	var at: Vector2 = s.pos
	for target in candidates:
		var d := at.distance_to(target.core())
		var dir := at.direction_to(target.core())
		if target.hp>0 and d<64 and _trace(at,dir,d,gun.flags & Inventory.PHASE).is_equal_approx(target.core()):
			_hit(target,dir,gun.damage,gun.hue)
	game.sound.play("shard",at,-6,1.4)
	game.burst(at,gun.hue,21,126)

func bullets(dt: float) -> void:
	if game.shots.is_empty():
		return
	# Pellets from one volley share the same shortlist. Skip killed targets immediately.
	var candidates := _hostiles(pilot.core(),1250)
	for i in range(game.shots.size()-1,-1,-1):
		var s: Dictionary = game.shots[i]
		var gun: Dictionary = Inventory.GUNS[s.id]
		if s.has("echo"):
			if s.life<=dt:
				_detonate(s,candidates)
		elif not s.has("arc") and not (gun.flags & Inventory.LASER):
			if gun.flags & Inventory.SEEK and (gun.pellets==1 or float(gun.reach)/gun.speed-s.life>=.12):
				_steer(s,candidates,dt)
			var start: Vector2 = s.pos
			var length: float = minf(s.life,dt)*gun.speed
			var end := _trace(start,s.dir,length,gun.flags & Inventory.PHASE)
			var victim: Foe
			for foe in candidates:
				if _contact(foe,start,end) and (not victim or start.distance_squared_to(foe.core())<start.distance_squared_to(victim.core())):
					victim = foe
			s.pos = end
			if victim:
				s.pos = Geometry2D.get_closest_point_to_segment(victim.core(),start,end)
				_hit(victim,s.dir,gun.damage,gun.hue)
				s.life = 0
			elif start.distance_to(end)<length-.01:
				var p := Planet.cell(end+s.dir*.1)
				game.sound.terrain("hit",world.at(p.x,p.y),end,-9)
				s.pos = end-s.dir*.1
				s.life = 0
			if s.life<=dt:
				_impact(s,victim,candidates)
				game.burst(s.pos,gun.hue,6,55)
		s.life -= dt
		if s.life<=0:
			game.shots.remove_at(i)
