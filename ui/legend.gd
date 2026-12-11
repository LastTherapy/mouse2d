extends GridContainer

const CAPTIONS := {"coins": "Монеты", "cheese": "Сыр", "boots": "Сапоги", "belts": "Пояс",
	"armors": "Броня", "caps": "Кепка", "bags": "Мешок", "ball": "Шар",
	"hatch": "Люк", "teleport": "Телепорт", "exit": "Выход", "wall": "Стена"}

func populate(art: Dictionary) -> void:
	for key in CAPTIONS:
		var entry := HBoxContainer.new()
		entry.custom_minimum_size.x = 100
		add_child(entry)
		var texture := TextureRect.new()
		texture.texture = art[key]
		texture.custom_minimum_size = Vector2(18, 18)
		texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		entry.add_child(texture)
		var caption := Label.new()
		caption.text = CAPTIONS[key]
		caption.add_theme_font_size_override("font_size", 13)
		entry.add_child(caption)
