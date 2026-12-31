extends Node2D

const Planet = preload("res://scripts/planet.gd")
const Biomes = preload("res://scripts/biomes.gd")
const Inventory = preload("res://scripts/inventory.gd")
const Pilot = preload("res://scripts/pilot.gd")
const Foe = preload("res://scripts/foe.gd")
const PrizeView = preload("res://scripts/view.gd")
const FONT = preload("res://fonts/fusion-pixel-12px-monospaced-zh_hans.ttf")
const ITEMS = preload("res://art/items.png")
const GUNS = preload("res://art/sidearms.png")
const PARTS = preload("res://art/bio_parts.png")
const CASES = preload("res://art/caches.png")
const ARMORY = Rect2(519,318,32,31)
const WORK_TAB = Rect2(421,36,122,21)
const ARM_ACTION = Rect2(327,266,186,28)
const TAKE = Rect2(326,248,133,27)
const KEEP = Rect2(181,248,133,27)
const SUIT = preload("res://art/pilot.png")
const INK = Color("090e20")
const EDGE = Color("536381")
const BODY = Color("131a32")
const PAPER = Color("fff8df")
const GRAY = Color("a6b8cf")
const TEAL = Color("63f4df")
const GOLD = Color("ffc45c")
const RED = Color("ff7168")
const MENU = ["PAUSE_PLAY","PAUSE_SAVE","PAUSE_FULLSCREEN","PAUSE_SHAKE","PAUSE_SOUND",
	"INT_REPLAY","GUIDE_ON","LANG_NAME","PAUSE_RESET","PAUSE_QUIT"]
const GLOBES = [preload("res://art/estuary.png"),preload("res://art/saturn.png"),preload("res://art/thalune.png"),
	preload("res://art/kilnaxis.png"),preload("res://art/vellora.png")]
const NOTES = [Color("78e6ec"),Color("ffbc60"),Color("f394c7"),Color("bda4ff")]
const DEPART = Rect2(298,264,216,32)
const REPLAY = Rect2(252,270,136,28)
const BACK = Rect2(254,258,132,29)
const WIDTH_BUTTON = Rect2(79,319,65,27)
const HOT = Rect2(150,315,340,36)
const BAG = Rect2(557,318,32,31)
const REGION = Rect2(485,10,144,40)
const QUEST = Rect2(485,53,144,43)
const CHART = Rect2(64,95,512,144)
const LOCATE = Rect2(452,64,113,24)
const ZOOM = Rect2(439,281,126,22)
const MAP = Rect2(595,318,32,31)
const MAKE = Rect2(420,265,141,29)
const CLOSE = Rect2(556,36,21,21)
const SCREEN_SIZE := PrizeView.VIEW_SIZE
const UI_SIZE := Vector2(640,360)
const INSET := (SCREEN_SIZE-UI_SIZE)*.5
# The illustrated scenes use the full width. Keep text and buttons at 1:1.
const SCENE_SCALE := SCREEN_SIZE.x/UI_SIZE.x
const SCENE := Transform2D(Vector2(SCENE_SCALE,0),Vector2(0,SCENE_SCALE),UI_SIZE*(1.0-SCENE_SCALE)*.5)
const TOP := Vector2(0,-INSET.y)
const PANELS := Vector2(INSET.x,-INSET.y)
const BAR := Vector2(0,INSET.y)
const MENU_ZOOM := 1.12
const MENU_CENTER := Vector2(320,180)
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
var overview := false
var tracking := false
var tracking_story := false
const STORY_NAV = Rect2(330,281,104,22)
var chart_start := Vector2i.ZERO

var pointer: Vector2:
	get:
		if not g:
			return Vector2.ZERO
		var p: Vector2 = g.pointer-position
		if g.menu in ["bag","gear","arsenal"] and DisplayServer.get_name() != "headless":
			return (p-MENU_CENTER)/MENU_ZOOM+MENU_CENTER
		return p

func _ready() -> void:
	position = INSET

func scene_transform() -> void:
	draw_set_transform_matrix(SCENE)

func world_point(point: Vector2) -> Vector2:
	return point-g.view.cam-position

func bind(game) -> void:
	g = game
	planet = g.planet
	pilot = g.pilot
	bag = g.bag
	radar_texture = null
	radar_rows.clear()

func reset_focus() -> void:
	choice = 0
	dragging = -1
	if g.menu=="arsenal":
		choice = bag.equipped
	elif g.menu=="loot":
		choice = int(g.loot.weapon!=0 and not g.loot.salvaged)
	elif g.menu == "map":
		tracking = false
		tracking_story = false
		overview = g.biome_demo
		_chart_focus(Planet.cell(pilot.position))
	elif g.menu=="orbit":
		g.destination = Planet.ICE if planet.kind==Planet.FOREST else Planet.FOREST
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
			var left := box.position.x+i
			var right := box.end.x-1-i
			var top := box.position.y+cut-i
			var bottom := box.end.y-cut
			draw_rect(Rect2(left,top,1,i),c)
			draw_rect(Rect2(left,bottom,1,i),c)
			draw_rect(Rect2(right,top,1,i),c)
			draw_rect(Rect2(right,bottom,1,i),c)

func frame(box: Rect2, edge := EDGE, bg := BODY) -> void:
	flat(Rect2(box.position+Vector2(0,1),box.size),INK,3)
	flat(box,INK,3)
	flat(box.grow(-1),edge,2)
	flat(box.grow(-2),bg,2)
	draw_rect(Rect2(box.position.x+4,box.position.y,box.size.x-8,1),Color(1,1,1,.07))

func icon(id: int, x: float, y: float, color := Color.WHITE) -> void:
	if id==Inventory.LIQUID_MODULE:
		draw_rect(Rect2(x+3,y+4,18,16),Color("566c86")*color)
		draw_rect(Rect2(x+6,y+7,12,10),Color("75e3df")*color)
		draw_rect(Rect2(x+9,y+10,6,4),Color("20334d")*color)
		return
	if Inventory.LIQUID_BLOCKS.has(id):
		var c: Color = Planet.LIQUIDS[Inventory.LIQUID_BLOCKS[id]].tint
		draw_rect(Rect2(x+4,y+4,16,16),c*color)
		draw_rect(Rect2(x+6,y+6,12,3),c.lightened(.55)*color)
		return
	if id>=Inventory.BASALT:
		var block: int = Inventory.TILES[id]
		var tint: Color = Color("64577f") if block==Planet.BASALT else Planet.BLOCK_COLORS[block-Planet.PACKED_ICE]
		draw_rect(Rect2(x+4,y+4,16,16),tint*color)
		draw_rect(Rect2(x+4,y+4,16,3),tint.lightened(.4)*color)
		draw_rect(Rect2(x+6,y+12,6,3),tint.darkened(.3)*color)
		return
	if id==1:
		draw_texture_rect_region(GUNS,Rect2(x-2,y+4,28,16),Rect2(bag.equipped*36,0,36,20),color)
		return
	if id>=Inventory.CARAPACE:
		draw_texture_rect_region(PARTS,Rect2(x,y,24,24),Rect2((id-Inventory.CARAPACE)*24,0,24,24),color)
		return
	if id==0:
		id = bag.pick_id()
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
	_dive_info()

func _dive_info() -> void:
	var next := planet.opened.find(false)
	if pilot.swimming or pilot.oxygen<100:
		frame(Rect2(12,52,155,22))
		var air := ceili(pilot.oxygen)
		var c := RED if air<=25 else TEAL
		var label := "AIR_LOOP" if planet.ocean and next<0 else "AIR_DOME" if planet.shelter(pilot.core())>=0 else "OXYGEN"
		text(tr(label),19,55,c)
		flat(Rect2(70,59,61,8),INK,1)
		draw_rect(Rect2(71,60,roundi(59*air*.01),6),c)
		text(str(air),148,55,c,true)
	if not planet.ocean or next<0 or planet.shelter(pilot.core())>=0:
		return
	var delta := Planet.center(planet.vaults[next])-Vector2(0,60)-pilot.core()
	var msg := tr("DOME_NEXT").format({"site":tr(Planet.SITES[next]),"distance":roundi(delta.length()/Planet.T)})
	var w := FONT.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
	var box := Rect2(320-w*.5-19,12,w+38,22)
	if g.mouse_active and box.grow(25).has_point(pointer-TOP):
		return
	draw_set_transform(TOP)
	frame(box)
	text(msg,box.position.x+26,15,TEAL)
	var origin := box.position+Vector2(14,11)
	var dir := delta.normalized()
	for side in [-1,1]:
		draw_line(origin+dir*6,origin-dir.rotated(.7*side)*6,GOLD,2)

	draw_set_transform(-position)

const RADAR = Rect2(503,9,126,70)
const RADAR_SIZE = Vector2i(61,33)
const MARKER_LIMIT = Vector2i(29,15)
const TOGGLES = ["HUD_MAP","HUD_AREA","HUD_JOB"]
var radar_image := Image.create(61,33,false,Image.FORMAT_RGB8)
var radar_texture: ImageTexture
var radar_center := Vector2i(-100,-100)
var radar_tick := -100
var radar_colors := _palette()

func _toggle_rect(i: int) -> Rect2:
	return Rect2(504+i*42,81 if g.panels & 1 else 9,41,16)

func _region_rect() -> Rect2:
	return Rect2(485,_toggle_rect(0).end.y+3,144,40)

func _quest_rect() -> Rect2:
	return Rect2(485,_region_rect().position.y+(43 if g.panels & 2 else 0),144,43)

func _panel_at(p: Vector2) -> int:
	for i in 3:
		if _toggle_rect(i).has_point(p):
			return i
	if (g.panels & 1 and RADAR.has_point(p)) or (g.panels & 2 and _region_rect().has_point(p)):
		return 3
	if g.panels & 4 and _quest_rect().has_point(p):
		return 4
	return -1

# Planet.cell floors each coordinate. The last visible cell includes its
# entire width, up to the exclusive right and bottom edges of this box.
static func _marker_bounds(center: Vector2i) -> Rect2:
	return Rect2(Vector2(center-MARKER_LIMIT)*Planet.T,Vector2(MARKER_LIMIT*2+Vector2i.ONE)*Planet.T)

# Body coordinates can be tested without calling core() on distant foes.
# Leave a margin at the edges. _marker still checks the exact cell.
static func _foe_bounds(center: Vector2i) -> Rect2:
	var bounds := _marker_bounds(center).grow(1)
	bounds.position += Foe.CORE_OFFSET
	return bounds

func _marker(pos: Vector2, color: Color, radius := 2, ally := false) -> void:
	var offset := Planet.cell(pos)-radar_center
	if absi(offset.x)>MARKER_LIMIT.x or absi(offset.y)>MARKER_LIMIT.y:
		return
	var p := RADAR.get_center()+Vector2(offset)*2
	draw_circle(p,radius+1,INK)
	if ally:
		draw_rect(Rect2(p-Vector2(2,0),Vector2(5,1)),color)
		draw_rect(Rect2(p-Vector2(0,2),Vector2(1,5)),color)
	else:
		draw_circle(p,radius,color)

# The surface and biome map are fixed between world binds. Keep one
# window of coloured rows, with a margin for horizontal motion. Compare
# actual cell bytes on every refresh, including direct liquid writes.
const RADAR_MARGIN := 16
const ROW_WIDTH := RADAR_SIZE.x+2*RADAR_MARGIN
var radar_strip := Image.create(ROW_WIDTH,RADAR_SIZE.y,false,Image.FORMAT_RGB8)
var radar_rows: Array[PackedByteArray] = []
var radar_left := 0
var radar_top := 0

func _update_radar(center: Vector2i) -> void:
	var left := center.x-30
	var top := center.y-16
	var reset := radar_rows.is_empty() or left<radar_left or left+RADAR_SIZE.x>radar_left+ROW_WIDTH
	if reset:
		radar_rows.resize(RADAR_SIZE.y)
		radar_left = left-RADAR_MARGIN
	var cells := planet.cells
	var stride := planet.cols
	var first := clampi(-radar_left,0,ROW_WIDTH)
	var last := clampi(stride-radar_left,0,ROW_WIDTH)
	for row in RADAR_SIZE.y:
		var y := top+row
		var slot := posmod(y,RADAR_SIZE.y)
		var start := y*stride+radar_left
		var ids := PackedByteArray()
		if y>=0 and y<planet.rows and first<last:
			ids = cells.slice(start+first,start+last)
		if reset or y<radar_top or y>=radar_top+RADAR_SIZE.y or radar_rows[slot]!=ids:
			radar_rows[slot] = ids
			_paint_radar_row(y,slot,first,last,ids)
		radar_image.blit_rect(radar_strip,Rect2i(left-radar_left,slot,RADAR_SIZE.x,1),Vector2i(0,row))
	radar_top = top

func _paint_radar_row(y: int, slot: int, first: int, last: int, ids: PackedByteArray) -> void:
	const SKY := Color("25415e")
	const SEA := Color("194663")
	var water := planet.ocean and y>=Planet.WATER
	var surface := planet.surface
	radar_strip.fill_rect(Rect2i(0,slot,ROW_WIDTH,1),radar_colors[Planet.BEDROCK])
	if y>=planet.rows or first>=last:
		return
	if y<0:
		radar_strip.fill_rect(Rect2i(first,slot,last-first,1),radar_colors[Planet.AIR])
		return
	for col in range(first,last):
		var x := col+radar_left
		var id := ids[col-first]
		var color := radar_colors[id]
		if id==Planet.AIR:
			color = SEA if water else SKY if y<surface[x] else INK
		elif y==surface[x]:
			color = Biomes.ACCENT[planet.biome(x,y).kind]
		radar_strip.set_pixel(col,slot,color)

func _radar() -> void:
	var center := Planet.cell(pilot.core())
	if not radar_texture or center!=radar_center or g.ticks-radar_tick>=8:
		radar_center = center
		radar_tick = g.ticks
		_update_radar(center)
		if radar_texture:
			radar_texture.update(radar_image)
		else:
			radar_texture = ImageTexture.create_from_image(radar_image)
	frame(RADAR,EDGE,INK)
	draw_texture_rect(radar_texture,RADAR.grow(-2),false,Color(1,1,1,.92))
	var bounds := _foe_bounds(center)
	var foes: Array[Foe] = g.foes
	for foe in foes:
		if not bounds.has_point(foe.position) or foe.hp<=0 or foe.species==Foe.SCHOOL:
			continue
		var pos := foe.core()
		if foe.warden:
			_marker(pos,GOLD,4)
		elif foe.species==Foe.JELLY:
			_marker(pos,TEAL,2,true)
		else:
			_marker(pos,RED)
	_marker(g.view.drone,TEAL,2,true)
	if g.repaired:
		_marker(g.deck.post-Vector2(0,16),TEAL,2,true)
	if planet.prize!=Vector2i.ZERO:
		_marker(g.prize_floor()-Vector2(0,16),GOLD,3)
	for ally in get_tree().get_nodes_in_group("friendly_npc"):
		if ally is Node2D and ally.is_visible_in_tree():
			_marker(ally.global_position,TEAL,2,true)
	var me := RADAR.get_center()
	draw_circle(me,3,INK)
	draw_colored_polygon(PackedVector2Array([me+Vector2(-2,-2),me+Vector2(2,-2),me+Vector2(0,3)]),PAPER)
	if g.mouse_active and RADAR.has_point(pointer-PANELS):
		tip = tr("HUD_LEGEND")

func _panels() -> void:
	draw_set_transform(PANELS)
	if g.panels & 1:
		_radar()
	for i in 3:
		var box := _toggle_rect(i)
		var on: bool = (g.panels & (1<<i))!=0
		frame(box,TEAL if on else EDGE)
		text(tr(TOGGLES[i]),box.get_center().x,box.position.y,TEAL if on else GRAY,true)
	if g.panels & 2:
		draw_set_transform(PANELS+_region_rect().position-REGION.position)
		_region()
	if g.panels & 4:
		draw_set_transform(PANELS+_quest_rect().position-QUEST.position)
		_mission()
	draw_set_transform(Vector2.ZERO)

func _region() -> void:
	var minute := int(g.hour()*60)
	var tile := Planet.cell(pilot.position)
	var area := planet.biome(tile.x,tile.y)
	frame(REGION)
	text(tr(Biomes.KEYS[area.kind]),493,13,Biomes.ACCENT[area.kind])
	text(tr("LEVEL").format({"level":area.level}),606,13,GOLD,true)
	var sun := GOLD if g.view.night < .55 else TEAL
	if g.storm() > .3 and area.layer != 2:
		draw_circle(Vector2(498,36),4,PAPER)
		flat(Rect2(492,35,13,5),GRAY)
		for x in [494,498,502]:
			draw_line(Vector2(x,41),Vector2(x-1,43),TEAL)
	else:
		draw_circle(Vector2(498,38),4,sun)
		for j in 8:
			var p := Vector2(498,38) + Vector2.RIGHT.rotated(PI*j/4)*6
			draw_rect(Rect2(p.round(),Vector2.ONE),sun)
	text("%02d:%02d" % [int(minute/60.0),minute%60],511,30,TEAL)
	text(tr("DEPTH").format({"depth":tile.y-Planet.SEA}),589,30,GRAY,true)

func _mission() -> void:
	frame(QUEST)
	var objective := tr("REPAIR")
	var sub := ""
	var count := planet.opened.count(true)
	if planet.frontier:
		objective = tr("GRID_QUEST" if planet.forge else "RUNE_QUEST") if count<3 else tr("FRONTIER_CLEAR")
		sub = tr("GRID_COUNT" if planet.forge else "RUNE_COUNT").format({"count":count})
	elif planet.ocean:
		objective = tr("OCEAN_QUEST" if count<3 else "DOME_DONE")
		sub = tr("DOME_COUNT").format({"count":count}) if count<3 else tr("DOME_POWER")
	elif planet.frost:
		objective = tr("TUNE") if count < 3 else tr("TUNED")
		sub = tr("STATUS_FORK").format({"count":count}) if count < 3 else tr("POWER")
	elif g.repaired:
		objective = tr("ROUTE") if g.visited.is_empty() else tr("PODS") if count < 3 else tr("LINKED")
		sub = tr("STATUS_POD").format({"count":count})
	elif bag.counts[12] > 0:
		sub = tr("INSTALL")
	elif bag.can_make(0,false):
		sub = tr("CORE")
	if planet.prize!=Vector2i.ZERO:
		objective = tr(planet.trial.chest)
		sub = tr("PRIZE_POS").format({"x":planet.prize.x-Planet.HOME,"depth":planet.prize.y-Planet.SEA})
	elif count==3 and not planet.prize_claimed and (g.repaired or planet.kind!=Planet.FOREST):
		objective = tr(planet.trial.name if planet.attuned else "TRIAL_GO")
		sub = tr("TRIAL_AT")
	draw_colored_polygon(PackedVector2Array([Vector2(498,60),Vector2(503,66),
		Vector2(498,72),Vector2(493,66)]),TEAL if g.repaired else GOLD)
	draw_rect(Rect2(497,64,2,4),BODY)
	text(objective,509,58,TEAL if g.repaired else GOLD)
	if sub == "":
		for i in 2:
			var have := bag.counts[i+10]
			var need := 6 if i==0 else 4
			draw_texture_rect_region(ITEMS,Rect2(492+i*66,75,17,17),Rect2((10+i)*24,0,24,24))
			text(tr("ORE_CU" if i==0 else "ORE_TC").format({"have":mini(need,have),"need":need}),
				510+i*66,76,TEAL if have>=need else PAPER)
	else:
		text(sub,510,76,PAPER)

func _slot_label(id: int) -> String:
	if id==0 and bag.tier()>0:
		return tr("PICK_MODE").format({"pick":tr(bag.label(0)),"size":bag.pick_width})
	return tr(bag.label(id))

func _width_visible() -> bool:
	return g.slot==0 and bag.tier()>0 and not g.work.background

func _hotbar() -> void:
	var mouse := pointer-BAR
	var hovered := -1
	for i in 10:
		var x := 151 + i*34
		var y := 316
		var focus: bool = i==g.slot
		var box := Rect2(x,y,32,33)
		var over: bool = box.has_point(mouse) and g.menu == ""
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
	# Labels share the pointer's coordinate system for edge clamping and avoidance.
	draw_set_transform(Vector2.ZERO)
	if hovered >= 0:
		tip = _slot_label(hovered)
	elif g.work.background:
		_tag(tr("WALL"),Vector2(320,300)+BAR,TEAL)
	elif g.label_time > 0 or g.slot>=10:
		var label := _slot_label(g.slot)
		if g.slot>=10:
			label = tr("BUILD_COUNT").format({"item":label,"amount":bag.counts[g.slot]})
		_tag(label,Vector2(320,300)+BAR,GOLD)
	draw_set_transform(BAR)
	if _width_visible():
		var over := WIDTH_BUTTON.has_point(mouse)
		frame(WIDTH_BUTTON,TEAL if over else EDGE)
		if over:
			tip = tr("PICK_SWITCH")
		var size := bag.pick_width
		for y in size:
			for x in size:
				draw_rect(Rect2(91+x*5-size*2,332+y*5-size*2,4,4),TEAL)
		text(tr("PICK_SIZE").format({"size":size}),115,324,PAPER,true)
		text("X",131,324,GOLD)
	var arm_over: bool = ARMORY.has_point(mouse)
	frame(ARMORY,TEAL if arm_over else EDGE)
	icon(1,523,320)
	text("G",541,334)
	if arm_over:
		tip = tr("ARM_BENCH")
	for i in 2:
		var box := BAG if i==0 else MAP
		var over: bool = box.has_point(mouse)
		frame(box,TEAL if over else EDGE)
		if over:
			tip = tr("BAG_HINT") if i==0 else tr("MAP_HINT")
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

func tag_box(s: String, at: Vector2) -> Rect2:
	var width := FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+14
	at.x = clampf(at.x,width/2+2-INSET.x,SCREEN_SIZE.x-INSET.x-2-width/2)
	at.y = clampf(at.y,11-INSET.y,SCREEN_SIZE.y-INSET.y-11)
	var box := Rect2(roundf(at.x-width/2),at.y-9,width,19)
	# Keep the entire work area clear, including the block beneath the crosshair.
	if g.menu == "" and not g.cabin.inside and not g.deck.street and g.mouse_active and box.grow(40).has_point(pointer):
		box.position.y = 95 if pointer.y > 174 else 262
	return box

func _tag(s: String, at: Vector2, c := PAPER) -> void:
	var box := tag_box(s,at)
	flat(box,Color(INK,.94))
	text(s,box.get_center().x,box.position.y+1,c,true)

func _button(box: Rect2, label: String, selected := false, enabled := true) -> void:
	var over: bool = g.mouse_active and box.has_point(pointer)
	var c := TEAL if selected or over else EDGE
	frame(box,c if enabled else EDGE,Color("214251") if (over or selected) and enabled else Color("202b45"))
	text(label,box.get_center().x,box.get_center().y-8,PAPER if enabled else GRAY,true)

func _panel(title: String) -> void:
	frame(Rect2(59,30,522,300),Color("8196ae"))
	flat(Rect2(63,34,514,25),Color("23314d"))
	text(title,75,39,GOLD)
	var c := RED if CLOSE.has_point(pointer) else PAPER
	draw_line(Vector2(562,42),Vector2(570,50),c,2)
	draw_line(Vector2(570,42),Vector2(562,50),c,2)

func _recipe(i: int) -> Rect2:
	return Rect2(270,84+23*i,138,22)

func _cargo(i: int) -> Rect2:
	return Rect2(74+(i%5)*36,84+floori(i/5.0)*29,35,28)

func _liquid_cargo(i: int) -> Rect2:
	return Rect2(74+i*23,254,23,30)

func _bag() -> void:
	_panel(tr("BAG_TITLE"))
	_button(GEAR_TAB,tr("GE_TITLE"))
	_button(WORK_TAB,tr("ARM_BENCH"))
	text(tr("BUILD_CARGO"),79,64,TEAL)
	text(tr("BENCH"),279,64,TEAL)
	draw_rect(Rect2(262,69,1,237),EDGE)
	for index in Inventory.SELECTABLE.size():
		var i: int = Inventory.SELECTABLE[index]
		var box := _cargo(index)
		var x := box.position.x
		var y := box.position.y
		var hover: bool = g.mouse_active and box.has_point(pointer)
		var count := bag.counts[i]
		frame(box,TEAL if hover else GOLD if i==g.slot else EDGE, Color("1d2943"))
		icon(i,x+6,y-1,Color.WHITE if count else Color("69718d"))
		if i>1:
			text(str(count) if count<10000 else "9999+",x+18,y+18,PAPER if count else GRAY,true)
		else:
			text(tr("PICK") if i==0 else tr("GUN"),x+18,y+18,GRAY,true)
		if hover:
			tip = _slot_label(i)
	text(tr("LIQUID_CARGO"),79,235,TEAL)
	var liquid_items := Inventory.LIQUID_BLOCKS.keys()
	for i in liquid_items.size():
		var item: int = liquid_items[i]
		var box := _liquid_cargo(i)
		if g.mouse_active and box.has_point(pointer):
			tip = tr("BUILD_COUNT").format({"item":tr(Inventory.NAMES[item]),"amount":bag.counts[item]})
		frame(box,GOLD if g.slot==item else EDGE,Color("1d2943"))
		icon(item,box.position.x,box.position.y)
		var count := bag.counts[item]
		var label := str(count) if count<1000 else "999+"
		text(label,box.position.x+11,box.position.y+18,PAPER if count else GRAY,true,10)
	text(tr("ITEM_JET") if pilot.boosted else tr("SUIT"),72,302,TEAL)
	text(tr("STATS").format({"hp":pilot.hp,"energy":roundi(pilot.energy)}),199,302,GRAY,true)
	for i in Inventory.RECIPES.size():
		var recipe: Dictionary = Inventory.RECIPES[i]
		var id: int = recipe.id
		var box := _recipe(i)
		var over: bool = g.mouse_active and box.has_point(pointer)
		var ok := bag.can_make(i,g.repaired)
		var locked := bag.locked(i,g.repaired)
		frame(box,GOLD if choice==i else PAPER if over else EDGE,Color("393349") if choice==i else BODY)
		icon(id,box.position.x+4,box.position.y)
		text(tr(Inventory.NAMES[id]),box.position.x+30,box.position.y+4,PAPER if ok or i==choice else GRAY)
		text(tr("MADE") if locked else "x%d" % recipe.count,box.end.x-17,box.position.y+4,TEAL if ok else GRAY,true)
	var r: Dictionary = Inventory.RECIPES[choice]
	var name: String = tr(Inventory.NAMES[r.id])
	icon(r.id,421,87)
	text(name,453,91,GOLD)
	if r.id in [22,23]:
		text(tr(r.info),420,112,TEAL)
		text(tr("PICK_SWITCH"),420,129,GRAY)
	else:
		text(tr(r.info),420,121,GRAY)
	draw_rect(Rect2(420,147,141,1),EDGE)
	var row := 0
	for id: int in r.cost:
		var y := 156+row*30
		var qty: int = r.cost[id]
		icon(id,420,y)
		text(tr(Inventory.NAMES[id]),451,y+5)
		var amount := str(bag.counts[id]) if bag.counts[id]<1000 else "999+"
		var progress := "%s/%d" % [amount,qty]
		var width := FONT.get_string_size(progress,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
		text(progress,561-width,y+5,TEAL if bag.counts[id]>=qty else RED)
		row += 1
	var locked := bag.locked(choice,g.repaired)
	_button(MAKE,tr("LOCKED") if locked else tr("CRAFT") if bag.can_make(choice,g.repaired) else tr("SHORT"),true,bag.can_make(choice,g.repaired))

const GUN_PAGE = 7
const PREV_GUN = Rect2(74,265,57,27)
const NEXT_GUN = Rect2(207,265,57,27)

func _guns_visible() -> Array:
	var start := choice-choice%GUN_PAGE
	return range(start,mini(start+GUN_PAGE,Inventory.GUNS.size()))

func _gun_row(i: int) -> Rect2:
	return Rect2(74,68+(i%GUN_PAGE)*27,190,25)

const GEAR_TAB = Rect2(282,36,130,21)
const Gear = Inventory.Gear
const GLYPHS = [
	["..####..",".######.","########","##....##","##...###",".##..##.","..####.."],
	["##....##","###..###","########",".######.",".##..##.","..####..","..####.."],
	[".######.",".######.",".##..##.",".##..##.","..#..#..",".##..##.","###..###"],
	["...##...","..####..",".##..##.","##.##.##",".##..##.","..####..","...##..."],
]

func _gear_row(i: int) -> Rect2:
	return Rect2(73,68+29*i,192,27)

func _gear_icon(id: int, pos: Vector2, scale_px: int) -> void:
	var hue: Color = [GOLD,TEAL,Color("cf9aff"),RED][id/3 if id<6 else id-4]
	var mask: Array = GLYPHS[Gear.ITEMS[id].slot]
	for y in mask.size():
		for x in 8:
			if mask[y][x]=="#":
				var tint := hue.lightened(.45) if y<2 else hue.darkened(.38) if x>5 or y>4 else hue
				draw_rect(Rect2(pos+Vector2(x,y)*scale_px,Vector2.ONE*scale_px),tint)

func _gear() -> void:
	_panel(tr("GE_DEMO" if g.gear_demo else "GE_TITLE"))
	_button(WORK_TAB,tr("ARM_BAG"))
	var kit := bag.gear
	for i in Gear.ITEMS.size():
		var row := _gear_row(i)
		var active := i in kit.worn
		frame(row,TEAL if i==choice else PAPER if row.has_point(pointer) else EDGE,Color("213b50") if i==choice else BODY)
		_gear_icon(i,row.position+Vector2(9,6),2)
		text(tr(Gear.ITEMS[i].key),106,row.position.y+5)
		if kit.available(i,bag.counts):
			text(tr("ARM_NOW" if active else "ARM_OWN" if kit.has(i) else "ARM_READY"),235,row.position.y+5,TEAL if active else GRAY if kit.has(i) else GOLD,true)
	var piece: Dictionary = Gear.ITEMS[choice]
	frame(Rect2(275,68,290,63),EDGE,INK)
	_gear_icon(choice,Vector2(287,78),4)
	text(tr(piece.key),333,74,GOLD)
	text(tr("GE_GUARD").format({"n":kit.defense()}),333,91,TEAL)
	text(tr("GE_PIECE").format({"n":piece.guard}) if choice<6 else tr("GE_FLUX" if choice==6 else "GE_POOL"),420,110,PAPER,true)
	for first in [0,3]:
		var n := kit.pieces(first)
		text(tr("GE_IRON" if first==0 else "GE_DIVE").format({"n":n}),420,136+first*6,TEAL if n==3 else GRAY,true)
	draw_rect(Rect2(279,175,281,1),EDGE)
	if kit.has(choice):
		text(tr("ARM_NOW" if choice in kit.worn else "ARM_OWN"),420,211,TEAL,true)
	else:
		var y := 185
		for item: int in piece.cost:
			icon(item,281,y)
			text(tr(Inventory.NAMES[item]),309,y+4)
			text(tr(Inventory.SOURCES[item]),407,y+4,GRAY)
			var count := bag.counts[item]
			text("%s/%d"%[str(count) if count<1000 else "999+",piece.cost[item]],534,y+4,TEAL if count>=piece.cost[item] else RED,true)
			y += 31
	var can := kit.available(choice,bag.counts)
	_button(ARM_ACTION,tr("GE_OFF" if choice in kit.worn else "GE_WEAR" if kit.has(choice) else "GE_BUILD" if can else "SHORT"),true,can)
	text(tr("GE_HINT"),320,303,GRAY,true)

func _arsenal() -> void:
	_panel(tr("ARM_TITLE"))
	_button(GEAR_TAB,tr("GE_TITLE"))
	_button(WORK_TAB,tr("ARM_BAG"))
	for i in _guns_visible():
		var row := _gun_row(i)
		var info: Dictionary = Inventory.GUNS[i]
		var selected: bool = choice==i
		var edge: Color = info.hue if selected else PAPER if g.mouse_active and row.has_point(pointer) else EDGE
		frame(row,edge,BODY.lerp(info.hue,.15) if selected else BODY)
		var y := row.position.y+2
		draw_texture_rect_region(GUNS,Rect2(79,y,36,20),Rect2(i*36,0,36,20))
		text(tr(info.name),119,y+2,PAPER if selected or bag.weapons[i] else GRAY)
		if bag.weapons[i]:
			text(tr("ARM_NOW" if bag.equipped==i else "ARM_OWN"),239,y+2,TEAL,true)
		elif bag.sealed(i):
			text(tr("TRIAL_TAG"),239,y+2,GRAY,true)
		elif bag.can_forge(i):
			text(tr("ARM_READY"),239,y+2,GOLD,true)
	_button(PREV_GUN,"<")
	_button(NEXT_GUN,">")
	text("%d / %d"%[1+floori(float(choice)/GUN_PAGE),ceili(float(Inventory.GUNS.size())/GUN_PAGE)],169,271,TEAL,true)
	var gun: Dictionary = Inventory.GUNS[choice]
	var hue: Color = gun.hue
	frame(Rect2(275,68,290,49),EDGE,INK)
	draw_texture_rect_region(GUNS,Rect2(283,73,72,40),Rect2(choice*36,0,36,20))
	text(tr(gun.name),366,75,hue)
	var rate := "%.2f"%gun.delay
	text(tr("ARM_STATS").format({"damage":gun.damage,"shots":gun.pellets,"cost":bag.energy_cost(choice,g.harmonic()),"delay":rate}),420,121,TEAL,true)
	# Trace a miniature firing pattern next to the weapon.
	for n in gun.pellets:
		var dy: float = (n-(gun.pellets-1)*.5)*4
		var origin := Vector2(367,101)
		var mid := Vector2(465,101+dy)
		var end := Vector2(553,101+(dy*.7 if gun.flags & Inventory.SEEK else dy*1.5))
		if gun.flags & Inventory.SEEK and gun.pellets==1:
			end.y -= 10
			mid.y -= 5 if gun.flags & Inventory.LASER else 1
			draw_circle(end,4,hue,false,1)
		if gun.flags & Inventory.PHASE:
			draw_rect(Rect2(502,93,10,17),EDGE)
		draw_polyline(PackedVector2Array([origin,mid,end]),Color(hue,1 if gun.flags & Inventory.LASER else .4),2 if gun.flags & Inventory.LASER else 1)
		draw_line(end-Vector2(7,0),end,hue,2)
	text(tr(gun.info),420,140,PAPER,true)
	draw_rect(Rect2(279,160,281,1),EDGE)
	if bag.sealed(choice):
		if choice>=Inventory.SEEK_ARC:
			text(tr("PRINT_PRIMER"),420,172,PAPER,true)
			text(tr("PRIZE_GO"),420,194,TEAL if bag.hybrids else GOLD,true)
			if choice!=Inventory.PHASE_INK:
				text(tr("FORGE_CHEST"),420,215,TEAL if bag.forge_print else GOLD,true)
			if choice!=Inventory.SEEK_ARC:
				text(tr("ARCANE_CHEST"),420,236 if choice==Inventory.CONFLUENCE else 215,TEAL if bag.arcane_print else GOLD,true)
			_button(ARM_ACTION,tr("PRINT_WAIT"),false,false)
			text(tr("ARM_HELP"),320,303,GRAY,true)
			return
		var forest: Planet = planet if planet.kind==Planet.FOREST else g.visited.get(Planet.FOREST)
		if forest and forest.prize!=Vector2i.ZERO:
			text(tr("PRIZE_GO"),420,188,GOLD,true)
			text(tr("PRIZE_FIND").format({"x":forest.prize.x-Planet.HOME,"depth":forest.prize.y-Planet.SEA}),420,216,PAPER,true)
			_button(ARM_ACTION,tr("PRIZE_OPEN"),false,false)
			return
		var pods := forest.opened.count(true) if forest else 0
		text(tr("TRIAL_PODS").format({"n":pods}),420,178,TEAL if pods==3 else GOLD,true)
		text(tr("TRIAL_CORE"),420,205,TEAL if forest and forest.attuned else PAPER,true)
		text(tr("TRIAL_BOSS"),420,232,PAPER,true)
		_button(ARM_ACTION,tr("TRIAL_LOCK"),false,false)
		text(tr("ARM_HELP"),320,303,GRAY,true)
		return
	if bag.weapons[choice]:
		text(tr("ARM_FREE" if choice==0 else "ARM_UNLOCKED"),420,201,GRAY,true)
	else:
		text(tr("ARM_NEED"),281,163,GOLD)
		text(tr("ARM_SOURCE"),402,163,GOLD)
		text(tr("ARM_COUNT"),529,163,GOLD,true)
		var y := 181
		for id: int in gun.cost:
			var need: int = gun.cost[id]
			var have := bag.counts[id]
			var source := PARTS if id>=Inventory.CARAPACE else ITEMS
			var frame_id := id-Inventory.CARAPACE if id>=Inventory.CARAPACE else id
			draw_texture_rect_region(source,Rect2(281,y,16,16),Rect2(frame_id*24,0,24,24))
			text(tr(Inventory.NAMES[id]),304,y)
			text(tr(Inventory.SOURCES[id]),402,y,GRAY)
			text("%s/%d"%[str(have) if have<1000 else "999+",need],529,y,TEAL if have>=need else RED,true)
			y += 16
	var label := "ARM_DRAW" if bag.equipped==choice else "ARM_EQUIP" if bag.weapons[choice] else "ARM_MAKE" if bag.can_forge(choice) else "SHORT"
	_button(ARM_ACTION,tr(label),true,bag.weapons[choice] or bag.can_forge(choice))
	text(tr("ARM_HELP"),320,303,GRAY,true)

func _loot() -> void:
	var loot: Dictionary = g.loot
	var boss: bool = loot.get("boss",false)
	var color: Color = GOLD if boss else Planet.CACHE_COLORS[loot.tier]
	frame(Rect2(149,68,342,221),color)
	flat(Rect2(154,73,332,37),Color("23314d"))
	if boss:
		PrizeView.coffer(self,Vector2(182,109),true,planet.kind)
		text(tr(planet.trial.title),215,83,color)
		if planet.frontier:
			text(tr("GRID_PRINT" if planet.forge else "RUNE_PRINT"),402,151,TEAL,true)
	else:
		draw_texture_rect_region(CASES,Rect2(162,74,40,34),Rect2((2*loot.tier+1)*40,0,40,34))
		text(tr(Planet.CACHE_NAMES[loot.tier]),215,83,color)
	var i := 0
	for item: int in loot.items:
		var x := 172+(i%2)*151
		var y := 118+(i>>1)*28
		icon(item,x,y)
		text(tr("GET_ITEM").format({"item":tr(Inventory.NAMES[item]),"amount":loot.items[item]}),x+27,y+5)
		i += 1
	draw_rect(Rect2(168,175,304,1),EDGE)
	if loot.weapon:
		var gun: Dictionary = Inventory.GUNS[loot.weapon]
		draw_texture_rect_region(GUNS,Rect2(284,179,72,40),Rect2(loot.weapon*36,0,36,20))
		text(tr("CACHE_DUPE" if loot.salvaged else "CACHE_FOUND").format({"weapon":tr(gun.name)}),320,220,gun.hue,true)
	else:
		text(tr("CACHE_STORED"),320,202,TEAL,true)
	if loot.weapon and not loot.salvaged:
		_button(KEEP,tr("CACHE_KEEP"),choice==0)
		_button(TAKE,tr("CACHE_TAKE"),choice==1)
	else:
		_button(Rect2(254,248,132,27),tr("PAUSE_PLAY"),true)

func _palette() -> PackedColorArray:
	var colors := PackedColorArray([Color("13172f"),Color("854a45"),Color("393453"),
		Color("f9a850"),Color("66e5dc"),Color("e1a863"),Color("25233e"),Color("15142e"),
		Color("8da7ba"),Color("3686b2"),Color("fff8ac"),Color("57e8e5")])
	colors.append_array(PackedColorArray(Planet.ORE_COLORS))
	colors.resize(Planet.PACKED_ICE)
	colors.append_array(PackedColorArray(Planet.BLOCK_COLORS))
	colors.resize(Planet.PETROLEUM+1)
	for id: int in Planet.LIQUIDS:
		colors[id] = Planet.LIQUIDS[id].tint
	return colors

func _draw_chart() -> void:
	var image := Image.create(512,144,false,Image.FORMAT_RGB8)
	var colors := radar_colors
	for u in 512:
		var x := u*8+4 if overview else chart_start.x+u
		for v in 144:
			var y := v*3+1 if overview else chart_start.y+v
			var id := planet.at(x,y)
			var c := colors[id]
			var area := planet.biome(x,y)
			var accent: Color = Biomes.ACCENT[area.kind]
			if planet.ocean and id==Planet.AIR and y>=Planet.WATER:
				c = Color("137f9b").lerp(Color("101c48"),smoothstep(Planet.WATER,155,y))
				c = c.lerp(accent,.14)
			elif id == 0 and y < planet.surface[x]:
				c = Color("131a32").lerp(accent,.18 + .12*y/planet.surface[x])
			elif id == Planet.EARTH and not planet.solid(x,y-1):
				c = accent
			elif id in [Planet.EARTH,Planet.ROCK,Planet.BASALT]:
				c = INK.lerp(accent,.68 if area.layer == 0 else .44 if id!=Planet.BASALT else .34)
			elif id == Planet.AIR:
				c = INK.lerp(accent,.11)
			image.set_pixel(u,v,c)
	chart = ImageTexture.create_from_image(image)

class Objective:
	var status: String
	var action: String
	var tile: Vector2i

	func _init(label: String, task: String, at: Vector2i) -> void:
		status = label
		action = task
		tile = at

# Read only existing worlds. Browsing a route must never generate a destination.
func objective(world: Planet) -> Objective:
	if not g.repaired and world.kind==Planet.FOREST:
		return Objective.new(tr("MAP_LOCKED"),tr("REPAIR"),Planet.cell(Planet.BEACON))
	if world.prize_claimed:
		return Objective.new(tr("NAV_CLAIMED"),tr("NAV_LANDER"),Planet.cell(Planet.LANDER))
	if world.prize!=Vector2i.ZERO:
		return Objective.new(tr("NAV_CHEST"),tr("CHEST_OPEN").format({"chest":tr(world.trial.chest)}),world.prize)
	var i := world.next_rune() if world.arcane else world.opened.find(false)
	if world==planet and g.charging>=0:
		i = g.charging
	if i>=0:
		var task: String
		match world.kind:
			Planet.OCEAN: task = tr("RESTORE_SITE").format({"site":tr(Planet.SITES[i])})
			Planet.ARCANE: task = tr("RUNE_ON").format({"rune":tr(Planet.RUNES[i])})
			Planet.ICE: task = tr("FORK").format({"number":i+1})
			Planet.FORGE: task = tr("NAV_RELAY").format({"number":i+1})
			_: task = tr("NAV_POD").format({"number":i+1})
		return Objective.new(tr("NAV_SITES").format({"count":world.opened.count(true)}),task,world.vaults[i])
	if not world.attuned:
		return Objective.new(tr("TRIAL_GO"),tr("HEART_LINK"),Planet.HEART)
	if world==planet and g.warden:
		return Objective.new(tr("NAV_FIGHT"),tr("NAV_BATTLE").format({"boss":tr(world.trial.name)}),Planet.HEART)
	return Objective.new(tr("NAV_BOSS"),tr(world.trial.call_key),Planet.HEART)

func directions(goal: Objective) -> String:
	var depth := goal.tile.y-Planet.SEA
	return tr("NAV_HEIGHT" if depth<0 else "NAV_DEPTH").format({
		"goal":goal.action,"x":goal.tile.x-Planet.HOME,"depth":depth,"height":-depth})

func _map_objective() -> Objective:
	if not tracking_story or not g.repaired:
		return objective(planet)
	var site: int = g.deck.story_site(planet)
	if site<0:
		return Objective.new("",tr("NAV_LANDER"),Planet.cell(Planet.LANDER))
	var task: String = tr("STORY_ARCHIVE" if planet.ocean else "STORY_FORK")
	if not planet.opened[site]:
		task = tr("RESTORE_SITE").format({"site":tr(Planet.SITES[site])}) if planet.ocean else tr("FORK").format({"number":site+1})
	return Objective.new("",task,planet.vaults[site])

func toggle_story() -> void:
	tracking_story = not tracking_story
	tracking = false
	_locate()

func _locate() -> void:
	tracking = not tracking
	overview = false
	_chart_focus(_map_objective().tile if tracking else Planet.cell(pilot.position))

func _map() -> void:
	_panel(tr("MAP_TITLE").format({"planet":planet.title()}))
	text(tr("PLANET_RANK").format({"level":planet.level}),293,39,PAPER,true)
	text(tr("NAV_GRAVITY").format({"gravity":"%.2f"%planet.gravity()}),378,39,TEAL,true)
	text(tr("MAP_SEED").format({"seed":planet.world_seed}),480,39,GRAY,true)
	var goal := _map_objective()
	text(directions(goal),70,68,GOLD)
	_button(STORY_NAV,tr("STORY_FOCUS" if tracking_story else "STORY_NAV"),tracking_story)
	_button(LOCATE,tr("NAV_BACK" if tracking else "NAV_FOCUS"),tracking)
	var origin := CHART.position
	draw_texture(chart,origin)
	var location := Planet.cell(pilot.position)
	var me := chart_point(location)
	var base := chart_point(Vector2i(Planet.HOME-9,Planet.SEA))
	if not overview:
		for point: Vector2i in planet.caches:
			var entry: Dictionary = planet.caches[point]
			var pin := chart_point(point)
			if entry.opened or not CHART.has_point(pin):
				continue
			var c: Color = Planet.CACHE_COLORS[entry.tier]
			flat(Rect2(pin-Vector2(4,3),Vector2(9,7)),INK,1)
			draw_rect(Rect2(pin-Vector2(3,2),Vector2(7,4)),c)
			draw_rect(Rect2(pin,Vector2(1,2)),INK)
			if pin.distance_to(pointer)<6:
				var label := tr(Planet.CACHE_NAMES[entry.tier])
				if entry.style:
					label = tr("CACHE_ROOM").format({"type":label})
				tip = tr("CACHE_PIN").format({"type":label,"x":point.x-Planet.HOME,"depth":point.y-Planet.SEA})
	if CHART.has_point(base):
		draw_line(base,base-Vector2(0,13),PAPER)
		flat(Rect2(base.x-1,base.y-15,9,6),GOLD,1)
	var heart := chart_point(Planet.HEART)
	if CHART.has_point(heart):
		var glow := TEAL if planet.attuned else GOLD
		draw_circle(heart,6,INK)
		draw_circle(heart,5,glow,false,1)
		draw_circle(heart,2,glow)
		if pointer.distance_to(heart)<8:
			tip = tr("HEART_DONE" if planet.attuned else "HEART_PIN")
	if planet.prize!=Vector2i.ZERO:
		var prize_pin := chart_point(planet.prize)
		if CHART.has_point(prize_pin):
			draw_rect(Rect2(prize_pin-Vector2(5,5),Vector2(10,8)),INK)
			draw_rect(Rect2(prize_pin-Vector2(4,4),Vector2(8,6)),GOLD)
			if prize_pin.distance_to(pointer)<8:
				tip = tr(planet.trial.chest)
	if g.repaired:
		for i in planet.vaults.size():
			var v := chart_point(planet.vaults[i])
			if not CHART.has_point(v):
				continue
			var c := GRAY if planet.opened[i] else Color("cda0ff") if planet.arcane and i!=planet.next_rune() else GOLD
			draw_circle(v,5,INK)
			draw_circle(v,4,c,false,1)
			digits(i+1,int(v.x)-1,int(v.y)-2,c)
			if pointer.distance_to(v) < 10:
				var pin := "MAP_DONE" if planet.opened[i] else "GRID_PIN" if planet.forge else "RUNE_PIN" if planet.arcane else "SITE_PIN" if planet.ocean else "MAP_FORK" if planet.frost else "MAP_POD"
				tip = tr(pin).format({"site":tr(Planet.RUNES[i] if planet.arcane else Planet.SITES[i]),"x":planet.vaults[i].x-Planet.HOME,"depth":planet.vaults[i].y-Planet.SEA})
	if CHART.has_point(me):
		draw_circle(me,5,TEAL,false,1)
		draw_circle(me,2,PAPER)
	var target := chart_point(goal.tile)
	if CHART.has_point(target):
		# Brackets leave the site number and player marker visible.
		for dx in [-1,1]:
			for dy in [-1,1]:
				var corner := target+Vector2(dx,dy)*9
				var points := PackedVector2Array([corner-Vector2(dx*4,0),corner,corner-Vector2(0,dy*4)])
				draw_polyline(points,INK,3)
				draw_polyline(points,GOLD,1)
		if pointer.distance_to(target)<8:
			tip = goal.action
	var tile := goal.tile if tracking else location
	if g.mouse_active and CHART.has_point(pointer):
		tile = chart_tile(pointer)
	var area := planet.biome(tile.x,tile.y)
	var color: Color = Biomes.ACCENT[area.kind]
	flat(Rect2(77,250,9,9),color,1)
	text(tr("BIOME_READOUT").format({"layer":tr(Biomes.LAYERS[area.layer]),
		"name":tr(Biomes.KEYS[area.kind]),"level":area.level}),93,246,color)
	text(tr("MAP_HERE").format({"x":location.x-Planet.HOME,"depth":location.y-Planet.SEA}),77,264,TEAL)
	text(tr("GRID_COUNT" if planet.forge else "RUNE_COUNT" if planet.arcane else "DOME_COUNT" if planet.ocean else "MAP_FORKS" if planet.frost else "STATUS_POD").format({"count":planet.opened.count(true)}) if g.repaired else tr("MAP_LOCKED"),446,264,GOLD)
	icon(10,76,280)
	text(tr("ITEM_COPPER"),104,285)
	icon(11,157,280)
	text(tr("ITEM_CRYSTAL"),185,285)
	text(tr("MAP_BASE"),265,285,GOLD)
	draw_circle(Vector2(71,272),3,TEAL)
	_button(ZOOM,tr("LOCAL_MAP" if overview else "FULL_MAP"))
	var id := planet.at(tile.x,tile.y)
	if Planet.mineral(id):
		text(tr(Inventory.NAMES[Planet.DROPS[id]]),445,246,PAPER)
	if tracking_story:
		text(g.deck.clue(),320,305,GOLD,true)
	elif g.cabin_demo and (planet.ocean or planet.frost):
		text(tr("STORY_DEMO"),320,305,GOLD,true)
	elif g.biome_demo:
		text(tr("TRIAL_MAP" if g.trial_demo else "FRONTIER_SURVEY" if planet.frontier else "DIVE_SURVEY" if planet.ocean else "SURVEY_HINT"),320,305,GOLD,true)
	else:
		if planet.frontier:
			var hint: String = tr("FRONTIER_CLEAR") if planet.prize_claimed else tr("FRONTIER_DONE")
			if planet.prize!=Vector2i.ZERO:
				hint = tr("CHEST_DROP").format({"chest":tr(planet.trial.chest)})
			if planet.opened.has(false):
				hint = tr("GRID_START") if planet.forge else g.rune_hint()
			text(hint,320,305,GRAY,true)
		else:
			text(tr("DIVE_MAP" if planet.ocean else "MAP_ORES"),320,305,GRAY,true)

func _pause_rect(i: int) -> Rect2:
	return Rect2(215,64+i*27,210,24)

func _pause() -> void:
	frame(Rect2(198,10,244,334),Color("8096b5"))
	text(tr("INT_TITLE"),320,13,GOLD,true,24)
	text(tr("MINE_TEMP") if g.mining_demo else tr("ARM_TEMP") if g.arsenal_demo else tr("SURVEY_DEMO") if g.biome_demo else tr("INT_DEMO") if g.prologue_demo else "T I D E W A K E    /    0.2",320,42,GRAY,true)
	for i in MENU.size():
		var s := tr(MENU[i])
		if i==2 and get_window().mode==Window.MODE_FULLSCREEN:
			s = tr("PAUSE_WINDOW")
		if i==3 and not g.shaking:
			s = tr("PAUSE_STILL")
		if i==6 and not g.guide.enabled:
			s = tr("GUIDE_OFF")
		if g.isolated and i==9:
			s = tr("PAUSE_EXIT")
		if g.isolated and i in [1,8]:
			_button(_pause_rect(i),s,i==choice,false)
			continue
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

func _orbit_box(i: int) -> Rect2:
	return Rect2(66+i*102,66,99,145)

func _orbit() -> void:
	_panel(tr("ORBIT"))
	_stars(Rect2(64,59,512,199),.8)
	var t: float = g.ticks*.035
	var claimed := 0
	var hint := tr("NAV_FIRST") if g.repaired else tr("ROUTE_OFF")
	for i in GLOBES.size():
		var box := _orbit_box(i)
		var x := box.get_center().x
		var here := planet.kind==i
		var selected: bool = g.destination==i
		var accent := TEAL if here else GOLD if selected else GRAY
		if selected or (not here and g.mouse_active and box.has_point(pointer)):
			frame(box,accent,Color("192b48"))
		if selected or here:
			text(tr("HERE" if here else "DESTINATION"),x,71,accent,true)
		draw_texture_rect(GLOBES[i],Rect2(x-49,88+roundf(sin(t*.6+i)*3),98,60),false)
		text(tr(Planet.TITLES[i]),x,149,accent if selected or here else PAPER,true)
		text(tr("NAV_LEVEL").format({"level":Biomes.LEVELS[i]}),x,166,GRAY,true)
		var world: Planet = planet if here else g.visited.get(i)
		var status := tr("NAV_NEW")
		var color := GRAY
		if world:
			var goal := objective(world)
			status = goal.status
			claimed += int(world.prize_claimed)
			color = TEAL if world.prize_claimed else GOLD if world.prize!=Vector2i.ZERO else PAPER
			if selected and g.repaired:
				hint = tr("NAV_DONE").format({"chest":tr(world.trial.chest)}) if world.prize_claimed else directions(goal)
		text(status,x,187,color,true)
	text(tr("NAV_TOTAL").format({"count":claimed,"total":GLOBES.size()}),453,39,TEAL,true)
	text(tr(["BIOME_A","BIOME_B","BIOME_C","BIOME_D","BIOME_E"][g.destination]),320,215,PAPER,true)
	text(hint,320,236,GOLD,true)
	_button(g.Deck.BOARD,tr("CAB_HOME" if g.cabin.inside else "CAB_ENTER"))
	_button(DEPART,tr(["FLY_A","FLY_B","FLY_C","FLY_D","FLY_E"][g.destination]) if g.repaired else tr("LOCK"),true,g.repaired)
	text(tr("PLOT_ROUTE"),320,302,GRAY,true)

func _flight() -> void:
	var u := clampf(g.flight/g.TRANSIT,0,1)
	_stars(Rect2(-position,SCREEN_SIZE),170)
	var x := roundf(20-position.x+smoothstep(0,1,u)*(SCREEN_SIZE.x-20))
	var y := roundf(218-30*sin(PI*u))
	draw_texture_rect(GLOBES[g.destination],Rect2(464-u*145,44-u*56,324,196),false)
	for i in 6:
		draw_line(Vector2(x-40,y-32-i),Vector2(x-78-42*sin(i+u*50),y-32-i),TEAL if i%2 else PAPER,2)
	draw_texture(g.view.LANDER,Vector2(x-68,y-88))
	text(tr("TRANSFER").format({"planet":tr(Planet.TITLES[g.destination])}),320,277,PAPER,true)
	flat(Rect2(200,305,240,3),EDGE,1)
	draw_rect(Rect2(200,305,240*u,3),TEAL)

func _note_box(i: int) -> Rect2:
	return Rect2(151+i*87,157,77,91)

func _tuner() -> void:
	var t = g.tune
	_panel(tr("TUNER").format({"number":"%02d"%(t.station+1)}))
	text(tr("LISTEN") if t.listening else tr("PLAY"),320,71,TEAL if t.listening else GOLD,true)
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
		frame(r,PAPER if on or r.has_point(pointer) else NOTES[i],NOTES[i] if on else Color("192845"))
		var c: Color = INK if on else NOTES[i]
		for j in 17:
			var h := roundi(2+absf(sin(j*(i+1)*.29))*sin(j*PI/16)*(19 if on else 11))
			draw_rect(Rect2(r.position.x+13+j*3,187-h,2,h*2),c)
		text(str(i+1),r.get_center().x,208,c,true,24,false)
	_button(REPLAY,tr("AGAIN"))

func _audio() -> void:
	_panel(tr("MIXER"))
	text(tr("CAB_SONG" if g.cabin.inside else ["SONG_A","SONG_B","SONG_C","SONG_D","SONG_E"][planet.kind]),320,76,GOLD,true)
	for i in 3:
		var y := 126+42*i
		var amount: int = g.sound.levels[i]
		text([tr("MUSIC"),tr("WEATHER"),tr("SFX")][i],124,y-8,TEAL if choice==i else PAPER)
		flat(Rect2(198,y-3,244,7),INK)
		draw_rect(Rect2(200,y-1,240,3),EDGE)
		draw_rect(Rect2(200,y-1,2.4*amount,3),TEAL)
		frame(Rect2(194+roundi(2.4*amount),y-9,12,19),GOLD if choice==i else GRAY,TEAL if amount else EDGE)
		text("%d%%"%amount if amount else tr("MUTE"),479,y-8,PAPER if amount else GRAY,true)
	_button(BACK,tr("BACK"),choice==3)

func slide() -> void:
	var v := clampi(roundi((pointer.x-200)/12.0)*5,0,100)
	if v != g.sound.levels[dragging]:
		g.sound.set_level(dragging,v)
		if dragging == 2:
			g.sound.play("switch",Vector2.INF,-12)

func _modal() -> void:
	frame(Rect2(157,107,326,145),Color("8096b5"))
	if g.menu=="breather":
		text(tr("FREE_DIVE"),320,122,TEAL,true,24)
		text(tr("FREE_REWARD"),320,164,PAPER,true)
		_button(Rect2(255,201,130,29),tr("PAUSE_PLAY"),true)
	elif g.menu in ["complete","resonance"]:
		var ice: bool = g.menu == "resonance"
		text(tr("TUNED_ALL") if ice else tr("ALL_PODS"),320,122,TEAL,true,24)
		text(tr("COIL") if ice else tr("READY_B"),320,164,PAPER,true)
		_button(Rect2(255,201,130,29),tr("PAUSE_PLAY"),true)
	else:
		var reset: bool = g.menu == "reset"
		text(tr("PAUSE_RESET") if reset else tr("ERROR_SAVE"),320,124,RED,true,24)
		text(tr("RESET_WARNING") if reset else tr("QUIT_WARNING"),320,164,PAPER,true)
		_button(Rect2(185,201,120,29),tr("CANCEL"),choice==0)
		_button(Rect2(335,201,120,29),tr("CONFIRM") if reset else tr("DISCARD"),choice==1)

func _activate() -> void:
	match g.menu:
		"bag": g.craft(choice)
		"gear":
			var crafting := not bag.gear.has(choice)
			if bag.gear.toggle(choice,bag.counts):
				g.sound.play("craft" if crafting else "switch")
			else:
				g.note(tr("SHORT"))
		"arsenal": g.arm(choice)
		"loot":
			if choice==1 and g.loot.weapon and not g.loot.salvaged:
				g.arm(g.loot.weapon)
			else:
				g.show_menu("")
		"map","complete","resonance","breather": g.show_menu("")
		"orbit": g.depart()
		"audio": g.show_menu("pause")
		"tune": g.tune.replay()
		"pause":
			match choice:
				0: g.show_menu("")
				1:
					if not g.isolated:
						g.save_game(true)
				2: g.fullscreen()
				3: g.shaking = not g.shaking
				4: g.show_menu("audio")
				5: g.intro.begin(g,true)
				6: g.guide.toggle(g)
				7: g.cycle_language()
				8:
					if not g.isolated:
						g.show_menu("reset")
				9: g.quit_game()
		"reset","save_error":
			if choice==0:
				g.show_menu("pause")
			elif g.menu=="reset":
				g.new_world()
			else:
				g.finish()

func key(k: int) -> void:
	if g.menu=="orbit" and k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_A,KEY_D,KEY_TAB]:
		var step := -1 if k in [KEY_LEFT,KEY_UP,KEY_A] else 1
		g.destination = posmod(g.destination+step,GLOBES.size())
		if g.destination==planet.kind:
			g.destination = posmod(g.destination+step,GLOBES.size())
		return
	if g.menu=="map" and k==KEY_T:
		_locate()
		return
	if g.menu=="map" and k==KEY_Z:
		_zoom()
		return
	var count := MENU.size() if g.menu=="pause" else Inventory.RECIPES.size() if g.menu=="bag" else 2
	if g.menu=="arsenal":
		count = Inventory.GUNS.size()
	elif g.menu=="gear":
		count = Gear.ITEMS.size()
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
	var mouse := pointer-BAR
	if _width_visible() and WIDTH_BUTTON.has_point(mouse):
		return true
	if g.guide.active() and g.guide.PANEL.has_point(pointer-TOP):
		return true
	return HOT.has_point(mouse) or ARMORY.has_point(mouse) or BAG.has_point(mouse) or MAP.has_point(mouse) \
			or _panel_at(pointer-PANELS)>=0 or Rect2(10,10,158,40).has_point(g.pointer)

func world_click() -> bool:
	var mouse := pointer-BAR
	var panel := _panel_at(pointer-PANELS)
	if panel>=0 and panel<3:
		g.panels ^= 1<<panel
		return true
	if g.guide.active() and g.guide.HIDE.has_point(pointer-TOP):
		g.guide.toggle(g)
	elif _width_visible() and WIDTH_BUTTON.has_point(mouse):
		g.change_width()
	elif ARMORY.has_point(mouse):
		g.show_menu("arsenal")
	elif HOT.has_point(mouse):
		g.work.select(floori((mouse.x-HOT.position.x)/34))
	elif BAG.has_point(mouse) or panel==4:
		g.show_menu("map" if g.repaired and not BAG.has_point(mouse) else "bag")
	elif MAP.has_point(mouse) or panel==3:
		g.show_menu("map")
	else:
		return over_ui()
	return true

func click(button: int) -> void:
	var p: Vector2 = pointer
	if button==MOUSE_BUTTON_RIGHT:
		g.show_menu("pause" if g.menu in ["reset","save_error","audio"] else "")
		return
	if g.menu=="map" and button in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
		if overview == (button==MOUSE_BUTTON_WHEEL_UP):
			_zoom()
		return
	if button in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP] and g.menu in ["bag","arsenal","gear"]:
		key(KEY_DOWN if button==MOUSE_BUTTON_WHEEL_DOWN else KEY_UP)
	if button != MOUSE_BUTTON_LEFT:
		return
	if g.menu in ["bag","arsenal","gear","map","orbit","audio","tune"] and CLOSE.has_point(p):
		g.show_menu("pause" if g.menu=="audio" else "")
	elif g.menu in ["bag","arsenal"] and GEAR_TAB.has_point(p):
		g.show_menu("gear")
	elif g.menu=="gear":
		if WORK_TAB.has_point(p):
			g.show_menu("bag")
		elif ARM_ACTION.has_point(p):
			_activate()
		else:
			for i in Gear.ITEMS.size():
				if _gear_row(i).has_point(p):
					choice = i
	elif g.menu in ["arsenal","bag"] and WORK_TAB.has_point(p):
		g.show_menu("bag" if g.menu=="arsenal" else "arsenal")
	elif g.menu=="arsenal":
		if PREV_GUN.has_point(p) or NEXT_GUN.has_point(p):
			var start := choice-choice%GUN_PAGE
			choice = posmod(start+(-GUN_PAGE if PREV_GUN.has_point(p) else GUN_PAGE),Inventory.GUNS.size())
			return
		for i in _guns_visible():
			if _gun_row(i).has_point(p):
				choice = i
		if ARM_ACTION.has_point(p):
			_activate()
	elif g.menu=="loot":
		if g.loot.weapon and not g.loot.salvaged:
			if TAKE.has_point(p) or KEEP.has_point(p):
				choice = int(TAKE.has_point(p))
				_activate()
		elif Rect2(254,248,132,27).has_point(p):
			_activate()
	elif g.menu=="map" and STORY_NAV.has_point(p):
		toggle_story()
	elif g.menu=="map" and LOCATE.has_point(p):
		_locate()
	elif g.menu=="map" and ZOOM.has_point(p):
		_zoom()
	elif g.menu=="map" and CHART.has_point(p):
		if g.biome_demo:
			g.survey_land(chart_tile(p))
		else:
			_zoom()
	elif g.menu=="audio":
		for i in 3:
			if Rect2(186,111+i*42,268,30).has_point(p):
				choice = i
				dragging = i
				slide()
		if BACK.has_point(p):
			_activate()
	elif g.menu=="orbit":
		if g.Deck.BOARD.has_point(p):
			if g.cabin.inside:
				g.show_menu("")
			else:
				g.deck.board()
		elif DEPART.has_point(p):
			_activate()
		else:
			for i in GLOBES.size():
				if i!=planet.kind and _orbit_box(i).has_point(p):
					g.destination = i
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
		for i in Inventory.SELECTABLE.size():
			if _cargo(i).has_point(p):
				g.work.select(Inventory.SELECTABLE[i])
				g.show_menu("")
				return
		var liquid_items := Inventory.LIQUID_BLOCKS.keys()
		for i in liquid_items.size():
			var item: int = liquid_items[i]
			if _liquid_cargo(i).has_point(p) and bag.counts[item]>0:
				g.work.select(item)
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
	elif g.menu in ["complete","resonance","breather"] and Rect2(255,201,130,29).has_point(p):
		_activate()
	elif g.menu in ["reset","save_error"]:
		for i in 2:
			if Rect2(185+150*i,201,120,29).has_point(p):
				choice = i
				_activate()
				return

func _mining_preview() -> void:
	var area: Rect2i = g.work.footprint
	var start := world_point(Vector2(area.position*Planet.T))
	var side := area.size.x*Planet.T
	var accent := TEAL if not g.work.targets.is_empty() else GRAY
	for point: Vector2i in g.work.targets:
		var pos := world_point(Vector2(point*Planet.T))
		var box := Rect2(pos+Vector2.ONE,Vector2.ONE*(Planet.T-2))
		draw_rect(box,Color(accent,.10+.18*g.work.progress))
		draw_rect(box,Color(accent,.68),false,1)
	for x in [0,1]:
		for y in [0,1]:
			var corner := start+Vector2(x,y)*side
			for arm in [Vector2(1-2*x,0),Vector2(0,1-2*y)]:
				draw_line(corner,corner+arm*7,INK,4)
				draw_line(corner,corner+arm*7,accent,2)
	if g.work.progress>0:
		draw_rect(Rect2(start.x-1,start.y-7,side+2,5),INK)
		draw_rect(Rect2(start.x,start.y-6,roundf(side*g.work.progress),3),GOLD)

func _pointer() -> void:
	var p: Vector2 = pointer
	if not g.mouse_active:
		return
	if g.menu != "" or g.cabin.inside or g.deck.street or over_ui():
		draw_colored_polygon(PackedVector2Array([p,p+Vector2(0,14),p+Vector2(4,10),p+Vector2(11,9)]),INK)
		draw_colored_polygon(PackedVector2Array([p+Vector2(1,2),p+Vector2(1,11),p+Vector2(4,8),p+Vector2(8,8)]),PAPER)
	else:
		var tile: Vector2i = g.work.tile
		var active: bool = g.work.reachable and not planet.protected(tile.x,tile.y)
		var c := TEAL if active else GRAY
		if g.slot == 1:
			c = RED
		if g.slot==0 and g.work.footprint.size.x>1:
			_mining_preview()
		elif (g.slot==0 or Inventory.TILES.has(g.slot) or Inventory.LIQUID_BLOCKS.has(g.slot)) and g.work.reachable:
			var start := world_point(Vector2(tile*Planet.T))
			if g.slot!=0 and active and planet.at(tile.x,tile.y)==0:
				icon(g.slot,start.x-4,start.y-4,Color(1,1,1,.62))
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
	if g.menu == "intro":
		g.intro.draw(self)
		_pointer()
		return
	if g.deck.street:
		g.deck.draw_town(self)
	elif g.cabin.inside and g.menu!="flight":
		g.deck.draw(self)
	if g.menu=="" and g.deck.street:
		g.deck.town_controls(self)
	elif g.menu == "" and g.cabin.inside:
		g.deck.controls(self)
	elif g.menu == "":
		draw_set_transform(-position)
		_life()
		_panels()
		if g.warden:
			draw_set_transform(TOP)
			frame(Rect2(200,8,240,29))
			text(tr(planet.trial.phase if g.warden.exposed else planet.trial.name),320,9,GOLD,true)
			draw_rect(Rect2(206,27,228.0*g.warden.hp/g.warden.max_hp,5),RED)
			draw_set_transform(Vector2.ZERO)
			if g.warden.hit_time>0:
				var pt := world_point(g.warden.core())
				text(str(g.warden.hit_amount),clampf(pt.x+53,20-INSET.x,610+INSET.x),clampf(pt.y-57+g.warden.hit_time*40,40-INSET.y,285+INSET.y),PAPER,true,18)
		draw_set_transform(BAR)
		_hotbar()
		draw_set_transform(Vector2.ZERO)
		g.guide.draw(self)
		var nearby: Dictionary = g.nearby()
		if not nearby.is_empty() and g.recall == 0 and not g.beam and not (g.primary and g.slot==1):
			var label: Vector2 = nearby.at
			label.y = minf(label.y,pilot.position.y-85)
			_tag(tr("INTERACT").format({"action":nearby.text}),world_point(label),TEAL)
		if g.recall>0:
			_tag(tr("RETURN"),Vector2(320,123),TEAL)
			draw_rect(Rect2(279,137,82,5),INK)
			draw_rect(Rect2(280,138,g.recall/1.25*80,3),TEAL)
		if g.saving_time > 0:
			text(tr("SAVED"),14-INSET.x,330+INSET.y,TEAL)
	else:
		draw_rect(Rect2(-position,SCREEN_SIZE),Color(.02,.037,.104,.68))
		var zoom_menu: bool = g.menu in ["bag","gear","arsenal"] and DisplayServer.get_name() != "headless"
		if zoom_menu:
			draw_set_transform(MENU_CENTER*(1.0-MENU_ZOOM),0,Vector2(MENU_ZOOM,MENU_ZOOM))
		match g.menu:
			"bag":
				_bag()
				g.guide.bag_hint(self)
			"gear": _gear()
			"arsenal": _arsenal()
			"loot": _loot()
			"map": _map()
			"pause": _pause()
			"audio": _audio()
			"orbit": _orbit()
			"flight": _flight()
			"tune": _tuner()
			_:
				if g.menu in g.Deck.PANELS:
					g.deck.draw_panel(self)
				else:
					_modal()
		if zoom_menu:
			draw_set_transform(Vector2.ZERO)
	if g.toast_time > 0:
		var toast_y := 341 if g.menu != "" else 61 if g.cabin.inside or g.deck.street else 275
		if g.mining_demo and g.menu=="" and g.toast==tr("MINE_DEMO"):
			toast_y = 28
		elif g.menu=="bag" and g.guide.enabled and not g.repaired and not planet.frost:
			toast_y = 16
		elif g.menu=="" and g.guide.active() and g.guide.target.is_finite():
			toast_y = 87
		_tag(g.toast,Vector2(320,toast_y))
	if g.respawn_time > 0:
		draw_rect(Rect2(-position,SCREEN_SIZE),Color(.06,.01,.08,.73))
		text(tr("RESPAWN"),320,160,RED,true,24)
	elif tip != "":
		_tag(tip,pointer - Vector2(0,17),TEAL)
	_pointer()

func chart_tile(point: Vector2) -> Vector2i:
	var pixel := Vector2i(point-CHART.position)
	return pixel*Vector2i(8,3)+Vector2i(4,1) if overview else chart_start+pixel

func chart_point(tile: Vector2i) -> Vector2:
	return CHART.position+Vector2(tile/Vector2i(8,3) if overview else tile-chart_start)

func _chart_focus(tile: Vector2i) -> void:
	var size := Vector2i(CHART.size)
	chart_start = (tile-(size/2)).clamp(Vector2i.ZERO,Vector2i(Planet.W,Planet.H)-size)
	_draw_chart()

func _zoom() -> void:
	tracking = false
	var tile := chart_tile(pointer) if g.mouse_active and CHART.has_point(pointer) else Planet.cell(pilot.position)
	overview = not overview
	_chart_focus(tile)
