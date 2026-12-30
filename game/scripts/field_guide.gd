extends RefCounted

const Planet = preload("res://scripts/planet.gd")
const Inventory = preload("res://scripts/inventory.gd")
const Actions = preload("res://scripts/actions.gd")
const Prologue = preload("res://scripts/prologue.gd")
const COST = Inventory.RECIPES[0].cost
const PANEL = Rect2(177,10,296,48)
const HIDE = Rect2(397,12,72,18)
var enabled := true
var moved := false
var reply := 0.0
var target := Vector2.INF
var stage := ""
var scan_in := 0.0
var have := 0
var need := 0

func toggle(g) -> void:
	enabled = not enabled
	if not enabled:
		g.note(g.tr("GUIDE_CHANGED"))
	elif g.toast == g.tr("GUIDE_CHANGED"):
		g.toast_time = 0
	if not g.storage.blocked:
		g.save_game()

func _step(g) -> String:
	if g.planet.kind!=Planet.FOREST:
		return ""
	if g.repaired:
		if reply > 6:
			return "sent"
		return "after" if reply > 0 else ""
	if g.bag.counts[12] > 0:
		return "beacon"
	if g.bag.can_make(0,false):
		return "core"
	if g.bag.counts[10]+g.bag.counts[11] > 0 or absf(g.pilot.position.x-Planet.ORIGIN.x)>18:
		moved = true
	if not moved:
		return "move"
	if g.slot != 0 or g.work.background:
		return "pick"
	return "copper" if g.bag.counts[10]<COST[10] else "crystal"

func _nearest(g, ore: int) -> Vector2:
	var center: Vector2 = g.pilot.core()
	var cell := Planet.cell(center)
	var best := INF
	var result := Vector2.INF
	for y in range(maxi(cell.y-14,0),mini(cell.y+15,Planet.H)):
		for x in range(maxi(cell.x-22,0),mini(cell.x+23,Planet.W)):
			if g.planet.at(x,y) != ore or g.planet.protected(x,y):
				continue
			var point := Planet.center(Vector2i(x,y))
			var distance := point.distance_squared_to(center)
			if distance < best:
				result = point
				best = distance
	return result

func tick(g, dt: float) -> void:
	reply = maxf(0,reply-dt)
	if not enabled:
		return
	var previous := stage
	stage = _step(g)
	if stage == "copper" or stage == "crystal":
		var id := 10 if stage=="copper" else 11
		var ore := Planet.COPPER if id==10 else Planet.CRYSTAL
		need = COST[id]
		scan_in -= dt
		if previous != stage or have != g.bag.counts[id] or scan_in<=0:
			target = _nearest(g,ore)
			scan_in = .2
		have = g.bag.counts[id]
	else:
		target = Planet.BEACON-Vector2(0,78) if stage=="beacon" else Vector2.INF

func active() -> bool:
	return enabled and stage != ""

func _mark(h, color: Color) -> void:
	if not target.is_finite():
		return
	var p: Vector2 = h.world_point(target).round()
	var at := p.clamp(Vector2(17,92)-h.INSET,Vector2(623,299)+h.INSET)
	if p != at:
		var dir := at.direction_to(p)
		h.draw_circle(at-dir*5,10,h.INK)
		for s in [-1,1]:
			h.draw_line(at,at-dir.rotated(.55*s)*10,color,3)
		return
	if stage in ["copper","crystal"]:
		if h.g.mouse_active and p.distance_to(h.pointer) < 20:
			return
		var tip := p-Vector2(0,16+roundf(2*sin(h.g.elapsed*5)))
		for dx in [-1,1]:
			var edge := tip+Vector2(dx*5,-5)
			h.draw_line(tip,edge,h.INK,5)
			h.draw_line(tip,edge,color,2)
	var size := 10.0 + roundf(sin(h.g.elapsed*5))
	for dx in [-1,1]:
		for dy in [-1,1]:
			var corner := p+Vector2(dx,dy)*size
			for side in [Vector2(dx,0),Vector2(0,dy)]:
				h.draw_line(corner,corner-side*5,h.INK,3)
				h.draw_line(corner,corner-side*5,color)

func draw(h) -> void:
	if not active():
		return
	var g = h.g
	var title := ""
	var body := ""
	var color: Color = h.TEAL
	var item := -1
	match stage:
		"move":
			title = h.tr("GUIDE_MOVE")
			body = h.tr("GUIDE_MOVE_BODY")
		"pick":
			title = h.tr("GUIDE_PICK")
			body = h.tr("GUIDE_PICK_BODY")
			item = 0
		"copper","crystal":
			item = 10 if stage=="copper" else 11
			color = h.GOLD if stage=="copper" else h.TEAL
			title = h.tr("GUIDE_COPPER" if item==10 else "GUIDE_CRYSTAL").format({"have":have,"need":need})
			if not target.is_finite():
				body = h.tr("GUIDE_RETURN")
			else:
				body = h.tr("GUIDE_DIG" if g.pilot.core().distance_to(target)<=Actions.REACH else "GUIDE_NEAR")
		"core":
			title = h.tr("GUIDE_CORE")
			body = h.tr("GUIDE_OPEN")
			item = 12
		"beacon":
			title = h.tr("GUIDE_BEACON")
			body = h.tr("GUIDE_HOME" if g.pilot.position.distance_to(Planet.BEACON)>350 else "GUIDE_CONNECT")
			item = 12
		"sent":
			title = h.tr("GUIDE_SENT")
			body = h.tr("GUIDE_ANSWER")
			Prologue.photo(h,Vector2(220,90),.39)
		"after":
			title = h.tr("GUIDE_AFTER")
			body = h.tr("GUIDE_ROUTE")
	_mark(h,color)
	h.draw_set_transform(h.TOP)
	h.frame(PANEL,h.EDGE,Color("111931f5"))
	if item>=0:
		h.icon(item,181,9)
	h.text(title,207 if item>=0 else 187,14,color)
	h.text(h.tr("GUIDE_HIDE"),434,14,h.GOLD if HIDE.has_point(h.pointer-h.TOP) else h.GRAY,true)
	h.text(body,187,35,h.PAPER)
	h.draw_set_transform(Vector2.ZERO)

func bag_hint(h) -> void:
	if not enabled or h.g.repaired or h.g.planet.frost:
		return
	var key := "GUIDE_MORE"
	if h.bag.counts[12] > 0:
		key = "GUIDE_CLOSE"
	elif h.bag.can_make(0,false):
		key = "GUIDE_MAKE"
		var box: Rect2 = h.MAKE if h.choice==0 else h._recipe(0)
		h.draw_rect(box.grow(1),h.GOLD,false,1)
	h._tag(h.tr(key),Vector2(320,343),h.TEAL)
