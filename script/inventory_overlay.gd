extends Control

signal item_redeemed(item_id: String)
signal jackpot_reward_selected(chosen_item_id: String)

const INVENTORY_SLOT_SCENE: PackedScene = preload("res://scenes/inventory_slot.tscn")

const TIER_STYLES: Dictionary = {
	"1": {
		"label": "TIER 1",
		"accent": Color("#cbd5e1"),
		"badge_bg": Color("#2a3242"),
		"shadow": Color(0.0, 0.0, 0.0, 0.65)
	},
	"2": {
		"label": "TIER 2",
		"accent": Color("#818cf8"),
		"badge_bg": Color("#232754"),
		"shadow": Color(0.38, 0.45, 0.95, 0.32)
	},
	"3": {
		"label": "TIER 3",
		"accent": Color("#00f5ff"),
		"badge_bg": Color("#0d2f3b"),
		"shadow": Color(0.0, 0.96, 1.0, 0.38)
	}
}

@export_group("Hold To Redeem")
@export var hold_duration: float = 0.6
@export var max_shake_amplitude: float = 5.0
@export var hold_charge_sound: AudioStream
@export var tier1_redeem_sound: AudioStream
@export var tier2_redeem_sound: AudioStream
@export var tier3_redeem_sound: AudioStream

@onready var close_button: Button = %CloseButton
@onready var item_scroll: ScrollContainer = %ItemScroll
@onready var item_grid: GridContainer = %ItemGrid
@onready var empty_label: Label = %EmptyLabel

@onready var item_detail_panel: Control = %ItemDetailPanel
@onready var detail_backdrop: ColorRect = %DetailBackdrop
@onready var detail_card: PanelContainer = %DetailCard
@onready var detail_icon: TextureRect = %DetailIcon
@onready var tier_badge: Label = %TierBadge
@onready var detail_title_label: Label = %DetailTitleLabel
@onready var detail_quantity_label: Label = %DetailQuantityLabel
@onready var detail_category_header: Label = %DetailCategoryHeader
@onready var detail_description_label: Label = %DetailDescriptionLabel
@onready var detail_close_button: Button = %DetailCloseButton
@onready var detail_use_button: Button = %DetailUseButton
@onready var hold_fill_bar: ColorRect = %HoldFillBar
@onready var redeem_particles: CPUParticles2D = %RedeemParticles
@onready var hold_charge_audio: AudioStreamPlayer = %HoldChargeAudio
@onready var redeem_burst_audio: AudioStreamPlayer = %RedeemBurstAudio

@onready var jackpot_choice_panel: Control = get_node_or_null("%JackpotChoicePanel")
@onready var jackpot_choice_card: PanelContainer = get_node_or_null("%JackpotChoiceCard")
@onready var jackpot_choice_badge: Label = get_node_or_null("%JackpotChoiceBadge")
@onready var jackpot_choice_title: Label = get_node_or_null("%JackpotChoiceTitle")
@onready var jackpot_choice_subtitle: Label = get_node_or_null("%JackpotChoiceSubtitle")
@onready var jackpot_choice_list: VBoxContainer = get_node_or_null("%JackpotChoiceList")

var _save_manager: Node = null
var selected_item_id: String = ""
var selected_tier: String = "1"
var _detail_card_stylebox: StyleBoxFlat = null
var _tier_badge_stylebox: StyleBoxFlat = null
var _jackpot_badge_stylebox: StyleBoxFlat = null
var _detail_tween: Tween = null
var _redeem_punch_tween: Tween = null
var _jackpot_choice_tween: Tween = null

var _is_holding: bool = false
var _hold_progress: float = 0.0
var _is_redeeming: bool = false
var _is_choosing_jackpot: bool = false
var _jackpot_choice_tier: String = "1"
var _panel_origin_pos: Vector2 = Vector2.ZERO
var _has_origin_pos: bool = false

func _ready() -> void:
	if close_button and not close_button.pressed.is_connected(_on_close_button_pressed):
		close_button.pressed.connect(_on_close_button_pressed)
	if detail_close_button and not detail_close_button.pressed.is_connected(_close_detail_panel):
		detail_close_button.pressed.connect(_close_detail_panel)
	if detail_use_button:
		if not detail_use_button.button_down.is_connected(_on_use_button_down):
			detail_use_button.button_down.connect(_on_use_button_down)
		if not detail_use_button.button_up.is_connected(_on_use_button_up):
			detail_use_button.button_up.connect(_on_use_button_up)
		if not detail_use_button.mouse_exited.is_connected(_on_use_button_mouse_exited):
			detail_use_button.mouse_exited.connect(_on_use_button_mouse_exited)
	if detail_backdrop and not detail_backdrop.gui_input.is_connected(_on_detail_backdrop_gui_input):
		detail_backdrop.gui_input.connect(_on_detail_backdrop_gui_input)

	_setup_detail_styleboxes()
	_reset_hold_state()

	if item_detail_panel:
		item_detail_panel.hide()
	if jackpot_choice_panel:
		jackpot_choice_panel.hide()

func _process(delta: float) -> void:
	if not item_detail_panel or not item_detail_panel.visible:
		return

	if _is_holding and not _is_redeeming:
		_hold_progress = minf(_hold_progress + delta / maxf(hold_duration, 0.05), 1.0)
		_update_hold_fill_bar(_hold_progress)

		if detail_card and _has_origin_pos:
			var tier_mult: float = 1.2 if selected_tier == "3" else 1.0
			var amp: float = max_shake_amplitude * tier_mult * _hold_progress
			detail_card.position = _panel_origin_pos + Vector2(
				randf_range(-amp, amp),
				randf_range(-amp, amp)
			)

		if hold_charge_audio and hold_charge_audio.playing:
			hold_charge_audio.pitch_scale = lerpf(0.9, 1.4, _hold_progress)

		if _hold_progress >= 1.0:
			_execute_redeem()
	elif not _is_holding and not _is_redeeming and _hold_progress > 0.0:
		_hold_progress = maxf(_hold_progress - delta * 4.5, 0.0)
		_update_hold_fill_bar(_hold_progress)
		if detail_card and _has_origin_pos:
			if _hold_progress <= 0.001:
				detail_card.position = _panel_origin_pos
			else:
				detail_card.position = detail_card.position.lerp(_panel_origin_pos, minf(delta * 20.0, 1.0))

func _setup_detail_styleboxes() -> void:
	if detail_card:
		var card_style := detail_card.get_theme_stylebox("panel")
		if card_style is StyleBoxFlat:
			_detail_card_stylebox = card_style.duplicate() as StyleBoxFlat
			detail_card.add_theme_stylebox_override("panel", _detail_card_stylebox)
	if tier_badge:
		var badge_style := tier_badge.get_theme_stylebox("normal")
		if badge_style is StyleBoxFlat:
			_tier_badge_stylebox = badge_style.duplicate() as StyleBoxFlat
			tier_badge.add_theme_stylebox_override("normal", _tier_badge_stylebox)
	if jackpot_choice_badge:
		var jp_badge_style := jackpot_choice_badge.get_theme_stylebox("normal")
		if jp_badge_style is StyleBoxFlat:
			_jackpot_badge_stylebox = jp_badge_style.duplicate() as StyleBoxFlat
			jackpot_choice_badge.add_theme_stylebox_override("normal", _jackpot_badge_stylebox)

func open_inventory(save_manager: Node) -> void:
	_save_manager = save_manager
	RewardCatalog.load_and_apply_user_rewards()
	_hide_detail_panel_immediate()
	_hide_jackpot_choice_immediate()
	refresh_grid()
	move_to_front()
	show()

func refresh_grid() -> void:
	if item_grid == null:
		return

	for child in item_grid.get_children():
		item_grid.remove_child(child)
		child.queue_free()

	if _save_manager == null or not _save_manager.has_method("get_inventory"):
		_set_empty_state(true)
		return

	var items: Dictionary = _save_manager.get_inventory()
	if items.is_empty():
		_set_empty_state(true)
		return

	var keys: Array = items.keys()
	keys.sort()

	var added_count: int = 0
	for raw_key in keys:
		var item_id: String = str(raw_key)
		var qty: int = int(items[raw_key])
		if qty <= 0:
			continue

		var slot := INVENTORY_SLOT_SCENE.instantiate()
		item_grid.add_child(slot)

		var info: Dictionary = RewardCatalog.get_item_info(item_id)
		var title: String = str(info.get("title", item_id))
		var description: String = str(info.get("description", title))
		var icon: Texture2D = info.get("icon", null) as Texture2D

		slot.setup(item_id, title, icon, qty)
		slot.tooltip_text = "%s\n%s" % [title, description] if description != title else title
		slot.use_requested.connect(_on_slot_use_requested)
		added_count += 1

	_set_empty_state(added_count == 0)

func _set_empty_state(is_empty: bool) -> void:
	if empty_label:
		empty_label.visible = is_empty
	if item_scroll:
		item_scroll.visible = not is_empty

func _on_slot_use_requested(item_id: String) -> void:
	if _save_manager == null or not _save_manager.has_method("get_inventory"):
		return

	var items: Dictionary = _save_manager.get_inventory()
	var current_qty: int = int(items.get(item_id, 0))
	if current_qty <= 0:
		refresh_grid()
		return

	_reset_hold_state()
	selected_item_id = item_id
	var info: Dictionary = RewardCatalog.get_item_info(item_id)
	var title: String = str(info.get("title", item_id))
	var body_text: String = str(info.get("body", info.get("description", RewardCatalog.DEFAULT_DESCRIPTION)))
	var rarity_info: Dictionary = info.get("rarity_header", RewardCatalog.get_rarity_header(item_id, body_text))
	selected_tier = str(info.get("tier", "1"))
	var icon: Texture2D = info.get("icon", null) as Texture2D

	if detail_icon:
		detail_icon.texture = icon
	if detail_title_label:
		detail_title_label.text = title
	if detail_quantity_label:
		detail_quantity_label.text = "Đang có: x%d" % current_qty
	if detail_category_header:
		detail_category_header.text = str(rarity_info.get("text", "⚪ Thường"))
		detail_category_header.add_theme_color_override("font_color", rarity_info.get("color", Color("#e2e8f0")))
	if detail_description_label:
		detail_description_label.text = body_text

	_apply_tier_theme(selected_tier)
	_show_detail_panel()

func _apply_tier_theme(tier: String) -> void:
	var style_cfg: Dictionary = TIER_STYLES.get(tier, TIER_STYLES["1"])
	var accent: Color = style_cfg["accent"]
	var badge_bg: Color = style_cfg["badge_bg"]
	var shadow_col: Color = style_cfg["shadow"]

	if tier_badge:
		tier_badge.text = str(style_cfg["label"])
		tier_badge.add_theme_color_override("font_color", accent)
	if _tier_badge_stylebox:
		_tier_badge_stylebox.bg_color = badge_bg
		_tier_badge_stylebox.border_color = accent
	if _detail_card_stylebox:
		_detail_card_stylebox.border_color = accent
		_detail_card_stylebox.shadow_color = shadow_col
	if hold_fill_bar:
		hold_fill_bar.color = Color(accent.r, accent.g, accent.b, 0.45)

func _show_detail_panel() -> void:
	if not item_detail_panel:
		return

	_kill_detail_tween()
	item_detail_panel.move_to_front()
	item_detail_panel.modulate.a = 0.0
	item_detail_panel.show()

	if detail_card:
		detail_card.scale = Vector2(0.92, 0.92)
		await get_tree().process_frame
		detail_card.pivot_offset = detail_card.size * 0.5
		_panel_origin_pos = detail_card.position
		_has_origin_pos = true

	_detail_tween = create_tween().set_parallel(true)
	_detail_tween.tween_property(item_detail_panel, "modulate:a", 1.0, 0.14)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_OUT)
	if detail_card:
		_detail_tween.tween_property(detail_card, "scale", Vector2.ONE, 0.18)\
			.set_trans(Tween.TRANS_BACK)\
			.set_ease(Tween.EASE_OUT)

func _close_detail_panel() -> void:
	if _is_redeeming:
		return
	_reset_hold_state()
	selected_item_id = ""
	if not item_detail_panel or not item_detail_panel.visible:
		return

	_kill_detail_tween()
	if detail_card:
		detail_card.pivot_offset = detail_card.size * 0.5

	_detail_tween = create_tween().set_parallel(true)
	_detail_tween.tween_property(item_detail_panel, "modulate:a", 0.0, 0.12)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_IN)
	if detail_card:
		_detail_tween.tween_property(detail_card, "scale", Vector2(0.94, 0.94), 0.12)\
			.set_trans(Tween.TRANS_SINE)\
			.set_ease(Tween.EASE_IN)

	await _detail_tween.finished
	if item_detail_panel:
		item_detail_panel.hide()
	if jackpot_choice_panel:
		jackpot_choice_panel.hide()

func _hide_detail_panel_immediate() -> void:
	_kill_detail_tween()
	_reset_hold_state()
	selected_item_id = ""
	if item_detail_panel:
		item_detail_panel.modulate.a = 1.0
		item_detail_panel.hide()
	if detail_card:
		detail_card.scale = Vector2.ONE
		detail_card.modulate = Color.WHITE

func _kill_detail_tween() -> void:
	if _detail_tween and _detail_tween.is_running():
		_detail_tween.kill()
	if _redeem_punch_tween and _redeem_punch_tween.is_running():
		_redeem_punch_tween.kill()

func _reset_hold_state() -> void:
	_is_holding = false
	_hold_progress = 0.0
	_is_redeeming = false
	_update_hold_fill_bar(0.0)
	if hold_charge_audio and hold_charge_audio.playing:
		hold_charge_audio.stop()
	if detail_use_button:
		detail_use_button.disabled = false
	if detail_close_button:
		detail_close_button.disabled = false
	if detail_card and _has_origin_pos:
		detail_card.position = _panel_origin_pos
	if detail_card:
		detail_card.modulate = Color.WHITE

func _update_hold_fill_bar(progress: float) -> void:
	if hold_fill_bar:
		hold_fill_bar.scale = Vector2(clampf(progress, 0.0, 1.0), 1.0)

func _on_use_button_down() -> void:
	if _is_redeeming or selected_item_id.is_empty():
		return
	_is_holding = true
	if detail_card:
		_panel_origin_pos = detail_card.position
		_has_origin_pos = true
	if hold_charge_audio:
		if hold_charge_sound != null:
			hold_charge_audio.stream = hold_charge_sound
		if hold_charge_audio.stream != null:
			hold_charge_audio.pitch_scale = 0.9
			hold_charge_audio.play()

func _on_use_button_up() -> void:
	_cancel_hold()

func _on_use_button_mouse_exited() -> void:
	_cancel_hold()

func _cancel_hold() -> void:
	if not _is_holding or _is_redeeming:
		return
	_is_holding = false
	if hold_charge_audio and hold_charge_audio.playing:
		hold_charge_audio.stop()

func _execute_redeem() -> void:
	if _is_redeeming:
		return

	# 1. Chống bấm đúp (Double-spend) và trừ vé ngay lập tức
	_is_redeeming = true
	_is_holding = false
	if hold_charge_audio and hold_charge_audio.playing:
		hold_charge_audio.stop()
	if detail_use_button:
		detail_use_button.disabled = true
	if detail_close_button:
		detail_close_button.disabled = true
	if detail_card and _has_origin_pos:
		detail_card.position = _panel_origin_pos

	if selected_item_id.is_empty() or _save_manager == null or not _save_manager.has_method("use_item"):
		_reset_hold_state()
		return

	var redeemed_item_id: String = selected_item_id
	var redeemed_tier: String = selected_tier
	var should_open_jackpot_choice: bool = RewardCatalog.is_tier1_or_tier2_jackpot(redeemed_item_id)

	var used: bool = _save_manager.use_item(redeemed_item_id)
	refresh_grid()
	if not used:
		_reset_hold_state()
		_close_detail_panel()
		return

	item_redeemed.emit(redeemed_item_id)

	# 2. Nổ hạt RedeemParticles và phát âm thanh phân cấp theo Tier
	_trigger_redeem_particles(redeemed_tier)
	_play_redeem_burst_audio(redeemed_tier)
	_play_card_redeem_punch(redeemed_tier)

	var remaining_qty: int = int(_save_manager.get_inventory().get(redeemed_item_id, 0))
	if remaining_qty > 0 and detail_quantity_label:
		detail_quantity_label.text = "Đang có: x%d" % remaining_qty

	var wait_time: float = 0.65 if redeemed_tier == "3" else 0.45
	await get_tree().create_timer(wait_time).timeout

	_is_redeeming = false
	_hold_progress = 0.0
	_update_hold_fill_bar(0.0)
	if detail_use_button:
		detail_use_button.disabled = false
	if detail_close_button:
		detail_close_button.disabled = false

	if should_open_jackpot_choice:
		_hide_detail_panel_immediate()
		_open_jackpot_choice_panel(redeemed_tier)
	elif remaining_qty <= 0:
		_close_detail_panel()

func _trigger_redeem_particles(tier: String) -> void:
	if not redeem_particles:
		return

	if detail_card:
		redeem_particles.global_position = detail_card.global_position + detail_card.size * 0.5
	elif item_detail_panel:
		redeem_particles.position = item_detail_panel.size * 0.5

	var style_cfg: Dictionary = TIER_STYLES.get(tier, TIER_STYLES["1"])
	redeem_particles.color = style_cfg["accent"]
	redeem_particles.emitting = false

	match tier:
		"3":
			redeem_particles.amount = 100
			redeem_particles.lifetime = 1.15
			redeem_particles.initial_velocity_min = 240.0
			redeem_particles.initial_velocity_max = 520.0
			redeem_particles.scale_amount_min = 5.0
			redeem_particles.scale_amount_max = 10.0
		"2":
			redeem_particles.amount = 55
			redeem_particles.lifetime = 0.9
			redeem_particles.initial_velocity_min = 190.0
			redeem_particles.initial_velocity_max = 390.0
			redeem_particles.scale_amount_min = 4.5
			redeem_particles.scale_amount_max = 8.0
		_:
			redeem_particles.amount = 30
			redeem_particles.lifetime = 0.7
			redeem_particles.initial_velocity_min = 140.0
			redeem_particles.initial_velocity_max = 280.0
			redeem_particles.scale_amount_min = 3.5
			redeem_particles.scale_amount_max = 6.5

	redeem_particles.restart()
	redeem_particles.emitting = true

func _play_redeem_burst_audio(tier: String) -> void:
	if not redeem_burst_audio:
		return

	var chosen_stream: AudioStream = null
	match tier:
		"3":
			chosen_stream = tier3_redeem_sound
			redeem_burst_audio.pitch_scale = 1.0
		"2":
			chosen_stream = tier2_redeem_sound
			redeem_burst_audio.pitch_scale = 1.05
		_:
			chosen_stream = tier1_redeem_sound
			redeem_burst_audio.pitch_scale = 1.0

	if chosen_stream != null:
		redeem_burst_audio.stream = chosen_stream
	if redeem_burst_audio.stream != null:
		redeem_burst_audio.play()

func _play_card_redeem_punch(tier: String) -> void:
	if not detail_card:
		return
	if _redeem_punch_tween and _redeem_punch_tween.is_running():
		_redeem_punch_tween.kill()

	detail_card.pivot_offset = detail_card.size * 0.5
	var punch_scale: Vector2 = Vector2(1.08, 1.08) if tier == "3" else Vector2(1.05, 1.05)

	_redeem_punch_tween = create_tween()
	if tier == "3":
		detail_card.modulate = Color(1.35, 1.45, 1.5, 1.0)
		_redeem_punch_tween.parallel().tween_property(detail_card, "modulate", Color.WHITE, 0.3)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_redeem_punch_tween.tween_property(detail_card, "scale", punch_scale, 0.08)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_redeem_punch_tween.tween_property(detail_card, "scale", Vector2.ONE, 0.22)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_detail_backdrop_gui_input(event: InputEvent) -> void:
	if _is_redeeming:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_close_detail_panel()

func _on_close_button_pressed() -> void:
	if _is_redeeming or _is_choosing_jackpot:
		return
	_hide_detail_panel_immediate()
	_hide_jackpot_choice_immediate()
	hide()

# ==========================================
# CHỌN PHẦN THƯỞNG JACKPOT TIER 1 & TIER 2
# ==========================================

func _open_jackpot_choice_panel(tier: String) -> void:
	if not jackpot_choice_panel or not jackpot_choice_list:
		return

	var options: Array[Dictionary] = RewardCatalog.get_selectable_jackpot_rewards(tier)
	if options.is_empty():
		return

	_is_choosing_jackpot = true
	_jackpot_choice_tier = tier

	var style_cfg: Dictionary = TIER_STYLES.get(tier, TIER_STYLES["1"])
	var accent: Color = style_cfg["accent"]
	var badge_bg: Color = style_cfg["badge_bg"]

	if jackpot_choice_badge:
		jackpot_choice_badge.text = "🌟 JACKPOT %s" % str(style_cfg["label"])
		jackpot_choice_badge.add_theme_color_override("font_color", accent)
	if _jackpot_badge_stylebox:
		_jackpot_badge_stylebox.bg_color = badge_bg
		_jackpot_badge_stylebox.border_color = accent
	if jackpot_choice_title:
		jackpot_choice_title.text = "Chọn 1 phần thưởng %s" % str(style_cfg["label"])
	if jackpot_choice_subtitle:
		jackpot_choice_subtitle.text = "Chọn 1 phần thưởng cùng loại để thêm trực tiếp vào túi đồ:"

	for child in jackpot_choice_list.get_children():
		jackpot_choice_list.remove_child(child)
		child.queue_free()

	for option in options:
		var option_card := _create_jackpot_option_card(option, accent)
		jackpot_choice_list.add_child(option_card)

	_kill_jackpot_choice_tween()
	jackpot_choice_panel.move_to_front()
	jackpot_choice_panel.modulate.a = 0.0
	jackpot_choice_panel.show()

	if jackpot_choice_card:
		jackpot_choice_card.scale = Vector2(0.92, 0.92)
		await get_tree().process_frame
		jackpot_choice_card.pivot_offset = jackpot_choice_card.size * 0.5

	_jackpot_choice_tween = create_tween().set_parallel(true)
	_jackpot_choice_tween.tween_property(jackpot_choice_panel, "modulate:a", 1.0, 0.16)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_OUT)
	if jackpot_choice_card:
		_jackpot_choice_tween.tween_property(jackpot_choice_card, "scale", Vector2.ONE, 0.22)\
			.set_trans(Tween.TRANS_BACK)\
			.set_ease(Tween.EASE_OUT)

func _create_jackpot_option_card(option: Dictionary, accent: Color) -> PanelContainer:
	var item_id: String = str(option.get("id", ""))
	var title: String = str(option.get("title", item_id))
	var description: String = str(option.get("body", option.get("description", "")))
	var icon: Texture2D = option.get("icon", null) as Texture2D

	var card := PanelContainer.new()
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.14509805, 0.16470589, 0.23137255, 1.0)
	card_style.set_border_width_all(2)
	card_style.border_color = Color(accent.r, accent.g, accent.b, 0.55)
	card_style.set_corner_radius_all(8)
	card.add_theme_stylebox_override("panel", card_style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	card.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	margin.add_child(hbox)

	var icon_rect := TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(54, 54)
	icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.texture = icon
	hbox.add_child(icon_rect)

	var text_box := VBoxContainer.new()
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_box.add_theme_constant_override("separation", 4)
	hbox.add_child(text_box)

	var title_lbl := Label.new()
	title_lbl.text = title
	title_lbl.add_theme_font_size_override("font_size", 15)
	title_lbl.add_theme_color_override("font_color", Color.WHITE)
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_box.add_child(title_lbl)

	var desc_lbl := Label.new()
	desc_lbl.text = description
	desc_lbl.add_theme_font_size_override("font_size", 12)
	desc_lbl.add_theme_color_override("font_color", Color(0.8, 0.85, 0.94, 1.0))
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_box.add_child(desc_lbl)

	var select_btn := Button.new()
	select_btn.text = "Chọn"
	select_btn.custom_minimum_size = Vector2(84, 36)
	select_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if detail_use_button:
		for style_name in ["normal", "hover", "pressed"]:
			var btn_style := detail_use_button.get_theme_stylebox(style_name)
			if btn_style != null:
				select_btn.add_theme_stylebox_override(style_name, btn_style)
	select_btn.pressed.connect(_on_jackpot_option_selected.bind(item_id))
	hbox.add_child(select_btn)

	return card

func _on_jackpot_option_selected(chosen_item_id: String) -> void:
	if not _is_choosing_jackpot or chosen_item_id.is_empty():
		return
	_is_choosing_jackpot = false

	# Vô hiệu hóa các nút để tránh bấm đúp
	if jackpot_choice_list:
		for card in jackpot_choice_list.get_children():
			for btn in card.find_children("*", "Button", true, false):
				if btn is Button:
					btn.disabled = true

	if _save_manager != null and _save_manager.has_method("add_item"):
		_save_manager.add_item(chosen_item_id, 1)

	refresh_grid()
	_play_redeem_burst_audio(_jackpot_choice_tier)
	jackpot_reward_selected.emit(chosen_item_id)
	await _close_jackpot_choice_panel()

func _close_jackpot_choice_panel() -> void:
	if not jackpot_choice_panel or not jackpot_choice_panel.visible:
		return

	_kill_jackpot_choice_tween()
	if jackpot_choice_card:
		jackpot_choice_card.pivot_offset = jackpot_choice_card.size * 0.5

	_jackpot_choice_tween = create_tween().set_parallel(true)
	_jackpot_choice_tween.tween_property(jackpot_choice_panel, "modulate:a", 0.0, 0.14)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_IN)
	if jackpot_choice_card:
		_jackpot_choice_tween.tween_property(jackpot_choice_card, "scale", Vector2(0.94, 0.94), 0.14)\
			.set_trans(Tween.TRANS_SINE)\
			.set_ease(Tween.EASE_IN)

	await _jackpot_choice_tween.finished
	if jackpot_choice_panel:
		jackpot_choice_panel.hide()

func _hide_jackpot_choice_immediate() -> void:
	_kill_jackpot_choice_tween()
	_is_choosing_jackpot = false
	if jackpot_choice_panel:
		jackpot_choice_panel.modulate.a = 1.0
		jackpot_choice_panel.hide()
	if jackpot_choice_card:
		jackpot_choice_card.scale = Vector2.ONE

func _kill_jackpot_choice_tween() -> void:
	if _jackpot_choice_tween and _jackpot_choice_tween.is_running():
		_jackpot_choice_tween.kill()
