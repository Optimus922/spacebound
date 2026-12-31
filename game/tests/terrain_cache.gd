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
	var strips: Array[Vector3i] = []
	var caves: Array[int] = []

	func _draw_span(y: int, left: int, right: int) -> void:
		strips.append(Vector3i(y,left,right))
		super(y,left,right)

	func _draw_cave_row(item: RID, y: int, left: int, right: int, origin: Vector2) -> void:
		caves.append(y)
		super(item,y,left,right,origin)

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

func check_atlas() -> void:
	var atlas := v.terrain_atlas.get_image()
	var white := Rect2i(View.WHITE_REGION.grow(2))
	var occupied: Array[Rect2i] = [white]
	check(v.atlas_rid==v.terrain_atlas.get_rid() and not atlas.has_mipmaps(),"One unmipped terrain page")
	var flat := atlas.get_region(white)
	var pixels := flat.get_data()
	flat.fill(Color.WHITE)
	check(pixels==flat.get_data(),"White tint region including padding")
	for texture: Texture2D in View.ATLAS_OFFSETS:
		var original := texture.get_image()
		var size := original.get_size()
		var region := Rect2i(Vector2i(View.ATLAS_OFFSETS[texture]),size)
		var padded := region.grow(1)
		var fits := Rect2i(Vector2i.ZERO,atlas.get_size()).encloses(padded)
		for other in occupied:
			fits = fits and not padded.intersects(other)
		occupied.append(padded)
		check(fits and atlas.get_region(region).get_data()==original.get_data(),"RGBA and placement "+texture.resource_path)
		var clamped := true
		for x in range(-1,size.x+1):
			for y in [-1,size.y]:
				var edge := Vector2i(clampi(x,0,size.x-1),clampi(y,0,size.y-1))
				clamped = clamped and atlas.get_pixelv(region.position+Vector2i(x,y))==original.get_pixelv(edge)
		for y in size.y:
			for x in [-1,size.x]:
				var edge := Vector2i(clampi(x,0,size.x-1),y)
				clamped = clamped and atlas.get_pixelv(region.position+Vector2i(x,y))==original.get_pixelv(edge)
		check(clamped,"Clamped gutters and corners "+texture.resource_path)

# Independent reference using the original per-cell queries and palette.
func check_radar(center: Vector2i) -> void:
	var hud := g.hud
	var w := g.planet
	var bounds := Game.Hud._marker_bounds(center)
	var bodies := Game.Hud._foe_bounds(center)
	var valid := true
	for dx in [-30,-29,0,29,30]:
		for dy in [-16,-15,0,15,16]:
			for fraction: float in [0.0,15.75]:
				var p := Vector2(center+Vector2i(dx,dy))*Planet.T+Vector2.ONE*fraction
				valid = valid and bounds.has_point(p)==(absi(dx)<=29 and absi(dy)<=15)
				if bounds.has_point(p):
					valid = valid and bodies.has_point(p+Vector2(0,11))
	check(valid,"Radar marker limits at "+str(center))
	var reference := Image.create(61,33,false,Image.FORMAT_RGB8)
	for y in 33:
		for x in 61:
			var tile := center+Vector2i(x-30,y-16)
			var id := w.at(tile.x,tile.y)
			var color := hud.radar_colors[id]
			if Planet.inside(tile.x,tile.y):
				if id==Planet.AIR:
					color = Color("194663") if w.ocean and tile.y>=Planet.WATER else Color("25415e") if tile.y<w.surface[tile.x] else Game.Hud.INK
				elif tile.y==w.surface[tile.x]:
					color = Game.Hud.Biomes.ACCENT[w.biome(tile.x,tile.y).kind]
			reference.set_pixel(x,y,color)
	hud._update_radar(center)
	check(reference.get_data()==hud.radar_image.get_data(),"Radar RGB at "+str(center))

func check_foe_bounds() -> void:
	var valid := true
	for center in [Vector2.ZERO,Planet.ORIGIN,Vector2(Planet.W,Planet.H)*Planet.T]:
		var bounds := Game.Foe.step_bounds(center)
		for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN,Vector2(.6,.8)]:
			for distance in [0,509.99,510,510.01,512,1000]:
				var body: Vector2 = center+dir*distance+Vector2(0,11)
				if center.distance_to(body-Vector2(0,11))<=510:
					valid = valid and bounds.has_point(body)
				elif distance>=1000:
					valid = valid and not bounds.has_point(body)
	check(valid,"Keep exact-radius foes and reject distant bodies")

func check_radar_motion() -> void:
	var hud := g.hud
	var center := Planet.cell(Planet.ORIGIN)
	var bounded := true
	for i in range(-38,39):
		check_radar(center+Vector2i(i,absi(i)))
		bounded = bounded and hud.radar_rows.size()==33 and hud.radar_strip.get_size()==Vector2i(93,33)
		for ids in hud.radar_rows:
			bounded = bounded and ids.size()<=93
	check(bounded,"Bound radar memory while crossing both ring and horizontal edges")
	check_radar(center)
	var index := center.y*g.planet.cols+center.x+40
	var old := g.planet.cells[index]
	g.planet.cells[index] = Planet.WATER_LIQUID if old==Planet.AIR else Planet.AIR
	check_radar(center+Vector2i(12,0))
	g.planet.cells[index] = old
	check_radar(center+Vector2i(12,0))
	hud.bind(g)
	check(hud.radar_rows.is_empty() and not hud.radar_texture,"Rebinding clears radar snapshots")
	check_radar(center)

func frame(at: Vector2) -> void:
	g.pilot.position = at
	g.elapsed += .1
	v.strips.clear()
	v.caves.clear()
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
		var cursor := row.left
		var animated := 0
		for item in row.items:
			if animated<row.live.size() and row.live_items[animated]==item:
				valid = valid and row.live[animated].x==cursor
				cursor = row.live[animated].y
				animated += 1
			elif cursor<row.right:
				var span: Vector2i = row.retained.find_key(item)
				valid = valid and span.x==cursor and span.y>cursor
				cursor = span.y
		valid = valid and cursor==row.right and animated==row.live.size()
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

func check_surface() -> void:
	var w := g.planet
	await frame(Planet.ORIGIN)
	await frame(Planet.ORIGIN+Vector2(1,0))
	check(not v.deep_back.visible and v.caves.is_empty(),"Surface pan retains backing behind plants")
	var y := Planet.SEA+6
	var row := v.terrain_rows[y%View.ROW_COUNT]
	var edge := row.left+View.BLOCK*3
	# Make the three test rows static, then move a drop across a strip edge.
	for line in range(y-1,y+2):
		for x in range(row.left,row.right):
			w.write(x,line,Planet.ROCK)
	await frame(Planet.ORIGIN)
	var left := edge-View.BLOCK
	var right := edge+View.BLOCK
	for id in [Planet.AIR,Planet.WATER_LIQUID,Planet.LAMP,Planet.ROCK]:
		w.write(edge-1,y,id)
		await frame(Planet.ORIGIN)
		check(v.caves==[y,y+1],"Refresh surface cave and shadow below %d"%id)
		check(v.strips.has(Vector3i(y,edge,right)),"Refresh left shadow across strip boundary %d"%id)
		var local := true
		for span in v.strips:
			if span.x==y:
				local = local and left<=span.y and span.z<=right
		check(local,"Keep distant static strips %d"%id)
	w.write(edge-1,y,Planet.WATER_LIQUID)
	await frame(Planet.ORIGIN)
	w.write(edge-1,y,Planet.AIR)
	w.write(edge,y,Planet.WATER_LIQUID)
	await frame(Planet.ORIGIN)
	check(v.liquids.has(Vector2i(edge,y)) and not v.liquids.has(Vector2i(edge-1,y)),"Moving water crosses the strip edge")
	w.liquid_amount[y*w.cols+edge] = 47
	await frame(Planet.ORIGIN)
	check(v.caves.is_empty() and v.rebuilt_rows==0 and v.liquids.has(Vector2i(edge,y)),"Amount changes remain live on the surface")

func run() -> void:
	seed(73109)
	g.isolated = true
	g.view.free()
	g.view = v
	root.add_child(g)
	await physics_frame
	g.set_physics_process(false)
	var w := g.planet
	check_atlas()
	check_foe_bounds()
	check_radar_motion()
	for point in [Vector2i.ZERO,Vector2i(w.cols-1,0),Vector2i(0,w.rows-1),Vector2i(w.cols-1,w.rows-1),
			Planet.HEART,Planet.cell(Planet.ORIGIN)]:
		check_radar(point)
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
		check_radar(Vector2i(x,y))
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
	await check_surface()
	v.bind(g)
	await frame(Planet.ORIGIN)
	check(v.rebuilt_rows==v.last_y-v.first_y,"Same-world rebind clears retained state")
	g._prepare(Planet.OCEAN)
	g._arrive()
	check_radar(Vector2i(Planet.HOME,Planet.WATER))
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
	check_radar(Vector2i(x,y))
	await frame(core)
	check(v.region_source==g.planet and g.planet!=w and g.planet.at(x,y)==Planet.LAMP
		and v.wall_count>0 and v.rebuilt_rows==v.last_y-v.first_y,"Restore world, walls and light after mutation")
	print("TERRAIN CACHE: %d/%d checks passed"%[checks-failures,checks])
	g.finish(int(failures>0))
