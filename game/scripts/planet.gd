extends RefCounted

const Biomes = preload("res://scripts/biomes.gd")
enum { FOREST, ICE, OCEAN, FORGE, ARCANE }
const TITLES = ["ESTUARY","FROST","OCEAN","FORGE","ARCANE"]
const TRIALS = [
	{name="TRIAL_NAME",call_key="TRIAL_CALL",hint="TRIAL_DODGE",phase="WARDEN_OPEN",warning="WARDEN_FAN",chest="PRIZE_GO",title="PRIZE_TITLE"},
	{name="FROST_NAME",call_key="FROST_TRIAL",hint="FROST_HINT",phase="FROST_PHASE",warning="FROST_BEAM",chest="FROST_CHEST",title="FROST_CHEST"},
	{name="OCEAN_NAME",call_key="OCEAN_TRIAL",hint="OCEAN_HINT",phase="OCEAN_PHASE",warning="OCEAN_RING",chest="OCEAN_CHEST",title="OCEAN_CHEST"},
	{name="FORGE_NAME",call_key="FORGE_TRIAL",hint="FORGE_HINT",phase="FORGE_PHASE",warning="FORGE_WALL",chest="FORGE_CHEST",title="FORGE_CHEST"},
	{name="ARCANE_NAME",call_key="ARCANE_TRIAL",hint="ARCANE_HINT",phase="ARCANE_PHASE",warning="ARCANE_SAFE",chest="ARCANE_CHEST",title="ARCANE_CHEST"},
]
const SEED_MASK = [0,0x3ab1,0x716d,0x54c39,0x6db28]
const RUNES = ["RUNE_DAWN","RUNE_DUSK","RUNE_NIGHT"]
# Stable spawn IDs are shared with the actor and loot systems.
enum Species { WALKER, GLIDER, EEL, JELLY, SCHOOL, RAM, DRONE, MOTH, SCRIBE }
const SITES = ["HATCHERY","OBSERVATORY","ARCHIVE"]
const GENERATOR = 2
const OLD_W = 512
const OLD_H = 144
const T = 16
const W = 4096
const H = 432
const HOME = W >> 1
const SHIFT = HOME - (OLD_W >> 1)
const CORE_TOP = H - 48
const HEART = Vector2i(HOME,H-23)
const POOL = H-16
const SEA = 38
const WATER = SEA+2
const ORIGIN = Vector2(HOME * T + 8, SEA * T)
const LANDER = ORIGIN + Vector2(-144, 0)
const BEACON = ORIGIN + Vector2(112, 0)
const DEFAULT_SEED = 73109
const AIR = 0
const EARTH = 1
const ROCK = 2
const COPPER = 3
const CRYSTAL = 4
const WOOD = 5
const BASALT = 6
const BEDROCK = 7
const ALLOY = 8
const GLASS = 9
const LAMP = 10
const PAD = 11
const IRON = 12
const SILVER = 13
const COBALT = 14
const TITANIUM = 15
const EMBER = 16
const RIME = 17
const MAGMA = 18
const NITROGEN = 19
const BRINE = 20
const PLASMA = 21
const INK = 22
const WATER_LIQUID = 23
const PACKED_ICE = 24
const SHELLSTONE = 25
const SLAG = 26
const RUNESTONE = 27
const LIQUID_HYDROGEN = 28
const PETROLEUM = 29
const SURFACE_BLOCKS = [EARTH,PACKED_ICE,SHELLSTONE,SLAG,RUNESTONE]
const BLOCK_COLORS = [Color("9feaff"),Color("ffe0a5"),Color("dc8052"),Color("c291ff")]
const LIQUIDS = {
	WATER_LIQUID:{item=29,density=1,fall=8,spread=5,damage=0,tint=Color("4eafe4")},
	MAGMA:{item=30,density=3,fall=4,spread=1,damage=28,hazard="HAZARD_HEAT",tint=Color("ff593b")},
	NITROGEN:{item=31,density=1,fall=8,spread=4,damage=12,hazard="HAZARD_COLD",tint=Color("7ceaff")},
	BRINE:{item=32,density=2,fall=5,spread=2,damage=20,hazard="HAZARD_BRINE",tint=Color("36dbcc")},
	PLASMA:{item=33,density=1,fall=9,spread=5,damage=22,hazard="GRID_POOL",tint=Color("ff9b46")},
	INK:{item=34,density=1,fall=3,spread=1,damage=16,hazard="RUNE_POOL",tint=Color("c266e6")},
	LIQUID_HYDROGEN:{item=41,density=0,fall=9,spread=5,damage=8,hazard="HAZARD_HYDROGEN",tint=Color("d9c8ff")},
	PETROLEUM:{item=42,density=0,fall=3,spread=1,damage=6,hazard="HAZARD_PETROLEUM",tint=Color("342b30")},
}
const ORE_COLORS = [Color("ddaa8a"),Color("f1f8ff"),Color("567aff"),Color("d494ff"),Color("ff462c"),Color("6cffe5")]
const DROPS = [-1, 2, 3, 10, 11, 4, 36, -1, 8, 9, 5, 7, 16, 17, 18, 19, 20, 21, -1, -1, -1, -1, -1, -1, 37, 38, 39, 40]
const HARDNESS = [0.0, 0.14, 0.26, 0.43, 0.48, 0.16, 0.36, 999.0, 0.25, 0.12, 0.08, 0.15, .41, .47, .52, .58, .63, .63, 0, 0, 0, 0, 0, 0, .16, .18, .22, .20]

# Only used at the old dimensions while reconstructing pre-expansion saves.
var cols := W
var rows := H
var mid := HOME
var heritage := -1
var attuned := false
var prize := Vector2i.ZERO
var prize_claimed := false
var trial: Dictionary:
	get: return TRIALS[kind]
var world_seed: int
var generation: int
var biomes: Biomes
var level: int:
	get: return biomes.level
var cells := PackedByteArray()
var liquid_amount := PackedByteArray()
var walls := PackedByteArray()
var surface := PackedInt32Array()
# Natural source bands are regenerated from the seed before loading edits.
var _core_sources := PackedByteArray()
var _sea_sources := PackedByteArray()
var _sea_floor := PackedInt32Array()
var trees := {}
var herbs := {}
var vaults: Array[Vector2i] = []
var opened := [false, false, false]
var defeated := {}
# Floor coordinate -> {tier, style (0 = freestanding), opened}.
var caches := {}
# Keep later loot structures out of the basins and their access shafts.
var _basin_bounds: Array[Rect2i] = []
const CACHE_COLORS = [Color("ffb75a"),Color("54eafb"),Color("f491ff")]
const CACHE_NAMES = ["CACHE_FIELD","CACHE_SURVEY","CACHE_RELIC"]
var nests: Array[Vector3i] = []
var kind := FOREST
var frost: bool:
	get: return kind==ICE
var ocean: bool:
	get: return kind==OCEAN

var forge: bool:
	get: return kind==FORGE
var arcane: bool:
	get: return kind==ARCANE
var frontier: bool:
	get: return forge or arcane
var currents: Array[Vector2i] = []
var rune_order: Array[int] = []

func next_rune() -> int:
	for i in rune_order:
		if not opened[i]:
			return i
	return -1

func field_at(p: Vector2) -> int:
	var tile := cell(p)
	for i in currents.size():
		var d := tile-currents[i]
		if absi(d.x)<=1 and d.y<0 and d.y>=(-3 if forge else -13):
			return i
	return -1

func field_phase(i: int, clock: float) -> float:
	return fposmod(clock+i*1.7,3.8)

func gravity() -> float:
	if frontier:
		return 1.18 if forge else .67
	return .80 if ocean else .48 if frost else 1.0

func title() -> String:
	return TranslationServer.translate(TITLES[kind])

func submerged(p: Vector2) -> bool:
	var tile := cell(p)
	if liquid_at(tile.x,tile.y)==AIR or falling(tile.x,tile.y):
		return false
	return p.y >= (tile.y+1)*T-liquid_height(tile.x,tile.y)

func liquid_height(x: int, y: int) -> int:
	return ceili(liquid_amount[y*cols+x]*float(T)/255)

func falling(x: int, y: int) -> bool:
	# The renderer asks once per visible liquid cell. Read the two IDs
	# once, retaining at() for out-of-bounds queries at world edges.
	var index := y*cols+x
	var inside_pair := x>=0 and x<cols and y>=0 and y+1<rows
	var below := cells[index+cols] if inside_pair else at(x,y+1)
	if below==AIR:
		return true
	if LIQUIDS.has(below):
		var amount := liquid_amount[index+cols]
		if amount>0 and amount<255:
			return true
		# A matching core source cannot drain sideways (_outlet). Only
		# fast-path the interior after testing the actual tile below.
		if inside_pair and y>=POOL and x>0 and x<cols-1 and not _core_sources.is_empty() \
				and below==cells[index] and below==_core_sources[(y-POOL)*cols+x]:
			return false
	return _outlet(x,y,cells[index] if inside_pair else at(x,y))!=0

# A floor alone cannot hold liquid. Follow the actual terrain to a bank
# or a lower outlet. Protected air (e.g. the lander) is never a bank.
# Return the distance to a spillway, zero for a bank, -1 for runoff.
func _bank(x: int, y: int, side: int) -> int:
	# Only finite spills need to look for a bank, within the simulation radius.
	var reach := mini(cols-2,48)
	for distance in range(1,reach+1):
		var nx := x+side*distance
		if solid(nx,y):
			return 0
		if at(nx,y)==LAMP or (at(nx,y)==AIR and protected(nx,y)):
			return -1
		if at(nx,y+1)==AIR:
			return distance
	return -1

const DISPERSE := 2

# Shared by movement, rendering and immersion so a drop cannot flash as a
# full tile or trigger swimming on the frame it hits a flat floor.
func _outlet(x: int, y: int, id: int) -> int:
	# Procedural ocean and core volumes are infinite sources. This also lets
	# the update path skip bank scans for their cells.
	if infinite_source_id(x,y)==id:
		return 0
	if liquid_amount[y*cols+x]==255 and at(x,y-1)!=AIR and at(x-1,y)!=AIR and at(x+1,y)!=AIR:
		return 0
	if at(x,y+1) in [AIR,LAMP,PAD,ALLOY,GLASS,WOOD] or protected(x,y):
		return DISPERSE
	var west := _bank(x,y,-1)
	var east := _bank(x,y,1)
	if west==0 and east==0:
		return 0
	if west>0 or east>0:
		return -1 if west>0 and (east<=0 or west<=east) else 1
	return DISPERSE

func shelter(p: Vector2) -> int:
	if ocean:
		for i in vaults.size():
			var offset := p-center(vaults[i])
			if absf(offset.x)<7.5*T and offset.y < -8 and offset.y > -8*T:
				return i
	return -1

func roof(x: int, end_y: int) -> int:
	# Weather asks for every visible column each frame.
	if x<0 or x>=cols:
		return 1 if end_y>=1 else -1
	for y in range(1,mini(end_y+1,H)):
		if y>=rows or solid_ids[cells[y*cols+x]]:
			return y
	return -1

static func cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / T), floori(p.y / T))

static func center(p: Vector2i) -> Vector2:
	return Vector2(p * T) + Vector2(8, 8)

static func inside(x: int, y: int) -> bool:
	return x >= 0 and x < W and y >= 0 and y < H

func at(x: int, y: int) -> int:
	if x < 0 or x >= cols or y >= rows:
		return BEDROCK
	if y < 0:
		return AIR
	return cells[y * cols + x]

# Collision rebuilds and the renderer scan thousands of byte IDs at once.
# Keep the per-ID rule shared with individual, bounds-checked queries.
static var solid_ids := _solid_ids()

static func _solid_ids() -> PackedByteArray:
	var flags := PackedByteArray()
	flags.resize(256)
	for id in flags.size():
		flags[id] = int(id!=AIR and id!=LAMP and not LIQUIDS.has(id))
	return flags

func solid(x: int, y: int) -> bool:
	return solid_ids[at(x,y)]!=0

func write(x: int, y: int, id: int) -> void:
	cells[y * cols + x] = id
	liquid_amount[y * cols + x] = 255 if LIQUIDS.has(id) else 0

func liquid_at(x: int, y: int) -> int:
	var id := at(x,y)
	return id if LIQUIDS.has(id) and liquid_amount[y*cols+x]>0 else AIR

func infinite_source_id(x: int, y: int) -> int:
	if x<1 or x>=cols-1 or y<1 or y>=rows-1:
		return AIR
	if y>=POOL and not _core_sources.is_empty():
		var id := _core_sources[(y-POOL)*cols+x]
		return id if LIQUIDS.has(id) else AIR
	if ocean and y>=WATER and not _sea_sources.is_empty() and y<_sea_floor[x] and _sea_sources[(y-WATER)*cols+x]==WATER_LIQUID:
		return WATER_LIQUID
	return AIR

func _fluid_move(x: int, y: int, nx: int, ny: int, id: int, limit: int) -> int:
	if nx<1 or nx>=cols-1 or ny<1 or ny>=rows-1:
		return 0
	var from := y*cols+x
	var to := ny*cols+nx
	var target := int(cells[to])
	if target!=AIR and target!=id:
		if ny<=y or not LIQUIDS.has(target) or int(LIQUIDS[id].density)<=int(LIQUIDS[target].density):
			return 0
		if liquid_amount[from]==255 and liquid_amount[to]==255:
			cells[to]=id
			cells[from]=target
			return 255
		return 0
	if target==AIR and protected(nx,ny):
		return 0
	var moved := mini(limit,mini(int(liquid_amount[from]),255-int(liquid_amount[to])))
	if moved<=0:
		return 0
	if target==AIR:
		cells[to]=id
	liquid_amount[to] += moved
	# A natural outlet can supply its neighbours without draining itself.
	# Otherwise alternating updates leave seams of partial fill after a stroke.
	if infinite_source_id(x,y)!=id:
		liquid_amount[from] -= moved
		if liquid_amount[from]==0:
			cells[from]=AIR
	return moved

func simulate_liquids(tick: int, center_x: int, center_y: int) -> void:
	# Bottom-up order limits each fall to one cell per step. A checkerboard
	# pass keeps freshly transferred liquid from travelling twice sideways.
	var left := maxi(1,center_x-48)
	var right := mini(cols-2,center_x+48)
	for y in range(mini(rows-2,center_y+48),maxi(0,center_y-48),-1):
		var source_row := y>=POOL or (ocean and y>=WATER and (y-WATER)*cols<_sea_sources.size())
		for x in range(left+posmod(left+y+tick,2),right+1,2):
			var index := y*cols+x
			if source_row and liquid_amount[index]<255:
				var source_id := infinite_source_id(x,y)
				if source_id!=AIR and (cells[index]==source_id or (cells[index]==AIR and not protected(x,y))):
					cells[index] = source_id
					liquid_amount[index] = 255
			if liquid_amount[index]==0:
				continue
			var id := int(cells[index])
			# Full, surrounded cells cannot fall, exchange density or spread.
			if liquid_amount[index]==255 and cells[index+cols]==id and liquid_amount[index+cols]==255 \
					and liquid_amount[index-1]==255 and liquid_amount[index+1]==255 \
					and (cells[index-cols]!=AIR or (source_row and infinite_source_id(x,y)==id)):
				continue
			var spec: Dictionary = LIQUIDS[id]
			if _fluid_move(x,y,x,y+1,id,int(spec.fall)*32)>0:
				continue
			var outlet := _outlet(x,y,id)
			if outlet==DISPERSE:
				write(x,y,AIR)
				continue
			if outlet!=0:
				_fluid_move(x,y,x+outlet,y,id,255)
				continue
			var first := 1 if (tick & 2)==0 else -1
			for side in [first,-first]:
				var difference := int(liquid_amount[index])-int(liquid_amount[index+side])
				if difference>1:
					_fluid_move(x,y,x+side,y,id,mini(difference>>1,int(spec.spread)*8))

func protected(x: int, y: int) -> bool:
	if x <= 0 or x >= W - 1 or y >= H - 1 or y < 1:
		return true
	if prize!=Vector2i.ZERO and absi(x-prize.x)<=1 and y>=prize.y-3 and y<=prize.y:
		return true
	if not caches.is_empty():
		for dx in range(-1,2):
			for dy in 3:
				var floor_tile := Vector2i(x+dx,y+dy)
				if caches.has(floor_tile) and not caches[floor_tile].opened:
					return true
	if generation == GENERATOR and abs(x-HOME)<=3 and y >= HEART.y-5 and y<=HEART.y:
		return true
	if y >= SEA - 6 and y <= SEA:
		var dx := x - HOME
		if abs(dx) <= 1 or abs(dx + 9) <= 4 or (kind==FOREST and abs(dx - 7) <= 2):
			return true
	for v in vaults:
		if ocean and abs(x-v.x)<=9 and y>=v.y-10 and y<=v.y:
			return true
		if abs(x - v.x) <= 1 and y >= v.y - 2 and y <= v.y:
			return true
	return false

func touches(x: int, y: int) -> bool:
	return solid(x-1, y) or solid(x+1, y) or solid(x, y-1) or solid(x, y+1)

func wall(x: int, y: int) -> int:
	return walls[y * W + x] if inside(x,y) else AIR

func anchored(x: int, y: int) -> bool:
	return touches(x,y) or wall(x-1,y) != 0 or wall(x+1,y) != 0 or wall(x,y-1) != 0 or wall(x,y+1) != 0

func _field(offset: int, frequency: float) -> FastNoiseLite:
	var field := FastNoiseLite.new()
	field.seed = world_seed + offset
	field.frequency = frequency
	field.fractal_octaves = 3
	return field

func biome(x: int, y: int) -> Biomes.Region:
	return biomes.at(x,y)

func generate(value: int, world_id := FOREST, revision := GENERATOR, place_loot := true) -> void:
	kind = world_id
	generation = revision
	heritage = -1
	attuned = false
	prize = Vector2i.ZERO
	prize_claimed = false
	cols = W if revision == GENERATOR else OLD_W
	rows = H if revision == GENERATOR else OLD_H
	mid = cols >> 1
	trees.clear()
	herbs.clear()
	vaults.clear()
	nests.clear()
	opened.fill(false)
	defeated.clear()
	caches.clear()
	_basin_bounds.clear()
	currents.clear()
	rune_order.clear()
	biomes = Biomes.new(value,frost,cols,rows,revision == 0,ocean,kind if frontier else 0)
	world_seed = value
	cells.resize(cols * rows)
	cells.fill(AIR)
	liquid_amount.resize(cols * rows)
	liquid_amount.fill(0)
	walls.resize(cols * rows)
	walls.fill(AIR)
	surface.resize(cols)
	_core_sources.clear()
	_sea_sources.clear()
	_sea_floor.clear()
	if ocean:
		_seabed()
	elif generation:
		_landscape()
		_islands()
	if frontier:
		_frontier()
	elif ocean:
		_outposts()
	elif frost:
		_glacier()
	else:
		_forest()
	if generation == GENERATOR:
		# Raised ponds change surface[] above the sea. The water below them
		# still belongs to the ocean, down to the original seabed.
		if ocean:
			_sea_floor = surface.duplicate()
		_water_systems()
		_minerals()
		_core()
		if ocean:
			_reef_life()
		else:
			_patrols()
			if frontier:
				for i in nests.size():
					var flying := nests[i].z==Species.GLIDER
					if forge:
						nests[i].z = Species.DRONE if flying else Species.RAM
					else:
						nests[i].z = Species.MOTH if flying else Species.SCRIBE
	elif generation:
		_wildlife()
	for x in [0,cols-1]:
		for y in rows:
			write(x,y,BEDROCK)

	if generation==GENERATOR and place_loot:
		scatter_caches(true)
	if generation==GENERATOR:
		_core_sources = cells.slice(POOL*cols)
		if ocean:
			var deepest := WATER
			for depth in _sea_floor:
				deepest = maxi(deepest,depth)
			_sea_sources = cells.slice(WATER*cols,deepest*cols)

func scatter_caches(fresh: bool) -> void:
	caches.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed ^ 0x49576
	# The first field case is within walking distance of the lander.
	if kind==FOREST:
		for dx in range(19,34):
			var x := HOME-dx
			if _cache_site(Vector2i(x,surface[x]),0,fresh):
				break
	# Sample one floor per sector. Keep rims between sectors for spacing.
	for band in range(6):
		var span := 60 if band==0 else 92
		for left in range(0,W-span+1,span):
			var style := rng.randi_range(1,2) if rng.randf()<.39 else 0
			for attempt in 34:
				var x := left+rng.randi_range(10,span-10)
				var y := surface[x] if not band else 66+(band-1)*62+rng.randi_range(6,42)
				if not band and not ocean and rng.randf()<.25:
					var top := roof(x,surface[x]-10)
					if top>7:
						y = top
				if band:
					if y<surface[x]+17:
						continue
					for offset in 14:
						if solid(x,y) and not solid(x,y-1):
							break
						y += 1
				if absi(x-HOME)<56 and y<SEA+38:
					continue
				if _cache_site(Vector2i(x,y),style if attempt<24 else 0,fresh):
					break

func _cache_site(p: Vector2i, style: int, fresh: bool) -> bool:
	if p.y<8 or p.y>=CORE_TOP-3 or not solid(p.x,p.y) or not clear_above(p.x,p.y):
		return false
	for v in vaults:
		if absi(p.x-v.x)<18 and absi(p.y-v.y)<21:
			return false
	for other: Vector2i in caches:
		if p.distance_squared_to(other)<18*18:
			return false
	for bounds in _basin_bounds:
		if bounds.has_point(p):
			return false
	var radius := 4 if style else 1
	for x in range(p.x-radius,p.x+radius+1):
		if absi(p.y-surface[x])<7 and (trees.has(x) or herbs.has(x)):
			return false
		for y in range(p.y-(7 if style else 3),p.y+1):
			var id := at(x,y)
			if wall(x,y) or id in [ALLOY,GLASS,PAD,LAMP,WOOD,BEDROCK]:
				return false
			if not fresh and y<p.y and id!=AIR:
				return false
			if y==p.y and (not fresh or not style) and absi(x-p.x)<=1 and not solid(x,y):
				return false
	if style and fresh:
		# Do not put a beam or floor through an existing spawn.
		for nest in nests:
			if absi(nest.x-p.x)<=5 and nest.y>=p.y-6 and nest.y<=p.y+2:
				return false
		# Keep both doors open, with a hatch in the centre of the roof.
		for x in range(p.x-4,p.x+5):
			var dx := absi(x-p.x)
			for y in range(p.y-6,p.y):
				if not ocean or y>=surface[x]:
					write(x,y,AIR)
			write(x,p.y,ALLOY)
			if dx>=2:
				write(x,p.y-6,GLASS if dx==3 else ALLOY)
			if dx==4:
				write(x,p.y-5,ALLOY)
	var tier := 2 if p.y>=254 else 1 if p.y>=139 or biome(p.x,p.y).level>=4 or style else 0
	caches[p] = {"tier":tier,"style":style,"opened":false}
	return true

func _seabed() -> void:
	var shelves := _field(613,.023)
	var caves := _field(17,.041)
	var ore := _field(26,.135)
	# Keep the first dive short; the two more distant pressure domes sit deeper.
	vaults.assign([Vector2i(HOME+28,SEA+26),Vector2i(HOME-64,SEA+53),Vector2i(HOME+108,SEA+88)])
	for x in W:
		var zone := biomes.regions[biomes.land[x]]
		var dx := absi(x-HOME)
		var depth := 30 if zone.kind==Biomes.CORAL else 55 if zone.kind==Biomes.KELP else 94
		var floor_y := SEA+depth+roundi(shelves.get_noise_1d(x)*23+sin(x*.14)*3)
		if dx<17:
			floor_y = SEA+22+roundi(sin(x*.5)*3)
		for v in vaults:
			var distance := absi(x-v.x)
			floor_y = roundi(lerpf(v.y,floor_y,smoothstep(14,26,distance)))
		# A concrete pier with open water and support legs underneath.
		if x>=HOME-15 and x<=HOME+6:
			for y in range(SEA,SEA+2):
				write(x,y,ALLOY)
			if x in [HOME-14,HOME-5,HOME+5]:
				# Leave a swim-through below the pier so the sea remains connected.
				for y in range(WATER,floor_y):
					if y<WATER+8 or y>=WATER+12:
						write(x,y,ALLOY)
		surface[x] = floor_y
		for y in range(WATER,floor_y):
			if at(x,y)==AIR:
				write(x,y,WATER_LIQUID)
		for y in range(floor_y,CORE_TOP):
			var d := y-floor_y
			if d>7 and absf(caves.get_noise_2d(x,y*1.4))>.31:
				continue
			var id := SHELLSTONE if d<3 else ROCK if d<38 else BASALT
			var seam := ore.get_noise_2d(x,y)
			if d>=2 and seam>.42:
				id = CRYSTAL
			elif d>=2 and d<98 and seam<-.47:
				id = COPPER
			write(x,y,id)
		write(x,H-1,BEDROCK)
	# At steep shelf edges a neighbouring column can expose a cave
	# directly to open water. Seal these edges before simulation starts.
	for x in range(1,W-1):
		for y in range(surface[x],maxi(surface[x-1],surface[x+1])):
			if at(x,y)==AIR:
				write(x,y,ROCK)
	biomes.paint_sea(surface,WATER,CORE_TOP)

func _water_systems() -> void:
	if not ocean and kind==FOREST:
		# Keep the marked descent clear. Cut steps down to an open pond
		# and line the bottom even where the original ground contained caves.
		var cx := mid+120
		var bottom := surface[cx]+4
		for x in range(cx-6,cx+7):
			bottom = maxi(bottom,surface[x]+2)
		for x in range(cx-6,cx+7):
			var bed := bottom-maxi(0,absi(x-cx)-3)
			trees.erase(x)
			herbs.erase(x)
			for y in range(mini(surface[x],bed),bottom+1):
				write(x,y,ROCK if y>=bed else WATER_LIQUID if y>=bottom-2 else AIR)
			# The water surface is the exposed top of the two-cell pond.
			surface[x] = bottom-2
	# Keep generated liquid basins separate from sites and resolve their liquid
	# from the world seed so a newly created planet is reproducible.
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed ^ 0x51a7e
	# Draw without replacement so each planet has all eight liquids.
	var liquids := LIQUIDS.keys()
	# Disjoint bands reserve the landing district and all story sites (HOME +/- 180).
	var shores: Array[int] = []
	for band in [Vector2i(180,1180),Vector2i(1430,HOME-190),Vector2i(2680,3680)]:
		var cx := rng.randi_range(band.x,band.y)
		shores.append(cx)
		_surface_pool(cx,liquids.pop_at(rng.randi_range(0,liquids.size()-1)),rng.randi_range(7,9))
	for band in [Vector2i(100,760),Vector2i(880,1540),Vector2i(1660,HOME-190),
			Vector2i(HOME+190,HOME+660),Vector2i(3220,3880)]:
		# Shift a conflicting shaft within its band, clear of the shore.
		var cx := rng.randi_range(band.x,band.y)
		for shore in shores:
			if absi(cx-shore)<40:
				cx = shore+40 if shore+40<=band.y else shore-40
		var ground := surface[cx]
		for x in range(cx-8,cx+9):
			ground = maxi(ground,surface[x])
		var top := rng.randi_range(maxi(SEA+78,ground+20),CORE_TOP-26)
		_underground_pool(cx,top,liquids.pop_at(rng.randi_range(0,liquids.size()-1)))

func _surface_pool(cx: int, liquid: int, radius: int) -> void:
	# Open 13-17 by 6 pools. On Thalune even the bed is above sea level.
	var top := WATER-7 if ocean else surface[cx]+1
	_basin_bounds.append(Rect2i(cx-radius-13,top-8,2*radius+27,30))
	for x in range(cx-radius-8,cx+radius+9):
		var edge := absi(x-cx)-radius
		var rim := top-1+maxi(0,edge-1)
		if not ocean and edge>1:
			rim = clampi(surface[x],top-edge,top+edge-2)
		trees.erase(x)
		herbs.erase(x)
		var bottom := WATER-1 if ocean else maxi(top+6,surface[x])
		for y in range(mini(surface[x],rim-5),bottom+1):
			var id := AIR
			if edge<0:
				if y>=top:
					id = liquid if y<top+6 else ROCK
			elif y>=rim:
				id = ROCK
			write(x,y,id)
		surface[x] = top if edge<0 else rim

func _underground_pool(cx: int, top: int, liquid: int) -> void:
	# A three-cell shaft opens directly into the chamber. Leave a mineable
	# seabed cap so the ocean cannot flood it before the player arrives.
	_basin_bounds.append(Rect2i(cx-13,0,27,top+18))
	for x in range(cx-8,cx+9):
		var dx := absi(x-cx)
		for y in range(top-5,top+10):
			if dx>=7 or y==top-5 or y>=top+8 or (dx==6 and y==top+7):
				write(x,y,ROCK)
			else:
				write(x,y,liquid if y>=top else AIR)
	# Flatten the hatch across steep biome boundaries. The two side
	# columns keep adjacent seawater out of the shaft on vertical cliffs.
	var entrance := surface[cx]
	for x in range(cx-2,cx+3):
		entrance = mini(entrance,surface[x])
	for x in range(cx-2,cx+3):
		trees.erase(x)
		herbs.erase(x)
		if ocean:
			surface[x] = entrance
			write(x,entrance,EARTH)
		if absi(x-cx)<=1:
			for y in range(entrance+int(ocean),top):
				write(x,y,AIR)
		elif ocean:
			for y in range(entrance+1,top-5):
				write(x,y,ROCK)

func _outposts() -> void:
	for v in vaults:
		for dx in range(-9,10):
			var x := v.x+dx
			write(x,v.y,ALLOY)
			# Open the crown for vertical entry. Both side doors clear the full suit.
			if absi(dx)>2:
				var roof_y := v.y-10+roundi(5*pow(absf(dx)/9.0,2))
				write(x,roof_y,GLASS if absi(dx)<8 else ALLOY)
				if absi(dx)==9:
					write(x,v.y-4,ALLOY)

func _reef_life() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed ^ 0x17a5
	for x in range(10,W-10,12):
		var depth := surface[x]-WATER
		var species := 3 if rng.randf()<.32 else 4
		var y := WATER+rng.randi_range(5,maxi(5,depth-5))
		if depth>10 and clear_above(x,y) and not protected(x,y):
			nests.append(Vector3i(x,y,species))
		if x%36==10 and depth>21 and abs(x-HOME)>44:
			y = surface[x]-rng.randi_range(4,14)
			if clear_above(x,y) and not protected(x,y):
				nests.append(Vector3i(x,y,2))
	# A school and a breathing jelly guide the player to the first hatch.
	nests.append(Vector3i(HOME+14,WATER+6,4))
	nests.append(Vector3i(HOME+23,WATER+10,3))
	for x in range(12,W-12,32):
		for y in range(surface[x]+16,CORE_TOP-5,52):
			for offset in range(0,36,3):
				var row := y+offset
				if row>=CORE_TOP:
					break
				if clear_above(x,row) and solid(x,row):
					nests.append(Vector3i(x,row-1,2))
					break
		if absi(x-HOME)>17:
			nests.append(Vector3i(x,POOL-11,2))

func core_ore() -> int:
	return [EMBER,RIME,CRYSTAL,TITANIUM,CRYSTAL][kind]

func _frontier() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed ^ 0x83135
	if forge:
		vaults.assign([Vector2i(HOME+14,SEA),Vector2i(HOME-58,SEA),Vector2i(HOME+82,SEA+26)])
		# A service ramp descends into the generator hall. Vent strips pulse out of sync.
		for j in 42:
			var x: int = HOME+48+j
			var y := SEA+mini(26,j)
			for row in range(y-7,y):
				write(x,row,AIR)
			write(x,y,ALLOY)
		for dx in [-78,-41,-25,32,68]:
			var v := Vector2i(HOME+dx,SEA+maxi(dx-48,0))
			currents.append(v)
			for x in range(v.x-1,v.x+2):
				write(x,v.y,ALLOY)
	else:
		vaults.assign([Vector2i(HOME+13,SEA),Vector2i(HOME-41,SEA-8),Vector2i(HOME+63,SEA-18)])
		rune_order.assign([0,1,2] if rng.randi()%2 else [0,2,1])
		for dx in [-34,40,56]:
			var x: int = HOME+dx
			currents.append(Vector2i(x,SEA-7 if dx==56 else surface[x]))
		for x in range(HOME+42,HOME+59):
			write(x,SEA-7,ROCK)
			if x%3:
				write(x,SEA-6,CRYSTAL)
	for v in vaults:
		for x in range(v.x-5,v.x+6):
			for y in range(v.y-7,v.y):
				write(x,y,AIR)
			write(x,v.y,ALLOY if forge else ROCK)
			if arcane:
				for d in range(1,6-absi(x-v.x)):
					write(x,v.y+d,CRYSTAL if d==3 else ROCK)
		if v!=vaults[0]:
			nests.append(Vector3i(v.x-4,v.y,0))
			nests.append(Vector3i(v.x+4,v.y-4,1))
	for x in range(12,W-10,16):
		var distance := absi(x-HOME)
		if distance<24 or (x>HOME+44 and x<HOME+94):
			continue
		var fly := rng.randi_range(0,1)
		if clear_above(x,surface[x]):
			nests.append(Vector3i(x,surface[x]-fly*4,fly))
		if distance>120 and rng.randf()<.32:
			currents.append(Vector2i(x,surface[x]))

func _legacy_forest() -> void:
	var hills := _field(1, 0.016)
	var veins := _field(17, 0.162)
	var gems := _field(88, 0.129)
	var voids := _field(131, 0.046)
	for x in cols:
		var dx := x - mid
		var height := roundi(14 * hills.get_noise_1d(x) + 3 * sin(x * 0.085))
		height = roundi(height * smoothstep(17.0, 42.0, absf(dx)))
		if dx >= -27 and dx <= -14:
			height = -1 if dx >= -17 else -2
		if dx >= 12 and dx <= 25:
			height = mini(4, 1 + int((dx - 12) / 6.0))
		if dx == 0:
			height = 0
		surface[x] = clampi(SEA + height, SEA - 17, SEA + 16)
		for y in range(surface[x], rows - 1):
			var depth := y - surface[x]
			if depth > 5 and (abs(dx) > 24 or depth > 13):
				if absf(voids.get_noise_2d(x, y * 1.42)) < 0.125:
					continue
			var id := EARTH if depth <= 4 + int(sin(x * .44) * 2.0) else ROCK
			if depth > 36:
				id = BASALT
			if depth >= 2 and veins.get_noise_2d(x, y) > 0.42:
				id = COPPER
			elif depth >= 4 and gems.get_noise_2d(x, y) > (0.52 if depth < 11 else 0.41):
				id = CRYSTAL
			write(x, y, id)
		write(x, rows-1, BEDROCK)

func _forest() -> void:
	if not generation:
		_legacy_forest()
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed
	# An accessible first vein, a winding descent and three signal rooms.
	for j in range(34):
		var floor_y := _ramp(j)
		for y in range(floor_y - 5, floor_y):
			write(mid + 17 + j, y, AIR)
		write(mid + 17 + j, floor_y, ROCK)
		var column := mid+17+j
		if surface[column] >= floor_y-5:
			surface[column] = floor_y
			if j < 6:
				write(column,floor_y,EARTH)
	for p in [Vector3i(-6, 3, COPPER), Vector3i(4, 2, COPPER),
			Vector3i(11, 5, CRYSTAL), Vector3i(-14, 4, CRYSTAL), Vector3i(21, 8, CRYSTAL)]:
		for off in [Vector2i(-1, 0), Vector2i.ZERO, Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, -1)]:
			var tx: int = mid + p.x + off.x
			var ty: int = SEA + p.y + off.y
			if at(tx, ty) != AIR:
				write(tx, ty, p.z)
	# The core needs six copper. The first marked vein must suffice on every seed.
	if generation:
		write(mid+5,SEA+3,COPPER)
	for p in [Vector2i(48, 20), Vector2i(-86, 11), Vector2i(122, 46)]:
		var v: Vector2i = Vector2i(mid, SEA) + p
		vaults.append(v)
		for x in range(v.x - 5, v.x + 6):
			for y in range(v.y - 6, v.y):
				write(x, y, AIR)
			write(x, v.y, ALLOY)
		nests.append(Vector3i(v.x-4, v.y, 0))
		nests.append(Vector3i(v.x+4, v.y-3, 1))
	trees[mid-15] = 0
	trees[mid+15] = 1
	herbs[mid+3] = true
	herbs[mid-12] = true
	for dir in [-1, 1]:
		var dist := 24
		while dist < mid - 4:
			var x: int = mid + dist * dir
			var kind := 0 if dist < 70 else (2 if dir < 0 else 4)
			if generation:
				kind = biomes.regions[biomes.land[x]].kind * 2
			var species := kind + rng.randi_range(0, 1)
			if (dir == -1 or dist > 29) and solid(x,surface[x]):
				trees[x] = species
			if generation and kind == 2:
				dist += rng.randi_range(5,8)
			elif generation and kind == 4:
				dist += rng.randi_range(13,20)
			else:
				dist += rng.randi_range(6,13)
	for x in range(4, cols-4):
		if abs(x-mid) > 19 and not trees.has(x) and rng.randf() < 0.092 and solid(x,surface[x]):
			herbs[x] = true
	for x in range(15, cols-7, 13):
		if abs(x-mid) > 22:
			var fly := int(rng.randf() > 0.62)
			nests.append(Vector3i(x, surface[x] - 4 * fly, fly))

func _legacy_glacier() -> void:
	var hills := _field(23,.026)
	var veins := _field(57,.133)
	var fissures := _field(83,.049)
	for x in cols:
		var dx := x-mid
		var contour := 11*hills.get_noise_1d(x) + 4*sin(dx*.098)
		surface[x] = SEA+roundi(contour*smoothstep(17,41,absf(dx)))
		for y in range(surface[x],rows-1):
			var depth := y-surface[x]
			if depth > 6 and absf(fissures.get_noise_2d(x*1.75,y)) < .16:
				continue
			var id := EARTH if depth < 2 else ROCK if depth < 19 else BASALT
			var vein := veins.get_noise_2d(x,y)
			if depth >= 2 and vein > .31:
				id = CRYSTAL
			elif depth >= 4 and vein < -.46:
				id = COPPER
			write(x,y,id)
		write(x,rows-1,BEDROCK)

func _glacier() -> void:
	if not generation:
		_legacy_glacier()
	# A ground tutorial, a low-gravity staircase and a buried resonator.
	vaults.assign([Vector2i(mid+7,SEA),Vector2i(mid-46,SEA-14),Vector2i(mid+62,SEA+17)])
	for j in 3:
		var base := Vector2i(mid-19-9*j,SEA-4-3*j)
		for x in range(base.x-3,base.x+4):
			write(x,base.y,ROCK)
			if abs(x-base.x) < 2:
				write(x,base.y+1,CRYSTAL)
	for v in vaults:
		for x in range(v.x-4,v.x+5):
			for y in range(v.y-6,v.y):
				write(x,y,AIR)
			write(x,v.y,ALLOY)
	for i in range(27):
		var x := mid+62-i
		var y := SEA+17-i
		for dy in range(-5,0):
			write(x,y+dy,AIR)
		if i>4 and y>=surface[x]:
			write(x,y,ROCK)
	for x in range(12,cols-8,17):
		if abs(x-mid)>22:
			nests.append(Vector3i(x,surface[x]-4,1))

# Each surface profile has its own relief. Crossfade at contacts before rounding to tiles.
func _profile(kind: int, x: int, n: float) -> float:
	match kind:
		Biomes.YARD: return 2*roundf(n*2)
		Biomes.FOUNDRY: return 4*roundf(.6+1.4*n+sin(x*.06))
		Biomes.COILFIELD: return 2*roundf(3*n-2*absf(sin(x*.11)))
		Biomes.SCRIPTORIUM: return 6*n+sin(x*.15)*2
		Biomes.IRIS: return 6+5*n+sin(x*.08)*4
		Biomes.OBELISK: return 6*n-10*pow(absf(sin(x*.07)),5)
		Biomes.TIDEWOOD: return 5 + n*3 + sin(x*.12)
		Biomes.HILL: return -5 + 2*roundf(n*4 + 1.8*sin(x*.13))
		Biomes.ICE: return 4 + 2*roundf(n*1.6)
		Biomes.SPINE: return -3 - 10*absf(sin(x*.116)) + 6*n
		Biomes.SNOW: return 4*n + sin(x*.13)*2
		_: return 11*n + 3*sin(x*.085)

func _landscape() -> void:
	var hills := _field(1,.016)
	var veins := _field(17,.133)
	var gems := _field(88,.117)
	var voids := _field(131,.038)
	for x in cols:
		var dx := x-mid
		var area := biomes.regions[biomes.land[x]]
		var n := hills.get_noise_1d(x)
		var contour := _profile(area.kind,x,n)
		var contact := area.start if x-area.start < 10 else area.end
		if contact > 0 and contact < cols and abs(x-contact) <= 10:
			var a := biomes.regions[biomes.land[contact-1]]
			var b := biomes.regions[biomes.land[contact]]
			contour = lerpf(_profile(a.kind,x,n),_profile(b.kind,x,n),smoothstep(-10,10,x-contact))
		var h := roundi(contour*smoothstep(17,45,absf(dx)))
		if frontier:
			# Level approaches for the power grid; two open ravines below the floating shrines.
			h = roundi(h*smoothstep(96,120,absf(dx)))
			if arcane and absi(dx)>18 and absi(dx)<94:
				h += roundi(4*smoothstep(18,31,absf(dx))*(1.0-smoothstep(82,94,absf(dx))))
		elif frost and dx >= -51 and dx < 0:
			h = maxi(h,-1) # Clearance under the tuning platforms.
		elif not frost:
			if dx >= -27 and dx <= -14:
				h = -1 if dx >= -17 else -2
			if dx >= 12 and dx <= 25:
				h = mini(4,1+int((dx-12)/6.0))
			if abs(dx+86) <= 6:
				h = mini(h,3) # Keep the second pod under a solid roof.
			if dx >= 17 and dx <= 50:
				var ramp := _ramp(dx-17)-SEA
				if h >= ramp-5:
					h = ramp
		surface[x] = SEA + clampi(h,-15,13)
	biomes.paint(surface)
	var topsoil: int = SURFACE_BLOCKS[kind]
	for x in cols:
		for y in range(surface[x],CORE_TOP if generation==GENERATOR else rows-1):
			var index := y*cols+x
			var kind := biomes.regions[biomes.ids[index]].kind
			var d := y-surface[x]
			if d > 5 and (abs(x-mid)>24 or d>13) and _hollow(voids,kind,x,y):
				continue
			var soil := 2 if frost or kind == Biomes.HILL else 6 if kind == Biomes.TIDEWOOD else 4
			var id := topsoil if d < soil else BASALT if d>36 else ROCK
			var copper := .36 if kind == Biomes.MINE else .55 if frost else .49
			var crystal := .34 if kind in [Biomes.PRISM,Biomes.DEEP] else .43 if frost else .52
			if d >= 2 and d < 145 and veins.get_noise_2d(x,y)>copper:
				id = COPPER
			elif d >= 4 and d < 215 and gems.get_noise_2d(x,y)>crystal:
				id = CRYSTAL
			cells[index] = id
		write(x,rows-1,BEDROCK)

func _ramp(j: int) -> int:
	return SEA + 2 + j if j < 3 else SEA + 3 + roundi(j*.52)

func _hollow(field: FastNoiseLite, kind: int, x: int, y: int) -> bool:
	match kind:
		Biomes.CONDUIT: return y%21<6 or (x+int(y/42.0)*15)%53<5
		Biomes.TURBINE: return (x%32-16)**2+(y%26-13)**2 < 96 or y%26<4
		Biomes.CRYPT: return absf(field.get_noise_2d(x*.68,y*1.5))<.15
		Biomes.PALIMPSEST: return field.get_noise_2d(x*1.3,y*.55)>.04+sin(x*.14)*.16
		Biomes.MINE: return absf(field.get_noise_2d(x*.68,y*1.35)) < .165
		Biomes.ROOT: return field.get_noise_2d(x*.64,y) > .09 + .12*sin(y*.41)
		Biomes.DEEP: return absf(field.get_noise_2d(x*1.2,y*.45)) < .22
		Biomes.PRISM: return field.get_noise_2d(x*.92,y*.92) > .08
		Biomes.CHASM: return absf(field.get_noise_2d(x*1.45,y*.38)) < .19
		Biomes.BRINE: return field.get_noise_2d(x*.62,y*1.25) < -.05 + .15*cos(y*.36)
		_: return false

func _islands() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed ^ 0x175ba
	for area in biomes.regions:
		if area.layer != 0:
			continue
		var x := area.start + rng.randi_range(10,17)
		while x < area.end-5:
			var radius := mini(rng.randi_range(5,12),mini(x-area.start-2,area.end-x-2))
			if abs(x-mid) > radius + (104 if frontier else 24) and not (frost and x<mid and x+radius>=mid-52):
				_island(rng,x,radius,area.kind)
			x += radius + rng.randi_range(17,26)

func _island(rng: RandomNumberGenerator, cx: int, radius: int, kind: int) -> void:
	var cap := rng.randi_range(10,21)
	for x in range(cx-radius,cx+radius+1):
		cap = mini(cap,surface[x]-13)
	for x in range(cx-radius,cx+radius+1):
		var f := 1.0-absf(x-cx)/radius
		var top := cap
		var thick := 1
		match kind:
			Biomes.GANTRY:
				write(x,top,ALLOY)
				if (x-cx)%6==0:
					write(x,top+1,GLASS)
				continue
			Biomes.CLOISTER:
				top -= roundi(f*1.7)
				thick += roundi(f*f*8)
			Biomes.GARDEN:
				top -= roundi(2*f)
				thick += roundi(5*f)
			Biomes.REEF:
				top -= 2 if f>.6 else 0
				thick += roundi(3*f)
			Biomes.FLOE:
				thick += int(f>.25)
			Biomes.AURORA:
				top -= roundi(4*f)
				thick += roundi(6*f)
		for i in thick:
			var id := EARTH if i==0 else ROCK
			if i>0 and rng.randf() < .24:
				id = COPPER if kind == Biomes.REEF else CRYSTAL
			write(x,top+i,id)

func clear_above(x: int, y: int) -> bool:
	for dx in range(-1,2):
		for dy in range(-3,0):
			var id := at(x+dx,y+dy)
			if ocean and id==WATER_LIQUID and y+dy>=WATER and y+dy<surface[x+dx]:
				continue
			if solid_ids[id] or id>=MAGMA:
				return false
	return true

func _wildlife() -> void:
	# A few gliders high up and one patrol per cavern, away from the landing site.
	for area in biomes.regions:
		if area.layer == 1:
			continue
		var placed := false
		for x in range(area.start+12,area.end-8,4):
			if abs(x-mid) < 54:
				continue
			var first := 6 if area.layer == 0 else surface[x]+14
			var last := surface[x]-8 if area.layer == 0 else rows-3
			for y in range(first,last):
				if biome(x,y)!=area or not solid(x,y) or not clear_above(x,y):
					continue
				var fly := area.layer == 0 or frost
				nests.append(Vector3i(x,y-int(fly),int(fly)))
				placed = true
				break
			if placed:
				break

# Survey mode may move the pilot, but never changes the terrain to make room.
func landing(tile: Vector2i) -> Vector2i:
	if ocean and tile.y>=WATER and tile.y<CORE_TOP:
		for v in vaults:
			if (tile-v).length() <= 9:
				return v
		# A clear patch of water is a valid survey target, even without a floor.
		if clear_above(tile.x,tile.y):
			return tile
	var area := biome(tile.x,tile.y)
	var best := Vector2i(-1,-1)
	var score := INF
	var y_min := CORE_TOP if area.layer==3 else 4
	var y_max := SEA+20 if area.layer<2 else rows-1
	for radius in [24,80,maxi(cols,rows)]:
		var left := maxi(2,maxi(area.start-16,tile.x-radius))
		var right := mini(cols-2,mini(area.end+16,tile.x+radius+1))
		for x in range(left,right):
			for y in range(maxi(y_min,tile.y-radius),mini(y_max,tile.y+radius+1)):
				var distance := Vector2i(x,y).distance_squared_to(tile)
				if distance>=score or not solid(x,y) or solid(x,y-1):
					continue
				if biome(x,y)!=area or not clear_above(x,y):
					continue
				best = Vector2i(x,y)
				score = distance
		if score<=radius*radius:
			break
	return best

static func terrain(id: int) -> bool:
	return id in [EARTH,ROCK,BASALT] or (id>=PACKED_ICE and id<=RUNESTONE)

static func mineral(id: int) -> bool:
	return id==COPPER or id==CRYSTAL or (id>=IRON and id<=RIME)

static func dig_time(id: int, y: int, tier: int) -> float:
	var base: float = HARDNESS[id]
	if not mineral(id) and not terrain(id):
		return base
	var pressure := clampf((y-SEA-15)/335.0,0,1)
	return base * (1.0+pressure*2.7) / [1.0,1.65,2.65][tier]

func _minerals() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed ^ 0x9e071
	# Short, branching veins, with overlap as players descend from one seam to the next.
	for spec in [[IRON,12,126,1850],[SILVER,38,202,1340],[COBALT,92,286,1870],
		[TITANIUM,178,342,1600],[core_ore(),276,345,720]]:
		for i in spec[3]:
			var cx := rng.randi_range(5,W-6)
			var cy := SEA+rng.randi_range(spec[1],spec[2])
			for j in rng.randi_range(5,13):
				var x := cx + rng.randi_range(-2,2)
				var y := cy + rng.randi_range(-1,1)
				if at(x,y) in [ROCK,BASALT] and not protected(x,y):
					write(x,y,spec[0])
	# A seam beyond the first pod gives every seed a path to the reinforced pick.
	var iron_y := vaults[0].y+2 if ocean else SEA+20
	var iron_x := vaults[0].x+3 if ocean else HOME+54
	for x in range(iron_x,iron_x+5):
		for y in range(iron_y,iron_y+2):
			write(x,y,IRON)

func _core() -> void:
	var field := _field(855,.022)
	var special := core_ore()
	var liquid: int = [MAGMA,NITROGEN,BRINE,PLASMA,INK][kind]
	for x in range(1,W-1):
		var dx := absi(x-HOME)
		var ceiling := CORE_TOP+6+roundi(5*field.get_noise_1d(x))
		var floor_y := POOL+3+roundi(8*field.get_noise_1d(x+300)+4*sin(x*.085))
		if dx<25:
			floor_y = H-6
			ceiling = CORE_TOP+3
		if absf(field.get_noise_1d(x+200))>.14 and dx>7:
			for y in range(CORE_TOP,ceiling):
				write(x,y,BASALT)
		for y in range(mini(POOL,floor_y),H-1):
			var id := liquid if y<floor_y else BASALT
			if id==BASALT and field.get_noise_2d(x*5,y*6)>.38:
				id = special
			write(x,y,id)
		# Central sanctuary, plus stepping stones over the thermal sea.
		if dx<=9:
			for y in range(HEART.y,POOL+4):
				var id := BASALT if y>HEART.y else ROCK
				var seam := HEART.y+2+roundi(1.2*sin(x*1.5))
				if dx>3 and dx<9 and (y==seam or (y==seam+1 and dx%2==0)):
					id = special
				write(x,y,id)
		elif dx>=13 and (dx-13)%18 < 9:
			var top := POOL-4-roundi(3*field.get_noise_1d(x))
			for y in range(top,top+3):
				write(x,y,special if y==top+1 and (dx-13)%18<3 else BASALT)

func _patrols() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed ^ 0x375c
	for area in biomes.regions:
		if area.layer==0:
			var tile := landing(Vector2i((area.start+area.end)>>1,10))
			if tile.x>0 and abs(tile.x-HOME)>55:
				nests.append(Vector3i(tile.x,tile.y-1,1))
	# One cave patrol per sector. Tighten the spacing as the rock gets denser.
	for y in range(SEA+24,CORE_TOP,32):
		var span := 58 if y<144 else 44 if y<260 else 34
		for x in range(4,W-span,span):
			for attempt in 26:
				var tx := x+rng.randi_range(0,span-1)
				var ty := y+rng.randi_range(0,30)
				if ty>=CORE_TOP or (abs(tx-HOME)<55 and ty<SEA+35):
					continue
				if not solid(tx,ty) or not clear_above(tx,ty):
					continue
				var fly := rng.randi_range(0,1)
				nests.append(Vector3i(tx,ty-fly,fly))
				break
	for x in range(20,W-4,36):
		if abs(x-HOME)>20:
			nests.append(Vector3i(x,POOL-12,1))

# Carry the original district into the larger atlas. Only the old bedrock borders go.
func inherit_district(old) -> void:
	heritage = old.generation
	var offset := biomes.regions.size()
	for area: Biomes.Region in old.biomes.regions:
		area.start += SHIFT
		area.end += SHIFT
		biomes.regions.append(area)
	for x in range(1,OLD_W-1):
		var tx := x+SHIFT
		surface[tx] = old.surface[x]
		trees.erase(tx)
		herbs.erase(tx)
		if old.trees.has(x):
			trees[tx] = old.trees[x]
		if old.herbs.has(x):
			herbs[tx] = true
		for y in OLD_H-1:
			var dst := y*W+tx
			var src := y*OLD_W+x
			cells[dst] = old.cells[src]
			liquid_amount[dst] = old.liquid_amount[src]
			walls[dst] = old.walls[src]
			biomes.ids[dst] = offset+old.biomes.ids[src]
	var outside := nests
	nests = []
	for n: Vector3i in old.nests:
		nests.append(n+Vector3i(SHIFT,0,0))
	for n in outside:
		if n.x<=SHIFT or n.x>=SHIFT+OLD_W-1 or n.y>=OLD_H:
			nests.append(n)
