extends Node

func save_roll_data(roll : Dictionary) -> void:
	"""Create two file, if roll.tmp be writting but crashed,we still have roll.json"""
	var temp_path = "user://roll.tmp"
	var real_path = "user://roll.json"
	
	var file = FileAccess.open(temp_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(roll))
	file.close()
	
	var dir = DirAccess.open("user://")
	if dir.file_exists("roll.tmp"):
		if dir.file_exists("roll.json"):
			dir.remove("roll.json")
		dir.rename("roll.tmp", "roll.json")

func load_roll_data() -> Dictionary:
	var roll = {
			"1" : 0,
			"2" : 0,
			"3" : 0,
	}
	if not FileAccess.file_exists("user://roll.json"):
		print("File không tìm thấy")
		
	var file = FileAccess.open("user://roll.json", FileAccess.READ)
	var content = file.get_as_text()
	file.close()
	
	if content.is_empty():
		print("Không có gì trong file")
	var data = JSON.parse_string(content)
	
	if typeof(data) == TYPE_DICTIONARY:
		roll = {
			"1": int(data.get("1", 0)),
			"2": int(data.get("2", 0)),
			"3": int(data.get("3", 0))
		}
	else:
		print("Lỗi cấu trúc file save! Khởi tạo lại từ đầu.")
	return roll
