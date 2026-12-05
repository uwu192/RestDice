extends Control

const SECRETS_PATH: String = "user://secrets.cfg"
# Đổi đường dẫn này khớp với file MainScreen thực tế trong dự án của bạn
const MAIN_SCREEN_SCENE: String = "res://scenes/main_screen.tscn"
# Chỉ yêu cầu trường profile.name để gói tin trả về nhẹ và phản hồi nhanh nhất
const HABITICA_VERIFY_URL: String = "https://habitica.com/api/v3/user?userFields=profile.name"

@onready var start_button: Button = $MenuContainer/StartButton
@onready var edit_api_button: Button = $MenuContainer/EditAPIButton

@onready var api_popup_overlay: ColorRect = $ApiPopupOverlay
@onready var user_id_input: LineEdit = $ApiPopupOverlay/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/UserIdInput
@onready var api_token_input: LineEdit = $ApiPopupOverlay/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ApiTokenInput
@onready var error_label: Label = $ApiPopupOverlay/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ErrorLabel
@onready var save_button: Button = $ApiPopupOverlay/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/SaveButton

var http_request: HTTPRequest
var is_verifying: bool = false
var pending_uid: String = ""
var pending_token: String = ""

func _ready() -> void:
	error_label.hide()
	
	# Tự tạo node HTTPRequest bằng code để tránh phải chỉnh lại cây Scene
	http_request = HTTPRequest.new()
	http_request.timeout = 10.0
	add_child(http_request)
	http_request.request_completed.connect(_on_verify_request_completed)
	
	start_button.pressed.connect(_on_start_pressed)
	edit_api_button.pressed.connect(_on_edit_api_pressed)
	save_button.pressed.connect(_on_save_pressed)
	
	# Kiểm tra ngay khi mở app: thiếu file hoặc thiếu khóa -> bật popup ép nhập
	if _has_valid_secrets():
		api_popup_overlay.hide()
	else:
		_open_api_popup()

func _has_valid_secrets() -> bool:
	if not FileAccess.file_exists(SECRETS_PATH):
		return false
		
	var config := ConfigFile.new()
	if config.load(SECRETS_PATH) != OK:
		return false
		
	var saved_uid: String = str(config.get_value("habitica", "user_id", "")).strip_edges()
	var saved_token: String = str(config.get_value("habitica", "api_token", "")).strip_edges()
	return not saved_uid.is_empty() and not saved_token.is_empty()

func _open_api_popup() -> void:
	error_label.hide()
	_set_verifying_state(false)
	
	# Nạp sẵn User ID cũ (nếu có) khi người dùng bấm nút "Đổi API Habitica"
	var config := ConfigFile.new()
	if config.load(SECRETS_PATH) == OK:
		user_id_input.text = str(config.get_value("habitica", "user_id", ""))
		api_token_input.text = str(config.get_value("habitica", "api_token", ""))
		
	api_popup_overlay.show()
	user_id_input.grab_focus()

func _on_save_pressed() -> void:
	if is_verifying:
		return
		
	var uid := user_id_input.text.strip_edges()
	var token := api_token_input.text.strip_edges()
	
	if uid.is_empty() or token.is_empty():
		_show_error("Vui lòng nhập đầy đủ cả User ID và API Token!")
		return
		
	pending_uid = uid
	pending_token = token
	error_label.hide()
	_set_verifying_state(true)
	
	var headers := PackedStringArray([
		"x-api-user: " + pending_uid,
		"x-api-key: " + pending_token,
		"x-client: " + pending_uid + "-RestDice"
	])
	
	var req_err := http_request.request(HABITICA_VERIFY_URL, headers, HTTPClient.METHOD_GET)
	if req_err != OK:
		_set_verifying_state(false)
		_show_error("Không thể gửi yêu cầu kiểm tra (Mã lỗi: %d)." % req_err)

func _on_verify_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_set_verifying_state(false)
	
	if result != HTTPRequest.RESULT_SUCCESS:
		if result == HTTPRequest.RESULT_TIMEOUT:
			_show_error("Hết thời gian kết nối. Hãy kiểm tra lại mạng và thử lại!")
		else:
			_show_error("Lỗi kết nối tới Habitica (Mã mạng: %d)." % result)
		return
		
	if response_code == 200:
		var parsed = JSON.parse_string(body.get_string_from_utf8())
		if parsed is Dictionary and parsed.get("success", false) == true:
			_save_secrets_and_close()
		else:
			_show_error("Phản hồi từ Habitica không hợp lệ. Vui lòng thử lại.")
	elif response_code == 401:
		_show_error("User ID hoặc API Token không đúng. Hãy kiểm tra lại!")
	elif response_code == 429:
		_show_error("Bạn thử quá nhiều lần. Đợi vài giây rồi bấm lại nhé.")
	else:
		_show_error("Lỗi từ máy chủ Habitica (HTTP %d)." % response_code)

func _save_secrets_and_close() -> void:
	var config := ConfigFile.new()
	config.set_value("habitica", "user_id", pending_uid)
	config.set_value("habitica", "api_token", pending_token)
	
	var err := config.save(SECRETS_PATH)
	if err != OK:
		_show_error("Xác thực thành công nhưng không thể lưu file (Mã lỗi: %d)." % err)
		return
		
	error_label.hide()
	api_popup_overlay.hide()

func _set_verifying_state(verifying: bool) -> void:
	is_verifying = verifying
	save_button.disabled = verifying
	user_id_input.editable = not verifying
	api_token_input.editable = not verifying
	save_button.text = "Đang kiểm tra..." if verifying else "Lưu cấu hình"

func _show_error(message: String) -> void:
	error_label.text = message
	error_label.show()

func _on_edit_api_pressed() -> void:
	_open_api_popup()

func _on_start_pressed() -> void:
	# Chốt chặn an toàn lần cuối trước khi chuyển sang MainScreen
	if not _has_valid_secrets():
		_open_api_popup()
		return
		
	get_tree().change_scene_to_file(MAIN_SCREEN_SCENE)
