extends Node

const DEV_SAVE_PATH: String = "user://save_dev.json"
const PROD_SAVE_PATH: String = "user://save_prod.json"
const LEGACY_SAVE_PATH: String = "user://roll.json"

var inventory: Dictionary = {}
var _cached_roll: Dictionary = {
	"1": 0,
	"2": 0,
	"3": 0
}
var _cached_tier3_progress: int = 0

func _ready() -> void:
	print("[SaveManager] Mode: %s | Path: %s" % ["DEV" if OS.has_feature("editor") else "PROD", get_save_path()])

func get_save_path() -> String:
	return DEV_SAVE_PATH if OS.has_feature("editor") else PROD_SAVE_PATH

func _get_temp_path() -> String:
	return get_save_path().get_basename() + ".tmp"

func save_roll_data(roll_data: Dictionary, tier3_progress: int = 0) -> bool:
	_cached_roll = {
		"1": int(roll_data.get("1", 0)),
		"2": int(roll_data.get("2", 0)),
		"3": int(roll_data.get("3", 0))
	}
	_cached_tier3_progress = tier3_progress

	var save_path := get_save_path()
	var temp_path := _get_temp_path()

	# Create temp file first so save file stays intact if writing crashes midway
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: Không thể mở file để ghi tại %s (Lỗi: %d)" % [temp_path, FileAccess.get_open_error()])
		return false

	var payload: Dictionary = {
		"1": _cached_roll["1"],
		"2": _cached_roll["2"],
		"3": _cached_roll["3"],
		"tier3_progress": _cached_tier3_progress,
		"inventory": inventory
	}
	file.store_string(JSON.stringify(payload))
	file.close()

	var dir := DirAccess.open("user://")
	if dir == null:
		push_error("SaveManager: Không thể truy cập thư mục user://")
		return false

	var temp_file := temp_path.get_file()
	var save_file := save_path.get_file()

	if dir.file_exists(temp_file):
		if dir.file_exists(save_file):
			var remove_err := dir.remove(save_file)
			if remove_err != OK:
				push_error("SaveManager: Không thể xóa file save cũ (Lỗi: %d)" % remove_err)
				return false
		var rename_err := dir.rename(temp_file, save_file)
		if rename_err != OK:
			push_error("SaveManager: Không thể đổi tên file tạm sang %s (Lỗi: %d)" % [save_file, rename_err])
			return false
		return true

	return false

func load_roll_data() -> Dictionary:
	var roll: Dictionary = {
		"1": 0,
		"2": 0,
		"3": 0
	}
	var tier3_progress: int = 0
	inventory = {}

	var save_path := get_save_path()
	var source_path := save_path
	var needs_migration: bool = false

	if not FileAccess.file_exists(save_path):
		if FileAccess.file_exists(LEGACY_SAVE_PATH):
			source_path = LEGACY_SAVE_PATH
			needs_migration = true
			print("SaveManager: Phát hiện file save cũ tại %s, tự động di chuyển sang %s." % [LEGACY_SAVE_PATH, save_path])
		else:
			print("SaveManager: Chưa có file save tại ", save_path, ", khởi tạo mặc định.")
			_cached_roll = roll.duplicate()
			_cached_tier3_progress = tier3_progress
			_apply_loaded_data_to_parent(roll, tier3_progress)
			return { "roll": roll, "tier3_progress": tier3_progress, "inventory": inventory.duplicate() }

	var file := FileAccess.open(source_path, FileAccess.READ)
	if file == null:
		push_error("SaveManager: Không thể mở file save để đọc (Lỗi: %d)" % FileAccess.get_open_error())
		_cached_roll = roll.duplicate()
		_cached_tier3_progress = tier3_progress
		_apply_loaded_data_to_parent(roll, tier3_progress)
		return { "roll": roll, "tier3_progress": tier3_progress, "inventory": inventory.duplicate() }

	var content := file.get_as_text()
	file.close()

	if content.is_empty():
		print("SaveManager: File save rỗng, khởi tạo mặc định.")
		_cached_roll = roll.duplicate()
		_cached_tier3_progress = tier3_progress
		_apply_loaded_data_to_parent(roll, tier3_progress)
		return { "roll": roll, "tier3_progress": tier3_progress, "inventory": inventory.duplicate() }

	var data = JSON.parse_string(content)
	var parsed_ok: bool = typeof(data) == TYPE_DICTIONARY
	if parsed_ok:
		roll = {
			"1": int(data.get("1", 0)),
			"2": int(data.get("2", 0)),
			"3": int(data.get("3", 0))
		}
		tier3_progress = int(data.get("tier3_progress", 0))
		var raw_inventory = data.get("inventory", {})
		if typeof(raw_inventory) == TYPE_DICTIONARY:
			for key in raw_inventory.keys():
				var item_id: String = str(key).strip_edges()
				var qty: int = int(raw_inventory[key])
				if not item_id.is_empty() and qty > 0:
					inventory[item_id] = qty
	else:
		print("SaveManager: Lỗi cấu trúc file save! Khởi tạo lại từ đầu.")

	_cached_roll = roll.duplicate()
	_cached_tier3_progress = tier3_progress
	_apply_loaded_data_to_parent(roll, tier3_progress)

	if needs_migration and parsed_ok:
		save_roll_data(roll, tier3_progress)

	return { "roll": roll, "tier3_progress": tier3_progress, "inventory": inventory.duplicate() }

func add_item(item_id: String, amount: int = 1) -> void:
	var cleaned_id := item_id.strip_edges()
	if cleaned_id.is_empty() or amount <= 0:
		return
	inventory[cleaned_id] = int(inventory.get(cleaned_id, 0)) + amount
	_save_current_state()

func use_item(item_id: String) -> bool:
	var current_qty: int = int(inventory.get(item_id, 0))
	if current_qty <= 0:
		return false
	current_qty -= 1
	if current_qty <= 0:
		inventory.erase(item_id)
	else:
		inventory[item_id] = current_qty
	_save_current_state()
	return true

func get_inventory() -> Dictionary:
	return inventory.duplicate()

func export_default_rewards_if_missing(configs: Dictionary = {}) -> bool:
	return RewardCatalog.export_default_rewards_if_missing(configs)

func load_and_apply_user_rewards(configs: Dictionary = {}) -> bool:
	return RewardCatalog.load_and_apply_user_rewards(configs)

func save_tier_rewards(tier_key: String, edited_faces: Dictionary) -> bool:
	return RewardCatalog.save_tier_rewards(tier_key, edited_faces)

func _save_current_state() -> void:
	var roll_to_save: Dictionary = _cached_roll
	var tier3_to_save: int = _cached_tier3_progress
	var parent := get_parent()
	if parent != null:
		if "roll" in parent and typeof(parent.roll) == TYPE_DICTIONARY:
			roll_to_save = parent.roll
		if "tier3_progress" in parent:
			tier3_to_save = int(parent.tier3_progress)
	save_roll_data(roll_to_save, tier3_to_save)

func _apply_loaded_data_to_parent(roll_data: Dictionary, tier3_progress: int) -> void:
	var parent := get_parent()
	if parent == null:
		return
	if "roll" in parent:
		parent.roll = roll_data
	if "tier3_progress" in parent:
		parent.tier3_progress = tier3_progress
