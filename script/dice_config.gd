class_name DiceConfig
extends Resource

## Tên gọi phân biệt các hạng roll (chỉ để bạn dễ quản lý trong Inspector)
@export var tier_name: String = "Roll Hạng 1"

## Kéo thả đúng 6 ảnh tương ứng từ Face1 đến Face6
@export var face_textures: Array[Texture2D] = []

## (Tùy chọn - Tier 3) Kéo thả 6 ảnh Emission Mask nền đen (#000000) tương ứng Face1 đến Face6
@export var face_emission_masks: Array[Texture2D] = []

## Nhập 6 phần thưởng tương ứng từ Face1 đến Face6 (để trống sẽ giữ thưởng mặc định)
@export var face_rewards: Array[String] = []

## (Tùy chọn) Bật nếu muốn đổi luôn màu khối xúc xắc cho từng hạng roll
@export var override_body_color: bool = false
@export var body_color: Color = Color.WHITE
