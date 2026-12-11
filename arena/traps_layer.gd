extends "res://arena/sprite_layer.gd"

func _draw() -> void:
	for event in board.items("trapEvents"):
		var pos: Vector2 = board.screen(board.cell(event.position))
		draw_arc(pos, board.zoom * 0.44, 0, TAU, 24, Color("#ffad7d"), 2, true)
		icon(event.type, pos, 0.78)
	for trap in board.items("traps"):
		var pos: Vector2 = board.screen(board.cell(trap.position))
		var tint := Color("#ffd2ad") if trap.active else Color("#6a7180")
		icon(trap.type, pos, 0.82, tint)
		var heading := Vector2.RIGHT.rotated(board.DIRECTIONS.get(trap.facing, 0.0))
		draw_line(pos + heading * board.zoom * 0.22, pos + heading * board.zoom * 0.44, tint, 2, true)
