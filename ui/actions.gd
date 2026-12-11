extends VBoxContainer

signal action_requested(kind: String)

@onready var boost: CheckButton = $Primary/Boost
@onready var auto_send: CheckButton = $Primary/Auto
@onready var heal_amount: SpinBox = $Primary/HealAmount
@onready var feedback: Label = $Feedback

func _ready() -> void:
	for button in get_tree().get_nodes_in_group("command_action"):
		button.pressed.connect(func(): action_requested.emit(str(button.get_meta("action"))))

func update_controls(selected: int, can_heal: bool, live: bool, busy: bool,
		dirty: bool, count: int, recall: bool, respawn: bool, own: int) -> void:
	for button in get_tree().get_nodes_in_group("command_action"):
		var action: String = button.get_meta("action")
		match action:
			"all": button.disabled = own == 0
			"submit": button.disabled = busy or not live or not dirty
			"recall":
				button.disabled = busy or not live or own == 0 or own > 3
				button.set_pressed_no_signal(recall)
			"respawn":
				button.disabled = busy or not live
				button.set_pressed_no_signal(respawn)
			"heal": button.disabled = busy or recall or not can_heal
			_: button.disabled = busy or recall or selected == 0
	$Primary/Selection.text = "Выбрано %d · команд %d" % [selected, count]

func notice(message: String) -> void:
	feedback.text = message
