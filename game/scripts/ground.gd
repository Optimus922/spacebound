extends Node2D

const Planet = preload("res://scripts/planet.gd")
var planet: Planet
var rows: Array[StaticBody2D] = []
var boxes := {}
var window := Rect2i()

func build(world: Planet, position_px: Vector2) -> void:
	planet = world
	if rows.is_empty():
		for y in Planet.H:
			var row := StaticBody2D.new()
			add_child(row)
			row.position.y = (y + .5) * Planet.T
			rows.append(row)
	follow(position_px,true)

func follow(position_px: Vector2, force := false) -> void:
	var tile := Planet.cell(position_px)
	if not force and window.has_point(tile):
		var offset := (tile-window.get_center()).abs()
		if offset.x<16 and offset.y<12:
			return
	for y in range(maxi(0,window.position.y),mini(window.end.y,Planet.H)):
		PhysicsServer2D.body_clear_shapes(rows[y].get_rid())
	window = Rect2i(tile-Vector2i(64,52),Vector2i(129,105))
	for y in range(maxi(0,window.position.y),mini(window.end.y,planet.rows)):
		refresh(y)

func refresh(y: int) -> void:
	# Merge adjacent solids so the pilot never catches on internal tile edges.
	var body := rows[y].get_rid()
	PhysicsServer2D.body_clear_shapes(body)
	var x := maxi(0,window.position.x)
	var limit := mini(planet.cols,window.end.x)
	var cells := planet.cells
	var solids := Planet.solid_ids
	var row := y*planet.cols
	while x < limit:
		if not solids[cells[row+x]]:
			x += 1
			continue
		var start := x
		while x < limit and solids[cells[row+x]]:
			x += 1
		var span := x - start
		if not boxes.has(span):
			var box := RectangleShape2D.new()
			box.size = Vector2(span, 1) * Planet.T
			boxes[span] = box
		var at := Vector2((start + span / 2.0) * Planet.T, 0)
		PhysicsServer2D.body_add_shape(body, boxes[span].get_rid(), Transform2D(0, at))
