extends Control

signal roll_consumed()
signal roll_finished(reward_name: String)

@onready var camera: Camera3D = $SubViewportContainer/SubViewport/Camera3D
@onready var sub_viewport: SubViewport = $SubViewportContainer/SubViewport
@onready var impact_particles: GPUParticles3D = $SubViewportContainer/SubViewport/ImpactParticles
@onready var impact_audio: AudioStreamPlayer = $ImpactAudio

@export var impact_sounds: Array[AudioStream] = []

@export_group("Dice Tiers Configuration")
@export var tier_1_config: DiceConfig
@export var tier_2_config: DiceConfig
@export var tier_3_config: DiceConfig

const ROTATION_SENSITIVITY: float = 0.3
const MIN_THROW_SPEED: float = 500.0
const THROW_FORCE_MULTIPLIER: float = 1.6
const MAX_THROW_SPEED: float = 25.0
const DRAG_SPEED: float = 20.0
const VELOCITY_SMOOTHING: float = 18.0

const MIN_IMPACT_SPEED: float = 1.4
const ANGULAR_IMPACT_WEIGHT: float = 0.25
const SHAKE_DECAY: float = 15.0
const AUDIO_COOLDOWN_MS: int = 40

# Bộ phần thưởng dự phòng nếu chưa điền trong DiceConfig
const DEFAULT_FACE_REWARDS: Dictionary = {
	"Face1": "Nghỉ ngơi 15 phút 🎮",
	"Face2": "Bỏ qua 1 set Calisthenics 💪",
	"Face3": "Uống 1 ly sinh tố 🥤",
	"Face4": "Nghe nhạc Chill 30 phút 🎧",
	"Face5": "Được ngủ nướng thêm 10 phút 🛏️",
	"Face6": "Jackpot: Thư giãn tự do 30 phút 🏆"
}

var current_dice_type: String = "1"
var active_dice: RigidBody3D = null
var active_face_rewards: Dictionary = DEFAULT_FACE_REWARDS.duplicate()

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

# Lưu vận tốc frame trước để tính xung lực va chạm ở cả góc, cạnh và mặt
var prev_linear_velocity: Vector3 = Vector3.ZERO
var prev_angular_velocity: Vector3 = Vector3.ZERO

func _ready() -> void:
	active_dice = _find_dice_node()
	if active_dice:
		_setup_dice_collision(active_dice)
		prev_linear_velocity = active_dice.linear_velocity
		prev_angular_velocity = active_dice.angular_velocity
	else:
		push_warning("Không tìm thấy RigidBody3D xúc xắc trong SubViewport!")

	# Áp dụng loại xúc xắc đã được truyền vào từ MainScreen trước khi add_child
	_apply_dice_config(current_dice_type)

# Hàm được MainScreen gọi khi chọn loại xúc xắc ("1", "2", "3")
func set_dice_type(type: String) -> void:
	current_dice_type = type
	if is_node_ready():
		_apply_dice_config(current_dice_type)

func _find_dice_node() -> RigidBody3D:
	if not sub_viewport:
		return null
	for child in sub_viewport.get_children():
		if child is RigidBody3D:
			return child
	return null

func _get_config_for_type(type: String) -> DiceConfig:
	match type:
		"1":
			return tier_1_config
		"2":
			return tier_2_config
		"3":
			return tier_3_config
		_:
			return tier_1_config

func _find_dice_mesh(dice: RigidBody3D) -> MeshInstance3D:
	# Tìm sâu vào cả scene con của file dice.glb mà không cần "Make Local"
	var meshes := dice.find_children("*", "MeshInstance3D", true, false)
	if not meshes.is_empty():
		return meshes[0] as MeshInstance3D
	return null

func _find_surface_index_by_name(mesh: Mesh, target_name: String) -> int:
	var target_lower := target_name.to_lower()
	for idx in range(mesh.get_surface_count()):
		# 1. Kiểm tra tên Surface (Godot 4 tự lấy tên Material từ Blender .glb)
		if mesh.surface_get_name(idx).to_lower() == target_lower:
			return idx
		# 2. Dự phòng: kiểm tra tên Resource của Material gốc
		var base_mat := mesh.surface_get_material(idx)
		if base_mat and base_mat.resource_name.to_lower() == target_lower:
			return idx
	return -1

func _apply_dice_config(type: String) -> void:
	active_face_rewards = DEFAULT_FACE_REWARDS.duplicate()

	var config: DiceConfig = _get_config_for_type(type)
	if config == null:
		push_warning("Chưa gán DiceConfig cho loại roll '%s' ngoài Inspector. Đang dùng mặt mặc định." % type)
		return

	# 1. Cập nhật từ điển phần thưởng theo hạng roll
	for i in range(min(config.face_rewards.size(), 6)):
		var reward_text := config.face_rewards[i].strip_edges()
		if not reward_text.is_empty():
			active_face_rewards["Face" + str(i + 1)] = reward_text

	if active_dice == null:
		active_dice = _find_dice_node()
	if active_dice == null:
		return

	var dice_mesh := _find_dice_mesh(active_dice)
	if dice_mesh == null or dice_mesh.mesh == null:
		push_warning("Không tìm thấy MeshInstance3D bên trong xúc xắc!")
		return

	# 2. Gán từng ảnh lên đúng Surface Material từ Face1 đến Face6
	var tint_color: Color = config.body_color if config.override_body_color else Color.WHITE
	for i in range(min(config.face_textures.size(), 6)):
		var new_tex: Texture2D = config.face_textures[i]
		if new_tex == null:
			continue

		var face_name := "Face" + str(i + 1)
		var surface_idx := _find_surface_index_by_name(dice_mesh.mesh, face_name)
		if surface_idx == -1:
			# Nếu quên đặt tên Material trong Blender thì lùi về đúng thứ tự slot 0..5
			surface_idx = i

		if surface_idx < dice_mesh.mesh.get_surface_count():
			var mat := StandardMaterial3D.new()
			mat.albedo_texture = new_tex
			mat.albedo_color = tint_color
			# Tạo độ bóng nhẹ cho bề mặt nhựa/acrylic để các góc bo bắt sáng đẹp hơn
			mat.roughness = 0.32
			mat.metallic = 0.05
			dice_mesh.set_surface_override_material(surface_idx, mat)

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
		active_dice = grabbed_dice
		_setup_dice_collision(grabbed_dice)

		grabbed_dice.sleeping = false
		grabbed_dice.gravity_scale = 0.0
		grabbed_dice.linear_velocity = Vector3.ZERO
		grabbed_dice.angular_velocity = Vector3.ZERO
		prev_linear_velocity = Vector3.ZERO
		prev_angular_velocity = Vector3.ZERO

		grab_depth = camera.global_position.distance_to(result.position) - 0.5
		drag_target_pos = camera.project_position(mouse_pos, grab_depth)
		prev_drag_target_pos = drag_target_pos

		frame_mouse_delta = Vector2.ZERO
		mouse_velocity = Vector2.ZERO
		drag_velocity = Vector3.ZERO

func _release_dice() -> void:
	if mouse_velocity.length() >= MIN_THROW_SPEED:
		is_thrown = true
		thrown_dice = grabbed_dice
		thrown_dice.gravity_scale = 1.0

		thrown_dice.linear_velocity = (drag_velocity * THROW_FORCE_MULTIPLIER).limit_length(MAX_THROW_SPEED)

		var random_torque = Vector3(randf_range(-35, 35), randf_range(-35, 35), randf_range(-35, 35))
		thrown_dice.apply_torque(random_torque)

		prev_linear_velocity = thrown_dice.linear_velocity
		prev_angular_velocity = thrown_dice.angular_velocity

		emit_signal("roll_consumed")
	else:
		grabbed_dice.linear_velocity = Vector3.ZERO
		grabbed_dice.angular_velocity = Vector3.ZERO
		grabbed_dice.gravity_scale = 1.0
		prev_linear_velocity = Vector3.ZERO
		prev_angular_velocity = Vector3.ZERO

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
	dice.max_contacts_reported = 8
	if not dice.body_entered.is_connected(_on_dice_body_entered):
		dice.body_entered.connect(_on_dice_body_entered.bind(dice))

func _on_dice_body_entered(_body: Node, dice: RigidBody3D) -> void:
	if is_dragging:
		return

	# Dùng vận tốc lớn hơn giữa trước và sau va chạm để không bị hụt tiếng ở cú nảy nhanh
	var impact_speed: float = max(
		dice.linear_velocity.length(),
		prev_linear_velocity.length()
	)
	_trigger_impact_feedback(dice, impact_speed)

func _trigger_impact_feedback(dice: RigidBody3D, impact_speed: float) -> void:
	if impact_speed < MIN_IMPACT_SPEED:
		return

	var current_time := Time.get_ticks_msec()
	if current_time - last_sound_time < AUDIO_COOLDOWN_MS:
		return
	last_sound_time = current_time

	shake_strength = clamp(impact_speed * 0.025, 0.05, 0.3)
	if impact_particles:
		impact_particles.global_position = dice.global_position
		impact_particles.restart()
		impact_particles.emitting = true

	_play_impact_sound(impact_speed)

func _play_impact_sound(impact_speed: float) -> void:
	if impact_sounds.is_empty() or impact_audio == null:
		return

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
		var direction = drag_target_pos - grabbed_dice.global_position
		grabbed_dice.linear_velocity = direction * DRAG_SPEED

		var weight = min(delta * VELOCITY_SMOOTHING, 1.0)
		var instant_mouse_vel = frame_mouse_delta / delta
		mouse_velocity = mouse_velocity.lerp(instant_mouse_vel, weight)
		frame_mouse_delta = Vector2.ZERO

		var instant_drag_vel = (drag_target_pos - prev_drag_target_pos) / delta
		drag_velocity = drag_velocity.lerp(instant_drag_vel, weight)
		prev_drag_target_pos = drag_target_pos
	elif active_dice != null and not active_dice.sleeping:
		# Bắt mọi cú đập góc/cạnh hoặc lật mặt khi xúc xắc vẫn đang tiếp xúc sàn/tường
		if not active_dice.get_colliding_bodies().is_empty():
			var linear_delta: float = (active_dice.linear_velocity - prev_linear_velocity).length()
			var angular_delta: float = (active_dice.angular_velocity - prev_angular_velocity).length() * ANGULAR_IMPACT_WEIGHT
			var total_impact: float = linear_delta + angular_delta
			_trigger_impact_feedback(active_dice, total_impact)

		prev_linear_velocity = active_dice.linear_velocity
		prev_angular_velocity = active_dice.angular_velocity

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
	var final_reward = active_face_rewards.get(winning_face, "Không xác định được mặt xúc xắc")

	print("Loại roll: ", current_dice_type, " | Mặt ngửa: ", winning_face, " -> Phần thưởng: ", final_reward)
	emit_signal("roll_finished", final_reward)

	await get_tree().create_timer(2.5).timeout
	queue_free()
