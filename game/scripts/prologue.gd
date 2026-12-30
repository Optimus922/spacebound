extends RefCounted

const Planet = preload("res://scripts/planet.gd")
const DRIFT = preload("res://art/drift.png")
const LIMB = preload("res://art/dawn_limb.png")
const ARRAY = preload("res://art/broken_array.png")
const SHIP = preload("res://art/flight_hull.png")
const COCKPIT = preload("res://art/receiver.png")
const MEDIC = preload("res://art/medic.png")
const LIGHT = preload("res://art/light.png")
const SKY = preload("res://art/sky.png")
const CLOUDS = preload("res://art/clouds.png")
const TREES = [preload("res://art/tree0.png"), preload("res://art/tree3.png")]
const END = 42.0
const START = [0.0, 4.5, 9.0, 13.0, 16.5, 21.0, 25.5, 30.0, 34.5, 38.0]
const LINES = ["INT_LOST","INT_LOST_2","INT_MAYDAY","INT_ALIVE","INT_REPEAT",
	"INT_REQUEST","INT_CHILDREN","INT_REPLY"]
const SOURCE = ["INT_LOG","INT_LOG","INT_ARCHIVE","INT_ARCHIVE","INT_NOW",
	"INT_NOW","INT_NOW","INT_PHOTO"]
const SKIP = Rect2(600,438,100,32)
const NEXT = Rect2(458,438,132,32)
const LANGUAGE = Rect2(-60,438,112,32)
const PAUSE = Rect2(62,438,106,32)
var time := 0.0
var line := 0
var paused := false
var replay := false

func begin(g, again: bool) -> void:
	time = 0
	line = 0
	paused = false
	replay = again
	g.show_menu("intro")
	g.sound.storm_player.stop()
	g.view.hide()

func finish(g) -> void:
	g.view.show()
	g.show_menu("pause" if replay else "")
	g.view.queue_redraw()
	if not replay:
		g.intro_pending = false
		g.guide.tick(g,0)
		g.save_game()

func advance(g, to: float) -> void:
	time = to
	if time >= END:
		finish(g)
		return
	while line + 1 < START.size() and time >= START[line+1]:
		line += 1
		match line:
			2: g.sound.play("switch",Vector2.INF,-9,.72)
			4: g.sound.play("signal",Vector2.INF,-12)
			7: g.sound.play("switch",Vector2.INF,-14)
			8: g.sound.play("launch",Vector2.INF,-13,.86)
			9:
				if not replay:
					g.view.show()
					g.view.queue_redraw()

func tick(g, dt: float) -> void:
	if not paused and g.focused:
		if time<41.2 and time+dt>=41.2:
			g.sound.play("bounce",Vector2.INF,-15,.68)
		advance(g,time+dt)

func input(g, key: int) -> void:
	match key:
		KEY_ESCAPE: finish(g)
		KEY_P: paused = not paused
		KEY_L: g.cycle_language()
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
			advance(g,START[line+1] if line+1 < START.size() else END)

func click(g, at: Vector2) -> void:
	at -= g.hud.position
	if SKIP.has_point(at):
		input(g,KEY_ESCAPE)
	elif LANGUAGE.has_point(at):
		input(g,KEY_L)
	elif PAUSE.has_point(at):
		input(g,KEY_P)
	elif NEXT.has_point(at):
		input(g,KEY_SPACE)

func landing_point(h) -> Vector2:
	return h.world_point(Planet.LANDER)-Vector2(0,44)

func _halo(h, p: Vector2, radius: float, color: Color) -> void:
	h.draw_texture_rect(LIGHT,Rect2(p-Vector2.ONE*radius,Vector2.ONE*radius*2),false,color)

func _fly(h, p: Vector2, scale: float) -> void:
	var size := SHIP.get_size()*scale
	var origin := (p-size*.5).round()
	for y in [40,53]:
		var exhaust := origin+Vector2(4,y)*scale
		_halo(h,exhaust,42*scale,Color("54f8ffb0"))
		for j in range(-3,4):
			var length := (1.0-absf(j)*.22)*scale*(58+12*sin(time*36+j*5))
			var pos := (exhaust+Vector2(0,j*scale)).round()
			h.draw_line(pos,pos-Vector2(length,0),Color("b1fff9") if abs(j)<2 else Color("41ece8a6"),maxf(1,scale))
	h.draw_texture_rect(SHIP,Rect2(origin,size),false)
	_halo(h,origin+Vector2(51,3)*scale,12*scale,Color(1,.38,.19,.55+.45*cos(time*5)))

func _orbit(h) -> void:
	var t := time
	h.draw_texture_rect(DRIFT,Rect2(-roundf(t*2.6),0,768,360),false)
	for i in 94:
		var x := floorf(fposmod(i*173.25-t*(2+i%4),640))
		var y := floorf(fposmod(i*53.2+sin(i*8)*30,360))
		h.draw_rect(Rect2(x,y,2,1),Color(1,.95,.82,.53+.47*cos(i*73+t*2)))
	h.draw_texture_rect(LIMB,Rect2(72-roundf(t*2),134-roundf(t*1.8),960,592),false)
	_halo(h,Vector2(361-t*2,182-t*1.8),112,Color("ff9f6888"))
	h.draw_set_transform_matrix(h.SCENE*Transform2D(-.3+t*.067,Vector2.ONE,0,Vector2(561-t*31,124+t*3).round()))
	h.draw_texture(ARRAY,Vector2(-81,-76))
	h.draw_set_transform_matrix(h.SCENE)
	_fly(h,Vector2(-50+t*57,134+sin(t*.72)*14),.5+t*.092)
	for i in 24:
		var p := Vector2(fposmod(i*227-time*(12+i%6*11),740)-50,60+fposmod(i*i*31,196)).round()
		h.draw_set_transform_matrix(h.SCENE*Transform2D(time*.36+i,Vector2.ONE,0,p))
		h.draw_rect(Rect2(-3,-1,4+i%13,3+i%5),Color("121935"))
		h.draw_rect(Rect2(-3,-1,4+i%13,1),Color("c16e6c"))
	h.draw_set_transform_matrix(h.SCENE)

func _receiver(h) -> void:
	var t := time-9
	h.draw_texture_rect(DRIFT,Rect2(-roundf(t*4),0,768,360),false)
	h.draw_texture_rect(LIMB,Rect2(-95,-roundf(t*1.5)+98,960,592),false)
	h.draw_texture_rect(COCKPIT,Rect2(0,0,640,360),false)
	var reception := smoothstep(0,.45,t) * smoothstep(.05,.46,absf(time-16.5))
	var age: float = time-START[line]
	var pose := 1 if sin(age*30)+cos(age*19)>.22 and age<3.2 else 0
	if line==6 and age>2.9:
		pose = 3
	if fposmod(t+.56,3.07)<.14:
		pose = 2
	var tint := Color("79dfee") if line<4 else Color.WHITE
	h.draw_texture_rect_region(MEDIC,Rect2(250,48,132,176),Rect2(66*pose,0,66,88),Color(tint,reception))
	for y in range(49,224,4):
		h.draw_rect(Rect2(250,y,132,1),Color("0c25493a"))
	for i in 26:
		var row := posmod(71*i+floori(t*20)*29,174)
		h.draw_rect(Rect2(250+i*3,48+row,128-i*4,2),Color(.5,1,1,.04+.64*(1-reception)))
	_halo(h,Vector2(316,152),177,Color(.08,.81,1,.13+.04*sin(t*7)))
	for i in 34:
		var height := roundf(2+absf(sin(1.3*i+t*9)*cos(i*.4-t*5))*12*reception)
		h.draw_rect(Rect2(403+i*4,189-height,2,height*2),h.TEAL)
	for j in 7:
		h.draw_rect(Rect2(264+j*16,233,11,2),h.GOLD if j<=int(t*5)%7 else h.EDGE)

static func photo(h, at: Vector2, scale: float, base := Transform2D.IDENTITY) -> void:
	h.draw_set_transform_matrix(base*Transform2D(0,Vector2.ONE*scale,0,at))
	h.draw_rect(Rect2(-103,-65,206,137),Color("ffebbd"))
	h.draw_texture_rect_region(DRIFT,Rect2(-98,-60,196,120),Rect2(21,3,196,120))
	for p in [Vector2(-62,-18),Vector2(-34,-35),Vector2(-14,-28),Vector2(4,-15),Vector2(24,-13),Vector2(44,-4),Vector2(53,-28)]:
		h.draw_rect(Rect2(p-Vector2(2,0),Vector2(5,1)),Color("fff3c5"))
		h.draw_rect(Rect2(p-Vector2(0,2),Vector2(1,5)),Color("fff3c5"))
	for i in 28:
		var y := 33+posmod(i*i*5+17*i,19)
		h.draw_rect(Rect2(-98+i*7,y,7,60-y),Color("201934"))
		h.draw_rect(Rect2(-96+i*7,y+2,2,1),h.GOLD)
	h.draw_colored_polygon(PackedVector2Array([Vector2(-98,40),Vector2(-56,19),Vector2(16,53),
		Vector2(98,40),Vector2(98,60),Vector2(-98,60)]),Color("0b1024"))
	for i in 2:
		var x := -53+i*13
		var y := 10+5*i
		h.draw_circle(Vector2(x,y),4,h.INK)
		h.flat(Rect2(x-5,y+4,10,14),h.INK)
	h.draw_line(Vector2(-52,16),Vector2(-40,21),h.INK,3)
	h.draw_line(Vector2(-37,21),Vector2(-28,10),h.INK,2)
	h.draw_set_transform_matrix(base)

func _descent(h) -> void:
	var t := time-34.5
	var drop := smoothstep(2.6,7.1,t)
	if line==8 or replay:
		h.draw_texture(SKY,Vector2.ZERO)
		h.draw_texture(h.g.view.PLANET,Vector2(125,-12+roundf(71*(1-drop))))
		for j in 2:
			var cx := -posmod(roundi(t*52),CLOUDS.get_width())+j*CLOUDS.get_width()
			h.draw_texture(CLOUDS,Vector2(cx,roundf(192*(1-drop))))
		for j in 4:
			h.draw_texture(h.g.view.RIDGES[j],Vector2(-80*j,roundf((112+j*45)*(1-drop))))
	# Switch to native world pixels behind the flash so the ship matches the landing pad.
	var start := Vector2(-76,60)
	var destination := Vector2(176,175)
	if line==9 and not replay:
		h.draw_set_transform(Vector2.ZERO)
		start = h.SCENE*start
		destination = landing_point(h)
	var p := Vector2(lerpf(start.x,destination.x,smoothstep(0,5,t)),lerpf(start.y,destination.y,drop)).round()
	if t < 4.5:
		_fly(h,p,1.0)
	else:
		for dx in [-30,30]:
			var at := p+Vector2(dx,24)
			_halo(h,at,32,Color("83fcffe6"))
			h.draw_rect(Rect2(at.x-3,at.y,6,maxf(0,(32+sin(t*53)*8)*(1-smoothstep(6.1,6.8,t)))),h.TEAL)
		h.draw_texture(h.g.view.LANDER,p-Vector2(68,44))
	if line==8 or replay:
		for j in 6:
			var x := roundf(j*172-160-133*smoothstep(0,5.8,t))
			var y := roundf(327-drop*(91+(j%3)*15))
			h.draw_texture_rect(TREES[j%2],Rect2(x,y,238,238),false)
	if t>6.1:
		for i in 32:
			var u := clampf((t-6.1)*1.2-(i%8)*.05,0,1)
			var dx := (1 if i%2 else -1)*(32+u*(35+i))
			var dust := destination+Vector2(roundf(dx),41-roundf(sin(u*PI)*(4+i%10)))
			h.draw_rect(Rect2(dust,Vector2(5,2)),Color(1,.77,.48,sin(u*PI)))
	h.scene_transform()
	for j in 38:
		var x := fposmod(j*113-t*(55+j*4),670)-10
		var y := fposmod(46*j+t*23+sin(j+t*2)*13,350)
		h.draw_rect(Rect2(roundf(x),roundf(y),3+j%4,2),Color("ff985a") if j%2 else Color("ec5354"))

func draw(h) -> void:
	var full := Rect2(-h.position,h.SCREEN_SIZE)
	if line!=9 or replay:
		h.draw_rect(full,h.INK)
	h.scene_transform()
	if line < 2:
		_orbit(h)
	elif line < 7:
		_receiver(h)
	elif line == 7:
		_receiver(h)
		h.draw_rect(Rect2(Vector2.ZERO,h.UI_SIZE),Color("070e24ca"))
		photo(h,Vector2(320,149+roundf(4*sin(time*1.3))),1.55,h.SCENE)
	else:
		_descent(h)
	h.draw_set_transform(Vector2.ZERO)
	if line!=9 or replay:
		var border: float = h.position.y+h.SCENE.origin.y
		h.draw_rect(Rect2(-h.position,Vector2(h.SCREEN_SIZE.x,border)),h.INK)
		h.draw_rect(Rect2(-h.position.x,full.end.y-border,h.SCREEN_SIZE.x,border),h.INK)
	if line < 8:
		h.text(h.tr("INT_ORBIT"),-52,-90,h.GRAY)
		h.draw_rect(Rect2(-h.position.x,344,h.SCREEN_SIZE.x,86),Color("080d20f7"))
		h.text(h.tr(SOURCE[line]),320,359,h.TEAL,true)
		h.text(h.tr(LINES[line]),320,386,h.PAPER,true,16)
	elif line == 8:
		h.draw_rect(full,Color("11143344"))
		h.text(h.tr("INT_TITLE"),474,80,h.INK,true,48,false)
		h.text(h.tr("INT_TITLE"),472,77,h.PAPER,true,48)
		h._tag(h.tr("INT_CHAPTER"),Vector2(472,158),h.GOLD)
	else:
		h._tag(h.tr("INT_LAND"),Vector2(320,365),h.PAPER)
	h.draw_rect(Rect2(-h.position.x,430,h.SCREEN_SIZE.x,50),h.INK)
	h.draw_rect(Rect2(-h.position.x,430,h.SCREEN_SIZE.x*time/END,2),h.TEAL)
	for r in [LANGUAGE,PAUSE,NEXT,SKIP]:
		var key := "INT_LANG"
		if r == PAUSE:
			key = "INT_PLAY" if paused else "INT_PAUSE"
		elif r == NEXT:
			key = "INT_NEXT"
		elif r == SKIP:
			key = "INT_SKIP"
		h.text(h.tr(key),r.get_center().x,r.get_center().y-8,h.TEAL if h.g.mouse_active and r.has_point(h.pointer) else h.GRAY,true)
	var fade := 1-smoothstep(0,.65,time)
	if replay:
		fade = maxf(fade,smoothstep(41.45,42,time))
	if absf(time-38)<.45:
		h.draw_rect(full,Color(1,.92,.77,1-smoothstep(0,.45,absf(time-38))))
	for cut in [9.0,30.0,34.5]:
		fade = maxf(fade,1-smoothstep(0,.27,absf(time-cut)))
	h.draw_rect(full,Color(h.INK,fade))
