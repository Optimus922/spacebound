extends RefCounted

# Attacks and previews share the same world-space geometry, independent of the camera.
const Planet = preload("res://scripts/planet.gd")
const FLOOR = Vector2(Planet.HOME*16+8,Planet.HEART.y*16)
const HOT = Color("ff9a41")
const ARC = Color("67edff")
const SPELL = Color("ff95f2")
const WARD = Color("7affc6")
const RADIUS = 55.0
var forge: bool
var split := false
var cycle := -1
var age := 0.0
var target := Vector2.ZERO
var anchor := Vector2.ZERO
var active := false
var side := 1
var marks: Array[Vector2] = []

func _init(machine: bool) -> void:
	forge = machine

func _begin(boss, pilot, sound) -> void:
	cycle += 1
	age = 0
	active = false
	side = 1 if cycle%2==0 else -1
	target = pilot.core()
	marks.clear()
	if forge:
		anchor = FLOOR+Vector2(-side*122,-121) if split else Vector2(target.x,FLOOR.y-130)
	else:
		# Stamp the player's path, then blink to a different perch each cast.
		anchor = FLOOR+Vector2([116,-118,0][cycle%3],-103 if cycle%3!=2 else -115)
		boss.position = anchor+Vector2(0,11)
		if split:
			target = FLOOR+Vector2(side*83,-22)
		else:
			marks.append(target)
	sound.play("lay_metal" if forge else "shard",boss.core(),-4,.7 if split else 1.12)

func hammer() -> Rect2:
	return Rect2(target.x-46,FLOOR.y-179,92,179)

func wave() -> float:
	return (age-1.2)*164

func fence() -> Rect2:
	# A low electric hurdle, then a head-high bank of blades. Stay grounded for the latter.
	var x := FLOOR.x+side*(-238+maxf(0,age-1.05)*196)
	var low := cycle%2==0
	return Rect2(x-13,FLOOR.y-(34 if low else 245),26,34 if low else 197)

func step(dt: float, boss, pilot, sound) -> bool:
	if split!=boss.exposed:
		split = boss.exposed
		cycle = -1
	age += dt
	var period := (3.95 if split else 3.1) if forge else (3.2 if split else 3.7)
	if cycle<0 or age>=period:
		_begin(boss,pilot,sound)
	var p: Vector2 = pilot.core()
	var danger := false
	var was_active := active
	var goal := anchor
	if forge and not split:
		var drop := smoothstep(1.00,1.2,age)*(1.0-smoothstep(1.47,2.06,age))
		goal.y += drop*87
		active = age>=1.2 and age<2.85
		danger = age<1.48 and hammer().has_point(p)
		danger = danger or (absf(absf(p.x-target.x)-wave())<17 and absf(p.y-FLOOR.y)<29)
	elif forge:
		active = age>=1.05 and age<3.62
		danger = fence().grow(6).has_point(p)
	elif not split:
		if marks.size()<3 and age>=marks.size()*.52:
			marks.append(p)
		active = age>=1.92 and age<2.43
		for at in marks:
			danger = danger or p.distance_squared_to(at)<RADIUS*RADIUS
	else:
		active = age>=1.85 and age<2.52
		danger = p.distance_squared_to(target)>RADIUS*RADIUS
	if not forge:
		goal.y += 9*sin(age*3)
	boss.velocity = ((goal-boss.core())*13).limit_length(660)
	boss.move_and_slide()
	if active and not was_active:
		sound.play("warden_fire" if forge else "warden_split",boss.core(),-3,.65 if forge else 1.6)
	return active and danger and pilot.contact_hit(26 if forge else 23,Vector2(side*85,-123))

func _seal(canvas: Node2D, at: Vector2, color: Color) -> void:
	canvas.draw_circle(at,RADIUS,Color(color,.31 if active else .12))
	canvas.draw_circle(at,RADIUS,color,false,3 if active else 1)
	for i in 6:
		var ray := Vector2.RIGHT.rotated(i*TAU/6+age*.9)
		canvas.draw_line(at+ray*43,at+ray*53,color,3)
		canvas.draw_line(at+ray*44,at+ray.rotated(TAU/3)*44,Color(color,.63),1)

func draw(canvas: Node2D, cam: Vector2) -> void:
	if cycle<0:
		return
	var foot := FLOOR-cam
	if forge and not split:
		var box := hammer()
		box.position -= cam
		if age<1.48:
			canvas.draw_rect(box,Color(HOT,.48 if active else .12))
			for edge in [box.position.x,box.end.x]:
				canvas.draw_dashed_line(Vector2(edge,box.position.y),Vector2(edge,box.end.y),HOT,2,6)
			var top := box.position.y+minf(1,age/1.2)*box.size.y
			canvas.draw_line(Vector2(box.position.x,top),Vector2(box.end.x,top),Color.WHITE,3)
		if active:
			for sign_x in [-1,1]:
				var pos := Vector2(target.x-cam.x+sign_x*wave(),foot.y)
				canvas.draw_rect(Rect2(pos-Vector2(16,27),Vector2(32,27)),Color(HOT,.4))
				for i in 5:
					var x := pos.x+(i-2)*6
					canvas.draw_line(Vector2(x,pos.y),Vector2(x,pos.y-27+absi(i-2)*7),HOT,5)
	elif forge and age<3.62:
		var panel := fence()
		panel.position -= cam
		var line := panel.position+Vector2(13,0)
		canvas.draw_rect(panel,Color(ARC,.55 if active else .24))
		canvas.draw_line(line,line+Vector2.DOWN*panel.size.y,ARC,5)
		var y := panel.end.y-15
		if not active:
			canvas.draw_dashed_line(Vector2(foot.x-250,y),Vector2(foot.x+250,y),ARC,2,8)
			if cycle%2:
				canvas.draw_rect(Rect2(foot.x-250,panel.position.y,500,panel.size.y),Color(ARC,.1))
		for i in range(0,int(panel.size.y),17):
			var c := line+Vector2(0,8+i)
			canvas.draw_line(c-Vector2(6*side,6),c+Vector2(6*side,0),Color.WHITE,2)
			canvas.draw_line(c-Vector2(6*side,-6),c+Vector2(6*side,0),Color.WHITE,2)
	elif not forge and split and age<2.52:
		if active:
			canvas.draw_rect(Rect2(Vector2.ZERO,canvas.get_viewport_rect().size),Color("cc447b",.18))
		_seal(canvas,target-cam,WARD)
		var p := target-cam
		canvas.draw_circle(p,8,WARD,false,2)
		canvas.draw_arc(p,RADIUS+maxf(0,1.85-age)*92,0,TAU,64,WARD,2)
	elif not forge and not split and age<2.43:
		for at in marks:
			_seal(canvas,at-cam,SPELL)
			canvas.draw_circle(at-cam,clampf(age/1.92,0,1)*RADIUS,SPELL,false,2)
