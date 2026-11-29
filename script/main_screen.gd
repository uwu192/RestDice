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
var gold: float = 0.0
var roll_type: String = ""

const DICE_OVERLAY_SCENE = preload("res://dice_overlay.tscn")

# Trỏ tới Bảng chọn Xúc xắc (Bạn cần tạo một Panel chứa các nút chọn trong Scene)
@onready var roll_selection_panel = $RollSelectionPanel

func _ready() -> void:
	# Ẩn bảng chọn khi mới vào game
	if roll_selection_panel:
		roll_selection_panel.hide()
		
	gold = await $HabiticaAPI.get_gold()
	$SaveManager.load_roll_data() # Đã thêm dấu () để gọi hàm
	_update_ui()


func _buy(type: String, current_button: Button) -> void:
	var cost = REWARD_COSTS[type]
	roll_type = type
	current_button.text = "Đang kiểm tra ví..."
	_turn_off_all_buttons(true)
	
	var temp_gold = await $HabiticaAPI.get_gold()
	
	if temp_gold == -1.0:
		print("Connection Error")
		_turn_off_all_buttons(false)
		return
	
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

# ==========================================
# LOGIC CHỌN VÀ NÉM XÚC XẮC
# ==========================================

# Khi bấm nút Roll ngoài màn hình chính -> Mở bảng chọn lên
func _on_screen_roll_pressed() -> void:
	$PanelSelection.visible = not $PanelSelection.visible

# (Nhớ connect các nút trong bảng chọn vào 4 hàm này nhé)
func _SelectDice1_pressed() -> void:
	_start_roll_scene("1")

func _SelectDice2_pressed() -> void:
	_start_roll_scene("2")

func _SelectDice3_pressed() -> void:
	_start_roll_scene("3")

func ClosePanel_pressed() -> void:
	$PanelSelection.hide()

# Hàm nặn xúc xắc và đảm nhận nhiệm vụ TRỪ LƯỢT thay cho DiceOverlay
func _start_roll_scene(selected_type: String) -> void:
	# Kiểm tra xem có đủ lượt roll loại này không trước khi mở cảnh
	if roll[selected_type] <= 0:
		print("Bạn không có lượt roll loại ", selected_type, "!")
		return
		
	# Nếu đủ lượt -> Ẩn bảng chọn đi
	$PanelSelection.hide()
	
	var dice_instance = DICE_OVERLAY_SCENE.instantiate()
	dice_instance.set_anchors_preset(PRESET_FULL_RECT)
	
	# LẮNG NGHE TÍN HIỆU: Chỉ trừ lượt khi người chơi thực sự vung tay ném (Pha 4)
	dice_instance.roll_consumed.connect(func():
		print("Đã trừ thành công 1 lượt roll loại ", selected_type)
		roll[selected_type] -= 1
		$SaveManager.save_roll_data(roll)
		_update_ui()
	)
	
	# LẮNG NGHE TÍN HIỆU: Nhận kết quả phần thưởng
	dice_instance.roll_finished.connect(func(reward: String):
		print("Vinh quang thuộc về bạn! Phần thưởng: ", reward)
		# Sau này bạn có thể gọi một UI Popup hiện phần thưởng ở đây
	)
	$SaveManager.load_roll_data()
	
	add_child(dice_instance)
