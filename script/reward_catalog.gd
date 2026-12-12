class_name RewardCatalog
extends RefCounted

const FALLBACK_ICON_PATH: String = "res://icon.svg"
const DEFAULT_DESCRIPTION: String = "Vé phần thưởng đặc biệt nhận được từ lượt quay xúc xắc."

const ITEMS: Dictionary = {
	# --- Tier 1 (Classic) ---
	"t1_face1": {
		"title": "Xịt — Mất lượt",
		"description": "Đứng dậy uống nước, vươn vai và hít thở sâu 3 phút rồi quay lại làm việc.",
		"tier": "1",
		"icon_path": "res://material/Sprites/Dice/Classic/Classic_one.png",
		"full_text": "💀 Xịt — Mất lượt: Đứng dậy uống nước, vươn vai và hít thở sâu 3 phút rồi quay lại làm việc."
	},
	"t1_face2": {
		"title": "Vé Nạp Nhanh (12p)",
		"description": "Pha và nhâm nhi 1 ly cà phê/trà ngon HOẶC giãn cơ, vận động nhẹ trong 12 phút.",
		"tier": "1",
		"icon_path": "res://material/Sprites/Dice/Classic/Classic_two.png",
		"full_text": "⚪ Thường — Vé Nạp Nhanh (12p): Pha và nhâm nhi 1 ly cà phê/trà ngon HOẶC giãn cơ, vận động nhẹ."
	},
	"t1_face3": {
		"title": "Vé Thư Giãn (12p)",
		"description": "Đi bộ hít thở quanh nhà HOẶC nhắm mắt nghe nhạc tủ trong 12 phút.",
		"tier": "1",
		"icon_path": "res://material/Sprites/Dice/Classic/Classic_three.png",
		"full_text": "⚪ Thường — Vé Thư Giãn (12p): Đi bộ hít thở quanh nhà HOẶC nhắm mắt nghe nhạc tủ."
	},
	"t1_face4": {
		"title": "Vé Nội Dung Ngắn (12p)",
		"description": "Đọc Manga/truyện tranh (không giới hạn số chương) HOẶC xem YouTube trong 12 phút (cấm lướt Shorts).",
		"tier": "1",
		"icon_path": "res://material/Sprites/Dice/Classic/Classic_four.png",
		"full_text": "⚪ Thường — Vé Nội Dung Ngắn (12p): Đọc Manga/truyện tranh (không giới hạn số chương) HOẶC xem YouTube (cấm lướt Shorts)."
	},
	"t1_face5": {
		"title": "Vé Hồi Sức (12–15p)",
		"description": "12 phút đánh đàn tự do HOẶC 15 phút chợp mắt Power Nap (ưu tiên thêm 3 phút để kịp vào giấc).",
		"tier": "1",
		"icon_path": "res://material/Sprites/Dice/Classic/Classic_five.png",
		"full_text": "⚪ Thường — Vé Hồi Sức (12–15p): 12 phút đánh đàn tự do HOẶC 15 phút chợp mắt Power Nap (ưu tiên thêm 3p để kịp vào giấc)."
	},
	"t1_face6": {
		"title": "Vé Mini-Game VIP",
		"description": "20 phút chơi Liên Quân (đấu nhanh) hoặc Roblox + Tặng 1 lượt lăn Xúc xắc Đồng miễn phí (cất kho dùng cho phiên sau).",
		"tier": "1",
		"icon_path": "res://material/Sprites/Dice/Classic/Classic_six.png",
		"full_text": "🌟 Jackpot — Vé Mini-Game VIP: 20 phút chơi Liên Quân (đấu nhanh) hoặc Roblox + Tặng 1 lượt lăn Xúc xắc Đồng miễn phí (cất kho dùng cho phiên sau)."
	},

	# --- Tier 2 (Gold / Default) ---
	"t2_face1": {
		"title": "Nghỉ ngơi 15 phút",
		"description": "Tạm dừng mọi công việc và nghỉ ngơi thư giãn tự do trong 15 phút 🎮.",
		"tier": "2",
		"icon_path": "res://material/Sprites/Dice/Gold/Gold_one.png",
		"full_text": "Nghỉ ngơi 15 phút 🎮"
	},
	"t2_face2": {
		"title": "Bỏ qua 1 set Calisthenics",
		"description": "Được phép bỏ qua 1 set tập Calisthenics trong buổi tập hôm nay 💪.",
		"tier": "2",
		"icon_path": "res://material/Sprites/Dice/Gold/Gold_two.png",
		"full_text": "Bỏ qua 1 set Calisthenics 💪"
	},
	"t2_face3": {
		"title": "Uống 1 ly sinh tố",
		"description": "Tự thưởng ngay 1 ly sinh tố mát lạnh yêu thích để nạp năng lượng 🥤.",
		"tier": "2",
		"icon_path": "res://material/Sprites/Dice/Gold/Gold_three.png",
		"full_text": "Uống 1 ly sinh tố 🥤"
	},
	"t2_face4": {
		"title": "Nghe nhạc Chill 30p",
		"description": "Dành 30 phút nghe nhạc Chill thư giãn đầu óc không vướng bận 🎧.",
		"tier": "2",
		"icon_path": "res://material/Sprites/Dice/Gold/Gold_four.png",
		"full_text": "Nghe nhạc Chill 30 phút 🎧"
	},
	"t2_face5": {
		"title": "Ngủ nướng thêm 10p",
		"description": "Đặc quyền được ngủ nướng thêm 10 phút vào sáng hôm sau 🛏️.",
		"tier": "2",
		"icon_path": "res://material/Sprites/Dice/Gold/Gold_five.png",
		"full_text": "Được ngủ nướng thêm 10 phút 🛏️"
	},
	"t2_face6": {
		"title": "Thư giãn tự do 30p",
		"description": "Jackpot! Toàn quyền thư giãn tự do 30 phút làm bất cứ điều gì bạn thích 🏆.",
		"tier": "2",
		"icon_path": "res://material/Sprites/Dice/Gold/Gold_six.png",
		"full_text": "Jackpot: Thư giãn tự do 30 phút 🏆"
	},

	# --- Tier 3 (Obsidian / Dark) ---
	"t3_face1": {
		"title": "Vé An Ủi",
		"description": "Không có đêm xả hơi lớn, đổi lấy 1 lượt lăn Xúc xắc Bạc miễn phí.",
		"tier": "3",
		"icon_path": "res://material/Sprites/Dice/Dark/Dark_Sprite/Dark_one.png",
		"full_text": "💀 Xịt — Vé An Ủi: Không có đêm xả hơi lớn, đổi lấy 1 lượt lăn Xúc xắc Bạc miễn phí."
	},
	"t3_face2": {
		"title": "Vé Leo Rank PC",
		"description": "Trọn buổi tối try-hard Valorant hoặc Liên Minh Huyền Thoại.",
		"tier": "3",
		"icon_path": "res://material/Sprites/Dice/Dark/Dark_Sprite/Dark_two.png",
		"full_text": "⚪ Thường — Vé Leo Rank PC: Trọn buổi tối try-hard Valorant hoặc Liên Minh Huyền Thoại."
	},
	"t3_face3": {
		"title": "Vé Mobile & Săn Đuổi",
		"description": "Trọn buổi tối cày Identity V hoặc Liên Quân Mobile.",
		"tier": "3",
		"icon_path": "res://material/Sprites/Dice/Dark/Dark_Sprite/Dark_three.png",
		"full_text": "⚪ Thường — Vé Mobile & Săn Đuổi: Trọn buổi tối cày Identity V hoặc Liên Quân Mobile."
	},
	"t3_face4": {
		"title": "Vé Tự Do Tại Gia",
		"description": "Trọn buổi tối chơi Minecraft / Roblox HOẶC cày Anime / YouTube / Đánh đàn rồi đi ngủ sớm không báo thức.",
		"tier": "3",
		"icon_path": "res://material/Sprites/Dice/Dark/Dark_Sprite/Dark_four.png",
		"full_text": "⚪ Thường — Vé Tự Do Tại Gia: Trọn buổi tối chơi Minecraft / Roblox HOẶC cày Anime / YouTube / Đánh đàn rồi đi ngủ sớm không báo thức."
	},
	"t3_face5": {
		"title": "Vé Ra Ngoài Đổi Gió",
		"description": "Trọn buổi tối đi ăn ngoài một món khoái khẩu HOẶC đi xem phim rạp.",
		"tier": "3",
		"icon_path": "res://material/Sprites/Dice/Dark/Dark_Sprite/Dark_five.png",
		"full_text": "⚪ Thường — Vé Ra Ngoài Đổi Gió: Trọn buổi tối đi ăn ngoài một món khoái khẩu HOẶC đi xem phim rạp."
	},
	"t3_face6": {
		"title": "Vé Đế Vương (VIP)",
		"description": "Một buổi tối thích làm gì thì làm + 70k (Bánh, nước, nạp game,...) + 1 vé roll loại 2.",
		"tier": "3",
		"icon_path": "res://material/Sprites/Dice/Dark/Dark_Sprite/Dark_six.png",
		"full_text": "🌟 Jackpot — Vé Đế Vương (VIP): Một buổi tối thích làm gì thì làm + 70k(Bánh,nước,nạp game,...)+vé roll loại 2"
	}
}

static func resolve_reward_id(reward_text: String, dice_type: String = "", winning_face: String = "") -> String:
	var cleaned := reward_text.strip_edges()
	if cleaned.is_empty():
		return ""
	if ITEMS.has(cleaned):
		return cleaned

	var target_tier: String = dice_type.strip_edges()
	var fallback_match: String = ""

	for id in ITEMS.keys():
		var entry: Dictionary = ITEMS[id]
		if str(entry.get("full_text", "")).strip_edges() == cleaned:
			if not target_tier.is_empty() and str(entry.get("tier", "")) == target_tier:
				return id
			if fallback_match.is_empty():
				fallback_match = id

	if not fallback_match.is_empty():
		return fallback_match

	var face_num: int = parse_face_number(winning_face)
	if not target_tier.is_empty() and face_num >= 1 and face_num <= 6:
		var candidate_id := "t%s_face%d" % [target_tier, face_num]
		if ITEMS.has(candidate_id):
			return candidate_id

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
	if ITEMS.has(item_id):
		var entry: Dictionary = ITEMS[item_id]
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
