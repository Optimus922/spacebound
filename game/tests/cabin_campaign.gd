extends SceneTree

const Game = preload("res://scripts/game.gd")
const Planet = preload("res://scripts/planet.gd")
const Cabin = preload("res://scripts/cabin.gd")
var g: Game
var checks := 0
var failures := 0
var slot := "user://cabin-campaign-%s.sav"%Time.get_ticks_usec()

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(what)

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	g._input(event)

func boot() -> void:
	g = Game.new()
	g.storage.file = slot
	root.add_child(g)
	g.set_physics_process(false)

func run() -> void:
	boot()
	check(not g.isolated and not g.cabin.inside and g.menu=="intro","Campaign starts outside with prologue")
	key(KEY_ESCAPE)
	g.pilot.position = Planet.LANDER
	key(KEY_N)
	check(g.cabin.inside and g.cabin.slots[4]==Cabin.SOFA and g.bag.counts[27]==0,"Starter furniture without demo supplies")
	key(KEY_E)
	check(g.menu=="" and g.cabin.chapter==0,"Cannot receive a reply before beacon repair")
	key(KEY_N)
	g.bag.counts[10] = 6
	g.bag.counts[11] = 4
	g.craft(0)
	g.pilot.position = Planet.BEACON
	key(KEY_E)
	check(g.repaired and not g.bag.counts[12],"Repair beacon")
	g.pilot.position = Planet.LANDER
	key(KEY_E)
	key(KEY_N)
	key(KEY_E)
	check(g.menu=="story","Read the reply after repair")
	for i in g.deck.STARS.find(g.deck.EXTRA):
		key(KEY_RIGHT)
	key(KEY_ENTER)
	check(g.cabin.chapter==Cabin.FORK,"Record first clue")
	g.cabin.x = Cabin.center(1)
	key(KEY_E)
	key(KEY_RIGHT)
	key(KEY_ESCAPE)
	var soil := g.bag.counts[2]
	check(g.cabin.cargo[2]==1 and g.storage.read().cabin.cargo[2]==1,"Closing the hold commits both stacks")
	g.queue_free()
	await process_frame
	boot()
	check(g.cabin.inside and g.cabin.station()==1 and g.menu=="","Fresh process startup state resumes in the hold area")
	check(g.cabin.chapter==Cabin.FORK and g.cabin.cargo[2]==1 and g.bag.counts[2]==soil,"No duplication on load")
	key(KEY_M)
	key(KEY_ENTER)
	check(g.menu=="flight" and g.storage.read().cabin.inside,"Flight retains last safe checkpoint")
	g._arrive()
	check(not g.cabin.inside and g.planet.frost and not g.storage.read().cabin.inside,"Land outside and save")
	g.planet.opened[0] = true
	g.pilot.position = Planet.center(g.planet.vaults[0])-Vector2(0,8)
	key(KEY_E)
	check(g.menu=="story","Previously tuned fork is usable")
	key(KEY_ENTER)
	check(g.cabin.chapter==Cabin.ARCHIVE,"Log echo in campaign")
	g.home()
	g.pilot.position = Planet.LANDER
	key(KEY_N)
	key(KEY_E)
	key(KEY_LEFT)
	key(KEY_ESCAPE)
	check(g.cabin.cargo[2]==0 and g.bag.counts[2]==soil+1,"Retrieve shared cargo on another planet")
	var prior := g.storage.read()
	var broken := prior.duplicate()
	broken.cabin = prior.cabin.duplicate(true)
	broken.cabin.slots[0] = Cabin.GARDEN
	check(not g.storage.valid(broken),"Reject invalid fixed station")
	var file := FileAccess.open(slot,FileAccess.WRITE)
	file.store_var(broken,false)
	file.close()
	var safe := g.storage.read()
	check(g.storage.recovered and not safe.is_empty() and safe.cabin.slots[0]==Cabin.HELM,"Recover from corrupted cabin via backup")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
	print("Cabin campaign: ",checks-failures,"/",checks)
	g.finish(1 if failures else 0)
