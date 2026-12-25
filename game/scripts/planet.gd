extends RefCounted

const T = 16
const W = 512
const H = 144
const HOME = 256
const SEA = 38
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
const DROPS = [-1, 2, 3, 10, 11, 4, 3, -1, 8, 9, 5, 7]
const HARDNESS = [0.0, 0.14, 0.26, 0.43, 0.48, 0.16, 0.36, 999.0, 0.25, 0.12, 0.08, 0.15]

var world_seed: int
var cells := PackedByteArray()
var walls := PackedByteArray()
var surface := PackedInt32Array()
var trees := {}
var herbs := {}
var vaults: Array[Vector2i] = []
var opened := [false, false, false]
var defeated := {}
var nests: Array[Vector3i] = []
var frost := false

func gravity() -> float:
	return .48 if frost else 1.0

func title() -> String:
	return "弦霜星" if frost else "霁潮星"

func roof(x: int, end_y: int) -> int:
	for y in range(1,mini(end_y+1,H)):
		if solid(x,y):
			return y
	return -1

static func cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / T), floori(p.y / T))

static func center(p: Vector2i) -> Vector2:
	return Vector2(p * T) + Vector2(8, 8)

static func inside(x: int, y: int) -> bool:
	return x >= 0 and x < W and y >= 0 and y < H

func at(x: int, y: int) -> int:
	if x < 0 or x >= W or y >= H:
		return BEDROCK
	if y < 0:
		return AIR
	return cells[y * W + x]

func solid(x: int, y: int) -> bool:
	var id := at(x, y)
	return id != AIR and id != LAMP

func write(x: int, y: int, id: int) -> void:
	cells[y * W + x] = id

func protected(x: int, y: int) -> bool:
	if x <= 0 or x >= W - 1 or y >= H - 1 or y < 1:
		return true
	if y >= SEA - 6 and y <= SEA:
		var dx := x - HOME
		if abs(dx) <= 1 or abs(dx + 9) <= 4 or abs(dx - 7) <= 2:
			return true
	for v in vaults:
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

func generate(value: int, ice := false) -> void:
	world_seed = value
	frost = ice
	cells.resize(W * H)
	cells.fill(AIR)
	walls.resize(W * H)
	walls.fill(AIR)
	surface.resize(W)
	if frost:
		_glacier()
		return
	var hills := _field(1, 0.016)
	var veins := _field(17, 0.162)
	var gems := _field(88, 0.129)
	var voids := _field(131, 0.046)
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed
	for x in W:
		var dx := x - HOME
		var height := roundi(14 * hills.get_noise_1d(x) + 3 * sin(x * 0.085))
		height = roundi(height * smoothstep(17.0, 42.0, absf(dx)))
		if dx >= -27 and dx <= -14:
			height = -1 if dx >= -17 else -2
		if dx >= 12 and dx <= 25:
			height = mini(4, 1 + int((dx - 12) / 6.0))
		if dx == 0:
			height = 0
		surface[x] = clampi(SEA + height, SEA - 17, SEA + 16)
		for y in range(surface[x], H - 1):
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
		write(x, H-1, BEDROCK)
	# An accessible first vein, a winding descent and three signal rooms.
	for j in range(34):
		var floor_y := SEA + 3 + roundi(j * .52)
		if j < 3:
			floor_y = SEA + 2 + j
		for y in range(floor_y - 5, floor_y):
			write(HOME + 17 + j, y, AIR)
		write(HOME + 17 + j, floor_y, ROCK)
		var column := HOME+17+j
		if surface[column] >= floor_y-5:
			surface[column] = floor_y
			if j < 6:
				write(column,floor_y,EARTH)
	for p in [Vector3i(-6, 3, COPPER), Vector3i(4, 2, COPPER),
			Vector3i(11, 5, CRYSTAL), Vector3i(-14, 4, CRYSTAL), Vector3i(21, 8, CRYSTAL)]:
		for off in [Vector2i(-1, 0), Vector2i.ZERO, Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, -1)]:
			var tx: int = HOME + p.x + off.x
			var ty: int = SEA + p.y + off.y
			if at(tx, ty) != AIR:
				write(tx, ty, p.z)
	for p in [Vector2i(48, 20), Vector2i(-86, 11), Vector2i(122, 46)]:
		var v: Vector2i = Vector2i(HOME, SEA) + p
		vaults.append(v)
		for x in range(v.x - 5, v.x + 6):
			for y in range(v.y - 6, v.y):
				write(x, y, AIR)
			write(x, v.y, ALLOY)
		nests.append(Vector3i(v.x-4, v.y, 0))
		nests.append(Vector3i(v.x+4, v.y-3, 1))
	trees[HOME-15] = 0
	trees[HOME+15] = 1
	herbs[HOME+3] = true
	herbs[HOME-12] = true
	for dir in [-1, 1]:
		var dist := 24
		while dist < HOME - 4:
			var x: int = HOME + dist * dir
			var kind := 0 if dist < 70 else (2 if dir < 0 else 4)
			var species := kind + rng.randi_range(0, 1)
			if (dir == -1 or dist > 29) and solid(x,surface[x]):
				trees[x] = species
			dist += rng.randi_range(6, 13)
	for x in range(4, W-4):
		if abs(x-HOME) > 19 and not trees.has(x) and rng.randf() < 0.092 and solid(x,surface[x]):
			herbs[x] = true
	for x in range(15, W-7, 13):
		if abs(x-HOME) > 22:
			var fly := int(rng.randf() > 0.62)
			nests.append(Vector3i(x, surface[x] - 4 * fly, fly))
	for x in [0, W-1]:
		for y in H:
			write(x, y, BEDROCK)

func _glacier() -> void:
	var hills := _field(23,.026)
	var veins := _field(57,.133)
	var fissures := _field(83,.049)
	for x in W:
		var dx := x-HOME
		var contour := 11*hills.get_noise_1d(x) + 4*sin(dx*.098)
		surface[x] = SEA+roundi(contour*smoothstep(17,41,absf(dx)))
		for y in range(surface[x],H-1):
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
		write(x,H-1,BEDROCK)
	# A ground tutorial, a low-gravity staircase and a buried resonator.
	vaults.assign([Vector2i(HOME+7,SEA),Vector2i(HOME-46,SEA-14),Vector2i(HOME+62,SEA+17)])
	for j in 3:
		var base := Vector2i(HOME-19-9*j,SEA-4-3*j)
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
		var x := HOME+62-i
		var y := SEA+17-i
		for dy in range(-5,0):
			write(x,y+dy,AIR)
		if i>4 and y>=surface[x]:
			write(x,y,ROCK)
	for x in range(12,W-8,17):
		if abs(x-HOME)>22:
			nests.append(Vector3i(x,surface[x]-4,1))
	for x in [0,W-1]:
		for y in H:
			write(x,y,BEDROCK)
