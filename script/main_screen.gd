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
var username: String = "Đang tải..."

const MAIN_MENU_SCENE: String = "res://scenes/main_menu.tscn"
const DICE_OVERLAY_SCENE = preload("res://scenes/dice_overlay.tscn")

@onready var save_manager: Node = $SaveManager
@onready var roll_selection_panel = get_node_or_null("RollSelectionPanel")
@onready var username_label: Label = get_node_or_null("UsernameLabel")
@onready var back_to_menu_button: Button = get_node_or_null("BackToMenuButton")

# Các node của Popup phần thưởng (dùng Unique Name %)
@onready var reward_popup_overlay: ColorRect = get_node_or_null("%RewardPopupOverlay")
@onready var reward_panel: PanelContainer = get_node_or_null("%RewardPanel")
@onready var reward_text_label: Label = get_node_or_null("%RewardTextLabel")
@onready var claim_button: Button = get_node_or_null("%ClaimButton")

var reward_tween: Tween = null

func _ready() -> void:
	if roll_selection_panel:
		roll_selection_panel.hide()

	if reward_popup_overlay:
		reward_popup_overlay.hide()

	if claim_button:
		claim_button.pressed.connect(_close_reward_popup)

	if back_to_menu_button:
		back_to_menu_button.pressed.connect(_on_back_to_menu_pressed)
	else:
		push_warning("Chưa tìm thấy node 'BackToMenuButton' trực tiếp dưới MainScreen.")

	if not username_label:
		push_warning("Chưa tìm thấy node 'UsernameLabel' trực tiếp dưới MainScreen.")

	# Nạp lại API từ user://secrets.cfg ngay khi vào MainScreen
	if not $HabiticaAPI.load_api_credentials():
		push_warning("Chưa có API hợp lệ, quay về MainMenu để cấu hình...")
		_go_to_main_menu()
		return

	_turn_off_all_buttons(true)
	roll = save_manager.load_roll_data()
	_update_ui()

	# Lấy đồng thời tên tài khoản và vàng trong 1 lần gọi API
	var summary: Dictionary = await $HabiticaAPI.get_user_summary()
	if summary.get("ok", false):
		gold = summary["gold"]
		username = summary["username"]
	else:
		username = "Lỗi kết nối Habitica"

	_turn_off_all_buttons(false)
	_update_ui()

func _on_back_to_menu_pressed() -> void:
	_go_to_main_menu()

func _go_to_main_menu() -> void:
	if ResourceLoader.exists(MAIN_MENU_SCENE):
		get_tree().change_scene_to_file.call_deferred(MAIN_MENU_SCENE)
	else:
		push_error("Không tìm thấy scene MainMenu tại: " + MAIN_MENU_SCENE)

func _buy(type: String, current_button: Button) -> void:
	var cost = REWARD_COSTS[type]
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
		save_manager.save_roll_data(roll)
	else:
		print("Error-------------------------------------------------")

	_turn_off_all_buttons(false) 
	_update_ui()

func _update_ui() -> void:
	if username_label:
		username_label.text = "Xin chào, " + username
	$Label.text = "Hiện đang có " + str(roll) + " lượt roll"
	$Label2.text = "Hiện đang có " + str(int(gold)) + " vàng"

func _turn_off_all_buttons(status: bool) -> void:
	$Reward1.disabled = status
	$Reward2.disabled = status
	$Reward3.disabled = status
	if back_to_menu_button:
		back_to_menu_button.disabled = status

func _on_reward_1_pressed() -> void:
	_buy("1", $Reward1)

func _on_reward_2_pressed() -> void:
	_buy("2", $Reward2)

func _on_reward_3_pressed() -> void:
	_buy("3", $Reward3)

# ==========================================
# LOGIC CHỌN VÀ NÉM XÚC XẮC
# ==========================================

func _on_screen_roll_pressed() -> void:
	$PanelSelection.visible = not $PanelSelection.visible

func _SelectDice1_pressed() -> void:
	_start_roll_scene("1")

func _SelectDice2_pressed() -> void:
	_start_roll_scene("2")

func _SelectDice3_pressed() -> void:
	_start_roll_scene("3")

func ClosePanel_pressed() -> void:
	$PanelSelection.hide()

func _start_roll_scene(selected_type: String) -> void:
	if roll[selected_type] <= 0:
		print("Bạn không có lượt roll loại ", selected_type, "!")
		return
		
	$PanelSelection.hide()
	
	var dice_instance = DICE_OVERLAY_SCENE.instantiate()
	dice_instance.set_anchors_preset(PRESET_FULL_RECT)
	dice_instance.set_dice_type(selected_type)
	
	dice_instance.roll_consumed.connect(func():
		print("Đã trừ thành công 1 lượt roll loại ", selected_type)
		roll[selected_type] -= 1
		save_manager.save_roll_data(roll)
		_update_ui()
	)
	
	# Khi xúc xắc dừng hẳn -> Bật Popup phần thưởng kèm hiệu ứng Tween
	dice_instance.roll_finished.connect(func(reward: String):
		print("Vinh quang thuộc về bạn! Phần thưởng: ", reward)
		_show_reward_popup(reward)
	)
	
	add_child(dice_instance)

# ==========================================
# HIỆU ỨNG POPUP PHẦN THƯỞNG (TWEEN)
# ==========================================

func _show_reward_popup(reward_name: String) -> void:
	if not reward_popup_overlay or not reward_panel or not reward_text_label:
		push_warning("Thiếu node Popup phần thưởng! Hãy kiểm tra lại Unique Name (%) trong MainScreen.")
		return

	# Hủy tween cũ nếu vẫn đang chạy
	if reward_tween and reward_tween.is_running():
		reward_tween.kill()

	reward_text_label.text = reward_name
	if claim_button:
		claim_button.disabled = false

	# Đưa Popup lên lớp trên cùng để KHÔNG bị DiceOverlay đè lên trong 2.5 giây chờ đóng
	reward_popup_overlay.move_to_front()

	# Đặt trạng thái khởi điểm (ẩn trong suốt & thu nhỏ về 0) trước khi hiện
	reward_popup_overlay.modulate.a = 0.0
	reward_panel.scale = Vector2.ZERO
	reward_popup_overlay.show()

	# Chờ 1 frame để Godot tính xong kích thước thực tế của hộp sau khi gán text mới
	await get_tree().process_frame
	reward_panel.pivot_offset = reward_panel.size * 0.5

	# Chạy song song: nền tối mờ hiện dần + hộp thoại phóng to đàn hồi từ tâm
	reward_tween = create_tween().set_parallel(true)
	reward_tween.tween_property(reward_popup_overlay, "modulate:a", 1.0, 0.22)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_OUT)
	reward_tween.tween_property(reward_panel, "scale", Vector2.ONE, 0.42)\
		.set_trans(Tween.TRANS_BACK)\
		.set_ease(Tween.EASE_OUT)

func _close_reward_popup() -> void:
	if not reward_popup_overlay or not reward_panel:
		return

	if claim_button:
		claim_button.disabled = true

	if reward_tween and reward_tween.is_running():
		reward_tween.kill()

	reward_panel.pivot_offset = reward_panel.size * 0.5

	# Thu gọn nhanh và làm mờ rồi mới ẩn hẳn node
	reward_tween = create_tween().set_parallel(true)
	reward_tween.tween_property(reward_popup_overlay, "modulate:a", 0.0, 0.18)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_IN)
	reward_tween.tween_property(reward_panel, "scale", Vector2.ZERO, 0.22)\
		.set_trans(Tween.TRANS_BACK)\
		.set_ease(Tween.EASE_IN)

	await reward_tween.finished
	reward_popup_overlay.hide()
