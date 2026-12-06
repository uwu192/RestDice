extends Control

signal roll_consumed()
signal roll_finished(reward_name: String)

@onready var camera = $SubViewportContainer/SubViewport/Camera3D
@onready var impact_particles: GPUParticles3D = $SubViewportContainer/SubViewport/ImpactParticles
@onready var impact_audio: AudioStreamPlayer = $ImpactAudio

@export var impact_sounds: Array[AudioStream] = []

const ROTATION_SENSITIVITY: float = 0.05
const MIN_THROW_SPEED: float = 500.0      # Tốc độ vung chuột tối thiểu (pixel/giây) để tính là ném
const THROW_FORCE_MULTIPLIER: float = 1.2 # Hệ số nhân lực ném theo vận tốc 3D lúc thả
const MAX_THROW_SPEED: float = 25.0       # Giới hạn tốc độ ném tối đa chống văng quá đà
const DRAG_SPEED: float = 20.0
const VELOCITY_SMOOTHING: float = 18.0    # Tốc độ làm mượt (tự giảm về 0 khi dừng tay)

const MIN_IMPACT_SPEED: float = 1
const SHAKE_DECAY: float = 15.0
const AUDIO_COOLDOWN_MS: int = 30

var shake_strength: float = 0.0
var last_sound_time: int = 0

var is_dragging: bool = false
var is_thrown: bool = false
var grabbed_dice: RigidBody3D = null
var thrown_dice: RigidBody3D = null
var grab_depth: float = 0.0
var drag_target_pos: Vector3 = Vector3.ZERO
var prev_drag_target_pos: Vector3 = Vector3.ZERO

var frame_mouse_delta: Vector2 = Vector2.ZERO
var mouse_velocity: Vector2 = Vector2.ZERO
var drag_velocity: Vector3 = Vector3.ZERO

# 1. Xúc xắc Đồng — Nghỉ Pomodoro (Khóa cứng 12 phút)
var dice1_rewards: Dictionary = {
	"Face1": "💀 Xịt — Mất lượt: Đứng dậy uống nước, vươn vai và hít thở sâu 3 phút rồi quay lại làm việc.",
	"Face2": "⚪ Thường — Vé Nạp Nhanh (12p): Pha và nhâm nhi 1 ly cà phê/trà ngon HOẶC giãn cơ, vận động nhẹ.",
	"Face3": "⚪ Thường — Vé Thư Giãn (12p): Đi bộ hít thở quanh nhà HOẶC nhắm mắt nghe nhạc tủ.",
	"Face4": "⚪ Thường — Vé Nội Dung Ngắn (12p): Đọc Manga/truyện tranh (không giới hạn số chương) HOẶC xem YouTube (cấm lướt Shorts).",
	"Face5": "⚪ Thường — Vé Hồi Sức (12–15p): 12 phút đánh đàn tự do HOẶC 15 phút chợp mắt Power Nap (ưu tiên thêm 3p để kịp vào giấc).",
	"Face6": "🌟 Jackpot — Vé Mini-Game VIP: 20 phút chơi Liên Quân (đấu nhanh) hoặc Roblox + Tặng 1 lượt lăn Xúc xắc Đồng miễn phí (cất kho dùng cho phiên sau)."
}

# 2. Xúc xắc Bạc — Nghỉ giữa Block (Khóa cứng 60 phút)
var dice2_rewards: Dictionary = {
	"Face1": "💀 Xịt — Vé Nghỉ Nhạt: 20 phút nằm nghỉ hoàn toàn không chạm điện thoại (hoặc hoàn lại 30% số xu).",
	"Face2": "⚪ Thường — Vé Đối Kháng (~60p): Tính theo số trận tương đương 1 tiếng để tránh AFK (1 trận Liên Minh dài, hoặc 2 trận Valorant Swiftplay / Liên Quân / Identity V).",
	"Face3": "⚪ Thường — Vé Thế Giới Mở (60p): Tự do sinh tồn hoặc sáng tạo trong Minecraft hoặc Roblox.",
	"Face4": "⚪ Thường — Vé Chill Trong Nhà (60p): Cày Anime / Series phim (tầm 2–3 tập) HOẶC cày YouTube / Đánh đàn / Ngủ trưa.",
	"Face5": "⚪ Thường — Vé Đổi Gió (60p): Đi dạo công viên / ngồi quán cà phê gần nhà HOẶC tắm nước nóng nghe nhạc chill rồi thả lỏng.",
	"Face6": "🌟 Jackpot — Vé Double Block: 90 phút tự chọn bất kỳ hoạt động nào ở trên + 1 ly nước/món ăn vặt yêu thích (có thể đổi món ăn vặt lấy 1 lượt lăn Xúc xắc Đồng miễn phí)."
}

# 3. Xúc xắc Vàng — Xả hơi cuối tuần (Trọn buổi tối)
var dice3_rewards: Dictionary = {
	"Face1": "💀 Xịt — Vé An Ủi: Không có đêm xả hơi lớn, đổi lấy 1 lượt lăn Xúc xắc Bạc miễn phí.",
	"Face2": "⚪ Thường — Vé Leo Rank PC: Trọn buổi tối try-hard Valorant hoặc Liên Minh Huyền Thoại.",
	"Face3": "⚪ Thường — Vé Mobile & Săn Đuổi: Trọn buổi tối cày Identity V hoặc Liên Quân Mobile.",
	"Face4": "⚪ Thường — Vé Tự Do Tại Gia: Trọn buổi tối chơi Minecraft / Roblox HOẶC cày Anime / YouTube / Đánh đàn rồi đi ngủ sớm không báo thức.",
	"Face5": "⚪ Thường — Vé Ra Ngoài Đổi Gió: Trọn buổi tối đi ăn ngoài một món khoái khẩu HOẶC đi xem phim rạp.",
	"Face6": "🌟 Jackpot — Vé Đế Vương (VIP): Trọn buổi tối tự do kết hợp mọi hoạt động muốn làm + Bơm 50k–100k vào \"Quỹ Đen\" (mua game/nạp skin/nâng cấp đồ) + Miễn 1 ngày Dailies trên Habitica (không áp dụng miễn Dailies 2 tuần liên tiếp)."
}

func _ready() -> void:
	var sub_viewport = $SubViewportContainer/SubViewport
	for child in sub_viewport.get_children():
		if child is RigidBody3D:
			_setup_dice_collision(child)
# Ánh xạ chính xác tên 6 node Sprite3D trong node "Faces" với phần thưởng đang chọn
var face_rewards: Dictionary = dice1_rewards

func set_dice_type(dice_type: String) -> void:
	match dice_type:
		"1", "Dice1":
			face_rewards = dice1_rewards
		"2", "Dice2":
			face_rewards = dice2_rewards
		"3", "Dice3":
			face_rewards = dice3_rewards
		_:
			push_warning("Loại xúc xắc không hợp lệ: " + dice_type)
			face_rewards = dice1_rewards

func _input(event: InputEvent) -> void:
	if is_thrown:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_try_grab_dice(event.position)
		elif is_dragging and grabbed_dice:
			_release_dice()
	elif event is InputEventMouseMotion and is_dragging and grabbed_dice:
		_drag_dice(event)

func _try_grab_dice(mouse_pos: Vector2) -> void:
	var ray_origin = camera.project_ray_origin(mouse_pos)
	var ray_normal = camera.project_ray_normal(mouse_pos)
	var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_normal * 1000.0)
	query.collision_mask = 2 # Bỏ qua tường/trần (Layer 1), chỉ bắt xúc xắc (Layer 2)
	var result = camera.get_world_3d().direct_space_state.intersect_ray(query)
	
	if result and result.collider is RigidBody3D:
		is_dragging = true
		grabbed_dice = result.collider
		_setup_dice_collision(grabbed_dice)
		
		grabbed_dice.sleeping = false
		grabbed_dice.gravity_scale = 0.0
		grabbed_dice.linear_velocity = Vector3.ZERO
		grabbed_dice.angular_velocity = Vector3.ZERO
		
		grab_depth = camera.global_position.distance_to(result.position) - 0.5
		drag_target_pos = camera.project_position(mouse_pos, grab_depth)
		prev_drag_target_pos = drag_target_pos
		
		# Reset toàn bộ vận tốc đo được khi mới gắp
		frame_mouse_delta = Vector2.ZERO
		mouse_velocity = Vector2.ZERO
		drag_velocity = Vector3.ZERO

func _release_dice() -> void:
	# Chỉ kích hoạt ném khi tốc độ vung chuột TẠI ĐÚNG LÚC THẢ đạt ngưỡng
	if mouse_velocity.length() >= MIN_THROW_SPEED:
		is_thrown = true
		thrown_dice = grabbed_dice
		thrown_dice.gravity_scale = 1.0
		
		# Ném theo đúng hướng và lực vung tay 3D thực tế
		thrown_dice.linear_velocity = (drag_velocity * THROW_FORCE_MULTIPLIER).limit_length(MAX_THROW_SPEED)
		
		var random_torque = Vector3(randf_range(-20, 20), randf_range(-20, 20), randf_range(-20, 20))
		thrown_dice.apply_torque(random_torque)
		
		emit_signal("roll_consumed")
	else:
		# Thả nhẹ: triệt tiêu vận tốc kéo để xúc xắc rơi thẳng xuống tại chỗ
		grabbed_dice.linear_velocity = Vector3.ZERO
		grabbed_dice.angular_velocity = Vector3.ZERO
		grabbed_dice.gravity_scale = 1.0
		
	is_dragging = false
	grabbed_dice = null

func _drag_dice(event: InputEventMouseMotion) -> void:
	drag_target_pos = camera.project_position(event.position, grab_depth)
	frame_mouse_delta += event.relative
	
	grabbed_dice.angular_velocity.x = event.relative.y * ROTATION_SENSITIVITY
	grabbed_dice.angular_velocity.y = event.relative.x * ROTATION_SENSITIVITY
	grabbed_dice.angular_velocity.z = 0.0

func _setup_dice_collision(dice: RigidBody3D) -> void:
	dice.contact_monitor = true
	dice.max_contacts_reported = 4
	if not dice.body_entered.is_connected(_on_dice_body_entered):
		dice.body_entered.connect(_on_dice_body_entered.bind(dice))

func _on_dice_body_entered(_body: Node, dice: RigidBody3D) -> void:
	if is_dragging:
		return
		
	var impact_speed = dice.linear_velocity.length()
	if impact_speed >= MIN_IMPACT_SPEED:
		shake_strength = clamp(impact_speed * 0.025, 0.05, 0.3)
		if impact_particles:
			impact_particles.global_position = dice.global_position
			impact_particles.restart()
			impact_particles.emitting = true
			
		_play_impact_sound(impact_speed)

func _play_impact_sound(impact_speed: float) -> void:
	if impact_sounds.is_empty() or impact_audio == null:
		return
		
	var current_time = Time.get_ticks_msec()
	if current_time - last_sound_time < AUDIO_COOLDOWN_MS:
		return
	last_sound_time = current_time
	
	impact_audio.stream = impact_sounds.pick_random()
	impact_audio.pitch_scale = randf_range(0.88, 1.15)
	
	var clamped_speed = clamp(impact_speed, MIN_IMPACT_SPEED, 15.0)
	impact_audio.volume_db = remap(clamped_speed, MIN_IMPACT_SPEED, 15.0, -14.0, 0.0)
	
	impact_audio.play()

func _process(delta: float) -> void:
	if shake_strength > 0.005:
		camera.h_offset = randf_range(-shake_strength, shake_strength)
		camera.v_offset = randf_range(-shake_strength, shake_strength)
		shake_strength = lerp(shake_strength, 0.0, SHAKE_DECAY * delta)
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0

func _physics_process(delta: float) -> void:
	if is_thrown and thrown_dice != null:
		if thrown_dice.sleeping:
			_on_dice_stopped()
			
	if is_dragging and grabbed_dice != null:
		# 1. Kéo xúc xắc bằng vận tốc vật lý
		var direction = drag_target_pos - grabbed_dice.global_position
		grabbed_dice.linear_velocity = direction * DRAG_SPEED
		
		# 2. Cập nhật vận tốc vung tức thời (tự tụt về 0 nếu giữ yên chuột)
		var weight = min(delta * VELOCITY_SMOOTHING, 1.0)
		var instant_mouse_vel = frame_mouse_delta / delta
		mouse_velocity = mouse_velocity.lerp(instant_mouse_vel, weight)
		frame_mouse_delta = Vector2.ZERO
		
		var instant_drag_vel = (drag_target_pos - prev_drag_target_pos) / delta
		drag_velocity = drag_velocity.lerp(instant_drag_vel, weight)
		prev_drag_target_pos = drag_target_pos

func _get_top_face_name(dice: RigidBody3D) -> String:
	var faces_node = dice.get_node_or_null("Faces")
	if faces_node == null:
		push_warning("Không tìm thấy node 'Faces' làm con của xúc xắc!")
		return ""
		
	var top_face_name: String = ""
	var highest_y: float = -INF
	
	for face in faces_node.get_children():
		if face is Node3D:
			if face.global_position.y > highest_y:
				highest_y = face.global_position.y
				top_face_name = face.name
				
	return top_face_name

func _on_dice_stopped() -> void:
	var stopped_dice = thrown_dice
	thrown_dice = null
	
	var winning_face = _get_top_face_name(stopped_dice)
	var final_reward = face_rewards.get(winning_face, "Không xác định được mặt xúc xắc")
	
	print("Mặt ngửa: ", winning_face, " -> Phần thưởng: ", final_reward)
	emit_signal("roll_finished", final_reward)
	
	await get_tree().create_timer(2.5).timeout
	queue_free()
