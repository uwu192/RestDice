extends Control

const USERID = "None"
const APIKEY = "None"
const CILENTID = USERID + "-RestDiceApp"
var headerAPI = ["x-api-user: " + USERID,
				"x-api-key: " + APIKEY,
				"x-client: " + CILENTID,
				"Content-Type: application/json"]
var roll = 1
var task_id = ""
var reward_one_cost = 3
var reward_two_cost = 10
var reward_three_cost = 30
var gold = 0
var data_from_habitica:PackedByteArray
var data_to_habitica;
var url = "https://habitica.com/api/v3/user"

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	$Label.text = "Hiện đang có " + str(roll) + " lượt roll"
	
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _return_gold_left(body:PackedByteArray):
	var data = body.get_string_from_utf8()
	data = JSON.parse_string(data)
	if data != null:
		return data["data"]["stats"]["gp"]
	else:
		print("Lỗi, không thể kiểm tra dữ liệu lấy về #35")

func _update_gold_left():
	$HTTPRequest.request(url, headerAPI, HTTPClient.METHOD_GET)
	#API -> [0]: result, [1]: response_code, [2]: header, [3]: body
	var data_from_habitica = await $HTTPRequest.request_completed
	gold = _return_gold_left(data_from_habitica[3])

func _can_buy(cost:int):
	if gold >= cost:
		return true
	return false
	
func _buy_reward(cost:int):
	gold = gold - cost
	data_to_habitica = {"stats.gp": gold}
	data_to_habitica = JSON.stringify(data_to_habitica)
	$HTTPRequest.request(url,headerAPI,HTTPClient.METHOD_PUT,data_to_habitica)
	print("đã mua")
	
func _on_reward_1_pressed() -> void:
	$Reward1.text = "Đang mua, đợi xí"
	$Reward1.disabled = true
	await _update_gold_left()
	if (_can_buy(reward_one_cost)):
		_buy_reward(reward_one_cost)
		print(gold)
		$Reward1.text = "Mua thành công"
		await $HTTPRequest.request_completed
		$Reward1.disabled = false
	else:
		$Reward1.text = "Không đủ tiền"	
