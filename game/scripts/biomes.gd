extends RefCounted

# Region IDs identify individual tracts. Kind is the ecology, shared by distant tracts.
enum { VALE, TIDEWOOD, HILL, SNOW, ICE, SPINE,
	MINE, ROOT, DEEP, PRISM, CHASM, BRINE, GARDEN, REEF, FLOE, AURORA, CALDERA, CRYO,
	ATOLL, CORAL, KELP, TRENCH, VENTS, HADAL,
	YARD, FOUNDRY, COILFIELD, CONDUIT, TURBINE, GANTRY, DYNAMO,
	SCRIPTORIUM, IRIS, OBELISK, PALIMPSEST, CRYPT, CLOISTER, ECLIPSE }
const KEYS = ["VALE", "TIDEWOOD", "HILL", "SNOW", "ICE", "SPINE",
	"MINE", "ROOT", "DEEP", "PRISM", "CHASM", "BRINE", "GARDEN", "REEF", "FLOE", "AURORA", "CALDERA", "CRYO",
	"ATOLL","CORAL","KELP","TRENCH","VENTS","HADAL",
	"YARD","FOUNDRY","COILFIELD","CONDUIT","TURBINE","GANTRY","DYNAMO",
	"SCRIPTORIUM","IRIS","OBELISK","PALIMPSEST","CRYPT","CLOISTER","ECLIPSE"]
const ACCENT = [Color("ff8060"),Color("5fe7ad"),Color("ee90d9"),Color("a2e3ff"),Color("3ed8cf"),Color("b095ff"),
	Color("ffa653"),Color("6dea9c"),Color("539eff"),Color("c296ff"),Color("54b8ff"),Color("72ffda"),
	Color("bce872"),Color("ffb456"),Color("99eaff"),Color("f09dff"),Color("ff7641"),Color("6cedff"),
	Color("ffdb8a"),Color("ff978b"),Color("69f7b4"),Color("87baff"),Color("bf91ff"),Color("63ffdf"),
	Color("ffae54"),Color("ff7240"),Color("63dbff"),Color("8facd2"),Color("fb9060"),Color("f9d874"),Color("59eeff"),
	Color("b190ff"),Color("ee99b9"),Color("83f3c3"),Color("b878fb"),Color("8484de"),Color("ffd894"),Color("ea77ff")]
const LAYERS = ["BIOME_SKY", "BIOME_SURFACE", "BIOME_CAVE", "BIOME_CORE","BIOME_SEA"]
const LEVELS = [2, 5, 4, 6, 7]

class Region:
	var kind: int
	var level: int
	var layer: int
	var start: int
	var end: int

	func _init(type: int, rank: int, zone: int, left: int, right: int) -> void:
		kind = type
		level = rank
		layer = zone
		start = left
		end = right

var regions: Array[Region] = []
var ids := PackedByteArray()
var land := PackedByteArray()
var sky := PackedByteArray()
var upper := PackedByteArray()
var lower := PackedByteArray()
var mantle: Array[PackedByteArray] = []
var width: int
var height: int
var level: int
var rng := RandomNumberGenerator.new()
var warp := FastNoiseLite.new()

func _init(value: int, ice: bool, w: int, h: int, legacy: bool, ocean := false, frontier := 0) -> void:
	width = w
	height = h
	level = LEVELS[int(ice)]
	ids.resize(w*h)
	rng.seed = value ^ 0x4ab18
	warp.seed = value ^ 0xa369
	warp.frequency = .014
	warp.fractal_octaves = 2
	if frontier:
		level = LEVELS[frontier]
		var metal := frontier==3
		var terrain := [YARD,FOUNDRY,COILFIELD] if metal else [SCRIPTORIUM,IRIS,OBELISK]
		var bands := _shuffle_caves(terrain,35)
		for i in 3:
			bands[16+i] = terrain[(i+2)%3]
		land = _bands(bands,1)
		for count in [29,24,20,17,14]:
			mantle.append(_bands(_shuffle_caves([CONDUIT,TURBINE] if metal else [CRYPT,PALIMPSEST],count),2))
		sky = _bands([GANTRY if metal else CLOISTER],0)
		regions.append(Region.new(DYNAMO if metal else ECLIPSE,level+1,3,0,w))
		return
	if ocean:
		level = LEVELS[2]
		regions.append(Region.new(ATOLL,level-1,1,0,w))
		var coast := _shuffle_caves([CORAL,KELP,TRENCH],39)
		coast[18] = KELP
		coast[19] = CORAL
		coast[20] = TRENCH
		land = _bands(coast,4)
		# Keep the three research sites inside their own water masses on every seed.
		for i in [19,20]:
			var edge := (width>>1)+(-47 if i==19 else 47)
			var prev := regions[i]
			var following := regions[i+1]
			prev.end = edge
			following.start = edge
			for x in range(prev.start,following.end):
				land[x] = i if x<edge else i+1
		regions.append(Region.new(VENTS,level,2,0,w))
		regions.append(Region.new(HADAL,level+1,3,0,w))
		return
	if legacy:
		_legacy(ice)
		return
	# Roll contiguous bands independently, then bend the subsurface contacts in paint().
	var middle := SNOW if ice else VALE
	var a := ICE if ice else TIDEWOOD
	var b := SPINE if ice else HILL
	if rng.randi() % 2:
		var swap := a
		a = b
		b = swap
	if w > 512:
		_expanded(ice,middle,a,b)
		return
	# The two outer tracts can return to the native forest or snowfield.
	var west := middle if value % 3 == 0 else b
	var east := middle if (value >> 4) % 3 == 0 else a
	land = _bands([west,a,middle,b,east],1)
	var caves := [PRISM,CHASM,BRINE] if ice else [MINE,ROOT,DEEP]
	upper = _bands(_shuffle_caves(caves,rng.randi_range(5,6)),2)
	lower = _bands(_shuffle_caves(caves,rng.randi_range(3,4)),2)
	var islands := [FLOE,AURORA] if ice else [GARDEN,REEF]
	if not ice and rng.randi() % 2:
		islands.reverse()
	var clouds := []
	for i in rng.randi_range(4,6):
		clouds.append(islands[i%2])
	sky = _bands(clouds,0)
	if ice and regions[sky[(w>>1)-46]].kind != FLOE:
		for area in regions:
			if area.layer == 0:
				area.kind = FLOE if area.kind == AURORA else AURORA

# Draw without replacement until each ecology has a home. Avoid back-to-back repeats.
func _shuffle_caves(caves: Array, count: int) -> Array:
	var bag := caves.duplicate()
	var result := []
	while result.size() < count:
		if bag.is_empty():
			bag = caves.duplicate()
			bag.erase(result.back())
		result.append(bag.pop_at(rng.randi_range(0,bag.size()-1)))
	return result

func _bands(kinds: Array, layer: int) -> PackedByteArray:
	var band := PackedByteArray()
	var left := 0
	for i in kinds.size():
		var right := width
		if i < kinds.size()-1:
			var jitter := 11 if kinds.size() == 6 else 17
			right = roundi(width*(i+1.0)/kinds.size())+rng.randi_range(-jitter,jitter)
		var delta := rng.randi_range(-1,1)
		if layer == 1 and i == kinds.size() >> 1:
			delta = -1
		elif layer == 2 and i == 2 and not upper.is_empty():
			delta = 1
		for x in range(left,right):
			band.append(regions.size())
		regions.append(Region.new(kinds[i],maxi(1,level+delta),layer,left,right))
		left = right
	return band

func _expanded(ice: bool, middle: int, a: int, b: int) -> void:
	var surface := [middle]
	for i in 15:
		surface.push_front(a if i%2==0 else b if rng.randi()%2 else middle)
		surface.push_back(b if i%2==0 else a if rng.randi()%2 else middle)
	land = _bands(surface,1)
	var caves := [PRISM,CHASM,BRINE] if ice else [MINE,ROOT,DEEP]
	for count in [29,24,20,17,14]:
		mantle.append(_bands(_shuffle_caves(caves,count),2))
	var clouds := []
	var start := rng.randi_range(0,1)
	for i in 27:
		clouds.append(([FLOE,AURORA] if ice else [GARDEN,REEF])[(i+start)%2])
	sky = _bands(clouds,0)
	regions[sky[(width>>1)-46]].kind = FLOE if ice else GARDEN
	regions.append(Region.new(CRYO if ice else CALDERA,level+1,3,0,width))

func paint(surface: PackedInt32Array) -> void:
	# A single lookup for generation, monsters, chart, renderer and player HUD.
	for x in width:
		var ceiling := surface[x] - 9
		var roots := surface[x] + 7 + roundi(3*warp.get_noise_1d(x))
		if not mantle.is_empty():
			var start := 0
			for y in range(roots):
				ids[y*width+x] = sky[x] if y<=ceiling else land[x]
			start = roots
			for i in mantle.size():
				var end := height-48 if i==4 else 106+i*70 + roundi(17*warp.get_noise_1d(x+300+i*120))
				for base in range(start,end,4):
					var bend := roundi(17*warp.get_noise_2d(x,base*1.6))
					var id := mantle[i][clampi(x+bend,0,width-1)]
					for y in range(base,mini(base+4,end)):
						ids[y*width+x] = id
				start = end
			for y in range(start,height):
				ids[y*width+x] = regions.size()-1
			continue
		var seam := 92 + roundi(24*warp.get_noise_1d(x+300))
		for y in height:
			var id := land[x]
			if y <= ceiling:
				id = sky[x]
			elif y >= roots:
				var bend := roundi(16*warp.get_noise_2d(x,y*1.6))
				id = upper[clampi(x+bend,0,width-1)] if y < seam else lower[clampi(x-bend,0,width-1)]
			ids[y*width+x] = id

func paint_sea(surface: PackedInt32Array, waterline: int, core: int) -> void:
	for x in width:
		for y in range(waterline,core):
			ids[y*width+x] = land[x] if y<surface[x]+7 else regions.size()-2
		for y in range(core,height):
			ids[y*width+x] = regions.size()-1

func at(x: int, y: int) -> Region:
	return regions[ids[clampi(y,0,height-1)*width+clampi(x,0,width-1)]]

# Original save files have different terrain, species boundaries and no wild sky islands.
func _legacy(ice: bool) -> void:
	for kind in [VALE,TIDEWOOD,HILL,MINE,DEEP,SNOW,ICE,FLOE]:
		var layer := 0 if kind == FLOE else 2 if kind in [MINE,DEEP,ICE] else 1
		regions.append(Region.new(kind,level,layer,0,width))
	for x in width:
		var dx := x - (width >> 1)
		var id := 5 if ice else 1 if dx < -70 else 2 if dx > 70 else 0
		land.append(id)
		for y in height:
			var d := y - 38
			if ice:
				ids[y*width+x] = 6 if d > 5 else 7 if d < -5 else id
			else:
				ids[y*width+x] = 4 if d >= 36 else 3 if d > 6 else id
