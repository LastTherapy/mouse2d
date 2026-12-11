extends Node

const Routes = preload("res://arena/routes.gd")
const GEAR := ["boots", "belt", "armor", "cap"]

@onready var board = %Board
@onready var client = $"../ArenaClient"
@onready var bar = %Actions

var orders: Dictionary = {}
var round_id := ""
var turn := -1
var live := false
var busy := false
var dirty := false
var recall := false
var respawn := false

func _ready() -> void:
	board.destination_requested.connect(destination)
	board.selection_changed.connect(refresh)
	client.order_finished.connect(finished)
	bar.action_requested.connect(action)
	refresh()

func reset() -> void:
	live = false
	busy = false
	round_id = ""
	turn = -1
	clear_orders()
	bar.notice("Подключитесь к арене для отправки")

func update_turn(data: Dictionary, from_server: bool) -> void:
	var changed: bool = round_id != data.roundId or turn != int(data.turnNo)
	if from_server and not live:
		bar.notice("Выберите мышь на карте")
	live = from_server
	round_id = data.roundId
	turn = int(data.turnNo)
	if changed:
		var expired := dirty and not busy and not orders.is_empty()
		clear_orders()
		if expired:
			bar.notice("Ход сменился до отправки")
	refresh()

func clear_orders() -> void:
	orders.clear()
	dirty = false
	recall = false
	respawn = false
	refresh()

func selected_mice() -> Array:
	return board.items("mice").filter(func(mouse): return mouse.id in board.selected_ids)

func can_heal(mouse: Dictionary) -> bool:
	return mouse.hp < 100 and mouse.get("pocket", {}).get("cheese", 0) > 0

func refresh() -> void:
	board.orders = orders
	board.redraw_layers()
	var selected := selected_mice()
	bar.update_controls(selected.size(), selected.any(can_heal), live, busy, dirty,
		orders.size(), recall, respawn, board.items("mice").size())

func set_order(id: String, order: Dictionary) -> void:
	var equip = orders.get(id, {}).get("equip")
	order.id = id
	if equip != null:
		order.equip = equip
	orders[id] = order

func destination(position: Vector2) -> void:
	if busy or recall:
		return
	var selected := selected_mice()
	if selected.is_empty():
		bar.notice("Выберите своих мышей на карте")
		return
	var target: Dictionary = board.at("enemy", position)
	var reserved := {}
	for mouse in board.items("mice"):
		var path: Array = orders.get(mouse.id, {}).get("path", [])
		if mouse.id not in board.selected_ids:
			reserved[board.cell(path.back() if not path.is_empty() else mouse.position)] = true
	for enemy in board.items("enemy"):
		reserved[board.cell(enemy.position)] = true
	var drafted := 0
	for mouse in selected:
		var origin: Vector2 = board.cell(mouse.position)
		var speed := int(mouse.get("speed", 5))
		if target.is_empty():
			if origin == position:
				continue
			var path := Routes.toward(Routes.reachable(origin, speed, board.terrain), position, reserved)
			if not path.is_empty():
				reserved[board.cell(path.back())] = true
				set_order(mouse.id, {"path": path})
				drafted += 1
		else:
			var spot: Vector2 = position - Routes.STEPS.get(mouse.facing, Vector2.ZERO)
			var boost: bool = bar.boost.button_pressed
			if mouse.get("dashCooldown", 0) > 0 or mouse.id not in target.get("seenBy", []) or (
				boost and mouse.get("pocket", {}).get("cheese", 0) < 1) or reserved.has(spot):
				continue
			var terrain: Dictionary = board.terrain.duplicate()
			terrain[position] = true
			var paths := Routes.reachable(origin, speed + 3 + (3 if boost else 0), terrain)
			if paths.has(spot):
				set_order(mouse.id, {"path": paths[spot] + [[int(position.x), int(position.y)]],
					"target": target.id, "boost": boost})
				reserved[spot] = true
				drafted += 1
	if drafted:
		changed_order()
	else:
		bar.notice("Нет доступного маршрута" if target.is_empty() else "Рывок недоступен для выбранных мышей")

func action(kind: String) -> void:
	match kind:
		"all":
			board.select_all()
		"submit":
			submit()
		"recall":
			recall = not recall
			changed_order(false)
		"respawn":
			respawn = not respawn
			changed_order(false)
		_:
			for mouse in selected_mice():
				if kind == "heal" and can_heal(mouse):
					set_order(mouse.id, {"heal": mini(int(bar.heal_amount.value), int(mouse.pocket.cheese))})
				elif kind in Routes.STEPS:
					set_order(mouse.id, {"facing": kind})
				elif kind == "wait":
					set_order(mouse.id, {})
				elif kind in GEAR:
					var order: Dictionary = orders.get(mouse.id, {"id": mouse.id})
					var equipment: Array = order.get("equip", [])
					if kind in equipment:
						equipment.erase(kind)
					else:
						equipment.append(kind)
					order.equip = equipment
					orders[mouse.id] = order
			changed_order(kind not in GEAR)

func changed_order(auto := true) -> void:
	dirty = true
	refresh()
	bar.notice("Команды подготовлены" if live else "Демо · предпросмотр команд")
	if auto and live and bar.auto_send.button_pressed:
		submit()

func submit() -> void:
	if not live or busy or not dirty:
		return
	var payload := {"roundId": round_id, "turnNo": turn, "mice": orders.values(),
		"recall": recall, "changeRespawn": respawn}
	busy = client.submit(payload)
	bar.notice("Отправка…" if busy else "Не удалось отправить команды")
	refresh()

func finished(accepted: bool, message: String) -> void:
	busy = false
	if accepted:
		dirty = false
	bar.notice(message)
	refresh()
