extends Control

@onready var commands = $CommandController
@onready var client = $ArenaClient
@onready var board = %Board
@onready var events = %Events
@onready var arena_notice: Label = %ArenaNotice
@onready var status: Label = %Status
@onready var heading: Label = %Round
@onready var countdown: Label = %Countdown
@onready var url: LineEdit = %URL
@onready var team: LineEdit = %Team
@onready var token: LineEdit = %Token

var deadline := 0

func _ready() -> void:
	client.connecting.connect(start_connection)
	client.status_changed.connect(show_status)
	client.snapshot_received.connect(show_live_turn)
	client.exit_received.connect(board.set_exit)
	board.inspected.connect(%MouseInspector.show_mouse)
	%Legend.populate(board.art)
	%Fit.pressed.connect(board.fit)
	%Connect.pressed.connect(connect_live)
	%Demo.pressed.connect(show_demo)
	for field in [url, team, token]:
		field.text_submitted.connect(func(_value: String): connect_live())
	call_deferred("start")

func start() -> void:
	if OS.has_feature("web"):
		var location = JavaScriptBridge.get_interface("window").location
		var route := str(location.pathname).get_slice("/", 1)
		if route in ["mouse", "simulator"]:
			url.text = str(location.origin) + "/" + route
			url.hide()
			token.hide()
			if route == "mouse":
				team.hide()
			connect_live()
			return
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--arena="):
			url.text = argument.trim_prefix("--arena=")
			connect_live()
			return
	show_demo()

func connect_live() -> void:
	client.connect_to(url.text, team.text, token.text)

func start_connection() -> void:
	arena_notice.text = "Запрашиваю арену…"
	arena_notice.show()
	commands.reset()
	deadline = 0
	board.accept({}, true)
	heading.text = "Подключение"
	events.clear()

func show_status(message: String) -> void:
	status.text = message
	if arena_notice.visible:
		arena_notice.text = message
	deadline = 0
	if DisplayServer.get_name() == "headless":
		print(message)

func show_live_turn(data: Dictionary, new_round: bool) -> void:
	display_snapshot(data, new_round)
	commands.update_turn(data, true)
	var remaining := float(data.get("nextTurnIn", 0))
	deadline = Time.get_ticks_msec() + int(remaining * 1000) if remaining > 0 else 0
	status.text = "Обзор команды · %d своих · %d противников" % [board.items("mice").size(), board.items("enemy").size()]
	if DisplayServer.get_name() == "headless" and new_round:
		print(heading.text, " · ", status.text)

func display_snapshot(data: Dictionary, reset: bool) -> void:
	arena_notice.hide()
	board.accept(data, reset or board.terrain.is_empty())
	heading.text = "Раунд %s  /  Ход %d" % [data.roundId, data.turnNo]
	events.show_turn(data)

func _process(_delta: float) -> void:
	var seconds := (deadline - Time.get_ticks_msec()) / 1000.0
	countdown.text = "Ход через %.1f с" % maxf(seconds, 0) if deadline > 0 else ""

func show_demo() -> void:
	client.stop_polling()
	commands.reset()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://demo.json"))
	display_snapshot(data, true)
	board.set_exit(Vector2(12, 8))
	commands.update_turn(data, false)
	show_status("Демо · сохранённый пример арены")
