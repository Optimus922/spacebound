extends RefCounted

var station := 0
var notes: Array[int] = []
var shown := 0
var matched := 0
var lit := -1
var delay := 0.0
var light_time := 0.0
var listening := true

func begin(index: int, world_seed: int) -> void:
	station = index
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed+index*75
	notes.clear()
	var prev := rng.randi_range(0,3)
	for i in range(3+station):
		prev = (prev+rng.randi_range(1,3))%4
		notes.append(prev)
	replay()

func replay() -> void:
	listening = true
	shown = 0
	matched = 0
	lit = -1
	delay = .38

func ring(g, key: int) -> void:
	lit = key
	light_time = .37
	g.sound.play("key%d" % key,Vector2.INF,-7)

func tick(g, dt: float) -> void:
	light_time -= dt
	if light_time <= 0:
		lit = -1
	if not listening:
		return
	delay -= dt
	if delay <= 0:
		if shown == notes.size():
			listening = false
		else:
			ring(g,notes[shown])
			shown += 1
			delay = .63

func answer(g, key: int) -> void:
	if listening or g.menu != "tune" or g.planet.opened[station]:
		return
	if key != notes[matched]:
		g.sound.play("deny")
		g.note("频率偏离，正在重播",1.1)
		replay()
		return
	ring(g,key)
	matched += 1
	if matched == notes.size():
		g.planet.opened[station] = true
		g.bag.counts[11] += 5
		g.bag.counts[6] += 1
		g.show_menu("resonance" if g.harmonic() else "")
		g.sound.play("reward")
		g.burst(g.pilot.core(),Color("8af7ff"),37,106)
		g.note("音叉已校准   /   潮晶 +5   急救包 +1",2.6)
		g.save_game()
