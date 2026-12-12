extends PanelContainer

signal use_requested(item_id: String)

@onready var icon_rect: TextureRect = %IconRect
@onready var name_label: Label = %NameLabel
@onready var quantity_label: Label = %QuantityLabel
@onready var use_button: Button = %UseButton

var item_id: String = ""

func _ready() -> void:
	if use_button and not use_button.pressed.is_connected(_on_use_button_pressed):
		use_button.pressed.connect(_on_use_button_pressed)

func setup(id: String, display_name: String, icon: Texture2D, quantity: int) -> void:
	item_id = id

	if name_label:
		name_label.text = display_name
	if icon_rect:
		icon_rect.texture = icon
	if quantity_label:
		quantity_label.text = "x%d" % quantity
	if use_button and not use_button.pressed.is_connected(_on_use_button_pressed):
		use_button.pressed.connect(_on_use_button_pressed)

func _on_use_button_pressed() -> void:
	if not item_id.is_empty():
		use_requested.emit(item_id)
