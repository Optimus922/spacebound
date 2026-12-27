extends RefCounted

const Planet = preload("res://scripts/planet.gd")
const CENTER = Vector2(Planet.HOME*16+8,Planet.HEART.y*16-90)
const GAP = .58
var ice: bool
var age := 0.0
var cycle := -1
var origin := Vector2.ZERO
var direction := 0.0
var split := false
var active := false
var lanes: Array[float] = []
var warned := false

func _init(frost: bool) -> void:
	ice = frost

func radius() -> float:
	return 36+maxf(0,age-1.1)*107

func beam() -> Vector2:
	return Vector2.RIGHT.rotated(direction+maxf(0,age-1.2)*1.26*(1 if cycle%2==0 else -1))

func step(dt: float, boss, pilot, sound) -> bool:
	if split!=boss.exposed:
		split = boss.exposed
		cycle = -1
	age += dt
	var period := (4.0 if split else 2.6) if ice else (4.4 if split else 3.5)
	if cycle<0 or age>=period:
		cycle += 1
		age = 0
		warned = false
		origin = pilot.core()
		direction = CENTER.angle_to_point(origin)+(.7 if cycle%2==0 else -.7)
		lanes.clear()
		for j in range(-2,3):
			lanes.append(origin.x+j*78)
		sound.play("shard" if ice else "bubbles",boss.core(),-6,.8 if split else 1.1)
	var perch := CENTER+Vector2(sin(boss.elapsed*1.7)*116,cos(boss.elapsed*2)*19)
	if split:
		perch = CENTER
	boss.velocity = (perch-boss.core()).limit_length(65)*4
	boss.move_and_slide()
	var p: Vector2 = pilot.core()
	var delta := p-CENTER
	var danger := false
	var kick := Vector2.UP*110
	if ice and not split:
		active = age>=1.05 and age<1.55
		for x in lanes:
			if absf(p.x-x)<20:
				danger = true
	elif ice:
		active = age>=1.2 and age<3.5
		var distance := absf(delta.cross(beam()))
		danger = distance<14 and delta.length()<340
	elif not split:
		active = age>=1.75 and age<2.2
		var pull := origin-p
		if age<1.75 and pull.length()<145:
			pilot.velocity += pull.normalized()*minf(2.0,dt*76)*clampf(pull.length()/24,0,1)
		danger = pull.length()<51
		kick = -pull.normalized()*175
	else:
		active = age>=1.1 and age<4.1
		danger = absf(delta.length()-radius())<12 and absf(angle_difference(direction,delta.angle()))>GAP
		kick = delta.normalized()*180
	if active and not warned:
		warned = true
		sound.play("warden_fire" if ice else "splash",boss.core(),-2,1.42 if ice else .68)
	return active and danger and pilot.contact_hit(25 if ice else 22,kick)

func draw(canvas: Node2D, cam: Vector2, boss) -> void:
	if cycle<0:
		return
	var center := CENTER-cam
	var c := (Color("89edff") if not split else Color("ffac56")) if ice else (Color("65ffcf") if not split else Color("ff6392"))
	if ice and not split and age<1.55:
		for x in lanes:
			var u := roundf(x-cam.x)
			canvas.draw_rect(Rect2(u-14,0,28,360),Color(c,.55 if active else .13))
			canvas.draw_line(Vector2(u,0),Vector2(u,360),c,5 if active else 1)
			for i in 7:
				var pt := Vector2(u,i*60+fposmod(age*120,60))
				canvas.draw_colored_polygon(PackedVector2Array([pt+Vector2(-7,-9),pt+Vector2(7,-9),pt+Vector2(0,11)]),Color.WHITE if active else c)
	elif ice and split and age<3.5:
		var span := beam()*340
		if active:
			canvas.draw_line(center-span,center+span,Color(c,.45),17)
			canvas.draw_line(center-span,center+span,c,8)
			canvas.draw_line(center-span,center+span,Color.WHITE,2)
		else:
			canvas.draw_dashed_line(center-span,center+span,c,3,7)
	elif not ice and not split and age<2.2:
		var at := origin-cam
		canvas.draw_circle(at,51,Color(c,.56 if active else .13))
		canvas.draw_circle(at,51,c,false,2)
		for i in 5:
			var a := age*4+i*TAU/5
			canvas.draw_arc(at,13+i*9,a,a+3,24,c,3)
	elif not ice and split and age<4.1:
		var r := radius()
		for side in [-1,1]:
			var ray := Vector2.RIGHT.rotated(direction+side*GAP)
			canvas.draw_dashed_line(center+ray*31,center+ray*310,Color("7dfde5"),2,5)
		canvas.draw_arc(center,r,direction+GAP,direction+TAU-GAP,100,c,9 if active else 2)
		canvas.draw_arc(center,r+4,direction+GAP,direction+TAU-GAP,100,Color.WHITE,1)
