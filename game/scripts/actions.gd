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
var last_tile := Vector2i.ZERO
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

func hint(text: String) -> void:
	if note_delay <= 0 or text != last_note:
		game.note(text)
		last_note = text
		note_delay = .85

func select(slot: int) -> void:
	game.slot = posmod(slot, 10)
	game.sound.play("switch",Vector2.INF,-14)
	if Inventory.TILES[game.slot] > 0:
		last_build = game.slot
	progress = 0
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
	if tile != last_tile or not left:
		progress = 0.0
	last_tile = tile
	var slot: int = game.slot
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
		hint("超出作业范围")
	elif right or Inventory.TILES[slot] > 0:
		build(slot if Inventory.TILES[slot] > 0 else last_build)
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
	game.note("赤杉木 +9   焰果 +1")
	game.view.shake = 3

func mine(dt: float) -> void:
	var x := tile.x
	var y := tile.y
	var id := world.wall(x,y) if background else world.at(x,y)
	if id == Planet.AIR and tree < 0:
		return
	if id == Planet.BEDROCK or world.protected(x,y):
		hint("基地结构受保护" if id != Planet.BEDROCK else "不可采掘的基岩")
		return
	var hardness: float = .60 if tree >= 0 else Planet.HARDNESS[id]
	game.beam = true
	game.beam_end = Planet.center(tile)
	progress += dt / hardness
	var tint := Color("f09855") if tree >= 0 else Color(COLORS[id])
	if randf() < .35:
		game.burst(game.beam_end,tint,1,35)
	if progress < 1.0:
		return
	progress = 0
	game.beam = false
	if tree >= 0:
		fell(tree)
		return
	if not background and world.trees.has(x) and world.surface[x] == y:
		fell(x)
	if not background and world.herbs.has(x) and world.surface[x] == y:
		world.herbs.erase(x)
		bag.counts[14] += 1
	var drop: int = Planet.DROPS[id]
	bag.counts[drop] += 1
	if background:
		world.walls[y*Planet.W+x] = 0
	else:
		world.write(x,y,Planet.AIR)
		game.ground.refresh(y)
	game.burst(game.beam_end,tint,10,72)
	game.sound.terrain("break",id,game.beam_end)
	game.view.shake = 1.3
	if id in [Planet.COPPER,Planet.CRYSTAL]:
		game.note(Inventory.NAMES[drop] + " +1    /    " + str(bag.counts[drop]))

func build(slot: int) -> void:
	var x := tile.x
	var y := tile.y
	if bag.counts[slot] < 1:
		hint(Inventory.NAMES[slot] + " 不足")
		return
	if world.protected(x,y) or tree >= 0:
		return
	var id: int = Inventory.TILES[slot]
	if background:
		if id in [Planet.LAMP,Planet.PAD]:
			hint("该装置仅限前景")
			return
		if world.wall(x,y) or world.solid(x,y):
			return
		if not world.anchored(x,y):
			hint("需要相邻的墙面或地基")
			return
		world.walls[y*Planet.W+x] = id
		game.sound.terrain("lay",id,Planet.center(tile))
		bag.counts[slot] -= 1
		game.burst(Planet.center(tile),Color(COLORS[id]),4,36)
		cooldown = .1
		return
	if world.at(x,y) != Planet.AIR:
		return
	var rect := Rect2(Vector2(tile*16), Vector2(16,16))
	if rect.intersects(pilot.bounds()) and id != Planet.LAMP:
		return
	if not world.touches(x,y) and not world.wall(x,y) and id != Planet.LAMP:
		hint("需要连接相邻的方块")
		return
	if id != Planet.LAMP:
		for enemy: Foe in game.foes:
			if rect.grow(10).has_point(enemy.core()):
				return
	world.write(x,y,id)
	game.sound.terrain("lay",id,Planet.center(tile))
	bag.counts[slot] -= 1
	game.ground.refresh(y)
	game.burst(Planet.center(tile), Color(COLORS[id]), 5, 50)
	cooldown = .13

func heal() -> void:
	if pilot.hp >= 100:
		hint("生命已满")
	elif bag.counts[6] < 1:
		hint("没有急救包")
	else:
		bag.counts[6] -= 1
		pilot.hp = mini(100,pilot.hp+40)
		game.burst(pilot.core(),Color("78ffc9"),15,64)
		game.note("已使用急救包")
		game.sound.play("heal")

func shoot(aim: Vector2) -> void:
	if not pilot.spend(4 if game.harmonic() else 7):
		hint("能量不足")
		return
	var dir := pilot.core().direction_to(aim)
	if dir.is_zero_approx():
		dir = Vector2(pilot.facing,0)
	pilot.facing = 1 if dir.x > 0 else -1
	game.shots.append({"pos":pilot.core()+dir*9,"dir":dir,"life":.83})
	game.sound.play("ion",Vector2.INF,-6,game.sound.rng.randf_range(.96,1.04))
	game.burst(pilot.core()+dir*18,Color("79fbff"),3,35)
	game.view.shake = 1.6
	cooldown = .17

func bullets(dt: float) -> void:
	for i in range(game.shots.size()-1,-1,-1):
		var s: Dictionary = game.shots[i]
		s.pos += s.dir * dt * 485
		s.life -= dt
		var p := Planet.cell(s.pos)
		if world.solid(p.x,p.y):
			game.sound.terrain("hit",world.at(p.x,p.y),s.pos,-9)
			s.life = 0
		else:
			for enemy: Foe in game.foes:
				if enemy.core().distance_squared_to(s.pos) < 16*16:
					enemy.hp -= 23
					game.sound.play(("ray_" if enemy.flying else "shell_") +
						("fall" if enemy.hp <= 0 else "wound"),enemy.core())
					enemy.velocity = s.dir * 168
					enemy.flash = .13
					s.life = 0
					if enemy.hp <= 0:
						world.defeated[enemy.index] = true
						game.burst(enemy.core(),Color("ff8661"),15,78)
						game.foes.erase(enemy)
						enemy.queue_free()
						bag.counts[11] += 1
						game.note("潮晶 +1")
					break
		if s.life <= 0:
			game.burst(s.pos,Color("59eafa"),6,55)
			game.shots.remove_at(i)
