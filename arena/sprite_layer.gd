extends Node2D

@onready var board = get_parent()

func icon(key: String, p: Vector2, factor: float, color := Color.WHITE) -> void:
	if board.art.has(key):
		var extent: Vector2 = Vector2.ONE * board.zoom * factor
		draw_texture_rect(board.art[key], Rect2(p - extent / 2, extent), false, color)
