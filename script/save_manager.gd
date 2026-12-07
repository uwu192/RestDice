extends Node

const SAVE_PATH: String = "user://roll.json"
const TEMP_PATH: String = "user://roll.tmp"

func save_roll_data(roll_data: Dictionary, tier3_progress: int = 0) -> bool:
	# Create temp file first so roll.json stays intact if writing crashes midway
	var file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: Không thể mở file để ghi tại %s (Lỗi: %d)" % [TEMP_PATH, FileAccess.get_open_error()])
		return false

	var payload: Dictionary = {
		"1": int(roll_data.get("1", 0)),
		"2": int(roll_data.get("2", 0)),
		"3": int(roll_data.get("3", 0)),
		"tier3_progress": tier3_progress
	}
	file.store_string(JSON.stringify(payload))
	file.close()

	var dir := DirAccess.open("user://")
	if dir == null:
		push_error("SaveManager: Không thể truy cập thư mục user://")
		return false

	if dir.file_exists("roll.tmp"):
		if dir.file_exists("roll.json"):
			var remove_err := dir.remove("roll.json")
			if remove_err != OK:
				push_error("SaveManager: Không thể xóa file save cũ (Lỗi: %d)" % remove_err)
				return false
		var rename_err := dir.rename("roll.tmp", "roll.json")
		if rename_err != OK:
			push_error("SaveManager: Không thể đổi tên file tạm sang roll.json (Lỗi: %d)" % rename_err)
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

	if not FileAccess.file_exists(SAVE_PATH):
		print("SaveManager: Chưa có file save tại ", SAVE_PATH, ", khởi tạo mặc định.")
		_apply_loaded_data_to_parent(roll, tier3_progress)
		return { "roll": roll, "tier3_progress": tier3_progress }

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("SaveManager: Không thể mở file save để đọc (Lỗi: %d)" % FileAccess.get_open_error())
		_apply_loaded_data_to_parent(roll, tier3_progress)
		return { "roll": roll, "tier3_progress": tier3_progress }

	var content := file.get_as_text()
	file.close()

	if content.is_empty():
		print("SaveManager: File save rỗng, khởi tạo mặc định.")
		_apply_loaded_data_to_parent(roll, tier3_progress)
		return { "roll": roll, "tier3_progress": tier3_progress }

	var data = JSON.parse_string(content)
	if typeof(data) == TYPE_DICTIONARY:
		roll = {
			"1": int(data.get("1", 0)),
			"2": int(data.get("2", 0)),
			"3": int(data.get("3", 0))
		}
		tier3_progress = int(data.get("tier3_progress", 0))
	else:
		print("SaveManager: Lỗi cấu trúc file save! Khởi tạo lại từ đầu.")

	_apply_loaded_data_to_parent(roll, tier3_progress)
	return { "roll": roll, "tier3_progress": tier3_progress }

func _apply_loaded_data_to_parent(roll_data: Dictionary, tier3_progress: int) -> void:
	var parent := get_parent()
	if parent == null:
		return
	if "roll" in parent:
		parent.roll = roll_data
	if "tier3_progress" in parent:
		parent.tier3_progress = tier3_progress
