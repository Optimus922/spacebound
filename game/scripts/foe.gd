extends CharacterBody2D

const Planet = preload("res://scripts/planet.gd")
const Pilot = preload("res://scripts/pilot.gd")
var index: int
var flying: bool
var nest: Vector2
var hp: int
var facing := 1
var flash := 0.0
var cooldown := 0.0
var elapsed := 0.0
var alarm := 0.0

func start(i: int, spawn: Vector3i) -> void:
	index = i
	flying = spawn.z != 0
	hp = 42 if flying else 65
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

func step(dt: float, pilot: Pilot, sound, gravity: float) -> bool:
	var offset := pilot.core() - core()
	var dist := offset.length()
	if dist > 510:
		return false
	elapsed += dt
	cooldown -= dt
	flash = maxf(0, flash - dt)
	var aggro := dist < 176 and absf(pilot.position.x - Planet.ORIGIN.x) > 240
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
		velocity.y = minf(435, velocity.y + dt * 578 * gravity)
		if is_on_floor():
			velocity.x = move_toward(velocity.x, 0, dt * 640)
			if cooldown <= 0:
				velocity.x = (96 if aggro else 45) * facing
				velocity.y = -211 if aggro else -148
				cooldown = .93 if aggro else 2.0
	move_and_slide()
	if dist < 24 and aggro:
		return pilot.hit(14 if flying else 18, Vector2(signf(offset.x) * 155, -167))
	return false
