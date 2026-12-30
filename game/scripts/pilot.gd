extends CharacterBody2D

const Planet = preload("res://scripts/planet.gd")
const SIZE = Vector2(17, 35)
var facing := 1
var hp := 100
var gear := preload("res://scripts/gear.gd").new()
var energy := 100.0
var hurt_time := 0.0
var coyote := 0.0
var jump_buffer := 0.0
var regen_delay := 0.0
var boosted := false
var thrust := false
var landing := false
var stride := 0.0
var walked := 0.0
var previous_floor := false
var swimming := false
var oxygen := 100.0
var breach := 0.0

func reset_dive() -> void:
	swimming = false
	breach = 0
	oxygen = 100
	motion_mode = MOTION_MODE_GROUNDED

func _ready() -> void:
	var collider := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = SIZE
	collider.shape = rect
	collider.position.y = -SIZE.y / 2.0
	add_child(collider)
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 3

func bounds() -> Rect2:
	return Rect2(position - Vector2(SIZE.x * .5, SIZE.y), SIZE)

func core() -> Vector2:
	return position - Vector2(0, 18)

func spend(amount: float) -> bool:
	if energy < amount:
		return false
	energy -= amount
	regen_delay = .38
	return true

func contact_hit(amount: int, impulse: Vector2) -> bool:
	return hit(maxi(1,roundi(amount*(100-gear.defense())*.01)),impulse)

func hit(damage: int, impulse: Vector2) -> bool:
	if hurt_time > 0:
		return false
	hp = maxi(0, hp - damage)
	hurt_time = 1.0
	velocity = impulse
	return true

func step(dt: float, world: Planet, axis: float, pressed: bool, held: bool, dive := false) -> void:
	var grounded := is_on_floor()
	hurt_time = maxf(0, hurt_time - dt)
	regen_delay -= dt
	if regen_delay <= 0:
		energy = minf(100, energy + dt * (41 if gear.worn[3]==6 else 31))
	if axis:
		facing = signi(int(axis))
	swimming = world.submerged(core())
	breach = maxf(0,breach-dt)
	motion_mode = MOTION_MODE_FLOATING if swimming else MOTION_MODE_GROUNDED
	if swimming:
		breach = 0
		thrust = false
		coyote = 0
		jump_buffer = 0
		landing = false
		previous_floor = false
		walked = 0
		var rise := pressed or held
		var direction := Vector2(axis,float(dive)-float(rise)).limit_length()
		var fluid_tile := Planet.cell(core())
		var fluid := world.liquid_at(fluid_tile.x,fluid_tile.y)
		var oil := fluid==Planet.PETROLEUM
		var goal := direction*(76.0 if oil else 133.0) if direction!=Vector2.ZERO else Vector2(0,-9)
		# The surface can be at any elevation, including deep caverns.
		var near_surface := not world.submerged(core()-Vector2(0,12))
		# Slow the initial plunge. Float at breathing height; allow a diagonal breach.
		velocity.y = minf(velocity.y,155)
		if near_surface and not dive:
			goal.x = axis*134
			goal.y = -318 if rise else 0
		elif fluid==Planet.LIQUID_HYDROGEN and not dive:
			# A small impulse after move_toward is cancelled on the next step.
			goal.y = maxf(-210,goal.y-64)
		if hurt_time<.88:
			velocity.x = move_toward(velocity.x,goal.x,dt*(460 if oil else 800))
			velocity.y = move_toward(velocity.y,goal.y,dt*(460 if oil else 760))
		if near_surface and rise and not dive:
			breach = .78
			velocity.y = goal.y-(90 if fluid==Planet.LIQUID_HYDROGEN else 0)
			velocity.x = axis*190
		move_and_slide()
		return
	if pressed:
		jump_buffer = .12
	else:
		jump_buffer = maxf(0.0, jump_buffer - dt)
	coyote = .105 if grounded else maxf(0.0, coyote - dt)
	var under := Planet.cell(position + Vector2(0, 2))
	thrust = false
	if grounded and world.at(under.x, under.y) == Planet.PAD:
		velocity.y = -540
		coyote = 0
	elif jump_buffer > 0 and coyote > 0:
		velocity.y = -310
		coyote = 0
		jump_buffer = 0
	elif not grounded and held and boosted and velocity.y > -125 and energy > 1:
		velocity.y = move_toward(velocity.y, -116, dt * 930)
		spend(dt * 33)
		thrust = true
	else:
		velocity.y = minf(535, velocity.y + dt * world.gravity() * (960 if not held and velocity.y < -40 else 695))
	if hurt_time < .81:
		if grounded:
			breach = 0
		var speed := 190.0 if breach>0 else 134.0
		velocity.x = move_toward(velocity.x,axis*speed,dt*(1200 if grounded else 730))
	if grounded and axis and velocity.y >= 0:
		var forward := Vector2(axis * 3, 0)
		var up := Vector2(0, -Planet.T - .15)
		if test_move(global_transform, forward) and not test_move(global_transform, up):
			if not test_move(global_transform.translated(up), forward):
				position += up
	var old_x := position.x
	move_and_slide()
	landing = is_on_floor() and not previous_floor
	previous_floor = is_on_floor()
	if is_on_floor():
		walked = absf(position.x - old_x)
		stride += walked / 9.0
	if position.y < 8:
		position.y = 8
		velocity.y = maxf(0, velocity.y)

func frame(time: float) -> int:
	if not is_on_floor():
		return 7 if velocity.y <= 0 else 8
	if abs(velocity.x) > 5:
		return 1 + int(stride) % 6
	return 9 if sin(time * 3.1) > .48 else 0
