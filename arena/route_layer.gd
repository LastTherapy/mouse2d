extends "res://arena/sprite_layer.gd"

func _draw() -> void:
	for mouse in board.items("mice"):
		var order: Dictionary = board.orders.get(mouse.id, {})
		var points := PackedVector2Array([board.screen(board.cell(mouse.position))])
		for step in order.get("path", []):
			points.append(board.screen(board.cell(step)))
		if points.size() > 1:
			var tint := Color("#ff9d90") if order.has("target") else Color("#ffda79")
			draw_polyline(points, tint, 2.5, true)
			draw_circle(points[-1], 4, tint)
