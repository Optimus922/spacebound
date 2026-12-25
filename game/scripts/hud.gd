extends Node2D

const Planet = preload("res://scripts/planet.gd")
const Inventory = preload("res://scripts/inventory.gd")
const Pilot = preload("res://scripts/pilot.gd")
const FONT = preload("res://fonts/fusion-pixel-12px-monospaced-zh_hans.ttf")
const ITEMS = preload("res://art/items.png")
const SUIT = preload("res://art/pilot.png")
const INK = Color("090e20")
const EDGE = Color("536381")
const BODY = Color("131a32")
const PAPER = Color("fff8df")
const GRAY = Color("a6b8cf")
const TEAL = Color("63f4df")
const GOLD = Color("ffc45c")
const RED = Color("ff7168")
const MENU = ["继续探索","保存进度","全屏显示","镜头震动","声音设置","新建世界","保存并退出"]
const GLOBES = [preload("res://art/estuary.png"),preload("res://art/saturn.png")]
const NOTES = [Color("78e6ec"),Color("ffbc60"),Color("f394c7"),Color("bda4ff")]
const DEPART = Rect2(232,264,176,32)
const REPLAY = Rect2(252,270,136,28)
const BACK = Rect2(254,258,132,29)
const HOT = Rect2(150,315,340,36)
const BAG = Rect2(557,318,32,31)
const MAP = Rect2(595,318,32,31)
const MAKE = Rect2(420,265,141,29)
const CLOSE = Rect2(556,36,21,21)
const NUM = [0b111101101101111,0b010110010010111,0b111001111100111,0b111001111001111,
	0b101101111001001,0b111100111001111,0b111100111101111,0b111001001001001,
	0b111101111101111,0b111101111001111]
var g
var planet: Planet
var pilot: Pilot
var bag: Inventory
var choice := 0
var dragging := -1
var tip := ""
var chart: ImageTexture

func bind(game) -> void:
	g = game
	planet = g.planet
	pilot = g.pilot
	bag = g.bag

func reset_focus() -> void:
	choice = 0
	dragging = -1
	if g.menu == "map":
		_draw_chart()
	elif g.menu == "bag" and bag.locked(0,g.repaired):
		choice = 6 if g.repaired and bag.counts[15] > 0 and not pilot.boosted else 1

func text(s: String,x: float,y: float,c := PAPER,centered := false,sz := 12,shadow := true) -> void:
	var at := Vector2(x,y+sz)
	if centered:
		at.x -= FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x * .5
	at = at.round()
	if shadow:
		draw_string(FONT,at+Vector2(1,1),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,INK)
	draw_string(FONT,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func digits(value: int, x: int, y: int, c: Color) -> void:
	var s := str(value)
	for ch in s:
		var data: int = NUM[int(ch)]
		for n in 15:
			if data & (1 << (14-n)):
				draw_rect(Rect2(x+n%3, y+floori(n/3.0),1,1),c)
		x += 4

func flat(box: Rect2, c: Color, cut := 2) -> void:
	draw_rect(box.grow_individual(-cut,0,-cut,0),c)
	draw_rect(Rect2(box.position.x,box.position.y+cut,cut,box.size.y-cut*2),c)
	draw_rect(Rect2(box.end.x-cut,box.position.y+cut,cut,box.size.y-cut*2),c)
	if cut > 1:
		for i in range(1,cut):
			for dx in [box.position.x+i,box.end.x-1-i]:
				draw_rect(Rect2(dx,box.position.y+cut-i,1,i),c)
				draw_rect(Rect2(dx,box.end.y-cut,1,i),c)

func frame(box: Rect2, edge := EDGE, bg := BODY) -> void:
	flat(Rect2(box.position+Vector2(0,1),box.size),INK,3)
	flat(box,INK,3)
	flat(box.grow(-1),edge,2)
	flat(box.grow(-2),bg,2)
	draw_rect(Rect2(box.position.x+4,box.position.y+2,box.size.x-8,1),Color(1,1,1,.07))

func icon(id: int, x: float, y: float, color := Color.WHITE) -> void:
	draw_texture_rect_region(ITEMS,Rect2(x,y,24,24),Rect2(id*24,0,24,24),color)

func _life() -> void:
	frame(Rect2(13,13,154,34))
	frame(Rect2(10,10,36,40),Color("83a2bc"),Color("223b55"))
	draw_texture_rect_region(SUIT,Rect2(14,16,28,28),Rect2(6,0,28,28))
	for i in 2:
		var y := 19 + i*13
		var amount := pilot.hp if i==0 else roundi(pilot.energy)
		var color := Color("ff5057") if i==0 else Color("27dcdd")
		if i==0:
			flat(Rect2(50,y+1,5,5),color,1)
			flat(Rect2(55,y+1,5,5),color,1)
			for j in 4:
				draw_rect(Rect2(51+j,y+5+j,8-2*j,1),color)
			draw_rect(Rect2(51,y+2,2,1),PAPER)
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(55,y),Vector2(59,y),Vector2(56,y+4),
				Vector2(60,y+4),Vector2(52,y+10),Vector2(54,y+6),Vector2(50,y+6)]),color)
		flat(Rect2(63,y,76,10),INK,1)
		var w := roundi(amount*.74)
		draw_rect(Rect2(64,y+1,w,8),color.darkened(.36))
		draw_rect(Rect2(64,y+1,w,6),color)
		draw_rect(Rect2(64,y+1,w,1),color.lightened(.53))
		for k in range(1,5):
			draw_rect(Rect2(63+k*15,y+1,1,8),Color(INK,.56))
		text(str(amount),151,y-3,PAPER,true)

func _mission() -> void:
	var minute := int(g.hour()*60)
	var ground: int = floori((pilot.position.y-Planet.ORIGIN.y)/16)
	var region := "绯叶谷"
	if absf(pilot.position.x-Planet.ORIGIN.x) > 1120:
		region = "碧潮林" if pilot.position.x < Planet.ORIGIN.x else "紫雾丘"
	if ground > 6:
		region = "回音矿层" if ground < 36 else "深蓝断层"
	if planet.frost:
		region = "镜冰谷" if ground > 5 else "浮冰阶" if ground < -5 else "弦霜星"
	frame(Rect2(485,10,144,23))
	var sun := GOLD if g.view.night < .55 else TEAL
	if g.storm() > .3 and ground < 6:
		draw_circle(Vector2(498,19),4,PAPER)
		flat(Rect2(492,18,13,5),GRAY)
		for x in [494,498,502]:
			draw_line(Vector2(x,24),Vector2(x-1,26),TEAL)
	else:
		draw_circle(Vector2(498,21),4,sun)
		for j in 8:
			var p := Vector2(498,21) + Vector2.RIGHT.rotated(PI*j/4)*6
			draw_rect(Rect2(p.round(),Vector2.ONE),sun)
	text(region,510,14)
	text("%02d:%02d" % [int(minute/60.0),minute%60],589,14,TEAL)
	if ground > 1:
		text("%dm" % ground,573,14,GRAY,true)
	frame(Rect2(485,36,144,43))
	var objective := "修复潮汐信标"
	var sub := ""
	var count := planet.opened.count(true)
	if planet.frost:
		objective = "校准回声母阵" if count < 3 else "谐振线圈已接入"
		sub = "音叉 %d/3  ·  0.48g" % count if count < 3 else "离子枪  4 能量"
	elif g.repaired:
		objective = "登陆艇航线已开" if g.other == null else "回收地下信号" if count < 3 else "星域通讯已恢复"
		sub = "信号舱  %d / 3" % count
	elif bag.counts[12] > 0:
		sub = "安装共振芯"
	elif bag.can_make(0,false):
		sub = "制作共振芯"
	draw_colored_polygon(PackedVector2Array([Vector2(498,43),Vector2(503,49),
		Vector2(498,55),Vector2(493,49)]),TEAL if g.repaired else GOLD)
	draw_rect(Rect2(497,47,2,4),BODY)
	text(objective,509,41,TEAL if g.repaired else GOLD)
	if sub == "":
		for i in 2:
			var have := bag.counts[i+10]
			var need := 6 if i==0 else 4
			draw_texture_rect_region(ITEMS,Rect2(492+i*66,58,17,17),Rect2((10+i)*24,0,24,24))
			text(("铜" if i==0 else "晶")+" %d/%d" % [mini(need,have),need],
				510+i*66,59,TEAL if have>=need else PAPER)
	else:
		text(sub,510,59,PAPER)

func _hotbar() -> void:
	var hovered := -1
	for i in 10:
		var x := 151 + i*34
		var y := 316
		var focus: bool = i==g.slot
		var box := Rect2(x,y,32,33)
		var over: bool = box.has_point(g.pointer) and g.menu == ""
		if over:
			hovered = i
		if focus:
			flat(box.grow(1),GOLD,3)
		frame(box, GOLD if focus else PAPER if over else EDGE, Color("463341") if focus else BODY)
		var count := bag.counts[i]
		icon(i,x+4,y+4,Color.WHITE if count>0 else Color("667086"))
		digits((i+1)%10,x+4,y+4,GOLD if focus else GRAY)
		if i>1:
			var n := str(count).length()*6
			flat(Rect2(x+28-n,y+19,n+3,11),INK,1)
			text(str(count),x+29-n,y+17,PAPER if count else GRAY)
		if focus:
			draw_rect(Rect2(x+10,y+32,12,2),GOLD)
	if hovered >= 0:
		tip = Inventory.NAMES[hovered]
	elif g.work.background:
		_tag("背景墙",Vector2(320,300),TEAL)
	elif g.label_time > 0:
		_tag(Inventory.NAMES[g.slot], Vector2(320,300), GOLD)
	for i in 2:
		var box := BAG if i==0 else MAP
		var over: bool = box.has_point(g.pointer)
		frame(box,TEAL if over else EDGE)
		if over:
			tip = "背包与制作  [B]" if i==0 else "星球地图  [M]"
		var x := box.position.x+6
		if i==0:
			flat(Rect2(x+6,322,8,7),GOLD)
			flat(Rect2(x+2,325,16,17),Color("ac593b"))
			flat(Rect2(x+2,325,16,9),GOLD)
			draw_rect(Rect2(x+8,331,4,4),PAPER)
			draw_rect(Rect2(x+5,337,10,3),Color("ec9950"))
		else:
			for j in 3:
				draw_rect(Rect2(x+j*6,326-(j%2)*2,6,15),Color("f3de9e") if j!=1 else Color("b58e62"))
			draw_circle(Vector2(x+12,331),3,RED)
			draw_rect(Rect2(x+11,333,2,3),RED)
		text("B" if i==0 else "M",x+16,334)

func _tag(s: String, at: Vector2, c := PAPER) -> void:
	var width := FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+14
	at.x = clampf(at.x,width/2+2,638-width/2)
	at.y = clampf(at.y,11,349)
	flat(Rect2(roundf(at.x - width/2),at.y-9,width,19),Color(INK,.94))
	text(s,at.x,at.y-8,c,true)

func _button(box: Rect2, label: String, selected := false, enabled := true) -> void:
	var over: bool = g.mouse_active and box.has_point(g.pointer)
	var c := TEAL if selected or over else EDGE
	frame(box,c if enabled else EDGE,Color("214251") if (over or selected) and enabled else Color("202b45"))
	text(label,box.get_center().x,box.get_center().y-8,PAPER if enabled else GRAY,true)

func _panel(title: String) -> void:
	frame(Rect2(59,30,522,300),Color("8196ae"))
	flat(Rect2(63,34,514,25),Color("23314d"))
	text(title,75,39,GOLD)
	var c := RED if CLOSE.has_point(g.pointer) else PAPER
	draw_line(Vector2(562,42),Vector2(570,50),c,2)
	draw_line(Vector2(570,42),Vector2(562,50),c,2)

func _recipe(i: int) -> Rect2:
	return Rect2(278,87+31*i,129,28)

func _bag() -> void:
	_panel("登陆档案    /    背包与制作")
	text("随身物资",79,64,TEAL)
	text("制作台",279,64,TEAL)
	draw_rect(Rect2(262,69,1,237),EDGE)
	for i in 16:
		var x := 78 + (i%4)*43
		var y := 88 + floori(i/4.0)*44
		var box := Rect2(x,y,40,41)
		var hover: bool = g.mouse_active and box.has_point(g.pointer)
		var count := bag.counts[i]
		frame(box,TEAL if hover else GOLD if i==g.slot else EDGE, Color("1d2943"))
		icon(i,x+8,y+1,Color.WHITE if count else Color("69718d"))
		if i>1:
			text(str(count),x+20,y+23,PAPER if count else GRAY,true)
		else:
			text("镐" if i==0 else "枪",x+20,y+23,GRAY,true)
		if hover:
			tip = Inventory.NAMES[i]
	text("装备",79,274,GRAY)
	text("喷射背包" if pilot.boosted else "标准舱外服",126,274,TEAL)
	text("生命 %d    能量 %d" % [pilot.hp,roundi(pilot.energy)],79,294)
	for i in Inventory.RECIPES.size():
		var recipe: Dictionary = Inventory.RECIPES[i]
		var id: int = recipe.id
		var box := _recipe(i)
		var over: bool = g.mouse_active and box.has_point(g.pointer)
		var ok := bag.can_make(i,g.repaired)
		var locked := bag.locked(i,g.repaired)
		frame(box,GOLD if choice==i else PAPER if over else EDGE,Color("393349") if choice==i else BODY)
		icon(id,box.position.x+4,box.position.y+2)
		text(Inventory.NAMES[id],box.position.x+32,box.position.y+6,PAPER if ok or i==choice else GRAY)
		text("已制" if locked else "x%d" % recipe.count,box.end.x-19,box.position.y+6,TEAL if ok else GRAY,true)
	var r: Dictionary = Inventory.RECIPES[choice]
	var name: String = Inventory.NAMES[r.id]
	icon(r.id,421,87)
	text(name,453,91,GOLD)
	text(r.info,420,121,GRAY)
	draw_rect(Rect2(420,147,141,1),EDGE)
	var row := 0
	for id: int in r.cost:
		var y := 156+row*30
		var qty: int = r.cost[id]
		icon(id,420,y)
		text(Inventory.NAMES[id],451,y+5)
		text("%d/%d" % [bag.counts[id],qty],530,y+5,TEAL if bag.counts[id]>=qty else RED,true)
		row += 1
	var locked := bag.locked(choice,g.repaired)
	_button(MAKE,"已装配" if locked else "制作" if bag.can_make(choice,g.repaired) else "材料不足",true,bag.can_make(choice,g.repaired))

func _draw_chart() -> void:
	var image := Image.create(Planet.W,Planet.H,false,Image.FORMAT_RGB8)
	var colors := PackedColorArray([Color("13172f"),Color("854a45"),Color("393453"),
		Color("f9a850"),Color("66e5dc"),Color("e1a863"),Color("25233e"),Color("15142e"),
		Color("8da7ba"),Color("3686b2"),Color("fff8ac"),Color("57e8e5")])
	for x in Planet.W:
		for y in Planet.H:
			var id := planet.at(x,y)
			var c := colors[id]
			if id == 0 and y < planet.surface[x]:
				c = Color("223458").lerp(Color("857198"),y/62.0)
			elif id == 1 and y == planet.surface[x]:
				c = Color("acf5ff" if planet.frost else "98d94a")
			image.set_pixel(x,y,c)
	chart = ImageTexture.create_from_image(image)

func _map() -> void:
	_panel("地表勘探    /    "+planet.title())
	text("LYRA  02     0.48 g" if planet.frost else "ECHO  07     1.00 g",77,69,TEAL)
	text("地形种子   %d" % planet.world_seed,416,69,GRAY)
	var origin := Vector2(64,95)
	draw_texture(chart,origin)
	var me := origin + Vector2(Planet.cell(pilot.position))
	var base := origin + Vector2(Planet.HOME-9,Planet.SEA)
	draw_line(base,base-Vector2(0,13),PAPER)
	flat(Rect2(base.x-1,base.y-15,9,6),GOLD,1)
	if g.repaired:
		for i in planet.vaults.size():
			var v := origin+Vector2(planet.vaults[i])
			var c := GRAY if planet.opened[i] else GOLD
			draw_circle(v,5,INK)
			draw_circle(v,4,c,false,1)
			digits(i+1,int(v.x)-1,int(v.y)-2,c)
			if g.pointer.distance_to(v) < 10:
				tip = ("已同步" if planet.opened[i] else "音叉" if planet.frost else "信号舱") + "   X %d   深度 %d" % [
					planet.vaults[i].x-Planet.HOME, planet.vaults[i].y-Planet.SEA]
	draw_circle(me,5,TEAL,false,1)
	draw_circle(me,2,PAPER)
	text("当前位置   X %d    深度 %d m" % [int(me.x-64-Planet.HOME),int(me.y-95-Planet.SEA)],77,252,TEAL)
	text(("音叉" if planet.frost else "信号舱") + "   %d / 3" % planet.opened.count(true) if g.repaired else "信标离线",446,252,GOLD)
	icon(10,76,280)
	text("铜矿",104,285)
	icon(11,157,280)
	text("潮晶",185,285)
	text("◆  登陆艇",258,285,GOLD)
	text("●  探索者",370,285,TEAL)

func _pause_rect(i: int) -> Rect2:
	return Rect2(227,98+i*29,186,26)

func _pause() -> void:
	frame(Rect2(209,40,222,276),Color("8096b5"))
	text("潮汐信标",320,47,GOLD,true,24)
	text("T I D E W A K E    /    0.2",320,76,GRAY,true)
	for i in MENU.size():
		var s: String = MENU[i]
		if i==2:
			s += "   " + ("开" if get_window().mode==Window.MODE_FULLSCREEN else "关")
		if i==3:
			s += "   " + ("开" if g.shaking else "关")
		_button(_pause_rect(i),s,i==choice)

func _stars(box: Rect2, speed: float) -> void:
	draw_rect(box,Color("0a1028"))
	for i in 181:
		var t := float(g.ticks) / 60.0
		var u := fposmod(i*131.3 + sin(i*23)*73 - t*speed*(i%5+1),box.size.x-12)
		var v := fposmod(i*71 + cos(i*9)*32,box.size.y-12)
		var p := box.position+Vector2(6+u,6+v).round()
		var c := Color(PAPER if i%3 else TEAL,.53+.36*sin(t*2+i))
		draw_line(p,p+Vector2(minf(speed*.14+1,box.end.x-p.x),0),c)

func _orbit() -> void:
	_panel("登陆艇    /    双星航图")
	_stars(Rect2(64,59,512,190),.8)
	var t: float = g.ticks*.035
	for i in 27:
		var u := (i+fposmod(t,1.0))/27.0
		if planet.frost:
			u = 1-u
		draw_rect(Rect2(241+u*156,147-37*sin(u*PI),3,2),TEAL if g.repaired else GRAY)
	for i in 2:
		var x := 193+i*254
		var here := int(planet.frost) == i
		draw_texture_rect(GLOBES[i],Rect2(x-93,80+roundf(sin(t*.6+i)*3),186,113),false)
		text("霁潮星" if i==0 else "弦霜星",x,192,TEAL if here else GOLD,true)
		text("赤杉林  /  1.00 g" if i==0 else "晶雪原  /  0.48 g",x,212,PAPER,true)
		text("当前轨道" if here else "目的地",x,66,TEAL if here else GOLD,true)
	_button(DEPART,("启航  /  霁潮星" if planet.frost else "启航  /  弦霜星") if g.repaired else "待修复地表信标",true,g.repaired)
	text("舱外服补给完成",320,302,GRAY,true)

func _flight() -> void:
	var u := clampf(g.flight/g.TRANSIT,0,1)
	_stars(Rect2(0,0,640,360),170)
	var x := roundf(20+smoothstep(0,1,u)*620)
	var y := roundf(218-30*sin(PI*u))
	draw_texture_rect(GLOBES[int(not planet.frost)],Rect2(464-u*145,44-u*56,324,196),false)
	for i in 6:
		draw_line(Vector2(x-40,y-32-i),Vector2(x-78-42*sin(i+u*50),y-32-i),TEAL if i%2 else PAPER,2)
	draw_texture(g.view.LANDER,Vector2(x-68,y-88))
	text("轨道转移    /    "+g.other.title(),320,277,PAPER,true)
	flat(Rect2(200,305,240,3),EDGE,1)
	draw_rect(Rect2(200,305,240*u,3),TEAL)

func _note_box(i: int) -> Rect2:
	return Rect2(151+i*87,157,77,91)

func _tuner() -> void:
	var t = g.tune
	_panel("弦霜星    /    回声母阵    %02d" % (t.station+1))
	text("接收频谱" if t.listening else "回传频谱",320,71,TEAL if t.listening else GOLD,true)
	for i in t.notes.size():
		var x: int = 320+(2*i-t.notes.size()+1)*24
		var visible_note: bool = i < t.shown
		var c: Color = NOTES[t.notes[i]] if visible_note else EDGE
		frame(Rect2(x-19,99,38,36),c,Color("245462") if i<t.matched else INK)
		if visible_note:
			text(str(t.notes[i]+1),x,102,c,true,24)
		if not t.listening and t.matched==i:
			draw_rect(Rect2(x-12,137,24,2),GOLD)
	for i in 4:
		var r := _note_box(i)
		var on: bool = t.lit==i
		frame(r,PAPER if on or r.has_point(g.pointer) else NOTES[i],NOTES[i] if on else Color("192845"))
		var c: Color = INK if on else NOTES[i]
		for j in 17:
			var h := roundi(2+absf(sin(j*(i+1)*.29))*sin(j*PI/16)*(19 if on else 11))
			draw_rect(Rect2(r.position.x+13+j*3,187-h,2,h*2),c)
		text(str(i+1),r.get_center().x,208,c,true,24,false)
	_button(REPLAY,"再听一次")

func _audio() -> void:
	_panel("登陆艇    /    声音设置")
	text("玻璃轨道   /   GLASS ORBIT" if planet.frost else "红叶潮间   /   RED CANOPY",320,76,GOLD,true)
	for i in 3:
		var y := 126+42*i
		var amount: int = g.sound.levels[i]
		text(["背景音乐","环境天气","动作音效"][i],124,y-8,TEAL if choice==i else PAPER)
		flat(Rect2(198,y-3,244,7),INK)
		draw_rect(Rect2(200,y-1,240,3),EDGE)
		draw_rect(Rect2(200,y-1,2.4*amount,3),TEAL)
		frame(Rect2(194+roundi(2.4*amount),y-9,12,19),GOLD if choice==i else GRAY,TEAL if amount else EDGE)
		text("%d%%"%amount if amount else "静音",479,y-8,PAPER if amount else GRAY,true)
	_button(BACK,"返回",choice==3)

func slide() -> void:
	var v := clampi(roundi((g.pointer.x-200)/12.0)*5,0,100)
	if v != g.sound.levels[dragging]:
		g.sound.set_level(dragging,v)
		if dragging == 2:
			g.sound.play("switch",Vector2.INF,-12)

func _modal() -> void:
	frame(Rect2(157,107,326,145),Color("8096b5"))
	if g.menu in ["complete","resonance"]:
		var ice: bool = g.menu == "resonance"
		text("星海和弦" if ice else "回声已归航",320,122,TEAL,true,24)
		text("谐振线圈已接入，离子枪每发消耗降至 4。" if ice else "三处信号已同步，登陆艇可通往弦霜星。",320,164,PAPER,true)
		_button(Rect2(255,201,130,29),"继续探索",true)
	else:
		var reset: bool = g.menu == "reset"
		text("新建世界" if reset else "无法保存",320,124,RED,true,24)
		text("当前世界和背包将被覆盖。" if reset else "退出将丢失尚未保存的进度。",320,164,PAPER,true)
		_button(Rect2(185,201,120,29),"取消",choice==0)
		_button(Rect2(335,201,120,29),"确认新建" if reset else "放弃并退出",choice==1)

func _activate() -> void:
	match g.menu:
		"bag": g.craft(choice)
		"map","complete","resonance": g.show_menu("")
		"orbit": g.depart()
		"audio": g.show_menu("pause")
		"tune": g.tune.replay()
		"pause":
			match choice:
				0: g.show_menu("")
				1: g.save_game(true)
				2: g.fullscreen()
				3: g.shaking = not g.shaking
				4: g.show_menu("audio")
				5: g.show_menu("reset")
				6: g.quit_game()
		"reset","save_error":
			if choice==0:
				g.show_menu("pause")
			elif g.menu=="reset":
				g.new_world()
			else:
				g.finish()

func key(k: int) -> void:
	var count := MENU.size() if g.menu=="pause" else Inventory.RECIPES.size() if g.menu=="bag" else 2
	if g.menu == "tune" and k >= KEY_1 and k <= KEY_4:
		g.tune.answer(g,k-KEY_1)
		return
	if g.menu == "audio":
		count = 4
		if choice < 3 and k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
			g.sound.set_level(choice,g.sound.levels[choice]+(-5 if k in [KEY_LEFT,KEY_A] else 5))
			g.sound.play("switch",Vector2.INF,-12)
			return
	if k in [KEY_UP,KEY_W,KEY_LEFT,KEY_A]:
		choice = posmod(choice - 1,count)
	elif k in [KEY_DOWN,KEY_S,KEY_RIGHT,KEY_D]:
		choice = posmod(choice + 1,count)
	elif k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
		_activate()

func over_ui() -> bool:
	return HOT.has_point(g.pointer) or BAG.has_point(g.pointer) or MAP.has_point(g.pointer) \
			or Rect2(485,10,144,69).has_point(g.pointer) or Rect2(10,10,158,40).has_point(g.pointer)

func world_click() -> bool:
	if HOT.has_point(g.pointer):
		g.work.select(floori((g.pointer.x-HOT.position.x)/34))
	elif BAG.has_point(g.pointer) or Rect2(485,36,144,43).has_point(g.pointer):
		g.show_menu("map" if g.repaired and not BAG.has_point(g.pointer) else "bag")
	elif MAP.has_point(g.pointer) or Rect2(485,10,144,23).has_point(g.pointer):
		g.show_menu("map")
	else:
		return over_ui()
	return true

func click(button: int) -> void:
	var p: Vector2 = g.pointer
	if button==MOUSE_BUTTON_RIGHT:
		g.show_menu("pause" if g.menu in ["reset","save_error","audio"] else "")
		return
	if button in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP] and g.menu=="bag":
		key(KEY_DOWN if button==MOUSE_BUTTON_WHEEL_DOWN else KEY_UP)
	if button != MOUSE_BUTTON_LEFT:
		return
	if g.menu in ["bag","map","orbit","audio","tune"] and CLOSE.has_point(p):
		g.show_menu("pause" if g.menu=="audio" else "")
	elif g.menu=="audio":
		for i in 3:
			if Rect2(186,111+i*42,268,30).has_point(p):
				choice = i
				dragging = i
				slide()
		if BACK.has_point(p):
			_activate()
	elif g.menu=="orbit" and DEPART.has_point(p):
		_activate()
	elif g.menu=="tune":
		for i in 4:
			if _note_box(i).has_point(p):
				g.tune.answer(g,i)
				return
		if REPLAY.has_point(p):
			_activate()
	elif g.menu == "bag":
		for i in Inventory.RECIPES.size():
			if _recipe(i).has_point(p):
				choice = i
		for i in 10:
			if Rect2(78+(i%4)*43,88+floori(i/4.0)*44,40,41).has_point(p):
				g.work.select(i)
				g.show_menu("")
				return
		if MAKE.has_point(p):
			_activate()
	elif g.menu == "pause":
		for i in MENU.size():
			if _pause_rect(i).has_point(p):
				choice = i
				_activate()
				return
	elif g.menu in ["complete","resonance"] and Rect2(255,201,130,29).has_point(p):
		_activate()
	elif g.menu in ["reset","save_error"]:
		for i in 2:
			if Rect2(185+150*i,201,120,29).has_point(p):
				choice = i
				_activate()
				return

func _pointer() -> void:
	var p: Vector2 = g.pointer
	if not g.mouse_active:
		return
	if g.menu != "" or over_ui():
		draw_colored_polygon(PackedVector2Array([p,p+Vector2(0,14),p+Vector2(4,10),p+Vector2(11,9)]),INK)
		draw_colored_polygon(PackedVector2Array([p+Vector2(1,2),p+Vector2(1,11),p+Vector2(4,8),p+Vector2(8,8)]),PAPER)
	else:
		var tile: Vector2i = g.work.tile
		var active: bool = g.work.reachable and not planet.protected(tile.x,tile.y)
		var c := TEAL if active else GRAY
		if g.slot == 1:
			c = RED
		if g.slot != 1 and g.slot != 6 and g.work.reachable:
			var start: Vector2 = Vector2(tile*16)-g.view.cam
			var id: int = Inventory.TILES[g.slot]
			if id > 0 and active and planet.at(tile.x,tile.y)==0:
				draw_texture_rect_region(ITEMS,Rect2(start-Vector2(4,4),Vector2(24,24)),Rect2(g.slot*24,0,24,24),Color(1,1,1,.62))
			for dx in [-1,1]:
				for dy in [-1,1]:
					var q := start + Vector2(8+dx*8,8+dy*8)
					draw_line(q,q-Vector2(4*dx,0),c)
					draw_line(q,q-Vector2(0,4*dy),c)
			if g.work.progress > 0:
				draw_rect(Rect2(start.x,start.y-4,16,3),INK)
				draw_rect(Rect2(start.x,start.y-3,16*g.work.progress,1),TEAL)
		for dir in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
			draw_line(p+dir*2,p+dir*7,INK,3)
			draw_line(p+dir*3,p+dir*6,c,1)
		draw_rect(Rect2(p,Vector2.ONE),PAPER)

func _draw() -> void:
	if not g:
		return
	tip = ""
	if g.menu == "":
		_life()
		_mission()
		_hotbar()
		var nearby: Dictionary = g.nearby()
		if not nearby.is_empty() and g.recall == 0 and not g.beam and not (g.primary and g.slot==1):
			var label: Vector2 = nearby.at
			label.y = minf(label.y,pilot.position.y-85)
			_tag("[E] "+nearby.text,label-g.view.cam,TEAL)
		if g.recall>0:
			_tag("召回中",Vector2(320,123),TEAL)
			draw_rect(Rect2(279,137,82,5),INK)
			draw_rect(Rect2(280,138,g.recall/1.25*80,3),TEAL)
		if g.saving_time > 0:
			text("已保存",14,330,TEAL)
	else:
		draw_rect(Rect2(0,0,640,360),Color(.02,.037,.104,.68))
		match g.menu:
			"bag": _bag()
			"map": _map()
			"pause": _pause()
			"audio": _audio()
			"orbit": _orbit()
			"flight": _flight()
			"tune": _tuner()
			_: _modal()
	if g.toast_time > 0:
		_tag(g.toast,Vector2(320,341 if g.menu != "" else 275))
	if g.respawn_time > 0:
		draw_rect(Rect2(0,0,640,360),Color(.06,.01,.08,.73))
		text("舱外服重启中",320,160,RED,true,24)
	elif tip != "":
		_tag(tip,g.pointer - Vector2(0,17),TEAL)
	_pointer()
