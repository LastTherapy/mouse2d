extends "res://arena/sprite_layer.gd"

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, board.size), Color("#0b131e"))
	var low: Vector2 = board.world(Vector2.ZERO).floor() - Vector2.ONE
	var high: Vector2 = board.world(board.size).ceil() + Vector2.ONE
	for y in range(int(low.y), int(high.y) + 1):
		for x in range(int(low.x), int(high.x) + 1):
			var p := Vector2(x, y)
			var pos: Vector2 = board.screen(p)
			if not board.terrain.has(p):
				if board.zoom >= 12:
					draw_circle(pos, 0.8, Color("#243347"))
				continue
			var rect: Rect2 = Rect2(pos - Vector2.ONE * board.zoom / 2, Vector2.ONE * (board.zoom - 0.6))
			if board.terrain[p]:
				icon("wall", pos, 1, Color.WHITE if board.visible_cells.has(p) else Color("#566579"))
			else:
				var tint := Color("#253e49") if absi(x + y) % 2 == 0 else Color("#213641")
				draw_rect(rect, tint if board.visible_cells.has(p) else Color("#17252f"))
	if board.exit_cell != null and board.terrain.has(board.exit_cell):
		icon("exit", board.screen(board.exit_cell), 0.98)
