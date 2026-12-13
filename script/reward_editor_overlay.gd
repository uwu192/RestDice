extends Control

signal rewards_saved(tier_key: String)

const TIER_INFO: Dictionary = {
	"1": {
		"name": "Xúc xắc Tier 1",
		"subtitle": "Classic • Cơ bản",
		"accent": Color("#cbd5e1"),
		"badge_bg": Color("#2a3242")
	},
	"2": {
		"name": "Xúc xắc Tier 2",
		"subtitle": "Gold • Trung cấp",
		"accent": Color("#ffd166"),
		"badge_bg": Color("#3b3117")
	},
	"3": {
		"name": "Xúc xắc Tier 3",
		"subtitle": "Dark • Tối thượng",
		"accent": Color("#00f5ff"),
		"badge_bg": Color("#0d2f3b")
	}
}

@onready var backdrop: ColorRect = %Backdrop
@onready var main_panel: PanelContainer = %MainPanel
@onready var back_button: Button = %BackButton
@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var close_button: Button = %CloseButton

@onready var tier_selection_view: Control = %TierSelectionView
@onready var tier_1_card_button: Button = %Tier1CardButton
@onready var tier_2_card_button: Button = %Tier2CardButton
@onready var tier_3_card_button: Button = %Tier3CardButton

@onready var tier_detail_view: Control = %TierDetailView
@onready var faces_list: VBoxContainer = %FacesList
@onready var status_label: Label = %StatusLabel
@onready var cancel_button: Button = %CancelButton
@onready var save_button: Button = %SaveButton

var _save_manager: Node = null
var _current_tier: String = ""
var _editable_inputs: Dictionary = {}
var _panel_stylebox: StyleBoxFlat = null
var _open_tween: Tween = null

func _ready() -> void:
	if close_button and not close_button.pressed.is_connected(close_overlay):
		close_button.pressed.connect(close_overlay)
	if cancel_button and not cancel_button.pressed.is_connected(close_overlay):
		cancel_button.pressed.connect(close_overlay)
	if back_button and not back_button.pressed.is_connected(_show_tier_selection):
		back_button.pressed.connect(_show_tier_selection)
	if save_button and not save_button.pressed.is_connected(_on_save_pressed):
		save_button.pressed.connect(_on_save_pressed)
	if backdrop and not backdrop.gui_input.is_connected(_on_backdrop_gui_input):
		backdrop.gui_input.connect(_on_backdrop_gui_input)

	if tier_1_card_button and not tier_1_card_button.pressed.is_connected(_on_tier_selected.bind("1")):
		tier_1_card_button.pressed.connect(_on_tier_selected.bind("1"))
		_bind_card_click(tier_1_card_button, "1")
	if tier_2_card_button and not tier_2_card_button.pressed.is_connected(_on_tier_selected.bind("2")):
		tier_2_card_button.pressed.connect(_on_tier_selected.bind("2"))
		_bind_card_click(tier_2_card_button, "2")
	if tier_3_card_button and not tier_3_card_button.pressed.is_connected(_on_tier_selected.bind("3")):
		tier_3_card_button.pressed.connect(_on_tier_selected.bind("3"))
		_bind_card_click(tier_3_card_button, "3")

	if main_panel:
		var panel_style := main_panel.get_theme_stylebox("panel")
		if panel_style is StyleBoxFlat:
			_panel_stylebox = panel_style.duplicate() as StyleBoxFlat
			main_panel.add_theme_stylebox_override("panel", _panel_stylebox)

	_show_tier_selection()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if not _current_tier.is_empty():
			_show_tier_selection()
		else:
			close_overlay()

func open_overlay(save_manager: Node = null) -> void:
	_save_manager = save_manager
	RewardCatalog.export_default_rewards_if_missing()
	RewardCatalog.load_and_apply_user_rewards()

	_show_tier_selection()
	move_to_front()
	modulate.a = 0.0
	show()

	if _open_tween and _open_tween.is_running():
		_open_tween.kill()

	if main_panel:
		main_panel.scale = Vector2(0.94, 0.94)
		await get_tree().process_frame
		main_panel.pivot_offset = main_panel.size * 0.5

	_open_tween = create_tween().set_parallel(true)
	_open_tween.tween_property(self, "modulate:a", 1.0, 0.16)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_OUT)
	if main_panel:
		_open_tween.tween_property(main_panel, "scale", Vector2.ONE, 0.2)\
			.set_trans(Tween.TRANS_BACK)\
			.set_ease(Tween.EASE_OUT)

func close_overlay() -> void:
	if _open_tween and _open_tween.is_running():
		_open_tween.kill()
	_current_tier = ""
	hide()

func _on_backdrop_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		close_overlay()

func _bind_card_click(card_button: Button, tier_key: String) -> void:
	var node: Node = card_button
	while node != null and not (node is PanelContainer):
		node = node.get_parent()
	if node is Control:
		var card_ctrl := node as Control
		card_ctrl.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card_ctrl.gui_input.connect(func(event: InputEvent):
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
				_on_tier_selected(tier_key)
		)

func _show_tier_selection() -> void:
	_current_tier = ""
	_editable_inputs.clear()

	if back_button:
		back_button.hide()
	if title_label:
		title_label.text = "Phần thưởng xúc xắc"
		title_label.add_theme_color_override("font_color", Color("#ffd166"))
	if subtitle_label:
		subtitle_label.text = "Chọn 1 trong 3 xúc xắc để xem phần thưởng. Mặt 2, 3, 4, 5 có thể tùy chỉnh; mặt 1 và 6 chỉ xem."
	if _panel_stylebox:
		_panel_stylebox.border_color = Color("#4cc9f0")
	if status_label:
		status_label.text = ""

	if tier_selection_view:
		tier_selection_view.show()
	if tier_detail_view:
		tier_detail_view.hide()

func _on_tier_selected(tier_key: String) -> void:
	_current_tier = tier_key
	RewardCatalog.load_and_apply_user_rewards()

	var info: Dictionary = TIER_INFO.get(tier_key, TIER_INFO["1"])
	var accent: Color = info["accent"]

	if back_button:
		back_button.show()
	if title_label:
		title_label.text = "%s — Phần thưởng" % str(info["name"])
		title_label.add_theme_color_override("font_color", accent)
	if subtitle_label:
		subtitle_label.text = "Mặt 1 và Mặt 6 chỉ có thể xem. Bạn có thể chỉnh sửa tên và mô tả cho Mặt 2, 3, 4, 5 rồi bấm Lưu."
	if _panel_stylebox:
		_panel_stylebox.border_color = accent
	if status_label:
		status_label.text = ""

	_populate_tier_faces(tier_key, accent)

	if tier_selection_view:
		tier_selection_view.hide()
	if tier_detail_view:
		tier_detail_view.show()

func _populate_tier_faces(tier_key: String, accent: Color) -> void:
	_editable_inputs.clear()
	if not faces_list:
		return

	for child in faces_list.get_children():
		faces_list.remove_child(child)
		child.queue_free()

	var faces: Array[Dictionary] = RewardCatalog.get_tier_faces(tier_key)
	for face_data in faces:
		var card := _create_face_card(face_data, accent)
		faces_list.add_child(card)

func _create_face_card(face_data: Dictionary, tier_accent: Color) -> PanelContainer:
	var face_num: int = int(face_data.get("face_number", 1))
	var face_key: String = str(face_data.get("face_key", "Face1"))
	var title: String = str(face_data.get("title", ""))
	var description: String = str(face_data.get("description", ""))
	var icon: Texture2D = face_data.get("icon", null) as Texture2D
	var is_editable: bool = bool(face_data.get("editable", false))
	var rarity_info: Dictionary = face_data.get("rarity_header", {})
	var rarity_text: String = str(rarity_info.get("text", "⚪ Thường"))
	var rarity_color: Color = rarity_info.get("color", Color("#e2e8f0"))

	var card := PanelContainer.new()
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.145, 0.165, 0.231, 1.0) if is_editable else Color(0.105, 0.120, 0.172, 1.0)
	card_style.set_border_width_all(2)
	if face_num == 1:
		card_style.border_color = Color(1.0, 0.42, 0.42, 0.55)
	elif face_num == 6:
		card_style.border_color = Color(1.0, 0.82, 0.4, 0.7)
	else:
		card_style.border_color = Color(tier_accent.r, tier_accent.g, tier_accent.b, 0.45)
	card_style.set_corner_radius_all(8)
	card.add_theme_stylebox_override("panel", card_style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 12)
	card.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	margin.add_child(hbox)

	# Left column: Dice face icon + face number
	var icon_col := VBoxContainer.new()
	icon_col.custom_minimum_size = Vector2(68, 0)
	icon_col.alignment = BoxContainer.ALIGNMENT_CENTER
	icon_col.add_theme_constant_override("separation", 4)
	hbox.add_child(icon_col)

	var icon_rect := TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(54, 54)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.texture = icon
	icon_col.add_child(icon_rect)

	var face_lbl := Label.new()
	face_lbl.text = "Mặt %d" % face_num
	face_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	face_lbl.add_theme_font_size_override("font_size", 12)
	face_lbl.add_theme_color_override("font_color", Color(0.82, 0.86, 0.94, 1.0))
	icon_col.add_child(face_lbl)

	# Right column: Metadata + reward content
	var content_col := VBoxContainer.new()
	content_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_col.add_theme_constant_override("separation", 8)
	hbox.add_child(content_col)

	var meta_row := HBoxContainer.new()
	meta_row.add_theme_constant_override("separation", 10)
	content_col.add_child(meta_row)

	var rarity_lbl := Label.new()
	rarity_lbl.text = rarity_text
	rarity_lbl.add_theme_font_size_override("font_size", 13)
	rarity_lbl.add_theme_color_override("font_color", rarity_color)
	meta_row.add_child(rarity_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_row.add_child(spacer)

	var mode_badge := Label.new()
	mode_badge.text = "✏️ Tùy chỉnh" if is_editable else "🔒 Chỉ xem"
	mode_badge.add_theme_font_size_override("font_size", 11)
	mode_badge.add_theme_color_override("font_color", Color("#5eead4") if is_editable else Color("#94a3b8"))
	meta_row.add_child(mode_badge)

	if is_editable:
		var title_row := HBoxContainer.new()
		title_row.add_theme_constant_override("separation", 8)
		content_col.add_child(title_row)

		var title_prompt := Label.new()
		title_prompt.text = "Tên:"
		title_prompt.custom_minimum_size = Vector2(54, 0)
		title_prompt.add_theme_font_size_override("font_size", 13)
		title_prompt.add_theme_color_override("font_color", Color(0.8, 0.85, 0.94, 1.0))
		title_row.add_child(title_prompt)

		var title_input := LineEdit.new()
		title_input.text = title
		title_input.placeholder_text = "Nhập tên ngắn gọn cho phần thưởng..."
		title_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_input.add_theme_font_size_override("font_size", 14)
		title_row.add_child(title_input)

		var desc_row := HBoxContainer.new()
		desc_row.add_theme_constant_override("separation", 8)
		content_col.add_child(desc_row)

		var desc_prompt := Label.new()
		desc_prompt.text = "Mô tả:"
		desc_prompt.custom_minimum_size = Vector2(54, 0)
		desc_prompt.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		desc_prompt.add_theme_font_size_override("font_size", 13)
		desc_prompt.add_theme_color_override("font_color", Color(0.8, 0.85, 0.94, 1.0))
		desc_row.add_child(desc_prompt)

		var desc_input := TextEdit.new()
		desc_input.text = description
		desc_input.placeholder_text = "Nhập nội dung phần thưởng..."
		desc_input.custom_minimum_size = Vector2(0, 62)
		desc_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc_input.add_theme_font_size_override("font_size", 13)
		desc_row.add_child(desc_input)

		_editable_inputs[face_key] = {
			"face_number": face_num,
			"title_input": title_input,
			"desc_input": desc_input
		}
	else:
		var title_lbl := Label.new()
		title_lbl.text = title
		title_lbl.add_theme_font_size_override("font_size", 15)
		title_lbl.add_theme_color_override("font_color", Color.WHITE)
		title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content_col.add_child(title_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = description
		desc_lbl.add_theme_font_size_override("font_size", 13)
		desc_lbl.add_theme_color_override("font_color", Color(0.78, 0.83, 0.92, 1.0))
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content_col.add_child(desc_lbl)

	return card

func _on_save_pressed() -> void:
	if _current_tier.is_empty():
		return

	var edited_faces: Dictionary = {}
	for face_num in range(2, 6):
		var face_key: String = "Face%d" % face_num
		if not _editable_inputs.has(face_key):
			continue
		var entry: Dictionary = _editable_inputs[face_key]
		var title_input: LineEdit = entry["title_input"] as LineEdit
		var desc_input: TextEdit = entry["desc_input"] as TextEdit

		var new_title: String = title_input.text.strip_edges()
		var new_desc: String = desc_input.text.strip_edges()

		if new_desc.is_empty():
			_set_status("Vui lòng không để trống mô tả của Mặt %d!" % face_num, Color("#ff6b6b"))
			desc_input.grab_focus()
			return

		edited_faces[face_key] = {
			"title": new_title,
			"description": new_desc
		}

	var saved: bool = false
	if _save_manager != null and _save_manager.has_method("save_tier_rewards"):
		saved = _save_manager.save_tier_rewards(_current_tier, edited_faces)
	else:
		saved = RewardCatalog.save_tier_rewards(_current_tier, edited_faces)

	if not saved:
		_set_status("Lỗi: Không thể lưu file phần thưởng vào user://!", Color("#ff6b6b"))
		return

	rewards_saved.emit(_current_tier)

	# Cập nhật lại giao diện theo dữ liệu vừa lưu và nạp lại
	var info: Dictionary = TIER_INFO.get(_current_tier, TIER_INFO["1"])
	_populate_tier_faces(_current_tier, info["accent"])
	_set_status("✓ Đã lưu ghi đè và làm mới phần thưởng Tier %s!" % _current_tier, Color("#5eead4"))

func _set_status(msg: String, color: Color) -> void:
	if not status_label:
		return
	status_label.text = msg
	status_label.add_theme_color_override("font_color", color)
