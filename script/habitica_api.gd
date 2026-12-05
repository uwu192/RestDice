extends Node

const SECRETS_PATH: String = "res://secrets.cfg"
const API_URL: String = "https://habitica.com/api/v3/user"

var USER_ID: String = "None"
var API_KEY: String = "None"
var CLIENT_ID: String = USER_ID + "-RestDiceApp"
var API_HEADERS: PackedStringArray = [
	"x-api-user: " + USER_ID,
	"x-api-key: " + API_KEY,
	"x-client: " + CLIENT_ID,
	"Content-Type: application/json"
]



func _init() -> void:
	_read_api_from_folder()

func _read_api_from_folder() -> void:
	var config := ConfigFile.new()
	var path: String = SECRETS_PATH
	if not OS.has_feature("editor"):
		var external_path := OS.get_executable_path().get_base_dir().path_join("secrets.cfg")
		if FileAccess.file_exists(external_path):
			path = external_path

	var err := config.load(path)
	if err != OK:
		push_error("Habitica API: Không thể đọc file secrets.cfg (Mã lỗi: %d)" % err)
		return

	USER_ID = str(config.get_value("habitica", "user_id", "None"))
	API_KEY = str(config.get_value("habitica", "api_token", config.get_value("habitica", "api_key", "None")))
	CLIENT_ID = USER_ID + "-RestDiceApp"
	API_HEADERS = [
		"x-api-user: " + USER_ID,
		"x-api-key: " + API_KEY,
		"x-client: " + CLIENT_ID,
		"Content-Type: application/json"
	]

func get_gold() -> float:
	$HTTPRequest.request(API_URL, API_HEADERS, HTTPClient.METHOD_GET)
	
	var response = await $HTTPRequest.request_completed
	if response[1] == 200:
		var data_dict = JSON.parse_string(response[3].get_string_from_utf8())
		if typeof(data_dict) == TYPE_DICTIONARY:
			return data_dict["data"]["stats"]["gp"]
	print("Mạng lỗi, không thể đồng bộ ví Habitica #45")
	return -1.0
	
func put_gold(new_gold_amount) -> bool:
	var data_to_habitica = JSON.stringify({"stats.gp": new_gold_amount})
	$HTTPRequest.request(API_URL, API_HEADERS, HTTPClient.METHOD_PUT, data_to_habitica)
	
	var response = await  $HTTPRequest.request_completed
	
	if response[1] == 200:
		print("Habitica API: Updated")
		return true
	else:
		print("Habitica API: Error - ", response[1])
		return false
