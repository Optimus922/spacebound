extends Node2D

const Planet = preload("res://scripts/planet.gd")
const Pilot = preload("res://scripts/pilot.gd")
const Foe = preload("res://scripts/foe.gd")
const T = Planet.T
const SKY = preload("res://art/sky.png")
const PLANET = preload("res://art/planet.png")
const MOON = preload("res://art/moon.png")
const CLOUDS = preload("res://art/clouds.png")
const ISLAND = preload("res://art/skerry.png")
const RIDGES = [preload("res://art/ridge0.png"), preload("res://art/ridge1.png"),
		preload("res://art/ridge2.png"), preload("res://art/ridge3.png")]
const TREES = [preload("res://art/tree0.png"), preload("res://art/tree1.png"),
		preload("res://art/tree2.png"), preload("res://art/tree3.png"),
		preload("res://art/tree4.png"), preload("res://art/tree5.png")]
const LANDER = preload("res://art/lander.png")
const RELAY = preload("res://art/relay.png")
const RELAY_ON = preload("res://art/relay_on.png")
const VAULT = preload("res://art/vault.png")
const CHEST = preload("res://art/chest.png")
const CHEST_OPEN = preload("res://art/chest_open.png")
const TILES = preload("res://art/tiles.png")
const TUFTS = preload("res://art/tufts.png")
const GRASS = preload("res://art/grass.png")
const ITEMS = preload("res://art/items.png")
const LIGHT = preload("res://art/light.png")
const SUIT = preload("res://art/pilot.png")
const BOT = preload("res://art/drone.png")
const WALKER = preload("res://art/shell.png")
const GLIDER = preload("res://art/ray.png")
const INK = Color("13132a")
const CYAN = Color("76fff1")
const GOLD = Color("ffbf48")
const POLAR = preload("res://art/polar_sky.png")
const RINGS = preload("res://art/saturn.png")
const ICE = [preload("res://art/ice_range0.png"), preload("res://art/ice_range1.png"),
	preload("res://art/ice_range2.png")]
const RIME = preload("res://art/rime.png")
const GEODE = preload("res://art/geode.png")
const FORK = preload("res://art/fork.png")

var game
var planet: Planet
var pilot: Pilot
var cam := Vector2.ZERO
var focus := Vector2.ZERO
var drone := Vector2.ZERO
var shake := 0.0
var clock := 0.0
var night := 0.0
var horizon := 0.0
var first_x: int
var first_y: int
var last_x: int
var last_y: int
var darkness := ShaderMaterial.new()
var lamps := PackedVector2Array()

func _ready() -> void:
	var veil := ColorRect.new()
	veil.size = Vector2(640, 360)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	darkness.shader = preload("res://scripts/darkness.gdshader")
	veil.material = darkness
	add_child(veil)
	lamps.resize(32)

func bind(root) -> void:
	game = root
	planet = game.planet
	pilot = game.pilot
	snap()

func snap() -> void:
	focus = pilot.position - Vector2(320, 219)
	drone = pilot.position - Vector2(33, 54)
	tick(0)

func tick(dt: float) -> void:
	clock = game.elapsed
	var target := pilot.position - Vector2(320, 219)
	focus.x = lerpf(focus.x, target.x, 1 - exp(-10.0 * dt))
	focus.y = lerpf(focus.y, target.y, 1 - exp(-6.8 * dt))
	focus = focus.clamp(Vector2.ZERO, Vector2(Planet.W * T - 640, Planet.H * T - 360))
	shake = maxf(0, shake - 24 * dt)
	cam = focus.round()
	if game.shaking and shake > 0:
		cam += (Vector2(sin(clock * 300), cos(clock * 233)) * shake).round()
	drone = drone.lerp(pilot.position - Vector2(34 * pilot.facing, 54), 1 - exp(-4.7 * dt))
	first_x = maxi(0, floori(cam.x / T) - 1)
	last_x = mini(Planet.W, first_x + 44)
	first_y = maxi(0, floori(cam.y / T) - 1)
	last_y = mini(Planet.H, first_y + 26)
	var hour: float = game.hour()
	night = 1.0 - smoothstep(4.0, 6.5, hour) + smoothstep(17.0, 20.5, hour)
	horizon = Planet.SEA * T - cam.y
	var count := 0
	for p in [Planet.LANDER - Vector2(0, 35), Planet.BEACON - Vector2(0, 50)]:
		lamps[count] = p - cam
		count += 1
	for v in planet.vaults:
		var p := Planet.center(v) - cam - Vector2(0,56)
		if Rect2(-160,-160,960,680).has_point(p):
			lamps[count] = p
			count += 1
	for y in range(first_y, last_y):
		for x in range(first_x, last_x):
			if count < 32 and planet.at(x, y) == Planet.LAMP:
				lamps[count] = Planet.center(Vector2i(x, y)) - cam
				count += 1
	darkness.set_shader_parameter("night", night)
	darkness.set_shader_parameter("pilot", pilot.core() - cam)
	darkness.set_shader_parameter("horizon", horizon)
	darkness.set_shader_parameter("lamp_count", count)
	darkness.set_shader_parameter("lamps", lamps)
	queue_redraw()

func _glow(p: Vector2, radius: float, color: Color, alpha: float) -> void:
	draw_texture_rect(LIGHT, Rect2(p-Vector2.ONE*radius,Vector2.ONE*radius*2),false,Color(color, alpha))

func _sprite(tex: Texture2D, p: Vector2, size: Vector2, index: int, dir := 1, tint := Color.WHITE) -> void:
	draw_set_transform(p.round(), 0, Vector2(dir, 1))
	draw_texture_rect_region(tex, Rect2(-size.x / 2, -size.y, size.x, size.y),
			Rect2(size.x * index, 0, size.x, size.y), tint)
	draw_set_transform(Vector2.ZERO)

func _tiled(tex: Texture2D, shift: float, y: float, color: Color) -> void:
	var width := tex.get_width()
	var x := -posmod(roundi(shift), width)
	draw_texture(tex, Vector2(x, y), color)
	if x + width < 640:
		draw_texture(tex, Vector2(x + width, y), color)

func _sky() -> void:
	var travel := cam.x - Planet.ORIGIN.x + 320
	var dy := horizon - 219
	var tint := Color.WHITE.lerp(Color("374589"), night)
	if planet.frost:
		draw_texture(POLAR,Vector2.ZERO,Color.WHITE.lerp(Color("adb4ed"),night))
		draw_texture(RINGS,Vector2(roundf(210-travel*.036),-20+roundf(dy*.038)))
		for i in 3:
			var parallax: float = [.14,.28,.55][i]
			_tiled(ICE[i],travel*parallax + 157*i,roundf(dy*parallax-7*i),Color.WHITE.lerp(Color("939bee"),night))
		return
	draw_texture(SKY, Vector2.ZERO, tint)
	draw_texture(PLANET, Vector2(roundf(125 - travel * .025), -12 + roundf(dy * .04)),
			Color.WHITE.lerp(Color("86bafa"), night))
	draw_texture(MOON, Vector2(roundf(421 - travel * .045), 60 + roundf(dy * .07)), tint)
	_tiled(CLOUDS, travel * .105 + clock * 1.7, roundf(dy * .15), tint)
	for i in 4:
		var depth: float = [.18, .29, .46, .68][i]
		if i == 1:
			var px := posmod(374 - roundi(travel * .21), 790) - 12
			draw_texture(ISLAND, Vector2(px, roundf(88 + dy * .19 + sin(clock * .55) * 2)), tint)
			draw_texture_rect(ISLAND, Rect2(posmod(px + 281, 790) - 76, 92 + roundf(dy * .19), 43, 40), false, tint)
		_tiled(RIDGES[i], travel * depth + i * 80, roundf(dy * depth), tint)
	if horizon > 0:
		for i in 7:
			var u := fposmod(545 - clock * (10 + i * .8) - travel * .25 + i * 8, 773) - 56
			var v := roundf(90 + sin(i * 23) * 6 + sin(clock + i) * 2 + dy * .19)
			var wing := 1 if sin(clock * 6 + i * 4) > 0 else -1
			var p := Vector2(roundf(u), v)
			draw_line(p, p + Vector2(-2, wing), Color("514b81"))
			draw_line(p, p + Vector2(2, wing), Color("514b81"))

func _tile(x: int, y: int, id: int, p: Vector2, tint: Color) -> void:
	var k := posmod(x * 31 + y * 13 + x * y * 7 + x * x, 12)
	draw_texture_rect_region(TILES, Rect2(p, Vector2(16,16)), Rect2(k*T,(id-1)*T,T,T),tint)

func _caves() -> void:
	for x in range(first_x, last_x):
		for y in range(maxi(first_y, planet.surface[x] + 1), last_y):
			var id := planet.at(x, y)
			if id != Planet.AIR and id != Planet.LAMP:
				continue
			var p := Vector2(x * T, y * T) - cam
			_tile(x + 8, y, 6, p, Color("767399"))
			if planet.solid(x, y-1):
				draw_rect(Rect2(p,Vector2(16,5)), Color(0,0,.04,.34))
			if planet.solid(x-1, y):
				draw_rect(Rect2(p,Vector2(3,16)), Color(0,0,.04,.25))

func _plants() -> void:
	if planet.frost:
		for x in range(first_x,last_x):
			var y := planet.surface[x]
			if abs(x-Planet.HOME)<14 or planet.at(x,y)!=Planet.EARTH or planet.solid(x,y-1):
				continue
			var k := posmod(x*37+x*x*3,41)
			var h := 111 if abs(x-Planet.HOME)==16 else 26+k*2 if k>32 else 6+k%9
			var foot := Vector2(x*T+8,y*T)-cam
			draw_texture_rect(GEODE,Rect2(foot.x-roundf(h*.43),foot.y-h,roundf(h*.86),h),false)
			if h>48:
				_glow(foot-Vector2(0,h*.63),h*.6,CYAN,.21+.09*sin(clock*2+x))
		return
	for x: int in planet.trees:
		if x < first_x - 7 or x > last_x + 7:
			continue
		var p := Vector2(x*T+8, planet.surface[x]*T) - cam
		var idx: int = planet.trees[x]
		var scale_factor := 1.0 if abs(x - Planet.HOME) == 15 else .63 + posmod(x*31, 40) * .01
		var size := roundf(192 * scale_factor)
		if x < Planet.HOME:
			size = -size
		draw_texture_rect(TREES[idx], Rect2(p.x-absf(size)*.5,p.y-absf(size),size,absf(size)), false)
	for x in range(first_x, last_x):
		var y := planet.surface[x]
		if planet.at(x, y) == Planet.AIR or planet.solid(x, y-1):
			continue
		var p := Vector2(x*T+8, y*T) - cam
		var index := posmod(x*7 + x*x*5 + 1, 12)
		if planet.herbs.has(x):
			index = 12 + x % 4
		elif abs(x-Planet.HOME) < 3 or (x % 4 == 0 and not planet.trees.has(x)):
			index = x % 4
		_sprite(TUFTS, p, Vector2(32,32), index)

func _walls() -> void:
	for y in range(first_y,last_y):
		for x in range(first_x,last_x):
			var id := planet.wall(x,y)
			if id == 0:
				continue
			var p := Vector2(x*T,y*T) - cam
			_tile(x,y,id,p,Color("99a6ba",.58) if id==Planet.GLASS else Color("858496"))
			if planet.solid(x,y-1):
				draw_rect(Rect2(p,Vector2(16,5)),Color(INK,.4))

func _stations() -> void:
	var ship := Planet.LANDER - cam
	if ship.x > -80 and ship.x < 720 and ship.y > 0:
		draw_texture(LANDER, ship - Vector2(68,88))
		_glow(ship - Vector2(17,85), 12, Color("ff6241"), .46 + .4 * sin(clock * 5))
		_glow(ship - Vector2(4,47), 17, GOLD, .32)
		_glow(ship - Vector2(64,40), 14, CYAN, .4)
	var b := Planet.BEACON - cam
	if not planet.frost and b.x > -50 and b.x < 690 and b.y > 0:
		if game.repaired:
			var p := b - Vector2(0, 76)
			draw_rect(Rect2(p.x - 6, 0, 12, p.y), Color(.2,1,1,.13))
			draw_rect(Rect2(p.x - 1, 0, 2, p.y), Color(.68,1,1,.85))
			draw_texture(RELAY_ON,b - Vector2(34,96))
			_glow(p, 51, CYAN, .54)
			draw_arc(p, fmod(clock*15, 44), 0, TAU, 36, Color(CYAN, .5 - fmod(clock*15,44)/88))
		else:
			draw_texture(RELAY,b-Vector2(34,96))
			var y := roundf(85 + sin(clock * 3) * 2)
			var p := b - Vector2(0,y)
			draw_colored_polygon(PackedVector2Array([p+Vector2.UP*9,p+Vector2.RIGHT*7,
				p+Vector2.DOWN*9,p+Vector2.LEFT*7]),INK)
			draw_line(p-Vector2(0,4),p+Vector2(0,1),GOLD,2)
			draw_rect(Rect2(p.x-1,p.y+3,2,2),GOLD)
			_glow(p, 22, GOLD, .31)
	for i in planet.vaults.size():
		var box := Planet.center(planet.vaults[i]) - cam - Vector2(0,8)
		if box.x < -90 or box.x > 730 or box.y < 0 or box.y > 457:
			continue
		if planet.frost:
			var lit: bool = planet.opened[i]
			var hue := CYAN if lit else GOLD
			var orb := box-Vector2(0,52)
			draw_texture(FORK,box-Vector2(41,96))
			_glow(orb,44,hue,.32+.13*sin(clock*4))
			if lit:
				draw_circle(orb,8,CYAN)
				draw_circle(orb,4,Color.WHITE)
			for j in 2:
				var radius := fposmod(clock*16+j*20,40)
				draw_arc(orb,15+radius,0,TAU,48,Color(hue,.65*(1-radius/40)))
			for j in i+1:
				draw_rect(Rect2(orb.x-i*5+j*10-2,orb.y-39,5,5),hue)
			continue
		draw_texture(VAULT,box-Vector2(88,96))
		draw_texture(CHEST_OPEN if planet.opened[i] else CHEST,box-Vector2(24,32))
		for dx in [-66,0,66]:
			_glow(box+Vector2(dx,-49),37,CYAN,.23+.12*sin(clock*3))
		if not planet.opened[i]:
			_glow(box-Vector2(0,18), 50, GOLD, .36)

func _terrain() -> void:
	for y in range(first_y, last_y):
		for x in range(first_x, last_x):
			var id := planet.at(x,y)
			if id == Planet.AIR:
				continue
			var p := Vector2(x*T,y*T) - cam
			if id == Planet.LAMP:
				draw_texture_rect_region(ITEMS,Rect2(p.x-1,p.y-1,18,18),Rect2(120,0,24,24))
				_glow(p+Vector2(8,8),44,CYAN,.45)
				continue
			if id == Planet.PAD:
				draw_texture_rect_region(ITEMS,Rect2(p.x-2,p.y-10,20,29),Rect2(168,0,24,24))
				continue
			var depth := clampf((y - planet.surface[x]) * .042, 0, .46)
			var tint := Color.WHITE.lerp(Color("666299"),depth)
			if id in [Planet.COPPER,Planet.CRYSTAL] or id >= Planet.ALLOY:
				tint = Color.WHITE
			if planet.frost and id in [Planet.EARTH,Planet.ROCK,Planet.BASALT]:
				_tile(x,y,Planet.ROCK if id==Planet.EARTH else id,p,Color(.63,1.06,1.32)*tint)
			else:
				_tile(x,y,id,p,tint)
			if id == Planet.CRYSTAL:
				_glow(p + Vector2(8,8), 22, CYAN, .26 + sin(clock * 3 + x) * .09)
			if planet.at(x,y-1) in [Planet.AIR,Planet.LAMP]:
				if id == Planet.EARTH and planet.frost:
					draw_texture_rect_region(RIME,Rect2(p,Vector2(16,16)),Rect2((x*7%12)*16,0,16,16))
				elif id == Planet.EARTH and y <= planet.surface[x]+1:
					draw_texture_rect_region(GRASS,Rect2(p.x,p.y-8,16,24),Rect2((x*7%16)*16,0,16,24))
				else:
					draw_rect(Rect2(p.x,p.y,16,1), Color("bbaaac",.47))
			if not planet.solid(x-1,y):
				draw_rect(Rect2(p.x,p.y,2,16),Color(.14,.1,.21,.55))
			if not planet.solid(x,y+1):
				draw_rect(Rect2(p.x,p.y+14,16,2),Color(.04,.03,.12,.62))

func _actors() -> void:
	for foe: Foe in game.foes:
		var p := foe.position - cam
		if not Rect2(-36,-36,712,440).has_point(p):
			continue
		var tint := Color(2.9, 2.9, 2.9) if foe.flash > 0 else Color.WHITE
		if foe.flying:
			_sprite(GLIDER, p+Vector2(0,6), Vector2(42,34), int(clock*10)%6, foe.facing, tint)
		else:
			_sprite(WALKER, p, Vector2(36,28), int(clock*5)%4 if foe.is_on_floor() else 2, foe.facing, tint)
		if foe.hp < (42 if foe.flying else 65):
			draw_rect(Rect2(p.x - 12, p.y - 32, 24, 3),INK)
			draw_rect(Rect2(p.x - 11, p.y - 31, 22 * foe.hp / (42.0 if foe.flying else 65.0), 1),Color("ff6160"))
	var pos := (pilot.position - cam).round()
	var color := Color.WHITE
	if pilot.hurt_time > 0 and int(clock*14) % 2 == 0:
		color = Color(1.7, .54, .63)
	if pilot.is_on_floor():
		draw_rect(Rect2(pos.x-14,pos.y-1,28,3),Color(.08,.05,.19,.48))
	if pilot.thrust:
		_glow(pos - Vector2(10*pilot.facing,4), 29, CYAN, .71)
		draw_rect(Rect2(pos.x-10*pilot.facing-2, pos.y-10, 4, 22+sin(clock*54)*5),CYAN)
	_sprite(SUIT,pos,Vector2(40,40),pilot.frame(clock),pilot.facing,color)
	var bot := (drone - cam + Vector2(0, sin(clock * 3.7) * 3)).round()
	_glow(bot - Vector2(0,8), 20, CYAN, .22)
	_sprite(BOT,bot,Vector2(22,18),int(clock*8)%2,pilot.facing)
	if game.slot == 1 or game.beam:
		var muzzle := pilot.core() - cam + Vector2(7*pilot.facing,1)
		var aim: Vector2 = game.pointer - muzzle
		var flip := -1 if aim.x < 0 else 1
		draw_set_transform(muzzle, aim.angle() + PI*.25*flip, Vector2(1,flip))
		draw_texture_rect_region(ITEMS,Rect2(-5,-19,24,24),Rect2(24 if game.slot==1 else 0,0,24,24))
		draw_set_transform(Vector2.ZERO)
		if game.beam:
			draw_line(bot-Vector2(0,9), game.beam_end-cam,Color(.12,.94,1,.28),4)
			draw_line(bot-Vector2(0,9), game.beam_end-cam,CYAN,1)
			_glow(game.beam_end-cam,24,CYAN,.67)
	for shot in game.shots:
		var at: Vector2 = shot.pos - cam
		var end: Vector2 = at - shot.dir * 14
		draw_line(end,at,Color("1697eb"),4)
		draw_line(end,at,CYAN,2)
		_glow(at,16,CYAN,.6)

func _particles() -> void:
	if horizon > 0 and not planet.frost:
		for i in 46:
			var x := fposmod(136*i + sin(i*83)*48 + (5 + i%9)*clock - cam.x*.85, 680) - 20
			var y := fposmod(271*i + cos(clock*1.7+i)*6 - clock*(4+i%3),172)
			var pos := Vector2(roundf(x), roundf(horizon - y))
			var c := GOLD if i % 3 else CYAN
			draw_rect(Rect2(pos,Vector2(2,1)),Color(c,.58 + sin(clock*3+i)*.38))
			if i % 4 == 0:
				_glow(pos,7,c,.28)
	for part in game.dust:
		var pos: Vector2 = part.pos - cam
		draw_rect(Rect2(pos.round(),Vector2.ONE*part.size),Color(part.color, minf(1,part.life*5)))

func _weather() -> void:
	var force: float = game.storm()
	var icy := planet.frost
	if horizon < -90 or (not icy and force < .01):
		return
	var roofs := PackedInt32Array()
	for x in range(first_x,last_x):
		var roof := planet.roof(x,last_y)
		roofs.append(360 if roof == -1 else int(roof*T-cam.y))
	var shade := Color("a7edf6" if icy else "203663",force*(.09 if icy else .26))
	for i in roofs.size():
		if roofs[i] > 0:
			var x := (first_x+i)*T-cam.x
			draw_rect(Rect2(x,0,T,roofs[i]),shade)
			if game.sound.flash > 0:
				draw_rect(Rect2(x,0,T,roofs[i]),Color(.84,.92,1,.21*game.sound.flash))
	var gust := 12.0*sin(clock*.9)
	for i in int(force*258)+(55 if icy else 0):
		var speed := 34+i%43 if icy else 293+i%131
		var drift := clock*(44+i%28)+gust if icy else clock*97
		var x := roundf(fposmod(i*97.8+sin(i*37.0)*57-cam.x-drift,658)-9)
		var y := roundf(fposmod(i*189.2-cam.y+clock*speed,376)-8)
		var col := floori((x+cam.x)/T)-first_x
		if col<0 or col>=roofs.size() or y >= roofs[col]:
			continue
		if icy:
			draw_rect(Rect2(x,y,1+i%3,1+i%2),Color(.88,1,1,.51+.26*sin(i+clock)))
		else:
			draw_line(Vector2(x+3,y-10),Vector2(x,y),Color(.73,.89,1,.28+.07*(i%5)))
			if roofs[col]-y <= 6:
				draw_rect(Rect2(x-2,roofs[col]-2,5,1),Color(.7,.94,1,.7))

func _draw() -> void:
	if not planet:
		return
	if horizon > -92:
		_sky()
	else:
		draw_rect(Rect2(0,0,640,360),Color("0b0c21"))
	_caves()
	_plants()
	_stations()
	_walls()
	_terrain()
	_weather()
	_actors()
	_particles()
