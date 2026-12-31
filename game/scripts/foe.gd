extends CharacterBody2D

const Planet = preload("res://scripts/planet.gd")
const Pilot = preload("res://scripts/pilot.gd")
const Sentinel = preload("res://scripts/sentinel.gd")
const WALKER = Planet.Species.WALKER
const GLIDER = Planet.Species.GLIDER
const EEL = Planet.Species.EEL
const JELLY = Planet.Species.JELLY
const SCHOOL = Planet.Species.SCHOOL
const RAM = Planet.Species.RAM
const DRONE = Planet.Species.DRONE
const MOTH = Planet.Species.MOTH
const SCRIBE = Planet.Species.SCRIBE
const Apex = preload("res://scripts/apex.gd")
var apex: Apex
var mark := Vector2.ZERO

func hostile() -> bool:
	return species not in [JELLY,SCHOOL]

var warden := false
var sentinel: Sentinel
var exposed := false
var bolts: Array[Dictionary] = []
var volley := 0
var impact := Vector2.ZERO
var hit_amount := 0
var hit_time := 0.0

func fan() -> Array[Vector2]:
	var rays: Array[Vector2] = []
	var n := 5 if volley%2==0 else 6
	for i in n:
		rays.append(charge.rotated((i-(n-1)*.5)*.34))
	return rays

var rain_only := false
var charge := Vector2.ZERO
var warning := false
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
	flying = species not in [WALKER,RAM,SCRIBE]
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

const CORE_OFFSET := Vector2(0,11)
const STEP_RADIUS := 510

func core() -> Vector2:
	return position-CORE_OFFSET

# The broad phase uses body positions. Pad the exclusive edge and leave
# the exact core distance check in step(), including the radius itself.
static func step_bounds(center: Vector2) -> Rect2:
	var extent := Vector2.ONE*(STEP_RADIUS+1)
	return Rect2(center+CORE_OFFSET-extent,extent*2)

func step(dt: float, pilot: Pilot, sound, world: Planet) -> bool:
	var offset := pilot.core() - core()
	var dist := offset.length()
	if dist > STEP_RADIUS:
		return false
	elapsed += dt
	cooldown -= dt
	flash = maxf(0, flash - dt)
	if warden:
		hit_time = maxf(0,hit_time-dt)
		if apex:
			return apex.step(dt,self,pilot,sound)
		if sentinel:
			return sentinel.step(dt,self,pilot,sound)
		return _warden(dt,pilot,offset,dist,sound,world)
	if species>=RAM:
		return _frontier(dt,pilot,offset,dist,sound,world)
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
		return pilot.contact_hit(damage, Vector2(signf(offset.x) * 155, -167))
	return false

func _frontier(dt: float, pilot: Pilot, offset: Vector2, dist: float, sound, world: Planet) -> bool:
	var alert := dist<230 and pilot.position.distance_to(Planet.ORIGIN)>136
	var hit := false
	if not warning and absf(offset.x)>2:
		facing = 1 if offset.x>0 else -1
	if not flying:
		velocity.y = minf(450,velocity.y+dt*700*world.gravity())
	if alert and cooldown<=0 and not warning:
		mark = pilot.core()
		warning = true
		cooldown = .94 if species==SCRIBE else .58
	if warning and cooldown<=0:
		warning = false
		cooldown = 2.3
		match species:
			RAM:
				velocity.x = facing*268
				if is_on_floor():
					velocity.y = -90
				sound.play("lay_metal",core(),-5,.75)
			DRONE:
				bolts.append({"pos":core(),"v":core().direction_to(mark)*218,"life":1.3})
				sound.play("ion",core(),-9,.69)
			MOTH:
				charge = core().direction_to(mark)*244
				velocity = charge
				sound.play("ray_call",core(),-8,1.18)
			SCRIBE:
				if mark.distance_to(pilot.core())<43:
					hit = pilot.contact_hit(damage,Vector2.UP*158)
				sound.play("shard",mark,-6,1.2)
	if flash<=0:
		match species:
			RAM:
				if cooldown<1.7:
					velocity.x = move_toward(velocity.x,0 if warning else facing*43 if alert else sin(elapsed)*28,dt*920)
			DRONE,MOTH:
				var goal := nest+Vector2(sin(elapsed)*44,cos(elapsed*2)*16)
				if alert:
					goal = pilot.core()+Vector2(-facing*123,-53+sin(elapsed*3)*26) if species==DRONE else pilot.core()+Vector2(sin(elapsed*2)*96,-83)
				if warning:
					velocity = Vector2.ZERO
				elif species==DRONE or cooldown<1.8:
					velocity = velocity.move_toward((goal-core()).limit_length(114),dt*520)
			SCRIBE:
				velocity.x = move_toward(velocity.x,0,dt*600)
	move_and_slide()
	for i in range(bolts.size()-1,-1,-1):
		var bolt := bolts[i]
		bolt.pos += bolt.v*dt
		bolt.life -= dt
		var p := Planet.cell(bolt.pos)
		if bolt.life<=0 or world.solid(p.x,p.y):
			bolts.remove_at(i)
		elif pilot.bounds().grow(4).has_point(bolt.pos):
			hit = pilot.contact_hit(damage,bolt.v*.65) or hit
			bolts.remove_at(i)
	return hit or (alert and dist<23 and pilot.contact_hit(damage,Vector2(facing*128,-112)))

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
		if dist<25 and pilot.contact_hit(damage,Vector2(signf(pilot.position.x-position.x)*168,-90)):
			return true
	target.y = maxf(target.y,Planet.WATER*Planet.T+30)
	if flash<=0:
		velocity = velocity.move_toward((target-position).limit_length(speed),dt*260)
	if absf(velocity.x)>3:
		facing = signi(int(velocity.x))
	move_and_slide()
	position.y = maxf(position.y,Planet.WATER*Planet.T+24)
	return false

func _warden(dt: float, pilot: Pilot, offset: Vector2, dist: float, sound, world: Planet) -> bool:
	if cooldown<=0:
		cooldown = 2.65 if exposed else 3.2
		warning = false
	if cooldown>1.18:
		var anchor := Planet.center(Planet.HEART)-Vector2(0,115)
		var perch := anchor+Vector2(134*sin(elapsed*1.9),21*cos(elapsed*3))
		velocity = (perch-position).limit_length(126)*1.4
	elif cooldown>.55:
		if not warning:
			charge = (offset.normalized() if dist>1 else Vector2.DOWN)*(166 if exposed else 405)
			sound.play("ray_call",core(),-7,.72)
		warning = true
		velocity = Vector2.ZERO
	elif exposed:
		if warning:
			for ray in fan():
				bolts.append({"pos":core(),"v":ray,"life":3.2})
			volley += 1
			sound.play("warden_fire",core(),-2)
		warning = false
		velocity = Vector2.ZERO
	else:
		warning = false
		velocity = charge
	move_and_slide()
	var hit := false
	for i in range(bolts.size()-1,-1,-1):
		var bolt := bolts[i]
		bolt.life -= dt
		bolt.pos += bolt.v*dt
		var tile := Planet.cell(bolt.pos)
		if bolt.life<=0 or world.solid(tile.x,tile.y):
			bolts.remove_at(i)
		elif pilot.bounds().grow(5).has_point(bolt.pos):
			hit = pilot.contact_hit(21,bolt.v*.65) or hit
			bolts.remove_at(i)
	return hit or (dist<39 and pilot.contact_hit(23, Vector2(signf(offset.x)*175,-155)))
