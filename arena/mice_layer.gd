extends "res://arena/sprite_layer.gd"

func _draw() -> void:
	for mouse in board.items("enemy"):
		draw_mouse(mouse, Color("#ff8b89"))
	for mouse in board.items("mice"):
		draw_mouse(mouse, Color("#79efc6"))

func draw_mouse(mouse: Dictionary, tint: Color) -> void:
	var pos: Vector2 = board.screen(board.cell(mouse.position))
	var radius: float = board.zoom * 0.43
	draw_circle(pos, radius, Color("#12212b"))
	draw_arc(pos, radius, 0, TAU, 24, tint, 1, true)
	if mouse.id in board.selected_ids or mouse.id == board.selected:
		draw_circle(pos, radius + 4, Color(1.0, 0.84, 0.48, 0.25))
		draw_arc(pos, radius + 4, 0, TAU, 32, Color("#ffda79"), 3, true)
	if mouse.get("immunityTurns", 0) > 0:
		draw_arc(pos, radius + 2, 0, TAU, 24, Color("#9fc9fc"), 1, true)
	draw_set_transform(pos, board.DIRECTIONS.get(mouse.facing, 0.0))
	icon("mouse", Vector2.ZERO, 0.94)
	draw_set_transform(Vector2.ZERO)
	var bar: Rect2 = Rect2(pos + Vector2(-radius, radius - 1), Vector2(radius * 2, 3))
	draw_rect(bar, Color("#111c26"))
	bar.size.x *= clampf(float(mouse.hp) / 100, 0, 1)
	draw_rect(bar, tint)
