extends RefCounted

# IDs are permanent save keys. Slots: helmet, chest, legs, accessory.
const ITEMS = [
	{key="GE_IRON_HEAD",slot=0,guard=8,cost={16:3,10:2}},
	{key="GE_IRON_BODY",slot=1,guard=14,cost={16:6,24:2}},
	{key="GE_IRON_LEGS",slot=2,guard=8,cost={16:4,10:3}},
	{key="GE_SEA_HEAD",slot=0,guard=6,cost={17:3,11:2}},
	{key="GE_SEA_BODY",slot=1,guard=10,cost={17:5,26:1}},
	{key="GE_SEA_LEGS",slot=2,guard=6,cost={17:4,11:3}},
	{key="GE_COIL",slot=3,guard=0,cost={10:5,25:2}},
	{key="GE_SEAL",slot=3,guard=0,cost={18:3,19:2}},
]
var owned := 0
var worn := [-1,-1,-1,-1]

static func valid(data: Variant) -> bool:
	if not data is Dictionary or not data.get("owned") is int or data.owned<0 or data.owned >= (1<<ITEMS.size()):
		return false
	if not data.get("worn") is Array or data.worn.size()!=4:
		return false
	for slot in 4:
		var id = data.worn[slot]
		if not id is int or (id!=-1 and (id<0 or id>=ITEMS.size() or ITEMS[id].slot!=slot or not (data.owned & (1<<id)))):
			return false
	return true

func has(id: int) -> bool:
	return (owned & (1<<id))!=0

func available(id: int, counts: PackedInt32Array) -> bool:
	if id<0 or id>=ITEMS.size():
		return false
	if not has(id):
		for item: int in ITEMS[id].cost:
			if counts[item]<ITEMS[id].cost[item]:
				return false
	return true

func toggle(id: int, counts: PackedInt32Array) -> bool:
	if not available(id,counts):
		return false
	if not has(id):
		for item: int in ITEMS[id].cost:
			counts[item] -= ITEMS[id].cost[item]
		owned |= 1<<id
	var slot: int = ITEMS[id].slot
	worn[slot] = -1 if worn[slot]==id else id
	return true

func pieces(first: int) -> int:
	return int(worn[0]==first)+int(worn[1]==first+1)+int(worn[2]==first+2)

func defense() -> int:
	var total := 10 if pieces(0)==3 else 0
	for id: int in worn:
		if id>=0:
			total += ITEMS[id].guard
	return total

func air_rate() -> float:
	return 1.0 if pieces(3)==3 else 2.0

func pool_damage(amount: int) -> int:
	return maxi(1,roundi(amount*.5)) if worn[3]==7 else amount
