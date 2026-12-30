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
var sweep := 0.0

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
		sweep = direction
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
		active = age>=1.45 and age<2.15
		var pull := origin-p
		if age<1.45 and pull.length()<185:
			pilot.velocity += pull.normalized()*minf(2.4,dt*92)*clampf(pull.length()/24,0,1)
		danger = pull.length()<58
		kick = -pull.normalized()*175
	else:
		active = age>=1.0 and age<4.1
		if ice:
			var distance := absf(delta.cross(beam()))
			danger = distance<14 and delta.length()<340
		else:
			sweep = direction + sin(age*1.65+cycle*.9)*.85
			for side in [-1,1]:
				var ray := Vector2.RIGHT.rotated(sweep+side*.24)
				danger = danger or (absf(delta.cross(ray))<17 and delta.dot(ray)>42 and delta.length()<340)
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
			var view_height := canvas.get_viewport_rect().size.y
			canvas.draw_rect(Rect2(u-14,0,28,view_height),Color(c,.55 if active else .13))
			canvas.draw_line(Vector2(u,0),Vector2(u,view_height),c,5 if active else 1)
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
		var at := center
		var mouth := CENTER.angle_to_point(origin)
		canvas.draw_arc(at,35+age*28,mouth-.8,mouth+.8,32,Color(c,.56 if active else .13),7 if active else 2)
		canvas.draw_arc(at,58+age*22,mouth-.62,mouth+.62,32,c,3)
		for side in [-1,1]:
			var ray := Vector2.RIGHT.rotated(mouth+side*.48)
			canvas.draw_line(at+ray*22,at+ray*(112+age*30),c,5 if active else 2)
			canvas.draw_line(at+ray*22,at+ray*(112+age*30),Color.WHITE,.8 if active else .4)
		canvas.draw_circle(at,22,Color("ff638f") if active else Color(c,.35))
		canvas.draw_circle(at,10,Color("fff2b0") if active else c)
	elif not ice and split and age<4.1:
		for side in [-1,1]:
			var jaw := Vector2.RIGHT.rotated(sweep+side*.24)
			var edge := Vector2.RIGHT.rotated(sweep+side*.38)
			canvas.draw_dashed_line(center+jaw*30,center+jaw*310,Color("7dfde5"),2,5)
			canvas.draw_line(center+edge*35,center+edge*245,c,8 if active else 2)
			canvas.draw_line(center+edge*35,center+edge*245,Color.WHITE,1)
		var r := 54+age*24
		canvas.draw_arc(center,r,sweep-.85,sweep+.85,32,c,8 if active else 2)
		canvas.draw_arc(center,r,sweep+PI-.85,sweep+PI+.85,32,c,8 if active else 2)
