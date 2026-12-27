extends CharacterBody2D

const Planet = preload("res://scripts/planet.gd")
const Pilot = preload("res://scripts/pilot.gd")
enum { WALKER, GLIDER, EEL, JELLY, SCHOOL }
var species := WALKER
var index: int
var flying: bool
var nest: Vector2
var hp: int
var depth_rank := 0
var max_hp: int
var damage: int
var facing := 1
var flash := 0.0
var cooldown := 0.0
var elapsed := 0.0
var alarm := 0.0

func start(i: int, spawn: Vector3i, level: int) -> void:
	index = i
	species = spawn.z
	flying = spawn.z != 0
	depth_rank = clampi(floori((spawn.y-Planet.SEA)/64.0),0,5)
	max_hp = (42 if flying else 65) + 4*(level-2) + 11*depth_rank
	hp = max_hp
	damage = (14 if flying else 18) + level-2 + 3*depth_rank
	nest = Vector2(spawn.x * Planet.T + 8, spawn.y * Planet.T)
	position = nest
	elapsed = index * 3.18
	collision_layer = 4
	collision_mask = 1
	var collider := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 10 if flying else 11
	collider.shape = circle
	collider.position.y = -11
	add_child(collider)

func core() -> Vector2:
	return position - Vector2(0, 11)

func step(dt: float, pilot: Pilot, sound, world: Planet) -> bool:
	var offset := pilot.core() - core()
	var dist := offset.length()
	if dist > 510:
		return false
	elapsed += dt
	cooldown -= dt
	flash = maxf(0, flash - dt)
	if species>=EEL:
		return _swim(dt,pilot,dist,sound,world)
	var aggro := dist < 176 + 8*depth_rank and pilot.position.distance_to(Planet.ORIGIN) > 240
	alarm -= dt
	if aggro and alarm <= 0:
		sound.play("ray_call" if flying else "shell_call", core(), -8)
		alarm = 3.7 + (index%7)*.31
	var goal := pilot.core() if aggro else nest + Vector2(33 * sin(elapsed), 0)
	if absf(goal.x - position.x) > 3:
		facing = 1 if goal.x > position.x else -1
	if flying:
		if flash <= 0:
			goal.y += 14 * sin(elapsed * 3.6)
			velocity = velocity.move_toward((goal - core()).limit_length(88) * 1.1, 370 * dt)
	else:
		velocity.y = minf(435, velocity.y + dt * 578 * world.gravity())
		if is_on_floor():
			velocity.x = move_toward(velocity.x, 0, dt * 640)
			if cooldown <= 0:
				velocity.x = (96 if aggro else 45) * facing
				velocity.y = -211 if aggro else -148
				cooldown = .93 if aggro else 2.0
	move_and_slide()
	if dist < 24 and aggro:
		return pilot.hit(damage, Vector2(signf(offset.x) * 155, -167))
	return false

func _swim(dt: float, pilot: Pilot, dist: float, sound, world: Planet) -> bool:
	var nearby := pilot.swimming and dist<164+8*depth_rank
	var target := nest+Vector2(sin(elapsed*.74)*61,cos(elapsed*1.23)*17)
	var speed := 54.0
	if species==JELLY:
		target = nest+Vector2(sin(elapsed*.48)*26,cos(elapsed*1.8)*19)
		speed = 28
		if dist<35 and cooldown<=0 and pilot.swimming and pilot.oxygen<93:
			pilot.oxygen = minf(100,pilot.oxygen+30)
			cooldown = 7
			sound.play("bubbles",core())
	elif species==SCHOOL and dist<80:
		target = position+pilot.core().direction_to(core())*90
		speed = 102
	elif species==EEL and nearby and world.shelter(pilot.core())<0:
		target = pilot.core()+Vector2(0,11)
		speed = 112
		if dist<25 and pilot.hit(damage,Vector2(signf(pilot.position.x-position.x)*168,-90)):
			return true
	target.y = maxf(target.y,Planet.WATER*Planet.T+30)
	if flash<=0:
		velocity = velocity.move_toward((target-position).limit_length(speed),dt*260)
	if absf(velocity.x)>3:
		facing = signi(int(velocity.x))
	move_and_slide()
	position.y = maxf(position.y,Planet.WATER*Planet.T+24)
	return false
