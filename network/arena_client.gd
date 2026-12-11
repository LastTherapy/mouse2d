extends Node

signal order_finished(accepted: bool, message: String)
signal connecting
signal status_changed(message: String)
signal snapshot_received(data: Dictionary, new_round: bool)
signal exit_received(position: Vector2)

@onready var request: HTTPRequest = $ArenaRequest
@onready var moves: HTTPRequest = $MoveRequest
@onready var metadata: HTTPRequest = $MetadataRequest
@onready var timer: Timer = $PollTimer

var endpoint := ""
var headers := PackedStringArray()
var simulator := false
var round_id := ""
var exit_known := false

func _ready() -> void:
	request.request_completed.connect(receive)
	moves.request_completed.connect(receive_order)
	metadata.request_completed.connect(receive_metadata)
	timer.timeout.connect(poll)

func stop_polling() -> void:
	timer.stop()
	request.cancel_request()
	metadata.cancel_request()
	moves.cancel_request()

func connect_to(address: String, team: String, token: String) -> void:
	var base := address.strip_edges().rstrip("/")
	if not (base.begins_with("http://") or base.begins_with("https://")):
		status_changed.emit("Введите URL с http:// или https://")
		return
	stop_polling()
	endpoint = base if base.ends_with("/api/arena") else base + "/api/arena"
	headers.clear()
	if not token.strip_edges().is_empty():
		headers.append("X-Auth-Token: " + token.strip_edges())
	if not team.strip_edges().is_empty():
		headers.append("X-Team-ID: " + team.strip_edges())
	var host := base.get_slice("/", 2).get_slice(":", 0)
	simulator = host in ["localhost", "127.0.0.1"] or not team.strip_edges().is_empty() or "/teams/" in base
	round_id = ""
	exit_known = false
	connecting.emit()
	status_changed.emit("Запрашиваю арену…")
	poll()

func poll() -> void:
	if request.request(endpoint, headers) != OK:
		status_changed.emit("Не удалось отправить запрос")
		timer.start(2.0)

func receive(result: int, code: int, _response_headers: PackedStringArray, body: PackedByteArray) -> void:
	if code == 401 or code == 403:
		status_changed.emit("Доступ к API отклонён (HTTP %d)" % code)
		return
	var data = JSON.parse_string(body.get_string_from_utf8()) if not body.is_empty() else null
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or not data is Dictionary or not data.has("roundId") or not data.has("turnNo"):
		var message := "Ошибка соединения (%d)" % result if code == 0 else "Ошибка ответа HTTP %d" % code
		if data is Dictionary and str(data.get("errCode", "")) == "23":
			message = "На игровом сервере сейчас нет активного раунда"
		status_changed.emit(message)
		timer.start(2.0)
		return
	var new_round: bool = data.roundId != round_id
	if new_round:
		round_id = data.roundId
		exit_known = false
	snapshot_received.emit(data, new_round)
	if simulator and not exit_known and metadata.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
		metadata.request(endpoint.trim_suffix("/api/arena") + "/sim/state", headers)
	timer.start(0.7)

func receive_metadata(result: int, code: int, _response_headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		simulator = false
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if data is Dictionary and data.get("roundId") == round_id and data.get("exit") is Array:
		exit_known = true
		exit_received.emit(Vector2(data.exit[0], data.exit[1]))


func submit(payload: Dictionary) -> bool:
	var move_headers := headers.duplicate()
	move_headers.append("Content-Type: application/json")
	return moves.request(endpoint.trim_suffix("/api/arena") + "/api/move", move_headers,
		HTTPClient.METHOD_POST, JSON.stringify(payload)) == OK

func receive_order(result: int, code: int, _response_headers: PackedStringArray, body: PackedByteArray) -> void:
	var data = JSON.parse_string(body.get_string_from_utf8()) if not body.is_empty() else null
	var public_code = data.get("code", 0) if data is Dictionary else 0
	var successful_code := false
	match typeof(public_code):
		TYPE_INT, TYPE_FLOAT:
			successful_code = public_code == 0
		TYPE_STRING:
			successful_code = public_code == "0"
	var accepted: bool = result == HTTPRequest.RESULT_SUCCESS and code == 200 and successful_code
	var message := "Команды приняты"
	if not accepted:
		var errors = data.get("errors", []) if data is Dictionary else []
		message = "Команда отклонена · HTTP %d" % code if code else "Ответ на отправку не получен"
		if errors is Array and not errors.is_empty():
			message += " · " + str(errors[0])
	order_finished.emit(accepted, message)
