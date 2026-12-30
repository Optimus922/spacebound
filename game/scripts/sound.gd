extends Node

const Planet = preload("res://scripts/planet.gd")
const BUSES = [&"Score", &"Weather", &"Foley"]
const SETTINGS = "user://tidewake_mix.cfg"
const THEMES = ["red_canopy", "glass_orbit", "blue_current", "windowlight"]
const AMBIENCE = ["leaves", "polar", "rain", "sleet", "depth", "surf"]
const MOTORS = ["jet", "drill"]
const MATERIALS = ["soil", "rock", "wood", "metal", "glass", "snow"]
const CUES = ["warden_hit","warden_split","warden_fire","ion","jump","bounce","hurt","switch","deny","heal","craft","signal",
	"recall","reward","launch","thunder","shard","key0","key1","key2","key3",
	"ray_call","ray_wound","ray_fall","shell_call","shell_wound","shell_fall","splash","bubbles"]
var levels := [70, 65, 80]
var loops := {}
var cues := {}
var voices: Array[AudioStreamPlayer2D] = []
var voice_index := 0
var g
var footsteps := 0.0
var weather_cycle := -1
var flash := 0.0
var storm_player := AudioStreamPlayer.new()
var rng := RandomNumberGenerator.new()

func stop_all() -> void:
	for player in get_children():
		player.stop()

func _exit_tree() -> void:
	stop_all()

func bind(game) -> void:
	g = game
	storm_player.bus = BUSES[1]
	add_child(storm_player)
	rng.randomize()
	var cfg := ConfigFile.new()
	if not g.isolated and cfg.load(SETTINGS) == OK:
		for i in BUSES.size():
			var v = cfg.get_value("mix", BUSES[i], levels[i])
			if v is int:
				levels[i] = clampi(v,0,100)
	for i in BUSES.size():
		set_level(i,levels[i],false)
	for id in THEMES + AMBIENCE + MOTORS:
		var player := AudioStreamPlayer.new()
		var stream := load("res://audio/%s.ogg" % id) as AudioStreamOggVorbis
		stream.loop = true
		player.stream = stream
		player.bus = BUSES[0] if id in THEMES else BUSES[1] if id in AMBIENCE else BUSES[2]
		player.volume_db = -80
		add_child(player)
		loops[id] = player
	var names := CUES.duplicate()
	for material in MATERIALS:
		for prefix in ["step_", "lay_", "hit_", "break_"]:
			names.append(prefix + material)
	for id in names:
		cues[id] = load("res://audio/%s.wav" % id)
	# The view draws in screen space. Place the listener at the viewport centre.
	for i in 18:
		var voice := AudioStreamPlayer2D.new()
		voice.bus = BUSES[2]
		voice.max_distance = 470
		voice.panning_strength = 1.35
		add_child(voice)
		voices.append(voice)

func set_level(index: int, volume: int, persist := true) -> void:
	levels[index] = clampi(volume,0,100)
	var bus := AudioServer.get_bus_index(BUSES[index])
	AudioServer.set_bus_mute(bus, levels[index] == 0)
	AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(.001,levels[index]*.01)))
	if not persist or g.isolated:
		return
	var cfg := ConfigFile.new()
	for i in BUSES.size():
		cfg.set_value("mix", BUSES[i], levels[i])
	if cfg.save(SETTINGS) != OK:
		g.note(tr("SAVE_BAD_AUDIO"))

func play(id: String, at := Vector2.INF, gain := -6.0, pitch := 1.0) -> void:
	var delta := Vector2.ZERO
	if at.is_finite():
		delta = at - g.pilot.core()
	if delta.length_squared() >= 470*470:
		return
	var voice := voices[voice_index]
	voice_index = (voice_index + 1) % voices.size()
	voice.position = Vector2(640,360) + delta
	voice.stream = cues[id]
	voice.volume_db = gain
	voice.pitch_scale = pitch
	voice.play()

func terrain(kind: String, tile: int, pos: Vector2, gain := -7.0) -> void:
	var material := "rock"
	match tile:
		Planet.EARTH,Planet.SHELLSTONE: material = "soil"
		Planet.PACKED_ICE: material = "snow"
		Planet.SLAG: material = "metal"
		Planet.RUNESTONE: material = "glass"
		Planet.WOOD: material = "wood"
		Planet.ALLOY,Planet.COPPER,Planet.PAD,Planet.IRON,Planet.SILVER,Planet.COBALT,Planet.TITANIUM: material = "metal"
		Planet.GLASS,Planet.CRYSTAL,Planet.LAMP,Planet.EMBER,Planet.RIME: material = "glass"
	play(kind+"_"+material,pos,gain,rng.randf_range(.91,1.08))

func movement(launched: bool) -> void:
	var pilot = g.pilot
	if launched:
		play("bounce" if pilot.velocity.y < -400 else "jump",Vector2.INF,-11)
	if not pilot.is_on_floor():
		return
	footsteps += pilot.walked
	if not pilot.landing and footsteps < 32:
		return
	footsteps = 0
	var cell := Planet.cell(pilot.position+Vector2(0,2))
	var ground: int = g.planet.at(cell.x,cell.y)
	if ground == Planet.AIR:
		ground = g.planet.at(cell.x-pilot.facing,cell.y)
	terrain("step",ground,pilot.position,-5 if pilot.landing else -10)

func _mix(id: String, target: float, dt: float, speed: float) -> void:
	var player: AudioStreamPlayer = loops[id]
	if not player.playing:
		if target <= .0001:
			return
		player.volume_db = -80
		player.play()
	var amp := lerpf(db_to_linear(player.volume_db),target,1.0-exp(-speed*dt))
	if target <= .0001 and amp < .0003:
		player.stop()
	else:
		player.volume_db = linear_to_db(maxf(amp,.00001))

func tick(dt: float) -> void:
	var aboard: bool = g.cabin.inside and g.menu not in ["intro","flight"]
	_mix("windowlight",(.43 if g.focused else .05) if aboard else 0.0,dt,1.9)
	if aboard:
		for id in loops:
			if id!="windowlight":
				_mix(id,0,dt,4.0)
		storm_player.stop()
		flash = 0.0
		return
	if g.menu=="intro":
		var level := .5 if g.focused and not g.intro.paused else .065
		_mix("red_canopy",level,dt,2.5)
		_mix("leaves",level*smoothstep(34.5,41,g.intro.time),dt,2.5)
		for id in ["glass_orbit","polar","rain","sleet","depth","drill","jet","surf","blue_current"]:
			_mix(id,0,dt,8)
		return
	var world: Planet = g.planet
	var cell := Planet.cell(g.pilot.position)
	var depth := smoothstep(1,10,cell.y-world.surface[clampi(cell.x,0,Planet.W-1)])
	if world.ocean:
		depth = smoothstep(0,6,cell.y-Planet.WATER)
	var exposed := 1.0 - depth
	if world.roof(cell.x,cell.y-3) >= 0:
		exposed *= .22
	var weather: float = g.storm()
	var live: bool = g.menu == "" and g.respawn_time <= 0
	var mix := 1.0 if g.focused else .12
	var music := mix * (.13 if g.menu == "tune" else .48 if g.menu == "pause" else 1.0)
	var air := mix * exposed * (.35 if g.menu != "" else 1.0)
	for i in 2:
		var here := world.kind == i or (world.forge and i==1)
		_mix(THEMES[i], music*(.48-.29*depth) if here else 0.0,dt,1.3)
		var ambience: float = air*.38 if world.arcane and i==1 else air*(.29-.16*weather) if here else 0.0
		_mix(AMBIENCE[i],ambience,dt,2.0)
		_mix(AMBIENCE[i+2],air*weather*.58 if here else 0.0,dt,3.0)
	_mix("depth",mix*depth*.48,dt,1.8)
	_mix("surf",air*.51 if world.ocean else 0.0,dt,2.5)
	_mix("blue_current",music*(.45-.12*depth) if world.ocean or world.arcane else 0.0,dt,1.3)
	_mix("jet",.48 if live and g.pilot.thrust else 0.0,dt,21)
	_mix("drill",.35 if live and g.beam else 0.0,dt,28)
	flash = maxf(0,flash-dt*2.5)
	if live and weather > .93 and weather_cycle != g.storm_id():
		weather_cycle = g.storm_id()
		flash = 1
		storm_player.stream = cues["shard" if world.frost or world.arcane else "thunder"]
		storm_player.play()
	storm_player.volume_db = linear_to_db(maxf(.0001,air*.42))
