extends Node2D

const Planet = preload("res://scripts/planet.gd")
var planet: Planet
var rows: Array[StaticBody2D] = []
var boxes := {}

func build(world: Planet) -> void:
	planet = world
	if not rows.is_empty():
		for y in Planet.H:
			refresh(y)
		return
	for y in Planet.H:
		var row := StaticBody2D.new()
		add_child(row)
		row.position.y = (y + .5) * Planet.T
		rows.append(row)
		refresh(y)

func refresh(y: int) -> void:
	# Merge adjacent solids so the pilot never catches on internal tile edges.
	var body := rows[y].get_rid()
	PhysicsServer2D.body_clear_shapes(body)
	var x := 0
	while x < Planet.W:
		if not planet.solid(x, y):
			x += 1
			continue
		var start := x
		while x < Planet.W and planet.solid(x, y):
			x += 1
		var span := x - start
		if not boxes.has(span):
			var box := RectangleShape2D.new()
			box.size = Vector2(span, 1) * Planet.T
			boxes[span] = box
		var at := Vector2((start + span / 2.0) * Planet.T, 0)
		PhysicsServer2D.body_add_shape(body, boxes[span].get_rid(), Transform2D(0, at))
