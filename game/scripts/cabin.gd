extends RefCounted

const Inventory = preload("res://scripts/inventory.gd")
const Planet = preload("res://scripts/planet.gd")

# Persist stable furniture IDs. Fixed stations and bulkheads are never removable.
enum { EMPTY, HELM, LOCKER, PHOTO, HATCH, BULKHEAD, FERN, SOFA, BENCH, CLINIC, GARDEN, GALLERY, LANTERN, BOOKS, PROJECTOR }
const TITLES = ["CAB_EMPTY","CAB_HELM","CAB_LOCKER","CAB_PHOTO","CAB_HATCH","CAB_EXTEND",
	"CAB_FERN","CAB_SOFA","CAB_BENCH","CAB_CLINIC","CAB_GARDEN","CAB_GALLERY","CAB_LANTERN","CAB_BOOKS","CAB_PROJECTOR"]
const FIXED = {0:HELM,1:LOCKER,3:PHOTO,5:HATCH}
const COSTS = {
	FERN:{2:2,4:2}, SOFA:{4:4,24:1}, BENCH:{8:4,10:3}, CLINIC:{9:3,11:2,16:2},
	GARDEN:{2:4,9:2,4:3}, GALLERY:{8:4,9:2}, LANTERN:{5:1,10:2}, BOOKS:{4:4,11:1}, PROJECTOR:{}
}
const EXPANSIONS = [{8:8,9:4,16:3},{27:3,28:3,9:4}]
const CARGO = [2,3,4,5,6,7,8,9,10,11,14,15,16,17,18,19,20,21,24,25,26,27,28,36,37,38,39,40]
const MAX_COUNT = 10000000
const HARVEST_TIME = 60.0
const STEP = 72
const CREW = ["CREW_CANOPY","CREW_FROST","CREW_TIDE","CREW_SMITH","CREW_QUILL"]
const CONTRACTS = [
	{want=4,amount=4,give=8,quantity=8}, {want=11,amount=3,give=9,quantity=6},
	{want=14,amount=2,give=6,quantity=4}, {want=16,amount=4,give=27,quantity=3},
	{want=17,amount=3,give=28,quantity=3}
]
const BARTER = [
	{want=3,amount=6,give=4,quantity=2}, {want=10,amount=3,give=11,quantity=1},
	{want=4,amount=3,give=14,quantity=1}, {want=10,amount=4,give=16,quantity=1},
	{want=11,amount=3,give=17,quantity=1}
]
enum { UNREAD, FORK, ARCHIVE, COMPARE, COMPLETE }
var inside := false
var x := 284.0
var slots := PackedInt32Array([HELM,LOCKER,FERN,PHOTO,SOFA,HATCH,EMPTY,BULKHEAD])
var stock := PackedInt32Array()
var cargo := PackedInt32Array()
var crew := PackedInt32Array([0,0,0,0,0]) # 0 available, 1 helped, 2 aboard
var visits := PackedInt32Array([0,0,0,0,0]) # One bit per local landmark
var chapter := UNREAD
var crop := -1.0
var lamp_on := true

func _init() -> void:
	stock.resize(TITLES.size())
	cargo.resize(Inventory.NAMES.size())

static func center(index: int) -> int:
	return 68+index*STEP

func level() -> int:
	return (slots.size()-8)/4

func station() -> int:
	return clampi(roundi((x-68)/STEP),0,slots.size()-1)

func advance(dt: float) -> void:
	if crop>=0 and slots.has(GARDEN):
		crop = minf(HARVEST_TIME,crop+dt)

func can_pay(bag: Inventory, cost: Dictionary) -> bool:
	for id: int in cost:
		if bag.counts[id]<cost[id]:
			return false
	return true

func _pay(bag: Inventory, cost: Dictionary) -> void:
	for id: int in cost:
		bag.counts[id] -= cost[id]

func expand(bag: Inventory) -> bool:
	if level()>=EXPANSIONS.size():
		return false
	var cost: Dictionary = EXPANSIONS[level()]
	if not can_pay(bag,cost):
		return false
	_pay(bag,cost)
	slots[slots.size()-1] = EMPTY
	slots.append_array(PackedInt32Array([EMPTY,EMPTY,EMPTY,BULKHEAD]))
	return true

func movable(index: int) -> bool:
	return index>=0 and index<slots.size()-1 and not FIXED.has(index)

func available(id: int) -> bool:
	if id==PROJECTOR:
		return chapter==COMPLETE
	return COSTS.has(id)

func install(bag: Inventory, index: int, id: int) -> bool:
	if not movable(index) or slots[index]==id:
		return false
	if id!=EMPTY:
		if not available(id):
			return false
		if stock[id]>0:
			stock[id] -= 1
		elif id==PROJECTOR or not can_pay(bag,COSTS[id]):
			return false
		else:
			_pay(bag,COSTS[id])
	if slots[index]!=EMPTY:
		stock[slots[index]] += 1
	slots[index] = id
	return true

func transfer(bag: Inventory, id: int, amount: int) -> bool:
	# Positive moves into the hold, negative moves back into the pack.
	if id not in CARGO or amount==0 or absi(amount)>MAX_COUNT:
		return false
	var held := bag.counts[id]-amount
	var stored := cargo[id]+amount
	if mini(held,stored)<0 or maxi(held,stored)>MAX_COUNT:
		return false
	bag.counts[id] = held
	cargo[id] = stored
	return true

func tend(bag: Inventory) -> bool:
	if not slots.has(GARDEN):
		return false
	if crop<0 and bag.counts[14]>0:
		bag.counts[14] -= 1
		crop = 0
		return true
	if crop>=HARVEST_TIME and bag.counts[14]<=MAX_COUNT-3:
		bag.counts[14] += 3
		crop = -1
		return true
	return false

func exchange(bag: Inventory, id: int, job: bool) -> bool:
	if id<0 or id>=crew.size() or (job and crew[id]!=0):
		return false
	var offer: Dictionary = CONTRACTS[id] if job else BARTER[id]
	if bag.counts[offer.want]<offer.amount or bag.counts[offer.give]>MAX_COUNT-offer.quantity:
		return false
	bag.counts[offer.want] -= offer.amount
	bag.counts[offer.give] += offer.quantity
	if job:
		crew[id] = 1
	return true

func invite(id: int) -> bool:
	if id<0 or id>=crew.size() or crew[id]!=1:
		return false
	crew[id] = 2
	return true

func snapshot() -> Dictionary:
	return {"inside":inside,"x":x,"slots":slots,"stock":stock,"cargo":cargo,
		"crew":crew,"visits":visits,"chapter":chapter,"crop":crop,"lamp_on":lamp_on}

static func valid(data) -> bool:
	if not data is Dictionary or not data.get("inside") is bool or not data.get("lamp_on") is bool:
		return false
	if not data.get("chapter") is int or data.chapter<UNREAD or data.chapter>COMPLETE:
		return false
	if not data.get("crop") is float or not is_finite(data.crop) or (data.crop!=-1 and (data.crop<0 or data.crop>HARVEST_TIME)):
		return false
	for key in ["slots","stock","cargo","crew"]:
		if not data.get(key) is PackedInt32Array:
			return false
	if data.slots.size() not in [8,12,16] or data.stock.size()!=TITLES.size() or data.crew.size()!=CREW.size():
		return false
	if data.cargo.size() not in [Inventory.LIQUID_WATER,36,41,Inventory.NAMES.size()]:
		return false
	if not data.get("x") is float or not is_finite(data.x) or data.x<40 or data.x>center(data.slots.size()-1)+28:
		return false
	for i in data.slots.size():
		var id: int = data.slots[i]
		if FIXED.has(i):
			if id!=FIXED[i]:
				return false
		elif i==data.slots.size()-1:
			if id!=BULKHEAD:
				return false
		elif id!=EMPTY and not COSTS.has(id):
			return false
	for i in data.stock.size():
		if data.stock[i]<0 or data.stock[i]>MAX_COUNT or (data.stock[i] and not COSTS.has(i)):
			return false
	if data.stock[PROJECTOR]+data.slots.count(PROJECTOR)!=int(data.chapter==COMPLETE):
		return false
	for i in data.cargo.size():
		if data.cargo[i]<0 or data.cargo[i]>MAX_COUNT or (data.cargo[i] and i not in CARGO):
			return false
	for n in data.crew:
		if n<0 or n>2:
			return false
	if not data.get("visits") is PackedInt32Array or data.visits.size()!=CREW.size():
		return false
	for n in data.visits:
		if n<0 or n>3:
			return false
	return true

func restore(data: Dictionary) -> void:
	inside = data.inside
	x = data.x
	slots = data.slots.duplicate()
	stock = data.stock.duplicate()
	cargo = data.cargo.duplicate()
	cargo.resize(Inventory.NAMES.size())
	crew = data.crew.duplicate()
	visits = data.visits.duplicate()
	chapter = data.chapter
	crop = data.crop
	lamp_on = data.lamp_on
