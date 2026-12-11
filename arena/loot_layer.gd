extends "res://arena/sprite_layer.gd"

func _draw() -> void:
	for key in board.LOOT:
		for item in board.items(key):
			var point: Array = item.position if item is Dictionary else item
			var pos: Vector2 = board.screen(board.cell(point))
			icon(key, pos, 0.68)
			if point.size() > 2 and point[2] > 1 and board.zoom >= 21:
				draw_string(ThemeDB.fallback_font, pos + Vector2(board.zoom * 0.16, board.zoom * 0.43),
					str(int(point[2])), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#fff1c8"))
