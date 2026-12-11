extends RichTextLabel

func show_turn(data: Dictionary) -> void:
	clear()
	for move in items(data, "moves"):
		add_text("%s · %s · %d/%d\n%s\n" % [move.get("mouseId", ""), move.get("action", ""),
			move.get("steps", 0), move.get("requested", 0), move.get("reason", "")])
	var trap_names := {"hatch": "Люк", "ball": "Шар", "teleport": "Телепорт"}
	for event in items(data, "trapEvents"):
		add_text("%s · %s\n" % [trap_names.get(event.type, event.type), event.mouseId])
	if items(data, "moves").is_empty() and items(data, "trapEvents").is_empty():
		add_text("Нет событий")

func items(data: Dictionary, key: String) -> Array:
	var value = data.get(key)
	return value if value is Array else []
