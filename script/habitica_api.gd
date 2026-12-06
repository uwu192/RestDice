extends Node

const SECRETS_PATH: String = "user://secrets.cfg"
const API_URL: String = "https://habitica.com/api/v3/user"
const USER_SUMMARY_URL: String = "https://habitica.com/api/v3/user?userFields=stats.gp,profile.name"
const GOLD_ONLY_URL: String = "https://habitica.com/api/v3/user?userFields=stats.gp"

var USER_ID: String = ""
var API_KEY: String = ""
var CLIENT_ID: String = ""
var API_HEADERS: PackedStringArray = PackedStringArray()

func _ready() -> void:
	load_api_credentials()

func load_api_credentials() -> bool:
	if not FileAccess.file_exists(SECRETS_PATH):
		push_error("Habitica API: Không tìm thấy file %s" % SECRETS_PATH)
		_clear_credentials()
		return false

	var config := ConfigFile.new()
	var err := config.load(SECRETS_PATH)
	if err != OK:
		push_error("Habitica API: Không thể đọc file secrets.cfg (Mã lỗi: %d)" % err)
		_clear_credentials()
		return false

	var uid := str(config.get_value("habitica", "user_id", "")).strip_edges()
	var key := str(config.get_value("habitica", "api_token", config.get_value("habitica", "api_key", ""))).strip_edges()

	if uid.is_empty() or key.is_empty() or uid == "None" or key == "None":
		push_error("Habitica API: User ID hoặc API Token trong secrets.cfg đang trống/không hợp lệ.")
		_clear_credentials()
		return false

	USER_ID = uid
	API_KEY = key
	CLIENT_ID = USER_ID + "-RestDiceApp"
	API_HEADERS = PackedStringArray([
		"x-api-user: " + USER_ID,
		"x-api-key: " + API_KEY,
		"x-client: " + CLIENT_ID,
		"Content-Type: application/json"
	])
	return true

func has_valid_credentials() -> bool:
	return not USER_ID.is_empty() and not API_KEY.is_empty()

func _clear_credentials() -> void:
	USER_ID = ""
	API_KEY = ""
	CLIENT_ID = ""
	API_HEADERS = PackedStringArray()

# Lấy đồng thời Tên tài khoản và Số vàng trong 1 request duy nhất lúc vào MainScreen
func get_user_summary() -> Dictionary:
	if not has_valid_credentials() and not load_api_credentials():
		return {"ok": false}

	var req_err: Error = $HTTPRequest.request(USER_SUMMARY_URL, API_HEADERS, HTTPClient.METHOD_GET)
	if req_err != OK:
		push_error("Habitica API: Không thể gửi GET user summary (Mã lỗi: %d)" % req_err)
		return {"ok": false}

	var response = await $HTTPRequest.request_completed
	if response[0] == HTTPRequest.RESULT_SUCCESS and response[1] == 200:
		var data_dict = JSON.parse_string(response[3].get_string_from_utf8())
		if typeof(data_dict) == TYPE_DICTIONARY and data_dict.has("data"):
			var user_data: Dictionary = data_dict["data"]
			var stats: Dictionary = user_data.get("stats", {})
			var profile: Dictionary = user_data.get("profile", {})
			return {
				"ok": true,
				"gold": float(stats.get("gp", 0.0)),
				"username": str(profile.get("name", "Người chơi"))
			}

	print("Mạng lỗi hoặc API sai, không thể đồng bộ hồ sơ Habitica (HTTP: %s)" % str(response[1]))
	return {"ok": false}

func get_gold() -> float:
	if not has_valid_credentials() and not load_api_credentials():
		return -1.0

	var req_err: Error = $HTTPRequest.request(GOLD_ONLY_URL, API_HEADERS, HTTPClient.METHOD_GET)
	if req_err != OK:
		push_error("Habitica API: Không thể gửi GET request (Mã lỗi: %d)" % req_err)
		return -1.0

	var response = await $HTTPRequest.request_completed
	if response[0] == HTTPRequest.RESULT_SUCCESS and response[1] == 200:
		var data_dict = JSON.parse_string(response[3].get_string_from_utf8())
		if typeof(data_dict) == TYPE_DICTIONARY and data_dict.has("data"):
			return float(data_dict["data"]["stats"]["gp"])

	print("Mạng lỗi hoặc API sai, không thể đồng bộ ví Habitica (HTTP: %s)" % str(response[1]))
	return -1.0

func put_gold(new_gold_amount: float) -> bool:
	if not has_valid_credentials() and not load_api_credentials():
		return false

	var data_to_habitica = JSON.stringify({"stats.gp": new_gold_amount})
	var req_err: Error = $HTTPRequest.request(API_URL, API_HEADERS, HTTPClient.METHOD_PUT, data_to_habitica)
	if req_err != OK:
		push_error("Habitica API: Không thể gửi PUT request (Mã lỗi: %d)" % req_err)
		return false

	var response = await $HTTPRequest.request_completed
	if response[0] == HTTPRequest.RESULT_SUCCESS and response[1] == 200:
		print("Habitica API: Updated")
		return true
	else:
		print("Habitica API: Error - ", response[1])
		return false
