extends  Node
const USER_ID: String = "None"
const API_KEY: String = "None"
const CLIENT_ID: String = USER_ID + "-RestDiceApp"
const API_HEADERS: PackedStringArray = [
	"x-api-user: " + USER_ID,
	"x-api-key: " + API_KEY,
	"x-client: " + CLIENT_ID,
	"Content-Type: application/json"
]
const API_URL: String = "https://habitica.com/api/v3/user"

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
