extends Control

signal roll_consumed()
signal roll_finished(reward_name: String)

@onready var camera = $SubViewportContainer/SubViewport/Camera3D
@onready var impact_particles: GPUParticles3D = $SubViewportContainer/SubViewport/ImpactParticles

const ROTATION_SENSITIVITY: float = 0.05
const MIN_SWIPE_LENGTH: float = 150.0
const THROW_FORCE_MULTIPLIER: float = 0.08

const MIN_IMPACT_SPEED: float = 2.0
const SHAKE_DECAY: float = 15.0
var shake_strength: float = 0.0

var is_dragging: bool = false
var is_thrown: bool = false
var grabbed_dice: RigidBody3D = null
var thrown_dice: RigidBody3D = null
var grab_depth: float = 0.0
var mouse_start_pos: Vector2 = Vector2.ZERO

@onready var impact_audio: AudioStreamPlayer = $ImpactAudio
@export var impact_sounds: Array[AudioStream] = []

const AUDIO_COOLDOWN_MS: int = 60 # Chống rè âm thanh khi xúc xắc rung liên tục (60 mili-giây)
var last_sound_time: int = 0
# Ánh xạ chính xác tên 6 node Sprite3D trong node "Faces" với phần thưởng
var face_rewards: Dictionary = {
	"Face1": "Nghỉ ngơi 15 phút 🎮",
	"Face2": "Bỏ qua 1 set Calisthenics 💪",
	"Face3": "Uống 1 ly sinh tố 🥤",
	"Face4": "Nghe nhạc Chill 30 phút 🎧",
	"Face5": "Được ngủ nướng thêm 10 phút 🛏️",
	"Face6": "Jackpot: Thư giãn tự do 30 phút 🏆"
}

func _input(event: InputEvent) -> void:
	if is_thrown:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			mouse_start_pos = event.position
			
			var ray_origin = camera.project_ray_origin(mouse_start_pos)
			var ray_normal = camera.project_ray_normal(mouse_start_pos)
			var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_normal * 1000.0)
			
			var result = camera.get_world_3d().direct_space_state.intersect_ray(query)
			
			if result and result.collider is RigidBody3D:
				is_dragging = true
				grabbed_dice = result.collider
				_setup_dice_collision(grabbed_dice)
				
				grabbed_dice.gravity_scale = 0.0
				grabbed_dice.linear_velocity = Vector3.ZERO
				grabbed_dice.angular_velocity = Vector3.ZERO
				
				grab_depth = camera.global_position.distance_to(result.position) - 0.2
			
				
		else: 
			if is_dragging and grabbed_dice:
				var mouse_end_pos = event.position
				var swipe_vector = mouse_end_pos - mouse_start_pos
				
				if swipe_vector.length() >= MIN_SWIPE_LENGTH:
					is_thrown = true
					thrown_dice = grabbed_dice
					thrown_dice.gravity_scale = 1.0
					
					var throw_force = Vector3(swipe_vector.x, -swipe_vector.y, 0) * THROW_FORCE_MULTIPLIER
					thrown_dice.apply_central_impulse(throw_force)
					
					var random_torque = Vector3(randf_range(-20, 20), randf_range(-20, 20), randf_range(-20, 20))
					thrown_dice.apply_torque(random_torque)
					
					emit_signal("roll_consumed")
				else:
					grabbed_dice.gravity_scale = 1.0
					
				is_dragging = false
				grabbed_dice = null

	elif event is InputEventMouseMotion:
		if is_dragging and grabbed_dice:
			var mouse_pos = event.position
			grabbed_dice.global_position = camera.project_position(mouse_pos, grab_depth)
			
			grabbed_dice.angular_velocity.x = event.relative.y * ROTATION_SENSITIVITY
			grabbed_dice.angular_velocity.y = event.relative.x * ROTATION_SENSITIVITY
			grabbed_dice.angular_velocity.z = 0.0 

func _setup_dice_collision(dice: RigidBody3D) -> void:
	dice.contact_monitor = true
	dice.max_contacts_reported = 4
	if not dice.body_entered.is_connected(_on_dice_body_entered):
		dice.body_entered.connect(_on_dice_body_entered.bind(dice))

# ==========================================
# 2. CẬP NHẬT HÀM XỬ LÝ VA CHẠM
# ==========================================
func _on_dice_body_entered(_body: Node, dice: RigidBody3D) -> void:
	if is_dragging:
		return
		
	var impact_speed = dice.linear_velocity.length()
	if impact_speed >= MIN_IMPACT_SPEED:
		# [TẦNG 1] Rung camera và bắn hạt
		shake_strength = clamp(impact_speed * 0.025, 0.05, 0.3)
		if impact_particles:
			impact_particles.global_position = dice.global_position
			impact_particles.restart()
			impact_particles.emitting = true
			
		# [TẦNG 2] Phát âm thanh va chạm động
		_play_impact_sound(impact_speed)

func _play_impact_sound(impact_speed: float) -> void:
	if impact_sounds.is_empty() or impact_audio == null:
		return
		
	# Chặn spam âm thanh nếu 2 cú va chạm cách nhau quá sát (< 60ms)
	var current_time = Time.get_ticks_msec()
	if current_time - last_sound_time < AUDIO_COOLDOWN_MS:
		return
	last_sound_time = current_time
	
	# 1. Chọn ngẫu nhiên 1 trong 3 file âm thanh
	impact_audio.stream = impact_sounds.pick_random()
	
	# 2. Đổi nhẹ cao độ (Pitch) để mỗi cú đập nghe tự nhiên, không bị lặp máy móc
	impact_audio.pitch_scale = randf_range(0.88, 1.15)
	
	# 3. Ánh xạ vận tốc va chạm sang âm lượng (đập nhẹ: -14 dB, đập mạnh >= 15: 0 dB)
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

func _physics_process(_delta: float) -> void:
	if is_thrown and thrown_dice != null:
		if thrown_dice.sleeping:
			_on_dice_stopped()

# ==========================================
# XÁC THỰC MẶT NGỬA & GHÉP PHẦN THƯỞNG
# ==========================================
func _get_top_face_name(dice: RigidBody3D) -> String:
	var faces_node = dice.get_node_or_null("Faces")
	if faces_node == null:
		push_warning("Không tìm thấy node 'Faces' làm con của xúc xắc!")
		return ""
		
	var top_face_name: String = ""
	var highest_y: float = -INF
	
	for face in faces_node.get_children():
		if face is Node3D:
			# Nếu Camera của bạn nhìn ngang từ trước vào (thay vì từ trên xuống),
			# hãy đổi điều kiện so sánh thành: khoảng cách tới camera nhỏ nhất
			if face.global_position.y > highest_y:
				highest_y = face.global_position.y
				top_face_name = face.name
				
	return top_face_name

func _on_dice_stopped() -> void:
	var stopped_dice = thrown_dice
	thrown_dice = null # Ngừng theo dõi để tránh gọi lặp lại
	
	var winning_face = _get_top_face_name(stopped_dice)
	var final_reward = face_rewards.get(winning_face, "Không xác định được mặt xúc xắc")
	
	print("Mặt ngửa: ", winning_face, " -> Phần thưởng: ", final_reward)
	emit_signal("roll_finished", final_reward)
	
	await get_tree().create_timer(2.5).timeout
	queue_free()
