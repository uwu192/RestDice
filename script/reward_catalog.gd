class_name RewardCatalog
extends RefCounted

const FALLBACK_ICON_PATH: String = "res://icon.svg"
const DEFAULT_DESCRIPTION: String = "Vé phần thưởng đặc biệt nhận được từ lượt quay xúc xắc."
const REWARDS_CONFIG_PATH: String = "user://rewards_config.json"

const TIER_KEYS: Array[String] = ["1", "2", "3"]

const ITEMS: Dictionary = {
	# --- Tier 1 (Classic) ---
	"t1_face1": {
		"title": "Xịt — Mất lượt",
		"description": "Chúc bạn may mắn lần sau. Thôi thì đứng dậy, uống nước, vươn vai và tiếp tục kiếm thêm xu nào.",
		"tier": "1",
		"icon_path": "res://material/Sprites/Dice/Classic/Classic_one.png",
		"full_text": "Chúc bạn may mắn lần sau. Thôi thì đứng dậy, uống nước, vươn vai và tiếp tục kiếm thêm xu nào."
	},
	"t1_face2": {
		"title": "Vé Nạp Nhanh (12p)",
		"description": "12 phút pha và nhâm nhi 1 ly cà phê/trà ngon HOẶC giãn cơ, vận động nhẹ.",
		"tier": "1",
		"icon_path": "res://material/Sprites/Dice/Classic/Classic_two.png",
		"full_text": "12 phút pha và nhâm nhi 1 ly cà phê/trà ngon HOẶC giãn cơ, vận động nhẹ."
	},
	"t1_face3": {
		"title": "Vé Thư Giãn (12p)",
		"description": "12 phút đi bộ hít thở quanh nhà HOẶC nhắm mắt nghe nhạc tủ.",
		"tier": "1",
		"icon_path": "res://material/Sprites/Dice/Classic/Classic_three.png",
		"full_text": "12 phút đi bộ hít thở quanh nhà HOẶC nhắm mắt nghe nhạc tủ."
	},
	"t1_face4": {
		"title": "Vé Nội Dung Ngắn (12p)",
		"description": "12 phút đọc Manga/truyện tranh (không giới hạn số chương) HOẶC xem YouTube (cấm lướt Shorts).",
		"tier": "1",
		"icon_path": "res://material/Sprites/Dice/Classic/Classic_four.png",
		"full_text": "12 phút đọc Manga/truyện tranh (không giới hạn số chương) HOẶC xem YouTube (cấm lướt Shorts)."
	},
	"t1_face5": {
		"title": "Vé Hồi Sức (12–15p)",
		"description": "12 phút đánh đàn tự do HOẶC 15 phút chợp mắt Power Nap.",
		"tier": "1",
		"icon_path": "res://material/Sprites/Dice/Classic/Classic_five.png",
		"full_text": "12 phút đánh đàn tự do HOẶC 15 phút chợp mắt Power Nap."
	},
	"t1_face6": {
		"title": "Jackpot Tier 1",
		"description": "Chọn 1 trong các phần thưởng trên + 3 điểm vào thanh xúc xắc Tối Thượng",
		"tier": "1",
		"icon_path": "res://material/Sprites/Dice/Classic/Classic_six.png",
		"full_text": "Chọn 1 trong các phần thưởng trên + 3 điểm vào thanh xúc xắc Tối Thượng"
	},

	# --- Tier 2 (Gold) ---
	"t2_face1": {
		"title": "Nghỉ ngơi 20 phút",
		"description": "20 phút nằm nghỉ hoàn toàn, không chạm điện thoại.",
		"tier": "2",
		"icon_path": "res://material/Sprites/Dice/Gold/Gold_one.png",
		"full_text": "20 phút nằm nghỉ hoàn toàn, không chạm điện thoại."
	},
	"t2_face2": {
		"title": "Vé LOL / Valorant",
		"description": "2 ván chế độ LOL HOẶC 1 VÁN VALORANT",
		"tier": "2",
		"icon_path": "res://material/Sprites/Dice/Gold/Gold_two.png",
		"full_text": "2 ván chế độ LOL HOẶC 1 VÁN VALORANT"
	},
	"t2_face3": {
		"title": "Vé Rank LQ / IDV",
		"description": "3 ván rank LQ HOẶC 3 ván IDV",
		"tier": "2",
		"icon_path": "res://material/Sprites/Dice/Gold/Gold_three.png",
		"full_text": "3 ván rank LQ HOẶC 3 ván IDV"
	},
	"t2_face4": {
		"title": "Vé Minecraft / Roblox",
		"description": "60 phút chơi Minecraft HOẶC 60 phút chơi Roblox",
		"tier": "2",
		"icon_path": "res://material/Sprites/Dice/Gold/Gold_four.png",
		"full_text": "60 phút chơi Minecraft HOẶC 60 phút chơi Roblox"
	},
	"t2_face5": {
		"title": "Vé Giải Trí 60p",
		"description": "60 phút đọc truyện, anime,phim, youtube,đánh đàn.",
		"tier": "2",
		"icon_path": "res://material/Sprites/Dice/Gold/Gold_five.png",
		"full_text": "60 phút đọc truyện, anime,phim, youtube,đánh đàn."
	},
	"t2_face6": {
		"title": "Jackpot Tier 2",
		"description": "Chọn 1 phần thưởng cùng loại + 1 lượt lăn xúc xắc Đồng miễn phí + 5 điểm vào thanh xúc xắc Tối Thượng.",
		"tier": "2",
		"icon_path": "res://material/Sprites/Dice/Gold/Gold_six.png",
		"full_text": "Chọn 1 phần thưởng cùng loại + 1 lượt lăn xúc xắc Đồng miễn phí + 5 điểm vào thanh xúc xắc Tối Thượng."
	},

	# --- Tier 3 (Obsidian / Dark) ---
	"t3_face1": {
		"title": "Vé An Ủi",
		"description": "Không có đêm xả hơi lớn, đổi lấy 1 lượt lăn Xúc xắc Bạc miễn phí.",
		"tier": "3",
		"icon_path": "res://material/Sprites/Dice/Dark/Dark_Sprite/Dark_one.png",
		"full_text": "Không có đêm xả hơi lớn, đổi lấy 1 lượt lăn Xúc xắc Bạc miễn phí."
	},
	"t3_face2": {
		"title": "Vé Leo Rank PC",
		"description": "Trọn buổi tối try-hard Valorant HOẶC trọn buổi tối try-hard Liên Minh Huyền Thoại.",
		"tier": "3",
		"icon_path": "res://material/Sprites/Dice/Dark/Dark_Sprite/Dark_two.png",
		"full_text": "Trọn buổi tối try-hard Valorant HOẶC trọn buổi tối try-hard Liên Minh Huyền Thoại."
	},
	"t3_face3": {
		"title": "Vé Mobile & Săn Đuổi",
		"description": "Trọn buổi tối cày IDV/Roblox/LQM/MC",
		"tier": "3",
		"icon_path": "res://material/Sprites/Dice/Dark/Dark_Sprite/Dark_three.png",
		"full_text": "Trọn buổi tối cày IDV/Roblox/LQM/MC"
	},
	"t3_face4": {
		"title": "Vé Tự Do Tại Gia",
		"description": "Trọn buổi tối cày phm, anime, youtube, manga,đánh đàn.",
		"tier": "3",
		"icon_path": "res://material/Sprites/Dice/Dark/Dark_Sprite/Dark_four.png",
		"full_text": "Trọn buổi tối cày phm, anime, youtube, manga,đánh đàn."
	},
	"t3_face5": {
		"title": "Vé Ra Ngoài Đổi Gió",
		"description": "Vé đi ra ngoài chơi và tiêu tìền",
		"tier": "3",
		"icon_path": "res://material/Sprites/Dice/Dark/Dark_Sprite/Dark_five.png",
		"full_text": "Vé đi ra ngoài chơi và tiêu tìền"
	},
	"t3_face6": {
		"title": "Vé Đế Vương (VIP)",
		"description": "Trọn buổi tối thích làm gì làm + 50k nạp game + 1 lượt xúc xắc bạc",
		"tier": "3",
		"icon_path": "res://material/Sprites/Dice/Dark/Dark_Sprite/Dark_six.png",
		"full_text": "Trọn buổi tối thích làm gì làm + 50k nạp game + 1 lượt xúc xắc bạc"
	}
}

static var _runtime_items: Dictionary = {}

static func export_default_rewards_if_missing(configs: Dictionary = {}) -> bool:
	if FileAccess.file_exists(REWARDS_CONFIG_PATH):
		return true

	var export_data: Dictionary = {}
	for tier_key in TIER_KEYS:
		var tier_dict: Dictionary = {}
		var config: DiceConfig = configs.get(tier_key, null) as DiceConfig

		for i in range(6):
			var face_key: String = "Face%d" % (i + 1)
			var default_id: String = "t%s_face%d" % [tier_key, i + 1]
			var catalog_entry: Dictionary = ITEMS.get(default_id, {})

			var reward_desc: String = ""
			if config != null and i < config.face_rewards.size():
				reward_desc = config.face_rewards[i].strip_edges()
			if reward_desc.is_empty():
				reward_desc = str(catalog_entry.get("description", DEFAULT_DESCRIPTION)).strip_edges()

			var title: String = str(catalog_entry.get("title", "")).strip_edges()
			if title.is_empty():
				title = _extract_short_name(reward_desc)

			tier_dict[face_key] = {
				"id": default_id,
				"title": title,
				"description": reward_desc,
				"tier": tier_key
			}

		export_data[tier_key] = tier_dict

	var file := FileAccess.open(REWARDS_CONFIG_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("[RewardCatalog] Không thể tạo file cấu hình mặc định tại %s (Lỗi: %d)" % [REWARDS_CONFIG_PATH, FileAccess.get_open_error()])
		return false

	file.store_string(JSON.stringify(export_data, "\t"))
	file.close()
	print("[RewardCatalog] Đã xuất cấu hình phần thưởng mặc định ra: ", REWARDS_CONFIG_PATH)
	return true

static func load_and_apply_user_rewards(configs: Dictionary = {}) -> bool:
	if not FileAccess.file_exists(REWARDS_CONFIG_PATH):
		return false

	var file := FileAccess.open(REWARDS_CONFIG_PATH, FileAccess.READ)
	if file == null:
		push_warning("[RewardCatalog] Không thể mở %s để đọc (Lỗi: %d). Đang dùng cấu hình mặc định." % [REWARDS_CONFIG_PATH, FileAccess.get_open_error()])
		return false

	var content := file.get_as_text()
	file.close()

	if content.strip_edges().is_empty():
		push_warning("[RewardCatalog] File %s đang rỗng. Đang dùng cấu hình mặc định." % REWARDS_CONFIG_PATH)
		return false

	var json := JSON.new()
	var parse_err := json.parse(content)
	if parse_err != OK:
		push_warning("[RewardCatalog] Lỗi cú pháp JSON trong %s (dòng %d): %s. Đang dùng cấu hình mặc định." % [REWARDS_CONFIG_PATH, json.get_error_line(), json.get_error_message()])
		return false

	var root_data = json.data
	if typeof(root_data) != TYPE_DICTIONARY:
		push_warning("[RewardCatalog] Cấu trúc gốc của %s phải là Dictionary. Đang dùng cấu hình mặc định." % REWARDS_CONFIG_PATH)
		return false

	var updated_runtime: Dictionary = {}

	for tier_key in TIER_KEYS:
		if not root_data.has(tier_key):
			push_warning("[RewardCatalog] Thiếu dữ liệu Tier '%s' trong %s. Giữ mặc định cho Tier này." % [tier_key, REWARDS_CONFIG_PATH])
			continue

		var tier_data = root_data[tier_key]
		if typeof(tier_data) != TYPE_DICTIONARY and typeof(tier_data) != TYPE_ARRAY:
			push_warning("[RewardCatalog] Dữ liệu Tier '%s' trong %s không hợp lệ. Giữ mặc định cho Tier này." % [tier_key, REWARDS_CONFIG_PATH])
			continue

		var config: DiceConfig = configs.get(tier_key, null) as DiceConfig
		if config != null and config.face_rewards.size() < 6:
			config.face_rewards.resize(6)

		for i in range(6):
			var face_key: String = "Face%d" % (i + 1)
			var default_id: String = "t%s_face%d" % [tier_key, i + 1]
			var default_entry: Dictionary = ITEMS.get(default_id, {})

			var raw_face = null
			if typeof(tier_data) == TYPE_DICTIONARY:
				raw_face = tier_data.get(face_key, null)
			elif typeof(tier_data) == TYPE_ARRAY and i < tier_data.size():
				raw_face = tier_data[i]

			if typeof(raw_face) != TYPE_DICTIONARY:
				push_warning("[RewardCatalog] Thiếu hoặc sai định dạng %s của Tier '%s' trong %s. Giữ mặc định mặt này." % [face_key, tier_key, REWARDS_CONFIG_PATH])
				continue

			var item_id: String = str(raw_face.get("id", default_id)).strip_edges()
			if item_id.is_empty():
				item_id = default_id

			var description: String = str(raw_face.get("description", "")).strip_edges()
			if description.is_empty():
				push_warning("[RewardCatalog] Trường 'description' bị trống ở Tier '%s' - %s. Giữ mô tả mặc định." % [tier_key, face_key])
				if config != null and i < config.face_rewards.size() and not config.face_rewards[i].strip_edges().is_empty():
					description = config.face_rewards[i].strip_edges()
				else:
					description = str(default_entry.get("description", DEFAULT_DESCRIPTION))

			var title: String = str(raw_face.get("title", "")).strip_edges()
			if title.is_empty():
				title = str(default_entry.get("title", _extract_short_name(description)))

			var tier_val: String = _normalize_tier(str(raw_face.get("tier", tier_key)))
			var icon_path: String = str(default_entry.get("icon_path", FALLBACK_ICON_PATH))

			if config != null:
				config.face_rewards[i] = description

			var synced_entry: Dictionary = {
				"id": item_id,
				"title": title,
				"description": description,
				"full_text": description,
				"tier": tier_val,
				"icon_path": icon_path,
				"face_number": i + 1
			}
			updated_runtime[item_id] = synced_entry
			if item_id != default_id:
				updated_runtime[default_id] = synced_entry

	_runtime_items = updated_runtime
	return true

static func is_face_editable(face_number: int) -> bool:
	return face_number >= 2 and face_number <= 5

static func get_tier_faces(tier_key: String) -> Array[Dictionary]:
	var normalized_tier: String = _normalize_tier(tier_key)
	var catalog: Dictionary = _get_active_catalog()
	var faces: Array[Dictionary] = []

	for face_num in range(1, 7):
		var face_key: String = "Face%d" % face_num
		var default_id: String = "t%s_face%d" % [normalized_tier, face_num]
		var default_entry: Dictionary = ITEMS.get(default_id, {})
		var active_entry: Dictionary = catalog.get(default_id, default_entry)

		var item_id: String = str(active_entry.get("id", default_id)).strip_edges()
		if item_id.is_empty():
			item_id = default_id
		var title: String = str(active_entry.get("title", default_entry.get("title", default_id))).strip_edges()
		var description: String = str(active_entry.get("description", default_entry.get("description", DEFAULT_DESCRIPTION))).strip_edges()
		var icon_path: String = str(default_entry.get("icon_path", FALLBACK_ICON_PATH))

		faces.append({
			"face_number": face_num,
			"face_key": face_key,
			"id": item_id,
			"title": title,
			"description": description,
			"tier": normalized_tier,
			"icon_path": icon_path,
			"icon": _load_icon(icon_path),
			"editable": is_face_editable(face_num),
			"rarity_header": get_rarity_header(face_key, description)
		})

	return faces

static func save_tier_rewards(tier_key: String, edited_faces: Dictionary) -> bool:
	var normalized_tier: String = _normalize_tier(tier_key)
	export_default_rewards_if_missing()

	var full_data: Dictionary = _build_current_config_dictionary()
	var tier_dict: Dictionary = full_data.get(normalized_tier, {})

	for face_num in range(2, 6):
		var face_key: String = "Face%d" % face_num
		if not edited_faces.has(face_key) and not edited_faces.has(face_num):
			continue

		var raw_edit = edited_faces.get(face_key, edited_faces.get(face_num, null))
		if typeof(raw_edit) != TYPE_DICTIONARY:
			continue

		var default_id: String = "t%s_face%d" % [normalized_tier, face_num]
		var existing: Dictionary = tier_dict.get(face_key, {})
		var item_id: String = str(existing.get("id", default_id)).strip_edges()
		if item_id.is_empty():
			item_id = default_id

		var new_desc: String = str(raw_edit.get("description", existing.get("description", ""))).strip_edges()
		if new_desc.is_empty():
			new_desc = str(existing.get("description", DEFAULT_DESCRIPTION)).strip_edges()

		var new_title: String = str(raw_edit.get("title", existing.get("title", ""))).strip_edges()
		if new_title.is_empty():
			new_title = _extract_short_name(new_desc)

		tier_dict[face_key] = {
			"id": item_id,
			"title": new_title,
			"description": new_desc,
			"tier": normalized_tier
		}

	full_data[normalized_tier] = tier_dict

	var file := FileAccess.open(REWARDS_CONFIG_PATH, FileAccess.WRITE)
	if file == null:
		push_error("[RewardCatalog] Không thể ghi đè file cấu hình tại %s (Lỗi: %d)" % [REWARDS_CONFIG_PATH, FileAccess.get_open_error()])
		return false

	file.store_string(JSON.stringify(full_data, "\t"))
	file.close()
	print("[RewardCatalog] Đã lưu ghi đè phần thưởng Tier %s vào %s" % [normalized_tier, REWARDS_CONFIG_PATH])
	return true

static func _build_current_config_dictionary() -> Dictionary:
	var result: Dictionary = {}
	var existing_root: Dictionary = {}

	if FileAccess.file_exists(REWARDS_CONFIG_PATH):
		var file := FileAccess.open(REWARDS_CONFIG_PATH, FileAccess.READ)
		if file != null:
			var content := file.get_as_text()
			file.close()
			var json := JSON.new()
			if json.parse(content) == OK and typeof(json.data) == TYPE_DICTIONARY:
				existing_root = json.data

	var catalog: Dictionary = _get_active_catalog()
	for t_key in TIER_KEYS:
		var tier_dict: Dictionary = {}
		var existing_tier = existing_root.get(t_key, null)

		for i in range(6):
			var face_num: int = i + 1
			var face_key: String = "Face%d" % face_num
			var default_id: String = "t%s_face%d" % [t_key, face_num]
			var default_entry: Dictionary = ITEMS.get(default_id, {})
			var active_entry: Dictionary = catalog.get(default_id, default_entry)

			var raw_face = null
			if typeof(existing_tier) == TYPE_DICTIONARY:
				raw_face = existing_tier.get(face_key, null)
			elif typeof(existing_tier) == TYPE_ARRAY and i < existing_tier.size():
				raw_face = existing_tier[i]

			var item_id: String = default_id
			var title: String = str(active_entry.get("title", default_entry.get("title", default_id))).strip_edges()
			var description: String = str(active_entry.get("description", default_entry.get("description", DEFAULT_DESCRIPTION))).strip_edges()

			if typeof(raw_face) == TYPE_DICTIONARY:
				var parsed_id := str(raw_face.get("id", "")).strip_edges()
				if not parsed_id.is_empty():
					item_id = parsed_id
				var parsed_title := str(raw_face.get("title", "")).strip_edges()
				if not parsed_title.is_empty():
					title = parsed_title
				var parsed_desc := str(raw_face.get("description", "")).strip_edges()
				if not parsed_desc.is_empty():
					description = parsed_desc

			tier_dict[face_key] = {
				"id": item_id,
				"title": title,
				"description": description,
				"tier": t_key
			}

		result[t_key] = tier_dict

	return result

static func _get_active_catalog() -> Dictionary:
	if _runtime_items.is_empty():
		return ITEMS
	var merged: Dictionary = ITEMS.duplicate()
	for key in _runtime_items.keys():
		merged[key] = _runtime_items[key]
	return merged

static func resolve_reward_id(reward_text: String, dice_type: String = "", winning_face: String = "") -> String:
	var cleaned := reward_text.strip_edges()
	if cleaned.is_empty():
		return ""

	var catalog: Dictionary = _get_active_catalog()
	if catalog.has(cleaned):
		return cleaned

	var target_tier: String = dice_type.strip_edges()
	var face_num: int = parse_face_number(winning_face)
	if not target_tier.is_empty() and face_num >= 1 and face_num <= 6:
		var default_id := "t%s_face%d" % [target_tier, face_num]
		if catalog.has(default_id):
			var entry: Dictionary = catalog[default_id]
			return str(entry.get("id", default_id))

	var fallback_match: String = ""
	for id in catalog.keys():
		var entry: Dictionary = catalog[id]
		var full_t: String = str(entry.get("full_text", entry.get("description", ""))).strip_edges()
		if full_t == cleaned:
			if not target_tier.is_empty() and str(entry.get("tier", "")) == target_tier:
				return str(entry.get("id", id))
			if fallback_match.is_empty():
				fallback_match = str(entry.get("id", id))

	if not fallback_match.is_empty():
		return fallback_match

	return cleaned

static func parse_face_number(face_or_id: String) -> int:
	var lower := face_or_id.strip_edges().to_lower()
	if lower.is_empty():
		return 0
	var face_idx := lower.find("face")
	if face_idx != -1:
		var suffix := lower.substr(face_idx + 4)
		if suffix.is_valid_int():
			var num := int(suffix)
			if num >= 1 and num <= 6:
				return num
	if lower.is_valid_int():
		var num := int(lower)
		if num >= 1 and num <= 6:
			return num
	return 0

static func get_rarity_header(face_or_id: String, fallback_text: String = "") -> Dictionary:
	var face_num: int = parse_face_number(face_or_id)
	if face_num == 0 and _runtime_items.has(face_or_id):
		face_num = int(_runtime_items[face_or_id].get("face_number", 0))

	if face_num == 1:
		return {
			"text": "💀 Xịt",
			"color": Color("#ff6b6b"),
			"is_jackpot": false
		}
	if face_num == 6:
		return {
			"text": "🌟 Jackpot",
			"color": Color("#ffd166"),
			"is_jackpot": true
		}
	if face_num >= 2 and face_num <= 5:
		return {
			"text": "⚪ Thường",
			"color": Color("#e2e8f0"),
			"is_jackpot": false
		}

	var lower_text := fallback_text.to_lower()
	if "jackpot" in lower_text:
		return {
			"text": "🌟 Jackpot",
			"color": Color("#ffd166"),
			"is_jackpot": true
		}
	if "xịt" in lower_text:
		return {
			"text": "💀 Xịt",
			"color": Color("#ff6b6b"),
			"is_jackpot": false
		}
	return {
		"text": "⚪ Thường",
		"color": Color("#e2e8f0"),
		"is_jackpot": false
	}

static func get_item_info(item_id: String) -> Dictionary:
	var catalog: Dictionary = _get_active_catalog()
	if catalog.has(item_id):
		var entry: Dictionary = catalog[item_id]
		var title: String = str(entry.get("title", entry.get("name", item_id))).strip_edges()
		if title.is_empty():
			title = item_id
		var full_text: String = str(entry.get("full_text", "")).strip_edges()
		var desc: String = str(entry.get("description", "")).strip_edges()
		if desc.is_empty():
			desc = full_text
		if desc.is_empty():
			desc = DEFAULT_DESCRIPTION
		var body_text: String = full_text if not full_text.is_empty() else desc
		var tier: String = _normalize_tier(str(entry.get("tier", "1")))
		return {
			"id": item_id,
			"title": title,
			"name": title,
			"description": desc,
			"body": body_text,
			"rarity_header": get_rarity_header(item_id, body_text),
			"tier": tier,
			"icon": _load_icon(str(entry.get("icon_path", FALLBACK_ICON_PATH)))
		}

	var short_title := _extract_short_name(item_id)
	var fallback_desc := _extract_description(item_id)
	var body_fallback := item_id.strip_edges()
	if body_fallback.is_empty():
		body_fallback = fallback_desc
	return {
		"id": item_id,
		"title": short_title,
		"name": short_title,
		"description": fallback_desc,
		"body": body_fallback,
		"rarity_header": get_rarity_header(item_id, body_fallback),
		"tier": _infer_tier(item_id),
		"icon": _load_icon(FALLBACK_ICON_PATH)
	}

static func is_tier1_or_tier2_jackpot(item_id: String) -> bool:
	var info: Dictionary = get_item_info(item_id)
	var item_tier: String = str(info.get("tier", ""))
	var rarity_info: Dictionary = info.get("rarity_header", {})
	var is_jackpot: bool = bool(rarity_info.get("is_jackpot", false))
	return is_jackpot and item_tier in ["1", "2"]

static func get_selectable_jackpot_rewards(tier: String) -> Array[Dictionary]:
	var normalized_tier: String = _normalize_tier(tier)
	var catalog: Dictionary = _get_active_catalog()
	var results: Array[Dictionary] = []

	for face_num in range(1, 6):
		var default_id: String = "t%s_face%d" % [normalized_tier, face_num]
		var resolved_id: String = default_id
		if catalog.has(default_id):
			var raw_entry: Dictionary = catalog[default_id]
			var custom_id: String = str(raw_entry.get("id", default_id)).strip_edges()
			if not custom_id.is_empty():
				resolved_id = custom_id

		var info: Dictionary = get_item_info(resolved_id)
		var title: String = str(info.get("title", "")).strip_edges()
		if "xịt" in title.to_lower():
			continue

		info["face_number"] = face_num
		results.append(info)

	return results

static func _normalize_tier(raw_tier: String) -> String:
	var cleaned := raw_tier.strip_edges()
	if cleaned in ["1", "2", "3"]:
		return cleaned
	return "1"

static func _infer_tier(item_id: String) -> String:
	var lower := item_id.to_lower()
	if lower.begins_with("t3_"):
		return "3"
	if lower.begins_with("t2_"):
		return "2"
	return "1"

static func _extract_short_name(raw_text: String) -> String:
	var text := raw_text.strip_edges()
	var colon_idx := text.find(":")
	if colon_idx > 0:
		text = text.substr(0, colon_idx).strip_edges()
	var dash_idx := text.find("—")
	if dash_idx > 0 and dash_idx + 1 < text.length():
		text = text.substr(dash_idx + 1).strip_edges()
	return text if not text.is_empty() else raw_text

static func _extract_description(raw_text: String) -> String:
	var text := raw_text.strip_edges()
	if text.is_empty():
		return DEFAULT_DESCRIPTION
	var colon_idx := text.find(":")
	if colon_idx > 0 and colon_idx + 1 < text.length():
		var after_colon := text.substr(colon_idx + 1).strip_edges()
		if not after_colon.is_empty():
			return after_colon
	return text

static func _load_icon(path: String) -> Texture2D:
	if not path.is_empty() and ResourceLoader.exists(path):
		var tex := load(path) as Texture2D
		if tex != null:
			return tex
	if ResourceLoader.exists(FALLBACK_ICON_PATH):
		return load(FALLBACK_ICON_PATH) as Texture2D
	return null
