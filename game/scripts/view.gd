extends Node2D

const Planet = preload("res://scripts/planet.gd")
const Pilot = preload("res://scripts/pilot.gd")
const Foe = preload("res://scripts/foe.gd")
const Biomes = preload("res://scripts/biomes.gd")
const T = Planet.T
const VIEW_WIDTH := 1280
const VIEW_HEIGHT := 720
const VIEW_SIZE := Vector2(VIEW_WIDTH,VIEW_HEIGHT)
const VIEW_FOCUS := Vector2(640, 360)
const RIDGE_OFFSET := VIEW_FOCUS.y - 219.0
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
const MINERALS = preload("res://art/minerals.png")
const HEARTS = preload("res://art/hearts.png")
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
const CAVE_SHADE = Color("767399")
const CAVE_TOP_SHADOW = Color(0,0,.04,.34)
const CAVE_SIDE_SHADOW = Color(0,0,.04,.25)
const TERRAIN_SHADE = Color("666299")
const CYAN = Color("76fff1")
const GOLD = Color("ffbf48")
const POLAR = preload("res://art/polar_sky.png")
const RINGS = preload("res://art/saturn.png")
const ICE = [preload("res://art/ice_range0.png"), preload("res://art/ice_range1.png"),
	preload("res://art/ice_range2.png")]
const RIME = preload("res://art/rime.png")
const GEODE = preload("res://art/geode.png")
const FLORA = preload("res://art/biome_flora.png")
const LIPS = preload("res://art/biome_lips.png")
const FORK = preload("res://art/fork.png")
const SWIMMER = preload("res://art/swimmer.png")
const MARINE = preload("res://art/sea_life.png")
const DOMES = preload("res://art/sea_domes.png")
const SHELF = preload("res://art/sea_shelf.png")
const Inventory = preload("res://scripts/inventory.gd")
const GUNS = preload("res://art/sidearms.png")
const CASES = preload("res://art/caches.png")
const BAYS = preload("res://art/salvage_bays.png")
const APEX = preload("res://art/apex.png")
const FRONTIER_SKIES = [preload("res://art/kilnaxis_sky.png"), preload("res://art/vellora_sky.png")]
const FRONTIER_RANGES = [preload("res://art/kilnaxis_range.png"), preload("res://art/vellora_range.png")]
const FRONTIER_LIFE = preload("res://art/frontier_life.png")
const GARDEN = preload("res://art/reef_garden.png")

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
var redraw_pending := false
var first_x: int
var first_y: int
var last_x: int
var last_y: int
var darkness := ShaderMaterial.new()
var visible_caches: Array[Vector2i] = []
var lamps := PackedVector2Array()
var region_source: Planet
var region_kinds := PackedByteArray()
var region_layers := PackedByteArray()
var tile_base := PackedByteArray()
var tile_step := PackedByteArray()
var terrain_tints := _build_terrain_tints()

func _build_terrain_tints() -> PackedColorArray:
	var tints := PackedColorArray()
	for depth in 12:
		tints.append(Color.WHITE.lerp(TERRAIN_SHADE,minf(depth*.042,.46)))
	return tints

# Retain row commands for the flat underground backdrop. The water and
# all animated layers remain in the foreground, drawn in their usual order.
class CaveRow:
	var item := RenderingServer.canvas_item_create()
	var y := -1
	var left := 0
	var right := 0
	var cells := PackedByteArray()
	var above := PackedByteArray()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			RenderingServer.free_rid(item)

var cave_rows: Array[CaveRow] = []
var deep_back: ColorRect
# An independent item keeps sky commands out of the parent redraw and
# lets the cached cave rows sit between the sky and plants.
var sky_item := RenderingServer.canvas_item_create()

func _notification(what: int) -> void:
	if what==NOTIFICATION_PREDELETE:
		RenderingServer.free_rid(sky_item)

# One nearest-filtered texture for retained and live terrain commands. Copy
# imported pixels once, including alpha. Keep each source's clamped edge
# around it so scaling never samples a neighbouring sprite sheet.
const TILE_ORIGIN := Vector2(2,2)
const ATLAS_OFFSETS: Dictionary[Texture2D,Vector2] = {
	TILES: TILE_ORIGIN, MINERALS: Vector2(202,2), LIPS: Vector2(410,2),
	LIGHT: Vector2(552,2), RIME: Vector2(2,156), GRASS: Vector2(2,182),
	ITEMS: Vector2(2,264),
}
const WHITE_REGION := Rect2(705,10,8,8)
var terrain_atlas: ImageTexture
var atlas_rid: RID

func _build_atlas() -> ImageTexture:
	var page := Image.create(1024,512,false,Image.FORMAT_RGBA8)
	page.fill_rect(Rect2i(WHITE_REGION.grow(2)), Color.WHITE)
	for texture: Texture2D in ATLAS_OFFSETS:
		var src := texture.get_image()
		if src.get_format()!=Image.FORMAT_RGBA8:
			src.convert(Image.FORMAT_RGBA8)
		var size := src.get_size()
		var corner := Vector2i(ATLAS_OFFSETS[texture])
		for dx in [-1,0,1]:
			for dy in [-1,0,1]:
				var start := Vector2i(size.x-1 if dx>0 else 0,size.y-1 if dy>0 else 0)
				var extent := Vector2i(1 if dx else size.x,1 if dy else size.y)
				var to := corner+Vector2i(size.x if dx>0 else dx,size.y if dy>0 else dy)
				page.blit_rect(src,Rect2i(start,extent),to)
	return ImageTexture.create_from_image(page)

func _ready() -> void:
	terrain_atlas = _build_atlas()
	atlas_rid = terrain_atlas.get_rid()
	deep_back = ColorRect.new()
	deep_back.show_behind_parent = true
	deep_back.size = VIEW_SIZE
	deep_back.color = Color("0b0c21")
	deep_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deep_back.visible = false
	add_child(deep_back)
	RenderingServer.canvas_item_set_parent(sky_item,get_canvas_item())
	RenderingServer.canvas_item_set_draw_behind_parent(sky_item,true)
	terrain_layer = Node2D.new()
	foreground = Node2D.new()
	add_child(terrain_layer)
	add_child(foreground)
	foreground.draw.connect(_draw_foreground)
	var veil := ColorRect.new()
	veil.size = Vector2(VIEW_WIDTH, VIEW_HEIGHT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	darkness.shader = preload("res://scripts/darkness.gdshader")
	veil.material = darkness
	add_child(veil)
	RenderingServer.canvas_item_set_draw_index(sky_item,get_child_count()) # after deep_back, still behind self
	lamps.resize(32)

func bind(root) -> void:
	game = root
	planet = game.planet
	# Rebinding also covers an in-place restore of the same Planet.
	region_source = null
	_cache_regions()
	pilot = game.pilot
	snap()

func _cache_regions() -> void:
	if region_source == planet:
		return
	region_source = planet
	cave_rows.clear()
	terrain_rows.clear()
	region_kinds.clear()
	region_layers.clear()
	for region in planet.biomes.regions:
		region_kinds.append(region.kind)
		region_layers.append(region.layer)
	tile_base.resize(planet.cols+8)
	tile_step.resize(planet.cols+8)
	for x in tile_base.size():
		tile_base[x] = posmod(x*31+x*x,12)
		tile_step[x] = posmod(13+7*x,12)

func snap() -> void:
	focus = pilot.position - VIEW_FOCUS
	drone = pilot.position - Vector2(33, 54)
	tick(0)

func tick(dt: float) -> void:
	if region_source != planet:
		_cache_regions()
	clock = game.elapsed
	var target := pilot.position - VIEW_FOCUS
	focus.x = lerpf(focus.x, target.x, 1 - exp(-10.0 * dt))
	focus.y = lerpf(focus.y, target.y, 1 - exp(-6.8 * dt))
	focus = focus.clamp(Vector2.ZERO, Vector2(planet.cols * T - VIEW_WIDTH, planet.rows * T - VIEW_HEIGHT))
	shake = maxf(0, shake - 24 * dt)
	cam = focus.round()
	if game.shaking and shake > 0:
		cam += (Vector2(sin(clock * 300), cos(clock * 233)) * shake).round()
	drone = drone.lerp(pilot.position - Vector2(34 * pilot.facing, 54), 1 - exp(-4.7 * dt))
	first_x = maxi(0, floori(cam.x / T) - 1)
	last_x = mini(planet.cols, ceili((cam.x+VIEW_WIDTH)/T)+1)
	first_y = maxi(0, floori(cam.y / T) - 1)
	last_y = mini(planet.rows, ceili((cam.y+VIEW_HEIGHT)/T)+1)
	var hour: float = game.hour()
	night = 1.0 - smoothstep(4.0, 6.5, hour) + smoothstep(17.0, 20.5, hour)
	horizon = Planet.SEA * T - cam.y
	redraw_pending = true

func _process(_dt: float) -> void:
	# Godot can flush queue_redraw after EACH catch-up tick. Keep camera
	# integration and aiming on physics time, submit only the final state.
	if redraw_pending:
		redraw_pending = false
		queue_redraw()

func _prepare_lights() -> void:
	var count := 0
	for p in [Planet.LANDER - Vector2(0, 35), Planet.BEACON - Vector2(0, 50)]:
		lamps[count] = p - cam
		count += 1
	for v in planet.vaults:
		var p := Planet.center(v) - cam - Vector2(0,56)
		if Rect2(-160,-160,VIEW_WIDTH+320,VIEW_HEIGHT+320).has_point(p):
			lamps[count] = p
			count += 1
	# The visible rectangle is clipped above. Read the packed rows directly
	# within it, keeping neighbour queries outside it bounds-checked.
	var cells := planet.cells
	var stride := planet.cols
	var crystals := PackedInt32Array()
	for y in range(first_y,last_y):
		var line := cells.slice(y*stride+first_x,y*stride+last_x)
		var pos := line.find(Planet.LAMP)
		while pos>=0 and count<32:
			lamps[count] = Planet.center(Vector2i(first_x+pos,y))-cam
			count += 1
			pos = line.find(Planet.LAMP,pos+1)
		if count>=32:
			break
		if planet.generation:
			pos = line.find(Planet.CRYSTAL)
			while pos>=0:
				var x := first_x+pos
				if not planet.solid(x,y-1) and y>planet.surface[x]+6:
					crystals.append(x*planet.rows+y)
				pos = line.find(Planet.CRYSTAL,pos+1)
	visible_caches.clear()
	for point: Vector2i in planet.caches:
		var p := Planet.center(point)-cam-Vector2(0,8)
		if Rect2(-74,-4,VIEW_WIDTH+148,VIEW_HEIGHT+104).has_point(p):
			visible_caches.append(point)
			if count<32 and not planet.caches[point].opened:
				lamps[count] = p-Vector2(0,24)
				count += 1
	# Reserve the first light slots for built lamps. Exposed seams give off a faint pulse.
	var glow_count := 0
	# Crystal slots are column-major, unlike lamp slots.
	crystals.sort()
	for key in crystals:
		if count>=32 or glow_count>=6:
			break
		lamps[count] = Planet.center(Vector2i(key/planet.rows,key%planet.rows))-cam
		count += 1
		glow_count += 1
	darkness.set_shader_parameter("night", night)
	darkness.set_shader_parameter("core_light",smoothstep(Planet.CORE_TOP-6,Planet.CORE_TOP+8,pilot.position.y/T))
	darkness.set_shader_parameter("pilot", pilot.core() - cam)
	var column := clampi(Planet.cell(pilot.position).x,0,Planet.W-1)
	var ground := planet.surface[column]*T-cam.y
	darkness.set_shader_parameter("horizon",ground if planet.generation else horizon)
	darkness.set_shader_parameter("lamp_count", count)
	darkness.set_shader_parameter("glow_count", glow_count)
	darkness.set_shader_parameter("lamps", lamps)
	terrain_layer.position = -cam

func _glow(p: Vector2, radius: float, color: Color, alpha: float) -> void:
	painter.draw_texture_rect(LIGHT, Rect2(p-Vector2.ONE*radius,Vector2.ONE*radius*2),false,Color(color, alpha))

func _sprite(tex: Texture2D, p: Vector2, size: Vector2, index: int, dir := 1, tint := Color.WHITE) -> void:
	painter.draw_set_transform(p.round(), 0, Vector2(dir, 1))
	painter.draw_texture_rect_region(tex, Rect2(-size.x / 2, -size.y, size.x, size.y),
			Rect2(size.x * index, 0, size.x, size.y), tint)
	painter.draw_set_transform(Vector2.ZERO)

func _tiled(tex: Texture2D, shift: float, y: float, color: Color, extend_ground := false) -> void:
	var width := tex.get_width()
	var bottom := y+tex.get_height()
	var item := get_canvas_item() if planet.ocean else sky_item
	var x := -posmod(roundi(shift), width)
	while x<VIEW_WIDTH:
		tex.draw(item,Vector2(x,y),color)
		if extend_ground and bottom<VIEW_HEIGHT:
			# Continue the painted base without stretching the skyline.
			tex.draw_rect_region(item,Rect2(x,bottom,width,VIEW_HEIGHT-bottom),Rect2(0,tex.get_height()-1,width,1),color)
		x += width

func _sky() -> void:
	var travel := cam.x - Planet.ORIGIN.x + VIEW_FOCUS.x
	var dy := horizon - VIEW_FOCUS.y
	var tint := Color.WHITE.lerp(Color("374589"), night)
	if planet.frontier:
		var id := int(planet.arcane)
		FRONTIER_SKIES[id].draw_rect(sky_item,Rect2(0,0,VIEW_WIDTH,VIEW_HEIGHT),false,tint)
		_tiled(FRONTIER_RANGES[id],travel*.32,RIDGE_OFFSET+roundf(dy*.23),tint,true)
		return
	if planet.frost:
		POLAR.draw_rect(sky_item,Rect2(0,0,VIEW_WIDTH,VIEW_HEIGHT),false,Color.WHITE.lerp(Color("adb4ed"),night))
		RINGS.draw(sky_item,Vector2(roundf(210-travel*.036),-20+roundf(dy*.038)))
		for i in 3:
			var parallax: float = [.14,.28,.55][i]
			_tiled(ICE[i],travel*parallax + 157*i,RIDGE_OFFSET+roundf(dy*parallax-7*i),Color.WHITE.lerp(Color("939bee"),night),true)
		return
	SKY.draw_rect(sky_item,Rect2(0,0,VIEW_WIDTH,VIEW_HEIGHT),false,tint)
	PLANET.draw(sky_item, Vector2(roundf(125 - travel * .025), -12 + roundf(dy * .04)),
			Color.WHITE.lerp(Color("86bafa"), night))
	MOON.draw(sky_item, Vector2(roundf(421 - travel * .045), 60 + roundf(dy * .07)), tint)
	_tiled(CLOUDS, travel * .105 + clock * 1.7, roundf(dy * .15), tint)
	for i in 4:
		var depth: float = [.18, .29, .46, .68][i]
		if i == 1:
			var px := posmod(374 - roundi(travel * .21), VIEW_WIDTH+150) - 12
			ISLAND.draw(sky_item, Vector2(px, roundf(88 + dy * .19 + sin(clock * .55) * 2)), tint)
			ISLAND.draw_rect(sky_item, Rect2(posmod(px + 281, VIEW_WIDTH+150) - 76, 92 + roundf(dy * .19), 43, 40), false, tint)
		_tiled(RIDGES[i], travel * depth + i * 80, RIDGE_OFFSET+roundf(dy * depth), tint,true)
	if horizon > 0:
		for i in 7:
			var u := fposmod(545 - clock * (10 + i * .8) - travel * .25 + i * 8, VIEW_WIDTH+133) - 56
			var v := roundf(90 + sin(i * 23) * 6 + sin(clock + i) * 2 + dy * .19)
			var wing := 1 if sin(clock * 6 + i * 4) > 0 else -1
			var p := Vector2(roundf(u), v)
			RenderingServer.canvas_item_add_line(sky_item,p, p + Vector2(-2, wing), Color("514b81"),-1,false)
			RenderingServer.canvas_item_add_line(sky_item,p, p + Vector2(2, wing), Color("514b81"),-1,false)

func _tile(x: int, y: int, id: int, p: Vector2, tint: Color) -> void:
	if id>=Planet.PACKED_ICE:
		tint *= Planet.BLOCK_COLORS[id-Planet.PACKED_ICE]*1.8
		tint.a /= 1.8
		id = Planet.ROCK
	var k := posmod(tile_base[x] + y*tile_step[x], 12)
	RenderingServer.canvas_item_add_texture_rect_region(terrain_item,Rect2(p,Vector2(T,T)),
			atlas_rid,Rect2(TILE_ORIGIN+Vector2(k*T,(id-1)*T),Vector2(T,T)),tint,false,true)

# A row samples only its cells and the top/left neighbours. Retain world-space
# commands while those bytes match. Ocean layers still draw directly on the world item.
func _draw_cave_row(item: RID, y: int, left: int, right: int, origin: Vector2) -> void:
	var cells := planet.cells
	var solids := Planet.solid_ids
	var stride := planet.cols
	var ids := planet.biomes.ids
	for x in range(left,right):
		var index := y*stride+x
		var id := cells[index]
		if (id!=Planet.AIR and id!=Planet.LAMP) or y<=planet.surface[x]:
			continue
		var p := Vector2(x*T,y*T)-origin
		var shade := CAVE_SHADE
		if planet.generation:
			var region_id := ids[index]
			if region_layers[region_id]>=2:
				shade = Biomes.ACCENT[region_kinds[region_id]]*.95
		var k := posmod(tile_base[x+8]+y*tile_step[x+8],12)
		RenderingServer.canvas_item_add_texture_rect_region(item,Rect2(p,Vector2(T,T)),
				atlas_rid,Rect2(TILE_ORIGIN+Vector2(k*T,5*T),Vector2(T,T)),shade,false,true)
		if y>0 and solids[cells[index-stride]]:
			_flat_region(item,Rect2(p,Vector2(T,5)),CAVE_TOP_SHADOW)
		if x==0 or solids[cells[index-1]]:
			_flat_region(item,Rect2(p,Vector2(3,T)),CAVE_SIDE_SHADOW)

func _caves() -> void:
	if planet.ocean:
		for y in range(first_y,last_y):
			_draw_cave_row(get_canvas_item(),y,first_x,last_x,cam)
		return
	# One fractional row and the two culling margins. A ring bounds memory.
	var cells := planet.cells
	var stride := planet.cols
	var offset := Transform2D(0,-cam)
	const ROWS := ceili(float(VIEW_HEIGHT)/T)+3
	if cave_rows.is_empty():
		for i in ROWS:
			var row := CaveRow.new()
			RenderingServer.canvas_item_set_parent(row.item,sky_item)
			cave_rows.append(row)
	for y in range(first_y,last_y):
		var row := cave_rows[y%ROWS]
		RenderingServer.canvas_item_set_transform(row.item,offset)
		var moved := row.y!=y or first_x<row.left or last_x>row.right
		if moved:
			# Stagger the guard band to avoid rebuilding every row at once.
			row.y = y
			row.left = maxi(0,first_x-4-y%8)
			row.right = mini(stride,last_x+11-y%8)
		var start := y*stride+row.left
		var end := y*stride+row.right
		var current := cells.slice(start-int(row.left>0),end)
		var above := cells.slice(start-stride,end-stride) if y>0 else PackedByteArray()
		if not moved and row.cells==current and row.above==above:
			continue
		row.cells = current
		row.above = above
		RenderingServer.canvas_item_clear(row.item)
		_draw_cave_row(row.item,y,row.left,row.right,Vector2.ZERO)
	for i in range(last_y,first_y+ROWS):
		var row := cave_rows[i%ROWS]
		if row.y>=0:
			RenderingServer.canvas_item_clear(row.item)
			row.y = -1

func _plants() -> void:
	if planet.frost:
		for x in range(first_x,last_x):
			var y := planet.surface[x]
			if planet.generation and planet.biome(x,y).kind != Biomes.SNOW:
				continue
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
	var cells := planet.cells
	var stride := planet.cols
	var solids := Planet.solid_ids
	var ids := planet.biomes.ids
	var generation := planet.generation
	for x in range(first_x, last_x):
		var y := planet.surface[x]
		var cell := y*stride+x
		if cells[cell]==Planet.AIR or (y>0 and solids[cells[cell-stride]]):
			continue
		var p := Vector2(x*T+8, y*T) - cam
		var index := posmod(x*7 + x*x*5 + 1, 12)
		if planet.herbs.has(x):
			index = 12 + x % 4
		elif abs(x-Planet.HOME) < 3 or (x % 4 == 0 and not planet.trees.has(x)):
			index = x % 4
		var kind := region_kinds[ids[cell]]
		var tint := Color.WHITE
		if generation and not planet.herbs.has(x):
			if kind == Biomes.HILL:
				tint = Color(1.6,.6,1.43)
			if kind == Biomes.TIDEWOOD:
				tint = Color(.7,1,1.5)
		draw_texture_rect_region(TUFTS,Rect2(p-Vector2(16,32),Vector2(32,32)),Rect2(index*32,0,32,32),tint)

func _flora() -> void:
	# Keep the original x-major order. Tree, herb and 3x3 clearance
	# queries stay live even when the candidate floor did not change.
	var candidates := PackedInt32Array()
	for y in range(first_y,last_y):
		candidates.append_array(terrain_rows[y%ROW_COUNT].exposed)
	candidates.sort()
	var ids := planet.biomes.ids
	for key in candidates:
		var x := key/planet.rows
		if x<first_x or x>=last_x:
			continue
		var y := key%planet.rows
		var cell_index := y*planet.cols+x
		var region_id := ids[cell_index]
		var area_kind := region_kinds[region_id]
		if planet.trees.has(x) or planet.herbs.has(x) or not planet.clear_above(x,y):
			continue
		var k := posmod(x*23+y*19+x*y+planet.world_seed,97)
		var p := Vector2(x*T+8,y*T)-cam
		var size := 30 + k%32
		if area_kind == Biomes.SPINE:
			size += 52
		if region_layers[region_id] == 2:
			size = mini(size,46)
		var rect := Rect2(p.x-(size>>1),p.y-size,size,size)
		_glow(p-Vector2(0,size*.48),size,Biomes.ACCENT[area_kind],.22+.07*sin(clock*2+x))
		draw_texture_rect_region(FLORA,rect,Rect2(((k>>2)%3)*64,area_kind*64,64,64))

func _walls() -> void:
	terrain_item = get_canvas_item()
	var empty := PackedByteArray()
	empty.resize(last_x-first_x)
	var walls := planet.walls
	var stride := planet.cols
	for y in range(first_y,last_y):
		if walls.slice(y*stride+first_x,y*stride+last_x)==empty:
			continue
		for x in range(first_x,last_x):
			var id := walls[y*stride+x]
			if id == 0:
				continue
			var p := Vector2(x*T,y*T) - cam
			_tile(x,y,id,p,Color("99a6ba",.58) if id==Planet.GLASS else Color("858496"))
			if planet.solid(x,y-1):
				_flat_region(terrain_item,Rect2(p,Vector2(16,5)),Color(INK,.4))

# Original basalt coffer; the same seal opens in the reward panel.
static func coffer(canvas: CanvasItem, p: Vector2, opened: bool, kind: int) -> void:
	var gold: Color = [Color("ffb449"),Color("8beaff"),Color("60ffce"),Color("ffb73f"),Color("ff92ff")][kind]
	var rim: Color = [Color("49233c"),Color("27337c"),Color("134864"),Color("434b69"),Color("513984")][kind]
	var lid := p-Vector2(0,8 if opened else 0)
	canvas.draw_rect(Rect2(p-Vector2(19,20),Vector2(38,20)),Color("15132b"))
	canvas.draw_rect(Rect2(p-Vector2(17,17),Vector2(34,14)),rim)
	canvas.draw_rect(Rect2(lid-Vector2(19,25),Vector2(38,10)),Color("211629"))
	canvas.draw_rect(Rect2(lid-Vector2(15,28),Vector2(30,10)),rim)
	canvas.draw_rect(Rect2(lid-Vector2(14,26),Vector2(28,3)),gold)
	canvas.draw_rect(Rect2(p-Vector2(18,18),Vector2(36,3)),Color("fffac0") if opened else gold)
	for side in [-1,1]:
		canvas.draw_rect(Rect2(p+Vector2(side*14-2,-15),Vector2(4,13)),gold)
		canvas.draw_rect(Rect2(lid+Vector2(side*14-2,-25),Vector2(4,8)),Color("fa6844") if kind==Planet.FOREST else GOLD)
	var center := p-Vector2(0,15)
	if kind==Planet.FORGE:
		for i in 8:
			var arm := Vector2.RIGHT.rotated(i*PI/4)
			canvas.draw_line(center+arm*5,center+arm*10,gold,4)
		canvas.draw_circle(center,7,gold)
		canvas.draw_circle(center,4,rim)
		canvas.draw_circle(center,2,CYAN)
		return
	if kind==Planet.ARCANE:
		canvas.draw_arc(center,12,PI*.1,PI*.9,16,CYAN,2)
		canvas.draw_arc(center,12,PI*1.1,PI*1.9,16,CYAN,2)
	if kind==Planet.OCEAN:
		for r in [9,7,4]:
			canvas.draw_circle(center,r,rim if r==9 else Color("ff7186") if r==7 else Color("fffac0"))
		canvas.draw_circle(center-Vector2(2,2),2,Color.WHITE)
		return
	if kind==Planet.ICE:
		for a in 3:
			var point := Vector2.UP.rotated(a*PI/3)*12
			canvas.draw_line(center-point,center+point,Color.WHITE,2)
	for r in [9,7,4]:
		canvas.draw_colored_polygon(PackedVector2Array([center+Vector2.UP*r,center+Vector2.RIGHT*r,center+Vector2.DOWN*r,center+Vector2.LEFT*r]),rim if r==9 else gold if r==7 else Color("fffac0"))

func _prize() -> void:
	if planet.prize==Vector2i.ZERO:
		return
	var t: float = 1.0-game.prize_fall/.9
	var p: Vector2 = game.prize_start.lerp(game.prize_floor(),t)-cam
	p.y -= 124*t*(1-t)
	p = p.round()
	if not Rect2(-60,-44,VIEW_WIDTH+120,VIEW_HEIGHT+120).has_point(p):
		return
	_glow(p-Vector2(0,16),60,GOLD,.52+.12*sin(clock*4))
	if t>=1:
		for i in 10:
			var age := fposmod(clock*.65+i*.31,1)
			foreground.draw_rect(Rect2(p+Vector2(sin(i*14.0)*17,-16-age*55),Vector2(2,3)),Color(GOLD,1-age))
		var tip := p-Vector2(0,38+roundf(sin(clock*4)*3))
		for side in [-1,1]:
			foreground.draw_line(tip,tip+Vector2(6*side,-6),GOLD,3)
	coffer(foreground,p,false,planet.kind)

func _caches() -> void:
	for point in visible_caches:
		var entry: Dictionary = planet.caches[point]
		var p := Planet.center(point)-cam-Vector2(0,8)
		if entry.style:
			draw_texture_rect_region(BAYS,Rect2(p-Vector2(72,96),Vector2(144,96)),Rect2((entry.style-1)*144,0,144,96))
			_glow(p-Vector2(0,66),38,CYAN if entry.style==1 else GOLD,.35)
		if entry.opened and not planet.solid(point.x,point.y):
			continue
		var frame: int = entry.tier*2+int(entry.opened)
		draw_texture_rect_region(CASES,Rect2(p-Vector2(20,34),Vector2(40,34)),Rect2(frame*40,0,40,34))
		if not entry.opened:
			var c: Color = Planet.CACHE_COLORS[entry.tier]
			_glow(p-Vector2(0,18),44,c,.39+.12*sin(clock*4))
			var marker := p-Vector2(0,36+roundf(2*sin(clock*4)))
			for side in [-1,1]:
				draw_line(marker,marker+Vector2(5*side,-5),INK,4)
				draw_line(marker,marker+Vector2(5*side,-5),c,2)

func _stations() -> void:
	if game.repaired and game.menu!="intro":
		game.deck.outpost(self,game.deck.post-cam)
	var ship := Planet.LANDER - cam
	if game.menu != "intro" and Rect2(-80,0,VIEW_WIDTH+160,VIEW_HEIGHT+98).has_point(ship):
		draw_texture(LANDER, ship - Vector2(68,88))
		_glow(ship - Vector2(17,85), 12, Color("ff6241"), .46 + .4 * sin(clock * 5))
		_glow(ship - Vector2(4,47), 17, GOLD, .32)
		_glow(ship - Vector2(64,40), 14, CYAN, .4)
	if planet.frontier:
		_frontier_sites()
		return
	var b := Planet.BEACON - cam
	if planet.ocean:
		_domes()
		return
	if not planet.frost and b.x > -51 and b.x < VIEW_WIDTH+51 and b.y > 0:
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
		if not Rect2(-104,-32,VIEW_WIDTH+208,VIEW_HEIGHT+140).has_point(box):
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

# Retain alternating static and live spans in strict row-major order.
# Lights can extend beyond their tile. Only draw live spans within the
# original culling bounds, including lamps and luminous ores.
const ROW_COUNT := ceili(float(VIEW_HEIGHT)/T)+3
const MAX_LIVE := 8
# Static spans in a changing row can be split at most once per grid boundary.
const BLOCK := 16
const ITEMS_PER_ROW := MAX_LIVE*2+1+ceili(float(VIEW_WIDTH/T+32)/BLOCK)

class TerrainRow:
	var items: Array[RID] = []
	var live: Array[Vector2i] = []
	var live_items: Array[RID] = []
	var retained: Dictionary[Vector2i,RID] = {}
	var split := false
	var y := -1
	var left := 0
	var right := 0
	var cells := PackedByteArray()
	var above := PackedByteArray()
	var below := PackedByteArray()
	var exposed := PackedInt32Array()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			for item in items:
				RenderingServer.free_rid(item)

var terrain_rows: Array[TerrainRow] = []
var terrain_layer: Node2D
var foreground: Node2D
var painter: Node2D
var rebuilt_rows := 0
var terrain_item: RID

func _terrain() -> void:
	rebuilt_rows = 0
	var cells := planet.cells
	var stride := planet.cols
	if terrain_rows.is_empty():
		for i in ROW_COUNT:
			terrain_rows.append(TerrainRow.new())
	for y in range(first_y,last_y):
		var row := terrain_rows[y%ROW_COUNT]
		var moved := row.y!=y or first_x<row.left or last_x>row.right
		if moved:
			row.y = y
			# Stagger horizontal expiry instead of rebuilding a whole screen at once.
			# Expiry stays staggered after many crossings, including reversals.
			var phase := posmod(first_x-y,24)
			row.left = maxi(0,first_x-phase-2)
			row.right = mini(stride,last_x+25-phase)
		var start := y*stride+row.left
		var end := y*stride+row.right
		var current := cells.slice(start-int(row.left>0),end)
		var above := cells.slice(start-stride,end-stride) if y>0 else PackedByteArray()
		var below := cells.slice(start+stride,end+stride) if y+1<planet.rows else PackedByteArray()
		if moved or current!=row.cells or above!=row.above or below!=row.below:
			row.split = not moved
			if moved:
				row.retained.clear()
			else:
				# A retained strip also depends on its left neighbour for
				# side shade, and on the rows above and below for rims.
				var left := int(row.left>0)
				for span in row.retained.keys():
					var a: int = span.x-row.left
					var b: int = span.y-row.left
					if current.slice(a,b+left)!=row.cells.slice(a,b+left) \
							or above.slice(a,b)!=row.above.slice(a,b) \
							or below.slice(a,b)!=row.below.slice(a,b):
						row.retained.erase(span)
			row.cells = current
			row.above = above
			row.below = below
			_rebuild_row(row)
		for i in row.live.size():
			var span := row.live[i]
			terrain_item = row.live_items[i]
			RenderingServer.canvas_item_clear(terrain_item)
			_draw_span(y,maxi(first_x,span.x),mini(last_x,span.y))
	for i in range(last_y,first_y+ROW_COUNT):
		var row := terrain_rows[i%ROW_COUNT]
		if row.y>=0:
			for item in row.items:
				RenderingServer.canvas_item_clear(item)
			row.y = -1

func _rebuild_row(row: TerrainRow) -> void:
	rebuilt_rows += 1
	row.live.clear()
	var cells := planet.cells
	row.exposed.clear()
	var solids := Planet.solid_ids
	var stride := planet.cols
	var start := row.y*stride
	var ids := planet.biomes.ids
	for x in range(row.left,row.right):
		var id := cells[start+x]
		if id==Planet.AIR:
			continue
		if (id==Planet.EARTH or id==Planet.ROCK or id==Planet.BASALT) and (row.y==0 or not solids[cells[start+x-stride]]):
			var region_id := ids[start+x]
			var kind := region_kinds[region_id]
			var layer := region_layers[region_id]
			if layer!=3 and kind!=Biomes.SNOW and kind!=Biomes.VALE:
				var k := posmod(x*23+row.y*19+x*row.y+planet.world_seed,97)
				if k % (3 if layer!=1 else 4)==0:
					row.exposed.append(x*planet.rows+row.y)
		if id==Planet.LAMP or id==Planet.CRYSTAL or (id>=Planet.EMBER and id<=Planet.RIME) or Planet.LIQUIDS.has(id):
			# Coalesce short gaps. The cap also bounds checkerboard edits.
			if row.live.is_empty() or (row.live.size()<MAX_LIVE and x-row.live[-1].y>=4):
				row.live.append(Vector2i(x,x+1))
			else:
				row.live[-1].y = x+1
	_refresh_strips(row)

# Keep row-major order and the exact live spans and clipping. Each zero
# entry reserves one slot for an animated span, repainted after rebuilding.
func _refresh_strips(row: TerrainRow) -> void:
	var spans: Array[Vector2i] = []
	var left := row.left
	for i in row.live.size()+1:
		var right := row.live[i].x if i<row.live.size() else row.right
		while left<right:
			var stop := right
			if row.split:
				stop = mini(right,row.left+((left-row.left)/BLOCK+1)*BLOCK)
			spans.append(Vector2i(left,stop))
			left = stop
		if i<row.live.size():
			spans.append(Vector2i.ZERO)
			left = row.live[i].y
	# Reserve unchanged strips before recycling the other items. A newly
	# inserted live span must not evict a later strip that still matches.
	var pool := row.items.duplicate()
	var kept: Dictionary[Vector2i,RID] = {}
	for span in spans:
		if row.retained.has(span):
			var item := row.retained[span]
			kept[span] = item
			pool.erase(item)
	for item in pool:
		RenderingServer.canvas_item_clear(item)
	row.retained = kept
	row.items.clear()
	row.live_items.clear()
	for span in spans:
		if kept.has(span):
			terrain_item = kept[span]
		else:
			if pool.is_empty():
				terrain_item = RenderingServer.canvas_item_create()
				RenderingServer.canvas_item_set_parent(terrain_item,terrain_layer.get_canvas_item())
			else:
				terrain_item = pool.pop_back()
			if span==Vector2i.ZERO:
				row.live_items.append(terrain_item)
			else:
				kept[span] = terrain_item
				_draw_span(row.y,span.x,span.y)
		RenderingServer.canvas_item_set_draw_index(terrain_item,row.y*ITEMS_PER_ROW+row.items.size())
		row.items.append(terrain_item)
	row.items.append_array(pool)

func _terrain_glow(p: Vector2, radius: float, color: Color, alpha: float) -> void:
	_region(LIGHT,Rect2(p-Vector2.ONE*radius,Vector2.ONE*radius*2),Rect2(Vector2.ZERO,LIGHT.get_size()),Color(color,alpha))

func _flat_region(item: RID, dest: Rect2, tint: Color) -> void:
	RenderingServer.canvas_item_add_texture_rect_region(item,dest,atlas_rid,WHITE_REGION,tint,false,true)

func _region(texture: Texture2D, dest: Rect2, source: Rect2, tint := Color.WHITE) -> void:
	source.position += ATLAS_OFFSETS[texture]
	RenderingServer.canvas_item_add_texture_rect_region(terrain_item,dest,atlas_rid,source,tint,false,true)

func _draw_span(y: int, left: int, right: int) -> void:
	var cells := planet.cells
	var solids := Planet.solid_ids
	var stride := planet.cols
	var ids := planet.biomes.ids
	var forge := planet.forge
	var ocean := planet.ocean
	var frontier := planet.frontier
	var frost := planet.frost
	var generation := planet.generation
	var index := y*stride+left
	for x in range(left,right):
		var cell_index := index
		index += 1
		var id := cells[cell_index]
		if id == Planet.AIR:
			continue
		var p := Vector2(x*T,y*T)
		if (id>=Planet.MAGMA and id<=Planet.WATER_LIQUID) or id==Planet.LIQUID_HYDROGEN or id==Planet.PETROLEUM:
			_liquid(x,y,p)
			continue
		if id>=Planet.IRON and id<=Planet.RIME:
			_region(MINERALS,Rect2(p,Vector2(16,16)),Rect2(((x*7+y)%12)*16,(id-Planet.IRON)*16,16,16))
			if id>=Planet.EMBER:
				_terrain_glow(p+Vector2(8,8),23,Planet.ORE_COLORS[id-Planet.IRON],.31)
			continue
		if id == Planet.LAMP:
			_region(ITEMS,Rect2(p.x-1,p.y-1,18,18),Rect2(120,0,24,24))
			_terrain_glow(p+Vector2(8,8),44,CYAN,.45)
			continue
		if id == Planet.PAD:
			_region(ITEMS,Rect2(p.x-2,p.y-10,20,29),Rect2(168,0,24,24))
			continue
		var depth := clampi(y-planet.surface[x],0,11)
		var tint := terrain_tints[depth]
		if id == Planet.COPPER or id == Planet.CRYSTAL or id >= Planet.ALLOY:
			tint = Color.WHITE
		var kind := region_kinds[ids[cell_index]]
		var local := generation and kind!=Biomes.SNOW and kind!=Biomes.VALE
		var natural := id==Planet.EARTH or id==Planet.ROCK or id==Planet.BASALT
		if forge and natural:
			var rail: Color = Biomes.ACCENT[kind]
			_tile(x,y,Planet.ALLOY if id==Planet.EARTH else Planet.BASALT,p,tint*Color(.8,.87,1))
			if x%6==0 or y%7==0:
				_flat_region(terrain_item,Rect2(p+Vector2(0,5),Vector2(16,4)),INK)
				_flat_region(terrain_item,Rect2(p+Vector2(0,6),Vector2(16,1)),rail)
		elif ocean and id==Planet.EARTH:
			_tile(x,y,id,p,Color(1.75,2.15,1.95)*tint)
		elif local and natural:
			var accent: Color = Biomes.ACCENT[kind]
			tint *= Color.WHITE.lerp(accent,.68) * (1.38 if id==Planet.EARTH else 1.65)
			_tile(x,y,Planet.ROCK if id==Planet.EARTH else id,p,tint)
		elif frost and natural:
			_tile(x,y,Planet.ROCK if id==Planet.EARTH else id,p,Color(.63,1.06,1.32)*tint)
		else:
			_tile(x,y,id,p,tint)
		if id == Planet.CRYSTAL:
			_terrain_glow(p + Vector2(8,8), 22, CYAN, .26 + sin(clock * 3 + x) * .09)
		var above := Planet.AIR if y==0 else cells[cell_index-stride]
		if above==Planet.AIR or above==Planet.LAMP:
			if frontier and (id == Planet.EARTH or id == Planet.ROCK or id == Planet.BASALT):
				var rim: Color = Biomes.ACCENT[kind]
				_flat_region(terrain_item,Rect2(p,Vector2(16,3)),rim)
				if planet.forge:
					RenderingServer.canvas_item_add_line(terrain_item,p+Vector2(3,0),p+Vector2(6,3),INK,3)
				else:
					_flat_region(terrain_item,Rect2(p+Vector2(2,3),Vector2(2,2+x%5)),rim)
			elif planet.ocean and id==Planet.EARTH:
				_flat_region(terrain_item,Rect2(p,Vector2(16,2)),Color("ffdc9d"))
			elif local and (id == Planet.EARTH or id == Planet.ROCK or id == Planet.BASALT):
				_region(LIPS,Rect2(p,Vector2(16,16)),Rect2((x*7%8)*16,(kind if kind<16 else 11 if frost else 6)*16,16,16))
			elif id == Planet.PACKED_ICE:
				_region(RIME,Rect2(p,Vector2(16,16)),Rect2((x*7%12)*16,0,16,16))
			elif id == Planet.EARTH and y <= planet.surface[x]+1:
				_region(GRASS,Rect2(p.x,p.y-8,16,24),Rect2((x*7%16)*16,0,16,24))
			else:
				_flat_region(terrain_item,Rect2(p.x,p.y,16,1), Color("bbaaac",.47))
		if x>0 and not solids[cells[cell_index-1]]:
			_flat_region(terrain_item,Rect2(p.x,p.y,2,16),Color(.14,.1,.21,.55))
		if y+1<planet.rows and not solids[cells[cell_index+stride]]:
			_flat_region(terrain_item,Rect2(p.x,p.y+14,16,2),Color(.04,.03,.12,.62))

const WARDEN = preload("res://art/warden.png")
const SENTINELS = preload("res://art/sentinels.png")

func _draw_sentinel(foe: Foe) -> void:
	if not foe.sentinel:
		return
	var at := (foe.core()-cam).round()
	var frame := (0 if planet.frost else 2)+(1 if foe.exposed else 0)
	var tint := Color.WHITE.lerp(Color(2.0,1.7,1.5),foe.flash/.13)
	foreground.draw_texture_rect_region(SENTINELS,Rect2(at-Vector2(80,56),Vector2(160,112)),Rect2(frame*160,0,160,112),tint)
	foe.sentinel.draw(foreground,cam,foe)

func _draw_warden(foe: Foe) -> void:
	var at := (foe.core()-cam).round()
	var hot := Color("ff4761") if foe.exposed else GOLD
	if foe.warning:
		if foe.exposed:
			for ray in foe.fan():
				foreground.draw_dashed_line(at,at+ray*1.5,Color("ff956b"),2,5)
		else:
			foreground.draw_dashed_line(at,at+foe.charge*.55,GOLD,4,9)
	_glow(at,88,hot,.62)
	var rise := roundf(3*sin(foe.elapsed*5))
	for side in [-1,1]:
		var vent := at+Vector2(side*33,18)
		var jet := vent+Vector2(side*9,21+rise)
		foreground.draw_line(vent,jet,hot,5)
		foreground.draw_line(vent,jet-Vector2(0,5),Color("fff0ae"),2)
	var tint := Color.WHITE.lerp(Color(2.1,1.8,1.6),foe.flash/.13)
	foreground.draw_texture_rect_region(WARDEN,Rect2(at-Vector2(72,46),Vector2(144,96)),Rect2(144 if foe.exposed else 0,0,144,96),tint)
	if foe.exposed:
		for i in 3:
			var shard := at+Vector2.RIGHT.rotated(foe.elapsed*2+i*TAU/3)*42
			foreground.draw_rect(Rect2(shard.round()-Vector2(3,3),Vector2(6,6)),hot)
	if foe.flash>0:
		var strike := at+foe.impact
		var radius := 22-foe.flash*112
		foreground.draw_circle(strike,radius,Color.WHITE,false,2)
		for i in 6:
			var v := Vector2.RIGHT.rotated(i*TAU/6+.3)
			foreground.draw_line(strike+v*radius,strike+v*(radius+9),GOLD,2)

func _actors() -> void:
	if game.warden:
		for bolt in game.warden.bolts:
			var pos2: Vector2 = (bolt.pos-cam).round()
			foreground.draw_line(pos2-bolt.v*.1,pos2,Color("e33c57"),6)
			foreground.draw_circle(pos2,6,Color("ff8548"))
			foreground.draw_circle(pos2,3,Color("fffbb6"))
	var bounds := Rect2(-36,-36,VIEW_WIDTH+72,VIEW_HEIGHT+80)
	var foes: Array[Foe] = game.foes
	for foe in foes:
		var p := foe.position-cam
		if not bounds.has_point(p):
			continue
		var tint := Color(2.9, 2.9, 2.9) if foe.flash > 0 else Color.WHITE
		if foe.warden:
			if foe.apex:
				var at := (foe.core()-cam).round()
				var index := int(foe.exposed)+2*int(planet.arcane)
				var aura: Color = [GOLD,CYAN,Color("eb87ff"),Color("6fffc1")][index]
				_glow(at,109,aura,.38+.1*sin(clock*5))
				foreground.draw_texture_rect_region(APEX,Rect2(at-Vector2(88,64),Vector2(176,128)),Rect2(176*index,0,176,128),tint)
				foe.apex.draw(foreground,cam)
				if foe.flash>0:
					foreground.draw_circle(at+foe.impact,25-foe.flash*142,Color.WHITE,false,2)
			elif foe.sentinel:
				_draw_sentinel(foe)
			else:
				_draw_warden(foe)
			continue
		if foe.rain_only:
			tint = Color("80efef") if foe.flash<=0 else tint
			for side in [-1,1]:
				var tail := p+Vector2(side*8,-8)
				foreground.draw_line(tail,tail+Vector2(side*5+4*sin(clock*5),19),CYAN,2)
		if foe.depth_rank>0 and foe.flash<=0:
			tint = Color.WHITE.lerp(Color("8aefff" if planet.frost else "ff7550"),foe.depth_rank*.12)
			for i in foe.depth_rank:
				foreground.draw_rect(Rect2(p.x+i*4-foe.depth_rank*2,p.y-38,3,2),CYAN if planet.frost else GOLD)
		if foe.species>=Foe.RAM:
			var index := (foe.species-Foe.RAM)*4+posmod(int(foe.elapsed*8),4)
			_sprite(FRONTIER_LIFE,p,Vector2(44,40),index,foe.facing,tint)
			if foe.warning:
				if foe.species==Foe.SCRIBE:
					foreground.draw_circle(foe.mark-cam,43,Color("ffa1ff"),false,2)
					foreground.draw_circle(foe.mark-cam,43*(1-foe.cooldown),Color("ff85bd",.32))
				else:
					foreground.draw_dashed_line(foe.core()-cam,foe.mark-cam,GOLD,1,4)
			if foe.species==Foe.SCRIBE and not foe.warning and foe.cooldown>2.1:
				foreground.draw_circle(foe.mark-cam,43,Color("ff87df",.62))
			for bolt in foe.bolts:
				foreground.draw_line(bolt.pos-cam-bolt.v*.06,bolt.pos-cam,GOLD,4)
				foreground.draw_circle(bolt.pos-cam,3,Color.WHITE)
		elif foe.species>=Foe.EEL:
			_sea_creature(foe,p,tint)
		elif foe.flying:
			_sprite(GLIDER, p+Vector2(0,6), Vector2(42,34), int(clock*10)%6, foe.facing, tint)
		else:
			_sprite(WALKER, p, Vector2(36,28), int(clock*5)%4 if foe.is_on_floor() else 2, foe.facing, tint)
		if foe.hp < foe.max_hp:
			foreground.draw_rect(Rect2(p.x - 12, p.y - 32, 24, 3),INK)
			foreground.draw_rect(Rect2(p.x - 11, p.y - 31, 22.0 * foe.hp / foe.max_hp, 1),Color("ff6160"))
	var pos := (pilot.position - cam).round()
	var color := Color.WHITE
	if pilot.hurt_time > 0 and int(clock*14) % 2 == 0:
		color = Color(1.7, .54, .63)
	if pilot.is_on_floor():
		foreground.draw_rect(Rect2(pos.x-14,pos.y-1,28,3),Color(.08,.05,.19,.48))
	if pilot.thrust:
		_glow(pos - Vector2(10*pilot.facing,4), 29, CYAN, .71)
		foreground.draw_rect(Rect2(pos.x-10*pilot.facing-2, pos.y-10, 4, 22+sin(clock*54)*5),CYAN)
	if pilot.swimming:
		var pace := 5 if pilot.velocity.length()<18 else 11
		_sprite(SWIMMER,pos,Vector2(52,36),int(clock*pace)%8,pilot.facing,color)
		for i in 5:
			var age := fposmod(clock*1.15+i*.2,1)
			var b := pos+Vector2(pilot.facing*14+sin(i*17+age*5)*5,-30-age*54)-pilot.velocity*age*.4
			if b.y>Planet.WATER*T-cam.y:
				foreground.draw_circle(b.round(),1+i%3,Color(CYAN,.9-age*.8),false,1)
	else:
		_sprite(SUIT,pos,Vector2(40,40),pilot.frame(clock),pilot.facing,color)
	var bot := (drone - cam + Vector2(0, sin(clock * 3.7) * 3)).round()
	_glow(bot - Vector2(0,8), 20, CYAN, .22)
	_sprite(BOT,bot,Vector2(22,18),int(clock*8)%2,pilot.facing)
	if game.slot == 1 or game.beam:
		var muzzle := pilot.core() - cam + Vector2(7*pilot.facing,1)
		var aim: Vector2 = game.pointer - muzzle
		var flip := -1 if aim.x < 0 else 1
		if game.slot==1:
			foreground.draw_set_transform(muzzle,aim.angle(),Vector2(1,flip))
			foreground.draw_texture_rect_region(GUNS,Rect2(-11,-9,36,20),Rect2(game.bag.equipped*36,0,36,20))
		else:
			foreground.draw_set_transform(muzzle, aim.angle() + PI*.25*flip, Vector2(1,flip))
			foreground.draw_texture_rect_region(ITEMS,Rect2(-5,-19,24,24),Rect2(game.bag.pick_id()*24,0,24,24))
		foreground.draw_set_transform(Vector2.ZERO)
		if game.beam:
			foreground.draw_line(bot-Vector2(0,9), game.beam_end-cam,Color(.12,.94,1,.28),4)
			foreground.draw_line(bot-Vector2(0,9), game.beam_end-cam,CYAN,1)
			_glow(game.beam_end-cam,24,CYAN,.67)
	for shot in game.shots:
		var at: Vector2 = shot.pos - cam
		var gun: Dictionary = Inventory.GUNS[shot.id]
		var hue: Color = gun.hue
		if shot.has("echo"):
			var r: float = 64*(1-shot.life/.42)
			foreground.draw_circle(at,64,Color(hue,.14))
			foreground.draw_circle(at,r,hue,false,2)
			for i in 4:
				var ray := Vector2.RIGHT.rotated(i*PI/2+clock*4)
				foreground.draw_line(at+ray*r,at+ray.rotated(PI/2)*r,hue,1)
		elif shot.has("arc"):
			var a: Vector2 = shot.from-cam
			var pts := PackedVector2Array([a])
			for j in range(1,8):
				pts.append(a.lerp(at,j/8.0)+Vector2(5*sin(clock*90+j),6*cos(clock*90+j*3)))
			pts.append(at)
			foreground.draw_polyline(pts,hue,4)
			foreground.draw_polyline(pts,Color.WHITE,1)
		elif gun.flags & Inventory.LASER:
			var start: Vector2 = shot.from-cam
			var decay: float = shot.life/.135
			foreground.draw_line(start,at,Color(hue,.26*decay),11)
			foreground.draw_line(start,at,Color(hue,decay),5)
			foreground.draw_line(start,at,Color(1,1,1,decay),2)
			_glow(at,34,hue,decay)
		else:
			var tail: Vector2 = at-shot.dir*14
			foreground.draw_line(tail,at,hue.darkened(.42),5)
			foreground.draw_line(tail,at,hue,3)
			foreground.draw_line(at-shot.dir*5,at,Color.WHITE,1)
			if gun.flags & Inventory.SEEK:
				for sign_x in [-1,1]:
					foreground.draw_line(tail,tail-shot.dir.rotated(.65*sign_x)*6,hue,2)
			if gun.flags & Inventory.PHASE:
				foreground.draw_circle(at,7,hue,false,1)
			_glow(at,16,hue,.6)

func _particles() -> void:
	if horizon > 0 and planet.kind==Planet.FOREST:
		for i in 46:
			var x := fposmod(136*i + sin(i*83)*48 + (5 + i%9)*clock - cam.x*.85, VIEW_WIDTH+40) - 20
			var y := fposmod(271*i + cos(clock*1.7+i)*6 - clock*(4+i%3),172)
			var pos := Vector2(roundf(x), roundf(horizon - y))
			var c := GOLD if i % 3 else CYAN
			foreground.draw_rect(Rect2(pos,Vector2(2,1)),Color(c,.58 + sin(clock*3+i)*.38))
			if i % 4 == 0:
				_glow(pos,7,c,.28)
	for part in game.dust:
		var pos: Vector2 = part.pos - cam
		foreground.draw_rect(Rect2(pos.round(),Vector2.ONE*part.size),Color(part.color, minf(1,part.life*5)))

# Preserve double precision until the original per-frame pixel rounding.
var drop_origins := PackedFloat64Array()

func _weather() -> void:
	var force: float = game.storm()
	var icy := planet.frost
	if horizon < -90 or (not icy and force < .01):
		return
	var roofs := PackedInt32Array()
	for x in range(first_x,last_x):
		var roof := planet.roof(x,last_y)
		roofs.append(VIEW_HEIGHT if roof == -1 else int(roof*T-cam.y))
	# Nearby edges soften the rain curtain without leaking through a solid roof.
	var exposure := PackedFloat32Array()
	var openness := PackedFloat64Array()
	for roof in roofs:
		openness.append(smoothstep(0,130,roof))
	for i in roofs.size():
		var light := 0.0
		for j in range(-3,4):
			light += (4-absi(j))*openness[clampi(i+j,0,roofs.size()-1)]
		exposure.append(light/16.0)
	var gust := 12.0*sin(clock*.9)
	var frontier := planet.frontier
	var horizon_fade := smoothstep(-90,20,horizon)
	var count := int(force*538)+(115 if icy else 0)
	for i in range(drop_origins.size(),count):
		drop_origins.append(i*97.8+sin(i*37.0)*57)
	for i in count:
		var speed := 34+i%43 if icy or frontier else 293+i%131
		var drift := clock*(44+i%28)+gust if icy else clock*97
		var x := roundf(fposmod(drop_origins[i]-cam.x-drift,VIEW_WIDTH+18)-9)
		var y := roundf(fposmod(i*189.2-cam.y+clock*speed,VIEW_HEIGHT+16)-8)
		var col := floori((x+cam.x)/T)-first_x
		if col<0 or col>=roofs.size() or y >= roofs[col]:
			continue
		var fade := exposure[col]*smoothstep(0,18,roofs[col]-y)*horizon_fade
		if frontier:
			var light := Color("ffb35d" if planet.forge else "abffd9",fade*.78)
			foreground.draw_rect(Rect2(x,y,2,2),light)
			if i%4==0:
				foreground.draw_line(Vector2(x,y),Vector2(x+2,y-6),light)
		elif icy:
			foreground.draw_rect(Rect2(x,y,1+i%3,1+i%2),Color(.88,1,1,fade*(.51+.26*sin(i+clock))))
		else:
			foreground.draw_line(Vector2(x+1,y-3),Vector2(x,y),Color(.73,.89,1,fade*(.28+.07*(i%5))))
			if roofs[col]-y <= 6:
				foreground.draw_rect(Rect2(x-1,roofs[col]-2,2,1),Color(.7,.94,1,.55*exposure[col]))

func _draw() -> void:
	if not planet:
		return
	_prepare_lights()
	# Also refresh actors on redraws outside tick (e.g. leaving the intro).
	foreground.queue_redraw()
	painter = self
	deep_back.visible = not planet.ocean and horizon<=-92
	RenderingServer.canvas_item_clear(sky_item)
	RenderingServer.canvas_item_set_visible(sky_item,not planet.ocean)
	if planet.ocean:
		_sea()
	elif horizon > -92:
		_sky()
	var cover: float = smoothstep(-90,30,horizon)*game.storm()
	if cover>0:
		var back := get_canvas_item() if planet.ocean else sky_item
		RenderingServer.canvas_item_add_rect(back,Rect2(0,0,VIEW_WIDTH,VIEW_HEIGHT),Color("a7edf6" if planet.frost else "203663",cover*(.09 if planet.frost else .26)))
		RenderingServer.canvas_item_add_rect(back,Rect2(0,0,VIEW_WIDTH,VIEW_HEIGHT),Color(.84,.92,1,.06*cover*game.sound.flash))
	_caves()
	_terrain()
	if last_y>=Planet.CORE_TOP:
		_heart()
	if planet.frontier:
		_frontier_ruins()
	elif planet.ocean:
		_garden()
	else:
		_plants()
		if planet.generation:
			_flora()
	_stations()
	_caches()
	_walls()

func _draw_foreground() -> void:
	if not planet:
		return
	painter = foreground
	_prize()
	_weather()
	if game.menu != "intro":
		_actors()
	_particles()

func _sea() -> void:
	var water := Planet.WATER*T-cam.y
	var travel := cam.x-Planet.ORIGIN.x
	var top := maxi(0,roundi(water))
	if water>0:
		var tint := Color.WHITE.lerp(Color("485399"),night)
		draw_texture_rect(SKY,Rect2(0,0,VIEW_WIDTH,VIEW_HEIGHT),false,tint)
		draw_texture(MOON,Vector2(118+sin(travel*.0006)*72,55),tint)
		draw_texture(RINGS,Vector2(231+sin(travel*.0004)*94,10),tint)
		_tiled(CLOUDS,travel*.105+clock*2,0,tint)
		# Distant sea line and sun glitter behind the pier.
		var line := roundf(water*.62+26)
		if line<water:
			draw_rect(Rect2(0,line,VIEW_WIDTH,water-line),Color("2888ad")*tint)
			for i in 135:
				var p := Vector2(fposmod(i*143-travel*.29+clock*(2+i%8),VIEW_WIDTH+20)-15,lerpf(line,water,fposmod(i*.618,1.0)))
				draw_rect(Rect2(p.round(),Vector2(5+i%18,1+i%2)),Color(CYAN,.32+.2*sin(i+clock*2)))
	if water>=VIEW_HEIGHT:
		return
	var deep := smoothstep(0,1440,-water)
	for y in range(top,VIEW_HEIGHT,4):
		var c := Color("24c5c3").lerp(Color("085388"),smoothstep(0,480,y-water))
		c = c.lerp(Color("111743"),smoothstep(310,1600,y-water))
		draw_rect(Rect2(0,y,VIEW_WIDTH,4),c.lerp(Color("06213c"),night*.43))
	_tiled(SHELF,travel*.18,maxi(top,VIEW_HEIGHT-SHELF.get_height()),Color.WHITE.lerp(Color("63519f"),deep))
	for i in 16:
		var x := roundf(fposmod(i*83-cam.x*.3+13*sin(i+clock*.43),870)-65)
		var w := 5+i%4*9
		var slope := 128*(VIEW_HEIGHT-top)/float(VIEW_HEIGHT)
		var pts := PackedVector2Array([Vector2(x,top),Vector2(x+w,top),Vector2(x+w*1.7-slope,VIEW_HEIGHT),Vector2(x-slope,VIEW_HEIGHT)])
		draw_colored_polygon(pts,Color(.49,1,.92,(.035+.028*sin(clock+i))*(1-deep*.85)))
	if water>=-8:
		for x in range(0,VIEW_WIDTH,4):
			var wave := roundf(water+sin(clock*3+x*.05)*2+sin(clock*2+x*.17))
			draw_rect(Rect2(x,wave-3,4,6),Color("64e3d4"))
			draw_rect(Rect2(x,wave-4,4,2),Color("caffed"))
	for i in 98:
		var age := fposmod(clock*(9+i%18)+i*129+cam.y*.8,VIEW_HEIGHT+30)
		var p := Vector2(fposmod(i*179+sin(i+clock)*6-cam.x*.8,VIEW_WIDTH+8),VIEW_HEIGHT-20-age).round()
		if p.y>water+8:
			draw_circle(p,1+i%3,Color(CYAN,.17+.12*sin(clock+i)),false,1)

func _garden() -> void:
	for x in range(first_x,last_x):
		var y := planet.surface[x]
		if y<first_y or y>last_y+8 or not planet.solid(x,y) or planet.solid(x,y-1):
			continue
		var k := posmod(x*97+x*x*37+planet.world_seed,137)
		if k%3!=0 or planet.protected(x,y):
			continue
		var kind := clampi(planet.biome(x,y).kind-Biomes.CORAL,0,2)
		var height := 47+k%56+(54 if kind==1 else 0)
		var base := Vector2(x*T+8,y*T)-cam
		draw_set_transform(base,sin(x+clock)*.035)
		draw_texture_rect_region(GARDEN,Rect2(-height*.36,-height,height*.72,height),Rect2((kind*4+k%4)*80,0,80,112))
		draw_set_transform(Vector2.ZERO)

func _domes() -> void:
	for i in planet.vaults.size():
		var p := Planet.center(planet.vaults[i])-cam-Vector2(0,8)
		if not Rect2(-180,-20,VIEW_WIDTH+360,VIEW_HEIGHT+240).has_point(p):
			continue
		var powered: bool = planet.opened[i]
		var light := CYAN if powered else GOLD
		var tint := Color.WHITE if powered else Color(.74,.80,.92)
		draw_texture_rect_region(DOMES,Rect2(p-Vector2(168,208),Vector2(336,208)),Rect2(i*336,0,336,208),tint)
		for dx in [-1,1]:
			_glow(p+Vector2(dx*132,-42),54,CYAN,.35)
			_glow(p+Vector2(dx*40,-164),36,light,.35)
		var terminal := p-Vector2(0,66+roundf(4*sin(clock*2)))
		_glow(terminal,80,light,.65+.13*sin(clock*4))
		draw_circle(terminal,15,INK)
		draw_circle(terminal,13,light,false,2)
		for j in i+1:
			draw_rect(Rect2(terminal.x-i*3+j*6-2,terminal.y-4,4,8),light)
		if powered:
			for j in 3:
				var wave := fposmod(clock*.47+j/3.0,1.0)
				draw_circle(terminal,16+wave*70,Color(CYAN,.56*(1-wave)),false,1)
		else:
			for j in 3:
				var q := p-Vector2(0,184+10*j-fposmod(clock*13,10))
				draw_line(q-Vector2(5,4),q,GOLD,2)
				draw_line(q+Vector2(5,-4),q,GOLD,2)

func _sea_creature(foe: Foe, p: Vector2, tint: Color) -> void:
	var frame := int(foe.elapsed*8)%8
	if foe.species==Foe.SCHOOL:
		for j in 5:
			var offset := Vector2(-foe.facing*(j*13+sin(clock*3+j)*5),sin(j*4.5+clock*2)*15)
			var pos := p+offset
			var cell := Planet.cell(pos+cam-Vector2(0,11))
			if cell.y>=Planet.WATER and not planet.solid(cell.x,cell.y):
				_sprite(MARINE,pos+Vector2(0,13),Vector2(60,48),16+(frame+j)%8,foe.facing)
		return
	if foe.species==Foe.JELLY:
		if foe.cooldown>0:
			tint = Color(.58,.63,.78)
		else:
			_glow(p-Vector2(0,15),52,Color("ff81e6"),.54+.18*sin(foe.elapsed*3))
		frame += 8
	_sprite(MARINE,p+Vector2(0,13),Vector2(60,48),frame,foe.facing,tint)

func _heart() -> void:
	var center := Planet.center(Planet.HEART)-cam-Vector2(0,97+roundf(4*sin(clock*1.8)))
	var tone := Color("ffac36" if planet.forge else "e68cff" if planet.arcane else "5fffc9" if planet.ocean else "72e8ff" if planet.frost else "ff7342")
	var waterline := Planet.POOL*T-cam.y
	for i in 50:
		var x := roundf(fposmod(i*137-cam.x+sin(clock+i)*8,VIEW_WIDTH+40)-20)
		var age := fposmod(clock*(.13+.02*(i%7))+i*.637,1.0)
		var y := roundf(waterline-age*250)
		if planet.frost:
			_glow(Vector2(x,y),65,tone,.14*(1-age))
		draw_rect(Rect2(Vector2(x,y),DROP_SIZE),Color(tone,1-age))
	if center.x < -190 or center.x > VIEW_WIDTH+190:
		return
	_glow(center,200,tone,.65+.12*sin(clock*3))
	for i in 3:
		var radius := 57+fposmod(clock*12+i*18,54)
		draw_arc(center,radius,0,TAU,64,Color(tone,(111-radius)*.008))
	var pos := Planet.center(Planet.HEART)-cam-Vector2(0,8)
	draw_line(pos,center,tone,2)
	if planet.frontier:
		if game.warden:
			return
		for i in 12 if planet.forge else 6:
			var dir := Vector2.RIGHT.rotated(clock*.41+i*TAU/(12 if planet.forge else 6))
			if planet.forge:
				draw_line(center+dir*30,center+dir*47,tone,11)
			else:
				draw_line(center+dir*50,center+dir.rotated(TAU/3)*50,tone,2)
		draw_circle(center,35,INK)
		draw_circle(center,31,tone,false,5)
		draw_circle(center,17,Color.WHITE if planet.attuned else tone)
	elif planet.ocean:
		for i in 12:
			var orb := center+Vector2.RIGHT.rotated(i*TAU/12+clock*.4)*(35+sin(clock*2+i*3)*6)
			draw_circle(orb.round(),6,INK)
			draw_circle(orb.round(),4,tone)
			draw_circle(orb.round()-Vector2.ONE,2,Color.WHITE)
		for i in 7:
			draw_circle(center,26-3*i,Color("09356d").lerp(tone,i/6.0))
		draw_circle(center-Vector2(6,7),5,Color.WHITE)
	else:
		draw_texture_rect_region(HEARTS,Rect2(center-Vector2(56,56),Vector2(112,112)),Rect2(112*int(planet.frost),0,112,112))
	if planet.attuned:
		draw_circle(center,9,CYAN)
		draw_circle(center,5,Color.WHITE)

const DROP_SIZE := Vector2.ONE
const WATERLINE_PIXEL_SIZE := Vector2.ONE

func _stream(p: Vector2, column: int, amount: int, tint: Color) -> void:
	# Use the same phase down a whole column so a stream crosses tile edges.
	var phase := floori(clock*150)+column*7
	var count := ceili(amount/32.0)
	for i in count:
		var dx := 8 if i==0 else 6+posmod(column*5+i*7,5)
		var dy := posmod(phase+i*11,T)
		_flat_region(terrain_item,Rect2(p+Vector2(dx,dy),DROP_SIZE),tint.lightened(.55) if i%3==0 else tint)

func _waterline(top: Vector2, x: int, height: int, tint: Color) -> void:
	var bright := tint.lightened(.56)
	var points := PackedVector2Array()
	var glints: Array[Vector2] = []
	for i in T:
		var phase := (x*T+i)*.15+clock*3.4
		var wave := sin(phase)
		var crest := roundi(wave) if height>1 else 0
		points.append(top+Vector2(i+.5,.5-crest))
		if height>=5 and sin(phase*.42-clock*2)>.86:
			glints.append(top+Vector2(i,3))
	RenderingServer.canvas_item_add_polyline(terrain_item,points,PackedColorArray([bright]),WATERLINE_PIXEL_SIZE.x,false)
	for glint in glints:
		_flat_region(terrain_item,Rect2(glint,WATERLINE_PIXEL_SIZE),Color(bright,.45))

# Surface highlight, body and deep shade. Parse the colours once, even
# when the camera shows hundreds of animated cells of the same liquid.
const CORE_COLORS := {
	Planet.MAGMA: [Color("ffce51"),Color("ed381c"),Color("6b1031")],
	Planet.NITROGEN: [Color("88fbff"),Color("1587cf"),Color("131d61")],
	Planet.PLASMA: [Color("f3fcff"),Color("16a6de"),Color("18305a")],
	Planet.INK: [Color("ffceff"),Color("b73ca7"),Color("301444")],
	Planet.BRINE: [Color("93ffd4"),Color("008c82"),Color("103253")],
	Planet.LIQUID_HYDROGEN: [Color("fff2ff"),Color("9c7cff"),Color("33265e")],
	Planet.PETROLEUM: [Color("ffd36e"),Color("49353c"),Color("171521")],
}

func _liquid(x: int, y: int, p: Vector2) -> void:
	var index := y*planet.cols+x
	var liquid := planet.cells[index]
	var amount := planet.liquid_amount[index]
	# The ocean backdrop already draws the open sea and its animated surface.
	if liquid==Planet.WATER_LIQUID and amount==255 and planet.ocean and planet.infinite_source_id(x,y)==liquid:
		return
	if planet.falling(x,y):
		_stream(p,x,amount,Planet.LIQUIDS[liquid].tint)
		return
	var height := T if amount==255 else planet.liquid_height(x,y)
	if liquid==Planet.WATER_LIQUID or height<16 or y<Planet.POOL:
		var exposed := planet.at(x,y-1)!=liquid
		var top := p+Vector2(0,16-height)
		var tint: Color = Planet.LIQUIDS[liquid].tint
		var depth := clampf((y-Planet.SEA)*.015,0,.5) if liquid==Planet.WATER_LIQUID else 0.0
		_flat_region(terrain_item,Rect2(top,Vector2(16,height)),tint.darkened(depth))
		if exposed and liquid==Planet.WATER_LIQUID:
			_waterline(top,x,height,tint)
		elif exposed:
			_flat_region(terrain_item,Rect2(top,Vector2(16,1)),tint.lightened(.55))
		return
	var colors: Array = CORE_COLORS[liquid]
	var bright: Color = colors[0]
	var mid: Color = colors[1]
	var dark: Color = colors[2]

	var depth := y-Planet.POOL
	var wave := sin(x*.77+clock*3)
	_flat_region(terrain_item,Rect2(p,Vector2(16,16)),mid.lerp(dark,clampf(.16*depth+.08*wave,0,1)))
	if depth==0:
		for j in 4:
			var h := roundf(3+sin(x*.77+j*.19+clock*3)*2)
			_flat_region(terrain_item,Rect2(p.x+4*j,p.y-h,4,h+2),bright)
		_terrain_glow(p,59,bright,.28)
	var shimmer := roundf(4+3*sin(clock*3+x*7+y*11))
	_flat_region(terrain_item,Rect2(p.x+shimmer,p.y+9+roundf(wave*4),8,2),Color(bright,.44))

func _frontier_ruins() -> void:
	for x in range(first_x,last_x):
		var y := planet.surface[x]
		if y<first_y or y>last_y+6 or not planet.solid(x,y) or planet.solid(x,y-1):
			continue
		if planet.protected(x,y) or x%5 or absi(x-Planet.HOME)<13:
			continue
		var p := Vector2(x*T+8,y*T)-cam
		var local := planet.biome(x,y).kind
		var tint: Color = Biomes.ACCENT[local]
		var height := 14+posmod(x*31+planet.world_seed,51)
		if planet.forge:
			for dx in [-7,7]:
				draw_rect(Rect2(p.x+dx-4,p.y-height,8,height),INK)
				draw_rect(Rect2(p.x+dx-3,p.y-height,3,height),Color("778396"))
			for j in range(0,height,11):
				draw_rect(Rect2(p.x-13,p.y-height+j,26,5),Color("2e364c"))
				draw_rect(Rect2(p.x-10,p.y-height+j,20,1),tint)
		else:
			for arm in [-1,0,1]:
				var tip := p+Vector2(arm*11,-height+absi(arm)*12)
				draw_line(p,tip,Color("49356a"),6)
				draw_line(p,tip,tint,1)
				var orb := tip-Vector2(0,5+sin(clock*2+x+arm)*3)
				draw_colored_polygon(PackedVector2Array([orb+Vector2.UP*8,orb+Vector2.RIGHT*4,orb+Vector2.DOWN*8,orb+Vector2.LEFT*4]),tint)
				_glow(orb,17,tint,.4)
	for i in planet.currents.size():
		var v := planet.currents[i]
		if v.x<first_x-2 or v.x>last_x+2 or v.y<first_y or v.y>last_y+14:
			continue
		var p := Planet.center(v)-cam-Vector2(0,8)
		if planet.forge:
			var phase := planet.field_phase(i,clock)
			var color := CYAN if phase>3 else Color("ff5e49") if phase>2 else GOLD
			draw_rect(Rect2(p.x-24,p.y-7,48,7),INK)
			for j in 6:
				var x := p.x-22+j*8
				draw_rect(Rect2(x,p.y-6,4,4),color)
				if phase>3:
					draw_polyline(PackedVector2Array([Vector2(x,p.y),Vector2(x+5*sin(clock*55+j),p.y-25),Vector2(x,p.y-48)]),color,2)
			if phase>2:
				draw_rect(Rect2(p.x-24,p.y-48,48,48),Color(color,.28))
		else:
			draw_rect(Rect2(p.x-24,p.y-208,48,208),Color(CYAN,.1))
			for j in 7:
				var a := p-Vector2(0,fposmod(clock*74+j*30,208))
				for side in [-1,1]:
					draw_line(a,a+Vector2(11*side,6),Color(CYAN,.77),2)
			_glow(p,47,CYAN,.47)

func _frontier_sites() -> void:
	for i in planet.vaults.size():
		var p := Planet.center(planet.vaults[i])-cam-Vector2(0,8)
		if not Rect2(-96,-8,VIEW_WIDTH+192,VIEW_HEIGHT+138).has_point(p):
			continue
		var c := CYAN if planet.opened[i] else GOLD
		var center := p-Vector2(0,48)
		draw_rect(Rect2(p.x-52,p.y-8,104,8),INK)
		draw_rect(Rect2(p.x-49,p.y-7,98,2),c)
		if planet.forge:
			draw_rect(Rect2(p.x-43,p.y-82,86,75),Color("1f2036"))
			for side in [-1,1]:
				var x: float = p.x+side*34
				draw_rect(Rect2(x-8,p.y-90,16,79),INK)
				draw_rect(Rect2(x-6,p.y-87,12,76),Color("8184a4"))
				for j in 7:
					draw_rect(Rect2(x-8,p.y-84+j*11,16,6),Color("583542"))
					draw_rect(Rect2(x-7,p.y-83+j*11,14,2),c)
			draw_circle(center,24,Color("536481"))
			draw_circle(center,21,INK)
			draw_circle(center,17,c,false,2)
			for j in 4:
				var dir := Vector2.RIGHT.rotated(clock*(4 if planet.opened[i] else .6)+j*PI*.5)
				draw_line(center+dir*5,center+dir*14,c,6)
			if game.charging==i:
				draw_rect(Rect2(p.x-45,p.y-106,90,9),INK)
				draw_rect(Rect2(p.x-43,p.y-104,86*game.charge_time/game.GRID_TIME,5),CYAN)
				draw_arc(p,94,PI,TAU,36,Color(GOLD,.75),2)
		else:
			if not planet.opened[i] and i!=planet.next_rune():
				c = Color("b495df")
			for side in [-1,1]:
				var x: float = p.x+side*39
				draw_rect(Rect2(x-7,p.y-67,14,61),INK)
				draw_rect(Rect2(x-5,p.y-68,10,58),Color("8775bf"))
				for j in 3:
					draw_rect(Rect2(x-9,p.y-69+25*j,18,4),c)
			draw_arc(center,39,PI,TAU,40,INK,9)
			draw_arc(center,39,PI,TAU,40,c,2)
			center.y += roundf(sin(clock*2)*4)
			draw_circle(center,25,INK)
			draw_circle(center,22,c,false,2)
			for j in i+1:
				var pos := center+Vector2((j-i*.5)*10,0)
				draw_colored_polygon(PackedVector2Array([pos+Vector2.UP*12,pos+Vector2.RIGHT*4,pos+Vector2.DOWN*12,pos+Vector2.LEFT*4]),c)
		_glow(center,66,c,.36+.16*sin(clock*3))
