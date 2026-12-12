extends Control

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

var _save_manager: Node = null
var selected_item_id: String = ""
var _detail_card_stylebox: StyleBoxFlat = null
var _tier_badge_stylebox: StyleBoxFlat = null
var _detail_tween: Tween = null

func _ready() -> void:
	if close_button and not close_button.pressed.is_connected(_on_close_button_pressed):
		close_button.pressed.connect(_on_close_button_pressed)
	if detail_close_button and not detail_close_button.pressed.is_connected(_close_detail_panel):
		detail_close_button.pressed.connect(_close_detail_panel)
	if detail_use_button and not detail_use_button.pressed.is_connected(_on_detail_use_pressed):
		detail_use_button.pressed.connect(_on_detail_use_pressed)
	if detail_backdrop and not detail_backdrop.gui_input.is_connected(_on_detail_backdrop_gui_input):
		detail_backdrop.gui_input.connect(_on_detail_backdrop_gui_input)

	_setup_detail_styleboxes()

	if item_detail_panel:
		item_detail_panel.hide()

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

func open_inventory(save_manager: Node) -> void:
	_save_manager = save_manager
	RewardCatalog.load_and_apply_user_rewards()
	_hide_detail_panel_immediate()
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

	selected_item_id = item_id
	var info: Dictionary = RewardCatalog.get_item_info(item_id)
	var title: String = str(info.get("title", item_id))
	var body_text: String = str(info.get("body", info.get("description", RewardCatalog.DEFAULT_DESCRIPTION)))
	var rarity_info: Dictionary = info.get("rarity_header", RewardCatalog.get_rarity_header(item_id, body_text))
	var tier: String = str(info.get("tier", "1"))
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

	_apply_tier_theme(tier)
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

	_detail_tween = create_tween().set_parallel(true)
	_detail_tween.tween_property(item_detail_panel, "modulate:a", 1.0, 0.14)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_OUT)
	if detail_card:
		_detail_tween.tween_property(detail_card, "scale", Vector2.ONE, 0.18)\
			.set_trans(Tween.TRANS_BACK)\
			.set_ease(Tween.EASE_OUT)

func _close_detail_panel() -> void:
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

func _hide_detail_panel_immediate() -> void:
	_kill_detail_tween()
	selected_item_id = ""
	if item_detail_panel:
		item_detail_panel.modulate.a = 1.0
		item_detail_panel.hide()
	if detail_card:
		detail_card.scale = Vector2.ONE

func _kill_detail_tween() -> void:
	if _detail_tween and _detail_tween.is_running():
		_detail_tween.kill()

func _on_detail_use_pressed() -> void:
	if selected_item_id.is_empty() or _save_manager == null:
		return
	if not _save_manager.has_method("use_item"):
		return

	var used: bool = _save_manager.use_item(selected_item_id)
	if not used:
		refresh_grid()
		_close_detail_panel()
		return

	refresh_grid()

	var remaining_qty: int = int(_save_manager.get_inventory().get(selected_item_id, 0))
	if remaining_qty > 0:
		if detail_quantity_label:
			detail_quantity_label.text = "Đang có: x%d" % remaining_qty
	else:
		_close_detail_panel()

func _on_detail_backdrop_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_close_detail_panel()

func _on_close_button_pressed() -> void:
	_hide_detail_panel_immediate()
	hide()
