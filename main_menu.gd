extends Control

const SECRETS_PATH: String = "user://secrets.cfg"
# Đổi đường dẫn này khớp với file MainScreen thực tế trong dự án của bạn
const MAIN_SCREEN_SCENE: String = "res://scenes/main_screen.tscn"

@onready var start_button: Button = $MenuContainer/StartButton
@onready var edit_api_button: Button = $MenuContainer/EditAPIButton

@onready var api_popup_overlay: ColorRect = $ApiPopupOverlay
@onready var user_id_input: LineEdit = $ApiPopupOverlay/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/UserIdInput
@onready var api_token_input: LineEdit = $ApiPopupOverlay/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ApiTokenInput
@onready var error_label: Label = $ApiPopupOverlay/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ErrorLabel
@onready var save_button: Button = $ApiPopupOverlay/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/SaveButton

func _ready() -> void:
	error_label.hide()
	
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
	
	# Nạp sẵn User ID cũ (nếu có) khi người dùng bấm nút "Đổi API Habitica"
	var config := ConfigFile.new()
	if config.load(SECRETS_PATH) == OK:
		user_id_input.text = str(config.get_value("habitica", "user_id", ""))
		api_token_input.text = str(config.get_value("habitica", "api_token", ""))
		
	api_popup_overlay.show()
	user_id_input.grab_focus()

func _on_save_pressed() -> void:
	var uid := user_id_input.text.strip_edges()
	var token := api_token_input.text.strip_edges()
	
	if uid.is_empty() or token.is_empty():
		error_label.text = "Vui lòng nhập đầy đủ cả User ID và API Token!"
		error_label.show()
		return
		
	var config := ConfigFile.new()
	config.set_value("habitica", "user_id", uid)
	config.set_value("habitica", "api_token", token)
	
	var err := config.save(SECRETS_PATH)
	if err != OK:
		error_label.text = "Không thể lưu file cấu hình (Mã lỗi: %d)." % err
		error_label.show()
		return
		
	error_label.hide()
	api_popup_overlay.hide()

func _on_edit_api_pressed() -> void:
	_open_api_popup()

func _on_start_pressed() -> void:
	# Chốt chặn an toàn lần cuối trước khi chuyển sang MainScreen
	if not _has_valid_secrets():
		_open_api_popup()
		return
		
	get_tree().change_scene_to_file(MAIN_SCREEN_SCENE)
