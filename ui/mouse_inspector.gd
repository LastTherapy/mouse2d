extends Label

func show_mouse(mouse: Dictionary, selected: String) -> void:
	if mouse.is_empty():
		text = "Выберите мышь на карте" if selected.is_empty() else "Мышь вне текущего обзора"
		return
	var pocket: Dictionary = mouse.get("pocket", {})
	var gear: Dictionary = mouse.get("equipment", {})
	var equipment := PackedStringArray()
	for key in {"armor": "броня", "belt": "пояс", "boots": "сапоги", "cap": "кепка"}:
		if gear.get(key, false):
			equipment.append({"armor": "броня", "belt": "пояс", "boots": "сапоги", "cap": "кепка"}[key])
	var description := "%s\nКлетка %s · %d HP\nМонеты %d · сыр %d\nШагов %d · рывок через %d\nИммунитет %d ход.\n%s" % [
		mouse.id, str(Vector2i(mouse.position[0], mouse.position[1])), mouse.hp, pocket.get("coins", 0),
		pocket.get("cheese", 0), mouse.get("speed", 0), mouse.get("dashCooldown", 0),
		mouse.get("immunityTurns", 0), ", ".join(equipment)]
	text = description
