extends RefCounted

const Planet = preload("res://scripts/planet.gd")
const NAMES = ["ITEM_PICK", "ITEM_RIFLE", "ITEM_SOIL", "ITEM_ROCK", "ITEM_WOOD", "ITEM_LAMP", "ITEM_MEDKIT", "ITEM_PAD",
	"ITEM_PLATE", "ITEM_GLASS", "ITEM_COPPER", "ITEM_CRYSTAL", "ITEM_CORE", "ITEM_JET", "ITEM_FRUIT", "ITEM_LENS",
	"ITEM_IRON", "ITEM_SILVER", "ITEM_COBALT", "ITEM_TITANIUM", "ITEM_EMBER", "ITEM_RIME", "ITEM_DRILL", "ITEM_PHASE",
	"ITEM_CARAPACE", "ITEM_FEELER", "ITEM_ELECTROCYTE", "ITEM_COIL", "ITEM_SIGIL",
	"LIQUID_WATER", "LIQUID_MAGMA", "LIQUID_NITROGEN", "LIQUID_BRINE", "LIQUID_PLASMA", "LIQUID_INK",
	"ITEM_LIQUID_MODULE", "ITEM_BASALT", "ITEM_PACKED_ICE", "ITEM_SHELLSTONE", "ITEM_SLAG", "ITEM_RUNESTONE",
	"LIQUID_HYDROGEN", "LIQUID_PETROLEUM"]
const BASALT = 36
const TILES = {2:Planet.EARTH, 3:Planet.ROCK, 4:Planet.WOOD, 5:Planet.LAMP,
	7:Planet.PAD, 8:Planet.ALLOY, 9:Planet.GLASS, BASALT:Planet.BASALT,
	37:Planet.PACKED_ICE, 38:Planet.SHELLSTONE, 39:Planet.SLAG, 40:Planet.RUNESTONE,
	10:Planet.COPPER, 11:Planet.CRYSTAL, 16:Planet.IRON, 17:Planet.SILVER,
	18:Planet.COBALT, 19:Planet.TITANIUM, 20:Planet.EMBER, 21:Planet.RIME}
const SELECTABLE = [0,1,2,3,4,5,6,7,8,9,BASALT,37,38,39,40,10,11,16,17,18,19,20,21]
const RECIPES = [
	{"id":12, "count":1, "cost":{10:6, 11:4}, "info":"DESC_CORE"},
	{"id":5, "count":4, "cost":{11:1, 4:1}, "info":"DESC_LAMP"},
	{"id":6, "count":2, "cost":{14:2}, "info":"DESC_MEDKIT"},
	{"id":7, "count":2, "cost":{10:2, 3:4}, "info":"DESC_PAD"},
	{"id":8, "count":8, "cost":{10:1, 3:3}, "info":"DESC_PLATE"},
	{"id":9, "count":6, "cost":{11:1, 3:2}, "info":"DESC_GLASS"},
	{"id":13, "count":1, "cost":{10:8, 11:5, 15:1}, "info":"DESC_JET"},
	{"id":22, "count":1, "cost":{16:6, 10:3}, "info":"DESC_DRILL"},
	{"id":23, "count":1, "cost":{22:1, 18:6, 19:4}, "info":"DESC_PHASE"},
	{"id":35, "count":1, "cost":{16:4, 18:3, 11:5}, "info":"DESC_LIQUID_MODULE"},
]
# Item and weapon indices are persistent. Append new entries, never reorder.
const CARAPACE = 24
const FEELER = 25
const ELECTROCYTE = 26
const COIL = 27
const SIGIL = 28
const LIQUID_WATER = 29
const LIQUID_MAGMA = 30
const LIQUID_NITROGEN = 31
const LIQUID_BRINE = 32
const LIQUID_PLASMA = 33
const LIQUID_INK = 34
const LIQUID_MODULE = 35
const LIQUID_HYDROGEN = 41
const LIQUID_PETROLEUM = 42
const LIQUID_BLOCKS = {LIQUID_WATER:Planet.WATER_LIQUID,LIQUID_MAGMA:Planet.MAGMA,
	LIQUID_NITROGEN:Planet.NITROGEN,LIQUID_BRINE:Planet.BRINE,LIQUID_PLASMA:Planet.PLASMA,
	LIQUID_INK:Planet.INK,LIQUID_HYDROGEN:Planet.LIQUID_HYDROGEN,LIQUID_PETROLEUM:Planet.PETROLEUM}
const LASER = 1
const SEEK = 2
const PHASE = 4
const CHAIN = 8
const ECHO = 16
const ARC_GUN = 9
const INK_GUN = 10
const SEEK_ARC = 11
const PHASE_INK = 12
const CONFLUENCE = 13
const GUNS = [
	{"name":"ITEM_RIFLE", "info":"ARM_ION", "hue":Color("61eafb"), "damage":23, "pellets":1, "flags":0,
		"energy":7, "delay":.17, "speed":485, "reach":403, "pitch":1.0, "cost":{}},
	{"name":"GUN_BLOOM", "info":"ARM_BLOOM", "hue":Color("ffac55"), "damage":17, "pellets":5, "flags":0,
		"energy":13, "delay":.42, "speed":430, "reach":240, "pitch":.72, "cost":{10:4,4:5,CARAPACE:2}},
	{"name":"GUN_PRISM", "info":"ARM_PRISM", "hue":Color("ff6d8d"), "damage":53, "pellets":1, "flags":LASER,
		"energy":14, "delay":.32, "speed":0, "reach":490, "pitch":1.46, "cost":{16:5,11:3,14:2,FEELER:2}},
	{"name":"GUN_KITE", "info":"ARM_KITE", "hue":Color("77ff9e"), "damage":35, "pellets":1, "flags":SEEK,
		"energy":9, "delay":.24, "speed":330, "reach":470, "pitch":1.2, "cost":{17:4,14:3,FEELER:3}},
	{"name":"GUN_SHUNT", "info":"ARM_SHUNT", "hue":Color("bf95ff"), "damage":54, "pellets":1, "flags":PHASE,
		"energy":12, "delay":.3, "speed":555, "reach":365, "pitch":.87, "cost":{18:5,11:6,4:8,CARAPACE:5}},
	{"name":"GUN_FLOCK", "info":"ARM_FLOCK", "hue":Color("ffe67b"), "damage":26, "pellets":5, "flags":SEEK,
		"energy":22, "delay":.53, "speed":360, "reach":420, "pitch":1.11, "cost":{19:5,20:3,14:5,FEELER:5,CARAPACE:4}},
	{"name":"GUN_RIFT", "info":"ARM_RIFT", "hue":Color("5bffdf"), "damage":99, "pellets":1, "flags":LASER|PHASE,
		"energy":21, "delay":.43, "speed":0, "reach":520, "pitch":.61, "cost":{19:6,21:3,14:4,FEELER:3,ELECTROCYTE:5}},
	{"name":"GUN_WISP", "info":"ARM_WISP", "hue":Color("f592ff"), "damage":64, "pellets":1, "flags":PHASE|SEEK,
		"energy":16, "delay":.36, "speed":345, "reach":440, "pitch":.94, "cost":{18:6,19:3,20:2,FEELER:4,CARAPACE:3}},
	{"name":"GUN_ORBIT", "info":"ARM_ORBIT", "hue":Color("73bcff"), "damage":68, "pellets":1, "flags":SEEK|LASER,
		"energy":17, "delay":.34, "speed":0, "reach":480, "pitch":1.32, "cost":{17:6,19:4,21:2,FEELER:4,ELECTROCYTE:2}},
	{"name":"GUN_ARC", "info":"ARM_ARC", "hue":Color("ffb63c"), "damage":39, "pellets":1, "flags":CHAIN,
		"energy":10, "delay":.25, "speed":510, "reach":355, "pitch":.78, "cost":{16:6,10:4,COIL:4}},
	{"name":"GUN_INK", "info":"ARM_INK", "hue":Color("e092ff"), "damage":37, "pellets":1, "flags":ECHO,
		"energy":12, "delay":.34, "speed":330, "reach":392, "pitch":1.38, "cost":{17:4,11:6,SIGIL:4}},
	{"name":"GUN_CIRCUIT", "info":"ARM_CIRCUIT", "hue":Color("69f4fb"), "damage":62, "pellets":1, "flags":CHAIN|SEEK,
		"energy":17, "delay":.32, "speed":395, "reach":450, "pitch":.65, "cost":{19:5,18:6,COIL:8,FEELER:3}},
	{"name":"GUN_SCRIPT", "info":"ARM_SCRIPT", "hue":Color("ff7db1"), "damage":56, "pellets":1, "flags":ECHO|PHASE,
		"energy":18, "delay":.4, "speed":475, "reach":453, "pitch":1.52, "cost":{19:5,21:4,SIGIL:8,11:6}},
	{"name":"GUN_CONFLUENCE", "info":"ARM_CONFLUENCE", "hue":Color("ffe983"), "damage":73, "pellets":1, "flags":CHAIN|ECHO,
		"energy":23, "delay":.47, "speed":430, "reach":440, "pitch":.56, "cost":{19:8,20:4,21:4,COIL:10,SIGIL:10}},
]
const SOURCES = {4:"SRC_WOOD",14:"SRC_FRUIT",10:"SRC_COPPER",11:"SRC_TIDE",16:"SRC_IRON",17:"SRC_SILVER",
	18:"SRC_COBALT",19:"SRC_TITANIUM",20:"SRC_EMBER",21:"SRC_RIME",CARAPACE:"SRC_SHELL",FEELER:"SRC_RAY",ELECTROCYTE:"SRC_EEL",
	COIL:"SRC_COIL",SIGIL:"SRC_SIGIL"}
const Gear = preload("res://scripts/gear.gd")
var gear := Gear.new()
const FIRST_HYBRID = 5
var hybrids := false
# Derived from the physical boss chests, including those on inactive planets.
var forge_print := false
var arcane_print := false

func sealed(id: int) -> bool:
	if weapons[id] or id<FIRST_HYBRID or id in [ARC_GUN,INK_GUN]:
		return false
	return not hybrids or (id in [SEEK_ARC,CONFLUENCE] and not forge_print) \
		or (id in [PHASE_INK,CONFLUENCE] and not arcane_print)

var weapons := []
var equipped := 0
var pick_width := 1
var counts := PackedInt32Array([1, 1, 12, 8, 10, 5, 3, 2, 0, 0, 0, 0, 0, 0, 0, 0])

func _init() -> void:
	counts.resize(NAMES.size())
	weapons.resize(GUNS.size())
	weapons.fill(false)
	weapons[0] = true

static func pick_tier(items: PackedInt32Array) -> int:
	return 2 if items[23] else 1 if items[22] else 0

func tier() -> int:
	return pick_tier(counts)

func max_width() -> int:
	return tier()+1

func cycle_width() -> void:
	pick_width = pick_width % max_width()+1

func pick_id() -> int:
	return 21+tier() if tier()>0 else 0

func locked(idx: int, repaired: bool) -> bool:
	var id: int = RECIPES[idx].id
	if id >= 22:
		if id == LIQUID_MODULE:
			return counts[id] > 0
		return tier() >= id-21
	return (id == 12 and repaired) or (id in [12,13] and counts[id] > 0)

func can_make(idx: int, repaired: bool) -> bool:
	if idx < 0 or idx >= RECIPES.size() or locked(idx, repaired):
		return false
	var cost: Dictionary = RECIPES[idx].cost
	for id: int in cost:
		if counts[id] < cost[id]:
			return false
	return true

func make(idx: int, repaired: bool) -> bool:
	if not can_make(idx,repaired):
		return false
	var recipe: Dictionary = RECIPES[idx]
	for id: int in recipe.cost:
		counts[id] -= recipe.cost[id]
	counts[recipe.id] += recipe.count
	if recipe.id in [22,23]:
		pick_width = max_width()
	return true

func label(id: int) -> String:
	return GUNS[equipped].name if id==1 else NAMES[pick_id() if id==0 else id]

func energy_cost(id: int, harmonic: bool) -> int:
	return GUNS[id].energy - (3 if harmonic else 0)

func can_forge(id: int) -> bool:
	if id<0 or id>=GUNS.size() or weapons[id] or sealed(id):
		return false
	var cost: Dictionary = GUNS[id].cost
	for item: int in cost:
		if counts[item]<cost[item]:
			return false
	return true

func equip(id: int) -> bool:
	if id<0 or id>=GUNS.size():
		return false
	if not weapons[id]:
		if not can_forge(id):
			return false
		var cost: Dictionary = GUNS[id].cost
		for item: int in cost:
			counts[item] -= cost[item]
		weapons[id] = true
	equipped = id
	return true

# Each site has its own roll: visiting other sites or reloading cannot change it.
func contents(world: Planet, point: Vector2i) -> Dictionary:
	var cache: Dictionary = world.caches[point]
	var rng := RandomNumberGenerator.new()
	rng.seed = world.world_seed ^ (point.x*1000003+point.y*9176)
	var tier: int = cache.tier
	var ores: Array = [[10,11,16],[16,17,18],[18,19,Planet.DROPS[world.core_ore()]]][tier]
	var ore: int = ores[rng.randi_range(0,2)]
	var part: int = COIL if world.forge else SIGIL if world.arcane else ELECTROCYTE if world.ocean else FEELER if world.frost else rng.randi_range(CARAPACE,FEELER)
	var plant := 4 if rng.randf()<.4 else 14
	var items := {ore:rng.randi_range(2,4)+tier, plant:rng.randi_range(1,3), part:rng.randi_range(1,2)+tier}
	var weapon := 0
	if rng.randf()<[.12,.22,.35][tier]+(.18 if cache.style else 0.0):
		weapon = rng.randi_range(1+tier*2,ARC_GUN-1 if tier==2 else 2+tier*2)
	if world.frontier and weapon:
		weapon = ARC_GUN if world.forge else INK_GUN
	if weapon and sealed(weapon):
		# Keep the material roll; a sealed relic pays crystals instead of a gun.
		items[11] = items.get(11,0)+5
		weapon = 0
	return {"items":items,"weapon":weapon}

func boss_loot(kind: int) -> Dictionary:
	if kind==Planet.FOREST:
		hybrids = true
	if kind==Planet.FORGE:
		forge_print = true
	if kind==Planet.ARCANE:
		arcane_print = true
	var items: Dictionary = [{20:6,19:4},{21:6,19:4},{ELECTROCYTE:4,18:6},{COIL:12,19:6},{SIGIL:12,17:6}][kind]
	var preferred: int = [FIRST_HYBRID,8,7,SEEK_ARC if hybrids else ARC_GUN,PHASE_INK if hybrids else INK_GUN][kind]
	var pool := range(FIRST_HYBRID,ARC_GUN) if hybrids else range(1,FIRST_HYBRID)
	if kind in [Planet.FORGE,Planet.ARCANE]:
		pool = [ARC_GUN if kind==Planet.FORGE else INK_GUN]
	if not sealed(preferred) and not weapons[preferred]:
		pool.push_front(preferred)
	var gun := 0
	for id in pool:
		if not weapons[id]:
			gun = id
			weapons[id] = true
			break
	items[11] = 8 if gun else 20
	for item: int in items:
		counts[item] += items[item]
	return {"boss":true,"tier":2,"weapon":gun,"salvaged":false,"items":items}

func collect(world: Planet, point: Vector2i) -> Dictionary:
	if not world.caches.has(point) or world.caches[point].opened:
		return {}
	var loot := contents(world,point)
	world.caches[point].opened = true
	loot.salvaged = false
	if loot.weapon:
		if weapons[loot.weapon]:
			loot.salvaged = true
			loot.items[11] = loot.items.get(11,0)+5
		else:
			weapons[loot.weapon] = true
	for id: int in loot.items:
		counts[id] += loot.items[id]
	return loot
