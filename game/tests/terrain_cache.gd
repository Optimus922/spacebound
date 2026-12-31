extends SceneTree

const Game = preload("res://scripts/game.gd")
const Planet = Game.Planet
const View = Game.View

class Probe extends View:
	var liquids: Array[Vector2i] = []
	var glows: Array[Color] = []
	var rebuilt: Array[int] = []
	var wall_count := 0
	var posts := 0

	func _rebuild_row(row: TerrainRow) -> void:
		rebuilt.append(row.y)
		super(row)

	func _terrain_glow(p: Vector2, radius: float, color: Color, alpha: float) -> void:
		glows.append(Color(color,alpha))
		super(p,radius,color,alpha)

	func _liquid(x: int, y: int, p: Vector2) -> void:
		liquids.append(Vector2i(x,y))
		super(x,y,p)

	func _tile(x: int, y: int, id: int, p: Vector2, tint: Color) -> void:
		if terrain_item==get_canvas_item():
			wall_count += 1
		super(x,y,id,p,tint)

	func _particles() -> void:
		posts += 1
		super()

var g := Game.new()
var v := Probe.new()
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func frame(at: Vector2) -> void:
	g.pilot.position = at
	g.elapsed += .1
	v.rebuilt.clear()
	v.glows.clear()
	v.liquids.clear()
	v.wall_count = 0
	var posts := v.posts
	v.snap()
	await physics_frame
	check(v.posts==posts+1 and v.terrain_layer.position==-v.cam,"Foreground and camera update")
	var w := g.planet
	var expected: Array[Vector2i] = []
	var valid := v.terrain_rows.size()==View.ROW_COUNT
	var wall_count := 0
	for y in range(v.first_y,v.last_y):
		var row := v.terrain_rows[y%View.ROW_COUNT]
		valid = valid and row.y==y and row.left<=v.first_x and row.right>=v.last_x
		valid = valid and row.right-row.left<=v.last_x-v.first_x+28 and row.items.size()<=View.ITEMS_PER_ROW
		var index := y*w.cols
		for x in range(v.first_x,v.last_x):
			var id := w.cells[index+x]
			if Planet.LIQUIDS.has(id):
				expected.append(Vector2i(x,y))
			if w.walls[index+x]!=0:
				wall_count += 1
			if Planet.LIQUIDS.has(id) or id in [Planet.LAMP,Planet.CRYSTAL,Planet.EMBER,Planet.RIME]:
				var live := false
				for span in row.live:
					if span.x<=x and x<span.y:
						live = true
				valid = valid and live
	check(valid,"Bounded coverage and live spans at "+str(at))
	check(expected==v.liquids,"Every liquid in row order, no guard-band leaks")
	check(wall_count==v.wall_count,"Background walls stay live")

func run() -> void:
	seed(73109)
	g.isolated = true
	g.view.free()
	g.view = v
	root.add_child(g)
	await physics_frame
	g.set_physics_process(false)
	var w := g.planet
	var x := Planet.HOME+11
	var y := Planet.POOL
	var core := Planet.center(Planet.HEART)
	await frame(core)
	check(v.rebuilt_rows==v.last_y-v.first_y,"Cold jump initializes the visible rows")
	check(v.get_child(0)==v.deep_back and v.get_child(1)==v.terrain_layer and v.get_child(2)==v.foreground
		and v.get_child(3).material==v.darkness,"Backdrop, world, terrain, actors, darkness order")
	await frame(core+Vector2(2,0))
	check(v.rebuilt_rows==0 and not v.liquids.is_empty(),"Smooth pan retains solids and animates liquid")
	check(w.at(x,y)==Planet.MAGMA,"Test cell contains magma")
	w.liquid_amount[y*w.cols+x] = 51
	await frame(core)
	check(v.rebuilt_rows==0 and v.liquids.has(Vector2i(x,y)),"Amount-only change needs no structural rebuild")
	for id in [Planet.ROCK,Planet.AIR,Planet.LAMP,Planet.CRYSTAL,Planet.EMBER,Planet.MAGMA]:
		w.write(x,y,id)
		await frame(core)
		check(v.rebuilt==[y-1,y,y+1],"Vertical neighbours across a 32-tile boundary "+str(id))
		if id==Planet.LAMP:
			check(v.lamps.has(Planet.center(Vector2i(x,y))-v.cam),"Placed light reaches darkness shader")
		if id==Planet.CRYSTAL:
			var old := v.glows.duplicate()
			await frame(core)
			check(v.rebuilt_rows==0 and old!=v.glows,"Crystal pulse stays live")
	var left := v.terrain_rows[y%View.ROW_COUNT].left-1
	w.write(left,y,Planet.ROCK if w.at(left,y)==Planet.AIR else Planet.AIR)
	await frame(core)
	check(v.rebuilt.has(y),"Invalidate shaded edge from outside the retained span")
	w.walls[y*w.cols+x] = Planet.GLASS
	await frame(core)
	check(v.rebuilt_rows==0 and v.wall_count>0,"Wall-only edit")
	for dx in range(-37,38):
		w.write(x+dx,y,Planet.LAMP if dx%5==0 else Planet.ROCK)
	await frame(core)
	check(v.terrain_rows[y%View.ROW_COUNT].live.size()==View.MAX_LIVE,"Fragmentation cap")
	for dx in range(0,2800,37):
		await frame(core+Vector2(dx,0))
	for point in [Vector2.ZERO,Vector2(Planet.W*16,0),Vector2(0,Planet.H*16),Vector2(Planet.W,Planet.H)*16,Planet.ORIGIN]:
		await frame(point)
	v.bind(g)
	await frame(Planet.ORIGIN)
	check(v.rebuilt_rows==v.last_y-v.first_y,"Same-world rebind clears retained state")
	g._prepare(Planet.OCEAN)
	g._arrive()
	await frame(core)
	check(v.region_source!=w and v.region_source.ocean,"New world replaces retained state")
	g._prepare(Planet.FOREST)
	g._arrive()
	await frame(core)
	check(v.region_source==w and v.wall_count>0,"Return to modified world")
	var state := g.storage._state(g,true)
	w.write(x,y,Planet.AIR)
	w.walls[y*w.cols+x] = 0
	g.storage.restore(g,state)
	g._bind_world()
	await frame(core)
	check(v.region_source==g.planet and g.planet!=w and g.planet.at(x,y)==Planet.LAMP
		and v.wall_count>0 and v.rebuilt_rows==v.last_y-v.first_y,"Restore world, walls and light after mutation")
	print("TERRAIN CACHE: %d/%d checks passed"%[checks-failures,checks])
	g.finish(int(failures>0))
