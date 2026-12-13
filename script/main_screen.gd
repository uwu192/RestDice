extends Control

const REWARD_COSTS: Dictionary = {
	"1": 15,
	"2": 45
}

var roll: Dictionary = {
	"1": 0,
	"2": 0,
	"3": 0
}
var tier3_progress: int = 0
var gold: float = 0.0
var username: String = "Đang tải..."

const MAIN_MENU_SCENE: String = "res://scenes/main_menu.tscn"
const DICE_OVERLAY_SCENE = preload("res://scenes/dice_overlay.tscn")
const FILL_AUDIO_MAX_TIME: float = 1.55
const CHIME_START_TIME: float = 1.58

# Cấu hình nhanh âm thanh và màu sắc ngay ngoài bảng Inspector
@export_group("Reward Popup Effects")
@export var normal_reward_sound: AudioStream
@export var jackpot_reward_sound: AudioStream
@export var normal_border_color: Color = Color("#4cc9f0")
@export var jackpot_border_color: Color = Color("#ffd166")
@export var jackpot_flash_color: Color = Color("#fff3b0")

@export_group("Tier 3 Sidebar")
@export var tier3_max_points: int = 50
@export var tier1_roll_points: int = 1
@export var tier2_roll_points: int = 3
@export var tier1_jackpot_bonus_points: int = 1
@export var tier2_jackpot_bonus_points: int = 3
@export var tier3_fill_sound: AudioStream
@export var tier3_unlock_sound: AudioStream
@export var tier3_refill_sound: AudioStream
@export var tier3_fill_pitch: float = 1.2
@export var near_full_ratio: float = 0.8
@export var near_full_tint: Color = Color("#00f5ff")
@export var tier3_orb_texture: Texture2D
@export var tier3_orb_count: int = 5
@export var tier3_orb_color: Color = Color("#00f5ff")
@export var tier3_target_button: Control

@onready var roll_selection_panel = get_node_or_null("RollSelectionPanel")
@onready var username_label: Label = get_node_or_null("%UsernameLabel")
@onready var roll_count_label: Label = get_node_or_null("%Label")
@onready var gold_label: Label = get_node_or_null("%Label2")
@onready var reward_1_button: Button = get_node_or_null("%Reward1")
@onready var reward_2_button: Button = get_node_or_null("%Reward2")
@onready var screen_roll_button: Button = get_node_or_null("%Screen_roll")
@onready var panel_selection: Control = get_node_or_null("%PanelSelection")
@onready var select_dice_3_button: Control = get_node_or_null("%SelectDice3")
@onready var back_to_menu_button: Button = get_node_or_null("%BackToMenuButton")
@onready var inventory_button: Button = get_node_or_null("%InventoryButton")
@onready var inventory_overlay: Control = get_node_or_null("%InventoryOverlay")
@onready var reward_config_button: Button = get_node_or_null("%RewardConfigButton")
@onready var reward_editor_overlay: Control = get_node_or_null("%RewardEditorOverlay")
@onready var tier3_progress_bar: ProgressBar = %Tier3ProgressBar
@onready var tier3_progress_label: Label = %Tier3ProgressLabel
@onready var tier3_audio: AudioStreamPlayer = %Tier3Audio

# Các node của Popup phần thưởng (dùng Unique Name %)
@onready var reward_popup_overlay: ColorRect = get_node_or_null("%RewardPopupOverlay")
@onready var reward_panel: PanelContainer = get_node_or_null("%RewardPanel")
@onready var popup_header_label: Label = get_node_or_null("%PopupHeaderLabel")
@onready var reward_category_header: Label = get_node_or_null("%RewardCategoryHeader")
@onready var reward_text_label: Label = get_node_or_null("%RewardTextLabel")
@onready var claim_button: Button = get_node_or_null("%ClaimButton")
@onready var reward_audio: AudioStreamPlayer = get_node_or_null("%RewardAudio")
@onready var confetti_particles: CPUParticles2D = get_node_or_null("%ConfettiParticles")

var reward_tween: Tween = null
var jackpot_pulse_tween: Tween = null
var active_dice_overlay: Control = null
var pending_tier3_points: int = 0
var displayed_tier3_progress: int = 0
var _sidebar_fill_tween: Tween = null
var _near_full_tween: Tween = null
var _tier3_button_punch_tween: Tween = null
var _audio_fade_tween: Tween = null
var _fallback_orb_texture: Texture2D = null
var popup_stylebox: StyleBoxFlat = null
var default_reward_stream: AudioStream = null

func _ready() -> void:
	if roll_selection_panel:
		roll_selection_panel.hide()

	if reward_popup_overlay:
		reward_popup_overlay.hide()
		if not reward_popup_overlay.hidden.is_connected(_on_reward_popup_hidden):
			reward_popup_overlay.hidden.connect(_on_reward_popup_hidden)

	if inventory_overlay:
		inventory_overlay.hide()
		if inventory_overlay.has_signal("item_redeemed") and not inventory_overlay.item_redeemed.is_connected(_on_inventory_item_redeemed):
			inventory_overlay.item_redeemed.connect(_on_inventory_item_redeemed)
		if not inventory_overlay.hidden.is_connected(_on_inventory_overlay_hidden):
			inventory_overlay.hidden.connect(_on_inventory_overlay_hidden)

	if inventory_button:
		inventory_button.pressed.connect(_on_inventory_button_pressed)

	if reward_editor_overlay:
		reward_editor_overlay.hide()
		if reward_editor_overlay.has_signal("rewards_saved") and not reward_editor_overlay.rewards_saved.is_connected(_on_rewards_saved):
			reward_editor_overlay.rewards_saved.connect(_on_rewards_saved)

	if reward_config_button:
		reward_config_button.pressed.connect(_on_reward_config_button_pressed)

	if claim_button:
		claim_button.pressed.connect(_close_reward_popup)

	# Lưu lại âm thanh gốc trên RewardAudio làm phương án dự phòng
	if reward_audio:
		default_reward_stream = reward_audio.stream

	# Nhân bản StyleBoxFlat để đổi màu viền lúc chạy mà không làm hỏng resource gốc
	_setup_popup_stylebox()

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
	$SaveManager.load_roll_data()
	$SaveManager.export_default_rewards_if_missing()
	$SaveManager.load_and_apply_user_rewards()
	displayed_tier3_progress = tier3_progress
	tier3_progress_bar.max_value = tier3_max_points
	_update_tier3_sidebar(false)
	_update_near_full_pulse()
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

func _setup_popup_stylebox() -> void:
	if not reward_panel:
		return
	var current_style := reward_panel.get_theme_stylebox("panel")
	if current_style is StyleBoxFlat:
		popup_stylebox = current_style.duplicate() as StyleBoxFlat
		reward_panel.add_theme_stylebox_override("panel", popup_stylebox)
	else:
		push_warning("RewardPanel chưa gắn StyleBoxFlat ở Theme Overrides -> Styles -> Panel.")

func _on_back_to_menu_pressed() -> void:
	_go_to_main_menu()

func _on_inventory_button_pressed() -> void:
	if inventory_overlay and inventory_overlay.has_method("open_inventory"):
		inventory_overlay.open_inventory($SaveManager)

func _on_reward_config_button_pressed() -> void:
	if reward_editor_overlay and reward_editor_overlay.has_method("open_overlay"):
		reward_editor_overlay.open_overlay($SaveManager)

func _on_rewards_saved(tier_key: String) -> void:
	$SaveManager.load_and_apply_user_rewards()
	if inventory_overlay and inventory_overlay.has_method("refresh_grid"):
		inventory_overlay.refresh_grid()
	_update_ui()
	print("[MainScreen] Đã nạp lại và làm mới phần thưởng sau khi lưu Tier %s." % tier_key)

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
		$SaveManager.save_roll_data(roll, tier3_progress)
	else:
		print("Error-------------------------------------------------")

	_turn_off_all_buttons(false) 
	_update_ui()

func _update_ui() -> void:
	if username_label:
		username_label.text = "Xin chào, " + username
	if roll_count_label:
		roll_count_label.text = "Hiện đang có " + str(roll) + " lượt roll"
	if gold_label:
		gold_label.text = "Hiện đang có " + str(int(gold)) + " vàng"

func _turn_off_all_buttons(status: bool) -> void:
	if reward_1_button:
		reward_1_button.disabled = status
	if reward_2_button:
		reward_2_button.disabled = status
	if back_to_menu_button:
		back_to_menu_button.disabled = status
	if inventory_button:
		inventory_button.disabled = status
	if reward_config_button:
		reward_config_button.disabled = status

func _on_reward_1_pressed() -> void:
	_buy("1", reward_1_button)

func _on_reward_2_pressed() -> void:
	_buy("2", reward_2_button)

func _add_tier3_points(amount: int) -> void:
	tier3_progress += amount
	while tier3_progress >= tier3_max_points:
		tier3_progress -= tier3_max_points
		roll["3"] += 1

func _update_tier3_sidebar(animated: bool) -> void:
	if tier3_progress_label:
		tier3_progress_label.text = "%d / %d" % [displayed_tier3_progress, tier3_max_points]
	if not tier3_progress_bar:
		return
	if _sidebar_fill_tween and _sidebar_fill_tween.is_running():
		_sidebar_fill_tween.kill()
	if animated:
		_sidebar_fill_tween = create_tween()
		_sidebar_fill_tween.tween_property(tier3_progress_bar, "value", float(displayed_tier3_progress), 0.35)\
			.set_trans(Tween.TRANS_CUBIC)\
			.set_ease(Tween.EASE_OUT)
	else:
		tier3_progress_bar.value = float(displayed_tier3_progress)

func _play_sidebar_audio(stream: AudioStream) -> void:
	if stream == null or reward_audio == null:
		return
	reward_audio.stream = stream
	reward_audio.pitch_scale = 1.0
	reward_audio.play()

func _play_tier3_fill_segment(_old_ratio: float, duration: float) -> void:
	if tier3_refill_sound == null or tier3_audio == null:
		return
	if _audio_fade_tween and _audio_fade_tween.is_running():
		_audio_fade_tween.kill()

	tier3_audio.stream = tier3_refill_sound
	tier3_audio.volume_db = 0.0
	var random_pitch := randf_range(0.92, 1.22)
	tier3_audio.pitch_scale = random_pitch

	var effective_duration := duration * random_pitch
	var max_start := maxf(0.0, FILL_AUDIO_MAX_TIME - effective_duration - 0.05)
	var random_start := randf_range(0.0, max_start)
	tier3_audio.play(random_start)

	_audio_fade_tween = create_tween()
	_audio_fade_tween.tween_interval(maxf(duration - 0.08, 0.05))
	_audio_fade_tween.tween_property(tier3_audio, "volume_db", -40.0, 0.08)
	_audio_fade_tween.tween_callback(tier3_audio.stop)

func _play_tier3_chime() -> void:
	if tier3_refill_sound == null or tier3_audio == null:
		return
	if _audio_fade_tween and _audio_fade_tween.is_running():
		_audio_fade_tween.kill()

	tier3_audio.stream = tier3_refill_sound
	tier3_audio.volume_db = 0.0
	tier3_audio.pitch_scale = 1.0
	tier3_audio.play(CHIME_START_TIME)

func _play_pending_tier3_animation(points: int) -> void:
	if points <= 0 or not tier3_progress_bar:
		displayed_tier3_progress = tier3_progress
		_update_tier3_sidebar(false)
		_update_near_full_pulse()
		return

	if _near_full_tween and _near_full_tween.is_running():
		_near_full_tween.kill()
	if _sidebar_fill_tween and _sidebar_fill_tween.is_running():
		_sidebar_fill_tween.kill()

	tier3_progress_bar.modulate = Color.WHITE
	tier3_progress_bar.max_value = tier3_max_points

	var simulated_progress: int = displayed_tier3_progress
	var remaining_points: int = points
	var target_total: int = simulated_progress + remaining_points

	_sidebar_fill_tween = create_tween()

	if target_total >= tier3_max_points:
		while simulated_progress + remaining_points >= tier3_max_points:
			var segment_old_ratio: float = float(simulated_progress) / float(max(tier3_max_points, 1))
			var points_to_full: int = tier3_max_points - simulated_progress
			remaining_points -= points_to_full
			simulated_progress = 0

			# 1. Dâng đầy tới mốc tối đa (đồng bộ âm thanh nạp 0.4s)
			_sidebar_fill_tween.tween_callback(func():
				if tier3_refill_sound != null:
					_play_tier3_fill_segment(segment_old_ratio, 0.4)
				else:
					_play_sidebar_audio(tier3_fill_sound)
			)
			_sidebar_fill_tween.tween_property(tier3_progress_bar, "value", float(tier3_max_points), 0.4)\
				.set_trans(Tween.TRANS_CUBIC)\
				.set_ease(Tween.EASE_OUT)
			# 2. Nháy sáng bình và phóng hạt năng lượng sang nút chọn xúc xắc Tier 3
			_sidebar_fill_tween.tween_callback(func():
				if tier3_progress_label:
					tier3_progress_label.text = "%d / %d" % [tier3_max_points, tier3_max_points]
				tier3_progress_bar.modulate = Color(1.8, 1.8, 1.8, 1.0)
				_spawn_tier3_energy_orbs(func():
					if tier3_refill_sound != null:
						_play_tier3_chime()
					else:
						_play_sidebar_audio(tier3_unlock_sound)
					_update_ui()
				)
			)
			_sidebar_fill_tween.tween_property(tier3_progress_bar, "modulate", Color.WHITE, 0.2)\
				.set_trans(Tween.TRANS_SINE)\
				.set_ease(Tween.EASE_OUT)
			# 3. Nghỉ 0.15s rồi reset bình về 0
			_sidebar_fill_tween.tween_interval(0.15)
			_sidebar_fill_tween.tween_callback(func():
				tier3_progress_bar.value = 0.0
			)

		# 4. Đổ nốt phần điểm dư còn lại lên mức tier3_progress hiện tại (giữ im lặng để không cắt ngang tiếng chuông)
		if tier3_progress > 0:
			_sidebar_fill_tween.tween_property(tier3_progress_bar, "value", float(tier3_progress), 0.3)\
				.set_trans(Tween.TRANS_CUBIC)\
				.set_ease(Tween.EASE_OUT)
	else:
		var old_ratio: float = float(displayed_tier3_progress) / float(max(tier3_max_points, 1))
		_sidebar_fill_tween.tween_callback(func():
			if tier3_refill_sound != null:
				_play_tier3_fill_segment(old_ratio, 0.45)
			else:
				_play_sidebar_audio(tier3_fill_sound)
		)
		_sidebar_fill_tween.tween_property(tier3_progress_bar, "value", float(tier3_progress), 0.45)\
			.set_trans(Tween.TRANS_CUBIC)\
			.set_ease(Tween.EASE_OUT)

	_sidebar_fill_tween.tween_callback(func():
		displayed_tier3_progress = tier3_progress
		if tier3_progress_label:
			tier3_progress_label.text = "%d / %d" % [displayed_tier3_progress, tier3_max_points]
		_update_near_full_pulse()
	)

func _get_tier3_target_button() -> Control:
	if tier3_target_button != null and is_instance_valid(tier3_target_button):
		return tier3_target_button
	if select_dice_3_button != null and select_dice_3_button.is_visible_in_tree():
		return select_dice_3_button
	if screen_roll_button != null:
		return screen_roll_button
	return select_dice_3_button

func _get_or_create_orb_texture() -> Texture2D:
	if tier3_orb_texture != null:
		return tier3_orb_texture
	if _fallback_orb_texture != null:
		return _fallback_orb_texture

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.75),
		Color(1.0, 1.0, 1.0, 0.0)
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 24
	tex.height = 24
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	_fallback_orb_texture = tex
	return _fallback_orb_texture

func _spawn_tier3_energy_orbs(on_first_hit: Callable) -> void:
	var target_btn := _get_tier3_target_button()
	if not tier3_progress_bar or target_btn == null or tier3_orb_count <= 0:
		if on_first_hit.is_valid():
			on_first_hit.call()
		return

	var start_pos: Vector2 = tier3_progress_bar.global_position + tier3_progress_bar.size * Vector2(0.5, 0.1)
	var end_pos: Vector2 = target_btn.global_position + target_btn.size * 0.5

	var orb_material := CanvasItemMaterial.new()
	orb_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var orb_tex := _get_or_create_orb_texture()

	for i in range(tier3_orb_count):
		var orb := TextureRect.new()
		orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		orb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		orb.custom_minimum_size = Vector2(20, 20)
		orb.size = Vector2(20, 20)
		orb.pivot_offset = Vector2(10, 10)
		orb.texture = orb_tex
		orb.material = orb_material
		orb.modulate = tier3_orb_color
		orb.top_level = true
		orb.global_position = start_pos - Vector2(10, 10)
		add_child(orb)

		var mid: Vector2 = start_pos.lerp(end_pos, 0.5) + Vector2(randf_range(-120.0, 120.0), randf_range(-100.0, 60.0))
		# Chuyển Bezier bậc 2 (start, mid, end) sang control_1, control_2 cho Vector2.bezier_interpolate của Godot 4
		var ctrl_1: Vector2 = start_pos.lerp(mid, 2.0 / 3.0)
		var ctrl_2: Vector2 = end_pos.lerp(mid, 2.0 / 3.0)

		var orb_tween := create_tween()
		if i > 0:
			orb_tween.tween_interval(i * 0.05)

		orb_tween.tween_method(func(t: float):
			if not is_instance_valid(orb):
				return
			var half_size: Vector2 = orb.size * 0.5
			orb.global_position = start_pos.bezier_interpolate(ctrl_1, ctrl_2, end_pos, t) - half_size
		, 0.0, 1.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)

		# Thu nhỏ hạt về (0.5, 0.5) ở nửa cuối quãng đường song song với chuyển động bay
		orb_tween.parallel().tween_property(orb, "scale", Vector2(0.5, 0.5), 0.25)\
			.set_delay(0.25)\
			.set_trans(Tween.TRANS_SINE)\
			.set_ease(Tween.EASE_IN)

		var is_first_orb: bool = (i == 0)
		orb_tween.tween_callback(func():
			if is_instance_valid(orb):
				orb.queue_free()
			_punch_tier3_button()
			if is_first_orb and on_first_hit.is_valid():
				on_first_hit.call()
		)

func _punch_tier3_button() -> void:
	var target_btn := _get_tier3_target_button()
	if target_btn == null:
		return

	if _tier3_button_punch_tween and _tier3_button_punch_tween.is_running():
		_tier3_button_punch_tween.kill()

	target_btn.pivot_offset = target_btn.size * 0.5
	_tier3_button_punch_tween = create_tween()
	_tier3_button_punch_tween.tween_property(target_btn, "scale", Vector2(1.16, 1.16), 0.08)\
		.set_trans(Tween.TRANS_QUAD)\
		.set_ease(Tween.EASE_OUT)
	_tier3_button_punch_tween.tween_property(target_btn, "scale", Vector2.ONE, 0.22)\
		.set_trans(Tween.TRANS_BACK)\
		.set_ease(Tween.EASE_OUT)

func _update_near_full_pulse() -> void:
	if _near_full_tween and _near_full_tween.is_running():
		_near_full_tween.kill()
	if not tier3_progress_bar:
		return

	tier3_progress_bar.modulate = Color.WHITE
	if tier3_max_points > 0 and float(displayed_tier3_progress) / float(tier3_max_points) >= near_full_ratio:
		_near_full_tween = create_tween().set_loops()
		_near_full_tween.tween_property(tier3_progress_bar, "modulate", near_full_tint, 0.6)\
			.set_trans(Tween.TRANS_SINE)\
			.set_ease(Tween.EASE_IN_OUT)
		_near_full_tween.tween_property(tier3_progress_bar, "modulate", Color.WHITE, 0.6)\
			.set_trans(Tween.TRANS_SINE)\
			.set_ease(Tween.EASE_IN_OUT)

# ==========================================
# LOGIC CHỌN VÀ NÉM XÚC XẮC
# ==========================================

func _on_screen_roll_pressed() -> void:
	if panel_selection:
		panel_selection.visible = not panel_selection.visible

func _SelectDice1_pressed() -> void:
	_start_roll_scene("1")

func _SelectDice2_pressed() -> void:
	_start_roll_scene("2")

func _SelectDice3_pressed() -> void:
	_start_roll_scene("3")

func ClosePanel_pressed() -> void:
	if panel_selection:
		panel_selection.hide()

func _start_roll_scene(selected_type: String) -> void:
	if roll[selected_type] <= 0:
		print("Bạn không có lượt roll loại ", selected_type, "!")
		return
		
	if panel_selection:
		panel_selection.hide()
	
	var dice_instance = DICE_OVERLAY_SCENE.instantiate()
	active_dice_overlay = dice_instance
	dice_instance.set_anchors_preset(PRESET_FULL_RECT)
	dice_instance.set_dice_type(selected_type)
	
	dice_instance.roll_consumed.connect(func():
		print("Đã trừ thành công 1 lượt roll loại ", selected_type)
		roll[selected_type] -= 1
		var points: int = 0
		if selected_type == "1":
			points = tier1_roll_points
		elif selected_type == "2":
			points = tier2_roll_points
		if points > 0:
			_add_tier3_points(points)
			pending_tier3_points += points
		$SaveManager.save_roll_data(roll, tier3_progress)
		_update_ui()
	)
	
	# Khi xúc xắc dừng hẳn -> Cộng thưởng Jackpot (nếu có), lưu ngay vào kho đồ rồi mới bật Popup phần thưởng
	dice_instance.roll_finished.connect(func(reward: String, winning_face: String):
		print("Vinh quang thuộc về bạn! Phần thưởng: ", reward, " | Mặt: ", winning_face)
		_apply_jackpot_roll_bonus(selected_type, winning_face)
		var reward_id: String = RewardCatalog.resolve_reward_id(reward, selected_type, winning_face)
		if reward_id.is_empty():
			$SaveManager.save_roll_data(roll, tier3_progress)
		else:
			$SaveManager.add_item(reward_id, 1)
		_update_ui()
		_show_reward_popup(reward, winning_face)
	)
	
	add_child(dice_instance)

func _apply_jackpot_roll_bonus(selected_type: String, winning_face: String) -> void:
	if winning_face != "Face6":
		return
	if selected_type == "1":
		print("Jackpot Tier 1! Vé đã được lưu vào kho đồ (sử dụng vé để nhận thêm %d điểm sidebar Tier 3)." % tier1_jackpot_bonus_points)
	elif selected_type == "2":
		roll["1"] += 1
		print("Jackpot Tier 2! Cộng thêm 1 lượt xúc xắc Tier 1. Vé đã được lưu vào kho đồ (sử dụng vé để nhận thêm %d điểm sidebar Tier 3)." % tier2_jackpot_bonus_points)
	elif selected_type == "3":
		roll["2"] += 1
		print("Jackpot Tier 3! Cộng thêm 1 lượt xúc xắc Tier 2.")

func _on_inventory_item_redeemed(item_id: String) -> void:
	var info: Dictionary = RewardCatalog.get_item_info(item_id)
	var item_tier: String = str(info.get("tier", ""))
	var rarity_info: Dictionary = info.get("rarity_header", {})
	var is_jackpot: bool = bool(rarity_info.get("is_jackpot", false))
	if not is_jackpot:
		return

	var bonus_points: int = 0
	if item_tier == "1":
		bonus_points = tier1_jackpot_bonus_points
	elif item_tier == "2":
		bonus_points = tier2_jackpot_bonus_points

	if bonus_points > 0:
		_add_tier3_points(bonus_points)
		pending_tier3_points += bonus_points
		$SaveManager.save_roll_data(roll, tier3_progress)
		_update_ui()
		print("Sử dụng vé Jackpot Tier %s! Cộng thêm %d điểm cho sidebar Tier 3." % [item_tier, bonus_points])

# ==========================================
# HIỆU ỨNG POPUP PHẦN THƯỞNG & JACKPOT
# ==========================================

func _is_jackpot_reward(reward_name: String) -> bool:
	return "jackpot" in reward_name.to_lower()

func _show_reward_popup(reward_name: String, winning_face: String = "") -> void:
	if not reward_popup_overlay or not reward_panel or not reward_text_label:
		push_warning("Thiếu node Popup phần thưởng! Hãy kiểm tra lại Unique Name (%) trong MainScreen.")
		return

	_kill_popup_tweens()

	var rarity_info: Dictionary = RewardCatalog.get_rarity_header(winning_face, reward_name)
	var is_jackpot: bool = bool(rarity_info.get("is_jackpot", false)) or _is_jackpot_reward(reward_name)

	# 1. Cập nhật tiêu đề, phần Header (Xịt / Thường / Jackpot) và phần Body (nội dung từ tier_config)
	if popup_header_label:
		if is_jackpot:
			popup_header_label.text = "🏆 JACKPOT! ĐẠI THẮNG! 🏆"
			popup_header_label.add_theme_color_override("font_color", jackpot_border_color)
		else:
			popup_header_label.text = "🎉 PHẦN THƯỞNG CỦA BẠN 🎉"
			popup_header_label.add_theme_color_override("font_color", normal_border_color)

	if reward_category_header:
		reward_category_header.text = str(rarity_info.get("text", "⚪ Thường"))
		reward_category_header.add_theme_color_override("font_color", rarity_info.get("color", Color("#e2e8f0")))

	reward_text_label.text = reward_name

	# 2. Đổi màu viền, độ dày viền và hào quang đổ bóng của hộp thoại
	_apply_popup_style(is_jackpot)

	if claim_button:
		claim_button.disabled = false

	reward_popup_overlay.move_to_front()
	reward_popup_overlay.modulate.a = 0.0
	reward_panel.scale = Vector2.ZERO
	reward_popup_overlay.show()

	# Chờ 1 frame để Godot tính xong kích thước thật của Panel và Overlay
	await get_tree().process_frame
	reward_panel.pivot_offset = reward_panel.size * 0.5

	# 3. Phát âm thanh riêng cho Jackpot hoặc thưởng thường
	_play_reward_audio(is_jackpot)

	# 4. Bắn pháo giấy với mật độ và lực bung theo hạng giải
	_trigger_confetti(is_jackpot)

	# 5. Chạy hiệu ứng phóng to (Jackpot nảy mạnh và lâu hơn một nhịp cho kịch tính)
	var pop_duration: float = 0.52 if is_jackpot else 0.42
	reward_tween = create_tween().set_parallel(true)
	reward_tween.tween_property(reward_popup_overlay, "modulate:a", 1.0, 0.22)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_OUT)
	reward_tween.tween_property(reward_panel, "scale", Vector2.ONE, pop_duration)\
		.set_trans(Tween.TRANS_BACK)\
		.set_ease(Tween.EASE_OUT)

	# 6. Riêng Jackpot: tạo vòng lặp nhấp nháy viền vàng lấp lánh sau khi bung xong
	if is_jackpot and popup_stylebox:
		_start_jackpot_border_pulse()

func _apply_popup_style(is_jackpot: bool) -> void:
	if not popup_stylebox:
		return

	var border_width: int = 5 if is_jackpot else 3
	popup_stylebox.set_border_width_all(border_width)

	if is_jackpot:
		popup_stylebox.border_color = jackpot_border_color
		popup_stylebox.shadow_color = Color(jackpot_border_color.r, jackpot_border_color.g, jackpot_border_color.b, 0.45)
		popup_stylebox.shadow_size = 22
	else:
		popup_stylebox.border_color = normal_border_color
		popup_stylebox.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
		popup_stylebox.shadow_size = 12

func _start_jackpot_border_pulse() -> void:
	jackpot_pulse_tween = create_tween().set_loops()
	jackpot_pulse_tween.tween_property(popup_stylebox, "border_color", jackpot_flash_color, 0.45)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_IN_OUT)
	jackpot_pulse_tween.tween_property(popup_stylebox, "border_color", jackpot_border_color, 0.45)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_IN_OUT)

func _play_reward_audio(is_jackpot: bool) -> void:
	if not reward_audio:
		return

	var chosen_stream: AudioStream = null
	if is_jackpot and jackpot_reward_sound:
		chosen_stream = jackpot_reward_sound
	elif normal_reward_sound:
		chosen_stream = normal_reward_sound
	else:
		chosen_stream = default_reward_stream

	if chosen_stream:
		reward_audio.stream = chosen_stream
		# Giữ nguyên cao độ chuẩn 1.0 cho nhạc Jackpot để giai điệu không bị méo
		reward_audio.pitch_scale = 1.0 if is_jackpot else randf_range(0.96, 1.04)
		reward_audio.play()

func _trigger_confetti(is_jackpot: bool) -> void:
	if not confetti_particles:
		return

	confetti_particles.emitting = false
	confetti_particles.position = reward_popup_overlay.size * 0.5

	if is_jackpot:
		confetti_particles.amount = 180
		confetti_particles.spread = 180.0 # Tỏa tròn kín 360 độ
		confetti_particles.initial_velocity_min = 380.0
		confetti_particles.initial_velocity_max = 720.0
		confetti_particles.lifetime = 2.4
	else:
		confetti_particles.amount = 75
		confetti_particles.spread = 140.0
		confetti_particles.initial_velocity_min = 300.0
		confetti_particles.initial_velocity_max = 550.0
		confetti_particles.lifetime = 1.8

	confetti_particles.restart()
	confetti_particles.emitting = true

func _close_reward_popup() -> void:
	if not reward_popup_overlay or not reward_panel:
		return

	if claim_button:
		claim_button.disabled = true

	if confetti_particles:
		confetti_particles.emitting = false

	_kill_popup_tweens()
	reward_panel.pivot_offset = reward_panel.size * 0.5

	reward_tween = create_tween().set_parallel(true)
	reward_tween.tween_property(reward_popup_overlay, "modulate:a", 0.0, 0.18)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_IN)
	reward_tween.tween_property(reward_panel, "scale", Vector2.ZERO, 0.22)\
		.set_trans(Tween.TRANS_BACK)\
		.set_ease(Tween.EASE_IN)

	await reward_tween.finished
	if is_instance_valid(active_dice_overlay):
		active_dice_overlay.queue_free()
		active_dice_overlay = null
	reward_popup_overlay.hide()

func _flush_pending_tier3_animation() -> void:
	if pending_tier3_points > 0:
		var points_to_play: int = pending_tier3_points
		pending_tier3_points = 0
		_play_pending_tier3_animation(points_to_play)

func _on_reward_popup_hidden() -> void:
	_flush_pending_tier3_animation()

func _on_inventory_overlay_hidden() -> void:
	_flush_pending_tier3_animation()

func _kill_popup_tweens() -> void:
	if reward_tween and reward_tween.is_running():
		reward_tween.kill()
	if jackpot_pulse_tween and jackpot_pulse_tween.is_running():
		jackpot_pulse_tween.kill()
