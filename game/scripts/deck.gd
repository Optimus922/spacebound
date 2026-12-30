extends RefCounted

const Cabin = preload("res://scripts/cabin.gd")
const Planet = preload("res://scripts/planet.gd")
const Inventory = preload("res://scripts/inventory.gd")
const Prologue = preload("res://scripts/prologue.gd")
const HULL = preload("res://art/cabin_hull.png")
const ITEMS = preload("res://art/furnishings.png")
const PEOPLE = preload("res://art/residents.png")
const STALLS = preload("res://art/outposts.png")
const DISTRICTS = preload("res://art/districts.png")
const LIGHT = preload("res://art/light.png")
const STREET = Rect2(335,63,222,26)
const TOWNS = ["TOWN_0","TOWN_1","TOWN_2","TOWN_3","TOWN_4"]
const PLACES = [["PLACE_00","PLACE_01"],["PLACE_10","PLACE_11"],["PLACE_20","PLACE_21"],
	["PLACE_30","PLACE_31"],["PLACE_40","PLACE_41"]]
const VOICES = [["VOICE_00","VOICE_01"],["VOICE_10","VOICE_11"],["VOICE_20","VOICE_21"],
	["VOICE_30","VOICE_31"],["VOICE_40","VOICE_41"]]
const STREET_STOPS = [62,185,343,513]
const PANELS = ["hold","furnish","extend","display","crew","journal","story"]
const BOARD = Rect2(126,264,160,32)
const EXIT = Rect2(575,-95,117,25)
const TALK = Rect2(-52,391,114,26)
const LOG = Rect2(570,391,122,26)
const USE = Rect2(216,391,208,26)
const ACTION = Rect2(301,258,257,30)
const BACK = Rect2(217,274,206,30)
const NEXT = Rect2(428,274,128,30)
const PREV = Rect2(84,274,128,30)
const EXTRA = Vector2(32,-39)
const STARS = [Vector2(-62,-18),Vector2(-34,-35),Vector2(-14,-28),Vector2(4,-15),Vector2(24,-13),EXTRA,Vector2(44,-4),Vector2(53,-28)]
const NOTES = ["CAB_NOTE_FERN","CAB_NOTE_SOFA","CAB_NOTE_BENCH","CAB_NOTE_CLINIC","CAB_NOTE_GARDEN",
	"CAB_NOTE_GALLERY","CAB_NOTE_LANTERN","CAB_NOTE_BOOKS","CAB_NOTE_PROJECTOR","CAB_NOTE_PACK"]
const JOBS = ["CREW_JOB_0","CREW_JOB_1","CREW_JOB_2","CREW_JOB_3","CREW_JOB_4"]
const TALES = ["CREW_TALE_0","CREW_TALE_1","CREW_TALE_2","CREW_TALE_3","CREW_TALE_4"]
const LINES = ["STORY_LINE_0","STORY_LINE_1","STORY_LINE_2","STORY_LINE_3","STORY_LINE_4"]
const GUIDE = ["STORY_0","STORY_1","STORY_2","STORY_3","STORY_4"]
const FURNITURE = [Cabin.FERN,Cabin.SOFA,Cabin.BENCH,Cabin.CLINIC,Cabin.GARDEN,Cabin.GALLERY,
	Cabin.LANTERN,Cabin.BOOKS,Cabin.PROJECTOR,Cabin.EMPTY]
const HUES = [Color("ff835d"),Color("60e4ff"),Color("5ff3a9"),Color("ffb453"),Color("ea93ff")]
var g
var c: Cabin:
	get: return g.cabin
var selected := 0
var crew_id := 0
var facing := 1
var stride := 0.0
var walking := false
var clock := 0.0
var walk_to := -1
var dirty := false
var street := false
var street_x := 184.0
var local_stop := -1
var post := Planet.ORIGIN

func place_post(world: Planet) -> void:
	# Prefer the natural pier. If the player has built or mined there, dock at the protected landing pad.
	post = Planet.ORIGIN
	for dx in [-3,3,-2,2]:
		var x: int = Planet.HOME+dx
		var fits := true
		for column in range(x-1,x+2):
			if not world.solid(column,Planet.SEA):
				fits = false
			for y in range(Planet.SEA-5,Planet.SEA):
				if world.at(column,y)!=Planet.AIR:
					fits = false
		if fits:
			post = Planet.ORIGIN+Vector2(dx*Planet.T,0)
			break

func _init(game) -> void:
	g = game

func board() -> void:
	if street or g.pilot.position.distance_to(Planet.LANDER)>=58 or g.menu not in ["","orbit"]:
		return
	c.inside = not c.inside
	g.pilot.velocity = Vector2.ZERO
	walk_to = -1
	walking = false
	if not c.inside:
		g.pilot.hurt_time = 1.0
		g.view.snap()
	g.show_menu("")
	g.toast_time = 0
	g.sound.play("launch" if c.inside else "recall",Vector2.INF,-16,1.35)
	g.save_game()

func step(dt: float, axis: float) -> void:
	if axis:
		walk_to = -1
	var start := c.x
	if walk_to>=0:
		c.x = move_toward(c.x,Cabin.center(walk_to),dt*144)
	else:
		c.x = clampf(c.x+axis*dt*144,40,Cabin.center(c.slots.size()-1)+28)
	walking = c.x!=start
	if walking:
		facing = 1 if c.x>start else -1
		var old := floori(stride/3)
		stride += absf(c.x-start)/9
		if floori(stride/3)>old:
			g.sound.play("step_metal",Vector2.INF,-16,1.14)
	if walk_to>=0 and c.x==Cabin.center(walk_to):
		walk_to = -1
		use()

func scroll() -> int:
	return clampi(roundi(c.x)-320,0,(c.slots.size()-8)*Cabin.STEP)

func panel(id: String) -> void:
	walk_to = -1
	selected = 0
	g.show_menu(id)
	g.toast_time = 0

func arrange() -> void:
	if not c.movable(c.station()):
		g.note(g.tr("CAB_FIXED"))
		return
	panel("furnish")
	selected = FURNITURE.find(c.slots[c.station()]) if c.slots[c.station()] else 0

func talk() -> void:
	crew_id = c.crew.find(2) if c.inside else g.planet.kind
	if crew_id<0:
		g.note(g.tr("CAB_NONE"),3)
		return
	panel("crew")
	if not c.inside and c.crew[crew_id]==2:
		selected = 1

func next_crew() -> void:
	for offset in Cabin.CREW.size():
		crew_id = (crew_id+1)%Cabin.CREW.size()
		if c.crew[crew_id]==2:
			return

func use() -> void:
	walk_to = -1
	match c.slots[c.station()]:
		Cabin.HELM: panel("orbit")
		Cabin.HATCH: board()
		Cabin.LOCKER: panel("hold")
		Cabin.PHOTO, Cabin.PROJECTOR:
			if not g.repaired:
				g.note(g.tr("STORY_LOCK"),4)
			elif c.chapter in [Cabin.FORK,Cabin.ARCHIVE]:
				panel("journal")
			else:
				panel("story")
		Cabin.BULKHEAD: panel("extend")
		Cabin.BENCH: panel("arsenal")
		Cabin.BOOKS: panel("journal")
		Cabin.GALLERY: panel("display")
		Cabin.SOFA:
			g.pilot.hp = 100
			g.pilot.energy = 100
			g.sound.play("heal")
			g.note(g.tr("CAB_REST"))
		Cabin.GARDEN:
			if c.tend(g.bag):
				g.sound.play("bubbles")
				g.note(g.tr("CAB_GROW") if c.crop>=0 else g.tr("GET_ITEM").format({"item":g.tr("ITEM_FRUIT"),"amount":3}),3)
				g.save_game()
			else:
				g.note(g.tr("SHORT") if c.crop<0 else g.tr("CAB_WAIT").format({"n":ceili(Cabin.HARVEST_TIME-c.crop)}))
		Cabin.CLINIC:
			if g.bag.counts[14]<1 or g.bag.counts[6]>Cabin.MAX_COUNT-2:
				g.note(g.tr("SHORT"))
				return
			g.bag.counts[14] -= 1
			g.bag.counts[6] += 2
			g.note(g.tr("CAB_FIRST_AID"))
			g.sound.play("heal")
			g.save_game()
		Cabin.LANTERN:
			c.lamp_on = not c.lamp_on
			g.sound.play("switch")
		Cabin.FERN: g.note(g.tr("CAB_NOTE_FERN"))
		_: arrange()

func clue() -> String:
	if g.repaired and c.chapter in [Cabin.FORK,Cabin.ARCHIVE]:
		var id := Planet.ICE if c.chapter==Cabin.FORK else Planet.OCEAN
		var world: Planet = g.planet if g.planet.kind==id else g.visited.get(id)
		if world and world.opened[story_site(world)]:
			return g.tr("STORY_TUNED" if id==Planet.ICE else "STORY_POWERED")
	return g.tr(GUIDE[c.chapter] if g.repaired else "STORY_LOCK")

func story_site(world: Planet) -> int:
	if c.chapter==Cabin.FORK and world.frost:
		return 0
	if c.chapter==Cabin.ARCHIVE and world.ocean:
		return 2
	return -1

func _story() -> void:
	if c.chapter==Cabin.UNREAD and STARS[selected]!=EXTRA:
		g.sound.play("deny")
		g.note(g.tr("STORY_WRONG"))
		return
	if c.chapter==Cabin.COMPLETE:
		g.show_menu("")
		return
	if c.chapter in [Cabin.FORK,Cabin.ARCHIVE]:
		var i: int = story_site(g.planet)
		if i<0 or not g.planet.opened[i] or g.nearby().get("type")!="story":
			return
	elif not c.inside or not g.repaired:
		return
	c.chapter += 1
	if c.chapter==Cabin.COMPLETE:
		c.stock[Cabin.PROJECTOR] += 1
	g.sound.play("reward")
	if c.chapter!=Cabin.COMPLETE:
		g.show_menu("")
	g.note(clue(),5)
	g.save_game()

func _merchant() -> void:
	if c.inside:
		next_crew()
		return
	var ok := false
	if selected==1:
		ok = c.exchange(g.bag,crew_id,false)
	elif c.crew[crew_id]==1:
		ok = c.invite(crew_id)
		if ok:
			g.show_menu("")
			g.note(g.tr("CREW_WELCOME").format({"name":g.tr(Cabin.CREW[crew_id])}),4)
	elif c.crew[crew_id]==0:
		ok = c.exchange(g.bag,crew_id,true)
	else:
		return
	if ok:
		g.sound.play("reward")
		if selected==1:
			var offer: Dictionary = Cabin.BARTER[crew_id]
			g.note(g.tr("CREW_REWARD").format({"item":g.tr(Inventory.NAMES[offer.give]),"n":offer.quantity}))
		g.save_game()
	else:
		g.sound.play("deny")
		g.note(g.tr("SHORT"))

func _transfer(deposit: bool, all_items: bool) -> void:
	var id: int = Cabin.CARGO[selected]
	var n: int = g.bag.counts[id] if deposit else c.cargo[id]
	if n>0 and c.transfer(g.bag,id,(1 if deposit else -1)*(n if all_items else 1)):
		dirty = true
		g.sound.play("switch")
	else:
		g.sound.play("deny")

func confirm() -> void:
	match g.menu:
		"crew": _merchant()
		"story": _story()
		"extend":
			if c.level()==Cabin.EXPANSIONS.size():
				g.show_menu("")
			elif c.expand(g.bag):
				g.show_menu("")
				g.sound.play("craft")
				g.note(g.tr("CAB_EXPANDED"))
				g.save_game()
			else:
				g.note(g.tr("SHORT"))
		"furnish":
			var id: int = FURNITURE[selected]
			if c.install(g.bag,c.station(),id):
				g.sound.play("lay_metal")
				g.show_menu("")
				g.note(g.tr("CAB_PACKED" if id==Cabin.EMPTY else "CAB_PLACED"))
				g.save_game()
			else:
				g.sound.play("deny")
		"hold": _transfer(true,false)
		_: g.show_menu("")

func input(k: int, shift: bool) -> void:
	if street and g.menu=="":
		match k:
			KEY_E, KEY_ENTER, KEY_SPACE: visit()
			KEY_N, KEY_V: toggle_town()
		return
	if g.menu=="crew" and not c.inside and k==KEY_V:
		toggle_town()
		return
	if g.menu=="":
		walk_to = -1
		match k:
			KEY_N: board()
			KEY_E, KEY_ENTER, KEY_SPACE: use()
			KEY_M: panel("orbit")
			KEY_C: arrange()
			KEY_J: panel("journal")
			KEY_P: talk()
			KEY_B, KEY_I, KEY_TAB: panel("bag")
			KEY_G: panel("arsenal")
			KEY_V: panel("gear")
			KEY_F5: g.save_game(true)
		return
	if g.menu=="crew" and c.inside and k==KEY_P:
		next_crew()
		return
	if g.menu=="hold" and k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
		_transfer(k in [KEY_RIGHT,KEY_D],shift)
		return
	if k in [KEY_ENTER,KEY_KP_ENTER,KEY_E,KEY_SPACE]:
		confirm()
		return
	var count := 0
	match g.menu:
		"crew": count = 1 if c.inside else 2
		"hold": count = Cabin.CARGO.size()
		"furnish": count = FURNITURE.size()
		"story": count = STARS.size() if c.chapter==Cabin.UNREAD else 0
	if g.menu=="crew" and not c.inside and c.crew[crew_id]==2:
		selected = 1
		return
	if count>0:
		if k in [KEY_UP,KEY_W,KEY_LEFT,KEY_A]:
			selected = posmod(selected-1,count)
		elif k in [KEY_DOWN,KEY_S,KEY_RIGHT,KEY_D]:
			selected = (selected+1)%count

func _row(i: int) -> Rect2:
	return Rect2(74,66+i*23,204,22)

func _transfer_box(i: int) -> Rect2:
	return Rect2(300+(i%2)*130,202+(i/2)*37,124,30)

func _offer_box(i: int) -> Rect2:
	return Rect2(80+i*245,157,235,107)

func click(button: int, point: Vector2) -> void:
	point -= g.hud.position
	if button==MOUSE_BUTTON_RIGHT:
		if g.menu!="":
			g.show_menu("")
		elif street:
			toggle_town()
		elif c.inside:
			arrange()
		return
	if button==MOUSE_BUTTON_WHEEL_UP or button==MOUSE_BUTTON_WHEEL_DOWN:
		input(KEY_UP if button==MOUSE_BUTTON_WHEEL_UP else KEY_DOWN,false)
		return
	if button!=MOUSE_BUTTON_LEFT:
		return
	if g.menu=="":
		var scene_point: Vector2 = g.hud.SCENE.affine_inverse()*point
		if street:
			if EXIT.has_point(point):
				toggle_town()
			elif USE.has_point(point):
				visit()
			elif scene_point.y>65 and scene_point.y<275:
				walk_to = nearest_stop(scene_point.x)
			return
		if EXIT.has_point(point):
			board()
		elif LOG.has_point(point):
			panel("journal")
		elif TALK.has_point(point):
			talk()
		elif USE.has_point(point):
			use()
		elif scene_point.y>=110 and scene_point.y<=265:
			var index := floori((scene_point.x+scroll()-32+.001)/Cabin.STEP)
			if index>=0 and index<c.slots.size():
				walk_to = index
		return
	if g.hud.CLOSE.has_point(point):
		g.show_menu("")
		return
	match g.menu:
		"furnish","hold":
			var first := (selected/10)*10
			for i in 10:
				var limit := Cabin.CARGO.size() if g.menu=="hold" else FURNITURE.size()
				if _row(i).has_point(point) and first+i<limit:
					selected = first+i
					return
			if g.menu=="furnish" and ACTION.has_point(point):
				confirm()
			elif g.menu=="hold":
				for i in 4:
					if _transfer_box(i).has_point(point):
						_transfer(i%2==1,i>=2)
				if _page_box(false).has_point(point) or _page_box(true).has_point(point):
					selected = posmod(first/10+(-1 if _page_box(false).has_point(point) else 1),ceili(Cabin.CARGO.size()/10.0))*10
		"extend":
			if ACTION.has_point(point):
				confirm()
		"crew":
			if not c.inside and STREET.has_point(point):
				toggle_town()
				return
			if c.inside:
				if NEXT.has_point(point):
					next_crew()
				elif BACK.has_point(point):
					g.show_menu("")
			else:
				for i in 2:
					if _offer_box(i).has_point(point):
						if i==0 and c.crew[crew_id]==2:
							return
						selected = i
						confirm()
		"story":
			if c.chapter==Cabin.UNREAD:
				for i in STARS.size():
					if point.distance_to(Vector2(440,138)+STARS[i])<9:
						selected = i
						confirm()
						return
				if PREV.has_point(point) or NEXT.has_point(point):
					input(KEY_LEFT if PREV.has_point(point) else KEY_RIGHT,false)
			if BACK.has_point(point):
				confirm()
		_:
			if BACK.has_point(point):
				g.show_menu("")


func _person(canvas: CanvasItem, id: int, p: Vector2, scale := 1, flip := false, base := Transform2D.IDENTITY) -> void:
	var frame := int(fposmod(g.ticks*.08+id*3,19.0))
	frame = 3 if frame==18 else [0,1,2,0][frame%4]
	canvas.draw_set_transform_matrix(base*Transform2D(0,Vector2(-scale if flip else scale,scale),0,p.round()))
	canvas.draw_texture_rect_region(PEOPLE,Rect2(-20,-48,40,48),Rect2((id*4+frame)*40,0,40,48))
	canvas.draw_set_transform_matrix(base)

func outpost(v, pos: Vector2, base := Transform2D.IDENTITY) -> void:
	if pos.x< -60 or pos.x>g.view.VIEW_WIDTH+60 or pos.y<0 or pos.y>g.view.VIEW_HEIGHT+95:
		return
	var id: int = g.planet.kind
	v.draw_texture_rect_region(STALLS,Rect2(pos-Vector2(39,77),Vector2(78,77)),Rect2(id*78,0,78,77))
	if c.crew[id]!=2:
		_person(v,id,pos,1,street_x<pos.x if street and v==g.hud else g.pilot.position.x<post.x,base)
		var mark := pos-Vector2(0,86+roundf(sin(g.elapsed*3)*2))
		v.draw_circle(mark,6,Color("10132b"))
		v.draw_rect(Rect2(mark-Vector2(1,4),Vector2(2,5)),HUES[id])
		v.draw_rect(Rect2(mark+Vector2(-1,2),Vector2(2,2)),HUES[id])
	else:
		v.draw_rect(Rect2(pos-Vector2(10,27),Vector2(20,27)),Color("152638"))
		v.draw_rect(Rect2(pos-Vector2(8,25),Vector2(16,14)),Color("1b6571"))
		v.draw_rect(Rect2(pos-Vector2(5,20),Vector2(10,2)),Color("89ffcb"))
	_shine(v,pos-Vector2(0,37),33,HUES[id],.13)

func _shine(h, p: Vector2, radius: float, tint: Color, opacity: float) -> void:
	h.draw_texture_rect(LIGHT,Rect2(p-Vector2.ONE*radius,Vector2.ONE*radius*2),false,Color(tint,opacity))

func _claimed(i: int) -> bool:
	var world: Planet = g.planet if i==g.planet.kind else g.visited.get(i)
	return world and world.prize_claimed

func _furniture(h, id: int, pos: Vector2) -> void:
	h.draw_texture_rect_region(ITEMS,Rect2(pos-Vector2(36,96),Vector2(72,96)),Rect2(id*72,0,72,96))
	var pulse := .75+.25*sin(clock*2.6)
	match id:
		Cabin.PHOTO:
			_shine(h,pos-Vector2(0,36),30,h.GOLD,.21)
			if c.chapter in [Cabin.UNREAD,Cabin.COMPARE] and g.repaired:
				var star := pos-Vector2(-9,44)
				_shine(h,star,17,h.TEAL,pulse)
				h.draw_circle(star,2,h.PAPER)
		Cabin.GARDEN:
			var growth := clampf(c.crop/Cabin.HARVEST_TIME,0,1)
			for i in 3:
				var root := pos+Vector2((i-1)*12,-22)
				var top := root-Vector2(0,roundf((21+i%2*8)*growth+7))
				h.draw_line(root,top,h.TEAL,2)
				h.draw_circle(top+Vector2(3,1),4,Color("7fc673"))
				h.draw_circle(top-Vector2(2,1),3,Color("a8ef82"))
				if growth>=1:
					h.draw_circle(top-Vector2(0,3),4,Color("ff613b"))
					h.draw_circle(top-Vector2(1,4),1,h.PAPER)
			if c.crop>=0:
				h.draw_rect(Rect2(pos.x-24,pos.y-16,48*growth,2),h.GOLD)
			_shine(h,pos-Vector2(0,43),42,h.TEAL,.2)
		Cabin.GALLERY:
			for i in 5:
				var pt := pos+Vector2((i%3-1)*18+9*(i/3),-46+(i/3)*23)
				_trophy(h,i,pt,1,h.SCENE)
		Cabin.LANTERN:
			if c.lamp_on:
				_shine(h,pos-Vector2(0,49),89,h.GOLD,.56)
		Cabin.PROJECTOR:
			h.draw_colored_polygon(PackedVector2Array([pos+Vector2(-6,-18),pos+Vector2(6,-18),pos+Vector2(32,-69),pos+Vector2(-32,-69)]),Color(h.TEAL,.12))
			_trace(h,pos-Vector2(0,49),.52)
		Cabin.HELM,Cabin.CLINIC:
			_shine(h,pos-Vector2(0,49),36,h.TEAL,.22*pulse)

func _trophy(h, i: int, p: Vector2, size: int, base := Transform2D.IDENTITY) -> void:
	var lit := _claimed(i)
	var tint: Color = HUES[i] if lit else h.EDGE
	if lit:
		_shine(h,p,13*size,tint,.4)
	h.draw_set_transform_matrix(base*Transform2D(0,Vector2.ONE*size,0,p.round()))
	h.draw_rect(Rect2(-6,5,12,2),h.GOLD if lit else h.EDGE)
	h.draw_rect(Rect2(-3,2,6,3),tint)
	match i:
		0:
			h.flat(Rect2(-6,-5,12,8),tint,2)
			h.draw_rect(Rect2(-4,-2,8,2),h.INK)
		1:
			for x in [-4,0,4]:
				h.draw_line(Vector2(x,2),Vector2(x,-6+absi(x)*.5),tint,3)
		2:
			h.draw_arc(Vector2(0,-2),5,.7,5.6,10,tint,3)
		3:
			h.draw_rect(Rect2(-2,-6,4,9),tint)
			h.draw_rect(Rect2(-7,-5,14,5),tint)
		4:
			h.draw_circle(Vector2(0,-2),6,tint)
			h.draw_circle(Vector2(2,-4),5,h.INK)
	h.draw_set_transform_matrix(base)

func _trace(h, at: Vector2, scale: float) -> void:
	var prev := at
	for j in 18:
		var p := at+Vector2(j*5-42,13*sin(j*.23+1.7))*scale
		if j:
			h.draw_line(prev,p,Color(h.TEAL,.7),1)
		if j%4==0:
			h.draw_circle(p,2*scale,h.PAPER)
		if j==int(g.ticks/9)%18:
			_shine(h,p,16*scale,h.TEAL,.9)
			h.draw_circle(p,3*scale,h.GOLD)
		prev = p

func draw(h) -> void:
	var offset := scroll()
	h.draw_rect(Rect2(-h.position,h.SCREEN_SIZE),Color("0a1020"))
	h.scene_transform()
	h.draw_texture_rect(Prologue.DRIFT,Rect2(-28-offset*.03,0,690,300),false,Color(.88,.84,1))
	for j in 116:
		var x := fposmod(j*203.61-clock*(2+j%4)-offset*.09,640)
		var y := fposmod(j*37.71,246)
		h.draw_rect(Rect2(roundf(x),roundf(y),1+j%2,1),Color(h.PAPER,.68+.3*sin(clock+j)))
	var center := Vector2(356+roundf(7*sin(clock*.06))-roundf(offset*.14),142+roundf(4*sin(clock*.11)))
	_shine(h,center,140,HUES[g.planet.kind],.23)
	h.draw_texture_rect(h.GLOBES[g.planet.kind],Rect2(center-Vector2(123,74),Vector2(246,148)),false)
	for i in c.slots.size():
		var x := Cabin.center(i)-offset
		if x< -36 or x>676:
			continue
		h.draw_texture_rect_region(HULL,Rect2(x-36,0,72,300),Rect2(i%4*72,0,72,300))
		if c.lamp_on and i%2==0:
			_shine(h,Vector2(x,82),83,h.GOLD,.27)
		if i<c.visits.size() and c.visits[i]==3:
			var pt := Vector2(x+21,79)
			h.draw_colored_polygon(PackedVector2Array([pt,pt+Vector2(13,0),pt+Vector2(13,22),pt+Vector2(7,17),pt+Vector2(0,22)]),HUES[i])
			h.draw_rect(Rect2(pt+Vector2(2,3),Vector2(9,2)),h.INK)
			h.draw_circle(pt+Vector2(6,10),3,h.PAPER)
		if c.slots[i]!=Cabin.EMPTY:
			_furniture(h,c.slots[i],Vector2(x,254))
		else:
			h.draw_rect(Rect2(x-15,249,30,2),h.EDGE)
			h.draw_line(Vector2(x,233),Vector2(x,243),h.GRAY,2)
			h.draw_line(Vector2(x-5,238),Vector2(x+5,238),h.GRAY,2)
	for x in [0-offset,608+(c.slots.size()-8)*72-offset]:
		h.draw_rect(Rect2(x,0,32,300),h.INK)
		h.flat(Rect2(x+2,52,28,223),Color("27304c"),6)
		for j in 8:
			h.draw_rect(Rect2(x+6,77+j*20,20,11),Color("15192e"))
			h.draw_rect(Rect2(x+7,78+j*20,17,2),h.EDGE)
		h.draw_rect(Rect2(x+13,130,6,56),h.INK)
		h.draw_rect(Rect2(x+15,132,2,52),h.TEAL)
	if not c.lamp_on:
		h.draw_rect(Rect2(0,0,640,300),Color(.03,.04,.18,.34))
	for i in c.crew.size():
		if c.crew[i]!=2:
			continue
		var at := Vector2(102+i*104-offset+roundf(14*sin(.28*clock+i*3)),254)
		_person(h,i,at,1,c.x-offset<at.x,h.SCENE)
	var pos := Vector2(roundf(c.x)-offset,254)
	h.draw_rect(Rect2(pos.x-12,252,24,2),h.INK)
	var frame := (1+int(stride)%6) if walking else (9 if sin(clock*3.1)>.48 else 0)
	h.draw_set_transform_matrix(h.SCENE*Transform2D(0,Vector2(facing,1),0,pos))
	h.draw_texture_rect_region(h.SUIT,Rect2(-20,-40,40,40),Rect2(40*frame,0,40,40))
	h.draw_set_transform(Vector2.ZERO)

func _bars(h, title: String, status: String, exit_label: String) -> void:
	var top: float = h.SCENE.origin.y
	var bottom: float = (h.SCENE*Vector2(0,300)).y
	h.draw_rect(Rect2(-h.position.x,-h.position.y,h.SCREEN_SIZE.x,top+h.position.y),h.INK)
	h.draw_rect(Rect2(-h.position.x,bottom,h.SCREEN_SIZE.x,h.SCREEN_SIZE.y-h.position.y-bottom),h.INK)
	for y in [top-1,bottom]:
		h.draw_rect(Rect2(-h.position.x,y,h.SCREEN_SIZE.x,1),h.EDGE)
	h.text(title,-52,EXIT.get_center().y-8,h.GOLD)
	h.text(status,320,EXIT.get_center().y-8,h.TEAL,true)
	h._button(EXIT,exit_label)

func controls(h) -> void:
	_bars(h,g.tr("CAB_SHIP").format({"name":g.planet.title()}),g.tr("CAB_DEMO" if g.cabin_demo else "CAB_SONG"),g.tr("CAB_LEAVE"))
	var index := c.station()
	var id := c.slots[index]
	var x := Cabin.center(index)-scroll()
	h.draw_rect(h.SCENE*Rect2(x-31,255,62,3),h.TEAL)
	var task: String = g.tr(Cabin.TITLES[id])
	if id==Cabin.GARDEN:
		task = g.tr("CAB_SOW" if c.crop<0 else "CAB_REAP" if c.crop>=Cabin.HARVEST_TIME else "CAB_WAIT").format({"n":ceili(Cabin.HARVEST_TIME-c.crop)})
	h._tag(g.tr(Cabin.TITLES[id]),(h.SCENE*Vector2(x,135+roundf(sin(clock*2)*2))).round(),h.TEAL)
	h._button(TALK,g.tr("CAB_TALK").format({"n":c.crew.count(2)}))
	h._button(LOG,g.tr("CAB_GUIDE"))
	h._button(USE,g.tr("CAB_IDLE") if id==Cabin.EMPTY else g.tr("CAB_WALK").format({"name":task}),true)
	h.text(g.tr("CAB_PLAY"),320,439,h.GRAY,true)
	if g.saving_time>0:
		h.text(g.tr("SAVED"),-52,439,h.TEAL)


func _hold(h) -> void:
	h._panel(g.tr("CAB_LOCKER"))
	var page := selected/10
	for j in 10:
		var i := page*10+j
		if i>=Cabin.CARGO.size():
			break
		var r := _row(j)
		var item: int = Cabin.CARGO[i]
		h._button(r,g.tr(Inventory.NAMES[item]),selected==i)
		h.icon(item,r.position.x+3,r.position.y-1)
		if c.cargo[item]>0:
			h.draw_circle(r.end-Vector2(11,11),3,h.GOLD)
	var id: int = Cabin.CARGO[selected]
	h.frame(Rect2(297,68,261,118))
	h.icon(id,313,83)
	h.text(g.tr(Inventory.NAMES[id]),350,87,h.GOLD)
	h.text(g.tr("CAB_HOLD_ITEM").format({"n":g.bag.counts[id]}),318,120,h.TEAL)
	h.text(g.tr("CAB_HOLD_CARGO").format({"n":c.cargo[id]}),318,146,h.PAPER)
	for i in 4:
		h._button(_transfer_box(i),g.tr(["CAB_TAKE","CAB_STORE","CAB_ALL_TAKE","CAB_ALL_STORE"][i]),false,
			g.bag.counts[id]>0 if i%2 else c.cargo[id]>0)
	h._button(_page_box(false),"<")
	h._button(_page_box(true),">")
	h.text("%d / %d"%[page+1,ceili(Cabin.CARGO.size()/10.0)],428,277,h.GRAY,true)
	h.text(g.tr("CAB_HOLD_HELP"),320,304,h.GRAY,true)

func _page_box(forward: bool) -> Rect2:
	return Rect2(484 if forward else 300,274,70,22)

func _cost(h, cost: Dictionary, y: int) -> void:
	for item: int in cost:
		h.icon(item,308,y-4)
		h.text(g.tr("CAB_PRICE").format({"name":g.tr(Inventory.NAMES[item]),"have":g.bag.counts[item],"need":cost[item]}),
			338,y,h.TEAL if g.bag.counts[item]>=cost[item] else h.RED)
		y += 25

func _furnish(h) -> void:
	h._panel(g.tr("CAB_FIT").format({"n":c.station()+1}))
	for i in FURNITURE.size():
		var item: int = FURNITURE[i]
		var name: String = g.tr(Cabin.TITLES[item] if item!=Cabin.EMPTY else "CAB_REMOVE")
		h._button(_row(i),name,i==selected,c.available(item) or item==Cabin.EMPTY)
		if c.stock[item]>0:
			h.text(str(c.stock[item]),257,_row(i).position.y+3,h.GOLD)
	var id: int = FURNITURE[selected]
	var current := c.slots[c.station()]
	h.text(g.tr("CAB_DETAILS").format({"name":g.tr(Cabin.TITLES[current])}),429,68,h.GRAY,true)
	var shown := current if id==Cabin.EMPTY else id
	h.draw_texture_rect_region(ITEMS,Rect2(393,85,72,67),Rect2(72*shown,0,72,96))
	h.text(g.tr(NOTES[selected]),429,157,h.PAPER,true)
	var label: String
	var ok := true
	if current==id:
		label = g.tr("CAB_SAME")
		ok = false
	elif id==Cabin.EMPTY:
		label = g.tr("CAB_REMOVE")
	elif not c.available(id):
		label = g.tr("CAB_FIND")
		ok = false
	elif c.stock[id]>0:
		label = g.tr("CAB_UNPACK").format({"n":c.stock[id]})
	elif id==Cabin.PROJECTOR:
		label = g.tr("CAB_MOVED")
		ok = false
	else:
		_cost(h,Cabin.COSTS[id],181)
		ok = c.can_pay(g.bag,Cabin.COSTS[id])
		label = g.tr("CAB_MAKE" if ok else "SHORT")
	h._button(ACTION,label,true,ok)
	h.text(g.tr("CAB_SELECT"),320,303,h.GRAY,true)

func _extend(h) -> void:
	h._panel(g.tr("CAB_EXTEND"))
	for i in 3:
		var x := 85+i*159
		var open := i<=c.level()
		h.frame(Rect2(x,76,151,67),h.TEAL if open else h.EDGE)
		for k in 4:
			var pt := Rect2(x+5+k*35,86,34,46)
			h.flat(pt,h.EDGE if open else h.INK)
			var id := i*4+k+4
			if open and id<c.slots.size():
				h.draw_texture_rect_region(ITEMS,pt,Rect2(c.slots[id]*72,0,72,96))
			else:
				h.text("+",pt.get_center().x,101,h.GRAY,true)
	if c.level()==Cabin.EXPANSIONS.size():
		h.text(g.tr("CAB_FULL"),320,185,h.GOLD,true)
		h._button(ACTION,g.tr("STORY_EXIT"),true)
	else:
		var cost: Dictionary = Cabin.EXPANSIONS[c.level()]
		h.text(g.tr("CAB_TIER").format({"n":c.level()+2}),320,149,h.GOLD,true)
		_cost(h,cost,178)
		h._button(ACTION,g.tr("CAB_BUILD"),true,c.can_pay(g.bag,cost))
	h.text(g.tr("CAB_SELECT"),320,303,h.GRAY,true)

func _crew(h) -> void:
	var id := crew_id
	var job := c.crew[id]==0
	h._panel(g.tr(Cabin.CREW[id]))
	_person(h,id,Vector2(133,152),2)
	h.text(g.tr(Planet.TITLES[id]),193,75,HUES[id])
	if not c.inside:
		h._button(STREET,g.tr("TOWN_LEAVE" if street else "TOWN_ENTER").format({"name":g.tr(TOWNS[id])}))
	h.text(g.tr(TALES[id] if c.inside else JOBS[id] if job else "CREW_THANKS" if c.crew[id]==1 else "CREW_JOINED"),193,109,h.PAPER)
	if c.inside:
		h._stars(Rect2(80,162,480,96),1)
		var n := 0
		for i in 5:
			if c.crew[i]==2:
				var x := 320+84*n-(c.crew.count(2)-1)*42
				_person(h,i,Vector2(x,231))
				if id==i:
					h.draw_rect(Rect2(x-19,235,38,2),h.TEAL)
				n += 1
		h._button(BACK,g.tr("CREW_END"))
		h._button(NEXT,g.tr("CREW_NEXT"),true)
		return
	for j in 2:
		var rect := _offer_box(j)
		var x := rect.position.x+12
		h.frame(rect,h.TEAL if j==selected else h.EDGE)
		var label := "CREW_SHOP" if j==1 else "CREW_HELP" if job else "CREW_RECRUIT" if c.crew[id]==1 else "CREW_JOINED"
		h.text(g.tr(label),x,167,h.GOLD)
		if j==0 and not job:
			h.text(g.tr("CAB_TALK").format({"n":c.crew.count(2)}),x,203,h.TEAL)
			continue
		var offer: Dictionary = Cabin.CONTRACTS[id] if j==0 else Cabin.BARTER[id]
		var have: int = g.bag.counts[offer.want]
		h.text(g.tr("CREW_COST").format({"item":g.tr(Inventory.NAMES[offer.want]),"n":offer.amount}),x,191,h.PAPER)
		h.text(g.tr("CAB_HOLD_ITEM").format({"n":have}),x,211,h.GRAY if have>=offer.amount else h.RED)
		h.text(g.tr("CREW_REWARD").format({"item":g.tr(Inventory.NAMES[offer.give]),"n":offer.quantity}),x,235,h.TEAL)
	h.text(g.tr("CREW_HINT"),320,286,h.GRAY,true)

func _journal(h) -> void:
	h._panel(g.tr("STORY_TITLE"))
	h.text(clue(),320,72,h.GOLD,true)
	h.text(g.tr("STORY_DEMO" if g.cabin_demo and c.chapter in [Cabin.FORK,Cabin.ARCHIVE] else "STORY_LOG_HELP"),320,97,h.GRAY,true)
	h.text(g.tr("CREW_LOG").format({"n":c.crew.count(2)}),320,128,h.TEAL,true)
	for i in 5:
		var x := 118+i*101
		h.frame(Rect2(x-46,154,92,106),HUES[i] if c.crew[i] else h.EDGE)
		_person(h,i,Vector2(x,210))
		h.text(g.tr(Planet.TITLES[i]),x,215,h.PAPER,true)
		h.text(g.tr(["CREW_WAIT","CREW_FREE","CREW_JOINED"][c.crew[i]]),x,236,h.TEAL if c.crew[i] else h.GRAY,true)
	h._button(BACK,g.tr("STORY_EXIT"),true)

func _story_view(h) -> void:
	h._panel(g.tr("STORY_TITLE"))
	var stage := c.chapter
	if stage==Cabin.UNREAD:
		for i in 2:
			var center := Vector2(200+240*i,138)
			Prologue.photo(h,center,1)
			h.draw_rect(Rect2(center.x-103,192,206,19),Color("ffebbd"))
			h.text(g.tr("STORY_ORIGINAL" if i==0 else "STORY_RETURN"),center.x,193,h.INK,true,12,false)
		var target: Vector2 = Vector2(440,138)+EXTRA
		h.draw_rect(Rect2(target-Vector2(2,0),Vector2(5,1)),Color("fff3c5"))
		h.draw_rect(Rect2(target-Vector2(0,2),Vector2(1,5)),Color("fff3c5"))
		h.draw_circle(Vector2(440,138)+STARS[selected],8,h.TEAL,false,1)
		h._button(PREV,g.tr("STORY_LEFT"))
		h._button(NEXT,g.tr("STORY_RIGHT"))
		h.text(g.tr("STORY_GUESS"),320,246,h.GRAY,true)
	else:
		h._stars(Rect2(80,69,480,145),.8)
		if stage==Cabin.FORK:
			for j in 3:
				var x := 200+j*120
				for i in 27:
					var v := roundi((8+19*sin(i*.4+g.ticks*.05+j))*sin(PI*i/27))
					h.draw_rect(Rect2(x-54+i*4,135-absi(v),2,2*absi(v)+1),HUES[j+1])
		else:
			Prologue.photo(h,Vector2(320,138),1)
			_trace(h,Vector2(320,119),1.5)
		h._tag(g.tr("STORY_SIGN"),Vector2(320,201),h.TEAL)
	h.text(g.tr(LINES[stage]),320,220,h.PAPER,true)
	var label := "STORY_CHECK" if stage==Cabin.UNREAD else "STORY_FINISH" if stage==Cabin.COMPARE else "STORY_EXIT" if stage==Cabin.COMPLETE else "STORY_TRACE"
	h._button(BACK,g.tr(label),true)

func _display(h) -> void:
	h._panel(g.tr("CAB_GALLERY"))
	var count := 0
	for i in 5:
		var x := 118+i*101
		var lit := _claimed(i)
		count += int(lit)
		h.frame(Rect2(x-46,89,92,138),HUES[i] if lit else h.EDGE)
		_trophy(h,i,Vector2(x,136),4)
		h.text(g.tr(Planet.TITLES[i]),x,179,h.PAPER,true)
		h.text(g.tr(Planet.TRIALS[i].name if lit else "CAB_NO_TROPHY"),x,201,HUES[i] if lit else h.GRAY,true)
	h.text(g.tr("CAB_TROPHIES").format({"n":count}),320,243,h.GOLD,true)
	h._button(BACK,g.tr("STORY_EXIT"),true)

func draw_panel(h) -> void:
	match g.menu:
		"hold": _hold(h)
		"furnish": _furnish(h)
		"extend": _extend(h)
		"crew": _crew(h)
		"journal": _journal(h)
		"story": _story_view(h)
		"display": _display(h)


func toggle_town() -> void:
	if c.inside or not g.repaired or g.pilot.position.distance_to(post)>=33:
		return
	street = not street
	walk_to = -1
	local_stop = -1
	street_x = 205.0
	walking = false
	g.show_menu("")
	g.toast_time = 0
	if not street:
		g.pilot.hurt_time = 1.0
		g.view.snap()

func nearest_stop(x: float) -> int:
	var index := 0
	for j in STREET_STOPS.size():
		if absf(x-STREET_STOPS[j])<absf(x-STREET_STOPS[index]):
			index = j
	return index

func town_step(dt: float, axis: float) -> void:
	var start := street_x
	if axis:
		walk_to = -1
	if walk_to>=0:
		street_x = move_toward(street_x,STREET_STOPS[walk_to],dt*144)
	else:
		street_x = clampf(street_x+axis*dt*144,40,595)
	walking = start!=street_x
	if walking:
		facing = 1 if street_x>start else -1
		stride += absf(street_x-start)/9
		local_stop = -1
		if g.ticks%17==0:
			g.sound.play("step_wood",Vector2.INF,-15)
	if walk_to>=0 and street_x==STREET_STOPS[walk_to]:
		walk_to = -1
		visit()

func visit() -> void:
	walk_to = -1
	var index := nearest_stop(street_x)
	if index==0:
		toggle_town()
	elif index==1:
		talk()
	else:
		local_stop = index-2
		var id: int = g.planet.kind
		if c.visits[id] & (1<<local_stop)==0:
			c.visits[id] |= 1<<local_stop
			if c.visits[id]==3:
				g.sound.play("reward")
				g.note(g.tr("TOWN_GIFT"),4)
			else:
				g.sound.play("signal")
			g.save_game()

func draw_town(h) -> void:
	var id: int = g.planet.kind
	h.draw_rect(Rect2(-h.position,h.SCREEN_SIZE),Color("0a1020"))
	h.scene_transform()
	h.draw_texture_rect_region(DISTRICTS,Rect2(0,0,640,300),Rect2(id*640,0,640,300))
	for j in 42:
		var x := fposmod(71.26*j+9*sin(clock+j),640)
		var y := fposmod(j*37+clock*(9+j%6)*(-1 if id in [2,3] else 1),238)
		h.draw_rect(Rect2(roundf(x),roundf(y),2,2),Color(HUES[id],.62))
	outpost(h,Vector2(185,254),h.SCENE)
	for j in 2:
		var x: int = STREET_STOPS[j+2]
		_person(h,id,Vector2(x+31,254),1,street_x<x+31,h.SCENE)
		_shine(h,Vector2(x,214),51,HUES[id],.26)
	_person(h,id,Vector2(430+roundf(22*sin(clock*.62)),254),1,cos(clock*.62)<0,h.SCENE)
	var frame := 1+int(stride)%6 if walking else 0
	h.draw_set_transform_matrix(h.SCENE*Transform2D(0,Vector2(facing,1),0,Vector2(roundf(street_x),254)))
	h.draw_texture_rect_region(h.SUIT,Rect2(-20,-40,40,40),Rect2(40*frame,0,40,40))
	h.draw_set_transform(Vector2.ZERO)
	for j in 2:
		var at: Vector2 = h.SCENE*Vector2(STREET_STOPS[j+2],160)
		h._tag(g.tr(PLACES[id][j]),at.round(),h.TEAL if c.visits[id] & (1<<j) else h.GOLD)

func town_controls(h) -> void:
	var id: int = g.planet.kind
	var n := int(c.visits[id]&1)+int(c.visits[id]>>1)
	var title: String = g.tr("CAB_SITE").format({"planet":g.planet.title(),"name":g.tr(TOWNS[id])})
	_bars(h,title,g.tr("TOWN_PROGRESS").format({"n":n}),g.tr("TOWN_EXIT"))
	var index := nearest_stop(street_x)
	var label: String = g.tr(PLACES[id][index-2] if index>=2 else "TOWN_TRADE" if index==1 else "CAB_HATCH")
	h._button(USE,g.tr("CAB_WALK").format({"name":label}),true)
	h.text(g.tr(VOICES[id][local_stop]) if local_stop>=0 else g.tr("TOWN_HINT"),320,354,h.PAPER,true)
	h.text(g.tr("TOWN_HINT") if local_stop>=0 else title,320,439,h.GRAY,true)
