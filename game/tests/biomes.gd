extends SceneTree

const Game = preload("res://scripts/game.gd")
const Planet = preload("res://scripts/planet.gd")
const Biomes = preload("res://scripts/biomes.gd")
const SaveData = preload("res://scripts/save.gd")
var g: Game
var out := ""
var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func snap(label: String) -> void:
	if out.is_empty():
		return
	for locale in ["zh_CN","en"]:
		TranslationServer.set_locale(locale)
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		expect(image.get_size()==Vector2i(1280,720) and image.save_png(out.path_join(label+"-"+locale+".png"))==OK,label)
	TranslationServer.set_locale("zh_CN")

func tour() -> void:
	var p := g.planet
	var visited := {}
	g.mouse_active = false
	await snap("map-"+str(int(p.frost)))
	for area in p.biomes.regions:
		if visited.has(area.kind):
			continue
		var x := (area.start+area.end)>>1
		var y := 10 if area.layer==0 else p.surface[x] if area.layer==1 else 68 if area.layer==2 else Planet.HEART.y
		var tile := Vector2i(x,y)
		if p.biome(x,y) != area:
			continue
		g.pointer = g.hud.chart_point(tile)+g.hud.position
		g.hud.click(MOUSE_BUTTON_LEFT)
		var here := Planet.cell(g.pilot.position)
		expect(g.menu=="" and p.biome(here.x,here.y)==area,"Land in "+Biomes.KEYS[area.kind])
		if g.menu!="":
			continue
		visited[area.kind] = true
		print(Biomes.KEYS[area.kind]," Lv.",area.level," at ",here)
		await snap(Biomes.KEYS[area.kind])
		g.show_menu("map")
	expect(visited.size()==9,"Can visit all nine ecologies on this planet")

func run() -> void:
	check_planets()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	g = Game.new()
	g.biome_demo = true
	root.add_child(g)
	await physics_frame
	g.set_physics_process(false)
	g.toast_time = 0
	g.elapsed = 62
	expect(g.isolated and g.pilot.boosted,"Survey is disposable and starts equipped")
	g.show_menu("orbit")
	await snap("orbit")
	g.show_menu("map")
	await tour()
	var e := InputEventKey.new()
	e.keycode = KEY_TAB
	e.pressed = true
	g._input(e)
	expect(g.planet.frost and g.menu=="map","Tab previews the other planet")
	await tour()
	check_saves()
	print("BIOMES: %d/%d checks passed"%[checks-failures,checks])
	g.finish(int(failures>0))

func check_planets() -> void:
	var p := Planet.new()
	var defaults := {}
	var worlds := 0
	var kinds := {}
	var ore := {}
	for ice in [false,true]:
		for value in [73109,75556,20,123,2468,56789,99,10,650,5543,48151,9999999]:
			p.generate(value,int(ice))
			worlds += 1
			var label := "seed %d ice %s: "%[value,ice]
			var first := p.biome(Planet.HOME,Planet.SEA)
			expect(first.layer==1 and first.level==p.level-1 and p.clear_above(Planet.HOME,Planet.SEA),label+"safe landing")
			var levels := {}
			var layers := {}
			var found := {}
			for area in p.biomes.regions:
				levels[area.level] = true
				layers[area.layer] = true
				found[area.kind] = true
				kinds[area.kind] = true
				expect(area.end-area.start>=60 and absi(area.level-p.level)<=1 and area.level>=1,label+"extent and rank")
				var center := Vector2i((area.start+area.end)>>1,10)
				if area.layer == 1:
					center.y = p.surface[center.x]
				if area.layer == 2:
					for y in [70,140,210,280,350]:
						if p.biome(center.x,y)==area:
							center.y = y
				if area.layer==3:
					center = Planet.HEART
				expect(p.biome(center.x,center.y)==area,label+"coherent tract "+str(center))
				var point := p.landing(center)
				expect(point.x>0 and p.solid(point.x,point.y) and p.clear_above(point.x,point.y),label+"usable "+Biomes.KEYS[area.kind]+" "+str(center))
			expect(layers.size()==4 and found.size()==9 and levels.size()>=2,label+"variety")
			if not ice:
				var copper := 0
				for dx in range(3,6):
					for dy in range(1,4):
						copper += int(p.at(Planet.HOME+dx,Planet.SEA+dy)==Planet.COPPER)
				expect(copper>=6,label+"first copper pocket covers recipe")
			for v in p.vaults:
				expect(p.at(v.x,v.y)==Planet.ALLOY and p.clear_above(v.x,v.y),label+"objective "+str(v))
			for x in p.trees:
				expect((p.trees[x]>>1)==p.biome(x,p.surface[x]).kind,label+"coherent tree species")
			for y in range(60,Planet.CORE_TOP,5):
				for x in range(1,Planet.W-1,4):
					var kind := p.biome(x,y).kind
					if not ore.has(kind):
						ore[kind] = Vector3i.ZERO
					var id := p.at(x,y)
					ore[kind] += Vector3i(int(id==Planet.COPPER),int(id==Planet.CRYSTAL),int(id!=Planet.AIR))
			if value==73109:
				defaults[ice] = p.biomes.ids
				var copy := Planet.new()
				copy.generate(value,int(ice))
				expect(p.cells==copy.cells and p.biomes.ids==copy.biomes.ids and p.nests==copy.nests and p.trees==copy.trees,label+"same seed")
			else:
				expect(p.biomes.ids!=defaults[ice],label+"different layout")
	expect(kinds.size()==Biomes.ATOLL,"All original planet ecologies represented")
	expect(ore[Biomes.MINE].x*1.0/ore[Biomes.MINE].z>ore[Biomes.DEEP].x*1.0/ore[Biomes.DEEP].z,"Echo Mine yields more copper")
	expect(ore[Biomes.DEEP].y*1.0/ore[Biomes.DEEP].z>ore[Biomes.MINE].y*1.0/ore[Biomes.MINE].z,"Blue Rift yields more crystal")
	print("Surveyed ",worlds," planets across ",kinds.size()," biomes")

func check_saves() -> void:
	var store := SaveData.new()
	store.file = "user://biome-check-%s.sav"%Time.get_ticks_usec()
	g.planet.write(37,95,Planet.GLASS)
	g.visited[Planet.FOREST].write(39,70,Planet.ALLOY)
	expect(store.commit(g),"Write the new atlas format")
	var state := store.read()
	var copy := Game.new()
	store.restore(copy,state)
	expect(copy.planet.frost and copy.planet.cells==g.planet.cells and copy.visited[Planet.FOREST].cells==g.visited[Planet.FOREST].cells,"Read edited planets")
	for pair in [[copy.planet,g.planet],[copy.visited[Planet.FOREST],g.visited[Planet.FOREST]]]:
		expect(pair[0].biomes.ids==pair[1].biomes.ids and pair[0].level==pair[1].level,"Atlas after reload")
		for i in pair[0].biomes.regions.size():
			var a: Biomes.Region = pair[0].biomes.regions[i]
			var b: Biomes.Region = pair[1].biomes.regions[i]
			expect(a.kind==b.kind and a.level==b.level,"Ecology and rank after reload")
	state.visited[Planet.FOREST].generation = 99
	expect(not store.valid(state),"Unknown generator on inactive world")
	var forest := Planet.new()
	forest.generate(73109,Planet.FOREST,0)
	forest.write(37,64,Planet.WOOD)
	forest.defeated[8] = true
	var glacier := Planet.new()
	glacier.generate(75556,Planet.ICE,0)
	state.merge(store._snapshot(glacier),true)
	state.other = store._snapshot(forest)
	state.version = 2
	state.frost = true
	state.counts = state.counts.slice(0,16)
	state.pos = Planet.ORIGIN-Vector2(Planet.SHIFT*Planet.T,0)
	state.erase("generation")
	state.other.erase("generation")
	expect(store.valid(state),"Unmarked v2 dual save accepted")
	store.restore(copy,state)
	var home := copy.visited[Planet.FOREST]
	expect(copy.planet.heritage==0 and home.surface[Planet.SHIFT+37]==forest.surface[37] and home.nests[8]==forest.nests[8]+Vector3i(Planet.SHIFT,0,0),"Legacy contours and enemy ordering")
	expect(home.at(Planet.SHIFT+37,64)==Planet.WOOD and home.defeated.has(8),"Legacy building and progress")
	copy.planet = g.planet
	expect(store.commit(copy),"Commit one new and one legacy planet")
	store.restore(copy,store.read())
	home = copy.visited[Planet.FOREST]
	expect(copy.planet.generation==Planet.GENERATOR and home.heritage==0 and home.at(Planet.SHIFT+37,64)==Planet.WOOD,"Mixed revisions persisted independently")
	for node in [copy.pilot,copy.ground,copy.view,copy.hud,copy]:
		node.free()
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(store.file+suffix)
