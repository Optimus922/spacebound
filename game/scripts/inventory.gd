extends RefCounted

const Planet = preload("res://scripts/planet.gd")
const NAMES = ["脉冲镐", "离子枪", "沃土", "岩块", "赤杉木", "晶灯", "急救包", "弹射板",
	"合金板", "舷窗", "铜矿", "潮晶", "共振芯", "喷射背包", "焰果", "透镜"]
const TILES = [0, 0, Planet.EARTH, Planet.ROCK, Planet.WOOD, Planet.LAMP, 0,
	Planet.PAD, Planet.ALLOY, Planet.GLASS]
const RECIPES = [
	{"id":12, "count":1, "cost":{10:6, 11:4}, "info":"潮汐信标的核心部件"},
	{"id":5, "count":4, "cost":{11:1, 4:1}, "info":"照亮地下矿道"},
	{"id":6, "count":2, "cost":{14:2}, "info":"恢复 40 点生命"},
	{"id":7, "count":2, "cost":{10:2, 3:4}, "info":"踩踏后弹至高处"},
	{"id":8, "count":8, "cost":{10:1, 3:3}, "info":"耐用的建筑板材"},
	{"id":9, "count":6, "cost":{11:1, 3:2}, "info":"透光的建筑材料"},
	{"id":13, "count":1, "cost":{10:8, 11:5, 15:1}, "info":"消耗能量滞空飞行"},
]
var counts := PackedInt32Array([1, 1, 12, 8, 10, 5, 3, 2, 0, 0, 0, 0, 0, 0, 0, 0])

func locked(idx: int, repaired: bool) -> bool:
	var id: int = RECIPES[idx].id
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
	return true
