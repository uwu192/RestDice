extends Control

const REWARD_COSTS: Dictionary = {
	"1": 3,
	"2": 10,
	"3": 30
}

var roll: Dictionary = {
	"1": 0,
	"2": 0,
	"3": 0
}
var gold
var roll_type
const DICE_OVERLAY_SCENE = preload("res://dice_overlay.tscn")

func _ready() -> void:
	gold = await $HabiticaAPI.get_gold()
	$SaveManager.load_roll_data # Lấy dữ liệu từ ổ cứng lên trước
	_update_ui() # Cập nhật màn hình lần đầu


func _buy(type: String, current_button: Button) -> void:
	var cost = REWARD_COSTS[type]
	roll_type = type
	current_button.text = "Đang kiểm tra ví..."
	_turn_off_all_buttons(true)
	
	var temp_gold = await $HabiticaAPI.get_gold()
	# Luôn check lại tiền thực tế trên server trước khi mua để chống gian lận
	
	if temp_gold == -1.0:
		print("Connection Error")
		_turn_off_all_buttons(false)
	
	gold = temp_gold
	
	if gold < cost:
		current_button.text = "Nghèo quá!"
		_turn_off_all_buttons(false) 
		return 
		
	current_button.text = "Đang giao dịch..."
	
	var is_success = await $HabiticaAPI.put_gold(gold - cost)
	
	if is_success:
		current_button.text = "Chốt đơn!"
		gold -= cost
		roll[type] += 1
		$SaveManager.save_roll_data(roll)
	else:
		print("Error-------------------------------------------------")

	_turn_off_all_buttons(false) 
	_update_ui()

func _update_ui() -> void:
	$Label.text = "Hiện đang có " + str(roll) + " lượt roll"
	$Label2.text = "Hiện đang có " + str(int(gold)) + " vàng"

func _turn_off_all_buttons(status: bool) -> void:
	$Reward1.disabled = status
	$Reward2.disabled = status
	$Reward3.disabled = status


func _on_reward_1_pressed() -> void:
	_buy("1", $Reward1)

func _on_reward_2_pressed() -> void:
	_buy("2", $Reward2)

func _on_reward_3_pressed() -> void:
	_buy("3", $Reward3)



func _on_screen_roll_pressed() -> void:
	var dice_instance = DICE_OVERLAY_SCENE.instantiate()
	dice_instance.set_anchors_preset(PRESET_FULL_RECT)
	add_child(dice_instance)
